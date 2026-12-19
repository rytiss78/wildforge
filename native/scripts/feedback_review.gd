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
	game.damage_sources={"gun":120,"effect:poison":35};game.hud.run_report_menu();checks.report=await capture(game,"report")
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
	await review_wildcasts(game,checks)
	print("FEEDBACK_REVIEW "+JSON.stringify(checks));game.get_tree().quit(0 if not checks.values().has(false) else 1)

static func review_wildcasts(g,checks):
	g.start_run(151)
	g.set_physics_process(false)
	g.spawn_clock=1e9
	g.clear_entities()
	var book=g.wildcasts
	for milestone in [2,5,8]:
		g.level=milestone-1;g.level_choice_cooldown=0;g.xp=g.xp_target
		g.level_up()
		for i in range(500):
			await g.get_tree().process_frame
			if g.mode=="offer" and g.hud.offer_guard<=0: break
		checks["draft_"+str(milestone)]=g.mode=="offer" and book.draft.size()==g.offers.size() and not book.draft.is_empty()
		if not checks["draft_"+str(milestone)]: return
		var pick=0
		for i in range(book.draft.size()):
			var choice=book.draft[i].choice
			if choice.get("upgrade","")=="relay" or choice.get("trigger","") in ["clock","pack","dash"]: pick=i
		g.hud.cards[pick].grab_focus()
		checks["wild_view_"+str(milestone)]=await capture(g,"wild-"+str(milestone))
		checks["fit_"+str(milestone)]=g.hud.cards.all(func(card):
			var column=card.get_child(0)
			return column.position.y+column.size.y<=card.size.y)
		g.hud.cards[pick].pressed.emit()
		checks["picked_"+str(milestone)]=book.stage()==1+(milestone-2)/3 and g.mode=="playing"
		if not checks["picked_"+str(milestone)]: return
	checks.distinct_links=book.links[0].spell!=book.links[1].spell and book.links[0].trigger!=book.links[1].trigger
	for i in range(3):
		g.spawn_enemy(14+i)
		var enemy=g.enemies[-1]
		var at=g.player.position+Vector3(i-1,0,-3);at.y=g.world.height_at(at.x,at.z)
		enemy.node.position=at;enemy.hp=100000;enemy.maxHp=100000;enemy.speed=0.;enemy.damage=0.
	g.crowd_build()
	for i in range(3):
		var link=book.links[i%2]
		g.elapsed+=9.
		if link.trigger=="dash": g.dash_cooldown=0.;g.dash()
		elif link.trigger=="hit":
			for j in range(10): g.credit_damage(g.equipped[0].id,2.)
		elif link.trigger=="stride":
			for j in range(7):
				g.player.position.x+=4.*(1 if j%2==0 else -1)
				book.tick(g)
		else:
			for j in range(int(book.TRIGGERS[link.trigger][1])): book.charge(link.trigger)
		book.tick(g)
		var fired=book.total
		book.tick(g)
		checks["cast_"+str(i)]=fired==i+1 and book.total==fired
		for j in range(225): SkillBook.tick(g,1./60.)
	checks.relay=book.finish=="relay" and book.links[0].casts+book.links[1].casts==4
	checks.wild_damage=g.damage_sources.keys().any(func(k):return str(k).begins_with("wildcast:"))
	g.damage_numbers.clear()
	for link in book.links:
		for id in range(3): g.record_damage_number(id,10.,"hit",Vector3.ZERO,"wildcast:"+link.spell)
	checks.wild_numbers=g.damage_numbers.size()==2 and g.damage_numbers.all(func(d):return d.value==30 and g.hud.card_bar.wildcast_slot(d.weapon_id).has_area())
	checks.wild_hud=await capture(g,"wild-hud")
	g.hud.pause_menu()
	var buttons=g.hud.menu_controls().filter(func(c):return c is Button and c.text=="HERO STATS & EQUIPMENT")
	if not buttons.is_empty(): buttons[0].pressed.emit()
	checks.wild_build=g.mode=="build" and await capture(g,"wild-build")
	g.start_run(152)
	checks.new_draft=g.wildcasts.stage()==0 and g.wildcasts.total==0
