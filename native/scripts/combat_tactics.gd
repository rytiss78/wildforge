extends RefCounted

static func dash_vector(stick: Vector2,yaw: float,last_direction: Vector3) -> Vector3:
	if stick.length()>.18: return Vector3(stick.x,0,stick.y).rotated(Vector3.UP,yaw).normalized()
	var fallback=Vector3(last_direction.x,0,last_direction.z)
	return fallback.normalized() if fallback.length()>.01 else Vector3.FORWARD.rotated(Vector3.UP,yaw)

static func ranged_movement(enemy: Dictionary,toward: Vector3,distance: float,visible: bool) -> Vector3:
	# Different firing rings leave room for melee enemies to pass through.
	# Walk closer when terrain blocks the shot; never kite forever beyond range.
	var forward=toward.normalized()
	if not visible or distance>21: return forward
	var preferred=[12.0,10.0,17.0,14.0,11.0,16.0,13.0][enemy.biome]+float(enemy.net_id%3)-1.0
	if distance<preferred-2: return -forward*.75
	if distance>preferred+2: return forward*.8
	if enemy.get("ranged_recovery",0)>0: return Vector3.ZERO
	var side=forward.cross(Vector3.UP)*(1 if int(enemy.net_id)%2==0 else -1)
	return side*[.2,.45,.08,.5,.3,.6,.35][enemy.biome]

static func charge_movement(g,enemy: Dictionary,aim: Vector3,distance: float,delta: float) -> Vector3:
	# A rush commits when the warning starts. Dodging sideways then matters.
	if enemy.freeze>0 or enemy.blind>0:
		enemy.windup=0.0;enemy.charge=0.0
		charge_lane(g,enemy)
		return aim
	charge_lane(g,enemy)
	if enemy.get("windup",0)>0:
		enemy.windup=maxf(0,enemy.windup-delta);g.update.eyebrows(enemy)
		charge_lane(g,enemy)
		if enemy.windup<=0: enemy.charge=.65
		return Vector3.ZERO
	if enemy.get("charge",0)>0:
		enemy.charge=maxf(0,enemy.charge-delta)
		return enemy.get("charge_direction",aim)
	if enemy.attack<=0 and distance>2 and distance<13:
		enemy.windup=.8;enemy.attack=5.0;enemy.charge_direction=aim.normalized();enemy.charge_length=clampf(distance+3.0,4.0,14.0)
		enemy.node.get_meta("rig").attack=.8;g.update.eyebrows(enemy)
		return Vector3.ZERO
	return aim

static func ranged_attack(g,enemy: Dictionary,target: Vector3):
	if g.coop.active and not g.coop.hosting: return
	# Uneven timers, so a group of shooters does not fire in one volley.
	enemy.attack=g.rules.rng.randf_range(3.8,6.2)
	enemy.ranged_recovery=.65
	enemy.node.get_meta("rig").attack=.8
	g.sound.enemy_effect("enemy-shot",enemy.node.position)
	var forward=(target-enemy.node.position).normalized();forward.y=0
	var side=forward.cross(Vector3.UP).normalized()
	var damage=(20+g.tier*6)*enemy.damage*g.realm_difficulty*g.ENEMY_DAMAGE_SCALE
	var style=["roots","toxic","meteor","storm","lava","void","meteor"][enemy.biome]
	# One shooter, one mark on the ground (user request, October 25: three marks per
	# shot filled the ground at the start of an island).
	var points=[target]
	for i in range(points.size()):
		var p=points[i];p.y=g.world.height_at(p.x,p.z)
		# Dec 6 batch: enemy marks are the top damage source and ~60% of the 6-9 min
		# deaths come from roots marks while pinned by a crowd. A slightly smaller
		# mark and a longer fuse give the escape vector room without shrinking the
		# visual warning much. Boss lanes keep their own mark parameters. The
		# 18-seed verification batch (marks softened but unchanged in damage) kept
		# roots the #1 damage source in both death walls, so the per-mark damage
		# drops ~19% early and ~10% late; a fresh 48-run batch measures it.
		var delay=1.2+i*.2
		g.warn_at(p,1.8,delay,damage,style)
		if g.coop.active: g.coop.broadcast({"type":"hazard","realm":g.realm,"position":CoopSession.array(p),"radius":1.7,"delay":delay,"damage":damage,"style":style})

