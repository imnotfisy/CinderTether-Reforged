extends RefCounted

const CombatPatterns = preload("res://scripts/combat_patterns.gd")

const WORLD = Vector2(720, 420)
const LINKS = 11
const STONE = [
	{"damage":1.0,"radius":1.0,"mass":1.0},
	{"damage":0.82,"radius":0.88,"mass":0.7},
	{"damage":1.4,"radius":1.18,"mass":1.4},
	{"damage":1.2,"radius":1.05,"mass":0.94},
	{"damage":1.05,"radius":1.12,"mass":1.08,"blast":1},
	{"damage":1.18,"radius":1.0,"mass":0.87,"chill":1},
	{"damage":1.26,"radius":0.9,"mass":0.72},
	{"damage":1.38,"radius":1.25,"mass":1.32},
	{"damage":1.24,"radius":1.06,"mass":0.83,"chill":1},
	{"damage":1.32,"radius":1.09,"mass":1.11,"blast":2},
	{"damage":1.55,"radius":1.1,"mass":1.24,"boss":0.35},
	{"damage":1.45,"radius":1.19,"mass":0.91,"chill":2},
	{"damage":1.62,"radius":1.05,"mass":1.08,"critical":0.4},
	{"damage":1.5,"radius":1.29,"mass":1.18,"blast":3},
	{"damage":1.68,"radius":1.12,"mass":0.92,"chill":1,"blast":2},
	{"damage":1.88,"radius":1.3,"mass":1.45,"boss":0.5},
	{"damage":1.71,"radius":1.23,"mass":0.83,"critical":0.6},
	{"damage":1.84,"radius":1.22,"mass":1.05,"chill":2,"blast":3},
	{"damage":2.05,"radius":1.35,"mass":1.2,"blast":4,"boss":0.65},
	{"damage":2.22,"radius":1.28,"mass":1.0,"chill":2,"blast":5,"critical":0.5}]
const ROPE = [
	{"length":1.0,"retention":0.0},{"length":0.88,"retention":-0.0006},
	{"length":1.16,"retention":0.0004},{"length":1.27,"retention":-0.0003},
	{"length":1.05,"retention":0.0005,"cut":1},{"length":1.12,"retention":0.0001,"guard":0.14},
	{"length":1.16,"retention":0.0006,"flick":0.1},
	{"length":1.22,"retention":0.0007,"cut":2},
	{"length":1.1,"retention":0.0008,"guard":0.18},
	{"length":1.3,"retention":0.0004,"magnet":60},
	{"length":1.2,"retention":0.0008,"flick":0.14,"cut":2},
	{"length":1.34,"retention":0.0005,"cut":3},
	{"length":1.15,"retention":0.001,"guard":0.2,"magnet":80},
	{"length":1.29,"retention":0.0008,"cut":4,"flick":0.15},
	{"length":1.38,"retention":0.0009,"guard":0.15,"cut":3},
	{"length":1.23,"retention":0.001,"flick":0.2,"guard":0.2},
	{"length":1.32,"retention":0.001,"magnet":110,"cut":5},
	{"length":1.43,"retention":0.001,"cut":5,"guard":0.2},
	{"length":1.37,"retention":0.0012,"flick":0.2,"cut":7},
	{"length":1.48,"retention":0.0012,"guard":0.24,"cut":8,"magnet":125}]
