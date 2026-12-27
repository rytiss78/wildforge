extends RefCounted
static func capture(game,name: String) -> bool:
	game.hud.update(0)
	for i in range(5): await game.get_tree().process_frame
	await RenderingServer.frame_post_draw
	return game.get_viewport().get_texture().get_image().save_png("user://feedback-"+name+".png")==OK
static func run(game):
	seed(151);AudioServer.set_bus_volume_db(0,-80);game.start_run(151);game.set_physics_process(false);game.camera_locked=true;game.clear_entities()
	var checks={};var origin=game.player.position
	game.camera.position=origin+Vector3(12,15,18);game.camera.look_at(origin)
	game.hud.close()
	for i in range(80):
		var p=origin+Vector3((i%10)*.65-3,.3,(i/10)*.65-2)
		game.spawn_pickup(p,"gold" if i%2==0 else "xp",1)
		var pickup=game.pickups[-1];pickup.node.position=p;pickup.base_y=origin.y;pickup.settled=true
	checks.pickups_before=await capture(game,"pickups-before")
	game.merge_xp_orbs()
	checks.merge_far=game.pickups.size()<=8 and game.pickups.reduce(func(v,p):return v+p.value,0)==80
	checks.merge_xp_cap=game.pickups.filter(func(p):return p.kind=="xp").all(func(p):return p.value<=maxf(12,game.xp_target*.4))
	checks.pickups_after=await capture(game,"pickups-after")
	for id in ["extra-hop-skill","jump-boots-skill","feather-soles-skill","slam-stone-skill","wide-slam-skill","bounce-pad-skill","attraction-pulse-skill","repulsion-pulse-skill"]:
		var item=game.rules.loot_by_id[id].duplicate(true);item.name=item.title;item.tier=1;game.owned.append(item)
	game.hud.update_skill_strip();checks.skill_strip=game.hud.skill_strip.get_child_count()==8
	game.update.show_ping({"realm":game.realm,"position":CoopSession.array(origin+Vector3(40,0,40)),"label":"TREASURE"})
	checks.ping=game.update.pings.size()==1 and game.sound.ui_voice.playing
	checks.hud=await capture(game,"hud-ping")
	# Late run with more unique items than one screen-wide row, including a stack.
	var prior=game.owned.duplicate()
	var known={}
	for item in game.owned: known[item.id]=true
	for item in game.rules.data.loot:
		if item.kind!="skill" or known.has(item.id): continue
		known[item.id]=true
		game.owned.append(item)
		if known.size()==65: break
	game.owned.append(game.owned[0])
	for stat in Loadout.CARDS.keys().slice(0,4): game.cards[stat]=3
	for id in ["gun","shotgun","ice","disc","rail"]:
		if game.equipped.size()>=Loadout.WEAPON_SLOTS: break
		var weapon=ContentExpansion.weapon(id).duplicate(true);weapon.kind="weapon";weapon.strength=1.
		game.equip_weapon(weapon)
	await capture(game,"inventory")
	for weapon in game.equipped:
		for i in range(4): game.record_damage_number(i+100,1234+i*121,"crit" if i==1 else "hit",origin,weapon.id)
	checks.late_hud=await capture(game,"late-hud")
	var tiles=game.hud.skill_strip.get_children()
	var bounds=game.get_viewport().get_visible_rect()
	checks.all_items=tiles.size()==65 and tiles.all(func(tile):return tile.get_child(0) is PowerIcon and bounds.encloses(tile.get_global_rect()))
	checks.item_rows=tiles.back().position.y>tiles.front().position.y and tiles.front().global_position.y>=game.hud.weapons.get_global_rect().end.y
	var values=game.hud.damage_labels.filter(func(n):return n.visible)
	checks.separate_damage=values.size()==16
	for i in range(values.size()):
		for j in range(i):
			if values[i].get_global_rect().intersects(values[j].get_global_rect()): checks.separate_damage=false
	game.damage_numbers.clear()
	for i in range(20): game.record_damage_number(i+500,10000,"hit",origin,game.equipped[0].id)
	game.hud.update(0)
	var burst=game.hud.damage_labels.filter(func(n):return n.visible)
	checks.burst_total=burst.size()==5 and burst.any(func(n):return n.text=="Σ160000") and game.damage_numbers.size()==20
	game.owned.assign(prior);game.cards.clear();game.damage_numbers.clear()
	game.hud.build_menu();checks.simple=await capture(game,"simple")
	game.damage_sources={"gun":120,"mutation:bloom":85,"mutation:storm":65,"effect:poison":35}
	game.hud.run_report_menu();checks.report=await capture(game,"report")
	game.damage_sources={"effect:rift_dash":140,"effect:gravity_rift":88,"effect:shine_shell":65,"effect:thermal_shock":44}
	game.hud.run_report_menu();checks.indirect_report=await capture(game,"indirect-report")
	game.hud.show_offers(game.owned.slice(0,5),"level");checks.cards=await capture(game,"cards")
	checks.all_skill_art=game.rules.data.loot.filter(func(i):return i.kind=="skill").all(func(i):return ResourceLoader.exists("res://assets/illustrated/content/"+i.id+".svg"))
	game.sound.boss_voice_last=-100;var before=game.sound.boss_voice_count
	game.spawn_enemy(8,true);var boss=game.enemies[-1];boss.hp=10000
	for i in range(50): game.hurt_enemy(boss,1,"hit","gun")
	checks.boss_voice_budget=game.sound.boss_voice_count==before+1
	var status_before=game.sound.sfx_index
	for i in range(100):
		boss.poison=0;game.hurt_enemy(boss,.01,"poison")
	checks.poison_hit_audio_budget=game.sound.sfx_index==status_before and game.sound.boss_voice_count==before+1
	checks.boss_voice_assets=true
	for i in range(4): checks.boss_voice_assets=checks.boss_voice_assets and load("res://assets/voices/boss_lt_%d.wav" % i).get_length()>.5
	# A poor latest run must survive score-table trimming and a disk reload.
	game.elapsed=61;game.death_count=2;game.record_run(false)
	var latest=game.career.data.lastRun.duplicate(true)
	for i in range(100):
		var high=latest.duplicate(true);high.id="history-fixture-"+str(i);high.kills=100000
		game.career.score(high)
	var poor=latest.duplicate(true);poor.id="recent-poor";poor.kills=0
	game.career.score(poor)
	var restored=CareerProfile.new(game.rules.data,true)
	checks.last_run_survives_trim=restored.data.lastRun.id=="recent-poor" and not restored.data.scores.any(func(r):return r.id=="recent-poor")
	checks.record_persists=restored.data.runRecords.kills==100000 and restored.data.lastRun.previousRecords.kills==100000
	checks.deaths_persist=restored.data.lastRun.deaths==2 and restored.data.total.deaths==2
	# Remove the 100 fixture runs again: later exported reviews share this profile,
	# and a full table of fixtures pushed their runs out (progression `persisted`).
	restored.data.scores=restored.data.scores.filter(func(r):return not str(r.id).begins_with("history-fixture-"));restored.dirty=true;restored.save()
	game.career=restored;game.hud.start_menu()
	for repeat in range(2):
		var picks=game.hud.menu_controls().filter(func(c):return c is Button and c.text=="Last run")
		checks["last_run_button_"+str(repeat)]=picks.size()==1
		if not picks.is_empty(): picks[0].pressed.emit()
		checks["last_run_capture_"+str(repeat)]=await capture(game,"last-run")
		var back=game.hud.menu_controls().filter(func(c):return c is Button and c.text=="BACK")
		if not back.is_empty(): back[0].pressed.emit()
	await review_single_rewards(game,checks)
	await review_hits(game,checks)
	await review_merchant(game,checks)
	await review_materials(game,checks)
	await review_whisper_fields(game,checks)
	print("FEEDBACK_REVIEW "+JSON.stringify(checks));game.get_tree().quit(0 if not checks.values().has(false) else 1)

