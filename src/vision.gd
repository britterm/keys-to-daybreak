extends "res://world/world.gd"
## Dither only the sprite that actually covers a character. Cache the source
## pixels once, and update clipped props with native masked blits. No full
## scene buffer or per-enemy screen passes are needed.
const BAYER = [0,8,2,10,12,4,14,6,3,11,1,9,15,7,13,5]
const FEATHER = 32
var atlas:Image
var blanks = {}
var masks = {}
var cache = {}
var openings = {}
var covering = false
var occupied = []
var prop_id = 0
var actor_time = 0.0
var gloom:GradientTexture2D
var reduced = false
var serial = 0

func build(region:int, underground:bool, seed_value:int, depth:int=0, entrances:Array=[]) -> void:
	cache.clear()
	openings.clear()
	occupied.clear()
	serial = 0
	super.build(region,underground,seed_value,depth,entrances)

func prepare(g):
	reduced = g.options.low
	low_detail = reduced
	actor_time = g.t
	serial += 1
	if serial%120==0:
		for k in openings.keys():
			if actor_time-openings[k].t>0.25: openings.erase(k)
		for k in cache.keys():
			if serial-cache[k].last>90: cache.erase(k)
	if atlas: return
	atlas = SHEET.get_image()
	if atlas.is_compressed(): atlas.decompress()
	atlas.convert(Image.FORMAT_RGBA8)
	for radius in range(4,FEATHER+1,4):
		var empty = Image.create(radius*2,radius*2,false,Image.FORMAT_RGBA8)
		empty.fill(Color.TRANSPARENT)
		blanks[radius] = empty

func _mask(radius:int,phase:Vector2i) -> Image:
	var id = Vector3i(phase.x,phase.y,radius)
	if masks.has(id): return masks[id]
	var m = Image.create(radius*2,radius*2,false,Image.FORMAT_LA8)
	m.fill(Color.TRANSPARENT)
	for y in radius*2:
		for x in radius*2:
			var distance = Vector2(x-radius+0.5,y-radius+0.5).length()
			var bayer = BAYER[((y+phase.y)&3)*4+((x+phase.x)&3)]
			if distance<radius*(0.55+0.45*(bayer+0.5)/16):
				m.set_pixel(x,y,Color.WHITE)
	masks[id] = m
	return m

func draw_prop(c,obj,t:float,subjects:Array):
	# The array only contains actors already drawn in depth order.
	occupied.clear()
	for a in subjects:
		var delta = obj.pos-a[0]
		if absf(delta.x)<90 and delta.y>=0 and delta.y<144:
			occupied.append(a)
	covering = not occupied.is_empty()
	prop_id = obj.get("vision_id",0)
	if not prop_id:
		prop_id = obj.pos.x+obj.pos.y*4096
		obj.vision_id = prop_id
	prop(c,obj,t)
	covering = false

func _stamp(c:CanvasItem,key:String,p:Vector2,anchor:Vector2,mod:Color=Color.WHITE) -> void:
	if not covering or key.begins_with("shadow"):
		super._stamp(c,key,p,anchor,mod)
		return
	var src = Rect2i(ART[key])
	var origin = Vector2i((p-Vector2(src.size)*anchor).round())
	var holes = []
	var local_id = str(prop_id)+key
	for a in occupied:
		var center = Vector2i(a[0].round())-Vector2i(0,a[1])
		var at = center-origin
		var height = a[1]
		if at.x < -height or at.y < -height or at.x >= src.size.x+height or at.y >= src.size.y+height: continue
		var covered = 0
		for probe in [Vector2i.ZERO,Vector2i(0,-height/2),Vector2i(0,height/2),Vector2i(-height/2,0),Vector2i(height/2,0)]:
			var xy = at+probe
			if xy.x>=0 and xy.y>=0 and xy.x<src.size.x and xy.y<src.size.y and atlas.get_pixelv(src.position+xy).a>0.45:
				covered += 1
		var id = local_id+":"+str(a[3])
		var previous = openings.get(id)
		if covered<2 and (previous==null or actor_time-previous.t>0.22): continue
		if previous==null or actor_time-previous.t>0.22:
			previous = {"t":actor_time-0.017,"amount":0.0}
		var amount = move_toward(previous.amount,1.0 if covered>=2 else 0.0,maxf(0.0,actor_time-previous.t)*8)
		if amount<=0:
			openings.erase(id)
			continue
		openings[id] = {"t":actor_time,"amount":amount}
		var radius = clampi(ceili(a[2]*amount/4.0)*4,4,FEATHER)
		# Quantized centers keep the dither grid stable as the camera moves.
		var quantum = 4 if reduced else 2
		center = center.snapped(Vector2i(quantum,quantum))
		holes.append(Vector3i(center.x,center.y,radius))
	if holes.is_empty():
		super._stamp(c,key,p,anchor,mod)
		return
	var record = cache.get(local_id)
	var signature = hash([holes,origin])
	if not record or record.signature!=signature:
		var img = atlas.get_region(src)
		for h in holes:
			var corner = Vector2i(h.x-h.z,h.y-h.z)
			var mask = _mask(h.z,Vector2i(corner.x&3,corner.y&3))
			img.blit_rect_mask(blanks[h.z],mask,Rect2i(Vector2i.ZERO,mask.get_size()),corner-origin)
		if record:
			record.tex.update(img)
		else:
			record = {"tex":ImageTexture.create_from_image(img)}
			cache[local_id] = record
		record.signature = signature
	record.last = serial
	c.draw_texture(record.tex,Vector2(origin),mod)

func darkness(g):
	if not gloom:
		gloom = GradientTexture2D.new()
		gloom.width = 384
		gloom.height = 384
		gloom.fill = GradientTexture2D.FILL_RADIAL
		gloom.fill_from = Vector2(0.5,0.5)
		gloom.fill_to = Vector2(1,0.5)
		var stops = Gradient.new()
		stops.offsets = PackedFloat32Array([0,0.36,0.53,0.73,0.89,1.0])
		stops.colors = PackedColorArray([Color("0d0d2400"),Color("10112804"),Color("10112827"),Color("090922a2"),Color("060816e5"),Color("040611fe")])
		gloom.gradient = stops
	var radius = 219+minf(g.stats.light,160)
	if not reduced: radius += 1.5*sin(g.t*4.8)+0.9*sin(g.t*2.3)
	var loc = (g.pos+g.fx.offset+Vector2.UP*7)*2
	var size = round(radius*2)
	var area = Rect2(loc-Vector2.ONE*size,Vector2.ONE*size*2)
	g.draw_texture_rect(gloom,area,false)
	var col = Color("040611fe")
	if area.position.x>0: g.draw_rect(Rect2(0,0,area.position.x,720),col)
	if area.end.x<1280: g.draw_rect(Rect2(area.end.x,0,1280-area.end.x,720),col)
	if area.position.y>0: g.draw_rect(Rect2(area.position.x,0,area.size.x,area.position.y),col)
	if area.end.y<720: g.draw_rect(Rect2(area.position.x,area.end.y,area.size.x,720-area.end.y),col)
