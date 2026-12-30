extends RefCounted

# Pulling up over a ledge. The way is swept with the player's own shape in three straight moves,
# up, forward and down onto something to stand on, so it never goes through a wall or a ceiling.
const LOW := 0.45 # A jump does for anything this low.
const CHEST := 1.45 # The most the feet are pulled up.
const NEAR := 0.35 # How close the ledge has to be.
const DROP := 4.0 # The furthest down the other side.
const BACK := 0.02 # Leant away on the way up, so a lip already touched does not catch the head.
const PAST: Array[float] = [0.45, 0.55, 0.7, 0.9] # On from where the ledge was met, to be past its face.

# The three places the feet pass through, or nothing where there is nothing to climb.
# A "yard" with an area keeps a player who is inside it from climbing out of it.
static func way(body: CharacterBody3D, yard: Rect2, crouched: bool) -> PackedVector3Array:
	var from := body.global_transform
	var ahead := -from.basis.z
	var met := KinematicCollision3D.new()
	var low := from.translated(Vector3.UP * LOW)
	# A slope that can be walked up is no ledge. Crouched, the head fits under a lip such as the edge
	# of a roof sheet, so it is felt for a little higher too.
	if not _meets(body, from, ahead * NEAR, met) and not (crouched and _meets(body, low, ahead * NEAR, met)):
		return PackedVector3Array()
	if not body.test_move(low, ahead * NEAR):
		return PackedVector3Array()
	var reached := met.get_travel().length()
	var inside := yard.has_area() and yard.has_point(Vector2(from.origin.x, from.origin.z))
	var rise := LOW
	while rise < CHEST:
		rise = minf(rise + 0.05, CHEST)
		var up := Vector3.UP * rise - ahead * BACK
		if body.test_move(from, up):
			break # Something overhead.
		var raised := from.translated(up)
		for past in PAST:
			var forward := ahead * (reached + past + BACK)
			if body.test_move(raised, forward):
				break
			var over := raised.translated(forward)
			var ground := KinematicCollision3D.new()
			if not body.test_move(over, Vector3.DOWN * (rise + DROP), ground) or ground.get_angle() > body.floor_max_angle:
				continue
			var landing := over.origin + ground.get_travel()
			# Not onto the ground it started from, short of the ledge or still against it.
			if past < PAST[-1] and absf(landing.y - from.origin.y) < LOW:
				continue
			if inside and not yard.has_point(Vector2(landing.x, landing.z)):
				continue
			return PackedVector3Array([raised.origin, over.origin, landing])
	return PackedVector3Array()

# Whether this move runs into something too steep to walk up.
static func _meets(body: CharacterBody3D, from: Transform3D, move: Vector3, met: KinematicCollision3D) -> bool:
	return body.test_move(from, move, met) and met.get_angle() > body.floor_max_angle
