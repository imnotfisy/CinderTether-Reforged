extends "res://scripts/campaign.gd"

func draw_fps_world():
	fps.renderer.render(self,sim,fps.yaw,clock,fps.weapon,fps.kick,fps.pitch)
	var forward = fps.forward()
	var right = Vector2(-forward.y,forward.x)
	for marker in fps_markers():
		var delta: Vector2 = marker[0]-sim.player
		var z = delta.dot(forward)
		if z<3: continue
		var x = 240+delta.dot(right)*(480.0/1.44)/z
		var col = clampi(int(x/3),0,159)
		if x<0 or x>=480 or z>fps.renderer.depth[col]+3: continue
		var y = clampf(121+fps.pitch*110-650/z,40,195)
		draw_circle(Vector2(x,y),4,INK)
		draw_circle(Vector2(x,y),2,GOLD)
		var label = str(marker[1]).to_upper().left(28)
		var width = label.length()*6+8
		var left = clampf(x-width/2,2,478-width)
		box(Rect2(left,y-14,width,11),INK)
		txt(label,Vector2(left+4,y-12),GOLD)

func draw_fps_hud():
	box(Rect2(0,0,W,21),INK)
	txt("ARMOR",Vector2(8,7),MUTED)
	for i in range(sim.max_hp):
		box(Rect2(46+i*9,6,7,9),LINE)
		if i<sim.hp: box(Rect2(47+i*9,7,5,7),ACCENT)
	var heading = "ARENA"
	if mode=="hub_play": heading = "SAFE HUB"
	elif story_active: heading = "CH %d / %s" % [story_chapter+1,StoryData.NAMES[story_chapter]]
	elif has_method("is_exp_play") and call("is_exp_play"): heading = "EXPEDITION"
	txt(heading,Vector2(125,7),GOLD)
	txt("ESC",Vector2(449,7),MUTED)
	box(Rect2(0,248,W,22),INK)
	box(Rect2(0,248,W,1),LINE)
	var weapon_name = StoryData.WEAPONS[sim.melee_weapon].to_upper() if fps.weapon==1 else FPS.NAMES[fps.weapon]
	txt(weapon_name,Vector2(8,257),GOLD)
	txt("CHARGE %02d" % int(fps.charge) if fps.weapon>=2 else "J / CLICK ATTACK",Vector2(128,257),MUTED)
	txt("Q / R SWITCH",Vector2(280,257),MUTED)
	txt("E INTERACT",Vector2(400,257),GOLD)
	if mode=="hub_play":
		if not story_target().is_empty(): center("E / INTERACT",229,GOLD)
		return
	if story_active:
		var stage = story_stage()
		var objective = str(stage.get("label","")).to_upper()
		if stage.type=="fight": objective += " / %d LEFT" % sim.enemies.size()
		if not objective.is_empty():
			box(Rect2(65,224,350,20),INK)
			center(("E / " if not story_target().is_empty() else "OBJ / ")+objective,230,GOLD)
		if stage.type=="boss" and not story_boss.entity.is_empty():
			var b = story_boss.entity
			box(Rect2(95,23,290,13),INK)
			box(Rect2(98,33,284*clampf(b.hp/b.max_hp,0,1),2),EMBER)
			center(StoryData.BOSSES[story_chapter].to_upper(),25,GOLD)
			txt("OPEN" if b.vulnerable else "GUARD",Vector2(392,26),GOLD)
func story_camera_offset() -> Vector2:
	return Vector2(sin(story_line_time*0.7)*10,cos(story_line_time*0.6)*4)

func story_sprite(key: String, p: Vector2, scale_factor = 1.0, angle = 0.0, tint = Color.WHITE):
	var tex: Texture2D = story_art[key]
	draw_set_transform(p,angle,Vector2.ONE*scale_factor)
	draw_texture(tex,-tex.get_size()*0.5,tint)
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE)

func portrait_id(speaker: String) -> int:
	match speaker.to_upper():
		"VELA": return 1
		"IVEN": return 2
		"ASH": return 3
		"OVERSEER": return 4
		"GATEKEEPER": return 5
		"MARA": return 6
	return 0

