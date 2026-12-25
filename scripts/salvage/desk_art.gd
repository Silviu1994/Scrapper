extends RefCounted

const TEAL := "34676b"
const INK := "182e35"
const CREAM := "e6d8b7"
const RUST := "ab552b"

static func build(root: Node3D, spec: Dictionary) -> void:
	match spec.key:
		"top":
			# The panel faces up. Its folded edge and blotter leave with it.
			Geo.box(root, spec.size, Vector3.ZERO, RUST)
			Geo.box(root, Vector3(1.954, 1.004, 0.018), Vector3(0, 0, -0.02), Geo.EDGE)
			Geo.box(root, Vector3(0.934, 0.618, 0.01), Vector3(-0.233, -0.048, 0.052), INK)
			Geo.box(root, Vector3(0.906, 0.588, 0.01), Vector3(-0.233, -0.048, 0.057), TEAL)
			# Inset ruler at the back of the work surface.
			Geo.box(root, Vector3(1.27, 0.085, 0.009), Vector3(0, 0.38, 0.052), CREAM)
			for i in 41:
				var length := 0.058 if i % 5 == 0 else 0.029
				Geo.box(root, Vector3(0.006, length, 0.005), Vector3((i - 20) * 0.03, 0.34 + length / 2, 0.057), INK)
		"drawer":
			Geo.box(root, spec.size, Vector3.ZERO, TEAL)
			Geo.box(root, Vector3(0.604, 0.321, 0.012), Vector3(0, 0, 0.326), "467c7e")
			Geo.box(root, Vector3(0.352, 0.095, 0.022), Vector3(0, 0.077, 0.334), INK)
			Geo.box(root, Vector3(0.319, 0.072, 0.022), Vector3(0, 0.077, 0.34), CREAM)
			Geo.label(root, "D I S P A T C H", Vector3(0, 0.077, 0.354), 0.043, INK)
			for side: int in [-1, 1]:
				Geo.box(root, Vector3(0.034, 0.047, 0.07), Vector3(side * 0.122, -0.053, 0.36), Geo.STEEL)
			Geo.box(root, Vector3(0.283, 0.047, 0.03), Vector3(0, -0.053, 0.4), CREAM)
		"frame":
			# A welded modesty panel, drawer runners and two trestles.
			Geo.box(root, Vector3(1.72, 0.58, 0.068), Vector3(0, 0.129, -0.39), TEAL)
			Geo.box(root, Vector3(1.81, 0.065, 0.858), Vector3(0, 0.3925, 0), INK)
			Geo.box(root, Vector3(0.732, 0.056, 0.806), Vector3(0.511, -0.04, 0.012), TEAL)
			Geo.box(root, Vector3(0.052, 0.373, 0.805), Vector3(0.17, 0.174, 0.012), TEAL)
			for side: int in [-1, 1]:
				var x := 0.837 * side
				Geo.box(root, Vector3(0.146, 0.747, 0.88), Vector3(x, -0.0135, 0), TEAL)
				Geo.box(root, Vector3(0.148, 0.052, 0.88), Vector3(x, -0.399, 0), INK)
				Geo.box(root, Vector3(0.144, 0.033, 0.014), Vector3(x, 0.25, 0.438), CREAM)
