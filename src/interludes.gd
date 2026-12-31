extends RefCounted

const STUDIO = preload("res://assets/office.png")
const EXIT = Vector2(640,613)
const DESK = Vector2(640,307)
var at = EXIT
var facing = Vector2.UP
var moving = false
var clock = 0.0

func enter_office(g):
	# Physical world is suspended. Save at the shore, including disturbed props.
	g.office_visited = true
	g.pos = g.world.shore
	g.cam = g.camera_target()
	g.drift = Vector2.ZERO
	g.action = ""
	g.invulnerable = 1.5
	g.kit.bandage_time = 0.0
	g.refresh()
	g.save_game()
	g.mode = "office"
	at = EXIT-Vector2(0,75)
	clock = 0.0
	facing = Vector2.UP
	moving = false
	g.sound.play("shift")

func input(g,key,click):
	if g.mode=="note":
		if click or key in [KEY_F,KEY_ESCAPE,KEY_ENTER,KEY_SPACE]:
			g.mode = "office"
		return
	if key!=KEY_F: return
	if at.distance_to(DESK)<95:
		g.mode = "note"
		g.sound.play("click")
	elif at.distance_to(EXIT)<76:
		g.mode = "play"
		g.fx.clear()
		g.fx.ring(g.pos,48,g.MINT)
		g.sound.play("shift")

func walk_office(g,dt):
	clock += dt
	var dir = g.read_motion()
	moving = not dir.is_zero_approx()
	if moving: facing = dir
	var target = at+dir*dt*236
	target = target.clamp(Vector2(128,325),Vector2(1148,683))
	if target.x<204: target.y = maxf(386,target.y)
	if target.x>921: target.y = maxf(387,target.y)
	at = target

func office(g):
	g.draw_texture_rect(STUDIO,Rect2(Vector2.ZERO,g.SCREEN),false)
	for i in 28:
		var p = Vector2(173+fposmod(i*689+clock*5.0,900),210+fposmod(i*417-clock*13,440))
		g.draw_rect(Rect2(p.round(),Vector2(3,3)),Color(g.GOLD,0.45+0.38*sin(clock*2+i)))
	for i in 4:
		var oval = PackedVector2Array()
		for j in 49:
			oval.append(EXIT+Vector2.from_angle(TAU*j/48)*Vector2(62-8*i,22-3*i))
		g.draw_colored_polygon(oval.slice(0,48),Color("092540aa"))
		g.draw_polyline(oval,Color(g.MINT,0.52+0.34*cos(5*clock-i)),2)
	for i in 26:
		var v = fposmod(clock*0.65+i*0.631,1.0)
		var p = EXIT+Vector2.from_angle(i*2.4+clock)*Vector2(55,19)+Vector2.UP*v*65
		g.draw_circle(p,2.5,Color(g.MINT,sin(v*PI)))
	g.ui.diamond(g,Vector2(640,223+sin(clock*4)*4),7,g.GOLD)
	g.art.hero_preview(g,at,facing,clock,moving,"",0,g.kit.gear,3.5)
	if g.mode=="note":
		g.draw_rect(Rect2(Vector2.ZERO,g.SCREEN),Color("07091cba"))
		g.ui.box(g,Rect2(307,151,666,414),Color("162339"),g.GOLD,true)
		g.ui.txt(g,"A note from Brian",307,231,35,g.GOLD,666,true)
		g.ui.txt(g,"You found my office!",307,297,23,g.WHITE,666)
		g.ui.txt(g,"I made this game here. I never thought anyone",307,349,21,g.WHITE,666)
		g.ui.txt(g,"would try walking into that pond.",307,383,21,g.WHITE,666)
		g.ui.txt(g,"Thanks for playing my game.",307,444,24,g.MINT,666)
		g.ui.txt(g,"F     Fold the note",307,518,17,g.GOLD,666)
	else:
		g.ui.banner(g,"Brian’s office",58,g.GOLD,27,true)
		if at.distance_to(DESK)<95: g.ui.banner(g,"F   Read the note",666,g.WHITE,17)
		elif at.distance_to(EXIT)<76: g.ui.banner(g,"F   Return to the shore",666,g.MINT,17)

func collapse(g,dt):
	g.death_time += dt
	g.t += dt
	g.fx.update(dt)
	g.shake = maxf(0,3.0-g.death_time*8.0)
	g.pain = maxf(0,0.6-g.death_time)
	if g.death_time>1.95:
		g.mode = "dead"
		g.death_time = 0.0

func fallen(g):
	var phase = g.death_time
	var side = -1.0 if g.look.x<0 else 1.0
	var tilt = smoothstep(0.22,0.76,phase)
	var p = g.pos+Vector2(side*3,2)*tilt
	g.draw_set_transform((p+g.fx.offset)*2,side*1.47*tilt,Vector2(2,2))
	g.art.hero(g,Vector2.ZERO,g.look,g.t,false,"fall",clampf(phase*1.63,0,1),g.kit.gear)
	g.draw_set_transform(g.fx.offset*2,0,Vector2(2,2))
	for i in 22:
		var amount = clampf((phase-0.58-(i%7)*0.052)*1.45,0,1)
		var spot = p+Vector2(side*(i%14),0)+Vector2(sin(phase*4+i)*amount*14,-amount*(25+i%7*4))
		g.draw_rect(Rect2(spot.round(),Vector2(2,2)),Color(g.GOLD,sin(PI*amount)))

func shadow(g):
	var k = smoothstep(0.65,1.92,g.death_time)
	g.draw_rect(Rect2(Vector2.ZERO,g.SCREEN),Color(0.16,0.015,0.06,g.pain*0.48))
	g.draw_rect(Rect2(Vector2.ZERO,g.SCREEN),Color(0.01,0.005,0.03,k))