func story_marker(p: Vector2, offset: Vector2, label: String, subtle: bool = false):
	var q = p.floor()-offset
	var color = MUTED if subtle else GOLD
	if not subtle and not Rect2(15,40,450,180).has_point(q):
		var edge = Vector2(clampf(q.x,18,462),clampf(q.y,43,217))
		var d = (q-edge).normalized()
		var side = Vector2(-d.y,d.x)
		draw_circle(edge,8,INK)
		draw_colored_polygon(PackedVector2Array([edge+d*7,edge-d*4+side*4,edge-d*4-side*4]),color)
		return
	draw_arc(q,10+sin(clock*3)*2,0,TAU,32,color,1)
	draw_circle(q,3,color)
	if not subtle and Rect2(5,24,470,225).has_point(q):
		var width = mini(160,label.length()*6+8)
		box(Rect2(clampf(q.x-width/2,3,W-width-3),q.y-24,width,12),INK)
		txt(label,Vector2(clampf(q.x-width/2+4,7,W-width),q.y-22),color)

func draw_story_world(offset: Vector2):
	if mode=="hub_play" or (not story_active and run_active and mode in ["story_hub_menu","story_chapters","story_forge","story_journal","story_dialogue"]):
		for i in range(HUB_POINTS.size()):
			if i==5 and not (profile.story_done & 1): continue
			var p = sim.project_point(HUB_POINTS[i],8).floor()-offset
			draw_arc(p,14,0,TAU,32,LINE,2)
			draw_arc(p,12,0,TAU,32,ACCENT,1)
			if i<3 or i==5:
				draw_texture_rect(story_art["portrait_%d" % (6 if i==5 else i+1)],Rect2(p-Vector2(12,20),Vector2(24,24)),false)
			else:
				box(Rect2(p-Vector2(9,14),Vector2(18,20)),LINE)
				box(Rect2(p-Vector2(7,12),Vector2(14,16)),INK)
				if i==3:
					for x in [-4,0,4]: box(Rect2(p+Vector2(x,-10),Vector2(1,12)),GOLD)
				else: book_icon(p-Vector2(8,9))
			txt(HUB_LABELS[i],p+Vector2(-HUB_LABELS[i].length()*3,6),GOLD)
		return
	if not story_active: return
	var stage = story_stage()
	var interval = 4.4 if story_chapter==3 else 3.7
	if story_chapter>=3 and stage.type in ["fight","boss"] and story_hazard_clock>=interval-0.8:
		draw_arc(story_hazard_pos-offset,10+12*(story_hazard_clock-interval+0.8)/0.8,0,TAU,40,EMBER,2)
	if stage.type in ["visit","unlock"]:
		story_marker(sim.project_point(stage.pos,8),offset,stage.label)
	var secret = sim.project_point(StoryData.CHAPTERS[story_chapter].secret,8)
	if sim.player.distance_to(secret)<70:
		story_marker(secret,offset,"Hidden seam",true)
	if stage.type=="boss" and not story_boss.entity.is_empty():
		var boss = story_boss.entity
		var angle = (sim.player-boss.pos).angle()-PI/2
		for p in story_boss.decoys:
			story_sprite("boss_%d" % story_chapter,p.floor()-offset,1,angle,Color(0.65,0.8,1,0.38))
		if story_boss.warning_radius>0:
			draw_arc(story_boss.warning_pos-offset,story_boss.warning_radius,0,TAU,48,EMBER,2)
		var tint = Color.WHITE if boss.vulnerable else Color(0.72,0.61,0.53)
		story_sprite("boss_%d" % story_chapter,boss.pos.floor()-offset,1,angle,tint)
	if not sim.story_rope:
		var p = sim.player.floor()-offset
		var swing = 0.0
		if sim.melee_swing>0: swing = (sim.melee_swing/0.18)*1.6-0.8
		var d = sim.aim.rotated(swing)
		var side = Vector2(-d.y,d.x)
		var reach = [22.0,26.0,17.0][sim.melee_weapon]
		draw_line(p+d*6,p+d*(reach-4),INK,5)
		draw_line(p+d*7,p+d*(reach-3),Color("#c08a4a"),2)
		var tip = p+d*reach
		if sim.melee_weapon==0:
			draw_colored_polygon(PackedVector2Array([p+d*10-side*2,tip,p+d*(reach-2)+side*2,p+d*10+side*2]),Color("#b5ae91"))
		elif sim.melee_weapon==1:
			draw_set_transform(tip-d*4,d.angle(),Vector2.ONE)
			draw_rect(Rect2(-5,-8,9,16),INK)
			draw_rect(Rect2(-4,-7,7,14),Color("#858780"))
			draw_rect(Rect2(-3,-6,5,3),GOLD)
			draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
		else:
			for sign in [-1,1]:
				var shift = side*sign*4
				draw_line(p+d*7+shift,p+d*reach+shift,INK,4)
				draw_line(p+d*8+shift,p+d*reach+shift,Color("#b5ae91"),2)
		if sim.melee_swing>0:
			draw_arc(p,reach+sim.melee_weapon*2,d.angle()-0.8,d.angle()+0.8,20,GOLD,1)

