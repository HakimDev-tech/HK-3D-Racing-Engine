extends Area3D

signal activated(mechanism_name: String, feedback: String)
signal deactivated(mechanism_name: String)

enum Mode { PRESSURE, BOUNCE, GRIP_ZONE }

@export var mode: Mode = Mode.PRESSURE
@export var required_property: int = 3
@export var minimum_mass: float = 5.0
@export var minimum_bounce_speed: float = 1.0
@export var stable_speed: float = 1.1
@export var stable_duration: float = 0.75
@export var bounce_impulse: float = 7.5
@export var target_path: NodePath
@export var target_active_position := Vector3.ZERO
@export var target_inactive_position := Vector3.ZERO
@export var timed_duration: float = 0.0

var _occupants: Dictionary = {}
var _stable_time: float = 0.0
var _is_active := false
var _is_enabled := true
var _target: Node3D
var _target_home := Vector3.ZERO
var _target_tween: Tween
var _timer: Timer


func _ready() -> void:
	collision_layer = 0
	collision_mask = 1
	monitoring = _is_enabled
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	if not target_path.is_empty():
		_target = get_node_or_null(target_path) as Node3D
		if is_instance_valid(_target):
			_target_home = _target.position
			if target_inactive_position == Vector3.ZERO:
				target_inactive_position = _target_home
	if timed_duration > 0.0:
		_timer = Timer.new()
		_timer.one_shot = true
		_timer.timeout.connect(_on_timer_timeout)
		add_child(_timer)


func _physics_process(delta: float) -> void:
	if not _is_enabled:
		return
	if mode == Mode.PRESSURE:
		var pressed := false
		for id in _occupants.keys():
			var pressure_body := instance_from_id(int(id)) as RigidBody3D
			if is_instance_valid(pressure_body) and _body_has_required_property(pressure_body) and pressure_body.mass >= minimum_mass:
				pressed = true
				break
		if pressed:
			_activate("PRESSION VALIDÉE : masse suffisante.")
		elif _is_active and timed_duration <= 0.0:
			_deactivate()
		return
	if mode == Mode.GRIP_ZONE:
		var qualifying_body := false
		var stable_body := false
		for id in _occupants.keys():
			var grip_body := instance_from_id(int(id)) as RigidBody3D
			if not is_instance_valid(grip_body):
				_occupants.erase(id)
				continue
			if _body_has_required_property(grip_body):
				qualifying_body = true
				if grip_body.linear_velocity.length() <= stable_speed:
					stable_body = true
		if _is_active and not qualifying_body:
			_deactivate()
		elif not _is_active and stable_body:
			_stable_time += delta
			if _stable_time >= stable_duration:
				_activate("ADHÉRENCE stabilisée : surface maîtrisée.")
		elif not stable_body:
			_stable_time = 0.0
		return
	if _is_active:
		return
	if mode == Mode.BOUNCE:
		for id in _occupants.keys():
			var bounce_body := instance_from_id(int(id)) as RigidBody3D
			if not is_instance_valid(bounce_body):
				_occupants.erase(id)
				continue
			if _body_has_required_property(bounce_body) and absf(bounce_body.linear_velocity.y) >= minimum_bounce_speed:
				bounce_body.linear_velocity.y = maxf(bounce_body.linear_velocity.y, bounce_impulse)
				_activate("IMPULSION VALIDÉE : rebond détecté.")
				return

func _on_body_entered(body: Node3D) -> void:
	if not _is_enabled:
		return
	if not body is RigidBody3D or not body.is_in_group("shiftable"):
		return
	_occupants[body.get_instance_id()] = true
	match mode:
		Mode.PRESSURE:
			if _body_has_required_property(body) and body.mass >= minimum_mass:
				_activate("PRESSION VALIDÉE : masse suffisante.")
		Mode.BOUNCE:
			if _body_has_required_property(body):
				var rigid := body as RigidBody3D
				if absf(rigid.linear_velocity.y) >= minimum_bounce_speed:
					rigid.linear_velocity.y = maxf(rigid.linear_velocity.y, bounce_impulse)
					_activate("IMPULSION VALIDÉE : rebond détecté.")


func _on_body_exited(body: Node3D) -> void:
	_occupants.erase(body.get_instance_id())
	if mode == Mode.PRESSURE and _is_active and timed_duration <= 0.0:
		var still_pressed := false
		for id in _occupants.keys():
			var other := instance_from_id(int(id)) as RigidBody3D
			if is_instance_valid(other) and _body_has_required_property(other) and other.mass >= minimum_mass:
				still_pressed = true
				break
		if not still_pressed:
			_deactivate()
	elif mode == Mode.GRIP_ZONE and _is_active:
		var stable_body_present := false
		for id in _occupants.keys():
			var other := instance_from_id(int(id)) as RigidBody3D
			if is_instance_valid(other) and _body_has_required_property(other):
				stable_body_present = true
				break
		if not stable_body_present:
			_deactivate()


func _body_has_required_property(body: RigidBody3D) -> bool:
	return is_instance_valid(body) and int(body.get("property_type")) == required_property


func _activate(feedback: String) -> void:
	if not _is_enabled or _is_active:
		return
	_is_active = true
	_stable_time = 0.0
	_move_target(true)
	activated.emit(name, feedback)
	if _timer != null:
		_timer.start(timed_duration)


func _deactivate() -> void:
	if not _is_active:
		return
	_is_active = false
	_stable_time = 0.0
	_move_target(false)
	deactivated.emit(name)


func _move_target(active: bool) -> void:
	if not is_instance_valid(_target):
		return
	if _target_tween and _target_tween.is_running():
		_target_tween.kill()
	var destination := target_active_position if active else target_inactive_position
	_target_tween = create_tween()
	_target_tween.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_target_tween.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	_target_tween.tween_property(_target, "position", destination, 0.45)


func _on_timer_timeout() -> void:
	_deactivate()


func set_enabled(enabled: bool) -> void:
	_is_enabled = enabled
	monitoring = enabled
	if not enabled:
		reset_mechanism()
	else:
		call_deferred("_refresh_overlaps")


func _refresh_overlaps() -> void:
	if not _is_enabled or not is_inside_tree():
		return
	for body in get_overlapping_bodies():
		_on_body_entered(body)


func is_active() -> bool:
	return _is_active


func restore_active_state(active: bool) -> void:
	# Restore a canonical endpoint, not an in-flight tween position captured
	# halfway through an animation when the player saved the game.
	if active and not _is_enabled:
		return
	if _timer != null:
		_timer.stop()
	if _target_tween and _target_tween.is_running():
		_target_tween.kill()
	_is_active = active
	_stable_time = 0.0
	if is_instance_valid(_target):
		_target.position = target_active_position if active else target_inactive_position
	if active and _timer != null and timed_duration > 0.0:
		_timer.start(timed_duration)
	if _is_enabled:
		call_deferred("_refresh_overlaps")


func reset_mechanism() -> void:
	if _timer != null:
		_timer.stop()
	if _target_tween and _target_tween.is_running():
		_target_tween.kill()
	_is_active = false
	_stable_time = 0.0
	_occupants.clear()
	if is_instance_valid(_target):
		_target.position = target_inactive_position
