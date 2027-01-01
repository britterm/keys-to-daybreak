extends RefCounted
## Native-resolution drawings, shared by the overworld and the training room.
## Shapes are driven entirely by the attack clock, never the simulation RNG.

const Spells = preload("res://src/spell_art.gd")
const UP = Vector2.UP
const GOLD = Color("ffc46a")
const HOT = Color("fff8d5")
const INK = Color("201633")
const DANGER = Color("ff493e")
const SPIRIT = {
	"isolation":Color("80e6ff"), "failure":Color("ffb655"), "loss":Color("68f4bf"),
	"judgment":Color("ff7654"), "unknown":Color("c981ff"), "fear":Color("ff4f96"),
	"briar stag":Color("a7e357"), "thorn widow":Color("da9aff"),
	"gilt knight":Color("ffda7b"), "bell warden":Color("73bbc7"),
	"moss queen":Color("58efac"), "lantern eel":Color("84ecff"),
	"cinder ram":Color("ff9540"), "forge heart":Color("ffb44a"),
	"prism owl":Color("c7dbff"), "glass serpent":Color("d295ff")
}
static var _gleam:Texture2D
static var _smoke:Texture2D

static func glow(g,p:Vector2,r:float,tint:Color,strength:float):
	if g.options.low or strength<0.02 or r<1: return
	if not _gleam:
		var image = Image.create(41,41,false,Image.FORMAT_RGBA8)
		for y in 41:
			for x in 41:
				var d = Vector2(x-20,y-20).length()*0.05
				if d<1:
					image.set_pixel(x,y,Color(1,1,1,roundf((1-d)*(1-d)*32)/32))
		_gleam = ImageTexture.create_from_image(image)
	var extent = Vector2.ONE*roundf(r)
	g.draw_texture_rect(_gleam,Rect2(p.round()-extent,2*extent),false,Color(tint,strength))

static func smoke(g,p:Vector2,r:float,tint:Color):
	if not _smoke:
		# Stepped billows with a lit lip and a dark underbelly.
		var image = Image.create(19,16,false,Image.FORMAT_RGBA8)
		for cell in [[5,9,5,0.66],[13,10,5,0.58],[10,6,6,0.82],[4,8,3,0.87],[8,10,4,0.74]]:
			var radius = cell[2]
			for y in range(-radius,radius+1):
				for x in range(-radius,radius+1):
					if x*x+y*y>radius*radius: continue
					var light = cell[3]+(0.15 if y< -radius*0.6 else 0.0)
					image.set_pixel(cell[0]+x,cell[1]+y,Color(light,light,light))
		_smoke = ImageTexture.create_from_image(image)
	var size = Vector2(1,0.84)*maxf(1,roundf(r))
	g.draw_texture_rect(_smoke,Rect2((p-size).round(),(size*2).round()),false,tint)

static func star(g,p:Vector2,r:float,c:Color):
	var a = p.round()
	var h = maxi(1,roundi(r))
	var w = maxi(1,roundi(r*0.65))
	g.draw_rect(Rect2(a-Vector2(0,h),Vector2(1,h*2+1)),c)
	g.draw_rect(Rect2(a-Vector2(w,0),Vector2(w*2+1,1)),c)
	if h>3:
		g.draw_rect(Rect2(a-Vector2.ONE,Vector2.ONE*3),Color(HOT,c.a))

# Diamond cross-section with a shaded side. The root is at the middle of
# the short axis, so both the base and tip can taper to a single pixel.
static func shard(g,root:Vector2,axis:Vector2,rear:float,front:float,width:float,c:Color):
	if front<0.4 or width<0.2 or c.a<=0: return
	var b = root-axis*rear
	var a = root+axis*front
	var n = axis.orthogonal()*width
	if g.options.low or width<1.25:
		g.draw_line(b,a,c,maxf(1,width))
		return
	var lit = c.lightened(0.42)
	g.draw_polygon(PackedVector2Array([b,root+n,a,root-n]),PackedColorArray([c.darkened(0.41),lit,Color(HOT,c.a),c]))
	g.draw_line(root-n,a,c.darkened(0.24),1)

