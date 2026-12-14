// SPDX-License-Identifier: GPL-3.0-only
// Copyright (C) 2026 Joseph Waldron

import QtQuick
import qs.CustomTheme

// A vector weather-condition icon for a WMO weather code (as used by
// Open-Meteo), drawn on a 24x24 grid scaled to `size`.
Item {
    id: icon

    property int code: 0
    property bool isDay: true
    property real size: 24

    implicitWidth: size
    implicitHeight: size
    width: size
    height: size

    // Which glyph a WMO code maps to.
    readonly property string kind: {
        if (code === 0) return "clear"
        if (code === 1 || code === 2) return "partly"
        if (code === 3) return "cloud"
        if (code === 45 || code === 48) return "fog"
        if (code >= 51 && code <= 57) return "drizzle"
        if ((code >= 61 && code <= 67) || (code >= 80 && code <= 82)) return "rain"
        if ((code >= 71 && code <= 77) || code === 85 || code === 86) return "snow"
        if (code >= 95) return "storm"
        return "cloud"
    }

    onKindChanged: canvas.requestPaint()
    onIsDayChanged: canvas.requestPaint()
    onSizeChanged: canvas.requestPaint()
    Connections {
        target: Theme
        function onPrimaryChanged() { canvas.requestPaint() }
        function onOn_surface_variantChanged() { canvas.requestPaint() }
    }

    Canvas {
        id: canvas
        anchors.fill: parent
        onPaint: {
            let ctx = getContext("2d")
            ctx.reset()
            let s = width / 24
            ctx.scale(s, s)
            ctx.lineCap = "round"
            ctx.lineJoin = "round"
            let pri = Theme.primary
            let sec = Theme.on_surface_variant
            let k = icon.kind

            function sun(cx, cy, r) {
                ctx.fillStyle = pri
                ctx.beginPath(); ctx.arc(cx, cy, r, 0, Math.PI * 2); ctx.fill()
                ctx.strokeStyle = pri; ctx.lineWidth = 1.8
                ctx.beginPath()
                for (let i = 0; i < 8; i++) {
                    let a = i * Math.PI / 4
                    ctx.moveTo(cx + Math.cos(a) * (r + 2.6), cy + Math.sin(a) * (r + 2.6))
                    ctx.lineTo(cx + Math.cos(a) * (r + 4.4), cy + Math.sin(a) * (r + 4.4))
                }
                ctx.stroke()
            }
            function moon(cx, cy, r) {
                // A disc with an offset disc cut out of it.
                ctx.fillStyle = pri
                ctx.beginPath(); ctx.arc(cx, cy, r, 0, Math.PI * 2); ctx.fill()
                ctx.globalCompositeOperation = "destination-out"
                ctx.beginPath(); ctx.arc(cx + r * 0.6, cy - r * 0.5, r * 0.82, 0, Math.PI * 2); ctx.fill()
                ctx.globalCompositeOperation = "source-over"
            }
            function cloudPath(ox, oy) {
                ctx.beginPath()
                ctx.moveTo(ox + 5, oy + 11)
                ctx.arc(ox + 5, oy + 7.5, 3.5, 0.5 * Math.PI, 1.5 * Math.PI)
                ctx.arc(ox + 9.5, oy + 4.5, 4.5, 1.1 * Math.PI, 1.95 * Math.PI)
                ctx.arc(ox + 14, oy + 7.5, 3.5, 1.5 * Math.PI, 0.5 * Math.PI)
                ctx.closePath()
            }
            function cloud(ox, oy, knockout) {
                if (knockout) {
                    // Clear a gap around the cloud so it sits in front.
                    ctx.globalCompositeOperation = "destination-out"
                    cloudPath(ox, oy)
                    ctx.lineWidth = 4.6; ctx.strokeStyle = "#000"; ctx.stroke()
                    ctx.fillStyle = "#000"; ctx.fill()
                    ctx.globalCompositeOperation = "source-over"
                }
                cloudPath(ox, oy)
                ctx.lineWidth = 1.8; ctx.strokeStyle = sec; ctx.stroke()
            }
            function line(x1, y1, x2, y2, color) {
                ctx.strokeStyle = color; ctx.lineWidth = 1.8
                ctx.beginPath(); ctx.moveTo(x1, y1); ctx.lineTo(x2, y2); ctx.stroke()
            }

            if (k === "clear") {
                if (icon.isDay) sun(12, 12, 4.5)
                else moon(12, 12, 8)
            } else if (k === "partly") {
                if (icon.isDay) sun(8.5, 8.5, 3.4)
                else moon(8.5, 8.5, 6)
                cloud(5, 9, true)
            } else if (k === "cloud") {
                cloud(2.5, 6.5, false)
            } else if (k === "fog") {
                cloud(2.5, 3, false)
                line(4, 16.5, 20, 16.5, sec)
                line(7, 20, 17, 20, sec)
            } else if (k === "drizzle") {
                cloud(2.5, 3, false)
                line(8, 16.5, 7.5, 17.8, pri); line(12, 16.5, 11.5, 17.8, pri); line(16, 16.5, 15.5, 17.8, pri)
                line(10, 20, 9.5, 21.3, pri); line(14, 20, 13.5, 21.3, pri)
            } else if (k === "rain") {
                cloud(2.5, 3, false)
                line(8.5, 16.5, 7, 20.5, pri); line(12.5, 16.5, 11, 20.5, pri); line(16.5, 16.5, 15, 20.5, pri)
            } else if (k === "snow") {
                cloud(2.5, 3, false)
                ctx.fillStyle = pri
                for (let p of [[8, 17.5], [12, 20.5], [16, 17.5]]) {
                    ctx.beginPath(); ctx.arc(p[0], p[1], 1.4, 0, Math.PI * 2); ctx.fill()
                }
            } else if (k === "storm") {
                cloud(2.5, 3, false)
                ctx.fillStyle = pri
                ctx.beginPath()
                ctx.moveTo(13, 14); ctx.lineTo(9, 19); ctx.lineTo(12, 19)
                ctx.lineTo(10.5, 23); ctx.lineTo(15.5, 17.5); ctx.lineTo(12.5, 17.5); ctx.lineTo(14.5, 14)
                ctx.closePath(); ctx.fill()
            }
        }
    }
}
