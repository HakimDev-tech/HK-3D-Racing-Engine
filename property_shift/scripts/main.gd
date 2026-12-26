extends Node3D

const PLAYER_SCRIPT = preload("res://scripts/player_controller.gd")
const OBJECT_SCRIPT = preload("res://scripts/physics_object.gd")
const DEVICE_SCRIPT = preload("res://scripts/property_device.gd")
const MECHANISM_SCRIPT = preload("res://scripts/gameplay_mechanism.gd")

const TOTAL_STAGES := 10
const TRANSFER_STAGES := {
	0: {"source": "BounceCube", "target": "TargetCube", "property": "REBON", "instruction": "1/10  Transfère REBON du cube orange vers le cube bleu."},
	1: {"source": "GripCube", "target": "BounceCube", "property": "ADHÉRENCE", "instruction": "2/10  Transfère ADHÉRENCE du cube vert vers le cube orange."},
	2: {"source": "HeavyCube", "target": "GripCube", "property": "POIDS", "instruction": "3/10  Transfère POIDS du cube violet vers le cube vert."},
	3: {"source": "GripCube", "target": "HeavyCube", "property": "POIDS", "instruction": "4/10  Transfère POIDS au cube violet, puis place-le sur la plaque."},
	5: {"source": "TargetCube", "target": "BounceCube", "property": "REBON", "instruction": "6/10  Transfère REBON au cube orange, puis déclenche le pad."},
	7: {"source": "GripReserve", "target": "TargetCube", "property": "ADHÉRENCE", "instruction": "8/10  Transfère ADHÉRENCE au cube bleu et stabilise-le sur la rampe."}
}
const STAGE_INSTRUCTIONS := {
	4: "5/10  DÉFI POIDS — place le cube violet chargé sur la plaque de pression.",
	6: "7/10  DÉFI REBON — fais tomber le cube orange rebondissant sur le pad.",
	8: "9/10  DÉFI ADHÉRENCE — stabilise le cube bleu sur la rampe.",
	9: "10/10  ÉPREUVE FINALE — réactive la plaque de pression, le pad de rebond et la zone d’adhérence pour ouvrir la sortie."
}

var _player: CharacterBody3D
var _device: Node3D
var _status_label: Label
var _property_label: Label
var _objective_label: Label
var _target_label: Label
var _progress_label: Label
var _audio_player: AudioStreamPlayer
var _audio_streams: Dictionary = {}
var _challenge_index: int = 0
var _mechanisms: Array[Node] = []
var _completed_mechanisms: Dictionary = {}
var _final_sequence: Dictionary = {}
var _final_gate: AnimatableBody3D
var _final_gate_tween: Tween
var _initial_objects: Array[Dictionary] = []
var _player_start_position := Vector3(0.0, 0.12, 6.0)


func _ready() -> void:
	_configure_input()
	_build_environment()
	_build_room()
	_build_player()
	_build_test_objects()
	_build_mechanisms()
	_update_mechanism_availability()
	_build_hud()
	_build_audio()

	_device = _player.get_node("PropertyDevice")
	_device.connect("status_changed", Callable(self, "_on_status_changed"))
	_device.connect("property_changed", Callable(self, "_on_property_changed"))
	_device.connect("transfer_completed", Callable(self, "_on_transfer_completed"))
	_device.connect("target_changed", Callable(self, "_on_target_changed"))
	_player.connect("reset_requested", Callable(self, "_reset_scene"))

	_objective_label.text = _get_stage_instruction()
	_update_challenge_progress()
	_status_label.text = "Vise un cube avec le réticule, puis utilise X."
	print("Property Shift prototype initialized. Renderer: Compatibility.")


func _configure_input() -> void:
	_add_key_action("move_forward", KEY_UP)
	_add_key_action("move_back", KEY_DOWN)
	_add_key_action("move_left", KEY_LEFT)
	_add_key_action("move_right", KEY_RIGHT)
	_add_key_action("jump", KEY_SPACE)
	_add_key_action("interact", KEY_X)
	_add_key_action("cancel_transfer", KEY_Z)


