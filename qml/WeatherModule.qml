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

    signal weatherToggleRequested()
    function activate(): void { root.weatherToggleRequested() }

    implicitWidth: label.implicitWidth
    implicitHeight: label.implicitHeight

    Rectangle {
        anchors.fill: label
        anchors.margins: -6
        radius: 8
        color: "transparent"
        border.color: Theme.primary
        border.width: 1
        opacity: root.focused ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 150 } }
    }

    Text {
        id: label
        anchors.centerIn: parent
        text: root.weather ? root.weather.currentText + (root.weather.hasData ? root.weather.unitLetter : "") : "--°"
        color: Theme.primary
        font.family: Theme.fontFamily
        font.pixelSize: 16
        font.bold: true
        opacity: (root.weather && root.weather.hasData) ? 1 : 0.5
    }

    MouseArea {
        anchors.fill: parent
        anchors.margins: -6
        cursorShape: Qt.PointingHandCursor
        onClicked: root.activate()
    }
}
