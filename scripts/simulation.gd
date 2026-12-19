extends RefCounted

const CombatPatterns = preload("res://scripts/combat_patterns.gd")

const WORLD = Vector2(720, 420)
const LINKS = 11
const STONE = [
	{"damage":1.0,"radius":1.0,"mass":1.0},
	{"damage":0.82,"radius":0.88,"mass":0.7},
	{"damage":1.4,"radius":1.18,"mass":1.4},
	{"damage":1.2,"radius":1.05,"mass":0.94}]
const ROPE = [
	{"length":1.0,"retention":0.0},{"length":0.88,"retention":-0.0006},
	{"length":1.16,"retention":0.0004},{"length":1.27,"retention":-0.0003}]
const RADII = [9.0,9.0,13.0,21.0,9.0,9.0,13.0,11.0]
var layouts = []
var pillars: Array[Rect2] = []
var profile = {}
var player = Vector2(360,210)
var velocity = Vector2.ZERO
var aim = Vector2.RIGHT
var facing_angle = 0.0
var resolved_pos = Vector2.ZERO
var resolved_vel = Vector2.ZERO
var camera = Vector2(360,210)
var rope = PackedVector2Array()
var old = PackedVector2Array()
var enemies = []
var bolts = []
var rings = []
var particles = []
var pickups = []
var events = []
var level = 0
var wave = 0
var hp = 6
var max_hp = 6
var score = 0
var combo = 0
var earned = 0
var camera_shake = 0.0
var invulnerable = 0.0
var dash_time = 0.0
var trail_timer = 0.0
var dash_ready = false
var dash_dir = Vector2.RIGHT
var stone_speed = 0.0
var between = 0.0
var combo_time = 0.0
var training = false
var story_mode = false
var story_rope = false
var story_dash = false
var story_difficulty = 1
var melee_weapon = 0
var melee_tier = 0
var melee_cooldown = 0.0
var melee_swing = 0.0
var melee_serial = 0
var training_step = 0
var training_distance = 0.0
var endless = false
var result = ""
var message = ""
var message_time = 0.0
var dirty = false
var rng = RandomNumberGenerator.new()
var advanced = false
var low_gravity = false
var damage_mult = 1.0
var move_mult = 1.0
var secondary_target = Vector2(INF,INF)
var parry_time = 0.0
var parry_cooldown = 0.0
var special_cooldown = 0.0
var kills = 0
var kill_kinds = [0,0,0,0,0,0,0,0]
var dash_kills = 0
var parries = 0
var perfect_dodges = 0
var wall_rebounds = 0
var hazard_kills = 0
var best_swing = 0.0
var dodge_recorded = false
var attack_category = -1
var weapon_kills = [0,0,0]
var flail_mod = 0
var mastery_mults = [1.0,1.0,1.0]

func _init():
	layouts = JSON.parse_string(FileAccess.get_file_as_string("res://assets/art/layouts.json"))
	rng.seed = 7281

func link_length() -> float:
	var length = f32(f32(f32(5.1) + f32(profile.rope_tier * f32(0.42))) * f32(ROPE[profile.rope_equipped].length))
	return length*([1.0,1.15,1.0,0.90][flail_mod] if advanced else 1.0)

func f32(value: float) -> float:
	# Vector2 components use single precision in the standard Godot build.
	return Vector2(value,0).x

func stone_radius() -> float:
	return (7.0 + profile.stone_tier * 0.8) * STONE[profile.stone_equipped].radius

