extends Node3D

## Procedural bicycle and pelican rig. Local +X is forward and +Z is the near side.

const Geo := preload("res://scripts/geometry.gd")
const CREAM := "fff0d4"
const WHITE := "fff9e9"
const SLATE := "46475c"
const ORANGE := "f7a444"
const SEA := "39bcb0"
const METAL := "afb6c3"
const RUBBER := "242137"
const RED := "ce465b"
const CRANK := Vector3(-0.15, 0.96, 0.0)

var g: Geo
var pivot: Node3D
var bike: Node3D
var bird: Node3D
var head: Node3D
var jaw: Node3D
var pouch: Node3D
var wave_wing: Node3D
var far_wing: Node3D
var tail: Node3D
var bell: Node3D
var basket_fish: Node3D
var chainring: Node3D
var wheels: Array[Node3D] = []
var pedals: Array[Node3D] = []
var cranks: Array[Node3D] = []
var thighs: Array[Node3D] = []
var shins: Array[Node3D] = []
var feet: Array[Node3D] = []
var eyes: Array[Node3D] = []
var scarf: Array[Node3D] = []
var chain_links: Array[Node3D] = []


func build(geometry: Geo) -> void:
	g = geometry
	# Place the pitch pivot at the rear axle so a hop lifts the front wheel.
	pivot = g.group(self, Vector3(-1.6, 0.98, 0.0))
	bike = g.group(pivot, -pivot.position)
	build_bike()
	build_bird()


func build_bike() -> void:
	# Separate tire and rim meshes give each wheel a clear silhouette at low resolution.
	var tire := TorusMesh.new()
	tire.inner_radius = 0.862
	tire.outer_radius = 0.98
	tire.rings = 32
	tire.ring_segments = 8
	var rim := TorusMesh.new()
	rim.inner_radius = 0.826
	rim.outer_radius = 0.873
	rim.rings = 32
	rim.ring_segments = 6
	# The wheel nodes carry their spokes and reflectors so all of them spin together.
	for x: float in [-1.6, 1.6]:
		var wheel := g.group(bike, Vector3(x, 0.98, 0))
		wheels.append(wheel)
		g.mesh(wheel, tire, g.paint(RUBBER)).rotation.x = PI * 0.5
		g.mesh(wheel, rim, g.paint(METAL)).rotation.x = PI * 0.5
		g.tube(wheel, Vector3(0, 0, -0.15), Vector3(0, 0, 0.15), 0.074, METAL)
		for index in 16:
			var angle := index * TAU / 16.0
			var outside := Vector3(cos(angle), sin(angle), 0) * 0.85
			var hub := Vector3(-sin(angle) * 0.06, cos(angle) * 0.06, 0.09 * (-1 if index % 2 else 1))
			g.tube(wheel, hub, outside, 0.012, METAL)
		g.box(wheel, Vector3(0.61, 0.60, 0), Vector3(0.21, 0.09, 0.075), "eab761").rotation.z = -0.75
	var seat := Vector3(-0.54, 2.26, 0)
	var stem := Vector3(1.13, 2.43, 0)
	var fork := Vector3(1.27, 1.95, 0)
	g.tube(bike, CRANK, seat, 0.068, SEA)
	g.tube(bike, seat, stem, 0.064, SEA)
	g.tube(bike, CRANK, fork, 0.079, SEA)
	g.tube(bike, stem, fork, 0.091, SEA)
	for side: int in [-1, 1]:
		var rear := Vector3(-1.6, 0.98, side * 0.14)
		var front := Vector3(1.6, 0.98, side * 0.14)
		g.tube(bike, seat, rear, 0.042, SEA)
		g.tube(bike, CRANK, rear, 0.049, SEA)
		g.tube(bike, fork, front, 0.052, SEA)
	g.tube(bike, seat, Vector3(-0.59, 2.59, 0), 0.046, METAL)
	g.ellipsoid(bike, Vector3(-0.61, 2.60, 0), Vector3(0.34, 0.082, 0.19), "623b42")
	g.tube(bike, stem, Vector3(1.07, 2.87, 0), 0.048, METAL)
	g.tube(bike, Vector3(1.07, 2.87, -0.51), Vector3(1.07, 2.87, 0.51), 0.033, METAL)
	for side: int in [-1, 1]:
		g.tube(bike, Vector3(1.07, 2.87, side * 0.34), Vector3(0.94, 2.88, side * 0.55), 0.055, RUBBER)
	g.pick_box(bike, Vector3(1.02, 2.92, 0), Vector3(0.35, 0.30, 1.15), "bell")
	bell = g.group(bike, Vector3(1.05, 2.94, 0.31))
	g.ellipsoid(bell, Vector3.ZERO, Vector3(0.106, 0.081, 0.106), "ffce66")
	g.ellipsoid(bell, Vector3(0, 0.071, 0), Vector3.ONE * 0.024, METAL)
	g.ellipsoid(bike, Vector3(1.43, 2.28, 0), Vector3(0.135, 0.115, 0.12), SLATE)
	g.ellipsoid(bike, Vector3(1.52, 2.28, 0), Vector3(0.055, 0.085, 0.092), "fff0a0", 0.0, 1.0)
	g.ellipsoid(bike, Vector3(-0.91, 2.47, 0), Vector3(0.085, 0.064, 0.082), "ff514d", 0.0, 0.9)
	g.ellipsoid(bike, Vector3(0.46, 1.53, 0), Vector3(0.089, 0.24, 0.091), "e9ad55", -0.69)
	g.box(bike, Vector3(0.42, 1.49, 0.077), Vector3(0.12, 0.14, 0.018), CREAM).rotation.z = -0.69

	chainring = g.group(bike, CRANK + Vector3(0, 0, 0.17))
	var cog := TorusMesh.new()
	cog.inner_radius = 0.18
	cog.outer_radius = 0.23
	cog.rings = 16
	cog.ring_segments = 5
	g.mesh(chainring, cog, g.paint(SLATE)).rotation.x = PI * 0.5
	for index in 5:
		var angle := index * TAU / 5.0
		g.tube(chainring, Vector3.ZERO, Vector3(cos(angle), sin(angle), 0) * 0.2, 0.022, METAL)
	for index in 28:
		chain_links.append(g.box(bike, Vector3.ZERO, Vector3(0.055, 0.026, 0.033), METAL if index % 2 else SLATE))
	for side: int in [-1, 1]:
		cranks.append(g.tube(bike, CRANK, CRANK + Vector3.RIGHT, 0.034, METAL))
		pedals.append(g.box(bike, Vector3.ZERO, Vector3(0.245, 0.054, 0.17), RUBBER))
		thighs.append(g.tube(bike, Vector3.ZERO, Vector3.UP, 0.09, CREAM))
		shins.append(g.tube(bike, Vector3.ZERO, Vector3.UP, 0.042, ORANGE))
		feet.append(g.ellipsoid(bike, Vector3.ZERO, Vector3(0.20, 0.046, 0.092), ORANGE))
	build_basket()


