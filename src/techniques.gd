extends RefCounted

# Each pair has one spender and one setup. The mint mark on enemies is shared
# with the original Sweep -> Slam pair and is consumed on the first heavy hit.
const RECHARGE_SCALE = 1.12
const PAIRS = {
	"sword":["slam","sweep"],"axe":["cleave","hook"],"hammer":["quake","tremor"],
	"spear":["skewer","trip"],"bow":["longshot","wildfire"],"crossbow":["fuse_bolt","net"],
	"gun":["cannon","blast"],"staff":["cataclysm","gravity"],"blade":["spellwave","seal"]}
# Animation length, recharge, contact fraction.
const TIMES = {
	"cleave":[0.49,3.25,0.46],"hook":[0.36,3.0,0.43],
	"quake":[0.58,4.0,0.55],"tremor":[0.39,3.75,0.4],
	"skewer":[0.39,2.9,0.43],"trip":[0.34,3.0,0.42],
	"longshot":[0.46,2.9,0.54],"wildfire":[0.36,4.5,0.44],
	"fuse_bolt":[0.47,3.65,0.36],"net":[0.39,4.2,0.32],
	"cannon":[0.55,3.8,0.42],"blast":[0.38,3.5,0.26],
	"cataclysm":[0.55,4.0,0.55],"gravity":[0.46,5.4,0.39],
	"spellwave":[0.42,3.4,0.46],"seal":[0.35,3.9,0.41]}
const SWORD_DELAYS = {"sweep":2.7,"slam":3.3}

static func cooldown(id:String, reduction:float) -> float:
	var base = SWORD_DELAYS[id] if SWORD_DELAYS.has(id) else TIMES[id][1]
	return base*RECHARGE_SCALE*(1.0-reduction)

const CONTROL = ["hook","tremor","trip","wildfire","net","blast","gravity","seal"]
const FINISH = {"cleave":"Rend","quake":"Crush","skewer":"Impale","longshot":"Snipe",
	"fuse_bolt":"Rupture","cannon":"Split","cataclysm":"Collapse","spellwave":"Unseal"}
const EXPLODE = {"fuse_bolt":47,"net":62,"cannon":40,"cataclysm":60}
const VOID = Color("a181ff")
var well = {}
var meshes = []

func clear():
	well = {}
	meshes.clear()

func control(g,e,id):
	e.bunch = 2.15
	if not e.boss: e.wind = 0.0
	match id:
		"hook":
			e.v = (g.pos+g.look*30-e.pos)*(2.1 if e.boss else 8.8)
			e.stagger = 0.08 if e.boss else 0.79
		"tremor","trip":
			e.stagger = 0.14 if e.boss else (1.11 if id=="tremor" else 0.92)
		"wildfire","net":
			e.snare = 2.1
			e.stagger = 0.0 if e.boss else (0.86 if id=="net" else 0.36)
		"blast","seal":
			e.stagger = 0.09 if e.boss else 0.76
			e.snare = 1.4
		"gravity":
			e.stagger = 0.09 if e.boss else 0.52

func gravity_end(g,target):
	var at = g.pos
	var offset = (target-at).limit_length(207)
	var steps = maxi(1,ceili(offset.length()/6))
	for i in steps:
		var q = at+offset/steps
		if g.world.blocked(q,2): break
		at = q
	return at

