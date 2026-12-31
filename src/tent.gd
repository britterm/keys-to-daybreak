extends RefCounted
## The shelter is a cached native-resolution illustration. Firelight, wind,
## pennants and coals animate over it on the same pixel grid as the actors.

const ORIGIN = Vector2i(92,65)
const INK = "251b2d"
const RED = "98352c"
const GOLD = "ffcf66"
const LINEN = "ffe49b"
const TEAL = "28606b"
const DARK = "163545"
static var _camp:Texture2D


static func _line(im:Image,x1:int,y1:int,x2:int,y2:int,tint:String) -> void:
	var steps := maxi(absi(x2-x1),absi(y2-y1))
	for i in steps+1:
		var f := float(i)/maxi(steps,1)
		im.set_pixel(ORIGIN.x+roundi(lerpf(x1,x2,f)),ORIGIN.y+roundi(lerpf(y1,y2,f)),Color(tint))


static func _panel(im:Image,coords:Array,tint:String) -> void:
	var lower := 100
	var upper := -100
	var points:Array[Vector2] = []
	for i in range(0,coords.size(),2):
		points.append(Vector2(coords[i],coords[i+1]))
		lower = mini(lower,coords[i+1])
		upper = maxi(upper,coords[i+1])
	for y in range(lower,upper):
		var sides := []
		for i in points.size():
			var a := points[i-1]
			var b := points[i]
			if (a.y<=y)==(b.y<=y): continue
			sides.append(roundi(lerpf(a.x,b.x,(y-a.y)/(b.y-a.y))))
		sides.sort()
		for i in range(0,sides.size()-1,2):
			im.fill_rect(Rect2i(ORIGIN.x+sides[i],ORIGIN.y+y,sides[i+1]-sides[i]+1,1),Color(tint))


static func _shade(im:Image,x:int,y:int,w:int,h:int,tint:String) -> void:
	for row in range(-h,h):
		var span := roundi(w*sqrt(1.0-pow(float(row)/h,2)))
		im.fill_rect(Rect2i(ORIGIN.x+x-span,ORIGIN.y+y+row,span*2+1,1),Color(tint))


