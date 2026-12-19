extends RefCounted

const WALL = preload("res://assets/fps/wall.png")
const HANDS = [preload("res://assets/fps/hand_flail.png"), preload("res://assets/fps/hand_blade.png"),
	preload("res://assets/fps/hand_caster.png"), preload("res://assets/fps/hand_scatter.png")]
const LEFT_HAND = preload("res://assets/fps/hand_left.png")
const MAUL = preload("res://assets/fps/hand_maul.png")
const BATONS = preload("res://assets/fps/hand_batons.png")
const ENEMIES = [
	preload("res://assets/fps/enemy_0.png"),preload("res://assets/fps/enemy_1.png"),
	preload("res://assets/fps/enemy_2.png"),preload("res://assets/fps/enemy_3.png"),
	preload("res://assets/fps/enemy_4.png"),preload("res://assets/fps/enemy_5.png"),
	preload("res://assets/fps/enemy_6.png"),preload("res://assets/fps/enemy_7.png")]
const BOSSES = [
	preload("res://assets/story/boss_0.png"),preload("res://assets/story/boss_1.png"),
	preload("res://assets/story/boss_2.png"),preload("res://assets/story/boss_3.png"),
	preload("res://assets/story/boss_4.png")]
const PLANE = 0.72
const COLUMNS = 160
const VIEW_W = 480.0
const HORIZON = 121.0
const WALL_HEIGHT = 44.0
const FOCAL = VIEW_W/(2.0*PLANE)

var depth := PackedFloat32Array()

# The ray direction is intentionally not normalized. Its parameter is camera depth.
func ray_box(origin: Vector2, ray: Vector2, box: Rect2) -> Vector3:
	var dx = ray.x if absf(ray.x)>0.00001 else 0.00001
	var dy = ray.y if absf(ray.y)>0.00001 else 0.00001
	var ax = (box.position.x-origin.x)/dx
	var bx = (box.end.x-origin.x)/dx
	var ay = (box.position.y-origin.y)/dy
	var by = (box.end.y-origin.y)/dy
	var nx = minf(ax,bx)
	var ny = minf(ay,by)
	var near = maxf(nx,ny)
	var far = minf(maxf(ax,bx),maxf(ay,by))
	if far<maxf(near,0.01) or near<=0: return Vector3(-1,0,0)
	var hit = origin+ray*near
	var side = 0.0 if nx>ny else 1.0
	var u = fposmod(hit.y if side==0 else hit.x,32.0)/32.0
	return Vector3(near,u,side)

func walls(sim) -> Array:
	var boxes: Array = [Rect2(0,0,22,420),Rect2(698,0,22,420),
		Rect2(0,0,720,27),Rect2(0,398,720,22)]
	boxes.append_array(sim.pillars)
	return boxes

func cast(origin: Vector2, ray: Vector2, boxes: Array) -> Vector3:
	var best = Vector3(2000,0,0)
	for box in boxes:
		var hit = ray_box(origin,ray,box)
		if hit.x>0 and hit.x<best.x: best = hit
	return best

func visible_line(sim, destination: Vector2) -> bool:
	var delta: Vector2 = destination-sim.player
	if delta.length()<0.01: return true
	var hit = cast(sim.player,delta.normalized(),walls(sim))
	return hit.x>=delta.length()-4

