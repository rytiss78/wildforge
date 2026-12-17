extends MeshInstance3D
class_name FlameJet

# One mesh per stream. Crossed strips keep the jet legible head-on and from above.
static var fan: ArrayMesh
var source
var weapon_id=""
var age=0.
const LIFE=.32

static func build() -> ArrayMesh:
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for spoke in range(-4,5):
		for vertical in [false,true]:
			for segment in range(12):
				for index in [0,1,2,2,1,3]:
					var u=(segment+(index>>1))/12.
					var v=float(index%2)*2.-1.
					st.set_uv(Vector2(u,v))
					st.add_vertex(Vector3(spoke*.25,1. if vertical else 0.,u))
	return st.commit()

static func emit(g,origin: Vector3,aim: Vector3,reach: float,angle: float,weapon: Dictionary={}):
	if aim.length_squared()<.001: return
	var jet: FlameJet
	var held=not weapon.is_empty() and not weapon.get("turret",false)
	if held:
		for fx in g.effects:
			if fx.node is FlameJet and fx.node.weapon_id==weapon.id:
				jet=fx.node
				fx.life=LIFE
				break
	if jet==null:
		if fan==null: fan=build()
		jet=FlameJet.new()
		jet.mesh=fan
		jet.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var paint=ShaderMaterial.new()
		paint.shader=preload("res://shaders/flame_jet.gdshader")
		jet.material_override=paint
		g.add_child(jet)
		if held:
			jet.source=g.avatar
			jet.weapon_id=weapon.id
		g.effects.append({"node":jet,"life":LIFE,"velocity":Vector3.ZERO,"stationary":true,"ink_fx":true})
	jet.age=0.
	jet.global_position=origin
	jet.look_at(origin+aim)
	jet.extra_cull_margin=reach+2.
	jet.material_override.set_shader_parameter("reach",reach)
	jet.material_override.set_shader_parameter("spread",angle)
	jet.material_override.set_shader_parameter("gold",weapon.get("evolved",false))
	jet.advance(0.)

func advance(delta: float):
	age+=delta
	if is_instance_valid(source): global_position=source.muzzle_position(weapon_id)
	material_override.set_shader_parameter("fade",1.-smoothstep(.15,LIFE,age))