# Host-owned contact attacks. Touching a melee enemy hurts at once (user request,
# October 25: brushing past one used to cost nothing during its 0.45 s wind-up),
# then again every CONTACT_REPEAT seconds while touching. Frozen or blinded
# enemies do not hit.
const CONTACT_REPEAT=.7
static func contact_tick(g,enemy: Dictionary,target: Dictionary,touching: bool,delta: float) -> bool:
	enemy.contact=maxf(0,float(enemy.get("contact",0))-delta)
	var remaining=float(enemy.get("contact_windup",0))
	if enemy.freeze>0 or enemy.blind>0:
		enemy.contact_windup=0.0
		contact_warning(enemy)
		return false
	if remaining>0:
		enemy.contact_windup=maxf(0,remaining-delta)
		contact_warning(enemy)
		if enemy.contact_windup<=0:
			enemy.contact=.7
			return touching and int(enemy.get("contact_target",-1))==int(target.id)
	elif touching and enemy.contact<=0:
		enemy.contact=CONTACT_REPEAT;enemy.contact_target=target.id
		return true
	return false

static var contact_mesh: TorusMesh
static var contact_paint: StandardMaterial3D
static var flash_paint: StandardMaterial3D
static var lane_mesh: QuadMesh
static var lane_paint: StandardMaterial3D

# A charge paints its lane on the ground during the windup, in danger red, and
# flashes white just before it commits; the lane is gone once the rush starts.
static func charge_lane(g,enemy: Dictionary):
	var lane=enemy.get("charge_lane")
	if float(enemy.get("windup",0))<=0 or enemy.dead:
		if is_instance_valid(lane): lane.queue_free()
		enemy.erase("charge_lane");return
	if not is_instance_valid(lane):
		if lane_mesh==null:
			lane_mesh=QuadMesh.new();lane_mesh.size=Vector2(1.0,1.0);lane_mesh.orientation=PlaneMesh.FACE_Y
			lane_paint=StandardMaterial3D.new();lane_paint.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;lane_paint.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
			lane_paint.albedo_color=Color(DangerMark.DANGER,.42);lane_paint.cull_mode=BaseMaterial3D.CULL_DISABLED
		lane=MeshInstance3D.new();lane.mesh=lane_mesh;lane.material_override=lane_paint;lane.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		g.add_child(lane);enemy.charge_lane=lane
	var direction: Vector3=enemy.get("charge_direction",Vector3.FORWARD);direction.y=0;direction=direction.normalized()
	var length=float(enemy.get("charge_length",8.0))*clampf(1.0-enemy.windup/.8+.35,0,1)
	var start: Vector3=enemy.node.position;var middle=start+direction*length*.5
	lane.position=Vector3(middle.x,g.world.height_at(middle.x,middle.z)+.1,middle.z)
	lane.basis=Basis(Vector3.UP,atan2(direction.x,direction.z));lane.scale=Vector3(float(enemy.get("radius",.7))*2.2,1,length)
	lane.transparency=0.0 if enemy.windup>.2 or int(Time.get_ticks_msec()/45)%2==0 else .7

static func contact_warning(enemy: Dictionary):
	var remaining=float(enemy.get("contact_windup",0))
	if remaining>0 and not enemy.has("contact_ring"):
		if contact_mesh==null:
			contact_mesh=TorusMesh.new();contact_mesh.inner_radius=.90;contact_mesh.outer_radius=1.0
			contact_mesh.rings=24;contact_mesh.ring_segments=6
			contact_paint=StandardMaterial3D.new();contact_paint.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
			contact_paint.albedo_color=Color("ff4a2e")
			flash_paint=contact_paint.duplicate();flash_paint.albedo_color=Color("fff4e0")
		var ring=MeshInstance3D.new();ring.mesh=contact_mesh;ring.material_override=contact_paint
		ring.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		enemy.node.add_child(ring);enemy.contact_ring=ring
	if enemy.has("contact_ring"):
		var ring=enemy.contact_ring;ring.visible=remaining>0
		var radius=(enemy.radius+.85)*lerpf(.75,1.0,1-clampf(remaining/.45,0,1))
		ring.position.y=.12;ring.scale=Vector3(radius,.3,radius)
		# Same language as ground marks: the last 0.2 s before the bite flashes white.
		ring.material_override=flash_paint if remaining>0 and remaining<.2 and int(Time.get_ticks_msec()/45)%2==0 else contact_paint
