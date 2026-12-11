extends RefCounted
## Analysis of automated campaigns (Phase 21, Steps 409–416). Pure functions
## over the records sim_campaign.gd produces, so they work on any set of
## results (a live batch, or a results file read back later).
##
## A campaign counts as a win when its ending is a victory or the secret
## ending (outcome kinds "victory" and "secret"); defeats, stalemates and
## unfinished campaigns are not wins.

## Thresholds (provisional; editable here).
const RARE_SHARE := 0.05          # bought in fewer than 5% of campaigns (Step 413)
const COMBO_MIN_CAMPAIGNS := 5    # a pair must occur in at least this many campaigns (Step 414)
const COMBO_MIN_LIFT := 0.25      # … and win at least 25 points above the overall rate
const COMBO_MIN_RATE := 0.5       # … and win at least half the time


static func is_win(r: Dictionary) -> bool:
	return String(r.get("kind", "")) in ["victory", "secret"]


## Step 410: win rates by one field ("difficulty", "archetype", "playstyle"):
## [{"key", "campaigns", "wins", "rate"}], sorted by key.
static func win_rates(results: Array, field: String) -> Array:
	var groups := {}
	for r in results:
		var k := String(r.get(field, ""))
		if not groups.has(k):
			groups[k] = [0, 0]
		groups[k][0] += 1
		if is_win(r):
			groups[k][1] += 1
	var keys := groups.keys()
	keys.sort()
	return keys.map(func(k): return {"key": k, "campaigns": groups[k][0], "wins": groups[k][1], "rate": float(groups[k][1]) / groups[k][0]})


static func overall_win_rate(results: Array) -> float:
	return 0.0 if results.is_empty() else float(results.filter(func(r): return is_win(r)).size()) / results.size()


## How often each ending happened: {outcome id: count}.
static func outcome_counts(results: Array) -> Dictionary:
	var out := {}
	for r in results:
		var k := String(r.get("outcome", "unfinished"))
		out[k] = int(out.get(k, 0)) + 1
	return out


## Steps 411–412: per upgrade id (all of `all_ids`, bought or not):
## [{"id", "campaigns" (bought in), "share", "avg_day" (-1 if never)}],
## most often bought first.
static func upgrade_stats(results: Array, all_ids: PackedStringArray) -> Array:
	var bought := {}
	var days := {}
	for id in all_ids:
		bought[id] = 0
		days[id] = 0.0
	for r in results:
		var seen := {}
		for p in r.get("purchases", []):
			var id := String(p.id)
			if seen.has(id):
				continue
			seen[id] = true
			bought[id] = int(bought.get(id, 0)) + 1
			days[id] = float(days.get(id, 0.0)) + float(p.day)
	var out := []
	var n := maxi(1, results.size())
	for id in bought:
		out.append({"id": id, "campaigns": bought[id], "share": float(bought[id]) / n, "avg_day": float(days[id]) / bought[id] if bought[id] > 0 else -1.0})
	out.sort_custom(func(a, b): return a.campaigns > b.campaigns or (a.campaigns == b.campaigns and a.id < b.id))
	return out


## Step 413: upgrades bought in fewer than RARE_SHARE of campaigns (never-bought first).
static func rarely_selected(stats: Array, share: float = RARE_SHARE) -> Array:
	var out := stats.filter(func(s): return s.share < share)
	out.sort_custom(func(a, b): return a.campaigns < b.campaigns or (a.campaigns == b.campaigns and a.id < b.id))
	return out


## Step 414: pairs of upgrades owned together in at least COMBO_MIN_CAMPAIGNS
## campaigns whose win rate is abnormally high: at least COMBO_MIN_RATE and
## COMBO_MIN_LIFT above the overall rate. [{"a", "b", "campaigns", "wins",
## "rate", "lift"}], best first.
static func strong_combinations(results: Array, min_campaigns: int = COMBO_MIN_CAMPAIGNS, min_lift: float = COMBO_MIN_LIFT, min_rate: float = COMBO_MIN_RATE) -> Array:
	var overall := overall_win_rate(results)
	var pairs := {}
	for r in results:
		var ids := {}
		for p in r.get("purchases", []):
			ids[String(p.id)] = true
		var list: Array = ids.keys()
		list.sort()
		var win := is_win(r)
		for i in list.size():
			for j in range(i + 1, list.size()):
				var key: String = list[i] + "|" + list[j]
				if not pairs.has(key):
					pairs[key] = [0, 0]
				pairs[key][0] += 1
				if win:
					pairs[key][1] += 1
	var out := []
	for key in pairs:
		var c: int = pairs[key][0]
		if c < min_campaigns:
			continue
		var rate := float(pairs[key][1]) / c
		if rate >= min_rate and rate - overall >= min_lift:
			out.append({"a": key.get_slice("|", 0), "b": key.get_slice("|", 1), "campaigns": c, "wins": pairs[key][1], "rate": rate, "lift": rate - overall})
	out.sort_custom(func(x, y): return x.lift > y.lift or (x.lift == y.lift and x.campaigns > y.campaigns))
	return out


