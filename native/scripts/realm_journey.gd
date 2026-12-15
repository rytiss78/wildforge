extends RefCounted

# Each island offers a shortcut without changing the actual warden tally.
const TRIALS={
	0: ["Defeat foes",25],
	1: ["Defeat flying foes",6],
	2: ["Defeat distinct species",5],
	3: ["Gusts hitting 3+ foes",3],
	4: ["Foes crushed by presses",4],
	5: ["Kills in hot water",8],
	6: ["Open field chests",5],
}

static func on_kill(g,enemy: Dictionary):
	if enemy.boss or enemy.get("structure",false) or enemy.get("magnet_guard",false): return
	if g.realm>2 or state(g)!="sealed" or completed(g) or (g.coop.active and not g.coop.hosting): return
	if g.realm==1 and not enemy.get("flying",false): return
	if g.realm==2:
		var species=int(enemy.get("species",-1))
		if species<0 or species>=32: return
		var seen=int(g.events.get("trial_species",0))
		if seen & (1<<species): return
		g.events.trial_species=seen | (1<<species)
	progress(g,g.realm)

static func reward(g):
	var coins=15+5*g.realm
	g.journal.wallet_reason="Trial"
	g.gold+=coins
	g.update.run_coins+=coins
	g.sound.effect("coin")

static func completed(g) -> bool:
	return TRIALS.has(g.realm) and int(g.events.get("trial",0))>=TRIALS[g.realm][1]

static func trial_text(g) -> String:
	if not TRIALS.has(g.realm) or state(g)!="sealed": return ""
	if completed(g): return "Trial won · Defeat a warden"
	var task=TRIALS[g.realm]
	return "%s   %d/%d" % [task[0],g.events.get("trial",0),task[1]]

static func progress(g,island:int):
	if g.realm!=island or not TRIALS.has(island) or (g.coop.active and not g.coop.hosting): return
	if state(g)!="sealed" or completed(g): return
	g.events.trial=int(g.events.get("trial",0))+1
	if not completed(g): return
	reward(g)
	if g.coop.active: g.coop.broadcast({"type":"trial_reward","realm":island})
	sync_marker(g)
	announce(g,"ISLAND TRIAL COMPLETE","+%d gold · " % (15+5*island)+("Summon the guardian" if state(g)=="ready" else "Defeat one warden to awaken the portal"))

static func sync_marker(g):
	if not TRIALS.has(g.realm) or not is_instance_valid(g.gate) or not g.gate.has_meta("marker"): return
	var caption={"sealed":"PORTAL · 1 WARDEN" if completed(g) else "PORTAL · 2 WARDENS","ready":"SUMMON GUARDIAN","fighting":"GUARDIAN AWAKENED","cleared":"ENTER PORTAL"}[state(g)]
	var marker=g.gate.get_meta("marker")
	if marker.text!=caption: marker.text=caption

static func awaken(g):
	g.gate.get_meta("marker").text="SUMMON GUARDIAN"
	announce(g,"THE PORTAL AWAKENS","Follow the gold beacon and summon this island's guardian")

static func state(g) -> String:
	if g.events.get("guardian_defeated",false): return "cleared"
	if g.events.get("guardian_summoned",false): return "fighting"
	return "ready" if g.realm_bosses>=2 or (g.realm_bosses>=1 and completed(g)) or g.realm_time>=RealmWorld.MAP_SECONDS else "sealed"

static func announce(g,title: String,subtitle: String):
	g.events.announcement=title;g.events.announcement_detail=subtitle;g.events.announcement_until=g.elapsed+5
	g.hit_shake=.8;g.vibrate(.5,.8,.35);g.sound.effect("horn",g.player.position)
	if g.coop.active and g.coop.hosting: g.coop.broadcast({"type":"journey_announcement","title":title,"detail":subtitle})

static func boss_arrived(g,enemy):
	enemy.freeze=2.5;enemy.contact=3
	enemy.title=BossBook.entry(int(enemy.boss_id)).name
	g.boss_name=enemy.title
	# Health and identity stay on the creature; attack ground marks carry the warning.
	g.sound.effect("horn",enemy.node.position)
	g.explosion_fx(enemy.node.position,8);g.burst(enemy.node.position+Vector3.UP*3,Color("f4cb80"),18)

static func activate(g):
	if g.realm==RealmWorld.ARENA: return
	if state(g)=="sealed":
		g.achievement_event("LOCKED_GATE")
		var hint="Defeat two wardens or survive until the Eclipse."
		if TRIALS.has(g.realm): hint="Beat two wardens, or one plus the trial. Eclipse opens the gate too."
		if completed(g): hint="Trial complete. Defeat one warden or wait for the Eclipse."
		g.hud.tell(hint,4)
		return
	if state(g)=="fighting": g.hud.tell("Defeat the portal guardian before travelling.",4);return
	if state(g)=="cleared":
		g.enter_realm(g.realm+1)
		return
	var before=g.enemies.size();g.spawn_enemy(15,true,g.gate_position,true)
	if g.enemies.size()==before: g.hud.tell("The portal is obstructed. Move into open ground and try again.");return
	var enemy=g.enemies[-1];enemy.guardian=true;enemy.maxHp*=1.6;enemy.hp=enemy.maxHp;enemy.damage*=1.2
	g.Rushes.expire(g)
	g.events.guardian_summoned=true;g.events.guardian_attack=g.realm_time+4;g.events.guardian_stage=1
	g.gate.get_meta("marker").text="GUARDIAN AWAKENED"

