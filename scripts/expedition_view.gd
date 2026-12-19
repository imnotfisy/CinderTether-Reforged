extends "res://scripts/expeditions.gd"

func draw_exp_world():
	var cam = sim.camera
	if profile.shake and sim.camera_shake>0:
		cam += Vector2(sin(clock*137),cos(clock*173))*sim.camera_shake*10
	var off = Vector2(int(clampf(cam.x-240,0,240)),int(clampf(cam.y-135,0,150)))
	for b in exp_walls:
		var r = Rect2(b.position-off,b.size)
		box(r,INK)
		box(r.grow(-2),Color("#514047"))
		box(Rect2(r.position+Vector2(2,2),Vector2(r.size.x-4,2)),LINE)
		for x in range(5,int(r.size.x)-3,9):
			box(Rect2(r.position+Vector2(x,6),Vector2(2,r.size.y-11)),LINE)
	var hot = fmod(exp_hazard_phase,3.0)<0.7
	for p in exp_hazards:
		draw_arc(p-off,20,0,TAU,32,EMBER if hot else LINE,2)
		if hot:
			draw_arc(p-off,14+sin(clock*20)*3,0,TAU,32,ACCENT,2)
	if exp_has_machinery():
		var platform = exp_platform_pos(exp_hazard_phase)-off
		draw_circle(platform,17,INK)
		draw_arc(platform,15,0,TAU,32,GOLD,2)
		var center_pos = Vector2(360,210)-off
		var tip = center_pos+Vector2.RIGHT.rotated(exp_hazard_phase*0.9)*65
		draw_line(center_pos,tip,INK,13)
		draw_line(center_pos,tip,EMBER,8)
		draw_circle(tip,8,LINE)
		draw_circle(center_pos,9,GOLD)
	var markers = [[exp_terminal,"RELAY",exp_terminal_used],[exp_worker,"WORKER",exp_worker_saved]]
	if exp_kind in [6,8]: markers.append([exp_trader,"TRADER",false])
	for item in markers:
		if item[2]: continue
		var q: Vector2 = item[0]-off
		box(Rect2(q-Vector2(6,9),Vector2(12,18)),LINE)
		box(Rect2(q-Vector2(4,7),Vector2(8,11)),GOLD)
		txt(item[1],q+Vector2(-item[1].length()*3,12),GOLD)
	if not exp_secret_found:
		var q = Vector2(620,65)-off
		draw_arc(q,8,0,TAU,20,MUTED,1)
	if exp_boss_live and not exp_boss.entity.is_empty():
		var b = exp_boss.entity
		story_sprite("boss_%d" % exp_boss.kind,b.pos-off,1.0,(sim.player-b.pos).angle()-PI/2)
		if exp_boss.warning_radius>0:
			draw_arc(exp_boss.warning_pos-off,exp_boss.warning_radius,0,TAU,40,EMBER,2)
	for e in sim.enemies:
		var variant = str(e.get("variant",""))
		if variant!="" or e.get("elite",false):
			var q: Vector2 = e.pos-off
			draw_arc(q,14,0,TAU,24,Color("#70bfc4") if variant=="wraith" else GOLD,1)
	if exp_kind==7:
		var p = exp_p2-off
		draw_arc(p,10,0,TAU,24,Color("#75c9d1"),2)
		if not exp_p2_down: sprite("hero",p,1,exp_p2_aim.angle()-PI/2)
		else: txt("DOWN",p+Vector2(-12,9),EMBER)
	if exp_kind==3 and not exp_ghost_best.is_empty():
		var index = int(exp_clock/0.15)
		if index<exp_ghost_best.size() and exp_ghost_best[index] is Array:
			var g = exp_ghost_best[index]
			draw_arc(Vector2(g[0],g[1])-off,9,0,TAU,20,Color("#75c9d1"),1)

