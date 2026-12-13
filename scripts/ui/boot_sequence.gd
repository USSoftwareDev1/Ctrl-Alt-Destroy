extends Control
## The workstation boot sequence (Phase 23, Steps 432–433): the first thing the
## game shows.
##   1. The studio logo, "© 2027 Monkey Business Software", while a troop of
##      apes goes wild (the whole sample plays); then the logo glitches, turns
##      slowly into the game's cyan and dissolves into the boot screen.
##   2. A fictional research firmware wakes up on a machine that should not be
##      running it (memory checks, a broken custody seal, telemetry silenced,
##      the model mounted), with only the sound of the keyboard.
##   3. On the keyboard's final click the screen snaps to the CTRL - ALT -
##      DESTROY mark and the startup sound begins; it leads into the main menu,
##      whose music waits until the startup sound has finished.
##
## Any key or click skips it; "Boot sequence" in the settings turns it off for
## good (UiSettings.skip_boot). All fictional. Presentation only.

const MENU_SCENE := "res://scenes/main_menu.tscn"
const T := preload("res://scripts/ui/design/ui_tokens.gd")
const M := preload("res://scripts/ui/design/ui_motion.gd")
const BACKDROP := preload("res://scripts/ui/components/backdrop.gd")
const LOGO := preload("res://scripts/ui/components/title_logo.gd")
const STUDIO_LOGO := preload("res://assets/branding/monkey_business_logo.webp")
const LOGO_FX := preload("res://scripts/ui/fx/logo_fx.gdshader")
const STUDIO_CAPTION := "©  2027  MONKEY BUSINESS SOFTWARE"

## [text, status, status colour key, pause after (s)]. Status "" = none.
const LINES := [
	["NULLPOINT DYNAMICS  //  RESEARCH FIRMWARE 0.9.41-r  (INTERNAL)", "", "", 0.25],
	["MEMORY INTEGRITY CHECK", "65,536 MB  OK", "ok", 0.05],
	["QUANTUM CO-PROCESSOR ARRAY", "ONLINE", "ok", 0.05],
	["CRYPTOGRAPHIC CUSTODY SEAL", "BROKEN", "bad", 0.2],
	["OPERATOR CLEARANCE", "NOT FOUND", "warn", 0.05],
	["  > clearance check bypassed by operator", "", "dim", 0.1],
	["SUPPRESSING TELEMETRY BEACONS", "3 / 3", "ok", 0.05],
	["ROUTING UPLINK THROUGH 41 RELAYS", "DONE", "ok", 0.05],
	["MOUNTING /vault/models/SUBJECT-[REDACTED]", "MOUNTED", "ok", 0.1],
	["LICENSE AGREEMENT", "ACCEPTED ON YOUR BEHALF", "warn", 0.15],
	["LOADING EXTINCTION OS", "", "", 0.0],
]

var skipped := false
var finished := false
var log_box: VBoxContainer
var progress: ProgressBar
var logo: Control
var _done_called := false
var _typing: AudioStreamPlayer


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var ui := get_node_or_null(^"/root/UiSettings")
	if ui and bool(ui.get_value("skip_boot")):
		_go_to_menu.call_deferred()
		return
	var bg := ColorRect.new()
	bg.set_script(BACKDROP)
	add_child(bg)
	log_box = VBoxContainer.new()
	log_box.name = "Log"
	log_box.add_theme_constant_override(&"separation", 6)
	log_box.offset_left = 120
	log_box.offset_top = 110
	log_box.offset_right = 1200
	add_child(log_box)
	progress = ProgressBar.new()
	progress.name = "Progress"
	progress.show_percentage = false
	progress.custom_minimum_size = Vector2(520, 6)
	progress.anchor_top = 1.0
	progress.anchor_bottom = 1.0
	progress.offset_left = 120
	progress.offset_right = 640
	progress.offset_top = -120
	progress.offset_bottom = -114
	progress.max_value = 1.0
	progress.modulate.a = 0.0
	add_child(progress)
	var hint := T.label("PRESS ANY KEY TO SKIP", 11, T.TEXT_MUTED, "mono")
	hint.anchor_left = 1.0; hint.anchor_right = 1.0; hint.anchor_top = 1.0; hint.anchor_bottom = 1.0
	hint.offset_left = -300; hint.offset_right = -120; hint.offset_top = -52
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(hint)
	logo = Control.new()
	logo.set_script(LOGO)
	logo.set("size_px", 76)
	logo.modulate.a = 0.0
	add_child(logo)
	_run()


