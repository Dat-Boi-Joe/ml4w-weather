// SPDX-License-Identifier: GPL-3.0-only
// Copyright (C) 2026 Joseph Waldron

import QtQuick
import QtQuick.Effects
import qs.CustomTheme

// The small hover card under the bar widget: location, conditions, feels-like
// and today's high/low. WeatherModule positions it and drives `shown`.
Item {
    id: tip

    property var weather: null
    property bool shown: false
    // Longest line before it is elided (a long "City, Region" name).
    readonly property int maxTextWidth: 240

    readonly property var today: (weather && weather.hasData && weather.daily.length > 0)
        ? weather.daily[0] : null
    readonly property string conditions: (weather && weather.hasData)
        ? weather.describe(weather.forecast.current.code) : ""

    // Room around the card for its shadow.
    readonly property int pad: 12
    implicitWidth: col.implicitWidth + 24 + 2 * pad
    implicitHeight: col.implicitHeight + 16 + 2 * pad
    width: implicitWidth
    height: implicitHeight

    visible: opacity > 0
    opacity: shown ? 1 : 0
    Behavior on opacity { NumberAnimation { duration: 120 } }

    Item {
        anchors.fill: parent
        anchors.margins: tip.pad

        RectangularShadow {
            anchors.fill: bg
            radius: bg.radius
            blur: 12
            color: Qt.rgba(Theme.shadow.r, Theme.shadow.g, Theme.shadow.b, 0.4)
        }

        Rectangle {
            id: bg
            anchors.fill: parent
            radius: 8
            color: Theme.background
            border.width: 1
            border.color: Theme.primary
        }

        Column {
            id: col
            anchors.centerIn: parent
            spacing: 2

            Text {
                text: tip.weather ? tip.weather.location : ""
                width: Math.min(implicitWidth, tip.maxTextWidth)
                elide: Text.ElideRight
                color: Theme.primary
                font.family: Theme.fontFamily
                font.pixelSize: 12
                font.bold: true
            }
            Text {
                visible: text !== ""
                text: tip.conditions
                color: Theme.primary
                font.family: Theme.fontFamily
                font.pixelSize: 11
            }
            Text {
                visible: tip.today !== null
                text: tip.today ? "Feels like " + tip.weather.fmt(tip.weather.forecast.current.feels) : ""
                color: Theme.primary
                font.family: Theme.fontFamily
                font.pixelSize: 11
            }
            Text {
                visible: text !== ""
                text: tip.weather ? tip.weather.nowcast : ""
                color: Theme.primary
                font.family: Theme.fontFamily
                font.pixelSize: 11
            }
            Text {
                visible: tip.today !== null
                text: tip.today ? "H " + tip.weather.fmt(tip.today.max) + " / L " + tip.weather.fmt(tip.today.min) : ""
                color: Theme.primary
                font.family: Theme.fontFamily
                font.pixelSize: 11
            }
        }
    }
}
