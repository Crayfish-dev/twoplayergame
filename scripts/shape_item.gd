extends Area2D
class_name ShapeItem

@export var shape: PackedScene = null
@export var texture: Texture = null

@export var amplitude: float = 5.0
@export var speed: float = 2.0

var start_position: Vector2
var time := 0.0

func _ready() -> void:
	start_position = position
	$Sprite.texture = texture

func _process(delta: float) -> void:
	time += delta * speed
	position.y = start_position.y + sin(time) * amplitude

func _on_body_entered(body: Player2) -> void:
	if shape:
		give(body)

func give(body) -> void:
	queue_free()
	body.shapes.append(shape)
