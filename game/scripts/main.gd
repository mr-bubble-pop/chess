extends Node
## Chess — Polished Responsive Console & Mobile Chess Game Controller (GNU GPLv3)

const BOTS := [
	{
		"id": "coach",
		"name": "Coach Leo",
		"title": "Adaptive Coach",
		"elo": 900,
		"is_coach": true,
		"style": "balanced",
		"portrait": "res://assets/portraits/leo.png",
		"tagline": "Adapts to your skill and guides you through key moments."
	},
	{
		"id": "pip",
		"name": "Pip",
		"title": "Apprentice",
		"elo": 450,
		"style": "balanced",
		"portrait": "res://assets/portraits/pip.png",
		"tagline": "Relaxed beginner who leaves fun tactical openings."
	},
	{
		"id": "sunny",
		"name": "Sunny",
		"title": "Knight Tactician",
		"elo": 750,
		"style": "tricky",
		"portrait": "res://assets/portraits/sunny.png",
		"tagline": "Loves active knights and surprise forks."
	},
	{
		"id": "maya",
		"name": "Captain Maya",
		"title": "Bold Attacker",
		"elo": 1050,
		"style": "aggressive",
		"portrait": "res://assets/portraits/maya.png",
		"tagline": "Fast development and fearless king attacks."
	},
	{
		"id": "barnaby",
		"name": "Prof. Barnaby",
		"title": "Classical Master",
		"elo": 1400,
		"style": "solid",
		"portrait": "res://assets/portraits/barnaby.png",
		"tagline": "Solid classical structure and sharp defense."
	},
	{
		"id": "zara",
		"name": "Zara",
		"title": "Club Champion",
		"elo": 1800,
		"style": "balanced",
		"portrait": "res://assets/portraits/zara.png",
		"tagline": "Disciplined calculator who punishes loose pieces."
	},
	{
		"id": "custom",
		"name": "Custom Rival",
		"title": "Set Any Elo",
		"elo": 1000,
		"is_custom": true,
		"style": "balanced",
		"portrait": "res://assets/portraits/custom_rival.png",
		"tagline": "Dial in the exact rating you want to challenge."
	}
]

enum Mode { TITLE, BOT_SELECT, HUMAN_MENU, LEARN_OPENINGS, PLAYING, REVIEW }

var board_3d: Board3D
var engine: ChessEngine
var stockfish: StockfishClient
var ui_layer: CanvasLayer

var current_mode: int = Mode.TITLE
var is_portrait: bool = false
var _android_orientation_mode: int = -1
var coach_elo: int = 900
var coach_streak: int = 0
var is_pass_and_play: bool = false
var last_match_origin: int = Mode.BOT_SELECT

const COACH_ELO_MIN := 400
const COACH_ELO_MAX := 3190

# Selected match config
var selected_bot: Dictionary = BOTS[0]
var custom_elo: int = 1000
var selected_opening_id: String = ""
var selected_side_pref: String = "?" # "?" (Random, default), "w" (White), "b" (Black)
var player_color: String = "w" # Actual resolved side for current match ("w" or "b")
var bot_time_seconds: int = 0
var human_time_seconds: int = 600

# Live gameplay & clocks
var selected_sq: int = -1
var legal_for_selected: Array = []
var bot_thinking: bool = false
var match_over: bool = false
var clock_enabled: bool = false
var white_time: float = 0.0
var black_time: float = 0.0

# Toggleable helpers & Hint/Probability caches
var show_win_chance: bool = true
var show_rankings: bool = false
var _hint_busy: bool = false
var _cached_hint_ply: int = -1
var _cached_hint_best: Dictionary = {}
var _cached_prob_ply: int = -1
var _cached_probs: Dictionary = {}
var _cached_sf_win_pct_w: int = 50
var _cached_sf_best_cp: int = 0
var _cached_sf_best_uci: String = ""
var _cached_sf_best_plain: String = ""
var _cached_sf_eval_ply: int = -1
var _analysis_seq: int = 0
var _piece_search_seq: int = 0
var _match_seq: int = 0
var _review_seq: int = 0
var _review_busy: bool = false
var _opening_practice_active: bool = false
var _opening_completed_notified: bool = false
var _match_used_assist: bool = false
var _coach_match_rated: bool = false

# Pending promotion
var pending_promo_from: int = -1
var pending_promo_to: int = -1

var review_data: Dictionary = {}
var review_step: int = 0

const PROFILE_PATH := "user://profile.cfg"
var profile_path: String = PROFILE_PATH

# Root Screens & Overlays
var screen_title: Control
var screen_bot_select: Control
var screen_human: Control
var screen_openings: Control
var hud_play: Control
var hud_review: Control
var overlay_options: Control
var overlay_promo: Control
var overlay_gameover: Control
var overlay_summary: Control
var overlay_licenses: Control

# Responsive Layout Refs
var title_card: PanelContainer
var title_scroll: TouchScrollContainer
var bot_scroll: TouchScrollContainer
var bot_grid: GridContainer
var bot_settings_flow: BoxContainer
var btn_bot_start: Button
var openings_scroll: TouchScrollContainer
var openings_grid: GridContainer
var human_scroll: TouchScrollContainer
var human_card: PanelContainer
var summary_panel: PanelContainer
var gameover_panel: PanelContainer
var options_panel: PanelContainer
var options_scroll: TouchScrollContainer
var promo_panel: PanelContainer
var licenses_panel: PanelContainer
var licenses_scroll: TouchScrollContainer
var lbl_licenses_body: RichTextLabel

var play_top_panel: PanelContainer
var play_bot_panel: PanelContainer
var play_action_bar: BoxContainer

var rev_panel: PanelContainer

# Dynamic UI Controls
var bot_card_buttons: Dictionary = {}
var bot_portrait_rects: Array = []
var bot_side_buttons: Dictionary = {}
var bot_time_buttons: Dictionary = {}
var human_time_buttons: Dictionary = {}
var custom_elo_box: Control
var slider_custom_elo: HSlider
var lbl_custom_elo: Label
var lbl_coach_tile_elo: Label

var tex_opp_portrait: TextureRect
var lbl_opp_name: Label
var lbl_opp_sub: Label
var lbl_clocks: Label
var win_bar_box: Control
var lbl_win_pct: Label
var bar_win_chance: ProgressBar
var lbl_coach_toast: Label

var btn_bar_hint: Button
var btn_bar_undo: Button
var btn_bar_ranks: Button
var btn_bar_view: Button
var lbl_bar_view_txt: Label
var lbl_bar_ranks_txt: Label

var btn_opt_winbar: Button
var btn_opt_anim: Button
var btn_opt_rankings: Button
var btn_opt_cam: Button

var lbl_go_title: Label
var lbl_go_sub: Label
var btn_go_review: Button

var bar_rev_progress: ProgressBar
var lbl_rev_badge: Label
var lbl_rev_text: Label
var lbl_rev_notation: Label
var btn_rev_continue: Button

var lbl_sum_title: Label
var lbl_sum_big: Label
var lbl_sum_sub: Label
var btn_sum_primary: Button


func _ready() -> void:
	if get_tree() != null:
		get_tree().quit_on_go_back = false
	engine = ChessEngine.new()

	stockfish = StockfishClient.new()
	stockfish.name = "StockfishClient"
	add_child(stockfish)

	board_3d = Board3D.new()
	board_3d.name = "Board3D"
	add_child(board_3d)
	board_3d.set_anim_style(Board3D.AnimStyle.CLASSIC)
	board_3d.sync_from_engine(engine)
	board_3d.square_clicked.connect(_on_square_clicked)
	board_3d.set_cam_mode(Board3D.CamMode.TITLE)

	ui_layer = CanvasLayer.new()
	add_child(ui_layer)

	_load_profile()
	_build_all_screens()
	_update_android_orientation()
	get_viewport().size_changed.connect(_apply_responsive_layout)
	_apply_responsive_layout()
	_show_mode(Mode.TITLE)


func _is_android_phone() -> bool:
	if OS.get_name() != "Android":
		return false
	var scr_sz := Vector2(DisplayServer.screen_get_size())
	if scr_sz.x <= 0.0 or scr_sz.y <= 0.0:
		return false
	var dpi := float(DisplayServer.screen_get_dpi())
	if dpi < 72.0:
		dpi = 160.0
	var shortest_dp := minf(scr_sz.x, scr_sz.y) / (dpi / 160.0)
	return shortest_dp < 600.0


func _update_android_orientation() -> void:
	if OS.get_name() != "Android":
		return
	var target_mode := DisplayServer.SCREEN_SENSOR_PORTRAIT if _is_android_phone() else DisplayServer.SCREEN_SENSOR
	if target_mode != _android_orientation_mode:
		_android_orientation_mode = target_mode
		DisplayServer.screen_set_orientation(target_mode)


func _save_profile() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("profile", "coach_elo", coach_elo)
	cfg.set_value("profile", "coach_streak", coach_streak)
	cfg.save(profile_path)


func _load_profile() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(profile_path) == OK:
		var legacy_elo := int(cfg.get_value("profile", "elo", 900))
		coach_elo = clampi(int(cfg.get_value("profile", "coach_elo", legacy_elo)), COACH_ELO_MIN, COACH_ELO_MAX)
		coach_streak = int(cfg.get_value("profile", "coach_streak", 0))


func _process(delta: float) -> void:
	if current_mode == Mode.PLAYING and clock_enabled and not match_over and not board_3d.is_animating and not overlay_promo.visible and not overlay_options.visible and not overlay_licenses.visible:
		if engine.turn == "w":
			white_time = maxf(0.0, white_time - delta)
			if white_time <= 0.0:
				_handle_clock_timeout("w")
		else:
			black_time = maxf(0.0, black_time - delta)
			if black_time <= 0.0:
				_handle_clock_timeout("b")
		_update_clock_label()


func _handle_clock_timeout(flagged_color: String) -> void:
	if is_pass_and_play:
		var winner_name := "BLACK" if flagged_color == "w" else "WHITE"
		var loser_name := "White" if flagged_color == "w" else "Black"
		_trigger_game_over("TIME OUT - %s WINS!" % winner_name, "%s ran out of time. Ready to review the match?" % loser_name)
	elif flagged_color == player_color:
		_trigger_game_over("TIME OUT - YOU LOSE", "Your clock ran out. Good battle!", "loss")
	else:
		_trigger_game_over("TIME OUT - YOU WIN!", "Your opponent ran out of time!", "win")


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_handle_back_request()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		_handle_back_request()


func _handle_back_request() -> void:
	if overlay_licenses != null and overlay_licenses.visible:
		overlay_licenses.visible = false
	elif overlay_promo != null and overlay_promo.visible:
		_cancel_promotion()
	elif overlay_options != null and overlay_options.visible:
		overlay_options.visible = false
	elif overlay_summary != null and overlay_summary.visible:
		overlay_summary.visible = false
		_show_mode(last_match_origin if current_mode == Mode.REVIEW else Mode.TITLE)
	elif overlay_gameover != null and overlay_gameover.visible:
		overlay_gameover.visible = false
		_show_mode(last_match_origin)
	elif current_mode == Mode.PLAYING:
		_open_options_overlay()
	elif current_mode == Mode.REVIEW:
		_show_mode(last_match_origin)
	elif current_mode == Mode.BOT_SELECT or current_mode == Mode.HUMAN_MENU or current_mode == Mode.LEARN_OPENINGS:
		_show_mode(Mode.TITLE)
	elif current_mode == Mode.TITLE and OS.get_name() == "Android":
		get_tree().quit()


# ==================== ICON & CONSOLE STYLE HELPERS ====================

func _load_tex(path: String) -> Texture2D:
	return UITheme.load_tex(path)


func _icon(name_id: String) -> Texture2D:
	return UITheme.icon(name_id)


func _style_box(bg: Color, border_col: Color = Color(0, 0, 0, 0), radius: int = 16, border_w: int = 0, pad_h: int = 14, pad_v: int = 10) -> StyleBoxFlat:
	return UITheme.style_box(bg, border_col, radius, border_w, pad_h, pad_v)


func _make_btn(text: String, accent: Color, icon_id: String = "", font_size: int = 16, min_sz: Vector2 = Vector2(90, 46)) -> Button:
	return UITheme.make_btn(text, accent, icon_id, font_size, min_sz)


func _make_icon_bar_btn(label_text: String, icon_id: String, accent: Color) -> Array:
	return UITheme.make_icon_bar_btn(label_text, icon_id, accent)


