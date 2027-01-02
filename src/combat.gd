extends RefCounted

# Two lair guardians per biome. Their order is shared with the world generator.
const SPIRITS = ["briar stag","thorn widow","gilt knight","bell warden","moss queen",
	"lantern eel","cinder ram","forge heart","prism owl","glass serpent"]

# Health, speed, damage, vulnerability, resistance. One set of rules for all hits.
const Assist = preload("res://src/aim_assist.gd")
const Bestiary = preload("res://src/bestiary.gd")
var FOES = {
	"hare":[10,83,0,"",""], "mite":[32,74,9,"slash","lightning"],
	"slime":[54,47,12,"frost","blunt"],"wolf":[63,86,15,"pierce","frost"],
	"beetle":[79,56,17,"blunt","slash"],"wisp":[42,58,12,"lightning","pierce"],
	"bat":[31,91,9,"fire","blunt"],"shade":[59,75,14,"fire","slash"],
	"imp":[52,62,13,"frost","fire"],
	"briar stag":[395,77,19,"fire","blunt"],"thorn widow":[338,73,18,"slash","pierce"],
	"gilt knight":[452,56,22,"blunt","slash"],"bell warden":[389,52,20,"lightning","blunt"],
	"moss queen":[430,48,19,"fire","lightning"],"lantern eel":[336,88,17,"pierce","lightning"],
	"cinder ram":[441,74,22,"frost","fire"],"forge heart":[408,51,20,"blunt","fire"],
	"prism owl":[354,81,18,"lightning","frost"],"glass serpent":[374,78,20,"blunt","pierce"],
	"isolation":[720,58,24,"lightning","frost"],"failure":[865,54,28,"blunt","pierce"],
	"loss":[680,70,22,"fire","lightning"],"judgment":[800,63,26,"frost","fire"],
	"unknown":[755,62,24,"pierce","blunt"],"fear":[2100,82,29,"slash","fire"]
}
const PACKS = Bestiary.PACKS
var veterans = {}

func _init():
	FOES.merge(Bestiary.DATA)
	for group in PACKS:
		veterans[group[1]] = true
		veterans[group[3]] = true

const PATTERNS = {
	"briar stag":["rush","fan","rush","quake"],
	"thorn widow":["bind","fan","bind","vanish"],
	"gilt knight":["rush","quake","fan"],
	"bell warden":["ring","bind","ring","quake"],
	"moss queen":["bind","ring","fan"],
	"lantern eel":["vanish","bind","fan"],
	"cinder ram":["rush","rush","quake"],
	"forge heart":["fan","ring","fan","bind"],
	"prism owl":["fan","vanish","fan","ring"],
	"glass serpent":["vanish","rush","vanish","ring"],
	"isolation":["bind","ring","rush","bind"],
	"failure":["rush","quake","rush","fan","quake"],
	"loss":["fan","ring","bind","fan"],
	"judgment":["rush","quake","fan","rush","bind"],
	"unknown":["ring","vanish","fan","bind"],
	"fear":["rush","fan","vanish","bind","quake","ring"]}
const FOE_XP = 2
const ASPECT_XP = 60
const DROP_CHANCE = 0.075
const WEAPONS = {
	"sword":["slash",0.34,49,1.08,90],"axe":["chop",0.48,53,1.47,124],
	"hammer":["hammer",0.62,43,1.14,210],"spear":["thrust",0.36,77,0.42,90],
	"bow":["bow",0.36,320,0,70],"crossbow":["crossbow",0.62,440,0,145],
	"gun":["gun",0.81,585,0,200],"staff":["cast",0.43,270,0,58],
	"blade":["brand",0.38,54,1.2,82]}
const DELAYS = {"dash":1.08,"nova":6.5,"whirl":5.0,"blink":4.2}
const LENGTHS = {"dash":0.165,"sweep":0.32,"slam":0.45,"nova":0.4,"whirl":0.62,"blink":0.24}
const COLORS = {"slash":Color("f9e7bd"),"pierce":Color("ffd985"),"blunt":Color("ffb96f"),"fire":Color("ff7846"),"frost":Color("81eaff"),"lightning":Color("d5a2ff")}
const RANGED = ["bow","crossbow","gun","staff"]
var moves = preload("res://src/techniques.gd").new()
var lair = preload("res://src/lair_attacks.gd").new()
var whirl_hits = 0
var queued = ""
var queued_ground = null
var blink_ground = null
var gravity_ground = null
var buffer = 0.0

