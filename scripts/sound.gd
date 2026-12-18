extends Node

const MENU = preload("res://assets/music/Menu_Theme.mp3")
const GAME = preload("res://assets/music/Foundry_Heart.mp3")
const CLOCKWORK = preload("res://assets/music/The_Clockwork_Tomb.mp3")
const LABYRINTH = preload("res://assets/music/Pneumatic_Labyrinth.mp3")
var tracks: Array[AudioStreamPlayer] = []
var levels = [0.0,0.0,0.0,0.0]
var target = 0
var shuffle_gameplay = false
var current_track = 0
var last_gameplay = -1
var playlist: Array[int] = []
var music_rng = RandomNumberGenerator.new()
var music_volume = 0.48
var effects_volume = 0.65
var effects = {}
var voices: Array[AudioStreamPlayer] = []
var voice_index = 0
var ambience: Array[AudioStreamPlayer] = []
var tension = 0
var ambience_levels = [0.0,0.0]

func _ready():
	music_rng.randomize()
	for stream in [MENU,GAME,CLOCKWORK,LABYRINTH]:
		stream.loop = stream==MENU
		var p = AudioStreamPlayer.new()
		p.stream = stream
		p.volume_db = -80
		add_child(p)
		tracks.append(p)
	for i in range(8):
		var p = AudioStreamPlayer.new()
		add_child(p)
		voices.append(p)
	for i in range(2):
		var p = AudioStreamPlayer.new()
		p.stream = make_ambience(i)
		p.volume_db = -80
		add_child(p)
		ambience.append(p)
	effects = {
		"menu":make_fx(540,720,0.055,0),"start":make_fx(110,220,0.32,1),
		"dash":make_fx(480,85,0.21,2),"hit":make_fx(105,43,0.14,2),
		"melee":make_fx(360,135,0.12,2),
		"hurt":make_fx(170,48,0.28,2),"heal":make_fx(440,660,0.25,0),
		"bolt":make_fx(360,190,0.1,1)}

func make_ambience(intensity: int) -> AudioStreamWAV:
	var rate = 22050
	var count = rate*4
	var bytes = PackedByteArray()
	bytes.resize(count*2)
	for i in range(count):
		var t = float(i)/rate
		# Whole cycles over four seconds keep the loop continuous.
		var pulse = 0.62+0.38*cos(TAU*t*(1 if intensity==0 else 2)/4)
		var tone = sin(TAU*73.5*t)*0.55+sin(TAU*110*t)*0.25+sin(TAU*147*t)*0.12
		if intensity==1: tone += sin(TAU*55*t)*0.28+sin(TAU*165*t)*0.12
		bytes.encode_s16(i*2,int(tone*pulse*9000))
	var stream = AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = rate
	stream.data = bytes
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_end = count
	return stream

func make_fx(start: float, finish: float, duration: float, wave: int) -> AudioStreamWAV:
	var rate = 22050
	var count = int(duration*rate)
	var bytes = PackedByteArray()
	bytes.resize(count*2)
	var phase = 0.0
	var random = RandomNumberGenerator.new()
	random.seed = 4231
	for i in range(count):
		var t = float(i)/count
		phase += TAU*lerpf(start,finish,t)/rate
		var s = sin(phase)
		if wave==1: s = s*0.8+sin(phase*2)*0.2
		elif wave==2: s = s*0.35+random.randf_range(-1,1)*0.65
		var env = minf(1,float(i)/100)*(1-t)*(1-t)
		bytes.encode_s16(i*2,int(clampf(s*env*0.55,-1,1)*32767))
	var stream = AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = rate
	stream.data = bytes
	return stream

func next_gameplay_track() -> int:
	if playlist.is_empty():
		playlist = [1,2,3]
		# Shuffle with a dedicated RNG so gameplay randomness stays independent.
		for i in range(playlist.size()-1,0,-1):
			var j = music_rng.randi_range(0,i)
			var tmp = playlist[i]
			playlist[i] = playlist[j]
			playlist[j] = tmp
		if playlist.back()==last_gameplay:
			var tmp = playlist[0]
			playlist[0] = playlist[2]
			playlist[2] = tmp
	last_gameplay = playlist.pop_back()
	return last_gameplay

func _process(dt):
	if target==0:
		current_track = 0
	elif current_track==0:
		current_track = next_gameplay_track() if shuffle_gameplay else 1
	elif shuffle_gameplay:
		var playing = tracks[current_track]
		if not playing.playing or playing.stream.get_length()-playing.get_playback_position()<1.3:
			current_track = next_gameplay_track()
	for i in range(tracks.size()):
		levels[i] = move_toward(levels[i],1.0 if i==current_track else 0.0,dt/(1.3 if shuffle_gameplay else 0.55))
		if i==current_track and not tracks[i].playing: tracks[i].play()
		tracks[i].volume_db = linear_to_db(maxf(0.0001,levels[i]*music_volume))
		if levels[i]<=0 and i!=current_track and tracks[i].playing: tracks[i].stop()
	for i in range(2):
		ambience_levels[i] = move_toward(ambience_levels[i],1.0 if tension==i+1 else 0.0,dt/1.2)
		if ambience_levels[i]>0 and not ambience[i].playing: ambience[i].play()
		ambience[i].volume_db = linear_to_db(maxf(0.0001,ambience_levels[i]*music_volume*0.20))
		if ambience_levels[i]<=0 and ambience[i].playing: ambience[i].stop()

func play_fx(key: String):
	if not effects.has(key): return
	var p = voices[voice_index]
	voice_index = (voice_index+1)%voices.size()
	p.stream = effects[key]
	p.volume_db = linear_to_db(maxf(0.0001,effects_volume*0.55))
	p.play()

func stop_all():
	set_process(false)
	for p in tracks: p.stop()
	for p in voices: p.stop()
	for p in ambience: p.stop()

func _exit_tree():
	stop_all()
