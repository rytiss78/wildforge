extends Node3D
class_name StyleModel

# Heroes remade in Blender and shipped as a glb; each remake joins the list.
# Every other hero_* glb on disk is an older generation and stays dormant
# behind the procedural cartoon models until its hero is remade.
const REMADE_HEROES: Array[String] = ["hero_pipe_wrench", "count_duck", "hero_sweet_potato", "hero_marble_bust_01", "hero_street_rat", "hero_hamburger_buns", "hero_florist", "hero_teapot", "hero_octopus", "hero_astronaut", "hero_cactus", "hero_book", "hero_snail", "hero_bee", "hero_sushi", "hero_mushroom", "hero_clock", "hero_icecream", "hero_bathtub", "hero_peacock", "hero_toaster", "hero_ninja", "hero_smoker", "hero_alcoholic", "hero_white-supra"]
# Enemies remade in Blender and shipped as a glb; each remake joins the list.
# Un-remade creatures keep the procedural CartoonBook model.
const REMADE_CREATURES: Array[String] = ["creature_0_0", "creature_0_1", "creature_0_2", "creature_0_3", "creature_0_4", "creature_0_5", "creature_0_6", "creature_1_0", "creature_1_1", "creature_1_2", "creature_1_3", "creature_1_4", "creature_1_5", "creature_1_6", "creature_2_0", "creature_2_1", "creature_2_2", "creature_2_3", "creature_2_4", "creature_2_5", "creature_2_6", "creature_3_0", "creature_3_1", "creature_3_2", "creature_3_3", "creature_3_4", "creature_3_5", "creature_3_6", "creature_4_0", "creature_4_1", "creature_4_2", "creature_4_3", "creature_4_4", "creature_4_5", "creature_4_6", "creature_5_0", "creature_5_1", "creature_5_2", "creature_5_3", "creature_5_4", "creature_5_5", "creature_5_6"]

# Bosses remade in Blender and shipped as a glb; each remake joins the list.
# Un-remade bosses keep the generated cartoon_bosses model.
const REMADE_BOSSES: Array[String] = [
	"boss_0", "boss_1", "boss_2", "boss_3", "boss_4", "boss_5", "boss_6", "boss_7"]

static func is_remade_creature(name: String) -> bool:
	return name in REMADE_CREATURES

static func is_remade_boss(name: String) -> bool:
	return name in REMADE_BOSSES

var model: Node3D
var body: Node3D
var head: Node3D
var jaw: Node3D
var cape: Node3D
var legs: Array[Node3D] = []
var arms: Array[Node3D] = []
var core_material: ShaderMaterial
var core_materials: Array[ShaderMaterial] = []
var armour_materials: Array[ShaderMaterial] = []
var armour_shells: Array[MeshInstance3D] = []
var prepared_materials = {}
var appendages=[]
var fill = 1.0
var shown_fill = 1.0
var hit_clock = 0.0
var clock = 0.0
var is_tank = false
var identity = ""
var outline: ShaderMaterial
var batched: ShaderMaterial
var previous_fill=-1.0
var previous_hit=-1.0
var moving=0.0
var was_grounded=true
var land_squash=0.0
static var core_data={}

func setup_baked(asset: String, tank: bool):
	identity=asset;is_tank=tank
	model=Node3D.new();add_child(model);body=Node3D.new();model.add_child(body)
	var combined=MeshInstance3D.new();combined.mesh=load("res://assets/style3d/baked/"+asset+".res");batched=PaintedBatch.material(true);combined.material_override=batched;body.add_child(combined)
	if core_data.is_empty(): core_data=JSON.parse_string(FileAccess.get_file_as_string("res://assets/style3d/baked/cores.json"))
	var data=core_data[asset]
	var socket=Node3D.new();body.add_child(socket);socket.position=Vector3(data.core_position[0],data.core_position[1],data.core_position[2])
	var orb=MeshInstance3D.new();orb.name="GlassCore";orb.mesh=load("res://assets/style3d/baked/"+asset+"-core.res");socket.add_child(orb)
	orb.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	core_material=ShaderMaterial.new();core_material.shader=load("res://shaders/blood_core.gdshader");core_material.set_shader_parameter("radius",data.radius);orb.material_override=core_material;core_materials.append(core_material)

