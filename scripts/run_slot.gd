extends RefCounted

# All simulation script variables except immutable arena data, navigation and
# the RNG object. The argument to bytes_to_var never allows object decoding.
const SKIP = ["layouts","pillars","tactics","rng"]
const FORMAT = 1

static func fields(sim):
	var keys = []
	for property in sim.get_property_list():
		if property.usage & PROPERTY_USAGE_SCRIPT_VARIABLE and property.name not in SKIP:
			keys.append(String(property.name))
	return keys

static func pack_run(sim,offers):
	var state = {}
	for key in fields(sim): state[key] = sim.get(key)
	return Marshalls.raw_to_base64(var_to_bytes({"v":FORMAT,"state":state,
		"offers":offers,"seed":sim.rng.seed,"cursor":sim.rng.state}))

static func decode(encoded,sim):
	if encoded is not String or encoded.is_empty() or encoded.length()>4000000: return {}
	var raw = Marshalls.base64_to_raw(encoded)
	if raw.size()<16: return {}
	var data = bytes_to_var(raw)
	if data is not Dictionary or data.get("v")!=FORMAT: return {}
	var s = data.get("state")
	if s is not Dictionary or data.get("cursor") is not int or data.get("seed") is not int: return {}
	for key in fields(sim):
		if not s.has(key): return {}
		var a = typeof(s[key])
		var b = typeof(sim.get(key))
		if a!=b and not (a in [TYPE_INT,TYPE_FLOAT] and b in [TYPE_INT,TYPE_FLOAT]): return {}
	if s.practice or s.result!="" or s.hp<=0 or s.level<0 or s.level>=sim.layouts.size(): return {}
	if s.rope.size()!=sim.LINKS+1 or s.old.size()!=s.rope.size(): return {}
	if s.perks.size()!=sim.perks.size() or data.get("offers") is not Array: return {}
	if s.draft_due and data.offers.size()!=3: return {}
	for index in data.offers:
		if index is not int or index<0 or index>=s.perks.size(): return {}
	for key in ["stone_equipped","rope_equipped"]:
		var id = s.profile.get(key,-1)
		if id is not int or id<0 or id>=sim.STONE.size(): return {}
	for e in s.enemies:
		if e is not Dictionary or e.get("kind",-1)<0 or e.kind>=sim.RADII.size(): return {}
	return data

static func restore(sim,data):
	var state = data.state
	sim.start(state.level,state.profile)
	for key in fields(sim): sim.set(key,state[key])
	sim.rng.seed = data.seed
	sim.rng.state = data.cursor

static func write(path,profile,slot):
	# Commit wallet and checkpoint together. On failure leave the previous file intact.
	var data = profile.duplicate()
	if slot!="": data.saved_run = slot
	var f = FileAccess.open(path+".tmp",FileAccess.WRITE)
	if not f: return false
	f.store_string(JSON.stringify(data))
	f.flush()
	var ok = f.get_error()==OK
	f.close()
	if not ok: return false
	return DirAccess.rename_absolute(path+".tmp",path)==OK
