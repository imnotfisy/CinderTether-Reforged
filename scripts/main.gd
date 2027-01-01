extends "res://scripts/view.gd"

const Sound = preload("res://scripts/sound.gd")
const Slot = preload("res://scripts/run_slot.gd")
var save_path = "user://endless.json"
var test_disk = false
var closing_window = false
var dash_pending = false
var preview_index = 0
var sound
var initialized = false
var closing = false

func defaults() -> Dictionary:
	var values = {"best":0,"cinders":0,"xp":0,
		"dash_unlocked":false,"stone_tier":0,"rope_tier":0,
		"stone_owned":1,"rope_owned":1,"stone_equipped":0,"rope_equipped":0,
		"endless_best":0,"discovered":0,"display_mode":0,"resolution":1,"fps_index":1,
		"vsync":false,"arena":0,"effects":2,"lighting":true,"shake":true,"show_fps":false,
		"music_volume":0.48,"effects_volume":0.65,
		"barbs":0,"guard":0,"magnet":0,"fracture":0}

	for key in TIERS: values[key] = 0
	return values

func _ready():
	get_tree().auto_accept_quit = false
	profile = defaults()
	load_profile()
	load_art()
	sound = Sound.new()
	add_child(sound)
	apply_settings()
	initialized = true
	queue_redraw()
	if OS.get_cmdline_user_args().has("--verify-build"):
		call_deferred("verify_build")

func test_mode() -> bool:
	return OS.has_environment("CINDER_TEST") or OS.get_cmdline_user_args().has("--verify-build")

func verify_build():
	var ok = true
	finish_splash()
	action("settings")
	action("vsync")
	ok = ok and profile.vsync
	action("settings_back")
	action("lore")
	sim.profile = profile
	sim.discover(0)
	action("entry:0")
	ok = ok and mode=="lore" and (profile.discovered & 1)!=0
	action("title")
	action("endless")
	sim.spawn_wave()
	ok = ok and mode=="play" and sim.enemies.size()==5 and art.has("stone_5")
	for i in range(ENEMIES.size()):
		sim.spawn_enemy(i,Vector2(440,210),1)
		ok = ok and foe_texture(sim.enemies.back())!=null
	for i in range(30): sim.tick(1.0/120,Vector2.RIGHT,false)
	ok = ok and sound.tracks.size()==4 and sim.player.x>360 and sim.max_hp==500
	for cue in sound.effects.values(): ok = ok and cue is AudioStreamWAV and cue.get_length()>0
	for i in range(LEVELS.size()): ok = ok and art["arena_%d" % i]!=null
	var tip = sim.rope[-1]
	action("leave")
	action("suspend")
	ok = ok and saved_run!="" and mode=="title"
	sim.rope[-1] = Vector2.ZERO
	action("continue")
	ok = ok and mode=="pause" and sim.rope[-1]==tip
	action("leave")
	action("discard")
	action("train")
	ok = ok and lesson!=null and sim.practice and sound.effects.size()==18
	print("CinderTether build verification: ", "PASS" if ok else "FAIL")
	sound.stop_all()
	set_process(false)
	set_physics_process(false)
	await get_tree().create_timer(0.2).timeout
	get_tree().quit(0 if ok else 1)

func load_profile():
	if test_mode() and (not test_disk or not FileAccess.file_exists(save_path)): return
	var data = {}
	var path = save_path if FileAccess.file_exists(save_path) else "user://save.json"
	if FileAccess.file_exists(path):
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
		if parsed is Dictionary: data = parsed
	else:
		var old_path = OS.get_environment("LOCALAPPDATA").path_join("CinderTether/save.json")
		if FileAccess.file_exists(old_path):
			var old = JSON.parse_string(FileAccess.get_file_as_string(old_path))
			if old is Dictionary:
				var mapping = {"Best":"best","Cinders":"cinders",
					"DashUnlocked":"dash_unlocked",
					"StoneTier":"stone_tier","RopeTier":"rope_tier","StoneOwned":"stone_owned","RopeOwned":"rope_owned",
					"StoneEquipped":"stone_equipped","RopeEquipped":"rope_equipped","EndlessBest":"endless_best",
					"DiscoveredEnemies":"discovered","DisplayMode":"display_mode","Resolution":"resolution",
					"VSync":"vsync","Effects":"effects","Lighting":"lighting","Shake":"shake","ShowFps":"show_fps",
					"MusicVolume":"music_volume","Volume":"effects_volume"}
				for k in mapping:
					if old.has(k): data[mapping[k]] = old[k]
				if old.has("Fps") and CAPS.has(int(old.Fps)): data.fps_index = CAPS.find(int(old.Fps))
	import_profile(data)
	set_slot(data.get("saved_run",""))

