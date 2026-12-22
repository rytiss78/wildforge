extends RefCounted
static func capture(g,name: String) -> bool:
	g.hud.update(0)
	for i in range(5): await g.get_tree().process_frame
	await RenderingServer.frame_post_draw
	return g.get_viewport().get_texture().get_image().save_png("user://hunt-"+name+".png")==OK
static func review_secrets(g,checks):
	var event=g.secrets
	g.mode="playing"
	for island in [1,2,4,5]:
		g.enter_realm(island,false)
		var at=event.root.position
		g.player.position=at+Vector3.RIGHT*3.
		for i in range(24): g.world.stream(at)
		g.camera.position=at+Vector3(9,3.8,-3)
		g.camera.look_at(at+Vector3.UP*1.6)
		g.update_events()
		if island==1:
			var hp=g.stats.maxHp
			var damage=g.stats.damage
			checks.altar_view=await capture(g,"altar")
			g.interact()
			g.interact()
			checks.curse=is_equal_approx(g.stats.maxHp,hp*.8) and is_equal_approx(g.stats.damage,damage*1.3) and g.hp<=g.stats.maxHp
		elif island==2:
			var capacity=g.stats.shield
			g.realm_time=2.2
			g.update_events()
			g.camera.position=at+Vector3(14,9,-18)
			g.camera.look_at(at+Vector3.UP*5.)
			checks.shower_view=await capture(g,"shower")
			checks.no_early_claim=g.stats.shield==capacity
			g.realm_time=5.
			for stone in event.stones:
				g.player.position=at+stone.at
				g.update_events()
				g.update_events()
			checks.three_crystals=g.stats.shield==capacity+6. and not event.root.visible
		elif island==4:
			var rate=g.stats.rate
			var shield=g.shield_hp
			g.hp=1.
			g.interact()
			checks.no_lethal_sale=g.hp==1. and g.stats.rate==rate
			g.hp=g.stats.maxHp
			checks.broker_view=await capture(g,"broker")
			g.interact()
			g.interact()
			checks.sale=is_equal_approx(g.stats.rate,rate*1.15) and g.hp==g.stats.maxHp-ceili(g.stats.maxHp*.25) and g.shield_hp==shield
		else:
			g.underside.state="under"
			g.underside.light(g,true)
			g.player.position=at
			g.update_events()
			g.interact()
			checks.enter_orchard=event.visiting
			if not event.visiting: continue
			g.camera.position=g.player.position+Vector3(0,-4,8)
			g.camera.look_at(event.garden.position+Vector3.DOWN,Vector3.DOWN)
			checks.orchard_view=await capture(g,"orchard")
			var before=g.stats.maxHp
			g.player.velocity=Vector3.FORWARD*10.
			for i in range(72): g.underside.tick(g,1./60.)
			g.interact()
			g.interact()
			checks.fruit=g.stats.maxHp==before+15.
			g.player.velocity=Vector3(-5.,0,12.)
			for i in range(60): g.underside.tick(g,1./60.)
			g.interact()
			checks.return_arch=not event.visiting and g.player.position.distance_to(at)<.1
			g.interact()
			g.player.velocity=Vector3.BACK*10.
			for i in range(40): g.underside.tick(g,1./60.)
			checks.safe_edge=not event.visiting and g.player.position.distance_to(at)<.1
	g.start_run(407)
	checks.fresh_secrets=event.claims.is_empty()

static func review_hare(g,checks):
	var hare=g.golden_hare
	g.mode="playing"
	g.realm_time=10.
	g.update_events()
	checks.hare_waits=not g.events.has("hare_start")
	var origin=hare.node.position
	g.player.position=origin+Vector3.RIGHT*10.
	g.update_events()
	g.realm_time+=1.4
	g.player.position=origin+Vector3.RIGHT*19.
	g.update_events()
	var at=hare.node.position
	checks.hare_runs=at.distance_to(origin)>3. and hare.label.visible and is_equal_approx(at.y,g.world.height_at(at.x,at.z))
	for i in range(24): g.world.stream(at)
	g.camera.position=at+hare.node.basis*Vector3(3.2,2.4,-5.7)
	g.camera.look_at(at+Vector3.UP*1.6)
	checks.hare_view=await capture(g,"hare")
	var before=g.chests.size()
	g.player.position=at
	g.update_events()
	g.update_events()
	checks.hare_reward=hare.paid and g.chests.size()==before+1 and g.chests.back().event and g.chests.back().free
	g.enter_realm(0,false)
	g.mode="playing"
	before=g.chests.size()
	g.player.position=hare.node.position+Vector3.RIGHT*8.
	g.update_events()
	g.realm_time+=13.
	g.player.position=hare.node.position
	g.update_events()
	checks.hare_timeout=g.events.get("hare_done")=="escaped" and not hare.node.visible and g.chests.size()==before
	g.enter_realm(0,false)

