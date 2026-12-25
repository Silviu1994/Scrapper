extends RefCounted

const WORKSHOP := preload("res://data/objects/workshop.tres")
const SHACK := preload("res://data/objects/metal_shack.tres")
const STORAGE := preload("res://data/objects/storage.tres")
const GARAGE := preload("res://data/objects/garage.tres")
const MILL := preload("res://data/objects/mill.tres")
const REPAIR := preload("res://data/objects/repair_shop.tres")
const WASHER := preload("res://data/objects/washing_machine.tres")
const DRYER := preload("res://data/objects/dryer.tres")
const DISHWASHER := preload("res://data/objects/dishwasher.tres")
const OVEN := preload("res://data/objects/electric_oven.tres")
const COUNTERTOP_OVEN := preload("res://data/objects/countertop_oven.tres")
const CABINET := preload("res://data/objects/electrical_cabinet.tres")
const DUMPSTER := preload("res://data/objects/dumpster.tres")
const FRIDGE := preload("res://data/objects/refrigerator.tres")
const MICROWAVE := preload("res://data/objects/microwave.tres")
const LEGACY_APPLIANCES := {
	"washer_v2": preload("res://data/objects/legacy/washer_v2.tres"),
	"dryer_v2": preload("res://data/objects/legacy/dryer_v2.tres"),
	"dishwasher_v2": preload("res://data/objects/legacy/dishwasher_v2.tres"),
	"microwave_v2": preload("res://data/objects/legacy/microwave_v2.tres"),
	"refrigerator_01": preload("res://data/objects/legacy/refrigerator_v2.tres"),
	"washer_01": preload("res://data/objects/legacy/washing_machine.tres"),
	"microwave_01": preload("res://data/objects/legacy/microwave.tres"),
}
const COMPUTER := preload("res://data/objects/computer.tres")
const FAN := preload("res://data/objects/industrial_fan.tres")
const LOCKER := preload("res://data/objects/metal_locker.tres")
const SHELVING := preload("res://data/objects/storage_shelving.tres")
const DESK := preload("res://data/objects/office_desk.tres")
const TOOLBOX := preload("res://data/objects/toolbox.tres")
const MOTOR := preload("res://data/objects/motor_assembly.tres")
const PUMP := preload("res://data/objects/water_pump.tres")
const GENERATOR := preload("res://data/objects/electric_generator.tres")
# Old First Block saves can still refer to these assemblies and their loads.
const RETIRED_DEVICES := ["cabinet_01", "computer_01", "fan_01", "generator_01"]
const COMPRESSOR := preload("res://data/objects/air_compressor.tres")
const VEHICLE := preload("res://data/objects/vehicle.tres")
const UTILITY := preload("res://data/objects/utility_line.tres")
const LAMP := preload("res://data/objects/streetlight.tres")
const SIGN := preload("res://data/objects/road_sign.tres")
const SERVICE := preload("res://data/objects/yard_gate.tres")
const VEHICLE_TITLES := ["Pickup", "Van", "Tanker"]
const BLOCK := preload("res://scripts/sites/first_block.gd")

# Keep these definitions in the catalog for validating historical saves and
# processing loads already removed from a building.
static func retired_building_part(spec: Dictionary) -> bool:
	return spec.has("footprint") and spec.get("object_id", "") in ["shack", "shed", "workshop", "garage_01", "mill_01", "repair_01"]