func import_profile(data):
	for k in profile:
		if data.has(k):
			if typeof(profile[k])==TYPE_INT: profile[k] = int(data[k])
			else: profile[k] = data[k]
	for k in TIERS:
		profile[k] = clampi(profile[k],0,PRICES.size())
	profile.arena = clampi(profile.arena,0,LEVELS.size()-1)
	profile.resolution = clampi(profile.resolution,0,3)
	profile.display_mode = clampi(profile.display_mode,0,2)
	profile.fps_index = clampi(profile.fps_index,0,4)
	profile.effects = clampi(profile.effects,0,2)
	profile.stone_equipped = clampi(profile.stone_equipped,0,GEAR_COSTS.size()-1)
	profile.rope_equipped = clampi(profile.rope_equipped,0,GEAR_COSTS.size()-1)
	profile.stone_owned = (profile.stone_owned & ((1<<GEAR_COSTS.size())-1)) | 1
	profile.rope_owned = (profile.rope_owned & ((1<<GEAR_COSTS.size())-1)) | 1
	if not (profile.stone_owned & (1<<profile.stone_equipped)): profile.stone_equipped = 0
	if not (profile.rope_owned & (1<<profile.rope_equipped)): profile.rope_equipped = 0

func set_slot(value):
	var data = Slot.decode(value,sim)
	saved_run = "" if data.is_empty() else value
	saved_wave = 0 if data.is_empty() else data.state.wave
	saved_area = 0 if data.is_empty() else data.state.level

func save_profile():
	if test_mode() and not test_disk: return true
	return Slot.write(save_path,profile,saved_run)

func save_error():
	alert_text = "SAVE FAILED / CHECK FREE DISK SPACE"
	alert_time = 4.0
	closing_window = false

func suspend():
	if not run_active or sim.practice or sim.result!="": return
	var checkpoint = Slot.pack_run(sim,offers)
	set_slot(checkpoint)
	if saved_run=="" or not save_profile():
		set_slot("")
		save_error()
		return
	to_title()

func continue_run():
	var data = Slot.decode(saved_run,sim)
	if data.is_empty(): return
	var old_slot = saved_run
	set_slot("")
	if not save_profile():
		set_slot(old_slot)
		save_error()
		return
	Slot.restore(sim,data)
	sim.profile.effects = profile.effects
	lesson = null
	offers = data.offers
	run_active = true
	dash_pending = false
	mode = "draft" if sim.draft_due else "pause"

func to_title():
	mode = "title"
	run_active = false
	intro = 2
	if closing_window: request_quit()

func apply_settings():
	Engine.max_fps = CAPS[profile.fps_index]
	if sound:
		sound.music_volume = clampf(profile.music_volume,0,1)
		sound.effects_volume = clampf(profile.effects_volume,0,1)
	if DisplayServer.get_name()=="headless": return
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if profile.vsync else DisplayServer.VSYNC_DISABLED)
	if profile.display_mode==2:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS,profile.display_mode==1)
		DisplayServer.window_set_size(RESOLUTIONS[profile.resolution])
		var screen = DisplayServer.window_get_current_screen()
		DisplayServer.window_set_position(DisplayServer.screen_get_position(screen)+(DisplayServer.screen_get_size(screen)-RESOLUTIONS[profile.resolution])/2)

func begin_run(level := -1, training := false):
	rank_notice = 0.0
	lesson = Training.new() if training else null
	sim.start(profile.arena if level<0 else level,profile.duplicate(true) if training else profile,training)
	if training: sim.message_time = 0
	run_active = true
	dash_pending = false
	mode = "play"
	sound.target = 1
	offers.clear()

func bank():
	if not run_active or sim.practice: return
	profile.discovered |= sim.profile.discovered
	profile.dash_unlocked = profile.dash_unlocked or sim.profile.dash_unlocked
	var previous_level = profile.xp/500
	profile.xp += sim.xp-sim.paid_xp
	if profile.xp/500>previous_level:
		rank_notice = 2.6
		sound.play_fx("learn")
	sim.paid_xp = sim.xp
	profile.cinders += sim.earned-sim.paid
	sim.paid = sim.earned
	profile.best = maxi(profile.best,sim.score)
	profile.endless_best = maxi(profile.endless_best,sim.wave)
	save_profile()

