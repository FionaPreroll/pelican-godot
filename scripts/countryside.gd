extends Node3D

## Generates road chunks and moves them past the rider in a rider-relative world.

const Geo := preload("res://scripts/geometry.gd")
const CHUNK := 12
const FIRST := -7
const LAST := 8
const SHOULDER := 3.11

var g: Geo
var chunks: Dictionary = {}
var motes: Array[Node3D] = []
var gulls: Array[Node3D] = []
var shadow: MeshInstance3D
var rng := RandomNumberGenerator.new()
var pebble := PrismMesh.new()


# Two sine waves give the road a broad sweep and a shorter recurring bend.
static func center(x: float) -> float:
	return 1.5 * sin(x * 0.05) + 0.75 * sin(x * 0.13 + 1.0)


# The derivative gives the road heading. Changes in slope drive the bicycle lean.
static func slope(x: float) -> float:
	return 0.075 * cos(x * 0.05) + 0.0975 * cos(x * 0.13 + 1.0)


func build(geo: Geo) -> void:
	g = geo
	rng.seed = 48172
	var world_environment := WorldEnvironment.new()
	var environment := Environment.new()
	var sky := Sky.new()
	var material := ShaderMaterial.new()
	material.shader = preload("res://shaders/dusk.gdshader")
	sky.sky_material = material
	environment.background_mode = Environment.BG_SKY
	environment.sky = sky
	world_environment.environment = environment
	add_child(world_environment)
	build_mountains()
	for index in 26:
		motes.append(g.ellipsoid(self, Vector3.ZERO, Vector3.ONE * (0.024 + index % 4 * 0.008), "ffe389", 0.0, 1.0))
	for index in 5:
		var gull := g.group(self)
		gulls.append(gull)
		g.ellipsoid(gull, Vector3.ZERO, Vector3(0.21, 0.043, 0.041), "685271")
		for side: int in [-1, 1]:
			var wing := g.group(gull)
			g.ellipsoid(wing, Vector3(-0.09, 0, side * 0.20), Vector3(0.075, 0.024, 0.26), "685271")
	var plane := PlaneMesh.new()
	plane.size = Vector2(6.7, 2.24)
	var shadow_material := ShaderMaterial.new()
	shadow_material.shader = preload("res://shaders/shadow.gdshader")
	shadow = g.mesh(self, plane, shadow_material)
	shadow.position = Vector3(0.10, 0.010, 0.30)
	update_world(0.0, 0.0, 0.0)


# Each ring forms a continuous ridgeline so the background survives camera orbits.
func build_mountains() -> void:
	for layer in 3:
		var radius := 63.0 - layer * 10.0
		var surface := SurfaceTool.new()
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		var ridgeline: PackedVector3Array = []
		for index in 97:
			var angle := index * TAU / 96.0
			var tooth := sin(angle * (5.0 + layer * 2.0) + layer * 2.4) * 2.4 + sin(angle * 17.0 + layer) * 1.8
			var height := 4.7 - layer * 1.0 + tooth + sin(angle * 26.0 + layer * 3.4) * 0.85
			ridgeline.append(Vector3(cos(angle) * radius, maxf(0.65, height), sin(angle) * radius))
		for index in 96:
			var a := ridgeline[index]
			var b := ridgeline[index + 1]
			var inward := Vector3(a.x, 0, a.z).normalized() * (radius - 7.0)
			var inward_next := Vector3(b.x, 0, b.z).normalized() * (radius - 7.0)
			quad(surface, a, b, inward_next, inward)
		surface.generate_normals()
		var mountains := g.mesh(self, surface.commit(), g.paint(["9d718c", "855d82", "624c71"][layer], 0.09, 0.65))
		mountains.name = "DuskRidge%d" % layer


func make_chunk(id: int) -> Node3D:
	var chunk := g.group(self)
	var start := float(id * CHUNK)
	# The same chunk ID always places the same roadside props.
	rng.seed = 910057 + id
	# Roads, shoulders, and terrain share a centerline. Small height offsets keep layers distinct.
	strip(chunk, start, -89, -SHOULDER, -0.035, "62634f", 0.20)
	strip(chunk, start, SHOULDER, 89, -0.034, "62634f", 0.20)
	strip(chunk, start, -SHOULDER, SHOULDER, -0.014, "bb9377", 0.32)
	strip(chunk, start, -2.72, 2.72, 0.0, "57506a", 0.16)
	for side: int in [-1, 1]:
		var edge := float(side) * 2.53
		strip(chunk, start, edge - 0.033, edge + 0.033, 0.005, "e0c29a", 0.13)
	for index in 3:
		var x := start + 0.78 + index * 4.0
		var dash := g.box(chunk, Vector3(x - start, 0.004, center(x)), Vector3(1.38, 0.006, 0.083), "f3c26b")
		dash.rotation.y = -atan(slope(x))
	for side: int in [-1, 1]:
		for index in 9:
			var x := start + rng.randf_range(0.0, CHUNK)
			var z := center(x) + rng.randf_range(3.35, 7.9) * side
			var size := rng.randf_range(0.12, 0.64)
			var tuft := g.mesh(chunk, pebble, g.paint(["858151", "5a674f", "b29556", "a37b58"][index % 4]))
			tuft.position = Vector3(x - start, size * 0.29, z)
			tuft.scale = Vector3(size * 1.3, size * 0.68, size * 0.91)
			tuft.rotation.y = rng.randf_range(-PI, PI)
		for index in 3:
			var x := start + rng.randf_range(0.0, CHUNK)
			var z := center(x) + rng.randf_range(8.7, 22.0) * side
			var size := rng.randf_range(0.55, 1.45)
			make_tree(chunk, Vector3(x - start, 0, z), size)
	if posmod(id, 4) <= 1:
		make_fence(chunk, start)
	if posmod(id, 3) == 0:
		make_lamp(chunk, Vector3(5.5, 0, center(start + 5.5) - 3.45))
	if posmod(id, 5) == 0:
		make_sign(chunk, Vector3(9.8, 0, center(start + 9.8) - 3.67))
	return chunk


