extends SceneTree

const Main = preload("res://scripts/main.gd")
const DT = 1.0/120
var errors = 0
var game
var path

func check(value,label):
	if not value:
		printerr("FAIL: ",label)
		errors += 1

func _initialize():
	call_deferred("run")

func boot():
	game = Main.new()
	root.add_child(game)
	game.set_physics_process(false)
	game.set_process(false)
	game.save_path = path
	game.test_disk = true
	game.load_profile()
	game.finish_splash()

func shutdown():
	game.sound.stop_all()
	game.free()

func run():
	OS.set_environment("CINDER_TEST","1")
	var args = OS.get_cmdline_user_args()
	if args.size()==2 and args[0] in ["write","read"] and args[1].is_valid_int():
		path = "user://process-test-"+args[1]+".json"
		boot()
		if args[0]=="write":
			game.action("endless")
			game.sim.wave = 17
			game.sim.spawn_wave()
			game.sim.hp = 227
			game.action("leave")
			game.action("suspend")
			check(game.saved_wave==18,"wrote Anvil encounter")
		else:
			game.action("continue")
			check(game.mode=="pause" and game.sim.hp==227 and game.sim.enemies[0].kind==17,"read Anvil encounter")
			DirAccess.remove_absolute(path)
		shutdown()
		await create_timer(0.25).timeout
		print("Process ",args[0]," failures: ",errors)
		quit(errors)
		return
	path = "user://slot-test-%d.json" % Time.get_ticks_usec()
	boot()
	game.profile.cinders = 900000
	check(game.TIERS.size()==20 and game.GEAR_COSTS.size()==20,"catalog")
	for category in ["stone","rope"]:
		game.action("gear_tab:"+category)
		for i in range(20):
			if i>0: check(game.GEAR_COSTS[i]>game.GEAR_COSTS[i-1],"price")
			var wallet = game.profile.cinders
			game.action("gear:%d" % i)
			game.action("gear:%d" % i)
			check(wallet-game.profile.cinders==game.GEAR_COSTS[i],"charge %s %d diff %s" % [category,i,str(wallet-game.profile.cinders)])
			check(game.profile[category+"_equipped"]==i,"equip")
	for key in game.TIERS:
		for j in range(6): game.action("upgrade:"+key)
		check(game.profile[key]==5,"five ranks")
	shutdown()
	boot()
	check(game.profile.stone_equipped==19 and game.profile.rope_equipped==19,"ownership")
	game.action("endless")
	var s = game.sim
	s.wave = 23
	s.spawn_wave()
	s.hp = 317
	s.perks[3] = 2
	s.defeat(1,false)
	game.bank()
	var banked = game.profile.cinders
	var banked_xp = game.profile.xp
	s.defeat(1,false)
	var unpaid = s.earned-s.paid
	var unclaimed = s.xp-s.paid_xp
	for f in range(84): game.play_step(DT,Vector2.RIGHT.rotated(f*0.05),false)
	s.bolts.append({"pos":s.player+Vector2(30,35),"vel":Vector2.UP,"life":2.0})
	s.pulse(s.player,7)
	s.pickups.append({"pos":Vector2(100,100)})
	game.mode = "pause"
	game.action("title")
	check(game.mode=="exit_run","prompt")
	game.action("cancel_exit")
	check(game.mode=="pause","cancel")
	game.action("leave")
	game.action("suspend")
	check(game.mode=="title" and game.saved_run!="","save")
	var checkpoint = game.saved_run
	var before = s.rope.duplicate()
	var count = s.enemies.size()
	var cursor = s.rng.state
	var hp = s.hp
	for j in range(60): s.tick(DT,Vector2.LEFT,false)
	var expected = s.rope.duplicate()
	var adversary = s.enemies[0].pos
	shutdown()
	boot()
	check(game.saved_wave==24 and game.saved_run==checkpoint,"restart")
	game.action("endless")
	check(game.mode=="replace_run","replace warning")
	game.action("cancel_exit")
	game.action("gear_tab:rope")
	game.action("gear:0")
	game.action("continue")
	s = game.sim
	check(game.mode=="pause" and game.saved_run=="","restore paused")
	check(s.rng.state==cursor and s.rope==before,"motion and random stream")
	check(s.profile.rope_equipped==19 and game.profile.rope_equipped==0,"locked run gear")
	check(s.hp==hp and s.enemies.size()==count and s.perks[3]==2 and s.boss_alive,"encounter")
	check(s.bolts.size()>0 and s.rings.size()>0 and s.pickups.size()>0,"hazards")
	for j in range(60): s.tick(DT,Vector2.LEFT,false)
	check(s.rope==expected and s.enemies[0].pos==adversary,"deterministic continuation")
	game.bank()
	game.bank()
	check(game.profile.cinders==banked+unpaid and game.profile.xp==banked_xp+unclaimed,"one payment")
	game.action("title")
	game.action("discard")
	check(game.saved_run=="" and game.mode=="title","discard")
	game.action("endless")
	s.wave = 3
	game.play_step(DT,Vector2.ZERO,false)
	check(game.mode=="draft","draft")
	var choices = game.offers.duplicate()
	game.action("leave")
	game.action("suspend")
	shutdown()
	boot()
	game.action("continue")
	check(game.mode=="draft" and game.offers==choices,"pending perk choice")
	game.action("pick:1")
	game.action("leave")
	game.action("discard")
	shutdown()
	boot()
	check(game.saved_run=="","discard survives restart")
	s = game.sim
	for i in range(4):
		game.begin_run()
		s.wave = 5+i*6
		s.spawn_wave()
		check(s.enemies[0].kind==s.BOSSES[i] and s.boss_alive,"boss rotation")
		s.defeat(0,false)
		check(not s.boss_alive,"boss cleared")
	for k in range(12,19):
		game.begin_run()
		s.spawn_enemy(k,s.player+Vector2(50,0),100)
		var e = s.enemies[0]
		e.timer = 0
		e.birth = 0
		e.hp = 45
		if k==14:
			s.spawn_enemy(0,e.pos+Vector2(20,0),10)
			s.enemies[1].hp = 1
		s.tick(DT,Vector2.ZERO,false)
		check(e.wind>0,"wind up "+str(k))
		for j in range(108): s.tick(DT,Vector2.ZERO,false)
		match k:
			12,17: check(s.rings.size()>0,"pulse")
			13,15,16: check(s.bolts.size()>0,"shots")
			14: check(s.enemies[1].hp>1,"heal")
			18: check(e.rush>0 and s.enemies.size()==3,"charge with summons")
	var last_c = 0
	var last_xp = 0
	for wave in range(1,31):
		game.begin_run()
		s.wave = wave
		s.reward(20)
		check(s.earned>last_c and s.xp>last_xp,"reward scaling")
		last_c = s.earned
		last_xp = s.xp
		check(s.health(0,wave)>s.health(0,wave-1),"toughness")
	shutdown()
	DirAccess.remove_absolute(path)
	await create_timer(0.25).timeout
	print("V2 failures: ",errors)
	quit(errors)
