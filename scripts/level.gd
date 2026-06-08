extends Node2D

@export var player1_scene: PackedScene
@export var player2_scene: PackedScene

@onready var spawn1: Marker2D = $Spawn1
@onready var spawn2: Marker2D = $Spawn2

func _ready() -> void:
	if multiplayer.is_server():
		_spawn_players()

func _spawn_players() -> void:
	if has_node("Player1"):
		return
	var client_id := 0
	var peers := multiplayer.get_peers()
	if peers.size() > 0:
		client_id = peers[0]

	var host_scene: PackedScene = player2_scene if MultiplayerManager.swapped else player1_scene
	var client_scene: PackedScene = player1_scene if MultiplayerManager.swapped else player2_scene

	var p1 = host_scene.instantiate()
	p1.name = "Player1"
	p1.set_multiplayer_authority(1)
	add_child(p1)
	p1.global_position = spawn1.global_position

	var p2 = client_scene.instantiate()
	p2.name = "Player2"
	p2.set_multiplayer_authority(client_id)
	add_child(p2)
	p2.global_position = spawn2.global_position

	_spawn_remote.rpc(client_id, MultiplayerManager.swapped)

@rpc("authority", "call_remote", "reliable")
func _spawn_remote(client_id: int, swapped: bool) -> void:
	if has_node("Player1"):
		return

	var host_scene: PackedScene = player2_scene if swapped else player1_scene
	var client_scene: PackedScene = player1_scene if swapped else player2_scene

	var p1 = host_scene.instantiate()
	p1.name = "Player1"
	p1.set_multiplayer_authority(1)
	add_child(p1)
	p1.global_position = spawn1.global_position

	var p2 = client_scene.instantiate()
	p2.name = "Player2"
	p2.set_multiplayer_authority(client_id)
	add_child(p2)
	p2.global_position = spawn2.global_position
