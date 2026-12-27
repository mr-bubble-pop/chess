class_name Board3D
extends Node3D
## Hybrid 3D / Crisp 2D-Top-Down Chessboard (GNU GPLv3).
## Seamless studio backdrop, edge-to-edge mobile framing, and Classic / Playful / Sword animations.

signal square_clicked(idx: int)
signal animation_finished()

enum AnimStyle { CLASSIC, PLAYFUL, SWORD }
enum CamMode { TITLE, PLAY_3D, PLAY_2D }

const SQ_SIZE := 1.0
const FILES := "abcdefgh"
const TITLE_ELEV_DEG := 36.0
const TITLE_BOARD_CENTER := Vector3(0.0, 0.20, 0.0)
const TITLE_BOUNDS_PTS := [
	Vector3(-4.33, -0.33, -4.33),
	Vector3(4.33, -0.33, -4.33),
	Vector3(-4.33, -0.33, 4.33),
	Vector3(4.33, -0.33, 4.33),
	Vector3(-3.85, 1.35, -3.85),
	Vector3(3.85, 1.35, -3.85),
	Vector3(-3.85, 1.35, 3.85),
	Vector3(3.85, 1.35, 3.85),
]

var anim_style: int = AnimStyle.CLASSIC
var cam_mode: int = CamMode.TITLE
var is_portrait: bool = false
var is_flipped: bool = false

var factory: PieceMeshFactory
var camera: Camera3D
var pieces_root: Node3D
var highlights_root: Node3D
var fx_root: Node3D
var arrow_root: Node3D
var badges_root: Node3D

var piece_nodes: Dictionary = {}
var square_meshes: Array = []
var file_labels: Array[Label3D] = []
var rank_labels: Array[Label3D] = []
var check_ring: MeshInstance3D

var is_animating: bool = false
var _anim_seq: int = 0
var _active_tweens: Array[Tween] = []
var _title_orbit_angle: float = 0.42
var _title_cam_dist: float = 20.0
var _title_cx_off: float = 0.0
var _title_cy_off: float = 0.0
var _title_transition_t: float = 0.0
var _current_cam_look: Vector3 = Vector3.ZERO
var _shake_time: float = 0.0
var _shake_strength: float = 0.0
var _target_cam_pos: Vector3 = Vector3(-2.1, 13.4, 10.6)
var _target_cam_look: Vector3 = Vector3(-2.1, 0.0, 0.25)
## Normalized safe viewport rect [x_min, y_min, x_max, y_max] where the board must sit (0 overlap!)
var _safe_rect: Rect2 = Rect2(0.24, 0.03, 0.74, 0.94)

var _mat_hl_select: StandardMaterial3D
var _mat_hl_legal: StandardMaterial3D
var _mat_hl_capture: StandardMaterial3D
var _mat_hl_last: StandardMaterial3D
var _mat_hl_check: StandardMaterial3D
var _mat_arrow_green: StandardMaterial3D
var _mat_arrow_blue: StandardMaterial3D

var _mesh_hl_dot: CylinderMesh
var _mesh_hl_ring: TorusMesh
var _mesh_hl_tile_last: PlaneMesh
var _mesh_hl_tile_sel: PlaneMesh
var _mesh_arrow_head: PrismMesh
var _mesh_fx_cube: BoxMesh
var _mesh_fx_shard: PrismMesh
var _mesh_fx_slash: TorusMesh
var _mesh_fx_burst: CylinderMesh


func _ready() -> void:
	factory = PieceMeshFactory.new()
	_init_materials()
	_init_cached_meshes()
	_setup_environment_and_lights()
	_setup_camera()
	_build_board()

	pieces_root = Node3D.new()
	pieces_root.name = "PiecesRoot"
	add_child(pieces_root)

	highlights_root = Node3D.new()
	highlights_root.name = "HighlightsRoot"
	add_child(highlights_root)

	fx_root = Node3D.new()
	fx_root.name = "FXRoot"
	add_child(fx_root)

	arrow_root = Node3D.new()
	arrow_root.name = "ArrowRoot"
	add_child(arrow_root)

	badges_root = Node3D.new()
	badges_root.name = "BadgesRoot"
	add_child(badges_root)


func _init_materials() -> void:
	_mat_hl_select = _make_glow_mat(Color(0.98, 0.80, 0.22, 0.52), Color(0.98, 0.78, 0.18), 0.9)
	_mat_hl_legal = _make_glow_mat(Color(0.16, 0.82, 0.62, 0.82), Color(0.16, 0.82, 0.62), 0.95)
	_mat_hl_capture = _make_glow_mat(Color(0.96, 0.30, 0.26, 0.86), Color(0.96, 0.28, 0.22), 1.15)
	_mat_hl_last = _make_glow_mat(Color(0.98, 0.84, 0.24, 0.36), Color(0.98, 0.84, 0.24), 0.5)
	_mat_hl_check = _make_glow_mat(Color(0.98, 0.18, 0.20, 0.88), Color(1.0, 0.15, 0.15), 1.8)
	_mat_arrow_green = _make_glow_mat(Color(0.16, 0.86, 0.56, 0.92), Color(0.16, 0.86, 0.56), 1.2)
	_mat_arrow_blue = _make_glow_mat(Color(0.28, 0.68, 1.0, 0.92), Color(0.28, 0.68, 1.0), 1.2)


func _init_cached_meshes() -> void:
	_mesh_hl_dot = CylinderMesh.new()
	_mesh_hl_dot.top_radius = 0.19
	_mesh_hl_dot.bottom_radius = 0.19
	_mesh_hl_dot.height = 0.015

	_mesh_hl_ring = TorusMesh.new()
	_mesh_hl_ring.inner_radius = 0.44 * 0.78
	_mesh_hl_ring.outer_radius = 0.44

	_mesh_hl_tile_last = PlaneMesh.new()
	_mesh_hl_tile_last.size = Vector2(0.94, 0.94)

	_mesh_hl_tile_sel = PlaneMesh.new()
	_mesh_hl_tile_sel.size = Vector2(0.96, 0.96)

	_mesh_arrow_head = PrismMesh.new()
	_mesh_arrow_head.size = Vector3(0.42, 0.42, 0.05)

	_mesh_fx_cube = BoxMesh.new()
	_mesh_fx_cube.size = Vector3.ONE

	_mesh_fx_shard = PrismMesh.new()
	_mesh_fx_shard.size = Vector3(1.0, 1.4, 0.7)

	_mesh_fx_slash = TorusMesh.new()
	_mesh_fx_slash.inner_radius = 0.42
	_mesh_fx_slash.outer_radius = 0.62

	_mesh_fx_burst = CylinderMesh.new()
	_mesh_fx_burst.top_radius = 0.42
	_mesh_fx_burst.bottom_radius = 0.42
	_mesh_fx_burst.height = 2.6


