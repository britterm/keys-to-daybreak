extends SceneTree
var errors = 0
func check(flag,message):
	if not flag:
		push_error(message)
		errors += 1
func _initialize(): run.call_deferred()
func run():
	var g = preload("res://game.tscn").instantiate()
	g.testing = true
	root.add_child(g)
	g.set_process(false)
	g.rng.seed = 83
	g.travel(0,false)
	g.travel(0,true,3)
	var f = g.fight
	var dt = 1.0/60
	g.pos = g.world.arena-Vector2(42,0)
	g.aim = Vector2.RIGHT
	g.look = g.aim
	g.nearby.clear()
	g.stats.crit = 0
	g.enemies.clear()
	var hare = f.spawn(g,"hare",g.pos+g.aim*24)
	for i in 8: f.tick(g,dt)
	check(hare.pos.distance_to(g.pos)>37,"Hare did not run")
	var prop = {"pos":g.pos+g.aim*17,"kind":"house","immutable":true,"hp":700,"r":8}
	g.nearby = [prop]
	for id in f.WEAPONS:
		g.kit.gear.weapon = g.kit.Catalog.weapon(id,0)
		for move in ["normal","control","heavy"]:
			f.clear_fx()
			g.enemies = []
			g.shots = []
			g.fx.clear()
			g.action = ""
			g.cooldown = {}
			var victim = f.spawn(g,"wolf",g.pos+g.aim*41)
			victim.hp = 2000
			victim.max = 2000
			victim.cool = 9
			if move=="normal": f.begin(g,"attack")
			else: f.special(g,move=="heavy")
			for i in 60:
				f.tick(g,dt)
				g.fx.update(dt)
			check(victim.hp<2000,"Immutable blocked "+move+" "+id)
			check(prop.hp==700,"Immutable destructible")
	g.kit.bandage_time = 1
	g.invulnerable = 0
	f.harm(g,1,Vector2.ZERO)
	check(g.kit.bandage_time==0,"Bandage interruption")
	g.enemies.clear()
	g.shots.clear()
	g.nearby.clear()
	g.kit.gear.weapon = g.kit.Catalog.weapon("staff",0)
	g.action = ""
	g.cooldown = {}
	f.special(g,false)
	var start = g.pos+g.aim*96
	var crowd = []
	for i in 7:
		var e = f.spawn(g,"mite",start+Vector2.from_angle(i*TAU/7)*57)
		e.cool = 40.0
		crowd.append(e)
	for j in 56: f.tick(g,dt)
	var area = 0.0
	for e in crowd:
		area += e.pos.distance_to(start)
	print("Gravity well mean radius after 0.93s ",area/crowd.size())
	check(area/crowd.size()<18,"Gravity pull effectiveness")
	g.free()
	await process_frame
	print("edge errors ",errors)
	quit(int(errors>0))
