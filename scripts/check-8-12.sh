#!/usr/bin/env bash
# Issues #8 and #12: the greeting and the prompt on a plain text console (TERM=linux).
# Safe anywhere: renders the greeting into memory and reads the prompt's settings in a
# separate shell; nothing on this computer changes. Uses forgekit's list of characters
# the text-console font can draw. Old = main, new = this branch.
# Logs to logs/check-8-12-<time>.log (+ -latest).
set -uo pipefail
cd "$(dirname "$0")/.."
mkdir -p logs
log="logs/check-8-12-$(date +%Y%m%d-%H%M%S).log"; ln -sfn "$(basename "$log")" logs/check-8-12-latest.log
exec > >(tee "$log") 2>&1
T=$(mktemp -d /tmp/kognog-check-8-12.XXXXXX)
git show main:config/sysinfo.py > "$T/old-sysinfo.py"
git show main:skel/.config/fish/conf.d/kognog-prompt.fish > "$T/old-prompt.fish"
count() { python3 -c "
import sys, forgekit.console as fc
t = sys.stdin.read()
bad = sorted({c for c in t if not c.isspace() and not fc.drawable(c)})
print(len(bad))"; }
for w in old new; do
  g=$([ $w = old ] && echo "$T/old-sysinfo.py" || echo config/sysinfo.py)
  p=$([ $w = old ] && echo "$T/old-prompt.fish" || echo skel/.config/fish/conf.d/kognog-prompt.fish)
  gn=$(python3 scripts/check-8-12-greeting.py "$g" linux | grep -o '[0-9]* kinds' | cut -d' ' -f1)
  pn=$(env TERM=linux fish -c "source $p; source scripts/check-8-12-prompt.fish" 2>/dev/null | count)
  echo "$w, on a text console: greeting $gn kinds of characters it cannot draw, prompt $pn"
done
d=$(python3 scripts/check-8-12-greeting.py config/sysinfo.py xterm-256color | grep -o '[0-9]* kinds' | cut -d' ' -f1)
c=$(env TERM=xterm-256color fish -c "source skel/.config/fish/conf.d/kognog-prompt.fish; echo \$tide_character_icon")
[ "$d" = 3 ] && [ "$c" = "❯" ] && echo "in a desktop terminal: unchanged (the icons and the ❯ are still there)" || echo "in a desktop terminal: CHANGED, see above"
rm -rf "$T"
