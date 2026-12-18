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
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await capture(dir.path_join("splash.png"))
	game.finish_splash()
	game.intro = 2
	await capture(dir.path_join("title.png"))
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
	game.begin_run(0)
	game.sim.spawn_wave()
	await capture(dir.path_join("play.png"))
	game.sound.stop_all()
	game.set_process(false)
	await create_timer(0.2).timeout
	game.queue_free()
	await process_frame
	quit()
