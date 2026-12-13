extends Node
## Central audio manager (Phase 22, Steps 417-431). Autoload "AudioManager".
##
## Pure presentation: it only listens to the game's signals and reads state; it
## never changes the simulation, so playthroughs stay deterministic with or
## without sound.
##
## Buses (Step 417): Music, Interface, Ambience, Alert and Voice, each sent to
## Master, created here if the project's bus layout doesn't have them. A hidden
## Radio bus (band-pass + light distortion) feeds Voice for intercepted
## government transmissions.
##
## Sounds and voices come from data/audio/audio.json (file, bus, volume,
## cooldown, repetitive flag). play() applies the cooldown and the audio
## settings; voice lines queue so they never overlap.
##
## Adaptive soundtrack (Steps 423-429): six synchronized stems of one piece
## (drone, ambient synth, mechanical percussion, distorted bass, glitch
## textures, endgame atmosphere) loop together; each layer's loudness follows a
## game value (awareness, global crisis pressure, AI Volatility, endgame) with
## smooth fades, a heartbeat locked to the beat follows trace progress, and the
## final outcome fades everything to near silence. Menus and the results
## screen get their own tracks.
##
## Volumes and options (Steps 430-431) live in user://audio_settings.cfg.
##
## Sound is switched off automatically when the game runs a script (tests, the
## simulation worker) or headless, and while the Simulation Laboratory runs
## campaigns (suppress()), so automated runs stay silent and fast.

const DATA_PATH := "res://data/audio/audio.json"
const SETTINGS_PATH := "user://audio_settings.cfg"
## The player-facing buses, in the order the settings panel lists them.
const BUSES: Array[String] = ["Music", "Interface", "Ambience", "Alert", "Voice"]
const RADIO_BUS := "Radio"
const POOL_SIZE := 12
## Options shown in the settings panel (Step 431 and extras).
const OPTION_DEFAULTS := {"repetitive_warnings": true, "voice_announcements": true, "intercepts": true, "ai_voice": true}
const OPTION_LABELS := {"repetitive_warnings": "Repetitive warning sounds", "voice_announcements": "System voice announcements", "intercepts": "Intercepted government transmissions", "ai_voice": "The AI's voice"}
const SCENE_MODES := {
	"res://scenes/main_menu.tscn": "menu", "res://scenes/new_game.tscn": "menu", "res://scenes/load_game.tscn": "menu",
	"res://scenes/main.tscn": "game", "res://scenes/sim_lab.tscn": "silent",
}

signal sound_played(id: String)
signal voice_played(kind: String, line: String)
signal mode_changed(mode: String)

## False when nothing may be heard (scripts, headless). Tests may set it.
var enabled := true
## True while the Simulation Laboratory runs campaigns in this process.
var suppressed := false
## Where the settings are saved ("" = never save, used by tests).
var settings_path := SETTINGS_PATH
var data := {}
## Linear volume 0-1 per bus, "Master" included.
var volumes := {}
var options := OPTION_DEFAULTS.duplicate()
## "none", "menu", "game", "outcome", "results" or "silent".
var mode := "none"
## Every play()/voice() request that passed its checks, newest last (tests).
var history: Array = []

var _streams := {}
var _last_played := {}
var _pool: Array[AudioStreamPlayer] = []
var _voice_player: AudioStreamPlayer
var _voice_queue: Array = []
var _track_player: AudioStreamPlayer
var _track_id := ""
var _layers: Array = []
var _music_running := false
var _loop_seconds := 42.0
var _beat_seconds := 0.6667
var _crossfade := 1.5
var _fade := 3.0
var _last_beat := -1
var _integrity_low := false
var _trace_high := false
var _connected := false
## Menu/results tracks don't start before this time (msec) — e.g. while the
## boot's startup sound is still playing.
var _music_hold_until_ms := 0
var _pending_track := ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if OS.get_cmdline_args().has("--script") or DisplayServer.get_name() == "headless":
		enabled = false
	load_data()
	ensure_buses()
	load_settings()
	for i in POOL_SIZE:
		var p := AudioStreamPlayer.new()
		p.name = "Sfx%d" % i
		add_child(p)
		_pool.append(p)
	_voice_player = AudioStreamPlayer.new()
	_voice_player.name = "VoicePlayer"
	_voice_player.finished.connect(_next_voice)
	add_child(_voice_player)
	_track_player = AudioStreamPlayer.new()
	_track_player.name = "TrackPlayer"
	add_child(_track_player)
	_build_layers()
	get_tree().node_added.connect(_on_node_added)
	_connect_game.call_deferred()


