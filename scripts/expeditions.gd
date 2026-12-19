extends "res://scripts/campaign_view.gd"

const ExpeditionBoss = preload("res://scripts/story_boss.gd")
const MODES = [
	["Boss Rush","Five bosses, one run."],["Iron Runner","One life across six waves."],
	["Daily Expedition","A seeded arena and modifier each day."],
	["Speedrun","Race five waves against your best time."],
	["Arena Trials","Five timed combat trials."],["Custom Arena","Play your saved arena."],
	["Foundry Dungeon","Choose a route after each room."],
	["Local Co-op","Two players share one arena."],
	["Ashen Depths","A three-room side story and the Furnace Leviathan."],
	["New Game+","Replay the campaign with stronger enemies."]]
const TRIALS = ["Close quarters","Shield line","Steam vents","Swarm control","Elite watch"]
const SKILLS = ["Momentum","Survival","Melee","Charged swing","Ground slam","Return strike"]
const RELICS = ["Cinder Seal","Iron Heart","Wind Coil"]
const RELIC_COSTS = [200,300,350]
const CHARACTERS = ["Runner","Scout"]
const FLAIL_MODS = ["Balanced","Elastic chain","Heavy head","Swift chain"]
const ACHIEVEMENTS = ["First victory","Ten kills","Hundred kills","First boss","Five bosses",
	"Perfect dodge","Parry five times","Wall rebound","Hidden encounter","New Game+"]
const FACTIONS = ["Forge Union","Archive Circle"]
const ROUTES = ["Foundry","Vault","Elite","Cache"]
const EDIT_RECT = Rect2(25,56,430,180)
var exp_active = false
var exp_kind = 0
var exp_room = 0
var exp_clock = 0.0
var exp_room_clock = 0.0
var exp_wait = 0.0
var exp_result = ""
var exp_trial = 0
var exp_mod = 0
var exp_seed = 0
var exp_rng = RandomNumberGenerator.new()
var exp_boss = ExpeditionBoss.new()
var exp_boss_live = false
var exp_secret = false
var exp_secret_found = false
var exp_route = "Foundry"
var exp_routes = ["Foundry","Vault"]
var exp_walls: Array[Rect2] = []
var exp_hazards: Array[Vector2] = []
var exp_hazard_phase = 0.0
var exp_final_secret = false
var exp_terminal = Vector2(105,105)
var exp_worker = Vector2(610,320)
var exp_trader = Vector2(105,320)
var exp_terminal_used = false
var exp_worker_saved = false
var exp_faction = -1
var exp_event = 0.0
var exp_event_done = false
var exp_p2 = Vector2.ZERO
var exp_p2_aim = Vector2.RIGHT
var exp_p2_hp = 6
var exp_p2_lock = 0.0
var exp_p2_attack = 0.0
var exp_p2_dash = 0.0
var exp_p2_dash_cooldown = 0.0
var exp_p2_dash_latch = false
var exp_p2_down = false
var exp_p1_down = false
var exp_ghost: Array = []
var exp_ghost_best: Array = []
var exp_sample = 0.0
var exp_editor_cells: Dictionary = {}
var exp_editor_tool = 0
var exp_editor_return = "exp_menu"
var exp_file_dialog: FileDialog
var exp_notice = ""
var exp_notice_time = 0.0
var exp_page = 0

func exp_data() -> Dictionary:
	if not profile.has("exp_progress") or not profile.exp_progress is Dictionary:
		profile.exp_progress = {}
	var p: Dictionary = profile.exp_progress
	var defaults_exp = {"points":0,"skills":0,"relic_owned":0,"relic":-1,"character":0,
		"kills":0,"bosses":0,"dodges":0,"parries":0,"rebounds":0,"secrets":0,"wins":0,
		"achievements":0,"mastery":0,"best_wave":0,"best_speed":0.0,"medals":[0,0,0,0,0],
		"bounty_kinds":[0,0,0,0,0,0,0,0],"bounty_claimed":0,"bounty_day":"",
		"bounty_base":[0,0,0,0,0,0,0,0],"ng":false,"quests":0,"flail_mod":0,
		"weapon_mastery":[0,0,0]}
	for k in defaults_exp:
		if not p.has(k): p[k] = defaults_exp[k]
	return p

