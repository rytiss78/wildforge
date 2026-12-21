extends RefCounted
class_name Underside

# The island's underside (user request, October 31: "remove the water under the
# map, it is not a death sea. When you walk over the edge you start walking upside
# down under the map. Monsters and drops can't cross the edge, only the hero. The
# camera still shows the ground at the bottom").
#
# The island is a floating slab: its top ends in a rounded rocky rim (RealmWorld.
# compute_height_at) and a hanging rock belly below (RealmWorld.under_height).
# Walking over the rim flips the hero over it in FLIP seconds; underneath, the hero
# walks upside down on the belly, kinematically (there is nothing to collide with),
# and the camera is rolled half a turn so the belly is at the bottom of the screen.
# Walking back out over the rim flips the hero back on top.
#
# Underneath, the hero is out of the fight: enemies cannot reach or target them,
# they take no damage, their hand weapons rest (turrets keep working and can be
# placed there, hanging from the rock), drops do not fly to them and the pet
# waits on top. They can still jump and ground-slam (hop, slam_down), away from
# and back onto the belly. The Red Moon arena (realm 3) has no underside; its void still kills.
#
# Digby Mole's trick digs straight through the rock instead (dig): he vanishes
# into the ground in a spray of dirt, the camera rolls over while he tunnels, and
# he pops out on the other side at the same spot. Popping out on top bursts up
# under the enemies for damage.

const THICK=14.0  # rock from the shore down to the belly's lip
const RIM=4.0  # the rim's width, curving from the shore down to the lip
const FLIP=.7
const INSET=2.0  # how far inside the rim the hero lands, top or bottom
const TRIGGER=.5  # how close to the rim a move starts the flip
# Seconds to tunnel through the island; a flight over hell covers the view
# meanwhile (HellFlight, user November 3) instead of the rock's inside.
const DIG=1.6

var state="top"  # top, down (flipping under), under, up (flipping back), dig_down, dig_up
var clock=0.0
var pivot=Vector3.ZERO
var outward=Vector3.RIGHT
var axis=Vector3.FORWARD
var from=Vector3.ZERO
var to=Vector3.ZERO
var realm=-1
var flips=0
var face=0.0
var digs=0
# Jumping underneath: how far below the belly the hero is, and how fast that grows.
var hop=0.0
var hop_speed=0.0
var slamming=false
var slams=0
var dig_damage=0.0
var dig_radius=0.0

# Anything but plain walking on top: the hero is unreachable and out of the fight.
func active() -> bool: return state!="top"
# Underneath or most of the way there: the view and the controls are turned over.
func flipped() -> bool: return state=="under" or (state in ["down","dig_down"] and clock>=span()*.5) or (state in ["up","dig_up"] and clock<span()*.5)
# Tunnelling through the rock: the hero is hidden inside it.
func digging() -> bool: return state in ["dig_down","dig_up"]
func span() -> float: return DIG if digging() else FLIP

# A new island or run: back on top, nothing turned over.
func clear(game: Node3D):
	state="top";clock=0.0;realm=game.world.realm;hop=0.0;hop_speed=0.0;slamming=false
	game.avatar.rotation.x=0.0;game.avatar.rotation.z=0.0
	light(game,false)

func reset(game: Node3D):
	if state=="top": return
	state="top";clock=0.0;hop=0.0;hop_speed=0.0;slamming=false
	var p: Vector3=game.player.position;var coast=game.world.shore_radius(p)
	var flat=Vector2(p.x,p.z)
	if flat.length()>coast-INSET: flat=flat.normalized()*(coast-INSET)
	game.player.position=Vector3(flat.x,game.world.height_at(flat.x,flat.y)+.3,flat.y);game.player.velocity=Vector3.ZERO
	game.player.reset_physics_interpolation()
	game.avatar.rotation.x=0.0;game.avatar.rotation.z=0.0
	light(game,false)

