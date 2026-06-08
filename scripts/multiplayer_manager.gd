extends Node

const PORT := 7777
const MAX_PLAYERS := 2
const MATCHMAKING_URL := "https://matchmaking-server-uei5.onrender.com"

var room_code := ""
var is_host := false
var swapped := false

signal connected_to_server
signal connection_failed
signal room_created(code: String)
signal join_lookup_finished(ip: String, port: int)

func _ready() -> void:
	multiplayer.connected_to_server.connect(func(): connected_to_server.emit())
	multiplayer.connection_failed.connect(func(): connection_failed.emit())
	multiplayer.peer_connected.connect(_on_peer_connected)

func _on_peer_connected(id: int) -> void:
	if not multiplayer.is_server():
		return
	_sync_swapped.rpc_id(id, swapped)

@rpc("authority", "call_remote", "reliable")
func _sync_swapped(value: bool) -> void:
	swapped = value

func host_game() -> bool:
	var peer := ENetMultiplayerPeer.new()
	var err := peer.create_server(PORT, MAX_PLAYERS - 1)
	if err != OK:
		push_error("Failed to create server")
		return false
	multiplayer.multiplayer_peer = peer
	multiplayer.peer_disconnected.connect(func(id): print("PLAYER DISCONNECTED: ", id))
	is_host = true
	print("Hosting on port ", PORT)
	_create_room()
	return true

func _create_room() -> void:
	print("Creating room...")
	var http := HTTPRequest.new()
	add_child(http)
	http.request_completed.connect(func(_result, response_code, _headers, body):
		print("Render response code:", response_code)
		print("Render response body:", body.get_string_from_utf8())
		var json = JSON.parse_string(body.get_string_from_utf8())
		if json and json.has("code"):
			room_code = str(json["code"])
			print("Room code:", room_code)
			room_created.emit(room_code)
		http.queue_free()
	)
	var ip_request := HTTPRequest.new()
	add_child(ip_request)
	ip_request.request_completed.connect(func(_result, _response_code, _headers, body):
		var ip = body.get_string_from_utf8()
		print("Public IP:", ip)
		var payload := JSON.stringify({"ip": ip, "port": PORT})
		http.request(MATCHMAKING_URL + "/host", ["Content-Type: application/json"], HTTPClient.METHOD_POST, payload)
		ip_request.queue_free()
	)
	ip_request.request("https://api.ipify.org")

func join_by_code(code: String) -> void:
	code = code.strip_edges()
	if code.to_lower() == "debug":
		print("Debug connection")
		_connect_to_host("127.0.0.1", PORT)
		return
	var http := HTTPRequest.new()
	add_child(http)
	http.request_completed.connect(func(_result, response_code, _headers, body):
		if response_code != 200:
			connection_failed.emit()
			http.queue_free()
			return
		var json = JSON.parse_string(body.get_string_from_utf8())
		var ip := str(json["ip"])
		var port := int(json["port"])
		print("Connecting to ", ip, ":", port)
		_connect_to_host(ip, port)
		http.queue_free()
	)
	http.request(MATCHMAKING_URL + "/room/" + code)

func _connect_to_host(ip: String, port: int) -> void:
	var peer := ENetMultiplayerPeer.new()
	var err := peer.create_client(ip, port)
	print("Connecting to ", ip, ":", port)
	if err != OK:
		connection_failed.emit()
		return
	multiplayer.multiplayer_peer = peer

func leave_game() -> void:
	if is_host and room_code != "":
		var http := HTTPRequest.new()
		add_child(http)
		http.request(MATCHMAKING_URL + "/room/" + room_code, [], HTTPClient.METHOD_DELETE)
	if multiplayer.multiplayer_peer:
		multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = null
