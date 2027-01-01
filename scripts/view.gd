extends Node2D

const Sim = preload("res://scripts/simulation.gd")
const W = 480
const H = 270
const INK = Color("#19151a")
const BG = Color("#292127")
const LINE = Color("#604332")
const TEXT = Color("#f2d8a3")
const MUTED = Color("#b09a7a")
const ACCENT = Color("#e58442")
const GOLD = Color("#f3be63")
const EMBER = Color("#f16b38")
const ART_NAMES = ["hero","crawler","charger","brute","roster","gems","spitter","stalker","sentinel","splitter",
	"portrait","stamp","backdrop","font","stone_0","stone_1","stone_2","stone_3",
	"arena_0","arena_1","arena_2","arena_3","arena_4","arena_5","arena_6","arena_7"]
const ENEMIES = ["CRAWLER","CHARGER","BRUTE","WARDEN","SPITTER","STALKER","SENTINEL","SPLITTER","HARPOON","KILN","PRISM","VEIL",
	"FUSE","LANCER","MENDER","GYRO","GLASS ORACLE","THE ANVIL","STORM REGENT"]
const ENEMY_ART = ["crawler","charger","brute","warden","spitter","stalker","sentinel","splitter"]
const LORE = [
	["A restless scavenger closes in.","Circle and sweep the stone."],
	["It lines up a fast lunge.","Step sideways during its wind-up."],
	["A slow hunter with a heavy shell.","Build speed for repeated hits."],
	["Rings and a fan of bolts.","Charges below half health.","Dodge across its charge."],
	["It keeps its distance and fires.","Strafe its bolts and close in."],
	["Flanks from the side.","Reverse and sweep widely."],
	["It emits expanding rings of force.","Time your movement across a ring."],
	["Splits into two Stalkers.","Make room and sweep across both."],
	["Leads your movement, then dives.","Reverse when its line appears."],
	["Marks a pulse on the floor.","Leave the gold target circle."],
	["Strafes and fires three bolts.","Parry the centre bolt with K."],
	["Blinks to the violet sigil.","Sweep the mark as it arrives."],
	["Rushes close and emits a ring.","Back out or parry the pulse."],
	["Aims a single high-speed bolt.","Cross the line before it fires."],
	["Repairs nearby regular enemies.","Hunt the green cross first."],
	["Fires in four directions.","Stand between the four lanes."],
	["Alternates slow and fast bolts.","More spokes below half health.","Cross one gap at a time."],
	["Marks three shockwave centers.","Adds a ring below half health.","Move along the open axis."],
	["Dives between two wing shots.","Calls Fuses below half health.","Dodge across the gold line."]]
const LEVELS = ["ASH FOUNDRY","TIDE ENGINE","AMETHYST","BRASS MILL","FROST LINE","RED CHAPEL","MOSS GARDEN","STAR COURT"]
const STONE_NAMES = ["BASALT","FLINT","OBSIDIAN","CINDERITE","SUNBURST","RIME",
	"JADE","COPPER","SLEET","RUBY","PYRITE","GLACIER","AMETHYST","ACID CORE","OPAL","MAGMA","COMET","FROSTFIRE","RED GIANT","SOLARIS"]
const ROPE_NAMES = ["HEMP","IRON CHAIN","SILKLINE","COIL CABLE","BRIAR","AEGIS",
	"WHIPCORD","SAWWIRE","HALO","TRACTOR","QUICKSILK","RAZOR","LIFELINE","VIPER","BASTION","REFLEX","HARVEST","RAMPART","TEMPEST","WORLD TREE"]
const STONE_DESC = ["Balanced swing","Light, fast, -18% hit","Heavy, +40% hit","Agile, +20% hit","Blast on impact","Chills targets",
	"Agile, +26% impact","Wide, +38% impact","Chill / +24% hit","Blast 2 / +32% hit","Boss damage +35%","Chill 2 / +45% hit",
	"Fast hits +40%","Blast 3 / +50% hit","Chill and blast 2","Boss damage +50%","Fast hits +60%","Chill 2 / blast 3","Boss +65% / blast 4","Chill 2 / blast 5"]
const ROPE_DESC = ["Balanced reach","Tight, -12% reach","Smooth, +16% reach","Long, +27% reach","+0.42 rope damage","Parry +0.14 sec",
	"Flick -0.1 sec","Cut +2 / reach +22%","Parry +0.18 sec","Pickup range +60","Cut +2 / rapid flick","Cut +3 / reach +34%","Parry +0.2s / pull +80",
	"Cut +4 / rapid flick","Cut +3 / parry +0.15s","Quick flick and parry","Cut +5 / pull +110","Cut +5 / reach +43%","Cut +7 / rapid flick","Cut +8 / reach +48%"]
const GEAR_COSTS = [0,160,320,500,700,850,1100,1450,1800,2250,2750,3400,4200,5100,6200,7500,9100,11000,13500,16500]
const TEAL = Color("#6fe0c8")
const LIGHTS = [Color("#ffab40"),Color("#70f9dc"),Color("#f2aaff"),Color("#ffd559"),
	Color("#99eaff"),Color("#ff8190"),Color("#c0f454"),Color("#ffe3ad")]
const CORD = [Color("#c08a4a"),Color("#a7aeb4"),Color("#58c6bf"),Color("#d16c42"),Color("#de6b94"),Color("#84aafa"),
	Color("#91e98e"),Color("#ef7752"),Color("#fdd87c"),Color("#7cbbff"),Color("#bcc7df"),
	Color("#d84256"),Color("#85f0c6"),Color("#bdf462"),Color("#ac90e9"),Color("#f4b6dc"),
	Color("#fe9d52"),Color("#4aa3ef"),Color("#cf79ff"),Color("#ffd031")]
const TIERS = ["stone_tier","fracture","magnet","rope_tier","barbs","guard",
	"quick","snap","chain","saw","ward","repair","mirror","ram","burst","freeze","breaker","slayer","bounty","study"]
const PRICES = [100,250,500,800,1200]
const UPGRADES = [
	["CORE","Larger stone, +32% impact"],
	["FRACTURE","+16% at 215+ speed"],
	["LODESTONE","+32 pickup range"],
	["BRAID","More reach and momentum"],
	["BARBS","+0.42 fast rope damage"],
	["GUARD","Parry cooldown -0.08s"],
	["QUICKDRAW","Flick cooldown -0.03s"],
	["SNAP","Flick impulse +10% base"],
	["CHAIN","Combo window +0.25s"],
	["SAW","Rope hit delay -0.05s"],
	["WARD","Hit protection +0.04s"],
	["REPAIR","Armor restores +5 HP"],
	["MIRROR","Reflected shots +2 damage"],
	["RAM","Dash vs bosses +3 damage"],
	["BURST","Splash power +0.35"],
	["FREEZE","Chill time +0.1s"],
	["BREAKER","+15% vs elites"],
	["SLAYER","+10% vs bosses"],
	["BOUNTY","+5% cinder rewards"],
	["STUDY","+6% XP rewards"]]
