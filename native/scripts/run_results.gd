extends RefCounted

const GOLD=Color("ffda8b")
const AQUA=Color("6fe8d3")
const SOFT=Color("b1cada")

static func build_text(g) -> String:
	var lines=PackedStringArray(["Wildforge  ·  Seed %d" % g.seed_value,str(g.hero.name)])
	if is_instance_valid(g.pet): lines.append("%s Lv.%d" % [Pet.NAMES[g.pet.kind],g.pet.stage+1])
	for weapon in g.equipped:
		lines.append("%s Lv.%d%s" % [weapon.name,weapon.rank," (evolved)" if weapon.get("evolved",false) else ""])
	var counts={}
	for item in g.owned:
		var label="%s %s" % [RunRules.RARITIES[int(item.get("tier",0))],item.get("name",item.get("id","Item"))]
		counts[label]=int(counts.get(label,0))+1
	for label in counts: lines.append(label+(" ×%d" % counts[label] if counts[label]>1 else ""))
	return "\n".join(lines)

static func show(hud,win: bool):
	var g=hud.game
	var run=g.career.data.lastRun
	if not g.run_recorded or run.get("id","")!=g.run_id: run={}
	win=run.get("win",win)
	var ranked=RunReport.ranked_damage(g,run.get("damageSources",g.damage_sources))
	var seconds=int(run.get("seconds",g.elapsed))
	var score=int(run.get("score",0))
	var subtitle="%02d:%02d survived     ·     Level %d     ·     Kills %d     ·     Coins %d     ·     Combo ×%d     ·     Deaths %d" % [seconds/60,seconds%60,g.level,run.get("kills",g.kills),g.gold,run.get("combo",hud.combo.best),g.death_count]
	var ranking=g.career.data.scores.find_custom(func(entry):return entry.get("id","")==g.run_id)
	if ranking>=0: subtitle+="     ·     Local rank #%d" % (ranking+1)
	var box=hud.open("VICTORY" if win else "RUN OVER",subtitle)
	var panel=box.get_parent()
	panel.size=Vector2(1800,982)
	panel.position=(g.get_viewport().get_visible_rect().size-panel.size)*.5
	var title=box.get_child(0)
	title.add_theme_font_size_override("font_size",52)
	title.add_theme_color_override("font_color",GOLD if win else Color("ffac88"))
	box.get_child(2).add_theme_font_size_override("font_size",21)
	var total=hud.label("SCORE    %d" % score,42,GOLD)
	total.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	title.add_child(total)
	total.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var layout=HBoxContainer.new()
	layout.add_theme_constant_override("separation",55)
	layout.size_flags_vertical=Control.SIZE_EXPAND_FILL
	box.add_child(layout)
	var left=column(layout,465)
	var center=column(layout,655)
	var right=column(layout,450)
	hero_column(hud,left)
	center.add_child(hud.label("RUN REPORT",24,GOLD))
	var rows=hud.report_scroll(center)
	hud.run_report_rows(rows,true,ranked,run)
	var pages=g.journal.pages
	if not pages.is_empty():
		var paging=center.get_child(center.get_child_count()-1)
		hud.islands_link(paging,pages,func():hud.pause_menu(true,win))
	highlights(hud,right,ranked)
	records(hud,right,run)
	var copy=hud.button("Copy build   ·   Seed %d" % g.seed_value,func():
		DisplayServer.clipboard_set(build_text(g))
		hud.tell("Build and seed copied")
	)
	copy.add_theme_font_size_override("font_size",19)
	right.add_child(copy)
	var actions=HBoxContainer.new()
	actions.add_theme_constant_override("separation",17)
	box.add_child(actions)
	var guest=g.coop.active and not g.coop.hosting
	var again=hud.button("HOST STARTS NEXT RUN" if guest else "RUN AGAIN",g.start_run,true)
	again.disabled=guest
	again.custom_minimum_size=Vector2(340,68)
	again.add_theme_font_size_override("font_size",24)
	actions.add_child(again)
	var equipment=hud.button("Stats & equipment",func():hud.build_menu(true))
	actions.add_child(equipment)
	actions.add_child(hud.button("Achievements",func():hud.career_menu(false)))
	actions.add_child(hud.button("Scores",func():hud.career_menu(true)))
	actions.add_child(hud.button("Settings",hud.settings_menu))
	actions.add_child(hud.button("Heroes",hud.start_menu))
	for action in actions.get_children():
		if action==again: continue
		action.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		action.add_theme_font_size_override("font_size",20)
	if guest: equipment.grab_focus()
	else: again.grab_focus()
	if not run.is_empty() and hud.last_result_id!=g.run_id:
		hud.last_result_id=g.run_id
		g.career.bump("run_reports_viewed")

static func column(layout,width):
	var stack=VBoxContainer.new()
	stack.custom_minimum_size.x=width
	stack.add_theme_constant_override("separation",12)
	layout.add_child(stack)
	return stack

