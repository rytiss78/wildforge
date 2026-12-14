extends RefCounted
class_name HarvestBook

# IDs match RealmWorld.BIOMES, including the central Clover Woods clearing.
const TYPES=[
	{"name":"Cloverheart","color":"71c566","description":"A healing herb of Clover Woods.","effect":"Restore 12 HP","key":"","bonus":12.0,"duration":0},
	{"name":"Marsh Puffcap","color":"ce87de","description":"Spotted mushrooms native to Cobalt Spires.","effect":"+2 HP/sec for 20s","key":"regen","bonus":2.0,"duration":20},
	{"name":"Moon Quartz","color":"89cbf0","description":"Shield-bearing crystals from Mirror Vale.","effect":"+2 shield capacity this run","key":"shield","bonus":2.0,"duration":0},
	{"name":"Cloud Blossom","color":"d8f6ff","description":"A buoyant flower found in Prism Glacier.","effect":"+1 air jump for 20s","key":"airJumps","bonus":1.0,"duration":20},
	{"name":"Ember Pepper","color":"ff9355","description":"A fiery seed pod from Starwater.","effect":"+15% damage for 20s","key":"damage","bonus":.15,"duration":20},
	{"name":"Starfall Pearl","color":"d6b3ff","description":"A star-shaped shell holding a luminous pearl.","effect":"+25% enemy gold for 20s","key":"goldGain","bonus":.25,"duration":20},
	{"name":"Scrap Battery","color":"b6ff3a","description":"A leaking battery that still buzzes, from Thunder Dump.","effect":"+20% attack speed for 20s","key":"rate","bonus":.2,"duration":20}
]

static func value(game,key: String,base: float) -> float:
	var result=base
	for id in game.harvest_buffs:
		var entry=TYPES[int(id)]
		if entry.key!=key: continue
		result=result+entry.bonus if key in ["regen","airJumps"] else result*(1+entry.bonus)
	return result

static func tick(game,delta: float):
	for id in game.harvest_buffs.keys():
		game.harvest_buffs[id]-=delta
		if game.harvest_buffs[id]<=0: game.harvest_buffs.erase(id)

const PER_MAP=24

static func spawn(game):
	# One biome per map (big update MB): this map's own harvestables, PER_MAP of them.
	# Placed from the run's seed, as chests and barrels are: the shared rules.rng has
	# been drawn from differently on each co-op machine by the time a map starts, so
	# friends saw the plants (and the scenery that keeps clear of them) in different spots.
	var rng=RandomNumberGenerator.new();rng.seed=game.seed_value*37+game.realm*4099+11
	for biome in [game.world.biome_at(Vector3(100,0,0))]:
		var placed=0
		for attempt in range(3000):
			if placed>=PER_MAP: break
			var angle=rng.randf()*TAU
			var radius=rng.randf_range(12 if biome==0 else 76,RealmWorld.SPAWN_EXTENT-35)
			var p=Vector3(cos(angle)*radius,0,sin(angle)*radius)
			if game.world.biome_at(p)!=biome or radius>game.world.shore_radius(p)-24: continue
			if biome==3 and game.world.art.pyramids.occupied(p,4): continue
			if game.harvestables.any(func(h):return h.node.position.distance_to(p)<7): continue
			if game.world.landmarks.any(func(site):return Vector2(site.x-p.x,site.z-p.z).length()<16): continue
			p.y=game.world.height_at(p.x,p.z)
			var flat=true
			for offset in [Vector3(2,0,0),Vector3(-2,0,0),Vector3(0,0,2),Vector3(0,0,-2)]:
				if absf(game.world.height_at(p.x+offset.x,p.z+offset.z)-p.y)>.45: flat=false
			if not flat: continue
			var cell=Vector2i(floori(p.x/RealmWorld.CHUNK),floori(p.z/RealmWorld.CHUNK))
			if game.world.chunks.has(cell):
				var obstructed=false
				for child in game.world.chunks[cell].get_children():
					if child is Node3D and child.get_child_count()>0 and Vector2(child.global_position.x-p.x,child.global_position.z-p.z).length()<4: obstructed=true
				if obstructed: continue
			game.world.harvest_sites.append(p)
			var node=make_model(biome);game.add_child(node);node.position=p
			PotionBook.tag(node,TYPES[biome].effect,Color(TYPES[biome].color),1.35)
			game.harvestables.append({"node":node,"type":TYPES[biome],"biome":biome,"picked":false});placed+=1

static func pick(game,harvest: Dictionary):
	if harvest.is_empty() or harvest.get("picked",false) or not game.harvestables.has(harvest): return
	var entry=harvest.type;var id=int(harvest.biome);var p=harvest.node.position
	harvest.picked=true;harvest.node.queue_free();game.harvestables.erase(harvest)
	if id==0: game.heal(entry.bonus)
	elif id==2:
		game.stats.shield+=entry.bonus;game.shield_hp=minf(game.stats.shield,game.shield_hp+entry.bonus)
	else: game.harvest_buffs[id]=float(entry.duration)
	game.condition_times.harvest=game.elapsed
	HeroTricks.word(game,str(entry.effect).to_upper(),Color(entry.color).lightened(.3))
	game.sound.ui_effect("garden" if id in [0,1,3] else "magic")
	game.burst(p+Vector3.UP*.55,Color(entry.color),14)
	# Existing pot-economy upgrades now enhance harvest coins; no dead upgrade.
	game.spawn_pickup(p+Vector3.UP*.6,"gold",roundi(3*game.stats.potGold))

static func make_model(id: int) -> Node3D:
	var root=Node3D.new();root.name="Harvest"+str(id)
	if id==6:
		# Scrap Battery: a fat leaking cell with a glowing terminal (no glTF yet).
		ToonArt.tube(root,Color("2e3a2e"),Vector3(0,.42,0),.24,.26,.8)
		ToonArt.tube(root,Color("c9a23a"),Vector3(0,.62,0),.27,.27,.12)
		var glow=ToonArt.tube(root,Color("b6ff3a"),Vector3(0,.9,0),.08,.08,.16);glow.name="SpectralFlameTerminal"
		var paint: StandardMaterial3D=StandardMaterial3D.new();paint.albedo_color=Color("b6ff3a");paint.emission_enabled=true;paint.emission=Color("b6ff3a");paint.emission_energy_multiplier=2.5;glow.material_override=paint
		ToonArt.ball(root,Color("b6ff3a"),Vector3(.18,.04,.1),Vector3(.5,.04,.36))
		return root
	var model=StyleModel.new();model.setup("harvest_"+str(id));root.add_child(model)
	return root
