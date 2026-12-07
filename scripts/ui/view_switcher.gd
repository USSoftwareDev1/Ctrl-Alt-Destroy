extends Control
## Shows one child view at a time inside the central display.
##
## Each navigation button names the view it opens through its "view" metadata
## (set in the Inspector under Metadata). The value must match the name of a
## child of this node. Pure UI: no simulation logic lives here.

## Container holding the navigation buttons.
@export var nav_bar: Control
## View shown when the app starts.
@export var default_view: StringName = &"WorldView"

var _button_group := ButtonGroup.new()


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
	for child in get_children():
		if child is CanvasItem:
			child.visible = child.name == view_name
	for button in _button_group.get_buttons():
		button.set_pressed_no_signal(StringName(button.get_meta("view")) == view_name)


## Name of the view currently shown.
func current_view() -> StringName:
	for child in get_children():
		if child is CanvasItem and child.visible:
			return child.name
	return &""
