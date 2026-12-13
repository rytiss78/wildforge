extends RefCounted
class_name CartoonHeroes

# The heroes (25, then Digby Mole) rebuilt from scratch in the cartoon style (user request, October 25:
# the old models looked bad). Every hero keeps who it is (a wrench, a rubber duck,
# a teapot, a white sports car...) but is now a goofy cartoon character: googly
# mismatched eyes, wonky proportions, bold ink outlines. Original designs, about
# 1.65 m tall, facing -Z, one glass health orb each. StyleModel animates the
# joints exactly as before (legs swing, arms hold the weapons, the head turns).

const INK=CartoonMesh.INK
const TOOTH=CartoonMesh.TOOTH
const MOUTH=CartoonMesh.MOUTH
const ASSETS=["hero_pipe_wrench","count_duck","hero_sweet_potato","hero_marble_bust_01","hero_street_rat","hero_hamburger_buns","hero_florist","hero_teapot","hero_octopus","hero_astronaut","hero_cactus","hero_book","hero_snail","hero_bee","hero_sushi","hero_mushroom","hero_clock","hero_icecream","hero_bathtub","hero_peacock","hero_toaster","hero_ninja","hero_smoker","hero_alcoholic","hero_white-supra","hero_mole","hero_clutch"]

static func c(hex: String) -> Color: return Color(hex)

static func has(asset: String) -> bool: return asset in ASSETS

# A goofy face: two mismatched eyes and a mouth, looking along -Z.
static func face(m: CartoonMesh,center: Vector3,eye: float,iris: Color=Color(0,0,0,0),mouth: float=.22,teeth: int=4,gap: float=1.15):
	m.eye(center+Vector3(-eye*gap,eye*.15,0),eye*1.12,Vector3(-.15,.05,-1),iris)
	m.eye(center+Vector3(eye*gap,0,0),eye*.9,Vector3(.25,-.1,-1),iris)
	if mouth>0: m.grin(center+Vector3(0,-eye*1.7,.01),mouth,mouth*.36,teeth,teeth>3,.3)

