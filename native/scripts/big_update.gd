extends Node3D
# Local presentation with host-authoritative optional events and rescue channels.
var game
var banish_charges=5
var focused_offer=0
var downed=false
var rescue_hold=false  # the helper's rescue code is complete
var rescue_step=0  # arrows of the code entered so far
var rescue_coding=false  # holding E / X at a downed friend: movement keys enter the code
var rescue_progress={}
var downed_ids={}
var merchant: Node3D
var merchant_position=Vector3.ZERO
const Shelf=preload("res://scripts/dyleris_shelf.gd")
var shelf=Shelf.new()
var guests={}
var stock=[]
var purchased={}
var pending_purchase=-1
var beacon: Node3D
var beacon_position=Vector3.ZERO
var beacon_state="idle"
var beacon_seconds=0.0
var beacon_budget=180
var beacon_claimed={}
var beacon_absent=0.0
# Starfall crash: one map event per island that rewards walking to the far rim.
var crash: Node3D
var crash_position=Vector3.ZERO
var crash_state="idle"
var crash_at=0.0
var crash_claimed=false
var pings=[]
var ping_clock=0.0
var quip_clock=0.0
var quip_times={}
var run_damage=0.0
var party_damage=0.0
var rescue_interrupt_until=0.0
var run_xp=0.0
var run_coins=0.0
var run_revives=0
var run_rescues=0
var memories={}
var mimic={}
var mimic_clock=0.0

func setup(owner_game): game=owner_game

func new_run():
	shelf=Shelf.new();guests.clear()
	game.rules.banished.clear();game.rules.no_weapons=false;downed=false;downed_ids.clear();rescue_progress.clear()
	run_damage=0;party_damage=0;run_xp=0;run_coins=0;run_revives=0;run_rescues=0;memories.clear();quip_times.clear();quip_clock=0
	if is_instance_valid(magnet_node): magnet_node.queue_free();magnet_node=null
	if is_instance_valid(crash): crash.queue_free();crash=null
	crash_state="idle";crash_claimed=false
	magnet_turrets=[];magnet_active=false;magnet_spent=false;magnet_hold=0.0

func realm_started():
	if downed: game.hp=game.stats.maxHp*.4;game.invulnerable=3
	for node in [merchant,beacon]:
		if is_instance_valid(node): node.queue_free()
	merchant=null;beacon=null;stock=[];purchased.clear();beacon_claimed.clear()
	if is_instance_valid(magnet_node): magnet_node.queue_free();magnet_node=null
	magnet_turrets=[];magnet_active=false;magnet_spent=false;magnet_hold=0.0
	banish_charges=5;pending_purchase=-1;downed=false;downed_ids.clear();rescue_progress.clear()
	beacon_state="idle";beacon_seconds=0;beacon_absent=0;mimic.clear();pings.clear()
	if is_instance_valid(crash): crash.queue_free();crash=null
	crash_state="idle";crash_claimed=false
	if game.realm==RealmWorld.ARENA: return
	var rng=RandomNumberGenerator.new();rng.seed=game.seed_value+game.realm*839
	var angle=rng.randf()*TAU
	merchant_position=Vector3(cos(angle),0,sin(angle))
	merchant_position*=minf(230.0,game.world.shore_radius(merchant_position*230.0)-RealmWorld.RIM_START-30.0)
	merchant_position.y=game.world.height_at(merchant_position.x,merchant_position.z)
	merchant=Node3D.new();merchant.position=merchant_position;add_child(merchant)
	ToonArt.tube(merchant,Color("bd8269"),Vector3(0,.7,0),.55,.7,1.4)
	ToonArt.ball(merchant,Color("efd4a1"),Vector3(0,1.8,0),Vector3(.9,.8,.8))
	ToonArt.tube(merchant,Color("a378c8"),Vector3(0,2.3,0),.1,.75,.65)
	for x in [-.65,.65]: ToonArt.ball(merchant,Color("edbf56"),Vector3(x,1.2,0),Vector3(.5,.3,.5))
	# Starfall crash: lands mid-map on the far rim, away from the portal ring.
	# The walk out there is the exploration reward: an event chest and gold,
	# guarded by whatever the fall draws.
	var cangle=angle+2.6
	crash_at=70.0+rng.randf()*50.0
	crash_position=Vector3(cos(cangle),0,sin(cangle))
	crash_position*=minf(300.0,game.world.shore_radius(crash_position*300.0)-RealmWorld.RIM_START-20.0)
	crash_position.y=game.world.height_at(crash_position.x,crash_position.z)
	shelf.travel(game)
	stock=shelf.slots
	for s in guests.values(): s.travel(game)
	sync_deals()
	# Inside the playable ground: at 310 m it could sit past the edge of a
	# smaller island, and "Signal Served" could not be earned there.
	angle+=1.9;beacon_position=Vector3(cos(angle),0,sin(angle))
	beacon_position*=minf(310.0,game.world.shore_radius(beacon_position*300.0)-RealmWorld.RIM_START-30.0)
	beacon_position.y=game.world.height_at(beacon_position.x,beacon_position.z)
	beacon=Node3D.new();beacon.position=beacon_position;add_child(beacon)
	ToonArt.tube(beacon,Color("617886"),Vector3(0,1.2,0),.2,.5,2.4)
	ToonArt.ball(beacon,Color("8be7ef"),Vector3(0,2.6,0),Vector3(.8,.8,.8))
	if game.chests.size()>2:
		var chest=game.chests[2];chest.mimic=true
	# Magnet building: spawns once (realm 1), defended by 3 turrets, then sucks up XP/gold.
	magnet_position=Vector3(rng.randf_range(-150,150),0,rng.randf_range(-150,150))
	magnet_position.y=game.world.height_at(magnet_position.x,magnet_position.z)
	magnet_node=Node3D.new();magnet_node.position=magnet_position;add_child(magnet_node)
	# Pulled XP gathers here, beside the magnet, into one orb the player collects.
	magnet_heap_spot=magnet_position+Vector3(3.4,0,0);magnet_heap_spot.y=game.world.height_at(magnet_heap_spot.x,magnet_heap_spot.z)
	# Split iron jaws frame the bright core; the silhouette reads at combat distance.
	ToonArt.tube(magnet_node,Color("263849"),Vector3(0,.25,0),1.7,2.0,.5)
	ToonArt.tube(magnet_node,Color("d2aa62"),Vector3(0,.54,0),1.45,1.6,.12)
	for side in [-1,1]:
		var jaw=BoxMesh.new();jaw.size=Vector3(.65,3.1,.8)
		var pillar=ToonArt.part(magnet_node,jaw,Color("394a68"),Vector3(side*.95,2,0));pillar.rotation.z=-side*.14
		var tip=BoxMesh.new();tip.size=Vector3(.68,.6,.86)
		var cap=ToonArt.part(magnet_node,tip,Color("43eaff"),Vector3(side*.75,3.45,0))
		var glow=game.material(Color("43eaff"),2.5);cap.material_override=glow
	var core=ToonArt.ball(magnet_node,Color("70eaff"),Vector3(0,2.3,0),Vector3(.8,1.05,.8));core.material_override=game.material(Color("43eaff"),3.0)
	var halo=TorusMesh.new();halo.inner_radius=1.3;halo.outer_radius=1.42
	var ring=ToonArt.part(magnet_node,halo,Color("4ddcf0"),Vector3(0,2.3,0));ring.rotation.x=PI/2;ring.material_override=game.material(Color("43eaff"),2.0)
	var light=OmniLight3D.new();light.light_color=Color("43cfff");light.light_energy=2;light.omni_range=9;light.position.y=2;magnet_node.add_child(light)
	magnet_turrets=[]
	magnet_turret_count=3
	magnet_active=false
	if game.coop.active and not game.coop.hosting: return
	for t in range(3):
		var ta=TAU*float(t)/3.0
		var tp=magnet_position+Vector3(cos(ta)*10,0,sin(ta)*10)
		var before=game.enemies.size()
		game.spawn_enemy(0,false,tp,false,true)
		if game.enemies.size()>before: magnet_turrets.append(game.enemies[-1])
	magnet_turret_count=magnet_turrets.size()

