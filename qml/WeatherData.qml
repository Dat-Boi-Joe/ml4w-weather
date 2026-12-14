// SPDX-License-Identifier: GPL-3.0-only
// Copyright (C) 2026 Joseph Waldron

import Quickshell
import Quickshell.Io
import QtQuick

// Shared weather state for the statusbar. One instance lives in
// StatusbarWindow; the bar module and the dropdown panel both read from it.
//
// It does no networking itself: a timer runs ml4w-weather-fetch, which writes
// ~/.cache/ml4w-weather/weather.json, and this reads that file back.
QtObject {
    id: data

    readonly property string home: Quickshell.env("HOME")
    property string fetchCommand: home + "/.local/bin/ml4w-weather-fetch"

    // --- parsed forecast (empty until the first fetch lands) ---------------
    property var forecast: null
    readonly property bool hasData: forecast !== null
    readonly property string units: forecast ? forecast.units : "fahrenheit"
    readonly property string unitLetter: units === "celsius" ? "C" : "F"
    readonly property string location: forecast ? forecast.location : ""
    readonly property var daily: forecast ? forecast.daily : []

    // The date string ("2026-12-13") and hour (0-23) at the forecast location.
    readonly property string todayDate: forecast ? forecast.current.time.substring(0, 10) : ""
    readonly property int nowHour: forecast ? parseInt(forecast.current.time.substring(11, 13)) : 0

    // The 24 hourly readings for a date ("2026-12-13"): [{hour, temp}].
    function hoursFor(dateStr: string): var {
        let out = []
        if (!forecast) return out
        for (let h of forecast.hourly)
            if (h.time.substring(0, 10) === dateStr)
                out.push({ hour: parseInt(h.time.substring(11, 13)), temp: h.temp })
        return out
    }

    // Today's 24 hourly readings: [{hour, temp}], midnight to 23:00.
    readonly property var today: hoursFor(todayDate)

    function fmt(t: var): string {
        return (t === undefined || t === null) ? "--°" : Math.round(t) + "°"
    }
    readonly property string currentText: forecast ? fmt(forecast.current.temp) : "--°"

    // --- fetching ------------------------------------------------------------
    property int refreshMinutes: 15
    property bool fetching: false
    property string error: ""

    function refresh(): void {
        if (fetchProc.running) return
        data.fetching = true
        fetchProc.running = true
    }

    property Process fetchProc: Process {
        command: [data.fetchCommand]
        stderr: StdioCollector { id: errOut }
        onExited: code => {
            data.fetching = false
            data.error = code === 0 ? "" : errOut.text.trim()
            if (code !== 0) console.warn("ml4w-weather:", data.error)
            cacheFile.reload()
        }
    }

    property Timer timer: Timer {
        interval: Math.max(5, data.refreshMinutes) * 60 * 1000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: data.refresh()
    }

    property FileView cacheFile: FileView {
        path: data.home + "/.cache/ml4w-weather/weather.json"
        printErrors: false
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            try { data.forecast = JSON.parse(text()) }
            catch (e) { console.warn("ml4w-weather: bad cache file:", e) }
        }
    }

    // Editing the config (e.g. changing the city) re-fetches straight away.
    property FileView configFile: FileView {
        path: data.home + "/.config/ml4w-weather/config.json"
        printErrors: false
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            try {
                let c = JSON.parse(text())
                if (c.refreshMinutes) data.refreshMinutes = c.refreshMinutes
            } catch (e) {}
            data.refresh()
        }
    }
}
