// Lightweight self-contained chess rules + prototype AI for Kid-Friendly Chess Prototype
// Note: In the real game, all engine search, move probabilities, and analysis run in Rust (GDExtension)!

const PIECE_VALUES = { p: 100, n: 320, b: 330, r: 500, q: 900, k: 20000 };

// Simple piece-square tables (from White's perspective, index 0 = a8, 63 = h1)
const PST_PAWN = [
   0,  0,  0,  0,  0,  0,  0,  0,
  50, 50, 50, 50, 50, 50, 50, 50,
  10, 10, 20, 30, 30, 20, 10, 10,
   5,  5, 10, 25, 25, 10,  5,  5,
   0,  0,  0, 22, 22,  0,  0,  0,
   5, -5,-10,  0,  0,-10, -5,  5,
   5, 10, 10,-20,-20, 10, 10,  5,
   0,  0,  0,  0,  0,  0,  0,  0
];

const PST_KNIGHT = [
 -50,-40,-30,-30,-30,-30,-40,-50,
 -40,-20,  0,  0,  0,  0,-20,-40,
 -30,  0, 12, 16, 16, 12,  0,-30,
 -30,  5, 16, 22, 22, 16,  5,-30,
 -30,  0, 16, 22, 22, 16,  0,-30,
 -30,  5, 12, 16, 16, 12,  5,-30,
 -40,-20,  0,  5,  5,  0,-20,-40,
 -50,-40,-30,-30,-30,-30,-40,-50
];

const PST_BISHOP = [
 -20,-10,-10,-10,-10,-10,-10,-20,
 -10,  0,  0,  0,  0,  0,  0,-10,
 -10,  0,  6, 12, 12,  6,  0,-10,
 -10,  6,  6, 12, 12,  6,  6,-10,
 -10,  0, 12, 12, 12, 12,  0,-10,
 -10, 12, 12, 12, 12, 12, 12,-10,
 -10,  6,  0,  0,  0,  0,  6,-10,
 -20,-10,-10,-10,-10,-10,-10,-20
];

const FILES = "abcdefgh";

class SimpleChess {
  constructor() {
    this.reset();
  }

  reset() {
    this.loadFEN("rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1");
    this.history = [];
  }

  loadFEN(fen) {
    const parts = fen.split(" ");
    const rows = parts[0].split("/");
    this.board = new Array(64).fill(null);
    for (let r = 0; r < 8; r++) {
      let c = 0;
      for (const ch of rows[r]) {
        if (ch >= "1" && ch <= "8") {
          c += parseInt(ch, 10);
        } else {
          const color = ch === ch.toUpperCase() ? "w" : "b";
          this.board[r * 8 + c] = { color, type: ch.toLowerCase() };
          c++;
        }
      }
    }
    this.turn = parts[1] || "w";
    this.castling = parts[2] || "-";
    this.ep = parts[3] && parts[3] !== "-" ? this.sqToIdx(parts[3]) : -1;
    this.halfmove = parseInt(parts[4] || "0", 10);
    this.fullmove = parseInt(parts[5] || "1", 10);
  }

  cloneState() {
    return {
      board: this.board.map(p => (p ? { ...p } : null)),
      turn: this.turn,
      castling: this.castling,
      ep: this.ep,
      halfmove: this.halfmove,
      fullmove: this.fullmove
    };
  }

  restoreState(st) {
    this.board = st.board.map(p => (p ? { ...p } : null));
    this.turn = st.turn;
    this.castling = st.castling;
    this.ep = st.ep;
    this.halfmove = st.halfmove;
    this.fullmove = st.fullmove;
  }

  sqToIdx(sq) {
    const f = FILES.indexOf(sq[0]);
    const r = 8 - parseInt(sq[1], 10);
    return r * 8 + f;
  }

  idxToSq(idx) {
    const r = Math.floor(idx / 8);
    const c = idx % 8;
    return FILES[c] + (8 - r);
  }

  findKing(color) {
    for (let i = 0; i < 64; i++) {
      const p = this.board[i];
      if (p && p.color === color && p.type === "k") return i;
    }
    return -1;
  }

