extends RefCounted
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
const MAP = Rect2(1026,16,236,82)
const PACK = Rect2(1092,644,166,55)
const REST = Rect2(22,644,166,55)
const MEMORIES = [
	"Even here, I can hear someone calling me home.",
	"I fell a hundred times before I learned to walk.",
	"What I loved is still a part of me.",
	"The voice that judged me was my own.",
	"I can take the next step without seeing the road."
]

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

func key_icon(g,p,scale_factor,col,index):
	var s = scale_factor
	var a = p+Vector2.UP*5*s
	if index%2==0:
		diamond(g,a,7*s,col)
		diamond(g,a,4*s,INK)
	else:
		g.draw_arc(a,5*s,0,TAU,12,col,2.6*s)
	g.draw_line(p,p+Vector2(0,11)*s,col,s*2.7)
	g.draw_line(p+Vector2(0,6)*s,p+Vector2(5,6)*s,col,s*2.5)
	g.draw_line(p+Vector2(0,10)*s,p+Vector2(4,10)*s,col,s*2.2)
	if index>=2:
		g.draw_circle(a,1.5*s,col)
	if index>=4:
		g.draw_line(a-Vector2(9,0)*s,a+Vector2(9,0)*s,col,s*1.4)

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
	if g.mode=="help":
		if key in [KEY_ESCAPE,KEY_H,KEY_ENTER,KEY_F1] or click and CLOSE.has_point(g.mouse): g.mode = g.prior
		return
	if g.mode=="map":
		if key in [KEY_ESCAPE,KEY_ENTER,KEY_M] or click and CLOSE.has_point(g.mouse):
			g.mode = "play"
		if click and not g.below:
			for i in 5:
				if row(i).has_point(g.mouse) and i not in g.keys:
					g.guide_target = i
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
				"New dream": g.confirm_new = true
				"Keep my dream": g.confirm_new = false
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
		txt(g,"Sunlight on your face. A long, easy breath." if won else "The paths will shift. The keys will scatter.",92,278,20)
		txt(g,"You feel lighter than you have in years." if won else "In another dream, you can face them again.",92,308,20)
		txt(g,"%d keys     /     %d foes     /     %02d:%02d"%[g.keys.size(),g.kills,int(g.run_time/60),int(g.run_time)%60],92,348,17,MINT)
	else:
		for x in [88,389]:
			g.draw_line(Vector2(x,153),Vector2(x+125,153),EDGE,2)
			diamond(g,Vector2(x if x==88 else x+125,153),5,GOLD)
		txt(g,"Keys to",228,167,34,GOLD,146,true)
		g.draw_string_outline(g.title_font,Vector2(84,253),"Daybreak",HORIZONTAL_ALIGNMENT_LEFT,-1,81,8,Color("09142d"))
		txt(g,"Daybreak",84,253,81,WHITE,-1,true)
		txt(g,"Five keys. One way out of the nightmare.",92,303,21,WHITE)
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
		["WASD","Run through the dream"],["Mouse","Aim and hold left click to attack"],
		["Space","Dash through attacks"],["Q  /  E","Sweep a pack together, then Slam"],
		["1  /  2  /  3","Frost Nova, Whirl, Blink"],["F","Pick up gear or use a doorway"],
		["B","Inspect your bag or drop an item"],["C","Camp when the area is clear"],
		["M","Map and keys"],["Esc","Pause and save"]]
	for i in info.size():
		txt(g,info[i][0],229,205+i*39,17,MINT)
		txt(g,info[i][1],336,205+i*39,17)
	var story = [
		["The dream",["You wake alone. Seek five golden doorways.","Defeat a fear below each one and take its key.","Return through the light in the final room.","With five keys, press R outdoors to call Fear."]],
		["Camp",["Rest once per area. Equip gear, salvage spare","items and train with XP as often as you like.","A bow and a fire staff are already in your bag."]],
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

func map(g):
	backdrop(g,"The dream atlas")
	var w = g.world
	var area = Rect2(224,198,486,346)
	box(g,area,Color("192d3b"))
	var factor = (area.size-Vector2(22,22))/w.bounds.size
	var origin = area.position+Vector2(11,11)
	var coords = func(p): return p*factor+origin
	for y in range(0,int(w.bounds.size.y),24):
		for x in range(0,int(w.bounds.size.x),24):
			var pt = Vector2(x,y)
			if not w.blocked(pt+Vector2(12,12),0):
				g.draw_rect(Rect2(coords.call(pt),Vector2(24,24)*factor+Vector2.ONE),Color("444052") if g.below else Color("26534f"))
	if g.below:
		for i in range(1,w.route.size()):
			g.draw_line(coords.call(w.route[i-1]),coords.call(w.route[i]),Color("b8956b"),3)
		diamond(g,coords.call(w.arena),10,GOLD)
		diamond(g,coords.call(w.start),7,MINT)
	else:
		for d in w.doors:
			var at = coords.call(d.pos)
			g.draw_line(coords.call(w.start),at,Color("b99c73"),2)
			g.draw_circle(at,15,INK)
			txt(g,str(d.region+1),at.x-12,at.y+6,17,MINT if d.cleared else GOLD,24)
	var player = coords.call(g.pos)
	g.draw_circle(player,9,INK)
	g.draw_circle(player,6,g.WHITE)
	for i in 5:
		var r = row(i)
		var col = MINT if i in g.keys else GOLD
		box(g,r,Color("22384a") if r.has_point(g.mouse) else PANEL,col if g.guide_target==i or g.below and i==g.region else EDGE)
		key_icon(g,r.position+Vector2(24,31),1.1,col,i)
		txt(g,str(i+1)+"   "+w.dungeon_names[i],r.position.x+49,r.position.y+25,18)
		txt(g,g.ASPECTS[i].capitalize()+("   ·   Cleared" if i in g.keys else "   ·   Weak to "+g.fight.FOES[g.ASPECTS[i]][3]),r.position.x+49,r.position.y+46,14,col)
	txt(g,"White marks your position. Gold marks the gate." if g.below else "Select a dungeon to track its entrance.",225,587,18,MINT)
	txt(g,"M   Close map",921,587,17,MUTED)

func target(g):
	var w = g.world
	if g.called: return [g.boss.pos,"Fear"]
	if g.below:
		if g.region in g.keys: return [w.arena,"Return gate"]
		var best = INF
		var index = 0
		for i in range(w.route.size()-1):
			var p = Geometry2D.get_closest_point_to_segment(g.pos,w.route[i],w.route[i+1])
			var dist = p.distance_to(g.pos)
			if dist<best:
				index = i+1
				best = dist
		if index<w.route.size()-1 and w.route[index].distance_to(g.pos)<55: index += 1
		return [w.route[index],g.ASPECTS[g.region].capitalize()]
	if g.keys.size()==5: return [g.pos,"R   Summon Fear"]
	var best = INF
	var choice = [g.pos,""]
	for d in w.doors:
		if d.cleared: continue
		if g.guide_target==d.region: return [d.pos,d.name]
		if d.pos.distance_to(g.pos)<best:
			best = d.pos.distance_to(g.pos)
			choice = [d.pos,d.name]
	return choice

func click_hud(g):
	if PACK.has_point(g.mouse): g.open_bag(false)
	elif REST.has_point(g.mouse): g.open_bag(true)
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
	box(g,MAP)
	for i in 5:
		key_icon(g,Vector2(1050+29*i,40),1.0,GOLD if i in g.keys else Color("607587"),i)
	txt(g,"M   Map",1190,46,15,MINT)
	var goal = target(g)
	var dir = g.pos.direction_to(goal[0])
	var point = Vector2(1052,76)
	if dir.length()>0.01:
		g.draw_colored_polygon(PackedVector2Array([point+dir*10,point-dir*8-dir.orthogonal()*7,point-dir*4,point-dir*8+dir.orthogonal()*7]),GOLD)
	txt(g,goal[1],1074,82,16,GOLD)
	if g.boss and g.boss.active:
		box(g,Rect2(412,16,456,60))
		var info = g.fight.FOES[g.boss.kind]
		txt(g,g.boss.kind.capitalize(),432,44,21,GOLD,-1,true)
		txt(g,"Weak to "+info[3]+"   /   Resists "+info[4],588,43,15)
		g.draw_rect(Rect2(430,55,420,8),Color("4a283c"))
		g.draw_rect(Rect2(430,55,420*g.boss.hp/g.boss.max,8),g.RED)
	elif g.chapter>0:
		var name = g.world.dungeon_names[g.region] if g.below else g.world.surface_names[g.region]
		banner(g,name,44,GOLD,24,true)
		if g.run_time<4 and not g.below:
			banner(g,"You wake alone. Five keys will open the way home.",92,WHITE,16)
	if g.memory>0:
		box(g,Rect2(365,17,550,92),PANEL,GOLD,true)
		var aspect = g.region
		key_icon(g,Vector2(407,62+sin(g.t*4)*4),1.85,GOLD,aspect)
		txt(g,"Key of "+g.ASPECTS[aspect].capitalize(),452,54,24,GOLD,-1,true)
		txt(g,"+220 XP",816,53,17,MINT)
		txt(g,MEMORIES[aspect],452,85,16)
	if g.note_life>0: banner(g,g.notice,137 if g.chapter>0 or g.memory>0 else 110,g.note_color,17)
	if g.combo_time>0 and g.combo>=3: banner(g,"%d  in a row"%g.combo,173,GOLD,16)
	if g.hint!="": banner(g,"F     "+g.hint,574,GOLD,18)
	elif g.below and g.region in g.keys: banner(g,"Follow the compass to the golden gate.",574,WHITE,16)
	elif g.run_time<18 and not g.below:
		banner(g,"WASD   Run      /      Hold click   Attack      /      F   Interact      /      H   Guide",574,WHITE,16)
	elif g.keys.size()==5 and not g.below and not g.called: banner(g,"R    Summon Fear",574,GOLD,18)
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
