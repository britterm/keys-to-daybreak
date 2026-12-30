extends SceneTree
## Exercise gameplay input and UI transitions with synthetic Godot events.
var g
var failures = 0
const MID = Vector2(640,360)

func _initialize():
	run.call_deferred()

func check(test,what):
	if not test:
		failures += 1
		push_error(what)

func move(delta):
	var e = InputEventMouseMotion.new()
	# Intentionally keep the reported cursor on the right, over the HUD.
	e.position = Vector2(1150,42)
	e.relative = delta
	g._input(e)

func key(code,down=true):
	var e = InputEventKey.new()
	e.keycode = code
	e.pressed = down
	g._input(e)

func click():
	var e = InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.position = Vector2(1150,42)
	e.pressed = true
	g._input(e)
	e.pressed = false
	g._input(e)

func advance(frames):
	for i in frames: g.tick(1.0/60)

func run():
	g = preload("res://game.tscn").instantiate()
	g.testing = true
	g.save_path = "user://controls-test.save"
	root.add_child(g)
	g.set_process(false)
	g.rng.seed = 89
	g.travel(0,false)
	g.enemies.clear()
	g.nearby.clear()
	var start = g.pos
	g.fx.offset = g.HALF-g.cam
	var center = g.camera_target()
	var controls = g.controls
	move(Vector2(310,0))
	move(Vector2(-3,0))
	check(g.look==Vector2.LEFT and g.aim==Vector2.LEFT,"Instant reversal on right half of screen")
	move(Vector2.DOWN)
	move(Vector2.ZERO)
	check(g.look==Vector2.LEFT,"Ignore tiny movements and synthetic zeroes")
	move(Vector2.DOWN)
	check(g.look==Vector2.DOWN,"Count slow intentional motion")
	move(Vector2(-9,-9))
	var diagonal = Vector2(-1,-1).normalized()
	check(g.aim.is_equal_approx(diagonal),"Free diagonal aim")
	advance(20)
	check(g.pos==start and g.camera_target()==center and g.look.is_equal_approx(diagonal),"No camera pull or drift at rest")
	for menu in [KEY_V,KEY_M,KEY_B,KEY_H,KEY_C,KEY_P]:
		g.mouse = Vector2(112,600)
		key(menu)
		check(g.mouse==MID and g.mode!="play","Center menu "+str(menu))
		move(Vector2(42,-33))
		if g.mode=="camp":
			key(KEY_TAB)
			check(g.kit.skills and g.mouse==MID,"Center camp skills")
		if g.mode=="character":
			key(KEY_M)
			check(g.mouse==MID and g.mode=="map","Center after switching to map")
		key(KEY_ESCAPE)
		check(g.mode=="play" and g.aim.is_equal_approx(diagonal),"Restore heading after menu")
	# The pointer can activate HUD panels only in explicit pointer mode.
	key(KEY_TAB)
	check(g.mouse==MID and g.pointing,"Pointing starts centered")
	move(Vector2(510,-318))
	click()
	check(g.mode=="character" and g.mouse==MID,"Tab and click on the HUD")
	key(KEY_TAB,false)
	key(KEY_V)
	click()
	check(g.action=="slash" and g.mode=="play","Combat click always attacks")
	move(Vector2(0,24))
	check(g.look==Vector2.DOWN,"Turn during windup")
	advance(40)
	for kind in g.fight.RANGED:
		g.shots.clear()
		g.cooldown.clear()
		g.kit.gear.weapon = g.kit.Catalog.weapon(kind,0)
		move(Vector2.LEFT*6)
		click()
		move(Vector2.RIGHT*4)
		var cross = g.controls.crosshair_point(g)
		check(cross==MID+Vector2(192,-12),"Reticle alignment "+kind)
		advance(18)
		check(g.shots.any(func(s): return s.v.normalized().is_equal_approx(Vector2.RIGHT)),"Shot on aim line "+kind)
		advance(44)
		g.pos = start
		g.drift = Vector2.ZERO
		g.shots.clear()
	g.kit.ranks = {"blink":1}
	g.fx.offset = g.HALF-g.pos
	key(KEY_TAB)
	var expected = start+Vector2(23,12)
	move(Vector2(46,24))
	check(g.ground_target()==expected and g.aim==Vector2.RIGHT,"Only ground targeting reads pointer")
	key(KEY_3)
	key(KEY_TAB,false)
	advance(20)
	check(g.pos.distance_to(expected)<0.1 and g.look==Vector2.RIGHT,"Blink lands at selected location and restores heading")
	g.pos = start
	g.cooldown.clear()
	move(Vector2.LEFT*11)
	key(KEY_3)
	advance(20)
	check(g.pos.distance_to(start+Vector2.LEFT*100)<0.1,"Normal Blink still follows aim")
	key(KEY_SPACE)
	move(Vector2.UP*11)
	check(g.look==Vector2.LEFT and g.aim==Vector2.UP,"Dash direction stays committed")
	advance(20)
	check(g.look==Vector2.UP,"Resume new heading after dash")
	print("Control checks completed with ",failures," failures.")
	g.free()
	await process_frame
	quit(1 if failures else 0)
