extends RefCounted
## 1280 x 720 camp overlay. The same layout functions drive drawing and hit testing.

const Catalog = preload("res://camp/catalog.gd")
const Glyphs = preload("res://camp/glyphs.gd")
const Vignette = preload("res://camp/vignette.gd")
const Frame = preload("res://src/frame.gd")
const Supplies = preload("res://camp/supplies.gd")
const Techniques = preload("res://src/techniques.gd")
const INK = Color("080f1e")
const BACK = Color("101928")
const WELL = Color("142134")
const EDGE = Color("38485c")
const GOLD = Color("f4c777")
const MINT = Color("67e2c4")
const IVORY = Color("fff3d6")
const SOFT = Color("b5c2d4")
const DIM = Color("8798af")
const RED = Color("ff9a8f")
const RARITY = [Color("c5d3e4"),Color("87dfac"),Color("9fb3ff"),Color("ffcc71")]
const BRANCH_TINT = [MINT,Color("8abfff"),Color("ffac77")]
const LEFT = HORIZONTAL_ALIGNMENT_LEFT
const RIGHT = HORIZONTAL_ALIGNMENT_RIGHT
const CENTER = HORIZONTAL_ALIGNMENT_CENTER

var _font:Font
var _title_font:Font
var _portrait:Texture2D
var _mouse:Vector2
var _hover_text:String
var _hover_color:Color


static func gear_rect(index:int) -> Rect2:
	if index == 8:
		return Rect2(203,486,68,68)
	return Rect2(80 if index < 4 else 326,192+(index%4)*98,68,68)


static func bag_rect(index:int) -> Rect2:
	@warning_ignore("integer_division")
	return Rect2(438+(index%5)*73,188+(index/5)*74,66,66)


static func skill_rect(row:int, col:int) -> Rect2:
	return Rect2([330,86,574][col],197 + row * 135,216,116)


static func recipe_rect(index:int) -> Rect2:
	return Rect2(82,190 + index*82,288,74)


static func buttons(kit) -> Dictionary:
	var rects = {"items":Rect2(302,46,164,56), "skills":Rect2(475,46,117,56),
		"craft":Rect2(601,46,139,56), "close":Rect2(1116,50,92,46)}
	if kit.crafting:
		rects.make = Rect2(420,535,194,54)
		if kit.recipe!="camp":
			rects.use = Rect2(630,535,194,54)
		else:
			rects.make.size.x = 404
		return rects
	if kit.skills:
		rects.train = Rect2(846,536,348,54)
		return rects
	var item:Dictionary = kit.selected()
	if item.is_empty():
		return rects
	if kit.at_camp:
		rects.equip = Rect2(846,412,348,50)
		rects.improve = Rect2(846,474,348,50)
		if kit.selected_index >= 0:
			rects.salvage = Rect2(846,536,220,54)
			rects.drop = Rect2(1078,536,116,54)
	elif kit.selected_index >= 0:
		rects.drop = Rect2(846,536,348,54)
	if item.slot == "ring" and kit.selected_index >= 0:
		rects.ring1 = Rect2(846,366,168,34)
		rects.ring2 = Rect2(1026,366,168,34)
	return rects


func _text(c:CanvasItem, rect:Rect2, label:String, tint:Color=IVORY, size:int=18, align:int=LEFT, title:bool=false) -> void:
	var f = _title_font if title else _font
	while size > 12 and f.get_string_size(label,LEFT,-1,size).x > rect.size.x:
		size -= 1
	var base := rect.position + Vector2(0,0.5 * (rect.size.y + f.get_ascent(size) - f.get_descent(size)))
	c.draw_string(f,base.round(),label,align,rect.size.x,size,tint)


func _wrap(c:CanvasItem, x:int, y:int, width:int, sentence:String, tint:Color, size:int) -> void:
	var line := ""
	for word in sentence.split(" "):
		var line2:String = word if line.is_empty() else line + " " + word
		if _font.get_string_size(line2,LEFT,-1,size).x <= width:
			line = line2
		else:
			_text(c,Rect2(x,y,width,size+6),line,tint,size)
			y += size+6
			line = word
	_text(c,Rect2(x,y,width,size+6),line,tint,size)


