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
const LEGS = ["leg","legging","greaves"]
const CAPES = ["cape_bottom","knight_cape","veil_cape"]
const JEWELS = preload("res://art/forge.gd").JEWELS
const RELEASE = {"bow":0.49,"longshot":0.54,"wildfire":0.44,
	"crossbow":0.28,"net":0.32,"fuse_bolt":0.36,
	"gun":0.28,"cannon":0.42,"blast":0.26,
	"cast":0.49,"cataclysm":0.55,"gravity":0.39}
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
var weapon_focus: Vector2
var _canvas: CanvasItem
var _at: Vector2
var _zoom: float
var _light: Color
var _cache := {}
var _base := {}
var _aura_texture: ImageTexture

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
	var drawn := part.begins_with("draw_")
	var visor := part.begins_with("face_")
	if drawn:
		var bow := part.trim_prefix("draw_")
		rows = GEAR[bow] if GEAR.has(bow) else FORGE[bow]
	elif visor:
		rows = GEAR[part.trim_prefix("face_")]
	elif GEAR.has(part):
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
	if (part in WEAPONS and part not in ["staff","blade"]) or part=="draw_bow":
		pal["e"] = tint
		pal["w"] = tint.lerp(Color("3f4b81"),0.47)
		pal["h"] = tint.lerp(Color("f69d4b"),0.30)
	elif FORGE.has(part) or part.begins_with("fine_"):
		# Inlaid metal stays cool even on a warm enchanted weapon.
		pal["e"] = FIXED.e.lerp(tint,0.33)
		pal["w"] = FIXED.w.lerp(tint,0.21)
	for y in rows.size():
		var row: String = rows[y]
		for x in row.length():
			# Replace only the resting bowstring. The moving string spans
			# both limb tips and the finger pulling the nock.
			if drawn and x<4 and row[x] in ["w","q"]: continue
			if visor and y>=(16 if part=="face_hat" else 9) and row[x] in ["u","v","x","y"]:
				pic.set_pixel(x,y,FIXED.k)
			elif row[x] != ".":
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
		if item.get("element","") in MAGIC:
			_aura(Vector2(3,-3),10,_weapon_tint(item),0.53)
		_stamp(sprite,Vector2.ZERO,_weapon_tint(item),false,angle)
		return
	match kind:
		"head":
			if style == 1:
				_stamp("plume",Vector2(-4,-7),col)
			_stamp(HEAD[style],Vector2(0,1 if style == 1 else 0),col)
		"chest":
			_stamp(ARMS[style],Vector2(-6,-3),col)
			_stamp(ARMS[style],Vector2(6,-3),col,true)
			_stamp(CHEST[style],Vector2(0,1),col)
		"legs":
			_stamp("trousers",Vector2.ZERO,col)
			if style>0:
				for side in [-1,1]: _stamp(LEGS[style],Vector2(side*4,2),col,side<0)
		"feet":
			_stamp("boots",Vector2.ZERO,col)
			if style>0:
				for side in [-1,1]: _stamp(FEET[style],Vector2(side*4,3),col)
		"hands":
			_stamp("gauntlets",Vector2.ZERO,col)
			if style>0:
				for side in [-1,1]: _stamp(FIST[style],Vector2(side*4,1),col,side>0)
		"cape": _stamp("mantle" if style==0 else CAPES[style],Vector2.ZERO,col)
		_: _stamp("ring",Vector2.ZERO,col)

# Native pixel coordinates keep these marks together in the field, large
# character portraits and the waking scene. No extra nodes or particle systems.
func _thread(a:Vector2,b:Vector2,col:Color,width:=1.0) -> void:
	_canvas.draw_line(_at+(a.round()+Vector2.ONE*0.5)*_zoom,_at+(b.round()+Vector2.ONE*0.5)*_zoom,col*_light,width*_zoom)

func _gleam(at:Vector2,r:int,col:Color) -> void:
	if r<=0:return
	_dot(at-Vector2(0,r),1,2*r+1,col)
	_dot(at-Vector2(r-1,0),2*r-1,1,col)
	_dot(at,1,1,Color("fffbd7"))

func _aura(at:Vector2,r:float,col:Color,strength:float) -> void:
	if not _aura_texture:
		var pic := Image.create_empty(21,21,false,Image.FORMAT_RGBA8)
		for y in 21:
			for x in 21:
				var d := 1.0-minf(1.0,Vector2(x-10,y-10).length()/10.5)
				pic.set_pixel(x,y,Color(1,1,1,roundf(16*d*d)/16.0))
		_aura_texture = ImageTexture.create_from_image(pic)
	var extent := Vector2.ONE*roundf(r)*_zoom
	_canvas.draw_texture_rect(_aura_texture,Rect2(_at+at.round()*_zoom-extent,extent*2),false,Color(col,strength))

func _arm(start:Vector2,hand:Vector2,col:Color,far:bool) -> void:
	var v := hand-start
	if v.length_squared()<25:return
	var elbow := start+v*0.5+Vector2(0,clampf(5-v.length()*0.2,0,3))
	var mid := col.lerp(LINE,0.44 if far else 0.26)
	_thread(start,elbow,LINE,5)
	_thread(elbow,hand,LINE,5)
	_thread(start,elbow,mid,3)
	_thread(elbow,hand,mid,3)
	_thread(elbow+Vector2.UP,hand.lerp(elbow,0.38)+Vector2.UP,col,1)

func _enchantment(p:Vector2,dir:Vector2,t:float,element:String,tint:Color,power:float) -> void:
	# Small bright cores and sparse accents keep the world visible behind
	# the traveler, even while casting with a fully upgraded weapon.
	var glow := tint.lightened(0.24)
	_aura(p,9+power*4,tint,0.28+0.09*sin(t*5)+power*0.23)
	match element:
		"fire":
			for i in 3:
				var age := fposmod(t*2.13+i*0.333,1)
				var spark := p+Vector2(sin(t*7+i*2.1)*2,-2-age*(5+power*4))
				_dot(spark,1,2 if age<0.55 else 1,Color(glow if i else IVORY,1-age*0.8))
		"frost":
			for d in [-1,1]:
				var a:float = t*2.8+d*PI*0.5
				var q := p+Vector2.from_angle(a)*Vector2(5,3)
				_gleam(q,2 if sin(a)>0.84 else 1,glow)
		"lightning":
			var pulse := floori(t*12)
			if pulse%5 in [2,3] or power>0.28:
				var side := 1 if pulse%2 else -1
				var v := dir.orthogonal()*side
				var elbow := p+v*4+dir*sin(pulse*2.2)*3
				_thread(p-dir*3,elbow,glow)
				_thread(elbow,elbow-dir*2,Color.WHITE)
				_thread(elbow-dir*2,p+v*6+dir*3,glow)
	_dot(p,1,1,Color("fff9d9"))

