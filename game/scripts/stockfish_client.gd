class_name StockfishClient
extends Node
## Asynchronous Stockfish 19 UCI client (GNU GPLv3).
## Supports:
##   - Web (GitHub Pages): nmrugg/stockfish.js Web Worker via JavaScriptBridge
##   - Linux / Windows / macOS: bundled Stockfish 19 native binary via OS.execute_with_pipe
##   - Android (Google Play): libstockfish.so in nativeLibraryDir via OS.execute_with_pipe
## Stockfish-only: surfaces explicit errors instead of falling back to a weak heuristic engine.

signal engine_ready(engine_name: String)
signal engine_error(reason: String)

var is_ready: bool = false
var engine_name: String = "Stockfish 19"
var backend_kind: String = "none" # "web", "native", "none"
var last_error: String = ""
var resolved_binary_path: String = ""

# Native pipe + background reader thread state
var _pid: int = -1
var _stdio: FileAccess = null
var _stderr: FileAccess = null
var _reader_thread: Thread = null
var _mutex: Mutex = Mutex.new()
var _line_queue: PackedStringArray = PackedStringArray()
var _stderr_queue: PackedStringArray = PackedStringArray()
var _native_exited: bool = false
var _shutting_down: bool = false

# Request serialization queue
var _busy: bool = false
var _request_queue: Array = []

# Active search state
var _active_req: Dictionary = {}
var _active_lines: Dictionary = {} # multipv int -> line Dictionary
var _active_start_ms: int = 0
var _init_wait_start_ms: int = 0
var _web_initialized: bool = false
var _awaiting_stop: bool = false
var _awaiting_readyok: bool = false
var _stop_sent_ms: int = 0
var _pending_new_game: bool = false


func _ready() -> void:
	start_engine()


func _exit_tree() -> void:
	shutdown()


func _is_shutting_down() -> bool:
	_mutex.lock()
	var val := _shutting_down
	_mutex.unlock()
	return val


func _cleanup_native_process(send_quit: bool) -> void:
	_mutex.lock()
	_shutting_down = true
	_mutex.unlock()
	if send_quit and _stdio != null:
		_stdio.store_line("quit")
		_stdio.flush()
	if _pid != -1:
		if OS.is_process_running(_pid):
			OS.delay_msec(40)
			if OS.is_process_running(_pid):
				OS.kill(_pid)
	if _reader_thread != null:
		_reader_thread.wait_to_finish()
		_reader_thread = null
	_stdio = null
	_stderr = null
	_pid = -1


func _set_error(msg: String) -> void:
	last_error = msg
	push_error("StockfishClient: %s" % msg)
	var was_native := (backend_kind == "native" or _reader_thread != null or _pid != -1)
	backend_kind = "none"
	is_ready = false
	_busy = false
	_awaiting_stop = false
	_awaiting_readyok = false
	if was_native:
		_cleanup_native_process(false)
	_fail_all_pending()
	engine_error.emit(msg)


func start_engine() -> void:
	if is_ready or backend_kind != "none":
		return
	last_error = ""
	_init_wait_start_ms = Time.get_ticks_msec()

	if OS.has_feature("web"):
		_start_web_backend()
	else:
		_start_native_backend()


func _start_web_backend() -> void:
	if not Engine.has_singleton("JavaScriptBridge"):
		_set_error("JavaScriptBridge singleton unavailable in Web build.")
		return
	var ok = JavaScriptBridge.eval("typeof window !== 'undefined' && typeof window.ChessStockfish !== 'undefined'")
	if not ok:
		_set_error("window.ChessStockfish bridge not found (stockfish_bridge.js missing).")
		return
	JavaScriptBridge.eval("window.ChessStockfish.init('stockfish-19-lite-single.js')")
	backend_kind = "web"
	_web_initialized = true
	if bool(JavaScriptBridge.eval("window.ChessStockfish.isReady()")):
		_mark_ready("Stockfish 19 (WASM)")


