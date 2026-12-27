#!/usr/bin/env python3
"""kognog-apps: which edition, and which apps come with it.

    kognog-apps.py ask  PROFILES OUT      ask on screen, write the packages to OUT (one per line)
    kognog-apps.py list PROFILES EDITION  print an edition's packages with every default kept

The graphics drivers follow the cards in this computer. The disc carries only the operating system and the Basic apps. Everything asked here is
downloaded during the install (kognog-install.sh), so nothing on the list is on the disc.
"""
import os
import sys
import tomllib
from pathlib import Path

PCI = Path(os.environ.get("KOGNOG_PCI", "/sys/bus/pci/devices"))    # the check points it at made-up cards


def unique(items):
    return list(dict.fromkeys(items))


def cards():
    """The driver lists this computer's graphics cards need (profiles.toml, graphics_*)."""
    found = []
    for dev in sorted(PCI.glob("*")):
        try:
            kind, vendor, model = (int((dev / f).read_text(), 16) for f in ("class", "vendor", "device"))
        except (OSError, ValueError):
            continue
        if kind >> 16 != 0x03:          # 03: display
            continue
        if vendor == 0x1002:
            found.append("amd")
        elif vendor == 0x8086:
            found.append("intel")
        elif vendor == 0x10DE and model >= 0x1E00:      # Turing and newer
            found.append("nvidia")
        elif vendor == 0x10DE and model >= 0x1340:      # Maxwell to Volta
            found.append("nvidia_older")
    # One computer runs one NVIDIA driver; the newer card gets it.
    return [c for c in unique(found) if not (c == "nvidia_older" and "nvidia" in found)]


class Editions:
    def __init__(self, path):
        with open(path, "rb") as f:
            self.data = tomllib.load(f)
        self.basic = self.data["basic"]
        self.ask = self.data["installer"]
        self.swaps = self.data["proprietary"]

    def label(self, app):
        return self.ask["labels"].get(app, app)

    def picks(self, edition):
        """The apps shown on screen, in order, and whether each starts ticked."""
        adds = [] if edition == "basic" else self.data[edition]["adds"]
        ticked = unique(self.basic["preinstalled_proprietary"] + self.basic["browsers"] + adds)
        ticked = [a for a in ticked if a not in self.basic["apps"]]
        ticks = {a: True for a in ticked}
        for app in self.ask["offered"]:
            ticks.setdefault(app, app in self.basic["printing"])
        return ticks

    def packages(self, edition, chosen, cards=()):
        """Everything the install must end up with: Basic's groups, the cards' drivers, the chosen apps."""
        shown = set(self.picks(edition))
        skip = {"description", "web_shortcuts", "extra_repos"}
        core = []
        for group, value in self.basic.items():
            if group not in skip and not group.startswith(("microcode", "graphics_")):
                core += value if isinstance(value, list) else [value]
        out = [a for a in core if a not in shown]
        for card in cards:
            out += self.basic[f"graphics_{card}"]
        for app in chosen:
            out += [app, *self.ask["with"].get(app, [])]
            for card in cards:
                out += self.ask.get(f"with_{card}", {}).get(app, [])
        return unique(out)


def question(text):
    print(text, end="", flush=True)
    line = sys.stdin.readline()
    if not line:
        raise SystemExit("\nno answer; stopped")
    return line.strip()


def number(text, low, high, default):
    while True:
        answer = question(f"{text} [{default}]: ") or str(default)
        if answer.isdecimal() and low <= int(answer) <= high:
            return int(answer)
        print(f"A number from {low} to {high}, please.")


def ask(ed):
    names = ed.ask["editions"]
    print("Which KognogOS?")
    for i, name in enumerate(names, 1):
        print(f"  {i}) {ed.label(name)}")
    edition = names[number("Edition", 1, len(names), 1) - 1]

    ticks = ed.picks(edition)
    apps = list(ticks)
    started = dict(ticks)
    while True:
        print("\nThese apps are downloaded during the install:")
        for i, app in enumerate(apps, 1):
            print(f"  {i:2}) [{'x' if ticks[app] else ' '}] {ed.label(app)}")
        answer = question("Numbers to switch on or off (like 2 5), or Enter to go on: ")
        if not answer:
            break
        wanted = answer.replace(",", " ").split()
        if not all(w.isdecimal() and 1 <= int(w) <= len(apps) for w in wanted):
            print(f"Only numbers from 1 to {len(apps)}, please. Nothing changed.")
            continue
        for w in wanted:
            ticks[apps[int(w) - 1]] ^= True

    chosen = [a for a in apps if ticks[a]]
    # A ticked app with its own licence that was switched off: offer the free ones instead.
    for app in apps:
        swaps = [s for s in ed.swaps.get(app, []) if s not in chosen]
        if started[app] and not ticks[app] and swaps:
            print(f"\nInstead of {ed.label(app)}:")
            print("  0) nothing")
            for i, s in enumerate(swaps, 1):
                print(f"  {i}) {ed.label(s)}")
            n = number("Your pick", 0, len(swaps), 1 if app in ed.basic["browsers"] else 0)
            if n:
                chosen.append(swaps[n - 1])
    print("\nTo be installed: " + (", ".join(ed.label(a).split(":")[0] for a in chosen) or "no extra apps"))
    found = cards()
    names = {"amd": "AMD", "intel": "Intel", "nvidia": "NVIDIA", "nvidia_older": "NVIDIA (older card, older driver)"}
    print("Graphics drivers for: " + (", ".join(names[c] for c in found) or "no card it knows; the general ones"))
    return ed.packages(edition, chosen, found)


def main(argv):
    if len(argv) != 4 or argv[1] not in ("ask", "list"):
        raise SystemExit(__doc__)
    ed = Editions(argv[2])
    if argv[1] == "list":
        if argv[3] not in ed.ask["editions"]:
            raise SystemExit(f"no such edition: {argv[3]}")
        print("\n".join(ed.packages(argv[3], [a for a, on in ed.picks(argv[3]).items() if on])))
    else:
        packages = ask(ed)
        with open(argv[3], "w") as f:
            f.write("\n".join(packages) + "\n")


if __name__ == "__main__":
    main(sys.argv)
