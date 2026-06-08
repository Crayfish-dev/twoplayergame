extends Camera2D
class_name LevelCamera

var player: Player
@onready var ancors: Node2D = $"../Ancors"
@onready var player_1: Control = $CanvasLayer/Player1
@onready var player_2: Control = $CanvasLayer/Player2
@export_group("Player 2")
@export var ball_texture: Texture = null
@export var square_texture: Texture = null
@export var default_size: float = 2.0
@onready var shape_texture: TextureRect = $CanvasLayer/Player2/Shapes/ShapeTexture
@onready var shapes: Control = $CanvasLayer/Player2/Shapes

var _last_selected_shape := -1

func _ready() -> void:
	player_1.visible = false
	player_2.visible = false
	for _player in get_tree().get_nodes_in_group("players"):
		if _player.is_multiplayer_authority():
			player = _player
			break
	zoom = Vector2(default_size, default_size)

func _physics_process(delta: float) -> void:
	if not player:
		for _player in get_tree().get_nodes_in_group("players"):
			if _player.is_multiplayer_authority():
				player = _player
				break
		return

	player_1.visible = player is Player1
	player_2.visible = player is Player2

	if player is Player2:
		var sel = player.selected_shape
		shapes.visible = sel >= 0 and sel < player.shapes.size() and player.shapes[sel] != null
		if shapes.visible and sel != _last_selected_shape:
			_last_selected_shape = sel
			var scene_name = player.shapes[sel].resource_path.get_file().get_basename()
			if scene_name == "ball_player_2":
				shape_texture.texture = ball_texture
			elif scene_name == "square_player_2":
				shape_texture.texture = square_texture
			_squish_icon()

	var closest := get_closest_anchor()
	if closest:
		global_position = closest.global_position
		if zoom != Vector2(closest.size, closest.size):
			zoom = zoom.lerp(Vector2(closest.size, closest.size), delta * 5.0)

func get_closest_anchor() -> LevelCameraMarker:
	var closest: LevelCameraMarker = null
	var closest_dist := INF
	for child in ancors.get_children():
		if child is LevelCameraMarker:
			var dist := player.global_position.distance_squared_to(child.global_position)
			if dist < closest_dist:
				closest_dist = dist
				closest = child
	return closest

func _squish_icon() -> void:
	var tween := create_tween()
	tween.set_ease(Tween.EASE_IN_OUT)
	tween.set_trans(Tween.TRANS_CUBIC)
	tween.tween_property(shape_texture, "scale", Vector2(1.3, 0.7), 0.07)
	tween.tween_property(shape_texture, "scale", Vector2.ONE, 0.1)