func special_id(g,heavy:bool) -> String:
	return moves.PAIRS[g.kit.gear.weapon.kind][0 if heavy else 1]

func special_name(g,heavy:bool) -> String:
	return special_id(g,heavy).capitalize()

func special(g,heavy:bool):
	var id = special_id(g,heavy)
	begin(g,id,g.ground_target() if id=="gravity" and g.pointing else null)

func clear_fx():
	moves.clear()
	lair.clear()

func draw_fx(g):
	moves.draw_fx(g)
	lair.draw_fx(g)

# Keep the first 160 px of movement clear of the 169 px alert range.
# Pack members can extend another 39 px towards the player.
const OPENING_CLEARANCE = 160
const SURFACE_ALERT = 169
const OPENING_PACK_DISTANCE = OPENING_CLEARANCE + SURFACE_ALERT + 39

func populate(g):
	queued = ""
	clear_fx()
	var opening = not g.below and g.region==0 and g.aspects.is_empty()
	for i in g.world.spawns.size():
		var center = g.world.spawns[i]
		# Filter after terrain generation so saved scenery stays in place.
		if opening and center.distance_to(g.world.start)<OPENING_PACK_DISTANCE:
			continue
		var count = g.rng.randi_range(7,9)+(g.depth if g.depth<=g.FLOORS else 1)
		var group = PACKS[g.region]
		for j in count:
			var p = center + Vector2.from_angle(j*2.4)*(11+3.5*j)
			if g.world.blocked(p,6) or p.distance_to(g.pos)<151:
				p = center
			# Local swarms support a rotating pair of regional specialists.
			var kind = group[1+(i+j)%4] if j<2 else group[0]
			if j==2 and i%2==0: kind = group[1+i%3]
			spawn(g,kind,p)
		if not g.below:
			spawn(g,"hare",center)
	if g.below and g.depth==g.FLOORS:
		g.boss = spawn(g,g.ASPECTS[g.region],g.world.arena)
	elif g.below and g.depth in [4,5,6]:
		g.boss = spawn(g,SPIRITS[g.spirit_index()],g.world.arena)

func max_health(g,kind,boss,summoned):
	if kind=="fear": return float(FOES[kind][0])
	var scale = 1.0+g.aspects.size()*(0.10 if boss else 0.075)
	if g.below and not boss and g.depth<=g.FLOORS:
		scale += (g.depth-1)*0.055
	# Fear calls five or six at once. Give the player a chance to
	# clear them and get back to the boss before the next wave.
	if summoned and not g.below: scale *= 0.68
	return ceilf(FOES[kind][0]*scale)

func spawn(g,kind,p,summoned=false):
	var spirit = kind in SPIRITS
	var boss = spirit or kind in g.ASPECTS
	var health = max_health(g,kind,boss,summoned)
	var e = {"kind":kind,"pos":p,"hp":health,"max":health,"boss":boss,"active":false,
		"dir":Vector2.DOWN,"v":Vector2.ZERO,"walk":false,"cool":g.rng.randf_range(0.26,0.65),"wind":0.0,
		"duration":0.0,"recover":0.0,"flash":0.0,"target":p,"step":0,"freeze":0.0,
		"burn":0.0,"stagger":0.0,"bunch":0.0,"shock":0.0,"phase":g.rng.randf()*TAU,
		"r":10 if spirit else (15 if boss else 6),"attack":"","reach":0.0,"summoned":summoned,"snare":0.0}
	if boss:
		e.wave_in = 0.48
		e.wave = 0
		e.enraged = false
	g.enemies.append(e)
	return e

func blink_end(g,target):
	var p = g.pos
	var delta = (target-p).limit_length(100)
	var steps = ceili(delta.length()/5.0)
	for i in steps:
		var q = p+delta/steps
		if g.world.blocked(q,6): break
		p = q
	return p

