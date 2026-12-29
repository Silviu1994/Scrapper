class_name FamilyPicture
extends StandingGear

# The scrapper's own family, in a small frame. It is only there to be looked at.
const Art := preload("res://scripts/gear/picture_art.gd")

func _init() -> void:
	super()
	title = "picture"
	name = "FamilyPicture"
	bounds = AABB(Vector3(-0.1, -0.075, -0.058), Vector3(0.2, 0.15, 0.07))
	feet = [Vector2(-0.085, 0.0), Vector2(0.085, 0.0), Vector2(0.0, -0.05), Vector2.ZERO]

func _draw_stood(parent: Node3D) -> void:
	Art.build(parent)

# Close before the eyes and square to them.
func _draw_held(parent: Node3D) -> void:
	parent.position = Vector3(0, 0.008, -0.18)
	Art.build(parent)

func _draw_preview(parent: Node3D) -> void:
	Art.build(parent)