func setup(asset: String, tank: bool = false):
	# A remade hero's glb replaces its procedural cartoon model; anything not
	# on the remake list keeps the generated model it shipped with.
	if asset in REMADE_HEROES and ResourceLoader.exists("res://assets/style3d/"+asset+".glb"):
		setup_scene(load("res://assets/style3d/"+asset+".glb").instantiate(),asset,tank);return
	if asset in REMADE_BOSSES and ResourceLoader.exists("res://assets/style3d/"+asset+".glb"):
		setup_scene(load("res://assets/style3d/"+asset+".glb").instantiate(),asset,tank);return
	# Heroes, bosses and weapons in the cartoon style (October 25) are generated, not imported.
	var cartoon=CartoonCast.scene(asset)
	if cartoon!=null:
		setup_scene(cartoon,asset,tank);outline.set_shader_parameter("width",CartoonCast.outline_width(asset));return
	if asset.begins_with("creature_") and ResourceLoader.exists("res://assets/style3d/baked/"+asset+".res"):
		setup_baked(asset,tank);return
	setup_scene(load("res://assets/style3d/"+asset+".glb").instantiate(),asset,tank)

# Any glTF scene with the shipped node names gets the same treatment; the model
# review uses it for Blender pilot files loaded straight from disk.
func setup_scene(scene: Node3D,asset: String,tank: bool=false):
	identity=asset;is_tank=tank
	model=scene
	add_child(model)
	body=model.find_child("Body",true,false)
	if body==null: body=model
	head=model.find_child("Head",true,false)
	jaw=model.find_child("Jaw",true,false)
	cape=model.find_child("Cape",true,false)
	var shader=Shader.new()
	shader.code="shader_type spatial; render_mode unshaded,cull_front; uniform float width=0.009; void vertex(){VERTEX+=NORMAL*width;} void fragment(){ALBEDO=vec3(0.025,0.038,0.045);}"
	outline=ShaderMaterial.new();outline.shader=shader
	prepare_meshes(model)
	for core_name in ["GlassCore","RearGlass"]:
		var orb=model.find_child(core_name,true,false) as MeshInstance3D
		if orb==null: continue
		orb.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var material=ShaderMaterial.new();material.shader=load("res://shaders/blood_core.gdshader")
		material.set_shader_parameter("radius",orb.mesh.get_aabb().size.y*.5)
		orb.set_surface_override_material(0,null);orb.material_override=material
		core_materials.append(material)
		if core_material==null: core_material=material
		if asset=="count_duck" or asset.begins_with("hero_"):
			var shell=MeshInstance3D.new();shell.name="ArmourGlass";shell.mesh=orb.mesh;shell.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			orb.add_child(shell);shell.scale=Vector3.ONE*1.045;shell.visible=false
			var coat=ShaderMaterial.new();coat.shader=preload("res://shaders/armour_glass.gdshader");coat.set_shader_parameter("radius",orb.mesh.get_aabb().size.y*.5)
			shell.material_override=coat;armour_materials.append(coat);armour_shells.append(shell)
	collect_joints(model)

func set_defense(armour: float,shield_value: float,shield_capacity: float):
	var protection=clampf(armour*6/(100+maxf(0,armour)*6),0,1)
	var shield_ratio=clampf(shield_value/maxf(1,shield_capacity),0,1)
	for coat in armour_materials:
		coat.set_shader_parameter("armour",protection);coat.set_shader_parameter("shield_fill",shield_ratio)
	for shell in armour_shells: shell.visible=protection>0 or shield_ratio>0

func prepare_meshes(node: Node):
	if node is MeshInstance3D:
		for surface in range(node.mesh.get_surface_count()):
			var original=node.mesh.surface_get_material(surface)
			if original is StandardMaterial3D:
				var surface_kind=preload("res://scripts/hero_surfaces.gd").kind(str(node.name))
				var key=str(original.get_instance_id())+":"+str(surface_kind)
				if not prepared_materials.has(key):
					var prepared=original.duplicate() as StandardMaterial3D
					prepared.diffuse_mode=BaseMaterial3D.DIFFUSE_TOON
					prepared.metallic_specular=.14;prepared.roughness=.75;prepared.next_pass=outline
					# Closely overlapping facial folds need soft shading, not ink seams.
					if identity=="boss_8_baron":
						prepared.diffuse_mode=BaseMaterial3D.DIFFUSE_BURLEY
						prepared.next_pass=null;prepared.roughness=.88
					# Blender-pipeline meshes carry their skin tone and baked creases per vertex.
					if node.mesh.surface_get_format(surface) & Mesh.ARRAY_FORMAT_COLOR:
						prepared.vertex_color_use_as_albedo=true;prepared.albedo_color=Color.WHITE
					prepared_materials[key]=preload("res://scripts/hero_surfaces.gd").material(original,surface_kind,outline) if surface_kind>0 else prepared
				var material=prepared_materials[key]
				node.set_surface_override_material(surface,material)
	for child in node.get_children(): prepare_meshes(child)

