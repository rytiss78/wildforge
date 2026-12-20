extends RefCounted

const RADIUS=4.
const SECONDS=3.
const TEAL=Color("69ffe0")
const GOLD=Color("ffda84")
var sites=[]

func setup(g):
	sites.clear()
	if g.realm==RealmWorld.ARENA: return
	var progress=[]
	for at in g.world.gate_route.shrine_sites:
		var root=Node3D.new()
		root.name="CardShrine"+str(sites.size())
		g.world.add_child(root)
		root.position=at
		ToonArt.tube(root,Color("284451"),Vector3.UP*.17,.8,1.,.42)
		ToonArt.tube(root,GOLD,Vector3.UP*.42,.75,.79,.09)
		ToonArt.tube(root,Color("17665f"),Vector3.UP*.67,.47,.68,.44)
		var gem=ToonArt.ball(root,TEAL,Vector3.UP*1.35,Vector3(.34,.61,.34))
		var label=Label3D.new()
		label.billboard=BaseMaterial3D.BILLBOARD_ENABLED
		label.position.y=2.65;label.pixel_size=.012;label.font_size=42
		label.modulate=TEAL;label.outline_modulate=Color("102538");label.outline_size=10
		label.text="✦  CARD";label.visibility_range_end=45.
		root.add_child(label)
		sites.append({"node":root,"gem":gem,"label":label,"paint":ring(g,root),"percent":-1})
		progress.append(0.)
	g.events.shrines=progress

# Lay a thin ring on the actual mesh, including sloping clearings.
func ring(g,root):
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(96):
		for corner in [0,1,2,2,1,3]:
			var u=float(i+corner%2)/96.
			var v=float(corner/2)
			var p=Vector3.FORWARD.rotated(Vector3.UP,-TAU*u)*(RADIUS-.19+.25*v)
			p.y=g.world.height_at(root.position.x+p.x,root.position.z+p.z)-root.position.y+.09
			st.set_uv(Vector2(u,v));st.add_vertex(p)
	var paint=ShaderMaterial.new()
	paint.shader=preload("res://shaders/shrine_ring.gdshader")
	var mesh=MeshInstance3D.new()
	mesh.mesh=st.commit();mesh.material_override=paint
	mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mesh)
	return paint

func inside(p: Vector3,at: Vector3) -> bool:
	return absf(p.y-at.y)<2.8 and Vector2(p.x-at.x,p.z-at.z).length_squared()<=RADIUS*RADIUS

func occupied(g,at: Vector3) -> bool:
	if g.hp>0 and not g.update.downed and inside(g.player.position,at): return true
	if g.coop.active:
		# The pose packet carries its island in flower_realm.
		for m in g.coop.members.values():
			if m.get("disconnected",false) or int(m.get("flower_realm",-1))!=g.realm or m.get("mode","")!="playing" or float(m.get("hp",0))<=0: continue
			if m.has("position") and inside(CoopSession.vector(m.position),at): return true
	return false

func tick(g,delta: float):
	if g.mode!="playing" or sites.is_empty(): return
	var progress=g.events.get("shrines",[])
	if progress.size()!=sites.size(): return
	for i in range(sites.size()):
		var site=sites[i]
		var at: Vector3=site.node.position
		var amount=float(progress[i])
		if amount>=SECONDS:
			site.node.visible=false
			continue
		if (not g.coop.active or g.coop.hosting) and occupied(g,at):
			amount=minf(SECONDS,amount+delta)
			if SECONDS-amount<.00001: amount=SECONDS
			progress[i]=amount
			if amount>=SECONDS:
				site.node.visible=false
				g.sound.effect("level",at)
				var id=g.run_id+":shrine:"+str(g.realm)+":"+str(i)
				if g.coop.active:
					g.coop.broadcast({"type":"card_shrine","realm":g.realm,"reward_id":id})
				g.open_shared_offer([],"card",false,"shrine",id)
				return
		var percent=floori(amount*100./SECONDS)
		if percent!=site.percent:
			site.percent=percent
			site.paint.set_shader_parameter("charge",amount/SECONDS)
		var distance=g.player.position.distance_squared_to(at)
		if distance<45.*45.:
			site.gem.position.y=1.35+.12*sin(g.elapsed*2.7+i)
			site.gem.rotation.y=g.elapsed
			var title="✦  CARD"
			if distance<144.: title="HOLD THE CIRCLE  ·  3s" if percent==0 else "CARD  ·  %d%%" % percent
			if site.label.text!=title: site.label.text=title

func choices(g) -> Array:
	var pool=g.rules.card_pool(g.stat("luck"),g.stats,g.cards)
	pool.shuffle()
	return pool.slice(0,3)
