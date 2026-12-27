class_name PieceMeshFactory
extends RefCounted
## Hybrid 3D Sculpted Staunton + Crisp 2D Top-Down Staunton Chess Piece Factory (GNU GPLv3).
## Supports Classic, Playful (walking legs + crumble), and Sword Battle animations.

const SEGMENTS := 32

var mat_white: StandardMaterial3D
var mat_black: StandardMaterial3D
var mat_gold: StandardMaterial3D
var mat_steel: StandardMaterial3D
var mat_leather: StandardMaterial3D
var mat_boot_white: StandardMaterial3D
var mat_boot_black: StandardMaterial3D
var mat_shield_w: StandardMaterial3D
var mat_shield_b: StandardMaterial3D
var mat_slash: StandardMaterial3D

var _mesh_cache: Dictionary = {}
var _prim_cache: Dictionary = {}
var _tex_2d_cache: Dictionary = {}


func _cached_box(key: String, sz: Vector3) -> BoxMesh:
	if _prim_cache.has(key):
		return _prim_cache[key]
	var m := BoxMesh.new()
	m.size = sz
	_prim_cache[key] = m
	return m


func _cached_cyl(key: String, top_r: float, bot_r: float, h: float, segs: int = 24) -> CylinderMesh:
	if _prim_cache.has(key):
		return _prim_cache[key]
	var m := CylinderMesh.new()
	m.top_radius = top_r
	m.bottom_radius = bot_r
	m.height = h
	m.radial_segments = segs
	_prim_cache[key] = m
	return m


func _cached_sphere(key: String, r: float, h: float) -> SphereMesh:
	if _prim_cache.has(key):
		return _prim_cache[key]
	var m := SphereMesh.new()
	m.radius = r
	m.height = h
	_prim_cache[key] = m
	return m


func _cached_capsule(key: String, r: float, h: float) -> CapsuleMesh:
	if _prim_cache.has(key):
		return _prim_cache[key]
	var m := CapsuleMesh.new()
	m.radius = r
	m.height = h
	_prim_cache[key] = m
	return m


func _cached_prism(key: String, sz: Vector3) -> PrismMesh:
	if _prim_cache.has(key):
		return _prim_cache[key]
	var m := PrismMesh.new()
	m.size = sz
	_prim_cache[key] = m
	return m


func _cached_torus(key: String, inner_r: float, outer_r: float, rings: int = 24, ring_segs: int = 12) -> TorusMesh:
	if _prim_cache.has(key):
		return _prim_cache[key]
	var m := TorusMesh.new()
	m.inner_radius = inner_r
	m.outer_radius = outer_r
	m.rings = rings
	m.ring_segments = ring_segs
	_prim_cache[key] = m
	return m


func _init() -> void:
	mat_white = StandardMaterial3D.new()
	mat_white.albedo_color = Color(0.95, 0.92, 0.85)
	mat_white.roughness = 0.42
	mat_white.metallic = 0.04

	mat_black = StandardMaterial3D.new()
	mat_black.albedo_color = Color(0.20, 0.22, 0.28)
	mat_black.roughness = 0.38
	mat_black.metallic = 0.14

	mat_gold = StandardMaterial3D.new()
	mat_gold.albedo_color = Color(0.84, 0.67, 0.29)
	mat_gold.roughness = 0.34
	mat_gold.metallic = 0.72

	mat_steel = StandardMaterial3D.new()
	mat_steel.albedo_color = Color(0.84, 0.88, 0.94)
	mat_steel.roughness = 0.24
	mat_steel.metallic = 0.86

	mat_leather = StandardMaterial3D.new()
	mat_leather.albedo_color = Color(0.40, 0.24, 0.15)
	mat_leather.roughness = 0.72

	mat_boot_white = StandardMaterial3D.new()
	mat_boot_white.albedo_color = Color(0.22, 0.54, 0.86)
	mat_boot_white.roughness = 0.45

	mat_boot_black = StandardMaterial3D.new()
	mat_boot_black.albedo_color = Color(0.84, 0.32, 0.26)
	mat_boot_black.roughness = 0.45

	mat_shield_w = StandardMaterial3D.new()
	mat_shield_w.albedo_color = Color(0.22, 0.46, 0.78)
	mat_shield_w.roughness = 0.35
	mat_shield_w.metallic = 0.35

	mat_shield_b = StandardMaterial3D.new()
	mat_shield_b.albedo_color = Color(0.68, 0.18, 0.20)
	mat_shield_b.roughness = 0.35
	mat_shield_b.metallic = 0.35

	mat_slash = StandardMaterial3D.new()
	mat_slash.albedo_color = Color(1.0, 0.82, 0.32, 0.92)
	mat_slash.emission_enabled = true
	mat_slash.emission = Color(1.0, 0.68, 0.20)
	mat_slash.emission_energy_multiplier = 2.4
	mat_slash.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat_slash.cull_mode = BaseMaterial3D.CULL_DISABLED


