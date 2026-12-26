# Test Matrix for KognogOS v0.9.0 — issue #12 (the shell prompt on a text console)

*Built Wed 12/02/2026 on the fix day (D-340), on the local branch `fix/8-12-console-look` (with #8, which shares the screen), whose test copy is `~/Programs/test-copies/kognog-8-12`; every line below runs from there or from `~/Programs/test-copies/tty`, whatever branch the KognogOS folder is on, except row 2.6b, which opens `~/Programs/kognog` and needs it on its main branch (it was on Thu 12/03/2026 7:41 AM). **#8 and #12 share one run:** rows 2.1 to 2.3 and the text-screen visit are the same on both sheets, so do them once and mark both. Nothing is pushed until Javier tests tonight. §1 is Claude's; §2 is Javier's; §3 is the checkers'.*

**The fault ([#12](https://github.com/jetomev/KognogOS/issues/12)):** on a plain text screen (tty3 of the desktop, Sun 10/04/2026) the prompt "looks awful" (Javier): its icons, arrows and "❮ ❯" drew as boxes and diamonds, its grey blocks as mismatched bands, and the long right side wrapped.

**The fix:** on a text screen (TERM=linux) the prompt keeps the same information in characters that font has: the folder and git branch in the console's own colours, ">" to type after, the ">" turning red when the last command failed, a green "ok 1\|0" when only part of a chained command failed, how long it took and "&" for background jobs, no blocks behind the text, and a short right side. Nothing changes in a desktop terminal.

## §1 · Claude, before handing over

| # | Check | Expected | Result | Notes |
|---|---|---|---|---|
| 1.1 | `scripts/check-8-12.sh`: old (main) and new, drawn as a text console would, every character checked against the console font's own list (forgekit) | old: some it cannot draw; new: none | **PASS** | run by Claude Wed 12/02/2026 10:19 AM: old greeting 3 kinds, old prompt 32; new 0 and 0 |
| 1.2 | The same in a desktop terminal | unchanged | **PASS** | same script, last line |
| 1.3 | A look on a real text console of this desktop | clean | **CANNOT TEST** | Claude cannot see a text console; rows 2.4 onwards are that look (1.3b and 1.3c ask the pieces; only your eyes see the screen) |
| 1.3b | What the right side draws, asked of the prompt's own pieces on a pretend text console | a plain failure: nothing on the right; a chained command with a failure in it: green "ok 1\|0"; a job in the background: green "&" | **PASS** | run by Claude Wed 12/02/2026 2:43 PM. This corrected row 2.7, which had promised a red x after a plain failure: the prompt shows only the red ">" then |
| 1.3c | What the left and right sides draw for a git folder and a slow command, asked the same way | "git: main" in `~/Programs/kognog`; "4s" after a 4-second command | **PASS** | run by Claude Thu 12/03/2026 7:41 AM |
| 1.4 | Nothing on main, nothing pushed | local branch only | **PASS** | `fix/8-12-console-look` |

## §2 · Javier

How it goes: copy the line, press Enter, look, and mark the row yourself: **Pass**, **Fail** or **Not sure**. Nothing to paste back. Row 2.1 only reads. Rows 2.4 onwards use a text screen of this computer for a minute: the desktop keeps running on screen 1, untouched, and you come back to it with **Ctrl+Alt+F1**. The test copies only last for that one visit; nothing in your own settings changes. **A text screen has no copy and paste:** type its lines by hand; they're kept short, and **Tab** finishes each folder name for you.

| # | Step | Line to copy | You should see | Pass / Fail / Not sure | Notes |
|---|---|---|---|---|---|
| 2.1 | **The old fault, counted:** run the check and read its first line | `~/Programs/test-copies/kognog-8-12/scripts/check-8-12.sh` | "old, on a text console: greeting 3 kinds of characters it cannot draw, prompt 32" | | |
| 2.2 | On the same screen, the second line | (same screen as 2.1) | "new, on a text console: greeting 0 kinds …, prompt 0" | | |
| 2.3 | On the same screen, the last line | (same screen as 2.1) | "in a desktop terminal: unchanged" | | |
| 2.4 | Go to a text screen | (keys: Ctrl+Alt+F3) | a black screen asking for a login | | your desktop keeps running on screen 1 |
| 2.5 | **The old fault, seen:** log in with your name and password | (type them, Enter after each) | the old prompt, with boxes, diamonds or grey bands | Pass | seeing the old boxes is right: mark **Pass**. One visit serves both sheets: #8's 2.6 (the greeting), then this sheet's 2.6 to 2.8b, then `exit` and Ctrl+Alt+F1 |
| 2.6 | Switch that screen to the new prompt: Claude copies it into your settings (text screens only, the old one kept), then log out and in again | `exit`, then log in | after the next Enter, the desktop's prompt in plain characters: a white ▲, the folder in colour, the clock on the right, a ">" on the line below; no boxes, no grey bands | Pass | |
| 2.6b | Go into a folder kept with git (type it) | `cd ~/Programs/kognog` | after the folder name, `git: main` | | the git branch (a few marks after it only mean files there changed since; it was clean at 2:43 PM) |
| 2.7 | A command that fails (type it) | `false` | the ">" turns red; nothing new on the right | | a plain failure shows only the red ">" |
| 2.7b | A chained command where the first part fails (type it) | `false \| true` | on the right, in green: **ok 1\|0** | | the "ok": it worked in the end, and says which part failed |
| 2.8 | A command that takes a while (type it) | `sleep 4` | on the right, in grey, how long it took: **4s**; nothing else on the right, so the line doesn't wrap | | the short right side |
| 2.8b | Start something in the background (type it, then press Enter once more) | `sleep 5 &` | on the right, a green **&**; a few seconds later a line says the job has ended | | background jobs |
| 2.9 | Leave the text screen (type it) | `exit` | the login prompt again | | |
| 2.10 | Back to the desktop | (keys: Ctrl+Alt+F1) | your desktop, as you left it | | |

## §3 · Checkers

| # | Check | Expected | Result | Notes |
|---|---|---|---|---|
| 3.1 | Checker 1: the change does what #12 asks, nothing more | console-safe characters, the console colours chosen on purpose, picked automatically when TERM=linux; the desktop unchanged | | |
| 3.2 | Checker 2: every row in §2 is one plain step, its line to copy, one thing he sees | a row about the old fault; nothing sends, pays or deletes | | the text screen visit changes nothing |

## Handoff notes (Claude's, not for the rows)

- Test copies, short to type on a text screen: `~/Programs/test-copies/tty/greeting.py` and `prompt.fish`, the same files as the branch's (compared byte for byte with the branch's `config/sysinfo.py` and `skel/.config/fish/conf.d/kognog-prompt.fish` Wed 12/02/2026 11:43 AM; `check-8-12.sh` run in fish the same minute: old 3 and 32, new 0 and 0).
- Checking is by character, with forgekit's own list of what the text-console font draws (`forgekit.console.drawable`); colours are by name, so the console picks its own 16.
- The check logs to `~/Programs/test-copies/kognog-8-12/logs/check-8-12-latest.log`.
