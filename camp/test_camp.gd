extends SceneTree
## Run with Godot --headless --script res://camp/test_camp.gd.

const Kit = preload("res://camp/camp.gd")
const Catalog = preload("res://camp/catalog.gd")
const CampPanel = preload("res://camp/panel.gd")

var kit = Kit.new()
var failures := 0

# A small game stand-in keeps the inventory tests independent of rendering.
class Traveler:
	var stats:Dictionary
	var kit
	var motion := Vector2.ZERO
	var hp := 18.0
	var rng := RandomNumberGenerator.new()
	var pos := Vector2.ZERO
	const GOLD := Color.GOLD
	const MINT := Color.AQUAMARINE
	var fx:Traveler:
		get: return self
	var sound:Traveler:
		get: return self
	func say(_s,_c=null): pass
	func tag(_p,_s,_c): pass
	func ring(_p,_r,_c): pass
	func burst(_p,_c,_n,_r): pass
	func play(_s): pass


func _initialize() -> void:
	_test_bag_and_camp()
	_test_crafting()
	_test_rings()
	_test_tree()
	_test_loot()
	_test_arsenal()
	_test_bandages()
	_test_supplies()
	_test_buffs()
	_test_light()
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
	_check(_action("improve")=="buy" and kit.parts==5 and is_equal_approx(kit.gear.weapon.damage,16.48),"Improve equipped weapon")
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
	_check(is_equal_approx(stats.dash,0.75) and stats.hp==148 and is_equal_approx(stats.power,1.16),"Rank bonuses")


func _test_loot() -> void:
	kit.reset()
	var rng = RandomNumberGenerator.new()
	rng.seed = 39472
	var categories = {}
	var names = {}
	var count := 0
	var history = ["sword","bow","staff"]
	for i in range(3200):
		var rare := i%5==0
		var item = kit.loot(rng,i%6,rare)
		_check(not rare or item.tier>=2,"Guaranteed rare loot")
		if item.slot=="weapon":
			_check(item.damage>0 and item.element!="","Usable weapon")
			_check(item.kind not in history,"Avoid last three weapon families")
			history.append(item.kind)
			history.pop_front()
			count += 1
			categories[item.kind] = true
		else:
			_check(not Catalog.bonuses(item).is_empty(),"Useful armor or ring")
		names[item.name] = true
	_check(categories.size()==9 and names.size()>=205,"Weapon and item variety")
	_check(count>=1600 and count<=1920,"Roughly 55 percent of gear is weapons")
	kit.unpack(kit.pack())
	_check(kit.recent_weapons==history,"Find history survives reload")


func _test_arsenal() -> void:
	kit.reset()
	var g := Traveler.new()
	g.kit = kit
	var enemy := {"hp":60,"max":100,"pos":Vector2(70,0)}
	_check(kit.perk_multiplier(g,enemy,"attack",true,"Combo")==1.0,"No perk on classic weapons")
	var names := {}
	for family in Catalog.WEAPONS:
		for line in 3:
			for tier in 4:
				var weapon = Catalog.variant(family,tier,line)
				kit.gear.weapon = weapon
				var before = Catalog.bonuses(weapon)
				var upgraded = Catalog.bonuses(weapon,1)
				for stat in before:
					_check(upgraded[stat]>=before[stat],"No new penalties after an upgrade")
				_check(weapon.name not in names and weapon.damage>0,"Unique named weapon")
				names[weapon.name] = true
				_check(weapon.element in ["slash","pierce","blunt","fire","frost","lightning"],"Supported damage type")
				g.stats = kit.stats()
				_check(g.stats.speed>0.85 and g.stats.haste>0.80,"Usable handling")
				_check(Catalog.Arsenal.describe(weapon).length()>10,"Descriptive perk")
				var perk = weapon.perk
				enemy.hp = 10 if perk=="execute" else (100 if perk=="first" else 60)
				enemy.pos.x = 35 if perk=="close" else (110 if perk=="far" else 70)
				g.motion = Vector2.RIGHT if perk=="stride" else Vector2.ZERO
				g.hp = 10 if perk=="blood" else g.stats.hp
				var factor:float = kit.perk_multiplier(g,enemy,"attack",perk=="critical","Shatter" if perk=="combo" else "")
				_check(factor>1.0 and factor<1.5,"Conditional perk activates")
				enemy.hp = 60
				enemy.pos.x = 70
				g.motion = Vector2.RIGHT if perk=="still" else Vector2.ZERO
				g.hp = g.stats.hp
				_check(kit.perk_multiplier(g,enemy,"attack",false,"")==1.0,"Conditional perk deactivates")
	_check(names.size()==108,"Three lines at four tiers per family")


