extends RefCounted
## Each family has three alternatives to its classic weapon. A line shares
## handling across tiers. Higher tiers have their own names and stronger rolls.
## [names, element, tint, relative base damage, bonuses, conditional perk]
const LINES = {
	"sword":[
		[["Reed sabre","Willow foil","Dancer's Kiss","Thirteen Steps"],"slash","87e2c4",0.82,{"haste":0.19},"stride"],
		[["Ember dirk","Cinder sword","Foxfire","Sun's Mercy"],"fire","fc784d",0.81,{"crit":0.065},"execute"],
		[["Hoarfrost edge","Rime guard","Icebound","Mirror of Dawn"],"frost","81daf5",0.83,{"armor":0.044,"speed":-0.05},"combo"]
	],
	"axe":[
		[["Boarding axe","Raider's axe","Gallows Hook","Scourge of Kings"],"slash","da8794",0.98,{"speed":0.065,"haste":-0.09},"execute"],
		[["Storm hatchet","Copper beak","Bolt Reaver","Rolling Thunder"],"lightning","b398ff",0.78,{"crit":0.08},"first"],
		[["Charcoal axe","Furnace axe","Cinder Crown","Fire in the Blood"],"fire","ff9054",0.87,{"hp":9,"haste":-0.08},"blood"]
	],
	"hammer":[
		[["Quarry mallet","Mason's maul","Stone Choir","Weight of Ages"],"blunt","bdcbe3",1.07,{"haste":-0.14},"still"],
		[["Glacier hammer","Drift hammer","Winter Bell","The Frozen Sea"],"frost","6dcfef",0.82,{"armor":0.035},"close"],
		[["Spark mallet","Thunder maul","Skysplitter","Voice of Storms"],"lightning","bd8cfc",0.79,{"power":0.045},"combo"]
	],
	"spear":[
		[["Reed pike","Hunting lance","Silverwing","The Last Flight"],"pierce","97dda6",0.87,{"speed":0.11},"stride"],
		[["Torch pole","Coal lance","Fire Thistle","Sunward"],"fire","ff905d",0.82,{"light":32},"first"],
		[["Icicle","Winter pike","Tundra Fang","Heart of Hail"],"frost","8ae6ff",0.75,{"haste":0.12},"critical"]
	],
	"bow":[
		[["Yew longbow","Falcon bow","Kestrel","Horizon"],"pierce","8fdeac",0.98,{"haste":-0.09},"far"],
		[["Spark bow","Cloud bow","String of Rain","Tempest Song"],"lightning","c49afd",0.69,{"haste":0.17},"stride"],
		[["Frost bow","Sleet recurve","Snowdrop","White Silence"],"frost","8fe9fd",0.76,{"crit":0.095},"still"]
	],
	"crossbow":[
		[["Winch bow","Siege bow","Bastion","Castlebreaker"],"pierce","cda881",1.04,{"haste":-0.15},"first"],
		[["Coal thrower","Ember ratchet","Firebrand","The Wild Hunt"],"fire","ff865b",0.84,{"speed":0.07},"execute"],
		[["Spark winch","Thunder rack","Stormspike","Judgment Day"],"lightning","aaa2ff",0.80,{"crit":0.05},"far"]
	],
	"gun":[
		[["Hand cannon","Iron blunderbuss","Belly of Brass","The Last Laugh"],"pierce","f1ba71",1.01,{"haste":-0.12},"close"],
		[["Flare gun","Dragon pistol","Coalspitter","Dragon's Breath"],"fire","ffa153",0.79,{"light":24,"speed":0.045},"blood"],
		[["Rime pistol","Ice musket","White Powder","Cold Verdict"],"frost","9adefc",0.74,{"haste":0.125},"combo"]
	],
	"staff":[
		[["Coal wand","Pyre branch","Phoenix Heart","Ashes of Heaven"],"fire","ffba4e",0.90,{"hp":12,"speed":-0.06},"blood"],
		[["Snow crook","Tide staff","Deepwater","Winter's Eye"],"frost","5af6dc",0.86,{"armor":0.04},"still"],
		[["Static rod","Arc wand","Tempest Reed","Unbroken Sky"],"lightning","ec98f5",0.83,{"crit":0.115},"critical"]
	],
	"blade":[
		[["Flame knife","Phoenix edge","Red Comet","Lantern of Hope"],"fire","ffab74",0.86,{"haste":0.09,"light":20},"combo"],
		[["Snow sabre","Ice needle","Shard of Dusk","The Glass Tide"],"frost","a7befd",0.90,{"crit":0.075},"critical"],
		[["Storm knife","Current edge","Wasp Sting","Dancing Sparks"],"lightning","da9deb",0.81,{"speed":0.08,"haste":0.07},"close"]
	]
}

# The percentage in the description is generated from the combat coefficient.
const TRAITS = {
	"stride":[0.15,"while moving"],
	"still":[0.20,"while standing still"],
	"execute":[0.33,"vs foes under 30% HP"],
	"first":[0.30,"vs full-health foes"],
	"close":[0.18,"within 50 px"],
	"far":[0.21,"beyond 100 px"],
	"blood":[0.27,"below half health"],
	"critical":[0.45,"on critical hits"],
	"combo":[0.32,"on combo finishers"]
}


static func describe(item:Dictionary) -> String:
	var trait_data = TRAITS[item.perk]
	return "+%d%% damage %s" % [roundi(100.0*trait_data[0]),trait_data[1]]


static func multiplier(g,e,critical:bool,combo:String) -> float:
	var perk:String = g.kit.gear.weapon.get("perk","")
	var active := false
	match perk:
		"stride": active = not g.motion.is_zero_approx()
		"still": active = g.motion.is_zero_approx()
		"execute": active = e.hp < e.max*0.30
		"first": active = e.hp >= e.max
		"close": active = g.pos.distance_squared_to(e.pos) <= 50*50
		"far": active = g.pos.distance_squared_to(e.pos) > 100*100
		"blood": active = g.hp < g.stats.hp*0.5
		"critical": active = critical
		"combo": active = combo!=""
	return 1.0+TRAITS[perk][0] if active else 1.0
