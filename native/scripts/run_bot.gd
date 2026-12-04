extends RefCounted

# Full-run playtest bot. It plays the real game headless and faster than real
# time: the same movement inputs, dash, interact and offer choices a player
# uses, on the game's own physics and combat code. It kites crowds and attack
# warnings, collects XP and gold, opens affordable chests, follows the portal
# objective through all three realms and fights the Baron. A "competent but
# not perfect" player: it reacts every 0.1 s, keeps out of touching range (a
# touch hurts at once), slides along rocks that block it and dashes when an
# enemy is about to touch it or it is cornered.
#
# Arguments: --bot-hero=<id> --bot-seed=<n> --bot-style=balanced|offense|defense
#            --bot-minutes=<cap on simulated minutes>
const STEP=1.0/30.0
const THINK=.1
const OFFENSE=["damage","rate","size","multishot","crit","critPower","projectileSpeed","pierce","chain","splash","burn","poison"]
const DEFENSE=["maxHp","armor","regen","lifesteal","shield","dodge","speed"]
# Clutch aim state (set in the think tick, applied by drive()): face the
# nearest enemy so his hitscan shots along the lens can actually connect.
static var clutch_aim=false
static var clutch_yaw=0.0
static var clutch_pitch=0.0

static func arg(name: String,default: String) -> String:
	for value in OS.get_cmdline_user_args():
		if value.begins_with("--"+name+"="): return value.trim_prefix("--"+name+"=")
	return default