func collect_joints(node: Node):
	if node is Node3D:
		if node.name.begins_with("Leg") and not node is MeshInstance3D: legs.append(node)
		if node.name.begins_with("Arm") and not node is MeshInstance3D: arms.append(node)
		if not node is MeshInstance3D and (node.name.begins_with("Wing") or node.name.begins_with("Tentacle") or node.name.begins_with("Tail")): appendages.append({"node":node,"rotation":node.rotation})
	for child in node.get_children(): collect_joints(child)

func set_health(value: float, immediate: bool = false):
	fill=clampf(value,0,1)
	if immediate:
		shown_fill=fill
		for material in core_materials: material.set_shader_parameter("fill",shown_fill)
		previous_fill=shown_fill

func damage(value: float):
	set_health(fill-value);hit_clock=.25

func animate(delta: float, speed: float = 0, grounded: bool = true):
	clock+=delta;hit_clock=maxf(0,hit_clock-delta)
	shown_fill=move_toward(shown_fill,fill,delta*1.8)
	if not is_equal_approx(previous_fill,shown_fill):
		for material in core_materials: material.set_shader_parameter("fill",shown_fill)
		previous_fill=shown_fill
	if not is_equal_approx(previous_hit,hit_clock):
		for material in core_materials: material.set_shader_parameter("hit",hit_clock*4)
		previous_hit=hit_clock
	var target_walk=clampf(speed/5,0,1)
	moving=move_toward(moving,target_walk,delta*5)
	var walk=moving
	if grounded and not was_grounded: land_squash=.16
	was_grounded=grounded;land_squash=maxf(0,land_squash-delta)
	body.scale=Vector3(1+land_squash,1-land_squash,1+land_squash)
	body.rotation.x=lerpf(body.rotation.x,-.06*walk if grounded else -.14 if speed>0 else .05,minf(1,delta*10))
	if identity=="boss_8_baron":
		# He never walks: he floats a body-height off the ground, bobbing slowly,
		# legs dangling, and drifts toward his target.
		model.position.y=.95+sin(clock*1.3)*.08
		for i in range(legs.size()): legs[i].rotation.x=.18+sin(clock*1.1+i*1.7)*.06
		for i in range(arms.size()): arms[i].rotation.z=(.12 if i==0 else -.12)+sin(clock*.9+i)*.04
		body.rotation.z=sin(clock*.7)*.02+sin(hit_clock*70)*hit_clock*.2
		if jaw!=null: jaw.rotation.x=sin(clock*2.1)*.05
		if head!=null: head.rotation.y=sin(clock*.6)*.08
		return
	for i in range(legs.size()):
		legs[i].rotation.x=sin(clock*11+i*PI)*.45*walk if grounded else -.3
	for i in range(arms.size()): arms[i].rotation.x=sin(clock*11+i*PI)*.14*walk
	for i in range(appendages.size()):
		var item=appendages[i];item.node.rotation=item.rotation+Vector3(sin(clock*5+i)*.12,0,sin(clock*7+i)*.08)
	body.position.y=absf(sin(clock*11))*.05*walk
	body.rotation.z=sin(clock*4)*.018+sin(hit_clock*70)*hit_clock*.35
	if jaw!=null: jaw.rotation.x=sin(clock*3)*.12+.1*walk
	if head!=null: head.rotation.y=sin(clock*1.8)*.06
	if cape!=null: cape.rotation.x=-.08*walk+sin(clock*2.3)*.035
	if identity=="hero_clutch": aim_pose(walk)

# Clutch holds his weapon at the shoulder like a rifle: the left arm (weapon)
# forward, the right arm reaching across to steady it; the hand socket is turned
# back so the weapon points straight ahead.
func aim_pose(walk: float):
	var sway=sin(clock*11.0)*.03*walk
	if arms.size()>0: arms[0].rotation=Vector3(1.3+sway,-.35,0)
	if arms.size()>1: arms[1].rotation=Vector3(1.38+sway,.75,0)
	for i in range(mini(arms.size(),2)):
		var socket: Node3D=arms[i].find_child("HandSocket*",false,false)
		if socket!=null: socket.basis=arms[i].basis.inverse()

func hand_socket() -> Node3D:
	return model.find_child("HandSocket1",true,false)

func muzzle() -> Node3D:
	return model.find_child("Muzzle",true,false)
