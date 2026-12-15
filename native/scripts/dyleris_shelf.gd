extends RefCounted

var slots=[]
var locked=-1
var frozen_price=0
var rolls=0
var revision=0
var receipt={}
var sold={}
var legendary={}
var deals={}
var votes={}

func travel(g):
	var kept=slots[locked] if locked>=0 else {}
	slots=[{},{},{}]
	if locked>=0: slots[locked]=kept
	rolls=0
	revision=0
	sold.clear()
	receipt={}
	legendary={}
	for i in range(3):
		if i!=locked: slots[i]=draw(g,i,0)

func draw(g,i,turn):
	var rng=RandomNumberGenerator.new()
	rng.seed=g.seed_value+g.realm*839+turn*3571+i*313
	var pool=g.rules.data.weapons if i==0 else g.rules.data.loot.filter(func(item):return item.kind=="item" and item.effects.size()==1)
	var families=slots.map(func(item):return item.get("family",item.get("id","")))
	var start=rng.randi_range(0,pool.size()-1)
	for offset in range(pool.size()):
		var entry=pool[(start+offset)%pool.size()]
		if families.has(entry.get("family",entry.id)): continue
		var item=entry.duplicate(true)
		item.tier=1
		item.strength=2.0
		if i==0: item.kind="weapon"
		else:
			item.effects[0].amount*=2
			item.name=item.title
		return item
	return slots[i]

func price(g,i,stats):
	if locked==i: return frozen_price
	if sold.has(i): return sold[i]
	var base=30+g.tier*12+i*12+(15 if i==0 else 35 if i==3 else 0)
	var discount=clampf(float(stats.get("discount",0))+clampf(float(stats.get("luck",0))*.1,0,.1),0,.6)
	return roundi(base*(1.0-discount))

func offer(g,i,weapons,hero,stats,banished):
	if i==3:
		if legendary.is_empty():
			var ids=Bargains.LIST.keys()
			for j in range(ids.size()):
				var id=ids[posmod(g.seed_value+g.realm*3+j,ids.size())]
				if Bargains.valid(id,hero,weapons,stats,deals) and not banished.has(Bargains.LIST[id][1]):
					legendary=Bargains.make(id)
					break
		return legendary
	var item=slots[i]
	if i==locked or sold.has(i): return item
	if item.kind=="weapon" and HeroRules.armed(hero):
		if g.rules.can_weapon(weapons,item.id): return item
		for w in weapons:
			var matches=g.rules.data.weapons.filter(func(entry):return entry.id==w.id)
			if not matches.is_empty():
				var weapon=matches[0].duplicate(true)
				weapon.kind="weapon";weapon.tier=1;weapon.strength=2.0
				return weapon
	if item.kind=="item" and HeroRules.card_fits(hero,item) and not banished.has(item.effects[0].key): return item
	for entry in g.rules.data.loot:
		if entry.kind=="item" and entry.effects.size()==1 and not banished.has(entry.effects[0].key) and HeroRules.card_fits(hero,entry):
			var fallback=entry.duplicate(true)
			fallback.name=fallback.title;fallback.strength=2.0;fallback.tier=1;fallback.effects[0].amount*=2
			return fallback
	return {}

func available(g,item,weapons,hero,stats,banished):
	if item.is_empty(): return false
	if item.kind=="weapon": return HeroRules.armed(hero) and g.rules.can_weapon(weapons,item.id)
	if banished.has(item.effects[0].key): return false
	if item.has("deal"): return Bargains.valid(item.deal,hero,weapons,stats,deals)
	return HeroRules.card_fits(hero,item)

func replacements(g,weapons,hero,stats,banished):
	var fresh={}
	for i in range(3):
		if i==locked or sold.has(i): continue
		var before=offer(g,i,weapons,hero,stats,banished)
		var original=slots[i]
		for turn in range(1,9):
			slots[i]=draw(g,i,rolls*8+turn)
			var next=offer(g,i,weapons,hero,stats,banished)
			if next.get("id","")!=before.get("id","") and available(g,next,weapons,hero,stats,banished):
				fresh[i]=next
				break
		slots[i]=original
	return fresh

func cost():
	return 10<<mini(3,rolls)

func transact(g,msg,weapons,hero,stats,funds,banished):
	var i=int(msg.index)
	var action=msg.action
	if i<0 or i>3 or int(msg.rev)!=revision or sold.has(i) and action!="roll": return {}
	var item=offer(g,i,weapons,hero,stats,banished)
	var amount=price(g,i,stats) if action=="purchase" else cost() if action=="roll" else 0
	if amount!=int(msg.price) or funds<amount or msg.offer!=item.get("id",""): return {}
	match action:
		"roll":
			var fresh=replacements(g,weapons,hero,stats,banished)
			if fresh.is_empty(): return {}
			for slot in fresh: slots[slot]=fresh[slot]
			rolls+=1
		"lock":
			if locked==i: locked=-1
			elif i<3 and locked<0 and available(g,item,weapons,hero,stats,banished):
				frozen_price=price(g,i,stats)
				locked=i
				slots[i]=item
			else: return {}
		"purchase":
			if not available(g,item,weapons,hero,stats,banished): return {}
			if item.get("deal","") in Bargains.SHARED and not g.update.agreed(item.deal): return {}
			if item.has("deal"): deals[item.deal]=true
			sold[i]=amount
			if locked==i: locked=-1
		_: return {}
	revision+=1
	receipt={"type":"big_purchase","action":action,"index":i,"price":amount,"balance":funds-amount,"realm":g.realm,"rev":revision,"item":item,"locked":locked,"frozen":frozen_price,"rolls":rolls,"slots":slots.duplicate(true)}
	return receipt
