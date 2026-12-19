extends "res://scripts/expedition_view.gd"

const Sound = preload("res://scripts/sound.gd")
const SAVE_PATH = "user://save.json"
var dash_pending = false
var initialized = false
var closing = false

func defaults() -> Dictionary:
	return {"best":0,"cinders":0,"unlocked":0,"level_best":[0,0,0,0,0],
		"dash_unlocked":false,"tutorial_complete":false,"stone_tier":0,"rope_tier":0,
		"stone_owned":1,"rope_owned":1,"stone_equipped":0,"rope_equipped":0,
		"endless_best":0,"discovered":0,"display_mode":0,"resolution":1,"fps_index":1,
		"vsync":false,"first_person":false,"effects":2,"lighting":true,"shake":true,"show_fps":false,
		"music_volume":0.48,"effects_volume":0.65,
		"story_unlocked":0,"story_done":0,"story_cp_chapter":-1,"story_cp_step":0,
		"story_journal":0,"story_endings":0,"story_weapon":0,"story_owned":1,
		"story_upgrade":0,"story_difficulty":1,"exp_progress":{}}

func _ready():
	get_tree().auto_accept_quit = false
	profile = defaults()
	load_profile()
	load_art()
	load_story_art()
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
	profile.dash_unlocked = true
	begin_run(0)
	sim.spawn_enemy(0,sim.player+Vector2(10,0),2)
	sim.tick(1.0/120,Vector2.RIGHT,true)
	ok = ok and sim.enemies.is_empty() and not sim.dash_ready
	sim.spawn_enemy(0,sim.player+Vector2(80,0),1)
	sim.defeat(0,false)
	ok = ok and sim.dash_ready
	begin_run(0,true)
	sim.spawn_wave()
	ok = ok and sim.wave==1 and sim.enemies.size()>0
	story_hub()
	story_begin(0)
	ok = ok and story_active and mode=="story_dialogue" and not sim.story_rope
	story_dialogue_next(true)
	ok = ok and story_stage().type=="visit"
	story_begin(2,2,true)
	story_interact() # The cradle is reached explicitly below.
	sim.player = sim.project_point(story_stage().pos,8)
	story_interact()
	story_dialogue_next(true)
	ok = ok and sim.story_rope and sim.story_dash
	story_begin(4,5,true)
	ok = ok and not story_boss.entity.is_empty() and story_art.has("boss_4")
	ok = ok and sound.tracks.size()==4 and sound.tracks[2].stream.get_length()>10 and sound.tracks[3].stream.get_length()>10
	ok = ok and story_art.portrait_2.get_width()==128
	story_begin(1,2,true)
	ok = ok and story_chapter==1 and fps.renderer!=null
	exp_start(0)
	ok = ok and exp_active and exp_boss_live
	exp_finish(false)
	ok = ok and mode=="exp_results"
	action("first_person")
	story_begin(0,1,true)
	ok = ok and profile.first_person and is_fps_play()
	sim.player = sim.project_point(story_stage().pos,8)
	story_interact()
	ok = ok and mode=="story_puzzle"
	print("CinderTether build verification: ", "PASS" if ok else "FAIL")
	sound.stop_all()
	set_process(false)
	set_physics_process(false)
	await get_tree().create_timer(0.2).timeout
	get_tree().quit(0 if ok else 1)

