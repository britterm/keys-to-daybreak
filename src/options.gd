extends RefCounted
const FILE = "user://preferences.cfg"
const NAMES = ["Steady","Balanced","Quick"]
const DEFAULT = MOUSE_BUTTON_MIDDLE
const ROWS = ["Aim response","Crowd control","Effects","Sound"]
var response = 1
var low = OS.has_feature("web")
var binding = -DEFAULT
var waiting = false
var selected = 0
var warning = ""

func load_settings():
	var file = ConfigFile.new()
	if file.load(FILE)==OK:
		response = clampi(file.get_value("input","response",1),0,2)
		low = file.get_value("display","reduced",low)
		binding = file.get_value("input","control",-DEFAULT)
	apply_limit()

func apply_limit():
	Engine.max_fps = 40 if low else 60

func save(g):
	if g.testing: return
	apply_limit()
	var file = ConfigFile.new()
	file.set_value("input","response",response)
	file.set_value("input","control",binding)
	file.set_value("display","reduced",low)
	file.save(FILE)

func label():
	match binding:
		-MOUSE_BUTTON_MIDDLE: return "MMB"
		-MOUSE_BUTTON_XBUTTON1: return "Mouse 4"
		-MOUSE_BUTTON_XBUTTON2: return "Mouse 5"
	return OS.get_keycode_string(binding)

func is_control(event):
	if event is InputEventKey: return event.pressed and not event.echo and event.keycode==binding
	return event is InputEventMouseButton and event.pressed and -event.button_index==binding

func row(i):
	return Rect2(355,216+73*i,570,56)

func input(g,key,event,click):
	if waiting:
		if key==KEY_ESCAPE:
			waiting = false
			warning = ""
			return
		if event is InputEventMouseButton and event.pressed:
			if event.button_index in [MOUSE_BUTTON_MIDDLE,MOUSE_BUTTON_XBUTTON1,MOUSE_BUTTON_XBUTTON2]:
				binding = -event.button_index
			else:
				warning = "Use middle click, a side button or a free key."
				return
		elif key!=KEY_NONE:
			if key in [KEY_W,KEY_A,KEY_S,KEY_D,KEY_UP,KEY_DOWN,KEY_LEFT,KEY_RIGHT,KEY_F,KEY_E,KEY_R,KEY_J,KEY_ESCAPE,KEY_ENTER,KEY_SPACE,KEY_SHIFT,KEY_C,KEY_M,KEY_V,KEY_G,KEY_B,KEY_K,KEY_TAB,KEY_P,KEY_H,KEY_1,KEY_2,KEY_3,KEY_F1,KEY_F11]:
				warning = "That key is in use. Try X or a side mouse button."
				return
			binding = key
		else: return
		waiting = false
		warning = ""
		save(g)
		return
	if key==KEY_ESCAPE or (click and Rect2(508,558,264,50).has_point(g.mouse)):
		g.mode = g.prior
		return
	if key in [KEY_UP,KEY_DOWN]:
		selected = posmod(selected+(1 if key==KEY_DOWN else -1),ROWS.size())
		return
	if click:
		selected = -1
		for i in ROWS.size():
			if row(i).has_point(g.mouse): selected = i
		if selected<0:
			selected = 0
			return
	elif key not in [KEY_ENTER,KEY_SPACE,KEY_LEFT,KEY_RIGHT]: return
	match selected:
		0: response = posmod(response+(-1 if key==KEY_LEFT else 1),3)
		1: waiting = true
		2: low = not low
		3: g.sound.toggle()
	save(g)
	g.sound.play("click")

func draw(g):
	var ui = g.ui
	g.draw_rect(Rect2(Vector2.ZERO,g.SCREEN),Color("070c1cc2"))
	ui.box(g,Rect2(286,80,708,574),Color("101a2a"),g.GOLD,true)
	ui.txt(g,"Settings",286,161,38,g.GOLD,708,true)
	ui.txt(g,"Move gently for small corrections. Flick to turn.",286,193,17,g.WHITE,708)
	var labels = [NAMES[response],("Press a key" if waiting else label()),("Lightweight" if low else "Full"),("Off" if g.sound.muted else "On")]
	for i in ROWS.size():
		var r = row(i)
		var active = i==selected or r.has_point(g.mouse)
		ui.box(g,r,Color("203047") if active else ui.PANEL,g.GOLD if active else ui.EDGE)
		ui.txt(g,ROWS[i],381,r.position.y+35,20,g.WHITE)
		ui.txt(g,labels[i],698,r.position.y+35,18,g.MINT,210)
	var hint = "Lightweight limits frame rate and reduces particles and fog."
	if waiting: hint = "Press a key, middle or side button. Esc cancels."
	if warning!="": hint = warning
	ui.txt(g,hint,286,531,16,ui.MUTED,708)
	ui.button(g,Rect2(508,558,264,50),"Done",true)
