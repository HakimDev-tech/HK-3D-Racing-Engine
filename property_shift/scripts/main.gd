extends Node3D

const PLAYER_SCRIPT = preload("res://scripts/player_controller.gd")
const OBJECT_SCRIPT = preload("res://scripts/physics_object.gd")
const DEVICE_SCRIPT = preload("res://scripts/property_device.gd")
const MECHANISM_SCRIPT = preload("res://scripts/gameplay_mechanism.gd")
const MENU_INPUT_SCRIPT = preload("res://scripts/menu_input.gd")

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
var _world_environment: WorldEnvironment
var _environment_resource: Environment
var _sun_light: DirectionalLight3D
var _challenge_index: int = 0
var _mechanisms: Array[Node] = []
var _completed_mechanisms: Dictionary = {}
var _final_sequence: Dictionary = {}
var _final_gate: AnimatableBody3D
var _final_gate_tween: Tween
var _initial_objects: Array[Dictionary] = []
var _player_start_position := Vector3(0.0, 0.12, 6.0)
var _frontend_layer: CanvasLayer
var _frontend_root: Control
var _menu_mode := ""
var _game_started := false
var _settings := {"master_volume": 0.8, "mouse_sensitivity": 0.0024, "invert_mouse_y": false, "quality": 1}
const SETTINGS_PATH := "user://property_shift_settings.cfg"
const SAVE_PATH := "user://property_shift_save.json"
const SAVE_BACKUP_PATH := "user://property_shift_save.json.bak"
const SAVE_TEMP_PATH := "user://property_shift_save.json.tmp"
const SAVE_VERSION := 2


func _ready() -> void:
	_configure_input()
	_build_environment()
	_build_room()
	_build_architecture_details()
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
	_player.connect("pause_requested", Callable(self, "_show_pause_menu"))

	_objective_label.text = _get_stage_instruction()
	_update_challenge_progress()
	_status_label.text = "Vise un cube avec le réticule, puis utilise X."
	_load_settings()
	_build_frontend()
	_show_title_menu()
	print("Property Shift initialized. Renderer: Compatibility.")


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
	_audio_streams["transfer"] = _make_tone(390.0, 760.0, 0.16, 0.19)
	_audio_streams["discharge"] = _make_tone(420.0, 95.0, 0.22, 0.17)
	_audio_streams["mechanism"] = _make_tone(260.0, 620.0, 0.24, 0.20)
	_audio_streams["menu"] = _make_tone(720.0, 560.0, 0.055, 0.10)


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
	_world_environment = WorldEnvironment.new()
	_environment_resource = Environment.new()
	var environment := _environment_resource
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
	_world_environment.environment = environment
	add_child(_world_environment)

	_sun_light = DirectionalLight3D.new()
	_sun_light.rotation_degrees = Vector3(-48.0, -28.0, 0.0)
	_sun_light.light_energy = 1.2
	_sun_light.shadow_enabled = false
	add_child(_sun_light)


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


