extends Control
## A small ring gauge (Phase 23, visual-first pass): a glyph in the middle and
## an arc that fills from 0 to 100, in its own colour. Used in the header for
## global collapse and stability. Presentation only.

const GLYPHS := preload("res://scripts/ui/design/ui_glyphs.gd")

var glyph := "stability"
var color := Color(0.24, 0.86, 0.95)
var value := 0.0:
	set(v):
		if not is_equal_approx(v, value):
			value = v
			queue_redraw()


func _init() -> void:
	custom_minimum_size = Vector2(28, 28)
	size = Vector2(28, 28)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var c := size / 2.0
	var r := minf(size.x, size.y) * 0.5 - 2.0
	draw_arc(c, r, 0, TAU, 40, Color(UiTokens.LINE.r, UiTokens.LINE.g, UiTokens.LINE.b, 0.9), 3.0, true)
	var frac := clampf(value / 100.0, 0.0, 1.0)
	if frac > 0.0:
		draw_arc(c, r, -PI / 2.0, -PI / 2.0 + TAU * frac, 40, Color(color.r, color.g, color.b, 0.3), 6.0, true)
		draw_arc(c, r, -PI / 2.0, -PI / 2.0 + TAU * frac, 40, color, 3.0, true)
	GLYPHS.draw(self, glyph, c, r * 0.55, color, 1.4)