# Stack horizontal rails and vertical strips to suggest wicker with simple geometry.
func build_basket() -> void:
	var basket := g.group(bike, Vector3(1.77, 2.49, 0))
	g.tube(bike, Vector3(1.19, 2.45, 0), Vector3(1.78, 2.35, 0), 0.051, SLATE)
	g.box(basket, Vector3(0, -0.19, 0), Vector3(0.60, 0.07, 0.51), "99583d")
	for side: int in [-1, 1]:
		g.box(basket, Vector3(side * 0.29, -0.014, 0), Vector3(0.043, 0.36, 0.55), "b97948")
		g.box(basket, Vector3(0, -0.014, side * 0.26), Vector3(0.58, 0.36, 0.045), "c68951")
		for row in 5:
			var y := 0.15 - row * 0.082
			g.tube(basket, Vector3(-0.32, y, side * 0.286), Vector3(0.32, y, side * 0.286), 0.026, "e3af67" if row % 2 == 0 else "a76b43")
			g.tube(basket, Vector3(side * 0.32, y, -0.28), Vector3(side * 0.32, y, 0.28), 0.026, "e3af67")
		for index in 7:
			var x := (index - 3) * 0.09
			g.tube(basket, Vector3(x, -0.19, side * 0.30), Vector3(x + 0.026, 0.17, side * 0.30), 0.018, "cb955e")
	g.pick_box(basket, Vector3(0, 0.02, 0), Vector3(0.66, 0.65, 0.64), "fish")
	basket_fish = fish(basket)
	basket_fish.position = Vector3(0.05, 0.20, -0.025)
	basket_fish.rotation.z = -1.02


# The basket prop and the airborne fish use the same model.
func fish(parent: Node3D) -> Node3D:
	var model := g.group(parent)
	g.ellipsoid(model, Vector3.ZERO, Vector3(0.23, 0.095, 0.066), "79c9e2")
	g.ellipsoid(model, Vector3(0.024, -0.047, 0), Vector3(0.16, 0.046, 0.060), "cadfe3")
	for side: int in [-1, 1]:
		g.ellipsoid(model, Vector3(-0.23, side * 0.059, 0), Vector3(0.123, 0.035, 0.028), "5698c3", -side * 0.6)
		g.ellipsoid(model, Vector3(0.14, 0.025, side * 0.053), Vector3.ONE * 0.023, RUBBER)
	return model