func apply_exp_loadout():
	var p = exp_data()
	sim.flail_mod = clampi(int(p.flail_mod),0,3)
	# Expedition character selection applies to expeditions. Campaign retains the Runner.
	for i in range(3):
		if int(p.skills) & (1<<i):
			if i==0: sim.move_mult *= 1.08
			elif i==1: sim.invulnerable += 0.5
			else: sim.damage_mult *= 1.08
	if int(p.relic)==0: sim.damage_mult *= 1.15
	if int(p.relic)==1:
		sim.max_hp += 2
		sim.hp += 2
	if int(p.relic)==2: sim.move_mult *= 1.12
	# Mastery rewards the weapon family used during previous expeditions.
	for i in range(3):
		sim.mastery_mults[i] = 1+mini(3,int(p.weapon_mastery[i])/25)*0.05

func exp_bounties_today() -> Array:
	var day = Time.get_date_string_from_system(true)
	var p = exp_data()
	if str(p.bounty_day)!=day:
		p.bounty_day = day
		p.bounty_claimed = 0
		p.bounty_base = p.bounty_kinds.duplicate()
		save_profile()
	var rng = RandomNumberGenerator.new()
	rng.seed = day.hash()
	var pool = [0,1,2,3,4,5,6,7]
	var chosen = []
	for i in range(3): chosen.append(pool.pop_at(rng.randi_range(0,pool.size()-1)))
	return chosen

func exp_weapon_switch():
	if int(exp_data().character)==1:
		fps.weapon = 3 if fps.weapon==2 else 2
		fps.cooldown = 0
	else: sim.story_rope = not sim.story_rope

func exp_notify(message: String):
	exp_notice = message
	exp_notice_time = 2.5

func is_exp_play() -> bool:
	return exp_active and mode=="play"

func is_exp_session() -> bool:
	return exp_active

func exp_go_menu(page = "exp_menu"):
	exp_active = false
	exp_boss_live = false
	ng_plus_active = false
	run_active = false
	story_active = false
	mode = page

func exp_start(kind: int):
	if kind==9:
		if int(profile.story_done)!=31:
			exp_notify("Complete the campaign first")
			return
		exp_active = false
		ng_plus_active = true
		story_begin(0,0,true)
		return
	exp_kind = clampi(kind,0,8)
	exp_active = true
	story_active = false
	ng_plus_active = false
	exp_room = 0
	exp_route = "Foundry"
	exp_clock = 0
	exp_room_clock = 0
	exp_wait = 1.5
	exp_result = ""
	exp_secret = false
	exp_boss_live = false
	exp_final_secret = false
	exp_hazard_phase = 0
	exp_secret_found = false
	exp_terminal_used = false
	exp_worker_saved = false
	exp_faction = -1
	exp_event = 45
	exp_event_done = false
	exp_ghost.clear()
	exp_ghost_best.clear()
	if exp_kind==3 and FileAccess.file_exists("user://expedition_ghost.json"):
		var ghost = JSON.parse_string(FileAccess.get_file_as_string("user://expedition_ghost.json"))
		if ghost is Array: exp_ghost_best = ghost
	exp_sample = 0
	exp_p1_down = false
	exp_p2_down = false
	exp_p2_hp = 6
	exp_p2_lock = 0
	exp_p2_attack = 0
	exp_p2_dash = 0
	exp_p2_dash_cooldown = 0
	exp_p2_dash_latch = false
	exp_p2_aim = Vector2.RIGHT
	exp_seed = Time.get_date_string_from_system(true).hash() if exp_kind==2 else int(Time.get_unix_time_from_system()) & 0x7fffffff
	exp_rng.seed = exp_seed
	exp_mod = 1+absi(exp_seed)%3 if exp_kind==2 else 0
	if exp_kind==4: exp_mod = 3 if exp_trial==2 else 0
	sim.start(0,true,false,profile)
	sim.rng.seed = exp_seed
	sim.story_mode = true
	sim.story_rope = true
	sim.story_dash = true
	sim.dash_ready = true
	sim.advanced = true
	sim.story_difficulty = int(profile.story_difficulty)
	var p = exp_data()
	exp_bounties_today()
	sim.move_mult = 1.16 if int(p.character)==1 else 1.0
	if int(p.character)==1: sim.hp = 4; sim.max_hp = 4
	apply_exp_loadout()
	if int(p.character)==1:
		fps.reset()
		fps.weapon = 2
		sim.story_rope = false
	sim.low_gravity = exp_mod==1
	exp_p2 = sim.project_point(sim.player+Vector2(-18,0),6)
	run_active = true
	mode = "play"
	exp_prepare_room()

