extends RefCounted

# Co-op message sizes in a big late-game fight: 200 enemies, 300 XP orbs on the
# ground, a full build of cards and mutations. The world snapshot must stay far
# below the 60,000-byte receive limit (above it a message is dropped), and the
# client's pose small enough to stay on the unreliable channel (1,000 bytes);
# a reliable pose waits for resends over the internet and freezes the player.
static func run(game: Node3D) -> Dictionary:
	var checks={}
	game.clear_entities();game.spawn_clock=1e9;game.mode="playing"
	for i in range(125):
		game.spawn_enemy(10.0+float(i%40));var enemy=game.enemies[-1];enemy.speed=0.0;enemy.fire=3.0;enemy.poison=2.0
	for i in range(300): game.spawn_pickup(game.player.position+Vector3(float(i%20)-10.0,.4,float(i/20)-7.0),"xp",3.0)
	var owned=game.owned.duplicate()
	for card in game.rules.data.loot.slice(0,40): game.owned.append(card.duplicate(true))
	for id in ["ember_hit","storm_crit","frost_kill","venom_dash","bloom_jump","comet_slam","wild_echo","ember_mastery"]: MutationBook.take(game,MutationBook.card(id,1));game.owned.append(MutationBook.card(id,1))
	game.coop.members[2]=game.coop.pose().merged({"hp":100.0,"token":"host-only"},true)
	# The previous population cap meant only 125 of the requested 200
	# enemies entered the 20 KB baseline. Keep that same measurement and
	# check the full uncapped population against the actual packet budget.
	var baseline=game.coop.snapshot()
	checks.net_world_size=game.enemies.size()==125 and var_to_bytes(baseline).size()<20000
	for i in range(125,200):
		game.spawn_enemy(10.0+float(i%40));var enemy=game.enemies[-1];enemy.speed=0.0;enemy.fire=3.0;enemy.poison=2.0
	var snapshot=game.coop.snapshot()
	checks.net_token_stays_on_host=not snapshot.players[2].has("token") and game.coop.members[2].token=="host-only"
	var world=var_to_bytes(snapshot).size();var pose=var_to_bytes(game.coop.pose()).size()
	# Split for sending: every packet fits the 1,392-byte ENet MTU (no fragments).
	var packets=game.coop.snapshot_packets();var largest=0
	var sizes={}
	for packet in packets:
		var bytes=var_to_bytes(packet).size();largest=maxi(largest,bytes)
		sizes[str(packet.type)]=maxi(int(sizes.get(str(packet.type),0)),bytes)
	var core=packets[0];var parts={}
	for key in core: parts[key]=var_to_bytes(core[key]).size()
	game.coop.members.erase(2)
	print("NET_SIZES "+JSON.stringify({"world":world,"pose":pose,"enemies":game.enemies.size(),"xp":game.pickups.size(),"packets":packets.size(),"largest_packet":largest,"largest_by_type":sizes,"core_parts":parts}))
	checks.net_packets_fit_mtu=largest<=1392
	checks.net_full_population=game.enemies.size()==200 and world<26000 and packets.filter(func(p):return p.type=="world_actors").reduce(func(n,p):return n+p.actors.size(),0)==200*CoopSession.ACTOR_STRIDE
	checks.net_pose_unreliable=pose<=1000
	# A message over the 60,000-byte limit travels in pieces and arrives whole
	# (it used to be dropped without a word, and the games drifted apart).
	var blob=PackedByteArray();blob.resize(150000)
	for i in range(blob.size()): blob[i]=(i*31+7)%251
	var big={"type":"test_big","blob":blob,"note":"whole"}
	var pieces=CoopSession.split_message(var_to_bytes(big),7);var rebuilt=null;var early=false;var part_max=0
	# Lose the middle of a large pose while a reliable transfer is in progress.
	# The next pose must arrive intact without cancelling the reliable transfer.
	var large=game.coop.pose()
	for i in range(90): large.build.skills.append("Long skill name for a crowded loadout %d" % i)
	var lost=CoopSession.split_message(var_to_bytes(large),8,true)
	large.hp=37
	var fresh=CoopSession.split_message(var_to_bytes(large),9,true)
	rebuilt=game.coop.take_part(99,pieces[0])
	part_max=var_to_bytes(pieces[0]).size()
	var gap_ok=lost.size()>=3
	var state_max=0;var recovered=null
	for i in range(lost.size()):
		if i!=1 and game.coop.take_part(99,lost[i])!=null: gap_ok=false
	for part in fresh:
		state_max=maxi(state_max,var_to_bytes(part).size())
		if recovered!=null: gap_ok=false
		recovered=game.coop.take_part(99,part)
	checks.net_state_recovered=gap_ok and recovered==large
	checks.net_state_mtu=state_max<=CoopSession.STATE_LIMIT
	print("NET_STATE raw=%d parts=%d largest=%d" % [var_to_bytes(large).size(),fresh.size(),state_max])
	for part in pieces.slice(1):
		part_max=maxi(part_max,var_to_bytes(part).size())
		if rebuilt!=null: early=true
		rebuilt=game.coop.take_part(99,part)
	checks.net_big_message_parts_fit=pieces.size()>=5 and part_max<=CoopSession.MESSAGE_LIMIT
	checks.net_big_message_whole=not early and rebuilt is Dictionary and rebuilt.get("note","")=="whole" and rebuilt.get("blob")==blob
	# A piece out of order, or a missing one, gives nothing rather than a broken message.
	var skipped=null
	for i in [0,2,3,4,5]:
		if i<pieces.size(): skipped=game.coop.take_part(99,pieces[i])
	checks.net_big_message_gap_refused=skipped==null
	checks.net_big_message_bad_piece_refused=game.coop.take_part(99,{"type":"part","serial":8,"index":0,"count":9999,"bytes":PackedByteArray([1])})==null and game.coop.take_part(99,{"type":"part","serial":"x","index":0,"count":2,"bytes":PackedByteArray([1])})==null
	game.coop.parts_in.erase(99)
	# Replica motion: an enemy walking at 4 m/s, reported ten times a second and
	# 50 ms late, drawn at 30 Hz. Chasing only the last report trails by over half
	# a metre; carrying the reported speed stays within 30 cm, does not run on past
	# a stop, and takes no speed from a teleport.
	var replica={};var chased=Vector3.ZERO;var drawn=Vector3.ZERO;var old_error=0.0;var new_error=0.0;var samples=0;var overshoot=0.0
	for tick in range(150):
		var now=tick/30.0
		var truth=func(t: float) -> Vector3: return Vector3(4.0*minf(maxf(t,0.0),3.0),0,0)
		if tick%3==0:
			var seen: Vector3=truth.call(now-.05)
			CoopSession.replica_snapshot(replica,seen);replica.plain=seen
		chased=chased.lerp(replica.plain,1-exp(-16.0/30.0))
		drawn=CoopSession.replica_step(replica,drawn,1.0/30.0,16)
		if now>.5 and now<3.0: old_error+=chased.distance_to(truth.call(now));new_error+=drawn.distance_to(truth.call(now));samples+=1
		overshoot=maxf(overshoot,drawn.x-12.0)
	checks.net_replica_keeps_up=new_error/samples<.3 and old_error/samples>.5
	checks.net_replica_stops=overshoot<.6 and drawn.distance_to(Vector3(12,0,0))<.05
	CoopSession.replica_snapshot(replica,Vector3(60,0,0))
	checks.net_replica_no_speed_from_teleport=replica.net_velocity==Vector3.ZERO and replica.target_position==Vector3(60,0,0)
	# A guest's pose and stats are kept only when each value has the right type.
	var session: CoopSession=game.coop
	var was=[session.active,session.hosting]
	session.active=true;session.hosting=true;session.members[88]={"mode":"playing","player_name":"Guest","hp":50.0,"weapons":[],"last_seen":0.0}
	var good=session.pose();good.hp=41;good.yaw=1
	session.receive(88,good)
	checks.net_pose_good_values_kept=float(session.members[88].hp)==41.0 and session.members[88].weapons is Array and session.members[88].yaw==1
	session.receive(88,{"type":"pose","position":good.position,"hp":"lots","yaw":[1],"weapons":["gun"],"under":"yes","gold":NAN,"model":7,"build":[],"name":5})
	var kept=session.members[88]
	checks.net_pose_wrong_types_dropped=float(kept.hp)==41.0 and kept.yaw==1 and kept.weapons==good.weapons and kept.under==good.under and kept.model==good.model and kept.build is Dictionary and kept.gold==good.gold
	session.receive(88,{"type":"stats","changes":{"damage":2.5,"luck":"high",7:1.0,"brandNewStat":3}})
	checks.net_stats_wrong_types_dropped=float(kept.stats.get("damage",0))==2.5 and not kept.stats.has("luck") and not kept.stats.has(7) and int(kept.stats.get("brandNewStat",0))==3
	session.receive(88,{"type":"stats","changes":"everything"})
	checks.net_stats_bad_message_ignored=float(session.members[88].stats.get("damage",0))==2.5
	if session.avatars.has(88): session.avatars[88].queue_free();session.avatars.erase(88)
	session.members.erase(88);session.active=was[0];session.hosting=was[1]
	game.owned=owned;MutationBook.reset(game);game.clear_entities()
	return checks
