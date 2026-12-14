# Developing

- `bin/ml4w-weather-fetch` writes `~/.cache/ml4w-weather/weather.json` (schema: see the `jq` at the bottom of that script).
- `dev/render.sh OUT.png` renders the card + bar module offscreen from this checkout's `qml/`, using the cache. It never touches the live bar or your screen.
- Do **not** run `install.sh` while developing in a worktree: it overwrites the QML in the user's live bar.
