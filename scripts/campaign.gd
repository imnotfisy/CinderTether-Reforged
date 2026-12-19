extends "res://scripts/view.gd"

const StoryData = preload("res://scripts/story_data.gd")
const Boss = preload("res://scripts/story_boss.gd")
const FPS = preload("res://scripts/fps_controller.gd")
var fps = FPS.new()
const SignalPuzzle = preload("res://scripts/signal_puzzle.gd")
var signal_puzzle = SignalPuzzle.new()
var story_puzzle_done: Dictionary = {}
var story_puzzle_key = ""
var story_puzzle_secret = false
var ng_plus_active = false
const HUB_POINTS = [Vector2(265,175),Vector2(440,150),Vector2(435,285),Vector2(360,130),Vector2(285,295),Vector2(225,250)]
const HUB_LABELS = ["Vela","Iven","Ash","Expedition gate","Archive","Mara"]
var sound
var story_active = false
var story_chapter = 0
var story_step = 0
var story_replay = false
var story_use_tether = true
var story_boss = Boss.new()
var story_lines = []
var story_line = 0
var story_line_time = 0.0
var story_scene = ""
var story_after = ""
var story_secret_pos = Vector2(82,160)
var story_secret_velocity = Vector2.ZERO
var story_secret_taken = false
var story_journal_index = 0
var story_attack_pending = false
var story_interact_pending = false
var story_art = {}
var story_hazard_clock = 0.0
var story_hazard_pos = Vector2.ZERO

func save_profile():
	pass # Implemented by the game controller.

func load_story_art():
	for i in range(7): story_art["portrait_%d" % i] = load("res://assets/story/portrait_%d.png" % i)
	for i in range(5): story_art["boss_%d" % i] = load("res://assets/story/boss_%d.png" % i)

func story_stage() -> Dictionary:
	return StoryData.CHAPTERS[story_chapter].stages[story_step]

func story_has_rope() -> bool:
	return story_chapter>0 or story_step>=5

func story_has_dash() -> bool:
	return story_chapter>1 or (story_chapter==1 and story_step>=6)

func setup_story_sim():
	sim.story_mode = true
	sim.advanced = true
	sim.story_difficulty = profile.story_difficulty
	sim.story_rope = story_active and story_has_rope()
	sim.story_dash = story_active and story_has_dash()
	sim.dash_ready = sim.story_dash
	sim.melee_weapon = profile.story_weapon
	sim.melee_tier = profile.story_upgrade

func story_begin(chapter: int, step: int = 0, replay: bool = false):
	story_active = true
	story_chapter = clampi(chapter,0,4)
	story_step = clampi(step,0,StoryData.CHAPTERS[story_chapter].stages.size()-1)
	fps.reset()
	if not story_has_rope(): fps.weapon = 1
	story_puzzle_done.clear()
	story_replay = replay
	story_use_tether = true
	selected_level = story_chapter
	sim.start(story_chapter,false,false,profile)
	setup_story_sim()
	if has_method("apply_exp_loadout"): call("apply_exp_loadout")
	run_active = true
	story_enter_stage()

func is_fps_play() -> bool:
	return (run_active and profile.get("first_person",false) and mode in ["play","hub_play"]) or (story_active and story_chapter==1 and mode=="play")

func fps_markers() -> Array:
	var markers = []
	if mode=="hub_play":
		for i in range(HUB_POINTS.size()):
			if i!=5 or (profile.story_done & 1):
				markers.append([sim.project_point(HUB_POINTS[i],8),HUB_LABELS[i]])
	elif story_active and mode=="play":
		var stage = story_stage()
		if stage.type in ["visit","unlock"]:
			markers.append([sim.project_point(stage.pos,8),str(stage.label)])
		if not (profile.story_journal & (1<<(story_chapter+5))):
			markers.append([sim.project_point(StoryData.CHAPTERS[story_chapter].secret,8),"Hidden seam"])
	return markers

