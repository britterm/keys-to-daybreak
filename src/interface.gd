extends RefCounted
const Aspects = preload("res://src/aspects.gd")
const NIGHT = preload("res://assets/night.png")
const DAY = preload("res://assets/day.png")
const Glyph = preload("res://camp/glyphs.gd")
const INK = Color("101928")
const GOLD = Color("f4c777")
const MINT = Color("67e2c4")
const WHITE = Color("fff3d6")
const MUTED = Color("acc2cf")
const EDGE = Color("896b46")
const PANEL = Color("101928ee")
const ACTIONS = ["dash","sweep","slam","nova","whirl","blink"]
const HOTKEYS = ["Space","Q","E","1","2","3"]
const NAMES = ["Dash","Sweep","Slam","Nova","Whirl","Blink"]
const EMBLEMS = ["dash","whirl","might","nova","whirl","blink"]
const TINTS = [MINT,Color("8cc8ff"),Color("ff9961"),Color("96eeff"),GOLD,Color("d799ff")]
const MENU = Rect2(90,378,322,58)
const PAUSE = Rect2(472,247,336,49)
const SOUND = Rect2(1136,650,119,43)
const CLOSE = Rect2(1024,100,53,42)
const PROFILE = Rect2(986,16,276,43)
const MAP = Rect2(986,59,276,44)
const CHART = Rect2(224,198,486,346)
const PACK = Rect2(1092,644,166,55)
const REST = Rect2(22,644,166,55)
var journal = Aspects.new()
var _map_texture:Texture2D
var _map_seed = null

func character(g):
	journal.draw(g,self)

func txt(g,s,x,y,size=17,col=WHITE,w=-1,title=false):
	var f = g.title_font if title else g.ui_font
	var align = HORIZONTAL_ALIGNMENT_CENTER if w>0 else HORIZONTAL_ALIGNMENT_LEFT
	g.draw_string(f,Vector2(x,y),s,align,w,size,col)

func diamond(g,p,r,col):
	g.draw_colored_polygon(PackedVector2Array([p+Vector2.UP*r,p+Vector2.RIGHT*r,p+Vector2.DOWN*r,p+Vector2.LEFT*r]),col)

func box(g,r,fill=PANEL,edge=EDGE,ornate=false):
	g.draw_rect(r.grow(2),Color("070e1bd9"))
	g.draw_rect(r,fill)
	g.draw_rect(r,edge,false,1.5)
	if ornate:
		for x in [r.position.x,r.end.x]:
			for y in [r.position.y,r.end.y]:
				var p = Vector2(x,y)
				var dir = (r.get_center()-p).sign()
				g.draw_line(p,p+Vector2(dir.x*18,0),GOLD,2)
				g.draw_line(p,p+Vector2(0,dir.y*13),GOLD,2)
				diamond(g,p,4.5,GOLD)

func button(g,r,label,primary=false):
	var hover = r.has_point(g.mouse)
	var bg = Color("ffde90") if hover else GOLD
	box(g,r,bg if primary else (Color("26394d") if hover else PANEL),WHITE if hover else (Color("ffedb1") if primary else EDGE),primary)
	txt(g,label,r.position.x,r.get_center().y+7,20,INK if primary else (GOLD if hover else WHITE),r.size.x)
	if primary:
		for side in [-1,1]: diamond(g,r.get_center()+Vector2((r.size.x/2-24)*side,0),5,INK)

func menu_options(g):
	match g.mode:
		"dead","won": return ["Dream again","Return to title"]
		"pause": return ["Resume","Field guide","Sound   ·   "+("Off" if g.sound.muted else "On"),"Save & return to title"]
	if g.confirm_new: return ["Start over","Keep my dream"]
	return ["Continue","New dream","Field guide"] if g.available else ["Begin dream","Field guide"]

func menu_rect(g,i):
	var r = PAUSE if g.mode=="pause" else MENU
	r.position.y += (63 if g.mode=="pause" else 73)*i
	return r