func _make_glow_mat(albedo: Color, emis: Color, energy: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = albedo
	m.emission_enabled = true
	m.emission = emis
	m.emission_energy_multiplier = energy
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return m


func _setup_environment_and_lights() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.065, 0.08, 0.13)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.55, 0.58, 0.66)
	env.ambient_light_energy = 1.08

	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	var key := DirectionalLight3D.new()
	key.light_color = Color(1.0, 0.97, 0.92)
	key.light_energy = 1.05
	key.shadow_enabled = false
	key.rotation_degrees = Vector3(-58.0, 28.0, 0.0)
	add_child(key)

	var rim := DirectionalLight3D.new()
	rim.light_color = Color(0.68, 0.82, 1.0)
	rim.light_energy = 0.55
	rim.shadow_enabled = false
	rim.rotation_degrees = Vector3(-34.0, -148.0, 0.0)
	add_child(rim)


func _setup_camera() -> void:
	camera = Camera3D.new()
	camera.fov = 34.0
	camera.near = 0.2
	camera.far = 90.0
	camera.position = Vector3(-2.1, 13.4, 10.6)
	add_child(camera)
	camera.look_at(Vector3(-2.1, 0.0, 0.25), Vector3.UP)
	get_viewport().size_changed.connect(_update_camera_framing)
	_update_camera_framing()


func _make_square_texture(base_col: Color, grain_col: Color, line_col: Color, seed_offset: int) -> ImageTexture:
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	for y in range(64):
		for x in range(64):
			var wave := sin(float(y + seed_offset) * 0.36 + sin(float(x) * 0.14) * 1.2) * 0.5 + 0.5
			var col := base_col.lerp(grain_col, wave * 0.22)
			if x == 0 or y == 0 or x == 63 or y == 63:
				col = line_col
			img.set_pixel(x, y, col)
	return ImageTexture.create_from_image(img)


## Seamless studio backdrop — NO giant tabletop cylinder oval!
func _build_board() -> void:
	var plinth := MeshInstance3D.new()
	var pm := BoxMesh.new()
	pm.size = Vector3(8.66, 0.30, 8.66)
	plinth.mesh = pm
	plinth.position = Vector3(0.0, -0.175, 0.0)
	var pmat := StandardMaterial3D.new()
	pmat.albedo_color = Color(0.16, 0.11, 0.085)
	pmat.roughness = 0.65
	plinth.material_override = pmat
	add_child(plinth)

	var border_edges := [
		[Vector3(0.0, -0.005, -4.04), Vector3(8.16, 0.03, 0.08)],
		[Vector3(0.0, -0.005, 4.04), Vector3(8.16, 0.03, 0.08)],
		[Vector3(-4.04, -0.005, 0.0), Vector3(0.08, 0.03, 8.16)],
		[Vector3(4.04, -0.005, 0.0), Vector3(0.08, 0.03, 8.16)]
	]
	for edge in border_edges:
		var strip := MeshInstance3D.new()
		var sm := BoxMesh.new()
		sm.size = edge[1]
		strip.mesh = sm
		strip.position = edge[0]
		strip.material_override = factory.mat_gold
		add_child(strip)

	var line_col := Color(0.18, 0.13, 0.09)
	var mat_light := StandardMaterial3D.new()
	mat_light.albedo_texture = _make_square_texture(Color(0.93, 0.87, 0.75), Color(0.87, 0.80, 0.67), line_col, 3)
	mat_light.roughness = 0.72

	var mat_dark := StandardMaterial3D.new()
	mat_dark.albedo_texture = _make_square_texture(Color(0.37, 0.52, 0.37), Color(0.32, 0.46, 0.32), line_col, 19)
	mat_dark.roughness = 0.72

	var shared_sq_mesh := BoxMesh.new()
	shared_sq_mesh.size = Vector3(1.0, 0.08, 1.0)
	square_meshes.resize(64)
	for i in range(64):
		var r := int(i / 8)
		var c := i % 8
		var is_light := (r + c) % 2 == 0
		var sq := MeshInstance3D.new()
		sq.mesh = shared_sq_mesh
		sq.material_override = mat_light if is_light else mat_dark
		sq.position = idx_to_world(i) + Vector3(0.0, -0.04, 0.0)
		add_child(sq)
		square_meshes[i] = sq

	for idx in range(8):
		var lbl_f := Label3D.new()
		lbl_f.text = FILES.substr(idx, 1).to_upper()
		lbl_f.font_size = 40
		lbl_f.pixel_size = 0.0046
		lbl_f.modulate = Color(0.90, 0.78, 0.48)
		lbl_f.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
		lbl_f.position = Vector3((float(idx) - 3.5) * SQ_SIZE, 0.015, 4.19)
		add_child(lbl_f)
		file_labels.append(lbl_f)

		var lbl_r := Label3D.new()
		lbl_r.text = str(8 - idx)
		lbl_r.font_size = 40
		lbl_r.pixel_size = 0.0046
		lbl_r.modulate = Color(0.90, 0.78, 0.48)
		lbl_r.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
		lbl_r.position = Vector3(-4.19, 0.015, (float(idx) - 3.5) * SQ_SIZE)
		add_child(lbl_r)
		rank_labels.append(lbl_r)

	check_ring = MeshInstance3D.new()
	var cr := TorusMesh.new()
	cr.inner_radius = 0.39
	cr.outer_radius = 0.48
	check_ring.mesh = cr
	check_ring.material_override = _mat_hl_check
	check_ring.visible = false
	add_child(check_ring)


