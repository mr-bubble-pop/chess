# Chess

An all-ages, open-source, cross-platform chess game built with **Godot 4.7** and powered by **Stockfish 19** (GNU GPLv3). Features a hybrid **3D Tabletop / 2D Classic** board, calibrated Stockfish AI opponents (400–3200+ Elo), interactive opening training, live MultiPV position rankings, hints, win-chance evaluation, and Stockfish-powered guided game review.

## Features

- **Powered by Stockfish 19** — Real calibrated Elo strength (`UCI_LimitStrength` + `UCI_Elo` from 1320–3190, full unrestricted strength at 3200+ Max, plus beginner-friendly multi-PV sampling from 400–1300), accurate tactical Hints, Win Chance bar, on-board MultiPV Position Rankings, and Lichess-style Guided Game Review.
- **Play a Bot** — Challenge Coach Leo (adaptive rating), five themed rivals (450–1800 Elo), or a Custom Rival (400–3200+ Max Elo), with optional match clocks and Classic / Playful / Sword Battle animations.
- **Pass and Play** — Offline same-device match (whoever starts plays White) with timed clocks.
- **Learn an Opening** — Practice 14 classic openings (Italian Game, London System, Queen's Gambit, Sicilian Defense, Ruy Lopez, and more) with guided on-board arrows.
- **Responsive Design** — Adapts cleanly between mobile portrait and desktop landscape, with one-tap switching between 2D Classic and 3D Tabletop views.

## Play & Downloads

- **Play in Browser & Installable PWA (GitHub Pages):** Live at **`https://chess.xenify.net`**, automatically built and deployed on every push to `main` via `.github/workflows/deploy-pages.yml`. Uses the single-threaded WebAssembly build of Stockfish 19 (`stockfish-19-lite-single.wasm`, ~1.8 MB) running in a Web Worker — works on GitHub Pages with **$0 hosting cost** and no special HTTP headers. Supports **Progressive Web App (PWA)** installation on desktop, Android, and iOS (**Add to Home Screen**) with offline Stockfish caching.
- **Desktop & Android Releases:** Tagged releases (`v*.*.*`) automatically build and publish **Web**, **Linux (x86_64)**, **Windows (x86_64)**, **macOS**, and **Android (APK / Play Store AAB)** packages with bundled Stockfish 19 and full GPLv3 notices via `.github/workflows/release.yml`.

## Local Development

### Prerequisites

- **Godot 4.7.2-stable** + matching `4.7.2.stable` export templates
- **Stockfish 19** (`stockfish` in `/usr/local/bin/stockfish`, on `PATH`, or fetched via `scripts/fetch_stockfish.sh`)
- Or open the repository in the included `.devcontainer/` environment (Godot 4.7.2, Stockfish 19, Android SDK/NDK, and Emscripten preinstalled).

### Running Locally

```bash
godot --path game
```

### Running the Headless Smoke Test (including Stockfish 19 UCI verification)

```bash
godot --headless --path game --import
godot --headless --path game --script ../scripts/ci_smoke_test.gd
```

### Fetching Stockfish 19 Assets & Exporting Locally

```bash
./scripts/fetch_stockfish.sh web
mkdir -p build/web
godot --headless --path game --export-release "Web" ../build/web/index.html
python3 scripts/finalize_web_export.py build/web build/stockfish/web
python3 -m http.server 8060 --directory build/web
```

## Publishing to GitHub Pages (`chess.xenify.net`)

1. **DNS:** Add a `CNAME` record for `chess.xenify.net` pointing to `mr-bubble-pop.github.io`.
2. **GitHub Pages:** In **Settings → Pages**, set **Source** to **GitHub Actions**, set **Custom domain** to `chess.xenify.net`, and enable **Enforce HTTPS**. Every push to `main` deploys the live Web PWA automatically.
3. **GitHub Releases (Optional Desktop / Android APK downloads):** Tag and push a release (`git tag v1.0.0 && git push origin v1.0.0`) to publish Web, Linux, Windows, macOS, and Android builds.
4. *(Optional)* **Google Play Store (Android AAB):** See [docs/ANDROID_PLAY_STORE.md](docs/ANDROID_PLAY_STORE.md) if you later decide to distribute signed `.aab` builds on Google Play.

## License & Compliance (GNU GPLv3)

This project is free software licensed under the **GNU General Public License v3.0 (GPLv3)** — see [LICENSE](LICENSE).

It bundles **Stockfish 19** (GPLv3), **nmrugg/stockfish.js** (GPLv3, Web builds), and runs on **Godot Engine 4.7.2** (MIT). See [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md) for complete copyright attributions, upstream source links, and third-party license notices.
