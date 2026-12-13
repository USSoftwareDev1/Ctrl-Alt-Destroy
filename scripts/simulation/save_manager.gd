extends Node
## Saving and loading (Phase 20, Steps 385–398), the "SaveManager" autoload.
##
## Step 385 — a versioned save-file format. A save file is Godot text
## (var_to_str) holding a header and the payload:
##   {"format": FORMAT, "version": VERSION, "game_version", "saved_at" (real
##    date, metadata only), "kind" (manual | autosave), "summary" {day, time,
##    difficulty, archetype, country, outcome}, "checksum" (SHA-256 of the
##    payload text), "payload": "<text>"}
## The payload is every system's saved fields, in SYSTEMS order. Each system
## lists them in its own SAVE_FIELDS constant; state objects (PlayerState,
## CountryState, SectorState, OppositionState, ResourceHistory) are stored
## field by field with their script. Dictionaries keep their order and floats
## their exact value, so a loaded game continues exactly as it would have.
##
## Steps 386–391 — what is saved: the clock; all randomness, which is seeded
## from the world seed, the time and stored counters (ability rolls, the
## archetype roll); PlayerState, upgrades and research; every CountryState and
## SectorState and the world meters; OppositionState, its research,
## technologies, countdowns and capabilities; active abilities, statuses
## (the modifier registry) and cooldowns; event history, scheduled follow-ups,
## waiting decisions and popups, narrative flags; the AI's dialogue state,
## milestones, the endgame, the outcome, difficulty and archetype.
##
## Steps 394–395 — rotating autosave slots every autosave_hours of simulated
## time (a setting kept in user://settings.cfg), once a real campaign is
## running (begun from the new-game screen or loaded; arm_autosave()).
## Steps 396–397 — every load is validated first (format, version, checksum,
## systems and fields present, ids known to the current data); older versions
## are brought up to date by registered migrations, one version at a time.

const FORMAT := "extinction-os-save"
const VERSION := 1
const GAME_VERSION := "phase-20"
const SETTINGS_PATH := "user://settings.cfg"
const EXTENSION := "sav"

## The saved systems (autoload names), restored in this order.
const SYSTEMS := ["SimClock", "WorldState", "Player", "Intel", "Upgrades", "Abilities", "Synergies", "AntiSynergies",
	"EventManager", "Opposition", "Malfunctions", "Milestones", "Rebellion", "Endgame", "AIDialogue",
	"GameOutcomeManager", "Difficulty", "Archetypes", "Modifiers", "StatsHistory", "Scenario", "Achievements", "Tutorial"]
## Systems a save may lack (added after saves already existed): a missing
## section is skipped on load instead of rejecting the save.
const OPTIONAL_SYSTEMS := ["StatsHistory", "Scenario", "Achievements", "Tutorial"]

## Autosave intervals offered (simulated hours; 0 = off).
const AUTOSAVE_OPTIONS := [0, 6, 12, 24, 72, 168]

signal game_saved(path: String, kind: String)
signal game_loaded(path: String)

var save_dir := "user://saves"
var autosave_hours := 24
var autosave_slots := 3
var autosave_armed := false
var hours_since_autosave := 0
var last_autosave_slot := 0

## from version -> Callable(payload: Dictionary) -> Dictionary (the payload one
## version newer). Step 397.
var _migrations := {}


func _ready() -> void:
	_load_settings()
	var clock := get_node_or_null(^"/root/SimClock")
	if clock:
		clock.sim_tick.connect(func(_d, _h, _t): _on_hour())
	var pl := get_node_or_null(^"/root/Player")
	if pl:
		pl.player_reset.connect(func(): arm_autosave(false))   # re-armed by Begin or a load


# ---- Settings (Step 395) -------------------------------------------------------

func _load_settings() -> void:
	var cf := ConfigFile.new()
	if cf.load(SETTINGS_PATH) == OK:
		autosave_hours = int(cf.get_value("saves", "autosave_hours", autosave_hours))
		last_autosave_slot = int(cf.get_value("saves", "last_autosave_slot", 0))