# Tapered ribbon. Vary both opacity and thickness along the cut instead of
# stacking uniform circular outlines. A full circle is split into two cuts.
static func cut(g,p:Vector2,center:float,span:float,r:float,width:float,tint:Color,alpha:float,reverse:bool=false):
	if alpha<0.02 or r<=1 or span<0.04: return
	var segments = clampi(ceili(span*r/9.0),6,24)
	if g.options.low: segments = maxi(5,segments/2)
	var n = segments+1
	var points = PackedVector2Array()
	var colors = PackedColorArray()
	points.resize(2*n)
	colors.resize(2*n)
	var sweep = -span if reverse else span
	for i in n:
		var f = float(i)/segments
		var a = center+(f-0.5)*sweep
		var v = Vector2.from_angle(a)
		var s = sin(f*PI)
		var base = r*(0.92+0.08*f)
		var light = 0.24+0.68*f
		var c = tint.lerp(HOT,light*light)
		# A small separation between endpoints keeps the contour simple.
		points[i] = p+v*base
		points[2*n-i-1] = p+v*(base-0.3-width*s*(0.64+f))
		colors[i] = Color(c,(0.29+0.71*s)*alpha)
		colors[2*n-i-1] = Color(tint.darkened(0.24),alpha*0.08)
	g.draw_polygon(points,colors)
	var edge = points.slice(0,n)
	if not g.options.low:
		g.draw_polyline(edge,Color(tint,alpha*0.34),3.2)
	g.draw_polyline(edge,Color(tint.lightened(0.32),alpha),1.25)
	g.draw_polyline(edge.slice(n/3,n-1),Color(HOT,alpha),1.65)

static func swing(g,s,k:float):
	var p = s.p
	var direction = s.dir.angle()
	var r = s.r
	var col = s.color
	var fade = 1.0-k*k
	var sign_x = -1 if s.dir.x<0 else 1
	var spin = s.angle>3
	var heavy = s.kind in ["chop","cleave","slam"]
	var inward = s.kind in ["hook","brand","trip"]
	if spin and not g.options.low:
		for j in 3:
			var ray = Vector2.from_angle(direction+TAU*j/3+k*3)
			var at = p+ray*r*(0.69+0.25*k)
			shard(g,at,-ray.orthogonal(),9*fade,5,2,Color(col,fade))
	if s.kind=="bite":
		for j in range(-1,2):
			cut(g,p+UP*j*3,direction+0.42*k,1.53,r-abs(j)*3,3,col,fade)
		return
	var sign_dir = (-1 if inward else 1)*sign_x
	var lead = (0.66*smoothstep(0,0.48,k)+0.62*k-0.32)*sign_dir
	var radius = r*(0.87+0.13*sin(PI*k*0.74))
	if s.kind=="hook":radius = r*(1-k*k*0.55)
	if s.kind=="trip":radius = r*(0.79+0.21*k)
	var width = 15 if heavy else (9 if inward else 11)
	var span = minf(4.5,s.angle*2)*(1-0.62*k*k)
	var heading = direction+lead*s.angle
	if spin:
		span = 2.99-0.44*k
		heading = direction+2.4*k
		cut(g,p,heading+PI,span,radius*0.95,width,col,fade)
	cut(g,p,heading,span,radius,width,col,fade,sign_dir<0)
	if s.kind in ["slash","chop","slam","cleave"]:
		var steel = Color("cfefff") if s.kind=="slash" else Color("ffad4a")
		var offset = -0.14 if s.kind=="slash" else 0.23
		cut(g,p,heading+offset*sign_dir,span*0.72,radius-6,4,steel,0.76*fade,sign_dir<0)
		if heavy:
			var strike = p+s.dir*r*0.62
			for i in [-1,1]:
				var d = s.dir.rotated(i*(0.27+0.32*k))
				shard(g,strike+d*k*16,d,12*fade,14*fade,2.8,Color(steel,fade))
	if g.options.low:return
	var edge = heading+span*0.41*sign_dir
	var tip = p+Vector2.from_angle(edge)*radius
	star(g,tip,6*(1-k),Color(col,fade))
	glow(g,tip,16,col,fade*0.75)
	if s.kind in ["sweep","trip","brand","hook","cleave"]:
		cut(g,p,heading-0.26*sign_dir,span*0.75,radius-13,5,col,fade*0.7,sign_dir<0)
	for i in 9:
		var f = float(i)/9
		var v = Vector2.from_angle(heading+(f-0.5)*span)
		var root = p+v*(radius+3+(i%3)*2+k*(i%4+1)*2)
		var tail = v.orthogonal()*sign_dir
		g.draw_line(root.round(),(root+tail*(2+i%4)).round(),Color(col,fade*(0.4+0.43*f)),1)
	if heavy:
		for i in range(-2,3):
			var d = s.dir.rotated(i*0.23)
			shard(g,p+d*r*(0.63+0.4*k),d,14*(1-k),7,2,Color(col,fade))

