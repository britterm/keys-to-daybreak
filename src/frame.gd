extends RefCounted
## Hand-cut metalwork for the HUD, field journal and camp. Paint at half
## resolution once per size and palette, then draw as a single sprite.
const BLACK = Color("070c19")
const GOLD = Color("edb764")
const LIGHT = Color("ffedbe")
const JADE = Color("62dfc6")
const PAD = 8
const CACHE_LIMIT = 154
static var _frames := {}

# One corner of the engraved rail. Reflected for all four directions.
const FILIGREE = [
	"...............sssssdddddd......",
	"..........sssssllhhlllmmssdd..mm",
	"........sshhllllmmmmdddllhsdd...",
	"......ssllmmddssssssmmmmdlhssdd.",
	".....slhmddss....dsdllmhlsddssdd",
	"....slhmds......dldsdhlddsmmllds",
	"...slhmds......sllsdmlsd.....sdd",
	"...slmds..ssss.dhls.dhmds..smms.",
	"..slmds.ssllhmddllds.mhlmmmmlhs.",
	".slhds.slldmalmddds...dmmmmdds..",
	".slmd.shmdsgggsld...............",
	".shds.sldsgwwagsd...............",
	"slld..shmagwagsld...............",
	"slms..dmlsgagsmd................",
	"slms...dmlsssmd.................",
	"slms....dmlmmd.................."
]
# Gold feathers at the center of a chapter frame, with a turquoise star.
const CROWN = [
	"...........................s....",
	"..........................shs...",
	".................ssss....shlhs..",
	"..............ssshhllssssldals..",
	".........ssssshlllmmllhlmdgags..",
	"......ssshhlllmmddsssdmmdgwags..",
	"...ssshllllmddss.mlllmmmgwwags..",
	"ssshlllmmddss..ssdddmmlmdgaags..",
	"mmmmdssss..ssmlhhllmmdsmldggls..",
	"ssss....sshlllmmdddss.sshmdls...",
	"....sssllllmddss..sshlllmdsd....",
	"....ddddsssss.......ddddss......"
]
const WING = [
	".....dddhhllllllddd",
	"...ddhlmddddd....",
	"..dhllldd..",
	".dhlmdmhlldd",
	".dlmd..ddmmmmmd",
	"dhlmd.....ddd",
	"dlmd.",
	"dmmd.",
	"dmd.."
]


static func _mirror_mark(im:Image,rows:Array,x:int,y:int,sx:int,sy:int,palette:Dictionary,transpose:=false) -> void:
	for j in rows.size():
		var line:String = rows[j]
		for i in line.length():
			var ch = line[i]
			if ch==".":
				continue
			var px = x+sx*(j if transpose else i)
			var py = y+sy*(i if transpose else j)
			if px>=0 and py>=0 and px<im.get_width() and py<im.get_height():
				im.set_pixel(px,py,palette[ch])


static func _face(im:Image,x:int,y:int,w:int,h:int,slope:int,top:Color,base:Color) -> void:
	for i in h:
		var cut := maxi(0,slope-mini(i,h-i-1))
		var a := float(i)/h
		var shade := top.lerp(base,pow(a,0.75))
		im.fill_rect(Rect2i(x+cut,y+i,w-cut*2,1),shade)


static func _gem(im:Image,x:int,y:int,r:int,border:Color,tint:Color) -> void:
	for j in range(1-r,r):
		var v := r-absi(j)
		im.fill_rect(Rect2i(x+1-v,y+j,2*v-1,1),BLACK)
		if v>1: im.fill_rect(Rect2i(x+2-v,y+j,2*v-3,1),border)
		if v>2: im.fill_rect(Rect2i(x+3-v,y+j,2*v-5,1),tint.darkened(0.2) if j>0 else tint)
	if r>2: im.set_pixel(x,y,LIGHT)


