#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-only
# Copyright (C) 2026 Joseph Waldron
"""Add/remove "weather" in the statusbar's module list (in the user's config).

    modules.py add    CONFIG QML AREA STATE [REPLACE]
    modules.py remove CONFIG STATE

CONFIG is ~/.config/ml4w-statusbar/config.json. The bar merges it over the
defaults hard-coded in StatusbarWindow.qml (QML), so when CONFIG does not list
the area yet we start from that default. STATE remembers whether we created the
list, so `remove` can delete it again instead of freezing the user's layout.

With REPLACE (e.g. "terminal") the widget takes that module's slot in AREA, and
STATE remembers it so `remove` can put it back.
"""
import json, os, re, sys

NAME = "weather"


def read_json(path, what):
    if not os.path.exists(path):
        return {}
    try:
        with open(path, encoding="utf-8") as f:
            text = f.read()
        return json.loads(text) if text.strip() else {}
    except ValueError:
        raise SystemExit(
            f"{what} ({path}) has comments or isn't strict JSON, so I won't rewrite it.\n"
            f'Add "{NAME}" to its "modules" list by hand.'
        )


def write_json(path, obj):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w", encoding="utf-8") as f:
        json.dump(obj, f, indent=4)
        f.write("\n")


def default_list(qml, area):
    with open(qml, encoding="utf-8") as f:
        src = f.read()
    m = re.search(r'"%s"\s*:\s*\[([^\]]*)\]' % area, src)
    if not m:
        raise SystemExit(f"couldn't find the default '{area}' module list in {qml}")
    return re.findall(r'"([^"]+)"', m.group(1))


def unplace(mods, state):
    """Take the widget out of every list, giving back any module it replaced."""
    rep = state.pop("replaced", None)
    for area, lst in mods.items():
        if isinstance(lst, list) and NAME in lst:
            if rep and rep["area"] == area:
                lst[lst.index(NAME)] = rep["name"]
                print(f"put '{rep['name']}' back in the {area} list")
            else:
                lst.remove(NAME)


def main():
    cmd = sys.argv[1] if len(sys.argv) > 1 else ""
    if cmd == "add" and len(sys.argv) in (6, 7):
        config, qml, area, state_path = sys.argv[2:6]
        replace = sys.argv[6] if len(sys.argv) == 7 else ""
        if area not in ("left", "center", "right"):
            raise SystemExit("area must be left, center or right")
        cfg = read_json(config, "the statusbar config")
        state = read_json(state_path, "state file")
        mods = cfg.setdefault("modules", {})
        created = state.setdefault("createdModuleLists", [])
        if area not in mods:
            mods[area] = default_list(qml, area)
            if area not in created:
                created.append(area)
        unplace(mods, state)  # re-running with another --area moves it
        lst = mods[area]
        if replace and replace in lst:
            lst[lst.index(replace)] = NAME
            state["replaced"] = {"area": area, "name": replace}
            print(f"'{NAME}' replaces '{replace}' in the {area} list: {lst}")
        else:
            if replace:
                print(f"no '{replace}' in the {area} list; adding '{NAME}' normally")
            lst.insert(lst.index("clock") + 1 if "clock" in lst else len(lst), NAME)
            print(f"added '{NAME}' to the {area} list: {lst}")
        write_json(config, cfg)
        write_json(state_path, state)
    elif cmd == "remove" and len(sys.argv) == 4:
        config, state_path = sys.argv[2:]
        if not os.path.exists(config):
            return
        cfg = read_json(config, "the statusbar config")
        state = read_json(state_path, "state file")
        created = state.get("createdModuleLists", [])
        mods = cfg.get("modules", {})
        unplace(mods, state)
        for area in list(mods):
            if area in created:
                # We made this list; dropping it restores ml4w's own default.
                del mods[area]
        if "modules" in cfg and not cfg["modules"]:
            del cfg["modules"]
        write_json(config, cfg)
    else:
        raise SystemExit(__doc__)


main()
