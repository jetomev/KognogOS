# Test Matrix for KognogOS v0.9.0 — issue #9 (nog's signing key on a fresh install)

*Built Wed 12/02/2026 on the fix day (D-340), on the local branch `fix/9-nog-key`, whose test copy is `~/Programs/test-copies/kognog-9` (every line below runs from there, except row 2.1, which reads the main KognogOS folder `~/Programs/kognog` to show today's installer; that folder must be on its main branch, and it was on Thu 12/03/2026 7:41 AM). Nothing is pushed until Javier has tested it. §1 is Claude's; §2 is Javier's; §3 is the checkers'.*

**The fault ([#9](https://github.com/jetomev/KognogOS/issues/9)):** a freshly installed KognogOS (test VM, Fri 10/02/2026) was missing two things nog needs: `fakeroot`, and nog's signing key in the system's list of trusted keys. Without the key, a signed nog package cannot be installed from a file. `fakeroot` has come with nog itself since nog 1.5.7, and with `base-devel` on the disc since #11; the key was still missing.

**The fix:** while installing, the installer fetches nog's key from GitHub and trusts that one key only, by its exact fingerprint. With no network it says so and carries on. At the end it checks and says whether `fakeroot` and `base-devel` are there and whether the key is *trusted*, not just present (mended Thu 12/03/2026).

**Not tested here:** a fresh install from a new disc (row 1.4). Building the disc needs your password, so it comes with the next disc (#13); the rows below check the installer itself.

## §1 · Claude, before handing over

| # | Check | Expected | Result | Notes |
|---|---|---|---|---|
| 1.1 | `scripts/check-9.sh`: the installer on main vs this branch, read only | old: no key step; new: adds and trusts nog's key | **PASS** | run by Claude Wed 12/02/2026 10:14 AM, and again Thu 12/03/2026 7:41 AM after the end check changed |
| 1.2 | The new installer's setup part is written correctly | no typing errors | **PASS** | the same script checks it |
| 1.3 | GitHub serves the key with the right fingerprint | 32E1D2AB9380BFD6BFE3BC1EAC2A3407CC070F9E | **PASS** | fetched into a throwaway keyring, then removed |
| 1.4 | A fresh install in the test VM: the key is in pacman's keyring | "nog's signing key: trusted" at the end (the other two answers, "there but not trusted" and "missing", are warnings) | **CANNOT TEST** | needs a new disc built (sudo) and the VM; comes with the next disc build (#13) |
| 1.4b | The end check tells a trusted key from a merely present one | the installer says "trusted", "there but not trusted" or "missing", each in its own case | **PASS** | the installer's own lines run with pretend answers, all three right, Thu 12/03/2026 7:56 AM. What a real keyring answers (Thu 12/03/2026 7:41 AM, throwaway keyring): "-" means the key is there but not trusted, "f" means fully trusted. On a real install: 1.4 |
| 1.5 | Nothing more than #9 asks | the installer only, plus this sheet and its check | **PASS** | one file of KognogOS changed: `installer/tui/kognog-install.sh` |
| 1.6 | Nothing on main, nothing pushed | local branch only | **PASS** | `fix/9-nog-key` |

## §2 · Javier

How it goes: copy the line into your terminal, press Enter, look, and mark the row yourself: **Pass**, **Fail** or **Not sure**. Nothing to paste back to anyone. Every line below only reads (the check uses a throwaway folder it removes, and writes its log in the test copy); nothing else on this computer changes. Lines 2.1 to 2.5 run in fish by Claude Thu 12/03/2026 7:56 AM, after the end check changed, all as the rows say. Row 2.1 reads your main KognogOS folder as it is: right while that folder is on main (it was on Thu 12/03/2026 7:41 AM).

| # | Step | Line to copy | You should see | Pass / Fail / Not sure | Notes |
|---|---|---|---|---|---|
| 2.1 | **The old fault:** look for nog's key in today's installer (the KognogOS folder, on main) | `grep -c 32E1D2AB9380BFD6BFE3BC1EAC2A3407CC070F9E ~/Programs/kognog/installer/tui/kognog-install.sh` | `0`: today's installer never adds nog's key | | the gap from Fri 10/02/2026. `0` means the old fault shows: mark Pass |
| 2.2 | The same in the fixed installer | `grep -c 32E1D2AB9380BFD6BFE3BC1EAC2A3407CC070F9E ~/Programs/test-copies/kognog-9/installer/tui/kognog-install.sh` | `2` | | |
| 2.3 | Run the check, then read its first two lines | `~/Programs/test-copies/kognog-9/scripts/check-9.sh` | "old installer: no step adds nog's key", then "new installer: adds and trusts nog's key" | | |
| 2.4 | On the same screen, the line about GitHub | (same screen as 2.3) | "GitHub serves nog's key: yes, the fingerprint matches" | | with no internet it says "NO (no network, or the key moved)": then mark **Not sure** |
| 2.5 | On the same screen, the last line | (same screen as 2.3) | "new installer checks fakeroot, base-devel and that the key is trusted, at the end" | | the fakeroot check. The line is there: mark Pass |

## §3 · Checkers

| # | Check | Expected | Result | Notes |
|---|---|---|---|---|
| 3.1 | Checker 1: the change does what #9 asks, nothing more | the key added and locally trusted during install; fakeroot checked; the check on a fresh install | | the fresh-install part waits on the next disc (1.4); the key is fetched, not shipped on the disc: no second copy to fall out of date |
| 3.2 | Checker 2: every row in §2 is one plain step, its line to copy, one thing he sees | a row about the old fault; nothing sends, pays or deletes | | |

## Handoff notes (Claude's, not for the rows)

- Why fetch and not ship: the installer installs online (CLAUDE.md), the key is already published at github.com/jetomev.gpg, and only the pinned fingerprint is trusted, so a different key on that page is ignored.
- The check logs to `~/Programs/test-copies/kognog-9/logs/check-9-latest.log`.