const BOSSES = [3,16,17,18]
const TITLES = ["FURNACE WARDEN","GLASS ORACLE","THE ANVIL","STORM REGENT"]
const POINTS = [100,160,240,1500,180,120,280,200,220,250,240,260,215,250,310,270,1800,2100,2500]
var xp = 0
var paid_xp = 0
var rank_bonus = 0
const RADII = [9.0,9.0,13.0,21.0,9.0,9.0,13.0,11.0,10.0,14.0,10.0,10.0,10.0,10.0,12.0,11.0,20.0,22.0,21.0]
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
const BASE_HP = 500
const ARMOR = 50
const CONTACT = 3
const SPECIAL = [0,5,0,7,5,0,6,0,6,7,5,6,6,7,0,5,7,7,7]
var hp = BASE_HP
var max_hp = BASE_HP
var changes = []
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
var reel = 0.0
var practice = false
var flick_cd = 0.0
var tactics = CombatPatterns.new()
var draft_due = false
var perks = [0,0,0,0,0,0,0,0]
var trail = []
var trail_time = 0.0
var best_combo = 0
var paid = 0
var bonus_reach = 1.0
var ghosts = []
var flashes = []
var cleared = 0
var boss_alive = false
var result = ""
var message = ""
var message_time = 0.0
var dirty = false
var rng = RandomNumberGenerator.new()
var parry_time = 0.0
var parry_cooldown = 0.0
var kills = 0
var dash_kills = 0
var best_swing = 0.0
var parries = 0
func _init():
	layouts = JSON.parse_string(FileAccess.get_file_as_string("res://assets/art/layouts.json"))
	rng.randomize()

func link_length() -> float:
	var length = f32(f32(f32(5.1) + f32(profile.rope_tier * f32(0.42))) * f32(ROPE[profile.rope_equipped].length))
	return length*bonus_reach*(1.0-0.52*reel)

func f32(value: float) -> float:
	# Vector2 components use single precision in the standard Godot build.
	return Vector2(value,0).x

func stone_radius() -> float:
	return (7.0 + profile.stone_tier * 0.8) * STONE[profile.stone_equipped].radius

func start(which: int, settings: Dictionary, sandbox := false):
	reel = 0.0
	practice = sandbox
	flick_cd = 0.0
	profile = settings
	xp = 0
	paid_xp = 0
	rank_bonus = mini(50,settings.get("xp",0)/500)
	dirty = false
	perks.fill(0)
	bonus_reach = 1.0
	draft_due = false
	paid = 0
	cleared = 0
	boss_alive = false
	best_combo = 0
	kills = 0
	dash_kills = 0
	parries = 0
	best_swing = 0.0
	parry_time = 0
	parry_cooldown = 0
	trail_time = 0
	trail.clear()
	ghosts.clear()
	flashes.clear()
	level = which
	pillars.clear()
	for b in layouts[level]:
		pillars.append(Rect2(b.x,b.y,b.w,b.h))
	tactics.rebuild(pillars)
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
	hp = BASE_HP
	max_hp = BASE_HP
	changes.clear()
	invulnerable = 1.6
	dash_time = 0
	trail_timer = 0
	dash_ready = practice or profile.dash_unlocked
	stone_speed = 0
	score = 0
	combo = 0
	earned = 0
	wave = 0
	between = 1.6
	camera_shake = 0
	combo_time = 0
	result = ""
	tell("CIRCLE WITH WASD TO SWING THE STONE",1.55)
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
	return base_health(kind,w)*(1.0+maxi(0,w-5)*0.018)

func base_health(kind: int, w: int) -> float:
	match kind:
		1: return 3+w*0.3
		2: return 7+w*0.5
		3: return 32+w*2.5
		8: return 4+w*0.28
		9: return 6+w*0.32
		10: return 4+w*0.25
		11: return 5+w*0.29
		4: return 4+w*0.3
		5: return 2+w*0.2
		6: return 8+w*0.4
		7: return 5+w*0.3
		12: return 3+w*0.26
		13: return 4+w*0.3
		14: return 6+w*0.32
		15: return 5+w*0.36
		16: return 40+w*2.8
		17: return 50+w*3
		18: return 56+w*3.2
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
		"hp":amount,"max_hp":amount,"timer":rng.randf_range(1,2.4),"phase":rng.randf()*6,
		"lock":0.0,"wind":0.0,"rush":0.0,"target":p,"route":Vector2.ZERO,"blocked":false,
		"think":rng.randf()*0.12,"push":Vector2.ZERO,"side":rng.randi_range(0,1)*2-1,
		"chill":0.0,"snare":0.0,"birth":0.4,"elite":0,"enraged":false})
	if kind in BOSSES: boss_alive = true

