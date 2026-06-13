extends Node2D
class_name ThinPipe

@onready var sprite: Sprite2D = $Sprite
@onready var gett_start: Marker2D = $GettStart
@onready var gett: Line2D = $Gett
@onready var death_cast: RayCast2D = $DeathCast
@onready var point_particles: GPUParticles2D = $PointParticles

@export var color: Color = Color.GREEN
@export var wait_time: float = 1.2
@export var laser_max_length: float = 1000.0

@export var squish_scale_x: float = 0.6
@export var squish_scale_y: float = 1.3
@export var squish_duration: float = 0.08
@export var unsquish_duration: float = 0.15

var _vibrating: bool = false
var _active: bool = false
var _base_position: Vector2

func _ready() -> void:
	$Color.modulate = color
	_base_position = sprite.position
	gett.visible = false
	death_cast.enabled = false
	death_cast.target_position = Vector2(-laser_max_length, 0.0)
	activate()

func _process(delta: float) -> void:
	point_particles.emitting = _active
	
	if _active:
		var start = gett_start.global_position
		var end: Vector2
		if death_cast.is_colliding():
			end = death_cast.get_collision_point()
			point_particles.global_position = end
			if death_cast.get_collider() is Player:
				death_cast.get_collider()._die()
		else:
			end = gett_start.global_position + Vector2(-laser_max_length, 0.0).rotated(global_rotation)
		gett.points = [to_local(start), to_local(end)]


func activate() -> void:
	_active = true
	gett.visible = true
	death_cast.enabled = true
	_play_squish()

func deactivate() -> void:
	_active = false
	gett.visible = false
	death_cast.enabled = false
	_play_squish()

func _play_squish() -> void:
	var tween = create_tween()
	tween.tween_property(sprite, "scale", Vector2(squish_scale_x, squish_scale_y), squish_duration) \
		.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)
	tween.tween_property(sprite, "scale", Vector2(1.0, 1.0), unsquish_duration) \
		.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_ELASTIC)
	await tween.finished