static func idx_to_world(idx: int) -> Vector3:
	var r := int(idx / 8)
	var c := idx % 8
	return Vector3((float(c) - 3.5) * SQ_SIZE, 0.0, (float(r) - 3.5) * SQ_SIZE)


func set_cam_mode(mode: int) -> void:
	var prev_mode := cam_mode
	cam_mode = mode
	if mode == CamMode.TITLE and prev_mode != CamMode.TITLE:
		_title_transition_t = 0.65
	_update_camera_framing()
	_refresh_all_piece_visuals()


func set_anim_style(style: int) -> void:
	anim_style = style
	_refresh_all_piece_visuals()


func set_flipped(flipped: bool) -> void:
	is_flipped = flipped
	for idx in range(file_labels.size()):
		file_labels[idx].position = Vector3((float(idx) - 3.5) * SQ_SIZE, 0.015, -4.19 if is_flipped else 4.19)
		file_labels[idx].rotation_degrees = Vector3(-90.0, 180.0 if is_flipped else 0.0, 0.0)
	for idx in range(rank_labels.size()):
		rank_labels[idx].position = Vector3(4.19 if is_flipped else -4.19, 0.015, (float(idx) - 3.5) * SQ_SIZE)
		rank_labels[idx].rotation_degrees = Vector3(-90.0, 180.0 if is_flipped else 0.0, 0.0)
	_update_camera_framing()
	_refresh_all_piece_visuals()


func _refresh_all_piece_visuals() -> void:
	var use_2d := (cam_mode == CamMode.PLAY_2D)
	for sq in piece_nodes:
		var node: Node3D = piece_nodes[sq]
		if not is_instance_valid(node):
			continue
		var body := node.get_node_or_null("Body")
		var spr := node.get_node_or_null("Sprite2DView")
		if body != null:
			body.visible = not use_2d
			var battle_rig := body.get_node_or_null("BattleRig")
			if battle_rig != null:
				battle_rig.visible = (not use_2d and anim_style == AnimStyle.SWORD and node.get_meta("piece_type") == "n")
			if not is_animating:
				var playful_rig := body.get_node_or_null("PlayfulRig")
				if playful_rig != null:
					playful_rig.visible = false
		if spr != null:
			spr.visible = use_2d
			spr.rotation.y = PI if is_flipped else 0.0


func set_safe_rect(norm_rect: Rect2) -> void:
	_safe_rect = norm_rect
	_update_camera_framing()


## Exact mathematical camera fit: guarantees ALL 8 files (A-H) and ALL 8 ranks (1-8)
## sit 100% inside _safe_rect with ZERO clipping and ZERO overlap at ANY window aspect ratio!
func _update_camera_framing() -> void:
	if camera == null:
		return
	var vp := get_viewport().get_visible_rect().size
	if vp.x <= 1.0 or vp.y <= 1.0:
		return
	var aspect := vp.x / vp.y
	is_portrait = (aspect < 1.38)

	camera.keep_aspect = Camera3D.KEEP_HEIGHT
	var fov_v := 34.0
	camera.fov = fov_v
	var tan_v := tan(deg_to_rad(fov_v * 0.5))
	var tan_h := tan_v * aspect

	var w_frac := maxf(0.25, _safe_rect.size.x)
	var h_frac := maxf(0.25, _safe_rect.size.y)
	var cx_off := (_safe_rect.position.x + _safe_rect.size.x * 0.5) - 0.5
	var cy_off := (_safe_rect.position.y + _safe_rect.size.y * 0.5) - 0.5

	# Edge-to-edge tight fit on narrow phones (aspect < 0.75) so the 8x8 board is HUGE!
	var is_phone := (aspect < 0.75)
	var board_w := 8.72 if is_phone else 9.35
	var board_h := (8.78 if is_phone else 9.45) if cam_mode == CamMode.PLAY_2D else (9.25 if is_phone else 9.95)
	var fill_pad := 0.99 if is_phone else 0.95

	var dist_w := (board_w * 0.5) / (tan_h * w_frac * fill_pad)
	var dist_h := (board_h * 0.5) / (tan_v * h_frac * fill_pad)
	var dist := maxf(dist_w, dist_h)

	var world_w := 2.0 * dist * tan_h
	var world_h := 2.0 * dist * tan_v
	# Flip X/Z screen-shift signs when viewing from Black's side (-Z looking toward +Z)!
	var side_sign := -1.0 if is_flipped else 1.0
	var look_x := -cx_off * world_w * side_sign
	var look_z := -cy_off * world_h * side_sign

	if cam_mode == CamMode.TITLE:
		var elev := deg_to_rad(TITLE_ELEV_DEG)
		var safe_cx := _safe_rect.position.x + _safe_rect.size.x * 0.5
		var safe_cy := _safe_rect.position.y + _safe_rect.size.y * 0.5
		_title_cx_off = safe_cx - 0.5
		_title_cy_off = safe_cy - 0.5
		_title_cam_dist = _compute_title_distance(tan_v, tan_h, elev, _title_cx_off, _title_cy_off)
		# Balance perspective foreshortening so the visual bounding box is centered in _safe_rect.
		var bounds := _compute_title_screen_bounds(tan_v, tan_h, elev, _title_cam_dist, _title_cx_off, _title_cy_off)
		_title_cx_off += safe_cx - (bounds.position.x + bounds.size.x * 0.5)
		_title_cy_off += safe_cy - (bounds.position.y + bounds.size.y * 0.5)
		_title_cam_dist = _compute_title_distance(tan_v, tan_h, elev, _title_cx_off, _title_cy_off)
		var pose := _compute_title_pose(_title_orbit_angle)
		_target_cam_pos = pose[0]
		_target_cam_look = pose[1]
		if _title_transition_t <= 0.0:
			camera.position = _target_cam_pos
			_current_cam_look = _target_cam_look
			camera.look_at(_current_cam_look, Vector3.UP)
	elif cam_mode == CamMode.PLAY_2D:
		_target_cam_look = Vector3(look_x, 0.0, look_z)
		_target_cam_pos = Vector3(look_x, dist, look_z)
	elif cam_mode == CamMode.PLAY_3D:
		var elev_rad := deg_to_rad(58.0)
		var cam_y := dist * sin(elev_rad)
		var cam_z_off := dist * cos(elev_rad)
		_target_cam_look = Vector3(look_x, 0.0, look_z + 0.25 * side_sign)
		_target_cam_pos = Vector3(look_x, cam_y, look_z + (0.25 + cam_z_off) * side_sign)


