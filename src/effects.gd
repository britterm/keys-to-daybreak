extends RefCounted

const UP = Vector2.UP
const Art = preload("res://src/combat_art.gd")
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
	var important = text.ends_with("!") or text.begins_with("−")
	for other in tags:
		if absf(other.pos.x-pos.x)<17 and absf(other.pos.y-pos.y)<10: pos.y -= 11
	if tags.size()>=32: tags.pop_front()
	tags.append({"pos":pos,"text":text,"color":color,"ttl":0.64,"important":important})

var spark_limit = 300

func burst(p,color,count,speed):
	for i in mini(count,spark_limit-sparks.size()):
		var v = Vector2.from_angle(rng.randf()*TAU)*rng.randf_range(speed*0.3,speed)
		sparks.append({"p":p,"vel":v+UP*speed*0.45,"size":rng.randi_range(1,3),"ttl":rng.randf_range(0.18,0.52),"color":color.lightened(rng.randf_range(-0.26,0.42))})

func stroke(kind,p,dir,r,col,duration,angle=0.0):
	strokes.append({"kind":kind,"p":p,"dir":dir,"r":r,"color":col,"ttl":duration,"time":duration,"angle":angle})

func trail(p,dir,col):
	stroke("trail",p-Vector2(0,9),dir,12,col,0.17)

func arc(p,dir,r,angle,col,style="arc"):
	var life = 0.265 if style in ["sweep","hook","trip","slam","cleave"] else 0.205
	stroke(style,p+UP*7,dir,r,col,life,angle)

func contact(p,dir,col,critical=false):
	var normal = dir.normalized()
	if normal.is_zero_approx(): normal = Vector2(0.86,-0.51)
	stroke("contact",p,normal.rotated(-0.34),17 if critical else 9,col,0.188 if critical else 0.124)

func fire_weapon(p,dir,kind,col):
	var at = p+dir*19+UP*9
	match kind:
		"gun","blast","cannon":
			stroke("muzzle",at,dir,17 if kind=="gun" else 27,Color("ff8b3f"),0.33)
		"bow","crossbow","wildfire","fuse_bolt","net","longshot":
			stroke("release",at,dir,12 if kind in ["bow","crossbow"] else 21,col,0.16)
		"staff","cataclysm":
			stroke("rune",at,dir,14 if kind=="staff" else 24,col,0.25)


func ring(p,r,col):
	stroke("ring",p,Vector2.RIGHT,r,col,0.32)

func line_fx(p,q,col):
	stroke("line",p+UP*7,q-p,0,col,0.21)

func bolt(p,q):
	var last = p
	for i in range(1,9):
		var end = p.lerp(q,float(i)/8)
		if i<8: end += Vector2.from_angle(rng.randf()*TAU)*rng.randf_range(2,7)
		stroke("spark",last+UP*7,end-last,0,Color("bd82ff"),0.205,float(i))
		last = end

# A staff shot leaves a fading wake even after it leaves the physics list.
# Only a damaging detonation gets a blast radius. Scenery gets a small puff.
func spell_hit(shot,radius,col):
	var dir = shot.v.normalized()
	var p = shot.pos
	var large = radius>32
	var length = minf(p.distance_to(shot.origin),82 if large else 58)
	if length>4:
		stroke("wake_"+shot.element,p+UP*6,dir,length,col,0.16,10 if large else 7)
	if radius>0: ring(p,radius,col)
	if shot.element=="frost":
		stroke("shatter",p+UP*6,dir,42 if large else (24 if radius>0 else 13),col,0.39 if radius>0 else 0.23)
		if radius>0: stroke("rime",p,dir,radius,col,0.56)
	elif radius>0:
		stroke("inferno" if shot.element=="fire" else "thunder",p,dir,radius,col,0.42 if large else 0.33)
	else:
		contact(p+UP*6,dir,col)
		burst(p+UP*6,col,5,55)

