extends RefCounted
## Seeded overworld and underground maps. Geometry is generated once. All
## scenery shares one sheet so Godot can batch draws even as foliage moves.

const SHEET = preload("res://world/land.png")
const ART = preload("res://world/atlas.gd").SPRITES
const TILE = 24
const DIRS = [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]
const FACADES = ["mill","barrow","stump","mine","arch","well","cellar","den"]
const LAIRS = ["The Well Below","Root Cellar","The Fox Den"]
const LAIR_PLANS = [
	[[10,10],[25,10],[25,25],[12,25],[12,40],[29,40]],
	[[10,14],[24,14],[38,14],[38,29],[24,29],[24,43],[41,43]],
	[[10,30],[21,17],[34,22],[46,12],[58,23],[49,37],[65,38]]
]
# Mixed stands include tall birch, old spreading trees, willows, saplings
# and leafless snags. More common species appear twice.
const SPECIES = [
	[0,0,1,2,2,3,3,4,5,6,7],
	[0,1,2,3,3,4,4,5,6,6,7],
	[0,1,2,2,3,4,5,5,5,6,7,7],
	[0,0,1,1,2,2,3,4,6,7,7],
	[0,1,2,3,4,4,5,5,6,7]
]
const FLECK = [Color("ffe784"), Color("ffb645"), Color("8cfec8"), Color("ffeee6"), Color("ffacc1")]
const DUST = [Color("ffcb84"), Color("ded698"), Color("69ffd5"), Color("ff9939"), Color("95ceff")]
const WATER = [Color("93ead7"), Color("96d4cc"), Color("74b2c1"), Color("e0ffff"), Color("fbe5f4")]
const OBJECTS = { # radius, hit points
	"tree":[11,125], "rock":[12,92], "bush":[9,13], "crate":[9,25], "barrel":[8,20],
	"pot":[7,10], "relic":[11,36], "pillar":[11,96], "column":[10,84],
	"monument":[17,154], "ruin":[28,245],
	"post":[5,29], "sign":[5,24], "chest":[10,9999],
	"mill":[29,9999],"barrow":[29,9999],"stump":[25,9999],"mine":[30,9999],
	"arch":[25,9999],"well":[20,9999],"cellar":[25,9999],"den":[25,9999]
}
const FLOOR_NAMES = [
	["The Larder","Cooper's Walk","The Empty Hall"],
	["The Vigil","The Ossuary","Silent Choir"],
	["Moss Hollow","Spore Garden","The Deep Bloom"],
	["The Kilns","Slag Run","Heart of Ash"],
	["Splinter Hall","Broken Mirror","Violet Abyss"]
]
# Chamber centers in tiles. Each floor has a different layout. A seed determines
# its orientation, passages, side chambers and props. The last chamber on the
# first two floors is a landing. Only the last floor opens into a boss arena.
const PLANS = [
	[
		[[9,14],[23,14],[23,27],[36,27],[49,27],[49,39],[62,39],[76,39]],
		[[9,10],[9,23],[23,23],[23,36],[38,36],[38,23],[38,10],[53,10],[68,10]],
		[[9,27],[21,27],[33,27],[33,14],[46,14],[59,14],[59,28],[73,28],[86,28],[99,28]]
	],[
		[[9,39],[9,25],[9,11],[23,11],[37,11],[37,25],[52,25],[67,25]],
		[[9,39],[22,39],[35,39],[48,39],[48,25],[34,25],[20,25],[20,11],[35,11],[52,11]],
		[[10,12],[23,12],[36,12],[36,25],[36,38],[49,38],[62,38],[62,25],[62,12],[77,12],[91,12]]
	],[
		[[9,13],[21,22],[33,13],[45,23],[43,36],[56,41],[69,33],[82,23]],
		[[9,39],[19,28],[31,34],[45,28],[34,17],[46,9],[59,14],[68,27],[79,17]],
		[[9,30],[20,20],[33,22],[43,12],[57,12],[66,23],[59,35],[73,41],[86,34],[97,25]]
	],[
		[[9,10],[21,16],[32,25],[22,36],[36,41],[49,35],[63,30],[65,15]],
		[[9,31],[18,20],[28,10],[41,15],[52,24],[40,33],[51,42],[64,34],[76,23]],
		[[9,33],[21,30],[31,21],[32,9],[45,10],[58,14],[58,27],[48,37],[63,42],[77,38],[91,38]]
	],[
		[[9,26],[21,16],[35,11],[46,21],[34,31],[46,41],[60,36],[73,25]],
		[[9,11],[22,20],[10,31],[24,40],[38,30],[34,15],[48,10],[61,18],[71,30],[86,32]],
		[[9,13],[21,22],[23,35],[38,40],[50,30],[46,17],[59,10],[71,15],[75,28],[84,38],[98,38]]
	]
]

# v1.4 main routes. The atlas uses 24-pixel tiles. Every bend is a
# chamber, with space left between parallel stretches for secret alcoves.
const EXPANDED_PLANS = [
	[
		[[10,13],[25,13],[40,13],[40,28],[25,28],[25,43],[40,43],[55,43],[55,28],[70,28],[85,28]],
		[[10,10],[10,25],[25,25],[25,40],[40,40],[40,25],[40,10],[55,10],[70,10],[70,25],[70,40],[85,40],[100,40]],
		[[10,30],[25,30],[25,14],[40,14],[55,14],[55,30],[40,30],[40,46],[55,46],[70,46],[70,30],[85,30],[100,30]]
	],[
		[[10,43],[10,28],[10,13],[25,13],[40,13],[40,28],[40,43],[55,43],[70,43],[70,28],[70,13],[85,13]],
		[[10,43],[25,43],[40,43],[40,28],[25,28],[25,13],[40,13],[55,13],[70,13],[70,28],[55,28],[55,43],[70,43],[88,43]],
		[[10,10],[26,10],[42,10],[42,26],[26,26],[26,42],[26,58],[42,58],[58,58],[58,42],[58,26],[74,26],[90,26],[106,26]]
	],[
		[[10,14],[23,23],[35,12],[50,15],[57,30],[43,38],[29,41],[36,55],[52,56],[68,50],[81,40],[93,29]],
		[[10,42],[22,30],[35,37],[49,29],[37,16],[52,10],[68,16],[76,31],[66,45],[80,53],[94,42],[102,27],[115,18]],
		[[10,32],[22,20],[37,24],[47,11],[63,13],[72,26],[60,37],[44,42],[29,52],[45,60],[61,57],[76,50],[90,42],[102,29]]
	],[
		[[10,12],[24,19],[37,29],[25,40],[39,47],[54,40],[66,30],[55,18],[69,10],[83,17],[95,28],[87,41]],
		[[10,37],[22,26],[34,14],[49,20],[59,33],[46,44],[33,54],[49,61],[65,55],[80,47],[76,30],[87,17],[104,20]],
		[[10,33],[24,26],[36,14],[51,10],[67,14],[68,30],[52,34],[39,44],[51,57],[67,56],[82,50],[93,37],[85,22],[99,12],[114,20]]
	],[
		[[10,26],[22,15],[38,11],[49,23],[37,35],[24,46],[37,57],[53,52],[65,41],[65,24],[80,16],[93,27]],
		[[10,13],[24,23],[12,36],[25,48],[41,42],[44,24],[58,13],[73,22],[62,36],[56,53],[73,57],[89,49],[91,32],[104,21],[119,30]],
		[[10,13],[23,23],[26,40],[40,50],[53,39],[43,24],[56,13],[72,20],[75,37],[67,52],[83,59],[98,50],[90,33],[103,21],[118,29]]
	]
]
const EXPANDED_LAIRS = [
	[[10,10],[25,10],[25,25],[10,25],[10,40],[25,40],[40,40],[40,25],[56,25]],
	[[10,14],[25,14],[40,14],[40,30],[25,30],[25,46],[40,46],[56,46],[56,30],[73,30]],
	[[10,25],[23,14],[38,21],[51,10],[66,18],[55,32],[40,40],[54,53],[69,48],[81,39],[95,43]]
]

