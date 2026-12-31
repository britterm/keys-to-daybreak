extends RefCounted

# The same layered sprites serve gameplay, gear portraits and inventory.
# All angles are applied on the pixel grid and baked once per pose.
const FORGE = preload("res://art/forge.gd").PARTS
const GEAR = preload("res://art/sprites.gd").PARTS
const BEASTS = preload("res://art/beasts.gd").PARTS
const ASPECTS = preload("res://art/aspects.gd").PARTS
const SPIRITS = preload("res://art/spirits.gd").PARTS
const LIMBS = preload("res://art/spirits.gd").LIMBS
const Regional = preload("res://art/regional.gd")
const LINE = Color("101126")
const EMERALD = Color("36949a")
const ROSE = Color("dc5641")
const LEATHER = Color("a56546")
const SLATE = Color("5c6f88")
const IVORY = Color("ffe6ab")
const BRASS = Color("e8ad51")
const AUTO = Vector2(-1,-1)
const WEAPONS = ["sword","axe","hammer","bow","crossbow","spear","gun","staff","blade"]
const BACK = ["hood_back","helm_back","hat_back"]
const HEAD = ["hood","helmet","hat"]
const CHEST = ["scout","plate","robe"]
const ARMS = ["wrap","shoulder","silk"]
const FIST = ["fist","mitt","hand"]
const FEET = ["boot","sabatons","slipper"]
const GRIP = {
	"sword":Vector2(3,4), "blade":Vector2(3,4), "axe":Vector2(4,7),
	"hammer":Vector2(4,6), "spear":Vector2(8,4), "gun":Vector2(6,4),
	"bow":Vector2(6,10), "crossbow":Vector2(6,8), "staff":Vector2(5,5),
}
const FIXED = {
	"k":Color("101125"), "n":Color("22213d"),
	"a":Color("803e34"), "b":Color("c16c32"), "c":Color("ffbf50"), "d":Color("fff1a2"),
	"q":Color("404363"), "w":Color("7c93b0"), "e":Color("bbd9e6"), "r":Color("f4fffb"),
	"f":Color("642736"), "g":Color("b23139"), "h":Color("ff5e33"), "i":Color("ffd050"),
	"u":Color("72d1dc"), "v":Color("84f8e1"), "x":Color("c2fff6"), "y":Color("ffffdf")
}
const MAGIC = {"fire":Color("ff622e"),"lightning":Color("cb9aff"),"frost":Color("57d9ff")}
var _canvas: CanvasItem
var _at: Vector2
var _zoom: float
var _light: Color
var _cache := {}
var _base := {}

func _setup(canvas: CanvasItem, p: Vector2, scale_factor = 1.0) -> void:
	_canvas = canvas
	_at = p.round()
	_zoom = scale_factor
	_light = Color.WHITE
	# Bound the cache when cycling many combinations of procedural gear.
	if _cache.size() > 2200 or _base.size() > 750:
		_cache.clear()
		_base.clear()

func _pattern(part: String, tint: Color) -> Image:
	var key = part + str(tint.to_rgba32())
	if _base.has(key):
		return _base[key]
	var rows: Array
	if GEAR.has(part):
		rows = GEAR[part]
	elif FORGE.has(part):
		rows = FORGE[part]
	elif BEASTS.has(part):
		rows = BEASTS[part]
	elif Regional.PARTS.has(part):
		rows = Regional.PARTS[part]
	elif Regional.FACES.has(part):
		rows = []
		for line in Regional.FACES[part]: rows.append(line+line.reverse())
	elif LIMBS.has(part):
		rows = LIMBS[part]
	elif SPIRITS.has(part):
		rows = []
		for line in SPIRITS[part]: rows.append(line+line.reverse())
	else:
		rows = ASPECTS[part]
	var w := 0
	for row in rows:
		w = maxi(w, row.length())
	var pic := Image.create_empty(w,rows.size(),false,Image.FORMAT_RGBA8)
	var pal := FIXED.duplicate()
	pal["1"] = tint.lerp(LINE,0.78)
	pal["2"] = tint.lerp(Color("1e173e"),0.54)
	pal["3"] = tint.lerp(Color("322652"),0.24)
	pal["4"] = tint
	pal["5"] = tint.lerp(Color("fff3d5"),0.42)
	pal["6"] = tint.lerp(Color("fffde1"),0.88)
	if part in WEAPONS and part != "staff" and part != "blade":
		pal["e"] = tint
		pal["w"] = tint.lerp(Color("3f4b81"),0.47)
		pal["h"] = tint.lerp(Color("f69d4b"),0.30)
	for y in rows.size():
		var row: String = rows[y]
		for x in row.length():
			if row[x] != ".":
				pic.set_pixel(x,y,pal[row[x]])
	_base[key] = pic
	return pic

