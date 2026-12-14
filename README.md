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

After an ML4W update, run `./install.sh` again if the widget disappears.

## Roadmap

Coming soon:

- Weather condition icons (sunny, cloudy, rain, snow…) in the bar and on the card
- Chance of rain and precipitation amounts
- Wind speed and humidity
- Sunrise and sunset times
- Hourly forecast beyond today

## License

Licensed under the **GNU General Public License v3.0** (see [LICENSE](LICENSE)), the same license as ML4W. This project is a derivative of ML4W code (see below), so it has to be.

Copyright (C) 2026 Joseph Waldron

## Credits

- **[ML4W](https://github.com/mylinuxforwork/dotfiles)** (by the [mylinuxforwork](https://github.com/mylinuxforwork) project), GPL-3.0: the statusbar this plugs into. The card styling and parts of the code are adapted from ML4W's own files.
- **[Open-Meteo](https://open-meteo.com)**: weather and geocoding data, licensed [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). Weather data by [Open-Meteo.com](https://open-meteo.com/). Their free API is for **non-commercial use only**.
- **[ip-api.com](https://ip-api.com)** (with [ipwho.is](https://ipwho.is) as a fallback): approximate location from your IP address when no `city` is set. ip-api's free tier is also **non-commercial use only**. Set `city` or `latitude`/`longitude` in the config to skip these lookups entirely.

This is an unofficial add-on and is not affiliated with or endorsed by the ML4W project.
