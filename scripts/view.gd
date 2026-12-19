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
const ART_NAMES = ["hero","crawler","charger","brute","warden","spitter","stalker","sentinel","splitter",
	"pickup","portrait","stamp","backdrop","font","stone_0","stone_1","stone_2","stone_3",
	"arena_0","arena_1","arena_2","arena_3","arena_4"]
const ENEMIES = ["CRAWLER","CHARGER","BRUTE","WARDEN","SPITTER","STALKER","SENTINEL","SPLITTER"]
const ENEMY_ART = ["crawler","charger","brute","warden","spitter","stalker","sentinel","splitter"]
const LORE = [
	["A restless scavenger closes in.","Circle and sweep the stone."],
	["It lines up a fast lunge.","Step sideways during its wind-up."],
	["A slow hunter with a heavy shell.","Build speed for repeated hits."],
	["The furnace guardian lunges","and releases expanding pulses.","Dodge its lunge and time the ring."],
	["It keeps its distance and fires.","Strafe its bolts and close in."],
	["A fast hunter with a weaving path.","Change direction and sweep widely."],
	["It emits expanding rings of force.","Time your movement across a ring."],
	["Its shell breaks into two stalkers.","Make room and sweep across both."]]
const LEVELS = ["ASH ENTRANCE","IRON CAUSEWAY","EMBER VAULT","CRUCIBLE MAZE","WARDEN'S CROWN"]
const DISTRICTS = ["FURNACE OUTER RING","SMELTER WORKS","BURN CHAMBERS","PRESS DISTRICT","REACTOR CORE"]
const STONE_NAMES = ["BASALT","FLINT","OBSIDIAN","CINDERITE"]
const ROPE_NAMES = ["HEMP","IRON CHAIN","SILKLINE","COIL CABLE"]
const GEAR_COSTS = [0,160,320,500]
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
var selected_level = 0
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
	for key in ART_NAMES:
		art[key] = load("res://assets/art/"+key+".png")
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
	box(r,LINE)
	box(r.grow(-1),Color("#81432b") if r.has_point(pointer) else INK)
	box(Rect2(r.position+Vector2(2,2),Vector2(2,r.size.y-4)),ACCENT)
	txt(label,r.position+Vector2(9,(r.size.y-7)/2),TEXT)
	if hint!="":
		txt(hint,Vector2(r.end.x-7-hint.length()*6,r.position.y+(r.size.y-7)/2),MUTED)
	buttons.append({"rect":r,"action":action})

func book_icon(p: Vector2):
	for dx in [0,8]:
		box(Rect2(p+Vector2(dx,0),Vector2(7,10)),GOLD)
		box(Rect2(p+Vector2(dx+1,1),Vector2(5,8)),INK)
		box(Rect2(p+Vector2(dx+2,3),Vector2(3,1)),GOLD)
		box(Rect2(p+Vector2(dx+2,5),Vector2(3,1)),GOLD)

