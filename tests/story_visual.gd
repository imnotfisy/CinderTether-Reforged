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
	await capture(dir.path_join("splash.png"))
	game.finish_splash()
	game.story_hub()
	await capture(dir.path_join("hub.png"))
	game.action("story_hub_menu")
	await capture(dir.path_join("hub_menu.png"))
	game.story_begin(0)
	game.story_line_time = 10
	await capture(dir.path_join("dialogue.png"))
	game.story_dialogue_next(true)
	await capture(dir.path_join("objective.png"))
	game.story_step = 5
	game.story_enter_stage()
	game.sim.invulnerable = 100
	game.story_boss.cycle = 0.5
	await capture(dir.path_join("boss.png"))
	game.story_begin(4,6,false)
	await capture(dir.path_join("choice.png"))
	game.story_begin(2,1,false)
	game.sim.player = game.sim.project_point(game.StoryData.CHAPTERS[2].secret,8)
	game.story_interact()
	await capture(dir.path_join("secret.png"))
	game.begin_run(0,true)
	game.sim.result = "dead"
	game.mode = "result"
	await capture(dir.path_join("endless_result.png"))
	game.sound.stop_all()
	game.set_process(false)
	game.set_physics_process(false)
	await create_timer(0.2).timeout
	game.queue_free()
	await process_frame
	quit()
