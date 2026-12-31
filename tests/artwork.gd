extends SceneTree
## Animate the same layered sprites as in play at portrait scale. Capture a
## contact sheet for the roster and exercise the cache with a full rotation.
const C = preload("res://camp/catalog.gd")
const Zoo = preload("res://src/bestiary.gd")
var game
var sheet = Node2D.new()
var frame = 0
var series = 0
var outfits = []

func _initialize():
	begin.call_deferred()

func begin():
	game = preload("res://game.tscn").instantiate()
	game.testing = true
	root.add_child(game)
	game.set_process(false)
	game.set_process_input(false)
	game.hide()
	root.add_child(sheet)
	sheet.draw.connect(compose)
	for i in 9:
		var kit = {"weapon":C.variant(C.WEAPONS[i],3,i%3)}
		for slot in C.GARMENTS:
			kit[slot] = C.garment(slot,i/3,(i+1)%4)
		outfits.append(kit)
	for page in 3:
		series = page
		for tick in 48:
			frame = tick
			sheet.queue_redraw()
			await process_frame
			await RenderingServer.frame_post_draw
			if frame in [1,28] or "--frames" in OS.get_cmdline_user_args():
				root.get_texture().get_image().save_png("res://build/roster%d_%02d.png"%[page,tick])
		print("Sprite sheet ",page," cache ",game.art._cache.size()," bases ",game.art._base.size())
	game.free()
	sheet.free()
	await process_frame
	quit()

func compose():
	var art = game.art
	var t = frame/24.0
	var wave = sin(t*TAU*.5)
	sheet.draw_rect(Rect2(0,0,1280,720),Color("0a0d1c"))
	for row in 3:
		var count = [[3,3,3],[5,5,6],[8,9,8]][series][row]
		for column in count:
			var i = row*3+column
			var w = 1280.0/count
			var p = Vector2(w*(column+.5),row*240.0+178)
			var color = [Color("153345"),Color("3c2637"),Color("2e234d")][row]
			for j in 9:
				sheet.draw_circle(p+Vector2.UP*55,109-j*10,Color(color,.18))
			if series==0:
				var item = outfits[i].weapon
				var id = game.fight.moves.PAIRS[item.kind][0]
				var act = id if frame>=21 and frame<39 else ""
				art.hero_preview(sheet,p,Vector2(1,.22*wave).normalized(),t,act=="",act,clampf((frame-21)/18.0,0,1),outfits[i],3.88)
				sheet.draw_string(game.title_font,Vector2(w*column,p.y+42),item.name,HORIZONTAL_ALIGNMENT_CENTER,w,18,game.GOLD)
			else:
				var pool = game.fight.SPIRITS+game.ASPECTS
				var kind = pool[row*5+column] if series==1 else Zoo.PACKS.reduce(func(a,b):return a+b,[])[[0,8,17][row]+column]
				var scale = (1.78 if kind=="fear" else 2.43) if series==1 else 2.95
				sheet.draw_set_transform(p,0,Vector2.ONE*scale)
				var act = "tell" if frame>=12 and frame<30 else ("hit" if frame>=30 and frame<40 else "")
				art.monster(sheet,Vector2.ZERO,kind,Vector2.RIGHT if column<count/2 else Vector2.LEFT,t,true,act,(frame-12)/18.0 if act=="tell" else maxf(0,(frame-30)/10.0),0.0)
				sheet.draw_set_transform(Vector2.ZERO)
				sheet.draw_string(game.title_font,Vector2(w*column,p.y+42),kind.capitalize(),HORIZONTAL_ALIGNMENT_CENTER,w,17,game.WHITE)
