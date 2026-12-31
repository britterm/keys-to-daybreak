extends RefCounted
## Each sleeping vignette borrows its symbol and closing thought from the journal.
const Journal = preload("res://src/aspects.gd")
const INK = Color("080a1b")
const DETAIL = 1.86
const TURN = 3.58
const SIGH = 4.12
const REST = 5.83
const END = 8.65
var time = 0.0
var sheet:Texture2D
var id = 0

func start(g):
	id = g.region
	time = 0
	sheet = load("res://assets/sleep/%s.png"%g.ASPECTS[id])
	g.mode = "bedside"
	g.sound.theme("drift")
	g.sound.hushed = true

func stop(g):
	g.sound.hushed = false
	sheet = null

func advance(g,dt):
	var last = time
	time += dt
	if last<SIGH and time>=SIGH:
		g.sound.play("exhale")
	if time>=END:
		stop(g)
		g.show_shore()

func skip(g):
	if time>0.24 and time<END-0.30:
		stop(g)
		g.show_shore()

const WINDOW = Rect2(40,62,1200,594)
const COLORS = [Color("ffcf64"),Color("ff9957"),Color("7fe7ea"),Color("ffe4a0"),Color("ffb1da")]
# Local coordinates on each plate. Keep the sleeper visible when the detail
# panel slides in, and let the exhalation begin just beyond the lips.
const FOCUS = [0.85,0.72,0.60,0.60,0.66]
const DETAIL_FOCUS = [0.68,0.5,0.54,0.74,0.6]
const LIPS = [Vector2(.536,.576),Vector2(.54,.595),Vector2(.54,.394),Vector2(.54,.435),Vector2(.57,.44)]
const WIND = [Vector2(.84,-.54),Vector2(.99,-.1),Vector2(-.99,-.05),Vector2(-.93,-.37),Vector2(.54,-.84)]

func panel(g,n:int,rect:Rect2,zoom:float,focus:float,opacity:float=1.0) -> Vector2:
	# Trim the seam and crop to the panel without stretching the illustration.
	var size = sheet.get_size()/2.0
	var cell = Rect2(Vector2(n%2,n/2)*size,size)
	var safe = cell.grow(-6)
	var scale = maxf(rect.size.x/safe.size.x,rect.size.y/safe.size.y)*zoom
	var extent = rect.size/scale
	var room = safe.size-extent
	var source = Rect2(safe.position+room*Vector2(focus,0.5),extent)
	g.draw_texture_rect_region(sheet,rect,source,Color(Color.WHITE,opacity))
	return rect.position+(cell.position+size*LIPS[id]-source.position)*scale

func air(g,origin:Vector2):
	# A curl of pale pixels leaves the child's mouth. The first mote of the
	# next breeze travels with it and the rest of the room falls still.
	var u = (time-SIGH-0.31)/1.22
	if u<=0 or u>=1: return
	var dir = WIND[id]
	var crosswind = dir.orthogonal()
	for j in 3:
		for i in 28:
			var f = i/28.0
			var x = u-0.24*f-0.045*j
			if x<0: continue
			var off = (12+j*7)*sin(x*7+j*0.8+f*0.4)*x+9*(1-j)*x
			var p = origin+dir*(13+198*x)+crosswind*off+Vector2.UP*64*x*x
			var a = sin(PI*f)*sin(PI*u)*(1-x)
			g.draw_rect(Rect2(p.round(),Vector2(4,3)),Color(Color("fff7df"),a*0.52))
			if i%7==0:
				g.draw_rect(Rect2(p.round()+crosswind*(4+j),Vector2(3,3)),Color(COLORS[id],a))

