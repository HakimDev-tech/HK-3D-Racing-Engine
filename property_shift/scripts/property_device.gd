extends Node3D

signal status_changed(message: String)
signal property_changed(property_label: String)
signal transfer_completed(source: Node, target: Node, property_label: String)
signal target_changed(target_name: String, prompt: String, is_valid: bool)

const MAX_DISTANCE := 16.0
const PROPERTY_NONE := 0
const VALID_COLOR := Color(0.25, 1.0, 0.62)
const INVALID_COLOR := Color(1.0, 0.42, 0.32)
const IDLE_COLOR := Color(0.25, 0.8, 1.0)

var _carried_property := PROPERTY_NONE
var _source_instance_id := 0
var _beam_instance: MeshInstance3D
var _beam_mesh: ImmediateMesh
var _beam_material: StandardMaterial3D
var _endpoint: MeshInstance3D
var _endpoint_material: StandardMaterial3D
var _last_target_id := 0
var _last_prompt := ""
var _highlighted_target: Node3D
var _last_target_valid := false


func _ready() -> void:
	_beam_mesh = ImmediateMesh.new()
	_beam_instance = MeshInstance3D.new()
	_beam_instance.mesh = _beam_mesh
	_beam_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_beam_instance)
	_beam_material = StandardMaterial3D.new()
	_beam_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_beam_material.emission_enabled = true
	_beam_material.emission_energy_multiplier = 1.45
	_beam_instance.material_override = _beam_material

	_endpoint = MeshInstance3D.new()
	var endpoint_mesh := SphereMesh.new()
	endpoint_mesh.radius = 0.075
	endpoint_mesh.height = 0.15
	_endpoint.mesh = endpoint_mesh
	_endpoint_material = StandardMaterial3D.new()
	_endpoint_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_endpoint_material.emission_enabled = true
	_endpoint_material.emission_energy_multiplier = 2.0
	_endpoint.material_override = _endpoint_material
	add_child(_endpoint)


func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		_set_highlight(null)
		_beam_instance.visible = false
		_endpoint.visible = false
		return

	var player := get_parent() as Node3D
	var hit := _cast_ray(camera, player)
	_update_target_feedback(hit)
	var center := get_viewport().get_visible_rect().size * 0.5
	var origin := camera.project_ray_origin(center)
	var end_position: Vector3 = hit.position if not hit.is_empty() else origin + camera.project_ray_normal(center) * MAX_DISTANCE

	var beam_color := _get_beam_color()
	if not hit.is_empty() and not _is_shiftable(hit.get("collider")):
		beam_color = INVALID_COLOR
	elif _last_target_valid:
		beam_color = VALID_COLOR
	_beam_material.albedo_color = beam_color
	_beam_material.emission = beam_color
	_endpoint_material.albedo_color = beam_color
	_endpoint_material.emission = beam_color

	_beam_mesh.clear_surfaces()
	_beam_mesh.surface_begin(Mesh.PRIMITIVE_LINES, _beam_material)
	_beam_mesh.surface_add_vertex(_beam_instance.to_local(origin))
	_beam_mesh.surface_add_vertex(_beam_instance.to_local(end_position))
	_beam_mesh.surface_end()
	var aiming := Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	_beam_instance.visible = aiming
	_endpoint.visible = aiming and not hit.is_empty()
	if _endpoint.visible:
		_endpoint.global_position = end_position


func interact(camera: Camera3D, player: Node3D) -> void:
	if not is_instance_valid(camera) or not is_instance_valid(player):
		status_changed.emit("Appareil indisponible : réessaie.")
		return
	var hit := _cast_ray(camera, player)
	if hit.is_empty():
		status_changed.emit("Aucune cible dans le réticule ou hors de portée.")
		return
	var target := hit.get("collider") as Node
	if not _is_shiftable(target):
		status_changed.emit("Obstacle détecté : cette surface ne peut pas recevoir de propriété.")
		return

	var target_id := target.get_instance_id()
	var target_property := int(target.get("property_type"))
	if _carried_property == PROPERTY_NONE:
		if target_property == PROPERTY_NONE:
			status_changed.emit("Objet neutre : vise un objet portant REBON, ADHÉRENCE ou POIDS.")
			return
		_carried_property = target_property
		_source_instance_id = target_id
		target.call("set_property", PROPERTY_NONE)
		if target.has_method("play_transfer_feedback"):
			target.call("play_transfer_feedback")
		property_changed.emit(_property_to_label(_carried_property))
		status_changed.emit("%s absorbé depuis %s. Vise une autre cible." % [_property_to_label(_carried_property), target.name])
		return

	if target_id == _source_instance_id:
		status_changed.emit("Cette cible est la source neutralisée. Choisis un autre objet.")
		return
	var source := instance_from_id(_source_instance_id) as Node
	if not is_instance_valid(source):
		_clear_carried_state()
		property_changed.emit("AUCUNE")
		status_changed.emit("La source n'existe plus. L'énergie transportée a été réinitialisée.")
		return

	var transferred_label := _property_to_label(_carried_property)
	target.call("set_property", _carried_property)
	if target.has_method("play_transfer_feedback"):
		target.call("play_transfer_feedback")
	_clear_carried_state()
	property_changed.emit("AUCUNE")
	status_changed.emit("%s transféré vers %s. Propriété précédente remplacée." % [transferred_label, target.name])
	transfer_completed.emit(source, target, transferred_label)


