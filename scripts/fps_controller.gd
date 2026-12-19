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
var chapter_session = false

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
	weapon = (weapon+1)%NAMES.size()
	cooldown = 0

func tick(dt: float, sim):
	cooldown = maxf(0,cooldown-dt)
	kick = move_toward(kick,0,dt*3.4)
	charge = minf(24,charge+dt*0.65)
	sim.story_rope = weapon==0

func fire(sim) -> bool:
	if sim.training: return false
	if cooldown>0 or sim.result!="": return false
	if weapon>=2 and charge<(1 if weapon==2 else 3):
		sim.events.append("menu")
		cooldown = 0.3
		return false
	if weapon==1:
		if not sim.try_melee(): return false
	elif weapon==0:
		sim.flick_rope(sim.aim)
		sim.events.append("melee")
	else:
		charge -= 1 if weapon==2 else 3
		sim.attack_category = 2
		hit_targets(sim,280 if weapon==2 else 135,0.985 if weapon==2 else 0.91,
			3.8 if weapon==2 else 5.0)
		sim.attack_category = -1
		sim.events.append("bolt")
	cooldown = COOLDOWNS[weapon]
	kick = 1
	return true

func hit_targets(sim, reach: float, cone: float, damage: float):
	var nearest = INF
	var best = -1
	for i in range(sim.enemies.size()):
		var e = sim.enemies[i]
		var delta: Vector2 = e.pos-sim.player
		var distance = delta.length()
		if distance>reach or distance>=nearest: continue
		if distance>1 and delta.normalized().dot(sim.aim)<cone: continue
		if weapon>=2 and absf(pitch*110)>maxf(5,20*333.33/maxf(3,distance)/2): continue
		if not renderer.visible_line(sim,e.pos): continue
		nearest = distance
		best = i
	if best<0: return
	var target = sim.enemies[best]
	if target.get("story_boss",false) and not target.get("vulnerable",true): return
	target.hp -= sim.damage_amount(target,damage,weapon==3)
	sim.burst(target.pos,Color("#f3be63"),12,80)
	sim.events.append("hit")
	if target.hp<=0: sim.defeat(best,false)
