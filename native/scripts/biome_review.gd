extends RefCounted

static func run(g: Node3D):
	AudioServer.set_bus_volume_db(0,-80);g.start_run(407);g.invulnerable=10000;g.spawn_clock=99999
	for i in range(150): await g.get_tree().process_frame
	g.set_process(false);g.set_physics_process(false);g.clear_entities();g.hud.modal.visible=false
	var checks={"camera":g.camera_distance==12 and g.camera.fov==70 and is_equal_approx(g.pitch,.3),"biomes":true,"streaming":true,"captures":true}
	checks.natural_landmarks=range(RealmWorld.BIOME_COUNT).all(func(i):return g.world.get_node("Landmark_"+str(i)).get_meta("natural_landmark",false))
	# One biome per map (big update MB): each biome is seen on its own map.
	for biome in range(RealmWorld.BIOME_COUNT):
		g.enter_realm(RealmWorld.MAP_BIOMES.find(biome),false)
		if biome==3:
			var ice=g.world.art.pyramids
			checks.pyramids=ice.sites.size()>=3
			checks.separate_bases=true
			for i in range(ice.foundations.size()):
				var a=ice.foundations[i]
				for j in range(i):
					var b=ice.foundations[j]
					if a.center.distance_to(b.center)<a.radius+b.radius+70: checks.separate_bases=false
			checks.clear_gate=not ice.occupied(g.gate_position,8)
			checks.clear_supplies=(g.harvestables+g.barrels).all(func(item):return not ice.occupied(item.node.position,2))
			checks.clear_chests=g.chests.size()>=g.CHEST_COUNT and g.chests.all(func(c):return not ice.occupied(c.node.position,3))
		g.clear_entities();g.spawn_clock=99999;g.hud.modal.visible=false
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
		if biome in [0,4,5]:
			var art=g.world.art
			var surface=GroundCover.paints[0] if biome==0 else art.floor_paint if biome==4 else art.grass
			g.explosion_fx(p,5.)
			art.update(g,g.world,p,.32)
			checks["impact_"+str(biome)]=surface.get_shader_parameter("wave_count")==1
			await RenderingServer.frame_post_draw
			checks.captures=g.get_viewport().get_texture().get_image().save_png("user://impact-"+str(biome)+".png")==OK and checks.captures
			g.slam_wave()
			art.update_waves(g.world,.1)
			checks["overlap_"+str(biome)]=surface.get_shader_parameter("wave_count")==2
			art.update_waves(g.world,1.)
			checks["settled_"+str(biome)]=surface.get_shader_parameter("wave_count")==0
		var horizon=g.camera.global_transform
		g.camera.rotate_object_local(Vector3.RIGHT,.63)
		await RenderingServer.frame_post_draw
		checks["sky_"+str(biome)]=g.get_viewport().get_texture().get_image().save_png("user://sky-"+str(biome)+".png")==OK
		g.camera.global_transform=horizon
		if biome==3 and checks.pyramids:
			var pyramid=g.world.get_node("IcePyramid1")
			var base=pyramid.position
			var surface=g.world.height_at(base.x,base.z)
			var hit=g.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(base+Vector3(1,80,0),base,1))
			checks.buried_ice=base.y<surface-5 and not hit.is_empty() and hit.collider.get_parent()==pyramid and hit.position.y>surface+20
			g.camera.position=base.normalized()*-65+Vector3(base.x,surface+5,base.z)
			g.camera.look_at(Vector3(base.x,surface+13,base.z))
			g.hud.visible=false
			for i in range(24):
				g.world.stream(base)
				await g.get_tree().process_frame
			await RenderingServer.frame_post_draw
			checks.monument=g.get_viewport().get_texture().get_image().save_png("user://glacier-monument.png")==OK
			g.camera.global_transform=horizon
			g.hud.visible=true
			g.world.stream(p)
		if biome==6:
			var weather=g.world.art.storm
			weather.rng.seed=451
			for i in range(2):
				weather.wait=0.
				weather.update(g,g.world,p,.016)
				var channel=weather.bolt.mesh
				checks["strike_"+str(i)]=weather.bolt.visible and weather.lamp.light_energy>0 and absf(weather.bolt.position.y-g.world.height_at(weather.bolt.position.x,weather.bolt.position.z))<.01
				await RenderingServer.frame_post_draw
				checks.captures=g.get_viewport().get_texture().get_image().save_png("user://strike-"+str(i)+".png")==OK and checks.captures
				weather.update(g,g.world,p,.7)
				checks["after_"+str(i)]=not weather.bolt.visible and weather.lamp.light_energy==0 and weather.bolt.mesh==channel
			await RenderingServer.frame_post_draw
			checks.captures=g.get_viewport().get_texture().get_image().save_png("user://strike-clear.png")==OK and checks.captures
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
			checks.planet=g.world.sky_paint.get_shader_parameter("island")==2 and g.world.get_node_or_null("MirrorView")==null and g.world.get_node_or_null("MirrorOrb")==null
			var play_view=g.camera.global_transform
			g.camera.look_at(g.camera.global_position+Vector3(-.2,.36,-1))
			await RenderingServer.frame_post_draw
			checks.planet_view=g.get_viewport().get_texture().get_image().save_png("user://mirror-action.png")==OK
			g.camera.global_transform=play_view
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
		checks["cast_"+str(biome)]=await cast_portrait(g,biome,p)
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
	checks.no_hunt=g.get_node_or_null("HuntShrine")==null
	checks.red_moon=g.realm==RealmWorld.ARENA
	await RenderingServer.frame_post_draw
	checks.captures=g.get_viewport().get_texture().get_image().save_png("user://biome-redmoon.png")==OK and checks.captures
	var before=g.world.art.travel
	g.world.art.update(g,g.world,rp,4.)
	await RenderingServer.frame_post_draw
	checks.drift=g.world.sky_paint.get_shader_parameter("travel")==g.world.art.glass.material_override.get_shader_parameter("travel") and g.world.art.travel>before and g.get_viewport().get_texture().get_image().save_png("user://space-drift.png")==OK
	var view=g.camera.global_transform
	var space=[]
	checks.space_cast=true
	for i in range(10):
		var entry=CreatureBook.entry(2,i)
		var rig=g.world.model(entry.model,entry.height)
		g.add_child(rig);space.append(rig)
		rig.position=rp+Vector3((i%5-2)*2.65,.15+(.92 if entry.flying else 0.),-4.-3.3*(i/5))
		rig.rotation.y=PI-.26
		rig.set_health(.14+(i%5)*.21);rig.animate(1.25,Vector3.RIGHT)
		checks.space_cast=checks.space_cast and rig.space_form and rig.species.orb_body and is_equal_approx(rig.orb_paint.get_shader_parameter("fill"),rig.health)
	g.hud.visible=false;g.player.visible=false
	g.camera.position=rp+Vector3(0,2.4,2.)
	g.camera.look_at(rp+Vector3(0,1.2,-5.))
	for k in range(3): await g.get_tree().process_frame
	await RenderingServer.frame_post_draw
	checks.space_cast=checks.space_cast and g.get_viewport().get_texture().get_image().save_png("user://island-cast-7.png")==OK
	for rig in space: rig.queue_free()
	g.camera.global_transform=view;g.player.visible=true;g.hud.visible=true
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

