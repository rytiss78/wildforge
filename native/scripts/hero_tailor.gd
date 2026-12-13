extends RefCounted

# Fit the window to the actual volume of the heart. The two bevels intersect
# the glass and the side stays bridge both rims, leaving the liquid visible.
const GOLD=Color("f7bf62")
const IRON=Color("232336")
const RED=Color("ce3444")
const JADE=Color("39b99c")
const IVORY=Color("fff0c6")

static func hoop(m:CartoonMesh,p:Vector3,r:float,t:float,color:Color):
	var axes=Basis(Vector3.RIGHT,PI*.5)*Basis.from_scale(Vector3(2*r,t/.14,2*r))
	m.add("ring",Transform3D(axes,p),color)

static func jewel(m:CartoonMesh,p:Vector3,r:float,color:Color):
	m.ball(p,Vector3.ONE*r,color,CartoonMesh.BODY,0,Vector2(0,1),true)

static func pennant(m:CartoonMesh,p:Vector3,v:Vector3,color:Color):
	m.rod(p,p+v,.016,GOLD)
	var a=p+v
	m.panel(a,a+Vector3(.32,-.05,.08),a+Vector3(.2,-.12,.06),a-Vector3.UP*.15,color,CartoonMesh.BODY,Vector2(0,1),true)
	jewel(m,a,.06,IVORY)

