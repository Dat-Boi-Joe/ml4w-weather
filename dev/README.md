# Developing

- `bin/ml4w-weather-fetch` writes `~/.cache/ml4w-weather/weather.json` (schema: see the `jq` at the bottom of that script).
- `dev/render.sh OUT.png` renders the card + bar module offscreen from this checkout's `qml/`, using the cache. It never touches the live bar or your screen.
- Do **not** run `install.sh` while developing in a worktree: it overwrites the QML in the user's live bar.
- The cache has an optional `minutely` array (`[{time, precip}]`, 15-minute steps for the next ~2 hours, `time` is the end of the step, local to the forecast location, `precip` in the cache's `precipUnit`). It is omitted when the request fails or the region has no 15-minute data; `WeatherData.nowcast` turns it into the card's nowcast line.