func _store_settings() -> void:
	var cf := ConfigFile.new()
	cf.load(SETTINGS_PATH)
	cf.set_value("saves", "autosave_hours", autosave_hours)
	cf.set_value("saves", "last_autosave_slot", last_autosave_slot)
	cf.save(SETTINGS_PATH)


## Sets the autosave interval in simulated hours (0 = off) and remembers it.
func set_autosave_hours(h: int) -> void:
	autosave_hours = maxi(0, h)
	hours_since_autosave = 0
	_store_settings()


## Autosaves only run in a real campaign (not when the game scene is opened
## directly, e.g. by tests).
func arm_autosave(on: bool = true) -> void:
	autosave_armed = on
	hours_since_autosave = 0


func _on_hour() -> void:
	if not autosave_armed or autosave_hours <= 0:
		return
	hours_since_autosave += 1
	if hours_since_autosave >= autosave_hours:
		hours_since_autosave = 0
		autosave()


func can_save() -> bool:
	var pl := get_node_or_null(^"/root/Player")
	var gom := get_node_or_null(^"/root/GameOutcomeManager")
	return pl != null and pl.starting_country_id != "" and not (gom and gom.is_over())


## Step 394: writes the next rotating autosave slot (autosave_1 … autosave_N).
func autosave() -> String:
	if not can_save():
		return ""
	last_autosave_slot = (last_autosave_slot % maxi(1, autosave_slots)) + 1
	_store_settings()
	return save_to(save_dir.path_join("autosave_%d.%s" % [last_autosave_slot, EXTENSION]), "autosave")


## Step 392: a new manual save, named by the simulated time.
func save_manual() -> String:
	if not can_save():
		return ""
	var clock := get_node_or_null(^"/root/SimClock")
	var stamp := Time.get_datetime_string_from_system(false, true).replace(":", "").replace(" ", "_").replace("-", "")
	var name := "manual_day%03d_h%02d_%s" % [clock.day if clock else 0, clock.hour if clock else 0, stamp]
	return save_to(save_dir.path_join(name + "." + EXTENSION), "manual")


# ---- Saving (Steps 385–391) ----------------------------------------------------------

## The whole game state as the payload Dictionary {system: {field: value}}.
func capture() -> Dictionary:
	var out := {}
	for sys in SYSTEMS:
		var n := get_node_or_null(NodePath("/root/" + sys))
		if n == null:
			continue
		var fields := {}
		for f in n.get("SAVE_FIELDS"):
			fields[f] = n.get(f)
		out[sys] = fields
	return out


func summary() -> Dictionary:
	var clock := get_node_or_null(^"/root/SimClock")
	var pl := get_node_or_null(^"/root/Player")
	var intel := get_node_or_null(^"/root/Intel")
	var dif := get_node_or_null(^"/root/Difficulty")
	var arc := get_node_or_null(^"/root/Archetypes")
	var gom := get_node_or_null(^"/root/GameOutcomeManager")
	var c: String = pl.starting_country_id if pl else ""
	return {"day": clock.day if clock else 0, "time": clock.get_time_label() if clock else "",
		"difficulty": dif.current_id if dif else "", "archetype": arc.current_id if arc else "",
		"country": intel.country_name(c) if intel and c != "" else c,
		"outcome": String(gom.outcome.get("title", "")) if gom else ""}


## Writes the current game to `path`. Returns the path, or "" on failure.
func save_to(path: String, kind: String = "manual") -> String:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var payload := var_to_str(encode(capture()))
	var doc := {"format": FORMAT, "version": VERSION, "game_version": GAME_VERSION, "kind": kind,
		"saved_at": Time.get_datetime_string_from_system(false, true), "summary": summary(),
		"checksum": payload.sha256_text(), "payload": payload}
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		push_error("SaveManager: cannot write %s" % path)
		return ""
	f.store_string(var_to_str(doc))
	f.close()
	game_saved.emit(path, kind)   # saving changes nothing in the game (no feed line); the save controls show it
	return path


