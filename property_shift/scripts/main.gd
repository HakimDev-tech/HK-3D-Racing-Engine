extends Node3D

const PhysicsObjectScript = preload("res://scripts/physics_object.gd")
const PlayerScript = preload("res://scripts/player_controller.gd")
const DeviceScript = preload("res://scripts/property_device.gd")

var _status_label: Label
var _property_label: Label
var _challenge_label: Label
var _player: CharacterBody3D

func _ready() -> void:
	_configure_input()
	_build_lighting()
	_build_room()
	_build_player()
	_build_test_objects()
	_build_hud()
	_player.get_node("PropertyDevice").status_changed.connect(_on_status_changed)
	_player.get_node("PropertyDevice").property_changed.connect(_on_property_changed)
	_status_label.text = "Vise un objet coloré et clique pour absorber sa propriété."
	print("Property Shift P0 ready. Renderer: Compatibility.")

func _configure_input() -> void:
	_add_key_action("move_forward", KEY_W)
	_add_key_action("move_back", KEY_S)
	_add_key_action("move_left", KEY_A)
	_add_key_action("move_right", KEY_D)
	_add_key_action("jump", KEY_SPACE)
	_add_mouse_action("interact", MOUSE_BUTTON_LEFT)
	_add_mouse_action("cancel_transfer", MOUSE_BUTTON_RIGHT)

func _add_key_action(action_name: String, keycode: Key) -> void:
	if not InputMap.has_action(action_name):
		InputMap.add_action(action_name)
	var event := InputEventKey.new()
	event.physical_keycode = keycode
	InputMap.action_add_event(action_name, event)

func _add_mouse_action(action_name: String, button: MouseButton) -> void:
	if not InputMap.has_action(action_name):
		InputMap.add_action(action_name)
	var event := InputEventMouseButton.new()
	event.button_index = button
	InputMap.action_add_event(action_name, event)

func _build_lighting() -> void:
	var environment := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.055, 0.075, 0.11)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.52, 0.59, 0.72)
	env.ambient_light_energy = 0.65
	environment.environment = env
	add_child(environment)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52.0, -28.0, 0.0)
	sun.light_energy = 1.15
	sun.shadow_enabled = true
	add_child(sun)

func _build_room() -> void:
	_add_static_box("Floor", Vector3(0, -0.5, 0), Vector3(22, 1, 22), Color(0.16, 0.2, 0.28))
	_add_static_box("BackWall", Vector3(0, 3, -11), Vector3(22, 6, 0.5), Color(0.12, 0.17, 0.25))
	_add_static_box("LeftWall", Vector3(-11, 3, 0), Vector3(0.5, 6, 22), Color(0.12, 0.17, 0.25))
	_add_static_box("RightWall", Vector3(11, 3, 0), Vector3(0.5, 6, 22), Color(0.12, 0.17, 0.25))
	_add_static_box("RearPlatform", Vector3(-4, 1.0, -5), Vector3(4, 0.5, 2), Color(0.25, 0.36, 0.49))
	_add_static_box("HeavyPlate", Vector3(4, 0.12, -4), Vector3(2.2, 0.22, 2.2), Color(0.95, 0.67, 0.2))
	_add_static_box("GripRamp", Vector3(4, 1.0, 3.0), Vector3(3.2, 0.35, 5.0), Color(0.23, 0.55, 0.48), Vector3(-18, 0, 0))
	_add_static_box("BounceLanding", Vector3(-4, 2.4, 4.0), Vector3(3.5, 0.35, 3.0), Color(0.3, 0.43, 0.62))
	_add_static_box("GoalPlatform", Vector3(0, 3.5, -8.0), Vector3(3.0, 0.35, 1.5), Color(0.88, 0.35, 0.38))

