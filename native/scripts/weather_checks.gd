extends RefCounted

# Per-map weather (December 8): the roll is deterministic per seed and map and
# varies across seeds, every biome has a table, the stat modifiers flow through
# the usual stat path, low traction keeps momentum, and enter_realm wires the
# roll into the world (a "clear" roll suppresses the biome's own particles).
static func run(game: Node3D) -> Dictionary:
	var checks={}
	checks.weather_roll_deterministic=WeatherBook.roll(game.seed_value,1)==WeatherBook.roll(game.seed_value,1)
	checks.weather_no_arena=WeatherBook.roll(game.seed_value,RealmWorld.ARENA).is_empty()
	var seen={}
	for s in range(40): seen[WeatherBook.roll(s,1).get("id","")]=true
	checks.weather_roll_varies=seen.has("rain") and seen.has("mist")
	checks.weather_tables=range(RealmWorld.BIOME_COUNT).all(func(biome):return WeatherBook.TABLE.has(biome))
	checks.weather_mods_complete=WeatherBook.TABLE.values().all(func(options):return options.all(func(option):return WeatherBook.MODS.has(str(option[0]))))
	# The stat-card modifiers through the usual stat path, with the percent caps.
	game.weather={}
	var crit_before=game.stat("crit");var speed_before=game.stat("speed")
	game.weather={"effects":[{"key":"crit","amount":.10,"mode":"add"}]}
	checks.weather_crit_mod=is_equal_approx(game.stat("crit"),crit_before+.10)
	game.weather={"effects":[{"key":"speed","amount":-.1,"mode":"multiply"}]}
	checks.weather_speed_mod=is_equal_approx(game.stat("speed"),speed_before*.9)
	game.weather={"effects":[{"key":"crit","amount":.9,"mode":"add"}]}
	checks.weather_crit_cap=game.stat("crit")<=.85
	game.weather={}
	# Traction: a slide keeps momentum through a stop; without weather the grip
	# kills it at once. The hero must actually stand on the ground to slip.
	game.clear_entities();game.spawn_clock=1e9;game.mode="playing";game.realm_time=0.0;game.invulnerable=0.0
	game.player.position=Vector3(0,game.world.height_at(0,0)+.05,0);game.player.velocity=Vector3.ZERO;game.knock_velocity=Vector3.ZERO
	for i in range(4): game._physics_process(1.0/60.0)
	checks.weather_grounded=game.player.is_on_floor()
	game.player.velocity=Vector3(8,0,0)
	game.weather={"slide":.4}
	var slipped=WeatherBook.grip(game,Vector3.ZERO,game.player.velocity,.1)
	checks.weather_slide_keeps_speed=Vector2(slipped.x,slipped.z).length()>3.0
	game.weather={}
	var gripped=WeatherBook.grip(game,Vector3.ZERO,game.player.velocity,.1)
	checks.weather_grip_normal=gripped.is_zero_approx()
	# enter_realm rolls the map's weather, hands it to the world and the chip;
	# a clear roll suppresses the biome's own particles for that map.
	var realm=game.realm
	game.enter_realm(1,false)
	checks.weather_enter_rolls=not game.weather.is_empty() and game.weather.has("id") and game.world.weather_state==game.weather
	game.world.weather_state={"id":"clear"};game.world.weather_applied={}
	game.world.weather_tick(.05,game.player.position)
	checks.weather_clear_suppresses=not game.world.weather.emitting
	game.world.weather_state=game.weather;game.world.weather_applied={}
	game.world.weather_tick(.05,game.player.position)
	checks.weather_emits_with_roll=game.world.weather.emitting
	game.enter_realm(realm,false)
	checks.weather_realm_restored=game.realm==realm and game.world.weather_state==game.weather
	game.player.velocity=Vector3.ZERO
	return checks