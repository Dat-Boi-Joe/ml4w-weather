// SPDX-License-Identifier: GPL-3.0-only
// Copyright (C) 2026 Joseph Waldron
import QtQuick
import QtQuick.Layouts
import qs.CustomTheme

// The location name in the card header. When the config has a `cities` list it
// gets a chevron and opens a dropdown (drawn inside `overlay`, an Item that
// covers the card) to switch the active city. Switching writes `city` to the
// config; the config watcher in WeatherData then re-fetches.
Item {
    id: menu

    property var weather: null
    property Item overlay: null
    // True while the card is open; closing the card closes the list.
    property bool panelOpen: true

    readonly property var cities: {
        let c = weather && weather.config ? weather.config.cities : null
        return Array.isArray(c) ? c.filter(s => typeof s === "string" && s !== "") : []
    }
    readonly property string active: weather && weather.config && weather.config.city
                                     ? weather.config.city : ""
    readonly property bool available: cities.length > 0
    property bool open: false
    // Set on pick, cleared once the re-fetch it triggers has finished.
    property bool pending: false

    // "Springfield Township, New Jersey" -> city on the first line, region below.
    readonly property string fullName: menu.weather ? menu.weather.location : ""
    readonly property int comma: fullName.indexOf(",")
    readonly property string cityPart: comma > 0 ? fullName.substring(0, comma).trim() : fullName
    readonly property string regionPart: comma > 0 ? fullName.substring(comma + 1).trim() : ""
    implicitHeight: lines.implicitHeight
    onPanelOpenChanged: if (!panelOpen) open = false
    onAvailableChanged: if (!available) open = false
    onOpenChanged: if (open) {
        let p = menu.mapToItem(menu.overlay, 0, menu.height + 4)
        list.x = p.x
        list.y = p.y
    }

    function pick(name: string): void {
        open = false
        if (name === active) return
        pending = true
        weather.setConfig("city", name)
        settle.restart()
    }
    Connections {
        target: menu.weather
        function onFetchingChanged() {
            if (menu.pending && !menu.weather.fetching && !settle.running) menu.pending = false
        }
    }
    // The config watcher starts the fetch shortly after the write; once this
    // grace period passes, stop showing "Loading…" unless a fetch is running.
    Timer { id: settle; interval: 1500; onTriggered: if (!menu.weather.fetching) menu.pending = false }

    ColumnLayout {
      id: lines
      anchors.left: parent.left
      anchors.right: parent.right
      anchors.top: parent.top
      spacing: 0
    RowLayout {
        Layout.fillWidth: true
        spacing: 5
        Text {
            id: label
            Layout.maximumWidth: menu.width - (menu.available ? 14 : 0)
            elide: Text.ElideRight
            text: menu.pending ? "Loading…" : menu.cityPart
            color: Theme.on_surface
            opacity: menu.pending ? 0.5 : 1
            font.family: Theme.fontFamily
            font.pixelSize: 15
            Behavior on opacity { NumberAnimation { duration: 120 } }
        }
        Canvas {
            id: chevron
            visible: menu.available
            implicitWidth: 9
            implicitHeight: 6
            Layout.alignment: Qt.AlignVCenter
            property color stroke: menu.open ? Theme.primary : Theme.on_surface_variant
            onStrokeChanged: requestPaint()
            onPaint: {
                let c = getContext("2d")
                c.reset()
                c.strokeStyle = stroke
                c.lineWidth = 1.6
                c.lineCap = "round"
                c.lineJoin = "round"
                c.beginPath()
                if (menu.open) { c.moveTo(1, 5); c.lineTo(4.5, 1.5); c.lineTo(8, 5) }
                else { c.moveTo(1, 1.5); c.lineTo(4.5, 5); c.lineTo(8, 1.5) }
                c.stroke()
            }
            Connections { target: menu; function onOpenChanged() { chevron.requestPaint() } }
        }
        Item { Layout.fillWidth: true }
    }
        // The region (state / country) under the city, smaller and dimmer.
        Text {
            visible: menu.regionPart !== "" && !menu.pending
            Layout.fillWidth: true
            elide: Text.ElideRight
            text: menu.regionPart
            color: Theme.on_surface_variant
            font.family: Theme.fontFamily
            font.pixelSize: 12
        }
    }

    MouseArea {
        anchors.fill: parent
        enabled: menu.available
        cursorShape: Qt.PointingHandCursor
        onClicked: menu.open = !menu.open
    }

    // Click-away catcher over the whole card, under the list.
    MouseArea {
        parent: menu.overlay
        anchors.fill: parent
        visible: menu.open
        z: 1
        onClicked: menu.open = false
    }

    Rectangle {
        id: list
        parent: menu.overlay
        visible: menu.open
        z: 2
        width: Math.min(menu.overlay ? menu.overlay.width - list.x - 12 : 220, 320)
        height: col.implicitHeight + 8
        radius: 8
        color: Theme.background
        border.width: 1
        border.color: Theme.primary

        Column {
            id: col
            x: 4; y: 4
            width: parent.width - 8
            Repeater {
                model: [""].concat(menu.cities)
                delegate: Item {
                    id: row
                    required property string modelData
                    width: col.width
                    height: 26
                    readonly property bool isActive: modelData === menu.active
                    Rectangle {
                        anchors.fill: parent
                        radius: 6
                        color: Theme.primary
                        opacity: rowMouse.containsMouse ? 0.12 : (row.isActive ? 0.16 : 0)
                    }
                    Text {
                        anchors.left: parent.left
                        anchors.leftMargin: 8
                        anchors.right: tick.left
                        anchors.rightMargin: 6
                        anchors.verticalCenter: parent.verticalCenter
                        elide: Text.ElideRight
                        text: row.modelData === "" ? "Current location (auto)" : row.modelData
                        color: row.isActive ? Theme.primary : Theme.on_surface
                        font.family: Theme.fontFamily
                        font.pixelSize: 14
                        font.bold: row.isActive
                    }
                    Text {
                        id: tick
                        anchors.right: parent.right
                        anchors.rightMargin: 8
                        anchors.verticalCenter: parent.verticalCenter
                        text: row.isActive ? "✓" : ""
                        color: Theme.primary
                        font.family: Theme.fontFamily
                        font.pixelSize: 14
                    }
                    MouseArea {
                        id: rowMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: menu.pick(row.modelData)
                    }
                }
            }
        }
    }
}
