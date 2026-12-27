# devcontainer2 — Cross-Platform Chess Game (Godot 4 + Rust/C++ GDExtension)

A hardened, standalone DevContainer designed for building a native **Web (WASM), Android (APK/AAB), Linux, and Windows (.exe)** chess game using **Godot 4.7.2** for the UI/board/animations and **Rust (`gdext`) or C++ (`godot-cpp`) GDExtension** for the high-speed chess engine, opponent personalities, move-probability ranking, opening strategies, and post-game review.

## How to Use

- **In a new chess project repo**: copy this folder into the new repo and rename it to `.devcontainer/`:
  ```bash
  cp -r devcontainer2 /path/to/my-chess-game/.devcontainer
  ```
- **In this workspace directly**: point Dev Containers CLI (`devcontainer up --config devcontainer2/devcontainer.json`) or move it to `.devcontainer/devcontainer2/`.

## What's Pre-Installed

| Category | Included Tools |
|---|---|
| **Game Engine** | Godot `4.7.2-stable` CLI/headless binary (`/usr/local/bin/godot`) + official export templates for **Linux, Windows, Android, Web** |
| **Native Engine (Rust)** | `rustup` (`stable` + `nightly` with `rust-src`), `clippy`, `rustfmt`, pre-configured targets & linkers for Linux, Windows (`x86_64-pc-windows-gnu`), Android (`aarch64-linux-android`, `armv7-linux-androideabi`), and Web (`wasm32-unknown-emscripten`, `wasm32-unknown-unknown`) |
| **Native Engine (C++)** | `gcc`/`g++`, `clang`, `lld`, `cmake`, `ninja`, `scons`, `mingw-w64` (Windows cross-compile) |
| **Web Export** | Emscripten `4.0.11` (exact match for Godot `4.7.2-stable`), Chromium, and `serve-godot-web` (local server with required COOP/COEP headers on port `8060`) |
| **Android Export** | OpenJDK 17, Android SDK (`android-36`, `build-tools;36.1.0`, `ndk;29.0.14206865`, `platform-tools`), auto-generated debug keystore & pre-configured Godot Android export settings |
| **Chess & Analysis** | **Stockfish 19** (`/usr/local/bin/stockfish`), Python venv (`/opt/chess-venv`) with `python-chess`, `numpy`, `onnx`, `onnxruntime`, and `gdtoolkit` (`gdlint`/`gdformat`) |
| **Security & CLI** | Unprivileged `dev` user (no `sudo`, `--cap-drop=ALL`, `no-new-privileges`), isolated container-local D-Bus + GNOME Keyring, and Google Antigravity CLI (`agy`) |

---

## Chess Engine & AI Options: Is ML/AI Required?

**Short answer: No—you don't need generative AI or even neural networks to build all four features, though adding an optional lightweight neural net (like Maia) unlocks human-like move probabilities.**

Here is what is available for each feature in your chess game:

