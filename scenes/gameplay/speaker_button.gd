extends Button


func _has_point(point: Vector2) -> bool:
	return ((point - size * 0.5) / (size * 0.5)).length_squared() <= 1.0
