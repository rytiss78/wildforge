extends RefCounted

# Every explorer has their own trades and fragments, like harvestables.
# Only route choice is shared. No loot messages or world RNG draws.
const Art=preload("res://scripts/secret_art.gd")
const CYCLE=["shower","broker","hollow","curse","shower"]
const FLOOR_Y=-125.
var claims={}
var kind=""
var root: Node3D
var stones=[]
var started=-1.
var visiting=false
var garden: Node3D

func setup(g):
	if is_instance_valid(root): root.queue_free()
	root=null
	garden=null
	visiting=false
	stones.clear()
	started=-1.
	kind=""
	var hares=g.golden_hare.islands(g.seed_value)
	if g.realm==RealmWorld.ARENA or g.realm in hares: return
	var index=g.realm
	for island in hares:
		if island<g.realm: index-=1
	kind=CYCLE[(index+floori(g.seed_value/12.))%CYCLE.size()]
	root=Node3D.new()
	g.world.add_child(root)
	if kind=="hollow":
		root.position.y=g.world.under_height(0,0)
		root.visible=false
		root.rotation.z=PI
		Art.arch(root)
		return
	var paths=g.world.gate_route.shrine_paths
	if paths.is_empty():
		kind=""
		return
	var path=paths[0]
	for branch in paths:
		if branch.size()>path.size(): path=branch
	var mid=floori(path.size()*.55)
	root.position=ground(g,path[mid])
	if kind=="shower":
		for i in range(3):
			var gem=Art.star(root)
			var at=ground(g,path[mid+(i-1)*3])-root.position
			gem.position=at+Vector3.UP*30.
			gem.visible=false
			stones.append({"node":gem,"trail":Art.trail(gem),"at":at,"landed":false})
	else:
		if kind=="broker": Art.broker(root)
		else: Art.altar(root).name="Core"
		root.visible=not claims.has(g.realm)

func ground(g,p: Vector3) -> Vector3:
	p.y=g.world.height_at(p.x,p.z)
	return p

func tick(g):
	if kind=="" or not is_instance_valid(root) or g.mode!="playing": return
	if visiting and g.underside.state!="under":
		leave(g,false)
	if kind=="hollow":
		root.visible=g.underside.state=="under" and not visiting
		return
	if not root.visible: return
	var distance=g.player.position.distance_to(root.position)
	if kind=="curse" and distance<45.:
		var core=root.get_node("Core")
		core.position.y=1.64+.1*sin(g.realm_time*2.)
		core.rotation.y=g.realm_time*.48
	if kind=="broker" and distance<32.:
		var offset=g.player.position-root.position
		root.rotation.y=atan2(-offset.x,-offset.z)
	if kind!="shower": return
	if started<0.:
		if distance>34. or g.events.get("eclipse",false): return
		started=g.realm_time
		g.hud.tell("Meteor shower! Collect the blue crystals for shield",3)
	for i in range(stones.size()):
		var stone=stones[i]
		var t=g.realm_time-started-i*.85
		if t<0. or int(claims.get(g.realm,0)) & (1<<i): continue
		var gem=stone.node
		gem.visible=true
		var fall=maxf(0.,1.-t/1.65)
		gem.position=stone.at+Vector3(10.,28.,-5.)*fall+Vector3.UP*(1.15+.16*sin(t*3.))
		if fall>0.: continue
		gem.rotation.y=t*2.
		if not stone.landed:
			stone.trail.visible=false
			stone.landed=true
			g.sound.effect("blast",gem.global_position)
			g.burst(gem.global_position,Art.ICE,9)
		if not g.in_reach(g.player.position,root.position+stone.at,2.4): continue
		claims[g.realm]=int(claims.get(g.realm,0)) | (1<<i)
		gem.visible=false
		g.stats.shield+=2.
		g.shield_hp=minf(g.stats.shield,g.shield_hp+2.)
		g.sound.effect("coin",gem.global_position)
		g.hud.tell("Star crystal  ·  +2 shield capacity this run",2)
		g.journal.event(g,"Star crystal +2 shield")
	if claims.get(g.realm,0)==7: root.visible=false

