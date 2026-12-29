extends RefCounted
## Shared measurements keep the home camera clear of both HUD bars.
const HEADER := 60
const DOCK := 222
const NAVY := Color("#101f2e")
const PANEL := Color("#162838")
const STEEL := Color("#243c50")
const CYAN := Color("#5deaf2")
const TEXT := Color("#e6eef6")
const MUTED := Color("#a5bbc9")
const AMBER := Color("#ffcb78")
const CORAL := Color("#ff998b")
const GREEN := Color("#82e4b9")


static func style(color: Color, horizontal := 12, vertical := 7) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(4)
	box.content_margin_left = horizontal
	box.content_margin_right = horizontal
	box.content_margin_top = vertical
	box.content_margin_bottom = vertical
	return box


static func semantic_text(button: Button, color: Color) -> void:
	for key: String in ["font_color", "font_pressed_color", "font_hover_color", "font_hover_pressed_color"]:
		button.add_theme_color_override(key, color)


static func label(parent: Control, caption: String, font_size := 14, color := TEXT) -> Label:
	var item := Label.new()
	item.text = caption
	item.add_theme_font_size_override("font_size", font_size)
	item.add_theme_color_override("font_color", color)
	parent.add_child(item)
	return item


static func spacer(parent: Control) -> void:
	var space := Control.new()
	space.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(space)


static func button(parent: Control, caption: String, callback: Callable, hint := "", compact := false) -> Button:
	var item := Button.new()
	item.text = caption
	item.tooltip_text = hint
	item.focus_mode = Control.FOCUS_NONE
	item.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var x := 8 if compact else 12
	var y := 5 if compact else 7
	item.add_theme_font_size_override("font_size", 14 if compact else 15)
	item.add_theme_stylebox_override("normal", style(STEEL, x, y))
	item.add_theme_stylebox_override("hover", style(Color("#37556a"), x, y))
	item.add_theme_stylebox_override("pressed", style(CYAN, x, y))
	item.add_theme_stylebox_override("disabled", style(PANEL, x, y))
	item.add_theme_color_override("font_color", TEXT)
	item.add_theme_color_override("font_pressed_color", NAVY)
	item.add_theme_color_override("font_disabled_color", Color("#849eb1"))
	item.pressed.connect(callback)
	parent.add_child(item)
	return item
