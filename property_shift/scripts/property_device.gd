extends Node3D

signal status_changed(message: String)
signal property_changed(property_label: String)
signal transfer_completed(source: Node, target: Node, property_label: String)
signal target_changed(target_name: String, prompt: String, is_valid: bool)

const MAX_DISTANCE: float = 16.0
const PROPERTY_NONE: int = 0

var _carried_property: int = PROPERTY_NONE
var _source_instance_id: int = 0
var _beam_instance: MeshInstance3D
var _beam_mesh: ImmediateMesh
var _beam_material: StandardMaterial3D
var _endpoint: MeshInstance3D
var _endpoint_material: StandardMaterial3D
var _last_target_id: int = 0
var _last_prompt: String = ""
var _highlighted_target: Node


func _ready() -> void:
	_beam_mesh = ImmediateMesh.new()
	_beam_instance = MeshInstance3D.new()
	_beam_instance.mesh = _beam_mesh
	_beam_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_beam_instance)

	_beam_material = StandardMaterial3D.new()
	_beam_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_beam_material.albedo_color = Color(0.25, 0.8, 1.0)
	_beam_material.emission_enabled = true
	_beam_material.emission = Color(0.18, 0.7, 1.0)
	_beam_material.emission_energy_multiplier = 1.6

	_endpoint = MeshInstance3D.new()
	var endpoint_mesh := SphereMesh.new()
	endpoint_mesh.radius = 0.09
	endpoint_mesh.height = 0.18
	_endpoint.mesh = endpoint_mesh
	_endpoint_material = StandardMaterial3D.new()
	_endpoint_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_endpoint_material.emission_enabled = true
	_endpoint_material.emission_energy_multiplier = 2.0
	_endpoint.material_override = _endpoint_material
	add_child(_endpoint)


func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null or _beam_mesh == null:
		return

	var player := get_parent() as Node3D
	var ray := _cast_ray(camera, player)
	_update_target_feedback(ray)

	var viewport_center := get_viewport().get_visible_rect().size * 0.5
	var origin := camera.project_ray_origin(viewport_center)
	var endpoint_position: Vector3 = ray["position"] if not ray.is_empty() else origin + camera.project_ray_normal(viewport_center) * MAX_DISTANCE

	var beam_color := _get_beam_color()
	_beam_material.emission = beam_color
	_beam_material.albedo_color = beam_color
	_endpoint_material.emission = beam_color
	_endpoint_material.albedo_color = beam_color
	_beam_mesh.clear_surfaces()
	_beam_mesh.surface_begin(Mesh.PRIMITIVE_LINES, _beam_material)
	_beam_mesh.surface_add_vertex(_beam_instance.to_local(origin))
	_beam_mesh.surface_add_vertex(_beam_instance.to_local(endpoint_position))
	_beam_mesh.surface_end()

	var aiming_active := Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	_beam_instance.visible = aiming_active
	_endpoint.visible = aiming_active and not ray.is_empty()
	_endpoint.global_position = endpoint_position


func _update_target_feedback(hit: Dictionary) -> void:
	var target: Node = hit.get("collider") as Node if not hit.is_empty() else null
	if target == null or not target is RigidBody3D or not target.is_in_group("shiftable"):
		target = null

	var target_id := target.get_instance_id() if target != null else 0
	var prompt := ""
	var target_name := ""
	var is_valid := false

	if target != null:
		target_name = target.name
		var target_property := int(target.get("property_type"))
		if _carried_property == PROPERTY_NONE:
			if target_property == PROPERTY_NONE:
				prompt = "Objet neutre — vise un cube avec une propriété."
			else:
				prompt = "Cible : " + _property_to_label(target_property) + "  |  X : ABSORBER"
				is_valid = true
		elif target_id == _source_instance_id:
			prompt = "Source absorbée — vise un autre cube."
		else:
			prompt = "Cible : " + target_name + "  |  X : TRANSFÉRER " + _property_to_label(_carried_property)
			is_valid = true
	else:
		prompt = "Place le réticule au centre sur un cube."

	if _highlighted_target != target:
		if is_instance_valid(_highlighted_target):
			_highlighted_target.call("set_targeted", false)
		_highlighted_target = target
		if is_instance_valid(_highlighted_target):
			_highlighted_target.call("set_targeted", true)

	if target_id != _last_target_id or prompt != _last_prompt:
		_last_target_id = target_id
		_last_prompt = prompt
		target_changed.emit(target_name, prompt, is_valid)