func movement_input() -> Vector2:
	var input = Vector2.ZERO
	if Input.is_physical_key_pressed(KEY_A): input.x -= 1
	if Input.is_physical_key_pressed(KEY_D): input.x += 1
	if Input.is_physical_key_pressed(KEY_W): input.y -= 1
	if Input.is_physical_key_pressed(KEY_S): input.y += 1
	return input

func _physics_process(dt):
	if not initialized or mode!="play": return
	play_step(dt,movement_input(),Input.is_key_pressed(KEY_SHIFT))

func play_step(dt,input,reel):
	sim.tick(dt,input,dash_pending and (lesson==null or lesson.step==4),reel)
	if lesson and lesson.tick(sim,dt,input):
		mode = "graduated"
	dash_pending = false
	for event in sim.events: sound.play_fx(event)
	sim.events.clear()
	if sim.dirty and not sim.practice:
		sim.dirty = false
		profile.discovered |= sim.profile.discovered
		if sim.enemies.is_empty() and sim.cleared==sim.wave: bank()
		else: save_profile()
	if sim.result!="":
		bank()
		mode = "result"
	elif sim.draft_due:
		offers.clear()
		while offers.size()<3:
			var i = sim.rng.randi_range(0,PERKS.size()-1)
			if i==1 and sim.perks[i]>=4: continue
			if not offers.has(i): offers.append(i)
		mode = "draft"

func _process(dt):
	if not initialized: return
	clock += dt
	if mode=="play": rank_notice = maxf(0,rank_notice-dt)
	alert_time = maxf(0,alert_time-dt)
	pointer = get_global_mouse_position()
	if mode=="splash":
		splash_time += dt
		if splash_time>=3.5: finish_splash()
	elif mode=="title":
		if intro<0.34 and intro+dt>=0.34: sound.play_fx("forge")
		intro = minf(2,intro+dt)
	elif mode=="lore": lore_open = minf(1,lore_open+dt*1.8)
	sound.target = 1 if run_active else 0
	sound.shuffle_gameplay = run_active
	queue_redraw()

func finish_splash():
	mode = "title"
	intro = 0

func _notification(what):
	if what==NOTIFICATION_WM_CLOSE_REQUEST and initialized:
		request_quit()

func request_quit():
	if closing: return
	if run_active and not sim.practice and sim.result=="":
		closing_window = true
		mode = "exit_run"
		buttons.clear()
		return
	closing = true
	if sound: sound.stop_all()
	await get_tree().create_timer(0.2).timeout
	get_tree().quit()

func _input(event):
	if not initialized: return
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed:
		if mode=="splash": finish_splash(); return
		if mode=="play":
			var target = get_global_mouse_position()+sim.camera-Vector2(240,135)
			sim.flick_rope(sim.unit(target-sim.player))
			return
		for i in range(buttons.size()-1,-1,-1):
			if buttons[i].rect.has_point(get_global_mouse_position()):
				action(buttons[i].action)
				return
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_RIGHT and event.pressed and mode=="play":
		sim.parry()
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var key = event.keycode
		if mode=="splash" and key in [KEY_ENTER,KEY_SPACE,KEY_ESCAPE]: finish_splash(); return
		if key==KEY_F11:
			profile.display_mode = 0 if profile.display_mode==2 else 2
			apply_settings(); save_profile(); return
		if mode in ["exit_run","replace_run"]:
			if key==KEY_ESCAPE: action("cancel_exit")
			elif key==KEY_ENTER and mode=="exit_run": action("suspend")
			return
		if mode=="draft":
			if key==KEY_ESCAPE: action("leave")
			if key in [KEY_1,KEY_2,KEY_3]: action("pick:%d" % (key-KEY_1))
			return
		if mode=="play":
			if key==KEY_ESCAPE: mode = "pause"; sound.play_fx("menu")
			elif key==KEY_SPACE: dash_pending = true
			elif key==KEY_K: sim.parry()
			elif key==KEY_J: sim.flick_rope(sim.aim)
			return
		if key==KEY_ESCAPE:
			match mode:
				"settings": action("settings_back")
				"pause": action("resume")
				"result": action("title")
				_: action("title")
			return
		if mode=="title":
			match key:
				KEY_ENTER: action("continue" if saved_run!="" else "endless")
				KEY_T: action("train")
				KEY_LEFT: action("arena:-1")
				KEY_RIGHT: action("arena:1")
				KEY_F: action("forge")
				KEY_E: action("loadout")
				KEY_H: action("guide")
				KEY_L: action("lore")
				KEY_O: action("settings")
		elif mode in ["loadout","forge"] and key in [KEY_LEFT,KEY_RIGHT]:
			action("page:-1" if key==KEY_LEFT else "page:1")
		elif mode=="lore":
			if key==KEY_UP: lore_index = posmod(lore_index-1,ENEMIES.size())
			if key==KEY_DOWN: lore_index = (lore_index+1)%ENEMIES.size()
		elif mode=="graduated" and key==KEY_ENTER: action("continue" if saved_run!="" else "endless")
		elif mode=="pause" and key==KEY_ENTER: action("resume")
		elif mode=="result" and key==KEY_ENTER: action("restart")