func _add_key_action(action_name: String, keycode: Key) -> void:
	if not InputMap.has_action(action_name):
		InputMap.add_action(action_name)
	var event := InputEventKey.new()
	# Use logical keycodes so letter controls follow the printed key on AZERTY/QWERTY layouts.
	event.keycode = keycode
	for existing in InputMap.action_get_events(action_name):
		if existing is InputEventKey and existing.keycode == keycode:
			return
	InputMap.action_add_event(action_name, event)


func _build_audio() -> void:
	_audio_player = AudioStreamPlayer.new()
	_audio_player.volume_db = -10.0
	add_child(_audio_player)
	_audio_streams["absorb"] = _make_tone(520.0, 880.0, 0.11, 0.22)
	_audio_streams["success"] = _make_tone(660.0, 1040.0, 0.18, 0.24)
	_audio_streams["invalid"] = _make_tone(190.0, 120.0, 0.13, 0.18)


func _make_tone(start_frequency: float, end_frequency: float, duration: float, volume: float) -> AudioStreamWAV:
	const SAMPLE_RATE := 22050
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = SAMPLE_RATE
	stream.stereo = false
	var sample_count := int(SAMPLE_RATE * duration)
	var samples := PackedByteArray()
	samples.resize(sample_count * 2)
	for index in range(sample_count):
		var time := float(index) / float(SAMPLE_RATE)
		var phase := TAU * (start_frequency * time + (end_frequency - start_frequency) * time * time / (2.0 * duration))
		var envelope := minf(1.0, time / 0.008) * pow(maxf(0.0, 1.0 - time / duration), 1.5)
		var sample := sin(phase) * volume * envelope
		samples.encode_s16(index * 2, int(sample * 32767.0))
	stream.data = samples
	return stream


func _play_feedback_sound(kind: String) -> void:
	if _audio_player == null or not _audio_streams.has(kind):
		return
	_audio_player.stream = _audio_streams[kind]
	_audio_player.play()


func _build_environment() -> void:
	var world := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.025, 0.04, 0.07)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.48, 0.58, 0.74)
	environment.ambient_light_energy = 0.82
	# Compatibility renderer: emissive materials and restrained glow provide low-cost bloom-like feedback.
	environment.glow_enabled = true
	environment.glow_intensity = 0.55
	environment.glow_strength = 0.72
	environment.glow_bloom = 0.08
	world.environment = environment
	add_child(world)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48.0, -28.0, 0.0)
	sun.light_energy = 1.2
	sun.shadow_enabled = false
	add_child(sun)


func _build_room() -> void:
	_add_static_box("ArenaFloor", Vector3(0.0, -0.5, 0.0), Vector3(24.0, 1.0, 24.0), Color(0.085, 0.12, 0.18))
	_add_static_box("BackWallLeft", Vector3(-7.0, 3.0, -12.0), Vector3(10.0, 6.0, 0.5), Color(0.055, 0.085, 0.14))
	_add_static_box("BackWallRight", Vector3(7.0, 3.0, -12.0), Vector3(10.0, 6.0, 0.5), Color(0.055, 0.085, 0.14))
	_add_static_box("BackWallLintel", Vector3(0.0, 5.5, -12.0), Vector3(4.0, 1.0, 0.5), Color(0.055, 0.085, 0.14))
	_add_static_box("LeftWall", Vector3(-12.0, 3.0, 0.0), Vector3(0.5, 6.0, 24.0), Color(0.055, 0.085, 0.14))
	_add_static_box("RightWall", Vector3(12.0, 3.0, 0.0), Vector3(0.5, 6.0, 24.0), Color(0.055, 0.085, 0.14))

	# Low-cost sci-fi architecture: corner pylons and illuminated wall bands.
	for x in [-10.8, 10.8]:
		for z in [-10.8, 10.8]:
			_add_decorative_box("RoomPylon", Vector3(x, 2.0, z), Vector3(0.22, 4.0, 0.22), Color(0.12, 0.27, 0.38), Color(0.08, 0.55, 0.8))
	_add_decorative_box("BackWallLight", Vector3(0.0, 4.9, -11.72), Vector3(13.0, 0.055, 0.035), Color(0.12, 0.35, 0.48), Color(0.08, 0.55, 0.85))
	_add_decorative_box("LeftWallLight", Vector3(-11.72, 4.9, 0.0), Vector3(0.035, 0.055, 13.0), Color(0.12, 0.35, 0.48), Color(0.08, 0.55, 0.85))
	_add_decorative_box("RightWallLight", Vector3(11.72, 4.9, 0.0), Vector3(0.035, 0.055, 13.0), Color(0.12, 0.35, 0.48), Color(0.08, 0.55, 0.85))

	_add_static_box("BounceTestPad", Vector3(-5.0, 0.12, -5.0), Vector3(3.4, 0.24, 3.4), Color(0.32, 0.19, 0.12))
	_add_static_box("GripTestRamp", Vector3(5.0, 0.8, -4.0), Vector3(3.2, 0.3, 5.0), Color(0.12, 0.29, 0.25), Vector3(-14.0, 0.0, 0.0))
	_add_static_box("HeavyTestPlate", Vector3(5.0, 0.12, 3.0), Vector3(3.2, 0.24, 3.2), Color(0.25, 0.18, 0.34))
	_add_static_box("TargetPlatform", Vector3(0.0, 0.12, -9.0), Vector3(4.0, 0.24, 2.4), Color(0.13, 0.22, 0.34))
	_add_static_box("StepLeft", Vector3(-8.0, 0.45, 1.0), Vector3(2.0, 0.9, 2.0), Color(0.12, 0.2, 0.29))
	_add_static_box("StepRight", Vector3(8.0, 0.45, -8.0), Vector3(2.0, 0.9, 2.0), Color(0.12, 0.2, 0.29))


