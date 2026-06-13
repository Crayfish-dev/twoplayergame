extends Player
class_name Player1

@export_group("Brain Spring")
@export var spring_stiffness: float = 300.0
@export var spring_damping: float   = 30.0
@export var lag_strength: float     = 0.1
@export var brain_max_distance: float = 2.5

@export_group("Hand Spring")
@export var hand_spring_stiffness: float = 200.0
@export var hand_spring_damping: float   = 25.0
@export var hand_lag_strength: float     = 0.01
@export var hand_max_distance: float     = 1.0

@export_group("Wheel")
@export var wheel_radius: float      = 8.0
@export var wheel_air_damping: float = 55.0

@onready var _brain:     Node2D          = $VisualNodes/Brain
@onready var _rest:      Node2D          = $VisualNodes/Head/BrainRestMarker
@onready var _wheel:     Node2D          = $VisualNodes/Wheel
@onready var _hand:      Node2D          = $VisualNodes/HandJoint1
@onready var arm_animation: AnimationPlayer = $ArmJointAnimationPlayer

var _brain_velocity: Vector2 = Vector2.ZERO
var _hand_velocity_y: float  = 0.0
var _wheel_spin_speed: float = 0.0
var _smooth_facing: float    = 1.0
var _hand_rest_y: float = 0.0
var flipping_off: bool = false

func _ready() -> void:
	super()
	_hand_rest_y = _hand.position.y
	print(
		name,
		" authority=",
		get_multiplayer_authority(),
		" local_peer=",
		multiplayer.get_unique_id()
	)

func _physics_process(delta: float) -> void:
	super(delta)
	_update_brain(delta)
	_update_hand(delta)
	_update_wheel(delta)
	flipping_off = Input.is_action_pressed("F")
	if $VisualNodes/WallCast.is_colliding() and not is_on_floor():
		var collider = $VisualNodes/WallCast.get_collider()
		on_wall = collider != null and collider.name != "MossTileMap"
	_animate_hand()

func _update_brain(delta: float) -> void:
	_smooth_facing = move_toward(_smooth_facing, float(facing_dir), delta * 12.0)
	var rest_pos: Vector2   = _rest.position
	var lag_offset: Vector2 = Vector2(-velocity.x * lag_strength * _smooth_facing, -velocity.y * lag_strength)
	var target: Vector2     = rest_pos + lag_offset
	var displacement: Vector2  = target - _brain.position
	var spring_force: Vector2  = displacement * spring_stiffness
	var damping_force: Vector2 = -_brain_velocity * spring_damping
	_brain_velocity += (spring_force + damping_force) * delta
	_brain.position += _brain_velocity * delta
	var offset: Vector2 = _brain.position - rest_pos
	if offset.length() > brain_max_distance:
		_brain.position = rest_pos + offset.normalized() * brain_max_distance
		var outward: Vector2 = offset.normalized()
		_brain_velocity -= outward * outward.dot(_brain_velocity)

func _update_hand(delta: float) -> void:
	var target_y: float = _hand_rest_y + (-velocity.y * hand_lag_strength)
	var displacement_y: float  = target_y - _hand.position.y
	var spring_force_y: float  = displacement_y * hand_spring_stiffness
	var damping_force_y: float = -_hand_velocity_y * hand_spring_damping
	_hand_velocity_y  += (spring_force_y + damping_force_y) * delta
	_hand.position.y  += _hand_velocity_y * delta
	var y_offset: float = _hand.position.y - _hand_rest_y
	if abs(y_offset) > hand_max_distance:
		_hand.position.y = _hand_rest_y + sign(y_offset) * hand_max_distance
		if sign(_hand_velocity_y) == sign(y_offset):
			_hand_velocity_y = 0.0

func _animate_hand() -> void:
	var target: String
	if on_wall:
		target = "climb"
	elif flipping_off:
		target = "flip_off"
	elif is_pushing:
		target = "push"
	elif abs(velocity.x) >= 100.0:
		target = "walk"
	else:
		target = "idle"
	if arm_animation.current_animation != target:
		arm_animation.play(target)

func _update_wheel(delta: float) -> void:
	if is_on_floor():
		var flip: float = visual_nodes.scale.x if visual_nodes != null else 1.0
		_wheel_spin_speed = (velocity.x / wheel_radius) * flip
	else:
		_wheel_spin_speed = move_toward(_wheel_spin_speed, 0.0, wheel_air_damping * delta)
	_wheel.rotation += _wheel_spin_speed * delta