# The save stores props by index. Rebuild already visited v1.3 floors
# with their exact original map, random stream and furnishing order.
var legacy_layout = false
var surface_names = ["Sunveil Wood","Amber Hollow","Violet Fen","Frostpine Vale","Petalreach"]
var dungeon_names = ["Dustwood Cellars","Bellstone Catacombs","Glowcap Grotto","Cinder Vault","Prism Chasm"]
var lair_names = LAIRS
var floor_name = ""
var secret = Vector2.INF
var shore = Vector2.INF
var _wet = Vector2i(-1,-1)
var _groves: Array = []
var _webs: Array = []
var _friezes: Array = []
var ruins: Array = []
const DEEP_LIGHT = [Color(0.94,0.79,1.03),Color(0.79,1.05,1.02),Color(0.94,0.8,1.2),Color(1.18,0.8,0.83),Color(1.2,0.82,1.08)]
var _depth: int
var start: Vector2
var arena: Vector2
var bounds: Rect2
var doors: Array = []
var props: Array = []
var spawns: Array = []
var route: Array = []
var focus = Vector2.INF
var low_detail = false
var _region: int
var _below: bool
var _rng = RandomNumberGenerator.new()
var _size: Vector2i
var _passable = PackedByteArray()
var _tiles: Array = []
var _edges: Array = []
var _roads: Array = []
var _trail_cells = {}
var _shrubs: Array = [] # Indexed by tile row to cull offscreen foliage.
var _dust: Array = []
var _lamps: Array = []
var _ripples: Array = []
var _deep: Array = []
var _pool_life: Array = []
var _floor_marks: Array = []
var _groups = {}
var _glow = ""
var _wind = Color.WHITE
var _room_color: Color
var _sky: Color

func build(region: int, underground: bool, seed_value: int, depth: int = 0, entrances: Array = []) -> void:
	_region = region
	_below = underground
	_depth = clampi(depth,1,6) if underground else 0
	floor_name = ""
	if _depth: floor_name = LAIRS[_depth-4] if _depth>3 else FLOOR_NAMES[region][_depth-1]
	secret = Vector2.INF
	shore = Vector2.INF
	_wet = Vector2i(-1,-1)
	_rng.seed = seed_value
	for list in [doors, ruins, props, spawns, route, _groves, _webs, _friezes, _tiles, _edges, _roads, _shrubs, _dust, _lamps, _ripples, _deep, _pool_life, _floor_marks]:
		list.clear()
	_groups.clear()
	_trail_cells.clear()
	focus = Vector2.INF
	_glow = "aura%d" % region
	_room_color = DUST[region]
	_wind = FLECK[region]
	_sky = [Color("231923"),Color("1b192a"),Color("101628"),Color("361824"),Color("11132c")][region]
	_size = Vector2i(92,70)
	if underground:
		_size = Vector2i(_plan().back()[0]+13,53)
		if not legacy_layout:
			for room in _plan(): _size.y = maxi(_size.y,room[1]+12)
	bounds = Rect2(Vector2.ZERO, Vector2(_size)*TILE)
	for row in range(_size.y): _shrubs.append([])
	_passable.resize(_size.x*_size.y)
	_passable.fill(0 if underground else 1)
	if underground:
		_dungeon()
	else:
		_surface(entrances)
	_treasure()
	_tile_map()

func blocked(p: Vector2, r: float) -> bool:
	if p.x-r < 0 or p.y-r < 0 or p.x+r >= bounds.end.x or p.y+r >= bounds.end.y:
		return true
	var a = int((p.x-r)/TILE)
	var b = int((p.x+r)/TILE)
	for y in range(int((p.y-r)/TILE), int((p.y+r)/TILE)+1):
		var offset = y*_size.x
		for x in range(a,b+1):
			if not _passable[offset+x]:
				return true
	return false

func _open(tile: Vector2i) -> bool:
	if tile==_wet or tile.x < 0 or tile.y < 0 or tile.x >= _size.x or tile.y >= _size.y:
		return false
	return _passable[tile.x+tile.y*_size.x] != 0

func _choose(options: Array):
	return options[_rng.randi_range(0, options.size()-1)]

func _vec(x: int, y: int) -> Vector2:
	return Vector2(_rng.randi_range(-x,x),_rng.randi_range(-y,y))

func _at(cell: Vector2i) -> Vector2:
	return Vector2(cell*TILE)+Vector2(12,12)

func _carve(at: Vector2i, w: int, h: int, roundness: float) -> void:
	for j in range(-h,h+1):
		var y = at.y+j
		if y < 1 or y >= _size.y-1:
			continue
		for i in range(-w,w+1):
			var x = at.x+i
			if x < 1 or x >= _size.x-1:
				continue
			if Vector2(float(i)/w,float(j)/h).length_squared() <= roundness:
				_passable[x+y*_size.x] = 1

func _plan() -> Array:
	if not legacy_layout:
		return EXPANDED_LAIRS[_depth-4] if _depth>=4 else EXPANDED_PLANS[_region][_depth-1]
	return LAIR_PLANS[_depth-4] if _depth>=4 else PLANS[_region][_depth-1]

func _long_dungeon() -> Array:
	var plan = _plan()
	var corners = []
	var horiz = _rng.randf()>0.5
	var vert = _rng.randf()>0.5
	for i in plan.size():
		var room = Vector2i(plan[i][0],plan[i][1])
		if i>0 and i<plan.size()-1: room += Vector2i(_vec(1,1))
		if horiz: room.x = _size.x-1-room.x
		if vert: room.y = _size.y-1-room.y
		route.append(_at(room))
	var radius = [2.0,1.64,1.03,1.34,1.18][_region]
	var rotation = _rng.randi_range(0,4)
	for i in route.size():
		var room = Vector2i(route[i]/TILE)
		if i>0:
			var last = Vector2i(route[i-1]/TILE)
			var n = ceili(room.distance_to(last)*2)
			# Wide halls alternate with tight necks between chambers.
			var breadth = 3 if (i+rotation)%3==0 else 2
			for j in n:
				var p = Vector2(last).lerp(room,float(j)/n).round()
				_carve(Vector2i(p),breadth,breadth,1.12)
		if i==0 or i==route.size()-1:
			var arena_room = i>0 and _depth>=3
			_carve(room,9 if arena_room else 5,7 if arena_room else 4,radius)
			continue
		var style = (rotation+i+_depth)%5
		var w = [5,5,5,4,5][style]
		var h = [4,5,3,5,4][style]
		match style:
			0:
				# Transept with four arms. The recesses give ranged enemies cover.
				_carve(room,5,2,2)
				_carve(room,2,4,2)
			1:
				_carve(room,5,5,1.06)
			2:
				# Long gallery with paired niches.
				_carve(room,5,3,radius)
				_carve(room,2,5,1.25)
			3:
				# Two adjoining chambers split by short teeth of solid wall.
				for dy in [-2,2]: _carve(room+Vector2i(0,dy),4,3,1.02)
			4:
				_carve(room,w,h,radius)
		corners.append([route[i],w,h])
		if i%3==rotation%3:
			_side_chamber(i,corners)
	return corners

