extends RefCounted
class_name ClimbMap

# Big update MB, part 3 (user, November 2: "exploring maps should be like
# Megabonk: climb, jump, try to reach all the chests in time; the underworld
# must still exist"). Every biome map gets raised mesas with steep sides that
# a hero cannot simply walk up. Each is reached one of three ways:
#   ramp      a long sloped path up one side
#   steps     a spiral of stone pillars, each one jump higher than the last
#   pad       a glowing launch pad at the foot that throws the hero up
# A chest waits on top of every mesa, so the map is a race to reach them all
# before the clock runs out. Mesas are part of the terrain height (so drops,
# enemies and spawns follow them); the pillars and pads are separate pieces.
# The Red Moon arena has none.

const MESAS=10
const EDGE=3.0          # how wide a mesa's steep side is
const STEP=1.1          # pillar rise per step, under one plain jump (~1.5 m)
const PILLAR_RADIUS=1.5
const PAD_RADIUS=1.6

static func plan(world) -> Array:
	# Labyrinth maps climb their own terraces instead.
	if world.realm>=RealmWorld.ARENA or Labyrinth.active(world.realm): return []
	var rng=RandomNumberGenerator.new();rng.seed=int(world.seed_value)*13+int(world.realm)*977+5
	var mesas=[];var tries=0
	while mesas.size()<MESAS and tries<400:
		tries+=1
		var angle=rng.randf()*TAU;var edge=Vector3(cos(angle),0,sin(angle))
		var coast=RealmWorld.coast_radius(angle,world.seed_value,world.realm)
		var radius=rng.randf_range(15.0,24.0)
		var distance=rng.randf_range(60.0,coast-radius-60.0)
		var center=Vector2(edge.x,edge.z)*distance
		if mesas.any(func(m):return m.center.distance_to(center)<m.radius+radius+26.0): continue
		var near_landmark=false
		for slot in range(RealmWorld.BIOME_COUNT):
			var a=(slot+.5)*RealmWorld.BIOME_ARC-float(world.seed_value%23)*.03-world.realm*.4
			if center.distance_to(Vector2(cos(a),sin(a))*175.0)<radius+30.0: near_landmark=true
		if near_landmark: continue
		# Keep the walking routes between areas clear (RealmWorld.crossing_distance).
		if world.crossing_distance(Vector3(center.x,0,center.y))<radius+30.0: continue
		var kind=["ramp","steps","pad"][mesas.size()%3]
		var height=rng.randf_range(6.0,10.0) if kind=="steps" else rng.randf_range(8.0,14.0)
		var out=rng.randf()*TAU
		mesas.append({"center":center,"radius":radius,"height":height,"kind":kind,"dir":Vector2(cos(out),sin(out)),"length":height*2.8})
	return mesas

# Extra height from the mesas (and their ramps) at a point.
static func lift(mesas: Array,x: float,z: float) -> float:
	var best=0.0;var p=Vector2(x,z)
	for mesa in mesas:
		var to: Vector2=p-mesa.center;var d=to.length()
		if d>mesa.radius+mesa.length+8.0: continue
		var h=float(mesa.height)*(1.0-smoothstep(mesa.radius-EDGE,mesa.radius,d))
		if mesa.kind=="ramp":
			var along=to.dot(mesa.dir)-(mesa.radius-EDGE);var side=absf(to.dot(Vector2(-mesa.dir.y,mesa.dir.x)))
			if along>-EDGE and along<mesa.length and side<4.5:
				var slope=float(mesa.height)*clampf(1.0-along/mesa.length,0,1)*(1.0-smoothstep(3.0,4.5,side))
				h=maxf(h,slope)
		best=maxf(best,h)
	return best

# Where the chests go: the middle of every mesa top.
static func tops(world) -> Array:
	var result=[]
	for mesa in world.climb_mesas:
		var p=Vector3(mesa.center.x,0,mesa.center.y);p.y=world.height_at(p.x,p.z)
		result.append(p)
	return result

const Art=preload("res://scripts/secret_art.gd")