func _build_player() -> void:
	_player = CharacterBody3D.new()
	_player.name = "Player"
	_player.set_script(PLAYER_SCRIPT)
	_player.position = _player_start_position

	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.38
	capsule.height = 1.8
	var collider := CollisionShape3D.new()
	collider.shape = capsule
	collider.position.y = 0.9
	_player.add_child(collider)

	var body_mesh := MeshInstance3D.new()
	var capsule_mesh := CapsuleMesh.new()
	capsule_mesh.radius = 0.38
	capsule_mesh.height = 1.8
	body_mesh.mesh = capsule_mesh
	body_mesh.position.y = 0.9
	var body_material := StandardMaterial3D.new()
	body_material.albedo_color = Color(0.12, 0.65, 0.88)
	body_material.roughness = 0.38
	body_material.metallic = 0.28
	body_mesh.material_override = body_material
	_player.add_child(body_mesh)

	# A visor and compact backpack give the player a readable forward direction.
	var visor := MeshInstance3D.new()
	var visor_mesh := BoxMesh.new()
	visor_mesh.size = Vector3(0.34, 0.16, 0.075)
	visor.mesh = visor_mesh
	visor.position = Vector3(0.0, 1.32, -0.345)
	var visor_material := StandardMaterial3D.new()
	visor_material.albedo_color = Color(0.18, 0.88, 1.0)
	visor_material.emission_enabled = true
	visor_material.emission = Color(0.08, 0.48, 0.75)
	visor_material.emission_energy_multiplier = 0.8
	visor.material_override = visor_material
	_player.add_child(visor)

	var pack := Node3D.new()
	pack.name = "EnergyPack"
	pack.position = Vector3(0.0, 1.0, 0.38)
	_player.add_child(pack)

	var pack_shell := MeshInstance3D.new()
	var pack_mesh := BoxMesh.new()
	pack_mesh.size = Vector3(0.48, 0.56, 0.22)
	pack_shell.mesh = pack_mesh
	var pack_material := StandardMaterial3D.new()
	pack_material.albedo_color = Color(0.025, 0.065, 0.095)
	pack_material.metallic = 0.82
	pack_material.roughness = 0.28
	pack_shell.material_override = pack_material
	pack.add_child(pack_shell)

	var core := MeshInstance3D.new()
	core.name = "EnergyCore"
	var core_mesh := SphereMesh.new()
	core_mesh.radius = 0.14
	core_mesh.height = 0.28
	core.mesh = core_mesh
	core.position = Vector3(0.0, 0.0, 0.13)
	var core_material := StandardMaterial3D.new()
	core_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	core_material.albedo_color = Color(0.12, 0.72, 1.0)
	core_material.emission_enabled = true
	core_material.emission = Color(0.12, 0.72, 1.0)
	core_material.emission_energy_multiplier = 0.0
	core.material_override = core_material
	core.visible = false
	pack.add_child(core)

	var left_rail := MeshInstance3D.new()
	var rail_mesh := BoxMesh.new()
	rail_mesh.size = Vector3(0.055, 0.48, 0.26)
	left_rail.mesh = rail_mesh
	left_rail.position.x = -0.25
	var rail_material := StandardMaterial3D.new()
	rail_material.albedo_color = Color(0.08, 0.3, 0.42)
	rail_material.metallic = 0.9
	rail_material.roughness = 0.22
	left_rail.material_override = rail_material
	pack.add_child(left_rail)

	var right_rail := MeshInstance3D.new()
	right_rail.mesh = rail_mesh
	right_rail.position.x = 0.25
	right_rail.material_override = rail_material
	pack.add_child(right_rail)

	var pivot := Node3D.new()
	pivot.name = "CameraPivot"
	pivot.position.y = 1.45
	pivot.rotation.x = deg_to_rad(-3.0)
	_player.add_child(pivot)

	var spring := SpringArm3D.new()
	spring.name = "SpringArm3D"
	spring.spring_length = 5.0
	spring.margin = 0.18
	spring.collision_mask = 1
	pivot.add_child(spring)

	var camera := Camera3D.new()
	camera.name = "Camera3D"
	camera.current = true
	camera.fov = 72.0
	spring.add_child(camera)

	var device := Node3D.new()
	device.name = "PropertyDevice"
	device.set_script(DEVICE_SCRIPT)
	_player.add_child(device)

	add_child(_player)


