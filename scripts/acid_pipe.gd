extends Node2D
class_name AcidPipe

const ACID_BALL: PackedScene = preload("res://scenes/acid_ball.tscn")

@export var projectile_speed: float = 200.0
@export var projectile_fall_speed: float = 1.0
@export var wait_time: float = 2.5
@export var squish_scale_x: float = 0.8
@export var squish_scale_y: float = 1.2
@export var squish_duration: float = 0.08
@export var unsquish_duration: float = 0.15

func _ready() -> void:
	_shoot_loop()
	$DebugLine.queue_free()

func _shoot_loop() -> void:
	while true:
		await get_tree().create_timer(wait_time).timeout
		await _play_squish()
		var acid_ball = ACID_BALL.instantiate()
		get_parent().add_child(acid_ball)
		
		var forward = Vector2.RIGHT.rotated(global_rotation)
		var perpendicular = Vector2.DOWN.rotated(global_rotation)
		
		acid_ball.velocity = (forward * projectile_speed + perpendicular * projectile_fall_speed) / 100.0
		acid_ball.global_position = $AcidBallSpawn.global_position

func _play_squish() -> Tween:
	var tween = create_tween()
	tween.tween_property($Sprite, "scale", Vector2(squish_scale_x, squish_scale_y), squish_duration)\
		.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)
	tween.tween_property($Sprite, "scale", Vector2(1.0, 1.0), unsquish_duration)\
		.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_ELASTIC)
	await tween.finished
	return tween
