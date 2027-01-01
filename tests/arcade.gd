extends SceneTree

var game
var sim
var errors = 0
const DT = 1.0/120

func check(ok, msg):
	if not ok:
		printerr("FAIL: ",msg)
		errors += 1

func _initialize():
	call_deferred("run")

func run():
	OS.set_environment("CINDER_TEST","1")
	game = preload("res://main.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	game.finish_splash()
	sim = game.sim
	check(game.sound.effects.size()==18,"bank")
	for cue in game.sound.effects:
		var stream = game.sound.effects[cue]
		check(stream.format==AudioStreamWAV.FORMAT_8_BITS and stream.mix_rate==32000,cue)
	game.action("arena:-1")
	check(game.profile.arena==7,"wrap around")
	for i in range(8):
		game.action("arena:1")
		game.action("endless")
		check(sim.level==i,"start map")
		check(sim.hp==500 and sim.max_hp==500,"health reset")
		for a in sim.pillars:
			check(a.get_center().distance_to(sim.player)-a.size.length()/2>=135,"swing clearance")
			check(a.position.x>=66 and a.position.y>=71 and a.end.x<=654 and a.end.y<=354,"edge clearance")
			for b in sim.pillars:
				if a!=b: check(a.get_center().distance_to(b.get_center())>=180,"spacing")
		game.action("title")
	for kind in range(12):
		game.begin_run()
		sim.spawn_enemy(kind,sim.player,15)
		var foe = sim.enemies[0]
		foe.birth = 0
		sim.invulnerable = 0
		sim.tick(DT,Vector2.ZERO,false)
		check(sim.hp==497,"contact %d" % kind)
		if not sim.SPECIAL[kind]: continue
		sim.invulnerable = 0
		foe.pos += Vector2.RIGHT*60
		if kind in [1,8,11]:
			foe.pos = sim.player
			foe.rush = 0.3
		elif kind in [3,6,9]:
			sim.pulse(sim.player,sim.SPECIAL[kind])
		else:
			sim.tactics.shoot(sim,foe,Vector2.LEFT,110)
			sim.bolts.back().pos = sim.player
		sim.tick(DT,Vector2.ZERO,false)
		check(sim.hp==497-sim.SPECIAL[kind],"special %d" % kind)
	game.begin_run()
	sim.hp = 320
	sim.pickups.append({"pos":sim.player})
	sim.tick(DT,Vector2.ZERO,false)
	check(sim.hp==370 and sim.pickups.is_empty(),"50 HP armor")
	sim.hp = 499
	sim.pickups.append({"pos":sim.player})
	sim.tick(DT,Vector2.ZERO,false)
	check(sim.hp==500,"armor cap")
	sim.draft_due = true
	sim.choose_perk(2)
	check(sim.max_hp==550 and sim.hp==550,"heart perk")
	sim.hp = 2
	sim.invulnerable = 0
	sim.hurt(7)
	check(sim.result=="dead" and sim.hp==0,"lethal special")
	game.action("title")
	for gear in [0,3,5]:
		game.profile = game.defaults()
		game.profile.arena = gear
		game.profile.rope_equipped = gear
		game.profile.stone_equipped = gear
		if gear: game.profile.rope_tier = 5
		var before = game.profile.duplicate(true)
		game.action("train")
		var j = 0
		var last = -1
		for frame in range(1600):
			if game.mode!="play": break
			var step = game.lesson.step
			if step!=last:
				j = 0
				last = step
			var movement = Vector2.ZERO
			match step:
				0,3,6: movement = Vector2.RIGHT
				1: movement = [Vector2.UP,Vector2.RIGHT,Vector2.DOWN,Vector2.LEFT][(j/28)%4]
				4:
					movement = Vector2.RIGHT
					if j==9: game.dash_pending = true
				5:
					# Let one go past to exercise the retry.
					if j>220 and not sim.bolts.is_empty() and sim.bolts[0].pos.distance_to(sim.player)<40:
						sim.parry()
			game.play_step(DT,movement,step==2 and j<55)
			j += 1
		check(game.mode=="graduated","training gear %d stopped at %d" % [gear,last])
		game.action("endless")
		check(game.profile==before and not sim.practice and sim.hp==500,"practice isolation")
		game.action("title")
	game.sound.stop_all()
	game.set_process(false)
	await create_timer(0.25).timeout
	game.queue_free()
	await process_frame
	print("Arcade failures: ",errors)
	quit(1 if errors else 0)