func _compute_title_distance(tan_v: float, tan_h: float, elev: float, cx_off: float, cy_off: float) -> float:
	var safe_left := _safe_rect.position.x
	var safe_right := _safe_rect.end.x
	var safe_top := _safe_rect.position.y
	var safe_bottom := _safe_rect.end.y
	var fill_pad := 0.96 if is_portrait else 0.94
	var half_w := maxf(0.12, (safe_right - safe_left) * 0.5 * fill_pad)
	var half_h := maxf(0.12, (safe_bottom - safe_top) * 0.5 * fill_pad)
	var target_cx := (safe_left + safe_right) * 0.5
	var target_cy := (safe_top + safe_bottom) * 0.5
	var min_u := target_cx - half_w
	var max_u := target_cx + half_w
	var min_v := target_cy - half_h
	var max_v := target_cy + half_h
	var cos_e := cos(elev)
	var sin_e := sin(elev)
	var dist := 10.5

	# Sample across a full 90-degree symmetry period so the rotating square board
	# fits cleanly inside _safe_rect at every orbit angle with constant distance.
	for step in range(8):
		var ang := float(step) * (PI * 0.5 / 8.0)
		var cos_a := cos(ang)
		var sin_a := sin(ang)
		var fwd := Vector3(-sin_a * cos_e, -sin_e, -cos_a * cos_e)
		var right := Vector3(cos_a, 0.0, -sin_a)
		var cam_up := Vector3(-sin_a * sin_e, cos_e, -cos_a * sin_e)
		for pt in TITLE_BOUNDS_PTS:
			var rel: Vector3 = pt - TITLE_BOARD_CENTER
			var px := rel.dot(right)
			var py := rel.dot(cam_up)
			var pz := -rel.dot(fwd)
			# Exact constraint for u = 0.5 + (px + 2*cx_off*D*tan_h) / (2*(D - pz)*tan_h) in [min_u, max_u]
			var du_hi := max_u - 0.5 - cx_off
			var du_lo := 0.5 + cx_off - min_u
			if du_hi > 0.01:
				var num_hi := px + 2.0 * (max_u - 0.5) * pz * tan_h
				if num_hi > 0.0:
					dist = maxf(dist, num_hi / (2.0 * du_hi * tan_h))
			if du_lo > 0.01:
				var num_lo := -px - 2.0 * (min_u - 0.5) * pz * tan_h
				if num_lo > 0.0:
					dist = maxf(dist, num_lo / (2.0 * du_lo * tan_h))
			# Exact constraint for v = 0.5 - (py - 2*cy_off*D*tan_v) / (2*(D - pz)*tan_v) in [min_v, max_v]
			var dv_hi := max_v - 0.5 - cy_off
			var dv_lo := 0.5 + cy_off - min_v
			if dv_hi > 0.01:
				var vnum_hi := -py + 2.0 * (max_v - 0.5) * pz * tan_v
				if vnum_hi > 0.0:
					dist = maxf(dist, vnum_hi / (2.0 * dv_hi * tan_v))
			if dv_lo > 0.01:
				var vnum_lo := py - 2.0 * (min_v - 0.5) * pz * tan_v
				if vnum_lo > 0.0:
					dist = maxf(dist, vnum_lo / (2.0 * dv_lo * tan_v))
	return dist


func _compute_title_screen_bounds(tan_v: float, tan_h: float, elev: float, dist: float, cx_off: float, cy_off: float) -> Rect2:
	var cos_e := cos(elev)
	var sin_e := sin(elev)
	var u_min := 1e9
	var u_max := -1e9
	var v_min := 1e9
	var v_max := -1e9
	for step in range(8):
		var ang := float(step) * (PI * 0.5 / 8.0)
		var cos_a := cos(ang)
		var sin_a := sin(ang)
		var fwd := Vector3(-sin_a * cos_e, -sin_e, -cos_a * cos_e)
		var right := Vector3(cos_a, 0.0, -sin_a)
		var cam_up := Vector3(-sin_a * sin_e, cos_e, -cos_a * sin_e)
		for pt in TITLE_BOUNDS_PTS:
			var rel: Vector3 = pt - TITLE_BOARD_CENTER
			var px := rel.dot(right)
			var py := rel.dot(cam_up)
			var pz := -rel.dot(fwd)
			var z_cam := maxf(0.1, dist - pz)
			var u := 0.5 + (px + 2.0 * cx_off * dist * tan_h) / (2.0 * z_cam * tan_h)
			var v := 0.5 - (py - 2.0 * cy_off * dist * tan_v) / (2.0 * z_cam * tan_v)
			u_min = minf(u_min, u)
			u_max = maxf(u_max, u)
			v_min = minf(v_min, v)
			v_max = maxf(v_max, v)
	return Rect2(u_min, v_min, u_max - u_min, v_max - v_min)


func _compute_title_pose(angle: float) -> Array:
	var vp := get_viewport().get_visible_rect().size
	var aspect := vp.x / maxf(1.0, vp.y)
	var tan_v := tan(deg_to_rad(camera.fov * 0.5))
	var tan_h := tan_v * aspect
	var elev := deg_to_rad(TITLE_ELEV_DEG)
	var cos_a := cos(angle)
	var sin_a := sin(angle)
	var cos_e := cos(elev)
	var sin_e := sin(elev)

	var fwd := Vector3(-sin_a * cos_e, -sin_e, -cos_a * cos_e)
	var right := Vector3(cos_a, 0.0, -sin_a)
	var cam_up := Vector3(-sin_a * sin_e, cos_e, -cos_a * sin_e)

	var world_w := 2.0 * _title_cam_dist * tan_h
	var world_h := 2.0 * _title_cam_dist * tan_v
	var shift := -right * (_title_cx_off * world_w) + cam_up * (_title_cy_off * world_h)

	var look_target := TITLE_BOARD_CENTER + shift
	var cam_pos := look_target - fwd * _title_cam_dist
	return [cam_pos, look_target]


