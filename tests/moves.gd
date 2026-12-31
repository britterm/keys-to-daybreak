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
	g.save_path = "user://combat-test.save"
	root.add_child(g)
	g.set_process(false)
	g.rng.seed = 83
	g.travel(0,false)
	g.travel(0,true,3)
	var f = g.fight
	var dt = 1.0/60
	g.pos = g.world.arena-Vector2(28,0)
	g.aim = Vector2.RIGHT
	g.look = g.aim
	g.nearby.clear()
	g.stats.crit = 0
	for id in f.WEAPONS:
		g.kit.gear.weapon = g.kit.Catalog.weapon(id,0)
		for move in ["normal","control","heavy","combo"]:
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
			for i in 72:
				if move=="combo" and i==12: f.special(g,true)
				f.tick(g,dt)
				g.fx.update(dt)
			print(id," ",move," ",2000-victim.hp," hp / marked ",victim.bunch)
			check(victim.hp<2000,"Failed hit "+move+" "+id)
			if move=="control": check(victim.bunch>0,"Failed mark "+id)
			if move=="combo": check(victim.hp<1970,"Failed combo "+id)
	g.fx.clear()
	g.hp = 50000
	g.invulnerable = 0
	for i in 10:
		g.travel(floori(i/2.0),false)
		g.travel(g.region,true,4+i%2)
		g.enemies = [g.boss]
		var e = g.boss
		check(e.kind==f.SPIRITS[i],"Wrong guardian")
		g.pos = e.pos+Vector2(29,0)
		for step in 580:
			f.tick(g,dt)
			g.invulnerable -= dt
			g.fx.update(dt)
		print(e.kind," ",e.step," attacks, ",g.enemies.size()-1," minions")
		check(e.step>=5,"idle boss")
		f.hit(g,e,50000,"fire",Vector2.ZERO,"attack")
		check(g.wards.size()==1 and g.boss.is_empty() and g.aspects.is_empty(),"Wrong spirit drop")
		check(f.lair.marks.is_empty(),"Orphaned hazards")
		for m in g.enemies: check(m.hp<=0,"Lingering minions")
	g.free()
	await process_frame
	print("combat errors ",errors)
	quit(int(errors>0))
