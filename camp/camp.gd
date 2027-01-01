extends RefCounted
## Run inventory. Input enforces camp-only actions even when the bag is open in the world.

const Catalog = preload("res://camp/catalog.gd")
const CampPanel = preload("res://camp/panel.gd")
const Supplies = preload("res://camp/supplies.gd")
const CAPACITY := 15
const BANDAGE_SECONDS := 3.0
const BANDAGE_CD := 6.0

var gear:Dictionary = {}
var bag:Array = []
var recent_weapons:Array = []
var xp:int = 0
var parts:int = 0
var ranks:Dictionary = {}
var dropped:Dictionary = {}
var at_camp := false
var skills := false
var crafting := false
var recipe := "bandage"
var materials := {}
var stock := {}
var buffs := {}
var camps:int
var bandages:int
var bandage_time := 0.0
var bandage_cd := 0.0
var selected_slot := "weapon"
var selected_index := -1
var ring_target := "ring1"
var skill := "dash"
var confirm := false
var _panel = CampPanel.new()


func _init() -> void:
	reset()


func reset() -> void:
	gear = {"weapon":Catalog.weapon("sword", 0)}
	for slot in Catalog.GARMENTS:
		gear[slot] = Catalog.garment(slot, 0, 0)
	bag = [Catalog.weapon("bow", 0), Catalog.weapon("staff", 0, "fire")]
	recent_weapons = ["sword","bow","staff"]
	xp = 0
	parts = 0
	ranks = {}
	dropped = {}
	skill = "dash"
	_unpack_supplies({})
	opened(false)


func pack() -> Dictionary:
	return {"gear":gear, "bag":bag, "xp":xp, "parts":parts, "ranks":ranks, "camps":camps,
		"bandages":bandages, "bandage_cd":bandage_cd, "materials":materials,
		"stock":stock, "buffs":buffs, "recent_weapons":recent_weapons}.duplicate(true)


func _unpack_supplies(data:Dictionary) -> void:
	materials = {"fiber":0,"timber":0,"stone":0,"ichor":0}
	stock = {"oil":0,"hide":0,"tea":0}
	buffs = {"oil":0.0,"hide":0.0,"tea":0.0}
	materials.merge(data.get("materials",{}),true)
	stock.merge(data.get("stock",{}),true)
	buffs.merge(data.get("buffs",{}),true)
	camps = data.get("camps",1)
	bandages = data.get("bandages",1)
	bandage_cd = data.get("bandage_cd",0.0)
	# An interrupted cast never spends a bandage, including when quitting.
	bandage_time = 0.0
	recipe = "bandage"


func unpack(data:Dictionary) -> void:
	gear = data.gear.duplicate(true)
	bag = data.bag.duplicate(true)
	for item in gear.values()+bag:
		Catalog.refresh_item(item)
	recent_weapons = data.get("recent_weapons",[]).duplicate()
	xp = data.xp
	parts = data.parts
	ranks = data.ranks.duplicate()
	_unpack_supplies(data)
	dropped = {}
	skill = "dash"
	opened(false)


func gather(g,kind:String,enemy:bool) -> void:
	if enemy and kind=="hare":
		return
	var drops = [["ichor",0.18,1]] if enemy else Supplies.FINDS.get(kind,[])
	for roll in drops:
		if g.rng.randf() >= roll[1]:
			continue
		var id:String = roll[0]
		materials[id] += roll[2]
		var material = Supplies.MATERIALS[id]
		g.fx.tag(g.pos, "+%d %s" % [roll[2],material[0]], material[1])


func count(id:String) -> int:
	if id=="camp": return camps
	if id=="bandage": return bandages
	return stock[id]


func can_make(id:String) -> bool:
	var cost = Supplies.RECIPES[id].requires
	for material in cost:
		if materials[material] < cost[material]:
			return false
	return true


func make(id:String) -> bool:
	if not can_make(id):
		return false
	var cost = Supplies.RECIPES[id].requires
	for material in cost:
		materials[material] -= cost[material]
	match id:
		"bandage": bandages += 1
		"camp": camps += 1
		_: stock[id] += 1
	return true


func use_bandage(g) -> bool:
	if bandage_time > 0.0 or g.hp <= 0.0:
		return false
	if bandages <= 0:
		g.say("Out of bandages. Craft one with 3 fiber.",g.GOLD)
	elif g.hp >= g.stats.hp:
		g.say("Already at full health.")
	elif bandage_cd > 0.0:
		g.say("Bandage ready in %d s" % ceili(bandage_cd),g.GOLD)
	else:
		bandage_time = BANDAGE_SECONDS
		g.sound.play("click")
		return true
	return false


func cancel_bandage(g) -> void:
	if bandage_time <= 0.0: return
	bandage_time = 0.0
	g.fx.tag(g.pos,"Interrupted",g.GOLD)


