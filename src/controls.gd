extends RefCounted
## Combat samples mouse travel, independently of cursor position, zoom or weapon.
## UI coordinates are in the same 1280 x 720 space as the HUD.
const MIN_TRAVEL = 2.0
const STROKE_GAP_MS = 70
var pending = Vector2.ZERO
var recent = Vector2.ZERO
var last_event = -100
var had_capture = false

func clear_stroke():
	pending = Vector2.ZERO
	recent = Vector2.ZERO
	last_event = -100

func direction(delta:Vector2, now:int) -> Vector2:
	if delta.is_zero_approx(): return Vector2.ZERO
	if now-last_event>STROKE_GAP_MS:
		clear_stroke()
	last_event = now
	if pending.dot(delta)<0: pending = Vector2.ZERO
	pending += delta
	if pending.length_squared()<MIN_TRAVEL*MIN_TRAVEL:
		return Vector2.ZERO
	# Average tiny stair-steps in a diagonal stroke. A deliberate change
	# of heading must never have to travel back through the old stroke.
	if recent.normalized().dot(pending.normalized())<0.5:
		recent = Vector2.ZERO
	var heading = (recent+pending).normalized()
	recent = heading*minf(4.0,recent.length()+pending.length())
	pending = Vector2.ZERO
	return heading

func center(g):
	g.mouse = g.SCREEN*0.5
	clear_stroke()
	if g.testing: return
	# Browsers cannot warp a system cursor. While locked, drive a cursor
	# drawn by the game so every menu can start at the actual center.
	if not OS.has_feature("web") and g.get_window().has_focus() and Input.mouse_mode!=Input.MOUSE_MODE_CAPTURED:
		g.get_viewport().warp_mouse(g.mouse)

func capture(g):
	if not g.testing and Input.mouse_mode!=Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func change(g):
	g.held_attack = false
	g.pointing = false
	if not g.testing:
		if g.mode=="play":
			capture(g)
		# Keep relative motion in gameplay panels so OS cursor warps cannot
		# feed a false turn into the next frame. Pause releases the mouse.
		elif g.mode in ["title","pause","dead","won"]:
			Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
			had_capture = false
	center(g)

func update(g):
	if g.testing or not OS.has_feature("web"): return
	# The browser can consume Escape to release pointer lock.
	if Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
		had_capture = true
	elif had_capture:
		had_capture = false
		if g.mode=="play":
			g.mode = "pause"
			g.save_game()
		else:
			Input.mouse_mode = Input.MOUSE_MODE_HIDDEN

func move(g,event:InputEventMouseMotion):
	if g.mode!="play" or g.pointing:
		if Input.mouse_mode==Input.MOUSE_MODE_CAPTURED or g.testing:
			g.mouse = (g.mouse+event.relative).clamp(Vector2.ZERO,g.SCREEN-Vector2.ONE)
		else:
			g.mouse = event.position
		return
	var delta = event.screen_relative
	if delta.is_zero_approx(): delta = event.relative
	var heading = direction(delta,Time.get_ticks_msec())
	if heading!=Vector2.ZERO:
		g.aim = heading
		if g.action not in ["dash","blink"]: g.look = heading

func crosshair_point(g):
	# Match the height offset used to draw friendly projectiles.
	var start = (g.pos+g.fx.offset+Vector2.UP*6)*2
	var reach = 192.0
	# Near the world boundary, shorten the ray instead of turning it.
	for axis in 2:
		var component = g.aim[axis]
		if absf(component)<0.001: continue
		var limit = g.SCREEN[axis]-25 if component>0 else 25
		reach = minf(reach,(limit-start[axis])/component)
	return start+g.aim*maxf(0,reach)

func crosshair(g):
	var center = crosshair_point(g)
	var weapon = g.kit.gear.weapon
	var tint = g.fight.COLORS[weapon.element] if weapon.kind=="staff" else g.MINT
	var origin = (g.pos+g.fx.offset+Vector2.UP*6)*2
	if center.distance_to(origin)>135:
		for step in [0.42,0.64]:
			var dot = origin.lerp(center,step)
			g.draw_circle(dot,3.7,Color(g.INK,0.85))
			g.draw_circle(dot,1.9,g.WHITE)
	# Keep the exact center stationary during recoil. Ticks open on release.
	var recoil = 0.0
	if g.struck and g.action==g.fight.WEAPONS[weapon.kind][0]:
		recoil = 5*clampf((g.act_len-g.act_time)/(g.act_len*0.5),0,1)
	var radius = 13+recoil
	g.draw_arc(center,radius,0,TAU,44,g.INK,6,true)
	g.draw_arc(center,radius,0,TAU,44,tint,2.6,true)
	for d in [Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]:
		var a = center+d*(radius-5)
		var b = center+d*(radius+8)
		g.draw_line(a-d,b+d,g.INK,7,true)
		g.draw_line(a,b,g.WHITE,3.5,true)
	g.draw_circle(center,4,g.INK)
	g.draw_circle(center,2.4,g.WHITE)

func draw(g):
	if g.mode=="play" and not g.pointing:
		if g.kit.gear.weapon.kind in g.fight.RANGED:
			crosshair(g)
			return
		var d = g.aim
		var side = d.orthogonal()
		var p = (g.pos+g.fx.offset+Vector2.UP*9)*2+d*74
		# A hollow chevron keeps the strike lane and nearby enemies visible.
		var arrow = PackedVector2Array([p-d*7+side*8,p+d*4,p-d*7-side*8])
		g.draw_polyline(arrow,g.INK,9.0,true)
		g.draw_polyline(arrow,g.WHITE,4.5,true)
		g.draw_circle(p+d*4,2.5,g.MINT)
		return
	if g.mode=="play" and g.kit.ranks.get("blink",0)>0:
		var goal = (g.fight.blink_end(g,g.ground_target())+g.fx.offset)*2
		var color = g.MINT if g.cooldown.get("blink",0)<=0 else g.RED
		g.draw_arc(goal,21,0,TAU,32,g.INK,6,true)
		g.draw_arc(goal,21,0,TAU,32,color,3,true)
	# Pixel pointer with a dark keyline and a bright tip across light and dark scenes.
	var p = g.mouse.round()
	var shape = PackedVector2Array([p,p+Vector2(5,27),p+Vector2(11,20),p+Vector2(17,30),
		p+Vector2(23,26),p+Vector2(17,16),p+Vector2(26,14),p])
	g.draw_colored_polygon(shape.slice(0,7),g.GOLD)
	g.draw_colored_polygon(PackedVector2Array([p,p+Vector2(6,25),p+Vector2(12,15)]),g.WHITE)
	g.draw_polyline(shape,g.INK,3.5,true)
	g.draw_circle(p+Vector2(11,12),3,g.MINT)
