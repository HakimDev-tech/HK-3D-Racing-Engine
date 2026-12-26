extends CharacterBody3D

signal reset_requested
signal pause_requested

@export var move_speed: float = 5.5
@export var acceleration: float = 22.0
@export var jump_velocity: float = 5.2
@export var mouse_sensitivity: float = 0.0024
@export var invert_mouse_y: bool = false
@export var object_push_strength: float = 5.0

@onready var _camera_pivot: Node3D = $CameraPivot
@onready var _camera: Camera3D = $CameraPivot/SpringArm3D/Camera3D
@onready var _device: Node3D = $PropertyDevice

var _gravity: float = 9.8


func _ready() -> void:
	_gravity = float(ProjectSettings.get_setting("physics/3d/default_gravity", 9.8))
	# The camera is a world-space rig: turning the character never turns the camera.
	_camera_pivot.top_level = true
	_camera_pivot.global_position = global_position + Vector3(0.0, 1.45, 0.0)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		# Never leave a hidden cursor trapped when Windows switches applications.
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN:
		# Menus pause the tree; only resume capture when gameplay is actually active.
		if is_inside_tree() and not get_tree().paused:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= _gravity * delta
	elif Input.is_action_just_pressed("jump"):
		velocity.y = jump_velocity

	var input_axis := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var local_direction := Vector3(input_axis.x, 0.0, input_axis.y)
	var direction := Basis(Vector3.UP, _camera_pivot.global_rotation.y) * local_direction
	direction.y = 0.0
	direction = direction.normalized()

	if direction.length_squared() > 0.001:
		velocity.x = move_toward(velocity.x, direction.x * move_speed, acceleration * delta)
		velocity.z = move_toward(velocity.z, direction.z * move_speed, acceleration * delta)
		var target_angle := atan2(-direction.x, -direction.z)
		rotation.y = lerp_angle(rotation.y, target_angle, minf(1.0, delta * 10.0))
	else:
		velocity.x = move_toward(velocity.x, 0.0, acceleration * delta)
		velocity.z = move_toward(velocity.z, 0.0, acceleration * delta)

	var intended_speed := Vector2(velocity.x, velocity.z).length()
	move_and_slide()
	_push_experimental_objects(delta, intended_speed)
	_camera_pivot.global_position = global_position + Vector3(0.0, 1.45, 0.0)

	# Keyboard-only interaction: X absorbs/transfers, Z discards the carried property.
	if Input.is_action_just_pressed("interact"):
		_device.call("interact", _camera, self)
	if Input.is_action_just_pressed("cancel_transfer"):
		_device.call("cancel_transfer")


func _push_experimental_objects(delta: float, intended_speed: float) -> void:
	for index in range(get_slide_collision_count()):
		var collision := get_slide_collision(index)
		var body := collision.get_collider() as RigidBody3D
		if not is_instance_valid(body) or not body.is_in_group("shiftable"):
			continue
		var push_direction := -collision.get_normal()
		push_direction.y = 0.0
		if push_direction.length_squared() < 0.01:
			continue
		push_direction = push_direction.normalized()
		if intended_speed < 0.25:
			continue
		var impulse_strength := object_push_strength * delta * minf(intended_speed, move_speed)
		body.apply_central_impulse(push_direction * impulse_strength)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_camera_pivot.rotation.y -= event.relative.x * mouse_sensitivity
		_camera_pivot.rotation.x += event.relative.y * mouse_sensitivity * (1.0 if invert_mouse_y else -1.0)
		_camera_pivot.rotation.x = clampf(_camera_pivot.rotation.x, deg_to_rad(-55.0), deg_to_rad(18.0))
		return

	if event is InputEventMouseButton and event.pressed and Input.mouse_mode == Input.MOUSE_MODE_VISIBLE:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		get_viewport().set_input_as_handled()
		return

	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
				Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
				pause_requested.emit()
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_R:
			reset_requested.emit()
			get_viewport().set_input_as_handled()
