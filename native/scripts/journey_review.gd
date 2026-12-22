extends RefCounted
static func capture(game,name):
	game.hud.update(0)
	for i in range(5): await game.get_tree().process_frame
	await RenderingServer.frame_post_draw
	return game.get_viewport().get_texture().get_image().save_png("user://journey-"+name+".png")==OK
static func run(game):
	AudioServer.set_bus_volume_db(0,-80);seed(407);game.start_run(407);game.set_physics_process(false);game.camera_locked=true
	game.player.position=game.gate_position+Vector3(0,0,14);game.camera.position=game.gate_position+Vector3(12,11,24);game.camera.look_at(game.gate_position+Vector3.UP*4)
	var checks={}
	game.realm_time=0.
	game.spawn_clock=0.
	game.update_combat(.01)
	# The island also places three stationary magnet turrets at startup.
	checks.opening_population=game.enemies.size()==8 and game.enemies.filter(func(e):return e.magnet_guard).size()==3
	game.spawn_clock=0.
	game.update_combat(.01)
	checks.population_steady=game.enemies.size()==8
	game.realm_time=RealmWorld.MAP_SECONDS*.5
	game.spawn_clock=0.
	game.update_combat(.01)
	checks.midpoint_refill=game.island_population_target()==105 and game.enemies.size()==11
	game.realm_time=0.
	# Teleporting the review camera outruns normal chunk streaming.
	for frame in range(55):
		game.world.stream(game.player.position)
		await game.get_tree().process_frame
	checks.captures=await capture(game,"portal")
	checks.broken_arch=game.gate.has_node("BrokenArch") and game.gate.has_node("SunInlay")
	checks.storm=game.world.sky_paint.get_shader_parameter("clover") and game.world.sky_paint.get_shader_parameter("storm")!=null
	checks.sealed=game.Journey.state(game)=="sealed"
	var coast=game.world.shore_radius(Vector3.RIGHT)
	checks.irregular_coast=absf(coast-game.world.shore_radius(Vector3.FORWARD))>5
	checks.chests_inland=game.chests.all(func(c):return not game.world.dangerous(c.node.position))
	game.player.position=Vector3(coast-12,game.world.height_at(coast-12,0),0)
	game.camera.position=game.player.position+Vector3(-12,10,14);game.camera.look_at(Vector3(coast+14,0,0))
	checks.captures=await capture(game,"coast") and checks.captures
	game.player.position=game.gate_position+Vector3(0,0,14)
	game.Journey.activate(game);checks.seal_blocks=not game.events.get("guardian_summoned",false)
	game.spawn_enemy(12)
	var specimen=game.enemies[-1];var rig=specimen.node.get_meta("rig");var base_scale=rig.scale
	game.camera.position=specimen.node.position+Vector3(4,3,7);game.camera.look_at(specimen.node.position+Vector3.UP*specimen.height*.55)
	checks.corruption_before=await capture(game,"corruption-before")
	var collider=specimen.node.get_child(0).shape;var original_height=collider.height
	game.realm_time=RealmWorld.MAP_SECONDS-3.
	checks.countdown=await capture(game,"countdown")
	game.realm_time=RealmWorld.MAP_SECONDS;game.update_events()
	checks.rollover=await capture(game,"rollover")
	checks.corruption_existing=specimen.get("corruption",0)==1 and rig.scale.y>base_scale.y
	checks.corruption_new=game.enemies[-1].get("corruption",0)==1
	# Island stages are 40 s apart. Red Moon alone uses 30 s.
	game.realm_time=RealmWorld.MAP_SECONDS+199;game.Journey.tick(game)
	checks.before_sixth=specimen.get("corruption",0)==5
	game.realm_time=RealmWorld.MAP_SECONDS+200;game.Journey.tick(game)
	checks.corruption_scales=specimen.get("corruption",0)==6 and rig.scale.y>base_scale.y*1.1 and collider.height==original_height
	var size=rig.scale;var children=rig.get_child_count();EclipseCorruption.apply(specimen,6)
	checks.corruption_idempotent=rig.scale==size and rig.get_child_count()==children
	rig.statuses(false,true,false,false)
	checks.corruption_status=rig.batched.get_shader_parameter("corruption")>0 and rig.batched.get_shader_parameter("tint").y==1
	checks.corruption_after=await capture(game,"corruption-after")
	var actor=game.coop.actor_descriptor(specimen)
	var remote=game.spawn_network_enemy(actor);EclipseCorruption.apply(remote,int(actor.get("corruption",0)))
	checks.corruption_replication=remote.get("corruption",0)==specimen.get("corruption",0) and remote.node.get_meta("rig").scale.is_equal_approx(rig.scale)
	remote.node.queue_free();game.enemies.erase(remote)
	game.realm_time=RealmWorld.MAP_SECONDS;game.events.eclipse_stage=0;game.Journey.tick(game)
	checks.eclipse=game.events.get("eclipse",false) and game.Journey.state(game)=="ready" and game.events.eclipse_stage==1
	var before=game.enemies.size()
	game.spawn_clock=0;game.update_combat(.01)
	checks.scouts=game.enemies.size()==before+20 and game.enemies.slice(before).all(func(e):return e.model=="sun_eater" and e.behavior=="chase" and not e.elite and e.xp_reward>0)
	var wheel=game.enemies[-1]
	var batch=game.get_meta("wheel_batch")
	var start_position=wheel.node.position
	var incoming=game.spawn_network_enemy(game.coop.actor_descriptor(wheel))
	checks.wheel_replica=incoming.model=="sun_eater" and incoming.node.get_meta("rig").batch==batch
	game.enemies.erase(incoming);incoming.node.queue_free()
	for i in range(10): game.update_combat(1./60)
	checks.wheel_roll=wheel.node.position.distance_to(start_position)>.05 and wheel.node.get_meta("rig").roll>0.
	var at=game.enemy_center(wheel)
	game.camera.position=at+Vector3(2.4,1.35,3.8)
	game.camera.look_at(at)
	checks.wheel_image=await capture(game,"sun-eater")
	var visible=batch.multimesh.visible_instance_count
	game.hurt_enemy(wheel,wheel.hp*10.,"hit","gun")
	checks.wheel_loot=wheel.dead and game.pickups.any(func(p):return p.kind=="xp" and p.value>0) and game.pickups.any(func(p):return p.kind=="gold" and p.value>0)
	await game.get_tree().process_frame
	await game.get_tree().process_frame
	checks.wheel_removed=batch.multimesh.visible_instance_count==visible-1
	game.realm_time=RealmWorld.MAP_SECONDS+30;game.Journey.tick(game)
	var remaining=game.events.wave_budget
	game.spawn_clock=0;game.update_combat(.01)
	checks.continuous_tide=game.events.eclipse_stage==1 and game.events.wave_budget==remaining-4
	var survivor=game.enemies.filter(func(e):return e.model=="sun_eater" and not e.dead)[0]
	var old_damage=survivor.damage
	var old_speed=survivor.speed
	game.realm_time=RealmWorld.MAP_SECONDS+40;game.Journey.tick(game);checks.escalation=game.events.eclipse_stage==2
	var next_budget=game.events.wave_budget
	game.update_combat(.01)
	checks.faster_tide=survivor.speed>old_speed and game.events.wave_budget==next_budget-6
	checks.pressure=survivor.damage>old_damage*1.4
	game.camera.position=game.player.position+Vector3(0,12,21)
	game.camera.look_at(game.player.position)
	checks.overtime=await capture(game,"overtime") and game.hud.clock.stage==2 and game.hud.clock.overtime==40.
	game.Journey.activate(game)
	var guardians=game.enemies.filter(func(e):return e.get("guardian",false) and not e.dead)
	checks.guardian=guardians.size()==1 and game.Journey.state(game)=="fighting"
	var count=game.enemies.size();game.Journey.activate(game);checks.no_duplicate=game.enemies.size()==count
	var guardian=guardians[0]
	checks.near_portal=guardian.node.position.distance_to(game.gate_position)<38
	game.world.eclipse=true;game.world.weather_tick(8,game.player.position)
	game.camera.position=guardian.node.position+Vector3(14,13,25);game.camera.look_at(guardian.node.position+Vector3.UP*4)
	checks.captures=await capture(game,"boss") and checks.captures
	await guardian_phases(game,guardian,checks)
	game.kill_enemy(guardian,"diagnostic");checks.guardian_unlocks=game.Journey.state(game)=="cleared"
	game.Journey.activate(game);checks.marsh_restored=not game.gate.has_node("BrokenArch") and not game.world.sky_paint.get_shader_parameter("clover")
	checks.travel=game.realm==1 and game.Journey.state(game)=="sealed"
	# Since the Red Moon (Build 12) a cleared third map leads to the final arena, not the end screen.
	for island in range(3,7):
		game.enter_realm(island)
		game.realm_time=170;game.update_events()
		var start=game.enemies.size()
		game.spawn_clock=0;game.update_combat(.01)
		var pack=game.enemies.slice(start)
		match island:
			3: checks.sky_raiders=pack.any(func(e):return e.flying)
			4: checks.scrap_armour=pack.any(func(e):return e.behavior=="armored")
			5: checks.candy_rush=pack.any(func(e):return e.behavior=="skitter")
			6: checks.star_crossfire=pack.any(func(e):return e.behavior=="spit")
	await early_trials(game,checks)
	await trials(game,checks)
	game.enter_realm(6)
	game.level=15
	game.mode="playing"
	var gun=game.rules.data.weapons.filter(func(w):return w.id=="gun")[0].duplicate(true)
	gun.kind="weapon";gun.strength=1.0
	for i in range(5): game.equip_weapon(gun)
	var held=game.equipped.filter(func(w):return w.id=="gun")[0]
	game.spawn_enemy(6)
	var first=game.projectiles.size()
	game.fire(held,game.player.position+Vector3.UP)
	checks.ranked_tracer=game.projectiles.size()>first and game.projectiles[-1].get("rank",0)==held.rank and game.projectiles[-1].trail_width>ShotFx.STYLE.gun.width*(1.5 if game.projectiles[-1].critical else 1.0)
	checks.trick=HeroTricks.use(game)
	game.camera.position=game.player.position+Vector3(4,4,6)
	game.camera.look_at(game.player.position+Vector3.UP)
	checks.rank_capture=await capture(game,"rank")
	game.events.guardian_defeated=true;game.Journey.activate(game);checks.final_portal=game.realm==RealmWorld.ARENA and game.events.get("final_arena",false) and game.mode!="ended"
	await rushes(game,checks)
	print("JOURNEY_REVIEW "+JSON.stringify(checks));game.get_tree().quit(0 if checks.values().all(func(v):return v) else 1)