func _find_native_stockfish_binary(searched_out: PackedStringArray = PackedStringArray()) -> String:
	# 1. Explicit override via environment variable
	var env_path := OS.get_environment("STOCKFISH_PATH").strip_edges()
	if env_path != "":
		searched_out.append(env_path)
		if FileAccess.file_exists(env_path):
			return env_path

	var candidates: PackedStringArray = PackedStringArray()

	# 2. Android: executable packaged as libstockfish.so inside nativeLibraryDir (extractNativeLibs="true")
	if OS.get_name() == "Android":
		var android_bin := _find_android_stockfish_binary(searched_out)
		if android_bin != "":
			return android_bin

	# 3. Bundled alongside exported executable (Linux, Windows, macOS)
	var exe_dir := OS.get_executable_path().get_base_dir()
	var is_win := OS.get_name() == "Windows"
	var exe_name := "stockfish.exe" if is_win else "stockfish"
	candidates.append(exe_dir.path_join(exe_name))
	candidates.append(exe_dir.path_join("bin").path_join(exe_name))
	# macOS .app bundle Resources folder
	if OS.get_name() == "macOS":
		candidates.append(exe_dir.path_join("../Resources").path_join("stockfish"))

	# 4. System / devcontainer install locations
	if not is_win:
		candidates.append("/usr/local/bin/stockfish")
		candidates.append("/usr/games/stockfish")
		candidates.append("/usr/bin/stockfish")

	for p in candidates:
		searched_out.append(p)
		if FileAccess.file_exists(p):
			return p
	return ""


func _android_java_file_exists(path: String) -> bool:
	if path == "":
		return false
	var file_cls = JavaClassWrapper.wrap("java.io.File")
	if file_cls != null:
		var f = file_cls.File(path)
		if f != null:
			return bool(f.exists())
	return FileAccess.file_exists(path)


func _find_android_stockfish_binary(searched_out: PackedStringArray) -> String:
	# Note: On Android, Godot's FileAccess is restricted by StorageScope (blocks /data/app and /proc),
	# and JNISingleton.has_method() does not report Java @UsedByGodot methods — call AndroidRuntime directly.
	if Engine.has_singleton("AndroidRuntime"):
		var rt = Engine.get_singleton("AndroidRuntime")
		if rt != null:
			var ctx = rt.getApplicationContext()
			if ctx == null:
				ctx = rt.getActivity()
			if ctx != null:
				# 1. Preferred: BaseDexClassLoader.findLibrary("stockfish") returns the exact extracted path
				var loader = ctx.getClassLoader()
				if loader != null:
					var found = loader.findLibrary("stockfish")
					if found != null:
						var found_path := str(found).strip_edges()
						if found_path != "":
							searched_out.append(found_path)
							if _android_java_file_exists(found_path):
								return found_path

				# 2. Fallback: ApplicationInfo.nativeLibraryDir via Java reflection
				var app_info = ctx.getApplicationInfo()
				if app_info != null:
					var native_dir := ""
					var class_cls = JavaClassWrapper.wrap("java.lang.Class")
					if class_cls != null:
						var ai_cls = class_cls.forName("android.content.pm.ApplicationInfo")
						if ai_cls != null:
							var fld = ai_cls.getField("nativeLibraryDir")
							if fld != null:
								var dir_val = fld.get(app_info)
								if dir_val != null:
									native_dir = str(dir_val).strip_edges()
					if native_dir != "":
						var candidate := native_dir.path_join("libstockfish.so")
						searched_out.append(candidate)
						if _android_java_file_exists(candidate):
							return candidate

	# 3. Last resort: parse /proc/self/maps via Java BufferedReader (bypasses Godot StorageScope)
	var fr_cls = JavaClassWrapper.wrap("java.io.FileReader")
	var br_cls = JavaClassWrapper.wrap("java.io.BufferedReader")
	if fr_cls != null and br_cls != null:
		var reader = br_cls.BufferedReader(fr_cls.FileReader("/proc/self/maps"))
		if reader != null:
			var found_candidate := ""
			while true:
				var line = reader.readLine()
				if line == null:
					break
				var line_s := str(line)
				if line_s.contains("libgodot_android.so") and not line_s.contains("!"):
					var idx := line_s.find("/")
					if idx != -1:
						var candidate := line_s.substr(idx).strip_edges().get_base_dir().path_join("libstockfish.so")
						searched_out.append(candidate)
						if _android_java_file_exists(candidate):
							found_candidate = candidate
							break
			reader.close()
			if found_candidate != "":
				return found_candidate
	return ""