func caption(node: Node3D,text: String,height: float):
	var label=Label3D.new();label.text=text;label.font_size=24;label.position.y=height
	label.billboard=BaseMaterial3D.BILLBOARD_ENABLED;label.no_depth_test=false;node.add_child(label)

func note(key: String):
	memories[key]=int(memories.get(key,0))+1;game.achievement_event(key)

func recap() -> String:
	# Short and plain (user, November 2): no best-run, region or landmark counts.
	# Co-op only: how often you got back up after being downed (revives) and how
	# many downed friends you brought back (rescues).
	var text="SURVIVED %02d:%02d · LEVEL %d · %d BOSS PHASES" % [int(game.elapsed)/60,int(game.elapsed)%60,game.level,game.boss_phases_reached]
	if game.coop.active: text+="
"+party_line()
	return text

func party_line() -> String:
	return "♥ GOT BACK UP ×%d · ✚ FRIENDS SAVED ×%d · PARTY DAMAGE %d" % [run_revives,run_rescues,party_damage]

func banish(index: int):
	if game.mode!="offer" or banish_charges<=0 or index<0 or index>=game.offers.size(): return
	var item=game.offers[index]
	if item.kind in ["weapon","evolution"]: game.hud.tell("Choose a bonus card to banish");return
	var key=item.effects[0].key;game.rules.banished.append(key);banish_charges-=1
	game.offers=game.roll_offers()
	game.hud.show_offers(game.offers,game.offer_source,false);game.hud.tell("Banished "+game.rules.data.labels.get(key,key)+" for this run")

func hint() -> String:
	var drag=ControlBindings.display(game.career.data.settings,"carry","controller" if game.input_kind=="xbox" else "keyboard")
	if not downed and CarryRescue.carrying>=0 and rescue_target(game.player.position,game.coop.local_id)<=0: return "⛓ %s LET GO" % drag
	if not downed and CarryRescue.carrying<0 and CarryRescue.through(game,CarryRescue.find(game)): return "⛓ %s · PULL THEM THROUGH" % drag
	if not downed and Lasso.mine>=0: return "⛓ %s · TOSS" % drag
	if downed:
		var seconds=float(rescue_progress.get(game.coop.local_id,rescue_progress.get(str(game.coop.local_id),0)))
		return "DOWNED · CODE %d / %d · SPACE: WATCH NEXT · 1–0: CHEER" % [roundi(seconds/3.0*RescueCode.LENGTH),RescueCode.LENGTH]
	if rescue_target(game.player.position,game.coop.local_id)>0: return "HOLD E / X + MOVE KEYS · RESCUE CODE · %s · DRAG UNDER THE ISLAND" % drag
	if is_instance_valid(merchant) and game.player.position.distance_to(merchant.position)<3.5: return "E / X · DYLERIS"
	if crash_state=="open" and not crash_claimed and game.player.position.distance_to(crash_position)<4.5: return "E / X · DIG THE STAR CRASH"
	if is_instance_valid(beacon) and game.player.position.distance_to(beacon_position)<4 and beacon_state=="idle": return "E / X · ACTIVATE SUPPLY · DEFEND 25 s"
	if beacon_state=="defending": return "SUPPLY · %d s · STAY WITHIN 14 m" % ceili(25-beacon_seconds)
	if is_instance_valid(magnet_node) and game.player.position.distance_to(magnet_position)<5:
		if magnet_active: return "MAGNET ACTIVE · Watch the orb grow!"
		if magnet_spent: return "E.X.P. MAGNET · SPENT FOR THIS MAP"
		if magnet_turret_count>0: return "MAGNET · Destroy %d turrets first" % magnet_turret_count
		return "E / X · ACTIVATE E.X.P. MAGNET"
	return ""

func interact() -> bool:
	if downed or rescue_target(game.player.position,game.coop.local_id)>0: return true
	if is_instance_valid(merchant) and game.player.position.distance_to(merchant.position)<3.5: merchant_menu();return true
	if is_instance_valid(beacon) and game.player.position.distance_to(beacon_position)<4 and beacon_state=="idle":
		if game.coop.active and not game.coop.hosting: game.coop.send_to(game.coop.owner_id,{"type":"big_action","action":"beacon","realm":game.realm})
		else: activate_beacon()
		return true
	# Magnet interaction: activate when turrets are destroyed.
	if is_instance_valid(magnet_node) and game.player.position.distance_to(magnet_position)<5:
		if not magnet_active and not magnet_spent and magnet_turret_count<=0:
			if game.coop.active and not game.coop.hosting:
				game.coop.send_to(game.coop.owner_id,game.coop.pose())
				game.coop.send_to(game.coop.owner_id,{"type":"big_action","action":"magnet","realm":game.realm})
			else: activate_magnet()
			return true
	# Starfall crash: the host owns the crater; clients ask him to dig it.
	if crash_state=="open" and not crash_claimed and game.player.position.distance_to(crash_position)<4.5:
		if game.coop.active and not game.coop.hosting:
			game.coop.send_to(game.coop.owner_id,game.coop.pose())
			game.coop.send_to(game.coop.owner_id,{"type":"big_action","action":"crash","realm":game.realm})
		else: claim_crash()
		return true
	return false

