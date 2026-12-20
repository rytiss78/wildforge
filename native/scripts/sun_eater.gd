extends ActorRig

# Contact-only Eclipse enemy. The body keeps ordinary weapon, status and
# collision handling. All wheels in the world share one instanced draw.
const INITIAL_CAPACITY=128
var travel:=Color(0,0,0,0)
var last_update:=0.
var radius:=.8
var roll:=0.
var tint:=Color.WHITE
var batch: MultiMeshInstance3D
var slot: int=-1
var last_point:=Vector3.INF

func _init():
	head.free()
	body.free()

func setup_wheel(g,height: float):
	radius=height*.5
	if not g.has_meta("wheel_batch"):
		batch=Batch.new()
		batch.physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
		batch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		batch.multimesh=MultiMesh.new()
		batch.multimesh.transform_format=MultiMesh.TRANSFORM_3D
		batch.multimesh.use_colors=true
		batch.multimesh.use_custom_data=true
		batch.multimesh.mesh=wheel_mesh()
		batch.paint=batch.multimesh.mesh.surface_get_material(0)
		batch.multimesh.instance_count=INITIAL_CAPACITY
		batch.multimesh.visible_instance_count=0
		g.add_child(batch)
		g.set_meta("wheel_batch",batch)
	batch=g.get_meta("wheel_batch")

func _ready():
	set_process(false)
	slot=batch.wheels.size()
	batch.wheels.append(self)
	if slot>=batch.multimesh.instance_count:
		batch.multimesh.instance_count*=2
		for wheel in batch.wheels: wheel.draw_pose();wheel.draw_color()
	batch.multimesh.visible_instance_count=slot+1
	draw_pose()
	draw_color()

func _exit_tree():
	if not is_instance_valid(batch) or slot<0: return
	var tail=batch.wheels.pop_back()
	if tail!=self:
		batch.wheels[slot]=tail
		tail.slot=slot
		tail.draw_pose()
		tail.draw_color()
	batch.multimesh.visible_instance_count=batch.wheels.size()
	slot=-1

func draw_pose():
	var actor: Node3D=get_parent()
	var orientation=actor.basis*Basis(Vector3.UP,.75)*Basis(Vector3.BACK,-roll)
	var pose=Transform3D(orientation.scaled(Vector3.ONE*radius),actor.position+actor.basis.y*radius)
	batch.multimesh.set_instance_transform(slot,pose)
	batch.multimesh.set_instance_custom_data(slot,travel)

func draw_color():
	var color=tint
	color.a=smoothstep(.02,.08,flash_time)*EffectDetail.flashes*.5
	batch.multimesh.set_instance_color(slot,color)

# A rolling swarm uses the height field on open terrain. Return to the regular
# movement code for walls, knock-ups and spell pulls.
# Many wheels share the same few metres under a pull. One world query
# covers their short sweeps for this tick. Any solid or saturated result
# falls back to the exact ray, including on ledges and around scenery.
static func clear_sweep(g,p: Vector3,end: Vector3) -> bool:
	var key=Vector3i((p/5.).floor())
	var center=Vector3(key)*5.+Vector3.ONE*2.5
	if end.distance_squared_to(center)>36.: return false
	if g.swarm_clear.has(key): return g.swarm_clear[key]
	if g.swarm_probe==null:
		var sphere=SphereShape3D.new()
		sphere.radius=6.1
		g.swarm_probe=PhysicsShapeQueryParameters3D.new()
		g.swarm_probe.shape=sphere
		g.swarm_probe.collision_mask=1
	g.swarm_probe.transform=Transform3D(Basis.IDENTITY,center)
	var hits=g.get_world_3d().direct_space_state.intersect_shape(g.swarm_probe,12)
	var clear=hits.size()<12
	for hit in hits:
		if not hit.collider.has_meta("terrain"):
			clear=false
			break
	g.swarm_clear[key]=clear
	return clear