func _test_bandages() -> void:
	kit.reset()
	var g := Traveler.new()
	g.stats = kit.stats()
	_check(kit.bandages==1 and kit.camps==1,"Starter supplies")
	_check(kit.use_bandage(g) and not kit.use_bandage(g),"One bandage at a time")
	kit.tick(g,2.9)
	_check(kit.bandages==1 and g.hp==18 and kit.bandage_time>0,"Healing takes three seconds")
	kit.cancel_bandage(g)
	kit.tick(g,0.5)
	_check(kit.bandages==1 and g.hp==18 and kit.bandage_time==0,"No cost on interrupt")
	kit.use_bandage(g)
	for i in 180: kit.tick(g,1.0/60.0)
	_check(kit.bandages==0 and g.hp==58,"Heal 40 HP")
	kit.bandages = 1
	kit.unpack(kit.pack())
	_check(not kit.use_bandage(g) and kit.bandage_cd==6,"Cooldown persists across saves")
	kit.tick(g,6)
	g.hp = g.stats.hp
	_check(not kit.use_bandage(g),"No wasted supplies at full health")
	g.hp -= 7
	kit.use_bandage(g)
	kit.tick(g,4)
	_check(g.hp==g.stats.hp and kit.bandages==0,"No healing beyond maximum health")


func _test_supplies() -> void:
	kit.reset()
	var g := Traveler.new()
	g.rng.seed = 8972
	var old_save := {}
	for field in ["gear","bag","xp","ranks","parts"]:
		old_save[field] = kit.pack()[field]
	kit.camps = 0
	kit.bandages = 0
	kit.unpack(old_save)
	_check(kit.camps==1 and kit.bandages==1 and kit.materials.fiber==0,"Import a legacy bag")
	kit.open_craft()
	_check(kit.crafting and not kit.at_camp and _action("make")=="","No crafting without ingredients")
	for i in 100:
		kit.gather(g,"bush",false)
		kit.gather(g,"hare",true)
	_check(kit.materials.fiber>0 and kit.materials.fiber<100 and kit.materials.ichor==0,"Forage and spare wildlife")
	var before:int = kit.materials.fiber
	_check(_key(KEY_ENTER)=="buy" and kit.bandages==2 and kit.materials.fiber==before-3,"Three fiber per bandage")
	_check(_key(KEY_SPACE)=="bandage" and kit.bandages==2,"Defer bandaging to game time")
	_key(KEY_DOWN)
	kit.gather(g,"tree",false)
	kit.gather(g,"tree",false)
	kit.gather(g,"rock",false)
	_check(_action("make")=="buy" and kit.camps==2 and kit.materials.stone==0 and kit.materials.timber==1,"Craft one camp kit")
	_check(_action("make")=="" and kit.camps==2 and kit.materials.timber==1,"Failed craft is atomic")
	_key(KEY_TAB)
	_check(not kit.crafting and _action("drop")=="drop","Back to field bag")
	kit.opened(true)
	_check(_action("craft")=="click" and kit.at_camp and kit.crafting,"Craft at camp")


func _test_buffs() -> void:
	kit.reset()
	var g := Traveler.new()
	g.rng.seed = 8973
	var base = kit.stats()
	kit.open_craft()
	for i in 120:
		kit.gather(g,"crawler",true)
	_check(kit.materials.ichor>=5 and kit.materials.ichor<60,"Enemies sometimes yield ichor")
	kit.materials.fiber = 2
	kit.materials.stone = 4
	kit.materials.timber = 2
	for i in [2,3,4]:
		_click(CampPanel.recipe_rect(i))
		_check(_action("make")=="buy" and _action("make")=="buy","Brew two tonics")
		_check(_action("use")=="buy" and _action("use")=="" and kit.stock[kit.recipe]==1,"Prevent repeated use")
	g.stats = kit.stats()
	_check(g.stats.light==40 and g.stats.power>base.power and g.stats.armor>base.armor and g.stats.speed>base.speed and g.stats.haste>base.haste,"Concurrent buffs")
	kit.tick(g,19)
	var saved = kit.pack()
	kit.reset()
	kit.unpack(saved)
	_check(kit.buffs.tea==41 and kit.stock.oil==1 and kit.materials.fiber==0,"Save materials, stock and running timers")
	kit.tick(g,41)
	_check(g.stats==base and kit.buff_label().is_empty(),"Expire all effects")


func _test_light() -> void:
	kit.reset()
	_check(kit.stats().light==0,"Starter has no extra light")
	kit.gear.ring1 = Catalog.ring(2,1)
	kit.gear.cape = Catalog.garment("cape",2,1)
	kit.gear.weapon = Catalog.weapon("blade",2)
	var light:float = kit.stats().light
	kit.gear.weapon.level += 1
	_check(light>30 and kit.stats().light>light,"Improve light-bearing gear")
