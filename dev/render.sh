#!/usr/bin/env bash
# Render the widget to a PNG without touching the live bar or your screen.
#
#   dev/render.sh OUT.png [WIDTH HEIGHT]
#
# Uses the QML in this checkout's qml/ and the real cache
# (~/.cache/ml4w-weather/weather.json; run bin/ml4w-weather-fetch first).
# Draws offscreen, so it is safe to run from several worktrees at once.
set -euo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
OUT="$(realpath -m "${1:?usage: dev/render.sh OUT.png [W H]}")"
W="${2:-460}"; H="${3:-560}"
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
            WeatherPanel { weather: wd; isOpen: true; openY: 0; showPanel: true; y: 0; x: 10 }
            WeatherModule { weather: wd; x: 20; y: $H - 40 }
        }
        Timer { interval: 1500; running: true; onTriggered: scene.grabToImage(function(r) { r.saveToFile("$OUT"); Qt.quit() }) }
    }
}
QML
QT_QPA_PLATFORM="${QT_QPA_PLATFORM:-offscreen}" timeout 20 qs -p "$D" -n >"$D/log.txt" 2>&1 || true
[ -s "$OUT" ] || { echo "render failed:"; grep -v "Qt 6.12" "$D/log.txt" | tail; exit 1; }
echo "$OUT"