func draw_story():
	match mode:
		"play": story_hud()
		"hub_play": hub_hud()
		"story_dialogue": dialogue_view()
		"story_hub_menu": hub_menu_view()
		"story_chapters": story_chapters_view()
		"story_forge": story_forge_view()
		"story_journal": story_journal_view()
		"story_choice": story_choice_view()
		"story_fail": story_fail_view()
		"story_complete": story_complete_view()
		"story_secret": secret_view()
		"story_puzzle": signal_puzzle_view()

func signal_puzzle_view():
	panel(Rect2(30,24,420,222))
	txt("FIELD TERMINAL / SIGNAL CONTROL",Vector2(48,40),ACCENT)
	var titles = ["PHASE ALIGNMENT","CIRCUIT ROUTING","SIGNAL ORDER"]
	txt(titles[signal_puzzle.kind],Vector2(48,54),GOLD,2)
	var instructions = ["Rotate each dial to its target phase.",
		"Switch the lamps to the target pattern. Neighbours also toggle.",
		"Transmit the four signals in the order shown."]
	txt(instructions[signal_puzzle.kind],Vector2(48,88),TEXT)
	if signal_puzzle.kind==2:
		txt("ORDER / "+str(signal_puzzle.goal).replace("[","").replace("]",""),Vector2(48,112),GOLD)
		txt("SENT / %d OF 4" % signal_puzzle.cursor,Vector2(48,128),MUTED)
		for i in range(4):
			button(Rect2(48+i*96,155,88,31),"SIGNAL %d" % i,"story_puzzle_press:%d" % i,str(i+1))
	else:
		for i in range(3):
			var x = 48+i*128
			txt("TARGET %d" % int(signal_puzzle.goal[i]),Vector2(x,115),GOLD)
			button(Rect2(x,135,116,36),"STATE %d" % int(signal_puzzle.values[i]),"story_puzzle_press:%d" % i,str(i+1))
		txt("Select a control or press its number.",Vector2(48,193),MUTED)
	button(Rect2(48,213,150,20),"CANCEL","story_puzzle_cancel","ESC")

