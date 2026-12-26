extends Node3D

const PLAYER_SCRIPT = preload("res://scripts/player_controller.gd")
const OBJECT_SCRIPT = preload("res://scripts/physics_object.gd")
const DEVICE_SCRIPT = preload("res://scripts/property_device.gd")

var _player: CharacterBody3D
var _device: Node3D
var _status_label: Label
var _property_label: Label
var _objective_label: Label
var _target_label: Label
var _initial_objects: Array[Dictionary] = []
var _player_start_position := Vector3(0.0, 0.12, 6.0)


func _ready() -> void:
	_configure_input()
	_build_environment()
	_build_room()
	_build_player()
	_build_test_objects()
	_build_hud()

	_device = _player.get_node("PropertyDevice")
	_device.connect("status_changed", Callable(self, "_on_status_changed"))
	_device.connect("property_changed", Callable(self, "_on_property_changed"))
	_device.connect("transfer_completed", Callable(self, "_on_transfer_completed"))
	_device.connect("target_changed", Callable(self, "_on_target_changed"))
	_player.connect("reset_requested", Callable(self, "_reset_scene"))

	_status_label.text = "Place le réticule sur un cube lumineux."
	print("Property Shift prototype initialized. Renderer: Compatibility.")


func _configure_input() -> void:
	_add_key_action("move_forward", KEY_W)
	_add_key_action("move_back", KEY_S)
	_add_key_action("move_left", KEY_A)
	_add_key_action("move_right", KEY_D)
	_add_key_action("jump", KEY_SPACE)


func _add_key_action(action_name: String, keycode: Key) -> void:
	if not InputMap.has_action(action_name):
		InputMap.add_action(action_name)
	if InputMap.action_get_events(action_name).is_empty():
		var event := InputEventKey.new()
		event.physical_keycode = keycode
		InputMap.action_add_event(action_name, event)


func _build_environment() -> void:
	var world := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.035, 0.055, 0.085)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.48, 0.58, 0.74)
	environment.ambient_light_energy = 0.7
	world.environment = environment
	add_child(world)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48.0, -28.0, 0.0)
	sun.light_energy = 1.15
	sun.shadow_enabled = false
	add_child(sun)


func _build_room() -> void:
	_add_static_box("ArenaFloor", Vector3(0.0, -0.5, 0.0), Vector3(24.0, 1.0, 24.0), Color(0.105, 0.14, 0.2))
	_add_static_box("BackWall", Vector3(0.0, 3.0, -12.0), Vector3(24.0, 6.0, 0.5), Color(0.075, 0.11, 0.17))
	_add_static_box("LeftWall", Vector3(-12.0, 3.0, 0.0), Vector3(0.5, 6.0, 24.0), Color(0.075, 0.11, 0.17))
	_add_static_box("RightWall", Vector3(12.0, 3.0, 0.0), Vector3(0.5, 6.0, 24.0), Color(0.075, 0.11, 0.17))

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
	body_material.roughness = 0.65
	body_mesh.material_override = body_material
	_player.add_child(body_mesh)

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


func _create_physics_object(object_name: String, location: Vector3, tint: Color, initial_property: int) -> void:
	var body := RigidBody3D.new()
	body.set_script(OBJECT_SCRIPT)
	body.call("configure", object_name, tint, initial_property)
	body.position = location
	add_child(body)
	_initial_objects.append({
		"node": body,
		"position": location,
		"property": initial_property
	})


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


