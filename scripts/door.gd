# Door.gd, complicate login ngl
extends StaticBody2D
class_name Door

@export var color: Color = Color.YELLOW

var _button_sources: Dictionary = {}
var _lever_locked := false
var _panel_activated := false
var _is_open := false

func _ready() -> void:
	$Lines.modulate = color
	$Animation.play("closed")

func open_by(source: Node) -> void:
	if source is Lever:
		_set_lever_locked.rpc(true)
	elif source is PressureButton:
		_set_button_state.rpc(source.get_path(), true)
	elif source is ControlPanel:
		_set_panel_activated.rpc(true)

func close_by(source: Node) -> void:
	if source is PressureButton:
		_set_button_state.rpc(source.get_path(), false)
	elif source is ControlPanel:
		_set_panel_activated.rpc(false)

func _should_be_open() -> bool:
	if _lever_locked:
		return true
	if _panel_activated:
		return true
	for pressed in _button_sources.values():
		if pressed:
			return true
	return false

func _update_state() -> void:
	var should_open := _should_be_open()
	if should_open == _is_open:
		return
	_is_open = should_open
	if _is_open:
		$Animation.play("opening")
	else:
		$Animation.play("closing")

@rpc("authority", "call_local", "reliable")
func _set_button_state(path: NodePath, state: bool) -> void:
	_button_sources[path] = state
	_update_state()

@rpc("authority", "call_local", "reliable")
func _set_lever_locked(state: bool) -> void:
	_lever_locked = state
	_update_state()

@rpc("authority", "call_local", "reliable")
func _set_panel_activated(state: bool) -> void:
	_panel_activated = state
	_update_state()

func _on_animation_animation_finished(anim_name: StringName) -> void:
	if anim_name == "opening":
		$Animation.play("open")
	elif anim_name == "closing":
		$Animation.play("closed")
