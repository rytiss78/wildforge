extends RefCounted

# Body plans share the same ten combat slots. Finish the rigid parts and
# animated plates into the same cached mesh. The clear heart is the only
# separate surface, seated between the shoulder girdle and lower shell.
const U=Vector3.UP
const F=Vector3.FORWARD
const X=Vector3.RIGHT
const B=CartoonMesh.BODY
const LEG=CartoonMesh.LEG
const WING=CartoonMesh.WING
const SIDES=[-1.,1.]
# Shell, shadow, trim, luminous tissue, secondary plate.
const PAINT=[
	["7e8542","332230","d99842","ffd873","eed5a6"],
	["eee9fc","211f49","eda944","91ffff","4150c7"],
	["41656c","111e30","bfced4","a7ffef","69887c"],
	["558ac9","182441","caf8ff","58f6ff","ae87db"],
	["342c57","12152b","ff9774","61f7ff","4870aa"],
	["b75037","271e31","f7bd61","fff69a","f5e1b4"],
	["bf5221","262334","f3b12b","fff780","76808a"],
	["8673c8","1d1336","e5cfea","ff9cff","452781"]]

var region:int
var shell:Color
var ink:Color
var trim:Color
var glow:Color
var accent:Color

func _init(biome:int):
	region=biome
	var palette=PAINT[biome]
	shell=Color(palette[0]);ink=Color(palette[1]);trim=Color(palette[2])
	glow=Color(palette[3]);accent=Color(palette[4])

# Folded, tapered scales with a raised keel and contrasting edge.
func blade(m:CartoonMesh,a:Vector3,b:Vector3,width:Vector3,color:Color,part=B,pivot=Vector2(0,1)):
	var ridge=(b-a).cross(width).normalized()*width.length()*.38
	if ridge.z>0: ridge=-ridge
	var mid=a.lerp(b,.39)
	for side in SIDES:
		var w=width*side
		var shade=color if side>0 else color.darkened(.24)
		m.panel(a,mid+ridge,mid+w,a+w*.38,shade,part,pivot,true)
		m.panel(mid+ridge,b,b+w*.035,mid+w,shade.lightened(.085),part,pivot,true)
		m.panel(mid+w*.84,mid+w,b+w*.035,b,trim,part,pivot,true)

func bezel(m:CartoonMesh,p:Vector3,r:float,color:Color,angle=0.):
	var rot=Basis(Vector3.BACK,angle)*Basis(Vector3.RIGHT,PI*.5)
	m.add("ring",Transform3D(rot*Basis.from_scale(Vector3(r*2.42,r*.76,r*2.42)),p),color)

func lamp(m:CartoonMesh,p:Vector3,d:Vector3):
	m.ball(p,d,glow,B,0.,Vector2(0,1),true)

# Side ribs attach to the open edges of the glass, leaving both faces clear.
func ribs(m:CartoonMesh,p:Vector3,r:float,n:int):
	for side in SIDES:
		for i in range(n):
			var t=(i+1.)/(n+1.)-.5
			var edge=p+Vector3(side*sqrt(1.-t*t*2.25),t*1.5,0)*r
			var flank=edge+X*side*r*.18
			m.rod(edge,flank,r*.135,ink)
			blade(m,flank,flank+Vector3(side*.24,-.35,.96)*r,U*r*.26,shell if i%2 else accent)
			m.ball(flank+F*r*.09,Vector3.ONE*r*.21,trim)

