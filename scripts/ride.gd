extends Control

## Coordinates the low-resolution world, full-resolution HUD, input, and ride state.

const Geo := preload("res://scripts/geometry.gd")
const Rider := preload("res://scripts/rider.gd")
const Countryside := preload("res://scripts/countryside.gd")
const PIXELS := Vector2i(384, 256)
const START_CADENCE := 44.0
const SHOTS := [
	Vector3(0.30, 0.125, 9.55), Vector3(0.90, 0.19, 9.85),
	Vector3(-0.49, 0.17, 10.35), Vector3(0.56, 0.08, 9.10),
	Vector3(0.10, 0.28, 10.60),
]
const PARCHMENT := Color("#fff2db")
const MUTED := Color("#ddbbbd")
const GOLD := Color("#ffc887")

var g := Geo.new()
var viewport: SubViewport
var screen: TextureRect
var post: ShaderMaterial
var camera: Camera3D
var rider: Rider
var countryside: Countryside
var telemetry: Label
var fish_count: Label
var boot_card: Panel
var boot_text: Label
var emote: Label
var audio: AudioStreamPlayer
var sounds: Dictionary = {}
var flying_fish: Node3D
var butterfly: Node3D
var butterfly_wings: Array[Node3D] = []
var feathers: Array[MeshInstance3D] = []

var time := 0.0
var boot_time := 0.0
var cadence := START_CADENCE
var phase := 0.0
var spin := 0.0
var travel := 0.0
var fish_eaten := 0
var toss_time := -99.0
var fish_from_basket := false
var fish_origin := Vector3.ZERO
var hop_time := -99.0
var wave_time := -99.0
var squawk_time := -99.0
var bell_time := -99.0
var gulp_time := -99.0
var emote_until := 0.0
var emote_anchor: Node3D
var wave := 0.0
var gape := 0.0
var aim := Vector2.ZERO
var orbit := Vector2.ZERO
var zoom := 1.0
var pointer := Vector2.ZERO
var last_motion := -99.0
var last_orbit := -99.0
var press_at := Vector2.ZERO
var press_orbit := Vector2.ZERO
var pressed := false
var dragged := false


func _ready() -> void:
	# Render the world at a fixed pixel resolution independent of the window size.
	viewport = SubViewport.new()
	viewport.size = PIXELS
	viewport.own_world_3d = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(viewport)
	var world := Node3D.new()
	world.name = "RideWorld"
	viewport.add_child(world)
	countryside = Countryside.new()
	world.add_child(countryside)
	countryside.build(g)
	rider = Rider.new()
	world.add_child(rider)
	rider.build(g)
	flying_fish = rider.fish(world)
	flying_fish.hide()
	create_butterfly(world)
	for index in 12:
		var feather := g.ellipsoid(world, Vector3.ZERO, Vector3(0.14, 0.022, 0.044), "fff0d4" if index % 2 else "ecc093")
		feather.hide()
		feathers.append(feather)
	camera = Camera3D.new()
	camera.fov = 39.0
	camera.near = 0.15
	camera.far = 115.0
	world.add_child(camera)
	camera.current = true
	update_camera(0.0)
	build_interface()
	audio = AudioStreamPlayer.new()
	add_child(audio)
	for action in ["bell", "squawk", "gulp"]:
		sounds[action] = synthesize(action)


func build_interface() -> void:
	# Present the processed 3D viewport below the native-resolution labels.
	screen = TextureRect.new()
	screen.texture = viewport.get_texture()
	screen.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	screen.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	post = ShaderMaterial.new()
	post.shader = preload("res://shaders/cartridge.gdshader")
	post.set_shader_parameter("raster_size", Vector2(PIXELS))
	post.set_shader_parameter("reveal", 0.0)
	screen.material = post
	add_child(screen)
	panel(Vector2(24, 21), Vector2(256, 68), Color("#241f36ed"), 8)
	caption("PELICAN RIDE", Vector2(38, 27), 25, PARCHMENT)
	telemetry = caption("", Vector2(39, 61), 15, GOLD)
	panel(Vector2(755, 21), Vector2(181, 68), Color("#241f36ed"), 8)
	caption("FISH CAUGHT", Vector2(770, 29), 14, MUTED)
	fish_count = caption("00", Vector2(770, 47), 24, PARCHMENT)
	panel(Vector2(24, 578), Vector2(912, 43), Color("#241f36ed"), 8)
	caption("DRAG  Orbit   UP/DOWN or SCROLL  Pace   SHIFT+SCROLL  Zoom   SPACE  Hop",
		Vector2(41, 591), 14, PARCHMENT)
	caption("W  Wave     S  Squawk     B  Bell     F  Fish     R  Replay",
		Vector2(570, 591), 14, GOLD)
	emote = caption("", Vector2.ZERO, 21, GOLD)
	emote.add_theme_color_override("font_outline_color", Color("#402440"))
	emote.add_theme_constant_override("outline_size", 7)
	emote.hide()
	boot_card = panel(Vector2(349, 275), Vector2(262, 77), Color("#241f36f3"), 8)
	boot_text = Label.new()
	boot_text.position = Vector2(16, 12)
	boot_text.size = Vector2(230, 52)
	boot_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	boot_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	boot_text.add_theme_font_size_override("font_size", 17)
	boot_text.add_theme_color_override("font_color", GOLD)
	boot_card.add_child(boot_text)