var page = 0
var rank_notice = 0.0
var saved_run = ""
var saved_wave = 0
var saved_area = 0

func upgrade_cost(index,rank):
	return PRICES[rank]+maxi(0,index-5)*25*(rank+1)

const PERKS = [
	["HEAVY CORE","Stone hits deal","+22% base damage."],
	["LONG ARM","Extend your rope","by another 8%."],
	["IRON HEART","+50 max HP.","Restore 75 HP."],
	["AFTERSHOCK","Hits blast nearby","enemies for 0.65."],
	["COLD SNAP","Slow enemies on","impact for 0.65s."],
	["RAZOR WIRE","Fast rope cuts","for +0.42 damage."],
	["HOT STREAK","+0.4s combo time.","+2 cinders / kill."],
	["RESONANCE","+2 parry damage.","+24 pickup range."]]
var alert_time = 0.0
var alert_text = ""
const Training = preload("res://scripts/training.gd")
var lesson
var offers = []
const CAPS = [30,60,120,144,0]
const RESOLUTIONS = [Vector2i(960,540),Vector2i(1200,675),Vector2i(1600,900),Vector2i(1920,1080)]
var art = {}
var font_image: Image
var text_cache: Dictionary = {}
var sim = Sim.new()
var profile = {}
var mode = "splash"
var settings_from = "title"
var setting_tab = 0
var lore_index = 0
var lore_open = 0.0
var rope_tab = false
var splash_time = 0.0
var intro = 0.0
var clock = 0.0
var run_active = false
var buttons = []
var pointer = Vector2.ZERO

func load_art():
	preload("res://scripts/sprites.gd").build(art)
	for key in ART_NAMES:
		art[key] = load("res://assets/art/"+key+".png")
	for row in range(8):
		for f in range(4):
			var tile = AtlasTexture.new()
			tile.atlas = art.roster
			tile.region = Rect2(f*56,row*56,56,56)
			art["foe%d_%d" % [3 if row==0 else row+11,f]] = tile
	for i in range(14):
		var gem = AtlasTexture.new()
		gem.atlas = art.gems
		gem.region = Rect2(i*18,0,18,18)
		art["stone_%d" % (6+i)] = gem
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	font_image = art.font.get_image()

func box(r: Rect2, c: Color):
	draw_rect(r,c)

func txt(s: String, p: Vector2, color: Color = TEXT, size: int = 1):
	var lines = s.to_upper().split("\n")
	var origin = p.round()
	for line_index in range(lines.size()):
		var line = lines[line_index]
		if line.is_empty(): continue
		var texture: ImageTexture = text_texture(line)
		draw_texture_rect(texture,Rect2(origin+Vector2(0,line_index*9*size),
			Vector2(texture.get_size())*size),false,color)

func text_texture(line: String) -> ImageTexture:
	if text_cache.has(line): return text_cache[line]
	# Assemble whole labels on the CPU. Drawing a single texture per label
	# avoids atlas-edge sampling artifacts at fractional window scales.
	var image = Image.create_empty(maxi(1,line.length()*6),8,false,Image.FORMAT_RGBA8)
	image.fill(Color.TRANSPARENT)
	for i in range(line.length()):
		var code = line.unicode_at(i)-32
		if code<0 or code>=95: continue
		var src = Rect2i((code%16)*6,int(code/16)*8,6,8)
		image.blit_rect(font_image,src,Vector2i(i*6,0))
		if line[i]=="&":
			image.fill_rect(Rect2i(i*6,0,6,8),Color.TRANSPARENT)
			var rows = [12,18,20,8,21,18,13]
			for y in range(7):
				for x in range(5):
					if rows[y] & (16>>x): image.set_pixel(i*6+x,y,Color.WHITE)
		elif line[i]==",":
			image.fill_rect(Rect2i(i*6+2,5,1,2),Color.WHITE)
			image.set_pixel(i*6+1,7,Color.WHITE)
		elif line[i]=="'": image.fill_rect(Rect2i(i*6+2,0,1,2),Color.WHITE)
	var texture = ImageTexture.create_from_image(image)
	text_cache[line] = texture
	return texture

func center(s: String, y: float, c: Color = TEXT, size: int = 1, cx: float = 240):
	txt(s,Vector2(cx-maxf(0,s.length()*6-1)*size/2,y),c,size)

func sprite(key: String, p: Vector2, scale_factor = 1.0, angle = 0.0):
	var tex: Texture2D = art[key]
	draw_set_transform(p,angle,Vector2.ONE*scale_factor)
	draw_texture(tex,-tex.get_size()*0.5)
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE)

func panel(r: Rect2):
	box(Rect2(r.position+Vector2(3,4),r.size),Color("#110e13"))
	box(r,LINE)
	box(r.grow(-1),INK)
	box(r.grow(-3),BG)
	box(Rect2(r.position+Vector2(4,4),Vector2(r.size.x-8,1)),ACCENT)
	for x in [r.position.x+6,r.end.x-7]:
		for y in [r.position.y+7,r.end.y-7]:
			draw_circle(Vector2(x,y),2,INK)
			box(Rect2(x-1,y-1,1,1),GOLD)

func button(r: Rect2, label: String, action: String, hint: String = ""):
	var hot = r.has_point(pointer)
	box(r,TEAL if hot else Color("#59414a"))
	box(r.grow(-1),Color("#203b3e") if hot else Color("#2b222c"))
	txt(label,r.position+Vector2(7,(r.size.y-7)/2),TEAL if hot else TEXT)
	if hint!="":
		txt(hint,Vector2(r.end.x-6-hint.length()*6,r.position.y+(r.size.y-7)/2),GOLD if hot else MUTED)
	buttons.append({"rect":r,"action":action})

