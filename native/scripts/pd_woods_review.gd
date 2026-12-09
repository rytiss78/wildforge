extends RefCounted

# Pixel-Destiny wave review (PLAN-hd-pixel.md task 4): stands at the portal gate
# and at the grass under --pd-woods and writes pd-woods-gate.png /
# pd-woods-ground.png so the pixel ground and the swapped portal can be
# inspected with eyes. The ornate gate is gone behind the flag: no TorusMesh
# may remain under the gate node.
static func settle(g,frames: int):
	for i in range(frames): g._process(1.0/60.0);await g.get_tree().process_frame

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
	g.camera.global_position=eye+Vector3(0,1.6,3.0);g.camera.look_at(eye+Vector3(0,0,0)-Vector3(0,2.2,0))
	await settle(g,6)
	await RenderingServer.frame_post_draw
	image=g.get_viewport().get_texture().get_image()
	checks.ground_shot=image.save_png("user://pd-woods-ground.png")==OK
	g.camera_locked=false
	print("PD_WOODS "+JSON.stringify({"checks":checks}))
	g.get_tree().quit(0 if not checks.values().has(false) else 1)