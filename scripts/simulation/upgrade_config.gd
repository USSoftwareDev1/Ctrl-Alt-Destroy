extends Resource
## Editable settings for the upgrade manager.
## The values live in res://config/upgrade_config.tres.

## Data file the upgrade definitions are read from.
@export_file("*.json") var upgrades_path: String = "res://data/upgrades/upgrades.json"
## Print a summary (and any problems found) to the Output panel when loading.
@export var print_summary: bool = true
## Share of an upgrade's cost (percent) returned in Data when it is devolved.
## An upgrade with a refund_value above 0 in the data file returns that
## amount instead.
@export_range(0.0, 100.0, 0.1) var refund_percent: float = 50.0
