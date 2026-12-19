extends RefCounted

const NAMES = ["Pouncer","Volley runner","Bulwark","Warden","Mortar","Flanker","Bellkeeper","Splitter"]

static func tick(sim, e: Dictionary, dt: float, toward: Vector2, speed: float) -> Vector2:
	var kind = int(e.kind)
	if not e.has("pattern_clock"):
		e.pattern_clock = 2.0+kind*0.17
		e.pattern_windup = false
		e.pattern_target = e.pos
	e.pattern_clock -= dt
	var clock: float = e.pattern_clock
	if clock<0.8 and not e.pattern_windup:
		e.pattern_windup = true
		e.pattern_target = sim.project_point(sim.player,8) if kind==4 else e.pos+toward*40
	if clock<=0:
		e.pattern_windup = false
		e.pattern_clock = [2.5,3.0,3.7,4.0,3.3,2.8,4.1,3.5][kind]
		match kind:
			0,5:
				e.pattern_dash = 0.35
				e.pattern_dir = (e.pattern_target-e.pos).normalized()
			1:
				for angle in [-0.26,0.0,0.26]:
					sim.bolts.append({"pos":e.pos,"vel":toward.rotated(angle)*100,"life":2.4})
			2,6:
				sim.rings.append({"pos":e.pos,"radius":0.0,"hit":false})
				if kind==6:
					for i in range(6):
						sim.bolts.append({"pos":e.pos,"vel":Vector2.RIGHT.rotated(i*TAU/6)*75,"life":2.4})
			4:
				sim.rings.append({"pos":e.pattern_target,"radius":0.0,"hit":false})
			7:
				for angle in [-0.5,0.5]:
					sim.bolts.append({"pos":e.pos,"vel":toward.rotated(angle)*85,"life":2.2})
		sim.events.append("bolt")
	var movement = toward*speed
	if e.get("pattern_windup",false): movement *= 0.35
	if kind==5:
		movement += Vector2(-toward.y,toward.x)*speed*sin(e.phase*2)*0.7
	if float(e.get("pattern_dash",0))>0:
		e.pattern_dash -= dt
		movement = Vector2(e.pattern_dir)*speed*3
	return movement
