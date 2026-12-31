extends Node
## Save data, options, the current descent, derived stats and the lying (delirium) model.
signal toast(title: String, text: String, col: Color)
signal changed
const PATH := "user://save.json"; const OPT := "user://options.json"
var save := {}
var opt := {"quality": 2, "scale": .67, "fov": 92., "sens": 1., "master": .9, "music": .7, "voice": 1., "sfx": .9, "shake": 1., "flash": true, "distort": 1., "grain": 1., "subs": true, "difficulty": 1, "particles": 1., "invert": false, "vsync": true, "keys": {}, "bright": 1.}
var run := {}; var player: Player; var main; var demo := false
const DIFF := [{"n": "Convalescent", "hp": .75, "dmg": .6, "loot": .9}, {"n": "Committed", "hp": 1., "dmg": 1., "loot": 1.}, {"n": "Incurable", "hp": 1.35, "dmg": 1.5, "loot": 1.35}]
const KEYS := {"fwd": KEY_W, "back": KEY_S, "left": KEY_A, "right": KEY_D, "jump": KEY_SPACE, "dash": KEY_SHIFT, "slide": KEY_CTRL, "reload": KEY_R, "use": KEY_E, "melee": KEY_V, "phial": KEY_Q, "lamp": KEY_F, "grenade": KEY_G, "journal": KEY_J, "w1": KEY_1, "w2": KEY_2, "w3": KEY_3, "perf": KEY_F3}
const KEYNAME := {"fwd": "Forward", "back": "Back", "left": "Left", "right": "Right", "jump": "Jump", "dash": "Dash", "slide": "Slide", "reload": "Reload", "use": "Use / Last Rites", "melee": "Bone saw", "phial": "Laudanum phial", "lamp": "Lamp", "grenade": "Grenade", "journal": "Journal", "w1": "Weapon 1", "w2": "Weapon 2", "w3": "Weapon 3", "perf": "Frame timing"}

func _enter_tree() -> void:
	process_mode = PROCESS_MODE_ALWAYS; load_all(); bind()
func fresh() -> Dictionary: return {"v": 1, "tutorial": false, "bank": {"scruple": 0}, "build": {"armoury": 1, "dispensary": 1, "kennel": 0, "records": 0, "chapel": 0, "boiler": 0}, "weapons": ["pistol", "rifle", "absolution"], "temper": {}, "load": ["pistol", "absolution"], "gear": [], "worn": {}, "beast": "", "beasts": [], "soul": "", "souls": [], "lore": [], "fixed": [], "stats": {}, "cases": [], "heard": {}, "anchor": [1], "penance": [], "runs": 0, "beaten": 0}
func load_all() -> void:
	save = fresh()
	if FileAccess.file_exists(PATH):
		var d = JSON.parse_string(FileAccess.get_file_as_string(PATH))
		if d is Dictionary: save.merge(d, true)
	if FileAccess.file_exists(OPT):
		var d = JSON.parse_string(FileAccess.get_file_as_string(OPT))
		if d is Dictionary: opt.merge(d, true)
	opt.quality = clampi(int(opt.quality), 0, 3); opt.difficulty = clampi(int(opt.difficulty), 0, 2)   # JSON numbers come back as floats
func store() -> void:
	if demo: return
	var f := FileAccess.open(PATH + ".tmp", FileAccess.WRITE); f.store_string(JSON.stringify(save, " ")); f.close(); DirAccess.rename_absolute(PATH + ".tmp", PATH)
func store_opt() -> void: var f := FileAccess.open(OPT, FileAccess.WRITE); f.store_string(JSON.stringify(opt, " ")); f.close()
func bind() -> void:
	for k in KEYS:
		if not InputMap.has_action(k): InputMap.add_action(k)
		InputMap.action_erase_events(k); var e := InputEventKey.new(); e.physical_keycode = int(opt.keys.get(k, KEYS[k])) as Key; InputMap.action_add_event(k, e)
	for p in [["fire", MOUSE_BUTTON_LEFT], ["aim", MOUSE_BUTTON_RIGHT], ["next", MOUSE_BUTTON_WHEEL_DOWN], ["prev", MOUSE_BUTTON_WHEEL_UP]]:
		if not InputMap.has_action(p[0]): InputMap.add_action(p[0]); var e := InputEventMouseButton.new(); e.button_index = p[1]; InputMap.action_add_event(p[0], e)
func key(a: String) -> String: return OS.get_keycode_string(DisplayServer.keyboard_get_keycode_from_physical(int(opt.keys.get(a, KEYS[a])) as Key) if DisplayServer.get_name() != "headless" else int(opt.keys.get(a, KEYS[a])) as Key).to_upper()