func _build_architecture_details() -> void:
	# Repeated architectural language makes the test facility read as one designed space.
	var graphite := Color(0.035, 0.065, 0.095)
	var steel := Color(0.11, 0.19, 0.25)
	var cyan := Color(0.08, 0.62, 0.82)
	var muted_cyan := Color(0.035, 0.22, 0.31)
	_add_static_box("CeilingSlab", Vector3(0.0, 6.35, 0.0), Vector3(24.0, 0.45, 24.0), graphite)
	for x in [-8.0, -4.0, 0.0, 4.0, 8.0]:
		_add_decorative_box("CeilingRib", Vector3(x, 6.08, 0.0), Vector3(0.12, 0.12, 22.0), steel, muted_cyan)
		_add_decorative_box("FloorGuide", Vector3(x, 0.012, 0.0), Vector3(0.025, 0.018, 21.5), muted_cyan, cyan)
	for z in [-8.0, -4.0, 0.0, 4.0, 8.0]:
		_add_decorative_box("FloorGuide", Vector3(0.0, 0.013, z), Vector3(21.5, 0.018, 0.025), muted_cyan, cyan)
	for x in [-10.8, -7.0, 7.0, 10.8]:
		_add_decorative_box("WallInset", Vector3(x, 2.7, -11.68), Vector3(1.15, 4.6, 0.06), steel, muted_cyan)
		_add_decorative_box("WallInsetLight", Vector3(x, 4.95, -11.62), Vector3(0.82, 0.035, 0.025), cyan, cyan)
	# Three distinct experiment bays use the same floor language with property-coded accents.
	_add_decorative_box("BounceBayStripeA", Vector3(-5.0, 0.025, -5.0), Vector3(3.7, 0.025, 0.07), Color(0.42, 0.18, 0.08), Color(1.0, 0.32, 0.08))
	_add_decorative_box("BounceBayStripeB", Vector3(-5.0, 0.025, -6.7), Vector3(3.7, 0.025, 0.07), Color(0.42, 0.18, 0.08), Color(1.0, 0.32, 0.08))
	_add_decorative_box("GripBayStripeA", Vector3(5.0, 0.025, -4.0), Vector3(3.5, 0.025, 0.07), Color(0.08, 0.32, 0.19), Color(0.12, 1.0, 0.45))
	_add_decorative_box("GripBayStripeB", Vector3(5.0, 0.025, -6.1), Vector3(3.5, 0.025, 0.07), Color(0.08, 0.32, 0.19), Color(0.12, 1.0, 0.45))
	_add_decorative_box("WeightBayStripeA", Vector3(5.0, 0.025, 3.0), Vector3(3.6, 0.025, 0.07), Color(0.25, 0.13, 0.4), Color(0.62, 0.32, 1.0))
	_add_decorative_box("WeightBayStripeB", Vector3(5.0, 0.025, 4.9), Vector3(3.6, 0.025, 0.07), Color(0.25, 0.13, 0.4), Color(0.62, 0.32, 1.0))
	# Structural portal around the exit makes the objective legible from the arena.
	for x in [-2.25, 2.25]:
		_add_decorative_box("ExitPortalColumn", Vector3(x, 2.55, -11.48), Vector3(0.16, 5.1, 0.18), steel, cyan)
	_add_decorative_box("ExitPortalHeader", Vector3(0.0, 5.05, -11.48), Vector3(4.65, 0.16, 0.18), steel, cyan)
	_add_decorative_box("ExitPortalStatus", Vector3(0.0, 5.42, -11.48), Vector3(1.3, 0.055, 0.035), cyan, cyan)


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
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(panel)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 6)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(column)

	var title := Label.new()
	title.text = "PROPERTY SHIFT  /  CENTRE D’ESSAIS"
	title.add_theme_font_size_override("font_size", 19)
	title.add_theme_color_override("font_color", Color(0.45, 0.83, 1.0))
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(title)

	_objective_label = Label.new()
	_objective_label.text = _get_stage_instruction()
	_objective_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_objective_label.add_theme_font_size_override("font_size", 14)
	_objective_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(_objective_label)

	_progress_label = Label.new()
	_progress_label.text = "PROGRESSION  /  0 SUR 10"
	_progress_label.add_theme_font_size_override("font_size", 13)
	_progress_label.add_theme_color_override("font_color", Color(0.45, 0.83, 1.0))
	_progress_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(_progress_label)

	_property_label = Label.new()
	_property_label.text = "ÉNERGIE  /  AUCUNE"
	_property_label.add_theme_font_size_override("font_size", 14)
	_property_label.add_theme_color_override("font_color", Color(0.65, 0.85, 1.0))
	_property_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(_property_label)

	_status_label = Label.new()
	_status_label.text = "Vise un cube avec le réticule, puis utilise X."
	_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status_label.add_theme_font_size_override("font_size", 13)
	_status_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(_status_label)

	var crosshair := Label.new()
	crosshair.text = "⊕"
	crosshair.add_theme_font_size_override("font_size", 28)
	crosshair.add_theme_color_override("font_color", Color(0.88, 0.96, 1.0))
	crosshair.mouse_filter = Control.MOUSE_FILTER_IGNORE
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
	_target_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_target_label)

	var controls := Label.new()
	controls.text = "FLÈCHES : déplacer  •  SOURIS : caméra  •  ESPACE : sauter  •  X : absorber / transférer  •  Z : décharger  •  R : reset  •  ÉCHAP : pause / reprendre"
	controls.position = Vector2(18.0, 680.0)
	controls.size = Vector2(1240.0, 28.0)
	controls.add_theme_font_size_override("font_size", 12)
	controls.add_theme_color_override("font_color", Color(0.72, 0.8, 0.9))
	controls.mouse_filter = Control.MOUSE_FILTER_IGNORE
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
	if message.begins_with("DÉCHARGEMENT"):
		_play_feedback_sound("discharge")
	elif message.begins_with("Obstacle") or message.begins_with("Aucune cible") or message.begins_with("Objet neutre"):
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
	_play_feedback_sound("transfer")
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
		_save_game()
		_status_label.text = "Transfert validé. Exploite maintenant la physique."
	else:
		_status_label.text = "Transfert effectué, mais il ne correspond pas à l’objectif actuel."


