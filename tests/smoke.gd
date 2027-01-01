extends SceneTree

var failures = 0

func check(ok: bool, label: String):
	if not ok:
		printerr("FAIL: ",label)
		failures += 1

func _initialize():
	call_deferred("run")

func run():
	OS.set_environment("CINDER_TEST","1")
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
	game.set_physics_process(false)
	game.action("title")
	game.import_profile({"stone_tier":3.0,"rope_owned":15,"rope_equipped":3,"cinders":50000,"story_done":15})
	check(game.profile.rope_equipped==3 and not game.profile.has("story_done"),"legacy profile")
	for k in game.TIERS:
		for i in range(6): game.action("upgrade:"+k)
		check(game.profile[k]==5,"upgrade cap "+k)
	for t in ["stone","rope"]:
		game.action("gear_tab:"+t)
		for i in range(6): game.action("gear:%d" % i)
		check(game.profile[t+"_equipped"]==5,"equipment "+t)
	game.profile = game.defaults()
	game.action("endless")
	var s = game.sim
	s.rng.seed = 569
	for w in range(1,32):
		s.spawn_wave()
		check(s.boss_alive==(w%6==0),"boss cadence")
		for e in s.enemies:
			check(e.pos.distance_to(s.player)>=100,"safe spawn")
			check(s.project_point(e.pos,s.RADII[e.kind]).distance_to(e.pos)<0.05,"valid spawn")
		while not s.enemies.is_empty(): s.defeat(0,false)
		game._physics_process(1.0/120)
		check(s.cleared==w and game.profile.dash_unlocked,"clear and dash")
		check(game.profile.cinders==s.earned,"bank")
		if w%3==0:
			check(game.mode=="draft" and game.offers.size()==3,"draft")
			game.action("pick:1")
			check(game.mode=="play" and not s.draft_due,"pick")
		check(s.level==(w/6)%5,"arena rotation")
	s.spawn_enemy(0,s.player+Vector2.RIGHT*12,3)
	s.enemies.back().birth = 0
	s.tick(1.0/120,Vector2.RIGHT,true)
	check(not s.dash_ready and s.enemies.is_empty(),"dash kill never refunds")
	s.spawn_enemy(0,s.player+Vector2.RIGHT*86,1)
	s.defeat(0,false)
	check(s.dash_ready,"regular kill refunds")
	s.result = "dead"
	game._physics_process(1.0/120)
	check(game.mode=="result","death")
	var banked = game.profile.cinders
	game.action("title")
	game.action("endless")
	check(game.profile.cinders==banked and s.wave==0 and s.perks.max()==0,"clean restart")
	s.between = 99
	s.invulnerable = 0
	s.parry()
	s.bolts.append({"pos":s.player+Vector2(15,0),"vel":Vector2(-95,0),"life":2.0})
	s.tick(1.0/120,Vector2.ZERO,false)
	check(s.parries==1 and s.bolts[0].friendly and s.hp==6,"bolt reflection")
	for k in [8,9,10,11]:
		game.begin_run()
		s.spawn_enemy(k,s.player+Vector2(100,0),100)
		var e = s.enemies[0]
		e.birth = 0
		e.timer = 0
		s.tick(1.0/120,Vector2.ZERO,false)
		check(e.wind>0,"telegraph")
		for j in range(110): s.tick(1.0/120,Vector2.ZERO,false)
		if k in [8,11]: check(e.rush>0,"rush")
		if k==9: check(s.rings.size()==1,"mortar")
		if k==10: check(s.bolts.size()==3,"fan")
	game.begin_run()
	s.player = Vector2(246,283)
	s.spawn_enemy(0,Vector2(168,283),999)
	s.player.x = 266
	s.invulnerable = 100
	for j in range(900): s.tick(1.0/120,Vector2.ZERO,false)
	check(s.enemies[0].pos.distance_to(s.player)<35,"detour around pillar")
	game.begin_run()
	game.profile.first_person = true
	for w in range(12):
		s.spawn_enemy(w,Vector2(440,210),5)
	for j in range(60): game._physics_process(1.0/120)
	game.fps.cycle()
	check(game.fps.fire(s),"first person shot")
	game.sound.stop_all()
	game.set_process(false)
	await create_timer(0.25).timeout
	game.queue_free()
	await process_frame
	print("Endless failures: ",failures)
	quit(1 if failures else 0)
