class_name PartDefinition
extends Resource

@export var title: String
@export var durability: float = 20.0
@export var tier: int = 1
@export var size: Vector3 = Vector3(1.35, 1.55, 0.22)
@export var paint := "ed7829"
@export var yield_items: Dictionary[String, int]
@export_enum("plate", "structure", "gate", "latch", "stack") var kind := "plate"
@export_enum("default", "bolt", "seized", "weld") var connection := "default":
	get:
		if connection != "default":
			return connection
		return "weld" if tier > 1 else "bolt"
