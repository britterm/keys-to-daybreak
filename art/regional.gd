extends RefCounted

# The centre line of a frontal sprite is at the right edge of each half row.
# The artist's palette is applied after reflection in Art._pattern.
const COATS = {
	"thistle":Color("7dac47"),
	"marrow":Color("ccad91"), "gargoyle":Color("7581a0"), "chorister":Color("993456"),
	"sporecap":Color("37d2bd"), "bogjaw":Color("87bd58"), "mireling":Color("34888c"),
	"morel":Color("9c66e0"), "coalbug":Color("75567e"), "ashhound":Color("ce472d"),
	"slagback":Color("8d7581"), "flue":Color("cd6644"),
	"shardling":Color("7ec8ff"), "lynx":Color("8aadd7"), "geode":Color("a67aed"),
	"echo":Color("d05299"), "oracle":Color("d994f5")}

const FACES = {
	"thistle":[
		"...5..hi",
		"..f4.hii",
		"..fghiyi",
		".5ghiihg",
		"..hgihg4",
		"e.344334",
		".e454454",
		".we33b33",
		"..2332nk",
		".34433ni",
		".23454wn",
		"..e33354",
		"..we2344",
		"..243343",
		"..3.22.2",
	],
	"gargoyle":[
		".e......",
		".we.....",
		".qwe.345",
		"..q34554",
		".5343344",
		".3455543",
		"..345554",
		".322nhn3",
		"..21nhg2",
		"...23345",
		"..3eqnee",
		"..2w13wq",
		".3321343",
		"24532244",
		"35422233",
		"243..222"],
	"chorister":[
		"......cd",
		"..c..ccc",
		"..dc.abn",
		"..bcdccd",
		"...cbbac",
		"..345332",
		".3454eee",
		".344enni",
		"..34enih",
		"..233eqn",
		".23434we",
		"..bcbbaa",
		"..cdcbcc",
		".234dba3",
		".24533bd",
		"3433433c",
		"332.321a",
		"2...2.1."],
	"sporecap":[
		"....454.",
		"..456655",
		".45545vx",
		".5v44554",
		"45545545",
		"45453444",
		"34323211",
		".213nkux",
		"..11nkvx",
		"...22233",
		"...34.2.",
	],
	"bogjaw":[
		"....45....",
		"...v565...",
		"..3ninn34.",
		"..34iyi34.",
		"..34555445",
		".455544455",
		"4554555533",
		"3544433343",
		"3343232332",
		".34wenknnf",
		".32qggghhh",
		"..345erqww",
		"...3455655",
		"...2344555",
		"....222333",
	],
	"mireling":[
		"....456",
		".5..344",
		".54.234",
		"..54345",
		"..3454v",
		"u.23344",
		"vu43nnn",
		".uu3nvx",
		"..345nu",
		"...2331",
		"..23445",
		"..34332",
		".342332",
		".32.212"],
	"morel":[
		"......345",
			".....454u",
		"....35534",
		"....453v4",
		"...354344",
		"..354v445",
		"..4555344",
		".34543v43",
		".33443333",
		"344332222",
		"223222nnn",
		".2nnvxxvn",
		"..211uvun",
		"...245334",
		"....24334",
		"....23555",
		"...234434",
		"..3333223",
		"..32.22.2"],
	"coalbug":[
		"..g..4.",
		"..hg454",
		"..ih354",
		".343ghg",
		"3443hih",
		"3543ghg",
		"34432gg",
		"23221ng",
		".21niih",
		"..1nggh",
		"..q2qqn",
		"..we...",
	],
	"slagback":[
		".....e.....",
		"....qw..3..",
		"..e.342.345",
		".qw34543g34",
		".234553ghg4",
		".354443hiig",
		"3454322ghhh",
		"3432g543gf2",
		"23g34443332",
		".fg3322nnih",
		"..2332nnihg",
		".23543qq1nn",
		".24333wqnnq",
		".2322.qwqqw",
		"..2....qnnq"],
	"flue":[
		"....ewqq",
		"...weeww",
		"....qw33",
		".qq..w43",
		"weewqw32",
		".3434344",
		".2334455",
		"..334333",
		".354nnnn",
		".343niih",
		".2322ghg",
		"..343222",
		"...34345",
		"....2333",
		"...22332"],
	"shardling":[
		"....u..",
		"....x5.",
		"..5.665",
		"..55566",
		".554455",
		".544345",
		".34323v",
		"u.32nux",
		"vu.2nnv",
		".u..235",
		"....243",
		".....u3",
	],
	"geode":[
		".....5....",
		".....65.5.",
		".e..454.65",
		".we.354454",
		".qwe333444",
		".wwqn33223",
		"ewwqn34434",
		"wqnq344555",
		"qnwq455665",
		".qw345nxxx",
		".qn345nuvv",
		".nqw344334",
		"..nwq23333",
		"..qwwnn222",
		"...nqqwwww",
		"...nnnqqqn"],
	"echo":[
		"....ee.",
		"..34wee",
		".3454we",
		"345e5we",
		"23eeenw",
		".3ewnkn",
		".234ngh",
		"..24wne",
		"...3nqw",
		"..34n33",
		".355443",
		"2344332",
		".342132",
		"43..22.",
		"2....1."],
	"oracle":[
		"......d.",
		"......cd",
		".c...bac",
		".dc..cba",
		".adcbc35",
		"..3bc456",
		".3455334",
		"34532nnn",
		"343nxxxy",
		".32nvuxn",
		".234nvun",
		"..234nnn",
		"..b34544",
		".cb.2345",
		".c...234",
		"......34",
		".......2"]
}