func _on_mechanism_activated(mechanism_name: String, feedback: String) -> void:
	_status_label.text = feedback
	_play_feedback_sound("mechanism")
	if _challenge_index == 9:
		if not _final_sequence.has(mechanism_name):
			_final_sequence[mechanism_name] = true
			_save_game()
			_status_label.text = "ÉPREUVE FINALE  /  %d SUR 3 mécanismes réactivés." % _final_sequence.size()
		if _final_sequence.size() >= 3:
			_challenge_index += 1
			_objective_label.text = _get_stage_instruction()
			_update_challenge_progress()
			_update_mechanism_availability()
			_save_game()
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
	_save_game()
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
	_save_game()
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
		var enabled := _challenge_index >= 9 or mechanism.name == expected or _completed_mechanisms.has(mechanism.name)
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



# -------------------------------------------------------------------
# Frontend, pause, settings and versioned local progression.
# -------------------------------------------------------------------

func _build_frontend() -> void:
	_frontend_layer = CanvasLayer.new()
	_frontend_layer.name = "FrontendLayer"
	_frontend_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	_frontend_layer.layer = 20
	add_child(_frontend_layer)
	var input_router := Node.new()
	input_router.name = "MenuInputRouter"
	input_router.set_script(MENU_INPUT_SCRIPT)
	input_router.process_mode = Node.PROCESS_MODE_ALWAYS
	input_router.connect("pause_toggle_requested", Callable(self, "_on_pause_toggle_requested"))
	_frontend_layer.add_child(input_router)
	_frontend_root = Control.new()
	_frontend_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_frontend_root.process_mode = Node.PROCESS_MODE_ALWAYS
	# An empty full-screen UI root must never consume gameplay mouse motion.
	_frontend_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_frontend_layer.add_child(_frontend_root)


func _clear_frontend() -> void:
	for child in _frontend_root.get_children():
		child.queue_free()


func _show_menu_shell(title_text: String, subtitle: String = "") -> VBoxContainer:
	_menu_mode = title_text
	var focused_control := get_viewport().gui_get_focus_owner()
	if is_instance_valid(focused_control):
		focused_control.release_focus()
	_clear_frontend()
	var backdrop := ColorRect.new()
	backdrop.color = Color(0.008, 0.018, 0.035, 0.91)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_frontend_root.add_child(backdrop)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# Only the actual menu panel should receive GUI input; the surrounding
	# full-screen container must let mouse motion reach the 3D viewport.
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_frontend_root.add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(470.0, 0.0)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.025, 0.055, 0.085, 0.98)
	style.border_color = Color(0.12, 0.62, 0.82, 0.95)
	style.set_border_width_all(2)
	style.set_corner_radius_all(12)
	style.content_margin_left = 30.0
	style.content_margin_right = 30.0
	style.content_margin_top = 26.0
	style.content_margin_bottom = 26.0
	panel.add_theme_stylebox_override("panel", style)
	center.add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	panel.add_child(column)
	var title := Label.new()
	title.text = title_text.to_upper()
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 27)
	title.add_theme_color_override("font_color", Color(0.48, 0.86, 1.0))
	column.add_child(title)
	if not subtitle.is_empty():
		var description := Label.new()
		description.text = subtitle
		description.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		description.add_theme_font_size_override("font_size", 13)
		description.add_theme_color_override("font_color", Color(0.72, 0.82, 0.92))
		column.add_child(description)
	return column


func _add_menu_button(column: VBoxContainer, caption: String, callback: Callable, disabled: bool = false) -> Button:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size = Vector2(0.0, 46.0)
	button.disabled = disabled
	button.focus_mode = Control.FOCUS_ALL
	button.add_theme_font_size_override("font_size", 16)
	button.pressed.connect(func() -> void:
		_play_feedback_sound("menu")
		callback.call()
	)
	column.add_child(button)
	if get_viewport().gui_get_focus_owner() == null:
		button.grab_focus()
	return button


