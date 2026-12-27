class_name TouchScrollContainer
extends ScrollContainer
## Drag-friendly vertical ScrollContainer for touch (Android / Mobile Web) and mouse.
## Distinguishes intentional taps from scroll drags so swiping over buttons scrolls smoothly
## with kinetic momentum and NEVER accidentally triggers button presses.

const DRAG_THRESHOLD := 12.0
const DECEL := 2600.0
const MAX_VELOCITY := 2800.0
const STOP_GLIDE_SPEED := 120.0
const FLICK_IDLE_MS := 95

var _tracking: bool = false
var _is_dragging: bool = false
var _using_touch: bool = false
var _touch_index: int = -1
var _press_pos: Vector2 = Vector2.ZERO
var _last_pos: Vector2 = Vector2.ZERO
var _scroll_float: float = 0.0
var _velocity: float = 0.0
var _last_drag_msec: int = 0
var _swallow_next_mouse_release: bool = false
var _was_gliding_on_press: bool = false


func _init() -> void:
	horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	# Disable Godot's built-in touch-drag deadzone trigger so TouchScrollContainer has sole control
	# (prevents double-scrolling on Android/Mobile Web while keeping taps intact).
	scroll_deadzone = 100000
	follow_focus = false


func _ready() -> void:
	_style_scrollbar()
	set_process(true)
	set_process_input(true)


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and not is_visible_in_tree():
		reset_drag_state()


func reset_scroll() -> void:
	reset_drag_state()
	scroll_vertical = 0
	_scroll_float = 0.0


func reset_drag_state() -> void:
	_tracking = false
	_is_dragging = false
	_using_touch = false
	_touch_index = -1
	_velocity = 0.0
	_swallow_next_mouse_release = false
	_was_gliding_on_press = false


func _style_scrollbar() -> void:
	var vbar := get_v_scroll_bar()
	if vbar == null:
		return
	vbar.custom_minimum_size = Vector2(8, 0)
	var track := StyleBoxFlat.new()
	track.bg_color = Color(0.08, 0.11, 0.18, 0.35)
	track.corner_radius_top_left = 4
	track.corner_radius_top_right = 4
	track.corner_radius_bottom_left = 4
	track.corner_radius_bottom_right = 4
	vbar.add_theme_stylebox_override("scroll", track)

	var grab := StyleBoxFlat.new()
	grab.bg_color = Color(0.55, 0.66, 0.82, 0.45)
	grab.corner_radius_top_left = 4
	grab.corner_radius_top_right = 4
	grab.corner_radius_bottom_left = 4
	grab.corner_radius_bottom_right = 4
	vbar.add_theme_stylebox_override("grabber", grab)

	var grab_hl := grab.duplicate() as StyleBoxFlat
	grab_hl.bg_color = Color(0.86, 0.72, 0.34, 0.75)
	vbar.add_theme_stylebox_override("grabber_highlight", grab_hl)
	vbar.add_theme_stylebox_override("grabber_pressed", grab_hl)


func _max_scroll_y() -> float:
	var vbar := get_v_scroll_bar()
	if vbar == null:
		return 0.0
	return maxf(0.0, vbar.max_value - vbar.page)


func _can_scroll_vertically() -> bool:
	return _max_scroll_y() > 1.0


func _is_over_vscrollbar(global_pos: Vector2) -> bool:
	var vbar := get_v_scroll_bar()
	if vbar != null and vbar.is_visible_in_tree():
		return vbar.get_global_rect().has_point(global_pos)
	return false


func _is_over_slider(node: Node, global_pos: Vector2) -> bool:
	if node is Slider:
		var sl := node as Slider
		if sl.is_visible_in_tree() and sl.get_global_rect().has_point(global_pos):
			return true
	for child in node.get_children():
		if _is_over_slider(child, global_pos):
			return true
	return false


func _control_blocks_point(ctrl: Control, global_pos: Vector2) -> bool:
	if not ctrl.visible or not ctrl.is_visible_in_tree():
		return false
	if ctrl.mouse_filter != Control.MOUSE_FILTER_IGNORE and ctrl.get_global_rect().has_point(global_pos):
		return true
	for child in ctrl.get_children():
		if child is Control and _control_blocks_point(child as Control, global_pos):
			return true
	return false


