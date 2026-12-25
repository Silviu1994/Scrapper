extends RefCounted

const RED := "b43f2d"
const LIP := "77271d"
const LINER := "243039"
const CREAM := "efdbba"
const AXIS := Vector3(90, 0, 0)

static func build(root: Node3D, spec: Dictionary) -> void:
	match spec.key:
		"lid":
			Geo.box(root, spec.size, Vector3.ZERO, RED)
			Geo.box(root, Vector3(1.14, 0.66, 0.03), Vector3(0, 0, -0.08), LIP)
			for side: int in [-1, 1]:
				Geo.box(root, Vector3(0.149, 0.036, 0.18), Vector3(side * 0.422, -0.33, -0.005), Geo.EDGE)
				Geo.box(root, Vector3(0.103, 0.04, 0.068), Vector3(side * 0.422, -0.339, -0.012), LINER)
				Geo.box(root, Vector3(0.072, 0.106, 0.142), Vector3(side * 0.185, 0, 0.16), Geo.STEEL)
				Geo.box(root, Vector3(0.54, 0.027, 0.014), Vector3(0, side * 0.24, 0.097), LIP)
			Geo.drum(root, 0.052, 0.436, Vector3(0, 0, 0.229), LINER, Vector3(0, 0, 90))
			for i in 7:
				Geo.drum(root, 0.054, 0.013, Vector3((i - 3) * 0.04, 0, 0.229), Geo.STEEL, Vector3(0, 0, 90))
		"tray":
			Geo.box(root, spec.size, Vector3.ZERO, LINER)
			# The socket set is a single metal load. The recessed hex openings
			# differ from the two teal fasteners that hold the tray down.
			for i in 5:
				var radius := 0.04 + i * 0.006
				var pos := Vector3((i - 2) * 0.133, 0.106, 0.075)
				Geo.drum(root, radius, 0.068, pos, Geo.EDGE, AXIS, 16)
				Geo.drum(root, radius * 0.62, 0.006, pos + Vector3.BACK * 0.034, Geo.RUBBER, AXIS, 6)
			Geo.box(root, Vector3(0.89, 0.024, 0.048), Vector3(0, -0.014, 0.061), Geo.STEEL)
			Geo.drum(root, 0.024, 0.622, Vector3(0.012, -0.139, 0.065), Geo.EDGE, Vector3(0, 0, 90))
			Geo.drum(root, 0.049, 0.308, Vector3(-0.235, -0.139, 0.073), Geo.ORANGE, Vector3(0, 0, 90))
			Geo.drum(root, 0.075, 0.05, Vector3(0.312, -0.139, 0.066), Geo.EDGE, AXIS)
		"case":
			Geo.box(root, spec.size, Vector3.ZERO, RED)
			Geo.box(root, Vector3(1.108, 0.05, 0.625), Vector3(0, -0.135, 0), LINER)
			Geo.box(root, Vector3(1.02, 0.012, 0.557), Vector3(0, 0.158, 0), LIP)
			for side: int in [-1, 1]:
				Geo.box(root, Vector3(0.035, 0.165, 0.62), Vector3(side * 0.5325, 0.245, 0), RED)
				Geo.box(root, Vector3(1.03, 0.165, 0.03), Vector3(0, 0.245, side * 0.295), RED)
				Geo.box(root, Vector3(0.149, 0.119, 0.027), Vector3(side * 0.422, 0.26, 0.32), Geo.EDGE)
			Geo.box(root, Vector3(0.57, 0.174, 0.014), Vector3(0, 0.1, 0.313), LIP)
			Geo.label(root, "TOOLS   /   05", Vector3(0, 0.1, 0.324), 0.092, CREAM)
