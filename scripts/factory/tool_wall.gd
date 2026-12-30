extends Node3D

# The pegboard where the player's tools can hang. Local +Z faces the aisle.
const SLOT_LAYER := 8 # Aimed at by the interaction ray, with no collision when walking.
const Sol := preload("res://scripts/salvage/washer_casing.gd")
const Finish := Sol.Finish
const HandWrench := preload("res://scripts/player/wrench.gd")
const HandScrewdriver := preload("res://scripts/player/screwdriver.gd")
const ElectricWrench := preload("res://scripts/player/electric_wrench.gd")
const ElectricScrewdriver := preload("res://scripts/player/electric_screwdriver.gd")
const Cutter := preload("res://scripts/player/cutter_art.gd")
const BOARD := "343c3c"

class Slot extends Station:
	var tool: String

## What is shown hanging there now.
var hung: Array[String] = []
var _tools: Node3D
var _slots: Dictionary[String, Slot] = {}
var _models: Dictionary[String, Node3D] = {}
var _purchased: Array = []

func _ready() -> void:
	var board := Geo.group(self, Vector3.ZERO, "Board")
	Geo.box(board, Vector3(1.86, 1.44, 0.04), Vector3(0, 1.66, 0), Finish.IRON)
	Finish.plate(board, Vector3(1.76, 1.34, 0.03), Vector3(0, 1.66, 0.022), BOARD, 0.014)
	for column in 17:
		for row in 12:
			Geo.box(board, Vector3(0.016, 0.016, 0.004), Vector3((column - 8) * 0.1, 1.11 + row * 0.1, 0.039), Geo.RUBBER)
	for side: int in [-1, 1]:
		Geo.box(board, Vector3(0.055, 1.52, 0.075), Vector3(side * 0.94, 1.66, 0.018), Sol.ORANGE)
		for y: float in [1.02, 2.3]:
			Geo.drum(board, 0.024, 0.014, Vector3(side * 0.85, y, 0.044), Geo.EDGE, Sol.AXIS, 6)
	Finish.plate(board, Vector3(1.93, 0.2, 0.11), Vector3(0, 2.47, 0.035), Finish.CREAM, 0.028)
	Geo.label(board, "TOOLS", Vector3(-0.3, 2.47, 0.095), 0.105, Sol.INK)
	var badge := Geo.group(board, Vector3(0.66, 2.47, 0.095), "Maker")
	Sol.badge(badge, Vector3.ZERO, 0.19)
	Geo.box(board, Vector3(1.6, 0.022, 0.05), Vector3(0, 2.355, 0.07), "ffe4b6", false, Vector3.ZERO, true)
	# A catch ledge under the tools, with a tray of spare screws.
	Geo.box(board, Vector3(1.86, 0.035, 0.17), Vector3(0, 0.94, 0.065), Geo.STEEL)
	Geo.box(board, Vector3(1.86, 0.055, 0.015), Vector3(0, 0.955, 0.155), Sol.ORANGE)
	Geo.box(board, Vector3(0.32, 0.05, 0.11), Vector3(0.62, 0.985, 0.07), Geo.DARK)
	for i in 14:
		Geo.drum(board, 0.008, 0.04, Vector3(0.5 + i % 7 * 0.04, 1.015, 0.045 + i / 7 * 0.045), Geo.EDGE, Vector3(0, i * 27, 90), 6)
	Geo.lamp(board, Vector3(0, 2.2, 0.45), "ffdcae", 0.35, 1.8)
	_slot("screwdriver", Vector3(0.46, 1.91, 0.19), Vector3(0.82, 0.76, 0.32))
	_slot("wrench", Vector3(-0.46, 1.91, 0.19), Vector3(0.82, 0.76, 0.32))
	_slot("powered", Vector3(-0.05, 1.24, 0.22), Vector3(1.38, 0.56, 0.38))
	for label: Array in [["WRENCH", -0.46, 2.26], ["SCREWDRIVER", 0.46, 2.26], ["CUTTER", -0.05, 1.49]]:
		Geo.label(board, label[0], Vector3(label[1], label[2], 0.044), 0.047, Finish.CREAM)
	Geo.batch_static(board)

func _slot(tool: String, at: Vector3, size: Vector3) -> void:
	var slot := Slot.new()
	slot.tool = tool
	slot.name = tool.capitalize() + "Slot"
	slot.collision_layer = SLOT_LAYER
	slot.collision_mask = 0
	add_child(slot)
	slot.position = at
	Geo.hitbox(slot, size)
	_slots[tool] = slot

func show_tools(purchased: Array, stored: Array) -> void:
	if not _tools or _purchased != purchased:
		_build_tools(purchased)
		_purchased = purchased.duplicate()
	hung.clear()
	for tool: String in _slots:
		var model := _models.get(tool) as Node3D
		if model:
			model.visible = tool in stored
			if model.visible:
				hung.append(_slots[tool].title.to_lower().trim_prefix("manual "))

# An electric tool replaces the hand tool in the same slot.
func _build_tools(purchased: Array) -> void:
	if _tools:
		remove_child(_tools)
		_tools.queue_free()
	_tools = Geo.group(self, Vector3.ZERO, "Tools")
	_models.clear()
	for tool: String in _slots:
		_slots[tool].title = Connections.rack_label(tool, purchased)
	if Connections.electric("screwdriver", purchased):
		_hang("screwdriver", ElectricScrewdriver.new(), Vector3(0.24, 1.98, 0.14), 90.0, 2.3)
		_hooks([Vector3(0.34, 2.05, 0), Vector3(0.6, 2.05, 0)])
	else:
		_hang("screwdriver", HandScrewdriver.new(), Vector3(0.5, 2.1, 0.09), 0.0, 2.8)
		_hooks([Vector3(0.44, 1.73, 0), Vector3(0.56, 1.73, 0)])
	if Connections.electric("wrench", purchased):
		_hang("wrench", ElectricWrench.new(), Vector3(-0.72, 1.98, 0.15), 90.0, 2.1)
		_hooks([Vector3(-0.58, 2.05, 0), Vector3(-0.34, 2.05, 0)])
	else:
		_hang("wrench", HandWrench.new(), Vector3(-0.46, 2.02, 0.09), 0.0, 3.0)
		_hooks([Vector3(-0.55, 1.94, 0), Vector3(-0.37, 1.94, 0)])
	if "powered" in purchased:
		var body := Geo.group(_tools, Vector3(-0.06, 1.24, 0.21), "HungCutter")
		body.rotation_degrees.y = 90
		body.scale = Vector3.ONE * 1.5
		Cutter.build(body).plasma.hide()
		_models["powered"] = body
	_hooks([Vector3(-0.3, 1.1, 0), Vector3(0.12, 1.1, 0)])

# The hand tools pose themselves as they enter the tree, so they are placed after it.
func _hang(slot: String, tool: Node3D, at: Vector3, yaw: float, size: float) -> void:
	_tools.add_child(tool)
	tool.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)).scaled(Vector3.ONE * size), at)
	_models[slot] = tool

func _hooks(places: Array) -> void:
	for at: Vector3 in places:
		Geo.box(_tools, Vector3(0.035, 0.035, 0.11), at + Vector3(0, 0, 0.075), Finish.STEEL)
		Geo.box(_tools, Vector3(0.042, 0.065, 0.022), at + Vector3(0, 0.02, 0.135), Sol.ORANGE)
