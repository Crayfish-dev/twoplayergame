extends Area2D
class_name PressureButton

@export var type: String = "square"
@export var color: Color = Color.YELLOW
@export var square_texture: Texture = null
@export var ball_texture: Texture = null
@export var player_texture: Texture = null
@export var connections: Array[Node2D] = []

var pressed: bool = false

func _ready() -> void:
	$Line.modulate = color

	if type == "square":
		$Head.texture = square_texture
	elif type == "ball":
		$Head.texture = ball_texture
	elif type == "player":
		$Head.texture = player_texture
	

func _physics_process(_delta: float) -> void:
	if not multiplayer.is_server():
		return

	var should_be_pressed := false

	for body in get_overlapping_bodies():
		if (type == "square" and body is SquarePlayer2) or (type == "ball" and body is BallPlayer2) or (type == "player" and body is Player):
			should_be_pressed = true
			break

	if should_be_pressed and not pressed:
		pressed = true
		_set_pressed.rpc(true)
	elif not should_be_pressed and pressed:
		pressed = false
		_set_pressed.rpc(false)

@rpc("authority", "call_local", "reliable")
func _set_pressed(is_pressed: bool) -> void:
	if is_pressed:
		$Animation.play("down")
	else:
		$Animation.play("up")

	for connection in connections:
		if connection is Door:
			if is_pressed:
				connection.open_by(self)
			else:
				connection.close_by(self)
		if connection is Piston:
			if is_pressed:
				connection.extend()
			else:
				connection.retract()
		if connection is ThinPipe:
			if is_pressed:
				connection.deactivate()
			else:
				connection.activate()