# Called every physics frame after the hero's horizontal velocity is set. Returns
# true when this frame's movement was handled here (flipping or underneath).
func tick(game: Node3D,delta: float) -> bool:
	if realm!=game.world.realm: realm=game.world.realm;reset(game)
	if game.world.realm==RealmWorld.ARENA: return false
	var p: Vector3=game.player.position;var flat=Vector2(p.x,p.z)
	var coast=game.world.shore_radius(p)
	match state:
		"top":
			var moving_out=Vector2(game.player.velocity.x,game.player.velocity.z).dot(flat.normalized())>.5
			if flat.length()>coast-TRIGGER and (moving_out or flat.length()>coast+.5): begin(game,"down",flat,coast)
			return state!="top"
		"dig_down","dig_up":
			clock+=delta
			var t=clampf(clock/DIG,0,1);var eased=t*t*(3-2*t)
			game.player.position=from.lerp(to,eased);game.player.velocity=Vector3.ZERO
			if t>=1.0: finish_dig(game)
			return true
		"down","up":
			clock+=delta
			var t=clampf(clock/FLIP,0,1);var eased=t*t*(3-2*t)
			# Round the rim: swing about the pivot, blending into the landing spot.
			var swung=pivot+(from-pivot).rotated(axis,eased*PI)
			var mirror=pivot+(from-pivot).rotated(axis,PI)
			game.player.position=swung+(to-mirror)*eased
			game.player.velocity=Vector3.ZERO
			# The body turns with the swing: going under, forward runs out, down, in;
			# coming back, out, up, in. Up is the camera's up.
			var angle=eased*PI
			var forward=outward*cos(angle)+(Vector3.DOWN if state=="down" else Vector3.UP)*sin(angle)
			pose(game,forward,camera_up())
			if t>=1.0:
				state="under" if state=="down" else "top"
				face=atan2(outward.x,outward.z)  # facing inward
				if state=="top":
					game.avatar.rotation=Vector3(0,face,0)
					game.last_safe=game.player.position;light(game,false)
				else: game.avatar.rotation=Vector3(0,face,PI)
				# Keep walking the same way round the rim: the view turns with you.
				game.yaw+=PI;flips+=1
			return true
		"under":
			var step=Vector3(game.player.velocity.x,0,game.player.velocity.z)*delta
			var next=p+step;var next_flat=Vector2(next.x,next.z)
			if game.secrets.visiting and next_flat.length()>11.6:
				game.secrets.leave(game,true)
				return true
			var next_coast=game.world.shore_radius(next)
			if hop<=.05 and next_flat.length()>next_coast-TRIGGER and step.length()>0.0 and Vector2(step.x,step.z).dot(next_flat.normalized())>0.0:
				begin(game,"up",next_flat,next_coast);return true
			# Jumps fall back up onto the belly (gravity points at the rock here).
			hop_speed-=24.0*delta;hop=maxf(0.0,hop+hop_speed*delta)
			if hop<=0.0 and hop_speed<0.0:
				hop_speed=0.0;game.air_jumps=0
				if slamming: slam_land(game,Vector3(next.x,game.secrets.FLOOR_Y if game.secrets.visiting else game.world.under_height(next.x,next.z),next.z))
			# Mid-jump the hero cannot sail out past the rim.
			if hop>.05 and next_flat.length()>next_coast-INSET*.5: next_flat=next_flat.normalized()*(next_coast-INSET*.5);next=Vector3(next_flat.x,next.y,next_flat.y)
			var surface=game.secrets.FLOOR_Y if game.secrets.visiting else game.world.under_height(next.x,next.z)
			game.player.position=Vector3(next.x,surface-hop,next.z)
			# Upside down, turning toward the way the hero walks.
			if step.length()>.001: face=lerp_angle(face,atan2(-step.x,-step.z),minf(1.0,delta*9))
			game.avatar.rotation=Vector3(0,face,PI)
			return true
	return false

func begin(game: Node3D,kind: String,flat: Vector2,coast: float):
	state=kind;clock=0.0;hop=0.0;hop_speed=0.0;slamming=false
	var direction=flat.normalized() if flat.length()>.01 else Vector2.RIGHT
	outward=Vector3(direction.x,0,direction.y);axis=Vector3.UP.cross(outward).normalized()
	var top_y=game.world.height_at(direction.x*coast,direction.y*coast)
	pivot=Vector3(direction.x*coast,top_y-THICK*.5,direction.y*coast)
	var inner=direction*(coast-INSET)
	var top=Vector3(inner.x,game.world.height_at(inner.x,inner.y),inner.y)
	var bottom=Vector3(inner.x,game.world.under_height(inner.x,inner.y),inner.y)
	from=game.player.position
	if kind=="up": axis=-axis
	to=bottom if kind=="down" else top
	game.slamming=false;game.landing_ready=false;game.air_jumps=0
	game.sound.effect("dash",game.player.position)
	light(game,true)

# On the belly (not mid-jump) while underneath.
func grounded() -> bool: return state=="under" and hop<=.01

func jump(game: Node3D) -> bool:
	if state!="under": return false
	if not grounded() and game.air_jumps>=int(game.stat("airJumps")): return false
	if grounded(): game.air_jumps=0
	else: game.air_jumps+=1
	slamming=false;hop_speed=8.5*sqrt(game.stat("jumpHeight"))
	game.sound.effect("jump");game.burst(game.player.position-Vector3.UP*.1,Color("8a7a6a"),5)
	return true

