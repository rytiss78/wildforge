extends RefCounted
class_name RunReport

static func stat_rows(game) -> Array:
	var base=game.rules.data.stats
	var hero=base.duplicate(true);game.rules.apply_effects(hero,game.hero.effects)
	var rows=[]
	for key in base:
		if str(key).begins_with("augment-"): continue
		var permanent=float(game.stats.get(key,base[key]))
		var potion=PotionBook.value(key,permanent,game.buffs,float(game.stats.get("potionPower",1)))
		var total=game.stat(key)
		if total==0 and float(base[key])==0 and key not in ["shield","armor","crit","dodge","regen","airJumps","enemyPull","enemyPush"]: continue
		rows.append({"key":key,"name":game.rules.data.labels.get(key,str(key).capitalize()),"base":float(base[key]),"hero":float(hero[key])-float(base[key]),"gear":permanent-float(hero[key]),"buff":potion-permanent,"augment":total-potion,"total":total})
	return rows

static func source_name(game,key: String) -> String:
	for weapon in game.rules.data.weapons:
		if weapon.id==key: return weapon.name
	if key.begins_with("wildcast:"): return "Wildcast · "+SpellSynergy.SPELL_NAMES.get(key.trim_prefix("wildcast:"),key)
	if key.begins_with("mutation:"):
		var strain=key.trim_prefix("mutation:")
		if MutationBook.STRAINS.has(strain): return MutationBook.STRAINS[strain].name+" mutations"
	return key.trim_prefix("effect:").replace("_"," ").capitalize()

# Count actual activations, including non-damaging effects like Phoenix Ring.
static func top_synergy(game) -> Dictionary:
	var counts=game.mutation_state.get("synergies",{})
	var best={}
	for spell in SpellSynergy.PAIRS:
		for strain in SpellSynergy.PAIRS[spell]:
			var hits=int(counts.get(spell+":"+strain,0))
			if hits>best.get("count",0):
				best={"count":hits,"name":SpellSynergy.PAIRS[spell][strain].name,"spell":spell,"strain":strain}
	return best

static func ranked_damage(game,sources: Dictionary=game.damage_sources) -> Array:
	var result=[]
	for key in sources: result.append({"source":key,"name":source_name(game,key),"amount":sources[key]})
	result.sort_custom(func(a,b):return a.amount>b.amount)
	return result