static func run(g):
	AudioServer.set_bus_volume_db(0,-80);g.sound.settings.sfx=0
	var hero_id=arg("bot-hero","duck");var seed_value=int(arg("bot-seed","1"));var style=arg("bot-style","balanced")
	var cap=float(arg("bot-minutes","45"))*60.0
	var heroes=g.rules.data.heroes.filter(func(h):return h.id==hero_id)
	if heroes.is_empty(): print("RUN_BOT {\"error\":\"unknown hero\"}");g.get_tree().quit(1);return
	g.select_hero(heroes[0]);g.start_run(seed_value)
	# Clutch fires only while the trigger is held; the bot has no mouse.
	if ClutchPlay.is_clutch(g): g.set_meta("test_trigger",true)
	g.set_process(false);g.set_physics_process(false)
	var report={"hero":hero_id,"seed":seed_value,"style":style,"realms":[],"baron_defeated":false,"died":false}
	var realm_entry={"realm":g.realm,"entered":0.0,"level":g.level}
	var think=0.0;var goal=Vector3.INF;var wish=Vector3.ZERO;var stuck_from=g.player.position;var stuck_clock=0.0;var wander=Vector3.ZERO
	var started=Time.get_ticks_msec();var steps=0;var last_realm=g.realm;var hits_taken=0.0;var hp_before=g.hp
	var timeline=[];var next_sample=0.0;var last_hit={};var hits=[]
	var shots=Array(arg("bot-shots","").split("-",false));var last_shot=-1
	var trail=[]
	var detour=Vector3.ZERO;var detour_clock=0.0;var detour_side=1.0
	while g.elapsed<cap:
		steps+=1
		if steps%20==0: await g.get_tree().process_frame
		if not g.run_active or g.run_recorded:
			report.died=true;report.death=last_hit;break
		# --bot-shots=a-b saves one rendered frame per second between a and b seconds.
		if not shots.is_empty() and g.elapsed>=float(shots[0]) and g.elapsed<=float(shots[1]) and int(g.elapsed)!=last_shot:
			last_shot=int(g.elapsed);await RenderingServer.frame_post_draw
			g.get_viewport().get_texture().get_image().save_png("user://bot-%03d.png" % last_shot)
		if g.elapsed>=next_sample:
			next_sample=g.elapsed+10.0
			var near=g.enemies.filter(func(e):return not e.dead and g.player.position.distance_to(e.node.position)<8).size()
			timeline.append([roundi(g.elapsed),g.realm,roundi(g.hp),roundi(g.stats.maxHp),g.level,near,g.enemies.size(),roundi(Vector2(g.player.position.x,g.player.position.z).length())])
		match g.mode:
			"offer": g.choose_offer(pick(g,style))
			"replace": g.mode="offer";g.skip_offer()
			"reveal": g.finish_reveal()
			"merchant","career","build","settings","paused": g.hud.close()
		if g.realm!=last_realm:
			realm_entry.left=g.elapsed;realm_entry.level_out=g.level;report.realms.append(realm_entry)
			realm_entry={"realm":g.realm,"entered":g.elapsed,"level":g.level};last_realm=g.realm
		if g.events.get("final_defeated",false) and not report.baron_defeated:
			report.baron_defeated=true;report.baron_time=g.elapsed
		think-=STEP
		if think<=0 and g.mode=="playing":
			think=THINK
			goal=objective(g)
			wish=steer(g,goal,wander)
			if ClutchPlay.is_clutch(g): aim_at_nearest(g)
			# Unstick: barely moved for 4 s while trying to → wander for a moment.
			stuck_clock+=THINK
			if stuck_clock>=4:
				if g.player.position.distance_to(stuck_from)<2 and wish.length()>.5: wander=Vector3.RIGHT.rotated(Vector3.UP,randf()*TAU)*1.5
				else: wander=Vector3.ZERO
				stuck_from=g.player.position;stuck_clock=0
			# Pressed against a rock or cliff while trying to move: go along it for a
			# moment (and hop), instead of standing there while the crowd arrives.
			detour_clock-=THINK
			if detour_clock<=0: detour=Vector3.ZERO
			if detour==Vector3.ZERO and wish.length()>.5 and Vector2(g.player.velocity.x,g.player.velocity.z).length()<g.stat("speed")*.45:
				var normal=world_normal(g)
				if normal!=Vector3.ZERO:
					var tangent=Vector3(-normal.z,0,normal.x)
					if absf(tangent.dot(wish.normalized()))<.2: detour_side=-detour_side;tangent*=detour_side
					elif tangent.dot(wish)<0: tangent=-tangent
					detour=tangent*1.6+normal*.4;detour_clock=.6
					g.try_jump()
			if detour!=Vector3.ZERO: wish=detour+wish*.25
			if goal!=Vector3.INF and g.player.position.distance_to(goal)<3.2: g.interact()
			if (cornered(g) or pressed(g)) and g.dash_cooldown<=0:
				drive(g,wish);g.dash()
			tend_turrets(g)
		drive(g,wish)
		g._physics_process(STEP);g._process(STEP)
		trail.append(g.player.position);if trail.size()>10: trail.pop_front()
		if g.hp<hp_before:
			hits_taken+=hp_before-g.hp
			var source: Vector3=g.damage_feedback_source
			var near=g.enemies.filter(func(e):return not e.dead and e.node.position.distance_to(g.player.position)<4)
			var nearest={};var nd=999.0
			for e in g.enemies:
				if not e.dead and e.node.position.distance_to(g.player.position)<nd: nd=e.node.position.distance_to(g.player.position);nearest=e
			var hz={};var hd=999.0
			for h in g.hazards:
				if is_instance_valid(h.get("node")) and not h.get("friendly",false) and Vector2(h.node.position.x-g.player.position.x,h.node.position.z-g.player.position.z).length()<hd: hd=Vector2(h.node.position.x-g.player.position.x,h.node.position.z-g.player.position.z).length();hz=h
			hits.append({"t":snappedf(g.elapsed,.1),"dmg":roundi(hp_before-g.hp),"hp":roundi(g.hp),"enemy":[snappedf(nd,.1),str(nearest.get("behavior","")),bool(nearest.get("boss",false))],"hazard":[snappedf(hd,.1),str(hz.get("style","")),snappedf(float(hz.get("radius",0)),.1),snappedf(float(hz.get("life",0)),.01)],"speed":snappedf(Vector2(g.player.position.x-trail[0].x,g.player.position.z-trail[0].z).length()/(trail.size()*STEP),.1) if not trail.is_empty() else 0.0,"wish":[snappedf(wish.x,.1),snappedf(wish.z,.1)],"dash":snappedf(g.dash_cooldown,.1),"blockers":blockers(g),"floor":g.player.is_on_floor()})
			if hits.size()>12: hits.pop_front()
			last_hit={"t":snappedf(g.elapsed,.1),"amount":roundi(hp_before-g.hp),"hp":roundi(g.hp),"near":near.size(),"boss_near":near.any(func(e):return e.boss),"hazards":g.hazards.filter(func(h):return not h.get("friendly",false)).size(),"radius":roundi(Vector2(g.player.position.x,g.player.position.z).length()),"edge":roundi(RealmWorld.coast_radius(atan2(g.player.position.z,g.player.position.x),g.seed_value,g.realm)),"from":roundi(source.distance_to(g.player.position)) if source!=Vector3.ZERO else -1}
		hp_before=g.hp
	release_inputs()
	realm_entry.left=g.elapsed;realm_entry.level_out=g.level;report.realms.append(realm_entry)
	report.minutes=snappedf(g.elapsed/60.0,.01);report.level=g.level;report.kills=g.kills;report.reached_realm=g.realm
	report.damage_taken=roundi(hits_taken);report.wall_seconds=snappedf((Time.get_ticks_msec()-started)/1000.0,.1)
	report.weapons=g.equipped.map(func(w):return str(w.id)+":"+str(w.rank)+("*" if w.get("evolved",false) else ""));report.evolutions=g.equipped.filter(func(w):return w.get("evolved",false)).map(func(w):return {"name":str(w.name),"minute":snappedf(float(w.get("evolved_at",0))/60.0,.1)});report.mutations=g.mutations.size()
	report.capped=g.elapsed>=cap;report.wardens=g.realm_bosses;report.journey=g.Journey.state(g) if g.realm<RealmWorld.ARENA else "arena";report.eclipse_stage=int(g.events.get("eclipse_stage",0)) if g.events.get("eclipse",false) else 0;report.max_hp=roundi(g.stats.maxHp);report.timeline=timeline;report.last_hits=hits
	print("RUN_BOT "+JSON.stringify(report))
	g.get_tree().quit(0)