func elemental(p,element,col):
	burst(p,col,7,42)
	match element:
		"frost":
			stroke("rime",p,UP,27,col,0.34)
			stroke("shatter",p,UP,21,col,0.28)
		"fire": stroke("inferno",p,UP,28,col,0.34)
		"lightning": stroke("thunder",p,UP,26,col,0.25)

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
	stroke("spall",p,UP,r,col,0.32)
	burst(p,col,10,84)
	burst(p,Color("998174"),6,78)

func update(dt):
	fractures.update(dt)
	for particle in sparks:
		particle.p += particle.vel*dt
		particle.vel.y += dt*183
	for item in tags: item.pos.y -= dt*(21+maxf(0,item.ttl-0.47)*175)
	for pool in [sparks,strokes,tags]:
		for i in range(pool.size()-1,-1,-1):
			pool[i].ttl -= dt
			if pool[i].ttl<=0: pool.remove_at(i)

func draw_world(g):
	offset = (g.HALF-g.cam+Vector2.from_angle(g.t*87.0)*g.shake).round()
	g.draw_set_transform(offset*2,0,Vector2(2,2))
	var view = Rect2(-offset,g.HALF*2)
	spark_limit = 110 if g.options.low else 300
	g.world.prepare(g)
	g.world.ground(g,view,g.t)
	fractures.ground(g,view)
	if g.below:
		portal(g,g.world.start,g.MINT)
		if g.region in g.aspects or (g.lair() and g.depth+1 in g.wards):
			portal(g,g.world.arena,g.GOLD)
		elif g.depth<g.FLOORS:
			descent(g,g.world.arena)
	if g.camp!=null: preload("res://src/tent.gd").draw(g,g.camp)
	var actors = [[g.pos.y,0,null]]
	for obj in g.world.props:
		if obj.hp>0 and view.grow(136).has_point(obj.pos):
			actors.append([obj.pos.y,1,obj])
	for e in g.enemies:
		if e.hp>0 and view.grow(80).has_point(e.pos):
			actors.append([e.pos.y,2,e])
			if e.wind>0: Art.tell(g,e)
	for item in g.drops:
		if view.grow(24).has_point(item.pos): actors.append([item.pos.y,3,item])
	# Paint blast radii, traps and dust on the ground. Keep silhouettes above
	# hazards and dangerous missiles on top of friendly spell trails.
	g.fight.draw_fx(g)
	for s in strokes:
		if s.kind in ["ring","trail","rune","rime","splash","blossom","hex","sigil","web"]:
			paint(g,s)
	actors.sort_custom(func(a,b): return a[0]<b[0])
	var subjects = []
	for a in actors:
		var obj = a[2]
		match a[1]:
			0:
				if g.invulnerable>0.1 and g.invulnerable<0.54:
					g.draw_arc(g.pos+UP*9,16,g.t*9,g.t*9+4,20,Color(g.MINT,0.7),1.25)
				if g.mode=="dying":
					g.scenes.fallen(g)
				else:
					g.art.hero(g,g.pos,g.look,g.t,g.motion.length()>0,g.action,clampf(g.act_time/g.act_len,0,1),g.kit.gear)
					Art.invocation(g)
					if g.kit.bandage_time>0:
						g.draw_arc(g.pos+UP*11,20,-PI/2,TAU*(1-g.kit.bandage_time/3)-PI/2,36,g.MINT,2)
				subjects.append([g.pos,12,32,0])
			1: g.world.draw_prop(g,obj,g.t,subjects)
			2:
				creature(g,obj)
				if obj.kind!="hare": subjects.append([obj.pos,13 if obj.boss else 7,24 if obj.boss else 16,obj.phase])
			3: drop(g,obj)
	var expanded = view.grow(48)
	for shot in g.shots:
		if not shot.hostile and expanded.has_point(shot.pos): Art.projectile(g,shot)
	fractures.air(g)
	var flashes = 0
	for s in strokes:
		if s.kind in ["ring","trail","rune","rime","splash","blossom","hex","sigil","web"]: continue
		if s.kind=="contact":
			flashes += 1
			if flashes>(5 if g.options.low else 13): continue
		paint(g,s)
	for s in sparks:
		if not expanded.has_point(s.p): continue
		var col = Color(s.color,minf(s.ttl*7,1))
		var at = s.p.round()
		if not g.options.low and s.vel.length_squared()>2200 and s.ttl>0.12:
			var tail = (at-s.vel*0.052).round()
			g.draw_line(tail,at,Color(col,0.64),s.size*0.7)
			g.draw_rect(Rect2(at,Vector2.ONE*minf(2,s.size)),col.lightened(0.38))
		else:
			g.draw_rect(Rect2(at,Vector2.ONE*s.size),col)
	for shot in g.shots:
		if shot.hostile and expanded.has_point(shot.pos): Art.projectile(g,shot)
	g.world.weather(g,view,g.t)
	g.draw_set_transform(Vector2.ZERO)
	if g.below: g.world.darkness(g)
	for label in tags:
		var p = ((label.pos+offset)*2).round()
		var alpha = minf(label.ttl*5,1)
		var size = 17
		if label.important:size = 21 if label.ttl>0.52 else 19
		g.draw_string_outline(g.ui_font,p-Vector2(64,0),label.text,HORIZONTAL_ALIGNMENT_CENTER,128,size,5,Color(g.INK,alpha))
		g.draw_string(g.ui_font,p-Vector2(64,0),label.text,HORIZONTAL_ALIGNMENT_CENTER,128,size,Color(label.color,alpha))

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