func can_spend(cost):
	if profile.cinders>=cost: return true
	alert_time = 1.4
	alert_text = "NEED %d MORE CINDERS" % (cost-profile.cinders)
	sound.play_fx("hurt")
	return false

func action(id: String):
	alert_time = 0
	buttons.clear()
	var parts = id.split(":")
	match parts[0]:
		"title","leave":
			if run_active and not sim.practice and sim.result!="": bank()
			if run_active and not sim.practice and sim.result=="":
				mode = "exit_run"
			else: to_title()
		"cancel_exit":
			closing_window = false
			mode = ("draft" if sim.draft_due else "pause") if run_active and not sim.practice else "title"
		"suspend":
			suspend()
			return
		"discard":
			to_title()
		"continue":
			continue_run()
			return
		"replace":
			var previous = saved_run
			set_slot("")
			if not save_profile():
				set_slot(previous)
				save_error()
				return
			begin_run()
		"arena":
			profile.arena = posmod(profile.arena+int(parts[1]),LEVELS.size())
		"train","endless","restart":
			var training = parts[0]=="train" or (parts[0]=="restart" and sim.practice)
			if not training and (saved_run!="" or (mode=="pause" and run_active)):
				mode = "replace_run"
				run_active = run_active and not sim.practice
				return
			begin_run(-1,training)
		"pick":
			if mode!="draft": return
			sim.choose_perk(offers[int(parts[1])])
			mode = "play"
			sim.tell(LEVELS[sim.level],1.2)
		"guide","forge","loadout","lore":
			mode = parts[0]; run_active = false
			page = 0
			if mode=="lore": lore_open = 0; lore_index = 0
		"settings":
			settings_from = mode; mode = "settings"; setting_tab = 0
		"settings_back": mode = settings_from
		"tab": setting_tab = int(parts[1])
		"resume": mode = "play"
		"entry": lore_index = int(parts[1])
		"page": page = posmod(page+int(parts[1]),4)
		"book_page": lore_index = 10 if lore_index<10 else 0
		"gear_tab":
			rope_tab = parts[1]=="rope"
			page = 0
		"gear":
			var i = int(parts[1])
			var owned = "rope_owned" if rope_tab else "stone_owned"
			var equipped = "rope_equipped" if rope_tab else "stone_equipped"
			if not (profile[owned] & (1<<i)):
				if not can_spend(GEAR_COSTS[i]): return
				profile.cinders -= GEAR_COSTS[i]
				profile[owned] |= 1<<i
			profile[equipped] = i
		"upgrade":
			var key = parts[1]
			if not TIERS.has(key): return
			var tier = profile[key]
			if tier>=PRICES.size() or not can_spend(upgrade_cost(TIERS.find(key),tier)): return
			profile.cinders -= upgrade_cost(TIERS.find(key),tier)
			profile[key] += 1
			alert_time = 1.1
			alert_text = "FORGED / TIER %d" % profile[key]
		"display_mode": profile.display_mode = (profile.display_mode+1)%3
		"resolution": profile.resolution = (profile.resolution+1)%4
		"fps": profile.fps_index = (profile.fps_index+1)%5
		"vsync": profile.vsync = not profile.vsync
		"effects": profile.effects = (profile.effects+1)%3
		"lighting","shake","show_fps": profile[parts[0]] = not profile[parts[0]]
		"preview":
			var cues = ["parry","hit","dash","heal","boss","forge"]
			sound.play_fx(cues[preview_index])
			preview_index = (preview_index+1)%cues.size()
			return
		"volume":
			var key = "music_volume" if parts[1]=="music" else "effects_volume"
			profile[key] = clampf(profile[key]+int(parts[2])*0.1,0,1)
		"quit": request_quit(); return
	if run_active: sim.profile.effects = profile.effects
	save_profile()
	if parts[0] in ["display_mode","resolution","fps","vsync","volume"]: apply_settings()
	if parts[0] in ["upgrade","gear","pick"]: sound.play_fx("forge")
	elif parts[0] not in ["train","endless","restart"]: sound.play_fx("menu")
	queue_redraw()
