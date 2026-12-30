extends RefCounted

# Health, speed, damage, vulnerability, resistance. One set of rules for all hits.
const FOES = {
	"hare":[10,83,0,"",""], "mite":[19,56,6,"slash","lightning"],
	"slime":[32,36,9,"frost","blunt"],"wolf":[42,73,10,"pierce","frost"],
	"beetle":[49,46,10,"blunt","slash"],"wisp":[24,48,7,"lightning","pierce"],
	"bat":[16,78,6,"fire","blunt"],"shade":[36,61,9,"fire","slash"],
	"imp":[35,52,9,"frost","fire"],
	"isolation":[370,39,15,"lightning","frost"],"failure":[445,37,16,"blunt","pierce"],
	"loss":[345,54,14,"fire","lightning"],"judgment":[400,48,17,"frost","fire"],
	"unknown":[390,43,14,"pierce","blunt"],"fear":[1250,60,21,"slash","fire"]
}
const PACKS = [["mite","wolf","slime","beetle"],["bat","shade","beetle","mite"],["slime","wisp","mite","bat"],["imp","beetle","bat","wolf"],["wisp","shade","wolf","slime"]]
const WEAPONS = {
	"sword":["slash",0.34,49,1.08,90],"axe":["chop",0.48,53,1.47,124],
	"hammer":["hammer",0.62,43,1.14,210],"spear":["thrust",0.36,77,0.42,90],
	"bow":["bow",0.36,320,0,70],"crossbow":["crossbow",0.62,440,0,145],
	"gun":["gun",0.81,585,0,200],"staff":["cast",0.43,270,0,58],
	"blade":["slash",0.38,54,1.2,82]}
const DELAYS = {"dash":1.08,"sweep":2.7,"slam":3.3,"nova":6.5,"whirl":5.0,"blink":4.2}
const LENGTHS = {"dash":0.165,"sweep":0.32,"slam":0.45,"nova":0.4,"whirl":0.62,"blink":0.24}
const COLORS = {"slash":Color("f9e7bd"),"pierce":Color("ffd985"),"blunt":Color("ffb96f"),"fire":Color("ff7846"),"frost":Color("81eaff"),"lightning":Color("d5a2ff")}
const RANGED = ["bow","crossbow","gun","staff"]
var whirl_hits = 0
var queued = ""
var buffer = 0.0

func populate(g):
	queued = ""
	var i = 0
	for center in g.world.spawns:
		var count = g.rng.randi_range(4,7) if g.below else g.rng.randi_range(3,5)
		var group = PACKS[g.region]
		for j in count:
			var p = center + Vector2.from_angle(j*2.4)*g.rng.randf_range(9,37)
			if g.world.blocked(p,6) or p.distance_to(g.pos)<111:
				p = center
			var kind = group[g.rng.randi_range(0,3)] if j<2 else group[i%4]
			if j>1 and kind in ["wisp","imp"]:
				kind = "mite"
			spawn(g,kind,p)
		if not g.below:
			spawn(g,"hare",center+Vector2(8,0))
		i += 1
	if g.below:
		g.boss = spawn(g,g.ASPECTS[g.region],g.world.arena)

func spawn(g,kind,p):
	var data = FOES[kind]
	var boss = kind in g.ASPECTS
	var health = data[0]*(1+g.keys.size()*(0.22 if boss else 0.17))
	if kind=="fear":
		health = data[0]*1.55
	var e = {"kind":kind,"pos":p,"hp":health,"max":health,"boss":boss,"active":false,
		"dir":Vector2.DOWN,"v":Vector2.ZERO,"walk":false,"cool":0.45,"wind":0.0,
		"duration":0.0,"recover":0.0,"flash":0.0,"target":p,"step":0,"freeze":0.0,
		"burn":0.0,"stagger":0.0,"bunch":0.0,"shock":0.0,"phase":g.rng.randf()*TAU,
		"r":15 if boss else 6,"attack":"","reach":0.0}
	g.enemies.append(e)
	return e

