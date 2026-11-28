extends SceneTree
## Render the vault and a dial for checking the look:
##   xvfb-run godot --path . --resolution 540x1170 --script tools/look.gd -- --level=21 --out=look.png

var opts := {}
var frames := 0


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		opts[kv[0]] = kv[1] if kv.size() > 1 else "1"
	var root := Node3D.new()
	get_root().add_child(root)
	var v := Vault.new()
	root.add_child(v)
	v.build()
	var def := Levels.level("montreal", int(opts.get("level", "21")))
	var b := Rules.from_def(def)
	var d := Dial.new()
	v.dial_anchor.add_child(d)
	d.build(b, load("res://assets/fonts/Limelight-Regular.ttf"))
	d.set_hub_text("7")
	v.set_spokes(b.S)


func _process(_delta: float) -> bool:
	frames += 1
	if frames == 10:
		get_root().get_texture().get_image().save_png(opts.get("out", "look.png"))
		return true
	return false