func load_profile():
	if test_mode(): return
	var data = {}
	if FileAccess.file_exists(SAVE_PATH):
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
		if parsed is Dictionary: data = parsed
	else:
		var old_path = OS.get_environment("LOCALAPPDATA").path_join("CinderTether/save.json")
		if FileAccess.file_exists(old_path):
			var old = JSON.parse_string(FileAccess.get_file_as_string(old_path))
			if old is Dictionary:
				var mapping = {"Best":"best","Cinders":"cinders","Unlocked":"unlocked","LevelBest":"level_best",
					"DashUnlocked":"dash_unlocked","TutorialComplete":"tutorial_complete",
					"StoneTier":"stone_tier","RopeTier":"rope_tier","StoneOwned":"stone_owned","RopeOwned":"rope_owned",
					"StoneEquipped":"stone_equipped","RopeEquipped":"rope_equipped","EndlessBest":"endless_best",
					"DiscoveredEnemies":"discovered","DisplayMode":"display_mode","Resolution":"resolution",
					"VSync":"vsync","Effects":"effects","Lighting":"lighting","Shake":"shake","ShowFps":"show_fps",
					"MusicVolume":"music_volume","Volume":"effects_volume"}
				for k in mapping:
					if old.has(k): data[mapping[k]] = old[k]
				if old.has("Fps") and CAPS.has(int(old.Fps)): data.fps_index = CAPS.find(int(old.Fps))
	for k in profile:
		if data.has(k): profile[k] = data[k]
	for k in ["best","cinders","unlocked","stone_tier","rope_tier","stone_owned","rope_owned","stone_equipped",
		"rope_equipped","endless_best","discovered","display_mode","resolution","fps_index","effects",
		"story_unlocked","story_done","story_cp_chapter","story_cp_step","story_journal","story_endings",
		"story_weapon","story_owned","story_upgrade","story_difficulty"]:
		profile[k] = int(profile[k])
	profile.story_unlocked = clampi(profile.story_unlocked,0,4)
	profile.story_cp_chapter = clampi(profile.story_cp_chapter,-1,4)
	profile.story_cp_step = maxi(0,profile.story_cp_step)
	profile.story_weapon = clampi(profile.story_weapon,0,2)
	profile.story_owned = (profile.story_owned & 7) | 1
	if not (profile.story_owned & (1<<profile.story_weapon)): profile.story_weapon = 0
	profile.story_upgrade = clampi(profile.story_upgrade,0,3)
	profile.story_difficulty = clampi(profile.story_difficulty,0,2)
	profile.unlocked = clampi(profile.unlocked,0,4)
	profile.resolution = clampi(profile.resolution,0,3)
	profile.display_mode = clampi(profile.display_mode,0,2)
	profile.fps_index = clampi(profile.fps_index,0,4)
	profile.effects = clampi(profile.effects,0,2)
	profile.stone_tier = clampi(profile.stone_tier,0,3)
	profile.rope_tier = clampi(profile.rope_tier,0,3)
	profile.stone_equipped = clampi(profile.stone_equipped,0,3)
	profile.rope_equipped = clampi(profile.rope_equipped,0,3)
	profile.stone_owned = (profile.stone_owned & 15) | 1
	profile.rope_owned = (profile.rope_owned & 15) | 1
	if not (profile.stone_owned & (1<<profile.stone_equipped)): profile.stone_equipped = 0
	if not (profile.rope_owned & (1<<profile.rope_equipped)): profile.rope_equipped = 0
	if not profile.level_best is Array or profile.level_best.size()!=5: profile.level_best = [0,0,0,0,0]
	for i in range(5): profile.level_best[i] = int(profile.level_best[i])

func save_profile():
	if test_mode(): return
	var f = FileAccess.open(SAVE_PATH,FileAccess.WRITE)
	if f: f.store_string(JSON.stringify(profile))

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

func begin_run(level: int, endless: bool = false, training: bool = false):
	fps.reset()
	story_active = false
	exp_active = false
	ng_plus_active = false
	selected_level = level
	sim.start(level,endless,training,profile)
	run_active = true
	dash_pending = false
	mode = "play"
	sound.target = 1

func movement_input() -> Vector2:
	var input = Vector2.ZERO
	if Input.is_physical_key_pressed(KEY_A): input.x -= 1
	if Input.is_physical_key_pressed(KEY_D): input.x += 1
	if Input.is_physical_key_pressed(KEY_W): input.y -= 1
	if Input.is_physical_key_pressed(KEY_S): input.y += 1
	return input