func begin(g,id):
	if g.cooldown.get(id,0)>0:
		return
	if id in ["blink","nova","whirl"] and not g.kit.ranks.get(id,0):
		g.say("Learn "+id.capitalize()+" at camp  ·  C",g.GOLD)
		return
	if g.action!="" and id!="dash":
		if id!="attack":
			queued = id
			buffer = 0.32
		return
	g.look = g.aim
	g.act_time = 0
	g.struck = false
	queued = ""
	if id=="attack":
		var weapon = WEAPONS[g.kit.gear.weapon.kind]
		g.action = weapon[0]
		g.cooldown.attack = weapon[1]/g.stats.haste
		g.act_len = g.cooldown.attack*0.92
	else:
		g.action = id
		g.act_len = LENGTHS[id]
		g.cooldown[id] = DELAYS[id]*(g.stats.dash if id=="dash" else 1.0)
		if id=="dash":
			if g.motion.length()>0:
				g.look = g.motion
			g.invulnerable = maxf(g.invulnerable,0.245)
			g.sound.play("dash")
			g.drift = Vector2.ZERO
		if id=="whirl":
			whirl_hits = 0

func tick(g,dt):
	buffer -= dt
	if g.action!="":
		g.act_time += dt
		var fraction = g.act_time/g.act_len
		if g.action=="whirl":
			if whirl_hits<3 and fraction>0.08+whirl_hits*0.31:
				strike(g)
				whirl_hits += 1
		elif g.action!="dash" and not g.struck and fraction>contact(g.action):
			g.struck = true
			strike(g)
		if fraction>=1:
			g.action = ""
			if queued!="" and buffer>0:
				begin(g,queued)
	if g.mode!="play":
		return
	update_shots(g,dt)
	if g.mode!="play":
		return
	var awake = []
	for e in g.enemies:
		if e.hp<=0:
			continue
		if e.pos.distance_squared_to(g.pos)<345*345 or e.boss or e.burn>0:
			enemy(g,e,dt,awake)
			if e.active: awake.append(e)
		if g.mode!="play": return
	g.enemies = g.enemies.filter(func(e): return e.hp>0)

func contact(id):
	match id:
		"slam","hammer","bow","cast": return 0.49
		"gun","crossbow","blink": return 0.28
	return 0.37

func strike(g):
	var item = g.kit.gear.weapon
	var spec = WEAPONS[item.kind]
	var power = g.stats.power
	var point = g.pos+g.look*33
	match g.action:
		"sweep":
			area(g,g.pos,74,2.05,8*power,"slash",0,"sweep")
			g.fx.arc(g.pos,g.look,70,2.15,g.MINT)
			g.sound.play("swing")
		"slam":
			area(g,g.pos,85,0.86,49*power,"blunt",275,"slam")
			g.fx.impact(point+g.look*8,35,g.GOLD)
			g.fx.arc(g.pos,g.look,77,0.85,g.GOLD)
			impact(g,4)
		"nova":
			area(g,g.pos,90,PI,23*power,"frost",52,"nova")
			g.fx.ring(g.pos,89,COLORS.frost)
			for i in 16:
				g.fx.burst(g.pos+Vector2.from_angle(i*TAU/16)*68,COLORS.frost,3,44)
			g.sound.play("spell")
		"whirl":
			area(g,g.pos,62,PI,item.damage*power*0.74,item.element,36,"whirl")
			g.fx.arc(g.pos,Vector2.from_angle(whirl_hits*TAU/3),60,PI,COLORS[item.element])
			g.sound.play("swing")
		"blink":
			var old = g.pos
			for i in 20:
				g.pos = g.walk(g.pos,g.look*5,6,false)
			g.fx.bolt(old,g.pos)
			g.invulnerable = maxf(g.invulnerable,0.32)
			area(g,g.pos,59,PI,32*power,"lightning",100,"blink")
			g.fx.ring(g.pos,58,COLORS.lightning)
			g.sound.play("spell")
		_:
			var color = COLORS[item.element]
			if item.kind in RANGED:
				var count = 3 if item.kind=="gun" else 1
				for i in count:
					var dir = g.look.rotated((i-(count-1)*0.5)*0.15)
					shoot(g,g.pos+dir*9,dir*spec[2],power*item.damage*(0.51 if count==3 else 1.0),item.element,item.kind)
				g.sound.play(item.kind if item.kind!="staff" else "spell")
				if item.kind=="gun":
					g.drift = -g.look*133
					g.shake = 2.6
					g.fx.burst(g.pos+g.look*16-Vector2(0,9),Color("ffce7a"),14,72)
			else:
				area(g,g.pos,spec[2],spec[3],item.damage*power,item.element,spec[4],"attack")
				match item.kind:
					"spear":
						g.fx.line_fx(g.pos,g.pos+g.look*76,color)
						g.drift = g.look*70
					"hammer":
						g.fx.impact(point,24,color)
						area(g,point,26,PI,item.damage*power*0.32,"blunt",140,"shockwave")
						impact(g,2.4)
					_:
						g.fx.arc(g.pos,g.look,spec[2],spec[3],color)
						if item.kind=="blade": g.fx.elemental(point,item.element,color)
				if item.kind!="hammer":
					g.sound.play("axe" if item.kind=="axe" else "swing")

