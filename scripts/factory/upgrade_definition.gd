class_name UpgradeDefinition
extends Resource

@export var title: String
@export var description: String
@export var metal: int
@export var ingredients: PackedStringArray = []
@export var prerequisite: String
@export var speed_multiplier: float = 1.0
## Credits at the Sol booth. An upgrade with a price is sold there, never at the Workbench.
@export var price: int
## For a tool: how long one fastener or one cut takes with it.
@export var seconds: float
@export var speed_target: String = "wreck salvage"

func effect_text() -> String:
	if description:
		return description
	return "+%d%% %s speed" % [roundi((speed_multiplier - 1.0) * 100), speed_target]