static func collision(g,s,k:float):
	var p = s.p
	var c = s.color
	var fade = 1-k
	var radius = s.r
	var strong = radius>12
	var dir = s.dir
	var front = p+dir*k*radius*0.58
	var length = radius*(1-k*k)
	glow(g,p,radius*1.7,c,0.87*fade)
	shard(g,front,dir,length*0.87,length,3.6*fade+0.3,Color(c,fade))
	if not g.options.low or strong:
		var across = dir.orthogonal().rotated(0.25)
		shard(g,p,across,length*0.44,length*0.74,2.3*fade+0.3,Color(HOT,fade))
	if k<0.46:
		star(g,p,4,Color(HOT,fade))
	if strong and not g.options.low:
		for j in 6:
			var d = dir.rotated(j*TAU/6+0.36)
			var at = p+d*(4+radius*(0.5+0.17*(j%3))*k)
			g.draw_line(at,at+d*(1+7*fade),Color(c,fade),1.4)

static func muzzle(g,s,k:float):
	var d = s.dir
	var rear = s.p
	var scale = s.r
	var t = minf(1,k*2.3)
	var c = Color(s.color,1-t)
	if t<1:
		glow(g,rear,scale*1.25,c,0.9*(1-t))
		for i in range(-2,3):
			var dir = d.rotated(i*0.51)
			var length = scale*(1-t)*(1 if i==0 else 0.48)
			shard(g,rear+dir*4,dir,5,length,scale*0.17,c)
		star(g,rear,7*(1-t),Color(HOT,1-t))
	if g.options.low: return
	for i in 4:
		var drift = d.rotated((i-1.5)*0.48)
		var p = rear+drift*(0.24+k*0.76)*scale+UP*(k*(12+i*2))
		smoke(g,p,(i+4)*sqrt(k),Color("dbcbba",0.58*(1-k)))
	# One spinning brass casing ejects over the shoulder.
	var side = -1 if d.x<0 else 1
	var at = rear-d*(14+k*scale)+UP*(11*sin(k*PI)-10*k)
	var axis = Vector2.from_angle(k*side*17)
	g.draw_line(at-axis*2,at+axis*2,INK,3)
	g.draw_line(at-axis*2,at+axis*2,GOLD,1.5)

static func flame(g,p:Vector2,d:Vector2,h:float,tint:Color,a:float,phase:float):
	if h<1:return
	var side = d.orthogonal()
	var bend = side*h*0.17*sin(phase)
	var width = minf(5,h*0.3)
	var points = PackedVector2Array([p-side*width,p+d*h*0.57+bend-side*width*0.54,
		p+d*h-bend,p+d*h*0.55+bend+side*width*0.61,p+side*width,p-d*width*0.57])
	g.draw_polygon(points,PackedColorArray([Color(tint,a),Color(tint,a),Color(tint.darkened(0.22),a*0.47),
		Color(tint,a),Color(tint,a),Color(HOT,a)]))
	if h>10 and not g.options.low:
		var ember = p+d*(h*1.18)+side*2
		g.draw_line(ember,ember+d*1.8,Color(GOLD,a),1.2)
		var split = p+side*width*0.89
		g.draw_line(split,split+d*h*0.61-bend,Color(tint,a),1.8)
	g.draw_line(p,p+d*h*0.55+bend,Color(GOLD,a),maxf(1,width))
	g.draw_line(p,p+d*h*0.32,Color(HOT,a),1.5)

