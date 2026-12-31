extends RefCounted

# What the testing mode can load, by name, and which of those a change touched.
# Every definition comes from the game's own libraries.
const Devices := preload("res://scripts/salvage/device_catalog.gd")
const Decor := preload("res://scripts/salvage/decor.gd")
const Kitchenware := preload("res://scripts/salvage/kitchenware.gd")
const ALIASES := {
	"coat_rack": "coats", "curtains": "curtain", "pictures": "picture", "radiators": "radiator",
	"cupboards": "cupboard", "hung_cupboard": "cupboard", "hung_cupboards": "cupboard",
	"cooking_pot": "pot", "plate_stack": "plates", "books": "bookshelf", "ground": "road",
	"house_doors": "house:family_house", "badge": "id_badge", "kiosk": "sol_kiosk",
}
const HUNG := ["curtain", "picture", "mirror", "towel_rail", "coats", "clock", "calendar", "radiator", "cupboard", "indoor_ac"]
const LOOSE := ["rug", "lamp", "plant"]
# The smallest room of the library stands for a change to walls, floors or roofs.
const ROOM := "bathroom"
# Simple objects to try a changed tool or shared rule on.
const TOOL_OBJECTS := {
	"screwdriver": "toy_box", "wrench": "radiator",
	"cordless_tool": "toy_box", "electric_screwdriver": "toy_box", "electric_wrench": "radiator", "salvage_tool": "toy_box", "connections": "toy_box",
	"scrap_component": "toy_box", "scrap_town": "toy_box", "scrap_line": "toy_box", "modular_object": "toy_box",
	"appliance": "toy_box", "geometry": "toy_box", "device_carry": "low_table", "hud": "toy_box",
	"sol_component": "microwave",
}

# {"name", "kind", ...} for one name, or nothing when there is no such thing.
static func piece(written: String) -> Dictionary:
	var name: String = ALIASES.get(written, written)
	if not Devices.FLOOR.has(name):
		# A recipe's file name, such as washing_machine for the washer.
		for key: String in Devices.KEYS:
			if Devices.FLOOR[key].resource_path.get_file().get_basename() == name:
				name = key
	if Devices.FLOOR.has(name):
		return {"name": name, "kind": "lifted" if name in Devices.LIFTED else "object"}
	if name in HUNG:
		return {"name": name, "kind": "hung"}
	if name in LOOSE:
		return {"name": name, "kind": "loose"}
	if Kitchenware.PIECES.has(name):
		return {"name": name, "kind": "ware"}
	if name == "road":
		return {"name": name, "kind": "road"}
	if name == "vehicle_lift":
		return {"name": name, "kind": "lift"}
	if name == "id_badge":
		return {"name": name, "kind": "badge"}
	if name == "sol_kiosk":
		return {"name": name, "kind": "kiosk"}
	var parts := name.split(":")
	if parts.size() == 2:
		var folder: String = {"room": "rooms", "walls": "rooms", "house": "houses", "hall": "halls"}.get(parts[0], "")
		var path := "res://data/%s/%s.tres" % [folder, parts[1]]
		if folder and ResourceLoader.exists(path):
			if folder == "halls":
				return {"name": name, "kind": "hall", "path": path}
			return {"name": name, "kind": "room", "path": path, "bare": parts[0] == "walls"}
	return {}

# Names for what the uncommitted files changed or, with none, the latest commit that changed
# something to show. Also says where they came from.
static func changed() -> Dictionary:
	var folders := ["--", "data", "scripts", "scenes"]
	var files: Array = []
	for row: String in _git(["status", "--porcelain", "--untracked-files=all", "--no-renames"] + folders):
		files.append(row.substr(3).trim_prefix("\"").trim_suffix("\""))
	# Godot writes its side files itself, also on a plain import.
	files = files.filter(func(file: String) -> bool: return file.get_extension() not in ["uid", "import"])
	if files:
		return {"names": names_for(files), "from": "uncommitted files", "files": files}
	for commit: String in _git(["log", "--no-merges", "-n", "30", "--format=%H"] + folders):
		files = _git(["diff-tree", "--no-commit-id", "--name-only", "-r", "--root", commit] + folders)
		var names := names_for(files)
		if names:
			return {"names": names, "from": "commit " + commit.left(7), "files": files}
	return {"names": [], "from": "the last 30 commits", "files": []}