func exp_testing() -> bool:
	return OS.has_environment("CINDER_TEST") or OS.get_cmdline_user_args().has("--verify-build")

func exp_prepare_room():
	exp_room_clock = 0
	exp_terminal_used = false
	exp_worker_saved = false
	exp_event = 45
	exp_event_done = false
	exp_walls.clear()
	exp_hazards.clear()
	sim.pillars.clear()
	for b in sim.layouts[sim.level]:
		sim.pillars.append(Rect2(b.x,b.y,b.w,b.h))
	if exp_kind==5:
		exp_apply_editor()
	elif exp_kind in [2,4,6,8]:
		for i in range(4 if exp_kind in [6,8] else 2):
			var p = Vector2(exp_rng.randi_range(65,650),exp_rng.randi_range(65,350))
			var wall = Rect2(p.floor(),Vector2(25,25))
			if wall.get_center().distance_to(sim.player)<55: continue
			var valid = true
			for b in sim.pillars:
				if b.grow(15).intersects(wall): valid = false
			if valid:
				sim.pillars.append(wall)
				exp_walls.append(wall)
	if exp_mod==3 or exp_kind==8 or (exp_kind==6 and exp_route=="Foundry"):
		for p in [Vector2(180,125),Vector2(520,280),Vector2(355,95)]:
			exp_hazards.append(sim.project_point(p,12))
	exp_terminal = sim.project_point(Vector2(105,105),8)
	exp_worker = sim.project_point(Vector2(610,320),8)
	exp_trader = sim.project_point(Vector2(105,320),8)
	if exp_kind==0:
		exp_boss.start(sim,exp_room%5)
		exp_boss_live = true
	elif exp_kind==8 and exp_room==3:
		exp_boss.start(sim,4)
		exp_boss.entity.hp *= 1.6
		exp_boss.entity.max_hp = exp_boss.entity.hp
		exp_boss_live = true
	else:
		exp_spawn_wave()

func exp_spawn_wave():
	if exp_kind==4:
		var lineups = [[0,0,1,5],[2,2,4],[0,4,6],[7,7,5,5],[1,2,3]]
		for i in range(lineups[exp_trial].size()):
			var kind = lineups[exp_trial][i]
			var p = sim.project_point(Vector2(360,210)+Vector2.RIGHT.rotated(i*TAU/lineups[exp_trial].size())*95,15)
			sim.spawn_enemy(kind,p,sim.health(kind,2))
			if exp_trial==1: sim.enemies.back().variant = "shield"
			if exp_trial==4: sim.enemies.back().elite = true
		return
	sim.wave = exp_room
	sim.spawn_wave()
	for i in range(sim.enemies.size()):
		var e = sim.enemies[i]
		if exp_kind in [2,4,6,8] and i%3==0:
			e.variant = ["shield","wraith","swarm"][(i+exp_room+exp_trial)%3]
			if e.variant=="swarm": e.kind = 7
			elif e.variant=="shield": e.kind = 2
			else: e.kind = 5
		if exp_mod==2 or (exp_kind==4 and exp_trial==4):
			if i%3==0:
				e.elite = true
				e.hp *= 1.5
				e.max_hp = e.hp

