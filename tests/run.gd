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
	check(g.kit.xp==4,"Kill XP")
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
	# Strike into a pool, then hit the bank from the dry side.
	g.look = Vector2.LEFT
	var shore = preload("res://tests/bank.gd").shoreline(g.world)
	if shore==Vector2.INF:
		push_error("Missing test bank")
		quit(1)
		return
	g.pos = shore+Vector2.RIGHT*10
	g.fx.clear()
	g.fx.slam(g)
	check(g.fx.fractures.marks.is_empty() and g.fx.strokes.front().kind=="splash","Splash on water")
	g.pos += Vector2.RIGHT*50
	g.fx.slam(g)
	check(g.fx.fractures.marks.size()==1,"Dry ground should crack")
	for mark in g.fx.fractures.marks:
		for edge in mark.path:
			check(not g.world.blocked(edge[1],0),"Fracture extended into water")
	g.fx.clear()
	g.pos = here
	var entrance = g.world.doors[0]
	var destination = entrance.region
	var prop
	for obj in g.world.props:
		if obj.pos.distance_to(entrance.pos-Vector2(0,42))<2:
			prop = obj
			break
	check(prop!=null,"Facade by entrance")
	g.fight.break_prop(g,prop,100)
	check(prop.hp>0 and prop.shake>0,"Visible structural damage")
	g.fight.break_prop(g,prop,500)
	check(prop.hp<=0,"Break building")
	g.pos = entrance.pos
	g.refresh()
	check(g.discovered==[destination],"Only nearby entrance should be discovered")
	g.interact()
	check(g.below and g.region==destination and g.depth==1,"Broken house still has an entrance")
	var first = g.land_seed
	g.pos = g.world.arena
	g.enemies.pop_back()
	var survivors = g.enemies.size()
	g.rested = true
	g.interact()
	check(g.depth==2 and g.land_seed!=first and not g.boss,"Change floors")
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
	check(g.below and g.depth==1 and g.land_seed==first and g.enemies.size()==survivors and g.rested,"Restore floor on ascent")
	g.pos = g.world.start
	g.interact()
	check(not g.below and g.world.props.filter(func(o): return o.pos==prop.pos and o.hp<=0).size()==1,"Returning from a dungeon preserves destruction")
	g.testing = true
	DirAccess.remove_absolute(g.save_path)
	g.summon()
	check(not g.called,"Fear requires aspects")
	for stage in 5:
		var d = g.world.doors.back()
		var i = d.region
		var before_land = g.land_seed
		check(i not in g.aspects and g.world.doors.size()==mini(2,5-stage),"Only unconquered destinations")
		g.pos = d.pos
		g.interact()
		check(g.below and g.region==i,"Enter chosen dungeon")
		var names = []
		for depth in range(1,4):
			names.append(g.world.floor_name)
			check(g.depth==depth and names.count(g.world.floor_name)==1,"Distinct floor")
			check(g.boss.is_empty()==(depth<3),"Only the third floor has an aspect")
			for j in range(1,g.world.route.size()):
				var a = g.world.route[j-1]
				var b = g.world.route[j]
				for k in 101:
					check(not g.world.blocked(a.lerp(b,k/100.0),6),"Dungeon lane")
			if depth<3:
				g.pos = g.world.arena
				g.interact()
		g.pos = g.world.arena-Vector2(70,0)
		g.refresh()
		# Exercise boss attacks, then deliver a deterministic finishing hit.
		g.invulnerable = 20
		advance(7.5)
		check(g.boss.active and g.boss.step>=3,"Aspect attack cycle")
		check(g.enemies.any(func(e): return e.summoned),"Guardians call reinforcements")
		var pre_xp = g.kit.xp
		g.fight.hit(g,g.boss,6000,"pierce",Vector2.ZERO,"shot")
		check(i in g.aspects and g.boss.is_empty() and g.kit.xp-pre_xp==60,"Aspect awarded")
		g.pos = g.world.arena
		for n in 3:
			g.interact()
			if not g.below: break
		check(not g.below and g.mode=="returning" and g.land_seed==before_land and g.pos==d.pos,"Return through original location")
		g.dream_step(1.05)
		check(g.mode=="revealing" and g.land_seed!=before_land,"Shimmer to a new land")
		g.dream_step(1.76)
		check(g.mode=="play" and not g.floors and g.discovered.is_empty(),"New dream ready")
	check(g.aspects.size()==5,"Five distinct aspects")
	g.summon()
	check(g.called and g.boss.kind=="fear","Summon anywhere")
	g.invulnerable = 25
	advance(9)
	check(g.boss.step>=6,"Fear full attack cycle")
	g.fight.hit(g,g.boss,8000,"slash",Vector2.ZERO,"attack")
	check(g.mode=="won","Awakening")
	g.fresh()
	g.invulnerable = 0
	g.fight.harm(g,1000,Vector2.ZERO)
	check(g.mode=="dead","Defeat")
	g.fresh()
	check(g.hp>0 and g.aspects.is_empty() and g.kit.xp==0 and g.mode=="play","New run")
	var legacy = FileAccess.open(g.save_path,FileAccess.WRITE)
	legacy.store_var({"scene":{"region":0},"home":{},"keys":[3,4],"kit":g.kit.pack(),"hp":89,"time":132.0,"kills":110,"state":g.rng.state})
	legacy.close()
	g.resume_game()
	check(g.aspects==[3,4] and g.pos==g.world.start and g.hp==89 and g.kills==110,"Migrate v1 run")
	DirAccess.remove_absolute(g.save_path)
	print("Integration checks completed with ",errors," failures.")
	g.free()
	await process_frame
	quit(int(errors>0))