static func review_merchant(g,checks):
	g.start_run(407)
	g.set_physics_process(false)
	g.set_process(false)
	g.clear_entities()
	g.hud.close()
	var spawn=g.player.position
	g.player.position=g.update.merchant.position+Vector3.RIGHT*2
	for visit in range(2):
		g.interact()
		checks["merchant_"+str(visit)]=g.mode=="merchant" and await capture(g,"merchant-"+str(visit))
		var leave=g.hud.menu_controls().filter(func(c):return c is Button and c.text=="LEAVE")
		if not leave.is_empty():
			leave[0].grab_focus()
			leave[0].pressed.emit()
		checks["merchant_exit_"+str(visit)]=g.mode=="playing"
	g.player.position=spawn

static func review_materials(g,checks):
	g.hud.visible=false
	g.avatar.visible=false
	g.pet.visible=false
	var origin=g.player.position
	for i in range(24): g.world.stream(origin)
	var models=["bee","rubber_duck_toy","pipe_wrench"]
	var rigs=[]
	for i in range(models.size()):
		var rig=ActorRig.new()
		rig.setup(models[i])
		checks["rig_"+models[i]]=rig.solid!=null
		g.add_child(rig)
		rigs.append(rig)
		rig.position=origin+Vector3.RIGHT*(i-1)*1.75
		rig.position.y=g.world.height_at(rig.position.x,rig.position.z)
		rig.set_health(.5)
		rig.animate(.1,Vector3.ZERO,true)
	origin.y=g.world.height_at(origin.x,origin.z)
	for view in ["day","shade","play"]:
		g.world.sun_light.visible=view!="shade"
		g.camera.position=origin+(Vector3(0,4.5,11) if view=="play" else Vector3(.65,1.56,-4.2))
		g.camera.look_at(origin+Vector3.UP*.87)
		checks["hero_"+view]=await capture(g,"hero-"+view)
	for rig in rigs: rig.queue_free()