func creature(g,e):
	var progress = 0.0
	var act = ""
	if e.wind>0:
		act = "tell"
		progress = 1-e.wind/e.duration
	elif e.recover>0:
		act = "hit"
		progress = 1-e.recover/(0.39 if e.boss else 0.18)
	var p = e.pos
	var glare = clampf(e.flash*9,0,1)
	g.art.monster(g,p,e.kind,e.dir,g.t+e.phase,e.walk,act,progress,0.74*glare*glare)
	if e.get("daze",0)>0:
		for j in 3:
			var phase = g.t*14+j*TAU/3
			var star = p+Vector2(8*cos(phase),3*sin(phase)-e.r*2-12)
			g.draw_rect(Rect2(star-Vector2(2,0),Vector2(5,1)),g.GOLD)
			g.draw_rect(Rect2(star-Vector2(0,2),Vector2(1,5)),g.WHITE)
	if not e.boss and e.hp<e.max:
		var b = p+Vector2(-9,-26)
		g.draw_rect(Rect2(b,Vector2(18,3)),g.INK)
		g.draw_rect(Rect2(b+Vector2.ONE,Vector2(16*e.hp/e.max,1)),g.RED)
	if e.bunch>0 or e.freeze>0 or e.shock>0 or e.burn>0:
		var radius = e.r+4
		if e.bunch>0:
			# An opening in the enemy's guard, ready for a finisher.
			for i in 3:
				var a = g.t*3.5+i*TAU/3
				var v = Vector2.from_angle(a)*radius
				var point = p+v*Vector2(1,0.45)
				var edge = v.orthogonal()*Vector2(0.34,0.16)
				g.draw_polyline(PackedVector2Array([point-edge,point+UP*2,point+edge]),g.MINT,1.7)
		if e.freeze>0:
			for i in range(-1,2):
				var at = p+Vector2(i*radius*0.71,1)
				var chill = minf(1,e.freeze*6)
				Art.Spells.crystal(g,at,UP.rotated(i*0.39),(7+abs(i)*5)*chill,3*chill,0.85,g.t*13+i)
		elif e.burn>0:
			for i in 3:
				var rise = fposmod(g.t*1.76+i*0.33+e.phase,1.0)
				var at = p+UP*rise*15+Vector2(6*sin(i*2+e.phase+rise),0)
				if i==0 and not g.options.low:
					Art.flame(g,p+UP,UP,8+sin(g.t*13)*2,Color("ff7033"),0.85,g.t*20)
				g.draw_line(at,at+UP*(4-2*rise),Color("ff7537"),2)
				g.draw_rect(Rect2(at.round(),Vector2.ONE*2),g.GOLD)
		elif e.shock>0:
			for i in [-1,1]:
				var at = p+Vector2(i*radius,-6+2*sin(g.t*27+e.phase))
				g.draw_polyline(PackedVector2Array([at+UP*6,at+Vector2(-2,1),at+Vector2(2,-1),at-UP*6]),Color("e4aeff"),1.4)