func _is_blocked_by_overlay_above(global_pos: Vector2) -> bool:
	var cur: Node = self
	while cur != null:
		var parent := cur.get_parent()
		if parent == null:
			break
		var my_idx := cur.get_index()
		var sib_count := parent.get_child_count()
		for i in range(my_idx + 1, sib_count):
			var sib := parent.get_child(i)
			if sib is Control and _control_blocks_point(sib as Control, global_pos):
				return true
		if parent is CanvasLayer or parent is Viewport:
			break
		cur = parent
	return false


func _can_start_drag_at(global_pos: Vector2) -> bool:
	if not is_visible_in_tree():
		return false
	if not _can_scroll_vertically():
		return false
	if not get_global_rect().has_point(global_pos):
		return false
	if _is_over_vscrollbar(global_pos):
		return false
	if _is_over_slider(self, global_pos):
		return false
	if _is_blocked_by_overlay_above(global_pos):
		return false
	return true


func _cancel_child_buttons(node: Node = self) -> void:
	if node is BaseButton:
		var b := node as BaseButton
		if not b.disabled and not b.toggle_mode:
			b.disabled = true
			b.disabled = false
		if b.has_focus():
			b.release_focus()
	for child in node.get_children():
		_cancel_child_buttons(child)


func _apply_drag_delta(delta_y: float, update_velocity: bool = true) -> void:
	var max_y := _max_scroll_y()
	if max_y <= 0.0:
		_velocity = 0.0
		return
	var prev_f := _scroll_float
	_scroll_float = clampf(_scroll_float - delta_y, 0.0, max_y)
	scroll_vertical = int(round(_scroll_float))

	var now := Time.get_ticks_msec()
	if not update_velocity:
		_last_drag_msec = now
		_velocity = 0.0
		return
	var dt := maxf(0.004, float(now - _last_drag_msec) / 1000.0) if _last_drag_msec > 0 else 0.016
	_last_drag_msec = now

	var actual_dy := _scroll_float - prev_f
	if absf(actual_dy) < 0.01:
		_velocity = 0.0
	else:
		var inst_vel := clampf(actual_dy / dt, -MAX_VELOCITY, MAX_VELOCITY)
		_velocity = lerpf(_velocity, inst_vel, 0.45)


