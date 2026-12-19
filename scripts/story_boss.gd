extends RefCounted

var sim
var entity: Dictionary = {}
var kind = 0
var cycle = 0.0
var total = 0.0
var fired = false
var lunge = Vector2.RIGHT
var decoys: Array[Vector2] = []
var warning_pos = Vector2.ZERO
var warning_radius = 0.0
var phase = 0
var last_melee = 0
var secondary_fired = false

func start(arena, index: int):
	sim = arena
	kind = index
	cycle = 0
	total = 0
	fired = false
	secondary_fired = false
	last_melee = sim.melee_serial
	phase = 0
	decoys.clear()
	var health = [18.0,34.0,29.0,26.0,52.0][kind]*[0.78,1.0,1.28][sim.story_difficulty]
	var p = sim.project_point(sim.player+Vector2(105,-65),21)
	sim.spawn_enemy(3,p,health)
	entity = sim.enemies.back()
	entity.story_boss = true
	entity.vulnerable = true
	warning_pos = p
	warning_radius = 0

func radial_bolts(p: Vector2, count: int, speed: float, angle: float):
	for i in range(count):
		sim.bolts.append({"pos":p,"vel":Vector2.RIGHT.rotated(angle+i*TAU/count)*speed,"life":3.0})
	sim.events.append("bolt")

func ring(p: Vector2):
	sim.rings.append({"pos":p,"radius":0.0,"hit":false})

func teleport():
	var old_pos = entity.pos
	var next = sim.project_point(Vector2(360,210)+Vector2.RIGHT.rotated(total*1.7)*110,21)
	entity.pos = next
	decoys = [old_pos,sim.project_point(Vector2(720-next.x,420-next.y),21)]
	sim.burst(old_pos,Color("#e58442"),14,70)

func tick(dt: float) -> bool:
	if entity.is_empty(): return false
	if entity.hp<=0:
		var index = sim.enemies.find(entity)
		if index>=0: sim.defeat(index,false)
		decoys.clear()
		return true
	total += dt
	var ratio = entity.hp/entity.max_hp
	phase = 2 if ratio<0.34 else 1 if ratio<0.67 else 0
	var periods = [3.6,5.0,3.3,2.9,4.1]
	var period = periods[kind]*(0.88 if phase>0 and kind==4 else 1.0)
	cycle += dt*[0.84,1.0,1.12][sim.story_difficulty]
	if cycle>=period:
		cycle = fmod(cycle,period)
		fired = false
		secondary_fired = false
		decoys.clear()
	var trigger = [1.25,2.35,0.75,0.95,1.25][kind]
	if cycle>=trigger and not fired:
		fired = true
		lunge = sim.unit(sim.player-entity.pos)
		match kind:
			0: ring(entity.pos)
			1:
				ring(entity.pos)
				radial_bolts(entity.pos,6,72,total)
			2:
				teleport()
				radial_bolts(entity.pos,4,82,total)
			3: ring(entity.pos)
			4:
				ring(entity.pos)
				radial_bolts(entity.pos,4+phase*2,75+phase*10,total)
				if phase==2: teleport()
	if kind==4 and phase==2 and cycle>=trigger+1.0 and not secondary_fired:
		secondary_fired = true
		ring(sim.player)
		radial_bolts(entity.pos,8,88,total+0.2)
	if kind==2 and last_melee!=sim.melee_serial:
		last_melee = sim.melee_serial
		for i in range(decoys.size()-1,-1,-1):
			var delta = decoys[i]-sim.player
			if delta.length()<42 and (delta.length_squared()<1 or delta.normalized().dot(sim.aim)>0.25):
				sim.burst(decoys[i],Color("#79aeb9"),8,55)
				decoys.remove_at(i)
		entity.lock = maxf(0,entity.lock)
	var speed = [23.0,12.0,21.0,36.0,20.0][kind]
	var direction = sim.unit(sim.player-entity.pos)
	if kind==3:
		var side = Vector2(-direction.y,direction.x)
		direction = sim.unit(direction+side*clampf(sim.velocity.dot(side)*0.012,-0.9,0.9))
	var lunging = (kind==0 or kind==3) and cycle>=trigger and cycle<trigger+0.42
	if lunging:
		direction = lunge
		speed = 125 if kind==0 else 170
	if kind==1 and cycle<trigger: speed = 0
	var next_pos = entity.pos+direction*speed*dt
	sim.resolve_motion(next_pos,Vector2.ZERO,18,0)
	entity.pos = sim.resolved_pos
	entity.vulnerable = match_vulnerable(trigger)
	entity.lock = maxf(0,entity.lock-dt)
	if sim.story_rope and entity.vulnerable and entity.lock<=0 and sim.stone_speed>58:
		if sim.rope[sim.LINKS].distance_to(entity.pos)<21+sim.stone_radius():
			entity.hp -= clampf(sim.stone_speed/65,1,3.6)*(1+sim.profile.stone_tier*0.32)*sim.STONE[sim.profile.stone_equipped].damage*sim.damage_mult*sim.mastery_mults[0]*(1.2 if sim.flail_mod==2 else 1.0)
			entity.lock = 0.27
			sim.burst(entity.pos,Color("#f3be63"),13,85)
			sim.events.append("hit")
	if sim.dash_time<=0 and sim.player.distance_to(entity.pos)<24: sim.hurt()
	warning_pos = entity.pos
	warning_radius = 21+7*clampf(cycle/trigger,0,1) if cycle<trigger else 0
	return false

func match_vulnerable(trigger: float) -> bool:
	match kind:
		0: return cycle>trigger+0.32
		1: return cycle>trigger
		2: return cycle>trigger+0.15
		3: return cycle>trigger+0.45
		4: return cycle>trigger+0.2
	return true
