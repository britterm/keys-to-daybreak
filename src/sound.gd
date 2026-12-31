extends RefCounted
# Three original recordings plus short synthesized action cues.
const TRACKS = {"wayfarer":preload("res://assets/music/wayfarer.mp3"),
	"drift":preload("res://assets/music/drift.mp3"),"dread":preload("res://assets/music/dread.mp3")}
const VOLUME = {"wayfarer":-1.0,"drift":2.5,"dread":-3.0}
# length, initial and ending frequency, noise blend, decay, gain
const CUES = {
	"click":[0.066,980,600,0.10,5,0.18], "take":[0.26,670,1390,0.03,5,0.23],
	"camp":[0.5,222,440,0.05,3.8,0.20],"break":[0.3,188,58,0.86,5,0.58],
	"dash":[0.22,365,94,0.84,3.4,0.34],"smash":[0.45,157,32,0.45,5,0.70],
	"swing":[0.17,510,152,0.96,4,0.37],"axe":[0.28,194,62,0.79,4.5,0.46],
	"hurt":[0.28,207,39,0.35,4,0.35],"hit":[0.1,269,59,0.45,4,0.36],
	"gun":[0.51,119,25,0.72,6,0.82],"bow":[0.14,731,202,0.61,5,0.26],
	"crossbow":[0.22,339,100,0.76,6,0.4],"spell":[0.4,332,911,0.16,4.5,0.22],
	"aspect":[1.1,560,1120,0.03,3.6,0.25],"fall":[1.4,144,27,0.29,3,0.48],
	"shift":[1.8,128,1074,0.51,1.7,0.21],"door":[0.7,111,53,0.47,3,0.4]}
var muted = false
var hushed = false
var silent_run = false
var players = []
var channels = []
var selected = -1
var buffers = {}
var recent = {}
var current = ""
var cursor = 0

func setup(g):
	silent_run = g.testing
	for i in 12:
		var player = AudioStreamPlayer.new()
		g.add_child(player)
		if i<2: channels.append(player)
		else: players.append(player)
	for key in CUES:
		buffers[key] = cue(key)
	buffers.exhale = breath()
	muted = FileAccess.file_exists("user://quiet")
	AudioServer.set_bus_mute(0,muted)

func breath():
	# A soft intake and a longer sigh. Two filtered noise bands let the air
	# sound progressively less constricted as the sleeper settles.
	var clip = AudioStreamWAV.new()
	clip.format = AudioStreamWAV.FORMAT_16_BITS
	clip.mix_rate = 22050
	var samples = PackedByteArray()
	var frames = int(clip.mix_rate*1.56)
	samples.resize(frames*2)
	var random = RandomNumberGenerator.new()
	random.seed = 889
	var low = 0.0
	var high = 0.0
	for i in frames:
		var t = float(i)/clip.mix_rate
		var out = clampf((t-0.32)/1.24,0,1)
		var inhale = sin(PI*minf(1,t/0.28))*0.064
		var exhale = smoothstep(0,0.12,out)*pow(1-out,1.5)*0.34
		var air = random.randf_range(-1,1)
		low = lerpf(low,air,0.073-0.036*out)
		high = lerpf(high,air,0.36-0.21*out)
		samples.encode_s16(i*2,int((high-low)*(inhale+exhale)*32767))
	clip.data = samples
	return clip

func cue(key):
	var values = CUES[key]
	var frames = int(22050*values[0])
	var samples = PackedByteArray()
	samples.resize(frames*2)
	var phase = 0.0
	var noise = 0.0
	var rng = RandomNumberGenerator.new()
	rng.seed = key.hash()
	for i in frames:
		var x = float(i)/frames
		var pitch = lerpf(values[1],values[2],1.0-pow(1-x,4))
		phase += TAU*pitch/22050
		var body = 0.72*sin(phase)+0.2*sin(phase*2.04)+0.08*sin(phase*3.1)
		noise = lerpf(noise,rng.randf_range(-1,1),0.39 if key!="gun" else 0.85)
		var env = exp(-values[4]*x)*minf(x*90,1.0)*minf((1-x)*20,1.0)
		if key in ["dash","swing","axe"]: env *= minf(x*6,1.2)
		var sample = lerpf(body,noise,values[3])*env*values[5]
		samples.encode_s16(i*2,int(sample*32767))
	var clip = AudioStreamWAV.new()
	clip.mix_rate = 22050
	clip.format = AudioStreamWAV.FORMAT_16_BITS
	clip.data = samples
	return clip

func play(id):
	if silent_run or muted or recent.get(id,0)>0: return
	recent[id] = 0.057
	var player = players[cursor]
	cursor = (cursor+1)%players.size()
	player.stream = buffers[id]
	player.pitch_scale = randf_range(0.94,1.08)
	player.play()

func theme(id):
	if silent_run or id==current: return
	current = id
	selected = (selected+1)%2
	var player = channels[selected]
	player.stream = TRACKS[id]
	player.stream.loop = true
	player.volume_db = -48
	player.play()

func update(dt):
	for id in recent: recent[id] -= dt
	for i in 2:
		var player = channels[i]
		if not player.playing: continue
		var volume = VOLUME[current] - (11.0 if hushed else 0.0)
		player.volume_db = move_toward(player.volume_db,volume if selected==i else -55.0,dt*39)
		if selected!=i and player.volume_db<=-55: player.stop()

func toggle():
	muted = not muted
	AudioServer.set_bus_mute(0,muted)
	if muted: FileAccess.open("user://quiet",FileAccess.WRITE).close()
	elif FileAccess.file_exists("user://quiet"): DirAccess.remove_absolute("user://quiet")

func stop():
	for player in players+channels:
		if is_instance_valid(player):
			player.stop()
			player.stream = null