func _bake(part: String,tint: Color,flip: bool,angle: float,pin: Vector2) -> Array:
	var source := _pattern(part,tint)
	var dims := Vector2(source.get_size())
	if pin == AUTO:
		pin = (dims * 0.5).floor()
	# Compute a tight bounding box in rotated coordinates.
	var anchor := pin + Vector2(0.5,0.5)
	var basis := Transform2D(angle,Vector2.ZERO)
	if flip:
		basis.x.x *= -1
		basis.y.x *= -1
	var border := Rect2(-anchor,dims)
	var frame := (basis * border).grow(1)
	var low := frame.position.floor()
	var size := Vector2i(frame.end.ceil() - low)
	var pic := Image.create_empty(size.x,size.y,false,Image.FORMAT_RGBA8)
	var inv := basis.affine_inverse()
	var start := inv * low + anchor
	for y in size.y:
		var pt := start + inv.y * y
		for x in size.x:
			if pt.x >= 0 and pt.y >= 0 and pt.x < dims.x and pt.y < dims.y:
				var col := source.get_pixel(int(pt.x),int(pt.y))
				if col.a > 0.0:
					pic.set_pixel(x,y,col)
					for d in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
						if pic.get_pixel(x+d.x,y+d.y).a == 0.0:
							pic.set_pixel(x+d.x,y+d.y,LINE)
			pt += inv.x
	return [ImageTexture.create_from_image(pic),low]

func _stamp(part: String,offset: Vector2,tint: Color,flip = false,angle = 0.0,pin = AUTO,stretch = Vector2.ONE) -> void:
	var turn := posmod(roundi(angle*48.0/TAU),48)
	var key = hash([part,tint.to_rgba32(),flip,turn,pin])
	var baked = _cache.get(key)
	if baked == null:
		baked = _bake(part,tint,flip,turn*TAU/48.0,pin)
		_cache[key] = baked
	var zoom: Vector2 = stretch*_zoom
	var tex: Texture2D = baked[0]
	var pos: Vector2 = _at + offset.round()*_zoom + baked[1]*zoom
	var dest := Rect2(pos.round(),(Vector2(tex.get_size())*zoom).round())
	_canvas.draw_texture_rect(tex,dest,false,_light)

func _shadow(radius: int, depth: int) -> void:
	for row in range(-depth,depth):
		var width := roundi(radius*sqrt(1.0-pow((row+0.5)/depth,2.0)))
		_canvas.draw_rect(Rect2(_at+Vector2(-width,row)*_zoom,Vector2(2*width,1)*_zoom),Color("0c0c235d"))

func _dot(pos: Vector2,w: int,h: int,col: Color) -> void:
	_canvas.draw_rect(Rect2(_at + pos.round()*_zoom,Vector2(w,h)*_zoom),col*_light)

func _gear(gear: Dictionary, slot: String, fallback: Color) -> Color:
	return gear.get(slot,{}).get("color",fallback)

func _style(gear: Dictionary,slot: String) -> int:
	return clampi(gear.get(slot,{}).get("style",0),0,2)

func _weapon_sprite(item: Dictionary,kind: String) -> String:
	if item.has("perk"): return "line%d_%s"%[item.style,kind]
	return "fine_" + kind if item.get("tier",0)>=2 else kind

func _weapon_tint(item: Dictionary) -> Color:
	if item.has("perk"): return item.color
	if item.get("kind","sword") in ["blade","staff"]:
		return MAGIC.get(item.get("element",""),item.get("color",EMERALD))
	return item.get("color",SLATE)

func icon(c: CanvasItem,p: Vector2,item: Dictionary,scale_factor: float) -> void:
	_setup(c,p,scale_factor)
	var kind: String = item.get("kind",item.get("slot","sword"))
	if kind == "weapon":
		kind = "sword"
	var style := clampi(item.get("style",0),0,2)
	var col: Color = item.get("color",SLATE)
	if item.get("empty",false):
		_light = Color(0.65,0.78,0.88,0.50)
	if kind in WEAPONS:
		var angle = -PI/4.0 if kind != "bow" else -PI/6.0
		if kind == "spear":
			_zoom *= 0.87
		var sprite := _weapon_sprite(item,kind)
		_stamp(sprite,Vector2.ZERO,_weapon_tint(item),false,angle)
		return
	match kind:
		"head":
			if style == 1:
				_stamp("plume",Vector2(-3,-6),col)
			_stamp(HEAD[style],Vector2(0,1 if style == 1 else 0),col)
		"chest":
			_stamp(ARMS[style],Vector2(-6,-3),col)
			_stamp(ARMS[style],Vector2(6,-3),col,true)
			_stamp(CHEST[style],Vector2(0,1),col)
		"legs": _stamp("trousers",Vector2.ZERO,col)
		"feet": _stamp("boots",Vector2.ZERO,col)
		"hands": _stamp("gauntlets",Vector2.ZERO,col)
		"cape": _stamp("mantle",Vector2.ZERO,col)
		_: _stamp("ring",Vector2.ZERO,col)

func hero(c: CanvasItem,p: Vector2,aim: Vector2,t: float,moving: bool,action: String,progress: float,gear: Dictionary) -> void:
	hero_preview(c,p,aim,t,moving,action,progress,gear,1.0)