func input(g,key,click):
	if g.mode=="character":
		journal.handle(g,key,click)
		return
	if g.mode=="help":
		if key in [KEY_ESCAPE,KEY_H,KEY_ENTER,KEY_F1] or click and CLOSE.has_point(g.mouse): g.mode = g.prior
		return
	if g.mode=="map":
		if key in [KEY_ESCAPE,KEY_ENTER,KEY_M,KEY_V] or click and CLOSE.has_point(g.mouse):
			g.mode = "character" if key==KEY_V else "play"
			return
		if click and not g.below:
			for d in g.world.doors:
				var i = d.region
				if i not in g.discovered or i in g.aspects: continue
				if row(i).has_point(g.mouse) or _chart_point(g,d.pos).distance_to(g.mouse)<17:
					g.guide_target = -1 if g.guide_target==i else i
					g.mode = "play"
					g.sound.play("click")
					break
		return
	if key==KEY_ESCAPE:
		if g.mode=="pause": g.mode="play"
		g.confirm_new = false
		return
	if click and SOUND.has_point(g.mouse) and g.mode!="pause":
		g.sound.toggle()
		return
	var labels = menu_options(g)
	for i in labels.size():
		if (click and menu_rect(g,i).has_point(g.mouse)) or (i==0 and key in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]):
			g.sound.play("click")
			match labels[i]:
				"Continue": g.resume_game()
				"Resume": g.mode = "play"
				"New dream":
					g.confirm_new = true
					g.controls.center(g)
				"Keep my dream":
					g.confirm_new = false
					g.controls.center(g)
				"Begin dream","Start over","Dream again": g.fresh()
				"Return to title","Save & return to title":
					if g.mode=="pause": g.save_game()
					g.mode = "title"
					g.sound.theme("wayfarer")
				"Field guide":
					g.prior = g.mode
					g.mode = "help"
				_: g.sound.toggle()
			return

func cover(g):
	var won = g.mode=="won"
	g.draw_texture_rect(DAY if won else NIGHT,Rect2(Vector2.ZERO,g.SCREEN),false)
	for i in 60:
		g.draw_rect(Rect2(i*13,0,13,720),Color("070d22",0.25*(1-smoothstep(20,60,i))))
	if g.mode=="dead": g.draw_rect(Rect2(Vector2.ZERO,g.SCREEN),Color("26092293"))
	for i in range(78):
		var x = fposmod(i*137+sin(g.age*0.42+i)*13,1280)
		var y = fposmod(i*77-g.age*(5+i%5),720)
		var pulse = maxf(0,sin(i+g.age*1.2))
		var p = Vector2(x,y).round()
		g.draw_circle(p,4,Color(GOLD,pulse*0.14))
		g.draw_rect(Rect2(p,Vector2(2,2)),Color(WHITE,pulse))
	if g.mode in ["won","dead"]:
		txt(g,"M O R N I N G" if won else "N I G H T F A L L",92,159,18,GOLD)
		txt(g,"Awake at last" if won else "Lost to sleep",86,231,53,WHITE,-1,true)
		txt(g,"Sunlight on your face. A long, easy breath." if won else "The dream closes around you once more.",92,278,20)
		txt(g,"You feel lighter than you have in years." if won else "Next time, the paths will be different.",92,308,20)
		txt(g,"%d aspects     /     %d foes     /     %02d:%02d"%[g.aspects.size(),g.kills,int(g.run_time/60),int(g.run_time)%60],92,348,17,MINT)
	else:
		for x in [93,375]:
			g.draw_line(Vector2(x,142),Vector2(x+83,142),EDGE,2)
			diamond(g,Vector2(x if x==93 else x+83,142),5,GOLD)
		txt(g,"Aspects",178,159,43,GOLD,195,true)
		g.draw_string_outline(g.title_font,Vector2(84,250),"of Fear",HORIZONTAL_ALIGNMENT_LEFT,-1,92,8,Color("09142d"))
		txt(g,"of Fear",84,250,92,WHITE,-1,true)
		txt(g,"What follows you into the dark?",92,303,22,WHITE)
		if g.confirm_new: txt(g,"Starting over will erase your current run.",92,349,18,g.RED)
	var labels = menu_options(g)
	for i in labels.size():
		button(g,menu_rect(g,i),labels[i],i==0)
	button(g,SOUND,"Sound "+("off" if g.sound.muted else "on"))

