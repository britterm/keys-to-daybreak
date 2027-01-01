extends SceneTree
## Navigate three floors at 30 ticks per second, using earned XP and parts.
## Pass -- --match to compare stationary and nearest-target movement against Fear.
## Use -- --tactics to compare different pack sizes with the boss-focused pilot.
const Catalog = preload("res://camp/catalog.gd")
var g
const DT = 1.0/30
var frame = 0
var damage_taken = 0
var last_gate = 0

func _initialize():
	run.call_deferred()

func prepare():
	if g.kit.camps==0: g.kit.make("camp")
	g.open_bag(true)
	if g.mode!="camp": return
	var kit = g.kit
	if kit.gear.weapon.kind!="staff":
		kit._select_item(1)
		kit._act("equip")
	while kit.bag:
		kit._select_item(0)
		kit._act("salvage")
		if kit.confirm: kit._act("salvage")
	kit._select_slot("weapon")
	for i in 3:
		kit._act("improve")
	kit.skills = true
	for node in ["vigor","nova","might","whirl"]:
		if kit.ranks.has(node): continue
		kit.skill = node
		if kit._act("train")!="buy": break
	var previous = g.stats.hp
	g.stats = kit.stats()
	g.hp += g.stats.hp - previous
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
			if not obj.immutable and obj.hp>0 and g.pos.distance_to(obj.pos)<obj.r+12:
				target = obj.pos
				clear_path = true
				break
	var direction = g.pos.direction_to(target)
	if direction!=Vector2.ZERO: g.aim = direction
	g.held_attack = nearest<172 or clear_path
	if g.action=="" and nearest<66:
		for move in [g.fight.special_id(g,false),g.fight.special_id(g,true),"nova","whirl"]:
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
		if g.kit.gear.weapon.kind!="staff":
			dir = direction if nearest>40 else direction.orthogonal()
			if danger: dir = -direction
		elif nearest<115:
			dir = direction.orthogonal() if nearest>52 else -direction
		g.pos = g.walk(g.pos,dir*g.stats.speed*DT*85,6)
	var prev = g.hp
	g.tick(DT)
	damage_taken += maxi(0,roundi(prev-g.hp))
	frame += 1

func run():
	var tactics = "--tactics" in OS.get_cmdline_user_args()
	g = preload("res://tests/boss_pilot.gd").new() if tactics else preload("res://game.tscn").instantiate()
	g.testing = true
	g.save_path = "user://aspects-traversal-test.save"
	root.add_child(g)
	g.set_process(false)
	var passed = matches(tactics) if tactics or "--match" in OS.get_cmdline_user_args() else traverse()
	g.free()
	await process_frame
	quit(0 if passed else 1)

func traverse():
	g.rng.seed = 31337
	g.travel(3,false)
	g.wards = [5,6,7]
	g.kit.xp = 75
	# Supply the expedition with camp kits using actual gathering rolls.
	var rolls = g.rng.state
	for obj in g.world.props:
		if obj.kind in ["bush","tree","rock"]:
			g.fight.break_prop(g,obj,160)
			if g.kit.make("camp") and g.kit.camps>=6: break
	g.rng.state = rolls
	g.pos = g.world.doors[0].pos
	g.interact()
	prepare()
	for depth in range(1,4):
		if not g.below or g.depth!=depth: return false
		var gate = 1
		var start = frame
		while g.mode=="play" and frame-start<8100:
			var goal = g.world.route[gate]
			if g.pos.distance_to(goal)<24:
				if gate<g.world.route.size()-1: gate += 1
				elif not g.boss: break
			last_gate = gate-1
			if frame%10==0 and g.interactable().get("type")=="take":
				g.interact()
			if frame%30==0 and g.safe() and (g.hp<63 or g.kit.xp>=185 or (g.boss and gate==g.world.route.size()-1 and not g.rested)):
				prepare()
			pilot(goal)
		print(g.world.floor_name,"  seconds ",(frame-start)/30,"  foes ",g.kills,"  damage taken ",damage_taken,"  HP ",g.hp,"  unspent XP ",g.kit.xp)
		if g.mode!="play" or g.boss or g.pos.distance_to(g.world.arena)>=40:
			print("Stopped at chamber ",gate," at ",g.pos," heading to ",g.world.route[gate])
			return false
		prepare()
		for i in 4:
			g.interact()
			if g.mode=="bedside" or not g.below or g.depth!=depth: break
	if g.mode=="bedside": g.dream_step(g.bedside.END)
	return g.aspects.size()==1 and g.mode=="returning"

func matches(tactics):
	var wins = {}
	for strategy in (["single","pack","adaptive"] if tactics else ["still","nearest"]):
		wins[strategy] = 0
		if tactics: g.plan = strategy
		for weapon in ["sword","staff","blade"]:
			var victories = 0
			var waves = 0
			var bursts = 0
			var caught = 0
			var removed = 0
			for trial in 20:
				g.rng.seed = 3313+trial*89
				g.kit.reset()
				g.kit.ranks = {"vigor":2,"might":2,"nova":1,"dash":1,"whirl":1,"guard":2,"blink":1,"tempo":1}
				for slot in ["chest","legs","head","hands","cape","feet"]:
					var style = 1 if slot in ["chest","legs","head"] else 2
					g.kit.gear[slot] = Catalog.garment(slot,style,2 if slot in ["chest","feet"] else 0)
					g.kit.gear[slot].level = 2
				g.kit.gear.ring1 = Catalog.ring(0,1)
				g.kit.gear.ring2 = Catalog.ring(3,1)
				g.kit.gear.weapon = Catalog.weapon(weapon,2,"lightning")
				g.kit.gear.weapon.level = 3
				g.kit.gear.weapon.damage = Catalog.damage(g.kit.gear.weapon)
				g.stats = g.kit.stats()
				g.hp = g.stats.hp
				g.aspects = range(5)
				g.travel(0,false)
				g.enemies.clear()
				var b = g.fight.spawn(g,"fear",g.world.arena+Vector2.RIGHT*87)
				g.boss = b
				g.pos = b.pos-Vector2.RIGHT*87
				g.cam = b.pos
				g.refresh()
				if tactics: g.reset_pilot()
				for tick in 1800:
					if g.mode!="play" or b.hp<=0: break
					if tactics:
						if tick%3==0: g.decide()
						g.tick(DT)
					elif strategy=="nearest":
						pilot(g.world.arena)
					else:
						var direction = g.pos.direction_to(b.pos)
						if direction!=Vector2.ZERO: g.aim = direction
						g.held_attack = true
						g.tick(DT)
				if tactics:
					g.finish_count()
					bursts += g.bursts
					caught += g.caught
					removed += g.cleared_adds
				victories += int(b.hp<=0)
				waves += b.wave
			wins[strategy] += victories
			if tactics:
				print("Combos ",bursts,"  caught ",caught,"  killed ",removed)
			print(strategy,"  weapon ",weapon,"  wins ",victories,"/20  waves ",waves/20.0)
	if tactics: return wins.pack>0 and wins.adaptive>0
	return wins.still==0 and wins.nearest>0 and wins.nearest<60