func exp_total_rooms() -> int:
	match exp_kind:
		0: return 5
		1: return 6
		2: return 5
		3: return 5
		4: return 1
		5: return 4
		6: return 5
		7: return 5
		8: return 4
	return 1

func exp_physics(dt: float, input: Vector2, dash: bool, attack: bool, view_aim: Vector2 = Vector2.ZERO):
	exp_clock += dt
	exp_room_clock += dt
	exp_notice_time = maxf(0,exp_notice_time-dt)
	exp_hazard_phase += dt
	if exp_p1_down: input = Vector2.ZERO
	if exp_p1_down: sim.invulnerable = 2
	sim.secondary_target = exp_p2 if exp_kind==7 and not exp_p2_down else Vector2(INF,INF)
	var scout = int(exp_data().character)==1
	if scout and view_aim==Vector2.ZERO: fps.tick(dt,sim)
	sim.tick(dt,input,dash,view_aim)
	if exp_kind==7: exp_coop_tick(dt)
	if attack and not exp_p1_down:
		if scout: fps.fire(sim)
		elif sim.story_rope:
			sim.special(0)
		else: sim.try_melee()
	for p in exp_hazards:
		if fmod(exp_hazard_phase,3.0)<0.7:
			if sim.player.distance_to(p)<20: sim.hurt()
			for i in range(sim.enemies.size()-1,-1,-1):
				var e = sim.enemies[i]
				if e.get("story_boss",false): continue
				if e.pos.distance_to(p)<20:
					e.hp -= dt*12
					if e.hp<=0:
						sim.hazard_kills += 1
						sim.defeat(i,false)
	if exp_has_machinery(): exp_machine_tick(dt)
	exp_event = maxf(0,exp_event-dt)
	if exp_event<=0 and not exp_event_done:
		exp_event_done = true
		exp_mod = 3
		if exp_hazards.is_empty(): exp_hazards.append(sim.project_point(Vector2(360,120),12))
	if exp_boss_live and exp_boss.tick(dt):
		exp_boss_live = false
		exp_record_boss()
		if exp_secret:
			exp_secret = false
			exp_secret_found = true
			sim.earned += 100
			exp_notify("Hidden keeper defeated / +100")
		elif exp_kind==0:
			exp_wait = 1.2
			exp_room += 1
			if exp_room>=exp_total_rooms(): exp_finish(true); return
		elif exp_kind==8 and exp_room==3:
			if exp_secret_found and not exp_final_secret:
				exp_final_secret = true
				exp_boss.start(sim,3)
				exp_boss.entity.hp *= 1.8
				exp_boss.entity.max_hp = exp_boss.entity.hp
				exp_boss_live = true
				exp_notify("The First Keeper awakens")
				return
			exp_finish(true)
			return
	if sim.result=="dead":
		if exp_kind==7 and not exp_p2_down:
			exp_p1_down = true
			sim.result = ""
			exp_notify("Runner down / revive with E")
		else:
			exp_finish(false)
			return
	if exp_kind==3:
		exp_sample += dt
		if exp_sample>=0.15 and exp_ghost.size()<12000:
			exp_sample = 0
			exp_ghost.append([sim.player.x,sim.player.y])
	if exp_boss_live or not sim.enemies.is_empty(): return
	exp_wait -= dt
	if exp_wait>0: return
	if exp_kind==0:
		exp_boss.start(sim,exp_room%5)
		exp_boss_live = true
		exp_wait = 1.2
		return
	if exp_kind==8 and exp_room==3:
		exp_prepare_room()
		return
	exp_room += 1
	if exp_room>=exp_total_rooms():
		exp_finish(true)
		return
	exp_wait = 1.2
	if exp_kind==6:
		exp_routes = [ROUTES[exp_rng.randi_range(0,3)],ROUTES[exp_rng.randi_range(0,3)]]
		if exp_routes[0]==exp_routes[1]: exp_routes[1] = ROUTES[(ROUTES.find(exp_routes[0])+1)%4]
		mode = "exp_branch"
		return
	exp_prepare_room()