# Layer cream shapes and dark feather tips to make the silhouette readable at pixel scale.
func build_bird() -> void:
	bird = g.group(bike)
	g.ellipsoid(bird, Vector3(-0.29, 3.17, 0), Vector3(0.87, 0.56, 0.53), CREAM, 0.12)
	g.ellipsoid(bird, Vector3(0.21, 3.33, 0), Vector3(0.54, 0.49, 0.45), WHITE, 0.46)
	tail = g.group(bird, Vector3(-0.88, 3.17, 0))
	for index in 5:
		g.ellipsoid(tail, Vector3(-0.27, 0.065, (index - 2) * 0.125), Vector3(0.40, 0.077, 0.10), WHITE if index % 2 else CREAM, -0.19)
	g.ellipsoid(bird, Vector3(0.62, 3.68, 0), Vector3(0.27, 0.55, 0.25), CREAM, -0.52)
	g.ellipsoid(bird, Vector3(0.73, 4.12, 0), Vector3(0.23, 0.40, 0.224), WHITE, 0.34)
	wave_wing = wing(1)
	far_wing = wing(-1)
	g.ellipsoid(bird, Vector3(0.75, 4.08, 0), Vector3(0.25, 0.116, 0.251), RED, 0.27)
	g.ellipsoid(bird, Vector3(0.58, 4.06, 0.22), Vector3(0.13, 0.11, 0.11), "e65e62")
	for index in 7:
		scarf.append(g.box(bird, Vector3.ZERO, Vector3(0.23, 0.115 - index * 0.008, 0.043), RED if index < 5 else "eb6968"))

	# The neck pivot controls the gaze. The lower bill has a separate hinge for squawks and catches.
	head = g.group(bird, Vector3(0.66, 4.35, 0))
	g.ellipsoid(head, Vector3(0.08, 0.23, 0), Vector3(0.39, 0.33, 0.32), WHITE, -0.13)
	for index in 3:
		g.ellipsoid(head, Vector3(-0.23, 0.51 - index * 0.035, (index - 1) * 0.10), Vector3(0.25, 0.041, 0.062), CREAM, -0.51 + index * 0.13)
	for side: int in [-1, 1]:
		var eye := g.group(head, Vector3(0.28, 0.30, side * 0.263))
		eyes.append(eye)
		g.ellipsoid(eye, Vector3.ZERO, Vector3(0.109, 0.113, 0.041), "e4a95c")
		g.ellipsoid(eye, Vector3(0.025, 0.0, side * 0.030), Vector3(0.065, 0.085, 0.031), RUBBER)
		g.ellipsoid(eye, Vector3(0.044, 0.034, side * 0.056), Vector3.ONE * 0.023, WHITE, 0.0, 1.0)

	var bill := g.group(head, Vector3(0.31, 0.19, 0))
	bill.rotation.z = -0.21
	g.ellipsoid(bill, Vector3(0.65, 0, 0), Vector3(0.77, 0.105, 0.19), "ffc96e")
	g.ellipsoid(bill, Vector3(1.35, -0.022, 0), Vector3(0.137, 0.078, 0.117), "ed8850", -0.48)
	jaw = g.group(bill)
	g.ellipsoid(jaw, Vector3(0.65, -0.115, 0), Vector3(0.74, 0.044, 0.153), "c76542")
	pouch = g.ellipsoid(jaw, Vector3(0.62, -0.171, 0), Vector3(0.64, 0.175, 0.167), "f3a06a", 0.10)
	g.pick_box(bird, Vector3(-0.24, 3.25, 0), Vector3(1.7, 0.93, 1.19), "squawk")
	g.pick_box(head, Vector3(0.68, 0.18, 0), Vector3(1.92, 0.73, 0.67), "squawk")


func wing(side: int) -> Node3D:
	var wing_joint := g.group(bird, Vector3(0.22, 3.46, side * 0.37))
	g.ellipsoid(wing_joint, Vector3(-0.44, -0.12, side * 0.11), Vector3(0.71, 0.30, 0.16), CREAM, 0.17)
	for index in 5:
		g.ellipsoid(wing_joint, Vector3(-0.64 - index * 0.065, -0.22 + index * 0.088, side * 0.17), Vector3(0.44, 0.07, 0.067), SLATE, 0.11 + index * 0.11)
	g.ellipsoid(wing_joint, Vector3(-0.33, -0.02, side * 0.21), Vector3(0.54, 0.20, 0.083), WHITE, 0.21)
	return wing_joint