static func rushes(g,checks):
	g.enter_realm(0)
	g.mode="playing"
	g.realm_time=140;g.update_events()
	checks.clover_plain=not g.events.has("rush_next")
	for id in g.Rushes.HINTS:
		if id=="Giant Invasion": g.enter_realm(3)
		if id=="Elite Night": g.enter_realm(0)
		g.clear_entities()
		g.events={"warn_one":true,"boss_one":true,"warn_swarm":true,"swarm_one":true}
		g.realm_time=220
		g.last_rush=""
		for seed_id in range(500):
			g.seed_value=seed_id
			g.events.erase("warn_swarm_two")
			g.update_events()
			if g.events.get("rush_next","")==id: break
		g.realm_time=250;g.update_events()
		var active=g.events.get("rush","")==id
		g.spawn_clock=0;g.update_combat(.05)
		if g.enemies.is_empty(): checks[id]=false;continue
		var enemy=g.enemies.front()
		var point=enemy.node.position
		g.camera.position=point+Vector3(5,4,8);g.camera.look_at(point+Vector3.UP*enemy.height*.5)
		if id in ["Treasure Rush","Blackout","Giant Invasion","Double Trouble"]: checks["capture_"+id]=await capture(g,id.replace(" ","-"))
		match id:
			"Treasure Rush":
				g.kill_enemy(enemy,"hit");g.kill_enemy(enemy,"hit")
				active=active and g.events.rush_gold==15
			"Double Trouble": active=active and enemy.node.has_meta("echo") and not enemy.boss
			"Elite Night": active=active and enemy.elite
			"Blood Moon":
				enemy.hp=enemy.maxHp*.5
				g.Rushes.tick(g,enemy,1.)
				active=active and is_equal_approx(enemy.hp,enemy.maxHp*.52)
			"Blackout": active=active and g.has_meta("dark_rush")
			"Stampede": active=active and g.enemies.any(func(e):return e.node.has_meta("rush_speed"))
			"Giant Invasion": active=active and enemy.node.get_child(0).shape.radius>=enemy.radius-.001
		g.realm_time=275;g.update_events()
		checks[id]=active and not g.events.has("rush") and not g.has_meta("dark_rush") and g.events.warn_two
	# Clearing the encounter also removed the portal. Exercise the real portal in a fresh realm.
	g.enter_realm(0)
	g.events={"rush":"Blackout","rush_gold":0}
	g.realm_bosses=2
	g.Rushes.lighting(g)
	g.Journey.activate(g)
	checks.guardian_cancels=g.events.get("guardian_summoned",false) and not g.events.has("rush") and not g.has_meta("dark_rush")