static func pulse(g,s,k:float):
	var r = maxf(0.5,s.r*(1.0-pow(1-k,3)))
	var p = s.p
	var fade = 1-k*k
	var c = s.color
	var sections = 6 if s.r>40 else 4
	if not g.options.low:
		g.draw_arc(p,r,0,TAU,42,Color(c,0.18*fade),5.5*(1-k)+0.5)
	g.draw_arc(p,r,0,TAU,42,Color(c,fade),1+1.7*(1-k))
	for i in sections:
		var angle = i*TAU/sections+0.34*k
		var v = Vector2.from_angle(angle)
		g.draw_arc(p,r*(0.89-0.19*k),angle,angle+0.54,6,Color(HOT,fade*0.8),1.35)
		if not g.options.low and s.r>25:
			shard(g,p+v*r,v,6*fade,6,2.1,Color(c,fade))

static func lance(g,s,k:float):
	var d = s.dir
	var p = s.p
	var q = p+d*s.r
	var a = 1-k*k
	var c = Color(s.color,a)
	g.draw_line(p+d*13,q,Color(c,0.22*a),7*(1-k)+1)
	for i in [-1,1]:
		var start = p+d*(9+k*43)+d.orthogonal()*i*(6-4*k)
		g.draw_line(start,q,c,1)
	shard(g,q-d*6,d,48*(1-k),10,3.5,c)
	star(g,q,7*(1-k),Color(HOT,a))
	if not g.options.low:
		for i in [-1,1]:
			var wing = d.rotated(-i*0.45)
			shard(g,q-d*10+d.orthogonal()*i*5,wing,12*(1-k),9,2.1,Color(c.lightened(0.23),a))
		for j in 4:
			var pivot = p+d*(23+j*11+9*k)
			star(g,pivot+d.orthogonal()*sin(j*2.3+8*k)*5,2,Color(HOT,a))

static func blossom(g,s,k:float):
	var a = 1-k*k
	var col = Color(s.color,a)
	var n = 8 if g.options.low else 14
	for j in n:
		var f = clampf(k*1.27-j%3*0.052,0,1)
		if f<=0 or f>=1: continue
		var dir = Vector2.from_angle(j*TAU/n)
		var root = s.p+dir*s.r*(0.41+0.39*sqrt(f))
		var size = (11+j%4*3)*sin(PI*sqrt(f))
		var axis = (dir+UP*0.82).normalized()
		if g.options.low:
			shard(g,root+axis*size*0.25,axis,size*0.25,size*0.75,3,col)
		else:
			Spells.crystal(g,root+axis*size*0.31,axis,size*0.85,size*0.21,a,g.t*17+j)
		if j%3==1:star(g,root+dir*size,size*0.33,col)

