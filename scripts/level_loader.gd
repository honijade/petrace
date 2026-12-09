class_name LevelLoader
extends RefCounted
## Parses an ASCII level file and builds terrain, triggers, visuals, and spawn metadata.

const TILE_SIZE: float = 40.0


class BuildResult:
	extends RefCounted

	var level_root: Node2D
	var dog_spawn: Vector2
	var cat_spawn: Vector2
	var finish_x: float
	var level_width: float
	var level_height: float
	var fall_limit_y: float
	var finish_trigger: LevelTrigger


static func build_level(config: LevelConfig) -> BuildResult:
	var result: BuildResult = BuildResult.new()
	var root: Node2D = Node2D.new()
	root.name = "Level_%d" % config.level_number
	result.level_root = root

	var lines: Array[String] = _read_lines(config.file_path)
	var row_count: int = lines.size()
	var col_count: int = 0
	for line: String in lines:
		col_count = maxi(col_count, line.length())

	result.level_width = float(col_count) * TILE_SIZE
	result.level_height = float(row_count) * TILE_SIZE
	result.fall_limit_y = result.level_height + 200.0
	result.dog_spawn = Vector2(TILE_SIZE * 2.0, result.level_height - TILE_SIZE * 2.0)
	result.cat_spawn = Vector2(TILE_SIZE * 2.0, result.level_height - TILE_SIZE * 2.0)
	result.finish_x = maxf(TILE_SIZE * 4.0, result.level_width - TILE_SIZE * 2.0)

	_add_sky_backdrop(root, result.level_width, result.level_height, config.sky_color)

	var finish_created: bool = false
	for row: int in range(row_count):
		var line: String = lines[row]
		var col: int = 0
		while col < line.length():
			var ch: String = line.substr(col, 1)
			if ch == "#" or ch == "=":
				var run_end: int = col + 1
				while run_end < line.length() and line.substr(run_end, 1) == ch:
					run_end += 1
				var run_len: int = run_end - col
				if ch == "#":
					_spawn_solid_run(root, lines, row, col, run_len, config.ground_color)
				else:
					_spawn_oneway_run(root, row, col, run_len, config.ground_color)
				col = run_end
				continue

			var cell_center: Vector2 = _cell_center(col, row)
			match ch:
				"D":
					result.dog_spawn = cell_center
				"C":
					result.cat_spawn = cell_center
				"F":
					if not finish_created:
						finish_created = true
						result.finish_x = cell_center.x
						result.finish_trigger = _spawn_finish_line(root, cell_center.x, result.level_height)
				"^":
					_spawn_hazard(root, lines, row, col, cell_center)
				">":
					_spawn_boost_pad(root, cell_center)
				"B":
					_spawn_bounce_pad(root, cell_center)
				"P":
					_spawn_checkpoint(root, cell_center)
			col += 1

	return result


static func _read_lines(file_path: String) -> Array[String]:
	var lines: Array[String] = []
	var file: FileAccess = FileAccess.open(file_path, FileAccess.READ)
	if file == null:
		push_error("Failed to open level file: %s" % file_path)
		return lines

	var raw_lines: PackedStringArray = file.get_as_text().replace("\r", "").split("\n")
	for raw: String in raw_lines:
		if not raw.is_empty():
			lines.append(raw)
	return lines


static func _cell_center(col: int, row: int) -> Vector2:
	return Vector2((float(col) + 0.5) * TILE_SIZE, (float(row) + 0.5) * TILE_SIZE)


static func _is_char_at(lines: Array[String], col: int, row: int, target: String) -> bool:
	if row < 0 or row >= lines.size():
		return false
	var line: String = lines[row]
	if col < 0 or col >= line.length():
		return false
	return line.substr(col, 1) == target


static func _add_sky_backdrop(root: Node2D, width: float, height: float, sky_color: Color) -> void:
	var sky: ColorRect = ColorRect.new()
	sky.color = sky_color
	sky.position = Vector2(-400.0, -400.0)
	sky.size = Vector2(width + 800.0, height + 1000.0)
	sky.z_index = -100
	sky.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(sky)