# One pull per map: every XP orb lying anywhere on the map at activation flies to
# the heap beside the magnet and merges into one giant orb for the player to
# collect. Orbs dropped later are not pulled; the magnet is spent once its haul lands.
func activate_magnet():
	if magnet_active or magnet_spent or magnet_turret_count>0 or not is_instance_valid(magnet_node): return
	magnet_active=true;magnet_hold=2.5
	tag_magnet_loot()
	game.hud.tell("XP MAGNET!",2)

func tag_magnet_loot():
	for pickup in game.pickups:
		if pickup.kind=="xp": pickup.magnet_pull=true

func magnet_tick(delta: float):
	if not magnet_active: return
	magnet_hold=maxf(0,magnet_hold-delta)
	if magnet_hold<=0 and not game.pickups.any(func(p):return p.get("magnet_pull",false)):
		magnet_active=false;magnet_spent=true

# --- starfall crash ------------------------------------------------------------
# One per island: mid-map clock, far rim, host-authoritative. The fall draws a
# swarm and drops gold; digging the crater opens an event chest. Exploring the
# edge of the map becomes worth the walk.
func crash_step(delta: float):
	if game.realm==RealmWorld.ARENA: return
	if crash_state=="idle":
		if game.realm_time>=crash_at:
			crash_state="falling"
			crash=Node3D.new();crash.position=crash_position+Vector3(0,52,0);add_child(crash)
			ToonArt.ball(crash,Color("ffb35c"),Vector3.ZERO,Vector3(.8,.8,.8))
			ToonArt.ball(crash,Color("fff2c8"),Vector3(0,1.0,0),Vector3(.35,.5,.35))
			game.hud.tell("A STAR FELL BEYOND THE RIM",2)
			if not game.coop.active or game.coop.hosting: game.coop.broadcast({"type":"big_crash","state":"falling","position":CoopSession.array(crash_position),"realm":game.realm})
	elif crash_state=="falling":
		if is_instance_valid(crash):
			crash.position.y=maxf(crash_position.y+1.0,crash.position.y-delta*16)
			if crash.position.y<=crash_position.y+1.01 and (not game.coop.active or game.coop.hosting): crash_impact()
	elif crash_state=="open" and is_instance_valid(crash):
		crash.rotation.y+=delta*.4

func crash_impact():
	crash_state="open"
	if is_instance_valid(crash): crash.queue_free();crash=null
	crash_visual()
	# The fall draws a swarm: reaching the crater is a fight, not a stroll.
	for k in range(6): game.spawn_enemy(9.0,false,crash_position+Vector3(randf_range(-9,9),0,randf_range(-9,9)))
	for k in range(5): game.spawn_pickup(crash_position+Vector3(randf_range(-4,4),1.0,randf_range(-4,4)),"gold",6.0)
	game.hud.tell("THE CRASH DREW A SWARM",2)
	if game.coop.active and game.coop.hosting: game.coop.broadcast({"type":"big_crash","state":"open","position":CoopSession.array(crash_position),"realm":game.realm})

func crash_visual():
	crash=Node3D.new();crash.position=crash_position;add_child(crash)
	var disc=CylinderMesh.new();disc.top_radius=3.0;disc.bottom_radius=3.0;disc.height=.12
	game.shape(disc,Color("241a20"),crash,Vector3(0,.05,0))
	for k in range(5):
		var shard=ToonArt.ball(crash,Color("ff8a4c"),Vector3(cos(k*TAU/5)*2.3,.55,sin(k*TAU/5)*2.3),Vector3(.3,.55,.3))
		shard.rotation.z=cos(k*1.7)*.45
	ToonArt.ball(crash,Color("ffd27a"),Vector3(0,.7,0),Vector3(.5,.5,.5))

func claim_crash():
	if crash_claimed or crash_state!="open": return
	crash_claimed=true
	game.make_chest(crash_position,false,true)
	game.hud.tell("STAR CRASH CLAIMED",2)
	if game.coop.active and game.coop.hosting: game.coop.broadcast({"type":"big_crash","state":"claimed","position":CoopSession.array(crash_position),"realm":game.realm})

func crash_broadcast(message: Dictionary):
	if int(message.get("realm",-1))!=game.realm: return
	var p=CoopSession.vector(message.get("position",[]))
	if not p.is_finite(): return
	crash_position=p
	var state=str(message.get("state",""))
	if state=="falling" and crash_state=="idle":
		crash_state="falling"
		crash=Node3D.new();crash.position=crash_position+Vector3(0,52,0);add_child(crash)
		ToonArt.ball(crash,Color("ffb35c"),Vector3.ZERO,Vector3(.8,.8,.8))
		game.hud.tell("A STAR FELL BEYOND THE RIM",2)
	elif state=="open" and crash_state!="open":
		crash_state="open"
		if is_instance_valid(crash): crash.queue_free();crash=null
		crash_visual()
	elif state=="claimed":
		crash_claimed=true
		if is_instance_valid(crash): crash.queue_free();crash=null

