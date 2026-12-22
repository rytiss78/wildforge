extends RefCounted

const ICE=Color("78e6ff")
const RUBY=Color("ef4938")
const INK=Color("17212e")
const BRASS=Color("b88952")
const STEEL=Color("596676")
const BONE=Color("d4d4cb")
const CLOTH=Color("68252b")
static var finish: ShaderMaterial

static func cast(m: CartoonMesh) -> MeshInstance3D:
	if finish==null:
		finish=ShaderMaterial.new()
		finish.shader=preload("res://shaders/relic_surface.gdshader")
		finish.set_shader_parameter("grain",preload("res://assets/illustrated/stone.png"))
	var mesh=MeshInstance3D.new()
	mesh.mesh=m.commit()
	mesh.material_override=finish
	return mesh

static func lamp(root,at,color,radius=3.):
	var light=OmniLight3D.new()
	light.position=at
	light.light_color=color
	light.light_energy=1.65
	light.omni_range=radius
	root.add_child(light)

static func lit(color: Color) -> Color:
	return Color(color,.4)

# Long fracture faces with a luminous seam down the broken edge.
static func star(parent: Node3D) -> Node3D:
	var m=CartoonMesh.new()
	for i in range(5):
		var dir=Vector3.RIGHT.rotated(Vector3.UP,i*2.4)
		var lower=dir*.13-Vector3.UP*.43
		var point=dir*(.12+i*.115)+Vector3.UP*(.96-.19*i)
		m.spike(lower,point,.3,Color("3e869c") if i%2 else STEEL)
		m.spike(lower+dir*.21,point,.11,lit(ICE))
		m.spike(lower,Vector3.DOWN*.86,.31,INK)
	var shard=cast(m)
	parent.add_child(shard)
	lamp(shard,Vector3.ZERO,ICE,2.4)
	return shard

static func trail(parent: Node3D) -> Node3D:
	var m=CartoonMesh.new()
	for i in range(12):
		var d=Vector3.RIGHT.rotated(Vector3.UP,i*2.4)
		var h=2.+fmod(i*2.72,6.)
		m.spike(d*.31,d*.7+Vector3.UP*h,.095,lit(ICE if i%3 else BONE))
		m.spike(d*.78+Vector3.UP*h,d*.85+Vector3.UP*(h+.8),.04,lit(ICE))
	var plume=cast(m)
	parent.add_child(plume)
	plume.quaternion=Quaternion(Vector3.UP,Vector3(10.,28.,-5.).normalized())
	return plume

