extends Control
var game
func _draw():
	if game==null or game.mode not in ["playing","level_reveal"]: return
	var font=ThemeDB.fallback_font
	if game.realm<RealmWorld.ARENA:
		var age=game.realm_time-RealmWorld.MAP_SECONDS
		if age>=-5. and age<2.6:
			var title="ECLIPSE" if age>=0. else str(ceili(-age))
			var alpha=1.-smoothstep(1.7,2.6,age)
			var kick=1.-smoothstep(0.,.4,age if age>=0 else fposmod(age,1.))
			var px=42+roundi(14.*kick*EffectDetail.flashes)
			var at=Vector2(660,258)
			draw_string_outline(font,at,title,HORIZONTAL_ALIGNMENT_CENTER,600,px,10,Color(0,0,0,alpha))
			draw_string(font,at,title,HORIZONTAL_ALIGNMENT_CENTER,600,px,Color(Color("ffba50") if age>=0 else Color("fff2cc"),alpha))
	if game.elapsed<float(game.events.get("announcement_until",-1)):
		draw_style_box(game.hud.style(Color("17293d"),Color("d6b474"),12),Rect2(32,380,680,70))
		draw_string(font,Vector2(48,408),str(game.events.get("announcement","")),HORIZONTAL_ALIGNMENT_LEFT,-1,23,Color("ffdf9a"))
		draw_string(font,Vector2(48,435),str(game.events.get("announcement_detail","")),HORIZONTAL_ALIGNMENT_LEFT,-1,15,Color("fff8de"))
	if game.events.get("deal_clock",false) or game.events.get("deal_disaster",false):
		var penalties=[]
		if game.events.get("deal_clock",false): penalties.append("+20% enemy speed")
		if game.events.get("deal_disaster",false): penalties.append("+35% spawns")
		draw_style_box(game.hud.style(Color("362742"),Color("bb9459"),5),Rect2(32,238,340,30))
		draw_string(font,Vector2(42,259),"  ·  ".join(penalties),HORIZONTAL_ALIGNMENT_LEFT,-1,15,Color("ffdf9a"))
	if game.events.has("rush") or game.events.has("rush_next"):
		var active=game.events.has("rush")
		var title=game.events.get("rush",game.events.get("rush_next",""))
		var end=game.events.get("swarm_until",0) if active else game.events.rush_start
		var text=("%s   %ds" if active else "%s in %ds") % [title,maxi(0,ceili(end-game.realm_time))]
		if active and game.events.get("targets",0)>0: text+="   ×%d" % game.events.targets
		draw_style_box(game.hud.style(Color("362742"),Color("e38d6c"),5),Rect2(32,332,340,30))
		draw_string(font,Vector2(42,354),text,HORIZONTAL_ALIGNMENT_LEFT,-1,17,Color("ffdf9a"))
	if game.events.get("eclipse",false):
		draw_style_box(game.hud.style(Color("592e47"),Color("e38d6c"),5),Rect2(32,332,310,30))
		var stage=maxi(1,int(game.events.get("eclipse_stage",1)))
		var caption="ECLIPSE %d" % stage
		if game.events.has("swarm_until") and not game.events.get("final_ceremony",false):
			var remaining=float(game.events.swarm_until)-game.realm_time
			var regroup=remaining<=0 or int(game.events.get("wave_budget",1))<=0
			var label="REGROUP" if regroup else game.Journey.ECLIPSE_TITLE
			if regroup: remaining+=6 if game.realm==RealmWorld.ARENA else 14
			caption+="  /  %s  %ds" % [label,maxi(0,ceili(remaining))]
		draw_string(font,Vector2(42,354),caption,HORIZONTAL_ALIGNMENT_LEFT,-1,16,Color("ffdf9a"))
	if game.Hunt.state(game)=="active":
		draw_style_box(game.hud.style(Color("362742"),Color("c094d9"),5),Rect2(32,278,310,44))
		draw_string(font,Vector2(42,298),"HUNT  %d / 3    ·    %ds" % [game.events.get("hunt_kills",[]).size(),maxi(0,ceili(float(game.events.get("hunt_deadline",0))-game.realm_time))],HORIZONTAL_ALIGNMENT_LEFT,-1,17,Color("efcaff"))
		draw_string(font,Vector2(42,314),"Defeat the violet-marked foes",HORIZONTAL_ALIGNMENT_LEFT,-1,12,Color("fff8de"))
	if game.Hunt.state(game)=="active":
		for enemy in game.enemies:
			if not enemy.dead and enemy.net_id in game.events.get("hunt_ids",[]): pointer(enemy.node.position,"HUNT",Color("e5a1ff"))
	# PlayerLocator owns the single camera-projected boss marker.
	if game.realm==RealmWorld.ARENA or game.secrets.visiting: return
	var hare=game.golden_hare
	if is_instance_valid(hare.node) and hare.node.visible and hare.label.visible:
		pointer(hare.node.position,"HARE",Color("ffdf73"))
	pointer(game.gate_position,"PORTAL",Color("ffd767"))

func pointer(target: Vector3,title: String,color: Color):
	var offset=target-game.player.position;var distance=offset.length()
	if distance<8: return
	var relative=offset.rotated(Vector3.UP,-game.yaw)
	var direction=Vector2(relative.x,relative.z).normalized()
	var viewport_size=game.get_viewport().get_visible_rect().size
	var marker=viewport_size*.5+direction*viewport_size*(Vector2(.20,.16) if title=="PORTAL" else Vector2(.32,.29))
	var angle=atan2(direction.x,-direction.y)
	var points=PackedVector2Array()
	for p in [Vector2(0,-12),Vector2(-8,7),Vector2(8,7)]: points.append(marker+p.rotated(angle))
	draw_colored_polygon(points,color);draw_polyline(PackedVector2Array([points[0],points[1],points[2],points[0]]),Color("17293d"),2,true)
	var text="%s %dm" % [title,distance];var font=ThemeDB.fallback_font
	draw_string_outline(font,marker+Vector2(-44,29),text,HORIZONTAL_ALIGNMENT_LEFT,-1,14,3,Color("17293d"))
	draw_string(font,marker+Vector2(-44,29),text,HORIZONTAL_ALIGNMENT_LEFT,-1,14,color)
