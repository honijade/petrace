class_name RacerBase
extends CharacterBody2D
## Shared 2D platformer physics, race state, and placeholder visuals for racers.

const GRAVITY: float = 1200.0
const MAX_FALL_SPEED: float = 900.0
const BOOST_MULTIPLIER: float = 1.5
const BOOST_DURATION: float = 1.1
const BOUNCE_VELOCITY: float = -760.0
const STUN_DURATION: float = 0.45
const COLLIDER_SIZE: Vector2 = Vector2(28.0, 34.0)

var base_speed: float = 320.0
var jump_velocity: float = -520.0
var racing_enabled: bool = false
var finished: bool = false
var fall_limit_y: float = 1000.0

var _boost_timer: float = 0.0
var _stun_timer: float = 0.0
var _safe_sample_timer: float = 0.0
var _safe_position: Vector2 = Vector2.ZERO
var _last_grounded_sample: Vector2 = Vector2.ZERO
var _checkpoint_x: float = -INF

var _visual_root: Node2D = null


func _ready() -> void:
	collision_layer = 2
	collision_mask = 1

	var collider: CollisionShape2D = CollisionShape2D.new()
	var shape: RectangleShape2D = RectangleShape2D.new()
	shape.size = COLLIDER_SIZE
	collider.shape = shape
	add_child(collider)

	_visual_root = Node2D.new()
	add_child(_visual_root)
	_build_visuals(_visual_root)


func _physics_process(delta: float) -> void:
	if finished or not racing_enabled:
		velocity.x = 0.0
		_apply_gravity(delta)
		move_and_slide()
		return

	if _boost_timer > 0.0:
		_boost_timer = maxf(0.0, _boost_timer - delta)

	if _stun_timer > 0.0:
		_stun_timer = maxf(0.0, _stun_timer - delta)
		velocity.x = 0.0
		_apply_gravity(delta)
		move_and_slide()
		_update_visual_feedback()
		return

	_apply_gravity(delta)
	_step_racer(delta)
	move_and_slide()
	_update_safe_position(delta)
	_update_facing()
	_update_visual_feedback()

	if global_position.y > fall_limit_y:
		hit_hazard()


## Override in subclasses to build character placeholder shapes.
func _build_visuals(_root: Node2D) -> void:
	pass


## Override in subclasses to control horizontal movement and jumping.
func _step_racer(_delta: float) -> void:
	pass


func initialize_spawn(spawn_pos: Vector2, p_fall_limit_y: float) -> void:
	global_position = spawn_pos
	fall_limit_y = p_fall_limit_y
	_safe_position = spawn_pos
	_last_grounded_sample = spawn_pos
	_checkpoint_x = spawn_pos.x
	velocity = Vector2.ZERO
	finished = false
	_boost_timer = 0.0
	_stun_timer = 0.0


func set_racing_enabled(enabled: bool) -> void:
	racing_enabled = enabled


func mark_finished() -> void:
	finished = true
	racing_enabled = false
	_boost_timer = 0.0


func get_current_speed() -> float:
	if _boost_timer > 0.0:
		return base_speed * BOOST_MULTIPLIER
	return base_speed


func apply_boost() -> void:
	if finished:
		return
	_boost_timer = BOOST_DURATION


func apply_bounce() -> void:
	if finished:
		return
	velocity.y = BOUNCE_VELOCITY
	_on_bounced()


func set_checkpoint(pos: Vector2) -> void:
	if pos.x > _checkpoint_x:
		_checkpoint_x = pos.x
		_safe_position = pos
		_last_grounded_sample = pos


func hit_hazard() -> void:
	if finished or _stun_timer > 0.0:
		return
	_stun_timer = STUN_DURATION
	_boost_timer = 0.0
	velocity = Vector2.ZERO
	global_position = _safe_position


func is_stunned() -> bool:
	return _stun_timer > 0.0


func is_boosted() -> bool:
	return _boost_timer > 0.0


func _on_bounced() -> void:
	pass


func _apply_gravity(delta: float) -> void:
	if not is_on_floor():
		velocity.y = minf(velocity.y + GRAVITY * delta, MAX_FALL_SPEED)


func _update_safe_position(delta: float) -> void:
	if is_on_floor():
		_safe_sample_timer += delta
		if _safe_sample_timer >= 0.35:
			_safe_sample_timer = 0.0
			_safe_position = _last_grounded_sample
			_last_grounded_sample = global_position
	else:
		_safe_sample_timer = 0.0


func _update_facing() -> void:
	if _visual_root == null:
		return
	if velocity.x > 5.0:
		_visual_root.scale.x = 1.0
	elif velocity.x < -5.0:
		_visual_root.scale.x = -1.0


func _update_visual_feedback() -> void:
	if _visual_root == null:
		return
	if _stun_timer > 0.0:
		_visual_root.modulate = Color(1.0, 0.35, 0.35, 0.75)
	elif _boost_timer > 0.0:
		_visual_root.modulate = Color(1.25, 1.25, 0.75, 1.0)
	else:
		_visual_root.modulate = Color.WHITE