func merchant_menu():
	quip("discovery")
	game.mode="merchant"
	var first=Dropai.reveal(game)
	var box=game.hud.open("DYLERIS    ·    %d COINS" % game.gold,"Three dropai marked on your map   ·   Reserve one offer through travel" if first else "Reserve one offer through travel   ·   Legendary bargains never reroll")
	box.add_theme_constant_override("separation",16)
	var focus_target=null
	for i in range(4):
		var item=merchant_item(i,game.equipped)
		var price=merchant_price(i)
		var sold=shelf.sold.has(i)
		var valid=shelf.available(game,item,game.equipped,game.hero,game.stats,game.rules.banished)
		var consent=agreed(item.get("deal",""))
		var panel=PanelContainer.new()
		var surface=game.hud.menu_style(Color("282316") if i==3 else ThemeTokens.MENU_PANEL_RAISE,ThemeTokens.MENU_GOLD if i==3 else ThemeTokens.MENU_BORDER,12)
		surface.content_margin_left=16;surface.content_margin_right=16
		surface.content_margin_top=12;surface.content_margin_bottom=12
		panel.add_theme_stylebox_override("panel",surface)
		box.add_child(panel)
		var row=HBoxContainer.new();row.add_theme_constant_override("separation",20);panel.add_child(row)
		var icon=PowerIcon.new()
		icon.key=str(item.get("id","luck"));icon.weapon_icon=item.get("kind","")=="weapon"
		icon.custom_minimum_size=Vector2(76,76);row.add_child(icon)
		var col=VBoxContainer.new();col.size_flags_horizontal=Control.SIZE_EXPAND_FILL;row.add_child(col)
		col.alignment=BoxContainer.ALIGNMENT_CENTER
		col.add_child(game.hud.label(("★ LEGENDARY    " if i==3 else "")+item.get("name","No compatible offer"),19,ThemeTokens.STAR_GOLD if i==3 else ThemeTokens.MENU_TEXT))
		if not item.is_empty():
			var desc=preview(item)
			var line=game.hud.label(desc,15)
			line.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
			col.add_child(line)
		if i<3 and not sold:
			var lock=game.hud.button("RELEASE" if shelf.locked==i else "LOCK",func():shop_action("lock",i))
			lock.disabled=pending_purchase>=0 or shelf.locked!=i and (not valid or shelf.locked>=0)
			row.add_child(lock)
		var caption="SOLD" if sold else "INCOMPATIBLE" if not valid else "NEEDS PARTY VOTE" if not consent else "%d COINS" % price
		if not sold and valid and consent and game.gold<price: col.add_child(game.hud.label("Need %d more coins" % (price-game.gold),14,ThemeTokens.STAR_GOLD))
		var buy=game.hud.button(caption,func():purchase(i),true)
		buy.name="Purchase"+str(i)
		buy.disabled=sold or not valid or not consent or pending_purchase>=0 or game.gold<price
		buy.custom_minimum_size=Vector2(210,60);row.add_child(buy)
		if not buy.disabled and focus_target==null: focus_target=buy
	var actions=HBoxContainer.new();box.add_child(actions)
	actions.add_theme_constant_override("separation",14)
	var roll=game.hud.button("REROLL   %d" % shelf.cost(),func():shop_action("roll",0))
	roll.disabled=pending_purchase>=0 or game.gold<shelf.cost() or shelf.replacements(game,game.equipped,game.hero,game.stats,game.rules.banished).is_empty()
	actions.add_child(roll)
	var sell=game.hud.button("SELL / RECYCLE",sell_menu)
	sell.disabled=pending_purchase>=0
	actions.add_child(sell)
	if game.coop.active:
		for id in Bargains.SHARED:
			var vote=game.hud.button(("✓ " if shelf.votes.has(id) else "ALLOW ")+Bargains.LIST[id][0],func():vote_deal(id))
			vote.tooltip_text=Bargains.LIST[id][2]
			actions.add_child(vote)
		box.add_child(game.hud.label("Voting allows faster enemies (Clock) or extra spawns (Disaster) for everyone. All players must agree.",15))
	var leave=game.hud.button("LEAVE",game.hud.close)
	actions.add_child(leave)
	(focus_target if focus_target!=null else leave).grab_focus()

func preview(item):
	if item.has("deal"): return item.terms+"\n"+Bargains.preview(game,item.deal)
	if item.kind=="weapon":
		var same=game.equipped.filter(func(w):return w.id==item.id)
		var change="New weapon" if same.is_empty() else "Rank %d → %d    ·    Power %.2f → %.2f" % [same[0].rank,same[0].rank+1,same[0].power,same[0].power+item.strength*.3]
		return change+"    ·    "+WeaponDetails.describe(item.id)
	var after=game.stats.duplicate(true)
	game.rules.apply_effects(after,item.effects)
	var effect=item.effects[0]
	var current=Bargains.adjust(game.deals,effect.key,game.stats.get(effect.key,0))
	var next=Bargains.adjust(game.deals,effect.key,after.get(effect.key,0))
	return game.rules.describe(effect)+"    %.2f → %.2f" % [current,next]

func shop_stats():
	var stats=game.stats.duplicate()
	stats.luck=game.stat("luck")
	return stats

func merchant_price(i: int) -> int:
	return shelf.price(game,i,shop_stats())

func merchant_item(i: int,weapons: Array) -> Dictionary:
	return shelf.offer(game,i,weapons,game.hero,game.stats,game.rules.banished)

func purchase(i: int):
	shop_action("purchase",i)

func shop_action(action,i):
	if game.mode!="merchant" or pending_purchase>=0 or i<0 or i>3: return
	var price=merchant_price(i) if action=="purchase" else shelf.cost() if action=="roll" else 0
	if price>game.gold: return
	var msg={"type":"big_action","action":action,"index":i,"price":price,"realm":game.realm,"offer":merchant_item(i,game.equipped).get("id",""),"rev":shelf.revision,"banished":game.rules.banished}
	if game.coop.active and not game.coop.hosting:
		pending_purchase=i
		game.coop.send_stats(true)
		game.coop.send_to(game.coop.owner_id,game.coop.pose())
		game.coop.send_to(game.coop.owner_id,msg)
		merchant_menu()
		return
	var result=shelf.transact(game,msg,game.equipped,game.hero,shop_stats(),game.gold,game.rules.banished)
	if not result.is_empty(): apply_receipt(result)

func apply_receipt(msg):
	var i=int(msg.index)
	pending_purchase=-1
	shelf.revision=int(msg.rev);shelf.locked=int(msg.locked);shelf.frozen_price=int(msg.frozen);shelf.rolls=int(msg.rolls)
	shelf.slots=msg.slots;stock=shelf.slots
	if msg.action!="lock":
		game.journal.wallet_reason="Purchases" if msg.action=="purchase" else "Rerolls"
		game.gold-=int(msg.price)
	if msg.action=="purchase":
		shelf.sold[i]=int(msg.price)
		purchased[str(game.coop.local_id)+":"+str(i)]=true
		var item=msg.item.duplicate(true)
		item.paid=int(msg.price)
		grant(item);note("MERCHANT")
	if game.mode=="merchant": merchant_menu()

func grant(item: Dictionary):
	if item.kind=="weapon": game.equip_weapon(item)
	else:
		var hp=game.stats.maxHp
		if item.has("deal"): Bargains.toggle(game,item.deal,true)
		else: apply_item(item)
		game.hp+=maxf(0,game.stats.maxHp-hp);game.owned.append(item)
		game.families[item.family]=int(game.families.get(item.family,0))+1
	game.hud.tell("+ "+item.name)

func apply_item(item):
	var before=game.stats.duplicate()
	Bargains.apply(game,item.get("effects",[]))
	if item.kind!="item" or item.get("effects",[]).size()!=1: return
	var effect=item.effects[0]
	if effect.key in ["damage","rate","speed","armor","regen","luck","crit","lifesteal","range","pickup","goldGain","xpGain","critPower","bossDamage","dodge","knockback","projectileSpeed","discount","walkGold","coinHeal","hurtGold"]:
		if effect.get("mode","add")!="multiply": item.salvage_delta=game.stats[effect.key]-before[effect.key]

