extends RefCounted

# Pixel-Destiny wave review (PLAN-hd-pixel.md task 3): loads the authored glbs
# straight from res://assets/pixeldestiny/models, stands them on a neutral dark
# plane under the world's sun, and writes pd-model-sheet.png, two rows of four:
#   row 1  lineup from a gameplay-ish three-quarter view
#   row 2  close-ups: guardian, fallen, cabal, portal
# Geometry truth (heights, silhouette) is inspected with eyes at 1x and 4x.
const CELL=Vector2i(480,270)
const MODELS=["pd_guardian","pd_fallen","pd_cabal","pd_portal"]

static func load_model(path: String) -> Node3D:
	var document=GLTFDocument.new();var state=GLTFState.new()
	if document.append_from_file(path,state)!=OK: return null
	return document.generate_scene(state)

static func settle(g,frames: int):
	for i in range(frames): g._process(1.0/60.0);await g.get_tree().process_frame

static func frame(g,crop: Rect2=Rect2(0,0,1,1)) -> Image:
	await RenderingServer.frame_post_draw
	var image=g.get_viewport().get_texture().get_image();var size=Vector2(image.get_size())
	image=image.get_region(Rect2i(Vector2i(size*crop.position),Vector2i(size*crop.size)));image.resize(CELL.x,CELL.y,Image.INTERPOLATE_LANCZOS)
	return image

static func run(g: Node3D):
	if DisplayServer.get_name()=="headless": g.get_tree().quit(1);return
	AudioServer.set_bus_volume_db(0,-80);g.start_run(407);g.invulnerable=1e9;g.spawn_clock=1e9;g.formation_clock=1e9
	await settle(g,90)
	g.set_physics_process(false);g.clear_entities();g.avatar.visible=false
	var plane=MeshInstance3D.new()
	var plane_mesh=PlaneMesh.new();plane_mesh.size=Vector2(60,60);plane_mesh.material=preload("res://scripts/pd_review_plane.tres")
	plane.mesh=plane_mesh;g.add_child(plane)
	var nodes=[];var xs=[-4.5,-1.5,1.5,4.5]
	for i in MODELS.size():
		var path="res://assets/pixeldestiny/models/%s.glb"%MODELS[i]
		var n=load_model(path)
		if n==null:
			print("PD_MODELS "+JSON.stringify({"checks":{"load_"+MODELS[i]:false}}));g.get_tree().quit(1);return
		n.position=Vector3(xs[i],0,0);g.add_child(n);nodes.append(n)
	var checks={}
	for i in MODELS.size():
		var top=-1e9;var low=1e9
		var stack:Array=nodes[i].get_children()
		while not stack.is_empty():
			var cur: Node=stack.pop_back()
			for child in cur.get_children():
				if child is MeshInstance3D:
					var aabb: AABB=child.get_mesh().get_aabb();var xform=child.global_transform
					for corner in [Vector3.ZERO,Vector3(aabb.size.x,0,0),Vector3(0,aabb.size.y,0),Vector3(0,0,aabb.size.z),
					               Vector3(aabb.size.x,aabb.size.y,0),Vector3(aabb.size.x,0,aabb.size.z),
					               Vector3(0,aabb.size.y,aabb.size.z),aabb.size]:
						var y=(xform*(aabb.position+corner)).y
						low=minf(low,y);top=maxf(top,y)
				else: stack.append(child)
		checks["height_"+MODELS[i]]=snapped(top-low,0.01)
	g.camera_locked=true
	g.camera.global_position=Vector3(0,1.9,6.2);g.camera.look_at(Vector3(0,1.1,0))
	await settle(g,10)
	var cells=[await frame(g,Rect2(0,0,1,1))]
	for i in MODELS.size():
		var c=Vector3(xs[i],0,0)
		g.camera.global_position=c+Vector3(1.5,1.5,2.4);g.camera.look_at(c+Vector3.UP*1.0)
		await settle(g,4);cells.append(await frame(g,Rect2(.15,.1,.7,.8)))
	g.camera_locked=false
	var board=Image.create(CELL.x*4,CELL.y*2,false,Image.FORMAT_RGBA8);board.fill(Color("101014"))
	for i in range(cells.size()):
		var image: Image=cells[i];image.convert(Image.FORMAT_RGBA8)
		board.blit_rect(image,Rect2i(Vector2i.ZERO,CELL),Vector2i(i%4*CELL.x,i/4*CELL.y))
	checks.sheet=board.save_png("user://pd-model-sheet.png")==OK
	print("PD_MODELS "+JSON.stringify({"checks":checks}))
	g.get_tree().quit(0 if not checks.values().has(false) else 1)