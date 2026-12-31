extends RefCounted
## Disposable runs. Nothing loaded from or saved to the player's run.
const C = preload("res://camp/catalog.gd")
const LEVELS = ["Overworld","Miniboss arena","The Well Below","Root Cellar","The Fox Den","Floor 1","Floor 2","Floor 3","Aspect arena","Fear"]
const DEPTHS = [0,4,4,5,6,1,2,3,3,0]
const RANKS = ["Common","Fine +1","Rare +3","Relic +3"]
const LAUNCH = Rect2(732,564,407,66)
const AGAIN = Rect2(504,563,195,67)
const PREVIEW = Rect2(387,67,242,45)
const OPEN = Rect2(24,177,233,47)
var biome = 4
var level = 1
var guardian = 8
var family = 2
var line = 0
var quality = 2
var stage = 3
var seed_value = 1400
var enabled = false
var override = -1

func setup(g):
	enabled = "--playtest" in OS.get_cmdline_user_args()
	if OS.has_feature("web"):
		var window = JavaScriptBridge.get_interface("window")
		var query = str(window.location.search).trim_prefix("?")
		enabled = "debug=true" in query.split("&")
	if enabled:
		g.available = false
		g.old_save = ""
		g.mode = "lab"

func weapon():
	var kind = C.WEAPONS[family]
	var item = C.weapon(kind,quality,"fire") if line==0 else C.variant(kind,quality,line-1)
	item.level = [0,1,3,3][quality]
	item.damage = C.damage(item)
	return item

func launch(g):
	g.kit.reset()
	g.kit.gear.weapon = weapon()
	g.kit.camps = 4
	g.kit.bandages = 6
	g.kit.xp = stage*225
	g.kit.parts = stage*5
	for slot in C.GARMENTS:
		g.kit.gear[slot] = C.garment(slot,1 if stage>=2 else 0,mini(stage,2))
	if stage>0:
		g.kit.ranks = {"might":stage,"vigor":stage,"dash":stage,"nova":1,"whirl":1,"blink":1}
	g.stats = g.kit.stats()
	g.hp = g.stats.hp
	g.rng.seed = seed_value
	g.action = ""
	g.aim = Vector2.RIGHT
	g.run_time = 0
	g.kills = 0
	g.office_visited = false
	g.called = false
	g.aspects = []
	g.journey = []
	for region in 5:
		if region!=biome: g.journey.append(region)
	g.journey.insert(stage,biome)
	g.journey.append(0)
	g.aspects = g.journey.slice(0,5 if level==9 else stage)
	g.travel(biome,false)
	if level==9:
		g.summon()
	elif level!=0:
		var depth = DEPTHS[level]
		var id = depth+1 if depth>3 else biome
		if depth<=3: g.wards = [5,6,7]
		else: override = guardian
		for door in g.world.doors:
			if door.region==id: g.pos = door.pos
		g.refresh()
		g.travel(biome,true,depth)
		override = -1
		if level in [1,8]:
			var arena = g.world.arena
			g.pos = arena.move_toward(g.world.route[-2],121)
			g.cam = g.camera_target()
			g.aim = g.pos.direction_to(arena)
			g.controls.reset_aim(g.aim)
			g.look = g.aim
			g.refresh()
	g.say("Playtest    /    F2   Select level",g.MINT,2.5)

func area(group,index):
	match group:
		0: return Rect2(138+202*index,149,194,48)
		1,2: return Rect2(138+(group-1)*514+243*(index%2),245+44*(index/2),234,37)
		_: return Rect2(138+252*index,503,241,42)

func preview(g):
	# Use the normal portal path, including the original clearing and wave.
	var selected_level = level
	level = 8
	launch(g)
	level = selected_level
	g.aspects.append(biome)
	g.boss = {}
	g.enemies.clear()
	g.pos = g.world.arena
	g.cam = g.camera_target()
	g.begin_return()

