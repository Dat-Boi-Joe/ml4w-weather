#!/usr/bin/env bash
# Render the widget to a PNG without touching the live bar or your screen.
#
#   dev/render.sh OUT.png [WIDTH HEIGHT]
#
# Uses the QML in this checkout's qml/ and the real cache
# (~/.cache/ml4w-weather/weather.json; run bin/ml4w-weather-fetch first).
# Draws offscreen, so it is safe to run from several worktrees at once.
#
# Optional environment:
#   ML4W_WEATHER_CACHE=DIR   read DIR/weather.json instead of the real cache
#   ML4W_WEATHER_CONFIG=FILE read this config file instead of ~/.config/ml4w-weather/config.json
#   ML4W_RENDER_DAY=N        show day N (0 = today) in the hourly chart
#   ML4W_RENDER_SCALE=2      render at 2x for sharper images
#   ML4W_RENDER_MODULE_X/Y=N place the bar module at this scene position (default 20, H-40)
#   ML4W_RENDER_TIP=1        force the hover tooltip open
#   ML4W_RENDER_PANEL=1      save just the card (transparent background) instead of the scene
set -euo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
OUT="$(realpath -m "${1:?usage: dev/render.sh OUT.png [W H]}")"
W="${2:-460}"; H="${3:-560}"
GRAB=scene; [ -n "${ML4W_RENDER_PANEL:-}" ] && GRAB=pnl
D="$(mktemp -d)"; trap 'rm -rf "$D"' EXIT
mkdir -p "$D/App"
cp "$HERE"/qml/Weather*.qml "$D/App/"
ln -s "$HOME/.config/quickshell/CustomTheme" "$D/CustomTheme"
cat > "$D/shell.qml" <<QML
import Quickshell
import QtQuick
import "App"
ShellRoot {
    WeatherData { id: wd; fetchCommand: "/bin/true" }
    FloatingWindow {
        id: win
        implicitWidth: $W; implicitHeight: $H
        color: "#222"
        Rectangle {
            id: scene
            anchors.fill: parent
            color: "#222"
            WeatherPanel { id: pnl; weather: wd; isOpen: true; openY: 0; showPanel: true; y: 0; x: 10
                Component.onCompleted: dayIndex = ${ML4W_RENDER_DAY:-0} }
            WeatherModule { weather: wd; x: ${ML4W_RENDER_MODULE_X:-20}; y: ${ML4W_RENDER_MODULE_Y:-$((H - 40))}
                Component.onCompleted: if ("${ML4W_RENDER_TIP:-}" !== "") tipArmed = true }
        }
        Timer { interval: 1500; running: true; onTriggered: $GRAB.grabToImage(function(r) { r.saveToFile("$OUT"); Qt.quit() }) }
    }
}
QML
QT_SCALE_FACTOR="${ML4W_RENDER_SCALE:-1}" QT_QPA_PLATFORM="${QT_QPA_PLATFORM:-offscreen}" timeout 20 qs -p "$D" -n >"$D/log.txt" 2>&1 || true
[ -s "$OUT" ] || { echo "render failed:"; grep -v "Qt 6.12" "$D/log.txt" | tail; exit 1; }
echo "$OUT"