func pause(g):
	g.draw_rect(Rect2(Vector2.ZERO,g.SCREEN),Color("070c1caa"))
	box(g,Rect2(417,151,446,407),INK,EDGE,true)
	txt(g,"Dream paused",417,216,32,GOLD,446,true)
	var labels = menu_options(g)
	for i in labels.size(): button(g,menu_rect(g,i),labels[i],i==0)
	txt(g,"Esc  Resume     ·     F11  Fullscreen",417,525,16,MUTED,446)

func backdrop(g,title):
	g.draw_rect(Rect2(Vector2.ZERO,g.SCREEN),Color("060c1dcc"))
	box(g,Rect2(185,80,910,560),INK,EDGE,true)
	txt(g,title,226,139,31,GOLD,-1,true)
	button(g,CLOSE,"×")
	g.draw_line(Vector2(226,163),Vector2(1055,163),EDGE,1.0)

func help(g):
	backdrop(g,"Field guide")
	var info = [
		["WASD","Run through the dream"],["Mouse","Move to turn. Hold click to attack."],
		["Space","Dash through attacks"],["Q  /  E","Sweep a pack together, then Slam"],
		["1  /  2  /  3","Frost Nova, Whirl, Blink"],["F","Pick up gear or use a doorway"],
		["B","Inspect your bag or drop an item"],["C","Camp when the area is clear"],
		["M","Map and discovered entrances"],["V","Character and conquered aspects"],
		["Hold Tab","Use HUD or aim Blink with 3"],["Esc","Pause and save"]]
	for i in info.size():
		txt(g,info[i][0],229,192+i*34,17,MINT)
		txt(g,info[i][1],336,192+i*34,17)
	var story = [
		["The dream",["Look for fireflies among the ruins. Each","dungeon hides an aspect on its third floor.","Conquer all five, then press R outdoors","to summon Fear."]],
		["Camp",["Find gear on fallen foes. Salvage spare items,","improve your gear and train with XP at camp.","A bow and a fire staff are in your starting bag."]],
		["Combos",["Freeze, then Whirl or Slam to shatter.","Fire and frost make steam. Follow lightning","with a piercing hit for a surge of damage."]]]
	var y = 205
	for entry in story:
		txt(g,entry[0],671,y,20,GOLD,-1,true)
		y += 27
		for line in entry[1]:
			txt(g,line,671,y,16)
			y += 23
		y += 21
	txt(g,"Your run saves automatically. Death ends the dream.",229,612,16,MUTED)

func row(i): return Rect2(739,196+72*i,317,61)

func _known(g,index):
	if g.below: return g.region==index
	if index not in g.discovered: return false
	for d in g.world.doors:
		if d.region==index: return true
	return false

func _chart_point(g,p):
	return CHART.position+Vector2(11,11)+p*(CHART.size-Vector2(22,22))/g.world.bounds.size

func _terrain(g):
	# Cache the chart when first opened. A larger dream may contain 6000+ tiles.
	if _map_seed==g.land_seed and _map_texture: return _map_texture
	_map_seed = g.land_seed
	var w = g.world
	var span = Vector2i(w.bounds.size/w.TILE)
	var image = Image.create_empty(span.x,span.y,false,Image.FORMAT_RGBA8)
	var dark = Color("192d3b") if not g.below else Color("0b1422")
	var land = [Color("345755"),Color("795540"),Color("444466"),Color("536777"),Color("71556a")][g.region]
	if g.below: land = Color("353448").lerp(Aspects.HUES[g.region],0.2)
	image.fill(dark)
	for y in span.y:
		for x in span.x:
			var p = (Vector2(x,y)+Vector2.ONE*0.5)*w.TILE
			if not w.blocked(p,0):
				var light = 0.016*sin(x*0.53+y*0.9)+0.018*cos(x*4.28-y*2.73)
				if w.blocked(p+Vector2.UP*w.TILE,0): light += 0.1
				elif w.blocked(p+Vector2.DOWN*w.TILE,0): light -= 0.12
				image.set_pixel(x,y,land.lightened(light))
			elif not g.below and w.blocked(p+Vector2.DOWN*w.TILE,0) and (x*33+y*47)%7==0:
				image.set_pixel(x,y,dark.lightened(0.09))
	if not g.below:
		for obj in w.props:
			if obj.kind!="tree": continue
			var at = Vector2i(obj.pos/w.TILE)
			image.set_pixelv(at,land.darkened(0.26))
			if at.y>0:
				image.set_pixelv(at+Vector2i.UP,land.lightened(0.085))
	_map_texture = ImageTexture.create_from_image(image)
	return _map_texture