func exp_has_machinery() -> bool:
	return exp_kind in [6,8] or (exp_kind==4 and exp_trial==2)

func exp_platform_pos(t: float) -> Vector2:
	return sim.project_point(Vector2(360,210)+Vector2(cos(t*0.8)*85,sin(t*0.8)*55),12)

func exp_machine_tick(dt: float):
	var prev = exp_platform_pos(exp_hazard_phase-dt)
	var next = exp_platform_pos(exp_hazard_phase)
	if sim.player.distance_to(next)<17:
		sim.resolve_motion(sim.player+next-prev,sim.velocity,6,0)
		sim.player = sim.resolved_pos
	var center_pos = Vector2(360,210)
	var tip = center_pos+Vector2.RIGHT.rotated(exp_hazard_phase*0.9)*65
	var closest = Geometry2D.get_closest_point_to_segment(sim.player,center_pos,tip)
	if sim.player.distance_to(closest)<9: sim.hurt()
	for i in range(sim.enemies.size()-1,-1,-1):
		var e = sim.enemies[i]
		if e.get("story_boss",false): continue
		closest = Geometry2D.get_closest_point_to_segment(e.pos,center_pos,tip)
		if e.pos.distance_to(closest)<12:
			e.hp -= 14*dt
			if e.hp<=0:
				sim.hazard_kills += 1
				sim.defeat(i,false)

func exp_coop_tick(dt: float):
	exp_p2_lock = maxf(0,exp_p2_lock-dt)
	exp_p2_attack = maxf(0,exp_p2_attack-dt)
	exp_p2_dash = maxf(0,exp_p2_dash-dt)
	exp_p2_dash_cooldown = maxf(0,exp_p2_dash_cooldown-dt)
	var keys = Vector2(float(Input.is_physical_key_pressed(KEY_RIGHT))-float(Input.is_physical_key_pressed(KEY_LEFT)),
		float(Input.is_physical_key_pressed(KEY_DOWN))-float(Input.is_physical_key_pressed(KEY_UP)))
	var dash_key = Input.is_physical_key_pressed(KEY_PERIOD)
	if dash_key and not exp_p2_dash_latch and exp_p2_dash_cooldown<=0 and not exp_p2_down:
		exp_p2_dash = 0.22
		exp_p2_dash_cooldown = 1.5
	exp_p2_dash_latch = dash_key
	if (keys.length_squared()>0 or exp_p2_dash>0) and not exp_p2_down:
		if keys.length_squared()>0 and exp_p2_dash<=0: exp_p2_aim = keys.normalized()
		exp_p2 = sim.project_point(exp_p2+exp_p2_aim*(380 if exp_p2_dash>0 else 145)*dt,6)
		var delta = exp_p2-sim.player
		if delta.length()>175: exp_p2 = sim.project_point(sim.player+delta.limit_length(175),6)
	if not exp_p2_down:
		for e in sim.enemies:
			if exp_p2.distance_to(e.pos)<15 and exp_p2_lock<=0 and exp_p2_dash<=0:
				exp_p2_hp -= 1
				exp_p2_lock = 1.2
		for i in range(sim.bolts.size()-1,-1,-1):
			var b = sim.bolts[i]
			if b.pos.distance_to(exp_p2)<9 and not b.get("friendly",false):
				if exp_p2_lock<=0 and exp_p2_dash<=0:
					exp_p2_hp -= 1
					exp_p2_lock = 1.2
				sim.bolts.remove_at(i)
		if Input.is_physical_key_pressed(KEY_SLASH) and exp_p2_attack<=0:
			exp_p2_attack = 0.4
			for i in range(sim.enemies.size()-1,-1,-1):
				var e = sim.enemies[i]
				var d: Vector2 = e.pos-exp_p2
				if d.length()<30 and (d.length()<1 or d.normalized().dot(exp_p2_aim)>0.2):
					if e.get("story_boss",false) and not e.vulnerable: continue
					e.hp -= sim.damage_amount(e,3)
					sim.burst(e.pos,ACCENT,6,55)
					if e.hp<=0 and not e.get("story_boss",false): sim.defeat(i,false)
		if exp_p2_hp<=0:
			exp_p2_down = true
			if exp_p1_down: exp_finish(false)
			else: exp_notify("Scout down / approach and press E")