# ---- Data and buses ------------------------------------------------------------

func load_data() -> void:
	var f := FileAccess.open(DATA_PATH, FileAccess.READ)
	if f == null:
		push_error("AudioManager: cannot open %s" % DATA_PATH)
		data = {"music": {"layers": []}, "sounds": {}, "voices": {}}
		return
	var parsed = JSON.parse_string(f.get_as_text())
	data = parsed if parsed is Dictionary else {"music": {"layers": []}, "sounds": {}, "voices": {}}
	var m: Dictionary = data.get("music", {})
	_beat_seconds = 60.0 / maxf(1.0, float(m.get("bpm", 90)))
	_loop_seconds = _beat_seconds * float(m.get("beats_per_bar", 4)) * float(m.get("loop_bars", 16))
	_crossfade = float(m.get("crossfade_seconds", 1.5))
	_fade = maxf(0.05, float(m.get("fade_seconds", 3.0)))


## Creates any missing player-facing bus (sent to Master) and the Radio bus.
func ensure_buses() -> void:
	for b in BUSES:
		if AudioServer.get_bus_index(b) == -1:
			AudioServer.add_bus()
			var i := AudioServer.bus_count - 1
			AudioServer.set_bus_name(i, b)
			AudioServer.set_bus_send(i, "Master")
	if AudioServer.get_bus_index(RADIO_BUS) == -1:
		AudioServer.add_bus()
		var r := AudioServer.bus_count - 1
		AudioServer.set_bus_name(r, RADIO_BUS)
		AudioServer.set_bus_send(r, "Voice")
		var bp := AudioEffectBandPassFilter.new()
		bp.cutoff_hz = 1700.0
		bp.resonance = 0.7
		AudioServer.add_bus_effect(r, bp)
		var dist := AudioEffectDistortion.new()
		dist.mode = AudioEffectDistortion.MODE_OVERDRIVE
		dist.drive = 0.25
		dist.pre_gain = 4.0
		dist.post_gain = -6.0
		AudioServer.add_bus_effect(r, dist)


func get_loop_seconds() -> float:
	return _loop_seconds


func get_beat_seconds() -> float:
	return _beat_seconds


# ---- Settings (Steps 430-431) ----------------------------------------------------

func get_volume(bus: String) -> float:
	return float(volumes.get(bus, 1.0))


## Sets a bus's volume (linear 0-1; 0 mutes it) and saves the settings.
func set_volume(bus: String, linear: float, save := true) -> void:
	linear = clampf(linear, 0.0, 1.0)
	volumes[bus] = linear
	var i := AudioServer.get_bus_index(bus)
	if i != -1:
		AudioServer.set_bus_volume_db(i, linear_to_db(maxf(linear, 0.0001)))
		AudioServer.set_bus_mute(i, linear <= 0.0)
	if save:
		save_settings()


func get_option(key: String) -> bool:
	return bool(options.get(key, OPTION_DEFAULTS.get(key, true)))


func set_option(key: String, on: bool, save := true) -> void:
	options[key] = on
	if save:
		save_settings()


func load_settings() -> void:
	var cfg := ConfigFile.new()
	var ok := settings_path != "" and cfg.load(settings_path) == OK
	for b in ["Master"] + BUSES:
		set_volume(b, float(cfg.get_value("volume", b, 1.0 if b == "Master" else 0.8)) if ok else (1.0 if b == "Master" else 0.8), false)
	for k in OPTION_DEFAULTS:
		options[k] = bool(cfg.get_value("options", k, OPTION_DEFAULTS[k])) if ok else OPTION_DEFAULTS[k]


