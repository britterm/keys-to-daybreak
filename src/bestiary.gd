extends RefCounted

# The first animal of each pack is its swarmer. Packs never borrow wildlife
# from another region. The last is a ranged specialist.
const PACKS = [
	["mite","wolf","slime","beetle","thistle"],
	["bat","shade","marrow","gargoyle","chorister"],
	["sporecap","bogjaw","mireling","morel","wisp"],
	["coalbug","ashhound","slagback","flue","imp"],
	["shardling","lynx","geode","echo","oracle"]]

# HP, movement speed, damage, weakness, resistance. Existing creatures retain
# their original stats in combat.gd, including ones in older saved scenes.
const DATA = {
	"thistle":[43,44,10,"fire","pierce"],
	"marrow":[55,83,14,"blunt","pierce"],
	"gargoyle":[87,50,18,"lightning","slash"],
	"chorister":[46,49,12,"pierce","frost"],
	"sporecap":[30,76,9,"slash","lightning"],
	"bogjaw":[69,68,15,"frost","fire"],
	"mireling":[58,73,14,"fire","blunt"],
	"morel":[73,46,13,"pierce","frost"],
	"coalbug":[35,80,10,"blunt","fire"],
	"ashhound":[65,90,15,"frost","fire"],
	"slagback":[93,47,19,"blunt","slash"],
	"flue":[56,57,13,"lightning","fire"],
	"shardling":[33,86,9,"slash","frost"],
	"lynx":[66,87,16,"pierce","lightning"],
	"geode":[89,53,17,"blunt","pierce"],
	"echo":[53,75,14,"lightning","slash"],
	"oracle":[51,55,13,"fire","frost"]}

const ROLES = {
	"thistle":"imp","marrow":"wolf","gargoyle":"beetle","chorister":"wisp",
	"sporecap":"mite","bogjaw":"wolf","mireling":"shade","morel":"slime",
	"coalbug":"mite","ashhound":"wolf","slagback":"beetle","flue":"slime",
	"shardling":"bat","lynx":"wolf","geode":"beetle","echo":"shade","oracle":"wisp"}

static func role(kind):
	return ROLES.get(kind,kind)

# Keep the direction of aim separate from locomotion. A flanker always faces
# its target, so a committed lunge cannot track dodges during the warning.
static func steer(g,e,dir,dist):
	match e.kind:
		"thistle": return dir*0.53 if dist>105 else dir
		"marrow":
			# Back out of the scrum after biting, then leap in again.
			if e.step>0 and e.step%2==0 and e.cool>0.12 and dist<58:
				return -dir
		"gargoyle": return dir*(0.55 if e.step%2==0 else 1.0)
		"chorister": return dir.rotated(0.69*sin(g.t*1.7+e.phase))
		"sporecap": return dir*(0.79+0.21*cos(g.t*12+e.phase))
		"bogjaw": return dir*(0.73+0.25*cos(g.t*7+e.phase))
		"mireling": return dir.rotated(sin(g.t*4+e.phase)*0.91 if dist>29 else 0.0)
		"coalbug": return e.dir if dist<71 else dir.rotated(sin(g.t*8+e.phase)*0.37)
		"ashhound":
			if dist>45: return dir.rotated(0.47 if e.step%2 else -0.47)
		"flue": return dir.rotated(0.72 if e.phase>PI else -0.72)
		"shardling": return dir.rotated(0.41*signf(sin(g.t*5+e.phase))) if dist>58 else dir
		"lynx":
			if dist>38: return dir.rotated(0.86 if e.phase>PI else -0.86)
		"echo": return dir.rotated(sin(g.t*3+e.phase)*0.67)
		"oracle": return dir.rotated(0.62 if e.step%2 else -0.62)
	return dir