func motes(g):
	var strength = smoothstep(0.4,3.1,time)*(1.0-0.56*smoothstep(5.7,8.0,time))
	var col = COLORS[id]
	for i in 36:
		var f = fposmod(time*(.17+.021*(i%5))+i*.618,1)
		var a = strength*sin(f*PI)*(.32+.09*(i%6))
		var p = Vector2(98+posmod(i*349,1082),123+posmod(i*197,428))
		p.x += sin(i*17+f*4)*38
		p.y += (f-.5)*(98 if id>0 else -92)
		p = p.round()
		if id in [1,4] and i%4==0:
			var w = 2+absf(cos(i+time*3))*7
			g.draw_rect(Rect2(p,Vector2(w,4)),Color(col,a))
			g.draw_rect(Rect2(p+Vector2(2,-2),Vector2(w*.6,2)),Color(col.lightened(.3),a))
		else:
			g.draw_rect(Rect2(p,Vector2(3,3)),Color(col,a))
			if id==0 or i%6==0:
				for r in [5,10]:
					g.draw_rect(Rect2(p-Vector2(r,r),Vector2.ONE*(2*r+3)),Color(col,a*.12))
				g.draw_rect(Rect2(p+Vector2(1,-3),Vector2(1,9)),Color(Color.WHITE,a))

func frame(g):
	var color = COLORS[id]
	# A fine illuminated rule, tapering links, and the journal's sigil.
	for y in [57,660]:
		g.draw_rect(Rect2(40,y,1200,1),Color(color,.45))
		for edge in [-1,1]:
			var p = Vector2(640+edge*600,y)
			g.ui.diamond(g,p,5,color)
			g.draw_rect(Rect2(p+Vector2(-34 if edge==1 else 0,-1),Vector2(34,3)),color)
	var title = g.ASPECTS[id].capitalize()
	if id==4: title = "The Unknown"
	var span = g.title_font.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,26).x
	Journal.sigil(g,Vector2(620-span/2,30),id,3)
	g.ui.txt(g,title,18,39,26,g.WHITE,1280,true)
	for side in [-1,1]:
		var p = Vector2(640+side*(span/2+60),30)
		for i in 4:
			g.ui.diamond(g,p+Vector2(15*side*i,0),5-i,Color(color,.94-.2*i))
	var alpha = smoothstep(REST-.15,REST+.54,time)
	if alpha>0:
		g.ui.txt(g,Journal.MEMORIES[id],0,699,23,Color(g.WHITE,alpha),1280)
	for i in 4:
		var active = time>=[0.0,DETAIL,TURN,REST][i]
		g.ui.diamond(g,Vector2(55+20*i,690),5,color if active else Color("434258"))
	g.ui.txt(g,"Space    Skip",1090,696,16,Color("bcb7cb"),148)

func draw(g):
	var canvas = Rect2(Vector2.ZERO,g.SCREEN)
	if time<.24: g.fx.draw_world(g)
	g.draw_rect(canvas,Color(INK,smoothstep(0,.24,time)))
	if time<.24 or not sheet: return
	var fade_in = smoothstep(.24,.64,time)
	var fade_out = smoothstep(END-.54,END,time)
	var turn = smoothstep(TURN-.14,TURN+.24,time)
	var rest = smoothstep(REST-.20,REST+.34,time)
	if turn<1.0:
		var slide = smoothstep(DETAIL-.25,DETAIL+.38,time)
		var w = roundf(492*slide)
		var left = Rect2(WINDOW.position,WINDOW.size-Vector2(w,0))
		panel(g,0,left,1.0+.075*smoothstep(0,3.65,time),FOCUS[id])
		if w>14:
			panel(g,1,Rect2(left.end.x+12,62,w-12,594),1.035,DETAIL_FOCUS[id])
			g.draw_rect(Rect2(left.end.x+5,62,2,594),Color(COLORS[id],.66))
	if turn>0 and rest<1:
		var relax = smoothstep(SIGH+.24,REST+.1,time)
		var origin = panel(g,2,WINDOW,1.065-.063*relax,0.5,turn)
		air(g,origin)
	if rest>0:
		panel(g,3,WINDOW,1.055-.055*smoothstep(REST-.2,END,time),0.5,rest)
	motes(g)
	frame(g)
	g.draw_rect(canvas,Color(INK,maxf(1.0-fade_in,fade_out)))
