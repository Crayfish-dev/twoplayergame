extends Area2D
class_name AcidBall

@export var rotation_speed: float = 0.05
var velocity: Vector2 = Vector2.ZERO

func _on_body_entered(body: CollisionObject2D) -> void:
	if body is Player:
		body._die()
	queue_free()

func _physics_process(delta: float) -> void:
	$Sprite.rotation += rotation_speed
	global_position += velocity
