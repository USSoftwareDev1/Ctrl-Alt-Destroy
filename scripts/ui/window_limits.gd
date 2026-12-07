extends Control
## Window sizing rules for the desktop app. UI only, no simulation logic.
##
## The interface is laid out for 1920 x 1080 and scales with the window
## (Project Settings → Display → Window → Stretch). Below a certain size the
## scaled text becomes unreadable, so the window is not allowed to shrink past
## min_window_size.

## Smallest size the window can be resized to, in screen pixels.
## 1280 x 720 keeps 16 px interface text at about 11 px on screen.
@export var min_window_size := Vector2i(1280, 720)


func _ready() -> void:
	apply_min_size()


## Applies min_window_size, reduced if needed so it never exceeds the usable
## area of the screen the window is on.
func apply_min_size() -> void:
	var window := get_window()
	var usable := DisplayServer.screen_get_usable_rect(window.current_screen).size
	window.min_size = Vector2i(mini(min_window_size.x, usable.x), mini(min_window_size.y, usable.y))