# Review camera only. Use each island's actual light, meshes and HP materials.
static func cast_portrait(g,biome:int,p:Vector3) -> bool:
	var original=g.camera.global_transform
	g.hud.visible=false;g.player.visible=false
	var id=[1,3,4,5,6,2,0][biome]
	var boss=g.world.model("boss_"+str(id),BossBook.entry(id).height)
	g.add_child(boss)
	boss.position=p+Vector3.FORWARD*(13. if biome in [0,1,3,6] else 9.)
	boss.position.y=g.world.height_at(boss.position.x,boss.position.z)
	boss.rotation.y=PI-.25
	boss.set_health(.55);boss.solid.animate(1.)
	var glass=boss.solid.model.find_child("GlassCore",true,false)
	var valid=boss.boss_biome==biome and glass.get_parent()==boss.body and boss.solid.core_materials.size()==1 and is_equal_approx(boss.solid.core_material.get_shader_parameter("fill"),.55)
	var rigs=[boss]
	for i in range(4):
		var slot=[8,0,1,6][i]
		var entry=CreatureBook.entry(biome,slot)
		var rig=g.world.model(entry.model,entry.height)
		g.add_child(rig);rigs.append(rig)
		rig.position=p+Vector3((i-1.5)*2.25,0,.75-absf(i-1.5))
		rig.position.y=g.world.height_at(rig.position.x,rig.position.z)+(1.12 if entry.flying else 0.)
		rig.rotation.y=PI+.28*(i-1.5)
		var health=[.78,.5,.31,1.][i]
		rig.set_health(health);rig.attack=1.1;rig.animate(1.,Vector3.RIGHT*2)
		var core=rig.find_child("GlassCore",true,false)
		valid=valid and core.get_parent()==rig.body and rig.orb_paint.get_shader_parameter("socket").is_equal_approx(core.position) and is_equal_approx(rig.orb_paint.get_shader_parameter("fill"),health)
	g.camera.position=p+Vector3(0,3.2,5.9)
	g.camera.look_at(p+Vector3(0,2.77,-1.))
	for k in range(3): await g.get_tree().process_frame
	await RenderingServer.frame_post_draw
	var saved=g.get_viewport().get_texture().get_image().save_png("user://island-cast-"+str(biome)+".png")==OK
	for rig in rigs: rig.queue_free()
	g.camera.global_transform=original;g.player.visible=true;g.hud.visible=true
	return saved and valid
