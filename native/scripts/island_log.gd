extends RefCounted

var pages=[]
var current={}
var archive={}
var summary_left=0.0
var wallet_reason=""
var roster={}
var next_id=0

func begin(g):
	if not current.is_empty() and current.realm==g.realm: return
	current={"realm":g.realm,"seconds":0,"start":g.gold,"gold":g.gold,"earned":0,"spent":0,"ledger":{},
		"damage":{},"blocked":0.0,"eligible":0,"crits":0,"kills":0,"peak":g.hud.combo.count,
		"hp":0.0,"shield":0.0,"restore":0.0,"heal":0.0,"excess":0.0,"downs":0,"revives":0,
		"threats":{},"party":{},"procs":{},"events":[],"trial":false,"clear":false,"items":{}}
	member(g,g.coop.local_id)
	for id in g.coop.members: member(g,id)

func member(g,id):
	if not roster.has(id):
		next_id+=1
		roster[id]=str(next_id)
	var key=roster[id]
	if not current.party.has(key):
		current.party[key]={"name":g.coop.player_name_for(id),"damage":0.0,"kills":0,"saved":0,"bosses":0,"joined":int(g.realm_time),"time":0.0}
	if current.party[key].name=="Player": current.party[key].name=g.coop.player_name_for(id)
	return current.party[key]

func tick(g,delta):
	if current.is_empty(): return
	member(g,g.coop.local_id).time+=delta
	for id in g.coop.members:
		if id!=g.coop.local_id and not g.coop.members[id].get("disconnected",false): member(g,id).time+=delta
	var seen={}
	for item in g.owned:
		if seen.has(item.id): continue
		seen[item.id]=true
		if not current.items.has(item.id):
			var effects=[]
			for effect in item.get("effects",[]): effects.append(g.rules.describe(effect))
			current.items[item.id]={"name":item.get("name",item.id),"bonus":item.get("terms",", ".join(effects)),"time":0.0}
		current.items[item.id].time+=delta

func proc(key,value):
	if current.is_empty() or value<=0: return
	current.procs[key]=current.procs.get(key,0.0)+value

func wallet(delta):
	if not current.is_empty() and delta!=0:
		var key=wallet_reason if wallet_reason!="" else ("Other income" if delta>0 else "Other costs")
		current.ledger[key]=current.ledger.get(key,0)+delta
		current.earned+=maxi(0,delta)
		current.spent+=maxi(0,-delta)
	wallet_reason=""

func incoming(key,hp,shield):
	if current.is_empty(): return
	current.hp+=hp
	current.shield+=shield
	var pair=current.threats.get(key,[0.0,0.0])
	current.threats[key]=[pair[0]+hp,pair[1]+shield]

func event(g,title):
	if not current.is_empty() and current.events.size()<32: current.events.append(clock(g.realm_time)+"  "+title)

func finish(g,clear,travel=false):
	if current.is_empty(): return
	var key=str(current.realm)
	current.clear=clear
	current.seconds=int(g.realm_time)
	current.gold=g.gold
	current.trial=g.Journey.completed(g)
	if g.coop.active and g.coop.hosting:
		archive[key]=current.party.duplicate(true)
		g.coop.broadcast({"type":"big_island","realm":g.realm,"party":current.party})
	elif archive.has(key): current.party=archive[key]
	if not pages.any(func(p):return p.realm==current.realm): pages.append(current)
	current={}
	if travel: summary_left=8.0

func sync_party(data):
	for key in data:
		archive[key]=data[key]
		for page in pages:
			if str(page.realm)==key: page.party=data[key]

static func clock(seconds):
	return "%d:%02d" % [int(seconds)/60,int(seconds)%60]

static func title(p):
	return ("Final arena" if p.realm==RealmWorld.ARENA else "Island %d" % (p.realm+1))+(" cleared" if p.clear else " unfinished")

static func summary(g,p):
	var top="—"
	var amount=0
	for key in p.damage:
		if p.damage[key]>amount:
			top=RunReport.source_name(g,key)
			amount=p.damage[key]
	return "%s   ·   %s   ·   %d kills   ·   %s   ·   +%d / −%d gold" % [title(p),clock(p.seconds),p.kills,top,p.earned,p.spent]

static func render(h,p,rows):
	var total=p.damage.values().reduce(func(a,b):return a+b,0.0)
	var crit="%.1f%%" % (100.0*p.crits/p.eligible) if p.eligible else "—"
	rows.add_child(h.label("OFFENSE    %.1f damage   ·   %.1f blocked   ·   Crit %s   ·   Peak ×%d" % [total,p.blocked,crit,p.peak],18))
	var keys=p.damage.keys()
	keys.sort_custom(func(a,b):return p.damage[a]>p.damage[b])
	for key in keys:
		rows.add_child(h.label("%s    %.1f    (%.1f%%)" % [RunReport.source_name(h.game,key),p.damage[key],100*p.damage[key]/maxf(total,.001)],16))
	rows.add_child(h.label("SURVIVAL    −%.1f HP   ·   −%.1f shield   ·   %d downs   ·   %d revives" % [p.hp,p.shield,p.downs,p.revives],18))
	rows.add_child(h.label("Recovered %.1f HP and %.1f shield   ·   %.1f excess healing" % [p.heal,p.restore,p.excess],16))
	keys=p.threats.keys()
	keys.sort_custom(func(a,b):return p.threats[a][0]+p.threats[a][1]>p.threats[b][0]+p.threats[b][1])
	for key in keys: rows.add_child(h.label("%s    %.1f HP   /   %.1f shield" % [key,p.threats[key][0],p.threats[key][1]],16))
	rows.add_child(h.label("WALLET    %d → %d gold   ·   Trial %s" % [p.start,p.gold,"won" if p.trial else "—"],18))
	for key in p.ledger: rows.add_child(h.label("%s    %+d" % [key,p.ledger[key]],16))
	for line in p.events: rows.add_child(h.label(line,16))
	for m in p.party.values():
		rows.add_child(h.label("%s   %s%s   ·   %.0f damage   ·   %d kills   ·   %d rescues   ·   %d bosses" % [m.name,clock(m.time)," (late)" if m.joined>1 else "",m.damage,m.kills,m.saved,m.bosses],16))
	for key in p.get("procs",{}): rows.add_child(h.label("%s    %.1f" % [key,p.procs[key]],16))
	for item in p.items.values(): rows.add_child(h.label("%s   ·   %s   ·   %s" % [item.name,item.bonus,clock(item.time)],15))
