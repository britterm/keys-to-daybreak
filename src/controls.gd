extends RefCounted
## The aiming point travels with the player. Store it in units of the
## selected tether radius so changing settings never rotates the player.
const REACH = [144.0,192.0,252.0]
const GAIN = [1.25,2.0,3.0]
const CENTER = 0.08
var stick = Vector2.RIGHT
var had_capture = false

func reset_aim(aim:Vector2):
	stick = aim.normalized() if not aim.is_zero_approx() else Vector2.RIGHT

func slide(point:Vector2, travel:Vector2) -> Vector2:
	var next = point+travel
	if next.length_squared()<=1.0: return next
	# A straight stroke first meets the rim, then slides along its tangent.
	# Integrate the remaining arc exactly so a single large mouse event
	# gives the same heading as many small events along the same line.
	var length = travel.length()
	if length<0.000001: return point
	var axis = travel/length
	var normal = axis.orthogonal()
	var side = clampf(point.dot(normal),-1,1)
	var edge = sqrt(1.0-side*side)
	var beyond = maxf(0.0,length+point.dot(axis)-edge)
	# On the rim d(angle)/d(distance) = -sin(angle). Its half-angle
	# tangent decays exponentially with distance, independent of time.
	var half = side/(1.0+edge)*exp(-beyond)
	return (axis*(1.0-half*half)+normal*(2.0*half))/(1.0+half*half)

func direction(delta:Vector2,aim:Vector2,response:int,radius:int) -> Vector2:
	if delta.is_zero_approx(): return aim
	stick = slide(stick,delta*(GAIN[response]/REACH[radius]))
	# Cross the center without turning on tiny accidental side movements.
	if stick.length_squared()<=CENTER*CENTER: return aim
	return stick.normalized()

func center(g):
	g.mouse = g.SCREEN*0.5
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
		if g.mode in ["play","office"]:
			capture(g)
		# Keep relative motion in gameplay panels so OS cursor warps cannot
		# feed a false turn into the next frame. Pause releases the mouse.
		elif g.mode in ["title","pause","dead","won","lab"]:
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
	if g.mode in ["office","dying"]: return
	if g.mode!="play" or g.pointing:
		if Input.mouse_mode==Input.MOUSE_MODE_CAPTURED or g.testing:
			g.mouse = (g.mouse+event.relative).clamp(Vector2.ZERO,g.SCREEN-Vector2.ONE)
		else:
			g.mouse = event.position
		return
	var delta = event.screen_relative
	if delta.is_zero_approx(): delta = event.relative
	g.aim = direction(delta,g.aim,g.options.response,g.options.radius)
	if g.action not in ["dash","blink"]: g.look = g.aim

func origin(g):
	# The projectile sprite is six world pixels above the ground.
	return (g.pos+g.fx.offset+Vector2.UP*6)*2

func crosshair_point(g):
	var start = origin(g)
	var limit_radius = REACH[g.options.radius]
	# Leave the hero unobscured as the virtual stick crosses the center.
	var reach = maxf(68,stick.length()*limit_radius)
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
	var start = origin(g)
	if center.distance_to(start)>132:
		for step in [0.55,0.73]:
			var dot = start.lerp(center,step)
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
		var ranged = g.kit.gear.weapon.kind in g.fight.RANGED or g.kit.gear.weapon.kind=="spear"
		var start = origin(g)
		var reach = start.distance_to(crosshair_point(g))
		if ranged: crosshair(g)
		if ranged and reach<105: return
		var d = g.aim
		var side = d.orthogonal()
		var r = lerpf(48.0,64.0 if ranged else 80.0,stick.length())
		var p = start+d*minf(r,reach)
		# A hollow chevron inside the tether keeps the firing lane visible.
		var w = 6 if ranged else 9
		var arrow = PackedVector2Array([p-d*6+side*w,p+d*3,p-d*6-side*w])
		g.draw_polyline(arrow,g.INK,7.0,true)
		g.draw_polyline(arrow,g.WHITE,3.5,true)
		g.draw_circle(p+d*3,2.5,g.MINT)
		return
	if g.mode=="play" and g.kit.gear.weapon.kind=="staff":
		var center = (g.fight.moves.gravity_end(g,g.ground_target())+g.fx.offset)*2
		var tint = Color("c591ff") if g.cooldown.get("gravity",0)<=0 else g.RED
		g.draw_arc(center,157,0,TAU,64,Color(g.INK,0.62),4,true)
		g.draw_arc(center,157,0,TAU,64,Color(tint,0.8),2,true)
		g.draw_circle(center,6,tint)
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
