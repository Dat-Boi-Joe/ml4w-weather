# ml4w-weather

A weather widget for the [ML4W](https://github.com/mylinuxforwork/dotfiles) Quickshell statusbar.

- **In the bar:** a condition icon and the current temperature (`45°F`). Hover it for a quick summary.
- **Click it** for a card with:
  - current temperature, conditions and "feels like", plus today's high and low
  - a short nowcast under the conditions ("Rain starting in 20 min", "Rain stopping in 35 min", "Dry for the next 2 hours"), also shown in the hover tooltip; hidden when there is nothing to say
  - chance of rain, wind speed and direction, humidity, UV index, air quality, sunrise and sunset, and the moon phase
  - an hourly curve for any day of the week: switch it between temperature, chance of rain and wind, and click a day in the list to jump to it
  - a 7-day forecast with icons, high/low bars and chance of rain
  - a refresh button and "updated 4m ago" (turns red when the data is stale or offline)
  - saved cities you can switch between, add and remove, and `°F | °C` and `12h | 24h` switches

## Screenshots

![The weather widget in the ML4W statusbar](screenshots/bar.png)

<p>
  <img src="screenshots/card.png" alt="Forecast card showing today" width="380">
  <img src="screenshots/card-day.png" alt="Forecast card with Wednesday selected" width="380">
</p>

Click a day in the weekly list to see its hourly temperatures.

The widget uses your ML4W theme, so its colors change along with your wallpaper theme.

## Dependencies

- [ML4W](https://github.com/mylinuxforwork/dotfiles) with the Quickshell statusbar
- `curl`
- `jq`
- `python3`

## Install / uninstall

```sh
./install.sh                 # puts the widget after the clock
./install.sh --area right    # or left / right
./install.sh --area left --replace terminal   # take the terminal button's slot (uninstall puts it back)
./uninstall.sh               # removes everything, restores StatusbarWindow.qml exactly
./uninstall.sh --purge       # also deletes your weather config and cache
```

Quickshell hot-reloads, so there is nothing to restart.

## Configuration

The defaults work out of the box: your location is detected automatically and temperatures show in °F. To change that, edit `~/.config/ml4w-weather/config.json`. The installer creates it and never overwrites it.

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
| `cities` | Saved cities to switch between from the card, e.g. `["Portland, Maine", "London, GB", "Tokyo"]`. You can add and remove them from the card instead of editing this. |
| `timeFormat` | `"12"`, `"24"` or `"auto"` (default: 12-hour for fahrenheit, 24-hour for celsius). |

Saving the file re-fetches straight away.

**Switching on the card:** the `°F | °C` and `12h | 24h` switches in the bottom-right corner write `units` and `timeFormat` to this file for you. Click the location name in the card header (it has a small arrow) to open the city list. Pick a city (or "Current location (auto)") to switch; your choice is written to `city`.

- **Add a city:** choose "Add city…", type a name such as `Portland, Maine` and press Enter. The name is checked against Open-Meteo's city search; if it is found, it is saved to `cities` under its full name and the card switches to it. Otherwise you see "City not found". Add a region or country after a comma to pick the right one.
- **Remove a city:** click the `×` at the right of its row. Removing the city you are viewing switches back to "Current location (auto)".

Typing relies on the bar's keyboard focus grab (the same one the calendar uses). Press Escape to cancel adding. If typing does not register on your setup, add the city to `cities` in the config file instead.

## Extras

Control the card from a terminal or a keybinding:

```sh
qs ipc call weather toggle    # open or close the card
qs ipc call weather open
qs ipc call weather close
qs ipc call weather refresh   # fetch the latest forecast now
```

For example, in Hyprland: `bind = SUPER, W, exec, qs ipc call weather toggle`

To check a city name from a terminal: `ml4w-weather-fetch --resolve "Portland, Maine"` prints the full name, or exits non-zero if it is not found.

If the bar shows `--°`, run `ml4w-weather-fetch` in a terminal to see what went wrong.

After an ML4W update, run `./install.sh` again if the widget disappears.

## License

Licensed under the **GNU General Public License v3.0** (see [LICENSE](LICENSE)).

Copyright (C) 2026 Joseph Waldron

## Credits

- **[ML4W](https://github.com/mylinuxforwork/dotfiles)**: the statusbar this widget plugs into, and the source of its styling and parts of its code.
- **[Open-Meteo](https://open-meteo.com)**: weather data and city lookup.
- **[ip-api.com](https://ip-api.com)** and **[ipwho.is](https://ipwho.is)**: approximate location 

This is an unofficial add-on and is not affiliated with the ML4W project.
