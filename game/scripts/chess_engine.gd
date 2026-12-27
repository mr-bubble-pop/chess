class_name ChessEngine
extends RefCounted
## Chess Rules, FEN/SAN/Opening Library, Stockfish Review & Probability Helpers
## Licensed under the GNU General Public License v3.0 (GPLv3).

const FILES := "abcdefgh"
const PIECE_NAMES := {
	"p": "Pawn", "n": "Knight", "b": "Bishop",
	"r": "Rook", "q": "Queen", "k": "King"
}

## Curated Opening Library — Opponent plays along when selected in "Learn Openings"!
const OPENINGS := [
	{
		"id": "italian",
		"eco": "C50",
		"side": "w",
		"category": "Classic",
		"name": "Italian Game",
		"summary": "Claim the center, bring out your Knight and Bishop, and castle quickly.",
		"moves": ["e2e4", "e7e5", "g1f3", "b8c6", "f1c4", "f8c5", "c2c3", "g8f6", "d2d4", "e5d4"]
	},
	{
		"id": "london",
		"eco": "D02",
		"side": "w",
		"category": "Solid",
		"name": "London System",
		"summary": "Build a sturdy pawn pyramid with your dark Bishop active outside the chain.",
		"moves": ["d2d4", "d7d5", "c1f4", "g8f6", "e2e3", "e7e6", "g1f3", "f8d6", "f4g3", "e8g8"]
	},
	{
		"id": "queens_gambit",
		"eco": "D06",
		"side": "w",
		"category": "Classic",
		"name": "Queen's Gambit",
		"summary": "Offer your side pawn to win strong control over the middle of the board.",
		"moves": ["d2d4", "d7d5", "c2c4", "e7e6", "b1c3", "g8f6", "c1g5", "f8e7", "e2e3", "e8g8"]
	},
	{
		"id": "ruy_lopez",
		"eco": "C65",
		"side": "w",
		"category": "Classic",
		"name": "Ruy Lopez (Spanish)",
		"summary": "Put long-term pressure on the defender of Black's center pawn.",
		"moves": ["e2e4", "e7e5", "g1f3", "b8c6", "f1b5", "a7a6", "b5a4", "g8f6", "e1g1", "f8e7"]
	},
	{
		"id": "sicilian",
		"eco": "B20",
		"side": "b",
		"category": "Tactical",
		"name": "Sicilian Defense",
		"summary": "Sharp asymmetric battle packed with tactical chances for both sides.",
		"moves": ["e2e4", "c7c5", "g1f3", "d7d6", "d2d4", "c5d4", "f3d4", "g8f6", "b1c3", "a7a6"]
	},
	{
		"id": "french",
		"eco": "C00",
		"side": "b",
		"category": "Solid",
		"name": "French Defense",
		"summary": "Build a resilient pawn chain and counterattack the center later.",
		"moves": ["e2e4", "e7e6", "d2d4", "d7d5", "b1c3", "g8f6", "e4e5", "f6d7", "f2f4", "c7c5"]
	},
	{
		"id": "caro_kann",
		"eco": "B12",
		"side": "b",
		"category": "Solid",
		"name": "Caro-Kann Defense",
		"summary": "Calm, reliable fortress structure that stays rock-solid into the endgame.",
		"moves": ["e2e4", "c7c6", "d2d4", "d7d5", "b1c3", "d5e4", "c3e4", "c8f5", "e4g3", "f5g6"]
	},
	{
		"id": "scotch",
		"eco": "C45",
		"side": "w",
		"category": "Tactical",
		"name": "Scotch Game",
		"summary": "Break open the center immediately on move three for lively piece play.",
		"moves": ["e2e4", "e7e5", "g1f3", "b8c6", "d2d4", "e5d4", "f3d4", "f8c5", "c1e3", "d8f6"]
	},
	{
		"id": "kings_gambit",
		"eco": "C33",
		"side": "w",
		"category": "Tactical",
		"name": "King's Gambit",
		"summary": "Fearless classic gambit sacrificing a pawn for a roaring kingside attack.",
		"moves": ["e2e4", "e7e5", "f2f4", "e5f4", "g1f3", "g7g5", "f1c4", "f8g7"]
	},
	{
		"id": "vienna",
		"eco": "C25",
		"side": "w",
		"category": "Tactical",
		"name": "Vienna Game",
		"summary": "Develop your Queen's Knight early to launch flexible kingside strikes.",
		"moves": ["e2e4", "e7e5", "b1c3", "g8f6", "f2f4", "d7d5", "f4e5", "f6e4"]
	},
	{
		"id": "kings_indian",
		"eco": "E60",
		"side": "b",
		"category": "Counterattack",
		"name": "King's Indian Setup",
		"summary": "Tuck your Bishop onto the long diagonal and prepare a dynamic counterattack.",
		"moves": ["d2d4", "g8f6", "c2c4", "g7g6", "b1c3", "f8g7", "e2e4", "d7d6", "g1f3", "e8g8"]
	},
	{
		"id": "evans_gambit",
		"eco": "C51",
		"side": "w",
		"category": "Tactical",
		"name": "Evans Gambit",
		"summary": "Sacrifice a wing pawn in the Italian Game for lightning-fast development.",
		"moves": ["e2e4", "e7e5", "g1f3", "b8c6", "f1c4", "f8c5", "b2b4", "c5b4", "c2c3", "b4a5"]
	},
	{
		"id": "scandinavian",
		"eco": "B01",
		"side": "b",
		"category": "Counterattack",
		"name": "Scandinavian Defense",
		"summary": "Challenge White's center pawn immediately on the very first turn.",
		"moves": ["e2e4", "d7d5", "e4d5", "d8d5", "b1c3", "d5a5", "d2d4", "g8f6"]
	},
	{
		"id": "four_knights",
		"eco": "C47",
		"side": "w",
		"category": "Classic",
		"name": "Four Knights Game",
		"summary": "Bring all four Knights out cleanly for balanced, beginner-friendly chess.",
		"moves": ["e2e4", "e7e5", "g1f3", "b8c6", "b1c3", "g8f6", "f1b5", "f8b4"]
	}
]

