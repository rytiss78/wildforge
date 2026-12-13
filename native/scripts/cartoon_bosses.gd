extends "res://scripts/island_beasts.gd"
class_name CartoonBosses

static func has(asset: String) -> bool:
	return asset.begins_with("boss_") and asset.length()==6 and int(asset.right(1)) in range(8)

# Joint-local sculpture. The attack controller still owns every pivot.
func sculpt(id:int) -> Node3D:
	var s=CartoonScene.new()
	var b=s.paint(s.body,"Carapace")
	var r=[.59,.407,.54,.56,.77,.48,.62,.56][id]
	var p=U*[1.49,1.37,1.32,1.52,1.68,1.26,1.55,1.35][id]
	if id==1:
		bell(s,b)
		return s.finish()
	s.orb(p,r,null,true)
	var crown=p+U*r
	var base=p-U*r
	for sign_y in SIDES:
		b.ring(p+U*sign_y*r*.91,r*.57,.12,ink)
		b.ring(p+U*sign_y*r*.98,r*.43,.08,trim)
	ribs(b,p,r,4 if id in [2,7] else 2)
	var h=s.make_head(crown+U*.35)
	for i in range(2):
		var side=SIDES[i]
		var out=X*side
		var shoulder=p+out*(r+.09)+U*r*.69
		var hip=base+out*r*.58
		b.rod(hip,base,.105,ink)
		b.rod(shoulder,crown,.1,shell)
		var leg=s.joint("LegL" if i==0 else "LegR",s.root,hip)
		var arm=s.joint("ArmL" if i==0 else "ArmR",s.body,shoulder)
		var shin=s.paint(leg,"Hock")
		var hand=s.paint(arm,"Talon")
		var knee=out*(.29 if id in [4,6] else .14)-U*hip.y*.45+F*.12
		var toe=out*(.52 if id==6 else .08)-U*(hip.y-.09)-F*.05
		shin.rod(Vector3.ZERO,knee,.078,ink)
		shin.rod(knee,toe,.069,ink)
		shin.ball(knee,Vector3.ONE*.245,trim)
		blade(shin,knee+F*.13,toe+F*.18,X*(.17 if id in [0,6] else .096),shell)
		for j in range(3):
			shin.spike(toe,toe+F*(.39-.08*abs(j-1))+X*(j-1)*.17-U*.085,.084,accent)
		if id==0:
			shin.box(toe,Vector3(.44,.19,.59),ink)
			shin.box(toe+U*.11,Vector3(.41,.058,.54),trim)
			for k in range(3):
				shin.box(knee+F*.158-U*k*.089,Vector3(.36,.051,.075),accent)
		elif id==3:
			for k in range(6):
				var v=out*cos(k*.54)+F*sin(k*.54)
				var hem=toe+v*.49+U*(.036+.097*sin(k*2.7))
				blade(shin,v*.14,hem,(out*sin(k*.54)-F*cos(k*.54))*.195,shell if k%2 else ink)
		elif id==7:
			var rear=toe-F*.77
			shin.rod(Vector3.ZERO,knee-F*.61,.099,ink)
			shin.spike(knee-F*.61,rear,.138,shell)
			shin.rod(knee-F*.61,rear,.054,trim)
			shin.ball(rear,Vector3(.215,.19,.35),ink)
		var reach=[.42,0.,.26,.27,.54,.21,.77,.36][id]
		var elbow=out*reach-U*.46-F*.18
		var wrist=elbow+F*(.81 if id==6 else .46)-U*(.25 if id==3 else .53)
		hand.rod(Vector3.ZERO,elbow,.084,ink)
		hand.rod(elbow,wrist,.067,trim)
		hand.ball(elbow,Vector3.ONE*.28,accent)
		for j in range(3):
			blade(hand,elbow+U*j*.095,wrist+out*.11+U*j*.15,U*.112,shell if j!=1 else trim)
			if id in [2,3,7]:
				var knuckle=wrist+out*(j-1)*.135
				hand.rod(wrist,knuckle-U*.13,.066,ink)
				hand.spike(knuckle-U*.13,knuckle+F*.22-U*(.45-.06*abs(j-1)),.081,trim)
		match id:
			0:
				hand.box(wrist,Vector3(.48,.62,.44),ink)
				for k in range(5):
					var vent=wrist+U*(k-2)*.116+F*.24
					hand.box(vent,Vector3(.39,.051,.051),glow if k==2 else trim)
					hand.ball(vent+out*.219,Vector3.ONE*.064,accent)
			2:
				for k in range(4): hand.ring(wrist-U*k*.079,.066,.027,trim)
				lantern(hand,wrist-U*.48,.139)
			4:
				var previous=wrist
				for k in range(1,10):
					var t=k/9.
					var tip=wrist+out*sin(t*4.1)*.31-U*.49*t+F*.42*t
					hand.rod(previous,tip,.11-.087*t,shell if k%2 else trim)
					previous=tip
			5:
				for k in range(7):
					var tip=wrist+out*(1.12-.12*k)+U*(.32-.15*k)-F*.65
					blade(hand,elbow,tip,U*.155,shell if k%2 else glow)
			6:
				hand.ball(wrist,Vector3(.54,.42,.49),ink)
				for sign_x in SIDES:
					var hook=wrist+out*sign_x*.29+F*.32
					hand.rod(wrist,hook,.136,shell)
					blade(hand,hook,hook-out*sign_x*.21+F*.53-U*.24,U*.235,trim)
		plume(hand,Vector3.ZERO,side,.73 if id in [0,2,6] else .47,4)
		match id:
			0: # Receiver. A deep dish, double tuning forks and a scan slit.
				var post=out*.45
				h.box(post,Vector3(.124,.82,.22),shell)
				for k in range(2):
					var start=post+out*k*.13
					h.can(start,start+U*(.97-.31*k),.034,trim)
					lamp(h,start+U*(.97-.31*k),Vector3.ONE*.112)
				for k in range(5):
					var a=shoulder+U*(k-2)*.154
					for j in SIDES: b.ball(a+out*j*.18+F*.239,Vector3.ONE*.062,trim)
					b.box(a,Vector3(.52,.095,.47),ink if k%2 else accent)
			2: # Ossuary. Jointed open ribs and suspended lanterns.
				for k in range(5):
					var spine=p-F*.46+U*(k-2)*.22
					var joint=p+out*(.62-.022*abs(k-2))+U*(k-2)*.215
					b.rod(spine,joint,.049,accent)
					b.spike(joint,joint+F*.38-out*.17-U*.11,.068,trim)
				var crook=out*.74+U*.35
				h.rod(Vector3.ZERO,crook,.061,trim)
				for j in range(3): h.ring(crook-U*(.076*j),.052,.049,ink)
				lantern(h,crook-U*.41,.16)
			3: # Procession. Two smaller funeral masks and a train of pleated cloth.
				mask(b,shoulder+F*.28,.265)
				for j in range(8):
					var a=j*.34
					var v=Vector3(sin(a)*side,0,cos(a))
					var hem=v*(.88+.09*cos(j*2.))+U*(.05+.23*absf(sin(a*2.3)))
					blade(b,base+v*.19,hem,Vector3(side*cos(a),0,-sin(a))*.26,shell if j%2 else accent)
				var staff=shoulder+out*.39
				b.rod(staff-U*.89,staff+U*.98,.032,trim)
				for j in range(4):
					var a=staff+U*(.8-j*.16)
					blade(b,a,a+out*(.82-.14*j)-U*.22-F*.37,U*.13,accent)
			4: # Witness. The sphere is the eye itself.
				for k in range(6):
					var angle=(k-2.5)*.49
					var ray=out*cos(angle)+U*sin(angle)
					var socket=ray*.77
					blade(b,p+socket,p+socket*1.52-F*.21,U.cross(F).rotated(Vector3.BACK,side*angle+PI*.5)*.19,accent if k%2 else shell)
				for k in range(3):
					var tentacle=s.joint("Tentacle"+str(i*3+k),s.body,p+out*(.16+.2*k)-U*.52)
					var t=s.paint(tentacle)
					var start=Vector3.ZERO
					for j in range(1,9):
						var end=Vector3(side*(sin(j*.75+k)*.15+j*.059),-j*.131,.15*cos(j*.68))
						t.rod(start,end,.098-j*.009,shell if j%2 else accent)
						start=end
			5: # Eel. Dorsal sail, luminous gills and long whiskers.
				for k in range(7):
					var a=shoulder-U*k*.17
					blade(b,a,a+out*(1.15-k*.109)+U*.52-F*.46,U*.225,accent if k%2 else shell)
				for k in range(3):
					var a=out*(.24+k*.084)+F*.29
					h.spike(a,a+out*(.47+k*.21)-U*.42+F*.4,.043,glow)
				plume(h,out*.31,side,.52,3)
			6: # Teeth hinge around an open gullet. The tongue stays below the liquid.
				for k in range(12):
					var a=k*PI/11
					var v=out*sin(a)+U*cos(a)
					var gum=p+v*.74+F*.34
					b.ball(gum,Vector3.ONE*.235,accent)
					b.spike(gum,gum-v*(.17+.12*(k%2))+F*.245,.079,trim)
					blade(b,gum,gum+v*(.35+.24*sin(a))-F*.51,Vector3(side*cos(a),-sin(a),0)*.17,shell)
				h.antenna(out*.31,out*.52+U*.38,.116,ink,glow)
			7: # Reliquary. A broken ivory rack grows from the skull.
				var last=out*.21
				for k in range(1,7):
					var fork=out*(.25+k*.156)+U*(.04*k+.014*k*k)-F*.086*k
					h.rod(last,fork,.092-k*.009,trim)
					h.spike(fork,fork+U*(.48-.04*k)+out*(.13 if k%2 else -.09)+F*.11,.076,accent)
					last=fork
				plume(h,out*.27,side,.56,2)
				for k in range(3):
					var a=shoulder+out*.13*k
					blade(b,a,a-U*(.56+.12*k)-F*.42,X*.14,shell)
	match id:
		0:
			bezel(b,p+F*.075,r,trim)
			h.ball(Vector3.ZERO,Vector3(1.,.78,.52),ink)
			bezel(h,F*.19,.39,trim)
			h.box(F*.3,Vector3(.64,.068,.07),glow)
			lamp(h,F*.35,Vector3.ONE*.14)
		2: lantern(h,Vector3.ZERO,.395)
		3:
			mask(h,Vector3.ZERO,.41)
			bezel(h,-F*.1,.57,trim)
		4:
			bezel(b,p+F*.21,r,trim)
			h.ball(-U*(r+.35)+F*r,Vector3(.26,.65,.075),ink)
			lamp(h,-U*(r+.24)+F*(r+.05),Vector3(.09,.32,.045))
		5:
			mask(h,Vector3.ZERO,.44)
			h.antenna(U*.25,U*.8+F*.65,.126,trim,glow)
			for k in range(3): b.ring(base-U*(.13*k),.27+k*.043,.09,shell)
		6:
			h.ball(Vector3.ZERO,Vector3(.92,.33,.41),ink)
			b.spike(base-U*.14+F*.42,base-U*.39+F*1.14,.15,shell)
		7: mask(h,Vector3.ZERO,.36)
	return s.finish()

