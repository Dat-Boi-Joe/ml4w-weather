// SPDX-License-Identifier: GPL-3.0-only
// Copyright (C) 2026 Joseph Waldron
// Modelled on ML4W's ClockModule.qml (GPL-3.0),
// https://github.com/mylinuxforwork/dotfiles

import Quickshell
import QtQuick
import qs.CustomTheme

// The current temperature in the bar. Click (or Return when selected with the
// keyboard) opens the forecast panel.
Item {
    id: root

    // Set by StatusbarWindow.
    property var weather: null
    // Set by the keyboard navigation in StatusbarWindow.
    property bool focused: false
    // Set by the patched StatusbarWindow: the forecast card is showing.
    property bool panelOpen: false

    signal weatherToggleRequested()
    function activate(): void { root.weatherToggleRequested() }

    readonly property bool hasIcon: root.weather && root.weather.hasData
    implicitWidth: label.implicitWidth + (hasIcon ? 18 + 4 : 0)
    implicitHeight: label.implicitHeight

    Rectangle {
        anchors.fill: parent
        anchors.margins: -6
        radius: 8
        color: "transparent"
        border.color: Theme.primary
        border.width: 1
        opacity: root.focused ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 150 } }
    }

    WeatherIcon {
        visible: root.hasIcon
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        size: 18
        code: root.hasIcon ? root.weather.forecast.current.code : 0
        isDay: root.hasIcon ? root.weather.forecast.current.isDay : true
    }

    Text {
        id: label
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        text: root.weather ? root.weather.currentText + (root.weather.hasData ? root.weather.unitLetter : "") : "--°"
        color: Theme.primary
        font.family: Theme.fontFamily
        font.pixelSize: 16
        font.bold: true
        opacity: (root.weather && root.weather.hasData && !root.weather.stale) ? 1 : 0.5
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        anchors.margins: -6
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: { root.clickedSinceEnter = true; root.activate() }
        onExited: root.clickedSinceEnter = false
    }

    // Hover tooltip: appears once the pointer has rested ~400ms, never while
    // the card is open, and not again until the pointer leaves after a click.
    property bool clickedSinceEnter: false
    readonly property bool hovered: mouse.containsMouse
    readonly property bool tipWanted: hovered && !panelOpen && !clickedSinceEnter && hasIcon
    property bool tipArmed: false
    onTipWantedChanged: if (!tipWanted) tipArmed = false
    Timer {
        interval: 400
        running: root.tipWanted
        onTriggered: root.tipArmed = true
    }
    WeatherTooltip {
        weather: root.weather
        shown: root.tipArmed
        x: Math.round((root.width - width) / 2)
        y: root.height + 6 - pad
        z: 10
    }
}
