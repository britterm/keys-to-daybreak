extends RefCounted

const UP = Vector2.UP
var sparks = []
var strokes = []
var fractures = preload("res://src/fracture.gd").new()
var tags = []
var offset = Vector2.ZERO
var rng = RandomNumberGenerator.new()

func clear():
	fractures.clear()
	for pool in [sparks,strokes,tags]: pool.clear()

func tag(at,text,color):
	var pos = at + Vector2(rng.randf_range(-3,3),-10)
	for other in tags:
		if other.pos.distance_to(pos)<10: pos.y -= 9
	tags.append({"pos":pos,"text":text,"color":color,"ttl":0.64})

func burst(p,color,count,speed):
	for i in mini(count,300-sparks.size()):
		var v = Vector2.from_angle(rng.randf()*TAU)*rng.randf_range(speed*0.3,speed)
		sparks.append({"p":p,"vel":v+UP*speed*0.45,"size":rng.randi_range(1,3),"ttl":rng.randf_range(0.18,0.52),"color":color.lightened(rng.randf_range(-0.26,0.42))})

func stroke(kind,p,dir,r,col,duration,angle=0.0):
	strokes.append({"kind":kind,"p":p,"dir":dir,"r":r,"color":col,"ttl":duration,"time":duration,"angle":angle})

func trail(p,dir,col):
	stroke("trail",p-Vector2(0,9),dir,12,col,0.17)

func arc(p,dir,r,angle,col):
	stroke("arc",p+UP*7,dir,r,col,0.205,angle)

func ring(p,r,col):
	stroke("ring",p,Vector2.RIGHT,r,col,0.32)

func line_fx(p,q,col):
	stroke("line",p+UP*7,q-p,0,col,0.21)

func bolt(p,q):
	var last = p
	for i in range(1,9):
		var end = p.lerp(q,float(i)/8)
		if i<8: end += Vector2.from_angle(rng.randf()*TAU)*rng.randf_range(2,7)
		line_fx(last,end,Color("d69aff"))
		last = end

func elemental(p,element,col):
	burst(p,col,10,42)
	for i in 6:
		var ray = Vector2.from_angle(TAU*i/6+0.27)
		match element:
			"frost":
				var tip = p+ray*26
				line_fx(p+ray*6,tip,col)
				for side in [-1,1]:
					line_fx(p+ray*16,p+ray*21+ray.orthogonal()*side*5,col)
			"fire":
				var ember = p+ray*13
				stroke("flame",ember,UP,rng.randf_range(12,23),col,0.35)
			"lightning":
				if i%2==0: bolt(p,p+ray*28)

func slam(g):
	# Stop the strike at the first shore or wall along the swing.
	var p = g.pos
	for i in range(1,15):
		var next = g.pos+g.look*(41.0*i/14)
		if g.world.blocked(next,0):
			if not g.below:
				var at = next
				for j in range(1,10):
					var q = next+g.look*minf(j*3,41.0-next.distance_to(g.pos))
					if not g.world.blocked(q,0): break
					at = q
				var water = g.world.WATER[g.region]
				stroke("splash",at,g.look,46,water,0.68)
				burst(at,water,22,95)
				burst(at,Color("ddfffe"),8,66)
				return
			break
		if not g.world.blocked(next,6): p = next
	fractures.strike(g.world,p,g.look,g.GOLD)
	burst(p,Color("fff4ad"),18,106)

func impact(p,r,col):
	ring(p,r,col)
	burst(p,col,10,84)
	burst(p,Color("998174"),6,78)

func update(dt):
	fractures.update(dt)
	for particle in sparks:
		particle.p += particle.vel*dt
		particle.vel.y += dt*183
	for item in tags: item.pos.y -= dt*24
	for pool in [sparks,strokes,tags]:
		for i in range(pool.size()-1,-1,-1):
			pool[i].ttl -= dt
			if pool[i].ttl<=0: pool.remove_at(i)