func _make_screen_header(title_text: String, subtitle_text: String, on_back: Callable) -> VBoxContainer:
	return UITheme.make_screen_header(title_text, subtitle_text, on_back)


func _make_panel(bg: Color = Color(0.08, 0.10, 0.16, 0.94), border: Color = Color(0.86, 0.68, 0.28, 0.45), radius: int = 16) -> PanelContainer:
	return UITheme.make_panel(bg, border, radius)


func _make_progress_bar(fill_col: Color, h: int = 8) -> ProgressBar:
	return UITheme.make_progress_bar(fill_col, h)


static func _fmt_time(sec: float) -> String:
	return UITheme.fmt_time(sec)


# ==================== BUILD ALL SCREENS ====================

func _build_all_screens() -> void:
	_build_title_screen()
	_build_bot_select_screen()
	_build_human_screen()
	_build_openings_screen()
	_build_play_hud()
	_build_review_hud()
	_build_options_overlay()
	_build_promo_overlay()
	_build_gameover_overlay()
	_build_summary_overlay()
	_build_licenses_overlay()


func _build_title_screen() -> void:
	screen_title = Control.new()
	screen_title.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui_layer.add_child(screen_title)

	# Clean framed menu panel (bottom card in mobile so the 3D board shines above; left panel on desktop!)
	title_card = _make_panel(Color(0.06, 0.08, 0.14, 0.94), Color(0.86, 0.68, 0.28, 0.50), 22)
	title_card.mouse_filter = Control.MOUSE_FILTER_PASS
	screen_title.add_child(title_card)

	title_scroll = TouchScrollContainer.new()
	title_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	title_card.add_child(title_scroll)

	var vbox := VBoxContainer.new()
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 7)
	title_scroll.add_child(vbox)

	var title := Label.new()
	title.text = "CHESS"
	title.add_theme_font_size_override("font_size", 34)
	title.add_theme_color_override("font_color", Color(0.98, 0.96, 0.92))
	vbox.add_child(title)

	var btn_bot := _make_btn("Play a Bot", Color(0.16, 0.34, 0.62, 0.96), "bot", 18, Vector2(0, 46))
	btn_bot.alignment = HORIZONTAL_ALIGNMENT_LEFT
	btn_bot.pressed.connect(func(): _show_mode(Mode.BOT_SELECT))
	vbox.add_child(btn_bot)

	var btn_human := _make_btn("Pass and Play", Color(0.16, 0.38, 0.42, 0.95), "human", 18, Vector2(0, 46))
	btn_human.alignment = HORIZONTAL_ALIGNMENT_LEFT
	btn_human.pressed.connect(func(): _show_mode(Mode.HUMAN_MENU))
	vbox.add_child(btn_human)

	var btn_openings := _make_btn("Learn an Opening", Color(0.15, 0.44, 0.44, 0.95), "book", 18, Vector2(0, 44))
	btn_openings.alignment = HORIZONTAL_ALIGNMENT_LEFT
	btn_openings.pressed.connect(func(): _show_mode(Mode.LEARN_OPENINGS))
	vbox.add_child(btn_openings)

	var btn_about := _make_btn("About & Licenses", Color(0.11, 0.14, 0.22, 0.90), "options", 13, Vector2(0, 34))
	btn_about.pressed.connect(_open_licenses_overlay)
	vbox.add_child(btn_about)


func _build_bot_select_screen() -> void:
	screen_bot_select = Control.new()
	screen_bot_select.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui_layer.add_child(screen_bot_select)

	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.055, 0.072, 0.12, 0.96)
	screen_bot_select.add_child(bg)

	var outer_margin := MarginContainer.new()
	outer_margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	outer_margin.add_theme_constant_override("margin_left", 14)
	outer_margin.add_theme_constant_override("margin_right", 14)
	outer_margin.add_theme_constant_override("margin_top", 12)
	outer_margin.add_theme_constant_override("margin_bottom", 12)
	screen_bot_select.add_child(outer_margin)

	var outer_vbox := VBoxContainer.new()
	outer_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	outer_vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	outer_vbox.add_theme_constant_override("separation", 10)
	outer_margin.add_child(outer_vbox)

	# 1. Pinned Header (always reachable without scrolling)
	outer_vbox.add_child(_make_screen_header("PLAY A BOT", "Tap an opponent, then press Play Match below.", func(): _show_mode(Mode.TITLE)))

	# 2. Drag-safe Scrollable Opponent List
	bot_scroll = TouchScrollContainer.new()
	bot_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bot_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	outer_vbox.add_child(bot_scroll)

	var list_pad := MarginContainer.new()
	list_pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list_pad.add_theme_constant_override("margin_right", 6)
	list_pad.add_theme_constant_override("margin_bottom", 6)
	bot_scroll.add_child(list_pad)

	var list_root := VBoxContainer.new()
	list_root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list_root.add_theme_constant_override("separation", 10)
	list_pad.add_child(list_root)

	var coach_tile := _build_bot_tile(BOTS[0], true)
	list_root.add_child(coach_tile)

	bot_grid = GridContainer.new()
	bot_grid.columns = 6
	bot_grid.add_theme_constant_override("h_separation", 10)
	bot_grid.add_theme_constant_override("v_separation", 10)
	bot_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list_root.add_child(bot_grid)

	for i in range(1, BOTS.size()):
		var tile := _build_bot_tile(BOTS[i], false)
		bot_grid.add_child(tile)

	# 3. Pinned Bottom Match Dock (Side, Clock, Custom Elo, & Play Match ALWAYS on screen!)
	var footer_panel := _make_panel(Color(0.08, 0.11, 0.18, 0.98), Color(0.84, 0.68, 0.30, 0.55), 16)
	footer_panel.add_theme_stylebox_override("panel", _style_box(Color(0.08, 0.11, 0.18, 0.98), Color(0.84, 0.68, 0.30, 0.55), 16, 2, 12, 10))
	outer_vbox.add_child(footer_panel)

	var fv := VBoxContainer.new()
	fv.add_theme_constant_override("separation", 8)
	footer_panel.add_child(fv)

	custom_elo_box = _make_panel(Color(0.11, 0.14, 0.22, 0.96), Color(0.88, 0.68, 0.26, 0.7), 12)
	custom_elo_box.add_theme_stylebox_override("panel", _style_box(Color(0.11, 0.14, 0.22, 0.96), Color(0.88, 0.68, 0.26, 0.7), 12, 2, 10, 8))
	custom_elo_box.visible = false
	fv.add_child(custom_elo_box)

	var cbox_v := VBoxContainer.new()
	cbox_v.add_theme_constant_override("separation", 4)
	custom_elo_box.add_child(cbox_v)

	lbl_custom_elo = Label.new()
	lbl_custom_elo.text = "Custom Ranking: 1000 Elo"
	lbl_custom_elo.add_theme_font_size_override("font_size", 15)
	lbl_custom_elo.add_theme_color_override("font_color", Color(0.98, 0.82, 0.42))
	cbox_v.add_child(lbl_custom_elo)

	slider_custom_elo = HSlider.new()
	slider_custom_elo.min_value = 400
	slider_custom_elo.max_value = 3200
	slider_custom_elo.step = 50
	slider_custom_elo.value = 1000
	slider_custom_elo.custom_minimum_size = Vector2(0, 28)
	slider_custom_elo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider_custom_elo.value_changed.connect(func(v: float):
		custom_elo = int(v)
		lbl_custom_elo.text = "Custom Ranking: 3200+ Elo (Max)" if custom_elo >= 3200 else "Custom Ranking: %d Elo" % custom_elo
		_update_bot_start_button_text()
	)
	cbox_v.add_child(slider_custom_elo)

	bot_settings_flow = BoxContainer.new()
	bot_settings_flow.vertical = true
	bot_settings_flow.add_theme_constant_override("separation", 6)
	fv.add_child(bot_settings_flow)

	var side_row := HBoxContainer.new()
	side_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	side_row.add_theme_constant_override("separation", 6)
	bot_settings_flow.add_child(side_row)

	var side_lbl := Label.new()
	side_lbl.text = "SIDE"
	side_lbl.custom_minimum_size = Vector2(44, 0)
	side_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	side_lbl.add_theme_font_size_override("font_size", 11)
	side_lbl.add_theme_color_override("font_color", Color(0.65, 0.78, 0.94))
	side_row.add_child(side_lbl)

	for pair in [["?", "? Random"], ["w", "White"], ["b", "Black"]]:
		var code: String = pair[0]
		var sb := _make_btn(pair[1], Color(0.14, 0.18, 0.28), "", 13, Vector2(0, 36))
		sb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sb.pressed.connect(func(): _select_bot_side(code))
		side_row.add_child(sb)
		bot_side_buttons[code] = sb

	var time_row := HBoxContainer.new()
	time_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	time_row.add_theme_constant_override("separation", 6)
	bot_settings_flow.add_child(time_row)

	var time_lbl := Label.new()
	time_lbl.text = "TIME"
	time_lbl.custom_minimum_size = Vector2(44, 0)
	time_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	time_lbl.add_theme_font_size_override("font_size", 11)
	time_lbl.add_theme_color_override("font_color", Color(0.65, 0.78, 0.94))
	time_row.add_child(time_lbl)

	for pair in [[0, "Untimed"], [180, "3 min"], [300, "5 min"], [600, "10 min"]]:
		var secs: int = pair[0]
		var tb := _make_btn(pair[1], Color(0.14, 0.18, 0.28), "", 13, Vector2(0, 36))
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tb.pressed.connect(func(): _select_bot_time(secs))
		time_row.add_child(tb)
		bot_time_buttons[secs] = tb

	btn_bot_start = _make_btn("Play Match", Color(0.84, 0.56, 0.14), "play", 18, Vector2(0, 50))
	btn_bot_start.pressed.connect(func(): _start_bot_match(""))
	fv.add_child(btn_bot_start)

	_select_bot("coach")
	_select_bot_side("?")
	_select_bot_time(0)


func _update_bot_start_button_text() -> void:
	if btn_bot_start == null:
		return
	if selected_bot.get("is_custom", false):
		var elo_tag := "MAX" if custom_elo >= 3200 else "%d" % custom_elo
		btn_bot_start.text = "Play Match — Custom (%s)" % elo_tag
	elif selected_bot.get("is_coach", false):
		btn_bot_start.text = "Play Match — Coach Leo (%d)" % coach_elo
	else:
		btn_bot_start.text = "Play Match — %s" % String(selected_bot.get("name", "Bot"))


func _select_bot_side(code: String) -> void:
	selected_side_pref = code
	for k in bot_side_buttons:
		UITheme.apply_choice_button_style(bot_side_buttons[k] as Button, k == code)


func _select_bot_time(secs: int) -> void:
	bot_time_seconds = secs
	for k in bot_time_buttons:
		UITheme.apply_choice_button_style(bot_time_buttons[k] as Button, k == secs)


