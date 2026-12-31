extends RefCounted
const FILE = "user://preferences.cfg"
const NAMES = ["Low","Medium","High"]
const RADII = ["Short","Medium","Long"]
const DEFAULT = MOUSE_BUTTON_MIDDLE
const ROWS = ["Aim sensitivity","Crowd control","Aim radius","Aim assist","Effects","Sound"]
const HINTS = [
	"Mouse travel sets your aim. Moving faster won't change the sensitivity.",
	"Bind the crowd control attack to a key or a mouse button.",
	"A longer radius gives you finer control. A shorter one makes turns faster.",
	"Gently corrects attacks toward nearby targets on release.",
	"Lightweight limits frame rate and reduces particles and fog.",
	"Turn music and sound effects on or off."
]
const DONE = Rect2(508,600,264,50)
var response = 1
var radius = 1
var assist = true
var low = OS.has_feature("web")
var binding = -DEFAULT
var waiting = false
var selected = 0
var keyboard_mouse = Vector2.INF
var warning = ""

func load_settings():
	var file = ConfigFile.new()
	if file.load(FILE)==OK:
		response = clampi(file.get_value("input","response",1),0,2)
		radius = clampi(file.get_value("input","radius",1),0,2)
		assist = file.get_value("input","assist",true)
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
	file.set_value("input","radius",radius)
	file.set_value("input","assist",assist)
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
	# The centered menu cursor sits between the rows on entry.
	return Rect2(355,184+62*i,570,50)

func hovered(mouse):
	for i in ROWS.size():
		if row(i).has_point(mouse): return i
	return -1

func focused(mouse):
	if not waiting and mouse!=keyboard_mouse:
		var index = hovered(mouse)
		if index>=0: return index
	return selected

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
	if key==KEY_ESCAPE or (click and DONE.has_point(g.mouse)):
		g.mode = g.prior
		return
	if key in [KEY_UP,KEY_DOWN]:
		selected = posmod(focused(g.mouse)+(1 if key==KEY_DOWN else -1),ROWS.size())
		keyboard_mouse = g.mouse
		return
	var step = -1 if key==KEY_LEFT else 1
	if click:
		var index = hovered(g.mouse)
		if index<0: return
		selected = index
		if g.mouse.x>=688 and g.mouse.x<740: step = -1
	elif key in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE,KEY_LEFT,KEY_RIGHT]:
		selected = focused(g.mouse)
		keyboard_mouse = g.mouse
	else: return
	match selected:
		0: response = posmod(response+step,NAMES.size())
		1: waiting = true
		2: radius = posmod(radius+step,RADII.size())
		3: assist = not assist
		4: low = not low
		5: g.sound.toggle()
	save(g)
	g.sound.play("click")

func draw(g):
	var ui = g.ui
	g.draw_rect(Rect2(Vector2.ZERO,g.SCREEN),Color("070c1cc2"))
	ui.box(g,Rect2(286,46,708,634),Color("101a2a"),g.GOLD,true)
	ui.txt(g,"Settings",286,122,38,g.GOLD,708,true)
	ui.txt(g,"Move the mouse to steer the reticle. Stop to hold your aim.",286,157,17,g.WHITE,708)
	var labels = [NAMES[response],("Press a key" if waiting else label()),RADII[radius],
		("On" if assist else "Off"),("Lightweight" if low else "Full"),("Off" if g.sound.muted else "On")]
	var focus = focused(g.mouse)
	for i in ROWS.size():
		var r = row(i)
		var active = i==focus
		ui.box(g,r,Color("203047") if active else ui.PANEL,g.GOLD if active else ui.EDGE)
		var baseline = r.get_center().y+7
		ui.txt(g,ROWS[i],381,baseline,20,g.WHITE)
		ui.txt(g,labels[i],698,baseline,18,g.MINT,210)
		if i!=1:
			ui.txt(g,"<",710,baseline,18,ui.MUTED)
			ui.txt(g,">",885,baseline,18,ui.MUTED)
	var hint = HINTS[focus]
	if waiting: hint = "Press a key, middle or side button. Esc cancels."
	if warning!="": hint = warning
	ui.txt(g,hint,286,580,16,ui.MUTED,708)
	ui.button(g,DONE,"Done",true)
