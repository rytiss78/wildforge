extends Control
class_name CardBar

# The four card slots (big update MB) beside the weapon bar: each held card's
# stat medallion with its level; empty slots are dim outlines. Name and level
# in the tooltip, nothing else written.

const TILE=Vector2(54,62)
const GAP=24.0
var game
var signature=""

func _init():
	mouse_filter=Control.MOUSE_FILTER_PASS
	custom_minimum_size=Vector2(TILE.x*Loadout.CARD_SLOTS+GAP*(Loadout.CARD_SLOTS-1),TILE.y)

func refresh():
	if game==null: return
	if not game.wildcasts.links.is_empty(): queue_redraw()
	var now=str(game.cards)+":"+str(game.wildcasts.stage())
	if now==signature: return
	signature=now
	var parts=[]
	for stat in game.cards: parts.append("%s Lv %d" % [Loadout.CARDS[stat].name,int(game.cards[stat])])
	tooltip_text="Cards %d/%d" % [game.cards.size(),Loadout.CARD_SLOTS]+("\n"+"\n".join(parts) if not parts.is_empty() else "")
	queue_redraw()

func _draw():
	if game==null: return
	var font=ThemeDB.fallback_font;var stats=game.cards.keys()
	draw_wildcasts(font)
	for i in range(Loadout.CARD_SLOTS):
		var rect=Rect2(Vector2(i*(TILE.x+GAP),0),TILE)
		var look=StyleBoxFlat.new();look.set_corner_radius_all(8);look.set_border_width_all(2)
		if i<stats.size():
			look.bg_color=Color(.1,.12,.16,.85);look.border_color=ThemeTokens.STAR_GOLD
			draw_style_box(look,rect)
			ItemArt.draw_card(self,str(stats[i]),rect.position+Vector2(TILE.x*.5,26),20)
			draw_string_outline(font,Vector2(rect.position.x,rect.end.y-5),str(int(game.cards[stats[i]])),HORIZONTAL_ALIGNMENT_CENTER,TILE.x,15,4,Color(0,0,0,.85))
			draw_string(font,Vector2(rect.position.x,rect.end.y-5),str(int(game.cards[stats[i]])),HORIZONTAL_ALIGNMENT_CENTER,TILE.x,15,Color("fff0c9"))
		else:
			look.bg_color=Color(.1,.12,.16,.35);look.border_color=Color(ThemeTokens.STAR_GOLD,.3)
			draw_style_box(look,rect)
			draw_string(font,Vector2(rect.position.x,rect.position.y+TILE.y*.5+7),"+",HORIZONTAL_ALIGNMENT_CENTER,TILE.x,20,Color(1,1,1,.25))

# Compact meters just left of the card slots, above Clutch's separate vitals.
func meter_origin() -> Vector2:
	return Vector2(-344,-126 if ClutchPlay.first_person(game) else 0)

func wildcast_slot(source: String) -> Rect2:
	for i in range(game.wildcasts.links.size()):
		if source=="wildcast:"+game.wildcasts.links[i].spell:
			return Rect2(global_position+meter_origin()+Vector2(i*160,0),Vector2(160,1))
	return Rect2()

func draw_wildcasts(font: Font):
	var book=game.wildcasts
	for i in range(book.links.size()):
		var link=book.links[i]
		var at=meter_origin()+Vector2(7,19+i*35)
		var ink=SkillBook.COLORS[link.spell]
		var left=maxf(0.,link.ready-game.elapsed)
		var goal=book.TRIGGERS[link.trigger][1]
		var fraction=1.-left/book.cooldown(link) if left>0. else (link.charge/goal if goal>1 else 1.)
		var caption=book.title(link)
		if game.elapsed-link.get("fired",-10.)<.6: ink=Color.WHITE
		draw_rect(Rect2(at+Vector2(-7,-17),Vector2(320,31)),Color(.035,.06,.10,.82))
		draw_rect(Rect2(at+Vector2(-7,9),Vector2(320*clampf(fraction,0.,1.),3)),ink)
		draw_string(font,at,caption,HORIZONTAL_ALIGNMENT_LEFT,252,15,ink)
		var status="%.1fs" % left if left>0. else ("%d/%d" % [int(link.charge),goal] if goal>1 else "Ready")
		draw_string(font,at+Vector2(255,0),status,HORIZONTAL_ALIGNMENT_RIGHT,50,15,Color.WHITE)
