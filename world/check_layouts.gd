extends SceneTree
## Run with godot --headless --script world/check_layouts.gd.
## Surface connectivity, saved object order and depth-specific layouts.
const WORLD = preload("res://world/world.gd")
var world = WORLD.new()
var errors = 0
var layouts = 0
var entry_tiles = {}
var minimum = 9999
var maximum = 0

func _initialize():
	for i in range(5):
		entry_tiles[WORLD.ART["threshold%d"%i]] = true
		_check(WORLD.OBJECTS[WORLD.FACADES[i]][1]>WORLD.OBJECTS.tree[1],"Weak structure")
	_check(entry_tiles.size()==5,"Entrances need distinct ground markers")
	_check(WORLD.OBJECTS.tree[1]>WORLD.OBJECTS.barrel[1]*4,"Weak tree")
	for k in range(12):
		for region in range(5):
			var map_seed = k*1583+region
			var paths = {}
			var titles = {}
			for depth in range(4):
				var entrances = []
				if depth==0:
					entrances = [[],[region],[region,(region+1)%5]][k%3]
				world.build(region,depth>0,map_seed,depth,entrances)
				if depth>0:
					paths[str(world.route)] = true
					titles[world.floor_name] = true
				var start_errors = errors
				_verify(region,depth,map_seed,entrances)
				layouts+=1
				if errors>start_errors:
					print("Map %d floor %d seed %d"%[region,depth,map_seed])
			_check(paths.size()==3 and titles.size()==3,"Repeated floor or chapter title")
	if not errors:
		print("All %d layouts passed. Surface packs %d to %d."%[layouts,minimum,maximum])
	quit(1 if errors else 0)

func _verify(region: int, depth: int, map_seed: int, entrances: Array):
	_check(not world.blocked(world.start,8),"Start overlaps terrain.")
	var entrypoints = [world.start]
	for p in world.spawns:
		entrypoints.append(p)
		_check(not world.blocked(p,10),"Enemy group in blocked cell.")
		_check(world.start.distance_to(p)>=(170 if depth else 193),"Enemy group in starting clearing.")
	if depth:
		_check(world.spawns.size()>=6 and world.spawns.size()<=9,"Unexpected floor pack count.")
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
		minimum = mini(minimum,world.spawns.size())
		maximum = maxi(maximum,world.spawns.size())
		_check(world.spawns.size()>=12,"Sparse surface packs")
		_check(world.doors.size()==entrances.size(),"Unexpected door count.")
		_check(world.ruins.size()>=7,"Missing ruins.")
		var accessible = _flood()
		var destinations = []
		for door in world.doors:
			entrypoints.append(door.pos)
			destinations.append(door.region)
			_check(not world.blocked(door.pos,6),"Door in blocked terrain.")
			_check(door.pos.distance_to(world.start)>=550,"Door too near the clearing.")
			_check(accessible.has(Vector2i(door.pos/WORLD.TILE)),"Disconnected door.")
			for other in world.doors:
				if door.region==other.region: continue
				_check(other.pos.distance_to(door.pos)>900,"Doors too close.")
			for site in world.ruins:
				_check(door.pos.distance_to(site)>160,"Ruin on a doorstep.")
		_check(destinations==entrances,"Different destinations.")
		_check(world.props.filter(func(p): return p.kind=="ruin").size()==world.ruins.size(),"Missing ruin art.")
		_check(world.props.filter(func(p): return p.kind in WORLD.FACADES).size()==entrances.size(),"Missing entrance art.")
	for p in entrypoints:
		for obj in world.props:
			_check(obj.pos.distance_to(p)>=obj.r+6,"Clipped spawn.")
	var positions = []
	for obj in world.props:
		positions.append([obj.pos,obj.kind,obj.variant])
		_check(WORLD.ART.has(obj.tile),"Missing prop art.")
	world.build(region,depth>0,map_seed,depth,entrances)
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
