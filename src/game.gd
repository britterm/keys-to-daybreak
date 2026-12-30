extends Node2D

var save_path = "user://dream_2.save"
const FLOORS = 3
const DISSOLVE = preload("res://src/dissolve.gdshader")
const REVEAL_TIME = 1.68
var depth = 0
var discovered = []
var entrances = []
var floors = {}
var shift_time = 0.0
var veil = ColorRect.new()
var old_save = ""
const ASPECTS = ["isolation","failure","loss","judgment","unknown","fear"]
const CAMP_RANGE = 128
const INK = Color("101928")
const GOLD = Color("f4c777")
const MINT = Color("67e2c4")
const WHITE = Color("fff3d6")
const RED = Color("ff796b")
const SCREEN = Vector2(1280,720)
const HALF = Vector2(320,180)
var world = preload("res://world/world.gd").new()
var kit = preload("res://camp/camp.gd").new()
var art = preload("res://art/art.gd").new()
var fx = preload("res://src/effects.gd").new()
var fight = preload("res://src/combat.gd").new()
var ui = preload("res://src/interface.gd").new()
var sound = preload("res://src/sound.gd").new()
var ui_font = FontVariation.new()
var title_font = FontVariation.new()
var rng = RandomNumberGenerator.new()
var controls = preload("res://src/controls.gd").new()
var pointing = false
var mode = "title":
	set(value):
		if mode==value: return
		mode = value
		if is_node_ready(): controls.change(self)
var prior = "title"
var region = 0
var below = false
var land_seed = 0
var aspects = []
var journey = [0,1,2,3,4,0]
var memory = 0.0
var pos = Vector2.ZERO
var aim = Vector2.RIGHT
var look = Vector2.RIGHT
var motion = Vector2.ZERO
var drift = Vector2.ZERO
var cam = Vector2.ZERO
var mouse = SCREEN*0.5
var hp = 100.0
var stats = {}
var age = 0.0
var t = 0.0
var run_time = 0.0
var kills = 0
var shake = 0.0
var stun = 0.0
var invulnerable = 0.0
var pain = 0.0
var action = ""
var act_time = 0.0
var act_len = 1.0
var struck = false
var cooldown = {}
var enemies = []
var drops = []
var shots = []
var camp = null
var rested = false
var boss = {}
var called = false
var home = {}
var nearby = []
var hint = ""
var notice = ""
var note_color = MINT
var note_life = 0.0
var chapter = 0.0
var save_clock = 0.0
var guide_target = -1
var available = false
var confirm_new = false
var combo = 0
var combo_time = 0.0
var testing = false
var closing = false
var held_attack = false

func _ready():
	controls.change(self)
	if not testing and not OS.has_feature("web"):
		get_tree().auto_accept_quit = false
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	ui_font.base_font = preload("res://assets/fonts/Nunito.ttf")
	ui_font.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"):700}
	title_font.base_font = preload("res://assets/fonts/Cinzel.ttf")
	title_font.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"):800}
	sound.setup(self)
	available = FileAccess.file_exists(save_path)
	if not available and not testing:
		find_previous_run()
	veil.name = "DreamWave"
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	veil.size = SCREEN
	veil.material = ShaderMaterial.new()
	veil.material.shader = DISSOLVE
	veil.hide()
	add_child(veil)
	rng.randomize()
	kit.reset()
	stats = kit.stats()
	sound.theme("wayfarer")

func say(line, color = MINT, duration = 2.4):
	notice = line
	note_color = color
	note_life = duration

func find_previous_run():
	if FileAccess.file_exists("user://continued_1"): return
	var old_folder = OS.get_user_data_dir().get_base_dir().path_join("Keys to Daybreak")
	for candidate in ["user://dream_1.save",old_folder.path_join("dream_1.save")]:
		if FileAccess.file_exists(candidate):
			old_save = candidate
			available = true
			return

func fresh():
	aim = Vector2.RIGHT
	rng.randomize()
	kit.reset()
	stats = kit.stats()
	hp = stats.hp
	run_time = 0.0
	kills = 0
	aspects.clear()
	var middle = [1,2,3,4]
	middle.shuffle()
	journey = [0]+middle+[0]
	called = false
	confirm_new = false
	travel(0,false)