func _gem(c:CanvasItem, center:Vector2, tint:Color, radius:int=5) -> void:
	for i in range(-radius + 1,radius):
		var half := radius-absi(i)
		c.draw_rect(Rect2(center.x-half,center.y+i,half*2,1),tint if i>=0 else tint.lightened(0.16))


func _frame(c:CanvasItem, rect:Rect2, fill:Color, rim:Color, ornate:bool=false) -> void:
	Frame.box(c,rect,fill,rim,ornate)


func _button(c:CanvasItem, rect:Rect2, label:String, tint:Color, enabled:bool=true, primary:bool=false, size:int=18) -> void:
	var hover = enabled and rect.has_point(_mouse)
	var fill := tint.lightened(0.2) if hover else tint
	var outline := tint if hover else tint.darkened(0.3)
	var ink := INK
	if not primary:
		fill = WELL.lerp(tint,0.21 if hover else 0.04)
		ink = IVORY if hover else tint
		outline = tint if hover else tint.darkened(0.54)
	if not enabled:
		fill = Color("172336")
		outline = Color("314359")
		ink = DIM
	_frame(c,rect,fill,outline)
	_text(c,rect.grow(-6),label,ink,size,CENTER)


func _header(c:CanvasItem, kit, rects:Dictionary, t:float) -> void:
	c.draw_rect(Rect2(0,0,1280,720),Color(0.012,0.02,0.06,0.72))
	var board = Rect2(40,24,1200,672)
	_frame(c,board,BACK,Color("9c8059"),true)
	c.draw_rect(Rect2(68,115,1144,2),EDGE)
	c.draw_rect(Rect2(68,629,1144,2),EDGE)
	var icon := "flame" if kit.at_camp else "bag"
	if kit.at_camp:
		for i in range(4):
			var progress = fmod(t*0.84 + i*0.25,1.0)
			c.draw_rect(Rect2(roundf(90+sin(i*2+t)*11),roundf(63-progress*21),3,3),Color(GOLD,1.0-progress))
	Glyphs.draw(c,icon,Vector2(94,75),GOLD,4)
	_text(c,Rect2(126,42,164,65),"Campfire" if kit.at_camp else "Field bag",IVORY,32,LEFT,true)
	var tab = "craft" if kit.crafting else ("skills" if kit.skills else "items")
	var names = {"items":"Equipment","skills":"Skills","craft":"Crafting"}
	for id in names:
		var active:bool = id==tab
		var r:Rect2 = rects[id]
		if active or r.has_point(_mouse):
			_frame(c,r,Color("1e3045") if active else WELL,GOLD if active else EDGE)
		_text(c,r,names[id],GOLD if active else SOFT,21,CENTER)
	Glyphs.draw(c,"xp",Vector2(786,73),MINT,2)
	_text(c,Rect2(808,47,100,50),"%s XP" % kit.xp,MINT,20)
	Glyphs.draw(c,"parts",Vector2(936,73),GOLD,2)
	_text(c,Rect2(958,47,142,50),"%s parts" % kit.parts,GOLD,20)
	_button(c,rects.close,"Esc   ×",SOFT)


func _footer(c:CanvasItem, kit) -> void:
	var hint = "Select an item to inspect it. Double-click a packed item to equip it."
	if kit.skills:
		hint = "Train a central skill once to unlock both neighboring paths."
	if not kit.at_camp:
		hint = "Make camp to equip gear and train. You can craft supplies anywhere."
	if kit.crafting:
		hint = Supplies.RECIPES[kit.recipe].tip
	_text(c,Rect2(78,634,790,46),_hover_text if _hover_text else hint,_hover_color if _hover_text else SOFT,18)
	_text(c,Rect2(878,634,325,46),"Tab   Switch     /     Esc   Return",GOLD,17,RIGHT)