func _get_2d_texture(color: String, piece_type: String) -> Texture2D:
	var key := "%s_%s" % [color, piece_type]
	if _tex_2d_cache.has(key):
		return _tex_2d_cache[key]
	var path := "res://assets/pieces_2d/%s.svg" % key
	if ResourceLoader.exists(path):
		var tex := load(path) as Texture2D
		_tex_2d_cache[key] = tex
		return tex
	return null


func create_piece_node(piece_type: String, color: String) -> Node3D:
	var root := Node3D.new()
	root.name = "Piece_%s_%s" % [color, piece_type]
	root.set_meta("piece_type", piece_type)
	root.set_meta("piece_color", color)

	# 1. Sculpted 3D piece body (visible in 3D view)
	var body := Node3D.new()
	body.name = "Body"
	root.add_child(body)

	var main_mat := mat_white if color == "w" else mat_black

	var body_mesh := MeshInstance3D.new()
	body_mesh.name = "MainMesh"
	body_mesh.mesh = _get_body_mesh(piece_type)
	body_mesh.material_override = main_mat
	body_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.add_child(body_mesh)

	var trim := MeshInstance3D.new()
	var is_pawn := (piece_type == "p")
	var r_base := 0.295 if is_pawn else 0.345
	trim.mesh = _cached_cyl("trim_p" if is_pawn else "trim_other", r_base - 0.01, r_base, 0.045, 28)
	trim.position.y = 0.025
	trim.material_override = mat_gold
	body.add_child(trim)

	if piece_type == "r":
		_add_rook_battlements(body, main_mat)
	elif piece_type == "b":
		_add_bishop_details(body)
	elif piece_type == "q":
		_add_queen_crown(body)
	elif piece_type == "k":
		_add_king_cross(body)
	elif piece_type == "n":
		_add_knight_head(body, main_mat)

	if color == "b":
		body.rotation.y = PI

	var playful_rig := _build_playful_legs(color)
	playful_rig.name = "PlayfulRig"
	playful_rig.visible = false
	body.add_child(playful_rig)

	var battle_rig := _build_battle_rig(piece_type, color)
	battle_rig.name = "BattleRig"
	battle_rig.visible = false
	body.add_child(battle_rig)

	# 2. Razor-sharp 512px Classic 2D Staunton Sprite (shown in 2D Top-Down view!)
	var sprite_2d := Sprite3D.new()
	sprite_2d.name = "Sprite2DView"
	sprite_2d.texture = _get_2d_texture(color, piece_type)
	sprite_2d.pixel_size = 0.00182
	sprite_2d.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	sprite_2d.axis = Vector3.AXIS_Y
	sprite_2d.shaded = false
	sprite_2d.position = Vector3(0.0, 0.04, 0.0)
	sprite_2d.visible = false
	root.add_child(sprite_2d)

	return root