func _build_test_objects() -> void:
	_create_physics_object("BounceCube", Vector3(-4.2, 0.75, -2.0), Color(0.96, 0.48, 0.16), 1)
	_create_physics_object("GripCube", Vector3(4.2, 0.75, -2.0), Color(0.16, 0.78, 0.48), 2)
	_create_physics_object("HeavyCube", Vector3(0.0, 0.75, -5.0), Color(0.55, 0.36, 0.9), 3)
	_create_physics_object("TargetCube", Vector3(0.0, 0.75, -9.0), Color(0.2, 0.58, 0.86), 0)
	_create_physics_object("GripReserve", Vector3(8.0, 0.75, 6.0), Color(0.16, 0.78, 0.48), 2)


func _build_mechanisms() -> void:
	var pressure_door := _create_moving_target("PressureDoor", Vector3(0.0, 2.5, -11.35), Vector3(4.0, 5.0, 0.28), Color(0.16, 0.48, 0.62))
	_create_mechanism("PressurePlate", 0, Vector3(5.0, 0.42, 3.0), Vector3(2.7, 0.7, 2.7), 3, pressure_door, Vector3(0.0, 7.5, -11.35), 0.0)

	var bounce_platform := _create_moving_target("BounceLift", Vector3(-5.0, 0.35, -7.5), Vector3(3.0, 0.4, 2.0), Color(0.78, 0.34, 0.12))
	_create_mechanism("BounceTrigger", 1, Vector3(-5.0, 0.42, -5.0), Vector3(3.0, 0.7, 3.0), 1, bounce_platform, Vector3(-5.0, 2.1, -7.5), 2.5)

	var grip_gate := _create_moving_target("GripGate", Vector3(5.0, 2.5, -6.5), Vector3(3.2, 5.0, 0.28), Color(0.12, 0.62, 0.42))
	_create_mechanism("GripStabilityZone", 2, Vector3(5.0, 1.0, -4.0), Vector3(3.1, 2.2, 4.2), 2, grip_gate, Vector3(5.0, 7.5, -6.5), 0.0)
	_final_gate = _create_moving_target("FinalGate", Vector3(0.0, 2.5, -10.6), Vector3(4.0, 5.0, 0.28), Color(0.72, 0.72, 0.82))


func _create_moving_target(target_name: String, location: Vector3, dimensions: Vector3, tint: Color) -> AnimatableBody3D:
	var body := AnimatableBody3D.new()
	body.name = target_name
	body.position = location
	var mesh_instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	mesh_instance.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = tint
	material.metallic = 0.28
	material.roughness = 0.48
	mesh_instance.material_override = material
	body.add_child(mesh_instance)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = dimensions
	collision.shape = shape
	body.add_child(collision)
	add_child(body)
	return body