var board: Array = []
var turn: String = "w"
var castling: String = "KQkq"
var ep: int = -1
var halfmove: int = 0
var fullmove: int = 1
var history: Array = []


func _init() -> void:
	reset()


func reset() -> void:
	load_fen("rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1")
	history.clear()


func load_fen(fen: String) -> void:
	var parts := fen.strip_edges().split(" ", false)
	if parts.is_empty():
		return
	var rows := parts[0].split("/")
	if rows.size() != 8:
		return
	board.clear()
	board.resize(64)
	for r in range(8):
		var c := 0
		for i in range(rows[r].length()):
			if c >= 8:
				break
			var ch := rows[r].substr(i, 1)
			if ch >= "1" and ch <= "8":
				c += int(ch)
			else:
				var col := "w" if ch == ch.to_upper() else "b"
				board[r * 8 + c] = {"color": col, "type": ch.to_lower()}
				c += 1
	turn = parts[1] if parts.size() > 1 else "w"
	castling = parts[2] if parts.size() > 2 else "-"
	ep = sq_to_idx(parts[3]) if (parts.size() > 3 and parts[3] != "-") else -1
	halfmove = int(parts[4]) if parts.size() > 4 else 0
	fullmove = int(parts[5]) if parts.size() > 5 else 1


func to_fen() -> String:
	var rows: PackedStringArray = PackedStringArray()
	for r in range(8):
		var empty := 0
		var row_str := ""
		for c in range(8):
			var p = board[r * 8 + c]
			if p == null:
				empty += 1
			else:
				if empty > 0:
					row_str += str(empty)
					empty = 0
				var ch: String = p["type"]
				row_str += ch.to_upper() if p["color"] == "w" else ch
		if empty > 0:
			row_str += str(empty)
		rows.append(row_str)
	var cast := castling if castling != "" else "-"
	var ep_str := idx_to_sq(ep) if ep != -1 else "-"
	return "%s %s %s %s %d %d" % ["/".join(rows), turn, cast, ep_str, halfmove, fullmove]


func find_legal_move_uci(uci: String) -> Dictionary:
	if uci.length() < 4:
		return {}
	var f := sq_to_idx(uci.substr(0, 2))
	var t := sq_to_idx(uci.substr(2, 2))
	if f == -1 or t == -1:
		return {}
	var promo := uci.substr(4, 1).to_lower() if uci.length() >= 5 else ""
	var fallback: Dictionary = {}
	for m in legal_moves():
		if m["from"] == f and m["to"] == t:
			var mp: String = String(m.get("promo", ""))
			if promo == "":
				if mp == "" or mp == "q":
					return m.duplicate()
				if fallback.is_empty():
					fallback = m.duplicate()
			elif mp == promo:
				return m.duplicate()
			elif mp != "" and fallback.is_empty():
				fallback = m.duplicate()
				fallback["promo"] = promo
	return fallback