func _show_title_menu() -> void:
	_game_started = false
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var column := _show_menu_shell("Property Shift", "LABORATOIRE DE PHYSIQUE  /  Une propriété. Deux objets. De nouvelles possibilités.")
	_add_menu_button(column, "NOUVELLE PARTIE", Callable(self, "_start_new_game"))
	_add_menu_button(column, "CONTINUER", Callable(self, "_continue_game"), not _has_save_file())
	_add_menu_button(column, "PARAMÈTRES", Callable(self, "_show_settings_menu"))
	_add_menu_button(column, "QUITTER", Callable(self, "_quit_game"))
	var footer := Label.new()
	footer.text = "Flèches : déplacement   •   Souris : caméra\nX : absorber / transférer   •   Z : décharger   •   Échap : pause"
	footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	footer.add_theme_font_size_override("font_size", 11)
	footer.add_theme_color_override("font_color", Color(0.58, 0.7, 0.82))
	column.add_child(footer)


func _on_pause_toggle_requested() -> void:
	# Settings can be opened from either the title screen or a paused game.
	# Escape must return to that context instead of leaving the user stranded.
	if _menu_mode == "Paramètres":
		if _game_started:
			_show_pause_menu()
		else:
			_show_title_menu()
		return
	if not _game_started:
		return
	if get_tree().paused:
		_resume_game()
	else:
		_show_pause_menu()


func _show_pause_menu() -> void:
	if not _game_started:
		return
	# Stop any gameplay one-shot before suspending the simulation.
	if _audio_player != null:
		_audio_player.stop()
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var column := _show_menu_shell("Pause", "La simulation est suspendue.")
	_add_menu_button(column, "REPRENDRE", Callable(self, "_resume_game"))
	_add_menu_button(column, "SAUVEGARDER", Callable(self, "_save_game"))
	_add_menu_button(column, "PARAMÈTRES", Callable(self, "_show_settings_menu"))
	_add_menu_button(column, "RECOMMENCER", Callable(self, "_confirm_restart"))
	_add_menu_button(column, "MENU PRINCIPAL", Callable(self, "_show_title_menu"))


func _show_settings_menu() -> void:
	var return_to_pause := _game_started
	var column := _show_menu_shell("Paramètres", "Les préférences sont enregistrées localement sur cet ordinateur.")
	var volume_label := Label.new()
	volume_label.text = "VOLUME GÉNÉRAL  /  %d %%" % roundi(float(_settings["master_volume"]) * 100.0)
	column.add_child(volume_label)
	var volume := HSlider.new()
	volume.min_value = 0.0
	volume.max_value = 1.0
	volume.step = 0.01
	volume.value = float(_settings["master_volume"])
	volume.value_changed.connect(func(value: float) -> void:
		_settings["master_volume"] = value
		volume_label.text = "VOLUME GÉNÉRAL  /  %d %%" % roundi(value * 100.0)
		_apply_settings()
		_save_settings()
	)
	column.add_child(volume)
	volume.grab_focus()
	var sensitivity_label := Label.new()
	sensitivity_label.text = "SENSIBILITÉ SOURIS  /  %.1f" % (float(_settings["mouse_sensitivity"]) * 1000.0)
	column.add_child(sensitivity_label)
	var sensitivity := HSlider.new()
	sensitivity.min_value = 0.001
	sensitivity.max_value = 0.005
	sensitivity.step = 0.0001
	sensitivity.value = float(_settings["mouse_sensitivity"])
	sensitivity.value_changed.connect(func(value: float) -> void:
		_settings["mouse_sensitivity"] = value
		sensitivity_label.text = "SENSIBILITÉ SOURIS  /  %.1f" % (value * 1000.0)
		_apply_settings()
		_save_settings()
	)
	column.add_child(sensitivity)
	var quality_label := Label.new()
	quality_label.text = "QUALITÉ GRAPHIQUE"
	column.add_child(quality_label)
	var quality := OptionButton.new()
	quality.add_item("LOW — priorité aux performances", 0)
	quality.add_item("MEDIUM — équilibre recommandé", 1)
	quality.add_item("HIGH — effets renforcés", 2)
	quality.select(clampi(int(_settings["quality"]), 0, 2))
	quality.item_selected.connect(func(index: int) -> void:
		_settings["quality"] = index
		_apply_settings()
		_save_settings()
	)
	column.add_child(quality)
	var invert := CheckBox.new()
	invert.text = "Inverser l’axe vertical de la caméra"
	invert.button_pressed = bool(_settings["invert_mouse_y"])
	invert.toggled.connect(func(value: bool) -> void:
		_settings["invert_mouse_y"] = value
		_apply_settings()
		_save_settings()
	)
	column.add_child(invert)
	_add_menu_button(column, "RETOUR", Callable(self, "_show_pause_menu") if return_to_pause else Callable(self, "_show_title_menu"))