# All attacks reuse an existing danger marker. Offsets are fixed now, before
# the windup, and every hit below is resolved against the visible position.
static func telegraph(g,e):
	match e.kind:
		"thistle":
			e.duration = 0.59
			e.attack = "fan"
		"marrow":
			if e.attack=="pounce":
				e.duration = 0.49
				e.target += e.dir*20
		"gargoyle":
			if e.attack=="pounce":
				e.target = g.pos+e.dir*10
				if g.world.blocked(e.target,e.r): e.target = g.pos
				e.attack = "vanish" if not g.world.blocked(e.target,e.r) else "bind"
				e.reach = 29
				e.duration = 0.74
		"chorister":
			e.duration = 0.76
			if e.step%2: e.attack = "ring"
			e.reach = 35
		"sporecap":
			e.duration = 0.36
			e.reach = 27
		"bogjaw":
			if e.attack=="pounce":
				e.attack = "bind"
				e.target = g.pos
				e.reach = 21
				e.duration = 0.5
		"mireling":
			if e.attack=="vanish":
				var flank = g.pos+e.dir.orthogonal()*(14 if e.phase>PI else -14)
				if not g.world.blocked(flank,e.r): e.target = flank
				e.duration = 0.48
				e.reach = 22
		"morel":
			if e.attack=="ring":
				e.duration = 0.68
				e.reach = 36
		"coalbug":
			if e.step%2==0:
				e.reach = 31
				e.duration = 0.49
		"ashhound":
			if e.attack=="pounce":
				e.target += e.dir*31
				e.duration = 0.51
		"slagback":
			if e.attack=="bite":
				e.duration = 0.64
				e.reach = 43
		"flue":
			if e.attack=="ring":
				e.attack = "bind"
				e.duration = 0.61
				e.reach = 29
		"shardling":
			if e.attack=="pounce":
				e.target += e.dir.orthogonal()*(8 if e.phase>PI else -8)
				e.duration = 0.45
		"lynx":
			if e.attack=="pounce":
				# Aim ahead to punish predictable circling.
				e.target += g.motion*23
				e.duration = 0.43
		"geode":
			if e.attack=="pounce":
				e.attack = "fan"
				e.target = g.pos
				e.duration = 0.72
		"echo":
			if e.attack=="vanish":
				e.target = g.pos
				e.duration = 0.61
				e.reach = 24
			elif e.step%3==2 and e.has("origin") and not g.world.blocked(e.origin,e.r):
				e.attack = "vanish"
				e.duration = 0.42
				e.target = e.origin
				e.reach = 25
		"oracle":
			if e.step%2:
				e.target += g.motion*26
				e.reach = 30
			else:
				e.attack = "spit"
				e.duration = 0.62

static func _volley(g,e,damage,count,arc,speed,element):
	for i in count:
		var angle = (i-(count-1)*0.5)*arc
		g.fight.shoot(g,e.pos,e.dir.rotated(angle)*speed,damage,element,"orb",true)

static func _zone(g,e,at,damage,col):
	g.fx.ring(at,e.reach,col)
	g.fx.burst(at,col,7,56)
	if g.pos.distance_squared_to(at)<=e.reach*e.reach:
		g.fight.harm(g,damage,e.dir)

# Return true only when this species replaces the normal attack entirely.
static func unleash(g,e,damage):
	match e.kind:
		"thistle":
			_volley(g,e,damage*0.91,3,0.36,135,"pierce")
			e.v = -e.dir*138
			g.fx.burst(e.pos,Color("bedd63"),5,39)
			return true
		"marrow":
			if e.attack=="bite": e.cool = 0.56
		"gargoyle":
			if e.attack=="vanish":
				e.recover = 0.52
				g.fx.impact(e.target,e.reach,Color("bdac99"))
		"chorister":
			if e.attack=="ring":
				_volley(g,e,damage*0.81,7,TAU/7,109,"lightning")
				g.fx.ring(e.pos,e.reach,g.GOLD)
				return true
		"sporecap":
			e.v = -e.dir*114
			_zone(g,e,e.pos,damage,Color("c9fa78"))
			return true
		"bogjaw":
			if e.attack=="bind":
				g.fx.line_fx(e.pos,e.target,Color("ff779a"))
				g.fx.burst(e.target,Color("91edc5"),6,34)
		"mireling":
			if e.attack=="vanish": e.cool = 0.45
		"morel":
			if e.attack=="ring":
				_volley(g,e,damage*0.8,5,TAU/5,77,"frost")
				_volley(g,e,damage*0.8,3,0.28,141,"frost")
				g.fx.burst(e.pos,Color("6affbf"),11,58)
				return true
		"coalbug":
			if e.step%2==0:
				_zone(g,e,e.pos,damage,Color("ff7748"))
				e.recover = 0.47
				return true
		"ashhound":
			if e.attack=="pounce":
				g.fx.stroke("flame",e.pos,Vector2.UP,16,Color("ff7731"),0.28)
				e.cool = 0.52
		"slagback":
			if e.attack=="bite":
				g.fx.impact(e.pos,e.reach,Color("ff9d54"))
				e.recover = 0.56
		"flue":
			if e.attack=="bind":
				g.fx.stroke("flame",e.target,Vector2.UP,34,Color("ff8c38"),0.44)
				_zone(g,e,e.target,damage,Color("ff853a"))
				return true
		"shardling":
			if e.attack=="pounce": e.v = e.dir.orthogonal()*(144 if e.phase>PI else -144)
		"lynx":
			if e.attack=="bite":
				e.v = -e.dir*217
				e.cool = 0.53
		"geode":
			if e.attack=="fan":
				_volley(g,e,damage*0.79,5,0.24,126,"pierce")
				g.fx.burst(e.pos,Color("cc9bff"),9,43)
				e.cool = 1.08
				return true
		"echo":
			if e.attack=="vanish":
				e.origin = e.pos
				g.fx.line_fx(e.pos,e.target,Color("ad94ff"))
				e.cool = 0.51
		"oracle":
			if e.attack=="spit":
				for speed in [92,173]:
					_volley(g,e,damage*0.89,1,0.0,speed,"frost")
				return true
	return false
