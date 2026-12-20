extends RefCounted

static func activate(game,caption: String):
	var control=game.hud.menu_controls().filter(func(c):return c is Button and c.text==caption)[0]
	control.grab_focus()
	game.hud.controller_accept()

static func expect(value: bool,label: String) -> bool:
	if not value: print("UI_ASSERT_FAILED: "+label)
	return value

static func capture(game, name: String) -> bool:
	for frame in range(4): await game.get_tree().process_frame
	await RenderingServer.frame_post_draw
	var path="user://ui-"+name+".png"
	var error=game.get_viewport().get_texture().get_image().save_png(path)
	print("UI_CAPTURE "+name+" "+str(error))
	return error==OK

static func seed_party_options(game, options: Array, source: String):
	game.party_seen.clear()
	for player_id in range(1,5):
		var player_options=[]
		for offset in range(options.size()):
			var item=options[(offset+player_id)%options.size()]
			player_options.append({"id":str(item.id),"name":str(item.name)})
		game.party_seen[str(player_id)]={"player_id":player_id,"name":"Review Player "+str(player_id),"reward_id":game.party_reward_id,"source":source,"options":player_options,"selected_id":str(player_options[1].id),"selected_name":str(player_options[1].name)}

static func run(game):
	if DisplayServer.get_name()=="headless": game.get_tree().quit(1);return
	AudioServer.set_bus_volume_db(0,-80)
	game.set_physics_process(false)
	var okay=await capture(game,"menu")
	var version=game.hud.modal.find_child("ReleaseVersion",true,false)
	okay=expect(version!=null and version.text.contains(str(ProjectSettings.get_setting("application/config/version"))) and version.text.contains("BUILD "+str(ProjectSettings.get_setting("application/config/build_number"))),"main menu version/build metadata") and okay
	okay=expect(version!=null and game.get_viewport().get_visible_rect().encloses(version.get_global_rect()),"version label within viewport") and okay
	var about=game.hud.menu_controls().filter(func(c):return c is Button and c.text=="Settings")[0]
	about.pressed.emit();okay=expect(await capture(game,"about"),"ui assertion 17") and okay
	game.hud.menu_controls().filter(func(c):return c is Button and c.text=="BACK")[0].pressed.emit()
	game.hud.menu_controls().filter(func(c):return c is Button and c.text=="Settings")[0].pressed.emit()
	game.hud.menu_controls().filter(func(c):return c is Button and c.text=="BACK")[0].pressed.emit()
	var original=game.career.data.settings.invertLook
	for value in [not original,original]:
		game.hud.menu_controls().filter(func(c):return c is Button and c.text=="Settings")[0].pressed.emit()
		var labels=game.hud.modal.find_children("*","Label",true,false)
		okay=expect(not labels.any(func(l):return l.text=="Pixel render"),"retired renderer absent") and okay
		var invert=labels.filter(func(l):return l.text=="Invert camera")[0]
		var toggle=invert.get_parent().get_child(invert.get_index()+1).get_child(0 if value else 1)
		toggle.grab_focus()
		game.hud.controller_accept()
		okay=expect(toggle.has_focus() and toggle.button_pressed,"controller keeps the selected setting focused") and okay
		var slider=game.hud.menu_controls().filter(func(c):return c is HSlider)[0]
		var before=slider.value
		slider.grab_focus()
		game.hud.controller_move(Vector2.LEFT if before>.5 else Vector2.RIGHT)
		okay=expect(slider.value!=before and slider.has_focus(),"adjust volume in place") and okay
		slider.value=before
		await game.get_tree().process_frame
		okay=expect(game.career.data.settings.invertLook==value and game.camera.get_parent()==game,"settings change keeps main camera") and okay
		game.hud.menu_controls().filter(func(c):return c is Button and c.text=="BACK")[0].pressed.emit()
	await game.get_tree().process_frame
	for page in ["Achievements","Scores"]:
		activate(game,page)
		okay=expect(await capture(game,page.to_lower()),page) and okay
		activate(game,"BACK")
	var saved_scores=game.career.data.scores
	game.career.data.scores=[{"hero":game.hero.id,"player":"Player with a long name","seconds":420,"score":13200,"win":true}]
	activate(game,"Scores")
	okay=expect(await capture(game,"scores-ranked"),"ranked scores") and okay
	activate(game,"BACK")
	game.career.data.scores=saved_scores
	var saved_run=game.career.data.lastRun
	game.career.data.lastRun={"hero":game.hero.id,"seconds":420,"score":13200,"kills":96,"level":17,"damageSources":{"gun":630,"ice":260}}
	game.hud.start_menu()
	activate(game,"Last run")
	okay=expect(await capture(game,"last-run"),"last run from the home screen") and okay
	game.career.data.lastRun=saved_run
	activate(game,"BACK")
	activate(game,"Settings")
	activate(game,"Remap")
	okay=expect(await capture(game,"bindings"),"bindings") and okay
	activate(game,"BACK")
	activate(game,"BACK")
	activate(game,"Play with friends")
	okay=expect(game.hud.lobby_ready.disabled and game.hud.lobby_start.disabled,"ui assertion 23") and okay
	game.coop.host_lan();game.hud.update_lobby_controls()
	game.hud.coop_name_input.text="UI Host";game.hud.coop_name_input.text_submitted.emit("UI Host")
	okay=expect(game.career.data.settings.name=="UI Host","co-op player name saves from the lobby field") and okay
	okay=expect(not game.hud.lobby_ready.disabled and game.hud.lobby_start.disabled,"ui assertion 25") and okay
	game.hud.lobby_ready.grab_focus();game.hud.controller_accept();game.hud.update_lobby_controls()
	okay=expect(game.coop.local_ready and not game.hud.lobby_start.disabled,"ui assertion 27") and okay
	# Pets are chosen by look in the co-op menu too (November 1).
	var saved_pet=game.career.data.settings.get("pet","blip")
	var coop_pets=game.hud.menu_controls().filter(func(c):return c is Button and c.name.begins_with("Pet_"))
	okay=expect(coop_pets.size()==Pet.KINDS.size() and coop_pets.all(func(b):return b.text=="" and b.get_child(0) is PetIcon),"six selectable co-op wisps") and okay
	var locked_coop=coop_pets[0].get_parent().get_node("Pet_fairy")
	okay=expect(locked_coop.disabled and locked_coop.is_visible_in_tree(),"locked Aster visible in co-op") and okay
	coop_pets.filter(func(b):return b.name=="Pet_zorbo")[0].pressed.emit()
	await game.get_tree().process_frame
	okay=expect(game.career.data.settings.pet=="zorbo" and game.hud.coop_name_input.text=="UI Host","picking a pet in the co-op menu saves it") and okay
	okay=expect(await capture(game,"coop"),"ui assertion 28") and okay
	var coop_hero=game.hud.menu_controls().filter(func(c):return c is Button and c.text=="Stone Granny")[0]
	coop_hero.pressed.emit()
	for frame in range(4): await game.get_tree().process_frame
	okay=expect(game.hud.coop_name_input.text=="UI Host","co-op name remains when rebuilding the lobby menu") and okay
	okay=expect(is_instance_valid(game.hud.portrait) and game.hud.portrait.is_inside_tree() and game.hero.name=="Stone Granny","ui assertion 32") and okay
	okay=expect(game.hud.lobby_specialty.text.contains(game.hero.description),"ui assertion 33") and okay
	game.hud.update_lobby_controls()
	okay=expect(not game.coop.local_ready and game.hud.lobby_start.disabled,"ui assertion 35") and okay
	okay=expect(await capture(game,"coop"),"ui assertion 36") and okay
	game.hud.lobby_ready.grab_focus()
	game.hud.controller_accept()
	for i in range(3):
		game.coop.lobby_roster.append({"id":i+2,"name":["Guest","Player with a long name","Nova"][i],"hero":game.rules.data.heroes[4+i].name,"ready":true,"host":false,"pet":Pet.KINDS[i]+":"+str(i)})
	game.hud.update_lobby_controls()
	await game.get_tree().create_timer(.55).timeout
	okay=expect(game.hud.lobby_islands.slots.size()==4 and game.hud.lobby_islands.all_ready and game.hud.lobby_islands.slots[4].actor.island.companion.stage==2 and await capture(game,"party-islands"),"four ready islands with companion stages") and okay
	activate(game,"Leave party")
	await game.get_tree().process_frame
	okay=expect(game.hud.lobby_islands.slots.size()==1,"guest islands removed") and okay
	activate(game,"Back")
	var original_hero=game.hero
	for hero in game.rules.data.heroes:
		var choice=game.hud.menu_controls().filter(func(c):return c is Button and c.text==hero.name)[0]
		choice.grab_focus()
		game.hud.controller_accept()
		for tick in range(3): await game.get_tree().process_frame
		var stage=game.hud.portrait.island
		okay=expect(game.hero.id==hero.id and stage.effect_kind==HeroTricks.TRICKS[hero.id].kind and stage.companion.kind==Pet.chosen(game.career.data.settings),"island selection "+hero.id) and okay
		var viewport=game.get_viewport().get_visible_rect()
		okay=expect(game.hud.menu_controls().all(func(b):return viewport.encloses(b.get_global_rect())),"menu controls fit "+hero.id) and okay
		if hero.id in ["white-supra","duck","goblin","florist","icecream"]:
			okay=expect(await capture(game,"island-"+hero.id),"menu preview "+hero.id) and okay
	var hero_button=game.hud.menu_controls().filter(func(c):return c is Button and c.text=="Stone Granny")[0]
	hero_button.grab_focus();game.hud.controller_accept()
	for frame in range(4): await game.get_tree().process_frame
	okay=expect(game.get_viewport().gui_get_focus_owner().text=="Stone Granny" and game.hero.name=="Stone Granny","ui assertion 43") and okay
	okay=expect(await capture(game,"hero"),"ui assertion 44") and okay
	var hero_pets=game.hud.menu_controls().filter(func(c):return c is Button and c.name.begins_with("Pet_"))
	okay=expect(hero_pets.size()==Pet.KINDS.size() and hero_pets.all(func(b):return b.text==""),"hero screen shows the pet wisps, no names") and okay
	hero_pets.filter(func(b):return b.name=="Pet_fuzzbat")[0].grab_focus()
	game.hud.controller_accept()
	await game.get_tree().process_frame
	okay=expect(game.hud.portrait.island.companion.kind=="fuzzbat" and game.get_viewport().gui_get_focus_owner().name=="Pet_fuzzbat","pet on island and controller focus follow selection") and okay
	okay=expect(game.career.data.settings.pet=="fuzzbat","picking a pet on the hero screen saves it") and okay
	var prior_treats=game.career.data.settings.get("pet_treats",{}).duplicate()
	var all_max={}
	for id in Pet.KINDS: all_max[id]=Pet.TREATS_AT[-1]
	all_max.fuzzbat-=Pet.FINAL_BOSS_TREATS
	game.career.data.settings.pet_treats=all_max
	game.hud.fill_pet_panel()
	await game.get_tree().process_frame
	var locked_fairy=game.hud.pet_inset.find_child("Pet_fairy",true,false)
	var pet_progress=game.hud.pet_inset.find_child("PetProgress",true,false)
	okay=expect(locked_fairy.disabled and locked_fairy.is_visible_in_tree() and pet_progress.text.contains("5/6") and not Pet.choices(game.career.data.settings).has(Pet.FAIRY),"Aster stays locked with five max pets") and okay
	okay=expect(await capture(game,"fairy-locked"),"fairy progress capture") and okay
	var last_pet=Pet.create(game,game.player,"fuzzbat",Pet.stage_for(all_max.fuzzbat))
	last_pet.treats=all_max.fuzzbat
	last_pet.feed(Pet.FINAL_BOSS_TREATS)
	last_pet.queue_free()
	game.hud.fill_pet_panel()
	await game.get_tree().process_frame
	var fairy_button=game.hud.menu_controls().filter(func(c):return c is Button and c.name=="Pet_fairy")
	if not fairy_button.is_empty(): fairy_button[0].pressed.emit()
	await game.get_tree().process_frame
	okay=expect(Pet.chosen(game.career.data.settings)=="fairy" and game.hud.portrait.island.companion.kind==Pet.FAIRY and await capture(game,"fairy"),"select unlocked fairy") and okay
	activate(game,"Play with friends")
	await game.get_tree().process_frame
	var coop_fairy=game.hud.menu_controls().filter(func(c):return c is Button and c.name=="Pet_fairy")
	okay=expect(coop_fairy.size()==1 and coop_fairy[0].get_child(0).selected and await capture(game,"fairy-coop"),"reopen with Aster selected in co-op") and okay
	game.select_hero(game.rules.data.heroes.filter(func(h):return h.weapon=="ice")[0]);game.hud.start_menu()
	okay=expect(await capture(game,"ice-match"),"ui assertion 46") and okay
	game.select_hero(original_hero)
	game.start_run(407);game.set_physics_process(false);game.spawn_clock=99999
	okay=expect(game.pet.kind==Pet.FAIRY and game.pet.stage==2 and game.pet.model.has_node("Wing1_1"),"Aster spawned with wings at max level") and okay
	game.career.data.settings.pet_treats=prior_treats
	game.career.data.settings.pet=saved_pet;game.career.save()
	game.player.position=Vector3(0,.2,0);game.camera.position=Vector3(0,10,15)
	game.camera.look_at(Vector3(0,0,-5));game.gold=75;game.hp=game.stats.maxHp*.7
	okay=expect(game.coop.local_nameplate==null,"solo runs do not show a co-op nameplate") and okay
	game.career.data.settings.name="UI Runner";game.coop.active=true;game.coop.sync_local_nameplate()
	okay=expect(is_instance_valid(game.coop.local_nameplate) and game.coop.local_nameplate.text=="UI Runner","co-op nameplate shows the custom player name") and okay
	okay=expect(await capture(game,"coop-nameplate"),"co-op nameplate capture") and okay
	game.events.boss_focus_id=game.coop.local_id;game.events.boss_focus_until=game.elapsed+4.0;game.coop.sync_local_nameplate()
	game.hud.tell("BARON MARKS UI RUNNER · MOVE",4)
	okay=expect(game.coop.local_nameplate.text.contains("TARGET"),"co-op Baron focus is marked above the targeted hero") and okay
	okay=expect(await capture(game,"coop-boss-target"),"co-op boss target cue capture") and okay
	game.events.erase("boss_focus_id");game.events.erase("boss_focus_until")
	game.career.data.cosmetics=["mastery_crown","party_banner"];game.career.data.settings.cosmetic="party_banner";game.coop.sync_local_nameplate()
	okay=expect(game.coop.local_nameplate.text=="⚑ UI Runner" and game.coop.local_nameplate.modulate==Color("b6d6ff"),"achievement-earned cosmetic style applies to the co-op nameplate") and okay
	okay=expect(await capture(game,"achievement-nameplate-style"),"achievement nameplate cosmetic capture") and okay
	game.coop.members[2]={"name":"Review Guest","build":{"weapons":[{"id":"gun","rank":2}],"skills":["Ice Shield"]}}
	game.hud.party_builds_menu()
	okay=expect(game.career.data.total.get("party_builds_viewed",0)>=1 and game.hud.modal.find_children("*","Label",true,false).any(func(node):return node.text.contains("Review Guest")),"complete teammate build view awards its achievement") and okay
	okay=expect(await capture(game,"party-builds"),"shared party-build capture") and okay
	game.hud.close();game.coop.members.clear()
	game.hud.settings_menu()
	var cosmetic_picker=game.hud.achievement_cosmetic_picker
	okay=expect(is_instance_valid(cosmetic_picker) and cosmetic_picker.item_count>=3 and str(cosmetic_picker.get_item_metadata(cosmetic_picker.selected))=="party_banner","settings menu selects an earned cosmetic") and okay
	okay=expect(await capture(game,"achievement-cosmetics"),"achievement cosmetics settings capture") and okay
	game.hud.close();game.career.data.settings.cosmetic="";game.coop.sync_local_nameplate()
	game.coop.active=false;game.coop.sync_local_nameplate()
	game.hud.update(0)
	okay=expect(await capture(game,"hud"),"ui assertion 52") and okay
	game.hud.build_menu();okay=await capture(game,"build") and okay;game.hud.close()
	for kind in ["speed","xp","stone","fire"]: game.activate_consumable(kind)
	game.hud.update(0)
	okay=expect(await capture(game,"potions"),"ui assertion 56") and okay
	var saved_equipped=game.equipped
	var flowers=ContentExpansion.weapon("flowers").duplicate(true);flowers.rank=1;flowers.power=1
	game.equipped=[flowers];game.buffs={"hands":25.0,"lucky":25.0,"bite":25.0};game.hud.update(0)
	okay=expect(await capture(game,"buff-compatibility") and game.hud.buff_widgets.hands.get_theme_color("font_color")==Color("f49b86") and game.hud.buff_widgets.bite.get_theme_color("font_color")!=Color("f49b86") and game.hud.buff_widgets.bite.text.ends_with("s"),"ui assertion 60") and okay
	game.equipped=saved_equipped
	game.buffs.clear();game.hud.update(0)
	game.make_chest(Vector3(1,game.world.height_at(1,0),0),false)
	game.gold=1000;game.camera.position=Vector3(5,4,6);game.camera.look_at(Vector3(1,.7,0))
	var old_hp=game.hp;var old_shield=game.shield_hp
	game.stats.relicMoss=12;game.stats.relicDew=18;game.hp=30;game.shield_hp=0
	game.buy_chest(game.chests[-1])
	okay=expect(game.hp>=42 and game.shield_hp>=18,"Mossheart and Dewglass on purchase") and okay
	game.stats.relicMoss=0;game.stats.relicDew=0;game.hp=old_hp;game.shield_hp=old_shield
	await game.get_tree().create_timer(.35).timeout
	okay=expect(await capture(game,"chest-opening"),"ui assertion 67") and okay
	game.reveal_clock=.8+(game.reveal_duration-.8)*.72
	okay=expect(await capture(game,"chest-reels"),"ui assertion 69") and okay
	game.finish_reveal();game.hud.close()
	var one_rare=[{"tier":1},{"tier":0}]
	var two_rare=[{"tier":1},{"tier":1}]
	var rare_epic=[{"tier":1},{"tier":2}]
	okay=expect(OfferSpin.total_time(one_rare)<OfferSpin.total_time(two_rare) and OfferSpin.total_time(two_rare)<OfferSpin.total_time(rare_epic),"each prize adds reel time by quality") and okay
	var offers=[]
	for pair in [["jump-boots-item",0],["augment-air-damage",1],["augment-dash-rate",2],["jump-boots-skill",3],["augment-kill-speed",1]]:
		var item=game.rules.loot_by_id[pair[0]].duplicate(true)
		item.tier=pair[1];item.strength=[1.0,2.0,3.5,5.5][pair[1]]
		for effect in item.effects: effect.amount*=item.strength
		offers.append(item)
	game.offers=offers;game.mode="offer";game.offer_kind="item";game.offer_source="level"
	# Mute the compressed test sequence only. The players still run on the audio bus.
	var muted=AudioServer.is_bus_mute(0)
	AudioServer.set_bus_mute(0,true)
	var volume=game.sound.settings.sfx
	game.sound.settings.sfx=.001
	for progress in [-1.,.25]:
		game.mode="reveal"
		game.reveal_tier=3
		if progress>=0: game.hud.chest_reveal(3,progress)
		var start=game.sound.get_child_count()
		game.finish_reveal()
		okay=expect(game.sound.get_children().slice(start).filter(func(p):return p is AudioStreamPlayer and p.playing and p.stream.resource_path.ends_with("slot-jackpot.wav")).size()==1,"skip chest payout") and okay
		game.hud.close()
		game.mode="offer"
	game.offer_source="level"
	game.hud.chest_reveal(3,0.)
	var count=game.sound.get_child_count()
	game.hud.chest_reveal(3,1.)
	game.hud.chest_reveal(3,1.)
	okay=expect(game.sound.get_children().slice(count).filter(func(p):return p is AudioStreamPlayer and p.playing and p.stream.resource_path.ends_with("slot-jackpot.wav")).size()==1 and not game.sound.slot_spinner.playing,"one chest jackpot after the final stop") and okay
	okay=expect(await capture(game,"chest-win"),"winning reels") and okay
	for best in [0,1,2,3]:
		var roll=offers.duplicate(true)
		for choice in roll: choice.tier=mini(choice.tier,best)
		game.offers=roll
		game.hud.show_offers(roll,"level",true)
		okay=expect(not game.hud.offer_detail.visible,"spinning cards hide prize details") and okay
		count=game.sound.get_child_count()
		for card in game.hud.cards:
			var spin=card.get_children().filter(func(c):return c is OfferSpin)[0]
			spin._process(spin.stop_at)
		okay=expect(game.hud.offer_detail.visible,"landed prize details") and okay
		var wins=game.sound.get_children().slice(count).filter(func(p):return p is AudioStreamPlayer and p.playing and ("slot-win-" in p.stream.resource_path or "slot-jackpot" in p.stream.resource_path))
		if best>0 and wins.size()==1: okay=expect(wins[0].pitch_scale<1.,"extended win sound") and okay
		var expected="slot-jackpot.wav" if best==3 else "slot-win-%d.wav" % best
		okay=expect(not game.sound.slot_spinner.playing and (wins.is_empty() if best==0 else wins.size()==1 and wins[0].stream.resource_path.ends_with(expected)),"highest reel payout %d" % best) and okay
		await game.get_tree().process_frame
	game.sound.settings.sfx=volume
	AudioServer.set_bus_mute(0,muted)
	game.offers=offers
	game.coop.active=true;game.coop.hosting=true;game.coop.local_id=1;game.party_reward_id="ui-review-level"
	game.hud.show_offers(offers,"level",false)
	seed_party_options(game,offers,"level")
	game.coop.publish_reward_choice(offers[2],"level")
	okay=expect(await capture(game,"coop-level-options"),"co-op level options capture") and okay
	okay=expect(game.hud.party_overlay.visible and game.hud.party_overlay.get_global_rect().position.x>game.hud.content.get_parent().get_global_rect().end.x,"co-op teammate panel sits beside choices") and okay
	game.coop.publish_reward_skip("level")
	okay=expect(await capture(game,"coop-level-skip"),"co-op skip highlight capture") and okay
	okay=expect(game.hud.party_overlay.find_children("*","Label",true,false).any(func(node):return node.text=="✓  Kept weapons"),"co-op skip choice is highlighted") and okay
	# Teammate picks that arrive after this player chose must not reopen the
	# panel over gameplay or over another full-width screen.
	game.hud.cards[0].pressed.emit()
	okay=expect(game.mode=="playing" and not game.hud.modal.visible,"co-op choice closes the reward screen") and okay
	game.coop.apply_reward_choice(3,game.party_reward_id,str(offers[1].id),str(offers[1].name),"level","Review Player 3")
	game.hud.update(0)
	okay=expect(await capture(game,"coop-after-choice"),"co-op after-choice capture") and okay
	okay=expect(not game.hud.party_overlay.visible,"team panel stays hidden after this player chose") and okay
	game.hud.pause_menu()
	game.coop.apply_reward_choice(4,game.party_reward_id,str(offers[2].id),str(offers[2].name),"level","Review Player 4")
	game.hud.update(0)
	okay=expect(await capture(game,"coop-pause-after-choice"),"co-op pause capture") and okay
	okay=expect(not game.hud.party_overlay.visible,"team panel never covers the pause menu") and okay
	game.hud.close()
	game.coop.active=false;game.coop.hosting=false;game.hud.party_overlay.visible=false;game.hud.close()
	game.coop.active=true;game.coop.hosting=true;game.coop.local_id=1;game.party_reward_id="ui-review-chest"
	game.hud.show_offers(offers,"chest",false)
	seed_party_options(game,offers,"chest")
	game.coop.publish_reward_choice(offers[3],"chest")
	okay=expect(await capture(game,"coop-chest-options"),"co-op chest options capture") and okay
	game.coop.active=false;game.coop.hosting=false;game.hud.party_overlay.visible=false;game.hud.close()
	game.coop.leave()
	game.mode="offer";game.offer_kind="item";game.offer_source="level"
	game.hud.show_offers(offers,"level",false)
	okay=expect(await capture(game,"offers"),"ui assertion 79") and okay
	for card in game.hud.cards:
		var icons=card.find_children("*","PowerIcon",true,false)
		okay=expect(icons.size()==1 and icons[0].is_visible_in_tree() and icons[0].size.x>0,"ui assertion 82") and okay
	game.hud.controller_move(Vector2.RIGHT)
	okay=expect(game.hud.cards[1].has_focus() and game.update.focused_offer==1,"ui assertion 84") and okay
	# Mutation cards: one per group, each with a drawn strain medallion.
	for id in ["ember_dash","frost_kill"]: game.mutations[id]=1
	var mutation_cards=[MutationBook.card("storm_crit",1),MutationBook.card("ember_dash",2),MutationBook.card("frost_shatter",1),MutationBook.card("hy_thermal",1),MutationBook.card("wild_echo",1)]
	game.offers=mutation_cards;game.mode="offer";game.offer_kind="skill";game.offer_source="level"
	game.hud.show_offers(mutation_cards,"level",false)
	okay=expect(await capture(game,"mutation-offers"),"mutation offer capture") and okay
	okay=expect(game.hud.cards.size()==5 and game.hud.cards.all(func(card):return card.find_children("*","PowerIcon",true,false).size()==1),"mutation cards carry icons") and okay
	game.hud.cards[1].pressed.emit()
	okay=expect(game.mutations.get("ember_dash",0)==2 and game.mode=="playing","mutation card choice levels the mutation") and okay
	game.hud.update(0)
	okay=expect(await capture(game,"mutation-hud"),"mutation HUD capture") and okay
	game.mutations.clear();game.owned=game.owned.filter(func(item):return item.kind!="mutation")
	# Weapon evolution: a chest offer led by the gold EVOLVE card, then the evolved
	# weapon's gilded slot, held halo and shots in play.
	var evolving=game.equipped[0];evolving.rank=WeaponEvolution.RANK
	var catalyst=WeaponEvolution.form(evolving.id).catalyst
	game.owned=game.owned.filter(func(i):return not (i.effects[0].key==catalyst or game.rules.data.augments.has(i.effects[0].key) and game.rules.data.augments[i.effects[0].key].stat==catalyst))
	var key_offers=WeaponEvolution.inject(game,game.rules.offers("item",0,false,game.stats,game.equipped),"chest")
	game.offers=key_offers;game.mode="offer";game.offer_kind="item";game.offer_source="chest"
	game.hud.show_offers(key_offers,"chest",false);game.hud.cards[-1].grab_focus()
	okay=expect(await capture(game,"evolution-key"),"evolution key capture") and okay
	okay=expect(key_offers[-1].has("catalyst_for"),"a full-rank weapon without its catalyst is offered the key card") and okay
	game.hud.close()
	game.owned.append(game.rules.data.loot.filter(func(i):return i.effects[0].key==catalyst or game.rules.data.augments.has(i.effects[0].key) and game.rules.data.augments[i.effects[0].key].stat==catalyst)[0].duplicate(true))
	var evolution_offers=WeaponEvolution.inject(game,game.rules.offers("item",0,false,game.stats,game.equipped),"chest")
	game.offers=evolution_offers;game.mode="offer";game.offer_kind="item";game.offer_source="chest"
	game.hud.show_offers(evolution_offers,"chest",false)
	okay=expect(await capture(game,"evolution-offer"),"evolution offer capture") and okay
	okay=expect(evolution_offers[0].kind=="evolution" and game.hud.cards[0].find_children("*","PowerIcon",true,false).size()==1,"evolution card leads the chest offer with the weapon icon") and okay
	game.hud.cards[0].pressed.emit()
	okay=expect(evolving.get("evolved",false) and game.mode=="playing","evolution card evolves the weapon") and okay
	for i in range(4):
		game.spawn_enemy(8);game.enemies[-1].node.position=game.player.position+Vector3(-3+i*2,0,-7-i)
	for volley in range(3):
		game.fire(evolving,game.player.position+Vector3.UP)
		for frame in range(4): await game.get_tree().process_frame
	game.hud.update(0)
	okay=expect(await capture(game,"evolution-hud"),"evolved weapon HUD capture") and okay
	var prior_power=evolving.power
	var rank_item=evolving.duplicate(true);rank_item.erase("node");rank_item.kind="weapon";rank_item.strength=1.0
	game.equip_weapon(rank_item)
	okay=expect(evolving.rank==WeaponEvolution.RANK+1 and not evolving.has("hallmark") and is_equal_approx(evolving.power,prior_power+.3),"rank only increases original attack power") and okay
	game.hud.build_menu()
	okay=expect(not game.hud.find_children("*","Label",true,false).any(func(node):return node.text.begins_with("HALLMARK")),"no secondary attacks advertised") and okay
	okay=expect(await capture(game,"ranked-build-menu"),"hallmark build-menu capture") and okay
	game.hud.close()
	# Every upgrade draws a stat medallion; a contact sheet shows one per stat and condition.
	okay=expect(game.rules.data.loot.all(func(item):return not StatGlyphs.resolve(str(item.id)).is_empty()),"every upgrade has a stat medallion") and okay
	var sheet_keys=[];var shown={}
	for item in game.rules.data.loot:
		var info=StatGlyphs.resolve(str(item.id))
		# One card per stat, plus one per condition badge.
		var slot="if:"+info.condition if not info.condition.is_empty() else "stat:"+info.stat
		if shown.has(slot): continue
		shown[slot]=true;sheet_keys.append(item)
	var sheet=game.hud.open("UPGRADE ICON REVIEW","Colour = what it affects · symbol = stat · corner badge = condition")
	var icon_grid=GridContainer.new();icon_grid.columns=14;icon_grid.add_theme_constant_override("h_separation",6);icon_grid.add_theme_constant_override("v_separation",4);sheet.add_child(icon_grid)
	for item in sheet_keys.slice(0,126):
		var cell=VBoxContainer.new();cell.custom_minimum_size=Vector2(118,0);icon_grid.add_child(cell)
		var icon=PowerIcon.new();icon.key=str(item.id);icon.custom_minimum_size=Vector2(64,64);cell.add_child(icon)
		var caption=game.hud.label(str(item.name).left(16),10);caption.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;cell.add_child(caption)
	okay=expect(await capture(game,"upgrade-icons"),"upgrade icon sheet capture") and okay
	game.hud.close()
	okay=expect(await capture(game,"focus"),"ui assertion 85") and okay
	var fit_offers=[]
	for key in ["turretDamage","flowerHeal","damage","pierce","augment-air-rate"]:
		var item=game.rules.data.loot.filter(func(entry):return entry.effects[0].key==key)[0].duplicate(true)
		item.name=item.title;item.tier=0;item.strength=1;fit_offers.append(item)
	game.offers=fit_offers;game.hud.show_offers(fit_offers,"level",false)
	okay=expect(await capture(game,"compatibility"),"ui assertion 91") and okay
	okay=expect(game.hud.cards[0].find_child("LoadoutBenefit",true,false).text=="No effect right now" and not game.hud.cards[2].find_child("LoadoutBenefit",true,false).visible,"only warn about unusable upgrades") and okay
	var weapons=[]
	for id in ["flame","popcorn-repeater","gravity","horn","lightning"]:
		var item=game.rules.data.weapons.filter(func(w):return w.id==id)[0].duplicate(true)
		item.kind="weapon";item.tier=2;item.strength=3.5;weapons.append(item)
	game.offers=weapons;game.hud.show_offers(weapons,"chest",false)
	okay=expect(await capture(game,"weapons") and game.hud.offer_layout_fits(),"ui assertion 98") and okay
	for pick in game.hud.cards:
		okay=expect(not pick.tooltip_text.contains("→") and not pick.tooltip_text.contains("Rank") and not pick.tooltip_text.contains("SYNERGY") and not pick.tooltip_text.contains("WORKS WITH"),"single weapon description") and okay
	var card_sheet=game.hud.open("CARD ART","All permanent stat cards")
	var card_grid=GridContainer.new()
	card_grid.columns=8
	card_grid.add_theme_constant_override("h_separation",12)
	card_grid.add_theme_constant_override("v_separation",8)
	card_sheet.add_child(card_grid)
	for stat in Loadout.CARDS:
		var cell=VBoxContainer.new()
		cell.custom_minimum_size.x=142
		card_grid.add_child(cell)
		var art=PowerIcon.new()
		art.key=stat
		art.style="card"
		art.custom_minimum_size=Vector2(142,134)
		cell.add_child(art)
		var caption=game.hud.label(Loadout.CARDS[stat].name,16)
		caption.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		cell.add_child(caption)
	okay=expect(await capture(game,"stat-cards") and card_grid.get_child_count()==Loadout.CARDS.size(),"stat card gallery") and okay
	var gallery=game.hud.open("POTION ICON REVIEW","Bottle colors match world pickups; badges show the effect")
	var grid=GridContainer.new();grid.columns=7;gallery.add_child(grid)
	for kind in PotionBook.TYPES:
		var column=VBoxContainer.new();column.custom_minimum_size=Vector2(126,166);grid.add_child(column)
		var icon=TextureRect.new();icon.texture=load("res://assets/illustrated/potions/"+str(kind)+".svg");icon.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;icon.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;icon.custom_minimum_size=Vector2(112,112);column.add_child(icon)
		column.add_child(game.hud.label(PotionBook.TYPES[kind].name,14))
	okay=expect(await capture(game,"potion-icons"),"ui assertion 105") and okay
	# Dyleris' reworked shelf (December 6): icon rows, gold counter, price tags.
	game.update.realm_started()
	game.gold=250
	game.player.position=game.update.merchant.position
	game.update.interact()
	await game.get_tree().process_frame
	var shelf_tags=game.hud.modal.find_children("*","Button",true,false).filter(func(b):return b.text.ends_with("COINS"))
	okay=expect(game.update.stock.size()==3 and shelf_tags.size()==4,"three normal prices and one fixed legendary price") and okay
	okay=expect(await capture(game,"merchant"),"merchant shelf capture") and okay
	var held=game.update.merchant_item(0,game.equipped).id
	for action in ["LOCK","REROLL   10","LEAVE","REOPEN","RELEASE","SELL / RECYCLE","BACK"]:
		if action=="REOPEN": game.update.interact()
		else:
			var matches=game.hud.modal.find_children("*","Button",true,false).filter(func(b):return b.text==action and not b.disabled)
			if matches.is_empty(): okay=expect(false,"merchant "+action);break
			matches[0].pressed.emit()
		await game.get_tree().process_frame
	okay=expect(game.gold==240 and game.update.merchant_item(0,game.equipped).id==held,"reservation retained") and okay
	var bargain=game.update.merchant_item(3,game.equipped)
	var amount=game.update.merchant_price(3)
	var before_sale=game.gold
	for action in ["BUY LEGENDARY","SELL / RECYCLE","SELECT","CANCEL","SELECT","CONFIRM SALE","BACK"]:
		var buttons=game.hud.modal.find_children("*","Button",true,false).filter(func(b):return not b.disabled)
		var match_action=buttons.filter(func(b):return b.name=="Purchase3" if action=="BUY LEGENDARY" else b.text.begins_with(bargain.name+"    +") if action=="SELECT" else b.text==action)
		if match_action.is_empty(): okay=expect(false,"salvage "+action);break
		match_action[0].grab_focus()
		game.hud.controller_accept()
		await game.get_tree().process_frame
		if action=="SELL / RECYCLE": okay=expect(await capture(game,"salvage"),"salvage list") and okay
		if action=="CANCEL": okay=expect(game.deals.has(bargain.deal) and game.gold==before_sale-amount,"cancel keeps bargain") and okay
		if action=="SELECT": okay=expect(await capture(game,"confirm-sale"),"sale preview") and okay
	okay=expect(not game.deals.has(bargain.deal) and game.gold>before_sale-amount and game.gold<before_sale and game.update.shelf.sold.has(3),"salvage payout and sold state") and okay
	game.hud.close()
	game.hud.pause_menu();okay=expect(await capture(game,"pause"),"ui assertion 106") and okay
	activate(game,"RUN REPORT")
	okay=expect(await capture(game,"run-report"),"report from pause") and okay
	activate(game,"BACK")
	activate(game,"▦  BLOCK DROP")
	okay=expect(await capture(game,"blocks"),"blocks from pause") and okay
	activate(game,"←  BACK")
	game.hud.pause_menu(true);okay=expect(await capture(game,"ended"),"ui assertion 107") and okay
	game.hud.close();game.hud._ach_note_queue.clear();game.hud._ach_note_active=false
	game.set_process(false)
	var saved_camera=game.camera.transform;var saved_player=game.player.position
	for biome in range(6):
		# One biome per map (big update MB): only this map's harvestables exist.
		var found=game.harvestables.filter(func(h):return h.biome==biome)
		if found.is_empty():
			# Show another biome's harvestable on this map just for the capture.
			var spot=game.harvestables[0].node.position+Vector3(30+biome*14,0,0);spot.y=game.world.height_at(spot.x,spot.z)
			var model=HarvestBook.make_model(biome);game.add_child(model);model.position=spot
			PotionBook.tag(model,HarvestBook.TYPES[biome].effect,Color(HarvestBook.TYPES[biome].color),1.35)
			found=[{"node":model,"type":HarvestBook.TYPES[biome],"biome":biome,"picked":false}];game.harvestables.append(found[0])
		var harvest=found[0]
		game.world.ensure_ground(harvest.node.position)
		game.player.position=harvest.node.position+Vector3(1.4,.2,0);game.current_biome=biome
		for chunk in range(25): game.world.stream(game.player.position)
		game.camera.position=harvest.node.position+Vector3(2.6,2.4,3.2);game.camera.look_at(harvest.node.position+Vector3.UP*.65)
		game.hud.update(0)
		okay=expect(await capture(game,"harvest-"+str(biome)) and game.hud.prompt.text.contains(harvest.type.name),"ui assertion 118") and okay
	game.camera.transform=saved_camera;game.player.position=saved_player;game.current_biome=game.world.biome_at(game.player.position)
	game.world.ensure_ground(game.player.position)
	for chunk in range(25): game.world.stream(game.player.position)
	game.harvest_buffs={1:18.0,4:14.0};game.hud.update(0)
	okay=expect(await capture(game,"harvest-buffs"),"ui assertion 123") and okay
	game.harvest_buffs.clear();game.damage_numbers.clear()
	# Twelve non-weapon numbers: they should spread across the whole screen width.
	for i in range(12):
		game.record_damage_number(10000+i,[42,128,12,85,31,66,240,18,57,9,144,73][i],["melee","crit","heal","fire","poison","explosion","crit","ice","lightning","heal","slam","sonic"][i],game.player.position+Vector3((i-5.5)*.6,1.5,0))
	game.hud.update(.2)
	okay=expect(await capture(game,"damage-text"),"ui assertion 128") and okay
	game.damage_numbers.clear()
	game.career.on_unlock.call(game.career.achievements[0]);game.hud.update(.1)
	okay=expect(await capture(game,"achievement-icon"),"ui assertion 131") and okay
	okay=expect(game.hud._ach_note_panel.size.x<120 and game.hud._ach_note_text.modulate.a==0,"ui assertion 132") and okay
	game.hud.update(.8)
	okay=expect(await capture(game,"achievement"),"ui assertion 134") and okay
	var banner=game.hud._ach_note_panel
	okay=expect(banner.visible and banner.size.x==640 and game.hud._ach_note_text.modulate.a==1 and game.get_viewport().get_visible_rect().encloses(banner.get_global_rect()),"ui assertion 136") and okay
	var chime=game.sound.achievement_voice.stream as AudioStreamWAV
	okay=expect(chime!=null and chime.resource_path.is_empty(),"ui assertion 138") and okay
	if not OS.has_feature("editor"):
		okay=expect(not ResourceLoader.exists("res://assets/audio/local/xbox360-achievement.mp3"),"ui assertion 140") and okay
	if chime!=null:
		okay=expect(chime.save_to_wav("user://achievement-modern.wav")==OK,"ui assertion 142") and okay
		print("ACHIEVEMENT_SOUND: original-synth length="+str(chime.get_length()))
	okay=await results_review(game) and okay
	print("UI_REVIEW_SAVED: "+("OK" if okay else "FAILED"))
	game.get_tree().quit(0 if okay else 1)

