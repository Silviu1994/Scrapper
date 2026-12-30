class_name CartStand
extends Station

# The brackets on the truck's side away from the house that the cart hangs on, wheels out. E here
# takes it down, hangs it up, or brings it back from anywhere. Local +Z is out from the wall.
const Sol := preload("res://scripts/salvage/washer_casing.gd")
const Art := preload("res://scripts/cart/cart_art.gd")
const Factory := preload("res://scripts/factory/mobile_factory.gd")
const Layout := preload("res://scripts/factory/truck_layout.gd")
const LIFT := 0.66 # To the middle of the hanging cart.
const OUT := 0.66 # To the outside of its wheels.
const SIGN := 1.45

var _hung: CollisionShape3D # Where the cart hangs, to aim at while it is there.

# Where the cart's own origin goes when it hangs: deck towards the wall, front towards the ramp.
static func hung(workshop: WorkshopSize) -> Transform3D:
	var facing := Basis(Vector3.UP, Vector3.FORWARD, Vector3.LEFT)
	return Transform3D(facing, Vector3(Art.front(workshop) * 0.5, LIFT, OUT))

func _ready() -> void:
	title = "cart brackets"
	name = "CartStand"
	# In the middle of the bay by the ramp, over its wheels.
	position = Vector3(Factory.GRILLES, 0.1, Layout.middle(0))
	rotation.y = PI / 2
	var art := Geo.group(self, Vector3.ZERO, "Art")
	var top := LIFT + 0.6
	for side: int in [-1, 1]:
		var x := side * 0.62
		_part(art, Vector3(0.08, top + 0.1, 0.035), Vector3(x, top * 0.5 + 0.02, 0.018), Geo.DARK)
		# Spacers back to the wall.
		for y: float in [0.15, top - 0.12]:
			Geo.box(art, Vector3(0.1, 0.12, 0.18), Vector3(x, y, -0.09), Geo.STEEL)
			Geo.drum(art, 0.02, 0.018, Vector3(x, y, 0.042), Geo.EDGE, Vector3(90, 0, 0), 6)
		# A ledge the lower rail rests on, and a hook over the upper one.
		_part(art, Vector3(0.11, 0.035, 0.36), Vector3(x, 0.035, 0.19), Geo.STEEL)
		_part(art, Vector3(0.11, 0.085, 0.03), Vector3(x, 0.06, 0.385), Sol.ORANGE)
		_part(art, Vector3(0.06, 0.04, 0.3), Vector3(x, top + 0.025, 0.16), Sol.ORANGE)
		_part(art, Vector3(0.06, 0.1, 0.03), Vector3(x, top - 0.005, 0.3), Sol.ORANGE)
	_part(art, Vector3(0.62, 0.19, 0.04), Vector3(0, SIGN, 0.03), Geo.DARK)
	Geo.label(art, "CART", Vector3(0, SIGN, 0.053), 0.1, Geo.PAINT)
	for side: int in [-1, 1]:
		Geo.box(art, Vector3(0.05, 0.19, 0.05), Vector3(side * 0.29, SIGN, -0.01), Geo.STEEL)
	Geo.batch_static(art)

# Seen but never used.
func decorate(workshop: WorkshopSize) -> void:
	collision_layer = 0
	var holder := Geo.group(self, Vector3.ZERO, "HungCart")
	holder.transform = hung(workshop)
	Art.build(holder, workshop).handle.rotation.x = Art.FOLDED
	var body := StaticBody3D.new()
	body.name = "Block"
	add_child(body)
	body.position = Vector3(0, LIFT, OUT * 0.5 + 0.02)
	Geo.hitbox(body, _room(workshop))

# The room the hanging cart takes can be aimed at only while it hangs there.
func show_hung(value: bool, workshop: WorkshopSize) -> void:
	if not _hung:
		var box := BoxShape3D.new()
		box.size = _room(workshop)
		_hung = CollisionShape3D.new()
		_hung.shape = box
		_hung.position = Vector3(0, LIFT, OUT * 0.5 + 0.02)
		add_child(_hung)
	_hung.disabled = not value

# The room the hanging cart takes, from the brackets.
func _room(workshop: WorkshopSize) -> Vector3:
	return Vector3(-Art.front(workshop), workshop.cart_deck.x + 0.1, OUT - 0.04)

# Drawn and made solid in one go, so what is seen can be aimed at.
func _part(art: Node3D, size: Vector3, at: Vector3, color: String) -> void:
	Geo.box(art, size, at, color)
	var box := BoxShape3D.new()
	box.size = size
	var shape := CollisionShape3D.new()
	shape.shape = box
	shape.position = at
	add_child(shape)