func fps_markers() -> Array:
	var markers = super.fps_markers()
	if is_exp_play():
		if not exp_terminal_used: markers.append([exp_terminal,"Relay"])
		if not exp_worker_saved: markers.append([exp_worker,"Worker"])
		if exp_kind in [6,8]: markers.append([exp_trader,"Trader"])
		if exp_kind==7: markers.append([exp_p2,"Player two"])
	return markers

func _physics_process(dt):
	if not initialized: return
	if mode=="story_secret":
		story_secret_tick(dt,movement_input())
		return
	if mode=="hub_play":
		if is_fps_play():
			prepare_fps()
			sim.tick(dt,fps.move_input(movement_input()),false,fps.forward())
		else: sim.tick(dt,movement_input(),false)
		return
	if mode!="play": return
	var input = movement_input()
	var was_exp = exp_active
	if was_exp:
		var attacking = story_attack_pending or Input.is_physical_key_pressed(KEY_J) or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
		if is_fps_play():
			prepare_fps()
			input = fps.move_input(input)
			fps.tick(dt,sim)
			exp_physics(dt,input,dash_pending,false,fps.forward())
			if attacking and exp_active: fps.fire(sim)
		else: exp_physics(dt,input,dash_pending,attacking)
		story_attack_pending = false
	elif is_fps_play():
		prepare_fps()
		input = fps.move_input(input)
		fps.tick(dt,sim)
		sim.tick(dt,input,dash_pending,fps.forward())
		if story_attack_pending or Input.is_physical_key_pressed(KEY_J) or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
			fps.fire(sim)
		story_attack_pending = false
	else:
		sim.tick(dt,input,dash_pending)
	dash_pending = false
	if story_active:
		story_tick(dt,false if is_fps_play() else Input.is_physical_key_pressed(KEY_J) or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT))
	for event in sim.events: sound.play_fx(event)
	sim.events.clear()
	if was_exp:
		if sim.dirty: sim.dirty = false; save_profile()
		return
	if sim.dirty:
		sim.dirty = false
		save_profile()
	if sim.result!="":
		if story_active and sim.result=="dead":
			story_fail()
		elif sim.result=="training_done":
			profile.tutorial_complete = true
			profile.dash_unlocked = true
			mode = "tutorial_done"
		else:
			profile.cinders += earned_result()
			profile.best = maxi(profile.best,sim.score)
			if sim.endless: profile.endless_best = maxi(profile.endless_best,sim.wave)
			else:
				profile.level_best[sim.level] = maxi(profile.level_best[sim.level],sim.score)
				if sim.result=="won": profile.unlocked = maxi(profile.unlocked,mini(4,sim.level+1))
			mode = "result"
		save_profile()

func _process(dt):
	if not initialized: return
	clock += dt
	exp_notice_time = maxf(0,exp_notice_time-dt)
	pointer = get_global_mouse_position()
	if not test_mode() and DisplayServer.get_name()!="headless":
		var desired = Input.MOUSE_MODE_CAPTURED if is_fps_play() else Input.MOUSE_MODE_VISIBLE
		if Input.mouse_mode!=desired: Input.mouse_mode = desired
	if mode=="splash":
		splash_time += dt
		if splash_time>=3.5: finish_splash()
	elif mode=="title": intro = minf(2,intro+dt)
	elif mode=="lore": lore_open = minf(1,lore_open+dt*1.8)
	elif mode=="story_dialogue": story_line_time += dt
	sound.target = 1 if mode in ["play","pause","result","tutorial_done"] or (mode=="settings" and settings_from=="pause") else 0
	if story_active and mode in ["story_dialogue","story_choice"]: sound.target = 1
	if exp_active: sound.target = 1
	var in_story_hub = mode in ["hub_play","story_hub_menu","story_chapters","story_forge","story_journal"] or (mode=="story_dialogue" and story_after=="hub")
	if in_story_hub: sound.target = 1
	sound.shuffle_gameplay = story_active or in_story_hub or exp_active or (run_active and sim.endless)
	sound.tension = 0
	if story_active and mode=="play":
		if story_stage().type=="boss": sound.tension = 2
		elif story_stage().type=="fight": sound.tension = 1
	queue_redraw()