func _release_fx(p:Vector2,dir:Vector2,angle:float,kind:String,tint:Color,kick:float,heavy:bool) -> void:
	if kick<=0 or kick>=1:return
	var energy := 1.0-kick
	var span := 13.0 if heavy else 9.0
	if kind=="gun":
		var flash := maxf(0,1-kick*2.1)
		if flash>0:
			var hot := Color("ffd77d")
			_aura(p,12*flash,hot,0.85)
			_thread(p,p+dir*span*flash,Color("ff9238"),3)
			for d in [-1,1]:
				_thread(p,p+dir.rotated(d*0.63)*5*flash,hot)
			_thread(p-dir,p+dir*span*0.77*flash,Color("fffbe5"))
		# Ash curls clear of the barrel while the stock recoils.
		for i in 3:
			var q := p+dir*(3+3*i)+Vector2(sin(angle*3+i)*2,-kick*(6+i*3))
			_dot(q,2,2,Color("e7cfae",energy*0.66))
	else:
		for d in [-1,1]:
			var q:Vector2 = p+dir.orthogonal()*d*(2+5*kick)
			_thread(q,q-dir*(5*energy),Color(tint.lightened(0.55),energy))

func _held(item:Dictionary,kind:String,sprite:String,tint:Color,grip:Vector2,off:Vector2,angle:float,mirror:bool,
		action:String,t:float,u:float,glove:int,hands:Color,two_handed:bool) -> void:
	var flipped := Vector2(-1 if mirror else 1,1)
	var rot := snappedf(angle,TAU/48.0)
	var dir := Vector2.from_angle(rot)*flipped
	var line := clampi(item.get("style",0),0,3)
	var jewel:Vector2 = JEWELS[kind][line]
	var p := grip+jewel.rotated(rot)*flipped
	if kind=="gun" and line==0 and item.get("tier",0)<2: p+=dir*2
	weapon_focus = _at+p*_zoom
	var release:float = RELEASE.get(action,0.0)
	var fire := release>0 and u>=release
	var draw_bow := kind=="bow" and release>0
	if draw_bow:
		# The string releases before the drawing arm starts to relax.
		var rest := grip-dir*5.0
		var nock := off.lerp(rest,smoothstep(release,release+0.055,u))
		var inner := -2.0 if line==1 else -4.0
		for d in [-1,1]:
			var last := grip+Vector2(inner,d*10).rotated(rot)*flipped
			_thread(last,nock,Color("dedcc9"))
		if not fire:
			_stamp("needle",nock,tint,mirror,rot,Vector2(0,1),Vector2(1.48,1))
			if action=="wildfire":
				for d in [-1,1]: _stamp("needle",nock,MAGIC.fire,mirror,rot+0.24*d,Vector2(0,1))
	_stamp("draw_"+sprite if draw_bow else sprite,grip,tint,mirror,rot,GRIP[kind])
	var element:String = item.get("element","")
	var tier:int = item.get("tier",0)
	var charge := sin(u*PI) if action!="" else 0.0
	if element in MAGIC:
		_enchantment(p,dir,t,element,tint,charge)
	elif tier>=2:
		var r := sin(t*4.5)*0.5+0.5
		_aura(p,6+3*r,tint,0.27+charge*0.3)
		if r>0.72: _gleam(p,roundi(r*3-0.55),tint.lightened(0.56))
	if fire and kind in ["bow","crossbow","gun"]:
		_release_fx(p,dir,angle,kind,tint,(u-release)/0.37,action!=kind)
	elif kind=="staff" and release>0:
		var energy := smoothstep(0,release,u)*(1-smoothstep(release,release+0.26,u))
		for j in 3:
			var q := p+Vector2.from_angle(t*9+j*TAU/3)*(9-6*energy)
			_dot(q,1,1,Color(tint.lightened(0.6),energy))
		_gleam(p,roundi(4*energy),tint.lightened(0.5))
	elif kind in ["sword","blade","axe","hammer","spear"] and action not in ["","dash","fall","blink","nova"]:
		var glint := sin(PI*clampf((u-0.08)/0.39,0,1))
		if glint>0.06:
			var edge := p-dir*(5-12*u)
			if kind in ["axe","hammer"]: edge += dir.orthogonal()*(5*flipped.x)
			_gleam(edge,roundi(glint*(3 if action in ["quake","slam","cleave"] else 2)),tint.lightened(0.69))
	if two_handed or draw_bow:
		_stamp(FIST[glove],off,hands,mirror)
	_stamp(FIST[glove],grip,hands,mirror)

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
	var trouser := _style(gear,"legs")
	var shoe := _style(gear,"feet")
	var cloak := _style(gear,"cape")
	var cloth := _gear(gear,"chest",EMERALD)
	var hat := _gear(gear,"head",cloth)
	var cape := _gear(gear,"cape",ROSE)
	var boots := _gear(gear,"feet",LEATHER)
	var hands := _gear(gear,"hands",LEATHER)
	var legs := _gear(gear,"legs",SLATE)

	# Shared skeleton. Each action has anticipation, contact and recovery.
	var phase := t * 17.0
	var move_axis := Vector2(side,0)
	if moving and "motion" in c and c.motion!=Vector2.ZERO:
		move_axis = c.motion
	var stride := sin(phase) if moving else 0.0
	var breath := sin(t*3.5)
	var lift := 1.1-cos(phase*2-0.65)*1.4 if moving else 0.0
	var lean := move_axis.x*side*2.3+stride*0.48 if moving else 0.0
	var tilt := 0.12*move_axis.x*side+0.06*sin(phase*2) if moving else 0.0
	var elevation := 0.0
	var facing_away := aim.y < -0.68
	var target := atan2(aim.y,absf(aim.x))
	var angle := -0.68 + target*0.24
	var grip := Vector2(9.5-stride*1.7,-9.0-absf(stride))
	var offhand := Vector2(-6+stride*3.0,-9.0-absf(stride)*1.7)
	var two_handed := false
	var back_weapon := false
	match kind:
		"bow","gun","crossbow":
			angle = target*0.69-0.12+0.11*stride
			grip = Vector2(10.5-stride,-11-absf(stride))
			if kind!="bow": offhand = grip+Vector2.from_angle(angle)*5
		"spear","staff":
			angle = -1.02 + target*0.14+0.15*stride
			grip = Vector2(11-stride*1.4,-9-absf(stride))
		"hammer","axe":
			angle = -0.82+stride*0.13
			grip = Vector2(11-stride*1.4,-8-absf(stride))
		_:
			angle -= stride*0.29

	var ready_off := offhand
	angle += 0.045*sin(t*3.5-0.5)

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
			var cut := smoothstep(0.18,0.56,u)
			lean += hit*3.7-1.5*wind
			tilt = hit*0.27-wind*0.13
			angle = target - 1.42 + 2.84*cut-0.2*wind
			grip = Vector2(3,-11) + Vector2.from_angle(angle)*(6+2*hit)
			offhand = Vector2(-5-4*hit,-10-3*wind)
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
			grip = Vector2(1,-11) + Vector2.from_angle(angle)*(7+3*pulse)
			var release := smoothstep(0.49,0.62,u)
			offhand = Vector2(1,-11) - Vector2.from_angle(angle)*(5*pulse-5*release)
			tilt = -wind*0.12
			lean -= 1.8*hit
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
			offhand = Vector2(-6-4*pulse,-9-5*hit)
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
		var anticipation := smoothstep(0.0,0.14,u)
		angle = lerp_angle(ready_angle,angle,anticipation)
		grip = ready_grip.lerp(grip,anticipation)
		offhand = ready_off.lerp(offhand,anticipation).lerp(ready_off,relax)
		angle = lerp_angle(angle,ready_angle,relax)
		grip = grip.lerp(ready_grip,relax)
		two_handed = two_handed and relax < 0.75
	var heavy := action in ["slam","cleave","quake","skewer","blast","longshot","cataclysm"]
	var action_pose := 0.0 if action in ["","fall"] else pulse
	var root := Vector2(lean*side,-lift-elevation)
	var bob := Vector2(0,breath*0.68 if not moving else 0.0)
	var chest := root + Vector2(0,-10.5) + bob
	var head := root + Vector2((tilt*6+stride*0.6)*side,-22.0+lift*0.18) + bob
	var grip_pos := root + grip*Vector2(side,1) + bob
	if two_handed:
		offhand = grip - Vector2.from_angle(angle)*4.0
	var off_pos := root + offhand*Vector2(side,1) + bob
	var winder := sin(t*5.4+0.1)*0.16
	var sweep := (0.64 if moving else 0.13)+winder+0.31*action_pose
	var cloth_side := side
	if moving and absf(move_axis.x)>0.56: cloth_side = 1 if move_axis.x>=0 else -1
	if action in ["dash","blink"]:
		sweep = 0.97+0.43*pulse
	# The scarf pivots at the collar. Its tip lags behind the cloth and
	# folds back on itself in a long stride. The cape follows a lower arc.
	var knotted := chest+Vector2(-5*cloth_side,-4)
	var sash_color := cape if gear.has("cape") else cloth.lightened(0.17)
	var ripple := sin(t*8.7-0.64)*0.16+stride*0.18
	if gear.has("cape") and not facing_away:
		_stamp(CAPES[cloak],knotted+Vector2(2*cloth_side,1),cape,cloth_side<0,sweep,Vector2(8,1))
	if hood==0 or gear.has("cape"):
		var trailing := -0.37+0.94*sweep+ripple
		_stamp("sash",knotted,sash_color,cloth_side<0,trailing,Vector2(9,1))
		if moving or action_pose>0.1 or gear.has("cape"):
			var tail := knotted+Vector2(-7,1).rotated(trailing)*Vector2(cloth_side,1)
			_stamp("sash",tail,sash_color,cloth_side<0,-0.22+ripple*1.7,Vector2(9,1),Vector2(0.8,0.72))
	if kind in ["bow","crossbow"]:
		_stamp("quiver",chest+Vector2(-7*side,-4),LEATHER,mirror,-0.37-0.12*stride)
	if facing_away and sin(angle)<-0.5 and grip.y < -11: back_weapon = true
	var leading := chest+Vector2(4*side,-1)
	var rear := chest+Vector2(-4*side,-1)
	_arm(rear,off_pos,cloth,true)
	_arm(leading,grip_pos,cloth,false)
	if back_weapon:
		_held(weapon,kind,sprite,tint,grip_pos,off_pos,angle,mirror,action,t,u,glove,hands,two_handed)
	_stamp(ARMS[coat],leading,cloth,mirror,tilt*0.6)
	if not two_handed and kind not in ["bow","gun","crossbow"]:
		_stamp(FIST[glove],off_pos,hands,mirror)
	# On the ground the feet travel opposite to movement. Only the returning
	# foot rises, and the knee leads the boot through its passing pose.
	var planted := action in ["dash","fall"]
	for d in [1,-1]:
		var pass_leg:float = d*cos(phase)
		var travel:float = d*stride
		var toe := maxf(0,pass_leg) if moving and not planted else 0.0
		var separation := (1.3 if moving else 2.9)+(2.6 if heavy else 1.5)*action_pose
		var plant := Vector2(d*separation*side,-3-elevation)
		var ankle := -toe*0.72+travel*0.18
		if moving and not planted:
			plant += move_axis*travel*5.45
			plant.y -= 4.1*toe
			plant.y = minf(-2-elevation,plant.y)
			ankle *= side*move_axis.x
		elif not planted:
			plant.x += travel*3.4*side
		if elevation>3:
			plant += Vector2(-side*(d+1)*0.15*elevation,-0.15*elevation)
			ankle += 0.38*d
		if action=="dash":
			plant.x -= (3+5*pulse-travel*4)*side
			plant.y -= 1.5*travel+1.5
			ankle = 0.38+0.18*travel
		if action=="fall":
			plant.x -= 5*side*smoothstep(0.17,0.76,u)
			plant.y -= 2*pulse
			ankle = 0.72*u
		var knee := plant.lerp(root+Vector2(d*side*1.8,-9),0.53)
		knee.x += (toe*1.8+action_pose)*side
		_stamp(LEGS[trouser],knee,legs.darkened(0.22) if d==1 else legs,mirror,travel*0.24)
		_stamp(FEET[shoe],plant,boots.darkened(0.17) if d==1 else boots,mirror,ankle)
	_stamp(CHEST[coat],chest,cloth,mirror,tilt*0.65)
	if (coat==0 or kind=="gun") and not facing_away:
		_stamp("satchel",chest+Vector2(-4*side,3+0.73*stride),LEATHER,mirror,0.17*stride,AUTO,Vector2(0.72,0.72))
	_stamp(ARMS[coat],rear,cloth,mirror,tilt)
	if gear.has("cape") and facing_away:
		_stamp("mantle" if cloak==0 else CAPES[cloak],chest+Vector2(0,-4),cape,mirror,winder+0.2*stride,Vector2(8,1),Vector2(0.88,0.83))
	var head_turn := tilt*0.78+target*0.045
	if hood == 1:
		_stamp("plume",head+Vector2(-side,-7),hat,mirror,-0.12-winder-ripple*0.63,Vector2(12,5))
	elif hood == 0:
		_stamp("hood_fold",head+Vector2(-6*side,-2),hat,mirror,tilt-0.14*stride)
	else:
		_stamp("tippet",head+Vector2(-9*side,1),hat,mirror,-winder-0.33*stride)
	_stamp(BACK[hood] if facing_away else "face_"+HEAD[hood],head+Vector2(0,-3 if hood == 2 else 0),hat,mirror,head_turn)
	if hood==1:
		_stamp("winglet",head+Vector2(-5*side,-1),hat,mirror,head_turn,Vector2(6,5),Vector2(0.8,0.8))
	elif hood==2:
		var star := head+Vector2(-9*side,2)
		_gleam(star,2 if cos(t*5)>0.64 else 1,Color("a5f8ff"))
	if not facing_away:
		# Unrotated two-pixel eyes stay readable even at maximum lean.
		var closed := (action=="" and fposmod(t,3.82)>3.71) or (action=="fall" and u>0.32)
		var turn := snappedf(head_turn,TAU/48.0)
		for eye in 2:
			var x := (-2 if hood==2 else -1)+eye*5
			var y := 3 if hood==2 else 2
			var at := head+Vector2(x,y).rotated(turn)*Vector2(side,1)
			if mirror: at.x -= 1
			if closed:
				_dot(at+Vector2.DOWN,2,1,FIXED.u)
			else:
				_dot(at,2,1,FIXED.u)
				_dot(at+Vector2.DOWN,2,1,FIXED.y)
				if hood!=1: _dot(at+Vector2.DOWN*2,2,1,FIXED.v)
	_stamp("cowl_back" if facing_away else "cowl",chest+Vector2(0,-4),cape if gear.has("cape") else cloth,mirror,tilt*0.45)
	if not back_weapon:
		if grip_pos.distance_squared_to(chest)>100:
			_stamp(ARMS[coat],leading.lerp(grip_pos,0.45),cloth,mirror,angle-1.57, AUTO,Vector2(0.78,0.78))
		_held(weapon,kind,sprite,tint,grip_pos,off_pos,angle,mirror,action,t,u,glove,hands,two_handed)
	if kind in ["gun","crossbow"] and not two_handed and not back_weapon:
		_stamp(FIST[glove],off_pos+Vector2.DOWN*2,hands,mirror,angle,AUTO,Vector2(0.81,0.81))

