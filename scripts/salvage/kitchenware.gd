extends RefCounted

# Loose things on a worktop or a table. A layout device names its set in "ware",
# so they are mounted, moved and removed with the piece they stand on.
const PIECES := {
	"kettle": preload("res://data/objects/kettle.tres"),
	"saucepan": preload("res://data/objects/saucepan.tres"),
	"pot": preload("res://data/objects/cooking_pot.tres"),
	"plates": preload("res://data/objects/plate_stack.tres"),
}
# The flat part of each piece of furniture that they can stand on.
const SUPPORT := {"kitchen_base": "worktop", "kitchen_drawers": "worktop", "oven": "top", "dining_table": "top"}
# Set name to [piece, metres from the middle of the support (+Z is its front), degrees].
const SETS := {
	"kettle": [["kettle", Vector2(-0.12, 0.08), 25]],
	"hob": [["saucepan", Vector2(-0.216, 0.2), -20]],
	"pot": [["pot", Vector2(0.02, 0.08), 10]],
	"plates": [["plates", Vector2(0.1, 0.12), 0]],
	"table": [["plates", Vector2(-0.4, 0.04), 0]],
}
const GAP := 0.002

static func fits(key: String, ware: Variant) -> bool:
	return ware is String and ware in SETS and key in SUPPORT

static func mount(parts: Dictionary, id: String, key: String, ware: String, pose: Transform3D) -> void:
	var under: String = id + "/" + SUPPORT[key]
	var support: Dictionary = parts[under]
	var top := (Transform3D(support.basis, support.center) * AABB(-support.size * 0.5, support.size)).end.y
	var rows: Array = SETS[ware]
	for i in rows.size():
		var at := pose * Vector3(rows[i][1].x, 0, rows[i][1].y)
		at.y = top + GAP
		var own := "%s_ware%d" % [id, i]
		var piece: ModularObject = PIECES[rows[i][0]]
		piece.mount(parts, own, at, pose.basis.get_euler().y + deg_to_rad(rows[i][2]))
		for part: Dictionary in piece.parts:
			parts[own + "/" + part.key].rests_on = under