func draw_exp_hud():
	box(Rect2(0,0,W,22),INK)
	txt("HP",Vector2(8,7),MUTED)
	for i in range(sim.max_hp):
		box(Rect2(25+i*9,6,7,9),ACCENT if i<sim.hp else LINE)
	txt(MODES[exp_kind][0],Vector2(90,7),GOLD)
	txt("ROOM %d/%d" % [mini(exp_room+1,exp_total_rooms()),exp_total_rooms()],Vector2(240,7),MUTED)
	txt("%02d:%02d" % [int(exp_clock)/60,int(exp_clock)%60],Vector2(383,7),GOLD)
	box(Rect2(0,248,W,22),INK)
	txt(FPS.NAMES[fps.weapon] if int(exp_data().character)==1 else "FLAIL" if sim.story_rope else "MELEE",Vector2(8,257),GOLD)
	txt("C/X/V MOVES",Vector2(77,257),MUTED)
	txt("K PARRY / Q SWITCH",Vector2(174,257),MUTED)
	txt("E INTERACT",Vector2(315,257),MUTED)
	txt("ESC",Vector2(442,257),GOLD)
	if exp_boss_live and not exp_boss.entity.is_empty():
		var b = exp_boss.entity
		box(Rect2(90,25,300,14),INK)
		box(Rect2(93,36,294*clampf(b.hp/b.max_hp,0,1),2),EMBER)
		center("THE FIRST KEEPER" if exp_final_secret else "FURNACE LEVIATHAN" if exp_kind==8 and exp_room==3 else StoryData.BOSSES[exp_boss.kind].to_upper(),27,GOLD)
	if exp_kind==7:
		txt("P2 %d HP" % exp_p2_hp,Vector2(300,26),Color("#75c9d1"))
	if exp_notice_time>0:
		box(Rect2(85,205,310,19),INK)
		center(exp_notice.to_upper(),211,GOLD)
	elif exp_event_done:
		center("FURNACE OVERHEATING / VENTS ACTIVE",229,EMBER)

func exp_panel(title: String, subtitle: String):
	panel(Rect2(12,9,456,252))
	txt(subtitle,Vector2(25,19),ACCENT)
	txt(title,Vector2(25,31),GOLD,2)

func exp_back(action = "exp_menu"):
	button(Rect2(24,236,170,18),"BACK",action,"ESC")