func begin(g,id,ground=null):
	if id in ["sweep","slam"]:
		id = special_id(g,id=="slam")
	if g.cooldown.get(id,0)>0:
		return
	if id in ["blink","nova","whirl"] and not g.kit.ranks.get(id,0):
		g.say("Learn "+id.capitalize()+" at camp  ·  C",g.GOLD)
		return
	if g.action!="" and id!="dash":
		if id!="attack":
			queued = id
			queued_ground = ground
			buffer = maxf(0.32,g.act_len-g.act_time+0.08)
		return
	g.look = g.aim
	if id=="gravity": gravity_ground = ground
	if id=="blink":
		blink_ground = ground
		if ground!=null and g.pos.distance_to(ground)>0.1:
			g.look = g.pos.direction_to(ground)
	g.act_time = 0
	g.struck = false
	queued = ""
	if id=="attack":
		var weapon = WEAPONS[g.kit.gear.weapon.kind]
		g.action = weapon[0]
		g.cooldown.attack = weapon[1]/g.stats.haste
		g.act_len = g.cooldown.attack*0.92
	elif moves.TIMES.has(id) or moves.SWORD_DELAYS.has(id):
		g.action = id
		g.act_len = LENGTHS[id] if moves.SWORD_DELAYS.has(id) else moves.TIMES[id][0]
		g.cooldown[id] = moves.cooldown(id,g.stats.recharge)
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
				begin(g,queued,queued_ground)
	if g.mode!="play":
		return
	update_shots(g,dt)
	if g.mode!="play": return
	moves.tick(g,dt)
	lair.tick(g,dt)
	if g.mode!="play":
		return
	var awake = []
	var dead = false
	# Newly summoned creatures join the simulation on the next tick.
	for i in g.enemies.size():
		var e = g.enemies[i]
		if e.hp<=0:
			dead = true
			continue
		if e.pos.distance_squared_to(g.pos)<345*345 or e.boss or e.burn>0:
			enemy(g,e,dt,awake)
			if e.hp<=0: dead = true
			elif e.active: awake.append(e)
		if g.mode!="play": return
	if dead: g.enemies = g.enemies.filter(func(e): return e.hp>0)

func contact(id):
	if moves.TIMES.has(id): return moves.TIMES[id][2]
	match id:
		"slam","hammer","bow","cast": return 0.49
		"gun","crossbow","blink": return 0.28
	return 0.37

func strike(g):
	# Keep directional feedback, damage, and projectile velocity aligned at
	# contact, then restore the player's facing even when a technique exits early.
	var facing = g.look
	if g.options.assist: g.look = Assist.heading(g)
	_resolve_strike(g)
	g.look = facing

