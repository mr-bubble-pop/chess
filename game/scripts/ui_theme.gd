class_name UITheme
extends RefCounted
## Shared UI styling, icon loading, and widget builders for Chess (GNU GPLv3).

static var _tex_cache: Dictionary = {}


static func load_tex(path: String) -> Texture2D:
	if _tex_cache.has(path):
		return _tex_cache[path]
	if ResourceLoader.exists(path):
		var t := load(path) as Texture2D
		_tex_cache[path] = t
		return t
	return null


static func icon(name_id: String) -> Texture2D:
	return load_tex("res://assets/icons/%s.svg" % name_id)


static func style_box(bg: Color, border_col: Color = Color(0, 0, 0, 0), radius: int = 16, border_w: int = 0, pad_h: int = 14, pad_v: int = 10) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.corner_radius_top_left = radius
	sb.corner_radius_top_right = radius
	sb.corner_radius_bottom_left = radius
	sb.corner_radius_bottom_right = radius
	if border_w > 0:
		sb.border_color = border_col
		sb.border_width_left = border_w
		sb.border_width_right = border_w
		sb.border_width_top = border_w
		sb.border_width_bottom = border_w
	sb.content_margin_left = pad_h
	sb.content_margin_right = pad_h
	sb.content_margin_top = pad_v
	sb.content_margin_bottom = pad_v
	sb.shadow_color = Color(0, 0, 0, 0.25)
	sb.shadow_size = 5
	sb.shadow_offset = Vector2(0, 2)
	return sb


static func apply_choice_button_style(btn: Button, is_selected: bool) -> void:
	var bg := Color(0.18, 0.46, 0.64) if is_selected else Color(0.13, 0.17, 0.26)
	var border := Color(0.98, 0.80, 0.32) if is_selected else Color(0.28, 0.34, 0.46, 0.5)
	var hover_border := Color(1.0, 0.86, 0.44) if is_selected else Color(0.65, 0.76, 0.92, 0.85)
	btn.add_theme_stylebox_override("normal", style_box(bg, border, 12, 2, 8, 8))
	btn.add_theme_stylebox_override("hover", style_box(bg.lightened(0.10), hover_border, 12, 2, 8, 8))
	btn.add_theme_stylebox_override("pressed", style_box(bg.darkened(0.10), Color(1.0, 0.86, 0.44), 12, 2, 8, 8))


static func make_btn(text: String, accent: Color, icon_id: String = "", font_size: int = 16, min_sz: Vector2 = Vector2(90, 46)) -> Button:
	var b := Button.new()
	b.text = text
	if icon_id != "":
		b.icon = icon(icon_id)
		b.expand_icon = false
	b.custom_minimum_size = min_sz
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_font_size_override("font_size", font_size)
	b.add_theme_color_override("font_color", Color(0.97, 0.98, 1.0))
	b.add_theme_color_override("font_hover_color", Color(1.0, 1.0, 1.0))
	b.add_theme_constant_override("h_separation", 10)
	b.add_theme_stylebox_override("normal", style_box(accent, accent.lightened(0.24), 14, 2, 14, 10))
	b.add_theme_stylebox_override("hover", style_box(accent.lightened(0.12), Color(1.0, 0.84, 0.40), 14, 2, 14, 10))
	b.add_theme_stylebox_override("pressed", style_box(accent.darkened(0.14), Color(1.0, 0.84, 0.40), 14, 2, 14, 10))
	return b


static func make_icon_bar_btn(label_text: String, icon_id: String, accent: Color) -> Array:
	var b := Button.new()
	b.custom_minimum_size = Vector2(0, 58)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_stylebox_override("normal", style_box(accent, accent.lightened(0.22), 12, 1, 4, 4))
	b.add_theme_stylebox_override("hover", style_box(accent.lightened(0.12), Color(0.98, 0.82, 0.38), 12, 2, 4, 4))
	b.add_theme_stylebox_override("pressed", style_box(accent.darkened(0.14), Color(0.98, 0.82, 0.38), 12, 2, 4, 4))

	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", 3)
	b.add_child(v)

	var ic := TextureRect.new()
	ic.texture = icon(icon_id)
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ic.custom_minimum_size = Vector2(22, 22)
	ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(ic)

	var lbl := Label.new()
	lbl.text = label_text
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.add_theme_font_size_override("font_size", 11)
	lbl.add_theme_color_override("font_color", Color(0.94, 0.96, 1.0))
	v.add_child(lbl)

	return [b, lbl]


static func make_screen_header(title_text: String, subtitle_text: String, on_back: Callable) -> VBoxContainer:
	var wrap := VBoxContainer.new()
	wrap.add_theme_constant_override("separation", 6)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	row.alignment = BoxContainer.ALIGNMENT_BEGIN
	wrap.add_child(row)

	var btn_back := make_btn("Back", Color(0.16, 0.21, 0.32), "back", 15, Vector2(96, 44))
	btn_back.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	btn_back.pressed.connect(on_back)
	row.add_child(btn_back)

	var ttl := Label.new()
	ttl.text = title_text
	ttl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ttl.add_theme_font_size_override("font_size", 24)
	ttl.add_theme_color_override("font_color", Color(0.98, 0.96, 0.92))
	row.add_child(ttl)

	if subtitle_text != "":
		var sub := Label.new()
		sub.text = subtitle_text
		sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		sub.add_theme_font_size_override("font_size", 14)
		sub.add_theme_color_override("font_color", Color(0.72, 0.80, 0.90))
		wrap.add_child(sub)

	return wrap


static func make_panel(bg: Color = Color(0.08, 0.10, 0.16, 0.94), border: Color = Color(0.86, 0.68, 0.28, 0.45), radius: int = 16) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", style_box(bg, border, radius, 2, 14, 12))
	return p


static func make_progress_bar(fill_col: Color, h: int = 8) -> ProgressBar:
	var pb := ProgressBar.new()
	pb.show_percentage = false
	pb.custom_minimum_size = Vector2(0, h)
	pb.add_theme_stylebox_override("background", style_box(Color(0.14, 0.17, 0.26), Color(0, 0, 0, 0), 5, 0, 0, 0))
	pb.add_theme_stylebox_override("fill", style_box(fill_col, Color(0, 0, 0, 0), 5, 0, 0, 0))
	return pb


static func fmt_time(sec: float) -> String:
	var total := maxi(0, int(ceil(sec)))
	return "%d:%02d" % [int(total / 60), total % 60]
