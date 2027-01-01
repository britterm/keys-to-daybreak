extends SceneTree
## Bound gear growth independently of enemy weaknesses and random crit rolls.
const C = preload("res://camp/catalog.gd")
var errors = 0
var weapons = 0

func check(ok, label):
	if not ok:
		errors += 1
		push_error(label)

func _initialize():
	run.call_deferred()

func verify_item(item):
	var original = C.bonuses(item)
	var common = item.base_damage
	for level in C.MAX_LEVEL+1:
		item.level = level
		if item.slot=="weapon":
			weapons += 1
			item.damage = C.damage(item)
			var factor = [1.0,1.04,1.08,1.15][item.tier] + 0.03*level
			check(absf(item.damage-common*factor)<0.006,item.name+" damage curve")
			if level<C.MAX_LEVEL:
				var step = C.damage(item,1)-item.damage
				check(step>0 and step<=common*0.031,item.name+" small forge increment")
		var upgraded = C.bonuses(item)
		for stat in original:
			var initial = original[stat]
			if stat=="recharge":
				check(is_equal_approx(upgraded[stat],initial+0.005*level),"Quick weapon cooldown")
			elif initial<0:
				check(upgraded[stat]==initial,"Forge preserves handling penalties")
			else:
				var tolerance = 0.11 if stat in ["hp","light"] else 0.00011
				check(absf(upgraded[stat]-initial*(1.0+0.05*level))<tolerance,item.name+" "+stat)
		# Rebuild from identity, even if the saved rolls used a different formula.
		var saved = item.duplicate(true)
		saved.bonuses = {"power":0.99}
		if item.slot=="weapon":
			saved.damage = 99.0
			saved.base_damage = 65.0
		C.refresh_item(saved)
		check(saved==item,"Restore "+item.name)

func run():
	for family in C.WEAPONS:
		for tier in C.TIERS.size():
			for element in (C.ELEMENTS if family in ["blade","staff"] else [""]):
				verify_item(C.weapon(family,tier,element))
			for line in 3:
				var item = C.variant(family,tier,line)
				var ratio = item.base_damage/C.BASE[family][0]
				check(ratio>=0.82 and ratio<=1.05,"Variant range "+item.name)
				verify_item(item)
		print(family," Common ",C.weapon(family,0).damage,"  Relic +3 ",C.damage(C.weapon(family,3),3))
	for tier in C.TIERS.size():
		for slot in C.GARMENTS:
			for style in 3: verify_item(C.garment(slot,style,tier))
		for i in C.RINGS.size(): verify_item(C.ring(i,tier))
	var g = preload("res://game.tscn").instantiate()
	g.testing = true
	g.save_path = "user://test-scaling.save"
	root.add_child(g)
	g.set_process(false)
	g.travel(0,false)
	var old = C.weapon("hammer",2)
	old.merge({"base_damage":38.0,"damage":59.0,"level":3,"bonuses":{"armor":0.04}},true)
	var inventory = g.kit.pack()
	inventory.gear.weapon = old
	inventory.bag = [old]
	g.kit.unpack(inventory)
	var scene = g.snapshot()
	scene.drops = [{"pos":g.pos,"item":old}]
	scene.enemies[0].max = 999.0
	scene.enemies[0].hp = 333.0
	g.restore(scene)
	var first = g.enemies[0]
	check(first.max<999 and is_equal_approx(first.hp/first.max,1.0/3),"Preserve old encounter damage")
	for item in [g.kit.gear.weapon,g.kit.bag[0],g.drops[0].item]:
		check(item.name=="Lockbreaker" and item.level==3 and is_equal_approx(item.damage,29.25),"Rebalance saved hammer")
	g.stats = g.kit.stats()
	g.stats.crit = 0
	var foe = g.fight.spawn(g,"wolf",g.pos+Vector2.RIGHT*20)
	for i in 2: g.fight.hit(g,foe,g.kit.gear.weapon.damage,"blunt",Vector2.ZERO,"attack")
	check(is_equal_approx(foe.max-foe.hp,58.5),"Fractional improvements accumulate across hits")
	g.free()
	print(weapons," weapon states checked, ",errors," scaling errors")
	quit(1 if errors else 0)