static func guardian_phases(g,guardian,checks):
	g.camera.position=g.player.position+Vector3(0,14,12)
	g.camera.look_at(g.player.position)
	guardian.freeze=0
	for phase in range(1,4):
		for hazard in g.hazards: hazard.node.queue_free()
		g.hazards.clear()
		guardian.hp=guardian.maxHp*[1.0,.6,.25][phase-1]
		g.Journey.tick(g)
		checks["windup_"+str(phase)]=g.hazards.is_empty() and g.events.guardian_stage==phase
		g.realm_time=g.events.guardian_attack
		g.Journey.tick(g)
		var count=[6,6,8][phase-1]
		var style=["void","roots","storm"][phase-1]
		checks["pattern_"+str(phase)]=g.hazards.size()==count and g.hazards.all(func(h):return h.style==style and h.duration>=1.5 and h.damage>0)
		g.Journey.tick(g)
		checks["cooldown_"+str(phase)]=g.hazards.size()==count
		if phase==3 and g.hazards.size()==8:
			checks.storm_escape=g.hazards[0].duration+1.0<g.hazards[1].duration and g.hazards.slice(1).all(func(h):return h.node.position.distance_to(g.player.position)>h.radius)
		if phase>1: checks["phase_view_"+str(phase)]=await capture(g,"phase-"+str(phase))