# Side profiles, separate heads and moving parts.
const PARTS = {
	"pump":[
		"....ee.",
		"..weeww",
		"..qwwq.",
		"..qewq.",
		"..qwwq.",
		".qwwqqw",
		"qwqeewq",
		"qwqqwwq",
		".qnqqqq",
	],
	"jaw_tusk":[
		".....e.",
		"....er.",
		"...erq.",
		"..erw..",
		"..ewq..",
		".qwq...",
		"wqq....",
	],
	"pollen":[
		"....5..",
		"..4454.",
		".45433.",
		".53443.",
		"4554534",
		"3433233",
		".23332.",
		"..2.2..",
	],
	"moth_fan":[
		"........v",
		"......5vx",
		".....54uv",
		"..5.544u.",
		".555443v.",
		".455323..",
		"3423234..",
		".3233....",
		".22......",
	],
	"thistle_bud":[
		"....i",
		"...hi",
		"..hih",
		".ghhg",
		".fgg.",
		".343.",
		"233..",
	],
	"sable":[
		"......5e.",
		"....5ewe.",
		"..45ewn..",
		".43qwn...",
		"3432q.w..",
		"4322.w...",
		"31..w....",
		".2.......",
	],
	"slag_spike":[
		".....i..",
		"....gh..",
		"...gih.5",
		"...hi345",
		"..ghg54.",
		".35443..",
		"23433...",
		".232....",
		"..2.....",
	],
	"shroud":[
		"......5.",
		"....4543",
		"...45323",
		".3453233",
		"4333232.",
		".22231..",
		"32.21...",
		"2...1...",
	],
	"bonecrown":[
		"..e...r..",
		".ew..ew..",
		".ewq.ew..",
		"..wqeewq.",
		"...qwwq..",
		"....q....",
	],
	"night_scale":[
		"....6...",
		"...564..",
		"..55643.",
		".5544332",
		".5433432",
		".443432.",
		"..3322..",
		"...22...",
	],
	"specter":[
		"....ee....",
		"...ewre...",
		"..ewqwwe..",
		".ewqnnnwe.",
		".ewnnnneq.",
		".wngiignw.",
		"..wnffnw..",
		"...wqew...",
		"....qw....",
	],
	"marrow":[
		"..65556656565..",
		".6543545354355.",
		"453215321532344",
		"443.153.153.334",
		"32..153.153..23",
		"2....43..43..23",
		".....33..33...2"],
	"skullhound":[
		"..e.ew.....",
		".weewww55..",
		"..wq555665.",
		".34555nn45.",
		".34453nhi34",
		"..3344nn45555",
		"...334456543n",
		"....3wnewewn.",
		".....q..q...."],
	"bone":[
		"45..",
		".54.",
		"..54",
		"..43",
		".43.",
		".344",
		".434"],
	"ashhound":[
		"...gh....h...",
		"..fgigh.ghi..",
		"fghhiiiihhhig",
		".fgghghhggf43",
		"fg33444332234",
		"g344322213323",
		"34432...22433",
		"231......2212"],
	"emberfang":[
		"g....g......",
		"hg...hg.....",
		"gihg.hg.....",
		".ghihgiig...",
		"..33444333..",
		"g443322nyn..",
		".g3322nhh233",
		"..323nnn332n",
		"...22ewqwq..",
		"....1.w....."],
	"lynx":[
		"...5556556655..",
		".5554334554355.",
		"554324543452445",
		"455545434555455",
		"455566555566545",
		"345566666664343",
		"2344......4332.",
		"233........32.."],
	"snowcat":[
		".n.....n...",
		".q....nq...",
		".54...44...",
		".545.455...",
		".53554555..",
		"..45555554.",
		".3435544355",
		"4344455knvx",
		".4554455nq4",
		"34555566555n",
		".3455556334",
		"..34.44555.",
		"......455.."],
	"sprig":[
		".....5",
		"...455",
		"..4554",
		".45333",
		"35223.",
		"23...."],
	"reed":[
		".u...",
		"uvu..",
		"353..",
		".34..",
		"..34.",
		"...23"],
	"cinder":[
		"...h.",
		"...hi",
		".h.ih",
		".ghig",
		"ghhig",
		"ghiih",
		".hii."],
	"facet":[
		".....e.",
		"....e55",
		"...e554",
		"..e6543",
		".e6543.",
		"45543..",
		"3432..."],
	"chime":[
		"..dc...",
		"..cdc..",
		".ababa.",
		".bcdcba",
		".ccacbb",
		"cdbdbdc",
		"ababbba",
		"...d...",
	],
}

