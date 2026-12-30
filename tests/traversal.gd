extends SceneTree
## Balance smoke test. Navigate the main lanes, attack with a starter weapon,
## and spend only earned resources. Surface travel is skipped between doors.
var g
const DT = 1.0/30
var frame = 0
var damage_taken = 0
var last_gate = 0

func _initialize():
	run.call_deferred()

func prepare():
	g.open_bag(true)
	if g.mode!="camp": return
	var kit = g.kit
	if kit.gear.weapon.kind!="staff":
		kit._select_item(1)
		kit._act("equip")
	for i in 3:
		kit._act("improve")
	kit.skills = true
	for node in ["might","vigor","nova","whirl","dash","blink","guard","tempo","might","vigor","guard","tempo","might","guard","vigor","tempo"]:
		kit.skill = node
		kit._act("train")
	g.stats = kit.stats()
	g.close_bag()

func pilot(goal):
	var nearest = INF
	var target = goal
	for e in g.enemies:
		if e.kind=="hare" or e.hp<=0: continue
		var sight = true
		for i in range(1,10):
			if g.world.blocked(g.pos.lerp(e.pos,i*0.1),3):
				sight = false
				break
		if not sight: continue
		var d = e.pos.distance_to(g.pos)
		if d<nearest:
			nearest = d
			target = e.pos
	var clear_path = false
	if nearest>115:
		for obj in g.nearby:
			if obj.hp>0 and g.pos.distance_to(obj.pos)<obj.r+12:
				target = obj.pos
				clear_path = true
				break
	var direction = g.pos.direction_to(target)
	g.mouse = (g.pos+direction*115-g.cam+Vector2(320,172))*2
	g.held_attack = nearest<172 or clear_path
	if g.action=="" and nearest<66:
		for move in ["sweep","slam","nova","whirl"]:
			if move in ["nova","whirl"] and not g.kit.ranks.has(move): continue
			if g.cooldown.get(move,0)<=0:
				g.fight.begin(g,move)
				break
	var danger = false
	for e in g.enemies:
		if e.wind>0 and e.wind<0.16 and e.pos.distance_to(g.pos)<115: danger = true
	if danger and g.cooldown.get("dash",0)<=0:
		g.motion = direction.orthogonal()
		g.fight.begin(g,"dash")
	if g.action!="dash":
		var dir = g.pos.direction_to(goal)
		if g.below:
			var lane = Geometry2D.get_closest_point_to_segment(g.pos,g.world.route[last_gate],goal)
			if lane.distance_to(g.pos)>26:
				dir = g.pos.direction_to(lane)
		if nearest<115:
			dir = direction.orthogonal() if nearest>52 else -direction
		g.pos = g.walk(g.pos,dir*g.stats.speed*DT*85,6)
	var prev = g.hp
	g.tick(DT)
	damage_taken += maxi(0,roundi(prev-g.hp))
	frame += 1

func run():
	g = preload("res://game.tscn").instantiate()
	g.testing = true
	g.save_path = "user://daybreak-traversal-test.save"
	root.add_child(g)
	g.set_process(false)
	g.rng.seed = 31337
	g.travel(0,false)
	for dungeon in range(5):
		prepare()
		for door in g.world.doors:
			if door.region==dungeon:
				g.pos = door.pos
				break
		g.interact()
		prepare()
		var gate = 1
		var start = frame
		while g.mode=="play" and g.boss and frame-start<5400:
			var goal = g.world.route[gate]
			if g.pos.distance_to(goal)<24 and gate<g.world.route.size()-1: gate += 1
			last_gate = gate-1
			pilot(goal)
		print(g.world.dungeon_names[dungeon],"   seconds ",(frame-start)/30,"   total foes ",g.kills,"   damage taken ",damage_taken,"   XP ",g.kit.xp)
		if g.mode!="play" or g.boss:
			print("Stopped at chamber ",gate," with ",g.hp," HP, target distance ",g.pos.distance_to(g.world.route[gate]))
			print(g.pos," -> ",g.world.route[gate]," last ",g.world.route[gate-1])
			for enemy in g.enemies:
				if enemy.pos.distance_to(g.pos)<176: print(enemy.kind,enemy.pos, enemy.hp,enemy.active)
			for prop in g.nearby:
				if prop.pos.distance_to(g.pos)<34: print(prop)
			quit(1)
			return
		g.pos = g.world.arena
		for i in 3:
			g.interact()
			if not g.below: break
	prepare()
	g.summon()
	var start = frame
	while g.mode=="play" and frame-start<2700:
		pilot(g.boss.pos)
	print("Fear   seconds ",(frame-start)/30,"   total foes ",g.kills,"   HP ",g.hp,"   damage taken ",damage_taken,"   final mode ",g.mode)
	quit(0 if g.mode=="won" else 1)