  isSquareAttacked(idx, byColor) {
    const r = Math.floor(idx / 8);
    const c = idx % 8;

    // Pawn attacks
    const pawnDir = byColor === "w" ? 1 : -1;
    for (const dc of [-1, 1]) {
      const pr = r + pawnDir;
      const pc = c + dc;
      if (pr >= 0 && pr < 8 && pc >= 0 && pc < 8) {
        const p = this.board[pr * 8 + pc];
        if (p && p.color === byColor && p.type === "p") return true;
      }
    }

    // Knight attacks
    const kn = [[-2,-1],[-2,1],[-1,-2],[-1,2],[1,-2],[1,2],[2,-1],[2,1]];
    for (const [dr, dc] of kn) {
      const nr = r + dr, nc = c + dc;
      if (nr >= 0 && nr < 8 && nc >= 0 && nc < 8) {
        const p = this.board[nr * 8 + nc];
        if (p && p.color === byColor && p.type === "n") return true;
      }
    }

    // King attacks
    for (let dr = -1; dr <= 1; dr++) {
      for (let dc = -1; dc <= 1; dc++) {
        if (dr === 0 && dc === 0) continue;
        const nr = r + dr, nc = c + dc;
        if (nr >= 0 && nr < 8 && nc >= 0 && nc < 8) {
          const p = this.board[nr * 8 + nc];
          if (p && p.color === byColor && p.type === "k") return true;
        }
      }
    }

    // Rook / Queen lines
    const ortho = [[-1,0],[1,0],[0,-1],[0,1]];
    for (const [dr, dc] of ortho) {
      let nr = r + dr, nc = c + dc;
      while (nr >= 0 && nr < 8 && nc >= 0 && nc < 8) {
        const p = this.board[nr * 8 + nc];
        if (p) {
          if (p.color === byColor && (p.type === "r" || p.type === "q")) return true;
          break;
        }
        nr += dr; nc += dc;
      }
    }

    // Bishop / Queen diagonals
    const diag = [[-1,-1],[-1,1],[1,-1],[1,1]];
    for (const [dr, dc] of diag) {
      let nr = r + dr, nc = c + dc;
      while (nr >= 0 && nr < 8 && nc >= 0 && nc < 8) {
        const p = this.board[nr * 8 + nc];
        if (p) {
          if (p.color === byColor && (p.type === "b" || p.type === "q")) return true;
          break;
        }
        nr += dr; nc += dc;
      }
    }

    return false;
  }

  inCheck(color = this.turn) {
    const k = this.findKing(color);
    if (k === -1) return false;
    return this.isSquareAttacked(k, color === "w" ? "b" : "w");
  }

