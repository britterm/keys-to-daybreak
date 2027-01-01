extends RefCounted
## Gear generation and the permanent definitions used by the camp.

const Arsenal = preload("res://camp/arsenal.gd")
const SLOTS := ["head", "chest", "legs", "feet", "cape", "hands", "ring1", "ring2", "weapon"]
const SLOT_NAMES := ["Head", "Chest", "Legs", "Feet", "Cape", "Hands", "Ring I", "Ring II", "Weapon"]
const WEAPONS := ["sword", "axe", "hammer", "spear", "bow", "crossbow", "gun", "staff", "blade"]
const ELEMENTS := ["fire", "frost", "lightning"]
const TIERS := ["Common", "Fine", "Rare", "Relic"]
const MAX_LEVEL := 3
# Both tier and forge bonuses use the Common value, so they never compound.
const TIER_DAMAGE := [0.0, 0.04, 0.08, 0.15]
const TIER_STATS := [0.0, 0.08, 0.16, 0.28]
const FORGE_DAMAGE := 0.03
const FORGE_STATS := 0.05
const BASE := {
	"sword": [16, "slash", "Sword", "Trail sword", "Duelist's steel", "Wren's Talon", "Promise"],
	"axe": [21, "slash", "Axe", "Wood axe", "Hunter's axe", "Wolfjaw", "Last Harvest"],
	"hammer": [25, "blunt", "Hammer", "Maul", "Forge hammer", "Lockbreaker", "World's End"],
	"spear": [17, "pierce", "Spear", "Ash spear", "Barbed lance", "Night Heron", "Farthest Star"],
	"bow": [16, "pierce", "Bow", "Elm bow", "Recurve bow", "Bullfinch", "Wind Singer"],
	"crossbow": [26, "pierce", "Crossbow", "Crossbow", "Steel arbalest", "Blackthorn", "Star Piercer"],
	"gun": [28, "pierce", "Gun", "Flintlock", "Brass musket", "Smokebell", "Grand Finale"],
	"staff": [17, "", "Staff"],
	"blade": [18, "", "Spellblade"]
}
const MAGIC := {
	"staff": {
		"fire": ["Ember staff", "Crimson branch", "Candlelight", "The First Flame"],
		"frost": ["Frost staff", "Rime branch", "Still Winter", "The Pale Moon"],
		"lightning": ["Spark staff", "Charged branch", "Cloudburst", "Thundercall"]
	},
	"blade": {
		"fire": ["Ember blade", "Flame falchion", "Red Horizon", "Daybreak"],
		"frost": ["Frost blade", "Ice falchion", "Cold Snap", "First Snow"],
		"lightning": ["Spark blade", "Storm falchion", "Forked Light", "Heaven's Edge"]
	}
}
const TIPS := {
	"sword":"Quick cuts hit several foes at once.",
	"axe":"A broad chop interrupts small foes.",
	"hammer":"Sends out a shockwave. Shatters ice.",
	"spear":"Lunge forward to pierce shocked foes.",
	"bow":"Fire fast arrows at shocked foes.",
	"crossbow":"Heavy bolts interrupt small foes.",
	"gun":"Fires three pellets with heavy recoil.",
	"fire":"Burn frozen enemies to trigger Steam.",
	"frost":"Freeze a crowd, then Whirl to shatter.",
	"lightning":"Lightning arcs to two nearby foes."
}
const MAGIC_COLOR := {"fire":Color("ff824b"), "frost":Color("72e8fd"), "lightning":Color("cf9aff")}
const GARMENTS := {
	"head": ["hood", "helm", "cowl"],
	"hands": ["gloves", "gauntlets", "wraps"],
	"chest": ["tunic", "cuirass", "robe"],
	"legs": ["trousers", "greaves", "leggings"],
	"feet": ["boots", "sabatons", "treads"],
	"cape": ["cloak", "mantle", "veil"]
}
const SETS := [
	["Scout", "Briar", "Foxglove", "Wildwood"],
	["Iron", "Sentinel", "Castle", "First Light"],
	["Mystic", "Seer", "Moonlit", "Dreamer's"]
]
const SET_COLORS := [
	[Color("36949a"), Color("82a851"), Color("439cd3"), Color("de6045")],
	[Color("8d9fb4"), Color("779ec1"), Color("bb8470"), Color("ebbe64")],
	[Color("8567b3"), Color("5f85c8"), Color("b1659b"), Color("8decda")]
]
const RINGS := [
	["Garnet ring", "The Heart", Color("f46269"), "hp", 12.0],
	["Lapis ring", "Still Water", Color("7895ff"), "armor", 0.035],
	["Opal ring", "Night Owl", Color("8dfadb"), "crit", 0.055],
	["Amber ring", "The Comet", Color("ffb966"), "power", 0.065],
	["Jade ring", "Swallowtail", Color("79d579"), "speed", 0.05],
	["Amethyst ring", "Hourglass", Color("d9a3ff"), "haste", 0.065]
]
const LABELS := {"hp":"Health", "armor":"Armor", "power":"Power", "crit":"Critical", "haste":"Attack speed", "speed":"Run speed", "light":"Light radius", "recharge":"Cooldown cut"}
const PATHS := [["dash","blink","fleet"], ["vigor","nova","guard"], ["might","whirl","tempo"]]
# Costs per rank, prerequisite, effect, tactical note, hotkey.
const SKILLS := {
	"dash": ["Dash", [100,180,290,425,575], "", "Shorten the delay between dashes by 5% per rank.", "Dash through a swarm as it strikes, then turn and mark the pack with a control attack.", "Space"],
	"blink": ["Blink", [225], "dash", "Teleport forward and shock nearby enemies with lightning.", "Pierce a shocked foe with a spear or arrow to trigger Surge.", "3"],
	"fleet": ["Fleetfoot", [145,260,390], "dash", "Increase your running speed by 5% per rank.", "Circle the pack to draw scattered enemies together.", ""],
	"vigor": ["Vigor", [100,185,315,460], "", "Increase your maximum health by 12 per rank.", "A larger reserve buys time to escape a close fight and bandage your wounds.", ""],
	"nova": ["Frost Nova", [210], "vigor", "Freeze enemies in a circle around you.", "Freeze a swarm in place, then use Whirl to shatter it.", "1"],
	"guard": ["Iron Skin", [155,275,415], "vigor", "Block an extra 4% of incoming damage per rank, up to 65% total armor.", "Combine this with plate armor when foes are hard to dodge.", ""],
	"might": ["Might", [110,210,345,490], "", "Increase attack power by 4% per rank.", "Mark foes with a control attack, then land your heavy attack before the mark fades.", ""],
	"whirl": ["Whirl", [225], "might", "Spin your weapon through nearby foes three times.", "Pair with Frost Nova to shatter frozen enemies.", "2"],
	"tempo": ["Tempo", [145,260,390], "might", "Attack 3% faster per rank.", "Faster attacks leave less time for enemies to close in.", ""]
}