func story_hud():
	box(Rect2(0,0,W,22),INK)
	box(Rect2(0,21,W,1),LINE)
	txt("ARMOR",Vector2(8,7),MUTED)
	for i in range(sim.max_hp):
		box(Rect2(46+i*9,6,7,9),LINE)
		if i<sim.hp: box(Rect2(47+i*9,7,5,7),ACCENT)
	txt("CH %d / %s" % [story_chapter+1,StoryData.NAMES[story_chapter]],Vector2(125,7))
	box(Rect2(0,249,W,21),INK)
	box(Rect2(0,249,W,1),LINE)
	var weapon = "FLAIL" if sim.story_rope else StoryData.WEAPONS[sim.melee_weapon].to_upper()
	txt(weapon,Vector2(8,257),GOLD)
	var controls = "J / CLICK ATTACK" if not sim.story_rope else "STONE SPEED %d" % int(sim.stone_speed)
	txt(controls,Vector2(120,257),MUTED)
	txt("Q SWITCH" if story_has_rope() else "E INTERACT",Vector2(264,257))
	txt("DASH READY" if sim.story_dash and sim.dash_ready else "ESC PAUSE",Vector2(397,257),GOLD)
	var target = story_target()
	var stage = story_stage()
	var objective = str(stage.get("label",""))
	if stage.type=="fight": objective += " / %d LEFT" % sim.enemies.size()
	if not objective.is_empty():
		panel(Rect2(95,225,290,21))
		center(("E / " if not target.is_empty() else "OBJECTIVE / ")+objective.to_upper(),232,GOLD)
	if not target.is_empty():
		if target.get("secret",false):
			panel(Rect2(95,225,290,21))
			center("E / INSPECT THE HIDDEN SEAM",232,GOLD)
	if story_active and story_stage().type=="boss" and not story_boss.entity.is_empty():
		var b = story_boss.entity
		box(Rect2(94,25,292,14),INK)
		box(Rect2(96,35,288,2),LINE)
		box(Rect2(96,35,288*clampf(b.hp/b.max_hp,0,1),2),EMBER)
		center(StoryData.BOSSES[story_chapter].to_upper()+" / PHASE %d" % (story_boss.phase+1),27,GOLD)
		txt("OPEN" if b.vulnerable else "GUARD",Vector2(390,27),GOLD if b.vulnerable else EMBER)

func hub_hud():
	box(Rect2(0,0,W,22),INK)
	txt("THE FOUNDRY / SAFE HUB",Vector2(9,7),GOLD)
	txt("CINDERS %d" % profile.cinders,Vector2(290,7),TEXT)
	button(Rect2(389,2,88,18),"HUB MENU","story_hub_menu")
	var target = story_target()
	box(Rect2(0,249,W,21),INK)
	center("E / "+str(target.label).to_upper() if not target.is_empty() else "WASD MOVE / TAB HUB MENU",257,GOLD)

func wrap_lines(s: String, width: int) -> Array:
	var lines = []
	var current = ""
	for word in s.split(" "):
		if current.length()+word.length()+1>width and not current.is_empty():
			lines.append(current)
			current = word
		else:
			current += (" " if not current.is_empty() else "")+word
	if not current.is_empty(): lines.append(current)
	return lines

func speaker_role(speaker: String) -> String:
	match speaker:
		"RUNNER": return "FIELD RUNNER"
		"VELA": return "FORGEKEEPER"
		"IVEN": return "ARCHIVIST"
		"ASH": return "RIVAL RUNNER"
		"MARA": return "FOUNDRY WORKER"
		"OVERSEER": return "CORE CONTROLLER"
		"GATEKEEPER": return "GATE WARDEN"
	return "FIELD RECORD"

func speaker_color(speaker: String) -> Color:
	match speaker:
		"IVEN": return Color("#8bc1c1")
		"MARA": return Color("#aeb982")
		"OVERSEER", "GATEKEEPER": return GOLD
	return ACCENT