# Where to go: the portal when it wants the hero, else a close safe pickup or an
# affordable chest; Vector3.INF means "just survive".
static func objective(g) -> Vector3:
	# Bosses first: wardens, the portal guardian and the final baron ARE the
	# realm objectives. Farming pickups while a guardian hunts you stalls the
	# run (florist seed 404: 1109 kills, capped, never left realm 0).
	var boss={};var boss_d=1e9
	for enemy in g.enemies:
		if enemy.dead or not (enemy.boss or enemy.get("guardian",false)): continue
		var d=g.player.position.distance_to(enemy.node.position)
		if d<boss_d: boss_d=d;boss=enemy
	if not boss.is_empty(): return boss.node.position
	if g.realm<RealmWorld.ARENA:
		var state=g.Journey.state(g)
		if state in ["ready","cleared"]: return g.gate_position
	var best=Vector3.INF;var best_d=16.0
	for pickup in g.pickups:
		if not is_instance_valid(pickup.get("node")): continue
		var d=g.player.position.distance_to(pickup.node.position)
		if d<best_d: best=pickup.node.position;best_d=d
	if best!=Vector3.INF: return best
	var price=g.rules.chest_price(g.paid_chests,g.stat("discount"))
	if g.gold>=price:
		var chest_d=45.0
		for chest in g.chests:
			if chest.opened or not is_instance_valid(chest.get("node")): continue
			var d=g.player.position.distance_to(chest.node.position)
			if d<chest_d: best=chest.node.position;chest_d=d
	return best

