extends Node3D

# Shared castings, independent opening pivots. Keys follow journey order.
const HINGE=Vector3(0,.88,.52)
const BODY=["873025","384bae","315459","4887ab","70371e","2a3663","946037","442565"]
const STONE=["ff703b","507bff","a0f4e3","6ce6ff","ffce21","ff8099","ffe587","d982ff"]
static var castings={}

static func create(elite:bool=false,realm:int=0) -> Node3D:
	var island=posmod(realm,BODY.size())
	var key=island*2+int(elite)
	if not castings.has(key): castings[key]=forge(island,elite)
	var chest=Node3D.new()
	for i in range(2):
		var part=MeshInstance3D.new()
		part.mesh=castings[key][i]
		chest.add_child(part)
		if i==1:
			part.position=HINGE
			chest.set_meta("lid",part)
	var light=OmniLight3D.new()
	light.light_color=Color("ffc861")
	light.light_energy=.62
	light.omni_range=5.5
	light.position=Vector3(0,1.96,-.73)
	light.shadow_enabled=false
	chest.add_child(light)
	return chest

static func forge(island:int,elite:bool) -> Array:
	var base=CartoonMesh.new()
	var lid=CartoonMesh.new()
	var wood=Color(BODY[island])
	var stone=Color(STONE[island])
	var metal=Color("ffdb82") if elite else Color("da8a40")
	var dark=Color("211d2a")
	var light=Color("61ffd6") if elite else Color("ffac36")
	base.box(Vector3(0,.21,0),Vector3(1.7,.22,1.06),dark)
	for side in [-1,1]:
		# Recessed boards, raised edges and a continuous band of light.
		for i in range(4):
			base.box(Vector3(.414*(i-1.5),.544,.487*side),Vector3(.407,.655,.105),wood.lightened(i%2*.056))
		base.box(Vector3(.794*side,.544,0),Vector3(.122,.656,1.04),wood.darkened(.2))
		for y in [.233,.791]:
			base.box(Vector3(0,y,.548*side),Vector3(1.72,.048,.045),metal)
			base.box(Vector3(.859*side,y,0),Vector3(.044,.048,1.11),metal)
		for x in [-.657,.657]:
			base.box(Vector3(x,.46,.546*side),Vector3(.187,.81,.083),dark)
			base.box(Vector3(x,.46,.594*side),Vector3(.113,.8,.034),metal)
			base.box(Vector3(x,.114,.45*side),Vector3(.28,.204,.33),metal)
			for y in [.239,.476,.756]: base.ball(Vector3(x,y,.623*side),Vector3.ONE*.064,Color("ffe598"))
			var a=Vector3(x*.8,.7,side*.553)
			var v=Vector3(-x*.431,-.338,0)
			base.rod(a,a+v,.026,metal)
			if elite: base.rod(a-Vector3.UP*.15,a+v-Vector3.UP*.15,.021,metal)
		base.add("box",Transform3D(Basis.from_scale(Vector3(1.69,.041,.045)),Vector3(0,.856,side*.542)),light,0,0,Vector2(0,1),true)
		base.add("box",Transform3D(Basis.from_scale(Vector3(.044,.041,1.08)),Vector3(side*.854,.856,0)),light,0,0,Vector2(0,1),true)
		# Hinged lock plate on the front, fixed maker's mark on the back.
		var mount=lid if side<0 else base
		var seal=Vector3(0,.747 if side<0 else .512,.612*side)-(HINGE if side<0 else Vector3.ZERO)
		mount.plank(seal,Vector3(.433,.433,.088),dark,Vector3(0,0,PI/4))
		mount.plank(seal+Vector3.BACK*side*.051,Vector3(.364,.364,.04),metal,Vector3(0,0,PI/4))
		mount.ball(seal+Vector3.BACK*side*.083,Vector3(.277,.277,.106),light,0,0,Vector2(0,1),true)
		mount.can(seal+Vector3.BACK*side*.124,seal+Vector3.BACK*side*.148,.047,dark)
		mount.spike(seal+Vector3(0,-.099,side*.139),seal+Vector3(0,.033,side*.139),.046,dark)
		base.can(Vector3(.46*side,.88,.53),Vector3(.789*side,.88,.53),.08,metal)
	# Curved staves and raised straps, all authored relative to the hinge.
	lid.box(Vector3(0,.057,-.52),Vector3(1.765,.114,1.128),dark)
	for i in range(11):
		var angle=(i-5)*PI/11
		var normal=Vector3(0,cos(angle),sin(angle))
		var at=Vector3(0,.064,-.52)+normal*.525
		var turn=Vector3(angle,0,0)
		lid.plank(at,Vector3(1.69,.075,.153),wood.lightened(.045*(i%3)),turn)
		for x in [-.657,.657]:
			lid.plank(at+Vector3.RIGHT*x+normal*.048,Vector3(.178,.059,.17),dark,turn)
			lid.plank(at+Vector3.RIGHT*x+normal*.078,Vector3(.111,.044,.177),metal,turn)
			if i%2: lid.ball(at+Vector3.RIGHT*x+normal*.105,Vector3.ONE*.061,Color("ffe499"))
	for side in [-1,1]:
		var end=Vector3(.84*side,.06,-.52)
		for i in range(12):
			var a=i*PI/12
			var u=Vector3(0,sin(a),cos(a))
			var v=Vector3(0,sin(a+PI/12),cos(a+PI/12))
			lid.panel(end+u*.026,end+u*.55,end+v*.55,end+v*.026,wood.darkened(.18*(i%2)),0,Vector2(0,1),true)
		lid.can(end,end+Vector3.RIGHT*.045*side,.17,metal)
		lid.ball(end+Vector3.RIGHT*.056*side,Vector3.ONE*.186,stone,0,0,Vector2(0,1),true)
		# Hanging handles protect the inset end panels.
		var hub=Vector3(side*.908,.594,0)
		var axes=Basis(Vector3.BACK,PI/2)*Basis.from_scale(Vector3(.362,.49,.442))
		base.add("ring",Transform3D(axes,hub-Vector3.UP*.096),metal)
		base.can(hub-Vector3.RIGHT*side*.084,hub+Vector3.RIGHT*side*.049,.072,dark)
	# Inlaid compass rose on the inner face of the open lid.
	var center=Vector3(0,-.013,-.52)
	lid.box(center,Vector3(1.545,.034,.89),wood.darkened(.42))
	lid.ring(center-Vector3.UP*.021,.286,.034,metal)
	for i in range(8):
		var ray=Vector3(cos(i*PI/4),0,sin(i*PI/4))
		lid.spike(center-Vector3.UP*.027,center-Vector3.UP*.027+ray*(.368 if i%2==0 else .2),.044,metal)
	for x in [-.636,.636]: lid.box(center+Vector3(x,-.025,0),Vector3(.048,.026,.925),metal)
	# Treasure stays in the tray when the lid swings back.
	base.box(Vector3(0,.626,0),Vector3(1.5,.38,.9),dark)
	for i in range(24):
		var at=Vector3((i%6-2.5)*.229,.813,(i/6-1.5)*.214)
		base.can(at,at+Vector3.UP*(.023+.015*(i*7%5)),.109,metal)
		if i%5==1: base.ball(at+Vector3.UP*.05,Vector3(.172,.126,.159),stone,0,0,Vector2(0,1),true)
	crest(lid,island,elite,metal,stone)
	var enamel=ShaderMaterial.new()
	enamel.shader=preload("res://shaders/field_enamel.gdshader")
	enamel.set_shader_parameter("grain",preload("res://assets/illustrated/clover-earth.png"))
	var result=[]
	for m in [base,lid]:
		var mesh=m.commit()
		mesh.surface_set_material(0,enamel)
		result.append(mesh)
	return result