func fps_allowed() -> Array:
	if mode=="hub_play": return [0]
	if story_active:
		if story_chapter>=1: return [0,1,2,3]
		return [0,1] if story_has_rope() else [1]
	if has_method("is_exp_play") and call("is_exp_play"):
		return [2,3,0,1] if int(profile.exp_progress.get("character",0))==1 else [0,1]
	return [0]

func prepare_fps():
	var allowed = fps_allowed()
	if not fps.weapon in allowed: fps.weapon = allowed[0]

func cycle_fps():
	var allowed = fps_allowed()
	fps.weapon = allowed[(allowed.find(fps.weapon)+1)%allowed.size()]
	fps.cooldown = 0
	if story_active: story_use_tether = fps.weapon==0

func story_puzzle_open(key: String, secret: bool):
	story_puzzle_key = key
	story_puzzle_secret = secret
	signal_puzzle.begin(story_chapter*19+story_step*7+(1 if secret else 0)+2)
	mode = "story_puzzle"

func story_puzzle_press(index: int):
	if mode!="story_puzzle" or not signal_puzzle.press(index): return
	story_puzzle_done[story_puzzle_key] = true
	mode = "play"
	if story_puzzle_secret:
		profile.story_journal |= 1<<(story_chapter+5)
		save_profile()
		sim.tell("Hidden archive recovered",2)
	else:
		story_interact()

func story_checkpoint():
	if story_active and not story_replay:
		profile.story_cp_chapter = story_chapter
		profile.story_cp_step = story_step
		save_profile()

func story_enter_stage():
	story_checkpoint()
	sim.enemies.clear()
	sim.bolts.clear()
	sim.rings.clear()
	sim.particles.clear()
	sim.result = ""
	story_hazard_clock = 0
	if story_chapter==0 and story_step==5: fps.weapon = 0
	sim.story_rope = story_has_rope() and story_use_tether
	sim.story_dash = story_has_dash()
	if sim.story_dash: sim.dash_ready = true
	var stage = story_stage()
	mode = "play"
	match stage.type:
		"talk":
			story_dialogue(stage.scene,stage.lines,"advance")
		"fight":
			var center_pos: Vector2 = sim.project_point(stage.pos,12)
			for i in range(stage.kinds.size()):
				var p = sim.project_point(center_pos+Vector2.RIGHT.rotated(i*TAU/stage.kinds.size())*75,15)
				var kind = stage.kinds[i]
				var hp = sim.health(kind,story_chapter+1)*[0.8,1.0,1.22][sim.story_difficulty]
				if ng_plus_active: hp *= 1.5
				sim.spawn_enemy(kind,p,hp)
			sim.tell(stage.label,2)
		"boss":
			story_boss.start(sim,story_chapter)
			if ng_plus_active:
				story_boss.entity.hp *= 1.4
				story_boss.entity.max_hp = story_boss.entity.hp
			sim.tell(StoryData.BOSSES[story_chapter],2)
		"choice":
			mode = "story_choice"
		_:
			sim.tell(stage.label,2)

func story_advance():
	story_step += 1
	if story_step>=StoryData.CHAPTERS[story_chapter].stages.size():
		story_complete()
	else:
		story_enter_stage()

func story_complete():
	if ng_plus_active:
		if story_chapter<4:
			story_begin(story_chapter+1,0,true)
			return
		ng_plus_active = false
		if has_method("record_ng_complete"): call("record_ng_complete")
	if not story_replay:
		var bit = 1<<story_chapter
		if not (profile.story_done & bit):
			profile.cinders += 150+story_chapter*50+sim.earned
		profile.story_done |= bit
		profile.story_unlocked = maxi(profile.story_unlocked,mini(4,story_chapter+1))
		profile.story_cp_chapter = -1
		profile.story_cp_step = 0
		save_profile()
	story_active = false
	mode = "story_complete"

func story_dialogue(scene_name: String, lines: Array, after: String):
	story_scene = scene_name
	story_lines = lines
	story_line = 0
	story_line_time = 0
	story_after = after
	mode = "story_dialogue"