func _resolve_strike(g):
	if moves.TIMES.has(g.action):
		moves.use(g,g.action)
		return
	var item = g.kit.gear.weapon
	var spec = WEAPONS[item.kind]
	var power = g.stats.power
	var point = g.pos+g.look*33
	match g.action:
		"sweep":
			area(g,g.pos,74,2.05,8*power,"slash",0,"sweep")
			g.fx.arc(g.pos,g.look,70,2.15,g.MINT,"sweep")
			g.sound.play("swing")
		"slam":
			area(g,g.pos,85,0.86,(item.damage*2.0+8)*power,"blunt",275,"slam")
			g.fx.slam(g)
			g.fx.arc(g.pos,g.look,77,0.85,g.GOLD,"slam")
			impact(g,4)
		"nova":
			area(g,g.pos,90,PI,20*power,"frost",52,"nova")
			g.fx.ring(g.pos,89,COLORS.frost)
			g.fx.stroke("blossom",g.pos,Vector2.UP,89,COLORS.frost,0.44)
			for i in 16:
				g.fx.burst(g.pos+Vector2.from_angle(i*TAU/16)*68,COLORS.frost,3,44)
			g.sound.play("spell")
		"whirl":
			area(g,g.pos,62,PI,item.damage*power*0.74,item.element,36,"whirl")
			g.fx.arc(g.pos,Vector2.from_angle(whirl_hits*TAU/3),60,PI,COLORS[item.element])
			g.sound.play("swing")
		"blink":
			var old = g.pos
			if blink_ground!=null:
				g.pos = blink_end(g,blink_ground)
			else:
				for i in 20:
					g.pos = g.walk(g.pos,g.look*5,6,false)
			g.fx.bolt(old,g.pos)
			g.fx.stroke("chain",old+Vector2.UP*8,g.pos-old,0,COLORS.lightning,0.21)
			g.invulnerable = maxf(g.invulnerable,0.32)
			area(g,g.pos,59,PI,27*power,"lightning",100,"blink")
			g.fx.ring(g.pos,58,COLORS.lightning)
			g.sound.play("spell")
		_:
			var color = COLORS[item.element]
			if item.kind in RANGED:
				g.fx.fire_weapon(g.pos,g.look,item.kind,color)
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
						g.fx.stroke("lance",g.pos+Vector2.UP*8,g.look,76,color,0.18)
						g.drift = g.look*70
					"hammer":
						g.fx.impact(point,24,color)
						area(g,point,26,PI,item.damage*power*0.32,"blunt",140,"shockwave")
						impact(g,2.4)
					_:
						g.fx.arc(g.pos,g.look,spec[2],spec[3],color,g.action)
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
	if p.hp<=0 or p.get("immutable",false): return
	p.hp -= damage
	p.shake = 0.19
	var color = Color("e6ae62") if p.kind in ["tree","crate","barrel","house","bush","post"] else Color("c5b5b9")
	g.fx.burst(p.pos-Vector2(0,7),color,6 if p.hp>0 else 18,64)
	if p.hp>0:
		g.sound.play("hit")
		return
	g.sound.play("break")
	g.shake = maxf(g.shake,1.5)
	g.fx.impact(p.pos,p.r+5,color)
	g.kit.gather(g,p.kind,false)
	# Only salvage from manufactured objects. Gear is carried by enemies.
	var large = p.kind in ["house","crypt","ruin","vault","monument"]
	if large or (p.kind in ["barrel","crate","relic","pillar","column"] and g.rng.randf()<0.14):
		g.kit.parts += 1
		g.fx.tag(p.pos,"+1 part",g.GOLD)

func loot(g,p,rare):
	g.drops.append({"pos":p,"item":g.kit.loot(g.rng,g.aspects.size(),rare)})

func heal(g,n):
	if g.hp<g.stats.hp:
		g.hp = minf(g.stats.hp,g.hp+n)
		g.fx.tag(g.pos-Vector2(0,13),"+%d"%n,g.MINT)

func hit(g,e,damage,element,push,move):
	if e.hp<=0: return
	# Arrows in a single fan can overlap at point-blank range.
	if move=="wildfire" and e.get("snare",0)>1.98: return
	var data = FOES[e.kind]
	var multiplier = 1.55 if element==data[3] else (0.62 if element==data[4] else 1.0)
	var label = ""
	var color = COLORS[element]
	if moves.TIMES.has(move):
		if moves.CONTROL.has(move):
			moves.control(g,e,move)
		elif e.bunch>0:
			multiplier *= 1.5
			e.bunch = 0
			label = moves.FINISH[move]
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
	multiplier *= g.kit.perk_multiplier(g,e,move,crit,label)
	var total = damage*multiplier*(1.5 if crit else 1.0)
	if move=="slam" or moves.FINISH.has(move):
		# Heavy hits buy a short opening. Boss windups pause, never reset.
		total *= 0.70 if e.boss else 0.81
		if e.boss:
			var knee = e.max*0.14
			if total>knee:
				var excess = total-knee
				total = knee+excess/(1.0+excess/(e.max*0.11))
		else:
			e.wind = 0
		e.stagger = maxf(e.stagger,0.18 if e.boss else 0.42)
		e.daze = 0.18 if e.boss else 0.42
	# Preserve small gear gains between hits. Round only the floating label.
	var dealt = maxi(1,roundi(total))
	e.hp -= maxf(1.0,total)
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
	if label=="Shatter":
		g.fx.stroke("shatter",e.pos+Vector2.UP*e.r,Vector2.UP,15,COLORS.frost,0.24)
	elif label=="Steam":
		for i in [-1,1]:
			g.fx.stroke("steam",e.pos,Vector2(i,-1),10,COLORS.frost,0.35)
	if move!="chain":
		g.fx.contact(e.pos-Vector2(0,e.r),g.pos.direction_to(e.pos),color,crit or label!="")
	g.sound.play("hit")
	if move in ["attack","slam","sweep","whirl"]:
		g.stun = maxf(g.stun,0.022)
		g.shake = maxf(g.shake,1.1)
	if e.hp<=0:
		kill(g,e)

