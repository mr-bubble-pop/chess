# Third-Party Notices & Open Source Compliance

This project (**Chess**) is licensed under the **GNU General Public License v3.0 (GPLv3)** — see [LICENSE](LICENSE) for the full license text.

Complete corresponding source code for this application is publicly available at https://github.com/mr-bubble-pop/chess (and linked via the in-app **About & Licenses** dialog).

---

## Stockfish (GNU GPLv3)

This game bundles and uses **Stockfish 19** for AI opponents, move hints, win-probability evaluation, position rankings, and post-game guided review.

- **Upstream Project:** [Stockfish](https://stockfishchess.org/) — https://github.com/official-stockfish/Stockfish (release tag `sf_19`, unmodified official binaries)
- **License:** GNU General Public License v3.0 (GPLv3)
- **Founders:** Tord Romstad, Marco Costalba, Joona Kiiski, Gary Linscott
- **NNUE Authors & Inventors:** Yu Nasu, Motohiro Isozaki, Hisayori Noda
- **Full Authors List:** See the official Stockfish `AUTHORS` file at https://github.com/official-stockfish/Stockfish/blob/sf_19/AUTHORS

---

## stockfish.js (GNU GPLv3)

Web exports (including GitHub Pages) bundle the single-threaded WebAssembly build of Stockfish 19 from **nmrugg/stockfish.js** (`stockfish-19-lite-single.js` and `stockfish-19-lite-single.wasm`).

- **Upstream Project:** https://github.com/nmrugg/stockfish.js (release tag `v19.0.2`, unmodified official release artifacts)
- **License:** GNU General Public License v3.0 (GPLv3)
- **Maintainers & Contributors:** Nathan Rugg and stockfish.js contributors, based on Stockfish by the Stockfish developers.

---

## Godot Engine (MIT License)

This game is built with [Godot Engine](https://godotengine.org/) (`4.7.2-stable`), available under the MIT license (GPLv3-compatible):

> Copyright (c) 2014-present Godot Engine contributors.
> Copyright (c) 2007-2014 Juan Linietsky, Ariel Manzur.
>
> Permission is hereby granted, free of charge, to any person obtaining a copy
> of this software and associated documentation files (the "Software"), to deal
> in the Software without restriction, including without limitation the rights
> to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
> copies of the Software, and to permit persons to whom the Software is
> furnished to do so, subject to the following conditions:
>
> The above copyright notice and this permission notice shall be included in all
> copies or substantial portions of the Software.
>
> THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
> IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
> FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
> AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
> LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
> OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
> SOFTWARE.

---

## Bundled Runtime Components (via Godot Engine)

Exported builds include permissive, GPLv3-compatible third-party libraries compiled into Godot Engine, including:

- **The FreeType Project (FTL):** Portions of this software are copyright © The FreeType Project (https://www.freetype.org). All rights reserved.
- **ENet (MIT):** Copyright (c) 2002-2020 Lee Salzman.
- **MbedTLS (Apache-2.0):** Copyright The Mbed TLS Contributors.
- **Mozilla CA Certificates (MPL-2.0):** Included in Godot's TLS certificate bundle.
- **Complete Godot Third-Party List:** See [godotengine/godot COPYRIGHT.txt (4.7.2-stable)](https://github.com/godotengine/godot/blob/4.7.2-stable/COPYRIGHT.txt) or inspect `Engine.get_copyright_info()` at runtime.
