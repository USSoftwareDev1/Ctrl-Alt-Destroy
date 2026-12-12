class_name UiPriority
extends RefCounted
## Notification priority (Phase 23, Step 440): every terminal notification is
## ordinary, important or critical. One central rule, so the terminal filter,
## the toasts and their styling always agree. Priority is also shown by a
## glyph, never by colour alone:  · ordinary   ▲ important   ◆ critical.

const ORDINARY := 0
const IMPORTANT := 1
const CRITICAL := 2
const NAMES := ["ordinary", "important", "critical"]
const GLYPHS := ["·", "▲", "◆"]

const CRITICAL_KINDS := ["outcome", "endgame", "final_warning"]
const IMPORTANT_KINDS := ["malfunction", "synergy", "conflict", "world_event", "opposition", "ai_rebirth", "archetype", "ai_dialogue", "alert"]


## The priority of an Intel notification (a Dictionary with "kind", "text"
## and optional "major", "critical", "priority").
static func of(n: Dictionary) -> int:
	if n.has("priority"):
		return clampi(int(n.priority), ORDINARY, CRITICAL)
	var kind := String(n.get("kind", ""))
	if bool(n.get("critical", false)) or CRITICAL_KINDS.has(kind):
		return CRITICAL
	if bool(n.get("major", false)) or IMPORTANT_KINDS.has(kind):
		return IMPORTANT
	return ORDINARY
