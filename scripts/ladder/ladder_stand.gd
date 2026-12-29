extends GearStand

# The ladder's two hooks.
const Art := preload("res://scripts/ladder/ladder_art.gd")
const Factory := preload("res://scripts/factory/mobile_factory.gd")
# In the workshop's own coordinates, at the height of the hanging ladder's feet: over the track,
# between the ramp and the worktable.
const MOUNT := Vector3(-Factory.GRILLES, 0.06, 2.0)
const HANG := Vector3(0, 0, 0.21) # Where the folded ladder hangs, from here.
const RUNG := Art.PITCH * 5 # The rung the hooks hold it by.
const HOOK := 0.14 # From the middle to each hook.

func _init() -> void:
	hang = HANG

func _ready() -> void:
	title = "ladder hooks"
	name = "LadderStand"
	position = MOUNT
	rotation.y = -PI / 2
	var art := Geo.group(self, Vector3.ZERO, "Art")
	for side: int in [-1, 1]:
		var x := side * HOOK
		_part(art, Vector3(0.08, 1.5, 0.03), Vector3(x, 0.72, 0.015), Geo.DARK)
		# Spacers back to the wall.
		for y: float in [0.1, 1.25]:
			Geo.box(art, Vector3(0.1, 0.12, 0.2), Vector3(x, y, -0.1), Geo.STEEL)
			Geo.drum(art, 0.018, 0.016, Vector3(x, y, 0.036), Geo.EDGE, Vector3(90, 0, 0), 6)
		_part(art, Vector3(0.06, 0.05, 0.31), Vector3(x, RUNG - 0.045, 0.155), Sol.ORANGE)
		_part(art, Vector3(0.06, 0.13, 0.035), Vector3(x, RUNG - 0.005, 0.29), Sol.ORANGE)
	# A small rest under its feet.
	_part(art, Vector3(0.62, 0.035, 0.3), Vector3(0, -0.02, 0.15), Geo.STEEL)
	_part(art, Vector3(0.62, 0.06, 0.02), Vector3(0, -0.005, 0.31), Sol.ORANGE)
	_sign(art, 0.7, Art.FOLDED + 0.22)
	Geo.batch_static(art)

func _word() -> String:
	return "Ladder"

func _bulk() -> AABB:
	return AABB(Vector3(-0.35, -0.05, 0), Vector3(0.7, Art.FOLDED + 0.05, 0.33))

func _draw_hung(parent: Node3D) -> void:
	Art.folded(parent, null)