static func _spawn_solid_run(
	root: Node2D,
	lines: Array[String],
	row: int,
	start_col: int,
	run_len: int,
	ground_color: Color
) -> void:
	var width: float = float(run_len) * TILE_SIZE
	var center_x: float = (float(start_col) + float(run_len) * 0.5) * TILE_SIZE
	var center_y: float = (float(row) + 0.5) * TILE_SIZE

	var body: StaticBody2D = StaticBody2D.new()
	body.position = Vector2(center_x, center_y)
	body.collision_layer = 1
	body.collision_mask = 0

	var collider: CollisionShape2D = CollisionShape2D.new()
	var shape: RectangleShape2D = RectangleShape2D.new()
	shape.size = Vector2(width, TILE_SIZE)
	collider.shape = shape
	body.add_child(collider)

	var fill: ColorRect = ColorRect.new()
	fill.color = ground_color.darkened(0.28)
	fill.size = Vector2(width, TILE_SIZE)
	fill.position = Vector2(-width * 0.5, -TILE_SIZE * 0.5)
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(fill)

	for offset: int in range(run_len):
		if not _is_char_at(lines, start_col + offset, row - 1, "#"):
			var top_trim: ColorRect = ColorRect.new()
			top_trim.color = ground_color
			top_trim.size = Vector2(TILE_SIZE, 8.0)
			top_trim.position = Vector2(-width * 0.5 + float(offset) * TILE_SIZE, -TILE_SIZE * 0.5)
			top_trim.mouse_filter = Control.MOUSE_FILTER_IGNORE
			body.add_child(top_trim)

	root.add_child(body)


static func _spawn_oneway_run(
	root: Node2D,
	row: int,
	start_col: int,
	run_len: int,
	ground_color: Color
) -> void:
	var width: float = float(run_len) * TILE_SIZE
	var thickness: float = 12.0
	var center_x: float = (float(start_col) + float(run_len) * 0.5) * TILE_SIZE
	var top_y: float = float(row) * TILE_SIZE + thickness * 0.5

	var body: StaticBody2D = StaticBody2D.new()
	body.position = Vector2(center_x, top_y)
	body.collision_layer = 1
	body.collision_mask = 0

	var collider: CollisionShape2D = CollisionShape2D.new()
	var shape: RectangleShape2D = RectangleShape2D.new()
	shape.size = Vector2(width, thickness)
	collider.shape = shape
	collider.one_way_collision = true
	body.add_child(collider)

	var plank: ColorRect = ColorRect.new()
	plank.color = ground_color.lightened(0.22)
	plank.size = Vector2(width, thickness)
	plank.position = Vector2(-width * 0.5, -thickness * 0.5)
	plank.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(plank)

	root.add_child(body)


static func _spawn_finish_line(root: Node2D, finish_x: float, level_height: float) -> LevelTrigger:
	var trigger: LevelTrigger = LevelTrigger.new()
	trigger.position = Vector2(finish_x, level_height * 0.5 - 40.0)
	trigger.setup(LevelTrigger.Kind.FINISH, Vector2(TILE_SIZE * 0.8, level_height + 240.0))

	# Checkered banner column
	var banner_height: float = level_height
	var square_size: float = 16.0
	var rows: int = int(banner_height / square_size)
	var visual: Node2D = Node2D.new()
	visual.position = Vector2(0.0, -trigger.position.y)
	for i: int in range(rows):
		for j: int in range(2):
			var sq: ColorRect = ColorRect.new()
			sq.size = Vector2(square_size, square_size)
			sq.position = Vector2(-square_size + float(j) * square_size, float(i) * square_size)
			sq.color = Color.WHITE if (i + j) % 2 == 0 else Color(0.12, 0.12, 0.14)
			sq.mouse_filter = Control.MOUSE_FILTER_IGNORE
			visual.add_child(sq)
	trigger.add_child(visual)

	root.add_child(trigger)
	return trigger