func _draw():
	if art.is_empty(): return
	if text_cache.size()>512: text_cache.clear()
	buttons.clear()
	if mode=="splash":
		splash_view()
		return
	if mode!="title": world_view()
	if profile.get("lighting",true):
		# Thin shaded borders keep the pixel art readable without a screen texture.
		for i in range(5):
			var alpha = 0.035*(5-i)
			var c = Color(0.08,0.035,0.06,alpha)
			box(Rect2(i*3,i*2,W-i*6,2),c)
			box(Rect2(i*3,H-i*2-2,W-i*6,2),c)
			box(Rect2(i*3,10,3,H-20),c)
			box(Rect2(W-i*3-3,10,3,H-20),c)
	if mode=="play": hud()
	else:
		if mode!="title": box(Rect2(0,0,W,H),Color(0.04,0.025,0.04,0.57))
		match mode:
			"title": title_view()
			"draft": draft_view()
			"graduated": graduation_view()
			"settings": settings_view()
			"forge": forge_view()
			"loadout": loadout_view()
			"guide": guide_view()
			"lore": lore_view()
			"pause": pause_view()
			"exit_run","replace_run": confirm_view()
			"result": result_view()
	if alert_time>0:
		box(Rect2(115,18,250,20),INK)
		center(alert_text,24,GOLD)
	if profile.get("show_fps",false):
		box(Rect2(407,1,72,15),LINE)
		box(Rect2(408,2,70,13),INK)
		txt("FPS %d" % Engine.get_frames_per_second(),Vector2(413,5),GOLD)

func arena_lights(offset: Vector2):
	var hue = LIGHTS[sim.level]
	for wall in sim.pillars:
		var p = wall.get_center()-offset
		var pulse = 0.5+0.5*sin(clock*2.6+wall.position.x*0.1)
		draw_circle(p,24,Color(hue,pulse*0.045))
		box(Rect2(p.x-9,p.y+17,18,1),Color(hue,pulse*0.8))
	# Ambient motes stay smaller and dimmer than projectiles.
	for i in range([0,20,40][profile.effects]):
		var t = clock*(4.0+i%9)
		var x = 32+fmod(i*191.83,655)+6*sin(t*0.09+i)
		var y = 38+fmod(i*71.21+t,346)
		if sim.level in [0,1,3,5]: y = 420-y
		var p = (Vector2(x,y)-offset).floor()
		var opacity = 0.2+0.17*sin(t*0.21+i)
		box(Rect2(p,Vector2(1,2 if sim.level in [0,4,5] else 1)),Color(hue,opacity))
		if sim.level==7 and opacity>0.33:
			box(Rect2(p-Vector2(1,0),Vector2(3,1)),Color(hue,opacity*0.5))
			box(Rect2(p-Vector2(0,1),Vector2(1,3)),Color(hue,opacity*0.5))