func choose_entrances():
	var remaining = []
	for i in 5:
		if i not in aspects: remaining.append(i)
	var result = []
	while remaining and result.size()<2:
		result.append(remaining.pop_at(rng.randi_range(0,remaining.size()-1)))
	return result

func travel(index, underground, level=1):
	if underground:
		if not below:
			home = snapshot()
		else:
			floors[Vector2i(region,depth)] = snapshot()
		var address = Vector2i(index,level)
		if address in floors:
			var going_up = below and level<depth
			restore(floors[address])
			floors.erase(address)
			pos = world.arena if going_up else world.start
			cam = camera_target()
			refresh()
			save_game()
			return
	else:
		home = {}
		floors.clear()
		discovered = []
		entrances = choose_entrances()
	region = index
	below = underground
	depth = level if below else 0
	land_seed = rng.randi()
	world.build(region,below,land_seed,depth,entrances)
	rested = false
	camp = null
	enemies = []
	drops = []
	boss = {}
	guide_target = -1
	pos = world.start
	fight.populate(self)
	reset_scene()
	save_game()

func retreat():
	if depth>1:
		travel(region,true,depth-1)
	elif home:
		floors[Vector2i(region,depth)] = snapshot()
		restore(home)
		home = {}
		save_game()

# Show the exact place we entered, including the state of the building.
# The last autosave stays at the defeated guardian until the new land exists.
func begin_return():
	if home: restore(home)
	mode = "returning"
	shift_time = 0.0
	chapter = 0
	cam = pos.clamp(world.bounds.position+HALF,world.bounds.end-HALF)
	fx.ring(pos,42,MINT)

func dream_step(dt):
	shift_time += dt
	t += dt
	fx.update(dt)
	if mode=="returning" and shift_time>=1.0:
		if DisplayServer.get_name()!="headless":
			var previous = get_viewport().get_texture().get_image()
			veil.material.set_shader_parameter("memory", ImageTexture.create_from_image(previous))
			veil.material.set_shader_parameter("origin", (pos-cam+HALF)/(HALF*2.0))
			veil.material.set_shader_parameter("progress",0.0)
			veil.show()
		travel(journey[aspects.size()],false)
		mode = "revealing"
		shift_time = 0.0
		cam = pos
		sound.play("shift")
	elif mode=="revealing":
		veil.material.set_shader_parameter("progress",minf(1,shift_time/REVEAL_TIME))
		if shift_time>=REVEAL_TIME:
			veil.hide()
			veil.material.set_shader_parameter("memory",null)
			mode = "play"

func reset_scene():
	for door in world.doors:
		door.cleared = door.region in aspects
	fight.queued = ""
	t = 0
	held_attack = false
	shots.clear()
	fx.clear()
	cooldown = {}
	invulnerable = 1
	combo_time = 0
	shake = 0
	stun = 0
	pain = 0
	action = ""
	act_time = 0
	drift = Vector2.ZERO
	controls.clear_stroke()
	look = aim
	memory = 0
	chapter = 3.6
	note_life = 0
	mode = "play"
	cam = camera_target()
	refresh()
	sound.play("door")
	sound.theme("dread" if called or (boss and boss.active) else ("drift" if below else "wayfarer"))

func snapshot():
	var health = []
	for prop in world.props:
		health.append(prop.hp)
	return {"depth":depth,"entrances":entrances.duplicate(),"discovered":discovered.duplicate(),
		"region":region,"below":below,"seed":land_seed,"pos":pos,"hp_props":health,
		"enemies":enemies.duplicate(true),"drops":drops.duplicate(true),"camp":camp,
		"rested":rested,"target":guide_target,"called":called}

func restore(data):
	region = data.region
	below = data.below
	depth = data.depth
	entrances = data.entrances
	discovered = data.discovered
	land_seed = data.seed
	pos = data.pos
	world.build(region,below,land_seed,depth,entrances)
	for i in mini(world.props.size(),data.hp_props.size()):
		world.props[i].hp = data.hp_props[i]
	enemies = data.enemies
	drops = data.drops
	camp = data.camp
	rested = data.rested
	guide_target = data.target
	called = data.called
	boss = {}
	for mob in enemies:
		if mob.boss and mob.hp > 0:
			boss = mob
	reset_scene()

