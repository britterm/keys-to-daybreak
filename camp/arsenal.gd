extends RefCounted
## Each family has three alternatives to its classic weapon. A line shares
## handling across tiers. Higher tiers have their own names and stronger rolls.
## [names, element, tint, relative base damage, bonuses, conditional perk]
const LINES = {
	"sword":[
		[["Reed sabre","Willow foil","Dancer's Kiss","Thirteen Steps"],"slash","87e2c4",0.89,{"haste":0.124},"stride"],
		[["Ember dirk","Cinder sword","Foxfire","Sun's Mercy"],"fire","fc784d",0.89,{"crit":0.042},"execute"],
		[["Hoarfrost edge","Rime guard","Icebound","Mirror of Dawn"],"frost","81daf5",0.91,{"armor":0.044,"speed":-0.05},"combo"]
	],
	"axe":[
		[["Boarding axe","Raider's axe","Gallows Hook","Scourge of Kings"],"slash","da8794",0.99,{"speed":0.065,"haste":-0.058},"execute"],
		[["Storm hatchet","Copper beak","Bolt Reaver","Rolling Thunder"],"lightning","b398ff",0.88,{"crit":0.052},"first"],
		[["Charcoal axe","Furnace axe","Cinder Crown","Fire in the Blood"],"fire","ff9054",0.91,{"hp":9,"haste":-0.052},"blood"]
	],
	"hammer":[
		[["Quarry mallet","Mason's maul","Stone Choir","Weight of Ages"],"blunt","bdcbe3",1.04,{"haste":-0.091},"still"],
		[["Glacier hammer","Drift hammer","Winter Bell","The Frozen Sea"],"frost","6dcfef",0.89,{"armor":0.035},"close"],
		[["Spark mallet","Thunder maul","Skysplitter","Voice of Storms"],"lightning","bd8cfc",0.88,{"power":0.029},"combo"]
	],
	"spear":[
		[["Reed pike","Hunting lance","Silverwing","The Last Flight"],"pierce","97dda6",0.94,{"speed":0.11},"stride"],
		[["Torch pole","Coal lance","Fire Thistle","Sunward"],"fire","ff905d",0.91,{"light":32},"first"],
		[["Icicle","Winter pike","Tundra Fang","Heart of Hail"],"frost","8ae6ff",0.86,{"haste":0.078},"critical"]
	],
	"bow":[
		[["Yew longbow","Falcon bow","Kestrel","Horizon"],"pierce","8fdeac",0.99,{"haste":-0.058},"far"],
		[["Spark bow","Cloud bow","String of Rain","Tempest Song"],"lightning","c49afd",0.83,{"haste":0.111},"stride"],
		[["Frost bow","Sleet recurve","Snowdrop","White Silence"],"frost","8fe9fd",0.87,{"crit":0.062},"still"]
	],
	"crossbow":[
		[["Winch bow","Siege bow","Bastion","Castlebreaker"],"pierce","cda881",1.03,{"haste":-0.098},"first"],
		[["Coal thrower","Ember ratchet","Firebrand","The Wild Hunt"],"fire","ff865b",0.91,{"speed":0.07},"execute"],
		[["Spark winch","Thunder rack","Stormspike","Judgment Day"],"lightning","aaa2ff",0.89,{"crit":0.033},"far"]
	],
	"gun":[
		[["Hand cannon","Iron blunderbuss","Belly of Brass","The Last Laugh"],"pierce","f1ba71",1.01,{"haste":-0.078},"close"],
		[["Flare gun","Dragon pistol","Coalspitter","Dragon's Breath"],"fire","ffa153",0.88,{"light":24,"speed":0.045},"blood"],
		[["Rime pistol","Ice musket","White Powder","Cold Verdict"],"frost","9adefc",0.85,{"haste":0.081},"combo"]
	],
	"staff":[
		[["Coal wand","Pyre branch","Phoenix Heart","Ashes of Heaven"],"fire","ffba4e",0.94,{"hp":12,"speed":-0.06},"blood"],
		[["Snow crook","Tide staff","Deepwater","Winter's Eye"],"frost","5af6dc",0.93,{"armor":0.04},"still"],
		[["Static rod","Arc wand","Tempest Reed","Unbroken Sky"],"lightning","ec98f5",0.90,{"crit":0.075},"critical"]
	],
	"blade":[
		[["Flame knife","Phoenix edge","Red Comet","Lantern of Hope"],"fire","ffab74",0.92,{"haste":0.058,"light":20},"combo"],
		[["Snow sabre","Ice needle","Shard of Dusk","The Glass Tide"],"frost","a7befd",0.93,{"crit":0.049},"critical"],
		[["Storm knife","Current edge","Wasp Sting","Dancing Sparks"],"lightning","da9deb",0.89,{"speed":0.08,"haste":0.046},"close"]
	]
}

# The percentage in the description is generated from the combat coefficient.
const TRAITS = {
	"stride":[0.08,"while moving"],
	"still":[0.11,"while standing still"],
	"execute":[0.18,"vs foes under 30% HP"],
	"first":[0.16,"vs full-health foes"],
	"close":[0.10,"within 50 px"],
	"far":[0.12,"beyond 100 px"],
	"blood":[0.15,"below half health"],
	"critical":[0.25,"on critical hits"],
	"combo":[0.17,"on combo finishers"]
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
