class_name Fit
extends RefCounted
## Phones and tablets: the 3D scenes are framed for a phone held upright (the view's width fixed
## at `fov` degrees). On anything wider than PHONE (iPad, Android tablets, 16:9 phones) that would
## crop the vault at the top and bottom, so there the view's height is held at what a phone shows
## instead, and the whole scene stays in frame with room for the HUD.

const PHONE := 720.0 / 1560.0   # width / height of the phone the scenes are framed on


static func apply(cam: Camera3D, fov_w: float) -> void:
	if not cam or not is_instance_valid(cam) or not cam.is_inside_tree():
		return
	var size := cam.get_viewport().get_visible_rect().size
	var aspect := size.x / maxf(1.0, size.y)
	if aspect <= PHONE:
		cam.keep_aspect = Camera3D.KEEP_WIDTH
		cam.fov = fov_w
	else:
		cam.keep_aspect = Camera3D.KEEP_HEIGHT
		cam.fov = rad_to_deg(2.0 * atan(tan(deg_to_rad(fov_w) / 2.0) / PHONE))


## Frame `cam` now and again whenever the window changes (rotation, split view).
static func watch(cam: Camera3D, fov_w: float) -> void:
	apply(cam, fov_w)
	var vp := cam.get_viewport()
	var cb := func(): apply(cam, fov_w)
	vp.size_changed.connect(cb)
	cam.tree_exiting.connect(func():
		if vp.size_changed.is_connected(cb):
			vp.size_changed.disconnect(cb), CONNECT_ONE_SHOT)
