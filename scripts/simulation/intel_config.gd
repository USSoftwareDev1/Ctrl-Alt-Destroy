extends Resource
## Editable settings for intelligence notifications.
## The values live in res://config/intel_config.tres.

## AI influence levels (percent) that trigger a notification the first time a
## country reaches each one in a game.
@export var influence_milestones: PackedFloat32Array = PackedFloat32Array([25.0, 50.0, 75.0, 100.0])
## Notification text: the first %s is the country's name, the %d its milestone.
@export var influence_message: String = "%s has reached %d%% AI influence."
## Most notifications kept (older ones are dropped; 0 = keep everything).
@export_range(0, 100000, 1) var max_notifications: int = 500
## Also print each notification to Godot's Output panel.
@export var print_notifications: bool = true