func _build_bot_tile(bot: Dictionary, is_featured: bool) -> Control:
	# Use PanelContainer so the card (and its background Button) automatically grows
	# to fit wrapped text and portrait bounds at any screen width.
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.mouse_filter = Control.MOUSE_FILTER_PASS

	var btn := Button.new()
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.size_flags_vertical = Control.SIZE_EXPAND_FILL
	btn.custom_minimum_size = Vector2(0, 108) if is_featured else Vector2(130, 174)
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.pressed.connect(func(): _select_bot(bot["id"]))
	card.add_child(btn)
	bot_card_buttons[bot["id"]] = btn

	var margin := MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_theme_constant_override("margin_left", 12 if is_featured else 10)
	margin.add_theme_constant_override("margin_right", 12 if is_featured else 10)
	margin.add_theme_constant_override("margin_top", 10)
	margin.add_theme_constant_override("margin_bottom", 10)
	card.add_child(margin)

	if is_featured:
		var h := HBoxContainer.new()
		h.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.mouse_filter = Control.MOUSE_FILTER_IGNORE
		h.add_theme_constant_override("separation", 14)
		margin.add_child(h)

		var tex := TextureRect.new()
		tex.texture = _load_tex(bot["portrait"])
		tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tex.custom_minimum_size = Vector2(84, 84)
		tex.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		tex.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
		h.add_child(tex)

		var v := VBoxContainer.new()
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.size_flags_vertical = Control.SIZE_EXPAND_FILL
		v.add_theme_constant_override("separation", 2)
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		h.add_child(v)

		var tag := Label.new()
		tag.text = "FEATURED COACH - DYNAMIC (%d ELO)" % coach_elo
		tag.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		tag.add_theme_font_size_override("font_size", 11)
		tag.add_theme_color_override("font_color", Color(0.28, 0.90, 0.78))
		v.add_child(tag)
		lbl_coach_tile_elo = tag

		var nm := Label.new()
		nm.text = bot["name"]
		nm.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		nm.add_theme_font_size_override("font_size", 21)
		nm.add_theme_color_override("font_color", Color(0.98, 0.98, 1.0))
		v.add_child(nm)

		var desc := Label.new()
		desc.text = bot["tagline"]
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc.add_theme_font_size_override("font_size", 13)
		desc.add_theme_color_override("font_color", Color(0.75, 0.82, 0.90))
		v.add_child(desc)
	else:
		var v := VBoxContainer.new()
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_theme_constant_override("separation", 6)
		margin.add_child(v)

		# Generous square portrait filling the card cleanly (ZERO squashing or tiny boxed look!)
		var tex := TextureRect.new()
		tex.texture = _load_tex(bot["portrait"])
		tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tex.custom_minimum_size = Vector2(126, 126)
		tex.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		tex.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(tex)
		bot_portrait_rects.append(tex)

		var nm := Label.new()
		nm.text = bot["name"]
		nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		nm.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		nm.add_theme_font_size_override("font_size", 16)
		nm.add_theme_color_override("font_color", Color(0.98, 0.97, 0.94))
		v.add_child(nm)

		var sub := Label.new()
		sub.text = "Set Elo" if bot.get("is_custom", false) else "%d Elo" % bot["elo"]
		sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		sub.add_theme_font_size_override("font_size", 13)
		sub.add_theme_color_override("font_color", Color(0.92, 0.76, 0.36))
		v.add_child(sub)

	return card


func _select_bot(bot_id: String) -> void:
	for b in BOTS:
		if b["id"] == bot_id:
			selected_bot = b
			break
	for id in bot_card_buttons:
		var is_sel: bool = (id == bot_id)
		var bg := Color(0.16, 0.28, 0.44, 0.96) if is_sel else Color(0.10, 0.13, 0.20, 0.90)
		var border := Color(0.98, 0.80, 0.30, 1.0) if is_sel else Color(0.28, 0.34, 0.46, 0.55)
		var hover_border := Color(0.98, 0.84, 0.42, 1.0) if is_sel else Color(0.55, 0.68, 0.88, 0.85)
		var btn: Button = bot_card_buttons[id]
		btn.add_theme_stylebox_override("normal", _style_box(bg, border, 16, 3 if is_sel else 2, 0, 0))
		btn.add_theme_stylebox_override("hover", _style_box(bg.lightened(0.08), hover_border, 16, 3 if is_sel else 2, 0, 0))
		btn.add_theme_stylebox_override("pressed", _style_box(bg, Color(0.98, 0.84, 0.42), 16, 3, 0, 0))
		btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	custom_elo_box.visible = selected_bot.get("is_custom", false)
	_update_bot_start_button_text()


## LEARN AN OPENING — Pinned Header + Drag-Safe Scrollable Cards!
func _build_openings_screen() -> void:
	screen_openings = Control.new()
	screen_openings.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui_layer.add_child(screen_openings)

	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.055, 0.072, 0.12, 0.96)
	screen_openings.add_child(bg)

	var outer_margin := MarginContainer.new()
	outer_margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	outer_margin.add_theme_constant_override("margin_left", 14)
	outer_margin.add_theme_constant_override("margin_right", 14)
	outer_margin.add_theme_constant_override("margin_top", 12)
	outer_margin.add_theme_constant_override("margin_bottom", 12)
	screen_openings.add_child(outer_margin)

	var outer_vbox := VBoxContainer.new()
	outer_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	outer_vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	outer_vbox.add_theme_constant_override("separation", 10)
	outer_margin.add_child(outer_vbox)

	# Pinned Header (Back always accessible!)
	outer_vbox.add_child(_make_screen_header("LEARN AN OPENING", "Tap Practice on any opening — Coach Leo plays along!", func(): _show_mode(Mode.TITLE)))

	openings_scroll = TouchScrollContainer.new()
	openings_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	openings_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	outer_vbox.add_child(openings_scroll)

	var list_pad := MarginContainer.new()
	list_pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list_pad.add_theme_constant_override("margin_right", 6)
	list_pad.add_theme_constant_override("margin_bottom", 12)
	openings_scroll.add_child(list_pad)

	openings_grid = GridContainer.new()
	openings_grid.columns = 2
	openings_grid.add_theme_constant_override("h_separation", 12)
	openings_grid.add_theme_constant_override("v_separation", 12)
	openings_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list_pad.add_child(openings_grid)

	for op in ChessEngine.OPENINGS:
		var card := _build_opening_card(op)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		openings_grid.add_child(card)


func _build_opening_card(op: Dictionary) -> PanelContainer:
	var panel := _make_panel(Color(0.09, 0.12, 0.20, 0.96), Color(0.32, 0.46, 0.68, 0.55), 16)
	panel.mouse_filter = Control.MOUSE_FILTER_PASS

	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 14)
	panel.add_child(h)

	var thumb := TextureRect.new()
	thumb.texture = ChessEngine.render_opening_thumbnail(op)
	thumb.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	thumb.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	thumb.custom_minimum_size = Vector2(86, 86)
	thumb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(thumb)

	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 5)
	h.add_child(v)

	var cat := Label.new()
	var side_tag := "BLACK" if String(op.get("side", "w")) == "b" else "WHITE"
	cat.text = "%s  -  %s  -  %s" % [side_tag, op["category"].to_upper(), op["eco"]]
	cat.add_theme_font_size_override("font_size", 11)
	cat.add_theme_color_override("font_color", Color(0.95, 0.78, 0.34) if side_tag == "BLACK" else Color(0.32, 0.88, 0.78))
	v.add_child(cat)

	var nm := Label.new()
	nm.text = op["name"]
	nm.add_theme_font_size_override("font_size", 18)
	nm.add_theme_color_override("font_color", Color(0.98, 0.97, 0.94))
	v.add_child(nm)

	var desc := Label.new()
	desc.text = op["summary"]
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.add_theme_font_size_override("font_size", 13)
	desc.add_theme_color_override("font_color", Color(0.76, 0.82, 0.90))
	v.add_child(desc)

	var btn_prac := _make_btn("Practice", Color(0.16, 0.46, 0.44), "play", 14, Vector2(110, 38))
	btn_prac.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var op_id: String = op["id"]
	btn_prac.pressed.connect(func():
		_select_bot("coach")
		_start_bot_match(op_id)
	)
	v.add_child(btn_prac)

	return panel


func _build_human_screen() -> void:
	screen_human = Control.new()
	screen_human.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui_layer.add_child(screen_human)

	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.055, 0.072, 0.12, 0.96)
	screen_human.add_child(bg)

	human_scroll = TouchScrollContainer.new()
	human_scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	screen_human.add_child(human_scroll)

	var center := CenterContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	human_scroll.add_child(center)

	human_card = _make_panel(Color(0.08, 0.11, 0.18, 0.96), Color(0.86, 0.68, 0.28, 0.65), 20)
	human_card.mouse_filter = Control.MOUSE_FILTER_PASS
	human_card.custom_minimum_size = Vector2(460, 0)
	center.add_child(human_card)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	human_card.add_child(v)

	v.add_child(_make_screen_header("PASS AND PLAY", "", func(): _show_mode(Mode.TITLE)))

	var t_lbl := Label.new()
	t_lbl.text = "TIME LIMIT"
	t_lbl.add_theme_font_size_override("font_size", 11)
	t_lbl.add_theme_color_override("font_color", Color(0.68, 0.78, 0.92))
	v.add_child(t_lbl)

	var h_time_row := HBoxContainer.new()
	h_time_row.add_theme_constant_override("separation", 8)
	v.add_child(h_time_row)

	for pair in [[180, "3 min"], [300, "5 min"], [600, "10 min"]]:
		var secs: int = pair[0]
		var tb := _make_btn(pair[1], Color(0.14, 0.18, 0.28), "", 14, Vector2(0, 40))
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tb.pressed.connect(func(): _select_human_time(secs))
		h_time_row.add_child(tb)
		human_time_buttons[secs] = tb
	_select_human_time(600)

	var btn_pass := _make_btn("Play Match", Color(0.16, 0.42, 0.62), "play", 16, Vector2(0, 52))
	btn_pass.pressed.connect(_start_pass_and_play)
	v.add_child(btn_pass)


func _select_human_time(secs: int) -> void:
	human_time_seconds = mini(600, secs)
	for k in human_time_buttons:
		UITheme.apply_choice_button_style(human_time_buttons[k] as Button, k == human_time_seconds)


## COMPACT PLAY HUD — Unsquashed Opponent Header + Single-Row 5-Icon Bar!
func _build_play_hud() -> void:
	hud_play = Control.new()
	hud_play.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud_play.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_layer.add_child(hud_play)

	# 1. Compact Opponent Strip (Top on Mobile, Left-Top on Desktop)
	play_top_panel = _make_panel(Color(0.06, 0.08, 0.14, 0.94), Color(0.84, 0.67, 0.29, 0.42), 16)
	hud_play.add_child(play_top_panel)

	var tv := VBoxContainer.new()
	tv.add_theme_constant_override("separation", 6)
	play_top_panel.add_child(tv)

	var oh := HBoxContainer.new()
	oh.add_theme_constant_override("separation", 10)
	tv.add_child(oh)

	tex_opp_portrait = TextureRect.new()
	tex_opp_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tex_opp_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tex_opp_portrait.custom_minimum_size = Vector2(54, 54)
	tex_opp_portrait.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	oh.add_child(tex_opp_portrait)

	var ov := VBoxContainer.new()
	ov.alignment = BoxContainer.ALIGNMENT_CENTER
	ov.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ov.add_theme_constant_override("separation", 2)
	oh.add_child(ov)

	lbl_opp_name = Label.new()
	lbl_opp_name.text = "Coach Leo"
	lbl_opp_name.add_theme_font_size_override("font_size", 17)
	lbl_opp_name.add_theme_color_override("font_color", Color(0.98, 0.96, 0.92))
	ov.add_child(lbl_opp_name)

	lbl_opp_sub = Label.new()
	lbl_opp_sub.text = "Your turn"
	lbl_opp_sub.add_theme_font_size_override("font_size", 13)
	lbl_opp_sub.add_theme_color_override("font_color", Color(0.70, 0.80, 0.92))
	ov.add_child(lbl_opp_sub)

	lbl_clocks = Label.new()
	lbl_clocks.visible = false
	lbl_clocks.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	lbl_clocks.add_theme_font_size_override("font_size", 14)
	lbl_clocks.add_theme_color_override("font_color", Color(0.98, 0.86, 0.42))
	oh.add_child(lbl_clocks)

	# Sleek slim Win Chance bar integrated right inside the strip
	win_bar_box = VBoxContainer.new()
	win_bar_box.add_theme_constant_override("separation", 2)
	tv.add_child(win_bar_box)

	lbl_win_pct = Label.new()
	lbl_win_pct.text = "Win Chance: You 50%  |  50% Opp"
	lbl_win_pct.add_theme_font_size_override("font_size", 11)
	lbl_win_pct.add_theme_color_override("font_color", Color(0.72, 0.82, 0.92))
	win_bar_box.add_child(lbl_win_pct)

	bar_win_chance = _make_progress_bar(Color(0.24, 0.82, 0.62), 7)
	bar_win_chance.value = 50
	win_bar_box.add_child(bar_win_chance)

	lbl_coach_toast = Label.new()
	lbl_coach_toast.text = ""
	lbl_coach_toast.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl_coach_toast.add_theme_font_size_override("font_size", 12)
	lbl_coach_toast.add_theme_color_override("font_color", Color(0.94, 0.80, 0.42))
	tv.add_child(lbl_coach_toast)

	# 2. Single-Row 5-Icon Bottom Action Bar (Hint, Undo, Ranks, 2D/3D, More)
	play_bot_panel = _make_panel(Color(0.06, 0.08, 0.14, 0.95), Color(0.32, 0.44, 0.64, 0.48), 16)
	hud_play.add_child(play_bot_panel)

	play_action_bar = BoxContainer.new()
	play_action_bar.add_theme_constant_override("separation", 6)
	play_bot_panel.add_child(play_action_bar)

	var hint_pair := _make_icon_bar_btn("Hint", "hint", Color(0.16, 0.40, 0.60))
	btn_bar_hint = hint_pair[0]
	btn_bar_hint.pressed.connect(_show_coach_hint)
	play_action_bar.add_child(btn_bar_hint)

	var undo_pair := _make_icon_bar_btn("Undo", "undo", Color(0.18, 0.28, 0.44))
	btn_bar_undo = undo_pair[0]
	btn_bar_undo.pressed.connect(_take_back_move)
	play_action_bar.add_child(btn_bar_undo)

	var rank_pair := _make_icon_bar_btn("Ranks", "rank", Color(0.16, 0.30, 0.40))
	btn_bar_ranks = rank_pair[0]
	lbl_bar_ranks_txt = rank_pair[1]
	btn_bar_ranks.pressed.connect(func():
		show_rankings = not show_rankings
		_refresh_options_labels()
		_update_rankings_and_winbar()
	)
	play_action_bar.add_child(btn_bar_ranks)

	var view_pair := _make_icon_bar_btn("2D View", "view", Color(0.24, 0.24, 0.42))
	btn_bar_view = view_pair[0]
	lbl_bar_view_txt = view_pair[1]
	btn_bar_view.pressed.connect(_toggle_cam_view)
	play_action_bar.add_child(btn_bar_view)

	var opt_pair := _make_icon_bar_btn("More", "options", Color(0.76, 0.50, 0.14))
	(opt_pair[0] as Button).pressed.connect(_open_options_overlay)
	play_action_bar.add_child(opt_pair[0])


