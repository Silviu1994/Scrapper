class_name SiteDefinition
extends Resource

@export var site_id: String
@export var title: String
@export var plate: PartDefinition
@export_group("Structural salvage")
@export var structure_scrap: Dictionary[String, int]
@export var structure_electronics: Dictionary[String, int]
@export var base_durability := 25.0
@export var durability_per_unit := 5.0

func structure_data(id: String, label: String) -> PartDefinition:
	# Numbered copies share a yield, e.g. Wheel01 and Wheel02 use Wheel.
	var key := id.rstrip("0123456789")
	var electronic := structure_electronics.has(key)
	var units := structure_electronics[key] if electronic else structure_scrap[key]
	var data := PartDefinition.new()
	data.kind = "structure"
	data.title = label
	data.tier = 2
	data.durability = base_durability + durability_per_unit * units
	data.yield_items["electronics" if electronic else "scrap"] = units
	return data