func draw_world(g):
	offset = (g.HALF-g.cam+Vector2.from_angle(g.t*87.0)*g.shake).round()
	g.draw_set_transform(offset*2,0,Vector2(2,2))
	var view = Rect2(-offset,g.HALF*2)
	g.world.focus = g.pos
	g.world.ground(g,view,g.t)
	fractures.ground(g,view)
	if g.below:
		portal(g,g.world.start,g.MINT)
		if g.region in g.aspects:
			portal(g,g.world.arena,g.GOLD)
		elif g.depth<g.FLOORS:
			descent(g,g.world.arena)
	if g.camp!=null: fire(g,g.camp)
	var actors = [[g.pos.y,0,null]]
	for obj in g.world.props:
		if obj.hp>0 and view.grow(136).has_point(obj.pos):
			actors.append([obj.pos.y,1,obj])
	for e in g.enemies:
		if e.hp>0 and view.grow(80).has_point(e.pos):
			actors.append([e.pos.y,2,e])
			if e.wind>0: tell(g,e)
	for item in g.drops:
		if view.grow(24).has_point(item.pos): actors.append([item.pos.y,3,item])
	actors.sort_custom(func(a,b): return a[0]<b[0])
	for a in actors:
		var obj = a[2]
		match a[1]:
			0:
				if g.invulnerable>0.1 and g.invulnerable<0.54:
					g.draw_arc(g.pos+UP*9,16,g.t*9,g.t*9+4,20,Color(g.MINT,0.7),1.25)
				g.art.hero(g,g.pos,g.look,g.t,g.motion.length()>0,g.action,clampf(g.act_time/g.act_len,0,1),g.kit.gear)
			1: g.world.prop(g,obj,g.t)
			2: creature(g,obj)
			3: drop(g,obj)
	for s in g.shots:
		var p = s.pos+UP*6
		var c = g.RED if s.hostile else g.fight.COLORS[s.element]
		var dir = s.v.normalized()
		if s.kind in ["bow","crossbow"]:
			g.draw_line(p-dir*12,p,g.INK,3)
			g.draw_line(p-dir*11,p,c,1)
			g.draw_line(p-dir*3+dir.orthogonal()*2,p,g.WHITE,1.3)
			g.draw_line(p-dir*3-dir.orthogonal()*2,p,g.WHITE,1.3)
		else:
			g.draw_line(p-dir*11,p,Color(c,0.36),4)
			g.draw_circle(p,7,Color(c,0.22))
			g.draw_circle(p,4,c)
			g.draw_circle(p,2,g.WHITE)
	fractures.air(g)
	for s in strokes: paint(g,s)
	for s in sparks:
		g.draw_rect(Rect2(s.p.round(),Vector2.ONE*s.size),Color(s.color,minf(s.ttl*7,1)))
	g.world.weather(g,view,g.t)
	g.draw_set_transform(Vector2.ZERO)
	for label in tags:
		var p = ((label.pos+offset)*2).round()
		var alpha = minf(label.ttl*5,1)
		g.draw_string_outline(g.ui_font,p-Vector2(64,0),label.text,HORIZONTAL_ALIGNMENT_CENTER,128,17,5,Color(g.INK,alpha))
		g.draw_string(g.ui_font,p-Vector2(64,0),label.text,HORIZONTAL_ALIGNMENT_CENTER,128,17,Color(label.color,alpha))

func drop(g,obj):
	var p = obj.pos
	var color = [Color("cde7e5"),g.MINT,Color("ae95ff"),g.GOLD][obj.item.tier]
	g.draw_circle(p,8,Color(g.INK,0.6))
	g.draw_arc(p,9,0,TAU,12,color,1)
	p += UP*(7+sin(g.t*3+p.x)*2)
	g.draw_circle(p,11,Color(color,0.18))
	g.art.icon(g,p,obj.item,1.0)
	g.draw_rect(Rect2(p+Vector2(5,-9),Vector2(1,5)),g.WHITE)
	g.draw_rect(Rect2(p+Vector2(3,-7),Vector2(5,1)),color)

func portal(g,p,color):
	for i in 3:
		var radius = 13+i*4
		g.draw_arc(p,radius,g.t*2+i*2,g.t*2+i*2+3.9,24,Color(color,0.9-i*0.22),1.8)
		for j in 3:
			var v = Vector2.from_angle(j*2.1+g.t+i*2)*radius
			g.draw_rect(Rect2(p+v+UP*fposmod(g.t*22+i*6+j*8,24),Vector2(2,3)),color)

