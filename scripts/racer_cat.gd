class_name RacerCat
extends RacerBase
## AI rival cat that navigates platforms, gaps, and hazards using RayCast2D sensors.

const ACCELERATION: float = 1900.0

var _jump_cooldown_duration: float = 0.25
var _jump_cooldown_timer: float = 0.0
var _wall_jump_lock: float = 0.0
var _move_dir: float = 1.0
var _air_from_wall_jump: bool = false
var _stuck_timer: float = 0.0
var _backtrack_timer: float = 0.0
var _best_x: float = -INF

var _wall_ray: RayCast2D = null
var _high_wall_ray: RayCast2D = null
var _floor_ahead_ray: RayCast2D = null
var _hazard_ray: RayCast2D = null
var _wall_hazard_ray: RayCast2D = null
var _tail_node: Polygon2D = null
var _tail_time: float = 0.0


func _init() -> void:
	base_speed = 250.0
	jump_velocity = -500.0


func _ready() -> void:
	super._ready()
	_setup_sensors()


func configure_from_level(config: LevelConfig) -> void:
	base_speed = config.cat_speed
	jump_velocity = config.cat_jump_velocity
	_jump_cooldown_duration = config.cat_jump_cooldown


func initialize_spawn(spawn_pos: Vector2, p_fall_limit_y: float) -> void:
	super.initialize_spawn(spawn_pos, p_fall_limit_y)
	_best_x = spawn_pos.x
	_stuck_timer = 0.0
	_backtrack_timer = 0.0
	_jump_cooldown_timer = 0.0
	_wall_jump_lock = 0.0
	_move_dir = 1.0
	_air_from_wall_jump = false


func hit_hazard() -> void:
	super.hit_hazard()
	_best_x = global_position.x
	_stuck_timer = 0.0
	_backtrack_timer = 0.0
	_wall_jump_lock = 0.0
	_move_dir = 1.0
	_air_from_wall_jump = false


func _build_visuals(root: Node2D) -> void:
	# Body (sleek slate-tuxedo cat)
	var body: ColorRect = ColorRect.new()
	body.color = Color(0.22, 0.22, 0.30)
	body.size = Vector2(26.0, 20.0)
	body.position = Vector2(-13.0, -3.0)
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(body)

	# White chest patch
	var chest: ColorRect = ColorRect.new()
	chest.color = Color(0.94, 0.94, 0.96)
	chest.size = Vector2(8.0, 12.0)
	chest.position = Vector2(4.0, -1.0)
	chest.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(chest)

	# Head
	var head: ColorRect = ColorRect.new()
	head.color = Color(0.25, 0.25, 0.34)
	head.size = Vector2(15.0, 14.0)
	head.position = Vector2(0.0, -16.0)
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(head)

	# Pointy cat ears
	var left_ear: Polygon2D = Polygon2D.new()
	left_ear.color = Color(0.25, 0.25, 0.34)
	left_ear.polygon = PackedVector2Array([
		Vector2(1.0, -15.0),
		Vector2(4.0, -24.0),
		Vector2(7.0, -15.0),
	])
	root.add_child(left_ear)

	var right_ear: Polygon2D = Polygon2D.new()
	right_ear.color = Color(0.25, 0.25, 0.34)
	right_ear.polygon = PackedVector2Array([
		Vector2(8.0, -15.0),
		Vector2(11.0, -24.0),
		Vector2(14.0, -15.0),
	])
	root.add_child(right_ear)

	# Green cat eye
	var eye: ColorRect = ColorRect.new()
	eye.color = Color(0.45, 0.95, 0.35)
	eye.size = Vector2(4.0, 3.0)
	eye.position = Vector2(9.0, -12.0)
	eye.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(eye)

	# Upright swishing tail
	_tail_node = Polygon2D.new()
	_tail_node.color = Color(0.22, 0.22, 0.30)
	_tail_node.position = Vector2(-12.0, -1.0)
	_tail_node.polygon = PackedVector2Array([
		Vector2(0.0, 2.0),
		Vector2(-7.0, -8.0),
		Vector2(-4.0, -16.0),
		Vector2(-1.0, -15.0),
		Vector2(-3.0, -8.0),
		Vector2(2.0, 0.0),
	])
	root.add_child(_tail_node)


