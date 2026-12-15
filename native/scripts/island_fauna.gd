extends RefCounted

# Local to an island. Each streamed cell owns its batch, including at the rim.
var shape: ArrayMesh
var paint: ShaderMaterial

func setup(island: int):
	paint=ShaderMaterial.new()
	paint.shader=preload("res://shaders/island_fauna.gdshader")
	paint.set_shader_parameter("island",island)
	var surface=SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	if island in [3,4]:
		# Six-armed ice crystals or little curls of scorched foil.
		for i in range(6 if island==3 else 2):
			var axis=Vector3.RIGHT.rotated(Vector3.UP,i*TAU/6)
			var cross=axis.cross(Vector3.UP)*.035
			face(surface,[Vector3.ZERO,axis*.12+cross,axis*.24+Vector3.UP*.04,axis*.12-cross],.7)
	else:
		for side in [-1,1]:
			var hinge=Vector3(.018*side,0,0)
			if island in [1,5]:
				# Swept wings and two long ribbon tails.
				face(surface,[Vector3(0,0,-.32),Vector3(.66*side,.06,.12),Vector3(.21*side,0,.15),Vector3(0,.08,.23)],.66)
				face(surface,[Vector3(.1*side,0,.12),Vector3(.16*side,0,.14),Vector3(.2*side,-.06,.81)],1.)
			else:
				# Two lobes per wing, with a contrasting band and pale tips.
				for lobe in [-1,1]:
					var a=Vector3(.28*side,.03,.29*lobe)
					var b=Vector3(.38*side,.02,.055*lobe)
					if lobe>0: a*=.78;b*=.78
					face(surface,[hinge+Vector3(0,0,.1*lobe),a*.82,b*.82,hinge],.6)
					face(surface,[a*.82,a,b,b*.82],.1)
					face(surface,[a,a*.79+b*.21,a*1.12],1.)
		face(surface,[Vector3(0,0,-.18),Vector3(.036,.054,0),Vector3(0,0,.22),Vector3(-.036,.054,0)],.15)
	shape=surface.commit()

func face(surface: SurfaceTool,points: Array,tone: float):
	for i in range(1,points.size()-1):
		for v in [points[0],points[i],points[i+1]]:
			surface.set_uv(Vector2(tone,0))
			surface.add_vertex(v)

func scatter(w,root: Node3D,cell: Vector2i):
	var rng=RandomNumberGenerator.new()
	rng.seed=w.seed_value+cell.x*95531+cell.y*3877+w.realm*619
	var poses=[]
	var high=w.realm in [1,5]
	for i in range(14 if high else 48):
		var anchor=root.position+Vector3(rng.randf(),0,rng.randf())*w.CHUNK
		if w.dangerous(anchor): continue
		for j in range(rng.randi_range(1,3)):
			var p=anchor+Vector3(rng.randf_range(-1.6,1.6),0,rng.randf_range(-1.6,1.6))
			p.y=w.height_at(p.x,p.z)+(rng.randf_range(3.8,7.5) if high else rng.randf_range(.85,2.4))
			if w.realm==6: p.y+=1.55
			var size=rng.randf_range(.55,1.05)
			poses.append(Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3.ONE*size),p-root.position))
	if poses.is_empty(): return
	var batch=MultiMesh.new()
	batch.transform_format=MultiMesh.TRANSFORM_3D
	batch.mesh=shape
	batch.instance_count=poses.size()
	for i in range(poses.size()): batch.set_instance_transform(i,poses[i])
	var node=MultiMeshInstance3D.new()
	node.name="IslandFauna"
	node.multimesh=batch
	node.material_override=paint
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.extra_cull_margin=6
	node.visibility_range_end=65
	root.add_child(node)
