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

    // Collapses until at least one tile is showing. (Not `visible:` - a hidden
    // strip makes every child report visible=false, so it could never reopen.)
    Layout.preferredHeight: tileCount > 0 ? implicitHeight : 0
    readonly property int tileCount: {
        let n = 0
        for (let i = 0; i < children.length; i++)
            if (children[i].visible && children[i].isTile === true) n++
        return n
    }

    spacing: 8

    // One tile. Usage:  DetailTile { label: "WIND"; value: "5 mph SW" }
    component DetailTile: ColumnLayout {
        property string label: ""
        property string value: ""
        readonly property bool isTile: true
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


    // ---- TILE SLOT: humidity -----------------------------------------------


    // ---- TILE SLOT: sun ----------------------------------------------------

}