func _build_options_overlay() -> void:
	overlay_options = Control.new()
	overlay_options.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay_options.visible = false
	ui_layer.add_child(overlay_options)

	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.03, 0.04, 0.08, 0.72)
	overlay_options.add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay_options.add_child(center)

	options_panel = _make_panel(Color(0.08, 0.11, 0.18, 0.98), Color(0.84, 0.68, 0.30, 0.75), 20)
	options_panel.custom_minimum_size = Vector2(390, 380)
	center.add_child(options_panel)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	options_panel.add_child(v)

	var ttl := Label.new()
	ttl.text = "MATCH OPTIONS"
	ttl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ttl.add_theme_font_size_override("font_size", 19)
	ttl.add_theme_color_override("font_color", Color(0.98, 0.84, 0.42))
	v.add_child(ttl)

	options_scroll = TouchScrollContainer.new()
	options_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	options_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(options_scroll)

	var opt_v := VBoxContainer.new()
	opt_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	opt_v.add_theme_constant_override("separation", 9)
	options_scroll.add_child(opt_v)

	btn_opt_rankings = _make_btn("Position Rankings: OFF", Color(0.16, 0.28, 0.44), "rank", 15, Vector2(0, 44))
	btn_opt_rankings.pressed.connect(func():
		show_rankings = not show_rankings
		_refresh_options_labels()
		_update_rankings_and_winbar()
	)
	opt_v.add_child(btn_opt_rankings)

	btn_opt_winbar = _make_btn("Win Chance Bar: ON", Color(0.16, 0.38, 0.44), "trophy", 15, Vector2(0, 44))
	btn_opt_winbar.pressed.connect(func():
		show_win_chance = not show_win_chance
		_refresh_options_labels()
		_update_rankings_and_winbar()
	)
	opt_v.add_child(btn_opt_winbar)

	btn_opt_anim = _make_btn("Animations: Classic", Color(0.28, 0.22, 0.46), "sword", 15, Vector2(0, 44))
	btn_opt_anim.pressed.connect(_cycle_anim_style)
	opt_v.add_child(btn_opt_anim)

	btn_opt_cam = _make_btn("Board View: 2D Classic", Color(0.16, 0.22, 0.34), "view", 15, Vector2(0, 44))
	btn_opt_cam.pressed.connect(_toggle_cam_view)
	opt_v.add_child(btn_opt_cam)

	var b_surr := _make_btn("Surrender Match", Color(0.66, 0.20, 0.22), "flag", 15, Vector2(0, 44))
	b_surr.pressed.connect(func():
		overlay_options.visible = false
		var surr_res := "loss" if (not is_pass_and_play and engine.history.size() >= 2) else ""
		_trigger_game_over("MATCH SURRENDERED", "You resigned this match. Want to review the key moments?", surr_res)
	)
	opt_v.add_child(b_surr)

	var b_exit := _make_btn("Exit Match", Color(0.20, 0.22, 0.30), "back", 15, Vector2(0, 42))
	b_exit.pressed.connect(func():
		overlay_options.visible = false
		_show_mode(last_match_origin)
	)
	opt_v.add_child(b_exit)

	var b_close := _make_btn("Resume", Color(0.16, 0.56, 0.46), "play", 16, Vector2(0, 46))
	b_close.pressed.connect(func(): overlay_options.visible = false)
	v.add_child(b_close)


func _open_options_overlay() -> void:
	_refresh_options_labels()
	options_scroll.reset_scroll()
	overlay_options.visible = true


func _cycle_anim_style() -> void:
	var nxt := (board_3d.anim_style + 1) % 3
	board_3d.set_anim_style(nxt)
	# Switch to 3D automatically when enabling Playful or Sword animations so the player sees them!
	if nxt != Board3D.AnimStyle.CLASSIC and board_3d.cam_mode == Board3D.CamMode.PLAY_2D:
		board_3d.set_cam_mode(Board3D.CamMode.PLAY_3D)
	_refresh_options_labels()


func _refresh_options_labels() -> void:
	var anim_name := "Classic"
	if board_3d.anim_style == Board3D.AnimStyle.PLAYFUL:
		anim_name = "Playful (Walking)"
	elif board_3d.anim_style == Board3D.AnimStyle.SWORD:
		anim_name = "Sword Battle"
	var is_2d := (board_3d.cam_mode == Board3D.CamMode.PLAY_2D)

	btn_opt_rankings.text = "Position Rankings: " + ("ON" if show_rankings else "OFF")
	btn_opt_winbar.text = "Win Chance Bar: " + ("ON" if show_win_chance else "OFF")
	btn_opt_anim.text = "Animations: " + anim_name
	btn_opt_cam.text = "Board View: " + ("2D Classic" if is_2d else "3D Tabletop")

	lbl_bar_view_txt.text = "2D" if is_2d else "3D"
	lbl_bar_ranks_txt.text = "Ranks ON" if show_rankings else "Ranks"

	btn_opt_rankings.visible = true
	btn_bar_hint.visible = true
	btn_bar_undo.visible = true
	btn_bar_ranks.visible = true

	win_bar_box.visible = show_win_chance
	_sync_board_safe_rect()
	_refresh_onboard_rank_badges()


func _build_promo_overlay() -> void:
	overlay_promo = Control.new()
	overlay_promo.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay_promo.visible = false
	ui_layer.add_child(overlay_promo)

	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.03, 0.04, 0.08, 0.72)
	overlay_promo.add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay_promo.add_child(center)

	promo_panel = _make_panel(Color(0.08, 0.11, 0.18, 0.98), Color(0.96, 0.78, 0.30, 0.9), 20)
	promo_panel.custom_minimum_size = Vector2(380, 276)
	center.add_child(promo_panel)

	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 12)
	promo_panel.add_child(v)

	var ttl := Label.new()
	ttl.text = "PROMOTE YOUR PAWN"
	ttl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ttl.add_theme_font_size_override("font_size", 21)
	ttl.add_theme_color_override("font_color", Color(0.98, 0.84, 0.42))
	v.add_child(ttl)

	var sub := Label.new()
	sub.text = "Choose which piece your Pawn becomes:"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 14)
	sub.add_theme_color_override("font_color", Color(0.80, 0.86, 0.94))
	v.add_child(sub)

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	v.add_child(grid)

	for pair in [["q", "Queen"], ["r", "Rook"], ["b", "Bishop"], ["n", "Knight"]]:
		var code: String = pair[0]
		var b := _make_btn(pair[1], Color(0.18, 0.42, 0.64), "", 17, Vector2(140, 52))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(func(): _complete_promotion(code))
		grid.add_child(b)

	var b_cancel := _make_btn("Cancel", Color(0.20, 0.24, 0.34), "back", 15, Vector2(140, 42))
	b_cancel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b_cancel.pressed.connect(_cancel_promotion)
	v.add_child(b_cancel)


func _build_gameover_overlay() -> void:
	overlay_gameover = Control.new()
	overlay_gameover.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay_gameover.visible = false
	ui_layer.add_child(overlay_gameover)

	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.03, 0.04, 0.08, 0.74)
	overlay_gameover.add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay_gameover.add_child(center)

	gameover_panel = _make_panel(Color(0.08, 0.11, 0.18, 0.98), Color(0.96, 0.78, 0.30, 0.95), 22)
	gameover_panel.custom_minimum_size = Vector2(420, 240)
	center.add_child(gameover_panel)

	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 14)
	gameover_panel.add_child(v)

	lbl_go_title = Label.new()
	lbl_go_title.text = "CHECKMATE - YOU WIN!"
	lbl_go_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_go_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl_go_title.add_theme_font_size_override("font_size", 26)
	lbl_go_title.add_theme_color_override("font_color", Color(0.98, 0.84, 0.38))
	v.add_child(lbl_go_title)

	lbl_go_sub = Label.new()
	lbl_go_sub.text = ""
	lbl_go_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_go_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl_go_sub.add_theme_font_size_override("font_size", 15)
	lbl_go_sub.add_theme_color_override("font_color", Color(0.84, 0.90, 0.96))
	v.add_child(lbl_go_sub)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 10)
	v.add_child(row)

	btn_go_review = _make_btn("Review Game", Color(0.84, 0.54, 0.14), "review", 16, Vector2(160, 52))
	btn_go_review.pressed.connect(func():
		overlay_gameover.visible = false
		_start_guided_review()
	)
	row.add_child(btn_go_review)

	var b_exit := _make_btn("Exit", Color(0.20, 0.24, 0.34), "back", 16, Vector2(110, 52))
	b_exit.pressed.connect(func():
		overlay_gameover.visible = false
		_show_mode(last_match_origin)
	)
	row.add_child(b_exit)


func _build_review_hud() -> void:
	hud_review = Control.new()
	hud_review.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud_review.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_layer.add_child(hud_review)

	rev_panel = _make_panel(Color(0.06, 0.08, 0.14, 0.96), Color(0.92, 0.74, 0.30, 0.78), 18)
	hud_review.add_child(rev_panel)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 9)
	rev_panel.add_child(v)

	bar_rev_progress = _make_progress_bar(Color(0.24, 0.84, 0.72), 8)
	v.add_child(bar_rev_progress)

	var coach_row := HBoxContainer.new()
	coach_row.add_theme_constant_override("separation", 12)
	v.add_child(coach_row)

	var coach_img := TextureRect.new()
	coach_img.texture = _load_tex("res://assets/portraits/leo.png")
	coach_img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	coach_img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	coach_img.custom_minimum_size = Vector2(52, 52)
	coach_img.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	coach_img.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	coach_row.add_child(coach_img)

	var cv := VBoxContainer.new()
	cv.alignment = BoxContainer.ALIGNMENT_CENTER
	cv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	coach_row.add_child(cv)

	lbl_rev_badge = Label.new()
	lbl_rev_badge.text = "GREAT MOVE"
	lbl_rev_badge.add_theme_font_size_override("font_size", 15)
	lbl_rev_badge.add_theme_color_override("font_color", Color(0.24, 0.92, 0.86))
	cv.add_child(lbl_rev_badge)

	lbl_rev_notation = Label.new()
	lbl_rev_notation.text = ""
	lbl_rev_notation.add_theme_font_size_override("font_size", 12)
	lbl_rev_notation.add_theme_color_override("font_color", Color(0.55, 0.60, 0.70))
	cv.add_child(lbl_rev_notation)

	lbl_rev_text = Label.new()
	lbl_rev_text.text = ""
	lbl_rev_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl_rev_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	lbl_rev_text.add_theme_font_size_override("font_size", 15)
	lbl_rev_text.add_theme_color_override("font_color", Color(0.95, 0.97, 1.0))
	v.add_child(lbl_rev_text)

	var brow := HBoxContainer.new()
	brow.add_theme_constant_override("separation", 10)
	v.add_child(brow)

	var b_exit := _make_btn("Exit", Color(0.18, 0.22, 0.32), "back", 15, Vector2(96, 48))
	b_exit.pressed.connect(func(): _show_mode(last_match_origin))
	brow.add_child(b_exit)

	btn_rev_continue = _make_btn("Continue", Color(0.84, 0.56, 0.14), "play", 17, Vector2(0, 48))
	btn_rev_continue.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_rev_continue.pressed.connect(_advance_review_step)
	brow.add_child(btn_rev_continue)


