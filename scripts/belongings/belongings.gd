extends Node3D

# Moving in: the player's own things wait in a bag on the bunk and are put in their places by hand. E on
# the bag takes one out, E on its outline sets it down, E on the bag puts it back. Each thing set down is
# saved at once, and the empty bag goes. What is only in the hands is never saved, so it is never lost.
const Belonging := preload("res://scripts/belongings/belonging.gd")
const Spot := preload("res://scripts/belongings/belonging_spot.gd")
const Bag := preload("res://scripts/belongings/bag.gd")
## In the order they come out. "node" is what the cab draws in its place (the picture is the workshop's
## own thing), "box" is what is aimed at there, "held" is where it is seen in the hands and "size" how large,
## so that it stands clear of the card above and the line below.
const THINGS: Array[Dictionary] = [
	{"key": "picture", "title": "family picture", "node": "",
		"box": AABB(Vector3(-0.13, -0.09, -0.07), Vector3(0.26, 0.19, 0.1)),
		"held": Vector3(0, -0.21, -0.6), "size": 1.0},
	{"key": "bear", "title": "teddy bear", "node": "TeddyBear",
		"box": AABB(Vector3(-0.14, 0.05, -0.12), Vector3(0.28, 0.39, 0.26)),
		"held": Vector3(0, -0.32, -0.65), "size": 0.45},
	{"key": "car", "title": "toy car", "node": "ToyCar",
		"box": AABB(Vector3(-0.1, -0.005, -0.07), Vector3(0.2, 0.13, 0.14)),
		"held": Vector3(0, -0.22, -0.52), "size": 1.0},
	{"key": "plant", "title": "plant", "node": "Plant",
		"box": AABB(Vector3(-0.15, 0.0, -0.13), Vector3(0.3, 0.44, 0.27)),
		"held": Vector3(0, -0.32, -0.65), "size": 0.45},
]
## Where the bag lies, in the cab: on the blanket, clear of the pillow and of the bear's place.
const BAG := Vector3(-1.53, 0.834, 1.33)
const BAG_TURN := 97.0

var town: ScrapTown
var save: SolSave
var placed: Array[String] = []
var bag := Bag.new()
var things: Array[Belonging] = [] # In THINGS order.
var _from := 0 # The bag offers this one next, or the first after it that is still in it.
var _shelf_layer := 0

static func all() -> Array[String]:
	var keys: Array[String] = []
	for row in THINGS:
		keys.append(row.key)
	return keys

# "fresh" is a new game that is not signed for yet. A save that says nothing of the things has them all
# in place, as every save from before there was a bag.
func setup(world: ScrapTown, kept: SolSave, fresh: bool) -> void:
	town = world
	save = kept
	var listed: Variant = save.start_state().get("placed", [] if fresh else all())
	for key: Variant in listed if listed is Array else all():
		if key in all() and key not in placed:
			placed.append(key)
	var cab: Node3D = town.crawler.get_node("Cab")
	cab.add_child(bag)
	bag.position = BAG
	bag.rotation_degrees.y = BAG_TURN
	_shelf_layer = town.picture.hooks.collision_layer
	for row in THINGS:
		var spot := Spot.new()
		var node: Node3D = cab.find_child(row.node, true, false) if row.node else null
		if node:
			node.get_parent().add_child(spot)
			spot.transform = node.transform
		else:
			town.crawler.add_child(spot)
			spot.global_transform = town.picture.home
		spot.fit(row.box)
		var thing := Belonging.new()
		thing.row = row
		thing.title = row.title
		thing.name = "Belonging" + String(row.key).capitalize()
		add_child(thing)
		thing.setup(town, spot)
		thing.notice.connect(town.notice.emit)
		thing.cue.connect(town.cue.emit)
		thing.belongings = self
		things.append(thing)
		_show(row, row.key in placed)
	_show_bag()

# The thing in the hands, or null.
func held() -> Belonging:
	for thing in things:
		if thing.carried:
			return thing
	return null

# What the bag gives next, or null.
func next() -> Belonging:
	for i in things.size():
		var thing := things[(_from + i) % things.size()]
		if not thing.carried and thing.row.key not in placed:
			return thing
	return null

# Why nothing can be set down over this box of the world: a place still waiting for its belonging.
func claim(box: AABB) -> String:
	for thing in things:
		if thing.row.key not in placed and (thing.hooks.global_transform * (thing.row.box as AABB)).intersects(box):
			return "Keep the %s's place clear" % thing.title
	return ""

# E. True when it was about the bag or what came out of it.
func interact(target: Node3D) -> bool:
	var thing := held()
	if not thing:
		if target != bag:
			return false
		if town.line.hands_full():
			town.notice.emit("Empty your hands first")
		elif next():
			next().take()
		return true
	if target == bag:
		put_back()
		town.cue.emit("deposit")
	elif target == thing.hooks:
		thing.put()
	elif target is WheelSeat or target is SolKiosk or (town.cart and town.cart.owns(target)) \
			or (town.compactor and town.compactor.owns(target)):
		pass # Its card says to put the thing down first.
	elif target is Station or target is ScrapComponent and (target.data.kind == "door" or target.data.get("inner_door", false)):
		town.notice.emit("Put the %s down first" % thing.title)
	else:
		town.notice.emit(thing.elsewhere())
	return true

# Back in the bag, which then offers the one after it, so they can be placed in any order.
func put_back() -> void:
	var thing := held()
	if thing:
		_from = (things.find(thing) + 1) % things.size()
		thing.go_home()
		town.notice.emit("") # No line about it stays up over empty hands.

# Down in its own place, and saved. False where it could not be saved, and it stays in the hands.
func place(thing: Belonging) -> bool:
	var now := placed.duplicate()
	now.append(thing.row.key)
	var error := save.set_start_state({"placed": now})
	if error:
		town.notice.emit(error)
		return false
	placed = now
	thing.go_home()
	_show(thing.row, true)
	_show_bag()
	town.cue.emit("detach")
	town.notice.emit("")
	return true

# The card for the bag or for a thing's place: [title, side note, what can be done, whether it can].
func card(target: Node3D) -> Array:
	var thing := held()
	if target == bag:
		if thing:
			return ["Your bag", "", "[ E ]   Put it back", true]
		if town.line.hands_full():
			return ["Your bag", "", "Empty your hands first", false]
		return ["Your bag", "", "[ E ]   Take out the %s" % next().title, true]
	if thing and target == thing.hooks:
		return [thing.label(), "", "[ E ] [ G ]   Set it down", true]
	return []

func _show(row: Dictionary, there: bool) -> void:
	if row.node:
		(town.crawler.find_child(row.node, true, false) as Node3D).visible = there
		return
	town.picture.visible = there
	town.picture.collision_layer = 2 if there else 0
	town.picture.hooks.collision_layer = _shelf_layer if there else 0

func _show_bag() -> void:
	var waits := placed.size() < things.size()
	bag.visible = waits
	bag.collision_layer = 2 if waits else 0
