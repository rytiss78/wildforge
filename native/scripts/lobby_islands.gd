extends Control

# Keep existing viewports alive when a name or ready flag changes.
var slots={}
var last_state=[]
var all_ready=false

func sync(hud):
	var game=hud.game
	var party=game.coop
	var players=[{"id":party.local_id,"hero":game.hero.name,"name":party.player_name(),"pet":party.lobby_pet(),"host":party.hosting,"ready":party.local_ready}]
	for member in party.lobby_roster:
		if int(member.id)!=party.local_id and players.size()<4: players.append(member)
	if last_state==players: return
	last_state=players.duplicate(true)
	all_ready=players.all(func(p):return p.ready)
	var active=[]
	for i in range(players.size()):
		var member=players[i]
		var id=int(member.id)
		active.append(id)
		var matches=game.rules.data.heroes.filter(func(h):return h.name==member.hero)
		var hero=matches[0] if not matches.is_empty() else {}
		var side=670 if players.size()==1 else 430 if players.size()==2 else 365
		var point=Vector2(455,420) if players.size()==1 else Vector2(230+450*(i%2),420 if players.size()==2 else 213+437*floori(i/2.))
		if not slots.has(id):
			var node=Control.new()
			add_child(node)
			var title=hud.label("",23)
			title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
			title.clip_text=true
			node.add_child(title)
			var status=hud.label("",17)
			status.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
			node.add_child(status)
			for caption in [title,status]:
				caption.add_theme_constant_override("outline_size",6)
				caption.add_theme_color_override("font_outline_color",Color("06162b",.94))
			slots[id]={"node":node,"title":title,"status":status,"actor":null,"hero":""}
			node.position=point+Vector2(0,84)
			node.modulate.a=0.
			node.create_tween().tween_property(node,"modulate:a",1.,.32)
		var slot=slots[id]
		if slot.get("target")!=point:
			slot.target=point
			slot.node.create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT).tween_property(slot.node,"position",point,.44)
		slot.title.position=Vector2(-218,-side*.5-32)
		slot.title.size=Vector2(436,30)
		slot.title.text=("★ " if member.host else "")+str(member.name)+("  ·  You" if i==0 else "")
		slot.status.position=Vector2(-218,-side*.5+1)
		slot.status.size=Vector2(436,25)
		slot.status.text=str(member.hero)+("    ✓ READY" if member.ready else "    ·    Choosing" if party.active else "")
		slot.status.add_theme_color_override("font_color",ThemeTokens.MENU_TEAL if member.ready else Color("ffdb94"))
		if hero.is_empty(): continue
		if slot.hero!=hero.id:
			if slot.actor!=null: slot.actor.queue_free()
			slot.hero=hero.id
			slot.actor=HeroPortrait.new()
			slot.node.add_child(slot.actor)
			slot.actor.setup(hero.model,hero.weapon if HeroRules.armed(hero) else "",0,0,hero.id)
		var actor=slot.actor
		if i==0: hud.portrait=actor
		actor.size=Vector2.ONE*side
		actor.position=Vector2.ONE*(-side*.5)+Vector2(0,18)
		var pet=str(member.get("pet","")).split(":")
		if pet.size()==2 and Pet.NAMES.has(pet[0]): actor.island.set_pet(pet[0],clampi(int(pet[1]),0,2))
		actor.island.ready_light.light_energy=1.35 if all_ready else 0.
	for id in slots.keys():
		if not active.has(id):
			slots[id].node.queue_free()
			slots.erase(id)