# Species slots from CreatureBook. Late islands also use their pack in timed rushes.
const PACKS=[
	[0,4,0,1], [1,0,4,7], [2,0,8,1], [1,4,1,6],
	[2,8,5,0], [4,4,0,5], [6,1,5,3]
]
const TIDES=[[4,0,4,1],[2,0,8,5],[6,1,0,5]]
const TITLES=["SCOUTS","IRON WALL","PURSUIT"]

static func tide(g,stage: int,start: float,endless: bool):
	var index=(stage-1)%TIDES.size()
	g.events.eclipse_stage=stage
	for enemy in g.enemies: EclipseCorruption.apply(enemy,stage)
	g.events.swarm_until=start+(24 if endless else 26)
	g.events.wave_active=true
	g.events.wave_budget=mini(108,48+stage*4) if endless else mini(48,18+g.realm*3+stage*2)
	g.spawn_clock=0
	if stage>1:
		announce(g,"ECLIPSE %d  /  %s" % [stage,TITLES[index]],"Hold out for a break in the wave.")

static func spawn_tide(g):
	if g.coop.active and not g.coop.hosting: return
	if g.realm_time>=float(g.events.get("swarm_until",0)) or int(g.events.get("wave_budget",0))<=0: return
	var endless=g.realm==RealmWorld.ARENA
	var index=(int(g.events.eclipse_stage)-1)%TIDES.size()
	var pack=TIDES[index]
	var count=mini(g.events.wave_budget,5 if endless else 3)
	for i in range(count):
		var slot=int(g.events.wave_budget)%4
		var species=PACKS[g.realm][slot] if not endless and i==0 else pack[slot]
		g.spawn_enemy(23 if endless else 30,false,Vector3.INF,false,false,-1,species)
		g.events.wave_budget-=1
	g.spawn_clock=maxf(1.05,2.2-g.events.eclipse_stage*.09) if endless else 1.65

static func tick(g):
	if g.realm==RealmWorld.ARENA:
		preload("res://scripts/final_arena.gd").tick(g);return
	if g.coop.active and not g.coop.hosting: return
	if g.realm_time>=RealmWorld.MAP_SECONDS and not g.events.get("eclipse",false):
		g.events.eclipse=true;g.events.eclipse_stage=0
		announce(g,"THE ECLIPSE","Scouts incoming. Reach the portal during the break.")
		g.sound.effect("blast",g.player.position)
		if state(g)=="ready": g.gate.get_meta("marker").text="SUMMON GUARDIAN"
	if g.events.get("eclipse",false):
		var stage=1+int((g.realm_time-RealmWorld.MAP_SECONDS)/40)
		if stage>int(g.events.get("eclipse_stage",0)):
			tide(g,stage,RealmWorld.MAP_SECONDS+(stage-1)*40,false)
	if state(g)=="fighting":
		for enemy in g.enemies:
			if enemy.get("guardian",false) and not enemy.dead:
				guardian_tick(g,enemy)
				break

static func guardian_tick(g,enemy: Dictionary):
	var fraction=enemy.hp/float(enemy.maxHp)
	var stage=3 if fraction<=.30 else (2 if fraction<=.65 else 1)
	if stage>int(g.events.get("guardian_stage",1)):
		g.events.guardian_stage=stage
		g.events.guardian_attack=g.realm_time+2.5
		if stage==2: announce(g,"GUARDIAN · THORN LANES","Stay between the two rows of thorns")
		else: announce(g,"GUARDIAN · STORM BREAK","Dodge the center strike, then step back inside")
	if g.realm_time<float(g.events.guardian_attack) or enemy.freeze>0: return
	var target=g.coop.target(enemy.node.position)
	if target.id<0: return
	var center: Vector3=target.position
	var damage=roundi((22+g.tier*8)*g.realm_difficulty)
	g.events.guardian_attack=g.realm_time+9-stage
	match int(g.events.guardian_stage):
		1:
			for i in range(6):
				BossBook.warn_party(g,center+Vector3.RIGHT.rotated(Vector3.UP,i*TAU/7+g.realm_time)*6,2.2,1.8,damage,"void")
		2:
			var forward=((center-enemy.node.position)*Vector3(1,0,1)).normalized()
			if forward.is_zero_approx(): forward=Vector3.FORWARD
			for i in range(3):
				for side in [-1,1]:
					var point=center+forward*(i-1)*3.6+forward.cross(Vector3.UP)*side*3.4
					BossBook.warn_party(g,point,1.9,1.6+i*.35,damage,"roots")
		3:
			BossBook.warn_party(g,center,2.6,1.6,damage,"storm")
			for i in range(7):
				BossBook.warn_party(g,center+Vector3.RIGHT.rotated(Vector3.UP,i*TAU/7)*5,2.3,2.9,damage,"storm")

static func defeated(g,enemy):
	if g.realm==RealmWorld.ARENA and enemy.get("boss_id",-1)==8:
		preload("res://scripts/final_arena.gd").defeated(g);return
	if enemy.get("guardian",false):
		g.events.guardian_defeated=true;g.gate.get_meta("marker").text="ENTER PORTAL"
		announce(g,"ISLAND LIBERATED","Return to the portal · "+("The red moon awaits" if g.realm==RealmWorld.ARENA-1 else "Next: "+RealmWorld.map_name(g.realm+1)))
	elif state(g)=="ready":
		awaken(g)
