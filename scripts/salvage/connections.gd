class_name Connections
extends RefCounted

const MODES := ["auto", "wrench", "ratchet", "powered", "screwdriver", "plasma"]
const LABEL := {
	"auto": "Auto", "wrench": "Manual wrench", "ratchet": "Ratchet wrench",
	"powered": "Powered cutter", "screwdriver": "Screwdriver", "plasma": "Plasma cutter"
}
const ACCEPTS := {
	"screw": ["screwdriver"],
	"bolt": ["wrench", "ratchet"],
	"seized": ["ratchet"],
	"weld": ["powered"],
	"steel": ["plasma"]
}

static func _has_tool(mode: String, purchased: Array) -> bool:
	match mode:
		"auto", "wrench", "screwdriver": return true
		"ratchet": return "wrench" in purchased
		"powered", "plasma": return "powered" in purchased
	return false

static func owned(mode: String, state: GameState) -> bool:
	return _has_tool(mode, state.purchased)

static func can_work(connection: String, purchased: Array) -> bool:
	for tool: String in ACCEPTS.get(connection, []):
		if _has_tool(tool, purchased):
			return true
	return false

# Select only equipment actually in the player's workshop. Auto may still
# return an incompatible tool when the correct one hasn't been purchased.
static func select(connection: String, mode: String, state: GameState) -> String:
	if mode != "auto":
		return mode
	if connection == "screw":
		return "screwdriver"
	if connection in ["bolt", "seized"] and owned("ratchet", state):
		return "ratchet"
	if connection not in ["bolt", "seized"] and owned("powered", state):
		return "plasma" if connection == "steel" else "powered"
	return "wrench"

static func blocker(connection: String, mode: String, state: GameState) -> String:
	if not ACCEPTS.has(connection):
		return "Unknown attachment"
	var tool := select(connection, mode, state)
	if owned(tool, state) and tool in ACCEPTS[connection]:
		return ""
	var required: String = ACCEPTS[connection][0]
	return "Requires " + String(LABEL[required]).to_lower()
