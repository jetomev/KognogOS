#!/usr/bin/env bash
# Issue #2: boot identity on an installed system. Old installer (main) vs this one.
# Safe anywhere: reads the installer text, replays the kernel-options edit on a
# throwaway copy under /tmp, and reads (never changes) this computer's start-up images.
# Logs to logs/check-2-<time>.log (+ -latest).
set -uo pipefail
cd "$(dirname "$0")/.."
mkdir -p logs
log="logs/check-2-$(date +%Y%m%d-%H%M%S).log"; ln -sfn "$(basename "$log")" logs/check-2-latest.log
exec > >(tee "$log") 2>&1
T=$(mktemp -d /tmp/kognog-check-2.XXXXXX)
render() { awk '/^cat > \$MNT\/root\/kognog-setup.sh <<SETUP/{f=1;print "cat <<SETUP";next} f{print} /^SETUP$/{exit}' | HOST=h TZONE=UTC KEYMAP=us FULLNAME=f USERNAME=u bash; }
git show main:installer/tui/kognog-install.sh > "$T/old-full.sh"; render < "$T/old-full.sh" > "$T/old.sh"
render < installer/tui/kognog-install.sh > "$T/new.sh"
for w in old new; do
  full=$([ $w = old ] && echo "$T/old-full.sh" || echo installer/tui/kognog-install.sh)
  grep -q "kognog-nvidia.conf" "$T/$w.sh" && n="starts the NVIDIA driver early" || n="does nothing for NVIDIA"
  grep -q "lsinitcpio" "$full" && c="checks the start-up image" || c="never checks the start-up image"
  echo "$w installer: $n; $c"
done
bash -n "$T/new.sh" && echo "new installer's setup part: written correctly (no typing errors)"
line=$(grep "GRUB_CMDLINE_LINUX_DEFAULT=" "$T/new.sh" | head -1)
for v in "" " nvidia_drm.modeset=1 nvidia_drm.fbdev=1"; do
  printf 'GRUB_DISTRIBUTOR="Arch"\nGRUB_CMDLINE_LINUX_DEFAULT="loglevel=3 quiet"\n' > "$T/grub"
  NVIDIA_CMD="$v" bash -c "${line//\/etc\/default\/grub/$T/grub}"
  echo "$([ -z "$v" ] && echo 'without NVIDIA' || echo 'with NVIDIA   '): $(grep CMDLINE "$T/grub")"
done
for img in /boot/initramfs-linux*.img; do
  case "$img" in *fallback*) continue;; esac
  INIT=$(lsinitcpio "$img" 2>/dev/null)
  miss=""; for piece in plymouthd renderers/drm.so themes/kognog; do grep -q "$piece" <<<"$INIT" || miss="$miss $piece"; done
  [ -z "$miss" ] && echo "this computer's $(basename "$img"): has the splash, its screen driver and KognogOS's theme" || echo "this computer's $(basename "$img"): lacks$miss"
done
rm -rf "$T"