func _side_chamber(i: int,corners: Array) -> void:
	# Check the complete route before cutting a branch. A hidden room must
	# never connect two different stretches of the path around a bend.
	var p = route[i]
	var first = _rng.randi_range(0,7)
	for n in 8:
		var shift = Vector2i((Vector2.from_angle((n+first)*TAU/8)*9).round())
		var side = p+Vector2(shift*TILE)
		if not bounds.grow(-4*TILE).has_point(side): continue
		var clear = true
		for j in route.size():
			if j!=i and side.distance_squared_to(route[j])<pow((14 if j==route.size()-1 else 12)*TILE,2):
				clear = false
				break
			if j>0:
				var near = Geometry2D.get_closest_point_to_segment(side,route[j-1],route[j])
				if side.distance_squared_to(near)<pow(8.7*TILE,2):
					clear = false
					break
		if not clear: continue
		for room in corners:
			if room[1]==3 and side.distance_to(room[0])<9*TILE:
				clear = false
				break
		if not clear: continue
		for step in 10:
			_carve(Vector2i(p.lerp(side,step/10.0)/TILE),1,1,2)
		_carve(Vector2i(side/TILE),3,3,1.3)
		corners.append([side,3,3])
		return

func _legacy_dungeon() -> Array:
	var plan = _plan()
	var corners = []
	var horiz = _rng.randf() > 0.5
	var vert = _rng.randf() > 0.5
	var last: Vector2i
	for i in range(plan.size()):
		var room = Vector2i(plan[i][0],plan[i][1])
		if i > 0 and i < plan.size()-1:
			room += Vector2i(_vec(2 if _region > 1 else 1,2 if _region > 1 else 1))
		if horiz: room.x = _size.x-1-room.x
		if vert: room.y = _size.y-1-room.y
		var big = (_depth>=3 and i==plan.size()-1)
		var w = 9 if big else _rng.randi_range(4,6)
		var h = 7 if big else _rng.randi_range(3,5)
		var roundness = [2.0,1.64,1.03,1.34,1.18][_region]
		_carve(room,w,h,roundness)
		if i > 0:
			var length = int(Vector2(room-last).length()*2)
			var breadth = (2 if _depth==1 else (3 if _depth==2 else _rng.randi_range(2,3)))
			for j in range(length):
				var p = Vector2(last).lerp(Vector2(room),float(j)/length).round()
				_carve(Vector2i(p),breadth,breadth,1.15)
			if i%2 == 0 and i<plan.size()-1 and _depth<=3:
				# Pocket rooms for salvage off the main line.
				var branch = Vector2(room-last).orthogonal().normalized()*_choose([-1,1])
				var side = room+Vector2i((branch*8).round())
				side = side.clamp(Vector2i(5,5),_size-Vector2i(6,6))
				for j in range(8):
					_carve(Vector2i(Vector2(room).lerp(Vector2(side),j/8.0)),1,1,2)
				_carve(side,3,3,1.3)
				corners.append([_at(side),3,3])
		if i>0 and i<plan.size()-1: corners.append([_at(room),w,h])
		route.append(_at(room))
		last = room
	return corners

func _dungeon() -> void:
	var corners = _legacy_dungeon() if legacy_layout else _long_dungeon()
	start = route.front()
	arena = route.back()
	for i in range(1,route.size()-1):
		spawns.append(route[i])
		if i%2 or _region>=2: _floor_marks.append(route[i])
	for room in corners:
		_furnish(room[0],room[1],room[2])
	if _depth<3:
		for side in [-1,1]:
			for offset in [Vector2(57*side,-34),Vector2(57*side,34)]:
				if not _near_route(arena+offset,35): _place("pillar",arena+offset)
		return
	for angle in range(0,360,45):
		var p = arena+Vector2(cos(deg_to_rad(angle))*166,sin(deg_to_rad(angle))*123)
		if not _near_route(p,38): _place("pillar",p)

func _furnish(center: Vector2,w: int,h: int) -> void:
	# Trace out to a solid wall. Dress its edge as a wine store, ossuary,
	# fungal cluster, foundry or crystal vein, leaving the center open.
	var sets = [
		["relic","crate","barrel","barrel","pot"],
		["relic","relic","column","pot","pot"],
		["relic","relic","relic","rock","rock"],
		["rock","relic","column","barrel","crate"],
		["relic","relic","rock","pillar","column"]
	]
	var stock = sets[_region]
	if _depth==5: stock = ["crate","barrel","barrel","pot"]
	if _depth==6: stock = ["relic","rock","rock"]
	var clusters = 0
	var first = _rng.randi_range(0,3)
	for i in 4:
		var out = Vector2(DIRS[(i+first)%4])
		var along = out.orthogonal()
		var foot = center+along*_rng.randi_range(-24,24)
		var reach = w if out.x else h
		for step in range(reach+2):
			if blocked(foot+out*(TILE+10),0): break
			foot += out*TILE
		if _near_route(foot,39) or foot.distance_to(arena)<162 or foot.distance_to(start)<70: continue
		if not blocked(foot+out*32,0): continue
		foot -= out*9
		if _near_route(foot,39): continue
		var kind = "monument" if not clusters else _choose(stock)
		if not _place(kind,foot): continue
		clusters+=1
		if out.y==-1 and _rng.randf()<0.64:
			_webs.append(foot+Vector2(27,-30))
		for j in [-1,1,-2,2]:
			var at = foot+along*j*29-out*_rng.randi_range(0,9)
			if not _near_route(at,32) and at.distance_to(arena)>144:
				_place(_choose(stock),at)
		if clusters==2 or w<4 or _rng.randf()<0.36: break

func _near_route(p: Vector2, dist: float) -> bool:
	for i in range(1,route.size()):
		if p.distance_squared_to(Geometry2D.get_closest_point_to_segment(p,route[i-1],route[i])) < dist*dist:
			return true
	return false