static func draw(art,kind:String,mirror:bool,t:float,run:float,tell:float,hit:float) -> void:
	var coat:Color = COATS[kind]
	var side := -1 if mirror else 1
	var sway := sin(t*4.1)
	var spring := Vector2((3*hit-2*tell)*side,1.6*tell-2*hit-1.3*absf(run))
	var squeeze := Vector2(1+0.19*tell,1-0.12*tell)
	var angle := run*0.12
	# The body and joints use independent frequencies, letting even a
	# stationary creature keep a wingbeat, a furnace flame or a drifting tail.
	var pulse := sin(t*7.1)
	match kind:
		"marrow","lynx","ashhound":
			_quadruped(art,kind,coat,mirror,t,run,tell,hit,spring)
			return
		"thistle":
			art._shadow(6,2)
			spring.y -= 10+sway
			for d in [-1,1]:
				art._stamp("thistle_bud",spring+Vector2(d*4,-4+sway),coat,d<0,art._joint(0.57+tell*0.41-hit*0.62),Vector2(1,6))
			for d in [-1,1]:
				art._stamp("sprig",spring+Vector2(d*3,5),coat,d<0,sway*0.24+tell*0.83-hit*0.7,Vector2(0,5))
				art._stamp("foot",spring+Vector2(d*3,7+d*run),coat,d<0,run*d*0.25)
		"gargoyle":
			art._shadow(9,3)
			spring.y -= 10+tell*9+0.84*absf(run)
			art._stamp("bonecrown",spring+Vector2(0,-7),coat,mirror)
			for d in [-1,1]:
				art._stamp("wing",spring+Vector2(d*5,-1),coat,d<0,art._joint(0.66+run*0.25-tell*1.35+hit*0.65),Vector2(0,9))
				art._stamp("paw",spring+Vector2(d*(4+run),8),coat,d<0,d*run*0.36)
		"chorister":
			art._shadow(7,2)
			spring.y -= 13+sin(t*5)*2+tell*3
			angle += sway*0.09
			for d in [-1,1]:
				art._stamp("gilt_streamer",spring+Vector2(d*4,4),coat,d>0,art._joint(-0.47+0.33*sin(t*4+d)),Vector2(13,3))
				var wrist := spring+Vector2(d*(8+2*hit),3+sway*d*2-9*tell)
				art._stamp("chime",wrist,coat,d<0,art._joint(sin(t*9+d)*0.51+tell))
		"sporecap":
			art._shadow(5,2)
			spring.y -= 7+maxf(0,run)*5.0
			squeeze *= Vector2(1-0.10*run,1+0.14*run)
			art._stamp("pollen",spring+Vector2(-6*side,-1+sway),Color("68a8c5"),mirror,0,art.AUTO,Vector2(0.75,0.77))
			for d in [-1,1]:
				art._stamp("bunny_foot",spring+Vector2(d*2,5+d*run),coat,d<0,d*run*0.42)
			var f := fposmod(t*1.5,1.0)
			art._dot(spring+Vector2(sway*3,-4-7*f),1,2,Color("8affbd",1-f))
		"bogjaw":
			art._shadow(10,3)
			spring.y -= 8+maxf(0,-run)*5
			for d in [-1,1]:
				art._stamp("moss_fan",spring+Vector2(d*5,2),Color("669846"),d<0,art._joint(sway*0.2-0.54*tell),Vector2(1,10),Vector2(0.8,0.73))
			for d in [-1,1]:
				art._stamp("paw",spring+Vector2(d*(8+run*3),2),coat,d<0,run*0.42+0.53,art.AUTO,Vector2(1.53,1.45))
				art._stamp("bunny_foot",spring+Vector2(d*5,6),coat,d<0,-0.06)
			squeeze.y += 0.23*tell
		"mireling":
			art._shadow(7,2)
			spring.y -= 9+tell*4+sway
			for d in [-1,1]:
				art._stamp("moth_fan",spring+Vector2(d*3,-3),Color("58c3aa"),d<0,art._joint(sway*0.31+tell*0.69-hit*0.28),Vector2(1,8))
			for d in [-1,1]:
				art._stamp("reed",spring+Vector2(d*3,1+d*run),coat,d>0,-0.17+sway*0.36+hit*0.42,Vector2(4,5))
				art._stamp("claw",spring+Vector2(d*(6+hit*4),5),coat,d>0,run*d*0.3)
		"morel":
			art._shadow(8,3)
			spring.y -= 12+1.4*sway
			art._stamp("moss_bloom",spring+Vector2(1,-9+0.5*pulse),Color("e69755"),mirror,art._joint(0.21*sway))
			art._glow(spring,Color("55ffef"),31+8*tell,0.42)
			for d in [-1,1]:
				art._stamp("sporecap",spring+Vector2(d*8,5+run*d*2-tell*6),Color("418ca2"),d<0,d*0.21,art.AUTO,Vector2(0.75,0.71))
				var f := fposmod(t*1.1+d*0.28,1)
				art._dot(spring+Vector2(d*(8+cos(t*4)*2),-f*12),2,2,Color("75f8db",1-f))
			angle += sway*0.1
		"coalbug":
			art._shadow(6,2)
			spring.y -= 7
			for d in [-1,1]:
				art._stamp("slag_spike",spring+Vector2(d*4,-3-2*tell),coat,d<0,art._joint(0.52+0.25*run-tell*0.67))
			for d in [-1,1]:
				art._stamp("claw",spring+Vector2(d*(6+run),3),coat,d>0,d*run*0.46)
			if tell>0.18: art._stamp("cinder",spring+Vector2(0,-5-tell*3),coat,mirror,sway*0.32)
		"slagback":
			art._shadow(11,3)
			spring.y -= 10
			for d in [-1,1]:
				art._stamp("slag_spike",spring+Vector2(d*7,-6+2*pulse),coat,d<0,art._joint(0.4+tell*0.31))
			art._stamp("cinder",spring+Vector2(0,-8-tell*4),coat,mirror,0,art.AUTO,Vector2(1.33,1.0+pulse*0.24))
			for d in [-1,1]:
				var pt := spring+Vector2(d*9,6-d*run*2)
				art._stamp("claw",pt,coat,d>0,run*d*0.22+0.19,art.AUTO,Vector2(1.55,1.6))
				art._stamp("paw",spring+Vector2(d*4,7+d*run),coat,d<0,-d*run*0.35)
		"flue":
			art._shadow(7,2)
			spring.y -= 9+1.6*sway
			for d in [-1,1]:
				art._stamp("pump",spring+Vector2(d*7,-3+run*d),coat,d<0,art._joint(0.3+0.28*tell))
			art._motes(spring,t*1.33,Color("ff9845"),9,20,3)
			for d in [-1,1]:
				var h := 9+sin(t*12+d)*1.6+tell*3
				art._stamp("cinder",spring+Vector2(d*3,-h),coat,d<0,sway*0.26)
				art._stamp("foot",spring+Vector2(d*3,7+run*d),coat,d<0,run*d*0.42)
		"shardling":
			art._shadow(5,2)
			spring.y -= 14+sway*2+2*tell
			art._stamp("night_scale",spring+Vector2(0,6+1.5*pulse),Color("71a6fe"),mirror)
			for d in [-1,1]:
				art._stamp("facet",spring+Vector2(d*4,0),coat,d<0,art._joint(sin(t*17)*0.79+0.2-tell*0.66+hit*0.7),Vector2(0,6),Vector2(1.48,1.37))
		"geode":
			art._shadow(10,3)
			spring.y -= 10+sway
			for d in [-1,1]:
				art._stamp("facet",spring+Vector2(d*6,-6-3*tell),coat,d<0,art._joint(-0.38+pulse*0.28),art.AUTO,Vector2(1.46,1.51))
			for d in [-1,1]:
				var pt := spring+Vector2(d*(11+2*tell),5+d*run*3-4*tell)
				art._stamp("scale",pt,coat,d<0,sway*0.18+d*0.32)
			angle = run*0.18
		"echo":
			art._shadow(6,2)
			spring.y -= 13+sway*3
			art._stamp("shroud",spring+Vector2(-7*side,7-pulse*2),coat,mirror,art._joint(sway*0.35))
			art._stamp("echo",spring+Vector2(-(5+5*tell)*side,2*run),Color("7356a3"),mirror,-0.13)
			for d in [-1,1]:
				art._stamp("drop",spring+Vector2(d*8,sin(t*7+d)*4),coat,d<0,sway*0.4)
		"oracle":
			art._shadow(7,2)
			spring.y -= 15+sway*2+tell*3
			art._stamp("seer_sigil",spring+Vector2(0,-11+0.65*pulse),coat,mirror)
			art._glow(spring,Color("e18bff"),34+tell*8,0.58)
			for i in 3:
				var a := t*2.6+i*TAU/3
				var pt := spring+Vector2.from_angle(a)*(11+tell*4)
				art._stamp("facet",pt,coat,false,art._joint(a+1.12),art.AUTO,Vector2(0.78,0.78))
	art._stamp(kind,spring,coat,mirror,angle,art.AUTO,squeeze)
	match kind:
		"gargoyle":
			art._stamp("clasp",spring+Vector2(0,5),coat,mirror,0,art.AUTO,Vector2(0.73,0.73))
		"bogjaw":
			if hit>0.1:
				art._thread(spring+Vector2(0,3),spring+Vector2(side*16*hit,6),Color("ff7176"),2)
		"echo":
			art._stamp("specter",spring+Vector2(side,-2),coat,mirror)
		"oracle":
			art._dot(spring+Vector2(side,0),1,3,art.LINE)
		"geode":
			art._glow(spring,Color("87fbff"),18+8*tell,0.55+0.12*pulse)
		"slagback":
			for d in [-1,1]:
				art._stamp("jaw_tusk",spring+Vector2(d*6,6),coat,d<0,art._joint(0.36*tell-hit*0.56))