static func scene(asset: String) -> Node3D:
	var s=CartoonScene.new()
	var b=s.paint(s.body,"BodyPaint")
	match asset:
		"hero_pipe_wrench":
			var steel=c("8fb8d6")
			b.rod(Vector3(0,.42,0),Vector3(0,.5,0),.14,c("ff6b3b"));b.rod(Vector3(0,1.0,0),Vector3(0,1.08,0),.13,steel)
			b.ring(Vector3(0,.5,0),.21,.06,steel)
			var h=s.make_head(Vector3(0,1.25,0))
			h.box(Vector3.ZERO,Vector3(.5,.28,.2),steel);h.box(Vector3(-.17,.24,0),Vector3(.12,.3,.2),steel);h.box(Vector3(.17,.2,0),Vector3(.12,.22,.2),steel)
			h.ring(Vector3(0,-.14,0),.1,.06,c("ffd23f"))
			face(h,Vector3(0,.02,-.12),.075,c("3b7dff"),.18,4)
			s.make_arms(Vector3(.3,.9,0),.36,.055,steel,c("ffd23f"));s.make_legs(Vector3(.1,.44,0),.31,.065,steel,c("2a2340"))
			s.orb(Vector3(0,.75,0),.29,null,true)
		"count_duck":
			var duck=c("ffd23f");var cape=c("ac2332")
			for side in [-1,1]: b.ball(Vector3(side*.283,.68,0),Vector3(.19,.59,.42),duck)
			b.ball(Vector3(0,.39,0),Vector3(.61,.2,.52),duck)
			b.ball(Vector3(0,.97,0),Vector3(.81,.23,.66),cape)
			# The mantle frames the real HP shader. Split tails trail behind.
			var cloth=s.paint(s.joint("Cape",s.body,Vector3(0,.97,.20)),"CloakPaint")
			for i in range(6):
				var last=Vector3(-.16,-i*.053,.065)
				for k in range(1,9):
					var t=k/8.0
					var p=Vector3(-.16-t*(1.12+.14*cos(i*3)),.062*sin(k*.9)-i*.053*(1+t*.48)-.16*t,.065+.38*t+.04*cos(i*2))
					cloth.panel(last,p,p-Vector3.UP*.087,last-Vector3.UP*.087,cape.darkened(.075*(i%3)+.045*(k%3)),CartoonMesh.BODY,Vector2(0,1),true)
					last=p
			var h=s.make_head(Vector3(0,1.2,-.02))
			h.ball(Vector3.ZERO,Vector3(.5,.48,.48),duck);h.ball(Vector3(0,-.05,-.27),Vector3(.26,.08,.22),c("ff8a2b"))
			h.eye(Vector3(-.1,.07,-.2),.08);h.eye(Vector3(.11,.06,-.2),.07,Vector3(.3,0,-1))
			for x in [-.1,.11]: h.ball(Vector3(x,.12,-.21),Vector3(.2,.07,.12),c("e8b81f"))
			h.ball(Vector3(0,.18,.02),Vector3(.45,.17,.42),duck)
			for i in range(3):
				h.spike(Vector3(0,.16,.03),Vector3(.13*(i-1),.29-.03*i,.24+i*.044),.081,duck)
			h.spike(Vector3(0,.22,.02),Vector3(-.12,.34,.12),.085,duck)
			for x in [-.05,.05]: h.spike(Vector3(x,-.08,-.32),Vector3(x,-.17,-.33),.02,TOOTH)
			s.make_arms(Vector3(.38,.82,0),.26,.07,duck,duck,1.1);s.make_legs(Vector3(.13,.3,0),.18,.06,c("ff8a2b"),c("ff8a2b"))
			s.orb(Vector3(0,.688,0),.314,null,true)
		"hero_sweet_potato":
			var spud=c("c97a42")
			b.ball(Vector3(0,1.08,0),Vector3(.8,.5,.7),spud);b.ball(Vector3(0,.34,0),Vector3(.66,.22,.6),spud)
			for q in [Vector3(.36,.9,.1),Vector3(-.38,.7,.12),Vector3(.3,.45,.15)]: b.ball(q,Vector3.ONE*.24,spud)
			b.ball(Vector3(0,1.36,0),Vector3(.64,.3,.62),c("5a7a3a"));b.ring(Vector3(0,1.26,0),.33,.05,c("44602a"))
			for x in [-.4,.42]: b.spike(Vector3(x,1.1,0),Vector3(x*1.35,1.25,0),.04,c("6bd63a"))
			var h=s.make_head(Vector3(0,1.1,-.3))
			face(h,Vector3.ZERO,.08,Color(0,0,0,0),.22,4);h.box(Vector3(0,.14,0),Vector3(.34,.05,.05),INK)
			s.make_arms(Vector3(.4,.95,0),.32,.07,spud,spud);s.make_legs(Vector3(.16,.3,0),.2,.08,spud,c("3a2a1a"))
			s.orb(Vector3(0,.68,0),.38,null,true)
		"hero_marble_bust_01":
			var marble=c("eeeef4")
			b.box(Vector3(0,.28,0),Vector3(.7,.12,.7),c("c8c8d6"));b.can(Vector3(0,.32,0),Vector3(0,.36,0),.3,c("d8d8e0"));b.can(Vector3(0,.74,0),Vector3(0,.78,0),.3,c("d8d8e0"))
			for a in range(3): b.rod(Vector3(cos(a*TAU/3+.5)*.28,.36,sin(a*TAU/3+.5)*.28),Vector3(cos(a*TAU/3+.5)*.28,.74,sin(a*TAU/3+.5)*.28),.03,c("c8c8d6"))
			b.ball(Vector3(0,.92,0),Vector3(.75,.3,.45),marble)
			for i in range(7): b.ball(Vector3(-.24+i*.08,.99-absf(i-3)*.015,-.2),Vector3.ONE*.06,c("ffffff"))
			var h=s.make_head(Vector3(0,1.25,0))
			h.ball(Vector3.ZERO,Vector3(.42,.48,.42),marble);h.ball(Vector3(0,.2,.08),Vector3(.42,.26,.4),c("c8c8d6"));h.ball(Vector3(0,.3,.2),Vector3.ONE*.2,c("c8c8d6"))
			for x in [-.09,.09]:
				h.ring(Vector3(x,.03,-.2),.07,.025,INK,Vector3(PI*.5,0,0));h.eye(Vector3(x,.03,-.19),.045)
			h.grin(Vector3(0,-.12,-.19),.16,.05,0,false)
			s.make_arms(Vector3(.36,.92,0),.34,.06,marble,marble);s.make_legs(Vector3(.15,.28,0),.22,.07,c("c8c8d6"),c("8a8a9a"))
			s.orb(Vector3(0,.55,0),.27,null,true)
		"hero_street_rat":
			# On all fours like a real rat (user, November 2): a long low body, four
			# paws in a diagonal trot, and a long bare tail (no hitbox). The weapons
			# ride on shoulder mounts.
			var fur=c("a89ac9");var pink=c("ff9ec7")
			b.ball(Vector3(0,.62,-.3),Vector3(.5,.46,.5),fur);b.ball(Vector3(0,.51,.36),Vector3(.56,.32,.58),fur)
			b.ball(Vector3(0,.66,-.3),Vector3(.46,.36,.36),c("ffffff"));b.spike(Vector3(0,.56,-.52),Vector3(0,.4,-.56),.05,c("ff3b3b"))
			var tail=s.joint("Tail",s.body,Vector3(0,.512,.62));var tp=s.paint(tail,"TailPaint");var last=Vector3.ZERO
			for k in range(7):
				var next_point=Vector3(sin(k*.8)*.1,.07*k-.012*k*k,.2*(k+1));tp.rod(last,next_point,.04-.004*k,pink);last=next_point
			var h=s.make_head(Vector3(0,.78,-.66))
			h.ball(Vector3.ZERO,Vector3(.4,.36,.42),fur);h.ball(Vector3(0,-.06,-.25),Vector3(.2,.16,.26),fur);h.ball(Vector3(0,-.03,-.39),Vector3.ONE*.07,pink)
			for x in [-.18,.18]: h.ball(Vector3(x,.2,.04),Vector3(.24,.24,.05),pink)
			h.eye(Vector3(-.09,.07,-.18),.06,Vector3(-.2,0,-1),c("ffd23f"));h.eye(Vector3(.1,.06,-.18),.065,Vector3(.2,0,-1),c("ffd23f"))
			h.ball(Vector3(0,.19,-.06),Vector3(.4,.04,.3),c("2fd38a"));h.box(Vector3(0,-.15,-.34),Vector3(.07,.07,.02),TOOTH)
			# Four legs: front left, front right, back right, back left, so the
			# alternating swing makes a diagonal trot.
			var paws=[Vector3(-.17,.48,-.36),Vector3(.17,.48,-.36),Vector3(.18,.48,.42),Vector3(-.18,.48,.42)]
			for k in range(4):
				var leg=s.joint(["LegL","LegR","LegR2","LegL2"][k],s.root,paws[k]);s.legs.append(leg)
				var lm=s.paint(leg,"LegPaint"+str(k));lm.rod(Vector3.ZERO,Vector3(0,-.4,-.03),.06,fur);lm.ball(Vector3(0,-.44,-.08),Vector3(.13,.07,.17),pink)
			for k in range(2):
				var side=-1.0 if k==0 else 1.0
				var mount=s.joint("ArmL" if k==0 else "ArmR",s.body,Vector3(side*.3,.9,-.18));s.arms.append(mount)
				s.paint(mount,"MountPaint"+str(k)).can(Vector3(0,-.06,0),Vector3(0,.02,0),.07,c("6b5a8a"))
				s.joint("HandSocket"+str(k+1),mount,Vector3(0,.0,-.12))
			s.orb(Vector3(0,.763,.13),.291,null,true)
		"hero_hamburger_buns":
			b.ball(Vector3(0,.42,0),Vector3(.85,.3,.85),c("e8a24a"));b.ring(Vector3(0,.55,0),.36,.06,c("6bd63a"))
			b.ball(Vector3(0,1.08,0),Vector3(.9,.55,.9),c("f0b45a"));b.spots(Vector3(0,1.08,0),Vector3(.45,.27,.45),c("fff8e0"),12,.06,306)
			b.box(Vector3(0,.88,0),Vector3(.8,.03,.8),c("ffd23f"),CartoonMesh.BODY,Vector3(0,.4,0))
			var h=s.make_head(Vector3(0,1.1,-.38))
			h.eye(Vector3(-.12,.05,0),.09);h.eye(Vector3(.12,.07,0),.08,Vector3(.3,0,-1))
			for x in [-.08,.08]: h.ball(Vector3(x,-.07,-.02),Vector3(.14,.06,.06),c("6b3a1a"),CartoonMesh.BODY,0.0,Vector2(0,1),false,Vector3(0,0,-x*4))
			h.grin(Vector3(0,-.18,.02),.3,.08,5,false)
			for i in range(3): h.spike(Vector3(0,.25,.35+i*.08),Vector3(-.05+i*.05,.55,.45+i*.1),.06,c("ff3b3b"))
			s.make_arms(Vector3(.45,.8,0),.3,.06,c("f0b45a"),c("ffffff"));s.make_legs(Vector3(.15,.32,0),.2,.065,c("f0b45a"),c("6b3a1a"))
			s.orb(Vector3(0,.72,0),.34,null,true)
		"hero_florist":
			var skin=c("ffcfa8")
			b.spike(Vector3(0,.36,0),Vector3(0,.72,0),.33,c("ff7ad9"));b.ball(Vector3(0,1.12,0),Vector3(.5,.14,.4),c("ff7ad9"))
			var h=s.make_head(Vector3(0,1.3,0))
			h.ball(Vector3.ZERO,Vector3(.36,.4,.36),skin);face(h,Vector3(0,.02,-.17),.055,c("2b8a3a"),.12,0)
			var petals=[c("ff3b6b"),c("ffd23f"),c("6b9bff"),c("ff8a2b"),c("c97aff"),c("ffffff")]
			for i in range(6):
				var a=i*TAU/6;var p=Vector3(cos(a)*.17,.2,sin(a)*.15+.03)
				h.ball(p,Vector3.ONE*.14,petals[i]);h.ball(p+Vector3(0,.04,0),Vector3.ONE*.05,c("ffe14a"))
			s.make_arms(Vector3(.28,1.02,0),.38,.05,skin,skin);s.make_legs(Vector3(.08,.4,0),.33,.045,skin,c("6b3bb0"))
			s.orb(Vector3(0,.88,0),.25,null,true)
		"hero_teapot":
			var china=c("8fd6ff")
			b.ball(Vector3(0,1.02,0),Vector3(.5,.16,.5),china);b.ball(Vector3(0,1.12,0),Vector3.ONE*.1,c("ffd23f"))
			b.ring(Vector3(0,1.1,0),.18,.08,c("ffd23f"))
			for i in range(5): var a=i*TAU/5;b.spike(Vector3(cos(a)*.17,1.12,sin(a)*.17),Vector3(cos(a)*.17,1.27,sin(a)*.17),.04,c("ffd23f"))
			b.ball(Vector3(0,.3,0),Vector3(.55,.14,.5),china);b.ring(Vector3(0,.355,0),.31,.06,china)
			b.rod(Vector3(.36,.6,-.1),Vector3(.62,.85,-.3),.07,china);b.ring(Vector3(-.44,.7,0),.17,.06,china,Vector3(PI*.5,0,0))
			var h=s.make_head(Vector3(0,.82,-.34))
			face(h,Vector3.ZERO,.075,c("6b3bff"),.13,0)
			s.make_arms(Vector3(.4,.7,0),.25,.055,china,c("ffffff"));s.make_legs(Vector3(.16,.28,0),.18,.06,china,c("2a3a8a"))
			s.orb(Vector3(0,.65,0),.39,null,true)
		"hero_octopus":
			# Eight tentacles and nothing human (user, November 2): two curl up to
			# hold the weapons, four walk, two wave behind.
			var skin=c("ff8a2b");var sucker=c("ffd0a8")
			b.ball(Vector3(0,.6,0),Vector3(.62,.18,.58),skin)
			var h=s.make_head(Vector3(0,1.42,0))
			h.ball(Vector3(0,-.02,0),Vector3(.6,.2,.5),c("2a3a8a"));h.box(Vector3(0,-.08,-.2),Vector3(.7,.04,.25),c("1a2a6a"));h.ball(Vector3(0,.02,-.25),Vector3(.1,.08,.04),c("ffd23f"))
			b.eye(Vector3(.14,1.08,-.38),.1,Vector3.FORWARD,c("2adfff"));b.ball(Vector3(-.14,1.08,-.4),Vector3(.18,.16,.05),INK);b.box(Vector3(0,1.16,-.36),Vector3(.7,.025,.03),INK)
			b.grin(Vector3(0,.86,-.38),.24,.08,4,false)
			var walkers=[PI*1.25,PI*1.75,PI*.25,PI*.75]
			for k in range(4):
				var a=walkers[k];var out=Vector3(cos(a),0,sin(a))
				var leg=s.joint(["LegL","LegR","LegR2","LegL2"][k],s.root,out*.22+Vector3(0,.58,0));s.legs.append(leg)
				var lm=s.paint(leg,"LegPaint"+str(k))
				var prev=Vector3.ZERO
				for seg in range(1,11):
					var t=float(seg)/10.0;var at=out*(.22*t+.42*t*t)-Vector3(0,.56*minf(1.0,t*1.4),0)+Vector3(0,.1*maxf(0.0,t-.75)*4.0,0)
					lm.rod(prev,at,.15-.11*t,skin);if seg%2==0: lm.ball(at-Vector3(0,.05-.03*t,0),Vector3.ONE*(.05-.025*t),sucker)
					prev=at
			for k in range(2):
				var a=PI*(.4+.2*k);var wave=s.joint("Tentacle"+str(k),s.body,Vector3(cos(a)*.24,.62,sin(a)*.24));var wm=s.paint(wave,"TentaclePaint"+str(k))
				var wprev=Vector3.ZERO
				for seg in range(1,9):
					var t=float(seg)/8.0;var at=Vector3(cos(a)*.3*t,-.25*t+.35*t*t,sin(a)*.5*t);wm.rod(wprev,at,.13-.09*t,skin);wprev=at
			for k in range(2):
				var side=-1.0 if k==0 else 1.0
				var arm=s.joint("ArmL" if k==0 else "ArmR",s.body,Vector3(side*.36,.82,0));s.arms.append(arm);var am=s.paint(arm,"ArmPaint"+str(k))
				var aprev=Vector3.ZERO
				for seg in range(1,9):
					var t=float(seg)/8.0;var at=Vector3(side*(.14*t-.12*t*t),-.36*t,-.08*t*t);am.rod(aprev,at,.12-.06*t,skin);aprev=at
				am.ball(aprev,Vector3.ONE*.07,sucker)
				s.joint("HandSocket"+str(k+1),arm,Vector3(side*.02,-.38,-.1))
			s.orb(Vector3(0,1.0,0),.42,null,true)
		"hero_astronaut":
			var suit=c("f4f6ff");var trim=c("ff9a3c")
			b.ball(Vector3(0,.42,0),Vector3(.6,.22,.5),suit);b.ball(Vector3(0,1.02,0),Vector3(.68,.2,.5),suit);b.ring(Vector3(0,.43,0),.31,.06,trim)
			var h=s.make_head(Vector3(0,1.3,0))
			h.ball(Vector3.ZERO,Vector3(.5,.48,.5),c("9fe9ff"));h.ring(Vector3(0,0,-.2),.2,.05,trim,Vector3(PI*.5,0,0))
			face(h,Vector3(0,.02,-.24),.07,c("3b2bff"),.14,4);h.antenna(Vector3(.12,.22,0),Vector3(.18,.42,0),.04,suit,c("ff3b3b"))
			s.make_arms(Vector3(.4,.95,0),.34,.09,suit,trim);s.make_legs(Vector3(.15,.38,0),.28,.09,suit,trim)
			s.orb(Vector3(0,.72,0),.33,null,true)
		"hero_cactus":
			# Prickle Rick (user, November 2): a big curved pickle, no arms or legs.
			# Built standing (HeroRules.lie turns him onto his side, curve up), with a
			# bumpy skin, a few spines, a darker stripe and the face near the top.
			var green=c("5fae3a");var dark=c("3f7f26");var bump=c("78c24a")
			# Leave an open midsection between the two ends of the peel.
			b.ball(Vector3(.09,1.22,0),Vector3(.59,.87,.56),green)
			b.ball(Vector3(.035,.36,0),Vector3(.55,.72,.53),green)
			for side in [-1,1]: b.ball(Vector3(.07+side*.238,.78,0),Vector3(.16,.88,.33),dark)
			var spine=[]
			for k in range(19):
				var t=float(k)/18.0
				spine.append([Vector3(.06,.82,0)+Vector3(0,(t-.5)*1.5,0),.31*sqrt(maxf(.05,1.0-pow((t-.5)*2.0*.92,2.0)))])
			for k in range(2,17,2):
				if k>=6 and k<=10: continue
				var r=float(spine[k][1]);var at: Vector3=spine[k][0]
				for m in range(5):
					var a=float(m)*1.26+float(k)*.7;var d=Vector3(cos(a),0,sin(a))
					if d.z<-.55: continue
					b.ball(at+d*r*.97+Vector3(0,fmod(m*.05,.1),0),Vector3(.1,.12,.1),bump)
					if (m+k)%3==0: b.spike(at+d*r*.98,at+d*(r+.1)+Vector3(0,.02,0),.012,c("fff1cf"))
			var h=s.make_head(Vector3(.1,1.14,-.25))
			h.eye(Vector3(-.09,.04,0),.075,Vector3(-.1,0,-1),c("ffd23f"));h.eye(Vector3(.1,.06,0),.06,Vector3(.3,0,-1),c("ffd23f"))
			h.box(Vector3(-.09,.15,-.01),Vector3(.14,.03,.03),c("2a4a1a"),CartoonMesh.BODY,Vector3(0,0,-.25));h.box(Vector3(.1,.15,-.01),Vector3(.12,.03,.03),c("2a4a1a"),CartoonMesh.BODY,Vector3(0,0,.3))
			h.grin(Vector3(0,-.1,0),.2,.06,4,false)
			s.orb(Vector3(.1,.74,0),.29,null,true)
		"hero_book":
			var cover=c("c0392b")
			for side in [-1.0,1.0]: b.box(Vector3(side*.33,.8,.02),Vector3(.05,.86,.62),cover,CartoonMesh.BODY,Vector3(0,side*.3,0))
			for y in [.44,1.16]: b.box(Vector3(0,y,.27),Vector3(.62,.14,.08),c("fffaf0"))
			b.box(Vector3(0,1.24,.0),Vector3(.62,.04,.4),cover)
			b.rod(Vector3(.05,1.25,0),Vector3(.05,1.32,0),.1,c("8fe04a"))
			var h=s.make_head(Vector3(.05,1.42,0))
			h.ball(Vector3.ZERO,Vector3.ONE*.3,c("8fe04a"))
			for x in [-.07,.07]: h.ring(Vector3(x,.03,-.14),.055,.02,INK,Vector3(PI*.5,0,0));h.eye(Vector3(x,.03,-.13),.04)
			h.grin(Vector3(0,-.07,-.13),.12,.04,0,false)
			s.make_arms(Vector3(.4,.95,0),.3,.05,cover,c("ffffff"));s.make_legs(Vector3(.15,.38,0),.25,.05,cover,c("2a2340"))
			s.orb(Vector3(0,.8,0),.32,null,true)
		"hero_snail":
			var slug=c("ffd23f")
			b.rod(Vector3(0,.22,-.3),Vector3(0,.22,.4),.2,slug);b.rod(Vector3(0,.22,-.3),Vector3(0,.75,-.36),.16,slug)
			b.ring(Vector3(0,.7,.2),.38,.07,c("1f4ac0"),Vector3(0,0,PI*.5))
			for i in range(3): b.spike(Vector3(-.38,.6+i*.1,.2),Vector3(-.38,.65+i*.1,.5),.05,c("ff5a1f"))
			for x in [-.12,.12]: b.can(Vector3(x,.9,.5),Vector3(x,1.05,.62),.05,c("c0c0c8"))
			var h=s.make_head(Vector3(0,.95,-.38))
			h.ball(Vector3.ZERO,Vector3(.4,.38,.4),c("ff3b3b"));h.box(Vector3(0,.0,-.19),Vector3(.3,.12,.04),c("9fe9ff"))
			h.eye(Vector3(-.07,.0,-.2),.045);h.eye(Vector3(.07,0,-.2),.04)
			h.stalk_eye(Vector3(-.08,.18,0),Vector3(-.13,.38,-.03),.06,slug,Vector3.FORWARD,Color(0,0,0,0),.2)
			s.make_arms(Vector3(.17,.65,-.36),.22,.045,slug,slug)
			s.orb(Vector3(0,.7,.2),.37,null,true)
		"hero_bee":
			var yellow=c("ffd23f")
			for y in [.503,1.057]: b.ring(Vector3(0,y,0),.25,.057,INK)
			b.ball(Vector3(0,1.1,0),Vector3(.45,.14,.4),yellow);b.ball(Vector3(0,.46,0),Vector3(.42,.14,.38),yellow)
			b.spike(Vector3(0,.7,.32),Vector3(0,.62,.58),.06,INK)
			for i in range(2):
				var side=-1.0 if i==0 else 1.0;var wing=s.joint("Wing"+str(i),s.body,Vector3(side*.15,1.05,.25))
				s.paint(wing,"WingPaint"+str(i)).ball(Vector3(side*.25,.08,0),Vector3(.5,.06,.3),c("dff4ff"),CartoonMesh.BODY,0.0,Vector2(0,1),false,Vector3(0,0,side*.3))
			var h=s.make_head(Vector3(0,1.32,-.04))
			h.ball(Vector3.ZERO,Vector3.ONE*.42,yellow)
			for x in [-.1,.1]: h.ball(Vector3(x,.04,-.19),Vector3(.17,.11,.06),c("2a2340"))
			h.box(Vector3(0,.05,-.2),Vector3(.08,.02,.02),c("ffd23f"));h.grin(Vector3(0,-.1,-.19),.15,.05,4,false)
			h.antenna(Vector3(-.08,.19,0),Vector3(-.15,.37,-.05),.035,INK,c("ff8a2b"));h.antenna(Vector3(.08,.19,0),Vector3(.15,.37,-.05),.035,INK,c("ff8a2b"))
			s.make_arms(Vector3(.36,.9,0),.3,.05,INK,INK);s.make_legs(Vector3(.13,.42,0),.32,.045,INK,c("ffffff"))
			s.orb(Vector3(0,.78,0),.34,null,true)
		"hero_sushi":
			var rice=c("fffaf0")
			b.can(Vector3(0,.32,0),Vector3(0,.42,0),.36,rice);b.can(Vector3(0,.96,0),Vector3(0,1.04,0),.36,rice);b.ring(Vector3(0,.415,0),.37,.08,c("1f3a2a"))
			b.ball(Vector3(0,1.08,0),Vector3(.72,.2,.72),c("ff8a5a"))
			for i in range(3): b.box(Vector3(-.2+i*.2,1.15,0),Vector3(.05,.02,.6),c("ffd0b0"),CartoonMesh.BODY,Vector3(0,.5,0))
			var h=s.make_head(Vector3(0,.98,-.38))
			h.box(Vector3(0,.1,.02),Vector3(.6,.05,.05),c("ff3b3b"));h.spike(Vector3(.28,.1,.05),Vector3(.45,.02,.2),.03,c("ff3b3b"))
			for x in [-.08,.08]: h.eye(Vector3(x,0,0),.05);h.box(Vector3(x,.05,-.02),Vector3(.1,.025,.03),INK,CartoonMesh.BODY,Vector3(0,0,x*4))
			s.make_arms(Vector3(.4,.75,0),.3,.055,rice,rice);s.make_legs(Vector3(.15,.33,0),.23,.06,rice,c("1f3a2a"))
			s.orb(Vector3(0,.68,0),.35,null,true)
		"hero_mushroom":
			var stem=c("f3e3c3")
			b.ball(Vector3(0,1.05,0),Vector3(.9,.4,.9),c("ff3b4a"));b.spots(Vector3(0,1.05,0),Vector3(.45,.2,.45),c("ffffff"),7,.12,316)
			b.can(Vector3(0,1.2,0),Vector3(0,1.42,0),.2,c("ffffff"));b.ball(Vector3(0,1.5,0),Vector3(.42,.3,.4),c("ffffff"))
			b.ball(Vector3(0,.3,0),Vector3(.45,.14,.42),stem)
			var h=s.make_head(Vector3(0,.95,-.36))
			h.eye(Vector3(-.09,.03,0),.06);h.eye(Vector3(.09,.03,0),.055)
			for side in [-1.0,1.0]: h.ball(Vector3(side*.07,-.06,-.02),Vector3(.15,.06,.06),c("6b3a1a"),CartoonMesh.BODY,0.0,Vector2(0,1),false,Vector3(0,0,side*.4))
			s.make_arms(Vector3(.3,.65,0),.28,.055,stem,c("ffffff"));s.make_legs(Vector3(.12,.28,0),.2,.06,stem,c("2a2340"))
			s.orb(Vector3(0,.6,0),.3,null,true)
		"hero_clock":
			b.ring(Vector3(0,.85,0),.38,.12,c("ff9a3c"),Vector3(PI*.5,0,0))
			b.box(Vector3(.04,.92,-.4),Vector3(.03,.2,.01),INK,CartoonMesh.BODY,Vector3(0,0,-.5));b.box(Vector3(-.05,.86,-.4),Vector3(.03,.14,.01),INK,CartoonMesh.BODY,Vector3(0,0,1.1))
			for x in [-.24,.24]: b.ball(Vector3(x,1.28,0),Vector3.ONE*.25,c("ffd23f"))
			b.spike(Vector3(0,1.2,0),Vector3(.3,1.62,.1),.2,c("5b6bff"));b.ball(Vector3(.32,1.64,.1),Vector3.ONE*.1,c("ffffff"))
			var h=s.make_head(Vector3(0,1.0,-.38))
			for x in [-.12,.12]: h.eye(Vector3(x,0,0),.06);h.ball(Vector3(x,.035,-.01),Vector3(.14,.06,.08),c("ff9a3c"))
			h.ball(Vector3(0,-.2,0),Vector3(.1,.08,.03),MOUTH)
			s.make_arms(Vector3(.42,.85,0),.3,.05,c("ffd23f"),c("ffffff"));s.make_legs(Vector3(.16,.48,0),.38,.045,INK,c("5b6bff"))
			s.orb(Vector3(0,.85,0),.37,null,true)
		"hero_icecream":
			b.spike(Vector3(0,.92,0),Vector3(0,.25,0),.3,c("e0a85a"))
			b.ball(Vector3(0,1.6,0),Vector3.ONE*.46,c("8fffc9"));b.ball(Vector3(0,1.86,0),Vector3.ONE*.12,c("ff2b3b"))
			b.spots(Vector3(0,1.6,0),Vector3.ONE*.23,c("ffe14a"),8,.05,318,true,false)
			var h=s.make_head(Vector3(0,1.6,-.2))
			for x in [-.08,.08]: h.ball(Vector3(x,.03,0),Vector3(.13,.09,.05),c("2a2340"))
			h.grin(Vector3(0,-.09,.0),.16,.06,5)
			s.make_arms(Vector3(.3,.88,0),.3,.05,c("e0a85a"),c("ffffff"));s.make_legs(Vector3(.08,.3,0),.25,.05,c("e0a85a"),c("ffd23f"))
			s.orb(Vector3(0,1.15,0),.3,null,true)
		"hero_bathtub":
			b.ring(Vector3(0,.95,0),.36,.08,c("e8e8f8"));b.ring(Vector3(0,.32,0),.3,.08,c("e8e8f8"))
			for p in [Vector3(-.22,1.08,.1),Vector3(.25,1.05,.05),Vector3(.15,1.14,.15)]: b.ball(p,Vector3.ONE*.1,c("dff6ff"),CartoonMesh.BODY,0.0,Vector2(0,1),true)
			b.ball(Vector3(.26,1.0,-.12),Vector3(.13,.11,.13),c("ffd23f"))
			var h=s.make_head(Vector3(0,1.18,0))
			h.ball(Vector3.ZERO,Vector3.ONE*.36,c("ffcfa8"));h.ball(Vector3(0,.22,0),Vector3(.56,.16,.23),c("2a3a8a"));h.box(Vector3(0,.2,-.11),Vector3(.54,.03,.02),c("ffd23f"))
			face(h,Vector3(0,.02,-.16),.05,Color(0,0,0,0),0.0)
			for side in [-1.0,1.0]: h.ball(Vector3(side*.055,-.06,-.17),Vector3(.12,.045,.05),c("e0e0e0"),CartoonMesh.BODY,0.0,Vector2(0,1),false,Vector3(0,0,side*.35))
			s.make_arms(Vector3(.42,.85,0),.28,.06,c("ffcfa8"),c("ffffff"));s.make_legs(Vector3(.2,.3,0),.2,.05,c("ffd23f"),c("ffd23f"))
			s.orb(Vector3(0,.64,0),.36,null,true)
		"hero_peacock":
			var blue=c("2f6bff")
			b.ball(Vector3(0,1.0,-.03),Vector3(.4,.14,.36),blue);b.ball(Vector3(0,.5,0),Vector3(.38,.12,.34),blue);b.rod(Vector3(0,1.02,-.05),Vector3(0,1.15,-.08),.09,blue)
			var tail=s.joint("Tail",s.body,Vector3(0,.8,.25));var t=s.paint(tail,"TailPaint")
			for i in range(7):
				var a=-PI*.42+i*PI*.14;var tip=Vector3(sin(a)*.7,cos(a)*.75,.25)
				var root=Vector3(sin(a)*.32,.29*cos(a),-.13)
				t.rod(root,tip,.04,c("2fd38a"));t.ball(tip,Vector3(.22,.28,.06),c("1fae6a"));t.ball(tip+Vector3(0,0,-.03),Vector3.ONE*.1,c("3b2bff"),CartoonMesh.BODY,0.0,Vector2(0,1),true)
			var h=s.make_head(Vector3(0,1.25,-.08))
			h.ball(Vector3.ZERO,Vector3.ONE*.32,blue);h.spike(Vector3(0,-.02,-.15),Vector3(0,-.06,-.3),.05,c("ffb02a"))
			for i in range(3): h.antenna(Vector3((i-1)*.04,.14,0),Vector3((i-1)*.08,.32,.03),.03,blue,c("2fd38a"))
			h.eye(Vector3(-.07,.04,-.13),.045);h.eye(Vector3(.07,.04,-.13),.05);h.ring(Vector3(.07,.04,-.15),.065,.02,c("ffd23f"),Vector3(PI*.5,0,0))
			s.make_arms(Vector3(.32,.85,0),.28,.06,blue,c("2fd38a"));s.make_legs(Vector3(.1,.45,0),.38,.035,c("ffb02a"),c("ffb02a"))
			s.orb(Vector3(0,.75,0),.29,null,true)
		"hero_toaster":
			var chrome=c("c9d6e8")
			b.box(Vector3(0,1.06,0),Vector3(.8,.12,.5),chrome);b.box(Vector3(0,.42,0),Vector3(.8,.1,.5),chrome)
			for x in [-.36,.36]:
				for z in [-.21,.21]: b.box(Vector3(x,.74,z),Vector3(.07,.6,.07),chrome)
			for x in [-.15,.15]: b.box(Vector3(x,1.12,0),Vector3(.24,.02,.12),INK);b.box(Vector3(x,1.25,0),Vector3(.25,.3,.08),c("e0a85a"))
			b.box(Vector3(.42,.9,0),Vector3(.04,.08,.2),c("ff3b3b"))
			for side in [-1.0,1.0]: b.spike(Vector3(0,.98,-.27),Vector3(side*.14,.98,-.27),.05,c("ff3b3b"))
			var h=s.make_head(Vector3(0,1.06,-.26))
			h.eye(Vector3(-.12,0,0),.07,Vector3(-.15,0,-1),c("3b7dff"));h.eye(Vector3(.12,0,0),.06,Vector3(.25,0,-1),c("3b7dff"))
			s.make_arms(Vector3(.42,.85,0),.3,.045,INK,c("ffffff"));s.make_legs(Vector3(.22,.4,0),.35,.045,INK,c("ff3b3b"))
			s.orb(Vector3(0,.74,0),.3,null,true)
		"hero_ninja":
			var cloth=c("2a2340")
			b.ball(Vector3(0,1.12,0),Vector3(.5,.16,.38),cloth);b.ball(Vector3(0,.55,0),Vector3(.42,.16,.34),cloth);b.ring(Vector3(0,.62,0),.2,.06,c("ff3b3b"))
			var h=s.make_head(Vector3(0,1.34,0))
			h.ball(Vector3.ZERO,Vector3.ONE*.38,cloth);h.box(Vector3(0,.02,-.16),Vector3(.28,.09,.04),c("ffcfa8"))
			h.eye(Vector3(-.07,.02,-.18),.04);h.eye(Vector3(.07,.02,-.18),.045)
			h.box(Vector3(0,.11,-.05),Vector3(.4,.05,.3),c("ff3b3b"));h.spike(Vector3(0,.11,.17),Vector3(.1,.04,.44),.03,c("ff3b3b"))
			s.make_arms(Vector3(.3,1.02,0),.38,.06,cloth,cloth);s.make_legs(Vector3(.12,.5,0),.45,.07,cloth,cloth)
			s.orb(Vector3(0,.84,0),.28,null,true)
		"hero_smoker":
			var robe=c("8a7ab0")
			b.spike(Vector3(0,.3,0),Vector3(0,.62,0),.34,robe);b.ball(Vector3(0,1.12,0),Vector3(.55,.16,.42),robe)
			var h=s.make_head(Vector3(0,1.32,0))
			h.ball(Vector3.ZERO,Vector3(.42,.46,.42),c("4a3a6a"));h.ball(Vector3(0,-.02,-.12),Vector3(.3,.32,.2),INK)
			for x in [-.07,.07]: h.ball(Vector3(x,.02,-.21),Vector3(.07,.05,.03),c("ffef5a"),CartoonMesh.BODY,0.0,Vector2(0,1),true)
			h.can(Vector3(0,.22,0),Vector3(0,.5,0),.13,c("3a3a4a"))
			for i in range(3): h.ball(Vector3(.05*i,.6+i*.14,.03*i),Vector3.ONE*(.18+i*.06),c("e8e8f0"),CartoonMesh.STALK,.2*i,Vector2(.5,1))
			s.make_arms(Vector3(.3,1.02,0),.38,.07,robe,c("c9a5ff"));s.make_legs(Vector3(.1,.36,0),.24,.06,robe,INK)
			s.orb(Vector3(0,.86,0),.29,null,true)
		"hero_alcoholic":
			var glass=c("3aa86a")
			b.can(Vector3(0,.96,0),Vector3(0,1.25,0),.1,glass);b.can(Vector3(0,1.25,0),Vector3(0,1.37,0),.11,c("c9a06a"));b.ring(Vector3(0,.96,0),.12,.05,glass)
			b.ring(Vector3(0,.363,0),.29,.095,c("fff3d2"));b.ring(Vector3(0,.363,0),.3,.03,c("ff3b3b"))
			b.ball(Vector3(0,.28,0),Vector3(.5,.12,.48),glass)
			for p in [Vector3(.2,1.32,-.1),Vector3(.3,1.47,-.05)]: b.ball(p,Vector3.ONE*.07,c("dff6ff"),CartoonMesh.STALK,.3,Vector2(1.2,1),true)
			var h=s.make_head(Vector3(0,.88,-.3))
			for x in [-.09,.09]: h.eye(Vector3(x,.0,0),.055,Vector3(x,-.4,-1));h.ball(Vector3(x,.04,-.01),Vector3(.13,.05,.08),glass)
			h.ball(Vector3(0,-.07,-.04),Vector3.ONE*.08,c("ff3b3b"))
			s.make_arms(Vector3(.36,.75,0),.3,.05,glass,glass);s.make_legs(Vector3(.14,.3,0),.22,.055,glass,INK)
			s.orb(Vector3(0,.62,0),.35,null,true)
		"hero_mole":
			# Digby Mole: a velvet-grey miner with a pink star nose, a hard hat with a
			# lamp, tiny round glasses, buck teeth and huge pink digging paws. His round
			# belly is the orb, with a tool belt under it.
			var fur=c("6a5a6e");var pink=c("ff9cb8");var hat=c("ffc21f")
			b.ball(Vector3(0,.3,0),Vector3(.74,.3,.64),fur);b.ball(Vector3(0,1.0,0),Vector3(.8,.3,.68),fur)
			b.ring(Vector3(0,.36,0),.37,.06,c("7a4a24"));b.box(Vector3(.22,.36,-.3),Vector3(.12,.12,.06),c("c9c9d4"))
			var h=s.make_head(Vector3(0,1.18,-.04))
			h.ball(Vector3.ZERO,Vector3(.6,.52,.58),fur);h.ball(Vector3(0,-.04,-.24),Vector3(.3,.22,.24),c("8a7a8e"))
			# The star nose: a pink button ringed with little fleshy rays.
			h.ball(Vector3(0,-.02,-.38),Vector3.ONE*.1,pink)
			for i in range(10):
				var a=float(i)/10.0*TAU;var ray=Vector3(cos(a),sin(a),0)
				h.spike(Vector3(0,-.02,-.37)+ray*.04,Vector3(0,-.02,-.4)+ray*.13,.022,pink)
			for x in [-.12,.12]:
				h.ring(Vector3(x,.1,-.25),.065,.014,INK,Vector3(PI*.5,0,0));h.eye(Vector3(x,.1,-.24),.032)
			h.box(Vector3(0,.1,-.27),Vector3(.1,.014,.014),INK)
			for x in [-.035,.035]: h.box(Vector3(x,-.17,-.3),Vector3(.06,.09,.03),TOOTH)
			# Hard hat with a glowing lamp.
			h.ball(Vector3(0,.2,0),Vector3(.62,.34,.6),hat);h.ring(Vector3(0,.16,0),.32,.035,c("e0a010"))
			h.can(Vector3(0,.26,-.27),Vector3(0,.26,-.33),.07,c("c9c9d4"));h.ball(Vector3(0,.26,-.34),Vector3(.11,.11,.04),c("fff4b0"),CartoonMesh.BODY,0.0,Vector2(0,1),true)
			s.make_arms(Vector3(.38,.88,0),.3,.075,fur,pink,1.7);s.make_legs(Vector3(.16,.3,0),.2,.07,fur,pink)
			s.orb(Vector3(0,.66,0),.35,null,true)
		"hero_clutch":
			# Clutch: a stubby tactical operator. Olive plate vest over a slate suit,
			# a dome helmet with a big orange visor strip, one headset ear cup, a
			# chewed toothpick and knee pads. The orb sits in the vest's chest plate.
			var suit=c("4a5560");var vest=c("6b7a46");var visor=c("ff9a2e")
			b.ball(Vector3(0,.42,0),Vector3(.5,.22,.4),suit);b.ball(Vector3(0,1.0,0),Vector3(.62,.34,.46),vest)
			for side in [-1,1]: b.box(Vector3(side*.247,.72,-.02),Vector3(.095,.34,.4),vest)
			for x in [-.2,.2]: b.box(Vector3(x,.6,-.24),Vector3(.12,.16,.06),c("55613a"))
			b.ring(Vector3(0,.5,0),.27,.045,c("2a2a30"))
			var h=s.make_head(Vector3(0,1.36,0))
			h.ball(Vector3.ZERO,Vector3(.42,.42,.42),c("d9a77a"))
			h.ball(Vector3(0,.1,0),Vector3(.48,.36,.48),suit);h.ring(Vector3(0,.04,0),.24,.03,c("2a2a30"))
			h.box(Vector3(0,.06,-.21),Vector3(.38,.09,.05),visor)
			h.eye(Vector3(-.08,-.06,-.19),.045,Vector3(-.15,0,-1),c("3b7dff"));h.eye(Vector3(.08,-.06,-.19),.035,Vector3(.2,0,-1),c("3b7dff"))
			h.can(Vector3(.22,0,0),Vector3(.27,0,0),.09,c("2a2a30"));h.rod(Vector3(.25,-.05,-.02),Vector3(.12,-.16,-.2),.012,c("2a2a30"))
			h.rod(Vector3(.02,-.15,-.2),Vector3(.12,-.17,-.26),.01,c("e0c08a"))
			s.make_arms(Vector3(.36,1.0,0),.36,.065,suit,c("2a2a30"));s.make_legs(Vector3(.13,.44,0),.4,.075,suit,c("2a2a30"))
			for x in [-.13,.13]: b.ball(Vector3(x,.24,-.08),Vector3(.13,.11,.09),c("2a2a30"))
			s.orb(Vector3(0,.82,-.02),.27,null,true)
		"hero_white-supra":
			var paint_c=c("f4f6ff")
			b.ball(Vector3(0,.45,0),Vector3(.85,.32,1.5),paint_c);b.ring(Vector3(0,.6,.05),.34,.06,paint_c)
			b.box(Vector3(0,.65,.68),Vector3(.8,.05,.2),paint_c)
			for x in [-.3,.3]: b.box(Vector3(x,.565,.68),Vector3(.04,.2,.06),paint_c)
			b.box(Vector3(0,.46,-.1),Vector3(.86,.04,.9),c("ff3b3b"))
			b.eye(Vector3(-.25,.5,-.7),.1,Vector3(-.1,0,-1),c("fff27d"),CartoonMesh.BODY,0.0,Vector2(0,1),true);b.eye(Vector3(.25,.5,-.7),.09,Vector3(.15,0,-1),c("fff27d"),CartoonMesh.BODY,0.0,Vector2(0,1),true)
			b.grin(Vector3(0,.36,-.74),.42,.1,5,false)
			for i in range(4):
				var p=Vector3(-.4 if i%2==0 else .4,.2,-.48 if i<2 else .5);var wheel=s.joint("LegWheel"+str(i),s.root,p)
				var w=s.paint(wheel,"WheelPaint"+str(i));w.can(Vector3(-.08,0,0),Vector3(.08,0,0),.2,INK);w.can(Vector3(-.09,0,0),Vector3(.09,0,0),.1,c("c9d6e8"))
			s.head=s.joint("Head",s.body,Vector3(0,.9,.05))
			s.make_arms(Vector3(.4,.6,-.1),.22,.04,paint_c,c("ffffff"))
			s.orb(Vector3(0,.82,.05),.32,null,true)
	preload("res://scripts/hero_tailor.gd").dress(s,b,asset)
	return s.finish()
