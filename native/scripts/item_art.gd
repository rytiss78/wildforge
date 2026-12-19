extends RefCounted
class_name ItemArt

# Cards look like cards, items look like things (user, November 3: "card icons
# should be cards, so it is clear what is a card and what is an item you can
# take any number of; items should be items, not just a coloured icon").
#   draw_card  a small upright playing card: parchment face, a frame in the
#              stat's colour, the stat symbol in the middle, corner pips
#   draw_item  a cartoon object: a potion, ring, boots, shield, pouch, gem...
#              picked by what the item does, painted in its stat's colour, the
#              stat symbol engraved on it and the condition badge in a corner.
# Weapon upgrades keep their weapon picture medallion (StatGlyphs).

const INK=Color("10161a")
const PAPER=Color("f3e6c8")
# category -> object
const BY_CATEGORY={"offense":"gauntlet","fire":"jar","toxic":"potion","frost":"gem","storm":"battery","shadow":"mask",
	"defense":"shield","recovery":"potion","mobility":"boots","fortune":"pouch","arcane":"scroll","engineering":"gear","garden":"seed"}
# stat -> object, where the category's object would not fit
const BY_STAT={"crit":"gem","critPower":"gauntlet","luck":"ring","xpGain":"scroll","pickup":"horseshoe","maxHp":"amulet","regen":"potion",
	"lifesteal":"amulet","dodge":"feather","speed":"boots","jumpHeight":"feather","airJumps":"feather","armor":"shield","shield":"orb",
	"thorns":"ring","goldGain":"pouch","chestBonus":"key","keyPower":"key","revive":"amulet","multishot":"gauntlet","size":"orb",
	"range":"scroll","rate":"battery","damage":"gauntlet","burn":"jar","poison":"potion","freeze":"gem","chain":"battery","storm":"battery",
	"relicClose":"knuckles","relicPickle":"pickle","relicStew":"stew","relicTwin":"shards","relicReceipt":"receipt","relicTrophy":"jar",
	"relicBelt":"belt","relicShell":"shell","relicHeels":"skate","relicRockets":"rocket","relicOvercrit":"prism","relicBonk":"mallet",
	"relicPillow":"pillow","relicWisps":"lantern","relicHourglass":"hourglass","relicCrown":"ring","relicBell":"amulet","relicGoldMagnet":"horseshoe","curse":"mask","chaos":"gem"}

static func object_of(stat: String) -> String:
	if BY_STAT.has(stat): return BY_STAT[stat]
	var entry=StatGlyphs.STATS.get(stat,["arcane","star"])
	return BY_CATEGORY.get(entry[0],"orb")

static func tone_of(stat: String) -> Color:
	var entry=StatGlyphs.STATS.get(stat,["arcane","star"])
	return StatGlyphs.CATEGORY.get(entry[0],Color("c38cf0"))

# --- cards -----------------------------------------------------------------
static func draw_card(ci: CanvasItem,stat: String,c: Vector2,r: float,tier_color: Color=Color.TRANSPARENT):
	# One large illustration per card. The same geometry scales down to the HUD.
	var tone=tone_of(stat)
	var frame=tone if tier_color==Color.TRANSPARENT else tier_color
	var half=Vector2(.81,.985)*r
	var rect=Rect2(c-half,half*2)
	var plate=StyleBoxFlat.new()
	plate.set_corner_radius_all(roundi(r*.17))
	plate.bg_color=INK
	ci.draw_style_box(plate,rect.grow(maxf(1.,.04*r)))
	plate=plate.duplicate()
	plate.bg_color=Color("102339").lerp(tone,.14)
	plate.border_color=frame.lightened(.16)
	plate.set_border_width_all(maxi(1,roundi(.05*r)))
	ci.draw_style_box(plate,rect)
	facet(ci,c,r,Color(tone,.17),[-.76,-.8,-.64,-.93,.62,-.93,.75,-.79,.75,-.45,-.75,.4])
	for sign_y in [-1,1]:
		var tip=c+Vector2(0,sign_y*r*.83)
		StatGlyphs.star(ci,tip,r*.085,4,.5,PAPER)
		for side in [-1,1]:
			ci.draw_line(tip+Vector2(side*r*.15,0),tip+Vector2(side*r*.56,0),Color(frame,.7),maxf(1,r*.029),true)
	card_picture(ci,stat,c,r*.695,tone)