func _surface(entrances: Array) -> void:
	start = bounds.get_center()
	arena = start
	# Eight landmarks on the outer trail. Only the selected sites lead below.
	# A web of linking tracks starts at four crossroads, so following a path
	# takes you past crumbling buildings as often as an active threshold.
	var phase = _rng.randf_range(-0.34,0.34)+_rng.randi_range(0,7)*TAU/8
	var separation = 2 if entrances.size()>=3 else 4
	var sites = []
	var hubs = []
	for i in range(4):
		var d = Vector2.from_angle(phase+TAU*(2*i+0.5)/8)
		var hub = start+(d*Vector2(425,345)).round()+_vec(44,33)
		hubs.append(hub)
		_path(start,hub)
	for i in range(8):
		var angle = phase+TAU*i/8+_rng.randf_range(-0.1,0.1)
		var d = Vector2.from_angle(angle)
		var at = start+(d*Vector2(881,664)).round()+_vec(52,31)
		var slot = i/separation if i%separation==0 else -1
		if slot>=0 and slot<entrances.size():
			var dest = entrances[slot]
			var title = dungeon_names[dest] if dest<5 else LAIRS[dest-5]
			doors.append({"pos":at,"name":title,"region":dest})
			_place(FACADES[dest],at-Vector2(0,42 if dest<5 else 34))
		else:
			_ruin(at)
		sites.append(at)
		_path(hubs[i/2],at)
	for i in range(4):
		var left = sites[2*i+1]
		var right = sites[(2*i+2)%8]
		_path(left,right)
		if _rng.randf()<0.5: _path(hubs[i],hubs[(i+1)%4])
	# A ruined settlement in the opening vista gives a reference for the return.
	var flip = -1 if _region%2==1 else 1
	var old_house = start+Vector2(207*flip,-29)+_vec(11,7)
	_ruin(old_house)
	_path(start,old_house)
	# Ribbon of water around the island and ponds between the spokes.
	var ponds = [[Vector2(425,48),4.6,2.8],[Vector2(-208,35),3.1,2.8],
		[Vector2(-99,325),4.4,2.2],[Vector2(-90,-324),2.7,1.7]]
	if _region==1:
		ponds[1] = [Vector2(-392,57),4.0,2.4]
		ponds[3] = [Vector2(302,-285),5.2,3.4]
	elif _region==2:
		ponds[1] = [Vector2(-204,47),4.7,3.9]
		ponds.append([Vector2(93,-206),6.2,3.4])
		ponds.append([Vector2(-460,-188),3.0,6.2])
	elif _region==3:
		ponds[1] = [Vector2(-256,-61),3.1,5.3]
		ponds.append([Vector2(-426,53),2.9,4.7])
	elif _region==4:
		ponds[1] = [Vector2(-239,33),4.1,2.3]
		ponds.append([Vector2(69,290),4,4])
	for i in range(9):
		var angle = (i+0.4)*TAU/9
		var offset = (Vector2.from_angle(angle)*Vector2(690,530)).round()+_vec(57,31)
		ponds.append([offset,_rng.randf_range(3.0,6.8),_rng.randf_range(2.1,5.2)])
	# Stamp only the bounds of each pond. Always leave the path dry.
	for y in range(_size.y):
		for x in range(_size.x):
			var edge = mini(mini(x,_size.x-1-x),mini(y,_size.y-1-y))
			if edge < 1 or (edge==1 and _rng.randf()<0.45):
				_passable[x+y*_size.x] = 0
	for pond in ponds:
		var center = start+pond[0]*Vector2(flip,1)
		var radius = Vector2(pond[1],pond[2])
		var first = Vector2i((center/TILE-radius*1.3).floor()).max(Vector2i.ZERO)
		var end = Vector2i((center/TILE+radius*1.3).ceil()).min(_size)
		for y in range(first.y,end.y):
			for x in range(first.x,end.x):
				var tile = Vector2i(x,y)
				var p = _at(tile)
				if ((p-center)/radius).length()>=TILE*_rng.randf_range(0.79,1.25): continue
				if not _trail_cells.has(tile) and not _near_door(p,110) and not _near_ruin(p,98):
					_passable[x+y*_size.x] = 0
	# Trim single-cell puddles. Avoid one-tile peninsulas that catch a dash.
	var shallows = []
	for y in range(2,_size.y-2):
		for x in range(2,_size.x-2):
			var tile = Vector2i(x,y)
			if _open(tile): continue
			var dry = 0
			for d in DIRS:
				if _open(tile+d): dry += 1
			if dry>=3:shallows.append(x+y*_size.x)
	for index in shallows: _passable[index] = 1
	if _region==2: _pond_footing()
	_place("sign",start+Vector2(46,-34))
	_place("post",start+Vector2(-61,24))
	for door in doors:
		var p = door.pos
		for side in [-1,1]:
			if door.region<5: _place("post",p+Vector2(side*58,9))
			_place(_choose(["rock","bush"]),p+Vector2(side*69,-29))
			_place(_choose(["rock","bush"]),p+Vector2(side*86,4))
		var v = (start-p).normalized()
		_reserve_spawn(p+v*117)
	for i in range(8):
		var site = sites[i]
		var hub = hubs[i/2]
		_reserve_spawn((site+hub)*0.5)
		if i%2:
			_reserve_spawn(hub+_vec(11,14))
			_reserve_spawn((site+sites[(i+1)%8])*0.5)
		_reserve_spawn(site+site.direction_to(start)*85+_vec(18,14))
	for i in range(8):
		var p = start+Vector2.from_angle(i*TAU/8+phase)*_rng.randf_range(227,284)
		_reserve_spawn(p.round())
	_woodland()

func _pond_footing() -> void:
	# A single submerged tile. Keep it wet in the art and open in collision.
	# Follow its sloping pebble trail south to a dry spot for the return.
	var best = INF
	for y in range(8,_size.y-9):
		for x in range(8,_size.x-8):
			var tile = Vector2i(x,y)
			if _open(tile) or not _open(tile+Vector2i.DOWN): continue
			var p = _at(tile)
			var dry = p+Vector2(0,48)
			if blocked(dry,27) or _near_door(dry,132) or _near_ruin(dry,125): continue
			if dry.distance_to(start)<177: continue
			var score = absf(p.distance_to(start)-360)
			for d in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP]:
				if _open(tile+d): score+=270
			if score<best:
				_wet = tile
				best = score
	secret = _at(_wet)
	shore = secret+Vector2(0,48)
	_passable[_wet.x+_wet.y*_size.x] = 1

func _woodland() -> void:
	# Seed stands of related trees. Open glades stay clear between stands.
	var openings = [start]
	for i in 6:
		var a = i*TAU/6+_rng.randf_range(-0.3,0.3)
		openings.append(start+Vector2.from_angle(a)*_rng.randf_range(322,575))
	for i in 176:
		var p = Vector2(_rng.randi_range(65,int(bounds.end.x)-65),_rng.randi_range(65,int(bounds.end.y)-65))
		if _forbidden(p,32) or blocked(p,12): continue
		var open = true
		for clearing in openings:
			if p.distance_squared_to(clearing)<175*175: open=false
		for center in _groves:
			if p.distance_squared_to(center)<167*167: open=false
		if not open: continue
		_groves.append(p)
		var kin = _choose(SPECIES[_region])
		for j in range(31):
			var dir = Vector2.from_angle(_rng.randf()*TAU)
			var q = (p+dir*_rng.randf_range(0,134)*Vector2(1.12,0.76)).round()
			if _forbidden(q,28): continue
			if _place("tree",q,kin if j%3==0 else -1):
				if j%4==0: _webs.append(q+Vector2(13,-21))
				if j%2:
					var near = q+_vec(38,24)
					if not _forbidden(near,14): _place("bush",near)
		if _groves.size()>=32: break
	# Individual trees frame the first view. Low-growing native plants,
	# flowers, stones and grass occupy the quieter spaces between woods.
	for offset in [Vector2(-274,-52),Vector2(-178,-101),Vector2(-127,143),
		Vector2(-285,153),Vector2(176,166),Vector2(284,122),Vector2(86,-110)]:
		var p = start+offset
		if not _forbidden(p,32): _place("tree",p)
	for i in range(265):
		var p = Vector2(_rng.randi_range(42,int(bounds.end.x)-42),_rng.randi_range(42,int(bounds.end.y)-42))
		if _forbidden(p,19) or blocked(p,12): continue
		var k = _choose(["bush","bush","rock","rock","tree"])
		if _place(k,p):
			for j in range(i%3):
				var q = p+_vec(48,40)
				if not _forbidden(q,16): _place(_choose(["bush","rock"]),q)

