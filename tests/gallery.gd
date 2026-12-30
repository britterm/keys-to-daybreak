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
	game.save_path = "user://daybreak-gallery-test.save"
	root.add_child(game)
	game.set_process(false)
	game.mouse = Vector2(760,340)
	game.available = false
	await snap("title")
	game.prior = "title"
	game.mode = "help"
	await snap("help")
	game.kit.reset()
	game.rng.seed = 89
	game.travel(0,false)
	await snap("first")
	game.chapter = 0
	game.run_time = 22
	game.open_bag(true)
	await snap("camp")
	game.kit.skills = true
	await snap("skills")
	game.mode = "map"
	await snap("map")
	game.mode = "play"
	game.kit.ranks = {"nova":1,"whirl":1,"blink":1}
	game.pos = game.world.start+Vector2(57,0)
	game.cam = game.pos
	game.aim = Vector2.RIGHT
	game.refresh()
	game.fight.begin(game,"sweep")
	for i in 11: game.tick(0.016)
	await snap("sweep")
	for i in 5:
		game.travel(i,true)
		game.pos = game.world.route[2]+Vector2(-55,5)
		game.cam = game.pos
		game.refresh()
		game.chapter = 0
		for j in 25: game.tick(0.016)
		await snap("depths"+str(i))
		game.pos = game.world.arena+Vector2(-100,10)
		game.cam = game.pos
		game.refresh()
		for j in 44: game.tick(0.016)
		await snap("boss"+str(i))
		game.travel((i+1)%5,false)
		game.chapter = 0
		await snap("surface"+str(i))
	game.keys = [0,1,2,3,4]
	game.summon()
	for i in 45: game.tick(0.016)
	await snap("fear")
	game.finish(true)
	await snap("won")
	quit()
