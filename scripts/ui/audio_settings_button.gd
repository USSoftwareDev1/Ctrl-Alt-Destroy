extends Button
## Header button that opens the audio settings (Phase 22, Step 430). UI only.

const PANEL := preload("res://scripts/ui/audio_settings_panel.gd")


func _ready() -> void:
	pressed.connect(open)


func open() -> void:
	var host := get_tree().current_scene if get_tree().current_scene else get_parent()
	if host.has_node(^"AudioSettings"):
		return
	PANEL.open_in(host)
