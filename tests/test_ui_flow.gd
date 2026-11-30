extends SceneTree
## godot --headless --script tests/test_ui_flow.gd
## Screen-to-screen flows that once touched UI nodes from a screen already closed (a crash on iOS
## release builds, only an error in debug): two Safecrackers in one session, and the level HUD
## after leaving a level. Fails on any "freed" script error in the output (checked by CI's grep)
## or when a stored UI reference still points at a freed node.

var main: Node
var errors := []


class Catch extends Logger:
	var out: Array
	func _init(o: Array) -> void:
		out = o
	func _log_error(function: String, file: String, line: int, code: String, rationale: String, editor_notify: bool, error_type: int, script_backtrace: Array[ScriptBacktrace]) -> void:
		out.append("%s %s" % [code, rationale])
	func _log_message(message: String, error: bool) -> void:
		if error and "SCRIPT ERROR" in message:
			out.append(message)


func _initialize() -> void:
	OS.add_logger(Catch.new(errors))
	main = load("res://src/game/main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()


func _run() -> void:
	await _frames(3)
	var fails := 0
	for round in 3:
		main.start_safe()
		await _frames(4)
		main.show_home()
		await _frames(4)
		main.start_level(1)
		await _frames(4)
		main.show_map()
		await _frames(4)
		for n in [25, 30, 10, 20]:   # Puzzle Box, Orrery, Ring Rush, Tumbler Pick, left mid-round
			main.start_bonus(n)
			await _frames(6)
			main.show_home()
			await _frames(3)
	main.start_safe()
	await _frames(4)
	for k in ["hud_turns", "safe_plate", "safe_misses", "safe_dir_icon", "safe_dir_label"]:
		var v = main.ui.get(k)
		if v != null and not is_instance_valid(v):
			printerr("ui.%s points at a freed node" % k)
			fails += 1
	for p in main.ui.safe_lamps:
		if not is_instance_valid(p):
			printerr("ui.safe_lamps holds a freed node")
			fails += 1
			break
	for e in errors:
		if "freed" in e:
			printerr("error: ", e)
			fails += 1
	print("ui flow: %d failures (%d engine errors seen)" % [fails, errors.size()])
	quit(1 if fails > 0 else 0)


func _frames(n: int) -> void:
	for i in n:
		await process_frame