func world_view():
	var viewing_run = run_active
	var cam = sim.camera if viewing_run else Vector2(360,210)
	if viewing_run and profile.shake and sim.camera_shake>0 and mode=="play":
		cam += Vector2(sin(clock*137),cos(clock*173))*sim.camera_shake*10
	# The original renderer truncates world coordinates to the pixel grid.
	var offset = Vector2(int(clampf(cam.x-240,0,240)),int(clampf(cam.y-135,0,150)))
	var level = sim.level if viewing_run else profile.arena
	draw_texture(art["arena_%d" % level],-offset)
	if not viewing_run: return
	if profile.lighting: arena_lights(offset)
	for ghost in sim.ghosts:
		draw_texture(art.hero,ghost.pos-offset-art.hero.get_size()/2,Color(1,0.67,0.3,ghost.ttl*3))
	for f in sim.flashes:
		draw_arc(f.pos-offset,f.size*(1-f.ttl/0.22),0,TAU,32,Color(f.color,f.ttl*4),2)
	for i in range(1,sim.trail.size()):
		draw_line(sim.trail[i-1]-offset,sim.trail[i]-offset,Color(CORD[sim.profile.rope_equipped],i*0.045),1+i*0.56)
	for p in sim.pickups:
		var q = p.pos-offset+Vector2(0,sin(clock*4)*1.5)
		draw_circle(q,12,Color(TEAL,0.17))
		draw_colored_polygon(PackedVector2Array([q+Vector2(-7,-7),q+Vector2(7,-7),q+Vector2(7,3),q+Vector2(0,9),q+Vector2(-7,3)]),TEAL)
		box(Rect2(q-Vector2(5,5),Vector2(10,9)),INK)
		box(Rect2(q-Vector2(3,1),Vector2(7,2)),TEAL)
		box(Rect2(q-Vector2(1,3),Vector2(2,6)),TEAL)
	for r in sim.rings:
		draw_arc(r.pos-offset,r.radius,0,TAU,64,EMBER,2)
	for e in sim.enemies:
		var p = e.pos.floor()-offset
		var r = Sim.RADII[e.kind]
		if e.wind>0:
			draw_arc(p,r+4,0,TAU,24,EMBER,1)
			draw_arc(p,r+5,-PI/2,-PI/2+TAU*(1-minf(1,e.wind/0.86)),24,GOLD,2)
			if e.kind in [9,11]:
				var t = e.target-offset
				var color = GOLD if e.kind==9 else Color("#d196ff")
				draw_arc(t,56 if e.kind==9 else 18,0,TAU,36,color,1)
				draw_arc(t,20*e.wind,0,TAU,24,color,2)
				if e.kind==11: draw_dashed_line(t,t+e.dir*64,color,1,4)
			elif e.kind==17:
				for mark in e.marks: draw_arc(mark-offset,68,0,TAU,44,GOLD,1)
			elif e.kind in [12,14]:
				draw_arc(p,82 if e.kind==12 else 98,0,TAU,44,EMBER if e.kind==12 else TEAL,1)
			elif e.kind==15:
				for j in range(4): draw_dashed_line(p,p+e.dir.rotated(PI/2*j)*76,ACCENT,1,5)
			elif e.kind in [1,4,8,10,13,18] or (e.kind==3 and e.enraged):
				for a in ([-0.32,0,0.32] if e.kind==10 else [0]):
					draw_dashed_line(p,p+e.dir.rotated(a)*(255 if e.kind==13 else 145 if e.kind==18 else 96),Color("#ef9861"),1,4)
		if not Rect2(-28,-28,536,326).has_point(p):
			var d = (p-Vector2(240,135)).normalized()
			var edge = Vector2(240,135)+d*minf(229/maxf(0.001,absf(d.x)),105/maxf(0.001,absf(d.y)))
			draw_colored_polygon(PackedVector2Array([edge+d*4,edge-d*3+d.orthogonal()*3,edge-d*3-d.orthogonal()*3]),GOLD if e.kind in Sim.BOSSES else EMBER)
			continue
		var tex = foe_texture(e)
		var angle = (sim.player-e.pos).angle()-PI/2 if e.kind<8 and e.kind!=3 else 0.0
		if e.birth>0:
			draw_arc(p,r+e.birth*35,0,TAU,24,Color(GOLD,e.birth*2),1)
		if e.elite==2:
			for a in [0,PI]:
				draw_arc(p,r+4,clock+a,clock+a+2.3,12,TEAL,2)
		elif e.elite==1:
			for j in range(3):
				draw_line(p-Vector2(3,0)-e.vel*0.24+Vector2(j*3,0),p+Vector2(j*3-3,0),Color(EMBER,0.7),2)
		var stretch = 0.08*sin(e.phase*1.8)
		if e.wind>0: stretch = -0.15
		if e.rush>0: stretch = 0.17
		var scale_by = 1.0-clampf(e.birth*1.8,0,0.7)
		draw_circle(p+Vector2(0,4),r*0.83,Color(0.03,0.02,0.05,0.52))
		draw_set_transform(p,angle,Vector2(1-stretch,1+stretch)*scale_by)
		draw_texture(tex,-tex.get_size()/2,foe_tint(e))
		draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
		if e.hp<e.max_hp or e.kind in Sim.BOSSES:
			box(Rect2(p.x-12,p.y-r-7,24,3),INK)
			box(Rect2(p.x-11,p.y-r-6,22*clampf(e.hp/e.max_hp,0,1),1),EMBER)
	for b in sim.bolts:
		draw_circle(b.pos-offset,4,INK)
		draw_circle(b.pos-offset,3,TEAL if b.get("friendly",false) else EMBER)
		draw_circle(b.pos-offset,1,GOLD)
	if sim.rope.size()>0:
		for i in range(1,sim.rope.size()):
			var a = sim.rope[i-1].floor()-offset
			var b = sim.rope[i].floor()-offset
			draw_line(a,b,INK,5)
			draw_circle(b,2,INK)
			var rope_color = CORD[sim.profile.rope_equipped]
			draw_line(a,b,rope_color,3)
			draw_circle(b,1,rope_color)
			draw_rect(Rect2(b-Vector2.ONE,Vector2(1,1)),GOLD)
		if sim.rope.size()>0:
			var tip = sim.rope[Sim.LINKS].floor()-offset
			var tangent = sim.unit(sim.rope[Sim.LINKS]-sim.rope[Sim.LINKS-1])
			sprite("stone_%d" % sim.profile.stone_equipped,tip,sim.stone_radius()/7.0,tangent.angle()-PI/2)
	if sim.parry_time>0: draw_arc(sim.player-offset,24,0,TAU,32,TEAL,2)
	if sim.dash_time>0: draw_circle(sim.player-offset,13,Color("#c08a4a"))
	var hero_p = sim.player.floor()-offset
	if mode=="play" and sim.invulnerable>0 and int(clock*8)%2==0:
		draw_arc(hero_p,10,0,TAU,24,Color("#b48853"),1)
	draw_colored_polygon(PackedVector2Array([hero_p+Vector2(-13,5),hero_p+Vector2(-6,3),
		hero_p+Vector2(10,4),hero_p+Vector2(13,6),hero_p+Vector2(5,9),hero_p+Vector2(-6,8)]),INK)
	var facing = Vector2.RIGHT.rotated(sim.facing_angle)
	var side = facing.orthogonal()
	var stride = minf(1,sim.velocity.length()/110)
	var edge = GOLD if sim.dash_time>0 else TEAL
	if profile.lighting: draw_circle(hero_p,16,Color(edge,0.12))
	for sign_dir in [-1,1]:
		var start = hero_p-facing*5+side*sign_dir*10
		draw_line(start,start+facing*10,INK,4)
		draw_line(start,start+facing*10,edge,2)
	var head = hero_p+facing*16
	draw_colored_polygon(PackedVector2Array([head,head-facing*4+side*3,head-facing*4-side*3]),edge)
	var lift = absf(sin(clock*10))*stride
	sprite("hero",hero_p-Vector2(0,lift*1.6),1.0,sim.facing_angle-PI/2+sin(clock*10)*stride*0.055)
	for p in sim.particles:
		box(Rect2(p.pos-offset,Vector2.ONE*p.size),Color(p.color,rgb_alpha(p)))

	for n in sim.changes:
		var q = n.pos-offset-Vector2(0,16+40*(0.78-n.ttl))
		var label = ("+" if n.amount>0 else "")+str(n.amount)
		box(Rect2(q.x-13,q.y-2,26,11),Color(INK,0.9))
		center(label,q.y,TEAL if n.amount>0 else Color("#ff8c71"),1,q.x)

func foe_texture(e):
	if e.kind<8 and e.kind!=3: return art[ENEMY_ART[e.kind]]
	return art["foe%d_%d" % [e.kind,int(e.phase*1.7)%4]]

func foe_tint(e):
	if e.lock>0.18: return Color(2,2,2)
	if e.chill>0: return TEAL
	if e.wind>0 or e.enraged: return Color(1.65,1.18,0.85)
	if e.elite==1: return Color(1.8,0.88,0.7)
	if e.elite==2: return Color(0.9,2.0,2.0)
	return Color.WHITE

func attract():
	var p = Vector2(351,98)
	var a = clock*1.6
	for j in range(12):
		draw_arc(p,47,a-j*0.09-0.09,a-j*0.09,4,Color(GOLD,0.42-j*0.033),6-j*0.4)
	var tip = p+Vector2.RIGHT.rotated(a)*47
	var prev = p
	for i in range(1,12):
		var b = p.lerp(tip,i/11.0)-Vector2.RIGHT.rotated(a+PI/2)*sin(i*PI/11)*8
		draw_line(prev,b,INK,6)
		draw_line(prev,b,CORD[profile.rope_equipped],3)
		draw_circle(b,1,GOLD)
		prev = b
	sprite("stone_%d" % profile.stone_equipped,tip,1.25,a)
	sprite("hero",p+Vector2(0,sin(clock*3)*2),1.65)
	for i in range(2):
		sprite("foe%d_%d" % [8+(profile.arena+i)%4,int(clock*6+i)%4],p+Vector2(-75 if i==0 else 75,-18 if i==0 else 19),1.05)

func rgb_alpha(p: Dictionary) -> float:
	return clampf(p.life/p.max+0.3,0,1)