func save_settings() -> void:
	if settings_path == "":
		return
	var cfg := ConfigFile.new()
	for b in volumes:
		cfg.set_value("volume", b, volumes[b])
	for k in options:
		cfg.set_value("options", k, options[k])
	cfg.save(settings_path)


## Silences everything while the Simulation Laboratory runs campaigns.
func suppress(on: bool) -> void:
	suppressed = on
	if on:
		stop_all()


func stop_all() -> void:
	for p in _pool:
		p.stop()
	_voice_queue.clear()
	_voice_player.stop()
	_track_player.stop()
	_stop_music()


# ---- One-shot sounds -------------------------------------------------------------

func has_sound(id: String) -> bool:
	return data.get("sounds", {}).has(id)


## Plays a sound from the catalogue. Returns true if it passed its checks
## (known, off cooldown, allowed by the settings); it is only heard when sound
## is enabled. volume_offset_db is added to the sound's own volume.
func play(id: String, volume_offset_db := 0.0) -> bool:
	var s: Dictionary = data.get("sounds", {}).get(id, {})
	if s.is_empty():
		push_warning("AudioManager: unknown sound '%s'" % id)
		return false
	if suppressed:
		return false
	if bool(s.get("repetitive", false)) and not get_option("repetitive_warnings"):
		return false
	var now := Time.get_ticks_msec()
	var cd := int(float(s.get("cooldown", 0.0)) * 1000.0)
	if cd > 0 and _last_played.has(id) and now - int(_last_played[id]) < cd:
		return false
	_last_played[id] = now
	history.append(id)
	if history.size() > 200:
		history.pop_front()
	sound_played.emit(id)
	if not enabled:
		return true
	var stream := _stream(String(s.get("file", "")))
	if stream == null:
		return true
	var p := _free_player()
	p.stream = stream
	p.bus = String(s.get("bus", "Interface"))
	p.volume_db = float(s.get("volume_db", 0.0)) + volume_offset_db
	var j := float(s.get("pitch_jitter", 0.0))
	p.pitch_scale = 1.0 + (randf_range(-j, j) if j > 0.0 else 0.0)
	p.play()
	return true


## Starts a catalogue sound on its own player that the caller controls (to
## stop it early or read its position), e.g. the boot sequence's keyboard and
## power-up. Returns null when sound is off or the id is unknown.
func start_sound(id: String) -> AudioStreamPlayer:
	var s: Dictionary = data.get("sounds", {}).get(id, {})
	if s.is_empty() or suppressed:
		return null
	history.append(id)
	sound_played.emit(id)
	if not enabled:
		return null
	var stream := _stream(String(s.get("file", "")))
	if stream == null:
		return null
	var p := AudioStreamPlayer.new()
	p.stream = stream
	p.bus = String(s.get("bus", "Interface"))
	p.volume_db = float(s.get("volume_db", 0.0))
	add_child(p)
	p.finished.connect(p.queue_free)
	p.play()
	return p


## Length in seconds of a catalogue sound (0 if unknown).
func sound_length(id: String) -> float:
	var s: Dictionary = data.get("sounds", {}).get(id, {})
	var stream := _stream(String(s.get("file", ""))) if not s.is_empty() else null
	return stream.get_length() if stream else 0.0