func _draw():
	if art.is_empty(): return
	if text_cache.size()>512: text_cache.clear()
	buttons.clear()
	if mode=="splash":
		splash_view()
		return
	if has_method("is_fps_play") and call("is_fps_play"):
		call("draw_fps_world")
	else:
		world_view()
		if has_method("is_exp_play") and call("is_exp_play"): call("draw_exp_world")
	if profile.get("lighting",true):
		# Thin shaded borders keep the pixel art readable without a screen texture.
		for i in range(5):
			var alpha = 0.035*(5-i)
			var c = Color(0.08,0.035,0.06,alpha)
			box(Rect2(i*3,i*2,W-i*6,2),c)
			box(Rect2(i*3,H-i*2-2,W-i*6,2),c)
			box(Rect2(i*3,10,3,H-20),c)
			box(Rect2(W-i*3-3,10,3,H-20),c)
	if has_method("is_fps_play") and call("is_fps_play"):
		call("draw_fps_hud")
	elif mode=="play":
		if has_method("is_exp_play") and call("is_exp_play"): call("draw_exp_hud")
		elif sim.story_mode and has_method("draw_story"): call("draw_story")
		else: hud()
	elif mode.begins_with("exp_") and has_method("draw_exp_menu"):
		box(Rect2(0,0,W,H),Color(0.04,0.025,0.04,0.57))
		call("draw_exp_menu")
	elif mode.begins_with("story_") or mode=="hub_play":
		if mode!="hub_play": box(Rect2(0,0,W,H),Color(0.04,0.025,0.04,0.57))
		call("draw_story")
	else:
		if mode!="title": box(Rect2(0,0,W,H),Color(0.04,0.025,0.04,0.57))
		match mode:
			"title": title_view()
			"levels": levels_view()
			"settings": settings_view()
			"forge": forge_view()
			"loadout": loadout_view()
			"guide": guide_view()
			"lore": lore_view()
			"pause": pause_view()
			"result": result_view()
			"tutorial_done": tutorial_view()
	if profile.get("show_fps",false):
		box(Rect2(407,1,72,15),LINE)
		box(Rect2(408,2,70,13),INK)
		txt("FPS %d" % Engine.get_frames_per_second(),Vector2(413,5),GOLD)