func splash_view():
	draw_texture(art.backdrop,Vector2.ZERO)
	center("CINDERTETHER / FOUNDRY",25,GOLD,2)
	center("MADE AND ENDORSED BY IMNOTFISY",48,TEXT)
	panel(Rect2(78,68,324,148))
	box(Rect2(86,77,308,33),Color("#714259"))
	for i in range(27):
		var p = Vector2(91+i*11,80+fmod(i*7.31,25))
		draw_circle(p,2,Color("#b56a83"))
	draw_circle(Vector2(129,126),35,INK)
	draw_circle(Vector2(129,126),33,GOLD)
	draw_texture_rect(art.portrait,Rect2(98,95,62,62),false)
	draw_circle(Vector2(157,153),5,INK)
	draw_circle(Vector2(157,153),3,Color("#67b68c"))
	txt("IMNOTSURE",Vector2(175,116),GOLD,2)
	txt("@IMNOTFISY",Vector2(175,137))
	txt("LES - CHILDISH GAMBINO - #FREAK",Vector2(175,151),MUTED)
	box(Rect2(96,167,288,1),LINE)
	txt("MONSTER / ENERGY",Vector2(97,177),ACCENT)
	txt("ABSOLUTE FREAK <3",Vector2(97,192))
	center("PRESS ENTER OR CLICK TO SKIP",236,MUTED)
	box(Rect2(130,248,220,2),LINE)
	box(Rect2(130,248,220*clampf(splash_time/3.5,0,1),2),ACCENT)

func title_view():
	var area = profile.arena
	var tint = LIGHTS[area]
	# Blackened brass fascia and a live stage window.
	box(Rect2(0,0,W,H),Color("#15131c"))
	for j in range(54):
		box(Rect2(0,j*5,224,5),Color(EMBER,0.12*pow(1.0-j/54.0,2)))
	for i in range(38):
		var p = Vector2(9+fmod(i*81.57,208),121-fmod(clock*(4+i%10)+i*26.83,118))
		box(Rect2(p,Vector2.ONE),Color(GOLD,0.4))
	for j in range(2):
		var word = ["CINDER","TETHER"][j]
		var point = Vector2(19,15+39*j)
		txt(word,point+Vector2(3,5),Color("#0d0b12"),5)
		txt(word,point+Vector2(0,3),Color("#ad4528"),5)
		txt(word,point,Color("#ffe0a0") if j==0 else GOLD,5)
	var t = clampf(intro/0.34,0,1)
	sprite("stamp",Vector2(153,90-(1-t*t)*115),1.16,-0.19)
	var age = intro-0.34
	if age>=0 and age<0.85:
		for i in range(60):
			var vx = sin(i*78.2)*115
			var vy = -20-absf(cos(i*24.7))*90
			var p = Vector2(145+sin(i*17.2)*40+vx*age,88+vy*age+65*age*age)
			box(Rect2(p,Vector2(2,2) if age<0.2 else Vector2.ONE),GOLD if i%3==0 else EMBER)
	var has_run = saved_run!=""
	var play = Rect2(16,114,190,31)
	box(Rect2(16,117,190,31),Color("#a5452a"))
	box(play,Color("#ffdf93") if play.has_point(pointer) else GOLD)
	draw_colored_polygon(PackedVector2Array([Vector2(25,123),Vector2(34,129),Vector2(25,136)]),INK)
	txt("CONTINUE" if has_run else "ENDLESS",Vector2(43,123),INK,2)
	box(Rect2(155,121,44,17),INK)
	txt("ENTER",Vector2(162,126),GOLD)
	buttons.append({"rect":play,"action":"continue" if has_run else "endless"})
	if has_run:
		txt("WAVE %02d" % saved_wave,Vector2(18,103),TEAL)

		button(Rect2(16,154,93,23),"NEW RUN","endless")
		button(Rect2(113,154,93,23),"TUTORIAL","train","T")
	else: button(Rect2(16,154,190,23),"TUTORIAL","train","T")
	txt("V2.0.0",Vector2(18,94),MUTED)
	for i in range(4):
		var row = [["FORGE","forge","F"],["EQUIPMENT","loadout","E"],["LORE BOOK","lore","L"],["SETTINGS","settings","O"]][i]
		button(Rect2(16+(i%2)*97,181+(i/2)*26,93,22),row[0],row[1],row[2])
	box(Rect2(223,0,1,233),LINE)
	txt("NEW RUN ARENA" if has_run else "STARTING ARENA",Vector2(240,15),tint)
	txt("%02d / %02d" % [area+1,LEVELS.size()],Vector2(356,15),MUTED)
	var stage = Rect2(239,32,225,132)
	box(stage.grow(2),tint.darkened(0.38))
	draw_texture_rect(art["arena_%d" % area],stage,false)
	attract()
	for i in range(LEVELS.size()):
		box(Rect2(241+i*28,170,25,2),tint if i==area else LINE)
	for i in range(2):
		var r = Rect2(238+i*202,179,25,23)
		box(r,tint if r.has_point(pointer) else LINE)
		box(r.grow(-1),BG)
		var tip = r.get_center()+Vector2((i*2-1)*2,0)
		for j in range(5):
			for side in [-1,1]:
				box(Rect2(tip+Vector2((1-i*2)*j,side*j),Vector2(2,2)),tint)
		buttons.append({"rect":r,"action":"arena:%d" % (i*2-1)})
	center(LEVELS[area],184,tint,2,351)
	for i in range(2):
		var x = 251+i*115
		if i==0: sprite("stone_%d" % profile.stone_equipped,Vector2(x,218),0.9)
		else:
			for j in range(7): draw_circle(Vector2(x-8+j*3,217+3*sin(j)),2,CORD[profile.rope_equipped])
		txt(STONE_NAMES[profile.stone_equipped] if i==0 else ROPE_NAMES[profile.rope_equipped],Vector2(x+15,214))
	box(Rect2(0,235,480,35),Color("#100e16"))
	box(Rect2(0,235,480,1),LINE)
	for i in range(3):
		var x = 12+i*82
		txt(["BEST WAVE","HIGH SCORE","CINDERS"][i],Vector2(x,242),MUTED)
		txt(str([profile.endless_best,profile.best,profile.cinders][i]),Vector2(x,254),TEAL if i==2 else GOLD)
	txt("LV %d" % (1+profile.xp/500),Vector2(264,242),TEAL)
	txt("%d/500 XP" % (profile.xp%500),Vector2(264,254),TEXT)
	box(Rect2(264,264,74,2),LINE)
	box(Rect2(264,264,74*(profile.xp%500)/500.0,2),TEAL)
	button(Rect2(354,243,61,20),"GUIDE","guide","H")
	button(Rect2(420,243,45,20),"QUIT","quit")