func finish_splash():
	mode = "title"
	intro = 0

func _notification(what):
	if what==NOTIFICATION_WM_CLOSE_REQUEST and initialized:
		request_quit()

func request_quit():
	if closing: return
	closing = true
	if sound: sound.stop_all()
	await get_tree().create_timer(0.2).timeout
	get_tree().quit()

func _input(event):
	if not initialized: return
	if is_fps_play() and event is InputEventMouseMotion:
		if Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
			fps.yaw = wrapf(fps.yaw+event.screen_relative.x*0.0027,-PI,PI)
			fps.pitch = clampf(fps.pitch+event.screen_relative.y*0.0027,-0.55,0.55)
		return
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed:
		if mode=="exp_editor" and exp_editor_click(get_global_mouse_position()): return
		if mode=="splash": finish_splash(); return
		if mode=="play":
			if story_active or exp_active: story_attack_pending = true
			return
		for i in range(buttons.size()-1,-1,-1):
			if buttons[i].rect.has_point(get_global_mouse_position()):
				action(buttons[i].action)
				return
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_RIGHT and event.pressed and mode=="play" and sim.advanced:
		exp_special(3)
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var key = event.keycode
		if mode=="splash" and key in [KEY_ENTER,KEY_SPACE,KEY_ESCAPE]: finish_splash(); return
		if key==KEY_F11:
			profile.display_mode = 0 if profile.display_mode==2 else 2
			apply_settings(); save_profile(); return
		if mode=="story_puzzle":
			if key in [KEY_1,KEY_2,KEY_3,KEY_4]: story_puzzle_press(key-KEY_1)
			elif key==KEY_ESCAPE: mode = "play"
			return
		if mode=="story_dialogue":
			if key in [KEY_ENTER,KEY_SPACE]: story_dialogue_next()
			elif key==KEY_ESCAPE: story_dialogue_next(true)
			return
		if mode=="story_secret":
			if key==KEY_E: story_interact()
			elif key==KEY_ESCAPE: mode = "play"
			return
		if mode=="hub_play":
			if key==KEY_E: story_interact()
			elif key in [KEY_TAB,KEY_ESCAPE]: mode = "story_hub_menu"
			return
		if mode=="play":
			if key==KEY_ESCAPE: mode = "pause"; sound.play_fx("menu")
			elif key==KEY_SPACE: dash_pending = true
			elif story_active and key==KEY_E: story_interact()
			elif story_active and key==KEY_J: story_attack_pending = true
			elif exp_active and key==KEY_J: story_attack_pending = true
			elif (story_active or exp_active) and key in [KEY_C,KEY_X,KEY_V,KEY_K]:
				exp_special({KEY_C:0,KEY_X:1,KEY_V:2,KEY_K:3}[key])
			elif is_fps_play() and key in [KEY_Q,KEY_R]:
				cycle_fps()
				sound.play_fx("menu")
			elif exp_active and key==KEY_Q:
				exp_weapon_switch()
			elif exp_active and key==KEY_E: exp_interact()
			elif story_active and key==KEY_Q and story_has_rope():
				sim.story_rope = not sim.story_rope
				story_use_tether = sim.story_rope
				sound.play_fx("menu")
			return
		if mode.begins_with("exp_"):
			if key==KEY_ESCAPE:
				if exp_active and mode!="exp_branch": mode = "play"
				elif not exp_active: exp_go_menu("title" if mode=="exp_menu" else "exp_menu")
			return
		if mode.begins_with("story_"):
			if key==KEY_ESCAPE:
				if mode=="story_fail": story_action("story_exit")
				elif mode=="story_complete": story_action("story_finish_hub")
				elif mode=="story_hub_menu": story_action("story_hub_resume")
				else: story_action("story_hub_menu")
			elif key==KEY_ENTER:
				if mode=="story_fail": story_action("story_retry")
				elif mode=="story_complete": story_action("story_finish_hub")
			return
		if key==KEY_ESCAPE:
			match mode:
				"settings": action("settings_back")
				"pause": action("resume")
				"result": action("title" if sim.endless else "levels")
				_: action("title")
			return
		if mode=="title":
			match key:
				KEY_ENTER: action("levels")
				KEY_T: action("training")
				KEY_H: action("guide")
				KEY_L: action("lore")
				KEY_O: action("settings")
		elif mode=="lore":
			if key==KEY_UP: lore_index = posmod(lore_index-1,8)
			if key==KEY_DOWN: lore_index = (lore_index+1)%8
		elif mode=="levels":
			if key==KEY_UP: selected_level = maxi(0,selected_level-1)
			if key==KEY_DOWN: selected_level = mini(4,selected_level+1)
			if key==KEY_ENTER: action("enter_level")
		elif mode=="pause" and key==KEY_ENTER: action("resume")
		elif mode=="result" and key==KEY_ENTER: action("restart")
		elif mode=="tutorial_done" and key==KEY_ENTER: action("levels")