func eligible_sale(item):
	if item.get("paid",1)<=0 or item.get("quest",false): return false
	if item.kind=="weapon": return game.equipped.size()>1 and not item.get("required",false) and item.id!=game.hero.weapon and not item.get("evolved",false)
	return item.has("deal") or item.has("salvage_delta")

func payout(item):
	return floori(.3*minf(item.paid,30+game.tier*12+(35 if item.has("deal") else 0))) if item.has("paid") else 5

func sell_menu():
	var box=game.hud.open("SALVAGE    ·    %d COINS" % game.gold,"One stack per sale   ·   Starters, last weapons and permanent upgrades are protected")
	var rows=game.hud.report_scroll(box)
	for item in game.equipped+game.owned:
		if eligible_sale(item):
			rows.add_child(game.hud.button("%s    +%d gold" % [item.name,payout(item)],func():confirm_sale(item)))
	var back=game.hud.button("BACK",merchant_menu,true);box.add_child(back);back.grab_focus()

func confirm_sale(item):
	var box=game.hud.open("SELL "+item.name,"Receive %d gold   ·   Cannot be undone" % payout(item))
	var panel=box.get_parent()
	panel.size=Vector2(810,620)
	panel.position=(game.get_viewport().get_visible_rect().size-panel.size)*.5
	box.alignment=BoxContainer.ALIGNMENT_CENTER
	var icon=PowerIcon.new()
	icon.key=game.hud.icon_key(item)
	icon.weapon_icon=item.kind=="weapon"
	icon.custom_minimum_size=Vector2(185,185)
	icon.size_flags_horizontal=Control.SIZE_SHRINK_CENTER
	box.add_child(icon)
	if item.has("deal"): box.add_child(game.hud.label("Remove "+item.terms+"\n"+Bargains.preview(game,item.deal)))
	elif item.kind=="weapon": box.add_child(game.hud.label("Lose rank %d and deployed equipment" % item.rank))
	else:
		var key=item.effects[0].key
		box.add_child(game.hud.label("%s    %.2f → %.2f" % [key,game.stats[key],game.stats[key]-item.salvage_delta]))
	box.add_child(game.hud.button("CONFIRM SALE",func():sell(item)))
	var cancel=game.hud.button("CANCEL",sell_menu,true);box.add_child(cancel);cancel.grab_focus()
	for child in box.get_children():
		if child is Label:
			child.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
			child.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	box.get_child(1).size_flags_horizontal=Control.SIZE_SHRINK_CENTER

func sell(item):
	if game.mode!="merchant" or pending_purchase>=0 or not eligible_sale(item): return
	var inventory=game.equipped if item.kind=="weapon" else game.owned
	var index=inventory.find_custom(func(entry):return is_same(entry,item))
	if index<0: return
	inventory.remove_at(index)
	if item.kind=="weapon":
		WeaponActs.unequip(item.id)
		if is_instance_valid(item.node): item.node.queue_free()
		game.sound.weapon_loop(item.id,false,game.player.position)
		game.avatar.sync_equipment(game.equipped)
	else:
		if item.has("deal"):
			Bargains.toggle(game,item.deal,false)
			shelf.deals.erase(item.deal)
			if game.coop.active and not game.coop.hosting: game.coop.send_to(game.coop.owner_id,{"type":"big_action","action":"release_deal","deal":item.deal,"realm":game.realm})
		else: game.stats[item.effects[0].key]-=item.salvage_delta
		game.families[item.family]=maxi(0,game.families.get(item.family,0)-1)
	game.journal.wallet_reason="Sales"
	game.gold+=payout(item)
	sell_menu()

func guest_shelf(id):
	if not guests.has(id):
		guests[id]=Shelf.new()
		guests[id].travel(game)
	return guests[id]

func agreed(id):
	if id not in Bargains.SHARED or not game.coop.active: return true
	if not game.coop.hosting: return game.events.get("vote_"+id,false)
	if not shelf.votes.has(id): return false
	for peer in game.coop.members:
		if peer!=game.coop.local_id and not guest_shelf(peer).votes.has(id): return false
	return true

func vote_deal(id):
	if shelf.votes.has(id): shelf.votes.erase(id)
	else: shelf.votes[id]=true
	if game.coop.hosting: sync_deals()
	else: game.coop.send_to(game.coop.owner_id,{"type":"big_action","action":"vote","realm":game.realm,"deal":id,"on":shelf.votes.has(id)})
	merchant_menu()

func share_deal(id,on):
	if on: shelf.deals[id]=true
	else: shelf.deals.erase(id)
	sync_deals()

func sync_deals():
	if game.coop.active and not game.coop.hosting: return
	for id in Bargains.SHARED:
		game.events["vote_"+id]=agreed(id)
		game.events["deal_"+id]=game.deals.has(id) or guests.values().any(func(s):return s.deals.has(id))

func remote_shop(sender,message,member,p):
	var s=guest_shelf(sender)
	var result={}
	if int(message.get("rev",-2))==s.revision-1 and not s.receipt.is_empty(): result=s.receipt
	elif is_instance_valid(merchant) and p.distance_to(merchant.position)<4 and member.get("hp",0)>0 and message.has_all(["index","rev","offer","price","banished"]) and message.banished is Array:
		var heroes=game.rules.data.heroes.filter(func(h):return h.model==member.get("model",""))
		var hero=member.get("hero",heroes[0] if not heroes.is_empty() else {})
		var weapons=[]
		for w in member.get("weapons",[]):
			var found=game.rules.data.weapons.filter(func(entry):return entry.id==w.id)
			if not found.is_empty(): weapons.append(found[0])
		result=s.transact(game,message,weapons,hero,member.get("stats",{}),member.get("gold",0),message.banished)
		if not result.is_empty():
			member.gold=result.balance
			if message.action=="purchase":
				purchased[str(sender)+":"+str(message.index)]=true
				sync_deals()
	if game.coop.test_mode: print("SHOP_TEST host ",message.action," distance ",p.distance_to(merchant.position)," hp ",member.get("hp",0)," accepted ",not result.is_empty())
	game.coop.send_to(sender,result if not result.is_empty() else {"type":"big_purchase_rejected","realm":game.realm})

func activate_beacon():
	if beacon_state!="idle": return
	beacon_state="defending";beacon_seconds=0;beacon_absent=0;beacon_budget=180+game.tier*60
	game.hud.tell("DEFEND!",2);quip("discovery")