func start(which: int, is_endless: bool, is_training: bool, settings: Dictionary):
	advanced = false
	low_gravity = false
	damage_mult = 1
	move_mult = 1
	secondary_target = Vector2(INF,INF)
	parry_time = 0
	parry_cooldown = 0
	special_cooldown = 0
	kills = 0
	kill_kinds = [0,0,0,0,0,0,0,0]
	dash_kills = 0
	parries = 0
	perfect_dodges = 0
	wall_rebounds = 0
	hazard_kills = 0
	best_swing = 0
	dodge_recorded = false
	attack_category = -1
	weapon_kills = [0,0,0]
	flail_mod = 0
	mastery_mults = [1.0,1.0,1.0]
	profile = settings
	story_mode = false
	story_rope = false
	story_dash = false
	melee_cooldown = 0
	melee_swing = 0
	melee_serial = 0
	level = which
	endless = is_endless
	training = is_training
	pillars.clear()
	for b in layouts[level]:
		pillars.append(Rect2(b.x,b.y,b.w,b.h))
	player = Vector2(360,210)
	velocity = Vector2.ZERO
	aim = Vector2.RIGHT
	facing_angle = 0.0
	camera = player
	enemies.clear()
	bolts.clear()
	rings.clear()
	particles.clear()
	pickups.clear()
	events.clear()
	rope.resize(LINKS+1)
	old.resize(LINKS+1)
	for i in range(LINKS+1):
		rope[i] = player - Vector2(i * link_length(),0)
		old[i] = rope[i]
	hp = 6
	max_hp = 6
	invulnerable = 1.6
	dash_time = 0
	trail_timer = 0
	dash_ready = training or profile.dash_unlocked
	stone_speed = 0
	score = 0
	combo = 0
	earned = 0
	wave = 0
	between = 1.6
	camera_shake = 0
	combo_time = 0
	training_step = 0
	training_distance = 0
	result = ""
	tell("TRAINING / MOVE" if training else "ENDLESS" if endless else "WAVE 01 / 06",2)
	events.append("start")

func tell(text: String, duration: float):
	message = text
	message_time = duration

func unit(v: Vector2) -> Vector2:
	return v.normalized() if v.length_squared() > 0.0001 else Vector2.RIGHT

func project_point(p: Vector2, radius: float) -> Vector2:
	p.x = clampf(p.x,22+radius,698-radius)
	p.y = clampf(p.y,27+radius,398-radius)
	for b in pillars:
		var q = Vector2(clampf(p.x,b.position.x,b.end.x),clampf(p.y,b.position.y,b.end.y))
		var d = p-q
		var ds = d.length_squared()
		if ds >= radius*radius:
			continue
		if ds > 0.00001:
			p = q + d / sqrt(ds) * (radius+0.01)
		else:
			var distances = [p.x-b.position.x,b.end.x-p.x,p.y-b.position.y,b.end.y-p.y]
			var side = distances.find(distances.min())
			match side:
				0: p.x = b.position.x-radius-0.01
				1: p.x = b.end.x+radius+0.01
				2: p.y = b.position.y-radius-0.01
				3: p.y = b.end.y+radius+0.01
	return p

# Match the original solver's normal-only collision response. Tangential
# velocity is retained, including when the stone glances off a wall.
func resolve_motion(p: Vector2, v: Vector2, radius: float, bounce: float):
	resolved_pos = p
	resolved_vel = v
	var left = 22+radius
	var right = 698-radius
	var top = 27+radius
	var bottom = 398-radius
	if resolved_pos.x<left:
		resolved_pos.x = left
		if resolved_vel.x<0: resolved_vel.x *= -bounce
	if resolved_pos.x>right:
		resolved_pos.x = right
		if resolved_vel.x>0: resolved_vel.x *= -bounce
	if resolved_pos.y<top:
		resolved_pos.y = top
		if resolved_vel.y<0: resolved_vel.y *= -bounce
	if resolved_pos.y>bottom:
		resolved_pos.y = bottom
		if resolved_vel.y>0: resolved_vel.y *= -bounce
	for b in pillars:
		var q = Vector2(clampf(resolved_pos.x,b.position.x,b.end.x),
			clampf(resolved_pos.y,b.position.y,b.end.y))
		var d = resolved_pos-q
		var ds = d.length_squared()
		if ds>=radius*radius: continue
		var length = d.length()
		var normal = Vector2.ZERO
		if length>0.0001:
			normal = d/length
		else:
			var l = resolved_pos.x-b.position.x
			var r = b.end.x-resolved_pos.x
			var t = resolved_pos.y-b.position.y
			var bottom_dist = b.end.y-resolved_pos.y
			var nearest = minf(minf(l,r),minf(t,bottom_dist))
			normal = Vector2.LEFT if nearest==l else Vector2.RIGHT if nearest==r else Vector2.UP if nearest==t else Vector2.DOWN
			length = -nearest
		resolved_pos += normal*f32(f32(radius-length)+f32(0.01))
		var into = resolved_vel.dot(normal)
		if into<0: resolved_vel -= normal*into*(1+bounce)

