extends RefCounted

const HINTS={
	"Stampede":"Fast, fragile runners • Leave room to dodge",
	"Treasure Rush":"Chase three gold couriers before time runs out",
	"Giant Invasion":"Fewer enemies with heavier bodies • Keep your distance",
	"Elite Night":"Two elites • Move out of the warning circles",
	"Blood Moon":"Enemies regenerate after three seconds • Focus fire",
	"Blackout":"Watch for bright silhouettes in the fog",
	"Double Trouble":"Two warden echoes • Dodge alternating strikes"
}

static func allowed(g):
	return g.realm<RealmWorld.ARENA and not g.events.get("guardian_summoned",false) and not g.events.get("eclipse",false)

static func warn(g,second):
	if not allowed(g) or not second and g.realm==0: return
	var rng=RandomNumberGenerator.new()
	rng.seed=g.seed_value+g.realm*397+(199 if second else 0)
	if rng.randf()>=.5: return
	var options=HINTS.keys()
	options.erase(g.last_rush)
	var id=options[rng.randi_range(0,options.size()-1)]
	g.events.rush_next=id
	g.events.rush_start=250 if second else 170
	g.Journey.announce(g,id+"   ·   30s",HINTS[id])

static func start(g):
	var id=g.events.get("rush_next","")
	g.events.erase("rush_next")
	if g.events.get("deal_disaster",false): g.events.wave_budget=roundi(g.events.wave_budget*1.35)
	if id=="" or not allowed(g): return
	g.last_rush=id
	g.events.rush=id
	g.events.special_left={"Treasure Rush":3,"Elite Night":2,"Double Trouble":2}.get(id,0)
	g.events.targets=g.events.special_left
	g.events.rush_gold=0
	if id=="Giant Invasion": g.events.wave_budget=ceili(g.events.wave_budget*.5)
	g.Journey.announce(g,id,HINTS[id])
	g.journal.event(g,id)

static func expire(g):
	g.events.erase("rush_next")
	if not g.events.has("rush"): return
	for enemy in g.enemies:
		if enemy.dead: continue
		var node=enemy.node
		if node.has_meta("rush_label"):
			node.get_meta("rush_label").queue_free()
			node.remove_meta("rush_label")
		if node.has_meta("base_behavior"):
			enemy.behavior=node.get_meta("base_behavior")
			node.remove_meta("base_behavior")
		if node.has_meta("rush_speed"):
			enemy.speed/=float(node.get_meta("rush_speed"))
			node.remove_meta("rush_speed")
		if node.has_meta("echo"):
			node.remove_meta("echo")
	g.journal.event(g,"%s ended  ·  %d gold dropped" % [g.events.rush,g.events.rush_gold] if g.events.rush=="Treasure Rush" else g.events.rush+" ended")
	g.events.erase("rush")
	g.events.erase("targets")
	lighting(g)
	if g.world.environment: g.world.environment.fog_light_color=g.world.sky_horizon

static func variant(g,budget):
	var id=g.events.get("rush","")
	if id=="Stampede" and budget%2==1: return ""
	if id in ["Treasure Rush","Elite Night","Double Trouble"] and g.events.special_left<=0: return ""
	return id

static func mark(enemy,text,color):
	var tag=Label3D.new()
	tag.text=text;tag.font_size=56;tag.outline_size=10;tag.modulate=color
	tag.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	tag.position.y=enemy.height+.75
	enemy.node.add_child(tag)
	enemy.node.set_meta("rush_label",tag)

static func setup(g,enemy,id):
	if id=="": return
	enemy.node.set_meta("rush",id)
	if id in ["Treasure Rush","Elite Night","Double Trouble"]: g.events.special_left-=1
	if id in ["Stampede","Treasure Rush","Double Trouble"]:
		enemy.node.set_meta("base_behavior",enemy.behavior)
		enemy.behavior="chase"
	if id in ["Stampede","Treasure Rush"]:
		var speed=1.5 if id=="Stampede" else 1.25
		enemy.node.set_meta("rush_speed",speed)
		enemy.speed*=speed
		enemy.maxHp*=.55
		enemy.hp=enemy.maxHp
	if id=="Double Trouble":
		enemy.node.set_meta("echo",true)
		enemy.attack=1.5+g.events.special_left*2.5
		enemy.damage*=.75
	if id=="Elite Night": enemy.cast_clock=3.0+g.events.special_left*3
	if id=="Giant Invasion": enemy.xp_reward*=2
	badge(enemy,id)

static func badge(enemy,id):
	if id=="Treasure Rush": mark(enemy,"+15 GOLD",Color("ffda63"))
	if id=="Double Trouble": mark(enemy,"WARDEN ECHO",Color("bde6ff"))

static func tick(g,enemy,delta):
	if enemy.boss or enemy.get("magnet_guard",false): return
	if g.events.get("rush","")=="Blood Moon" and g.realm_time-float(enemy.node.get_meta("last_hit",-10))>=3 and enemy.hp<enemy.maxHp:
		enemy.hp=minf(enemy.maxHp,enemy.hp+enemy.maxHp*.02*delta)
		enemy.node.get_meta("rig").set_health(enemy.hp/ enemy.maxHp,true)
	if enemy.node.has_meta("echo"):
		enemy.attack-=delta
		if enemy.attack<=0 and enemy.freeze<=0:
			var target=g.coop.target(enemy.node.position)
			if target.id>=0: BossBook.warn_party(g,target.position,2.2,1.65,8+g.tier*3,"storm")
			enemy.attack=5

static func lighting(g):
	var dark=g.events.get("rush","")=="Blackout" and not g.career.data.settings.get("reduceEffects",false)
	if dark: g.world.environment.fog_light_color=Color("14132b")
	if dark or g.has_meta("dark_rush"):
		for enemy in g.enemies:
			if enemy.dead or not is_instance_valid(enemy.node): continue
			var rig=enemy.node.get_meta("rig")
			if rig is CartoonCreatureRig and rig.has_meta("lit_rush")!=dark:
				rig.batched.set_shader_parameter("rim_strength",1.25 if dark else .38)
				if dark: rig.set_meta("lit_rush",true)
				else: rig.remove_meta("lit_rush")
		if dark: g.set_meta("dark_rush",true)
		else:
			g.remove_meta("dark_rush")
			g.world.environment.fog_light_color=g.world.sky_horizon

static func reward(g,enemy):
	if g.coop.active and not g.coop.hosting: return
	var tag=enemy.node.get_meta("rush","")
	if tag=="" or tag!=g.events.get("rush","") or g.realm_time>=g.events.swarm_until: return
	if tag in ["Treasure Rush","Elite Night","Double Trouble"]:
		g.events.targets=maxi(0,g.events.targets-1)
		g.journal.event(g,tag+("  +15 gold dropped" if tag=="Treasure Rush" else "  target defeated"))
	if tag=="Treasure Rush":
		if g.coop.active: g.coop.broadcast({"type":"big_treasure","realm":g.realm,"target":enemy.net_id,"at":g.coop.array(enemy.node.position)})
		g.events.rush_gold+=15
		g.spawn_pickup(enemy.node.position+Vector3.UP*.5,"gold",15)
