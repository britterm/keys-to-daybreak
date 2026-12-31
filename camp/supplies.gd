extends RefCounted
## Supplies stack outside the pack. A kit is consumed when pitching a new tent.

const MATERIALS = {
	"fiber":["Fiber",Color("9fdd75"),"Cut bushes and trees or search pots and crates."],
	"timber":["Timber",Color("edb273"),"Fell trees or break barrels, crates, signs and posts."],
	"stone":["Stone",Color("b4ccef"),"Break rocks, columns, pots or crumbling ruins."],
	"ichor":["Ichor",Color("d399f5"),"Hunt hostile creatures on the surface or underground."]
}
const RECIPES = {
	"bandage":{
		"name":"Bandage", "tag":"First aid", "color":Color("ff9c8a"),
		"requires":{"fiber":3},
		"effect":"Restores 40 HP. Stay still for 3 seconds while you bind your wounds.",
		"tip":"Moving, attacking or taking damage interrupts healing. You keep the bandage."
	},
	"camp":{
		"name":"Camp kit", "tag":"Shelter", "color":Color("ffd572"),
		"requires":{"fiber":2,"timber":3,"stone":2},
		"effect":"Pitch a tent in a safe clearing to rest, change gear, salvage items and train.",
		"tip":"Each new camp costs one kit. You can reopen an existing camp for free."
	},
	"oil":{
		"name":"Dawn oil", "tag":"Light", "color":Color("ffaa51"),
		"requires":{"ichor":2,"timber":1},
		"effect":"Adds 20% attack power and 40 pixels of light radius for 60 seconds.",
		"tip":"Oil from the heartwood of fallen trees burns brightest in the dark."
	},
	"hide":{
		"name":"Stoneskin", "tag":"Guard", "color":Color("92c4ff"),
		"requires":{"ichor":2,"stone":2},
		"effect":"Adds 15% armor for 60 seconds. Total armor is capped at 65%.",
		"tip":"Drink before a swarm closes in. The protection lasts through every hit."
	},
	"tea":{
		"name":"Swift tea", "tag":"Speed", "color":Color("87e8c1"),
		"requires":{"ichor":1,"fiber":1},
		"effect":"Adds 18% run speed and 12% attack speed for 60 seconds.",
		"tip":"Different tonics work together. Their timers pause while you browse your pack."
	}
}

# [material, drop chance, quantity]. Each roll is independent.
const LEAVES = [["fiber",0.65,1]]
const WOOD = [["timber",0.7,1]]
const RUBBLE = [["stone",0.85,1]]
const FINDS = {
	"bush":LEAVES, "tree":[["timber",1.0,2],["fiber",0.67,1]],
	"barrel":WOOD, "crate":[["timber",0.7,1],["fiber",0.33,1]], "sign":WOOD, "post":WOOD,
	"pot":[["fiber",0.5,1],["stone",0.32,1]],
	"rock":[["stone",1.0,2]],"ruin":[["stone",1.0,2],["timber",1.0,1]],
	"pillar":RUBBLE,"column":RUBBLE,"monument":RUBBLE,"relic":RUBBLE
}

