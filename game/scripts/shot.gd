extends SceneTree
## godot --path game -s scripts/shot.gd -- room=waiting out=/x.png
func _initialize() -> void: _go.call_deferred()
func _go() -> void:
	var a := {}
	for s in OS.get_cmdline_user_args(): var p := s.split("=", true, 1); a[p[0]] = p[1] if p.size() > 1 else ""
	var n: Node = load("res://scripts/shot_node.gd").new(); n.args = a; root.add_child(n)
