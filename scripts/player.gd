extends CharacterBody2D
class_name Player

@export_group("Movement")
@export var max_speed: float = 130.0
@export var acceleration: float = 1200.0
@export var deceleration: float = 1600.0
@export var air_acceleration: float = 700.0
@export var air_deceleration: float = 500.0
@export var default_max_vertical_speed: float = 420.0
@export var wall_max_vertical_speed: float = 10.0
@export var gravity_multiplier: float = 0.8

@export_group("Abilities")
@export var can_jump: bool = true
@export var can_wall_jump: bool = true
@export var min_tracking_distance: float = 80.0

@export_group("Jump")
@export var jump_velocity: float = -335.0
@export var coyote_time: float = 0.12
@export var jump_buffer_time: float = 0.15
@export var variable_jump_cut: float = 0.45
@export var fall_gravity_scale: float = 2.2
@export var rise_gravity_scale: float = 1.2

@export_group("Wall Jump")
@export var wall_jump_horizontal_velocity: float = 220.0
@export var wall_jump_vertical_velocity: float = -300.0
@export var moss_wall_max_vertical_speed: float = 40.0

@export_group("Squash and Stretch")
@export var jump_stretch: float = 0.2
@export var jump_stretch_speed: float = 0.2
@export var land_stretch: float = 0.2
@export var land_stretch_speed: float = 0.1
@export var turning_stretch: float = 0.05
@export var turning_stretch_speed: float = 0.05

@export_group("Physics Interaction")
@export var push_force: float = 80.0
@export var opening: bool = false

@export_group("Respawn")
@export var death_y_threshold: float = 600.0
@export var invulnerability_duration: float = 0.8

@export_group("Nodes")
@export var visual_nodes: Node2D = null

var _gravity: float = ProjectSettings.get_setting("physics/2d/default_gravity") * gravity_multiplier

var _coyote_timer: float = 0.0
var _jump_buffer_timer: float = 0.0
var _jump_held: bool = false

var facing_dir: int = 1
var input_dir: int = 0
var is_pushing: bool = false

var _was_on_floor: bool = false
var _stretch_tween: Tween = null
var tracking: bool = false

var other_player: Player = null
var other_pl_distance: float = 0.0
var in_acid: bool = false

var last_safe_position: Vector2 = Vector2.ZERO
var _safe_position_candidate: Vector2 = Vector2.ZERO
var _grounded_time: float = 0.0
var is_invulnerable: bool = false
var _invulnerability_timer: float = 0.0
var on_wall: bool = false
var current_control: ControlPanel = null
var on_moss: bool = false

const SAFE_POSITION_CONFIRM_TIME := 0.5

signal on_landed
signal on_facing_direction_changed(new_dir: int)
signal died

func _ready() -> void:
	on_landed.connect(_on_landed)
	on_facing_direction_changed.connect(_on_facing_changed)
	last_safe_position = global_position
	for player in get_tree().get_nodes_in_group("players"):
		if player != self:
			other_player = player
			break

func _physics_process(delta: float) -> void:
	_was_on_floor = is_on_floor()

	_tick_timers(delta)
	_apply_gravity(delta)

	if is_multiplayer_authority():
		_handle_horizontal(delta)
		_handle_jump()
		_push_rigidbodies()

		if $Pivot:
			$Pivot.visible = tracking

		if Input.is_action_just_pressed("Z") and other_pl_distance > min_tracking_distance:
			tracking = not tracking

		if other_player:
			other_pl_distance = global_position.distance_to(other_player.global_position)
			if $Pivot:
				$Pivot.look_at(other_player.global_position)
		else:
			for player in get_tree().get_nodes_in_group("players"):
				if player != self:
					other_player = player
					break

		if other_pl_distance <= min_tracking_distance:
			tracking = false

		opening = Input.is_action_pressed("E")

		if global_position.y > death_y_threshold:
			_die.rpc()

	if is_invulnerable:
		_invulnerability_timer -= delta
		if _invulnerability_timer <= 0.0:
			is_invulnerable = false
			if visual_nodes:
				visual_nodes.modulate.a = 1.0

	if is_on_floor() and abs(velocity.x) <= max_speed and not in_acid:

		for i in get_slide_collision_count():
			var col := get_slide_collision(i)
			if col.get_collider() is TileMapLayer and col.get_collider().name == "MossTileMap":
				on_moss = true
				break

		if not on_moss:
			_grounded_time += delta
			_safe_position_candidate = global_position
			if _grounded_time >= SAFE_POSITION_CONFIRM_TIME:
				last_safe_position = _safe_position_candidate
		else:
			_grounded_time = 0.0
	else:
		_grounded_time = 0.0

	move_and_slide()

	if is_on_wall_only_side() and can_wall_jump and on_wall:
		var fall_cap := moss_wall_max_vertical_speed if on_moss else wall_max_vertical_speed
		velocity.y = clamp(velocity.y, -default_max_vertical_speed, fall_cap)
	else:
		velocity.y = clamp(velocity.y, -default_max_vertical_speed, default_max_vertical_speed)
		on_wall = false

	_update_facing()

	if not _was_on_floor and is_on_floor():
		on_landed.emit()

