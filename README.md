# ml4w-weather

A weather widget for the [ML4W](https://github.com/mylinuxforwork/dotfiles) Quickshell statusbar.

- **In the bar:** the current temperature (`46°F`), next to the clock.
- **On click:** a card drops down with today's temperature curve (hover it for any hour) and a high/low bar for each of the next 7 days.
- Data from [Open-Meteo](https://open-meteo.com): free, no API key.
- Location is found automatically from your IP, or you can name a city.

## Install / uninstall

```sh
./install.sh                 # puts the widget after the clock
./install.sh --area right    # or left / right
./install.sh --area left --replace terminal   # take the terminal button's slot (uninstall puts it back)
./uninstall.sh               # removes everything, restores StatusbarWindow.qml exactly
./uninstall.sh --purge       # also deletes your weather config and cache
```

Needs `curl`, `jq` and `python3`. Quickshell hot-reloads, so there is nothing to restart.

## Configure

`~/.config/ml4w-weather/config.json` (created on install, never overwritten):

```json
{
    "city": "Portland, Maine",
    "units": "fahrenheit",
    "refreshMinutes": 15
}
```

| key | meaning |
|---|---|
| `city` | Leave `""` to detect from your IP. Add a region or country after a comma to pick the right one: `"Portland, Maine"`, `"London, GB"`. Use the full region name (`Pennsylvania`, not `PA`). |
| `latitude`, `longitude` | Optional exact coordinates; these win over `city`. |
| `units` | `"fahrenheit"` or `"celsius"`. |
| `refreshMinutes` | How often to re-fetch (minimum 5). |

Saving the file re-fetches straight away.

Handy extras: `qs ipc call weather toggle|open|close|refresh` (bind `toggle` to a key if you like), and run `ml4w-weather-fetch` by hand to see any error.

## How it fits in

| File | Role |
|---|---|
| `bin/ml4w-weather-fetch` | Looks up location, calls Open-Meteo, writes `~/.cache/ml4w-weather/weather.json`. |
| `qml/WeatherData.qml` | Runs the fetcher on a timer and parses the cache. One shared instance. |
| `qml/WeatherModule.qml` | The temperature in the bar. |
| `qml/WeatherPanel.qml` | The drop-down card. |
| `lib/patch.py` | Adds/removes 13 small hooks in `StatusbarWindow.qml` (each tagged `// ml4w-weather`). It matches text exactly and refuses to touch the file if an ml4w update has moved something. |
| `lib/modules.py` | Adds/removes `"weather"` in the module list of `~/.config/ml4w-statusbar/config.json`. |

The installer copies the QML next to ml4w's own, so an ml4w update that replaces `StatusbarWindow.qml` removes the hooks. Just run `./install.sh` again.

## Not yet

Temperatures only, as planned. The cache already carries weather codes, so condition icons, rain chance and wind are the natural next step.

## License

Licensed under the **GNU General Public License v3.0** (see [LICENSE](LICENSE)), the same license as ML4W. This project is a derivative of ML4W code (see below), so it has to be.

Copyright (C) 2026 Joseph Waldron

## Credits

- **[ML4W](https://github.com/mylinuxforwork/dotfiles)** ("My Linux for Work", by the [mylinuxforwork](https://github.com/mylinuxforwork) project), GPL-3.0. The statusbar this plugs into. The drop-down card styling and panel mechanics in `WeatherPanel.qml` are adapted from ML4W's `CalendarPanel.qml`, `WeatherModule.qml` follows its `ClockModule.qml`, and `lib/patch.py` contains excerpts of ML4W's `StatusbarWindow.qml` so it can find where to hook in. The hooks it adds to that file are each tagged `// ml4w-weather`.
- **[Open-Meteo](https://open-meteo.com)**: weather and geocoding data, licensed [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). Weather data by [Open-Meteo.com](https://open-meteo.com/). Their free API is for **non-commercial use only**.
- **[ip-api.com](https://ip-api.com)** (with [ipwho.is](https://ipwho.is) as a fallback): approximate location from your IP address when no `city` is set. ip-api's free tier is also **non-commercial use only**. Set `city` or `latitude`/`longitude` in the config to skip these lookups entirely.

This is an unofficial add-on and is not affiliated with or endorsed by the ML4W project.
