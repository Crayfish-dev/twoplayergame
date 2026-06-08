extends Control

@onready var host_game_button: Button = $CanvasLayer/HostGameButton
@onready var join_game_button: Button = $CanvasLayer/JoinGameButton
@onready var exit_game_button: Button = $CanvasLayer/ExitGameButton
@onready var code: LineEdit = $CanvasLayer/JoinGameButton/Code

const HOVER_OFFSET := 35.0
const TWEEN_DURATION := 0.15

var _original_positions: Dictionary = {}
var _button_tweens: Dictionary = {}

var _joining := false
var _loading_time := 0.0

func _ready() -> void:
	code.visible = false

	MultiplayerManager.connected_to_server.connect(
		_on_connected_to_server
	)

	MultiplayerManager.connection_failed.connect(
		_on_connection_failed
	)

	_register_button(host_game_button)
	_register_button(join_game_button)
	_register_button(exit_game_button)

func _process(delta: float) -> void:
	if !_joining:
		return

	_loading_time += delta

	var dots := int(_loading_time * 3.0) % 4

	code.text = "Trying to join" + ".".repeat(dots)

func _register_button(button: Button) -> void:
	_original_positions[button] = button.position

	button.mouse_entered.connect(
		func(): _move_button(button, -HOVER_OFFSET)
	)

	button.mouse_exited.connect(
		func(): _move_button(button, 0.0)
	)

func _move_button(button: Button, offset: float) -> void:
	if _button_tweens.has(button):
		_button_tweens[button].kill()

	var tween := create_tween()
	_button_tweens[button] = tween

	tween.set_ease(Tween.EASE_OUT)
	tween.set_trans(Tween.TRANS_CUBIC)

	tween.tween_property(
		button,
		"position:x",
		_original_positions[button].x + offset,
		TWEEN_DURATION
	)

func _on_host_game_button_pressed() -> void:
	if MultiplayerManager.host_game():
		get_tree().change_scene_to_file(
			"res://scenes/lobby.tscn"
		)

func _on_join_game_button_pressed() -> void:
	code.visible = true
	code.editable = true
	code.grab_focus()

func _on_code_text_submitted(new_text: String) -> void:
	var room_code := new_text.strip_edges()

	if room_code.is_empty():
		return

	_joining = true
	code.editable = false

	MultiplayerManager.join_by_code(
		room_code
	)

func _on_connected_to_server() -> void:
	_joining = false

	get_tree().change_scene_to_file(
		"res://scenes/lobby.tscn"
	)

func _on_connection_failed() -> void:
	_joining = false

	code.editable = true
	code.text = "Connection failed"

func _on_exit_game_button_pressed() -> void:
	get_tree().quit()
