extends CanvasLayer
class_name TitleIntro

# Starwater. The lake, wordmark, sparks and music share a single four-second clock.
const LENGTH=4.0
const FPS=60
const CUE=preload("res://assets/audio/intro/starwater.wav")
const ART=preload("res://shaders/starwater_intro.gdshader")
const LAKE=preload("res://assets/starwater_intro/lake.png")
const TITLE=preload("res://assets/starwater_intro/title.png")
const STILLS=[.44,.95,1.52,2.52]

var game: Node3D
var time=0.
var frame=0
var finished=false
var review=false
var recording=false
var captured=0
var ink=ShaderMaterial.new()
var sound=AudioStreamPlayer.new()
var sparks=Embers.new()

static func play(g: Node3D,review_mode: bool=false) -> TitleIntro:
	var intro=TitleIntro.new()
	intro.game=g
	intro.review=review_mode
	intro.recording=review_mode and OS.get_environment("WILDFORGE_INTRO_FRAMES")=="1"
	g.add_child(intro)
	intro.begin()
	return intro

func begin():
	layer=50
	game.hud.root.visible=false
	game.hud.modal.visible=false
	game.camera_locked=true
	ink.shader=ART
	ink.set_shader_parameter("landing",not recording)
	ink.set_shader_parameter("lake",LAKE)
	ink.set_shader_parameter("title",TITLE)
	ink.set_shader_parameter("light_scale",EffectDetail.flashes)
	var screen=ColorRect.new()
	screen.material=ink
	screen.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(screen)
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(sparks)
	sparks.mouse_filter=Control.MOUSE_FILTER_IGNORE
	sparks.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(sound)
	sound.stream=CUE
	var volume=float(game.sound.settings.sfx)
	sound.volume_db=linear_to_db(maxf(volume,.0001))-10.
	if volume>0 and not recording: sound.play()
	if recording: DirAccess.make_dir_recursive_absolute("user://frames")

func _process(delta: float):
	if finished: return
	time=float(frame)/FPS if recording else time+delta
	if time>=LENGTH:
		finish()
		return
	ink.set_shader_parameter("seconds",time)
	sparks.time=time
	sparks.queue_redraw()
	if review:
		var still=captured<STILLS.size() and time>=STILLS[captured]
		if still or recording: capture(frame,still)
		if not recording and frame>0 and time>=3.65 and time-delta<3.65: capture_dock()
	frame+=1

func capture_dock():
	await RenderingServer.frame_post_draw
	game.get_viewport().get_texture().get_image().save_png("user://intro-dock.png")

func capture(index: int,still: bool):
	await RenderingServer.frame_post_draw
	var image=get_viewport().get_texture().get_image()
	if still:
		captured+=1
		image.save_png("user://intro-%d.png" % captured)
	if recording: image.save_png("user://frames/%04d.png" % index)

func _input(event: InputEvent):
	if finished or review: return
	if (event is InputEventKey or event is InputEventJoypadButton or event is InputEventMouseButton) and event.is_pressed():
		get_viewport().set_input_as_handled()
		finish()

func finish():
	if finished: return
	finished=true
	visible=false
	sound.stop()
	game.camera_locked=false
	game.hud.root.visible=true
	game.hud.start_menu(false,time>=LENGTH)
	if review:
		if not recording:
			await get_tree().create_timer(.6).timeout
			await RenderingServer.frame_post_draw
			game.get_viewport().get_texture().get_image().save_png("user://intro-menu.png")
		var checks={
			"captured":captured==STILLS.size(),
			"duration":time>=LENGTH and time<LENGTH+.25,
			"menu":game.mode=="start" and game.hud.modal.visible,
			"camera_free":not game.camera_locked,
			"cue_length":absf(CUE.get_length()-LENGTH)<.02,
			"no_monster_voice":not game.sound.noggin_voice.playing
		}
		# Exercise the real key path on a second launch.
		var replay=TitleIntro.play(game)
		var key=InputEventKey.new()
		key.keycode=KEY_SPACE
		key.pressed=true
		replay._input(key)
		checks.skip=replay.finished and not replay.sound.playing and game.hud.modal.visible and not game.camera_locked
		print("INTRO_REVIEW "+JSON.stringify({"checks":checks}))
		game.get_tree().quit()
	queue_free()

class Embers extends Control:
	var time=0.
	func _draw():
		if time<1.16 or time>3.6: return
		var rng=RandomNumberGenerator.new()
		rng.seed=407
		var origin=Vector2(950,523)
		draw_set_transform(Vector2.ZERO,0.,size/Vector2(1672,941))
		for i in range(roundi(64*EffectDetail.particles)):
			var age=time-1.16-rng.randf_range(0.,.16)
			var life=rng.randf_range(.4,2.25)
			var v=Vector3(rng.randf_range(-615.,615.),rng.randf_range(-460.,-50.),rng.randf_range(-170.,240.))
			var width=rng.randf_range(.8,2.5)
			if age<0 or age>=life: continue
			# Ballistic embers with drag and a small crosswind, projected at depth.
			var drift=(1.-exp(-1.6*age))/1.6
			var pos=v*drift+Vector3(35.,85.,0.)*(age-drift)
			var scale_at_depth=900./(900.-pos.z)
			var point=origin+Vector2(pos.x,pos.y)*scale_at_depth
			var direction=Vector2(v.x,v.y)*exp(-1.6*age)+Vector2(35.,85.)*(1.-exp(-1.6*age))
			var tail=direction.normalized()*(width+direction.length()*.023)
			var heat=1.-age/life
			var c=Color(1.,.2+heat*.55,.08,heat)
			draw_circle(point,width*3.,Color(1.,.28,.04,.13*heat))
			draw_line(point-tail,point,c,width*scale_at_depth,true)
