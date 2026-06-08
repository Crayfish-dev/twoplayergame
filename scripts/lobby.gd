extends Control

@onready var game_code_label: Label = $CanvasLayer/GameCodeLabel
@onready var ip_label: Label = $CanvasLayer/IpLabel
@onready var port_label: Label = $CanvasLayer/PortLabel
@onready var players_label: Label = $CanvasLayer/Players
@onready var start_button: Button = $CanvasLayer/StartButton
@onready var leave_button: Button = $CanvasLayer/LeaveButton
@onready var http_request: HTTPRequest = $HTTPRequest
@onready var tip_label: Button = $CanvasLayer/TipLabel
@onready var lil_label: Label = $CanvasLayer/LilLabel
@onready var swap_button: TextureButton = $CanvasLayer/Swap/SwapButton
@onready var client_icon: TextureRect = $CanvasLayer/Swap/ClientIcon
@onready var host_icon: TextureRect = $CanvasLayer/Swap/HostIcon
@onready var swap_container: Control = $CanvasLayer/Swap

@export var player_1_texture: Texture = null
@export var player_2_texture: Texture = null

var player_count := 1
var is_host: bool = false

const HOVER_OFFSET := 15.0
const TWEEN_DURATION := 0.15
const ICON_SWAP_DURATION := 0.25
var _original_positions: Dictionary = {}
var _button_tweens: Dictionary = {}
var _icons_swapped: bool = false

func _ready() -> void:
	print("Lobby loaded")
	print("Current code:", MultiplayerManager.room_code)
	start_button.disabled = true
	swap_button.disabled = true
	swap_container.visible = false
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	MultiplayerManager.room_created.connect(_on_room_created)
	port_label.text = "Port: %d" % MultiplayerManager.PORT
	if MultiplayerManager.room_code != "":
		game_code_label.text = "CODE: " + MultiplayerManager.room_code
		tip_label.text = "COPY: " + MultiplayerManager.room_code
	else:
		game_code_label.text = "Waiting for code..."
		tip_label.text = "Waiting for code..."
	if multiplayer.is_server():
		player_count = 1
		ip_label.text = "Getting IP..."
		http_request.request_completed.connect(_on_ip_received)
		http_request.request("https://api.ipify.org")
		$CanvasLayer/Swap/Host.text = "Host (you)"
	else:
		player_count = 2
		game_code_label.text = "Connected successfully"
		swap_button.visible = false
		$CanvasLayer/Swap/Client.text = "Client (you)"
		swap_container.visible = true
	start_button.visible = multiplayer.is_server()
	is_host = multiplayer.is_server()
	tip_label.visible = is_host
	port_label.visible = is_host
	lil_label.visible = is_host
	_update_players_label()
	_update_swap_ui(false)
	_register_button(start_button)
	_register_button(leave_button)

func _register_button(button: Button) -> void:
	_original_positions[button] = button.position
	button.mouse_entered.connect(func(): _move_button(button, -HOVER_OFFSET))
	button.mouse_exited.connect(func(): _move_button(button, 0.0))

func _move_button(button: Button, offset: float) -> void:
	if _button_tweens.has(button):
		_button_tweens[button].kill()
	var tween := create_tween()
	_button_tweens[button] = tween
	tween.set_ease(Tween.EASE_OUT)
	tween.set_trans(Tween.TRANS_CUBIC)
	tween.tween_property(button, "position:y", _original_positions[button].y + offset, TWEEN_DURATION)

func _on_room_created(code: String) -> void:
	game_code_label.text = "CODE: " + code
	tip_label.text = "COPY: " + code

func _on_ip_received(_result: int, _response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	var ip := body.get_string_from_utf8().strip_edges()
	ip_label.text = "IP: %s" % ip

func _on_peer_connected(_id: int) -> void:
	player_count = 2
	start_button.disabled = false
	swap_button.disabled = false
	swap_container.visible = true
	tip_label.visible = false
	_update_players_label()

func _on_peer_disconnected(_id: int) -> void:
	player_count = 1
	start_button.disabled = true
	swap_button.disabled = true
	swap_container.visible = false
	_update_players_label()

func _update_players_label() -> void:
	players_label.text = "%d/2 Players" % player_count

func _on_start_button_pressed() -> void:
	if !multiplayer.is_server():
		return
	_start_game.rpc()

func _on_leave_button_pressed() -> void:
	MultiplayerManager.leave_game()
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")

@rpc("authority", "call_local", "reliable")
func _start_game() -> void:
	get_tree().change_scene_to_file("res://scenes/testing.tscn")

func _on_tip_label_pressed() -> void:
	DisplayServer.clipboard_set(MultiplayerManager.room_code)

func _on_swap_button_pressed() -> void:
	if !multiplayer.is_server():
		return
	MultiplayerManager.swapped = !MultiplayerManager.swapped
	_sync_swap.rpc(MultiplayerManager.swapped)
	_update_swap_ui(true)

@rpc("authority", "call_remote", "reliable")
func _sync_swap(is_swapped: bool) -> void:
	MultiplayerManager.swapped = is_swapped
	_update_swap_ui(true)

func _update_swap_ui(animate: bool) -> void:
	if not animate:
		host_icon.texture = player_1_texture
		client_icon.texture = player_2_texture
		return

	var host_start := host_icon.position
	var client_start := client_icon.position
	var midpoint := (host_start + client_start) / 2.0

	var tween := create_tween()
	tween.set_ease(Tween.EASE_IN_OUT)
	tween.set_trans(Tween.TRANS_CUBIC)
	tween.set_parallel(true)
	tween.tween_property(host_icon, "position", midpoint, ICON_SWAP_DURATION * 0.5)
	tween.tween_property(client_icon, "position", midpoint, ICON_SWAP_DURATION * 0.5)
	await tween.finished

	var tween2 := create_tween()
	tween2.set_ease(Tween.EASE_IN_OUT)
	tween2.set_trans(Tween.TRANS_CUBIC)
	tween2.set_parallel(true)
	tween2.tween_property(host_icon, "position", client_start, ICON_SWAP_DURATION * 0.5)
	tween2.tween_property(client_icon, "position", host_start, ICON_SWAP_DURATION * 0.5)
	await tween2.finished

	host_icon.position = client_start
	client_icon.position = host_start
