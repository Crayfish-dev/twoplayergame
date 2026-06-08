extends Area2D
class_name Pipeport

@export var sender: bool = true
@export var twin: Pipeport = null

func _ready() -> void:
	if not sender:
		$Collision.queue_free()

func _on_body_entered(body: Player) -> void:
	if sender and twin:
		teleport.rpc(body)

@rpc("any_peer", "call_local", "reliable")
func teleport(node: Player) -> void:
	shake()
	twin.shake()

	node.global_position = twin.global_position

func shake() -> void:
	var original_pos := position
	var tween := create_tween()

	for i in range(6):
		tween.tween_property(
			self,
			"position",
			original_pos + Vector2(
				randf_range(-4, 4),
				randf_range(-4, 4)
			),
			0.03
		)

	tween.tween_property(self, "position", original_pos, 0.03)