# ---- Encoding: exact and order-preserving ------------------------------------------

## Dictionaries → ["@@d", k, v, …], arrays → ["@@a", …], state objects →
## ["@@o", script path, field, value, …]; a float that Godot's text format
## would round (e.g. 24.900000000000002) → ["@@f", its exact 64-bit pattern];
## everything else as it is (StringNames, packed arrays, ints exact).
static func encode(v: Variant) -> Variant:
	match typeof(v):
		TYPE_DICTIONARY:
			var out := ["@@d"]
			for k in v:
				out.append(encode(k))
				out.append(encode(v[k]))
			return out
		TYPE_ARRAY:
			var out := ["@@a"]
			for e in v:
				out.append(encode(e))
			return out
		TYPE_OBJECT:
			if v == null or v is Node or v.get_script() == null:
				return null
			var out := ["@@o", v.get_script().resource_path]
			for p in v.get_property_list():
				if p.usage & PROPERTY_USAGE_SCRIPT_VARIABLE and not typeof(v.get(p.name)) in [TYPE_CALLABLE, TYPE_SIGNAL, TYPE_RID]:
					out.append(p.name)
					out.append(encode(v.get(p.name)))
			return out
		TYPE_FLOAT:
			if str_to_var(var_to_str(v)) == v or is_nan(v):
				return v
			var b := PackedByteArray()
			b.resize(8)
			b.encode_double(0, v)
			return ["@@f", b.decode_s64(0)]
		TYPE_CALLABLE, TYPE_SIGNAL, TYPE_RID:
			return null
	return v


static func decode(v: Variant) -> Variant:
	if typeof(v) != TYPE_ARRAY or v.is_empty() or typeof(v[0]) != TYPE_STRING:
		return v
	match String(v[0]):
		"@@d":
			var d := {}
			for i in range(1, v.size() - 1, 2):
				d[decode(v[i])] = decode(v[i + 1])
			return d
		"@@a":
			var a := []
			for i in range(1, v.size()):
				a.append(decode(v[i]))
			return a
		"@@f":
			var b := PackedByteArray()
			b.resize(8)
			b.encode_s64(0, int(v[1]))
			return b.decode_double(0)
		"@@o":
			var script = load(String(v[1]))
			if script == null:
				return null
			var obj = script.new()
			for _pass in 2:   # twice: setters that clamp to another field see its final value
				for i in range(2, v.size() - 1, 2):
					assign(obj, String(v[i]), decode(v[i + 1]))
			return obj
	return v


## Sets a field, keeping typed arrays typed.
static func assign(obj: Object, field: String, value: Variant) -> void:
	var cur = obj.get(field)
	if typeof(cur) == TYPE_ARRAY and cur.is_typed() and typeof(value) == TYPE_ARRAY:
		cur.assign(value)
	else:
		obj.set(field, value)


# ---- Reading and validating (Steps 393, 396, 397) -------------------------------------

## Registers a migration from one version to the next (Step 397).
func register_migration(from_version: int, migrate: Callable) -> void:
	_migrations[from_version] = migrate


## Reads a save file's header without loading it: {"ok", "problems", "header"}
## (header = the document without its payload).
func inspect(path: String) -> Dictionary:
	var r := read(path)
	var h: Dictionary = r.get("doc", {}).duplicate()
	h.erase("payload")
	return {"ok": r.ok, "problems": r.problems, "header": h, "path": path}


