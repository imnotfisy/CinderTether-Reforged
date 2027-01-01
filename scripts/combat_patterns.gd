extends RefCounted

# Keep path queries staggered. Direct sight and short-range steering take
# precedence over the grid, which is only used for obstructed approaches.
var grids = {}
var obstacles = []
const SPEED = [38,50,28,33,34,65,26,37,52,38,43,60,64,35,37,43,41,30,50]
const RANGE = [0,130,0,175,182,0,115,0,145,185,180,140,66,245,240,165,235,220,210]
const DELAY = [0,2.5,0,2.25,2.0,0,3.6,0,2.4,3.3,3,2.8,2.1,2.7,3.7,2.1,2.35,2.8,2.65]

func rebuild(pillars):
	grids.clear()
	obstacles.clear()
	for size in [10,14,22]:
		var map = AStarGrid2D.new()
		map.region = Rect2i(0,0,60,35)
		map.cell_size = Vector2.ONE*12
		map.offset = Vector2.ONE*6
		map.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
		map.update()
		var walls = []
		for b in pillars: walls.append(b.grow(size))
		for x in range(60):
			for y in range(35):
				var cell = Vector2i(x,y)
				var p = map.get_point_position(cell)
				if not Rect2(22,27,676,371).grow(-size).has_point(p):
					map.set_point_solid(cell)
					continue
				for b in walls:
					if b.has_point(p):
						map.set_point_solid(cell)
						break
		grids[size] = map
		obstacles.append(walls)

func nearest(map, p):
	var id = Vector2i(p/12)
	if not map.is_point_solid(id): return id
	for r in range(1,5):
		for dy in range(-r,r+1):
			for dx in range(-r,r+1):
				var cell = id+Vector2i(dx,dy)
				if map.is_in_boundsv(cell) and not map.is_point_solid(cell): return cell
	return id

func crosses(b: Rect2, p: Vector2, q: Vector2) -> bool:
	var v = q-p
	var a = b.position-p
	var z = b.end-p
	var lo = 0.0
	var hi = 1.0
	for axis in [0,1]:
		if absf(v[axis])<0.0001:
			if a[axis]>0 or z[axis]<0: return false
		else:
			var t1 = a[axis]/v[axis]
			var t2 = z[axis]/v[axis]
			lo = maxf(lo,minf(t1,t2))
			hi = minf(hi,maxf(t1,t2))
			if lo>hi: return false
	return true

func steer(sim,e,radius):
	var size = 10 if radius<=10 else 14 if radius<=14 else 22
	e.route = Vector2.ZERO
	e.blocked = false
	var walls = obstacles[0 if size==10 else 1 if size==14 else 2]
	for b in walls:
		if crosses(b,e.pos,sim.player):
			e.blocked = true
			break
	if e.blocked:
		var map = grids[size]
		var path = map.get_point_path(nearest(map,e.pos),nearest(map,sim.player),true)
		if path.size()>1: e.route = path[1]
		elif path.size()==1: e.route = path[0]
	var push = Vector2.ZERO
	for other in sim.enemies:
		var d = e.pos-other.pos
		var ds = d.length_squared()
		if ds<0.01 or ds>1600: continue
		var space = radius+sim.RADII[other.kind]+6
		if ds<space*space:
			push += d.normalized()*minf(2.2,space*space/ds-1)
	e.push = push.limit_length(1.6)

func shoot(sim,e,dir,speed):
	var scale = 1.0+minf(0.4,maxi(0,sim.wave-1)*0.009)
	sim.bolts.append({"pos":e.pos,"damage":sim.SPECIAL[e.kind],"vel":dir*speed*scale,"life":2.8})