func probabilities_from_uci_lines(lines: Array, has_anchor_cp: bool = false, anchor_cp: int = 0) -> Dictionary:
	if lines.is_empty():
		return {"piece_pct": {}, "piece_qual": {}, "move_pct": {}, "move_qual": {}}

	var seen_uci: Dictionary = {}
	var valid: Array = []
	for ln in lines:
		var uci := String(ln.get("uci", ""))
		if uci == "" or seen_uci.has(uci):
			continue
		var mv := find_legal_move_uci(uci)
		if not mv.is_empty():
			seen_uci[uci] = true
			valid.append({"move": mv, "cp": int(ln.get("cp", 0))})
	if valid.is_empty():
		return {"piece_pct": {}, "piece_qual": {}, "move_pct": {}, "move_qual": {}}
	valid.sort_custom(func(a, b): return int(a["cp"]) > int(b["cp"]))

	var max_cp := float(valid[0]["cp"])
	var qual_ref_cp := maxf(max_cp, float(anchor_cp)) if has_anchor_cp else max_cp
	var weights: Array[float] = []
	var total_w := 0.0
	for item in valid:
		var w := exp(clampf((float(item["cp"]) - max_cp) / 70.0, -14.0, 0.0))
		weights.append(w)
		total_w += w

	var piece_pct: Dictionary = {}
	var piece_qual: Dictionary = {}
	var move_pct: Dictionary = {}
	var move_qual: Dictionary = {}

	for i in range(valid.size()):
		var mv: Dictionary = valid[i]["move"]
		var from_sq: int = mv["from"]
		var to_sq: int = mv["to"]
		var pct := maxi(1, int(round((weights[i] / maxf(0.0001, total_w)) * 100.0)))
		var cp_diff := maxf(0.0, qual_ref_cp - float(valid[i]["cp"]))
		var qual := clampf(1.0 - cp_diff / 220.0, 0.0, 1.0)
		var key := "%d_%d" % [from_sq, to_sq]
		if not move_pct.has(key) or pct > int(move_pct[key]):
			move_pct[key] = pct
			move_qual[key] = qual
		if not piece_pct.has(from_sq) or pct > int(piece_pct[from_sq]):
			piece_pct[from_sq] = pct
			piece_qual[from_sq] = qual

	return {
		"piece_pct": piece_pct,
		"piece_qual": piece_qual,
		"move_pct": move_pct,
		"move_qual": move_qual
	}


