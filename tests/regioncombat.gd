extends SceneTree
const Zoo = preload("res://src/bestiary.gd")
var errors=0
func check(flag,label):
	if not flag:
		errors += 1
		push_error(label)
func _initialize(): run.call_deferred()
func run():
	var g=preload("res://game.tscn").instantiate()
	g.testing = true
	root.add_child(g)
	g.set_process(false)
	var f = g.fight
	var seen = []
	var dt = 1.0/40.0
	g.rng.seed = 24
	for i in 5:
		g.travel(i,false)
		var pack = Zoo.PACKS[i]
		var regional = []
		for mob in g.enemies:
			if mob.kind=="hare":continue
			if mob.kind not in regional: regional.append(mob.kind)
			check(mob.kind in pack,"Unknown regional species "+mob.kind)
		print("Surface ",i," ",regional)
		check(regional.size()==5,"Missing species on surface")
		for depth in [1,2,4,5,6,3]:
			g.travel(i,true,depth)
			regional.clear()
			if g.boss: f.wave(g,g.boss)
			for mob in g.enemies:
				if mob.boss: continue
				if mob.kind not in regional: regional.append(mob.kind)
				check(mob.kind in pack,"Non-local dungeon creature "+mob.kind)
			check(regional.size()==5,"Missing dungeon species")
		g.hp = 9999
		g.pos = g.world.arena
		g.refresh()
		g.boss = {}
		for id in pack:
			check(id not in seen,"Repeated species "+id)
			seen.append(id)
			g.enemies.clear()
			g.shots.clear()
			g.fx.clear()
			g.invulnerable = 0
			var e = f.spawn(g,id,g.pos+Vector2(80,0))
			var history=[]
			var last = 0
			var hp = g.hp
			for j in 600:
				g.t += dt
				g.invulnerable -= dt
				g.fx.update(dt)
				f.tick(g,dt)
				if e.step>last:
					last=e.step
					history.append(e.attack)
			print(id," ",hp-g.hp," lost in 15s ",history)
			check(e.step>2,"Too passive "+id)
			check(hp>g.hp,"No damage "+id)
			f.hit(g,e,5000,"blunt",Vector2.ZERO,"attack")
			check(e.hp<=0,"No kill "+id)
	print(seen.size()," unique species, ",errors," errors")
	g.free()
	await process_frame
	quit(int(errors>0))
