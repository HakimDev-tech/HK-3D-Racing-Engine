extends RigidBody3D
class_name ShiftPhysicsObject

enum PropertyType { NONE, BOUNCE, GRIP, HEAVY }

@export var object_label: String = "Test object"
@export var starting_property: PropertyType = PropertyType.NONE

var _property: PropertyType = PropertyType.NONE
var _visual: MeshInstance3D
var _material: StandardMaterial3D
var _base_color: Color = Color(0.28, 0.68, 0.9)

func _ready() -> void:
	_property = starting_property
	contact_monitor = true
	max_contacts_reported = 4
	continuous_cd = true
	_build_visual()
	_apply_physics()

func configure(label: String, color: Color, initial_property: PropertyType = PropertyType.NONE) -> void:
	object_label = label
	_base_color = color
	starting_property = initial_property

func get_property_type() -> int:
	return _property

func get_property_label() -> String:
	match _property:
		PropertyType.BOUNCE: return "REBOUND"
		PropertyType.GRIP: return "ADHÉRENCE"
		PropertyType.HEAVY: return "POIDS"
		_: return "AUCUNE"

func apply_property(value: int) -> void:
	if value < PropertyType.NONE or value > PropertyType.HEAVY:
		return
	_property = value as PropertyType
	_apply_physics()
	_update_visual()

func _build_visual() -> void:
	var mesh := BoxMesh.new()
	mesh.size = Vector3.ONE * 0.85
	_visual = MeshInstance3D.new()
	_visual.name = "Visual"
	_visual.mesh = mesh
	_material = StandardMaterial3D.new()
	_material.roughness = 0.72
	_material.metallic = 0.0
	_visual.material_override = _material
	add_child(_visual)
	var collision := CollisionShape3D.new()
	collision.name = "CollisionShape3D"
	var shape := BoxShape3D.new()
	shape.size = Vector3.ONE * 0.85
	collision.shape = shape
	add_child(collision)
	_update_visual()

func _apply_physics() -> void:
	var physics_material := PhysicsMaterial.new()
	physics_material.friction = 0.8
	physics_material.bounce = 0.05
	mass = 1.0
	linear_damp = 0.08
	angular_damp = 0.12

	match _property:
		PropertyType.BOUNCE:
			physics_material.bounce = 0.92
			physics_material.friction = 0.35
			mass = 1.15
		PropertyType.GRIP:
			physics_material.friction = 1.0
			physics_material.bounce = 0.0
			linear_damp = 2.5
			angular_damp = 3.5
		PropertyType.HEAVY:
			mass = 8.0
			physics_material.friction = 0.9
			physics_material.bounce = 0.0

	physics_material_override = physics_material

func _update_visual() -> void:
	if _material == null:
		return
	var color := _base_color
	match _property:
		PropertyType.BOUNCE: color = Color(1.0, 0.66, 0.16)
		PropertyType.GRIP: color = Color(0.2, 0.88, 0.58)
		PropertyType.HEAVY: color = Color(0.68, 0.43, 0.95)
	_material.albedo_color = color
	_material.emission_enabled = _property != PropertyType.NONE
	_material.emission = color * 0.16 if _property != PropertyType.NONE else Color.BLACK