func world_view():
	var viewing_run = run_active and mode!="title" and mode!="levels" and mode!="lore" and mode!="forge" and mode!="loadout" and mode!="guide"
	var cam = sim.camera if viewing_run else Vector2(360,210)
	if mode=="story_dialogue" and has_method("story_camera_offset"):
		cam += call("story_camera_offset")
	if viewing_run and profile.shake and sim.camera_shake>0 and mode=="play":
		cam += Vector2(sin(clock*137),cos(clock*173))*sim.camera_shake*10
	# The original renderer truncates world coordinates to the pixel grid.
	var offset = Vector2(int(clampf(cam.x-240,0,240)),int(clampf(cam.y-135,0,150)))
	var level = sim.level if viewing_run else 0
	draw_texture(art["arena_%d" % level],-offset)
	if not viewing_run:
		var hero = Vector2(345,138)
		var a = clock*0.8
		var tip = hero+Vector2(cos(a)*75,sin(a)*72)
		for i in range(5):
			var aa = a-i*0.13
			draw_circle(hero+Vector2(cos(aa)*75,sin(aa)*72),2,LINE)
		var last = hero
		for i in range(1,12):
			var t = i/11.0
			var next = hero.lerp(tip,t)+Vector2(-sin(a),cos(a))*sin(t*PI)*10
			draw_line(last,next,INK,5)
			draw_line(last,next,Color("#c08a4a"),3)
			last = next
		sprite("hero",hero,2.7)
		sprite("stone_0",tip,1.7)
		sprite("crawler",Vector2(433,61),1.35)
		sprite("brute",Vector2(256,216),1.25)
		return
	for p in sim.pickups:
		sprite("pickup",p.pos-offset+Vector2(0,sin(clock*4)*1.5))
	for r in sim.rings:
		draw_arc(r.pos-offset,r.radius,0,TAU,64,EMBER,2)
	for e in sim.enemies:
		if e.get("story_boss",false): continue
		var p = e.pos.floor()-offset
		if e.get("pattern_windup",false):
			draw_arc(p,15+sin(clock*22)*2,0,TAU,24,EMBER,2)
			if e.kind==4: draw_arc(Vector2(e.pattern_target)-offset,18,0,TAU,32,GOLD,2)
		if not Rect2(-30,-30,540,330).has_point(p): continue
		sprite(ENEMY_ART[e.kind],p,1.0,(sim.player-e.pos).angle()-PI/2)
		if e.hp<e.max_hp or e.kind==3:
			box(Rect2(p.x-12,p.y-17,24,3),INK)
			box(Rect2(p.x-11,p.y-16,22*maxf(0,e.hp/e.max_hp),1),EMBER)
	for b in sim.bolts:
		draw_circle(b.pos-offset,4,INK)
		draw_circle(b.pos-offset,3,EMBER)
		draw_circle(b.pos-offset,1,GOLD)
	if not sim.story_mode or sim.story_rope:
		for i in range(1,sim.rope.size()):
			var a = sim.rope[i-1].floor()-offset
			var b = sim.rope[i].floor()-offset
			draw_line(a,b,INK,5)
			draw_circle(b,2,INK)
			var rope_color = [Color("#c08a4a"),Color("#a7aeb4"),Color("#58c6bf"),Color("#d16c42")][profile.rope_equipped]
			draw_line(a,b,rope_color,3)
			draw_circle(b,1,rope_color)
			draw_rect(Rect2(b-Vector2.ONE,Vector2(1,1)),GOLD)
		if sim.rope.size()>0:
			var tip = sim.rope[Sim.LINKS].floor()-offset
			var tangent = sim.unit(sim.rope[Sim.LINKS]-sim.rope[Sim.LINKS-1])
			sprite("stone_%d" % profile.stone_equipped,tip,1.0,tangent.angle()-PI/2)
	if sim.dash_time>0: draw_circle(sim.player-offset,13,Color("#c08a4a"))
	var hero_p = sim.player.floor()-offset
	if mode=="play" and sim.invulnerable>0 and int(clock*8)%2==0:
		draw_arc(hero_p,10,0,TAU,24,Color("#b48853"),1)
	draw_colored_polygon(PackedVector2Array([hero_p+Vector2(-13,5),hero_p+Vector2(-6,3),
		hero_p+Vector2(10,4),hero_p+Vector2(13,6),hero_p+Vector2(5,9),hero_p+Vector2(-6,8)]),INK)
	sprite("hero",hero_p,1.0,sim.facing_angle-PI/2)
	for p in sim.particles:
		box(Rect2(p.pos-offset,Vector2.ONE*p.size),Color(p.color,rgb_alpha(p)))
	if sim.story_mode and has_method("draw_story_world"): call("draw_story_world",offset)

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
	panel(Rect2(10,9,210,252))
	txt("FURNACE PIT",Vector2(23,19),ACCENT)
	txt("CINDER",Vector2(22,35),INK,4)
	txt("CINDER",Vector2(20,32),GOLD,4)
	txt("TETHER",Vector2(22,66),INK,4)
	txt("TETHER",Vector2(20,63),GOLD,4)
	var t = clampf(intro/0.34,0,1)
	sprite("stamp",Vector2(145,85-(1-t*t)*82),1,-0.2)
	var age = intro-0.34
	if age>=0 and age<0.85:
		for i in range(60):
			var vx = sin(i*78.2)*115
			var vy = -20-absf(cos(i*24.7))*90
			var p = Vector2(145+sin(i*17.2)*40+vx*age,88+vy*age+65*age*age)
			box(Rect2(p,Vector2(2,2) if age<0.2 else Vector2.ONE),GOLD if i%3==0 else EMBER)
	box(Rect2(23,98,182,1),LINE)
	for row in [[104,"STORY CAMPAIGN","levels","ENTER"],[123,"ENDLESS","endless",""],
		[142,"TUTORIAL","training","T"],[161,"FORGE UPGRADES","forge",""],
		[180,"EQUIPMENT","loadout",""],[199,"FIELD MANUAL","guide","H"],
		[218,"SETTINGS","settings","O"],[237,"QUIT","quit",""]]:
		button(Rect2(24,row[0],184,18),row[1],row[2],row[3])
	button(Rect2(274,196,194,26),"     LORE BOOK","lore","L")
	button(Rect2(274,164,194,26),"EXPEDITIONS / EXTRAS","exp_menu")
	book_icon(Vector2(281,204))
	panel(Rect2(274,228,194,34))
	txt("ENDLESS BEST / W%02d" % profile.endless_best,Vector2(284,235))
	txt("VERSION 1.2 PREVIEW",Vector2(272,249),MUTED)