# Flee nearby enemies (bosses harder) and attack warnings (harder the sooner
# they land), pulled toward the goal, back from the island or arena edge, and
# toward the middle when idle far out.
static func steer(g,goal: Vector3,wander: Vector3) -> Vector3:
	var p: Vector3=g.player.position;var push=Vector3.ZERO;var danger=0.0
	for enemy in g.enemies:
		if enemy.dead: continue
		var away: Vector3=(p-enemy.node.position)*Vector3(1,0,1);var d=away.length()
		var reach=9.0 if enemy.boss else 6.0
		if d<reach and d>.01:
			var weight=(reach-d)/reach*(3.0 if enemy.boss else 1.0)
			push+=away/d*weight;danger+=weight
	# Touching range is the enemy's radius plus .85 m. Inside a few metres of that the
	# bot gives way hard and stops walking toward its goal.
	var close=false
	for enemy in g.enemies:
		if enemy.dead: continue
		var away: Vector3=(p-enemy.node.position)*Vector3(1,0,1);var d=away.length()
		var gap=d-float(enemy.get("radius",.6))-.85
		var keep=4.0 if enemy.boss else 2.6
		if gap<keep and d>.01 and absf(p.y-enemy.node.position.y)<3.0:
			var hard=(keep-maxf(gap,0.0))/keep*5.0
			push+=away/d*hard;danger+=hard;close=true
	var urgent=false;var panic=Vector3.ZERO
	for hazard in g.hazards:
		if hazard.get("friendly",false) or not is_instance_valid(hazard.get("node")): continue
		var away: Vector3=(p-hazard.node.position)*Vector3(1,0,1);var d=away.length()
		var r=float(hazard.get("radius",2))+1.5
		if d<r:
			var soon=1.5-clampf(float(hazard.life),0,1.5)
			push+=(away/d if d>.05 else Vector3.RIGHT.rotated(Vector3.UP,float(hazard.node.position.x)))*(5.0+4.0*soon)*(r-d)/r;danger+=4
			urgent=urgent or (d<r-1.2 and float(hazard.life)<.6)
			# Imminent blast: remember the escape direction on its own so crowd
			# push cannot cancel it out later (bot seed 406: 14 hazard hits while
			# kiting chasers, every death had boss_near=false).
			if float(hazard.life)<.6: panic+=(away/d if d>.05 else Vector3.RIGHT)*(r-d)/r
	# Hurtful biome zones (spore fog, lava pools): walk out, without the panic of a blast.
	for zone in BiomeMechanics.harmful(g):
		var away: Vector3=(p-zone.pos)*Vector3(1,0,1);var d=away.length();var r=BiomeMechanics.zone_radius(zone)+1.0
		if d<r: push+=(away/d if d>.05 else Vector3.RIGHT)*3.0*(r-d)/r;danger+=2
	g.set_meta("bot_trapped",urgent)
	var toward=Vector3.ZERO
	var edge=RealmWorld.coast_radius(atan2(p.z,p.x),g.seed_value,g.realm)
	var from_centre=Vector2(p.x,p.z).length()
	# A warden or the portal guardian has to die for the map to open, so the bot
	# stays in weapon range of it (and circles) instead of wandering off after loot.
	var quarry=Vector3.INF;var quarry_d=60.0
	for enemy in g.enemies:
		if enemy.dead or not enemy.boss: continue
		var d=Vector2(enemy.node.position.x-p.x,enemy.node.position.z-p.z).length()
		if d<quarry_d: quarry=enemy.node.position;quarry_d=d
	if quarry!=Vector3.INF and (goal==Vector3.INF or g.Journey.state(g) in ["sealed","fighting"]):
		var out: Vector3=((quarry-p)*Vector3(1,0,1)).normalized()
		if quarry_d>10.0: toward=out*(.25 if close else 1.2)
		elif not close: toward=Vector3(-out.z,0,out.x)*.8
	elif goal!=Vector3.INF: toward=((goal-p)*Vector3(1,0,1)).normalized()*(.25 if close else 1.5 if danger<2 else .6)
	elif danger<.2 and from_centre>edge*.5: toward=-Vector3(p.x,0,p.z).normalized()*.4
	var inward=Vector3.ZERO
	var margin=minf(18.0,edge*.2)
	if from_centre>edge-margin*1.6: inward=-Vector3(p.x,0,p.z).normalized()*(2.0+4.0*clampf((from_centre-(edge-margin*1.6))/margin,0,1))
	# Imminent blast: the escape direction is added on top of enemy avoidance
	# (never replace it — goblin seed 406 died in 42 s fleeing through chasers),
	# so the sum finds the diagonal that clears both the roots and the crowd.
	return push.normalized()*minf(1.0,danger)*1.6+panic.normalized()*minf(1.0,panic.length())*1.8+toward*(.3 if panic.length()>.01 else 1.0)+inward+wander*.5

# What the hero's last move slid against: "enemy", "world" or a node class.
static func blockers(g) -> Array:
	var found=[]
	for i in range(g.player.get_slide_collision_count()):
		var other=g.player.get_slide_collision(i).get_collider()
		var kind="world" if other is StaticBody3D else "enemy" if other is CharacterBody3D and int(other.collision_layer)==4 else str(other.get_class()) if other!=null else "none"
		if not kind in found: found.append(kind)
	return found

# The flat direction out of the rock or cliff the hero's last move slid against.
static func world_normal(g) -> Vector3:
	for i in range(g.player.get_slide_collision_count()):
		var hit=g.player.get_slide_collision(i)
		if hit.get_collider() is StaticBody3D:
			var normal: Vector3=hit.get_normal()*Vector3(1,0,1)
			if normal.length()>.3: return normal.normalized()
	return Vector3.ZERO

