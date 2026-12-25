class_name UpgradeDefinition
extends Resource

@export var title: String
@export var description: String
@export var metal: int
@export var ingredients: PackedStringArray = []
@export var circuits: int
@export var prerequisite: String
@export var capacity: int
@export var base_damage: float
@export var structure_reach: float
@export var speed_multiplier: float = 1.0
@export var speed_target: String = "wreck salvage"
@export var rate: float

func effect_text() -> String:
	if description:
		return description
	if speed_target == "bolt removal":
		return "Frees seized bolts   /   2× bolt speed"
	if capacity:
		return "Carry up to %d units" % capacity
	if rate:
		return "Process %d units per second" % rate
	if base_damage:
		return "Welds (%d m)   /   Plasma for steel" % structure_reach
	return "+%d%% %s speed" % [roundi((speed_multiplier - 1.0) * 100), speed_target]
