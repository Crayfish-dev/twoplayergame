extends RigidBody2D
class_name BallPlayer2

func _ready() -> void:
	physics_material_override = PhysicsMaterial.new()
	physics_material_override.bounce = 0.4
	physics_material_override.friction = 0.8