static func card_picture(ci: CanvasItem,stat: String,c: Vector2,r: float,tone: Color):
	var gold=Color("ffbf46")
	var light=Color("fff1ba")
	var ice=Color("89ebff")
	var dark=Color("102137")
	var red=Color("ff516a")
	var mint=Color("60eda4")
	var violet=Color("cba2ff")
	var w=maxf(1.,r*.075)
	match stat:
		"damage","rate","speed":
			draw_action(ci,c,r,stat,tone.lightened(.15))
		"maxHp","regen","lifesteal":
			StatGlyphs.heart(ci,c,r*.95,Color("9d193a"))
			StatGlyphs.heart(ci,c-Vector2(0,.085)*r,r*.86,red)
			ci.draw_arc(c+Vector2(-.37,-.31)*r,r*.26,PI,PI*1.52,10,Color("ffbfac"),r*.095,true)
			if stat=="lifesteal":
				for side in [-1,1]:
					facet(ci,c,r,light,[side*.67,-.31,side*.26,-.32,side*.38,.44])
				ci.draw_circle(c+Vector2(.44,.62)*r,r*.145,red)
			else:
				StatGlyphs.plus(ci,c,r*.33,light)
				if stat=="regen":
					ci.draw_arc(c,r*.93,-.7,PI,25,mint,r*.105,true)
					StatGlyphs.arrow(ci,c+Vector2(.88,-.43)*r,r*.37,Vector2(.4,.9),mint)
		"armor","shield":
			if stat=="shield":
				ci.draw_circle(c,r*.94,Color("387dce"))
				ci.draw_circle(c,r*.8,Color("1a486c"))
				ci.draw_arc(c,r*.9,PI*.96,PI*1.68,22,ice,w*1.55,true)
				StatGlyphs.star(ci,c+Vector2(.52,-.65)*r,r*.32,4,.3,light)
			var size=r*(.61 if stat=="shield" else .97)
			facet(ci,c,size,light,[-.83,-.59,0,-.94,.83,-.59,.66,.31,0,.98,-.66,.31])
			facet(ci,c,size,Color("437bb5"),[-.69,-.51,0,-.8,.69,-.51,.53,.26,0,.78,-.53,.26])
			facet(ci,c,size,ice,[-.69,-.51,0,-.8,0,.78,-.53,.26])
			StatGlyphs.star(ci,c,size*.36,4,.46,gold)
		"crit","range":
			for rad in [.87,.53,.2]: ci.draw_circle(c,r*rad,red if rad!=.53 else light)
			if stat=="crit":
				ci.draw_circle(c,r*.63,dark)
				facet(ci,c,r,light,[-1.,0,-.56,-.39,0,-.49,.56,-.39,1.,0,.56,.39,0,.49,-.56,.39])
				ci.draw_circle(c,r*.42,ice)
				ci.draw_circle(c,r*.255,dark)
				ci.draw_circle(c+Vector2(.12,-.15)*r,r*.105,Color.WHITE)
			else:
				for i in range(4):
					var d=Vector2.from_angle(i*PI*.5)
					ci.draw_line(c+d*r*.42,c+d*r,ice,w*1.5,true)
		"critPower","bossDamage","knockback":
			StatGlyphs.star(ci,c,r,9,.59,Color("f45a37"))
			var symbol={"critPower":"fist","bossDamage":"crown","knockback":"push"}[stat]
			StatGlyphs.glyph(ci,symbol,c+Vector2(0,.08)*r,r*.78,dark)
			StatGlyphs.glyph(ci,symbol,c,r*.74,gold if stat=="bossDamage" else light)
			if stat=="bossDamage": ci.draw_circle(c+Vector2(0,.27)*r,r*.12,red)
		"projectileSpeed","multishot","ricochet":
			if stat=="ricochet":
				ci.draw_line(c+Vector2(-.84,-.61)*r,c+Vector2(-.15,.62)*r,gold,w*2,true)
				ci.draw_line(c+Vector2(-.15,.62)*r,c+Vector2(.57,-.41)*r,light,w*2,true)
				ci.draw_line(c+Vector2(-.8,.8)*r,c+Vector2(.8,.8)*r,ice,w*2,true)
				ci.draw_circle(c+Vector2(.62,-.54)*r,.29*r,gold)
				StatGlyphs.star(ci,c+Vector2(-.15,.6)*r,.29*r,5,.36,Color.WHITE)
			else:
				for i in ([-1,0,1] if stat=="multishot" else [0]):
					var d=Vector2.from_angle(-.55+i*.72)
					var at=c+d*r*.42
					for j in [-1,0,1]:
						var off=d.orthogonal()*j*r*.11
						ci.draw_line(at+off-d*r*(1.22 if j==0 else .92),at+off,gold if j==0 else red,w*.83,true)
					ci.draw_line(at-d*r*.28,at+d*r*.24,gold,w*4,true)
					ci.draw_circle(at+d*r*.25,r*.16,light)
					ci.draw_line(at-d*r*.1,at+d*r*.21,light,w,true)
		"coinRadius","goldGain","interest":
			if stat=="coinRadius":
				for i in range(3): ci.draw_arc(c,r*.87,2.1*i,2.1*i+1.66,16,ice,w,true)
				StatGlyphs.coin(ci,c,r*.57)
			else:
				for i in range(3):
					var at=c+Vector2(-.43+i*.42,.23-i*.23)*r
					ci.draw_circle(at,r*.535,Color("b26723"))
					StatGlyphs.coin(ci,at-Vector2(0,.06)*r,r*.49)
				if stat=="interest": StatGlyphs.arrow(ci,c+Vector2(.47,.37)*r,r*.56,Vector2(.7,-.7),mint)
				else: StatGlyphs.plus(ci,c+Vector2(.47,.43)*r,r*.35,mint)
		"jumpHeight","dashCooldown","dodge":
			var direction=Vector2.UP if stat=="jumpHeight" else Vector2.RIGHT
			if stat=="dashCooldown":
				ci.draw_circle(c,r*.88,ice)
				ci.draw_circle(c,r*.73,dark)
				StatGlyphs.glyph(ci,"bolt",c,r*.7,gold)
			elif stat=="dodge":
				for i in [-1,0,1]:
					var at=c+Vector2(i*.6,0)*r
					var color=Color(ice,.35+.32*(i+1))
					ci.draw_circle(at-Vector2(0,.43)*r,r*.22,color)
					facet(ci,at,r,color,[-.23,.02,0,-.18,.24,.02,.28,.69,-.31,.69])
			else:
				for i in range(2): StatGlyphs.arrow(ci,c+Vector2(0,.18-.56*i)*r,r*.62,direction,mint)
				ci.draw_arc(c+Vector2(0,.42)*r,.67*r,.28,PI-.28,16,gold,w,true)
		"pickup":
			StatGlyphs.glyph(ci,"magnet",c+Vector2(0,.15)*r,r*.85,red)
			for i in [-1,1]: StatGlyphs.coin(ci,c+Vector2(.54*i,-.69)*r,r*.24)
		"xpGain":
			# An open book and a star.
			for side in [-1,1]:
				facet(ci,c,r,violet,[0,-.34,side*.94,-.55,side*.94,.64,0,.91])
				facet(ci,c,r,light,[0,-.41,side*.82,-.6,side*.82,.48,0,.73])
				for i in range(3):
					var y=-.12+i*.24
					ci.draw_line(c+Vector2(side*.16,y)*r,c+Vector2(side*.69,y-.14)*r,Color("be8555"),w,true)
			StatGlyphs.star(ci,c-Vector2(0,.52)*r,.47*r,5,.52,gold)
		"chaos":
			facet(ci,c,r,light,[-.84,-.38,0,-.94,.84,-.38,0,.08])
			facet(ci,c,r,violet,[-.84,-.38,0,.08,0,.93,-.84,.49])
			facet(ci,c,r,ice,[0,.08,.84,-.38,.84,.49,0,.93])
			for pos in [Vector2(0,-.41),Vector2(-.26,.39),Vector2(-.6,.01),Vector2(.22,.53),Vector2(.44,.25),Vector2(.65,-.04)]:
				ci.draw_circle(c+pos*r,r*.105,dark)
		"size":
			facet(ci,c,r,violet,[-.8,-.27,-.48,-.73,.46,-.73,.8,-.27,0,.85])
			facet(ci,c,r,Color("784ac2"),[-.8,-.27,.8,-.27,0,.85])
			facet(ci,c,r,ice,[-.36,-.27,0,-.72,.35,-.27,0,.85])
			for side in [-1,1]: StatGlyphs.arrow(ci,c+Vector2(.7*side,.49)*r,r*.4,Vector2(.7*side,.7),gold)
		"luck":
			ci.draw_line(c,c+Vector2(.47,.86)*r,Color("35904a"),w*1.6,true)
			for i in range(4):
				var d=Vector2.from_angle(PI*.25+i*PI*.5)
				var at=c+d*r*.56
				ci.draw_circle(at,r*.38,Color("1aa967"))
				ci.draw_arc(at,r*.30,PI,PI*1.6,12,mint,w,true)
				ci.draw_line(c,at,mint,w*.75,true)
			ci.draw_circle(c,r*.135,gold)
		"thorns":
			for i in range(7):
				var d=Vector2.from_angle(i*TAU/7.)
				ci.draw_colored_polygon(PackedVector2Array([c+d*r,c+d.rotated(.36)*r*.47,c+d.rotated(-.36)*r*.47]),mint)
			ci.draw_circle(c,r*.52,Color("24764e"))
			StatGlyphs.glyph(ci,"shield",c,r*.38,light)
		"turretDamage":
			StatGlyphs.glyph(ci,"turret",c+Vector2(-.15,.04)*r,r*.9,ice)
			ci.draw_rect(Rect2(c+Vector2(-.72,.47)*r,Vector2(1.13,.14)*r),gold)
			ci.draw_circle(c+Vector2(-.15,.08)*r,.21*r,Color("245575"))
			StatGlyphs.star(ci,c+Vector2(.67,-.55)*r,r*.36,6,.45,gold)
		"curse","keyPower":
			var symbol={"curse":"skull","keyPower":"key"}[stat]
			var color={"curse":violet,"keyPower":gold}[stat]
			StatGlyphs.glyph(ci,symbol,c+Vector2(0,.1)*r,r*.89,color.darkened(.56))
			StatGlyphs.glyph(ci,symbol,c,r*.89,color)
			StatGlyphs.star(ci,c+Vector2(.52,-.54)*r,r*.28,4,.32,light)
		"duration":
			facet(ci,c,r,ice,[-.64,-.76,.64,-.76,.16,0,.64,.76,-.64,.76,-.16,0])
			facet(ci,c,r,gold,[-.38,-.49,.38,-.49,0,.1])
			facet(ci,c,r,gold,[-.52,.68,0,.2,.52,.68])
			for i in [-1,1]: ci.draw_line(c+Vector2(-.73,i*.8)*r,c+Vector2(.73,i*.8)*r,light,w*2,true)
		_:
			StatGlyphs.glyph(ci,StatGlyphs.STATS.get(stat,["arcane","star"])[1],c,r*.87,PAPER)