func panel(at: Vector2, dimensions: Vector2, color: Color, radius: int) -> Panel:
	var control := Panel.new()
	control.position = at
	control.size = dimensions
	control.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.border_color = Color("#d499833d")
	style.set_border_width_all(1)
	style.set_corner_radius_all(radius)
	control.add_theme_stylebox_override("panel", style)
	add_child(control)
	return control


func caption(value: String, at: Vector2, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.position = at
	label.text = value
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	add_child(label)
	return label


func create_butterfly(world: Node3D) -> void:
	butterfly = g.group(world)
	g.ellipsoid(butterfly, Vector3.ZERO, Vector3(0.045, 0.017, 0.019), "4d2a50")
	for side: int in [-1, 1]:
		var butterfly_wing := g.group(butterfly)
		butterfly_wings.append(butterfly_wing)
		g.ellipsoid(butterfly_wing, Vector3(0, 0, side * 0.080), Vector3(0.062, 0.012, 0.079), "f58cac", 0.0, 0.62)
		g.ellipsoid(butterfly_wing, Vector3(0.016, 0, side * 0.111), Vector3(0.029, 0.013, 0.024), "ffce8b", 0.0, 0.72)


func _process(delta: float) -> void:
	time += delta
	# Convert RPM to crank angular speed. The gear ratio drives wheel rotation and distance.
	var speed := cadence / 60.0 * TAU
	phase += speed * delta
	spin += speed * 1.6 * delta
	travel += speed * 1.6 * 0.98 * delta
	var hop := sin(clampf((time - hop_time) / 0.76, 0.0, 1.0) * PI)
	var squawk := sin(clampf((time - squawk_time) / 0.64, 0.0, 1.0) * PI)
	var glide := fposmod(time, 13.0) > 11.6
	var toss_age := time - toss_time
	var catching := flying_fish.visible and toss_age > 0.53
	var gulp_age := time - gulp_time
	var gulp := clampf(gulp_age * 6.0, 0.0, 1.0) * exp(-gulp_age * 1.8)
	wave = lerpf(wave, 1.0 if time - wave_time < 2.2 or glide else 0.0, minf(delta * 6.0, 1.0))
	gape = lerpf(gape, maxf(squawk * 0.48, 0.45 if catching else 0.0), minf(delta * 16.0, 1.0))
	var ring_age := time - bell_time
	var ring := sin(ring_age * 48.0) * exp(-ring_age * 6.0) * 0.43
	var slope := Countryside.slope(travel)
	rider.rotation.y = -atan(slope)
	var curve := (Countryside.slope(travel + 0.5) - Countryside.slope(travel - 0.5))
	var lean := clampf(curve * speed * speed * 0.22, -0.22, 0.22) + sin(phase) * 0.024
	update_aim(delta, glide)
	rider.animate(time, phase, spin, cadence, lean, hop, wave, gape, gulp, ring, aim)
	countryside.update_world(travel, time, hop)
	update_camera(delta)
	update_effects(toss_age)
	update_interface(speed)


func update_aim(delta: float, glide: bool) -> void:
	var target := Vector2(sin(time * 0.75) * 0.12, sin(time * 1.15) * 0.048)
	if flying_fish.visible:
		var direction := rider.head.to_local(flying_fish.global_position)
		target = Vector2(clampf(atan2(-direction.z, maxf(direction.x, 0.35)), -0.65, 0.65),
			clampf(atan2(direction.y, maxf(direction.x, 0.47)) * 0.57, -0.28, 0.48))
	elif time - last_motion < 2.4 and not pressed:
		var to_mouse := (pointer - project(rider.head.global_position)) / screen.size
		target = Vector2(clampf(-0.33 - to_mouse.x, -0.64, 0.25), clampf(-to_mouse.y * 0.68, -0.20, 0.26))
	elif glide:
		target.x = -0.58
	aim = aim.lerp(target, minf(delta * 6.0, 1.0))


func update_camera(delta: float) -> void:
	if not pressed and time - last_orbit > 3.2:
		orbit = orbit.lerp(Vector2.ZERO, minf(delta * 1.2, 1.0))
	var shot := floori(time / 12.0) % SHOTS.size()
	# Hold each shot for nine seconds and blend to the next over the final three.
	var blend := smoothstep(9.0, 12.0, fposmod(time, 12.0))
	var view: Vector3 = SHOTS[shot].lerp(SHOTS[(shot + 1) % SHOTS.size()], blend)
	var yaw := view.x + orbit.x + sin(time * 0.23) * 0.045
	var pitch := clampf(view.y + orbit.y, -0.09, 1.06)
	var focus := Vector3(0.14, 2.48, 0.0)
	camera.position = focus + Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch)) * view.z * zoom
	camera.look_at(focus)