## Builds a Stockfish-powered Guided Review from per-ply Stockfish evaluations.
## sf_evals[i] corresponds to the position BEFORE history[i]:
##   {"ok": bool, "best_uci": String, "cp": int (side-to-move), "mate": int}
## sf_evals[history.size()] corresponds to the final position AFTER the last move.
## When both_sides is true (Pass and Play), evaluates both White and Black moves.
func build_review_from_stockfish(player_color: String, sf_evals: Array, both_sides: bool = false) -> Dictionary:
	if history.size() < 2 or sf_evals.size() < history.size() + 1:
		return {
			"ok": false,
			"accuracy": -1,
			"moments": [],
			"summary": "Play at least 2 moves to generate a Stockfish game review."
		}

	var sim := ChessEngine.new()
	var candidates: Array = []
	var acc_sum := 0.0
	var analyzed_plies := 0
	var white_acc_sum := 0.0
	var white_plies := 0
	var black_acc_sum := 0.0
	var black_plies := 0

	for i in range(history.size()):
		var h: Dictionary = history[i]
		var mover_color := "w" if (i % 2 == 0) else "b"
		var mover_label := "White" if mover_color == "w" else "Black"
		var is_target := both_sides or (mover_color == player_color)
		var state_before := sim.clone_state()
		var best_mv: Dictionary = {}
		var best_san := ""
		var best_plain := ""
		var ev_before: Dictionary = sf_evals[i]
		var ev_after: Dictionary = sf_evals[i + 1]

		if is_target and bool(ev_before.get("ok", false)):
			best_mv = sim.find_legal_move_uci(String(ev_before.get("best_uci", "")))
			if not best_mv.is_empty():
				best_san = sim.format_san(best_mv, sim.legal_moves())
				best_plain = describe_move_plain(best_mv)

		sim.make_move(h["from"], h["to"], h.get("promo", ""))
		var state_after := sim.clone_state()

		if is_target:
			var st_after := sim.game_status()
			var ok_before: bool = bool(ev_before.get("ok", false))
			var ok_after: bool = bool(ev_after.get("ok", false)) or bool(st_after.get("over", false))
			if not ok_before or not ok_after:
				continue
			# ev_before["cp"] is from mover's perspective; ev_after["cp"] is from opponent's perspective -> negate!
			var cp_before := int(ev_before.get("cp", 0))
			var cp_after := -int(ev_after.get("cp", 0))
			if st_after["over"] and st_after["type"] == "checkmate":
				cp_after = 10000
			elif st_after["over"]:
				cp_after = 0

			var win_before := cp_to_win_pct(cp_before)
			var win_after := cp_to_win_pct(cp_after)
			var win_loss := maxf(0.0, win_before - win_after)
			var cp_loss := maxi(0, cp_before - cp_after)
			var move_acc := clampf(103.1668 * exp(-0.04354 * win_loss) - 3.1669, 10.0, 100.0)
			acc_sum += move_acc
			analyzed_plies += 1
			if mover_color == "w":
				white_acc_sum += move_acc
				white_plies += 1
			else:
				black_acc_sum += move_acc
				black_plies += 1

			var move_num := int(i / 2) + 1
			var plain_played: String = h.get("plain", describe_move_plain(h))
			var played_was_best: bool = (
				not best_mv.is_empty()
				and best_mv["from"] == h["from"]
				and best_mv["to"] == h["to"]
				and String(best_mv.get("promo", "")) == String(h.get("promo", ""))
			)

			var priority := 0
			var tag := ""
			var badge_color := Color(0.22, 0.78, 0.52)
			var coach_msg := ""
			var show_better := false

			if h["san"].contains("#"):
				priority = 100
				tag = "CHECKMATE FINISH"
				badge_color = Color(0.24, 0.88, 0.86)
				coach_msg = ("%s sealed every escape square with %s!" % [mover_label, plain_played]) if both_sides else ("Clinical finish! %s sealed every escape square." % plain_played)
			elif win_loss >= 20.0 and not played_was_best and not best_mv.is_empty():
				priority = 95
				tag = "BLUNDER"
				badge_color = Color(0.95, 0.34, 0.30)
				coach_msg = ("%s's %s swung the game sharply. The blue arrow (%s) was much safer." % [mover_label, plain_played, best_plain]) if both_sides else ("%s swung the game sharply. The blue arrow (%s) kept you much safer here." % [plain_played, best_plain])
				show_better = true
			elif win_loss >= 10.0 and not played_was_best and not best_mv.is_empty():
				priority = 80
				tag = "BETTER OPTION AVAILABLE"
				badge_color = Color(0.96, 0.58, 0.24)
				coach_msg = ("For %s, instead of %s, the blue arrow (%s) kept a stronger position." % [mover_label, plain_played, best_plain]) if both_sides else ("Instead of %s, check the blue arrow: %s kept a stronger position." % [plain_played, best_plain])
				show_better = true
			elif (played_was_best or cp_loss <= 15) and (h["capture"] != null or h["san"].contains("+") or win_after >= 65.0):
				priority = 72
				tag = "GREAT MOVE"
				badge_color = Color(0.26, 0.76, 0.98)
				coach_msg = ("Great move by %s! %s put real pressure on the board." % [mover_label, plain_played]) if both_sides else ("Great move! %s put real pressure on your opponent." % plain_played)
			elif i <= 1:
				priority = 50
				tag = "OPENING START"
				badge_color = Color(0.94, 0.74, 0.26)
				coach_msg = ("Solid start for %s with %s." % [mover_label, plain_played]) if both_sides else ("Solid start with %s — developing smoothly into the game." % plain_played)

			if priority > 0:
				var turn_prefix := ("Turn %d (%s)  |  %s" % [move_num, mover_label, h["san"]]) if both_sides else ("Turn %d  |  %s" % [move_num, h["san"]])
				candidates.append({
					"ply": i + 1,
					"priority": priority,
					"tag": tag,
					"color": badge_color,
					"coach_msg": coach_msg,
					"notation": turn_prefix + ("  (Best: %s)" % best_san if show_better and best_san != "" else ""),
					"from": h["from"],
					"to": h["to"],
					"arrow_from": best_mv["from"] if show_better else h["from"],
					"arrow_to": best_mv["to"] if show_better else h["to"],
					"arrow_blue": show_better,
					"state": state_before if show_better else state_after
				})

	if analyzed_plies == 0:
		return {
			"ok": false,
			"accuracy": -1,
			"moments": [],
			"summary": "Stockfish could not evaluate any positions in this game. Please try again."
		}

	candidates.sort_custom(func(a, b): return a["priority"] > b["priority"])
	var moments: Array = candidates.slice(0, mini(5, candidates.size()))
	moments.sort_custom(func(a, b): return a["ply"] < b["ply"])

	var accuracy := int(round(acc_sum / float(analyzed_plies)))
	var summary_text := "Analyzed %d %s — walked through %d key %s." % [analyzed_plies, "move" if analyzed_plies == 1 else "moves", moments.size(), "moment" if moments.size() == 1 else "moments"]
	var res := {
		"ok": true,
		"accuracy": accuracy,
		"moments": moments,
		"summary": summary_text
	}
	if both_sides:
		var w_acc := int(round(white_acc_sum / float(white_plies))) if white_plies > 0 else -1
		var b_acc := int(round(black_acc_sum / float(black_plies))) if black_plies > 0 else -1
		res["white_accuracy"] = w_acc
		res["black_accuracy"] = b_acc
		if w_acc >= 0 and b_acc >= 0:
			res["summary"] = "White %d%%  |  Black %d%% accuracy across %d moves (%d key %s)." % [w_acc, b_acc, analyzed_plies, moments.size(), "moment" if moments.size() == 1 else "moments"]
	return res


func clone_state() -> Dictionary:
	var b_copy: Array = []
	b_copy.resize(64)
	for i in range(64):
		b_copy[i] = board[i].duplicate() if board[i] != null else null
	return {
		"board": b_copy,
		"turn": turn,
		"castling": castling,
		"ep": ep,
		"halfmove": halfmove,
		"fullmove": fullmove
	}


func restore_state(st: Dictionary) -> void:
	board.clear()
	board.resize(64)
	for i in range(64):
		var p = st["board"][i]
		board[i] = p.duplicate() if p != null else null
	turn = st["turn"]
	castling = st["castling"]
	ep = st["ep"]
	halfmove = st["halfmove"]
	fullmove = st["fullmove"]