func _start_new_game() -> void:
	_reset_scene()
	_game_started = true
	_save_game()
	_resume_game()


func _continue_game() -> void:
	if _load_game():
		_game_started = true
		_resume_game()
	else:
		_show_title_menu()


func _resume_game() -> void:
	get_tree().paused = false
	_menu_mode = ""
	_clear_frontend()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _confirm_restart() -> void:
	_reset_scene()
	_game_started = true
	_save_game()
	_resume_game()


func _quit_game() -> void:
	get_tree().quit()


func _apply_settings() -> void:
	var bus_index := AudioServer.get_bus_index("Master")
	if bus_index >= 0:
		var volume := float(_settings["master_volume"])
		AudioServer.set_bus_mute(bus_index, volume <= 0.001)
		if volume > 0.001:
			AudioServer.set_bus_volume_db(bus_index, linear_to_db(volume))
	if is_instance_valid(_player):
		_player.set("mouse_sensitivity", float(_settings["mouse_sensitivity"]))
		_player.set("invert_mouse_y", bool(_settings["invert_mouse_y"]))
	var quality := clampi(int(_settings["quality"]), 0, 2)
	if is_instance_valid(_environment_resource):
		_environment_resource.glow_enabled = quality >= 1
		_environment_resource.glow_intensity = 0.32 if quality == 1 else 0.55
		_environment_resource.glow_strength = 0.62 if quality == 1 else 0.72
	if is_instance_valid(_sun_light):
		_sun_light.light_energy = 1.0 if quality == 0 else (1.1 if quality == 1 else 1.2)


func _load_settings() -> void:
	var config := ConfigFile.new()
	if config.load(SETTINGS_PATH) == OK:
		_settings["master_volume"] = clampf(float(config.get_value("audio", "master_volume", 0.8)), 0.0, 1.0)
		_settings["mouse_sensitivity"] = clampf(float(config.get_value("input", "mouse_sensitivity", 0.0024)), 0.001, 0.005)
		_settings["invert_mouse_y"] = bool(config.get_value("input", "invert_mouse_y", false))
		_settings["quality"] = clampi(int(config.get_value("graphics", "quality", 1)), 0, 2)
	_apply_settings()


func _save_settings() -> void:
	var config := ConfigFile.new()
	config.set_value("audio", "master_volume", _settings["master_volume"])
	config.set_value("input", "mouse_sensitivity", _settings["mouse_sensitivity"])
	config.set_value("input", "invert_mouse_y", _settings["invert_mouse_y"])
	config.set_value("graphics", "quality", _settings["quality"])
	var result := config.save(SETTINGS_PATH)
	if result != OK:
		push_warning("Unable to save Property Shift settings: %s" % error_string(result))


func _save_game() -> void:
	if _device != null and str(_device.call("get_carried_property_label")) != "AUCUNE":
		_status_label.text = "Sauvegarde différée : décharge ou transfère d’abord la propriété portée."
		return
	var object_states: Array[Dictionary] = []
	for entry in _initial_objects:
		var body: RigidBody3D = entry["node"]
		if not is_instance_valid(body):
			continue
		object_states.append({
			"name": body.name,
			"position": _vector_to_array(body.position),
			"rotation": _vector_to_array(body.rotation),
			"linear_velocity": _vector_to_array(body.linear_velocity),
			"angular_velocity": _vector_to_array(body.angular_velocity),
			"property": int(body.get("property_type"))
		})
	var moving_states: Dictionary = {}
	for node_name in ["PressureDoor", "BounceLift", "GripGate", "FinalGate"]:
		var moving := get_node_or_null(NodePath(node_name)) as Node3D
		if is_instance_valid(moving):
			moving_states[node_name] = _vector_to_array(moving.position)
	if _challenge_index >= TOTAL_STAGES:
		moving_states["FinalGate"] = _vector_to_array(Vector3(0.0, 7.5, -10.6))
	var active_mechanisms: Dictionary = {}
	for mechanism in _mechanisms:
		if is_instance_valid(mechanism):
			active_mechanisms[mechanism.name] = bool(mechanism.call("is_active"))
	var camera_pivot := _player.get_node_or_null("CameraPivot") as Node3D
	var player_state := {
		"position": _vector_to_array(_player.global_position),
		"rotation": _vector_to_array(_player.rotation),
		"camera_rotation": _vector_to_array(camera_pivot.global_rotation) if is_instance_valid(camera_pivot) else [deg_to_rad(-3.0), 0.0, 0.0]
	}
	var payload := {
		"version": SAVE_VERSION,
		"player": player_state,
		"challenge_index": _challenge_index,
		"completed_mechanisms": _completed_mechanisms,
		"final_sequence": _final_sequence,
		"active_mechanisms": active_mechanisms,
		"objects": object_states,
		"moving_targets": moving_states
	}
	if not _write_save_transactionally(JSON.stringify(payload)):
		_status_label.text = "Échec de sauvegarde : écriture ou vérification impossible."
		return
	if _status_label != null:
		_status_label.text = "Progression sauvegardée localement."


