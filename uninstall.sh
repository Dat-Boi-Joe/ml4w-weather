#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-only
# Copyright (C) 2026 Joseph Waldron
# Remove the weather widget from the ml4w Quickshell statusbar.
#
#   ./uninstall.sh [--purge] [--target DIR]
#
#   --purge  also delete your weather config, the cache and the saved state
set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TARGET="$HOME/.config/quickshell/StatusbarApp"
PURGE=0
STATUSBAR_CONFIG="$HOME/.config/ml4w-statusbar/config.json"
STATE_DIR="$HOME/.local/state/ml4w-weather"

while [ $# -gt 0 ]; do
    case "$1" in
        --purge)  PURGE=1; shift ;;
        --target) TARGET="${2:?--target needs a folder}"; shift 2 ;;
        -h|--help) sed -n '2,7p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
        *) echo "unknown option: $1" >&2; exit 2 ;;
    esac
done

say() { printf '\033[1m==>\033[0m %s\n' "$*"; }
TARGET="$(readlink -f "$TARGET")"
SW="$TARGET/StatusbarWindow.qml"

# Order matters for a running bar: stop referencing the widget, then delete it.
say "Removing the widget from the bar's module list"
python3 "$HERE/lib/modules.py" remove "$STATUSBAR_CONFIG" "$STATE_DIR/install.json" || true

if [ -f "$SW" ]; then
    say "Reverting StatusbarWindow.qml"
    python3 "$HERE/lib/patch.py" revert "$SW"
fi

say "Deleting installed files"
rm -f "$TARGET"/Weather{Data,Module,Panel}.qml "$HOME/.local/bin/ml4w-weather-fetch"
qs ipc call statusbar reload >/dev/null 2>&1 || true

if [ "$PURGE" = 1 ]; then
    say "Purging config, cache and state"
    rm -rf "$HOME/.config/ml4w-weather" "$HOME/.cache/ml4w-weather" "$STATE_DIR"
else
    rm -rf "$STATE_DIR"
    echo "Kept ~/.config/ml4w-weather (your settings). Use --purge to remove it too."
fi
echo "Done."
