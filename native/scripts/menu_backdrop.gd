extends ColorRect

# Continue the intro clock at its final frame. The standalone film keeps its fade.
var show_title=true
var seconds=TitleIntro.LENGTH

func _ready():
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	var ink=ShaderMaterial.new()
	ink.shader=TitleIntro.ART
	ink.set_shader_parameter("lake",TitleIntro.LAKE)
	ink.set_shader_parameter("title",TitleIntro.TITLE)
	ink.set_shader_parameter("seconds",seconds)
	ink.set_shader_parameter("landing",true)
	ink.set_shader_parameter("show_title",show_title)
	material=ink

func _process(delta: float):
	if not is_visible_in_tree(): return
	seconds+=delta
	material.set_shader_parameter("seconds",seconds)