func spawn_wave():
	wave += 1
	between = 1.45
	var boss = wave%6==0
	var pool = [0,0,0,0]
	for i in range(mini(wave-1,9)):
		pool.append([1,4,5,2,8,7,9,6,10][i])
	if wave>=5: pool.append(11)
	for i in range(4):
		if wave>=4+i*2: pool.append(12+i)
	var boss_index = maxi(0,wave/6-1)%BOSSES.size()
	var count = mini(24,4+wave) if not boss else mini(14,3+wave/2)
	for i in range(count):
		var k = pool[rng.randi_range(0,pool.size()-1)]
		if i==0: k = BOSSES[boss_index] if boss else [0,1,4,5,8,2,9,6,10,11,7,2][(wave-1)%12]
		if i==1 and wave>2: k = [8,9,10,11][(wave-3)%4]
		if i==2 and wave>=4: k = 12+((wave-4)/2)%4
		var p = Vector2.ZERO
		var fallback = Vector2.ZERO
		var max_distance = 0.0
		for attempt in range(36):
			var a = float(i)/count*TAU + rng.randf_range(-0.2,0.2)+attempt*0.71
			p = project_point(Vector2(360+cos(a)*285,210+sin(a)*156),RADII[k])
			if p.distance_to(player)>max_distance:
				max_distance = p.distance_to(player)
				fallback = p
			if p.distance_to(player)>135 and not enemies.any(func(e): return e.pos.distance_to(p)<26): break
		if p.distance_to(player)<135: p = fallback
		var elite = 0
		if k not in BOSSES and wave>=5 and i%8==2:
			elite = 1 if (wave+i/8)%2 else 2
		spawn_enemy(k,p,health(k,wave)*(1.55 if elite==2 else 1.0))
		enemies.back().elite = elite
		burst(p,Color("#f16b38"),8,40)
	tell(TITLES[boss_index] if boss else "WAVE %02d" % wave,1.2)
	events.append("boss" if boss else "wave")

func next_floor():
	level = (level+1)%layouts.size()
	pillars.clear()
	for b in layouts[level]: pillars.append(Rect2(b.x,b.y,b.w,b.h))
	tactics.rebuild(pillars)
	player = Vector2(360,210)
	camera = player
	velocity = Vector2.ZERO
	for i in range(LINKS+1):
		rope[i] = player-Vector2(i*link_length(),0)
		old[i] = rope[i]
	trail.clear()
	changes.clear()
	# A drop on the last kill remains available after the draft.
	for item in pickups: item.pos = project_point(item.pos,9)
	invulnerable = 2.0

func choose_perk(i):
	if not draft_due: return
	perks[i] += 1
	if i==1: bonus_reach = 1+0.08*minf(4,perks[i])
	if i==2: max_hp += 50
	hp = mini(max_hp,hp+(75 if i==2 else 10))
	draft_due = false
	if wave%3==0:
		reel = 0
		dash_time = 0
		ghosts.clear()
		flashes.clear()
		particles.clear()
		next_floor()
	between = 1.45

func pulse(p, damage: int, radius := 125):
	rings.append({"pos":p,"radius":0.0,"damage":damage,"limit":radius,"hit":false})

func simulate_rope(dt: float):
	rope[0] = player
	old[0] = player
	var length = link_length()
	var retention = minf(f32(0.999),f32(f32(f32(0.994)+f32(profile.rope_tier*f32(0.001)))
		+f32(ROPE[profile.rope_equipped].retention)))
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

func flick_delay():
	return 0.6-ROPE[profile.rope_equipped].get("flick",0.0)-profile.get("quick",0)*0.03

func combo_window():
	return 2.2+0.4*perks[6]+profile.get("chain",0)*0.25