# The island motif grows from a real socket. Wardens repeat it at larger scale.
func plume(m:CartoonMesh,p:Vector3,side:float,h:float,count:int):
	var outward=X*side
	for i in range(count):
		var t=float(i)/maxi(1,count-1)
		var a=p+outward*h*.19*t
		var v=(outward*(.24+.65*t)+U*(1.-t*.71)-F*(.12+t*.28))*h
		var b=a+v
		var w=Vector3(side*v.y,-absf(v.x),0).normalized()*h
		match region:
			0,2:
				# Bifurcating wood and silver needles.
				var elbow=a.lerp(b,.58)+outward*h*.13
				m.rod(a,elbow,h*.058,ink)
				m.spike(elbow,b,h*.074,trim)
				var bud=elbow-outward*h*.14+U*h*.18
				m.spike(elbow,bud,h*.055,shell)
				if region==2:
					blade(m,bud,bud+U*h*.2,w*.078,trim)
				else: m.ball(bud,Vector3.ONE*h*.12,glow)
			1:
				blade(m,a,b,w*.127,shell)
				m.rod(a+F*.04,b.lerp(a,.28)+F*.04,h*.024,accent)
				m.spike(b-v*.24,b+v*.12,h*.049,trim)
			3:
				blade(m,a,b,w*.19,accent if i%2 else shell)
				m.spike(a,b+v*.05,h*.081,glow)
			4:
				blade(m,a,b-F*h*.48,w*.15,ink)
				blade(m,a+F*h*.048,a+v*.75,w*.066,glow)
			5:
				m.rod(a,b,h*.016,trim)
				for k in range(4):
					var root=b-v*(.12*k)
					m.spike(root,root+v*.25+w*(.07 if k%2 else -.07),h*.052,accent if k%2 else trim)
			6:
				m.can(a,b,h*.088,ink)
				m.can(a+v*.27,a+v*.68,h*.1,shell)
				m.can(b-v*.12,b,h*.11,trim)
				m.can(b,b+v*.035,h*.074,ink)
			7:
				blade(m,a,b,w*.104,accent)
				lamp(m,b,Vector3.ONE*h*.13)
				if i>0: m.rod(b,p+outward*h*.19*(t-1./(count-1))+v+Vector3(-side*.65,.71,.28)*h/(count-1),h*.012,trim)

func walk(m:CartoonMesh,p:Vector3,r:float,index:int):
	var pairs=1 if index>=6 else 3 if index in [2,4] or region==4 else 2
	if region==4 and index in [7,8,9]: pairs=3
	if region==5 and index!=4: pairs=1
	var thick=r*(.37 if index in [2,5,8] else .15 if index in [4,6] else .225)
	for side in SIDES:
		for j in range(pairs):
			var z=(j-(pairs-1)*.5)*r*.99
			var phase=fposmod(j*.5+(.5 if side>0 else 0.),1.)
			var hip=p+Vector3(side*r*.81,0,z*.64)
			var spread=1.94 if pairs==3 else 1.44 if pairs==2 else .96
			if region==2: spread*=1.24
			if region==6: spread*=.87
			var knee=Vector3(side*r*spread,p.y*(1.17 if pairs==3 else .57),z)
			var foot=Vector3(side*r*(spread+(.32 if pairs>1 else -.14)),thick*.68,z*1.42+.04)
			var pivot=Vector2(hip.y,.48 if pairs>1 else .74)
			m.rod(hip,knee,thick,ink,LEG,phase,pivot)
			m.spike(knee,foot,thick*1.29,shell,LEG,phase,pivot)
			m.rod(knee,foot,thick*.51,ink,LEG,phase,pivot)
			m.ball(knee,Vector3.ONE*thick*2.36,trim,LEG,phase,pivot)
			if region==6:
				m.add("box",Transform3D(Basis.from_scale(Vector3(2.4,1.48,3.8)*thick),foot),shell,LEG,phase,pivot)
			elif region==3:
				m.spike(foot,foot+F*r*.91,thick,trim,LEG,phase,pivot)
			m.spike(foot,foot+Vector3(side*.035,-foot.y,.0)+F*thick*2.3,thick,accent,LEG,phase,pivot)

