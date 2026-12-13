extends RefCounted

static func run(game) -> Dictionary:
	var checks={};var data=game.rules.data
	# October 22: four spell weapons (skill_book.gd) and their eight Power/Mastery cards.
	# Clover adds the two illustrated gun variants. Relics and cards use separate pools.
	checks.content_count=data.loot.size()==747 and data.weapons.size()==87 and data.augments.size()==400
	var stats=data.stats.duplicate(true)
	var reach=stats.coinRadius;var damage=stats.bossDamage
	for stat in ["coinRadius","bossDamage"]:
		game.rules.apply_effects(stats,Loadout.card_offer(stat,0,0).effects)
	checks.clover_cards=stats.coinRadius>reach and stats.bossDamage>damage
	var ids={}
	for i in data.loot+data.weapons: ids[i.id]=true
	checks.unique_ids=ids.size()==data.loot.size()+data.weapons.size()
	var positions=game.chests.map(func(c):return c.node.position)
	var per_biome=[];per_biome.resize(RealmWorld.BIOME_COUNT);per_biome.fill(0);var spacing=1000.0
	for p in positions:
		for q in positions:
			if p!=q: spacing=minf(spacing,Vector2(p.x-q.x,p.z-q.z).length())
	checks.chest_distribution=positions.size()==4*RealmWorld.BIOME_COUNT+game.world.climb_mesas.size() and spacing>18
	# Equal bonuses share art intentionally. Every distinct augment condition/stat
	# pair must still render differently; all catalogue entries must load.
	var hashes={};var icons=true;var augment_icons=true
	for item in data.loot+data.weapons:
		var texture=IllustratedIcons.texture(item.id,not item.has("effects"))
		# Spec changed 2026-12-10: weapon icons come from the 64 px pixel pack,
		# so the floor drops from 128 to 64; every catalogue entry must still load.
		icons=icons and texture!=null and texture.get_width()>=64
		if item.id.begins_with("augment-"):
			var code=hash(texture.get_image().get_data())
			augment_icons=augment_icons and not hashes.has(code);hashes[code]=true
	checks.catalogue_art_loads=icons
	checks.distinct_condition_stat_art=augment_icons and hashes.size()==400
	for kind in ["item","skill","weapon"]:
		for sample in range(12):
			var choices=game.rules.offers(kind,0,false,game.stats,game.equipped)
			checks.five_choices=checks.get("five_choices",true) and choices.size()==5 and choices.map(func(i):return i.id).all(func(id):return choices.filter(func(i):return i.id==id).size()==1)
	# Conditional health/shield/economy bonuses must turn off again without subtracting owned power.
	var initial=game.stats.duplicate(true);var hp=game.hp;var gold=game.gold
	game.stats["augment-low-damage"]=.25;game.hp=initial.maxHp*.2
	ContentExpansion.refresh(game);var active=game.stat("damage")
	game.hp=initial.maxHp;ContentExpansion.refresh(game)
	checks.conditional_health=is_equal_approx(active,initial.damage*1.25) and is_equal_approx(game.stat("damage"),initial.damage)
	game.stats["augment-rich-goldGain"]=.2;game.gold=50;ContentExpansion.refresh(game);var wealthy=game.stat("goldGain")
	game.gold=49;ContentExpansion.refresh(game)
	checks.conditional_gold=is_equal_approx(wealthy,initial.goldGain*1.2) and is_equal_approx(game.stat("goldGain"),initial.goldGain)
	game.stats["augment-dash-rate"]=.22;game.condition_times.dash=game.elapsed;ContentExpansion.refresh(game);var fast=game.stat("rate")
	game.condition_times.dash=game.elapsed-4;ContentExpansion.refresh(game)
	checks.conditional_expiry=is_equal_approx(fast,initial.rate*1.22) and is_equal_approx(game.stat("rate"),initial.rate)
	game.stats=initial;game.hp=hp;game.gold=gold;game.condition_times.clear();ContentExpansion.refresh(game)
	# All 42 behavioral variants create their actual held model and exercise their firing branch.
	var originals=game.equipped.duplicate(true);var variants=data.weapons.filter(func(w):return w.has("archetype"))
	var exercised=0
	game.clear_entities();game.player.position=Vector3(0,game.world.height_at(0,0)+.2,0)
	for definition in variants:
		game.equipped.clear();game.avatar.finish_melee();game.melee_attacks.clear()
		var item=definition.duplicate(true);item.kind="weapon";item.strength=1;item.tier=0
		game.equip_weapon(item)
		game.spawn_enemy(4);var enemy=game.enemies[-1];enemy.node.position=game.player.position+Vector3(0,0,-4);enemy.hp=100000;enemy.maxHp=100000
		# WeaponActs keeps its own flying things (rockets, flasks, ghosts) in WeaponActs.live.
		var before=game.projectiles.size()+game.pools.size()+game.hazards.size()+game.melee_attacks.size()+WeaponActs.live.size();var health=enemy.hp
		game.fire(game.equipped[0],game.player.position+Vector3.UP)
		# Passive kinds (mines) skip fire(): their own tick drops them.
		if WeaponActs.passive(game.equipped[0]): WeaponActs.tick(game,.02)
		if game.projectiles.size()+game.pools.size()+game.hazards.size()+game.melee_attacks.size()+WeaponActs.live.size()>before or enemy.hp<health: exercised+=1
		game.clear_entities()
		await game.get_tree().process_frame
	checks.weapon_branches=exercised==variants.size()
	game.equipped=originals;game.avatar.finish_melee();game.avatar.sync_equipment(game.equipped)
	# Keep ranged encounter rings and telegraph shapes distinct by biome.
	var tactics=preload("res://scripts/combat_tactics.gd")
	var preferred=[12.0,10.0,17.0,14.0,11.0,16.0,13.0]
	var flank=[.2,.45,.08,.5,.3,.6,.35]
	var approach=true;var retreats=true;var rings=true;var patterns=true
	for biome in range(RealmWorld.BIOME_COUNT):
		var mover={"biome":biome,"net_id":biome+1}
		var forward=Vector3.FORWARD
		var closing=tactics.ranged_movement(mover,forward,preferred[biome]+4,true)
		var backing=tactics.ranged_movement(mover,forward,preferred[biome]-4,true)
		var circling=tactics.ranged_movement(mover,forward,preferred[biome],true)
		approach=approach and closing.dot(forward)>.7
		retreats=retreats and backing.dot(forward)<-.7
		rings=rings and absf(circling.dot(forward))<.001 and is_equal_approx(circling.length(),flank[biome])
		game.clear_entities();game.spawn_enemy(4);var ranged=game.enemies[-1];ranged.biome=biome;ranged.attack=0
		game.hazards.clear();tactics.ranged_attack(game,ranged,game.player.position)
		# One shooter, one mark since October 25; biomes differ by mark style.
		var expected_marks=1
		var expected_style=["roots","toxic","meteor","storm","lava","void","meteor"][biome]
		patterns=patterns and game.hazards.size()==expected_marks and game.hazards.all(func(h):return h.style==expected_style and h.damage>0 and h.life>=1.05)
		game.clear_entities()
	checks.biome_ranged_approach=approach;checks.biome_ranged_retreat=retreats;checks.biome_distinct_firing_rings=rings;checks.distinct_biome_telegraphs=patterns
	# A sheet reviews both conditional object/glyph combinations and behavioral weapon badges.
	if DisplayServer.get_name()!="headless":
		var panel=PanelContainer.new();panel.position=Vector2(80,35);panel.size=Vector2(1260,730);game.hud.add_child(panel)
		var grid=GridContainer.new();grid.columns=10;panel.add_child(grid)
		var samples=variants+data.loot.filter(func(i):return i.has("art")).filter(func(i):return int(i.art.condition)<2).slice(0,30)
		for item in samples:
			var column=VBoxContainer.new();grid.add_child(column)
			var icon=TextureRect.new();icon.texture=IllustratedIcons.texture(item.id);icon.custom_minimum_size=Vector2(88,74);icon.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;icon.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;column.add_child(icon)
			var label=Label.new();label.text=item.name;label.add_theme_font_size_override("font_size",10);label.custom_minimum_size.x=120;label.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS;column.add_child(label)
		await game.get_tree().process_frame;await RenderingServer.frame_post_draw
		game.get_viewport().get_texture().get_image().save_png("user://content-art.png");panel.queue_free()
	game.enter_realm(0);game.set_physics_process(false);game.spawn_clock=99999;game.invulnerable=10000
	return checks