func _slot(c:CanvasItem, art, rect:Rect2, item:Dictionary, chosen:bool, empty_kind:String="") -> void:
	var hover = rect.has_point(_mouse)
	var tone:Color = RARITY[item.tier] if not item.is_empty() else DIM
	var fill:Color = INK if item.is_empty() else INK.lerp(tone,0.13)
	var rim:Color = EDGE if item.is_empty() else tone.darkened(0.40)
	if chosen or hover:
		fill = fill.lerp(GOLD if chosen else IVORY,0.15)
		rim = GOLD if chosen else IVORY
	_frame(c,rect,fill,rim,chosen)
	if item.is_empty():
		if empty_kind:
			art.icon(c,rect.get_center(),{"kind":empty_kind,"empty":true},2.0)
		else:
			_gem(c,rect.get_center(),Color("1d2b3d"),3)
	else:
		art.icon(c,rect.get_center(),item,2.0)
		if item.tier > 0:
			c.draw_rect(Rect2(rect.position.x+4,rect.end.y-5,rect.size.x-8,2),tone)
		if item.slot=="weapon" and item.element in Catalog.ELEMENTS:
			var badge := rect.position+Vector2(13,rect.size.y-14)
			var mark:String = {"fire":"flame","frost":"nova","lightning":"blink"}[item.element]
			_gem(c,badge,INK,11)
			Glyphs.draw(c,mark,badge,Catalog.MAGIC_COLOR[item.element],1)
		if item.level:
			var label = Rect2(rect.end.x-30,rect.position.y+1,28,19)
			c.draw_rect(label,INK)
			_text(c,label,"+%s" % item.level,GOLD,15,CENTER)
		if hover:
			var info = "%s   /   %s %s" % [item.name,Catalog.TIERS[item.tier],_kind(item)]
			if item.slot == "weapon":
				info += "   /   %d %s" % [item.damage,item.element]
				if item.has("perk"):
					info += "   /   " + Catalog.Arsenal.describe(item)
			_hover_text = info
			_hover_color = tone


func _equipment(c:CanvasItem, kit, art, t:float) -> void:
	_frame(c,Rect2(66,132,342,480),WELL,EDGE)
	_text(c,Rect2(87,138,300,42),"Traveler",GOLD,23,CENTER,true)
	if not _portrait:
		_portrait = Vignette.render()
	c.draw_texture_rect(_portrait,Rect2(68,182,338,428),false)
	for i in range(18):
		var x = roundf(160 + fposmod(i * 17 + sin(i + t)*6,149))
		var v = fposmod(i*0.23+t*0.14,1.0)
		var y = roundf(482 - v*222)
		c.draw_rect(Rect2(x,y,3,3),Color(GOLD,0.95*sin(v*PI)))
	art.hero_preview(c,Vector2(233,416),Vector2(1,0.25).normalized(),t,false,"",0.0,kit.gear,4.0)
	for i in range(9):
		var slot:String = Catalog.SLOTS[i]
		var empty_kind = "ring" if slot.begins_with("ring") else slot
		var r := gear_rect(i)
		_slot(c,art,r,kit.gear.get(slot,{}),slot == kit.selected_slot,empty_kind)
		var label := Rect2(r.position.x-2,r.end.y,72,23)
		c.draw_rect(label,Color(INK,0.88))
		_text(c,label,Catalog.SLOT_NAMES[i],GOLD if slot==kit.selected_slot else IVORY,15,CENTER)
	_frame(c,Rect2(424,132,386,290),WELL,EDGE)
	_text(c,Rect2(441,138,160,42),"Pack",GOLD,23,LEFT,true)
	_text(c,Rect2(613,140,177,40),"%d / %d" % [kit.bag.size(),kit.CAPACITY],RED if kit.bag.size() == kit.CAPACITY else SOFT,18,RIGHT)
	for i in range(kit.CAPACITY):
		_slot(c,art,bag_rect(i),kit.bag[i] if i<kit.bag.size() else {},i == kit.selected_index)
	_frame(c,Rect2(424,436,386,176),WELL,EDGE)
	var stats = kit.stats()
	_text(c,Rect2(441,443,175,39),"Attributes",GOLD,21,LEFT,true)
	_text(c,Rect2(624,443,164,39),"Light   +%d px" % stats.light,MINT,16,RIGHT)
	var current = [int(stats.hp),_pct(stats.armor),_pct(stats.speed),roundi(kit.gear.weapon.damage*stats.power),_pct(stats.crit),_pct(stats.haste)]
	var titles = ["Health","Armor","Run speed","Damage","Critical","Attack speed"]
	for i in range(6):
		var x = 441 if i<3 else 624
		var y = 487 + (i%3)*36
		_text(c,Rect2(x,y,104,32),titles[i],SOFT,16)
		_text(c,Rect2(x+104,y,62,32),str(current[i]),IVORY,18,RIGHT)


