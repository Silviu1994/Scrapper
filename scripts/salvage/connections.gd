class_name Connections
extends RefCounted

# The number keys. 4 is left empty.
const Travel := preload("res://scripts/factory/travel.gd")
const SLOTS := {KEY_0: "auto", KEY_1: "screwdriver", KEY_2: "wrench", KEY_3: "powered", KEY_5: "plasma"}
const LABEL := {
	"auto": "Auto", "wrench": "Manual wrench", "powered": "Powered cutter", "screwdriver": "Screwdriver",
	"plasma": "Plasma cutter"
}
# The booth tool that is, or powers, each mode.
const UPGRADE := {
	"wrench": "electric_wrench", "screwdriver": "electric_screwdriver", "powered": "powered", "plasma": "powered"
}
const ACCEPTS := {
	"screw": ["screwdriver"],
	"bolt": ["wrench"],
	"weld": ["powered"],
	"steel": ["plasma"]
}
# Asked for each time: the place's name is data, which can't be loaded while this script is.
static var CUTTER_BLOCKER: String:
	get:
		return "Requires the cutter   /   Sold at the %s" % Travel.market()

static func _has_tool(mode: String, purchased: Array) -> bool:
	match mode:
		"auto", "wrench", "screwdriver": return true
		"powered", "plasma": return UPGRADE[mode] in purchased
	return false

static func owned(mode: String, state: GameState) -> bool:
	return _has_tool(mode, state.purchased)

static func rack_slot(mode: String) -> String:
	return "powered" if mode == "plasma" else mode

static func stored(mode: String, state: GameState) -> bool:
	return rack_slot(mode) in state.stored_tools

static func available(mode: String, state: GameState) -> bool:
	return owned(mode, state) and not stored(mode, state)

# The hand tools give way to the electric ones once those are bought.
static func electric(mode: String, purchased: Array) -> bool:
	return mode in ["wrench", "screwdriver"] and UPGRADE[mode] in purchased

static func label(mode: String, purchased: Array) -> String:
	return GameState.UPGRADES[UPGRADE[mode]].title if electric(mode, purchased) else LABEL[mode]

# Seconds one fastener or cut takes with the tool in this mode, as the player owns it.
static func seconds(mode: String, purchased: Array) -> float:
	var hand: Dictionary = ScrapLine.SETTINGS.hand_seconds
	if hand.has(mode) and not electric(mode, purchased):
		return hand[mode]
	return GameState.UPGRADES[UPGRADE[mode]].seconds

static func can_work(connection: String, purchased: Array) -> bool:
	for tool: String in ACCEPTS.get(connection, []):
		if _has_tool(tool, purchased):
			return true
	return false

# Auto keeps a carried tool in hand between targets.
static func select(connection: String, mode: String, state: GameState) -> String:
	if mode != "auto":
		return mode if available(mode, state) else ""
	var required: String = ACCEPTS.get(connection, [""])[0]
	if required and owned(required, state):
		return required if available(required, state) else ""
	for carried: String in ["powered", "wrench", "screwdriver"]:
		if available(carried, state):
			return carried
	return ""

static func blocker(connection: String, mode: String, state: GameState) -> String:
	if not ACCEPTS.has(connection):
		return "Unknown attachment"
	var tool := select(connection, mode, state)
	if tool in ACCEPTS[connection]:
		return ""
	var required: String = ACCEPTS[connection][0]
	if not owned(required, state):
		return CUTTER_BLOCKER
	if stored(required, state):
		return "%s is on the tool rack" % rack_label(required, state.purchased)
	return "Requires " + label(required, state.purchased).to_lower()

static func rack_label(mode: String, purchased: Array) -> String:
	return "Cutter" if rack_slot(mode) == "powered" else label(mode, purchased)