func xp_for(kind):
	return FOE_XP if veterans.has(kind) else 1

func kill(g,e):
	g.kills += 1
	g.combo = g.combo+1 if g.combo_time>0 else 1
	g.combo_time = 2.8
	g.fx.burst(e.pos,Color("c387fb"),15,62)
	if e.boss:
		if e.kind in SPIRITS:
			lair.clear()
			g.defeat_spirit(e)
			return
		if e.kind=="fear":
			g.finish(true)
			return
		g.aspects.append(g.region)
		g.kit.xp += ASPECT_XP
		g.kit.parts += 3
		for minion in g.enemies:
			if minion.get("summoned",false) and minion.hp>0:
				minion.hp = 0
				g.fx.burst(minion.pos,Color("c387fb"),5,40)
		g.boss = {}
		loot(g,e.pos,true)
		g.shots.clear()
		g.hp = g.stats.hp
		g.sound.play("aspect")
		g.sound.theme("drift")
		g.memory = 5.5
		g.chapter = 0
		g.note_life = 0
		g.save_game()
		return
	if e.get("summoned",false): return
	g.kit.gather(g,e.kind,true)
	g.kit.xp += xp_for(e.kind)
	if g.rng.randf()<DROP_CHANCE: loot(g,e.pos,false)
	if g.rng.randf()<0.095: heal(g,5)

func harm(g,damage,dir):
	if g.invulnerable>0 or g.mode!="play": return
	g.kit.cancel_bandage(g)
	var lost = maxi(1,roundi(damage*(1.0-g.stats.armor)))
	g.hp -= lost
	g.fx.contact(g.pos+Vector2.UP*8,dir,g.RED,true)
	g.fx.tag(g.pos-Vector2(0,21),"−"+str(lost),g.RED)
	g.invulnerable = 0.43
	g.shake = 3.0
	g.pain = 0.84
	g.drift += dir*85
	g.sound.play("hurt")
	if g.hp<=0:
		g.finish(false)

func shoot(g,p,velocity,amount,element,kind,hostile=false,move=""):
	var s = {"pos":p,"v":velocity,"damage":amount,"element":element,"kind":kind,"hostile":hostile,"life":2.9 if hostile else (0.38 if kind=="gun" else 1.04),"pierced":[],"move":move}
	if not hostile: s.origin = p
	g.shots.append(s)
	return s