func training_hud():
	var i = lesson.step
	if i>=lesson.LESSONS.size(): return
	var y = 29 if sim.player.y-sim.camera.y>-51 else 192
	box(Rect2(33,y,414,49),Color(INK,0.95))
	box(Rect2(33,y,3,49),TEAL)
	txt("TRAINING  %d / 7" % (i+1),Vector2(45,y+7),TEAL)
	txt(lesson.LESSONS[i][0],Vector2(152,y+7),GOLD)
	txt("ESC / PAUSE",Vector2(368,y+7),MUTED)
	txt(lesson.LESSONS[i][1],Vector2(45,y+21))
	var hint = ["","CHANGE DIRECTION  /  W   D   S   A","RELEASE SHIFT" if lesson.reeled else "HOLD SHIFT",
		"THE STONE OR THE MOVING ROPE CAN HIT",
		"DASH KILLS DO NOT RECHARGE YOUR DASH","K / PARRY","ARMOR RESTORES UP TO 50 HP"][i]
	if i<3:
		var amount = [lesson.travel/60.0,absf(lesson.turns)/4.4,sim.reel][i]
		box(Rect2(45,y+37,128,3),LINE)
		box(Rect2(45,y+37,128*clampf(amount,0,1),3),GOLD)
	txt(hint,Vector2(182 if i<3 else 45,y+34),TEAL)
	if i==5:
		var near = not sim.bolts.is_empty() and sim.bolts[0].pos.distance_to(sim.player)<49
		var pos = sim.player-sim.camera+Vector2(240,135)
		draw_arc(pos,49,0,TAU,48,TEAL if near else MUTED,1)
		if near: center("PARRY NOW",pos.y+32,GOLD,1,pos.x)
	if i in [3,4,6]:
		var target = sim.pickups[0] if i==6 else sim.enemies[0]
		var pos = target.pos-sim.camera+Vector2(240,135)
		draw_arc(pos,16+sin(clock*5),0,TAU,24,TEAL if i==6 else GOLD,1)

func graduation_view():
	panel(Rect2(57,43,366,184))
	center("TRAINING COMPLETE",61,GOLD,2)
	center("YOUR FIRST RUN",91,TEAL)
	center("Clear wave 1 to unlock the dash permanently.",108)
	center("Regular kills recharge it. Dash kills do not.",121)
	center("Pick a perk and change arenas every 3 waves.",134)
	center("Spend earned cinders at the forge between runs.",147)
	button(Rect2(76,180,154,26),"MAIN MENU","title","ESC")
	button(Rect2(239,180,165,26),"PLAY ENDLESS","endless","ENTER")

func hud():
	box(Rect2(0,0,W,21),INK)
	box(Rect2(0,20,W,1),LINE)
	var health_color = Color("#ff7460") if sim.hp<=sim.max_hp*0.2 else TEAL
	txt("HP %d/%d" % [sim.hp,sim.max_hp],Vector2(7,7),health_color)
	box(Rect2(79,7,57,7),LINE)
	box(Rect2(79,7,57.0*sim.hp/sim.max_hp,7),health_color)
	for i in range(1,10): box(Rect2(79+roundi(5.7*i),7,1,7),INK)
	if sim.practice:
		txt("PRACTICE  /  NO PROGRESS SAVED",Vector2(155,7),GOLD)
		training_hud()
	else:
		txt("WAVE %02d" % sim.wave,Vector2(146,7),GOLD)
		txt("%07d" % sim.score,Vector2(209,7))
		txt("+%d C" % sim.earned,Vector2(277,7),TEAL)
		txt("LEFT %02d" % sim.enemies.size(),Vector2(348,7),MUTED)
		if not profile.show_fps: txt("+%d XP" % sim.xp,Vector2(410,7),TEAL)
		if rank_notice>0:
			box(Rect2(151,223,178,18),INK)
			center("LEVEL %d  /  +%d%% CINDERS" % [1+profile.xp/500,mini(50,profile.xp/500)],228,TEAL)
	if sim.combo>=2:
		box(Rect2(6,26,56,16),INK)
		txt("X%d" % mini(sim.combo,5),Vector2(11,30),GOLD)
		box(Rect2(28,32,29*sim.combo_time/sim.combo_window(),3),EMBER)
	if sim.boss_alive:
		for e in sim.enemies:
			if e.kind in Sim.BOSSES:
				box(Rect2(148,23,184,5),INK)
				if sim.message_time<=0: center(ENEMIES[e.kind],30,GOLD)
				box(Rect2(150,24,180*clampf(e.hp/e.max_hp,0,1),3),EMBER)
				break
	if sim.hp<=sim.max_hp*0.2 and sim.invulnerable>0 and profile.lighting:
		draw_rect(Rect2(1,21,478,230),Color(EMBER,minf(0.5,sim.invulnerable)),false,3)
	box(Rect2(0,251,W,19),INK)
	box(Rect2(0,251,W,1),LINE)
	txt("REEL" if sim.reel>0 else "SWING",Vector2(8,257),TEAL if sim.reel>0 else MUTED)
	box(Rect2(45,265,98*(1-sim.flick_cd/sim.flick_delay()),1),TEAL)
	box(Rect2(45,258,98,5),LINE)
	box(Rect2(45,258,98*clampf(sim.stone_speed/260,0,1),5),GOLD if sim.stone_speed>58 else MUTED)
	txt("K / PARRY",Vector2(162,257),TEAL if sim.parry_cooldown<=0 else MUTED)
	box(Rect2(223,258,47,5),LINE)
	box(Rect2(223,258,47*clampf(1-sim.parry_cooldown/(0.95-sim.profile.guard*0.08),0,1),5),TEAL)
	if sim.practice and lesson.step!=4:
		txt("SPACE / DASH IN LESSON 5" if lesson.step<4 else "SPACE / DASH",Vector2(293,257),MUTED)
	else: txt(("SPACE / DASH READY" if sim.dash_ready else "KILL TO RECHARGE DASH") if profile.dash_unlocked or sim.practice else "CLEAR WAVE 1 FOR DASH",Vector2(293,257),GOLD if sim.dash_ready else MUTED)
	if sim.wave==1 and not profile.dash_unlocked and sim.message_time<=0 and rank_notice<=0:
		box(Rect2(92,231,296,14),Color(INK,0.85))
		center("HOLD SHIFT TO REEL IN / CLICK TO FLICK",234,TEXT)
	if sim.message_time>0:
		box(Rect2(113,34,254,17),Color(INK,0.87))
		center(sim.message,39,GOLD)

