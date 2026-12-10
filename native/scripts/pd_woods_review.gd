extends RefCounted

# Pixel-Destiny wave review (PLAN-hd-pixel.md task 4, generalized in task 6):
# stands at the portal gate and at the grass and writes pd-woods-gate.png /
# pd-woods-ground.png so the pixel ground and the swapped portal can be
# inspected with eyes. Since the task-6 sweep the pixel gate and terrain are
# unconditional in every realm: no TorusMesh may remain under the gate node.
static func settle(g,frames: int):
	for i in range(frames): g._process(1.0/60.0);await g.get_tree().process_frame

# --pd-debug (task 6a, far-visibility open issue): dump gate/camera/chunk state
# at 12 m and capture isolation shots (cull margin widened, terrain hidden, warm
# pass) so a missing ring can be attributed to culling, occlusion or warm-up.
static func pd_debug_state(g: Node3D, gate: Node3D) -> Dictionary:
	var mi_list: Array = []
	var stack: Array = gate.get_children()
	while not stack.is_empty():
		var cur: Node = stack.pop_back()
		if cur is MeshInstance3D:
			mi_list.append({"name": str(cur.name), "mesh": cur.mesh.get_class() if cur.mesh else null,
				"vis": cur.visible, "tree": cur.is_visible_in_tree(),
				"pos": cur.global_position, "margin": cur.extra_cull_margin})
		else:
			stack.append_array(cur.get_children())
	var env = g.world.environment
	return {"gate_pos": gate.global_position, "gate_vis": gate.visible, "meshes": mi_list,
		"cam_pos": g.camera.global_position, "cam_far": g.camera.far, "cam_near": g.camera.near,
		"chunks": g.world.chunks.size(), "chunk_keys": g.world.chunks.keys(),
		"pending": g.world.pending.size(), "sig": g.world.stream_signature,
		"fog": env.fog_enabled, "fog_density": env.fog_density, "fog_sky": env.fog_sky_affect}

static func run(g: Node3D):
	if DisplayServer.get_name()=="headless": g.get_tree().quit(1);return
	AudioServer.set_bus_volume_db(0,-80);g.start_run(407);g.invulnerable=1e9;g.spawn_clock=1e9;g.formation_clock=1e9
	await settle(g,90)
	g.set_physics_process(false);g.avatar.visible=false
	var gate: Node3D=g.gate
	var checks={};var meshes=0;var torus=false
	var stack: Array=gate.get_children()
	while not stack.is_empty():
		var cur: Node=stack.pop_back()
		if cur is MeshInstance3D:
			meshes+=1
			if cur.mesh is TorusMesh: torus=true
		else: stack.append_array(cur.get_children())
	checks.gate_meshes=meshes
	checks.no_ornate_ring=not torus
	g.camera_locked=true
	# 8 m out: the gate only draws inside this radius from a cold camera,
	# which matches how a player approaches it on foot (see PLAN limitation).
	# --pd-far moves the eye to 12 m for the old-gate control shot.
	var far=OS.get_cmdline_user_args().has("--pd-far")
	var eye=gate.global_position+Vector3(0,2.6,12.0 if far else 8.0)
	g.player.position=eye;g.player.velocity=Vector3.ZERO
	g.camera.global_position=eye;g.camera.look_at(gate.global_position+Vector3(0,3.5,0))
	await settle(g,10)
	await RenderingServer.frame_post_draw
	var image=g.get_viewport().get_texture().get_image()
	checks.gate_shot=image.save_png("user://pd-woods-gate.png")==OK
	if OS.get_cmdline_user_args().has("--pd-debug"):
		var dbg_eye=gate.global_position+Vector3(0,2.6,12.0)
		g.player.position=dbg_eye;g.player.velocity=Vector3.ZERO
		g.camera.global_position=dbg_eye;g.camera.look_at(gate.global_position+Vector3(0,3.5,0))
		await settle(g,10)
		await RenderingServer.frame_post_draw
		print("PD_DEBUG cold ",JSON.stringify(pd_debug_state(g,gate)))
		g.get_viewport().get_texture().get_image().save_png("user://dbg-cold12.png")
		var margins: Dictionary={}
		var stack2: Array=gate.get_children()
		while not stack2.is_empty():
			var cur2: Node=stack2.pop_back()
			if cur2 is MeshInstance3D:
				margins[cur2.get_instance_id()]=cur2.extra_cull_margin
				cur2.extra_cull_margin=100000.0
			else:
				stack2.append_array(cur2.get_children())
		await settle(g,4)
		await RenderingServer.frame_post_draw
		g.get_viewport().get_texture().get_image().save_png("user://dbg-cull12.png")
		print("PD_DEBUG cull ",JSON.stringify(pd_debug_state(g,gate)))
		for id in margins:
			var mi=instance_from_id(id)
			if mi is MeshInstance3D: mi.extra_cull_margin=margins[id]
		for key in g.world.chunks: g.world.chunks[key].visible=false
		await settle(g,4)
		await RenderingServer.frame_post_draw
		g.get_viewport().get_texture().get_image().save_png("user://dbg-noterrain12.png")
		for key in g.world.chunks: g.world.chunks[key].visible=true
		var eye4=gate.global_position+Vector3(0,2.6,4.0)
		g.player.position=eye4;g.player.velocity=Vector3.ZERO
		g.camera.global_position=eye4;g.camera.look_at(gate.global_position+Vector3(0,3.5,0))
		await settle(g,6)
		g.camera.global_position=dbg_eye;g.camera.look_at(gate.global_position+Vector3(0,3.5,0))
		await settle(g,6)
		await RenderingServer.frame_post_draw
		g.get_viewport().get_texture().get_image().save_png("user://dbg-warm12.png")
		print("PD_DEBUG warm ",JSON.stringify(pd_debug_state(g,gate)))
	g.camera.global_position=eye+Vector3(0,1.6,3.0);g.camera.look_at(eye+Vector3(0,0,0)-Vector3(0,2.2,0))
	await settle(g,6)
	await RenderingServer.frame_post_draw
	image=g.get_viewport().get_texture().get_image()
	checks.ground_shot=image.save_png("user://pd-woods-ground.png")==OK
	g.camera_locked=false
	print("PD_WOODS "+JSON.stringify({"checks":checks}))
	g.get_tree().quit(0 if not checks.values().has(false) else 1)