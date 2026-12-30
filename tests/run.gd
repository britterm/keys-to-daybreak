extends SceneTree
## Integration checks. The test never opens or replaces a player's save.
const Catalog = preload("res://camp/catalog.gd")
var g
var errors = 0

func check(value,description):
	if not value:
		push_error(description)
		errors += 1

func _initialize():
	run.call_deferred()

func advance(seconds):
	for i in ceili(seconds*60.0):
		g.mouse = (g.pos-g.cam+Vector2(420,172))*2
		g.tick(1.0/60)
		if g.mode!="play": break

func run():
	g = preload("res://game.tscn").instantiate()
	g.testing = true
	g.save_path = "user://integration-test.save"
	root.add_child(g)
	g.set_process(false)
	g.sound.muted = true
	g.rng.seed = 47822
	g.travel(0,false)
	check(g.safe(),"First camp should be available")
	g.open_bag(true)
	check(g.mode=="camp","Camp")
	g.close_bag()
	g.enemies.clear()
	var here = g.pos
	var far = g.fight.spawn(g,"wolf",here+Vector2(12,54))
	var near = g.fight.spawn(g,"beetle",here+Vector2(16,-37))
	g.open_bag(true)
	check(g.mode=="play","Camp must refuse enemies")
	g.fight.begin(g,"sweep")
	advance(0.22)
	g.fight.begin(g,"slam")
	advance(0.7)
	check(near.hp<=0 and far.hp<=0,"Sweep and buffered Slam must hit both flanks")
	check(g.kit.xp>=30,"Kill XP")
	for kind in Catalog.WEAPONS:
		g.enemies.clear()
		g.pos = here
		g.cooldown.clear()
		g.aim = Vector2.RIGHT
		g.kit.gear.weapon = Catalog.weapon(kind,1,"lightning")
		var target = g.fight.spawn(g,"slime",here+Vector2(30,0))
		g.fight.begin(g,"attack")
		advance(0.92)
		check(target.hp<target.max,"Weapon did not connect: "+kind)
	g.kit.ranks = {"nova":1,"whirl":1,"blink":1}
	g.enemies.clear()
	g.pos = here
	var mob = g.fight.spawn(g,"wolf",here+Vector2.RIGHT*41)
	g.fight.begin(g,"nova")
	advance(0.42)
	check(mob.freeze>0,"Nova freezes")
	g.fight.begin(g,"whirl")
	advance(0.7)
	check(mob.hp<=0,"Whirl shatters")
	g.fight.begin(g,"blink")
	advance(0.3)
	check(g.pos.distance_to(here)>68,"Blink moves")
	var before = g.pos
	g.fight.begin(g,"dash")
	advance(0.18)
	check(g.pos.distance_to(before)>50 and g.invulnerable>0,"Dash moves and protects")
	var prop = g.world.props[0]
	g.fight.break_prop(g,prop,200)
	check(prop.hp<=0,"Break building")
	g.pos = g.world.doors[0].pos
	g.interact()
	check(g.below and g.region==0,"Broken house still has an entrance")
	g.testing = false
	g.save_game()
	var old = g.snapshot()
	var xp = g.kit.xp
	g.kit.reset()
	g.testing = true
	g.travel(4,false)
	g.resume_game()
	check(g.snapshot()==old and g.kit.xp==xp,"Save round trip")
	g.interact()
	check(not g.below and g.world.props[0].hp<=0,"Returning from a dungeon preserves destruction")
	g.testing = true
	DirAccess.remove_absolute(g.save_path)
	g.summon()
	check(not g.called,"Fear requires keys")
	for i in [2,0,4,3,1]:
		for d in g.world.doors:
			if d.region==i:
				g.pos = d.pos
				break
		g.interact()
		check(g.below and g.region==i,"Enter chosen dungeon")
		for j in range(1,g.world.route.size()):
			var a = g.world.route[j-1]
			var b = g.world.route[j]
			for k in 101:
				check(not g.world.blocked(a.lerp(b,k/100.0),6),"Dungeon lane")
		g.pos = g.world.arena-Vector2(70,0)
		g.refresh()
		# Exercise boss attacks, then deliver a deterministic finishing hit.
		g.invulnerable = 20
		advance(7.5)
		check(g.boss.active and g.boss.step>=3,"Aspect attack cycle")
		g.fight.hit(g,g.boss,3000,"pierce",Vector2.ZERO,"shot")
		check(i in g.keys and g.boss.is_empty(),"Key awarded")
		g.pos = g.world.arena
		for n in 3:
			g.interact()
			if not g.below: break
		check(not g.below,"Exit to a new biome")
	check(g.keys.size()==5,"Five distinct keys")
	g.summon()
	check(g.called and g.boss.kind=="fear","Summon anywhere")
	g.invulnerable = 25
	advance(9)
	check(g.boss.step>=6,"Fear full attack cycle")
	g.fight.hit(g,g.boss,5000,"slash",Vector2.ZERO,"attack")
	check(g.mode=="won","Awakening")
	g.fresh()
	g.invulnerable = 0
	g.fight.harm(g,1000,Vector2.ZERO)
	check(g.mode=="dead","Defeat")
	g.fresh()
	check(g.hp>0 and g.keys.is_empty() and g.kit.xp==0 and g.mode=="play","New run")
	print("Integration checks completed with ",errors," failures.")
	g.free()
	await process_frame
	quit(int(errors>0))