func _kind(item:Dictionary) -> String:
	if item.slot == "weapon":
		return Catalog.BASE[item.kind][2]
	if item.slot == "ring":
		return "Ring"
	return ["Scout","Plate","Mystic"][item.style] + "  /  " + item.slot.capitalize()


func _pct(value:float) -> String:
	var tenths := roundi(1000*value)
	if tenths%10 == 0:
		return "%d%%" % roundi(value * 100)
	return "%.1f%%" % (100*value)


func _stat_string(stat:String, value:float) -> String:
	if stat in ["damage","hp"]:
		return "%d" % int(value)
	if stat=="light":
		return "%d px" % int(value)
	return _pct(value)


func _values(item:Dictionary, extra:int=0) -> Dictionary:
	if item.is_empty():
		return {}
	var values = {}
	if item.slot == "weapon":
		values.damage = Catalog.damage(item,extra)
	values.merge(Catalog.bonuses(item,extra))
	return values


func _properties(c:CanvasItem, item:Dictionary, worn:Dictionary, preview:bool) -> void:
	var before = _values(item if preview else worn)
	var values = _values(item,1 if preview else 0)
	var keys = values.keys()
	for stat in before:
		if not values.has(stat):
			keys.append(stat)
	var comparison:bool = not before.is_empty()
	var step := mini(30,floori(94.0/keys.size()))
	for i in range(keys.size()):
		var stat = keys[i]
		var name:String = item.element.capitalize()+" damage" if stat == "damage" else Catalog.LABELS[stat]
		var value:float = values.get(stat,0.0)
		var row = 236+i*step
		var size = mini(18,step-2)
		_text(c,Rect2(846,row,157,step),name,SOFT,size)
		_text(c,Rect2(1010,row,85,step),_stat_string(stat,value),RED if value<0 else IVORY,size,RIGHT)
		if comparison:
			var diff:float = value-before.get(stat,0.0)
			if absf(diff) > 0.0001:
				var prefix = "+" if diff > 0 else "−"
				_text(c,Rect2(1100,row,94,step),prefix + _stat_string(stat,absf(diff)),MINT if diff>0 else RED,size,RIGHT)
			else:
				_text(c,Rect2(1100,row,94,step),"—",DIM,size,RIGHT)


func _weapon_comparison(c:CanvasItem,item:Dictionary,worn:Dictionary,comparison:String,preview:bool) -> void:
	var note:String = Catalog.TIPS[item.element if item.element in Catalog.ELEMENTS else item.kind]
	if item.has("perk"):
		note = Catalog.Arsenal.describe(item)
	var tone:Color = Catalog.MAGIC_COLOR.get(item.element,item.color)
	_gem(c,Vector2(853,345),tone,5)
	_text(c,Rect2(867,333,327,24),note,MINT if item.has("perk") else IVORY,17)
	if not worn.is_empty() and not preview:
		comparison += "   ·   " + worn.element.capitalize()
	_text(c,Rect2(846,356,348,24),comparison,GOLD if preview else SOFT,16)
	if not preview and worn.has("perk") and item.get("perk","")!=worn.perk:
		_text(c,Rect2(846,379,348,24),"Lose   "+Catalog.Arsenal.describe(worn),RED,15)
	else:
		_text(c,Rect2(846,379,212,24),"Improvement",DIM,15)
		for i in 3:
			var filled = item.level > i or (preview and item.level==i)
			_gem(c,Vector2(1110+i*36,391),GOLD if filled else EDGE,6)


