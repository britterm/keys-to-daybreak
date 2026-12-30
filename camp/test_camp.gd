extends SceneTree
## Run with Godot --headless --script res://camp/test_camp.gd.

const Kit = preload("res://camp/camp.gd")
const Catalog = preload("res://camp/catalog.gd")
const CampPanel = preload("res://camp/panel.gd")

var kit = Kit.new()
var failures := 0


func _initialize() -> void:
	_test_bag_and_camp()
	_test_crafting()
	_test_rings()
	_test_tree()
	_test_loot()
	print("Camp checks finished with %d failures." % failures)
	quit(1 if failures else 0)


func _check(ok:bool, description:String) -> void:
	if not ok:
		failures += 1
		push_error(description)


func _click(rect:Rect2, twice:bool=false) -> String:
	var event = InputEventMouseButton.new()
	event.pressed = true
	event.button_index = MOUSE_BUTTON_LEFT
	event.double_click = twice
	return kit.handle(event,rect.get_center())


func _key(code:Key) -> String:
	var event = InputEventKey.new()
	event.pressed = true
	event.keycode = code
	return kit.handle(event,Vector2.ZERO)


func _action(action:String) -> String:
	return _click(CampPanel.buttons(kit)[action])


func _test_bag_and_camp() -> void:
	kit.reset()
	_check(kit.stats().hp==100 and kit.gear.weapon.kind=="sword","Starter loadout")
	var axe = Catalog.weapon("axe",1)
	while kit.bag.size() < kit.CAPACITY:
		_check(kit.take(axe.duplicate(true)), "Free bag space")
	_check(not kit.take(axe) and kit.bag.size()==15,"Full bag")
	kit.opened(false)
	_click(CampPanel.bag_rect(0),true)
	_key(KEY_ENTER)
	_check(kit.gear.weapon.kind=="sword","Field bag cannot equip")
	_check(_action("drop")=="drop" and kit.dropped.kind=="bow" and kit.bag.size()==14,"Field drop")
	_check(kit.take(kit.dropped),"Pick up dropped gear")
	kit.opened(true)
	_click(CampPanel.gear_rect(0))
	_check(_action("equip")=="" and kit.gear.has("head"),"No stowing while full")
	_click(CampPanel.bag_rect(0),true)
	_check(kit.gear.weapon.kind=="staff" and kit.bag[0].kind=="sword","Swap while full")
	_check(_action("equip")=="" and kit.gear.has("weapon"),"Cannot stow only weapon")
	_check(_key(KEY_ESCAPE)=="close","Close panel")


func _test_crafting() -> void:
	kit.reset()
	kit.opened(true)
	_check(_action("improve")=="" and kit.gear.weapon.level==0,"Need enough parts")
	kit.take(Catalog.weapon("gun",3))
	_click(CampPanel.bag_rect(2))
	_check(_action("salvage")=="click" and kit.parts==0,"Protect rare item")
	_check(_action("salvage")=="buy" and kit.parts==8 and kit.bag.size()==2,"Confirm salvage")
	_click(CampPanel.gear_rect(8))
	var save = kit.pack()
	_check(_action("improve")=="buy" and kit.parts==5 and kit.gear.weapon.damage>18,"Improve equipped weapon")
	kit.parts = 80
	for i in range(2):
		_action("improve")
	var parts:int = kit.parts
	_check(_action("improve")=="" and kit.gear.weapon.level==3 and parts==kit.parts,"Maximum improvement")
	kit.unpack(save)
	_check(kit.parts==8 and kit.gear.weapon.level==0,"Independent save copy")
	kit.opened(true)
	_click(CampPanel.gear_rect(1))
	var armor = kit.stats().armor
	_action("improve")
	_check(kit.stats().armor>armor,"Armor upgrade strengthens protection")


func _test_rings() -> void:
	kit.reset()
	kit.opened(true)
	for i in range(3):
		kit.take(Catalog.ring(i,2))
		_click(CampPanel.bag_rect(2))
		if i==2:
			_action("ring2")
		_action("equip")
	_check(kit.gear.ring1.name=="The Heart" and kit.gear.ring2.name=="Night Owl","Two ring slots")
	_check(kit.bag[2].name=="Still Water" and kit.stats().hp>100 and kit.stats().crit>0.05,"Swap rings")
	_click(CampPanel.gear_rect(6))
	_action("equip")
	_check(not kit.gear.has("ring1") and kit.stats().hp==100,"Stow ring")


func _test_tree() -> void:
	kit.reset()
	kit.xp = 140
	kit.opened(false)
	_key(KEY_TAB)
	_check(_action("train")=="" and kit.xp==140,"Field bag cannot train")
	kit.opened(true)
	_action("skills")
	_check(_action("train")=="buy" and kit.xp==40 and is_equal_approx(kit.stats().dash,0.95),"Spend 100 XP for Dash I")
	_check(_action("train")=="" and kit.xp==40,"Need enough XP")
	kit.xp = 9999
	_click(CampPanel.skill_rect(1,1))
	_check(_action("train")=="" and kit.xp==9999,"Frost Nova prerequisite")
	_key(KEY_RIGHT)
	_check(kit.skill=="vigor","Navigate to training")
	_key(KEY_ENTER)
	_key(KEY_LEFT)
	_check(_action("train")=="buy" and kit.ranks.nova==1,"Unlock Nova")
	_check(_action("train")=="" and kit.ranks.nova==1,"One-time unlock")
	for row in range(3):
		for col in range(3):
			_click(CampPanel.skill_rect(row,col))
			for i in range(5):
				_action("train")
			_check(kit.skill_cost()==0,"All ranks purchased")
	var stats = kit.stats()
	_check(is_equal_approx(stats.dash,0.75) and stats.hp==148 and stats.power>1.3,"Rank bonuses")


func _test_loot() -> void:
	var rng = RandomNumberGenerator.new()
	rng.seed = 39472
	var categories = {}
	var names = {}
	for i in range(3200):
		var rare := i%5==0
		var item = kit.loot(rng,i%6,rare)
		_check(not rare or item.tier>=2,"Guaranteed rare loot")
		if item.slot=="weapon":
			_check(item.damage>0 and item.element!="","Usable weapon")
			categories[item.kind] = true
		else:
			_check(not Catalog.bonuses(item).is_empty(),"Useful armor or ring")
		names[item.name] = true
	_check(categories.size()==9 and names.size()>=120,"Weapon and item variety")
