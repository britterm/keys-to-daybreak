extends RefCounted

# Extra spirit attacks use explicit floor markers. The red outline is the
# damage boundary, the closing highlight counts down to the impact.
var marks = []

func clear():
	marks.clear()

func mark(g,kind,p,r,delay,damage):
	if g.world.blocked(p,1) or marks.size()>=18: return
	marks.append({"kind":kind,"pos":p,"r":r,"time":delay,"delay":delay,"damage":damage})

func tick(g,dt):
	for i in range(marks.size()-1,-1,-1):
		var m = marks[i]
		m.time -= dt
		if m.time>0: continue
		marks.remove_at(i)
		var v = g.pos-m.pos
		var distance = v.length()
		var struck = distance<m.r
		var color = g.RED
		match m.kind:
			"bell":
				struck = struck and distance>m.r-24
				color = g.GOLD
				g.fx.ring(m.pos,m.r-24,color)
			"web":
				color = Color("c9b0ec")
				g.fx.stroke("web",m.pos,Vector2.UP,m.r,color,0.48)
				if struck and g.invulnerable<=0:
					g.drift = -v.normalized()*291
			"root":
				color = Color("a1d46f")
				g.fx.stroke("thorns",m.pos,Vector2.UP,m.r,color,0.46)
			"arc":
				color = Color("9bdaff")
				g.fx.bolt(m.pos,m.pos+Vector2.UP*44)
			"ember":
				color = Color("ff8b39")
				g.fx.stroke("flame",m.pos,Vector2.UP,21,color,0.36)
			"lance":
				g.fx.stroke("pike",m.pos,Vector2.UP,m.r,g.GOLD,0.33)
			"shard":
				color = Color("a986ff")
				for j in 6:
					var ray = Vector2.from_angle(TAU*j/6)
					var shot = g.fight.shoot(g,m.pos,ray*113,m.damage*0.76,"frost","orb",true)
					shot.spirit = "glass serpent"
		g.fx.ring(m.pos,m.r,color)
		g.fx.burst(m.pos,color,6,65)
		if struck:
			g.fight.harm(g,m.damage,v.normalized())
			if g.mode!="play": return

func cast(g,e,damage):
	var f = g.fight
	var from = e.pos
	var path = e.target-from
	var dir = e.dir
	match e.kind:
		"briar stag":
			if e.attack=="rush":
				# Thorn bushes sprout along the charge in reverse order.
				for i in 4:
					mark(g,"root",from+path*(1-i*0.28),19,0.53+i*0.12,damage*0.73)
		"thorn widow":
			if e.attack=="bind":
				# Delayed side traps leave a forward escape.
				for i in [-1,1]:
					mark(g,"web",e.target+dir.orthogonal()*63*i,31,0.64,damage*0.88)
					g.fx.line_fx(from,e.target+dir.orthogonal()*63*i,Color("c9b0ec"))
		"gilt knight":
			if e.attack=="rush":
				# A phalanx of spears follows on either side of the charge.
				for i in [-1,1]:
					for j in 3:
						mark(g,"lance",from+path*(0.3+j*0.32)+dir.orthogonal()*36*i,17,0.49+j*0.16,damage)
		"bell warden":
			if e.attack=="ring":
				for i in 3:
					mark(g,"bell",from,46+i*43,0.51+i*0.36,damage)
				g.sound.play("spell")
				return true
		"moss queen":
			if e.attack=="bind":
				# Spores close in on the target in a narrowing spiral.
				for i in 7:
					mark(g,"root",e.target+dir.rotated(i*1.79)*(81-9*i),24,0.57+i*0.13,damage*0.85)
		"lantern eel":
			if e.attack=="vanish":
				g.fx.bolt(from,e.target)
				for i in 5:
					mark(g,"arc",from+path*(i*0.25),19,0.51+i*0.11,damage*0.82)
			elif e.attack=="bind":
				g.fx.bolt(from,e.target)
		"cinder ram":
			if e.attack=="rush":
				e.cool = 0.42
				for i in range(1,5):
					mark(g,"ember",from+path*(i*0.23),22,0.61+i*0.19,damage*0.78)
				# Scorching tracks burn a second time after the ram passes.
				mark(g,"ember",from+path*0.7,35,1.95,damage)
		"forge heart":
			if e.attack=="fan":
				# A quick narrow volley between four slower furnace coals.
				for i in range(-3,4):
					var speed = 112 if i%2 else 187
					f.shoot(g,from,dir.rotated(i*0.26)*speed,damage*0.86,"fire","orb",true).spirit = e.kind
				return true
		"prism owl":
			if e.attack=="fan":
				# A pair of wings fires converging volleys from either side.
				for i in [-1,1]:
					var pt = from+dir.orthogonal()*i*28
					if g.world.blocked(pt,1): pt = from
					g.fx.line_fx(from,pt,Color("b4c8ff"))
					for j in range(-1,2):
						var v = pt.direction_to(e.target).rotated(j*0.27)
						f.shoot(g,pt,v*143,damage*0.87,"frost","orb",true).spirit = e.kind
				return true
		"glass serpent":
			if e.attack=="vanish":
				# The shed skin detonates into a radial burst.
				mark(g,"shard",from,25,0.78,damage)
	return false

func draw_fx(g):
	for m in marks:
		var p = m.pos
		var r = m.r
		var k = 1-m.time/m.delay
		if m.kind=="bell":
			g.draw_arc(p,r-12,0,TAU,42,Color(g.RED,0.11+0.16*k),23)
			g.draw_arc(p,r-24,0,TAU,42,g.RED)
			g.draw_arc(p,r-24*(1-k),0,TAU,42,g.GOLD,1.4)
		else:
			g.draw_circle(p,r,Color(g.RED,0.08+0.12*k))
			g.draw_arc(p,r*k,0,TAU,21,g.GOLD)
		g.draw_arc(p,r,0,TAU,36,Color("3213269a"),3.5)
		g.draw_arc(p,r,0,TAU,36,g.RED,1.4)
		# Distinguish delayed attacks by their floor symbols before impact.
		match m.kind:
			"root":
				for j in [-1,1]:
					var axis = Vector2.UP.rotated(0.65*j)
					g.fx.Art.shard(g,p+axis*3,axis,4,7,2.4,Color("b9d669"))
			"arc":
				g.draw_polyline(PackedVector2Array([p+Vector2(3,-9),p+Vector2(-4,0),p+Vector2(3,0),p+Vector2(-3,9)]),Color("9cd9ff"),2)
			"lance":
				g.fx.Art.shard(g,p,Vector2.UP,6,9,3,g.GOLD)
			"ember":
				g.fx.Art.flame(g,p,Vector2.UP,11,Color("ff8443"),0.91,g.t*15)
			"bell":
				for j in 8:
					var a = j*TAU/8+0.31*k
					g.draw_arc(p,r-20+k*16,a,a+0.36,7,Color(g.WHITE,0.66),1.3)
		if m.kind=="web":
			for i in 4:
				var v = Vector2.from_angle(i*PI/4)*r
				g.draw_line(p-v,p+v,Color(g.WHITE,0.4))
		if m.kind=="shard":
			for i in 6:
				var v = Vector2.from_angle(i*TAU/6)
				g.draw_line(p+v*5,p+v*(r+13),Color("c6aaff"),1.6)