func story_dialogue_end():
	match story_after:
		"advance": story_advance()
		"hub": mode = "hub_play"
		_: mode = "play"

func story_dialogue_next(skip: bool = false):
	if skip:
		story_dialogue_end()
		return
	var length = str(story_lines[story_line][1]).length()
	if int(story_line_time*42)<length:
		story_line_time = (length+1)/42.0
	elif story_line+1<story_lines.size():
		story_line += 1
		story_line_time = 0
	else:
		story_dialogue_end()

func story_hub():
	story_active = false
	fps.reset()
	sim.start(1,false,false,profile)
	sim.story_mode = true
	run_active = true
	mode = "hub_play"

func story_target() -> Dictionary:
	if mode=="hub_play":
		var best = 24.0
		var idx = -1
		for i in range(HUB_POINTS.size()):
			if i==5 and not (profile.story_done & 1): continue
			var p = sim.project_point(HUB_POINTS[i],8)
			var d = sim.player.distance_to(p)
			if d<best: best = d; idx = i
		if idx>=0: return {"pos":sim.project_point(HUB_POINTS[idx],8),"label":HUB_LABELS[idx],"hub":idx}
		return {}
	if not story_active or mode!="play": return {}
	var stage = story_stage()
	if stage.type in ["visit","unlock"]:
		var p = sim.project_point(stage.pos,8)
		if sim.player.distance_to(p)<25: return {"pos":p,"label":stage.label,"main":true}
	var secret = sim.project_point(StoryData.CHAPTERS[story_chapter].secret,8)
	if sim.player.distance_to(secret)<22: return {"pos":secret,"label":"Inspect the hidden seam","secret":true}
	return {}

func story_interact():
	if mode=="story_secret":
		if story_secret_pos.distance_to(Vector2(335,155))<25:
			story_secret_taken = true
			profile.story_journal |= 1<<(story_chapter+5)
			save_profile()
			sound.play_fx("heal")
		elif story_secret_pos.distance_to(Vector2(75,155))<25:
			mode = "play"
		return
	var target = story_target()
	if target.is_empty(): return
	if target.has("hub"):
		match int(target.hub):
			0: story_npc(0)
			1: story_npc(1)
			2: story_npc(2)
			3: mode = "story_chapters"
			4: mode = "story_journal"
			5: story_npc(5)
	elif target.get("secret",false):
		if profile.get("first_person",false):
			if profile.story_journal & (1<<(story_chapter+5)):
				sim.tell("Archive already recovered",2)
			else: story_puzzle_open("secret",true)
			return
		story_secret_pos = Vector2(82,160)
		story_secret_velocity = Vector2.ZERO
		story_secret_taken = bool(profile.story_journal & (1<<(story_chapter+5)))
		mode = "story_secret"
	elif target.get("main",false):
		var stage = story_stage()
		var key = "stage_%d" % story_step
		if stage.type=="visit" and not story_puzzle_done.has(key):
			story_puzzle_open(key,false)
			return
		if stage.has("journal"):
			profile.story_journal |= 1<<int(stage.journal)
			save_profile()
		if stage.type=="unlock":
			sim.story_rope = true
		story_dialogue(stage.label,stage.lines,"advance")

func story_npc(index: int):
	var lines = []
	match index:
		0:
			lines = [["VELA","The forge is yours to use. Pick a tool that suits your rhythm."],
				["VELA","The maul is slower. The batons reward a quick step."]]
		1:
			lines = [["IVEN","I keep the records here. Look for seams in the walls out there."],
				["IVEN","The workers left notes in the places the Overseer forgot."]]
		2:
			lines = [["ASH","A good runner knows when to turn back."],["RUNNER","And when not to."]]
			if profile.story_unlocked<3:
				lines = [["IVEN","This relay is quiet. Someone left a signal on it years ago."],
					["IVEN","Perhaps the maze will tell us who."]]
		5:
			lines = [["MARA","The forge is warm again. I owe you a set of tools."],
				["RUNNER","Keep them ready. There are still people out there."]]
	story_dialogue(HUB_LABELS[index].to_upper(),lines,"hub")