func _setup_sensors() -> void:
	_wall_ray = RayCast2D.new()
	_wall_ray.position = Vector2(0.0, 6.0)
	_wall_ray.target_position = Vector2(28.0, 0.0)
	_wall_ray.collision_mask = 1
	add_child(_wall_ray)

	_high_wall_ray = RayCast2D.new()
	_high_wall_ray.position = Vector2(0.0, -8.0)
	_high_wall_ray.target_position = Vector2(32.0, 0.0)
	_high_wall_ray.collision_mask = 1
	add_child(_high_wall_ray)

	_floor_ahead_ray = RayCast2D.new()
	_floor_ahead_ray.position = Vector2(18.0, 0.0)
	_floor_ahead_ray.target_position = Vector2(0.0, 34.0)
	_floor_ahead_ray.collision_mask = 1
	add_child(_floor_ahead_ray)

	_hazard_ray = RayCast2D.new()
	_hazard_ray.position = Vector2(6.0, 6.0)
	_hazard_ray.target_position = Vector2(36.0, 16.0)
	_hazard_ray.collision_mask = 4
	_hazard_ray.collide_with_areas = true
	_hazard_ray.collide_with_bodies = false
	add_child(_hazard_ray)

	_wall_hazard_ray = RayCast2D.new()
	_wall_hazard_ray.position = Vector2(0.0, 0.0)
	_wall_hazard_ray.target_position = Vector2(140.0, 0.0)
	_wall_hazard_ray.collision_mask = 4
	_wall_hazard_ray.collide_with_areas = true
	_wall_hazard_ray.collide_with_bodies = false
	add_child(_wall_hazard_ray)


func _step_racer(delta: float) -> void:
	if _jump_cooldown_timer > 0.0:
		_jump_cooldown_timer = maxf(0.0, _jump_cooldown_timer - delta)
	if _wall_jump_lock > 0.0:
		_wall_jump_lock = maxf(0.0, _wall_jump_lock - delta)

	if is_on_floor():
		_move_dir = 1.0
		_air_from_wall_jump = false

	if global_position.x > _best_x + 4.0 or _air_from_wall_jump:
		if global_position.x > _best_x + 4.0:
			_best_x = global_position.x
		_stuck_timer = 0.0
	else:
		_stuck_timer += delta

	# Wall jump when airborne and touching a vertical wall
	if is_on_wall_only() and _wall_jump_lock <= 0.0 and velocity.y >= -60.0:
		var wall_normal_x: float = get_wall_normal().x
		if not is_zero_approx(wall_normal_x):
			velocity.y = jump_velocity
			velocity.x = wall_normal_x * get_current_speed()
			_move_dir = wall_normal_x
			_wall_jump_lock = 0.14
			_air_from_wall_jump = true
			_stuck_timer = 0.0

	# Avoid steering into a spiked wall after a wall jump
	if _air_from_wall_jump and _wall_jump_lock <= 0.0:
		_wall_hazard_ray.target_position.x = _move_dir * 140.0
		_wall_hazard_ray.force_raycast_update()
		if _wall_hazard_ray.is_colliding():
			var collider: Object = _wall_hazard_ray.get_collider()
			if collider is Node and (collider as Node).is_in_group(&"hazard"):
				_move_dir = -_move_dir

	var move_dir: float = _move_dir
	if _backtrack_timer > 0.0:
		_backtrack_timer = maxf(0.0, _backtrack_timer - delta)
		move_dir = -1.0
	elif _stuck_timer > 1.4:
		_backtrack_timer = 0.30
		_stuck_timer = 0.0
		move_dir = -1.0

	if _wall_jump_lock <= 0.0:
		var target_speed: float = move_dir * get_current_speed()
		velocity.x = move_toward(velocity.x, target_speed, ACCELERATION * delta)

	if is_on_floor() and _jump_cooldown_timer <= 0.0 and _should_jump():
		velocity.y = jump_velocity
		_jump_cooldown_timer = _jump_cooldown_duration

	_animate_tail(delta)


func _should_jump() -> bool:
	if _wall_ray.is_colliding() or _high_wall_ray.is_colliding():
		return true

	if not _floor_ahead_ray.is_colliding():
		return true

	if _hazard_ray.is_colliding():
		var collider: Object = _hazard_ray.get_collider()
		if collider is Node and (collider as Node).is_in_group(&"hazard"):
			return true

	if _stuck_timer > 0.55:
		return true

	return false


func _animate_tail(delta: float) -> void:
	if _tail_node == null:
		return
	_tail_time += delta * 9.0
	_tail_node.rotation_degrees = sin(_tail_time) * 14.0
