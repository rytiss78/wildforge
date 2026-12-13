extends RefCounted

static func run(g: Node3D):
	AudioServer.set_bus_volume_db(0,-80);g.start_run(407);g.invulnerable=10000;g.spawn_clock=99999
	for i in range(150): await g.get_tree().process_frame
	g.set_process(false);g.set_physics_process(false);g.clear_entities();g.hud.modal.visible=false
	var checks={"camera":g.camera_distance==12 and g.camera.fov==70 and is_equal_approx(g.pitch,.3),"biomes":true,"streaming":true,"captures":true}
	checks.natural_landmarks=range(RealmWorld.BIOME_COUNT).all(func(i):return g.world.get_node("Landmark_"+str(i)).get_meta("natural_landmark",false))
	# One biome per map (big update MB): each biome is seen on its own map.
	for biome in range(RealmWorld.BIOME_COUNT):
		g.enter_realm(RealmWorld.MAP_BIOMES.find(biome),false);g.clear_entities();g.spawn_clock=99999;g.hud.modal.visible=false
		var p=g.world.landmarks[biome]+Vector3(0,0,14);p.y=g.world.height_at(p.x,p.z)+.1
		if biome==5: g.make_chest(p+Vector3(3,g.world.height_at(p.x+3,p.z-4)-p.y,-4),false)
		g.player.position=p;g.player.velocity=Vector3.ZERO;g.yaw=0;g.world.stream(p)
		for i in range(240):
			g.world.stream(p);g.world.weather_tick(.05,p);g._process(.016)
			await g.get_tree().process_frame
		checks.biomes=checks.biomes and g.world.biome_at(p)==biome
		checks.streaming=checks.streaming and g.world.chunks.size()>0
		checks["natural_scattering_"+str(biome)]=g.world.find_children("*","MultiMeshInstance3D",true,false).any(func(n):return n.multimesh!=null and NatureScenery.meshes.values().has(n.multimesh.mesh))
		checks["mist_"+str(biome)]=g.world.low_mist.all(func(n):return n.emitting==(biome in [1,3]) and n.amount==12)
		g.current_biome=biome;g.hud.update(0)
		await RenderingServer.frame_post_draw
		checks.captures=g.get_viewport().get_texture().get_image().save_png("user://biome-"+str(biome)+".png")==OK and checks.captures
		if biome in [1,3]:
			for mist in g.world.low_mist: mist.visible=false
			await g.get_tree().process_frame;await g.get_tree().process_frame;await RenderingServer.frame_post_draw
			checks.captures=g.get_viewport().get_texture().get_image().save_png("user://biome-no-mist-"+str(biome)+".png")==OK and checks.captures
			for mist in g.world.low_mist: mist.visible=true
		g.damage_area(p+Vector3(2,0,-5),3,5,"explosion");g._process(.04)
		await RenderingServer.frame_post_draw
		checks.captures=g.get_viewport().get_texture().get_image().save_png("user://biome-fx-"+str(biome)+".png")==OK and checks.captures
		# The biome's fight mechanic in front of the hero, with a few enemies in it,
		# captured while it is live (lava once it has spread, the gust mid-shove).
		var forward=-g.camera.global_basis.z;forward.y=0;forward=forward.normalized()
		var at=p+forward*7.0
		for i in range(4):
			g.spawn_enemy(6);var enemy=g.enemies[-1];var spot=at+forward.rotated(Vector3.UP,i*1.6)*2.0;spot.y=g.world.height_at(spot.x,spot.z)
			enemy.node.position=spot;enemy.speed=0.0;enemy.attack=1e9;enemy.contact=1e9;enemy.damage=0.0;enemy.hp=1e6;enemy.maxHp=1e6;enemy.behavior="chase";enemy.home=spot
		g.mode="playing";BiomeMechanics.spawn(g,{"type":"biome_event","realm":g.realm,"biome":biome,"pos":[at.x,at.z],"dir":[forward.cross(Vector3.UP).x,forward.cross(Vector3.UP).z]})
		var zone=g.biome_zones[-1];var wait=zone.warn+{0:1.5,1:1.5,2:1.2,3:.6,4:3.5,5:1.6,6:.15}[biome]
		var t=0.0
		while t<wait:
			g.realm_time=0.0;g.update_combat(1.0/60.0);g._process(1.0/60.0);t+=1.0/60.0
			await g.get_tree().process_frame
		await RenderingServer.frame_post_draw
		checks["mechanic_"+str(biome)]=BiomeMechanics.live(zone) and g.get_viewport().get_texture().get_image().save_png("user://biome-mechanic-"+str(biome)+".png")==OK
		if biome==2:
			var reflected=g.world.art.mirror.get_texture().get_image()
			checks.reflection=reflected!=null and reflected.save_png("user://live-reflection.png")==OK and reflected.get_pixel(160,160)!=reflected.get_pixel(80,100)
		if biome==5:
			var field=g.world.art.field
			checks.flattened=field.get_pixel(70,56).g>.95 and field.get_pixel(64,64).b>.95
			var stamp=Vector2i((Vector2(at.x,at.z)-g.world.art.last_centre)*2)+Vector2i(64,64)
			var disturbed=false
			for i in range(-6,7):
				for j in range(-6,7):
					if field.get_pixelv(stamp+Vector2i(i,j)).r>.6: disturbed=true
			checks.enemy_tracks=disturbed
		g.clear_entities()
	# Task 6 sweep: the Red Moon arena draws its own pixel pair (index 7) and the
	# pixel portal gate; capture ground and gate so the sweep is inspected there too.
	# enter_realm already clears entities; a second clear_entities() here would
	# free the fresh gate node and leave g.gate dangling.
	g.enter_realm(RealmWorld.ARENA,false);g.spawn_clock=99999;g.hud.modal.visible=false
	var rp=g.world.landmarks[0]+Vector3(0,0,14);rp.y=g.world.height_at(rp.x,rp.z)+.1
	g.player.position=rp;g.player.velocity=Vector3.ZERO;g.yaw=0;g.world.stream(rp)
	for i in range(180):
		g.world.stream(rp);g.world.weather_tick(.05,rp);g._process(.016)
		await g.get_tree().process_frame
	checks.red_moon=g.realm==RealmWorld.ARENA
	await RenderingServer.frame_post_draw
	checks.captures=g.get_viewport().get_texture().get_image().save_png("user://biome-redmoon.png")==OK and checks.captures
	var gate: Node3D=g.gate
	if gate:
		var gm: Array=[]
		var st: Array=gate.get_children()
		while not st.is_empty():
			var cur: Node=st.pop_back()
			if cur is MeshInstance3D:
				gm.append({"name":str(cur.name),"vis":cur.visible,"tree":cur.is_visible_in_tree(),"pos":cur.global_position})
			else:
				st.append_array(cur.get_children())
		print("RM_GATE ",JSON.stringify({"pos":gate.global_position,"children":gate.get_child_count(),"tree":gate.is_visible_in_tree(),"meshes":gm}))
		g.camera_locked=true
		var eye=gate.global_position+Vector3(0,2.6,8.0)
		g.player.position=eye;g.player.velocity=Vector3.ZERO
		g.camera.global_position=eye;g.camera.look_at(gate.global_position+Vector3(0,3.5,0))
		for i in range(10):
			g._process(1.0/60.0);await g.get_tree().process_frame
		await RenderingServer.frame_post_draw
		checks.captures=g.get_viewport().get_texture().get_image().save_png("user://biome-redmoon-gate.png")==OK and checks.captures
	print("BIOME_REVIEW "+JSON.stringify({"checks":checks}));g.get_tree().quit(0 if not checks.values().has(false) else 1)
