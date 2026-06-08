extends StaticBody2D
class_name Piston

@export var color: Color = Color.YELLOW
@export var max_extension: float = 50.0
@export var extend_duration: float = 0.3

@onready var head: AnimatableBody2D = $Head
@onready var mark: Marker2D = $Mark

var current_tween: Tween
var default_position: Vector2

func _ready() -> void:
	$Color.modulate = color
	default_position = head.position

func _process(_delta: float) -> void:
	queue_redraw()

func _draw() -> void:
	draw_line(
		to_local(mark.global_position),
		to_local(head.global_position),
		Color.hex(0x181425ff),
		3.0
	)

func extend() -> void:
	set_extension.rpc(max_extension)

func retract() -> void:
	set_extension.rpc(0.0)

@rpc("authority", "call_local", "reliable")
func set_extension(value: float) -> void:
	value = clamp(value, 0.0, max_extension)

	if current_tween:
		current_tween.kill()

	current_tween = create_tween()
	current_tween.set_trans(Tween.TRANS_SINE)
	current_tween.set_ease(Tween.EASE_OUT)

	current_tween.tween_property(
		head,
		"position",
		default_position + Vector2(0, -value),
		extend_duration
	)
