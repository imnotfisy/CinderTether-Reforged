extends SceneTree

func _initialize():
	call_deferred("run")

func capture(path: String):
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(path)

func run():
	var dir = OS.get_environment("CINDER_SCREEN_DIR")
	if dir.is_empty():
		quit(1)
		return
	OS.set_environment("CINDER_TEST","1")
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await capture(dir.path_join("splash.png"))
	game.finish_splash()
	game.intro = 2
	await capture(dir.path_join("title.png"))
	game.action("arena:1")
	await capture(dir.path_join("title2.png"))
	game.action("train")
	await capture(dir.path_join("training.png"))
	game.lesson.step = 5
	game.lesson.position_player(game.sim)
	game.lesson.timer = 1
	game.play_step(0.01,Vector2.ZERO,false)
	await capture(dir.path_join("parry.png"))
	game.action("title")
	game.action("forge")
	await capture(dir.path_join("forge.png"))
	game.action("guide")
	await capture(dir.path_join("guide.png"))
	game.action("loadout")
	await capture(dir.path_join("loadout.png"))
	game.action("title")
	game.action("settings")
	game.action("tab:1")
	await capture(dir.path_join("graphics.png"))
	game.action("settings_back")
	game.sim.profile = game.profile
	game.sim.discover(0)
	game.action("lore")
	game.lore_open = 1
	await capture(dir.path_join("lore.png"))
	game.profile.discovered = 4095
	game.lore_index = 11
	await capture(dir.path_join("veil.png"))
	game.set_physics_process(false)
	game.begin_run(0)
	game.sim.spawn_wave()
	await capture(dir.path_join("play.png"))
	game.sim.rng.seed = 561
	game.profile.dash_unlocked = true
	game.profile.stone_equipped = 4
	game.profile.rope_equipped = 2
	game.begin_run()
	game.sim.wave = 7
	game.sim.spawn_wave()
	for j in range(445):
		game.sim.tick(1.0/120,Vector2.RIGHT.rotated(j/38.0),false)
	await capture(dir.path_join("action.png"))
	game.begin_run(4)
	game.sim.enemies.clear()
	game.sim.wave = 9
	game.sim.message_time = 0
	game.sim.dash_ready = true
	game.profile.dash_unlocked = true
	for i in range(12):
		game.sim.spawn_enemy(i,game.sim.player+Vector2(cos(i*TAU/12)*132,sin(i*TAU/12)*78),6)
		var e = game.sim.enemies.back()
		e.birth = 0
		e.wind = 0.4 if i in [8,10] else 0.0
		e.dir = (game.sim.player-e.pos).normalized()
	await capture(dir.path_join("mob.png"))
	game.action("leave")
	await capture(dir.path_join("exit.png"))
	game.action("suspend")
	await capture(dir.path_join("saved.png"))
	game.action("continue")
	await capture(dir.path_join("resume.png"))
	game.mode = "draft"
	game.offers = [2,3,6]
	await capture(dir.path_join("draft.png"))
	game.mode = "result"
	await capture(dir.path_join("result.png"))
	game.action("loadout")
	game.page = 3
	await capture(dir.path_join("gems.png"))
	game.rope_tab = true
	await capture(dir.path_join("ropes.png"))
	game.action("lore")
	game.profile.discovered = (1<<19)-1
	game.lore_open = 1
	for id in [3,14,16,17,18]:
		game.lore_index = id
		await capture(dir.path_join("boss%d.png" % id))
	game.sound.stop_all()
	game.set_process(false)
	await create_timer(0.2).timeout
	game.queue_free()
	await process_frame
	quit()
