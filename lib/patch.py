#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-only
# Copyright (C) 2026 Joseph Waldron
# Contains excerpts of ML4W's StatusbarWindow.qml (GPL-3.0) as patch anchors,
# https://github.com/mylinuxforwork/dotfiles
"""Add (or remove) the weather hooks in ml4w's StatusbarWindow.qml.

    patch.py apply  FILE     insert the hooks
    patch.py revert FILE     take them out again, byte for byte
    patch.py check  FILE     report whether they are in (exit 0 = fully applied)

Every hook is an (original text, replacement text) pair. The text is matched
exactly, so if a future ml4w release changes one of these spots the script stops
and says which, rather than guessing. Nothing is written unless every pair can
be applied, so the file is never left half-patched.
"""
import sys

# fmt: off
PATCHES = [
# --- keyboard focus grab: stay active, and close the panel when it is cleared
("grab-active",
 "        active: root.barExpanded || root.calendarOpen || root.audioMenuOpen\n",
 "        active: root.barExpanded || root.calendarOpen || root.audioMenuOpen || root.weatherOpen // ml4w-weather\n"),

("grab-cleared",
 "        onCleared: {\n            root.calendarOpen = false\n",
 "        onCleared: {\n            root.calendarOpen = false\n            root.weatherOpen = false // ml4w-weather\n"),

# --- Escape closes the panel
("escape-shortcut",
 '        sequence: "Escape"\n'
 "        enabled: root.calendarOpen || root.audioMenuOpen\n"
 "        onActivated: {\n"
 "            if (root.audioMenuOpen)\n"
 "                root.volumeRef.closeOutputMenu()\n"
 "            else\n"
 "                root.calendarOpen = false\n",
 '        sequence: "Escape"\n'
 "        enabled: root.calendarOpen || root.audioMenuOpen || root.weatherOpen // ml4w-weather\n"
 "        onActivated: {\n"
 "            if (root.audioMenuOpen)\n"
 "                root.volumeRef.closeOutputMenu()\n"
 "            else if (root.weatherOpen) // ml4w-weather\n"
 "                root.weatherOpen = false\n"
 "            else\n"
 "                root.calendarOpen = false\n"),

# --- keep the window mapped / the bar revealed while the panel is showing
("window-visible",
 "    visible: (barEnabled || calendarPanel.showPanel) && ready\n",
 "    visible: (barEnabled || calendarPanel.showPanel || weatherPanel.showPanel) && ready // ml4w-weather\n"),

("revealed",
 "        || root.barExpanded || root.trayMenuOpen || root.calendarOpen\n",
 "        || root.barExpanded || root.trayMenuOpen || root.calendarOpen || root.weatherOpen // ml4w-weather\n"),

# --- room below the bar: the taller of the two panels
("reserve",
 "    readonly property int calendarReserve: calendarPanel.implicitHeight + 40\n",
 "    readonly property int calendarReserve: Math.max(calendarPanel.implicitHeight, weatherPanel.implicitHeight) + 40 // ml4w-weather\n"),

# --- let clicks reach the panel
("input-mask",
 "        // The output dropdown extends below the statusbar. Include it in the\n",
 "        // ml4w-weather: the forecast panel, so its chart is hoverable while it is showing.\n"
 "        Region {\n"
 "            x: Math.round(weatherPanel.x)\n"
 "            y: Math.max(0, Math.round(weatherPanel.y))\n"
 "            width: root.weatherOpen ? Math.round(weatherPanel.width) : 0\n"
 "            height: root.weatherOpen\n"
 "                ? Math.max(0, Math.round(weatherPanel.y + weatherPanel.height) - Math.max(0, Math.round(weatherPanel.y)))\n"
 "                : 0\n"
 "        }\n"
 "        // The output dropdown extends below the statusbar. Include it in the\n"),

# --- click outside closes it
("dismiss-click",
 "        enabled: root.calendarOpen || root.audioMenuOpen\n"
 "        acceptedButtons: Qt.LeftButton | Qt.RightButton\n"
 "        onClicked: {\n"
 "            root.calendarOpen = false\n",
 "        enabled: root.calendarOpen || root.audioMenuOpen || root.weatherOpen // ml4w-weather\n"
 "        acceptedButtons: Qt.LeftButton | Qt.RightButton\n"
 "        onClicked: {\n"
 "            root.calendarOpen = false\n"
 "            root.weatherOpen = false // ml4w-weather\n"),

("escape-keynav",
 "                if (root.calendarOpen)\n"
 "                    root.calendarOpen = false\n"
 "                else\n",
 "                if (root.weatherOpen) // ml4w-weather\n"
 "                    root.weatherOpen = false\n"
 "                else if (root.calendarOpen)\n"
 "                    root.calendarOpen = false\n"
 "                else\n"),

("activate-closes",
 "        if (m && m !== root.clockRef)\n"
 "            root.calendarOpen = false\n",
 "        if (m && m !== root.clockRef)\n"
 "            root.calendarOpen = false\n"
 "        if (m && m !== root.weatherRef) // ml4w-weather\n"
 "            root.weatherOpen = false\n"),

# --- the module itself, its state and IPC
("module",
 "    Component { id: cSwaync;     SwayncModule {} }\n",
 "    // ml4w-weather: state, the placed module, and \"qs ipc call weather ...\".\n"
 "    property bool weatherOpen: false\n"
 "    property var weatherRef: null\n"
 "    onWeatherOpenChanged: if (weatherOpen) calendarOpen = false\n"
 "    onCalendarOpenChanged: if (calendarOpen) weatherOpen = false\n"
 "    WeatherData { id: weatherData }\n"
 "    Component {\n"
 "        id: cWeather\n"
 "        WeatherModule {\n"
 "            id: weatherModule\n"
 "            weather: weatherData\n"
 "            onWeatherToggleRequested: root.weatherOpen = !root.weatherOpen\n"
 "            Component.onCompleted: root.weatherRef = weatherModule\n"
 "            Component.onDestruction: {\n"
 "                if (root.weatherRef === weatherModule)\n"
 "                    root.weatherRef = null\n"
 "            }\n"
 "        }\n"
 "    }\n"
 "    IpcHandler {\n"
 "        target: \"weather\"\n"
 "        function toggle(): void { root.weatherOpen = !root.weatherOpen }\n"
 "        function open(): void { root.weatherOpen = true }\n"
 "        function close(): void { root.weatherOpen = false }\n"
 "        function refresh(): void { weatherData.refresh() }\n"
 "    }\n"
 "    Component { id: cSwaync;     SwayncModule {} }\n"),

("module-map",
 '        "powerprofile": cPowerProfile\n    })\n',
 '        "powerprofile": cPowerProfile,\n        "weather":      cWeather // ml4w-weather\n    })\n'),

# --- the panel, drawn on top of the pill like the calendar
("panel",
 "    // This dropdown lives in the statusbar layer surface itself so its rows\n",
 "    // ml4w-weather: the forecast panel, hung under the weather module.\n"
 "    WeatherPanel {\n"
 "        id: weatherPanel\n"
 "        weather: weatherData\n"
 "        isOpen: root.weatherOpen\n"
 "\n"
 "        x: {\n"
 "            // Sum the x offsets up the chain (loader -> area -> pill) to get\n"
 "            // window coordinates; mapToItem is unreliable on a layer surface.\n"
 "            let it = root.weatherRef\n"
 "            if (!it)\n"
 "                return Math.round((root.width - width) / 2)\n"
 "            let center = it.width / 2\n"
 "            while (it) {\n"
 "                center += it.x\n"
 "                it = it.parent\n"
 "            }\n"
 "            return Math.round(Math.max(8,\n"
 "                Math.min(root.width - width - 8, center - width / 2)))\n"
 "        }\n"
 "        readonly property int weatherGap: 26\n"
 "        openY: Math.round(pill.y + pill.height + weatherGap - cardInset)\n"
 "    }\n"
 "\n"
 "    // This dropdown lives in the statusbar layer surface itself so its rows\n"),
# --- tell the module when the card is open, so its hover tooltip stays hidden
("module-open",
 "    // ==========================================\n    // CENTERED PILL\n",
 "    // ml4w-weather: the module hides its hover tooltip while the card is open.\n"
 "    Binding { target: root.weatherRef; property: \"panelOpen\"; value: root.weatherOpen }\n"
 "\n"
 "    // ==========================================\n    // CENTERED PILL\n"),
]
# fmt: on


