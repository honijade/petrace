class_name PlayerDog
extends RacerBase
## Player-controlled dog racer with coyote time, jump buffering, and variable jump height.

const ACCELERATION: float = 2200.0
const AIR_ACCELERATION: float = 1500.0
const FRICTION: float = 2000.0
const COYOTE_TIME: float = 0.10
const JUMP_BUFFER_TIME: float = 0.10

## --- Wall jumping (Super Meat Boy / Hollow Knight feel) ---
@export var wall_slide_speed: float = 95.0
## Horizontal kick away from the wall. Smaller = easier to come back to the same wall.
@export var wall_jump_push: float = 250.0
@export var wall_jump_velocity: float = -520.0
## Time after a wall jump where steering is disabled. Smaller = turn around sooner.
@export var wall_jump_lock_time: float = 0.09
## How close (px) to a wall still counts as touching it.
@export var wall_stick_distance: float = 8.0
## Grace time to wall jump after leaving a wall.
@export var wall_coyote_time: float = 0.14
## Air acceleration right after a wall jump (fast turnaround back to the wall).
@export var wall_air_accel: float = 4200.0
@export var wall_air_accel_window: float = 0.6

var _coyote_timer: float = 0.0
var _jump_buffer_timer: float = 0.0
var _wall_coyote_timer: float = 0.0
var _wall_lock_timer: float = 0.0
var _last_wall_normal_x: float = 0.0
var _since_wall_jump: float = 99.0
var _tail_node: ColorRect = null
var _tail_time: float = 0.0


func _ready() -> void:
	base_speed = 320.0
	jump_velocity = -520.0
	super._ready()


func _build_visuals(root: Node2D) -> void:
	# Body (warm golden brown)
	var body: ColorRect = ColorRect.new()
	body.color = Color(0.76, 0.50, 0.24)
	body.size = Vector2(28.0, 22.0)
	body.position = Vector2(-14.0, -5.0)
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(body)

	# Head
	var head: ColorRect = ColorRect.new()
	head.color = Color(0.82, 0.56, 0.28)
	head.size = Vector2(16.0, 14.0)
	head.position = Vector2(0.0, -17.0)
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(head)

	# Snout + nose
	var snout: ColorRect = ColorRect.new()
	snout.color = Color(0.92, 0.78, 0.60)
	snout.size = Vector2(8.0, 7.0)
	snout.position = Vector2(12.0, -11.0)
	snout.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(snout)

	var nose: ColorRect = ColorRect.new()
	nose.color = Color(0.12, 0.10, 0.10)
	nose.size = Vector2(4.0, 4.0)
	nose.position = Vector2(17.0, -12.0)
	nose.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(nose)

	# Floppy ear
	var ear: ColorRect = ColorRect.new()
	ear.color = Color(0.45, 0.25, 0.12)
	ear.size = Vector2(6.0, 11.0)
	ear.position = Vector2(1.0, -15.0)
	ear.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(ear)

	# Eye
	var eye: ColorRect = ColorRect.new()
	eye.color = Color(0.10, 0.10, 0.12)
	eye.size = Vector2(3.0, 3.0)
	eye.position = Vector2(10.0, -14.0)
	eye.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(eye)

	# Red collar
	var collar: ColorRect = ColorRect.new()
	collar.color = Color(0.88, 0.18, 0.18)
	collar.size = Vector2(10.0, 4.0)
	collar.position = Vector2(1.0, -5.0)
	collar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(collar)

	# Wagging tail
	_tail_node = ColorRect.new()
	_tail_node.color = Color(0.68, 0.42, 0.18)
	_tail_node.size = Vector2(10.0, 4.0)
	_tail_node.position = Vector2(-21.0, -4.0)
	_tail_node.pivot_offset = Vector2(10.0, 2.0)
	_tail_node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_tail_node)


