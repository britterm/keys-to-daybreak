extends SceneTree
## Exercise the actual contact and projectile paths with a stationary target.
var g
var failures = 0

func _initialize():
	run.call_deferred()

func check(ok,what):
	if not ok:
		push_error(what)
		failures += 1

func equip(kind):
	g.kit.gear.weapon = g.kit.Catalog.weapon(kind,0)
	g.stats = g.kit.stats()
	g.enemies.clear()
	g.shots.clear()
	g.nearby.clear()
	g.cooldown.clear()
	g.aim = Vector2.RIGHT
	g.look = g.aim
	g.action = ""
	g.options.assist = true

func spawn(degrees,distance,kind="wolf"):
	var offset = Vector2.RIGHT.rotated(deg_to_rad(degrees))*distance
	return g.fight.spawn(g,kind,g.pos+offset)

func release(action="attack",ground=null):
	g.fight.begin(g,action,ground)
	var facing = g.look
	var aim = g.aim
	g.fight.strike(g)
	check(g.look==facing and g.aim==aim,"Do not move aim during "+action)
	g.action = ""

func shot():
	return g.shots[g.shots.size()/2].v.normalized()

func run():
	g = preload("res://game.tscn").instantiate()
	g.testing = true
	g.save_path = "user://assist-test.save"
	root.add_child(g)
	g.set_process(false)
	g.rng.seed = 89
	g.travel(0,false)
	g.cam = g.pos
	var limits = {"bow":5,"crossbow":5,"staff":7,"gun":2}
	for kind in limits:
		for enabled in [true,false]:
			for inside in [true,false]:
				equip(kind)
				g.options.assist = enabled
				var e = spawn(limits[kind]+(-0.5 if inside else 0.5),150)
				release()
				var expected = g.pos.direction_to(e.pos) if enabled and inside else Vector2.RIGHT
				check(shot().is_equal_approx(expected),"Shot direction "+str([kind,enabled,inside]))
	for enabled in [true,false]:
		equip("bow")
		g.options.assist = enabled
		var victim = spawn(4.8,165)
		release("longshot")
		for i in 20: g.fight.update_shots(g,1.0/60)
		check((victim.hp<victim.max)==enabled,"A small correction should turn a near miss into a hit")
	# Force a tile in the line of fire to simulate a dungeon wall.
	equip("bow")
	var wall = Vector2i((g.pos+Vector2(75,3))/g.world.TILE)
	var index = wall.y*g.world._size.x+wall.x
	var prior = g.world._passable[index]
	g.world._passable[index] = 0
	spawn(3,140)
	release()
	check(shot().is_equal_approx(Vector2.RIGHT),"Don't assist through a wall")
	g.world._passable[index] = prior
	for skip in ["dead","hare","prop","offscreen","pointing"]:
		equip("bow")
		var mob = spawn(4,155,"hare" if skip=="hare" else "wolf")
		match skip:
			"dead": mob.hp=0
			"prop": g.nearby.append({"hp":30,"pos":g.pos.lerp(mob.pos,0.5),"r":5})
			"offscreen": g.cam = g.pos-Vector2.RIGHT*240
			"pointing": g.pointing=true
		release()
		check(shot().is_equal_approx(Vector2.RIGHT),"Excluded "+skip)
		g.cam = g.pos
		g.pointing = false
	for kind in ["staff","spear"]:
		equip(kind)
		spawn(-3,120)
		spawn(4,84)
		spawn(4,95)
		var state = g.rng.state
		release("skewer" if kind=="spear" else "cataclysm")
		check(shot().y>0 and g.rng.state==state,"Favor the lined-up pair "+kind)
	equip("staff")
	spawn(0,130)
	for i in 5: spawn(5,62+3*i)
	release()
	check(shot().is_equal_approx(Vector2.RIGHT),"Do not override direct aim for a bigger cluster")
	for enabled in [true,false]:
		equip("sword")
		g.options.assist = enabled
		var center = spawn(0,43)
		var outer = spawn(70,43)
		release()
		check(center.hp<center.max and (outer.hp<outer.max)==enabled,"Gain a melee hit without losing the center")
	equip("staff")
	spawn(6,75)
	var target = g.pos+Vector2(60,-28)
	release("gravity",target)
	check(g.fight.moves.well.pos.is_equal_approx(target),"Honor ground target")
	for action in ["tremor","seal","nova","whirl","dash","blink"]:
		g.action = action
		check(g.fight.Assist.heading(g)==g.aim,"Preserve heading for "+action)
	g.free()
	await process_frame
	print("Aim assist failures ",failures)
	quit(int(failures>0))
