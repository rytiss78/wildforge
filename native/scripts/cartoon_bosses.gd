extends RefCounted
class_name CartoonBosses

# The eight realm bosses rebuilt in the cartoon style (user request, October 25),
# each an original design matching its name and fight. Built about 3 units tall
# (ActorRig scales bosses to their height) with the Body/Head/Leg/Arm joints
# BossBook.animate moves, and one glass health orb in plain view.

const INK=CartoonMesh.INK
const TOOTH=CartoonMesh.TOOTH
const MOUTH=CartoonMesh.MOUTH

static func c(hex: String) -> Color: return Color(hex)

static func has(asset: String) -> bool:
	return asset.begins_with("boss_") and asset.length()==6 and int(asset.right(1)) in range(8)

static func scene(asset: String) -> Node3D:
	var s=CartoonScene.new();var b=s.paint(s.body,"BodyPaint")
	match int(asset.right(1)):
		0:  # The Last Receiver: a TV-headed alien whose torso is a big glass orb.
			var suit=c("6b7bff")
			b.rod(Vector3(0,.8,0),Vector3(0,.82,0),.32,suit);b.ball(Vector3(0,1.78,0),Vector3(1.0,.24,.7),suit);b.ring(Vector3(0,1.28,0),.5,.08,c("ffd23f"))
			var h=s.make_head(Vector3(0,2.25,0))
			h.box(Vector3.ZERO,Vector3(1.25,.9,.8),c("c9d6e8"));h.box(Vector3(0,0,-.4),Vector3(.95,.66,.04),c("7dfffb"))
			h.eye(Vector3(0,.02,-.46),.24,Vector3.FORWARD,c("ff3b6b"),CartoonMesh.BODY,0.0,Vector2(0,1),true)
			for y in [-.22,.22]: h.box(Vector3(0,y,-.43),Vector3(.9,.025,.01),c("bffcff"))
			for side in [-1.0,1.0]: h.antenna(Vector3(side*.2,.45,0),Vector3(side*.55,1.05,.1),.08,c("8a94b0"),c("ff4fd8"),.5+side*.2)
			s.make_arms(Vector3(.6,1.72,0),.95,.1,c("8a94b0"),c("ffd23f"),1.3);s.make_legs(Vector3(.22,.82,0),.72,.14,suit,c("2a2340"))
			s.orb(Vector3(0,1.28,0),.52,null,true)
		1:  # Walking bronze bell, open frame over the glass heart.
			var bronze=c("87522b");var patina=c("382727");var gold=c("dca447")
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
				h.ball(Vector3(.144*cos(a),.22+.144*sin(a),-.57+.021*sin(a)),Vector3(.182,.192,.076),c("241919"))
			for side in [-1.0,1.0]:
				var last=Vector3(-.2,1.06,0)
				for k in range(1,11):
					var p=Vector3(-.2-.19*k,1.06-.083*k+.12*sin(k*.95)+side*k*.028,.045*k)
					var w=Vector3.UP*(.077+.035*sin(k*1.6))
					h.panel(last+w,p+w,p-w,last-w,c("b3212b").darkened(.13*(k%3)),CartoonMesh.BODY,Vector2(0,1),true)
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
			s.orb(Vector3(0,1.37,-.09),.407,null,true)
		2:  # Lantern Ossuary: a bony giant with a big glass orb inside its ribcage.
			var bone=c("fff3d2")
			for k in range(5): b.ring(Vector3(0,.95+k*.2,0),.5-absf(k-2)*.05,.06,bone)
			b.rod(Vector3(0,.8,.5),Vector3(0,1.95,.5),.07,bone);b.ball(Vector3(0,.78,0),Vector3(.7,.25,.5),bone);b.ball(Vector3(0,1.98,0),Vector3(.8,.18,.5),bone)
			var h=s.make_head(Vector3(0,2.38,0))
			h.box(Vector3(0,.45,0),Vector3(.8,.1,.8),c("2a2340"));h.box(Vector3(0,-.4,0),Vector3(.8,.1,.8),c("2a2340"))
			for x in [-.36,.36]:
				for z in [-.36,.36]: h.box(Vector3(x,0,z),Vector3(.07,.8,.07),c("2a2340"))
			h.ball(Vector3.ZERO,Vector3.ONE*.55,c("ff8a2b"),CartoonMesh.BODY,0.0,Vector2(0,1),true);h.eye(Vector3(0,0,-.26),.13,Vector3.FORWARD,c("fff27d"))
			s.make_arms(Vector3(.55,1.85,0),1.05,.06,bone,bone,1.6);s.make_legs(Vector3(.22,.75,0),.68,.07,bone,bone)
			s.orb(Vector3(0,1.36,0),.46,null,true)
		3:  # The Hollow Procession: a robed figure with a big glass orb chest and three hollow masks.
			var robe=c("4b3b8b")
			b.spike(Vector3(0,.3,0),Vector3(0,1.05,0),.7,robe);b.ball(Vector3(0,.4,0),Vector3(1.4,.3,1.3),c("3b2b6b"));b.ball(Vector3(0,2.2,0),Vector3(1.0,.26,.7),robe)
			for k in range(2):
				var mask=Vector3(-.62 if k==0 else .62,1.6,-.15)
				b.ball(mask,Vector3(.42,.5,.16),c("fffaf0"),CartoonMesh.BODY,0.0,Vector2(0,1),false,Vector3(0,(1 if k==0 else -1)*.5,0))
				for side in [-1.0,1.0]: b.ball(mask+Vector3(side*.08,.06,-.06),Vector3(.09,.12,.05),INK)
			var h=s.make_head(Vector3(0,2.6,0));h.ball(Vector3.ZERO,Vector3(.6,.6,.6),robe);h.ball(Vector3(0,0,-.25),Vector3(.44,.5,.14),c("fffaf0"))
			for x in [-.09,.09]: h.ball(Vector3(x,.05,-.31),Vector3(.09,.12,.04),INK)
			h.ball(Vector3(0,-.13,-.31),Vector3(.1,.07,.04),INK)
			s.make_arms(Vector3(.6,2.05,0),.9,.1,robe,c("c9a5ff"));s.make_legs(Vector3(.3,.3,0),.22,.1,c("3b2b6b"),INK)
			s.orb(Vector3(0,1.6,0),.6,null,true)
		4:  # Witness of Knots: its giant eyeball is the glass orb, wrapped in knotted tentacles.
			var flesh=c("8fff5a")
			b.ball(Vector3(0,1.72,-.74),Vector3(.6,.6,.12),c("2fd38a"),CartoonMesh.BODY,0.0,Vector2(0,1),true);b.ball(Vector3(0,1.72,-.8),Vector3(.3,.3,.08),INK)
			for k in range(3): b.ring(Vector3(0,1.7,0),.8,.14,flesh,Vector3(.6*k+.4,.9*k,.3))
			for i in range(6):
				var a=i*TAU/6;var t=s.joint("Tentacle"+str(i),s.body,Vector3(cos(a)*.6,1.0,sin(a)*.6));var m=s.paint(t,"TentaclePaint"+str(i))
				for k in range(6): m.ball(Vector3(cos(a)*k*.08,-k*.15,sin(a)*k*.08),Vector3.ONE*(.24-k*.03),flesh)
			s.head=s.joint("Head",s.body,Vector3(0,1.7,0))
			s.make_arms(Vector3(.85,1.6,0),.8,.1,flesh,c("2fd38a"));s.make_legs(Vector3(.3,.9,0),.8,.12,flesh,c("2fd38a"))
			s.orb(Vector3(0,1.7,0),.78,null,true)
		5:  # The Drowned Spire: a towering anglerfish eel; its middle segment is a big glass orb.
			var scale_c=c("2fa8ff")
			b.ball(Vector3(0,.5,0),Vector3.ONE*.95,scale_c);b.ball(Vector3(0,1.8,0),Vector3.ONE*.82,c("2470c0"))
			b.ring(Vector3(0,1.15,0),.5,.08,c("2470c0"))
			var h=s.make_head(Vector3(0,2.45,-.1))
			h.ball(Vector3.ZERO,Vector3(1.0,.85,1.0),scale_c);h.grin(Vector3(0,-.12,-.45),.8,.4,9,false)
			h.eye(Vector3(-.3,.25,-.36),.1,Vector3(-.3,0,-1),c("fff27d"));h.eye(Vector3(.32,.22,-.36),.13,Vector3(.3,0,-1),c("fff27d"))
			h.antenna(Vector3(0,.4,-.1),Vector3(0,.9,-.6),.12,c("2470c0"),c("fff27d"))
			for side in [-1.0,1.0]: h.spike(Vector3(side*.48,0,0),Vector3(side*.85,.25,.2),.18,c("7dfffb"))
			s.make_arms(Vector3(.55,1.8,0),.6,.08,c("7dfffb"),c("7dfffb"),1.4);s.make_legs(Vector3(.25,.4,0),.3,.12,scale_c,c("2470c0"))
			s.orb(Vector3(0,1.15,0),.55,null,true)
		6:  # Gallows Appetite: a walking giant mouth whose big glass orb belly sits behind it.
			var lips=c("ff3b4a")
			b.ball(Vector3(0,1.75,-.35),Vector3(1.7,1.2,.75),lips);b.ball(Vector3(0,1.65,-.7),Vector3(1.3,.7,.25),MOUTH)
			for k in range(9):
				var x=-.6+k*.15;b.spike(Vector3(x,1.98,-.74),Vector3(x,1.98-.2-.12*float(k%2),-.76),.06,TOOTH);b.spike(Vector3(x+.07,1.32,-.74),Vector3(x+.07,1.5+.08*float(k%3),-.76),.05,TOOTH)
			b.ball(Vector3(.1,1.36,-.9),Vector3(.5,.14,.6),CartoonMesh.TONGUE)
			var h=s.make_head(Vector3(0,2.38,-.2))
			h.stalk_eye(Vector3(-.3,0,0),Vector3(-.5,.5,-.1),.14,lips,Vector3(-.3,0,-1),c("ffd23f"),.2);h.stalk_eye(Vector3(.3,0,0),Vector3(.45,.6,-.12),.11,lips,Vector3(.4,0,-1),c("ffd23f"),.7)
			s.make_arms(Vector3(.9,1.6,0),.4,.07,lips,c("ffb3c7"));s.make_legs(Vector3(.4,1.05,0),.95,.08,c("ffb02a"),c("ffb02a"))
			s.orb(Vector3(0,1.7,.45),.68,null,true)
		7:  # Antler Reliquary: a mossy frame around a big glass orb, a deer skull with antlers on top.
			var moss=c("4fc94a")
			b.ball(Vector3(0,.62,0),Vector3(1.2,.35,1.0),moss);b.ball(Vector3(0,2.05,0),Vector3(1.3,.4,1.0),moss)
			for side in [-1.0,1.0]: b.rod(Vector3(side*.62,.7,0),Vector3(side*.62,2.0,0),.12,moss)
			b.spots(Vector3(0,2.05,0),Vector3(.65,.2,.5),c("2a8a2a"),6,.18,707);b.spots(Vector3(0,.62,0),Vector3(.6,.17,.5),c("fff27d"),5,.07,708,true)
			var h=s.make_head(Vector3(0,2.45,-.2))
			h.ball(Vector3.ZERO,Vector3(.65,.6,.75),c("fff3d2"));h.ball(Vector3(0,-.15,-.38),Vector3(.38,.3,.35),c("fff3d2"))
			for side in [-1.0,1.0]:
				h.ball(Vector3(side*.16,.05,-.32),Vector3(.16,.18,.08),INK);h.ball(Vector3(side*.16,.05,-.35),Vector3.ONE*.08,c("7dff6a"),CartoonMesh.BODY,0.0,Vector2(0,1),true)
				var base=Vector3(side*.25,.25,0);var tip=base+Vector3(side*.6,.8,.1)
				h.rod(base,tip,.06,c("c9a06a"))
				for k in range(3):
					var at=base.lerp(tip,.35+k*.25);h.rod(at,at+Vector3(side*.25,.3,-.1+k*.05),.04,c("c9a06a"))
			s.make_arms(Vector3(.75,1.95,0),.95,.12,c("8a6a3a"),moss,1.2);s.make_legs(Vector3(.35,.62,0),.55,.15,c("8a6a3a"),c("5a4a2a"))
			s.orb(Vector3(0,1.35,0),.62,null,true)
	mantle(b,int(asset.right(1)))
	return s.finish()

