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
@onready var control_interface: Control = $CanvasLayer/ControlInterface
@export var control_buttons: Array[TextureButton] = []

var _last_selected_shape := -1
var current_control: ControlPanel = null
var _prev_control: ControlPanel = null
var _control_interface_base_y: float = 0.0
var _button_base_positions: Dictionary = {}

func _ready() -> void:
	player_1.visible = false
	player_2.visible = false
	for _player in get_tree().get_nodes_in_group("players"):
		if _player.is_multiplayer_authority():
			player = _player
			break
	zoom = Vector2(default_size, default_size)
	_control_interface_base_y = control_interface.position.y
	control_interface.position.y += 200.0
	control_interface.visible = false
	for btn in control_buttons:
		_button_base_positions[btn] = btn.position
		btn.mouse_entered.connect(_on_button_mouse_entered.bind(btn))
		btn.mouse_exited.connect(_on_button_mouse_exited.bind(btn))
		btn.button_down.connect(_on_button_down.bind(btn))
		btn.button_up.connect(_on_button_released.bind(btn))

func _physics_process(delta: float) -> void:
	if not player:
		for _player in get_tree().get_nodes_in_group("players"):
			if _player.is_multiplayer_authority():
				player = _player
				break
		return
	player_1.visible = player is Player1
	player_2.visible = player is Player2
	current_control = player.current_control

	if current_control != _prev_control:
		_prev_control = current_control
		if current_control != null:
			_show_control_interface()
		else:
			_hide_control_interface()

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

func _show_control_interface() -> void:
	control_interface.visible = true
	control_interface.position.y = _control_interface_base_y + 200.0
	var tween := create_tween()
	tween.set_ease(Tween.EASE_OUT)
	tween.set_trans(Tween.TRANS_CUBIC)
	tween.tween_property(control_interface, "position:y", _control_interface_base_y, 0.35)

func _hide_control_interface() -> void:
	var tween := create_tween()
	tween.set_ease(Tween.EASE_IN)
	tween.set_trans(Tween.TRANS_CUBIC)
	tween.tween_property(control_interface, "position:y", _control_interface_base_y + 200.0, 0.25)
	tween.tween_callback(func(): control_interface.visible = false)

func _on_button_mouse_entered(btn: TextureButton) -> void:
	if btn.button_pressed:
		return
	var tween := create_tween()
	tween.set_ease(Tween.EASE_OUT)
	tween.set_trans(Tween.TRANS_CUBIC)
	tween.tween_property(btn, "position:y", _button_base_positions[btn].y - 6.0, 0.12)

func _on_button_mouse_exited(btn: TextureButton) -> void:
	var tween := create_tween()
	tween.set_ease(Tween.EASE_OUT)
	tween.set_trans(Tween.TRANS_CUBIC)
	tween.tween_property(btn, "position:y", _button_base_positions[btn].y, 0.12)

func _on_button_down(btn: TextureButton) -> void:
	var tween := create_tween()
	tween.set_ease(Tween.EASE_OUT)
	tween.set_trans(Tween.TRANS_CUBIC)
	tween.tween_property(btn, "position:y", _button_base_positions[btn].y, 0.08)

func _on_button_released(btn: TextureButton) -> void:
	var tween := create_tween()
	tween.set_ease(Tween.EASE_OUT)
	tween.set_trans(Tween.TRANS_CUBIC)
	tween.tween_property(btn, "position:y", _button_base_positions[btn].y - 6.0, 0.1)

func get_closest_anchor() -> LevelCameraMarker:
	if current_control and current_control.camera_marker:
		return current_control.camera_marker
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

func _on_green_button_pressed() -> void:
	if current_control:
		current_control.activate_green()

func _on_blue_button_pressed() -> void:
	if current_control:
		current_control.activate_blue()

func _on_red_button_pressed() -> void:
	if current_control:
		current_control.activate_red()

func _on_yellow_button_pressed() -> void:
	if current_control:
		current_control.activate_yellow()

func _on_purple_button_pressed() -> void:
	if current_control:
		current_control.activate_purple()

func _on_white_button_pressed() -> void:
	if current_control:
		current_control.activate_white()

func _on_green_button_button_up() -> void:
	if current_control:
		current_control.deactivate_green()

func _on_blue_button_button_up() -> void:
	if current_control:
		current_control.deactivate_blue()

func _on_red_button_button_up() -> void:
	if current_control:
		current_control.deactivate_red()

func _on_purple_button_button_up() -> void:
	if current_control:
		current_control.deactivate_purple()

func _on_white_button_button_up() -> void:
	if current_control:
		current_control.deactivate_white()

func _on_yellow_button_button_up() -> void:
	if current_control:
		current_control.deactivate_yellow()