static func _spawn_hazard(
	root: Node2D,
	lines: Array[String],
	row: int,
	col: int,
	cell_center: Vector2
) -> void:
	var offset: Vector2 = Vector2(0.0, 10.0)
	var hitbox_size: Vector2 = Vector2(28.0, 20.0)
	var rot_deg: float = 0.0

	if _is_char_at(lines, col, row + 1, "#") or _is_char_at(lines, col, row + 1, "="):
		pass
	elif _is_char_at(lines, col - 1, row, "#"):
		offset = Vector2(-10.0, 0.0)
		hitbox_size = Vector2(20.0, 32.0)
		rot_deg = 90.0
	elif _is_char_at(lines, col + 1, row, "#"):
		offset = Vector2(10.0, 0.0)
		hitbox_size = Vector2(20.0, 32.0)
		rot_deg = -90.0
	elif _is_char_at(lines, col, row - 1, "#"):
		offset = Vector2(0.0, -10.0)
		hitbox_size = Vector2(28.0, 20.0)
		rot_deg = 180.0

	var trigger: LevelTrigger = LevelTrigger.new()
	trigger.position = cell_center + offset
	trigger.setup(LevelTrigger.Kind.HAZARD, hitbox_size)

	var visual: Node2D = Node2D.new()
	visual.rotation_degrees = rot_deg
	trigger.add_child(visual)

	for i: int in range(2):
		var spike: Polygon2D = Polygon2D.new()
		spike.color = Color(0.92, 0.22, 0.22)
		var x_off: float = -16.0 + float(i) * 16.0
		spike.polygon = PackedVector2Array([
			Vector2(x_off, 10.0),
			Vector2(x_off + 8.0, -10.0),
			Vector2(x_off + 16.0, 10.0),
		])
		visual.add_child(spike)

	root.add_child(trigger)


static func _spawn_boost_pad(root: Node2D, cell_center: Vector2) -> void:
	var trigger: LevelTrigger = LevelTrigger.new()
	trigger.position = Vector2(cell_center.x, cell_center.y + 12.0)
	trigger.setup(LevelTrigger.Kind.BOOST, Vector2(36.0, 16.0))

	var pad: ColorRect = ColorRect.new()
	pad.color = Color(0.18, 0.88, 0.95)
	pad.size = Vector2(36.0, 8.0)
	pad.position = Vector2(-18.0, 0.0)
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	trigger.add_child(pad)

	var chevron: Polygon2D = Polygon2D.new()
	chevron.color = Color(1.0, 0.92, 0.25)
	chevron.polygon = PackedVector2Array([
		Vector2(-8.0, -6.0),
		Vector2(6.0, -1.0),
		Vector2(-8.0, 4.0),
		Vector2(-3.0, -1.0),
	])
	trigger.add_child(chevron)

	root.add_child(trigger)


static func _spawn_bounce_pad(root: Node2D, cell_center: Vector2) -> void:
	var trigger: LevelTrigger = LevelTrigger.new()
	trigger.position = Vector2(cell_center.x, cell_center.y + 10.0)
	trigger.setup(LevelTrigger.Kind.BOUNCE, Vector2(34.0, 20.0))

	var base: ColorRect = ColorRect.new()
	base.color = Color(0.32, 0.20, 0.42)
	base.size = Vector2(32.0, 8.0)
	base.position = Vector2(-16.0, 2.0)
	base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	trigger.add_child(base)

	var spring_top: ColorRect = ColorRect.new()
	spring_top.color = Color(0.95, 0.35, 0.78)
	spring_top.size = Vector2(34.0, 6.0)
	spring_top.position = Vector2(-17.0, -5.0)
	spring_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	trigger.add_child(spring_top)

	root.add_child(trigger)


static func _spawn_checkpoint(root: Node2D, cell_center: Vector2) -> void:
	var flag: Polygon2D = Polygon2D.new()
	flag.color = Color(0.96, 0.82, 0.20)
	flag.polygon = PackedVector2Array([
		Vector2(0.0, -18.0),
		Vector2(18.0, -11.0),
		Vector2(0.0, -4.0),
	])

	var trigger: LevelTrigger = LevelTrigger.new()
	trigger.position = cell_center
	trigger.setup(LevelTrigger.Kind.CHECKPOINT, Vector2(28.0, TILE_SIZE), flag)

	var pole: ColorRect = ColorRect.new()
	pole.color = Color(0.90, 0.90, 0.92)
	pole.size = Vector2(4.0, 36.0)
	pole.position = Vector2(-2.0, -18.0)
	pole.mouse_filter = Control.MOUSE_FILTER_IGNORE
	trigger.add_child(pole)
	trigger.add_child(flag)

	root.add_child(trigger)