func update_effects(toss_age: float) -> void:
	if flying_fish.visible:
		var progress := clampf(toss_age / 1.12, 0.0, 1.0)
		var start := rider.basket_fish.global_position if fish_from_basket else fish_origin
		# Update the catch point each frame so the arc follows the animated head.
		var mouth := rider.head.to_global(Vector3(0.89, 0.01, 0))
		flying_fish.position = start.lerp(mouth, smoothstep(0.0, 1.0, progress))
		flying_fish.position.y += sin(progress * PI) * (1.80 if fish_from_basket else 0.94)
		flying_fish.rotation.z = progress * TAU * 1.35
		if progress >= 1.0:
			flying_fish.hide()
			rider.basket_fish.show()
			fish_eaten += 1
			gulp_time = time
			play("gulp")
			pop("Gulp!", rider.head)
	var around := fposmod(time, 17.0)
	var perch := rider.head.to_global(Vector3(1.61, 0.16, 0.012))
	var flutter := rider.head.global_position + Vector3(0.15 + cos(time * 1.55) * 0.81,
		0.72 + sin(time * 3.7) * 0.21, 0.44 + sin(time * 1.55) * 0.44)
	var settling := smoothstep(12.6, 14.0, around) * (1.0 - smoothstep(15.7, 17.0, around))
	butterfly.position = flutter.lerp(perch, settling)
	for index in butterfly_wings.size():
		butterfly_wings[index].rotation.x = (sin(time * 29.0) * 0.88 * (1.0 - settling) + 0.20) * (-1 if index == 0 else 1)
	var age := time - squawk_time
	for index in feathers.size():
		var feather := feathers[index]
		feather.visible = age < 1.05
		if feather.visible:
			var angle := index * 2.39996
			feather.position = rider.head.global_position + Vector3(cos(angle) * age * 1.65,
				age * (0.85 + index % 4 * 0.33) - age * age, sin(angle) * age * 1.62)
			feather.rotation = Vector3(age * (index + 2), angle, age * 3.7 + index)


func update_interface(speed: float) -> void:
	var age := time - boot_time
	post.set_shader_parameter("reveal", smoothstep(0.15, 1.25, age))
	boot_card.visible = age < 1.19
	boot_card.modulate.a = 1.0 - smoothstep(0.75, 1.19, age)
	boot_text.text = "PREPARING THE RIDE\n" + ("TRUING SPOKES" if age < 0.47 else "READY TO ROLL")
	telemetry.text = "%03d RPM    %04.1f KM/H    %04d M" % [roundi(cadence), speed * 1.6 * 0.98 * 0.35 * 3.6, floori(travel * 0.35)]
	fish_count.text = "%02d" % fish_eaten
	emote.visible = time < emote_until and is_instance_valid(emote_anchor)
	if emote.visible:
		var at := emote_anchor.global_position + Vector3(0, 0.52 + (1.0 - emote_until + time) * 0.45, 0)
		emote.visible = not camera.is_position_behind(at)
		emote.position = (project(at) - emote.size * 0.5).clamp(Vector2(32, 96), size - Vector2(145, 95))
		emote.modulate.a = smoothstep(0.0, 0.26, emote_until - time)


func project(point: Vector3) -> Vector2:
	return camera.unproject_position(point) * screen.size / Vector2(PIXELS)