func map(g):
	backdrop(g,"The dream atlas")
	var w = g.world
	box(g,CHART,Color("192d3b"))
	g.draw_texture_rect(_terrain(g),CHART.grow(-11),false)
	if g.below:
		for i in range(1,w.route.size()):
			g.draw_line(_chart_point(g,w.route[i-1]),_chart_point(g,w.route[i]),Color("b8956b"),3)
		diamond(g,_chart_point(g,w.arena),10,GOLD)
		diamond(g,_chart_point(g,w.start),11,MINT)
	else:
		for ruin in w.ruins:
			var at = _chart_point(g,ruin)
			g.draw_rect(Rect2(at-Vector2.ONE*4,Vector2.ONE*8),Color("acc2cfaa"),false,2)
		for d in w.doors:
			if d.region not in g.discovered: continue
			var at = _chart_point(g,d.pos)
			g.draw_circle(at,15,INK)
			if d.region==g.guide_target or at.distance_to(g.mouse)<17: g.draw_arc(at,16,0,TAU,24,GOLD,2)
			Aspects.sigil(g,at,d.region)
		if g.called and g.boss:
			diamond(g,_chart_point(g,g.boss.pos),9,g.RED)
	var player = _chart_point(g,g.pos)
	g.draw_circle(player,8,INK)
	g.draw_circle(player,5,g.WHITE)
	for i in 5:
		var r = row(i)
		var seen = _known(g,i)
		var conquered = i in g.aspects
		var can_track = seen and not g.below and not conquered
		var tracking = seen and (g.guide_target==i or g.below)
		var hover = can_track and r.has_point(g.mouse)
		box(g,r,Color("22384a") if hover else PANEL,GOLD if tracking or hover else (EDGE if conquered else Color("394759")))
		Aspects.sigil(g,r.position+Vector2(24,31),i,2,seen or conquered)
		var label = w.dungeon_names[i] if seen or conquered else g.ASPECTS[i].capitalize()
		txt(g,label,r.position.x+49,r.position.y+25,18,WHITE if seen or conquered else MUTED)
		var description = "Unexplored"
		if conquered:
			description = g.ASPECTS[i].capitalize()+"   ·   Conquered"
		elif seen:
			description = g.ASPECTS[i].capitalize()+"   ·   Weak to "+g.fight.FOES[g.ASPECTS[i]][3]
		txt(g,description,r.position.x+49,r.position.y+46,14,MINT if conquered else (GOLD if seen else MUTED))
	if g.below:
		txt(g,"Floor %d of %d   /   %s"%[g.depth,g.FLOORS,w.floor_name],225,578,18,GOLD)
		txt(g,"White marks you. Green leads back. Gold leads onward.",225,606,16,MUTED)
	else:
		var hint = "Search for fireflies. Hollow squares mark ruins."
		if g.aspects.size()==5: hint = "Stand against Fear." if g.called else "Press R to summon Fear."
		elif g.guide_target>=0: hint = "Select the marked dungeon again to stop tracking."
		elif g.discovered: hint = "Select a discovered dungeon to track it."
		txt(g,w.surface_names[g.region],225,578,18,GOLD)
		txt(g,hint,225,606,16,MUTED)
	txt(g,"V   Character      /      M   Close map",776,587,17,MUTED)

