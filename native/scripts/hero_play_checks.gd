extends RefCounted

# Checks for the November 2 hero rework (HeroRules / HeroPlay), run inside the
# integration checks. Each hero is set up with a fresh run on the same island.
static func use(game: Node3D,hero_id: String):
	game.select_hero(game.rules.data.heroes.filter(func(h):return h.id==hero_id)[0])
	game.start_run(407);game.set_physics_process(false);game.spawn_clock=99999;game.clear_entities();game.mode="playing"
	game.player.position=Vector3(0,game.world.height_at(0,0)+.05,0);game.player.velocity=Vector3.ZERO

static func step(game: Node3D,frames: int,input: Vector3=Vector3.ZERO):
	for i in range(frames):
		game.player.velocity.x+=0.0
		var running=HeroPlay.drive(game,input,1.0/60.0)
		game.player.velocity.x=running.x;game.player.velocity.z=running.z
		HeroPlay.tick(game,1.0/60.0)
		game.player.velocity.y=0.0 if game.player.is_on_floor() else game.player.velocity.y-24.0/60.0
		game.player.move_and_slide()
		await game.get_tree().physics_frame

# Flood across matching surfaces, independent of the generator's chosen routes.
# Sample both wheel tracks at each shared edge to reject sideways ramp joins.
static func reachable_spires(lab: Dictionary) -> bool:
	var start=Terraces.tile_at(lab,0,0)
	var todo=[start];var visited={start:true}
	var exits=0
	while not todo.is_empty():
		var tile: Vector2i=todo.pop_back()
		var centre=Vector2(tile-start)*Terraces.TILE
		for d in [Vector2i.RIGHT,Vector2i.LEFT,Vector2i.DOWN,Vector2i.UP]:
			var other: Vector2i=tile+d
			if visited.has(other): continue
			var edge=centre+Vector2(d)*Terraces.TILE*.5
			var outside=Terraces.index(lab,other)<0
			var joined=true
			for offset in [-4.,4.]:
				var p=edge+Vector2(-d.y,d.x)*offset
				var h=Terraces.surface(lab,tile,p.x,p.y)
				var next=0. if outside else Terraces.surface(lab,other,p.x,p.y)
				if absf(next-h)>.01: joined=false
			if not joined: continue
			if outside: exits+=1
			else:
				visited[other]=true
				todo.append(other)
	return exits>=2 and visited.size()==lab.level.size()

static func drive_spires(game,checks):
	for seed_value in range(256):
		if not reachable_spires(Labyrinth.plan(seed_value,1)):
			print("Unreachable Cobalt tile on seed ",seed_value)
			checks.spires_connected=false
			return
	checks.spires_connected=true
	game.enter_realm(1,false)
	checks.spires_barrels=game.barrels.size()>=ExplosiveBarrels.SPOTS and game.barrels.all(func(v):return not Terraces.driving_lane(v.node.position))
	checks.spires_chests=game.chests.size()==game.CHEST_COUNT+ClimbMap.MESAS
	for enemy in game.enemies: enemy.node.collision_layer=0
	game.mode="playing"
	var lab=game.world.labyrinth
	checks.spires_summit=game.gate_position.y>32. and game.gate_position.distance_to(Terraces.junction(lab.gate)+Vector3.UP*33.)<1.
	for i in range(26): game.world.stream(Vector3.ZERO)
	await game.get_tree().physics_frame
	await game.get_tree().physics_frame
	# Drive up one side and down the other with the actual Supra collision
	# body. Batch steps to avoid waiting for a full minute of travel.
	var loop=lab.routes[0].duplicate()
	var back=lab.routes[1].duplicate()
	back.reverse();back.pop_front();loop.append_array(back)
	for waypoint in loop:
		var target=Terraces.junction(waypoint)
		target.y=game.world.height_at(target.x,target.z)
		var arrived=false
		for i in range(420):
			var diff=target-game.player.position
			if diff.length()<.55:
				arrived=true
				break
			var desired=Vector3(diff.x,0,diff.z).normalized()*game.stat("speed")
			var speed=HeroPlay.drive(game,BiomeMechanics.steer(game,desired,game.player.velocity,1./60.),1./60.)
			speed.y=minf(0.,game.player.velocity.y)-24./60.
			game.player.velocity=speed
			game.player.move_and_slide()
			if i%20==19: await game.get_tree().physics_frame
		if not arrived:
			print("Supra stopped at ",game.player.position," en route to ",target)
			for c in range(game.player.get_slide_collision_count()):
				var body=game.player.get_slide_collision(c).get_collider()
				print("Route collider ",body.get_path()," at ",body.global_position," barrel=",game.barrels.any(func(v):return v.node==body))
			checks.supra_gate_loop=false
			return
	checks.supra_gate_loop=is_instance_valid(game.gate) and game.gate.position.distance_to(game.gate_position)<.01

