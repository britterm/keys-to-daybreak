extends SceneTree
## Selector, story playback, save checkpoint, interruption and exit order.
var failures = 0
func check(value,label):
	if not value:
		push_error(label)
		failures += 1

func key(g,code):
	var e = InputEventKey.new()
	e.keycode = code
	e.pressed = true
	g._input(e)

func _initialize():
	verify.call_deferred()

func verify():
	var g = preload("res://game.tscn").instantiate()
	g.testing = true
	g.save_path = "user://bedside-qa.save"
	root.add_child(g)
	g.set_process(false)
	g.lab.enabled = true
	g.lab.level = 9
	for i in [0,3,1,4,2]:
		g.mode = "lab"
		g.lab.biome = i
		key(g,KEY_R)
		check(g.mode=="bedside" and g.bedside.id==i and g.below,"Selected dream")
		check(g.lab.level==9 and g.bedside.sheet.resource_path.ends_with(g.ASPECTS[i]+".png"),"Correct panel sheet")
		var original = g.home.seed
		var expected = g.home.pos
		var next = g.journey[g.aspects.size()]
		key(g,KEY_SPACE)
		check(g.mode=="bedside","Ignore leftover button on first frame")
		g.dream_step(1.5)
		key(g,KEY_F)
		check(g.mode=="bedside","Portal press cannot interrupt")
		if i==4:
			key(g,KEY_F2)
			check(g.mode=="lab" and not g.sound.hushed and g.bedside.sheet==null,"Selector releases art and music")
			continue
		if i==0: g.dream_step(7.2)
		else: key(g,[KEY_SPACE,KEY_ENTER,KEY_ESCAPE][i-1])
		check(g.mode=="returning" and g.pos==expected and g.land_seed==original,"First see the same clearing")
		g.dream_step(0.9)
		check(g.mode=="returning","Clearing stays visible")
		g.dream_step(0.2)
		check(g.mode=="revealing" and g.region==next,"Next region only during shimmer")
		g.dream_step(1.71)
		check(g.mode=="play","Played through")
	g.lab.biome = 2
	g.lab.level = 8
	g.lab.launch(g)
	g.aspects.append(2)
	g.boss = {}
	g.enemies.clear()
	g.pos = g.world.arena
	g.kit.xp = 997
	g.lab.enabled = false
	g.testing = false
	g.interact()
	check(g.mode=="bedside","Enter at the portal")
	g.dream_step(3.5)
	g.save_game()
	g.kit.xp = 1
	g.bedside.stop(g)
	g.resume_game()
	check(g.mode=="play" and g.below and g.depth==3 and g.kit.xp==997 and g.interactable().type=="exit","Restore checkpoint at portal")
	g.testing = true
	g.free()
	DirAccess.remove_absolute("user://bedside-qa.save")
	await process_frame
	print("Bedside failures ",failures)
	quit(int(failures>0))
