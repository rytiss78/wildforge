extends ActorRig
class_name ColossusRig

# A suspended pressure suit. Its entire visor drains with health.
# Keep the existing attack pivots and timed hand poses.
const MODEL_HEIGHT=6.3
const HEIGHT=17.0
const ORB_COLORS=[Color(.98,.025,.08),Color(.25,.7,1.0),Color(1.0,.42,.04)]
const PAINTS=[
	{"skin":"dad5ee","shade":"434067","glow":"db96ff","lip":"171630"},
	{"skin":"aad8ff","shade":"354472","glow":"7dfffb","lip":"10214a"},
	{"skin":"ffd3ad","shade":"784768","glow":"fff27d","lip":"44223c"}]
const HEAD_CENTER=Vector3(0,4.2,0)
const HAND_REST=[Vector3(-3.3,2.2,-1.2),Vector3(3.3,2.2,-1.2)]

static var paint_shader: Shader
static var ink_shader: Shader
static var group_meshes={}

var model=Node3D.new()
var floater=Node3D.new()
var head_node=Node3D.new()
var jaw=Node3D.new()
var portal=Node3D.new()
var hands=[]
var visor=MeshInstance3D.new()
var skins=[]
var parts={}
var paint: ShaderMaterial
var ink: ShaderMaterial
var orb_paint: ShaderMaterial
var orb_fill=1.0
var phase_index=0
var health=1.0
var dead=false
var dead_time=0.0
# Current action: name, its wind-up, active and recovery seconds, time into it.
var action=""
var action_time=0.0
var windup=1.0
var active=.4
var recover=1.0
var exposed=false
var open_after=false
# Seconds left of cracked glass after a successful performance (they flash, open).
var crack_time=0.0
var roar_player=AudioStreamPlayer3D.new()
# The roar sample is mastered very hot (about -4 LUFS) and used to play at a fixed
# -8 dB, ignoring the sound setting: the Red Moon entrance was deafening, about
# 10 dB over anything else in the game (user, November 10). It now follows the
# sound-effects slider and sits level with the loudest weapons and Noggin lines.
const ROAR_DB=-16.0

func setup(model_name: String):
	identity=model_name;skin=Color(PAINTS[0].skin)
	body.free();head.free()
	add_child(model);model.scale=Vector3.ONE*HEIGHT/MODEL_HEIGHT
	model.add_child(floater);floater.add_child(head_node);head_node.position=HEAD_CENTER
	head_node.add_child(jaw);jaw.position=Vector3(0,-1.25,-1.05)
	floater.add_child(portal);portal.position=Vector3(0,1.55,0)
	body=head_node;head=head_node
	if paint_shader==null:
		paint_shader=load("res://shaders/cartoon_creature.gdshader");ink_shader=load("res://shaders/cartoon_creature_outline.gdshader")
	paint=ShaderMaterial.new();paint.shader=paint_shader;ink=ShaderMaterial.new();ink.shader=ink_shader;paint.next_pass=ink
	for material in [paint,ink]: material.set_shader_parameter("size",MODEL_HEIGHT*.4)
	# Strong colours, little glow: the giant must not wash out to white.
	ink.set_shader_parameter("width",.016);paint.set_shader_parameter("self_light",.06);paint.set_shader_parameter("rim_strength",.45)
	batched=paint;hit_material=StandardMaterial3D.new()
	for i in range(2):
		var hand=Node3D.new();hand.position=HAND_REST[i];floater.add_child(hand);hands.append(hand)
	for i in range(3): skins.append(i)
	paint_phase(0)
	var sphere=SphereMesh.new();sphere.radius=2.;sphere.height=4.;sphere.radial_segments=56;sphere.rings=32
	orb_paint=ShaderMaterial.new();orb_paint.shader=preload("res://shaders/galaxy_visor.gdshader")
	orb_paint.set_shader_parameter("sky",preload("res://assets/illustrated/outer-skies.png"))
	orb_paint.set_shader_parameter("liquid_color",ORB_COLORS[0])
	visor.name="GlassCore";visor.mesh=sphere;visor.position=Vector3(0,.1,-.41);visor.scale.z=1.18
	visor.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;visor.material_override=orb_paint;head_node.add_child(visor)
	add_child(roar_player);roar_player.unit_size=40;roar_player.max_distance=220;roar_player.max_db=0;roar_player.volume_db=ROAR_DB
	var roar_sound=load("res://assets/audio/colossus/roar.wav")
	if roar_sound!=null: roar_player.stream=roar_sound