func hero_preview(c: CanvasItem,p: Vector2,aim: Vector2,t: float,moving: bool,action: String,progress: float,gear: Dictionary,scale_factor: float) -> void:
	_setup(c,p,scale_factor)
	_shadow(9,3)
	var mirror := aim.x < 0
	var side := -1 if mirror else 1
	var weapon: Dictionary = gear.get("weapon",{})
	var kind: String = weapon.get("kind","sword")
	if kind not in WEAPONS:
		kind = "sword"
	var sprite := _weapon_sprite(weapon,kind)
	var tint := _weapon_tint(weapon)
	var hood := _style(gear,"head")
	var coat := _style(gear,"chest")
	var glove := _style(gear,"hands")
	var cloth := _gear(gear,"chest",EMERALD)
	var hat := _gear(gear,"head",cloth)
	var cape := _gear(gear,"cape",ROSE)
	var boots := _gear(gear,"feet",LEATHER)
	var hands := _gear(gear,"hands",LEATHER)
	var legs := _gear(gear,"legs",SLATE)

	# Shared skeleton. Each action has anticipation, contact and recovery.
	var phase := t * 19.0
	var stride := sin(phase) if moving else 0.0
	var breath := sin(t*3.5)
	var lift := absf(stride)*2.3 if moving else 0.0
	var lean := 1.5 if moving else 0.0
	var tilt := 0.10 if moving else 0.0
	var elevation := 0.0
	var facing_away := aim.y < -0.68
	var target := atan2(aim.y,absf(aim.x))
	var angle := -0.68 + target*0.24
	var grip := Vector2(6.0-stride*2,-8.0)
	var offhand := Vector2(-5+stride*2,-8)
	var two_handed := false
	var back_weapon := false
	match kind:
		"bow","gun","crossbow":
			angle = target*0.72
			grip = Vector2(6,-10)
		"spear","staff":
			angle = -1.07 + target*0.14
			grip = Vector2(7,-8)
		"hammer","axe":
			angle = -0.92
			grip = Vector2(7,-7)

	var ready_angle := angle
	var ready_grip := grip
	var u := clampf(progress,0,1)
	var wind := sin(minf(u/0.27,1)*PI)
	var hit := smoothstep(0.12,0.53,u)*(1.0-smoothstep(0.59,1,u))
	var pulse := sin(u*PI)
	match action:
		"fall":
			var drop := smoothstep(0.1,0.81,u)
			lean = -2.6*wind+3*drop
			lift = -6*drop
			tilt = -0.2*wind+0.58*drop
			angle = lerp_angle(ready_angle,0.51,drop)
			grip = ready_grip.lerp(Vector2(8,-5),drop)
			offhand = Vector2(-6-3*wind,-10+6*drop)
			stride = 0
			facing_away = false
		"cleave","quake":
			var hammer := action=="quake"
			var contact := 0.55 if hammer else 0.46
			var drive := smoothstep(contact-0.24,contact,u)
			angle = lerpf(-2.54 if hammer else -1.96,target+(0.64 if hammer else 1.18),drive)
			grip = Vector2(1,-14+6*drive)+Vector2.from_angle(angle)*7
			elevation = (13 if hammer else 6)*sin(PI*clampf(u/contact,0,1))
			lean = -4*wind+5*hit
			lift -= 3.5*hit
			tilt = -0.47*wind+0.44*hit
			two_handed = true
		"hook","trip":
			var low := action=="trip"
			var follow := smoothstep(0.36,0.78,u)
			angle = target+lerpf(1.48,-1.5,smoothstep(0.04,0.83,u))
			grip = Vector2(1,-7 if low else -10)+Vector2.from_angle(angle)*(4+6*pulse-6*follow)
			lean += 4*hit-5*follow
			lift -= pulse*(5 if low else 2)
			tilt = 0.28*pulse
			two_handed = true
		"skewer":
			angle = target
			var lunge := smoothstep(0.24,0.42,u)
			grip = Vector2(1,-10)+Vector2.from_angle(angle)*(13*lunge-6*wind)
			lean += 6*hit-4*wind
			lift -= 3*pulse
			tilt = 0.41*hit-0.15*wind
			stride = hit
			two_handed = true
		"longshot","wildfire":
			var volley := action=="wildfire"
			var release := smoothstep(0.44 if volley else 0.54,0.68,u)
			angle = target-0.34*wind if volley else target
			grip = Vector2(1,-11)+Vector2.from_angle(angle)*(8+3*pulse)
			offhand = Vector2(1,-11)-Vector2.from_angle(angle)*(8*pulse-8*release)
			tilt = -0.25*pulse
			lean -= 3*pulse
			if volley: elevation = 6*pulse
			else: lift -= 4*pulse
		"fuse_bolt","net","cannon","blast":
			var cannon := action=="cannon"
			var contact := 0.42 if cannon else (0.26 if action=="blast" else 0.34)
			var kick := smoothstep(contact,contact+0.1,u)*(1.0-smoothstep(0.58,0.9,u))
			var kick_size := 7.0 if cannon else (5.0 if action=="blast" else 3.3)
			angle = target-kick*kick_size*0.11+wind*(0.24 if action=="net" else -0.22)
			grip = Vector2(1,-11)+Vector2.from_angle(angle)*(6-kick*kick_size)
			offhand = grip+Vector2.from_angle(angle)*6
			lean -= kick*kick_size*0.66
			tilt = -kick*kick_size*0.05
			lift -= 3*pulse
		"tremor","gravity","seal":
			var wave := action=="tremor"
			var drop := smoothstep(0.17,0.4,u)
			angle = lerpf(-1.76,0.59 if wave else -1.27,drop)
			grip = Vector2(7,-12-8*wind)
			offhand = Vector2(-8-3*pulse,-7-10*pulse)
			lean += 2*wind
			tilt = 0.29*hit if wave else -0.13*pulse
			if wave:
				two_handed = true
				lift -= 4*hit
			else:
				elevation = pulse*(8 if action=="gravity" else 4)
		"cataclysm","spellwave":
			var wave := action=="spellwave"
			var release := smoothstep(0.25,0.47 if wave else 0.55,u)
			angle = lerpf(-2.13,target+(0.85 if wave else 0.0),release)
			grip = Vector2(2,-11)+Vector2.from_angle(angle)*(5+6*hit)
			offhand = Vector2(-7,-7-9*wind)
			lean = -4*wind+4*hit
			elevation = (4 if wave else 9)*pulse
			tilt = -0.2*wind+0.27*hit
		"slash":
			lean += hit*2
			tilt = hit*0.22
			angle = target - 1.38 + 2.72*smoothstep(0.01,0.73,u)
			grip = Vector2(3,-11) + Vector2.from_angle(angle)*6
		"brand":
			# Draw the spellblade upwards with the open hand held high.
			angle = target+1.26-2.64*smoothstep(0.01,0.72,u)
			grip = Vector2(3,-10)+Vector2.from_angle(angle)*7
			offhand = Vector2(-6,-8-9*pulse)
			lean += 3*hit-2*wind
			elevation = 2*pulse
			tilt = 0.21*hit
		"chop","hammer","slam":
			var strength := 1.0 if action == "chop" else 1.6
			var contact := 0.37 if action == "chop" else 0.49
			elevation = 7*strength*sin(PI*clampf(u/contact,0,1))
			var smash := smoothstep(contact-0.25,contact,u)
			lean += strength*(-wind*2+hit*2.5)
			lift -= hit*2
			tilt = lerpf(-0.35,0.36,smash)*pulse
			var finish := target + 0.55*absf(aim.x)
			angle = lerpf(-2.10,finish,smash)
			grip = Vector2(1,-14) + Vector2.from_angle(angle)*6 + Vector2(0,5)*smash
			two_handed = true
		"thrust":
			lean += 4*hit-2*wind
			tilt = hit*0.28
			angle = target
			grip = Vector2(3,-10) + Vector2.from_angle(angle)*(11.0*hit-3*wind)
			two_handed = true
		"bow":
			angle = target
			grip = Vector2(1,-11) + Vector2.from_angle(angle)*(8+2*pulse)
			var release := smoothstep(0.49,0.62,u)
			offhand = Vector2(1,-11) - Vector2.from_angle(angle)*(5*pulse-5*release)
			tilt = -wind*0.08
		"gun","crossbow":
			var recoil := smoothstep(0.28,0.34,u)*(1.0-smoothstep(0.34,0.87,u))*(5.0 if action=="gun" else 2.0)
			lean -= recoil*0.6
			angle = target-recoil*0.12
			tilt = -recoil*0.06
			grip = Vector2(2,-10) + Vector2.from_angle(angle)*(3-recoil*0.5)
			offhand = grip + Vector2.from_angle(angle)*6
		"cast":
			angle = lerpf(-1.4,target,smoothstep(0.0,0.45,u))
			grip = Vector2(4,-11) + Vector2.from_angle(angle)*4
			offhand = Vector2(-5,-8-6*pulse)
			elevation = pulse*2
			lean += pulse
		"sweep":
			lift -= 3*pulse
			angle = target + lerpf(1.7,-1.35,smoothstep(0.02,0.88,u))
			grip = Vector2(2,-8) + Vector2.from_angle(angle)*8
			tilt = pulse*0.18
			lean += 2*pulse
		"whirl":
			angle = target + (u-0.08)*TAU/0.31
			grip = Vector2(0,-10) + Vector2.from_angle(angle)*10
			lift -= 1.5 + cos(angle)*1.5
			back_weapon = sin(angle)<-0.35
			offhand = Vector2(0,-9) - Vector2.from_angle(angle)*7
			tilt = 0.14*cos(angle)
			facing_away = sin(angle) < -0.35
		"nova":
			angle = -1.57+0.5*pulse
			grip = Vector2(8,-10-8*pulse)
			offhand = Vector2(-8,-10-8*pulse)
			elevation = pulse*5
		"dash":
			angle = 2.60+0.45*pulse
			tilt = 0.24+0.37*pulse
			lean = 3+4*pulse
			grip = Vector2(-6-4*pulse,-10)
			offhand = Vector2(5+pulse*3,-10)
			back_weapon = true
			lift = -5 + 3*pulse
			stride = cos(u*PI)
		"blink":
			angle = target
			grip = Vector2(2,-10)+Vector2.from_angle(angle)*(5+5*pulse)
			offhand = Vector2(-5-pulse*3,-10-5*pulse)
			stride = -pulse
			elevation = 7*pulse
			tilt = 0.1+0.18*pulse
			_light = Color(1+2.7*pulse,1+1.8*pulse,1+3*pulse)
	if facing_away and action not in ["","whirl","dash","blink","nova"]:
		# Keep the leading hand outside the hood silhouette when aiming up.
		grip.x += 6.0*absf(aim.y)
		grip.y -= 3.0
		offhand += Vector2(6*absf(aim.y),-3)
	if action not in ["","dash","blink","whirl","fall"]:
		var relax := smoothstep(0.70,1.0,u)
		angle = lerp_angle(angle,ready_angle,relax)
		grip = grip.lerp(ready_grip,relax)
		two_handed = two_handed and relax < 0.75
	var root := Vector2(lean*side,-lift-elevation)
	var bob := Vector2(0,breath*0.6 if not moving else 0.0)
	var chest := root + Vector2(0,-10) + bob
	var head := root + Vector2((tilt*6+stride*0.6)*side,-20) + bob
	var grip_pos := root + grip*Vector2(side,1) + bob
	if two_handed:
		offhand = grip - Vector2.from_angle(angle)*3
	var off_pos := root + offhand*Vector2(side,1) + bob
	var winder := (sin(t*6)+1)*0.13
	var sweep := (0.68 if moving else 0.10) + winder
	if action in ["dash","blink"]:
		sweep = 0.72+0.65*pulse
	if gear.has("cape") and not facing_away:
		_stamp("cape_bottom",chest+Vector2(-3*side,-2),cape,mirror,sweep,Vector2(8,1))
		_stamp("sash",chest+Vector2(-6*side,-3),cape,mirror,0.4+winder+sweep*0.45,Vector2(7,0))
	if facing_away and sin(angle)<-0.5 and grip.y < -11:
		back_weapon = true
	if back_weapon:
		_stamp(sprite,grip_pos,tint,mirror,angle,GRIP[kind])
		_stamp(FIST[glove],grip_pos,hands,mirror,0.0)
	_stamp(ARMS[coat],chest+Vector2(4*side,-1),cloth,mirror)
	if not two_handed:
		_stamp(FIST[glove],off_pos,hands,mirror)
	for d in [1,-1]:
		var travel: float = d*stride
		var plant := Vector2((2.0*d+travel*3.5)*side,-3-elevation)
		if moving:
			plant.y -= maxf(0.0,d*cos(phase))*4
		if action=="dash":
			plant.x -= (2+3*pulse)*side
			plant.y -= 1.5*travel+1.5
		if action=="fall":
			plant.x -= 5*side*smoothstep(0.17,0.76,u)
			plant.y -= 2*pulse
			travel = 3.0*u
		_stamp("legging" if _style(gear,"legs")==1 else "leg",plant.lerp(root+Vector2(0,-9),0.48),legs,mirror,travel*0.23)
		_stamp(FEET[_style(gear,"feet")],plant,boots,mirror,travel*0.2)
	_stamp(CHEST[coat],chest,cloth,mirror,tilt*0.65)
	_stamp(ARMS[coat],chest+Vector2(-4*side,-1),cloth,mirror,tilt)
	if gear.has("cape") and facing_away:
		_stamp("mantle",chest+Vector2(0,-4),cape,mirror,winder+0.2*stride,Vector2(8,1),Vector2(0.88,0.83))
	if hood == 1:
		_stamp("plume",head+Vector2(-3*side,-8),hat,mirror,-winder)
	elif hood == 0:
		_stamp("hood_fold",head+Vector2(-5*side,-2),hat,mirror,tilt)
	_stamp(BACK[hood] if facing_away else HEAD[hood],head+Vector2(0,-3 if hood == 2 else 0),hat,mirror,tilt+target*0.065)
	_stamp("cowl_back" if facing_away else "cowl",chest+Vector2(0,-4),cape if gear.has("cape") else cloth,mirror,tilt*0.45)
	if not back_weapon:
		if action!="" and grip_pos.distance_to(chest)>8.0:
			_stamp("wrap",chest.lerp(grip_pos,0.56),cloth,mirror,angle-1.57)
		_stamp(sprite,grip_pos,tint,mirror,angle,GRIP[kind])
		if (action=="bow" and u<0.49) or (action=="longshot" and u<0.54) or (action=="wildfire" and u<0.44):
			_stamp("needle",off_pos,tint,mirror,angle,Vector2(0,1),Vector2(1.34,1))
			if action=="wildfire":
				for d in [-1,1]: _stamp("needle",off_pos,MAGIC.fire,mirror,angle+0.31*d,Vector2(0,1))
		if two_handed:
			_stamp(FIST[glove],off_pos,hands,mirror)
		_stamp(FIST[glove],grip_pos,hands,mirror)
		if kind in ["staff","blade"] and action=="":
			var tip := grip_pos+Vector2.from_angle(angle)*Vector2(side,1)*13
			var phase_glow := fposmod(t*1.8,1.0)
			_dot(tip+Vector2(3*sin(t*7),-3-phase_glow*5),1,1,Color(tint,1-phase_glow))