  generatePseudoMoves(color = this.turn) {
    const moves = [];
    const enemy = color === "w" ? "b" : "w";

    for (let i = 0; i < 64; i++) {
      const p = this.board[i];
      if (!p || p.color !== color) continue;
      const r = Math.floor(i / 8);
      const c = i % 8;

      if (p.type === "p") {
        const dir = color === "w" ? -1 : 1;
        const startRank = color === "w" ? 6 : 1;
        const promoRank = color === "w" ? 0 : 7;
        const nr = r + dir;
        if (nr >= 0 && nr < 8) {
          const one = nr * 8 + c;
          if (!this.board[one]) {
            moves.push({ from: i, to: one, piece: p, promo: nr === promoRank ? "q" : null });
            if (r === startRank) {
              const two = (r + dir * 2) * 8 + c;
              if (!this.board[two]) {
                moves.push({ from: i, to: two, piece: p, doublePush: true });
              }
            }
          }
          for (const dc of [-1, 1]) {
            const nc = c + dc;
            if (nc < 0 || nc >= 8) continue;
            const target = nr * 8 + nc;
            if (this.board[target] && this.board[target].color === enemy) {
              moves.push({ from: i, to: target, piece: p, capture: this.board[target], promo: nr === promoRank ? "q" : null });
            } else if (target === this.ep) {
              moves.push({ from: i, to: target, piece: p, capture: { color: enemy, type: "p" }, enPassant: true });
            }
          }
        }
      } else if (p.type === "n") {
        const kn = [[-2,-1],[-2,1],[-1,-2],[-1,2],[1,-2],[1,2],[2,-1],[2,1]];
        for (const [dr, dc] of kn) {
          const nr = r + dr, nc = c + dc;
          if (nr >= 0 && nr < 8 && nc >= 0 && nc < 8) {
            const t = nr * 8 + nc;
            if (!this.board[t] || this.board[t].color === enemy) {
              moves.push({ from: i, to: t, piece: p, capture: this.board[t] || null });
            }
          }
        }
      } else if (p.type === "b" || p.type === "r" || p.type === "q") {
        const dirs = [];
        if (p.type === "b" || p.type === "q") dirs.push([-1,-1],[-1,1],[1,-1],[1,1]);
        if (p.type === "r" || p.type === "q") dirs.push([-1,0],[1,0],[0,-1],[0,1]);
        for (const [dr, dc] of dirs) {
          let nr = r + dr, nc = c + dc;
          while (nr >= 0 && nr < 8 && nc >= 0 && nc < 8) {
            const t = nr * 8 + nc;
            if (!this.board[t]) {
              moves.push({ from: i, to: t, piece: p });
            } else {
              if (this.board[t].color === enemy) {
                moves.push({ from: i, to: t, piece: p, capture: this.board[t] });
              }
              break;
            }
            nr += dr; nc += dc;
          }
        }
      } else if (p.type === "k") {
        for (let dr = -1; dr <= 1; dr++) {
          for (let dc = -1; dc <= 1; dc++) {
            if (dr === 0 && dc === 0) continue;
            const nr = r + dr, nc = c + dc;
            if (nr >= 0 && nr < 8 && nc >= 0 && nc < 8) {
              const t = nr * 8 + nc;
              if (!this.board[t] || this.board[t].color === enemy) {
                moves.push({ from: i, to: t, piece: p, capture: this.board[t] || null });
              }
            }
          }
        }
        // Castling
        if (color === "w" && i === 60 && !this.isSquareAttacked(60, "b")) {
          if (this.castling.includes("K") && !this.board[61] && !this.board[62] &&
              !this.isSquareAttacked(61, "b") && !this.isSquareAttacked(62, "b")) {
            moves.push({ from: 60, to: 62, piece: p, castle: "K" });
          }
          if (this.castling.includes("Q") && !this.board[59] && !this.board[58] && !this.board[57] &&
              !this.isSquareAttacked(59, "b") && !this.isSquareAttacked(58, "b")) {
            moves.push({ from: 60, to: 58, piece: p, castle: "Q" });
          }
        } else if (color === "b" && i === 4 && !this.isSquareAttacked(4, "w")) {
          if (this.castling.includes("k") && !this.board[5] && !this.board[6] &&
              !this.isSquareAttacked(5, "w") && !this.isSquareAttacked(6, "w")) {
            moves.push({ from: 4, to: 6, piece: p, castle: "k" });
          }
          if (this.castling.includes("q") && !this.board[3] && !this.board[2] && !this.board[1] &&
              !this.isSquareAttacked(3, "w") && !this.isSquareAttacked(2, "w")) {
            moves.push({ from: 4, to: 2, piece: p, castle: "q" });
          }
        }
      }
    }
    return moves;
  }

  applyMoveRaw(m) {
    const moving = this.board[m.from];
    this.board[m.from] = null;
    if (m.enPassant) {
      const capSq = moving.color === "w" ? m.to + 8 : m.to - 8;
      this.board[capSq] = null;
    }
    this.board[m.to] = m.promo ? { color: moving.color, type: m.promo } : moving;

    if (m.castle === "K") { this.board[61] = this.board[63]; this.board[63] = null; }
    if (m.castle === "Q") { this.board[59] = this.board[56]; this.board[56] = null; }
    if (m.castle === "k") { this.board[5] = this.board[7]; this.board[7] = null; }
    if (m.castle === "q") { this.board[3] = this.board[0]; this.board[0] = null; }

    // Update castling rights
    let cr = this.castling;
    if (m.from === 60 || m.to === 60) cr = cr.replace("K", "").replace("Q", "");
    if (m.from === 4 || m.to === 4) cr = cr.replace("k", "").replace("q", "");
    if (m.from === 63 || m.to === 63) cr = cr.replace("K", "");
    if (m.from === 56 || m.to === 56) cr = cr.replace("Q", "");
    if (m.from === 7 || m.to === 7) cr = cr.replace("k", "");
    if (m.from === 0 || m.to === 0) cr = cr.replace("q", "");
    this.castling = cr || "-";

    this.ep = m.doublePush ? (moving.color === "w" ? m.to + 8 : m.to - 8) : -1;
    if (this.turn === "b") this.fullmove++;
    this.turn = this.turn === "w" ? "b" : "w";
  }