func _start_native_backend() -> void:
	var searched := PackedStringArray()
	var bin_path := _find_native_stockfish_binary(searched)
	if bin_path == "":
		_set_error("Stockfish binary not found (checked: %s)" % ", ".join(searched))
		return

	resolved_binary_path = bin_path
	var info := OS.execute_with_pipe(bin_path, [], false)
	if info.is_empty() or not info.has("stdio"):
		_set_error("Failed to execute Stockfish at %s" % bin_path)
		return

	_pid = int(info.get("pid", -1))
	_stdio = info["stdio"] as FileAccess
	_stderr = info.get("stderr", null) as FileAccess
	if _stdio == null:
		_set_error("Stockfish pipe stdio handle was null for %s" % bin_path)
		return

	backend_kind = "native"
	_mutex.lock()
	_shutting_down = false
	_native_exited = false
	_mutex.unlock()
	_reader_thread = Thread.new()
	_reader_thread.start(_native_reader_loop)
	_send_raw("uci")


func _drain_chunk_to_lines(pending: PackedByteArray, chunk: PackedByteArray, out_lines: PackedStringArray) -> PackedByteArray:
	if chunk.is_empty():
		return pending
	pending.append_array(chunk)
	var start := 0
	var sz := pending.size()
	for i in range(sz):
		if pending[i] == 10: # '\n'
			var end_idx := i
			if end_idx > start and pending[end_idx - 1] == 13: # '\r'
				end_idx -= 1
			var line_str := pending.slice(start, end_idx).get_string_from_utf8().strip_edges()
			if line_str != "":
				out_lines.append(line_str)
			start = i + 1
	if start == 0:
		return pending
	if start >= sz:
		return PackedByteArray()
	return pending.slice(start, sz)


func _native_reader_loop() -> void:
	var io := _stdio
	var err_io := _stderr
	var pid := _pid
	var stdout_buf := PackedByteArray()
	var stderr_buf := PackedByteArray()

	while not _is_shutting_down() and io != null:
		var got_data := false

		var chunk := io.get_buffer(4096)
		if not chunk.is_empty():
			got_data = true
			var parsed := PackedStringArray()
			stdout_buf = _drain_chunk_to_lines(stdout_buf, chunk, parsed)
			if not parsed.is_empty():
				_mutex.lock()
				for ln in parsed:
					_line_queue.append(ln)
				_mutex.unlock()

		if err_io != null:
			var err_chunk := err_io.get_buffer(1024)
			if not err_chunk.is_empty():
				got_data = true
				var err_parsed := PackedStringArray()
				stderr_buf = _drain_chunk_to_lines(stderr_buf, err_chunk, err_parsed)
				if not err_parsed.is_empty():
					_mutex.lock()
					for eln in err_parsed:
						_stderr_queue.append(eln)
					_mutex.unlock()

		if not got_data:
			if pid == -1 or not OS.is_process_running(pid):
				# Flush any remaining trailing text without newline before exiting
				if not stdout_buf.is_empty():
					var rem := stdout_buf.get_string_from_utf8().strip_edges()
					if rem != "":
						_mutex.lock()
						_line_queue.append(rem)
						_mutex.unlock()
				if not stderr_buf.is_empty():
					var erem := stderr_buf.get_string_from_utf8().strip_edges()
					if erem != "":
						_mutex.lock()
						_stderr_queue.append(erem)
						_mutex.unlock()
				_mutex.lock()
				_native_exited = true
				_mutex.unlock()
				break
			OS.delay_msec(4)


func _send_raw(cmd: String) -> void:
	if backend_kind == "web":
		if Engine.has_singleton("JavaScriptBridge"):
			JavaScriptBridge.eval("window.ChessStockfish.send(%s)" % JSON.stringify(cmd))
	elif backend_kind == "native" and _stdio != null:
		_stdio.store_line(cmd)
		_stdio.flush()


func _drain_lines() -> PackedStringArray:
	if backend_kind == "web":
		if not Engine.has_singleton("JavaScriptBridge"):
			return PackedStringArray()
		var raw = JavaScriptBridge.eval("window.ChessStockfish.drain()")
		if typeof(raw) != TYPE_STRING or raw == "" or raw == "[]":
			return PackedStringArray()
		var parsed = JSON.parse_string(raw)
		if parsed is Array:
			var out := PackedStringArray()
			for item in parsed:
				out.append(str(item).strip_edges())
			return out
		return PackedStringArray()
	elif backend_kind == "native":
		_mutex.lock()
		var out := _line_queue.duplicate()
		_line_queue.clear()
		_mutex.unlock()
		return out
	return PackedStringArray()