func health(kind: int, w: int) -> float:
	match kind:
		1: return 3+w*0.3
		2: return 7+w*0.5
		3: return 34
		4: return 4+w*0.3
		5: return 2+w*0.2
		6: return 8+w*0.4
		7: return 5+w*0.3
	return 2+w*0.25

func discover(kind: int):
	var mask = 1 << kind
	if (int(profile.discovered) & mask) == 0:
		profile.discovered = int(profile.discovered) | mask
		dirty = true

func burst(p: Vector2, color: Color, count: int, speed: float):
	var factor = [0.35,0.7,1.0][profile.effects]
	for i in range(int(count*factor)):
		var life = rng.randf_range(0.2,0.65)
		particles.append({"pos":p,"vel":Vector2.RIGHT.rotated(rng.randf()*TAU)*speed*rng.randf_range(0.25,1.0),
			"life":life,"max":life,"color":color,"size":rng.randi_range(1,3)})

func spawn_enemy(kind: int, p: Vector2, amount: float):
	enemies.append({"kind":kind,"pos":p,"vel":Vector2.ZERO,"dir":Vector2.RIGHT,
		"hp":amount,"max_hp":amount,"timer":rng.randf_range(1,2),"phase":rng.randf()*6,"lock":0.0})

func spawn_wave():
	wave += 1
	between = 2
	var boss = wave % 6 == 0
	var count = 1 if boss and not endless else mini(26,3+wave*2+level)
	for i in range(count):
		var kind = 0
		var roll = (i+wave*3)%12
		if boss and i == 0: kind = 3
		elif wave >= 4 and roll == 0: kind = 7
		elif wave >= 3 and roll == 1: kind = 6
		elif wave >= 2 and roll == 2: kind = 5
		elif wave >= 2 and roll == 3: kind = 4
		elif wave >= 4 and roll == 4: kind = 2
		elif wave >= 2 and roll%3 == 0: kind = 1
		var p = Vector2.ZERO
		for attempt in range(30):
			var a = float(i)/count*TAU + rng.randf()*0.3
			p = Vector2(360+cos(a)*275,210+sin(a)*150) + Vector2(rng.randi_range(-10,10),rng.randi_range(-10,10))
			if p.distance_to(player) < 100: continue
			var valid = true
			for b in pillars:
				if b.grow(20).has_point(p): valid = false
			if valid: break
		var amount = health(kind,wave)*(1+level*0.12+(maxi(0,wave-6)*0.045 if endless else 0))
		spawn_enemy(kind,p,amount)
		burst(p,Color("#f16b38"),8,40)
	tell("THE FURNACE WARDEN" if boss else "ENDLESS / WAVE %02d" % wave if endless else "WAVE %02d / 06" % wave,2)
	events.append("start")

func simulate_rope(dt: float):
	rope[0] = player
	old[0] = player
	var length = link_length()
	var retention = minf(f32(0.999),f32(f32(f32(0.994)+f32(profile.rope_tier*f32(0.001)))
		+f32(ROPE[profile.rope_equipped].retention)))
	if advanced: retention = minf(0.999,retention+[0.0,0.001,0.0002,-0.0005][flail_mod])
	for i in range(1,LINKS+1):
		var p = rope[i]
		rope[i] = p + (p-old[i])*(0.9985 if i == LINKS else retention)
		old[i] = p
	for iteration in range(7):
		rope[0] = player
		for i in range(1,LINKS+1):
			var delta = rope[i]-rope[i-1]
			var dist = delta.length()
			if dist < 0.0001: continue
			var wa = 0.0 if i == 1 else 1.0
			var wb = f32(0.25/f32(STONE[profile.stone_equipped].mass)) if i == LINKS else 1.0
			if advanced and i==LINKS and flail_mod==2: wb *= 0.7
			var correction = delta*f32(f32(f32(dist-length)/dist)/f32(wa+wb))
			rope[i-1] += correction*wa
			rope[i] -= correction*wb
		for i in range(1,LINKS+1):
			var p = rope[i]
			var v = p-old[i]
			resolve_motion(p,v,7.0 if i == LINKS else 1.2,0.25)
			rope[i] = resolved_pos
			old[i] = resolved_pos-resolved_vel
	stone_speed = rope[LINKS].distance_to(old[LINKS])/dt

func flick_rope(direction: Vector2):
	var side = Vector2(-direction.y,direction.x)
	var impulse = (direction+side*0.8).normalized()*2.5
	old[LINKS] = rope[LINKS]-impulse