func descent(g,p):
	var col = [Color("ffbf75"),Color("f6e8b2"),Color("78f7c9"),Color("ff8440"),Color("c194ff")][g.region]
	for i in range(7):
		var r = 30-i*2.35
		var path = PackedVector2Array()
		for j in 13:
			path.append((p+Vector2.from_angle(TAU*j/12)*Vector2(1,0.53)*r).round())
		g.draw_colored_polygon(path.slice(0,12),Color("100f20"))
		g.draw_polyline(path,Color(col,0.2+0.65*pow(0.5+0.5*sin(g.t*4-i),2)),2 if i==0 else 1)
	for i in 10:
		var v = Vector2.from_angle(TAU*i/10+g.t*0.5)*Vector2(1,0.53)*25
		g.draw_rect(Rect2((p+v+UP*fposmod(i*8-g.t*17,34)).round(),Vector2(2,2)),col)
	for i in 2:
		var v = p+UP*(26+sin(g.t*3.0)*3+i*7)
		var chevron = PackedVector2Array([v+Vector2(-7,-5),v,v+Vector2(7,-5)])
		g.draw_polyline(chevron,g.INK,5)
		g.draw_polyline(chevron,col,2)

func tell(g,e):
	var p = e.target if e.attack in ["bind","vanish"] else e.pos
	var k = 1-e.wind/e.duration
	var red = Color("ff6752")
	if e.attack in ["rush","pounce"]:
		g.draw_line(p,e.target,Color(red,0.24),36 if e.boss else 22)
		g.draw_line(p,e.target,Color(red,0.86),2)
	elif e.attack in ["bite","bind","vanish","quake","ring"]:
		g.draw_circle(p,e.reach,Color(red,0.1+0.11*k))
		g.draw_arc(p,e.reach,0,TAU,42,Color(red,0.79),1.2)
		g.draw_arc(p,e.reach*k,0,TAU,42,Color("ffd999"),1.0)
	else:
		g.draw_line(p,e.target,Color(red,0.48),1.4)
		g.draw_circle(p+UP*11,4+6*k,Color(red,0.56))

func creature(g,e):
	var progress = 0.0
	var act = ""
	if e.wind>0:
		act = "tell"
		progress = 1-e.wind/e.duration
	elif e.recover>0:
		act = "hit"
		progress = 1-e.recover/(0.33 if e.boss else 0.18)
	var p = e.pos
	g.art.monster(g,p,e.kind,e.dir,g.t+e.phase,e.walk,act,progress,clampf(e.flash*9,0,1))
	if not e.boss and e.hp<e.max:
		var b = p+Vector2(-9,-26)
		g.draw_rect(Rect2(b,Vector2(18,3)),g.INK)
		g.draw_rect(Rect2(b+Vector2.ONE,Vector2(16*e.hp/e.max,1)),g.RED)
	if e.bunch>0 or e.freeze>0 or e.shock>0 or e.burn>0:
		var col = g.MINT if e.bunch>0 else (g.fight.COLORS.frost if e.freeze>0 else (g.fight.COLORS.fire if e.burn>0 else g.fight.COLORS.lightning))
		for i in 5:
			var pt = p+Vector2.from_angle(g.t*5+i*TAU/5)*(e.r+4)*Vector2(1,0.45)
			g.draw_rect(Rect2(pt,Vector2(2,2)),col)
			if e.freeze>0:
				g.draw_line(pt,pt+UP*(7+i),Color(col,0.65),3)