  legalMoves(color = this.turn) {
    const pseudo = this.generatePseudoMoves(color);
    const legal = [];
    for (const m of pseudo) {
      const snap = this.cloneState();
      this.applyMoveRaw(m);
      if (!this.inCheck(color)) legal.push(m);
      this.restoreState(snap);
    }
    return legal;
  }

  formatSAN(m, allLegal) {
    if (m.castle === "K" || m.castle === "k") return "O-O";
    if (m.castle === "Q" || m.castle === "q") return "O-O-O";
    const p = m.piece;
    let san = "";
    if (p.type !== "p") {
      san += p.type.toUpperCase();
      const amb = allLegal.filter(o => o !== m && o.to === m.to && o.piece.type === p.type);
      if (amb.length > 0) {
        const sameFile = amb.some(o => o.from % 8 === m.from % 8);
        san += sameFile ? (8 - Math.floor(m.from / 8)) : FILES[m.from % 8];
      }
    } else if (m.capture) {
      san += FILES[m.from % 8];
    }
    if (m.capture) san += "x";
    san += this.idxToSq(m.to);
    if (m.promo) san += "=" + m.promo.toUpperCase();

    const snap = this.cloneState();
    this.applyMoveRaw(m);
    const opp = this.turn;
    if (this.inCheck(opp)) {
      san += this.legalMoves(opp).length === 0 ? "#" : "+";
    }
    this.restoreState(snap);
    return san;
  }

  makeMove(from, to) {
    const legal = this.legalMoves();
    const move = legal.find(m => m.from === from && m.to === to);
    if (!move) return null;
    const san = this.formatSAN(move, legal);
    const prev = this.cloneState();
    this.applyMoveRaw(move);
    const record = { ...move, san, prev, uci: this.idxToSq(from) + this.idxToSq(to) };
    this.history.push(record);
    return record;
  }

  makeMoveUCI(uci) {
    const from = this.sqToIdx(uci.slice(0, 2));
    const to = this.sqToIdx(uci.slice(2, 4));
    return this.makeMove(from, to);
  }

  undo() {
    if (this.history.length === 0) return null;
    const last = this.history.pop();
    this.restoreState(last.prev);
    return last;
  }

  gameStatus() {
    const moves = this.legalMoves();
    if (moves.length === 0) {
      if (this.inCheck()) {
        return { over: true, type: "checkmate", winner: this.turn === "w" ? "b" : "w" };
      }
      return { over: true, type: "stalemate", winner: null };
    }
    return { over: false, type: "playing", winner: null };
  }

  evaluate(style = "balanced") {
    let score = 0;
    for (let i = 0; i < 64; i++) {
      const p = this.board[i];
      if (!p) continue;
      let val = PIECE_VALUES[p.type];
      const idx = p.color === "w" ? i : (7 - Math.floor(i / 8)) * 8 + (i % 8);
      if (p.type === "p") val += PST_PAWN[idx];
      if (p.type === "n") val += PST_KNIGHT[idx] + (style === "tricky" ? 14 : 0);
      if (p.type === "b") val += PST_BISHOP[idx];
      if (style === "aggressive" && p.type !== "k") {
        const rankAdvance = p.color === "w" ? (7 - Math.floor(i / 8)) : Math.floor(i / 8);
        val += rankAdvance * 4;
      }
      score += p.color === "w" ? val : -val;
    }
    return score;
  }