# Each warden carries a different stepped silhouette behind its glass core.
static func mantle(b: CartoonMesh,id: int):
	var palettes=["66ffff","ffd866","ff7942","b9ff8a","d6ff3d","79aaff","ff465c","caffbf"]
	var light=c(palettes[id])
	var dark=light.darkened(.72)
	for side in [-1,1]:
		match id:
			0: # Signal bars
				for i in range(4):
					var x=side*(.66+i*.18)
					b.box(Vector3(x,1.95+i*.12,.24),Vector3(.16,.42+i*.24,.24),dark)
					b.box(Vector3(x,2.17+i*.24,.24),Vector3(.16,.12,.24),light)
			2: # Hanging lanterns
				b.box(Vector3(side*.76,1.92,.22),Vector3(1.12,.13,.2),dark)
				for i in range(2):
					var x=side*(.88+i*.39)
					b.box(Vector3(x,1.6-i*.2,.22),Vector3(.07,.65+i*.4,.07),dark)
					b.box(Vector3(x,1.23-i*.4,.22),Vector3(.26,.41,.26),light)
			3: # Processional banners
				b.box(Vector3(side*.89,1.72,.35),Vector3(.1,2.42,.12),dark)
				for i in range(4):
					b.box(Vector3(side*(.99+.15*i),2.29+.12*i,.35),Vector3(.15,1.04-.24*i,.12),light if i%2 else dark)
			4,5,6,7:
				for i in range(6):
					var p=Vector3(side*(.48+i*.16),1.7,.32)
					match id:
						4: p.y+=sin(i*1.35)*.48
						5: p.y+=i*.26
						6: p.y-=i*.16;p.z-=i*.21
						7: p.y+=floor(i*.5)*.4
					b.box(p,Vector3(.23,.58,.24),dark)
					b.box(p+Vector3.UP*.32,Vector3(.17,.18 if id!=6 else .45,.17),light)