func _process(delta: float) -> void:
	if cam_mode == CamMode.TITLE:
		_title_orbit_angle += delta * 0.14
		var pose := _compute_title_pose(_title_orbit_angle)
		_target_cam_pos = pose[0]
		_target_cam_look = pose[1]
		if _title_transition_t > 0.0:
			_title_transition_t = maxf(0.0, _title_transition_t - delta)
			var w := 1.0 - exp(-6.5 * delta)
			camera.position = camera.position.lerp(_target_cam_pos, w)
			_current_cam_look = _current_cam_look.lerp(_target_cam_look, w)
		else:
			camera.position = _target_cam_pos
			_current_cam_look = _target_cam_look
		camera.look_at(_current_cam_look, Vector3.UP)
	else:
		var target := _target_cam_pos
		if _shake_time > 0.0:
			_shake_time -= delta
			target += Vector3(
				randf_range(-_shake_strength, _shake_strength),
				randf_range(-_shake_strength, _shake_strength),
				0.0
			)
		var smooth_w := 1.0 - exp(-6.5 * delta)
		camera.position = camera.position.lerp(target, smooth_w)
		_current_cam_look = _target_cam_look
		var cam_up := Vector3(0.0, 0.0, 1.0 if is_flipped else -1.0) if cam_mode == CamMode.PLAY_2D else Vector3.UP
		var look_dir := (_target_cam_look - camera.position)
		if look_dir.length_squared() > 0.0001:
			if absf(look_dir.normalized().dot(cam_up)) > 0.999:
				cam_up = Vector3.FORWARD if cam_up == Vector3.UP else Vector3.UP
			camera.look_at(_target_cam_look, cam_up)


func _unhandled_input(event: InputEvent) -> void:
	if cam_mode == CamMode.TITLE or is_animating:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var idx := _raycast_square(event.position)
		if idx != -1:
			square_clicked.emit(idx)


func _raycast_square(screen_pos: Vector2) -> int:
	var origin := camera.project_ray_origin(screen_pos)
	var dir := camera.project_ray_normal(screen_pos)
	if absf(dir.y) < 0.0001:
		return -1
	var t := -origin.y / dir.y
	if t <= 0.0:
		return -1
	var hit := origin + dir * t
	var c := int(floor(hit.x / SQ_SIZE + 4.0))
	var r := int(floor(hit.z / SQ_SIZE + 4.0))
	if r < 0 or r >= 8 or c < 0 or c >= 8:
		return -1
	return r * 8 + c


func _new_anim_tween() -> Tween:
	var alive: Array[Tween] = []
	for t in _active_tweens:
		if is_instance_valid(t) and t.is_running():
			alive.append(t)
	_active_tweens = alive
	var tw := create_tween()
	_active_tweens.append(tw)
	return tw


func cancel_animations() -> void:
	_anim_seq += 1
	for t in _active_tweens:
		if is_instance_valid(t):
			t.kill()
	_active_tweens.clear()
	is_animating = false
	for sq in piece_nodes:
		var node: Node3D = piece_nodes[sq]
		if not is_instance_valid(node):
			continue
		node.position = idx_to_world(int(sq))
		node.scale = Vector3.ONE
		var body := node.get_node_or_null("Body") as Node3D
		if body != null:
			body.position = Vector3.ZERO
			body.rotation = Vector3(0.0, PI if String(node.get_meta("piece_color", "w")) == "b" else 0.0, 0.0)
			body.scale = Vector3.ONE
			var playful_rig := body.get_node_or_null("PlayfulRig")
			if playful_rig != null:
				playful_rig.visible = false
	_refresh_all_piece_visuals()


func sync_from_engine(engine: ChessEngine) -> void:
	cancel_animations()
	for child in pieces_root.get_children():
		child.queue_free()
	piece_nodes.clear()

	for i in range(64):
		var p = engine.board[i]
		if p != null:
			var node := factory.create_piece_node(p["type"], p["color"])
			node.position = idx_to_world(i)
			pieces_root.add_child(node)
			piece_nodes[i] = node

	_refresh_all_piece_visuals()
	_update_check_ring(engine)


func _update_check_ring(engine: ChessEngine) -> void:
	if check_ring == null:
		return
	if engine.in_check():
		var k := engine.find_king(engine.turn)
		if k != -1:
			check_ring.position = idx_to_world(k) + Vector3(0.0, 0.03, 0.0)
			check_ring.visible = true
			return
	check_ring.visible = false


func clear_highlights() -> void:
	for child in highlights_root.get_children():
		child.queue_free()


func show_highlights(selected: int, legal_moves: Array, last_move: Dictionary = {}) -> void:
	clear_highlights()

	if not last_move.is_empty():
		_add_tile_highlight(last_move["from"], _mat_hl_last, 0.94, false)
		_add_tile_highlight(last_move["to"], _mat_hl_last, 0.94, false)

	if selected != -1:
		_add_tile_highlight(selected, _mat_hl_select, 0.96, false)

	var seen_to: Dictionary = {}
	for m in legal_moves:
		var to_sq: int = m["to"]
		if seen_to.has(to_sq):
			continue
		seen_to[to_sq] = true
		var is_cap: bool = (m["capture"] != null)
		_add_tile_highlight(to_sq, _mat_hl_capture if is_cap else _mat_hl_legal, 0.44 if is_cap else 0.19, true)


func _add_tile_highlight(idx: int, mat: Material, size_val: float, is_ring: bool) -> void:
	var mi := MeshInstance3D.new()
	if is_ring:
		if size_val < 0.25:
			mi.mesh = _mesh_hl_dot
			mi.position = idx_to_world(idx) + Vector3(0.0, 0.015, 0.0)
		else:
			mi.mesh = _mesh_hl_ring
			mi.position = idx_to_world(idx) + Vector3(0.0, 0.02, 0.0)
	else:
		mi.mesh = _mesh_hl_tile_sel if size_val >= 0.95 else _mesh_hl_tile_last
		mi.position = idx_to_world(idx) + Vector3(0.0, 0.012, 0.0)
	mi.material_override = mat
	highlights_root.add_child(mi)


func clear_arrows() -> void:
	for child in arrow_root.get_children():
		child.queue_free()