func _process(delta: float) -> void:
	if _tracking:
		return
	if absf(_velocity) <= 1.0:
		_velocity = 0.0
		_scroll_float = float(scroll_vertical)
		return
	var max_y := _max_scroll_y()
	if max_y <= 0.0:
		_velocity = 0.0
		return
	_scroll_float = clampf(_scroll_float + _velocity * delta, 0.0, max_y)
	scroll_vertical = int(round(_scroll_float))
	if _scroll_float <= 0.0 or _scroll_float >= max_y:
		_velocity = 0.0
		return
	var step := DECEL * delta
	if absf(_velocity) <= step:
		_velocity = 0.0
	else:
		_velocity -= signf(_velocity) * step


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return

	# 1. Touch press / release (Android & Mobile Web)
	if event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.pressed:
			if _tracking and not _using_touch:
				# Upgrade in case emulated MouseButton arrived before ScreenTouch
				_using_touch = true
				_touch_index = st.index
				return
			if not _tracking and _can_start_drag_at(st.position):
				_tracking = true
				_using_touch = true
				_touch_index = st.index
				_press_pos = st.position
				_last_pos = st.position
				_scroll_float = float(scroll_vertical)
				_last_drag_msec = Time.get_ticks_msec()
				if absf(_velocity) > STOP_GLIDE_SPEED:
					_velocity = 0.0
					_is_dragging = true
					_was_gliding_on_press = true
					_swallow_next_mouse_release = true
					_cancel_child_buttons()
					get_viewport().set_input_as_handled()
				else:
					_velocity = 0.0
					_is_dragging = false
					_was_gliding_on_press = false
		else:
			if _tracking and _using_touch and st.index == _touch_index:
				var was_drag := _is_dragging
				var was_glide_stop := _was_gliding_on_press
				if was_drag and (Time.get_ticks_msec() - _last_drag_msec > FLICK_IDLE_MS):
					_velocity = 0.0
				_tracking = false
				_is_dragging = false
				_using_touch = false
				_touch_index = -1
				_was_gliding_on_press = false
				if was_drag:
					_cancel_child_buttons()
					if was_glide_stop:
						# Press was consumed during glide-stop, so consume matching release too
						_swallow_next_mouse_release = true
						get_viewport().set_input_as_handled()
		return

	# 2. Touch drag (Android & Mobile Web)
	if event is InputEventScreenDrag:
		var sd := event as InputEventScreenDrag
		if _tracking and _using_touch and sd.index == _touch_index:
			var delta := sd.position - _last_pos
			var total := sd.position - _press_pos
			_last_pos = sd.position
			if not _is_dragging:
				if absf(total.y) >= DRAG_THRESHOLD and absf(total.y) >= absf(total.x) * 0.65:
					_is_dragging = true
					_cancel_child_buttons()
					_apply_drag_delta(total.y, false)
					get_viewport().set_input_as_handled()
			else:
				_apply_drag_delta(delta.y, true)
				get_viewport().set_input_as_handled()
		return

	# 3. Mouse button (real mouse drag OR emulated mouse from touch)
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index != MOUSE_BUTTON_LEFT:
			# Wheel up/down etc. pass untouched to ScrollContainer
			if mb.button_index == MOUSE_BUTTON_WHEEL_UP or mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
				_velocity = 0.0
			return

		var is_emulated := (mb.device == InputEvent.DEVICE_ID_EMULATION)
		if mb.pressed:
			if is_emulated and _tracking and _using_touch:
				if _was_gliding_on_press:
					get_viewport().set_input_as_handled()
				return
			if not _tracking and _can_start_drag_at(mb.position):
				_tracking = true
				_using_touch = false
				_press_pos = mb.position
				_last_pos = mb.position
				_scroll_float = float(scroll_vertical)
				_last_drag_msec = Time.get_ticks_msec()
				if absf(_velocity) > STOP_GLIDE_SPEED:
					_velocity = 0.0
					_is_dragging = true
					_was_gliding_on_press = true
					_swallow_next_mouse_release = true
					_cancel_child_buttons()
					get_viewport().set_input_as_handled()
				else:
					_velocity = 0.0
					_is_dragging = false
					_was_gliding_on_press = false
		else:
			if _swallow_next_mouse_release:
				_swallow_next_mouse_release = false
				if not _using_touch:
					_tracking = false
					_is_dragging = false
					_was_gliding_on_press = false
				_cancel_child_buttons()
				get_viewport().set_input_as_handled()
				return
			if _tracking and not _using_touch:
				var was_mouse_drag := _is_dragging
				if was_mouse_drag and (Time.get_ticks_msec() - _last_drag_msec > FLICK_IDLE_MS):
					_velocity = 0.0
				_tracking = false
				_is_dragging = false
				_was_gliding_on_press = false
				if was_mouse_drag:
					# Buttons are already cancelled; let release reach Viewport so gui.mouse_focus clears cleanly
					_cancel_child_buttons()
		return

	# 4. Mouse motion (real mouse drag OR emulated motion during touch drag)
	if event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		if mm.device == InputEvent.DEVICE_ID_EMULATION and _using_touch:
			if _is_dragging:
				get_viewport().set_input_as_handled()
			return
		if _tracking and not _using_touch:
			if (mm.button_mask & MOUSE_BUTTON_MASK_LEFT) == 0:
				_tracking = false
				_is_dragging = false
				return
			var delta := mm.position - _last_pos
			var total := mm.position - _press_pos
			_last_pos = mm.position
			if not _is_dragging:
				if absf(total.y) >= DRAG_THRESHOLD and absf(total.y) >= absf(total.x) * 0.65:
					_is_dragging = true
					_cancel_child_buttons()
					_apply_drag_delta(total.y, false)
					get_viewport().set_input_as_handled()
			else:
				_apply_drag_delta(delta.y, true)
				get_viewport().set_input_as_handled()