func _ruin(at: Vector2) -> void:
	ruins.append(at)
	_place("ruin",at+Vector2(0,-41))
	for side in [-1,1]:
		_place(_choose(["bush","rock","column"]),at+Vector2(63*side,-28)+_vec(6,10))
		_place(_choose(["bush","rock"]),at+Vector2(45*side,15)+_vec(6,6))

func _near_ruin(p: Vector2, dist: float) -> bool:
	for at in ruins:
		if at.distance_squared_to(p)<dist*dist: return true
	return false

func _reserve_spawn(p: Vector2) -> void:
	# Leave the clearing calm until the player chooses a direction.
	for offset in [Vector2.ZERO,Vector2(37,27),Vector2(-34,-28),Vector2(18,-37)]:
		var q = (p+offset).round()
		if q.distance_squared_to(start)<193*193 or blocked(q,28) or _near_door(q,85) or q.distance_to(shore)<103:
			continue
		var valid = true
		for obj in props:
			if obj.pos.distance_to(q)<obj.r+38:
				valid = false
				break
		for prev in spawns:
			if prev.distance_to(q)<98:
				valid = false
				break
		if valid:
			spawns.append(q)
			return

func _near_door(p: Vector2, dist: float) -> bool:
	for door in doors:
		if door.pos.distance_squared_to(p)<dist*dist: return true
	return false

func _forbidden(p: Vector2, margin: float) -> bool:
	if p.distance_squared_to(shore)<76*76 or p.distance_squared_to(start) < pow(43+margin,2) or _near_door(p,58+margin) or _near_ruin(p,58+margin):
		return true
	if margin>=30 and absf(p.x-start.x)<60 and p.y>start.y and p.y<start.y+135:
		return true
	if _trail_cells.has(Vector2i(p/TILE)): return true
	for spawn in spawns:
		if spawn.distance_squared_to(p)<pow(margin+12,2): return true
	return false

func _path(a: Vector2,b: Vector2) -> void:
	var count = ceili(a.distance_to(b)/13)
	var ax = (b-a).orthogonal().normalized()
	var bow = _rng.randf_range(-39,39)
	for i in range(count+1):
		var f = float(i)/count
		var p = a.lerp(b,f)+ax*(sin(f*PI)*bow+sin(f*PI*3)*8)
		p = p.round()
		_roads.append([p,ART["path%d_%d"%[_region,_rng.randi_range(0,4)]]])
		var tile = Vector2i(p/TILE)
		_trail_cells[tile] = true
		for d in DIRS: _trail_cells[tile+d] = true

func _index(obj: Dictionary) -> void:
	var cell = Vector2i(obj.pos/80.0)
	if not _groups.has(cell): _groups[cell] = []
	_groups[cell].append(obj)

func _place(kind: String, pos: Vector2, pick: int = -1, covering_prop: int = -1) -> bool:
	var data = OBJECTS[kind]
	var r = float(data[0])
	if blocked(pos,r): return false
	var bucket = Vector2i(pos/80.0)
	var gap = 10 if kind=="tree" else 2
	for y in range(-1,2):
		for x in range(-1,2):
			var cell = bucket+Vector2i(x,y)
			if not _groups.has(cell): continue
			for obj in _groups[cell]:
				if covering_prop>=0 and is_same(obj,props[covering_prop]): continue
				var dist = r+obj.r+gap
				if kind=="tree" and obj.kind=="tree": dist = 41
				if obj.pos.distance_squared_to(pos)<dist*dist: return false
	var variant = _rng.randi_range(0,2)
	if kind=="tree": variant = pick if pick>=0 else _choose(SPECIES[_region])
	var tile = kind
	if kind in ["tree","bush","relic","ruin"]:
		tile = ("crown" if kind=="tree" else kind)+"%d_%d"%[_region,variant]
	elif kind=="monument":
		tile = ["upper","monument","lower","monument","upper","lower"][_depth-1]+str(_region)
	elif kind in FACADES:
		tile = kind+str(_region)
	elif kind in ["pillar","column"]:
		tile += str(_region)
	elif kind=="rock":
		tile = ("strata" if _below else "outcrop")+"%d_%d"%[_region,variant]
	elif kind in ["crate","pot","barrel"]:
		tile += str(variant)
	var obj = {"pos":pos.round(),"kind":kind,"hp":float(data[1]),"r":r,"variant":variant,"tile":tile,"immutable":data[1]==9999}
	if kind=="chest":
		obj.merge({"opened":false,"hidden_by":-1,"reward":false})
	props.append(obj)
	_index(obj)
	return true

func _treasure() -> void:
	if _depth>=4:
		var offset = route[-2].direction_to(arena).orthogonal()*34
		_place("chest",arena+offset)
		props.back().reward = true
		return
	# Tuck the lid under foreground stones, shrubs and ordinary stores.
	# Their stable prop index lets a restored area reveal the same chest.
	var goal = 1 if _below else 3
	var placed = []
	var total = props.size()
	var first = _rng.randi_range(0,total-1)
	for n in total:
		var idx = (first+n)%total
		var obj = props[idx]
		if obj.kind not in ["rock","bush","crate","barrel","column","relic","pot"]: continue
		var hidden = _below or placed.size()<2
		var peek = 12 if obj.kind in ["rock","bush","relic"] else 5
		var p = obj.pos+Vector2(_choose([-1,1])*peek,-3) if hidden else obj.pos+Vector2(30,6)
		if p.distance_to(start)<240 or p.distance_to(arena)<162 or _near_door(p,139): continue
		if _below:
			if _near_route(p,29): continue
		elif _forbidden(p,18) or (not placed.is_empty() and p.distance_to(placed.front())<460): continue
		if not _place("chest",p,-1,idx if hidden else -1): continue
		if hidden: props.back().hidden_by = idx
		placed.append(p)
		if placed.size()>=goal: break