static func run(game: Node3D) -> Dictionary:
	var checks={}
	var saved_hero=game.hero
	# White Supra: no jump, no jump/slam cards, a drift that keeps speed in a turn.
	# Leave a collider in the next run's drift lane immediately before restarting.
	use(game,"white-supra")
	game.spawn_enemy(12,false,Vector3.INF,false,false,-1,0)
	game.enemies.back().node.position=Vector3(0,0,-1.2)
	await game.get_tree().physics_frame
	use(game,"white-supra")
	var before_y=game.player.velocity.y;game.try_jump()
	checks.supra_no_jump=game.player.velocity.y==before_y and not game.try_slam() and game.rules.banished.has("airJumps") and game.rules.banished.has("slamPower")
	game.player.velocity=Vector3(0,0,-16);game.set_meta("test_drift",true)
	await step(game,20,Vector3(16,0,0))
	checks.supra_drifts=HeroPlay.drifting and Vector2(game.player.velocity.x,game.player.velocity.z).length()>12.0 and game.player.velocity.z< -4.0
	game.remove_meta("test_drift")
	checks.supra_grip=HeroPlay.drive(game,Vector3.RIGHT*16.,1./60.)==Vector3.RIGHT*16. and not HeroPlay.drifting
	var weather=game.weather
	game.weather={"slide":.8}
	checks.supra_wet_grip=WeatherBook.grip(game,Vector3.RIGHT*16.,Vector3.BACK*16.,1./60.)==Vector3.RIGHT*16.
	game.weather=weather
	checks.supra_crash=HeroPlay.hurt_sound(game) and is_instance_valid(game.player.get_node_or_null("DriftSound"))
	checks.supra_fast=float(game.stats.speed)>=float(game.rules.data.stats.speed)*1.95
	await drive_spires(game,checks)
	# Smoker hovers: off the ground and out of the lava.
	use(game,"smoker")
	for i in range(40): HeroPlay.tick(game,1.0/60.0)
	checks.smoker_hovers=game.avatar.position.y>.3 and HeroRules.hovers(game.hero)
	# Honey Hustler: flies, no jump; wild flowers give XP once, then regrow.
	use(game,"bee")
	for i in range(40): HeroPlay.tick(game,1.0/60.0)
	checks.bee_flies=game.avatar.position.y>.7 and not HeroRules.can_jump(game.hero)
	var flower=HeroPlay.nectar[0] if not HeroPlay.nectar.is_empty() else {}
	var pickups_before=game.pickups.size()
	if not flower.is_empty():
		game.player.position=flower.node.position+Vector3(.5,.05,0);HeroPlay.sip_clock=0.0;HeroPlay.tick(game,1.0/60.0)
	checks.bee_nectar=HeroPlay.nectar.size()>=20 and game.pickups.size()==pickups_before+1 and game.pickups[-1].kind=="xp" and float(flower.ready)>game.elapsed
	# Admiral Bubbles: no health; hits only pop the bubble; a broken bubble ends him.
	use(game,"bathtub")
	game.invulnerable=0;game.stats.dodge=0;var full=game.shield_hp;var hp_before=game.hp
	game.take_damage(30)
	checks.bubbles_shield_only=game.hp==hp_before and game.shield_hp<full and game.equipped[0].id=="bubble" and game.rules.banished.has("maxHp")
	game.invulnerable=0;game.shield_hp=0.0;game.take_damage(10)
	checks.bubbles_no_health=game.hp<=0 or game.mode=="ended"
	game.mode="playing";game.hud.close()
	# Turbo Snail: a lasting trail that slows enemies crossing it.
	use(game,"snail")
	for i in range(30):
		game.player.position+=Vector3(.5,0,0);game.player.position.y=game.world.height_at(game.player.position.x,0)+.02
		await game.get_tree().physics_frame
		HeroPlay.tick(game,1.0/60.0)
	game.spawn_enemy(6);var crawler=game.enemies[-1];crawler.flying=false;crawler.slow=0.0;crawler.node.position=Vector3(6,game.world.height_at(6,0),0)
	HeroPlay.trail_clock=0.0;HeroPlay.tick(game,1.0/60.0)
	checks.snail_trail=HeroPlay.trail_points>=8 and HeroPlay.on_trail(Vector3(6,0,0)) and crawler.slow>=HeroPlay.TRAIL_SLOW
	# Prickle Rick: no weapon or weapon cards, lies down, enemies shove him and come for him.
	use(game,"cactus")
	var offers=game.rules.offers("weapon",0.0,false,game.stats,game.equipped)
	var model=game.avatar.find_child("CartoonModel",true,false)
	checks.cactus_unarmed=game.equipped.is_empty() and not offers.any(func(o):return o.kind=="weapon") and model!=null and absf(model.rotation.z-PI*.5)<.01 and game.stats.maxHp>=game.rules.data.stats.maxHp*2.5
	game.spawn_enemy(6);var bully=game.enemies[-1];bully.node.position=game.player.position+Vector3(.6,0,0)
	HeroPlay.roll=Vector3.ZERO
	for i in range(15): HeroPlay.tick(game,1.0/60.0)
	var shove=HeroPlay.roll
	game.clear_entities()
	for i in range(10): HeroPlay.tick(game,1.0/60.0)
	# Pushed away from the enemy, and still rolling a moment later (friction, not a stop).
	checks.cactus_shoved=shove.x<0.0 and HeroPlay.roll.x<0.0 and HeroPlay.roll.length()<shove.length()+.001 and HeroPlay.drive(game,Vector3.ZERO,1.0/60.0).x<0.0
	# No weapon cards at all (masteries, rate, range, turrets...), only usable ones.
	var pool=[]
	for kind in ["item","skill"]: pool.append_array(game.rules.offers(kind,0.0,false,game.stats,game.equipped))
	var any_weapon_card=pool.any(func(o):return not o.get("effects",[]).is_empty() and HeroRules.weapon_key(str(o.effects[0].key)))
	checks.cactus_cards=not pool.is_empty() and not any_weapon_card and game.rules.banished.has("boomerangPower") and game.rules.banished.has("rate") and not game.rules.banished.has("poison")
	# Toxic Hug: an enemy touching him is poisoned.
	game.spawn_enemy(6);var hugger=game.enemies[-1];hugger.poison=0.0;hugger.status_time=0.0
	HeroPlay.hug(game,hugger)
	checks.cactus_poison=float(hugger.poison)>=25.0 and float(hugger.status_time)>=3.0
	# A pickle, not a wheel: sideways momentum dies faster than lengthways, and the
	# model only rocks a little.
	game.clear_entities();game.avatar.rotation.y=0.0
	HeroPlay.roll=Vector3(4,0,0);for i in range(20): HeroPlay.tick(game,1.0/60.0)
	var lengthways=HeroPlay.roll.length()
	HeroPlay.roll=Vector3(0,0,4);for i in range(20): HeroPlay.tick(game,1.0/60.0)
	var sideways=HeroPlay.roll.length()
	checks.cactus_pickle=sideways<lengthways*.8 and absf(model.rotation.x)<.4
	# The HUD has no weapon slots for him.
	game.hud.update(1.0/60.0)
	checks.cactus_no_slots=not game.hud.weapons.visible and not game.hud.turret_hints.visible
	HeroPlay.roll=Vector3.ZERO
	# Digby Mole sees glowing roots under the Florist's flowers and eats them to heal.
	use(game,"mole")
	var garden=game.rules.data.weapons.filter(func(w):return w.id=="flowers")[0].duplicate(true);garden.kind="weapon";garden.strength=1.0;game.equip_weapon(garden)
	game.plant_flower(Vector3(4,0,0),game.equipped[-1])
	HeroPlay.root_clock=0.0;HeroPlay.update_roots(game,0.0,false)
	var flower_keys=HeroPlay.roots.keys().filter(func(k):return str(k).begins_with("l"))
	var root=HeroPlay.roots[flower_keys[0]] if not flower_keys.is_empty() else {}
	game.hp=game.stats.maxHp*.5;var hungry=game.hp
	game.player.position=Vector3(4.5,game.world.under_height(4,0)-1.6,0)
	HeroPlay.update_roots(game,0.0,true)
	checks.mole_eats_roots=not root.is_empty() and root.eaten and game.hp>hungry and root.node.position.y<game.world.height_at(4,0)-5
	for bloom in game.flowers: bloom.node.queue_free()
	game.flowers.clear();HeroPlay.root_clock=0.0;HeroPlay.update_roots(game,0.0,false)
	var wild=HeroPlay.roots.keys().filter(func(k):return str(k).begins_with("w"))
	checks.roots_follow_flowers=not HeroPlay.roots.keys().any(func(k):return str(k).begins_with("l")) and wild.size()==HeroPlay.WILD_ROOTS
	# Wild roots hang under every island and grow back after a munch.
	var wild_root=HeroPlay.roots[wild[0]] if not wild.is_empty() else {}
	var hangs=not wild_root.is_empty() and wild.all(func(k):var at=HeroPlay.roots[k].node.position;return absf(at.y-game.world.under_height(at.x,at.z))<.01)
	# An eaten root stays gone, also when a friend's Digby ate it ("root_eaten").
	var other_key=wild[1] if wild.size()>1 else ""
	if not wild_root.is_empty():
		HeroPlay.eat_root(game,wild[0]);HeroPlay.receive(game,0,{"type":"root_eaten","key":other_key})
		HeroPlay.root_clock=0.0;HeroPlay.update_roots(game,0.0,false)
	var stays=not wild_root.is_empty() and wild_root.eaten and not wild_root.node.visible and HeroPlay.roots[other_key].eaten
	# Everyone sees them, not only Digby.
	use(game,"duck");HeroPlay.root_clock=0.0;HeroPlay.update_roots(game,0.0,false)
	var shared=HeroPlay.roots.keys().filter(func(k):return str(k).begins_with("w")).size()==HeroPlay.WILD_ROOTS and HeroPlay.roots.values().any(func(r):return not r.eaten and r.node.visible)
	use(game,"mole")
	checks.wild_roots=hangs and stays and shared
	# Three more pets (November 2): Ward shields, Mote pulls XP in, Rime slows.
	game.clear_entities();game.mode="playing";game.hp=game.stats.maxHp
	var pet=game.pet
	pet.kind="ward";pet.stage=0;pet.rebuild();pet.work=0.0;pet.state="follow";game.shield_hp=0.0
	pet.duty();checks.pet_ward=Pet.KINDS.size()==6 and game.shield_hp>=Pet.WARD_SHIELD[0]-.01
	pet.kind="mote";pet.rebuild()
	game.spawn_pickup(game.player.position+Vector3(7,.3,0),"xp",3);var orb=game.pickups[-1];orb.settled=true;orb.attracted=false
	pet.duty();checks.pet_mote=orb.attracted
	pet.kind="rime";pet.rebuild();pet.work=0.0
	game.spawn_enemy(6);var chilly=game.enemies[-1];chilly.boss=false;chilly.node.position=game.player.position+Vector3(2,0,0);chilly.slow=0.0
	pet.duty();checks.pet_rime=chilly.slow>=Pet.RIME_SLOW[0]-.01
	var profile={"pet":"fairy","pet_treats":{}}
	for id in Pet.KINDS: profile.pet_treats[id]=12
	profile.pet_treats.rime=11
	checks.fairy_locked=Pet.chosen(profile)=="blip"
	profile.pet_treats.rime=12
	pet.kind=Pet.chosen(profile);pet.stage=Pet.stage_for(Pet.saved_treats(profile,pet.kind));pet.rebuild()
	orb.attracted=false;chilly.slow=0;game.shield_hp=0;game.hp=game.stats.maxHp*.5
	game.spawn_pickup(game.player.position+Vector3(10,.3,0),"gold",2)
	var gold=game.pickups[-1];gold.settled=true;gold.attracted=false
	pet.state="follow";pet.work=0;pet.duty()
	checks.fairy_six=pet.kind=="fairy" and pet.stage==2 and pet.state=="bite" and orb.attracted and gold.attracted and chilly.slow>=.44 and game.shield_hp>=16 and game.hp>game.stats.maxHp*.57
	var after=game.hp;game.shield_hp=0;pet.duty()
	checks.fairy_cooldowns=game.hp==after and game.shield_hp==0
	# Wrench tunes a placed turret with arrows: twice as fast while he keeps it up.
	use(game,"wrench")
	var tool=game.equipped.filter(func(w):return w.turret)
	if not tool.is_empty():
		var placed=tool[0];game.player.position=placed.node.position+Vector3(1.5,0,0)
		var started=WrenchTune.try_start(game)
		var arrow=game.hud.tune_code.code[0] if started else "up"
		WrenchTune.enter(game,game.hud.tune_code.press(arrow))
		var fast=WrenchTune.rate(game,placed)
		var wrong="down" if game.hud.tune_code.code[game.hud.tune_code.step]!="down" else "up"
		WrenchTune.enter(game,game.hud.tune_code.press(wrong))
		var broken=WrenchTune.rate(game,placed)
		game.player.position+=Vector3(9,0,0);WrenchTune.tick(game,1.0/60.0)
		checks.wrench_tune=started and is_equal_approx(fast,2.0) and is_equal_approx(broken,1.0) and not WrenchTune.active
	else: checks.wrench_tune=false
	# Downed in co-op: the camera follows a living friend; cheers play for all.
	var friend=CharacterBody3D.new();game.add_child(friend);friend.position=game.player.position+Vector3(20,0,0)
	game.coop.active=true;game.coop.avatars[77]=friend;game.coop.members[77]={"hp":50.0,"name":"Friend"};game.update.downed=true
	Spectate.tick(game,1.0/60.0)
	var watching=Spectate.target_id==77 and Spectate.anchor(game,Vector3.ZERO).distance_to(friend.position+Vector3.UP*1.2)<.01
	Spectate.last_cheer=-99.0;var cheered=Spectate.cheer(game,0) and int(Spectate.last_heard.get("index",-1))==0 and not Spectate.cheer(game,1)
	checks.downed_spectate=watching and cheered and ResourceLoader.exists("res://assets/voices/cheers/cheer_horn.wav")
	game.update.downed=false;game.coop.avatars.erase(77);game.coop.members.erase(77);game.coop.active=false;friend.queue_free();Spectate.tick(game,1.0/60.0)
	# Pulling a downed friend through the island (November 2): a helper under the
	# island, below a body lying on top, grabs it with C; the downed side then
	# follows its carrier down through the rock. No revive by itself: the usual
	# rescue code still does that.
	var hurt=CharacterBody3D.new();game.add_child(hurt);var hurt_at=game.player.position+Vector3(1.0,0,0);hurt.position=hurt_at
	game.coop.active=true;game.coop.avatars[78]=hurt;game.coop.members[78]={"hp":0.0,"position":CoopSession.array(hurt_at),"name":"Friend","under":false}
	game.update.downed_ids[78]=true;game.mode="playing";CarryRescue.reset()
	var helper_at=game.player.position
	game.underside.state="under";game.player.position=Vector3(helper_at.x,game.world.under_height(helper_at.x,helper_at.z),helper_at.z)
	var through=CarryRescue.find(game)==78 and CarryRescue.through(game,78)
	Input.action_press("carry");CarryRescue.tick(game,1.0/60.0);Input.action_release("carry");CarryRescue.tick(game,1.0/60.0)
	var grabbed=CarryRescue.carrying==78 and is_equal_approx(CarryRescue.speed_scale(game),CarryRescue.SLOW) and CarryRescue.ropes.any(func(r):return is_instance_valid(r) and r.visible)
	game.update.host_tick(1.0)
	var no_auto=game.update.downed_ids.has(78)
	Input.action_press("carry");CarryRescue.tick(game,1.0/60.0);Input.action_release("carry");CarryRescue.tick(game,1.0/60.0)
	var let_go=CarryRescue.carrying==-1
	game.underside.state="top";game.player.position=helper_at;game.update.rescue_progress.clear()
	# The downed side: the body follows its carrier on the rope and goes down
	# through the rock when the carrier is under the island.
	var lying=game.player.position;game.update.downed=true
	var carrier_at=lying+Vector3(5,0,0)
	game.coop.members[78]={"hp":50.0,"carry":game.coop.local_id,"under":false,"position":CoopSession.array(carrier_at)}
	var followed=CarryRescue.follow(game) and Vector2(game.player.position.x-carrier_at.x,game.player.position.z-carrier_at.z).length()<=CarryRescue.ROPE+.01
	game.coop.members[78].under=true;CarryRescue.follow(game)
	var went_under=game.underside.state=="under" and absf(game.player.position.y-game.world.under_height(game.player.position.x,game.player.position.z))<.01 and Spectate.up(game,Vector3.UP)==Vector3.DOWN
	game.update.downed=false;game.update.downed_ids.erase(78);game.underside.reset(game);game.player.position=lying;CarryRescue.reset();CarryRescue.draw_ropes(game)
	game.coop.avatars.erase(78);game.coop.members.erase(78);hurt.queue_free()
	checks.carry_rescue=through and grabbed and no_auto and let_go and followed and went_under
	# A living friend roped for fun: C beside them grabs them; on their side the
	# rope tugs them toward the one holding it.
	var buddy=CharacterBody3D.new();game.add_child(buddy);buddy.position=game.player.position+Vector3(1.5,0,0)
	game.coop.active=true;game.coop.avatars[79]=buddy;game.coop.members[79]={"hp":50.0,"position":CoopSession.array(buddy.position),"under":false}
	Input.action_press("carry");CarryRescue.tick(game,1.0/60.0);Input.action_release("carry");CarryRescue.tick(game,1.0/60.0)
	var roped_friend=CarryRescue.carrying==79
	CarryRescue.reset();game.knock_velocity=Vector3.ZERO
	game.coop.members[79]={"hp":50.0,"carry":game.coop.local_id,"under":false,"position":CoopSession.array(game.player.position+Vector3(6,0,0))}
	CarryRescue.tick(game,1.0/60.0)
	checks.rope_friend=roped_friend and game.knock_velocity.x>1.0
	game.knock_velocity=Vector3.ZERO;game.coop.avatars.erase(79);game.coop.members.erase(79);buddy.queue_free();game.coop.active=false
	# A friend who picks another hero for the next run is seen as the new hero.
	var models=game.rules.data.heroes.map(func(h):return str(h.model))
	game.coop.ensure_avatar(80,{"model":models[0],"position":CoopSession.array(game.player.position+Vector3(4,0,0)),"hp":50.0})
	var old_body=game.coop.avatars.get(80,null)
	game.coop.ensure_avatar(80,{"model":models[1],"position":CoopSession.array(game.player.position+Vector3(4,0,0)),"hp":50.0})
	checks.coop_hero_change=is_instance_valid(old_body) and old_body.is_queued_for_deletion() and game.coop.avatars.has(80) and str(game.coop.avatars[80].get_meta("model",""))==models[1]
	if game.coop.avatars.has(80): game.coop.avatars[80].queue_free();game.coop.avatars.erase(80)
	game.coop.active=false
	# Dyleris reveals three dropai under the island; each changes the run when taken.
	use(game,"duck")
	var first=Dropai.reveal(game);var again=Dropai.reveal(game)
	var under=Dropai.hidden.all(func(h):return h.position.y<game.world.height_at(h.position.x,h.position.z)-5.0 and is_instance_valid(h.node))
	var before_stats=game.stats.duplicate(true)
	for item in Dropai.hidden.duplicate(): Dropai.take(game,item)
	var changed=Dropai.found.size()==3 and Dropai.markers().is_empty() and (Dropai.found.has("rain") or game.stats!=before_stats)
	checks.dropai=first and not again and Dropai.hidden.size()==3 and under and changed
	Dropai.reset()
	# Clutch: first person, aims by hand, headshots, Lock-On, sneaking, no slam.
	use(game,"clutch")
	game.yaw=0.0;game.pitch=0.0;ClutchPlay.place_camera(game,1.0/60.0)
	var fps_ok=ClutchPlay.first_person(game) and is_equal_approx(game.camera.fov,ClutchPlay.FOV) and game.camera.global_position.distance_to(game.player.position+Vector3.UP*ClutchPlay.EYE)<.05
	# A creature with a small orb (on some designs the orb is the whole body, so
	# every hit is an orb hit): try a few spawns.
	var target={}
	for attempt in range(12):
		game.spawn_enemy(6);var candidate=game.enemies[-1];game.plain_enemy(candidate)
		candidate.node.position=game.player.position+Vector3(0,0,-8);candidate.flying=false;candidate.hp=99999.0;candidate.maxHp=99999.0
		var orb_list=ClutchPlay.orbs(candidate)
		if not orb_list.is_empty() and float(orb_list[0].radius)*ClutchPlay.ORB_GRACE<float(candidate.height)*.22: target=candidate;break
		candidate.dead=true;candidate.node.queue_free();game.enemies.erase(candidate)
	var gun=ClutchPlay.active_weapon(game);var hp0=float(target.hp)
	var idle=ClutchPlay.trigger(game,gun)
	game.set_meta("test_trigger",true)
	# A body shot well away from the glass orb, then a shot on the orb.
	var orb_at=ClutchPlay.head_point(game,target);var low=orb_at.y>target.node.position.y+float(target.height)*.5
	var belly=target.node.position+Vector3.UP*float(target.height)*(.25 if low else .9);var eye0=game.player.position+Vector3.UP*ClutchPlay.EYE
	game.pitch=-atan2(belly.y-eye0.y,eye0.distance_to(Vector3(belly.x,eye0.y,belly.z)));ClutchPlay.place_camera(game,1.0/60.0)
	var shot=ClutchPlay.trigger(game,gun);var body_hit=hp0-float(target.hp)
	var head=ClutchPlay.head_point(game,target);var eye=game.player.position+Vector3.UP*ClutchPlay.EYE
	game.yaw=atan2(-(head.x-eye.x),-(head.z-eye.z))
	game.pitch=-atan2(head.y-eye.y,eye.distance_to(Vector3(head.x,eye.y,head.z)));ClutchPlay.place_camera(game,1.0/60.0)
	var hp1=float(target.hp);ClutchPlay.trigger(game,gun);var head_hit=hp1-float(target.hp)
	# Look away and miss.
	game.yaw=PI*.5;game.pitch=0.0;ClutchPlay.place_camera(game,1.0/60.0)
	var hp2=float(target.hp);ClutchPlay.trigger(game,gun);var missed=is_equal_approx(hp2,float(target.hp))
	game.remove_meta("test_trigger")
	checks.clutch_aims=fps_ok and not idle and shot and body_hit>0 and head_hit>body_hit*1.5 and missed and not ClutchPlay.orbs(target).is_empty()
	# The orb chime is a real sample, and first-person looking turns at 0.7 speed.
	var yaw_before=game.yaw;game.camera_look(Vector2(.1,0));var fps_turn=absf(game.yaw-yaw_before)
	checks.clutch_feel=game.sound.effect_samples.has("headshot") and game.sound.effect_samples.has("car-crash") and is_equal_approx(fps_turn,.1*float(game.career.data.settings.lookSensitivity)*ClutchPlay.LOOK_SCALE)
	game.yaw=PI*.5
	# His shots set off explosive barrels like any other hero's.
	var drum={"id":-77,"node":ExplosiveBarrels.model(game,game.player.position+Vector3(-6,0,0)),"fuse":-1.0,"asked":false}
	drum.node.position.y=game.world.height_at(drum.node.position.x,drum.node.position.z);game.barrels.append(drum)
	for i in range(2): await game.get_tree().physics_frame
	game.yaw=PI*.5;var aim_at=drum.node.position+Vector3.UP*.56;var eye_b=game.player.position+Vector3.UP*ClutchPlay.EYE
	game.pitch=-atan2(aim_at.y-eye_b.y,eye_b.distance_to(Vector3(aim_at.x,eye_b.y,aim_at.z)));ClutchPlay.place_camera(game,1.0/60.0)
	game.set_meta("test_trigger",true);ClutchPlay.trigger(game,gun);game.remove_meta("test_trigger")
	checks.clutch_barrels=float(drum.fuse)>=0.0
	game.barrels.erase(drum);drum.node.queue_free()
	# V: the aimbot swings the view onto the head, fires by itself at 5x, then
	# moves to the next enemy when the first dies.
	# The nearer enemy is behind him, out of view: the aimbot still takes it first.
	var second_spot=game.player.position+Vector3(0,0,5)
	game.spawn_enemy(6);var second=game.enemies[-1];second.node.position=second_spot;second.flying=false;second.hp=99999.0;second.maxHp=99999.0
	target.hp=99999.0
	game.trick_cooldown=0.0;var tricked=HeroTricks.use(game)
	var fired=0;var lock_hp=float(target.hp)
	for i in range(40):
		ClutchPlay.aimbot(game,1.0/60.0);ClutchPlay.place_camera(game,1.0/60.0)
		if ClutchPlay.trigger(game,gun): fired+=1
	var first_lock=ClutchPlay.lock_target==second
	var first_one=ClutchPlay.lock_target
	var dealt=(lock_hp-float(target.hp)) if first_one==target else (99999.0-float(second.hp))
	first_one.hp=0.0;first_one.dead=true
	for i in range(40): ClutchPlay.aimbot(game,1.0/60.0);ClutchPlay.place_camera(game,1.0/60.0)
	var switched=not ClutchPlay.lock_target.is_empty() and ClutchPlay.lock_target!=first_one and ClutchPlay.on_target(game)
	checks.clutch_aimbot=tricked and first_lock and fired>0 and dealt>=body_hit*ClutchPlay.LOCK_DAMAGE*.99 and switched
	ClutchPlay.lock_until=-1.0;ClutchPlay.lock_target={}
	checks.clutch_rules=not HeroRules.can_slam(game.hero) and HeroRules.can_jump(game.hero) and game.rules.banished.has("slamPower") and not game.rules.banished.has("jumpHeight")
	var dash_pool=[]
	for kind in ["item","skill"]:
		for i in range(6): dash_pool.append_array(game.rules.offers(kind,1.0,false,game.stats,game.equipped))
	checks.clutch_no_dash=not dash_pool.is_empty() and not dash_pool.any(func(o):return not o.get("effects",[]).is_empty() and (HeroRules.DASH_KEYS.has(str(o.effects[0].key)) or str(o.effects[0].key).begins_with("augment-dash-") or str(o.effects[0].key).begins_with("augment-slam-"))) and game.rules.banished.has("mut:frost_dash") and game.rules.banished.has("mut:wild_momentum") and not game.rules.banished.has("mut:frost_jump")
	# Shift: enemies lose sight of him, stop and do not attack.
	game.clear_entities();game.hp=game.stats.maxHp;game.invulnerable=0.0
	game.spawn_enemy(6);var stalker=game.enemies[-1];stalker.node.position=game.player.position+Vector3(4,0,0);stalker.node.position.y=game.world.height_at(stalker.node.position.x,stalker.node.position.z)+.1;stalker.flying=false;stalker.hp=99999.0;stalker.maxHp=99999.0
	ClutchPlay.sneaking=true
	var hunted=game.coop.target(stalker.node.position)
	var start=stalker.node.position;var hp_sneak=game.hp
	for i in range(90): game.update_combat(1.0/60.0)
	var moved=Vector2(stalker.node.position.x-start.x,stalker.node.position.z-start.z).length()
	checks.clutch_sneak=ClutchPlay.hidden(game) and bool(hunted.get("lost",false)) and moved<.3 and is_equal_approx(game.hp,hp_sneak) and is_equal_approx(ClutchPlay.speed_scale(game),ClutchPlay.SNEAK_SPEED)
	ClutchPlay.sneaking=false
	var seen=game.coop.target(stalker.node.position)
	checks.clutch_sneak=checks.clutch_sneak and not seen.get("lost",false)
	# The rope (November 2): C ropes the monster in front, which is stunned and
	# pulled after the hero; C again throws it, and it lands with a blast.
	game.coop.active=false;game.update.downed=false;game.mode="playing";CarryRescue.reset()
	game.clear_entities();game.spawn_enemy(8)
	var roped=game.enemies[-1];game.plain_enemy(roped);roped.hp=1e6;roped.maxHp=1e6
	var ahead=Lasso.forward(game);roped.node.position=game.player.position+ahead*4.0
	Input.action_press("carry");CarryRescue.tick(game,1.0/60.0);Input.action_release("carry");CarryRescue.tick(game,1.0/60.0)
	var caught=Lasso.mine==int(roped.net_id) and Lasso.held.has(0)
	game.player.position-=ahead*5.0;CarryRescue.tick(game,1.0/60.0)
	var pulled=float(roped.freeze)>0 and Vector3(roped.get("pull",Vector3.ZERO)).dot(-ahead)>0
	Input.action_press("carry");CarryRescue.tick(game,1.0/60.0);Input.action_release("carry")
	var thrown=Lasso.mine==-1 and Lasso.cooldown>0 and Lasso.flights.size()==1 and roped.get("thrown",false)
	for i in range(int(Lasso.FLY*60)+5): CarryRescue.tick(game,1.0/60.0)
	checks.lasso=caught and pulled and thrown and Lasso.flights.is_empty() and is_equal_approx(roped.hp,1e6) and not roped.get("thrown",false)
	game.player.position+=ahead*5.0;CarryRescue.reset();game.clear_entities()
	# Downed Clutch (November 2): his first-person gun leaves the screen, his body
	# shows again, the hidden HUD plates come back and the Block Drop room stays.
	game.mode="playing";game.update.downed=false;ClutchPlay.late(game,1.0/60.0);game.hud.update(0)
	var had_view=is_instance_valid(ClutchPlay.view) and not game.hud.clutch_hidden.is_empty()
	game.update.downed=true;game.avatar.visible=true;ClutchPlay.late(game,1.0/60.0);game.hud.update(0)
	checks.clutch_downed=had_view and ClutchPlay.view==null and game.avatar.visible and game.hud.clutch_hidden.is_empty() and game.hud.wait_room.visible
	game.update.downed=false
	# Four weapon slots (big update MB): keys 1-4 pick his held weapons; his
	# screen hides only the plates it replaces (cards, gold and level stay); his
	# gun damage rises from his own weapon rows.
	for id in ["shotgun","rail","rocket"]:
		for item in game.rules.data.weapons:
			if item.id==id: game.equip_weapon(item)
	var picked=[]
	for k in range(RunRules.WEAPON_CAP):
		var key=InputEventKey.new();key.physical_keycode=KEY_1+k;key.keycode=KEY_1+k;key.pressed=true;Input.parse_input_event(key);Input.flush_buffered_events()
		ClutchPlay.late(game,1.0/60.0);picked.append(ClutchPlay.active_slot)
		key=InputEventKey.new();key.physical_keycode=KEY_1+k;key.keycode=KEY_1+k;key.pressed=false;Input.parse_input_event(key);Input.flush_buffered_events()
	checks.clutch_four_slots=ClutchPlay.held(game).size()==RunRules.WEAPON_CAP and picked==range(RunRules.WEAPON_CAP)
	ClutchPlay.active_slot=0;game.hud.update(0)
	checks.clutch_hud_keeps=ClutchPlay.first_person(game) and game.hud.card_bar.visible and not game.hud.weapons.visible and game.hud.clutch_hidden.has(game.hud.weapons) and game.hud.root.get_children().any(func(w):return w.name=="EdgeLevel" and w.visible)
	game.damage_numbers.clear();game.record_damage_number(-5,30,"hit",game.player.position,"gun");game.hud.update(0)
	var row=game.hud.clutch_hud.slot_rect("gun");var number=game.hud.damage_labels[0].get_global_rect() if not game.hud.damage_labels.is_empty() else Rect2()
	checks.clutch_numbers=row.size!=Vector2.ZERO and absf(number.get_center().x-row.get_center().x)<row.size.x*.5+40 and number.end.y<=row.position.y+1
	game.damage_numbers.clear()
	# The AK-47 is automatic (10 rounds a second), 30 to a magazine, then a
	# 2.4 s reload with its own sound; over a full cycle it deals what the old
	# one-a-second rifle did. No tracer beams.
	ClutchPlay.ammo=ClutchPlay.MAG;ClutchPlay.reload_left=0.0;ClutchPlay.active_slot=0
	var ak=ClutchPlay.active_weapon(game);game.set_meta("test_trigger",true)
	var rounds=0
	for i in range(ClutchPlay.MAG+5):
		if ClutchPlay.trigger(game,ak): rounds+=1
	var empty=not ClutchPlay.trigger(game,ak) and ClutchPlay.reloading()
	for i in range(int(ClutchPlay.RELOAD*60)+2): ClutchPlay.late(game,1.0/60.0)
	var refilled=ClutchPlay.ammo==ClutchPlay.MAG and not ClutchPlay.reloading() and ClutchPlay.trigger(game,ak)
	game.remove_meta("test_trigger")
	var cycle=ClutchPlay.MAG/ClutchPlay.AK_RATE+ClutchPlay.RELOAD
	var same_dps=is_equal_approx(ClutchPlay.MAG*ClutchPlay.AK_SHARE/cycle,1.0)
	checks.clutch_ak=is_equal_approx(ClutchPlay.interval(game,ak),.1) and rounds==ClutchPlay.MAG and empty and refilled and same_dps and game.sound.effect_samples.has("ak-reload") and is_equal_approx(ClutchPlay.LOOK_SCALE,.6)
	ClutchPlay.ammo=ClutchPlay.MAG;ClutchPlay.reload_left=0.0
	ClutchPlay.reset()
	check_recovery(game,checks)
	check_progression(game,checks)
	game.clear_entities()
	game.select_hero(saved_hero)
	return checks