func _get_body_mesh(piece_type: String) -> ArrayMesh:
	if _mesh_cache.has(piece_type):
		return _mesh_cache[piece_type]

	var profile: Array[Vector2] = []
	match piece_type:
		"p":
			profile = [
				Vector2(0.0, 0.0), Vector2(0.28, 0.0), Vector2(0.29, 0.07),
				Vector2(0.23, 0.13), Vector2(0.21, 0.18), Vector2(0.14, 0.28),
				Vector2(0.11, 0.46), Vector2(0.17, 0.50), Vector2(0.16, 0.54),
				Vector2(0.10, 0.57), Vector2(0.17, 0.66), Vector2(0.18, 0.74),
				Vector2(0.14, 0.82), Vector2(0.06, 0.86), Vector2(0.0, 0.87)
			]
		"r":
			profile = [
				Vector2(0.0, 0.0), Vector2(0.33, 0.0), Vector2(0.34, 0.08),
				Vector2(0.27, 0.14), Vector2(0.24, 0.22), Vector2(0.19, 0.36),
				Vector2(0.18, 0.72), Vector2(0.26, 0.78), Vector2(0.27, 0.90),
				Vector2(0.20, 0.90), Vector2(0.19, 0.84), Vector2(0.0, 0.84)
			]
		"n":
			profile = [
				Vector2(0.0, 0.0), Vector2(0.33, 0.0), Vector2(0.34, 0.08),
				Vector2(0.27, 0.14), Vector2(0.24, 0.22), Vector2(0.21, 0.30),
				Vector2(0.0, 0.30)
			]
		"b":
			profile = [
				Vector2(0.0, 0.0), Vector2(0.32, 0.0), Vector2(0.33, 0.08),
				Vector2(0.26, 0.14), Vector2(0.23, 0.20), Vector2(0.15, 0.38),
				Vector2(0.12, 0.62), Vector2(0.21, 0.67), Vector2(0.19, 0.72),
				Vector2(0.12, 0.75), Vector2(0.20, 0.87), Vector2(0.21, 0.99),
				Vector2(0.17, 1.10), Vector2(0.10, 1.20), Vector2(0.04, 1.26),
				Vector2(0.0, 1.28)
			]
		"q":
			profile = [
				Vector2(0.0, 0.0), Vector2(0.34, 0.0), Vector2(0.35, 0.08),
				Vector2(0.28, 0.15), Vector2(0.25, 0.22), Vector2(0.17, 0.42),
				Vector2(0.14, 0.74), Vector2(0.23, 0.80), Vector2(0.22, 0.85),
				Vector2(0.16, 0.89), Vector2(0.26, 1.09), Vector2(0.22, 1.13),
				Vector2(0.15, 1.08), Vector2(0.14, 1.18), Vector2(0.08, 1.26),
				Vector2(0.09, 1.32), Vector2(0.0, 1.36)
			]
		"k":
			profile = [
				Vector2(0.0, 0.0), Vector2(0.35, 0.0), Vector2(0.36, 0.09),
				Vector2(0.29, 0.16), Vector2(0.26, 0.24), Vector2(0.18, 0.46),
				Vector2(0.15, 0.80), Vector2(0.25, 0.86), Vector2(0.24, 0.92),
				Vector2(0.18, 0.97), Vector2(0.27, 1.18), Vector2(0.24, 1.27),
				Vector2(0.16, 1.32), Vector2(0.0, 1.34)
			]

	var mesh := _build_lathe_mesh(profile, SEGMENTS)
	_mesh_cache[piece_type] = mesh
	return mesh