func _step_racer(delta: float) -> void:
	var move_dir: float = _get_move_axis()

	_since_wall_jump += delta

	if is_on_floor():
		_coyote_timer = COYOTE_TIME
		_wall_coyote_timer = 0.0
		_wall_lock_timer = 0.0
		_since_wall_jump = 99.0
	else:
		_coyote_timer = maxf(0.0, _coyote_timer - delta)

	if _wall_lock_timer > 0.0:
		_wall_lock_timer = maxf(0.0, _wall_lock_timer - delta)

	var wall_normal_x: float = _probe_wall()
	if wall_normal_x != 0.0 and _wall_lock_timer <= 0.0:
		_last_wall_normal_x = wall_normal_x
		_wall_coyote_timer = wall_coyote_time
		if move_dir * wall_normal_x < -0.1 and velocity.y > 0.0:
			velocity.y = minf(velocity.y, wall_slide_speed)
	else:
		_wall_coyote_timer = maxf(0.0, _wall_coyote_timer - delta)

	if _is_jump_just_pressed():
		_jump_buffer_timer = JUMP_BUFFER_TIME
	else:
		_jump_buffer_timer = maxf(0.0, _jump_buffer_timer - delta)

	if _jump_buffer_timer > 0.0:
		if _coyote_timer > 0.0:
			velocity.y = jump_velocity
			_coyote_timer = 0.0
			_jump_buffer_timer = 0.0
		elif _wall_coyote_timer > 0.0 and _wall_lock_timer <= 0.0:
			velocity.y = wall_jump_velocity
			velocity.x = _last_wall_normal_x * wall_jump_push
			_wall_coyote_timer = 0.0
			_jump_buffer_timer = 0.0
			_wall_lock_timer = wall_jump_lock_time
			_since_wall_jump = 0.0

	if _is_jump_just_released() and velocity.y < -180.0:
		velocity.y *= 0.55

	if _wall_lock_timer <= 0.0:
		var target_speed: float = move_dir * get_current_speed()
		var accel: float = ACCELERATION
		if not is_on_floor():
			accel = wall_air_accel if _since_wall_jump < wall_air_accel_window else AIR_ACCELERATION
		if not is_zero_approx(move_dir):
			velocity.x = move_toward(velocity.x, target_speed, accel * delta)
		else:
			velocity.x = move_toward(velocity.x, 0.0, FRICTION * delta)

	_animate_tail(delta)


func _on_bounced() -> void:
	_since_wall_jump = 99.0
	_coyote_timer = 0.0
	_jump_buffer_timer = 0.0
	_wall_coyote_timer = 0.0
	_wall_lock_timer = 0.0


func hit_hazard() -> void:
	super.hit_hazard()
	_coyote_timer = 0.0
	_jump_buffer_timer = 0.0
	_wall_coyote_timer = 0.0
	_wall_lock_timer = 0.0


## Returns the wall's normal x (+1 = wall on the left, -1 = wall on the right), or 0.
## Checks a few pixels sideways so you don't have to be pressed exactly against the wall.
func _probe_wall() -> float:
	if is_on_floor():
		return 0.0
	if is_on_wall_only():
		var normal_x: float = get_wall_normal().x
		if not is_zero_approx(normal_x):
			return signf(normal_x)
	if test_move(global_transform, Vector2(wall_stick_distance, 0.0)):
		return -1.0
	if test_move(global_transform, Vector2(-wall_stick_distance, 0.0)):
		return 1.0
	return 0.0


func _animate_tail(delta: float) -> void:
	if _tail_node == null:
		return
	_tail_time += delta * (14.0 if absf(velocity.x) > 20.0 else 7.0)
	_tail_node.rotation_degrees = -25.0 + sin(_tail_time) * 20.0


func _get_move_axis() -> float:
	if InputMap.has_action(&"move_left") and InputMap.has_action(&"move_right"):
		return Input.get_axis(&"move_left", &"move_right")
	return Input.get_axis(&"ui_left", &"ui_right")


func _is_jump_just_pressed() -> bool:
	if InputMap.has_action(&"jump"):
		return Input.is_action_just_pressed(&"jump")
	return Input.is_action_just_pressed(&"ui_accept")


func _is_jump_just_released() -> bool:
	if InputMap.has_action(&"jump"):
		return Input.is_action_just_released(&"jump")
	return Input.is_action_just_released(&"ui_accept")