func impact(g,amount):
	g.sound.play("smash")
	g.shake = amount
	g.stun = 0.036

func area(g,origin,radius,half_angle,damage,element,force,move):
	for e in g.enemies:
		if e.hp<=0 or e.kind=="hare": continue
		var v = e.pos-origin
		if v.length()>radius+e.r or (v.length()>12 and absf(g.look.angle_to(v))>half_angle+0.08): continue
		if move=="sweep":
			e.bunch = 1.35
			e.stagger = 0.78 if not e.boss else 0.22
			e.v = (g.pos+g.look.rotated(0.18)*38-e.pos)*(3.1 if e.boss else 9.5)
		hit(g,e,damage,element,v.normalized()*force,move)
	for p in g.nearby:
		var v = p.pos-origin
		if p.hp>0 and v.length()<=radius+p.r and (v.length()<p.r or absf(g.look.angle_to(v))<=half_angle+0.25):
			break_prop(g,p,damage)

func break_prop(g,p,damage):
	if p.hp<=0: return
	p.hp -= damage*1.44
	var color = Color("e6ae62") if p.kind in ["tree","crate","barrel","house","bush","post"] else Color("c5b5b9")
	g.fx.burst(p.pos-Vector2(0,7),color,6 if p.hp>0 else 18,64)
	if p.hp>0:
		g.sound.play("hit")
		return
	g.sound.play("break")
	g.shake = maxf(g.shake,1.5)
	g.fx.impact(p.pos,p.r+5,color)
	var large = p.kind in ["house","crypt","cave","vault","chasm","monument"]
	var roll = g.rng.randf()
	if large or roll<0.20:
		loot(g,p.pos,large)
	elif roll<0.45:
		heal(g,8)
	else:
		g.kit.parts += 1
		g.fx.tag(p.pos,"+1 part",g.GOLD)

func loot(g,p,rare):
	g.drops.append({"pos":p,"item":g.kit.loot(g.rng,g.keys.size(),rare)})

func heal(g,n):
	if g.hp<g.stats.hp:
		g.hp = minf(g.stats.hp,g.hp+n)
		g.fx.tag(g.pos-Vector2(0,13),"+%d"%n,g.MINT)

