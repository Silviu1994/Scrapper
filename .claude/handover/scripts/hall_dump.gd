extends SceneTree

# Prints a fingerprint of what every house of the library is made of, and of the starting street.
func _initialize() -> void:
	var layout = load("res://scripts/salvage/plot_layout.gd").new()
	layout.build_street()
	var catalog: Dictionary = layout.catalog()
	_print("street", catalog)
	for name: String in ["family_house", "kitchen", "bathroom"]:
		var parts := {}
		load("res://data/houses/%s.tres" % name).mount(parts, "a", Vector3.ZERO, 0.0)
		_print(name, parts)
	quit()

func _print(label: String, parts: Dictionary) -> void:
	var lines := []
	var scrap := 0
	for id: String in parts:
		var spec: Dictionary = parts[id].duplicate()
		spec.erase("art")
		spec.erase("footprint")
		scrap += load("res://scripts/factory/scrap_line.gd").scrap_for(spec)
		var keys := spec.keys()
		keys.sort()
		lines.append(id + " " + str(keys.map(func(k): return [k, spec[k] if not spec[k] is Object else "obj"])))
	print("DUMP %s parts=%d scrap=%d hash=%d layout=%d" % [label, parts.size(), scrap, "\n".join(lines).hash(), parts.keys().hash()])
