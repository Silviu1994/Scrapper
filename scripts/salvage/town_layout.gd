extends RefCounted

const WASHER := preload("res://data/objects/washing_machine.tres")
const DRYER := preload("res://data/objects/dryer.tres")
const DISHWASHER := preload("res://data/objects/dishwasher.tres")
const OVEN := preload("res://data/objects/electric_oven.tres")
const COUNTERTOP_OVEN := preload("res://data/objects/countertop_oven.tres")
const DUMPSTER := preload("res://data/objects/dumpster.tres")
const FRIDGE := preload("res://data/objects/refrigerator.tres")
const MICROWAVE := preload("res://data/objects/microwave.tres")
const LOCKER := preload("res://data/objects/metal_locker.tres")
const SHELVING := preload("res://data/objects/storage_shelving.tres")
const DESK := preload("res://data/objects/office_desk.tres")
const TOOLBOX := preload("res://data/objects/toolbox.tres")
const MOTOR := preload("res://data/objects/motor_assembly.tres")
const PUMP := preload("res://data/objects/water_pump.tres")
const COMPRESSOR := preload("res://data/objects/air_compressor.tres")
const VEHICLE := preload("res://data/objects/vehicle.tres")
const UTILITY := preload("res://data/objects/utility_line.tres")
const LAMP := preload("res://data/objects/streetlight.tres")
const SIGN := preload("res://data/objects/road_sign.tres")
const SERVICE := preload("res://data/objects/yard_gate.tres")
const VEHICLE_TITLES := ["Pickup", "Van", "Tanker"]
const BLOCK := preload("res://scripts/sites/first_block.gd")

# Local +Z faces the player. Every removable load is defined before its supports.
static func catalog() -> Dictionary:
	var parts := {}
	WASHER.mount(parts, "washer_01", Vector3(8.4, 0, -73.5), deg_to_rad(215))
	DRYER.mount(parts, "dryer_01", Vector3(7.13, 0, -72.61), deg_to_rad(215))
	DISHWASHER.mount(parts, "dishwasher_01", Vector3(8.4, 0, -77.65), deg_to_rad(270))
	OVEN.mount(parts, "oven_01", Vector3(8.4, 0, -79.35), deg_to_rad(270))
	COUNTERTOP_OVEN.mount(parts, "countertop_oven_01", Vector3(8.4, 0, -80.95), deg_to_rad(270))
	FRIDGE.mount(parts, "refrigerator_01", Vector3(17, 0, -69.2), deg_to_rad(252))
	MICROWAVE.mount(parts, "microwave_01", Vector3(7.4, 0, -62.5), deg_to_rad(237))
	DUMPSTER.mount(parts, "dumpster_01", Vector3(-18.8, 0, -69.15), deg_to_rad(145))
	TOOLBOX.mount(parts, "toolbox_01", Vector3(-11.45, 0, -68.55), deg_to_rad(166))
	LOCKER.mount(parts, "locker_01", Vector3(17.6, 0, -60.7), deg_to_rad(202))
	SHELVING.mount(parts, "shelving_01", Vector3(18.12, 0, -77.4), deg_to_rad(189))
	DESK.mount(parts, "desk_01", Vector3(-18.2, 0, -60.1), deg_to_rad(154))
	MOTOR.mount(parts, "motor_01", Vector3(22.8, 0, -84.4), deg_to_rad(252))
	PUMP.mount(parts, "pump_01", Vector3(22.8, 0, -72.3), deg_to_rad(287))
	COMPRESSOR.mount(parts, "compressor_01", Vector3(-25.5, 0, -67.7), deg_to_rad(109))
	for i in VEHICLE_TITLES.size():
		_vehicle(parts, i)
	_street(parts)
	return parts

static func _street(parts: Dictionary) -> void:
	UTILITY.mount(parts, "utility_01", Vector3(4.8, 0, -71.5), -PI / 2)
	LAMP.mount(parts, "streetlight_01", Vector3(4.75, 0, -83.3), deg_to_rad(197))
	LAMP.mount(parts, "streetlight_02", Vector3(-5.65, 0, -56.2), deg_to_rad(18))
	SIGN.mount(parts, "sign_01", Vector3(-4.98, 0, -84.55), deg_to_rad(158))
	SIGN.mount(parts, "sign_02", Vector3(5.3, 0, -55.25), deg_to_rad(207))
	SERVICE.mount(parts, "yard_gate_01", Vector3(-20.35, 0, -86.2), 0)
	# Work on a long fence or utility run stays near the current post.
	for spec: Dictionary in parts.values():
		if spec.get("map_symbol") not in ["yard_gate", "utility"]:
			continue
		var anchor: Vector3 = spec.center
		anchor.y = 0
		if spec.key == "gate":
			anchor += spec.basis.x * spec.points[0].x
		spec.drop_origin = anchor
		spec.release = anchor + spec.approach * 1.32

static func _vehicle(parts: Dictionary, i: int) -> void:
	var number := "%02d" % (i + 1)
	var instance := "vehicle_" + number
	var origin := BLOCK.ORIGIN + BLOCK.CARS.center(i)
	VEHICLE.mount(parts, instance, origin, 0)
	for entry: Dictionary in VEHICLE.parts:
		var spec: Dictionary = parts[instance + "/" + entry.key]
		spec.vehicle_index = i
		spec.paint = BLOCK.CARS.PAINT[i]
		spec.object_title = VEHICLE_TITLES[i]
		spec.support = entry.support + number
		if entry.support == "CarHood":
			if entry.kind == "panel":
				spec.enclosure = spec.support
			else:
				spec.interior = spec.support
		# Start the pallet search outside the running board or bumper, in
		# front of the actual job, even for parts recessed inside the bay.
		var face: Vector3 = spec.approach
		var edge := Vector3(1.48 * face.x, 0, entry.center.z) if absf(face.x) > 0.5 else Vector3(entry.center.x, 0, 2.64)
		spec.drop_origin = origin + edge
		spec.release = spec.drop_origin + face * 0.86
