extends RefCounted

const Finish := preload("res://scripts/salvage/washer_finish.gd")
const GLASS := preload("res://scripts/salvage/washer_glass.gdshader")
const LINER := preload("res://scripts/salvage/washer_liner.gdshader")
const STEPS := 72
const NICKEL := "8c867c"
static var _meshes: Dictionary[String, ArrayMesh] = {}
static var _finishes: Dictionary[Shader, ShaderMaterial] = {}

# Each row is radius, depth and vertical offset. A shared indexed mesh per
# profile keeps the curved highlights smooth even on the eccentric inlet.
static func _surface(root: Node3D, key: String, rows: Array[Vector3], paint: String, shader: Shader = null) -> MeshInstance3D:
	if not _meshes.has(key):
		var surface := SurfaceTool.new()
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		var length := 0.0
		for i in rows.size():
			var row := rows[i]
			var prev := rows[maxi(i - 1, 0)]
			var following := rows[mini(i + 1, rows.size() - 1)]
			var slope := (following - row).normalized() + (row - prev).normalized()
			length += (row - prev).length()
			for j in STEPS + 1:
				var u := float(j) / STEPS
				var radial := Vector3.RIGHT.rotated(Vector3.BACK, u * TAU)
				var tangent := Vector3.BACK.cross(radial)
				var across := radial * slope.x + Vector3(0, slope.z, slope.y)
				surface.set_normal(tangent.cross(across).normalized())
				surface.set_uv(Vector2(u, length))
				surface.add_vertex(radial * row.x + Vector3(0, row.z, row.y))
				if i > 0 and j > 0:
					var d := i * (STEPS + 1) + j
					var a := d - STEPS - 2
					for index: int in [a, d - 1, d, a, d, a + 1]:
						surface.add_index(index)
		_meshes[key] = surface.commit()
	var mesh := Geo.mesh_node(root, _meshes[key], Vector3.ZERO, paint, Vector3.ZERO, false)
	if shader:
		if not _finishes.has(shader):
			var material := ShaderMaterial.new()
			material.shader = shader
			_finishes[shader] = material
		mesh.material_override = _finishes[shader]
	return mesh

static func door(root: Node3D, spec: Dictionary) -> void:
	var bezel := _surface(root, "bezel", [
		Vector3(0.243, -0.026, 0), Vector3(0.289, -0.026, 0), Vector3(0.298, -0.019, 0),
		Vector3(0.300, -0.014, 0), Vector3(0.300, 0.010, 0), Vector3(0.298, 0.014, 0),
		Vector3(0.293, 0.017, 0), Vector3(0.250, 0.017, 0), Vector3(0.245, 0.015, 0),
		Vector3(0.242, 0.010, 0), Vector3(0.242, -0.021, 0), Vector3(0.243, -0.026, 0)], NICKEL)
	Finish.metal(bezel, NICKEL, 0.245)
	_surface(root, "seal", [
		Vector3(0.220, -0.028, 0), Vector3(0.275, -0.028, 0), Vector3(0.275, -0.023, 0),
		Vector3(0.245, -0.019, 0), Vector3(0.244, 0.009, 0), Vector3(0.240, 0.012, 0),
		Vector3(0.235, 0.010, 0), Vector3(0.231, 0.004, 0), Vector3(0.226, 0.008, 0),
		Vector3(0.220, 0.006, 0), Vector3(0.216, 0.000, 0), Vector3(0.220, -0.028, 0)], Geo.RUBBER)
	var lens := _surface(root, "glass", [
		Vector3(0.221, -0.007, 0), Vector3(0.218, -0.002, 0), Vector3(0.203, 0.005, 0),
		Vector3(0.18, 0.012, 0), Vector3(0.15, 0.017, 0), Vector3(0.11, 0.022, 0),
		Vector3(0.06, 0.025, 0), Vector3(0, 0.026, 0)], Geo.RUBBER, GLASS)
	lens.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var hinge: float = spec.points[0].x
	var side := -signf(hinge)
	Geo.rounded_box(root, Vector3(0.069, 0.258, 0.056), Vector3(hinge, 0, 0), Geo.STEEL, 0.009)
	Geo.drum(root, 0.014, 0.159, Vector3(hinge + side * 0.023, 0, 0.018), Geo.EDGE)
	for y: float in [-0.089, 0.089]:
		Finish.metal(Geo.rounded_box(root, Vector3(0.067, 0.043, 0.039), Vector3(side * 0.272, y, 0.023), NICKEL, 0.009), NICKEL)
	Finish.metal(Geo.rounded_box(root, Vector3(0.054, 0.211, 0.046), Vector3(side * 0.293, 0, 0.043), NICKEL, 0.013), NICKEL)

# Bridge the 20 cm rise from the door to the basket. The lowered mouth
# keeps the throat below the motherboard and clear of the pump.
static func liner(root: Node3D, spec: Dictionary) -> void:
	var inlet := _surface(root, "inlet", [
		Vector3(0.231, -0.015, 0), Vector3(0.224, -0.024, 0.003),
		Vector3(0.198, -0.095, 0.087), Vector3(0.185, -0.126, 0.114)], Geo.STEEL, LINER)
	inlet.position.y = spec.porthole.height

static func drum(root: Node3D, face: float, mouth_offset := -0.086) -> void:
	var profile := "_centred" if is_zero_approx(mouth_offset) else ""
	var shell := _surface(root, "shell" + profile, [
		Vector3(0.280, -face + 0.024, 0), Vector3(0.280, face - 0.035, 0),
		Vector3(0.298, face - 0.035, 0), Vector3(0.300, face - 0.032, 0),
		Vector3(0.300, face - 0.005, 0), Vector3(0.295, face, 0),
		Vector3(0.195, face, mouth_offset), Vector3(0.185, face - 0.003, mouth_offset)], Geo.STEEL)
	shell.name = "TubFace"
	Finish.metal(shell, Finish.STEEL, 0.195, true, mouth_offset, true, true)
	# Rolled bands reinforce the barrel, leaving the drum open at both seams.
	for side in [-1, 1]:
		var band := _surface(root, "barrel_band", [
			Vector3(0.278, -0.02, 0), Vector3(0.29, -0.015, 0),
			Vector3(0.29, 0.015, 0), Vector3(0.278, 0.02, 0)], Finish.IRON)
		band.position.z = side * 0.19
	var mouth := _surface(root, "inlet_trim" + profile, [
		Vector3(0.197, face - 0.001, mouth_offset), Vector3(0.195, face + 0.001, mouth_offset),
		Vector3(0.187, face + 0.001, mouth_offset), Vector3(0.184, face - 0.004, mouth_offset)], "b85220")
	mouth.name = "DrumMouth"
	var basket := _surface(root, "basket" + profile, [
		Vector3(0.185, face, mouth_offset), Vector3(0.190, face - 0.026, mouth_offset * (0.078 / 0.086)),
		Vector3(0.258, face - 0.129, 0), Vector3(0.258, -face + 0.064, 0),
		Vector3(0.238, -face + 0.032, 0)], Geo.EDGE, LINER)
	basket.name = "Basket"
	for i in 3:
		var paddle := Geo.rounded_box(root, Vector3(0.056, 0.045, 0.36), Vector3.ZERO, "9cb3b8", 0.009)
		paddle.rotation.z = TAU * i / 3 + 0.36
		paddle.position = paddle.basis * Vector3(0, -0.238, -0.05)
