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
    // Data older than max(60 min, 3 x refresh interval), or the last fetch failed.
    property real nowSec: Date.now() / 1000
    readonly property bool stale: hasData && (error !== ""
        || nowSec - forecast.updated > Math.max(60, 3 * refreshMinutes) * 60)
    property Timer staleClock: Timer {
        interval: 30000; running: true; repeat: true
        onTriggered: data.nowSec = Date.now() / 1000
    }
    readonly property string units: forecast ? forecast.units : "fahrenheit"
    // 12/24-hour clock: config.timeFormat "12" | "24" | "auto" (12h for fahrenheit).
    readonly property bool use24h: config.timeFormat === "24" ? true
                                   : config.timeFormat === "12" ? false : units !== "fahrenheit"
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
                out.push({ hour: parseInt(h.time.substring(11, 13)), temp: h.temp, precipProb: h.precipProb, wind: h.wind })
        return out
    }

    // Today's 24 hourly readings: [{hour, temp}], midnight to 23:00.
    readonly property var today: hoursFor(todayDate)

    // Short "rain starting / stopping" line from the optional 15-minute data
    // (cache `minutely`: [{time, precip}], each value the precipitation in the
    // 15 minutes ending at `time`). Empty when there is nothing worth saying.
    // Local forecast-location times are compared as plain wall-clock values.
    readonly property string nowcast: {
        if (!forecast || !forecast.minutely || forecast.minutely.length === 0) return ""
        let elapsed = nowSec - forecast.updated
        if (elapsed < 0 || elapsed > 30 * 60) return ""   // too old to say anything
        let wall = s => Date.UTC(parseInt(s.substring(0, 4)), parseInt(s.substring(5, 7)) - 1,
                                 parseInt(s.substring(8, 10)), parseInt(s.substring(11, 13)),
                                 parseInt(s.substring(14, 16)))
        // current.time is the start of the 15-minute slot the reading is from.
        let now = wall(forecast.current.time) + elapsed * 1000
        let thr = forecast.precipUnit === "in" ? 0.01 : 0.1
        let slots = []
        for (let m of forecast.minutely) {
            let end = wall(m.time)
            if (end > now) slots.push({ start: end - 15 * 60000, wet: m.precip >= thr })
        }
        if (slots.length < 2) return ""
        let horizon = (slots[slots.length - 1].start + 15 * 60000 - now) / 60000
        let code = forecast.current.code
        let what = (code >= 71 && code <= 77) || code === 85 || code === 86 ? "Snow" : "Rain"
        let mins = t => {
            let n = Math.max(0, (t - now) / 60000)
            return n < 5 ? "<5 min" : Math.round(n / 5) * 5 + " min"
        }
        let span = m => { let h = Math.round(m / 15) * 15; return h >= 90 ? "the next " + Math.floor(h / 60) + (h >= 120 ? " hours" : " hour")
                                : "the next " + h + " min" }
        let i = 1
        if (slots[0].wet) {
            while (i < slots.length && slots[i].wet) i++
            if (i < slots.length) return what + " stopping in " + mins(slots[i].start)
            return horizon >= 30 ? what + " for " + span(horizon) : ""
        }
        while (i < slots.length && !slots[i].wet) i++
        if (i < slots.length) return what + " starting in " + mins(slots[i].start)
        return horizon >= 60 ? "Dry for " + span(horizon) : ""
    }

    function fmt(t: var): string {
        return (t === undefined || t === null) ? "--°" : Math.round(t) + "°"
    }
    function describe(code: int): string {
        if (code === 0) return "Clear"
        if (code === 1) return "Mainly clear"
        if (code === 2) return "Partly cloudy"
        if (code === 3) return "Overcast"
        if (code === 45 || code === 48) return "Fog"
        if (code >= 51 && code <= 55) return "Drizzle"
        if (code === 56 || code === 57) return "Freezing drizzle"
        if (code === 61) return "Light rain"
        if (code === 63) return "Rain"
        if (code === 65) return "Heavy rain"
        if (code === 66 || code === 67) return "Freezing rain"
        if (code === 71) return "Light snow"
        if (code === 73) return "Snow"
        if (code === 75) return "Heavy snow"
        if (code === 77) return "Snow grains"
        if (code >= 80 && code <= 82) return "Rain showers"
        if (code === 85 || code === 86) return "Snow showers"
        if (code === 95) return "Thunderstorm"
        if (code === 96 || code === 99) return "Thunderstorm with hail"
        return ""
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
        // ML4W_WEATHER_CACHE (a folder) lets dev/render.sh render demo data.
        path: (Quickshell.env("ML4W_WEATHER_CACHE") || data.home + "/.cache/ml4w-weather") + "/weather.json"
        printErrors: false
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            try { data.forecast = JSON.parse(text()) }
            catch (e) { console.warn("ml4w-weather: bad cache file:", e) }
        }
    }

    // The user's config (~/.config/ml4w-weather/config.json) as an object; {} if
    // missing. Read it for settings, e.g. `weather.config.cities`.
    // ML4W_WEATHER_CONFIG (a file path) overrides the location for dev/render.sh.
    property var config: ({})
    readonly property string configPath:
        Quickshell.env("ML4W_WEATHER_CONFIG") || (home + "/.config/ml4w-weather/config.json")

    // Set one key in the config file (value is any JSON value), e.g.
    // setConfig("units", "celsius"). The file watcher below then re-fetches.
    function setConfig(key: string, value: var): void {
        setConfigProc.command = ["bash", "-c",
            'f="$1"; mkdir -p "${f%/*}"; [ -s "$f" ] || echo "{}" > "$f";'
            + ' jq --arg k "$2" --argjson v "$3" ".[\\$k]=\\$v" "$f" > "$f.tmp" && mv "$f.tmp" "$f"',
            "_", data.configPath, key, JSON.stringify(value)]
        setConfigProc.running = true
    }
    property Process setConfigProc: Process {}

    // Edit the config with a jq program that sees the name as $n. The program
    // is passed as an argument, so nothing needs shell or QML escaping.
    function editConfig(program: string, name: string): void {
        editConfigProc.command = ["bash", "-c",
            'f="$1"; mkdir -p "${f%/*}"; [ -s "$f" ] || echo "{}" > "$f";'
            + ' jq --arg n "$2" "$3" "$f" > "$f.tmp" && mv "$f.tmp" "$f"',
            "_", data.configPath, name, program]
        editConfigProc.running = true
    }
    property Process editConfigProc: Process {}

    // Append a city to `cities` (no duplicates) and make it the active one.
    function addCity(name: string): void {
        editConfig('.cities = (((.cities // []) | map(select(. != $n))) + [$n]) | .city = $n', name)
    }
    // Drop a city from `cities`; if it was the active one, fall back to auto.
    function removeCity(name: string): void {
        editConfig('.cities = ((.cities // []) - [$n]) | if .city == $n then .city = "" else . end', name)
    }

    // Ask the geocoder for the canonical "Name, Region" of a typed city.
    // Calls done(name) on success, done("") if unknown or unreachable.
    function resolveCity(typed: string, done: var): void {
        if (resolveProc.running) return
        resolveProc.callback = done
        resolveProc.command = [data.fetchCommand, "--resolve", typed]
        resolveProc.running = true
    }
    property Process resolveProc: Process {
        property var callback: null
        stdout: StdioCollector { id: resolveOut }
        onExited: code => {
            let cb = callback; callback = null
            if (cb) cb(code === 0 ? resolveOut.text.trim() : "")
        }
    }

    // Editing the config (e.g. changing the city) re-fetches straight away.
    property FileView configFile: FileView {
        path: data.configPath
        printErrors: false
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            try {
                let c = JSON.parse(text())
                data.config = c
                if (c.refreshMinutes) data.refreshMinutes = c.refreshMinutes
            } catch (e) {}
            data.refresh()
        }
    }
}