static func _git(arguments: Array) -> Array:
	var output := []
	var all: Array = ["-C", ProjectSettings.globalize_path("res://"), "-c", "core.quotepath=false"] + arguments
	if OS.execute("git", all, output) != 0:
		push_error("Testing mode: git did not answer: git " + " ".join(PackedStringArray(all)))
		return []
	return Array(String(output[0]).split("\n", false))

# Pieces first. A room or a tool object only stands in when no piece changed.
static func names_for(files: Array) -> Array:
	var pieces := {}
	var rooms := {}
	var tools := {}
	for path: String in files:
		var base := path.get_file().get_basename()
		if base in ["generated_house", "flat_roof"]:
			pieces["generated_houses"] = true
		var found := _pieces_of(path, base)
		if found:
			for name: String in found:
				pieces[name] = true
		elif path.begins_with("data/rooms/"):
			rooms["room:" + base] = true
		elif path.begins_with("data/houses/"):
			rooms["house:" + base] = true
		elif path.begins_with("data/halls/"):
			rooms["hall:" + base] = true
		elif base in ["hall_plan", "hall_art"]:
			rooms["hall:tall_hall"] = true
		elif base == "wall_pipes":
			rooms["room:" + ROOM] = true
		elif path == "data/objects/building_modules.tres" or base in ["building_blueprint", "building_modules",
				"modular_building", "partitions", "house_plan", "room", "room_floor", "frame_stairs", "frame_stair_art",
				"steel_art", "garage_art",
				"gable_roof", "gable_roof_art", "siding", "siding_art", "insulation", "insulation_art", "porch", "porch_art"]:
			rooms["walls:" + ROOM] = true
		elif base in ["asphalt", "grass", "fence", "desert", "industrial_horizon", "plot_yard",
				"driveway", "front_yard", "platform", "dirt"]:
			pieces["road"] = true
		elif TOOL_OBJECTS.has(base):
			tools[TOOL_OBJECTS[base]] = true
	if pieces:
		return pieces.keys()
	return rooms.keys() if rooms else tools.keys()

static func _pieces_of(path: String, base: String) -> Array:
	if path == "data/maps/truck_garage.tres" or base == "map_plan":
		return ["truck_garage"]
	if base in ["battery_pack", "car_parts_art"]:
		return Devices.VEHICLES + Devices.HOME_BATTERIES
	if base in ["vehicle_lift", "lift_art"]:
		return ["vehicle_lift"]
	if base.begins_with("mine_") or base in ["mining_truck", "mining_truck_art"]:
		return Devices.LIFTED
	if path.begins_with("data/vehicles/") or path.begins_with("scripts/vehicles/") or base == "vehicle_paint":
		return Devices.VEHICLES
	match base:
		"air_compressor_guard_art", "piston_compressor_head_art": return ["air_compressor"]
		"house_door_art": return ["house_doors"]
		"dryer_air_art": return ["dryer"]
		"microwave_cavity_art", "microwave_screen": return ["microwave"]
		"breaker_bank_art": return ["distribution_cabinet"]
		"decor", "decor_art": return Decor.KINDS
		"wall_paper_art": return ["clock", "calendar"]
		"coat_rack": return ["coats"]
		"radiators", "radiator_art": return ["radiator"]
		"indoor_ac", "indoor_ac_art": return ["indoor_ac"]
		"hung_cupboards": return ["cupboard"]
		"id_badge": return ["id_badge"]
		"sol_kiosk": return ["sol_kiosk"]
		"kitchenware", "kitchenware_art": return Kitchenware.PIECES.keys()
	if path.begins_with("data/objects/") and path.ends_with(".tres"):
		if path.begins_with("data/objects/components/"):
			return _users(func(entry: Dictionary) -> bool: return entry.get("module", "") == base)
		if path.begins_with("data/objects/panels/"):
			return _users(func(entry: Dictionary) -> bool: return entry.get("panel", "") == base)
		var found := piece(base)
		return [found.name] if found else []
	if not path.ends_with(".gd"):
		return []
	var result := Devices.KEYS.filter(func(key: String) -> bool:
		return Devices.FLOOR[key].art.resource_path == "res://" + path)
	if base == "kitchen_unit_art":
		result.append("cupboard")
	return result

static func _users(uses: Callable) -> Array:
	return Devices.KEYS.filter(func(key: String) -> bool: return Devices.FLOOR[key].assembly.any(uses))