func exp_record_boss():
	var p = exp_data()
	p.bosses = int(p.bosses)+1

func record_ng_complete():
	var p = exp_data()
	p.ng = true
	p.achievements = int(p.achievements)|(1<<9)
	save_profile()

func exp_special(kind: int):
	if not sim.advanced: return
	if kind==3:
		if sim.parry(): sound.play_fx("melee")
		return
	if story_active and not story_has_rope(): return
	if exp_active and not (int(exp_data().skills)&(1<<(kind+3))):
		exp_notify("Unlock this move in Skills")
		return
	if sim.special(kind): sound.play_fx("melee")

func exp_interact():
	if exp_kind==7 and exp_p1_down and exp_p2.distance_to(sim.player)<28:
		exp_p1_down = false
		sim.hp = 3
		sim.invulnerable = 2
		return
	if exp_kind==7 and exp_p2_down and exp_p2.distance_to(sim.player)<28:
		exp_p2_down = false
		exp_p2_hp = 3
		exp_p2_lock = 2
		return
	if not exp_terminal_used and sim.player.distance_to(exp_terminal)<24:
		mode = "exp_terminal"
	elif not exp_worker_saved and sim.player.distance_to(exp_worker)<24:
		exp_worker_saved = true
		exp_data().quests = int(exp_data().quests)+1
		sim.earned += 60
		exp_notify("Worker rescued / +60 cinders")
	elif exp_kind in [6,8] and sim.player.distance_to(exp_trader)<24:
		mode = "exp_relics"
	elif not exp_secret_found and not exp_boss_live and sim.player.distance_to(Vector2(620,65))<22:
		exp_secret = true
		exp_secret_found = true
		exp_boss.start(sim,2)
		exp_boss_live = true
		exp_notify("Hidden keeper awakened")

func exp_finish(won: bool):
	if not exp_active: return
	exp_result = "COMPLETE" if won else "RUN ENDED"
	var p = exp_data()
	p.kills = int(p.kills)+sim.kills
	p.dodges = int(p.dodges)+sim.perfect_dodges
	p.parries = int(p.parries)+sim.parries
	p.rebounds = int(p.rebounds)+sim.wall_rebounds
	p.mastery = int(p.mastery)+sim.kills
	for i in range(3): p.weapon_mastery[i] = int(p.weapon_mastery[i])+sim.weapon_kills[i]
	for i in range(8):
		p.bounty_kinds[i] = int(p.bounty_kinds[i])+sim.kill_kinds[i]
	p.best_wave = maxi(int(p.best_wave),exp_room)
	p.points = int(p.points)+maxi(1,sim.kills/8)+(2 if won else 0)
	if exp_secret_found: p.secrets = int(p.secrets)+1
	if won: p.wins = int(p.wins)+1
	if exp_kind==3 and won and (float(p.best_speed)<=0 or exp_clock<float(p.best_speed)):
		p.best_speed = exp_clock
		if not exp_testing():
			var file = FileAccess.open("user://expedition_ghost.json",FileAccess.WRITE)
			if file: file.store_string(JSON.stringify(exp_ghost))
	if exp_kind==4 and won:
		var medal = 4 if exp_clock<25 else 3 if exp_clock<40 else 2 if exp_clock<65 else 1
		p.medals[exp_trial] = maxi(int(p.medals[exp_trial]),medal)
	profile.cinders += sim.earned+(100 if won else 0)
	var conditions = [int(p.wins)>0,int(p.kills)>=10,int(p.kills)>=100,int(p.bosses)>=1,
		int(p.bosses)>=5,int(p.dodges)>=1,int(p.parries)>=5,int(p.rebounds)>=1,
		int(p.secrets)>=1,bool(p.ng)]
	for i in range(conditions.size()):
		if conditions[i]: p.achievements = int(p.achievements) | (1<<i)
	save_profile()
	exp_active = false
	mode = "exp_results"

