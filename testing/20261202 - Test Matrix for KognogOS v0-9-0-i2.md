# Test Matrix for KognogOS v0.9.0 — issue #2 (boot identity on an installed system)

*Built Wed 12/02/2026 on the fix day (D-340), on the local branch `fix/2-installed-identity`, whose test copy is `~/Programs/test-copies/kognog-2` (every line below runs from there, except row 2.1, which reads the main KognogOS folder `~/Programs/kognog` to show today's installer; that folder must be on its main branch, and it was on Thu 12/03/2026 7:41 AM). Nothing is pushed until Javier tests tonight. §1 is Claude's; §2 is Javier's; §3 is the checkers'.*

**Linked:** #16's second idea, shipping KognogOS's name rule inside a package instead of as a loose file, is not part of this fix; #16's sheet leaves it for here (#2) or #4, and it stays open as its own job.

**The fault ([#2](https://github.com/jetomev/KognogOS/issues/2)):** in August an installed KognogOS started up like plain Arch: no KognogOS splash. Most of #2's recipe has since gone into the installer (the start-up recipe with the splash, "splash" on the start line, the GRUB theme and name, the splash theme and the login screen copied from the disc). Two pieces were still missing: on a computer with an NVIDIA card the splash never shows unless the driver starts early, and nothing checked that the built start-up image really holds the splash, as #2 asks.

*Words used here:* **GRUB** is the menu that starts the computer, before KognogOS loads. **grubForge** is our own app that changes GRUB's settings safely. The **start-up image** is the small bundle the computer loads first, which shows the KognogOS splash while the rest starts.

**The fix:** with the NVIDIA driver installed, the installer starts it early and adds its two settings to the start line. At the end it opens the start-up image and says whether it holds the splash, its screen driver and KognogOS's theme.

**Still open, on purpose:** #2's step 6 (hiding GRUB's "Loading Linux…" lines) needs a change to a GRUB file that every GRUB update puts back; it belongs with grubForge, not a one-off edit. Step 7 (the Plasma splash) no longer applies: Plasma was a different desktop, and since hypeForge's decision D-56 the disc carries only Sway, our desktop.

**Not tested here:** a fresh install from a new disc (row 1.4). Building the disc needs your password, so it comes with the next disc (#13); tonight's rows check the installer itself and this computer's own start-up images.

## §1 · Claude, before handing over

| # | Check | Expected | Result | Notes |
|---|---|---|---|---|
| 1.1 | `scripts/check-2.sh`: the installer on main vs this branch, read only | old: nothing for NVIDIA, no image check; new: both | **PASS** | run by Claude Wed 12/02/2026 10:16 AM |
| 1.2 | The start-line edit replayed on a throwaway copy, with and without NVIDIA | the NVIDIA settings only with NVIDIA | **PASS** | same script. Claude's first draft had a quoting bug that would have dropped them; the replay caught it before commit |
| 1.3 | The image check, run on this computer's own two start-up images (read only) | both hold the splash, its screen driver and KognogOS's theme | **PASS** | its first run said "lacks": a fault in the check itself (it stopped reading early), fixed in the script and the installer, then both images read correctly |
| 1.4 | A fresh install in the test VM | the check's three "has" lines | **CANNOT TEST** | needs a new disc built (sudo) and the VM; comes with the next disc (#13) |
| 1.5 | Nothing on main, nothing pushed | local branch only | **PASS** | `fix/2-installed-identity` |

## §2 · Javier

How it goes: copy the line into your terminal, press Enter, look, and mark the row yourself: **Pass**, **Fail** or **Not sure**. Nothing to paste back to anyone. Every line below only reads; nothing changes on this computer. Lines run in fish by Claude Wed 12/02/2026 11:43 AM, all as the rows say. Row 2.1 reads your main KognogOS folder as it is: right while that folder is on main (it was on Thu 12/03/2026 7:41 AM).

| # | Step | Line to copy | You should see | Pass / Fail / Not sure | Notes |
|---|---|---|---|---|---|
| 2.1 | **The old fault:** count the NVIDIA settings in today's installer (the KognogOS folder, on main) | `grep -c nvidia_drm ~/Programs/kognog/installer/tui/kognog-install.sh` | `0`: today's installer never starts the NVIDIA driver early, so the splash can't show on an NVIDIA card | | |
| 2.2 | The same count in the fixed installer | `grep -c nvidia_drm ~/Programs/test-copies/kognog-2/installer/tui/kognog-install.sh` | `2` | | |
| 2.3 | Run the check, then read its first two lines | `~/Programs/test-copies/kognog-2/scripts/check-2.sh` | "old installer: does nothing for NVIDIA; never checks the start-up image", then "new installer: starts the NVIDIA driver early; checks the start-up image" | | the check reads both installers and says it in words |
| 2.4 | On the same screen, the line starting "without NVIDIA" | (same screen as 2.3) | it ends with `loglevel=3"`: no NVIDIA settings on a computer without NVIDIA | | |
| 2.5 | On the same screen, the line starting "with NVIDIA" | (same screen as 2.3) | it ends with `nvidia_drm.modeset=1 nvidia_drm.fbdev=1"` | | |
| 2.6 | On the same screen, the last two lines | (same screen as 2.3) | both say "has the splash, its screen driver and KognogOS's theme" | | your own computer's start-up images |

## §3 · Checkers

| # | Check | Expected | Result | Notes |
|---|---|---|---|---|
| 3.1 | Checker 1: the change does what #2 still needed, nothing more | NVIDIA early start (step 4) and the image check (Verification) | | steps 6 and 7 left, with reasons, above |
| 3.2 | Checker 2: every row in §2 is one plain step, its line to copy, one thing he sees | a row about the old fault; nothing sends, pays or deletes | | |

## Handoff notes (Claude's, not for the rows)

- This branch and `fix/9-nog-key` both add an end-of-install block to the installer; joining them clashes at that spot: keep both blocks, one after the other.
- The check logs to `~/Programs/test-copies/kognog-2/logs/check-2-latest.log`.
- The NVIDIA step only runs where an NVIDIA driver is installed; a plain install has none, and no NVIDIA machine has been tried (from reading the code).