# --- the head's parts, one merged mesh per moving group and phase -------------
static func group(phase: int,name: String) -> ArrayMesh:
	var key=name+str(phase)
	if group_meshes.has(key): return group_meshes[key]
	var p=PAINTS[phase];var m=CartoonMesh.new()
	var skin_c=Color(p.skin);var shade=Color(p.shade);var glow=Color(p.glow);var lip=Color(p.lip)
	match name:
		"head":
			# One continuous visor, with an open inspection port at the back.
			var shell=[Vector2(1.86,-1.37),Vector2(2.07,-1.27),Vector2(2.21,-.51),Vector2(2.17,.37),Vector2(1.78,1.21),Vector2(1.22,1.63),Vector2(1.03,1.57),Vector2(.94,1.47)]
			var centre=Vector3.UP*.1
			for i in range(32):
				var a=Vector3.RIGHT.rotated(Vector3.BACK,i*TAU/32)
				var b=Vector3.RIGHT.rotated(Vector3.BACK,(i+1)*TAU/32)
				for k in range(shell.size()-1):
					var v=shell[k];var w=shell[k+1]
					var panel_color=shade if k in [0,5] or i%8==0 else glow if k==6 else skin_c.darkened(.04*(i%3))
					m.panel(centre+a*v.x+Vector3.BACK*v.y,centre+b*v.x+Vector3.BACK*v.y,centre+b*w.x+Vector3.BACK*w.y,centre+a*w.x+Vector3.BACK*w.y,panel_color,CartoonMesh.BODY,Vector2(0,1),true)
				if i%2==0:
					m.ball(centre+a*1.14+Vector3.BACK*1.62,Vector3.ONE*.085,lip)
					m.ball(centre+a*1.99+Vector3.FORWARD*1.35,Vector3.ONE*.065,glow)
			for k in range(2):
				m.add("ring",Transform3D(Basis(Vector3.RIGHT,PI*.5)*Basis.from_scale(Vector3(4.4-k*.14,.83,4.4-k*.14)),centre+Vector3.FORWARD*(1.29+k*.095)),skin_c if k==0 else shade)
			m.ball(Vector3(0,-2.95,.22),Vector3(5.2,2.1,2.95),lip)
			for i in range(6):
				m.ring(Vector3(0,-1.87-i*.135,0),1.58+.062*i,.11,shade if i%2 else skin_c)
			for side in [-1,1]:
				m.ball(Vector3(side*2.15,-.15,-.18),Vector3(.66,1.55,1.28),shade)
				m.box(Vector3(side*2.19,-.16,-.81),Vector3(.52,1.04,.28),skin_c)
				for k in range(4):
					m.box(Vector3(side*2.21,k*.16-.42,-.97),Vector3(.3,.07,.07),lip)
				m.ball(Vector3(side*2.26,-2.98,.12),Vector3(1.95,1.65,2.18),skin_c)
				m.ring(Vector3(side*1.52,-2.77,-1.06),.52,.13,shade,Vector3(PI*.5,0,0))
				for k in range(13):
					var t=k/12.
					m.ball(Vector3(side*(1.55-t*.94),-2.8-.64*sin(t*PI*.72),-1.08-t*.64),Vector3.ONE*.53,shade if k%2 else lip)
		"jaw":
			m.box(Vector3(0,-.87,-.25),Vector3(1.6,.38,.55),shade)
			for k in range(7):
				m.box(Vector3((k-3)*.2,-.87,-.54),Vector3(.105,.18,.05),glow)
		"hand_l","hand_r":
			var s=-1.0 if name=="hand_l" else 1.0
			m.ball(Vector3.ZERO,Vector3(1.25,.48,1.15),skin_c)
			for f in range(4):
				var root=Vector3(s*(-.36+f*.24),0,-.45);m.rod(root,root+Vector3(s*(-.08+f*.05),-.22,-.75),.12,skin_c);m.ball(root+Vector3(s*(-.08+f*.05),-.24,-.8),Vector3.ONE*.24,shade)
			m.rod(Vector3(-s*.55,0,-.1),Vector3(-s*1.05,-.15,-.45),.14,skin_c)
			m.ring(Vector3(0,.0,.45),.5,.12,glow,Vector3(PI*.5,0,0))
		"portal":
			m.ring(Vector3(0,-1.15,0),2.15,.058,glow)
	group_meshes[key]=m.commit()
	return group_meshes[key]