func cancel_transfer() -> void:
	if _carried_property == PROPERTY_NONE:
		status_changed.emit("Aucune propriété à décharger.")
		return
	var label := _property_to_label(_carried_property)
	_clear_carried_state()
	property_changed.emit("AUCUNE")
	status_changed.emit("%s déchargé. La source reste neutre." % label)


func reset_device() -> void:
	_clear_carried_state()
	_set_highlight(null)
	_last_target_id = 0
	_last_prompt = ""
	_last_target_valid = false
	property_changed.emit("AUCUNE")
	status_changed.emit("Appareil réinitialisé.")


func get_carried_property_label() -> String:
	return _property_to_label(_carried_property)


func _clear_carried_state() -> void:
	_carried_property = PROPERTY_NONE
	_source_instance_id = 0


func _cast_ray(camera: Camera3D, player: Node3D) -> Dictionary:
	var center := get_viewport().get_visible_rect().size * 0.5
	var origin := camera.project_ray_origin(center)
	var direction := camera.project_ray_normal(center)
	var query := PhysicsRayQueryParameters3D.create(origin, origin + direction * MAX_DISTANCE)
	query.collision_mask = 1
	query.collide_with_areas = false
	if player is CollisionObject3D:
		query.exclude = [player.get_rid()]
	return camera.get_world_3d().direct_space_state.intersect_ray(query)


func _is_shiftable(candidate: Variant) -> bool:
	return candidate is RigidBody3D and is_instance_valid(candidate) and candidate.is_in_group("shiftable") and candidate.has_method("set_property")


func _update_target_feedback(hit: Dictionary) -> void:
	var target := hit.get("collider") as Node3D if not hit.is_empty() else null
	if not _is_shiftable(target):
		target = null
	var target_id := target.get_instance_id() if target != null else 0
	var prompt := "Réticule libre — vise un objet expérimental."
	var target_name := ""
	var valid := false
	if target != null:
		target_name = target.name
		var target_property := int(target.get("property_type"))
		if _carried_property == PROPERTY_NONE:
			if target_property == PROPERTY_NONE:
				prompt = "%s  •  NEUTRE  •  Aucune propriété à absorber" % target_name
			else:
				prompt = "%s  •  %s  •  X : ABSORBER" % [target_name, _property_to_label(target_property)]
				valid = true
		elif target_id == _source_instance_id:
			prompt = "%s  •  SOURCE NEUTRALISÉE  •  Choisis une autre cible" % target_name
		else:
			prompt = "%s  •  %s → %s  •  Z : TRANSFÉRER" % [target_name, _property_to_label(target_property), _property_to_label(_carried_property)]
			valid = true
	elif not hit.is_empty():
		prompt = "OBSTACLE  •  Ligne de visée bloquée"
	_set_highlight(target)
	_last_target_valid = valid
	if target_id != _last_target_id or prompt != _last_prompt:
		_last_target_id = target_id
		_last_prompt = prompt
		target_changed.emit(target_name, prompt, valid)


func _set_highlight(target: Node3D) -> void:
	if _highlighted_target == target:
		return
	if is_instance_valid(_highlighted_target) and _highlighted_target.has_method("set_targeted"):
		_highlighted_target.call("set_targeted", false)
	_highlighted_target = target
	if is_instance_valid(_highlighted_target) and _highlighted_target.has_method("set_targeted"):
		_highlighted_target.call("set_targeted", true)


func _property_to_label(value: int) -> String:
	match value:
		1: return "REBON"
		2: return "ADHÉRENCE"
		3: return "POIDS"
		_: return "AUCUNE"


func _get_beam_color() -> Color:
	match _carried_property:
		1: return Color(1.0, 0.58, 0.18)
		2: return Color(0.22, 0.95, 0.58)
		3: return Color(0.72, 0.48, 1.0)
		_: return IDLE_COLOR