# The same red rim identifies danger across all regions, while the cores
# retain each guardian's color and shape. A dark keyline stays legible on lava.
static func enemy_shot(g,s,p:Vector2,v:Vector2,col:Color):
	var boss = s.get("spirit","")
	var c = SPIRIT.get(boss,col)
	var side = v.orthogonal()
	var is_boss = boss!=""
	var r = 5.3 if is_boss else 4.2
	if is_boss and not g.options.low:
		var trail = p-v*13+side*sin(g.t*15+p.x*0.07)*3
		g.draw_polyline(PackedVector2Array([p,trail,trail-v*7-side*2]),Color(c,0.48),2.2)
		g.draw_rect(Rect2((trail-v*10).round(),Vector2.ONE*2),Color(c,0.72))
	g.draw_line(p-v*14,p,Color(DANGER,0.47),r)
	if not g.options.low:
		g.draw_line(p-v*10,p,Color(c,0.75),2.2)
		for i in [-1,1]:
			var a = p+side*i*2-v*4
			var b = p+side*i*5-v*11
			g.draw_line(a,b,Color(c,0.73),1)
	g.draw_circle(p,r+1.4,INK)
	g.draw_circle(p,r,DANGER)
	if boss in ["fear","unknown","judgment"]:
		g.draw_circle(p,r-1.5,INK)
		g.draw_line(p+UP*2,p-UP*2,HOT,3)
		g.draw_line(p+UP*1.6,p-UP*1.6,Color("ef478e"),1)
	elif s.element=="frost" or boss in ["isolation","prism owl","glass serpent"]:
		shard(g,p,v,5,6,3,c)
		g.draw_line(p-side*2,p+side*2,HOT,1)
	elif boss in ["loss","moss queen","thorn widow"]:
		g.draw_circle(p,3.4,c)
		g.draw_circle(p,1.8,INK)
		g.draw_rect(Rect2(p-Vector2(1,2),Vector2(2,2)),HOT)
	else:
		g.draw_circle(p,r-1.6,c.lightened(0.32))
		g.draw_circle(p+v,1.9,HOT)
	if is_boss and not g.options.low:
		var a = g.t*6+p.x*0.04
		g.draw_arc(p,r+2.4,a,a+2.5,10,Color(c,0.8),1.1)

static func projectile(g,s):
	var p = (s.pos+UP*6).round()
	var c = g.fight.COLORS[s.element]
	var v = s.v.normalized()
	var side = v.orthogonal()
	var id = s.get("move","")
	if s.hostile:
		enemy_shot(g,s,p,v,c)
		return
	var t = g.t
	if id=="spellwave":
		for i in range(-2,3):
			var axis = v.rotated(i*0.51)
			var edge = p-v*9+axis*27
			match s.element:
				"frost": Spells.crystal(g,edge,axis,8,3,0.89,t*17+i)
				"fire": flame(g,edge,-axis,13+3*sin(t*24+i),c,0.82,t*22+i)
				"lightning": Spells.current(g,edge,axis,16,3,t*19+i,0.85)
		cut(g,p-v*9,v.angle(),2.68,30,11,c,1)
		cut(g,p-v*19,v.angle(),2.33,31,6,c,0.73)
		for sign_dir in [-1,1]:
			star(g,p+side*24*sign_dir-v*6,4,c)
		glow(g,p,26,c,0.68)
		return
	if id=="net":
		g.draw_line(p-v*17,p,Color(g.MINT,0.62),3)
		g.draw_circle(p,6,INK)
		for i in 4:
			var axis = Vector2.from_angle(i*PI*0.5+t*16)
			g.draw_line(p,p+axis*6,g.MINT,1.6)
			g.draw_rect(Rect2((p+axis*6-Vector2.ONE).round(),Vector2.ONE*3),HOT)
		g.draw_arc(p,6,0,TAU,12,g.MINT,1.4)
		return
	# Fast bolts can travel most of their length between frames. Give
	# them a short, tapered wake, limited to their actual flight path.
	if s.kind in ["bow","crossbow","gun","spear"] and id!="wildfire":
		var length = minf(s.pos.distance_to(s.origin),54 if id!="" else 35)
		var tint = c if s.element!="pierce" else (GOLD if s.kind!="bow" else g.MINT)
		if length>3:
			var w = side*(3.8 if id!="" else 1.9)
			g.draw_polygon(PackedVector2Array([p+w,p-v*length,p-w]),PackedColorArray([
				Color(tint,0.64),Color(tint,0),Color(tint,0.64)]))
			if not g.options.low and s.element in ["lightning","frost","fire"]:
				if s.element=="lightning": Spells.current(g,p,v,length,4,t*19,0.75)
				elif s.element=="frost": Spells.crystal(g,p,v,7,3,0.87,t*16)
				else: flame(g,p,-v,13,c,0.84,t*18)
	if s.kind in ["bow","crossbow","spear"]:
		var heavy = id in ["longshot","skewer"]
		var arrow = s.kind=="bow"
		var length = 27 if heavy else (15 if arrow else 11)
		var col = c if s.element!="pierce" else (Color("a5f2ce") if arrow else Color("f5cf90"))
		if id=="wildfire":
			flame(g,p,-v,18+(sin(p.x*0.13+t*11)*3),c,0.85,t*20+p.y*0.1)
			glow(g,p,15,c,0.63)
		elif heavy:
			for i in [-1,1]:
				shard(g,p-v*9+side*i*3,v.rotated(-i*0.38),10,8,2.3,col)
			g.draw_line(p-v*48,p,Color(col,0.3),6)
			for i in [-1,1]:
				g.draw_line(p-v*32+side*i*5,p,col,1)
			star(g,p,7,col)
		else:
			g.draw_line(p-v*23,p-v*5,Color(col,0.37),2)
		g.draw_line(p-v*length,p,INK,3 if arrow else 4)
		g.draw_line(p-v*length,p,Color(HOT if heavy else col),1.3)
		for i in [-1,1]:
			g.draw_line(p-v*(length-4),p-v*length+side*i*2,col,1.55)
		shard(g,p-v*2,v,4,5,2 if arrow else 3,col)
		if id=="fuse_bolt":
			g.draw_circle(p,4.6,INK)
			g.draw_arc(p,4,0,TAU,12,GOLD,1.5)
			star(g,p,3,Color("ff7642"))
		return
	if s.kind=="gun":
		var cannon = id=="cannon"
		g.draw_line(p-v*(29 if cannon else 16),p,Color(c,0.41),5 if cannon else 3)
		g.draw_line(p-v*12,p,Color(HOT,0.79),1)
		if cannon:
			flame(g,p-v*4,-v,26,GOLD,0.84,t*16)
			g.draw_circle(p,6.7,INK)
			g.draw_arc(p,6,0,TAU,14,GOLD,1.2)
			g.draw_arc(p,4.2,v.angle()-1.47,v.angle()+1.03,7,HOT,1.75)
			glow(g,p-v*5,13,GOLD,0.73)
		else:
			g.draw_circle(p,2.8,c)
			g.draw_line(p-v*4,p+v*1.5,HOT,1.4)
		return
	Spells.bolt(g,s,p,v)

