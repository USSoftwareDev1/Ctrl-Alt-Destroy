extends RefCounted
## World map data: every country, with a unique id and its border shapes.
##
## Pure data, no interface code. Loads data/world/countries.json (converted from
## Natural Earth 1:110m, public domain). Each country has:
##   id         unique identifier, the Natural Earth ADM0_A3 code ("FRA", "JPN"...)
##   name       display name
##   iso_a2     two-letter ISO code ("" if none)
##   continent  continent name
##   shapes     Array of {"outer": PackedVector2Array, "holes": Array[PackedVector2Array]},
##              points are (longitude, latitude) in degrees
##   bbox       Rect2 around all shapes, in degrees
##
## Countries are combined into gameplay regions, the "map countries" players
## select (membership in data/world/regions.json, descriptive info in
## data/world/country_info.json). Each region has:
##   id         unique identifier ("USA", "CENTAM", "NORDIC"...)
##   name       display name
##   region     geographic region ("Western Europe", "Southeast Asia"...)
##   continent  continent ("Europe", "Asia"...)
##   members    PackedStringArray of country ids
##   outlines   Array[PackedVector2Array]: the merged outer border(s) of all
##              members, with internal borders removed (lon, lat)
##   bbox       Rect2 around all members, in degrees
## Every country belongs to exactly one region; a country missing from the
## grouping file becomes its own region.

const DEFAULT_PATH := "res://data/world/countries.json"
const DEFAULT_REGIONS_PATH := "res://data/world/regions.json"
const DEFAULT_INFO_PATH := "res://data/world/country_info.json"

## All countries, sorted by id.
var countries: Array[Dictionary] = []
## All gameplay regions, in the order of the grouping file.
var regions: Array[Dictionary] = []
var _by_id := {}
var _region_by_id := {}
var _region_of_country := {}
## Countries ordered smallest-first, so enclaves (e.g. Lesotho in South Africa) win lookups.
var _smallest_first: Array[Dictionary] = []


## Loads countries and their region grouping. Returns null (and reports an
## error) if the country file is missing or malformed. If the grouping file is
## missing, every country becomes its own region.
static func load_from(path: String = DEFAULT_PATH, regions_path: String = DEFAULT_REGIONS_PATH, info_path: String = DEFAULT_INFO_PATH):
	var data = _load_countries(path)
	if data:
		data._build_regions(regions_path)
		data._apply_info(info_path)
	return data


## Attaches name, geographic region and continent from the info file to each
## map country. Reports missing, unknown or duplicate entries.
func _apply_info(path: String) -> void:
	if not FileAccess.file_exists(path):
		push_error("WorldMapData: cannot open %s; map countries keep fallback names" % path)
		return
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(parsed) != TYPE_DICTIONARY or not parsed.has("countries"):
		push_error("WorldMapData: %s is not a valid country info file" % path)
		return
	var seen := {}
	for e in parsed.countries:
		var id := String(e.get("id", ""))
		if not _region_by_id.has(id):
			push_error("WorldMapData: %s has unknown map country id '%s'" % [path, id])
			continue
		if seen.has(id):
			push_error("WorldMapData: %s lists '%s' twice" % [path, id])
			continue
		seen[id] = true
		var r: Dictionary = _region_by_id[id]
		r.name = String(e.get("name", r.name))
		r.region = String(e.get("region", ""))
		r.continent = String(e.get("continent", ""))
	for r in regions:
		if not seen.has(r.id):
			push_error("WorldMapData: map country %s is missing from %s" % [r.id, path])


static func _load_countries(path: String):
	if not FileAccess.file_exists(path):
		push_error("WorldMapData: cannot open %s" % path)
		return null
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(parsed) != TYPE_DICTIONARY or not parsed.has("countries"):
		push_error("WorldMapData: %s is not a valid country file" % path)
		return null
	var data = load("res://scripts/world/world_map_data.gd").new()
	for entry in parsed.countries:
		var c := _read_country(entry)
		if c.is_empty():
			continue
		if data._by_id.has(c.id):
			push_error("WorldMapData: duplicate country id %s" % c.id)
			continue
		data.countries.append(c)
		data._by_id[c.id] = c
	data.countries.sort_custom(func(a, b): return a.id < b.id)
	data._smallest_first = data.countries.duplicate()
	data._smallest_first.sort_custom(func(a, b): return a.bbox.get_area() < b.bbox.get_area())
	return data


