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
	game.story_begin(1,2,true)
	check(game.is_fps_play(),"chapter two first person")
	game.fps.yaw = PI/2
	check(game.fps.move_input(Vector2.UP).distance_to(Vector2.DOWN)<0.01,"relative movement")
	var view = game.fps.renderer
	var hit = view.ray_box(Vector2.ZERO,Vector2.RIGHT,Rect2(10,-2,4,4))
	check(absf(hit.x-10)<0.01,"ray intersection")
	game.fps.reset()
	game.fps.cycle()
	game.fps.cycle()
	game.sim.enemies.clear()
	game.sim.aim = Vector2.RIGHT
	game.sim.spawn_enemy(0,game.sim.player+Vector2(40,0),20)
	var hp = game.sim.enemies[0].hp
	check(game.fps.fire(game.sim),"pulse fires")
	check(game.sim.enemies[0].hp<hp,"pulse damage")
	check(not game.fps.fire(game.sim),"fire cooldown")
	game.fps.cycle()
	check(game.fps.weapon==3,"scatter selected")
	var dir = OS.get_environment("CINDER_SCREEN_DIR")
	if not dir.is_empty():
		game.fps.reset()
		game.sim.story_rope = true
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(dir.path_join("fps.png"))
	game.sound.stop_all()
	game.set_process(false)
	game.set_physics_process(false)
	await create_timer(0.2).timeout
	game.queue_free()
	await process_frame
	print("FPS failures: ",failures)
	quit(1 if failures else 0)
