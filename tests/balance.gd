extends SceneTree
## Reward and XP checks. No writes to player data.
const Catalog = preload("res://camp/catalog.gd")
var errors = 0

func check(test, label):
	if not test:
		push_error(label)
		errors += 1

func _initialize():
	run.call_deferred()

func run():
	var g = preload("res://game.tscn").instantiate()
	g.testing = true
	g.save_path = "user://balance-test.save"
	root.add_child(g)
	g.set_process(false)
	# Sample final positions including the outside members of each pack.
	var nearest = INF
	for seed_value in 32:
		g.rng.seed = 1000+seed_value
		g.travel(0,false)
		var packs = 0
		for mob in g.enemies:
			nearest = minf(nearest,mob.pos.distance_to(g.pos))
			if mob.kind=="hare": packs += 1
		check(packs>=12,"Opening still has encounters beyond the clearing")
		check(packs<g.world.spawns.size(),"Opening excludes nearby packs")
		check(g.safe(),"Safe to camp on arrival")
	check(nearest>=329,"A pack member can spot the player inside the clearing")
	print("Nearest spawn across 32 openings: ",nearest)
	g.aspects = range(5)
	g.travel(0,false)
	check(g.enemies.filter(func(e):return e.kind=="hare").size()==g.world.spawns.size(),"Last visit keeps all packs")
	g.aspects.clear()
	g.rng.seed = 3307
	var count = 0
	for map in 20:
		g.travel(map%5,false)
		for prop in g.world.props:
			if prop.immutable:
				g.fight.break_prop(g,prop,50000)
				check(prop.hp==9999,"Entrance / chest destroyed")
				continue
			var prev = g.kit.parts
			g.fight.break_prop(g,prop,500)
			if prop.kind in ["tree","bush"]: check(g.kit.parts==prev,"Salvage in plants")
			count += 1
		check(g.drops.is_empty() and g.kit.xp==0,"Equipment or XP from scenery")
		g.fx.clear()
	print(count," scenery pieces, ",g.kit.parts," parts")
	var parts = g.kit.parts
	g.hp = 50
	var mob = g.fight.spawn(g,"mite",g.pos)
	mob.summoned = true
	for i in 1000:
		g.fight.kill(g,mob)
		g.fx.clear()
	check(g.drops.is_empty() and g.hp==50 and g.kit.parts==parts and g.kit.xp==0,"Summons must give no rewards")
	mob.summoned = false
	for i in 10000:
		g.fight.kill(g,mob)
		g.fx.clear()
	var tiers = [0,0,0,0]
	for drop in g.drops: tiers[drop.item.tier] += 1
	print("10,000 regular kills. Drops by tier ",tiers)
	check(g.kit.xp==10000,"Unexpected XP")
	check(g.drops.size()>650 and g.drops.size()<850 and tiers[0]>g.drops.size()*0.7 and tiers[2]+tiers[3]>0,"Drop distribution")
	var price = 0
	for skill in Catalog.SKILLS.values():
		for cost in skill[1]: price += cost
	# Count even off-route packs, through five dungeons, fifteen lairs and six surfaces.
	var total = 0
	var earned = 5*g.fight.ASPECT_XP+15*25
	for level in 6:
		g.aspects = range(level)
		g.travel(level%5,false)
		for e in g.enemies:
			if e.kind=="hare": continue
			total += 1
			earned += g.fight.xp_for(e.kind)
		if level==5: break
		for depth in range(1,7):
			g.travel(level,true,depth)
			for e in g.enemies:
				if e.boss: continue
				total += 1
				earned += g.fight.xp_for(e.kind)
	print("All packs on sample route ",total," enemies, ",earned," XP including guardians. Full tree ",price," XP.")
	check(earned>1500 and earned<price*0.8,"Unexpected skill budget")
	g.free()
	await process_frame
	quit(int(errors>0))