const PELTS = {
	"briar stag":Color("369e74"),"thorn widow":Color("b94084"),
	"gilt knight":Color("97384b"),"bell warden":Color("6878ce"),
	"moss queen":Color("8fce58"),"lantern eel":Color("449ca6"),
	"cinder ram":Color("dc4b30"),"forge heart":Color("fa8e2a"),
	"prism owl":Color("65a8ee"),"glass serpent":Color("b280ff"),
	"hare":Color("e6bc92"), "mite":Color("ea3269"), "bat":Color("8961cb"),
	"slime":Color("64db8c"), "wolf":Color("6579a8"), "wisp":Color("209ec1"),
	"beetle":Color("f4aa34"), "shade":Color("7860bd"), "imp":Color("e8553b"),
	"isolation":Color("4d99bd"), "failure":Color("c48343"), "loss":Color("3ac4b7"),
	"judgment":Color("db4933"), "unknown":Color("a35bd7"), "fear":Color("be2855"),
}

func _glow(offset: Vector2, color: Color, size: float, intensity: float) -> void:
	_aura(offset,0.5*size,color,intensity)

# A single angular step for small joints. Large body parts retain the
# finer baked angles. Changing the scale never creates a new texture.
func _joint(radians: float) -> float:
	return snappedf(radians,PI/12)