func decide(sim,e,dt,radius):
	var k = e.kind
	var d = e.pos.distance_to(sim.player)
	var toward = sim.unit(sim.player-e.pos)
	var speed = SPEED[k]*(1.0+minf(0.55,sim.wave*0.014))
	if e.elite==1 or e.enraged: speed *= 1.25
	e.think -= dt
	if e.think<=0:
		e.think = 0.12
		steer(sim,e,radius)
	if e.rush>0:
		e.rush -= dt
		return e.dir*speed*3.65
	if e.wind>0:
		e.wind -= dt
		if e.wind<=0:
			e.timer = DELAY[k]/(1.0+minf(0.42,sim.wave*0.012))
			match k:
				1,8: e.rush = 0.45
				3:
					sim.pulse(e.pos,sim.SPECIAL[k])
					var count = 10 if e.enraged else 8
					for j in range(count):
						shoot(sim,e,e.dir.rotated(j*TAU/count),82)
					if e.enraged:
						e.rush = 0.52
						e.timer = 1.8
				4: shoot(sim,e,e.dir,113)
				6: sim.pulse(e.pos,sim.SPECIAL[k])
				9: sim.pulse(e.target,sim.SPECIAL[k],56)
				10:
					for angle in [-0.32,0.0,0.32]: shoot(sim,e,e.dir.rotated(angle),104)
				11:
					e.pos = e.target
					sim.burst(e.pos,Color("#d7a2ff"),14,50)
					e.rush = 0.29
				12:
					sim.pulse(e.pos,sim.SPECIAL[k],82)
					e.vel = -e.dir*180
				13:
					shoot(sim,e,e.dir,213)
				14:
					for ally in sim.enemies:
						if ally!=e and ally.kind not in sim.BOSSES and ally.hp>0 and ally.pos.distance_to(e.pos)<98:
							ally.hp = minf(ally.max_hp,ally.hp+2.5)
							sim.spark(ally.pos,14,Color("#86ef9a"))
					sim.spark(e.pos,98,Color("#86ef9a"))
				15:
					for j in range(4): shoot(sim,e,e.dir.rotated(j*PI/2),101)
				16:
					# Alternating spokes leave moving gaps in the Oracle's volley.
					var n = 12 if e.enraged else 8
					for j in range(n):
						shoot(sim,e,e.dir.rotated((j+e.side*0.25)*TAU/n),125 if j%2 else 77)
					e.side *= -1
					if e.enraged: e.timer *= 0.66
				17:
					for mark in e.marks: sim.pulse(mark,sim.SPECIAL[k],68)
					if e.enraged: sim.pulse(e.pos,sim.SPECIAL[k],150)
				18:
					e.rush = 0.62
					for sign in [-1,1]:
						shoot(sim,e,e.dir.rotated(sign*0.42),134)
						if e.enraged and sim.enemies.size()<18:
							sim.spawn_enemy(12,sim.project_point(e.pos+e.dir.orthogonal()*sign*32,10),sim.health(12,sim.wave))
			sim.events.append("bolt")
		return Vector2.ZERO
	if e.timer<=0 and RANGE[k]>0 and d<RANGE[k] and (not e.blocked or k in [6,9,11,14,17]):
		e.wind = 0.85 if k in [3,9,11,13,16,17,18] else 0.55
		e.target = sim.project_point(sim.player+sim.velocity*(0.22 if k in [8,9,10] else 0.0),8)
		e.dir = sim.unit(e.target-e.pos)
		if k==17:
			e.marks = []
			for j in [-1,0,1]:
				e.marks.append(sim.project_point(e.target+j*e.dir.orthogonal()*78,6))
		if k==11:
			e.target = sim.project_point(sim.player+Vector2(-toward.y,toward.x)*e.side*76,radius)
			e.dir = sim.unit(sim.player-e.target)
			e.side *= -1
		return Vector2.ZERO
	var wish = toward
	var left = Vector2(-toward.y,toward.x)*e.side
	if e.blocked and e.route!=Vector2.ZERO:
		wish = sim.unit(e.route-e.pos)
	elif k in [4,9,10,13,14,15,16]:
		wish = (toward*clampf((d-(175 if k==13 else 117))/43,-1,1)+left*(0.74 if k==10 else 0.28)).limit_length(1)
	elif k in [5,8]:
		wish = (toward+left*minf(0.8,d/115)).normalized()
	elif k==0:
		# Cut across the player's path when a tight orbit would keep
		# a crawler circling inside the sweep indefinitely.
		var lead = clampf((115-d)/60,0,1)*0.56
		wish = (sim.unit(sim.player+sim.velocity*lead-e.pos)+left*sin(e.phase)*0.28).normalized()
	return (wish+e.push).limit_length(1.25)*speed
