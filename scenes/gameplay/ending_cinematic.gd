extends Control

const Endings = preload("res://systems/ending_manager.gd")
const ILLUSTRATION = preload("res://assets/backgrounds/ending/ending_illustration.webp")
const SUMMARY = preload("res://audio/music/day_summary.mp3")
const MENU = preload("res://audio/music/main_menu.mp3")
const OFFICE = preload("res://audio/ambience/office.mp3")
const GRADE_SHADER = preload("res://scenes/gameplay/ending_grade.gdshader")
const LIGHT_SHADER = preload("res://scenes/gameplay/ending_light.gdshader")

var finish_button: Button
var audio: AudioStreamPlayer
var artwork: TextureRect
var chapter: Label
var heading: Label
var description: Label
var mood: Dictionary


static func mood_for(id: String) -> Dictionary:
	match id:
		Endings.BOOK:
			return {"tint": Color(0.81, 0.91, 1.0), "saturation": 0.58, "light": Color("#91b5d0"), "glow": 0.12, "vignette": 0.48, "start_zoom": 1.02, "end_zoom": 1.075, "duration": 12.0, "stream": SUMMARY, "pitch": 0.90, "gain": -15.0, "bus": &"Music", "ink": Color("#dce9f2")}
		Endings.COMPASSION:
			return {"tint": Color(1.0, 0.89, 0.72), "saturation": 1.08, "light": Color("#ffc17b"), "glow": 0.22, "vignette": 0.28, "start_zoom": 1.02, "end_zoom": 1.10, "duration": 10.0, "stream": MENU, "pitch": 0.96, "gain": -13.0, "bus": &"Music", "ink": Color("#ffe5bf")}
		Endings.DISMISSED:
			return {"tint": Color(0.60, 0.66, 0.73), "saturation": 0.16, "light": Color("#8d98a8"), "glow": 0.04, "vignette": 0.76, "start_zoom": 1.10, "end_zoom": 1.02, "duration": 13.0, "stream": OFFICE, "pitch": 1.0, "gain": -14.0, "bus": &"Ambience", "ink": Color("#d9dce1")}
		_:
			return {"tint": Color(1.0, 0.98, 0.88), "saturation": 1.0, "light": Color("#ffe0a3"), "glow": 0.14, "vignette": 0.30, "start_zoom": 1.02, "end_zoom": 1.075, "duration": 11.0, "stream": SUMMARY, "pitch": 1.0, "gain": -10.0, "bus": &"Music", "ink": Color("#fff0d0")}


func configure(id: String, ending_title: String, ending_subtitle: String, preview := false) -> void:
	mood = mood_for(id)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	var backdrop := ColorRect.new()
	backdrop.color = Color.BLACK
	add_child(backdrop)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE

	artwork = TextureRect.new()
	artwork.texture = ILLUSTRATION
	artwork.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	artwork.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	artwork.mouse_filter = Control.MOUSE_FILTER_IGNORE
	artwork.modulate = mood["tint"]
	var grade := ShaderMaterial.new()
	grade.shader = GRADE_SHADER
	grade.set_shader_parameter("saturation", mood["saturation"])
	artwork.material = grade
	add_child(artwork)
	artwork.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	artwork.resized.connect(_center_artwork)
	_center_artwork()
	artwork.scale = Vector2.ONE * float(mood["start_zoom"])

	# Screen-space light and vignette stay fixed while the picture moves.
	var lighting := ColorRect.new()
	lighting.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var light_material := ShaderMaterial.new()
	light_material.shader = LIGHT_SHADER
	light_material.set_shader_parameter("light_color", mood["light"])
	light_material.set_shader_parameter("light_strength", mood["glow"])
	light_material.set_shader_parameter("vignette_strength", mood["vignette"])
	lighting.material = light_material
	add_child(lighting)
	lighting.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	chapter = _make_label("NEXT PO!  /  END OF WEEK", 25, -370.0, -327.0)
	if preview:
		chapter.text = "NEXT PO!  /  DEBUG PREVIEW"
	heading = _make_label(ending_title, 66, -327.0, -235.0)
	description = _make_label(ending_subtitle, 32, -228.0, -125.0)
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	finish_button = Button.new()
	finish_button.text = "Return to main menu"
	finish_button.add_theme_font_size_override("font_size", 29)
	finish_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	add_child(finish_button)
	finish_button.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	finish_button.offset_left = -215.0
	finish_button.offset_right = 215.0
	finish_button.offset_top = -102.0
	finish_button.offset_bottom = -36.0
	finish_button.disabled = true
	finish_button.modulate.a = 0.0

	# Local audio respects the project's existing Music/Ambience buses.
	audio = AudioStreamPlayer.new()
	var stream := (mood["stream"] as AudioStreamMP3).duplicate() as AudioStreamMP3
	stream.loop = true
	audio.stream = stream
	audio.bus = mood["bus"]
	audio.pitch_scale = float(mood["pitch"])
	audio.volume_db = -45.0
	add_child(audio)
	audio.play()
	create_tween().tween_property(audio, "volume_db", float(mood["gain"]), 1.5)
	var zoom := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	zoom.tween_property(artwork, "scale", Vector2.ONE * float(mood["end_zoom"]), float(mood["duration"]))


func _center_artwork() -> void:
	artwork.pivot_offset = artwork.size * 0.5


func _make_label(value: String, font_size: int, top: float, bottom: float) -> Label:
	var label := Label.new()
	label.text = value
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", mood["ink"])
	label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.9))
	label.add_theme_constant_override("shadow_offset_x", 2)
	label.add_theme_constant_override("shadow_offset_y", 2)
	add_child(label)
	label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	label.offset_left = 100.0
	label.offset_right = -100.0
	label.offset_top = top
	label.offset_bottom = bottom
	label.modulate.a = 0.0
	return label


func reveal_text() -> void:
	var words := create_tween()
	words.tween_property(chapter, "modulate:a", 1.0, 0.45)
	words.tween_property(heading, "modulate:a", 1.0, 0.80)
	words.tween_property(description, "modulate:a", 1.0, 0.65)
	words.tween_property(finish_button, "modulate:a", 1.0, 0.35)
	await words.finished
	finish_button.disabled = false
	finish_button.grab_focus()


func show_save_error() -> void:
	description.text = "Could not save ending completion. Please retry."
	finish_button.text = "Retry save"
	finish_button.disabled = false
	finish_button.grab_focus()
