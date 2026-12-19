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
	game.action("exp_menu")
	check(game.mode=="exp_menu","menu")
	game.exp_data().points = 10
	game.action("exp_skill:3")
	check((int(game.exp_data().skills)&8)!=0,"skill purchase")
	game.profile.cinders = 1000
	game.action("exp_relic:0")
	check(game.exp_data().relic==0,"relic purchase")
	for kind in range(9):
		game.exp_trial = 0
		game.exp_start(kind)
		check(game.exp_active and game.mode=="play","start %d" % kind)
		var guard = 0
		while game.exp_active and guard<15:
			guard += 1
			if game.mode=="exp_branch":
				game.action("exp_branch:0")
				continue
			if game.exp_boss_live: game.exp_boss.entity.hp = 0
			for e in game.sim.enemies.duplicate():
				if e.get("story_boss",false): continue
				var index = game.sim.enemies.find(e)
				if index>=0: game.sim.defeat(index,false)
			game.exp_wait = 0
			game.exp_physics(1.0/120,Vector2.ZERO,false,false)
		check(not game.exp_active and game.mode=="exp_results","complete %d" % kind)
	game.exp_start(7)
	game.exp_p1_down = true
	game.exp_p2 = game.sim.player
	game.exp_interact()
	check(not game.exp_p1_down and game.sim.hp==3,"coop revive")
	game.exp_finish(false)
	for trial in range(5):
		game.exp_trial = trial
		game.exp_start(4)
		for e in game.sim.enemies.duplicate():
			var index = game.sim.enemies.find(e)
			if index>=0: game.sim.defeat(index,false)
		check(game.sim.kill_kinds.size()==8,"all enemy types tracked")
		game.exp_finish(true)
	game.exp_editor_cells.clear()
	game.mode = "exp_editor"
	game.exp_editor_tool = 1
	game.exp_editor_click(game.EDIT_RECT.get_center()-Vector2(70,0))
	check(game.exp_editor_cells.size()==1,"editor placement")
	check(game.exp_validate_cells({"2,2":1,"0,0":1,"bad":2}).size()==1,"editor validation")
	game.exp_start(1)
	game.sim.parry()
	check(game.sim.parry_time>0 and not game.sim.parry(),"parry cooldown")
	game.exp_finish(false)
	game.profile.story_done = 31
	game.exp_start(9)
	check(game.ng_plus_active and game.story_active,"new game plus")
	game.story_chapter = 4
	game.story_complete()
	check(not game.ng_plus_active and bool(game.exp_data().ng),"new game plus record")
	game.sound.stop_all()
	game.set_process(false)
	game.set_physics_process(false)
	await create_timer(0.2).timeout
	game.queue_free()
	await process_frame
	print("Expedition failures: ",failures)
	quit(1 if failures else 0)
