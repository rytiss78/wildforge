extends RefCounted

# A separate weather stream keeps combat rolls independent of camera direction.
var rng=RandomNumberGenerator.new()
var wait=1.6
var age=1.0
var bolt=MeshInstance3D.new()
var lamp=OmniLight3D.new()
var plasma=ShaderMaterial.new()

func setup(w):
	rng.randomize()
	bolt.name="StormChannel"
	bolt.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	plasma.shader=preload("res://shaders/storm_channel.gdshader")
	bolt.material_override=plasma
	bolt.visible=false
	w.add_child(bolt)
	lamp.light_color=Color("ffde73")
	lamp.omni_range=48
	lamp.light_energy=0
	lamp.shadow_enabled=false
	bolt.add_child(lamp)
	lamp.position=Vector3.UP*5

func strike(g,w,p:Vector3):
	var ahead=-g.camera.global_basis.z
	ahead.y=0
	if ahead.length_squared()<.01: ahead=Vector3.FORWARD
	var target=p+ahead.normalized().rotated(Vector3.UP,rng.randf_range(-.59,.59))*rng.randf_range(31,56)
	target.y=w.height_at(target.x,target.z)
	bolt.position=target
	var channel=CartoonMesh.new()
	var last=Vector3.DOWN
	var drift=rng.randf_range(-.48,.48)
	for i in range(1,43):
		var tip=Vector3(last.x+drift+rng.randf_range(-1.3,1.3),i*1.36,last.z+rng.randf_range(-1,1))
		channel.rod(last,tip,.127,Color.WHITE)
		if i%5==1:
			var fork=tip
			var side=Vector3.RIGHT.rotated(Vector3.UP,rng.randf_range(0,TAU))
			for j in range(8):
				var end=fork+side*rng.randf_range(.26,1.4)+Vector3(rng.randf_range(-.68,.68),rng.randf_range(-1.2,.35),rng.randf_range(-.53,.53))
				channel.rod(fork,end,.073-j*.006,Color.WHITE)
				fork=end
		last=tip
	bolt.mesh=channel.commit()
	age=0
	wait=rng.randf_range(4.2,8.7)
	w.sky_paint.set_shader_parameter("strike_dir",(target+Vector3.UP*18-g.camera.global_position).normalized())

func update(g,w,p:Vector3,delta:float):
	wait-=delta
	age+=delta
	if wait<=0 and not g.underside.active(): strike(g,w,p)
	if age>.55 and not bolt.visible: return
	var pulse=maxf(exp(-age*12),.76*exp(-absf(age-.178)*21)) if age<.55 and not g.underside.active() else 0.
	bolt.visible=pulse>.009
	plasma.set_shader_parameter("strength",pulse)
	lamp.light_energy=22*pulse
	w.sky_paint.set_shader_parameter("discharge",pulse)
	w.art.floor_paint.set_shader_parameter("discharge",pulse)