static func run(g):
	if DisplayServer.get_name()=="headless": g.get_tree().quit(1);return
	seed(407);AudioServer.set_bus_volume_db(0,-80);g.start_run(407);g.set_physics_process(false);g.set_process(false)
	var checks={}
	await review_secrets(g,checks)
	await review_hare(g,checks)
	var shrine=g.Hunt.shrine(g);g.player.position=shrine.position+Vector3(0,0,2)
	var sites=g.card_shrines.sites
	checks.five_shrines=sites.size()==5
	var first=sites[0].node
	g.mode="playing";g.player.position=first.position+Vector3(2,0,0)
	g.camera.position=first.position+Vector3(4,7,10);g.camera.look_at(first.position+Vector3.UP)
	for i in range(24): g.world.stream(first.position)
	var purse=g.gold
	g.card_shrines.tick(g,8.9)
	checks.shrine_pending=g.mode=="playing" and sites[0].percent==98
	g.player.position=first.position+Vector3.RIGHT*8.
	g.card_shrines.tick(g,.016)
	checks.shrine_reset=g.mode=="playing" and g.events.shrines[0]==0. and sites[0].paint.get_shader_parameter("charge")==0. and sites[0].label.text.ends_with("9s")
	checks.shrine_empty_view=await capture(g,"shrine-empty")
	g.player.position=first.position+Vector3.RIGHT*2.
	g.card_shrines.tick(g,4.5)
	checks.shrine_restarted=g.mode=="playing" and sites[0].percent==50
	checks.shrine_ring=await capture(g,"shrine")
	g.card_shrines.tick(g,4.5)
	checks.shrine_offers=g.mode=="offer" and g.offers.size()==3 and g.offers.all(func(item):return item.kind=="card")
	await g.get_tree().create_timer(.9).timeout
	checks.shrine_menu=await capture(g,"shrine-cards")
	var picked=g.offers[1]
	g.reroll_offers()
	g.hud.cards[1].pressed.emit()
	g.card_shrines.tick(g,4.)
	checks.shrine_once=g.mode=="playing" and g.gold==purse and g.cards.get(picked.stat,0)==1 and not first.visible
	g.enter_realm(0,false)
	checks.shrine_new_island=g.card_shrines.sites.size()==5 and g.events.shrines==[0.,0.,0.,0.,0.]
	shrine=g.Hunt.shrine(g)
	g.player.position=shrine.position+Vector3(0,0,2)
	checks.early_locked=not g.Hunt.activate(g,g.player.position)
	g.realm_time=75
	checks.remote_blocked=not g.Hunt.activate(g,Vector3.ZERO)
	var gold=g.gold;var chests=g.chests.size()
	checks.started=g.Hunt.activate(g,g.player.position) and g.events.hunt_ids.size()==3 and g.gold==gold
	checks.no_duplicate=not g.Hunt.activate(g,g.player.position)
	g.Hunt.tick(g)
	checks.marked=g.enemies.filter(func(e):return e.net_id in g.events.hunt_ids).all(func(e):return e.node.has_node("HuntMark"))
	g.camera.position=shrine.position+Vector3(9,10,18);g.camera.look_at(shrine.position+Vector3.UP)
	checks.captures=await capture(g,"active")
	# Hunt music: plays during the hunt and speeds up through the last 20 seconds.
	var deadline=float(g.events.hunt_deadline)
	g.realm_time=deadline-30;g.Hunt.tick(g);var calm=g.sound.hunt_player.pitch_scale
	g.realm_time=deadline-10;g.Hunt.tick(g)
	checks.hunt_music=g.sound.hunt_active and is_equal_approx(calm,1.0) and is_equal_approx(g.sound.hunt_player.pitch_scale,1.15)
	g.realm_time=121;g.Hunt.tick(g)
	checks.timeout=g.Hunt.state(g)=="failed" and g.chests.size()==chests
	checks.failure_card=str(g.events.get("announcement",""))=="HUNT FAILED" and not g.sound.hunt_active
	g.enter_realm(0);g.set_physics_process(false);g.set_process(false);shrine=g.Hunt.shrine(g)
	checks.realm_reset=g.Hunt.state(g)=="idle" and not shrine.has_meta("reward_spawned")
	g.realm_time=75;g.player.position=shrine.position+Vector3(0,0,2)
	checks.restart=g.Hunt.activate(g,g.player.position)
	var targets=g.enemies.filter(func(e):return e.net_id in g.events.hunt_ids)
	chests=g.chests.size()
	for enemy in targets: g.kill_enemy(enemy,"diagnostic")
	g.Hunt.tick(g);g.Hunt.tick(g)
	checks.single_reward=g.Hunt.state(g)=="complete" and g.chests.size()==chests+1 and g.chests[-1].free and g.chests[-1].elite
	checks.success_card=str(g.events.get("announcement",""))=="HUNT COMPLETE"
	checks.event_beacon=g.chests[-1].get("event",false) and g.chests[-1].has("beacon")
	g.camera.position=shrine.position+Vector3(9,10,18);g.camera.look_at(shrine.position+Vector3.UP)
	checks.captures=await capture(g,"complete") and checks.captures
	# Event chests roll rare-or-better cards and always carry a mutation.
	g.buy_chest(g.chests[-1])
	print("HUNT_LOOT ",g.mode," ",g.offers.map(func(item):return [item.id,item.kind,item.tier]))
	checks.rare_offers=g.offers.size()==5 and g.offers.all(func(o):return o.tier>=1) and g.offers.filter(func(o):return o.kind!="mutation").all(func(o):return o.tier>=EventLoot.MIN_TIER) and g.offers.any(func(o):return o.kind=="mutation")
	await field_props(g,checks)
	print("HUNT_REVIEW "+JSON.stringify(checks));g.get_tree().quit(0 if checks.values().all(func(v):return v) else 1)

