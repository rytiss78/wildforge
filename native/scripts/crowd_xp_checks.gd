extends RefCounted

static func run(game: Node3D):
	AudioServer.set_bus_volume_db(0,-80)
	game.start_run(407);game.set_physics_process(false);game.set_process(false);game.mode="playing"
	game.clear_entities();game.equipped.clear();game.spawn_clock=99999
	var checks={}
	# Revised pacing uses sublinear strength rewards, bounded to avoid burst levels.
	checks.stronger_more_xp=game.enemy_xp_reward({"maxHp":92,"damage":2})>game.enemy_xp_reward({"maxHp":23,"damage":1}) and game.enemy_xp_reward({"maxHp":50000,"damage":4})<=5
	checks.boss_more_xp=game.enemy_xp_reward({"maxHp":500,"damage":1})>game.enemy_xp_reward({"maxHp":92,"damage":2})
	var p=game.player.position+Vector3(12,5,0)
	game.spawn_pickup(p,"xp",1.5);game.spawn_pickup(p+Vector3(.1,0,0),"xp",6);game.spawn_pickup(p+Vector3(0,2,0),"xp",3);game.spawn_pickup(p,"gold",2)
	game.merge_xp_orbs()
	checks.airborne_separate=game.pickups.size()==4
	# The merge pass only considers settled drops on the same elevation.
	for drop in game.pickups: drop.settled=true
	game.merge_xp_orbs()
	checks.touch_merges=game.pickups.size()==3 and game.pickups.filter(func(v):return v.kind=="xp" and v.value==7.5).size()==1
	checks.value_conserved=is_equal_approx(game.pickups.filter(func(v):return v.kind=="xp").reduce(func(total,v):return total+v.value,0.0),10.5)
	checks.vertical_gap_not_merged=game.pickups.filter(func(v):return v.kind=="xp" and v.value==3).size()==1
	checks.gold_separate=game.pickups.filter(func(v):return v.kind=="gold" and v.value==2).size()==1
	var blob=game.pickups.filter(func(v):return v.kind=="xp" and v.value==7.5)[0]
	checks.bigger_glowing=blob.radius>.12 and blob.node.material_override.emission_enabled
	blob.settled=false;blob.velocity=Vector3.ZERO
	for frame in range(180): game.update_pickups(1.0/60)
	checks.merged_lands=blob.settled and absf(blob.node.position.y-game.world.height_at(blob.node.position.x,blob.node.position.z)-blob.radius-.01)<.01
	# XP is rounded per collected orb, after the hero's XP multiplier.
	var gain=game.stat("xpGain")
	var expected=roundi(blob.value*gain)
	var earned=game.xp
	game.player.position=blob.node.position;game.update_pickups(.01)
	var remaining=game.pickups.filter(func(v):return v.kind=="xp").reduce(func(total,v):return total+roundi(v.value*gain),0)
	checks.collection_correct=game.xp-earned==expected and remaining==roundi(3.*gain)
	game.clear_entities();game.player.position=Vector3(0,game.world.height_at(0,0)+.3,0)
	var kills=game.kills
	# Wave survivors must retain their identities when another wave arrives,
	# even beyond the old 125-actor and 2048-wheel thresholds.
	game.spawn_enemy(20,true)
	var boss=game.enemies[0]
	game.spawn_enemy(20)
	var survivor=game.enemies[1]
	survivor.node.position=Vector3(175,game.world.height_at(175,0),0)
	var old_hp=survivor.hp
	for i in range(129): game.spawn_enemy(18+i%20)
	var originals=game.enemies.duplicate()
	game.spawn_formation()
	checks.formations_continue=originals.size()>125 and game.enemies.size()>originals.size()
	game.realm_time=RealmWorld.MAP_SECONDS;game.Journey.tick(game)
	game.events.wave_budget=2052
	for i in range(684): game.Journey.spawn_tide(game)
	var first_wave=game.enemies.duplicate()
	game.realm_time+=40.;game.Journey.tick(game);game.Journey.spawn_tide(game)
	for frame in range(5): game.update_combat(1./60)
	var alive={}
	for enemy in game.enemies:
		if not enemy.dead: alive[enemy.net_id]=true
	checks.uncapped_waves=first_wave.size()>2048 and alive.size()>first_wave.size() and first_wave.all(func(e):return alive.has(e.net_id))
	checks.far_pursuit=survivor.node.position.x<175 and survivor.hp==old_hp and not survivor.dead
	checks.boss_protected=boss.boss and not boss.dead
	checks.no_free_kill_rewards=game.kills==kills and game.pickups.is_empty()
	var pages=game.coop.snapshot_packets().filter(func(packet):return packet.type=="world_ids" and packet.kind=="actors")
	checks.paged_ids=pages.size()>1 and pages.all(func(packet):return var_to_bytes(packet).size()<1300)
	pages.reverse()
	var original_count=alive.size()
	for page in pages: game.coop.receive_actor_ids(page,page.seq)
	checks.reordered_ids=game.enemies.size()==original_count and game.enemies.all(func(e):return not e.dead)
	game.coop.receive_actor_ids(pages[0],pages[0].seq+1)
	checks.lost_page_keeps_enemies=game.enemies.all(func(e):return not e.dead)
	# Count damage from actual well pulses and simultaneous burns in the
	# large-swarm scheduler. Check every ID as well as the HUD totals.
	var wheels=game.enemies.filter(func(e):return e.model=="sun_eater")
	var center=game.player.position+Vector3.RIGHT*12.
	center.y=game.world.height_at(center.x,center.z)
	for enemy in game.enemies:
		if enemy.model!="sun_eater": enemy.node.position=game.player.position+Vector3.LEFT*40.
	var start_damage=game.update.run_damage
	var start_party=game.update.party_damage
	var start_time=game.swarm_time
	for enemy in wheels:
		enemy.hp=1000.;enemy.maxHp=1000.
		enemy.fire=3.;enemy.poison=2.;enemy.status_time=5.;enemy.dot_clock=0.
		enemy.node.position=center+Vector3.RIGHT*3.
		enemy.speed=0.
	game.spawn_clock=9999
	preload("res://scripts/skill_book.gd").start(game,"blackhole",game.player.position,center,1.,25.,"blackhole",false,1,false)
	for frame in range(12): game.update_combat(1./30,1./60)
	var removed=0.
	var pulled=0
	var damaged=0
	for enemy in wheels:
		removed+=1000.-enemy.hp
		if enemy.node.position.x<center.x+2.9 and enemy.node.get_meta("rig").last_update>start_time: pulled+=1
		if enemy.hp<999.: damaged+=1
	checks.all_pulled=pulled==wheels.size() and wheels.size()>2048
	checks.all_damaged=damaged==wheels.size()
	checks.dot_credit=game.damage_sources.get("effect:poison",0)>0 and game.damage_sources.get("effect:fire",0)>0
	checks.well_credit=is_equal_approx(float(game.damage_sources.get("blackhole",0)),2.*wheels.size())
	checks.hit_totals=is_equal_approx(removed,game.update.run_damage-start_damage) and is_equal_approx(removed,game.update.party_damage-start_party)
	print("Swarm damage ",removed," credited ",game.update.run_damage-start_damage," sources ",game.damage_sources," pulled ",pulled," of ",wheels.size())
	game.clear_entities();game.events.clear();game.realm_time=0.;game.spawn_clock=99999;game.formation_clock=99999
	# Real capsule movement against a wall with a group, rather than a mock steering check.
	game.player.position=Vector3(0,game.world.height_at(0,0)+.3,-12)
	var wall=StaticBody3D.new();wall.set_meta("natural_obstacle",true);wall.collision_layer=1;game.add_child(wall)
	var collider=CollisionShape3D.new();var box=BoxShape3D.new();box.size=Vector3(32,5,1);collider.shape=box;wall.add_child(collider);wall.position=Vector3(0,game.world.height_at(0,0)+2.5,0)
	var starts={}
	var climbed={}
	for i in range(12):
		game.spawn_enemy(20,false,Vector3.INF,false,false,-1,CreatureBook.SUN_EATER if i%2 else 0)
		if game.enemies.is_empty(): continue
		var enemy=game.enemies[-1];enemy.flying=false;enemy.behavior="walk";enemy.speed=3;enemy.node.position=Vector3((i%4-1.5)*1.7,game.world.height_at(0,8)+.3,8+(i/4)*2.5);starts[enemy.net_id]=enemy.node.position
	await game.get_tree().physics_frame
	for frame in range(600):
		game.update_combat(1.0/60)
		for enemy in game.enemies:
			if enemy.get("surface_attached",false) and absf(enemy.node.position.z)<1. and enemy.node.position.y>wall.position.y: climbed[enemy.net_id]=true
		await game.get_tree().physics_frame
	var progressed=0
	for enemy in game.enemies:
		if starts.has(enemy.net_id) and enemy.node.position.z< -2 and enemy.node.position.y<wall.position.y: progressed+=1
	checks.all_climbed=climbed.size()==12
	checks.all_crossed=progressed==12
	print("Climbed ",climbed.size())
	print("CROWD_XP_CHECK "+JSON.stringify(checks)+" progressed="+str(progressed))
	wall.queue_free();game.clear_entities();game.sound.active=false
	for child in game.sound.get_children():
		if child is AudioStreamPlayer or child is AudioStreamPlayer3D: child.stop();child.stream=null
	await game.get_tree().create_timer(.3).timeout
	game.get_tree().quit(0 if checks.values().all(func(ok):return ok) else 1)
