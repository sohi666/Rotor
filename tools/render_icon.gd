extends SceneTree
## xvfb-run godot --path . --resolution 1024x1024 --script tools/render_icon.gd  -> assets/icon.png
var frames := 0
var v: Vault


func _initialize() -> void:
	var r := Node3D.new()
	get_root().add_child(r)
	v = Vault.new()
	r.add_child(v)
	v.build()
	var b := Rules.from_def({"spokes": 6, "rings": ["a.b.c.", ".bd.a.", "c.a.bd"]})
	var d := Dial.new()
	v.dial_anchor.add_child(d)
	d.build(b, null)
	d.set_hub_text("")
	v.set_spokes(6)
	v.camera.keep_aspect = Camera3D.KEEP_HEIGHT
	v.camera.fov = 40.0
	v.camera.position = Vector3(0, 0, 3.55)
	v.camera.rotation = Vector3.ZERO


func _process(_d: float) -> bool:
	frames += 1
	if frames == 10:
		var img := get_root().get_texture().get_image()
		img.convert(Image.FORMAT_RGB8)
		img.save_png("res://assets/icon.png")
		return true
	return false
