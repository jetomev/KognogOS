#!/usr/bin/env bash
# Issue #16: the os-release hook, old and new, replayed in two throwaway folders.
# Safe anywhere: touches only a folder it makes under /tmp and removes at the end.
#   "KognogOS root"  has /usr/share/kognog/os-release (an installed KognogOS)
#   "plain root"     has none (a clean build root made on a KognogOS box)
# Logs to logs/replay-16-<time>.log (+ -latest).
set -uo pipefail
cd "$(dirname "$0")/.."
mkdir -p logs
log="logs/replay-16-$(date +%Y%m%d-%H%M%S).log"; ln -sfn "$(basename "$log")" logs/replay-16-latest.log
exec > >(tee "$log") 2>&1
T=$(mktemp -d /tmp/kognog-replay-16.XXXXXX)
old="/bin/sh -c 'cp /usr/share/kognog/os-release /usr/lib/os-release'"
new=$(grep '^Exec' iso/airootfs/etc/pacman.d/hooks/kognog-os-release.hook | sed 's/^Exec = //')
ok=1
for root in kognogos plain; do
  for which in old new; do
    rm -rf "$T/r"; mkdir -p "$T/r/usr/lib"; echo 'NAME="Arch Linux"' > "$T/r/usr/lib/os-release"
    if [ $root = kognogos ]; then mkdir -p "$T/r/usr/share/kognog"; echo 'NAME="KognogOS"' > "$T/r/usr/share/kognog/os-release"; fi
    c=$([ $which = old ] && echo "$old" || echo "$new")
    said=$(eval "${c//\/usr\//$T/r/usr/}" 2>&1); e=$?
    name=$(sed 's/NAME=//; s/"//g' "$T/r/usr/lib/os-release")
    printf '%-14s %s hook: %s, the system calls itself %s\n' "$([ $root = kognogos ] && echo 'KognogOS root,' || echo 'plain root,')" "$which" \
      "$([ $e = 0 ] && echo 'no error' || echo 'ERROR (cannot stat)')" "$name"
    [ $which = new ] && [ $e != 0 ] && ok=0
    [ $which = new ] && [ $root = kognogos ] && [ "$name" != KognogOS ] && ok=0
    [ $which = new ] && [ $root = plain ] && [ "$name" != "Arch Linux" ] && ok=0
  done
done
rm -rf "$T"
[ $ok = 1 ] && echo "OK: the new hook keeps KognogOS's name on KognogOS and stays quiet everywhere else." || echo "NOT OK: see the lines above."