### 1. Game Review (Brilliant / Great / Best / Good / Inaccuracy / Mistake / Blunder)
- **No LLM or custom ML training needed.** Chess.com and Lichess game review are deterministic math built on top of a fast chess engine (such as **Stockfish** or your own Rust/C++ alpha-beta engine):
  1. Evaluate every ply with **Multi-PV** (top 2–3 engine lines).
  2. Convert centipawn (`cp`) / mate scores to **Win Probability** (e.g. Lichess curve: `50 + 50 * (2 / (1 + exp(-0.00368208 * cp)) - 1)`).
  3. Compute **Expected Points Lost (Win% drop)** between the best move and the played move to label **Best / Excellent / Good / Inaccuracy / Mistake / Blunder**.
  4. Flag **Book** moves (matches opening database), **Great (`!`)** moves (only move keeping the advantage—large gap between PV #1 and PV #2), and **Brilliant (`!!`)** moves (material sacrifice that maintains or improves eval in a non-already-won position).
  5. Calculate player **Accuracy %** (`103.1668 * exp(-0.04354 * winPctLoss) - 3.1669`).

### 2. Ranking Every Move & Move Probabilities
You have two great options (and can even combine them!):
- **Option A — Pure Engine Softmax (Zero ML models, tiny app size):**
  Run Multi-PV search over candidate legal moves (or all legal moves at shallow depth), convert each move's centipawn score to win probability, and apply a temperature-scaled softmax to produce a ranked probability distribution (`#1 Nf3 44%`, `#2 d4 31%`, `#3 Bc4 15%`, ...).
- **Option B — Human Move-Probability Neural Net (Maia / Maia-2 via ONNX):**
  [Maia-2](https://github.com/CSSLab/maia2) is an open-source neural network trained on millions of real human Lichess games, conditioned on Elo rating (e.g. 1100 vs 1900). Exported to **ONNX**, it directly outputs the probability that a human at a given rating would play each legal move. Running it alongside a tactical engine lets you show **both** *"Most likely human move"* and *"Objectively best move"*.
- **Option C — Train Your Own Model:**
  If you ever want to train a custom move-prediction or style-imitation model (e.g. trained on specific Grandmaster PGNs like Tal, Petrosian, or Karpov), install PyTorch in `/opt/chess-venv` or a project venv (`pip install torch`), parse PGNs with `python-chess`, and export to `.onnx` for fast native inference via `ort` (Rust) or ONNX Runtime (C++).

### 3. Opponents with Different Playstyles & Skill Levels
- **Personality-weighted classical/NNUE engine (e.g. custom Rust engine or Rodent IV / Patricia style):**
  Give each bot a config profile controlling:
  - Evaluation weights: *king attack weight, pawn storm, mobility, bishop pair, passed pawns, aggression/contempt, piece exchange willingness*
  - Search behavior: *depth limit, node limit, blunder/softmax temperature (pick from top-K moves weighted by probability)*
  - Custom **Polyglot `.bin` opening repertoire** per opponent (e.g. a Gambiteer bot plays King's Gambit & Smith-Morra; a Positional bot plays Queen's Gambit & Caro-Kann).
- **Stockfish strength limiting:** Built-in `UCI_LimitStrength` + `UCI_Elo` (1320–3190) or `Skill Level` (0–20), plus Multi-PV sampling for lower-rated human-like variety.
- **Maia-2 Elo conditioning:** Naturally plays human-like moves at any target rating without artificial random blunders.

### 4. Opening Strategies & Opening Explorer
- **No AI needed—pure structured data:**
  - Use the public-domain [Lichess Chess Openings](https://github.com/lichess-org/chess-openings) dataset (~3,500+ named openings with ECO codes, names, PGNs, and positions) compiled into a fast Zobrist-hash lookup table or binary trie inside your game.
  - Pair with **Polyglot `.bin` opening books** for weighted master/club move frequencies and per-opponent opening preferences.
  - Add an **Opening Trainer** mode that quizzes the player on chosen repertoires and flags the first move where they leave theory.

---

## Building & Exporting for All 4 Targets

### GDExtension (Rust `gdext`)
```bash
# Linux (.so)
cargo build --release --target x86_64-unknown-linux-gnu

# Windows (.dll)
cargo build --release --target x86_64-pc-windows-gnu

# Android (.so)
cargo build --release --target aarch64-linux-android

# Web (.wasm — requires nightly + Emscripten)
cargo +nightly build --release --target wasm32-unknown-emscripten -Zbuild-std
```

### Godot 4 Headless Exports
```bash
# Linux
godot --headless --export-release "Linux/X11" build/linux/chess.x86_64

# Windows (.exe)
godot --headless --export-release "Windows Desktop" build/windows/chess.exe

# Android (.apk — debug keystore pre-configured)
godot --headless --export-debug "Android" build/android/chess.apk

# Web (HTML5 + WASM)
godot --headless --export-release "Web" build/web/index.html
serve-godot-web build/web 8060
```