func target(g):
	var w = g.world
	if g.called and g.boss: return [g.boss.pos,"Fear"]
	if g.below:
		if g.depth==g.FLOORS and g.region in g.aspects: return [w.arena,"Return gate"]
		if g.boss and g.boss.active: return [g.boss.pos,g.boss.kind.capitalize()]
		var best = INF
		var index = 0
		for i in range(w.route.size()-1):
			var p = Geometry2D.get_closest_point_to_segment(g.pos,w.route[i],w.route[i+1])
			var dist = p.distance_to(g.pos)
			if dist<best:
				index = i+1
				best = dist
		if index<w.route.size()-1 and w.route[index].distance_to(g.pos)<55: index += 1
		var objective = g.ASPECTS[g.region].capitalize() if g.depth==g.FLOORS else "Descent"
		return [w.route[index],"Floor %d  ·  %s"%[g.depth,objective]]
	if g.aspects.size()==5: return [g.pos,"R   Summon Fear"]
	var best = INF
	var choice = [g.pos,"Explore"]
	for d in w.doors:
		if d.region in g.aspects: continue
		if g.guide_target==d.region and d.region in g.discovered: return [d.pos,d.name]
		if d.pos.distance_to(g.pos)<best:
			best = d.pos.distance_to(g.pos)
			if d.region in g.discovered:
				choice = [d.pos,d.name]
			else:
				var direction = snappedf((d.pos-g.pos).angle(),PI/4)
				choice = [g.pos+Vector2.from_angle(direction)*120,"Distant glow"]
	return choice

func click_hud(g):
	if PACK.has_point(g.mouse): g.open_bag(false)
	elif REST.has_point(g.mouse): g.open_bag(true)
	elif PROFILE.has_point(g.mouse): g.mode = "character"
	elif MAP.has_point(g.mouse): g.mode = "map"
	else: return false
	g.held_attack = false
	return true