func save_game():
	if testing or mode in ["dead","won","title"]:
		return
	var file = FileAccess.open(save_path+".tmp",FileAccess.WRITE)
	if file:
		file.store_var({"scene":snapshot(),"floors":floors,"journey":journey,"home":home,"aspects":aspects,"aim":aim,"hp":hp,"kit":kit.pack(),
			"kills":kills,"time":run_time,"state":rng.state})
		file.close()
		available = DirAccess.rename_absolute(save_path+".tmp",save_path)==OK
	if not file or not available:
		say("Could not save this dream.",RED)
	elif old_save!="":
		var marker = FileAccess.open("user://continued_1", FileAccess.WRITE)
		if marker: marker.close()
		old_save = ""
	save_clock = 0

func resume_game():
	var file = FileAccess.open(old_save if old_save!="" else save_path,FileAccess.READ)
	if not file:
		return
	var data = file.get_var()
	if not data is Dictionary or not data.has("scene"):
		available = false
		return
	kit.unpack(data.kit)
	aim = data.get("aim",Vector2.RIGHT)
	stats = kit.stats()
	home = data.home
	aspects = data.get("aspects",data.get("keys",[]))
	journey = data.get("journey",journey)
	hp = data.hp
	kills = data.kills
	run_time = data.time
	rng.state = data.state
	if not data.scene.has("depth"):
		# Earlier maps cannot be replayed with the new geometry. Keep the
		# traveler's progress, leave the old file intact, and start on safe ground.
		called = false
		travel(journey[aspects.size()],false)
		say("Your journey continues in a changed landscape.",GOLD,4)
		return
	floors = data.floors
	restore(data.scene)

func finish(win):
	mode = "won" if win else "dead"
	available = false
	if not testing and FileAccess.file_exists(save_path):
		DirAccess.remove_absolute(save_path)
	held_attack = false
	sound.theme("wayfarer" if win else "drift")
	sound.play("aspect" if win else "fall")

func camera_target():
	return pos.clamp(world.bounds.position+HALF,world.bounds.end-HALF)

func refresh():
	if not below:
		for door in world.doors:
			if door.region not in discovered and pos.distance_to(door.pos)<=205:
				discovered.append(door.region)
				say("Discovered  ·  "+door.name, GOLD)
	nearby.clear()
	for obj in world.props:
		if obj.hp > 0 and pos.distance_squared_to(obj.pos) < 350*350:
			nearby.append(obj)
	hint = interactable().get("label","")

func walk(p, delta, radius, solid = true):
	var target = p + delta
	for i in 2:
		var step = p
		step[i] = target[i]
		if world.blocked(step,radius):
			continue
		var valid = true
		if solid:
			for prop in nearby:
				if prop.hp > 0 and step.distance_squared_to(prop.pos) < pow(prop.r+radius,2) and step.distance_squared_to(prop.pos) < p.distance_squared_to(prop.pos):
					valid = false
					break
		if valid:
			p = step
	return p

func safe():
	for e in enemies:
		if e.kind!="hare" and e.hp>0 and (e.pos.distance_to(pos) < CAMP_RANGE or (e.boss and e.active)):
			return false
	for s in shots:
		if s.hostile and s.pos.distance_to(pos)<CAMP_RANGE:
			return false
	return true

func open_bag(at_camp):
	if at_camp:
		if not safe():
			say("Clear nearby threats before making camp.",RED)
			return
		camp = pos
		action = ""
		act_time = 0
		fight.queued = ""
		if not rested:
			hp = stats.hp
			rested = true
			fx.tag(pos,"Rested",MINT)
		sound.play("camp")
	else:
		sound.play("click")
	mode = "camp" if at_camp else "bag"
	held_attack = false
	kit.opened(at_camp)
	save_game()

func close_bag():
	mode = "play"
	hp = minf(hp,stats.hp)
	held_attack = false
	save_game()

