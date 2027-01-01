extends RefCounted
## Portraits and journal for the five conquered fears. All five animated spirits
## are the same actors seen in the arena, shown against miniature landscapes.
const Catalog = preload("res://camp/catalog.gd")
const Vignette = preload("res://camp/vignette.gd")
const Glyph = preload("res://camp/glyphs.gd")
const HUES = [Color("83d8ff"),Color("ffc777"),Color("7df3ce"),Color("ff8761"),Color("c49afa")]
const INK = Color("101928")
const PALE = Color("fff3d6")
const MINT = Color("67e2c4")
const GOLD = Color("f4c777")
const DULL = Color("9badc3")
const SLATE = Color("38485f")
const CLOSE = Rect2(1105,48,100,46)
const MEMORIES = [
	"Even here, I can hear someone calling me home.",
	"I fell a hundred times before I learned to walk.",
	"What I loved is still a part of me.",
	"The voice that judged me was my own.",
	"I can take the next step without seeing the road."
]
const WHISPERS = [
	"I called into the dark. For a moment, the echo sounded like a friend.",
	"Every stone I set in place was back at my feet by morning.",
	"I know the shape of that empty chair better than my own face.",
	"All those eyes in the rafters. Which one of them saw me fall?",
	"The sound of my footsteps ends a few paces ahead of me."
]
# Lantern, fractured crown, moth, scales, watching eye.
const SIGILS = [
	[".....x.....","....x.x....","...xxxxx...","..xxxxxxx..","...x...x...","...x.*.x...","...x***x...","...x.*.x...","..xxxxxxx..","...xxxxx...",".....x....."],
	[".....x.....","....xxx....","x....x....x","xx..x.x..xx","xxx.x..xxxx","xxxx..xxxxx",".xxxx..xxx.",".xx.x.x.xx.",".xxx.xxxxx.","...........",".xxxxxxxxx."],
	["...x...x...","x...x.x...x","xxx..x..xxx","xxxx.x.xxxx","x.*xx*xx*.x",".xxxx*xxxx.","...xx*xx...",".xxx.x.xxx.",".x*..x..*x.","..x.....x..","...x...x..."],
	[".....*.....",".....x.....",".xxxxxxxxx.",".x...x...x.","x.x..x..x.x","x.x..x..x.x","xxx..x..xxx",".*...x...*.",".....x.....","....xxx....","..xxxxxxx.."],
	[".....x.....","..x.....x..","....xxx....","..xx...xx..",".x..x*x..x.","x..x***x..x",".x..x*x..x.","..xx...xx..","....xxx....","..x.....x..",".....x....."]
]
var _portrait:Texture2D
var _landscapes = []
var _selected = -1
var _fixed_mouse = Vector2(640,360)

static func sigil(g,p,index,px=2,active=true):
	var tint = HUES[index] if active else Color("667791")
	var origin = (p-Vector2.ONE*px*5.5).round()
	for y in 11:
		var line = SIGILS[index][y]
		for x in 11:
			if line[x]!=".":
				var col = tint.lightened(0.55) if line[x]=="*" and active else tint
				g.draw_rect(Rect2(origin+Vector2(x,y)*px,Vector2.ONE*px),col)

func _view(i):
	return Rect2(399+i*164,175,152,254)

func _default(g):
	if _selected>=0: return _selected
	if g.below: return g.region
	return g.aspects.back() if g.aspects else 0

func handle(g,key,click):
	if key in [KEY_V,KEY_ESCAPE,KEY_ENTER,KEY_M] or click and CLOSE.has_point(g.mouse):
		g.mode = "map" if key==KEY_M else "play"
		_fixed_mouse = g.SCREEN/2
		_selected = -1
		return
	if key in [KEY_LEFT,KEY_RIGHT]:
		_selected = posmod(_focus(g)+(1 if key==KEY_RIGHT else -1),5)
		_fixed_mouse = g.mouse
	elif key in [KEY_1,KEY_2,KEY_3,KEY_4,KEY_5]:
		_selected = key-KEY_1
		_fixed_mouse = g.mouse
	elif click:
		for i in 5:
			if _view(i).has_point(g.mouse):
				_selected = i
				g.sound.play("click")
				return

func _focus(g):
	if g.mouse!=_fixed_mouse:
		_fixed_mouse = Vector2.INF
		for i in 5:
			if _view(i).has_point(g.mouse): return i
	return _default(g)