func _has_save_file() -> bool:
	return _read_valid_save_payload(SAVE_PATH) != null or _read_valid_save_payload(SAVE_BACKUP_PATH) != null


func _read_valid_save_payload(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		return null
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return null
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	return parsed if _is_valid_save_payload(parsed) else null


func _write_save_transactionally(contents: String) -> bool:
	var temporary_file := FileAccess.open(SAVE_TEMP_PATH, FileAccess.WRITE)
	if temporary_file == null:
		return false
	temporary_file.store_string(contents)
	var write_error := temporary_file.get_error()
	temporary_file.close()
	if write_error != OK:
		if FileAccess.file_exists(SAVE_TEMP_PATH):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_TEMP_PATH))
		return false

	var primary_path := ProjectSettings.globalize_path(SAVE_PATH)
	var backup_path := ProjectSettings.globalize_path(SAVE_BACKUP_PATH)
	var temporary_path := ProjectSettings.globalize_path(SAVE_TEMP_PATH)
	var previous_primary_is_valid := _read_valid_save_payload(SAVE_PATH) != null
	if previous_primary_is_valid:
		if FileAccess.file_exists(SAVE_BACKUP_PATH):
			var remove_backup_error := DirAccess.remove_absolute(backup_path)
			if remove_backup_error != OK:
				DirAccess.remove_absolute(temporary_path)
				return false
		var backup_error := DirAccess.rename_absolute(primary_path, backup_path)
		if backup_error != OK:
			DirAccess.remove_absolute(temporary_path)
			return false
	elif FileAccess.file_exists(SAVE_PATH):
		# A malformed primary must not replace a potentially recoverable backup.
		var remove_primary_error := DirAccess.remove_absolute(primary_path)
		if remove_primary_error != OK:
			DirAccess.remove_absolute(temporary_path)
			return false

	var promote_error := DirAccess.rename_absolute(temporary_path, primary_path)
	if promote_error != OK:
		DirAccess.remove_absolute(temporary_path)
		if previous_primary_is_valid and FileAccess.file_exists(SAVE_BACKUP_PATH):
			DirAccess.rename_absolute(backup_path, primary_path)
		return false
	if _read_valid_save_payload(SAVE_PATH) == null:
		DirAccess.remove_absolute(primary_path)
		if previous_primary_is_valid and FileAccess.file_exists(SAVE_BACKUP_PATH):
			DirAccess.rename_absolute(backup_path, primary_path)
		return false
	return true


