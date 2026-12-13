extends RefCounted
class_name BiomeLandmarks

const NAMES=["Heartroot Grove","Glowcap Hollow","Moonshard Thicket","The Weeping Sky","Emberroot Hollow","Astral Reef","The Scrap Crown"]
const COLORS=[Color("285b50"),Color("563661"),Color("344962"),Color("42626b"),Color("612b36"),Color("443465"),Color("5a3a24")]

static func cut_stone(root: Node3D,color: Color,p: Vector3,dimensions: Vector3) -> MeshInstance3D:
	var mesh=SphereMesh.new();mesh.radial_segments=7;mesh.rings=3;mesh.radius=.5;mesh.height=1
	var node=ToonArt.part(root,mesh,color,p);node.scale=dimensions
	return node

static func box(root: Node3D,color: Color,p: Vector3,size: Vector3,solid: bool=false) -> MeshInstance3D:
	var mesh=BoxMesh.new();mesh.size=size
	var node=ToonArt.part(root,mesh,color,p)
	if solid: node.create_convex_collision()
	return node

static func column(root: Node3D,color: Color,p: Vector3,radius: float,height: float):
	var node=ToonArt.tube(root,color,p,radius*.8,radius,height)
	node.create_convex_collision()

static func ring(root: Node3D,color: Color,p: Vector3,radius: float):
	var mesh=TorusMesh.new();mesh.inner_radius=radius-.32;mesh.outer_radius=radius+.32;mesh.rings=32;mesh.ring_segments=8
	return ToonArt.part(root,mesh,color,p)

# Radial stone voussoirs and inlaid brass. Two batches for the whole arch.
static func broken_gate(g,gate: Node3D):
	var rock=CartoonMesh.new()
	var light=CartoonMesh.new()
	var centre=Vector3.UP*4.68
	for i in range(32):
		if i in [5,7,8,9,10,12,17,29]: continue
		var angle=i*TAU/32
		var out=Vector3(cos(angle),sin(angle),0)
		var rot=Basis(Vector3.BACK,angle)
		var p=centre+out*(4.82+(.48 if i in [6,11] else .06*sin(i*3.1)))
		var size=Vector3(1.05+.31*cos(i*2.7),.90,1.52)
		var dark=Color("4e4141").lightened(.025*(i%4))
		rock.add("box",Transform3D(rot*Basis.from_scale(size),p),dark)
		rock.add("box",Transform3D(rot*Basis.from_scale(Vector3(.29,.83,1.57)),p-out*.23),Color("b57b36"))
		light.add("box",Transform3D(rot*Basis.from_scale(Vector3(.11,.84,1.61)),p-out*.43),Color("ffb64b"))
		if i%3==0:
			light.add("box",Transform3D(rot*Basis.from_scale(Vector3(.42,.074,1.59)),p),Color("ffd785"))
	for side in [-1,1]:
		for i in range(3):
			rock.box(Vector3(side*(3.25+i*.95),.39,0),Vector3(.88,2.1+i*.7,2.1-i*.3),Color("41343b"))
	for batch in [rock,light]:
		var node=MeshInstance3D.new();node.mesh=batch.commit()
		var paint=StandardMaterial3D.new();paint.vertex_color_use_as_albedo=true
		if batch==light:
			paint.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
			paint.emission_enabled=true;paint.emission=Color("ff9f31");paint.emission_energy_multiplier=1.4
		node.material_override=paint;gate.add_child(node)
		node.name="SunInlay" if batch==light else "BrokenArch"
	var pool=CylinderMesh.new();pool.top_radius=3.0;pool.bottom_radius=3.3;pool.height=.16
	g.shape(pool,Color("ffc65d"),gate,Vector3.UP*.13,1.5)

# The gate grove's centre trunk becomes a watchtower on the same footprint.
static func observatory(root: Node3D):
	var m=CartoonMesh.new()
	var slate=Color("28323b");var beam=Color("522e25");var copper=Color("985431")
	m.can(Vector3.DOWN*.35,Vector3.UP*13,1.46,slate)
	for y in [1,5,9,12]:
		m.can(Vector3.UP*y,Vector3.UP*(y+.23),1.55,beam)
	m.can(Vector3.UP*12,Vector3.UP*14.2,3.0,beam)
	m.can(Vector3.UP*14.2,Vector3.UP*16.8,2.52,slate)
	m.ball(Vector3.UP*16.8,Vector3(5.5,4.7,5.5),Color("37545a"))
	m.spike(Vector3.UP*18.7,Vector3.UP*21.2,.22,copper)
	for k in range(12):
		var direction=Vector3(sin(k*TAU/12),0,cos(k*TAU/12))
		m.rod(direction*1.35+Vector3.UP*9,direction*2.9+Vector3.UP*12,.13,beam)
		m.rod(direction*2.47+Vector3.UP*16.7,direction*2.94+Vector3.UP*14,.10,copper)
		var pane=box(root,Color("ffb448"),direction*2.5+Vector3.UP*15.55,Vector3(.58,1.12,.13))
		pane.rotation.y=k*TAU/12
		pane.material_override=pane.material_override.duplicate()
		pane.material_override.emission_enabled=true;pane.material_override.emission=Color("ffa137")
	var tower=MeshInstance3D.new();tower.name="Observatory";tower.mesh=m.commit()
	var paint=StandardMaterial3D.new();paint.vertex_color_use_as_albedo=true
	tower.material_override=paint;root.add_child(tower)

static func build(world: Node3D,biome: int,p: Vector3):
	var root=Node3D.new();root.name="Landmark_"+str(world.landmarks.size()-1);root.set_meta("biome",biome);root.position=p;world.add_child(root)
	root.set_meta("natural_landmark",true)
	# Leave the original interaction/reward clearing open and at terrain height.
	# Three asymmetric growths form a grove rather than a house or a platform.
	for i in range(3):
		var growth=Node3D.new();root.add_child(growth)
		var offset=Vector3((i-1)*11,0,-18-abs(i-1)*5)
		offset.y=world.height_at(p.x+offset.x,p.z+offset.z)-p.y;growth.position=offset
		# Cloudwilds' willow canopy framed the whole view from normal play distance.
		var scale_value=(.55 if biome==3 else 2.25) if i==1 else 1.1
		var growth_variant=(1 if biome==3 and i==0 else 0 if i==1 else i)
		if biome==0 and world.landmarks.size()==2 and i==1:
			observatory(growth)
			NatureScenery.collision(growth,biome,growth_variant,scale_value)
			continue
		var plant=MeshInstance3D.new();plant.name="AncientGrowth"
		plant.mesh=NatureScenery.mesh(world,biome,growth_variant)
		plant.material_override=world.scenery_material;plant.scale=Vector3.ONE*scale_value;plant.rotation.y=i*1.7;growth.add_child(plant)
		NatureScenery.collision(growth,biome,growth_variant,scale_value)
		NatureScenery.light(growth,biome,3.0,true)