func clear_badges() -> void:
	if badges_root == null:
		return
	for child in badges_root.get_children():
		badges_root.remove_child(child)
		child.queue_free()


func _badge_color(qual: float) -> Color:
	if qual >= 0.85:
		return Color(0.24, 0.94, 0.64) # Bright emerald: top move
	elif qual >= 0.55:
		return Color(0.98, 0.82, 0.30) # Warm gold: solid alternative
	return Color(0.76, 0.82, 0.90) # Soft slate: lower-priority move


func _spawn_pct_badge(sq_idx: int, pct: int, qual: float, is_on_piece: bool) -> void:
	var lbl := Label3D.new()
	lbl.text = "%d%%" % pct
	lbl.font_size = 54 if is_on_piece else 50
	lbl.outline_size = 26
	lbl.pixel_size = 0.0052
	lbl.modulate = _badge_color(qual)
	lbl.outline_modulate = Color(0.04, 0.06, 0.11, 1.0)
	lbl.no_depth_test = true
	lbl.outline_render_priority = 11
	lbl.render_priority = 12

	var pos := idx_to_world(sq_idx)
	if cam_mode == CamMode.PLAY_2D:
		lbl.rotation_degrees = Vector3(-90.0, 180.0 if is_flipped else 0.0, 0.0)
		var z_off := (-0.24 if is_flipped else 0.24) if is_on_piece else 0.0
		lbl.position = pos + Vector3(0.0, 0.26, z_off)
	else:
		lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lbl.position = pos + Vector3(0.0, 1.32 if is_on_piece else 0.26, 0.0)
	badges_root.add_child(lbl)


## Displays each movable piece's top move probability % right on that piece!
func show_piece_badges(piece_pct: Dictionary, piece_qual: Dictionary) -> void:
	clear_badges()
	for sq in piece_pct:
		_spawn_pct_badge(int(sq), int(piece_pct[sq]), float(piece_qual.get(sq, 0.5)), true)


## Displays each legal destination square's move probability % when a piece is selected!
func show_destination_badges(selected_sq: int, legal_moves: Array, move_pct: Dictionary, move_qual: Dictionary) -> void:
	clear_badges()
	var seen_to: Dictionary = {}
	for m in legal_moves:
		var to_sq: int = m["to"]
		if seen_to.has(to_sq):
			continue
		seen_to[to_sq] = true
		var key := "%d_%d" % [selected_sq, to_sq]
		if move_pct.has(key):
			_spawn_pct_badge(to_sq, int(move_pct[key]), float(move_qual.get(key, 0.5)), false)


func show_arrow(from_idx: int, to_idx: int, is_blue: bool = false) -> void:
	clear_arrows()
	if from_idx < 0 or to_idx < 0 or from_idx == to_idx:
		return
	var start := idx_to_world(from_idx) + Vector3(0.0, 0.20, 0.0)
	var finish := idx_to_world(to_idx) + Vector3(0.0, 0.20, 0.0)
	var dist := start.distance_to(finish)
	var mat := _mat_arrow_blue if is_blue else _mat_arrow_green

	var holder := Node3D.new()
	arrow_root.add_child(holder)
	holder.global_position = start
	holder.look_at(finish, Vector3.UP)

	var shaft_len := maxf(0.18, dist - 0.44)
	var shaft := MeshInstance3D.new()
	var sm := BoxMesh.new()
	sm.size = Vector3(0.15, 0.04, shaft_len)
	shaft.mesh = sm
	shaft.material_override = mat
	shaft.position = Vector3(0.0, 0.0, -shaft_len * 0.5)
	holder.add_child(shaft)

	var head := MeshInstance3D.new()
	head.mesh = _mesh_arrow_head
	head.material_override = mat
	head.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	head.position = Vector3(0.0, 0.0, -(shaft_len + 0.16))
	holder.add_child(head)