const PELTS = {
	"briar stag":Color("409570"),"thorn widow":Color("9c3f77"),
	"gilt knight":Color("97384b"),"bell warden":Color("6878ce"),
	"moss queen":Color("8fce58"),"lantern eel":Color("449ca6"),
	"cinder ram":Color("dc4b30"),"forge heart":Color("fa8e2a"),
	"prism owl":Color("65a8ee"),"glass serpent":Color("b280ff"),
	"hare":Color("e6bc92"), "mite":Color("d32e64"), "bat":Color("8961cb"),
	"slime":Color("64db8c"), "wolf":Color("646c91"), "wisp":Color("209ec1"),
	"beetle":Color("e89d34"), "shade":Color("7860bd"), "imp":Color("e8553b"),
	"isolation":Color("4d99bd"), "failure":Color("c48343"), "loss":Color("3ac4b7"),
	"judgment":Color("db4933"), "unknown":Color("a35bd7"), "fear":Color("bf305b"),
}

func monster(c: CanvasItem,p: Vector2,kind: String,aim: Vector2,t: float,moving: bool,action: String,progress: float,flash: float) -> void:
	_setup(c,p)
	var mirror := aim.x < 0.0
	var side := -1 if mirror else 1
	var coat: Color = PELTS.get(kind,ROSE)
	var step := t*16 if moving else t*3
	var bob := sin(step)
	var run := bob if moving else 0.0
	var tell := clampf(progress,0.0,1.0) if action=="tell" else 0.0
	var hit := sin(clampf(progress,0,1)*PI) if action=="hit" else 0.0
	var jump := Vector2((3*hit-2*tell)*side,2*tell-3*hit)
	var crouch := Vector2(1+0.28*tell,1-0.18*tell)
	var twitch := sin(35*t)*tell
	var glare := 1+clampf(flash,0,1)*8
	_light = Color(glare + tell*1.2,glare + tell*0.35,glare)
	if Regional.COATS.has(kind):
		Regional.draw(self,kind,mirror,t,run,tell,hit)
		return
	if SPIRITS.has(kind):
		_spirit(kind,coat,mirror,t,run,tell,hit)
		return
	match kind:
		"hare":
			_shadow(7,2)
			var hop := maxf(0.0,sin(step-0.3))*6 if moving else 0.0
			jump.y -= hop
			for d in [-1,1]:
				_stamp("bunny_foot",jump+Vector2(d*(3+run*2)*side,-1),coat,mirror,run*d*0.32)
				_stamp("ear",jump+Vector2((3+d*2)*side,-11+0.5*bob),coat,mirror,-0.4+0.32*d+run*0.42+sin(t*7)*0.09,Vector2(2,5))
			_stamp("drop",jump+Vector2(-7*side,-6+bob*1.3),Color("faebdf"),mirror)
			_stamp("hare",jump+Vector2(0,-6+bob),coat,mirror,run*0.16)
		"mite","beetle":
			var shell := kind == "beetle"
			var width := 8 if shell else 6
			_shadow(width+2,3)
			for d in [-1,1]:
				for row in 2:
					var bend := sin(step+row*2.8+d*1.6)
					var pt := Vector2(d*(width+1+row*2),-3-row*3+absf(bend)*1.4)
					_stamp("claw",jump+pt,coat,d==1,(bend*0.35+0.55*row)-0.3)
			if shell:
				_stamp("horn",jump+Vector2(10*side,-9+run),SLATE,mirror,tell*0.32-hit*0.7)
			_stamp(kind,jump+Vector2(twitch,-width-1+absf(run)*1.4),coat,mirror,run*0.09,AUTO,crouch)
		"bat":
			_shadow(6,2)
			jump.y -= 15+sin(t*7)*2.2
			var wing := sin(t*17)*0.6
			for d in [-1,1]:
				_stamp("wing",jump+Vector2(d*4,0),coat,d<0,wing+0.33-tell*0.8,Vector2(0,7))
			_stamp("bat",jump,coat,mirror,run*0.24)
		"slime":
			_shadow(7,3)
			var squash := (0.15 if moving else 0.08)*bob
			jump.y -= maxf(0.0,-run)*5
			_stamp("slime",jump+Vector2(twitch,-2),coat,mirror,0.08*run,Vector2(6,12),crouch*Vector2(1+squash,1-squash))
			if moving or tell:
				_stamp("drop",jump+Vector2(-6*side,-12+run*4-tell*5),coat,mirror,run*0.33)
		"wolf":
			_shadow(12,3)
			jump.y -= absf(run)*2
			_stamp("tail",jump+Vector2(-10*side,-10+sin(t*6)*1.5),coat,mirror,run*0.45)
			for d in [-1,1]:
				for stride in [-1,1]:
					var leg := Vector2((d*5+stride*(1.2+run*2))*side,-3-absf(run+stride)*1.5)
					_stamp("paw",jump+leg,coat.darkened(0.25) if stride < 0 else coat,mirror,stride*run*0.6)
			_stamp("wolf",jump+Vector2(-side,-9),coat,mirror,run*0.14)
			_stamp("snarl",jump+Vector2(6*side,-11+bob*1.5),coat,mirror,run*0.14-tell*0.53+hit*0.24)
		"wisp":
			_shadow(5,2)
			jump.y -= 13+sin(t*4.0)*3.0+tell*3
			for d in [-1,1]:
				_stamp("flame",jump+Vector2((d*2-sin(t*5)*2)*side,-6+3*sin(t*9+d)),coat,mirror,-0.15+sin(t*9)*0.43)
			_stamp("wisp",jump,coat,mirror,0.16*run)
			for n in 3:
				var u := fposmod(t*1.3+n*0.36,1)
				_dot(jump+Vector2(cos(t*4+n*2.0)*7,-u*14),1,2,Color("8deffe"))
		"shade":
			_shadow(8,2)
			jump.y -= 13+sin(t*5)*2.4+tell*4
			_stamp("shade",jump,coat,mirror,0.13*run)
			for d in [-1,1]:
				var reach := Vector2((d*7+hit*8)*side,4+sin(step+d)*2-tell*7)
				_stamp("shade_hand",jump+reach,coat,mirror,-hit*1.2)
		"imp":
			_shadow(7,2)
			jump.y -= absf(run)*2
			_stamp("imp_tail",jump+Vector2(-6*side,-6+bob),coat,mirror,run*0.4)
			for d in [-1,1]:
				_stamp("foot",jump+Vector2(d*(3+run*2)*side,-2),coat,mirror,run*d*0.34)
			_stamp("imp",jump+Vector2(twitch,-11+0.6*bob),coat,mirror,0.12*bob)
			for d in [-1,1]:
				_stamp("imp_arm",jump+Vector2((d*5-run*d+hit*4)*side,-7-tell*6+run*d*2),coat,d*side<0,hit*0.35-tell*0.9)
		_:
			_aspect(kind,coat,mirror,t,run,tell,hit)