func hud():
	box(Rect2(0,0,W,22),INK)
	box(Rect2(0,21,W,1),LINE)
	txt("ARMOR",Vector2(8,7),MUTED)
	for i in range(6):
		box(Rect2(46+i*9,6,7,9),LINE)
		if i<sim.hp: box(Rect2(47+i*9,7,5,7),ACCENT)
	var label = "TRAINING" if sim.training else "ENDLESS / W%02d" % sim.wave if sim.endless else "LV %02d / W%02d" % [sim.level+1,sim.wave]
	txt(label,Vector2(115,7))
	txt("SCORE %06d" % sim.score,Vector2(215,7))
	if not profile.show_fps: txt("ESC PAUSE",Vector2(418,7),MUTED)
	box(Rect2(0,253,W,17),INK)
	box(Rect2(0,253,W,1),LINE)
	txt("STONE",Vector2(8,258),MUTED)
	box(Rect2(46,258,110,6),LINE)
	box(Rect2(46,258,110*clampf(sim.stone_speed/260,0,1),6),ACCENT)
	txt("DASH",Vector2(179,258),MUTED)
	box(Rect2(213,258,85,6),LINE)
	if sim.dash_ready: box(Rect2(213,258,85,6),GOLD)
	txt("READY / SPACE" if sim.dash_ready else "STONE KILL TO CHARGE",Vector2(307,258))
	if sim.message_time>0:
		panel(Rect2(63,31,354,32))
		center(sim.message,43,GOLD)

func levels_view():
	panel(Rect2(12,9,456,252))
	txt("CAMPAIGN / ARENA DIRECTORY",Vector2(25,20),ACCENT)
	txt("SELECT LEVEL",Vector2(25,32),GOLD,2)
	txt("CINDERS %d" % profile.cinders,Vector2(345,25))
	for i in range(5):
		var y = 51+i*35
		button(Rect2(24,y,204,30),"%02d  %s" % [i+1,LEVELS[i]],"level:%d" % i,"LOCK" if i>profile.unlocked else "")
		if i==selected_level: box(Rect2(24,y,204,2),GOLD)
	box(Rect2(241,51,1,170),LINE)
	txt("LEVEL %02d" % (selected_level+1),Vector2(263,58),ACCENT)
	txt(LEVELS[selected_level],Vector2(263,72),GOLD,2)
	txt(DISTRICTS[selected_level],Vector2(263,96),MUTED)
	txt("SIX WAVES / FURNACE WARDEN",Vector2(263,125))
	txt("BEST %06d" % profile.level_best[selected_level],Vector2(263,150),MUTED)
	button(Rect2(263,205,187,28),"ENTER ARENA" if selected_level<=profile.unlocked else "LEVEL LOCKED","enter_level")
	button(Rect2(24,230,180,22),"BACK","title","ESC")

func forge_view():
	panel(Rect2(12,9,456,252))
	txt("FOUNDRY / PERMANENT UPGRADES",Vector2(25,21),ACCENT)
	txt("FORGE",Vector2(25,34),GOLD,2)
	txt("CINDERS %d" % profile.cinders,Vector2(337,28))
	for i in range(2):
		var y = 53+i*58
		var tier = profile.stone_tier if i==0 else profile.rope_tier
		box(Rect2(25,y,430,1),LINE)
		txt("%s / TIER %d" % ["STONE" if i==0 else "ROPE",tier],Vector2(25,y+10),GOLD,2)
		txt("MORE IMPACT" if i==0 else "MORE REACH",Vector2(25,y+31),MUTED)
		button(Rect2(288,y+30,160,27),"MAX TIER" if tier>=3 else "BUY / %d" % [100,250,500][mini(tier,2)],"upgrade:stone" if i==0 else "upgrade:rope")
	txt("DASH / "+("UNLOCKED" if profile.dash_unlocked else "LOCKED"),Vector2(25,177),GOLD,2)
	txt("UNLOCK HERE OR COMPLETE TUTORIAL",Vector2(25,194),MUTED)
	button(Rect2(288,199,160,27),"UNLOCKED" if profile.dash_unlocked else "BUY / 250","unlock_dash")
	button(Rect2(24,230,180,22),"BACK","title","ESC")