static func sq_to_idx(sq: String) -> int:
	if sq.length() < 2:
		return -1
	var f := FILES.find(sq.substr(0, 1))
	var r_ch := sq.substr(1, 1)
	if f == -1 or r_ch < "1" or r_ch > "8":
		return -1
	var r := 8 - int(r_ch)
	return r * 8 + f


func _has_legal_ep_capture() -> bool:
	if ep == -1:
		return false
	var ep_r := int(ep / 8)
	var ep_c := ep % 8
	var pawn_r := ep_r + (1 if turn == "w" else -1)
	if pawn_r < 0 or pawn_r >= 8:
		return false
	var enemy := "b" if turn == "w" else "w"
	for dc: int in [-1, 1]:
		var pc: int = ep_c + dc
		if pc < 0 or pc >= 8:
			continue
		var from_sq := pawn_r * 8 + pc
		var p = board[from_sq]
		if p != null and p["color"] == turn and p["type"] == "p":
			var snap := clone_state()
			apply_move_raw({"from": from_sq, "to": ep, "piece": p, "capture": {"color": enemy, "type": "p"}, "en_passant": true})
			var ok := not in_check(turn)
			restore_state(snap)
			if ok:
				return true
	return false


func position_key() -> String:
	var fen_parts := to_fen().split(" ")
	if fen_parts.size() >= 4:
		var ep_key := fen_parts[3] if _has_legal_ep_capture() else "-"
		return "%s %s %s %s" % [fen_parts[0], fen_parts[1], fen_parts[2], ep_key]
	return to_fen()


static func idx_to_sq(idx: int) -> String:
	var r := int(idx / 8)
	var c := idx % 8
	return FILES.substr(c, 1) + str(8 - r)


static func describe_move_plain(m: Dictionary) -> String:
	var castle: String = m.get("castle", "")
	if castle == "K" or castle == "k":
		return "Castle Kingside"
	if castle == "Q" or castle == "q":
		return "Castle Queenside"
	var p_name: String = PIECE_NAMES.get(m["piece"]["type"], "Piece")
	var to_sq := idx_to_sq(m["to"])
	if m.get("capture", null) != null:
		var cap_name: String = PIECE_NAMES.get(m["capture"]["type"], "piece")
		return "%s captures %s on %s" % [p_name, cap_name, to_sq]
	return "%s to %s" % [p_name, to_sq]


func find_king(color: String) -> int:
	for i in range(64):
		var p = board[i]
		if p != null and p["color"] == color and p["type"] == "k":
			return i
	return -1


func is_square_attacked(idx: int, by_color: String) -> bool:
	var r := int(idx / 8)
	var c := idx % 8

	var pawn_dir := 1 if by_color == "w" else -1
	for dc: int in [-1, 1]:
		var pr := r + pawn_dir
		var pc: int = c + dc
		if pr >= 0 and pr < 8 and pc >= 0 and pc < 8:
			var p = board[pr * 8 + pc]
			if p != null and p["color"] == by_color and p["type"] == "p":
				return true

	for d in [[-2,-1],[-2,1],[-1,-2],[-1,2],[1,-2],[1,2],[2,-1],[2,1]]:
		var nr: int = r + d[0]
		var nc: int = c + d[1]
		if nr >= 0 and nr < 8 and nc >= 0 and nc < 8:
			var p = board[nr * 8 + nc]
			if p != null and p["color"] == by_color and p["type"] == "n":
				return true

	for dr in range(-1, 2):
		for dc in range(-1, 2):
			if dr == 0 and dc == 0:
				continue
			var nr := r + dr
			var nc := c + dc
			if nr >= 0 and nr < 8 and nc >= 0 and nc < 8:
				var p = board[nr * 8 + nc]
				if p != null and p["color"] == by_color and p["type"] == "k":
					return true

	for d in [[-1,0],[1,0],[0,-1],[0,1]]:
		var nr: int = r + d[0]
		var nc: int = c + d[1]
		while nr >= 0 and nr < 8 and nc >= 0 and nc < 8:
			var p = board[nr * 8 + nc]
			if p != null:
				if p["color"] == by_color and (p["type"] == "r" or p["type"] == "q"):
					return true
				break
			nr += d[0]
			nc += d[1]

	for d in [[-1,-1],[-1,1],[1,-1],[1,1]]:
		var nr: int = r + d[0]
		var nc: int = c + d[1]
		while nr >= 0 and nr < 8 and nc >= 0 and nc < 8:
			var p = board[nr * 8 + nc]
			if p != null:
				if p["color"] == by_color and (p["type"] == "b" or p["type"] == "q"):
					return true
				break
			nr += d[0]
			nc += d[1]

	return false


func in_check(color: String = "") -> bool:
	var c := color if color != "" else turn
	var k := find_king(c)
	if k == -1:
		return false
	return is_square_attacked(k, "b" if c == "w" else "w")