func award_beacon():
	var id=str(game.coop.local_id)
	if beacon_claimed.has(id): return
	beacon_claimed[id]=true;note("BEACON")
	game.offer_kind="item";game.offer_elite=true;game.offer_rerolls=0;game.offer_source="beacon"
	game.offers=game.rules.offers("item",game.stats.luck,true,game.stats,game.equipped)
	game.mode="offer";game.hud.show_offers(game.offers,"beacon")

func start_mimic(chest: Dictionary) -> bool:
	if not chest.get("mimic",false) or chest.get("mimic_revealed",false): return false
	# Reveal before payment; the real paid reward remains at the original position.
	chest.mimic_revealed=true;note("MIMIC");quip("discovery")
	var node=Node3D.new();node.position=chest.node.position;add_child(node)
	ToonArt.ball(node,Color("d8ad5f"),Vector3(0,.6,0),Vector3(1.3,.9,1))
	for x in [-.3,.3]:
		ToonArt.ball(node,Color("fff8da"),Vector3(x,.8,-.48),Vector3(.3,.35,.2))
		ToonArt.ball(node,Color("574536"),Vector3(x,.8,-.59),Vector3(.13,.18,.06))
	caption(node,"NOPE!",1.5);mimic={"node":node,"life":5.0,"drop":0.0}
	game.hud.tell("MIMIC!",2)
	return true

func send_ping():
	if game.mode!="playing" or ping_clock>0: return
	ping_clock=2;note("PING")
	if game.coop.active: game.career.bump("coop_pings")
	var p=game.player.position+Vector3.FORWARD.rotated(Vector3.UP,game.yaw)*12
	var label="DESTINATION"
	var chest=game.chests.filter(func(c):return not c.opened and c.node.position.distance_to(p)<12)
	var enemy=game.nearest_enemy(p,8)
	if not chest.is_empty(): p=chest[0].node.position;label="TREASURE"
	elif not enemy.is_empty(): p=enemy.node.position;label="THREAT"
	p.y=game.world.height_at(p.x,p.z)
	var message={"type":"big_ping","position":CoopSession.array(p),"label":label,"actor":game.coop.local_id,"realm":game.realm}
	if game.coop.active and not game.coop.hosting: game.coop.send_to(game.coop.owner_id,message)
	else: show_ping(message);game.coop.broadcast(message)

func show_ping(message: Dictionary):
	if int(message.get("realm",-1))!=game.realm: return
	var p=CoopSession.vector(message.get("position",[]))
	if not p.is_finite(): return
	var marker=Node3D.new();marker.position=p;add_child(marker)
	caption(marker,str(message.get("label","DESTINATION")),3)
	var ring=TorusMesh.new();ring.inner_radius=.7;ring.outer_radius=1.0
	game.shape(ring,Color("edbf56"),marker,Vector3(0,.15,0),.3)
	pings.append({"position":p,"node":marker,"life":8.0,"label":str(message.get("label","PING"))})
	game.sound.ui_effect("party_ping")
	if pings.size()>8: pings[0].node.queue_free();pings.pop_front()

func rescue_target(p: Vector3,helper: int) -> int:
	for id in downed_ids:
		if int(id)==helper: continue
		var position=game.player.position if int(id)==game.coop.local_id else CoopSession.vector(game.coop.members.get(int(id),{}).get("position",[]))
		if p.distance_to(position)<3: return int(id)
	return 0

func knocked_down():
	if downed: return
	if not game.journal.current.is_empty(): game.journal.current.downs+=1
	downed=true;game.hp=0;game.player.velocity=Vector3.ZERO
	game.melee_attacks.clear();game.avatar.finish_melee();game.avatar.body.rotation.z=.9
	game.hud.tell("DOWNED",3)
	if game.coop.hosting: downed_ids[game.coop.local_id]=true
	else: game.coop.send_to(game.coop.owner_id,{"type":"big_action","action":"down","realm":game.realm})

func revive(id: int):
	if not downed_ids.has(id): return
	downed_ids.erase(id);rescue_progress.erase(id)
	if id==game.coop.local_id: revived()
	else: game.coop.send_to(id,{"type":"big_revive","realm":game.realm})
	if game.coop.members.has(id): game.coop.members[id].hp=maxf(1,float(game.coop.members[id].get("stats",{}).get("maxHp",100))*.4)
	game.coop.broadcast({"type":"big_rescued","id":id,"realm":game.realm})

func revived():
	if not downed: return
	if not game.journal.current.is_empty(): game.journal.current.revives+=1
	run_revives+=1;downed=false;game.hp=game.stats.maxHp*.4;game.invulnerable=3;game.avatar.body.rotation.z=0
	game.hud.tell("BACK UP!",2)

func host_tick(delta: float):
	for id in downed_ids.keys():
		if int(id)!=game.coop.local_id and not game.coop.members.has(int(id)): downed_ids.erase(id);rescue_progress.erase(id)
	var helpers=game.coop.members.duplicate(true);helpers[game.coop.local_id]={"position":CoopSession.array(game.player.position),"hp":game.hp,"rescue_hold":rescue_hold,"rescue_step":rescue_step}
	var working={}
	for helper in helpers:
		var member=helpers[helper]
		# Progress is the helper's share of the rescue code (shown as 0-3 like the
		# old 3 s hold); a complete code revives.
		var step=int(member.get("rescue_step",0));var done=bool(member.get("rescue_hold",false))
		if float(member.get("hp",0))<=0 or (step<=0 and not done) or game.elapsed<float(member.get("rescue_interrupt_until",0)): continue
		var target=rescue_target(CoopSession.vector(member.get("position",[])),int(helper))
		if target<=0: continue
		var share=3.0*clampf(float(step)/RescueCode.LENGTH,0,1)
		rescue_progress[target]=maxf(share,float(rescue_progress.get(target,0)) if working.has(target) else 0.0)
		working[target]=true
		if done:
			if not game.journal.current.is_empty(): game.journal.member(game,int(helper)).saved+=1
			revive(target)
			if int(helper)==game.coop.local_id: run_rescues+=1;note("RESCUE")
			else: game.coop.send_to(int(helper),{"type":"big_memory","key":"RESCUE"})
	for id in rescue_progress.keys():
		if not working.has(id): rescue_progress.erase(id)
	if not downed_ids.is_empty() and helpers.values().all(func(m):return float(m.get("hp",0))<=0):
		game.end_run(false)
	if beacon_state=="defending":
		var present=helpers.values().any(func(m):return float(m.get("hp",0))>0 and CoopSession.vector(m.get("position",[])).distance_to(beacon_position)<14)
		beacon_absent=0 if present else beacon_absent+delta
		beacon_seconds+=delta if present else 0
		if beacon_absent>6: beacon_state="failed";game.hud.tell("SUPPLY LOST",2)
		elif beacon_seconds>=25:
			beacon_state="complete"
			for id in helpers:
				if float(helpers[id].get("hp",0))<=0: continue
				if int(id)==game.coop.local_id: award_beacon()
				else: game.coop.send_to(int(id),{"type":"big_beacon_reward","realm":game.realm})