func slam(game: Node3D) -> bool:
	if state!="under" or hop<.3 or slamming or game.slam_cooldown>0: return false
	slamming=true;hop_speed=-24.0;game.slam_cooldown=game.slam_recovery()
	game.sound.effect("dash")
	return true

# A slam onto the belly: the same blast as on top, with a shower of dirt.
func slam_land(game: Node3D,at: Vector3):
	slamming=false;slams+=1
	game.damage_area(at,4*game.stats.slamRadius,game.stat("damage")*game.SLAM_MULTIPLIER*game.stats.slamPower,"slam")
	for i in range(3): game.burst(at-Vector3.UP*.3,Color("7a5a3a") if i<2 else Color("c79a5a"),10)
	game.hit_shake=maxf(game.hit_shake,.45);game.sound.effect("slam",at);game.vibrate(.5,.75,.2)
	game.heal(game.stats.slamHeal)

func can_dig(game: Node3D) -> bool:
	return game.world.realm!=RealmWorld.ARENA and state in ["top","under"] and (state=="under" or game.player.is_on_floor())

# Start tunnelling from where the hero stands to the same spot on the other side.
func dig(game: Node3D,damage: float,radius: float):
	var p: Vector3=game.player.position;var flat=Vector2(p.x,p.z)
	var coast=game.world.shore_radius(p)
	if flat.length()>coast-INSET: flat=flat.normalized()*(coast-INSET)
	var going_down=state=="top"
	hop=0.0;hop_speed=0.0;slamming=false
	state="dig_down" if going_down else "dig_up";clock=0.0
	dig_damage=damage;dig_radius=radius
	from=p
	to=Vector3(flat.x,game.world.under_height(flat.x,flat.y) if going_down else game.world.height_at(flat.x,flat.y)+.1,flat.y)
	# The camera rolls about its own view line, so forward stays forward.
	axis=Vector3(sin(game.yaw),0,cos(game.yaw))
	face=game.avatar.rotation.y
	game.slamming=false;game.landing_ready=false;game.air_jumps=0
	dirt(game,p,1.0 if going_down else -1.0)
	game.sound.effect("slam",p);game.hit_shake=maxf(game.hit_shake,.3)
	if game.hud and game.hud.root: HellFlight.start(game,going_down,DIG)
	light(game,true)

func finish_dig(game: Node3D):
	var p: Vector3=to;game.player.position=p;game.player.velocity=Vector3.ZERO
	game.player.reset_physics_interpolation()
	digs+=1
	if state=="dig_down":
		state="under";game.avatar.rotation=Vector3(0,face,PI)
		dirt(game,p,-1.0)
	else:
		state="top";game.avatar.rotation=Vector3(0,face,0);game.last_safe=p;light(game,false)
		dirt(game,p,1.0)
		# Bursting up under the enemies.
		if dig_damage>0:
			game.damage_area(p,dig_radius,dig_damage,"burrow")
			for enemy in game.enemies:
				if not enemy.dead and not enemy.boss and enemy.node.position.distance_to(p)<dig_radius: enemy.node.move_and_collide(((enemy.node.position-p)*Vector3(1,0,1)).normalized()*2.0)
			CombatInk.wave(game,p,dig_radius,Color("c79a5a"));game.hit_shake=maxf(game.hit_shake,.55)
	game.sound.effect("land",p)

# A spray of dirt and pebbles where the hero breaks the surface; side is +1 on
# top, -1 under the island (the spray flies away from the rock).
func dirt(game: Node3D,at: Vector3,side: float):
	for i in range(3): game.burst(at+Vector3.UP*side*.4,Color("7a5a3a") if i<2 else Color("c79a5a"),10)

# Sets the avatar's turn from where its front and its head point (model front is -Z).
func pose(game: Node3D,forward: Vector3,up: Vector3):
	var size=game.avatar.scale
	var back=-forward.normalized();var head=up.normalized();var side=head.cross(back).normalized()
	head=back.cross(side)
	game.avatar.basis=Basis(side*size.x,head*size.y,back*size.z)

# Which way is "up" for the camera: the sky on top, the belly's downward face below,
# turning over the rim in between.
func camera_up() -> Vector3:
	match state:
		"under": return Vector3.DOWN
		"down","dig_down": return Vector3.UP.rotated(axis,ease_angle())
		"up","dig_up": return Vector3.DOWN.rotated(axis,ease_angle())
	return Vector3.UP

func ease_angle() -> float:
	var t=clampf(clock/span(),0,1)
	return t*t*(3-2*t)*PI

# A soft light from below while the hero is under the island, so the belly reads.
func light(game: Node3D,on: bool):
	var lamp: DirectionalLight3D=game.world.get_node_or_null("UnderLight")
	if lamp!=null: lamp.visible=on
