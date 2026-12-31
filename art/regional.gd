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
		"...h..h",
		"..fg.hi",
		"..ghihi",
		".fghhgg",
		"..34433",
		".455445",
		"e354433",
		".334nni",
		"..34wki",
		".43453n",
		".e33344",
		"..24332",
		".3.342.",
		"...22.."],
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
		"...4x5",
		"..4565",
		".45444",
		"45345v",
		"443344",
		".31111",
		"..nxxn",
		"..2uv3",
		"...22."],
	"bogjaw":[
		"...3453..",
		"..356554.",
		"..35ini43",
		"..34iii34",
		".34544345",
		"345555554",
		"334344333",
		".34nnnnfn",
		".3wqghhgg",
		"..2445544",
		"..2334555",
		"...223333"],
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
		"..g.34",
		".ghg45",
		".354gh",
		"3543hi",
		"4432gh",
		"32221g",
		".2ninn",
		".1nihh",
		"..q2nn",
		"..w..."],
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
		"....u5",
		".5..56",
		".54355",
		".35544",
		"..3445",
		"u.2nnn",
		".u3nnx",
		"..23nv",
		"...324",
		"....24",
		".....2"],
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
		"..b..",
		".cdb.",
		".cbc.",
		"cdcbc",
		"ababa",
		"..d.."]
}

static func draw(art,kind:String,mirror:bool,t:float,run:float,tell:float,hit:float) -> void:
	var coat:Color = COATS[kind]
	var side := -1 if mirror else 1
	var sway := sin(t*4.1)
	var spring := Vector2((3*hit-2*tell)*side,1.6*tell-2*hit-1.3*absf(run))
	var squeeze := Vector2(1+0.19*tell,1-0.12*tell)
	var angle := run*0.09
	match kind:
		"marrow","lynx","ashhound":
			_quadruped(art,kind,coat,mirror,t,run,tell,hit,spring)
			return
		"thistle":
			art._shadow(6,2)
			spring.y -= 9+sway
			for d in [-1,1]:
				art._stamp("sprig",spring+Vector2(d*3,5),coat,d<0,sway*0.24+tell*0.83-hit*0.7,Vector2(0,5))
				art._stamp("foot",spring+Vector2(d*3,7+d*run),coat,d<0,run*d*0.25)
		"gargoyle":
			art._shadow(9,3)
			spring.y -= 10+tell*9
			for d in [-1,1]:
				art._stamp("wing",spring+Vector2(d*5,-1),coat,d<0,0.76+run*0.25-tell*1.3+hit*0.51,Vector2(0,7))
				art._stamp("paw",spring+Vector2(d*(4+run),8),coat,d<0,d*run*0.36)
		"chorister":
			art._shadow(7,2)
			spring.y -= 13+sin(t*5)*2+tell*3
			angle += sway*0.09
			for d in [-1,1]:
				var wrist := spring+Vector2(d*(8+2*hit),3+sway*d*2-9*tell)
				art._stamp("chime",wrist,coat,d<0,sin(t*9+d)*0.48+tell)
		"sporecap":
			art._shadow(5,2)
			spring.y -= 6+maxf(0,run)*4.5
			for d in [-1,1]:
				art._stamp("bunny_foot",spring+Vector2(d*2,5+d*run),coat,d<0,d*run*0.42)
			var f := fposmod(t*1.5,1.0)
			art._dot(spring+Vector2(sway*3,-4-7*f),1,2,Color("8affbd",1-f))
		"bogjaw":
			art._shadow(10,3)
			spring.y -= 7+maxf(0,-run)*4
			for d in [-1,1]:
				art._stamp("paw",spring+Vector2(d*(8+run*3),2),coat,d<0,run*0.42+0.53,art.AUTO,Vector2(1.53,1.45))
				art._stamp("bunny_foot",spring+Vector2(d*5,6),coat,d<0,-0.06)
			squeeze.y += 0.23*tell
		"mireling":
			art._shadow(7,2)
			spring.y -= 8+tell*4
			for d in [-1,1]:
				art._stamp("reed",spring+Vector2(d*3,1+d*run),coat,d>0,-0.17+sway*0.36+hit*0.42,Vector2(4,5))
				art._stamp("claw",spring+Vector2(d*(6+hit*4),5),coat,d>0,run*d*0.3)
		"morel":
			art._shadow(8,3)
			spring.y -= 11+1.4*sway
			for d in [-1,1]:
				art._stamp("sporecap",spring+Vector2(d*8,5+run*d*2-tell*6),Color("418ca2"),d<0,d*0.21,art.AUTO,Vector2(0.75,0.71))
				var f := fposmod(t*1.1+d*0.28,1)
				art._dot(spring+Vector2(d*(8+cos(t*4)*2),-f*12),2,2,Color("75f8db",1-f))
			angle += sway*0.1
		"coalbug":
			art._shadow(6,2)
			spring.y -= 6
			for d in [-1,1]:
				art._stamp("claw",spring+Vector2(d*(6+run),3),coat,d>0,d*run*0.46)
			if tell>0.18: art._stamp("cinder",spring+Vector2(0,-5-tell*3),coat,mirror,sway*0.32)
		"slagback":
			art._shadow(11,3)
			spring.y -= 9
			for d in [-1,1]:
				var pt := spring+Vector2(d*9,6-d*run*2)
				art._stamp("claw",pt,coat,d>0,run*d*0.22+0.19,art.AUTO,Vector2(1.55,1.6))
				art._stamp("paw",spring+Vector2(d*4,7+d*run),coat,d<0,-d*run*0.35)
		"flue":
			art._shadow(7,2)
			spring.y -= 8+1.6*sway
			for d in [-1,1]:
				var h := 9+sin(t*12+d)*1.6+tell*3
				art._stamp("cinder",spring+Vector2(d*3,-h),coat,d<0,sway*0.26)
				art._stamp("foot",spring+Vector2(d*3,7+run*d),coat,d<0,run*d*0.42)
		"shardling":
			art._shadow(5,2)
			spring.y -= 13+sway*2
			for d in [-1,1]:
				art._stamp("facet",spring+Vector2(d*4,0),coat,d<0,sin(t*17)*0.64+0.2-tell*0.66,Vector2(0,6))
		"geode":
			art._shadow(10,3)
			spring.y -= 10+sway
			for d in [-1,1]:
				var pt := spring+Vector2(d*(9+2*tell),5+d*run*3-4*tell)
				art._stamp("scale",pt,coat,d<0,sway*0.18+d*0.32)
			angle = run*0.18
		"echo":
			art._shadow(6,2)
			spring.y -= 13+sway*3
			art._stamp("echo",spring+Vector2(-(4+3*tell)*side,2*run),Color("7356a3"),mirror,-0.13)
			for d in [-1,1]:
				art._stamp("drop",spring+Vector2(d*8,sin(t*7+d)*4),coat,d<0,sway*0.4)
		"oracle":
			art._shadow(7,2)
			spring.y -= 15+sway*2+tell*3
			for i in 3:
				var a := t*2.6+i*TAU/3
				var pt := spring+Vector2.from_angle(a)*(11+tell*4)
				art._stamp("facet",pt,coat,false,a+1.12,art.AUTO,Vector2(0.78,0.78))
	art._stamp(kind,spring,coat,mirror,angle,art.AUTO,squeeze)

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
	if fire: art._stamp("cinder",waist+Vector2(-side,-5-2*tell),coat,mirror,run*0.24)
	var neck := spring+Vector2(side*(6+3*hit),-10-tell*2+1.2*run)
	art._stamp(skull,neck,coat,mirror,-0.28*tell+0.35*hit+run*0.1)