static func _quadruped(art,kind:String,coat:Color,mirror:bool,t:float,run:float,tell:float,hit:float,spring:Vector2) -> void:
	var side := -1 if mirror else 1
	var bony := kind=="marrow"
	var fire := kind=="ashhound"
	var skull := "skullhound" if bony else ("emberfang" if fire else "snowcat")
	var waist := spring+Vector2(-2*side,-8)
	art._shadow(10,3)
	art._stamp("bone" if bony else ("cinder" if fire else "tail"),waist+Vector2(-7*side,-2+1.3*sin(t*8)),coat,mirror,-0.45+run*0.38)
	for d in [-1,1]:
		var stride:float = d*run
		var foot := spring+Vector2((d*5+stride*2)*side,-3-absf(run-d)*0.68)
		if bony:
			art._stamp("bone",foot,coat,mirror,stride*0.55)
		else:
			var far := spring+Vector2((d*4-stride*2)*side,-3-absf(run+d))
			art._stamp("paw",far,coat.darkened(0.35),mirror,-stride*0.49,art.AUTO,Vector2(0.87,1.6))
			art._stamp("paw",foot,coat,mirror,stride*0.55,art.AUTO,Vector2(1,1.8))
	art._stamp(kind,waist,coat,mirror,run*0.13)
	if bony:
		art._stamp("bonecrown",waist+Vector2(-3*side,-4+run),coat,mirror)
		art._stamp("jaw_tusk",spring+Vector2(side*8,-5),coat,mirror,art._joint(tell*0.41-hit*0.45))
	elif fire:
		art._stamp("ember_ear",waist+Vector2(-7*side,-5+run),coat,mirror)
		art._motes(waist,t,Color("ff8b55"),9,17,3)
	else:
		art._stamp("sable",waist+Vector2(3*side,-4+run),coat,mirror,art._joint(0.18*run))
		art._stamp("ruff",waist+Vector2(6*side,0),Color("d1eded"),mirror)
	if fire: art._stamp("cinder",waist+Vector2(-side,-5-2*tell),coat,mirror,run*0.24)
	var neck := spring+Vector2(side*(6+3*hit),-10-tell*2+1.2*run)
	art._stamp(skull,neck,coat,mirror,-0.28*tell+0.35*hit+run*0.1)