# --- items -----------------------------------------------------------------
static func draw_item(ci: CanvasItem,key: String,c: Vector2,r: float) -> bool:
	if key in ["relicMoss","relicDew"]:
		var glass=Color("79dc97") if key=="relicMoss" else Color("79dcff")
		for i in range(8):
			var a=Vector2.from_angle(i*PI/4)
			var b=a.orthogonal()
			ci.draw_colored_polygon(PackedVector2Array([c+a*r*.33,c+(a*.64+b*.24)*r,c+a*r*.99,c+(a*.64-b*.24)*r]),Color("d89b46") if i%2 else Color("83552e"))
		ci.draw_circle(c,r*.68,INK);ci.draw_circle(c,r*.58,glass.darkened(.47))
		ci.draw_circle(c+Vector2.DOWN*r*.12,r*.43,glass)
		StatGlyphs.glyph(ci,"heart" if key=="relicMoss" else "shield",c,r*.32,INK)
		ci.draw_circle(c+Vector2(-.26,-.32)*r,r*.115,Color.WHITE)
		return true
	var info=StatGlyphs.resolve(key)
	if info.is_empty(): return false
	if not str(info.weapon).is_empty(): return StatGlyphs.draw_medallion(ci,key,c,r)
	var stat=str(info.stat);var tone=tone_of(stat);var dark=tone.darkened(.45);var light=tone.lightened(.35)
	var w=maxf(1.5,r*.08)
	if stat in ["jumpHeight","airJumps","speed","rate","damage"]:
		draw_action(ci,c,r,stat,tone)
		if not str(info.condition).is_empty(): draw_condition(ci,c,r,info.condition)
		return true
	match object_of(stat):
		"potion":
			ci.draw_circle(c+Vector2(0,r*.2),r*.62,INK);ci.draw_circle(c+Vector2(0,r*.2),r*.54,tone)
			ci.draw_rect(Rect2(c+Vector2(-r*.2,-r*.75),Vector2(r*.4,r*.5)),INK);ci.draw_rect(Rect2(c+Vector2(-r*.13,-r*.7),Vector2(r*.26,r*.45)),Color("d8eef2"))
			ci.draw_rect(Rect2(c+Vector2(-r*.24,-r*.92),Vector2(r*.48,r*.2)),Color("8a5a32"))
			ci.draw_circle(c+Vector2(-r*.2,r*.02),r*.13,Color(1,1,1,.55))
		"ring":
			ci.draw_arc(c+Vector2(0,r*.15),r*.55,0,TAU,28,INK,r*.32);ci.draw_arc(c+Vector2(0,r*.15),r*.55,0,TAU,28,Color("e8c25a"),r*.2)
			ci.draw_colored_polygon(diamond(c+Vector2(0,-r*.45),r*.34),INK);ci.draw_colored_polygon(diamond(c+Vector2(0,-r*.45),r*.26),tone)
		"amulet":
			ci.draw_arc(c+Vector2(0,-r*.1),r*.7,PI*1.05,TAU-PI*.05,20,INK,w*2.6);ci.draw_arc(c+Vector2(0,-r*.1),r*.7,PI*1.05,TAU-PI*.05,20,Color("e8c25a"),w*1.4)
			ci.draw_circle(c+Vector2(0,r*.25),r*.52,INK);ci.draw_circle(c+Vector2(0,r*.25),r*.44,Color("e8c25a"));ci.draw_circle(c+Vector2(0,r*.25),r*.34,tone)
			ci.draw_circle(c+Vector2(-r*.12,r*.12),r*.1,Color(1,1,1,.6))
		"boots":
			var boot=PackedVector2Array([c+Vector2(-r*.45,-r*.8),c+Vector2(r*.1,-r*.8),c+Vector2(r*.15,r*.15),c+Vector2(r*.8,r*.3),c+Vector2(r*.8,r*.7),c+Vector2(-r*.5,r*.7)])
			ci.draw_colored_polygon(grow(boot,c,1.12),INK);ci.draw_colored_polygon(boot,tone)
			ci.draw_rect(Rect2(c+Vector2(-r*.5,r*.5),Vector2(r*1.3,r*.2)),dark)
		"shield":
			var crest=PackedVector2Array([c+Vector2(-r*.7,-r*.75),c+Vector2(r*.7,-r*.75),c+Vector2(r*.65,r*.05),c+Vector2(0,r*.85),c+Vector2(-r*.65,r*.05)])
			ci.draw_colored_polygon(grow(crest,c,1.12),INK);ci.draw_colored_polygon(crest,tone);ci.draw_colored_polygon(grow(crest,c,.72),dark)
		"pouch":
			ci.draw_circle(c+Vector2(0,r*.25),r*.62,INK);ci.draw_circle(c+Vector2(0,r*.25),r*.54,Color("b9884c"))
			ci.draw_colored_polygon(PackedVector2Array([c+Vector2(-r*.3,-r*.35),c+Vector2(r*.3,-r*.35),c+Vector2(r*.45,-r*.8),c+Vector2(-r*.45,-r*.8)]),Color("9a6c38"))
			ci.draw_line(c+Vector2(-r*.35,-r*.35),c+Vector2(r*.35,-r*.35),tone,w*1.6)
		"gem","prism":
			var cut=PackedVector2Array([c+Vector2(0,-r*.85),c+Vector2(r*.7,-r*.2),c+Vector2(r*.42,r*.75),c+Vector2(-r*.42,r*.75),c+Vector2(-r*.7,-r*.2)])
			if object_of(stat)=="prism": cut=PackedVector2Array([c+Vector2(0,-r*.85),c+Vector2(r*.8,r*.7),c+Vector2(-r*.8,r*.7)])
			ci.draw_colored_polygon(grow(cut,c,1.14),INK);ci.draw_colored_polygon(cut,tone)
			ci.draw_colored_polygon(PackedVector2Array([cut[0],cut[1],c]),light)
		"scroll":
			ci.draw_rect(Rect2(c+Vector2(-r*.6,-r*.55),Vector2(r*1.2,r*1.1)),INK);ci.draw_rect(Rect2(c+Vector2(-r*.52,-r*.5),Vector2(r*1.04,r*1.0)),PAPER)
			for y in [-.6,.6]: ci.draw_rect(Rect2(c+Vector2(-r*.72,r*y-r*.12),Vector2(r*1.44,r*.24)),Color("a2743e"))
		"gauntlet","knuckles":
			# A clenched armoured fist: knuckles on top, thumb across, a cuff below.
			var hand=StyleBoxFlat.new();hand.bg_color=tone;hand.set_corner_radius_all(int(r*.28));hand.border_color=INK;hand.set_border_width_all(maxi(2,int(w)))
			ci.draw_style_box(hand,Rect2(c+Vector2(-r*.62,-r*.55),Vector2(r*1.24,r*.95)))
			for k in range(4):
				var knuckle=c+Vector2(-r*.42+k*r*.28,-r*.5)
				ci.draw_circle(knuckle,r*.17,INK);ci.draw_circle(knuckle,r*.12,Color("e8c25a") if object_of(stat)=="knuckles" else light)
			for k in range(3): ci.draw_line(c+Vector2(-r*.28+k*r*.28,-r*.38),c+Vector2(-r*.28+k*r*.28,-r*.05),dark,w)
			var thumb=StyleBoxFlat.new();thumb.bg_color=light;thumb.set_corner_radius_all(int(r*.14));thumb.border_color=INK;thumb.set_border_width_all(maxi(1,int(w*.8)))
			ci.draw_style_box(thumb,Rect2(c+Vector2(-r*.55,-r*.08),Vector2(r*.85,r*.3)))
			var cuff=StyleBoxFlat.new();cuff.bg_color=dark;cuff.set_corner_radius_all(int(r*.08));cuff.border_color=INK;cuff.set_border_width_all(maxi(1,int(w*.8)))
			ci.draw_style_box(cuff,Rect2(c+Vector2(-r*.5,r*.4),Vector2(r*1.0,r*.42)))
		"battery":
			ci.draw_rect(Rect2(c+Vector2(-r*.42,-r*.7),Vector2(r*.84,r*1.5)),INK);ci.draw_rect(Rect2(c+Vector2(-r*.34,-r*.62),Vector2(r*.68,r*1.34)),tone)
			ci.draw_rect(Rect2(c+Vector2(-r*.16,-r*.88),Vector2(r*.32,r*.2)),INK)
		"mask":
			ci.draw_circle(c,r*.72,INK);ci.draw_circle(c,r*.64,tone)
			ci.draw_circle(c+Vector2(-r*.25,-r*.1),r*.16,INK);ci.draw_circle(c+Vector2(r*.25,-r*.1),r*.16,INK)
		"gear":
			for k in range(8): ci.draw_rect(Rect2(c+Vector2.from_angle(k*TAU/8)*r*.62-Vector2.ONE*r*.15,Vector2.ONE*r*.3),INK)
			ci.draw_circle(c,r*.6,INK);ci.draw_circle(c,r*.52,tone);ci.draw_circle(c,r*.18,INK)
		"seed":
			ci.draw_rect(Rect2(c+Vector2(-r*.55,-r*.75),Vector2(r*1.1,r*1.5)),INK);ci.draw_rect(Rect2(c+Vector2(-r*.47,-r*.67),Vector2(r*.94,r*1.34)),PAPER)
			ci.draw_circle(c+Vector2(0,r*.1),r*.32,tone)
		"feather":
			var vane=PackedVector2Array([c+Vector2(-r*.6,r*.75),c+Vector2(-r*.4,-r*.1),c+Vector2(r*.3,-r*.8),c+Vector2(r*.45,-r*.55),c+Vector2(0,r*.3)])
			ci.draw_colored_polygon(grow(vane,c,1.12),INK);ci.draw_colored_polygon(vane,tone);ci.draw_line(c+Vector2(-r*.7,r*.85),c+Vector2(r*.35,-r*.65),light,w)
		"orb","lantern":
			ci.draw_rect(Rect2(c+Vector2(-r*.4,r*.45),Vector2(r*.8,r*.3)),Color("7a5a3a"))
			ci.draw_circle(c,r*.62,INK);ci.draw_circle(c,r*.54,tone);ci.draw_circle(c+Vector2(-r*.2,-r*.22),r*.15,Color(1,1,1,.6))
		"horseshoe":
			ci.draw_arc(c,r*.55,PI*.95,TAU+PI*.05,20,INK,r*.42);ci.draw_arc(c,r*.55,PI*.95,TAU+PI*.05,20,Color("c8ced6"),r*.28)
			for x in [-1,1]: ci.draw_rect(Rect2(c+Vector2(x*r*.55-r*.14,0),Vector2(r*.28,r*.3)),tone)
		"key":
			ci.draw_circle(c+Vector2(-r*.35,-r*.3),r*.38,INK);ci.draw_circle(c+Vector2(-r*.35,-r*.3),r*.28,Color("e8c25a"));ci.draw_circle(c+Vector2(-r*.35,-r*.3),r*.12,INK)
			ci.draw_line(c+Vector2(-r*.1,-r*.05),c+Vector2(r*.65,r*.7),Color("e8c25a"),r*.18);ci.draw_line(c+Vector2(r*.4,r*.45),c+Vector2(r*.6,r*.25),Color("e8c25a"),r*.14)
		"jar":
			# A glass jar with something glowing inside and a cork lid.
			var glass=StyleBoxFlat.new();glass.bg_color=Color("cfe6ea");glass.set_corner_radius_all(int(r*.3));glass.border_color=INK;glass.set_border_width_all(maxi(2,int(w)))
			ci.draw_style_box(glass,Rect2(c+Vector2(-r*.55,-r*.5),Vector2(r*1.1,r*1.3)))
			var fill=StyleBoxFlat.new();fill.bg_color=tone;fill.set_corner_radius_all(int(r*.24))
			ci.draw_style_box(fill,Rect2(c+Vector2(-r*.45,-r*.1),Vector2(r*.9,r*.8)))
			ci.draw_rect(Rect2(c+Vector2(-r*.4,-r*.75),Vector2(r*.8,r*.28)),Color("8a5a32"));ci.draw_rect(Rect2(c+Vector2(-r*.4,-r*.75),Vector2(r*.8,r*.28)),INK,false,w*.8)
			ci.draw_line(c+Vector2(-r*.35,-r*.35),c+Vector2(-r*.35,r*.5),Color(1,1,1,.6),w*1.2)
		"stew":
			ci.draw_circle(c+Vector2(0,-r*.05),r*.66,INK)
			ci.draw_colored_polygon(PackedVector2Array([c+Vector2(-r*.8,-r*.1),c+Vector2(r*.8,-r*.1),c+Vector2(r*.5,r*.65),c+Vector2(-r*.5,r*.65)]),Color("b9884c"))
			ci.draw_set_transform(c+Vector2(0,-r*.1),0,Vector2(1,.3));ci.draw_circle(Vector2.ZERO,r*.78,tone);ci.draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
			for k in range(3): ci.draw_arc(c+Vector2(-r*.3+k*r*.3,-r*.55),r*.12,PI*.5,PI*1.5,8,Color(1,1,1,.6),w)
		"pickle":
			ci.draw_set_transform(c,-.5,Vector2(1.0,.5));ci.draw_circle(Vector2.ZERO,r*.85,INK);ci.draw_circle(Vector2.ZERO,r*.76,Color("6fae3a"))
			for k in range(5): ci.draw_circle(Vector2(-r*.5+k*r*.25,-r*.2+(k%2)*r*.35),r*.07,Color("a6d86a"))
			ci.draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
		"mallet":
			ci.draw_line(c+Vector2(-r*.55,r*.75),c+Vector2(r*.2,-r*.1),Color("8a5a32"),r*.2)
			var head=PackedVector2Array([c+Vector2(-r*.05,-r*.85),c+Vector2(r*.85,-r*.05),c+Vector2(r*.45,r*.35),c+Vector2(-r*.45,-r*.45)])
			ci.draw_colored_polygon(grow(head,c+Vector2(r*.2,-r*.25),1.12),INK);ci.draw_colored_polygon(head,tone)
		"pillow":
			var puff=Rect2(c+Vector2(-r*.75,-r*.5),Vector2(r*1.5,r*1.0))
			var box=StyleBoxFlat.new();box.bg_color=tone.lightened(.2);box.set_corner_radius_all(int(r*.4));box.border_color=INK;box.set_border_width_all(maxi(2,int(w)))
			ci.draw_style_box(box,puff)
		"hourglass":
			ci.draw_rect(Rect2(c+Vector2(-r*.6,-r*.85),Vector2(r*1.2,r*.18)),Color("8a5a32"));ci.draw_rect(Rect2(c+Vector2(-r*.6,r*.67),Vector2(r*1.2,r*.18)),Color("8a5a32"))
			for s in [-1,1]: ci.draw_colored_polygon(PackedVector2Array([c+Vector2(-r*.45,s*r*.67),c+Vector2(r*.45,s*r*.67),c]),tone)
		"belt":
			ci.draw_rect(Rect2(c+Vector2(-r*.85,-r*.25),Vector2(r*1.7,r*.5)),INK);ci.draw_rect(Rect2(c+Vector2(-r*.8,-r*.2),Vector2(r*1.6,r*.4)),Color("8a5a32"))
			ci.draw_rect(Rect2(c+Vector2(-r*.3,-r*.38),Vector2(r*.6,r*.76)),Color("e8c25a"));ci.draw_rect(Rect2(c+Vector2(-r*.16,-r*.22),Vector2(r*.32,r*.44)),INK)
		"shell":
			var fan=PackedVector2Array([c+Vector2(0,r*.75)])
			for k in range(9): fan.append(c+Vector2.from_angle(PI+k*PI/8)*r*.8)
			ci.draw_colored_polygon(grow(fan,c,1.1),INK);ci.draw_colored_polygon(fan,tone)
			for k in range(1,8): ci.draw_line(c+Vector2(0,r*.75),c+Vector2.from_angle(PI+k*PI/8)*r*.75,dark,w)
		"skate":
			var boot=PackedVector2Array([c+Vector2(-r*.4,-r*.8),c+Vector2(r*.1,-r*.8),c+Vector2(r*.15,0),c+Vector2(r*.75,r*.15),c+Vector2(r*.75,r*.45),c+Vector2(-r*.45,r*.45)])
			ci.draw_colored_polygon(grow(boot,c,1.1),INK);ci.draw_colored_polygon(boot,tone)
			for x in [-.25,.5]: ci.draw_circle(c+Vector2(r*x,r*.7),r*.18,INK)
		"rocket":
			var body=PackedVector2Array([c+Vector2(0,-r*.9),c+Vector2(r*.3,-r*.4),c+Vector2(r*.3,r*.5),c+Vector2(-r*.3,r*.5),c+Vector2(-r*.3,-r*.4)])
			ci.draw_colored_polygon(grow(body,c,1.12),INK);ci.draw_colored_polygon(body,tone)
			ci.draw_colored_polygon(PackedVector2Array([c+Vector2(-r*.2,r*.5),c+Vector2(r*.2,r*.5),c+Vector2(0,r*.9)]),Color("ffb347"))
		"receipt":
			var paper=PackedVector2Array([c+Vector2(-r*.5,-r*.85),c+Vector2(r*.5,-r*.85),c+Vector2(r*.5,r*.75),c+Vector2(r*.25,r*.6),c+Vector2(0,r*.75),c+Vector2(-r*.25,r*.6),c+Vector2(-r*.5,r*.75)])
			ci.draw_colored_polygon(grow(paper,c,1.1),INK);ci.draw_colored_polygon(paper,PAPER)
			for k in range(3): ci.draw_line(c+Vector2(-r*.3,-r*.5+k*r*.25),c+Vector2(r*.3,-r*.5+k*r*.25),Color("9a8a6a"),w)
		"shards":
			for s in [-1,1]:
				var shard=PackedVector2Array([c+Vector2(s*r*.3,-r*.85),c+Vector2(s*r*.3+r*.32,r*.1),c+Vector2(s*r*.3,r*.75),c+Vector2(s*r*.3-r*.32,r*.1)])
				ci.draw_colored_polygon(grow(shard,c+Vector2(s*r*.3,0),1.15),INK);ci.draw_colored_polygon(shard,tone)
		_:
			ci.draw_circle(c,r*.62,INK);ci.draw_circle(c,r*.54,tone)
	# The stat symbol engraved small, the condition badge in its corner.
	var entry=StatGlyphs.STATS.get(stat,["arcane","star"])
	if not object_of(stat) in ["pickle","receipt","key","horseshoe"]:
		ci.draw_circle(c+Vector2(r*.55,r*.55),r*.3,INK);ci.draw_circle(c+Vector2(r*.55,r*.55),r*.25,dark)
		StatGlyphs.glyph(ci,entry[1],c+Vector2(r*.55,r*.55),r*.16,Color("fff4dc"))
	if not str(info.condition).is_empty():
		draw_condition(ci,c,r,info.condition)
	return true

