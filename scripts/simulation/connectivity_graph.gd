class_name ConnectivityGraph
extends RefCounted
## Abstract connectivity graph between map countries.
##
## Pure simulation data, no interface. Each link joins two map countries and
## has a fictional weight (link strength) between weight_min and weight_max.
## It is an abstract number for gameplay, not a model of any real network or
## infrastructure. Links are undirected: A–B and B–A are the same link with
## the same weight.
##
## Which pairs are linked comes from an editable data file
## (data/world/connections.json, made from the map outlines by
## tools/build_connections.gd). Weights are drawn from the world seed, so the
## same seed always gives the same graph.

const CONFIG_PATH := "res://config/connectivity_config.tres"

var _ids := PackedStringArray()   # countries in the graph, in world order
var _weights := {}                # "A|B" (A < B) -> weight
var _neighbors := {}              # id -> Array of {"id", "weight"}, strongest first


## Builds the graph for the given countries from a links file, assigning each
## link a seeded fictional weight. Links naming unknown countries, a country
## linked to itself, and repeated links are skipped with an error.
static func build(country_ids: PackedStringArray, world_seed: int, config: Resource = null) -> RefCounted:
	if config == null:
		config = load_config()
	var g = load("res://scripts/simulation/connectivity_graph.gd").new()
	g._ids = country_ids.duplicate()
	for id in country_ids:
		g._neighbors[id] = []
	var lo: float = clampf(minf(config.weight_min, config.weight_max), 0.0, 1.0)
	var hi: float = clampf(maxf(config.weight_min, config.weight_max), 0.0, 1.0)
	for pair in read_links(config.links_path):
		var a: String = pair[0]
		var b: String = pair[1]
		if a == b or not g._neighbors.has(a) or not g._neighbors.has(b):
			push_error("ConnectivityGraph: skipping link %s–%s (unknown country or self-link)" % [a, b])
			continue
		var key := link_key(a, b)
		if g._weights.has(key):
			push_error("ConnectivityGraph: skipping repeated link %s–%s" % [a, b])
			continue
		var rng := RandomNumberGenerator.new()
		rng.seed = hash("%d:%s:%s" % [world_seed, config.seed_salt, key])
		var w := rng.randf_range(lo, hi)
		g._weights[key] = w
		g._neighbors[a].append({"id": b, "weight": w})
		g._neighbors[b].append({"id": a, "weight": w})
	for id in g._neighbors:
		g._neighbors[id].sort_custom(func(x, y): return x.weight > y.weight or (x.weight == y.weight and x.id < y.id))
	return g


## The editable settings (config/connectivity_config.tres), or defaults if missing.
static func load_config() -> Resource:
	if ResourceLoader.exists(CONFIG_PATH):
		return load(CONFIG_PATH)
	push_error("ConnectivityGraph: cannot open %s; using defaults" % CONFIG_PATH)
	return load("res://scripts/simulation/connectivity_config.gd").new()


## Reads the linked pairs from a links file: [[a, b], ...] in file order.
static func read_links(path: String) -> Array:
	var out := []
	if not FileAccess.file_exists(path):
		push_error("ConnectivityGraph: cannot open %s; no links" % path)
		return out
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(parsed) != TYPE_DICTIONARY or typeof(parsed.get("links")) != TYPE_ARRAY:
		push_error("ConnectivityGraph: %s is not a valid links file" % path)
		return out
	for l in parsed.links:
		if typeof(l) == TYPE_DICTIONARY and l.has("a") and l.has("b"):
			out.append([String(l.a), String(l.b)])
	return out


## The key used for a link: the two ids in alphabetical order, e.g. "BRA|FRA".
static func link_key(a: String, b: String) -> String:
	return (a + "|" + b) if a < b else (b + "|" + a)


## Number of links.
func get_link_count() -> int:
	return _weights.size()


## True if the two countries are directly linked.
func has_link(a: String, b: String) -> bool:
	return _weights.has(link_key(a, b))


## Strength of the link between two countries (0 if they aren't linked).
func get_weight(a: String, b: String) -> float:
	return _weights.get(link_key(a, b), 0.0)


## A country's linked countries as [{"id", "weight"}, ...], strongest first
## (copies: editing them doesn't change the graph).
func get_neighbors(id: String) -> Array:
	return _neighbors.get(id, []).map(func(n): return n.duplicate())


## Ids of a country's linked countries, strongest link first.
func get_neighbor_ids(id: String) -> PackedStringArray:
	return PackedStringArray(_neighbors.get(id, []).map(func(n): return n.id))


## Every link as [{"a", "b", "weight"}, ...], sorted by key.
func get_links() -> Array:
	var keys := _weights.keys()
	keys.sort()
	var out := []
	for k in keys:
		var p: PackedStringArray = k.split("|")
		out.append({"a": p[0], "b": p[1], "weight": _weights[k]})
	return out


## True if every country can reach every other through links.
func is_fully_connected() -> bool:
	if _ids.is_empty():
		return true
	var seen := {}
	var stack: Array = [_ids[0]]
	while not stack.is_empty():
		var n: String = stack.pop_back()
		if seen.has(n):
			continue
		seen[n] = true
		for nb in _neighbors[n]:
			if not seen.has(nb.id):
				stack.append(nb.id)
	return seen.size() == _ids.size()


## A single number summarising every link and weight (same graph = same number).
func checksum() -> int:
	var parts := PackedStringArray()
	for l in get_links():
		parts.append("%s|%s=%.6f" % [l.a, l.b, l.weight])
	return ";".join(parts).hash()