func _input(event: InputEvent) -> void:
	if screen == null:
		return
	if event is InputEventKey and event.pressed:
		match event.keycode:
			KEY_UP: cadence = clampf(cadence + 6, 12, 120)
			KEY_DOWN: cadence = clampf(cadence - 6, 12, 120)
			KEY_SPACE:
				if not event.echo and time - hop_time > 0.9:
					hop_time = time
			KEY_W:
				if not event.echo:
					wave_time = time
			KEY_S, KEY_B, KEY_F:
				if not event.echo:
					perform({ KEY_S: "squawk", KEY_B: "bell", KEY_F: "fish" }[event.keycode])
			KEY_R:
				if not event.echo:
					boot_time = time
	elif event is InputEventMouseMotion:
		pointer = event.position
		last_motion = time
		if pressed:
			var movement: Vector2 = event.position - press_at
			dragged = dragged or movement.length() > 6.0
			if dragged:
				orbit = press_orbit + Vector2(-movement.x * 0.007, movement.y * 0.005)
				orbit.y = clampf(orbit.y, -0.28, 0.96)
				last_orbit = time
	elif event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				pressed = true
				dragged = false
				press_at = event.position
				press_orbit = orbit
			elif pressed:
				pressed = false
				if not dragged and Rect2(Vector2(0, 92), Vector2(size.x, size.y - 158)).has_point(event.position):
					click_at(event.position)
		elif event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			var direction := 1.0 if event.button_index == MOUSE_BUTTON_WHEEL_UP else -1.0
			var amount: float = event.factor if event.factor > 0.0 else 1.0
			if event.shift_pressed:
				zoom = clampf(zoom * pow(0.92, direction * amount), 0.60, 1.80)
			else:
				cadence = clampf(cadence + direction * amount * 4.0, 12.0, 120.0)


func click_at(position_on_screen: Vector2) -> void:
	# Convert HUD coordinates to the 3D viewport before casting the picking ray.
	var pixel := position_on_screen * Vector2(PIXELS) / screen.size
	var start := camera.project_ray_origin(pixel)
	var direction := camera.project_ray_normal(pixel)
	var query := PhysicsRayQueryParameters3D.create(start, start + direction * 40.0, Geo.PICK_LAYER)
	query.collide_with_areas = true
	query.collide_with_bodies = false
	var hit := camera.get_world_3d().direct_space_state.intersect_ray(query)
	var action: String = "fish" if hit.is_empty() else hit.collider.get_meta("action")
	perform(action, not hit.is_empty() and action == "fish")


func perform(action: String, from_basket := false) -> void:
	match action:
		"squawk":
			squawk_time = time
			play("squawk")
			pop("SQUAWK!", rider.head)
		"bell":
			bell_time = time
			play("bell")
			pop("Ding!", rider.bell)
		"fish":
			if not flying_fish.visible:
				toss_time = time
				fish_from_basket = from_basket
				fish_origin = rider.head.global_position + Vector3(2.90, 0.75, 1.02)
				flying_fish.position = rider.basket_fish.global_position if from_basket else fish_origin
				flying_fish.show()
				if from_basket:
					rider.basket_fish.hide()


func pop(message: String, anchor: Node3D) -> void:
	emote.text = message
	emote.size = Vector2.ZERO
	emote_anchor = anchor
	emote_until = time + 1.20


func play(action: String) -> void:
	audio.stream = sounds[action]
	audio.play()


# Build short mono samples from oscillators and envelopes to distinguish each action.
func synthesize(action: String) -> AudioStreamWAV:
	const RATE := 22050
	var duration := 0.7 if action == "bell" else 0.36
	var frames := int(RATE * duration)
	var data := PackedByteArray()
	data.resize(frames * 2)
	var oscillator := 0.0
	for frame in frames:
		var t := float(frame) / RATE
		var envelope := minf(t * 125.0, 1.0) * pow(1.0 - t / duration, 1.7)
		var sample := 0.0
		match action:
			"bell":
				sample = (sin(t * TAU * 1318.0) * 0.61 + sin(t * TAU * 1830.0) * 0.24 + sin(t * TAU * 2717.0) * 0.15) * exp(-t * 5.2)
			"squawk":
				oscillator += TAU * (365.0 + 140.0 * sin(t * 17.0) - 330.0 * t) / RATE
				sample = tanh(sin(oscillator) * 2.5) * (0.58 + 0.24 * sin(t * 91.0))
			"gulp":
				oscillator += TAU * (130.0 + 170.0 * exp(-t * 14.0)) / RATE
				sample = sin(oscillator + sin(oscillator * 2.7)) * exp(-t * 11.0)
		data.encode_s16(frame * 2, int(sample * envelope * 8500.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = RATE
	stream.data = data
	return stream
