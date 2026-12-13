extends Control
## Shows one child view at a time inside the central display.
##
## Each navigation button names the view it opens through its "view" metadata
## (set in the Inspector under Metadata). The value must match the name of a
## child of this node. Pure UI: no simulation logic lives here.
##
## Phase 23 (Step 436): switching screens is animated: the new view fades in
## and rises a few pixels (0.22 s, the shared easing). Visibility changes at
## once, so everything else sees the new screen immediately; reduced motion
## skips the animation.

## Container holding the navigation buttons.
@export var nav_bar: Control
## View shown when the app starts.
@export var default_view: StringName = &"WorldView"

var _button_group := ButtonGroup.new()

## Phase 24: emitted when another screen is shown (the tutorial listens).
signal view_changed(view_name: StringName)


func _ready() -> void:
	for button in nav_bar.get_children():
		if button is Button and button.has_meta("view"):
			button.toggle_mode = true
			button.button_group = _button_group
			button.pressed.connect(show_view.bind(StringName(button.get_meta("view"))))
	show_view(default_view)


## Makes the named child view visible, hides the others, and highlights its button.
func show_view(view_name: StringName) -> void:
	if not has_node(NodePath(view_name)):
		push_warning("ViewSwitcher: no view named '%s'" % view_name)
		return
	var previous := current_view()
	for child in get_children():
		if child is CanvasItem:
			child.visible = child.name == view_name
	if previous != &"" and previous != view_name:
		_animate_in(get_node(NodePath(view_name)))
	for button in _button_group.get_buttons():
		button.set_pressed_no_signal(StringName(button.get_meta("view")) == view_name)
	if previous != view_name:
		view_changed.emit(view_name)


const MOTION := preload("res://scripts/ui/design/ui_motion.gd")
var _tween: Tween


func _animate_in(view: Node) -> void:
	if not (view is Control) or MOTION.reduced():
		return
	var c := view as Control
	if _tween and _tween.is_valid():
		_tween.kill()
	for other in get_children():
		if other is Control and other.has_meta("base_y"):
			other.position.y = other.get_meta("base_y")
			other.modulate.a = 1.0
	if not c.has_meta("base_y"):
		c.set_meta("base_y", c.position.y)
	var target := c.position
	target.y = c.get_meta("base_y")
	c.modulate.a = 0.0
	c.position.y = target.y + 10.0
	_tween = MOTION.tween(c)
	_tween.tween_property(c, "modulate:a", 1.0, MOTION.STANDARD)
	_tween.parallel().tween_property(c, "position:y", target.y, MOTION.STANDARD)


## Name of the view currently shown.
func current_view() -> StringName:
	for child in get_children():
		if child is CanvasItem and child.visible:
			return child.name
	return &""