func loadout_view():
	panel(Rect2(12,9,456,252))
	txt("FOUNDRY / EQUIPMENT",Vector2(25,21),ACCENT)
	txt("LOADOUT",Vector2(25,34),GOLD,2)
	txt("CINDERS %d" % profile.cinders,Vector2(337,28))
	button(Rect2(24,49,204,23),"STONES","gear_tab:stone")
	button(Rect2(246,49,204,23),"ROPES","gear_tab:rope")
	box(Rect2(246 if rope_tab else 24,49,204,2),GOLD)
	for i in range(4):
		var y = 80+i*36
		var owned = profile.rope_owned if rope_tab else profile.stone_owned
		var equipped = profile.rope_equipped if rope_tab else profile.stone_equipped
		box(Rect2(25,y,426,1),LINE)
		txt(ROPE_NAMES[i] if rope_tab else STONE_NAMES[i],Vector2(26,y+8))
		var action = "EQUIPPED" if equipped==i else "EQUIP" if owned & (1<<i) else "BUY %d" % GEAR_COSTS[i]
		button(Rect2(314,y+5,136,26),action,"gear:%d" % i)
	button(Rect2(24,230,180,22),"BACK","title","ESC")

func guide_view():
	panel(Rect2(17,12,446,246))
	center("FIELD MANUAL",24,GOLD,2)
	box(Rect2(35,45,410,1),LINE)
	txt("WASD / MOVE",Vector2(36,53),ACCENT,2)
	txt("STORY: J / CLICK TO STRIKE. E TO INTERACT.",Vector2(36,75))
	txt("VISIT VELA IN THE HUB TO BUY MELEE GEAR.",Vector2(36,87),MUTED)
	txt("TAB / HUB MENU    ESC / PAUSE OR BACK",Vector2(36,99),MUTED)
	txt("TETHER / LATER IN STORY",Vector2(36,118),ACCENT,2)
	txt("CIRCLE TO BUILD STONE SPEED. Q SWITCHES GEAR.",Vector2(36,140))
	txt("SPACE / DASH WHEN UNLOCKED.",Vector2(36,152))
	txt("REGULAR KILLS RECHARGE DASH. DASH KILLS DO NOT.",Vector2(36,164),MUTED)
	txt("FIND HIDDEN SEAMS FOR JOURNAL RECORDS.",Vector2(36,181),MUTED)
	button(Rect2(153,225,174,22),"BACK","title","ESC")