# Keep the shells within the reserved yard footprint, clear of the service road.
# Local +Z faces the player. Every removable load is defined before its supports.
static func catalog(steel_frame := true, wide_cells := true, legacy_appliances: Array = []) -> Dictionary:
	var parts := {}
	var shack_yaw := PI
	var shack_pose := Transform3D(Basis(Vector3.UP, shack_yaw), Vector3(15, 0, -61))
	SHACK.mount(parts, "shack", shack_pose.origin, shack_yaw)
	var garage: BuildingBlueprint = GARAGE.duplicate()
	var mill: BuildingBlueprint = MILL.duplicate()
	var repair: BuildingBlueprint = REPAIR.duplicate()
	for plan: BuildingBlueprint in [garage, mill, repair]:
		plan.wide_grid = wide_cells
		plan.legacy_grid = not wide_cells
	if wide_cells:
		garage.mount(parts, "garage_01", Vector3(30.5, 0, -57.5), PI)
		mill.mount(parts, "mill_01", Vector3(30.5, 0, -87.8), 0)
		repair.mount(parts, "repair_01", Vector3(30.5, 0, -70), -PI / 2)
	else:
		garage.steel_frame = steel_frame
		garage.mount(parts, "garage_01", Vector3(24.8, 0, -60), PI)
		mill.mount(parts, "mill_01", Vector3(24.85, 0, -92), 0)
		repair.mount(parts, "repair_01", Vector3(25.15, 0, -77.9), -PI / 2)
	var workshop_yaw := PI
	var workshop_pose := Transform3D(Basis(Vector3.UP, workshop_yaw), Vector3(-15, 0, -61))
	WORKSHOP.mount(parts, "workshop", workshop_pose.origin, workshop_yaw)
	var storage_yaw := PI
	var storage_pose := Transform3D(Basis(Vector3.UP, storage_yaw), Vector3(16, 0, -78))
	STORAGE.mount(parts, "shed", storage_pose.origin, storage_yaw)
	var washer: ModularObject = LEGACY_APPLIANCES.washer_01 if "washer_01" in legacy_appliances else WASHER
	if "washer_v2" in legacy_appliances:
		washer = LEGACY_APPLIANCES.washer_v2
	var dryer: ModularObject = LEGACY_APPLIANCES.dryer_v2 if "dryer_v2" in legacy_appliances else DRYER
	var dishwasher: ModularObject = LEGACY_APPLIANCES.dishwasher_v2 if "dishwasher_v2" in legacy_appliances else DISHWASHER
	washer.mount(parts, "washer_01", Vector3(8.4, 0, -73.5), deg_to_rad(215))
	dryer.mount(parts, "dryer_01", Vector3(7.13, 0, -72.61), deg_to_rad(215))
	dishwasher.mount(parts, "dishwasher_01", Vector3(8.4, 0, -77.65), deg_to_rad(270))
	OVEN.mount(parts, "oven_01", Vector3(8.4, 0, -79.35), deg_to_rad(270))
	COUNTERTOP_OVEN.mount(parts, "countertop_oven_01", Vector3(8.4, 0, -80.95), deg_to_rad(270))
	if "cabinet_01" in legacy_appliances:
		CABINET.mount(parts, "cabinet_01", Vector3(8.35, 0, -82.5), deg_to_rad(208))
	DUMPSTER.mount(parts, "dumpster_01", Vector3(-18.8, 0, -69.15), deg_to_rad(145))
	var fridge: ModularObject = LEGACY_APPLIANCES.refrigerator_01 if "refrigerator_01" in legacy_appliances else FRIDGE
	fridge.mount(parts, "refrigerator_01", Vector3(17, 0, -69.2), deg_to_rad(252))
	var microwave: ModularObject = LEGACY_APPLIANCES.microwave_01 if "microwave_01" in legacy_appliances else MICROWAVE
	if "microwave_v2" in legacy_appliances:
		microwave = LEGACY_APPLIANCES.microwave_v2
	microwave.mount(parts, "microwave_01", Vector3(7.4, 0, -62.5), deg_to_rad(237))
	if "computer_01" in legacy_appliances:
		COMPUTER.mount(parts, "computer_01", Vector3(-6.5, 0, -63.5), deg_to_rad(140))
	if "fan_01" in legacy_appliances:
		FAN.mount(parts, "fan_01", Vector3(-6.8, 0, -70.3), deg_to_rad(134))
	TOOLBOX.mount(parts, "toolbox_01", Vector3(-11.45, 0, -68.55), deg_to_rad(166))
	# Each furnishing stands on the floor and survives removal of its hall.
	LOCKER.mount(parts, "locker_01", shack_pose * Vector3(-2.6, 0, -0.3),
			shack_yaw + deg_to_rad(22), "shack")
	SHELVING.mount(parts, "shelving_01", storage_pose * Vector3(-2.12, 0, -0.6),
			storage_yaw + deg_to_rad(9), "shed")
	DESK.mount(parts, "desk_01", workshop_pose * Vector3(3.2, 0, -0.9),
			workshop_yaw - deg_to_rad(26), "workshop")
	# Field equipment is separate from the installed machines in the halls.
	MOTOR.mount(parts, "motor_01", Vector3(22.8 if wide_cells else 24.2, 0, -84.4), deg_to_rad(252))
	PUMP.mount(parts, "pump_01", Vector3(22.8 if wide_cells else 24.9, 0, -72.3), deg_to_rad(287))
	COMPRESSOR.mount(parts, "compressor_01", Vector3(-25.5, 0, -67.7), deg_to_rad(109))
	if "generator_01" in legacy_appliances:
		GENERATOR.mount(parts, "generator_01", Vector3(-25.2, 0, -58.2), deg_to_rad(77))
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