# A travelling apothecary. The coat is cut in uneven panels around the pack.
static func broker(root: Node3D,trader=false):
	var m=CartoonMesh.new()
	m.box(Vector3(0,1.63,.32),Vector3(.91,1.18,.54),INK)
	m.ball(Vector3(0,1.53,0),Vector3(.84,1.12,.62),STEEL)
	for i in range(16):
		var a=i*TAU/16.
		var b=(i+1)*TAU/16.
		var side=Vector3(sin(a),0,cos(a))
		var next=Vector3(sin(b),0,cos(b))
		var hem=side*.62+Vector3(.16,.27+.1*sin(a*3.),.19)
		var end=next*.62+Vector3(.16,.27+.1*sin(b*3.),.19)
		m.panel(hem,end,next*.38+Vector3.UP*1.54,side*.38+Vector3.UP*1.54,[INK,Color("29323b"),Color("37363c")][i%3],0,Vector2.ZERO,true)
		m.can(hem,end,.017,BRASS)
	m.can(Vector3.UP*1.11,Vector3.UP*1.25,.446,Color("432f2b"))
	for side in [-1.,1.]:
		var x=side*.25
		m.rod(Vector3(x,.13,0),Vector3(x,.93,0),.145,INK)
		m.box(Vector3(x,.1,-.09),Vector3(.31,.21,.53),Color("28252a"))
		m.box(Vector3(x,1.13,-.39),Vector3(.26,.26,.16),Color("78513a"))
		m.box(Vector3(x,1.17,-.483),Vector3(.09,.08,.04),BRASS)
		var shoulder=Vector3(side*.48,1.81,0)
		var elbow=Vector3(side*.58,1.31,-.1)
		var hand=Vector3(side*.42,1.52,-.65)
		m.rod(shoulder,elbow,.156,INK)
		m.rod(elbow,hand,.135,STEEL)
		m.ball(hand,Vector3(.29,.2,.3),INK)
		for j in range(3):
			m.plank(shoulder-Vector3.UP*.094*j,Vector3(.45,.14,.65),[BONE,STEEL,INK][j],Vector3(0,0,-side*.36))
		var tank=Vector3(side*.55,1.27,.41)
		m.can(tank,tank+Vector3.UP*.95,.17,STEEL)
		for y in [.11,.75,.91]:
			m.can(tank+Vector3.UP*y,tank+Vector3.UP*(y+.047),.18,BRASS)
	# Hood, inset respirator, brow and a single slit of warm light.
	m.ball(Vector3(0,2.21,.04),Vector3(.91,.97,.94),Color("343540"))
	m.ball(Vector3(0,2.19,-.254),Vector3(.71,.74,.5),INK)
	m.box(Vector3(0,2.25,-.49),Vector3(.46,.052,.04),lit(Color("ffa451")))
	for x in [-1.,1.]:
		m.plank(Vector3(x*.22,2.39,-.41),Vector3(.48,.1,.24),STEEL,Vector3(0,0,-x*.32))
		m.can(Vector3(x*.14,2.08,-.42),Vector3(x*.14,2.08,-.56),.085,BRASS)
	for i in range(3):
		m.ball(Vector3(0,1.85+i*.075,-.03),Vector3(1.12-i*.07,.23,.96),CLOTH.lightened(i*.05))
	m.plank(Vector3(.34,1.54,-.42),Vector3(.23,.82,.09),CLOTH,Vector3(0,0,.26))
	# The regular trader carries a bound ledger and a roll of canvas.
	var jar=Vector3(0,1.54,-.69)
	if trader:
		m.can(Vector3(-.69,2.14,.55),Vector3(.69,2.14,.55),.22,Color("a0835b"))
		for x in [-.46,.46]:
			m.can(Vector3(x-.045,2.14,.55),Vector3(x+.045,2.14,.55),.235,INK)
			m.box(Vector3(x,1.66,.68),Vector3(.09,.84,.08),BRASS)
		m.can(Vector3.UP*2.46,Vector3.UP*2.55,.74,Color("583e33"))
		m.can(Vector3.UP*2.55,Vector3.UP*2.8,.46,Color("43352e"))
		m.can(Vector3.UP*2.56,Vector3.UP*2.62,.47,BRASS)
		m.spike(Vector3(.33,2.57,0),Vector3(.73,3.04,.22),.095,RUBY)
		for y in [-.09,.09]: m.box(jar+Vector3.UP*y,Vector3(.81,.045,.47),Color("723c29"))
		m.box(jar,Vector3(.76,.15,.43),BONE)
		m.box(jar,Vector3(.12,.25,.49),BRASS)
		m.ball(jar+Vector3.FORWARD*.26,Vector3(.13,.13,.06),Color("ffc65c"),0,0.,Vector2.ZERO,true)
		root.add_child(cast(m))
		return
	# Glass phial held in the open palms.
	m.can(jar-Vector3.UP*.08,jar,.34,BRASS)
	m.ball(jar+Vector3.UP*.21,Vector3(.39,.5,.39),lit(RUBY))
	m.can(jar+Vector3.UP*.4,jar+Vector3.UP*.53,.115,BRASS)
	for i in range(3):
		var shaft=Vector3(-.57+i*.1,2.1,.38)
		m.can(shaft,shaft+Vector3.UP*(.9-i*.23),.022,INK)
	m.box(Vector3(-.74,2.71,.38),Vector3(.35,.23,.037),CLOTH)
	root.add_child(cast(m))
	lamp(root,jar+Vector3.UP*.25,RUBY,1.35)

static func supply(root: Node3D):
	var m=CartoonMesh.new()
	# Three splayed feet carry a caged signal lantern and pennant.
	for i in range(3):
		var d=Vector3.BACK.rotated(Vector3.UP,i*TAU/3.)
		var foot=d*.91
		m.can(foot-Vector3.UP*.38,d*.28+Vector3.UP*1.95,.104,INK)
		m.can(foot+Vector3.UP*.05,d*.75+Vector3.UP*.52,.14,STEEL)
		m.can(d*.76+Vector3.UP*.49,d*.73+Vector3.UP*.57,.15,BRASS)
		m.can(d*.4+Vector3.UP*1.63,d*.29+Vector3.UP*1.96,.14,BRASS)
	for x in [-.48,.46]:
		var crate=Vector3(x,.33,-.55)
		m.box(crate,Vector3(.85,.76,.66),Color("654336"))
		for y in [-.32,.32]: m.box(crate+Vector3.UP*y,Vector3(.9,.09,.7),INK)
		for dx in [-.27,.27]: m.box(crate+Vector3.RIGHT*dx,Vector3(.08,.81,.71),BRASS)
		m.box(crate+Vector3.FORWARD*.34,Vector3(.25,.12,.02),BONE)
	m.can(Vector3.UP*1.74,Vector3.UP*2.12,.47,STEEL)
	m.can(Vector3.UP*2.1,Vector3.UP*2.83,.285,lit(ICE))
	for y in [2.11,2.83]:
		m.can(Vector3.UP*(y-.055),Vector3.UP*(y+.055),.45,BRASS)
	for i in range(6):
		var d=Vector3.FORWARD.rotated(Vector3.UP,i*TAU/6.)*.365
		m.can(d+Vector3.UP*2.11,d+Vector3.UP*2.83,.034,INK)
	m.spike(Vector3.UP*2.88,Vector3.UP*3.2,.51,INK)
	m.can(Vector3.UP*3.,Vector3.UP*4.05,.035,BRASS)
	m.panel(Vector3(0,3.98,0),Vector3(-.7,3.86,.1),Vector3(-.7,3.45,.1),Vector3(0,3.46,0),RUBY)
	m.panel(Vector3(-.7,3.86,.1),Vector3(-1.48,3.98,-.14),Vector3(-1.15,3.66,-.05),Vector3(-.7,3.45,.1),CLOTH)
	root.add_child(cast(m))