func paint(g,s):
	var k = 1.0-s.ttl/s.time
	var p = s.p
	var color = Color(s.color,1.0-k)
	match s.kind:
		"flame":
			var h = s.r*(1.0-k)
			var base = p+UP*16*k
			var tip = base+UP*h+Vector2(4*sin(k*9),0)
			g.draw_circle(base,8,Color(color,color.a*0.19))
			g.draw_line(base,tip,color,4*(1.0-k))
			g.draw_line(base,base.lerp(tip,0.7),Color("fff493",color.a),2*(1.0-k))
		"trail":
			for i in range(-1,2):
				var start = p+s.dir.orthogonal()*i*5
				g.draw_line(start,start-s.dir*15,Color(color,0.56*(1-k)),3)
		"line":
			g.draw_line(p,p+s.dir,color,4*(1.0-k))
			g.draw_line(p,p+s.dir,Color(g.WHITE,1-k),1.3)
		"splash":
			for j in 3:
				var f = k-j*0.12
				if f<=0: continue
				var radius = s.r*(1-pow(1-f,2))*(1-j*0.18)
				for i in 48:
					var a = i*TAU/48
					var at = p+Vector2(cos(a),sin(a)*0.52)*radius
					if not g.world.blocked(at,0): continue
					var tip = at+Vector2(-sin(a),cos(a)*0.52)*radius*0.14
					g.draw_line(at,tip,Color(s.color.lightened(0.4),1-k),1.75)
			for j in 17:
				var f = minf(k*1.6,1.0)
				var d = Vector2.from_angle(j*2.4)
				var at = p+d*Vector2(30,15)*f
				var jet = at+UP*(12+j%4*7)*4*f*(1-f)
				var foam = Color(s.color.lightened(0.6),1-f)
				g.draw_line(jet,jet.lerp(at,0.48),Color(s.color,1-f),3)
				g.draw_rect(Rect2(jet.round(),Vector2(2,3)),foam)
		"ring":
			var r = s.r*(1.0-pow(1-k,3))
			g.draw_arc(p,r,0,TAU,48,color,2.6*(1-k))
			for i in 9:
				var a = i*TAU/9+0.4*k
				g.draw_arc(p,r*0.85,a,a+0.27,6,Color(g.WHITE,1-k),1.5)
		"arc":
			var angle = s.dir.angle()
			var a = angle-s.angle+0.55*k
			var b = angle+s.angle
			var r = s.r*(0.83+0.17*k)
			g.draw_arc(p,r-6,a,b,32,Color(s.color,0.23*(1-k)),8)
			g.draw_arc(p,r,a,b,32,color,3*(1-k))
			g.draw_arc(p,r+2,a+0.14,b-0.12,32,Color(g.WHITE,1-k),1.2)
			g.draw_arc(p,r-10,a+0.3,b,32,color,1)

func fire(g,at):
	var p = at+Vector2(-28,-10)
	g.draw_circle(p,24,Color("15212e66"))
	for i in 29:
		var w = (5+i*0.52)
		g.draw_rect(Rect2(p+Vector2(-w,-28+i),Vector2(w*2+22,2)),Color("49302e"))
		g.draw_rect(Rect2(p+Vector2(-w+2,-28+i),Vector2(w*2+17,1)),Color("ab5936") if i>2 else g.GOLD)
		g.draw_rect(Rect2(p+Vector2(-w+3,-28+i),Vector2(w*1.45,1)),Color("e68a46"))
		g.draw_rect(Rect2(p+Vector2(18-w*0.66,-28+i),Vector2(w*1.34,1)),g.INK if i>6 else g.GOLD)
	g.draw_line(p+Vector2(17,-26),p+Vector2(-23,0),Color("ffe095"),1)
	for i in [0,1,2]:
		g.draw_line(p+Vector2(-i*11+17,-28),p+Vector2(-i*11,-1),Color("823f34"),1)
	p = at+Vector2(24,2)
	for i in 4: g.draw_circle(p,32-i*6,Color("ffac46",0.07+i*0.022))
	for i in 9:
		var at_stone = p+Vector2.from_angle(i*TAU/9)*Vector2(10,5)
		g.draw_circle(at_stone,3,Color("573f40"))
		g.draw_circle(at_stone+UP,2,Color("bc9071"))
	for i in 7:
		var v = Vector2(i*1.5-4,0)
		var h = 5+sin(g.t*13+i)*3+(3-abs(i-3))*3
		g.draw_line(p+v,p+v+UP*h,Color("ff6330"),2)
		g.draw_line(p+v,p+v+UP*h*0.62,Color("ffdf5a"),2)
		g.draw_rect(Rect2(p+v+UP*fposmod(g.t*24+i*9,27),Vector2(1,2)),g.WHITE)