func _tile_map() -> void:
	for y in range(_size.y):
		for x in range(_size.x):
			var cell = Vector2i(x,y)
			var p = _at(cell)
			var open = _open(cell)
			var kind = "f" if _below else "g"
			var shade = Color.WHITE
			var key = ""
			if not open:
				kind = "void" if _below else "pool"
				var raised = _below and _open(cell+Vector2i.DOWN)
				if raised: kind = "wall"
				for i in range(4):
					var other = cell+DIRS[i]
					var lip = _below and i==2 and _open(other+Vector2i.DOWN)
					if not _open(other) and not lip: continue
					if raised and i==2: continue
					var strip = "rim" if _below else "bank"
					_edges.append([Vector2(cell*TILE),ART["%s%d_%d"%[strip,_region,i]]])
				if not _below:
					for i in range(4):
						if _open(cell+DIRS[i]) and _open(cell+DIRS[(i+3)%4]):
							_edges.append([Vector2(cell*TILE),ART["curve%d_%d"%[_region,i]]])
					if cell!=_wet and _rng.randf() < 0.23:
						_pool_life.append([p,ART["pond%d_%d"%[_region,_rng.randi_range(0,2)]]])
				elif not raised and _rng.randf()<0.042:
					var room = true
					for dy in range(-2,3):
						for dx in range(-2,3):
							if _open(cell+Vector2i(dx,dy)):room = false
					if room:
						_deep.append([p,ART["depth%d_%d"%[_region,_rng.randi_range(0,2)]]])
				if not _below and _rng.randf() < 0.46:
					_ripples.append(p+_vec(7,8))
				if raised:
					if _rng.randf() < 0.23:
						_lamps.append(p)
					elif _rng.randf()<0.37:
						_friezes.append([p,ART["wall_detail%d_%d"%[_region,_rng.randi_range(0,2)]]])
				if kind=="void" and _region==3:
					shade = Color(0.6,0.53,0.58)
					if _rng.randf()<0.14:_ripples.append(p+_vec(8,9))
				key = "%s%d_%d"%[kind,_region,_rng.randi_range(0,4)]
			elif _below:
				key = "f%d_%d"%[_region,_rng.randi_range(0,11)]
				var touches = 0
				for d in DIRS:
					if not _open(cell+d): touches += 1
				if touches > 0:
					shade = Color(0.76,0.74,0.82)
					if not _open(cell+Vector2i.UP):shade = Color(0.55,0.55,0.66)
				if _rng.randf() < (0.49 if touches else 0.09) and p.distance_to(arena)>84:
					var tile = "rubble%d_%d"%[_region,_rng.randi_range(0,4)]
					if _region < 2 and _rng.randf()<0.18:
						tile = "bones%d"%_rng.randi_range(0,2)
					_shrubs[y].append([p+_vec(6,6),ART[tile]])
				if _rng.randf()<0.06:
					_dust.append([p,ART[_glow]])
			else:
				var low = int(sin(x*0.35)+cos(y*0.45+x*0.28)>0.5)
				var variant = _rng.randi_range(0,7)+low*4
				key = "g%d_%d"%[_region,variant]
				if _rng.randf() < 0.07:
					var accent = "sun" if _rng.randf()<0.45 else "shade"
					_dust.append([p,ART[accent+str(_region)]])
				if not _trail_cells.has(cell) and _rng.randf()<0.115:
					var k = posmod(int(sin(y*0.18+x*0.21)*3+cos(x*0.23)),4)
					_shrubs[y].append([p+_vec(6,6),ART["flora%d_%d"%[_region,k]]])
				elif _rng.randf() < (0.54 if not _trail_cells.has(cell) else 0.12):
					var flower = _choose([0,0,0,1,2,2,3,4,4])
					_shrubs[y].append([p+_vec(10,10),ART["tuft%d_%d"%[_region,flower]]])
			if _below:
				# Deeper chambers lose their daylight and pick up reflected color.
				if _depth==1: shade *= Color(1.08,1.05,0.99)
				if _depth==2: shade *= Color(0.92,1.02,1.12)
				if _depth==3: shade *= DEEP_LIGHT[_region]
				if _depth>=4: shade *= [Color(0.69,0.92,1.14),Color(1.01,0.83,0.74),Color(0.92,0.74,1.11)][_depth-4]
			_tiles.append([ART[key],shade])

func _stamp(c: CanvasItem,key: String,p: Vector2,anchor: Vector2,mod: Color = Color.WHITE) -> void:
	var tex = ART[key]
	c.draw_texture_rect_region(SHEET,Rect2((p-tex.size*anchor).round(),tex.size),tex,mod)

func _light(c: CanvasItem,p: Vector2,kind: int,size: float,alpha: float) -> void:
	var src = ART["aura%d"%kind]
	var span = Vector2.ONE*round(size)
	c.draw_texture_rect_region(SHEET,Rect2((p-span/2).round(),span),src,Color(1,1,1,alpha))

func ground(c: CanvasItem,view: Rect2,t: float) -> void:
	var origin = Vector2i((view.position/TILE).floor()).max(Vector2i.ZERO)
	var end = Vector2i((view.end/TILE).ceil()).min(_size)
	var ext = view.grow(32.0)
	for y in range(origin.y,end.y):
		for x in range(origin.x,end.x):
			var part = _tiles[x+y*_size.x]
			c.draw_texture_rect_region(SHEET,Rect2(x*TILE,y*TILE,TILE,TILE),part[0],part[1])
	for edge in _edges:
		if ext.has_point(edge[0]):
			c.draw_texture_rect_region(SHEET,Rect2(edge[0],edge[1].size),edge[1])
	var expanded = view.grow(96)
	for detail in _friezes:
		if ext.has_point(detail[0]):
			c.draw_texture_rect_region(SHEET,Rect2(detail[0]-Vector2(18,26),detail[1].size),detail[1])
	for area in _deep:
		if not expanded.has_point(area[0]):continue
		var tint = Color(0.71,0.73,0.84,0.42 if _region!=3 else 0.75)
		c.draw_texture_rect_region(SHEET,Rect2(area[0]-Vector2(48,40),area[1].size),area[1],tint)
	for p in _groves:
		if expanded.grow(45).has_point(p):
			c.draw_texture_rect_region(SHEET,Rect2(p-Vector2(134,82),Vector2(268,164)),ART["gloom"],Color(0.48,0.71,0.86,0.58))
	for p in _floor_marks:
		if expanded.has_point(p):
			_stamp(c,"floor_mark%d"%_region,p,Vector2(0.5,0.5),Color(1,1,1,0.58))
	for p in _ripples:
		if not ext.has_point(p): continue
		var phase = t*1.7+p.x*0.4+p.y*0.2
		var alpha = sin(phase)*0.34+0.44
		var color = Color(_room_color if _below else WATER[_region],alpha)
		var at = p+Vector2(round(sin(phase)*4),round(cos(phase)*2))
		c.draw_rect(Rect2(at,Vector2(7,1)),color)
		c.draw_rect(Rect2(at+Vector2(5,-2),Vector2(4,1)),color)
		if _below: _light(c,at,3,73,alpha)
	for parts in _pool_life:
		if not ext.has_point(parts[0]):continue
		var at = parts[0]+Vector2(round(sin(t*1.3+parts[0].x)),0)
		c.draw_texture_rect_region(SHEET,Rect2(at-Vector2(18,13),parts[1].size),parts[1])
	for mark in _roads:
		if ext.has_point(mark[0]):
			var tint = Color(1,1.06,1.2) if _region==1 else Color.WHITE
			c.draw_texture_rect_region(SHEET,Rect2(mark[0]-Vector2(28,28),mark[1].size),mark[1],tint)
	if _depth==3 and view.grow(116).has_point(arena):
		_stamp(c,"seal%d"%_region,arena,Vector2(0.5,0.5),Color(1,1,1,0.77+sin(t*1.72)*0.18))
		_light(c,arena,_region,210,0.26+sin(t*1.72)*0.14)
	for y in range(maxi(0,origin.y-2),mini(_size.y,end.y+2)):
		for item in _shrubs[y]:
			var p = item[0]
			if not ext.has_point(p): continue
			if not _below:
				p.x += round(sin(t*2+p.x*0.03+sin(p.y*0.3))*0.84)
			c.draw_texture_rect_region(SHEET,Rect2(p-item[1].size/2,item[1].size),item[1])
	if ext.has_point(secret):
		_stamp(c,"wade",secret+Vector2(0,5),Vector2(0.5,0.5))
	for lamp in _lamps:
		if not ext.has_point(lamp): continue
		var flicker = sin(t*11+lamp.x*4)*0.11+sin(t*6+lamp.y)*0.08
		c.draw_rect(Rect2(lamp-Vector2(2,3),Vector2(5,10)),Color("211924"))
		c.draw_rect(Rect2(lamp-Vector2(4,3),Vector2(9,3)),Color("926346"))
		c.draw_rect(Rect2(lamp-Vector2(2,7),Vector2(5,5)),_room_color)
		c.draw_rect(Rect2(lamp-Vector2(1,9+round(flicker*9)),Vector2(2,6)),Color("fff2ce"))
		_light(c,lamp,_region,124,0.84+flicker)
	for p in _webs:
		if not ext.has_point(p): continue
		_stamp(c,"web",p,Vector2(0.5,0.5))
		if not low_detail:
			var bob = round(8+7*sin(t*1.6+p.x))
			var at = p+Vector2(0,bob)
			c.draw_line(p,at,Color("fff1d074"))
			c.draw_circle(at,2,Color("211222"))
			for i in [-1,1]:
				c.draw_line(at,at+Vector2(3,-2*i),Color("211222"))
				c.draw_line(at,at+Vector2(-3,-2*i),Color("211222"))
			c.draw_rect(Rect2(at,Vector2.ONE),Color("ff765b"))
	var tint_dust = Color(1,1,1,[0.78,0.34,0.56,0.69,0.62,0.47,0.51][_depth])
	for item in _dust:
		var p = item[0]
		if not expanded.has_point(p): continue
		if not _below: p += Vector2(sin(p.x+t*0.4)*12,cos(p.y+t*0.45)*5)
		c.draw_texture_rect_region(SHEET,Rect2((p-item[1].size/2).round(),item[1].size),item[1],tint_dust)
	if not _below and not low_detail:
		# Cast the canopy silhouettes onto the grass, behind actors and loot.
		for obj in props:
			if obj.hp<=0 or obj.kind!="tree" or not expanded.has_point(obj.pos): continue
			var silhouette = ART[obj.tile]
			var pos = obj.pos+Vector2(-17+round(sin(t*1.4+obj.pos.x)), -17)
			c.draw_texture_rect_region(SHEET,Rect2(pos,Vector2(88,45)),silhouette,Color(0.06,0.17,0.28,0.25))
	# A shallow worn patch, no repeated staircase underneath each entrance.
	for door in doors:
		if not expanded.has_point(door.pos): continue
		_stamp(c,"shadow1",door.pos-Vector2(0,4),Vector2(0.5,0.5))

