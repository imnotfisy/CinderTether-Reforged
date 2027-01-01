extends SceneTree

func _initialize():
	call_deferred("run")

func run():
	OS.set_environment("CINDER_TEST","1")
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.finish_splash()
	game.begin_run(0)
	game.sim.between = 1000
	for i in range(26):
		game.sim.spawn_enemy(i%12,Vector2(360,210)+Vector2.RIGHT.rotated(i*TAU/26)*100,10)
	game.sim.invulnerable = 1000
	Engine.max_fps = 0
	if DisplayServer.get_name()!="headless":
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	for i in range(30): await RenderingServer.frame_post_draw
	var start = Time.get_ticks_usec()
	var calls = 0.0
	for i in range(240):
		await RenderingServer.frame_post_draw
		calls += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
	var seconds = (Time.get_ticks_usec()-start)/1000000.0
	print("26-enemy rendering test: %.1f FPS, %.2f ms/frame, %.1f draw calls/frame" %
		[240/seconds,seconds*1000/240,calls/240])
	game.sound.stop_all()
	game.set_process(false)
	await create_timer(0.2).timeout
	game.queue_free()
	await process_frame
	quit()
