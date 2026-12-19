extends SceneTree

var failures = 0

func check(ok: bool, label: String):
	if not ok:
		failures += 1
		printerr("FAIL: ",label)

func _initialize():
	call_deferred("run")

func solve_puzzle(game):
	var p = game.signal_puzzle
	if p.kind==0:
		for i in range(3):
			for j in range(int(p.goal[i])): game.story_puzzle_press(i)
	elif p.kind==1:
		for mask in range(1,8):
			var state = [0,0,0]
			for i in range(3):
				if mask & (1<<i):
					for j in range(3):
						if absi(i-j)<=1: state[j] = 1-int(state[j])
			if state==p.goal:
				for i in range(3):
					if mask & (1<<i): game.story_puzzle_press(i)
				break
	else:
		for i in p.sequence: game.story_puzzle_press(i)

func run():
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.finish_splash()
	game.action("levels")
	check(game.mode=="hub_play" and game.sim.story_mode,"campaign hub")
	game.action("story_hub_menu")
	game.action("story_difficulty")
	check(game.profile.story_difficulty==2,"difficulty")
	game.action("story_difficulty")
	game.profile.cinders = 2000
	game.action("story_forge")
	game.action("story_weapon:1")
	game.action("story_upgrade")
	check(game.profile.story_weapon==1 and game.profile.story_upgrade==1,"forge")
	game.story_begin(0)
	game.story_dialogue_next(true)
	game.sim.enemies.clear()
	game.sim.aim = Vector2.RIGHT
	game.sim.spawn_enemy(0,game.sim.player+Vector2(14,0),3)
	var target = game.sim.enemies.back()
	var old_hp = target.hp
	check(game.sim.try_melee() and target.hp<old_hp,"melee damage")
	check(not game.sim.try_melee(),"melee cooldown")
	game.story_begin(0,5,true)
	check(game.sim.story_rope,"flail available at first boss")
	game.sim.story_rope = false
	game.story_boss.entity.vulnerable = false
	game.sim.aim = game.sim.unit(game.story_boss.entity.pos-game.sim.player)
	game.sim.player = game.story_boss.entity.pos-game.sim.aim*15
	old_hp = game.story_boss.entity.hp
	game.sim.try_melee()
	check(game.story_boss.entity.hp==old_hp,"boss guard")
	game.sim.melee_cooldown = 0
	game.story_boss.entity.vulnerable = true
	game.sim.try_melee()
	check(game.story_boss.entity.hp<old_hp,"boss opening")
	game.sim.story_rope = true
	game.story_boss.cycle = 2.0
	game.story_boss.entity.lock = 0
	game.sim.stone_speed = 100
	game.sim.rope[game.sim.LINKS] = game.story_boss.entity.pos
	old_hp = game.story_boss.entity.hp
	game.story_boss.tick(1.0/120)
	check(game.story_boss.entity.hp<old_hp,"flail damages first boss")
	for ch in range(5):
		game.story_begin(ch,0,false)
		check(not game.sim.story_rope if ch==0 else game.sim.story_rope,"starting flail gate %d" % ch)
		var guard = 0
		while game.story_active and guard<30:
			guard += 1
			match game.mode:
				"story_dialogue": game.story_dialogue_next(true)
				"story_choice": game.action("story_choice:1")
				"play":
					var stage = game.story_stage()
					match stage.type:
						"visit","unlock":
							game.sim.player = game.sim.project_point(stage.pos,8)
							game.story_interact()
							if game.mode=="story_puzzle": solve_puzzle(game)
							check(game.mode=="story_dialogue","objective %d" % ch)
						"fight":
							while not game.sim.enemies.is_empty():
								game.sim.defeat(game.sim.enemies.size()-1,false)
							game.story_tick(1.0/120,false)
						"boss":
							check(not game.story_boss.entity.is_empty(),"boss spawn %d" % ch)
							game.story_boss.entity.hp = 0
							game.story_tick(1.0/120,false)
						_:
							check(false,"unexpected stage %s" % stage.type)
							break
				_:
					check(false,"unexpected mode %s" % game.mode)
					break
		check(game.mode=="story_complete","chapter completion %d" % ch)
		check((game.profile.story_done & (1<<ch))!=0,"chapter saved %d" % ch)
		game.action("story_finish_hub")
	check(game.profile.story_done==31 and game.profile.story_endings==2,"ending saved")
	game.story_begin(0,0,true)
	var cp = game.profile.story_cp_chapter
	game.story_dialogue_next(true)
	var secret = game.sim.project_point(game.StoryData.CHAPTERS[0].secret,8)
	game.sim.player = secret
	game.story_interact()
	check(game.mode=="story_secret","secret entrance")
	game.story_secret_pos = Vector2(335,155)
	game.story_interact()
	check((game.profile.story_journal & (1<<5))!=0,"secret record")
	game.action("story_secret_exit")
	game.action("story_retry")
	check(game.story_active and game.profile.story_cp_chapter==cp,"replay checkpoint isolation")
	game.begin_run(0,true)
	game.mode = "result"
	var escape = InputEventKey.new()
	escape.keycode = KEY_ESCAPE
	escape.pressed = true
	game._input(escape)
	check(game.mode=="title" and not game.run_active,"endless result escape returns to main menu")
	game.sound.stop_all()
	game.set_process(false)
	game.set_physics_process(false)
	await create_timer(0.2).timeout
	game.queue_free()
	await process_frame
	print("Story failures: ",failures)
	quit(1 if failures else 0)
