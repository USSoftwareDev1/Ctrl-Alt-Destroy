extends SceneTree
## Writes themes/extinction_theme.tres (the editor's copy of the interface
## theme) from the design tokens, using ThemeBuilder. At run time UiSettings
## builds the theme itself for the chosen colour scheme, so this file only
## matters for the editor. Run: godot --headless --path . --script res://tools/build_theme.gd

const OUT := "res://themes/extinction_theme.tres"


func _init() -> void:
	var th: Theme = load("res://scripts/ui/design/theme_builder.gd").make()
	var err := ResourceSaver.save(th, OUT)
	print("build_theme: saved %s (%s)" % [OUT, error_string(err)])
	quit()