func world_state() -> Dictionary:
	return {"downed":downed_ids.keys(),"rescue":rescue_progress,"beacon":beacon_state,"seconds":beacon_seconds,"party_damage":party_damage,"magnet_active":magnet_active,"magnet_spent":magnet_spent,"magnet_guards":magnet_turret_count}

func apply_state(state: Dictionary):
	party_damage=float(state.get("party_damage",0))
	var was_active=magnet_active;magnet_active=bool(state.get("magnet_active",false));magnet_spent=bool(state.get("magnet_spent",false))
	# Clients pull their own local drops once, when the host switches the magnet on.
	if magnet_active and not was_active: tag_magnet_loot()
	magnet_turret_count=int(state.get("magnet_guards",3))
	downed_ids.clear()
	for id in state.get("downed",[]): downed_ids[int(id)]=true
	rescue_progress=state.get("rescue",{});beacon_state=state.get("beacon","idle");beacon_seconds=float(state.get("seconds",0))

func remap_peer_id(old_id: int,new_id: int):
	if old_id<=0 or old_id==new_id: return
	if guests.has(old_id):
		if new_id>0: guests[new_id]=guests[old_id]
		guests.erase(old_id)
		sync_deals()
	if game.journal.roster.has(old_id):
		if new_id>0: game.journal.roster[new_id]=game.journal.roster[old_id]
		game.journal.roster.erase(old_id)
	if downed_ids.has(old_id):
		downed_ids.erase(old_id)
		if new_id>0: downed_ids[new_id]=true
	if rescue_progress.has(old_id):
		var progress=rescue_progress[old_id];rescue_progress.erase(old_id)
		if new_id>0: rescue_progress[new_id]=progress

func receive(sender: int,message: Dictionary) -> bool:
	var type=str(message.get("type",""))
	if not type.begins_with("big_"): return false
	if game.coop.hosting:
		if not game.coop.members.has(sender) or int(message.get("realm",-1))!=game.realm: return true
		var member=game.coop.members[sender];var p=CoopSession.vector(member.get("position",[]))
		if type=="big_ping" and float(member.get("ping_time",-3))+2<=game.elapsed:
			var marker=CoopSession.vector(message.get("position",[]))
			if marker.is_finite() and marker.distance_to(p)<30:
				member.ping_time=game.elapsed;message.actor=sender;show_ping(message);game.coop.broadcast(message)
		elif type=="big_action":
			var action=message.get("action","")
			if action=="down": downed_ids[sender]=true;member.hp=0
			elif action=="beacon" and p.distance_to(beacon_position)<4 and float(member.get("hp",0))>0: activate_beacon()
			elif action in ["lasso","hurl"]: Lasso.receive(game,sender,message)
			elif action=="magnet" and p.distance_to(magnet_position)<5 and float(member.get("hp",0))>0: activate_magnet()
			elif action=="crash":
				if crash_state=="open" and not crash_claimed and p.distance_to(crash_position)<4.5 and float(member.get("hp",0))>0: claim_crash()
			elif action in ["purchase","roll","lock"]: remote_shop(sender,message,member,p)
			elif action=="vote" and message.get("deal","") in Bargains.SHARED:
				if message.get("on",false): guest_shelf(sender).votes[message.deal]=true
				else: guest_shelf(sender).votes.erase(message.deal)
				sync_deals()
				if game.mode=="merchant": merchant_menu()
			elif action=="release_deal":
				guest_shelf(sender).deals.erase(message.get("deal",""))
				sync_deals()
	else:
		if sender!=game.coop.owner_id: return true
		if type=="big_island": game.journal.sync_party({str(message.realm):message.party});return true
		if type=="big_memory": note(str(message.key));return true
		if int(message.get("realm",-1))!=game.realm: return true
		if type=="big_treasure":
			var key="courier_"+str(message.target)
			if not game.journal.current.is_empty() and not game.journal.current.has(key):
				game.journal.current[key]=true
				game.journal.event(game,"Treasure Rush  +15 gold dropped")
				game.spawn_pickup(CoopSession.vector(message.at)+Vector3.UP*.5,"gold",15)
		elif type=="big_blocked" and not game.journal.current.is_empty(): game.journal.current.blocked+=float(message.amount)
		elif type=="big_damage":
			var amount=float(message.get("amount",0));var position_value=CoopSession.vector(message.get("position",[]))
			if not is_finite(amount) or amount<=0 or not position_value.is_finite(): return true
			run_damage+=amount;game.credit_damage(str(message.get("source","effect:coop")),amount)
			game.record_damage_number(int(message.get("enemy_id",-1)),amount,str(message.get("cause","hit")),position_value,str(message.get("source","")))
		elif type=="big_boss_voice": game.sound.boss_curse(CoopSession.vector(message.get("position",[])),int(message.get("index",0)))
		elif type=="big_ping": show_ping(message)
		elif type=="big_revive": revived()
		elif type=="big_rescued": downed_ids.erase(int(message.id))
		elif type=="big_beacon_reward": award_beacon()
		elif type=="big_purchase" and int(message.rev)==shelf.revision+1: apply_receipt(message)
		elif type=="big_purchase_rejected":
			pending_purchase=-1;game.hud.tell("Purchase unavailable")
			if game.mode=="merchant": merchant_menu()
		elif type=="big_crash": crash_broadcast(message)
	return true

# The helper's side of a rescue: next to a downed friend, holding E / X turns the
# movement keys into the rescue code (RescueCode on the HUD).
func rescue_tick(delta: float):
	var code: RescueCode=game.hud.rescue_code
	var target=0 if downed or game.mode!="playing" else rescue_target(game.player.position,game.coop.local_id)
	if target<=0:
		if code.target!=0: code.clear_code()
	elif code.target!=target: code.begin(target)
	rescue_coding=target>0 and Input.is_action_pressed("interact") and game.elapsed>=rescue_interrupt_until
	if rescue_coding and not code.complete():
		match code.read_input():
			"ok": game.sound.ui_effect("reel_tick")
			"wrong": game.sound.effect("hit",game.player.position);game.hud.tell("✖",1)
			"done": game.sound.effect("level",game.player.position)
	code.tick(delta)
	rescue_step=code.step if target>0 else 0
	rescue_hold=target>0 and code.complete()

