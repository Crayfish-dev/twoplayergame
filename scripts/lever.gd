extends Area2D
class_name Lever

@export var color: Color = Color.RED
@export var connections: Array[Node2D] = []

var up: bool = true
var bodies: Array[Player] = []

func _ready() -> void:
	$Handle.modulate = color

func _physics_process(_delta: float) -> void:
	if not multiplayer.is_server():
		return

	if bodies.is_empty() or not up:
		return

	for body in bodies:
		if body and body.opening:
			_lower.rpc()
			break

func _on_body_entered(body: Player) -> void:
	if not bodies.has(body):
		bodies.append(body)

func _on_body_exited(body: Player) -> void:
	bodies.erase(body)

@rpc("authority", "call_local", "reliable")
func _lower() -> void:
	up = false
	bodies.clear()

	$Animation.play("down")

	for connection in connections:
		if connection is Door:
			connection.open_by(self)
		if connection is Piston:
			connection.extend()
		if connection is ThinPipe:
			connection.deactivate()
