extends RefCounted

static func state(g) -> String:
	if g.events.get("guardian_defeated",false): return "cleared"
	if g.events.get("guardian_summoned",false): return "fighting"
	return "ready" if g.realm_bosses>=2 or g.realm_time>=RealmWorld.MAP_SECONDS else "sealed"

static func announce(g,title: String,subtitle: String):
	g.events.announcement=title;g.events.announcement_detail=subtitle;g.events.announcement_until=g.elapsed+5
	g.hit_shake=.8;g.vibrate(.5,.8,.35);g.sound.effect("horn",g.player.position)
	if g.coop.active and g.coop.hosting: g.coop.broadcast({"type":"journey_announcement","title":title,"detail":subtitle})

static func boss_arrived(g,enemy):
	enemy.freeze=2.5;enemy.contact=3
	enemy.title=BossBook.entry(int(enemy.boss_id)).name
	g.boss_name=enemy.title
	# Health and identity stay on the creature; attack ground marks carry the warning.
	g.sound.effect("horn",enemy.node.position)
	g.explosion_fx(enemy.node.position,8);g.burst(enemy.node.position+Vector3.UP*3,Color("f4cb80"),18)

static func activate(g):
	if g.realm==RealmWorld.ARENA: return
	if state(g)=="sealed": g.achievement_event("LOCKED_GATE");g.hud.tell("Defeat two wardens or survive until the Eclipse.",4);return
	if state(g)=="fighting": g.hud.tell("Defeat the portal guardian before travelling.",4);return
	if state(g)=="cleared":
		g.enter_realm(g.realm+1)
		return
	var before=g.enemies.size();g.spawn_enemy(15,true,g.gate_position,true)
	if g.enemies.size()==before: g.hud.tell("The portal is obstructed. Move into open ground and try again.");return
	var enemy=g.enemies[-1];enemy.guardian=true;enemy.maxHp*=1.6;enemy.hp=enemy.maxHp;enemy.damage*=1.2
	g.events.guardian_summoned=true;g.events.guardian_attack=g.realm_time+4
	g.gate.get_meta("marker").text="GUARDIAN AWAKENED"

static func tick(g):
	if g.realm==RealmWorld.ARENA:
		preload("res://scripts/final_arena.gd").tick(g);return
	if g.coop.active and not g.coop.hosting: return
	if g.realm_time>=RealmWorld.MAP_SECONDS and not g.events.get("eclipse",false):
		g.events.eclipse=true;g.events.eclipse_stage=0
		announce(g,"THE ECLIPSE","The portal awakens. Enemies grow stronger every 40 seconds.")
		g.sound.effect("blast",g.player.position);g.gate.get_meta("marker").text="SUMMON GUARDIAN"
	if g.events.get("eclipse",false):
		# Cadence 30->40 s (Dec 6 merged 48-run batch: 6-9 min eclipse-wall bucket
		# grew to 20/48 while clears stayed 3/48; slows escalation in that band).
		var stage=1+int((g.realm_time-RealmWorld.MAP_SECONDS)/40)
		if stage>int(g.events.get("eclipse_stage",0)):
			g.events.eclipse_stage=stage
			for enemy in g.enemies: EclipseCorruption.apply(enemy,stage)
			g.events.swarm_until=g.realm_time+12;g.events.wave_active=true;g.events.wave_budget=30+stage*5
			for i in range(4): g.spawn_enemy(22)
	if state(g)=="fighting" and g.realm_time>=float(g.events.get("guardian_attack",0)):
		g.events.guardian_attack=g.realm_time+8
		for i in range(6):
			var p=g.player.position+Vector3.RIGHT.rotated(Vector3.UP,i*TAU/7+g.realm_time)*6
			var dmg=roundi((22+g.tier*8)*g.realm_difficulty)
			g.warn_at(p,2.2,1.8,dmg,"void")
			if g.coop.active: g.coop.broadcast({"type":"hazard","realm":g.realm,"position":g.coop.array(p),"radius":2.2,"delay":1.8,"damage":dmg,"style":"void"})

static func defeated(g,enemy):
	if g.realm==RealmWorld.ARENA and enemy.get("boss_id",-1)==8:
		preload("res://scripts/final_arena.gd").defeated(g);return
	if enemy.get("guardian",false):
		g.events.guardian_defeated=true;g.gate.get_meta("marker").text="ENTER PORTAL"
		announce(g,"ISLAND LIBERATED","Return to the portal · "+("The red moon awaits" if g.realm==RealmWorld.ARENA-1 else "Next: "+RealmWorld.map_name(g.realm+1)))
	elif state(g)=="ready":
		g.gate.get_meta("marker").text="SUMMON GUARDIAN";announce(g,"THE PORTAL AWAKENS","Follow the gold beacon and summon this island's guardian")