static func _item(slot:String, kind:String, title:String, color:Color, style:int, tier:int) -> Dictionary:
	return {"slot":slot, "kind":kind, "name":title, "color":color, "style":style, "tier":tier, "level":0,
		"element":"", "damage":0.0, "base_damage":0.0, "bonuses":{}}


static func weapon(kind:String, tier:int, magic:String="fire") -> Dictionary:
	var row = BASE[kind]
	var title:String
	var element:String = row[1]
	var tint = [Color("c0cddd"), Color("98d4ad"), Color("96b2ff"), Color("ffd479")][tier]
	if kind in ["staff", "blade"]:
		element = magic
		tint = MAGIC_COLOR[element]
		title = MAGIC[kind][element][tier]
	else:
		title = row[3+tier]
	var item = _item("weapon", kind, title, tint, 0, tier)
	item.element = element
	item.base_damage = row[0]
	item.damage = damage(item)
	if tier >= 2:
		var perk = {"sword":"haste", "axe":"crit", "hammer":"armor", "spear":"speed",
			"bow":"crit", "crossbow":"power", "gun":"haste", "staff":"power", "blade":"crit"}[kind]
		item.bonuses[perk] = [0.0, 0.0, 0.02, 0.04][tier]
		if kind in ["blade","staff"]:
			item.bonuses.light = 9 + tier*4
	return item


static func variant(kind:String,tier:int,line:int) -> Dictionary:
	var spec = Arsenal.LINES[kind][line]
	var tint:Color = Color(spec[2]).lightened(0.045*tier)
	var item = _item("weapon",kind,spec[0][tier],tint,line+1,tier)
	item.element = spec[1]
	item.perk = spec[5]
	item.base_damage = BASE[kind][0]*spec[3]
	item.damage = damage(item)
	for stat in spec[4]:
		var value:float = spec[4][stat]
		item.bonuses[stat] = value*(1.0+TIER_STATS[tier]) if value>0 else value
	return item


static func garment(slot:String, style:int, tier:int) -> Dictionary:
	var title = SETS[style][tier] + " " + GARMENTS[slot][style]
	var tint:Color = SET_COLORS[style][tier]
	if style == 0 and slot == "cape" and tier == 0:
		tint = Color("dc5641")
	var item = _item(slot, slot, title, tint, style, tier)
	var weight = {"head":1.0, "hands":0.8, "chest":1.6, "legs":1.2, "feet":0.85, "cape":0.8}[slot]
	var potency:float = weight * (1.0 + TIER_STATS[tier])
	item.bonuses.armor = [0.014,0.026,0.010][style] * potency
	if style == 1:
		item.bonuses.hp = 4.0 * potency
	elif style == 2:
		item.bonuses["crit" if slot in ["hands","head","feet"] else "power"] = 0.022 * potency
		if slot in ["head","cape"]:
			item.bonuses.light = 10 + tier*4
	else:
		item.bonuses["speed" if slot in ["feet","legs","cape"] else "haste"] = 0.018 * potency
	return item


