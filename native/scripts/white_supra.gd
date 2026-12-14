extends Node3D

# A80 proportions in metres. The rig scales its standard 1.65 unit hero
# space again according to the selected hero's gameplay height.
const FINISH={
	"pearl":["f3f5f6",.78,.09,.16], "glass":["101a24",.91,.24,0.],
	"rubber":["171719",.12,0.,0.], "trim":["090b10",.33,.12,0.],
	"alloy":["bdc4ca",.74,.81,.07], "iron":["48494b",.45,.54,0.],
	"red":["ab0610",.64,.08,.56], "brake":["ff2314",.55,.02,1.35],
	"light":["cdddeb",.79,.15,1.1], "amber":["e08113",.63,.02,.56]
}
const AXLES=[-1.28,1.27]
static var shell:ArrayMesh
static var rim:ArrayMesh
var wheels=[]
var parts={}

func _init():
	name="SupraA80"
	scale=Vector3.ONE*.92
	if shell==null:
		coachwork()
		cabin()
		lighting()
		shell=bake()
		wheel()
		rim=bake()
	var body=MeshInstance3D.new()
	body.name="Body"
	body.mesh=shell
	add_child(body)
	for z in AXLES:
		for side in [-1,1]:
			var tire=MeshInstance3D.new()
			tire.name="Wheel"+str(wheels.size())
			tire.mesh=rim
			tire.position=Vector3(side*.781,.327,z)
			if side<0: tire.rotation.y=PI
			add_child(tire)
			wheels.append(tire)

func roll(distance:float):
	for tire in wheels:
		tire.rotate_x(-distance/.327)

# Batch all fixed parts by finish, shared by menu, player and co-op rigs.
func bake() -> ArrayMesh:
	var mesh=ArrayMesh.new()
	for key in parts:
		var f=FINISH[key]
		var paint=ShaderMaterial.new()
		paint.shader=preload("res://shaders/automotive.gdshader")
		paint.set_shader_parameter("pigment",Color(f[0]))
		paint.set_shader_parameter("gloss",f[1])
		paint.set_shader_parameter("metal",f[2])
		paint.set_shader_parameter("lamp",f[3])
		paint.set_shader_parameter("sky",preload("res://assets/illustrated/clover-storm.png"))
		paint.set_shader_parameter("glazing",key=="glass")
		var st=parts[key]
		st.generate_normals()
		st.set_material(paint)
		st.commit(mesh)
	parts.clear()
	return mesh

func grid(key:String,cols:int,rows:int,point:Callable):
	if not parts.has(key):
		var surface=SurfaceTool.new()
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		parts[key]=surface
	var st=parts[key]
	var previous=[]
	for j in range(rows+1):
		var line=[]
		for i in range(cols+1):
			line.append(point.call(float(i)/cols,float(j)/rows))
			if i>0 and j>0:
				for v in [previous[i-1],previous[i],line[i],previous[i-1],line[i],line[i-1]]:
					st.add_vertex(v)
		previous=line

func curve(t:float,k:float) -> float:
	return signf(t)*pow(absf(t),k)

# Rounded lenses, panels and metalwork. Sizes are half-extents.
func oval(key:String,p:Vector3,r:Vector3,k:float=1.,rot:Vector3=Vector3.ZERO):
	var basis3=Basis.from_euler(rot)
	grid(key,8 if r.length()<.05 else 32,6 if r.length()<.05 else 14,func(u,v):
		var a=u*TAU
		var b=(v-.5)*PI
		var c=curve(cos(b),k)
		return p+basis3*(r*Vector3(c*curve(cos(a),k),curve(sin(b),k),c*curve(sin(a),k))))

func tube(key:String,a:Vector3,b:Vector3,r:float):
	var axis=(b-a).normalized()
	var x=axis.cross(Vector3.UP if absf(axis.y)<.9 else Vector3.RIGHT).normalized()*r
	var y=x.cross(axis)
	grid(key,10,1,func(u,v):return a.lerp(b,v)+x*cos(u*TAU)+y*sin(u*TAU))

func width(z:float) -> float:
	return .85+.063*exp(-pow(absf(z-1.3)*1.6,2))+.049*exp(-pow(absf(z+1.3)*1.9,2))-.127*smoothstep(1.81,2.27,absf(z))

func shoulder(z:float) -> float:
	return .768+.075*sin(z*.95)+.081*exp(-pow(absf(z+1.28)*1.9,2))-.176*smoothstep(1.5,2.28,-z)-.055*smoothstep(1.82,2.19,z)

func sill(z:float) -> float:
	var d=minf(absf(z-AXLES[0]),absf(z-AXLES[1]))
	return .144+(.185+sqrt(maxf(0.,.383*.383-d*d)))*(1.-smoothstep(.375,.408,d))

