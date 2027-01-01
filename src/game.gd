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
var world = preload("res://src/vision.gd").new()
var lab = preload("res://src/playtest.gd").new()
var options = preload("res://src/options.gd").new()
var scenes = preload("res://src/interludes.gd").new()
var bedside = preload("res://src/bedside.gd").new()
var wards = []
var death_time = 0.0
var office_visited = false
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
	if not testing: options.load_settings()
	controls.change(self)
	if not testing and not OS.has_feature("web"):
		get_tree().auto_accept_quit = false
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	ui_font.base_font = preload("res://assets/fonts/Nunito.ttf")
	ui_font.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"):700}
	title_font.base_font = preload("res://assets/fonts/Cinzel.ttf")
	title_font.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"):800}
	sound.setup(self)
	if not testing: lab.setup(self)
	available = not lab.enabled and FileAccess.file_exists(save_path)
	if not available and not testing and not lab.enabled:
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
	office_visited = false
	var middle = [1,2,3,4]
	middle.shuffle()
	journey = [0]+middle+[0]
	called = false
	confirm_new = false
	travel(0,false)

func lair():
	return below and depth>FLOORS

func spirit_index():
	if lab.enabled and lab.override>=0: return lab.override
	# Two residents of this biome and a visitor from another landscape.
	if depth==6: return ((region+2)%5)*2+(region%2)
	return region*2+clampi(depth-4,0,1)

func cleared(id):
	return id in (aspects if id<5 else wards)

func defeat_spirit(e):
	var id = depth+1
	if id in wards: return
	wards.append(id)
	for enemy in enemies:
		if enemy.get("summoned",false): enemy.hp = 0
	boss = {}
	shots.clear()
	guide_target = -1
	kit.xp += 25
	kit.parts += 2
	fight.heal(self,18)
	sound.play("aspect")
	sound.theme("drift")
	var msg = "Ward broken   ·   "+world.dungeon_names[region]+" is open" if wards.size()==3 else "Spirit essence   ·   %d / 3"%wards.size()
	say(msg+"    +25 XP",GOLD,4.5)
	fx.ring(e.pos,60,GOLD)
	save_game()

func choose_entrances(index):
	return [index,5,6,7] if index not in aspects else []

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
		wards = []
		entrances = choose_entrances(index)
	region = index
	below = underground
	depth = level if below else 0
	land_seed = rng.randi()
	world.legacy_layout = false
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
	if depth>1 and not lair():
		travel(region,true,depth-1)
	elif home:
		floors[Vector2i(region,depth)] = snapshot()
		restore(home)
		if cleared(guide_target): guide_target = -1
		home = {}
		save_game()

# Show the exact place we entered, including the state of the building.
# The last autosave stays at the defeated guardian until the new land exists.
func begin_return():
	# The last pickup and the portal must survive a quit during the story.
	save_game()
	bedside.start(self)

func show_shore():
	if home: restore(home)
	mode = "returning"
	shift_time = 0.0
	chapter = 0
	cam = pos.clamp(world.bounds.position+HALF,world.bounds.end-HALF)
	fx.ring(pos,42,MINT)