static func draw_condition(ci: CanvasItem,c: Vector2,r: float,condition: String):
	var badge=c+Vector2(-r*.68,-r*.63)
	var spec=StatGlyphs.CONDITIONS.get(condition,["one",PAPER])
	ci.draw_circle(badge,r*.34,spec[1].darkened(.48))
	StatGlyphs.glyph(ci,spec[0],badge,r*.245,PAPER)

# Local coordinates keep the silhouette the same on the reels and in the inventory.
static func facet(ci: CanvasItem,c: Vector2,r: float,color: Color,coords: Array):
	var points=PackedVector2Array()
	for i in range(0,coords.size(),2):
		points.append(c+Vector2(coords[i],coords[i+1])*r)
	ci.draw_colored_polygon(points,color)

static func draw_action(ci: CanvasItem,c: Vector2,r: float,stat: String,tone: Color):
	var gold=Color("ffcb64")
	var pale=Color("fff1bd")
	var dark=tone.darkened(.46)
	match stat:
		"damage":
			# A bevelled sword with a brass crossguard.
			ci.draw_line(c+Vector2(-.76,.76)*r,c+Vector2(-.25,.25)*r,Color("a36141"),r*.19,true)
			facet(ci,c,r,tone,[-.5,.18,.43,-.75,.91,-.92,.76,-.41,-.16,.52])
			facet(ci,c,r,Color("fff0d6"),[-.5,.18,.43,-.75,.91,-.92,-.33,.35])
			facet(ci,c,r,gold,[-.84,.02,-.64,-.07,.08,.65,-.04,.87,-.17,.64,-.65,.16])
			ci.draw_circle(c+Vector2(-.74,.74)*r,.14*r,gold)
			ci.draw_circle(c+Vector2(-.34,.34)*r,.14*r,dark)
			StatGlyphs.glyph(ci,"star",c+Vector2(.7,.19)*r,.21*r,pale)
		"rate":
			# A volley of three rounds, with staggered tracers.
			for i in range(3):
				var at=c+Vector2((i-1)*.52,.04 if i!=1 else -.25)*r
				ci.draw_line(at+Vector2(0,.35)*r,at+Vector2(0,.79)*r,dark,.08*r,true)
				facet(ci,at,r,tone,[ -.17,-.23,-.14,-.46,0,-.7,.14,-.46,.17,-.23])
				ci.draw_rect(Rect2(at+Vector2(-.17,-.22)*r,Vector2(.34,.55)*r),gold)
				ci.draw_rect(Rect2(at+Vector2(-.12,-.22)*r,Vector2(.09,.5)*r),pale)
				ci.draw_rect(Rect2(at+Vector2(-.2,.29)*r,Vector2(.4,.1)*r),Color("c47939"))
		_:
			facet(ci,c,r,dark,[-.53,-.51,.19,-.51,.2,.04,.79,.27,.87,.58,.72,.69,-.61,.69])
			facet(ci,c,r,tone,[-.47,-.5,.14,-.5,.16,.12,.76,.31,.8,.47,-.52,.47])
			facet(ci,c,r,gold,[-.58,-.64,.24,-.64,.21,-.43,-.54,-.43])
			for i in range(2):
				ci.draw_line(c+Vector2(-.09,-.24+i*.17)*r,c+Vector2(.19,-.24+i*.17)*r,pale,.067*r,true)
			if stat=="speed":
				for i in range(3):
					ci.draw_line(c+Vector2(-1.+i*.07,-.2+i*.24)*r,c+Vector2(-.33,-.2+i*.24)*r,Color("a4fff3"),.084*r,true)
			else:
				facet(ci,c,r,Color("d4f7ff"),[-.32,.22,-.74,.07,-.94,-.27,-.67,-.18,-.89,-.53,-.54,-.4,-.23,-.1])
				for i in range(2 if stat=="airJumps" else 1):
					var at=c+Vector2(.6,-.62+i*.32)*r
					ci.draw_polyline(PackedVector2Array([at+Vector2(-.22,.16)*r,at+Vector2(0,-.06)*r,at+Vector2(.22,.16)*r]),gold,r*.1,true)
			ci.draw_circle(c+Vector2(-.32,.16)*r,.12*r,gold)

static func diamond(c: Vector2,r: float) -> PackedVector2Array:
	return PackedVector2Array([c+Vector2(0,-r),c+Vector2(r*.8,0),c+Vector2(0,r),c+Vector2(-r*.8,0)])

static func drop(c: Vector2,r: float) -> PackedVector2Array:
	var points=PackedVector2Array([c+Vector2(0,-r*1.1)])
	for k in range(13): points.append(c+Vector2.from_angle(-PI*.15+k*PI*1.3/12)*r*.8)
	return points

static func grow(points: PackedVector2Array,c: Vector2,f: float) -> PackedVector2Array:
	var out=PackedVector2Array()
	for p in points: out.append(c+(p-c)*f)
	return out