func _scene(index):
	var image = Image.create_empty(75,90,false,Image.FORMAT_RGBA8)
	var tint = HUES[index]
	var backdrop = Color("131832")
	var rng = RandomNumberGenerator.new()
	rng.seed = index+488
	for y in 90:
		for x in 75:
			var d = Vector2(x-37,y-51).length()
			var glow = maxf(0,1-d/63)
			var c = backdrop.lerp(tint,0.64*glow*glow+0.12*glow)
			if absf(d-31)<0.5 or absf(d-28)<0.5: c = c.lerp(tint,0.18)
			image.set_pixel(x,y,c)
	for j in 52:
		image.set_pixel(rng.randi_range(0,74),rng.randi_range(0,74),backdrop.lerp(tint,rng.randf_range(0.23,0.63)))
	for layer in 3:
		var base = 52+layer*12
		var dark = Color("11162a").lerp(tint,0.19-layer*0.085)
		for x in 75:
			var v = 3*sin(x*0.21+layer*5.0)+2*cos(x*0.46)
			var high = int(base+v+3*rng.randf()-0.52*absf(x-37))
			image.fill_rect(Rect2i(x,high,1,90-high),dark)
		for n in 8:
			var tx = rng.randi_range(0,22) if n%2 else rng.randi_range(52,74)
			var hi = rng.randi_range(9,28)
			var ty = base-hi
			var lit = dark.lerp(tint,0.22)
			match index:
				0:
					# Distant watchtowers with just one lit window.
					image.fill_rect(Rect2i(tx-2,ty,5,hi),dark)
					image.fill_rect(Rect2i(tx-3,ty,7,2),lit)
					image.fill_rect(Rect2i(tx,ty+5,1,2),lit)
				1:
					# Broken arches and columns.
					image.fill_rect(Rect2i(tx-2,ty,5,hi),dark)
					image.fill_rect(Rect2i(tx-3,ty,7,2),dark)
					image.fill_rect(Rect2i(tx+2,ty+2,1,hi-2),lit)
					image.fill_rect(Rect2i(tx-3,ty,7,1),lit)
				2:
					image.fill_rect(Rect2i(tx-1,ty,2,hi),dark)
					for q in 5:
						var w = roundi(sqrt(1.0-pow((q-4)*0.25,2))*8)
						image.fill_rect(Rect2i(tx-w,ty+q,1+2*w,1),lit if q==4 else dark)
					image.fill_rect(Rect2i(tx-1,ty+1,2,2),lit)
				3,4:
					for q in hi:
						var w = mini(4,int(q/2.0))
						var xx = tx+roundi(q*0.37)*(1 if tx>37 else -1)
						image.fill_rect(Rect2i(xx-w,ty+q,w*2+1,1),dark)
						image.fill_rect(Rect2i(xx,ty+q,1+w,1),lit if index==4 else dark)
	for y in range(75,90):
		var t = (y-75)/15.0
		image.fill_rect(Rect2i(0,y,75,1),Color("0e1424").lerp(tint,0.15*(1-t)))
		for j in 3:
			image.fill_rect(Rect2i(rng.randi_range(0,69),y,rng.randi_range(1,6),1),Color("0f1221").lerp(tint,rng.randf_range(0.04,0.25)*(1-t)))
	return ImageTexture.create_from_image(image)

func _card(g,ui,i,selected):
	var r = _view(i)
	var p = r.position
	var c = r.get_center()
	var won = i in g.aspects
	var tint = HUES[i]
	var rim = GOLD if selected else (tint if won else SLATE)
	ui.box(g,r,INK.lerp(tint,0.115 if won else 0.04),rim,selected)
	g.draw_texture_rect(_landscapes[i],Rect2(p+Vector2.ONE*6,Vector2(140,174)),false)
	for j in 10:
		var v = fposmod(g.age*0.24+j*0.787,1.0)
		var spot = p+Vector2(12+fposmod(j*31+sin(j+v*7)*6,128),156-v*122)
		g.draw_rect(Rect2(spot.round(),Vector2(2,3)),Color(tint,sin(v*PI)*0.86))
	g.draw_set_transform(Vector2(c.x,p.y+149),0,Vector2.ONE*2)
	g.art.monster(g,Vector2.ZERO,g.ASPECTS[i],Vector2.RIGHT,g.age+2.7*i,false,"",0,0)
	g.draw_set_transform(Vector2.ZERO)
	if not won:
		g.draw_rect(Rect2(p+Vector2.ONE*6,Vector2(140,174)),Color("090e21",0.18 if selected else 0.35))
	g.draw_line(p+Vector2(2,180),p+Vector2(150,180),rim,1)
	g.draw_circle(Vector2(c.x,p.y+180),18,INK)
	g.draw_arc(Vector2(c.x,p.y+180),17,0,TAU,24,rim,1.5)
	sigil(g,Vector2(c.x,p.y+180),i,2,won or selected)
	ui.txt(g,g.ASPECTS[i].capitalize(),p.x,p.y+219,18,PALE if won or selected else DULL,r.size.x,true)
	ui.txt(g,"Conquered" if won else "Unconquered",p.x,p.y+243,15,MINT if won else DULL,r.size.x)
	if won:
		var pt = p+Vector2(132,20)
		g.draw_circle(pt,11,INK)
		g.draw_arc(pt,11,0,TAU,24,MINT,1.4)
		g.draw_polyline(PackedVector2Array([pt+Vector2(-5,0),pt+Vector2(-1,4),pt+Vector2(6,-4)]),MINT,2)
	else:
		ui.txt(g,str(i+1),p.x+12,p.y+24,14,DULL)

