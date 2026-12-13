extends RefCounted
class_name CartoonBook

# Species slots retain their movement, voice indices and network identity.
const FLYING=[[1,4],[3,4],[1,3,4],[0,1,3,4],[4],[1,2,4],[1,4]]
const NAMES=[
	["Daisyback","Lantern Moth","Cairn Keeper","Spore Chimney","Ember Skipper","Briar Ram","Watchroot","Bell Tender","Tomb Carrier","Hollow Piper"],
	["Ivory Courier","Vane Hound","Arch Carrier","Choir Vessel","Ribbon Swift","Crown Breaker","Needle Oracle","Processional","Bridge Keeper","Cantor"],
	["Mist Fox","Silver Kite","Lensback","Rain Mask","Glass Gnat","Pine Hart","Cairn Watcher","Fog Walker","Ridge Guard","Echo Caller"],
	["Frost Wisp","Rime Owl","Blue Moraine","Drift Bell","Snow Flea","Glacier Ox","Ice Needle","Hoarfrost","Shelf Giant","Split Prism"],
	["Reef Runner","Tide Hound","Black Urchin","Lure Eel","Skim Ray","Basalt Crab","Deep Angler","Coral Pilgrim","Breaker","Salt Singer"],
	["Straw Hare","Harvest Kite","Seed Balloon","Reed Piper","Husk Midge","Burr Boar","Wind Stilt","Gleaner","Sheaf Giant","Thresh Caller"],
	["Scrap Jack","Rust Vulture","Kiln Crawler","Smoke Stack","Arc Wasp","Slag Ram","Pylon","Rivet Hand","Press Walker","Cinder Vent"]]
const UP=Vector3.UP
const FRONT=Vector3.FORWARD
const TOOTH=CartoonMesh.TOOTH
static var cache={}

static func c(hex: String) -> Color: return Color(hex)

# {mesh, height, orb, orb_radius, skin} for one species, built once.
static func get_model(biome: int,index: int) -> Dictionary:
	var key=biome*10+index
	if cache.has(key): return cache[key]
	var m=CartoonMesh.new()
	var skin:Color
	if biome==0:
		skin=woodland(m,index)
	else:
		var flying=index in FLYING[2 if biome==7 else biome]
		skin=preload("res://scripts/island_beasts.gd").new(biome).build(m,index,flying)
	cache[key]={"mesh":m.commit(),"height":m.height(),"orb":m.orb,"orb_radius":m.orb_radius,"orb_body":m.orb_body,"skin":skin}
	return cache[key]