func _item_detail(c:CanvasItem, kit, art, rects:Dictionary) -> void:
	_frame(c,Rect2(826,132,388,480),WELL,EDGE)
	var item:Dictionary = kit.selected()
	if item.is_empty():
		art.icon(c,Vector2(1020,275),{"kind":"ring" if kit.selected_slot.begins_with("ring") else kit.selected_slot,"empty":true},4.0)
		_text(c,Rect2(846,329,348,42),"Empty slot",GOLD,23,CENTER,true)
		_text(c,Rect2(846,385,348,26),"Select an item in your pack.",SOFT,17,CENTER)
		return
	var tone:Color = RARITY[item.tier]
	var worn:Dictionary = kit.gear.get(kit.target_slot(),{}) if kit.selected_index >= 0 else {}
	var preview:bool = rects.has("improve") and rects.improve.has_point(_mouse) and item.level < Catalog.MAX_LEVEL
	_frame(c,Rect2(846,151,76,76),INK.lerp(tone,0.1),tone.darkened(0.33))
	art.icon(c,Vector2(884,189),item,3.0)
	var title:String = item.name
	if item.level:
		title += "  +%s" % item.level
	_text(c,Rect2(936,148,258,42),title,tone,23,LEFT,true)
	var kind_label:String = Catalog.TIERS[item.tier] + "  /  " + _kind(item)
	if item.slot=="weapon":
		var pair = Techniques.PAIRS[item.kind]
		_text(c,Rect2(936,182,258,21),kind_label,SOFT,16)
		var reduction = Catalog.bonuses(item,1 if preview else 0).get("recharge",0.0)
		var times = "%s %.1fs   /   %s %.1fs" % [pair[1].capitalize(),Techniques.cooldown(pair[1],reduction),pair[0].capitalize(),Techniques.cooldown(pair[0],reduction)]
		_text(c,Rect2(936,204,258,21),times,MINT,15)
	else:
		_text(c,Rect2(936,189,258,29),kind_label,SOFT,17)
	c.draw_rect(Rect2(846,232,348,1),EDGE)
	_properties(c,item,worn,preview)
	c.draw_rect(Rect2(846,331,348,1),EDGE)
	var comparison := "Equipped"
	if preview:
		comparison = "After improvement to +%s" % (item.level+1)
	elif kit.selected_index >= 0:
		comparison = "Empty slot" if worn.is_empty() else "Compared with " + worn.name
		if worn.get("level",0):
			comparison += " +%d" % worn.level
	if item.slot=="weapon":
		_weapon_comparison(c,item,worn,comparison,preview)
	else:
		_text(c,Rect2(846,336,348,26),comparison,GOLD if preview else SOFT,16)
	if rects.has("ring1"):
		for id in ["ring1","ring2"]:
			_button(c,rects[id],"Ring I" if id=="ring1" else "Ring II",MINT,true,kit.ring_target==id,16)
	elif item.slot!="weapon":
		var line := "Improvement"
		_text(c,Rect2(846,366,212,30),line,DIM,16)
		for i in range(3):
			var filled = item.level > i or (preview and item.level==i)
			_gem(c,Vector2(1110+i*36,381),GOLD if filled else EDGE,8)
	if not kit.at_camp:
		_wrap(c,846,429,346,"Set up camp in a safe area to change gear, salvage parts or improve this item.",SOFT,18)
		if rects.has("drop"):
			_button(c,rects.drop,"Leave on the ground",RED)
		return
	var equip_text := "Equip"
	var can_equip := true
	if kit.selected_index < 0:
		# The weapon slot must always hold a usable basic attack.
		can_equip = item.slot != "weapon" and kit.bag.size()<kit.CAPACITY
		equip_text = "Stow in pack" if can_equip else "Pack full"
		if item.slot == "weapon":
			equip_text = "Equipped weapon"
	elif item.slot == "ring":
		equip_text = "Equip in ring I" if kit.ring_target == "ring1" else "Equip in ring II"
	_button(c,rects.equip,equip_text,MINT,can_equip,true,19)
	var price = Catalog.cost(item)
	var maxed:bool = item.level >= Catalog.MAX_LEVEL
	var improve_text = "Fully improved" if maxed else "Improve to +%d    /    %d parts" % [item.level + 1,price]
	_button(c,rects.improve,improve_text,GOLD,not maxed and kit.parts >= price,not can_equip)
	if preview:
		_hover_text = "Improve gear with parts from salvaged items. Each item can be improved three times."
		_hover_color = SOFT
	if rects.has("salvage"):
		var salvage_text = "Confirm salvage" if kit.confirm else "Salvage   +%d parts" % Catalog.salvage(item)
		_button(c,rects.salvage,salvage_text,RED if kit.confirm else GOLD,true,kit.confirm)
		_button(c,rects.drop,"Drop",RED)
		if rects.salvage.has_point(_mouse):
			_hover_text = "Salvaging destroys this item and grants %d parts." % Catalog.salvage(item)
			_hover_color = RED
	else:
		var tip := "Stow this item before salvaging it."
		if item.slot == "weapon":
			tip = "Equip another weapon to stow this one."
		_text(c,Rect2(846,536,348,54),tip,SOFT,16,CENTER)