func update_shots(g,dt):
	if g.shots.is_empty(): return
	# Cull once per simulation tick. A seven-arrow fan at low frame rates
	# would otherwise scan the entire surface population at every substep.
	var field = Rect2()
	var friendly = false
	for s in g.shots:
		if s.hostile: continue
		field = field.expand(s.pos) if friendly else Rect2(s.pos,Vector2.ZERO)
		field = field.expand(s.pos+s.v*dt)
		friendly = true
	var foes = []
	var props = []
	if friendly:
		var reach = field.grow(41)
		for e in g.enemies:
			if reach.has_point(e.pos) and e.hp>0 and e.kind!="hare": foes.append(e)
		for p in g.nearby:
			if p.hp>0 and not p.get("immutable",false) and field.grow(p.r+3).has_point(p.pos): props.append(p)
	for s in g.shots:
		var move = s.get("move","")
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
			for p in props:
				if p.hp>0 and p.pos.distance_to(s.pos)<p.r+2:
					if not moves.EXPLODE.has(move): break_prop(g,p,s.damage)
					s.life = 0
					break
			if s.life<=0: break
			for e in foes:
				if e.hp<=0 or e.phase in s.pierced: continue
				if e.pos.distance_to(s.pos)>e.r+(25 if move=="spellwave" else 5): continue
				var spec = WEAPONS[s.kind]
				if move!="":
					moves.contact(g,s,e)
					break
				elif s.kind=="staff":
					area(g,s.pos,31,PI,s.damage,s.element,54,"cast")
				else:
					hit(g,e,s.damage,s.element,s.v.normalized()*spec[4],"shot")
					moves.missile_hit(g,s)
				s.pierced.append(e.phase)
				if s.kind!="crossbow" or s.pierced.size()>=4: s.life = 0
				break
		if not s.hostile and s.life<=0:
			if moves.EXPLODE.has(move): moves.explode(g,s)
			if s.kind!="staff" and move=="" and s.pierced.is_empty():
				g.fx.contact(s.pos+Vector2.UP*6,s.v,COLORS[s.element])
			if s.kind=="staff":
				var radius = moves.EXPLODE[move] if move=="cataclysm" else (31 if s.pierced else 0)
				g.fx.spell_hit(s,radius,COLORS[s.element])
	g.shots = g.shots.filter(func(s): return s.life>0)

func clear_line(g,start,end):
	if not g.below: return true
	var count = ceili(start.distance_to(end)/14)
	for i in range(1,count):
		if g.world.blocked(start.lerp(end,float(i)/count),2): return false
	return true

func wave(g,boss):
	# Allies flank the player, away from both melee range and the edge of
	# the screen. Search alternate angles near walls or solid scenery.
	var final = boss.kind=="fear"
	var living = 0
	for mob in g.enemies:
		if mob.get("summoned",false) and mob.hp>0:
			if mob.pos.distance_squared_to(g.pos)>320*320:
				mob.hp = 0
			else:
				living += 1
	var spirit = boss.kind in SPIRITS
	var cap = 4 if spirit else (10 if final else 7)
	var count = mini(cap-living,(2 if spirit else (5 if final else 3))+int(boss.enraged))
	var locals = PACKS[g.region]
	var group = [locals[0],locals[1+boss.wave%4],locals[0],locals[1+(boss.wave+1)%3]]
	var angle = boss.phase+boss.wave*2.4
	for i in count:
		for attempt in 8:
			var dir = Vector2.from_angle(angle+i*TAU/count+attempt*0.42)
			var p = g.pos+dir*(102-6*attempt)*Vector2(1.0,0.88)
			if g.world.blocked(p,7) or not clear_line(g,g.pos,p): continue
			var clear = true
			for obj in g.nearby:
				if obj.hp>0 and obj.pos.distance_squared_to(p)<pow(obj.r+6,2):
					clear = false
					break
			if not clear: continue
			var recruit = spawn(g,group[(boss.wave+i)%group.size()],p,true)
			recruit.active = true
			recruit.stagger = 0.42
			g.fx.ring(p,16,g.RED)
			break
	# Give fresh summons time to arrive before the next boss tell.
	if count>0:
		boss.cool = maxf(boss.cool,0.30 if final else 0.54)
	boss.wave += 1
	boss.wave_in = (6.0 if final else 7.0)-(1.35 if boss.enraged else 0.0)