static func altar(root: Node3D,corrupt=true) -> Node3D:
	var m=CartoonMesh.new()
	var color=RUBY if corrupt else Color("58f3cd")
	m.can(Vector3.DOWN*.45,Vector3.UP*.27,1.27,INK)
	m.can(Vector3.UP*.27,Vector3.UP*.33,1.16,BRASS)
	m.can(Vector3.UP*.33,Vector3.UP*.46,1.05,STEEL)
	for i in range(12):
		var angle=i*TAU/12.
		var dir=Vector3.BACK.rotated(Vector3.UP,angle)
		var h=[2.6,.59,.78,1.8,.56,.63][i%6]
		if not corrupt: h*=.56
		var p=dir*1.04+Vector3.UP*h*.5
		m.plank(p,Vector3(.34,h,.36),INK,Vector3(0,angle,0))
		m.plank(p+dir*.21,Vector3(.24,h+.24,.08),BONE,Vector3(-.085,angle,0))
		m.plank(p+dir*.257,Vector3(.05,h*.74,.035),STEEL,Vector3(-.085,angle,0))
		m.plank(p-dir*.19,Vector3(.055,h*.91,.06),lit(color),Vector3(0,angle,0))
		if h>1.:
			m.spike(p+Vector3.UP*h*.38,dir*.87+Vector3.UP*(h+.78),.2,BONE)
			m.plank(dir*1.44+Vector3.UP*.49,Vector3(.19,1.58,.23),STEEL,Vector3(-.73,angle,0))
		m.plank(dir*.81+Vector3.UP*.49,Vector3(.075,.035,.23),lit(color),Vector3(0,angle,0))
	root.add_child(cast(m))
	var core=CartoonMesh.new()
	if corrupt:
		core.ball(Vector3.ZERO,Vector3.ONE*.91,INK)
		for j in range(2):
			for i in range(30):
				var a=i*TAU/30.
				if i%10==0: continue
				var p=Vector3(cos(a),sin(a),0)*(.63+j*.095)
				core.plank(p,Vector3(.045,.15,.075),lit(color) if j==0 else BRASS,Vector3(0,0,a))
		core.ball(Vector3(0,0,-.415),Vector3(.41,.058,.22),lit(color))
	else:
		for i in [-1,0,1]:
			var p=Vector3(i*.21,0,-abs(i)*.07)
			core.plank(p,Vector3(.56,.85,.07),BRASS,Vector3(0,0,-i*.34))
			core.plank(p,Vector3(.48,.77,.085),INK,Vector3(0,0,-i*.34))
		core.plank(Vector3.ZERO,Vector3(.24,.24,.13),lit(color),Vector3(0,0,.785))
	var relic=cast(core)
	relic.position.y=1.62 if corrupt else 1.35
	root.add_child(relic)
	lamp(root,Vector3.UP*1.2,color)
	return relic

static func arch(root: Node3D):
	var m=CartoonMesh.new()
	for i in range(52):
		var a=i*TAU/52.
		var axis=Vector3(cos(a),sin(a),0)
		var center=Vector3.UP*1.82
		m.plank(center+axis*2.08,Vector3(.25,.24,.48),STEEL if i%4==0 else INK,Vector3(0,0,a))
		m.plank(center+axis*1.94,Vector3(.029,.24,.51),lit(ICE),Vector3(0,0,a))
		if i%5==1: m.plank(center+axis*2.31,Vector3(.37,.17,.24),BRASS,Vector3(0,0,a))
	for x in [-1.,1.]:
		m.plank(Vector3(x*1.97,.64,0),Vector3(.55,2.1,.86),INK,Vector3(0,0,-x*.32))
		m.plank(Vector3(x*2.23,.84,0),Vector3(.14,2.6,.44),BONE,Vector3(0,0,-x*.28))
	root.add_child(cast(m))
	lamp(root,Vector3.DOWN*.1,ICE,4.)