func story_tick(dt: float, attack_held: bool):
	if not story_active or mode!="play" or sim.result!="": return
	if attack_held or story_attack_pending:
		sim.try_melee()
	story_attack_pending = false
	var stage = story_stage()
	if story_chapter>=3 and stage.type in ["fight","boss"]:
		var interval = 4.4 if story_chapter==3 else 3.7
		var old_clock = story_hazard_clock
		story_hazard_clock += dt
		if old_clock==0 or story_hazard_clock>=interval:
			story_hazard_clock = 0.001
			story_hazard_pos = sim.project_point(Vector2(360,210)+Vector2.RIGHT.rotated(
				float(sim.rng.randf())*TAU)*100,8)
		if old_clock<interval-0.8 and story_hazard_clock>=interval-0.8:
			sim.rings.append({"pos":story_hazard_pos,"radius":0.0,"hit":false})
			sim.events.append("bolt")
	if stage.type=="boss":
		if story_boss.tick(dt):
			story_advance()
	elif stage.type=="fight" and sim.enemies.is_empty():
		story_advance()

func story_fail():
	mode = "story_fail"
	story_checkpoint()

func story_secret_tick(dt: float, input: Vector2):
	if input.length_squared()>1: input = input.normalized()
	story_secret_velocity += input*400*dt
	story_secret_velocity *= exp(-4*dt)
	story_secret_velocity = story_secret_velocity.limit_length(110)
	story_secret_pos += story_secret_velocity*dt
	story_secret_pos.x = clampf(story_secret_pos.x,60,420)
	story_secret_pos.y = clampf(story_secret_pos.y,105,205)

func story_action(id: String):
	var parts = id.split(":")
	match parts[0]:
		"story_puzzle_press": story_puzzle_press(int(parts[1]))
		"story_puzzle_cancel": mode = "play"
		"story_hub": story_hub()
		"story_hub_menu": mode = "story_hub_menu"
		"story_hub_resume":
			if run_active and sim.story_mode and not story_active: mode = "hub_play"
			else: story_hub()
		"story_chapters": mode = "story_chapters"
		"story_continue":
			var ch = int(profile.story_cp_chapter)
			if ch>=0: story_begin(ch,int(profile.story_cp_step),false)
			else: story_begin(profile.story_unlocked,0,false)
		"story_start":
			var ch = int(parts[1])
			if ch<=profile.story_unlocked:
				story_begin(ch,0,bool(profile.story_done & (1<<ch)))
		"story_next": story_dialogue_next()
		"story_skip": story_dialogue_next(true)
		"story_npc": story_npc(int(parts[1]))
		"story_interact": story_interact()
		"story_secret_exit": mode = "play"
		"story_journal": mode = "story_journal"; story_journal_index = 0
		"story_journal_entry": story_journal_index = int(parts[1])
		"story_forge": mode = "story_forge"
		"story_weapon":
			var i = int(parts[1])
			if not (profile.story_owned & (1<<i)):
				if profile.cinders<StoryData.COSTS[i]: return
				profile.cinders -= StoryData.COSTS[i]
				profile.story_owned |= 1<<i
			profile.story_weapon = i
			save_profile()
		"story_upgrade":
			if profile.story_upgrade<3:
				var cost = 150*(profile.story_upgrade+1)
				if profile.cinders>=cost:
					profile.cinders -= cost
					profile.story_upgrade += 1
					save_profile()
		"story_difficulty":
			profile.story_difficulty = (profile.story_difficulty+1)%3
			save_profile()
		"story_choice":
			var choice = int(parts[1])
			profile.story_endings |= 1<<choice
			save_profile()
			story_dialogue("THE CORE / "+StoryData.ENDINGS[choice][0],
				[["RUNNER",StoryData.ENDINGS[choice][1]]],"advance")
		"story_retry": story_begin(story_chapter,story_step,story_replay)
		"story_exit":
			story_checkpoint()
			ng_plus_active = false
			story_hub()
		"story_finish_hub": story_hub()
	queue_redraw()