func _remaining(timer:float,dt:float) -> float:
	# Clear floating-point residue on the last tick of a timed effect.
	return 0.0 if timer-dt<0.000001 else timer-dt


func tick(g,dt:float) -> void:
	for id in buffs:
		if buffs[id] > 0.0:
			buffs[id] = _remaining(buffs[id],dt)
			if buffs[id] == 0.0:
				g.stats = stats()
	bandage_cd = _remaining(bandage_cd,dt)
	if bandage_time <= 0.0: return
	var before := bandage_time
	bandage_time = _remaining(bandage_time,dt)
	if ceili(before*5)>ceili(bandage_time*5):
		g.fx.burst(g.pos-Vector2(0,5),g.MINT,3,16)
	if bandage_time > 0.0: return
	var healed:float = minf(40.0,g.stats.hp-g.hp)
	if healed <= 0.0: return
	g.hp += healed
	bandages -= 1
	bandage_cd = BANDAGE_CD
	g.fx.tag(g.pos,"+%d HP" % roundi(healed),g.MINT)
	g.fx.burst(g.pos-Vector2(0,7),g.MINT,16,32)
	g.fx.ring(g.pos,19,g.MINT)
	g.sound.play("take")


func buff_label() -> String:
	var labels := PackedStringArray()
	for id in buffs:
		if buffs[id] > 0.0:
			labels.append("%s %ds" % [Supplies.RECIPES[id].tag,ceili(buffs[id])])
	return "  ·  ".join(labels)


func loot(rng:RandomNumberGenerator, level:int, rare:bool) -> Dictionary:
	var item = Catalog.loot(rng,level,rare,recent_weapons)
	if item.slot=="weapon":
		recent_weapons.append(item.kind)
		if recent_weapons.size()>3:
			recent_weapons.pop_front()
	return item


func perk_multiplier(g,e,_move:String,critical:bool,combo:String) -> float:
	return Catalog.Arsenal.multiplier(g,e,critical,combo)


func take(item:Dictionary) -> bool:
	if bag.size() >= CAPACITY or item.is_empty():
		return false
	bag.append(item)
	return true


func stats() -> Dictionary:
	var values = {"recharge":0.0,"hp":100.0 + ranks.get("vigor",0) * 12.0, "speed":1.0 + ranks.get("fleet",0) * 0.05,
		"power":1.0 + ranks.get("might",0) * 0.04, "armor":ranks.get("guard",0) * 0.04,
		"haste":1.0 + ranks.get("tempo",0) * 0.03, "dash":1.0 - ranks.get("dash",0) * 0.05, "crit":0.05,"light":0.0}
	if buffs.oil > 0.0:
		values.power += 0.2
		values.light += 40.0
	if buffs.hide > 0.0:
		values.armor += 0.15
	if buffs.tea > 0.0:
		values.speed += 0.18
		values.haste += 0.12
	for item in gear.values():
		var bonuses = Catalog.bonuses(item)
		for key in bonuses:
			values[key] += bonuses[key]
	values.hp = roundf(values.hp)
	values.armor = minf(0.65, values.armor)
	values.crit = minf(1.0, values.crit)
	values.light = minf(160.0, values.light)
	return values


func opened(is_camp:bool) -> void:
	at_camp = is_camp
	skills = false
	crafting = false
	_select_slot("weapon")
	if not is_camp and not bag.is_empty():
		_select_item(bag.size()-1)


func open_craft() -> void:
	opened(false)
	crafting = true


func _select_slot(slot:String) -> void:
	selected_index = -1
	selected_slot = slot
	confirm = false


func _select_item(index:int) -> void:
	selected_index = index
	selected_slot = ""
	ring_target = "ring2" if gear.has("ring1") and not gear.has("ring2") else "ring1"
	confirm = false


func selected() -> Dictionary:
	if selected_index >= 0 and selected_index < bag.size():
		return bag[selected_index]
	return gear.get(selected_slot, {})


func target_slot() -> String:
	if selected_index < 0:
		return selected_slot
	var slot:String = selected().get("slot", "")
	return ring_target if slot == "ring" else slot


func skill_cost() -> int:
	var entry = Catalog.SKILLS[skill]
	var rank = ranks.get(skill, 0)
	if rank >= entry[1].size():
		return 0
	return entry[1][rank]


func locked(id:String) -> bool:
	var req = Catalog.SKILLS[id][2]
	return req != "" and ranks.get(req, 0) == 0


func _train() -> String:
	var price := skill_cost()
	if price <= 0 or price > xp or locked(skill):
		return ""
	xp -= price
	ranks[skill] = ranks.get(skill, 0) + 1
	return "buy"