func hit(g,e,damage,element,push,move):
	if e.hp<=0: return
	var data = FOES[e.kind]
	var multiplier = 1.55 if element==data[3] else (0.62 if element==data[4] else 1.0)
	var label = ""
	var color = COLORS[element]
	if e.bunch>0 and move=="slam":
		multiplier *= 1.8
		e.bunch = 0
		label = "Crush"
	if e.freeze>0 and (element=="blunt" or move=="whirl"):
		multiplier *= 2.0
		e.freeze = 0
		label = "Shatter"
	if (element=="frost" and e.burn>0) or (element=="fire" and e.freeze>0):
		multiplier *= 1.9
		label = "Steam"
		e.burn = 0
		e.freeze = 0
	if e.shock>0 and element=="pierce":
		multiplier *= 1.7
		e.shock = 0
		label = "Surge"
	if element=="fire":
		e.burn = 2.45
	elif element=="frost":
		e.freeze = 1.9 if move=="nova" else 0.68
		if e.boss: e.freeze *= 0.25
	elif element=="lightning":
		e.shock = 2.5
		if move!="chain":
			var count = 0
			for victim in g.enemies:
				if victim.hp<=0 or victim==e or victim.kind=="hare" or victim.pos.distance_to(e.pos)>66: continue
				g.fx.bolt(e.pos,victim.pos)
				hit(g,victim,damage*0.48,"lightning",Vector2.ZERO,"chain")
				count += 1
				if count>=2: break
	var crit = g.rng.randf()<g.stats.crit
	var dealt = maxi(1,roundi(damage*multiplier*(1.65 if crit else 1.0)))
	e.hp -= dealt
	e.flash = 0.115
	e.v += push*(0.23 if e.boss else 1.0)
	if e.boss and not e.active:
		g.sound.theme("dread")
		g.chapter = 0
	e.active = true
	if not e.boss and (move=="sweep" or push.length()>=120):
		e.wind = 0
		e.stagger = maxf(e.stagger,0.2)
	if label!="": color = g.MINT
	elif crit or multiplier>1.0: color = g.GOLD
	elif multiplier<1.0: color = Color("9c9cae")
	var prefix = label+" " if label!="" else ""
	g.fx.tag(e.pos-Vector2(0,e.r*2),prefix+str(dealt)+("!" if crit else ""),color)
	g.fx.burst(e.pos-Vector2(0,e.r),color,5,50)
	g.sound.play("hit")
	if move in ["attack","slam","sweep","whirl"]:
		g.stun = maxf(g.stun,0.022)
		g.shake = maxf(g.shake,1.1)
	if e.hp<=0:
		kill(g,e)

func kill(g,e):
	g.kills += 1
	g.combo = g.combo+1 if g.combo_time>0 else 1
	g.combo_time = 2.8
	g.fx.burst(e.pos,Color("c387fb"),15,62)
	if e.boss:
		if e.kind=="fear":
			g.finish(true)
			return
		g.keys.append(g.region)
		g.kit.xp += 220
		g.kit.parts += 6
		g.boss = {}
		loot(g,e.pos,true)
		g.shots.clear()
		g.hp = g.stats.hp
		g.sound.play("key")
		g.sound.theme("drift")
		g.memory = 5.5
		g.chapter = 0
		g.note_life = 0
		g.save_game()
		return
	g.kit.xp += 15
	if g.rng.randf()<0.105: loot(g,e.pos,false)
	if g.rng.randf()<0.19: heal(g,7)

func harm(g,damage,dir):
	if g.invulnerable>0 or g.mode!="play": return
	var lost = maxi(1,roundi(damage*(1.0-g.stats.armor)))
	g.hp -= lost
	g.fx.tag(g.pos-Vector2(0,21),"−"+str(lost),g.RED)
	g.invulnerable = 0.53
	g.shake = 3.0
	g.pain = 0.84
	g.drift += dir*85
	g.sound.play("hurt")
	if g.hp<=0:
		g.finish(false)

func shoot(g,p,velocity,amount,element,kind,hostile=false):
	g.shots.append({"pos":p,"v":velocity,"damage":amount,"element":element,"kind":kind,"hostile":hostile,"life":2.9 if hostile else (0.38 if kind=="gun" else 1.04),"pierced":[]})

