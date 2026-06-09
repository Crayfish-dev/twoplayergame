extends Area2D
class_name Acid

var bodies: Array[Player] = []

func _physics_process(delta: float) -> void:
	if len(bodies) != 0:
		for body in bodies:
			body.in_acid = true
			body._die()

func _on_body_entered(body: Player) -> void:
	bodies.append(body)

func _on_body_exited(body: Player) -> void:
	if body in bodies:
		body.in_acid = false
		bodies.erase(body)