def load(path):
    with open(path, encoding="utf-8") as f:
        return f.read()


def apply(text):
    for name, old, new in PATCHES:
        if new in text:
            continue
        n = text.count(old)
        if n != 1:
            raise SystemExit(
                f"cannot patch '{name}': expected its anchor text once, found {n}x.\n"
                "This ml4w version differs from what the installer was written "
                "against; nothing was changed."
            )
        text = text.replace(old, new)
    return text


def revert(text):
    for name, old, new in reversed(PATCHES):
        if new not in text:
            continue
        if text.count(new) != 1:
            raise SystemExit(f"cannot revert '{name}': patched text found {text.count(new)}x")
        text = text.replace(new, old)
    return text


def main():
    if len(sys.argv) != 3 or sys.argv[1] not in ("apply", "revert", "check"):
        raise SystemExit(__doc__)
    cmd, path = sys.argv[1:]
    text = load(path)
    if cmd == "check":
        missing = [n for n, _, new in PATCHES if new not in text]
        if missing:
            print("not applied:", ", ".join(missing))
            sys.exit(1)
        print("all hooks present")
        return
    result = apply(text) if cmd == "apply" else revert(text)
    if result == text:
        print("already " + ("applied" if cmd == "apply" else "reverted") + "; no change")
        return
    with open(path, "w", encoding="utf-8") as f:
        f.write(result)
    print(("applied" if cmd == "apply" else "reverted") + f" {len(PATCHES)} hooks")


main()