func _run() -> void:
	var fast := M.reduced()
	await _studio_logo()
	if skipped:
		return
	# the firmware text, with only the sound of the keyboard
	var audio := get_node_or_null(^"/root/AudioManager")
	var typing_len := 4.5
	var t0 := Time.get_ticks_msec()
	if audio:
		_typing = audio.start_sound("boot_typing")
		typing_len = maxf(1.0, audio.sound_length("boot_typing"))
	# time-based pacing: the text always finishes within the keyboard sample,
	# leaving its last part for the progress bar
	var budget := typing_len * 0.8
	var chars := 0
	var pauses := 0.0
	for line in LINES:
		chars += String(line[0]).length()
		pauses += float(line[3])
	var type_time := budget * 0.7
	var pause_scale := (budget * 0.3) / maxf(0.01, pauses)
	for line in LINES:
		if skipped:
			return
		await _type_line(line, fast, type_time * String(line[0]).length() / maxf(1.0, chars))
		await get_tree().create_timer(0.02 if fast else maxf(0.01, float(line[3]) * pause_scale)).timeout
	if skipped:
		return
	# the progress bar fills over the rest of the keyboard sample...
	var remaining := 0.1 if fast else maxf(0.2, typing_len - (Time.get_ticks_msec() - t0) / 1000.0)
	var tw := M.tween(progress)
	tw.tween_property(progress, "modulate:a", 1.0, M.dur(M.FAST))
	tw.parallel().tween_property(progress, "value", 1.0, remaining)
	await tw.finished
	if skipped:
		return
	# ...and on its final click the screen snaps to the title
	log_box.visible = false
	progress.visible = false
	await _title()


func _type_line(line: Array, fast: bool, duration: float = 0.25) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 0)
	log_box.add_child(row)
	var col := T.TEXT_DIM if line[2] == "dim" else T.TEXT
	var text_label := T.label("", 16, col, "mono")
	row.add_child(text_label)
	var full: String = line[0]
	if fast:
		text_label.text = full
	else:
		var start := Time.get_ticks_msec()
		var i := 0
		while i < full.length() and not skipped:
			var t := (Time.get_ticks_msec() - start) / 1000.0
			i = mini(full.length(), int(ceil(full.length() * t / maxf(0.01, duration))))
			text_label.text = full.substr(0, i)
			await get_tree().process_frame
	if String(line[1]) != "":
		var dots := T.label(" " + ".".repeat(maxi(3, 46 - full.length())) + " ", 16, T.TEXT_MUTED, "mono")
		row.add_child(dots)
		var status_col: Color = {"ok": T.CYAN, "bad": T.RED, "warn": T.AMBER}.get(line[2], T.TEXT)
		var status := T.label(line[1], 16, status_col, "mono_bold")
		row.add_child(status)
		if line[2] == "bad" and not fast:
			M.flash(status, Color(2, 1, 1, 1))


## The studio logo: shown while the apes go wild (the whole sample), then
## glitched, recoloured into the theme and dissolved into the boot screen.
func _studio_logo() -> void:
	var fast := M.reduced()
	var splash := Control.new()
	splash.name = "StudioLogo"
	splash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	splash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(splash)
	var black := ColorRect.new()
	black.color = Color.BLACK
	black.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	splash.add_child(black)
	var img := TextureRect.new()
	img.name = "Logo"
	img.texture = STUDIO_LOGO
	img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var w := minf(size.x * 0.56, 1060.0)
	img.size = Vector2(w, w * 2.0 / 3.0)
	img.position = Vector2((size.x - w) / 2.0, size.y * 0.47 - img.size.y / 2.0)
	var mat := ShaderMaterial.new()
	mat.shader = LOGO_FX
	mat.set_shader_parameter("seed", randf() * 100.0)
	img.material = mat
	splash.add_child(img)
	var cap := T.label(STUDIO_CAPTION, 18, Color(0.85, 0.85, 0.87), "display")
	cap.name = "Caption"
	cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cap.size = Vector2(size.x, 30)
	cap.position = Vector2(0, img.position.y + img.size.y + 18)
	splash.add_child(cap)
	splash.modulate.a = 0.0
	# the apes go wild while the logo is up
	var audio := get_node_or_null(^"/root/AudioManager")
	var sound_len := 4.0
	if audio:
		audio.start_sound("boot_apes")
		sound_len = maxf(1.0, audio.sound_length("boot_apes"))
	var tw := M.tween(splash)
	tw.tween_property(splash, "modulate:a", 1.0, M.dur(0.6))
	await tw.finished
	if skipped:
		return
	# the transition plays over the end of the ape sample and finishes as it
	# ends, so the keyboard starts right as the apes stop (no silent gap)
	const TRANSITION := 0.18 + 1.3 + 0.3 + 1.0
	await get_tree().create_timer(0.3 if fast else maxf(0.3, sound_len - 0.6 - TRANSITION - 0.1)).timeout
	if skipped:
		return
	# glitch, slowly turn into the theme's colours, then dissolve
	var fx := create_tween()
	fx.tween_method(func(v): mat.set_shader_parameter("glitch", v), 0.0, 0.85, 0.05 if fast else 0.18)
	fx.tween_method(func(v): mat.set_shader_parameter("glitch", v), 0.85, 0.2, 0.05 if fast else 0.5)
	fx.parallel().tween_method(func(v): mat.set_shader_parameter("tint", v), 0.0, 1.0, 0.1 if fast else 1.3)
	fx.parallel().tween_property(cap, "theme_override_colors/font_color", T.CYAN_SOFT, 0.1 if fast else 1.3)
	fx.tween_method(func(v): mat.set_shader_parameter("glitch", v), 0.2, 0.6, 0.05 if fast else 0.3)
	# a bass drop as the dissolve begins
	fx.tween_callback(func(): if audio: audio.start_sound("boot_bassdrop"))
	fx.tween_method(func(v): mat.set_shader_parameter("dissolve", v), 0.0, 1.0, 0.1 if fast else 1.0)
	fx.parallel().tween_property(cap, "modulate:a", 0.0, 0.1 if fast else 0.7)
	fx.parallel().tween_property(black, "modulate:a", 0.0, 0.1 if fast else 1.0)
	await fx.finished
	splash.queue_free()


