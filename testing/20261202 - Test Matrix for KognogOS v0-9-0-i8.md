# Test Matrix for KognogOS v0.9.0 — issue #8 (the greeting on a text console)

*Built Wed 12/02/2026 on the fix day (D-340), on the local branch `fix/8-12-console-look` (with #12, which shares the screen), whose test copy is `~/Programs/test-copies/kognog-8-12`; every line below runs from there or from `~/Programs/test-copies/tty`, whatever branch the KognogOS folder is on. **#8 and #12 share one run:** rows 2.1 to 2.3 and the text-screen visit are the same on both sheets, so do them once and mark both. Nothing is pushed until Javier tests tonight. §1 is Claude's; §2 is Javier's; §3 is the checkers'.*

**The fault ([#8](https://github.com/jetomev/KognogOS/issues/8)):** logging in on a plain text screen (tty3 of the test VM, Thu 10/01/2026), the greeting looked broken: icons, the wizard, the dot and the dashes drew as boxes, the image beside the table as coarse blocks, and the bars as stubs. A text screen is where you land when the desktop is broken; it should not look broken too.

**The fix:** on a text screen (TERM=linux) the greeting uses only characters that screen's font has: no image, a plain title, solid "█░" bars, "*" for the dot, "..." and "-" for the ellipsis and dash, "|" between the details, no wizard. Its colours were already by name, so the screen picks its own. Nothing changes in a desktop terminal.

## §1 · Claude, before handing over

| # | Check | Expected | Result | Notes |
|---|---|---|---|---|
| 1.1 | `scripts/check-8-12.sh`: old (main) and new, drawn as a text console would, every character checked against the console font's own list (forgekit) | old: some it cannot draw; new: none | **PASS** | run by Claude Wed 12/02/2026 10:19 AM: old greeting 3 kinds, old prompt 32; new 0 and 0 |
| 1.2 | The same in a desktop terminal | unchanged | **PASS** | same script, last line |
| 1.3 | A look on a real text console of this desktop | clean | **CANNOT TEST** | Claude cannot see a text console; rows 2.4 onwards are that look |
| 1.4 | Nothing on main, nothing pushed | local branch only | **PASS** | `fix/8-12-console-look` |

## §2 · Javier

How it goes: copy the line, press Enter, look, and mark the row yourself: **Pass**, **Fail** or **Not sure**. Nothing to paste back. Row 2.1 only reads. Rows 2.4 onwards use a text screen of this computer for a minute: the desktop keeps running on screen 1, untouched, and you come back to it with **Ctrl+Alt+F1**. The test copies only last for that one visit; nothing in your own settings changes. **A text screen has no copy and paste:** type its lines by hand; they're kept short, and **Tab** finishes each folder name for you.

| # | Step | Line to copy | You should see | Pass / Fail / Not sure | Notes |
|---|---|---|---|---|---|
| 2.1 | **The old fault, counted:** run the check and read its first line | `~/Programs/test-copies/kognog-8-12/scripts/check-8-12.sh` | "old, on a text console: greeting 3 kinds of characters it cannot draw, prompt 32" | Pass | |
| 2.2 | On the same screen, the second line | (same screen as 2.1) | "new, on a text console: greeting 0 kinds …, prompt 0" | Pass | |
| 2.3 | On the same screen, the last line | (same screen as 2.1) | "in a desktop terminal: unchanged" | Pass | |
| 2.4 | Go to a text screen | (keys: Ctrl+Alt+F3) | a black screen asking for a login | Pass | your desktop keeps running on screen 1 |
| 2.5 | **The old fault, seen:** log in with your name and password | (type them, Enter after each) | the old greeting, with boxes or odd marks where the icons should be | Pass | seeing the old boxes is right: mark **Pass**; no greeting at all after login: mark **Not sure**. One visit serves both sheets: this sheet's 2.6, then #12's 2.6 to 2.8b, then `exit` and Ctrl+Alt+F1 |
| 2.6 | Show the new greeting on that same screen (type it) | `python3 ~/Programs/test-copies/tty/greeting.py` | the same look as the desktop's: the emblem beside the table, a white ▲ before "KognogOS", the |||... bars, a • before the update line; no boxes, no "?" | Pass | first run Pass on the old expectation; F-1 changed it, retest |
| 2.7 | Leave the text screen (type it) | `exit` | the login prompt again | | |
| 2.8 | Back to the desktop | (keys: Ctrl+Alt+F1) | your desktop, as you left it | | |

## §3 · Checkers

| # | Check | Expected | Result | Notes |
|---|---|---|---|---|
| 3.1 | Checker 1: the change does what #8 asks, nothing more | a tty version that switches on by itself when TERM=linux: no image emblem, console-safe bars (█░), no Nerd Font or emoji, the 16 console colours | | |
| 3.2 | Checker 2: every row in §2 is one plain step, its line to copy, one thing he sees | a row about the old fault; nothing sends, pays or deletes | | the text screen visit changes nothing |

## Handoff notes (Claude's, not for the rows)

- Test copies, short to type on a text screen: `~/Programs/test-copies/tty/greeting.py` and `prompt.fish`, the same files as the branch's (compared byte for byte with the branch's `config/sysinfo.py` and `skel/.config/fish/conf.d/kognog-prompt.fish` Wed 12/02/2026 11:43 AM; `check-8-12.sh` run in fish the same minute: old 3 and 32, new 0 and 0).
- Checking is by character, with forgekit's own list of what the text-console font draws (`forgekit.console.drawable`); colours are by name, so the console picks its own 16.
- The check logs to `~/Programs/test-copies/kognog-8-12/logs/check-8-12-latest.log`.

## Findings from Javier's test

- **F-1 (Fri 12/04/2026 ~10:40 PM, Javier):** on the text screen he prefers the old look, the emblem and bars like the desktop's, without the boxes and `?`s: "we need a comprehensive version for tty". Fixed the same night, in this unpublished version: the emblem and the `|||...` bars stay on the text screen; only what its font cannot draw is swapped for the nearest it can (the title gets a white ▲, ● → •, "·" kept, "…" → "...", "—" → "-", the wizard dropped). The prompt keeps the desktop's items (▲ emblem, folder, git, status, time taken, user@host when it shows, jobs, the clock) with `>` for ❯. `check-8-12.sh` after: greeting 0, prompt 0, desktop unchanged. Retest: rows 2.6 onward with the new test copies.
