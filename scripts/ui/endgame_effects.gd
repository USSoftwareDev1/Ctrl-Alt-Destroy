extends CanvasModulate
## Endgame presentation (Steps 345–346), UI only. When the endgame begins the
## whole interface shifts slightly toward red over a few seconds. The endgame
## impact, the announcement and the endgame soundtrack layer are played by the
## AudioManager (Phase 22), which replaced the tones this node used to
## synthesise. Changes nothing in the simulation.

## Tint over the whole interface once the endgame has begun.
@export var endgame_tint: Color = Color(1.0, 0.86, 0.84)
## Seconds the colour shift takes (real time; presentation only).
@export var fade_seconds: float = 2.5
var _endgame: Node


func _ready() -> void:
	color = Color.WHITE
	_endgame = get_node_or_null(^"/root/Endgame")
	if _endgame:
		_endgame.endgame_started.connect(_on_endgame_started)
		if _endgame.is_active():
			color = endgame_tint
	var p := get_node_or_null(^"/root/Player")
	if p:
		p.player_reset.connect(func(): color = Color.WHITE)


func _on_endgame_started() -> void:
	var tw := create_tween()
	tw.tween_property(self, "color", endgame_tint, fade_seconds)

