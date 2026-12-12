class_name UiMotion
extends RefCounted
## Shared animation conventions (Phase 23). Every animated element uses these
## durations and this easing so the interface moves as one system:
##   FAST 0.12 s  (hover, press, small feedback)
##   STANDARD 0.22 s  (panels, transitions, counters)
##   SLOW 0.45 s  (screen-level reveals)
## Ease-out cubic everywhere. With reduced motion (UiSettings), durations
## collapse to almost zero and decorative motion is skipped.
## Animations are presentation only: real time, never simulation time.

const FAST := 0.12
const STANDARD := 0.22
const SLOW := 0.45


static func reduced() -> bool:
	var tree := Engine.get_main_loop() as SceneTree
	var s := tree.root.get_node_or_null(^"UiSettings") if tree else null
	return s != null and s.reduced_motion()


## A duration adjusted for reduced motion.
static func dur(d: float) -> float:
	return 0.01 if reduced() else d


## A tween on `node` with the standard easing.
static func tween(node: Node) -> Tween:
	var tw := node.create_tween()
	tw.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	return tw


## Fades a CanvasItem in from transparent (optionally sliding up by `rise` px).
static func fade_in(item: CanvasItem, d: float = STANDARD, rise: float = 0.0) -> Tween:
	item.modulate.a = 0.0
	var tw := tween(item)
	tw.tween_property(item, "modulate:a", 1.0, dur(d))
	if rise != 0.0 and item is Control and not reduced():
		var c := item as Control
		var target := c.position
		c.position.y += rise
		tw.parallel().tween_property(c, "position", target, dur(d))
	return tw


static func fade_out(item: CanvasItem, d: float = STANDARD) -> Tween:
	var tw := tween(item)
	tw.tween_property(item, "modulate:a", 0.0, dur(d))
	return tw


## A short brightness flash (confirmation of an action), back to normal.
static func flash(item: CanvasItem, col: Color = Color(1.6, 1.8, 1.9, 1.0), d: float = SLOW) -> void:
	if reduced():
		return
	var base := item.self_modulate
	item.self_modulate = col
	var tw := tween(item)
	tw.tween_property(item, "self_modulate", base, d)


## A horizontal shake (rejected action). Restores the position.
static func shake(item: Control, amount: float = 6.0) -> void:
	if reduced():
		return
	if not item.has_meta(&"shake_base_x"):   # overlapping shakes return to the true rest position
		item.set_meta(&"shake_base_x", item.position.x)
	var x: float = item.get_meta(&"shake_base_x")
	var tw := item.create_tween()
	for i in 4:
		tw.tween_property(item, "position:x", x + (amount if i % 2 == 0 else -amount) * (1.0 - i * 0.22), 0.035)
	tw.tween_property(item, "position:x", x, 0.04)
	tw.tween_callback(func(): item.remove_meta(&"shake_base_x"))
