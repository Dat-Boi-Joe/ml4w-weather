// SPDX-License-Identifier: GPL-3.0-only
// Copyright (C) 2026 Joseph Waldron

import QtQuick
import QtQuick.Layouts
import qs.CustomTheme

// A strip of small "label / value" tiles under the current temperature on the
// forecast card. Each feature adds ONE tile below, in its own marked slot, so
// features can be built independently. Tiles with no data should set
// `visible: false` so the row closes up around them.
RowLayout {
    id: strip

    // The WeatherData instance (set by WeatherPanel). Raw forecast is
    // `weather.forecast`; see bin/ml4w-weather-fetch for the schema.
    property var weather: null

    // Collapsed until at least one tile is showing. (Not `visible: false`:
    // that would make every child report invisible and deadlock the count.)
    Layout.maximumHeight: tileCount > 0 ? Number.POSITIVE_INFINITY : 0
    // Updated by each tile when its visibility changes (a binding over
    // `children` would never re-evaluate).
    property int tileCount: 0
    function recount() {
        let n = 0
        for (let i = 0; i < children.length; i++)
            if (children[i].visible && children[i].isTile === true) n++
        tileCount = n
    }

    spacing: 8

    // One tile. Usage:  DetailTile { label: "WIND"; value: "5 mph SW" }
    component DetailTile: ColumnLayout {
        property string label: ""
        property string value: ""
        readonly property bool isTile: true
        onVisibleChanged: strip.recount()
        Component.onCompleted: strip.recount()
        Layout.fillWidth: true
        spacing: 1
        Text {
            text: parent.label
            color: Theme.on_surface_variant
            font.family: Theme.fontFamily
            font.pixelSize: 10
            font.letterSpacing: 1.2
        }
        Text {
            text: parent.value
            color: Theme.on_surface
            font.family: Theme.fontFamily
            font.pixelSize: 13
        }
    }

    // ---- TILE SLOT: rain ---------------------------------------------------


    // ---- TILE SLOT: wind ---------------------------------------------------


    // ---- TILE SLOT: humidity -----------------------------------------------


    // ---- TILE SLOT: sun ----------------------------------------------------
    DetailTile {
        id: sunTile
        label: "SUN"
        Layout.preferredWidth: 120
        readonly property var d0: strip.weather && strip.weather.forecast
            && strip.weather.forecast.daily ? strip.weather.forecast.daily[0] : null
        function fmt(s) {
            const m = /T(\d{1,2}):(\d{2})/.exec(s || "")
            if (!m) return ""
            const h = parseInt(m[1])
            if (strip.weather.forecast.units !== "fahrenheit") return m[1].padStart(2, "0") + ":" + m[2]
            return (h % 12 === 0 ? 12 : h % 12) + ":" + m[2] + (h < 12 ? "a" : "p")
        }
        readonly property string rise: d0 ? fmt(d0.sunrise) : ""
        readonly property string set: d0 ? fmt(d0.sunset) : ""
        visible: rise !== "" && set !== ""
        value: rise + " \u00b7 " + set
    }

}
