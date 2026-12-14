// SPDX-License-Identifier: GPL-3.0-only
// Copyright (C) 2026 Joseph Waldron
// Card styling and panel mechanics adapted from ML4W's CalendarPanel.qml (GPL-3.0),
// https://github.com/mylinuxforwork/dotfiles

import Quickshell
import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import qs.CustomTheme

// The forecast card that drops out of the weather module: today's temperature
// curve, then a high/low bar for each of the next seven days.
//
// Like CalendarPanel this is a plain Item inside the statusbar's own window
// (see the note there on why it is not a separate surface). StatusbarWindow
// positions it: `openY` is where it sits when open, and it slides up out of the
// window when closed.
Item {
    id: panel

    property bool isOpen: false
    property real openY: 0
    property bool showPanel: false
    // The WeatherData instance, set by StatusbarWindow.
    property var weather: null

    // The card is inset inside the item so its shadow has room.
    readonly property int cardInset: 20
    implicitWidth: 480
    implicitHeight: 610
    width: implicitWidth
    height: implicitHeight
    visible: showPanel

    readonly property real hiddenY: -height - 20
    y: isOpen ? openY : hiddenY

    Behavior on y {
        NumberAnimation {
            duration: 350
            easing.type: Easing.OutQuint
            onRunningChanged: {
                if (!running && !panel.isOpen)
                    panel.showPanel = false
            }
        }
    }

    onIsOpenChanged: {
        if (!isOpen) return
        showPanel = true
        dayIndex = 0
        metric = "temp"
        // Opening the panel is a good moment to be fresh, if the data is old.
        if (weather && weather.forecast
                && (Date.now() / 1000 - weather.forecast.updated) > 5 * 60)
            weather.refresh()
    }

    // Clicks on the card that miss a button must not reach the window-level
    // area that closes the panel.
    MouseArea {
        anchors.fill: parent
        anchors.margins: panel.cardInset
        acceptedButtons: Qt.LeftButton | Qt.RightButton
    }

    readonly property var w: panel.weather
    readonly property var days: w ? w.daily : []
    readonly property var today: (w && w.hasData && w.daily.length > 0) ? w.daily[0] : null

    // Range shared by every bar in the week list.
    readonly property real weekMin: {
        let m = 1e9
        for (let d of days) m = Math.min(m, d.min)
        return m
    }
    readonly property real weekMax: {
        let m = -1e9
        for (let d of days) m = Math.max(m, d.max)
        return m
    }

    function dayLabel(dateStr: string, index: int): string {
        if (index === 0) return "Today"
        let p = dateStr.split("-")
        return Qt.formatDate(new Date(parseInt(p[0]), parseInt(p[1]) - 1, parseInt(p[2])), "ddd")
    }

    // Which day the hourly chart shows: 0 = today.
    property int dayIndex: 0
    // What the hourly chart plots: "temp", "rain" or "wind".
    property string metric: "temp"

    function dayTitle(index: int): string {
        if (index === 0) return "TODAY"
        if (index === 1) return "TOMORROW"
        let p = days[index].date.split("-")
        return Qt.formatDate(new Date(parseInt(p[0]), parseInt(p[1]) - 1, parseInt(p[2])), "dddd").toUpperCase()
    }

    function hourLabel(h: int): string {
        if (w && w.use24h) return String(h).padStart(2, "0")
        if (h === 0) return "12a"
        if (h === 12) return "12p"
        return h < 12 ? h + "a" : (h - 12) + "p"
    }

    Item {
        anchors.fill: parent
        anchors.margins: panel.cardInset

        RectangularShadow {
            anchors.fill: bg
            radius: bg.radius
            blur: 15
            color: Qt.rgba(Theme.shadow.r, Theme.shadow.g, Theme.shadow.b, 0.4)
        }

        Rectangle {
            id: bg
            anchors.fill: parent
            radius: 10
            opacity: 0.95
            gradient: Gradient {
                orientation: Gradient.Vertical
                GradientStop { position: 0.0; color: Theme.primary }
                GradientStop { position: 1.0; color: Theme.on_primary }
            }
            Rectangle {
                anchors.fill: parent
                anchors.margins: 2
                radius: parent.radius - 2
                color: Theme.background
            }
        }

        // Holds the city dropdown above the card content (see WeatherCityMenu).
        Item { id: cityOverlay; anchors.fill: parent; z: 10 }

        // Shown until the first forecast arrives (or if it never does).
        Text {
            anchors.centerIn: parent
            visible: !(panel.w && panel.w.hasData)
            width: parent.width - 60
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            color: Theme.on_surface_variant
            font.family: Theme.fontFamily
            font.pixelSize: 14
            text: panel.w && panel.w.error !== ""
                ? "Couldn't load the weather.\n" + panel.w.error
                : "Loading weather…"
        }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 18
            spacing: 10
            visible: panel.w && panel.w.hasData

            // --- NOW ---------------------------------------------------------
            RowLayout {
                Layout.fillWidth: true
                Layout.preferredHeight: 64
                spacing: 12

                WeatherIcon {
                    size: 40
                    code: panel.w && panel.w.hasData ? panel.w.forecast.current.code : 0
                    isDay: panel.w && panel.w.hasData ? panel.w.forecast.current.isDay : true
                }
                Text {
                    text: panel.w ? panel.w.currentText : ""
                    color: Theme.primary
                    font.family: Theme.fontFamily
                    font.pixelSize: 46
                    font.bold: true
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2
                    WeatherCityMenu {
                        Layout.fillWidth: true
                        weather: panel.w
                        overlay: cityOverlay
                        panelOpen: panel.isOpen
                    }
                    Text {
                        text: panel.w && panel.w.hasData
                            ? panel.w.describe(panel.w.forecast.current.code) + "  ·  Feels like " + panel.w.fmt(panel.w.forecast.current.feels)
                            : ""
                        color: Theme.on_surface_variant
                        font.family: Theme.fontFamily
                        font.pixelSize: 12
                    }
                    Text {
                        // Hidden (and taking no space) when there is no nowcast.
                        visible: text !== ""
                        text: panel.w ? panel.w.nowcast : ""
                        color: Theme.primary
                        font.family: Theme.fontFamily
                        font.pixelSize: 12
                    }
                }
                ColumnLayout {
                    spacing: 2
                    Text {
                        Layout.alignment: Qt.AlignRight
                        text: panel.today ? "H " + panel.w.fmt(panel.today.max) : ""
                        color: Theme.on_surface
                        font.family: Theme.fontFamily
                        font.pixelSize: 14
                    }
                    Text {
                        Layout.alignment: Qt.AlignRight
                        text: panel.today ? "L " + panel.w.fmt(panel.today.min) : ""
                        color: Theme.on_surface_variant
                        font.family: Theme.fontFamily
                        font.pixelSize: 14
                    }
                }
            }

            // --- DETAILS: rain / wind / humidity / sun tiles ------------------
            WeatherDetails {
                Layout.fillWidth: true
                weather: panel.w
            }

            // --- TODAY: hourly curve ------------------------------------------
            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                Text {
                    text: panel.days.length > panel.dayIndex ? panel.dayTitle(panel.dayIndex) : "TODAY"
                    color: Theme.on_surface_variant
                    font.family: Theme.fontFamily
                    font.pixelSize: 11
                    font.letterSpacing: 1.5
                }
                Item { Layout.fillWidth: true }
                Repeater {
                    model: [["temp", "Temp"], ["rain", "Rain"], ["wind", "Wind"]]
                    delegate: Text {
                        required property var modelData
                        text: modelData[1]
                        color: panel.metric === modelData[0] ? Theme.primary : Theme.on_surface_variant
                        font.family: Theme.fontFamily
                        font.pixelSize: 11
                        font.bold: panel.metric === modelData[0]
                        MouseArea {
                            anchors.fill: parent
                            anchors.margins: -4
                            cursorShape: Qt.PointingHandCursor
                            onClicked: panel.metric = parent.modelData[0]
                        }
                    }
                }
                Item { Layout.fillWidth: true }
                Repeater {
                    model: [-1, 1]
                    delegate: Text {
                        required property int modelData
                        readonly property bool ok: panel.dayIndex + modelData >= 0
                                                   && panel.dayIndex + modelData < panel.days.length
                        text: modelData < 0 ? "‹" : "›"
                        color: Theme.on_surface_variant
                        opacity: ok ? 1 : 0.3
                        font.family: Theme.fontFamily
                        font.pixelSize: 16
                        MouseArea {
                            anchors.fill: parent
                            anchors.margins: -6
                            enabled: parent.ok
                            cursorShape: Qt.PointingHandCursor
                            onClicked: panel.dayIndex += parent.modelData
                        }
                    }
                }
            }

            Item {
                id: chart
                Layout.fillWidth: true
                Layout.preferredHeight: 112

                readonly property var pts: (panel.w && panel.days.length > panel.dayIndex)
                                              ? panel.w.hoursFor(panel.days[panel.dayIndex].date) : []
                // Room for the axis labels under the curve and for the
                // min/max labels above and below it.
                readonly property real padTop: 16
                readonly property real padBottom: 30
                property int hovered: -1

                // The plotted value of an hour for the selected metric.
                function val(p: var): real {
                    return panel.metric === "rain" ? (p.precipProb ?? 0)
                         : panel.metric === "wind" ? (p.wind ?? 0) : p.temp
                }
                function fmtVal(p: var): string {
                    return panel.metric === "rain" ? Math.round(val(p)) + "%"
                         : panel.metric === "wind" ? Math.round(val(p)) + " " + (panel.w.forecast.windUnit ?? "")
                         : panel.w.fmt(p.temp)
                }
                function lo(): real {
                    if (panel.metric === "rain" || panel.metric === "wind") return 0
                    let m = 1e9
                    for (let p of pts) m = Math.min(m, val(p))
                    return m
                }
                function hi(): real {
                    if (panel.metric === "rain") return 100
                    let m = -1e9
                    for (let p of pts) m = Math.max(m, val(p))
                    return panel.metric === "wind" ? Math.max(m, 1) : m
                }
                function xOf(hour: int): real { return hour / 23 * width }
                function yOf(temp: real): real {
                    let a = lo(), b = hi()
                    let f = b > a ? (temp - a) / (b - a) : 0.5
                    return padTop + (1 - f) * (height - padTop - padBottom)
                }

                onPtsChanged: canvas.requestPaint()
                Connections {
                    target: panel
                    function onMetricChanged() { canvas.requestPaint() }
                }
                onWidthChanged: canvas.requestPaint()
                onHoveredChanged: canvas.requestPaint()
                Connections {
                    target: Theme
                    function onPrimaryChanged() { canvas.requestPaint() }
                }

                Canvas {
                    id: canvas
                    anchors.fill: parent
                    onPaint: {
                        let ctx = getContext("2d")
                        ctx.reset()
                        let pts = chart.pts
                        if (pts.length < 2) return
                        let base = chart.height - chart.padBottom

                        // Filled area under the curve.
                        let g = ctx.createLinearGradient(0, chart.padTop, 0, base)
                        g.addColorStop(0, Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.35))
                        g.addColorStop(1, Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0))
                        ctx.beginPath()
                        ctx.moveTo(chart.xOf(pts[0].hour), base)
                        for (let p of pts) ctx.lineTo(chart.xOf(p.hour), chart.yOf(chart.val(p)))
                        ctx.lineTo(chart.xOf(pts[pts.length - 1].hour), base)
                        ctx.closePath()
                        ctx.fillStyle = g
                        ctx.fill()

                        // The line.
                        ctx.beginPath()
                        for (let i = 0; i < pts.length; i++) {
                            let x = chart.xOf(pts[i].hour), y = chart.yOf(chart.val(pts[i]))
                            if (i === 0) ctx.moveTo(x, y); else ctx.lineTo(x, y)
                        }
                        ctx.strokeStyle = Theme.primary
                        ctx.lineWidth = 2
                        ctx.lineJoin = "round"
                        ctx.stroke()

                        // Marker for the hovered hour, else for now (today only).
                        let hr = chart.hovered >= 0 ? chart.hovered : (panel.dayIndex === 0 ? panel.w.nowHour : -1)
                        if (hr < 0) return
                        let pt = pts[Math.min(hr, pts.length - 1)]
                        let px = chart.xOf(pt.hour), py = chart.yOf(chart.val(pt))
                        ctx.strokeStyle = Qt.rgba(Theme.on_surface_variant.r, Theme.on_surface_variant.g, Theme.on_surface_variant.b, 0.5)
                        ctx.lineWidth = 1
                        ctx.setLineDash([3, 3])
                        ctx.beginPath(); ctx.moveTo(px, chart.padTop); ctx.lineTo(px, base); ctx.stroke()
                        ctx.setLineDash([])
                        ctx.beginPath(); ctx.arc(px, py, 4.5, 0, Math.PI * 2)
                        ctx.fillStyle = Theme.primary; ctx.fill()
                        ctx.lineWidth = 2; ctx.strokeStyle = Theme.background; ctx.stroke()
                    }
                }

                // Temperature label that follows the marker.
                Text {
                    readonly property int hr: chart.hovered >= 0 ? chart.hovered
                                              : (panel.w && panel.dayIndex === 0 ? panel.w.nowHour : -1)
                    readonly property var pt: hr >= 0 && chart.pts.length > hr ? chart.pts[hr] : null
                    visible: pt !== null
                    text: pt ? (chart.hovered >= 0 ? panel.hourLabel(hr) + "  " : "") + chart.fmtVal(pt) : ""
                    color: Theme.on_surface
                    font.family: Theme.fontFamily
                    font.pixelSize: 12
                    font.bold: true
                    x: pt ? Math.max(0, Math.min(chart.width - width, chart.xOf(hr) - width / 2)) : 0
                    y: pt ? Math.max(0, chart.yOf(chart.val(pt)) - 22) : 0
                }

                // Hour axis.
                Repeater {
                    model: [0, 6, 12, 18]
                    delegate: Text {
                        required property int modelData
                        text: panel.hourLabel(modelData)
                        color: Theme.on_surface_variant
                        font.family: Theme.fontFamily
                        font.pixelSize: 11
                        y: chart.height - 16
                        x: Math.min(chart.width - width, chart.xOf(modelData))
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    hoverEnabled: true
                    onPositionChanged: mouse => {
                        chart.hovered = Math.max(0, Math.min(23, Math.round(mouse.x / chart.width * 23)))
                    }
                    onExited: chart.hovered = -1
                }
            }

            // --- THIS WEEK: high/low bars -------------------------------------
            Text {
                text: "THIS WEEK"
                color: Theme.on_surface_variant
                font.family: Theme.fontFamily
                font.pixelSize: 11
                font.letterSpacing: 1.5
            }

            Repeater {
                model: panel.days
                // Click a day to show its hourly curve in the chart above.
                delegate: Item {
                    id: dayRow
                    required property var modelData
                    required property int index
                    Layout.fillWidth: true
                    Layout.preferredHeight: 18

                    Rectangle {
                        anchors.fill: parent
                        anchors.leftMargin: -6
                        anchors.rightMargin: -6
                        radius: 6
                        color: Theme.primary
                        opacity: panel.dayIndex === dayRow.index ? 0.16
                                 : (dayMouse.containsMouse ? 0.08 : 0)
                        Behavior on opacity { NumberAnimation { duration: 120 } }
                    }
                    MouseArea {
                        id: dayMouse
                        anchors.fill: parent
                        anchors.leftMargin: -6
                        anchors.rightMargin: -6
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: panel.dayIndex = dayRow.index
                    }

                    RowLayout {
                    anchors.fill: parent
                    spacing: 10

                    Text {
                        Layout.preferredWidth: 46
                        text: panel.dayLabel(modelData.date, index)
                        color: index === 0 ? Theme.primary : Theme.on_surface
                        font.family: Theme.fontFamily
                        font.pixelSize: 14
                        font.bold: index === 0
                    }
                    Text {
                        Layout.preferredWidth: 32
                        horizontalAlignment: Text.AlignRight
                        text: panel.w.fmt(modelData.min)
                        color: Theme.on_surface_variant
                        font.family: Theme.fontFamily
                        font.pixelSize: 14
                    }
                    Item {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 6
                        Layout.alignment: Qt.AlignVCenter
                        Rectangle {
                            anchors.fill: parent
                            radius: 3
                            color: Theme.outline_variant
                        }
                        Rectangle {
                            readonly property real span: Math.max(1, panel.weekMax - panel.weekMin)
                            x: (modelData.min - panel.weekMin) / span * parent.width
                            width: Math.max(6, (modelData.max - modelData.min) / span * parent.width)
                            height: parent.height
                            radius: 3
                            color: Theme.primary
                        }
                    }
                    Text {
                        Layout.preferredWidth: 32
                        text: panel.w.fmt(modelData.max)
                        color: Theme.on_surface
                        font.family: Theme.fontFamily
                        font.pixelSize: 14
                    }
                    WeatherIcon {
                        size: 18
                        code: modelData.code
                    }
                    // Chance of rain (blank under 10% so rows stay aligned)
                    Text {
                        Layout.preferredWidth: 30
                        horizontalAlignment: Text.AlignLeft
                        text: modelData.precipProbMax >= 10 ? modelData.precipProbMax + "%" : ""
                        color: Theme.on_surface_variant
                        opacity: 0.7
                        font.family: Theme.fontFamily
                        font.pixelSize: 11
                    }
                }
                }
                }

            Item { Layout.fillHeight: true }

            // --- FOOTER: status (left) and controls (right) ------------------
            // Each feature adds one item in its own slot. Keep items small:
            // the row is 18px high.
            RowLayout {
                id: footer
                Layout.fillWidth: true
                Layout.preferredHeight: 18
                spacing: 8

                // ---- FOOTER SLOT (left): updated-time / refresh ------------
                Item {
                    id: refreshBtn
                    Layout.preferredWidth: 14
                    Layout.preferredHeight: 14
                    opacity: panel.weather && panel.weather.fetching ? 0.6 : 1

                    Canvas {
                        id: refreshIcon
                        anchors.fill: parent
                        antialiasing: true
                        property color ink: Theme.on_surface_variant
                        onInkChanged: requestPaint()
                        onPaint: {
                            var c = getContext("2d")
                            c.reset()
                            c.strokeStyle = ink
                            c.fillStyle = ink
                            c.lineWidth = 1.5
                            c.lineCap = "round"
                            var cx = width / 2, cy = height / 2, r = 5
                            c.beginPath()
                            c.arc(cx, cy, r, -0.3 * Math.PI, 1.55 * Math.PI, false)
                            c.stroke()
                            // arrowhead at the arc's start (upper right)
                            var ax = cx + r * Math.cos(-0.3 * Math.PI)
                            var ay = cy + r * Math.sin(-0.3 * Math.PI)
                            c.beginPath()
                            c.moveTo(ax + 3, ay - 0.5)
                            c.lineTo(ax - 1, ay - 2.5)
                            c.lineTo(ax - 0.5, ay + 3)
                            c.closePath()
                            c.fill()
                        }
                        RotationAnimation on rotation {
                            from: 0; to: 360; duration: 900
                            loops: Animation.Infinite
                            running: !!(panel.weather && panel.weather.fetching)
                            onRunningChanged: if (!running) refreshIcon.rotation = 0
                        }
                    }
                    MouseArea {
                        anchors.fill: parent
                        anchors.margins: -4
                        cursorShape: Qt.PointingHandCursor
                        onClicked: if (panel.weather && !panel.weather.fetching) panel.weather.refresh()
                    }
                }

                Text {
                    id: updatedText
                    property real now: Date.now() / 1000
                    readonly property var fc: panel.weather ? panel.weather.forecast : null
                    readonly property bool failed: !!panel.weather && panel.weather.error !== ""
                    readonly property bool bad: failed || (!!panel.weather && panel.weather.stale)
                    function ago() {
                        if (!fc) return ""
                        var m = Math.max(0, Math.floor((now - fc.updated) / 60))
                        if (m < 1) return "just now"
                        if (m < 60) return m + "m ago"
                        if (m < 1440) return Math.floor(m / 60) + "h ago"
                        return Math.floor(m / 1440) + "d ago"
                    }
                    text: !fc ? (failed ? "Couldn't update" : "")
                        : failed ? "Couldn't update - showing data from " + ago()
                        : bad ? "Updated " + ago() + " - offline?"
                        : "Updated " + ago()
                    Layout.maximumWidth: 230
                    elide: Text.ElideRight
                    color: bad ? Theme.error : Theme.on_surface_variant
                    opacity: bad ? 1 : 0.7
                    font.family: Theme.fontFamily
                    font.pixelSize: 11
                    Timer {
                        interval: 30000; repeat: true
                        running: panel.isOpen || panel.showPanel
                        onTriggered: updatedText.now = Date.now() / 1000
                        onRunningChanged: if (running) updatedText.now = Date.now() / 1000
                    }
                }


                Item { Layout.fillWidth: true }

                // ---- FOOTER SLOT (right): unit switch ----------------------
                WeatherChips { weather: panel.w }

            }
        }
    }
}
