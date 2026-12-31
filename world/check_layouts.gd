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
	for region in range(5):
		for id in [region,5,6,7]:
			var kind = WORLD.FACADES[id]
			entry_tiles[WORLD.ART[kind+str(region)]] = true
			_check(WORLD.OBJECTS[kind][1]==9999,"Weak entrance")
	_check(entry_tiles.size()==20,"Missing native entrance art")
	_check(WORLD.OBJECTS.tree[1]>WORLD.OBJECTS.barrel[1]*4,"Weak tree")
	for k in range(12):
		for region in range(5):
			var map_seed = k*1583+region
			var paths = {}
			var titles = {}
			for depth in range(7):
				var entrances = []
				if depth==0:
					entrances = [] if k%5==0 else [region,5,6,7]
				world.build(region,depth>0,map_seed,depth,entrances)
				if depth>0:
					paths[str(world.route)] = true
					titles[world.floor_name] = true
				var start_errors = errors
				_verify(region,depth,map_seed,entrances)
				layouts+=1
				if errors>start_errors:
					print("Map %d floor %d seed %d"%[region,depth,map_seed])
			_check(paths.size()==6 and titles.size()==6,"Repeated floor or chapter title")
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
		if depth<=3:
			_check(world.spawns.size()>=6 and world.spawns.size()<=9,"Unexpected floor pack count.")
		else:
			_check(world.spawns.size() in [4,5],"Unexpected lair pack count.")
			_check(world.floor_name==WORLD.LAIRS[depth-4],"Lair title.")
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
		_check(world.ruins.size()==9-entrances.size(),"Missing ruins.")
		var species = {}
		for obj in world.props:
			if obj.kind=="tree": species[obj.variant] = true
			_check(obj.kind not in ["barrel","crate","pot"],"Misplaced surface storage")
		_check(species.size()>=6 and world._groves.size()>=12,"Sparse forest")
		var accessible = _flood()
		if region==2:
			entrypoints.append_array([world.secret,world.shore])
			_check(world.secret.distance_to(world.shore)>=40 and world.shore.is_finite(),"Missing pond")
			for step in range(13):
				var p = world.shore.lerp(world.secret,step/12.0)
				_check(not world.blocked(p,8),"Pond obstructed")
				_check(accessible.has(Vector2i(p/WORLD.TILE)),"Disconnected pond")
			_check(not world._open(Vector2i(world.secret/WORLD.TILE)),"Secret is dry")
		var destinations = []
		for door in world.doors:
			entrypoints.append(door.pos)
			destinations.append(door.region)
			_check(not world.blocked(door.pos,6),"Door in blocked terrain.")
			_check(door.pos.distance_to(world.start)>=550,"Door too near the clearing.")
			_check(accessible.has(Vector2i(door.pos/WORLD.TILE)),"Disconnected door.")
			for other in world.doors:
				if door.region==other.region: continue
				_check(other.pos.distance_to(door.pos)>610,"Doors too close.")
			for site in world.ruins:
				_check(door.pos.distance_to(site)>160,"Ruin on a doorstep.")
		_check(destinations==entrances,"Different destinations.")
		_check(world.props.filter(func(p): return p.kind=="ruin").size()==world.ruins.size(),"Missing ruin art.")
		_check(world.props.filter(func(p): return p.kind in WORLD.FACADES).size()==entrances.size(),"Missing entrance art.")
	if region!=2 or depth:
		_check(world.secret==Vector2.INF and world.shore==Vector2.INF,"Wrong area has secret")
	var chests = world.props.filter(func(p): return p.kind=="chest")
	_check(chests.size()==(1 if depth else 3),"Missing treasure")
	var hidden = 0
	for obj in chests:
		_check(not obj.opened and obj.reward==(depth>=4),"Incorrect chest reward")
		if obj.reward:
			_check(obj.hidden_by==-1 and absf(obj.pos.distance_to(world.arena)-34)<1,"Lair chest blocked")
		if obj.hidden_by>=0:
			var cover = world.props[obj.hidden_by]
			_check(not cover.immutable and cover.pos.y>obj.pos.y and cover.pos.distance_to(obj.pos)<16,"Obstruction missing")
			hidden+=1
	_check(hidden==(0 if depth>=4 else (1 if depth else 2)),"Unexpected hidden chest count")
	for p in entrypoints:
		for obj in world.props:
			_check(obj.pos.distance_to(p)>=obj.r+6,"Clipped spawn.")
	var positions = []
	for obj in world.props:
		positions.append([obj.pos,obj.kind,obj.variant,obj.get("hidden_by",-1)])
		if obj.kind in WORLD.FACADES or obj.kind=="chest":
			_check(obj.immutable and obj.hp==9999,"Breakable entrance or chest")
		else:
			for stage in [1,2,3]:
				_check(WORLD.ART.has(obj.tile+"_hit"+str(stage)),"Missing damage art")
		_check(WORLD.ART.has(obj.tile),"Missing prop art.")
	world.build(region,depth>0,map_seed,depth,entrances)
	_check(positions.size()==world.props.size(),"Different prop count on reload.")
	for i in range(mini(positions.size(),world.props.size())):
		var obj = world.props[i]
		_check(positions[i]==[obj.pos,obj.kind,obj.variant,obj.get("hidden_by",-1)],"Changed prop order on reload.")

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