## Queues a voice line ("system" announcer or "intercept" radio chatter).
## Returns true if queued (known line, allowed by the settings, off cooldown).
func voice(kind: String, line: String) -> bool:
	var v: Dictionary = data.get("voices", {}).get(kind, {})
	var path := String(v.get("lines", {}).get(line, ""))
	if path == "" or suppressed:
		return false
	if kind == "system" and not get_option("voice_announcements"):
		return false
	if kind == "intercept" and not get_option("intercepts"):
		return false
	if kind == "ai" and not get_option("ai_voice"):
		return false
	var key := "voice:%s:%s" % [kind, line]
	var now := Time.get_ticks_msec()
	var cd := int(float(v.get("cooldowns", {}).get(line, 3.0)) * 1000.0)
	if _last_played.has(key) and now - int(_last_played[key]) < cd:
		return false
	_last_played[key] = now
	history.append(key)
	voice_played.emit(kind, line)
	if not enabled:
		return true
	_voice_queue.append({"path": path, "bus": RADIO_BUS if bool(v.get("radio_filter", false)) else String(v.get("bus", "Voice")), "db": float(v.get("volume_db", 0.0))})
	if not _voice_player.playing:
		_next_voice()
	return true


func _next_voice() -> void:
	if _voice_queue.is_empty() or not enabled:
		return
	var item: Dictionary = _voice_queue.pop_front()
	var stream := _stream(item.path)
	if stream == null:
		_next_voice.call_deferred()
		return
	_voice_player.stream = stream
	_voice_player.bus = item.bus
	_voice_player.volume_db = item.db
	_voice_player.play()


func _free_player() -> AudioStreamPlayer:
	for p in _pool:
		if not p.playing:
			return p
	var p: AudioStreamPlayer = _pool.pop_front()
	_pool.append(p)
	return p


func _stream(path: String) -> AudioStream:
	if path == "":
		return null
	if not _streams.has(path):
		_streams[path] = load(path) if ResourceLoader.exists(path) else null
		if _streams[path] == null:
			push_warning("AudioManager: missing audio file %s" % path)
	return _streams[path]


# ---- Modes and music tracks ------------------------------------------------------

## Switches what the music does: "menu" and "results" play their own track,
## "game" runs the adaptive soundtrack, "outcome" fades to near silence,
## "silent" stops everything.
func set_mode(new_mode: String) -> void:
	if new_mode == mode:
		return
	var old := mode
	mode = new_mode
	if mode == "menu" or mode == "game":
		suppressed = false   # back from the Simulation Laboratory
	mode_changed.emit(mode)
	match mode:
		"menu":
			_stop_music()
			_play_track("menu")
		"results":
			_stop_music()
			_play_track("results")
		"game":
			_stop_track()
			_start_music()
			if old != "outcome":
				play("boot")
				voice("system", "boot")
		"outcome":
			_stop_track()
		_:
			_stop_track()
			_stop_music()


## Holds the menu/results music until `ms` (Time.get_ticks_msec()), e.g. so the
## boot's startup sound finishes before the menu music begins.
func hold_music_until(ms: int) -> void:
	_music_hold_until_ms = ms


func _play_track(id: String) -> void:
	if _track_id == id and _track_player.playing:
		return
	if Time.get_ticks_msec() < _music_hold_until_ms:
		_pending_track = id
		return
	_pending_track = ""
	_track_id = id
	if not enabled or suppressed:
		return
	var t: Dictionary = data.get("music", {}).get("tracks", {}).get(id, {})
	var stream := _stream(String(t.get("file", "")))
	if stream == null:
		return
	if "loop" in stream:
		stream.loop = true
	_track_player.stream = stream
	_track_player.bus = String(t.get("bus", "Music"))
	_track_player.volume_db = float(t.get("volume_db", -6.0))
	_track_player.play()


func _stop_track() -> void:
	_track_id = ""
	_pending_track = ""
	_track_player.stop()


# ---- Adaptive soundtrack (Steps 423-429) -----------------------------------------

func _build_layers() -> void:
	for l in data.get("music", {}).get("layers", []):
		var layer := {"id": String(l.id), "def": l, "players": [], "active": 0, "level": 0.0, "target": 0.0, "gain": [1.0, 0.0]}
		for k in 2:
			var p := AudioStreamPlayer.new()
			p.name = "Layer_%s_%d" % [l.id, k]
			p.bus = String(l.get("bus", "Music"))
			p.volume_db = -80.0
			add_child(p)
			layer.players.append(p)
		_layers.append(layer)


func get_layer_ids() -> PackedStringArray:
	var out := PackedStringArray()
	for l in _layers:
		out.append(l.id)
	return out