func _spirit(kind: String,coat: Color,mirror: bool,t: float,run: float,tell: float,hit: float) -> void:
	_shadow(12,4)
	var side := -1 if mirror else 1
	var sway := sin(t*3.8)
	var root := Vector2((hit*3-tell*2)*side,-13+2*tell-3*hit-absf(run)*2)
	var tilt := 0.0
	match kind:
		"briar stag","cinder ram":
			var stag := kind=="briar stag"
			root.y -= 3 if stag else 0
			tilt = sway*0.07+run*0.1
			for d in [-1,1]:
				var hoof := Vector2(d*5+run*2,-2-absf(run-d)*2)
				_stamp("paw",hoof,coat,d<0,run*d*0.3,AUTO,Vector2(1.25,1.8))
				if stag:
					_stamp("antler",root+Vector2(d*5,-4),coat,d<0,tell*0.34-hit*0.24,Vector2(4,16),Vector2(0.8,0.8))
				else:
					_stamp("flame",root+Vector2(d*5,-8+sway*2-tell*4),Color("ffa52f"),d<0,d*sway*0.4,AUTO,Vector2(1,1.4))
		"thorn widow":
			root.y += 2+sway
			for d in [-1,1]:
				for j in 4:
					var beat := sin(t*9+j*2.7+d)
					var pt := root+Vector2(d*(6+j),j*3-4)
					_stamp("spindle",pt,coat,d<0,-0.71+0.42*j+beat*0.21-tell*0.35,Vector2(0,4))
		"gilt knight":
			root.y -= 2
			for d in [-1,1]:
				_stamp("foot",Vector2(d*4,-3-absf(run+d)*2),SLATE,d<0,run*d*0.25,AUTO,Vector2(1.3,1.4))
				var wrist := root+Vector2(d*10,3+d*run*3+hit*2)
				if d==side:
					_stamp("spear",wrist,BRASS,mirror,-1.23-tell*0.44+hit*1.43,Vector2(8,4))
				else:
					_stamp("shoulder_guard",wrist,coat,d<0,0.23*hit,AUTO,Vector2(0.69,0.91))
				_stamp("mitt",wrist,BRASS,d<0)
		"bell warden":
			root.y -= 6+sway*2+tell*4
			tilt = sway*0.24+tell*sin(t*21)*0.25
			for d in [-1,1]:
				for j in 3:
					_stamp("link",root+Vector2(d*(8+2*j),j*4+2+sway*d*2),coat,d<0,j*0.64)
		"moss queen":
			root.y += sway
			for d in [-1,1]:
				_stamp("shade_hand",root+Vector2(d*(11+3*hit),sway*d*2-9*tell+6),coat,d<0,0.42*tell,AUTO,Vector2(1.3,1.3))
				for j in 3:
					var f := fposmod(0.81*t+j*0.33+d*0.17,1)
					_dot(root+Vector2(d*(9+sin(f*6)*5),6-f*24),2,2,Color("d8fa85",1-f))
		"lantern eel","glass serpent":
			var eel := kind=="lantern eel"
			root.y -= (7 if eel else 3)+sway*3+tell*4
			tilt = run*0.16+sway*0.09
			for j in range(9,0,-1):
				var f := j/9.0
				var pt := root+Vector2((-19*f+sin(t*6+f*6)*4)*side,6+sin(f*2.52)*10-sway*2)
				var size := (2.3-1.5*f) if eel else (1.5-0.91*f)
				_stamp("drop" if eel else "scale",pt,coat,mirror,0.39*cos(t*6+f*4),AUTO,Vector2.ONE*size)
			if eel:
				for d in [-1,1]: _stamp("flame",root+Vector2(d*3,-10+sway-tell*3),Color("78efff"),d<0)
		"forge heart":
			root.y -= 4+sway*2+tell*2
			for j in 6:
				var a := t*(1.2+0.18*tell)+TAU*j/6
				var wrist := root+Vector2.from_angle(a)*(15+5*tell-4*hit)
				_stamp("scale",wrist,coat,false,a+PI/2)
				_dot(wrist,2,2,Color("ffe588"))
		"prism owl":
			root.y -= 6+sin(t*7)*2.0+4*tell
			tilt = 0.12*sway
			for d in [-1,1]:
				var flap := sin(t*7)*0.49-tell*0.4
				_stamp("pinion",root+Vector2(d*6,-1),coat,d<0,flap,Vector2(0,8))
				_stamp("claw",root+Vector2(d*4,10),BRASS,d>0,-0.2-run*0.2)
	_stamp(kind,root,coat,mirror,tilt,AUTO,Vector2(1+0.1*tell,1-0.12*tell))

