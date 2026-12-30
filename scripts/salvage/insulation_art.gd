extends RefCounted

# Mineral wool: one tall soft roll between the posts, puffed in the middle, with rounded uneven
# edges and at most one crease where two lengths meet. Local +Z looks into the room.
const WOOL := Color("c4928f") # Dusty pink, so that it never reads as wood.
# The water and drain pipes run in front of the lower part, so the wool is pressed flat there.
const SQUASHED := 0.7 # Height above the house floor.
const FLAT := 0.031
const FULL := 0.08
const EDGE := 0.022
# The steel sheets have a bracket behind the foot of the wall.
const BRACKET := 0.18
const STEP := 0.085 # Between the corners of the mesh.

# Matted fibres lying roughly across the roll, and a fine fuzz. No texture files. Both fade out
# with distance, where they would only shimmer.
const FIBRES := """
shader_type spatial;
render_mode diffuse_burley, specular_disabled;

varying vec3 at;

float spot(vec3 p) {
	return fract(sin(dot(p, vec3(12.99, 78.23, 37.72))) * 43758.55);
}

float noise(vec3 p) {
	vec3 i = floor(p);
	vec3 f = smoothstep(vec3(0.0), vec3(1.0), fract(p));
	return mix(mix(mix(spot(i), spot(i + vec3(1, 0, 0)), f.x), mix(spot(i + vec3(0, 1, 0)), spot(i + vec3(1, 1, 0)), f.x), f.y),
			mix(mix(spot(i + vec3(0, 0, 1)), spot(i + vec3(1, 0, 1)), f.x), mix(spot(i + vec3(0, 1, 1)), spot(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

float strands(vec3 p, float turn) {
	p.xy = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * p.xy;
	p *= vec3(22.0, 120.0, 60.0);
	float shown = clamp(1.5 - length(fwidth(p.xy)), 0.0, 1.0);
	// Thin bright lines where the noise crosses its middle.
	return pow(1.0 - abs(noise(p) * 2.0 - 1.0), 6.0) * shown;
}

void vertex() {
	at = VERTEX;
}

void fragment() {
	float fuzz = (noise(at * 90.0) - 0.5) * clamp(1.5 - length(fwidth(at * 90.0)), 0.0, 1.0);
	float tuft = noise(at * 24.0) - 0.5;
	float light = strands(at, 0.35) + strands(at + vec3(3.1), -0.5);
	float dark = strands(at + vec3(7.7), 0.05);
	vec3 colour = pow(COLOR.rgb, vec3(2.2)) * (1.0 + fuzz * 0.3 + tuft * 0.3 - dark * 0.22);
	ALBEDO = mix(colour, vec3(0.85, 0.66, 0.63), min(light, 1.0) * 0.36);
	ROUGHNESS = 1.0;
}
"""

static var _finish: ShaderMaterial
# Each roll drawn so far. Working one out takes long, and the same house is put up again after a drive.
static var _rolls: Dictionary[Array, ArrayMesh] = {}

static func build(root: Node3D, spec: Dictionary) -> void:
	var size: Vector3 = spec.size
	var hole := Rect2()
	if spec.has("opening"):
		hole = Rect2(Vector2(spec.opening_x, spec.opening_y) - spec.opening * 0.5, spec.opening)
	var noise := FastNoiseLite.new()
	# The same batt looks the same every time.
	noise.seed = hash(Vector3(spec.center.x, spec.center.z, size.x))
	noise.frequency = 1.0
	if not _finish:
		var shader := Shader.new()
		shader.code = FIBRES
		_finish = ShaderMaterial.new()
		_finish.shader = shader
	for span: Vector2 in spec.spans:
		# Everything the drawing depends on.
		var key := [noise.seed, size, spec.origin.y - spec.center.y, span, hole]
		if not _rolls.has(key):
			_rolls[key] = _roll(spec, span, hole, noise)
		var roll := Geo.mesh_node(root, _rolls[key], Vector3.ZERO, "ffffff", Vector3.ZERO, false)
		roll.material_override = _finish

