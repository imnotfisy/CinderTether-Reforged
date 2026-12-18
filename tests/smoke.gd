extends SceneTree

var failures = 0

func check(ok: bool, label: String):
	if not ok:
		printerr("FAIL: ",label)
		failures += 1

func _initialize():
	call_deferred("run")

func run():
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	check(game.mode=="splash","splash")
	var label_image: Image = game.text_texture("EQUIP").get_image()
	check(label_image != null and label_image.get_size()==Vector2i(30,8),"label texture size")
	if label_image:
		check(label_image.get_pixel(0,0).a>0.9 and label_image.get_pixel(6,0).a<0.1
			and label_image.get_pixel(7,0).a>0.9 and label_image.get_pixel(12,0).a>0.9
			and label_image.get_pixel(16,0).a>0.9,"pixel glyphs")
	game.finish_splash()
	game.action("lore")
	game.sim.profile = game.profile
	game.sim.discover(4)
	game.action("entry:4")
	check(game.mode=="lore" and game.lore_index==4 and (game.profile.discovered & 16)!=0,"lore")
	game.action("title")
	game.action("settings")
	game.action("vsync")
	check(game.profile.vsync,"vsync")
	game.action("vsync")
	game.action("settings_back")
	game.profile.dash_unlocked = true
	game.begin_run(0)
	var sim = game.sim
	check(sim.rope.size()==12 and sim.pillars.size()>0,"arena")
	sim.spawn_enemy(0,sim.player+Vector2(10,0),2)
	sim.tick(1.0/120,Vector2.RIGHT,true)
	check(sim.enemies.is_empty() and not sim.dash_ready,"dash kill")
	sim.spawn_enemy(0,sim.player+Vector2(80,0),1)
	sim.defeat(0,false)
	check(sim.dash_ready,"stone recharge")
	sim.spawn_enemy(7,sim.player+Vector2(60,0),1)
	sim.defeat(0,false)
	check(sim.enemies.size()==2 and sim.enemies[0].kind==5,"splitter")
	game.begin_run(0,true)
	sim.spawn_wave()
	check(sim.wave==1 and sim.enemies.size()>0,"endless")
	game.begin_run(0,false,true)
	for i in range(180): sim.tick(1.0/120,Vector2.RIGHT,false)
	check(sim.training_step==1,"tutorial movement")
	sim.tick(1.0/120,Vector2.RIGHT,true)
	sim.enemies[0].pos = sim.player
	sim.tick(1.0/120,Vector2.RIGHT,false)
	check(sim.training_step==3 and sim.enemies.size()==1,"tutorial dash target")
	sim.rope[11] = sim.enemies[0].pos
	sim.stone_speed = 100
	sim.update_enemies(1.0/120)
	check(sim.result=="training_done","tutorial completion")
	game.begin_run(4)
	var start = Time.get_ticks_usec()
	sim.between = 0
	sim.spawn_wave()
	for i in range(1200):
		sim.invulnerable = 100
		sim.tick(1.0/120,Vector2.RIGHT.rotated(i*0.03),false)
	var ms = (Time.get_ticks_usec()-start)/1000.0
	check(sim.player.is_finite() and sim.rope[11].is_finite(),"finite physics")
	print("Simulation: 1200 ticks in %.1f ms" % ms)
	game.action("title")
	game.sound.stop_all()
	game.set_process(false)
	await create_timer(0.2).timeout
	game.queue_free()
	await process_frame
	await process_frame
	print("Smoke failures: ",failures)
	quit(1 if failures else 0)