func _build_summary_overlay() -> void:
	overlay_summary = Control.new()
	overlay_summary.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay_summary.visible = false
	ui_layer.add_child(overlay_summary)

	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.03, 0.04, 0.08, 0.75)
	overlay_summary.add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay_summary.add_child(center)

	summary_panel = _make_panel(Color(0.08, 0.11, 0.18, 0.98), Color(0.96, 0.78, 0.30, 0.9), 20)
	summary_panel.custom_minimum_size = Vector2(420, 260)
	center.add_child(summary_panel)

	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 12)
	summary_panel.add_child(v)

	lbl_sum_title = Label.new()
	lbl_sum_title.text = "REVIEW COMPLETE"
	lbl_sum_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_sum_title.add_theme_font_size_override("font_size", 15)
	lbl_sum_title.add_theme_color_override("font_color", Color(0.96, 0.78, 0.30))
	v.add_child(lbl_sum_title)

	lbl_sum_big = Label.new()
	lbl_sum_big.text = "91% ACCURACY"
	lbl_sum_big.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_sum_big.add_theme_font_size_override("font_size", 38)
	lbl_sum_big.add_theme_color_override("font_color", Color(0.98, 0.98, 1.0))
	v.add_child(lbl_sum_big)

	lbl_sum_sub = Label.new()
	lbl_sum_sub.text = ""
	lbl_sum_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_sum_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl_sum_sub.add_theme_font_size_override("font_size", 15)
	lbl_sum_sub.add_theme_color_override("font_color", Color(0.76, 0.84, 0.94))
	v.add_child(lbl_sum_sub)

	btn_sum_primary = _make_btn("Continue", Color(0.18, 0.56, 0.48), "play", 17, Vector2(200, 50))
	btn_sum_primary.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	btn_sum_primary.pressed.connect(func():
		overlay_summary.visible = false
		_show_mode(last_match_origin if current_mode == Mode.REVIEW else Mode.TITLE)
	)
	v.add_child(btn_sum_primary)


func _build_licenses_overlay() -> void:
	overlay_licenses = Control.new()
	overlay_licenses.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay_licenses.visible = false
	ui_layer.add_child(overlay_licenses)

	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.03, 0.04, 0.08, 0.80)
	overlay_licenses.add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay_licenses.add_child(center)

	licenses_panel = _make_panel(Color(0.08, 0.11, 0.18, 0.98), Color(0.86, 0.68, 0.28, 0.80), 20)
	licenses_panel.custom_minimum_size = Vector2(460, 460)
	center.add_child(licenses_panel)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	licenses_panel.add_child(v)

	var ttl := Label.new()
	ttl.text = "ABOUT & OPEN SOURCE LICENSES"
	ttl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ttl.add_theme_font_size_override("font_size", 18)
	ttl.add_theme_color_override("font_color", Color(0.98, 0.84, 0.42))
	v.add_child(ttl)

	licenses_scroll = TouchScrollContainer.new()
	licenses_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	licenses_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(licenses_scroll)

	lbl_licenses_body = RichTextLabel.new()
	lbl_licenses_body.bbcode_enabled = false
	lbl_licenses_body.fit_content = true
	lbl_licenses_body.scroll_active = false
	lbl_licenses_body.mouse_filter = Control.MOUSE_FILTER_PASS
	lbl_licenses_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl_licenses_body.add_theme_font_size_override("normal_font_size", 13)
	lbl_licenses_body.add_theme_color_override("default_color", Color(0.86, 0.90, 0.96))
	licenses_scroll.add_child(lbl_licenses_body)

	var b_close := _make_btn("Close", Color(0.16, 0.46, 0.56), "back", 15, Vector2(140, 44))
	b_close.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b_close.pressed.connect(func(): overlay_licenses.visible = false)
	v.add_child(b_close)


func _open_licenses_overlay() -> void:
	var sf_status := "Stockfish 19 (starting...)"
	if stockfish != null:
		if stockfish.is_ready:
			sf_status = stockfish.engine_name
		elif stockfish.last_error != "":
			sf_status = "Unavailable — %s" % stockfish.last_error
	lbl_licenses_body.text = """CHESS — Open Source Cross-Platform Chess
License: GNU General Public License v3.0 (GPLv3)
Active Chess Engine: %s

This program is free software: you can redistribute it and/or modify it under the terms of the GNU General Public License as published by the Free Software Foundation, version 3 of the License. This program is distributed in the hope that it will be useful, WITHOUT ANY WARRANTY.

CORRESPONDING SOURCE CODE (GPLv3 Section 6)
Website: https://chess.xenify.net
The complete corresponding source code, build scripts, and full GPLv3 license text (LICENSE) are publicly available at:
https://github.com/mr-bubble-pop/chess

STOCKFISH (GNU GPLv3)
Powered by Stockfish 19 by the Stockfish developers (Tord Romstad, Marco Costalba, Joona Kiiski, Gary Linscott, Yu Nasu, Motohiro Isozaki, Hisayori Noda, and contributors).
Upstream: https://github.com/official-stockfish/Stockfish (tag sf_19)

STOCKFISH.JS (GNU GPLv3 — Web Builds)
WebAssembly port by Nathan Rugg and stockfish.js contributors.
Upstream: https://github.com/nmrugg/stockfish.js (tag v19.0.2)

GODOT ENGINE (MIT License)
Built with Godot Engine 4.7.2-stable (Copyright 2014-present Godot Engine contributors; 2007-2014 Juan Linietsky, Ariel Manzur).
Portions of this software are copyright The FreeType Project (www.freetype.org). All rights reserved.
Includes ENet (MIT), MbedTLS (Apache-2.0), and Mozilla CA certificates (MPL-2.0). See THIRD_PARTY_NOTICES.md for full details.""" % sf_status
	licenses_scroll.reset_scroll()
	overlay_licenses.visible = true


# ==================== RESPONSIVE PORTRAIT + LANDSCAPE ENGINE ====================

func _set_rect_anchors(ctrl: Control, a_l: float, a_t: float, a_r: float, a_b: float, o_l: float, o_t: float, o_r: float, o_b: float) -> void:
	ctrl.anchor_left = a_l
	ctrl.anchor_top = a_t
	ctrl.anchor_right = a_r
	ctrl.anchor_bottom = a_b
	ctrl.offset_left = o_l
	ctrl.offset_top = o_t
	ctrl.offset_right = o_r
	ctrl.offset_bottom = o_b


func _apply_responsive_layout() -> void:
	_update_android_orientation()
	var vp := get_viewport().get_visible_rect().size
	if vp.x <= 1.0 or vp.y <= 1.0:
		return
	var aspect := vp.x / vp.y
	# Use top/bottom layout for phones, tablets, AND narrow/square desktop windows (aspect < 1.38)!
	is_portrait = (aspect < 1.38)

	var modal_w := minf(480.0, vp.x - 28.0)
	human_card.custom_minimum_size = Vector2(modal_w, 0.0)
	summary_panel.custom_minimum_size = Vector2(minf(420.0, vp.x - 28.0), 250.0)
	gameover_panel.custom_minimum_size = Vector2(minf(420.0, vp.x - 28.0), 240.0)
	options_panel.custom_minimum_size = Vector2(minf(390.0, vp.x - 28.0), minf(440.0, vp.y - 32.0))
	promo_panel.custom_minimum_size = Vector2(minf(380.0, vp.x - 28.0), 276.0)
	licenses_panel.custom_minimum_size = Vector2(minf(480.0, vp.x - 28.0), minf(480.0, vp.y - 32.0))

	var p_sz := Vector2(96, 96) if (is_portrait and vp.x < 460.0) else (Vector2(114, 114) if is_portrait else Vector2(104, 104))
	for rect in bot_portrait_rects:
		(rect as TextureRect).custom_minimum_size = p_sz
	if bot_settings_flow != null:
		bot_settings_flow.vertical = is_portrait or (vp.x < 780.0)

	var is_title_landscape := (aspect >= 1.15)
	if is_title_landscape:
		# Landscape title screen: menu on the left, orbiting 3D chessboard framed to its right!
		_set_rect_anchors(title_card, 0.0, 0.0, 0.0, 1.0, 24, 24, minf(440.0, vp.x * 0.36), -24)
	else:
		# Portrait/square title screen: menu card on bottom 60%, orbiting 3D chessboard cleanly above!
		_set_rect_anchors(title_card, 0.0, 0.39, 1.0, 1.0, 14, 0, -14, -14)

	if is_portrait:
		bot_grid.columns = 2 if vp.x < 680.0 else 3
		openings_grid.columns = 1 if vp.x < 700.0 else 2

		# Compact top opponent strip + single-row 5-icon bottom bar
		var top_h := 118.0
		var bot_h := 74.0
		_set_rect_anchors(play_top_panel, 0.0, 0.0, 1.0, 0.0, 10, 10, -10, 10.0 + top_h)
		_set_rect_anchors(play_bot_panel, 0.0, 1.0, 1.0, 1.0, 10, -(bot_h + 10.0), -10, -10)
		play_action_bar.vertical = false

		# Review sits cleanly BELOW the board!
		var lower_h := minf(250.0, vp.y * 0.28)
		_set_rect_anchors(rev_panel, 0.0, 1.0, 1.0, 1.0, 12, -(lower_h + 12.0), -12, -12)

		_sync_board_safe_rect()
	else:
		# Wide Desktop Landscape: compact proportional Left Rail (22% of width, max 280px)
		var rail_w := clampf(vp.x * 0.22, 236.0, 286.0)

		bot_grid.columns = 6
		openings_grid.columns = 2

		_set_rect_anchors(play_top_panel, 0.0, 0.0, 0.0, 0.42, 16, 16, 16.0 + rail_w, -6)
		_set_rect_anchors(play_bot_panel, 0.0, 0.44, 0.0, 1.0, 16, 6, 16.0 + rail_w, -16)
		play_action_bar.vertical = true

		_set_rect_anchors(rev_panel, 0.0, 0.0, 0.0, 1.0, 16, 16, 16.0 + rail_w, -16)

		_sync_board_safe_rect()


func _sync_board_safe_rect() -> void:
	if board_3d == null:
		return
	var vp := get_viewport().get_visible_rect().size
	if vp.x <= 1.0 or vp.y <= 1.0:
		return
	if current_mode == Mode.TITLE:
		var aspect := vp.x / vp.y
		if aspect >= 1.15:
			var title_right := minf(440.0, vp.x * 0.36)
			var left_frac := (title_right + 24.0) / vp.x
			var right_margin := 24.0 / vp.x
			board_3d.set_safe_rect(Rect2(left_frac, 0.05, maxf(0.35, 1.0 - left_frac - right_margin), 0.90))
		else:
			board_3d.set_safe_rect(Rect2(0.03, 0.02, 0.94, 0.35))
		return
	if is_portrait:
		if current_mode == Mode.REVIEW:
			var lower_frac := (minf(250.0, vp.y * 0.28) + 22.0) / vp.y
			board_3d.set_safe_rect(Rect2(0.0, 0.02, 1.0, maxf(0.42, 0.96 - lower_frac)))
		else:
			var top_frac := 130.0 / vp.y
			var bot_frac := 86.0 / vp.y
			board_3d.set_safe_rect(Rect2(0.0, top_frac, 1.0, maxf(0.45, 1.0 - top_frac - bot_frac)))
	else:
		var rail_w := clampf(vp.x * 0.22, 236.0, 286.0)
		var left_frac := (rail_w + 34.0) / vp.x
		board_3d.set_safe_rect(Rect2(left_frac, 0.03, maxf(0.45, 0.98 - left_frac), 0.94))


# ==================== SCREEN SWITCHING ====================

