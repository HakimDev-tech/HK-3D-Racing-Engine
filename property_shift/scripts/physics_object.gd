extends RigidBody3D

enum ShiftProperty { NONE, BOUNCE, GRIP, HEAVY }

const BASE_MASS := 1.0
const BASE_FRICTION := 0.65
const BASE_BOUNCE := 0.04

var property_type: int = ShiftProperty.NONE
var _base_color: Color = Color.WHITE
var _body_material: StandardMaterial3D
var _ring_material: StandardMaterial3D
var _core_material: StandardMaterial3D
var _ring: MeshInstance3D
var _core: MeshInstance3D
var _is_targeted := false
var _feedback_tween: Tween
var _flash_tween: Tween


func configure(object_name: String, tint: Color, initial_property: int) -> void:
	name = object_name
	_base_color = tint
	mass = BASE_MASS
	continuous_cd = true
	can_sleep = true
	add_to_group("shiftable")

	var collision := CollisionShape3D.new()
	var box_shape := BoxShape3D.new()
	box_shape.size = Vector3.ONE * 0.9
	collision.shape = box_shape
	add_child(collision)

	var body_mesh := MeshInstance3D.new()
	var box_mesh := BoxMesh.new()
	box_mesh.size = Vector3.ONE * 0.82
	body_mesh.mesh = box_mesh
	_body_material = StandardMaterial3D.new()
	_body_material.albedo_color = _base_color
	_body_material.roughness = 0.34
	_body_material.metallic = 0.32
	body_mesh.material_override = _body_material
	add_child(body_mesh)

	_ring = MeshInstance3D.new()
	var ring_mesh := TorusMesh.new()
	ring_mesh.inner_radius = 0.55
	ring_mesh.outer_radius = 0.63
	ring_mesh.ring_segments = 16
	ring_mesh.rings = 6
	_ring.mesh = ring_mesh
	_ring.position.y = -0.47
	_ring_material = StandardMaterial3D.new()
	_ring_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ring_material.emission_enabled = true
	_ring.material_override = _ring_material
	add_child(_ring)

	var label := Label3D.new()
	label.text = object_name.replace("Cube", "").replace("_", " ").to_upper()
	label.position = Vector3(0.0, 0.85, 0.0)
	label.font_size = 30
	label.pixel_size = 0.006
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.modulate = Color(0.82, 0.91, 1.0)
	add_child(label)

	_core = MeshInstance3D.new()
	var core_mesh := SphereMesh.new()
	core_mesh.radius = 0.105
	core_mesh.height = 0.21
	_core.mesh = core_mesh
	_core.position = Vector3(0.0, 0.52, 0.0)
	_core_material = StandardMaterial3D.new()
	_core_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_core_material.emission_enabled = true
	_core_material.emission_energy_multiplier = 1.35
	_core.material_override = _core_material
	add_child(_core)

	set_property(initial_property)


func _process(_delta: float) -> void:
	if not is_instance_valid(_ring):
		return
	var pulse := 1.0 + 0.045 * sin(float(Time.get_ticks_msec()) * 0.007) if _is_targeted else 1.0
	_ring.scale = Vector3.ONE * pulse


func set_targeted(value: bool) -> void:
	_is_targeted = value
	_update_visuals()


func set_property(next_property: int) -> void:
	if next_property < ShiftProperty.NONE or next_property > ShiftProperty.HEAVY:
		push_warning("Rejected invalid property value on %s." % name)
		return

	property_type = next_property
	var material := PhysicsMaterial.new()
	material.friction = BASE_FRICTION
	material.bounce = BASE_BOUNCE
	mass = BASE_MASS
	linear_damp = 0.08
	angular_damp = 0.12

	match property_type:
		ShiftProperty.BOUNCE:
			material.bounce = 0.92
			material.friction = 0.45
		ShiftProperty.GRIP:
			material.friction = 1.5
			linear_damp = 1.8
			angular_damp = 2.2
		ShiftProperty.HEAVY:
			mass = 8.0
			linear_damp = 0.04
			angular_damp = 0.08

	physics_material_override = material
	_update_visuals()


func reset_object(initial_property: int) -> void:
	if _feedback_tween and _feedback_tween.is_running():
		_feedback_tween.kill()
	if _flash_tween and _flash_tween.is_running():
		_flash_tween.kill()
	scale = Vector3.ONE
	_is_targeted = false
	set_property(initial_property)


func play_transfer_feedback() -> void:
	if not is_inside_tree():
		return
	if _feedback_tween and _feedback_tween.is_running():
		_feedback_tween.kill()
	scale = Vector3.ONE
	_feedback_tween = create_tween()
	_feedback_tween.tween_property(self, "scale", Vector3.ONE * 1.14, 0.10).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_feedback_tween.tween_property(self, "scale", Vector3.ONE, 0.18).set_trans(Tween.TRANS_CUBIC)


func play_absorb_feedback() -> void:
	play_transfer_feedback()
	if _flash_tween and _flash_tween.is_running():
		_flash_tween.kill()
	if is_instance_valid(_body_material):
		_body_material.emission_enabled = true
		_body_material.emission = Color(0.8, 0.95, 1.0)
		_body_material.emission_energy_multiplier = 1.8
		_flash_tween = create_tween()
		_flash_tween.tween_interval(0.18)
		_flash_tween.tween_callback(_update_visuals)


func get_property_label() -> String:
	match property_type:
		ShiftProperty.BOUNCE: return "REBON"
		ShiftProperty.GRIP: return "ADHÉRENCE"
		ShiftProperty.HEAVY: return "POIDS"
		_: return "NEUTRE"


func _update_visuals() -> void:
	if not is_instance_valid(_ring_material) or not is_instance_valid(_body_material):
		return

	var glow := Color(0.25, 0.75, 1.0)
	match property_type:
		ShiftProperty.BOUNCE: glow = Color(1.0, 0.57, 0.16)
		ShiftProperty.GRIP: glow = Color(0.22, 0.95, 0.58)
		ShiftProperty.HEAVY: glow = Color(0.72, 0.48, 1.0)

	_ring.visible = property_type != ShiftProperty.NONE or _is_targeted
	var ring_glow := Color(0.35, 0.9, 1.0) if _is_targeted else glow
	_ring_material.emission = ring_glow
	_ring_material.emission_energy_multiplier = 2.4 if property_type != ShiftProperty.NONE else (1.2 if _is_targeted else 0.0)
	_ring_material.albedo_color = ring_glow
	_body_material.emission_enabled = property_type != ShiftProperty.NONE or _is_targeted
	_body_material.emission = (Color(0.25, 0.8, 1.0) if _is_targeted else glow) * (0.42 if _is_targeted else 0.16)
	_core_material.albedo_color = glow
	_core_material.emission = glow
	_core_material.emission_energy_multiplier = 2.8 if property_type != ShiftProperty.NONE else 0.0
	_core.visible = property_type != ShiftProperty.NONE or _is_targeted