func dialogue_view():
	var line = story_lines[story_line]
	var speaker = str(line[0]).to_upper()
	var body = str(line[1])
	var accent = speaker_color(speaker)
	# Cinematic framing and a scene slate.
	box(Rect2(0,0,W,29),INK)
	box(Rect2(0,28,W,1),LINE)
	box(Rect2(12,7,3,15),accent)
	txt("SCENE / "+story_scene.to_upper(),Vector2(21,10),accent)
	if story_active:
		txt("CH %02d / %s" % [story_chapter+1,StoryData.NAMES[story_chapter]],Vector2(300,10),MUTED)
	box(Rect2(0,137,W,133),INK)
	box(Rect2(0,137,W,2),LINE)
	panel(Rect2(8,143,464,119))
	box(Rect2(17,149,108,108),LINE)
	box(Rect2(19,151,104,104),INK)
	var portrait = story_art["portrait_%d" % portrait_id(speaker)]
	draw_texture_rect(portrait,Rect2(21,153,100,100),false)
	box(Rect2(131,150,330,19),INK)
	box(Rect2(131,150,3,19),accent)
	txt(speaker,Vector2(139,151),accent,2)
	txt(speaker_role(speaker),Vector2(330,156),MUTED)
	box(Rect2(131,171,330,1),LINE)
	var shown = body.substr(0,mini(body.length(),int(story_line_time*42)))
	var rows = wrap_lines(body,43)
	for i in range(rows.size()):
		var before = 0
		for j in range(i): before += rows[j].length()+1
		var visible = str(rows[i]).substr(0,maxi(0,shown.length()-before))
		if not visible.is_empty():
			var label = text_texture(visible.to_upper())
			draw_texture_rect(label,Rect2(134,179+i*13,label.get_width()*1.22,10),false,TEXT)
	box(Rect2(131,224,330,1),LINE)
	var segment = 92.0/maxi(1,story_lines.size())
	for i in range(story_lines.size()):
		box(Rect2(135+i*segment,230,maxf(1,segment-2),2),accent if i<=story_line else LINE)
	txt("%d / %d" % [story_line+1,story_lines.size()],Vector2(135,242),MUTED)
	button(Rect2(239,232,100,20),"SKIP SCENE","story_skip","ESC")
	button(Rect2(344,232,115,20),"REVEAL" if shown.length()<body.length() else "NEXT","story_next","ENTER")

func hub_menu_view():
	panel(Rect2(26,12,428,246))
	txt("THE FOUNDRY",Vector2(42,24),GOLD,2)
	txt("SAFE HUB / EXPEDITIONS",Vector2(43,45),ACCENT)
	var rows = [[61,"CONTINUE STORY","story_continue"],[85,"CHAPTER SELECT / REPLAY","story_chapters"],
		[109,"FORGE / MELEE EQUIPMENT","story_forge"],[133,"JOURNAL","story_journal"],
		[157,"DIFFICULTY / "+StoryData.DIFFICULTIES[profile.story_difficulty].to_upper(),"story_difficulty"],
		[181,"RETURN TO HUB","story_hub_resume"],[217,"MAIN MENU","title"]]
	for row in rows: button(Rect2(43,row[0],245,21),row[1],row[2])
	draw_texture_rect(story_art.portrait_1,Rect2(307,69,96,96),false)
	txt("FORGEKEEPER",Vector2(306,178),MUTED)
	txt("VELA",Vector2(306,189),GOLD)
	txt("CINDERS %d" % profile.cinders,Vector2(306,216),TEXT)

func story_chapters_view():
	panel(Rect2(12,9,456,252))
	txt("EXPEDITION ARCHIVE",Vector2(25,20),ACCENT)
	txt("STORY CHAPTERS",Vector2(25,32),GOLD,2)
	for i in range(5):
		var y = 59+i*34
		var unlocked = i<=profile.story_unlocked
		var done = bool(profile.story_done & (1<<i))
		button(Rect2(24,y,255,28),"%02d  %s" % [i+1,StoryData.NAMES[i].to_upper()],"story_start:%d" % i,
			"REPLAY" if done else "LOCK" if not unlocked else "START")
		txt(StoryData.BOSSES[i].to_upper() if unlocked else "SEALED",Vector2(293,y+9),MUTED)
	button(Rect2(24,233,180,20),"BACK","story_hub_menu","ESC")

func story_forge_view():
	panel(Rect2(12,9,456,252))
	txt("VELA / FORGE",Vector2(25,20),ACCENT)
	txt("MELEE EQUIPMENT",Vector2(25,32),GOLD,2)
	txt("CINDERS %d" % profile.cinders,Vector2(343,24))
	for i in range(3):
		var y = 62+i*39
		box(Rect2(25,y,430,1),LINE)
		txt(StoryData.WEAPONS[i],Vector2(27,y+8))
		txt(["Balanced reach and speed","Slow, heavy strikes","Quick, close strikes"][i],Vector2(27,y+20),MUTED)
		var owned = bool(profile.story_owned & (1<<i))
		var label = "EQUIPPED" if profile.story_weapon==i else "EQUIP" if owned else "BUY %d" % StoryData.COSTS[i]
		button(Rect2(316,y+5,132,26),label,"story_weapon:%d" % i)
	txt("UPGRADE / TIER %d" % profile.story_upgrade,Vector2(27,192),GOLD)
	button(Rect2(316,186,132,26),"MAX" if profile.story_upgrade>=3 else "BUY %d" % (150*(profile.story_upgrade+1)),"story_upgrade")
	button(Rect2(24,230,180,22),"BACK","story_hub_menu","ESC")

