extends RefCounted

# The things of the library that stand on a place for a job, mounted from rows of data:
# [catalog key, position on the ground, quarter turns]. The same rows give the same part IDs.
const Devices := preload("res://scripts/salvage/device_catalog.gd")

static func mount(catalog: Dictionary, rows: Array) -> void:
	for i in rows.size():
		var row: Array = rows[i]
		Devices.recipe(row[0]).mount(catalog, "place_%d" % i, row[1], row[2] * PI / 2)
