extends RefCounted

# Square base, roughly 52-degree faces. The foundation extends through the
# ice and the same five vertices define the solid hull on the island.
const SLOPE=.785
var sites=[]
var foundations=[]

static func corners(height:float) -> PackedVector3Array:
	var half=height*SLOPE
	return PackedVector3Array([Vector3(-half,0,-half),Vector3(half,0,-half),
		Vector3(half,0,half),Vector3(-half,0,half),Vector3.UP*height])

static func monument(mesh:CartoonMesh,base:Vector3,height:float,angle:float):
	var pts=corners(height)
	var tip=base+pts[4]
	for i in range(4):
		var a=base+pts[i].rotated(Vector3.UP,angle)
		var b=base+pts[(i+1)%4].rotated(Vector3.UP,angle)
		var tint=Color("76c9ef") if i%2 else Color("285eab")
		for row in range(18):
			var t=row/18.
			var u=(row+1)/18.
			var colour=tint.lightened(.025*(row%3)) if row<17 else Color("d9ffff")
			mesh.panel(a.lerp(tip,t),b.lerp(tip,t),b.lerp(tip,u),a.lerp(tip,u),colour)
		for t in [.37,.39,.82,.944]:
			mesh.rod(a.lerp(tip,t),b.lerp(tip,t),height*.0024,Color("98faff",.9))
		mesh.rod(a,tip,height*.0025,Color("ccfaff"))

func occupied(p:Vector3,margin:float) -> bool:
	for site in sites:
		if Vector2(p.x,p.z).distance_to(site.center)<site.radius+margin: return true
	return false

func setup(w):
	# The foliage outline pass deforms differently from rigid ice faces.
	w.scenery_material.next_pass=null
	w.scenery_material.set_shader_parameter("glacier",true)
	# Keep the distant group at full world scale for parallax. Its shader
	# projects just the skyline behind streamed terrain.
	var horizon=CartoonMesh.new()
	for i in range(4):
		var angle=i*TAU/4+.48
		var base=Vector3.FORWARD.rotated(Vector3.UP,angle)*690
		var height=[147.,112.,138.,125.][i]
		foundations.append({"center":Vector2(base.x,base.z),"radius":height*SLOPE*sqrt(2.)})
		monument(horizon,base-Vector3.UP*height*(.18+.055*(i%3)),height,angle+.51)
	var skyline=MeshInstance3D.new()
	skyline.name="GizaHorizon"
	skyline.mesh=horizon.commit()
	skyline.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var sky_ice=ShaderMaterial.new()
	sky_ice.shader=preload("res://shaders/glacier_horizon.gdshader")
	skyline.material_override=sky_ice
	w.add_child(skyline)

	var rng=RandomNumberGenerator.new()
	rng.seed=w.seed_value+6703
	var gate=w.portal_site()
	for attempt in range(800):
		if sites.size()>=4: break
		var height=[49.,42.,38.,34.][sites.size()]
		var depth=height*rng.randf_range(.24,.43)
		# Reserve the exposed diagonal plus a terrain allowance at the ice line.
		var radius=(height-depth)*SLOPE*sqrt(2.)+4
		var p=Vector3.FORWARD.rotated(Vector3.UP,rng.randf()*TAU)*rng.randf_range(96,305)
		var center=Vector2(p.x,p.z)
		# Separate the complete square foundations even when deeply buried.
		var foundation=height*SLOPE*sqrt(2.)
		if center.length()+foundation+10>w.shore_radius(p): continue
		if foundations.any(func(f):return center.distance_to(f.center)<f.radius+foundation+70 or absf(center.angle_to(f.center))<.32): continue
		if sites.any(func(s):return absf(center.angle_to(s.center))<PI/4): continue
		if w.crossing_distance(p)<radius*.63: continue
		if center.distance_to(Vector2(gate.x,gate.z))<radius+32: continue
		if w.landmarks.any(func(q):return center.distance_to(Vector2(q.x,q.z))<radius+25): continue
		if w.climb_mesas.any(func(m):return center.distance_to(m.center)<radius+m.radius+15): continue
		p.y=w.height_at(p.x,p.z)-depth
		foundations.append({"center":center,"radius":foundation})
		sites.append({"center":center,"radius":radius})
		var node=MeshInstance3D.new()
		node.name="IcePyramid"+str(sites.size())
		var ice=CartoonMesh.new()
		monument(ice,Vector3.ZERO,height,0)
		node.mesh=ice.commit()
		node.material_override=w.scenery_material
		node.position=p
		node.rotation.y=.35
		w.add_child(node)
		var body=StaticBody3D.new()
		body.set_meta("natural_obstacle",true)
		node.add_child(body)
		var hull=CollisionShape3D.new()
		var shape=ConvexPolygonShape3D.new()
		shape.points=corners(height)
		hull.shape=shape
		body.add_child(hull)
