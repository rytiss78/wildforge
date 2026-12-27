extends RefCounted
# Per-world resources. The world owns all scene nodes and clears them on travel.
const INNER=preload("res://assets/illustrated/island-skies.png")
const OUTER=preload("res://assets/illustrated/outer-skies.png")
const HAZE=["","9375ba","687c91","93c5df","ab7233","907aa7","c7bd92","241642"]
var floor_paint: ShaderMaterial
var grass: ShaderMaterial
var glass: MeshInstance3D
var storm
var pyramids
var travel=0.0
var clock=0.0
var field: Image
var texture: ImageTexture
var previous={}
var last_centre=Vector2.ZERO
var blades: ArrayMesh
var landings=PackedVector3Array()
var fauna
var waves=PackedVector4Array()
var reset_waves=true

func impact(w,at: Vector3,radius: float):
	if w.realm not in [0,5,6] or absf(at.y-w.height_at(at.x,at.z))>radius+1.: return
	if waves.size()==3: waves.remove_at(0)
	waves.append(Vector4(at.x,at.z,clampf(radius,1.5,9.),0.))

func update_waves(w,delta: float):
	if waves.is_empty() and not reset_waves: return
	for i in range(waves.size()-1,-1,-1):
		var wave=waves[i]
		wave.w+=delta/.92
		if wave.w>=1.: waves.remove_at(i)
		else: waves[i]=wave
	var paint: ShaderMaterial=GroundCover.paints.get(0) if w.realm==0 else floor_paint if w.realm==5 else grass
	if paint==null: return
	paint.set_shader_parameter("wave_count",waves.size())
	if not waves.is_empty():
		var slots=waves.duplicate()
		slots.resize(3)
		paint.set_shader_parameter("waves",slots)
	reset_waves=false

func setup(w):
	if w.realm>0 and w.realm not in [6,RealmWorld.ARENA] and DisplayServer.get_name()!="headless":
		fauna=preload("res://scripts/island_fauna.gd").new()
		fauna.setup(w.realm)
	if w.realm==0: return
	var sheet=INNER if w.realm<=4 else OUTER
	w.sky_paint.set_shader_parameter("island",w.realm)
	w.sky_paint.set_shader_parameter("panorama",sheet)
	if w.realm==7:
		glass=MeshInstance3D.new();glass.name="GlassHorizon"
		var plane=PlaneMesh.new();plane.size=Vector2(390,390);glass.mesh=plane
		var shader=ShaderMaterial.new();shader.shader=preload("res://shaders/glass_walk.gdshader")
		glass.material_override=shader;glass.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		w.add_child(glass);glass.position.y=1.3
		return
	floor_paint=ShaderMaterial.new();floor_paint.shader=preload("res://shaders/island_floor.gdshader")
	floor_paint.set_shader_parameter("island",w.realm)
	floor_paint.set_shader_parameter("skies",sheet)
	floor_paint.set_shader_parameter("brush",preload("res://assets/illustrated/clover-earth.png"))
	if w.realm==4:
		storm=preload("res://scripts/dump_storm.gd").new()
		storm.setup(w)
	if w.realm in [5,6]:
		field=Image.create(128,128,false,Image.FORMAT_RGBA8);field.fill(Color.BLACK)
		texture=ImageTexture.create_from_image(field)
		grass=ShaderMaterial.new();grass.shader=preload("res://shaders/prairie.gdshader")
		for paint in [grass,floor_paint]: paint.set_shader_parameter("tracks",texture)

