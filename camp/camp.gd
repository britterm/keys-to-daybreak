extends RefCounted
## Run inventory. Input enforces camp-only actions even when the bag is open in the world.

const Catalog = preload("res://camp/catalog.gd")
const CampPanel = preload("res://camp/panel.gd")
const CAPACITY := 15

var gear:Dictionary = {}
var bag:Array = []
var xp:int = 0
var parts:int = 0
var ranks:Dictionary = {}
var dropped:Dictionary = {}
var at_camp := false
var skills := false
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
	xp = 0
	parts = 0
	ranks = {}
	dropped = {}
	skill = "dash"
	opened(false)


func pack() -> Dictionary:
	return {"gear":gear, "bag":bag, "xp":xp, "parts":parts, "ranks":ranks}.duplicate(true)


func unpack(data:Dictionary) -> void:
	gear = data.gear.duplicate(true)
	bag = data.bag.duplicate(true)
	xp = data.xp
	parts = data.parts
	ranks = data.ranks.duplicate()
	dropped = {}
	skill = "dash"
	opened(false)


func loot(rng:RandomNumberGenerator, level:int, rare:bool) -> Dictionary:
	return Catalog.loot(rng, level, rare)


func take(item:Dictionary) -> bool:
	if bag.size() >= CAPACITY or item.is_empty():
		return false
	bag.append(item)
	return true


func stats() -> Dictionary:
	var values = {"hp":100.0 + ranks.get("vigor",0) * 12.0, "speed":1.0 + ranks.get("fleet",0) * 0.05,
		"power":1.0 + ranks.get("might",0) * 0.08, "armor":ranks.get("guard",0) * 0.04,
		"haste":1.0 + ranks.get("tempo",0) * 0.06, "dash":1.0 - ranks.get("dash",0) * 0.05, "crit":0.05}
	for item in gear.values():
		var bonuses = Catalog.bonuses(item)
		for key in bonuses:
			values[key] += bonuses[key]
	values.armor = minf(0.65, values.armor)
	values.crit = minf(1.0, values.crit)
	return values


func opened(is_camp:bool) -> void:
	at_camp = is_camp
	skills = false
	_select_slot("weapon")
	if not is_camp and not bag.is_empty():
		_select_item(bag.size()-1)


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
		"skills","items":
			skills = action == "skills"
			return "click"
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
			return _act("items" if skills else "skills")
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
	if skills:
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