func hint(g) -> String:
	if kind=="" or kind=="shower" or not is_instance_valid(root) or g.mode!="playing" or g.update.downed or g.hp<=0: return ""
	if kind=="hollow":
		if not g.underside.grounded(): return ""
		if visiting:
			if g.player.position.distance_to(garden.position+Vector3(-5,0,6))<3.5: return "E / X · Return to the underside"
			if not claims.has(g.realm) and g.player.position.distance_to(garden.position+Vector3.FORWARD*6.)<3.5:
				if g.stats.maxHp>=5000.: return "Moonfruit · Max HP capped"
				return "E / X · Harvest moonfruit  ·  +%d max HP this run" % mini(15,ceili(5000.-g.stats.maxHp))
		elif g.player.position.distance_to(root.position)<4.: return "E / X · Enter the Hollow Orchard"
		return ""
	if not root.visible or g.player.position.distance_to(root.position)>3.6: return ""
	if kind=="broker":
		if g.stats.rate*1.15>18.: return "Blood merchant · Too close to attack speed cap"
		var cost=ceili(g.stats.maxHp*.25)
		if g.hp<=cost: return "Blood merchant · Need more than %d HP" % cost
		return "E / X · Pay %d HP for +15%% attack speed this run" % cost
	if g.stats.damage*1.3>3000. or g.stats.maxHp<2.: return "Corrupted shrine · Cannot trade"
	return "E / X · Corrupted shrine · −20% max HP for +30% damage this run"

func interact(g) -> bool:
	var prompt=hint(g)
	if prompt.is_empty(): return false
	if kind=="broker" and (g.hp<=ceili(g.stats.maxHp*.25) or g.stats.rate*1.15>18.): return true
	if kind=="curse" and (g.stats.damage*1.3>3000. or g.stats.maxHp<2.): return true
	if kind=="hollow":
		if not visiting: enter(g)
		elif g.player.position.z>0.: leave(g,true)
		elif g.stats.maxHp<5000.:
			claims[g.realm]=true
			garden.get_node("Fruit").visible=false
			var before=g.stats.maxHp
			g.stats.maxHp=minf(5000.,before+15.)
			g.heal(g.stats.maxHp-before)
			g.journal.event(g,"Moonfruit")
			g.hud.tell("Moonfruit harvested · Return through the arch",3)
			g.sound.effect("coin",g.player.position)
		return true
	claims[g.realm]=true
	root.visible=false
	if kind=="broker":
		g.hp-=ceili(g.stats.maxHp*.25)
		Bargains.apply(g,[{"key":"rate","mode":"multiply","amount":.15}])
		g.journal.event(g,"Blood merchant")
		g.hud.tell("Blood merchant · +15% attack speed",3)
	else:
		Bargains.apply(g,[{"key":"damage","mode":"multiply","amount":.3},{"key":"maxHp","mode":"multiply","amount":-.2}])
		g.hp=minf(g.hp,g.stats.maxHp)
		g.journal.event(g,"Corrupted shrine")
		g.hud.tell("Corrupted shrine · +30% damage",3)
	g.sound.effect("coin",root.position)
	g.burst(root.position+Vector3.UP,Art.RUBY,12)
	return true

func enter(g):
	if not is_instance_valid(garden):
		garden=Art.orchard(g.world)
		garden.position.y=FLOOR_Y
		garden.rotation.z=PI
		garden.get_node("Fruit").visible=not claims.has(g.realm)
	garden.visible=true
	visiting=true
	root.visible=false
	move_to(g,garden.position+Vector3.BACK*6.)
	g.yaw=0.
	g.hud.tell("Hollow Orchard" if claims.has(g.realm) else "Hollow Orchard · Find the moonfruit",3)

func leave(g,travel: bool):
	visiting=false
	garden.visible=false
	root.visible=true
	if travel: move_to(g,root.position)

func move_to(g,at: Vector3):
	g.player.position=at
	g.player.velocity=Vector3.ZERO
	g.player.reset_physics_interpolation()
	g.underside.hop=0.
	g.underside.hop_speed=0.
	g.underside.slamming=false