## Step 415: every campaign with an error, an invalid state, or that never
## finished: [{"seed", "difficulty", "archetype", "playstyle", "problem"}].
static func problems(results: Array) -> Array:
	var out := []
	for r in results:
		var base := {"seed": r.get("seed", 0), "difficulty": r.get("difficulty", ""), "archetype": r.get("archetype", ""), "playstyle": r.get("playstyle", "")}
		for e in r.get("errors", []):
			var x := base.duplicate()
			x.problem = String(e)
			out.append(x)
		if String(r.get("outcome", "")) == "unfinished" and r.get("errors", []).is_empty():
			var x := base.duplicate()
			x.problem = "unfinished: no ending within %d days" % int(r.get("max_days", r.get("days", 0)))
			out.append(x)
	return out


## Average campaign length in days (all campaigns).
static func average_days(results: Array) -> float:
	if results.is_empty():
		return 0.0
	var t := 0.0
	for r in results:
		t += float(r.get("days", 0))
	return t / results.size()


# ---- CSV (Step 416) ------------------------------------------------------------------

static func csv_cell(v: Variant) -> String:
	var s := str(v)
	if typeof(v) == TYPE_FLOAT:
		s = str(snappedf(v, 0.0001))
	if s.contains(",") or s.contains("\"") or s.contains("\n"):
		s = "\"" + s.replace("\"", "\"\"") + "\""
	return s


static func to_csv(header: Array, rows: Array) -> String:
	var lines := PackedStringArray([",".join(PackedStringArray(header.map(func(h): return csv_cell(h))))])
	for row in rows:
		lines.append(",".join(PackedStringArray(row.map(func(c): return csv_cell(c)))))
	return "\n".join(lines) + "\n"


## Writes campaigns.csv, win_rates.csv, upgrades.csv, combinations.csv and
## problems.csv into `dir`. Returns the paths written.
static func export_csv(results: Array, all_ids: PackedStringArray, dir: String) -> PackedStringArray:
	DirAccess.make_dir_recursive_absolute(dir)
	var files := {}
	files["campaigns.csv"] = to_csv(["seed", "difficulty", "archetype", "playstyle", "start", "outcome", "kind", "win", "days", "upgrades_bought", "purchases", "decisions", "global_collapse", "global_ai_influence", "trace", "integrity", "score", "errors"],
		results.map(func(r): return [r.get("seed", 0), r.get("difficulty", ""), r.get("archetype", ""), r.get("playstyle", ""), r.get("start", ""), r.get("outcome", ""), r.get("kind", ""), is_win(r), r.get("days", 0), r.get("purchases", []).size(),
			" ".join(PackedStringArray(r.get("purchases", []).map(func(p): return "%s@%d" % [p.id, int(p.day)]))), r.get("decisions", 0),
			r.get("final", {}).get("global_collapse", 0.0), r.get("final", {}).get("global_ai_influence", 0.0), r.get("final", {}).get("trace", 0.0), r.get("final", {}).get("integrity", 0.0), r.get("final", {}).get("score", 0),
			"; ".join(PackedStringArray(r.get("errors", [])))]))
	var wr := []
	for field in ["difficulty", "archetype", "playstyle"]:
		for g in win_rates(results, field):
			wr.append([field, g.key if g.key != "" else "(none)", g.campaigns, g.wins, g.rate])
	files["win_rates.csv"] = to_csv(["group", "value", "campaigns", "wins", "win_rate"], wr)
	var us := upgrade_stats(results, all_ids)
	files["upgrades.csv"] = to_csv(["upgrade", "campaigns_bought", "share", "average_day", "rarely_selected"], us.map(func(s): return [s.id, s.campaigns, s.share, s.avg_day, s.share < RARE_SHARE]))
	files["combinations.csv"] = to_csv(["upgrade_a", "upgrade_b", "campaigns", "wins", "win_rate", "lift"], strong_combinations(results).map(func(c): return [c.a, c.b, c.campaigns, c.wins, c.rate, c.lift]))
	files["problems.csv"] = to_csv(["seed", "difficulty", "archetype", "playstyle", "problem"], problems(results).map(func(p): return [p.seed, p.difficulty, p.archetype, p.playstyle, p.problem]))
	var out := PackedStringArray()
	for name in files:
		var f := FileAccess.open(dir.path_join(name), FileAccess.WRITE)
		if f:
			f.store_string(files[name])
			f.close()
			out.append(dir.path_join(name))
	return out