static func orchard(world: Node3D) -> Node3D:
	var root=Node3D.new()
	world.add_child(root)
	var exit=Node3D.new()
	root.add_child(exit)
	exit.position=Vector3(5.,0,6.)
	arch(exit)
	var m=CartoonMesh.new()
	m.can(Vector3.DOWN*2.,Vector3.DOWN*.08,12.,INK)
	var pool=MeshInstance3D.new()
	var disc=CylinderMesh.new()
	disc.height=.09
	disc.top_radius=12.
	disc.bottom_radius=12.
	disc.radial_segments=72
	pool.mesh=disc
	var water=ShaderMaterial.new()
	water.shader=preload("res://shaders/island_floor.gdshader")
	water.set_shader_parameter("island",5)
	water.set_shader_parameter("inverted_pool",true)
	water.set_shader_parameter("skies",preload("res://assets/illustrated/outer-skies.png"))
	water.set_shader_parameter("brush",preload("res://assets/illustrated/clover-earth.png"))
	water.set_shader_parameter("tracks",ImageTexture.create_from_image(Image.create(1,1,false,Image.FORMAT_RGBA8)))
	pool.material_override=water
	root.add_child(pool)
	var rng=RandomNumberGenerator.new()
	rng.seed=305
	for i in range(96):
		var dir=Vector3.RIGHT.rotated(Vector3.UP,i*TAU/96.)
		var p=dir*rng.randf_range(10.3,12.3)
		var h=rng.randf_range(.15,2.9) if absf(p.x)>7.8 else rng.randf_range(.08,.47)
		m.plank(p-Vector3.UP*.7,Vector3(1.34,h+1.35,1.75),[INK,Color("263449"),Color("354157")][i%3],Vector3(.19,i,.42))
		m.spike(p-Vector3.UP*.8,p*1.15+Vector3.UP*h,.9,INK)
		if absf(p.x)<4. or i%5==1: continue
		var clump=dir*rng.randf_range(7.5,10.7)
		m.ball(clump-Vector3.UP*.15,Vector3(2.4,.51,1.53),INK)
		for k in range(42):
			var foot=clump+Vector3(rng.randf_range(-.84,.84),.03,rng.randf_range(-.51,.51))
			var tip=foot+Vector3(rng.randf_range(.08,.38),rng.randf_range(.22,.84),.1)
			var w=Vector3(.017,0,.012)
			m.panel(foot-w,foot+w,tip+w*.05,tip-w*.05,Color("805437") if k%6 else Color("ebba74"),0,Vector2.ZERO,true)
	for i in range(5):
		var tree=MeshInstance3D.new()
		tree.mesh=NatureScenery.mesh(world,0,i%2)
		tree.material_override=world.scenery_material
		tree.position=[Vector3(-8,0,-4),Vector3(8,0,-3),Vector3(5,0,-8),Vector3(-6,0,-8),Vector3(-9,0,2)][i]
		tree.scale=Vector3.ONE*(.64+.07*(i%3))
		tree.rotation.y=i*2.4
		root.add_child(tree)
	for i in range(13):
		var p=Vector3(sin(i*.68)*.78,-.038,6.-i)
		m.plank(p,Vector3(1.6,.19,1.23),STEEL,Vector3(.03,i*.19,.01))
		m.box(p+Vector3(.65,.105,0),Vector3(.06,.018,.23),lit(ICE))
	var base=Vector3.FORWARD*6.
	for i in range(10):
		var dir=Vector3.RIGHT.rotated(Vector3.UP,i*TAU/10.)
		m.spike(base+dir*.77,base+dir*.39+Vector3.UP*(1.+.27*sin(i)),.36,INK)
	root.add_child(cast(m))
	var fruit=CartoonMesh.new()
	fruit.ball(Vector3.ZERO,Vector3.ONE*.91,lit(Color("ffb454")))
	for i in range(6):
		var dir=Vector3.RIGHT.rotated(Vector3.UP,i*TAU/6.)
		fruit.spike(Vector3.DOWN*.5,dir*.69+Vector3.UP*.18,.2,BRASS)
	var prize=cast(fruit)
	prize.name="Fruit"
	prize.position=base+Vector3.UP*1.65
	root.add_child(prize)
	lamp(prize,Vector3.ZERO,Color("ffb354"),5.)
	return root
