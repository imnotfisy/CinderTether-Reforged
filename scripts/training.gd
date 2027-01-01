extends RefCounted

const LESSONS = [
	["FOOTWORK","Move with WASD. Travel 60 pixels in any direction."],
	["MOMENTUM","Roll W D S A in a circle. Turn the swing meter gold."],
	["REEL","Hold Shift to shorten your rope, then release."],
	["STRIKE","Move right to drag the stone through the target. J flicks."],
	["DASH","Hold D and tap Space to dash through the enemy."],
	["PARRY","Stand still. Press K or right click as the bolt enters the ring."],
	["ARMOR","Move right into the green shield to restore 50 HP."]]
var step = 0
var travel = 0.0
var timer = 0.0
var reeled = false
var last_move = Vector2.ZERO
var turns = 0.0
var fast = false

func position_player(sim):
	sim.player = sim.WORLD/2
	sim.camera = sim.player
	sim.velocity = Vector2.ZERO
	sim.aim = Vector2.RIGHT
	sim.facing_angle = 0
	sim.reel = 0
	sim.dash_time = 0
	sim.dash_ready = true
	sim.flick_cd = 0
	sim.parry_cooldown = 0
	sim.parry_time = 0
	sim.trail.clear()
	sim.ghosts.clear()
	sim.bolts.clear()
	sim.enemies.clear()
	sim.pickups.clear()
	for i in range(sim.LINKS+1):
		sim.rope[i] = sim.player-Vector2(i*sim.link_length(),0)
		sim.old[i] = sim.rope[i]
	if step==3 or step==4:
		var target = sim.player+Vector2(54 if step==3 else 68,0)
		sim.spawn_enemy(0,target,0.3 if step==3 else 1.0)
		sim.enemies.back().birth = 0
		sim.enemies.back().dash_only = step==4
	elif step==6:
		if sim.hp==sim.max_hp: sim.change_hp(-sim.ARMOR)
		sim.pickups.append({"pos":sim.player+Vector2(90,0)})

func advance(sim):
	step += 1
	timer = 0
	sim.events.append("learn")
	if step>=3 and step<LESSONS.size(): position_player(sim)

func tick(sim,dt,input):
	timer += dt
	match step:
		0:
			travel += sim.velocity.length()*dt
			if travel>=60: advance(sim)
		1:
			if input.length_squared()>0:
				var dir = input.normalized()
				if last_move!=Vector2.ZERO: turns += last_move.angle_to(dir)
				last_move = dir
			fast = fast or sim.stone_speed>58
			if absf(turns)>4.4 and fast: advance(sim)
		2:
			if sim.reel>=0.95: reeled = true
			if reeled and sim.reel<=0.05: advance(sim)
		3:
			if sim.enemies.is_empty(): advance(sim)
			elif sim.player.distance_to(sim.WORLD/2)>225: position_player(sim)
		4:
			if sim.dash_kills>0: advance(sim)
			elif (not sim.dash_ready and sim.dash_time<=0) or sim.player.distance_to(sim.WORLD/2)>110:
				position_player(sim)
		5:
			if sim.parries>0:
				advance(sim)
			elif sim.bolts.is_empty() and timer>=0.65:
				position_player(sim)
				sim.bolts.append({"pos":sim.player+Vector2(152,0),"vel":Vector2(-112,0),"life":2.0})
				sim.events.append("bolt")
				timer = 0
		6:
			if sim.hp==sim.max_hp: advance(sim)
			elif sim.player.distance_to(sim.WORLD/2)>170: position_player(sim)
	return step>=LESSONS.size()
