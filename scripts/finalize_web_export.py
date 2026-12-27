#!/usr/bin/env python3
"""Finalize a Godot Web export with Stockfish 19 WASM, GPLv3 notices, and offline PWA support."""

import json
import shutil
import sys
from pathlib import Path


def patch_manifest(manifest_path: Path) -> None:
    if not manifest_path.is_file():
        raise FileNotFoundError(f"Missing PWA manifest: {manifest_path}")
    data = json.loads(manifest_path.read_text(encoding="utf-8"))
    data.setdefault("short_name", data.get("name", "Chess"))
    data["description"] = (
        "All-ages open-source chess game powered by Stockfish 19 (GNU GPLv3)."
    )
    data["theme_color"] = "#101421"
    data["background_color"] = "#101421"
    data["id"] = "./"
    data["scope"] = "./"
    data["start_url"] = "./"
    manifest_path.write_text(
        json.dumps(data, indent=2) + "\n", encoding="utf-8"
    )


def patch_service_worker(sw_path: Path) -> None:
    if not sw_path.is_file():
        raise FileNotFoundError(f"Missing PWA service worker: {sw_path}")
    src = sw_path.read_text(encoding="utf-8")

    # 1. Precache Stockfish bridge/WASM + splash + manifest so installed PWAs work offline.
    old_cached = 'const CACHED_FILES = ['
    if old_cached not in src:
        raise RuntimeError(f"Unexpected service worker format (missing CACHED_FILES): {sw_path}")
    extra_files = [
        "index.manifest.json",
        "index.png",
        "stockfish_bridge.js",
        "stockfish-19-lite-single.js",
        "stockfish-19-lite-single.wasm",
    ]
    start = src.index(old_cached) + len(old_cached)
    end = src.index("];", start)
    current_list = json.loads("[" + src[start:end] + "]")
    for name in extra_files:
        if name not in current_list:
            current_list.append(name)
    src = src[:start] + json.dumps(current_list)[1:-1] + src[end:]

    # 2. Fall back to self.registration.scope when referrer is empty (e.g. Blob Worker fetches).
    old_base = "const base = referrer.slice(0, referrer.lastIndexOf('/') + 1);"
    new_base = (
        "const scopeBase = (self.registration && self.registration.scope) || '';\n"
        "\t\tconst base = (referrer && referrer.includes('/')) "
        "? referrer.slice(0, referrer.lastIndexOf('/') + 1) : scopeBase;"
    )
    if old_base not in src:
        raise RuntimeError(f"Unexpected service worker format (missing base lookup): {sw_path}")
    src = src.replace(old_base, new_base, 1)

    sw_path.write_text(src, encoding="utf-8")


def main() -> int:
    if len(sys.argv) != 3:
        print(
            f"Usage: {sys.argv[0]} <web_export_dir> <stockfish_web_dir>",
            file=sys.stderr,
        )
        return 2

    repo_root = Path(__file__).resolve().parent.parent
    web_dir = Path(sys.argv[1]).resolve()
    sf_web_dir = Path(sys.argv[2]).resolve()

    if not web_dir.is_dir():
        raise FileNotFoundError(f"Web export directory not found: {web_dir}")

    required_copies = [
        repo_root / "web" / "stockfish_bridge.js",
        sf_web_dir / "stockfish-19-lite-single.js",
        sf_web_dir / "stockfish-19-lite-single.wasm",
        repo_root / "LICENSE",
        repo_root / "THIRD_PARTY_NOTICES.md",
    ]
    for src in required_copies:
        if not src.is_file():
            raise FileNotFoundError(f"Required web asset missing: {src}")
        shutil.copy2(src, web_dir / src.name)

    patch_manifest(web_dir / "index.manifest.json")
    patch_service_worker(web_dir / "index.service.worker.js")
    (web_dir / ".nojekyll").touch()

    print(f"Finalized PWA Web export in {web_dir}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