func defeat(index: int, via_dash: bool):
	var e = enemies[index]
	if training:
		enemies.remove_at(index)
		burst(e.pos,Color("#f3be63"),18,75)
		if training_step == 2 and via_dash:
			training_step = 3
			tell("TRAINING / SWING",2)
		elif training_step == 3 and not via_dash:
			result = "training_done"
		return
	discover(e.kind)
	kills += 1
	kill_kinds[e.kind] += 1
	weapon_kills[attack_category if attack_category>=0 else 0 if story_rope else 1] += 1
	if via_dash: dash_kills += 1
	if not via_dash and (story_dash if story_mode else profile.dash_unlocked): dash_ready = true
	combo += 1
	combo_time = 2.2
	score += (int(e.kind)+1)*100*mini(combo,5)
	earned += 10*(int(e.kind)+1)
	burst(e.pos,Color("#f3be63") if via_dash else Color("#f16b38"),22,95)
	events.append("hit")
	if rng.randf() < 0.25: pickups.append({"pos":e.pos})
	enemies.remove_at(index)
	if e.kind == 7:
		for j in range(2):
			spawn_enemy(5,project_point(e.pos+Vector2(-12 if j==0 else 12,0),9),2)

func hurt():
	if invulnerable > 0: return
	hp -= 1
	invulnerable = [1.6,1.05,0.8][story_difficulty] if story_mode else 1.05
	camera_shake = 0.24
	burst(player,Color("#f16b38"),12,70)
	events.append("hurt")
	if hp <= 0: result = "dead"

func dummy():
	var offset = Vector2(48,0) if training_step == 2 else Vector2(-38,22)
	spawn_enemy(0,project_point(player+offset,10),1)

func update_enemies(dt: float):
	var tip = rope[LINKS]
	for i in range(enemies.size()-1,-1,-1):
		var e = enemies[i]
		if e.get("story_boss",false): continue
		if not training and absf(e.pos.x-camera.x)<240 and absf(e.pos.y-camera.y)<135:
			discover(e.kind)
		var radius = RADII[e.kind]
		if dash_time > 0 and player.distance_to(e.pos)<radius+8 and (not training or training_step==2):
			defeat(i,true)
			continue
		if training:
			if training_step==3 and stone_speed>58 and tip.distance_to(e.pos)<9+stone_radius():
				defeat(i,false)
			continue
		e.lock -= dt
		e.timer -= dt
		e.phase += dt*3
		var target = player
		if advanced and secondary_target.is_finite() and secondary_target.distance_to(e.pos)<player.distance_to(e.pos):
			target = secondary_target
		var toward = unit(target-e.pos)
		var speed = [37.0,52.0,27.0,31.0,32.0,68.0,24.0,34.0][e.kind]*(1+level*0.055+(minf(1.1,wave*0.018) if endless else 0))
		if e.get("elite",false): speed *= 1.16
		if story_mode: speed *= [0.62,0.76,0.88][story_difficulty]
		match int(e.kind):
			4:
				var dist = player.distance_to(e.pos)
				speed = -speed if dist<76 else 0 if dist<120 else speed
				if e.timer<=0 and dist<210:
					bolts.append({"pos":e.pos,"vel":toward*105,"life":2.5})
					e.timer = 1.8
					events.append("bolt")
			5: toward = unit(toward+Vector2(-toward.y,toward.x)*sin(e.phase*2)*1.6)
			6:
				if e.timer<=0:
					rings.append({"pos":e.pos,"radius":0.0,"hit":false})
					e.timer = 3.4
			1,3:
				if e.timer<=0:
					e.dir = toward
					if e.kind==3 and rng.randi_range(0,1)==0:
						rings.append({"pos":e.pos,"radius":0.0,"hit":false})
						e.timer = 2.6
					else: e.timer = 1.75
				if e.timer>1.45:
					toward = e.dir
					speed *= 1.75
				elif e.timer>1.15: speed = 0
			_: toward = unit(toward+Vector2(-toward.y,toward.x)*sin(e.phase)*0.35)
		var desired = toward*speed
		if advanced: desired = CombatPatterns.tick(self,e,dt,toward,speed)
		e.vel = e.vel.lerp(desired,minf(1,dt*5))
		e.pos = project_point(e.pos+e.vel*dt,radius)
		for j in range(i):
			var d = e.pos-enemies[j].pos
			var dist = d.length()
			if dist>0 and dist<radius+10:
				e.pos += d/dist*(radius+10-dist)*dt*4
		if (not story_mode or story_rope) and e.lock<=0 and tip.distance_to(e.pos)<radius+stone_radius() and stone_speed>58:
			var impact = clampf(stone_speed/65,1,3.6)*(1+profile.stone_tier*0.32)*STONE[profile.stone_equipped].damage
			if advanced and flail_mod==2: impact *= 1.2
			e.hp -= damage_amount(e,impact)
			e.lock = 0.27
			camera_shake = 0.11
			burst(tip,Color("#f3be63"),13,85)
			events.append("hit")
			if e.hp<=0:
				defeat(i,false)
				continue
		if dash_time>0 and player.distance_to(e.pos)<radius+18 and advanced and not dodge_recorded:
			perfect_dodges += 1
			dodge_recorded = true
		if dash_time<=0 and player.distance_to(e.pos)<radius+5: hurt()

