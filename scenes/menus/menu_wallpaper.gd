extends Control

const WALLPAPER_FOLDER := "res://assets/backgrounds/main_menu/"
const CROSSFADE_DURATION := 0.5

@export_range(2.0, 20.0, 0.1) var wallpaper_duration := 6.0

@onready var background: TextureRect = $Background
@onready var alternate_background: TextureRect = $AlternateBackground

var wallpapers: Array[String] = []
var wallpaper_index := 0
var current_background: TextureRect
var pan_direction := 1.0


func _ready() -> void:
	_find_wallpapers()
	if not wallpapers.is_empty():
		_show_wallpaper()


func _find_wallpapers() -> void:
	for file_name in ResourceLoader.list_directory(WALLPAPER_FOLDER):
		if not file_name.begins_with("mm_") or not file_name.get_basename().trim_prefix("mm_").is_valid_int():
			continue
		var path := WALLPAPER_FOLDER.path_join(file_name)
		if ResourceLoader.exists(path, "Texture2D"):
			wallpapers.append(path)
	wallpapers.sort_custom(func(left: String, right: String) -> bool:
		return left.naturalnocasecmp_to(right) < 0
	)


func _show_wallpaper() -> void:
	var outgoing := current_background
	current_background = alternate_background if outgoing == background else background
	current_background.texture = load(wallpapers[wallpaper_index]) as Texture2D
	move_child(current_background, 1)
	current_background.modulate.a = 0.0 if outgoing != null else 1.0
	current_background.show()
	_pan_wallpaper(0.0, current_background, pan_direction)

	var motion := create_tween().set_parallel(true)
	motion.tween_method(_pan_wallpaper.bind(current_background, pan_direction), 0.0, 1.0, wallpaper_duration)
	if outgoing != null:
		motion.tween_property(current_background, "modulate:a", 1.0, CROSSFADE_DURATION)
		motion.tween_callback(outgoing.hide).set_delay(CROSSFADE_DURATION)
	motion.finished.connect(_advance_wallpaper)


func _advance_wallpaper() -> void:
	wallpaper_index = (wallpaper_index + 1) % wallpapers.size()
	pan_direction *= -1.0
	_show_wallpaper()


func _pan_wallpaper(progress: float, wallpaper: TextureRect, direction: float) -> void:
	var offset := Vector2(wallpaper.size.x * 0.033, wallpaper.size.y * 0.018)
	offset *= lerpf(-1.0, 1.0, progress) * direction
	wallpaper.pivot_offset = wallpaper.size * 0.5
	wallpaper.scale = Vector2.ONE * 1.1
	wallpaper.offset_left = offset.x
	wallpaper.offset_right = offset.x
	wallpaper.offset_top = offset.y
	wallpaper.offset_bottom = offset.y
