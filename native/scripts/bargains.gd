extends RefCounted
class_name Bargains

const LIST={
	"glass":["Glass Cannon","damage","+100% damage   /   −40% max HP"],
	"heart":["Golden Heart","goldGain","+100% enemy gold   /   −25% damage"],
	"crown":["Heavy Crown","armor","+30 armor   /   −25% speed"],
	"blood":["Blood Contract","lifesteal","+15 points lifesteal   /   No passive HP regen"],
	"engine":["Rusty Engine","rate","+45% attack speed   /   +20% spread (minimum 3°)"],
	"battery":["Overcharged Battery","shield","2× shield recharge   /   −30% max HP"],
	"disaster":["Lucky Disaster","luck","+35% luck   /   Party faces 35% more ordinary spawns"],
	"clock":["Broken Clock","rate","−30% spell cooldown   /   Party faces 20% faster enemies"],
	"glass_engine":["Glass Engine","multishot","Double projectile volleys. Hits jam weapons for 0.8s."],
	"second_shadow":["Second Shadow","rate","Repeat aimed auto-attacks after 1s."],
	"greed_reactor":["Greed Reactor","goldGain","+1% damage per 10 gold held, up to +50%."],
	"pocket_eclipse":["Pocket Eclipse","damage","Consume up to 3 ordinary foes within 6m every 12s."]
}
const SHARED=["clock","disaster"]

static func make(id):
	var spec=LIST[id]
	return {"id":"deal-"+id,"deal":id,"kind":"item","name":spec[0],"title":spec[0],"terms":spec[2],"family":"Bargain","tier":3,"strength":1.0,"effects":[{"key":spec[1],"amount":0.0}]}

static func affected(w):
	if w.get("turret",false): return false
	var kind=ContentExpansion.kind(w.id)
	return kind in ["gun","shotgun","harpoon","boomerang","disc"] or w.id in WeaponActs.KEEP

static func spread(g,angle):
	if not g.deals.has("engine"): return angle
	return angle*1.2 if absf(angle)>.044 else (.053 if g.rules.rng.randf()<.5 else -.053)

static func valid(id,hero,weapons,stats,owned):
	if owned.has(id): return false
	if id in ["glass","battery","blood"] and HeroRules.no_health(hero): return false
	match id:
		"glass_engine": return HeroRules.hero_id(hero)=="clutch" or weapons.any(func(w):return projectile(w))
		"second_shadow": return HeroRules.hero_id(hero)!="clutch" and weapons.any(func(w):return echoes(w))
		"battery": return stats.get("shield",0)>0
		"clock": return weapons.any(func(w):return ContentExpansion.kind(w.id) in SkillBook.KINDS)
		"engine": return stats.get("rate",0)<18 and weapons.any(affected)
		"blood": return stats.get("lifesteal",0)<.4 and weapons.any(func(w):return UpgradeFit.affects("lifesteal",w))
	return true

static func projectile(w):
	return w.id in WeaponActs.KEEP or ContentExpansion.kind(w.id) in ["gun","shotgun","harpoon","rocket","poison","dice","disc","boomerang","bubble","turret"]

static func echoes(w):
	return not w.get("turret",false) and not WeaponActs.passive(w) and ContentExpansion.kind(w.id) not in ["saw","flowers"]

static func greed(gold):
	return clampi(floori(gold/10.),0,50)

static func adjust(deals,key,value):
	match key:
		"damage": return value*(2.0 if deals.has("glass") else 1.0)*(.75 if deals.has("heart") else 1.0)
		"armor": return value+(30 if deals.has("crown") else 0)
		"speed": return value*(.75 if deals.has("crown") else 1.0)
		"regen": return 0.0 if deals.has("blood") else value
		"lifesteal": return minf(.4,value+.15) if deals.has("blood") else value
		"rate": return minf(18,value*1.45) if deals.has("engine") else value
		"luck": return value+(.35 if deals.has("disaster") else 0.0)
	return value

static func capacity(deals):
	return (.6 if deals.has("glass") else 1.0)*(.7 if deals.has("battery") else 1.0)

static func toggle(g,id,on):
	if id=="second_shadow": g.shadow_shots.clear()
	if id=="glass_engine": g.jam_until=0.
	if id=="pocket_eclipse": g.consume_at=g.realm_time+12.
	var base=g.stats.maxHp/capacity(g.deals)
	if on: g.deals[id]=true
	else: g.deals.erase(id)
	g.stats.maxHp=maxf(1,base*capacity(g.deals))
	g.hp=minf(g.hp,g.stats.maxHp)
	if id in SHARED: g.update.share_deal(id,on)

static func apply(g,effects):
	var scale=capacity(g.deals)
	# Track each recyclable stack's contribution through later multipliers and caps.
	for prior in g.owned:
		if not prior.has("salvage_delta"): continue
		var key=prior.effects[0].key
		if not effects.any(func(effect):return effect.key==key): continue
		var without=g.stats.duplicate()
		without[key]-=prior.salvage_delta
		g.rules.apply_effects(without,effects)
		prior.salvage_without=without[key]
	g.stats.maxHp/=scale
	g.rules.apply_effects(g.stats,effects)
	g.stats.maxHp=maxf(1,g.stats.maxHp*scale)
	for prior in g.owned:
		if prior.has("salvage_without"):
			prior.salvage_delta=g.stats[prior.effects[0].key]-prior.salvage_without
			prior.erase("salvage_without")

static func preview(g,id):
	if id=="greed_reactor": return "%d gold  ·  +%d%% damage" % [g.gold,greed(g.gold)]
	var changed=g.deals.duplicate()
	if changed.has(id): changed.erase(id)
	else: changed[id]=true
	var values=[]
	for key in ["maxHp","armor","speed","damage","lifesteal","regen","luck","rate"]:
		var a=adjust(g.deals,key,g.stats[key])
		var b=adjust(changed,key,g.stats[key])
		if key=="maxHp": b=a*capacity(changed)/capacity(g.deals)
		if a!=b: values.append("%s %.2f → %.2f" % [key,a,b])
	if id=="clock" or id=="battery":
		var removing=g.deals.has(id)
		if id=="battery":
			var rate=maxf(2,g.stats.shield*.1)
			values.append("Shield/s %.1f → %.1f after 4s" % [rate*(2 if removing else 1),rate*(1 if removing else 2)])
		else:
			for w in g.equipped:
				if ContentExpansion.kind(w.id) in SkillBook.KINDS:
					var delay=WeaponActs.pace(w)/(w.rate*g.stat("rate"))
					values.append("%s %.2fs → %.2fs" % [w.name,delay*(.7 if removing else 1),delay*(1 if removing else .7)])
	return "    ".join(values)

static func inject(g,options,excluded):
	if not g.offer_elite or g.offer_source!="chest" or g.offer_kind!="item" or options.size()<2: return options
	var rng=RandomNumberGenerator.new()
	rng.seed=g.seed_value+g.realm*209+g.run_chests*13+g.offer_rerolls
	if rng.randf()>.35: return options
	var pool=LIST.keys().filter(func(id):return not (g.coop.active and id in SHARED) and not g.rules.banished.has(LIST[id][1]) and not excluded.has("deal-"+id) and valid(id,g.hero,g.equipped,g.stats,g.deals))
	if not pool.is_empty():
		# Event chests reserve the last slot for their guaranteed mutation.
		var slot=-2 if g.offer_event and options[-1].kind=="mutation" else -1
		options[slot]=make(pool[rng.randi_range(0,pool.size()-1)])
	return options
