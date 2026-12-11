extends RefCounted
## Keeps every gameplay config resource (config/*.tres) in memory for the
## whole session (Phase 21 audit, bugs B2/B3).
##
## Godot keeps a loaded resource in its cache only while something references
## it. Most systems read their config with load(path) and let it go, so each
## read re-parsed the file from disk (about 0.45 ms, many times per simulated
## hour), and changes made in memory (the Simulation Laboratory's
## coefficients) were lost at the next load(). Holding the resources here
## makes every load(path) return the same object: fast, and edits stick for
## the session. Values are unchanged; the files on disk are never written.
##
## SimClock (the first autoload) calls hold_all() in _ready().

const CONFIG_DIR := "res://config"

static var _held: Array = []


static func hold_all() -> int:
	if not _held.is_empty():
		return _held.size()
	for f in DirAccess.get_files_at(CONFIG_DIR):
		# exported builds list resources with a .remap suffix
		var name := f.trim_suffix(".remap")
		if name.get_extension() == "tres":
			var res: Resource = load(CONFIG_DIR.path_join(name))
			if res:
				_held.append(res)
	return _held.size()


static func held_count() -> int:
	return _held.size()