func _traveler(g,ui):
	var gear = g.kit.gear
	var weapon = gear.weapon
	ui.box(g,Rect2(70,132,305,470),Color("132033"),SLATE)
	if not _portrait: _portrait = Vignette.render()
	g.draw_texture_rect_region(_portrait,Rect2(72,134,301,240),Rect2(0,0,169,135))
	for j in 12:
		var v = fposmod(g.age*0.2+0.62*j,1.0)
		var px = round(112+fposmod(46*j+sin(6*v+j)*7,221))
		g.draw_rect(Rect2(px,350-v*150,3,3),Color(GOLD,sin(v*PI)))
	g.art.hero_preview(g,Vector2(214,357),Vector2(1,0.27),g.age,false,"",0,gear,5.0)
	ui.txt(g,weapon.name+("  +%d"%weapon.level if weapon.level else ""),70,399,19,PALE,305)
	var hint = ""
	for i in 9:
		var slot = Catalog.SLOTS[i]
		var r = Rect2(79+i*32,411,30,32)
		var item = gear.get(slot,{"kind":"ring" if i in [6,7] else slot,"empty":true})
		var hover = r.has_point(g.mouse)
		g.draw_rect(r,Color("080f1d"))
		g.draw_rect(r,GOLD if hover else SLATE,false,1)
		g.art.icon(g,r.get_center(),item,1.0)
		if hover:
			hint = Catalog.SLOT_NAMES[i]+"   /   "+item.get("name","Empty")
			if item.get("level",0)>0: hint += "  +%d"%item.level
	var s = g.stats
	var values = ["%d/%d"%[ceili(g.hp),s.hp],"%d%%"%roundi(s.armor*100),"%d%%"%roundi(s.speed*100),String.num(weapon.damage*s.power,2),"%d%%"%roundi(s.crit*100),"%d%%"%roundi(s.haste*100)]
	var labels = ["Health","Armor","Speed","Damage","Critical","Haste"]
	g.draw_line(Vector2(222,466),Vector2(222,583),SLATE)
	for i in 6:
		var x = 87 if i<3 else 236
		var y = 486+i%3*43
		ui.txt(g,labels[i],x,y,15,DULL)
		var value = values[i]
		ui.txt(g,value,x+122-g.ui_font.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x,y,16,PALE)
	return hint

func draw(g,ui):
	if _landscapes.is_empty():
		for i in 5: _landscapes.append(_scene(i))
	g.draw_rect(Rect2(0,0,1280,720),Color("060c1dcc"))
	ui.box(g,Rect2(40,24,1200,672),INK,Color("a68052"),true)
	ui.txt(g,"Traveler",70,85,33,PALE,-1,true)
	Glyph.draw(g,"xp",Vector2(412,74),MINT)
	ui.txt(g,"%d XP"%g.kit.xp,434,81,19,MINT)
	Glyph.draw(g,"parts",Vector2(560,74),GOLD)
	ui.txt(g,"%d parts"%g.kit.parts,582,81,19,GOLD)
	ui.txt(g,"%d foes defeated   /   %02d:%02d"%[g.kills,int(g.run_time/60),int(g.run_time)%60],766,81,18,DULL)
	ui.button(g,CLOSE,"Esc   ×")
	g.draw_line(Vector2(70,111),Vector2(1208,111),SLATE,2)
	var hint = _traveler(g,ui)
	ui.txt(g,"Aspects of Fear",399,151,24,GOLD,-1,true)
	ui.txt(g,"%d / 5 conquered"%g.aspects.size(),1060,150,18,MINT)
	var focus = _focus(g)
	for i in 5: _card(g,ui,i,i==focus)
	var color = HUES[focus]
	var won = focus in g.aspects
	ui.box(g,Rect2(399,454,808,148),INK.lerp(color,0.06),SLATE)
	sigil(g,Vector2(457,518),focus,5)
	ui.txt(g,g.world.dungeon_names[focus],516,491,20,color,-1,true)
	ui.txt(g,"“"+(MEMORIES[focus] if won else WHISPERS[focus])+"”",516,529,18,PALE)
	var foe = g.fight.FOES[g.ASPECTS[focus]]
	var stat = "Weak to "+foe[3]+"     /     Resists "+foe[4]+"     /     Floor "+str(g.FLOORS)
	if won:
		var order = g.aspects.find(focus)+1
		stat = "Conquered "+["first","second","third","fourth","fifth"][order-1]
		if g.aspects.size()==5 and not g.called:
			stat += "     /     Press R on the surface to summon Fear."
	ui.txt(g,stat,516,573,17,MINT if won else DULL)
	g.draw_line(Vector2(70,626),Vector2(1208,626),SLATE,2)
	ui.txt(g,hint if hint else "Select a portrait to examine an aspect.",70,666,17,PALE if hint else DULL)
	ui.txt(g,"1–5   Select aspect       /       V   Return",878,666,17,GOLD)