func _glint(p: Vector2,col: Color) -> void:
	_dot(p-Vector2(2,0),5,1,col)
	_dot(p-Vector2(0,2),1,5,col)
	_dot(p,1,1,Color.WHITE)

func _motes(root: Vector2,t: float,col: Color,r: float,h: float,count: int) -> void:
	for i in count:
		var f := fposmod(t*0.78+i*0.618,1)
		var drift := sin(t*2+i*2.4+f*1.5)
		var offset := Vector2(r*(0.79*drift+0.21*cos(t*5+i)),h*(0.23-f))
		_dot(root+offset,1,2 if i%2 else 1,Color(col,sin(PI*f)))

func monster(c: CanvasItem,p: Vector2,kind: String,aim: Vector2,t: float,moving: bool,action: String,progress: float,flash: float) -> void:
	var mirror := aim.x < 0.0
	var side := -1 if mirror else 1
	var coat: Color = PELTS.get(kind,ROSE)
	var step := t*16 if moving else t*3
	var bob := sin(step)
	var run := bob if moving else 0.0
	# Hold the windup silhouette until the strike lands. Recover slowly
	# after a short, sharp extension along the committed attack direction.
	var tell := clampf(progress,0.0,1.0) if action=="tell" else 0.0
	var hit := sin(sqrt(clampf(progress,0,1))*PI) if action=="hit" else 0.0
	_setup(c,p+aim*(3*hit-1.5*tell))
	var jump := Vector2((2*hit-tell)*side,2*tell-3*hit)
	var crouch := Vector2(1+0.26*tell-0.1*hit,1-0.18*tell+0.14*hit)
	var twitch := sin(35*t)*tell
	var glare := 1+clampf(flash,0,1)*8
	_light = Color(glare+tell*1.2,glare+tell*0.35,glare)
	if Regional.COATS.has(kind):
		Regional.draw(self,kind,mirror,t,run,tell,hit)
		return
	if SPIRITS.has(kind):
		_spirit(kind,coat,mirror,t,run,tell,hit)
		return
	match kind:
		"hare":
			_shadow(7,2)
			var hop := maxf(0.0,sin(step-0.3))*7 if moving else 0.0
			jump.y -= hop
			for d in [-1,1]:
				_stamp("bunny_foot",jump+Vector2(d*(3+run*2)*side,-1),coat,mirror,_joint(run*d*0.45))
				var ear: float = -0.5+0.29*d+run*0.28+sin(t*7+d)*0.16-hop*0.096
				_stamp("ear",jump+Vector2((3+d*2)*side,-10+bob),coat,mirror,ear,Vector2(2,6))
			_stamp("drop",jump+Vector2(-7*side,-6+bob*1.3),Color("faebdf"),mirror)
			_stamp("hare",jump+Vector2(0,-6+bob),coat,mirror,run*0.16)
		"mite","beetle":
			var shell := kind == "beetle"
			var width := 8 if shell else 6
			_shadow(width+2,3)
			var body := jump+Vector2(twitch,-width-1+absf(run)*1.4)
			for d in [-1,1]:
				for row in 2:
					var bend := sin(step+row*2.8+d*1.6)
					var pt := Vector2(d*(width+1+row*2),-3-row*3+absf(bend)*1.4)
					_stamp("claw",jump+pt,coat,d==1,_joint((bend*0.42+0.55*row)-0.3+hit*0.51))
				if not shell:
					_stamp("feelers",body+Vector2(d*3,-2),coat,d<0,_joint(bob*0.17+0.26*tell-hit*0.45),Vector2(0,6))
			if shell:
				_stamp("horn",body+Vector2(8*side,1),SLATE,mirror,_joint(-0.28+tell*0.74-hit*0.59),Vector2(1,8))
				_stamp("husk",body+Vector2(-4*side,-4-3*tell),coat,not mirror,_joint(-0.65*tell+0.18*run))
			_stamp(kind,body,coat,mirror,run*0.09,AUTO,crouch)
		"bat":
			_shadow(6,2)
			jump.y -= 15+sin(t*7)*2.2+4*tell-5*hit
			var wing := sin(t*17)
			for d in [-1,1]:
				_stamp("wing",jump+Vector2(d*4,0),coat,d<0,_joint(wing*0.72+0.24-tell*0.85+hit*0.61),Vector2(0,9),Vector2(1.0-0.15*absf(wing),1))
			_stamp("bat",jump,coat,mirror,run*0.16,AUTO,crouch)
		"slime":
			_shadow(8,3)
			var squash := (0.15 if moving else 0.08)*bob
			jump.y -= maxf(0.0,-run)*6
			_stamp("slime",jump+Vector2(twitch,-1),coat,mirror,0.08*run,Vector2(7,14),crouch*Vector2(1+squash,1-squash))
			if moving or tell or hit:
				_stamp("drop",jump+Vector2(-7*side,-12+run*4-tell*5),coat,mirror)
				_dot(jump+Vector2(-8*side,-8+run*4-tell*3),2,2,Color("94ffc7"))
		"wolf":
			_shadow(12,3)
			jump.y -= absf(run)*2
			_stamp("tail",jump+Vector2(-10*side,-10+sin(t*6)*1.5),coat,mirror,_joint(run*0.45+0.38*tell),Vector2(11,7))
			for d in [-1,1]:
				for stride in [-1,1]:
					var leg := Vector2((d*5+stride*(1.2+d*run*3.0)+d*hit*3)*side,-2-absf(run+stride*d)*1.5)
					_stamp("paw",jump+leg,coat.darkened(0.25) if stride < 0 else coat,mirror,_joint(stride*d*run*0.6),AUTO,Vector2(1,1.5))
			_stamp("wolf",jump+Vector2(-side,-9),coat,mirror,run*0.14)
			_stamp("ruff",jump+Vector2(3*side,-13+run*2),Color("7984b5"),mirror,_joint(0.2*run-0.34*tell))
			_stamp("snarl",jump+Vector2(side*(7+hit*4),-11+bob*1.5-tell*2),coat,mirror,run*0.14-tell*0.53+hit*0.24)
		"wisp":
			_shadow(5,2)
			jump.y -= 13+sin(t*4.0)*3.0+tell*4
			_glow(jump,Color("33ebe0"),31+12*tell,0.53)
			for d in [-1,1]:
				_stamp("flame",jump+Vector2((d*3-sin(t*5)*2)*side,-6+3*sin(t*9+d)),coat,mirror,_joint(-0.15+sin(t*9)*0.43))
			_stamp("wisp",jump,coat,mirror,0.16*run)
			_motes(jump,t,Color("8deffe"),10,15,4)
		"shade":
			_shadow(8,2)
			jump.y -= 13+sin(t*5)*2.4+tell*4
			for d in [-1,1]:
				_stamp("gilt_streamer",jump+Vector2(-side*5,d*3+4),coat,mirror,_joint(-0.37+0.3*sin(t*5+d)),Vector2(13,2))
			_stamp("shade",jump,coat,mirror,0.13*run)
			for d in [-1,1]:
				var reach := Vector2((d*8+hit*9)*side,4+sin(step+d)*2-tell*7)
				_stamp("shade_hand",jump+reach,coat,mirror,_joint(-hit*1.2))
		"imp":
			_shadow(7,2)
			jump.y -= absf(run)*2
			_stamp("imp_tail",jump+Vector2(-6*side,-6+bob),coat,mirror,_joint(run*0.4))
			for d in [-1,1]:
				_stamp("foot",jump+Vector2(d*(3+run*2)*side,-2),coat,mirror,_joint(run*d*0.34))
			_stamp("ember_ear",jump+Vector2(-side,-20+sin(t*10)*1.5),coat,mirror)
			_stamp("imp",jump+Vector2(twitch,-11+0.6*bob),coat,mirror,0.12*bob)
			for d in [-1,1]:
				var wrist := jump+Vector2((d*6-run*d+hit*4)*side,-7-tell*6+run*d*2)
				if d==1: _stamp("scythe",wrist,coat,mirror,_joint(0.45-tell*1.05+hit*1.22),Vector2(2,8))
				_stamp("imp_arm",wrist,coat,d*side<0,_joint(hit*0.35-tell*0.9))
		_:
			_aspect(kind,coat,mirror,t,run,tell,hit)