func _mark_ready(name_str: String) -> void:
	if is_ready:
		return
	is_ready = true
	last_error = ""
	if name_str != "":
		engine_name = name_str
	_send_raw("setoption name Threads value 1")
	_send_raw("setoption name Hash value 16")
	print("StockfishClient: ready (%s) [%s]" % [engine_name, resolved_binary_path if resolved_binary_path != "" else backend_kind])
	engine_ready.emit(engine_name)
	_pump_queue()


func _process(_delta: float) -> void:
	if backend_kind == "none":
		return

	if backend_kind == "web" and not is_ready and _web_initialized:
		if bool(JavaScriptBridge.eval("window.ChessStockfish.isReady()")):
			_mark_ready("Stockfish 19 (WASM)")
		else:
			var err_s := str(JavaScriptBridge.eval("window.ChessStockfish.hasError()"))
			if err_s != "":
				_set_error("Web Worker error: %s" % err_s)
				return

	var lines := _drain_lines()
	for line in lines:
		_handle_uci_line(line)

	if backend_kind == "native":
		_mutex.lock()
		var exited := _native_exited
		var err_lines := _stderr_queue.duplicate()
		_stderr_queue.clear()
		_mutex.unlock()
		if exited and not _is_shutting_down():
			var detail := (" (%s)" % " | ".join(err_lines)) if not err_lines.is_empty() else ""
			_set_error("Stockfish process exited unexpectedly at %s%s" % [resolved_binary_path, detail])
			return

	# Safety timeout on active search so callers never hang indefinitely
	if not _active_req.is_empty():
		var timeout_ms: int = int(_active_req.get("timeout_ms", 6000))
		if Time.get_ticks_msec() - _active_start_ms > timeout_ms:
			_awaiting_stop = true
			_awaiting_readyok = false
			_stop_sent_ms = Time.get_ticks_msec()
			_send_raw("stop")
			_finish_active_request(false, "", false)
	elif _awaiting_stop or _awaiting_readyok:
		# Fallback if engine crashed/never responds after stop -> bestmove -> isready -> readyok
		if Time.get_ticks_msec() - _stop_sent_ms > 2000:
			_awaiting_stop = false
			_awaiting_readyok = false
			_busy = false
			_pump_queue()


func _handle_uci_line(line: String) -> void:
	if line.begins_with("id name "):
		engine_name = line.substr(8).strip_edges()
	elif line == "uciok":
		_mark_ready(engine_name)
	elif _awaiting_stop:
		# First wait for the stopped search to emit its bestmove, then sync with isready/readyok
		if line.begins_with("bestmove "):
			_awaiting_stop = false
			_awaiting_readyok = true
			_stop_sent_ms = Time.get_ticks_msec()
			_send_raw("isready")
		return
	elif _awaiting_readyok:
		if line == "readyok":
			_awaiting_readyok = false
			_busy = false
			_pump_queue()
		return
	elif line.begins_with("info ") and not _active_req.is_empty():
		_parse_info_line(line)
	elif line.begins_with("bestmove ") and not _active_req.is_empty():
		var parts := line.split(" ", false)
		var bm := parts[1] if parts.size() >= 2 else ""
		_finish_active_request(bm != "" and bm != "(none)", bm)


func _parse_info_line(line: String) -> void:
	if not line.contains(" pv ") or not line.contains(" score "):
		return
	var tokens := line.split(" ", false)
	var multipv := 1
	var depth := 0
	var cp := 0
	var mate := 0
	var pv_start := -1

	var i := 0
	while i < tokens.size():
		var tok := tokens[i]
		if tok == "lowerbound" or tok == "upperbound":
			return
		elif tok == "depth" and i + 1 < tokens.size():
			depth = int(tokens[i + 1])
			i += 2
		elif tok == "multipv" and i + 1 < tokens.size():
			multipv = int(tokens[i + 1])
			i += 2
		elif tok == "score" and i + 2 < tokens.size():
			if tokens[i + 1] == "cp":
				cp = int(tokens[i + 2])
				mate = 0
			elif tokens[i + 1] == "mate":
				mate = int(tokens[i + 2])
				cp = (10000 - absi(mate) * 10) if mate > 0 else -(10000 - absi(mate) * 10)
			i += 3
		elif tok == "pv":
			pv_start = i + 1
			break
		else:
			i += 1

	if pv_start == -1 or pv_start >= tokens.size():
		return
	var pv_moves: PackedStringArray = PackedStringArray()
	for j in range(pv_start, tokens.size()):
		pv_moves.append(tokens[j])

	_active_lines[multipv] = {
		"multipv": multipv,
		"uci": pv_moves[0],
		"cp": cp,
		"mate": mate,
		"depth": depth,
		"pv": pv_moves
	}


