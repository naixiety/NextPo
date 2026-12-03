extends Button

var hint_tween: Tween
var hint_opacity := 0.0:
	set(value):
		hint_opacity = value
		queue_redraw()


func set_hinting(enabled: bool) -> void:
	if hint_tween and hint_tween.is_running():
		hint_tween.kill()
	hint_opacity = 0.0
	if enabled:
		hint_tween = create_tween().set_loops().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		hint_tween.tween_property(self, "hint_opacity", 0.72, 0.65)
		hint_tween.tween_property(self, "hint_opacity", 0.24, 0.65)


func _draw() -> void:
	if hint_opacity > 0.0:
		var radius := minf(size.x, size.y) * 0.5 - 4.0
		draw_arc(size * 0.5, radius, 0.0, TAU, 64, Color(1.0, 0.86, 0.54, hint_opacity), 5.0, true)


func _has_point(point: Vector2) -> bool:
	return ((point - size * 0.5) / (size * 0.5)).length_squared() <= 1.0