func _tree(c:CanvasItem, kit) -> void:
	_frame(c,Rect2(66,132,744,480),WELL,EDGE)
	var titles = ["Training","Techniques","Passives"]
	for col in range(3):
		var x := skill_rect(0,col).position.x
		_text(c,Rect2(x,140,216,45),titles[col],GOLD,21,CENTER,true)
	for row in range(3):
		var branch:Color = BRANCH_TINT[row]
		var learned:bool = kit.ranks.get(Catalog.PATHS[row][0],0)>0
		var link := branch if learned else EDGE
		for col in [1,2]:
			var side := 1 if col == 2 else -1
			var mid := skill_rect(row,0).get_center() + Vector2(side*122,0)
			c.draw_rect(Rect2(mid.x-14,mid.y-1,28,2),link)
			_gem(c,mid,link,5)
		for col in range(3):
			var rect := skill_rect(row,col)
			var id:String = Catalog.PATHS[row][col]
			var rank:int = kit.ranks.get(id,0)
			var chosen:bool = id == kit.skill
			var locked:bool = kit.locked(id)
			var hover := rect.has_point(_mouse)
			var spec = Catalog.SKILLS[id]
			var cap:int = spec[1].size()
			var tone:Color = DIM if locked else branch
			var fill := INK.lerp(tone,0.14 if chosen or hover else 0.04)
			var rim := tone.darkened(0.42) if not locked else EDGE
			if chosen or hover:
				rim = GOLD if chosen else IVORY
			_frame(c,rect,fill,rim,chosen)
			var pos := rect.position
			Glyphs.draw(c,id,pos+Vector2(35,35),tone,3)
			_text(c,Rect2(pos.x+65,pos.y+14,140,40),spec[0],IVORY if not locked else SOFT,21)
			if locked:
				Glyphs.draw(c,"lock",pos+Vector2(25,82),DIM,1)
				_text(c,Rect2(pos.x+44,pos.y+66,161,34),"Requires " + Catalog.SKILLS[spec[2]][0],DIM,16)
			else:
				var w := floorf(88.0/cap) - 4
				for i in range(cap):
					c.draw_rect(Rect2(pos.x+18+i*(w+4),pos.y+79,w,7),tone if i<rank else EDGE)
				var label := "Learned" if cap == 1 else "Max"
				if rank<cap:
					label = "%s XP" % spec[1][rank]
				_text(c,Rect2(pos.x+107,pos.y+66,94,34),label,tone if rank==cap or kit.xp>=spec[1][rank] else SOFT,16,RIGHT)
			if hover:
				_hover_text = spec[3]
				_hover_color = tone