func exp_apply_editor():
	for key in exp_editor_cells:
		var cell = Vector2i(int(str(key).split(",")[0]),int(str(key).split(",")[1]))
		var p = Vector2(cell.x*60+5,cell.y*60+5)
		if exp_editor_cells[key]==1:
			var wall = Rect2(p,Vector2(50,50))
			if wall.grow(12).has_point(sim.player): continue
			sim.pillars.append(wall)
			exp_walls.append(wall)
		elif exp_editor_cells[key]==2: exp_hazards.append(p+Vector2(25,25))

func exp_editor_click(p: Vector2) -> bool:
	if mode!="exp_editor" or not EDIT_RECT.has_point(p): return false
	var x = clampi(int((p.x-EDIT_RECT.position.x)/EDIT_RECT.size.x*12),0,11)
	var y = clampi(int((p.y-EDIT_RECT.position.y)/EDIT_RECT.size.y*7),0,6)
	if x in [0,11] or y in [0,6]: return true
	var key = "%d,%d" % [x,y]
	if exp_editor_tool==0: exp_editor_cells.erase(key)
	elif exp_editor_cells.get(key,0)==exp_editor_tool: exp_editor_cells.erase(key)
	else: exp_editor_cells[key] = exp_editor_tool
	return true

func exp_editor_save():
	if exp_testing(): return
	var f = FileAccess.open("user://custom_arena.json",FileAccess.WRITE)
	if f: f.store_string(JSON.stringify(exp_editor_cells))

func exp_validate_cells(data) -> Dictionary:
	var clean = {}
	if not data is Dictionary: return clean
	for key in data:
		var parts = str(key).split(",")
		if parts.size()!=2 or not parts[0].is_valid_int() or not parts[1].is_valid_int(): continue
		var x = int(parts[0])
		var y = int(parts[1])
		var value = int(data[key])
		if x>0 and x<11 and y>0 and y<6 and value in [1,2]:
			clean["%d,%d" % [x,y]] = value
	return clean

func exp_editor_load():
	if FileAccess.file_exists("user://custom_arena.json"):
		exp_editor_cells = exp_validate_cells(JSON.parse_string(FileAccess.get_file_as_string("user://custom_arena.json")))

func exp_file_dialog_open(saving: bool):
	if is_instance_valid(exp_file_dialog): return
	exp_file_dialog = FileDialog.new()
	exp_file_dialog.access = FileDialog.ACCESS_FILESYSTEM
	exp_file_dialog.file_mode = FileDialog.FILE_MODE_SAVE_FILE if saving else FileDialog.FILE_MODE_OPEN_FILE
	exp_file_dialog.add_filter("*.json","Arena JSON")
	exp_file_dialog.title = "Export arena" if saving else "Import arena"
	add_child(exp_file_dialog)
	exp_file_dialog.file_selected.connect(exp_file_selected.bind(saving))
	exp_file_dialog.canceled.connect(exp_file_closed)
	exp_file_dialog.popup_centered_ratio(0.7)

func exp_file_selected(path: String, saving: bool):
	if saving:
		var f = FileAccess.open(path,FileAccess.WRITE)
		if f: f.store_string(JSON.stringify(exp_editor_cells))
	elif FileAccess.file_exists(path):
		exp_editor_cells = exp_validate_cells(JSON.parse_string(FileAccess.get_file_as_string(path)))
		exp_editor_save()
	exp_file_closed()