func interact(camera: Camera3D, player: Node3D) -> void:
	var hit := _cast_ray(camera, player)
	if hit.is_empty():
		status_changed.emit("Aucune cible. Place le réticule sur un cube.")
		return

	var target := hit.get("collider") as Node
	if target == null or not target is RigidBody3D or not target.is_in_group("shiftable"):
		status_changed.emit("Cette surface ne peut pas recevoir de propriété.")
		return

	var target_id := target.get_instance_id()
	if _carried_property == PROPERTY_NONE:
		var target_property := int(target.get("property_type"))
		if target_property == PROPERTY_NONE:
			status_changed.emit("Objet neutre : choisis un cube portant une propriété.")
			return

		_carried_property = target_property
		_source_instance_id = target_id
		target.call("set_property", PROPERTY_NONE)
		var label := _property_to_label(_carried_property)
		property_changed.emit(label)
		status_changed.emit(label + " absorbé. Vise un autre cube et appuie sur X.")
		return

	if target_id == _source_instance_id:
		status_changed.emit("Vise un autre objet pour transférer cette propriété.")
		return

	var transferred_label := _property_to_label(_carried_property)
	var source := instance_from_id(_source_instance_id) as Node
	target.call("set_property", _carried_property)
	_carried_property = PROPERTY_NONE
	_source_instance_id = 0
	property_changed.emit("AUCUNE")
	status_changed.emit(transferred_label + " transféré vers " + target.name + ".")
	if is_instance_valid(source):
		transfer_completed.emit(source, target, transferred_label)


func cancel_transfer() -> void:
	if _carried_property == PROPERTY_NONE:
		status_changed.emit("Aucune propriété transportée.")
		return

	var discarded_label := _property_to_label(_carried_property)
	_carried_property = PROPERTY_NONE
	_source_instance_id = 0
	property_changed.emit("AUCUNE")
	status_changed.emit(discarded_label + " déchargé. La source reste neutre.")


func reset_device() -> void:
	_carried_property = PROPERTY_NONE
	_source_instance_id = 0
	property_changed.emit("AUCUNE")


func _cast_ray(camera: Camera3D, player: Node3D) -> Dictionary:
	if camera == null:
		return {}

	var viewport_center := get_viewport().get_visible_rect().size * 0.5
	var ray_origin := camera.project_ray_origin(viewport_center)
	var ray_direction := camera.project_ray_normal(viewport_center)
	var query := PhysicsRayQueryParameters3D.create(ray_origin, ray_origin + ray_direction * MAX_DISTANCE)
	query.collision_mask = 1
	query.collide_with_areas = false
	var collision_player := player as CollisionObject3D
	if collision_player != null:
		query.exclude = [collision_player.get_rid()]
	return camera.get_world_3d().direct_space_state.intersect_ray(query)


func _property_to_label(property_value: int) -> String:
	match property_value:
		1:
			return "REBON"
		2:
			return "ADHÉRENCE"
		3:
			return "POIDS"
		_:
			return "AUCUNE"


func _get_beam_color() -> Color:
	match _carried_property:
		1:
			return Color(1.0, 0.58, 0.18)
		2:
			return Color(0.22, 0.95, 0.58)
		3:
			return Color(0.72, 0.48, 1.0)
		_:
			return Color(0.25, 0.8, 1.0)