func _build_lathe_mesh(profile: Array[Vector2], segs: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	for i in range(profile.size() - 1):
		var p0 := profile[i]
		var p1 := profile[i + 1]
		for s in range(segs):
			var a0 := float(s) / float(segs) * TAU
			var a1 := float(s + 1) / float(segs) * TAU

			var v00 := Vector3(cos(a0) * p0.x, p0.y, sin(a0) * p0.x)
			var v10 := Vector3(cos(a1) * p0.x, p0.y, sin(a1) * p0.x)
			var v01 := Vector3(cos(a0) * p1.x, p1.y, sin(a0) * p1.x)
			var v11 := Vector3(cos(a1) * p1.x, p1.y, sin(a1) * p1.x)

			if p0.x > 0.0001:
				st.add_vertex(v00)
				st.add_vertex(v10)
				st.add_vertex(v01)
			if p1.x > 0.0001:
				st.add_vertex(v10)
				st.add_vertex(v11)
				st.add_vertex(v01)

	st.generate_normals()
	return st.commit()


func _add_rook_battlements(parent: Node3D, mat: Material) -> void:
	var bm := _cached_box("rook_block", Vector3(0.13, 0.14, 0.095))
	for i in range(6):
		var angle := float(i) * TAU / 6.0
		var block := MeshInstance3D.new()
		block.mesh = bm
		block.material_override = mat
		block.position = Vector3(cos(angle) * 0.22, 0.95, sin(angle) * 0.22)
		block.rotation.y = -angle + PI * 0.5
		parent.add_child(block)


func _add_bishop_details(parent: Node3D) -> void:
	var collar := MeshInstance3D.new()
	collar.mesh = _cached_torus("bishop_collar", 0.175, 0.215, 24, 12)
	collar.material_override = mat_gold
	collar.position = Vector3(0.0, 0.695, 0.0)
	parent.add_child(collar)

	var finial := MeshInstance3D.new()
	finial.mesh = _cached_sphere("bishop_finial", 0.068, 0.136)
	finial.material_override = mat_gold
	finial.position = Vector3(0.0, 1.32, 0.0)
	parent.add_child(finial)


func _add_queen_crown(parent: Node3D) -> void:
	var sm := _cached_sphere("queen_pearl", 0.042, 0.084)
	for i in range(8):
		var angle := float(i) * TAU / 8.0
		var pearl := MeshInstance3D.new()
		pearl.mesh = sm
		pearl.material_override = mat_gold
		pearl.position = Vector3(cos(angle) * 0.24, 1.16, sin(angle) * 0.24)
		parent.add_child(pearl)


func _add_king_cross(parent: Node3D) -> void:
	var cross_v := MeshInstance3D.new()
	cross_v.mesh = _cached_box("king_cross_v", Vector3(0.075, 0.28, 0.075))
	cross_v.material_override = mat_gold
	cross_v.position = Vector3(0.0, 1.46, 0.0)
	parent.add_child(cross_v)

	var cross_h := MeshInstance3D.new()
	cross_h.mesh = _cached_box("king_cross_h", Vector3(0.22, 0.07, 0.07))
	cross_h.material_override = mat_gold
	cross_h.position = Vector3(0.0, 1.50, 0.0)
	parent.add_child(cross_h)


func _add_knight_head(parent: Node3D, mat: Material) -> void:
	var horse := Node3D.new()
	horse.position = Vector3(0.0, 0.28, 0.0)
	parent.add_child(horse)

	var chest := MeshInstance3D.new()
	chest.mesh = _cached_cyl("knight_chest", 0.16, 0.21, 0.34, 24)
	chest.material_override = mat
	chest.position = Vector3(0.0, 0.15, 0.02)
	chest.rotation.x = 0.16
	horse.add_child(chest)

	var neck := MeshInstance3D.new()
	neck.mesh = _cached_capsule("knight_neck", 0.14, 0.56)
	neck.material_override = mat
	neck.position = Vector3(0.0, 0.44, 0.04)
	neck.rotation.x = -0.22
	horse.add_child(neck)

	var cranium := MeshInstance3D.new()
	cranium.mesh = _cached_sphere("knight_cranium", 0.155, 0.30)
	cranium.material_override = mat
	cranium.position = Vector3(0.0, 0.65, -0.02)
	horse.add_child(cranium)

	var muzzle := MeshInstance3D.new()
	muzzle.mesh = _cached_capsule("knight_muzzle", 0.105, 0.42)
	muzzle.material_override = mat
	muzzle.position = Vector3(0.0, 0.56, -0.17)
	muzzle.rotation.x = 1.15
	horse.add_child(muzzle)

	var em := _cached_cyl("knight_ear", 0.008, 0.045, 0.16, 16)
	for sx in [-0.072, 0.072]:
		var ear := MeshInstance3D.new()
		ear.mesh = em
		ear.material_override = mat
		ear.position = Vector3(sx, 0.82, 0.02)
		ear.rotation = Vector3(-0.15, 0.0, -sx * 2.0)
		horse.add_child(ear)

	var mn := _cached_sphere("knight_mane", 0.055, 0.12)
	for idx in range(5):
		var mane := MeshInstance3D.new()
		mane.mesh = mn
		mane.material_override = mat_gold
		mane.position = Vector3(0.0, 0.26 + idx * 0.115, 0.17 - idx * 0.01)
		horse.add_child(mane)

	var eym := _cached_sphere("knight_eye", 0.024, 0.048)
	for sx in [-0.115, 0.115]:
		var eye := MeshInstance3D.new()
		eye.mesh = eym
		eye.material_override = mat_gold
		eye.position = Vector3(sx, 0.67, -0.10)
		horse.add_child(eye)


func _build_playful_legs(color: String) -> Node3D:
	var rig := Node3D.new()
	var boot_mat := mat_boot_white if color == "w" else mat_boot_black
	var lm := _cached_capsule("playful_leg", 0.045, 0.24)
	var bm := _cached_capsule("playful_boot", 0.06, 0.20)

	for side in [["LeftLeg", -0.13], ["RightLeg", 0.13]]:
		var pivot := Node3D.new()
		pivot.name = side[0]
		pivot.position = Vector3(side[1], 0.06, 0.0)
		rig.add_child(pivot)

		var leg := MeshInstance3D.new()
		leg.mesh = lm
		leg.material_override = mat_gold
		leg.position = Vector3(0.0, -0.11, 0.0)
		pivot.add_child(leg)

		var boot := MeshInstance3D.new()
		boot.mesh = bm
		boot.material_override = boot_mat
		boot.rotation.x = PI * 0.5
		boot.position = Vector3(0.0, -0.23, -0.05)
		pivot.add_child(boot)

	return rig


func _build_battle_rig(piece_type: String, color: String) -> Node3D:
	var rig := Node3D.new()

	var weapon_pivot := Node3D.new()
	weapon_pivot.name = "WeaponPivot"
	weapon_pivot.position = Vector3(0.32, 0.58, -0.06)
	rig.add_child(weapon_pivot)

	var hilt := MeshInstance3D.new()
	hilt.mesh = _cached_cyl("battle_hilt", 0.028, 0.028, 0.22, 16)
	hilt.material_override = mat_leather
	hilt.position = Vector3(0.0, 0.06, 0.0)
	weapon_pivot.add_child(hilt)

	var guard := MeshInstance3D.new()
	guard.mesh = _cached_box("battle_guard", Vector3(0.24, 0.045, 0.055))
	guard.material_override = mat_gold
	guard.position = Vector3(0.0, 0.18, 0.0)
	weapon_pivot.add_child(guard)

	var blade := MeshInstance3D.new()
	if piece_type == "r":
		var shaft := MeshInstance3D.new()
		shaft.mesh = _cached_cyl("battle_rook_shaft", 0.032, 0.032, 0.54, 16)
		shaft.material_override = mat_leather
		shaft.position = Vector3(0.0, 0.28, 0.0)
		weapon_pivot.add_child(shaft)

		blade.mesh = _cached_box("battle_rook_head", Vector3(0.18, 0.22, 0.30))
		blade.material_override = mat_steel
		blade.position = Vector3(0.0, 0.55, 0.0)
	else:
		var is_long := (piece_type == "n" or piece_type == "q")
		var bl_len := 0.72 if is_long else 0.54
		blade.mesh = _cached_prism("battle_blade_long" if is_long else "battle_blade_std", Vector3(0.09, bl_len, 0.028))
		blade.material_override = mat_steel
		blade.position = Vector3(0.0, 0.19 + bl_len * 0.5, 0.0)
	weapon_pivot.add_child(blade)

	var shield := MeshInstance3D.new()
	shield.name = "Shield"
	shield.mesh = _cached_box("battle_shield", Vector3(0.045, 0.38, 0.28))
	shield.material_override = mat_shield_w if color == "w" else mat_shield_b
	shield.position = Vector3(-0.30, 0.54, -0.10)
	shield.rotation.y = 0.32
	rig.add_child(shield)

	var shield_rim := MeshInstance3D.new()
	shield_rim.mesh = _cached_box("battle_shield_rim", Vector3(0.055, 0.14, 0.14))
	shield_rim.material_override = mat_gold
	shield_rim.position = Vector3(-0.305, 0.56, -0.10)
	shield_rim.rotation = Vector3(0.78, 0.32, 0.0)
	rig.add_child(shield_rim)

	return rig
