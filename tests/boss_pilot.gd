extends "res://src/game.gd"
## Test-only player. Decide at 10 Hz, moving through the usual eight-way
## controls and combat cooldowns. No direct writes to positions or health.
var steering := Vector2.ZERO
var follow_up := ""
var deadline := 0.0
var targets := []
var start_hp := []
var plan := "pack"
var waiting := 0.0
var bursts := 0
var caught := 0
var cleared_adds := 0

func read_motion():
	return steering

func reset_pilot():
	waiting = 0.0
	steering = Vector2.ZERO
	follow_up = ""
	targets.clear()
	bursts = 0
	caught = 0
	cleared_adds = 0

func ready_for(id):
	return cooldown.get(id,0)<=0

func threatened():
	# React to the footprint of a tell, not just a nearby windup.
	for e in enemies:
		if e.hp<=0 or e.wind<=0 or e.wind>0.16 or e.freeze>0 or e.stagger>0: continue
		match e.attack:
			"bind","vanish":
				if pos.distance_to(e.target)<e.reach+4: return true
			"rush","pounce":
				var nearest = Geometry2D.get_closest_point_to_segment(pos,e.pos,e.target)
				if pos.distance_to(nearest)<(26 if e.boss else 15): return true
			"quake","bite":
				if pos.distance_to(e.pos)<e.reach+3: return true
			"fan","ring":
				if pos.distance_to(e.pos)<22: return true
	for s in shots:
		if not s.hostile: continue
		var nearest = Geometry2D.get_closest_point_to_segment(pos,s.pos,s.pos+s.v*0.14)
		if pos.distance_to(nearest)<11: return true
	return false

func finish_count():
	if targets.is_empty(): return
	# Count distinct enemies hurt in this 1.5 s window, even if the
	# finisher consumed their marks. Incidental attacks can contribute.
	for i in targets.size():
		var e = targets[i]
		if e.hp<start_hp[i]: caught += 1
		if e.hp<=0: cleared_adds += 1
	bursts += 1
	targets.clear()

func decide():
	var staff = kit.gear.weapon.kind=="staff"
	var to_boss = pos.direction_to(boss.pos)
	var distance = pos.distance_to(boss.pos)
	var radius = 86 if staff else 38
	var adds = []
	var center = Vector2.ZERO
	for e in enemies:
		if e.boss or e.hp<=0 or pos.distance_to(e.pos)>70: continue
		adds.append(e)
		center += e.pos
	if adds: center /= adds.size()
	if targets and t>=deadline:
		finish_count()
		follow_up = ""
	# Orbit so that pursuers come into a single group behind us. Close
	# distance after a rush and keep aiming at Fear between packs.
	var tangent = to_boss.orthogonal()
	var travel_dir = tangent + to_boss*clampf((distance-radius)/13.0,-2,2)
	if distance>radius+28: travel_dir = to_boss
	if boss.wind>0 and boss.attack in ["bind","vanish","rush"]: travel_dir = tangent
	if walk(pos,travel_dir.normalized()*15,6).distance_to(pos)<6: travel_dir = -tangent
	steering = travel_dir.normalized().round().normalized()
	aim = to_boss
	held_attack = distance<(200 if staff else 61)
	if action=="dash": return
	if ready_for("dash") and invulnerable<0.08 and threatened():
		motion = tangent.round().normalized()
		fight.begin(self,"dash")
		return
	var control = fight.special_id(self,false)
	var heavy = fight.special_id(self,true)
	# The adaptive plan waits for a pack, but uses the opening before
	# a small group can surround us or the boss starts another cycle.
	waiting = waiting+0.1 if adds and targets.is_empty() else 0.0
	var grouped = adds.size()>=3 or (plan=="single" and adds)
	if plan=="adaptive" and adds:
		grouped = grouped or waiting>=0.8 or (adds.size()>=2 and boss.recover>0)
	if action=="" and targets.is_empty() and grouped:
		if ready_for(control) and ready_for(heavy):
			follow_up = heavy
			if staff:
				fight.begin(self,control,center.lerp(boss.pos,0.35))
			else:
				if kit.gear.weapon.kind=="sword": aim = pos.direction_to(center)
				fight.begin(self,control)
		elif ready_for("nova") and ready_for("whirl"):
			follow_up = "whirl"
			fight.begin(self,"nova")
		if follow_up!="":
			targets = adds
			start_hp = adds.map(func(e): return e.hp)
			deadline = t+1.5
	if follow_up!="":
		held_attack = false
		# Once gathered, hit through the group toward the boss.
		if action=="":
			fight.begin(self,follow_up)
			follow_up = ""
	if action==heavy or action==control:
		if adds and distance>56: aim = pos.direction_to(center)
		if action=="gravity": aim = pos.direction_to(fight.gravity_ground)
		if action=="cataclysm" and fight.moves.well:
			aim = pos.direction_to(fight.moves.well.pos)
