extends RefCounted

# What makes a room somebody's. A fitting "decor:x:z:turn" stands or hangs there, in centimetres
# from the rear left corner, facing as furniture does. Wood, cloth and glass are only ever burned.
# The bathroom's steel rail and mirror backing are screwed to the wall and go to the Recycler.
const Library := preload("res://data/objects/standard_components.tres")
const Art := preload("res://scripts/salvage/decor_art.gd")
const CoatRack := preload("res://scripts/salvage/coat_rack.gd")
const PaperArt := preload("res://scripts/salvage/wall_paper_art.gd")
const KINDS := ["rug", "lamp", "curtain", "picture", "mirror", "towel_rail", "coats", "clock", "calendar", "plant"]
# The parts a wall waits for. What rests on them is held through them.
const ON_WALL := ["Curtains", "Picture", "Mirror backing", "Towel rail", "Coat rail", "Wall clock", "Calendar"]
const MIRROR := Vector3(0.6, 0.7, 0.03)
const GLASS := Vector3(0.56, 0.66, 0.01)
const MIRROR_HEIGHT := 1.55
const RAIL := Vector3(0.6, 0.1, 0.1)
const RAIL_HEIGHT := 1.25
const TOWEL := Vector3(0.36, 0.48, 0.05)
const RUG := Vector3(2.4, 0.024, 1.7)
const SMALL_RUG := Vector3(1.1, 0.024, 1.5)
const CURTAIN := Vector3(0.9, 1.2, 0.1)
const CURTAIN_HEIGHT := 1.77 # Middle of the cloth, around the window.
const PICTURE := Vector3(0.66, 0.54, 0.04)
const PICTURE_HEIGHT := 1.65
const CLOCK := Vector3(0.34, 0.34, 0.05)
const CLOCK_HEIGHT := 1.95
const CALENDAR := Vector3(0.36, 0.52, 0.02)
const CALENDAR_HEIGHT := 1.48
const SHADE := Vector3(0.4, 0.3, 0.4)
const STAND := Vector3(0.32, 1.5, 0.32)
# What a room hangs by its wall side, and how far each stands out from it.
const DEPTH := {"curtain": CURTAIN.z, "picture": PICTURE.z, "mirror": MIRROR.z, "towel_rail": RAIL.z,
		"coats": CoatRack.RAIL.z, "clock": CLOCK.z, "calendar": CALENDAR.z}
const PLANT := Vector3(0.44, 0.92, 0.44)

static func is_slot(slot: String) -> bool:
	return slot.begins_with("decor:")

static func slot(at: Vector2, turn: int) -> String:
	return "decor:%d:%d:%d" % [roundi(at.x * 100), roundi(at.y * 100), turn]

static func valid(name: String, kind: String, bays: Vector2i) -> bool:
	var fields := name.split(":")
	if fields.size() != 4 or kind not in KINDS:
		return false
	for i in range(1, 4):
		if not fields[i].is_valid_int() or fields[i] != str(fields[i].to_int()):
			return false
	var inside := Rect2i(Vector2i.ZERO, bays * BuildingModules.FRAME_CELL * 100 + Vector2i.ONE)
	return inside.has_point(Vector2i(fields[1].to_int(), fields[2].to_int())) \
			and fields[3].to_int() >= 0 and fields[3].to_int() < 4

