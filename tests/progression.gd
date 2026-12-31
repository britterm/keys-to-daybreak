extends SceneTree
## Check every rarity threshold and actual combat timers with and without gear.
const C = preload("res://camp/catalog.gd")
const T = preload("res://src/techniques.gd")
var failures = 0

func check(ok, label):
	if not ok:
		failures += 1
		push_error(label)

func _initialize():
	run.call_deferred()

func run():
	var last = [0,0,0,0]
	for stage in 6:
		var counts = [0,0,0,0]
		for i in 10000:
			var roll = (i+0.5)/10000.0
			var tier = C.loot_tier(stage,false,roll)
			var chest = C.loot_tier(stage,true,roll)
			for j in 3:
				if tier>j: counts[j] += 1
			if chest==3: counts[3] += 1
			check(chest>=2,"Treasure guarantee")
		for j in 4:
			check(counts[j]>last[j],"Rarity failed to improve at "+str(stage))
		last = counts
		print(stage," aspects per 10000 rolls, Fine+, Rare+, Relic, treasure Relic ",counts)
	var g = preload("res://game.tscn").instantiate()
	g.testing = true
	g.save_path = "user://progression-test.save"
	root.add_child(g)
	g.set_process(false)
	g.travel(0,false)
	for kind in C.WEAPONS:
		for tier in 4:
			var accelerated = 0
			for line in 3:
				var item = C.variant(kind,tier,line)
				var rate = C.bonuses(item).get("recharge",0.0)
				if rate>0:
					accelerated += 1
					check(is_equal_approx(rate,0.04+tier*0.01),kind+" bonus")
			check(accelerated==1,kind+" quick variant count")
		for quick in [false,true]:
			g.kit.gear.weapon = C.variant(kind,3,C.QUICK_STYLE[kind]-1) if quick else C.weapon(kind,3)
			g.kit.gear.weapon.level = 3
			g.stats = g.kit.stats()
			for heavy in [true,false]:
				var id = T.PAIRS[kind][0 if heavy else 1]
				var base = T.SWORD_DELAYS[id] if kind=="sword" else T.TIMES[id][1]
				g.action = ""
				g.cooldown.clear()
				g.fight.special(g,heavy)
				check(is_equal_approx(g.cooldown.get(id,0.0),base*1.12*(0.915 if quick else 1.0)),id+" timer")
	g.free()
	print("Progression and weapon timer failures ", failures)
	quit(int(failures>0))
