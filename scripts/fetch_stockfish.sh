#!/usr/bin/env bash
# Fetch pinned official Stockfish 19 binaries & stockfish.js WASM (GNU GPLv3).
# Usage: ./scripts/fetch_stockfish.sh [web|linux|windows|macos|android|all]
set -euo pipefail

SF_TAG="sf_19"
SF_JS_TAG="v19.0.2"
TARGET="${1:-all}"
OUT_ROOT="${2:-build/stockfish}"

# Pinned official upstream SHA-256 checksums for supply-chain verification
SHA_WEB_JS="2ecba87750dc4dbd47085c1975610980f0cedba87ebab2e47a91f43ba5c3404c"
SHA_WEB_WASM="ee4f115bdb2d32cadf96cada104a05b5ec257d7ad6f57582190b49bc71f096de"
SHA_LINUX_TAR="9defc0d4e55d49c65a6d042f3e571a39fcea499ade6dbe741b53b8c65e03611f"
SHA_WIN_ZIP="3c8bf1f9ea66a09350a40df4f32288285ac206d99f33ab5842c408fc30b48a7"
SHA_MACOS_TAR="a1f0e3bcc5a6927a11fe6fc8e54a779754645f3c2bae2cf13420fd1957adaa77"
SHA_ANDROID_TAR="ebb24051aa4a222b4daaf049b882ecf1163d370c128fe02316602643f4d5e426"

mkdir -p "$OUT_ROOT"

TMP_DIRS=()
cleanup() {
  for d in "${TMP_DIRS[@]:-}"; do
    [ -n "$d" ] && rm -rf "$d"
  done
}
trap cleanup EXIT

make_tmp_dir() {
  local d
  d="$(mktemp -d)"
  TMP_DIRS+=("$d")
  printf '%s\n' "$d"
}

verify_nonempty() {
  local path="$1"
  local label="$2"
  if [ ! -s "$path" ]; then
    echo "Error: downloaded ${label} is missing or empty: ${path}" >&2
    exit 1
  fi
}

verify_sha256() {
  local path="$1"
  local expected="$2"
  local label="$3"
  local actual=""
  if command -v sha256sum >/dev/null 2>&1; then
    actual="$(sha256sum "$path" | awk '{print $1}')"
  elif command -v shasum >/dev/null 2>&1; then
    actual="$(shasum -a 256 "$path" | awk '{print $1}')"
  else
    echo "Error: neither sha256sum nor shasum found to verify ${label}" >&2
    exit 1
  fi
  if [ "$actual" != "$expected" ]; then
    echo "Error: SHA-256 mismatch for ${label}!" >&2
    echo "  Expected: ${expected}" >&2
    echo "  Actual:   ${actual}" >&2
    exit 1
  fi
}

fetch_web() {
  local dir="$OUT_ROOT/web"
  mkdir -p "$dir"
  if [ ! -f "$dir/stockfish-19-lite-single.js" ]; then
    echo "Downloading stockfish-19-lite-single.js (${SF_JS_TAG})..."
    curl -fsSL "https://github.com/nmrugg/stockfish.js/releases/download/${SF_JS_TAG}/stockfish-19-lite-single.js" \
      -o "$dir/stockfish-19-lite-single.js.tmp"
    verify_nonempty "$dir/stockfish-19-lite-single.js.tmp" "stockfish-19-lite-single.js"
    verify_sha256 "$dir/stockfish-19-lite-single.js.tmp" "$SHA_WEB_JS" "stockfish-19-lite-single.js"
    mv "$dir/stockfish-19-lite-single.js.tmp" "$dir/stockfish-19-lite-single.js"
  fi
  if [ ! -f "$dir/stockfish-19-lite-single.wasm" ]; then
    echo "Downloading stockfish-19-lite-single.wasm (${SF_JS_TAG})..."
    curl -fsSL "https://github.com/nmrugg/stockfish.js/releases/download/${SF_JS_TAG}/stockfish-19-lite-single.wasm" \
      -o "$dir/stockfish-19-lite-single.wasm.tmp"
    verify_nonempty "$dir/stockfish-19-lite-single.wasm.tmp" "stockfish-19-lite-single.wasm"
    verify_sha256 "$dir/stockfish-19-lite-single.wasm.tmp" "$SHA_WEB_WASM" "stockfish-19-lite-single.wasm"
    mv "$dir/stockfish-19-lite-single.wasm.tmp" "$dir/stockfish-19-lite-single.wasm"
  fi
}