func confirm_view():
	var replace = mode=="replace_run"
	panel(Rect2(65,38,350,194))
	center("START OVER?" if replace else "SAVE & QUIT?",57,GOLD,2)
	var wave = saved_wave if replace and saved_run!="" else sim.wave
	var area = saved_area if replace and saved_run!="" else sim.level
	center("%s  /  WAVE %02d" % [LEVELS[area],wave],84,TEAL)
	if replace:
		center("Starting over will erase this run.",106)
		center("Banked XP and cinders are safe.",119,MUTED)
		button(Rect2(98,148,284,26),"LOSE PROGRESS AND START NEW RUN","replace")
	else:
		center("Save to continue from this moment.",101)
		center("Exiting loses the run and unbanked rewards.",113,MUTED)
		button(Rect2(98,132,284,24),"SAVE & QUIT","suspend","ENTER")
		button(Rect2(98,161,284,24),"EXIT RUN / LOSE PROGRESS","discard")
	button(Rect2(98,190,284,24),"CANCEL","cancel_exit","ESC")

func shop_header(forge):
	panel(Rect2(12,9,456,252))
	txt("FORGE" if forge else "EQUIPMENT",Vector2(26,20),GOLD,2)
	txt("%d CINDERS" % profile.cinders,Vector2(340,24),TEAL)
	if forge:
		txt(["FOUNDATIONS","HANDLING","SURVIVAL","MASTERY"][page],Vector2(27,49),GOLD)
		txt("FIVE RANKS EACH",Vector2(147,49),MUTED)
	else:
		button(Rect2(24,41,124,21),"STONES","gear_tab:stone")
		button(Rect2(154,41,124,21),"ROPES","gear_tab:rope")
		box(Rect2(154 if rope_tab else 24,41,124,2),TEAL)
	button(Rect2(301,41,46,21),"PREV","page:-1")
	center("%d / 4" % (page+1),48,GOLD,1,375)
	button(Rect2(405,41,46,21),"NEXT","page:1")
	button(Rect2(24,230,116,22),"BACK","title","ESC")
	button(Rect2(146,230,146,22),"EQUIPMENT" if forge else "FORGE","loadout" if forge else "forge")
	button(Rect2(298,230,152,22),"NEW RUN" if saved_run!="" else "PLAY ENDLESS","endless")

func forge_view():
	shop_header(true)
	for j in range(5):
		var i = page*5+j
		var y = 67+j*32
		var t = profile[TIERS[i]]
		var color = GOLD if i%2==0 else TEAL
		box(Rect2(25,y,427,1),LINE)
		txt(UPGRADES[i][0],Vector2(26,y+6),color)
		for rank in range(5): box(Rect2(26+rank*12,y+19,10,3),color if rank<t else LINE)
		txt(UPGRADES[i][1],Vector2(106,y+11))
		button(Rect2(326,y+5,124,22),"MAXED" if t>=5 else "UPGRADE %d" % upgrade_cost(i,t),"upgrade:"+TIERS[i])

func loadout_view():
	shop_header(false)
	for j in range(5):
		var i = page*5+j
		var y = 67+j*32
		var owned = profile.rope_owned if rope_tab else profile.stone_owned
		var equipped = profile.rope_equipped if rope_tab else profile.stone_equipped
		box(Rect2(25,y,427,1),LINE)
		if rope_tab:
			for t in range(8):
				draw_circle(Vector2(27+t*3,y+15+sin(t)*4),2,CORD[i])
		else: sprite("stone_%d" % i,Vector2(38,y+16),1.25)
		txt(ROPE_NAMES[i] if rope_tab else STONE_NAMES[i],Vector2(58,y+7),GOLD)
		var stat = "REACH %d%%" % roundi(Sim.ROPE[i].length*100) if rope_tab else "HIT %d%%" % roundi(Sim.STONE[i].damage*100)
		txt(stat,Vector2(58,y+18),MUTED)
		txt(ROPE_DESC[i] if rope_tab else STONE_DESC[i],Vector2(136,y+12),TEXT)
		button(Rect2(312,y+5,139,22),"EQUIPPED" if equipped==i else "EQUIP" if owned & (1<<i) else "BUY %d" % GEAR_COSTS[i],"gear:%d" % i)

func guide_view():
	panel(Rect2(17,12,446,246))
	center("FIELD GUIDE",24,GOLD,2)
	var rows = [
		["SWING","Circle with WASD. Hold Shift to reel in. Click to flick."],
		["DASH","Clear wave 1 to unlock Space. Dash kills never refill it."],
		["PARRY","K or right click returns bolts and blocks expanding rings."],
		["TEMPER","New perk and arena every 3 waves. Boss every 6."],
		["ELITES","Ember trails mean speed. Teal shields mean extra HP."],
		["FORGE","Bank XP and cinders on clears. Buy gear between runs."],
		["RANK","500 XP per level. Each adds 1% cinders up to 50%."]]
	for i in range(rows.size()):
		txt(rows[i][0],Vector2(35,48+i*25),TEAL)
		txt(rows[i][1],Vector2(35,59+i*25))
	button(Rect2(28,226,150,21),"BACK","title","ESC")
	button(Rect2(282,226,164,21),"START TUTORIAL","train")

func lore_view():
	var half = maxf(3,226*(1-pow(1-lore_open,3)))
	panel(Rect2(240-half,10,half*2,249))
	if lore_open<0.98: return
	box(Rect2(239,18,2,230),LINE)
	var found = 0
	for i in range(ENEMIES.size()):
		if profile.discovered & (1<<i): found += 1
	var start = (lore_index/10)*10
	for i in range(start,mini(ENEMIES.size(),start+10)):
		var known = profile.discovered & (1<<i)
		var y = 36+(i-start)*17
		button(Rect2(26,y,198,16),"%02d  %s" % [i+1,ENEMIES[i] if known else "UNDISCOVERED"],"entry:%d" % i)
		if i==lore_index: box(Rect2(28,y+1,3,13),TEAL)
	txt("LORE BOOK / %d OF %d" % [found,ENEMIES.size()],Vector2(27,21),GOLD)
	button(Rect2(26,208,198,19),"NEXT PAGE" if start==0 else "PREVIOUS PAGE","book_page","1 / 2" if start==0 else "2 / 2")
	button(Rect2(26,231,198,19),"BACK","title","ESC")
	var k = lore_index
	if not (profile.discovered & (1<<k)):
		center("UNKNOWN",92,MUTED,2,351)
		center("FIND THIS FOE IN ENDLESS",118,TEXT,1,351)
		return
	center(ENEMIES[k],28,GOLD,2,351)
	var tex = foe_texture({"kind":k,"phase":clock*4})
	var size = tex.get_size()*minf(2.6,(148.0 if k in [12,13,14,15] else 85.0)/tex.get_height())
	draw_texture_rect(tex,Rect2(Vector2(351,85)-size/2,size),false)
	txt("HP %.2f  HIT 3%s" % [sim.health(k,1),"  SPECIAL %d" % Sim.SPECIAL[k] if Sim.SPECIAL[k] else ""],Vector2(252,128),MUTED)
	txt("BEHAVIOR",Vector2(252,148),ACCENT)
	txt(LORE[k][0],Vector2(252,161))
	if LORE[k].size()==3: txt(LORE[k][1],Vector2(252,172))
	txt("COUNTER",Vector2(252,191),TEAL)
	txt(LORE[k].back(),Vector2(252,204))
	txt("UP / DOWN TO SELECT",Vector2(252,235),MUTED)