func _create_mechanism(mechanism_name: String, mode: int, location: Vector3, dimensions: Vector3, required_property: int, target: Node3D, active_position: Vector3, duration: float) -> void:
	var area := Area3D.new()
	area.name = mechanism_name
	area.set_script(MECHANISM_SCRIPT)
	area.set("mode", mode)
	area.set("required_property", required_property)
	area.set("minimum_mass", 5.0)
	area.set("minimum_bounce_speed", 0.8)
	area.set("stable_speed", 1.25)
	area.set("stable_duration", 0.8)
	area.set("bounce_impulse", 7.5)
	area.set("target_path", NodePath("../" + target.name))
	area.set("target_active_position", active_position)
	area.set("target_inactive_position", target.position)
	area.set("timed_duration", duration)
	area.position = location
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = dimensions
	collision.shape = shape
	area.add_child(collision)
	area.activated.connect(_on_mechanism_activated)
	area.deactivated.connect(_on_mechanism_deactivated)
	add_child(area)
	_mechanisms.append(area)


func _create_physics_object(object_name: String, location: Vector3, tint: Color, initial_property: int) -> void:
	var body := RigidBody3D.new()
	body.set_script(OBJECT_SCRIPT)
	body.call("configure", object_name, tint, initial_property)
	body.position = location
	add_child(body)
	_initial_objects.append({"node": body, "position": location, "property": initial_property})


func _add_static_box(object_name: String, location: Vector3, dimensions: Vector3, tint: Color, rotation_degrees: Vector3 = Vector3.ZERO) -> void:
	var body := StaticBody3D.new()
	body.name = object_name
	body.position = location
	body.rotation_degrees = rotation_degrees

	var mesh_instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	mesh_instance.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = tint
	material.roughness = 0.88
	mesh_instance.material_override = material
	body.add_child(mesh_instance)

	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = dimensions
	collision.shape = shape
	body.add_child(collision)
	add_child(body)


func _add_decorative_box(object_name: String, location: Vector3, dimensions: Vector3, tint: Color, glow: Color) -> void:
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.name = object_name
	mesh_instance.position = location
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	mesh_instance.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = tint
	material.emission_enabled = true
	material.emission = glow
	material.emission_energy_multiplier = 0.75
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mesh_instance.material_override = material
	add_child(mesh_instance)


func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)

	var panel := PanelContainer.new()
	panel.position = Vector2(18.0, 18.0)
	panel.custom_minimum_size = Vector2(470.0, 174.0)
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.018, 0.032, 0.058, 0.94)
	panel_style.border_color = Color(0.16, 0.42, 0.58, 0.95)
	panel_style.set_border_width_all(1)
	panel_style.set_corner_radius_all(8)
	panel_style.content_margin_left = 14.0
	panel_style.content_margin_right = 14.0
	panel_style.content_margin_top = 10.0
	panel_style.content_margin_bottom = 10.0
	panel.add_theme_stylebox_override("panel", panel_style)
	layer.add_child(panel)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 6)
	panel.add_child(column)

	var title := Label.new()
	title.text = "PROPERTY SHIFT  /  CENTRE D’ESSAIS"
	title.add_theme_font_size_override("font_size", 19)
	title.add_theme_color_override("font_color", Color(0.45, 0.83, 1.0))
	column.add_child(title)

	_objective_label = Label.new()
	_objective_label.text = _get_stage_instruction()
	_objective_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_objective_label.add_theme_font_size_override("font_size", 14)
	column.add_child(_objective_label)

	_progress_label = Label.new()
	_progress_label.text = "PROGRESSION  /  0 SUR 9"
	_progress_label.add_theme_font_size_override("font_size", 13)
	_progress_label.add_theme_color_override("font_color", Color(0.45, 0.83, 1.0))
	column.add_child(_progress_label)

	_property_label = Label.new()
	_property_label.text = "ÉNERGIE  /  AUCUNE"
	_property_label.add_theme_font_size_override("font_size", 14)
	_property_label.add_theme_color_override("font_color", Color(0.65, 0.85, 1.0))
	column.add_child(_property_label)

	_status_label = Label.new()
	_status_label.text = "Vise un cube avec le réticule, puis utilise X."
	_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status_label.add_theme_font_size_override("font_size", 13)
	column.add_child(_status_label)

	var crosshair := Label.new()
	crosshair.text = "⊕"
	crosshair.add_theme_font_size_override("font_size", 28)
	crosshair.add_theme_color_override("font_color", Color(0.88, 0.96, 1.0))
	crosshair.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	crosshair.position = Vector2(-12.0, -22.0)
	layer.add_child(crosshair)

	_target_label = Label.new()
	_target_label.text = "Place le réticule sur un cube."
	_target_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_target_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_target_label.position = Vector2(-270.0, 25.0)
	_target_label.size = Vector2(540.0, 34.0)
	_target_label.add_theme_font_size_override("font_size", 15)
	_target_label.add_theme_color_override("font_color", Color(0.55, 0.9, 1.0))
	layer.add_child(_target_label)

	var controls := Label.new()
	controls.text = "FLÈCHES : déplacer  •  SOURIS : caméra  •  ESPACE : sauter  •  X : absorber / transférer  •  Z : décharger  •  R : reset  •  ÉCHAP : souris"
	controls.position = Vector2(18.0, 680.0)
	controls.size = Vector2(1240.0, 28.0)
	controls.add_theme_font_size_override("font_size", 12)
	controls.add_theme_color_override("font_color", Color(0.72, 0.8, 0.9))
	layer.add_child(controls)