func generate_pseudo_moves(color: String = "") -> Array:
	var c := color if color != "" else turn
	var enemy := "b" if c == "w" else "w"
	var moves: Array = []

	for i in range(64):
		var p = board[i]
		if p == null or p["color"] != c:
			continue
		var r := int(i / 8)
		var col := i % 8
		var ptype: String = p["type"]

		if ptype == "p":
			var dir := -1 if c == "w" else 1
			var start_rank := 6 if c == "w" else 1
			var promo_rank := 0 if c == "w" else 7
			var nr := r + dir
			if nr >= 0 and nr < 8:
				var one := nr * 8 + col
				if board[one] == null:
					if nr == promo_rank:
						for pr in ["q", "r", "b", "n"]:
							moves.append({"from": i, "to": one, "piece": p, "capture": null, "promo": pr})
					else:
						moves.append({"from": i, "to": one, "piece": p, "capture": null, "promo": ""})
					if r == start_rank:
						var two := (r + dir * 2) * 8 + col
						if board[two] == null:
							moves.append({"from": i, "to": two, "piece": p, "capture": null, "double_push": true})
				for dc: int in [-1, 1]:
					var nc: int = col + dc
					if nc < 0 or nc >= 8:
						continue
					var target: int = nr * 8 + nc
					if board[target] != null and board[target]["color"] == enemy:
						if nr == promo_rank:
							for pr in ["q", "r", "b", "n"]:
								moves.append({"from": i, "to": target, "piece": p, "capture": board[target], "promo": pr})
						else:
							moves.append({"from": i, "to": target, "piece": p, "capture": board[target], "promo": ""})
					elif target == ep:
						moves.append({"from": i, "to": target, "piece": p, "capture": {"color": enemy, "type": "p"}, "en_passant": true})
		elif ptype == "n":
			for d in [[-2,-1],[-2,1],[-1,-2],[-1,2],[1,-2],[1,2],[2,-1],[2,1]]:
				var nr: int = r + d[0]
				var nc: int = col + d[1]
				if nr >= 0 and nr < 8 and nc >= 0 and nc < 8:
					var t := nr * 8 + nc
					if board[t] == null or board[t]["color"] == enemy:
						moves.append({"from": i, "to": t, "piece": p, "capture": board[t]})
		elif ptype == "b" or ptype == "r" or ptype == "q":
			var dirs: Array = []
			if ptype == "b" or ptype == "q":
				dirs.append_array([[-1,-1],[-1,1],[1,-1],[1,1]])
			if ptype == "r" or ptype == "q":
				dirs.append_array([[-1,0],[1,0],[0,-1],[0,1]])
			for d in dirs:
				var nr: int = r + d[0]
				var nc: int = col + d[1]
				while nr >= 0 and nr < 8 and nc >= 0 and nc < 8:
					var t := nr * 8 + nc
					if board[t] == null:
						moves.append({"from": i, "to": t, "piece": p, "capture": null})
					else:
						if board[t]["color"] == enemy:
							moves.append({"from": i, "to": t, "piece": p, "capture": board[t]})
						break
					nr += d[0]
					nc += d[1]
		elif ptype == "k":
			for dr in range(-1, 2):
				for dc in range(-1, 2):
					if dr == 0 and dc == 0:
						continue
					var nr := r + dr
					var nc := col + dc
					if nr >= 0 and nr < 8 and nc >= 0 and nc < 8:
						var t := nr * 8 + nc
						if board[t] == null or board[t]["color"] == enemy:
							moves.append({"from": i, "to": t, "piece": p, "capture": board[t]})
			if c == "w" and i == 60 and not is_square_attacked(60, "b"):
				if castling.contains("K") and board[63] != null and board[63]["color"] == "w" and board[63]["type"] == "r" and board[61] == null and board[62] == null and not is_square_attacked(61, "b") and not is_square_attacked(62, "b"):
					moves.append({"from": 60, "to": 62, "piece": p, "capture": null, "castle": "K"})
				if castling.contains("Q") and board[56] != null and board[56]["color"] == "w" and board[56]["type"] == "r" and board[59] == null and board[58] == null and board[57] == null and not is_square_attacked(59, "b") and not is_square_attacked(58, "b"):
					moves.append({"from": 60, "to": 58, "piece": p, "capture": null, "castle": "Q"})
			elif c == "b" and i == 4 and not is_square_attacked(4, "w"):
				if castling.contains("k") and board[7] != null and board[7]["color"] == "b" and board[7]["type"] == "r" and board[5] == null and board[6] == null and not is_square_attacked(5, "w") and not is_square_attacked(6, "w"):
					moves.append({"from": 4, "to": 6, "piece": p, "capture": null, "castle": "k"})
				if castling.contains("q") and board[0] != null and board[0]["color"] == "b" and board[0]["type"] == "r" and board[3] == null and board[2] == null and board[1] == null and not is_square_attacked(3, "w") and not is_square_attacked(2, "w"):
					moves.append({"from": 4, "to": 2, "piece": p, "capture": null, "castle": "q"})
	return moves