func _skill_detail(c:CanvasItem, kit, rects:Dictionary) -> void:
	_frame(c,Rect2(826,132,388,480),WELL,EDGE)
	var id:String = kit.skill
	var spec = Catalog.SKILLS[id]
	var tint:Color = GOLD
	for row in range(3):
		if id in Catalog.PATHS[row]:
			tint = BRANCH_TINT[row]
	var rank:int = kit.ranks.get(id,0)
	var cap:int = spec[1].size()
	var price:int = kit.skill_cost()
	_frame(c,Rect2(846,151,76,76),INK.lerp(tint,0.1),tint.darkened(0.38))
	Glyphs.draw(c,id,Vector2(884,189),tint,4)
	_text(c,Rect2(936,148,258,42),spec[0],tint,26,LEFT,true)
	var type_info:String = "Passive" if spec[5].is_empty() else "Key " + spec[5]
	_text(c,Rect2(936,189,258,29),type_info + "   /   Rank %d of %d" % [rank,cap],SOFT,17)
	c.draw_rect(Rect2(846,241,348,1),EDGE)
	_wrap(c,846,256,348,spec[3],IVORY,20)
	_text(c,Rect2(846,354,348,27),"Tactics",GOLD,18,LEFT,true)
	_wrap(c,846,388,344,spec[4],SOFT,18)
	var train_label = "Train   /   %s XP" % price
	var hint := "Ready to train"
	var enabled:bool = kit.at_camp and rank < cap and kit.xp >= price and not kit.locked(id)
	if kit.locked(id):
		hint = "Requires " + Catalog.SKILLS[spec[2]][0] + " rank 1"
	elif rank >= cap:
		hint = "All ranks learned"
		train_label = "Mastered"
	elif not kit.at_camp:
		hint = "Return to camp to train"
	elif price > kit.xp:
		hint = "%s more XP needed" % (price-kit.xp)
	_text(c,Rect2(846,482,348,34),hint,MINT if enabled else SOFT,17,CENTER)
	_button(c,rects.train,train_label,MINT,enabled,true,20)


func _recipes(c:CanvasItem,kit) -> void:
	_frame(c,Rect2(66,132,320,480),WELL,EDGE)
	_text(c,Rect2(80,137,290,46),"Recipes",GOLD,22,CENTER,true)
	var index := 0
	for id in Supplies.RECIPES:
		var spec = Supplies.RECIPES[id]
		var tint:Color = spec.color
		var r := recipe_rect(index)
		var p := r.position
		var chosen:bool = id==kit.recipe
		var hover:bool = r.has_point(_mouse)
		var active:bool = kit.buffs.get(id,0.0)>0
		_frame(c,r,INK.lerp(tint,0.16 if chosen or hover else 0.04),GOLD if chosen else (tint if hover else EDGE),chosen)
		Supplies.icon(c,id,p+Vector2(36,36),3)
		_text(c,Rect2(p+Vector2(69,8),Vector2(164,31)),spec.name,tint,20)
		var line:String = "Ready to craft" if kit.can_make(id) else "Need materials"
		if active: line = "Active for %d s" % ceili(kit.buffs[id])
		_text(c,Rect2(p+Vector2(69,37),Vector2(164,28)),line,MINT if active or kit.can_make(id) else DIM,16)
		_text(c,Rect2(p+Vector2(213,10),Vector2(56,53)),"×%d"%kit.count(id),IVORY,18,RIGHT)
		index += 1