func _show_mode(mode: int) -> void:
	if current_mode == Mode.PLAYING and mode != Mode.PLAYING:
		_match_seq += 1
		bot_thinking = false
		_hint_busy = false
		board_3d.cancel_animations()
		if stockfish != null:
			stockfish.cancel_queued_tag("live_analysis")
			stockfish.cancel_queued_tag("piece_dest")
	if current_mode == Mode.REVIEW and mode != Mode.REVIEW:
		_review_seq += 1
		_review_busy = false
		if btn_rev_continue != null:
			btn_rev_continue.disabled = false
	pending_promo_from = -1
	pending_promo_to = -1
	current_mode = mode
	screen_title.visible = (mode == Mode.TITLE)
	screen_bot_select.visible = (mode == Mode.BOT_SELECT)
	screen_human.visible = (mode == Mode.HUMAN_MENU)
	screen_openings.visible = (mode == Mode.LEARN_OPENINGS)
	hud_play.visible = (mode == Mode.PLAYING)
	hud_review.visible = (mode == Mode.REVIEW)
	overlay_options.visible = false
	overlay_promo.visible = false
	overlay_gameover.visible = false
	overlay_summary.visible = false
	overlay_licenses.visible = false

	board_3d.clear_highlights()
	board_3d.clear_arrows()
	board_3d.clear_badges()

	if mode == Mode.TITLE:
		title_scroll.reset_scroll()
	elif mode == Mode.BOT_SELECT:
		bot_scroll.reset_scroll()
	elif mode == Mode.LEARN_OPENINGS:
		openings_scroll.reset_scroll()
	elif mode == Mode.HUMAN_MENU:
		human_scroll.reset_scroll()

	if mode == Mode.TITLE or mode == Mode.BOT_SELECT or mode == Mode.HUMAN_MENU or mode == Mode.LEARN_OPENINGS:
		board_3d.set_flipped(false)
		board_3d.set_cam_mode(Board3D.CamMode.TITLE)
		_sync_board_safe_rect()
		_refresh_coach_ui()
	else:
		# Default to crisp 2D Classic view on narrow mobile screens (1-tap switch to 3D anytime!), 3D on desktop!
		if board_3d.cam_mode == Board3D.CamMode.TITLE:
			board_3d.set_cam_mode(Board3D.CamMode.PLAY_2D if is_portrait else Board3D.CamMode.PLAY_3D)
		_refresh_options_labels()
		_sync_board_safe_rect()


func _refresh_coach_ui() -> void:
	if lbl_coach_tile_elo != null:
		lbl_coach_tile_elo.text = "FEATURED COACH - DYNAMIC (%d ELO)" % coach_elo
	_update_bot_start_button_text()


func _toggle_cam_view() -> void:
	if board_3d.cam_mode == Board3D.CamMode.PLAY_3D:
		board_3d.set_cam_mode(Board3D.CamMode.PLAY_2D)
	else:
		board_3d.set_cam_mode(Board3D.CamMode.PLAY_3D)
	_refresh_options_labels()


# ==================== BOT & HUMAN GAMEPLAY ====================

func _resolve_side(pref: String) -> String:
	if pref == "w" or pref == "b":
		return pref
	return "w" if randi() % 2 == 0 else "b"


func _reset_live_caches() -> void:
	_cached_hint_ply = -1
	_cached_hint_best = {}
	_cached_prob_ply = -1
	_cached_probs = {}
	_cached_sf_win_pct_w = 50
	_cached_sf_eval_ply = -1
	_cached_sf_best_cp = 0
	_cached_sf_best_uci = ""
	_cached_sf_best_plain = ""
	_hint_busy = false


func _start_bot_match(opening_id: String = "") -> void:
	_match_seq += 1
	is_pass_and_play = false
	selected_opening_id = opening_id
	last_match_origin = Mode.LEARN_OPENINGS if opening_id != "" else Mode.BOT_SELECT
	var start_op: Dictionary = ChessEngine.get_opening_by_id(opening_id) if opening_id != "" else {}
	player_color = String(start_op.get("side", "w")) if not start_op.is_empty() else _resolve_side(selected_side_pref)
	engine.reset()
	selected_sq = -1
	legal_for_selected.clear()
	bot_thinking = false
	match_over = false
	_reset_live_caches()
	_opening_practice_active = (selected_opening_id != "")
	_opening_completed_notified = false
	_match_used_assist = false
	_coach_match_rated = false
	if stockfish != null:
		stockfish.cancel_queued_tag("live_analysis")
		stockfish.cancel_queued_tag("piece_dest")
		stockfish.new_game()

	clock_enabled = (bot_time_seconds > 0 and opening_id == "")
	white_time = float(bot_time_seconds)
	black_time = float(bot_time_seconds)
	lbl_clocks.visible = clock_enabled
	_update_clock_label()

	board_3d.set_flipped(player_color == "b")
	board_3d.sync_from_engine(engine)
	_show_mode(Mode.PLAYING)

	tex_opp_portrait.texture = _load_tex(selected_bot["portrait"])
	var elo := custom_elo if selected_bot.get("is_custom", false) else (coach_elo if selected_bot.get("is_coach", false) else int(selected_bot["elo"]))
	lbl_opp_name.text = "%s (MAX)" % selected_bot["name"] if (selected_bot.get("is_custom", false) and elo >= 3200) else "%s (%d)" % [selected_bot["name"], elo]

	if selected_opening_id != "" and not start_op.is_empty():
		var total_moves: int = start_op["moves"].size()
		var total_player_moves := int(total_moves / 2) if player_color == "b" else int((total_moves + 1) / 2)
		if player_color == "b":
			lbl_opp_sub.text = "Opening: %s (Black, 1/%d)" % [start_op["name"], total_player_moves]
			lbl_coach_toast.text = "Learning %s as Black — Coach opens first!" % start_op["name"]
			_update_rankings_and_winbar()
			_trigger_bot_turn()
			return
		lbl_opp_sub.text = "Opening: %s (White, 1/%d)" % [start_op["name"], total_player_moves]
		var first_uci: String = start_op["moves"][0]
		lbl_coach_toast.text = "Follow the blue arrow to learn the %s!" % start_op["name"]
		board_3d.show_arrow(ChessEngine.sq_to_idx(first_uci.substr(0, 2)), ChessEngine.sq_to_idx(first_uci.substr(2, 2)), true)
	elif player_color == "b":
		lbl_opp_sub.text = "You are Black - %s moves first..." % selected_bot["name"]
		lbl_coach_toast.text = "Random draw: You play Black!" if selected_side_pref == "?" else "Playing as Black!"
		_update_rankings_and_winbar()
		_trigger_bot_turn()
		return
	else:
		lbl_opp_sub.text = "Your turn (White)"
		lbl_coach_toast.text = "Random draw: You play White!" if selected_side_pref == "?" else ""

	_update_rankings_and_winbar()


func _start_pass_and_play() -> void:
	_match_seq += 1
	is_pass_and_play = true
	selected_opening_id = ""
	last_match_origin = Mode.HUMAN_MENU
	player_color = "w"
	engine.reset()
	selected_sq = -1
	legal_for_selected.clear()
	bot_thinking = false
	match_over = false
	_reset_live_caches()
	_opening_practice_active = false
	_opening_completed_notified = false
	if stockfish != null:
		stockfish.cancel_queued_tag("live_analysis")
		stockfish.cancel_queued_tag("piece_dest")
		stockfish.new_game()

	clock_enabled = true
	white_time = float(human_time_seconds)
	black_time = float(human_time_seconds)
	lbl_clocks.visible = true
	_update_clock_label()

	board_3d.set_flipped(false)
	board_3d.sync_from_engine(engine)
	_show_mode(Mode.PLAYING)
	tex_opp_portrait.texture = _load_tex("res://assets/portraits/maya.png")
	lbl_opp_name.text = "Pass and Play"
	lbl_opp_sub.text = "White to move (%d min)" % int(human_time_seconds / 60)
	lbl_coach_toast.text = ""
	_update_rankings_and_winbar()


func _update_clock_label() -> void:
	if not clock_enabled:
		return
	lbl_clocks.text = "W %s\nB %s" % [_fmt_time(white_time), _fmt_time(black_time)]


func _update_rankings_and_winbar() -> void:
	var st := engine.game_status()
	if st["over"]:
		if st["type"] == "checkmate":
			_cached_sf_win_pct_w = 100 if st["winner"] == "w" else 0
		else:
			_cached_sf_win_pct_w = 50
	_apply_win_chance_ui(_cached_sf_win_pct_w)
	_refresh_onboard_rank_badges()
	_request_stockfish_live_analysis()


func _apply_win_chance_ui(wp_white: int) -> void:
	if not show_win_chance:
		return
	if is_pass_and_play:
		bar_win_chance.value = wp_white
		lbl_win_pct.text = "Win Chance: White %d%%  |  %d%% Black" % [wp_white, 100 - wp_white]
	else:
		var my_pct := wp_white if player_color == "w" else (100 - wp_white)
		bar_win_chance.value = my_pct
		lbl_win_pct.text = "Win Chance: You %d%%  |  %d%% Opp" % [my_pct, 100 - my_pct]


func _request_stockfish_live_analysis() -> void:
	if stockfish == null:
		return
	if current_mode != Mode.PLAYING or match_over:
		return
	var is_coach_match: bool = (not is_pass_and_play and selected_bot.get("is_coach", false))
	if not show_win_chance and not show_rankings and not is_coach_match:
		return
	if not is_pass_and_play and engine.turn != player_color:
		return

	_analysis_seq += 1
	var my_seq := _analysis_seq
	var my_match := _match_seq
	var ply := engine.history.size()
	var fen := engine.to_fen()
	var side_to_move := engine.turn
	var want_multipv := 8 if show_rankings else 1
	if not stockfish.is_ready:
		if not await stockfish.wait_until_ready():
			return
		if my_match != _match_seq or my_seq != _analysis_seq or current_mode != Mode.PLAYING or match_over or engine.history.size() != ply:
			return
	var res := await stockfish.analyze_position(fen, 110 if show_rankings else 70, want_multipv, 12, PackedStringArray(), 0, "live_analysis", false)
	if my_match != _match_seq or my_seq != _analysis_seq or current_mode != Mode.PLAYING or match_over or engine.history.size() != ply:
		return
	if not bool(res.get("ok", false)) or res["lines"].is_empty():
		return

	var top_cp: int = int(res["lines"][0]["cp"])
	var best_uci: String = String(res.get("bestmove", res["lines"][0].get("uci", "")))
	var best_mv := engine.find_legal_move_uci(best_uci)
	_cached_sf_best_cp = top_cp
	_cached_sf_best_uci = best_uci
	_cached_sf_best_plain = ChessEngine.describe_move_plain(best_mv) if not best_mv.is_empty() else best_uci
	_cached_sf_eval_ply = ply

	var white_cp := top_cp if side_to_move == "w" else -top_cp
	_cached_sf_win_pct_w = int(round(ChessEngine.cp_to_win_pct(white_cp)))
	_apply_win_chance_ui(_cached_sf_win_pct_w)

	if show_rankings:
		var sf_probs := engine.probabilities_from_uci_lines(res["lines"])
		if not sf_probs["piece_pct"].is_empty():
			_cached_probs = sf_probs
			_cached_prob_ply = ply
			_refresh_onboard_rank_badges()


## Uses Stockfish UCI `searchmoves` to score EVERY legal destination of the clicked piece!
func _request_stockfish_piece_destinations(sq: int, moves: Array) -> void:
	if not show_rankings or stockfish == null or not stockfish.is_ready or moves.is_empty():
		return
	if current_mode != Mode.PLAYING or match_over:
		return

	var seen: Dictionary = {}
	var uci_list := PackedStringArray()
	for m in moves:
		var uci := ChessEngine.idx_to_sq(m["from"]) + ChessEngine.idx_to_sq(m["to"])
		if engine.is_promotion_move(m["from"], m["to"]):
			uci += "q"
		if not seen.has(uci):
			seen[uci] = true
			uci_list.append(uci)
	if uci_list.is_empty():
		return

	_piece_search_seq += 1
	var my_seq := _piece_search_seq
	var my_match := _match_seq
	var ply := engine.history.size()
	var res := await stockfish.analyze_position(engine.to_fen(), 80, uci_list.size(), 10, uci_list, 0, "piece_dest", false)
	if my_match != _match_seq or my_seq != _piece_search_seq or selected_sq != sq or current_mode != Mode.PLAYING or match_over or engine.history.size() != ply:
		return
	if not bool(res.get("ok", false)) or res["lines"].is_empty():
		return

	var has_anchor := (_cached_sf_eval_ply == ply)
	var dest_probs := engine.probabilities_from_uci_lines(res["lines"], has_anchor, _cached_sf_best_cp)
	if dest_probs["move_pct"].is_empty():
		return

	if _cached_prob_ply != ply or _cached_probs.is_empty():
		_cached_probs = dest_probs
		_cached_prob_ply = ply
	else:
		for k in dest_probs["move_pct"]:
			_cached_probs["move_pct"][k] = dest_probs["move_pct"][k]
			_cached_probs["move_qual"][k] = dest_probs["move_qual"][k]
	_refresh_onboard_rank_badges()