static func _shelter(im:Image) -> void:
	_shade(im,-37,-4,44,11,"201b3380")
	_shade(im,-37,-5,40,8,"141323b9")
	# Rear brace, pegged guy lines and a ridgeline of bent willow.
	for x in [-76,-55,-27]:
		var y := -51 if x==-55 else (-45 if x==-27 else -12)
		_line(im,x-1,y,x+3,y-8,INK)
		_line(im,x,y,x+4,y-8,"935938")
		_line(im,x+1,y,x+5,y-8,INK)
		_line(im,x+1,y-4,x+4,y-8,GOLD)
		_line(im,x+2,y-2,x-2,y-7,INK)
		_line(im,x+3,y-2,x-1,y-7,"b7723c")
		_line(im,x+4,y-2,x,y-7,INK)
	for pair in [[-56,-51,-85,-7],[-26,-45,1,-12],[-26,-45,-62,3]]:
		var ax:int=pair[2]
		var ay:int=pair[3]
		_line(im,ax-1,ay,ax-2,ay-5,INK)
		_line(im,ax,ay,ax-1,ay-5,"9b5e43")
		_line(im,ax+1,ay,ax,ay-5,INK)
		_line(im,pair[0],pair[1],ax-1,ay-3,"573137")
		_line(im,pair[0],pair[1]-1,ax-1,ay-4,LINEN)
	# Woven canvas with a slight dip between the two supports.
	_panel(im,[-76,-9,-64,-28,-56,-52,-42,-49,-26,-47,-18,-26,-5,-5,-45,2],INK)
	_panel(im,[-74,-10,-63,-28,-55,-50,-42,-47,-27,-45,-44,0],"bd4d30")
	_panel(im,[-71,-15,-63,-28,-55,-50,-42,-47,-27,-45,-42,-5],"ef8538")
	_panel(im,[-55,-50,-42,-47,-27,-45,-28,-41,-42,-42,-56,-45],GOLD)
	_panel(im,[-69,-18,-55,-48,-57,-36],"ffd870")
	_panel(im,[-65,-14,-49,-43,-55,-28,-54,-29,-62,-12],"ffc95b")
	_panel(im,[-56,-11,-36,-44,-41,-31,-53,-10],"ffa845")
	_panel(im,[-56,-11,-46,-40,-53,-28],"df692c")
	_panel(im,[-50,-10,-39,-38,-43,-19],"bd4b2e")
	_panel(im,[-42,-7,-28,-43,-34,-17],"ffba52")
	for i in 2:
		var x := -55+i*23
		_line(im,x,-48+5*i,x-14,-14+i*6,RED)
		_line(im,x+1,-48+5*i,x-13,-14+i*6,GOLD)
	# The indigo hem is stitched with amber thread and brass rivets.
	_panel(im,[-74,-12,-71,-17,-42,-8,-44,0],DARK)
	_line(im,-71,-16,-42,-7,GOLD)
	_line(im,-73,-12,-44,-3,TEAL)
	_line(im,-73,-11,-45,-2,"53a3a0")
	for i in 6:
		var x := -70+i*5
		var y := -13+roundi(i*1.5)
		_line(im,x,y,x+1,y,GOLD)
	# The open vestibule and lamp-lit bedroll.
	_panel(im,[-45,0,-35,-22,-26,-45,-19,-26,-7,-6],"e87e3b")
	_panel(im,[-40,-1,-30,-26,-26,-38,-12,-6],RED)
	_panel(im,[-38,-2,-29,-25,-26,-35,-14,-6],INK)
	_panel(im,[-36,-3,-26,-29,-20,-10,-17,-6],"48253a")
	_panel(im,[-34,-4,-26,-19,-20,-8,-20,-6],"793233")
	_panel(im,[-33,-5,-31,-10,-23,-11,-20,-7],"c06336")
	_panel(im,[-32,-7,-30,-10,-24,-10,-24,-8],GOLD)
	# Twin tied flaps and high ridge cap.
	_panel(im,[-45,0,-38,-15,-38,-21,-27,-44,-30,-33,-34,-16,-39,-3],GOLD)
	_panel(im,[-38,-19,-29,-37,-35,-14],"f69639")
	_panel(im,[-26,-45,-21,-34,-16,-18,-8,-7,-15,-7,-21,-22],"ffbd55")
	_line(im,-26,-44,-18,-22,LINEN)
	_line(im,-18,-22,-8,-8,LINEN)
	_line(im,-27,-40,-39,-4,"fff798")
	for x in [-37,-18]:
		_line(im,x-2,-19,x+2,-18,DARK)
		_line(im,x-2,-18,x+2,-17,TEAL)
		_line(im,x-1,-17,x,-15,GOLD)
	_line(im,-55,-51,-42,-48,LINEN)
	_line(im,-42,-48,-26,-46,LINEN)
	_line(im,-56,-49,-42,-45,"db7035")
	_line(im,-42,-45,-26,-43,"db7035")
	# A four-point compass embroidered on the wall.
	for d in [-1,1]:
		_panel(im,[-53,-27,-55+d*8,-26,-53,-24,-54,-18,-56,-24,-54,-35],RED)
	_line(im,-54,-32,-54,-21,LINEN)
	_line(im,-58,-26,-50,-26,LINEN)
	_shade(im,-54,-26,2,2,DARK)
	_shade(im,-54,-26,1,1,JADE)
	# Knotted front rope casts a separate thin shadow.
	_line(im,-28,-46,-43,-19,"693735")
	_line(im,-43,-19,-62,0,"693735")
	_line(im,-28,-47,-43,-20,LINEN)
	_line(im,-43,-20,-62,-1,LINEN)
	# Patterned wool rug and tassels just outside the entrance.
	_panel(im,[-39,-2,-16,-5,-3,6,-27,10],INK)
	_panel(im,[-37,-2,-17,-4,-5,6,-26,9],TEAL)
	for i in 3:
		_line(im,-36+i,-2+i,-17+i,-4+i,["5cc2ad",GOLD,DARK][i])
		_line(im,-28+i,6+i,-8+i,3+i,[DARK,GOLD,"5cc2ad"][i])
	_panel(im,[-28,2,-22,0,-16,1,-22,5],GOLD)
	_line(im,-24,2,-20,2,RED)
	for i in 9:
		var y := 9-roundi(i*0.375)
		_line(im,-27+i*3,y,-26+i*3,y+1,LINEN if i%2 else GOLD)
	# A canvas satchel with a rolled-up blanket beside it.
	_shade(im,-71,0,11,4,"13102499")
	_panel(im,[-80,-3,-78,-12,-70,-12,-66,-7,-66,0,-70,2,-78,1],INK)
	_panel(im,[-78,-2,-77,-10,-70,-10,-68,-7,-68,0,-73,1],"8c4832")
	_panel(im,[-78,-7,-76,-10,-69,-10,-68,-6,-73,-4],"dc7943")
	_line(im,-73,-9,-73,-1,"5c3131")
	_line(im,-74,-6,-72,-6,GOLD)
	for c in [[-76,INK,4],[-75,DARK,3],[-74,TEAL,2],[-74,JADE,1]]:
		_shade(im,c[0],-13,c[2]+2,c[2],c[1])
	_line(im,-77,-15,-77,-11,"d8934b")
	_line(im,-72,-15,-72,-11,"d8934b")
	# A loop-handled, brass-framed hanging lantern.
	_line(im,-30,-40,-24,-40,DARK)
	_line(im,-27,-42,-27,-36,INK)
	_panel(im,[-31,-34,-27,-38,-23,-34,-23,-28,-31,-28],INK)
	_line(im,-29,-35,-25,-35,GOLD)
	_panel(im,[-29,-34,-25,-34,-25,-29,-29,-29],"f08832")
	_line(im,-27,-33,-27,-30,"ffffbf")
	_line(im,-30,-29,-24,-29,GOLD)