func draft_view():
	center("TEMPER YOUR BUILD",34,GOLD,2)
	center("WAVE %02d CLEARED / CHOOSE ONE FOR THIS RUN" % sim.wave,57)
	for i in range(3):
		var k = offers[i]
		var x = 19+i*150
		var r = Rect2(x,80,140,128)
		panel(r)
		if r.has_point(pointer): draw_rect(r,TEAL,false,2)
		center("RANK %d" % (sim.perks[k]+1),92,MUTED,1,x+70)
		sprite("stone_%d" % [2,1,0,4,5,3,4,5][k],Vector2(x+70,120),1.65,clock)
		center(PERKS[k][0],141,TEAL,1,x+70)
		center(PERKS[k][1],157,TEXT,1,x+70)
		center(PERKS[k][2],168,TEXT,1,x+70)
		center("%d / TAKE" % (i+1),188,GOLD,1,x+70)
		buttons.append({"rect":r,"action":"pick:%d" % i})
	center("ALL PICKS RESTORE AT LEAST 10 HP",222,MUTED)
	center("NEXT ARENA  /  "+LEVELS[(sim.level+1)%LEVELS.size()],239,TEAL)
	button(Rect2(384,231,83,22),"EXIT","leave","ESC")



func settings_view():
	panel(Rect2(12,9,456,252))
	txt("SYSTEM / CONFIGURATION",Vector2(25,20),ACCENT)
	txt("SETTINGS",Vector2(25,30),GOLD,2)
	for i in range(3):
		button(Rect2(24+i*145,46,138,22),["DISPLAY","GRAPHICS","AUDIO"][i],"tab:%d" % i)
	box(Rect2(24+setting_tab*145,46,138,2),GOLD)
	if setting_tab==0:
		setting_row(78,"DISPLAY MODE",["WINDOWED","BORDERLESS","FULLSCREEN"][profile.display_mode],"display_mode")
		setting_row(111,"WINDOW SIZE",str(RESOLUTIONS[profile.resolution]),"resolution")
		setting_row(144,"FPS CAP","UNCAPPED" if CAPS[profile.fps_index]==0 else str(CAPS[profile.fps_index]),"fps")
		setting_row(177,"V-SYNC","ON" if profile.vsync else "OFF","vsync")
	elif setting_tab==1:
		setting_row(78,"PARTICLES",["LOW","MEDIUM","HIGH"][profile.effects],"effects")
		setting_row(111,"LIGHTING","ON" if profile.lighting else "OFF","lighting")
		setting_row(144,"SCREEN SHAKE","ON" if profile.shake else "OFF","shake")
		setting_row(177,"SHOW FPS","ON" if profile.show_fps else "OFF","show_fps")
	else:
		txt("SOUND EFFECTS VOLUME",Vector2(25,84))
		button(Rect2(204,78,100,23),"TEST SOUND","preview")
		button(Rect2(315,78,60,23),"-","volume:effects:-1")
		button(Rect2(384,78,63,23),"+","volume:effects:1")
		box(Rect2(25,113,420,7),LINE)
		box(Rect2(25,113,420*profile.effects_volume,7),ACCENT)
		txt("%d%%" % roundi(profile.effects_volume*100),Vector2(25,131))
		txt("MUSIC VOLUME",Vector2(25,156))
		button(Rect2(315,150,60,23),"-","volume:music:-1")
		button(Rect2(384,150,63,23),"+","volume:music:1")
		box(Rect2(25,184,420,7),LINE)
		box(Rect2(25,184,420*profile.music_volume,7),ACCENT)
		txt("%d%%" % roundi(profile.music_volume*100),Vector2(25,201))
	button(Rect2(24,230,180,22),"BACK","settings_back","ESC")
	txt("CLICK VALUES TO CYCLE",Vector2(300,237),MUTED)

func setting_row(y: int,label: String,value: String,action: String):
	txt(label,Vector2(25,y+8))
	button(Rect2(315,y,132,23),value,action)


func pause_view():
	panel(Rect2(114,25,252,223))
	center("PAUSED",43,GOLD,2)
	center("TUTORIAL" if sim.practice else LEVELS[sim.level]+" / WAVE %02d" % sim.wave,67)
	center("KILLS %d   PARRIES %d" % [sim.kills,sim.parries],83,TEAL)
	center("PRACTICE ONLY" if sim.practice else "XP +%d   /   CINDERS +%d" % [sim.xp,sim.earned],99,MUTED)
	if sim.cleared>=3:
		panel(Rect2(6,58,105,151))
		txt("RUN PERKS",Vector2(16,72),TEAL)
		var y = 90
		for i in range(PERKS.size()):
			if sim.perks[i]>0:
				txt(PERKS[i][0]+" "+str(sim.perks[i]),Vector2(14,y))
				y += 13
	for row in [[118,"RESUME","resume"],[147,"RESTART","restart"],[176,"SETTINGS","settings"],[205,"MAIN MENU","title"]]:
		button(Rect2(137,row[0],206,23),row[1],row[2])

func result_view():
	panel(Rect2(90,17,300,236))
	center("RUN OVER",34,GOLD,2)
	center("WAVE %02d   /   SCORE %07d" % [sim.wave,sim.score],61)
	center("%d KILLS   %d PARRIES   X%d BEST CHAIN" % [sim.kills,sim.parries,sim.best_combo],81,MUTED)
	var rewards = "+%d CINDERS  +%d XP" % [sim.earned,sim.xp]
	center(rewards,103,TEAL,2 if rewards.length()<=23 else 1)
	button(Rect2(116,133,248,23),"RUN AGAIN","restart","ENTER")
	button(Rect2(116,160,248,23),"FORGE","forge")
	button(Rect2(116,187,248,23),"EQUIPMENT","loadout")
	button(Rect2(116,214,248,23),"MAIN MENU","title","ESC")