func _equip() -> String:
	var slot := target_slot()
	if selected_index < 0:
		if slot == "weapon" or not take(selected()):
			return ""
		gear.erase(slot)
		_select_item(bag.size()-1)
	else:
		var previous:Dictionary = gear.get(slot, {})
		gear[slot] = bag[selected_index]
		if previous.is_empty():
			bag.remove_at(selected_index)
		else:
			bag[selected_index] = previous
		_select_slot(slot)
	return "click"


func _after_removal() -> void:
	if bag.is_empty():
		_select_slot("weapon")
	else:
		_select_item(mini(selected_index, bag.size()-1))


func _act(action:String) -> String:
	var item = selected()
	if action != "salvage":
		confirm = false
	match action:
		"close":
			return "close"
		"skills","items","craft":
			skills = action == "skills"
			crafting = action == "craft"
			return "click"
		"make":
			return "buy" if crafting and make(recipe) else ""
		"use":
			if not crafting or count(recipe)==0 or recipe=="camp":
				return ""
			if recipe=="bandage":
				return "bandage" if bandage_cd<=0 and bandage_time<=0 else ""
			if buffs[recipe] > 0.0:
				return ""
			stock[recipe] -= 1
			buffs[recipe] = 60.0
			return "buy"
		"drop":
			if not skills and selected_index >= 0:
				dropped = bag.pop_at(selected_index)
				_after_removal()
				return "drop"
		"ring1","ring2":
			ring_target = action
			return "click"
	if not at_camp:
		return ""
	if action == "train" and skills:
		return _train()
	if item.is_empty() or skills:
		return ""
	match action:
		"equip":
			return _equip()
		"salvage":
			if selected_index < 0:
				return ""
			if (item.tier >= 2 or item.level > 0) and not confirm:
				confirm = true
				return "click"
			parts += Catalog.salvage(item)
			bag.remove_at(selected_index)
			_after_removal()
			return "buy"
		"improve":
			var price = Catalog.cost(item)
			if item.level >= Catalog.MAX_LEVEL or parts < price:
				return ""
			parts -= price
			item.level += 1
			item.damage = Catalog.damage(item)
			return "buy"
	return ""


func handle(event:InputEvent, mouse:Vector2) -> String:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			return "close"
		if event.keycode == KEY_TAB:
			return _act("items" if crafting else ("craft" if skills else "skills"))
		if crafting:
			var ids := Supplies.RECIPES.keys()
			match event.keycode:
				KEY_LEFT,KEY_UP: recipe = ids[posmod(ids.find(recipe)-1,ids.size())]
				KEY_RIGHT,KEY_DOWN: recipe = ids[posmod(ids.find(recipe)+1,ids.size())]
				KEY_ENTER,KEY_KP_ENTER: return _act("make")
				KEY_SPACE: return _act("use")
				_: return ""
			return "click"
		if event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER:
			return _act("train" if skills else "equip")
		var directions := {KEY_LEFT:Vector2i.LEFT, KEY_RIGHT:Vector2i.RIGHT, KEY_UP:Vector2i.UP, KEY_DOWN:Vector2i.DOWN}
		if directions.has(event.keycode):
			var step:Vector2i = directions[event.keycode]
			if skills:
				for row in range(3):
					var col = Catalog.PATHS[row].find(skill)
					if col >= 0:
						# Each path stores its central skill first, then left and right branches.
						skill = Catalog.PATHS[posmod(row + step.y, 3)][posmod(col - step.x, 3)]
						break
			elif not bag.is_empty():
				if selected_index < 0:
					_select_item(bag.size()-1 if step.x+step.y<0 else 0)
				else:
					_select_item(posmod(selected_index + step.x + 5 * step.y, bag.size()))
			return "click"
	if not (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT):
		return ""
	if crafting:
		var ids := Supplies.RECIPES.keys()
		for i in ids.size():
			if CampPanel.recipe_rect(i).has_point(mouse):
				recipe = ids[i]
				return "click"
	elif skills:
		for row in range(3):
			for col in range(3):
				if CampPanel.skill_rect(row,col).has_point(mouse):
					skill = Catalog.PATHS[row][col]
					return "click"
	else:
		for i in range(Catalog.SLOTS.size()):
			if CampPanel.gear_rect(i).has_point(mouse):
				_select_slot(Catalog.SLOTS[i])
				return "click"
		for i in range(bag.size()):
			if CampPanel.bag_rect(i).has_point(mouse):
				_select_item(i)
				if event.double_click and at_camp:
					return _act("equip")
				return "click"
	var buttons = CampPanel.buttons(self)
	for action in buttons:
		if buttons[action].has_point(mouse):
			return _act(action)
	confirm = false
	return ""


func draw(c:CanvasItem, mouse:Vector2, art, t:float) -> void:
	_panel.draw(c, self, mouse, art, t)
