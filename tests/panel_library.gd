extends SceneTree

var checks := 0
var failures := 0

func check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		printerr("FAIL: " + message)

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var library: Resource = load("res://data/objects/standard_panels.tres")
	var original: Dictionary = library.panel("washer_top")
	var altered: Dictionary = library.panel("washer_top")
	altered.size = Vector3.ONE * 3.0
	check(library.panel("washer_top").size == original.size, "Panel lookup returns independent definitions")
	for case: Dictionary in [
		{"size": Vector3(1, 0.5, 0.04), "expected": 5},
		{"size": Vector3(0.8, 0.625, 0.04), "expected": 5},
		{"size": Vector3(0.8, 0.6251, 0.04), "expected": 10},
		{"size": Vector3(1, 0.501, 0.04), "expected": 10},
		{"size": Vector3(1, 1, 0.04), "expected": 10},
		{"size": Vector3(1, 1.001, 0.04), "expected": 15},
		{"size": Vector3(1, 2, 0.04), "expected": 20},
	]:
		check(library.scrap_for(case) == case.expected, "Panel area %s yields %d scrap" % [case.size, case.expected])
	check(library.scrap_for({"size": Vector3(1, 0.6, 0.04), "porthole": {"radius": 0.2}}) == 5,
		"Circular opening reduces panel material before rounding")
	var washer: Resource = load("res://data/objects/washing_machine.tres")
	var dryer: Resource = load("res://data/objects/dryer.tres")
	var catalog := {}
	washer.mount(catalog, "washer_a", Vector3.ZERO, 0.0)
	washer.mount(catalog, "washer_b", Vector3(3, 0, 0), 0.0)
	dryer.mount(catalog, "dryer", Vector3(6, 0, 0), 0.0)
	for prefix: String in ["washer_a", "washer_b", "dryer"]:
		var top: Dictionary = catalog[prefix + "/top"]
		var front: Dictionary = catalog[prefix + "/front"]
		check(top.size.is_equal_approx(Vector3(1, 0.98, 0.04)) and top.bolts == 4
			and top.connections == ["screw", "screw", "screw", "screw"], prefix + " keeps top dimensions and fasteners")
		check(front.size.is_equal_approx(Vector3(0.95, 0.68, 0.03)) and front.bolts == 4
			and front.requires == [prefix + "/door"] and front.has("porthole"), prefix + " keeps front opening and access")
		check(ScrapLine.scrap_for(top) == 10 and ScrapLine.scrap_for(front) == 5,
			prefix + " retains top and front scrap yields")
	check(catalog["washer_a/top"].center != catalog["washer_b/top"].center
		and catalog["washer_a/front"].requires != catalog["washer_b/front"].requires,
		"Separate appliances retain independent placement and dependencies")
	var custom: Resource = washer.duplicate(true)
	var entries: Array[Dictionary] = custom.assembly.duplicate(true)
	for entry: Dictionary in entries:
		if entry.key == "top":
			entry.size = Vector3(0.5, 0.8, 0.04)
			entry.title = "Custom top"
	custom.assembly = entries
	var mounts := {}
	custom.mount(mounts, "custom", Vector3.ZERO, 0.0)
	check(mounts["custom/top"].size.is_equal_approx(Vector3(0.5, 0.8, 0.04))
		and mounts["custom/top"].title == "Custom top" and mounts["custom/top"].bolts == 4,
		"Assembly overrides panel defaults while retaining valid fasteners")
	check(ScrapLine.scrap_for(mounts["custom/top"]) == 5,
		"Customized panel yield follows its final size")
	check(catalog["washer_a/top"].size.is_equal_approx(Vector3(1, 0.98, 0.04)),
		"Customizing one appliance leaves the existing appliance unchanged")
	_check_library_mount(custom, entries)
	print("%d/%d passed" % [checks - failures, checks])
	quit(1 if failures else 0)

func _check_library_mount(custom: Resource, entries: Array[Dictionary]) -> void:
	var modules: Resource = load("res://data/objects/standard_components.tres")
	for id: String in modules.components:
		var definition: Dictionary = modules.components[id].definition
		check(definition.get("recovery") in ["intact", "scrap"], id + " declares its recovery")
	# Give the module and its mount unrelated IDs so neither can match a known pump.
	modules.components.test_module = modules.components.generic_pump.duplicate(true)
	for entry: Dictionary in entries:
		if entry.key == "top":
			entry.size = Vector3(1, 1, 0.04)
			entry.opening = Vector2(0.8, 0.7)
			entry.opening_y = 0.05
		elif entry.key == "pump":
			entry.key = "test_mount"
			entry.module = "test_module"
	custom.assembly = entries
	var mounts := {}
	custom.mount(mounts, "probe", Vector3.ZERO, 0.0)
	modules.components.erase("test_module")
	var top: Dictionary = mounts["probe/top"]
	check(top.get("opening") == Vector2(0.8, 0.7) and top.get("opening_y") == 0.05
		and ScrapLine.scrap_for(top) == 5, "Rectangular opening keeps its offset and reduces the mounted panel yield")
	var pump: Dictionary = mounts["probe/test_mount"]
	var line := ScrapLine.new()
	line.catalog = mounts
	line.held = "probe/test_mount"
	check(not line.deposit(), "The Shredder refuses an intact component with a new ID")
	var panel: ScrapComponent = preload("res://scenes/salvage/scrap_component.tscn").instantiate()
	root.add_child(panel)
	panel.build("probe/top", top, line)
	check(_clear_opening(panel), "Mounted rectangular rim leaves the center clear")
	panel.pack()
	check(_clear_opening(panel), "Loose panel keeps the opening after rotation")
	panel.free()
	check(pump.get("recovery") == "intact" and ScrapLine.Slots.accepts(pump),
		"New module ID and local key preserve intact recovery")
	var drum: Dictionary = mounts["probe/drum"]
	check(drum.get("recovery") == "scrap" and not ScrapLine.Slots.accepts(drum)
		and ScrapLine.scrap_for(drum) == 10, "Drum stays a 10 scrap metal load")

func _clear_opening(panel: ScrapComponent) -> bool:
	if not panel.shape.disabled or panel.rim_sections.size() != 4:
		return false
	var center := panel.shell.transform * Vector3(0, 0.05, 0)
	for section in panel.rim_sections:
		var size := (section.shape as BoxShape3D).size
		if section.disabled or AABB(-size * 0.5, size).has_point(section.transform.affine_inverse() * center):
			return false
	return true