# Split the rock into uneven strata. Only the landing face needs to be level.
static func outcrop(tall: float,index: int,tint: Color) -> MeshInstance3D:
	var m=CartoonMesh.new()
	var top=Vector3.UP*tall*.5
	var rng=RandomNumberGenerator.new()
	rng.seed=index*271+roundi(tall*100.)
	var layers=ceili(tall/1.35)+1
	var previous=[]
	var rock=Color("483735").lerp(tint,.12)
	var profile=[]
	for i in range(12):
		profile.append(rng.randf_range(.85,1.08))
	for j in range(layers+1):
		var row=[]
		var depth=0. if j==0 else .22+tall*(j-1)/layers
		if j==layers: depth=tall
		for i in range(12):
			var a=i*TAU/12.+index*1.35
			var d=Vector3.FORWARD.rotated(Vector3.UP,-a)
			var r=PILLAR_RADIUS*profile[i]
			var drop=depth
			if j==1:
				r+=rng.randf_range(.03,.24)
				drop+=.14*sin(a*3.+index)
			if j>1:
				r+=rng.randf_range(-.23,.16)
				if j<layers: drop+=.15*sin(a*2.+j)
			var drift=Vector3(sin(index*3.),0,cos(index*3.))*.32*drop/tall
			row.append(top+d*r-Vector3.UP*drop+drift)
		for i in range(12):
			var k=(i+1)%12
			var shade=rock.lightened(rng.randf_range(.02,.13)) if j<2 else rock.darkened(rng.randf_range(.02,.38))
			if j==0:
				m.panel(top,row[i],row[k],top,shade.lightened(.13))
			else:
				var lip=.11 if j>1 else .015
				var a=previous[i].lerp(row[i],lip)
				var b=previous[k].lerp(row[k],lip)
				m.panel(previous[k],previous[i],a,b,rock.darkened(.63))
				m.panel(b,a,row[i],row[k],shade)
				if j>1 and (i+index)%3==0:
					# Offset fracture ridges catch light at different heights.
					var ridge=a.lerp(row[i],.3).lerp(b,.18)
					ridge+=Vector3(ridge.x,0,ridge.z).normalized()*.32
					m.panel(b,a,ridge,ridge,shade.lightened(.13))
					m.panel(a,row[i],ridge,ridge,shade)
					m.panel(row[i],row[k],ridge,ridge,shade.darkened(.28))
					m.panel(row[k],b,ridge,ridge,shade.darkened(.14))
		previous=row
	return Art.cast(m)

static func launcher() -> MeshInstance3D:
	var m=CartoonMesh.new()
	m.can(Vector3.DOWN*.64,Vector3.UP*.06,PAD_RADIUS,Art.INK)
	m.can(Vector3.UP*.06,Vector3.UP*.1,1.39,Art.BRASS)
	m.can(Vector3.UP*.1,Vector3.UP*.13,1.28,Art.STEEL)
	m.can(Vector3.UP*.13,Vector3.UP*.16,.73,Art.INK)
	m.can(Vector3.UP*.16,Vector3.UP*.18,.41,Art.lit(Art.ICE))
	for i in range(12):
		var a=i*TAU/12.
		var d=Vector3.FORWARD.rotated(Vector3.UP,a)
		m.plank(d*1.01+Vector3.UP*.145,Vector3(.21,.045,.53),Art.INK,Vector3(0,a+.27,0))
		m.plank(d*1.46+Vector3.UP*.081,Vector3(.48,.07,.17),Art.lit(Art.ICE) if i%3==0 else Art.BRASS,Vector3(0,a,0))
	# Open fins frame the flight path. Inlaid chevrons stay above the long grass.
	for side in [-1.,1.]:
		var base=Vector3(side*1.38,0,-.28)
		var tip=base+Vector3(side*.24,2.14,-.38)
		m.plank(base.lerp(tip,.5),Vector3(.46,2.36,.29),Art.INK,Vector3(-.175,0,-side*.11))
		m.can(base-Vector3.UP*.24,base+Vector3.UP*.48,.29,Art.BRASS)
		for j in range(3):
			var point=base.lerp(tip,.69+j*.12)
			for sign_x in [-1.,1.]:
				m.plank(point+Vector3(sign_x*.104,0,0),Vector3(.275,.067,.37),Art.lit(Art.ICE),Vector3(-.175,0,-sign_x*.54))
	return Art.cast(m)