# An enemy is about to touch the hero (no protection running).
static func pressed(g) -> bool:
	if g.invulnerable>0: return false
	for enemy in g.enemies:
		if enemy.dead or enemy.get("freeze",0)>0: continue
		var offset: Vector3=g.player.position-enemy.node.position
		if Vector2(offset.x,offset.z).length()<float(enemy.get("radius",.6))+.85+.7 and absf(offset.y)<2.2: return true
	return false

static func cornered(g) -> bool:
	if g.get_meta("bot_trapped",false): return true
	var close=0
	for enemy in g.enemies:
		if not enemy.dead and g.player.position.distance_to(enemy.node.position)<(3.5 if enemy.boss else 2.2): close+=1
	return close>=3

# Turret heroes keep their turret near the fight.
static func tend_turrets(g):
	for weapon in g.equipped:
		if weapon.turret and weapon.deploy_clock<=0 and (not is_instance_valid(weapon.get("node")) or weapon.node.position.distance_to(g.player.position)>12): g.deploy_turret(weapon)

static func drive(g,wish: Vector3):
	var yaw=0.0
	if clutch_aim:
		yaw=clutch_yaw;g.pitch=clutch_pitch
	g.yaw=yaw
	# Movement is camera-relative, so counter-rotate to keep the intended
	# world-space direction while the lens aims elsewhere.
	var local=Vector3(wish.x,0,wish.z).rotated(Vector3.UP,-yaw)
	var d=Vector2(local.x,local.z).limit_length(1.0)
	for pair in [["move_right",d.x],["move_left",-d.x],["move_back",d.y],["move_forward",-d.y]]:
		if pair[1]>.05: Input.action_press(pair[0],pair[1])
		else: Input.action_release(pair[0])

# Point Clutch's camera at the nearest enemy's head, or relax the aim.
static func aim_at_nearest(g):
	var target={};var nearest=55.0
	for enemy in g.enemies:
		if enemy.dead: continue
		var d=g.player.position.distance_to(enemy.node.position)
		if d<nearest: nearest=d;target=enemy
	if target.is_empty():
		clutch_aim=false;return
	var eye=g.player.position+Vector3.UP*ClutchPlay.EYE
	var to=ClutchPlay.head_point(g,target)-eye
	var length=maxf(to.length(),.001)
	clutch_aim=true
	# place_camera: forward=(-sin(yaw)cos(a),sin(-pitch),-cos(yaw)cos(a)).
	clutch_yaw=atan2(-to.x,-to.z)
	clutch_pitch=asin(clampf(-to.y/length,-1.0,1.0))

static func release_inputs():
	for action in ["move_right","move_left","move_back","move_forward"]: Input.action_release(action)

# Offer choice by build style. Weapons fill empty slots; useless cards are avoided.
static func pick(g,style: String) -> int:
	var best=0;var best_score=-99.0
	for i in range(g.offers.size()):
		var item=g.offers[i];var score=float(item.get("tier",0))*.5
		if item.kind=="weapon":
			var owned=g.equipped.any(func(w):return w.id==item.id)
			# A full loadout never swaps weapons (that needs the replace screen).
			score+=4.0 if owned else (3.5 if g.equipped.size()<RunRules.WEAPON_CAP else -9.0)
		elif item.kind=="mutation": score+=2.6
		elif item.kind=="evolution": score+=8.0
		elif item.has("catalyst_for"): score+=5.0
		else:
			var key=str(item.effects[0].key)
			if g.rules.data.augments.has(key): key=str(g.rules.data.augments[key].stat)
			var offense={"offense":3.0,"defense":1.5,"balanced":2.5}[style];var defense={"offense":1.0,"defense":3.0,"balanced":2.2}[style]
			score+=offense if key in OFFENSE else defense if key in DEFENSE else 1.0
			# Keep some survivability: defence gains value when health lags behind level.
			if key in DEFENSE: score+=clampf((100.0+g.level*10.0-float(g.stats.maxHp))/60.0,0,2.5)
			if not UpgradeFit.describe(g,item).get("useful",true): score-=3.0
		if score>best_score: best=i;best_score=score
	return best

