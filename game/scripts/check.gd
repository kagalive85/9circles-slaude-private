extends SceneTree
## Load every script; exit code 1 if any fails to compile.
func _initialize() -> void:
	var bad := 0
	for f in DirAccess.get_files_at("res://scripts"):
		if f.ends_with(".gd"):
			var s = load("res://scripts/" + f)
			if s == null or not (s as GDScript).can_instantiate(): print("BAD ", f); bad += 1
	print("CHECK bad=", bad); quit(1 if bad else 0)
