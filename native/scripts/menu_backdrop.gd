extends Control

# Modern dark landing-page hero (user, December 10: "menu UI looks nothing like
# a website"). Void gradient sky, warm horizon glow, layered skyline
# silhouettes with barn / windmill / tower shapes like the Destiny concept the
# user supplied, fog bands between layers and a soft corner vignette.
func _ready():
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)

func _draw():
	draw_set_transform(Vector2.ZERO,0,size/Vector2(1440,810))
	# Sky: void at the top, storm violet in the middle, ember at the horizon.
	for row in range(81):
		var t=float(row)/80
		var col=Color("07070f").lerp(Color("1a0f2e"),sstep(0,.55,t))
		col=col.lerp(Color("5c1626"),sstep(.55,1,t)*.5)
		draw_rect(Rect2(0,row*10,1440,11),col)
	# Site-hero light: a soft gold glow behind the title block, top-left.
	for glow in range(10,0,-1):
		draw_circle(Vector2(300,190),glow*46,Color(.96,.7,.24,.012))
	# Horizon fog bands.
	draw_rect(Rect2(0,540,1440,60),Color("b04517",.05))
	draw_rect(Rect2(0,585,1440,55),Color("d8455c",.07))
	draw_rect(Rect2(0,625,1440,45),Color("ff8a94",.05))
	# Far skyline: towers and a windmill, the darkest layer.
	_skyline(640,Color("120b18"),2.2)
	draw_rect(Rect2(0,660,1440,40),Color("5c1626",.10))
	# Mid layer with the barn and shed silhouettes.
	_skyline(700,Color("0b0712"),1.5)
	for x in [180,1150]:
		draw_colored_polygon(PackedVector2Array([Vector2(x,760),Vector2(x,700),Vector2(x+55,672),Vector2(x+110,700),Vector2(x+110,760)]),Color("0b0712"))
	draw_rect(Rect2(0,745,1440,35),Color("99243c",.10))
	# Near ground strip.
	draw_rect(Rect2(0,760,1440,50),Color("08050c"))
	# Vignette: cool dark edges, like a cinematic frame.
	for i in range(6):
		var a=.05+float(i)*.02
		draw_rect(Rect2(0,0,26+i*22,810),Color("04040a",a))
		draw_rect(Rect2(1414-i*22,0,26+i*22,810),Color("04040a",a))
		draw_rect(Rect2(0,0,1440,18+i*16),Color("04040a",a))
		draw_rect(Rect2(0,792-i*16,1440,18+i*16),Color("04040a",a))

static func sstep(a: float, b: float, t: float) -> float:
	var x=clampf((t-a)/(b-a),0,1)
	return x*x*(3-2*x)

# One parallax layer of dark silhouettes: boxes, gables, a mast with blades.
func _skyline(base: float, color: Color, seed_shift: float):
	var x=-40.0
	var i=0
	while x<1480:
		var w=70+fmod(i*53+seed_shift*31,120)
		var h=30+fmod(i*97+seed_shift*61,90)
		draw_rect(Rect2(x,base-h,w,h),color)
		if i%4==1:  # gable roof
			draw_colored_polygon(PackedVector2Array([Vector2(x-6,base-h),Vector2(x+w*.5,base-h-26),Vector2(x+w+6,base-h)]),color)
		if i%5==3:  # mast + windmill blades
			draw_rect(Rect2(x+w*.5-3,base-h-70,6,70),color)
			var c=Vector2(x+w*.5,base-h-70)
			for b in range(4):
				var ang=b*TAU/4+.6
				draw_line(c,c+Vector2(cos(ang),sin(ang))*34,color,5)
		if i%6==4:  # thin tower with an antenna light
			draw_rect(Rect2(x+w*.5-8,base-h-46,16,46),color)
			draw_circle(Vector2(x+w*.5,base-h-50),3,Color("ff8a94",.8))
		x+=w+26+fmod(i*37+seed_shift*17,60)
		i+=1