func reward(points: int):
	var multiplier = 1.0+maxi(0,wave-1)*0.085
	earned += roundi(points*multiplier*(1+rank_bonus*0.01+profile.get("bounty",0)*0.05))
	xp += roundi(points*multiplier*0.6*(1+profile.get("study",0)*0.06))

func flick_rope(direction: Vector2):
	if flick_cd>0 or result!="" or draft_due: return
	flick_cd = flick_delay()
	events.append("melee")
	var side = Vector2(-direction.y,direction.x)
	var impulse = (direction+side*0.8).normalized()*(2.5+profile.get("snap",0)*0.25)
	old[LINKS] = rope[LINKS]-impulse

func defeat(index: int, via_dash: bool):
	var e = enemies[index]
	discover(e.kind)
	kills += 1
	if via_dash: dash_kills += 1
	elif practice or profile.dash_unlocked: dash_ready = true
	combo += 1
	best_combo = maxi(combo,best_combo)
	combo_time = combo_window()
	var points = POINTS[e.kind]
	if e.elite: points *= 2
	score += points*mini(combo,5)
	reward(points/10+perks[6]*2)
	burst(e.pos,Color("#f3be63") if via_dash else Color("#f16b38"),22,95)
	flashes.append({"pos":e.pos,"ttl":0.22,"size":RADII[e.kind]*1.8,"color":Color("#ffac54")})
	events.append("break")
	if e.kind in BOSSES: boss_alive = false
	if not practice and pickups.size()<4 and (e.kind in BOSSES or rng.randf()<0.018): pickups.append({"pos":e.pos})
	enemies.remove_at(index)
	if e.kind==7:
		for j in [-1,1]: spawn_enemy(5,project_point(e.pos+Vector2(j*12,0),9),health(5,wave))

func change_hp(amount: int):
	var before = hp
	hp = clampi(hp+amount,0,max_hp)
	if hp!=before:
		changes.append({"pos":player,"amount":hp-before,"ttl":0.78})

func hurt(amount := CONTACT):
	if invulnerable>0 or practice or hp<=0: return
	change_hp(-amount)
	invulnerable = 0.38+0.04*profile.get("ward",0)
	camera_shake = 0.18
	burst(player,Color("#f16b38"),12,70)
	if hp<=0:
		result = "dead"
		events.append("dead")
	else: events.append("hurt")

func spark(p,size,color):
	flashes.append({"pos":p,"size":size,"color":color,"ttl":0.22})

