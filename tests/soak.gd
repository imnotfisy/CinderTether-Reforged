extends SceneTree

func _initialize():
	var game = preload("res://scripts/main.gd").new()
	var sim = game.sim
	var failures = 0
	for gear in [0,4,5]:
		var data = game.defaults()
		data.rope_equipped = gear
		data.stone_equipped = gear
		sim.rng.seed = 32198
		sim.start(0,data)
		var peak = 0
		var start = Time.get_ticks_msec()
		for f in range(120*55):
			var input = Vector2.RIGHT.rotated(f/120.0*3.14)
			if f%720>360: input = input.rotated(PI)
			if f%360==0: sim.flick_rope(sim.aim)
			sim.tick(1.0/120,input,sim.dash_ready and f%360==0,Vector2.ZERO,(f%480)>330)
			sim.events.clear()
			if sim.draft_due: sim.choose_perk(0)
			if sim.result!="": break
			peak = maxi(peak,sim.particles.size())
		print("Gear ",gear," wave ",sim.wave," kills ",sim.kills," hp ",sim.hp," peak FX ",peak," cinders ",sim.earned," time ",Time.get_ticks_msec()-start)
		if sim.cleared<1: failures += 1
	game.free()
	quit(failures)