fetch_tar_bin() {
  local name="$1"
  local url="$2"
  local dest="$3"
  local expected_sha="$4"
  mkdir -p "$(dirname "$dest")"
  if [ -f "$dest" ]; then
    return
  fi
  echo "Downloading ${name} (${SF_TAG})..."
  local tmp
  tmp="$(make_tmp_dir)"
  curl -fsSL "$url" -o "$tmp/sf.tar.gz"
  verify_sha256 "$tmp/sf.tar.gz" "$expected_sha" "$name archive"
  tar -xzf "$tmp/sf.tar.gz" -C "$tmp"
  local bin
  bin="$(find "$tmp" -type f -name 'stockfish*' ! -name '*.tar.gz' ! -name '*.txt' ! -name '*.md' | head -n 1 || true)"
  if [ -z "$bin" ]; then
    echo "Error: could not locate stockfish binary inside ${name} archive" >&2
    exit 1
  fi
  cp "$bin" "$dest"
  chmod +x "$dest"
  verify_nonempty "$dest" "$name"
}

fetch_windows() {
  local dest="$OUT_ROOT/windows/stockfish.exe"
  mkdir -p "$(dirname "$dest")"
  if [ -f "$dest" ]; then
    return
  fi
  echo "Downloading Windows x86_64 Stockfish (${SF_TAG})..."
  local tmp
  tmp="$(make_tmp_dir)"
  curl -fsSL "https://github.com/official-stockfish/Stockfish/releases/download/${SF_TAG}/stockfish-windows-x86-64-universal.zip" \
    -o "$tmp/sf.zip"
  verify_sha256 "$tmp/sf.zip" "$SHA_WIN_ZIP" "Windows x86_64 Stockfish archive"
  unzip -q "$tmp/sf.zip" -d "$tmp"
  local bin
  bin="$(find "$tmp" -type f -name 'stockfish*.exe' | head -n 1 || true)"
  if [ -z "$bin" ]; then
    echo "Error: could not locate stockfish.exe inside Windows archive" >&2
    exit 1
  fi
  cp "$bin" "$dest"
  verify_nonempty "$dest" "Windows x86_64 Stockfish"
}

case "$TARGET" in
  web)     fetch_web ;;
  linux)   fetch_tar_bin "Linux x86_64 Stockfish" "https://github.com/official-stockfish/Stockfish/releases/download/${SF_TAG}/stockfish-linux-x86-64-universal.tar.gz" "$OUT_ROOT/linux/stockfish" "$SHA_LINUX_TAR" ;;
  windows) fetch_windows ;;
  macos)   fetch_tar_bin "macOS Universal Stockfish" "https://github.com/official-stockfish/Stockfish/releases/download/${SF_TAG}/stockfish-macos-universal.tar.gz" "$OUT_ROOT/macos/stockfish" "$SHA_MACOS_TAR" ;;
  android) fetch_tar_bin "Android arm64 Stockfish" "https://github.com/official-stockfish/Stockfish/releases/download/${SF_TAG}/stockfish-android-arm64-universal.tar.gz" "$OUT_ROOT/android/arm64-v8a/libstockfish.so" "$SHA_ANDROID_TAR" ;;
  all)
    fetch_web
    fetch_tar_bin "Linux x86_64 Stockfish" "https://github.com/official-stockfish/Stockfish/releases/download/${SF_TAG}/stockfish-linux-x86-64-universal.tar.gz" "$OUT_ROOT/linux/stockfish" "$SHA_LINUX_TAR"
    fetch_windows
    fetch_tar_bin "macOS Universal Stockfish" "https://github.com/official-stockfish/Stockfish/releases/download/${SF_TAG}/stockfish-macos-universal.tar.gz" "$OUT_ROOT/macos/stockfish" "$SHA_MACOS_TAR"
    fetch_tar_bin "Android arm64 Stockfish" "https://github.com/official-stockfish/Stockfish/releases/download/${SF_TAG}/stockfish-android-arm64-universal.tar.gz" "$OUT_ROOT/android/arm64-v8a/libstockfish.so" "$SHA_ANDROID_TAR"
    ;;
  *)
    echo "Unknown target: $TARGET (expected web|linux|windows|macos|android|all)" >&2
    exit 1
    ;;
esac

echo "Stockfish assets ready in $OUT_ROOT ($TARGET)."
