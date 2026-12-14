// SPDX-License-Identifier: GPL-3.0-only
// Copyright (C) 2026 Joseph Waldron

import QtQuick
import QtQuick.Layouts
import qs.CustomTheme

// Footer chips: "°F | °C" and "12h | 24h". Clicking writes the config.
RowLayout {
    id: chips
    property var weather: null
    spacing: 8

    component Seg: Text {
        property bool on: false
        signal picked()
        color: on ? Theme.primary : Theme.on_surface_variant
        opacity: on ? 1 : 0.6
        font.family: Theme.fontFamily
        font.pixelSize: 11
        font.bold: on
        MouseArea {
            anchors.fill: parent
            anchors.margins: -3
            cursorShape: Qt.PointingHandCursor
            onClicked: parent.picked()
        }
    }
    component Sep: Text {
        text: "|"
        color: Theme.on_surface_variant
        opacity: 0.4
        font.family: Theme.fontFamily
        font.pixelSize: 11
    }

    readonly property bool f: !weather || weather.units === "fahrenheit"
    readonly property bool h24: weather ? weather.use24h : false

    RowLayout {
        spacing: 4
        Seg { objectName: "chipF"; text: "°F"; on: chips.f; onPicked: chips.weather.setConfig("units", "fahrenheit") }
        Sep {}
        Seg { objectName: "chipC"; text: "°C"; on: !chips.f; onPicked: chips.weather.setConfig("units", "celsius") }
    }
    RowLayout {
        spacing: 4
        Seg { objectName: "chip12"; text: "12h"; on: !chips.h24; onPicked: chips.weather.setConfig("timeFormat", "12") }
        Sep {}
        Seg { objectName: "chip24"; text: "24h"; on: chips.h24; onPicked: chips.weather.setConfig("timeFormat", "24") }
    }
}