func lore_view():
	var opening = 1-pow(1-lore_open,3)
	var half = maxf(3,226*opening)
	box(Rect2(237-half,15,half*2+6,242),INK)
	box(Rect2(240-half,12,half*2,242),LINE)
	box(Rect2(242-half,15,maxf(1,half*2-4),236),BG)
	box(Rect2(238,16,4,233),INK)
	if lore_open<0.98: return
	txt("FIELD ARCHIVE",Vector2(27,22),ACCENT)
	txt("LORE BOOK",Vector2(27,33),GOLD,2)
	var found = 0
	for i in range(8):
		var known = bool(int(profile.discovered) & (1<<i))
		if known: found += 1
		var y = 59+i*19
		button(Rect2(30,y,185,17),"%02d  %s" % [i+1,ENEMIES[i] if known else "UNDISCOVERED"],"entry:%d" % i)
		if i==lore_index: box(Rect2(30,y,185,2),GOLD)
	txt("FOUND %d / 8" % found,Vector2(30,216),MUTED)
	button(Rect2(24,230,180,22),"BACK","title","ESC")
	txt("ENTRY %02d" % (lore_index+1),Vector2(257,26),ACCENT)
	if not (int(profile.discovered) & (1<<lore_index)):
		txt("UNKNOWN",Vector2(257,44),GOLD,2)
		txt("ENCOUNTER THIS ENEMY",Vector2(257,90))
		txt("IN A CAMPAIGN OR",Vector2(257,102))
		txt("ENDLESS RUN TO REVEAL",Vector2(257,114))
		return
	txt(ENEMIES[lore_index],Vector2(257,42),GOLD,2)
	sprite(ENEMY_ART[lore_index],Vector2(284,96),1.25)
	txt("HP / %s" % sim.health(lore_index,1),Vector2(322,72))
	txt("DAMAGE / 1",Vector2(322,85))
	txt("HP SCALES",Vector2(322,99),MUTED)
	txt("BY WAVE",Vector2(322,109),MUTED)
	box(Rect2(257,120,195,1),LINE)
	txt("OBSERVATION",Vector2(257,127),ACCENT)
	var entry = LORE[lore_index]
	txt(entry[0],Vector2(257,140))
	if entry.size()==3: txt(entry[1],Vector2(257,151))
	txt("COUNTER",Vector2(257,168),ACCENT)
	txt(entry[entry.size()-1],Vector2(257,181))
	txt("BASE HP AT WAVE 1",Vector2(257,217),MUTED)
	txt("UP / DOWN TO SELECT",Vector2(257,237),MUTED)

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
		setting_row(203,"FIRST PERSON","ON" if profile.first_person else "OFF","first_person")
	else:
		txt("SOUND EFFECTS VOLUME",Vector2(25,84))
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
	panel(Rect2(137,47,206,188))
	center("PAUSED",69,GOLD,2)
	for row in [[119,"RESUME","resume"],[147,"RESTART","restart"],[175,"SETTINGS","settings"],[203,"MAIN MENU","title"]]:
		if has_method("is_exp_session") and call("is_exp_session") and row[2]=="title":
			button(Rect2(153,row[0],174,22),"END EXPEDITION","exp_exit")
		elif sim.story_mode and row[2]=="title":
			button(Rect2(153,row[0],174,22),"RETURN TO HUB","story_exit")
		else:
			button(Rect2(153,row[0],174,22),row[1],row[2])

func result_view():
	panel(Rect2(125,28,230,220))
	center("ARENA CLEARED" if sim.result=="won" else "ARMOR LOST",45,GOLD,2)
	center("ENDLESS / W%02d" % sim.wave if sim.endless else "LEVEL %02d / W%02d" % [sim.level+1,sim.wave],77)
	center("SCORE %06d" % sim.score,92)
	center("CINDERS +%d" % earned_result(),107,ACCENT)
	center("BEST %06d" % profile.best,122,MUTED)
	button(Rect2(153,151,174,22),"NEXT LEVEL" if sim.result=="won" and sim.level<4 and not sim.endless else "RUN AGAIN","restart","ENTER")
	button(Rect2(153,177,174,22),"FORGE UPGRADES","forge")
	button(Rect2(153,203,174,22),"MAIN MENU" if sim.endless else "STORY HUB","title" if sim.endless else "story_hub","ESC")

func tutorial_view():
	panel(Rect2(125,40,230,196))
	center("TRAINING COMPLETE",59,GOLD)
	center("DASH AND SWING MASTERED",91)
	center("DASH UNLOCKED",108,MUTED)
	button(Rect2(153,169,174,22),"ENTER CAMPAIGN","levels")
	button(Rect2(153,199,174,22),"MAIN MENU","title")

func earned_result() -> int:
	return sim.earned+(sim.wave*15 if sim.endless else 150+sim.level*50 if sim.result=="won" else 0)