static func build_props(world):
	world.climb_pads.clear()
	var tint=RealmWorld.COLORS[RealmWorld.biome_of(world.realm)]
	for mesa in world.climb_mesas:
		var base=Vector2(mesa.center)+Vector2(mesa.dir)*(float(mesa.radius)+2.5)
		var ground=world.height_at(base.x,base.y)
		if mesa.kind=="steps":
			var count=ceili((float(mesa.height)+.3)/STEP)
			for i in range(count):
				# A spiral round the mesa side, climbing toward its rim.
				var a=atan2(mesa.dir.y,mesa.dir.x)+i*.26
				var r=float(mesa.radius)+2.2+float(count-i)*.35
				var at=Vector2(mesa.center)+Vector2(cos(a),sin(a))*r
				var floor_y=world.height_at(at.x,at.y)
				var top=ground+STEP*(i+1)
				if top<=floor_y+.4: continue
				var body=StaticBody3D.new();body.collision_layer=1;body.name="ClimbPillar"
				var tall=top-floor_y+1.0
				var shape=CollisionShape3D.new();var cylinder=CylinderShape3D.new();cylinder.radius=PILLAR_RADIUS;cylinder.height=tall;shape.shape=cylinder;body.add_child(shape)
				body.add_child(outcrop(tall,i,tint))
				body.position=Vector3(at.x,floor_y-1.0+tall*.5,at.y);world.add_child(body)
				if world.realm==6: world.art.landings.append(body.position)
		elif mesa.kind=="pad":
			var pad=launcher()
			pad.rotation.y=atan2(mesa.dir.x,mesa.dir.y)
			pad.name="LaunchPad";pad.position=Vector3(base.x,ground,base.y);world.add_child(pad)
			if world.realm==6: world.art.landings.append(pad.position)
			var land=Vector2(mesa.center)+Vector2(mesa.dir)*float(mesa.radius)*.35
			world.climb_pads.append({"position":Vector3(base.x,ground,base.y),"target":Vector3(land.x,world.height_at(land.x,land.y),land.y)})

# Standing on a launch pad throws the hero in an arc onto the mesa top: the
# launch speed is worked out so the arc lands there (FLIGHT seconds), and the
# sideways part is held while airborne (the hero can still steer a little).
const FLIGHT=1.3
static var carry=Vector3.ZERO
static var carry_until=-1.0

# A new run starts its clock (g.elapsed) at 0: a carry left over from a run that
# ended mid-flight would otherwise push the hero until the old time came round.
static func reset():
	carry=Vector3.ZERO;carry_until=-1.0

static func tick(g):
	if carry_until>0:
		if g.elapsed<carry_until and not (g.player.is_on_floor() and g.elapsed>carry_until-FLIGHT+.25): g.knock_velocity=carry
		else: carry_until=-1.0;carry=Vector3.ZERO
	if g.underside.active() or g.update.downed: return
	for pad in g.world.climb_pads:
		var to: Vector3=g.player.position-pad.position
		if Vector2(to.x,to.z).length()<PAD_RADIUS and absf(to.y)<1.2 and g.player.velocity.y<=1.0 and carry_until<0:
			var target: Vector3=pad.target;var rise=target.y+.6-g.player.position.y
			g.player.velocity=Vector3(0,(rise+12.0*FLIGHT*FLIGHT)/FLIGHT,0)
			carry=Vector3(target.x-g.player.position.x,0,target.z-g.player.position.z)/FLIGHT;carry_until=g.elapsed+FLIGHT+.3
			g.knock_velocity=carry
			g.air_jumps=0;g.sound.effect("jump",g.player.position);g.burst(pad.position+Vector3.UP*.4,Color("7ff7ff"),12)
			return