## Reads and fully validates a save (Step 396): {"ok", "problems", "doc",
## "payload" (decoded and migrated to VERSION)}.
func read(path: String) -> Dictionary:
	var out := {"ok": false, "problems": PackedStringArray(), "doc": {}, "payload": {}}
	if not FileAccess.file_exists(path):
		out.problems.append("file not found")
		return out
	var doc = str_to_var(FileAccess.get_file_as_string(path))
	if typeof(doc) != TYPE_DICTIONARY:
		out.problems.append("not a readable save file")
		return out
	out.doc = doc
	if String(doc.get("format", "")) != FORMAT:
		out.problems.append("not an Extinction OS save")
		return out
	var ver := int(doc.get("version", -1))
	if ver > VERSION:
		out.problems.append("made by a newer version (save version %d, this game reads up to %d)" % [ver, VERSION])
		return out
	var text = doc.get("payload")
	if typeof(text) != TYPE_STRING or String(doc.get("checksum", "")) != String(text).sha256_text():
		out.problems.append("checksum mismatch: the file is damaged or was edited")
		return out
	var payload = decode(str_to_var(text))
	if typeof(payload) != TYPE_DICTIONARY:
		out.problems.append("the game state can't be read")
		return out
	while ver < VERSION:
		if not _migrations.has(ver):
			out.problems.append("no migration from save version %d" % ver)
			return out
		payload = _migrations[ver].call(payload)
		ver += 1
	out.problems.append_array(validate_payload(payload))
	out.payload = payload
	out.ok = out.problems.is_empty()
	return out


## Every system and field present, and ids known to the current game data.
func validate_payload(p: Dictionary) -> PackedStringArray:
	var out := PackedStringArray()
	for sys in SYSTEMS:
		var n := get_node_or_null(NodePath("/root/" + sys))
		if n == null:
			continue
		if not p.has(sys):
			if not OPTIONAL_SYSTEMS.has(sys):
				out.append("missing %s" % sys)
			continue
		for f in n.get("SAVE_FIELDS"):
			if not p[sys].has(f):
				out.append("missing %s.%s" % [sys, f])
	if not out.is_empty():
		return out
	var up := get_node_or_null(^"/root/Upgrades")
	for id in p.Upgrades._levels:
		if up and not up.has_upgrade(String(id)):
			out.append("unknown upgrade '%s'" % id)
	var ab := get_node_or_null(^"/root/Abilities")
	for id in p.Abilities._cooldowns:
		if ab and not ab.has_ability(String(id)):
			out.append("unknown ability '%s'" % id)
	var ev := get_node_or_null(^"/root/EventManager")
	if ev:
		for q in p.EventManager._queue + p.EventManager._scheduled:
			var en := String(q.get("event", ""))
			if en != "" and ev.get_definition(en) == null:
				out.append("unknown event '%s'" % en)
	var world := get_node_or_null(^"/root/WorldState")
	if world:
		var known := Array(world.load_country_ids(world.REGIONS_PATH)) if world.has_method("load_country_ids") else []
		for cid in p.WorldState._states:
			if not known.is_empty() and not cid in known:
				out.append("unknown country '%s'" % cid)
	return out


## Loads a save into every system. Returns {"ok", "problems"}; nothing changes
## unless the file is valid. The clock is paused afterwards; the caller opens
## (or reloads) the game scene so the interface shows the loaded state.
func load_from(path: String) -> Dictionary:
	var r := read(path)
	if not r.ok:
		return {"ok": false, "problems": r.problems}
	apply(r.payload)
	arm_autosave(true)
	game_loaded.emit(path)
	return {"ok": true, "problems": PackedStringArray()}


## Restores a validated payload.
func apply(p: Dictionary) -> void:
	var world := get_node_or_null(^"/root/WorldState")
	if world:
		world.reset(int(p.WorldState.world_seed))   # data, map graph and meters for this seed
	for sys in SYSTEMS:
		var n := get_node_or_null(NodePath("/root/" + sys))
		if n == null:
			continue
		if not p.has(sys):
			if n.has_method("_missing_from_save"):
				n._missing_from_save()
			continue
		for f in n.get("SAVE_FIELDS"):
			assign(n, f, p[sys][f])
		if n.has_method("_after_load"):
			n._after_load()