static func field_props(g,checks):
	g.hud.close()
	g.hud.visible=false
	for realm in [0,6]:
		g.enter_realm(realm,false)
		g.mode="playing"
		var pillars=g.world.find_children("*","StaticBody3D",true,false).filter(func(n):return "ClimbPillar" in n.name)
		checks["climb_props_"+str(realm)]=not pillars.is_empty() and not g.world.climb_pads.is_empty()
		if not checks["climb_props_"+str(realm)]: continue
		var pad=g.world.climb_pads[0]
		var places={"trader":g.update.merchant.position,"supply":g.update.beacon_position,"launch":pad.position,"steps":pillars[0].position}
		for key in places:
			var at: Vector3=places[key]
			at.y=g.world.height_at(at.x,at.z)
			var side=Vector3(.32,0,-1).normalized()
			if key=="launch": side=(at-pad.target).slide(Vector3.UP).normalized()
			if key=="steps":
				var centre=g.world.climb_mesas[1].center
				side=(at-Vector3(centre.x,at.y,centre.y)).normalized().rotated(Vector3.UP,.55)
			g.player.position=at+side.rotated(Vector3.UP,.85)*2.8
			g.player.position.y=g.world.height_at(g.player.position.x,g.player.position.z)+.1
			for i in range(25): g.world.stream(at)
			g.world.weather_tick(.1,at)
			g.world.art.update(g,g.world,g.player.position,.1)
			g.camera.position=at+side*(13. if key=="steps" else 8.)+Vector3.UP*(6. if key=="steps" else 3.5)
			g.camera.look_at(at+Vector3.UP*1.25)
			checks["view_"+key+str(realm)]=await capture(g,key+str(realm))