func apply_move_raw(m: Dictionary) -> void:
	var moving = board[m["from"]]
	var is_capture: bool = (board[m["to"]] != null) or bool(m.get("en_passant", false))
	board[m["from"]] = null
	if m.get("en_passant", false):
		var cap_sq: int = m["to"] + 8 if moving["color"] == "w" else m["to"] - 8
		board[cap_sq] = null
	var promo: String = m.get("promo", "")
	board[m["to"]] = {"color": moving["color"], "type": promo} if promo != "" else moving

	var castle: String = m.get("castle", "")
	if castle == "K":
		board[61] = board[63]; board[63] = null
	elif castle == "Q":
		board[59] = board[56]; board[56] = null
	elif castle == "k":
		board[5] = board[7]; board[7] = null
	elif castle == "q":
		board[3] = board[0]; board[0] = null

	var cr := castling
	if m["from"] == 60 or m["to"] == 60:
		cr = cr.replace("K", "").replace("Q", "")
	if m["from"] == 4 or m["to"] == 4:
		cr = cr.replace("k", "").replace("q", "")
	if m["from"] == 63 or m["to"] == 63:
		cr = cr.replace("K", "")
	if m["from"] == 56 or m["to"] == 56:
		cr = cr.replace("Q", "")
	if m["from"] == 7 or m["to"] == 7:
		cr = cr.replace("k", "")
	if m["from"] == 0 or m["to"] == 0:
		cr = cr.replace("q", "")
	castling = cr if cr != "" else "-"

	if moving["type"] == "p" or is_capture:
		halfmove = 0
	else:
		halfmove += 1
	ep = (m["to"] + 8 if moving["color"] == "w" else m["to"] - 8) if m.get("double_push", false) else -1
	if turn == "b":
		fullmove += 1
	turn = "b" if turn == "w" else "w"


func legal_moves(color: String = "") -> Array:
	var c := color if color != "" else turn
	var pseudo := generate_pseudo_moves(c)
	var legal: Array = []
	for m in pseudo:
		var snap := clone_state()
		apply_move_raw(m)
		if not in_check(c):
			legal.append(m)
		restore_state(snap)
	return legal


func is_promotion_move(from_idx: int, to_idx: int) -> bool:
	var p = board[from_idx]
	if p == null or p["type"] != "p":
		return false
	var r := int(to_idx / 8)
	return (p["color"] == "w" and r == 0) or (p["color"] == "b" and r == 7)


func format_san(m: Dictionary, all_legal: Array) -> String:
	var castle: String = m.get("castle", "")
	var san := ""
	if castle == "K" or castle == "k":
		san = "O-O"
	elif castle == "Q" or castle == "q":
		san = "O-O-O"
	else:
		var p: Dictionary = m["piece"]
		if p["type"] != "p":
			san += p["type"].to_upper()
			var amb: Array = []
			for o in all_legal:
				if o["from"] != m["from"] and o["to"] == m["to"] and o["piece"]["type"] == p["type"]:
					amb.append(o)
			if amb.size() > 0:
				var same_file := false
				var same_rank := false
				for o in amb:
					if o["from"] % 8 == m["from"] % 8:
						same_file = true
					if int(o["from"] / 8) == int(m["from"] / 8):
						same_rank = true
				if not same_file:
					san += FILES.substr(m["from"] % 8, 1)
				elif not same_rank:
					san += str(8 - int(m["from"] / 8))
				else:
					san += FILES.substr(m["from"] % 8, 1) + str(8 - int(m["from"] / 8))
		elif m["capture"] != null:
			san += FILES.substr(m["from"] % 8, 1)
		if m["capture"] != null:
			san += "x"
		san += idx_to_sq(m["to"])
		if m.get("promo", "") != "":
			san += "=" + m["promo"].to_upper()

	var snap := clone_state()
	apply_move_raw(m)
	if in_check(turn):
		san += "#" if legal_moves(turn).size() == 0 else "+"
	restore_state(snap)
	return san


func make_move(from_idx: int, to_idx: int, promo_choice: String = "") -> Dictionary:
	var legal := legal_moves()
	var want_promo := promo_choice.to_lower()
	for m in legal:
		if m["from"] == from_idx and m["to"] == to_idx:
			var mp: String = String(m.get("promo", ""))
			if mp != "":
				var target_promo := want_promo if want_promo != "" else "q"
				if mp != target_promo:
					continue
			var chosen: Dictionary = m.duplicate(true)
			var pos_key_before := position_key()
			var san := format_san(chosen, legal)
			var prev := clone_state()
			apply_move_raw(chosen)
			chosen["san"] = san
			chosen["plain"] = describe_move_plain(chosen)
			chosen["prev"] = prev
			chosen["pos_key"] = pos_key_before
			chosen["uci"] = idx_to_sq(from_idx) + idx_to_sq(to_idx) + String(chosen.get("promo", ""))
			history.append(chosen)
			return chosen
	return {}