static func dedupe_multipv_lines(raw_lines: Array) -> Array:
	var best_by_uci: Dictionary = {}
	for ln in raw_lines:
		var uci := String(ln.get("uci", ""))
		if uci == "":
			continue
		if not best_by_uci.has(uci):
			best_by_uci[uci] = ln
		else:
			var prev: Dictionary = best_by_uci[uci]
			var cur_d := int(ln.get("depth", 0))
			var prev_d := int(prev.get("depth", 0))
			if cur_d > prev_d or (cur_d == prev_d and int(ln.get("multipv", 999)) < int(prev.get("multipv", 999))):
				best_by_uci[uci] = ln
	var deduped: Array = best_by_uci.values()
	deduped.sort_custom(func(a, b):
		var ca := int(a.get("cp", 0))
		var cb := int(b.get("cp", 0))
		if ca != cb:
			return ca > cb
		return int(a.get("multipv", 999)) < int(b.get("multipv", 999))
	)
	return deduped


func _finish_active_request(ok: bool, bestmove: String, pump_next: bool = true) -> void:
	var req := _active_req
	_active_req = {}
	if pump_next:
		_busy = false

	var raw_lines: Array = []
	var keys := _active_lines.keys()
	keys.sort()
	for k in keys:
		raw_lines.append(_active_lines[k])
	_active_lines.clear()
	var sorted_lines := dedupe_multipv_lines(raw_lines)

	if bestmove == "" and not sorted_lines.is_empty():
		bestmove = String(sorted_lines[0]["uci"])
		ok = (bestmove != "")

	var result := {
		"ok": ok,
		"bestmove": bestmove,
		"lines": sorted_lines,
		"engine": engine_name
	}
	var cb: Callable = req["resolve"]
	if cb.is_valid():
		cb.call(result)
	if pump_next:
		_pump_queue()


func cancel_queued_tag(tag: String) -> void:
	if tag == "" or _request_queue.is_empty():
		return
	var kept: Array = []
	for req in _request_queue:
		if String(req.get("tag", "")) == tag:
			var cb: Callable = req["resolve"]
			if cb.is_valid():
				cb.call({"ok": false, "bestmove": "", "lines": [], "engine": engine_name, "cancelled": true})
		else:
			kept.append(req)
	_request_queue = kept


func _enqueue_request(req: Dictionary) -> void:
	var tag := String(req.get("tag", ""))
	if tag != "":
		cancel_queued_tag(tag)
	if bool(req.get("high_priority", false)):
		var insert_idx := _request_queue.size()
		for i in range(_request_queue.size()):
			if not bool(_request_queue[i].get("high_priority", false)):
				insert_idx = i
				break
		_request_queue.insert(insert_idx, req)
	else:
		_request_queue.append(req)
	_pump_queue()


## Marks a new game so Stockfish clears its transposition table cleanly before the next search.
func new_game() -> void:
	_pending_new_game = true


func _fail_all_pending() -> void:
	if not _active_req.is_empty():
		_finish_active_request(false, "")
	while not _request_queue.is_empty():
		var req: Dictionary = _request_queue.pop_front()
		var cb: Callable = req["resolve"]
		if cb.is_valid():
			cb.call({"ok": false, "bestmove": "", "lines": [], "engine": ""})