func tick(delta: float):
	ping_clock=maxf(0,ping_clock-delta);quip_clock=maxf(0,quip_clock-delta)
	rescue_tick(delta)
	if not game.coop.active or game.coop.hosting: host_tick(delta)
	for ping in pings:
		ping.life-=delta
		if ping.life<=0: ping.node.queue_free()
	pings=pings.filter(func(p):return p.life>0)
	if is_instance_valid(merchant):
		# A small wandering orbit; host and clients use the same realm clock.
		merchant.position=merchant_position+Vector3(sin(game.realm_time*.06)*5,0,cos(game.realm_time*.06)*5)
		merchant.position.y=game.world.height_at(merchant.position.x,merchant.position.z)
	if not mimic.is_empty():
		mimic.life-=delta;mimic.drop-=delta
		var away=(mimic.node.position-game.player.position).normalized();away.y=0
		mimic.node.position+=away*delta*7;mimic.node.position.y=game.world.height_at(mimic.node.position.x,mimic.node.position.z)
		mimic.node.rotation.z=sin(game.elapsed*18)*.15
		if mimic.drop<=0: game.spawn_pickup(mimic.node.position+Vector3.UP,"gold",2);mimic.drop=.6
		if mimic.life<=0: mimic.node.queue_free();mimic.clear()
	if is_instance_valid(magnet_node):
		if not game.coop.active or game.coop.hosting:
			var remaining=magnet_turrets.filter(func(t):return not t.dead).size()
			magnet_turret_count=remaining
		if not game.coop.active or game.coop.hosting: magnet_tick(delta)
		var pulse=sin(game.realm_time*4)*(.12 if magnet_active else 0.0 if magnet_spent else .025)
		magnet_node.scale=Vector3.ONE+pulse*Vector3(1,.3,1)
		if magnet_spent and not magnet_node.has_meta("spent"):
			# A spent magnet goes dark so nobody walks back to it.
			magnet_node.set_meta("spent",true)
			for light in magnet_node.find_children("*","OmniLight3D",true,false): light.visible=false
			for part in magnet_node.find_children("*","MeshInstance3D",true,false):
				if part.material_override is StandardMaterial3D and part.material_override.emission_enabled:
					part.material_override=part.material_override.duplicate();part.material_override.emission_enabled=false;part.material_override.albedo_color=Color("39505c")
	crash_step(delta)

func quip(context: String):
	if quip_clock>0 or float(quip_times.get(context,-100))+90>game.elapsed: return
	quip_clock=45;quip_times[context]=game.elapsed
	var text={"discovery":"Well, that looks suspicious.","boss":"That one skipped leg day.","weapon":"Three hands. Still no pockets."}.get(context,"")
	game.sound.hero_quip(game.hero.id,context,game.player)

var effect_pool=[]
var shadow_mesh: PlaneMesh
var shadow_material: ShaderMaterial
var shadows=[]

# Magnet building: spawns once (realm 1), defended by 3 turrets, then sucks up XP/gold.
var magnet_node: Node3D
var magnet_position: Vector3
var magnet_turrets: Array = []
var magnet_turret_count: int
var magnet_active: bool = false
var magnet_spent: bool = false
var magnet_heap_spot: Vector3
var magnet_hold: float = 0.0
var magnet_range: float = 120.0

func effect_node(mesh: Mesh,paint: Material,p: Vector3) -> MeshInstance3D:
	var node=effect_pool.pop_back() if not effect_pool.is_empty() else MeshInstance3D.new()
	if node.get_parent()==null: game.add_child(node)
	node.mesh=mesh;node.material_override=paint;node.position=p;node.scale=Vector3.ONE;node.rotation=Vector3.ZERO;node.visible=true
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;node.set_meta("pooled_effect",true)
	return node

func release_effect(node: Node3D):
	if node.get_meta("pooled_effect",false) and effect_pool.size()<160:
		node.visible=false;effect_pool.append(node)
	else: node.queue_free()

var shadow_batch: MultiMeshInstance3D
var shadow_clock=0.0
func contact_shadows():
	shadow_clock-=game.get_physics_process_delta_time()
	if shadow_clock>0: return
	shadow_clock=.1
	if shadow_batch==null:
		shadow_mesh=PlaneMesh.new();shadow_mesh.size=Vector2(1,1)
		shadow_material=ShaderMaterial.new();shadow_material.shader=preload("res://shaders/contact_shadow.gdshader")
		shadow_batch=MultiMeshInstance3D.new();var instances=MultiMesh.new();instances.transform_format=MultiMesh.TRANSFORM_3D
		instances.use_colors=true;instances.mesh=shadow_mesh;instances.instance_count=128;shadow_batch.multimesh=instances
		shadow_batch.material_override=shadow_material;shadow_batch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;add_child(shadow_batch)
	var actors=[{"node":game.player,"radius":.7}]
	for enemy in game.enemies:
		if not enemy.dead and enemy.node.position.distance_to(game.player.position)<35: actors.append(enemy)
	for pickup in game.pickups:
		if pickup.settled and pickup.node.position.distance_to(game.player.position)<25: actors.append({"node":pickup.node,"radius":.25})
	if actors.size()>128: actors.resize(128)
	shadow_batch.multimesh.visible_instance_count=actors.size()
	for i in range(actors.size()):
		var actor=actors[i];var p: Vector3=actor.node.position;var ground=game.world.height_at(p.x,p.z)
		var radius=float(actor.get("radius",.6))*2.2
		shadow_batch.multimesh.set_instance_transform(i,Transform3D(Basis.from_scale(Vector3(radius,1,radius)),Vector3(p.x,ground+.04,p.z)))
		shadow_batch.multimesh.set_instance_color(i,Color(1,1,1,clampf(1-(p.y-ground)/5,0,1)))

func eyebrows(enemy: Dictionary):
	if enemy.biome!=1 or enemy.species!=1: return
	if not enemy.has("brows"):
		var brows=Node3D.new();enemy.node.add_child(brows);brows.position=Vector3(0,enemy.height*.8,-enemy.radius)
		for side in [-1,1]:
			var mesh=BoxMesh.new();mesh.size=Vector3(.45,.12,.12)
			var brow=game.shape(mesh,Color("574536"),brows,Vector3(side*.24,0,0));brow.rotation.z=side*.4
		enemy.brows=brows
	enemy.brows.scale=Vector3.ONE*(1+sin(enemy.windup*4)*.35)