static func early_trials(g,checks):
	for island in range(3):
		g.enter_realm(island)
		g.mode="playing";g.spawn_clock=1e9
		var start=g.gold
		var total=[25,6,5][island]
		var flyer=CreatureBook.FLYING[RealmWorld.biome_of(island)][0]
		if island==1:
			g.spawn_enemy(12,false,Vector3.INF,false,false,-1,0)
			g.kill_enemy(g.enemies.back(),"diagnostic")
			checks.ground_excluded=not g.events.has("trial")
		for i in range(total):
			var species=flyer if island==1 else i%5
			g.spawn_enemy(12,false,Vector3.INF,false,false,-1,species)
			g.kill_enemy(g.enemies.back(),"diagnostic")
			if island==2 and i==0:
				g.spawn_enemy(12,false,Vector3.INF,false,false,-1,species)
				g.kill_enemy(g.enemies.back(),"diagnostic")
				checks.repeat_excluded=g.events.get("trial",0)==1
		g.Journey.progress(g,island)
		checks["early_reward_"+str(island)]=g.gold==start+15+5*island and g.Journey.completed(g) and g.gate.get_meta("marker").text=="PORTAL · 1 WARDEN"
		if island==0: await elite_casts(g,checks)
		g.spawn_enemy(15,true)
		g.kill_enemy(g.enemies.back(),"diagnostic")
		checks["early_ready_"+str(island)]=g.Journey.state(g)=="ready" and g.realm_bosses==1

static func elite_casts(g,checks):
	for enemy in g.enemies: enemy.node.queue_free()
	g.enemies.clear()
	g.camera.position=g.player.position+Vector3(0,8,11)
	g.camera.look_at(g.player.position+Vector3.UP)
	for id in ["stormcaller","briar"]:
		g.spawn_enemy(12,false,Vector3.INF,false,false,-1,0)
		var enemy=g.enemies.back()
		enemy.node.position=g.player.position+Vector3(-3 if id=="stormcaller" else 3,0,-4)
		enemy.elite=true
		EliteMods.assign(g,enemy,id)
		enemy.cast_clock=.01
		var before=g.hazards.size()
		enemy.freeze=1
		g.update_combat(.02)
		checks[id+"_frozen"]=g.hazards.size()==before
		enemy.freeze=0
		g.update_combat(.02)
		g.update_combat(.02)
		var marks=g.hazards.slice(before)
		checks[id+"_cast"]=marks.size()==(1 if id=="stormcaller" else 2) and marks.all(func(h):return h.life>1.4 and h.style==("storm" if id=="stormcaller" else "roots"))
	checks.elite_view=await capture(g,"elites")

