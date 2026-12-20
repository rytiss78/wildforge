extends RefCounted
class_name WeatherBook

# Per-map weather (user, December 8): every map rolls one light weather from a
# small table for its biome (rain in Puffcap Marsh, a sugar storm in Candy
# Hell, and so on). A weather only tweaks the looks (the world's particles,
# plus a HUD chip) and applies stat-card modifiers. "Traction" is a handling
# value, not a stat key: like the White Supra's drift grip (HeroPlay.drive)
# and the ice floors (BiomeMechanics.steer), low traction keeps the hero's
# momentum through turns. The roll comes from the run seed and the map index,
# so every co-op peer rolls the same weather without a network message.
# The Red Moon and the endless Eclipse roll nothing.

# Per-biome option tables: [weather id, weight].
const TABLE={
	0:[["clear",55],["drizzle",45]],
	1:[["rain",55],["mist",45]],
	2:[["clear",55],["stardust",45]],
	3:[["clear",50],["gale",50]],
	4:[["sugarstorm",55],["emberfall",45]],
	5:[["clear",50],["ionstorm",50]],
	6:[["clear",50],["rustfall",50]],
}
# One modifier per weather: stat-card effects ({key, amount, mode}, the usual
# rules.apply_effects shape) plus an optional "slide" handling value (0 grips
# normally; higher keeps momentum through turns) and a "look" for the world's
# particles (amount, color, gravity, particle radius/height).
const MODS={
	"clear":{},
	"drizzle":{"name":"Drizzle","chip":"DRIZZLE · Slippery: light traction loss, +5% crit","intro":"DRIZZLE · Slippery: light traction loss, +5% crit","slide":.2,"effects":[{"key":"crit","amount":.05,"mode":"add"}],"look":{"amount":60,"color":"a8c8d8","gravity":Vector3(2,-9,1),"radius":.015,"height":.5}},
	"rain":{"name":"Rain","chip":"RAIN · Slippery: -10% traction, +10% crit","intro":"RAIN · Slippery: -10% traction, +10% crit","slide":.4,"effects":[{"key":"crit","amount":.10,"mode":"add"}],"look":{"amount":220,"color":"8fb8cc","gravity":Vector3(3,-14,1),"radius":.02,"height":.9}},
	"mist":{"name":"Mist","chip":"MIST · Evasive: +8% evasion","intro":"MIST · Evasive: +8% evasion","effects":[{"key":"dodge","amount":.08,"mode":"add"}],"look":{"amount":120,"color":"cfd8d0","gravity":Vector3(1,-.6,0),"radius":.05,"height":.18}},
	"stardust":{"name":"Stardust","chip":"STARDUST · Lucky: +10% treasure luck","intro":"STARDUST · Lucky: +10% treasure luck","effects":[{"key":"luck","amount":.1,"mode":"add"}],"look":{"amount":90,"color":"d8ccf0","gravity":Vector3(0,-1.2,0),"radius":.03,"height":.2}},
	"gale":{"name":"Gale","chip":"GALE · Rushing wind: +10% move speed","intro":"GALE · Rushing wind: +10% move speed","effects":[{"key":"speed","amount":.1,"mode":"multiply"}],"look":{"amount":140,"color":"e8f2f4","gravity":Vector3(6,-2,3),"radius":.02,"height":.5}},
	"sugarstorm":{"name":"Salt Squall","chip":"SALT SQUALL · Brine: -10% speed, light traction loss","intro":"SALT SQUALL · Brine: -10% speed, light traction loss","slide":.15,"effects":[{"key":"speed","amount":-.1,"mode":"multiply"}],"look":{"amount":260,"color":"ffd9ec","gravity":Vector3(2,-10,1),"radius":.03,"height":.35}},
	"emberfall":{"name":"Ember Fall","chip":"EMBER FALL · Hot blood: +10% damage","intro":"EMBER FALL · Hot blood: +10% damage","effects":[{"key":"damage","amount":.1,"mode":"multiply"}],"look":{"amount":120,"color":"ff9a5a","gravity":Vector3(2,-8,0),"radius":.025,"height":.25}},
	"ionstorm":{"name":"Ion Storm","chip":"ION STORM · Overclocked: +10% fire rate","intro":"ION STORM · Overclocked: +10% fire rate","effects":[{"key":"rate","amount":.1,"mode":"multiply"}],"look":{"amount":150,"color":"b38cff","gravity":Vector3(-2,3,0),"radius":.04,"height":.3}},
	"rustfall":{"name":"Rust Fall","chip":"RUST FALL · Gritty: +5 armor","intro":"RUST FALL · Gritty: +5 armor","effects":[{"key":"armor","amount":5.0,"mode":"add"}],"look":{"amount":110,"color":"d8925a","gravity":Vector3(1.5,-1.6,.6),"radius":.03,"height":.2}},
}

# The deterministic per-map roll. Same seed and map always give the same
# weather, so co-op peers agree without a broadcast.
static func roll(seed_value: int,realm: int) -> Dictionary:
	if realm>=RealmWorld.ARENA: return {}
	var options: Array=TABLE.get(RealmWorld.biome_of(realm),[])
	if options.is_empty(): return {}
	var rng=RandomNumberGenerator.new()
	rng.seed=seed_value*31+realm*7919+17
	var total=0
	for option in options: total+=int(option[1])
	var pick=rng.randi_range(1,maxi(1,total))
	for option in options:
		pick-=int(option[1])
		if pick<=0:
			var weather: Dictionary=MODS.get(str(option[0]),{}).duplicate(true)
			weather["id"]=str(option[0])
			return weather
	return {}

# The weather's stat-card modifiers, applied like the other value layers of
# Game.stat (harvest, conditional, potion), with the same percent caps.
static func value(game,key: String,base: float) -> float:
	var weather: Dictionary=game.weather
	if weather.is_empty(): return base
	var result=base
	for effect in weather.get("effects",[]):
		if str(effect.get("key",""))!=key: continue
		var amount=float(effect.get("amount",0))
		result=result+amount if str(effect.get("mode","add"))=="add" else result*(1.0+amount)
	if key=="crit": result=minf(result,.85)
	if key=="dodge": result=minf(result,.65)
	if key=="speed": result=maxf(result,0.0)
	return result

# Wet-weather handling: low traction keeps momentum through turns, like the
# ice floors and the Eclipse drift. Only on the ground; the air never slips.
static func grip(game,running: Vector3,previous: Vector3,delta: float) -> Vector3:
	if game.hero.id=="white-supra": return running
	var slide=float(game.weather.get("slide",0))
	if game.realm==3: slide=maxf(slide,.56)
	if slide<=0.0 or not game.player.is_on_floor(): return running
	var want=Vector3(running.x,0,running.z)
	var now=Vector3(previous.x,0,previous.z)
	var blended=now.lerp(want,1.0-exp(-delta*lerpf(10.0,2.0,slide)))
	return Vector3(blended.x,running.y,blended.z)