const JADE = "72c7ad"


static func _hearth(im:Image) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 561
	_shade(im,27,4,20,9,"321b3477")
	_shade(im,27,4,14,7,"432538")
	for i in 45:
		var point := (Vector2(27,4)+Vector2.from_angle(rng.randf()*TAU)*Vector2(12,6)*rng.randf()).round()
		_line(im,point.x,point.y,point.x+1,point.y,["7c4236","bc5834","ff8143","251e31"][i%4])
	for i in 13:
		var v := Vector2.from_angle(i*TAU/13)
		var x := roundi(27+v.x*14)
		var y := roundi(4+v.y*7)
		_shade(im,x,y,4,3,INK)
		_shade(im,x,y-1,3,2,"946051")
		_shade(im,x-roundi(v.x),y-2,2,1,"feb760" if i%2 else "ffa45c")
		_line(im,x,y-2,x+1,y-2,LINEN)
	for side in [-1,1]:
		for j in 4:
			_line(im,27-side*7,1-j,27+side*7,6-j,[INK,"592c34",RED,"ee8440"][j])
		_shade(im,27+side*7,4,2,2,INK)
		_shade(im,27+side*7,4,1,1,"e78c57")
	# Tripod and hooked kettle.
	for x in [16,39,44]:
		_line(im,32,-30,x,5,INK)
		_line(im,33,-30,x+1,5,"9b513c")
		_line(im,34,-30,x+2,5,INK)
		_line(im,32,-25,x-1,3,GOLD)
	_line(im,30,-25,36,-25,GOLD)
	_line(im,31,-24,35,-24,"f69942")
	_line(im,33,-24,33,-19,INK)
	_line(im,33,-19,28,-15,INK)
	_line(im,33,-19,38,-15,INK)
	_shade(im,33,-12,6,5,INK)
	_shade(im,33,-12,5,4,"485161")
	_shade(im,34,-12,4,4,DARK)
	_line(im,27,-16,39,-16,INK)
	_line(im,27,-15,39,-15,"97a6a2")
	_line(im,29,-10,30,-9,"ffb04d")
	_line(im,31,-8,35,-8,"ef773c")


static func _make() -> Texture2D:
	var im = Image.create(150,88,false,Image.FORMAT_RGBA8)
	var rng = RandomNumberGenerator.new()
	rng.seed = 975
	for i in 130:
		var p = Vector2(-14,1)+Vector2.from_angle(rng.randf()*TAU)*Vector2(62,14)*sqrt(rng.randf())
		_line(im,roundi(p.x),roundi(p.y),roundi(p.x)+rng.randi_range(1,4),roundi(p.y),["61392c55","d7944488","fff09968"][i%3])
	_shelter(im)
	_hearth(im)
	return ImageTexture.create_from_image(im)


static func draw(g,at:Vector2) -> void:
	if not _camp: _camp = _make()
	var p := at.round()
	var t:float = g.t
	g.draw_texture(_camp,p-Vector2(ORIGIN))
	var fire := p+Vector2(27,2)
	for i in 5:
		var radius := 35.0-i*6.0 + sin(t*8)*1.5
		g.draw_circle(fire,radius,Color(1.0,0.48,0.12,0.046+i*0.017))
		g.draw_circle(p+Vector2(-27,-32),radius*0.47,Color(1.0,0.74,0.31,0.057))
	# The tip of each tongue bends as it jumps.
	for i in 7:
		var height := roundi(5 + sin(t*14+i*2)*2+(3-absi(i-3))*2.8)
		for y in height:
			var x := roundi(i*2-6+sin(t*11+i*3+y*0.53)*y*0.18)-1
			var tint := Color("ff5b29")
			if y < height*0.73: tint = Color("ffab39")
			if y < height*0.42: tint = Color("fff58e")
			g.draw_rect(Rect2(fire+Vector2(x,-y),Vector2(3 if y<height-2 else 1,1)),tint)
	for i in 11:
		var progress := fposmod(t*0.77+i*0.132,1.0)
		var ember := fire+Vector2(sin(i*7+t*4)*6-progress*9,-11-progress*27)
		g.draw_rect(Rect2(ember.round(),Vector2.ONE),Color(1.0,0.85,0.44,1-progress))
	for i in 6:
		var progress := fposmod(t*0.54+i*0.16,1.0)
		var steam := p+Vector2(33+sin(t*6+progress*9)*2+progress*5,-17-progress*21)
		g.draw_circle(steam.round(),1+floorf(progress*3),Color(1.0,0.95,0.8,(1-progress)*0.43))
	for i in 14:
		var y := roundf(sin(i*0.47-t*6)*1.25)
		var tip := p+Vector2(-55-i,-56+y)
		g.draw_rect(Rect2(tip,Vector2(1,7-i*0.36)),Color(TEAL if i<8 else DARK))
		g.draw_rect(Rect2(tip,Vector2.ONE),Color(GOLD))