func _load_game() -> bool:
	var parsed: Variant = _read_valid_save_payload(SAVE_PATH)
	var recovered_from_backup := false
	if parsed == null:
		parsed = _read_valid_save_payload(SAVE_BACKUP_PATH)
		recovered_from_backup = parsed != null
	if parsed == null:
		push_warning("No valid Property Shift save or backup could be loaded.")
		return false
	var object_states: Array = parsed["objects"]
	var saved_completed: Dictionary = parsed["completed_mechanisms"]
	var saved_final: Dictionary = parsed["final_sequence"]
	var has_active_mechanism_snapshot: bool = parsed.has("active_mechanisms")
	var saved_active: Dictionary = parsed.get("active_mechanisms", {})
	_reset_scene()
	for state in object_states:
		if not state is Dictionary:
			continue
		var body := get_node_or_null(NodePath(str(state.get("name", "")))) as RigidBody3D
		if not is_instance_valid(body):
			continue
		body.freeze = true
		body.position = _array_to_vector(state.get("position", []), body.position)
		body.rotation = _array_to_vector(state.get("rotation", []), body.rotation)
		body.linear_velocity = _array_to_vector(state.get("linear_velocity", []), Vector3.ZERO)
		body.angular_velocity = _array_to_vector(state.get("angular_velocity", []), Vector3.ZERO)
		body.call("set_property", int(state.get("property", 0)))
		body.freeze = false
		body.sleeping = false
	var saved_player: Variant = parsed.get("player", {})
	if saved_player is Dictionary:
		_player.global_position = _array_to_vector(saved_player.get("position", []), _player_start_position)
		_player.rotation = _array_to_vector(saved_player.get("rotation", []), Vector3.ZERO)
		_player.velocity = Vector3.ZERO
		var camera_pivot := _player.get_node_or_null("CameraPivot") as Node3D
		if is_instance_valid(camera_pivot):
			camera_pivot.global_rotation = _array_to_vector(saved_player.get("camera_rotation", []), Vector3(deg_to_rad(-3.0), 0.0, 0.0))
	var moving_states: Variant = parsed.get("moving_targets", {})
	if moving_states is Dictionary:
		for node_name in moving_states.keys():
			var moving := get_node_or_null(NodePath(str(node_name))) as Node3D
			if is_instance_valid(moving):
				moving.position = _array_to_vector(moving_states[node_name], moving.position)
	_challenge_index = clampi(int(parsed.get("challenge_index", 0)), 0, TOTAL_STAGES)
	_completed_mechanisms = saved_completed
	_final_sequence = saved_final
	_update_mechanism_availability()
	# P5 snapshots active states explicitly. Older version-2 saves do not carry
	# this field and retain their historical moving-target restoration behavior.
	if has_active_mechanism_snapshot:
		for mechanism in _mechanisms:
			if is_instance_valid(mechanism):
				mechanism.call("restore_active_state", bool(saved_active.get(mechanism.name, false)))
	_objective_label.text = _get_stage_instruction()
	_update_challenge_progress()
	_status_label.text = "Sauvegarde restaurée depuis la copie de secours." if recovered_from_backup else "Sauvegarde restaurée. Les objets et la progression ont été rechargés."
	return true