func render(canvas, sim, yaw: float, clock: float, weapon: int, kick: float, pitch: float = 0.0):
	var forward = Vector2.RIGHT.rotated(yaw)
	var right = Vector2(-forward.y,forward.x)
	var bob = sin(clock*12)*minf(2.0,sim.velocity.length()*0.015)
	var horizon = HORIZON+bob+pitch*110
	# Ceiling and floor use discrete bands to retain the pixel-art appearance.
	for i in range(30):
		var t = i/29.0
		var ceiling = Color("#15151d").lerp(Color("#594044"),t*t)
		canvas.draw_rect(Rect2(0,i*horizon/30,480,horizon/30+1),ceiling)
		var floor_col = Color("#594044").lerp(Color("#211b23"),t)
		canvas.draw_rect(Rect2(0,horizon+i*(270-horizon)/30,480,(270-horizon)/30+1),floor_col)
	for x in range(-500,1000,55):
		canvas.draw_line(Vector2(240,horizon),Vector2(x,270),Color("#413039"),1)
		canvas.draw_line(Vector2(240,horizon),Vector2(x,0),Color("#35282f"),1)
	for i in range(1,18):
		var t = float(i)/17
		var y = horizon+(270-horizon)*t*t
		canvas.draw_line(Vector2(0,y),Vector2(480,y),Color("#382c33"),1)
		canvas.draw_line(Vector2(0,horizon-(horizon)*t*t),Vector2(480,horizon-horizon*t*t),Color("#30262d"),1)
	var boxes = walls(sim)
	depth.resize(COLUMNS)
	for col in range(COLUMNS):
		var camera_x = (2.0*(col+0.5)/COLUMNS-1.0)*PLANE
		var hit = cast(sim.player,forward+right*camera_x,boxes)
		var dist = maxf(2,hit.x)
		depth[col] = dist
		var height = minf(1800,WALL_HEIGHT*FOCAL/dist)
		var shade = clampf(1.22-dist/500,0.22,1.0)*(0.82 if hit.z>0 else 1.0)
		var tint = Color(shade,shade,shade)
		var u = clampf(hit.y*64,0,63)
		canvas.draw_texture_rect_region(WALL,Rect2(col*3,horizon-height/2,3.1,height),Rect2(u,0,1,96),tint)
	var sprites = []
	for e in sim.enemies:
		var delta: Vector2 = e.pos-sim.player
		var z = delta.dot(forward)
		if z<2: continue
		var boss = e.get("story_boss",false)
		var tex: Texture2D = BOSSES[sim.level] if boss else ENEMIES[e.kind]
		var size = 43.0 if boss else [16.0,17.0,23.0,33.0,17.0,15.0,23.0,20.0][e.kind]
		sprites.append({"z":z,"x":240+delta.dot(right)*FOCAL/z,"size":size,"tex":tex})
	sprites.sort_custom(func(a,b): return a.z>b.z)
	for s in sprites:
		var h = minf(900,s.size*FOCAL/s.z)
		var w = h*float(s.tex.get_width())/s.tex.get_height()
		var left = s.x-w/2
		var top = horizon-h/2
		var first = maxi(0,int(floor(left/3)))
		var last = mini(COLUMNS-1,int(ceil((left+w)/3)))
		for col in range(first,last+1):
			if s.z>=depth[col]: continue
			var sx = clampf((col*3-left)/w*s.tex.get_width(),0,s.tex.get_width()-1)
			var sw = minf(3/w*s.tex.get_width(),s.tex.get_width()-sx)
			if sw>0:
				canvas.draw_texture_rect_region(s.tex,Rect2(col*3,top,3.1,h),
					Rect2(sx,0,sw,s.tex.get_height()))
	draw_threats(canvas,sim,forward,right,horizon)
	# The chain is drawn behind the gauntlet and follows the swing animation.
	var hand_pos = Vector2(173,75+bob)
	var hand_scale = 1.9
	if weapon==0:
		var palm = hand_pos+Vector2(99,59)*hand_scale
		var tip = Vector2(285+sin(clock*3+kick*7)*62,148+cos(clock*3+kick*7)*28)
		if kick>0: tip = Vector2(105+kick*700,105+kick*300)
		var last = palm
		for i in range(1,13):
			var t = i/12.0
			var p = palm.lerp(tip,t)+Vector2(0,sin(t*PI)*18)
			canvas.draw_line(last,p,Color("#17151d"),5)
			canvas.draw_line(last,p,Color("#bd8952"),2)
			last = p
		canvas.sprite("stone_0",tip,1.8)
	var hand_tex: Texture2D = HANDS[weapon]
	if weapon==1 and sim.melee_weapon==1: hand_tex = MAUL
	if weapon==1 and sim.melee_weapon==2: hand_tex = BATONS
	var recoil = Vector2(0,-kick*35)
	canvas.draw_texture_rect(LEFT_HAND,Rect2(Vector2(-32,116+bob+kick*7),Vector2(90,100)*1.6),false)
	canvas.draw_texture_rect(hand_tex,Rect2(hand_pos+recoil,Vector2(160,112)*hand_scale),false)
	if kick>0 and weapon>=2:
		canvas.draw_circle(hand_pos+Vector2(98,38)*hand_scale+recoil,8+kick*70,Color("#ffba57"))
	canvas.draw_line(Vector2(234,121),Vector2(246,121),Color("#f4bb69"),1)
	canvas.draw_line(Vector2(240,115),Vector2(240,127),Color("#f4bb69"),1)

func project_threat(canvas, sim, pos: Vector2, forward: Vector2, right: Vector2, horizon: float, height: float, radius: float):
	var delta = pos-sim.player
	var z = delta.dot(forward)
	if z<3: return
	var x = 240+delta.dot(right)*FOCAL/z
	if x<0 or x>=480: return
	if z>depth[clampi(int(x/3),0,COLUMNS-1)]+3: return
	var y = horizon+height*FOCAL/z
	var r = clampf(radius*FOCAL/z,1,18)
	canvas.draw_circle(Vector2(x,y),r,Color("#482b29"))
	canvas.draw_circle(Vector2(x,y),maxf(1,r*0.65),Color("#ef8150"))

func draw_threats(canvas,sim,forward: Vector2,right: Vector2,horizon: float):
	for b in sim.bolts:
		project_threat(canvas,sim,b.pos,forward,right,horizon,0,3)
	for ring in sim.rings:
		for i in range(28):
			var p: Vector2 = ring.pos+Vector2.RIGHT.rotated(i*TAU/28)*ring.radius
			project_threat(canvas,sim,p,forward,right,horizon,19,1.4)
	for e in sim.enemies:
		if e.get("pattern_windup",false):
			project_threat(canvas,sim,e.pos,forward,right,horizon,-18,3)