func _pump_queue() -> void:
	if _busy or not is_ready or _request_queue.is_empty():
		return
	_busy = true
	_active_req = _request_queue.pop_front()
	_active_lines.clear()
	_active_start_ms = Time.get_ticks_msec()

	if _pending_new_game:
		_pending_new_game = false
		_send_raw("ucinewgame")

	var limit_strength: bool = bool(_active_req.get("limit_strength", false))
	var uci_elo: int = int(_active_req.get("uci_elo", 1500))
	var multipv: int = maxi(1, int(_active_req.get("multipv", 1)))
	var fen: String = String(_active_req.get("fen", ""))
	var movetime_ms: int = maxi(20, int(_active_req.get("movetime_ms", 120)))
	var depth_cap: int = int(_active_req.get("depth_cap", 0))
	var searchmoves: PackedStringArray = _active_req.get("searchmoves", PackedStringArray())

	_send_raw("setoption name MultiPV value %d" % multipv)
	if limit_strength:
		_send_raw("setoption name UCI_LimitStrength value true")
		_send_raw("setoption name UCI_Elo value %d" % clampi(uci_elo, 1320, 3190))
	else:
		_send_raw("setoption name UCI_LimitStrength value false")

	_send_raw("position fen %s" % fen)
	var go_cmd := "go depth %d movetime %d" % [depth_cap, movetime_ms] if depth_cap > 0 else "go movetime %d" % movetime_ms
	if not searchmoves.is_empty():
		go_cmd += " searchmoves " + " ".join(searchmoves)
	_send_raw(go_cmd)


## Wait for Stockfish to finish UCI handshake (non-blocking, aborts early on explicit error)
func wait_until_ready(max_wait_ms: int = 12000) -> bool:
	if is_ready:
		return true
	if backend_kind == "none" or last_error != "":
		return false
	var start := Time.get_ticks_msec()
	while not is_ready and backend_kind != "none" and last_error == "" and Time.get_ticks_msec() - start < max_wait_ms:
		await get_tree().process_frame
	if not is_ready and last_error == "":
		last_error = "Timed out waiting for Stockfish 19 startup (%dms)." % max_wait_ms
	return is_ready


## Full-strength Stockfish analysis (used for Hints, Win Chance, MultiPV Rankings, searchmoves, and Guided Review)
func analyze_position(fen: String, movetime_ms: int = 120, multipv: int = 1, depth_cap: int = 0, searchmoves: PackedStringArray = PackedStringArray(), timeout_override_ms: int = 0, tag: String = "", high_priority: bool = false) -> Dictionary:
	if not await wait_until_ready():
		return {"ok": false, "bestmove": "", "lines": [], "engine": ""}
	var holder := {"done": false, "result": {}}
	var req := {
		"fen": fen,
		"movetime_ms": movetime_ms,
		"multipv": multipv,
		"depth_cap": depth_cap,
		"searchmoves": searchmoves,
		"limit_strength": false,
		"tag": tag,
		"high_priority": high_priority,
		"timeout_ms": timeout_override_ms if timeout_override_ms > 0 else maxi(4000, movetime_ms + 3000),
		"resolve": func(res: Dictionary):
			holder["result"] = res
			holder["done"] = true
	}
	_enqueue_request(req)
	while not holder["done"]:
		await get_tree().process_frame
	return holder["result"]


## Smoothly interpolated MultiPV sampling parameters for ratings below Stockfish's native UCI_Elo floor (1320)
static func sub_native_elo_params(elo: int) -> Dictionary:
	const ANCHORS := [
		{"elo": 400.0, "temp": 290.0, "max_drop": 680.0, "multipv": 16.0, "depth": 4.0},
		{"elo": 550.0, "temp": 220.0, "max_drop": 540.0, "multipv": 14.0, "depth": 4.0},
		{"elo": 750.0, "temp": 140.0, "max_drop": 380.0, "multipv": 12.0, "depth": 5.0},
		{"elo": 950.0, "temp": 75.0, "max_drop": 240.0, "multipv": 9.0, "depth": 6.0},
		{"elo": 1150.0, "temp": 38.0, "max_drop": 145.0, "multipv": 6.0, "depth": 6.0},
		{"elo": 1319.0, "temp": 18.0, "max_drop": 80.0, "multipv": 4.0, "depth": 7.0},
	]
	var e := clampf(float(elo), 400.0, 1319.0)
	for i in range(ANCHORS.size() - 1):
		var a: Dictionary = ANCHORS[i]
		var b: Dictionary = ANCHORS[i + 1]
		if e <= float(b["elo"]):
			var t := (e - float(a["elo"])) / maxf(1.0, float(b["elo"]) - float(a["elo"]))
			return {
				"temp": lerpf(float(a["temp"]), float(b["temp"]), t),
				"max_drop": lerpf(float(a["max_drop"]), float(b["max_drop"]), t),
				"multipv": maxi(2, int(round(lerpf(float(a["multipv"]), float(b["multipv"]), t)))),
				"depth_cap": maxi(4, int(round(lerpf(float(a["depth"]), float(b["depth"]), t)))),
			}
	var last: Dictionary = ANCHORS[ANCHORS.size() - 1]
	return {
		"temp": float(last["temp"]),
		"max_drop": float(last["max_drop"]),
		"multipv": int(last["multipv"]),
		"depth_cap": int(last["depth"]),
	}