## Current loudness (0-1, before the bus volume) of a layer.
func get_layer_level(id: String) -> float:
	for l in _layers:
		if l.id == id:
			return l.level
	return 0.0


## Loudness a layer is moving toward (0-1).
func get_layer_target(id: String) -> float:
	for l in _layers:
		if l.id == id:
			return l.target
	return 0.0


func is_music_running() -> bool:
	return _music_running


func _start_music() -> void:
	if _music_running:
		return
	_music_running = true
	_last_beat = -1
	for l in _layers:
		l.level = 0.0
		l.active = 0
		l.gain = [1.0, 0.0]
	if not enabled or suppressed:
		return
	for l in _layers:
		var stream := _stream(String(l.def.get("file", "")))
		for p in l.players:
			p.stream = stream
			p.volume_db = -80.0
		if stream:
			l.players[0].play(0.0)


func _stop_music() -> void:
	_music_running = false
	for l in _layers:
		l.level = 0.0
		for p in l.players:
			p.stop()


## The game value a driver follows ("always", "awareness", "crisis", "calm",
## "volatility", "trace", "endgame"); 0 when the system is missing.
func driver_value(driver: String) -> float:
	match driver:
		"always":
			return 1.0
		"awareness":
			var o := get_node_or_null(^"/root/Opposition")
			return float(o.get_state().awareness) if o and o.get_state() else 0.0
		"trace":
			var o := get_node_or_null(^"/root/Opposition")
			return float(o.get_state().trace_progress) if o and o.get_state() else 0.0
		"crisis", "calm":
			var w := get_node_or_null(^"/root/WorldState")
			return float(w.get_global_crisis_pressure()) if w and w.get_country_ids().size() > 0 else 0.0
		"volatility":
			var p := get_node_or_null(^"/root/Player")
			return float(p.get_state().volatility) if p and p.get_state() else 0.0
		"endgame":
			var e := get_node_or_null(^"/root/Endgame")
			return 1.0 if e and e.is_active() else 0.0
	return 0.0


## Target loudness (0-1) of a layer definition in the current game state:
## a ramp of its driver value from `from` (silent) to `to` (full), never below
## `floor`; layers listed in endgame_ducks fall silent during the endgame; in
## the outcome mode everything falls silent.
func layer_target(def: Dictionary) -> float:
	if mode != "game":
		return 0.0
	var driver := String(def.get("driver", "always"))
	var v := driver_value(driver)
	var t := v
	if def.has("from") and def.has("to"):
		var a := float(def.from)
		var b := float(def.to)
		t = clampf((v - a) / (b - a), 0.0, 1.0) if not is_equal_approx(a, b) else (1.0 if v >= a else 0.0)
	t = maxf(t, float(def.get("floor", 0.0)))
	if driver_value("endgame") > 0.0 and data.get("music", {}).get("endgame_ducks", []).has(String(def.get("id", ""))):
		t = 0.0
	return clampf(t, 0.0, 1.0)


## How many beats between heartbeats at this trace progress (0 = none).
func heartbeat_every(trace: float) -> int:
	var h: Dictionary = data.get("music", {}).get("heartbeat", {})
	if trace < float(h.get("start", 15.0)) or mode != "game":
		return 0
	for pair in h.get("every_beats", []):
		if trace >= float(pair[0]):
			return int(pair[1])
	return 0