func enemy(g,e,dt,awake):
	var delta = g.pos-e.pos
	var dist = delta.length()
	var dir = delta.normalized()
	var data = FOES[e.kind]
	e.walk = false
	if e.kind=="hare":
		flee(g,e,dt,dist,dir)
		return
	# Wake together across the room, but never through an adjacent wall.
	var alert_range = 184 if g.below else SURFACE_ALERT
	if g.pos.distance_squared_to(g.world.start)<29*29: alert_range = 120
	if not e.active and dist<alert_range and clear_line(g,e.pos,g.pos):
		e.active = true
		if e.boss:
			g.sound.theme("dread")
			g.chapter = 0
	if not e.active: return
	if e.boss:
		e.wave_in -= dt
		if e.hp<=e.max*0.5 and not e.enraged:
			e.enraged = true
			e.wave_in = 0
			g.say(e.kind.capitalize()+" closes in. Dash through the red.",g.RED)
			g.sound.play("fall")
			g.fx.ring(e.pos,91,g.RED)
		if e.wave_in<=0 and e.wind<=0 and e.recover<=0: wave(g,e)
	if e.burn>0 and int(e.burn*3)!=int((e.burn-dt)*3):
		e.hp -= 2
		g.fx.burst(e.pos, COLORS.fire,3,32)
		if e.hp<=0:
			kill(g,e)
			return
	# Previously saved enemies do not yet have a snare timer.
	if e.has("daze"): e.daze -= dt
	e.snare = e.get("snare",0.0)-dt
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
	var speed = data[1]*(1.0+g.aspects.size()*0.032)
	if e.snare>0: speed *= 0.62 if e.boss else 0.22
	if e.boss and e.enraged: speed *= 1.18
	var role = Bestiary.role(e.kind)
	var ranged = role in ["imp","wisp"]
	var reach = 149 if ranged else (161 if e.boss else 19)
	if role=="wolf" and e.step%2==0: reach = 94
	if role=="beetle" and e.step%2==0: reach = 111
	if role=="shade" and e.step%3==0: reach = 119
	if role=="slime" and e.step%2==0: reach = 73
	if role=="bat" and e.step%3==0: reach = 70
	if role=="bat" and dist>72:
		dir = dir.rotated(sin(g.t*6+e.phase)*0.67)
		speed *= 1.12
	if role=="mite" and dist>35:
		dir = dir.rotated(0.41 if e.phase>PI else -0.41)
	if not e.boss: dir = Bestiary.steer(g,e,dir,dist)
	if dist<=reach and e.cool<=0 and clear_line(g,e.pos,g.pos):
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
	var role = Bestiary.role(e.kind)
	e.step += 1
	e.target = g.pos
	e.duration = 0.29
	e.attack = "bite"
	e.reach = 24
	if (role in ["wolf","beetle"] and e.step%2==1) or (role=="bat" and e.step%3==1):
		e.duration = {"wolf":0.44,"beetle":0.65,"bat":0.38}[role]
		e.attack = "pounce"
		e.target += e.dir*(33 if role=="beetle" else 8)
	elif role=="slime" and e.step%2==1:
		e.duration = 0.55
		e.attack = "ring"
		e.reach = 25
	elif role=="shade" and e.step%3==1:
		e.duration = 0.53
		e.attack = "vanish"
		e.reach = 19
		var behind = g.pos+e.dir*12
		if not g.world.blocked(behind,6): e.target = behind
	elif role=="wisp":
		e.duration = 0.67
		e.attack = "bind"
		e.reach = 25
	elif role=="imp":
		e.duration = 0.56
		e.attack = "fan" if e.step%2==1 else "spit"
	if e.boss:
		var list = PATTERNS[e.kind]
		e.attack = list[(e.step-1)%list.size()]
		e.duration = (0.60 if e.kind=="fear" else 0.75)-(0.07 if e.enraged else 0.0)
		e.reach = 65 if e.attack=="quake" else 43
		if e.attack=="quake" and e.pos.distance_to(e.target)>65:
			e.attack = "bind"
			e.reach = 44
		if e.attack=="vanish" and g.world.blocked(e.target,e.r):
			e.attack = "bind"
		if e.attack=="rush":
			e.target += e.dir*26
	else:
		Bestiary.telegraph(g,e)
	e.wind = e.duration