## Calibrated Elo move selection via Stockfish 19
## - Elo >= 3200: full unrestricted engine strength (UCI_LimitStrength = false)
## - Elo 1320..3190: native UCI_LimitStrength + UCI_Elo
## - Elo < 1320: shallow MultiPV candidate sampling with smoothly interpolated Elo drop cap & temperature
func pick_move_for_elo(fen: String, elo: int, style: String = "balanced") -> Dictionary:
	if not await wait_until_ready():
		return {"ok": false, "bestmove": "", "lines": [], "engine": ""}

	var is_max_strength := (elo >= 3200)
	var use_native_elo := (elo >= 1320)
	var sub_params := {} if use_native_elo else sub_native_elo_params(elo)
	var movetime := 350 if is_max_strength else (280 if elo >= 2400 else (220 if elo >= 1600 else 160))
	var multipv := 1 if use_native_elo else int(sub_params["multipv"])
	var depth_cap := 0 if use_native_elo else int(sub_params["depth_cap"])

	var holder := {"done": false, "result": {}}
	var req := {
		"fen": fen,
		"movetime_ms": movetime,
		"multipv": multipv,
		"depth_cap": depth_cap,
		"limit_strength": use_native_elo and not is_max_strength,
		"uci_elo": clampi(elo, 1320, 3190),
		"tag": "bot_move",
		"high_priority": true,
		"timeout_ms": 8000,
		"resolve": func(res: Dictionary):
			holder["result"] = res
			holder["done"] = true
	}
	_enqueue_request(req)
	while not holder["done"]:
		await get_tree().process_frame

	var res: Dictionary = holder["result"]
	if not bool(res.get("ok", false)):
		return res

	if use_native_elo or res["lines"].size() <= 1:
		return res

	# Sort candidate lines by true centipawn score descending (guards against partial-depth iterations)
	var lines: Array = res["lines"].duplicate()
	lines.sort_custom(func(a, b): return int(a["cp"]) > int(b["cp"]))

	var temp: float = float(sub_params["temp"])
	var max_drop: float = float(sub_params["max_drop"])
	if style == "solid":
		temp *= 0.85
		max_drop *= 0.85
	elif style == "aggressive" or style == "tricky":
		temp *= 1.12

	var max_cp := float(lines[0]["cp"])
	var candidates: Array = []
	for ln in lines:
		if max_cp - float(ln["cp"]) <= max_drop:
			candidates.append(ln)
	if candidates.is_empty():
		candidates.append(lines[0])

	var weights: Array[float] = []
	var total := 0.0
	for ln in candidates:
		var diff := clampf((float(ln["cp"]) - max_cp) / temp, -12.0, 0.0)
		var w := exp(diff)
		weights.append(w)
		total += w

	var r := randf() * total
	var chosen_uci := String(candidates[0]["uci"])
	for i in range(candidates.size()):
		r -= weights[i]
		if r <= 0.0:
			chosen_uci = String(candidates[i]["uci"])
			break

	res["bestmove"] = chosen_uci
	return res


func shutdown() -> void:
	_awaiting_stop = false
	_awaiting_readyok = false
	if backend_kind == "web":
		if Engine.has_singleton("JavaScriptBridge"):
			JavaScriptBridge.eval("window.ChessStockfish && window.ChessStockfish.shutdown()")
	if backend_kind == "native" or _reader_thread != null or _pid != -1:
		_cleanup_native_process(backend_kind == "native")
	backend_kind = "none"
	is_ready = false
	_busy = false
	_fail_all_pending()