func animate_move(rec: Dictionary, engine_after: ChessEngine) -> void:
	_anim_seq += 1
	var my_seq := _anim_seq
	is_animating = true
	clear_arrows()
	var from_idx: int = rec["from"]
	var to_idx: int = rec["to"]
	var attacker: Node3D = piece_nodes.get(from_idx, null)
	if attacker == null or not is_instance_valid(attacker):
		sync_from_engine(engine_after)
		is_animating = false
		animation_finished.emit()
		return

	var start_pos := idx_to_world(from_idx)
	var end_pos := idx_to_world(to_idx)
	var is_capture: bool = (rec.get("capture", null) != null)

	var victim_sq := to_idx
	if rec.get("en_passant", false):
		victim_sq = to_idx + 8 if rec["piece"]["color"] == "w" else to_idx - 8
	var victim: Node3D = piece_nodes.get(victim_sq, null) if is_capture else null

	var body: Node3D = attacker.get_node("Body")
	var orig_yaw := body.rotation.y
	var move_dir := end_pos - start_pos
	var face_yaw := atan2(-move_dir.x, -move_dir.z)

	# In 2D Top-Down view, always use clean crisp glide (walking legs/swords are for 3D view!)
	if cam_mode == CamMode.PLAY_2D or anim_style == AnimStyle.CLASSIC:
		var tw := _new_anim_tween()
		tw.tween_property(attacker, "position", end_pos, 0.20).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		if victim != null and is_instance_valid(victim):
			tw.parallel().tween_property(victim, "scale", Vector3.ZERO, 0.15)
		await tw.finished
		if my_seq != _anim_seq or not is_instance_valid(attacker) or not is_instance_valid(body):
			return
		if victim != null and is_instance_valid(victim):
			victim.queue_free()
			piece_nodes.erase(victim_sq)
	elif anim_style == AnimStyle.PLAYFUL:
		await _animate_playful_move(my_seq, attacker, body, victim, victim_sq, start_pos, end_pos, face_yaw, orig_yaw, is_capture)
	else:
		await _animate_sword_move(my_seq, attacker, body, victim, victim_sq, start_pos, end_pos, face_yaw, orig_yaw, is_capture)

	if my_seq != _anim_seq or not is_instance_valid(attacker) or not is_instance_valid(body):
		return

	piece_nodes.erase(from_idx)
	piece_nodes[to_idx] = attacker
	attacker.position = end_pos
	body.position = Vector3.ZERO
	body.rotation = Vector3(0.0, orig_yaw, 0.0)
	body.scale = Vector3.ONE

	var castle: String = rec.get("castle", "")
	if castle != "":
		var r_from := 63 if castle == "K" else (56 if castle == "Q" else (7 if castle == "k" else 0))
		var r_to := 61 if castle == "K" else (59 if castle == "Q" else (5 if castle == "k" else 3))
		var rook: Node3D = piece_nodes.get(r_from, null)
		if rook != null and is_instance_valid(rook):
			piece_nodes.erase(r_from)
			piece_nodes[r_to] = rook
			var rtw := _new_anim_tween()
			rtw.tween_property(rook, "position", idx_to_world(r_to), 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			await rtw.finished
			if my_seq != _anim_seq:
				return

	if rec.get("promo", "") != "":
		sync_from_engine(engine_after)
		_spawn_golden_burst(end_pos)
	else:
		_refresh_all_piece_visuals()
		_update_check_ring(engine_after)

	is_animating = false
	animation_finished.emit()


func _animate_playful_move(my_seq: int, attacker: Node3D, body: Node3D, victim: Node3D, victim_sq: int, start_pos: Vector3, end_pos: Vector3, face_yaw: float, orig_yaw: float, is_capture: bool) -> void:
	var rig := body.get_node_or_null("PlayfulRig")
	var left_leg := rig.get_node_or_null("LeftLeg") if rig else null
	var right_leg := rig.get_node_or_null("RightLeg") if rig else null

	if rig != null:
		rig.visible = true
	var pop_tw := _new_anim_tween()
	pop_tw.tween_property(body, "position:y", 0.25, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	pop_tw.parallel().tween_property(body, "rotation:y", face_yaw, 0.12)
	await pop_tw.finished
	if my_seq != _anim_seq or not is_instance_valid(attacker) or not is_instance_valid(body):
		return

	var stop_pos := start_pos.lerp(end_pos, 0.74) if is_capture else end_pos
	var steps := clampi(int(ceil(start_pos.distance_to(stop_pos) * 1.8)), 2, 6)
	var step_dur := 0.12

	for s in range(steps):
		var next_pos := start_pos.lerp(stop_pos, float(s + 1) / float(steps))
		var swing := 0.65 if (s % 2 == 0) else -0.65
		var tw := _new_anim_tween()
		tw.tween_property(attacker, "position", next_pos, step_dur)
		tw.parallel().tween_property(body, "position:y", 0.42, step_dur * 0.5).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(body, "rotation:z", 0.12 if (s % 2 == 0) else -0.12, step_dur * 0.5)
		if left_leg != null and right_leg != null:
			tw.parallel().tween_property(left_leg, "rotation:x", swing, step_dur)
			tw.parallel().tween_property(right_leg, "rotation:x", -swing, step_dur)
		tw.chain().tween_property(body, "position:y", 0.25, step_dur * 0.5).set_ease(Tween.EASE_IN)
		await tw.finished
		if my_seq != _anim_seq or not is_instance_valid(attacker) or not is_instance_valid(body):
			return

	if is_capture and victim != null and is_instance_valid(victim):
		var wobble := _new_anim_tween()
		wobble.tween_property(body, "rotation:x", -0.32, 0.09)
		wobble.parallel().tween_property(victim, "scale", Vector3(1.18, 0.78, 1.18), 0.09)
		await wobble.finished
		if my_seq != _anim_seq or not is_instance_valid(attacker) or not is_instance_valid(body):
			return

		if is_instance_valid(victim):
			var v_color: String = victim.get_meta("piece_color", "b")
			victim.queue_free()
			piece_nodes.erase(victim_sq)
			_spawn_playful_crumble(idx_to_world(victim_sq), v_color)

		var finish_tw := _new_anim_tween()
		finish_tw.tween_property(body, "rotation:x", 0.0, 0.12)
		finish_tw.parallel().tween_property(attacker, "position", end_pos, 0.18).set_trans(Tween.TRANS_QUAD)
		await finish_tw.finished
		if my_seq != _anim_seq or not is_instance_valid(attacker) or not is_instance_valid(body):
			return

	var land_tw := _new_anim_tween()
	land_tw.tween_property(body, "position:y", 0.0, 0.14).set_trans(Tween.TRANS_BOUNCE)
	land_tw.parallel().tween_property(body, "rotation:z", 0.0, 0.14)
	land_tw.parallel().tween_property(body, "rotation:y", orig_yaw, 0.16)
	await land_tw.finished
	if my_seq != _anim_seq or not is_instance_valid(body):
		return
	if rig != null and is_instance_valid(rig):
		rig.visible = false


## SWORD BATTLE ANIMATION (restored by popular demand — fun & kid-friendly!)
func _animate_sword_move(my_seq: int, attacker: Node3D, body: Node3D, victim: Node3D, victim_sq: int, start_pos: Vector3, end_pos: Vector3, face_yaw: float, orig_yaw: float, is_capture: bool) -> void:
	var rig := body.get_node_or_null("BattleRig")
	var weapon_pivot := rig.get_node_or_null("WeaponPivot") if rig else null
	var ptype: String = attacker.get_meta("piece_type", "p")

	if not is_capture:
		var tw := _new_anim_tween()
		tw.tween_property(body, "rotation:y", face_yaw, 0.09)
		tw.parallel().tween_property(attacker, "position", end_pos, 0.25).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
		if ptype == "n":
			tw.parallel().tween_property(body, "position:y", 0.72, 0.12).set_ease(Tween.EASE_OUT)
			tw.chain().tween_property(body, "position:y", 0.0, 0.13).set_ease(Tween.EASE_IN)
		await tw.finished
		if my_seq != _anim_seq or not is_instance_valid(body):
			return
		var turn_tw := _new_anim_tween()
		turn_tw.tween_property(body, "rotation:y", orig_yaw, 0.12)
		await turn_tw.finished
		return

	if rig != null:
		rig.visible = true
	var approach_pos := start_pos.lerp(end_pos, maxf(0.18, 1.0 - 0.78 / maxf(0.8, start_pos.distance_to(end_pos))))

	var charge_tw := _new_anim_tween()
	charge_tw.tween_property(body, "rotation:y", face_yaw, 0.09)
	charge_tw.parallel().tween_property(attacker, "position", approach_pos, 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await charge_tw.finished
	if my_seq != _anim_seq or not is_instance_valid(attacker) or not is_instance_valid(body):
		return

	var windup_tw := _new_anim_tween()
	windup_tw.tween_property(body, "rotation:x", 0.26, 0.13).set_ease(Tween.EASE_OUT)
	windup_tw.parallel().tween_property(body, "position:y", 0.24, 0.13)
	if weapon_pivot != null and is_instance_valid(weapon_pivot):
		windup_tw.parallel().tween_property(weapon_pivot, "rotation:x", 1.25, 0.13)
	await windup_tw.finished
	if my_seq != _anim_seq or not is_instance_valid(attacker) or not is_instance_valid(body):
		return

	var strike_tw := _new_anim_tween()
	strike_tw.tween_property(body, "rotation:x", -0.26, 0.09).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
	strike_tw.parallel().tween_property(body, "position:y", 0.0, 0.09)
	if weapon_pivot != null and is_instance_valid(weapon_pivot):
		strike_tw.parallel().tween_property(weapon_pivot, "rotation:x", -1.55, 0.09)
	var victim_pos := idx_to_world(victim_sq)
	_spawn_sword_slash(victim_pos, face_yaw)
	await strike_tw.finished
	if my_seq != _anim_seq or not is_instance_valid(attacker) or not is_instance_valid(body):
		return

	if victim != null and is_instance_valid(victim):
		var v_color: String = victim.get_meta("piece_color", "b")
		victim.queue_free()
		piece_nodes.erase(victim_sq)
		_spawn_battle_shatter(victim_pos, v_color)
	_shake_time = 0.18
	_shake_strength = 0.09

	var claim_tw := _new_anim_tween()
	claim_tw.tween_property(attacker, "position", end_pos, 0.20).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	claim_tw.parallel().tween_property(body, "rotation:x", 0.0, 0.18)
	claim_tw.parallel().tween_property(body, "rotation:y", orig_yaw, 0.20)
	if weapon_pivot != null and is_instance_valid(weapon_pivot):
		claim_tw.parallel().tween_property(weapon_pivot, "rotation:x", 0.0, 0.18)
	await claim_tw.finished


func _spawn_playful_crumble(pos: Vector3, victim_color: String) -> void:
	var mat := factory.mat_white if victim_color == "w" else factory.mat_black
	for i in range(14):
		var cube := MeshInstance3D.new()
		var sz := randf_range(0.11, 0.20)
		cube.mesh = _mesh_fx_cube
		cube.scale = Vector3(sz, sz, sz)
		cube.material_override = factory.mat_gold if (i % 4 == 0) else mat
		cube.position = pos + Vector3(randf_range(-0.18, 0.18), randf_range(0.15, 0.72), randf_range(-0.18, 0.18))
		fx_root.add_child(cube)

		var target := pos + Vector3(randf_range(-0.85, 0.85), 0.06, randf_range(-0.85, 0.85))
		var tw := create_tween()
		tw.tween_property(cube, "position", Vector3(target.x, randf_range(0.35, 0.85), target.z), 0.20).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(cube, "rotation", Vector3(randf_range(-5, 5), randf_range(-5, 5), randf_range(-5, 5)), 0.55)
		tw.chain().tween_property(cube, "position:y", 0.05, 0.22).set_trans(Tween.TRANS_BOUNCE)
		tw.chain().tween_property(cube, "scale", Vector3.ZERO, 0.25)
		tw.tween_callback(cube.queue_free)


func _spawn_sword_slash(pos: Vector3, yaw: float) -> void:
	var slash := MeshInstance3D.new()
	slash.mesh = _mesh_fx_slash
	slash.material_override = factory.mat_slash
	slash.position = pos + Vector3(0.0, 0.55, 0.0)
	slash.rotation = Vector3(0.45, yaw, 0.55)
	slash.scale = Vector3(0.3, 0.3, 0.3)
	fx_root.add_child(slash)

	var tw := create_tween()
	tw.tween_property(slash, "scale", Vector3(1.55, 1.55, 1.55), 0.16).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(slash, "rotation:z", -0.85, 0.16)
	tw.chain().tween_property(slash, "scale", Vector3.ZERO, 0.14)
	tw.tween_callback(slash.queue_free)


func _spawn_battle_shatter(pos: Vector3, victim_color: String) -> void:
	var mat := factory.mat_white if victim_color == "w" else factory.mat_black
	for i in range(16):
		var shard := MeshInstance3D.new()
		var sz := randf_range(0.09, 0.20)
		shard.mesh = _mesh_fx_shard
		shard.scale = Vector3(sz, sz, sz)
		shard.material_override = factory.mat_slash if (i % 3 == 0) else mat
		shard.position = pos + Vector3(randf_range(-0.14, 0.14), randf_range(0.2, 0.85), randf_range(-0.14, 0.14))
		fx_root.add_child(shard)

		var burst := pos + Vector3(randf_range(-1.35, 1.35), randf_range(0.45, 1.45), randf_range(-1.35, 1.35))
		var tw := create_tween()
		tw.tween_property(shard, "position", burst, 0.24).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(shard, "rotation", Vector3(randf_range(-9, 9), randf_range(-9, 9), randf_range(-9, 9)), 0.55)
		tw.chain().tween_property(shard, "position:y", 0.04, 0.22).set_ease(Tween.EASE_IN)
		tw.parallel().tween_property(shard, "scale", Vector3.ZERO, 0.26)
		tw.tween_callback(shard.queue_free)


func _spawn_golden_burst(pos: Vector3) -> void:
	var pillar := MeshInstance3D.new()
	pillar.mesh = _mesh_fx_burst
	pillar.material_override = factory.mat_slash
	pillar.position = pos + Vector3(0.0, 1.3, 0.0)
	fx_root.add_child(pillar)

	var tw := create_tween()
	tw.tween_property(pillar, "scale", Vector3(1.4, 1.0, 1.4), 0.25)
	tw.chain().tween_property(pillar, "scale", Vector3(0.0, 1.0, 0.0), 0.30)
	tw.tween_callback(pillar.queue_free)
