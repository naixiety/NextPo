extends Button

signal confirmed

const HOLD_SECONDS := 0.8

var elapsed := 0.0
var holding := false
var progress := ProgressBar.new()


func _ready() -> void:
	progress.mouse_filter = Control.MOUSE_FILTER_IGNORE
	progress.show_percentage = false
	progress.max_value = HOLD_SECONDS
	add_child(progress)
	progress.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	progress.offset_left = -90
	progress.offset_right = 90
	progress.offset_top = 22
	progress.offset_bottom = 30
	progress.hide()
	button_down.connect(_start_hold)
	button_up.connect(cancel_hold)
	mouse_exited.connect(cancel_hold)
	focus_exited.connect(cancel_hold)
	visibility_changed.connect(cancel_hold)
	set_process(false)


func cancel_hold() -> void:
	holding = false
	elapsed = 0.0
	progress.hide()
	set_process(false)


func _start_hold() -> void:
	if disabled:
		return
	holding = true
	progress.value = 0.0
	progress.show()
	set_process(true)


func _process(delta: float) -> void:
	if disabled or not is_visible_in_tree() or not is_pressed():
		cancel_hold()
		return

	elapsed += delta
	progress.value = elapsed
	if elapsed >= HOLD_SECONDS:
		cancel_hold()
		confirmed.emit()