func _is_valid_save_payload(payload: Variant) -> bool:
	if not payload is Dictionary:
		return false
	var version_value: Variant = payload.get("version", null)
	var stage_value: Variant = payload.get("challenge_index", null)
	if typeof(version_value) != TYPE_INT or int(version_value) != SAVE_VERSION:
		return false
	if typeof(stage_value) != TYPE_INT:
		return false
	var stage := int(stage_value)
	var objects: Variant = payload.get("objects", null)
	var completed: Variant = payload.get("completed_mechanisms", null)
	var final_state: Variant = payload.get("final_sequence", null)
	var player_state: Variant = payload.get("player", null)
	var moving: Variant = payload.get("moving_targets", null)
	var active_mechanisms: Variant = payload.get("active_mechanisms", {})
	if stage < 0 or stage > TOTAL_STAGES:
		return false
	if not objects is Array or objects.size() != _initial_objects.size():
		return false
	if not completed is Dictionary or not final_state is Dictionary:
		return false
	if not player_state is Dictionary or not moving is Dictionary or not active_mechanisms is Dictionary:
		return false
	if moving.size() != 4:
		return false
	for required_target in ["PressureDoor", "BounceLift", "GripGate", "FinalGate"]:
		if not moving.has(required_target):
			return false
	if payload.has("active_mechanisms") and active_mechanisms.size() != _mechanisms.size():
		return false
	if payload.has("active_mechanisms"):
		for mechanism in _mechanisms:
			if not active_mechanisms.has(mechanism.name):
				return false
	if not _is_bounded_vector_data(player_state.get("position", null), Vector3(-11.5, -1.0, -11.5), Vector3(11.5, 18.0, 11.5)):
		return false
	if not _is_bounded_vector_data(player_state.get("rotation", null), Vector3.ONE * -1000.0, Vector3.ONE * 1000.0):
		return false
	if not _is_bounded_vector_data(player_state.get("camera_rotation", null), Vector3(-1.0, -100000.0, -0.1), Vector3(0.5, 100000.0, 0.1)):
		return false
	var expected_names: Dictionary = {}
	for entry in _initial_objects:
		expected_names[str(entry["node"].name)] = true
	var seen: Dictionary = {}
	for state in objects:
		if not state is Dictionary:
			return false
		var object_name_value: Variant = state.get("name", null)
		if typeof(object_name_value) != TYPE_STRING:
			return false
		var object_name := str(object_name_value)
		if object_name.is_empty() or seen.has(object_name) or not expected_names.has(object_name):
			return false
		if not (get_node_or_null(NodePath(object_name)) is RigidBody3D):
			return false
		seen[object_name] = true
		if not _is_bounded_vector_data(state.get("position", null), Vector3(-15.0, -2.0, -15.0), Vector3(15.0, 30.0, 15.0)):
			return false
		if not _is_bounded_vector_data(state.get("rotation", null), Vector3.ONE * -10000.0, Vector3.ONE * 10000.0):
			return false
		if not _is_bounded_vector_data(state.get("linear_velocity", null), Vector3.ONE * -100.0, Vector3.ONE * 100.0):
			return false
		if not _is_bounded_vector_data(state.get("angular_velocity", null), Vector3.ONE * -100.0, Vector3.ONE * 100.0):
			return false
		var property_data: Variant = state.get("property", null)
		if typeof(property_data) != TYPE_INT:
			return false
		var property_value := int(property_data)
		if property_value < 0 or property_value > 3:
			return false
	for mechanism_name in completed.keys():
		if not [ "PressurePlate", "BounceTrigger", "GripStabilityZone" ].has(str(mechanism_name)):
			return false
		if typeof(completed[mechanism_name]) != TYPE_BOOL or not completed[mechanism_name]:
			return false
	for mechanism_name in final_state.keys():
		if not [ "PressurePlate", "BounceTrigger", "GripStabilityZone" ].has(str(mechanism_name)):
			return false
		if typeof(final_state[mechanism_name]) != TYPE_BOOL or not final_state[mechanism_name]:
			return false
	for target_name in moving.keys():
		if not [ "PressureDoor", "BounceLift", "GripGate", "FinalGate" ].has(str(target_name)):
			return false
		if not _is_bounded_vector_data(moving[target_name], Vector3(-20.0, -1.0, -20.0), Vector3(20.0, 15.0, 20.0)):
			return false
	for mechanism_name in active_mechanisms.keys():
		if not [ "PressurePlate", "BounceTrigger", "GripStabilityZone" ].has(str(mechanism_name)):
			return false
		if typeof(active_mechanisms[mechanism_name]) != TYPE_BOOL:
			return false

	# Cross-check progression against the mechanism history. These combinations
	# are the only states produced by the normal ten-stage progression flow.
	var expected_completed: Dictionary = {}
	if stage >= 5 and stage <= 8:
		expected_completed["PressurePlate"] = true
	if stage >= 7 and stage <= 8:
		expected_completed["BounceTrigger"] = true
	if completed.size() != expected_completed.size():
		return false
	for mechanism_name in expected_completed.keys():
		if not completed.has(mechanism_name):
			return false

	# The final sequence is populated only during stage 10's preparation
	# challenge (index 9), then must contain all three mechanisms at completion.
	if stage < 9 and not final_state.is_empty():
		return false
	# Stage 9 may briefly contain all three flags between the third activation
	# save and the immediately following transition to completed stage 10.
	if stage == TOTAL_STAGES and final_state.size() != 3:
		return false
	if stage == TOTAL_STAGES:
		for required_mechanism in [ "PressurePlate", "BounceTrigger", "GripStabilityZone" ]:
			if not final_state.has(required_mechanism):
				return false

	# A mechanism disabled by the current progression cannot legitimately be
	# active in a P5/P6 snapshot. Older v2 saves omit this optional snapshot.
	if payload.has("active_mechanisms") and stage < 9:
		for mechanism_name in active_mechanisms.keys():
			if not bool(active_mechanisms[mechanism_name]):
				continue
			var enabled_by_progress := false
			if stage >= 4 and mechanism_name == "PressurePlate":
				enabled_by_progress = true
			if stage >= 6 and stage <= 8 and mechanism_name == "BounceTrigger":
				enabled_by_progress = true
			if not enabled_by_progress:
				return false
	return seen.size() == _initial_objects.size()


func _is_valid_vector_data(value: Variant) -> bool:
	if not value is Array or value.size() != 3:
		return false
	for component in value:
		if typeof(component) != TYPE_INT and typeof(component) != TYPE_FLOAT:
			return false
		if not is_finite(float(component)):
			return false
	return true


func _is_bounded_vector_data(value: Variant, minimum: Vector3, maximum: Vector3) -> bool:
	if not _is_valid_vector_data(value):
		return false
	for axis in range(3):
		var component := float(value[axis])
		if component < minimum[axis] or component > maximum[axis]:
			return false
	return true


func _vector_to_array(value: Vector3) -> Array:
	return [value.x, value.y, value.z]


func _array_to_vector(value: Variant, fallback: Vector3) -> Vector3:
	if not value is Array or value.size() != 3:
		return fallback
	return Vector3(float(value[0]), float(value[1]), float(value[2]))