func _update_challenge_progress() -> void:
	if _progress_label == null:
		return
	if _challenge_index >= TOTAL_STAGES:
		_progress_label.text = "PROGRESSION  /  10 SUR 10  •  MODE LIBRE"
	else:
		_progress_label.text = "PROGRESSION  /  %d SUR 10" % _challenge_index

func _on_status_changed(message: String) -> void:
	_status_label.text = message
	if message.begins_with("Obstacle") or message.begins_with("Aucune cible") or message.begins_with("Objet neutre"):
		_play_feedback_sound("invalid")


func _on_property_changed(property_label: String) -> void:
	if property_label != "AUCUNE":
		_play_feedback_sound("absorb")
	if property_label == "AUCUNE":
		_property_label.text = "NOYAU ÉNERGÉTIQUE  /  VIDE"
		_property_label.add_theme_color_override("font_color", Color(0.65, 0.85, 1.0))
		return
	_property_label.text = "NOYAU CHARGÉ  /  " + property_label
	var property_color := Color(1.0, 0.65, 0.28)
	match property_label:
		"ADHÉRENCE": property_color = Color(0.3, 1.0, 0.62)
		"POIDS": property_color = Color(0.76, 0.58, 1.0)
	_property_label.add_theme_color_override("font_color", property_color)


func _on_target_changed(_target_name: String, prompt: String, is_valid: bool) -> void:
	_target_label.text = prompt
	_target_label.add_theme_color_override("font_color", Color(0.45, 1.0, 0.68) if is_valid else Color(0.8, 0.86, 0.94))


func _get_stage_instruction() -> String:
	if _challenge_index >= TOTAL_STAGES:
		return "LABORATOIRE TERMINÉ — sortie ouverte. Mode expérimentation libre actif."
	if TRANSFER_STAGES.has(_challenge_index):
		return str(TRANSFER_STAGES[_challenge_index]["instruction"])
	return str(STAGE_INSTRUCTIONS.get(_challenge_index, "Continue les essais du laboratoire."))


func _on_transfer_completed(source: Node, target: Node, property_label: String) -> void:
	if not TRANSFER_STAGES.has(_challenge_index):
		_status_label.text = "Transfert effectué. L’essai actuel attend une interaction physique."
		return
	var challenge: Dictionary = TRANSFER_STAGES[_challenge_index]
	if source.name == challenge["source"] and target.name == challenge["target"] and property_label == challenge["property"]:
		_play_feedback_sound("success")
		_challenge_index += 1
		_objective_label.text = _get_stage_instruction()
		_update_challenge_progress()
		_update_mechanism_availability()
		_status_label.text = "Transfert validé. Exploite maintenant la physique."
	else:
		_status_label.text = "Transfert effectué, mais il ne correspond pas à l’objectif actuel."


