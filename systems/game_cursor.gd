extends Node

const ARROW = preload("res://assets/ui/cursor.png")
const HAND = preload("res://assets/ui/cursor_hand.png")
const CURSOR_SIZE := 32.0


func _ready() -> void:
	_install_cursor(ARROW, Input.CURSOR_ARROW, Vector2(294, 148))
	_install_cursor(HAND, Input.CURSOR_POINTING_HAND, Vector2(233, 209))


func _install_cursor(texture: Texture2D, shape: Input.CursorShape, source_tip: Vector2) -> void:
	var image := texture.get_image()
	var artwork := image.get_used_rect()
	var scale_to_cursor := CURSOR_SIZE / maxf(artwork.size.x, artwork.size.y)
	var size := (Vector2(artwork.size) * scale_to_cursor).round()
	var hotspot := ((source_tip - Vector2(artwork.position)) * scale_to_cursor).round()
	var cursor := image.get_region(artwork)
	cursor.resize(int(size.x), int(size.y), Image.INTERPOLATE_LANCZOS)
	Input.set_custom_mouse_cursor(cursor, shape, hotspot.clamp(Vector2.ZERO, size - Vector2.ONE))