static func invocation(g):
	var id = g.action
	if g.struck or id not in ["cast","brand","cataclysm","seal","gravity","spellwave","blink","nova","longshot","fuse_bolt","quake","slam","cleave"]:return
	var progress = clampf(g.act_time/(g.act_len*g.fight.contact(id)),0,1)
	if progress<0.05:return
	var col = g.fight.COLORS[g.kit.gear.weapon.element]
	var p = g.pos+UP*10+g.look*17
	if id in ["cast","cataclysm"]:
		Spells.charge(g,g.art.weapon_focus,g.look,g.kit.gear.weapon.element,progress,id=="cataclysm")
		return
	if id in ["slam","cleave","quake"]:
		p = g.pos+UP*(22+sin(PI*progress)*10)-g.look*5
		col = GOLD
	if id in ["blink","nova","seal","gravity"]:
		p = g.pos+UP*5
		if id!="seal":col = g.fight.COLORS.frost if id=="nova" else Color("b18cff")
	if id=="fuse_bolt":col = g.fight.COLORS.fire
	var r = 25-19*progress
	for i in 5:
		var dir = Vector2.from_angle(i*TAU/5+1.47*progress)
		var q = p+dir*r
		g.draw_line(q,q+dir*5,Color(col,progress),1.4)
		if not g.options.low:star(g,q,2.5,Color(col,progress))
	glow(g,p,18,col,progress*0.6)
	star(g,p,5*progress,Color(HOT,progress))