func update_shots(g,dt):
	for s in g.shots:
		s.life -= dt
		var n = maxi(1,ceili(s.v.length()*dt/5.0))
		for j in n:
			if s.life<=0: break
			s.pos += s.v*dt/n
			if g.world.blocked(s.pos,1):
				s.life = 0
				break
			if s.hostile:
				if s.pos.distance_to(g.pos)<10:
					harm(g,s.damage,s.v.normalized())
					s.life = 0
				continue
			for p in g.nearby:
				if p.hp>0 and p.pos.distance_to(s.pos)<p.r+2:
					break_prop(g,p,s.damage)
					s.life = 0
					break
			if s.life<=0: break
			for e in g.enemies:
				if e.hp<=0 or e.kind=="hare" or e.pos.distance_to(s.pos)>e.r+5 or e.phase in s.pierced: continue
				var spec = WEAPONS[s.kind]
				if s.kind=="staff":
					area(g,s.pos,31,PI,s.damage,s.element,54,"cast")
					g.fx.ring(s.pos,31,COLORS[s.element])
					g.fx.elemental(s.pos,s.element,COLORS[s.element])
				else:
					hit(g,e,s.damage,s.element,s.v.normalized()*spec[4],"shot")
				s.pierced.append(e.phase)
				if s.kind!="crossbow" or s.pierced.size()>=4: s.life = 0
				break
	g.shots = g.shots.filter(func(s): return s.life>0)

func enemy(g,e,dt,awake):
	var delta = g.pos-e.pos
	var dist = delta.length()
	var dir = delta.normalized()
	var data = FOES[e.kind]
	e.walk = false
	if e.kind=="hare":
		e.dir = -dir if dist<88 else Vector2.from_angle(g.t*0.6+e.phase)
		e.walk = dist<88 or sin(g.t*2+e.phase)>0.72
		if e.walk: e.pos = g.walk(e.pos,e.dir*dt*(data[1] if dist<88 else 16),4)
		return
	if not e.active and dist<(179 if e.boss else 148):
		e.active = true
		if e.boss:
			g.sound.theme("dread")
			g.chapter = 0
	if not e.active: return
	if e.kind=="fear" and e.hp<e.max*0.5 and not e.get("enraged",false):
		e.enraged = true
		g.say("Fear closes in. Dash through the red.",g.RED)
		g.sound.play("fall")
		g.fx.ring(e.pos,91,g.RED)
		for i in 6:
			var v = g.pos+Vector2.from_angle(i*TAU/6)*83
			if not g.world.blocked(v,7):
				spawn(g,"shade",v)
				g.fx.ring(v,19,g.RED)
	if e.burn>0 and int(e.burn*3)!=int((e.burn-dt)*3):
		e.hp -= 3
		g.fx.burst(e.pos, COLORS.fire,3,32)
		if e.hp<=0:
			kill(g,e)
			return
	for timer in ["flash","stagger","freeze","bunch","burn","shock","cool","recover"]:
		e[timer] -= dt
	if e.v.length()>1:
		e.pos = g.walk(e.pos,e.v*dt,e.r,false)
		e.v *= exp(-dt*10)
	if e.stagger>0 or e.freeze>0: return
	if e.wind>0:
		e.wind -= dt
		if e.wind<=0:
			unleash(g,e)
		return
	if e.recover>0: return
	e.dir = dir
	var speed = data[1]*(1.0+g.keys.size()*0.04)
	var ranged = e.kind in ["imp","wisp"]
	var reach = 135 if ranged else (126 if e.boss else 18)
	if e.kind=="wolf" and e.step%2==0: reach = 85
	if e.kind=="shade" and e.step%3==0: reach = 109
	if e.kind=="bat" and dist>38:
		dir = dir.rotated(sin(g.t*6+e.phase)*0.67)
		speed *= 1.19
	if dist<=reach and e.cool<=0:
		telegraph(g,e)
		return
	var push = Vector2.ZERO
	for other in awake:
		var offset = e.pos-other.pos
		if offset.length_squared()<pow(e.r+other.r+2,2):
			push += offset.normalized()*0.76
	if not ranged and dist<e.r+7: dir = Vector2.ZERO
	if ranged and dist<102: dir *= -0.42 if dist<71 else 0.0
	var step = (dir+push).limit_length()*speed*dt
	var next = g.walk(e.pos,step,e.r,false)
	if next.distance_squared_to(e.pos)<step.length_squared()*0.2 and dist>22:
		var side = 1 if sin(e.phase)>0 else -1
		next = g.walk(e.pos,step.rotated(1.48*side),e.r,false)
	e.walk = next.distance_squared_to(e.pos)>0.005
	e.pos = next