func lantern(m:CartoonMesh,p:Vector3,r:float):
	lamp(m,p,Vector3.ONE*r*1.35)
	for side in SIDES:
		m.ring(p+U*r*side,r,.22*r,trim)
		m.spike(p+U*r*side,p+U*r*side*1.5,r,ink)
	for k in range(6):
		var v=X.rotated(U,(k+.5)*TAU/6.)*r*.77
		m.can(p+v-U*r,p+v+U*r,.071*r,accent)

func mask(m:CartoonMesh,p:Vector3,r:float):
	m.ball(p,Vector3(1.63,1.8,1.36)*r,ink)
	for side in SIDES:
		var outer=p+X*side*r
		blade(m,outer,p+F*r+U*r*.31,U*r*.68,trim)
		blade(m,outer,p+F*r*.87-U*r*.97,X*r*.28,accent)
		lamp(m,p+X*side*r*.37+F*r*.67,Vector3(.53,.19,.28)*r)
	m.spike(p+U*r*.11+F*r*.71,p-U*r*.72+F*r*1.15,.22*r,trim)

func bell(s:CartoonScene,b:CartoonMesh):
	var bronze=Color("87522b") if region==0 else shell
	var patina=Color("382727") if region==0 else ink
	var gold=Color("dca447") if region==0 else trim
	var h=s.make_head(Vector3(0,2.1,0))
	# Turned brass, rolled lip and recessed underside around the clapper.
	var profile=[Vector2(.11,.76),Vector2(.32,.68),Vector2(.49,.53),Vector2(.55,.36),Vector2(.62,-.04),Vector2(.69,-.18),Vector2(.87,-.31),Vector2(.92,-.34),Vector2(.91,-.40),Vector2(.82,-.38),Vector2(.52,-.16)]
	for i in range(24):
		var a=i*TAU/24
		var n=Vector3(sin(a),0,cos(a))
		var next=Vector3(sin(a+TAU/24),0,cos(a+TAU/24))
		for j in range(profile.size()-1):
			var p=profile[j];var q=profile[j+1]
			var paint=gold if j in [0,5,7] else patina if j>=8 else bronze.lightened(.045*(i%4))
			h.panel(n*p.x+Vector3.UP*p.y,next*p.x+Vector3.UP*p.y,next*q.x+Vector3.UP*q.y,n*q.x+Vector3.UP*q.y,paint)
		if i%2==0:
			h.ball(n*.696-Vector3.UP*.153,Vector3.ONE*.064,gold)
			h.spike(n*.668-Vector3.UP*.125,n*.641-Vector3.UP*.025,.039,patina)
	h.can(Vector3(0,.68,0),Vector3(0,.81,0),.15,gold)
	h.add("ring",Transform3D(Basis(Vector3.RIGHT,PI*.5)*Basis.from_scale(Vector3(.63,.59,.63)),Vector3(0,1.02,0)),gold)
	for k in range(4):
		var a=k*PI*.5
		h.ball(Vector3(.144*cos(a),.22+.144*sin(a),-.57+.021*sin(a)),Vector3(.182,.192,.076),Color("241919"))
	for side in [-1.0,1.0]:
		var last=Vector3(-.2,1.06,0)
		for k in range(1,11):
			var p=Vector3(-.2-.19*k,1.06-.083*k+.12*sin(k*.95)+side*k*.028,.045*k)
			var w=Vector3.UP*(.077+.035*sin(k*1.6))
			h.panel(last+w,p+w,p-w,last-w,Color("b3212b").darkened(.13*(k%3)),CartoonMesh.BODY,Vector2(0,1),true)
			last=p
		b.rod(Vector3(side*.45,1.84,0),Vector3(side*.35,.98,0),.064,patina)
	b.add("ring",Transform3D(Basis(Vector3.RIGHT,PI*.5)*Basis.from_scale(Vector3(1,.74,1)),Vector3(0,1.37,-.13)),bronze)
	b.can(Vector3(0,.78,0),Vector3(0,1.03,0),.11,gold)
	b.ball(Vector3(0,.71,0),Vector3.ONE*.41,bronze)
	b.ring(Vector3(0,.71,0),.22,.034,gold)
	for i in range(2):
		var side=-1 if i==0 else 1
		var hip=s.joint("LegL" if i==0 else "LegR",s.root,Vector3(side*.43,1.62,0))
		s.legs.append(hip)
		var leg=s.paint(hip,"Greave"+str(i))
		var knee=Vector3(side*.51,-.72,-.09)
		var ankle=Vector3(side*.32,-1.47,.07)
		leg.rod(Vector3.ZERO,knee,.078,patina)
		leg.rod(Vector3(0,0,-.055),knee-Vector3.BACK*.057,.037,bronze)
		leg.ball(knee,Vector3.ONE*.24,gold)
		leg.ball(knee+Vector3.FORWARD*.085,Vector3.ONE*.133,patina)
		leg.rod(knee,ankle,.079,bronze)
		leg.spike(ankle,knee,.154,gold)
		leg.ball(ankle,Vector3.ONE*.276,patina)
		for toe in [-1,0,1]:
			leg.spike(ankle,ankle+Vector3(toe*.19,-.137,-.31+.092*abs(toe)),.096,bronze)
		var shoulder=s.joint("ArmL" if i==0 else "ArmR",s.body,Vector3(side*.67,1.84,0))
		s.arms.append(shoulder)
		var hand=s.paint(shoulder,"Claw"+str(i))
		var elbow=Vector3(side*.49,-.27,.05)
		var joint=Vector3(side*.78,-.91,-.21)
		hand.rod(Vector3.ZERO,elbow,.052,bronze)
		hand.ball(elbow,Vector3.ONE*.166,gold)
		hand.rod(elbow,joint,.065,patina)
		hand.spike(elbow,joint,.082,gold)
		hand.ball(joint,Vector3.ONE*.235,bronze)
		for finger in [-1,1]:
			var knuckle=joint+Vector3(finger*.181,-.185,-.11)
			hand.rod(joint,knuckle,.054,patina)
			hand.spike(knuckle,knuckle+Vector3(-finger*.113,-.23,-.063),.073,bronze)
	if region!=0:
		for side in SIDES: plume(h,X*side*.48,side,.68,4)
	s.orb(Vector3(0,1.37,-.09),.407,null,true)
