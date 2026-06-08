extends Player
class_name Player2

@onready var animation: AnimationPlayer = $AnimationPlayer
@onready var collision: CollisionShape2D = $Collision
@export var shapes: Array[PackedScene] = []

var selected_shape := 0
var current_shape: RigidBody2D = null

const AIR_THRESHOLD := 40.0
const SLOW_WALK_DURATION := 0.18
var _slow_walk_timer := 0.0
var _was_idle := true

func _ready() -> void:
	super()
	print(name, " authority=", get_multiplayer_authority(), " local_peer=", multiplayer.get_unique_id())

func _physics_process(delta: float) -> void:
	if current_shape:
		_follow_shape()
		_handle_shape_toggle()
		return
	super(delta)
	_animate()
	if !is_multiplayer_authority():
		return
	_handle_shape_selection()
	_handle_shape_toggle()

func _follow_shape() -> void:
	if current_shape:
		global_position = current_shape.global_position

func _handle_shape_selection() -> void:
	if !Input.is_action_just_pressed("tab"):
		return
	if shapes.is_empty():
		selected_shape = -1
		return
	selected_shape += 1
	if selected_shape >= shapes.size():
		selected_shape = 0
	squish_and_stretch(Vector2(1.2 * facing_dir, 0.8), 0.08)

func _handle_shape_toggle() -> void:
	if !is_multiplayer_authority():
		return
	if !Input.is_action_just_pressed("W"):
		return
	if current_shape:
		_request_unshape()
	else:
		_request_shape()

func _request_shape() -> void:
	if selected_shape < 0:
		return
	if shapes.is_empty():
		return
	if $ShapeCast.is_colliding():
		return
	_shape.rpc(selected_shape)

func _request_unshape() -> void:
	_unshape.rpc()

@rpc("any_peer", "call_local", "reliable")
func _shape(shape_index: int) -> void:
	if current_shape:
		return
	collision.disabled = true
	if visual_nodes:
		visual_nodes.visible = false
	current_shape = shapes[shape_index].instantiate()
	get_parent().add_child(current_shape)
	current_shape.global_position = global_position
	current_shape.scale = Vector2.ZERO
	velocity = Vector2.ZERO
	var tween := create_tween()
	tween.set_ease(Tween.EASE_IN_OUT)
	tween.set_trans(Tween.TRANS_CUBIC)
	tween.tween_property(current_shape, "scale", Vector2.ONE, 0.2)

func _find_safe_unshape_position(origin: Vector2) -> Variant:
	var offsets := [
		Vector2.ZERO,
		Vector2.UP * 4,
		Vector2.DOWN * 4,
		Vector2.LEFT * 4,
		Vector2.RIGHT * 4,
		Vector2.UP * 8,
		Vector2.DOWN * 8,
		Vector2.LEFT * 8,
		Vector2.RIGHT * 8,
		Vector2(-8, -8),
		Vector2(8, -8),
		Vector2(-8, 8),
		Vector2(8, 8),
		Vector2.UP * 16,
		Vector2.DOWN * 16,
		Vector2.LEFT * 16,
		Vector2.RIGHT * 16
	]

	for offset in offsets:
		var pos = origin + offset
		if _can_unshape_at(pos):
			return pos

	return null

func _can_unshape_at(pos: Vector2) -> bool:
	if collision.shape == null:
		return false

	var query := PhysicsShapeQueryParameters2D.new()

	query.shape = collision.shape

	query.transform = Transform2D(0.0, pos)

	query.collision_mask = collision_mask

	query.exclude = [self]

	var results := get_world_2d().direct_space_state.intersect_shape(query)

	return results.is_empty()

@rpc("any_peer", "call_local", "reliable")
func _unshape() -> void:
	if !current_shape:
		return

	var shape_to_free := current_shape

	var safe_position = _find_safe_unshape_position(shape_to_free.global_position)

	if safe_position == null:
		return

	if shape_to_free is RigidBody2D:
		shape_to_free.freeze = true

	current_shape = null

	collision.disabled = false

	if visual_nodes:
		visual_nodes.visible = true

	global_position = safe_position

	velocity = Vector2.ZERO

	var tween := create_tween()

	tween.set_ease(Tween.EASE_IN_OUT)

	tween.set_trans(Tween.TRANS_CUBIC)

	tween.tween_property(shape_to_free, "scale", Vector2.ZERO, 0.2)

	await tween.finished

	shape_to_free.queue_free()

func _animate() -> void:
	if current_shape:
		return
	var anim := ""
	if is_on_floor():
		var spd := absf(velocity.x)
		var moving := input_dir != 0
		if spd < 1.0 or !moving:
			anim = "idle"
			_was_idle = true
			_slow_walk_timer = 0.0
		else:
			if _was_idle:
				_slow_walk_timer = SLOW_WALK_DURATION
				_was_idle = false
			if _slow_walk_timer > 0.0:
				_slow_walk_timer -= get_physics_process_delta_time()
				anim = "slow_walk"
			else:
				anim = "walk"
	else:
		_was_idle = false
		_slow_walk_timer = 0.0
		if velocity.y < -AIR_THRESHOLD:
			anim = "jump"
		elif velocity.y > AIR_THRESHOLD:
			anim = "fall"
		else:
			anim = "air"
	if animation.current_animation != anim:
		animation.play(anim)