func _on_mechanism_activated(mechanism_name: String, feedback: String) -> void:
	_status_label.text = feedback
	_play_feedback_sound("success")
	if _challenge_index == 9:
		if not _final_sequence.has(mechanism_name):
			_final_sequence[mechanism_name] = true
			_status_label.text = "ÉPREUVE FINALE  /  %d SUR 3 mécanismes réactivés." % _final_sequence.size()
		if _final_sequence.size() >= 3:
			_challenge_index += 1
			_objective_label.text = _get_stage_instruction()
			_update_challenge_progress()
			_update_mechanism_availability()
			if is_instance_valid(_final_gate):
				if _final_gate_tween and _final_gate_tween.is_running():
					_final_gate_tween.kill()
				_final_gate_tween = create_tween()
				_final_gate_tween.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
				_final_gate_tween.tween_property(_final_gate, "position", Vector3(0.0, 7.5, -10.6), 0.65)
			_status_label.text = "ÉPREUVE FINALE VALIDÉE — sortie ouverte."
		return
	var expected := ""
	match _challenge_index:
		4: expected = "PressurePlate"
		6: expected = "BounceTrigger"
		8: expected = "GripStabilityZone"
	if mechanism_name != expected or _completed_mechanisms.has(mechanism_name):
		return
	_completed_mechanisms[mechanism_name] = true
	_challenge_index += 1
	_objective_label.text = _get_stage_instruction()
	_update_challenge_progress()
	_update_mechanism_availability()
	if _challenge_index == 9:
		_start_final_challenge()
	elif _challenge_index >= TOTAL_STAGES:
		_status_label.text = "ÉPREUVE FINALE VALIDÉE — sortie ouverte. Mode expérimentation libre."
	else:
		_status_label.text = "Mécanisme validé : %s. Continue." % mechanism_name


func _start_final_challenge() -> void:
	_completed_mechanisms.clear()
	_final_sequence.clear()
	for mechanism in _mechanisms:
		if is_instance_valid(mechanism):
			mechanism.call("reset_mechanism")
			mechanism.call("set_enabled", true)
	if _final_gate_tween and _final_gate_tween.is_running():
		_final_gate_tween.kill()
	if is_instance_valid(_final_gate):
		_final_gate.position = Vector3(0.0, 2.5, -10.6)
	_objective_label.text = _get_stage_instruction()
	_update_challenge_progress()
	_status_label.text = "Épreuve finale : les trois propriétés doivent de nouveau déclencher leur mécanisme."


func _update_mechanism_availability() -> void:
	var expected := ""
	match _challenge_index:
		4: expected = "PressurePlate"
		6: expected = "BounceTrigger"
		8: expected = "GripStabilityZone"
	for mechanism in _mechanisms:
		if not is_instance_valid(mechanism):
			continue
		var enabled := _challenge_index >= TOTAL_STAGES or mechanism.name == expected or _completed_mechanisms.has(mechanism.name)
		mechanism.call("set_enabled", enabled)


func _on_mechanism_deactivated(mechanism_name: String) -> void:
	if _challenge_index < TOTAL_STAGES:
		_status_label.text = "%s est revenu à l’état initial." % mechanism_name


func _reset_scene() -> void:
	if _audio_player != null:
		_audio_player.stop()
	if _device != null:
		_device.call("reset_device")
	for mechanism in _mechanisms:
		if is_instance_valid(mechanism):
			mechanism.call("reset_mechanism")
	_completed_mechanisms.clear()
	_final_sequence.clear()
	if _final_gate_tween and _final_gate_tween.is_running():
		_final_gate_tween.kill()
	if is_instance_valid(_final_gate):
		_final_gate.position = Vector3(0.0, 2.5, -10.6)

	for entry in _initial_objects:
		var body: RigidBody3D = entry["node"]
		body.freeze = true
		body.global_position = entry["position"]
		body.global_rotation = Vector3.ZERO
		body.linear_velocity = Vector3.ZERO
		body.angular_velocity = Vector3.ZERO
		body.call("reset_object", entry["property"])
		body.freeze = false
		body.sleeping = false

	_player.global_position = _player_start_position
	_player.velocity = Vector3.ZERO
	_player.rotation = Vector3.ZERO
	var camera_pivot := _player.get_node_or_null("CameraPivot") as Node3D
	if camera_pivot != null:
		camera_pivot.global_rotation = Vector3(deg_to_rad(-3.0), 0.0, 0.0)
	_challenge_index = 0
	_update_mechanism_availability()
	_objective_label.text = _get_stage_instruction()
	_update_challenge_progress()
	_status_label.text = "Salle réinitialisée. Reprends le premier défi."
