extends Resource
## Editable initial values for the player's stolen AI: every new PlayerState
## starts with these. The values live in res://config/player_config.tres; the
## defaults below are used only if that file is missing.

## Spendable research and upgrade currency at the start (0 or more).
@export_range(0.0, 1000.0, 0.1, "or_greater") var start_data: float = 100.0
## Capacity for active AI abilities at the start (0 or more).
@export_range(0.0, 1000.0, 0.1, "or_greater") var start_compute: float = 100.0
## Energy available to sustain the AI at the start (0 or more).
@export_range(0.0, 1000.0, 0.1, "or_greater") var start_energy: float = 100.0
## Operational health of the AI at the start (percent, 0–100).
@export_range(0.0, 100.0, 0.1) var start_ai_integrity: float = 100.0
## Visibility of the player's activity at the start (percent, 0–100).
@export_range(0.0, 100.0, 0.1) var start_exposure: float = 0.0

@export_group("Income")
## Data points added every simulated hour.
@export var data_per_hour: float = 1.0

@export_group("History")
## Most resource changes kept in the history log; older ones are dropped
## (0 = keep everything).
@export_range(0, 100000, 1) var history_limit: int = 1000
## Also print each logged change to Godot's Output panel.
@export var print_history: bool = true