func quad(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	for vertex in [a, b, c, a, c, d]:
		surface.add_vertex(vertex)


# Sample both strip edges once per world unit and triangulate between samples.
func strip(chunk: Node3D, start: float, left: float, right: float, height: float, color: String, grain: float) -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for index in CHUNK:
		var z0 := center(start + index)
		var z1 := center(start + index + 1)
		quad(surface, Vector3(index, height, z0 + left), Vector3(index + 1, height, z1 + left),
			Vector3(index + 1, height, z1 + right), Vector3(index, height, z0 + right))
	surface.generate_normals()
	g.mesh(chunk, surface.commit(), g.paint(color, grain))


func make_tree(chunk: Node3D, at: Vector3, size: float) -> void:
	var tree := g.group(chunk, at)
	tree.scale = Vector3.ONE * size
	g.box(tree, Vector3(0, 0.39, 0), Vector3(0.15, 0.78, 0.15), "5d4853")
	g.ellipsoid(tree, Vector3(-0.16, 0.99, 0), Vector3(0.53, 0.64, 0.48), "67664e", 0.21)
	g.ellipsoid(tree, Vector3(0.32, 0.82, 0.05), Vector3(0.45, 0.43, 0.41), "797556", -0.28)
	g.ellipsoid(tree, Vector3(0.01, 1.23, -0.15), Vector3(0.46, 0.57, 0.36), "86805b")


func make_fence(chunk: Node3D, start: float) -> void:
	var post_color := "876052"
	for index in 5:
		var x := (index + 0.5) * 2.4
		var z := center(start + x) - 3.38
		g.box(chunk, Vector3(x, 0.42, z), Vector3(0.11, 0.87, 0.13), post_color)
		if index == 4:
			continue
		var next_z := center(start + x + 2.4) - 3.38
		for rail: float in [0.30, 0.64]:
			var piece := g.box(chunk, Vector3(x + 1.2, rail, (next_z + z) * 0.5), Vector3(Vector2(2.4, next_z - z).length(), 0.095, 0.075), "b48364")
			piece.rotation.y = -atan2(next_z - z, 2.4)


func make_lamp(chunk: Node3D, at: Vector3) -> void:
	var lamp := g.group(chunk, at)
	g.tube(lamp, Vector3.ZERO, Vector3(0, 3.20, 0), 0.043, "4d4358")
	g.tube(lamp, Vector3(0, 3.20, 0), Vector3(0, 3.59, 0.46), 0.042, "4d4358")
	g.box(lamp, Vector3(0, 3.55, 0.56), Vector3(0.23, 0.12, 0.31), "4d4358")
	g.box(lamp, Vector3(0, 3.49, 0.57), Vector3(0.17, 0.079, 0.26), "ffce72", 1.0)


func make_sign(chunk: Node3D, at: Vector3) -> void:
	var sign := g.group(chunk, at)
	g.box(sign, Vector3(0, 0.91, 0), Vector3(0.076, 1.82, 0.078), "6a4e52")
	var board := g.group(sign, Vector3(0, 1.69, 0.08))
	board.rotation.z = PI / 4.0
	g.box(board, Vector3.ZERO, Vector3(0.55, 0.55, 0.06), "79544a")
	g.box(board, Vector3(0, 0, 0.033), Vector3(0.49, 0.49, 0.018), "f5bc63")
	for index in 3:
		var mark := g.box(sign, Vector3((index - 1) * 0.068, 1.65 + index * 0.048, 0.13), Vector3(0.072, 0.047, 0.013), "695164")
		mark.rotation.z = 0.67


func update_world(travel: float, time: float, hop: float) -> void:
	# Keep a fixed range of chunks ahead of and behind the rider.
	var current := floori(travel / CHUNK)
	for id: int in chunks.keys():
		if id < current + FIRST or id > current + LAST:
			chunks[id].queue_free()
			chunks.erase(id)
	# Recenter both axes on the current point along the road.
	var offset := center(travel)
	for id in range(current + FIRST, current + LAST + 1):
		if not chunks.has(id):
			chunks[id] = make_chunk(id)
		chunks[id].position = Vector3(id * CHUNK - travel, 0, -offset)
	shadow.scale = Vector3.ONE * (1.0 + hop * 0.18)
	for index in motes.size():
		var x := fposmod(index * 3.71 - travel * 0.9, 52.0) - 25.0
		var side := -1.0 if index % 3 != 0 else 1.0
		motes[index].position = Vector3(x, 0.42 + (index % 6) * 0.21 + sin(time * 1.34 + index) * 0.24,
			side * (3.4 + index % 5) + center(travel + x) - offset + cos(time + index) * 0.43)
		motes[index].visible = sin(time * 1.7 + index * 2.1) > -0.42
	for index in gulls.size():
		var gull := gulls[index]
		gull.position = Vector3(24.0 - fposmod(time * (1.05 + index * 0.17) + index * 5.3, 49.0),
			6.5 + index * 0.56 + sin(time + index) * 0.24, -10.0 - index * 2.9)
		for side in 2:
			gull.get_child(side + 1).rotation.x = sin(time * 5.7 - index) * (0.57 if side == 0 else -0.57)
