extends Control
## The notification centre (Phase 23, Steps 439–440): important and critical
## notifications appear as cards stacked in the upper right of the display,
## one under another, so alerts never overlap. At most max_visible are shown;
## the rest queue and appear as earlier cards leave. Ordinary notifications
## stay in the terminal only.
##
## Each card carries its priority by glyph, label and edge colour (never by
## colour alone): ▲ IMPORTANT in amber, ◆ CRITICAL in red. The stolen AI's
## own words arrive as a TRANSMISSION card in violet that types itself out,
## giving it an identity distinct from ordinary intelligence and from the
## opposition. Cards slide in, wait (important 6 s, critical 10 s, longer for
## long AI lines), then fade. Cards never take clicks: the map and its
## controls underneath stay usable.
##
## Kinds with their own presentation are skipped here: random events (the
## event popup), synergies (the synergy banner) and outcomes (the results
## screen). UI only.

const T := preload("res://scripts/ui/design/ui_tokens.gd")
const M := preload("res://scripts/ui/design/ui_motion.gd")
const P := preload("res://scripts/ui/design/ui_priority.gd")

@export var max_visible := 3
@export var card_width := 400.0
@export var skip_kinds: PackedStringArray = ["event", "synergy", "outcome"]

var _stack: VBoxContainer
var _queue: Array = []
var _intel: Node


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stack = VBoxContainer.new()
	_stack.name = "Stack"
	_stack.add_theme_constant_override(&"separation", 10)
	_stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stack.custom_minimum_size = Vector2(card_width, 0)
	add_child(_stack)
	_intel = get_node_or_null(^"/root/Intel")
	if _intel:
		_intel.notification_added.connect(_on_notification)


func _process(_delta: float) -> void:
	_stack.position = Vector2(size.x - card_width - 24.0, 64.0)
	while not _queue.is_empty() and _visible_cards() < max_visible:
		_show(_queue.pop_front())


func _visible_cards() -> int:
	var n := 0
	for c in _stack.get_children():
		if not c.is_queued_for_deletion():
			n += 1
	return n


## Cards currently shown, then waiting (for tests).
func get_counts() -> Vector2i:
	return Vector2i(_visible_cards(), _queue.size())


func _on_notification(n: Dictionary) -> void:
	var pr := P.of(n)
	if pr < P.IMPORTANT or skip_kinds.has(String(n.get("kind", ""))):
		return
	_queue.append(n)


func _show(n: Dictionary) -> void:
	var pr := P.of(n)
	var ai := String(n.get("kind", "")) == "ai_dialogue"
	var accent := T.VIOLET if ai else (T.RED if pr == P.CRITICAL else T.AMBER)
	var card := PanelContainer.new()
	card.name = "Card"
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE   # never blocks the map or its controls; cards leave by themselves
	card.custom_minimum_size = Vector2(card_width, 0)
	var sb := T.box(Color(T.PANEL_RAISED.r, T.PANEL_RAISED.g, T.PANEL_RAISED.b, 0.97), Color(accent.r, accent.g, accent.b, 0.55), 1, T.CUT_SMALL, 12, 0.5)
	sb.border_width_left = 3
	sb.border_color = accent
	card.add_theme_stylebox_override(&"panel", sb)
	var v := VBoxContainer.new()
	v.add_theme_constant_override(&"separation", 4)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(v)
	var head_text := "◉  SUBJECT  //  TRANSMISSION" if ai else "%s  %s  //  %s" % [P.GLYPHS[pr], P.NAMES[pr].to_upper(), _kind_label(n)]
	var head := T.label(head_text, 12, accent, "display")
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(head)
	var body := T.label("", 15, T.CYAN_SOFT.lerp(T.VIOLET, 0.55) if ai else T.TEXT_BRIGHT, "mono" if ai else "ui_medium")
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.custom_minimum_size = Vector2(card_width - 30, 0)
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(body)
	var stamp := T.label("Day %d, %02d:00" % [int(n.get("day", 0)), int(n.get("hour", 0))], 11, T.TEXT_MUTED, "mono")
	stamp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(stamp)
	_stack.add_child(card)
	var text := String(n.get("text", ""))
	var hold := (10.0 if pr == P.CRITICAL else 6.0) + (text.length() / 40.0 if ai else 0.0)
	if ai and not M.reduced():
		var tw := card.create_tween()
		tw.tween_method(func(i): body.text = text.substr(0, int(i)), 0, text.length(), clampf(text.length() * 0.025, 0.4, 2.5))
	else:
		body.text = text
	M.fade_in(card, M.STANDARD)
	if not M.reduced():
		card.position.x = 28.0
		M.tween(card).tween_property(card, "position:x", 0.0, M.STANDARD)
	get_tree().create_timer(hold).timeout.connect(_dismiss.bind(card))


func _dismiss(card: Control) -> void:
	if not is_instance_valid(card) or card.is_queued_for_deletion():
		return
	if M.reduced():
		card.queue_free()
		return
	var tw := M.fade_out(card, M.STANDARD)
	tw.tween_callback(card.queue_free)


static func _kind_label(n: Dictionary) -> String:
	return {"malfunction": "AI MALFUNCTION", "opposition": "COALITION", "world_event": "WORLD", "conflict": "CONFLICT", "archetype": "ARCHETYPE", "ai_rebirth": "CORE", "endgame": "ENDGAME", "final_warning": "FINAL WARNING"}.get(String(n.get("kind", "")), String(n.get("kind", "intel")).to_upper())
