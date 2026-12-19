extends TextureRect
class_name HeroPortrait

var preview_actor: Node3D
var preview_view: SubViewport
var idle_time=0.0
var island

func _process(delta: float):
	if not is_instance_valid(preview_actor): return
	preview_view.render_target_update_mode=SubViewport.UPDATE_ALWAYS if is_visible_in_tree() else SubViewport.UPDATE_DISABLED
	if not is_visible_in_tree(): return
	if island!=null: island.advance(delta)
	idle_time+=delta
	preview_actor.rotation.y=.28+sin(idle_time*.55)*.22
	preview_actor.animate(delta,Vector3.ZERO,true)

func setup(model_name: String,weapon: String="gun",armour: float=0,shield_capacity: float=0,menu_hero: String=""):
	expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	var viewport=SubViewport.new()
	viewport.size=Vector2i(512,512) if menu_hero.is_empty() else Vector2i(832,832)
	viewport.own_world_3d=true
	viewport.transparent_bg=true
	preview_view=viewport
	viewport.render_target_update_mode=SubViewport.UPDATE_ONCE
	viewport.msaa_3d=Viewport.MSAA_2X
	add_child(viewport)
	var stage=Node3D.new()
	viewport.add_child(stage)
	var hero=ActorRig.new()
	preview_actor=hero
	hero.setup(model_name)
	var data=JSON.parse_string(FileAccess.get_file_as_string("res://data/catalog.json"))
	for entry in data.heroes:
		if entry.model==model_name: hero.scale=Vector3.ONE*float(entry.get("height",1.65))/1.65
	hero.rotation.y=.28
	stage.add_child(hero)
	hero.set_defense(armour,shield_capacity,shield_capacity)
	if not weapon.is_empty():
		hero.sync_equipment([{"id":weapon,"rank":1}])
		if not hero.arms.is_empty(): hero.arms[0].rotation.x=.06
	HeroRules.lie(hero,model_name)
	var floor_mesh=CylinderMesh.new()
	floor_mesh.top_radius=1.2;floor_mesh.bottom_radius=1.2;floor_mesh.height=.06
	if model_name=="white-supra":
		floor_mesh.top_radius=1.48
		floor_mesh.bottom_radius=1.48
	if menu_hero.is_empty():
		ToonArt.part(stage,floor_mesh,Color("263b38"),Vector3(0,-.03,0))
	else:
		island=preload("res://scripts/menu_island.gd").new()
		stage.add_child(island)
		island.build(menu_hero)
	var env=WorldEnvironment.new()
	env.environment=Environment.new()
	env.environment.background_mode=Environment.BG_COLOR
	env.environment.background_color=Color("101d21")
	env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color=Color("fff2d7")
	env.environment.ambient_light_energy=.55
	viewport.add_child(env)
	var sun=DirectionalLight3D.new()
	sun.rotation_degrees=Vector3(-40,-35,0)
	sun.light_energy=.9;sun.shadow_enabled=true
	viewport.add_child(sun)
	var camera=Camera3D.new()
	viewport.add_child(camera)
	camera.position=Vector3(2.0,1.8,-4.5)
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.size=2.65
	camera.look_at(Vector3(0,.45 if HeroRules.lies(model_name) else .8,0))
	if model_name=="white-supra":
		camera.size=3.12
		camera.position=Vector3(2.6,1.48,-4.5)
		camera.look_at(Vector3.UP*.39)
	if island!=null:
		camera.size=3.92
		camera.position=Vector3(1.65,1.75,-5.)
		camera.look_at(Vector3.UP*.52)
	texture=viewport.get_texture()