static func hero_column(hud,stack):
	var g=hud.game
	var hero=g.hero
	var preview=HeroPortrait.new()
	preview.custom_minimum_size=Vector2(465,410)
	stack.add_child(preview)
	preview.setup(hero.model,hero.weapon if HeroRules.armed(hero) else "",0,0,hero.id)
	var name_label=hud.label(hero.name,30,GOLD)
	name_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	stack.add_child(name_label)
	if not is_instance_valid(g.pet): return
	var pet=g.pet
	preview.island.set_pet(pet.kind,pet.stage)
	var row=HBoxContainer.new()
	stack.add_child(row)
	var icon=PetIcon.new()
	icon.kind=pet.kind
	icon.stage=pet.stage
	icon.custom_minimum_size=Vector2(68,68)
	row.add_child(icon)
	var info=VBoxContainer.new()
	info.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	row.add_child(info)
	var evolved=pet.stage>Pet.stage_for(g.starting_treats)
	var caption=Pet.NAMES[pet.kind]+"    ·    Level %d / 3" % (pet.stage+1)
	info.add_child(hud.label(caption+("    ↑ EVOLVED" if evolved else ""),21,AQUA))
	var earned=maxi(0,pet.treats-g.starting_treats)
	var next=Pet.TREATS_AT[pet.stage+1] if pet.stage<2 else 0
	var status="%d / %d treats" % [pet.treats,next] if next else "Fully grown"
	if earned: status+="    ·    +%d this run" % earned
	info.add_child(hud.label(status,19,SOFT))
	var bar=hud.progress_line(info,float(pet.treats)/next if next else 1.,Color("ffa7c8"))
	reveal(bar,.08)
	wrapped_label(hud,stack,Pet.benefit(pet.kind,pet.stage),18,SOFT)

static func highlights(hud,stack,ranked):
	var g=hud.game
	var winner={}
	for item in ranked:
		if item.amount>0 and g.rules.data.weapons.any(func(w):return w.id==item.source):
			winner=item
			break
	stack.add_child(hud.label("TOP WEAPON",19,AQUA))
	if winner.is_empty(): stack.add_child(hud.label("No direct weapon hits",21,SOFT))
	else: feature(hud,stack,winner.source,winner.name,"%d damage" % winner.amount)
	var synergy=RunReport.top_synergy(g)
	if not synergy.is_empty():
		stack.add_child(hud.label("TOP SYNERGY",19,AQUA))
		feature(hud,stack,synergy.spell,synergy.name,"%d activation%s" % [synergy.count,"s" if synergy.count!=1 else ""])
		wrapped_label(hud,stack,SpellSynergy.SPELL_NAMES[synergy.spell]+"  +  "+MutationBook.STRAINS[synergy.strain].name,18,SOFT)
	else:
		stack.add_child(hud.label("SYNERGY TO TRY",19,AQUA))
		wrapped_label(hud,stack,"Pair Twister Totem with an Ember mutation to ignite trapped enemies.",19,SOFT)

static func wrapped_label(hud,stack,text,points,color):
	var line=hud.label(text,points,color)
	line.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	stack.add_child(line)

static func feature(hud,stack,key,title,detail):
	var row=HBoxContainer.new()
	row.add_theme_constant_override("separation",18)
	stack.add_child(row)
	var icon=PowerIcon.new()
	icon.key=key
	icon.weapon_icon=true
	icon.custom_minimum_size=Vector2(91,91)
	row.add_child(icon)
	var text=column(row,320)
	text.add_theme_constant_override("separation",3)
	text.alignment=BoxContainer.ALIGNMENT_CENTER
	wrapped_label(hud,text,title,25,GOLD)
	text.add_child(hud.label(detail,19,SOFT))

static func records(hud,stack,run):
	if run.is_empty(): return
	var gap=Control.new()
	gap.custom_minimum_size.y=13
	stack.add_child(gap)
	stack.add_child(hud.label("PERSONAL BESTS",20,AQUA))
	var previous=run.get("previousRecords",{})
	for field in ["score","kills","localDamage"]:
		var old=int(previous.get(field,0))
		var current=int(run.get(field,0))
		var row=HBoxContainer.new()
		stack.add_child(row)
		var caption=hud.label({"score":"Score","kills":"Kills","localDamage":"Damage"}[field],20,SOFT)
		caption.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		row.add_child(caption)
		if current>old: row.add_child(hud.label("NEW    ",18,GOLD))
		row.add_child(hud.label(str(maxi(old,current)),22,GOLD if current>old else Color.WHITE))

	var duration=int(run.get("eclipseSeconds",0))
	if duration>0:
		var best=int(previous.get("eclipseSeconds",0))
		var text="Endless Eclipse   %02d:%02d" % [duration/60,duration%60]
		text+="    NEW" if duration>best else "    Best %02d:%02d" % [best/60,best%60]
		stack.add_child(hud.label(text,20,GOLD if duration>best else SOFT))

static func reveal(fill,delay: float):
	var target=fill.anchor_right
	fill.anchor_right=0.
	var tween=fill.create_tween()
	tween.tween_property(fill,"anchor_right",target,.56).set_delay(delay).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
