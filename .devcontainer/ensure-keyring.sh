#!/usr/bin/env bash
set -euo pipefail

RUNTIME_DIR="${XDG_RUNTIME_DIR:-/tmp/runtime-$(id -un)}"
BUS_SOCKET="${RUNTIME_DIR}/bus"
export XDG_RUNTIME_DIR="${RUNTIME_DIR}"
export DBUS_SESSION_BUS_ADDRESS="unix:path=${BUS_SOCKET}"

KEYRING_DIR="${HOME}/.local/share/keyrings"

mkdir -p "${RUNTIME_DIR}" "${KEYRING_DIR}"
chmod 700 "${RUNTIME_DIR}" "${KEYRING_DIR}"

# Seed an unlocked container-local default keyring on first run (isolated from host).
if [ ! -f "${KEYRING_DIR}/default" ] && ! compgen -G "${KEYRING_DIR}/*.keyring" >/dev/null; then
  printf 'Default_keyring\n' > "${KEYRING_DIR}/default"
  cat <<'EOF' > "${KEYRING_DIR}/Default_keyring.keyring"
[keyring]
display-name=Default keyring
ctime=0
mtime=0
lock-on-idle=false
lock-after=false
EOF
  chmod 600 "${KEYRING_DIR}/default" "${KEYRING_DIR}/Default_keyring.keyring"
fi

# Start a single per-container D-Bus session bus if one is not already active.
if ! dbus-send --session --dest=org.freedesktop.DBus --type=method_call \
    --print-reply /org/freedesktop/DBus org.freedesktop.DBus.ListNames >/dev/null 2>&1; then
  rm -f "${BUS_SOCKET}"
  dbus-daemon --session --address="${DBUS_SESSION_BUS_ADDRESS}" --fork --nosyslog >/dev/null 2>&1
fi

# Start and unlock the container-local GNOME Keyring secrets service if not already owned on D-Bus.
if ! dbus-send --session --dest=org.freedesktop.DBus --type=method_call \
    --print-reply /org/freedesktop/DBus org.freedesktop.DBus.NameHasOwner \
    string:org.freedesktop.secrets 2>/dev/null | grep -q "boolean true"; then
  printf '\n' | gnome-keyring-daemon --daemonize --unlock --components=secrets >/dev/null 2>&1 || true
  gnome-keyring-daemon --start --components=secrets </dev/null >/dev/null 2>&1 || true
fi