func update_enemies(dt: float):
	var tip = rope[LINKS]
	var stone = STONE[profile.stone_equipped]
	var splash = perks[3]+stone.get("blast",0)+profile.get("burst",0)*0.35
	var chill = perks[4]+stone.get("chill",0)+profile.get("freeze",0)*0.15
	var snare = 1+profile.get("barbs",0)+perks[5]+ROPE[profile.rope_equipped].get("cut",0)
	for i in range(enemies.size()-1,-1,-1):
		var e = enemies[i]
		var radius = RADII[e.kind]
		if e.hp<=0:
			defeat(i,false)
			continue
		if absf(e.pos.x-camera.x)<240 and absf(e.pos.y-camera.y)<135: discover(e.kind)
		e.birth -= dt
		if e.birth>0: continue
		if dash_time>0 and player.distance_to(e.pos)<radius+8:
			if e.kind not in BOSSES:
				defeat(i,true)
				continue
			if not e.get("dashed",false):
				e.dashed = true
				e.hp -= 14+profile.get("ram",0)*3
				e.lock = 0.18
				if e.hp<=0:
					defeat(i,true)
					continue
		if dash_time<=0: e.dashed = false
		if e.kind in BOSSES and not e.enraged and e.hp<=e.max_hp*0.5:
			e.enraged = true
			spark(e.pos,55,Color("#f16b38"))
			tell(TITLES[BOSSES.find(e.kind)]+" / OVERHEAT",1)
		e.lock -= dt
		e.timer -= dt
		e.chill -= dt
		e.snare -= dt
		var desired = Vector2.ZERO if practice else tactics.decide(self,e,dt,radius)
		if e.chill>0: desired *= 0.53
		e.phase += dt*(2.0+e.vel.length()*0.11)
		e.vel = e.vel.lerp(desired,minf(1,dt*(18 if e.rush>0 or e.wind>0 else 6)))
		e.pos = project_point(e.pos+e.vel*dt,radius)
		if not e.get("dash_only",false) and snare>0 and stone_speed>58 and e.snare<=0 and e.pos.distance_to(player)<link_length()*LINKS+radius:
			for j in range(1,LINKS):
				if rope[j].distance_squared_to(e.pos)<pow(radius+1,2):
					e.snare = 0.6-profile.get("saw",0)*0.05
					e.hp -= 0.42*snare
					burst(rope[j],Color("#73e4ca"),4,40)
					break
		if not e.get("dash_only",false) and e.lock<=0 and tip.distance_to(e.pos)<radius+stone_radius() and stone_speed>58:
			var impact = clampf(stone_speed/65,1,3.6)*(1+profile.stone_tier*0.32)*STONE[profile.stone_equipped].damage
			impact *= 1+0.22*perks[0]
			if stone_speed>=215: impact *= 1+profile.get("fracture",0)*0.16+stone.get("critical",0.0)
			if e.kind in BOSSES: impact *= 1+profile.get("slayer",0)*0.1+stone.get("boss",0.0)
			if e.elite: impact *= 1+profile.get("breaker",0)*0.15
			e.hp -= impact
			e.lock = 0.27
			e.chill = 0.65*chill
			e.vel += unit(e.pos-tip)*minf(100,stone_speed*0.25)
			camera_shake = 0.1
			burst(tip,Color("#f3be63"),12,85)
			events.append("hit")
			if splash>0:
				spark(tip,42,Color("#ff8b45"))
				for other in enemies:
					if other.pos!=e.pos and other.pos.distance_squared_to(tip)<1764:
						other.hp -= 0.65*splash
		if e.hp<=0:
			defeat(i,false)
			continue
		if dash_time<=0 and player.distance_to(e.pos)<radius+5:
			hurt(SPECIAL[e.kind] if e.rush>0 else CONTACT)