func _spirit(kind: String,coat: Color,mirror: bool,t: float,run: float,tell: float,hit: float) -> void:
	_shadow(12,4)
	var side := -1 if mirror else 1
	var sway := sin(t*3.8)
	var root := Vector2((hit*3-tell*2)*side,-13+2*tell-3*hit-absf(run)*2)
	var tilt := 0.0
	var pulse := sin(t*5.3)*0.13
	var flare := 0.51+pulse+tell*0.22
	_glow(root-Vector2(0,6),coat,48+9*tell,flare)
	match kind:
		"briar stag","cinder ram":
			var stag := kind=="briar stag"
			root.y -= (5 if stag else 3)+absf(run)*1.8
			tilt = sway*0.07+run*0.1+0.24*tell-0.15*hit
			for d in [-1,1]:
				var stride:float = d*run
				var hoof := Vector2(d*(5+hit*3)+stride*2+side*hit*3,-4-maxf(0.0,stride)*4.5)
				_stamp("briar_hoof",hoof,coat,d<0,_joint(stride*0.41-hit*0.3),AUTO,Vector2(1,1.32))
				if stag:
					var base := root+Vector2(d*5,-4+stride*1.5)
					_stamp("antler",base,coat,d<0,0.04+tell*0.34-hit*0.24,Vector2(4,16))
					_stamp("briar_frond",base+Vector2(d*6,-6),Color("89c540"),d<0,_joint(0.18*sway+0.55*tell))
					_stamp("briar_frond",root+Vector2(d*8,6),coat,d<0,_joint(0.45+run*0.28))
				else:
					_stamp("ram_horn",root+Vector2(d*10,-5+stride),coat,d<0,_joint(tilt))
					_stamp("cinder",root+Vector2(d*8,-11+sway*2-tell*4),coat,d<0,_joint(d*sway*0.35),AUTO,Vector2(1.45,1.65+0.46*sin(t*11+d)))
			_motes(root,t,Color("d8ffa3" if stag else "ffab3e"),18,30,6)
		"thorn widow":
			root.y += 1+sway+2*tell
			_stamp("widow_crown",root+Vector2(0,-11+sway*1.5),coat)
			for d in [-1,1]:
				_stamp("widow_fang",root+Vector2(d*5,8),coat,d<0,_joint(-0.23-tell*0.45+hit*0.83),Vector2(6,1))

			for d in [-1,1]:
				for j in 4:
					var beat := sin(t*9+j*2.7+d)
					var pt := root+Vector2(d*(6+j),j*3-4)
					_stamp("spindle",pt,coat,d<0,_joint(-0.71+0.42*j+beat*0.27-tell*0.56+hit*0.38),Vector2(0,4),Vector2(1.21,1.34))
		"gilt knight":
			root.y -= 3
			_stamp("gilt_streamer",root+Vector2(0,-10),coat,mirror,_joint(0.19*sway+0.25*run),Vector2(13,3),Vector2(1.35,1))
			for d in [-1,1]:
				_stamp("foot",Vector2(d*4,-3-absf(run+d)*2),SLATE,d<0,run*d*0.25,AUTO,Vector2(1.3,1.4))
				var wrist := root+Vector2(d*(11+hit*6),3+d*run*3+hit*2-tell*4)
				if d==side:
					_stamp("spear",wrist,BRASS,mirror,-1.23-tell*0.44+hit*1.43,Vector2(8,4))
				else:
					_stamp("knight_shield",wrist,coat,d<0,_joint(-0.28*tell+hit*0.4),AUTO,Vector2(1.1,1.2))
					continue
				_stamp("mitt",wrist,BRASS,d<0)
		"bell warden":
			root.y -= 6+sway*2+tell*4
			tilt = sway*0.24+tell*sin(t*21)*0.25-0.34*hit
			for d in [-1,1]:
				var chain := root+Vector2(d*7,-2)
				var swing := 0.32+0.28*sin(t*4.7+d)+tell*0.88-0.38*hit
				for j in 3:
					chain += Vector2(d*sin(swing),cos(swing))*4
					_stamp("link",chain,coat,d<0,j*0.64)
				_stamp("bell_chime",chain+Vector2(d*2,4),coat,d<0,_joint(-swing*0.47))
		"moss queen":
			root.y += sway-2
			for d in [-1,1]:
				_stamp("moss_fan",root+Vector2(d*5,-2),Color("2d9968"),d<0,_joint(0.13*sway+0.31-tell*0.56+hit*0.54),Vector2(0,10),Vector2(1.19,1.42))
				_stamp("moss_bloom",root+Vector2(d*11,-7+sway*d-tell*4),Color("ff7c85"),d<0)
				_stamp("shade_hand",root+Vector2(d*(11+3*hit),sway*d*2-9*tell+6),coat,d<0,0.42*tell,AUTO,Vector2(1.3,1.3))
				for j in 3:
					var f := fposmod(0.81*t+j*0.33+d*0.17,1)
					_dot(root+Vector2(d*(9+sin(f*6)*5),6-f*24),2,2,Color("d8fa85",1-f))
		"lantern eel","glass serpent":
			var eel := kind=="lantern eel"
			root.y -= (7 if eel else 3)+sway*3+tell*4
			tilt = run*0.16+sway*0.09
			for d in [-1,1]:
				_stamp("eel_fin" if eel else "serpent_hood",root+Vector2(d*6,-1),coat,d<0,_joint(0.43+sway*0.2-tell*0.53+hit*0.41),Vector2(1,10))
			for j in range(9,0,-1):
				var f := j/9.0
				var pt := root+Vector2((-25*f+sin(t*6+f*6)*5)*side,4+sin(f*3.0)*10+sin(t*5+f*5)*4-sway*2)
				var size := (1.36-0.85*f) if eel else (1.5-0.91*f)
				_stamp("eel_tail" if eel else "scale",pt,coat,mirror,_joint(0.39*cos(t*6+f*4)),AUTO,Vector2.ONE*size)
			if eel:
				_glow(root+Vector2(0,-8),Color("41ffed"),31+7*tell,0.72)
			else:
				_motes(root,t,Color("ecceff"),21,19,5)
		"forge heart":
			root.y -= 4+sway*2+tell*2
			for j in 6:
				var a := t*1.2+TAU*j/6+tell*0.54-hit*0.22
				var wrist := root+Vector2.from_angle(a)*(16+4*tell-5*hit+sin(t*4+j)*1.3)
				_stamp("kiln_plate",wrist,coat,false,_joint(a+PI/2))
			_motes(root,t*1.25,Color("ffdc58"),17,29,7)
		"prism owl":
			root.y -= 6+sin(t*7)*2.0+4*tell
			tilt = 0.12*sway
			for d in [-1,1]:
				var flap := sin(t*7)*0.58-tell*0.57+hit*0.73
				_stamp("owl_covert",root+Vector2(d*9,3),coat,d<0,_joint(flap*0.76+0.63),Vector2(1,9))
				_stamp("pinion",root+Vector2(d*6,-1),coat,d<0,flap,Vector2(0,8))
				_stamp("claw",root+Vector2(d*4,10),BRASS,d>0,-0.2-run*0.2)
	_stamp(kind,root,coat,mirror,tilt,AUTO,Vector2(1+0.11*tell,1-0.11*tell))
	match kind:
		"forge heart":
			_glow(root,Color("ffc736"),23+sin(t*6)*5+tell*8,0.79)
		"gilt knight":
			if sway>0.7: _glint(root+Vector2(5,-9),IVORY)
		"thorn widow":
			_glow(root+Vector2(0,-3),Color("ff4a5c"),13+tell*8,0.62+pulse)
		"prism owl":
			_stamp("clasp",root+Vector2(0,7),coat)
			if pulse>0.118:
				for d in [-1,1]: _glint(root+Vector2(d*14,-4),Color("9ef2ff"))
		"moss queen":
			_stamp("moss_bloom",root+Vector2(0,6),Color("fe9a6a"))
		"lantern eel":
			_motes(root-Vector2(0,6),t,Color("a9fff8"),8,19,4)
		"glass serpent":
			if tell>0.35 or sin(6*t)>0.72:
				var end := root+Vector2(side*sin(t*17)*2,10)
				_dot(end,1,4,Color("ff6084"))
				for d in [-1,1]: _dot(end+Vector2(d,4),1,2,Color("ff7a91"))

