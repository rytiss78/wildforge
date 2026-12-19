extends Node3D

# Preview-only stage. All models and transient effects belong to the portrait viewport.
var companion: Pet
var ready_light: OmniLight3D
var clock=0.
var effect_kind=""
var effect: Node3D
var age=0.
var fragments=[]
var motes=[]

func build(hero_id: String):
	var rng=RandomNumberGenerator.new()
	rng.seed=417
	var stone=[Color("23344d"),Color("31465c"),Color("3c5664"),Color("1d2c49")]
	ToonArt.tube(self,stone[0],Vector3(0,-.55,0),1.37,.32,.94)
	ToonArt.tube(self,Color("48765a"),Vector3(0,-.075,0),1.32,1.39,.15)
	for i in range(16):
		var angle=i*TAU/16.
		var out=Vector3(cos(angle),0,sin(angle))
		var height=rng.randf_range(.26,.88)
		var radius=rng.randf_range(1.09,1.22)
		var rock=ToonArt.tube(self,stone[i%4],out*radius-Vector3.UP*(.1+height*.5),.35,.032,height)
		rock.rotation=Vector3(-out.z*.42,angle,out.x*.42)
		var cap=ToonArt.ball(self,Color("48765a").lerp(Color("8daa55"),rng.randf()),out*(radius+.07)-Vector3.UP*.07,Vector3(.58,.20,.53))
		cap.rotation.y=angle
		if i%4==0:
			ToonArt.ball(self,stone[i%3],out*1.19+Vector3.UP*.06,Vector3(.24,.22,.33))
		if i%3==0:
			var crystal=ToonArt.tube(self,Color("51d8d1"),out*1.24-Vector3.UP*.38,.085,.008,.42)
			crystal.rotation=rock.rotation
		for j in range(rng.randi_range(1,4)):
			var offset=out.rotated(Vector3.UP,rng.randf_range(-.15,.15))
			var stalk=rng.randf_range(.09,.27)
			var blade=ToonArt.tube(self,Color("eb984b") if i%3==0 else Color("94be59"),offset*(1.15+.068*j)+Vector3.UP*(stalk*.36),.003,.036,stalk)
			blade.rotation=Vector3(offset.z*.52,angle,-offset.x*.52)
	for i in range(6):
		var a=i*TAU/6.
		var chip=ToonArt.ball(self,stone[i%4],Vector3(cos(a)*1.28,-.85-.15*sin(a*3.5),sin(a)*1.28),Vector3(.13,.19,.16))
		chip.rotation.z=a
	for i in range(roundi(18*EffectDetail.particles)):
		var glint=Pet.ball(.014,Pet.glow_paint(Color("ffda85") if i%3 else Color("84ffed"),.87))
		add_child(glint)
		motes.append(glint)
	var rim=DirectionalLight3D.new()
	rim.rotation_degrees=Vector3(-27,155,0)
	rim.light_color=Color("78eaff")
	rim.light_energy=.78
	add_child(rim)
	ready_light=OmniLight3D.new()
	ready_light.position=Vector3(0,.35,-.65)
	ready_light.light_color=Color("50ffdf")
	ready_light.light_energy=0.
	ready_light.omni_range=2.6
	add_child(ready_light)
	signature(hero_id)

func show_pet(settings: Dictionary):
	var kind=Pet.chosen(settings)
	var stage=Pet.stage_for(Pet.saved_treats(settings,kind))
	set_pet(kind,stage)

func set_pet(kind: String,stage: int):
	if is_instance_valid(companion):
		if companion.kind==kind and companion.stage==stage: return
		companion.queue_free()
	companion=Pet.new()
	companion.kind=kind
	companion.stage=stage
	add_child(companion)
	companion.set_process(false)
	companion.rebuild()
	companion.scale=Vector3.ONE*1.35
	move_pet(0.)

func move_pet(delta: float):
	companion.clock=clock
	companion.position=Vector3(-.96+.12*sin(clock*1.6),1.13+.14*sin(clock*2.),-.36+.1*cos(clock*1.6))
	companion.animate_wisp(delta)

