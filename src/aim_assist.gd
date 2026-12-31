extends RefCounted
## Evaluate only the strike being released. Never drag the reticle between attacks.
const LIMIT = {"gun":2, "bow":5, "crossbow":5, "staff":7, "spear":6}
const SPECIAL_REACH = {
	"skewer":150, "longshot":386, "wildfire":213, "fuse_bolt":313,
	"net":222, "blast":99, "cannon":299, "cataclysm":238, "gravity":96,
	"spellwave":166, "quake":107
}
# Same reach and half-angle as the corresponding area attacks.
const SWINGS = {"slam":[85,0.86], "sweep":[74,2.05], "hook":[95,1.43], "cleave":[79,1.31], "trip":[91,1.92]}

static func heading(g) -> Vector2:
	var move = g.action
	if g.pointing or move in ["dash","blink","nova","whirl","tremor","seal"]:
		return g.look
	if move=="gravity" and g.fight.gravity_ground!=null:
		return g.look
	var kind = g.kit.gear.weapon.kind
	var spec = g.fight.WEAPONS[kind]
	var limit = deg_to_rad(LIMIT.get(kind,6))
	if SWINGS.has(move):
		return swing(g,SWINGS[move][0],SWINGS[move][1]+0.08,limit)
	if move==spec[0] and kind in ["sword","axe","hammer","blade"]:
		return swing(g,spec[2],spec[3]+0.08,limit)
	var reach = SPECIAL_REACH.get(move,spec[2])
	if move==spec[0] and kind in g.fight.RANGED:
		reach = spec[2]*(0.38 if kind=="gun" else 1.04)
	return shot(g,kind,reach,limit)

static func clear(g,end:Vector2) -> bool:
	# Prop and tile collision rules match friendly missiles, including water.
	var start:Vector2 = g.pos
	for p in g.nearby:
		if p.hp<=0 or p.get("immutable",false): continue
		var near = Geometry2D.get_closest_point_to_segment(p.pos,start,end)
		if near.distance_squared_to(p.pos)<(p.r+2)*(p.r+2): return false
	var count = ceili(start.distance_to(end)/5.0)
	for i in range(1,count+1):
		if g.world.blocked(start.lerp(end,float(i)/count),1): return false
	return true

static func swing(g,reach:float,half:float,limit:float) -> Vector2:
	# Count only enemies at the arc boundaries. Prefer the smallest correction
	# that adds hits. If the manual swing covers as many, leave it alone.
	var edges = []
	var turns = []
	var direct = 0
	for e in g.enemies:
		if e.hp<=0 or e.kind=="hare": continue
		var delta:Vector2 = e.pos-g.pos
		if delta.length_squared()>(reach+e.r)*(reach+e.r) or delta.length_squared()<=144: continue
		var angle = g.look.angle_to(delta)
		var margin = absf(angle)-half
		if absf(margin)>limit or not clear(g,e.pos): continue
		edges.append(angle)
		if margin<=0: direct += 1
		else: turns.append(signf(angle)*minf(margin+0.001,limit))
	var best = 0.0
	var hits = direct
	for turn in turns:
		var count = 0
		for angle in edges:
			if absf(angle-turn)<=half: count += 1
		if count>hits or (count==hits and absf(turn)<absf(best)):
			best = turn
			hits = count
	return g.look.rotated(best) if best!=0 else g.look

static func shot(g,kind:String,reach:float,limit:float) -> Vector2:
	var visible = Rect2(g.cam-g.HALF,g.HALF*2)
	var targets = []
	for e in g.enemies:
		if e.hp<=0 or e.kind=="hare" or not visible.has_point(e.pos): continue
		var delta:Vector2 = e.pos-g.pos
		if delta.length_squared()>reach*reach or delta.length_squared()<=144: continue
		var error = absf(g.look.angle_to(delta))
		if error>limit or not clear(g,e.pos): continue
		# Do not trade an exact shot for a more crowded lane.
		if error<0.001: return g.look
		targets.append(delta)
	var best = g.look
	var score = -INF
	for target in targets:
		var dir = target.normalized()
		var weight = 1.0-absf(g.look.angle_to(target))/limit-0.12*target.length()/reach
		if kind in ["spear","staff"]:
			for other in targets:
				if other==target: continue
				if kind=="spear" and absf(dir.cross(other))<8: weight += 0.45
				if kind=="staff" and other.distance_squared_to(target)<31*31: weight += 0.36
		if weight>score:
			best = dir
			score = weight
	return best
