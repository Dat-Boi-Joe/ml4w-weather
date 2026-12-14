#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-only
# Copyright (C) 2026 Joseph Waldron
# Install the weather widget into the ml4w Quickshell statusbar.
#
#   ./install.sh [--area center|left|right] [--replace MODULE] [--target DIR] [--no-bar]
#
#   --area   which part of the bar gets the widget (default: center, after the clock)
#   --replace take over this module's slot in that area (e.g. --area left --replace terminal);
#            uninstall puts it back
#   --target the ml4w StatusbarApp folder (default: ~/.config/quickshell/StatusbarApp)
#   --no-bar install everything but leave the module list alone
#
# Safe to run again. Undo with ./uninstall.sh.
set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TARGET="$HOME/.config/quickshell/StatusbarApp"
AREA=center
ADD_TO_BAR=1
REPLACE=""
STATUSBAR_CONFIG="$HOME/.config/ml4w-statusbar/config.json"
WEATHER_CONFIG_DIR="$HOME/.config/ml4w-weather"
BIN_DIR="$HOME/.local/bin"
STATE_DIR="$HOME/.local/state/ml4w-weather"

while [ $# -gt 0 ]; do
    case "$1" in
        --area)   AREA="${2:?--area needs a value}"; shift 2 ;;
        --replace) REPLACE="${2:?--replace needs a module name}"; shift 2 ;;
        --target) TARGET="${2:?--target needs a folder}"; shift 2 ;;
        --no-bar) ADD_TO_BAR=0; shift ;;
        -h|--help) sed -n '2,12p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
        *) echo "unknown option: $1" >&2; exit 2 ;;
    esac
done

say() { printf '\033[1m==>\033[0m %s\n' "$*"; }
die() { echo "install: $*" >&2; exit 1; }

for c in curl jq python3; do command -v "$c" >/dev/null || die "$c is required"; done
case "$AREA" in left|center|right) ;; *) die "--area must be left, center or right" ;; esac

# ml4w's config is usually a symlink into a dotfiles checkout; patch the real files.
TARGET="$(readlink -f "$TARGET")"
SW="$TARGET/StatusbarWindow.qml"
[ -f "$SW" ] || die "can't find $SW — is ml4w's Quickshell statusbar installed? (use --target)"
[ -d "$TARGET/../CustomTheme" ] || die "$TARGET/../CustomTheme is missing; this doesn't look like an ml4w Quickshell config"

# 1. Make sure the hooks fit this ml4w version *before* changing anything.
tmp="$(mktemp)"; trap 'rm -f "$tmp"' EXIT
cp "$SW" "$tmp"
python3 "$HERE/lib/patch.py" apply "$tmp" >/dev/null || die "the statusbar file doesn't match what this installer expects (see above)"

mkdir -p "$STATE_DIR" "$BIN_DIR" "$WEATHER_CONFIG_DIR"

# 2. Keep a pristine copy the first time, in case something goes wrong later.
if [ ! -f "$STATE_DIR/StatusbarWindow.qml.orig" ] && ! python3 "$HERE/lib/patch.py" check "$SW" >/dev/null 2>&1; then
    cp "$SW" "$STATE_DIR/StatusbarWindow.qml.orig"
fi

# 3. Files. The QML goes in last-but-one so the running bar never sees a hook
#    that points at a component that isn't there yet.
say "Installing fetch script to $BIN_DIR"
install -m 755 "$HERE/bin/ml4w-weather-fetch" "$BIN_DIR/ml4w-weather-fetch"

if [ ! -f "$WEATHER_CONFIG_DIR/config.json" ]; then
    say "Creating $WEATHER_CONFIG_DIR/config.json"
    install -m 644 "$HERE/config/config.json" "$WEATHER_CONFIG_DIR/config.json"
else
    say "Keeping your existing $WEATHER_CONFIG_DIR/config.json"
fi

say "Copying QML into $TARGET"
for f in "$HERE"/qml/Weather*.qml; do
    install -m 644 "$f" "$TARGET/$(basename "$f")"
done

say "Patching StatusbarWindow.qml"
python3 "$HERE/lib/patch.py" apply "$SW"

if [ "$ADD_TO_BAR" = 1 ]; then
    say "Adding the widget to the $AREA of the bar ($STATUSBAR_CONFIG)"
    python3 "$HERE/lib/modules.py" add "$STATUSBAR_CONFIG" "$SW" "$AREA" "$STATE_DIR/install.json" $REPLACE \
        || echo "   (couldn't edit the config; add \"weather\" to modules.$AREA yourself)"
fi

# 4. Prime the cache so the bar has a number straight away, then nudge the bar.
say "Fetching the forecast"
"$BIN_DIR/ml4w-weather-fetch" || echo "   (first fetch failed; the bar will retry — check your network, or set \"city\")"
qs ipc call statusbar reload >/dev/null 2>&1 || true
# Quickshell hot-reloads while the files above are still being written and can
# keep a half-copied version; touching them once everything is in place makes
# it reload again from the finished files.
sleep 1
touch "$TARGET"/Weather*.qml "$SW"

cat <<MSG

Done. Quickshell reloads on its own; the temperature should be in the bar now.
  Change city / units:  $WEATHER_CONFIG_DIR/config.json
  Open from a keybind:  qs ipc call weather toggle
  Remove it again:      $HERE/uninstall.sh
MSG