func story_journal_view():
	panel(Rect2(12,9,456,252))
	txt("IVEN / FIELD RECORDS",Vector2(25,20),ACCENT)
	txt("STORY JOURNAL",Vector2(25,32),GOLD,2)
	for i in range(10):
		var known = bool(profile.story_journal & (1<<i))
		button(Rect2(25,54+i*17,202,16),StoryData.JOURNAL[i][0] if known else "Undiscovered","story_journal_entry:%d" % i)
		if story_journal_index==i: box(Rect2(25,54+i*17,202,1),GOLD)
	box(Rect2(240,53,1,171),LINE)
	var known = bool(profile.story_journal & (1<<story_journal_index))
	txt(StoryData.JOURNAL[story_journal_index][0] if known else "SEALED RECORD",Vector2(252,62),GOLD,2)
	if known:
		var rows = wrap_lines(StoryData.JOURNAL[story_journal_index][1],32)
		for i in range(rows.size()): txt(rows[i],Vector2(252,94+i*11))
	else: txt("Find this record in the field.",Vector2(252,94),MUTED)
	button(Rect2(24,230,180,22),"BACK","story_hub_menu","ESC")

func story_choice_view():
	panel(Rect2(20,18,440,234))
	center("THE CORE / YOUR CHOICE",30,GOLD,2)
	center("THREE FUTURES REMAIN.",56,MUTED)
	for i in range(3):
		var y = 80+i*39
		button(Rect2(42,y,396,31),StoryData.ENDINGS[i][0],"story_choice:%d" % i)
		txt(["Balance the furnace with the tether.","Let the core fall silent and leave.","Take control of the furnace."][i],Vector2(195,y+12),MUTED)

func story_fail_view():
	panel(Rect2(119,40,242,190))
	center("SIGNAL LOST",58,GOLD,2)
	center("YOUR CHECKPOINT IS SAFE.",86,MUTED)
	button(Rect2(145,121,190,25),"RETRY CHECKPOINT","story_retry","ENTER")
	button(Rect2(145,155,190,25),"RETURN TO HUB","story_exit")

func story_complete_view():
	panel(Rect2(110,31,260,207))
	center("CHAPTER COMPLETE",52,GOLD,2)
	center(StoryData.NAMES[story_chapter],79)
	center("RECORDS SAVED TO THE JOURNAL",98,MUTED)
	button(Rect2(145,132,190,25),"RETURN TO HUB","story_finish_hub","ENTER")

func secret_view():
	draw_texture(art.backdrop,Vector2.ZERO)
	box(Rect2(30,73,420,151),LINE)
	box(Rect2(33,76,414,145),INK)
	for x in range(37,445,24): box(Rect2(x,79,1,139),LINE)
	for y in range(83,220,18): box(Rect2(36,y,408,1),LINE)
	box(Rect2(59,124,30,58),LINE)
	box(Rect2(63,128,22,50),Color("#482a2b"))
	txt("EXIT",Vector2(60,113),GOLD)
	draw_circle(Vector2(335,155),14,LINE)
	draw_circle(Vector2(335,155),7,GOLD if not story_secret_taken else MUTED)
	txt("RECORD" if not story_secret_taken else "RECORDED",Vector2(311,130),GOLD)
	sprite("hero",story_secret_pos.floor(),1,0)
	center("HIDDEN ARCHIVE / %02d" % (story_chapter+1),24,GOLD,2)
	center("WASD MOVE / E INTERACT / ESC LEAVE",239,MUTED)
	if story_secret_taken:
		center(StoryData.JOURNAL[story_chapter+5][0].to_upper()+" / ADDED",58,GOLD)
