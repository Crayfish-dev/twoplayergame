extends Area2D
class_name ControlPanel

@export var camera_marker: LevelCameraMarker = null
@export var green_connections: Array[Node2D] = []
@export var blue_connections: Array[Node2D] = []
@export var red_connections: Array[Node2D] = []
@export var yellow_connections: Array[Node2D] = []
@export var purple_connections: Array[Node2D] = []
@export var white_connections: Array[Node2D] = []

var _body : Player1 = null

func _physics_process(delta: float) -> void:
	if _body:
		if _body.opening:
			_body.current_control = self
		if Input.is_action_just_pressed("esc") and _body.is_multiplayer_authority():
			_body.current_control = null

func _activate_connections(connections: Array[Node2D]) -> void:
	for connection in connections:
		if connection is Door:
			connection.open_by(self)
		if connection is Piston:
			connection.extend()

func _deactivate_connections(connections: Array[Node2D]) -> void:
	for connection in connections:
		if connection is Door:
			connection.close_by(self)
		if connection is Piston:
			connection.retract()

func activate_green() -> void:
	_activate_connections(green_connections)

func activate_blue() -> void:
	_activate_connections(blue_connections)

func activate_red() -> void:
	_activate_connections(red_connections)

func activate_yellow() -> void:
	_activate_connections(yellow_connections)

func activate_purple() -> void:
	_activate_connections(purple_connections)

func activate_white() -> void:
	_activate_connections(white_connections)

func deactivate_green() -> void:
	_deactivate_connections(green_connections)

func deactivate_blue() -> void:
	_deactivate_connections(blue_connections)

func deactivate_red() -> void:
	_deactivate_connections(red_connections)

func deactivate_yellow() -> void:
	_deactivate_connections(yellow_connections)

func deactivate_purple() -> void:
	_deactivate_connections(purple_connections)

func deactivate_white() -> void:
	_deactivate_connections(white_connections)

func _on_body_entered(body: Player1) -> void:
	_body = body

func _on_body_exited(body: Player1) -> void:
	_body = null
