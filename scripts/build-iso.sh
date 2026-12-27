#!/usr/bin/env bash
# build-iso.sh — stage the KognogOS identity into the archiso profile and
# build the ISO. Run as regular user; mkarchiso itself is invoked via sudo.
#
# Staging (before every build, so repo sources stay canonical):
#   skel/                 -> airootfs/etc/skel  AND  airootfs/home/liveuser
#   config/tier-pins.toml -> airootfs/etc/nog/
#   config/pacman.conf    -> airootfs/etc/pacman.conf   (the BOOTED system's;
#                            the build-time iso/pacman.conf is separate)
#   config/nanorc         -> airootfs/etc/nanorc
#   config/sudoers-kognog -> airootfs/etc/sudoers.d/10-kognog
#   wallpapers + emblem   -> airootfs/usr/share/... (mirrors install-look.sh)
#
# Work dir lives ON DISK under iso/work (NOT /tmp — it's a 16G tmpfs and the
# system being built would eat it). iso/work + iso/out are gitignored.
set -euo pipefail

REPO="$(cd "$(dirname "$0")/.." && pwd)"
ISO="$REPO/iso"
AIR="$ISO/airootfs"
# Started without a terminal (from a chat): the password comes through sudoForge's box.
SUDO=(sudo); [[ -t 0 ]] || SUDO=(sudo -A -k)
DEFAULT_WP="KognogOS Semi - Logo Catppuccin Mocha.png"

[[ -f "$ISO/local-repo/kognog-local.db.tar.gz" ]] || {
    echo "!! local repo missing — run scripts/build-local-repo.sh first" >&2
    exit 1
}

echo "==> staging skel"
rm -rf "$AIR/etc/skel" "$AIR/home/liveuser"
mkdir -p "$AIR/etc" "$AIR/home"
cp -r "$REPO/skel" "$AIR/etc/skel"
cp -r "$REPO/skel" "$AIR/home/liveuser"
# Live session only: Chrome cannot ride the ISO, so the default-browser
# references swap to Brave (installed systems keep Chrome — installforge
# fetches it with consent).
for d in "$AIR/etc/skel" "$AIR/home/liveuser"; do
    # one source for the greeting: the copy in skel had gone stale (found 2026-12-26)
    cp "$REPO/config/sysinfo.py" "$d/.config/fish/sysinfo.py"
    sed -i 's/google-chrome.desktop/brave-browser.desktop/g' "$d/.config/mimeapps.list"
done

echo "==> staging system configs"
mkdir -p "$AIR/etc/nog" "$AIR/etc/sudoers.d"
# NOTE: nog.conf is deliberately NOT staged. The nog package ships its own
# /etc/nog/nog.conf and every value KognogOS had in its copy was identical
# to nog's default -- so the file could only ever drift, and it had: a
# relative tier_pins path that resolved to a nonexistent /etc/config/... ,
# and tier1_days = 0, which removes the hold from kernel/glibc/systemd
# entirely and says nothing. tier-pins.toml below IS a real override (239
# pins against nog's 56) and stays.
cp "$REPO/config/tier-pins.toml" "$AIR/etc/nog/tier-pins.toml"
cp "$REPO/config/pacman.conf"    "$AIR/etc/pacman.conf"
cp "$REPO/config/nanorc"         "$AIR/etc/nanorc"
cp "$REPO/config/sudoers-kognog" "$AIR/etc/sudoers.d/10-kognog"

echo "==> staging the look"
mkdir -p "$AIR/usr/share/wallpapers/kognog" "$AIR/usr/share/pixmaps"
cp "$REPO/assets/wallpapers/"*.png "$AIR/usr/share/wallpapers/kognog/"
cp "$REPO/assets/wallpapers/$DEFAULT_WP" "$AIR/usr/share/wallpapers/kognog/default.png"
cp "$REPO/assets/icons/kognogos.png" "$AIR/usr/share/pixmaps/kognogos.png"
cp "$REPO/assets/icons/plymouth-spinner.png" "$AIR/usr/share/pixmaps/kognogos-spinner.png"
install -Dm644 "$REPO/assets/icons/kognogos.png" "$AIR/usr/share/icons/hicolor/256x256/apps/kognogos.png"
install -Dm644 "$REPO/config/os-release" "$AIR/usr/share/kognog/os-release"

echo "==> staging the GRUB theme (the installer puts it in /boot/grub/themes)"
rm -rf "$AIR/usr/share/kognog/grub-theme"
install -d "$AIR/usr/share/kognog/grub-theme"
cp -r "$REPO/assets/grub-theme/kognogos" "$AIR/usr/share/kognog/grub-theme/"

echo "==> staging the installer"
install -Dm755 "$REPO/installer/tui/kognog-install.sh" "$AIR/usr/local/bin/kognog-install"
install -Dm755 "$REPO/installer/tui/kognog-apps.py" "$AIR/usr/local/lib/kognog/kognog-apps.py"
install -Dm644 "$REPO/config/profiles.toml" "$AIR/usr/share/kognog/profiles.toml"

echo "==> staging plymouth theme assets"
PLY="$AIR/usr/share/plymouth/themes/kognog"
cp "$REPO/assets/icons/kognogos.png"        "$PLY/logo.png"
cp "$REPO/assets/icons/plymouth-spinner.png" "$PLY/spinner.png"

echo "==> building ISO (sudo mkarchiso)"
# mkarchiso caches completed steps in the work dir and silently SKIPS them
# on rerun — a stale work dir means a sub-second "build" that changes
# nothing (learned live, 2026-07-30). Always start clean.
# SAFETY (2026-09-30): a previous build had left /sys and the firmware's efivars attached
# inside work/. `rm -rf` walked into them and deleted this computer's UEFI boot entries
# (they had to be recreated with efibootmgr). So: detach anything attached under work/,
# refuse to go on if something is still attached, and never let rm cross into another
# filesystem (--one-file-system).
if findmnt -rno TARGET | grep -q "^$ISO/work/"; then
    echo "==> detaching filesystems left attached under $ISO/work"
    findmnt -rno TARGET | grep "^$ISO/work/" | sort -r | xargs -r -d '\n' "${SUDO[@]}" umount -R
fi
if findmnt -rno TARGET | grep -q "^$ISO/work/"; then
    echo "!! something is still attached under $ISO/work; not deleting anything:" >&2
    findmnt -rno TARGET | grep "^$ISO/work/" >&2
    exit 1
fi
[[ ! -e "$ISO/work" ]] || "${SUDO[@]}" rm -rf --one-file-system "$ISO/work"
mkdir -p "$ISO/work" "$ISO/out"
! compgen -G "$ISO/out/kognogos-*.iso" >/dev/null || "${SUDO[@]}" rm -f "$ISO/out/"kognogos-*.iso
# The package shelf is this checkout's own, wherever it lives; pacman needs its full path.
CONF="$ISO/work.pacman.conf"
sed "s|@LOCAL_REPO@|file://$ISO/local-repo|" "$ISO/pacman.conf" > "$CONF"
"${SUDO[@]}" mkarchiso -v -C "$CONF" -w "$ISO/work" -o "$ISO/out" "$ISO"
echo
ls -lh "$ISO/out/"
