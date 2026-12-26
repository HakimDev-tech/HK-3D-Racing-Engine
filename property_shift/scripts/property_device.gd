extends Node3D
class_name PropertyShiftDevice

signal status_changed(message: String)
signal property_changed(property_name: String)

@export var ray_length: float = 18.0
var camera: Camera3D
var carried_property: int = ShiftPhysicsObject.PropertyType.NONE
var _ray_mesh: MeshInstance3D
var _ray_material: StandardMaterial3D

func _ready() -> void:
	_ray_mesh = MeshInstance3D.new()
	_ray_mesh.name = "EnergyRay"
	var immediate := ImmediateMesh.new()
	_ray_mesh.mesh = immediate
	_ray_material = StandardMaterial3D.new()
	_ray_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ray_material.albedo_color = Color(0.25, 0.85, 1.0)
	_ray_material.emission_enabled = true
	_ray_material.emission = Color(0.15, 0.7, 1.0)
	_ray_mesh.material_override = _ray_material
	add_child(_ray_mesh)

func _process(_delta: float) -> void:
	if camera == null:
		return
	_update_ray()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("interact") and not event.is_echo():
		_interact()
	elif event.is_action_pressed("cancel_transfer") and not event.is_echo():
		_cancel()

func _interact() -> void:
	var hit := _get_hit()
	if hit.is_empty():
		status_changed.emit("Aucune cible détectée.")
		return
	var target = hit.get("collider")
	if not target is ShiftPhysicsObject:
		status_changed.emit("Cette cible ne peut pas être modifiée.")
		return

	if carried_property == ShiftPhysicsObject.PropertyType.NONE:
		var source_property: int = target.get_property_type()
		if source_property == ShiftPhysicsObject.PropertyType.NONE:
			status_changed.emit("Cet objet ne possède aucune propriété à absorber.")
			return
		carried_property = source_property
		target.apply_property(ShiftPhysicsObject.PropertyType.NONE)
		status_changed.emit("Propriété absorbée : " + _property_name(carried_property) + ". Vise un autre objet et clique.")
		property_changed.emit(_property_name(carried_property))
	else:
		target.apply_property(carried_property)
		status_changed.emit("Transfert effectué : " + _property_name(carried_property) + ".")
		carried_property = ShiftPhysicsObject.PropertyType.NONE
		property_changed.emit("Aucune")

func _cancel() -> void:
	if carried_property == ShiftPhysicsObject.PropertyType.NONE:
		return
	carried_property = ShiftPhysicsObject.PropertyType.NONE
	status_changed.emit("Transfert annulé. La propriété a été déchargée.")
	property_changed.emit("Aucune")

func _get_hit() -> Dictionary:
	if camera == null:
		return {}
	var origin := camera.project_ray_origin(get_viewport().get_visible_rect().size * 0.5)
	var direction := camera.project_ray_normal(get_viewport().get_visible_rect().size * 0.5)
	var query := PhysicsRayQueryParameters3D.create(origin, origin + direction * ray_length)
	query.exclude = [get_parent().get_rid()]
	return get_world_3d().direct_space_state.intersect_ray(query)

func _update_ray() -> void:
	var immediate := _ray_mesh.mesh as ImmediateMesh
	immediate.clear_surfaces()
	var origin := camera.global_position
	var end := origin + -camera.global_basis.z * ray_length
	var hit := _get_hit()
	if not hit.is_empty():
		end = hit.position
	immediate.surface_begin(Mesh.PRIMITIVE_LINES)
	immediate.surface_add_vertex(_ray_mesh.to_local(origin))
	immediate.surface_add_vertex(_ray_mesh.to_local(end))
	immediate.surface_end()

func _property_name(value: int) -> String:
	match value:
		ShiftPhysicsObject.PropertyType.BOUNCE: return "REBOUND"
		ShiftPhysicsObject.PropertyType.GRIP: return "ADHÉRENCE"
		ShiftPhysicsObject.PropertyType.HEAVY: return "POIDS"
		_: return "AUCUNE"