static func check_progression(g,checks):
	use(g,"white-supra")
	var shop=g.update
	g.gold=1000
	g.player.position=shop.merchant.position
	shop.interact()
	shop.shop_action("lock",1)
	var held=shop.merchant_item(1,g.equipped)
	var cost=shop.merchant_price(1)
	for i in range(5): shop.shop_action("roll",0)
	checks.escalating_cost=g.gold==770 and shop.shelf.cost()==80
	g.enter_realm(1);g.mode="merchant"
	checks.reserve_travel=shop.merchant_price(1)==cost and shop.merchant_item(1,g.equipped)==held and shop.shelf.cost()==10
	shop.purchase(1);shop.purchase(1)
	checks.reserved_once=g.gold==770-cost and shop.shelf.locked==-1
	var legend=shop.merchant_item(3,g.equipped)
	var coins=g.gold
	g.gold=0;shop.purchase(3)
	checks.empty_wallet=not shop.shelf.sold.has(3)
	g.gold=coins;shop.purchase(3)
	checks.fixed_legend=shop.shelf.sold.has(3) and g.deals.has(legend.deal)
	if checks.fixed_legend: shop.sell(g.owned.back())
	var turret=g.rules.data.weapons.filter(func(w):return w.id=="turret")[0].duplicate(true)
	turret.kind="weapon";turret.strength=1.0;g.equip_weapon(turret)
	var deployed=g.equipped.back().node
	shop.sell(g.equipped.back())
	checks.sell_turret=is_instance_valid(deployed) and deployed.is_queued_for_deletion() and not g.equipped.any(func(w):return w.id=="turret")
	var base=g.stats.armor
	shop.grant({"id":"test","name":"Armor","kind":"item","family":"Test","effects":[{"key":"armor","amount":3.0}]})
	g.stats.armor+=5
	shop.sell(g.owned.back())
	checks.recycle_stack=g.stats.armor==base+5
	g.stats.shield=40;g.stats.regen=2;g.stats.lifesteal=0
	var max_hp=g.stats.maxHp
	var initial=g.stat("damage")
	var speed=g.stat("speed")
	var armor=g.stat("armor")
	var rate=g.stat("rate")
	var luck=g.stat("luck")
	for id in Bargains.LIST:
		var item=Bargains.make(id)
		shop.grant(item)
		match id:
			"glass": checks.glass=is_equal_approx(g.stat("damage"),initial*2) and is_equal_approx(g.stats.maxHp,max_hp*.6) and g.hp<=g.stats.maxHp
			"crown": checks.crown=is_equal_approx(g.stat("speed"),speed*.75) and g.stat("armor")==armor+30
			"heart": checks.heart=is_equal_approx(g.stat("damage"),initial*.75)
			"blood": checks.blood=g.stat("regen")==0 and g.stat("lifesteal")>=.15
			"engine": checks.engine=g.stat("rate")>rate
			"battery":
				g.mode="playing";g.shield_hp=10;g.shield_delay=0;g._physics_process(1./60.)
				checks.battery=is_equal_approx(g.stats.maxHp,max_hp*.7) and is_equal_approx(g.shield_hp,10.+8./60.)
				g.mode="merchant"
			"clock": checks.clock_penalty=g.events.deal_clock
			"disaster": checks.disaster=g.stat("luck")>luck and g.events.deal_disaster
		var hp=g.hp
		shop.sell(item)
		checks["undo_"+id]=not g.deals.has(id) and is_equal_approx(g.stats.maxHp,max_hp) and g.hp==hp
	g.offer_kind="item";g.offer_source="chest";g.offer_elite=true
	var choices=[]
	for roll in range(75):
		g.offer_rerolls=roll
		choices=g.roll_offers()
		if choices.size()>1 and choices.back().has("deal"): break
	checks.chest_option=choices.size()>1 and choices.back().has("deal") and not choices.front().has("deal")
	if checks.chest_option:
		g.mode="offer";g.offers=choices;g.choose_offer(choices.size()-1)
		checks.chest_granted=g.deals.has(choices.back().deal)
	checks.no_bubble_cost=not Bargains.valid("glass","bathtub",g.equipped,g.stats,{})
	g.mode="playing";g.clear_entities();g.spawn_enemy(12)
	var enemy=g.enemies.back()
	enemy.hp=7
	g.hurt_enemy(enemy,100,"hit","pet")
	checks.pet_effective=g.journal.current.damage.get("pet",0)==7