  // Prototype evaluation + candidate move ranking (will be Rust GDExtension in production)
  rankMoves(depth = 2, style = "balanced") {
    const legal = this.legalMoves();
    if (legal.length === 0) return [];
    const maximizing = this.turn === "w";
    const scored = [];

    for (const m of legal) {
      const san = this.formatSAN(m, legal);
      const snap = this.cloneState();
      this.applyMoveRaw(m);
      const evalCp = this.minimax(depth - 1, -99999, 99999, !maximizing, style);
      this.restoreState(snap);
      // Score from current player's perspective
      const rel = maximizing ? evalCp : -evalCp;
      // Add slight "human-like" heuristic for prototype dual-bar display
      let humanBonus = 0;
      if (m.capture) humanBonus += 35;
      if (m.castle) humanBonus += 55;
      if (san.includes("+")) humanBonus += 30;
      if (m.piece.type === "n" || m.piece.type === "b") humanBonus += 18;
      scored.push({
        move: m,
        san,
        uci: this.idxToSq(m.from) + this.idxToSq(m.to),
        cp: rel,
        humanScore: rel * 0.65 + humanBonus
      });
    }

    scored.sort((a, b) => b.cp - a.cp);

    // Softmax for engine probabilities and human-like probabilities
    const maxCp = scored[0].cp;
    const engExp = scored.map(s => Math.exp((s.cp - maxCp) / 70));
    const engSum = engExp.reduce((a, b) => a + b, 0);

    const maxHum = Math.max(...scored.map(s => s.humanScore));
    const humExp = scored.map(s => Math.exp((s.humanScore - maxHum) / 110));
    const humSum = humExp.reduce((a, b) => a + b, 0);

    return scored.map((s, idx) => ({
      ...s,
      engineProb: Math.round((engExp[idx] / engSum) * 100),
      humanProb: Math.round((humExp[idx] / humSum) * 100)
    }));
  }

  minimax(depth, alpha, beta, maximizing, style) {
    const legal = this.legalMoves();
    if (legal.length === 0) {
      if (this.inCheck()) return maximizing ? -18000 - depth : 18000 + depth;
      return 0;
    }
    if (depth <= 0) return this.evaluate(style);

    // Move ordering: captures first
    legal.sort((a, b) => (b.capture ? 1 : 0) - (a.capture ? 1 : 0));

    if (maximizing) {
      let best = -99999;
      for (const m of legal) {
        const snap = this.cloneState();
        this.applyMoveRaw(m);
        const v = this.minimax(depth - 1, alpha, beta, false, style);
        this.restoreState(snap);
        if (v > best) best = v;
        if (best > alpha) alpha = best;
        if (beta <= alpha) break;
      }
      return best;
    } else {
      let best = 99999;
      for (const m of legal) {
        const snap = this.cloneState();
        this.applyMoveRaw(m);
        const v = this.minimax(depth - 1, alpha, beta, true, style);
        this.restoreState(snap);
        if (v < best) best = v;
        if (best < beta) beta = best;
        if (beta <= alpha) break;
      }
      return best;
    }
  }

  pickBotMove(elo = 800, style = "balanced") {
    const depth = elo >= 1300 ? 2 : 1;
    const ranked = this.rankMoves(depth, style);
    if (ranked.length === 0) return null;

    // Lower Elo -> pick randomly among wider pool / higher temperature
    let temp;
    if (elo <= 450) temp = 380;
    else if (elo <= 750) temp = 210;
    else if (elo <= 1050) temp = 110;
    else if (elo <= 1400) temp = 45;
    else temp = 12;

    const topN = elo <= 500 ? ranked.length : Math.min(ranked.length, elo <= 900 ? 6 : 3);
    const slice = ranked.slice(0, topN);
    const maxCp = slice[0].cp;
    const weights = slice.map(s => Math.exp((s.cp - maxCp) / temp));
    const total = weights.reduce((a, b) => a + b, 0);
    let r = Math.random() * total;
    for (let i = 0; i < slice.length; i++) {
      r -= weights[i];
      if (r <= 0) return slice[i];
    }
    return slice[0];
  }
}

window.SimpleChess = SimpleChess;
