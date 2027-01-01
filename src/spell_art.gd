extends RefCounted
## Draw at world resolution. Use distance from the muzzle and the game clock
## so a spell looks the same at every frame rate, without a trail buffer.
const ICE = Color("58eaff")
const BLUE = Color("2877dd")
const WHITE = Color("f0ffff")
const INDIGO = Color("333881")
const LILAC = Color("c896ff")
const VIOLET = Color("8853ff")
const SUN = Color("fffabb")
const FIRE = Color("ff7029")
const HEAT = Color("ffbd37")
const UP = Vector2.UP

static func snowflake(g,p,d,r,a):
	if r<2 or a<=0: return
	var ink = Color(ICE,a)
	for i in 6:
		var arm = d.rotated(i*PI/3)
		var tip = p+arm*r
		g.draw_line(p,tip,ink,1.6)
		if r>=7:
			var fork = p+arm*r*0.54
			for sign_y in [-1,1]:
				g.draw_line(fork,fork+arm.rotated(sign_y*0.83)*r*0.33,ink,1)
		g.draw_rect(Rect2(tip.round()-Vector2.ONE,Vector2.ONE*2),Color(WHITE,a))

# Split each side of an ice spear into faces meeting at a raised ridge.
# A moving specular highlight travels up the blade from heel to point.
static func crystal(g,p,d,length,width,a,phase):
	if a<=0.01 or width<0.25: return
	var side = d.orthogonal()*width
	var tip = p+d*length
	var heel = p-d*length*0.58
	var ridge = p+d*length*0.13
	var glint = 0.5+0.5*cos(phase)
	if width<2 or (g.options.low and width<4):
		g.draw_line(heel,tip,Color(ICE,a),width*1.5)
		g.draw_line(p,tip,Color(WHITE,a),1)
		return
	var border = PackedVector2Array([heel,p+side,tip,p-side,heel])
	g.draw_polyline(border,Color(INDIGO,a),2.6 if width>4 else 1.6)
	var bright = ICE.lerp(WHITE,glint)
	var dark = INDIGO.lerp(BLUE,glint)
	g.draw_polygon(PackedVector2Array([heel,p+side,tip,ridge]),PackedColorArray([
		Color(BLUE,a),Color(bright,a),Color(WHITE,a),Color(ICE,a)]))
	g.draw_polygon(PackedVector2Array([heel,p-side,tip,ridge]),PackedColorArray([
		Color(INDIGO,a),Color(dark,a),Color(ICE,a),Color(BLUE,a)]))
	g.draw_line(heel,ridge,Color(WHITE,a*0.8),1)
	g.draw_line(ridge,tip,Color(WHITE,a),1.6)
	g.draw_line(p+side,tip,Color(WHITE,a),1)
	if not g.options.low and width>=5:
		g.draw_line(p-side,ridge,Color(ICE,a),1)
		var u = fposmod(phase*0.16,1.0)
		g.fx.Art.star(g,(p+side).lerp(tip,u),2+3*sin(PI*u),Color(WHITE,a*sin(PI*u)))

# The two strands wind around the same path. Small flakes peel off as
# the leading edge moves past them and hang briefly in the air.
static func wake(g,p,d,length,wide,phase,alpha,element):
	if length<3 or alpha<0.02: return
	var side = d.orthogonal()
	var ice = element=="frost"
	var low = g.options.low
	var steps = 6 if low else 14
	for sign_y in [-1,1]:
		var last = p
		for i in range(1,steps+1):
			var f = float(i)/steps
			var bend = sin(f*7.4+phase)*wide*(1-f*0.65)
			var point = p-d*length*f+side*sign_y*bend
			var c = (ICE if sign_y>0 else BLUE) if ice else (HEAT if sign_y>0 else FIRE)
			g.draw_line(last,point,Color(c,alpha*(1-f*0.94)),1+2.2*(1-f))
			if not low and i<steps-2:
				g.draw_line(last,point,Color(WHITE if ice else SUN,alpha*(1-f)*0.77),1)
			last = point
	if low: return
	for i in 9:
		var f = fposmod(phase*0.21+i*0.382,1)
		var b = sin(f*PI)*alpha
		var pt = p-d*length*f+side*(sin(i*7.73)*wide*(0.3+1.55*f))
		if ice and i==3:
			snowflake(g,pt,d.rotated(f*1.8),5*b,0.82*b)
		elif ice and i%3==0:
			g.fx.Art.star(g,pt,1.0+b*2.6,Color(WHITE,b))
		else:
			g.draw_line(pt,pt+d*(1+3*b),Color(ICE if ice else HEAT,b),1.5)