func unleash(g,e):
	var damage = FOES[e.kind][2]*(1+0.105*g.aspects.size())
	var from = e.pos
	var red = g.RED
	e.recover = 0.18
	var role = Bestiary.role(e.kind)
	e.cool = 1.48 if role in ["wisp","imp"] else 0.85
	if e.boss:
		e.cool = (0.62 if e.kind=="fear" else 0.85)-(0.17 if e.enraged else 0.0)
		e.recover = 0.39
		if e.enraged: damage *= 1.16
		g.sound.play("axe")
		if e.kind in SPIRITS and lair.cast(g,e,damage): return
	elif Bestiary.unleash(g,e,damage): return
	match e.attack:
		"bite","quake":
			if g.pos.distance_to(from)<=e.reach:
				harm(g,damage,e.dir)
			if e.attack=="quake":
				g.fx.impact(from,e.reach,red)
				g.fx.stroke("sigil",from,e.dir,e.reach,g.fx.Art.SPIRIT.get(e.kind,red),0.36)
				g.shake = 3.4
			else: g.fx.arc(from,e.dir,19,1.0,red,"bite")
		"vanish":
			g.fx.burst(from,Color("9468eb"),11,48)
			if not g.world.blocked(e.target,e.r):
				e.pos = e.target
			g.fx.ring(e.pos,e.reach,red)
			g.fx.stroke("claws",e.pos,e.dir,e.reach,g.fx.Art.SPIRIT.get(e.kind,red),0.27)
			if g.pos.distance_to(e.pos)<e.reach: harm(g,damage,e.dir)
		"rush","pounce":
			var offset = e.target-from
			for i in 22:
				e.pos = g.walk(e.pos,offset/22,e.r,false)
				if g.pos.distance_to(e.pos)<(23 if e.boss else 13):
					harm(g,damage,e.dir)
			g.fx.stroke("chain",from+Vector2.UP*5,e.pos-from,0,g.fx.Art.SPIRIT.get(e.kind,red),0.24)
			if e.boss: g.fx.impact(e.pos,22,red)
			else: g.fx.burst(e.pos,Color("e4d3b5"),7,38)
		"bind":
			g.fx.ring(e.target,e.reach,red)
			g.fx.stroke("collapse",e.target,e.dir,e.reach,g.fx.Art.SPIRIT.get(e.kind,red),0.25)
			if role=="wisp": g.fx.bolt(from,e.target)
			if g.pos.distance_to(e.target)<e.reach and g.invulnerable<=0:
				harm(g,damage,e.dir)
				g.drift = -e.dir*165
		_:
			var n = 7 if e.attack=="ring" else (3 if e.attack=="fan" else 1)
			if e.boss: n = (11 if e.attack=="ring" else 5)+(2 if e.enraged else 0)
			var speed = (137 if e.boss else 124) if n>1 else 158
			if role=="slime": speed = 96
			for i in n:
				var angle = (i-(n-1)*0.5)*(TAU/n if e.attack=="ring" else 0.24)
				var missile = shoot(g,from,e.dir.rotated(angle)*speed,damage*0.86,"fire","orb",true)
				if e.boss: missile.spirit = e.kind

# Startle at the player, passing beasts and nearby missiles. Keep running for
# a short time after losing sight, and turn sideways when trapped on a bank.
func flee(g,e,dt,dist,dir):
	e.cool -= dt
	e.recover -= dt
	if dist<122:
		e.dir = -dir if dist>0 else Vector2.RIGHT
		e.recover = 0.84
	elif e.cool<=0:
		e.cool = 0.22
		var away = Vector2.ZERO
		for other in g.enemies:
			if other.kind=="hare" or other.hp<=0: continue
			var offset = e.pos-other.pos
			if offset.length_squared()<76*76:
				away += offset.normalized()
		for s in g.shots:
			if e.pos.distance_squared_to(s.pos)<80*80:
				away += s.v.orthogonal().normalized()
		if not away.is_zero_approx():
			e.dir = away.normalized()
			e.recover = 0.74
	if e.recover<=0: e.dir = Vector2.from_angle(g.t*0.6+e.phase)
	e.walk = e.recover>0 or sin(g.t*2+e.phase)>0.72
	if e.walk:
		var step = e.dir*dt*(141 if e.recover>0 else 16)
		var next = g.walk(e.pos,step,4)
		if next.distance_squared_to(e.pos)<step.length_squared()*0.2:
			e.dir = e.dir.orthogonal()*(1 if e.phase>PI else -1)
			next = g.walk(e.pos,e.dir*step.length(),4)
		e.pos = next
