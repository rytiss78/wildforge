extends Control
class_name RunClock
var seconds = RealmWorld.MAP_SECONDS
var duration = RealmWorld.MAP_SECONDS
var bosses = 0
var realm = 0
var chests = 0
var chest_total = 0
var trial=""
var portal_state="sealed"
var required=2
var stage=0
var overtime=0.

func _draw():
	var font=ThemeDB.fallback_font
	var eclipse=stage>0
	var urgent=not eclipse and seconds<=10 and realm<RealmWorld.ARENA
	var shown=floori(overtime) if eclipse else ceili(seconds)
	var text="%02d:%02d" % [shown/60,shown%60]
	var period=30. if realm==RealmWorld.ARENA else 40.
	var phase=fmod(overtime,period)
	var ink=Color(0,0,0,.85)
	var danger=Color("ffb543").lerp(Color("ff4759"),clampf((stage-1)/3.,0.,1.))
	if stage>4: danger=danger.lerp(Color("ff77e4"),minf(1.,(stage-4)*.25))
	var color=danger if eclipse else Color("ff6953") if urgent else Color("fff8de")
	var beat=maxf(0.,1.-phase) if eclipse else fmod(seconds,1.) if urgent else 0.
	var px=34+roundi(6.*beat*beat*EffectDetail.flashes)
	draw_string_outline(font,Vector2(14,40),text,HORIZONTAL_ALIGNMENT_LEFT,-1,px,6,ink)
	draw_string(font,Vector2(14,40),text,HORIZONTAL_ALIGNMENT_LEFT,-1,px,color)
	var top="RED MOON" if realm==RealmWorld.ARENA else "MAP %d / %d" % [realm+1,RealmWorld.MAPS]
	if eclipse: top="ECLIPSE  /  %d" % stage
	var bottom="Wardens %d / %d" % [mini(bosses,required),required]
	if realm==RealmWorld.ARENA: bottom="SURVIVE"
	elif portal_state=="ready": bottom="Summon guardian"
	elif portal_state=="fighting": bottom="Defeat guardian"
	elif portal_state=="cleared": bottom="Enter portal"
	if not trial.is_empty():
		for row in range(1 if required==1 else 2):
			var line=trial if row==0 else "Trial replaces one warden"
			var at=Vector2(14,122+row*25)
			var point_size=22 if row==0 else 19
			draw_string_outline(font,at,line,HORIZONTAL_ALIGNMENT_LEFT,-1,point_size,7,ink)
			draw_string(font,at,line,HORIZONTAL_ALIGNMENT_LEFT,-1,point_size,Color("98f6df") if row==0 else Color("fff8de"))
	draw_string_outline(font,Vector2(137,28),top,HORIZONTAL_ALIGNMENT_LEFT,-1,17,5,ink);draw_string(font,Vector2(137,28),top,HORIZONTAL_ALIGNMENT_LEFT,-1,17,color)
	draw_string_outline(font,Vector2(137,54),bottom,HORIZONTAL_ALIGNMENT_LEFT,-1,17,5,ink);draw_string(font,Vector2(137,54),bottom,HORIZONTAL_ALIGNMENT_LEFT,-1,17,Color("e6efe2"))
	# Chests opened on this map, out of all of them: reach them all in time.
	if realm<RealmWorld.ARENA and chest_total>0:
		var count="▣ %d / %d" % [chests,chest_total]
		draw_string_outline(font,Vector2(14,94),count,HORIZONTAL_ALIGNMENT_LEFT,-1,17,5,ink);draw_string(font,Vector2(14,94),count,HORIZONTAL_ALIGNMENT_LEFT,-1,17,Color("ffd36b"))
	draw_rect(Rect2(13,66,312,6),Color(0,0,0,.55));draw_rect(Rect2(14,67,310*(phase/period if eclipse else clampf(seconds/duration,0,1)),4),color)
