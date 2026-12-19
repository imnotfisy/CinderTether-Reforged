extends SceneTree

func _initialize():
	call_deferred("run")

func capture(path: String):
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(path)

func run():
	var dir = OS.get_environment("CINDER_SCREEN_DIR")
	if dir.is_empty(): quit(1); return
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.finish_splash()
	game.action("exp_menu")
	await capture(dir.path_join("expeditions.png"))
	game.action("exp_modes")
	await capture(dir.path_join("modes.png"))
	game.exp_start(6)
	game.sim.invulnerable = 100
	await capture(dir.path_join("foundry.png"))
	game.exp_finish(false)
	game.story_begin(1,2,true)
	game.mode = "play"
	game.sim.invulnerable = 100
	game.fps.weapon = 3
	await capture(dir.path_join("scatter.png"))
	game.sound.stop_all()
	game.set_process(false)
	game.set_physics_process(false)
	await create_timer(0.2).timeout
	game.queue_free()
	await process_frame
	quit()