static func _build(w:int,h:int,fill:Color,rim:Color,ornate:bool) -> Texture2D:
	var im = Image.create(w+PAD*2,h+PAD*2,false,Image.FORMAT_RGBA8)
	var large = ornate and h>130 and w>180
	var slot = w<55
	var slope := mini(mini(w,h)/3,10 if large else (5 if slot or h>40 else 4))
	var gold = GOLD if large else rim
	var hi:Color = gold.lerp(LIGHT,0.38)
	var mid:Color = gold.darkened(0.32)
	var deep:Color = gold.darkened(0.59)
	var shine := 0.11 if fill.get_luminance()>0.36 else 0.047
	var bevel := 2 if large or ornate else 1
	_face(im,PAD-1,PAD-1,w+2,h+3,slope+1,BLACK,Color("070c19c9"))
	_face(im,PAD,PAD,w,h,slope,hi,mid)
	var inset := PAD+bevel
	_face(im,inset,inset,w-2*bevel,h-2*bevel,slope-1,
		fill.lerp(Color(1,1,1,fill.a),shine),fill.darkened(0.11))
	# A hammered lip, with a second silk lining on roomier panels.
	if min(w,h)>28:
		var x0 = PAD+slope+1
		var len_x = w-2*slope-2
		for side in [0,1]:
			var y0 = PAD+2 if side==0 else PAD+h-3
			im.fill_rect(Rect2i(x0,y0,len_x,1),deep if large else fill.lerp(hi,0.13))
			if min(w,h)>55:
				var y1 = y0+2 if side==0 else y0-2
				var x1 = PAD+4 if side==0 else PAD+w-5
				im.fill_rect(Rect2i(x0,y1,len_x,1),mid if large else fill.lerp(hi,0.11))
				im.fill_rect(Rect2i(x1,PAD+slope+1,1,h-2*slope-2),mid if large else fill.lerp(hi,0.11))
	# Tiny, deterministic weave in the cloth. No per-frame noise.
	if w>116 and h>55:
		var rng = RandomNumberGenerator.new()
		rng.seed = w*761+h
		for i in int(w*h/88.0):
			var px = rng.randi_range(PAD+7,PAD+w-10)
			var py = rng.randi_range(PAD+7,PAD+h-8)
			im.fill_rect(Rect2i(px,py,1+i%3,1),im.get_pixel(px,py).lightened(0.025 if i%2 else 0.044))
	var center = PAD+floori(w*0.5)
	if large:
		var palette = {"s":BLACK,"d":Color("613b32"),"m":Color("9c643b"),"l":GOLD,
			"h":LIGHT,"w":Color("d6fff5"),"a":JADE,"g":Color("26958d")}
		for side in [1,-1]:
			var x:int = PAD-3 if side>0 else PAD+w+2
			var y:int = PAD-3 if side>0 else PAD+h+2
			for other in [1,-1]:
				var cy:int = PAD-3 if other>0 else PAD+h+2
				for flip in [true,false]:
					_mirror_mark(im,FILIGREE,x,cy,side,other,palette,flip)
				_mirror_mark(im,CROWN,center-other*28,y-side*4,other,side,palette)
			_gem(im,x+2*side,PAD+floori(h*0.5),6,GOLD,JADE)
			for yy in range(38,h-38,9):
				if absf(yy-h*0.5)>10: im.fill_rect(Rect2i(x+3*side,PAD+yy,1,2),LIGHT)
			for i in range(38,floori(w*0.5)-30,6):
				for dx in [1,-1]:
					var xx = center+dx*i
					im.fill_rect(Rect2i(xx,y+side*3,3,1),hi)
					if i%18==2: _gem(im,xx,y+side*4,3,GOLD,JADE)
	else:
		# Slanted enamel clasps give small panels and slots an individual shape.
		var banner := w>=100 and h<49
		var wing_palette = {"d":deep,"h":hi,"l":gold,"m":mid}
		if ornate and banner:
			wing_palette = {"d":Color("814832"),"h":LIGHT,"l":Color("f4b75b"),"m":Color("ce823f")}
		for sx in [1,-1]:
			var xx:int = PAD if sx>0 else PAD+w-1
			for sy in [1,-1]:
				var yy:int = PAD if sy>0 else PAD+h-1
				for i in range(1,slope):
					im.set_pixel(xx+sx*i,yy+sy*(slope-i),hi)
					im.set_pixel(xx+sx*i,yy+sy*(slope+1-i),deep)
				im.fill_rect(Rect2i(xx+sx*(slope+2)-1,yy,3,1),hi)
				if banner and h>=23 and (ornate or h>=28):
					_mirror_mark(im,WING,xx,yy,sx,sy,wing_palette)
				elif ornate or min(w,h)>68:
					_gem(im,xx+sx*3,yy+sy*3,4 if ornate else 3,gold,JADE if ornate else gold)
			if not slot:
				var sy = PAD+floori(h*0.5)
				_gem(im,xx,sy,5 if banner and ornate else (4 if banner or ornate else 3),gold,JADE if ornate else hi)
				for dir in [1,-1]:
					var reach = mini(floori(h*0.5)-5,13)
					for dy in range(3,reach):
						im.set_pixel(xx+sx,sy+dy*dir,mid if dy>4 else hi)
					if banner:
						for dy in range(1,4):
							im.set_pixel(xx+sx*(5-dy),sy+dy*dir,deep)
						for dx in range(0,8):
							im.set_pixel(xx+sx*dx,sy+dir*(dx+3),mid if dx<4 else deep)
						if h>=28:
							im.fill_rect(Rect2i(center-10,PAD if dir<0 else PAD+h-1,21,1),hi)
			elif ornate:
				_gem(im,center,PAD if sx>0 else PAD+h-1,4,gold,JADE)
	return ImageTexture.create_from_image(im)


static func box(g:CanvasItem,r:Rect2,fill:Color,edge:Color,ornate:bool=false) -> void:
	var w = maxi(8,roundi(r.size.x*0.5))
	var h = maxi(8,roundi(r.size.y*0.5))
	var key = [w,h,fill.to_rgba32(),edge.to_rgba32(),ornate]
	if not _frames.has(key):
		if _frames.size()>=CACHE_LIMIT:
			_frames.erase(_frames.keys()[0])
		_frames[key] = _build(w,h,fill,edge,ornate)
	g.draw_texture_rect(_frames[key],Rect2(r.position.round()-Vector2.ONE*PAD*2,Vector2(w,h)*2+Vector2.ONE*PAD*4),false)