func tick(dt: float, input: Vector2, dash_pressed: bool, reeling := false):
	if result != "" or draft_due: return
	flick_cd = maxf(0,flick_cd-dt)
	parry_time = maxf(0,parry_time-dt)
	parry_cooldown = maxf(0,parry_cooldown-dt)
	invulnerable -= dt
	combo_time -= dt
	camera_shake = maxf(0,camera_shake-dt)
	message_time -= dt
	if combo_time<=0: combo = 0
	if input.length_squared()>1: input = input.normalized()
	if input.length_squared()>0: aim = input.normalized()
	dash_time = maxf(0,dash_time-dt)
	if dash_pressed and dash_ready and (practice or profile.dash_unlocked):
		dash_dir = unit(input) if input.length_squared()>0 else aim
		dash_time = 0.23
		dash_ready = false
		camera_shake = 0.08
		events.append("dash")
		burst(player,Color("#f3be63"),10,65)
	velocity += input*540*dt
	velocity *= exp(-(2.5 if input.length_squared()>0 else 5.2)*dt)
	velocity = velocity.limit_length(155)
	if dash_time>0:
		velocity = dash_dir*430
		trail_timer -= dt
		if trail_timer<=0:
			burst(player-dash_dir*5,Color("#f16b38"),2,20)
			trail_timer = 0.025
	if dash_time>0 and trail_timer>=0.025: ghosts.append({"pos":player,"ttl":0.15})
	resolve_motion(player+velocity*dt,velocity,6,0.05)
	player = resolved_pos
	velocity = resolved_vel
	# The original character faces the last movement input, even when sliding
	# or touching a wall. Smooth only the artwork between input directions.
	facing_angle = lerp_angle(facing_angle,aim.angle(),1-exp(-55*dt))
	reel = move_toward(reel,1.0 if reeling else 0.0,dt*(2.8 if reeling else 4.2))
	simulate_rope(dt)
	trail_time -= dt
	if trail_time<=0:
		trail_time = 0.016
		trail.append(rope[LINKS])
		if trail.size()>10: trail.pop_front()
	for group in [ghosts,flashes,changes]:
		for i in range(group.size()-1,-1,-1):
			group[i].ttl -= dt
			if group[i].ttl<=0: group.remove_at(i)
	best_swing = maxf(best_swing,stone_speed)
	camera = camera.lerp(player,1-exp(-6*dt))
	camera.x = clampf(camera.x,240,480)
	camera.y = clampf(camera.y,135,285)
	if not practice and enemies.is_empty():
		if cleared<wave:
			cleared = wave
			reward(15+wave*2)
			bolts.clear()
			rings.clear()
			if not profile.dash_unlocked:
				profile.dash_unlocked = true
				dash_ready = true
				tell("DASH UNLOCKED / SPACE",1.4)
			if wave%3==0: draft_due = true
			dirty = true
			return
		between -= dt
		if between<=0: spawn_wave()
	update_enemies(dt)
	if result!="": return
	for i in range(bolts.size()-1,-1,-1):
		var b = bolts[i]
		b.pos += b.vel*dt
		b.life -= dt
		if project_point(b.pos,3).distance_squared_to(b.pos)>0.01: b.life = 0
		if b.life>0 and not b.get("friendly",false):
			if stone_speed>58 and b.pos.distance_to(rope[LINKS])<stone_radius()+4:
				b.life = 0
				burst(b.pos,Color("#62dacf"),6,50)
			elif b.pos.distance_to(player)<(24 if parry_time>0 else 9):
				if parry_time>0:
					b.vel *= -1.5
					b.friendly = true
					parries += 1
					events.append("parry")
				else:
					if dash_time<=0: hurt(b.get("damage",5))
					b.life = 0
		if b.get("friendly",false):
			for j in range(enemies.size()-1,-1,-1):
				var e = enemies[j]
				if b.pos.distance_to(e.pos)<RADII[e.kind]+4:
					e.hp -= 5+2*perks[7]+profile.get("mirror",0)*2
					b.life = 0
					if e.hp<=0: defeat(j,false)
					break
		if b.life<=0: bolts.remove_at(i)
	for i in range(rings.size()-1,-1,-1):
		var r = rings[i]
		r.radius += 80*dt
		if not r.hit and absf(player.distance_to(r.pos)-r.radius)<7:
			r.hit = true
			if parry_time>0:
				parries += 1
				events.append("parry")
			elif dash_time<=0: hurt(r.damage)
		if r.radius>r.limit: rings.remove_at(i)
	for i in range(pickups.size()-1,-1,-1):
		var distance = player.distance_to(pickups[i].pos)
		if hp>=max_hp: continue
		var pull = 40 if practice else 40+profile.get("magnet",0)*32+perks[7]*24+ROPE[profile.rope_equipped].get("magnet",0)
		if distance<pull:
			pickups[i].pos = pickups[i].pos.move_toward(player,180*dt)
		if distance<15:
			change_hp(ARMOR+profile.get("repair",0)*5)
			pickups.remove_at(i)
			events.append("heal")
	for i in range(particles.size()-1,-1,-1):
		var p = particles[i]
		p.life -= dt
		if p.life<=0: particles.remove_at(i); continue
		p.pos += p.vel*dt
		p.vel *= exp(-3*dt)

func parry() -> bool:
	if parry_cooldown>0 or result!="": return false
	parry_time = 0.24+ROPE[profile.rope_equipped].get("guard",0.0)
	parry_cooldown = maxf(0.4,0.95-0.08*profile.get("guard",0))
	events.append("guard")
	return true