static func current(g,p,d,length,width,phase,a):
	if length<4: return
	for j in (1 if g.options.low else 2):
		var path = PackedVector2Array([p])
		for i in range(1,8):
			var y = sin(i*4.1+j*3.0+floorf(phase*1.6)*1.9)*width*(1-i*0.061)
			path.append(p-d*length*(i-0.41*(i%2))/7.0+d.orthogonal()*y)
		if not g.options.low:
			g.draw_polyline(path,Color(VIOLET,0.44*a),4.6)
			var fork = path[3]+d.orthogonal()*(1 if j==1 else -1)*width
			g.draw_polyline(PackedVector2Array([path[2],fork,fork-d*6]),Color(LILAC,a*0.78),1.25)
		g.draw_polyline(path,Color(LILAC,a),2.5)
		g.draw_polyline(path,Color(WHITE,a),1)

static func bolt(g,s,p,d):
	var heavy = s.get("move","")=="cataclysm"
	var size = 1.42 if heavy else 1.0
	var side = d.orthogonal()
	var phase = g.t*18
	var length = minf(s.pos.distance_to(s.origin),58*size)
	var element = s.element
	var col = g.fight.COLORS[element]
	g.fx.Art.glow(g,p,24*size,col,0.94)
	if element=="lightning":
		current(g,p,d,length,9*size,phase,1.0)
	else:
		wake(g,p,d,length,7*size,phase,0.93,element)
	if heavy:
		# Spinning shock front seen edge-on, behind the projectile.
		var ring = p-d*8
		for i in 3:
			var start = phase*0.53+i*TAU/3
			var path = PackedVector2Array()
			for j in 8:
				var theta = start+j*0.21
				path.append(ring+side*sin(theta)*18+d*cos(theta)*8)
			g.draw_polyline(path,Color(col,0.86),1.6)
			g.fx.Art.star(g,path[-1],3,Color(WHITE,0.92))
	match element:
		"frost":
			# Orbiting fragments pass behind and in front of the long icicle.
			for layer in 2:
				if layer==1:
					crystal(g,p-d*5*size,d,19*size,5.8*size,1.0,phase)
				for i in (2 if g.options.low else 3):
					var angle = phase*0.71+i*(PI if g.options.low else TAU/3)
					if (cos(angle)>0)!=(layer==1): continue
					var axis = d.rotated(-sin(angle)*0.34)
					var at = p+(-d*(13+3*cos(angle))+side*10*sin(angle))*size
					crystal(g,at,axis,7*size,2.6*size,0.92,phase+i)
			if heavy: snowflake(g,p-d*4,d.rotated(phase*0.32),10,0.84)
		"fire":
			g.fx.Art.flame(g,p,-d,(30+4*sin(phase))*size,FIRE,1,phase)
			for i in [-1,1]:
				var at = p+side*i*4*size-d*3
				g.fx.Art.flame(g,at,-d.rotated(-0.26*i),size*(15+4*cos(phase+i)),FIRE,0.9,phase+i)
			g.draw_circle(p,7*size,Color("e84a27"))
			g.draw_circle(p+d,5.5*size,HEAT)
			g.draw_circle(p+d*2,3.3*size,SUN)
			g.fx.Art.cut(g,p,d.angle()+sin(phase)*0.24,3.4,10*size,3.1,HEAT,0.94)
		"lightning":
			g.draw_circle(p,7*size,VIOLET)
			g.draw_circle(p,4*size,WHITE)
			for i in 3:
				var dir = d.rotated(phase+i*TAU/3)
				var q = p+dir*10*size
				g.draw_polyline(PackedVector2Array([p,q,q-dir.rotated(0.83)*6]),WHITE,1.6)
			g.fx.Art.star(g,p,9*size,WHITE)

