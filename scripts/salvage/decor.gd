extends RefCounted

# What makes a room somebody's. A fitting "decor:x:z:turn" stands or hangs there, in centimetres
# from the rear left corner, facing as furniture does. It all goes to the Burner and pays nothing.
const Art := preload("res://scripts/salvage/decor_art.gd")
const KINDS := ["rug", "lamp", "curtain", "picture", "plant"]
const HUNG := ["curtain", "picture"]
const RUG := Vector3(2.4, 0.024, 1.7)
const SMALL_RUG := Vector3(1.1, 0.024, 1.5)
const CURTAIN := Vector3(0.9, 1.2, 0.1)
const CURTAIN_HEIGHT := 1.77 # Middle of the cloth, around the window.
const PICTURE := Vector3(0.66, 0.54, 0.04)
const PICTURE_HEIGHT := 1.65
const SHADE := Vector3(0.4, 0.3, 0.4)
const STAND := Vector3(0.32, 1.5, 0.32)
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
		"rug":
			# A short side of the house takes the small one, beside a bed.
			var size := SMALL_RUG if fields[3].to_int() % 2 else RUG
			_add(recipe, key, "Rug", "fabric", size, Vector3(at.x, size.y * 0.5, at.y), turn)
		"curtain":
			_add(recipe, key, "Curtains", "fabric", CURTAIN, Vector3(at.x, CURTAIN_HEIGHT, at.y), turn)
		"picture":
			_add(recipe, key, "Picture", "wood", PICTURE, Vector3(at.x, PICTURE_HEIGHT, at.y), turn)
		"plant":
			# Pot and all, in one hand.
			_add(recipe, key, "Dead plant", "ceramic", PLANT, Vector3(at.x, PLANT.y * 0.5, at.y), turn)
		"lamp":
			# The shade only rests on the stand, so it lifts off first.
			_add(recipe, key + "_shade", "Lamp shade", "fabric", SHADE, Vector3(at.x, 1.45, at.y), turn)
			_add(recipe, key + "_stand", "Lamp stand", "wood", STAND, Vector3(at.x, STAND.y * 0.5, at.y), turn)
			recipe.parts.back().requires = [key + "_shade"]

static func _add(recipe: ModularBuilding, key: String, title: String, material: String,
		size: Vector3, center: Vector3, turn: Vector3) -> void:
	recipe.parts.append({"key": key, "title": title, "kind": "part", "material": material,
			"freestanding": true, "art": Art, "size": size, "center": center, "rotation": turn})

# A wall stays up while anything still hangs on it.
static func hold_walls(recipe: ModularBuilding) -> void:
	for hung: Dictionary in recipe.parts:
		if not hung.key.begins_with("decor_") or hung.title not in ["Curtains", "Picture"]:
			continue
		var back: Vector3 = hung.center - Basis(Vector3.UP, deg_to_rad(hung.rotation.y)).z * hung.size.z * 0.5
		for wall: Dictionary in recipe.parts:
			if wall.kind != "lining":
				continue
			var local: Vector3 = Basis(Vector3.UP, deg_to_rad(wall.rotation.y)).inverse() * (back - wall.center)
			if absf(local.z) < wall.size.z * 0.5 + 0.02 and absf(local.x) < (wall.size.x + hung.size.x) * 0.5 - 0.02:
				wall.requires = wall.get("requires", []) + [hung.key]