func interactable():
	var nearest = 33.0
	var result = {}
	for i in drops.size():
		var item = drops[i]
		var dist = item.pos.distance_to(pos)
		if dist < nearest:
			nearest = dist
			result = {"type":"take","index":i,"label":"Take  ·  "+item.item.name}
	if result and nearest<21 and kit.bag.size()<kit.CAPACITY:
		return result
	if below:
		if pos.distance_to(world.arena)<40:
			if region in aspects:
				return {"type":"exit","label":"Return through the dream"}
			if depth<FLOORS:
				return {"type":"down","label":"Descend to floor %d"%(depth+1)}
		if pos.distance_to(world.start)<29:
			if region in aspects: return {"type":"exit","label":"Return through the dream"}
			return {"type":"back","label":"Return to the surface" if depth==1 else "Ascend to floor %d"%(depth-1)}
	else:
		for d in world.doors:
			if d.pos.distance_to(pos)<39:
				return {"type":"door","index":d.region,"label":d.name+("  ·  Cleared" if d.region in aspects else "  ·  Enter")}
	if result:
		return result
	if camp!=null and pos.distance_to(camp)<34:
		return {"type":"rest","label":"Open camp"}
	return {}

func interact():
	var obj = interactable()
	match obj.get("type",""):
		"take":
			var item = drops[obj.index].item
			if kit.take(item):
				drops.remove_at(obj.index)
				say(item.name+"   ·   In bag",GOLD)
				sound.play("take")
			else:
				say("Bag full. Drop gear with B or salvage at camp.",RED)
		"rest": open_bag(true)
		"down": travel(region,true,depth+1)
		"back": retreat()
		"exit": begin_return()
		"door":
			if called or obj.index in aspects:
				say("This fear has passed.",GOLD)
			else:
				travel(obj.index,true)
		_: say("Move closer to an item or doorway.")

func summon():
	if below or aspects.size()<5 or called:
		say("Conquer five aspects, then call Fear on the surface.",GOLD)
		return
	called = true
	var place = pos
	for i in 24:
		var v = pos + Vector2.from_angle(i*TAU/24)*145
		if not world.blocked(v,15):
			place = v
			break
	boss = fight.spawn(self,"fear",place)
	boss.active = true
	sound.theme("dread")
	sound.play("fall")
	say("FEAR   ·   Stand your ground",RED,3)
	save_game()

func ground_target():
	return mouse*0.5-fx.offset

func _input(event):
	if mode in ["returning","revealing"]: return
	if event is InputEventMouseMotion:
		controls.move(self,event)
		return
	if mode=="play" and event is InputEventKey and event.keycode==KEY_TAB:
		if not event.echo and pointing!=event.pressed:
			pointing = event.pressed
			held_attack = false
			controls.center(self)
		get_viewport().set_input_as_handled()
		return
	var key = event.keycode if event is InputEventKey and event.pressed and not event.echo else KEY_NONE
	var click = event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed
	if event is InputEventMouseButton and not event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		held_attack = false
	if key==KEY_F11:
		var full = DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_FULLSCREEN
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if full else DisplayServer.WINDOW_MODE_FULLSCREEN)
		return
	if mode in ["camp","bag"]:
		if key==KEY_C and mode=="bag":
			close_bag()
			open_bag(true)
			return
		if key in [KEY_ESCAPE,KEY_B,KEY_C]:
			close_bag()
			return
		var previous_tab = kit.skills
		var result = kit.handle(event,mouse)
		if previous_tab!=kit.skills: controls.center(self)
		var previous_max = stats.hp
		stats = kit.stats()
		if mode=="camp": hp = clampf(hp+stats.hp-previous_max,1,stats.hp)
		if result=="close":
			close_bag()
		elif result=="drop":
			drops.append({"item":kit.dropped,"pos":pos+Vector2(0,6)})
			sound.play("take")
		elif result!="":
			sound.play("take" if result=="buy" else "click")
		return
	if key==KEY_NONE and not click and not (event is InputEventMouseButton and event.pressed):
		return
	if key==KEY_M and mode in ["title","pause","won","dead"]:
		sound.toggle()
		return
	if mode!="play":
		ui.input(self,key,click)
		return
	if click and pointing:
		ui.click_hud(self)
		return
	if click: controls.capture(self)
	match key:
		KEY_C: open_bag(true)
		KEY_B: open_bag(false)
		KEY_ESCAPE,KEY_P:
			mode = "pause"
			save_game()
		KEY_H,KEY_F1:
			prior = "play"
			mode = "help"
		KEY_M: mode="map"
		KEY_V: mode="character"
		KEY_F: interact()
		KEY_R: summon()
		KEY_SPACE,KEY_SHIFT: fight.begin(self,"dash")
		KEY_Q: fight.begin(self,"sweep")
		KEY_E: fight.begin(self,"slam")
		KEY_1: fight.begin(self,"nova")
		KEY_2: fight.begin(self,"whirl")
		KEY_3: fight.begin(self,"blink",ground_target() if pointing else null)
		_:
			if click:
				held_attack = true
				fight.begin(self,"attack")
			elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_RIGHT:
				fight.begin(self,"dash")
	if mode!="play":
		held_attack = false