## Number of countries loaded.
func get_count() -> int:
	return countries.size()


## All country ids, sorted.
func get_ids() -> PackedStringArray:
	var ids := PackedStringArray()
	for c in countries:
		ids.append(c.id)
	return ids


func has_country(id: String) -> bool:
	return _by_id.has(id)


## The country with this id, or an empty Dictionary.
func get_country(id: String) -> Dictionary:
	return _by_id.get(id, {})


## Number of regions.
func get_region_count() -> int:
	return regions.size()


## All region ids, in grouping-file order.
func get_region_ids() -> PackedStringArray:
	var ids := PackedStringArray()
	for r in regions:
		ids.append(r.id)
	return ids


func has_region(id: String) -> bool:
	return _region_by_id.has(id)


## The region with this id, or an empty Dictionary.
func get_region(id: String) -> Dictionary:
	return _region_by_id.get(id, {})


## Finds map countries by name, best matches first (up to `limit`).
## Matches the map country's name or identifier, and the names of the real
## countries inside it, ignoring upper/lower case. So "germany" finds Central
## Europe. Each result is {"id", "name", "via", "score"}: via is the real
## country's name when the match came from a member ("" otherwise).
## Ranking: exact name 100, name starts with the text 80, a word in the name
## starts with it 60, name contains it 40; member matches score 5 less;
## an exact identifier scores 90. Ties are sorted by name.
func search(query: String, limit: int = 8) -> Array[Dictionary]:
	var q := query.strip_edges().to_lower()
	var results: Array[Dictionary] = []
	if q.is_empty():
		return results
	for r in regions:
		var best := _match_score(r.name, q)
		var via := ""
		if String(r.id).to_lower() == q and best < 90:
			best = 90
		for cid in r.members:
			var cname: String = _by_id[cid].name
			var s := _match_score(cname, q)
			if s >= 0:
				s -= 5
			if s > best:
				best = s
				via = cname
		if best >= 0:
			results.append({"id": r.id, "name": r.name, "via": via, "score": best})
	results.sort_custom(func(a, b): return a.score > b.score or (a.score == b.score and a.name < b.name))
	if results.size() > limit:
		results.resize(limit)
	return results


static func _match_score(name: String, q: String) -> int:
	var n := name.to_lower()
	if n == q:
		return 100
	if n.begins_with(q):
		return 80
	for word in n.split(" ", false):
		if word.trim_prefix("(").begins_with(q):
			return 60
	if n.contains(q):
		return 40
	return -1


## Id of the region a country belongs to, or "".
func region_of_country(country_id: String) -> String:
	return _region_of_country.get(country_id, "")


## Id of the region covering this (longitude, latitude), or "" for sea.
func region_at(lon_lat: Vector2) -> String:
	return region_of_country(country_at(lon_lat))


## Id of the country covering this (longitude, latitude), or "" for sea.
func country_at(lon_lat: Vector2) -> String:
	for c in _smallest_first:
		if not c.bbox.has_point(lon_lat):
			continue
		for s in c.shapes:
			if Geometry2D.is_point_in_polygon(lon_lat, s.outer):
				var in_hole := false
				for h in s.holes:
					if Geometry2D.is_point_in_polygon(lon_lat, h):
						in_hole = true
						break
				if not in_hole:
					return c.id
	return ""


func _build_regions(path: String) -> void:
	var groups: Array = []
	if FileAccess.file_exists(path):
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
		if typeof(parsed) == TYPE_DICTIONARY and parsed.has("regions"):
			groups = parsed.regions
		else:
			push_error("WorldMapData: %s is not a valid region file" % path)
	else:
		push_error("WorldMapData: cannot open %s; each country becomes its own region" % path)
	for g in groups:
		var id := String(g.get("id", ""))
		if id.is_empty() or _region_by_id.has(id):
			push_error("WorldMapData: missing or duplicate region id '%s'" % id)
			continue
		var members := PackedStringArray()
		for m in g.get("members", []):
			var cid := String(m)
			if not _by_id.has(cid):
				push_error("WorldMapData: region %s lists unknown country %s" % [id, cid])
			elif _region_of_country.has(cid):
				push_error("WorldMapData: country %s is in both %s and %s" % [cid, _region_of_country[cid], id])
			else:
				members.append(cid)
		if members.is_empty():
			continue
		_add_region(id, String(g.get("name", id)), members)
	for c in countries:
		if not _region_of_country.has(c.id):
			_add_region(c.id, c.name, PackedStringArray([c.id]))