static func review_whisper_fields(g,checks):
	# Former Starfall landmark, now Whisper Fields. Use the normal chase camera.
	g.enter_realm(RealmWorld.MAP_BIOMES.find(5),false)
	g.clear_entities()
	g.avatar.visible=true
	g.camera_locked=false
	g.yaw=0
	g.pitch=.3
	var p=g.world.landmarks[5]+Vector3(0,0,14)
	p.y=g.world.height_at(p.x,p.z)+.1
	g.player.position=p
	g.player.velocity=Vector3.ZERO
	for i in range(90):
		g.world.stream(p)
		g._process(.016)
	checks.whisper_fields=g.world.biome_at(p)==5 and await capture(g,"whisper-fields")

static func review_single_rewards(g,checks):
	g.start_run(151)
	g.set_physics_process(false)
	g.spawn_clock=1e9
	g.clear_entities()
	for milestone in [2,5,8]:
		g.level=milestone-1;g.level_choice_cooldown=0;g.xp=g.xp_target
		g.level_up()
		for i in range(500):
			await g.get_tree().process_frame
			if g.mode=="offer" and g.hud.offer_guard<=0: break
		checks["offers_"+str(milestone)]=g.mode=="offer" and g.hud.cards.size()==g.offers.size() and not g.offers.is_empty()
		if not checks["offers_"+str(milestone)]: return
		var pick=0
		var labels=g.hud.modal.find_children("*","Label",true,false)
		checks["simple_"+str(milestone)]=not labels.any(func(l):return l.text.contains("WILDCAST") or l.text.contains("→") or l.text.contains("Pairs with"))
		g.hud.cards[pick].grab_focus()
		checks["single_view_"+str(milestone)]=await capture(g,"single-"+str(milestone))
		checks["fit_"+str(milestone)]=g.hud.cards.all(func(card):
			var column=card.get_child(0)
			return column.position.y+column.size.y<=card.size.y)
		g.hud.cards[pick].pressed.emit()
		checks["picked_"+str(milestone)]=g.mode=="playing"
		if not checks["picked_"+str(milestone)]: return

static func review_hits(g,checks):
	g.start_run(180)
	g.clear_entities()
	g.camera_locked=true
	g.set_physics_process(false)
	var origin=g.player.position
	g.camera.position=origin+Vector3(0,3.8,7.8)
	g.camera.look_at(origin+Vector3(1,.8,0))
	g.spawn_enemy(3)
	var enemy=g.enemies[-1]
	enemy.node.position=origin+Vector3(2.8,0,0)
	enemy.hp=1000.;enemy.maxHp=1000.
	var rig=enemy.node.get_meta("rig")
	g.stats.dodge=0.
	g.shield_hp=25
	g.invulnerable=0.
	var hp=g.hp
	checks.resting=await capture(g,"before-hit")
	g.hurt_enemy(enemy,2.,"hit","gun")
	g.take_damage(5,enemy.node.position)
	checks.shield_flash=g.avatar.flash_time>0 and g.hp==hp and g.shield_hp==20 and not g.avatar.flash_parts.is_empty()
	checks.enemy_flash=rig.flash_time>0 and rig.batched!=null and rig.batched.get_shader_parameter("hit_flash")>0.
	await RenderingServer.frame_post_draw
	checks.hit_picture=g.get_viewport().get_texture().get_image().save_png("user://feedback-hit.png")==OK
	await g.get_tree().create_timer(.25).timeout
	checks.cleared=rig.flash_time==0. and g.avatar.flash_time==0. and g.avatar.flash_parts.is_empty() and rig.batched.get_shader_parameter("hit_flash")==0.
	g.invulnerable=1.
	g.take_damage(5)
	checks.no_false_hit=g.avatar.flash_time==0.
	g.invulnerable=0.;g.shield_hp=0.
	g.take_damage(5)
	checks.life_flash=g.hp<hp and g.avatar.flash_time>0.
