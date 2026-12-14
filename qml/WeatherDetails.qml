// SPDX-License-Identifier: GPL-3.0-only
// Copyright (C) 2026 Joseph Waldron

import QtQuick
import QtQuick.Layouts
import qs.CustomTheme

// A grid (4 per row, wrapping) of small "label / value" tiles under the current temperature on the
// forecast card. Each feature adds ONE tile below, in its own marked slot, so
// features can be built independently. Tiles with no data should set
// `visible: false` so the row closes up around them.
GridLayout {
    id: strip
    columns: 4

    // The WeatherData instance (set by WeatherPanel). Raw forecast is
    // `weather.forecast`; see bin/ml4w-weather-fetch for the schema.
    property var weather: null

    // Collapses to nothing until at least one tile is showing. (Not `visible`:
    // a tile is never visible while its parent is hidden, so the count could
    // never rise.) The negative margin cancels the column's spacing.
    Layout.preferredHeight: tileCount > 0 ? implicitHeight : 0
    Layout.bottomMargin: tileCount > 0 ? 0 : -10
    readonly property int tileCount: {
        let n = 0
        for (let i = 0; i < children.length; i++)
            if (children[i].visible && children[i].isTile === true) n++
        return n
    }

    columnSpacing: 8
    rowSpacing: 8

    // One tile. Usage:  DetailTile { label: "WIND"; value: "5 mph SW" }
    component DetailTile: ColumnLayout {
        property string label: ""
        property string value: ""
        readonly property bool isTile: true
        Layout.fillWidth: true
        // Without this the tile's max width is its text's width, which also
        // caps the whole strip.
        Layout.maximumWidth: Number.POSITIVE_INFINITY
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
    DetailTile {
        readonly property var today: weather && weather.forecast
                                     && weather.forecast.daily ? weather.forecast.daily[0] : null
        readonly property bool hasData: today !== null && today !== undefined
                                        && today.precipProbMax !== undefined && today.precipProbMax !== null
        visible: hasData
        label: "RAIN"
        value: !hasData ? "" : today.precipProbMax + "%"
               + (today.precipSum > 0 ? " · " + (Math.round(today.precipSum * 100) / 100)
                                          + " " + weather.forecast.precipUnit : "")
    }

    // ---- TILE SLOT: wind ---------------------------------------------------
    DetailTile {
        readonly property var cur: strip.weather?.forecast?.current
        visible: cur?.wind != null && cur?.windDir != null
        label: "WIND"
        value: visible ? Math.round(cur.wind) + " " + (strip.weather.forecast.windUnit ?? "")
                         + " " + ["N", "NE", "E", "SE", "S", "SW", "W", "NW"][Math.floor(((cur.windDir % 360) + 360) % 360 / 45 + 0.5) % 8]
                       : ""
    }


    // ---- TILE SLOT: humidity -----------------------------------------------
    DetailTile {
        readonly property var hum: strip.weather?.forecast?.current?.humidity
        visible: hum != null
        label: "HUMIDITY"
        value: visible ? Math.round(hum) + "%" : ""
    }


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

    // ---- TILE SLOT: uv -----------------------------------------------------
    DetailTile {
        readonly property var uv: strip.weather?.forecast?.current?.uv
        visible: uv != null
        label: "UV"
        value: visible ? Math.round(uv) + " " + (uv < 2.5 ? "Low" : uv < 5.5 ? "Moderate"
                       : uv < 7.5 ? "High" : uv < 10.5 ? "Very high" : "Extreme") : ""
    }


    // ---- TILE SLOT: air quality --------------------------------------------
    DetailTile {
        readonly property var aq: strip.weather?.forecast?.airQuality
        readonly property real idx: aq?.index ?? -1
        readonly property var usBands: [[50, "Good"], [100, "Moderate"], [150, "Sensitive"],
                                        [200, "Unhealthy"], [300, "V. unhealthy"]]
        readonly property var euBands: [[20, "Good"], [40, "Fair"], [60, "Moderate"],
                                        [80, "Poor"], [100, "V. poor"]]
        function cat() {
            const b = aq.scale === "EU" ? euBands : usBands
            for (let i = 0; i < b.length; i++)
                if (idx <= b[i][0]) return b[i][1]
            return aq.scale === "EU" ? "Extreme" : "Hazardous"
        }
        visible: aq?.index != null
        label: "AIR"
        value: visible ? Math.round(idx) + " " + cat() : ""
    }


    // ---- TILE SLOT: moon ---------------------------------------------------
    DetailTile {
        id: moonTile
        label: "MOON"
        Layout.preferredWidth: 120
        readonly property string day: strip.weather ? (strip.weather.todayDate || "") : ""
        visible: day !== ""
        // Phase for a "YYYY-MM-DD" date taken at 12:00 UTC: { name, illum (0..1) }.
        function moonPhase(ymd) {
            const m = /^(\d{4})-(\d{2})-(\d{2})/.exec(ymd || "")
            if (!m) return null
            const SYN = 29.530588853
            const ms = Date.UTC(+m[1], +m[2] - 1, +m[3], 12) - Date.UTC(2000, 0, 6, 18, 14)
            const ph = (((ms / 86400000) % SYN) + SYN) % SYN / SYN
            const names = ["New moon", "Waxing crescent", "First quarter", "Waxing gibbous",
                           "Full moon", "Waning gibbous", "Last quarter", "Waning crescent"]
            const w = 1 / SYN  // one day, as a phase fraction
            const idx = (ph < w || ph > 1 - w) ? 0
                      : Math.abs(ph - 0.5) < w ? 4
                      : Math.abs(ph - 0.25) < w ? 2
                      : Math.abs(ph - 0.75) < w ? 6
                      : ph < 0.25 ? 1 : ph < 0.5 ? 3 : ph < 0.75 ? 5 : 7
            return { name: names[idx], illum: (1 - Math.cos(2 * Math.PI * ph)) / 2, phase: ph }
        }
        readonly property var mp: moonPhase(day)
        value: mp ? mp.name + " " + Math.round(mp.illum * 100) + "%" : ""
    }

}
