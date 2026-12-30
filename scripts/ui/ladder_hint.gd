extends RefCounted

# Which part of a thing lies on top of it, too high to see its fasteners from the floor. Worked out from
# the fasteners themselves: free to be taken off, every one still in faces up and is above the eyes of
# the player standing. The card of any part of the same thing names it. Only for things that stand free.
const Reach := preload("res://scripts/player/reach.gd")
const UP := 0.9 # How much of a fastener's way out has to point up.

var _object := ""
var _ids: Array[String] = [] # The parts of that thing with a fastener facing up.

# Call when something was taken, set down or turned over.
func forget() -> void:
	_object = ""
	_ids.clear()

# The part to name while the player looks at "part", or null. Of several, the one whose fasteners are
# lowest: the first a climb comes to.
func find(town: ScrapTown, part: ScrapComponent) -> ScrapComponent:
	var player := town.player
	if player.ladder or not town.ladder or not applies(part):
		return null
	_scan(town, part.data.object_id)
	var feet := player.global_position.y
	# A jump does not take the line away.
	if not player.is_on_floor() and player.velocity.y != 0.0:
		feet = Reach.floor_under(player)
	var found: ScrapComponent = null
	var lowest := INF
	for id: String in _ids:
		var other: ScrapComponent = town.parts.get(id)
		if not other:
			continue
		var height := _height(town.line, other)
		if height > feet + player.standing_eyes() and height < lowest and _free(town, id):
			found = other
			lowest = height
	return found

# Not a building, whose roof has a line of its own, nor a vehicle on a lift, where the button does the
# job: a ladder would send the player the wrong way.
static func applies(part: ScrapComponent) -> bool:
	return not part.data.has("footprint") and not part.data.has("lift")

func _scan(town: ScrapTown, object_id: String) -> void:
	if object_id == _object:
		return
	forget()
	_object = object_id
	for id: String in town.line.catalog:
		if town.line.catalog[id].object_id == object_id and town.parts[id].bolts.any(_faces_up):
			_ids.append(id)

# The lowest of the fasteners still in, or -INF when none is or one of them does not face up.
static func _height(line: ScrapLine, part: ScrapComponent) -> float:
	var lowest := INF
	for i in part.bolts.size():
		if line.progress(part.id, i) >= 1.0:
			continue
		if not _faces_up(part.bolts[i]):
			return -INF
		lowest = minf(lowest, part.bolts[i].global_position.y)
	return lowest if lowest < INF else -INF

static func _faces_up(head: Node3D) -> bool:
	return head.global_basis.z.normalized().y > UP

# Nothing covers it or rests on it, and the tool for it is owned.
static func _free(town: ScrapTown, id: String) -> bool:
	var index := 0
	while index < town.line.catalog[id].bolts - 1 and town.line.progress(id, index) >= 1.0:
		index += 1
	return town.line.blocker(id, index).is_empty() and town.access_blocker(id).is_empty()