# Clover Woods shares a brass bezel, dark wood and a visible glass heart.
# The opening through the shell leaves the same orb visible from either side.
static func woodland(m: CartoonMesh,index: int) -> Color:
	var wood=c("493338");var brass=c("d59a50");var stone=c("897360")
	var moss=c("838331") if index!=3 else c("c14a22")
	var flyer=index in [1,4]
	var tall=index in [6,7,8,9]
	var y=.42 if flyer else 1.14 if tall else .52
	var r=.22 if flyer else .29 if tall else .265
	var heart=Vector3.UP*y
	m.core(heart+FRONT*(.14 if flyer else .19),r)
	for side in [-1.0,1.0]:
		var edge=heart+Vector3(side*r,0,0)
		m.rod(edge-UP*r*.6,edge+UP*r*.65,.075,wood)
		m.rod(edge+UP*r*.4,edge+UP*r*.68,.079,brass)
	m.add("ring",Transform3D(Basis(Vector3.RIGHT,PI*.5)*Basis.from_scale(Vector3(r*2.52,.46,r*2.52)),m.orb+FRONT*r*.34),brass)
	# Brass rivets and four bent retainers grip the glass at its equator.
	for k in range(8):
		var angle=k*TAU/8
		var axis=Vector3(cos(angle),sin(angle),0)
		var stud=m.orb+axis*r*1.08+FRONT*r*.47
		m.ball(stud,Vector3.ONE*.049,TOOTH)
		if k%2:
			m.spike(stud,m.orb+axis*r*.81+FRONT*r*.64,.034,brass)
	if flyer:
		var silk=c("ffe2a1") if index==1 else c("eb8648")
		var span=1.38 if index==1 else 1.08
		var pivot=Vector2(.16,.76)
		m.ball(heart+UP*.09+Vector3.BACK*.23,Vector3(.35,.29,.61),wood)
		for side in [-1.0,1.0]:
			var root=heart+Vector3(side*.14,.16,0)
			# Curved forewing, dark leading edge, scalloped trailing edge.
			var last=[]
			for k in range(13):
				var t=k/12.0
				var chord=.045+.91*pow(sin(PI*t),.72)
				var edge=root+Vector3(side*span*t,.49*t*t,-.26*sin(PI*t))
				var row=[]
				for v in [0.0,.13,.86,1.0]:
					row.append(edge+Vector3(0,-v*chord*.47,chord*v+.025*cos(k*PI)*v))
				if k>0:
					for j in range(3):
						var paint=wood if j==0 else c("962e27") if j==2 or k>=11 else silk.darkened(.09*(k%2))
						m.panel(last[j],row[j],row[j+1],last[j+1],paint,CartoonMesh.WING,pivot,true)
				if k==7:
					var centre=row[0].lerp(row[3],.48)
					for layer in range(2):
						var scale_value=.34 if layer==0 else .17
						var frame=Basis(Vector3.RIGHT,.46)*Basis.from_scale(Vector3(scale_value,.055+layer*.04,scale_value))
						m.add("ball",Transform3D(frame,centre),wood if layer==0 else brass,CartoonMesh.WING,0,pivot)
				last=row
			m.spike(root,root+Vector3(side*.28,.39,-.32),.054,brass)
			m.spike(root,root+Vector3(side*.5,-.4,.95),.075,silk,CartoonMesh.WING,0,pivot)
		return silk
	var width=.68 if index in [2,5,8] else .39 if tall else .55
	var crown=y+r
	var shell=Vector3(0,crown,0)
	# Overlapping stone scutes beneath a ragged cap of moss.
	for k in range(12):
		var a=k*TAU/12
		var b=a+TAU/12-.024
		var left=Vector3(sin(a)*width,0,cos(a)*.59)
		var right=Vector3(sin(b)*width,0,cos(b)*.59)
		var rim=shell-UP*(.022 if k in [0,5,6,11] else .22+.065*sin(k*2.1))
		var seam=shell+UP*.12
		var shade=stone.lightened(.075*(k%4))
		m.panel(rim+left,rim+right,seam+right*.83,seam+left*.83,shade,CartoonMesh.BODY,Vector2(0,1),true)
		m.panel(seam+left*.83,seam+right*.83,shell+UP*.32+right*.29,shell+UP*.32+left*.29,moss.darkened(.09*(k%3)),CartoonMesh.BODY,Vector2(0,1),true)
		if k%3==0:
			var shelf=shell+left*.99+UP*.025
			m.ball(shelf,Vector3(.35,.085,.29),c("ffe1a3"))
			m.ball(shelf+UP*.04,Vector3(.31,.09,.26),c("ad542c"))
	m.ball(shell+UP*.17,Vector3(width*1.65,.41,.88),moss)
	for side in [-1.0,1.0]:
		for z in [-.27,.27]:
			var hip=Vector3(side*width*.66,y+.13,z)
			var knee=Vector3(side*width*1.17,y*.73,z*1.44)
			var foot=Vector3(side*width*1.32,.08,z*1.75)
			var phase=.5 if side*z>0 else 0.0
			var pivot=Vector2(hip.y,.52)
			var thick=.065 if tall else .116
			m.rod(hip,knee,thick,wood,CartoonMesh.LEG,phase,pivot)
			m.rod(knee,foot,thick*.84,stone,CartoonMesh.LEG,phase,pivot)
			m.ball(knee,Vector3.ONE*thick*2.35,brass,CartoonMesh.LEG,phase,pivot)
		if index in [2,8]:
			for k in range(3):
				m.ball(shell+Vector3(side*(width-.14),.12-k*.18,0),Vector3(.48,.35,1.1-k*.06),stone.darkened(.13*k))
		if index in [5,6]:
			var base=shell+Vector3(side*.3,.08,-.24)
			var fork=base+Vector3(side*.29,.44,-.22)
			m.rod(base,fork,.09,wood)
			m.spike(fork,fork+Vector3(side*.12,.34,-.42),.095,brass)
			m.spike(fork,fork+Vector3(-side*.16,.41,0),.06,TOOTH)
	if index in [3,9]:
		for k in range(3):
			var base=shell+Vector3((k-1)*.22,.19,0)
			var tip=base+Vector3((k-1)*.13,.34+.21*(k%2),-.23)
			m.can(base,tip,.11,wood)
			m.ball(tip,Vector3(.29,.19,.28),c("ff8133") if index==3 else c("cd92ef"))
	elif index in [7,8]:
		m.can(shell,shell+UP*.7,.26,wood)
		m.spike(shell+UP*.67,shell+UP*1.02,.41,brass)
		m.box(shell+UP*.48,Vector3(.13,.25,.56),c("ffc84b"))
	else:
		for k in range(4):
			var base=shell+Vector3(sin(k*2.4)*.31,.25,cos(k*2.4)*.24)
			var tip=base+UP*(.14+.09*(k%2))
			m.rod(base,tip,.019,moss)
			m.ball(tip,Vector3(.16,.095,.16),TOOTH if index==0 else brass)
			if index==0:
				for j in range(6):
					var a=j*TAU/6
					m.spike(tip,tip+Vector3(cos(a)*.15,.048,sin(a)*.15),.049,TOOTH)
				m.ball(tip+UP*.053,Vector3.ONE*.09,c("ffba31"))
	return moss