func hud(g):
	if g.pain>0: g.draw_rect(Rect2(Vector2.ZERO,g.SCREEN),Color("ff3927",g.pain*0.17))
	box(g,Rect2(18,16,261,82))
	Glyph.draw(g,"vigor",Vector2(48,41),Color("ff7369"))
	g.draw_rect(Rect2(71,31,191,20),Color("4a283c"))
	var bar = 191*clampf(g.hp/g.stats.hp,0,1)
	g.draw_rect(Rect2(71,31,bar,20),Color("b93e4e"))
	g.draw_rect(Rect2(71,31,bar,3),Color("ff9074"))
	txt(g,"%d / %d"%[ceili(g.hp),int(g.stats.hp)],71,47,15,WHITE,191)
	Glyph.draw(g,"xp",Vector2(48,74),MINT)
	txt(g,str(g.kit.xp)+" XP",69,80,17,MINT)
	Glyph.draw(g,"parts",Vector2(173,74),GOLD)
	txt(g,str(g.kit.parts),194,80,17,GOLD)
	box(g,PROFILE,PANEL,GOLD if PROFILE.has_point(g.mouse) else EDGE)
	box(g,MAP,PANEL,GOLD if MAP.has_point(g.mouse) else EDGE)
	for i in 5:
		Aspects.sigil(g,Vector2(1008+30*i,37),i,2,i in g.aspects)
	txt(g,"V   Character",1152,43,16,MINT)
	txt(g,"M   Map",1190,86,15,MINT)
	var goal = target(g)
	var dir = g.pos.direction_to(goal[0])
	var point = Vector2(1008,81)
	if dir.length()>0.01:
		g.draw_colored_polygon(PackedVector2Array([point+dir*10,point-dir*8-dir.orthogonal()*7,point-dir*4,point-dir*8+dir.orthogonal()*7]),GOLD)
	txt(g,goal[1],1028,87,15,GOLD)
	if g.boss and g.boss.active:
		box(g,Rect2(412,16,456,60))
		var info = g.fight.FOES[g.boss.kind]
		txt(g,g.boss.kind.capitalize(),432,44,21,GOLD,-1,true)
		txt(g,"Weak to "+info[3]+"   /   Resists "+info[4],588,43,15)
		g.draw_rect(Rect2(430,55,420,8),Color("4a283c"))
		g.draw_rect(Rect2(430,55,420*g.boss.hp/g.boss.max,8),g.RED)
	elif g.chapter>0:
		var region_name = g.world.dungeon_names[g.region] if g.below else g.world.surface_names[g.region]
		banner(g,region_name,44,GOLD,24,true)
		if g.below:
			banner(g,"Floor %d of %d   /   %s"%[g.depth,g.FLOORS,g.world.floor_name],92,WHITE,16)
		elif g.run_time<4:
			banner(g,"You wake alone. Follow the glow of the fireflies.",92,WHITE,16)
	if g.memory>0:
		box(g,Rect2(365,17,550,92),PANEL,GOLD,true)
		var aspect = g.region
		Aspects.sigil(g,Vector2(407,62+sin(g.t*4)*4),aspect,4)
		txt(g,g.ASPECTS[aspect].capitalize()+" conquered",452,54,21,GOLD,-1,true)
		txt(g,"+%d XP"%g.fight.ASPECT_XP,816,53,17,MINT)
		txt(g,Aspects.MEMORIES[aspect],452,85,16)
	if g.note_life>0: banner(g,g.notice,137 if g.chapter>0 or g.memory>0 else 110,g.note_color,17)
	if g.combo_time>0 and g.combo>=3: banner(g,"%d  in a row"%g.combo,173,GOLD,16)
	if g.pointing:
		var text = "Click a panel   /   Release Tab to aim"
		if g.kit.ranks.get("blink",0)>0: text = "3   Blink to ring   /   Click a panel   /   Release Tab to aim"
		banner(g,text,574,g.MINT,16)
	elif g.hint!="": banner(g,"F     "+g.hint,574,GOLD,18)
	elif g.below and g.depth==g.FLOORS and g.region in g.aspects: banner(g,"Follow the compass to the golden gate.",574,WHITE,16)
	elif g.run_time<18 and not g.below:
		banner(g,"WASD   Run    /    Mouse   Turn    /    Hold click   Attack    /    Tab   Cursor    /    F   Interact    /    H   Guide",574,WHITE,16)
	elif g.aspects.size()==5 and not g.below and not g.called: banner(g,"R    Summon Fear",574,GOLD,18)
	for r in [REST,PACK]:
		box(g,r,PANEL,GOLD if r.has_point(g.mouse) else EDGE)
		Glyph.draw(g,"flame" if r==REST else "bag",r.position+Vector2(27,28),GOLD)
		txt(g,"C    Camp" if r==REST else "B    Bag  %d/15"%g.kit.bag.size(),r.position.x+52,r.position.y+34,17)
	var total = 4
	for a in ["nova","whirl","blink"]:
		if g.kit.ranks.get(a,0)>0: total += 1
	var left = 640-total*42+3
	box(g,Rect2(left,626,78,76))
	g.art.icon(g,Vector2(left+39,655),g.kit.gear.weapon,2.0)
	txt(g,"Attack",left,692,14,WHITE,78)
	left += 84
	for i in ACTIONS.size():
		var id = ACTIONS[i]
		if i>=3 and g.kit.ranks.get(id,0)==0: continue
		var r = Rect2(left,626,78,76)
		var remaining = g.cooldown.get(id,0)
		box(g,r,PANEL,EDGE if remaining>0 else TINTS[i].darkened(0.23))
		Glyph.draw(g,EMBLEMS[i],Vector2(left+39,651),TINTS[i])
		if remaining>0:
			g.draw_rect(r.grow(-2),Color("0b1028bc"))
			txt(g,"%.1f"%remaining,left,659,20,WHITE,78)
		txt(g,HOTKEYS[i],left,677,13,GOLD,78)
		txt(g,NAMES[i],left,695,15,WHITE,78)
		left += 84

func banner(g,message,y,col,size,title=false):
	var font = g.title_font if title else g.ui_font
	var width = ceilf(font.get_string_size(message,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x)+40
	var x = roundf(640-width/2)
	box(g,Rect2(x,y-10-size*0.5,width,size+20),PANEL,EDGE)
	txt(g,message,x,y+size*0.35,size,col,width,title)