func fly(m:CartoonMesh,p:Vector3,r:float,index:int):
	var span=r*(3.25 if index==1 else 2.45)
	var pivot=Vector2(r*.74,.56)
	for side in SIDES:
		var base=p+Vector3(side*.85,.36,0)*r
		var count=4 if index==4 else 7
		for i in range(count):
			var t=float(i)/count
			var tip=base+Vector3(side*(1.-t*.58),.24+.24*sin(t*PI)-t*.53,-.18+t*.94)*span
			if region==6:
				tip=base+Vector3(side*(.76-.57*t),.59-.89*t,t*.48)*span
			var edge=Vector3(side*.45,.45,-1.).normalized()*span/count
			blade(m,base-F*t*r,tip,edge,accent if i%3==2 else shell,WING,pivot)
			m.spike(base,tip,r*.058,trim,WING,0.,pivot)
		for j in range(2):
			var a=p+Vector3(side*.51,-.66,j*.41)*r
			m.spike(a,a+Vector3(side*.22,-.91,1.+j*.68)*r,r*.14,accent,CartoonMesh.TAIL,0.,Vector2(p.y,.62))

func face(m:CartoonMesh,p:Vector3,r:float,index:int):
	# A visor cut into the wedge above the thorax. Its edge overlaps the glass.
	var wide=index in [2,5,8]
	var w=r*(1.34 if wide else .67 if index in [6,9] else .93)
	var brow=p+U*r*.99+F*r*.36
	var eye=brow+F*r*.43
	m.ball(brow,Vector3(w*1.94,r*.84,r*1.09),ink)
	# Each family has a different skull, eye arrangement and profile.
	match region:
		1:
			var peak=brow+U*r*(1.34 if index%2 else .85)
			for side in SIDES:
				var tip=brow+X*w*side+U*r*.21
				blade(m,tip,peak-F*r*.36,F*r*.48,shell)
				blade(m,tip,eye+F*r*.4-U*r*.36,U*r*.39,shell)
				lamp(m,eye+X*side*w*.43+F*r*.26,Vector3(w*.42,r*.11,r*.13))
			m.spike(eye,peak+F*r*.4,r*.18,trim)
		2:
			# Mirror owls. Twin polished concavities and forked ear tufts.
			for side in SIDES:
				var socket=eye+X*side*w*.49
				m.ball(socket,Vector3.ONE*r*.96,ink)
				bezel(m,socket+F*r*.27,r*.41,trim)
				lamp(m,socket+F*r*.45,Vector3(.32,.43,.16)*r)
				m.spike(socket+U*r*.18,socket+Vector3(side*.63,1.14,.42)*r,r*.28,accent)
			m.spike(eye+F*r*.29,eye+F*r*.93-U*r*.38,.24*r,trim)
		3:
			var peak=brow+U*r*(1.38 if index in [2,6,8] else .74)
			for side in SIDES:
				var edge=brow+X*w*side
				m.panel(edge,brow+F*r*.69,peak,peak+X*r*.01*side,shell if side>0 else accent,B,Vector2(0,1),true)
				blade(m,edge,eye+F*r*.34,U*r*.18,trim)
				m.spike(edge,edge+Vector3(side*.27,-.92,-.65)*r,r*.28,glow)
			lamp(m,eye+F*r*.36,Vector3(.25,.48,.17)*r)
		4:
			# A dark, swept manta hood, pink gills and luminous lateral eyes.
			for side in SIDES:
				var horn=brow+Vector3(side*1.72,.16,1.27)*r
				blade(m,eye+F*r*.22,horn,Vector3(side*.41,.36,-.65)*r,accent)
				for k in range(3):
					var slit=eye+Vector3(side*(.33+.21*k),.04*k,.19*k)*r
					lamp(m,slit,Vector3.ONE*r*(.31-.042*k))
				m.spike(horn,horn+U*r*.56,r*.15,trim)
			m.spike(eye,eye+F*r*.82,r*.3,ink)
		5:
			# A drooping straw hat with a scalloped brim.
			for k in range(12):
				var v=X.rotated(U,k*TAU/12)
				var edge=brow+v*r*(1.38+.14*sin(k*2.7))
				blade(m,brow+U*r*.88,edge+U*r*.11,v.cross(U)*r*.35,trim if k%3 else accent)
			for side in SIDES:
				lamp(m,eye+X*side*r*.28+F*r*.14-U*r*.13,Vector3(.16,.3,.13)*r)
				m.spike(eye+X*side*r*.35,eye+X*side*r*1.53-U*r*.18,r*.16,shell)
			m.spike(eye,eye+F*r*.63-U*r*.24,r*.15,trim)
		6:
			m.box(brow,Vector3(w*1.86,r*.92,r*.92),accent)
			m.box(eye,Vector3(w*1.99,r*.61,r*.19),ink)
			var lens=eye+X*w*.36+F*r*.16
			bezel(m,lens,r*.41,trim)
			lamp(m,lens,Vector3.ONE*r*.61)
			for k in range(4):
				m.box(eye-X*w*(.23+.18*k)+F*r*.1,Vector3(.067,.37,.09)*r,trim)
		7:
			bezel(m,p,r,trim)
			for side in SIDES:
				blade(m,brow,eye+Vector3(side*.87,1.,.51)*r,X*r*.26,accent)
			lamp(m,eye,Vector3(.27,.58,.36)*r)
	if index in [3,9]:
		m.can(eye,eye+F*r*.54,.26*r,accent)
		m.can(eye+F*r*.44,eye+F*r*.6,.31*r,trim)
		m.can(eye+F*r*.6,eye+F*r*.62,.22*r,ink)
		lamp(m,eye+F*r*.62,Vector3(.19,.19,.085)*r)