func signature(hero_id: String):
	var trick=HeroTricks.TRICKS[hero_id]
	effect_kind=trick.kind
	var colors={"wrench":"57dadc","duck":"ffca45","grandma":"ff9971","goblin":"ffcb53","florist":"f58abb",
		"octopus":"b67afa","astronaut":"8bedff","snail":"ff8854","bee":"fed049","bathtub":"70c4ff",
		"peacock":"49efbc","ninja":"9d95ff","alcoholic":"f09252","white-supra":"63c8ff","mole":"e8a878","clutch":"fa645f"}
	var dye=Color(trick.get("color",colors.get(hero_id,"ffd976")))
	effect=Node3D.new()
	add_child(effect)
	for i in range(roundi(14*EffectDetail.particles)):
		var part: MeshInstance3D
		match effect_kind:
			"coins":
				part=ToonArt.tube(effect,dye,Vector3.ZERO,.073,.073,.026)
				part.rotation.x=1.3
			"shout","roll","aimlock":
				if i>=3: break
				var ring=TorusMesh.new()
				ring.inner_radius=.92
				ring.outer_radius=1.
				part=ToonArt.part(effect,ring,dye,Vector3.ZERO)
				if effect_kind!="roll": part.rotation.x=PI*.5
			"quake","dig":
				part=ToonArt.ball(effect,dye,Vector3.ZERO,Vector3(.17,.14,.12))
			"bubble","cloud","garden":
				part=ToonArt.ball(effect,dye,Vector3.ZERO,Vector3(.17,.17,.17))
				if effect_kind=="bubble": part.material_override=Pet.glow_paint(dye,.58)
			_:
				part=ToonArt.tube(effect,dye,Vector3.ZERO,.005,.056,.32)
		fragments.append(part.scale)
		place(part,i,0.)

func place(part: MeshInstance3D,i: int,t: float):
	var a=i*2.4
	var out=Vector3(sin(a),0,cos(a))
	var radius=1.34*t*(2.-t)
	var opacity=1.-smoothstep(.45,1.,t)
	part.scale=fragments[i]*maxf(.001,opacity)
	match effect_kind:
		"shout","roll","aimlock":
			var u=clampf((t-.11*i)*1.6,0.,1.)
			if effect_kind=="roll": part.position=Vector3(0,.15,0)
			elif effect_kind=="shout":
				part.position=Vector3(.17+u*1.02,1.18,-.5-.64*u)
				part.rotation.y=-.94
			else: part.position=Vector3(-.72,.88,-.85-u*.4)
			part.scale=Vector3.ONE*maxf(.001,u*(1.52 if effect_kind=="roll" else .33))
			part.visible=u>0. and u<1.
		"quake","dig","coins":
			part.position=out*radius+Vector3.UP*(.08+sin(t*PI)*(.4+i%4*.18+(.8 if effect_kind=="coins" else 0.)))
			part.rotation.z=a+7.*t
		"bubble","cloud","garden":
			part.position=out*(.64+.53*t)+Vector3.UP*(t*(1.+i%5*.28))
			if effect_kind=="garden": part.scale.y*=.4
		_:
			part.position=out*radius+Vector3.UP*(.18+t*(1.+i%4*.3))
			part.rotation=Vector3(out.z,0,-out.x)*(1.12 if effect_kind=="nova" else .22)

func advance(delta: float):
	clock+=delta
	get_parent().position.y=.045*sin(clock*1.55)
	for i in range(motes.size()):
		var u=fposmod(clock*.31+i*.618,1.)
		var a=i*2.4+u*.36
		motes[i].position=Vector3(1.45*cos(a),u*1.72,1.4*sin(a))
		motes[i].scale=Vector3.ONE*maxf(.001,sin(u*PI)*(.78+.36*sin(a+clock*5.)))
	if is_instance_valid(companion): move_pet(delta)
	if not is_instance_valid(effect): return
	age+=delta
	if age>=.95:
		effect.queue_free()
		effect=null
		return
	for part in effect.get_children(): place(part,part.get_index(),age/.95)