static func crest(m:CartoonMesh,island:int,elite:bool,metal:Color,stone:Color):
	var p=Vector3(0,.591,-.52)
	m.ring(p,.289,.083,metal)
	m.ball(p,Vector3(.449,.218,.449),stone)
	for side in [-1,1]:
		var root=p+Vector3.RIGHT*side*.184
		if elite:
			m.spike(root,root+Vector3(side*.342,.328,0),.122,metal)
			m.spike(root,root+Vector3(side*.157,.335,0),.074,Color("61ffd6"))
		match island:
			0,6: # Clover leaves or sheaves of grain.
				for i in range(3):
					var tip=root+Vector3(side*(.15+.04*i),.063,.132*(i-1))
					if island==0: m.ball(tip,Vector3(.185,.116,.18),metal)
					else: m.spike(root,tip+Vector3.RIGHT*.112*side,.057,metal)
			1,3,5: # Needle spires, ice pyramids or black volcanic teeth.
				for i in range(3):
					var at=root+Vector3(.194*side,0,.146*(i-1))
					var tip=at+Vector3(side*(.084 if island==5 else 0.),(.291 if i==1 else .166),0)
					var width=.047 if island==1 else .14 if island==3 else .092
					m.spike(at,tip,width,Color("21203c") if island==5 else Color("d3faff"))
			2: m.ball(root+Vector3(side*.186,.043,0),Vector3.ONE*.246,Color("bbdcd8"))
			4:
				for i in range(3): m.plank(root+Vector3(side*(.113+i*.096),.045,0),Vector3(.062,.066,.288),metal,Vector3(0,.45,0))
			7:
				m.ring(p,.454,.042,metal,Vector3(.4*side,0,0))
				m.ball(root+Vector3(side*.182,.117,0),Vector3.ONE*.088,stone,0,0,Vector2(0,1),true)