# ---- economy
func tier(b: String) -> int: return int(save.build.get(b, 0))
func has(c: Dictionary) -> bool:
	for k in c:
		if int(save.bank.get(k, 0)) < c[k]: return false
	return true
func pay(c: Dictionary) -> bool:
	if not has(c): return false
	for k in c: save.bank[k] = int(save.bank.get(k, 0)) - c[k]
	store(); changed.emit(); return true
func stat(k: String, n := 1, maxi_ := false) -> void:
	save.stats[k] = maxi(int(save.stats.get(k, 0)), n) if maxi_ else int(save.stats.get(k, 0)) + n
	for c in Data.CASES:
		var d: Array = Data.CASES[c]
		if d[2] == k and not (c in save.cases) and int(save.stats[k]) >= d[3]: save.cases.append(c); bank("scruple", d[4]); toast.emit("Case closed: " + d[0], "%d scruples" % d[4], Color(.86, .7, .34)); Sfx.ui("gong")
func bank(k: String, n: int) -> void: save.bank[k] = int(save.bank.get(k, 0)) + n; changed.emit()
func find_lore(id := "") -> String:
	if id == "":
		var left := Data.LORE.keys().filter(func(x): return not (x in save.lore))
		if left.is_empty(): return ""
		id = left[randi() % mini(5, left.size())]
	if not (id in save.lore): save.lore.append(id); stat("lore", save.lore.size(), true); store()
	return id
func can_fix(j: String) -> bool: return not (j in save.fixed) and Data.JOURNAL[j][3].all(func(x): return x in save.lore)

# ---- the descent
func begin() -> void:
	save.runs += 1; run = {"depth": 0, "aff": {}, "grain": 0, "haul": {}, "delirium": 0., "phials": tier("dispensary"), "kills": 0, "cheat": int(worn("cheat")), "time": 0., "hit": false, "nades": 2, "soul": save.soul, "beast": save.beast, "seen": [], "reroll": 0}
	if "lies" in save.penance: run.delirium = 2.
	for i in (0 if tier("chapel") < 1 else 1 if tier("chapel") < 3 else 2): add_aff(roll(1, 1 if i == 1 else 0)[0])
	store()
func aff(k: String) -> int: return int(run.get("aff", {}).get(k, 0))
func add_aff(k: String) -> void:
	run.aff[k] = aff(k) + 1; var n := 0
	for x in run.aff.values(): n += x
	stat("maxaff", n, true)
	if k == "resurrect": run.cheat += 1
	if is_instance_valid(player):
		if k == "vigil": player.hp += 20
		player.refresh()
	changed.emit()
func roll(n: int, min_r := 0) -> Array:
	var pool := []
	for k in Data.AFFLICTIONS:
		var a: Array = Data.AFFLICTIONS[k]
		if aff(k) < a[3] and a[2] >= min_r and not (k == "kennel" and run.get("beast", "") == ""):
			for i in [10, 5, 2][a[2]] + (3 if aff("blind") and a[2] else 0): pool.append(k)
	var o := []
	while o.size() < n and pool.size(): var k = pool.pick_random(); o.append(k); pool = pool.filter(func(x): return x != k)
	return o
func haul(k: String, n := 1) -> void:
	run.haul[k] = int(run.haul.get(k, 0)) + n; changed.emit()
func pen() -> float:
	var s := 1.
	for p in save.penance: s += Data.PENANCES[p][2]
	return s
func finish(won: bool) -> Dictionary:
	var keep := 1. if won else (.6 if tier("chapel") >= 2 else .4); var got := {}; run.haul["scruple"] = int(run.haul.get("scruple", 0)) + int(run.grain * .22)
	for k in run.haul: var n := ceili(run.haul[k] * keep * (pen() * DIFF[opt.difficulty].loot if k == "scruple" else 1.)); got[k] = n; bank(k, n)
	if won: save.beaten = maxi(save.beaten, 1)
	else: stat("deaths")
	store(); return got
func worn(k: String) -> float:
	var s := 0.
	for g in save.worn.values(): s += Data.GEAR[g][4].get(k, 0.) if g in Data.GEAR else 0.
	return s
func dmg_mul(type: String) -> float:
	var m := 1. + worn("dmg") + .45 * aff("septic")
	if type in ["Phosphorus", "Galvanic"] and tier("boiler") >= 3: m += .2
	return m
func delirious(n: float) -> void:
	if run.is_empty(): return
	var m := 1. - .3 * aff("candour") - (.2 if tier("boiler") >= 2 else 0.) - (.25 if run.soul == "leocadia" else 0.)
	run.delirium = clampf(run.delirium + (n * maxf(.2, m) if n > 0 else n), 2. if aff("hysteria") or "lies" in save.penance else 0., 4.)
func lie(level: int) -> bool: return not run.is_empty() and run.delirium >= level
