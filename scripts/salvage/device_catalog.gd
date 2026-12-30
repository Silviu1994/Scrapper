extends RefCounted

const KEYS := ["microwave", "washer", "fridge", "dryer", "dishwasher", "oven", "countertop_oven", "dining_table", "chair", "bed", "double_bed", "low_table", "sofa", "armchair", "toilet", "sink", "television", "shower", "wardrobe", "dressing", "chest_of_drawers", "counter", "sink_counter", "bookshelf", "shoe_rack", "desk", "bedside_table", "water_heater", "boiler", "air_conditioner", "chest_freezer", "tv_cabinet", "kitchen_base", "kitchen_drawers", "kitchen_sink", "kitchen_tall", "washing_line", "garden_table", "garden_chair", "grill", "porch_bench", "toy_box", "workbench", "tool_cabinet", "car", "home_battery", "home_battery_2", "home_battery_3", "air_compressor", "distribution_cabinet", "water_pump"]
const HOME_BATTERIES := ["home_battery", "home_battery_2", "home_battery_3"]
const VEHICLES := ["car"]
# Vehicles that only stand on a lift, as their undersides could not be reached on the ground. No list
# offers them for the plot; the place that has a lift puts them there.
const LIFTED := ["mining_truck"]
const FURNITURE := ["dining_table", "chair", "bed", "double_bed", "low_table", "sofa", "armchair", "toilet", "sink", "shower", "wardrobe", "dressing", "chest_of_drawers", "counter", "sink_counter", "bookshelf", "shoe_rack", "desk", "bedside_table", "tv_cabinet", "kitchen_base", "kitchen_drawers", "kitchen_sink", "kitchen_tall", "washing_line", "garden_table", "garden_chair", "grill", "porch_bench", "toy_box", "workbench", "tool_cabinet"]
const FLOOR := {
	"microwave": preload("res://data/objects/microwave.tres"),
	"washer": preload("res://data/objects/washing_machine.tres"),
	"fridge": preload("res://data/objects/refrigerator.tres"),
	"dryer": preload("res://data/objects/dryer.tres"),
	"dishwasher": preload("res://data/objects/dishwasher.tres"),
	"oven": preload("res://data/objects/electric_oven.tres"),
	"countertop_oven": preload("res://data/objects/countertop_oven.tres"),
	"dining_table": preload("res://data/objects/dining_table.tres"),
	"chair": preload("res://data/objects/chair.tres"),
	"bed": preload("res://data/objects/bed.tres"),
	"double_bed": preload("res://data/objects/double_bed.tres"),
	"low_table": preload("res://data/objects/low_table.tres"),
	"sofa": preload("res://data/objects/sofa.tres"),
	"armchair": preload("res://data/objects/armchair.tres"),
	"toilet": preload("res://data/objects/toilet.tres"),
	"sink": preload("res://data/objects/sink.tres"),
	"television": preload("res://data/objects/television.tres"),
	"kitchen_base": preload("res://data/objects/kitchen_base.tres"),
	"kitchen_drawers": preload("res://data/objects/kitchen_drawers.tres"),
	"kitchen_sink": preload("res://data/objects/kitchen_sink.tres"),
	"kitchen_tall": preload("res://data/objects/kitchen_tall.tres"),
	"shower": preload("res://data/objects/shower.tres"),
	"wardrobe": preload("res://data/objects/wardrobe.tres"),
	"dressing": preload("res://data/objects/dressing.tres"),
	"chest_of_drawers": preload("res://data/objects/chest_of_drawers.tres"),
	"counter": preload("res://data/objects/counter.tres"),
	"sink_counter": preload("res://data/objects/sink_counter.tres"),
	"bookshelf": preload("res://data/objects/bookshelf.tres"),
	"shoe_rack": preload("res://data/objects/shoe_rack.tres"),
	"desk": preload("res://data/objects/desk.tres"),
	"bedside_table": preload("res://data/objects/bedside_table.tres"),
	"water_heater": preload("res://data/objects/water_heater.tres"),
	"boiler": preload("res://data/objects/boiler.tres"),
	"air_conditioner": preload("res://data/objects/air_conditioner.tres"),
	"chest_freezer": preload("res://data/objects/chest_freezer.tres"),
	"tv_cabinet": preload("res://data/objects/tv_cabinet.tres"),
	"washing_line": preload("res://data/objects/washing_line.tres"),
	"garden_table": preload("res://data/objects/garden_table.tres"),
	"garden_chair": preload("res://data/objects/garden_chair.tres"),
	"grill": preload("res://data/objects/grill.tres"),
	"porch_bench": preload("res://data/objects/porch_bench.tres"),
	"toy_box": preload("res://data/objects/toy_box.tres"),
	"workbench": preload("res://data/objects/workbench.tres"),
	"tool_cabinet": preload("res://data/objects/tool_cabinet.tres"),
	"car": preload("res://data/vehicles/sol_hatchback.tres"),
	"mining_truck": preload("res://data/vehicles/mining_truck.tres"),
	"home_battery": preload("res://data/objects/home_battery.tres"),
	"home_battery_2": preload("res://data/objects/home_battery_2.tres"),
	"home_battery_3": preload("res://data/objects/home_battery_3.tres"),
	"air_compressor": preload("res://data/objects/air_compressor.tres"),
	"distribution_cabinet": preload("res://data/objects/distribution_cabinet.tres"),
	"water_pump": preload("res://data/objects/water_pump.tres"),
}

static func recipe(key: String) -> ModularObject:
	return FLOOR[key]

# Furniture uses its exact outline. An appliance uses its cabinet, without service clearance.
static func bounds(key: String) -> AABB:
	var device := recipe(key)
	var box := AABB()
	for part: Dictionary in device.parts:
		var rotation: Vector3 = part.get("rotation", Vector3.ZERO)
		var pose := Transform3D(Basis.from_euler(rotation * (PI / 180)), part.center)
		box = box.merge(pose * AABB(-part.size * 0.5, part.size))
	if (key in FURNITURE or key in VEHICLES or key in LIFTED or key in HOME_BATTERIES
			or key in ["water_heater", "boiler", "air_conditioner", "chest_freezer", "air_compressor", "water_pump"]):
		return box
	var depth: float = {"microwave": 0.5, "distribution_cabinet": 0.5, "countertop_oven": 0.66, "television": 0.4}.get(key, 1.0)
	box.position.x = -0.5
	box.position.z = -depth * 0.5
	box.size.x = 1.0
	box.size.z = depth
	return AABB(Vector3(box.position.x, 0, box.position.z), Vector3(box.size.x, box.end.y, box.size.z))

static func draw_footprint(parent: Node3D, box: AABB, edge: Material) -> void:
	var center := box.get_center()
	for side: int in [-1, 1]:
		var x := center.x + side * box.size.x / 2
		var z := center.z + side * box.size.z / 2
		Geo.box(parent, Vector3(0.026, 0.02, box.size.z), Vector3(x, 0.034, center.z), "ffffff").material_override = edge
		Geo.box(parent, Vector3(box.size.x, 0.02, 0.026), Vector3(center.x, 0.034, z), "ffffff").material_override = edge
		var arrow := Geo.box(parent, Vector3(0.19, 0.02, 0.04), Vector3(center.x + side * 0.075, 0.034, box.end.z + 0.08), "ffffff")
		arrow.rotation.y = side * PI / 5
		arrow.material_override = edge