func piece(parent: Node3D,phase: int,name: String,key: String):
	var node: MeshInstance3D=parts.get(key)
	if node==null:
		node=MeshInstance3D.new();node.material_override=paint;parent.add_child(node);parts[key]=node
	node.mesh=group(phase,name)

func paint_phase(phase: int):
	piece(head_node,phase,"head","head");piece(jaw,phase,"jaw","jaw");piece(portal,phase,"portal","portal")
	for i in range(2):
		piece(hands[i],phase,"hand_l" if i==0 else "hand_r","hand"+str(i))
	skin=Color(PAINTS[phase].skin)

# --- ActorRig interface ------------------------------------------------------
func set_health(fraction: float,_tank: bool=false):
	health=clampf(fraction,0,1)
	if health<=0 and not dead: dead=true;action=""

func set_defense(_armour: float,_shield_value: float,_shield_capacity: float): pass
func statuses(_fire: bool,_poison: bool,_frozen: bool,_blind: bool): pass

func set_phase(index: int):
	phase_index=clampi(index,0,2)
	paint_phase(phase_index)
	orb_paint.set_shader_parameter("liquid_color",ORB_COLORS[phase_index])
	scale=Vector3.ONE*(1.0+phase_index*.05)

# Starts an action; animate() poses it so the blow lands at the end of the wind-up.
func play(name: String,windup_seconds: float,active_seconds: float,recover_seconds: float,open_after_blow: bool=false):
	if dead: return
	action=name;action_time=0.0;windup=maxf(.1,windup_seconds);active=maxf(.05,active_seconds);recover=maxf(.1,recover_seconds);exposed=false;open_after=open_after_blow
	if name=="roar": roar()

func roar():
	if roar_player.stream==null: return
	var sfx=sfx_setting()
	if sfx<=0: return
	roar_player.volume_db=linear_to_db(sfx)+ROAR_DB;roar_player.play()

# The player's sound-effects volume, from the game's RunSound (1.0 outside a game).
func sfx_setting() -> float:
	var node=get_parent()
	while node!=null:
		if "sound" in node and node.sound is RunSound: return float(node.sound.settings.get("sfx",1.0))
		node=node.get_parent()
	return 1.0

# A successful performance makes the visor flash.
func crack(seconds: float):
	crack_time=seconds

# Wind-up 0 -> 1, strike 0 -> 1, then recovery 1 -> 0.
func stages() -> Vector3:
	var t=action_time
	var coil=clampf(t/windup,0,1);var strike=clampf((t-windup)/active,0,1)
	var back=1.0-clampf((t-windup-active)/recover,0,1) if t>windup+active else 1.0
	return Vector3(smoothstep(0,1,coil),smoothstep(0,1,strike),back)

