extends SceneTree
## Practice run selection, boss tuning and segregation from the campaign.
var errors = 0
func _initialize(): run.call_deferred()

func check(ok,label):
	if not ok:
		errors += 1
		push_error(label)

func run():
	var g = preload("res://game.tscn").instantiate()
	g.testing = true
	g.save_path = "user://test-selector.save"
	root.add_child(g)
	g.set_process(false)
	g.lab.enabled = true
	var lab = g.lab
	var largest = 0.0
	for i in g.fight.SPIRITS.size():
		lab.guardian = i
		lab.launch(g)
		check(g.boss.kind==g.fight.SPIRITS[i] and g.below,"Select miniboss")
		check(g.kit.gear.weapon.name=="Lockbreaker" and g.kit.gear.weapon.level==3,"Select hammer")
		g.pos = g.boss.pos+Vector2.RIGHT*35
		g.look = Vector2.LEFT
		var e = g.boss
		g.stats.crit = 0
		g.action = "quake"
		g.fight.strike(g)
		var fraction = 1.0-e.hp/e.max
		print(e.kind,"  +3 Quake ",roundi(fraction*100),"%")
		check(fraction>0.06 and fraction<=0.25 and e.stagger>0,"Heavy hits and staggers")
		e.bunch = 1.5
		e.freeze = 0.25
		g.stats.crit = 1.0
		g.fight.strike(g)
		largest = maxf(largest,1.0-e.hp/e.max)
		check(e.hp>e.max*0.5,"Two Quakes cannot defeat guardian")
	print("Maximum fraction after standard hit and critical combo ",largest)
	for i in 10:
		lab.level = i
		lab.biome = i%5
		lab.launch(g)
		check(g.depth==lab.DEPTHS[i] and g.region==lab.biome,"Choose destination")
		var previous = g.land_seed
		lab.launch(g)
		check(g.land_seed==previous and not g.world.blocked(g.pos,6),"Repeatable seed and open spawn")
		if i==9: check(g.boss.kind=="fear","Choose Fear")
		if i==8: check(g.boss.kind==g.ASPECTS[lab.biome],"Choose aspect")
		if i in [1,8]: check(g.pos.distance_to(g.boss.pos)<130,"Direct to arena")
	for family in 9:
		for line in 4:
			lab.family = family
			lab.line = line
			var item = lab.weapon()
			check(item.kind==g.kit.Catalog.WEAPONS[family] and item.style==line,"Weapon line")
			check(g.art._pattern(g.art._weapon_sprite(item,item.kind),item.color).get_width()>6,"Weapon art")
	var marker = FileAccess.open(g.save_path,FileAccess.WRITE)
	marker.store_string("campaign")
	marker.close()
	g.testing = false
	g.save_game()
	g.finish(false)
	check(FileAccess.get_file_as_string(g.save_path)=="campaign","Protect campaign from practice saves and death")
	DirAccess.remove_absolute(g.save_path)
	g.testing = true
	g.free()
	await process_frame
	print("Selector errors ",errors)
	quit(int(errors>0))
