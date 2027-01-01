extends RefCounted

const Renderer = preload("res://scripts/fps_view.gd")
const NAMES = ["FLAIL","IRON BLADE","CINDER PULSE","EMBER SCATTER"]
const COOLDOWNS = [0.42,0.34,0.24,0.72]
var renderer = Renderer.new()
var yaw = 0.0
var pitch = 0.0
var weapon = 0
var cooldown = 0.0
var kick = 0.0
var charge = 24.0


func reset():
	yaw = 0
	pitch = 0
	weapon = 0
	cooldown = 0
	kick = 0
	charge = 24

func forward() -> Vector2:
	return Vector2.RIGHT.rotated(yaw)

func move_input(keys: Vector2) -> Vector2:
	var f = forward()
	return Vector2(-f.y,f.x)*keys.x-f*keys.y

func cycle():
	weapon = 2 if weapon==0 else 3 if weapon==2 else 0
	cooldown = 0

func tick(dt: float, sim):
	cooldown = maxf(0,cooldown-dt)
	kick = move_toward(kick,0,dt*3.4)
	charge = minf(24,charge+dt*0.65)


func fire(sim) -> bool:
	if cooldown>0 or sim.result!="": return false
	if weapon>=2 and charge<(1 if weapon==2 else 3):
		sim.events.append("menu")
		cooldown = 0.3
		return false
	if weapon==0:
		if sim.flick_cd>0: return false
		sim.flick_rope(forward())
	else:
		charge -= 1 if weapon==2 else 3
		hit_targets(sim,280 if weapon==2 else 135,0.985 if weapon==2 else 0.91,
			3.8 if weapon==2 else 5.0)
		sim.events.append("bolt")
	cooldown = COOLDOWNS[weapon]
	kick = 1
	return true

func hit_targets(sim, reach: float, cone: float, damage: float):
	var nearest = INF
	var best = -1
	for i in range(sim.enemies.size()):
		var e = sim.enemies[i]
		if e.birth>0: continue
		var delta: Vector2 = e.pos-sim.player
		var distance = delta.length()
		if distance>reach or distance>=nearest: continue
		if distance>1 and delta.normalized().dot(forward())<cone: continue
		if weapon>=2 and absf(pitch*110)>maxf(5,20*333.33/maxf(3,distance)/2): continue
		if not renderer.visible_line(sim,e.pos): continue
		nearest = distance
		best = i
	if best<0: return
	var target = sim.enemies[best]
	target.hp -= damage
	target.lock = 0.1
	sim.burst(target.pos,Color("#f3be63"),12,80)
	sim.events.append("hit")
	if target.hp<=0: sim.defeat(best,false)