func use(g,id):
	var f = g.fight
	var weapon = g.kit.gear.weapon
	var damage = weapon.damage*g.stats.power
	var dir = g.look
	var p = g.pos
	var tip = p+dir*38
	var tint = f.COLORS[weapon.element]
	g.fx.fire_weapon(p,dir,id,tint)
	match id:
		"hook":
			f.area(g,p,95,1.43,damage*0.61,"slash",0,id)
			g.fx.arc(p,dir,91,1.4,g.MINT,"hook")
			for i in [-1,0,1]:
				var v = dir.rotated(i*0.78)
				g.fx.line_fx(p+v*90,tip+v.orthogonal()*8,g.MINT)
			g.sound.play("axe")
		"cleave":
			f.area(g,p,79,1.31,damage*2.48,"slash",223,id)
			g.fx.arc(p,dir,82,1.31,Color("ff9252"),"cleave")
			g.fx.arc(p,dir,64,1.25,g.GOLD)
			g.fx.burst(tip,g.GOLD,16,102)
			g.drift = dir*112
			f.impact(g,3.5)
		"tremor":
			f.area(g,p,75,PI,damage*0.43,"blunt",42,id)
			g.fx.ring(p,75,g.MINT)
			g.fx.stroke("spall",p,dir,75,g.MINT,0.31)
			g.fx.impact(p,47,tint)
			for i in 8:
				g.fx.burst(p+Vector2.from_angle(i*PI*0.25)*61,tint,3,66)
			f.impact(g,2.8)
		"quake":
			f.area(g,tip,69,PI,damage*2.21,"blunt",313,id)
			g.fx.slam(g)
			g.fx.impact(tip,69,tint)
			for i in 7:
				var v = Vector2.from_angle(i*TAU/7)
				g.fx.line_fx(tip+v*16,tip+v*56,g.GOLD)
			f.impact(g,5)
		"trip":
			f.area(g,p,91,1.92,damage*0.6,"blunt",55,id)
			g.fx.arc(p+Vector2.DOWN*6,dir,92,1.9,g.MINT,"trip")
			g.fx.burst(tip,tint,10,77)
			g.sound.play("swing")
		"skewer":
			# A narrow, piercing lance follows the initial point at arm's length.
			launch(g,id,dir,710,damage*2.65,"pierce",150)
			g.fx.arc(p,dir,53,0.35,tint)
			g.drift = dir*206
			g.sound.play("axe")
		"wildfire":
			for i in range(-3,4):
				launch(g,id,dir.rotated(i*0.19),349,damage*0.52,"fire",213)
			g.fx.arc(p,dir,26,0.72,f.COLORS.fire)
			g.sound.play("bow")
		"longshot":
			launch(g,id,dir,620,damage*2.81,"pierce",386)
			g.fx.burst(p+dir*17,tint,8,55)
			g.sound.play("bow")
		"net","fuse_bolt":
			var net = id=="net"
			launch(g,id,dir,363 if net else 468,damage*(0.34 if net else 1.91),"pierce" if net else "fire",222 if net else 313)
			g.sound.play("crossbow")
		"blast":
			f.area(g,p,99,1.27,damage*0.57,"blunt",365,id)
			g.fx.arc(p,dir,99,1.27,g.GOLD)
			for i in range(-3,4):
				var v = dir.rotated(i*0.34)
				g.fx.line_fx(p+v*18,p+v*82,tint)
				g.fx.burst(p+v*57,Color("beb1a3"),3,84)
			g.drift = -dir*164
			g.shake = 3.4
			g.sound.play("gun")
		"cannon":
			launch(g,id,dir,545,damage*2.12,"blunt",299)
			g.fx.burst(p+dir*19-Vector2(0,7),Color("ffb656"),20,101)
			g.fx.ring(p+dir*14,19,tint)
			g.drift = -dir*215
			g.shake = 3.8
			g.sound.play("gun")
		"gravity":
			var at = gravity_end(g,f.gravity_ground if f.gravity_ground!=null else p+dir*96)
			well = {"pos":at,"life":1.94,"damage":damage*0.44,"pulse":0.0,"caught":[]}
			g.fx.line_fx(p,at,VOID)
			g.fx.ring(at,79,VOID)
			g.fx.stroke("collapse",at,dir,79,VOID,0.44)
			g.sound.play("spell")
		"cataclysm":
			launch(g,id,dir,342,damage*2.55,weapon.element,238)
			g.sound.play("spell")
		"seal":
			f.area(g,p,79,PI,damage*0.49,weapon.element,28,id)
			g.fx.ring(p,79,tint)
			g.fx.stroke("hex",p,dir,76,tint,0.49)
			g.sound.play("spell")
		"spellwave":
			launch(g,id,dir,318,damage*2.28,weapon.element,166)
			g.fx.arc(p,dir,55,1.13,tint)
			g.fx.elemental(tip,weapon.element,tint)
			g.sound.play("spell")

func launch(g,id,dir,speed,damage,element,distance):
	var s = g.fight.shoot(g,g.pos+dir*6,dir*speed,damage,element,g.kit.gear.weapon.kind,false,id)
	s.life = float(distance)/speed

func missile_hit(g,s):
	var dir = s.v.normalized()
	match s.kind:
		"bow":
			# A split fletching flashes behind the point of contact.
			for i in [-1,1]:
				g.fx.line_fx(s.pos,s.pos-dir.rotated(0.41*i)*9,g.GOLD)
		"crossbow":
			g.fx.line_fx(s.pos-dir*13,s.pos+dir*16,g.WHITE)
			g.fx.ring(s.pos,11,g.GOLD)
		"gun":
			g.fx.burst(s.pos-Vector2(0,6),Color("bfad99"),4,55)

func contact(g,s,e):
	if EXPLODE.has(s.move):
		s.life = 0
		return
	var force = 40 if s.move=="wildfire" else 170
	g.fight.hit(g,e,s.damage,s.element,s.v.normalized()*force,s.move)
	s.pierced.append(e.phase)
	if s.move=="wildfire":
		g.fx.burst(s.pos,g.fight.COLORS.fire,7,66)
		s.life = 0
	elif s.move=="spellwave":
		g.fx.burst(s.pos,g.fight.COLORS[s.element],7,83)
	else:
		g.fx.line_fx(s.pos-s.v.normalized()*12,s.pos+s.v.normalized()*15,g.GOLD)

