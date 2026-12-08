extends Button
## Debug tool: shows and hides a debug panel. Lit while the panel is open.
##
## UI only.

## The panel to show and hide.
@export var panel: Control


func _ready() -> void:
	toggle_mode = true
	focus_mode = Control.FOCUS_NONE
	if panel == null:
		disabled = true
		push_warning("DebugPanelButton: no panel assigned")
		return
	button_pressed = panel.visible
	toggled.connect(func(on: bool): panel.visible = on)
	panel.visibility_changed.connect(func(): set_pressed_no_signal(panel.visible))
