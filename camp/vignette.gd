extends RefCounted
## A pocket landscape behind the equipment paper doll, drawn once at half resolution.

const W := 169
const H := 214


static func _pine(img:Image, x:int, y:int, height:int, col:Color, rng:RandomNumberGenerator) -> void:
	img.fill_rect(Rect2i(x, y-height, 1, height), col)
	for i in range(2,height-2):
		var half := maxi(1,int((0.7 + 0.34*sin(i*0.64)) * i * 0.29 + rng.randf()))
		img.fill_rect(Rect2i(x-half, y-height+i, half*2+1, 1), col)
		if rng.randf() < 0.31:
			img.fill_rect(Rect2i(x+half-rng.randi_range(0,2), y-height+i, 2, 1), col.lightened(0.06))


static func _mountains(img:Image, ridge:Array, col:Color, rng:RandomNumberGenerator) -> void:
	for i in range(ridge.size()-1):
		var a:Vector2i = ridge[i]
		var b:Vector2i = ridge[i+1]
		for x in range(a.x, b.x):
			var peak = int(lerpf(a.y, b.y, float(x-a.x)/(b.x-a.x))) + rng.randi_range(-1,1)
			var stone = col.lightened(0.1) if a.y < b.y else col
			img.fill_rect(Rect2i(x,peak,1,H-peak),stone)
			var snow = int(10.0 - (peak-42)*0.57 + rng.randf_range(-2.0,2.0))
			if snow > 0:
				img.fill_rect(Rect2i(x,peak,1,snow),stone.lerp(Color("f6bbc8"),0.56))


static func render() -> Texture2D:
	var img = Image.create(W,H,false,Image.FORMAT_RGBA8)
	var rng = RandomNumberGenerator.new()
	rng.seed = 5947
	for y in range(90):
		var sky := Color("111c40").lerp(Color("735487"),smoothstep(0,60,y))
		sky = sky.lerp(Color("fd9976"),smoothstep(46,76,y))
		img.fill_rect(Rect2i(0,y,W,1),sky)
	for i in range(86):
		var x = rng.randi_range(0,W-1)
		var y = rng.randi_range(0,52)
		var tint = Color("fff7d2").lerp(img.get_pixel(x,y),rng.randf_range(0.15,0.78))
		img.set_pixel(x,y,tint)
		if i % 10 == 0:
			img.fill_rect(Rect2i(x-1,y,3,1),tint)
			img.fill_rect(Rect2i(x,y-1,1,3),tint)
	for y in range(60):
		for x in range(54,114):
			var d = Vector2(84,29).distance_to(Vector2(x,y))
			if d > 27:
				continue
			var tint = img.get_pixel(x,y).lerp(Color("ffe7ad"), 0.45*pow(1.0-d/28,2))
			if d < 13 and Vector2(90,24).distance_to(Vector2(x,y)) > 11.1:
				tint = Color("ffefba")
			img.set_pixel(x,y,tint)
	for i in range(43):
		var x = rng.randi_range(0,W-1)
		var y = rng.randi_range(35,69)
		var pink = Color("f39499").lerp(img.get_pixel(x,y),rng.randf_range(0.44,0.92))
		img.fill_rect(Rect2i(x,y,rng.randi_range(3,24),1),pink)
	_mountains(img,[Vector2i(0,59),Vector2i(24,25),Vector2i(54,63),Vector2i(63,52),
		Vector2i(79,69),Vector2i(92,62),Vector2i(103,67),Vector2i(125,34),
		Vector2i(136,51),Vector2i(146,44),Vector2i(W,69)],Color("534a74"),rng)
	_mountains(img,[Vector2i(0,55),Vector2i(28,70),Vector2i(43,58),Vector2i(78,82),
		Vector2i(110,78),Vector2i(135,61),Vector2i(W,53)],Color("333759"),rng)
	for i in range(90):
		var x = rng.randi_range(0,W-1)
		_pine(img,x,84 - int(abs(x-83)*0.17),rng.randi_range(4,12),Color("263054"),rng)
	for y in range(84,128):
		var tint := Color("986d96").lerp(Color("233457"),(y-84)/44.0)
		img.fill_rect(Rect2i(0,y,W,1),tint)
		for line in range(15):
			var x = rng.randi_range(2,W-4)
			var light := tint.lerp(Color("ffdda5"), 0.12 if abs(x-84)>12 else 0.55)
			img.fill_rect(Rect2i(x,y,rng.randi_range(1,8),1),light)
	for i in range(58):
		var x = rng.randi_range(0,W-1)
		if abs(x-84) > 24:
			_pine(img,x,133,rng.randi_range(19,42) + int(abs(x-84)*0.28),Color("182743"),rng)
	for x in range(W):
		var edge = int(111 + sin(x*0.125)*2 + sin(x*0.044)*3) + rng.randi_range(0,1)
		img.fill_rect(Rect2i(x,edge,1,H-edge),Color("121e32"))
		img.fill_rect(Rect2i(x,edge-1,1,rng.randi_range(1,3)),Color("42646c"))
		var blades = rng.randi_range(0,4)
		img.fill_rect(Rect2i(x,edge-blades,1,blades),Color("386071"))
	for i in range(153):
		var x = rng.randi_range(0,W-1)
		var y = rng.randi_range(117,142)
		var stone = Color("1c3046").lerp(Color("355267"),rng.randf())
		img.fill_rect(Rect2i(x,y,rng.randi_range(1,8),1),stone)
		if abs(x-84)>21 and i%3 == 0:
			var size_y = rng.randi_range(2,8)
			img.fill_rect(Rect2i(x,y-size_y,1,size_y), Color("2e5954"))
			img.fill_rect(Rect2i(x,y-size_y,2,2), Color("dd8d48") if i%2 else Color("ffcf6f"))
	for y in range(132,H):
		for x in range(W):
			img.set_pixel(x,y,img.get_pixel(x,y).lerp(Color("0c1425"),smoothstep(130,179,y)))
	return ImageTexture.create_from_image(img)