func exp_file_closed():
	if is_instance_valid(exp_file_dialog): exp_file_dialog.queue_free()
	exp_file_dialog = null

func exp_action(id: String):
	var parts = id.split(":")
	var n = int(parts[1]) if parts.size()>1 else 0
	var p = exp_data()
	match parts[0]:
		"exp_menu": exp_go_menu()
		"exp_modes": exp_page = 0; mode = "exp_modes"
		"exp_page": exp_page = clampi(n,0,1)
		"exp_select":
			exp_kind = clampi(n,0,9)
			if exp_kind==4: mode = "exp_trials"
			elif exp_kind==5: exp_editor_load(); mode = "exp_custom"
			elif exp_kind==8: mode = "exp_lore"
			else: exp_start(exp_kind)
		"exp_trial": exp_trial = clampi(n,0,4); exp_start(4)
		"exp_custom": exp_start(5)
		"exp_custom_menu": mode = "exp_custom"
		"exp_ashen": exp_start(8)
		"exp_editor": exp_editor_load(); mode = "exp_editor"
		"exp_tool": exp_editor_tool = clampi(n,0,2)
		"exp_save": exp_editor_save(); exp_notify("Arena saved")
		"exp_export": exp_file_dialog_open(true)
		"exp_import": exp_file_dialog_open(false)
		"exp_branch":
			exp_route = exp_routes[clampi(n,0,1)]
			if exp_route=="Cache": sim.earned += 75
			mode = "play"
			exp_prepare_room()
			if exp_route=="Elite":
				for e in sim.enemies: e.elite = true; e.hp *= 1.3; e.max_hp = e.hp
			elif exp_route=="Vault":
				for e in sim.enemies: e.variant = "wraith"
		"exp_skills": mode = "exp_skills"
		"exp_skill":
			if int(p.points)>0 and not (int(p.skills)&(1<<n)):
				p.points = int(p.points)-1
				p.skills = int(p.skills)|(1<<n)
				save_profile()
		"exp_relics": mode = "exp_relics"
		"exp_relic":
			if not (int(p.relic_owned)&(1<<n)):
				if profile.cinders<RELIC_COSTS[n]: return
				profile.cinders -= RELIC_COSTS[n]
				p.relic_owned = int(p.relic_owned)|(1<<n)
			p.relic = n
			save_profile()
		"exp_characters": mode = "exp_characters"
		"exp_character": p.character = clampi(n,0,1); save_profile()
		"exp_stats": mode = "exp_stats"
		"exp_achievements": mode = "exp_achievements"
		"exp_bounties": exp_bounties_today(); mode = "exp_bounties"
		"exp_flail": mode = "exp_flail"
		"exp_flail_mod": p.flail_mod = clampi(n,0,3); save_profile()
		"exp_claim":
			if not n in exp_bounties_today(): return
			var count = int(p.bounty_kinds[n])-int(p.bounty_base[n])
			if count>=5 and not (int(p.bounty_claimed)&(1<<n)):
				p.bounty_claimed = int(p.bounty_claimed)|(1<<n)
				profile.cinders += 100
				save_profile()
		"exp_code":
			if n==absi(exp_seed)%3: mode = "exp_faction"
			else:
				exp_event = maxf(0,exp_event-10)
				exp_notify("Incorrect relay code")
		"exp_terminal":
			exp_terminal_used = true
			exp_faction = n
			sim.earned += 25
			if n==0: sim.damage_mult *= 1.1
			else: sim.move_mult *= 1.1
			mode = "play"
			exp_notify("Faction relay restored")
		"exp_trade": mode = "exp_relics"
		"exp_resume": mode = "play"
		"exp_exit":
			if exp_active: exp_finish(false)
			exp_go_menu()
		"exp_retry": exp_start(exp_kind)
		"exp_lore": mode = "exp_lore"
		"exp_back_play": mode = "play"
		"exp_title": exp_go_menu("title")
