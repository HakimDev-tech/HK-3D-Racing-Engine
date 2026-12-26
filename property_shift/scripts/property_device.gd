extends Node3D

signal status_changed(message: String)
signal property_changed(property_label: String)
signal transfer_completed(source: Node, target: Node, property_label: String)
signal target_changed(target_name: String, prompt: String, is_valid: bool)

const MAX_DISTANCE := 16.0
const PROPERTY_NONE := 0
const VALID_COLOR := Color(0.25, 1.0, 0.62)
const INVALID_COLOR := Color(1.0, 0.32, 0.25)
const IDLE_COLOR := Color(0.18, 0.72, 1.0)

var _carried_property := PROPERTY_NONE
var _source_instance_id := 0
var _beam_instance: MeshInstance3D
var _beam_mesh: ImmediateMesh
var _beam_material: StandardMaterial3D
var _endpoint: MeshInstance3D
var _endpoint_material: StandardMaterial3D
var _highlighted_target: Node3D
var _last_target_id := 0
var _last_prompt := ""
var _last_target_valid := false
var _energy_core: MeshInstance3D
var _energy_core_material: StandardMaterial3D
var _core_pulse_tween: Tween
var _energy_orb_mesh: SphereMesh
var _effect_tweens: Array[Tween] = []
var _temporary_effects: Array[Node3D] = []


func _ready() -> void:
	_build_beam()
	_build_endpoint()
	_energy_core = get_parent().get_node_or_null("EnergyPack/EnergyCore") as MeshInstance3D
	if _energy_core != null:
		_energy_core_material = _energy_core.material_override as StandardMaterial3D
		_set_core_state(PROPERTY_NONE)


func _build_beam() -> void:
	_beam_mesh = ImmediateMesh.new()
	_beam_instance = MeshInstance3D.new()
	_beam_instance.mesh = _beam_mesh
	_beam_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_beam_instance)
	_beam_material = StandardMaterial3D.new()
	_beam_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_beam_material.emission_enabled = true
	_beam_material.emission_energy_multiplier = 2.2
	_beam_material.no_depth_test = false
	_beam_instance.material_override = _beam_material


func _build_endpoint() -> void:
	_endpoint = MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 0.075
	mesh.height = 0.15
	_endpoint.mesh = mesh
	_endpoint_material = StandardMaterial3D.new()
	_endpoint_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_endpoint_material.emission_enabled = true
	_endpoint_material.emission_energy_multiplier = 2.8
	_endpoint.material_override = _endpoint_material
	add_child(_endpoint)


func _process(_delta: float) -> void:
	if _carried_property != PROPERTY_NONE and _source_instance_id != 0:
		var source := instance_from_id(_source_instance_id)
		if not is_instance_valid(source):
			_clear_carried_state()
			_set_core_state(PROPERTY_NONE)
			property_changed.emit("AUCUNE")
			status_changed.emit("Source supprimée : capacité libérée automatiquement.")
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
	elif _last_target_valid and _carried_property != PROPERTY_NONE:
		beam_color = _get_property_color(_carried_property)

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
		status_changed.emit("Appareil indisponible.")
		return
	var hit := _cast_ray(camera, player)
	if hit.is_empty():
		status_changed.emit("Aucune cible dans le réticule ou hors de portée.")
		return
	var target := hit.get("collider") as Node
	if not _is_shiftable(target):
		status_changed.emit("Obstacle : cette surface ne peut pas recevoir de propriété.")
		return

	if not is_instance_valid(target) or not target.is_inside_tree():
		status_changed.emit("Cible indisponible : interaction annulée.")
		return
	var target_id := target.get_instance_id()
	var target_property := int(target.get("property_type"))
	if _carried_property == PROPERTY_NONE:
		if target_property == PROPERTY_NONE:
			status_changed.emit("Objet neutre : aucune capacité à absorber.")
			return
		_carried_property = target_property
		_source_instance_id = target_id
		target.call("set_property", PROPERTY_NONE)
		if target.has_method("play_absorb_feedback"):
			target.call("play_absorb_feedback")
		_set_core_state(_carried_property)
		_play_energy_travel(target.global_position + Vector3.UP * 0.45, _get_core_world_position(), _get_property_color(_carried_property), 0.48)
		property_changed.emit(_property_to_label(_carried_property))
		status_changed.emit("CAPACITÉ ACQUISE : %s. Le noyau de ton équipement est chargé." % _property_to_label(_carried_property))
		return

	if target_id == _source_instance_id:
		status_changed.emit("C'est la source neutralisée. Choisis un autre objet.")
		return
	var source := instance_from_id(_source_instance_id) as Node
	if not is_instance_valid(source):
		_clear_carried_state()
		_set_core_state(PROPERTY_NONE)
		property_changed.emit("AUCUNE")
		status_changed.emit("Source introuvable : capacité réinitialisée.")
		return

	if not is_instance_valid(target) or not target.is_inside_tree() or not target.has_method("set_property"):
		status_changed.emit("Cible devenue invalide : transfert annulé.")
		return
	var transferred_label := _property_to_label(_carried_property)
	var transferred_property := _carried_property
	_play_energy_travel(_get_core_world_position(), target.global_position + Vector3.UP * 0.45, _get_property_color(transferred_property), 0.42)
	target.call("set_property", transferred_property)
	if target.has_method("play_transfer_feedback"):
		target.call("play_transfer_feedback")
	_clear_carried_state()
	_set_core_state(PROPERTY_NONE)
	property_changed.emit("AUCUNE")
	status_changed.emit("TRANSFERT RÉUSSI : %s est maintenant actif sur %s." % [transferred_label, target.name])
	transfer_completed.emit(source, target, transferred_label)