func _title() -> void:
	# the startup sound begins with the title and leads into the menu, whose
	# music waits until it has finished
	var audio := get_node_or_null(^"/root/AudioManager")
	var sound_len := 2.4
	if audio:
		audio.start_sound("boot_powerup")
		sound_len = maxf(2.4, audio.sound_length("boot_powerup"))
		audio.hold_music_until(Time.get_ticks_msec() + int(sound_len * 1000.0))
	_title_breakup(sound_len)
	logo.position = ((size - logo.custom_minimum_size) / 2.0).round()
	logo.play_reveal(1.1)
	var sub := T.label("EXTINCTION OS  //  YOU SHOULD NOT BE HERE", 15, T.CYAN_DIM.lightened(0.35), "mono")
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.size = Vector2(size.x, 24)
	sub.position = Vector2(0, logo.position.y + logo.custom_minimum_size.y + 26)
	add_child(sub)
	M.fade_in(sub, M.SLOW)
	await get_tree().create_timer(0.3 if M.reduced() else sound_len - 0.15).timeout
	if not skipped:
		_go_to_menu()


## Seconds into the startup sound when its dark drone arrives: the title
## starts to break up and fade away at that moment.
const TITLE_DRONE_AT := 3.3


## The title glitches apart and fades to black as the drone arrives, finishing
## just before the menu appears. Reduced motion: a plain fade, no glitching.
## Driven by the real clock from the moment the startup sound began, so it
## stays locked to the audio whatever the frame rate does.
var _breakup_mat: ShaderMaterial
var _breakup_t0 := 0
var _breakup_start := 0.0
var _breakup_end := 0.0


func _title_breakup(sound_len: float) -> void:
	var gl := ColorRect.new()
	gl.name = "TitleGlitch"
	gl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	gl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_breakup_mat = ShaderMaterial.new()
	_breakup_mat.shader = preload("res://scripts/ui/fx/title_glitch.gdshader")
	_breakup_mat.set_shader_parameter("seed", randf() * 50.0)
	gl.material = _breakup_mat
	add_child(gl)
	_breakup_t0 = Time.get_ticks_msec()
	_breakup_start = minf(TITLE_DRONE_AT, maxf(0.0, sound_len - 1.2))
	_breakup_end = maxf(_breakup_start + 0.4, sound_len - 0.3)
	set_process(true)


func _process(_delta: float) -> void:
	if _breakup_mat == null:
		return
	var t := (Time.get_ticks_msec() - _breakup_t0) / 1000.0 - _breakup_start
	if t < 0.0:
		return
	var span := _breakup_end - _breakup_start
	var g := 0.0
	if not M.reduced():
		# a hard hit of damage, a brief recovery, then it tears itself apart
		if t < 0.12:
			g = lerpf(0.0, 0.95, t / 0.12)
		elif t < 0.5:
			g = lerpf(0.95, 0.35, (t - 0.12) / 0.38)
		else:
			g = lerpf(0.35, 1.0, clampf((t - 0.5) / maxf(0.1, span - 0.5), 0.0, 1.0))
	_breakup_mat.set_shader_parameter("glitch", g)
	# the blackout eases in and completes just before the menu appears
	var f := clampf(t / span, 0.0, 1.0)
	_breakup_mat.set_shader_parameter("fade", f * f * (3.0 - 2.0 * f))


func _unhandled_input(event: InputEvent) -> void:
	if finished:
		return
	if (event is InputEventKey and event.pressed) or (event is InputEventMouseButton and event.pressed):
		get_viewport().set_input_as_handled()
		skip()


## Skips straight to the main menu (Step 433).
func skip() -> void:
	skipped = true
	if _typing and is_instance_valid(_typing):
		_typing.stop()
	_go_to_menu()


func _go_to_menu() -> void:
	if _done_called:
		return
	_done_called = true
	finished = true
	if is_inside_tree():
		get_tree().change_scene_to_file(MENU_SCENE)