func _add_region(id: String, display_name: String, members: PackedStringArray) -> void:
	var bbox := Rect2()
	var polys: Array[PackedVector2Array] = []
	for i in members.size():
		var c: Dictionary = _by_id[members[i]]
		bbox = c.bbox if i == 0 else bbox.merge(c.bbox)
		for s in c.shapes:
			polys.append(s.outer)
		_region_of_country[members[i]] = id
	var region := {"id": id, "name": display_name, "region": "", "continent": "", "members": members, "outlines": _merge_outlines(polys), "bbox": bbox}
	regions.append(region)
	_region_by_id[id] = region


## Unions touching polygons so shared internal borders disappear. Returns the
## outer outlines plus any real holes (tiny slivers from rounding are dropped).
static func _merge_outlines(polys: Array[PackedVector2Array]) -> Array[PackedVector2Array]:
	var outers: Array[PackedVector2Array] = []
	var holes: Array[PackedVector2Array] = []
	for p in polys:
		var current := p
		var merged_any := true
		while merged_any:
			merged_any = false
			for i in outers.size():
				var res := Geometry2D.merge_polygons(outers[i], current)
				var res_outers := res.filter(func(q): return not Geometry2D.is_polygon_clockwise(q))
				if res_outers.size() == 1:
					current = res_outers[0]
					for q in res:
						if Geometry2D.is_polygon_clockwise(q) and _area(q) > 0.05:
							holes.append(q)
					outers.remove_at(i)
					merged_any = true
					break
		outers.append(current)
	var out: Array[PackedVector2Array] = []
	out.append_array(outers)
	# Keep only holes no member covers (a gap between two members may be filled by a third).
	for h in holes:
		var probe := _inside_point(h)
		var covered := false
		for p in polys:
			if Geometry2D.is_point_in_polygon(probe, p):
				covered = true
				break
		if not covered:
			out.append(h)
	return out


## A point guaranteed to be inside the polygon (centre of its largest triangle).
static func _inside_point(poly: PackedVector2Array) -> Vector2:
	var tri := Geometry2D.triangulate_polygon(poly)
	var best := poly[0]
	var best_a := -1.0
	for i in range(0, tri.size(), 3):
		var a := poly[tri[i]]
		var b := poly[tri[i + 1]]
		var c := poly[tri[i + 2]]
		var area := absf((b - a).cross(c - a))
		if area > best_a:
			best_a = area
			best = (a + b + c) / 3.0
	return best


static func _area(poly: PackedVector2Array) -> float:
	var a := 0.0
	for i in poly.size():
		a += poly[i].cross(poly[(i + 1) % poly.size()])
	return absf(a) * 0.5


static func _read_country(entry: Dictionary) -> Dictionary:
	var id := String(entry.get("id", ""))
	if id.is_empty():
		return {}
	var shapes: Array[Dictionary] = []
	var bbox := Rect2()
	var first := true
	for s in entry.get("shapes", []):
		var outer := _points(s.get("outer", []))
		if outer.size() < 3:
			continue
		var holes: Array[PackedVector2Array] = []
		for h in s.get("holes", []):
			var hp := _points(h)
			if hp.size() >= 3:
				holes.append(hp)
		shapes.append({"outer": outer, "holes": holes})
		for p in outer:
			if first:
				bbox = Rect2(p, Vector2.ZERO)
				first = false
			else:
				bbox = bbox.expand(p)
	if shapes.is_empty():
		return {}
	return {
		"id": id,
		"name": String(entry.get("name", id)),
		"iso_a2": String(entry.get("iso_a2", "")),
		"continent": String(entry.get("continent", "")),
		"shapes": shapes,
		"bbox": bbox.grow(0.001),
	}


static func _points(list: Array) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for p in list:
		pts.append(Vector2(float(p[0]), float(p[1])))
	return pts
