extends SceneTree

var failures = 0

func check(ok: bool, label: String):
	if not ok:
		failures += 1
		printerr("FAIL: ",label)

func _initialize():
	call_deferred("run")

func run():
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.finish_splash()
	game.action("settings")
	game.action("first_person")
	check(game.profile.first_person,"settings toggle")
	game.action("settings_back")
	game.story_hub()
	check(game.is_fps_play(),"hub first person")
	game.story_begin(0,1,true)
	check(game.is_fps_play(),"campaign first person")
	game.sim.player = game.sim.project_point(game.story_stage().pos,8)
	game.story_interact()
	check(game.mode=="story_puzzle","objective puzzle")
	var p = game.signal_puzzle
	if p.kind==0:
		for i in range(3):
			for j in range(int(p.goal[i])): game.story_puzzle_press(i)
	elif p.kind==2:
		for i in p.sequence: game.story_puzzle_press(i)
	else:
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
	check(game.mode=="story_dialogue","puzzle advances story")
	game.story_dialogue_next(true)
	game.begin_run(0,true)
	check(game.is_fps_play(),"endless first person")
	game.exp_start(2)
	check(game.is_fps_play(),"expedition first person")
	game._physics_process(1.0/120)
	game.sim.enemies.clear()
	game.sim.spawn_enemy(4,game.sim.player+Vector2(60,0),20)
	var e = game.sim.enemies.back()
	e.pattern_clock = 0.001
	e.pattern_windup = true
	e.pattern_target = game.sim.player
	game.sim.tick(1.0/120,Vector2.ZERO,false)
	check(not game.sim.rings.is_empty(),"mortar attack")
	game.sound.stop_all()
	game.set_process(false)
	game.set_physics_process(false)
	await create_timer(0.2).timeout
	game.queue_free()
	await process_frame
	print("First-person story failures: ",failures)
	quit(1 if failures else 0)
