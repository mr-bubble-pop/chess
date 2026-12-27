#!/usr/bin/env bash
set -euo pipefail

AGY_CONFIG_DIR="${HOME}/.gemini/antigravity-cli"
AGY_SETTINGS_FILE="${AGY_CONFIG_DIR}/settings.json"
DEFAULT_SETTINGS_FILE="/etc/antigravity-cli/default-settings.json"

mkdir -p "${AGY_CONFIG_DIR}" "${HOME}/.android" "${HOME}/.config/godot" "${HOME}/.cache/emscripten"

# Seed Antigravity CLI settings on first run while preserving user customizations across rebuilds.
if [ ! -f "${AGY_SETTINGS_FILE}" ] && [ -f "${DEFAULT_SETTINGS_FILE}" ]; then
  cp "${DEFAULT_SETTINGS_FILE}" "${AGY_SETTINGS_FILE}"
fi

# Generate a container-local Android debug keystore if not already present (for Godot APK exports).
DEBUG_KEYSTORE="${HOME}/.android/debug.keystore"
if [ ! -f "${DEBUG_KEYSTORE}" ]; then
  keytool -genkeypair -v \
    -keystore "${DEBUG_KEYSTORE}" \
    -storepass android \
    -alias androiddebugkey \
    -keypass android \
    -keyalg RSA \
    -keysize 2048 \
    -validity 10000 \
    -dname "CN=Android Debug,O=Android,C=US" >/dev/null 2>&1
fi

# Seed Godot editor settings with Android SDK/JDK/keystore paths so headless APK exports work immediately.
GODOT_MINOR="${GODOT_VERSION%.*}"
GODOT_SETTINGS_FILE="${HOME}/.config/godot/editor_settings-${GODOT_MINOR}.tres"
if [ ! -f "${GODOT_SETTINGS_FILE}" ]; then
  cat <<EOF > "${GODOT_SETTINGS_FILE}"
[gd_resource type="EditorSettings" format=3]

[resource]
export/android/java_sdk_path = "${JAVA_HOME:-/usr/lib/jvm/java-17-openjdk-amd64}"
export/android/android_sdk_path = "${ANDROID_SDK_ROOT:-/opt/android-sdk}"
export/android/debug_keystore = "${DEBUG_KEYSTORE}"
export/android/debug_keystore_user = "androiddebugkey"
export/android/debug_keystore_pass = "android"
EOF
fi

# Start and verify the isolated container-local D-Bus + GNOME Keyring secrets service.
KEYRING_STATUS="unavailable"
if [ -x /usr/local/bin/ensure-keyring.sh ]; then
  /usr/local/bin/ensure-keyring.sh
  if printf 'ok' | secret-tool store --label="devcontainer-healthcheck" app devcontainer-check key health >/dev/null 2>&1 \
      && [ "$(secret-tool lookup app devcontainer-check key health 2>/dev/null || true)" = "ok" ]; then
    secret-tool clear app devcontainer-check key health >/dev/null 2>&1 || true
    KEYRING_STATUS="ok (isolated container-local volume)"
  fi
fi

echo "=== Cross-Platform Chess Game Secure DevContainer Ready ==="
echo "User:          $(id -un) (uid=$(id -u), gid=$(id -g))"
echo "Sudo present:  $(command -v sudo >/dev/null 2>&1 && echo 'YES (unexpected)' || echo 'no (isolated)')"
echo "Keyring:       ${KEYRING_STATUS}"
echo "Godot:         $(godot --version 2>/dev/null || echo 'not installed')"
echo "Templates:     ${HOME}/.local/share/godot/export_templates/${GODOT_VERSION}.stable"
echo "Rust:          $(rustc --version 2>/dev/null || echo 'not installed')"
echo "Rust targets:  $(rustup target list --installed 2>/dev/null | tr '\n' ' ' || echo 'none')"
echo "MinGW-w64:     $(x86_64-w64-mingw32-gcc --version 2>/dev/null | head -n 1 || echo 'not installed')"
echo "Emscripten:    $(emcc --version 2>/dev/null | head -n 1 || echo 'not installed')"
echo "Java:          $(java -version 2>&1 | head -n 1 || echo 'not installed')"
echo "Android SDK:   ${ANDROID_SDK_ROOT} (NDK: ${ANDROID_NDK_ROOT})"
echo "Stockfish:     $( (printf 'uci\nquit\n' | stockfish 2>/dev/null | awk '/^id name /{print substr($0, 9); exit}') || echo 'not installed' )"
echo "Python chess:  $(python3 -c 'import chess, onnxruntime; print(f"python-chess {chess.__version__}, onnxruntime {onnxruntime.__version__}")' 2>/dev/null || echo 'check /opt/chess-venv')"
echo "Chromium:      $(chromium --version 2>/dev/null || echo 'not installed')"
echo "Antigravity:   $(agy --version 2>/dev/null || command -v agy)"
echo ""
echo "Next steps:"
echo "  1. Run 'agy' once to sign in; your OAuth session persists in the container-local keyring volume."
echo "  2. Export Web builds and preview with: serve-godot-web ./build/web 8060"
echo "     Then open http://localhost:8060 in your host browser (includes COOP/COEP headers)."