static func charge(g,p,d,element,progress,heavy):
	var radius = (18 if heavy else 12)*sqrt(progress)
	var c = g.fight.COLORS[element]
	var a = smoothstep(0,0.58,progress)
	g.fx.Art.glow(g,p,radius*1.6,c,a*0.86)
	if element=="frost":
		snowflake(g,p,d.rotated(progress*1.27),radius,a)
		crystal(g,p,d,9*progress,3.8*progress,a,g.t*22)
	elif element=="fire":
		for sign_y in [-1,1]:
			g.fx.Art.cut(g,p,progress*4+sign_y*PI/2,2.38,radius,3.4,FIRE,a)
		g.draw_circle(p,4*progress,SUN)
	else:
		for i in 3:
			current(g,p,d.rotated(i*TAU/3+progress*1.6),radius,3.6,g.t*16,a)
		g.fx.Art.star(g,p,6*progress,WHITE)

# Shards fan out and fall, leaving a six-branched frost pattern at the hit.
static func shatter(g,s,k):
	var p = s.p
	var r = s.r
	var a = 1-k*k
	var reach = r*(1-pow(1-k,4))
	g.fx.Art.glow(g,p,r*1.3,ICE,0.78*a)
	if k<0.28: g.fx.Art.star(g,p,13*(1-k/0.28),Color(WHITE,a))
	var count = 6 if g.options.low else (14 if r>32 else 10)
	for i in count:
		var dir = s.dir.rotated(i*TAU/count+0.15*sin(i*4.2))
		var at = p+dir*reach*(0.68+0.16*(i%3))
		var lift = 4*k*(1-k)
		var chip = at+UP*(lift*(5+3*(i%4))-k*k*6)
		var spin = dir.rotated(k*(3+i%3)*(-1 if i%2==0 else 1))
		crystal(g,chip,spin,(4+2*(i%3))*a,(2.2+i%2)*a,a,i+5*k)
		if i%3==0 and not g.options.low:
			g.fx.Art.star(g,at,3*a,Color(WHITE,a))

# An expanding tongue of flame or a forked strike, shaped by the blast
# radius. Keep the middle open so enemies remain visible through the hit.
static func detonation(g,s,k):
	var p = s.p
	var a = 1-k*k
	var r = s.r
	var span = smoothstep(0,0.53,k)*r
	var large = r>32
	var count = 4 if g.options.low else (9 if large else 6)
	if s.kind=="inferno":
		g.fx.Art.glow(g,p,r,FIRE,0.88*a)
		for i in count:
			var axis = Vector2.from_angle(TAU*i/count+0.31*k)
			var foot = p+axis*span*(0.42+0.09*(i%3))
			var h = (16 if large else 10)*(1+0.2*(i%3))*sin(sqrt(k)*PI)
			var d = (UP+axis*0.71).normalized()
			g.fx.Art.flame(g,foot,d,h,FIRE,a,g.t*21+i)
			if not g.options.low:
				var ember = foot+d*(h+7*k)+UP*k*14
				g.draw_line(ember,ember+UP*2,Color(SUN,a),1.5)
	else:
		g.fx.Art.glow(g,p,r*0.94,VIOLET,0.81*a)
		if k<0.54:
			current(g,p,Vector2.DOWN,r*1.43,r*0.19,g.t*18,1-k/0.54)
			g.fx.Art.star(g,p,10*a,Color(WHITE,a))
		for i in count:
			var axis = Vector2.from_angle(TAU*i/count)
			var tip = p+axis*span*(0.74+0.06*(i%3))
			var path = PackedVector2Array([p+axis*span*0.19,p+axis.rotated(0.28)*span*0.55,
				p+axis.rotated(-0.19)*span*0.46,tip])
			if not g.options.low: g.draw_polyline(path,Color(VIOLET,a*0.61),3.6)
			g.draw_polyline(path,Color(LILAC.lerp(WHITE,0.43),a),1.3)
			g.fx.Art.star(g,tip,2.7*a,Color(WHITE,a))
