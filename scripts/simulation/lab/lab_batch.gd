extends RefCounted
## A batch of automated campaigns run in parallel headless workers (Phase 21,
## Step 408). Each campaign gets its own seed (first_seed, first_seed + 1, …)
## and the combinations of the chosen difficulties, archetypes and playstyles
## are spread evenly over the campaigns. The specs are dealt to `workers`
## separate headless Godot processes (scripts/tools/sim_lab_cli.gd); call
## poll() regularly to follow them. Results, and the job files, go in a run
## folder under user://lab/runs/.

const CLI := "res://scripts/tools/sim_lab_cli.gd"
const RUNS_DIR := "user://lab/runs"

var specs: Array = []
var run_dir := ""
var pids: Array = []
var outs: Array = []          # result file per worker
var counts: Array = []        # campaigns per worker
var results: Array = []
var finished := false
var cancelled := false
var started_ms := 0


## The campaign specs for a batch.
static func make_specs(count: int, first_seed: int, difficulties: Array, archetypes: Array, playstyles: Array, max_days: int) -> Array:
	var out := []
	if difficulties.is_empty() or archetypes.is_empty() or playstyles.is_empty():
		return out
	for i in count:
		var nd := difficulties.size()
		var na := archetypes.size()
		out.append({"seed": first_seed + i, "difficulty": difficulties[i % nd], "archetype": archetypes[(i / nd) % na],
			"playstyle": playstyles[(i / (nd * na)) % playstyles.size()], "max_days": max_days})
	return out


## Starts the workers. `balance_path` (optional) is a balance file every
## worker imports first. Returns the number of workers started.
func start(batch_specs: Array, workers: int, balance_path: String = "", dir: String = "") -> int:
	specs = batch_specs
	run_dir = dir if dir != "" else RUNS_DIR.path_join(Time.get_datetime_string_from_system(false, true).replace(":", "").replace(" ", "_").replace("-", ""))
	DirAccess.make_dir_recursive_absolute(run_dir)
	started_ms = Time.get_ticks_msec()
	var n := clampi(workers, 1, maxi(1, specs.size()))
	for w in n:
		var mine := []
		for i in range(w, specs.size(), n):
			mine.append(specs[i])
		var job := run_dir.path_join("job_%d.json" % w)
		var out := run_dir.path_join("result_%d.json" % w)
		var f := FileAccess.open(job, FileAccess.WRITE)
		f.store_string(JSON.stringify({"balance": ProjectSettings.globalize_path(balance_path) if balance_path != "" else "", "campaigns": mine}))
		f.close()
		var pid := OS.create_process(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--script", CLI,
			"--", "--job", ProjectSettings.globalize_path(job), "--out", ProjectSettings.globalize_path(out)])
		pids.append(pid)
		outs.append(out)
		counts.append(mine.size())
	return pids.filter(func(p): return p > 0).size()


## Campaigns finished so far (from the workers' result files).
func done_count() -> int:
	var n := 0
	for i in outs.size():
		n += _read(outs[i]).size()
	return n


## Checks the workers; when all have stopped, gathers the results (a worker
## that stopped early leaves its missing campaigns recorded as problems).
## Returns true once finished.
func poll() -> bool:
	if finished:
		return true
	for pid in pids:
		if pid > 0 and OS.is_process_running(pid):
			return false
	results = []
	for i in outs.size():
		var got := _read(outs[i])
		results.append_array(got)
		var mine := []
		for j in range(i, specs.size(), outs.size()):
			mine.append(specs[j])
		for k in range(got.size(), mine.size()):
			var r: Dictionary = mine[k].duplicate()
			r.merge({"outcome": "unfinished", "kind": "", "days": 0, "purchases": [], "final": {}, "errors": ["the headless worker stopped before finishing this campaign" + (" (cancelled)" if cancelled else "")]}, true)
			results.append(r)
	results.sort_custom(func(a, b): return int(a.seed) < int(b.seed))
	var f := FileAccess.open(run_dir.path_join("results.json"), FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"specs": specs.size(), "results": results}))
		f.close()
	finished = true
	return true


func cancel() -> void:
	cancelled = true
	for pid in pids:
		if pid > 0 and OS.is_process_running(pid):
			OS.kill(pid)


func elapsed_seconds() -> float:
	return (Time.get_ticks_msec() - started_ms) / 1000.0


static func _read(path: String) -> Array:
	if not FileAccess.file_exists(path):
		return []
	var d = JSON.parse_string(FileAccess.get_file_as_string(path))
	return d.get("results", []) if typeof(d) == TYPE_DICTIONARY else []
