extends RefCounted

static func run(game: Node3D):
	AudioServer.set_bus_volume_db(0,-80)
	game.start_run(407);game.set_physics_process(false)
	game.spawn_clock=99999;game.invulnerable=10000;game.xp=0
	var expansion=await preload("res://scripts/content_expansion_checks.gd").run(game)
	game.equipped.clear();game.clear_entities();game.mode="playing"
	var checks=expansion
	checks.world_dimensions=RealmWorld.EXTENT==400 and RealmWorld.SPAWN_EXTENT==370
	var coast=game.world.shore_radius(Vector3.RIGHT)
	checks.boundary=not game.world.dangerous(Vector3(coast-15,0,0)) and game.world.dangerous(Vector3(coast+8,0,0))
	# No sea since October 31: the island floats, with a rounded rim and a hanging belly.
	checks.floating_rim=not game.world.has_node("DeadlySea") and game.world.has_node("RimWall") and game.world.compute_height_at(coast+Underside.RIM,0)<game.world.height_at(coast-8,0)-Underside.THICK*.8 and game.world.under_height(coast-40,0)<game.world.compute_height_at(coast+Underside.RIM,0)-5
	var jump_stats=game.stats.duplicate(true)
	var boots=game.rules.data.loot.filter(func(i):return i.id=="jump-boots-item")[0]
	game.rules.apply_effects(jump_stats,boots.effects)
	checks.jump_height_multiplier=is_equal_approx(jump_stats.jumpHeight,game.stats.jumpHeight*1.2)
	checks.extra_air_jump=game.rules.data.loot.any(func(i):return i.id=="extra-hop-item" and i.effects[0].key=="airJumps" and i.effects[0].amount==1)
	game.hud.update(0)
	var minimap=game.hud.map_view
	checks.minimap_no_fog=minimap.terrain!=null
	var map_colors={}
	for biome in range(RealmWorld.BIOME_COUNT):
		var angle=(biome+.5)*RealmWorld.BIOME_ARC-float(game.world.seed_value%23)*.03-game.realm*.4
		var pixel=Vector2(cos(angle),sin(angle))*56+Vector2(128,128)
		var color=minimap.terrain.get_image().get_pixel(int(pixel.x),int(pixel.y))
		checks.minimap_no_fog=checks.minimap_no_fog and color.a==1 and color.get_luminance()>.025
		map_colors[color.to_html()]=true
	checks.minimap_biome_palette=map_colors.size()>=1 and game.world.biome_at(Vector3(120,0,40))==RealmWorld.biome_of(game.realm)
	checks.minimap_interactions=minimap.interactables.any(func(i):return i.kind=="merchant") and minimap.interactables.any(func(i):return i.kind=="supply") and not minimap.interactables.any(func(i):return i.kind=="landmark")
	checks.rare_boxes=game.rules.chest_price(0)==30 and RunRules.WEAPON_CAP==4
	var unique_ids={}
	for a in game.career.achievements: unique_ids[a.id]=true
	checks.achievements=game.career.achievements.size()==91 and unique_ids.size()==91
	game.clear_entities();game.spawn_formation()
	var formation=game.enemies.filter(func(enemy):return int(enemy.get("formation_id",-1))>0)
	checks.enemy_formation=formation.size()==3 and formation.map(func(enemy):return enemy.formation_id).all(func(id):return id==formation[0].formation_id) and formation[0].get("formation_name","") in ["WEDGE","LINE","RING"]
	if not formation.is_empty():
		var formation_before=float(game.career.data.total.get("formation_breaks",0));game.kill_enemy(formation[0],"diagnostic")
		checks.formation_progress=float(game.career.data.total.get("formation_breaks",0))==formation_before+1
	else: checks.formation_progress=false
	game.clear_entities()
	checks.single_bonus=game.rules.data.loot.all(func(i):return i.effects.size()==1)
	checks.no_community=not game.hud.has_method("community_menu")
	game.spawn_enemy(8);game.spawn_enemy(12,true)
	var ordinary=game.enemies[0];var boss=game.enemies[1]
	ordinary.node.position=Vector3(3,0,0);boss.node.position=Vector3(10,0,0)
	checks.boss_priority=game.nearest_enemy(Vector3(0,1,0),30)==boss
	checks.out_of_range_boss=game.nearest_enemy(Vector3(0,1,0),5)==ordinary
	checks.melee_reach=game.nearest_melee(Vector3(0,1,0),3)==ordinary
	boss.node.position=Vector3(5,0,0)
	checks.melee_boss_priority=game.nearest_melee(Vector3(0,1,0),4)==boss
	boss.node.position=Vector3(5,20,0)
	checks.melee_flying=game.nearest_melee(Vector3(0,1,0),4)==ordinary
	game.clear_entities();game.spawn_clock=99999
	# Body pursuit, a real wall, dense spacing and frozen/paused clocks.
	game.spawn_enemy(9);ordinary=game.enemies[0];ordinary.node.position=Vector3(8,.1,0)
	ordinary.behavior="chase";ordinary.flying=false;ordinary.speed=5;ordinary.hp=10000;ordinary.freeze=0
	game.player.position=Vector3(0,.1,0);game.player.velocity=Vector3.ZERO
	var wall=StaticBody3D.new();wall.collision_layer=1;game.add_child(wall)
	var collider=CollisionShape3D.new();var box=BoxShape3D.new();box.size=Vector3(2,4,3)
	collider.shape=box;wall.add_child(collider);wall.position=Vector3(4,2,0)
	var moved=ordinary.node.position
	for i in range(480):
		await game.get_tree().physics_frame
		game.update_combat(1.0/60)
	print("WALL_RESULT "+str(ordinary.node.position)+" radius "+str(ordinary.radius)+" wall "+str(ordinary.get("wall_direction",Vector3.ZERO)))
	checks.wall_pursuit=ordinary.node.position.distance_to(game.player.position)<3 and ordinary.node.position.distance_to(moved)>4
	# Enemy now climbs over walls - verify it reached the player after climbing.
	checks.contact_collision=Vector2(ordinary.node.position.x,ordinary.node.position.z).length()<1.5
	wall.queue_free();await game.get_tree().physics_frame
	# On open ground, away from walls and heroes, it glides along the terrain
	# without a physics sweep (CrowdMover) and still closes in.
	var glide_from=Vector3(16,0,6);glide_from.y=game.world.height_at(glide_from.x,glide_from.z);ordinary.node.position=glide_from;ordinary.vertical=0.0
	var glided_before=CrowdMover.glided
	for i in range(60):
		await game.get_tree().physics_frame;game.update_combat(1.0/60)
	var glide_at=ordinary.node.position
	checks.crowd_glides=CrowdMover.glided>glided_before+5 and glide_at.distance_to(game.player.position)<glide_from.distance_to(game.player.position)-3 and absf(glide_at.y-game.world.height_at(glide_at.x,glide_at.z))<.05
	ordinary.freeze=3;var frozen=ordinary.node.position
	for i in range(15):
		await game.get_tree().physics_frame;game.update_combat(1.0/60)
	checks.freeze=Vector2(ordinary.node.position.x-frozen.x,ordinary.node.position.z-frozen.z).length()<.05
	game.mode="paused";var attack=ordinary.attack;var freeze=ordinary.freeze;var clock=game.realm_time
	game._physics_process(.5)
	checks.pause=ordinary.attack==attack and ordinary.freeze==freeze and game.realm_time==clock
	game.mode="playing";game.clear_entities()
	game.spawn_pickup(Vector3(7,.3,0),"xp",2);game.spawn_pickup(Vector3(7.5,.3,0),"xp",3)
	game.spawn_pickup(Vector3(7,.3,0),"gold",4);game.spawn_pickup(Vector3(7.4,.3,0),"gold",5)
	game.spawn_pickup(Vector3(7,5,0),"xp",11)
	for pickup in game.pickups:
		pickup.settled=true;pickup.attracted=false;pickup.base_y=0 if pickup.node.position.y<1 else 5
		pickup.node.position=Vector3(7+randf()*.4,pickup.base_y+.3,0)
	game.merge_xp_orbs()
	checks.merge_conservation=game.pickups.size()==3 and is_equal_approx(game.pickups.filter(func(p):return p.kind=="xp").reduce(func(v,p):return v+p.value,0),16) and game.pickups.filter(func(p):return p.kind=="gold")[0].value==9
	checks.merge_units=game.pickups.filter(func(p):return p.kind=="gold")[0].units==2
	game.spawn_pickup(Vector3(12,.3,0),"gold",7)
	var distant=game.pickups[-1];distant.node.position=Vector3(12,.3,0);distant.settled=true;distant.base_y=0
	game.merge_xp_orbs()
	checks.distant_coin_merge=game.pickups.filter(func(p):return p.kind=="gold").size()==1 and game.pickups.filter(func(p):return p.kind=="gold")[0].value==16 and game.pickups.filter(func(p):return p.kind=="gold")[0].units==3
	game.spawn_pickup(Vector3(12,.3,0),"xp",7)
	distant=game.pickups[-1];distant.node.position=Vector3(12,.3,0);distant.settled=true;distant.base_y=0
	game.merge_xp_orbs()
	checks.distant_xp_merge=game.pickups.filter(func(p):return p.kind=="xp").size()==2 and game.pickups.filter(func(p):return p.kind=="xp").reduce(func(v,p):return v+p.value,0)==23


	game.clear_entities();game.update.realm_started()
	game.gold=500;game.mode="merchant";var gold=game.gold
	game.update.purchase(1);var owned=game.owned.size()
	game.update.purchase(1)
	checks.merchant_once=game.gold==gold-game.update.merchant_price(1) and game.owned.size()==owned
	game.hud.close();game.offer_kind="skill";game.offer_source="level";game.mode="offer"
	game.offers=game.rules.offers("skill",0,false,game.stats,game.equipped)
	var charges=game.update.banish_charges
	var banned=game.offers[0].effects[0].key;game.update.banish(0)
	checks.banish=charges==5 and game.update.banish_charges==charges-1 and game.rules.banished.has(banned)
	for i in range(30):
		checks.banish=checks.banish and game.rules.offers("skill",0,false,game.stats,game.equipped).all(func(item):return item.kind=="weapon" or item.effects[0].key!=banned)
	var banishes=game.rules.banished.duplicate()
	game.rules.banished=game.rules.data.loot.map(func(i):return i.effects[0].key)
	checks.exhausted_pool=game.rules.offers("skill",0,false,game.stats,game.equipped).size()==5
	game.rules.banished=banishes;game.hud.close()
	# Starfall crash (December 6): one per island on the far rim; the impact
	# draws a swarm and gold, and digging the crater opens one event chest.
	game.clear_entities()
	game.update.realm_started()
	checks.crash_scheduled=game.update.crash_state=="idle" and game.update.crash_at>0 and game.update.crash_position.length()>RealmWorld.RIM_START
	game.update.crash_at=game.realm_time
	game.update.crash_step(.016)
	checks.crash_falls=game.update.crash_state=="falling" and is_instance_valid(game.update.crash)
	game.update.crash.position=game.update.crash_position+Vector3(0,1.0,0)
	var before_impact=game.enemies.size()
	game.update.crash_step(.016)
	checks.crash_impact=game.update.crash_state=="open" and game.enemies.size()>=before_impact+6 and game.pickups.filter(func(p):return p.kind=="gold").size()>=5
	var chests_before=game.chests.size()
	game.update.claim_crash()
	checks.crash_claimed=game.update.crash_claimed and game.chests.size()==chests_before+1 and game.chests[-1].node.position.distance_to(game.update.crash_position)<.5
	game.update.claim_crash()
	checks.crash_once=game.chests.size()==chests_before+1
	# Banish through the offer screen's own button on a real level-up offer: the
	# replacement set keeps its mutations, and a banished mutation never returns.
	game.mode="playing";game.hp=game.stats.maxHp;game.level=3;game.level_choice_cooldown=0;game.xp=game.xp_target
	game.level_up();game.level_reveal=0.0;game._process(.016)
	var mutation_slot=game.offers.map(func(i):return i.kind).find("mutation")
	var banish_button=game.hud.find_children("*","Button",true,false).filter(func(b):return b.is_visible_in_tree() and b.text.begins_with("Banish selected"))
	checks.banish_level_offer=game.mode=="offer" and mutation_slot>=0 and not banish_button.is_empty()
	if checks.banish_level_offer:
		var banned_mutation=str(game.offers[mutation_slot].id).trim_prefix("mut:")
		# The replaced panel is freed at the end of the frame; press the newest one.
		game.update.focused_offer=mutation_slot;banish_button.back().pressed.emit()
		checks.banish_keeps_mutations=game.offers.filter(func(i):return i.kind=="mutation").size()==1
		checks.banish_mutation_gone=game.rules.banished.has("mut:"+banned_mutation) and not game.offers.any(func(i):return i.id=="mut:"+banned_mutation)
		for i in range(40): checks.banish_mutation_gone=checks.banish_mutation_gone and MutationBook.roll(game,[]).get("id","")!="mut:"+banned_mutation
	game.rules.banished=banishes;game.hud.close();game.mode="playing"
	# Dashing ignores enemy bodies (live crowds can pin a walking hero; bot runs
	# showed 3 of 8 first-minute deaths without this) and collides again after.
	game.mode="playing";game.dash_cooldown=0.0;game.invulnerable=5.0;game.dash()
	game._physics_process(1.0/60.0)
	var through=game.player.collision_mask&4==0
	for i in range(20): game._physics_process(1.0/60.0)
	checks.dash_through_enemies=through and game.player.collision_mask==13
	# Rift Dash (October 26): the dash pops the hero out well ahead and blasts the start.
	game.spawn_enemy(8);var rift_target=game.enemies[-1];var rift_start=game.player.position
	rift_target.node.position=rift_start+Vector3(.8,0,.8);rift_target.hp=1e6;rift_target.maxHp=1e6;rift_target.freeze=5
	game.stats.riftDash=1.0;game.dash_cooldown=0.0;game.invulnerable=5.0;var effects_before=game.effects.size()
	game.dash()
	var rift_moved=Vector2(game.player.position.x-rift_start.x,game.player.position.z-rift_start.z).length()
	checks.rift_report=game.damage_sources.get("effect:rift_dash",0)>0
	checks.rift_dash=rift_moved>=4.0 and rift_target.hp<1e6 and game.effects.size()>=effects_before+2
	game.stats.riftDash=0.0
	for i in range(20): game._physics_process(1.0/60.0)
	game.invulnerable=0.0
	# Creature voices (October 26): every species speaks, every line loads, bosses
	# keep their own voices, and a kill through the real path plays a death line.
	var voiced=true
	for index in range(60): voiced=voiced and not CreatureVoice.voice_of({"model":"creature_%d_%d" % [index/10,index%10]}).is_empty()
	var lines=true
	for voice in ["squeak","gibber","burp","growl","honk","hiss","warble","groan"]:
		for cue in ["chat","hurt","die"]:
			for n in range(2):
				var line=load(CreatureVoice.PATH+"%s-%s-%d.wav" % [voice,cue,n])
				lines=lines and line is AudioStreamWAV and line.get_length()>.1 and line.get_length()<2.0
	for cue in ["roar","sing","bravo","boo"]: lines=lines and load(CreatureVoice.PATH+"noggin-"+cue+".wav") is AudioStreamWAV
	checks.creature_voices=voiced and lines and CreatureVoice.voice_of({"model":"creature_0_0","boss":true}).is_empty()
	# Busy-audio limiter (October 31): one sound twice in a frame plays once; a burst
	# of enemy sounds plays one; creature pool is two voices.
	var sfx_first=game.sound.effect("deploy",game.player.position);var sfx_second=game.sound.effect("deploy",game.player.position)
	game.sound.enemy_last=-100.0;game.sound.enemy_channels=[]
	for i in range(12): game.sound.enemy_effect("enemy-shot",game.player.position)
	checks.audio_limiter=(sfx_first!=null or float(game.sound.settings.sfx)<=0) and sfx_second==null and game.sound.enemy_channels.size()<=1 and game.sound.creature_pool.size()==2
	game.spawn_enemy(6);var talker=game.enemies[-1];talker.elite=true;CreatureVoice.last_voice=-100.0
	for channel in game.sound.creature_pool: channel.stop();channel.stream=null
	game.kill_enemy(talker,"hit")
	checks.creature_death_voice=game.sound.creature_pool.any(func(c):return c.stream!=null and c.stream.resource_path.contains("-die-"))
	# Combo meter (October 29): real kills raise it, a hit that costs health breaks it,
	# the best of the run stays.
	game.hud.combo.reset()
	for i in range(4):
		game.spawn_enemy(6);game.kill_enemy(game.enemies[-1],"hit")
	var combo_up=game.hud.combo.count==4 and game.hud.combo.number.visible
	var combo_dodge=game.stats.get("dodge",0.0);game.stats.dodge=0.0;game.shield_hp=0.0
	game.invulnerable=0.0;var combo_hp=game.hp;game.take_damage(1.0,game.player.position+Vector3(2,0,0));game.stats.dodge=combo_dodge
	checks.combo_meter=combo_up and game.hp<combo_hp and game.hud.combo.count==0 and game.hud.combo.best==4 and game.hud.combo.lost.text.contains("4")
	game.hp=combo_hp;game.invulnerable=5.0
	# Red barrels (October 29): placed on the island; a shot lights one, its blast
	# hurts an enemy and the hero, and sets off the barrel beside it.
	var placed=game.barrels.size()
	if placed<2: ExplosiveBarrels.setup(game)
	placed=game.barrels.size()
	var first_barrel=game.barrels[0];var second_barrel=game.barrels[1];var spot=game.player.position+Vector3(3.5,0,0)
	first_barrel.node.position=spot;second_barrel.node.position=spot+Vector3(4.5,0,0)
	game.spawn_enemy(6);var blasted=game.enemies[-1];blasted.node.position=spot+Vector3(0,0,1.5);blasted.hp=1e6;blasted.maxHp=1e6
	game.stats.dodge=0.0;game.shield_hp=0.0;game.invulnerable=0.0;var barrel_hp=game.hp
	ExplosiveBarrels.shot(game,spot+Vector3(-2,.6,0),spot+Vector3(2,.6,0))
	var lit=float(first_barrel.fuse)>=0
	for i in range(40):
		ExplosiveBarrels.tick(game,1.0/60.0)
		game.invulnerable=0.0
	checks.barrels=placed>=ExplosiveBarrels.SPOTS and lit and blasted.hp<1e6 and game.hp<barrel_hp and not game.barrels.has(first_barrel) and not game.barrels.has(second_barrel)
	# Slot-machine rolls (November 2): reels stop left to right, a legendary or
	# epic reel crawls longer before stopping, every reel ends on its prize, and
	# the slot sounds exist; a level-up card is not pickable while it spins.
	var slot_items=[]
	for slot_tier in [0,1,3,0,2]: slot_items.append({"id":"maxHp","name":"Test","kind":"item","tier":slot_tier,"effects":[{"key":"maxHp","amount":1,"mode":"add"}]})
	var slot_show=ChestShow.new();slot_show.setup(slot_items,3.0)
	var slot_order=range(4).all(func(k):return float(slot_show.stops[k])<float(slot_show.stops[k+1]))
	var slot_land=range(5).all(func(k):return is_equal_approx(slot_show.reel_pos(k,float(slot_show.stops[k])),float(slot_show.strips[k].size()-1)) and int(slot_show.strips[k][-1])==k)
	var slot_sounds=["slot-spin","slot-stop-0","slot-stop-1","slot-stop-2","slot-stop-3","slot-tension","slot-jackpot"].all(func(n):return ResourceLoader.exists("res://assets/audio/effects/"+n+".wav"))
	checks.slot_reels=slot_order and slot_land and float(slot_show.decels[2])>float(slot_show.decels[0])*2.0 and float(slot_show.decels[4])>float(slot_show.decels[0]) and slot_sounds and float(slot_show.stops[4])<=3.0
	slot_show.free()
	# Big update MB: four weapon slots and four card slots; items uncapped.
	# Full weapon slots: no other weapon is offered. Full card slots: only
	# levels of the held cards. Chests hold items only (no card stats, no
	# weapon upgrades). A taken card counts a level.
	var hand=game.rules.data.weapons.filter(func(w):return not w.get("turret",false)).slice(0,4).map(func(w):var copy=w.duplicate(true);copy.rank=1;return copy)
	var held={"damage":2,"maxHp":1,"speed":1,"crit":1}
	var mb_weapons=true;var mb_cards=true;var mb_fresh_card=false;var mb_fresh_weapon=false
	for k in range(40):
		for offer in game.rules.level_offers(0.3,game.stats,hand,held):
			if offer.kind=="weapon" and not hand.any(func(w):return w.id==offer.id): mb_weapons=false
			if offer.kind=="card" and not held.has(offer.stat): mb_cards=false
		for offer in game.rules.level_offers(0.3,game.stats,hand.slice(0,2),{"damage":1}):
			if offer.kind=="card" and offer.stat!="damage": mb_fresh_card=true
			if offer.kind=="weapon" and not hand.slice(0,2).any(func(w):return w.id==offer.id): mb_fresh_weapon=true
	var mb_chest=true
	for k in range(40):
		for offer in game.rules.offers("item",0.3,false,game.stats,hand):
			if offer.kind!="weapon" and (offer.get("slot","item")!="item" or Loadout.CARDS.has(str(offer.effects[0].key))): mb_chest=false
	var sorted_all=game.rules.data.loot.all(func(i):return i.slot in ["card","item","weapon_up"] and (i.slot!="card" or Loadout.CARDS.has(str(i.effects[0].key))))
	var saved_shield=game.shield_hp
	game.shield_hp=game.stats.shield+game.stats.jumpShield+18
	var dew_total=game.shield_hp
	var card_before=game.cards.duplicate();var mb_hp=game.stats.maxHp
	game.mode="offer";game.offers=[Loadout.card_offer("maxHp",0,int(game.cards.get("maxHp",0)))];game.offer_source="level";game.choose_offer(0)
	checks.dew_survives_reward=game.shield_hp>=dew_total
	game.shield_hp=saved_shield
	var counted=int(game.cards.get("maxHp",0))==int(card_before.get("maxHp",0))+1 and game.stats.maxHp>mb_hp
	game.cards=card_before
	checks.mb_slots=RunRules.WEAPON_CAP==4 and Loadout.CARD_SLOTS==4 and mb_weapons and mb_cards and mb_fresh_card and mb_fresh_weapon and mb_chest and sorted_all and counted
	# Big update MB parts 2-5: seven one-biome maps then the arena; climbing
	# mesas with a chest on each; Dare and Wild Card; hero perks grow per level.
	var map_biomes={}
	for m in range(RealmWorld.MAPS): map_biomes[RealmWorld.biome_of(m)]=true
	checks.mb_maps=map_biomes.size()==RealmWorld.BIOME_COUNT and RealmWorld.ARENA==RealmWorld.MAPS and RealmWorld.tier(0)==0.0 and RealmWorld.tier(RealmWorld.ARENA)==3.0
	var mesa_tops=ClimbMap.tops(game.world)
	var saved_chests=game.chests;game.chests=[];game.make_chests()
	var high=mesa_tops.all(func(top):return game.chests.any(func(c):return c.node.position.distance_to(top)<1.0))
	for c in game.chests: c.node.queue_free()
	game.chests=saved_chests
	var steep=game.world.climb_mesas.all(func(m):return game.world.height_at(m.center.x,m.center.y)-game.world.height_at(m.center.x+m.dir.y*(m.radius+6),m.center.y-m.dir.x*(m.radius+6))>3.0)
	checks.mb_climb=game.world.climb_mesas.size()>=6 and game.world.climb_pads.size()>=1 and ["ramp","steps","pad"].all(func(k):return game.world.climb_mesas.any(func(m):return m.kind==k))
	checks.mb_climb_chests=high
	checks.mb_climb_steep=steep
	var dare=Loadout.card_offer("curse",0,0);var wild=Loadout.card_offer("chaos",1,0)
	checks.mb_new_cards=dare.effects.size()==3 and wild.effects.size()==3 and wild.effects[1].key!=wild.effects[2].key and game.stats.has("curse") and game.stats.has("chaos")
	var grow_hero=game.hero;var grow_stats=game.stats.duplicate(true);var grow_level=game.level;var grow_mark=game.hero_growth
	game.hero=game.rules.data.heroes.filter(func(h):return h.id=="wrench")[0];game.stats=game.rules.data.stats.duplicate(true);game.rules.apply_effects(game.stats,game.hero.effects)
	var turret_start=game.stats.turretDamage;var speed_start=game.stats.speed
	game.level=11;game.hero_growth=1;HeroGrowth.sync(game)
	var florist=HeroGrowth.step(game.rules.data.heroes.filter(func(h):return h.id=="florist")[0],8)
	checks.mb_hero_growth=game.hero_growth==11 and game.stats.turretDamage>turret_start*1.2 and is_equal_approx(game.stats.speed,speed_start) and florist.any(func(e):return e.key=="flowerSeeds" and e.amount==1)
	game.hero=grow_hero;game.stats=grow_stats;game.level=grow_level;game.hero_growth=grow_mark
	# Chest items have one fixed rarity (user, November 3): an item id always
	# rolls the same rarity, and the new items (Relics) only at theirs.
	var seen_tier={};var fixed=true;var relic_seen=false
	for k in range(1500):
		var rolled=game.rules.roll("item",0.3)
		if seen_tier.has(rolled.id) and seen_tier[rolled.id]!=rolled.tier: fixed=false
		seen_tier[rolled.id]=rolled.tier
		if rolled.get("relic",false):
			relic_seen=true
			if rolled.tier!=int(Relics.ITEMS.filter(func(r):return r.id==rolled.id)[0].rarity): fixed=false
	var commons=seen_tier.keys().filter(func(id):return seen_tier[id]==0).size();var legends=seen_tier.keys().filter(func(id):return seen_tier[id]==3).size()
	var bonk_stats=game.stats.duplicate(true);game.stats.relicBonk=1.0
	var bonk_target=game.enemies.filter(func(e):return not e.dead)
	var bonked=bonk_target.is_empty() or is_equal_approx(Relics.hit(game,bonk_target[0],10.0,false),200.0)
	game.stats=bonk_stats
	checks.mb_item_rarity=fixed and relic_seen and commons>legends and bonked and game.rules.describe({"key":"relicBonk","amount":.02}).contains("BONK")
	# November 3 list: random chests that show on the map only once someone in
	# the party has seen them; each map its own sky and ground; no veins;
	# evasion on the vitals; Mole's dig flies over hell.
	var far_spot=game.player.position+Vector3(game.CHEST_SIGHT+20,0,0)
	game.make_chest(far_spot,false);var far_chest=game.chests[-1];far_chest.discovered=false
	game.hud.update(0)
	checks.mb_chest_discovery=not game.chest_seen(far_spot) and not game.hud.map_view.known_chests.has(far_spot)
	game.player.position=far_spot+Vector3(3,0,0)
	far_chest.discovered=game.chest_seen(far_spot);game.hud.update(0)
	checks.mb_chest_found=far_chest.discovered and game.hud.map_view.known_chests.has(far_spot)
	far_chest.node.queue_free();game.chests.erase(far_chest);game.player.position=far_spot-Vector3(game.CHEST_SIGHT+20,0,0)
	var sky_ok=game.world.sky_paint.get_shader_parameter("base_bodies")==0.0 and RealmWorld.MAP_GRADES.all(func(g):return g==0)
	checks.mb_map_looks=sky_ok and SkyLook.LOOKS.size()==RealmWorld.BIOME_COUNT and float(game.world.terrain_material.get_shader_parameter("map_biome"))==float(RealmWorld.biome_of(game.realm))
	checks.mb_vitals_evasion=game.hud.dodge_text!=null and game.hud.dodge_text.text.ends_with("%")
	var flight=HellFlight.start(game,true,Underside.DIG);var flight_ok=is_instance_valid(flight) and flight.get_parent()==game.hud.root
	flight.queue_free()
	checks.mb_hell_flight=flight_ok and Underside.DIG>=1.5 and ["hell-flight","soul-wail-0","soul-wail-1","soul-wail-2"].all(func(n):return ResourceLoader.exists("res://assets/audio/effects/"+n+".wav"))
	# Labyrinth maps (user, November 3): three floors, walls, ways in, and a
	# seamless height across every cell edge; the first map stays open.
	# The maps are sampled on fixed grids, not with the unseeded global randf, so
	# every run checks the same points.
	var lab=Labyrinth.plan(game.seed_value,2);var floors={};var walls_seen=false
	for p in grid_points(55):
		var kind=Labyrinth.cell_kind(lab,p.x,p.y)
		floors[kind]=true;if kind==9: walls_seen=true
	# Every east cell edge of the corridor maze, one sample per metre along it. A
	# step is allowed only where walls meet at a corner (within the wall band of
	# either end; the mesh stays whole there), and those stay under 10% of samples
	# as before (about 6.7% for this seed).
	var corridor_lab=Labyrinth.plan(game.seed_value,4);var seams=0;var stray_seams=0;var seam_samples=0
	for i in range(int(corridor_lab.n)):
		for j in range(int(corridor_lab.n)):
			var edge_x=float(corridor_lab.origin)+(i+1)*Labyrinth.CELL
			for step in range(int(Labyrinth.CELL)):
				var along=step+.5;var z=float(corridor_lab.origin)+j*Labyrinth.CELL+along;seam_samples+=1
				if absf(Labyrinth.lift(corridor_lab,edge_x-.001,z)-Labyrinth.lift(corridor_lab,edge_x+.001,z))>.05:
					seams+=1
					if along>Labyrinth.WALL_BAND and along<Labyrinth.CELL-Labyrinth.WALL_BAND: stray_seams+=1
	checks.mb_labyrinth=floors.has(1) and floors.has(2) and floors.has(3) and walls_seen and Labyrinth.plan(game.seed_value,0).is_empty() and not Labyrinth.active(0)
	checks.mb_labyrinth_seams=stray_seams==0 and seams*10<seam_samples
	# Junkyard Planet keeps the flat corridor maze: one floor, tall walls.
	var flat_lab=corridor_lab;var flat_kinds={}
	for p in grid_points(55): flat_kinds[Labyrinth.cell_kind(flat_lab,p.x,p.y)]=true
	checks.mb_labyrinth_flat=flat_lab.corridors and flat_kinds.has(9) and flat_kinds.has(1) and not flat_kinds.has(2)
	# XP orb pickups tick up a scale while they keep coming (November 2).
	game.sound.xp_streak=0;game.sound.xp_last=-10.0;game.sound.xp_last_tick=-10.0
	for k in range(10): game.sound.xp_tick()
	checks.xp_ticks=game.sound.xp_streak==10 and ResourceLoader.exists("res://assets/audio/effects/xp-tick.wav") and ResourceLoader.exists("res://assets/audio/effects/xp-chime.wav")
	game.stats.dodge=combo_dodge;game.hp=combo_hp;game.invulnerable=5.0
	# Rescue code (October 29): beside a downed friend the code appears; half of it
	# shows half progress, a wrong arrow starts over, a hit resets it, and the full
	# code revives through the host's tick.
	var friend=990;var friend_at=game.player.position+Vector3(1.5,0,0)
	game.coop.members[friend]={"position":CoopSession.array(friend_at),"hp":0.0}
	game.update.downed_ids[friend]=true;game.mode="playing";game.update.rescue_interrupt_until=-1.0
	game.update.rescue_tick(1.0/60.0)
	var pad: RescueCode=game.hud.rescue_code
	var shown=pad.target==friend and pad.code.size()==RescueCode.LENGTH
	for i in range(3): pad.press(pad.code[i])
	game.update.rescue_tick(1.0/60.0);game.update.host_tick(1.0/60.0)
	var halfway=is_equal_approx(float(game.update.rescue_progress.get(friend,0)),1.5)
	var wrong=RescueCode.DIRS.filter(func(d):return d!=pad.code[3])[0]
	var restarted=pad.press(wrong)=="wrong" and pad.step==0
	pad.press(pad.code[0]);pad.interrupt();var reset_by_hit=pad.step==0
	for i in range(RescueCode.LENGTH): pad.press(pad.code[i])
	game.update.rescue_tick(1.0/60.0);game.update.host_tick(1.0/60.0)
	checks.rescue_code=shown and halfway and restarted and reset_by_hit and not game.update.downed_ids.has(friend)
	game.coop.members.erase(friend);game.update.downed_ids.erase(friend);game.update.rescue_tick(1.0/60.0)
	# Pets (October 29; chosen on the hero screen and fed treats since October 30):
	# the chosen kind is the run's pet; Glint fetches a far coin; treats evolve it;
	# Sting bites a nearby enemy; Halo heals a hurt hero.
	var pet: Pet=game.pet
	var saved_treats=game.career.data.settings.get("pet_treats",{}).duplicate()
	var pet_ok=is_instance_valid(pet) and pet.kind==Pet.chosen(game.career.data.settings) and pet.stage==Pet.stage_for(pet.treats)
	# Wisps (October 31): a glowing core, halo and trail, floating over the shoulder.
	checks.pet_wisp=is_instance_valid(pet.model) and pet.model.get_node_or_null("Halo")!=null and pet.model.get_node_or_null("Trail")!=null and pet.home().y>game.player.position.y+1.2
	pet.stage=0;pet.treats=0;pet.rebuild()
	# Start the delivery with one settled coin outside the hero's pickup range.
	# Loot from previous combat can otherwise award gold before Glint returns.
	pet.drop();pet.fetched=0;pet.position=pet.home()
	for pickup in game.pickups:
		if is_instance_valid(pickup.node): pickup.node.queue_free()
	game.pickups.clear()
	var original_radius=game.stats.coinRadius
	game.stats.coinRadius=game.rules.data.stats.coinRadius
	pet.kind="blip";pet.rebuild()
	var coin_at=game.player.position+Vector3(9,0,0);coin_at.y=game.world.height_at(coin_at.x,coin_at.z)+.27
	game.spawn_pickup(coin_at,"gold",5.0);var fetch=game.pickups[-1];fetch.node.position=coin_at;fetch.settled=true;fetch.velocity=Vector3.ZERO
	var gold_before=game.gold;pet.state="follow";pet.scan=0.0;pet.work=0.0
	for i in range(400):
		pet._process(1.0/60.0);game.update_pickups(1.0/60.0)
		if game.gold>gold_before: break
	checks.pet_fetch=pet_ok and game.gold>gold_before and pet.fetched==1 and not game.pickups.has(fetch)
	if not checks.pet_fetch:
		print("GLINT ",[pet_ok,game.gold-gold_before,pet.fetched,pet.state,pet.position,game.player.position,coin_at])
	game.stats.coinRadius=original_radius
	# A treat pickup walked over feeds the pet; enough treats evolve it.
	var treat_at=game.player.position+Vector3(.4,.4,0)
	game.spawn_pickup(treat_at,"treat",float(Pet.TREATS_AT[1]));var treat=game.pickups[-1];treat.node.position=treat_at;treat.velocity=Vector3.ZERO
	for i in range(30): game.update_pickups(1.0/60.0)
	checks.pet_evolves=pet.stage==1 and pet.treats==Pet.TREATS_AT[1] and is_instance_valid(pet.model) and not game.pickups.has(treat) and Pet.saved_treats(game.career.data.settings,pet.kind)==Pet.TREATS_AT[1]
	# Treats come only from the final boss: an elite drops none.
	var treats_before=game.pickups.filter(func(x):return x.kind=="treat").size()
	game.spawn_enemy(4);var treatless=game.enemies[-1];treatless.elite=true;game.kill_enemy(treatless,"hit")
	checks.pet_treats_final_boss_only=game.pickups.filter(func(x):return x.kind=="treat").size()==treats_before
	pet.kind="fuzzbat";pet.stage=0;pet.treats=0;pet.rebuild();pet.position=game.player.position+Vector3(1,1,0)
	game.spawn_enemy(4);var bitten=game.enemies[-1];var bite_at=game.player.position+Vector3(3,0,0);bite_at.y=game.world.height_at(bite_at.x,bite_at.z)
	bitten.node.position=bite_at;bitten.speed=0.0;bitten.attack=1e9;bitten.contact=1e9;bitten.hp=1e5;bitten.maxHp=1e5;bitten.home=bite_at
	var mode_before=game.mode;game.mode="playing";pet.state="follow";pet.scan=0.0;pet.work=0.0
	for i in range(240):
		pet._process(1.0/60.0)
		if bitten.hp<1e5: break
	checks.pet_bites=bitten.hp<1e5
	game.kill_enemy(bitten,"hit")
	pet.kind="zorbo";pet.rebuild();pet.state="follow";pet.scan=0.0;pet.work=0.0
	game.hp=game.stats.maxHp*.5;var pet_hp_before=game.hp
	for i in range(30): pet._process(1.0/60.0)
	checks.pet_heals=game.hp>pet_hp_before
	game.hp=game.stats.maxHp;game.mode=mode_before
	game.career.data.settings.pet_treats=saved_treats;game.career.save()
	pet.kind=Pet.chosen(game.career.data.settings);pet.treats=Pet.saved_treats(game.career.data.settings,pet.kind);pet.stage=Pet.stage_for(pet.treats);pet.fetched=0;pet.state="follow";pet.rebuild()
	# Pulsing turrets (November 1): the Mender heals the hero in its ring, the
	# Thumper knocks enemies in its ring away and hurts them; flowers are fewer, each
	# with a wide ring that a bloom blasts.
	var kept=game.equipped.duplicate();game.equipped=[];game.clear_entities()
	game.player.position=Vector3(0,game.world.height_at(0,0)+.1,0);game.player.velocity=Vector3.ZERO
	var mender=game.rules.data.weapons.filter(func(w):return w.id=="heal-turret")[0].duplicate(true);mender.kind="weapon";mender.strength=1.0
	game.equip_weapon(mender);var mend=game.equipped[-1];mend.clock=0.0
	game.hp=game.stats.maxHp*.5;var mend_hp=game.hp
	for i in range(90): game.update_combat(1.0/60.0)
	checks.mender_heals=game.hp>mend_hp and float(mend.get("healed",0))>0 and mend.node.get_node_or_null("Ring")!=null
	if is_instance_valid(mend.node): mend.node.queue_free()
	game.equipped=[]
	var thumper=game.rules.data.weapons.filter(func(w):return w.id=="pulse-turret")[0].duplicate(true);thumper.kind="weapon";thumper.strength=1.0
	game.equip_weapon(thumper);var thump=game.equipped[-1];thump.clock=0.0
	game.spawn_enemy(6);var shoved=game.enemies[-1];var shove_at=thump.node.position+Vector3(2.5,0,0);shove_at.y=game.world.height_at(shove_at.x,shove_at.z)
	shoved.node.position=shove_at;shoved.speed=0.0;shoved.attack=1e9;shoved.contact=1e9;shoved.damage=0.0;shoved.hp=1e6;shoved.maxHp=1e6;shoved.boss=false
	var shove_before=Vector2(shove_at.x-thump.node.position.x,shove_at.z-thump.node.position.z).length()
	for i in range(90):
		game.update_combat(1.0/60.0)
		if int(thump.get("pushed",0))>0: break
	var shove_after=Vector2(shoved.node.position.x-thump.node.position.x,shoved.node.position.z-thump.node.position.z).length()
	checks.thumper_pushes=int(thump.get("pushed",0))>0 and shove_after>shove_before+1.0 and shoved.hp<1e6
	if is_instance_valid(thump.node): thump.node.queue_free()
	game.equipped=[];game.clear_entities()
	var garden=game.rules.data.weapons.filter(func(w):return w.id=="flowers")[0].duplicate(true);garden.kind="weapon";garden.strength=1.0
	game.equip_weapon(garden);var bed_at=game.player.position+Vector3(-6,0,0)
	game.plant_flower(bed_at,game.equipped[-1]);var bloom_flower=game.flowers[-1];bloom_flower.age=2.0
	game.spawn_enemy(6);var trampler=game.enemies[-1];var trample_at=bloom_flower.node.position+Vector3(game.FLOWER_REACH-1.0,0,0);trample_at.y=game.world.height_at(trample_at.x,trample_at.z)
	trampler.node.position=trample_at;trampler.speed=0.0;trampler.attack=1e9;trampler.contact=1e9;trampler.damage=0.0;trampler.hp=1e6;trampler.maxHp=1e6;trampler.boss=false
	game.last_plant=game.player.position;game.update_garden(1.0/60.0)
	checks.flowers_wide=game.FLOWER_STEP>=6.0 and game.FLOWER_MAX<=16 and bloom_flower.node.get_node_or_null("Area")!=null and trampler.hp<1e6 and bloom_flower.bloom>0
	for flower in game.flowers: flower.node.queue_free()
	game.flowers.clear();game.clear_entities()
	for weapon in game.equipped:
		if is_instance_valid(weapon.get("node")): weapon.node.queue_free()
	game.equipped=kept
	# Bosses keep up with the hero when far away, and lumber when close (November 2).
	var boss_like={"speed":1.8,"boss":true}
	checks.boss_keeps_up=is_equal_approx(game.boss_speed(boss_like,6.0),1.8) and game.boss_speed(boss_like,40.0)>=float(game.stats.speed)*1.0 and game.boss_speed(boss_like,80.0)>float(game.stats.speed)
	# A random hero on each visit to the hero screen (November 1): rolled once,
	# kept while browsing, rolled again after a run starts.
	var menu_hero=game.hero;game.hero_rolled=false
	var rolled=game.roll_menu_hero(true);var first=game.hero.id
	var again=game.roll_menu_hero(true)
	checks.random_menu_hero=rolled and first!=menu_hero.id and not again and game.hero.id==first
	game.select_hero(menu_hero)
	# Mustaches (November 3, replacing the hats): every one builds, each comes
	# from an achievement that exists; an owned one sits on the hero's face
	# (upper half of the body, in front); a locked one is not worn.
	var ids=game.career.achievements.map(func(a):return a.id)
	var builds=MustacheBook.MUSTACHES.all(func(h):var node=MustacheBook.build(h.id);var ok=node.find_children("*","MeshInstance3D",true,false).size()>0;node.free();return ok and h.achievements.all(func(a):return ids.has(a)))
	var had=game.career.data.unlocked.has("WF_NOGGIN");var old_choice=game.career.data.settings.get("mustache","")
	game.career.data.settings.mustache="handlebar";game.career.data.unlocked.erase("WF_NOGGIN");game.wear_mustache()
	var locked_off=game.avatar.find_child("Mustache",true,false)==null
	game.career.data.unlocked["WF_NOGGIN"]=true;game.wear_mustache()
	var worn: Node3D=game.avatar.find_child("Mustache",true,false)
	checks.hats=builds and locked_off and worn!=null and worn.global_position.y>game.player.global_position.y+float(game.hero.get("height",1.65))*.4
	if not had: game.career.data.unlocked.erase("WF_NOGGIN")
	game.career.data.settings.mustache=old_choice;game.wear_mustache()
	# Achievements after the big update MB (November 3): beating the Grand
	# Noggin now wins a run (it never did), Full Cast counts different heroes,
	# the walking / hero-only ones are gone, weapon goals use four slots, and
	# the supply beacon stands on playable ground.
	var trial=preload("res://scripts/profile.gd").new(game.rules.data,true);trial.file="user://achievement-trial.json"
	trial.data.total.clear();trial.data.best.clear();trial.data.unlocked.clear();trial.data.scores.clear();trial.data.lastRun={}
	for i in range(10): trial.score({"id":"t%d" % i,"hero":"hero%d" % i,"kills":0,"seconds":600,"level":1,"bosses":1,"chests":0,"win":true,"healthDamage":5})
	var retired=["WF_LONG_WALK","WF_FULL_EXPLORER","WF_RUINS","WF_HIGH_CHEST","WF_NO_GUN","WF_WIN_BROCCOLI","WF_WIN_LOAF","WF_GARDEN_MOVE","WF_POLLEN","WF_ROOTS","WF_FLOWER_HEAL"]
	var four=game.career.achievements.filter(func(a):return a.id in ["WF_TRIPLE_WEAPON","WF_REPLACE"]).all(func(a):return str(a.description).contains("four"))
	var beacon_ok=Vector2(game.update.beacon_position.x,game.update.beacon_position.z).length()<game.world.shore_radius(game.update.beacon_position)-RealmWorld.RIM_START
	checks.achievements_mb=trial.data.unlocked.has("WF_NOGGIN") and trial.data.unlocked.has("WF_ROSTER") and float(trial.data.best.get("heroes_won",0))==10 and not game.career.achievements.any(func(a):return retired.has(a.id)) and four and beacon_ok and MustacheBook.unlocked_by("WF_NOGGIN").size()==1
	# Hero tricks (October 29): every hero has one, and each does something you can
	# see through the real use(): hurts or stuns a nearby enemy, heals, boosts or
	# moves the hero, or raises the shield.
	var trick_hero=game.hero;var tricked=[];var trick_hp=game.hp
	for hero_def in game.rules.data.heroes:
		game.hero=hero_def;game.clear_entities();game.mode="playing";game.update.downed=false
		game.player.position=Vector3(0,game.world.height_at(0,0)+.1,0);game.player.velocity=Vector3.ZERO
		game.spawn_enemy(6);var target=game.enemies[-1];target.node.position=game.player.position+Vector3(2.2,0,0);target.hp=1e6;target.maxHp=1e6;target.speed=0.0;target.freeze=0.0;target.blind=0.0
		game.hp=game.stats.maxHp*.5;game.shield_hp=0.0;game.trick_cooldown=0.0;game.trick_boosts.clear();game.direction=Vector3.RIGHT
		var start_at=game.player.position;var hp_at=game.hp;var flowers_at=game.flowers.size()
		var used=HeroTricks.use(game)
		for i in range(60):
			HeroTricks.tick(game,1.0/60.0)
			# Digby Mole tunnels through the island (Underside), not along the ground.
			if game.underside.digging(): game.underside.tick(game,1.0/60.0);continue
			game.player.velocity.y-=0.4;game.player.move_and_slide()
		var effect=target.hp<1e6 or float(target.freeze)>0 or float(target.blind)>0 or float(target.get("bubble",0))>0 or game.hp>hp_at or game.shield_hp>0 or game.stat("rate")>game.stats.rate*1.01 or game.stat("speed")>game.stats.speed*1.01 or game.player.position.distance_to(start_at)>3.0 or game.flowers.size()>=flowers_at+4 or ClutchPlay.lock_until>game.elapsed
		if not (used and effect and game.trick_cooldown>0): tricked.append(hero_def.id)
		if game.underside.active(): game.underside.reset(game)
	# Digby Mole's voice: hurt lines, quips and the trick shout exist and load.
	checks.mole_voice=["hurt_mole_0","hurt_mole_1","quip_mole_discovery","quip_mole_boss","quip_mole_weapon","quip_mole_trick"].all(func(n):return load("res://assets/voices/"+n+".wav") is AudioStreamWAV)
	checks.hero_tricks=tricked.is_empty() and game.rules.data.heroes.all(func(h):return HeroTricks.TRICKS.has(h.id))
	if not tricked.is_empty(): print("HERO_TRICKS_FAILED "+JSON.stringify(tricked))
	game.hero=trick_hero;game.hp=trick_hp;game.clear_entities();game.trick_boosts.clear();game.trick_roll={};game.trick_leap={};game.trick_cooldown=0.0
	# Elite modifiers, each forced on a fresh elite through the real spawn path.
	var elite_checks={}
	for id in EliteMods.ORDER:
		# A random spawn spot can be blocked; try a few distances.
		var before=game.enemies.size()
		for attempt in range(6):
			game.spawn_enemy(8+attempt*3)
			if game.enemies.size()>before: break
		if game.enemies.size()==before: elite_checks[id]=false;continue
		var elite=game.enemies[-1];elite.elite=true
		if elite.node.has_meta("elite_badge"): elite.node.get_meta("elite_badge").queue_free();elite.node.remove_meta("elite_badge")
		EliteMods.assign(game,elite,id)
		if id=="blinking": elite.blink_clock=.5
		match id:
			"shielded":
				var hp_before=elite.hp;game.hurt_enemy(elite,elite.shield_max*.5,"hit")
				var absorbed=is_equal_approx(elite.hp,hp_before) and elite.shield<elite.shield_max
				elite.shield_clock=0.0;var low=elite.shield;EliteMods.tick(game,elite,1.0)
				elite_checks[id]=absorbed and elite.shield>low and elite.node.has_meta("elite_bubble") and elite.node.has_meta("elite_badge")
			"blinking":
				EliteMods.tick(game,elite,.3);var warned=elite.has("blink_to");EliteMods.tick(game,elite,.3)
				elite_checks[id]=warned and elite.node.position.distance_to(game.player.position)<5.0 and not elite.has("blink_to")
			"berserk":
				var speed_before=elite.speed;elite.hp=elite.maxHp*.4;EliteMods.tick(game,elite,.1)
				elite_checks[id]=elite.get("enraged",false) and elite.speed>speed_before*1.5
			"splitting":
				var count=game.enemies.filter(func(e):return not e.dead).size()
				game.hurt_enemy(elite,elite.hp+10,"hit")
				elite_checks[id]=elite.dead and game.enemies.filter(func(e):return not e.dead).size()==count+1
		if not elite.dead: elite.dead=true;elite.node.queue_free()
	game.enemies=game.enemies.filter(func(e):return not e.dead)
	checks.elite_modifiers=elite_checks.values().all(func(v):return v) and elite_checks.size()==4
	if not checks.elite_modifiers: print("ELITE_CHECKS ",elite_checks)
	# Internet invite codes round-trip, tolerate retyping, and reject garbage;
	# carrier-grade and private addresses are recognised as unreachable.
	var codes_ok=true
	for case in [["203.0.113.7",29736],["8.8.8.8",29736],["255.255.255.255",65535],["1.2.3.4",1]]:
		var code=InviteCode.encode(case[0],case[1]);var back=InviteCode.decode(code)
		codes_ok=codes_ok and code.length()==14 and back.get("address","")==case[0] and back.get("port",0)==case[1]
		codes_ok=codes_ok and InviteCode.decode(code.to_lower().replace("-"," "))==back
	codes_ok=codes_ok and InviteCode.decode("WF-HELLO-WORLD").is_empty() and InviteCode.decode("192.168.1.5").is_empty() and InviteCode.encode("300.1.1.1",29736).is_empty()
	checks.invite_codes=codes_ok
	checks.unreachable_addresses=["100.64.0.1","100.127.9.9","10.0.0.2","192.168.1.1","172.20.0.1",""].all(func(a):return InviteCode.unreachable(a)) and not InviteCode.unreachable("203.0.113.7") and not InviteCode.unreachable("100.128.0.1")
	# Port opening outcomes through the real result handler (no router is touched):
	# a refusal names the router's answer, no router mentions the firewall, a
	# mapping on the alternate outside port puts that port in the invite code, and
	# the attempt log is written for reporting.
	var was_hosting=game.coop.hosting;var was_status=game.coop.status;game.coop.hosting=true
	game.coop.upnp_finished({"error":"refused","reason":"conflict with another mapping","log":["search 'InternetGatewayDevice': success, 1 devices, 1 gateways"]})
	var refused=game.coop.status.contains("refused to open") and game.coop.status.contains("conflict with another mapping")
	game.coop.upnp_finished({"error":"no_router","log":[]})
	var missing=game.coop.status.contains("Windows Firewall")
	game.coop.upnp_finished({"router":UPNPDevice.new(),"port":29746,"address":"203.0.113.7","log":["map UDP 29746 -> 29736 lease 0: success"]})
	var mapped=InviteCode.decode(game.coop.invite).get("port",0)==29746 and game.coop.upnp_port==29746
	checks.upnp_outcomes=refused and missing and mapped and FileAccess.get_file_as_string("user://coop-upnp.log").contains("29746")
	game.coop.upnp_finished({"error":"carrier","address":"","log":["device http://192.168.101.1:49652/49652gatedesc.xml: status 5"]})
	checks.upnp_provider_nat=CoopSession.provider_nat([UPNPDevice.IGD_STATUS_DISCONNECTED]) and not CoopSession.provider_nat([UPNPDevice.IGD_STATUS_NO_IGD]) and game.coop.status.contains("public IP address")
	checks.upnp_result_names=CoopSession.upnp_result(UPNP.UPNP_RESULT_ONLY_PERMANENT_LEASE_SUPPORTED)=="only permanent leases supported" and CoopSession.upnp_result(UPNP.UPNP_RESULT_UNKNOWN_ERROR)=="unknown error"
	game.coop.upnp=null;game.coop.invite="";game.coop.upnp_port=game.coop.party_port;game.coop.hosting=was_hosting;game.coop.status=was_status
	# Effect settings: the real Shake slider (first of the three effect sliders)
	# changes both the saved setting and the live value.
	game.hud.settings_menu()
	var effect_sliders=game.hud.find_children("*","HSlider",true,false).filter(func(x):return x.is_visible_in_tree() and x.custom_minimum_size.x==200)
	checks.effect_sliders=effect_sliders.size()>=7
	if checks.effect_sliders:
		effect_sliders[3].value=0.0
		checks.effect_sliders=is_zero_approx(float(game.career.data.settings.shake)) and is_zero_approx(EffectDetail.shake)
	# The particle slider thins particle systems too, including ones added later.
	var sparks=GPUParticles3D.new();game.add_child(sparks)
	game.career.data.settings.particles=.25;EffectDetail.load_settings(game.career.data.settings)
	var later=GPUParticles3D.new();game.add_child(later)
	checks.particles_slider=is_equal_approx(sparks.amount_ratio,.25) and is_equal_approx(later.amount_ratio,.25) and EffectDetail.count(8)==2
	sparks.queue_free();later.queue_free()
	game.career.data.settings.merge({"shake":1.0,"flashes":1.0,"particles":1.0},true);EffectDetail.load_settings(game.career.data.settings)
	game.hud.close();game.mode="playing"
	for id in ["gun","shotgun","ice"]:
		var item=game.rules.data.weapons.filter(func(w):return w.id==id)[0].duplicate(true);item.kind="weapon";item.strength=1;item.tier=0;game.equip_weapon(item)
	checks.full_slots=game.rules.offers("weapon",0,false,game.stats,game.equipped).size()==5
	checks.merchant_full_slots=game.rules.can_weapon(game.equipped,game.update.merchant_item(0,game.equipped).id)
	game.equipped[0].rank=6;game.avatar.sync_equipment(game.equipped);game.avatar.held[0].transform_rank()
	checks.weapon_transforms=game.avatar.held[0].rank_parts.get_child_count()>=3
	game.mode="offer";game.offers=game.rules.offers("skill",0,false,game.stats,game.equipped);game.hud.show_offers(game.offers,"level")
	game.hud.cards[1].grab_focus();var focused=game.hud.cards[1]
	game.input_kind="xbox";game.hud.update(0)
	checks.controller_focus=game.get_viewport().gui_get_focus_owner()==focused and InputMap.action_has_event("ping",ping_button())
	checks.card_values=game.hud.offer_detail.get_child(0).text.ends_with(game.offers[1].name) and game.hud.offer_detail.get_child(1).text.length()>10 and game.update.focused_offer==1
	if DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		game.get_viewport().get_texture().get_image().save_png("user://big-update-cards.png")
	game.hud.close();game.equipped.clear();game.clear_entities();game.update.realm_started()
	# Keep reaction fixtures independent of the three world defense enemies.
	game.clear_entities()
	game.spawn_enemy(12);ordinary=game.enemies[0];ordinary.hp=10000;ordinary.maxHp=10000
	ordinary.fire=8;ordinary.poison=8;game.update_reaction(ordinary,"gun",20)
	var pools=game.pools.size();game.update_reaction(ordinary,"gun",20)
	checks.ignited_once=pools==1 and game.pools.size()==1
	ordinary.reaction_until=-1;ordinary.fire=0;ordinary.poison=0;ordinary.freeze=1
	game.update_reaction(ordinary,"slam",20);checks.shatter=ordinary.freeze==0
	game.spawn_enemy(12);var second=game.enemies[1];second.node.position=ordinary.node.position+Vector3.RIGHT*3
	ordinary.reaction_until=-1;ordinary.bubble=2;var health=second.hp
	game.update_reaction(ordinary,"lightning",20);checks.wet_chain=second.hp<health
	game.clear_entities();game.player.position=game.update.beacon_position;game.update.activate_beacon()
	game.update.host_tick(25.1);checks.beacon_choice=game.update.beacon_state=="complete" and game.mode=="offer" and game.offers.size()==5
	var claims=game.update.beacon_claimed.size();game.update.award_beacon();checks.reward_once=claims==game.update.beacon_claimed.size()
	game.hud.close();game.update.beacon_state="idle";game.update.activate_beacon();game.player.position=Vector3.ZERO;game.update.host_tick(7)
	checks.optional_failure=game.update.beacon_state=="failed" and game.hp>0
	game.mode="playing";game.update.send_ping();var count=game.update.pings.size();game.update.send_ping()
	checks.ping=count==1 and game.update.pings.size()==count
	var map=game.hud.map_view
	checks.map_rotates_with_camera=true
	map.hero_position=Vector3(37,0,-19)
	# Use the actual 3D camera basis convention, independently of map rotation.
	for heading in [0.0,PI*.25,PI*.5,PI,-PI*.5]:
		map.camera_yaw=heading
		var ahead=map.point(map.hero_position+Vector3.FORWARD.rotated(Vector3.UP,heading)*10,100)-map.size*.5
		var right=map.point(map.hero_position+Vector3.RIGHT.rotated(Vector3.UP,heading)*10,100)-map.size*.5
		checks.map_rotates_with_camera=checks.map_rotates_with_camera and absf(ahead.x)<.01 and ahead.y<0 and right.x>0 and absf(right.y)<.01
	game.make_chest(Vector3(3,0,0),false);var chest=game.chests[-1];chest.mimic=true;gold=game.gold;game.update.start_mimic(chest)
	checks.mimic_no_charge=game.gold==gold and not chest.opened and not game.update.mimic.is_empty()
	game.update.tick(.7);checks.mimic_coins=game.pickups.any(func(p):return p.kind=="gold")
	game.activate_consumable("speed");var effects=game.effects.size();game.activate_consumable("speed")
	checks.burp_throttle=game.effects.size()==effects
	game.update.quip_clock=0;game.update.quip("discovery");var quip=game.update.quip_clock;game.update.quip("boss")
	checks.quip_throttle=quip==45 and game.update.quip_clock==45
	game.career.save();var reloaded=game.ProfileScript.new(game.rules.data,true)
	checks.save_roundtrip=reloaded.data.total.get("runs",0)==game.career.data.total.get("runs",0)
	checks.recap=game.update.recap().contains("SURVIVED") and not game.update.recap().contains("landmarks") and game.update.party_line().contains("FRIENDS SAVED")
	# All biome scenes, route slopes, and map edges in one rendered traversal.
	var worst_slope=0.0
	for biome in range(RealmWorld.BIOME_COUNT):
		var angle=float(biome)*RealmWorld.BIOME_ARC-float(game.seed_value%23)*.03
		for radius in range(90,350,8):
			var p=Vector3(cos(angle)*radius,0,sin(angle)*radius);var q=Vector3(cos(angle)*(radius+4),0,sin(angle)*(radius+4))
			# Routes run to the coast; the rim past it is meant to be steep.
			if radius+4>game.world.shore_radius(q)-2: continue
			worst_slope=maxf(worst_slope,absf(game.world.height_at(p.x,p.z)-game.world.height_at(q.x,q.z))/4)
		angle+=TAU/12;game.player.position=game.world.landmarks[biome]+Vector3(0,0,12)
		game.world.ensure_ground(game.player.position);game.player.position.y=game.world.height_at(game.player.position.x,game.player.position.z)+.2
		game.yaw=0;game.current_biome=biome;game._process(1.0);game.world.weather_tick(5,game.player.position)
		for i in range(4): await game.get_tree().process_frame
		if DisplayServer.get_name()!="headless":
			await RenderingServer.frame_post_draw;game.get_viewport().get_texture().get_image().save_png("user://big-update-biome-%d.png" % biome)
	checks.base_routes=worst_slope<tan(deg_to_rad(52))
	game.player.position=Vector3(coast-3,game.world.height_at(coast-3,0)+.2,0);game.yaw=-PI*.5
	game.world.ensure_ground(game.player.position);game._process(1.0)
	for i in range(24): await game.get_tree().process_frame
	game.update_boiling_edge()
	if DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw;game.get_viewport().get_texture().get_image().save_png("user://deadly-sea-minimap.png")
	game.world.stream(Vector3(-280,0,0),[Vector3(280,0,0)])
	var coverage=game.world.pending+game.world.chunks.keys()
	checks.separated_party_chunks=coverage.any(func(cell):return cell.x>3) and coverage.any(func(cell):return cell.x< -3)
	checks.merge(await preload("res://scripts/encounter_checks.gd").run(game))
	checks.merge(preload("res://scripts/mutation_checks.gd").run(game))
	checks.merge(preload("res://scripts/evolution_checks.gd").run(game))
	checks.merge(preload("res://scripts/synergy_checks.gd").run(game))
	checks.merge(await preload("res://scripts/biome_checks.gd").run(game))
	checks.merge(await preload("res://scripts/weather_checks.gd").run(game))
	checks.merge(preload("res://scripts/net_size_checks.gd").run(game))
	checks.merge(preload("res://scripts/run_state_checks.gd").run(game))
	checks.merge(preload("res://scripts/bug_sweep_checks.gd").run(game))
	checks.merge(preload("res://scripts/crowd_grid_checks.gd").run(game))
	checks.merge(preload("res://scripts/coop_sync_checks.gd").run(game))
	checks.merge(await preload("res://scripts/hero_play_checks.gd").run(game))
	var result={"checks":checks,"route_max_slope":worst_slope,"passed":checks.values().all(func(v):return bool(v))}
	var file=FileAccess.open("user://big-update-results.json",FileAccess.WRITE);file.store_string(JSON.stringify(result,"  "));file.close()
	game.set_process(false);game.sound.shutdown()
	await game.get_tree().create_timer(.15).timeout
	print("BIG_UPDATE_CHECK "+JSON.stringify(result));game.get_tree().quit(0 if result.passed else 1)

# An even size x size grid over the 400 m map square, at cell centres.
static func grid_points(size: int) -> Array:
	var points=[]
	for gx in range(size):
		for gz in range(size): points.append(Vector2(-200+(gx+.5)*400.0/size,-200+(gz+.5)*400.0/size))
	return points

static func ping_button() -> InputEventJoypadButton:
	var event=InputEventJoypadButton.new();event.button_index=JOY_BUTTON_RIGHT_STICK;return event
