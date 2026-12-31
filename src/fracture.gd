extends RefCounted
## A strike splits into tapered faults. Fragments carry a ground position
## and a separate height, so their shadows separate and meet on the bounce.
const PITCH = Vector2(1.0,0.72)
const SHADE = Color("170f25")
const Art = preload("res://src/combat_art.gd")
const STRATA = [Color("ae7552"),Color("867584"),Color("477580"),Color("b85a3d"),Color("776397")]
const SOIL = [Color("a8845b"),Color("ba7852"),Color("89657a"),Color("7386a6"),Color("aa7061")]
var rng = RandomNumberGenerator.new()
var marks = []
var debris = []
var dust = []

func clear():
	marks.clear()
	debris.clear()
	dust.clear()

func tear(world,path,start,angle,length,width,order,delay):
	var p = start
	var advance = 0.0
	var heading = angle
	var side = rng.randf_range(-1,1)
	while advance<length:
		var step = rng.randf_range(3.5,8.5)
		heading = lerp_angle(heading,angle,0.65)+rng.randf_range(-0.5,0.5)+side*0.37
		side *= -1.0
		var q = p+Vector2.from_angle(heading)*step*PITCH
		var weight = maxf(0.6,width*(1-advance/length))
		if world.blocked(q.round(),weight*0.55+1) or world.blocked(p.lerp(q,0.5),weight*0.55+1):
			break
		path.append([p.round(),q.round(),weight,delay+advance*0.002])
		if order>0 and advance>0 and rng.randf()<0.29:
			var branch = heading+signf(side)*rng.randf_range(0.73,1.3)
			tear(world,path,p,branch,length*rng.randf_range(0.22,0.5),weight*0.58,order-1,delay+advance*0.002)
		p = q
		advance += step

func strike(world,p,forward,color):
	var path = []
	var plates = []
	# Bias the longest fractures along the striking direction.
	for i in 10:
		var angle = forward.angle()+TAU*i/10+rng.randf_range(-0.21,0.21)
		var length = rng.randf_range(31,53)+12*cos(angle-forward.angle())
		tear(world,path,p,angle,length,rng.randf_range(2.8,5.6),2,0.0)
	var size = 1.0
	while size>0.32 and world.blocked(p,size*17):
		size -= 0.08
	for i in 13:
		var angle = TAU*i/13
		var a = Vector2.from_angle(angle)*PITCH*size
		var b = Vector2.from_angle(angle+TAU/13)*PITCH*size
		var r = rng.randf_range(8,15)
		plates.append([p+a*5,p+a*r,p+b*(r+2),p+b*4,rng.randf()])
	marks.append({"pos":p,"path":path,"plates":plates,"t":0.0,"col":color})
	for i in 28:
		var ray = Vector2.from_angle(TAU*i/28+rng.randf()*0.21)
		var speed = rng.randf_range(42,120)
		var r = rng.randf_range(1.2,3.6)
		debris.append({"p":p+ray*rng.randf_range(3,12),"v":ray*speed*PITCH,
			"z":0.0,"rise":rng.randf_range(46,116),"t":0.0,"r":r,"spin":rng.randf_range(-11,11),"bounce":false})
		dust.append({"p":p+ray*8,"v":ray*speed*0.58*PITCH,"t":-rng.randf_range(0.0,0.09),
			"r":rng.randf_range(3,8),"life":rng.randf_range(0.38,0.67)})

func update(dt):
	for mark in marks: mark.t += dt
	for item in dust:
		item.t += dt
		item.p += item.v*dt
	for piece in debris:
		piece.t += dt
		piece.z += piece.rise*dt
		piece.rise -= 415*dt
		piece.p += piece.v*dt
		if piece.z<0:
			piece.z = 0
			piece.rise = 0.0 if piece.bounce else absf(piece.rise)*0.31
			piece.v *= 0.32
			piece.bounce = true
	while marks and marks[0].t>=7: marks.pop_front()
	while debris and debris[0].t>=1.3: debris.pop_front()
	while dust and dust[0].t>=0.7: dust.pop_front()