static func dress(s:CartoonScene,b:CartoonMesh,asset:String):
	var core=s.body.get_node("GlassCore")
	var p:Vector3=core.position
	var r:float=core.mesh.radius
	var h:CartoonMesh
	for entry in s.meshes:
		if entry[0]==s.head: h=entry[1]
	var trim=GOLD
	if asset in ["hero_pipe_wrench","hero_astronaut","hero_toaster","hero_white-supra","hero_clutch"]: trim=Color("a7dbdf")
	if asset in ["hero_cactus","hero_florist","hero_peacock","hero_sushi"]: trim=JADE
	for side in [-1,1]:
		var edge=p+Vector3.BACK*r*.48*side
		hoop(b,edge,r*1.065,.047,IRON)
		hoop(b,edge+Vector3.BACK*side*.029,r*1.013,.028,trim)
		b.can(p+Vector3(side*.93,0,-.55)*r,p+Vector3(side*.93,0,.55)*r,.059,trim)
		for i in range(3):
			var angle=side*(1.57+(i-1)*.52)
			var mount=p+Vector3(sin(angle),cos(angle),.61)*r*.96
			b.box(mount,Vector3(.069,.085,.089),trim,CartoonMesh.BODY,Vector3(0,0,-angle))
			jewel(b,mount+Vector3.BACK*.05,.037,IVORY)
	match asset:
		"count_duck","hero_bee":
			var at=Vector3(-.092,.236,-.057) if asset=="count_duck" else Vector3(0,.202,0)
			h.can(at-Vector3.UP*.04,at+Vector3.UP*.05,.115,RED)
			h.ring(at,.14,.037,GOLD)
			for i in range(6):
				var u=Vector3(cos(i*TAU/6),0,sin(i*TAU/6))
				var end=at+u*.14+Vector3.UP*(.16 if i%2 else .11)
				h.spike(at+u*.084,end,.054,GOLD)
				jewel(h,end,.036,JADE)
			for side in [-1,1]:
				b.ball(p+Vector3(side*.095,r*.87,-.25),Vector3(.19,.132,.095),RED)
			jewel(b,p+Vector3(0,r*.87,-.31),.085,GOLD)
		"hero_pipe_wrench":
			h.can(Vector3(-.27,.23,0),Vector3(-.075,.23,0),.086,IRON)
			for x in [-.24,-.2,-.16,-.12]: h.can(Vector3(x,.23,0),Vector3(x+.021,.23,0),.094,GOLD)
			for i in range(4): h.box(Vector3(.17,.13+i*.054,0),Vector3(.143,.023,.228),RED)
		"hero_sweet_potato","hero_cactus","hero_florist","hero_marble_bust_01":
			var at=Vector3(0,1.48,0) if asset=="hero_sweet_potato" else Vector3(.1,1.59,0)
			for side in [-1,1]:
				for i in range(4):
					var leaf=Vector3(side*(.21-.026*i),.08+i*.055,.08-i*.06)
					if asset=="hero_marble_bust_01":
						h.spike(leaf,leaf+Vector3(side*.065,.115,.098),.054,GOLD)
					elif asset=="hero_florist":
						b.spike(Vector3(side*.16,.49,.05),Vector3(side*(.31+.035*i),.58+i*.06,.19-i*.095),.08,JADE)
					else:
						b.spike(at,at+leaf, .075,Color("97c951") if i%2 else JADE)
			if asset=="hero_cactus": b.ball(at+Vector3.UP*.095,Vector3(.19,.16,.19),RED)
		"hero_street_rat":
			for side in [-1,1]:
				for i in range(3): h.rod(Vector3(side*.065,-.055,-.29),Vector3(side*.366,.057-.072*i,-.37),.009,IVORY)
			h.ball(Vector3(0,.21,.019),Vector3(.346,.157,.29),JADE)
			jewel(h,Vector3(0,.29,.02),.055,GOLD)
		"hero_hamburger_buns":
			pennant(b,Vector3(0,1.28,0),Vector3(-.11,.41,0),RED)
			for i in range(9):
				var u=Vector3(cos(i*TAU/9),0,sin(i*TAU/9))
				b.ball(Vector3.UP*.888+u*.34,Vector3(.113,.14+.067*(i%3),.127),Color("ffb22e"))
		"hero_teapot":
			b.ring(Vector3(0,1.031,0),.258,.033,GOLD)
			b.rod(Vector3(-.16,1.04,.13),Vector3(-.406,.747,.185),.014,IVORY)
			b.box(Vector3(-.41,.7,.19),Vector3(.156,.173,.027),RED,CartoonMesh.BODY,Vector3(0,0,.23))
			jewel(b,Vector3(-.41,.7,.217),.062,GOLD)
		"hero_octopus":
			h.ring(Vector3(0,-.038,0),.307,.028,GOLD)
			h.ball(Vector3(0,.055,0),Vector3(.49,.164,.403),IVORY)
			h.ball(Vector3(0,.021,-.251),Vector3(.142,.12,.064),IVORY)
			for x in [-.028,.028]: h.ball(Vector3(x,.028,-.278),Vector3.ONE*.039,IRON)
		"hero_astronaut","hero_clutch","hero_mole":
			for side in [-1,1]:
				var base=p+Vector3(side*r,.0,.135)
				b.can(base-Vector3.UP*.19,base+Vector3.UP*.18,.069,IRON)
				for k in range(4): b.can(base+Vector3.UP*(k*.075-.13),base+Vector3.UP*(k*.075-.102),.076,trim)
				b.rod(base+Vector3.UP*.18,p+Vector3(side*.166,.298,.117),.037,RED)
			if asset=="hero_clutch": pennant(h,Vector3(.184,.088,.1),Vector3(.073,.4,.01),RED)
		"hero_book":
			for x in [-.27,.27]:
				for y in [.438,1.15]: b.box(Vector3(x,y,.328),Vector3(.135,.119,.046),GOLD)
			b.box(Vector3(.164,.329,.33),Vector3(.086,.308,.038),RED)
			b.spike(Vector3(.164,.186,.33),Vector3(.164,.086,.33),.059,GOLD)
		"hero_snail":
			pennant(b,Vector3(-.13,.97,.18),Vector3(-.07,.54,.06),JADE)
			for side in [-1,1]:
				for i in range(5): b.box(Vector3(side*.225,.951,.18+i*.052),Vector3(.088,.063,.052),IVORY if i%2 else RED)
		"hero_sushi":
			for x in [-.16,.16]: b.rod(Vector3(x*.1,1.15,0),Vector3(x,1.54,.085),.022,GOLD)
			for i in range(3): b.ball(Vector3(.14+.066*i,1.189,.068),Vector3.ONE*(.16-.024*i),Color("98ce45"))
		"hero_mushroom","hero_clock":
			for i in range(12):
				var u=Vector3(cos(i*PI/6),0,sin(i*PI/6))
				if asset=="hero_mushroom": b.spike(Vector3(0,.871,0),Vector3.UP*.992+u*.436,.045,IVORY)
				else: b.box(p+Vector3(u.x,u.z,.56)*.32,Vector3(.08 if i%3==0 else .045,.024,.041),IVORY,CartoonMesh.BODY,Vector3(0,0,i*PI/6))
		"hero_icecream":
			for i in range(15):
				var u=Vector3(cos(i*2.4),0,sin(i*2.4))
				b.box(Vector3.UP*(1.59+.049*(i%4))+u*(.226-.014*(i%4)),Vector3(.033,.081,.036),[RED,GOLD,IVORY][i%3],CartoonMesh.BODY,Vector3(.27,i*2.4,i))
		"hero_bathtub":
			b.rod(Vector3(-.29,.94,.13),Vector3(-.29,1.54,.13),.031,GOLD)
			b.rod(Vector3(-.29,1.54,.13),Vector3(-.1,1.54,.13),.031,GOLD)
			b.spike(Vector3(-.1,1.455,.13),Vector3(-.1,1.56,.13),.115,IVORY)
			for i in range(4): jewel(b,Vector3(-.17+i*.041,1.29+.078*(i%2),.135),.043,trim)
		"hero_peacock":
			for entry in s.meshes:
				if entry[2]!="TailPaint": continue
				for i in range(7):
					var a=(i-3)*PI*.14
					var tip=Vector3(sin(a)*.7,cos(a)*.75,.29)
					entry[1].ball(tip,Vector3(.155,.19,.04),GOLD)
					entry[1].ball(tip+Vector3.BACK*.022,Vector3(.104,.145,.041),IRON)
					jewel(entry[1],tip+Vector3.BACK*.047,.066,JADE)
		"hero_toaster":
			for x in [-.15,.15]:
				b.ball(Vector3(x,1.39,0),Vector3(.284,.122,.103),Color("9e4724"))
				for z in [-.046,.046]: b.box(Vector3(x,1.29,z),Vector3(.123,.092,.02),GOLD,CartoonMesh.BODY,Vector3(0,0,.28))
		"hero_ninja":
			for i in range(2):
				var a=Vector3(-.12,.03,.127)
				var end=a+Vector3(-.53+i*.12,.16-.19*i,.23)
				h.panel(a,end,end-Vector3.UP*.083,a-Vector3.UP*.1,RED,CartoonMesh.BODY,Vector2(0,1),true)
			h.ball(Vector3(-.16,.019,.138),Vector3.ONE*.131,RED)
		"hero_smoker","hero_alcoholic":
			var at=Vector3(0,.45,0) if asset=="hero_smoker" else Vector3(0,1.244,0)
			var neck=h if asset=="hero_smoker" else b
			for i in range(3): neck.ring(at-Vector3.UP*i*.064,.153,.024,GOLD if i!=1 else RED)
		"hero_white-supra":
			for side in [-1,1]:
				b.box(Vector3(side*.395,.649,.68),Vector3(.055,.175,.237),IRON)
				b.box(Vector3(side*.23,.475,.628),Vector3(.252,.084,.093),IRON)
				for x in [.167,.256]: jewel(b,Vector3(side*x,.48,.684),.084,RED)
				b.can(Vector3(side*.22,.34,.525),Vector3(side*.22,.34,.753),.061,trim)
