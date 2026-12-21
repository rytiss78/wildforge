extends RefCounted

const CHASE=12.
const GOLD=Color("ffb21a")
const CREAM=Color("fff1bd")
const INK=Color("32172c")
var path=PackedVector3Array()
var node: Node3D
var body: MeshInstance3D
var label: Label3D
var start_distance=0.
var speed=0.
var paid=false

func setup(g):
	if is_instance_valid(node): node.queue_free()
	node=null
	path=PackedVector3Array()
	paid=false
	# One early island and one late island, without advancing gameplay RNG.
	if g.realm not in [(g.seed_value+1)%3,3+floori(g.seed_value/3.)%4]: return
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
	var m=CartoonMesh.new()
	m.ball(Vector3(0,.63,.1),Vector3(1.09,1.04,1.35),GOLD)
	m.ball(Vector3(0,.62,-.3),Vector3(.88,.9,.72),CREAM)
	m.ball(Vector3(0,.73,.81),Vector3.ONE*.46,CREAM)
	m.ball(Vector3(0,1.18,-.46),Vector3(1.28,1.05,1.05),GOLD)
	m.ball(Vector3(0,.92,-.42),Vector3(1.15,.21,1.05),Color("d82f35"))
	m.box(Vector3(0,1.16,.41),Vector3(.95,.63,.69),Color("913b22"))
	m.box(Vector3(0,1.21,.41),Vector3(.99,.1,.73),INK)
	m.box(Vector3(0,1.2,.8),Vector3(.24,.25,.08),GOLD)
	for side in [-1,1]:
		var x=float(side)
		var tilt=Vector3(.22,0,-x*.23)
		m.ball(Vector3(x*.34,1.99,-.29),Vector3(.37,1.26,.33),GOLD,0,0,Vector2.ZERO,false,tilt)
		m.ball(Vector3(x*.34,2.,-.39),Vector3(.22,.96,.2),Color("ff7656"),0,0,Vector2.ZERO,false,tilt)
		m.ball(Vector3(x*.45,.45,.28),Vector3(.55,.78,.88),GOLD)
		m.ball(Vector3(x*.46,.16,.09),Vector3(.48,.31,.74),CREAM)
		m.ball(Vector3(x*.29,.24,-.46),Vector3(.32,.43,.42),GOLD)
		m.ball(Vector3(x*.14,1.06,-.88),Vector3(.43,.34,.33),CREAM)
		m.ball(Vector3(x*.36,1.31,-.86),Vector3(.18,.24,.14),INK)
		m.ball(Vector3(x*.34,1.36,-.92),Vector3.ONE*.066,Color.WHITE)
		m.box(Vector3(x*.32,1.16,.41),Vector3(.1,.68,.74),GOLD)
	m.ball(Vector3(0,1.16,-1.03),Vector3(.17,.13,.1),INK)
	var mesh=MeshInstance3D.new()
	mesh.mesh=m.commit()
	var paint=StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo=true
	mesh.material_override=paint
	return mesh