func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)

	var panel := PanelContainer.new()
	panel.position = Vector2(18.0, 18.0)
	panel.custom_minimum_size = Vector2(390.0, 142.0)
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.025, 0.045, 0.075, 0.92)
	panel_style.border_color = Color(0.16, 0.35, 0.49, 0.9)
	panel_style.set_border_width_all(1)
	panel_style.set_corner_radius_all(8)
	panel_style.content_margin_left = 14.0
	panel_style.content_margin_right = 14.0
	panel_style.content_margin_top = 10.0
	panel_style.content_margin_bottom = 10.0
	panel.add_theme_stylebox_override("panel", panel_style)
	layer.add_child(panel)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 5)
	panel.add_child(column)

	var title := Label.new()
	title.text = "PROPERTY SHIFT"
	title.add_theme_font_size_override("font_size", 21)
	title.add_theme_color_override("font_color", Color(0.45, 0.83, 1.0))
	column.add_child(title)

	_objective_label = Label.new()
	_objective_label.text = "OBJECTIF  /  Transfère une propriété vers le cube bleu."
	_objective_label.add_theme_font_size_override("font_size", 13)
	column.add_child(_objective_label)

	_property_label = Label.new()
	_property_label.text = "ÉNERGIE  /  AUCUNE"
	_property_label.add_theme_font_size_override("font_size", 14)
	_property_label.add_theme_color_override("font_color", Color(0.65, 0.85, 1.0))
	column.add_child(_property_label)

	_status_label = Label.new()
	_status_label.text = "Initialisation..."
	_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status_label.add_theme_font_size_override("font_size", 13)
	column.add_child(_status_label)

	var crosshair := Label.new()
	crosshair.text = "+"
	crosshair.add_theme_font_size_override("font_size", 30)
	crosshair.add_theme_color_override("font_color", Color(0.88, 0.96, 1.0))
	crosshair.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	crosshair.position = Vector2(-7.0, -22.0)
	layer.add_child(crosshair)

	_target_label = Label.new()
	_target_label.text = "Place le réticule sur un cube."
	_target_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_target_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_target_label.position = Vector2(-230.0, 24.0)
	_target_label.size = Vector2(460.0, 30.0)
	_target_label.add_theme_font_size_override("font_size", 15)
	_target_label.add_theme_color_override("font_color", Color(0.55, 0.9, 1.0))
	layer.add_child(_target_label)

	var controls := Label.new()
	controls.text = "ZQSD : déplacer   •   SOURIS : regarder   •   ESPACE : sauter   •   CLIC G : absorber / transférer   •   CLIC D : décharger   •   R : reset   •   ÉCHAP : souris"
	controls.position = Vector2(18.0, 680.0)
	controls.size = Vector2(1240.0, 28.0)
	controls.add_theme_font_size_override("font_size", 12)
	controls.add_theme_color_override("font_color", Color(0.72, 0.8, 0.9))
	layer.add_child(controls)


func _on_status_changed(message: String) -> void:
	_status_label.text = message


func _on_property_changed(property_label: String) -> void:
	_property_label.text = "ÉNERGIE  /  " + property_label


func _on_target_changed(_target_name: String, prompt: String, is_valid: bool) -> void:
	_target_label.text = prompt
	_target_label.add_theme_color_override("font_color", Color(0.45, 1.0, 0.68) if is_valid else Color(0.8, 0.86, 0.94))


func _on_transfer_completed(target: Node, property_label: String) -> void:
	if target.name == "TargetCube":
		_objective_label.text = "OBJECTIF  /  Réussi ! Essaie maintenant les autres propriétés."
	else:
		_objective_label.text = "OBJECTIF  /  Transfert effectué. Expérimente librement."
	print("Transferred ", property_label, " to ", target.name)


func _reset_scene() -> void:
	if _device != null:
		_device.call("reset_device")

	for entry in _initial_objects:
		var body: RigidBody3D = entry["node"]
		body.freeze = true
		body.global_position = entry["position"]
		body.global_rotation = Vector3.ZERO
		body.linear_velocity = Vector3.ZERO
		body.angular_velocity = Vector3.ZERO
		body.call("set_property", entry["property"])
		body.freeze = false
		body.sleeping = false

	_player.global_position = _player_start_position
	_player.velocity = Vector3.ZERO
	_player.rotation = Vector3.ZERO
	_objective_label.text = "OBJECTIF  /  Transfère une propriété vers le cube bleu."
	_status_label.text = "Salle réinitialisée."
