extends SceneTree

const Sim = preload("res://scripts/simulation.gd")
func vec(a) -> Vector2:
	return Vector2(a[0],a[1])

func run_case(gear: bool) -> bool:
	var sim = Sim.new()
	var profile = {"rope_tier":0,"rope_equipped":0,"stone_tier":0,"stone_equipped":0,
		"dash_unlocked":false,"discovered":0,"effects":2}
	if gear:
		profile.rope_tier = 3
		profile.rope_equipped = 3
		profile.stone_tier = 3
		profile.stone_equipped = 2
	sim.layouts = JSON.parse_string(FileAccess.get_file_as_string("res://tests/reference_layouts.json"))
	sim.start(0,profile,true)
	var path = "res://tests/physics_reference.gear.json" if gear else "res://tests/physics_reference.json"
	var frames = JSON.parse_string(FileAccess.get_file_as_string(path))
	var phases = [Vector2.RIGHT,Vector2(1,-1),Vector2.UP,Vector2(-1,-1),Vector2.LEFT,
		Vector2(-1,1),Vector2.DOWN,Vector2(1,1),Vector2.ZERO,
		Vector2.LEFT,Vector2.DOWN,Vector2.RIGHT,Vector2.UP]
	var counts = [45,45,45,45,45,45,45,45,45,320,320,480,380]
	var max_player = 0.0
	var max_tip = 0.0
	var max_speed = 0.0
	var short_tip = 0.0
	var short_speed = 0.0
	var i = 0
	var continuous_turn = false
	for phase in range(phases.size()):
		for frame in range(counts[phase]):
			var dash = i in [100,500,800,1250]
			if dash: sim.dash_ready = true
			sim.tick(1.0/120,phases[phase],dash)
			max_player = maxf(max_player,sim.player.distance_to(vec(frames[i].p)))
			max_tip = maxf(max_tip,sim.rope[11].distance_to(vec(frames[i].tip)))
			max_speed = maxf(max_speed,absf(sim.stone_speed-frames[i].speed))
			if phase<9:
				short_tip = maxf(short_tip,sim.rope[11].distance_to(vec(frames[i].tip)))
				short_speed = maxf(short_speed,absf(sim.stone_speed-frames[i].speed))
			if absf(sin(sim.facing_angle*4))>0.2: continuous_turn = true
			i += 1
	print("Physics parity maximum error: player %.3f px, stone %.3f px, speed %.3f px/s" %
		[max_player,max_tip,max_speed])
	sim.resolve_motion(Vector2(20,100),Vector2(-10,7),6,0.25)
	var bounce_ok = sim.resolved_pos.x==28 and sim.resolved_vel.distance_to(Vector2(2.5,7))<0.001
	print("Short trajectory: stone %.3f px, speed %.3f px/s; wall response %s" %
		[short_tip,short_speed,str(bounce_ok)])
	print("Upgraded gear: ",gear)
	return i==frames.size() and continuous_turn and bounce_ok and max_player<0.05 and max_tip<0.05 and max_speed<1

func _initialize():
	var standard = run_case(false)
	var upgraded = run_case(true)
	quit(0 if standard and upgraded else 1)
