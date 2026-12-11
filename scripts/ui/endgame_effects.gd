extends CanvasModulate
## Endgame presentation (Steps 345–346), UI only. When the endgame begins the
## whole interface shifts slightly toward red over a few seconds, and a short,
## low two-tone cue plays (synthesised here: the game has no audio assets yet;
## the audio system comes later). Changes nothing in the simulation.

## Tint over the whole interface once the endgame has begun.
@export var endgame_tint: Color = Color(1.0, 0.86, 0.84)
## Seconds the colour shift takes (real time; presentation only).
@export var fade_seconds: float = 2.5
## The cue: two descending tones (Hz), each this long (s), at this volume (dB).
@export var cue_tones: PackedFloat32Array = [196.0, 146.83]
@export var cue_tone_seconds: float = 0.45
@export var cue_volume_db: float = -10.0

var player: AudioStreamPlayer
var _endgame: Node


func _ready() -> void:
	color = Color.WHITE
	player = AudioStreamPlayer.new()
	player.name = "EndgameCue"
	player.volume_db = cue_volume_db
	player.stream = make_cue()
	add_child(player)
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
	player.play()


## A short cue: each tone a sine with a soft attack and release, 16-bit mono.
func make_cue() -> AudioStreamWAV:
	var rate := 22050
	var data := PackedByteArray()
	for f in cue_tones:
		var n := int(rate * cue_tone_seconds)
		for i in n:
			var env := minf(1.0, i / (rate * 0.02)) * minf(1.0, (n - i) / (rate * 0.15))
			var s := int(clampf(sin(TAU * f * i / rate) * 0.5 * env, -1.0, 1.0) * 32767.0)
			data.append(s & 0xFF)
			data.append((s >> 8) & 0xFF)
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.stereo = false
	w.data = data
	return w