func draw_exp_menu():
	match mode:
		"exp_menu":
			exp_panel("EXPEDITIONS","FOUNDRY / FIELD OPERATIONS")
			for row in [[58,"GAME MODES","exp_modes"],[79,"SKILLS / MOVES","exp_skills"],
				[100,"RELIC TRADER","exp_relics"],[121,"CHARACTERS","exp_characters"],
				[142,"BOUNTY BOARD","exp_bounties"],[163,"ACHIEVEMENTS","exp_achievements"],
				[184,"PLAYER STATS","exp_stats"],[205,"FLAIL PHYSICS","exp_flail"]]:
				button(Rect2(25,row[0],250,18),row[1],row[2])
			var p = exp_data()
			txt("POINTS %d" % int(p.points),Vector2(300,70),GOLD)
			txt("MASTERY %d" % int(p.mastery),Vector2(300,88),MUTED)
			txt("CINDERS %d" % profile.cinders,Vector2(300,106),MUTED)
			exp_back("exp_title")
		"exp_modes":
			exp_panel("GAME MODES","EXPEDITION DIRECTORY")
			for i in range(5):
				var n = exp_page*5+i
				var y = 58+i*34
				button(Rect2(25,y,194,26),MODES[n][0],"exp_select:%d" % n)
				txt(MODES[n][1],Vector2(228,y+9),MUTED)
			exp_back()
			button(Rect2(300,236,153,18),"NEXT PAGE" if exp_page==0 else "PREVIOUS PAGE","exp_page:%d" % (1-exp_page))
		"exp_trials":
			exp_panel("ARENA TRIALS","TIMED CHALLENGES")
			for i in range(5):
				var medal = ["NONE","BRONZE","SILVER","GOLD","PLATINUM"][clampi(int(exp_data().medals[i]),0,4)]
				button(Rect2(25,57+i*32,275,26),TRIALS[i],"exp_trial:%d" % i,medal)
			exp_back("exp_modes")
		"exp_custom":
			exp_panel("CUSTOM ARENA","LOCAL ARENA FILE")
			txt("Play your saved layout or edit and share its JSON.",Vector2(25,64))
			button(Rect2(25,100,240,26),"PLAY ARENA","exp_custom")
			button(Rect2(25,136,240,26),"OPEN LEVEL EDITOR","exp_editor")
			exp_back("exp_modes")
		"exp_editor":
			panel(Rect2(12,9,456,252))
			txt("LEVEL EDITOR / CLICK CELLS TO PLACE OR REMOVE",Vector2(25,20),GOLD)
			for y in range(7):
				for x in range(12):
					var r = Rect2(EDIT_RECT.position+Vector2(x*EDIT_RECT.size.x/12,y*EDIT_RECT.size.y/7),
						Vector2(EDIT_RECT.size.x/12-1,EDIT_RECT.size.y/7-1))
					var cell = int(exp_editor_cells.get("%d,%d" % [x,y],0))
					box(r,LINE if x in [0,11] or y in [0,6] else GOLD if cell==1 else EMBER if cell==2 else INK)
			for i in range(3):
				button(Rect2(25+i*145,38,140,16),["ERASE","WALL","VENT"][i],"exp_tool:%d" % i)
				if exp_editor_tool==i: box(Rect2(25+i*145,38,140,1),GOLD)
			for row in [[25,"SAVE","exp_save"],[112,"IMPORT","exp_import"],[199,"EXPORT","exp_export"],[286,"BACK","exp_custom_menu"]]:
				button(Rect2(row[0],239,83,15),row[1],row[2])
		"exp_skills":
			exp_panel("SKILL TREE","ONE POINT PER SKILL")
			var p = exp_data()
			txt("POINTS %d" % int(p.points),Vector2(355,23),GOLD)
			for i in range(6):
				var owned = bool(int(p.skills)&(1<<i))
				button(Rect2(25,57+i*28,235,23),SKILLS[i],"exp_skill:%d" % i,"OWNED" if owned else "UNLOCK")
			txt("C / X / V unlock moves",Vector2(283,80),MUTED)
			exp_back()
		"exp_flail":
			exp_panel("FLAIL PHYSICS","SELECT A CHAIN AND HEAD SETUP")
			for i in range(4):
				button(Rect2(25,58+i*42,265,25),FLAIL_MODS[i],"exp_flail_mod:%d" % i,
					"ACTIVE" if int(exp_data().flail_mod)==i else "SELECT")
				txt(["Standard weight and reach","Longer, more elastic chain","Heavier impact","Short, responsive chain"][i],
					Vector2(35,85+i*42),MUTED)
			exp_back()
		"exp_relics":
			exp_panel("RELIC TRADER","EQUIP ONE PASSIVE RELIC")
			for i in range(3):
				var owned = bool(int(exp_data().relic_owned)&(1<<i))
				button(Rect2(25,62+i*45,260,25),RELICS[i],"exp_relic:%d" % i,
					"EQUIPPED" if int(exp_data().relic)==i else "EQUIP" if owned else "%d C" % RELIC_COSTS[i])
				txt(["+15% damage","+2 armor","+12% speed"][i],Vector2(35,90+i*45),MUTED)
			exp_back("exp_back_play" if exp_active else "exp_menu")
		"exp_characters":
			exp_panel("CHARACTERS","CHOOSE A PLAY STYLE")
			for i in range(2):
				button(Rect2(25,70+i*65,255,27),CHARACTERS[i],"exp_character:%d" % i,
					"ACTIVE" if int(exp_data().character)==i else "SELECT")
				txt(["Balanced armor and speed.","Faster movement, four armor."][i],Vector2(30,105+i*65),MUTED)
			exp_back()
		"exp_bounties":
			exp_panel("BOUNTY BOARD","DAILY CONTRACTS / DEFEAT FIVE TO CLAIM")
			var today = exp_bounties_today()
			for row in range(today.size()):
				var i = today[row]
				var p = exp_data()
				var claimed = bool(int(p.bounty_claimed)&(1<<i))
				button(Rect2(25,64+row*47,420,30),ENEMIES[i],"exp_claim:%d" % i,
					"CLAIMED" if claimed else "%d/5 / +100" % mini(5,int(p.bounty_kinds[i])-int(p.bounty_base[i])))
			exp_back()
		"exp_achievements":
			exp_panel("ACHIEVEMENTS","FIELD RECORD")
			for i in range(10):
				var unlocked = bool(int(exp_data().achievements)&(1<<i))
				txt(("OK / " if unlocked else "-- / ")+ACHIEVEMENTS[i],Vector2(30+(i/5)*218,64+(i%5)*31),GOLD if unlocked else MUTED)
			exp_back()
		"exp_stats":
			exp_panel("PLAYER STATS","LIFETIME EXPEDITIONS")
			var p = exp_data()
			var rows = [["Kills",p.kills],["Bosses",p.bosses],["Wins",p.wins],["Perfect dodges",p.dodges],
				["Parries",p.parries],["Wall rebounds",p.rebounds],["Hidden keepers",p.secrets],
				["Best room",p.best_wave],["Best speedrun","%.2fs" % float(p.best_speed)],["Mastery",p.mastery]]
			for i in range(rows.size()):
				txt("%s / %s" % rows[i],Vector2(30+(i/5)*215,62+(i%5)*30),TEXT)
			exp_back()
		"exp_lore":
			exp_panel("ASHEN DEPTHS","SIDE STORY")
			for i in range(5):
				txt(["MARA / THE DEEP LIFTS ARE STILL RUNNING.","IVEN / THE LOWER FURNACE WAS NEVER SEALED.",
					"ASH / SOMETHING MOVES BELOW THE CRUCIBLE.","RUNNER / I WILL FIND THE WORKERS.",
					"THREE ROOMS. ONE LEVIATHAN."][i],Vector2(30,64+i*20),TEXT)
			button(Rect2(250,203,195,23),"ENTER THE DEPTHS","exp_ashen")
			exp_back("exp_modes")
		"exp_branch":
			exp_panel("CHOOSE A ROUTE","FOUNDRY DUNGEON")
			for i in range(2):
				button(Rect2(25,72+i*63,420,34),exp_routes[i],"exp_branch:%d" % i)
				txt({"Foundry":"Steam vents","Vault":"Wraith enemies","Elite":"Stronger enemies","Cache":"Bonus cinders"}[exp_routes[i]],
					Vector2(31,109+i*63),MUTED)
		"exp_terminal":
			exp_panel("RELAY TERMINAL","RESTORE THE SIGNAL")
			txt("The relay displays "+["ASH","IRON","EMBER"][absi(exp_seed)%3]+". Enter its code.",Vector2(27,64))
			for i in range(3):
				button(Rect2(25,91+i*29,240,24),["ASH","IRON","EMBER"][i],"exp_code:%d" % i)
			exp_back("exp_back_play")
		"exp_faction":
			exp_panel("CHOOSE AN ALLY","FACTION SIGNAL RESTORED")
			for i in range(2):
				button(Rect2(25,78+i*46,270,30),FACTIONS[i],"exp_terminal:%d" % i)
				txt(["+10% damage","+10% speed"][i],Vector2(305,88+i*46),MUTED)
		"exp_results":
			exp_panel(exp_result,"EXPEDITION REPORT")
			txt("TIME / %.2fs" % exp_clock,Vector2(30,70),GOLD)
			txt("KILLS / %d" % sim.kills,Vector2(30,88))
			txt("CINDERS / %d" % sim.earned,Vector2(30,106))
			txt("POINTS AND RECORDS SAVED",Vector2(30,126),MUTED)
			button(Rect2(25,159,220,25),"RUN AGAIN","exp_retry")
			exp_back()
	if exp_notice_time>0 and mode!="exp_editor":
		box(Rect2(275,237,180,16),INK)
		txt(exp_notice.to_upper().left(28),Vector2(279,241),GOLD)