func _aspect(kind: String,coat: Color,mirror: bool,t: float,run: float,tell: float,hit: float) -> void:
	_shadow(21 if kind=="fear" else 17,5)
	var side := -1 if mirror else 1
	var breath := sin(t*3.1)
	var root := Vector2(side*(hit*3-tell*2),-2*absf(run)+hit*2)
	var drift := Vector2(0,-3+breath*2.5-tell*4)
	match kind:
		"isolation":
			root += drift
			_stamp("bars",root+Vector2(0,-14),coat,mirror,run*0.09)
			for d in [-1,1]:
				var start := root+Vector2(d*11,-22)
				var wrist := root+Vector2(d*(23+tell*6-hit*9),-20+sin(4.0*t+d)*4-tell*12+hit*7)
				for i in 4:
					var f := i/4.0
					var link := start.lerp(wrist,f)+Vector2(0,(5-4*tell)*sin(PI*f))
					_stamp("link",link,coat,false,(f-0.5)*1.2)
				_stamp("shackle",wrist+Vector2(0,5),coat,d<0,-0.10+hit*0.72)
			_stamp("jailer",root+Vector2(side,-34+breath),coat,mirror,run*0.08)
		"failure":
			root.y += tell*4
			for d in [-1,1]:
				var foot := Vector2(d*(8+2*run),-5-maxf(0.0,d*run)*4)
				_stamp("greave",foot,coat,d==1,run*d*0.2)
			_stamp("breast",root+Vector2(0,-16),coat,mirror)
			for d in [-1,1]:
				var shoulder := root+Vector2(d*15,-25+breath-tell*5)
				_stamp("shoulder_guard",shoulder,coat,d<0,-tell*0.4)
				var reach := root+Vector2(d*(17+6*tell-6*hit),-14+run*d*4-tell*21+hit*6)
				_stamp("gauntlet",reach,coat,d<0,run*0.31-tell*2.3+hit*0.3)
			_stamp("broken",root+Vector2(side*2,-32+breath),coat,mirror,-0.08*tell+hit*0.25)
		"loss":
			root += drift
			for d in [-1,1]:
				var flap := sin(t*7+0.25*d)
				var shoulder := root+Vector2(d*4,-25)
				_stamp("moth_lace",shoulder,coat,d<0,flap*0.25-tell*0.7,Vector2(1,0))
				_stamp("moth_wing",shoulder,coat,d<0,flap*0.42-tell*0.37+hit*0.64,Vector2(1,16),Vector2(1+0.25*flap,1))
			_stamp("gown",root+Vector2(0,-14),coat,mirror,sin(t*2.1)*0.09)
			_stamp("weep",root+Vector2(side,-34),coat,mirror,sin(t*2.4)*0.15+hit*0.3)
			for d in [-1,1]:
				var u := fposmod(1.2*t+d*0.25,1.0)
				_dot(root+Vector2(d*5,-25+u*18),1,3,Color("91fff3"))
		"judgment":
			var head := root+Vector2(0,-34+breath)
			for n in 28:
				var ray := Vector2.from_angle(n*TAU/28.0+t*0.55)
				_dot(head+ray*(15+tell*3),2,2,BRASS)
				if n%4==0:
					_dot(head+ray*(18+tell*4),2,2,IVORY)
			for n in 6:
				var spark := head+Vector2(4*n-10,-8+sin(12*t+n*2.0)*3)
				_stamp("flame",spark,Color("ff9b21"),mirror,0.4*sin(t*9+n))
			_stamp("gown",root+Vector2(0,-13),coat,mirror,run*0.09)
			for d in [-1,1]:
				_stamp("shoulder_guard",root+Vector2(d*10,-21),Color("ac532f"),d<0,0.24)
			_stamp("skull",head,coat,mirror,-tell*0.26+hit*0.22)
			var swing := 0.14+sin(3*t)*0.13-tell*0.88+hit*1.76
			var grip := root+Vector2(side*(18+4*tell),-16+run*3-12*tell+5*hit)
			_stamp("great_axe",grip,coat,mirror,swing,Vector2(11,24))
			_stamp("gauntlet",grip,coat,mirror,swing*0.5,AUTO,Vector2(0.7,0.7))
			_stamp("gauntlet",root+Vector2(-14*side,-12-run*3-5*tell),coat,not mirror,-0.3,AUTO,Vector2(0.7,0.7))
		"unknown":
			root += drift
			for d in [-1,1]:
				for n in 2:
					var feeler := root+Vector2(d*(7-n*5),-22)
					var theta := sin(t*3.7+n*2.2+d)*0.4
					_stamp("tentacle",feeler,coat.darkened(n*0.23),d>0,theta+0.44-0.62*n+tell*0.94-hit*0.54,Vector2(10,3))
			_stamp("veil",root+Vector2(0,-30+breath),coat,mirror,sin(t*2.6)*0.09)
			for n in 4:
				var ray := Vector2.from_angle(t*1.35+TAU*n/4)
				var orb := root+Vector2(0,-29)+ray*Vector2(22,18)*(1+tell*0.4-hit*0.21)
				_stamp("watcher",orb,coat,mirror,sin(t*4+n)*0.23)
		"fear":
			root.y += breath*2-tell*6
			for d in [-1,1]:
				var flick := sin(t*4.5+d*0.6)
				_stamp("tatters",root+Vector2(d*10,-30),coat.darkened(0.32),d<0,flick*0.17+0.21-tell*0.5,Vector2(1,15))
				_stamp("tatters",root+Vector2(d*8,-27),coat.darkened(0.5),d<0,flick*0.2+1.26-tell*0.3,Vector2(1,15))
			_stamp("ribs",root+Vector2(0,-21),coat,mirror,run*0.07)
			var head := root+Vector2(side,-40+breath)
			for d in [-1,1]:
				var raise := sin(t*3+d)
				_stamp("antler",head+Vector2(d*12,-9),coat,d>0,-0.27+raise*0.08-tell*0.23,Vector2(8,18))
				var reach := root+Vector2(d*(23+6*tell-10*hit),-21+raise*3-21*tell+6*hit)
				_stamp("talon",reach,coat,d<0,-0.3+raise*0.12-tell*0.92+hit*0.93)
			_stamp("nightmare",head,coat,mirror,-0.1*tell+hit*0.23)