## One step of the music: targets follow the game, levels move toward them
## at 1/fade_seconds per second (smooth transitions, Step 429), loops switch
## players at the loop boundary with a crossfade, and the heartbeat lands on
## the beat. `delta` is real time: music is presentation, never simulation.
func update_music(delta: float) -> void:
	var step := delta / _fade
	for l in _layers:
		l.target = layer_target(l.def)
		l.level = move_toward(l.level, l.target, step)
	if not _music_running or not enabled or suppressed or _layers.is_empty():
		return
	var master: AudioStreamPlayer = _layers[0].players[_layers[0].active]
	var pos := master.get_playback_position() if master.playing else 0.0
	if master.playing and pos >= _loop_seconds:
		_swap_loops(pos - _loop_seconds)
		pos -= _loop_seconds
	var xstep := delta / maxf(0.01, _crossfade)
	for l in _layers:
		var max_lin := db_to_linear(float(l.def.get("max_db", -6.0)))
		for k in 2:
			var g: float = l.gain[k]
			if k != l.active and g > 0.0:
				g = maxf(0.0, g - xstep)
				l.gain[k] = g
				if g <= 0.0:
					l.players[k].stop()
			elif k == l.active and g < 1.0:
				g = minf(1.0, g + xstep)
				l.gain[k] = g
			var amp: float = l.level * g * max_lin
			l.players[k].volume_db = linear_to_db(amp) if amp > 0.0001 else -80.0
	var beat := int(pos / _beat_seconds)
	if beat != _last_beat:
		_last_beat = beat
		var every := heartbeat_every(driver_value("trace"))
		if every > 0 and beat % every == 0:
			var h: Dictionary = data.get("music", {}).get("heartbeat", {})
			var t := clampf((driver_value("trace") - float(h.get("start", 15.0))) / (100.0 - float(h.get("start", 15.0))), 0.0, 1.0)
			play(String(h.get("sound", "heartbeat")), lerpf(float(h.get("min_db", -18.0)), float(h.get("max_db", -2.0)), t) - float(data.sounds.get("heartbeat", {}).get("volume_db", 0.0)))


func _swap_loops(offset: float) -> void:
	for l in _layers:
		var old: int = l.active
		var nxt := 1 - old
		l.active = nxt
		l.gain[nxt] = 0.0 if _crossfade > 0.0 else 1.0
		if l.players[nxt].stream:
			l.players[nxt].play(maxf(0.0, offset))


func _process(delta: float) -> void:
	if _pending_track != "" and Time.get_ticks_msec() >= _music_hold_until_ms:
		_play_track(_pending_track)
	_update_mode_from_scene()
	update_music(delta)


func _update_mode_from_scene() -> void:
	var scene := get_tree().current_scene
	if scene == null:
		return
	var m := String(SCENE_MODES.get(scene.scene_file_path, ""))
	if m == "":
		return
	if m == "game":
		var gom := get_node_or_null(^"/root/GameOutcomeManager")
		if gom and gom.is_over():
			var results := scene.get_node_or_null(^"ResultsScreen/Results") as CanvasItem
			m = "results" if results and results.is_visible_in_tree() else "outcome"
	set_mode(m)


# ---- Game hooks (Steps 418-422 and extras) ----------------------------------------

func _on_node_added(node: Node) -> void:
	# Step 418: a subtle click for navigation (and every other) button.
	if node is BaseButton and not node.has_meta("no_click_sound") and not node.pressed.is_connected(_on_button_pressed):
		node.pressed.connect(_on_button_pressed)


func _on_button_pressed() -> void:
	if mode != "silent":
		play("ui_click")