func animate(delta: float,movement: Vector3,_on_floor: bool=true,_slamming: bool=false):
	clock+=delta;hurt=maxf(0,hurt-delta);attack=maxf(0,attack-delta)
	var glide=clampf(Vector2(movement.x,movement.z).length()/3.0,0,1)
	for material in [paint,ink]:
		material.set_shader_parameter("clock",clock);material.set_shader_parameter("moving",0.0);material.set_shader_parameter("hurt",clampf(hurt*3.0,0,.12))
	# Rest pose: the head bobs in the air and leans into its glide; the hands drift.
	model.rotation=Vector3.ZERO;model.position=Vector3.ZERO
	floater.position=Vector3(0,sin(clock*.8)*.18,0);floater.rotation=Vector3(.06*glide,0,sin(clock*.5)*.04)
	head_node.position=HEAD_CENTER;head_node.rotation=Vector3(sin(clock*.7)*.04,sin(clock*.45)*.12,0)
	jaw.rotation=Vector3(.05+sin(clock*1.6)*.05,0,0)
	portal.rotation.y+=delta*.6;portal.scale=Vector3.ONE*(1.0+sin(clock*2.0)*.04)
	for i in range(2):
		var s=-1.0 if i==0 else 1.0
		hands[i].position=HAND_REST[i]+Vector3(0,sin(clock*1.1+i*1.7)*.25,sin(clock*.8+i)*.15)
		hands[i].rotation=Vector3(sin(clock*.9+i)*.1,s*.25,s*sin(clock*1.3)*.1)
	if dead:
		dead_time+=delta
		var fall=smoothstep(0,1,dead_time/2.0)
		floater.position.y=-fall*2.6;floater.rotation.z=fall*.5;jaw.rotation.x=.7*fall
		for i in range(2): hands[i].position.y=lerpf(hands[i].position.y,.3,fall)
		portal.scale=Vector3.ONE*(1.0-fall*.9)
	elif action!="":
		action_time+=delta
		pose(stages())
		exposed=open_after and action_time>windup+active
		if action_time>=windup+active+recover: action="";exposed=false
	crack_time=maxf(0,crack_time-delta)
	if crack_time>0:
		exposed=true
	orb_fill=move_toward(orb_fill,health,delta*.6)
	orb_paint.set_shader_parameter("fill",orb_fill)
	orb_paint.set_shader_parameter("hit",clampf(hurt*4.0+(.35+.25*sin(clock*12.0) if exposed else 0.0),0,1))

# Each action's pose: k.x is the wind-up, k.y the strike, k.z fades back to rest.
func pose(k: Vector3):
	var w=k.x*k.z;var s=k.y*k.z
	match action:
		"sweep":
			# The right hand hauls back, then sweeps across from right to left.
			hands[1].position=HAND_REST[1].lerp(Vector3(4.2,1.4,.6),w).lerp(Vector3(-4.0,.8,-2.6),s)
			hands[1].rotation.z=.6*w-.4*s;head_node.rotation.y=.35*w-.6*s
		"slam","leap":
			# Both hands rise high, then come crashing down in front.
			for i in range(2):
				var side=-1.0 if i==0 else 1.0
				hands[i].position=HAND_REST[i].lerp(Vector3(side*2.2,6.5,-1.5),w).lerp(Vector3(side*1.3,.3,-3.2),s)
			head_node.rotation.x=-.2*w+.3*s
			if action=="leap": floater.position.y+=1.4*w-1.4*s
		"stomp":
			# A head-butt: the whole head rears up, then drops onto the ground.
			floater.position.y+=1.0*w-3.2*s;head_node.rotation.x=-.3*w+.45*s
		"lunge":
			floater.rotation.x=.45*maxf(w,s);floater.position.z=-1.2*s
			for i in range(2): hands[i].position.z=HAND_REST[i].z-2.2*maxf(w,s)
		"breath":
			# Rears back, then the mouth gapes wide.
			head_node.rotation.x=-.3*w+.15*s;jaw.rotation.x=.05+.85*maxf(w*.3,s)
		"tail":
			# The whole head spins round with its hands out like blades.
			model.rotation.y=-TAU*s+.4*w
			for i in range(2): hands[i].position.x=HAND_REST[i].x*(1.0+.5*maxf(w,s))
		"perform":
			# It conducts the show: hands beat time, the head bobs, the mouth sings.
			var beat=maxf(w,s)
			for i in range(2):
				var side=-1.0 if i==0 else 1.0
				hands[i].position=HAND_REST[i].lerp(Vector3(side*2.6,3.6+sin(action_time*4.83+i*PI)*1.2,-2.2),beat)
				hands[i].rotation.z=side*sin(action_time*4.83)*.4*beat
			floater.position.y+=absf(sin(action_time*4.83))*.35*beat
			head_node.rotation.z=sin(action_time*2.4)*.12*beat
			jaw.rotation.x=.08+(.3+.25*sin(action_time*9.66))*beat
		"roar":
			jaw.rotation.x=.05+.9*maxf(w,s);head_node.rotation.z=sin(clock*30.0)*.06*maxf(w,s)
			for i in range(2): hands[i].position.y=HAND_REST[i].y+2.0*maxf(w,s)
	if action in ["sweep","slam","stomp","roar"]: jaw.rotation.x=maxf(jaw.rotation.x,.05+.45*s)