func dream_step(dt):
	if mode=="bedside":
		bedside.advance(self,dt)
		return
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
		door.cleared = cleared(door.region)
	fight.queued = ""
	fight.clear_fx()
	kit.bandage_time = 0.0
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
	controls.reset_aim(aim)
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
	var opened = []
	for i in world.props.size():
		var prop = world.props[i]
		health.append(prop.hp)
		if prop.get("opened",false): opened.append(i)
	return {"legacy_layout":world.legacy_layout,"depth":depth,"entrances":entrances.duplicate(),"discovered":discovered.duplicate(),
		"region":region,"below":below,"seed":land_seed,"pos":pos,"hp_props":health,"opened":opened,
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
	world.legacy_layout = data.get("legacy_layout",true)
	world.build(region,below,land_seed,depth,entrances)
	for i in mini(world.props.size(),data.hp_props.size()):
		world.props[i].hp = data.hp_props[i]
	for i in data.opened:
		world.props[i].opened = true
	enemies = data.enemies
	drops = data.drops
	for drop in drops:
		kit.Catalog.refresh_item(drop.item)
	camp = data.camp
	rested = data.rested
	guide_target = data.target
	called = data.called
	boss = {}
	for mob in enemies:
		# Saved encounters keep their remaining health fraction. Backtracking
		# after an aspect must never raise the health of an existing foe.
		var cap = fight.max_health(self,mob.kind,mob.boss,mob.get("summoned",false))
		if mob.max>cap:
			mob.hp *= cap/mob.max
			mob.max = cap
		if mob.boss and mob.hp > 0:
			boss = mob
	reset_scene()

func save_game():
	if testing or lab.enabled or mode in ["dead","dying","won","title","bedside","returning","office","note"]:
		return
	var file = FileAccess.open(save_path+".tmp",FileAccess.WRITE)
	if file:
		file.store_var({"revision":3,"wards":wards,"visit":office_visited,"scene":snapshot(),"floors":floors,"journey":journey,"home":home,"aspects":aspects,"aim":aim,"hp":hp,"kit":kit.pack(),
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
	if lab.enabled: return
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
	hp = minf(data.hp,stats.hp)
	kills = data.kills
	run_time = data.time
	rng.state = data.state
	office_visited = data.get("visit",false)
	wards = data.get("wards",[])
	if data.get("revision",0)<3:
		# Earlier maps cannot be replayed with the new geometry. Keep the
		# traveler's progress, leave the old file intact, and start on safe ground.
		called = false
		var remaining = []
		for visit in journey:
			if visit not in aspects and visit not in remaining: remaining.append(visit)
		journey = aspects.duplicate()+remaining+[0]
		travel(journey[aspects.size()],false)
		say("Your journey continues in a changed landscape.",GOLD,4)
		return
	floors = data.floors
	restore(data.scene)

func finish(win):
	death_time = 0.0
	mode = "won" if win else "dying"
	if not win:
		hp = 0
		pain = 0.5
		fx.burst(pos+Vector2.UP*9,RED,23,64)
	available = false
	if not testing and not lab.enabled and FileAccess.file_exists(save_path):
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
		if camp==null or pos.distance_to(camp)>=34:
			if kit.camps<=0:
				say("No camp kits   ·   Press K to craft one",GOLD)
				return
			kit.camps -= 1
			camp = pos
			hp = stats.hp
			rested = true
			fx.tag(pos,"Rested",MINT)
		action = ""
		act_time = 0
		fight.queued = ""
		sound.play("camp")
	else:
		sound.play("click")
	kit.cancel_bandage(self)
	mode = "camp" if at_camp else "bag"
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
	for prop in nearby:
		if prop.kind!="chest" or prop.opened or prop.pos.distance_to(pos)>33: continue
		if prop.hidden_by>=0 and world.props[prop.hidden_by].hp>0: continue
		if prop.reward and depth+1 not in wards: continue
		if prop.reward and pos.distance_to(world.arena)<16: continue
		return {"type":"chest","prop":prop,"label":"Open treasure chest"}
	if below:
		if lair():
			if (depth+1 in wards and pos.distance_to(world.arena)<35) or pos.distance_to(world.start)<29:
				return {"type":"back","label":"Return to "+world.surface_names[region]}
		elif pos.distance_to(world.arena)<40:
			if region in aspects:
				return {"type":"exit","label":"Return through the dream"}
			if depth<FLOORS:
				return {"type":"down","label":"Descend to floor %d"%(depth+1)}
		if not lair() and pos.distance_to(world.start)<29:
			if region in aspects: return {"type":"exit","label":"Return through the dream"}
			return {"type":"back","label":"Return to the surface" if depth==1 else "Ascend to floor %d"%(depth-1)}
	else:
		for d in world.doors:
			if d.pos.distance_to(pos)<39:
				var label = d.name+"   ·   Enter"
				if d.region<5 and wards.size()<3:
					label = "Mystical ward   ·   %d / 3 spirits"%wards.size()
				elif cleared(d.region): label = d.name+"   ·   Revisit"
				return {"type":"door","index":d.region,"label":label}
	if result:
		return result
	if camp!=null and pos.distance_to(camp)<34:
		return {"type":"rest","label":"Open camp"}
	return {}

func interact():
	kit.cancel_bandage(self)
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
		"chest":
			if kit.bag.size()>=kit.CAPACITY:
				say("Bag full   ·   Make space with B",GOLD)
				return
			var treasure = kit.loot(rng,aspects.size(),true)
			if kit.take(treasure):
				obj.prop.opened = true
				fx.burst(obj.prop.pos,GOLD,30,54)
				sound.play("aspect")
				say(kit.Catalog.TIERS[treasure.tier]+"   ·   "+treasure.name,GOLD,3)
				save_game()
		"rest": open_bag(true)
		"down": travel(region,true,depth+1)
		"back": retreat()
		"exit": begin_return()
		"door":
			if called or obj.index in aspects:
				say("This fear has passed.",GOLD)
			elif obj.index<5 and wards.size()<3:
				say("Defeat the three spirits to break this ward.",GOLD)
				sound.play("fall")
			else:
				travel(region,true,obj.index-1 if obj.index>=5 else 1)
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
	if lab.enabled and lab.input(self,event): return
	if mode=="bedside":
		if event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_SPACE,KEY_ENTER,KEY_KP_ENTER,KEY_ESCAPE]:
			bedside.skip(self)
		return
	if mode in ["returning","revealing","dying"]: return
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
	if mode in ["office","note"]:
		scenes.input(self,key,click)
		return
	if mode=="settings":
		options.input(self,key,event,click)
		return
	if mode in ["camp","bag","craft"]:
		if key==KEY_K:
			if kit.crafting: close_bag()
			else:
				kit.crafting = true
				kit.skills = false
				controls.center(self)
			return
		if key==KEY_C and mode in ["bag","craft"]:
			close_bag()
			open_bag(true)
			return
		if key in [KEY_ESCAPE,KEY_B,KEY_C]:
			close_bag()
			return
		var previous_tab = [kit.skills,kit.crafting]
		var result = kit.handle(event,mouse)
		if previous_tab!=[kit.skills,kit.crafting]: controls.center(self)
		var previous_max = stats.hp
		stats = kit.stats()
		if mode=="camp": hp = clampf(hp+stats.hp-previous_max,1,stats.hp)
		if result=="close":
			close_bag()
		elif result=="bandage":
			close_bag()
			kit.use_bandage(self)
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
	if key in [KEY_Q,KEY_E,KEY_1,KEY_2,KEY_3,KEY_SPACE,KEY_SHIFT] or options.is_control(event) or event is InputEventMouseButton:
		kit.cancel_bandage(self)
	if options.is_control(event):
		fight.special(self,false)
		return
	match key:
		KEY_K:
			kit.cancel_bandage(self)
			kit.open_craft()
			mode = "craft"
		KEY_G:
			if action=="" and not held_attack: kit.use_bandage(self)
			else: say("Stop attacking to bandage.",GOLD)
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
		KEY_Q: fight.special(self,false)
		KEY_E: fight.special(self,true)
		KEY_1: fight.begin(self,"nova")
		KEY_2: fight.begin(self,"whirl")
		KEY_3: fight.begin(self,"blink",ground_target() if pointing else null)
		_:
			if click:
				held_attack = true
				fight.begin(self,"attack")
			elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_RIGHT:
				fight.special(self,true)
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
		if mode in ["play","bag","camp","craft","pause","map","character"] or (mode=="help" and prior!="title"):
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
	if mode=="dying":
		scenes.collapse(self,dt)
	elif mode=="dead":
		death_time += dt
	elif mode=="office":
		scenes.walk_office(self,dt)
	elif mode in ["bedside","returning","revealing"]:
		dream_step(dt)
	elif mode=="play":
		if stun>0:
			stun -= dt
		else:
			tick(dt)
	queue_redraw()

func read_motion():
	return Vector2(int(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT))-int(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT)),int(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN))-int(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP))).normalized()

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
	motion = read_motion()
	if motion!=Vector2.ZERO or action!="" or held_attack or Input.is_key_pressed(KEY_J):
		if kit.bandage_time>0: kit.cancel_bandage(self)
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
	kit.tick(self,dt)
	if not below and not called and pos.distance_squared_to(world.secret)<14*14:
		scenes.enter_office(self)
		return
	fx.update(dt)
	cam = cam.lerp(camera_target(),1.0-exp(-dt*12))
	refresh()
	if save_clock>12:
		save_game()