func prop(c: CanvasItem,obj: Dictionary,t: float) -> void:
	var p = obj.pos
	var s = obj.kind
	var shake = maxf(0.0,obj.get("shake",0.0))
	if shake>0:
		var strength = shake/0.19
		p += Vector2(4.2*sin(98*shake),2.2*cos(75*shake)).normalized()*round(4*strength)
		p = p.round()
	var sway = round(sin(t*1.56+p.y*0.37+p.x*0.024)+sin(t*2.1+p.x*0.018)*0.42)
	var anchor = Vector2(0.5,1)
	var pulse = 0.74+0.09*sin(t*6.42+p.x)+0.08*sin(t*9.62+p.y)
	var damage = ""
	if not obj.immutable and obj.hp<OBJECTS[s][1]:
		var ratio = obj.hp/OBJECTS[s][1]
		damage = "_hit1" if ratio>0.64 else ("_hit2" if ratio>0.32 else "_hit3")
	if not damage.is_empty() and s in ["tree","ruin","monument"]:
		var debris = "timber" if s=="tree" or (_region==0 and s=="monument") else "rubble"
		_stamp(c,"chips_"+debris+damage,obj.pos,Vector2(0.5,0.5))
	if s=="ruin":
		_stamp(c,"shadow2",p+Vector2(0,-2),Vector2(0.5,0.5))
		_stamp(c,obj.tile+damage,p+Vector2(0,6),anchor)
		return
	if s in FACADES:
		p.y += 40 if FACADES.find(s)<5 else 32
		_stamp(c,"shadow2",p-Vector2(0,5),Vector2(0.5,0.5))
		_stamp(c,obj.tile,p,anchor)
		return
	if s=="tree":
		_stamp(c,"shadow1",p+Vector2(6,-3),Vector2(0.5,0.5))
		_stamp(c,"base%d_%d"%[_region,obj.variant]+damage,p+Vector2(0,3),anchor)
		_stamp(c,obj.tile+damage,p+Vector2(sway,-7),anchor)
		if _region==2 and obj.variant==2:
			_light(c,p+Vector2(0,-60),2,68,pulse*0.36)
		return
	if s=="chest":
		var hidden = obj.hidden_by>=0 and props[obj.hidden_by].hp>0
		_stamp(c,"shadow0",p,Vector2(0.5,0.5))
		# Depth sorting draws the stone or shrub over the chest. Destroying
		# that object exposes the rest of the lid and enables interaction.
		_stamp(c,"chest_open" if obj.opened else "chest",p+Vector2(0,3),anchor)
		if not obj.opened and not hidden: _light(c,p-Vector2(0,13),0,54,pulse*0.52)
		return
	var small = s in ["pot","crate","barrel","sign","post"]
	_stamp(c,"shadow0",p-Vector2(0,1),Vector2(0.5,0.5),Color(1,1,1,0.58 if small else 0.88))
	if s=="bush": p.x += sway
	_stamp(c,obj.tile+damage,p+Vector2(0,3),anchor)
	if s=="monument" and (_region>=2 or _depth==3 or (_region==1 and _depth==1)):
		_light(c,p+Vector2(0,-35),_region,99,pulse*0.82)
		if _region==3 and _depth==2:
			for i in range(4):
				var phase = fposmod(t*21+i*7+p.x,30)
				var flame = p+Vector2(round(sin(phase+i)*5)+i*5-10,-47-round(phase))
				c.draw_rect(Rect2(flame,Vector2(1,2)),Color(_room_color,1-phase/30.0))
	if s=="post":
		_light(c,p+Vector2(6,-26),0,77,pulse)
	if s=="relic" and _region>=2:
		_light(c,p+Vector2(0,-18),_region,72,pulse*0.61)
	if s=="pillar":
		_light(c,p+Vector2(0,-26),_region,44,pulse*0.67)