static func tell(g,e):
	var p = e.target if e.attack in ["bind","vanish"] else e.pos
	var k = clampf(1-e.wind/e.duration,0,1)
	var col = SPIRIT.get(e.kind,g.GOLD)
	var rim = Color("ff6b59")
	var low = g.options.low
	var r = e.reach
	if e.attack in ["rush","pounce"]:
		var dir = e.pos.direction_to(e.target)
		var half = 23 if e.boss else 13
		var n = dir.orthogonal()
		g.draw_line(p,e.target,Color(DANGER,0.14+0.14*k),half*2)
		for sign_dir in [-1,1]:
			var offset = n*sign_dir*half
			g.draw_line(p+offset,e.target+offset,Color(rim,0.7),1.25)
			g.draw_line(p+offset,p.lerp(e.target,k)+offset,Color(HOT,0.8),1.3)
		var length = p.distance_to(e.target)
		var steps = clampi(floori(length/23.0),1,7)
		for i in steps:
			var at = p.lerp(e.target,(i+fposmod(k*2.7,1))/steps)
			g.draw_polyline(PackedVector2Array([at-dir*6+n*6,at,at-dir*6-n*6]),Color(HOT,0.73),1.45)
		g.draw_arc(e.target,half,dir.angle()-PI/2,dir.angle()+PI/2,16,rim,1.5)
	elif e.attack in ["bite","bind","vanish","quake","ring"]:
		g.draw_circle(p,r,Color(DANGER,0.08+0.15*k))
		g.draw_arc(p,r,0,TAU,36,Color(INK,0.56),3.3)
		g.draw_arc(p,r,0,TAU,36,Color(rim,0.92),1.45)
		g.draw_arc(p,maxf(0.3,r*k),0,TAU,34,Color(HOT,0.85),1.1+0.5*k)
		if e.boss or e.attack in ["bind","vanish"]:
			var count = 4 if low or not e.boss else 8
			for i in count:
				var a = TAU*i/count+0.65*k
				var v = Vector2.from_angle(a)
				var at = p+v*r
				if not low:
					g.draw_arc(p,r-3,a,a+0.31,6,Color(col,0.74),1.6)
				shard(g,at,-v,4,5+3*k,2.3,Color(rim,0.83))
			if e.attack=="bind":
				for i in 4:
					var dir = Vector2.from_angle(i*PI*0.5+k*2)
					g.draw_line(p+dir*6,p+dir*(r-5),Color(rim,0.53),1.1)
			elif e.attack=="vanish":
				for j in 5:
					var a = j*TAU/5+g.t*2
					var pos = p+Vector2.from_angle(a)*r*0.66
					star(g,pos+UP*fposmod(j*4+g.t*18,20),3,col)
	else:
		var axis = e.dir
		var count = 1 if e.attack=="spit" else (5 if e.boss else 3)
		if e.kind=="forge heart" or (e.boss and e.enraged):count=7
		var reach = clampf(p.distance_to(e.target)+24,60,146)
		for i in count:
			var v = axis.rotated((i-(count-1)*0.5)*(0.26 if e.kind=="forge heart" else 0.24))
			g.draw_line(p+v*10,p+v*reach,Color(rim,0.43),1.15)
			g.draw_line(p+v*12,p+v*(13+30*k),Color(col,0.74),1.4)
	if e.boss:
		var source = e.pos+UP*22
		glow(g,source,22,col,0.57*k)
		if not low and e.kind in SPIRIT:
			for i in [-1,1]:
				var at = source+Vector2(i*(21-5*k),-6*k)
				shard(g,at,UP.rotated(i*(0.82-k*0.56)),3,4+7*k,2.4,Color(col,k))
				star(g,at+UP*(5+9*k),2,Color(HOT,k))
		for i in 4:
			var v = Vector2.from_angle(i*PI*0.5-k*1.8)
			star(g,source+v*(27-9*k),3+2*k,Color(col,0.37+0.63*k))

