class_name BannerLane
extends RefCounted
## The centre-banner lane (Phase 23, Step 439): alert-stage and synergy
## banners share one place under the resource bar, so only one shows at a
## time; the others wait their turn instead of overlapping.

const GROUP := &"center_banners"


## True if no other banner in the lane is showing.
static func is_free(me: Node) -> bool:
	for n in me.get_tree().get_nodes_in_group(GROUP):
		if n != me and n is CanvasItem and n.visible:
			return false
	return true