func cancel_transfer() -> void:
	if _carried_property == PROPERTY_NONE:
		status_changed.emit("Aucune capacité à décharger.")
		return
	var discarded := _carried_property
	var label := _property_to_label(discarded)
	_play_discharge_effect(_get_core_world_position(), _get_property_color(discarded))
	_clear_carried_state()
	_set_core_state(PROPERTY_NONE)
	property_changed.emit("AUCUNE")
	status_changed.emit("DÉCHARGEMENT : %s dissipé. Aucun objet ne l'a reçu." % label)


func reset_device() -> void:
	for tween in _effect_tweens:
		if tween != null and tween.is_running():
			tween.kill()
	_effect_tweens.clear()
	for effect in _temporary_effects:
		if is_instance_valid(effect):
			effect.queue_free()
	_temporary_effects.clear()
	_clear_carried_state()
	_set_core_state(PROPERTY_NONE)
	_set_highlight(null)
	_last_target_id = 0
	_last_prompt = ""
	_last_target_valid = false
	property_changed.emit("AUCUNE")
	status_changed.emit("Appareil réinitialisé.")


func get_carried_property_label() -> String:
	return _property_to_label(_carried_property)


func _play_energy_travel(from_position: Vector3, to_position: Vector3, tint: Color, duration: float) -> void:
	var orb := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 0.16
	mesh.height = 0.32
	orb.name = "EnergyTravelEffect"
	orb.mesh = mesh
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = tint
	material.emission_enabled = true
	material.emission = tint
	material.emission_energy_multiplier = 3.5
	orb.material_override = material
	_temporary_effects.append(orb)
	orb.tree_exited.connect(func() -> void: _temporary_effects.erase(orb))
	get_tree().current_scene.add_child(orb)
	orb.global_position = from_position
	orb.scale = Vector3.ONE * 0.65
	var tween := create_tween()
	_effect_tweens.append(tween)
	tween.finished.connect(func() -> void: _effect_tweens.erase(tween))
	tween.set_parallel(true)
	tween.tween_property(orb, "global_position", to_position, duration).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(orb, "scale", Vector3.ONE * 1.35, duration * 0.55)
	tween.chain().tween_property(orb, "scale", Vector3.ZERO, 0.12)
	tween.tween_callback(orb.queue_free)


func _play_discharge_effect(position: Vector3, tint: Color) -> void:
	var orb := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 0.19
	mesh.height = 0.38
	orb.mesh = mesh
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = tint
	material.emission_enabled = true
	material.emission = tint
	material.emission_energy_multiplier = 4.0
	orb.material_override = material
	_temporary_effects.append(orb)
	orb.tree_exited.connect(func() -> void: _temporary_effects.erase(orb))
	get_tree().current_scene.add_child(orb)
	orb.global_position = position
	var tween := create_tween().set_parallel(true)
	_effect_tweens.append(tween)
	tween.finished.connect(func() -> void: _effect_tweens.erase(tween))
	tween.tween_property(orb, "global_position", position + Vector3(0.0, 1.15, 0.0), 0.5).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(orb, "scale", Vector3.ZERO, 0.5)
	tween.chain().tween_callback(orb.queue_free)


func _get_core_world_position() -> Vector3:
	if is_instance_valid(_energy_core):
		return _energy_core.global_position
	return get_parent().global_position + Vector3(0.0, 1.0, 0.35)


func _set_core_state(property_id: int) -> void:
	if not is_instance_valid(_energy_core):
		return
	var active := property_id != PROPERTY_NONE
	_energy_core.visible = active
	if _core_pulse_tween and _core_pulse_tween.is_running():
		_core_pulse_tween.kill()
	if not is_instance_valid(_energy_core_material):
		return
	var tint := _get_property_color(property_id)
	_energy_core_material.albedo_color = tint
	_energy_core_material.emission = tint
	_energy_core_material.emission_energy_multiplier = 3.8 if active else 0.0
	_energy_core.scale = Vector3.ONE
	if active:
		_core_pulse_tween = create_tween().set_loops()
		_core_pulse_tween.tween_property(_energy_core, "scale", Vector3.ONE * 1.18, 0.55)
		_core_pulse_tween.tween_property(_energy_core, "scale", Vector3.ONE, 0.55)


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
				prompt = "%s • NEUTRE • Rien à absorber" % target_name
			else:
				prompt = "%s • %s • X : ABSORBER" % [target_name, _property_to_label(target_property)]
				valid = true
		elif target_id == _source_instance_id:
			prompt = "%s • SOURCE NEUTRALISÉE • Choisis une autre cible" % target_name
		else:
			prompt = "%s • CIBLE : %s • X : TRANSFÉRER" % [target_name, _property_to_label(_carried_property)]
			valid = true
	elif not hit.is_empty():
		prompt = "OBSTACLE • Ligne de visée bloquée"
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


func _get_property_color(value: int) -> Color:
	match value:
		1: return Color(1.0, 0.43, 0.12)
		2: return Color(0.12, 1.0, 0.48)
		3: return Color(0.66, 0.38, 1.0)
		_: return IDLE_COLOR


func _get_beam_color() -> Color:
	return _get_property_color(_carried_property)