static func attach(recipe: ModularBuilding, name: String, kind: String, bays: Vector2i) -> void:
	var fields := name.split(":")
	var half := Vector2(bays) * BuildingModules.FRAME_CELL * 0.5
	var at := Vector2(fields[1].to_int(), fields[2].to_int()) * 0.01 - half
	var key := name.replace(":", "_")
	var turn := Vector3(0, fields[3].to_int() * 90, 0)
	match kind:
		"coats":
			CoatRack.attach(recipe, key, at, turn)
		"rug":
			# A short side of the house takes the small one, beside a bed.
			var size := SMALL_RUG if fields[3].to_int() % 2 else RUG
			_add(recipe, key, "Rug", "fabric", size, Vector3(at.x, size.y * 0.5, at.y), turn)
		"curtain":
			_add(recipe, key, "Curtains", "fabric", CURTAIN, Vector3(at.x, CURTAIN_HEIGHT, at.y), turn)
		"picture":
			_add(recipe, key, "Picture", "wood", PICTURE, Vector3(at.x, PICTURE_HEIGHT, at.y), turn)
		"clock":
			_add(recipe, key, "Wall clock", "wood", CLOCK, Vector3(at.x, CLOCK_HEIGHT, at.y), turn, PaperArt)
		"calendar":
			# Paper burns with the wood.
			_add(recipe, key, "Calendar", "wood", CALENDAR, Vector3(at.x, CALENDAR_HEIGHT, at.y), turn, PaperArt)
		"plant":
			# Pot and all, in one hand.
			_add(recipe, key, "Dead plant", "ceramic", PLANT, Vector3(at.x, PLANT.y * 0.5, at.y), turn)
		"lamp":
			# The shade only rests on the stand, so it lifts off first.
			_add(recipe, key + "_shade", "Lamp shade", "fabric", SHADE, Vector3(at.x, 1.45, at.y), turn)
			_add(recipe, key + "_stand", "Lamp stand", "wood", STAND, Vector3(at.x, STAND.y * 0.5, at.y), turn)
			recipe.parts.back().requires = [key + "_shade"]
		"mirror":
			# The glass sits on the backing's ledge and hides its screws.
			var middle := Vector3(at.x, MIRROR_HEIGHT, at.y)
			_add(recipe, key + "_glass", "Mirror glass", "glass", GLASS, middle + _out(turn, 0.01), turn)
			_screwed(recipe, key + "_backing", "Mirror backing", MIRROR, middle, turn, key + "_glass",
					PackedVector2Array([Vector2(-0.2, 0.22), Vector2(0.2, 0.22)]))
		"towel_rail":
			var middle := Vector3(at.x, RAIL_HEIGHT, at.y)
			_add(recipe, key + "_towel", "Towel", "fabric", TOWEL,
					middle + Vector3.DOWN * 0.2 + _out(turn, 0.035), turn)
			_screwed(recipe, key + "_rail", "Towel rail", RAIL, middle, turn, key + "_towel",
					PackedVector2Array([Vector2(-0.275, -0.025), Vector2(0.275, -0.025)]))

static func _out(turn: Vector3, distance: float) -> Vector3:
	return Basis(Vector3.UP, deg_to_rad(turn.y)).z * distance

# Thin steel against the wall, with a screw through it near each side.
static func _screwed(recipe: ModularBuilding, key: String, title: String, size: Vector3, center: Vector3,
		turn: Vector3, under: String, points: PackedVector2Array) -> void:
	recipe.parts.append({"key": key, "title": title, "kind": "part", "scrap": 1, "scrap_yield": 5,
			"art": Art, "size": size, "center": center, "rotation": turn, "connection": "screw",
			"hardware": Library.hardware.screw, "seat_depth": size.z - 0.006, "points": points,
			"requires": [under]})

static func _add(recipe: ModularBuilding, key: String, title: String, material: String,
		size: Vector3, center: Vector3, turn: Vector3, art: GDScript = Art) -> void:
	recipe.parts.append({"key": key, "title": title, "kind": "part", "material": material,
			"freestanding": true, "art": art, "size": size, "center": center, "rotation": turn})

# A wall stays up while anything still hangs on it.
static func hold_walls(recipe: ModularBuilding) -> void:
	for hung: Dictionary in recipe.parts:
		if not hung.key.begins_with("decor_") or hung.title not in ON_WALL:
			continue
		var back: Vector3 = hung.center - Basis(Vector3.UP, deg_to_rad(hung.rotation.y)).z * hung.size.z * 0.5
		for wall: Dictionary in recipe.parts:
			if wall.kind != "lining":
				continue
			var local: Vector3 = Basis(Vector3.UP, deg_to_rad(wall.rotation.y)).inverse() * (back - wall.center)
			if absf(local.z) < wall.size.z * 0.5 + 0.02 and absf(local.x) < (wall.size.x + hung.size.x) * 0.5 - 0.02:
				wall.requires = wall.get("requires", []) + [hung.key]