# Sixteen-pixel miniatures shared by the pack, crafting table and quick actions.
# 1..4 use each item's own hue. Letter codes are shared accent materials.
const PALETTE = {
	"x":Color("0d1020"), "b":Color("6b382f"), "l":Color("b96c3f"),
	"o":Color("f8aa54"), "y":Color("ffdf84"), "w":Color("fff7d5"),
	"s":Color("637599"), "p":Color("abc7cf"), "g":Color("49815a"), "G":Color("a1d66c")
}
const SPRITES = {
	"fiber":[
		".........x..xx..",
		"........x4xx33x.",
		"....x...x3x432x.",
		"...x3x.x43x32x..",
		"...x23xx32x2x.xx",
		"...x123x32x2x43x",
		"....x1223x2432x.",
		"..xxx122x2231x..",
		".x432x122321x...",
		"..x321xyolbx....",
		"...x22xloyox....",
		"....x12321x.....",
		"...x13223x......",
		"...x32121x......",
		"..x31x21x.......",
		"...xx.xx........"
	],
	"timber":[
		"................",
		".........xxxx...",
		".......xx3232x..",
		".....xx332211x..",
		"...xx33221x12x..",
		"..x3432bx12x1xx.",
		".x42b43bx123332x",
		".x3b231b1233221x",
		".x2312xx3322111x",
		"..x22x343322111x",
		"..xxx43b43211xx.",
		".x21x3b2311xx...",
		".x11x23121x.....",
		"..xx.x221x......",
		"......xxx.......",
		"................"
	],
	"stone":[
		"................",
		"................",
		".......xxxx.....",
		".....xx4343x....",
		"....x4333322x...",
		"....x3333221x...",
		"....x2222111x...",
		"..xxxxxx11xxxx..",
		".x444333xx4343x.",
		"x33333221x33221x",
		"x32222221x22211x",
		"x22222111x1111x.",
		".x211111x.xxx...",
		"..xxxxxx........",
		"................",
		"................"
	],
	"ichor":[
		"........x.......",
		".......x3x..w...",
		"......x43x.www..",
		"......x432x.w...",
		"..3..x4332x.....",
		"....x4w3322x....",
		"...x4w332221x...",
		"...x4w322222x...",
		"..x4w33222211x..",
		"..x4w32222111x..",
		"..x4332221112x..",
		"...x32221112x...",
		"...x22211123x...",
		"....x122223x....",
		".....xxxxxx.....",
		"................"
	],
	"bandage":[
		"................",
		"........xxxxx...",
		"......xxwwwwpx..",
		"....xxwwpsssppx.",
		"...xwwwpsxxswpx.",
		"..xwwpwwpxxsppx.",
		".xwwp3pwpppppsx.",
		".xwp333pwsssssxx",
		".xp33w33pwwppswx",
		".xsp333pwwppsxpx",
		".xpsp3pwwppsxwpx",
		"..xpspwwppxxwpsx",
		"...xssppxxwwppx.",
		"....xxxx.xpppx..",
		"..........xxx...",
		"................"
	],
	"camp":[
		"................",
		"....xb..xb......",
		".....xlxlx......",
		"......xxyyxx....",
		".....x4yoyyyxx..",
		".....x33oyyyylx.",
		"....x4233ooyylx.",
		"...x431233ooyolx",
		"...x32x1233ooolx",
		"..x43xyx1333oolx",
		"..x32xox1233olbx",
		".x43xlobx122lbx.",
		".x32xblbx112bx..",
		"x21xxxxxxx11x...",
		"xx........xx....",
		"................"
	],
	"oil":[
		"......xxxx......",
		".....xyyolx.....",
		"......xllx......",
		".....xwwppx.....",
		"......xpsx..y...",
		".....xw43sx.y...",
		"....xw4433sx....",
		"...xww44332sx...",
		"...xw4333321x...",
		"...x433w3321x...",
		"...x33www221x...",
		"...x233w2211x...",
		"...x12222112x...",
		"...xs211122sx...",
		"....xssssssx....",
		".....xxxxxx....."
	],
	"hide":[
		"................",
		".....xxxxxx.....",
		".....xyoobx.....",
		"....xwwpppsx....",
		".....xspssx.....",
		"...xxw43332xx...",
		"..xw433333322x..",
		".xw4333yy33221x.",
		".xp33yywwyy211x.",
		".xp33oy33yo211x.",
		".xs22oy22yo111x.",
		".xs222oyyo1111x.",
		"..xs221oo1112x..",
		"...xss12222sx...",
		"....xxssssxx....",
		"......xxxx......"
	],
	"tea":[
		".....xxxxx......",
		".....xyolx......",
		"....xwpwwpx.....",
		".....xwsx..xx...",
		".....xwsxxxGGx..",
		".....xllxGggx...",
		"....xyoobggx....",
		"...xww44sbbgx...",
		"...xw43332xgx...",
		"..xw4333321xx...",
		"..xp33wG321x....",
		"..xs3GG3221x....",
		"..xs2g22211x....",
		"...xs11112x.....",
		"....xssssx......",
		".....xxxx......."
	]
}

static var _icons := {}


static func icon(g:CanvasItem,id:String,center:Vector2,px:int=2) -> void:
	if not _icons.has(id):
		var tint:Color = MATERIALS[id][1] if MATERIALS.has(id) else RECIPES[id].color
		var colors = {"1":tint.darkened(0.64),"2":tint.darkened(0.31),"3":tint,"4":tint.lightened(0.48)}
		colors.merge(PALETTE)
		var image = Image.create(16,16,false,Image.FORMAT_RGBA8)
		for y in 16:
			for x in 16:
				var key = SPRITES[id][y][x]
				if key!=".":
					image.set_pixel(x,y,colors[key])
		_icons[id] = ImageTexture.create_from_image(image)
	var extent = Vector2.ONE*px*8
	g.draw_texture_rect(_icons[id],Rect2(center.round()-extent,extent*2),false)
