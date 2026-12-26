# Test Matrix for KognogOS v0.9.0 — issue #16 (the os-release hook)

*Built Wed 12/02/2026 on the fix day (D-340), on the local branch `fix/16-os-release-guard`, whose test copy is `~/Programs/test-copies/kognog-16` (the line below runs from there, whatever branch the KognogOS folder is on). Nothing is pushed until Javier tests tonight. §1 is Claude's; §2 is Javier's; §3 is the checkers'.*

**The fault ([#16](https://github.com/jetomev/KognogOS/issues/16)):** KognogOS keeps its own name by a small rule that runs whenever Arch's `filesystem` package is installed or updated: it copies KognogOS's name card back over Arch's. When a clean build space is made on a KognogOS computer (to build a package in isolation, as on Mon 10/12/2026), the rule runs inside that empty space, finds no name card, and prints `cp: cannot stat '/usr/share/kognog/os-release'` and "command failed", every time.

*Words used here:* the **hook** is that small rule. A **root** is the folder a whole system lives in: your computer's, or a clean build space's. The replay's lines say "KognogOS root" (a system with KognogOS's name card) or "plain root" (an empty build space without one).

**The fix:** the rule first checks the name card is there. On KognogOS it copies it as before; anywhere else it does nothing, silently.

## §1 · Claude, before handing over

| # | Check | Expected | Result | Notes |
|---|---|---|---|---|
| 1.1 | `scripts/replay-16.sh`: old and new rule, in a throwaway KognogOS folder and a throwaway plain folder | old: error in the plain folder; new: no error anywhere, KognogOS keeps its name | **PASS** | run by Claude Wed 12/02/2026 10:13 AM; ends "OK: …" |
| 1.2 | A real clean build space (`mkarchroot`) on a KognogOS box with the new rule | no "cannot stat" line | **CANNOT TEST** | needs sudo and the rule installed on a machine; it reaches machines with the next disc. |
| 1.3 | Nothing else in the disc recipe changed | one file | **PASS** | `iso/airootfs/etc/pacman.d/hooks/kognog-os-release.hook` (+ this sheet and the replay script) |
| 1.4 | Nothing on main, nothing pushed | local branch only | **PASS** | `fix/16-os-release-guard` |

## §2 · Javier

How it goes: copy the line into your terminal, press Enter, look, and mark the row yourself: **Pass**, **Fail** or **Not sure**. Nothing to paste back to anyone. The line below only works in a throwaway folder it makes and removes; it changes nothing on this computer. Run in fish by Claude Wed 12/02/2026 11:43 AM, as the rows say.

| # | Step | Line to copy | You should see | Pass / Fail / Not sure | Notes |
|---|---|---|---|---|---|
| 2.1 | **The old fault:** run the replay, then read the line starting "plain root, old hook" | `~/Programs/test-copies/kognog-16/scripts/replay-16.sh` | "ERROR (cannot stat)" on that line | | the error from Mon 10/12/2026 |
| 2.2 | On the same screen, read the line starting "plain root, new hook" | (same screen as 2.1) | "no error, the system calls itself Arch Linux" | | |
| 2.3 | On the same screen, read the two "KognogOS root" lines and the last line | (same screen as 2.1) | both say "the system calls itself KognogOS", and the last line starts with "OK:" | | |

## §3 · Checkers

| # | Check | Expected | Result | Notes |
|---|---|---|---|---|
| 3.1 | Checker 1: the change does what #16 asks, nothing more | the copy guarded, so a system without KognogOS's name card is left alone, silently | | #16's second idea (ship the rule in a package) is left for KognogOS #2 / #4 |
| 3.2 | Checker 2: every row in §2 is one plain step, its line to copy, one thing he sees | a row about the old fault; nothing sends, pays or deletes | | |

## Handoff notes (Claude's, not for the rows)

- This desktop runs the same old rule (`/etc/pacman.d/hooks/kognog-os-release.hook`, owned by no package). Changing it here needs sudo; Claude asks first, through the sudoForge box, once Javier passes this sheet.
- The replay logs to `~/Programs/test-copies/kognog-16/logs/replay-16-latest.log`.
