class_name GameState
extends Node

signal component_installed(id: String)
signal inventory_changed
signal upgrade_purchased(id: String)

# Old demo saves may already have paid for storage. Preserve that cost and
# the installed lockers, but every current pickup is a single physical load.
const LEGACY_UPGRADES := ["pack1", "pack2", "refinery"]
const UPGRADES: Dictionary[String, UpgradeDefinition] = {
	"wrench": preload("res://data/upgrades/wrench.tres"),
	"shredder": preload("res://data/upgrades/shredder.tres"),
	"smelter": preload("res://data/upgrades/smelter.tres"),
	"powered": preload("res://data/upgrades/powered.tres"),
	"speed": preload("res://data/upgrades/speed.tres"),
	"radio": preload("res://data/upgrades/radio.tres"),
	"pack1": preload("res://data/upgrades/pack1.tres"),
	"pack2": preload("res://data/upgrades/pack2.tres"),
	"refinery": preload("res://data/upgrades/refinery.tres"),
}
var sound_enabled := true
var purchased: Array[String] = []
var block_exited := false
# Total obtainable inside the fence, including collected and uncut materials.
var tier_one_budget := Vector2i.ZERO
@export var starting_capacity := 20
var capacity: int:
	get:
		if "pack2" in purchased:
			return UPGRADES.pack2.capacity
		return UPGRADES.pack1.capacity if "pack1" in purchased else starting_capacity
var backpack: Dictionary[String, int] = {"scrap": 0, "electronics": 0}
var raw: Dictionary[String, int] = {"scrap": 0, "electronics": 0}
var refined: Dictionary[String, int] = {"metal": 0, "circuits": 0}
var refinery_fraction := 0.0
var line := ScrapLine.new()

func _ready() -> void:
	line.setup(self)

func _physics_process(delta: float) -> void:
	line.advance(delta)

# Only live, intact parts within the workshop inventory can fund a recipe.
func _stock() -> Array[String]:
	var ids: Array[String] = []
	if line.held:
		ids.append(line.held)
	for key: String in line.racked_parts:
		ids.append(key)
	return ids

func _matches(id: String, ingredient: String) -> bool:
	return line.boards_done(id) == 0 and ScrapLine.Slots.matches_ingredient(line.catalog[id], ingredient)

func available_ingredients(ingredient: String) -> int:
	var count := 0
	for id in _stock():
		if _matches(id, ingredient):
			count += 1
	if ingredient == "Power unit" and count == 0 and refined.circuits >= 10:
		return 1
	return count

func recipe_parts(id: String) -> Array[String]:
	var selection: Array[String] = []
	var stock := _stock()
	for ingredient in UPGRADES[id].ingredients:
		var match_id := ""
		for source in stock:
			if _matches(source, ingredient):
				match_id = source
				break
		# Older jobs may already have converted all electronics into circuits.
		if not match_id and id == "powered" and refined.circuits >= 10:
			match_id = "legacy/circuits"
		selection.append(match_id)
		stock.erase(match_id)
	return selection

func purchase_blocker(id: String) -> String:
	if not UPGRADES.has(id) or id in LEGACY_UPGRADES:
		return "Unknown upgrade"
	if id in purchased:
		return "Installed"
	if line.held_iron > 0:
		return "Store the ingots first"
	var item := UPGRADES[id]
	if item.prerequisite != "" and item.prerequisite not in purchased:
		return "Requires " + UPGRADES[item.prerequisite].title
	if line.held_device or (line.held and not line.is_valuable(line.held)):
		return "Set down load first"
	if refined.metal < item.metal:
		return "Need %d more iron" % (item.metal - refined.metal)
	if "" in recipe_parts(id):
		return "Missing parts"
	return ""

func purchase(id: String) -> bool:
	if not purchase_blocker(id).is_empty():
		return false
	var item := UPGRADES[id]
	var inputs := recipe_parts(id)
	line.crafted[id] = inputs
	for source in inputs:
		if source == "legacy/circuits":
			refined.circuits -= 10
		elif source == line.held:
			line.held = ""
		else:
			line.dropped.erase(source)
			line.racked_parts.erase(source)
	refined.metal -= item.metal
	# Spend stock at the Smelter first, then draw from the rack if needed.
	line.racked_iron = mini(line.racked_iron, refined.metal)
	purchased.append(id)
	for source in inputs:
		if source != "legacy/circuits":
			component_installed.emit(source)
			if line.catalog[source].kind == "wreck":
				line.catalog.erase(source)
	upgrade_purchased.emit(id)
	inventory_changed.emit()
	return true

func carried() -> int:
	return backpack.scrap + backpack.electronics

func pending() -> int:
	return raw.scrap + raw.electronics

func deposit() -> int:
	var amount := carried()
	if amount > 0:
		for key in backpack:
			raw[key] += backpack[key]
			backpack[key] = 0
		inventory_changed.emit()
	return amount

func refine(units: int) -> void:
	if units <= 0 or pending() == 0:
		return
	var scrap := mini(raw.scrap, units)
	var electronics := mini(raw.electronics, units - scrap)
	raw.scrap -= scrap
	raw.electronics -= electronics
	refined.metal += scrap
	refined.circuits += electronics
	inventory_changed.emit()