func _exit_tree():
	if not testing: Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	sound.stop()

func _notification(what):
	if what==NOTIFICATION_WM_CLOSE_REQUEST and not testing and not closing:
		closing = true
		set_process(false)
		set_process_input(false)
		# While the old world is being shown the last safe checkpoint is the portal.
		if mode in ["play","bag","camp","pause","map","character"] or (mode=="help" and prior!="title"):
			save_game()
		sound.stop()
		# Let the audio mixer release active playback before tearing down the scene.
		await get_tree().create_timer(0.12).timeout
		get_tree().quit()
		return
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT and mode=="play" and not testing:
		mode = "pause"
		held_attack = false
		save_game()

func _process(delta):
	var dt = minf(delta,0.042)
	age += dt
	controls.update(self)
	sound.update(dt)
	if mode in ["returning","revealing"]:
		dream_step(dt)
	elif mode=="play":
		if stun>0:
			stun -= dt
		else:
			tick(dt)
	queue_redraw()

func tick(dt):
	t += dt
	run_time += dt
	save_clock += dt
	note_life -= dt
	chapter -= dt
	memory -= dt
	combo_time -= dt
	shake = maxf(0,shake-dt*22)
	pain = maxf(0,pain-dt*2.7)
	invulnerable -= dt
	for prop in nearby:
		if prop.get("shake",0)>0: prop.shake = maxf(0,prop.shake-dt)
	for a in cooldown:
		cooldown[a] -= dt
	motion = Vector2(int(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT))-int(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT)),int(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN))-int(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP))).normalized()
	if action not in ["dash","blink"]:
		look = aim
	if not pointing and (held_attack or Input.is_key_pressed(KEY_J)):
		fight.begin(self,"attack")
	var speed = 121*stats.speed
	if action=="dash":
		pos = walk(pos,look*425*dt,6)
		fx.trail(pos,look,MINT)
	elif action!="blink":
		var move = motion*speed*(0.67 if action!="" and action!="whirl" else 1.0)
		pos = walk(pos,(move+drift)*dt,6)
		if motion.length()>0 and int(t*12)!=int((t-dt)*12):
			fx.burst(pos,Color("d6bd88"),2,14)
	drift = drift.move_toward(Vector2.ZERO,dt*710)
	fight.tick(self,dt)
	if mode!="play":
		return
	fx.update(dt)
	cam = cam.lerp(camera_target(),1.0-exp(-dt*12))
	refresh()
	if save_clock>12:
		save_game()

func _draw():
	if mode in ["title","won","dead"] or (mode=="help" and prior=="title"):
		ui.cover(self)
	else:
		fx.draw_world(self)
		if mode in ["returning","revealing"]: return
		if mode=="character":
			ui.character(self)
		elif mode in ["camp","bag"]:
			kit.draw(self,mouse,art,age)
		else:
			ui.hud(self)
	if mode=="help": ui.help(self)
	elif mode=="pause": ui.pause(self)
	elif mode=="map": ui.map(self)
	controls.draw(self)
