extends RefCounted

const CHASE=12.
const GOLD=Color("cc9035")
const CREAM=Color("ded1af")
const INK=Color("1b2431")
var path=PackedVector3Array()
var node: Node3D
var body: MeshInstance3D
var label: Label3D
var start_distance=0.
var speed=0.
var paid=false

func islands(seed_value: int) -> Array:
	return [(seed_value+1)%3,3+floori(seed_value/3.)%4]

func setup(g):
	if is_instance_valid(node): node.queue_free()
	node=null
	path=PackedVector3Array()
	paid=false
	# One early island and one late island, without advancing gameplay RNG.
	if g.realm not in islands(g.seed_value): return
	for branch in g.world.gate_route.shrine_paths:
		if branch.size()>path.size(): path=branch
	if path.is_empty(): return
	var length=(path.size()-1)*g.world.gate_route.STEP
	start_distance=clampf(length*.32,24.,48.)
	speed=minf(5.5,(length-start_distance-5.)/CHASE)
	node=Node3D.new()
	g.world.add_child(node)
	body=model()
	node.add_child(body)
	label=Label3D.new()
	label.position.y=3.62
	label.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	label.pixel_size=.009
	label.font_size=42
	label.outline_size=10
	label.modulate=Color("ffdf73")
	label.visible=false
	node.add_child(label)
	node.position=sample_path(g,start_distance)
	node.rotation.y=atan2(node.position.x,node.position.z)

func sample_path(g,metres: float) -> Vector3:
	var t=clampf(metres/g.world.gate_route.STEP,0.,path.size()-1.)
	var i=mini(floori(t),path.size()-2)
	var p=path[i].lerp(path[i+1],t-i)
	p.y=g.world.height_at(p.x,p.z)
	return p

func tick(g):
	if not is_instance_valid(node) or not node.visible: return
	if g.events.has("hare_done") or g.events.get("eclipse",false):
		node.visible=false
		return
	var host=not g.coop.active or g.coop.hosting
	if not g.events.has("hare_start"):
		body.position.y=.07*absf(sin(g.realm_time*3.))
		if not host or g.mode!="playing" or not g.party_in_radius(node.position,14.): return
		g.events.hare_start=g.realm_time
	var elapsed=maxf(0.,g.realm_time-g.events.hare_start)
	if elapsed>=CHASE:
		if host:
			g.events.hare_done="escaped"
			g.journal.event(g,"Golden hare escaped")
		node.visible=false
		g.hud.tell("The golden hare escaped",2)
		return
	if not label.visible:
		label.visible=true
		g.hud.tell("Catch the golden hare for a rare chest!",3)
		g.sound.effect("coin",node.position)
	var metres=start_distance+speed*elapsed
	node.position=sample_path(g,metres)
	var forward=sample_path(g,metres+1.)-node.position
	node.rotation.y=atan2(-forward.x,-forward.z)
	body.position.y=.48*absf(sin(elapsed*8.))
	body.rotation.x=.18*sin(elapsed*16.)
	label.text="CATCH  %ds" % ceili(CHASE-elapsed)
	if not host or not g.party_in_radius(node.position,2.6): return
	for offset in [0.,-4.,4.,-8.,8.]:
		var at=sample_path(g,metres+offset)
		if not g.coop.chest_near(at,false).is_empty(): continue
		g.events.hare_done="caught"
		drop(g,at)
		# Reliable delivery before a chest_open, even during a party pause.
		if g.coop.active: g.coop.broadcast({"type":"hare_drop","realm":g.realm,"pos":CoopSession.array(at)})
		break

func drop(g,at: Vector3):
	if paid: return
	paid=true
	if is_instance_valid(node): node.visible=false
	if g.coop.chest_near(at,false).is_empty(): g.make_chest(at,true,true)
	g.burst(at+Vector3.UP,GOLD,10)
	g.journal.event(g,"Golden hare caught")
	g.hud.tell("Golden hare caught!  Free rare chest",3)

func model() -> MeshInstance3D:
	var art=preload("res://scripts/secret_art.gd")
	var m=CartoonMesh.new()
	var amber=art.lit(Color("ffba3d"))
	m.ball(Vector3(0,.71,.12),Vector3(.88,.9,1.58),INK)
	m.ball(Vector3(0,.93,.12),Vector3(.94,.69,1.35),GOLD)
	m.ball(Vector3(0,1.17,-.55),Vector3(.84,.72,.95),GOLD)
	m.ball(Vector3(0,1.13,-.78),Vector3(.8,.46,.74),INK)
	m.spike(Vector3(0,1.12,-.83),Vector3(0,.98,-1.34),.27,CREAM)
	m.ball(Vector3(0,.85,.92),Vector3(.4,.43,.48),CREAM)
	m.box(Vector3(0,1.23,.38),Vector3(.89,.43,.68),INK)
	m.box(Vector3(0,1.38,.38),Vector3(.93,.16,.71),GOLD)
	m.box(Vector3(0,1.24,.74),Vector3(.27,.12,.04),amber)
	for x in [-1.,1.]:
		var base=Vector3(x*.22,1.31,-.34)
		var tip=Vector3(x*.49,2.52,.23)
		m.rod(base,base.lerp(tip,.64),.134,INK)
		m.spike(base.lerp(tip,.37),tip,.166,GOLD)
		m.can(base+Vector3.FORWARD*.14,tip+Vector3.FORWARD*.02,.032,amber)
		m.plank(Vector3(x*.312,1.2,-1.),Vector3(.19,.059,.096),amber,Vector3(0,x*.51,x*.34))
		m.plank(Vector3(x*.34,1.33,-.74),Vector3(.21,.14,.56),GOLD,Vector3(-.26,x*.26,0))
		m.box(Vector3(x*.32,1.26,.38),Vector3(.08,.47,.77),CREAM)
		m.ball(Vector3(x*.41,.59,.42),Vector3(.51,.87,.94),GOLD)
		m.can(Vector3(x*.62,.58,.41),Vector3(x*.71,.58,.41),.23,INK)
		m.can(Vector3(x*.71,.58,.41),Vector3(x*.726,.58,.41),.143,amber)
		m.rod(Vector3(x*.43,.44,.54),Vector3(x*.44,.15,.15),.13,INK)
		m.rod(Vector3(x*.33,.78,-.34),Vector3(x*.28,.23,-.67),.116,CREAM)
		for foot in [Vector3(x*.43,.12,.1),Vector3(x*.28,.12,-.74)]:
			m.plank(foot,Vector3(.29,.2,.53),GOLD,Vector3(-.16,0,0))
	return art.cast(m)