func telegraph(g,e):
	e.step += 1
	e.target = g.pos
	e.duration = 0.33
	e.attack = "bite"
	e.reach = 24
	if e.kind=="wolf" and e.step%2==1:
		e.duration = 0.45
		e.attack = "pounce"
		e.target += e.dir*7
	elif e.kind=="shade" and e.step%3==1:
		e.duration = 0.53
		e.attack = "vanish"
		e.reach = 19
		var behind = g.pos+e.dir*12
		if not g.world.blocked(behind,6): e.target = behind
	elif e.kind in ["wisp","imp"]:
		e.duration = 0.56
		e.attack = "spit"
	if e.boss:
		var patterns = {
			"isolation":["bind","ring","call"], "failure":["quake","rush","quake"],
			"loss":["fan","call","ring"], "judgment":["rush","quake","fan"],
			"unknown":["ring","bind","fan","call"],"fear":["rush","fan","call","bind","quake","ring"]}
		var list = patterns[e.kind]
		e.attack = list[(e.step-1)%list.size()]
		e.duration = 0.74 if e.kind!="fear" else 0.59
		e.reach = 52 if e.attack=="quake" else 39
		if e.attack=="rush":
			e.target += e.dir*20
		if e.attack=="quake" and e.pos.distance_to(e.target)>55:
			e.attack = "rush"
	e.wind = e.duration

func unleash(g,e):
	var damage = FOES[e.kind][2]*(1+0.12*g.keys.size())
	var from = e.pos
	var red = g.RED
	e.recover = 0.18
	e.cool = 1.5 if e.kind in ["wisp","imp"] else 0.93
	if e.boss:
		e.cool = 0.82 if e.kind!="fear" else (0.44 if e.hp<e.max/2 else 0.62)
		e.recover = 0.33
		g.sound.play("axe")
	match e.attack:
		"bite","quake":
			if g.pos.distance_to(from)<=e.reach:
				harm(g,damage,e.dir)
			if e.attack=="quake":
				g.fx.impact(from,e.reach,red)
				g.shake = 3.4
			else: g.fx.arc(from,e.dir,19,1.0,red)
		"vanish":
			g.fx.burst(from,Color("9468eb"),11,48)
			if not g.world.blocked(e.target,6):
				e.pos = e.target
			g.fx.ring(e.pos,e.reach,red)
			if g.pos.distance_to(e.pos)<e.reach: harm(g,damage,e.dir)
		"rush","pounce":
			var offset = e.target-from
			for i in 22:
				e.pos = g.walk(e.pos,offset/22,e.r,false)
				if g.pos.distance_to(e.pos)<(23 if e.boss else 13):
					harm(g,damage,e.dir)
			g.fx.line_fx(from,e.pos,red)
			if e.boss: g.fx.impact(e.pos,22,red)
			else: g.fx.burst(e.pos,Color("e4d3b5"),7,38)
		"bind":
			g.fx.ring(e.target,e.reach,red)
			if g.pos.distance_to(e.target)<e.reach:
				harm(g,damage,e.dir)
				g.drift = -e.dir*165
		"call":
			for i in (5 if e.kind=="fear" else 3):
				var p = from+Vector2.from_angle(i*2.4)*36
				if not g.world.blocked(p,6):
					spawn(g,"bat" if e.kind=="loss" else "mite",p)
					g.fx.ring(p,16,red)
		_:
			var n = 14 if e.attack=="ring" else (5 if e.attack=="fan" else 1)
			for i in n:
				var angle = (i-(n-1)*0.5)*(TAU/n if e.attack=="ring" else 0.28)
				shoot(g,from,e.dir.rotated(angle)*(109 if n>1 else 135),damage*0.78,"fire","orb",true)
