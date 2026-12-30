extends GearStand

# The worktable's two hooks, between the ladder and the scrapper's button. It hangs from them by one
# long edge, folded, with its legs towards the yard.
const Art := preload("res://scripts/worktable/worktable_art.gd")
const Factory := preload("res://scripts/factory/mobile_factory.gd")
# In the workshop's own coordinates, at the height of the hanging table's lower edge: over the track.
const MOUNT := Vector3(-Factory.GRILLES, 0.12, 3.5)
const HANG := Vector3(0, 0, 0.035) # Where the folded table hangs, from here.
const HOOK := 0.45 # From the middle to each hook.
const HEIGHT := Art.SIZE.z # Of the folded table as it hangs.
const SIGN := HEIGHT + 0.24

func _init() -> void:
	hang = HANG

func _ready() -> void:
	title = "worktable hooks"
	name = "WorktableStand"
	position = MOUNT
	rotation.y = -PI / 2
	var art := Geo.group(self, Vector3.ZERO, "Art")
	var lip := HANG.z + Art.THICK + 0.018
	for side: int in [-1, 1]:
		var x := side * HOOK
		_part(art, Vector3(0.08, HEIGHT + 0.12, 0.03), Vector3(x, HEIGHT * 0.5, 0.015), Geo.DARK)
		# Spacers back to the wall.
		for y: float in [0.1, HEIGHT - 0.1]:
			Geo.box(art, Vector3(0.1, 0.12, 0.2), Vector3(x, y, -0.1), Geo.STEEL)
		# Over its top edge.
		_part(art, Vector3(0.06, 0.045, lip), Vector3(x, HEIGHT + 0.025, lip * 0.5), Sol.ORANGE)
		_part(art, Vector3(0.06, 0.13, 0.035), Vector3(x, HEIGHT - 0.02, lip), Sol.ORANGE)
		# A small rest under its lower edge.
		_part(art, Vector3(0.14, 0.035, lip), Vector3(x, -0.02, lip * 0.5), Geo.STEEL)
		_part(art, Vector3(0.14, 0.065, 0.025), Vector3(x, -0.005, lip), Sol.ORANGE)
	_sign(art, 0.9, SIGN)
	Geo.batch_static(art)

func _word() -> String:
	return "Worktable"

func _bulk() -> AABB:
	var wide := Art.SIZE.x + 0.02
	return AABB(Vector3(-wide * 0.5, -0.05, 0), Vector3(wide, HEIGHT + 0.1, HANG.z + Art.THICK + 0.05))

func _draw_hung(parent: Node3D) -> void:
	Art.folded(parent, null)