func _connect_game() -> void:
	if _connected:
		return
	_connected = true
	var r := get_tree().root
	_hook(r, "AIDialogue", "dialogue_spoken", _on_ai_spoke)
	_hook(r, "Upgrades", "upgrade_purchased", _on_purchased)
	_hook(r, "Upgrades", "purchase_refused", _on_purchase_refused)
	_hook(r, "Upgrades", "research_started", _on_research_started)
	_hook(r, "Upgrades", "research_completed", _on_research_completed)
	_hook(r, "Abilities", "ability_used", _on_ability_used)
	_hook(r, "Abilities", "use_refused", _on_use_refused)
	_hook(r, "Intel", "notification_added", _on_notification)
	_hook(r, "Opposition", "alert_stage_changed", on_alert_stage_changed)
	_hook(r, "Opposition", "ability_used", _on_opposition_ability)
	_hook(r, "Opposition", "capability_activated", _on_capability)
	_hook(r, "Player", "malfunction_occurred", _on_malfunction)
	_hook(r, "Player", "ai_reborn", _on_reborn)
	_hook(r, "Player", "starting_country_chosen", _on_start_country)
	_hook(r, "Player", "player_reset", _on_player_reset)
	_hook(r, "WorldState", "country_collapsed", _on_country_collapsed)
	_hook(r, "EventManager", "popup_queued", _on_popup)
	_hook(r, "EventManager", "choice_queued", _on_choice)
	_hook(r, "EventManager", "global_event_triggered", _on_global_event)
	_hook(r, "Synergies", "synergy_changed", _on_synergy)
	_hook(r, "Milestones", "milestone_reached", _on_milestone)
	_hook(r, "Endgame", "endgame_started", _on_endgame)
	_hook(r, "GameOutcomeManager", "final_warning_started", on_final_warning)
	_hook(r, "GameOutcomeManager", "outcome_declared", on_outcome)
	_hook(r, "SaveManager", "game_saved", _on_saved)
	_hook(r, "SimClock", "paused_changed", _on_paused)
	_hook(r, "SimClock", "sim_tick", _on_sim_tick)


func _hook(root: Node, node_name: String, sig: String, callable: Callable) -> void:
	var n := root.get_node_or_null(NodePath(node_name))
	if n and n.has_signal(sig):
		n.connect(sig, callable)


## Every line the stolen AI says is also spoken aloud (voice "ai" in the
## catalogue, one file per line id; lines with several variants use
## "<id>_<variant index>"). Lines without a recording stay text only.
func _on_ai_spoke(entry: Dictionary) -> void:
	var id := String(entry.get("id", ""))
	var lines: Dictionary = data.get("voices", {}).get("ai", {}).get("lines", {})
	if lines.has(id):
		voice("ai", id)
		return
	var idx := _ai_variant_index(id, String(entry.get("text", "")))
	if idx >= 0 and lines.has("%s_%d" % [id, idx]):
		voice("ai", "%s_%d" % [id, idx])


var _ai_variants := {}   # line id -> variants (read once from the dialogue file)


func _ai_variant_index(id: String, text: String) -> int:
	if _ai_variants.is_empty():
		var f := FileAccess.open("res://data/ai/ai_dialogue.json", FileAccess.READ)
		var j = JSON.parse_string(f.get_as_text()) if f else null
		if j is Dictionary:
			for l in j.get("lines", []):
				_ai_variants[String(l.get("id", ""))] = l.get("variants", [])
	var vs: Array = _ai_variants.get(id, [])
	return vs.find(text)


func _on_purchased(_id: String, _level: int) -> void:
	_last_purchase_ms = Time.get_ticks_msec()
	play("purchase")
	voice("system", "upgrade")


## When the purchase sound just played (buying an upgrade starts its research
## in the same moment), the research-start cue is skipped so the two never
## layer into one muddy sound.
var _last_purchase_ms := -100000
const PURCHASE_MASKS_RESEARCH_MS := 600


## Step 420: a rejected purchase. The announcement only when Data was short.
func _on_purchase_refused(_id: String, why: String) -> void:
	play("reject")
	if why == "data":
		voice("system", "insufficient")


func _on_research_started(_id: String, _hours: int) -> void:
	if Time.get_ticks_msec() - _last_purchase_ms < PURCHASE_MASKS_RESEARCH_MS:
		return
	play("research_start")


func _on_research_completed(_id: String, _level: int) -> void:
	play("research_complete")
	voice("system", "research")


func _on_use_refused(_id: String) -> void:
	play("reject")


## Step 421: every terminal notification blips (a repetitive sound).
func _on_notification(_n: Dictionary) -> void:
	play("terminal")


func _on_opposition_ability(_id: String, _score: float) -> void:
	play("countermeasure")


func _on_capability(_id: String, _region: String, _countries: PackedStringArray) -> void:
	play("opposition_scan")


func _on_malfunction(_record: Dictionary) -> void:
	play(["malfunction_glitch", "malfunction_overload", "malfunction_voice"][randi() % 3])
	voice("system", "malfunction")