# A closed mesh: a wavy face, a flat back and a rim, open where the window is.
static func _roll(spec: Dictionary, span: Vector2, hole: Rect2, noise: FastNoiseLite) -> ArrayMesh:
	var size: Vector3 = spec.size
	var floor_y: float = spec.origin.y - spec.center.y
	var low := -size.y * 0.5
	var high := size.y * 0.5
	# Where two lengths of wool meet, if they do.
	var seam := floor_y + 1.85 + noise.get_noise_2d(span.x * 7.0, 3.0) * 0.6
	var across := _lines(span.x, span.y, [hole.position.x, hole.end.x] if hole.has_area() else [])
	var up := _lines(low, high, [floor_y + BRACKET, floor_y + SQUASHED, seam]
			+ ([hole.position.y, hole.end.y] if hole.has_area() else []))
	var mesh := {"points": PackedVector3Array(), "normals": PackedVector3Array(), "colours": PackedColorArray()}
	var front: Array[PackedVector3Array] = []
	var back: Array[PackedVector3Array] = []
	var tone: Array[PackedColorArray] = []
	for y: float in up:
		var face_row := PackedVector3Array()
		var back_row := PackedVector3Array()
		var colour_row := PackedColorArray()
		for i in across.size():
			var x := across[i]
			# Torn edges: they only ever draw back from the post or the next panel.
			if i == 0:
				x += 0.002 + 0.009 * absf(noise.get_noise_2d(y * 4.0, x))
			elif i == across.size() - 1:
				x -= 0.002 + 0.009 * absf(noise.get_noise_2d(y * 4.0, x + 9.0))
			var height := y
			if is_equal_approx(y, high):
				height -= 0.03 * absf(noise.get_noise_2d(x * 4.0, 17.0))
			var rise := height - floor_y
			var behind := 0.013 * (1.0 - smoothstep(BRACKET, BRACKET + 0.07, rise)) - size.z * 0.5
			# Round towards the sides, the top and the window.
			var rim := minf(minf(across[i] - span.x, span.y - across[i]), high - y)
			if hole.has_area():
				var away := Vector2(maxf(hole.position.x - across[i], across[i] - hole.end.x),
						maxf(hole.position.y - y, y - hole.end.y))
				rim = minf(rim, away.max(Vector2.ZERO).length())
			var puff := sqrt(1.0 - pow(1.0 - clampf(rim / 0.16, 0.0, 1.0), 2.0))
			var thick := lerpf(EDGE, FULL, puff)
			thick += noise.get_noise_2d(x * 2.3, height * 1.6) * 0.022 * puff
			thick += noise.get_noise_2d(x * 6.0 + 31.0, height * 5.0) * 0.012
			var crease := exp(-pow((height - seam - noise.get_noise_2d(x * 2.0, 5.0) * 0.06) / 0.055, 2.0))
			thick *= 1.0 - 0.3 * crease
			# Flat behind the pipes, then swelling out again over half a metre.
			thick = minf(thick, lerpf(FLAT, 0.085, smoothstep(SQUASHED, SQUASHED + 0.5, rise)))
			var face := -size.z * 0.5 + maxf(thick, behind + size.z * 0.5 + 0.012)
			face_row.append(Vector3(x, height, face))
			back_row.append(Vector3(x, height, behind))
			# Soft patches of lighter and darker wool, a little deeper in the hollows.
			var shade := noise.get_noise_2d(x * 2.8 + 11.0, height * 2.0) * 0.16 \
					+ noise.get_noise_2d(x * 9.0, height * 7.0 + 23.0) * 0.07 \
					+ (thick - 0.06) * 1.2 - crease * 0.05
			colour_row.append(WOOL.lightened(shade) if shade > 0.0 else WOOL.darkened(-shade))
		front.append(face_row)
		back.append(back_row)
		tone.append(colour_row)
	var solid := func(column: int, row: int) -> bool:
		return column >= 0 and row >= 0 and column < across.size() - 1 and row < up.size() - 1 \
				and not (hole.has_area() and hole.has_point(Vector2((across[column] + across[column + 1]) * 0.5,
				(up[row] + up[row + 1]) * 0.5)))
	# The face is lit as one soft surface.
	var normal := func(column: int, row: int) -> Vector3:
		var along: Vector3 = front[row][mini(column + 1, across.size() - 1)] - front[row][maxi(column - 1, 0)]
		var rising: Vector3 = front[mini(row + 1, up.size() - 1)][column] - front[maxi(row - 1, 0)][column]
		return along.cross(rising).normalized()
	for row in up.size() - 1:
		for column in across.size() - 1:
			if not solid.call(column, row):
				continue
			# Corners of the cell, anticlockwise from the lower left as seen from the room.
			var corners := [Vector2i(column, row), Vector2i(column + 1, row),
					Vector2i(column + 1, row + 1), Vector2i(column, row + 1)]
			var face := corners.map(func(c: Vector2i) -> Vector3: return front[c.y][c.x])
			var colours := corners.map(func(c: Vector2i) -> Color: return tone[c.y][c.x])
			_quad(mesh, face, corners.map(func(c: Vector2i) -> Vector3: return normal.call(c.x, c.y)), colours)
			var rear := corners.map(func(c: Vector2i) -> Vector3: return back[c.y][c.x])
			_quad(mesh, [rear[1], rear[0], rear[3], rear[2]], [Vector3.FORWARD, Vector3.FORWARD, Vector3.FORWARD,
					Vector3.FORWARD], [colours[1], colours[0], colours[3], colours[2]])
			# A rim wherever no wool is next to this cell.
			var beside := [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]
			for side in 4:
				if solid.call(column + beside[side].x, row + beside[side].y):
					continue
				var next := (side + 1) % 4
				var out := Vector3(beside[side].x, beside[side].y, 0)
				_quad(mesh, [rear[side], rear[next], face[next], face[side]], [out, out, out, out],
						[colours[side], colours[next], colours[next], colours[side]])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = mesh.points
	arrays[Mesh.ARRAY_NORMAL] = mesh.normals
	arrays[Mesh.ARRAY_COLOR] = mesh.colours
	var result := ArrayMesh.new()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return result

# Evenly spaced lines from one end to the other, with one through each of `marks`.
static func _lines(from: float, to: float, marks: Array) -> PackedFloat32Array:
	var stops := [from, to]
	for mark: float in marks:
		if mark > from + 0.004 and mark < to - 0.004:
			stops.append(mark)
	stops.sort()
	var lines := PackedFloat32Array([from])
	for i in stops.size() - 1:
		var parts := maxi(1, ceili((stops[i + 1] - stops[i]) / STEP))
		for part in parts:
			lines.append(lerpf(stops[i], stops[i + 1], float(part + 1) / parts))
	return lines

# Four corners anticlockwise as seen from outside. Godot's front faces wind clockwise.
static func _quad(mesh: Dictionary, points: Array, normals: Array, colours: Array) -> void:
	for i: int in [0, 2, 1, 0, 3, 2]:
		mesh.points.append(points[i])
		mesh.normals.append(normals[i])
		mesh.colours.append(colours[i])