func _draw():
	if mode=="bedside":
		bedside.draw(self)
		return
	if mode=="lab":
		lab.draw(self)
		controls.draw(self)
		return
	if mode in ["office","note"]:
		scenes.office(self)
		if mode=="note": controls.draw(self)
		return
	if mode=="dying":
		fx.draw_world(self)
		scenes.shadow(self)
		return
	if mode=="settings":
		if prior=="title": ui.cover(self)
		else: fx.draw_world(self)
		options.draw(self)
		controls.draw(self)
		return
	if mode in ["title","won","dead"] or (mode=="help" and prior=="title"):
		ui.cover(self)
	else:
		fx.draw_world(self)
		if mode=="returning" and shift_time<0.32:
			draw_rect(Rect2(Vector2.ZERO,SCREEN),Color(bedside.INK,1.0-smoothstep(0,0.32,shift_time)))
		if mode in ["returning","revealing"]: return
		if mode=="character":
			ui.character(self)
		elif mode in ["camp","bag","craft"]:
			kit.draw(self,mouse,art,age)
		else:
			ui.hud(self)
	if mode=="help": ui.help(self)
	elif mode=="pause": ui.pause(self)
	elif mode=="map": ui.map(self)
	controls.draw(self)
	if mode=="dead" and death_time<0.65:
		draw_rect(Rect2(Vector2.ZERO,SCREEN),Color(0.01,0.005,0.03,1.0-death_time/0.65))
