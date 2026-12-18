extends RefCounted

# A personal draft. Use a private random stream so opening a menu never changes
# the loot roll, and keep the choices out of shared reward and save payloads.
const GATES=[2,5,8]
const TRIGGERS={
	"gold":["3 gold pickups",3],
	"stride":["Run 24 m",24],
	"pack":["3 foes within 7 m",1],
	"hit":["10 weapon hits",10],
	"dash":["Dash",1],
	"slam":["Ground slam",1],
	"clock":["Every 8 seconds",1]
}
const FINISH={
	"relay":["Relay","Every third cast also fires the other spell."],
	"tempo":["Quickfire","Both cooldowns are 40% shorter."],
	"wide":["Giant","Both spells grow 50% larger."],
	"magnet":["Gold Rush","Each cast pulls gold from 16 m away."],
	"strain":["Resonance","+25% Wildcast damage per matching strain."]
}
const ACTION={"inferno":"An expanding fire ring","thunderstorm":"Lightning across a crowd","blackhole":"A vortex that pulls and explodes","tornado":"A roaming twister"}
var links=[]
var finish=""
var draft=[]
var last_position=Vector3.INF
var total=0
var next_cast=0.
var next_scan=0.

func stage():
	return links.size() if finish.is_empty() else 3

func prepare(g,source,items):
	draft.clear()
	var step=stage()
	if source!="level" or step>=GATES.size() or g.level<GATES[step]: return
	var rng=RandomNumberGenerator.new()
	rng.seed=int(g.seed_value)^((step+1)*7919+g.level*97+g.offer_rerolls*353)
	var triggers=TRIGGERS.keys()
	if not HeroRules.can_dash(g.hero): triggers.erase("dash")
	if not HeroRules.can_slam(g.hero): triggers.erase("slam")
	if not HeroRules.armed(g.hero): triggers.erase("hit")
	var spells=SkillBook.KINDS.duplicate()
	for link in links:
		triggers.erase(link.trigger)
		spells.erase(link.spell)
	var upgrades=FINISH.keys()
	var pairs=[]
	for trigger in triggers:
		for spell in spells: pairs.append({"trigger":trigger,"spell":spell})
	var used=[]
	for item in items:
		var choice={}
		if step==2:
			if upgrades.is_empty(): break
			choice={"upgrade":upgrades.pop_at(rng.randi_range(0,upgrades.size()-1))}
		else:
			if spells.is_empty():
				spells=SkillBook.KINDS.duplicate()
				for link in links: spells.erase(link.spell)
			var pool=pairs.filter(func(pair):return pair.trigger not in used and pair.spell in spells)
			if pool.is_empty(): pool=pairs.filter(func(pair):return pair.spell in spells)
			if pool.is_empty(): pool=pairs
			if pool.is_empty(): break
			choice=pool[rng.randi_range(0,pool.size()-1)]
			pairs.erase(choice)
			used.append(choice.trigger)
			spells.erase(choice.spell)
		draft.append({"item":item,"choice":choice})

func option(item):
	for entry in draft:
		if is_same(entry.item,item): return entry.choice
	return {}

func title(choice):
	if choice.has("upgrade"): return FINISH[choice.upgrade][0]
	var trigger=TRIGGERS[choice.trigger][0]
	if choice.trigger=="clock" and finish=="tempo": trigger="Every 4.8 seconds"
	return trigger+"  →  "+SpellSynergy.SPELL_NAMES[choice.spell]

func take(g,item):
	var choice=option(item)
	if choice.is_empty(): return ""
	draft.clear()
	if choice.has("upgrade"):
		finish=choice.upgrade
		if finish=="tempo":
			for link in links: link.ready=g.elapsed+maxf(0.,link.ready-g.elapsed)*.6
	else:
		links.append({"spell":choice.spell,"trigger":choice.trigger,"charge":0.,"ready":g.elapsed+(8. if choice.trigger=="clock" else 0.),"casts":0})
		last_position=g.player.position
	g.journal.event(g,"Wildcast · "+title(choice))
	return title(choice)

func travel():
	last_position=Vector3.INF
	for link in links: link.charge=0.

func charge(trigger):
	for link in links:
		if link.trigger==trigger: link.charge=minf(link.charge+1.,TRIGGERS[trigger][1])

func tick(g):
	if links.is_empty(): return
	if g.hp<=0 or g.update.downed or g.underside.active():
		last_position=Vector3.INF
		return
	var pos: Vector3=g.player.position
	var distance=Vector2(pos.x-last_position.x,pos.z-last_position.z).length() if last_position.is_finite() else 0.
	last_position=pos
	for link in links:
		if link.trigger=="stride" and distance<5.: link.charge=minf(24.,link.charge+distance)
	if g.elapsed<maxf(next_cast,next_scan): return
	next_scan=g.elapsed+.15
	for link in links:
		if g.elapsed<link.ready: continue
		if link.trigger=="pack":
			if MutationBook.inside(g,pos,7.).size()<3: continue
		elif link.trigger!="clock" and link.charge<TRIGGERS[link.trigger][1]: continue
		var reach=7.*scale_for(g) if link.spell=="inferno" else 20.
		var target=g.nearest_enemy(pos,reach)
		if target.is_empty(): continue
		link.charge=0.
		link.ready=g.elapsed+cooldown(link)
		next_cast=g.elapsed+.45
		total+=1
		cast(g,link,target)
		if finish=="relay" and total%3==0:
			cast(g,links[1] if link==links[0] else links[0],target)
		break

func cooldown(link):
	return (8. if link.trigger=="clock" else 5.)*(.6 if finish=="tempo" else 1.)

func scale_for(g):
	return clampf(g.stat("size")*(1.5 if finish=="wide" else 1.),.5,SkillBook.MAX_SCALE)

func cast(g,link,target):
	var kind=link.spell
	var origin=g.player.position+Vector3.UP*.9
	var scale=scale_for(g)
	var base=g.stat("damage")*float(ContentExpansion.weapon(kind).damage)
	var power=base
	if finish=="strain":
		for strain in SpellSynergy.PAIRS[kind]:
			if SpellSynergy.carried(g,strain): power+=base*.25
	if finish=="magnet":
		for pickup in g.pickups:
			if pickup.kind=="gold" and pickup.node.position.distance_squared_to(origin)<256.: pickup.attracted=true
	link.casts+=1
	link.fired=g.elapsed
	g.journal.proc("Wildcast · "+title(link),1)
	g.coop.shot(kind,origin,g.enemy_center(target),clampf(scale*.1,.07,.44))
	g.sound.effect(SkillBook.sound(kind),origin)
	CombatInk.star(g,origin,1.7,SkillBook.COLORS[kind],6.,.24)
	SkillBook.start(g,kind,origin,target.node.position,scale,power,"wildcast:"+kind,false,1)