func update(g,w,p: Vector3,delta: float):
	if w.realm in [0,5,6]: update_waves(w,delta)
	if fauna!=null:
		fauna.paint.set_shader_parameter("hero",p)
		fauna.paint.set_shader_parameter("density",EffectDetail.particles*(.2 if w.eclipse else 1.))
	if w.realm==0 and GroundCover.paints.has(0):
		GroundCover.paints[0].set_shader_parameter("hero",p)
	if w.realm==0: return
	w.environment.fog_light_color=Color(HAZE[w.realm]).darkened(.35 if w.eclipse else .0)
	if w.realm==7:
		travel+=delta
		w.sky_paint.set_shader_parameter("travel",travel)
		glass.material_override.set_shader_parameter("travel",travel)
		glass.position=Vector3(p.x,1.3,p.z)
		var contacts=PackedVector4Array([Vector4(p.x,p.z,1.3,1)])
		for enemy in g.enemies:
			if enemy.boss and not enemy.dead and is_instance_valid(enemy.node):
				var at=enemy.node.position
				contacts.append(Vector4(at.x,at.z,maxf(2.2,enemy.get("radius",2.0)),1))
				if contacts.size()>=16: break
		for group in [g.hazards,g.projectiles]:
			for attack in group:
				if contacts.size()>=16: break
				if not is_instance_valid(attack.node): continue
				var at=attack.node.global_position
				if at.distance_squared_to(p)<3600:
					contacts.append(Vector4(at.x,at.z,attack.get("radius",.58),.65))
		glass.material_override.set_shader_parameter("count",contacts.size())
		contacts.resize(16)
		glass.material_override.set_shader_parameter("contacts",contacts)
		return
	if storm!=null: storm.update(g,w,p,delta)
	clock-=delta
	if field==null or clock>0: return
	clock=.10
	var centre=Vector2(p.x,p.z).snapped(Vector2(.5,.5))
	field.fill(Color.BLACK)
	var live={}
	for enemy in g.enemies:
		if enemy.dead or not is_instance_valid(enemy.node): continue
		var at=enemy.node.position
		if at.distance_squared_to(p)>900 or at.y>w.height_at(at.x,at.z)+2.5: continue
		var id=enemy.node.get_instance_id()
		var old=previous.get(id,at)
		live[id]=at
		stamp(at,centre,Color(.74,0,0),3)
		if old.distance_squared_to(at)>.006: stamp(old,centre,Color(.99,0,0),3)
	previous=live
	if w.realm==6:
		for landing in landings:
			stamp(landing,centre,Color(0,1,0),9)
		for chest in g.chests:
			if not chest.get("destroyed",false) and is_instance_valid(chest.node):
				stamp(chest.node.position,centre,Color(0,1,0),5)
		# Peel the grass away from the character and the camera's line of sight.
		var back=g.camera.global_basis.z;back.y=0
		back=back.normalized()
		# Tall tips can lean in from beyond the hero, especially on slopes.
		# Leave the chest and enemy channels independent of camera clearance.
		for i in range(-1,7): stamp(p+back*i,centre,Color(0,0,1),5)
	else:
		stamp(p,centre,Color(.98,0,0),5)
	texture.update(field)
	for paint in [grass,floor_paint]: paint.set_shader_parameter("track_center",centre)
	last_centre=centre

func stamp(at: Vector3,centre: Vector2,color: Color,radius: int):
	var pixel=Vector2i((Vector2(at.x,at.z)-centre)*2)+Vector2i(64,64)
	if pixel.x<radius or pixel.y<radius or pixel.x>=128-radius or pixel.y>=128-radius: return
	for x in range(-radius,radius+1):
		for y in range(-radius,radius+1):
			var falloff=1.-smoothstep(.42,1.,Vector2(x,y).length()/radius)
			if falloff>0:
				var pos=pixel+Vector2i(x,y)
				var prev=field.get_pixelv(pos)
				field.set_pixelv(pos,Color(maxf(prev.r,color.r*falloff),maxf(prev.g,color.g*falloff),maxf(prev.b,color.b*falloff)))

func meadow(w,root,cell,rng):
	if blades==null:
		var surface=SurfaceTool.new();surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in range(23):
			var ang=i*2.4
			var foot=Vector3(sin(ang),0,cos(ang))*sqrt(i*.051)
			var width=Vector3(cos(ang),0,-sin(ang))*.14
			var tip=foot+Vector3(.34,2.1+.36*sin(i*8.),.12)
			for point in [foot-width-Vector3.UP*.28,foot+width-Vector3.UP*.28,tip]:
				surface.set_uv(Vector2(i/23.,1 if point==tip else 0));surface.add_vertex(point)
		surface.generate_normals();blades=surface.commit()
	var transforms=[]
	for i in range(48):
		for j in range(48):
			var p=Vector3(i+rng.randf(),0,j+rng.randf())*(w.CHUNK/48.)+root.position
			if w.dangerous(p): continue
			p.y=w.height_at(p.x,p.z)
			transforms.append(Transform3D(Basis(Vector3.UP,rng.randf()*TAU),p-root.position))
	var multi=MultiMesh.new();multi.transform_format=MultiMesh.TRANSFORM_3D;multi.mesh=blades;multi.instance_count=transforms.size()
	for i in range(transforms.size()): multi.set_instance_transform(i,transforms[i])
	var field_node=MultiMeshInstance3D.new();field_node.name="LongGrass";field_node.multimesh=multi
	field_node.material_override=grass;field_node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	field_node.visibility_range_end=65;root.add_child(field_node)