static func roll_ground(g,enemy: Dictionary,target: Vector3,dt: float) -> bool:
	var actor: CharacterBody3D=enemy.node
	var p=actor.position
	if enemy.get("surface_attached",false) or enemy.get("bubble",0)>0 or enemy.blind>0 or enemy.get("slip_until",0)>g.realm_time: return false
	var toward=target-p
	if absf(toward.y)>2. and toward.length_squared()<36.: return false
	toward.y=0.
	if toward.length_squared()>19600.: return false
	var aim=toward.normalized()
	var speed: float=enemy.speed*(1.-minf(.7,enemy.slow))
	var pull: Vector3=enemy.get("pull",Vector3.ZERO)
	var step=Vector3.ZERO
	if enemy.freeze<=0:
		step=aim*minf(speed*dt,maxf(0.,toward.length()-enemy.radius-.52))
		var cell=Vector2i(floori(p.x/3),floori(p.z/3))
		# Vortex motion dominates separation while pulled.
		if pull.is_zero_approx():
			var apart=Vector3.ZERO
			var seen=0
			for other in g.crowd.get(cell,[]):
				if other.net_id==enemy.net_id or other.dead: continue
				var offset=p-other.node.position
				offset.y=0.
				if offset.length_squared()<1.65: apart+=offset.normalized()*(1.29-offset.length())
				seen+=1
				if seen>=4: break
			# Slow behind packed cells rather than stacking on the same spot.
			var ahead=p+aim*1.6
			var forward_cell=Vector2i(floori(ahead.x/3),floori(ahead.z/3))
			if toward.length_squared()>6.25 and g.crowd.get(forward_cell,[]).size()>=7:
				step*=.08
			step+=apart.limit_length(1.)*dt*speed
	# Sweep the combined displacement. A blocked move leaves the pull for physics.
	if pull.y!=0.: return false
	step+=pull*dt
	var next=p+step
	var ground=g.world.height_at(next.x,next.z)
	if absf(ground-p.y)>1.1: return false
	if next.x*next.x+next.z*next.z>40000. and Vector2(next.x,next.z).length()>g.world.shore_radius(next)-RealmWorld.RIM_START-4.: return false
	next.y=ground
	# A solid in the wheel's path needs the same wall walk as other enemies.
	if not step.is_zero_approx():
		var end=next+Vector3.UP*.7+step.normalized()*enemy.radius
		var shared=not g.swarm_groups.is_empty() and g.crowd.get(Vector2i(floori(p.x/3),floori(p.z/3)),[]).size()>12 and absf(ground-p.y)<.45 and clear_sweep(g,p+Vector3.UP*.7,end)
		if not shared and not g.target_visible(p+Vector3.UP*.65,end-Vector3.UP*.05): return false
	if pull!=Vector3.ZERO: enemy.pull=Vector3.ZERO
	next=CrowdMover.keep_off(next,target,enemy.radius+.52,enemy.height)
	var facing=Basis(Vector3.UP,atan2(-aim.x,-aim.z)) if aim.length_squared()>.01 else actor.basis
	actor.transform=Transform3D(facing,next)
	actor.velocity=(next-p)/dt
	var rig=actor.get_meta("rig")
	rig.animate(dt,actor.velocity)
	rig.statuses(enemy.fire>0,enemy.poison>0,enemy.freeze>0,false)
	return true

func bake_enemy():
	pass

func animate(_delta: float,_movement: Vector3,_on_floor: bool=true,_slamming: bool=false):
	var actor: Node3D=get_parent()
	var p=actor.position
	travel=Color(0,0,0,0)
	if last_point.is_finite():
		# Interpolate only the distant, staggered steps. Collision stays
		# authoritative at the current position and the near ring never lags.
		if _delta>.10 and last_point.distance_squared_to(p)<4.:
			var offset=last_point-p
			travel=Color(offset.x,offset.y,offset.z,last_update)
		roll=fmod(roll+p.distance_to(last_point)/radius,TAU)
	last_point=p
	draw_pose()

func statuses(fire: bool,poison: bool,frozen: bool,blind: bool):
	var next=Color("69eaff") if frozen else Color("8dfa4e") if poison else Color("ff6121") if fire else Color("ce89ef") if blind else Color.WHITE
	if tint!=next:
		tint=next
		draw_color()

func flash_hit(_hero: bool=false):
	if flash_time<=0. and EffectDetail.flashes>0.:
		flash_time=.13
		draw_color()
		set_process(true)

func _process(delta: float):
	flash_time=maxf(0.,flash_time-delta)
	draw_color()
	if flash_time==0.: set_process(false)

class Batch extends MultiMeshInstance3D:
	var wheels=[]
	var paint: ShaderMaterial

# Six swept teeth, chamfered obsidian rim and a continuous hot inner band.
static func wheel_mesh() -> ArrayMesh:
	var surface=SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	const N=18
	for i in range(N):
		var a=Vector3.RIGHT.rotated(Vector3.BACK,TAU*i/N)
		var b=Vector3.RIGHT.rotated(Vector3.BACK,TAU*(i+1)/N)
		var outer_a=a*(1. if i%3==0 else .78)
		var outer_b=b*(1. if (i+1)%3==0 else .78)
		var z=Vector3.BACK*.17
		var shade=[Color("3a264e"),Color("211934"),Color("812041")][i%3]
		strip(surface,outer_a-z,outer_b-z,outer_a+z,outer_b+z,shade)
		strip(surface,a*.44-z,b*.44-z,a*.44+z,b*.44+z,Color("ff3606"))
		for side in [-1,1]:
			var edge=z*side
			var bevel=edge*1.52
			strip(surface,a*.44+edge,b*.44+edge,a*.54+bevel,b*.54+bevel,Color("ff8812"))
			strip(surface,a*.54+bevel,b*.54+bevel,a*.68+bevel,b*.68+bevel,Color("3c183a"))
			strip(surface,a*.68+bevel,b*.68+bevel,outer_a+edge,outer_b+edge,shade)
	var mesh=surface.commit()
	var paint=ShaderMaterial.new()
	paint.shader=preload("res://shaders/sun_eater.gdshader")
	mesh.surface_set_material(0,paint)
	return mesh

static func strip(surface: SurfaceTool,a: Vector3,b: Vector3,c: Vector3,d: Vector3,color: Color):
	for p in [a,b,c,b,d,c]:
		surface.set_color(color.srgb_to_linear())
		surface.add_vertex(p)
