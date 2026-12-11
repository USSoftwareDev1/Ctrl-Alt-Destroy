extends SceneTree
## The Simulation Laboratory's headless worker (Phase 21, Step 403). Runs
## automated campaigns with no interface:
##   godot --headless --path <project> --script res://scripts/tools/sim_lab_cli.gd -- --job <job.json> --out <results.json>
## job.json: {"balance": "<balance file or empty>", "campaigns": [spec, …]}
## (spec as in sim_campaign.gd). Writes the records as JSON to --out (also
## after every campaign, so progress can be followed) and prints
## "LAB <done>/<total>" lines. Exit code 0, or 1 if the job can't be read.

const SIM := preload("res://scripts/simulation/lab/sim_campaign.gd")
const BALANCE := preload("res://scripts/simulation/lab/balance_config.gd")


func _init() -> void:
	await process_frame
	await process_frame
	var args := OS.get_cmdline_user_args()
	var job_path := _arg(args, "--job")
	var out_path := _arg(args, "--out")
	var job = JSON.parse_string(FileAccess.get_file_as_string(job_path)) if FileAccess.file_exists(job_path) else null
	if typeof(job) != TYPE_DICTIONARY or out_path == "":
		printerr("sim_lab_cli: need --job <file> and --out <file>")
		quit(1)
		return
	var balance := String(job.get("balance", ""))
	if balance != "":
		var r: Dictionary = BALANCE.new(self).import_file(balance)
		print("LAB balance: %d applied, %d unknown" % [r.applied, r.unknown.size()])
	var specs: Array = job.get("campaigns", [])
	var results := []
	for i in specs.size():
		results.append(SIM.run(specs[i], root))
		_write(out_path, results, specs.size())
		print("LAB %d/%d" % [i + 1, specs.size()])
	quit(0)


static func _arg(args: PackedStringArray, name: String) -> String:
	var i := args.find(name)
	return args[i + 1] if i >= 0 and i + 1 < args.size() else ""


static func _write(path: String, results: Array, total: int) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"total": total, "done": results.size(), "results": results}))
		f.close()
