extends SceneTree
## Run with godot --headless --script world/check_layouts.gd.
## Exercise multiple seeds so pathing, collision, art and saved props agree.
const WORLD = preload("res://world/world.gd")
var world = WORLD.new()
var errors = 0

func _initialize():
	for k in range(20):
		for i in range(10):
			var region = i%5
			var underground = i>=5
			var map_seed = k*1583
			world.build(region,underground,map_seed)
			_verify(region,underground,map_seed)
			if errors:
				print("Map %d seed %d"%[i,map_seed])
	if not errors:
		print("All 200 map layouts passed.")
	quit(1 if errors else 0)

func _verify(region: int, below: bool, map_seed: int):
	_check(not world.blocked(world.start,8),"Start overlaps terrain.")
	_check(world.spawns.size()>=8,"Fewer than eight packs.")
	var entrypoints = [world.start]
	for p in world.spawns:
		entrypoints.append(p)
		_check(not world.blocked(p,10),"Enemy group in blocked cell.")
		_check(world.start.distance_to(p)>=125,"Enemy group in the starting clearing.")
	if below:
		_check(world.doors.is_empty(),"Surface door underground.")
		_check(world.route.front()==world.start and world.route.back()==world.arena,"Missing dungeon route.")
		for k in range(1,world.route.size()):
			var a = world.route[k-1]
			var b = world.route[k]
			for m in range(31):
				_check(not world.blocked(a.lerp(b,float(m)/30),10),"Broken dungeon path.")
			for obj in world.props:
				var d = obj.pos.distance_to(Geometry2D.get_closest_point_to_segment(obj.pos,a,b))
				_check(d>=obj.r+6,"Prop inside main lane.")
	else:
		var destinations = {}
		var accessible = _flood()
		for door in world.doors:
			entrypoints.append(door.pos)
			destinations[door.region] = true
			_check(not world.blocked(door.pos,6),"Door in blocked terrain.")
			_check(accessible.has(Vector2i(door.pos/WORLD.TILE)),"Disconnected door.")
		_check(destinations.size()==5,"One or more keys unreachable.")
	for p in entrypoints:
		for obj in world.props:
			_check(obj.pos.distance_to(p)>=obj.r+6,"Clipped spawn.")
	var positions = []
	for obj in world.props:
		positions.append([obj.pos,obj.kind,obj.variant])
		_check(WORLD.ART.has(obj.tile),"Missing prop art.")
	world.build(region,below,map_seed)
	_check(positions.size()==world.props.size(),"Different prop count on reload.")
	for i in range(mini(positions.size(),world.props.size())):
		var obj = world.props[i]
		_check(positions[i]==[obj.pos,obj.kind,obj.variant],"Changed prop order on reload.")

func _flood() -> Dictionary:
	var initial = Vector2i(world.start/WORLD.TILE)
	var queue = [initial]
	var seen = {initial:true}
	for cell in queue:
		for direction in WORLD.DIRS:
			var q = cell+direction
			if not seen.has(q) and not world.blocked(world._at(q),6):
				queue.append(q)
				seen[q] = true
	return seen

func _check(valid: bool,detail: String):
	if not valid:
		printerr(detail)
		errors += 1