func _craft_detail(c:CanvasItem,kit,rects:Dictionary,t:float) -> void:
	var id:String = kit.recipe
	var spec = Supplies.RECIPES[id]
	var tint:Color = spec.color
	_frame(c,Rect2(400,132,444,480),WELL.lerp(tint,0.035),tint.darkened(0.48))
	# A shallow alchemy seal behind the selected supply.
	var center := Vector2(622,228)
	for radius in [69,61,56,45]:
		c.draw_circle(center,radius,Color(tint,0.048))
	for i in 32:
		var dir = Vector2.from_angle(i*TAU/32 + t*0.08)
		var n = 5 if i%8==0 else (3 if i%4==0 else 2)
		_gem(c,(center+dir*69).round(),tint.darkened(0.17 if n>2 else 0.55),n)
	for side in [-1,1]:
		c.draw_line(center+Vector2(side*76,0),center+Vector2(side*160,0),tint.darkened(0.54),2)
		for i in 3:
			_gem(c,center+Vector2(side*(160+11*i),0),tint.darkened(0.14*i),5-i)
	Supplies.icon(c,id,center+Vector2(0,roundf(sin(t*2)*3)),7)
	_text(c,Rect2(429,306,386,40),spec.name,tint,27,CENTER,true)
	_wrap(c,427,351,392,spec.effect,IVORY,18)
	var req:Dictionary = spec.requires
	var index := 0
	for material in req:
		var w := 398.0/req.size()
		var x := 622.0 - (req.size()-1)*w*0.5 + index*w
		var tone:Color = MINT if kit.materials[material]>=req[material] else RED
		Supplies.icon(c,material,Vector2(x,451),3)
		_text(c,Rect2(x-w/2,471,w,32),"%s  %d/%d" % [Supplies.MATERIALS[material][0],kit.materials[material],req[material]],tone,17,CENTER)
		if Rect2(x-w/2,425,w,86).has_point(_mouse):
			_hover_text = Supplies.MATERIALS[material][2]
			_hover_color = tone
		index += 1
	_button(c,rects.make,"Craft    ·    Enter",MINT,kit.can_make(id),true,18)
	if rects.has("use"):
		var delay:float = kit.bandage_cd if id=="bandage" else kit.buffs[id]
		var interrupted:bool = id=="bandage" and kit.bandage_time>0
		var line := "Use    ·    Space"
		if delay>0: line = ("Wait %d s" if id=="bandage" else "Active   %d s") % ceili(delay)
		if interrupted: line = "Bandaging…"
		_button(c,rects.use,line,GOLD,delay<=0 and kit.count(id)>0 and not interrupted)


func _materials(c:CanvasItem,kit) -> void:
	_frame(c,Rect2(858,132,356,480),WELL,EDGE)
	_text(c,Rect2(874,137,324,46),"Materials",GOLD,22,CENTER,true)
	var row := 0
	for id in Supplies.MATERIALS:
		var mat = Supplies.MATERIALS[id]
		var y := 187 + row*102
		_frame(c,Rect2(879,y+3,62,64),INK.lerp(mat[1],0.08),mat[1].darkened(0.43))
		Supplies.icon(c,id,Vector2(910,y+35),3)
		_text(c,Rect2(956,y,156,28),mat[0],mat[1],20)
		_text(c,Rect2(1115,y,76,28),"×%d"%kit.materials[id],IVORY,19,RIGHT)
		_wrap(c,956,y+31,235,mat[2],SOFT,16)
		if row<3: c.draw_rect(Rect2(880,y+91,312,1),EDGE)
		row += 1


func draw(c:CanvasItem, kit, mouse:Vector2, art, t:float) -> void:
	_font = c.get("ui_font")
	_title_font = c.get("title_font")
	_mouse = mouse
	_hover_text = ""
	var rects = buttons(kit)
	_header(c,kit,rects,t)
	if kit.crafting:
		_recipes(c,kit)
		_craft_detail(c,kit,rects,t)
		_materials(c,kit)
	elif kit.skills:
		_tree(c,kit)
		_skill_detail(c,kit,rects)
	else:
		_equipment(c,kit,art,t)
		_item_detail(c,kit,art,rects)
	_footer(c,kit)