static func results_review(game) -> bool:
	var settings=game.career.data.settings
	settings.pet="blip"
	settings.pet_treats={"blip":3}
	game.start_run(8431)
	game.elapsed=335
	game.level=24
	game.kills=1342
	game.kill_types={"Daisybak":1342}
	game.gold=765
	game.hud.combo.best=76
	game.pet.feed()
	game.credit_damage("effect:fire",8400.)
	game.credit_damage("rocket",5250.)
	game.credit_damage("ice",2100.)
	game.credit_damage("tornado",1300.)
	game.credit_damage("effect:pet",890.)
	game.update.run_damage=17940
	SpellSynergy.fired(game,"inferno","ember")
	for i in range(12): SpellSynergy.fired(game,"tornado","ember")
	var original_id=game.run_id
	var count=game.career.data.scores.size()
	game.realm=RealmWorld.ARENA;game.events.final_defeated=true
	game.realm_time=200.;game.events.eclipse_started=117.
	game.end_run(true)
	game.hud.update(.1)
	var bar=game.hud.modal.find_child("DamageFill",true,false)
	var okay=expect(bar!=null and bar.anchor_right==0.,"damage chart begins empty")
	await game.get_tree().create_timer(1.05).timeout
	okay=expect(is_equal_approx(bar.anchor_right,8400./17940.) and await capture(game,"victory"),"animated results") and okay
	var labels=game.hud.modal.find_children("*","Label",true,false).map(func(l):return l.text)
	var summary=preload("res://scripts/run_results.gd").build_text(game)
	okay=expect(summary.contains("Seed 8431") and summary.contains(game.hero.name) and summary.contains(game.equipped[0].name),"shareable build") and okay
	okay=expect(game.career.data.lastRun.eclipseSeconds==83 and labels.any(func(t):return t.contains("Endless Eclipse   01:23")),"endless record") and okay
	okay=expect(labels.has("Fire Whirl") and labels.has("5250 damage") and labels.any(func(t):return t.contains("EVOLVED")),"top weapon excludes fire and most activated synergy wins") and okay
	okay=expect(game.hud.menu_controls().all(func(b):return game.get_viewport().get_visible_rect().encloses(b.get_global_rect())),"result actions fit") and okay
	activate(game,"ISLANDS")
	activate(game,"BACK")
	activate(game,"Settings")
	activate(game,"BACK")
	okay=expect(game.hud.modal.find_children("*","Label",true,false).any(func(l):return l.text=="VICTORY") and game.get_viewport().gui_get_focus_owner().text=="RUN AGAIN","return to victory and focus replay") and okay
	game.hud.controller_accept()
	okay=expect(game.mode=="playing" and game.run_id!=original_id and game.career.data.scores.size()==count+1 and game.pet.stage==1,"one-button fresh run keeps evolved pet and single score") and okay
	game.kills=1342
	game.kill_types={"Daisybak":1342}
	game.elapsed=42.
	game.end_run(false)
	game.hud.update(.1)
	await game.get_tree().create_timer(.8).timeout
	var result=game.career.data.lastRun
	okay=expect(result.eclipseSeconds==0 and result.previousRecords.eclipseSeconds==83,"ordinary runs preserve the endless record") and okay
	okay=expect(result.previousRecords.kills==1342 and result.previousRecords.localDamage==17940 and not game.hud.modal.find_children("*","Label",true,false).any(func(l):return l.text.strip_edges()=="NEW"),"ties and lower scores do not earn records") and okay
	okay=expect(await capture(game,"defeat"),"zero damage defeat") and okay
	game.coop.active=true
	game.coop.hosting=false
	game.hud.pause_menu(true)
	var replay=game.hud.modal.find_children("*","Button",true,false).filter(func(b):return b.text=="HOST STARTS NEXT RUN")
	okay=expect(replay.size()==1 and replay[0].disabled and game.get_viewport().gui_get_focus_owner().text=="Stats & equipment","guest cannot restart the host run") and okay
	game.coop.active=false
	return okay