func tick(dt: float, input: Vector2, dash_pressed: bool, view_aim: Vector2 = Vector2.ZERO):
	if result != "": return
	parry_time = maxf(0,parry_time-dt)
	parry_cooldown = maxf(0,parry_cooldown-dt)
	special_cooldown = maxf(0,special_cooldown-dt)
	invulnerable -= dt
	combo_time -= dt
	camera_shake = maxf(0,camera_shake-dt)
	message_time -= dt
	if combo_time<=0: combo = 0
	if input.length_squared()>1: input = input.normalized()
	if view_aim.length_squared()>0: aim = view_aim.normalized()
	elif input.length_squared()>0: aim = input.normalized()
	dash_time = maxf(0,dash_time-dt)
	if training and training_step==2 and dash_time<=0: dash_ready = true
	if dash_pressed and dash_ready and (story_dash if story_mode else (training or profile.dash_unlocked)):
		dash_dir = unit(input) if input.length_squared()>0 else aim
		dash_time = 0.23
		dodge_recorded = false
		dash_ready = false
		camera_shake = 0.08
		events.append("dash")
		burst(player,Color("#f3be63"),10,65)
		if training and training_step==1:
			training_step = 2
			dummy()
			tell("TRAINING / DASH HIT",2)
	velocity += input*540*dt
	velocity *= exp(-(0.65 if low_gravity else 2.5 if input.length_squared()>0 else 5.2)*dt)
	velocity = velocity.limit_length(155*move_mult)
	if dash_time>0:
		velocity = dash_dir*430
		trail_timer -= dt
		if trail_timer<=0:
			burst(player-dash_dir*5,Color("#f16b38"),2,20)
			trail_timer = 0.025
	var prev = player
	resolve_motion(player+velocity*dt,velocity,6,0.05)
	player = resolved_pos
	velocity = resolved_vel
	if advanced and dash_time>0 and velocity.length()<400:
		if absf(velocity.x)<absf(dash_dir.x*400): dash_dir.x *= -1
		if absf(velocity.y)<absf(dash_dir.y*400): dash_dir.y *= -1
		dash_dir = unit(dash_dir)
		velocity = dash_dir*430
		wall_rebounds += 1
		events.append("dash")
	# The original character faces the last movement input, even when sliding
	# or touching a wall. Smooth only the artwork between input directions.
	facing_angle = lerp_angle(facing_angle,aim.angle(),1-exp(-55*dt))
	if training and training_step==0:
		training_distance += player.distance_to(prev)
		if training_distance>=50:
			training_step = 1
			tell("TRAINING / DASH",2)
	simulate_rope(dt)
	best_swing = maxf(best_swing,stone_speed)
	camera = camera.lerp(player,1-exp(-6*dt))
	camera.x = clampf(camera.x,240,480)
	camera.y = clampf(camera.y,135,285)
	if not training and not story_mode and enemies.is_empty():
		between -= dt
		if between<=0:
			if not endless and wave==6: result = "won"; return
			spawn_wave()
	update_enemies(dt)
	if result!="": return
	if training and training_step==3 and enemies.is_empty(): dummy()
	for i in range(bolts.size()-1,-1,-1):
		var b = bolts[i]
		b.pos += b.vel*dt
		b.life -= dt
		if project_point(b.pos,3).distance_squared_to(b.pos)>0.01: b.life = 0
		if b.pos.distance_to(player)<9 and not b.get("friendly",false):
			if advanced and parry_time>0 and not b.get("friendly",false):
				b.vel = -b.vel
				b.friendly = true
				parries += 1
				events.append("hit")
			else:
				if dash_time<=0 and not b.get("friendly",false): hurt()
				b.life = 0
		if b.get("friendly",false):
			for j in range(enemies.size()-1,-1,-1):
				var e = enemies[j]
				if b.pos.distance_to(e.pos)<RADII[e.kind]+4:
					if not e.get("story_boss",false) or e.get("vulnerable",true):
						e.hp -= damage_amount(e,5)
					b.life = 0
					if e.hp<=0 and not e.get("story_boss",false): defeat(j,false)
					break
		if b.life<=0: bolts.remove_at(i)
	for i in range(rings.size()-1,-1,-1):
		var r = rings[i]
		r.radius += 80*dt
		if not r.hit and absf(player.distance_to(r.pos)-r.radius)<7:
			r.hit = true
			if advanced and parry_time>0:
				parries += 1
			elif dash_time<=0: hurt()
		if r.radius>125: rings.remove_at(i)
	for i in range(pickups.size()-1,-1,-1):
		if player.distance_to(pickups[i].pos)<15:
			hp = mini(max_hp,hp+2)
			pickups.remove_at(i)
			events.append("heal")
	for i in range(particles.size()-1,-1,-1):
		var p = particles[i]
		p.life -= dt
		if p.life<=0: particles.remove_at(i); continue
		p.pos += p.vel*dt
		p.vel *= exp(-3*dt)
	melee_cooldown = maxf(0,melee_cooldown-dt)
	melee_swing = maxf(0,melee_swing-dt)