static func scatter(g,s,k:float):
	var count = 5 if s.r<28 or g.options.low else 10
	var alpha = 1-k*k
	if s.r>=24 and not g.options.low:
		for i in 5:
			var axis = Vector2.from_angle(i*TAU/5+0.6)
			var base = s.p+axis*s.r*(0.2+0.61*sqrt(k))
			var height = (6+i*2)*sin(k*PI)
			g.draw_line(base-axis*2,base+axis*2,Color(INK,0.45*alpha),2)
			var rock = base+UP*height
			var face = axis.rotated(k*6)
			shard(g,rock,face,4,5,3,Color("725459",alpha))
			g.draw_line(rock-UP,rock+face*4,Color(s.color,alpha),1.55)
	glow(g,s.p,s.r*0.73,s.color,0.7*alpha)
	for j in count:
		var d = Vector2.from_angle(j*TAU/count+0.18)
		var reach = s.r*(0.19+0.81*sqrt(k))*(1-0.09*(j%3))
		var root = s.p+d*reach
		var lift = sin(k*PI)
		if s.r>24 and j%2==0:
			shard(g,root,UP.rotated(d.x*0.47),1,14*lift,3.3,Color(s.color.darkened(0.22),0.8*alpha))
		else:
			root += UP*lift*(6+j%4*2)
			shard(g,root,d,6*alpha,3,1.7,Color(s.color,alpha))

static func circle(g,s,k:float):
	var r = s.r*(0.45+0.55*smoothstep(0,0.43,k))
	var p = s.p
	var c = Color(s.color,1-k*k)
	var phase = k*0.65
	var n = 6 if s.kind!="web" else 8
	for i in n:
		var angle = i*TAU/n+phase
		var d = Vector2.from_angle(angle)
		var root = p+d*r
		if s.kind=="web":
			g.draw_line(p,root,Color(c,c.a*0.56),1.2)
			for layer in [0.43,0.74]:
				g.draw_line(p+d*r*layer,p+d.rotated(TAU/n)*r*layer,Color(c,c.a*0.64),1)
		else:
			var far = p+Vector2.from_angle(angle+TAU/3)*r
			g.draw_line(root,far,Color(c,c.a*0.55),1.2)
			g.draw_arc(p,r*0.87,angle+0.18,angle+0.89,8,c,1.35)
			shard(g,root,d,4,6,2.2,c)
			if s.kind=="hex":
				star(g,root,5,c)
				glow(g,root,12,c,0.57*c.a)
			if s.kind=="sigil":
				var base = root+UP*4
				shard(g,base,UP,3,13*sin(PI*k),3,c)
	if s.kind!="web":
		g.draw_arc(p,r,0,TAU,38,c,1.3)
		glow(g,p,r*0.68,c,0.48*c.a)

static func erupt(g,s,k:float):
	var p = s.p
	var c = Color(s.color,1-k*k)
	var h = sin(sqrt(k)*PI)
	match s.kind:
		"pike":
			var root = p+UP*18*h
			g.draw_line(p,root,Color(INK,c.a),4)
			g.draw_line(p,root,c,2.1)
			shard(g,root,UP,3,16*h,4.5,c)
			star(g,root,5,c)
		"thorns":
			for i in range(-2,3):
				var q = p+Vector2(i*5,0)
				var v = UP.rotated(i*0.19)
				var a = q+v*(13-abs(i)*2)*h
				var b = a+v.rotated(0.42)*9*h
				g.draw_line(q,a,Color(c.darkened(0.52),c.a),3.5)
				g.draw_line(a,b,c,2.0)
				shard(g,b,v.rotated(0.35),3,7*h,2,c)
				shard(g,a,v.rotated(-0.85),2,5*h,1.5,c)
		"chain":
			for i in range(-1,2):
				var a = p+s.dir.orthogonal().normalized()*i*9
				var b = a+s.dir
				var end = a.lerp(b,minf(1,k*2.6))
				g.draw_line(a,end,Color(c,c.a*0.27),4.2)
				g.draw_line(a,end,c,1.3)
				star(g,end,4,c)
		"claws":
			for i in range(-1,2):
				var x = p+Vector2(6*i,0)
				var axis = UP.rotated(0.52)
				shard(g,x+axis*12*h,axis,12,13*h,2.4,c)
		"collapse":
			for i in 6:
				var v = Vector2.from_angle(i*TAU/6)
				var base = p+v*s.r*(1-k)
				shard(g,base,v,14*0.7,12*h,3.2,c)
				star(g,base,4,c)