func _aspect(kind: String,coat: Color,mirror: bool,t: float,run: float,tell: float,hit: float) -> void:
	_shadow(21 if kind=="fear" else 17,5)
	var side := -1 if mirror else 1
	var breath := sin(t*3.1)
	var root := Vector2(side*(hit*3-tell*2),-2*absf(run)+hit*2)
	var drift := Vector2(0,-3+breath*2.5-tell*4)
	var chest := root-Vector2(0,24)
	_glow(chest,coat,86+breath*6+tell*14,0.47+0.19*tell)
	match kind:
		"isolation":
			root += drift
			for d in [-1,1]:
				# A crown built from the same ironwork as the cage.
				for j in 2:
					var spike := root+Vector2(d*(8+6*j),-37+5*j+breath*2-6*tell)
					_stamp("jailer_spire",spike,coat,d<0,_joint(0.17+0.15*j-0.3*hit),AUTO,Vector2(0.84,1.48))
				_stamp("mantle",root+Vector2(d*8,-15),coat,d<0,0.13+run*0.16,AUTO,Vector2(0.85,1.44))
			_stamp("bars",root+Vector2(0,-14),coat,mirror,run*0.09)
			for d in [-1,1]:
				var start := root+Vector2(d*11,-22)
				var wrist := root+Vector2(d*(23+tell*6-hit*9),-20+sin(4.0*t+d)*4-tell*12+hit*7)
				for i in 4:
					var f := i/4.0
					var link := start.lerp(wrist,f)+Vector2(0,(5-4*tell)*sin(PI*f))
					_stamp("link",link,coat,false,(f-0.5)*1.2)
				if d==-side:
					_stamp("padlock",wrist+Vector2(-side*3,9),coat,mirror,_joint(0.34*sin(t*4)+hit*0.55),Vector2(4,1))
				_stamp("shackle",wrist+Vector2(0,5),coat,d<0,-0.10+hit*0.72)
			_stamp("jailer",root+Vector2(side,-34+breath),coat,mirror,run*0.08)
			_glow(root-Vector2(0,16),Color("4efbff"),21+breath*6,0.77)
			_motes(root-Vector2(0,10),t,Color("91ffd9"),17,30,6)
		"failure":
			root.y += tell*4-hit*4
			_stamp("failure_crest",root+Vector2(-side*7,-46+breath),Color("bf273f"),mirror,run*0.12+0.2*tell,Vector2(13,3),Vector2(1.38,1.14))
			for d in [-1,1]:
				_stamp("mantle",root+Vector2(d*11,-15),Color("842639"),d<0,_joint(0.16*run+0.2*tell),AUTO,Vector2(1.25,1.46))
				var foot := Vector2(d*(8+2*run),-5-maxf(0.0,d*run)*4)
				_stamp("greave",foot,coat,d==1,run*d*0.2)
			_stamp("breast",root+Vector2(0,-16),coat,mirror)
			for d in [-1,1]:
				var shoulder := root+Vector2(d*15,-25+breath-tell*5)
				_stamp("shoulder_guard",shoulder,coat,d<0,-tell*0.4)
				var reach := root+Vector2(d*(17+6*tell-6*hit),-14+run*d*4-tell*21+hit*6)
				_stamp("knuckle",reach+Vector2(d*4,-2),coat,d<0,_joint(-0.18-tell*1.3+hit),Vector2(1,8))
				_stamp("gauntlet",reach,coat,d<0,_joint(run*0.31-tell*2.3+hit*0.3),AUTO,Vector2(1.15,1.14))
			_stamp("broken",root+Vector2(side*2,-32+breath),coat,mirror,-0.08*tell+hit*0.25)
			_glow(root-Vector2(0,16),Color("ff5531"),16+tell*10,0.67)
			_motes(root-Vector2(0,14),t,Color("ffa340"),12,21,6)
		"loss":
			root += drift
			for d in [-1,1]:
				var flap := sin(t*7+0.25*d)
				var shoulder := root+Vector2(d*4,-25)
				_stamp("loss_feather",shoulder+Vector2(d*14,4),coat,d<0,-0.13+flap*0.24-tell*0.31,Vector2(3,2))
				_stamp("loss_feather",shoulder+Vector2(d*9,-2),coat,d<0,-0.56+flap*0.32-tell*0.15,Vector2(3,2))
				_stamp("moth_lace",shoulder,coat,d<0,flap*0.25-tell*0.7,Vector2(1,0))
				_stamp("moth_wing",shoulder,coat,d<0,flap*0.42-tell*0.37+hit*0.64,Vector2(1,16),Vector2(1+0.25*flap,1))
			_stamp("gown",root+Vector2(0,-14),coat,mirror,sin(t*2.1)*0.09)
			_stamp("clasp",root+Vector2(0,-14),coat)
			_motes(root-Vector2(0,11),t,Color("86ffe2"),28,40,9)
			_stamp("weep",root+Vector2(side,-34),coat,mirror,sin(t*2.4)*0.15+hit*0.3)
			for d in [-1,1]:
				var u := fposmod(1.2*t+d*0.25,1.0)
				_dot(root+Vector2(d*5,-25+u*18),1,3,Color("91fff3"))
		"judgment":
			var head := root+Vector2(0,-34+breath)
			_glow(head,Color("ffae3e"),56+tell*10,0.58)
			for n in 12:
				var a := n*TAU/12.0+t*0.37
				var ray := Vector2.from_angle(a)
				var pt := head+ray*(16+tell*4)
				if n%2==0:
					_stamp("sun_needle",pt,BRASS,false,_joint(a+PI/2))
				else:
					_glint(pt,BRASS)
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
			var wrist := root+Vector2(-18*side,-15-run*3-7*tell)
			_stamp("scale_pan",wrist,coat,not mirror,_joint(0.3*sin(t*5)+hit*0.47),Vector2(6,0))
			_stamp("gauntlet",wrist,coat,not mirror,-0.3,AUTO,Vector2(0.7,0.7))
			_motes(grip-Vector2(0,8),t,Color("ffbd46"),8,26,5)
		"unknown":
			root += drift
			for d in [-1,1]:
				for n in 2:
					_stamp("seer_ray",root+Vector2(d*(8+n*6),-40+4*n+breath),coat,d<0,_joint(0.32+0.41*n+breath*0.17+tell*0.72),Vector2(3,10),Vector2(1,1.21))
					var feeler := root+Vector2(d*(7-n*5),-22)
					var theta := sin(t*3.7+n*2.2+d)*0.4
					_stamp("tentacle",feeler,coat.darkened(n*0.23),d>0,theta+0.44-0.62*n+tell*0.94-hit*0.54,Vector2(10,3))
			_stamp("veil",root+Vector2(0,-30+breath),coat,mirror,sin(t*2.6)*0.09)
			var gaze := root+Vector2(side,-28+breath)
			_glow(gaze,Color("49edff"),25+tell*6,0.61)
			_stamp("iris",gaze,coat,mirror,0,AUTO,Vector2(1,1.0+tell*0.26))
			_stamp("seer_sigil",root+Vector2(0,-15+breath),coat)
			for n in 4:
				var ray := Vector2.from_angle(t*1.35+TAU*n/4)
				var orb := root+Vector2(0,-29)+ray*Vector2(22,18)*(1+tell*0.4-hit*0.21)
				_stamp("watcher",orb,coat,mirror,sin(t*4+n)*0.23,AUTO,Vector2(1,0.48 if sin(t*3+n*2)>0.96 else 1))
		"fear":
			root.y += breath*2-tell*6
			for d in [-1,1]:
				# Long finger bones open first. The torn membrane and its
				# free feathers follow with a delay on the downstroke.
				var flick := sin(t*4.5+d*0.6)
				var shoulder := root+Vector2(d*9,-26)
				for j in 3:
					var beat := 0.22*sin(t*4.5+d*0.6-j*0.31)-0.57*tell+hit*0.42
					var pin := shoulder+Vector2(d*(9+4*j),2+j*2)
					_stamp("night_quill",pin,coat,d<0,_joint(0.28+beat+j*0.44),Vector2(1,13),Vector2(1.12,1.34))
				_stamp("night_spur",shoulder,coat,d<0,_joint(-0.09+flick*0.24-tell*0.52+hit*0.51),Vector2(2,16),Vector2(1.77,1.65))
				_stamp("mantle",root+Vector2(d*6,-14),coat.darkened(0.21),d<0,_joint(0.18+flick*0.17),AUTO,Vector2(1.19,1.42))
				_stamp("tatters",root+Vector2(d*10,-30),coat.darkened(0.32),d<0,flick*0.17+0.21-tell*0.5,Vector2(1,15))
				_stamp("tatters",root+Vector2(d*8,-27),coat.darkened(0.5),d<0,flick*0.2+1.26-tell*0.3,Vector2(1,15))
			_stamp("ribs",root+Vector2(0,-21),coat,mirror,run*0.07)
			var head := root+Vector2(side,-40+breath)
			for d in [-1,1]:
				var raise := sin(t*3+d)
				_stamp("antler",head+Vector2(d*12,-8),coat,d>0,-0.27+raise*0.08-tell*0.23,Vector2(8,18),Vector2(1.24,1.16))
				var reach := root+Vector2(d*(23+6*tell-10*hit),-21+raise*3-21*tell+6*hit)
				_stamp("talon",reach,coat,d<0,_joint(-0.3+raise*0.12-tell*0.92+hit*0.93))
				_stamp("fear_eye",reach+Vector2(0,-4),coat,d<0,0.0,AUTO,Vector2(0.72,0.72))
				_motes(reach,t+d*0.3,Color("ff6269"),9,24,5)
			_stamp("jaw",head+Vector2(0,13+3*tell+hit*5+breath),coat,mirror)
			_stamp("nightmare",head,coat,mirror,-0.1*tell+hit*0.23)
			_stamp("fear_eye",head+Vector2(0,-6),coat,mirror,0,AUTO,Vector2(1,0.65+0.35*tell))
			_glow(root+Vector2(0,-20),Color("ff294a"),26+sin(t*7)*6+14*tell,0.83)
			_glow(head+Vector2(0,3),Color("ff5740"),22+8*tell,0.48)
