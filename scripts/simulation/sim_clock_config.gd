extends Resource
## Editable settings for the simulation clock.
## The values live in res://config/sim_clock_config.tres; edit them there in the Inspector.

## Day the simulation starts on.
@export_range(1, 9999) var start_day: int = 1
## Hour the simulation starts at (0 to hours_per_day - 1).
@export_range(0, 23) var start_hour: int = 0
## Number of hours in one simulated day.
@export_range(1, 100) var hours_per_day: int = 24
## Real-world seconds it takes for one simulation hour to pass.
@export_range(0.01, 3600.0, 0.01, "suffix:s") var real_seconds_per_hour: float = 1.0
## Speed multipliers offered by the speed buttons, in order (1 = normal speed).
@export var speed_options: PackedFloat32Array = PackedFloat32Array([1.0, 2.0, 4.0])
## Speed the clock starts at. Should be one of speed_options.
@export_range(0.1, 100.0, 0.1) var start_speed: float = 1.0
## Print each new simulation hour to Godot's Output panel (useful while nothing on screen shows the clock).
@export var print_each_hour: bool = true
## Start each new game paused (the player picks a starting country first).
@export var start_paused: bool = true
