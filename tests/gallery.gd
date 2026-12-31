extends SceneTree
## Optional visual regression captures. Run with --resolution 1280x720.
var game
func _initialize():
	run.call_deferred()

func snap(id):
	game.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	var frame = root.get_texture().get_image()
	frame.save_png("res://build/"+id+".png")

func run():
	game = load("res://game.tscn").instantiate()
	game.testing = true
	game.save_path = "user://aspects-gallery-test.save"
	root.add_child(game)
	game.set_process(false)
	game.set_process_input(false)
	game.mouse = game.SCREEN*0.5
	game.available = false
	await snap("title")
	game.lab.enabled = true
	game.mode = "lab"
	await snap("selector")
	game.lab.launch(game)
	for i in 17: game.tick(0.016)
	await snap("labfight")
	game.lab.enabled = false
	game.aspects.clear()
	game.journey = [0,1,2,3,4,0]
	game.kit.reset()
	game.stats = game.kit.stats()
	game.hp = 100
	game.run_time = 0
	game.mode = "title"
	game.prior = "title"
	game.mode = "settings"
	await snap("options13")
	game.mode = "help"
	await snap("help")
	game.kit.reset()
	game.rng.seed = 89
	game.travel(0,false)
	await snap("first")
	game.mode = "craft"
	game.kit.open_craft()
	await snap("craft13")
	game.mode = "play"
	var spot = game.world.props.filter(func(o):return o.kind=="tree" and game.world.bounds.grow(-326).has_point(o.pos))[4].pos
	game.pos = spot-Vector2(0,30)
	game.cam = game.pos
	game.refresh()
	game.fight.spawn(game,"wolf",spot-Vector2(13,7))
	await snap("mask0")
	game.t += 0.14
	await snap("mask")
	game.travel(0,false)
	game.chapter = 0
	game.run_time = 22
	game.open_bag(true)
	await snap("camp")
	game.kit.bag.append(game.kit.Catalog.variant("staff",3,2))
	game.kit._select_item(2)
	await snap("recharge")
	game.kit.bag.pop_back()
	game.kit._select_slot("weapon")
	game.kit.skills = true
	await snap("skills")
	game.mode = "map"
	await snap("map")
	game.mode = "play"
	game.kit.ranks = {"nova":1,"whirl":1,"blink":1}
	game.camp = null
	game.fx.clear()
	game.pos = game.world.start+Vector2(0,8)
	game.cam = game.pos
	game.aim = Vector2.RIGHT
	game.refresh()
	var saved = game.kit.gear.weapon
	for weapon in game.fight.RANGED:
		game.kit.gear.weapon = game.kit.Catalog.weapon(weapon,0)
		game.aim = Vector2(4,-3).normalized()
		game.look = game.aim
		await snap("aim_"+weapon)
	game.kit.gear.weapon = saved
	game.aim = Vector2.RIGHT
	game.look = game.aim
	game.pointing = true
	game.mouse = game.SCREEN*0.5+Vector2(117,-62)
	await snap("target")
	game.pointing = false
	game.fight.begin(game,"slam")
	for i in 20: game.tick(0.016)
	await snap("strike")
	for i in 26: game.tick(0.016)
	await snap("cracks")
	var shore = preload("res://tests/bank.gd").shoreline(game.world)
	if shore!=Vector2.INF:
		shore += Vector2.RIGHT*10
		game.fx.clear()
		game.pos = shore
		game.look = Vector2.LEFT
		game.cam = shore
		game.fx.slam(game)
		game.fx.update(0.15)
		await snap("splash")
		game.fx.clear()
	game.pos = game.world.doors[0].pos
	game.cam = game.camera_target()
	game.refresh()
	await snap("threshold")
	game.world.doors[0].cleared = true
	await snap("purified")
	game.world.doors[0].cleared = false
	game.mode = "map"
	await snap("seen")
	game.mode = "play"
	game.wards = [5,6,7]
	game.interact()
	var dungeon = game.region
	game.aspects = [dungeon]
	game.begin_return()
	game.dream_step(game.bedside.END)
	game.dream_step(0.84)
	await snap("old")
	game.dream_step(0.19)
	await snap("dissolve0")
	game.dream_step(0.63)
	await snap("dissolve1")
	game.dream_step(0.31)
	await snap("dissolve2")
	game.dream_step(1.0)
	await snap("new")
	game.aspects = []
	for i in 5:
		game.travel(i,true,4)
		game.pos = game.world.arena-Vector2(63,8)
		game.cam = game.pos
		game.refresh()
		await snap("spirit"+str(i))
		game.wards = [5,6,7]
		game.travel(i,true,1)
		game.pos = game.world.arena+Vector2(-80,5)
		game.cam = game.pos
		game.refresh()
		await snap("below"+str(i))
		game.travel(i,true,2)
		game.pos = game.world.route[2]+Vector2(-55,5)
		game.cam = game.pos
		game.refresh()
		game.chapter = 0
		for j in 25: game.tick(0.016)
		await snap("depths"+str(i))
		game.travel(i,true,3)
		game.pos = game.world.arena+Vector2(-100,10)
		game.cam = game.pos
		game.refresh()
		for j in 53: game.tick(0.016)
		await snap("boss"+str(i))
		game.fight.hit(game,game.boss,9999,"slash",Vector2.ZERO,"attack")
		await snap("victory"+str(i))
		game.travel((i+1)%5,false)
		game.chapter = 0
		await snap("surface"+str(i))
		game.mode = "character"
		await snap("journal"+str(i))
		game.mode = "play"
	game.summon()
	for i in 45: game.tick(0.016)
	await snap("fear")
	game.finish(true)
	await snap("won")
	game.travel(2,false)
	game.scenes.enter_office(game)
	await snap("studio")
	game.mode="note"
	await snap("letter")
	game.aspects.clear()
	game.called = false
	for i in 5:
		game.travel(i,false)
		game.enemies.clear()
		game.chapter = 0
		game.run_time = 48
		var d = game.world.doors[0]
		game.pos = d.pos+Vector2(46,39)
		game.cam = game.camera_target()
		game.refresh()
		game.note_life = 0
		game.t = 9.21
		await snap("door15_"+str(i))
		d.cleared = true
		await snap("clear15_"+str(i))
		game.pos = game.world.doors[1].pos+Vector2(12,23)
		game.cam = game.camera_target()
		await snap("well15_"+str(i))
		game.pos = game.world.ruins[0]+Vector2(53,10)
		game.cam = game.camera_target()
		await snap("ruin15_"+str(i))
	game.mode="play"
	game.finish(false)
	game.scenes.collapse(game,.7)
	await snap("fall")
	game.scenes.collapse(game,1.5)
	game.death_time=1
	await snap("lost")
	game.free()
	await process_frame
	quit()
