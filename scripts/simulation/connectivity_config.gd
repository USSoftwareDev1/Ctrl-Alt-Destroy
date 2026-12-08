extends Resource
## Editable settings for the abstract connectivity graph between countries.
## The values live in res://config/connectivity_config.tres.
##
## Which countries are linked comes from links_path (a data file you can edit).
## How strongly each pair is linked is fictional: every link gets a weight
## picked from [weight_min, weight_max] by a seeded random draw, so the same
## world seed always gives the same weights.

## File listing which map countries are linked.
@export_file("*.json") var links_path: String = "res://data/world/connections.json"
## Weakest possible link strength.
@export_range(0.0, 1.0, 0.01) var weight_min: float = 0.1
## Strongest possible link strength.
@export_range(0.0, 1.0, 0.01) var weight_max: float = 1.0
## Mixed into the world seed for link weights, so they can be re-rolled
## without changing the countries' starting attributes.
@export var seed_salt: String = "connectivity"
## Print a summary of the graph to the Output panel when it is built.
@export var print_summary: bool = true