static func check_recovery(game,checks):
	use(game,"white-supra")
	game.equipped.clear()
	game.stats.dodge=0;game.stats.shield=40;game.shield_hp=30
	game.stats.regen=60;game.stats.lifesteal=.5
	game.hp=game.stats.maxHp
	for i in range(4):
		game.spawn_enemy(12)
		game.kill_enemy(game.enemies.back(),"hit")
	game.invulnerable=0
	game.take_damage(10)
	checks.combo_shield_hit=game.hp==game.stats.maxHp and game.shield_hp==20 and game.hud.combo.count==0 and game.hud.combo.best==4 and not game.hud.combo.number.visible
	game.hp-=.25
	game._physics_process(1./60.)
	checks.regen_hp_only=game.hp==game.stats.maxHp and game.shield_hp==20 and game.shield_delay>3.9
	game.spawn_enemy(12)
	var enemy=game.enemies.back()
	enemy.hp=1000;enemy.maxHp=1000
	game.stats.relicPillow=.75
	game.hp-=2
	game.hit_enemy(enemy,{"kind":"gun","damage":12.})
	checks.lifesteal_hp_only=game.hp==game.stats.maxHp and game.shield_hp==20
	game.hit_stop=0
	game.shield_hp=20;game.shield_delay=.01
	game._physics_process(1./60.)
	checks.shield_own_regen=is_equal_approx(game.shield_hp,20.+4./60.)
	game.hud.combo.kill()
	var streak=game.hud.combo.count
	game.invulnerable=1
	game.take_damage(10)
	checks.combo_invulnerable=streak>0 and game.hud.combo.count==streak
	game.invulnerable=0;game.shield_hp=2
	game.take_damage(3)
	game.heal(1)
	checks.combo_after_heal=game.hud.combo.count==0 and game.hp==game.stats.maxHp
	use(game,"bathtub")
	game.stats.dodge=0;game.invulnerable=0
	game.hud.combo.kill()
	var bubble=game.shield_hp
	game.take_damage(2)
	checks.combo_bubbles=game.hud.combo.count==0 and game.shield_hp==bubble-2
