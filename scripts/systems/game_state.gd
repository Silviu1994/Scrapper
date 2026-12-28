class_name GameState
extends Node

signal component_installed(id: String)
signal inventory_changed
signal upgrade_purchased(id: String)

const UPGRADES: Dictionary[String, UpgradeDefinition] = {
	"electric_screwdriver": preload("res://data/upgrades/electric_screwdriver.tres"),
	"electric_wrench": preload("res://data/upgrades/electric_wrench.tres"),
	"powered": preload("res://data/upgrades/powered.tres"),
	"shredder": preload("res://data/upgrades/shredder.tres"),
	"smelter": preload("res://data/upgrades/smelter.tres"),
	"speed": preload("res://data/upgrades/speed.tres"),
	"radio": preload("res://data/upgrades/radio.tres"),
}
# The sound choice outlives the scene, so starting a map again keeps it.
static var _sound_choice := true
var sound_enabled := _sound_choice:
	set(value):
		sound_enabled = value
		_sound_choice = value
var purchased: Array[String] = []
var refined: Dictionary[String, int] = {"metal": 0}
var line := ScrapLine.new()

# What the Sol booth sells, in the order it shows them.
static func booth_tools() -> Array[String]:
	var ids: Array[String] = []
	for id: String in UPGRADES:
		if UPGRADES[id].price:
			ids.append(id)
	return ids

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
	return ScrapLine.Slots.matches_ingredient(line.catalog[id], ingredient)

func available_ingredients(ingredient: String) -> int:
	var count := 0
	for id in _stock():
		if _matches(id, ingredient):
			count += 1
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
		selection.append(match_id)
		stock.erase(match_id)
	return selection

func purchase_blocker(id: String) -> String:
	if not UPGRADES.has(id):
		return "Unknown upgrade"
	if id in purchased:
		return "Installed"
	if UPGRADES[id].price:
		return "Sold at the Sol booth"
	if line.held_iron > 0:
		return "Store the ingot first"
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
		if source == line.held:
			line.held = ""
		else:
			line.dropped.erase(source)
			line.racked_parts.erase(source)
	refined.metal -= item.metal
	# Spend the stock in the tray first, then draw from the rack if needed.
	line.racked_iron = mini(line.racked_iron, refined.metal)
	purchased.append(id)
	for source in inputs:
		component_installed.emit(source)
	upgrade_purchased.emit(id)
	inventory_changed.emit()
	return true