func make_move_uci(uci: String) -> Dictionary:
	if uci.length() < 4:
		return {}
	var promo := uci.substr(4, 1) if uci.length() >= 5 else ""
	return make_move(sq_to_idx(uci.substr(0, 2)), sq_to_idx(uci.substr(2, 2)), promo)


func undo() -> Dictionary:
	if history.is_empty():
		return {}
	var last: Dictionary = history.pop_back()
	restore_state(last["prev"])
	return last


func _is_insufficient_material() -> bool:
	var minors: Array = []
	for i in range(64):
		var p = board[i]
		if p == null or p["type"] == "k":
			continue
		if p["type"] == "p" or p["type"] == "r" or p["type"] == "q":
			return false
		minors.append({"color": p["color"], "type": p["type"], "sq_col": (int(i / 8) + (i % 8)) % 2})
	if minors.size() <= 1:
		return true
	if minors.size() == 2:
		if minors[0]["type"] == "b" and minors[1]["type"] == "b" and minors[0]["sq_col"] == minors[1]["sq_col"]:
			return true
	return false


func _is_threefold_repetition() -> bool:
	if history.size() < 4:
		return false
	var cur := position_key()
	var seen := 1
	for h in history:
		if String(h.get("pos_key", "")) == cur:
			seen += 1
			if seen >= 3:
				return true
	return false


func game_status() -> Dictionary:
	var moves := legal_moves()
	if moves.is_empty():
		if in_check():
			return {"over": true, "type": "checkmate", "reason": "checkmate", "winner": "b" if turn == "w" else "w"}
		return {"over": true, "type": "stalemate", "reason": "stalemate", "winner": ""}
	if _is_insufficient_material():
		return {"over": true, "type": "draw", "reason": "insufficient material", "winner": ""}
	if halfmove >= 100:
		return {"over": true, "type": "draw", "reason": "50-move rule", "winner": ""}
	if _is_threefold_repetition():
		return {"over": true, "type": "draw", "reason": "threefold repetition", "winner": ""}
	return {"over": false, "type": "playing", "reason": "", "winner": ""}


## Lichess win-probability curve (0..100 for White)
static func cp_to_win_pct(cp: int) -> float:
	return clampf(50.0 + 50.0 * (2.0 / (1.0 + exp(-0.00368208 * float(cp))) - 1.0), 1.0, 99.0)


static func get_opening_by_id(id: String) -> Dictionary:
	for op in OPENINGS:
		if op["id"] == id:
			return op
	return {}


func detect_current_opening() -> Dictionary:
	if history.is_empty():
		return {}
	var played_ucis: Array = []
	for h in history:
		played_ucis.append(h["uci"])
	var best_match: Dictionary = {}
	var best_len := 0
	for op in OPENINGS:
		if op["moves"].is_empty():
			continue
		var matched := 0
		var limit := mini(played_ucis.size(), op["moves"].size())
		for i in range(limit):
			if played_ucis[i] == op["moves"][i]:
				matched += 1
			else:
				break
		if matched >= 2 and matched > best_len:
			best_len = matched
			best_match = op
	return best_match


## Procedurally generates a crisp miniature 2D chessboard preview ImageTexture for an opening!
static func render_opening_thumbnail(op: Dictionary) -> ImageTexture:
	var sim := ChessEngine.new()
	var last_rec: Dictionary = {}
	for uci in op["moves"]:
		last_rec = sim.make_move_uci(uci)

	var sq_px := 16
	var sz := sq_px * 8
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var col_light := Color(0.92, 0.86, 0.74)
	var col_dark := Color(0.36, 0.50, 0.36)
	var col_hl := Color(0.96, 0.82, 0.30)
	var col_w := Color(0.98, 0.97, 0.94)
	var col_b := Color(0.14, 0.16, 0.22)
	var col_gold := Color(0.84, 0.66, 0.28)

	for r in range(8):
		for c in range(8):
			var idx := r * 8 + c
			var base := col_light if ((r + c) % 2 == 0) else col_dark
			if not last_rec.is_empty() and (last_rec["from"] == idx or last_rec["to"] == idx):
				base = base.lerp(col_hl, 0.55)
			img.fill_rect(Rect2i(c * sq_px, r * sq_px, sq_px, sq_px), base)

			var p = sim.board[idx]
			if p != null:
				var pcol := col_w if p["color"] == "w" else col_b
				var ocol := col_b if p["color"] == "w" else col_gold
				var cx := c * sq_px + 8
				var cy := r * sq_px + 8
				var rad := 4 if p["type"] == "p" else 5
				for dy in range(-rad - 1, rad + 2):
					for dx in range(-rad - 1, rad + 2):
						var d2 := dx * dx + dy * dy
						if d2 <= rad * rad:
							img.set_pixel(cx + dx, cy + dy, pcol)
						elif d2 <= (rad + 1) * (rad + 1):
							img.set_pixel(cx + dx, cy + dy, ocol)

	return ImageTexture.create_from_image(img)