func coachwork():
	for s in [-1,1]:
		grid("pearl",240,12,func(u,v):
			var z=lerpf(-2.2,2.19,u)
			var y=lerpf(sill(z),shoulder(z),v)
			var x=width(z)-.055*pow(1.-v,3)-.065*pow(v,8)
			var corner=smoothstep(1.81,2.2,absf(z))
			return Vector3(s*x,y,z-signf(z)*corner*(.076+.037*(1.-v))))
		grid("pearl",100,24,func(u,t):
			var v=t if s==1 else 1.-t
			var z=lerpf(-2.2,2.19,u)
			return Vector3(s*(width(z)-.065)*v,shoulder(z)+.048*(1.-v*v)+.02*exp(-pow(absf(v-.77)*9.,2)),z))
		grid("iron",42,1,func(u,t):
			var z=lerpf(-2.11,-.911,u)
			var v=.695+.012*t
			return Vector3(s*(width(z)-.065)*v,shoulder(z)+.051*(1.-v*v)+.02*exp(-pow(absf(v-.77)*9.,2)),z))
		for z in AXLES:
			grid("trim",48,2,func(u,v):
				var a=u*PI
				return Vector3(s*(.55+v*.338),.325+.37*sin(a),z+.37*cos(a)))
			grid("pearl",52,5,func(u,v):
				var a=u*PI
				var r=.375+v*.035
				var at=z+r*cos(a)
				return Vector3(s*(width(at)+.009*sin(v*PI)),.326+r*sin(a),at))
			oval("red",Vector3(.874*s,.325,z+.152),Vector3(.021,.116,.048),.59)
		oval("pearl",Vector3(.854*s,.172,0),Vector3(.052,.055,.92),.34)
		oval("trim",Vector3(.858*s,.134,0),Vector3(.053,.016,.92),.38)
		oval("trim",Vector3(.864*s,.71,.46),Vector3(.014,.028,.105),.58)
		oval("pearl",Vector3(.876*s,.719,.46),Vector3(.018,.014,.089),.48)
		oval("trim",Vector3(s*.864,.32,.753),Vector3(.024,.135,.077),.59,Vector3(.36,0,0))
		oval("pearl",Vector3(s*.893,.32,.817),Vector3(.019,.15,.038),.69,Vector3(.36,0,0))
		for z in [-.782,.65]:
			grid("iron",1,18,func(u,v):
				var t=z+.009*u+.064*sin(v*PI)
				return Vector3(s*(width(t)-.055*pow(1.-v,3)-.065*pow(v,8)+.002),lerpf(sill(t),shoulder(t),v),t))
		tube("trim",Vector3(s*.774,.788,-.64),Vector3(s*.958,.863,-.6),.037)
		oval("pearl",Vector3(s*.99,.883,-.61),Vector3(.134,.066,.094),.78)
		oval("glass",Vector3(s*.99,.881,-.54),Vector3(.114,.049,.032),.74)
	oval("trim",Vector3(0,.204,0),Vector3(.697,.078,2.1),.3)
	oval("pearl",Vector3(0,.356,-2.039),Vector3(.84,.229,.225),.63)
	oval("trim",Vector3(0,.146,-2.076),Vector3(.837,.026,.228),.48)
	oval("trim",Vector3(0,.316,-2.256),Vector3(.457,.114,.036),.4)
	for i in range(6):
		tube("iron",Vector3(-.408,.24+i*.029,-2.291),Vector3(.408,.24+i*.029,-2.291),.005)
	oval("pearl",Vector3(0,.475,2.014),Vector3(.838,.341,.228),.55)
	oval("trim",Vector3(0,.19,2.053),Vector3(.779,.078,.147),.55)
	oval("trim",Vector3(0,.456,2.234),Vector3(.275,.108,.023),.32)
	oval("iron",Vector3(0,.455,2.259),Vector3(.202,.068,.008),.25)
	for s in [-1,1]:
		oval("alloy",Vector3(.171*s,.48,2.267),Vector3(.008,.008,.004))
		oval("red",Vector3(.627*s,.353,2.207),Vector3(.075,.014,.006),.53,Vector3(0,s*.14,0))
	oval("alloy",Vector3(-.566,.185,2.2),Vector3(.092,.092,.147),.75)
	oval("trim",Vector3(-.566,.185,2.325),Vector3(.076,.076,.028),.88)

func roof_height(z:float) -> float:
	return 1.-pow(maxf(0.,(-z-.09)/.85),1.21)-pow(maxf(0.,(z-.45)/1.23),1.22)

func screen(z:float,v:float) -> Vector3:
	var roof=roof_height(z)
	return Vector3((.785-.164*roof)*v,.789+.485*roof-.071*v*v,z)