func paint(g,s):
	var k = 1.0-s.ttl/s.time
	var p = s.p
	var color = Color(s.color,1.0-k)
	match s.kind:
		"wake_fire","wake_frost","wake_lightning":
			var reach = s.r*(1-k)
			if s.kind=="wake_lightning":
				Art.Spells.current(g,p,s.dir,reach,s.angle,g.t*18,1-k)
			else:
				Art.Spells.wake(g,p,s.dir,reach,s.angle,g.t*18,1-k,"frost" if s.kind=="wake_frost" else "fire")
		"rime":
			var spread = smoothstep(0,0.36,k)
			Art.Spells.snowflake(g,p,s.dir.rotated(0.25),s.r*0.81*spread,0.62*(1-k*k))
		"inferno","thunder":
			Art.Spells.detonation(g,s,k)
		"shatter":
			Art.Spells.shatter(g,s,k)
		"contact":
			Art.collision(g,s,k)
		"muzzle":
			Art.muzzle(g,s,k)
		"steam":
			Art.smoke(g,p+s.dir*k*15+UP*8,4+k*s.r,Color("e6f3ff",0.65*(1-k)))
		"flame":
			var base = p+UP*11*k
			Art.glow(g,base,14,color,0.61*(1-k))
			Art.flame(g,base,UP,s.r*(1-k*k),color,1-k,g.t*21+p.x)
		"trail":
			if not g.options.low:
				var start = p-s.dir*21*(1-k)
				g.draw_line(start,p,Color(color,0.24*(1-k)),4.5)
				Art.star(g,start+UP*sin(k*9+p.x)*6,2,Color(g.WHITE,1-k))
			for i in range(-1,2):
				if i!=0 and g.options.low:continue
				var start = p+s.dir.orthogonal()*i*(6+k*3)+UP*sin(k*PI+i)
				Art.shard(g,start,s.dir,19*(1-k),6,2.7,Color(color,0.49*(1-k)))
		"line":
			g.draw_line(p,p+s.dir,Color(color,0.35*(1-k)),4*(1-k)+1)
			g.draw_line(p,p+s.dir,color,1.6)
			if not g.options.low:
				var at = p+s.dir*minf(k*1.46,1)
				Art.star(g,at,3,Color(g.WHITE,1-k))
		"spark":
			var end = p+s.dir
			if not g.options.low:
				g.draw_line(p,end,Color(color,0.26*(1-k)),6*(1-k)+0.4)
				if int(s.angle)%3==0 and s.dir.length_squared()>9:
					var fork = s.dir.rotated(1.3)
					g.draw_polyline(PackedVector2Array([p,p+fork*0.58,p+fork*0.73+s.dir*0.38,p+fork+s.dir*0.39]),color,1.2)
			g.draw_line(p,end,color,2.7*(1-k)+0.36)
			g.draw_line(p,end,Color(g.WHITE,1-k),1.1)
		"ring":
			Art.pulse(g,s,k)
		"arc","slash","sweep","slam","cleave","chop","brand","trip","hook","bite":
			Art.swing(g,s,k)
		"lance":
			Art.lance(g,s,k)
		"blossom":
			Art.blossom(g,s,k)
		"spall":
			Art.scatter(g,s,k)
		"release":
			var n = s.dir.orthogonal()
			for i in [-1,1]:
				var root = p+s.dir*k*9+n*i*s.r*k
				Art.shard(g,root,s.dir.rotated(i*0.56),7,4,1.9,color)
		"rune","hex","sigil","web":
			Art.circle(g,s,k)
		"thorns","pike","chain","claws","collapse":
			Art.erupt(g,s,k)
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