func animate(time: float, phase: float, spin: float, cadence: float, lean: float, hop: float,
		wave: float, gape: float, gulp: float, ring: float, aim: Vector2) -> void:
	position.y = hop * 0.44
	rotation.x = lean
	pivot.rotation.z = hop * 0.17
	for wheel in wheels:
		wheel.rotation.z = -spin
	chainring.rotation.z = -phase
	for index in chain_links.size():
		var length := 2.92 + PI * (0.105 + 0.21)
		var distance := fposmod(float(index) / chain_links.size() * length + phase * 0.21, length)
		var position_on_chain := chain_point(distance)
		var tangent := chain_point(fposmod(distance + 0.02, length)) - position_on_chain
		chain_links[index].position = Vector3(position_on_chain.x, position_on_chain.y, 0.17)
		chain_links[index].rotation.z = tangent.angle()
	# Solve each knee in the bike's XY plane from the hip and the moving pedal.
	var bob := sin(phase * 2.0) * 0.034
	bird.position.y = bob
	for index in 2:
		var side := -1.0 if index == 0 else 1.0
		var angle := -phase + index * PI
		var pedal := CRANK + Vector3(0.39 * cos(angle), 0.39 * sin(angle), side * 0.32)
		var hip := Vector3(-0.39, 2.91 + bob, side * 0.29)
		var ankle := pedal + Vector3(0, 0.082, 0)
		var forward := Vector2(ankle.x - hip.x, ankle.y - hip.y)
		var distance := minf(forward.length(), 2.33)
		var knee_angle := forward.angle() + acos(clampf(distance / 2.34, 0.0, 1.0))
		var knee := hip + Vector3(cos(knee_angle) * 1.17, sin(knee_angle) * 1.17, side * 0.095)
		g.pose_tube(cranks[index], CRANK + Vector3(0, 0, side * 0.15), pedal, 0.033)
		g.pose_tube(thighs[index], hip, knee, 0.081)
		g.pose_tube(shins[index], knee, ankle, 0.044)
		feet[index].position = ankle + Vector3(0.085, -0.005, 0)
		pedals[index].position = pedal
	wave_wing.rotation.x = wave * (-0.8 + sin(time * 13.0) * 0.19)
	wave_wing.rotation.z = -wave * (1.80 + sin(time * 13.0) * 0.18)
	far_wing.rotation.y = sin(phase) * 0.05
	tail.rotation.z = sin(time * 4.2) * 0.07
	head.rotation.y = aim.x
	head.rotation.z = aim.y + sin(time * 1.9) * 0.036 + gape * 0.10
	jaw.rotation.z = -gape
	pouch.scale.y = 0.175 + gulp * 0.13
	pouch.scale.z = 0.167 + gulp * 0.07
	for eye in eyes:
		eye.scale.y = 0.11 if fmod(time + 1.5, 4.3) < 0.13 else 1.0
	# Increase the amplitude toward the free end and offset each segment's phase.
	for index in scarf.size():
		var wind := time * (4.0 + cadence * 0.053) - index * 0.8
		scarf[index].position = Vector3(0.53 - index * 0.192, 4.06 - index * 0.019 + sin(wind) * index * 0.024, 0.22 + index * 0.037)
		scarf[index].rotation.z = cos(wind) * index * 0.098
	bell.rotation.x = ring
	basket_fish.rotation.z = -1.02 + sin(time * 8.0) * 0.10


# Map distance along the loop to two straight spans and two half-circle turns.
func chain_point(distance: float) -> Vector2:
	const REAR := Vector2(-1.61, 0.98)
	const FRONT := Vector2(CRANK.x, CRANK.y)
	const SPAN := 1.46
	const DRIVE_ARC := PI * 0.21
	if distance < SPAN:
		return (REAR + Vector2.DOWN * 0.105).lerp(FRONT + Vector2.DOWN * 0.21, distance / SPAN)
	distance -= SPAN
	if distance < DRIVE_ARC:
		var angle := PI * 0.5 - distance / 0.21
		return FRONT + Vector2(cos(angle), sin(angle)) * 0.21
	distance -= DRIVE_ARC
	if distance < SPAN:
		return (FRONT + Vector2.UP * 0.21).lerp(REAR + Vector2.UP * 0.105, distance / SPAN)
	var angle := -PI * 0.5 - (distance - SPAN) / 0.105
	return REAR + Vector2(cos(angle), sin(angle)) * 0.105
