# Test Matrix for KognogOS v0.9.0 — issue #11 (build tools on an installed system)

*Built Wed 12/02/2026 on the fix day (D-340). The fix itself is already on main since Sun 10/04/2026 (commit 2128566); this sheet is its test. It sits on the branch `fix/9-nog-key`, whose installer now also checks it at the end of every install. Both lines below read the KognogOS folder on main, so they work whatever branch it is on. Nothing is pushed until Javier tests tonight.*

**The fault ([#11](https://github.com/jetomev/KognogOS/issues/11)):** on a freshly installed KognogOS (test VM, Sun 10/04/2026), every install from the AUR failed: `Cannot find the debugedit binary`. The build tools (`base-devel`) were not on the disc, so not on the installed system.

**The fix:** `base-devel` is on the disc's package list (`iso/packages.x86_64`). The new installer check (#9's branch) says at the end of an install whether it arrived.

## §1 · Claude, before handing over

| # | Check | Expected | Result | Notes |
|---|---|---|---|---|
| 1.1 | `base-devel` on the disc's list | present | **PASS** | line 7 of `iso/packages.x86_64`, Wed 12/02/2026 10:14 AM |
| 1.2 | The installer checks it at the end | "fakeroot and base-devel: installed" or a warning | **PASS** | `scripts/check-9.sh` last line |
| 1.3 | A fresh install builds an AUR package | builds | **CANNOT TEST** | needs a new disc (sudo) and the test VM; the next disc build (#13). Proven by hand in the VM on Sun 10/04/2026 after adding debugedit |

## §2 · Javier

How it goes: copy the line, press Enter, look, and mark the row yourself: **Pass**, **Fail** or **Not sure**. Nothing to paste back. The line only reads a file.

| # | Step | Line to copy | You should see | Pass / Fail / Not sure | Notes |
|---|---|---|---|---|---|
| 2.1 | **The old fault:** look for the build tools on the disc's package list as it was before the fix (Sun 10/04/2026) | `git -C ~/Programs/kognog grep '^base-devel$' 2128566^ -- iso/packages.x86_64` | nothing printed: the prompt simply comes back, because the old list had no base-devel line | | why AUR installs failed on a fresh install |
| 2.2 | Look for them on today's list | `grep -x base-devel ~/Programs/kognog/iso/packages.x86_64` | one line: base-devel | | |

## §3 · Checkers

| # | Check | Expected | Result | Notes |
|---|---|---|---|---|
| 3.1 | Checker 1: the change does what #11 asks | base-devel on the disc's list, so on the installed system | | the disc's list is proven tonight; an installed system shows it with the next disc (#13) |
| 3.2 | Checker 2: every row in §2 is one plain step, its line to copy, one thing he sees | a row about the old fault; nothing sends, pays or deletes | | |