func build(m:CartoonMesh,index:int,flying:bool) -> Color:
	var r=[.34,.32,.43,.36,.25,.48,.31,.32,.44,.28][index]
	var y=[.53,.61,.59,.78,.39,.69,1.22,1.04,1.,1.16][index]
	y*=[1.,1.14,.94,.98,.79,1.43,.88,1.04][region]
	if flying: y=r*1.75
	var p=U*y
	m.core(p,r)
	shell=shell.lerp(accent,[.05,.16,.29,.12,.43,.09,.04,.27,.11,.44][index])
	if flying: fly(m,p,r,index)
	else: walk(m,p,r,index)
	var crown=p+U*r
	var base=p-U*r*.94
	# Both poles have collars, with an open centre even on the armoured roles.
	m.ring(base+U*r*.07,r*.62,r*.29,ink)
	m.ring(crown-U*r*.14,r*.68,r*.34,trim)
	ribs(m,p,r,3 if index in [2,5,8] else 1)
	face(m,p,r,index)
	for side in SIDES:
		var out=X*side
		var root=p+out*r
		var shoulder=root+U*r*.54
		match index:
			0: plume(m,shoulder,side,r*.82,2)
			1: plume(m,crown,side,r*.81,1)
			2:
				for k in range(4):
					var a=crown+U*r*.31-F*k*r*.33
					var b=root+Vector3(side*.59,-.57,-.3+k*.48)*r
					blade(m,a,b,F*r*.48,shell if k%2 else accent)
				plume(m,shoulder,side,r*.91,3)
			3:
				# Two swept cheek vanes frame a recessed throat.
				blade(m,root,shoulder+Vector3(side*.87,1.05,.24)*r,X*r*.33,accent)
				plume(m,shoulder,side,r*1.33,2)
			4:
				m.antenna(shoulder,shoulder+Vector3(side*.36,.91,-.6)*r,.052,ink,glow)
			5:
				var elbow=shoulder+Vector3(side*.65,-.22,-.56)*r
				m.rod(shoulder,elbow,r*.29,ink)
				blade(m,elbow,elbow+Vector3(-side*.54,.56,-1.62)*r,U*r*.37,trim)
				plume(m,crown+out*r*.42,side,r*1.19,3)
			6:
				plume(m,crown,side,r*2.35,3)
				blade(m,root,root+Vector3(side*.35,-1.7,.67)*r,out*r*.36,accent)
			7,8,9:
				var bulk=index==8
				var elbow=shoulder+Vector3(side*(.91 if bulk else .43),-.91,.12)*r
				var hand=elbow+Vector3(side*.22,-.75,-.91)*r
				if region==5: hand+=Vector3(side*1.22,.42,-.22)*r
				if region==4: hand+=Vector3(side*.83,.71,-.86)*r
				if region==2: hand+=Vector3(side*.45,.0,-.96)*r
				var thick=r*(.43 if bulk else .19)*(.52 if region==5 else 1.26 if region==6 else .87)
				m.rod(shoulder,elbow,thick,ink)
				m.rod(elbow,hand,thick*1.16,shell)
				m.ball(hand,Vector3.ONE*thick*2.57,accent)
				if region==6:
					m.box(hand,Vector3(2.86,3.26,2.39)*thick,ink)
					for k in range(3):
						m.box(hand+F*thick*1.25+U*thick*(k-1)*.86,Vector3(2.91,.37,.21)*thick,trim)
				elif region in [1,3,4]:
					for k in range(3):
						blade(m,elbow,hand+out*r*(.47+k*.29)-U*r*.54,U*r*.29,glow if k==1 else shell)
				for k in [-1,0,1]:
					var knuckle=hand+X*k*thick*.69
					m.spike(knuckle,knuckle+Vector3(-side*.16,-.95,-.57)*r,thick*.48,trim)
				plume(m,shoulder if bulk else crown,side,r*(1.55 if bulk else 1.07),4 if bulk else 2)
		# Distinct construction on each island, also visible on retreat.
		match region:
			1:
				var start=shoulder-F*r*.29
				var end=start+Vector3(side*.55,-.66,1.65)*r
				blade(m,start,end,out*r*.38,accent,CartoonMesh.TAIL,Vector2(start.y,.64))
				m.box(start,Vector3(.21,.76,.25)*r,trim)
			2:
				var a=root+U*r*.3
				blade(m,a,a+Vector3(side*.53,-.42,-.75)*r,U*r*.64,trim)
				blade(m,a,a+Vector3(side*.72,-.31,-.85)*r,U*r*.39,shell)
			3:
				for k in range(3):
					var a=shoulder-F*k*r*.32
					blade(m,a,a+Vector3(side*.63,1.23-k*.35,.44)*r,X*r*.31,glow if k==1 else shell)
			4:
				for k in range(5):
					var a=shoulder-F*k*r*.24
					var tip=a+Vector3(side*(.54+k*.16),-.29*k,1.02)*r
					blade(m,a,tip,U*r*.245,accent if k%2 else trim,CartoonMesh.TAIL,Vector2(a.y,.42))
				m.antenna(crown,crown+Vector3(side*.19,.98,-.84)*r,.065,ink,glow)
			5:
				plume(m,shoulder,side,r*(1.39 if index%2 else .86),2)
				for k in range(4):
					var a=shoulder+out*r*.094*k
					blade(m,a,a+Vector3(side*(.83-k*.15),-1.-k*.19,.39*k)*r,X*r*.19,shell if k%2 else accent)
			6:
				var cog=root+out*r*.16
				m.can(cog-out*r*.16,cog+out*r*.22,r*.52,ink)
				m.can(cog+out*r*.22,cog+out*r*.28,r*.36,trim)
				for k in range(6):
					var v=U.rotated(X,k*PI/3.)
					m.box(cog+v*r*.51,Vector3(.29,.23,.25)*r,accent)
			7:
				var axis=Vector3(.3,side*.44,.2)
				m.ring(p,r*1.36,.063,trim,axis)
				lamp(m,root+out*r*.48,Vector3.ONE*r*.33)
	return shell