func _on_reborn(_integrity: float) -> void:
	play("rebirth")
	voice("system", "rebirth")


func _on_start_country(_country: String) -> void:
	play("infection")


func _on_player_reset() -> void:
	reset_warnings()


func _on_country_collapsed(_country: String) -> void:
	play("country_collapse")
	voice("system", "collapse")


func _on_popup(_popup: Dictionary) -> void:
	play("event_incoming")


func _on_choice(_choice: Dictionary) -> void:
	play("choice_prompt")
	voice("system", "decision")


func _on_global_event(_name: String, _day: int, _countries: PackedStringArray) -> void:
	play("global_event")


func _on_synergy(_id: String, active: bool) -> void:
	if active:
		play("synergy")


func _on_milestone(_id: String) -> void:
	play("milestone")


func _on_endgame() -> void:
	play("endgame_impact")
	voice("system", "endgame")


func _on_saved(_path: String, kind: String) -> void:
	if kind == "manual":
		play("save")
		voice("system", "saved")


func _on_paused(paused: bool) -> void:
	if mode == "game":
		play("pause" if paused else "resume")


func _on_sim_tick(_day: int, _hour: int, _total: int) -> void:
	check_thresholds()


func _on_ability_used(id: String, _country: String, _sector, _change) -> void:
	var ab := get_node_or_null(^"/root/Abilities")
	var d = ab.get_definition(id) if ab and ab.has_method("get_definition") else null
	play("ability_attack" if d and bool(d.offensive) else "ability_use")


## Step 422: a warning when the government alert stage rises (a klaxon from
## the alert_klaxon_from_stage on), the system announcement, then the
## intercepted command transmission for the new stage.
func on_alert_stage_changed(old_stage: int, new_stage: int) -> void:
	if new_stage <= old_stage:
		return
	var klaxon_from := int(data.get("thresholds", {}).get("alert_klaxon_from_stage", 4))
	play("alert_klaxon" if new_stage >= klaxon_from else "alert_warning")
	voice("system", "alert")
	voice("intercept", "stage%d" % new_stage)


func on_final_warning(trigger: String, _hours: int) -> void:
	play("final_warning")
	voice("system", "final_trace" if trigger.contains("trace") else "integrity")


## The final outcome: the soundtrack falls to near silence (outcome mode), the
## ending's sting and announcement play over a faint electrical whine.
func on_outcome(ending_id: String) -> void:
	var gom := get_node_or_null(^"/root/GameOutcomeManager")
	var kind := String(gom.get_ending(ending_id).get("kind", "stalemate")) if gom else "stalemate"
	var e: Dictionary = data.get("endings", {}).get(kind, {})
	set_mode("outcome")
	play("outcome_tone")
	var snd := String(e.get("sound", ""))
	if snd != "" and snd != "outcome_tone":
		play(snd)
	var line := String(e.get("voice", ""))
	if line != "":
		voice("system", line)


## Hourly checks for warnings that follow a value: Integrity falling below
## its threshold, the trace closing in (siren, announcement, intercept) and
## the trace being lost again (intercept).
func check_thresholds() -> void:
	var th: Dictionary = data.get("thresholds", {})
	var p := get_node_or_null(^"/root/Player")
	if p and p.get_state():
		var low: bool = float(p.get_state().ai_integrity) < float(th.get("integrity_critical_below", 25.0))
		if low and not _integrity_low:
			play("integrity_critical")
			voice("system", "integrity")
		_integrity_low = low
	var trace := driver_value("trace")
	if not _trace_high and trace >= float(th.get("trace_warning_at", 50.0)):
		_trace_high = true
		play("trace_siren")
		voice("system", "trace")
		voice("intercept", "trace_fix")
	elif _trace_high and trace < float(th.get("trace_lost_below", 25.0)):
		_trace_high = false
		voice("intercept", "signal_lost")


## Clears the per-campaign warning states (a new or loaded game).
func reset_warnings() -> void:
	_integrity_low = false
	_trace_high = false
