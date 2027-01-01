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
var cooldowns = {}
var hit = 0
const GAPS = {"hit":52,"break":75,"bolt":125,"heal":125,"parry":95,"menu":35}
const GAIN = {"hit":0.50,"break":0.53,"bolt":0.48,"boss":0.66,"hurt":0.69,"menu":0.83}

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
	for cue in ["menu","start","wave","boss","melee","dash","bolt","guard","parry",
			"hurt","heal","forge","learn","break","dead","hit0","hit1","hit2"]:
		effects[cue] = load("res://assets/chip/"+cue+".wav")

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

func play_fx(key: String):
	if effects_volume<=0: return
	var now = Time.get_ticks_msec()
	if now<cooldowns.get(key,0): return
	cooldowns[key] = now+GAPS.get(key,0)
	var gain = GAIN.get(key,0.8)
	if key=="hit":
		key += str(hit)
		hit = (hit+1)%3
	var p = voices[voice_index]
	voice_index = (voice_index+1)%voices.size()
	p.stream = effects[key]
	p.volume_db = linear_to_db(maxf(0.0001,effects_volume*gain*0.52))
	p.play()

func stop_all():
	set_process(false)
	for p in tracks: p.stop()
	for p in voices: p.stop()

func _exit_tree():
	stop_all()
