extends SceneTree
## Render live attack frames in a repeatable arena. Run at 1280 x 720.
## -- --frames also writes the three staff casts as a sequence for replay.
const C = preload("res://camp/catalog.gd")
var g
var record := false
var frame := 0
var sheet:Image
var failures := 0

func _initialize():
	run.call_deferred()

func capture(col,row,recording):
	g.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	var image = root.get_texture().get_image()
	image.convert(Image.FORMAT_RGBA8)
	if col>=0:
		var origin = Vector2i((g.pos+g.fx.offset)*2)-Vector2i(94,108)
		sheet.blit_rect(image,Rect2i(origin,Vector2i(440,176)),Vector2i(col*440,row*176))
	if recording:
		image.get_region(Rect2i(320,180,760,360)).save_png("res://build/bolts/%03d.png"%frame)
		frame += 1

func arena(kind,element,range_px):
	g.enemies.clear()
	g.boss = {}
	g.reset_scene()
	g.kit.gear.weapon = C.weapon(kind,2,element)
	g.pos = g.world.arena-Vector2(65,0)
	g.cam = g.pos
	g.aim = Vector2.RIGHT
	g.look = g.aim
	g.chapter = 0
	g.note_life = 0
	g.fx.rng.seed = 119
	g.refresh()
	var mob = g.fight.spawn(g,"wolf",g.pos+Vector2.RIGHT*range_px)
	mob.stagger = 2
	g.stats = g.kit.stats()
	g.stats.crit = 0
	g.motion = Vector2.ZERO
	g.pointing = false
	return mob

func run():
	record = "--frames" in OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build/bolts"))
	g = preload("res://game.tscn").instantiate()
	g.testing = true
	g.save_path = "user://test-effects.save"
	root.add_child(g)
	g.set_process(false)
	g.set_process_input(false)
	g.rng.seed = 83
	g.travel(0,false)
	g.travel(0,true,3)
	for low in [false,true]:
		g.options.low = low
		sheet = Image.create(1760,1056,false,Image.FORMAT_RGBA8)
		for row in 6:
			var heavy = row>=3
			var victim = arena("staff",["frost","fire","lightning"][row%3],125)
			if heavy: g.fight.special(g,true)
			else: g.fight.begin(g,"attack")
			var times = [6,12,16,22] if heavy else [4,10,15,21]
			for j in 34:
				g.tick(1.0/60)
				g.tick(1.0/60)
				if j in times or (record and not low):
					await capture(times.find(j),row,record and not low)
			if victim.hp>=victim.max: failures += 1
		sheet.save_png("res://build/magic-%s.png"%low)
		sheet = Image.create(1320,1584,false,Image.FORMAT_RGBA8)
		for row in C.WEAPONS.size():
			for col in 3:
				var kind = C.WEAPONS[row]
				var ranged = kind in g.fight.RANGED
				arena(kind,"frost",118 if ranged else 41)
				if col==0: g.fight.begin(g,"attack")
				else: g.fight.special(g,col==2)
				var release = g.act_len*g.fight.contact(g.action)
				var ticks = ceili(release*60)
				for j in ticks+40:
					g.tick(1.0/60)
					if j==ticks+(9 if ranged else 4):
						await capture(col,row,false)
		sheet.save_png("res://build/attacks-%s.png"%low)
		print("Rendered staff casts and full weapon set. Low detail ",low)
	for low in [false,true]: await crowds(low)
	g.free()
	await process_frame
	quit(1 if failures else 0)

# Exercise overlapping spells, debris, enemy missiles and telegraphs in live
# fights. Repeat with the reduced effects the browser uses by default.
func crowds(low):
	for i in 5:
		g.lab.enabled = true
		g.lab.biome = i
		g.lab.stage = 3
		g.lab.level = [9,1,8,1,8][i]
		g.lab.guardian = i*2
		g.lab.family = [7,3,8,6,7][i]
		g.lab.line = [2,2,3,3,3][i]
		g.lab.launch(g)
		g.options.low = low
		g.chapter = 0
		g.note_life = 0
		var boss = g.boss
		g.pos = boss.pos.move_toward(g.pos,93)
		g.cam = g.camera_target()
		g.refresh()
		g.held_attack = true
		for j in 75:
			g.aim = g.pos.direction_to(boss.pos)
			if j==11: g.fight.special(g,false)
			if j==28: g.fight.special(g,true)
			if j==46: g.fight.begin(g,"nova")
			if j==56: g.fight.begin(g,"whirl")
			if j==69: g.fight.begin(g,"dash")
			g.tick(1.0/60)
			g.tick(1.0/60)
			if j%4==0:
				g.queue_redraw()
				await process_frame
				await RenderingServer.frame_post_draw
				if j in [16,36,64]:
					root.get_texture().get_image().save_png("res://build/swarm-%s-%d-%d.png"%[low,i,j])