## Renders top probability % right ON each piece, or each destination % when a piece is clicked!
func _refresh_onboard_rank_badges() -> void:
	if board_3d == null:
		return
	if not show_rankings or current_mode != Mode.PLAYING or match_over or bot_thinking or (not is_pass_and_play and engine.turn != player_color):
		board_3d.clear_badges()
		return
	var ply := engine.history.size()
	if _cached_prob_ply != ply or _cached_probs.is_empty():
		board_3d.clear_badges()
		return
	if selected_sq != -1 and not legal_for_selected.is_empty():
		board_3d.show_destination_badges(selected_sq, legal_for_selected, _cached_probs["move_pct"], _cached_probs["move_qual"])
	else:
		board_3d.show_piece_badges(_cached_probs["piece_pct"], _cached_probs["piece_qual"])


func _on_square_clicked(idx: int) -> void:
	if overlay_options.visible or overlay_promo.visible or overlay_gameover.visible or overlay_summary.visible or overlay_licenses.visible:
		return
	if current_mode != Mode.PLAYING or bot_thinking or board_3d.is_animating or match_over:
		return
	if not is_pass_and_play and engine.turn != player_color:
		return

	for m in legal_for_selected:
		if m["to"] == idx:
			if engine.is_promotion_move(selected_sq, idx):
				pending_promo_from = selected_sq
				pending_promo_to = idx
				overlay_promo.visible = true
				return
			await _execute_player_move(selected_sq, idx, "")
			return

	var p = engine.board[idx]
	if idx != selected_sq and p != null and p["color"] == engine.turn:
		selected_sq = idx
		legal_for_selected.clear()
		for m in engine.legal_moves():
			if m["from"] == idx:
				legal_for_selected.append(m)
		var last: Dictionary = engine.history.back() if not engine.history.is_empty() else {}
		board_3d.show_highlights(selected_sq, legal_for_selected, last)
		_refresh_onboard_rank_badges()
		_request_stockfish_piece_destinations(selected_sq, legal_for_selected)
	else:
		_piece_search_seq += 1
		if stockfish != null:
			stockfish.cancel_queued_tag("piece_dest")
		selected_sq = -1
		legal_for_selected.clear()
		var last: Dictionary = engine.history.back() if not engine.history.is_empty() else {}
		board_3d.show_highlights(-1, [], last)
		_refresh_onboard_rank_badges()


func _cancel_promotion() -> void:
	overlay_promo.visible = false
	pending_promo_from = -1
	pending_promo_to = -1


func _complete_promotion(piece_code: String) -> void:
	overlay_promo.visible = false
	if pending_promo_from != -1 and pending_promo_to != -1:
		var f := pending_promo_from
		var t := pending_promo_to
		pending_promo_from = -1
		pending_promo_to = -1
		await _execute_player_move(f, t, piece_code)


func _format_draw_headline(status: Dictionary) -> String:
	var reason := String(status.get("reason", ""))
	if reason == "stalemate":
		return "STALEMATE - DRAW!"
	if reason != "":
		return "DRAW - %s!" % reason.to_upper()
	return "DRAW!"


func _format_draw_subtext(status: Dictionary) -> String:
	var reason := String(status.get("reason", ""))
	if reason == "insufficient material":
		return "Neither side has enough material left to force checkmate. Want to review the match?"
	if reason == "threefold repetition":
		return "The same position occurred three times. Want to review the match?"
	if reason == "50-move rule":
		return "Fifty moves passed without a capture or pawn move. Want to review the match?"
	return "Neither side has a legal move left. Want to review the match?"


func _execute_player_move(from_idx: int, to_idx: int, promo_choice: String) -> void:
	var my_match := _match_seq
	var rec := engine.make_move(from_idx, to_idx, promo_choice)
	if rec.is_empty():
		return
	selected_sq = -1
	legal_for_selected.clear()
	if stockfish != null:
		stockfish.cancel_queued_tag("piece_dest")
	board_3d.clear_highlights()
	board_3d.clear_badges()
	await board_3d.animate_move(rec, engine)
	if my_match != _match_seq or current_mode != Mode.PLAYING or match_over:
		return
	board_3d.show_highlights(-1, [], rec)
	_after_player_move(rec, my_match)


func _after_player_move(rec: Dictionary, my_match: int) -> void:
	if lbl_coach_toast.text.begins_with("Hint:"):
		lbl_coach_toast.text = ""
	var prev_ply := engine.history.size() - 1
	var had_sf_prev := (_cached_sf_eval_ply == prev_ply)
	var prev_sf_cp := _cached_sf_best_cp
	var prev_sf_best_uci := _cached_sf_best_uci
	var prev_sf_best_plain := _cached_sf_best_plain

	var op := engine.detect_current_opening()
	if not op.is_empty() and selected_opening_id == "":
		lbl_coach_toast.text = "Opening: %s" % op["name"]

	var just_completed_opening := false
	# Check opening completion immediately when player makes the final book move (e.g. Black defenses!)
	if _opening_practice_active and selected_opening_id != "":
		var pract := ChessEngine.get_opening_by_id(selected_opening_id)
		var ply_now := engine.history.size()
		var total_m: int = pract["moves"].size()
		var on_book := true
		for i in range(mini(ply_now, total_m)):
			if engine.history[i]["uci"] != pract["moves"][i]:
				on_book = false
				break
		if on_book and ply_now >= total_m:
			_opening_practice_active = false
			if not _opening_completed_notified:
				_opening_completed_notified = true
				just_completed_opening = true
				lbl_coach_toast.text = "Opening Complete! You finished the %s — keep playing the match!" % pract["name"]

	_update_rankings_and_winbar()

	var status := engine.game_status()
	if status["over"]:
		if status["type"] == "checkmate":
			var winner_str := "CHECKMATE - YOU WIN!" if (not is_pass_and_play and status["winner"] == player_color) else ("CHECKMATE - WHITE WINS!" if status["winner"] == "w" else "CHECKMATE - BLACK WINS!")
			var match_res := "" if is_pass_and_play else ("win" if status["winner"] == player_color else "loss")
			_trigger_game_over(winner_str, "Every escape square was sealed. Ready to review the key moments?", match_res)
		else:
			var draw_res := "" if is_pass_and_play else "draw"
			_trigger_game_over(_format_draw_headline(status), _format_draw_subtext(status), draw_res)
		return

	if is_pass_and_play:
		lbl_opp_sub.text = ("White to move" if engine.turn == "w" else "Black to move") + (" - CHECK!" if engine.in_check() else "")
		return

	# Lock bot turn before awaiting coach analysis so Undo cannot slip in mid-await
	bot_thinking = true

	# Live Stockfish feedback from Coach Leo (coaching tips only; Elo adapts on match outcome)
	if selected_bot.get("is_coach", false) and not _opening_practice_active and not just_completed_opening:
		if had_sf_prev and stockfish != null and stockfish.is_ready:
			var post_res := await stockfish.analyze_position(engine.to_fen(), 55, 1, 10)
			if my_match != _match_seq or current_mode != Mode.PLAYING or match_over:
				bot_thinking = false
				return
			if bool(post_res.get("ok", false)) and not post_res["lines"].is_empty():
				var post_cp := -int(post_res["lines"][0]["cp"])
				var win_before := ChessEngine.cp_to_win_pct(prev_sf_cp)
				var win_after := ChessEngine.cp_to_win_pct(post_cp)
				var win_loss := maxf(0.0, win_before - win_after)
				var played_uci := String(rec.get("uci", ""))
				var is_top := (played_uci == prev_sf_best_uci or (prev_sf_cp - post_cp) <= 15)
				if win_loss >= 18.0 and not is_top and prev_sf_best_plain != "":
					lbl_coach_toast.text = "Coach: Careful — that slipped! Tap Undo to try %s." % prev_sf_best_plain
				elif win_loss >= 9.0 and not is_top and prev_sf_best_plain != "":
					lbl_coach_toast.text = "Coach: Playable, though %s kept stronger pressure." % prev_sf_best_plain
				elif is_top and (rec["capture"] != null or rec["san"].contains("+") or win_after >= 60.0):
					lbl_coach_toast.text = "Coach: Great move (%s)!" % rec["plain"]
				elif is_top:
					lbl_coach_toast.text = "Coach: Strong move (%s)!" % rec["plain"]
		elif rec["san"].contains("+"):
			lbl_coach_toast.text = "Coach: Check! Great pressure on the King."

	_trigger_bot_turn()


func _trigger_bot_turn() -> void:
	var my_match := _match_seq
	bot_thinking = true
	if stockfish != null:
		stockfish.cancel_queued_tag("live_analysis")
		stockfish.cancel_queued_tag("piece_dest")
	lbl_opp_sub.text = "%s is thinking..." % selected_bot["name"]
	await get_tree().create_timer(0.18).timeout
	if my_match != _match_seq or current_mode != Mode.PLAYING or match_over:
		bot_thinking = false
		return

	var elo := custom_elo if selected_bot.get("is_custom", false) else (coach_elo if selected_bot.get("is_coach", false) else int(selected_bot["elo"]))
	var chosen_move: Dictionary = {}
	var promo_choice := "q"

	# 1. If in Opening Practice mode and still on book, follow the opening line
	if selected_opening_id != "" and selected_opening_id != "free":
		var op := ChessEngine.get_opening_by_id(selected_opening_id)
		var ply := engine.history.size()
		if not op.is_empty() and ply < op["moves"].size():
			var in_line := true
			for i in range(ply):
				if engine.history[i]["uci"] != op["moves"][i]:
					in_line = false
					break
			if in_line:
				chosen_move = engine.find_legal_move_uci(String(op["moves"][ply]))

	# 2. Ask Stockfish 19 at calibrated Elo strength (no fallback engine)
	if chosen_move.is_empty() and stockfish != null:
		var sf_res := await stockfish.pick_move_for_elo(engine.to_fen(), elo, selected_bot["style"])
		if my_match != _match_seq or current_mode != Mode.PLAYING or match_over:
			bot_thinking = false
			return
		if bool(sf_res.get("ok", false)):
			var best_uci := String(sf_res.get("bestmove", ""))
			chosen_move = engine.find_legal_move_uci(best_uci)
			if best_uci.length() >= 5:
				promo_choice = best_uci.substr(4, 1).to_lower()

	if chosen_move.is_empty():
		bot_thinking = false
		var err_reason := stockfish.last_error if (stockfish != null and stockfish.last_error != "") else "Stockfish did not return a move"
		push_error("Bot turn failed (Stockfish unavailable): %s" % err_reason)
		lbl_opp_sub.text = "Stockfish engine unavailable"
		lbl_coach_toast.text = "Engine error: %s" % err_reason
		return

	bot_thinking = false
	var bot_rec := engine.make_move(chosen_move["from"], chosen_move["to"], promo_choice)
	if bot_rec.is_empty():
		return
	await board_3d.animate_move(bot_rec, engine)
	if my_match != _match_seq or current_mode != Mode.PLAYING or match_over:
		return
	board_3d.show_highlights(-1, [], bot_rec)
	_update_rankings_and_winbar()

	if _opening_practice_active and selected_opening_id != "":
		var pract := ChessEngine.get_opening_by_id(selected_opening_id)
		var ply := engine.history.size()
		var total_moves: int = pract["moves"].size()
		var in_line := true
		for i in range(mini(ply, total_moves)):
			if engine.history[i]["uci"] != pract["moves"][i]:
				in_line = false
				break
		if not in_line:
			_opening_practice_active = false
			lbl_coach_toast.text = "You left the %s line — keep playing freely, or tap Undo to stay on book!" % pract["name"]
		elif ply >= total_moves:
			_opening_practice_active = false
			if not _opening_completed_notified:
				_opening_completed_notified = true
				lbl_coach_toast.text = "Opening Complete! You finished the %s — keep playing the match!" % pract["name"]
		else:
			var step_num := int(ply / 2) + 1
			var total_steps := int(total_moves / 2) if player_color == "b" else int((total_moves + 1) / 2)
			var next_u: String = pract["moves"][ply]
			board_3d.show_arrow(ChessEngine.sq_to_idx(next_u.substr(0, 2)), ChessEngine.sq_to_idx(next_u.substr(2, 2)), true)
			lbl_coach_toast.text = "%s (%d/%d): follow the blue arrow!" % [pract["name"], step_num, total_steps]

	var st2 := engine.game_status()
	if st2["over"]:
		if st2["type"] == "checkmate":
			_trigger_game_over("CHECKMATE - OPPONENT WINS", "Tough battle! Review the match to spot the key turning points.", "loss")
		else:
			_trigger_game_over(_format_draw_headline(st2), _format_draw_subtext(st2), "draw")
	else:
		var side_name := "White" if player_color == "w" else "Black"
		if _opening_completed_notified and selected_opening_id != "":
			var done_op := ChessEngine.get_opening_by_id(selected_opening_id)
			lbl_opp_sub.text = "%s complete - Your turn!" % done_op["name"] + (" (CHECK!)" if engine.in_check() else "")
		elif _opening_practice_active and selected_opening_id != "":
			var cur_op := ChessEngine.get_opening_by_id(selected_opening_id)
			var cur_step := int(engine.history.size() / 2) + 1
			var tot_m: int = cur_op["moves"].size()
			var tot_steps := int(tot_m / 2) if player_color == "b" else int((tot_m + 1) / 2)
			lbl_opp_sub.text = "Opening: %s (%d/%d)" % [cur_op["name"], cur_step, tot_steps]
		else:
			lbl_opp_sub.text = "Your turn (%s)" % side_name + (" - CHECK!" if engine.in_check() else "")