static func trials(g,checks):
	for island in range(3,7):
		g.enter_realm(island)
		g.mode="playing"
		g.spawn_clock=1e9
		g.hud.modal.visible=false
		g.camera.position=g.player.position+Vector3(0,5,9)
		g.camera.look_at(g.player.position+Vector3.UP)
		checks["fresh_"+str(island)]=not g.events.has("trial") and g.Journey.state(g)=="sealed"
		var biome=RealmWorld.biome_of(island)
		var original_coins=g.update.run_coins
		var spot=Vector3(0,g.world.height_at(0,-9),-9)
		var pack=[]
		if island!=6:
			var species=0
			while species in CreatureBook.FLYING[biome]: species+=1
			for i in range({3:3,4:4,5:8}[island]):
				g.spawn_enemy(14,false,Vector3.INF,false,false,-1,species)
				var enemy=g.enemies.back()
				enemy.node.position=spot+Vector3.RIGHT*i*.08
				pack.append(enemy)
		if island==5:
			g.spawn_enemy(14,false,Vector3.INF,false,false,-1,pack[0].species)
			var dry=g.enemies.back()
			dry.node.position=Vector3(0,g.world.height_at(0,0),0)
			g.kill_enemy(dry,"diagnostic")
			checks.dry_excluded=not Lava.at(g,dry.node.position) and not g.events.has("trial")
		if island%2==0:
			g.spawn_enemy(15,true)
			g.kill_enemy(g.enemies.back(),"diagnostic")
			checks["one_locked_"+str(island)]=g.realm_bosses==1 and g.Journey.state(g)=="sealed"
		if island==6:
			var reward=g.chests.back()
			g.buy_chest(reward)
			checks.event_excluded=reward.event and reward.opened and not g.events.has("trial")
			g.mode="playing"
			g.gold=0
			g.make_chest(spot,false)
			var unpaid=g.chests.back()
			unpaid.rolled_free=true
			g.buy_chest(unpaid)
			checks.unpaid_excluded=not unpaid.opened and not g.events.has("trial")
			for i in range(5):
				g.mode="playing"
				g.make_chest(spot+Vector3.RIGHT*i*3,true)
				var chest=g.chests.back()
				g.buy_chest(chest)
				g.mode="playing"
				g.buy_chest(chest)
				checks["chest_"+str(i)]=chest.opened and g.events.get("trial",0)==i+1
		else:
			for i in range(3 if island==3 else 1):
				BiomeMechanics.spawn(g,{"realm":island,"biome":biome,"pos":[spot.x,spot.z],"dir":[1,0]})
				var zone=g.biome_zones.back()
				zone.age=zone.warn-.001
				BiomeMechanics.tick(g,.016)
				BiomeMechanics.tick(g,.016)
				if island==3:
					checks["gust_"+str(i)]=g.events.get("trial",0)==i+1
					if i==0: checks.trial_view=await capture(g,"trial")
				if island==5:
					for enemy in pack: g.kill_enemy(enemy,"diagnostic")
		checks["complete_"+str(island)]=g.Journey.completed(g)
		g.Journey.progress(g,island)
		checks["reward_"+str(island)]=g.update.run_coins==original_coins+15+5*island
		if island%2==1:
			g.Journey.activate(g)
			checks["trial_locked_"+str(island)]=g.Journey.state(g)=="sealed" and g.realm_bosses==0
			g.spawn_enemy(15,true)
			g.kill_enemy(g.enemies.back(),"diagnostic")
		checks["ready_"+str(island)]=g.realm_bosses==1 and g.Journey.state(g)=="ready" and g.gate.get_meta("marker").text=="SUMMON GUARDIAN"
		g.Journey.activate(g)
		checks["summon_"+str(island)]=g.Journey.state(g)=="fighting" and g.enemies.back().get("guardian",false)