func ground(g,view):
	var low = g.options.low
	var tint = STRATA[g.region] if g.below else SOIL[g.region]
	for m in marks:
		if not view.grow(90).has_point(m.pos): continue
		var fade = clampf(7.0-m.t,0,1)
		var glow = pow(maxf(0.0,1-m.t/0.61),2)
		var bounce = maxf(0.0,sin(minf(m.t/0.34,1)*PI))
		for i in 5:
			g.draw_circle(m.pos,23-i*3,Color(SHADE,fade*0.095))
		Art.glow(g,m.pos,39,m.col,glow*0.85)
		var rim = Color(tint.lightened(0.48),0.56*fade)
		for edge in m.path:
			if m.t<edge[3]: continue
			var width = edge[2]
			if low and width<1.6: continue
			var p = edge[0]
			var q = edge[1]
			g.draw_line(p+Vector2.DOWN,q+Vector2.DOWN,rim,width+0.75)
		for edge in m.path:
			if m.t<edge[3]: continue
			var width = edge[2]
			g.draw_line(edge[0],edge[1],Color(SHADE,0.95*fade),width+0.25)
			if glow>0 and width>1.1:
				# The flash travels down each fault, leaving a charred seam.
				var phase = clampf(1-(m.t-edge[3])/0.34,0,1)
				if phase>0:
					g.draw_line(edge[0],edge[1],Color(m.col,phase*phase),width*0.52)
		for tile in m.plates:
			var lift = Vector2.UP*(1+tile[4]*(2.5+bounce*6))*minf(1,fade)
			var rock = tint.darkened(tile[4]*0.3).lerp(m.col,glow*0.72)
			# Raise the whole slab. Lifting only the far corners can fold a small
			# wedge over itself when the crack points toward the camera.
			var top = PackedVector2Array([tile[0]+lift,tile[1]+lift,tile[2]+lift,tile[3]+lift])
			# Draw a shaded face from the outer edge down to ground level.
			if absf(tile[1].x-tile[2].x)>0.2 and lift.y< -0.2:
				var wall = PackedVector2Array([tile[1],tile[2],top[2],top[1]])
				g.draw_colored_polygon(wall,Color(rock.darkened(0.6),fade))
			g.draw_colored_polygon(top,Color(rock,fade))
			g.draw_polyline(top,Color(SHADE,fade),1.0)
			g.draw_line(top[1],top[2],Color(rock.lightened(0.48),fade),1.0)
		g.draw_circle(m.pos,5,Color(SHADE,fade))
		if m.t<0.26:
			var k = m.t/0.26
			for i in range(7):
				var a = TAU*i/7
				var curve = PackedVector2Array()
				for j in range(9):
					curve.append(m.pos+Vector2.from_angle(a+j*0.091)*PITCH*(9+46*(1-pow(1-k,2))))
				g.draw_polyline(curve,Color(m.col,1-k),2.6-1.8*k)
			g.draw_circle(m.pos,11*(1-k),Color("fff4c5",1-k))
	for piece in debris:
		if piece.z>0 and not g.world.blocked(piece.p,1):
			g.draw_rect(Rect2(piece.p.round(),Vector2(piece.r*1.7,2)),Color(SHADE,0.46))

func air(g):
	var dirt = STRATA[g.region] if g.below else SOIL[g.region]
	var c = dirt.lightened(0.41)
	for puff in dust:
		var k = puff.t/puff.life
		if k<=0 or k>=1: continue
		if g.options.low and puff.r<5:continue
		var p = (puff.p+Vector2.UP*k*12).round()
		Art.smoke(g,p,puff.r*(0.56+0.89*sqrt(k)),Color(c,0.64*(1-k)))
	for piece in debris:
		if g.options.low and piece.r<2.4:continue
		if piece.z<=0 and g.world.blocked(piece.p,1): continue
		var alpha = clampf((1.3-piece.t)*2,0,1)
		var p = (piece.p+Vector2.UP*piece.z).round()
		var a = Vector2.from_angle(piece.spin*minf(piece.t,0.6))*piece.r
		var b = a.orthogonal()*0.84
		var shape = PackedVector2Array([p-a,p+b,p+a*0.7,p-b])
		g.draw_colored_polygon(shape,Color(dirt,alpha))
		g.draw_polyline(shape,Color(SHADE,alpha),1)
		g.draw_line(p-a,p+b,Color(c.lightened(0.17),alpha),1.2)
