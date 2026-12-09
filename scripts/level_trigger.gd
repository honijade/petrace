class_name LevelTrigger
extends Area2D
## Interactive level tile trigger for finish line, hazards, boost pads, bounce pads, and checkpoints.

enum Kind {
	FINISH,
	HAZARD,
	BOOST,
	BOUNCE,
	CHECKPOINT,
}

signal finish_crossed(racer: RacerBase)

var kind: Kind = Kind.FINISH
var _checkpoint_flag: Polygon2D = null
var _checkpoint_activated: bool = false


func setup(p_kind: Kind, area_size: Vector2, p_checkpoint_flag: Polygon2D = null) -> void:
	kind = p_kind
	_checkpoint_flag = p_checkpoint_flag

	collision_layer = 4
	collision_mask = 2
	monitoring = true
	monitorable = (kind == Kind.HAZARD)

	if kind == Kind.HAZARD:
		add_to_group(&"hazard")

	var collider: CollisionShape2D = CollisionShape2D.new()
	var shape: RectangleShape2D = RectangleShape2D.new()
	shape.size = area_size
	collider.shape = shape
	add_child(collider)

	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node2D) -> void:
	if not (body is RacerBase):
		return

	var racer: RacerBase = body as RacerBase
	match kind:
		Kind.FINISH:
			finish_crossed.emit(racer)
		Kind.HAZARD:
			racer.hit_hazard()
		Kind.BOOST:
			racer.apply_boost()
		Kind.BOUNCE:
			racer.apply_bounce()
		Kind.CHECKPOINT:
			racer.set_checkpoint(global_position)
			if racer is PlayerDog and not _checkpoint_activated:
				_checkpoint_activated = true
				if _checkpoint_flag != null:
					_checkpoint_flag.color = Color(0.25, 0.92, 0.35)