func action(id: String):
	if id.begins_with("exp_"):
		exp_action(id)
		sound.play_fx("menu")
		return
	if id.begins_with("story_"):
		story_action(id)
		sound.play_fx("menu")
		return
	var parts = id.split(":")
	match parts[0]:
		"title":
			mode = "title"; run_active = false; story_active = false; exp_active = false; ng_plus_active = false; intro = 2
		"levels":
			story_hub()
		"level": selected_level = int(parts[1])
		"enter_level":
			if selected_level<=profile.unlocked: begin_run(selected_level)
		"endless": begin_run(0,true)
		"training": begin_run(0,false,true)
		"guide","forge","loadout","lore":
			mode = parts[0]; run_active = false
			if mode=="lore": lore_open = 0; lore_index = 0
		"settings":
			settings_from = mode; mode = "settings"; setting_tab = 0
		"settings_back": mode = settings_from
		"tab": setting_tab = int(parts[1])
		"resume": mode = "play"
		"restart":
			if exp_active:
				exp_start(exp_kind)
			elif story_active:
				story_begin(story_chapter,story_step,story_replay)
			elif mode=="result" and sim.result=="won" and not sim.endless and sim.level<4:
				begin_run(sim.level+1)
			else: begin_run(sim.level,sim.endless,sim.training)
		"entry": lore_index = int(parts[1])
		"gear_tab": rope_tab = parts[1]=="rope"
		"gear":
			var i = int(parts[1])
			var owned = "rope_owned" if rope_tab else "stone_owned"
			var equipped = "rope_equipped" if rope_tab else "stone_equipped"
			if not (profile[owned] & (1<<i)):
				if profile.cinders<GEAR_COSTS[i]: return
				profile.cinders -= GEAR_COSTS[i]
				profile[owned] |= 1<<i
			profile[equipped] = i
		"upgrade":
			var key = "stone_tier" if parts[1]=="stone" else "rope_tier"
			var tier = int(profile[key])
			if tier>=3: return
			var cost = [100,250,500][tier]
			if profile.cinders<cost: return
			profile.cinders -= cost; profile[key] += 1
		"unlock_dash":
			if not profile.dash_unlocked and profile.cinders>=250:
				profile.cinders -= 250; profile.dash_unlocked = true
		"display_mode": profile.display_mode = (profile.display_mode+1)%3
		"resolution": profile.resolution = (profile.resolution+1)%4
		"fps": profile.fps_index = (profile.fps_index+1)%5
		"vsync": profile.vsync = not profile.vsync
		"effects": profile.effects = (profile.effects+1)%3
		"lighting","shake","show_fps","first_person": profile[parts[0]] = not profile[parts[0]]
		"volume":
			var key = "music_volume" if parts[1]=="music" else "effects_volume"
			profile[key] = clampf(profile[key]+int(parts[2])*0.1,0,1)
		"quit": request_quit(); return
	save_profile()
	if parts[0] in ["display_mode","resolution","fps","vsync","volume"]: apply_settings()
	sound.play_fx("menu")
	queue_redraw()