func try_melee() -> bool:
	if not story_mode or story_rope or melee_cooldown>0 or result!="": return false
	var reach = [24.0,30.0,19.0][melee_weapon]
	var damage = [2.7,4.2,2.0][melee_weapon]*(1+melee_tier*0.2)
	melee_cooldown = [0.34,0.56,0.23][melee_weapon]
	melee_swing = 0.18
	melee_serial += 1
	events.append("melee")
	for i in range(enemies.size()-1,-1,-1):
		var e = enemies[i]
		var delta = e.pos-player
		var radius = RADII[e.kind]
		if delta.length()>reach+radius or (delta.length_squared()>1 and unit(delta).dot(aim)<0.25): continue
		if e.get("story_boss",false) and not e.get("vulnerable",true): continue
		e.hp -= damage_amount(e,damage)
		burst(e.pos,Color("#f3be63"),8,65)
		events.append("hit")
		if e.hp<=0: defeat(i,false)
	return true

func damage_amount(e: Dictionary, amount: float, heavy: bool = false) -> float:
	var category = attack_category if attack_category>=0 else 0 if story_rope else 1
	var scale = damage_mult*mastery_mults[category]
	if advanced and e.get("variant","")=="shield" and not heavy:
		scale *= 0.45
	if advanced and e.get("variant","")=="wraith" and sin(e.phase*2)>0.65 and not heavy:
		scale *= 0.3
	return amount*scale

func parry() -> bool:
	if not advanced or parry_cooldown>0 or result!="": return false
	parry_time = 0.24
	parry_cooldown = 0.9
	events.append("melee")
	return true

func special(kind: int) -> bool:
	if not advanced or special_cooldown>0 or result!="": return false
	special_cooldown = [1.6,2.5,1.9][kind]
	var reach = [65.0,44.0,85.0][kind]
	var damage = [6.5,5.5,4.5][kind]
	for i in range(enemies.size()-1,-1,-1):
		var e = enemies[i]
		var d: Vector2 = e.pos-player
		if d.length()>reach+RADII[e.kind]: continue
		if kind!=1 and d.length()>1 and d.normalized().dot(aim)<(0.3 if kind==0 else -0.2): continue
		if e.get("story_boss",false) and not e.get("vulnerable",true): continue
		e.hp -= damage_amount(e,damage,true)
		burst(e.pos,Color("#f3be63"),10,70)
		if e.hp<=0 and not e.get("story_boss",false): defeat(i,false)
	burst(player+aim*18,Color("#f3be63"),15,85)
	events.append("melee")
	return true
