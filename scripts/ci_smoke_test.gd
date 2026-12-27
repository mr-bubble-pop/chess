extends SceneTree
## Headless CI smoke test for Chess + Stockfish 19 (GNU GPLv3).
## Runs via: godot --headless --path game --script ../scripts/ci_smoke_test.gd

var _failures: int = 0


func _assert(cond: bool, msg: String) -> void:
	if not cond:
		push_error("ASSERT FAILED: %s" % msg)
		_failures += 1


func _init() -> void:
	call_deferred("_run_tests")


func _run_tests() -> void:
	print("Running Chess + Stockfish 19 headless smoke tests...")

	# 1. Verify Main scene loads, instantiates, and core UI flows (clock timeouts, Pass and Play) work cleanly
	var main_scene := load("res://scenes/Main.tscn") as PackedScene
	_assert(main_scene != null, "Main.tscn failed to load")
	if main_scene != null:
		var main_inst := main_scene.instantiate()
		root.add_child(main_inst)
		await process_frame
		_assert(not main_inst.has_method("_start_learn_chess"), "Learn Chess should be removed")
		main_inst.is_pass_and_play = false
		main_inst.player_color = "b"
		main_inst._handle_clock_timeout("b")
		_assert(main_inst.lbl_go_title.text == "TIME OUT - YOU LOSE", "Black player timeout mismatch: %s" % main_inst.lbl_go_title.text)
		main_inst._handle_clock_timeout("w")
		_assert(main_inst.lbl_go_title.text == "TIME OUT - YOU WIN!", "White bot timeout mismatch: %s" % main_inst.lbl_go_title.text)
		main_inst.is_pass_and_play = true
		main_inst._handle_clock_timeout("w")
		_assert(main_inst.lbl_go_title.text == "TIME OUT - BLACK WINS!", "Pass-and-Play timeout mismatch: %s" % main_inst.lbl_go_title.text)

		# 1a. Verify Pass and Play opens directly and always starts with White at bottom (no random draw)
		main_inst._show_mode(main_inst.Mode.HUMAN_MENU)
		_assert(main_inst.current_mode == main_inst.Mode.HUMAN_MENU and main_inst.screen_human.visible, "Pass and Play menu should open directly")
		for _pp_trial in range(8):
			main_inst._start_pass_and_play()
			_assert(main_inst.current_mode == main_inst.Mode.PLAYING and main_inst.is_pass_and_play, "Pass and Play failed to start")
			_assert(main_inst.player_color == "w", "Pass and Play should always start with White, got: %s" % main_inst.player_color)
			_assert(not main_inst.board_3d.is_flipped, "Pass and Play board should not randomly flip at start")
			_assert(not main_inst.lbl_opp_sub.text.to_lower().contains("random"), "Pass and Play subtitle should not mention random draw, got: %s" % main_inst.lbl_opp_sub.text)

		# 1a. Verify Title Screen 3D chessboard never overlaps the menu card and stays inside the viewport across all orbit angles
		for title_vp in [Vector2i(360, 800), Vector2i(410, 720), Vector2i(1024, 768), Vector2i(1280, 720), Vector2i(1700, 720)]:
			root.size = title_vp
			main_inst._show_mode(main_inst.Mode.TITLE)
			main_inst._apply_responsive_layout()
			await process_frame
			await process_frame
			var vp_rect := Rect2(Vector2.ZERO, root.get_visible_rect().size)
			var tcard_rect: Rect2 = main_inst.title_card.get_global_rect()
			var is_land: bool = (vp_rect.size.x / vp_rect.size.y) >= 1.15
			for step_a in range(8):
				main_inst.board_3d._title_orbit_angle = float(step_a) * (TAU / 8.0)
				main_inst.board_3d._title_transition_t = 0.0
				main_inst.board_3d._process(0.0)
				var bmin := Vector2(1e9, 1e9)
				var bmax := Vector2(-1e9, -1e9)
				for pt in Board3D.TITLE_BOUNDS_PTS:
					var sp: Vector2 = main_inst.board_3d.camera.unproject_position(pt)
					bmin = bmin.min(sp)
					bmax = bmax.max(sp)
				var board_rect := Rect2(bmin, bmax - bmin)
				_assert(vp_rect.encloses(board_rect), "Title board %s clipped outside viewport %s at %s angle %d" % [str(board_rect), str(vp_rect), str(title_vp), step_a])
				_assert(not board_rect.intersects(tcard_rect), "Title board %s overlaps menu card %s at %s angle %d" % [str(board_rect), str(tcard_rect), str(title_vp), step_a])
				if is_land:
					_assert(board_rect.position.x >= tcard_rect.end.x, "Landscape title board %s should sit to the right of menu %s at %s angle %d" % [str(board_rect), str(tcard_rect), str(title_vp), step_a])
				else:
					_assert(board_rect.end.y <= tcard_rect.position.y, "Portrait title board %s should sit above menu %s at %s angle %d" % [str(board_rect), str(tcard_rect), str(title_vp), step_a])

		# 1b. Verify Bot Select pins Play Match on-screen on portrait mobile, fits all card content inside bounds, AND drag-scrolling does NOT select buttons
		for test_vp in [Vector2i(360, 800), Vector2i(410, 720), Vector2i(1280, 720)]:
			root.size = test_vp
			main_inst._apply_responsive_layout()
			main_inst._show_mode(main_inst.Mode.BOT_SELECT)
			await process_frame
			await process_frame
			for bid in main_inst.bot_card_buttons:
				var card_btn: Button = main_inst.bot_card_buttons[bid]
				var card_root: Control = card_btn.get_parent() as Control
				var card_rect := card_btn.get_global_rect().grow(1.0)
				var stack: Array = [card_root]
				while not stack.is_empty():
					var cur = stack.pop_back()
					if cur is TextureRect or cur is Label:
						var cr := (cur as Control).get_global_rect()
						_assert(card_rect.encloses(cr), "Bot card '%s' child %s rect %s overflows card %s at %s" % [bid, cur.get_class(), str(cr), str(card_btn.get_global_rect()), str(test_vp)])
					for ch in cur.get_children():
						stack.append(ch)
		root.size = Vector2i(410, 720)
		main_inst._apply_responsive_layout()
		main_inst._show_mode(main_inst.Mode.BOT_SELECT)
		await process_frame
		await process_frame
		var start_rect: Rect2 = main_inst.btn_bot_start.get_global_rect()
		_assert(start_rect.position.y >= 0.0 and start_rect.end.y <= 720.0, "Play Match button must stay on-screen on 410x720 portrait, got %s" % str(start_rect))

		# Simulate touch-drag scrolling directly on top of a rival Bot Button (e.g. Pip)
		main_inst._select_bot("coach")
		var pip_btn: Button = main_inst.bot_card_buttons["pip"]
		var pip_center := pip_btn.get_global_rect().get_center()
		var drag_end := pip_center + Vector2(0, -90)
		var t_down := InputEventScreenTouch.new()
		t_down.index = 0
		t_down.pressed = true
		t_down.position = pip_center
		root.push_input(t_down)
		var prev_p := pip_center
		for step_i in range(1, 9):
			var cur_p := pip_center.lerp(drag_end, float(step_i) / 8.0)
			var sd := InputEventScreenDrag.new()
			sd.index = 0
			sd.position = cur_p
			sd.relative = cur_p - prev_p
			root.push_input(sd)
			prev_p = cur_p
		var t_up := InputEventScreenTouch.new()
		t_up.index = 0
		t_up.pressed = false
		t_up.position = drag_end
		root.push_input(t_up)
		await process_frame
		_assert(main_inst.bot_scroll.scroll_vertical > 20, "Touch drag on bot button should scroll bot_scroll, got %d" % main_inst.bot_scroll.scroll_vertical)
		_assert(String(main_inst.selected_bot["id"]) == "coach", "Touch drag over Pip must NOT select Pip, selected: %s" % String(main_inst.selected_bot["id"]))

		# Now verify a normal tap on Pip DOES select Pip
		main_inst.bot_scroll.reset_scroll()
		await process_frame
		var pip_tap := pip_btn.get_global_rect().get_center()
		var tap_d := InputEventScreenTouch.new()
		tap_d.index = 0
		tap_d.pressed = true
		tap_d.position = pip_tap
		root.push_input(tap_d)
		var tap_u := InputEventScreenTouch.new()
		tap_u.index = 0
		tap_u.pressed = false
		tap_u.position = pip_tap + Vector2(0, 2)
		root.push_input(tap_u)
		await process_frame
		_assert(String(main_inst.selected_bot["id"]) == "pip", "Direct tap on Pip should select Pip, got: %s" % String(main_inst.selected_bot["id"]))

		# Verify mouse-drag on Openings screen scrolls without accidentally starting a match
		main_inst._show_mode(main_inst.Mode.LEARN_OPENINGS)
		await process_frame
		await process_frame
		var op_scroll: TouchScrollContainer = main_inst.openings_scroll
		var op_start: Vector2 = op_scroll.get_global_rect().get_center()
		var op_end: Vector2 = op_start + Vector2(0, -110)
		var md := InputEventMouseButton.new()
		md.button_index = MOUSE_BUTTON_LEFT
		md.pressed = true
		md.position = op_start
		md.global_position = op_start
		root.push_input(md)
		var prev_m := op_start
		for step_i in range(1, 9):
			var cur_m := op_start.lerp(op_end, float(step_i) / 8.0)
			var mm := InputEventMouseMotion.new()
			mm.position = cur_m
			mm.global_position = cur_m
			mm.relative = cur_m - prev_m
			mm.button_mask = MOUSE_BUTTON_MASK_LEFT
			root.push_input(mm)
			prev_m = cur_m
		var mu := InputEventMouseButton.new()
		mu.button_index = MOUSE_BUTTON_LEFT
		mu.pressed = false
		mu.position = op_end
		mu.global_position = op_end
		root.push_input(mu)
		await process_frame
		_assert(main_inst.openings_scroll.scroll_vertical > 30, "Mouse drag on Openings should scroll openings_scroll, got %d" % main_inst.openings_scroll.scroll_vertical)
		_assert(main_inst.current_mode == main_inst.Mode.LEARN_OPENINGS, "Scrolling Openings must not accidentally start a match")

		# 1c. Verify Coach Leo match-outcome dynamic Elo adaptation & UI sync using an isolated test profile
		var test_profile := "user://ci_smoke_profile.cfg"
		main_inst.profile_path = test_profile
		main_inst.coach_elo = 900
		main_inst.coach_streak = 0
		main_inst._select_bot("coach")
		main_inst.selected_side_pref = "w"
		main_inst._start_bot_match("")
		main_inst._trigger_game_over("CHECKMATE - YOU WIN!", "Win 1", "win")
		_assert(main_inst.coach_elo == 975 and main_inst.coach_streak == 1, "Coach win 1 expected 975 (streak 1), got %d (%d)" % [main_inst.coach_elo, main_inst.coach_streak])
		_assert(main_inst.lbl_go_sub.text.contains("900 -> 975"), "Game over subtext should report Coach Elo change, got: %s" % main_inst.lbl_go_sub.text)
		_assert(main_inst.lbl_coach_tile_elo.text.contains("975"), "Coach tile should display updated 975 Elo, got: %s" % main_inst.lbl_coach_tile_elo.text)
		_assert(main_inst.btn_bot_start.text.contains("975"), "Play Match button should display updated 975 Elo, got: %s" % main_inst.btn_bot_start.text)
		# Double-fire guard on same finished match
		main_inst._trigger_game_over("CHECKMATE - YOU WIN!", "Duplicate", "win")
		_assert(main_inst.coach_elo == 975, "Duplicate game over must not adjust Coach Elo twice, got %d" % main_inst.coach_elo)
		# Win streak acceleration (2nd win +125, 3rd win +175)
		main_inst._start_bot_match("")
		main_inst._trigger_game_over("CHECKMATE - YOU WIN!", "Win 2", "win")
		_assert(main_inst.coach_elo == 1100 and main_inst.coach_streak == 2, "Coach win 2 expected 1100 (streak 2), got %d (%d)" % [main_inst.coach_elo, main_inst.coach_streak])
		main_inst._start_bot_match("")
		main_inst._trigger_game_over("CHECKMATE - YOU WIN!", "Win 3", "win")
		_assert(main_inst.coach_elo == 1275 and main_inst.coach_streak == 3, "Coach win 3 expected 1275 (streak 3), got %d (%d)" % [main_inst.coach_elo, main_inst.coach_streak])
		# Loss eases back (-75, streak -1)
		main_inst._start_bot_match("")
		main_inst._trigger_game_over("CHECKMATE - OPPONENT WINS", "Loss 1", "loss")
		_assert(main_inst.coach_elo == 1200 and main_inst.coach_streak == -1, "Coach loss expected 1200 (streak -1), got %d (%d)" % [main_inst.coach_elo, main_inst.coach_streak])
		# Draw keeps Elo steady and resets streak
		main_inst._start_bot_match("")
		main_inst._trigger_game_over("DRAW", "Draw", "draw")
		_assert(main_inst.coach_elo == 1200 and main_inst.coach_streak == 0, "Coach draw expected 1200 (streak 0), got %d (%d)" % [main_inst.coach_elo, main_inst.coach_streak])
		# Assisted win (Hints/Undo used) applies dampened +25 step
		main_inst._start_bot_match("")
		main_inst._match_used_assist = true
		main_inst._trigger_game_over("CHECKMATE - YOU WIN!", "Assisted win", "win")
		_assert(main_inst.coach_elo == 1225 and main_inst.coach_streak == 0, "Assisted Coach win expected 1225 (streak 0), got %d (%d)" % [main_inst.coach_elo, main_inst.coach_streak])

		# 1d. Opening Practice stays unrated for Coach Elo and syncs Bot Select UI state
		main_inst._select_bot("custom")
		_assert(main_inst.custom_elo_box.visible, "Custom Elo box should be visible when Custom Rival is selected")
		main_inst._select_bot("coach")
		_assert(not main_inst.custom_elo_box.visible, "Custom Elo box should hide when switching back to Coach Leo")
		main_inst._start_bot_match("italian")
		main_inst._trigger_game_over("CHECKMATE - YOU WIN!", "Opening Practice win", "win")
		_assert(main_inst.coach_elo == 1225, "Opening Practice should remain unrated for Coach Elo, got %d" % main_inst.coach_elo)

		# 1e. Verify Back/Escape navigation, Promotion cancel, 2D flip stability, and PlayfulRig animation cleanup
		main_inst._show_mode(main_inst.Mode.BOT_SELECT)
		main_inst._handle_back_request()
		_assert(main_inst.current_mode == main_inst.Mode.TITLE, "Back from BOT_SELECT should return to TITLE")
		main_inst._start_pass_and_play()
		main_inst.pending_promo_from = 8
		main_inst.pending_promo_to = 0
		main_inst.overlay_promo.visible = true
		main_inst._handle_back_request()
		_assert(not main_inst.overlay_promo.visible and main_inst.pending_promo_from == -1 and main_inst.pending_promo_to == -1, "Back should cancel promotion overlay cleanly")
		main_inst._handle_back_request()
		_assert(main_inst.overlay_options.visible, "Back while PLAYING should open Options overlay")
		main_inst._handle_back_request()
		_assert(not main_inst.overlay_options.visible and main_inst.current_mode == main_inst.Mode.PLAYING, "Back with Options open should close Options and resume PLAYING")

		# Verify 2D camera flip + PlayfulRig reset on cancel_animations()
		main_inst.board_3d.set_cam_mode(Board3D.CamMode.PLAY_2D)
		main_inst.board_3d.set_flipped(true)
		main_inst.board_3d._process(0.016)
		main_inst.board_3d.set_flipped(false)
		main_inst.board_3d._process(0.016)
		var sample_piece: Node3D = main_inst.board_3d.piece_nodes.values()[0]
		var sample_body: Node3D = sample_piece.get_node("Body")
		var sample_rig: Node3D = sample_body.get_node("PlayfulRig")
		sample_rig.visible = true
		sample_body.position.y = 0.5
		main_inst.board_3d.cancel_animations()
		_assert(not sample_rig.visible and is_zero_approx(sample_body.position.y), "cancel_animations should hide PlayfulRig and reset piece body transform")

		var abs_test_profile := ProjectSettings.globalize_path(test_profile)
		if FileAccess.file_exists(test_profile):
			DirAccess.remove_absolute(abs_test_profile)

		main_inst.stockfish.shutdown()
		main_inst.queue_free()
		await process_frame

	# 2. Verify ChessEngine rules, FEN roundtrip, initial legal moves, and that fallback engine is removed
	var eng := ChessEngine.new()
	_assert(not eng.has_method("pick_bot_move"), "Fallback pick_bot_move must be removed")
	_assert(not eng.has_method("rank_moves"), "Fallback rank_moves must be removed")
	_assert(not eng.has_method("evaluate"), "Fallback evaluate must be removed")
	_assert(not eng.has_method("build_noteworthy_review"), "Fallback build_noteworthy_review must be removed")
	var opening_moves := eng.legal_moves()
	_assert(opening_moves.size() == 20, "Expected 20 initial legal moves, got %d" % opening_moves.size())
	_assert(eng.to_fen() == "rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1", "Initial FEN mismatch: %s" % eng.to_fen())

	# 3. Verify Scholar's Mate checkmate detection and undo
	for uci in ["e2e4", "e7e5", "d1h5", "b8c6", "f1c4", "g8f6", "h5f7"]:
		var rec := eng.make_move_uci(uci)
		_assert(not rec.is_empty(), "Expected legal move %s" % uci)
	var status := eng.game_status()
	_assert(status["over"] and status["type"] == "checkmate" and status["winner"] == "w", "Expected White checkmate, got %s" % str(status))
	eng.undo()
	_assert(not eng.game_status()["over"], "Undo after checkmate should restore active game")

	# 3b. Verify underpromotion (e7e8n), SAN, and UCI roundtrip
	eng.load_fen("7k/4P3/8/8/8/8/8/4K3 w - - 0 1")
	eng.history.clear()
	var under_mv := eng.find_legal_move_uci("e7e8n")
	_assert(not under_mv.is_empty() and String(under_mv.get("promo", "")) == "n", "find_legal_move_uci failed on knight underpromotion")
	var under_rec := eng.make_move_uci("e7e8n")
	_assert(not under_rec.is_empty() and under_rec["uci"] == "e7e8n" and under_rec["san"] == "e8=N", "make_move_uci underpromotion mismatch: %s" % str(under_rec))
	var promo_piece = eng.board[ChessEngine.sq_to_idx("e8")]
	_assert(promo_piece != null and promo_piece["type"] == "n" and promo_piece["color"] == "w", "Expected promoted White Knight on e8")

	# 3c. Verify en passant capture
	eng.reset()
	for uci in ["e2e4", "a7a6", "e4e5", "d7d5", "e5d6"]:
		var ep_rec := eng.make_move_uci(uci)
		_assert(not ep_rec.is_empty(), "Expected legal en passant sequence move %s" % uci)
	_assert(eng.board[ChessEngine.sq_to_idx("d5")] == null, "En passant should remove captured pawn on d5")
	_assert(eng.board[ChessEngine.sq_to_idx("d6")] != null and eng.board[ChessEngine.sq_to_idx("d6")]["color"] == "w", "En passant pawn should land on d6")

	# 3d. Verify castling with check suffix (O-O+) and missing-rook castling guard
	eng.load_fen("5k2/8/8/8/8/8/8/4K2R w K - 0 1")
	eng.history.clear()
	var castle_rec := eng.make_move_uci("e1g1")
	_assert(not castle_rec.is_empty() and castle_rec["san"] == "O-O+", "Expected castling check SAN 'O-O+', got '%s'" % str(castle_rec.get("san", "")))
	eng.load_fen("4k3/8/8/8/8/8/8/4K3 w K - 0 1")
	eng.history.clear()
	_assert(eng.find_legal_move_uci("e1g1").is_empty(), "Castling must not be legal when rook is missing")

	# 3e. Verify halfmove clock, 50-move rule, insufficient material, threefold repetition, and sq_to_idx bounds
	_assert(ChessEngine.sq_to_idx("z9") == -1 and ChessEngine.sq_to_idx("e0") == -1 and ChessEngine.sq_to_idx("e9") == -1 and ChessEngine.sq_to_idx("") == -1, "sq_to_idx should reject invalid squares")
	eng.reset()
	eng.make_move_uci("g1f3")
	_assert(eng.halfmove == 1, "Quiet knight move should increment halfmove to 1, got %d" % eng.halfmove)
	eng.make_move_uci("e7e5")
	_assert(eng.halfmove == 0, "Pawn move should reset halfmove to 0, got %d" % eng.halfmove)

	eng.load_fen("4k3/8/8/8/8/8/8/4K3 w - - 0 1")
	eng.history.clear()
	var ins_st := eng.game_status()
	_assert(ins_st["over"] and ins_st["type"] == "draw" and ins_st["reason"] == "insufficient material", "K vs K should be draw by insufficient material")
	eng.load_fen("4k2r/8/8/8/8/8/8/4K2R w - - 100 60")
	eng.history.clear()
	var fifty_st := eng.game_status()
	_assert(fifty_st["over"] and fifty_st["type"] == "draw" and fifty_st["reason"] == "50-move rule", "halfmove=100 should be draw by 50-move rule")

	eng.reset()
	for uci in ["g1f3", "g8f6", "f3g1", "f6g8", "g1f3", "g8f6", "f3g1", "f6g8"]:
		eng.make_move_uci(uci)
	var rep_st := eng.game_status()
	_assert(rep_st["over"] and rep_st["type"] == "draw" and rep_st["reason"] == "threefold repetition", "Threefold repetition should be detected, got %s" % str(rep_st))

	# 3f. Verify FIDE threefold repetition ignores non-capturable en passant square
	eng.reset()
	eng.make_move_uci("e2e4")
	_assert(eng.position_key().ends_with(" -"), "Non-capturable ep square should be normalized to '-' in position_key(), got: %s" % eng.position_key())
	for uci in ["g8f6", "g1f3", "f6g8", "f3g1", "g8f6", "g1f3", "f6g8", "f3g1"]:
		eng.make_move_uci(uci)
	var ep_rep_st := eng.game_status()
	_assert(ep_rep_st["over"] and ep_rep_st["reason"] == "threefold repetition", "Threefold repetition after double pawn push (no legal ep capture) should be detected, got %s" % str(ep_rep_st))

	# 4. Verify sub-1320 Stockfish Elo curve is strictly smooth & monotonic and MultiPV deduplication works
	var deduped := StockfishClient.dedupe_multipv_lines([
		{"multipv": 1, "uci": "e2e4", "cp": 35, "depth": 10},
		{"multipv": 2, "uci": "e2e4", "cp": 20, "depth": 9},
		{"multipv": 3, "uci": "d2d4", "cp": 30, "depth": 9},
	])
	_assert(deduped.size() == 2 and String(deduped[0]["uci"]) == "e2e4" and int(deduped[0]["depth"]) == 10, "dedupe_multipv_lines failed: %s" % str(deduped))
	var prev_p := StockfishClient.sub_native_elo_params(400)
	for test_e in [500, 650, 800, 950, 1050, 1200, 1319]:
		var cur_p := StockfishClient.sub_native_elo_params(test_e)
		_assert(float(cur_p["temp"]) < float(prev_p["temp"]), "sub_native_elo_params temp must strictly decrease at %d: %s vs %s" % [test_e, str(cur_p), str(prev_p)])
		_assert(float(cur_p["max_drop"]) < float(prev_p["max_drop"]), "sub_native_elo_params max_drop must strictly decrease at %d: %s vs %s" % [test_e, str(cur_p), str(prev_p)])
		prev_p = cur_p

	# 5. Verify Stockfish 19 UCI client (analysis, MultiPV rankings, Elo bot move, timeout recovery, and review)
	var sf := StockfishClient.new()
	root.add_child(sf)
	var sf_ready := await sf.wait_until_ready(4000)
	_assert(sf_ready, "StockfishClient failed to initialize Stockfish 19")
	if sf_ready:
		print("Connected engine: ", sf.engine_name)
		eng.reset()
		eng.make_move_uci("e2e4")
		eng.make_move_uci("e7e5")

		# MultiPV analysis (Hints + Position Rankings + Win Chance)
		var ana := await sf.analyze_position(eng.to_fen(), 120, 4, 10)
		_assert(bool(ana.get("ok", false)), "Stockfish analyze_position failed")
		_assert(ana["lines"].size() >= 2, "Expected MultiPV lines from Stockfish, got %d" % ana["lines"].size())
		var probs := eng.probabilities_from_uci_lines(ana["lines"])
		_assert(not probs["piece_pct"].is_empty(), "probabilities_from_uci_lines returned empty")

		# Per-piece searchmoves destination analysis (Knight on b1 -> b1a3, b1c3)
		var sm := PackedStringArray(["b1a3", "b1c3"])
		var sm_ana := await sf.analyze_position(eng.to_fen(), 90, 2, 10, sm)
		_assert(bool(sm_ana.get("ok", false)) and sm_ana["lines"].size() == 2, "Stockfish searchmoves failed")
		var sm_probs := eng.probabilities_from_uci_lines(sm_ana["lines"], true, int(ana["lines"][0]["cp"]))
		_assert(sm_probs["move_pct"].size() == 2, "searchmoves destination probabilities missing")

		# Verify Black-side opening metadata (e.g. Sicilian Defense plays as Black)
		var sicilian := ChessEngine.get_opening_by_id("sicilian")
		_assert(String(sicilian.get("side", "")) == "b", "Sicilian Defense should be side 'b'")
		var italian := ChessEngine.get_opening_by_id("italian")
		_assert(String(italian.get("side", "")) == "w", "Italian Game should be side 'w'")

		# Calibrated 1500 Elo and sub-1320 (500 Elo) bot moves
		var bot_res := await sf.pick_move_for_elo(eng.to_fen(), 1500, "balanced")
		_assert(bool(bot_res.get("ok", false)), "Stockfish 1500 Elo pick_move_for_elo failed")
		var bm := eng.find_legal_move_uci(String(bot_res.get("bestmove", "")))
		_assert(not bm.is_empty(), "Stockfish returned non-legal move: %s" % str(bot_res.get("bestmove", "")))

		var low_res := await sf.pick_move_for_elo(eng.to_fen(), 500, "balanced")
		_assert(bool(low_res.get("ok", false)), "Stockfish 500 Elo pick_move_for_elo failed")
		var lbm := eng.find_legal_move_uci(String(low_res.get("bestmove", "")))
		_assert(not lbm.is_empty(), "Stockfish 500 Elo returned non-legal move: %s" % str(low_res.get("bestmove", "")))

		# Verify 1200 and 3200 Elo both defend against Scholar's Mate threat (1. e4 e5 2. Qh5 Nc6 3. Bc4)
		var scholars_fen := "r1bqkbnr/pppp1ppp/2n5/4p2Q/2B1P3/8/PPPP1PPP/RNB1K1NR b KQkq - 3 3"
		for test_elo in [1200, 3200]:
			eng.load_fen(scholars_fen)
			eng.history.clear()
			var def_res := await sf.pick_move_for_elo(eng.to_fen(), test_elo, "balanced")
			_assert(bool(def_res.get("ok", false)), "Stockfish %d Elo failed on Scholar's Mate defense" % test_elo)
			var def_uci := String(def_res.get("bestmove", ""))
			var def_rec := eng.make_move_uci(def_uci)
			_assert(not def_rec.is_empty(), "Stockfish %d Elo returned illegal move %s" % [test_elo, def_uci])
			# Ensure White does NOT have mate-in-1 with Qxf7# after Black's reply
			var white_mate_exists := false
			for wm in eng.legal_moves("w"):
				var snap := eng.clone_state()
				eng.apply_move_raw(wm)
				if eng.in_check("b") and eng.legal_moves("b").is_empty():
					white_mate_exists = true
				eng.restore_state(snap)
				if white_mate_exists:
					break
			_assert(not white_mate_exists, "Stockfish %d Elo allowed mate-in-1 after playing %s!" % [test_elo, def_uci])

		# Verify byte-buffered line framing handles split chunks cleanly
		var framed := PackedStringArray()
		var rem := sf._drain_chunk_to_lines(PackedByteArray(), "bestmo".to_utf8_buffer(), framed)
		_assert(framed.is_empty(), "Partial line without newline should not be emitted yet")
		rem = sf._drain_chunk_to_lines(rem, "ve e2e4\r\nuciok\n".to_utf8_buffer(), framed)
		_assert(framed.size() == 2 and framed[0] == "bestmove e2e4" and framed[1] == "uciok" and rem.is_empty(), "Line framing mismatch: %s" % str(framed))

		# Verify timeout recovery via stop + isready/readyok does not poison the next search
		var _timed_out := await sf.analyze_position(eng.to_fen(), 2000, 1, 25, PackedStringArray(), 10)
		eng.load_fen("6k1/5ppp/8/8/8/8/5PPP/4R1K1 w - - 0 1")
		var mate_ana := await sf.analyze_position(eng.to_fen(), 120, 1, 10)
		_assert(String(mate_ana.get("bestmove", "")) == "e1e8", "Stockfish missed mate-in-1 e1e8 after timeout recovery, played: %s" % str(mate_ana.get("bestmove", "")))

		# Guided Review builder with Stockfish evaluations (single-side, both-sides Pass and Play, and all-failed handling)
		eng.reset()
		eng.make_move_uci("e2e4")
		eng.make_move_uci("e7e5")
		eng.make_move_uci("g1f3")
		var sf_evals := [
			{"ok": true, "best_uci": "e2e4", "cp": 25, "mate": 0},
			{"ok": true, "best_uci": "e7e5", "cp": -25, "mate": 0},
			{"ok": true, "best_uci": "g1f3", "cp": 30, "mate": 0},
			{"ok": false, "best_uci": "", "cp": 0, "mate": 0},
		]
		var rev := eng.build_review_from_stockfish("w", sf_evals)
		_assert(bool(rev.get("ok", false)) and rev.has("moments") and rev.has("accuracy") and int(rev["accuracy"]) > 50, "Stockfish review failed")
		var false_blunder := false
		for m in rev["moments"]:
			if String(m.get("tag", "")) == "BLUNDER":
				false_blunder = true
		_assert(not false_blunder, "Failed eval ply (ok=false) should not fabricate a BLUNDER")

		var pp_rev := eng.build_review_from_stockfish("w", sf_evals, true)
		_assert(bool(pp_rev.get("ok", false)) and int(pp_rev.get("white_accuracy", -1)) > 50 and int(pp_rev.get("black_accuracy", -1)) > 50, "Pass and Play both-sides review failed: %s" % str(pp_rev))

		var all_fail := [
			{"ok": false, "best_uci": "", "cp": 0, "mate": 0},
			{"ok": false, "best_uci": "", "cp": 0, "mate": 0},
			{"ok": false, "best_uci": "", "cp": 0, "mate": 0},
			{"ok": false, "best_uci": "", "cp": 0, "mate": 0},
		]
		var fail_rev := eng.build_review_from_stockfish("w", all_fail)
		_assert(not bool(fail_rev.get("ok", true)) and int(fail_rev.get("accuracy", 0)) == -1, "All-failed review should return ok=false and accuracy=-1, got: %s" % str(fail_rev))

	sf.shutdown()
	sf.queue_free()

	if _failures > 0:
		printerr("Smoke tests FAILED (%d failure(s))." % _failures)
		quit(1)
	else:
		print("All Chess + Stockfish 19 headless smoke tests PASSED!")
		quit(0)