func _build_player() -> void:
	_player = CharacterBody3D.new()
	_player.name = "Player"
	_player.position = Vector3(0, 1.1, 7)
	_player.set_script(PlayerScript)
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.38
	capsule.height = 1.7
	var collider := CollisionShape3D.new()
	collider.shape = capsule
	collider.position.y = 0.85
	_player.add_child(collider)

	var body_mesh := MeshInstance3D.new()
	var capsule_mesh := CapsuleMesh.new()
	capsule_mesh.radius = 0.38
	capsule_mesh.height = 1.7
	body_mesh.mesh = capsule_mesh
	body_mesh.position.y = 0.85
	var body_material := StandardMaterial3D.new()
	body_material.albedo_color = Color(0.2, 0.72, 0.95)
	body_material.roughness = 0.8
	body_mesh.material_override = body_material
	_player.add_child(body_mesh)

	var pivot := Node3D.new()
	pivot.name = "CameraPivot"
	pivot.position.y = 1.45
	_player.add_child(pivot)
	var spring := SpringArm3D.new()
	spring.name = "SpringArm3D"
	spring.spring_length = 4.5
	spring.margin = 0.2
	pivot.add_child(spring)
	var camera := Camera3D.new()
	camera.name = "Camera3D"
	camera.current = true
	camera.fov = 75.0
	spring.add_child(camera)

	var device := Node3D.new()
	device.name = "PropertyDevice"
	device.set_script(DeviceScript)
	_player.add_child(device)
	add_child(_player)

func _build_test_objects() -> void:
	_create_physics_object("BounceSource", Vector3(-3.5, 1.4, -1.0), Color(1.0, 0.66, 0.16), PhysicsObjectScript.PropertyType.BOUNCE)
	_create_physics_object("GripSource", Vector3(3.2, 1.4, -1.0), Color(0.2, 0.88, 0.58), PhysicsObjectScript.PropertyType.GRIP)
	_create_physics_object("HeavySource", Vector3(0.0, 1.4, 2.2), Color(0.68, 0.43, 0.95), PhysicsObjectScript.PropertyType.HEAVY)
	_create_physics_object("NeutralTarget", Vector3(0.0, 1.4, -3.7), Color(0.28, 0.68, 0.9), PhysicsObjectScript.PropertyType.NONE)

func _create_physics_object(object_name: String, location: Vector3, color: Color, initial_property: int) -> void:
	var item := RigidBody3D.new()
	item.name = object_name
	item.position = location
	item.set_script(PhysicsObjectScript)
	item.configure(object_name, color, initial_property)
	add_child(item)

func _add_static_box(object_name: String, location: Vector3, dimensions: Vector3, color: Color, rotation_degrees: Vector3 = Vector3.ZERO) -> void:
	var body := StaticBody3D.new()
	body.name = object_name
	body.position = location
	body.rotation_degrees = rotation_degrees
	var mesh_instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	mesh_instance.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = color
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
	panel.position = Vector2(18, 18)
	panel.custom_minimum_size = Vector2(370, 112)
	layer.add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 5)
	panel.add_child(column)

	var title := Label.new()
	title.text = "PROPERTY SHIFT  /  P0"
	title.add_theme_font_size_override("font_size", 19)
	column.add_child(title)
	_challenge_label = Label.new()
	_challenge_label.text = "DÉFI : expérimente les trois propriétés"
	column.add_child(_challenge_label)
	_property_label = Label.new()
	_property_label.text = "ÉNERGIE : aucune propriété"
	column.add_child(_property_label)
	_status_label = Label.new()
	_status_label.text = "Prêt."
	_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(_status_label)

	var crosshair := Label.new()
	crosshair.text = "+"
	crosshair.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	crosshair.position = Vector2(-8, -18)
	crosshair.add_theme_font_size_override("font_size", 28)
	layer.add_child(crosshair)

	var controls := Label.new()
	controls.text = "ZQSD/WASD : bouger   ESPACE : sauter   CLIC : absorber/transférer   CLIC DROIT : annuler   ÉCHAP : souris"
	controls.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	controls.position.y = -34
	controls.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	controls.add_theme_font_size_override("font_size", 13)
	layer.add_child(controls)

func _on_status_changed(message: String) -> void:
	_status_label.text = message

func _on_property_changed(property_name: String) -> void:
	_property_label.text = "ÉNERGIE : " + property_name