func _apply_coach_match_result(result: String) -> String:
	if current_mode != Mode.PLAYING or is_pass_and_play or selected_opening_id != "":
		return ""
	if not selected_bot.get("is_coach", false) or _coach_match_rated:
		return ""
	_coach_match_rated = true

	var old_elo := coach_elo
	var delta := 0
	var assist_dampened := false

	if result == "win":
		if _match_used_assist:
			coach_streak = 0
			delta = 25
			assist_dampened = true
		else:
			coach_streak = (coach_streak + 1) if coach_streak > 0 else 1
			if coach_streak >= 3:
				delta = 175
			elif coach_streak == 2:
				delta = 125
			else:
				delta = 75
	elif result == "loss":
		coach_streak = (coach_streak - 1) if coach_streak < 0 else -1
		if coach_streak <= -3:
			delta = -175
		elif coach_streak == -2:
			delta = -125
		else:
			delta = -75
	elif result == "draw":
		coach_streak = 0
		delta = 0
	else:
		return ""

	coach_elo = clampi(old_elo + delta, COACH_ELO_MIN, COACH_ELO_MAX)
	var actual_delta := coach_elo - old_elo
	_save_profile()
	lbl_opp_name.text = "%s (%d)" % [selected_bot["name"], coach_elo]
	_refresh_coach_ui()

	if result == "draw":
		return "Coach Leo stays at %d Elo — evenly matched!" % coach_elo
	if actual_delta > 0:
		if assist_dampened:
			return "Coach Leo stepped up: %d -> %d Elo (+%d, reduced with Hints/Undo)." % [old_elo, coach_elo, actual_delta]
		return "Coach Leo stepped up: %d -> %d Elo (+%d)." % [old_elo, coach_elo, actual_delta]
	if actual_delta < 0:
		return "Coach Leo eased back: %d -> %d Elo (%d)." % [old_elo, coach_elo, actual_delta]
	if result == "win":
		return "Coach Leo is at max dynamic level (%d Elo)!" % coach_elo
	return "Coach Leo is at minimum level (%d Elo)." % coach_elo


func _trigger_game_over(headline: String, subtext: String, match_result: String = "") -> void:
	_match_seq += 1
	match_over = true
	bot_thinking = false
	var final_sub := subtext
	if match_result != "":
		var coach_note := _apply_coach_match_result(match_result)
		if coach_note != "":
			final_sub = "%s\n%s" % [subtext, coach_note]
	lbl_opp_sub.text = headline
	lbl_go_title.text = headline
	lbl_go_sub.text = final_sub
	overlay_gameover.visible = true


func _take_back_move() -> void:
	if bot_thinking or board_3d.is_animating or engine.history.is_empty():
		return
	if not is_pass_and_play and player_color == "b" and engine.history.size() < 2:
		return
	_match_seq += 1
	_match_used_assist = true
	match_over = false
	overlay_gameover.visible = false
	if not is_pass_and_play and engine.turn == player_color and engine.history.size() >= 2:
		engine.undo()
		engine.undo()
	else:
		engine.undo()
	selected_sq = -1
	legal_for_selected.clear()
	board_3d.sync_from_engine(engine)
	var last: Dictionary = engine.history.back() if not engine.history.is_empty() else {}
	board_3d.show_highlights(-1, [], last)
	board_3d.clear_arrows()
	if is_pass_and_play:
		lbl_opp_sub.text = ("White to move" if engine.turn == "w" else "Black to move") + (" - CHECK!" if engine.in_check() else "")
	else:
		lbl_opp_sub.text = "Your turn (%s)" % ("White" if player_color == "w" else "Black") + (" - CHECK!" if engine.in_check() else "")
	lbl_coach_toast.text = "Move taken back!"
	_reset_live_caches()
	if selected_opening_id != "":
		var pract := ChessEngine.get_opening_by_id(selected_opening_id)
		if not pract.is_empty():
			var ply := engine.history.size()
			var in_line: bool = ply < int(pract["moves"].size())
			if in_line:
				for i in range(ply):
					if engine.history[i]["uci"] != pract["moves"][i]:
						in_line = false
						break
			if in_line:
				_opening_practice_active = true
				_opening_completed_notified = false
				var next_u: String = pract["moves"][ply]
				board_3d.show_arrow(ChessEngine.sq_to_idx(next_u.substr(0, 2)), ChessEngine.sq_to_idx(next_u.substr(2, 2)), true)
				lbl_coach_toast.text = "Back on the %s line! Follow the blue arrow." % pract["name"]
	_update_rankings_and_winbar()


func _show_coach_hint() -> void:
	if current_mode != Mode.PLAYING or bot_thinking or board_3d.is_animating or match_over or _hint_busy:
		return
	var my_match := _match_seq
	var ply := engine.history.size()
	# Return cached hint instantaneously if already computed for this exact turn!
	if _cached_hint_ply == ply and not _cached_hint_best.is_empty():
		_match_used_assist = true
		board_3d.show_arrow(_cached_hint_best["move"]["from"], _cached_hint_best["move"]["to"], false)
		lbl_coach_toast.text = _cached_hint_best.get("toast", "Hint: Try %s!" % _cached_hint_best["plain"])
		return

	_hint_busy = true
	lbl_coach_toast.text = "Finding the best move..."

	var best: Dictionary = {}
	if stockfish != null:
		var sf_res := await stockfish.analyze_position(engine.to_fen(), 180, 1, 14, PackedStringArray(), 0, "hint", true)
		if my_match != _match_seq or current_mode != Mode.PLAYING or match_over or engine.history.size() != ply:
			_hint_busy = false
			return
		if bool(sf_res.get("ok", false)):
			var mv := engine.find_legal_move_uci(String(sf_res.get("bestmove", "")))
			if not mv.is_empty():
				var plain := ChessEngine.describe_move_plain(mv)
				var mate_in := int(sf_res["lines"][0].get("mate", 0)) if not sf_res["lines"].is_empty() else 0
				var toast := "Hint: Mate in %d with %s!" % [mate_in, plain] if mate_in > 0 else "Hint: Try %s!" % plain
				best = {"move": mv, "plain": plain, "toast": toast}

	_hint_busy = false
	if best.is_empty():
		var err_reason := stockfish.last_error if (stockfish != null and stockfish.last_error != "") else "Stockfish is not ready"
		lbl_coach_toast.text = "Hint unavailable: %s" % err_reason
		return
	_cached_hint_ply = ply
	_cached_hint_best = best
	_match_used_assist = true
	board_3d.show_arrow(best["move"]["from"], best["move"]["to"], false)
	lbl_coach_toast.text = best["toast"]


# ==================== GUIDED REVIEW ====================

func _start_guided_review() -> void:
	_review_seq += 1
	var my_rev_seq := _review_seq
	review_step = 0
	board_3d.set_flipped(player_color == "b")
	_show_mode(Mode.REVIEW)
	if stockfish != null:
		stockfish.cancel_queued_tag("live_analysis")
		stockfish.cancel_queued_tag("piece_dest")

	if engine.history.size() < 2:
		review_data = {
			"ok": false,
			"accuracy": -1,
			"moments": [],
			"summary": "Play at least 2 moves to review your game with Stockfish."
		}
		_display_review_moment()
		return

	_review_busy = true
	btn_rev_continue.disabled = true
	lbl_rev_badge.text = "GAME REVIEW"
	lbl_rev_badge.add_theme_color_override("font_color", Color(0.28, 0.86, 0.96))
	lbl_rev_notation.text = ""
	lbl_rev_text.text = "Analyzing your game..."
	bar_rev_progress.value = 5.0

	if stockfish != null and await stockfish.wait_until_ready():
		if my_rev_seq != _review_seq or current_mode != Mode.REVIEW:
			return
		var sim := ChessEngine.new()
		var fens: Array = [sim.to_fen()]
		for h in engine.history:
			sim.make_move(h["from"], h["to"], h.get("promo", ""))
			fens.append(sim.to_fen())

		var sf_evals: Array = []
		var total := fens.size()
		for i in range(total):
			if my_rev_seq != _review_seq or current_mode != Mode.REVIEW:
				return
			bar_rev_progress.value = float(i + 1) / float(total) * 100.0
			lbl_rev_text.text = "Analyzing your game (%d / %d)..." % [i + 1, total]
			var res := await stockfish.analyze_position(String(fens[i]), 55, 1, 10)
			if my_rev_seq != _review_seq or current_mode != Mode.REVIEW:
				return
			if bool(res.get("ok", false)) and not res["lines"].is_empty():
				sf_evals.append({
					"ok": true,
					"best_uci": String(res.get("bestmove", "")),
					"cp": int(res["lines"][0].get("cp", 0)),
					"mate": int(res["lines"][0].get("mate", 0))
				})
			else:
				sf_evals.append({"ok": false, "best_uci": "", "cp": 0, "mate": 0})

		_review_busy = false
		btn_rev_continue.disabled = false
		review_data = engine.build_review_from_stockfish(player_color, sf_evals, is_pass_and_play)
	else:
		if my_rev_seq != _review_seq or current_mode != Mode.REVIEW:
			return
		_review_busy = false
		btn_rev_continue.disabled = false
		var err_reason := stockfish.last_error if (stockfish != null and stockfish.last_error != "") else "Stockfish 19 is unavailable"
		review_data = {
			"ok": false,
			"accuracy": -1,
			"moments": [],
			"summary": "Game Review requires Stockfish 19 (%s)." % err_reason
		}

	_display_review_moment()


func _display_review_moment() -> void:
	var moments: Array = review_data["moments"]
	if moments.is_empty() or review_step >= moments.size():
		var acc := int(review_data.get("accuracy", -1))
		var review_ok := bool(review_data.get("ok", acc >= 0)) and acc >= 0
		if not review_ok:
			lbl_sum_title.text = "REVIEW UNAVAILABLE"
			lbl_sum_big.text = "NO ANALYSIS"
		elif is_pass_and_play and int(review_data.get("white_accuracy", -1)) >= 0 and int(review_data.get("black_accuracy", -1)) >= 0:
			lbl_sum_title.text = "REVIEW COMPLETE"
			lbl_sum_big.text = "W %d%%  |  B %d%%" % [int(review_data["white_accuracy"]), int(review_data["black_accuracy"])]
		else:
			lbl_sum_title.text = "REVIEW COMPLETE"
			lbl_sum_big.text = "%d%% ACCURACY" % acc
		lbl_sum_sub.text = review_data["summary"]
		btn_sum_primary.text = "Exit"
		overlay_summary.visible = true
		return

	var m: Dictionary = moments[review_step]
	engine.restore_state(m["state"])
	board_3d.sync_from_engine(engine)
	board_3d.show_highlights(-1, [], {"from": m["from"], "to": m["to"]})
	board_3d.show_arrow(m["arrow_from"], m["arrow_to"], m["arrow_blue"])

	bar_rev_progress.value = float(review_step + 1) / float(moments.size()) * 100.0
	lbl_rev_badge.text = m["tag"]
	lbl_rev_badge.add_theme_color_override("font_color", m["color"])
	lbl_rev_text.text = m["coach_msg"]
	lbl_rev_notation.text = m["notation"]
	btn_rev_continue.text = "Finish" if review_step == moments.size() - 1 else "Continue"


func _advance_review_step() -> void:
	review_step += 1
	_display_review_moment()