func input(g,event):
	if not enabled: return false
	var key = event.keycode if event is InputEventKey and event.pressed and not event.echo else KEY_NONE
	var click = event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT
	if key==KEY_F2 or (click and g.mode=="pause" and OPEN.has_point(g.mouse)):
		g.bedside.stop(g)
		g.veil.hide()
		g.veil.material.set_shader_parameter("memory",null)
		g.mode = "lab"
		g.sound.theme("wayfarer")
		return true
	if g.mode!="lab": return false
	if event is InputEventMouseMotion: return false
	if key==KEY_R or (click and PREVIEW.has_point(g.mouse)):
		preview(g)
		return true
	if key in [KEY_ENTER,KEY_KP_ENTER] or (click and LAUNCH.has_point(g.mouse)):
		launch(g)
		return true
	if key==KEY_N or (click and AGAIN.has_point(g.mouse)): seed_value = randi_range(1000,9999)
	if not click: return true
	for group in 4:
		for i in [5,10,10,4][group]:
			if not area(group,i).has_point(g.mouse): continue
			if group==0:
				biome = i
				guardian = i*2
			elif group==1: level = i
			elif group==2:
				guardian = i
				if level not in [1,2,3,4]: level = 1
			else:
				var delta = -1 if g.mouse.x<area(group,i).position.x+46 else 1
				match i:
					0: family = posmod(family+delta,C.WEAPONS.size())
					1: line = posmod(line+delta,4)
					2: quality = posmod(quality+delta,4)
					3: stage = posmod(stage+delta,5)
			g.sound.play("click")
			return true
	return true

func choice(g,r,label,selected=false):
	var lit = r.has_point(g.mouse)
	g.ui.box(g,r,Color("284251") if selected or lit else g.ui.PANEL,g.GOLD if selected else (g.MINT if lit else g.ui.EDGE))
	g.ui.txt(g,label,r.position.x,r.get_center().y+6,17,g.GOLD if selected else g.WHITE,r.size.x)

func draw(g):
	var u = g.ui
	g.draw_texture_rect(u.NIGHT,Rect2(Vector2.ZERO,g.SCREEN),false)
	g.draw_rect(Rect2(Vector2.ZERO,g.SCREEN),Color("08082288"))
	u.box(g,Rect2(91,43,1098,632),Color("101929fa"),g.GOLD,true)
	u.txt(g,"Playtest",137,104,36,g.GOLD,-1,true)
	choice(g,PREVIEW,"R    /    Preview dream")
	u.txt(g,"F2   Change level     /     Normal saves are disabled",700,99,18,g.MINT)
	u.txt(g,"Landscape",139,136,17,u.MUTED)
	u.txt(g,"Starting equipment and difficulty",139,489,17,u.MUTED)
	for i in 5: choice(g,area(0,i),g.world.surface_names[i],i==biome)
	u.txt(g,"Destination",139,231,20,g.GOLD,-1,true)
	u.txt(g,"Miniboss",653,231,20,g.GOLD,-1,true)
	for i in 10:
		choice(g,area(1,i),LEVELS[i],level==i)
		choice(g,area(2,i),g.fight.SPIRITS[i].capitalize(),i==guardian and level in [1,2,3,4])
	var family_name = C.BASE[C.WEAPONS[family]][2]
	var labels = [family_name,"Classic" if not line else "Variant "+str(line),RANKS[quality],"Prior aspects   "+str(stage)]
	for i in 4:
		var r = area(3,i)
		choice(g,r,labels[i])
		u.txt(g,"<",r.position.x+21,r.position.y+26,19,g.MINT)
		u.txt(g,">",r.end.x-34,r.position.y+26,19,g.MINT)
	g.art.icon(g,Vector2(165,599),weapon(),2.3)
	u.txt(g,weapon().name,204,595,19,g.WHITE)
	u.txt(g,"World seed    /    "+str(seed_value),204,620,16,u.MUTED)
	choice(g,AGAIN,"N   New seed")
	u.button(g,LAUNCH,"Enter   /   Start playtest",true)