@rpc("any_peer", "call_local", "reliable")
func _die() -> void:
	if is_invulnerable:
		return
	died.emit()
	global_position = last_safe_position
	velocity = Vector2.ZERO
	is_invulnerable = true
	_invulnerability_timer = invulnerability_duration
	_start_invulnerability_flash()
	in_acid = false

func _start_invulnerability_flash() -> void:
	if visual_nodes == null:
		return
	var tween := create_tween()
	tween.set_loops(int(invulnerability_duration / 0.2))
	tween.tween_property(visual_nodes, "modulate:a", 0.2, 0.1)
	tween.tween_property(visual_nodes, "modulate:a", 1.0, 0.1)

func _on_landed() -> void:
	squish_and_stretch(
		Vector2(1.0 + land_stretch, 1.0 - land_stretch),
		land_stretch_speed
	)

func _on_facing_changed(_new_dir: int) -> void:
	squish_and_stretch(
		Vector2(1.0 + turning_stretch, 1.0 - turning_stretch),
		turning_stretch_speed
	)

func _update_facing() -> void:
	if velocity.x == 0.0:
		return

	var new_dir := int(signf(velocity.x))

	if new_dir != facing_dir:
		facing_dir = new_dir
		on_facing_direction_changed.emit(facing_dir)

	if visual_nodes:
		visual_nodes.scale.x = float(facing_dir)

func squish_and_stretch(target_scale: Vector2, duration: float) -> void:
	if visual_nodes == null:
		return

	if _stretch_tween:
		_stretch_tween.kill()

	_stretch_tween = create_tween()
	_stretch_tween.set_ease(Tween.EASE_IN_OUT)
	_stretch_tween.set_trans(Tween.TRANS_CUBIC)
	_stretch_tween.tween_property(visual_nodes, "scale", target_scale, duration)
	_stretch_tween.tween_property(visual_nodes, "scale", Vector2(float(facing_dir), 1.0), duration)

func _tick_timers(delta: float) -> void:
	if is_on_floor():
		_coyote_timer = coyote_time
	else:
		_coyote_timer = max(_coyote_timer - delta, 0.0)

	if is_multiplayer_authority() and Input.is_action_just_pressed("space"):
		_jump_buffer_timer = jump_buffer_time
	else:
		_jump_buffer_timer = max(_jump_buffer_timer - delta, 0.0)

func _apply_gravity(delta: float) -> void:
	if is_on_floor():
		velocity.y = 0.0
		return

	_jump_held = is_multiplayer_authority() and Input.is_action_pressed("space")

	var scale := rise_gravity_scale

	if velocity.y > 0.0:
		scale = fall_gravity_scale
	elif velocity.y < 0.0 and !_jump_held:
		scale = fall_gravity_scale

	velocity.y += _gravity * scale * delta

func _handle_horizontal(delta: float) -> void:
	var dir := Input.get_axis("A", "D")
	input_dir = int(signf(dir))

	var accel := acceleration if is_on_floor() else air_acceleration
	var decel := deceleration if is_on_floor() else air_deceleration

	if dir != 0.0:
		velocity.x = move_toward(velocity.x, max_speed * dir, accel * delta)
	else:
		velocity.x = move_toward(velocity.x, 0.0, decel * delta)

func _handle_jump() -> void:
	if !can_jump and !can_wall_jump:
		return

	if _jump_buffer_timer > 0.0:
		if can_jump and _coyote_timer > 0.0:
			jump()
		elif can_wall_jump and is_on_wall() and !is_on_floor() and on_wall:
			wall_jump()

	if Input.is_action_just_released("space"):
		_cut_jump()

func is_on_wall_only_side() -> bool:
	return is_on_wall() and !is_on_floor()

func wall_jump() -> void:
	velocity.x = -facing_dir * wall_jump_horizontal_velocity
	velocity.y = wall_jump_vertical_velocity
	_jump_buffer_timer = 0.0
	_coyote_timer = 0.0

	var sx := (1.0 - jump_stretch) * float(-facing_dir)
	squish_and_stretch(Vector2(sx, 1.0 + jump_stretch), jump_stretch_speed)

func _push_rigidbodies() -> void:
	is_pushing = false

	if input_dir == 0:
		return

	for i in get_slide_collision_count():
		var col := get_slide_collision(i)

		if !(col.get_collider() is RigidBody2D):
			continue

		var rb := col.get_collider() as RigidBody2D
		var push_dir := -col.get_normal()

		if push_dir.dot(Vector2(float(input_dir), 0.0)) <= 0.0:
			continue

		is_pushing = true
		rb.apply_central_impulse(push_dir * push_force)

func jump() -> void:
	if !can_jump:
		return

	velocity.y = jump_velocity
	_coyote_timer = 0.0
	_jump_buffer_timer = 0.0

	var sx := (1.0 - jump_stretch) * float(facing_dir)
	squish_and_stretch(Vector2(sx, 1.0 + jump_stretch), jump_stretch_speed)

func _cut_jump() -> void:
	if velocity.y < 0.0:
		velocity.y *= variable_jump_cut
