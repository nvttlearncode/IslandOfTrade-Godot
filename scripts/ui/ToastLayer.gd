class_name ToastLayer
extends CanvasLayer
## Thông báo nổi ở mép trên màn hình, luôn nằm trên mọi bảng đang mở.

const MAX_TOASTS := 4
const SHOW_SECONDS := 3.0
const FADE_SECONDS := 0.4

var _box := VBoxContainer.new()

func _init() -> void:
	layer = 20
	_box.anchor_left = 0.5
	_box.anchor_right = 0.5
	_box.offset_top = 56
	_box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.add_theme_constant_override("separation", 6)
	add_child(_box)

func show_toast(text: String, color: Color, style: StyleBox) -> void:
	while _box.get_child_count() >= MAX_TOASTS:
		var oldest := _box.get_child(0)
		_box.remove_child(oldest)
		oldest.queue_free()

	var toast := PanelContainer.new()
	toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toast.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	toast.add_theme_stylebox_override("panel", style)
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 18)
	label.add_theme_color_override("font_color", color)
	toast.add_child(label)
	_box.add_child(toast)

	var tween := toast.create_tween()
	tween.tween_interval(SHOW_SECONDS)
	tween.tween_property(toast, "modulate:a", 0.0, FADE_SECONDS)
	tween.tween_callback(toast.queue_free)

func get_texts() -> Array:
	return _box.get_children().filter(func(t): return not t.is_queued_for_deletion()).map(func(t): return t.get_child(0).text)