func explode(g,s):
	var r = EXPLODE[s.move]
	var tint = g.fight.COLORS[s.element]
	var force = 164
	match s.move:
		"net":
			meshes.append({"pos":s.pos,"time":0.64})
			g.fx.ring(s.pos,r,g.MINT)
			force = 0
		"cataclysm":
			g.fx.stroke("blossom" if s.element=="frost" else "sigil",s.pos,Vector2.UP,r,tint,0.38)
			g.shake = 2.2
		"cannon":
			g.fx.impact(s.pos,r,tint)
			g.fx.burst(s.pos,Color("a6abbe"),15,102)
			g.fight.impact(g,3.9)
			force = 340
		"fuse_bolt":
			g.fx.impact(s.pos,r,tint)
			g.fx.elemental(s.pos,"fire",tint)
			g.fight.impact(g,2.7)
	g.fight.area(g,s.pos,r,PI,s.damage,s.element,force,s.move)

func tick(g,dt):
	for i in range(meshes.size()-1,-1,-1):
		meshes[i].time -= dt
		if meshes[i].time<=0: meshes.remove_at(i)
	if well.is_empty(): return
	well.life -= dt
	if well.life<=0:
		g.fx.burst(well.pos,VOID,12,63)
		well = {}
		return
	well.pulse -= dt
	if well.pulse>0: return
	well.pulse = 0.095
	for e in g.enemies:
		if e.kind=="hare" or e.hp<=0 or e.pos.distance_squared_to(well.pos)>79*79: continue
		if not g.fight.clear_line(g,e.pos,well.pos): continue
		if e.phase not in well.caught:
			well.caught.append(e.phase)
			g.fight.hit(g,e,well.damage,"blunt",Vector2.ZERO,"gravity")
		if not e.boss:
			e.stagger = maxf(e.stagger,0.14)
			e.v = (well.pos-e.pos)*5.4
		else:
			e.v += (well.pos-e.pos)*0.45

func draw_fx(g):
	if well.is_empty() and meshes.is_empty(): return
	var low = g.options.low
	if not well.is_empty():
		var p = well.pos
		var alpha = minf(1,well.life*4)
		g.draw_circle(p,79,Color(VOID,0.055*alpha))
		var steps = 12 if low else 21
		var path = PackedVector2Array()
		path.resize(steps+1)
		for i in 3:
			var angle = g.t*4+i*TAU/3
			for k in steps+1:
				var f = float(k)/steps
				path[k] = p+Vector2.from_angle(angle+f*3.9)*(10+f*f*64)*alpha
			if not low: g.draw_polyline(path,Color(VOID,alpha*0.21),4.5)
			g.draw_polyline(path,Color(VOID.lightened(0.25),alpha*0.8),1.4)
			var glint = floori(fposmod(i*0.64-g.t*1.36,1.0)*steps)
			g.draw_rect(Rect2(path[glint].round()-Vector2.ONE,Vector2.ONE*2),Color(g.WHITE,alpha))
		g.fx.Art.glow(g,p,39,VOID,alpha*0.91)
		if not low:
			# A tilted disk spins faster near the center.
			for arm in 3:
				var tail = PackedVector2Array()
				for j in 12:
					var angle = g.t*7+arm*TAU/3+j*0.14
					var ring = Vector2(cos(angle),0.35*sin(angle)).rotated(-0.35)
					tail.append(p+ring*(25-j*0.87)*alpha)
				g.draw_polyline(tail,Color(VOID,alpha*0.52),4)
				g.draw_polyline(tail,Color("ffd6fe",alpha),1.5)
				g.fx.Art.star(g,tail[-1],3,Color(g.WHITE,alpha))
		g.draw_circle(p,9*alpha,Color("140c28"))
		if not low:
			for j in 8:
				var move = fposmod(g.t*1.85+j*0.41,1.0)
				var dir = Vector2.from_angle(g.t*5+j*2.4)
				var tip = p+dir*(11+57*(1-move))*alpha
				g.fx.Art.star(g,tip,4,Color(VOID.lightened(0.4),sin(move*PI)*alpha))
		g.draw_arc(p,9*alpha,0,TAU,20,Color(g.WHITE,alpha),1.5)
	for mesh in meshes:
		var r = 62*(0.7+0.3*sin(mesh.time*PI/0.64))
		var col = Color(g.MINT,minf(0.67,mesh.time*2))
		g.draw_arc(mesh.pos,r,0,TAU,32,col,1.8)
		for i in 6:
			var axis = Vector2.from_angle(i*TAU/6)
			var anchor = mesh.pos+axis*r
			g.fx.Art.shard(g,anchor,axis,5,6,2.7,col)
			g.draw_line(anchor,anchor-axis*3,Color(g.WHITE,col.a),1.6)
		for i in range(-3,4,2 if low else 1):
			var x = i*0.29*r
			var y = sqrt(r*r-x*x)
			for turn in [0.42,1.99]:
				var v = Vector2.from_angle(turn)
				g.draw_line(mesh.pos+v*x+v.orthogonal()*y,mesh.pos+v*x-v.orthogonal()*y,col)