static func ring(index:int, tier:int) -> Dictionary:
	var row = RINGS[index]
	var title = row[1] if tier >= 2 else row[0]
	var item = _item("ring", "ring", title, row[2], index % 3, tier)
	item.bonuses[row[3]] = row[4] * (1.0 + TIER_STATS[tier])
	if index in [2,3]:
		item.bonuses.light = 16 + tier*6
	if tier == 3:
		item.bonuses["power" if row[3] == "crit" else "crit"] = 0.02
	return item


# Rows follow the traveler's journey, independent of randomized biome order.
# Cumulative probabilities for Relic, Rare or higher, Fine or higher.
const FIND_ODDS = [
	[0.003,0.034,0.19], [0.008,0.065,0.29], [0.015,0.105,0.40],
	[0.030,0.155,0.52], [0.050,0.220,0.64], [0.075,0.270,0.70]
]
const TREASURE_RELIC = [0.13,0.19,0.26,0.35,0.45,0.55]

static func loot_tier(progress:int, treasure:bool, roll:float) -> int:
	var stage = clampi(progress,0,FIND_ODDS.size()-1)
	if treasure: return 3 if roll<TREASURE_RELIC[stage] else 2
	var odds = FIND_ODDS[stage]
	for i in 3:
		if roll<odds[i]: return 3-i
	return 0


static func loot(rng:RandomNumberGenerator, depth:int, rare:bool, recent_weapons:Array=[]) -> Dictionary:
	var tier = loot_tier(depth,rare,rng.randf())
	var category = rng.randf()
	if category < 0.55:
		# Filter families only after determining rarity and category, so find
		# protection never rerolls a chest's tier or crowds out armor.
		var pool := WEAPONS.duplicate()
		for previous in recent_weapons:
			if pool.size()>1: pool.erase(previous)
		var family:String = pool[rng.randi_range(0,pool.size()-1)]
		var line := rng.randi_range(0,3)
		if line==3:
			return weapon(family,tier,ELEMENTS[rng.randi_range(0,2)])
		return variant(family,tier,line)
	if category < 0.69:
		return ring(rng.randi_range(0, 5), tier)
	return garment(SLOTS[rng.randi_range(0, 5)], rng.randi_range(0, 2), tier)


# One of the three variant lines per family. Look up the style at runtime
# so existing inventory gets the same bonuses without rewriting the save.
const QUICK_STYLE = {"sword":2,"axe":2,"hammer":2,"spear":1,"bow":3,"crossbow":3,"gun":2,"staff":3,"blade":1}

static func bonuses(item:Dictionary, extra_level:int=0) -> Dictionary:
	var result = {}
	if item.slot=="weapon" and item.has("perk") and item.style==QUICK_STYLE.get(item.kind,-1):
		result.recharge = 0.04 + 0.01*item.tier + 0.005*(item.level+extra_level)
	for key in item.bonuses:
		var scale_factor := 10.0 if key in ["hp","light"] else 10000.0
		# Improvements never make a weapon's handling penalties worse.
		var growth:float = 1.0 + (item.level+extra_level)*FORGE_STATS if item.bonuses[key]>0 else 1.0
		result[key] = roundf(item.bonuses[key] * growth * scale_factor) / scale_factor
	return result


static func damage(item:Dictionary, extra_level:int=0) -> float:
	var factor:float = 1.0 + TIER_DAMAGE[item.tier] + (item.level+extra_level)*FORGE_DAMAGE
	return snappedf(item.base_damage * factor, 0.01)


# Older saves contain the old tier and forge bonuses baked into the item.
# Rebuild only balance data, retaining the exact drop, appearance and level.
static func refresh_item(item:Dictionary) -> void:
	var source:Dictionary
	match item.slot:
		"weapon":
			if item.has("perk"):
				source = variant(item.kind,item.tier,item.style-1)
			else:
				source = weapon(item.kind,item.tier,item.element)
			item.base_damage = source.base_damage
			item.damage = damage(item)
		"ring":
			for i in RINGS.size():
				if item.name in [RINGS[i][0],RINGS[i][1]]:
					source = ring(i,item.tier)
					break
		_:
			source = garment(item.slot,item.style,item.tier)
	if source:
		item.bonuses = source.bonuses


static func salvage(item:Dictionary) -> int:
	return 2 + item.tier * 2 + item.level * 3


static func cost(item:Dictionary) -> int:
	return 3 + item.tier + item.level * 3