func weather(c: CanvasItem,view: Rect2,t: float) -> void:
	if _below:
		c.draw_rect(view,Color(_sky,0.08))
	elif _region==2:
		c.draw_rect(view,Color("2a326627"))
	# Bands of shadow travel over the world. Different gusts drift and
	# breathe out of phase. Two cheap texture layers replace noise shaders.
	var span = view.size+Vector2(502,254)
	for i in range(3 if low_detail else 7):
		var origin = Vector2(i*563,i*353)+Vector2(t*(11+i*2),sin(t*0.31+i)*44)
		var p = (origin-view.position*0.96).posmodv(span)+view.position
		var strength = 0.33+sin(i*8+t*0.57)*0.09
		if _region in [1,2]: strength *= 1.18
		c.draw_texture_rect_region(SHEET,Rect2((p-Vector2(502,254)).round(),Vector2(502,254)),ART.gloom,Color(0.91,0.97,1,strength))
	if not _below and _region in [0,1,4]:
		for i in range(5):
			var x = fposmod(i*211-view.position.x*0.76+t*6,965)-45+view.position.x
			var p = Vector2(x,view.position.y)
			var width = 14+(i*31)%54
			var wash = Color("ffefb3")
			wash.a = 0.047+sin(t*0.7+i)*0.019
			c.draw_colored_polygon(PackedVector2Array([p,p+Vector2(width,0),p+Vector2(width-174,view.size.y),p+Vector2(-183,view.size.y)]),wash)
	var count = 72 if _below else [52,65,159,127,72][_region]
	if low_detail: count = count/2
	var rain = not _below and _region==2
	for i in range(count):
		var layer = 0.68+float(i%8)*0.05
		var at = Vector2(i*113.77+i*i*0.7,i*43.39+i*i*2.03)-view.position*layer
		var twinkle = sin(t*(1.7+float(i%4)*0.42)+i*3.56)
		var drift = cos(t*1.36+i*1.17)
		if rain:
			at += Vector2(-115,335)*t*layer
		elif _below:
			at += Vector2(t*7*layer+drift*9,twinkle*5+(-32 if _region==3 else -7)*t*layer)
		else:
			at += Vector2(t*26*layer+drift*14,twinkle*5+(6 if _region==0 else 26)*t*layer)
		at = (at.posmodv(view.size+Vector2(34,34))-Vector2(17,17)+view.position).round()
		var color = Color(_room_color if _below else _wind,0.47+twinkle*0.39)
		if rain:
			c.draw_line(at,at+Vector2(-3,8),Color("d6ffff46"),1)
			if i%5==0 and twinkle>0.3:
				c.draw_rect(Rect2(at+Vector2(6,7),Vector2(4,1)),Color("c4ffff50"))
			continue
		if not _below and _region in [1,4]:
			var dx = round(drift*2)
			c.draw_rect(Rect2(at,Vector2(3,2)),color)
			c.draw_rect(Rect2(at+Vector2(dx,1),Vector2(2,2)),color)
		else:
			var size = 2 if i%3==0 else 1
			c.draw_rect(Rect2(at,Vector2.ONE*size),color)
			if i%9==0 and not (_region==3 and not _below):
				_light(c,at,_region if _below else 0,16,color.a*0.59)
	if not _below and _region in [0,1,4]:
		for i in range(7):
			var center = Vector2(i*191+77,i*109+44)-view.position
			var flap = int(sin(t*13+i*1.8)>0)
			var offset = Vector2(sin(t*1.27+i)*21,cos(t*2.04+i*0.7)*12+sin(t*3.9+i)*4)
			var at = (center.posmodv(view.size+Vector2(75,60))+offset+view.position-Vector2(36,30)).round()
			var wing = Color("adfbff") if i%2==1 else Color("ffe083")
			c.draw_rect(Rect2(at,Vector2(1,3)),Color("302845"))
			for side in [-1,1]:
				c.draw_rect(Rect2(at+Vector2(side*(flap+1)-flap,-1),Vector2(flap+1,3)),wing)
				c.draw_rect(Rect2(at+Vector2(side,2),Vector2(1,1)),Color("fff3ca"))
	# The corruption curls around each uncleared opening. The same wind
	# lifts clean sparks from the stones after its guardian falls.
	for door in doors:
		if not view.grow(121).has_point(door.pos): continue
		var p = door.pos+Vector2(0,-8)
		if not door.get("cleared",false):
			_tendrils(c,p,t)
			continue
		var pulse = 0.8+sin(t*2.7)*0.15
		_light(c,p-Vector2(0,23),2,127,pulse)
		_light(c,p,0,82,pulse*0.74)
		for i in (12 if low_detail else 21):
			var phase = fposmod(t*0.38+i*0.38197,1.0)
			var dx = sin(phase*5+i*4.11)*(22+15*phase)
			var at = p+Vector2(dx,10-70*phase).round()
			var glow = sin(phase*PI)
			var col = Color(Color("ffffcd") if i%3==0 else Color("8bffdd"),glow)
			c.draw_rect(Rect2(at,Vector2(2,2)),col)
			if i%4==0:
				c.draw_rect(Rect2(at-Vector2(2,0),Vector2(6,1)),col)
				c.draw_rect(Rect2(at-Vector2(0,3),Vector2(1,8)),col)
				_light(c,at,2,28,glow*0.82)

func _tendrils(c: CanvasItem,p: Vector2,t: float) -> void:
	var breath = sin(t*2.1+p.y)
	var veil = ART.gloom
	var extent = Vector2(177,121)+Vector2(11,8)*breath
	c.draw_texture_rect_region(SHEET,Rect2((p-extent*Vector2(0.5,0.71)).round(),extent),veil,Color(0.65,0.51,0.9,0.95))
	for side in [-1,1]:
		for arm in (2 if low_detail else 3):
			# An upright spiral, a reaching arm and a low creeping root.
			var phase = t*(1.49+arm*0.36)+side*1.3+arm*2.37+p.x*0.01
			var points = PackedVector2Array()
			var rim = PackedVector2Array()
			var root = p+Vector2(side*(14+arm*3),3+arm*2)
			var cursor = Vector2.ZERO
			var heading = [1.24,0.59,-0.035][arm]
			var step = [5.1,4.8,3.55][arm]
			for j in 25:
				var f = j/24.0
				var sway = (0.45+0.22*f)*sin(f*10.4-phase)
				var curl = smoothstep(0.62,1.0,f)*(2.7+sin(phase)*0.67)
				var angle = heading+sway+(curl if arm!=0 else -curl)
				var q = root+Vector2(side*cursor.x,-cursor.y).round()
				points.append(q)
				rim.append(q+Vector2(side*round(2.0*(1-f)),-1))
				cursor += Vector2.from_angle(angle)*step
			# Taper from a thick root to a hairline tip. The moving band
			# of violet catches one edge while the center stays ink-dark.
			c.draw_polyline(points.slice(0,18),Color("30183f86"),7)
			c.draw_polyline(points.slice(0,9),Color("181026"),8)
			c.draw_polyline(points.slice(7,16),Color("181026"),5)
			c.draw_polyline(points.slice(0,21),Color("100c1e"),3)
			c.draw_polyline(points,Color("110825"),1)
			var offset = int(fposmod(t*4+arm*3,13))
			c.draw_polyline(rim.slice(offset,offset+8),Color("a973d5bf"),1)
			for i in 3:
				var progress = fposmod(phase*0.25+i/3.0,1.0)
				var at = points[int(23*progress)]+Vector2(side*sin(progress*8)*6,-16*progress).round()
				c.draw_rect(Rect2(at,Vector2(2,2)),Color(Color("ba7bdc"),sin(progress*PI)))