func cabin():
	# Front screen, curved roof, and sloping rear hatch share their edge rails.
	for section in [["glass",-.94,-.155],["pearl",-.155,.596],["glass",.596,1.68]]:
		grid(section[0],26,28,func(u,v):return screen(lerpf(section[1],section[2],u),v*2.-1.))
	for edge in [-.875,-.157,.597,1.53]:
		grid("trim",2,30,func(u,v):return screen(edge+.018*u,v*1.94-.97)+Vector3.UP*.004)
	for i in range(10):
		grid("iron",1,22,func(u,v):return screen(.697+i*.079+.003*u,v*1.8-.9)+Vector3.UP*.003)
	for side in [-1,1]:
		var start=screen(-.83,side*.457)
		var pivot=screen(-.881,side*.457+.25)
		tube("trim",pivot,start+Vector3.UP*.022,.011)
		for i in range(10):
			var v=side*.457-.331+i*.066
			tube("trim",screen(-.83,v)+Vector3.UP*.012,screen(-.83,v+.066)+Vector3.UP*.012,.008)
	for s in [-1,1]:
		grid("glass",56,10,func(u,v):
			var z=lerpf(-.93,1.65,u)
			var roof=roof_height(z)
			return Vector3(s*(.808-v*(.023+.164*roof)+.019*sin(PI*v)),lerpf(.742+.046*z,.718+.485*roof,v),z))
		tube("trim",Vector3(s*.803,.749,-.823),Vector3(s*.809,.821,1.17),.014)
		var last=Vector3.ZERO
		for i in range(43):
			var z=lerpf(-.94,1.68,i/42.)
			var p=screen(z,s)
			if i>0:
				tube("trim",last,p,.048 if z<.66 else .08)
				tube("pearl",last+Vector3.UP*.014,p+Vector3.UP*.014,.041 if z<.66 else .074)
			last=p
		tube("trim",Vector3(s*.806,.793,.615),Vector3(s*.636,1.185,.49),.029)
		oval("pearl",Vector3(s*.721,.961,.956),Vector3(.087,.125,.367),.85,Vector3(.60,-s*.235,0))
		# High factory hoop wing.
		grid("pearl",14,24,func(u,v):
			var a=u*TAU
			return Vector3(s*(.692-.049*v*v+.043*cos(a)),.829+.327*v,1.876+.187*v+(.182-.091*v)*sin(a)))
	oval("pearl",Vector3(0,1.15,2.063),Vector3(.742,.046,.128),.49)
	oval("brake",Vector3(0,1.14,2.19),Vector3(.226,.009,.006),.44)

func lighting():
	oval("trim",Vector3(0,.681,2.201),Vector3(.714,.121,.062),.54)
	for s in [-1,1]:
		for x in [.388,.592]:
			var p=Vector3(s*x,.688,2.262)
			oval("red",p,Vector3(.095,.092,.026))
			oval("brake",p+Vector3.BACK*.021,Vector3(.069,.067,.013))
			oval("red",p+Vector3.BACK*.032,Vector3(.045,.044,.008))
		oval("light",Vector3(s*.245,.663,2.265),Vector3(.043,.029,.009),.5)
		oval("trim",Vector3(s*.646,.321,-2.209),Vector3(.115,.086,.051),.6)
		oval("amber",Vector3(s*.676,.433,-2.209),Vector3(.091,.018,.032),.54)
		var rot=Vector3(.39,-s*.42,s*.14)
		oval("trim",Vector3(s*.552,.579,-2.127),Vector3(.266,.09,.121),.62,rot)
		for i in range(3):
			var p=Vector3(s*(.418+i*.131),.567+i*.025,[-2.295,-2.25,-2.182][i])
			oval("alloy",p,Vector3(.055,.055,.013),1.,rot)
			oval("glass",p+Vector3.FORWARD*.008,Vector3(.047,.047,.012),1.,rot)
			oval("light",p+Vector3.FORWARD*.015,Vector3(.028,.028,.011),1.,rot)
	oval("alloy",Vector3(0,.507,-2.26),Vector3(.051,.031,.009))

func wheel():
	# Revolved tire profile, machined lip, drilled rotor and five split spokes.
	var profile=[[.21,.092],[.244,.125],[.30,.126],[.327,.098],[.327,-.098],[.30,-.126],[.20,-.111]]
	for i in range(profile.size()-1):
		grid("rubber",48,1,func(u,v):
			var r=lerpf(profile[i][0],profile[i+1][0],v)
			return Vector3(lerpf(profile[i][1],profile[i+1][1],v),r*cos(u*TAU),r*sin(u*TAU)))
	for r in [.229,.245,.288,.31]:
		grid("alloy" if r<.25 else "rubber",48,8,func(u,v):
			var size=r+.008*cos(v*TAU)
			return Vector3(.126+.008*sin(v*TAU),size*cos(u*TAU),size*sin(u*TAU)))
	oval("iron",Vector3(.071,0,0),Vector3(.014,.222,.222),.96)
	oval("alloy",Vector3(.123,0,0),Vector3(.028,.063,.063))
	for i in range(5):
		var a=i*TAU/5
		var direction=Vector3(0,cos(a),sin(a))
		for side in [-1,1]:
			var b=a+side*.209
			tube("alloy",Vector3(.14,0,0)+direction*.042,Vector3(.12,.231*cos(b),.231*sin(b)),.015)
		oval("trim",Vector3(.149,0,0)+direction*.04,Vector3.ONE*.009)
		for j in range(4):
			var b=a+j*TAU/20
			oval("trim",Vector3(.081,.182*cos(b),.182*sin(b)),Vector3.ONE*.006)
