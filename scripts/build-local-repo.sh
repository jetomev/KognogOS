#!/usr/bin/env bash
# build-local-repo.sh — gather the KognogOS packages no binary repo has into a
# local pacman repo the ISO build can consume (run as regular user).
#
# Three sources: the AUR (what users get), the Forge Suite checkout for the two
# apps with no release yet, and our Sway, already built there (never on the AUR).
#
# Why: the live ISO ships nog + the Forge suite + Fresh, but those are
# AUR-only (not in any binary repo mkarchiso can reach). Standard archiso
# answer: a file:// repo baked from locally built packages, referenced by
# iso/pacman.conf as [kognog-local].
#
# Rebuild whenever one of these ships a new version, then rebuild the ISO.
set -euo pipefail

REPO="$(cd "$(dirname "$0")/.." && pwd)"
OUT="$REPO/iso/local-repo"
WORK="$(mktemp -d /tmp/kognog-localrepo.XXXX)"
PKGS=(python-forgekit nog grubforge alacrittyforge sudoforge nightforge displayforge workspaceforge
      windowforge nogforge defaultappsforge bitlaforge fresh-editor-bin proton-ge-custom-bin)
# No release yet: built from the last commit of this Forge Suite checkout.
FORGE_SUITE="${FORGE_SUITE:-$HOME/Programs/forge-suite}"
SUITE_PKGS=(hypeforge themeforge)
# Our Sway, built by hypeforge/sway-hypeforge (hypeForge D-127: only in KognogOS's own source).
SWAY_PKG="${SWAY_PKG:-$(ls -t "$HOME"/Programs/forge-suite/hypeforge/dist/sway-hypeforge-[0-9]*.pkg.tar.zst 2>/dev/null | head -1)}"
[[ -x "$FORGE_SUITE/scripts/test-package.sh" ]] || { echo "!! no scripts/test-package.sh in $FORGE_SUITE" >&2; exit 1; }
[[ -f "$SWAY_PKG" ]] || { echo "!! sway-hypeforge is not built (SWAY_PKG=)" >&2; exit 1; }
# Ready-made programs, only repackaged: built WITHOUT installing their runtime
# dependencies on this computer (makepkg -d). Empty for now; the mechanism stays.
NODEPS_PKGS=()
# Built in a clean chroot (devtools), never on this computer: for packages whose build
# needs things we do not want installed here. Empty for now (the Hyprland disc used it
# for hyprland-plugins, cliamp, monique); fill it for the Sway disc.
CHROOT_PKGS=()
CHROOT="$REPO/iso/chroot"

mkdir -p "$OUT"
# Start from an empty repo, so an old version can never ride along next to a new one.
rm -f "$OUT"/*.pkg.tar.zst
for p in "${PKGS[@]}"; do
    echo "==> $p"
    git clone --depth 1 "https://aur.archlinux.org/$p.git" "$WORK/$p"
    # Already built here at the AUR's version? Then that file is the one.
    ready=""
    while read -r f; do
        f="$HOME/Programs/aur-$p/$(basename "$f")"
        [[ $f != *-debug-* && -f $f ]] && ready=$f
    done < <(cd "$WORK/$p" && makepkg --packagelist)
    if [[ -n $ready ]]; then
        echo "    already built: $ready"
        cp "$ready" "$OUT/"
        continue
    fi
    # -d: what it needs at run time is the disc's business, not this computer's
    ( cd "$WORK/$p" && makepkg -d --noconfirm --clean )
    cp "$WORK/$p/"*.pkg.tar.zst "$OUT/"
done

for p in "${SUITE_PKGS[@]}"; do
    echo "==> $p (from $FORGE_SUITE)"
    "$FORGE_SUITE/scripts/test-package.sh" "$p" "$OUT"
done
echo "==> sway-hypeforge ($SWAY_PKG)"
cp "$SWAY_PKG" "$OUT/"
rm -f "$OUT"/*-debug-*.pkg.tar.zst

for p in "${NODEPS_PKGS[@]}"; do
    echo "==> $p (repackaged, nothing installed here)"
    git clone --depth 1 "https://aur.archlinux.org/$p.git" "$WORK/$p"
    ( cd "$WORK/$p" && makepkg -d --noconfirm --clean )
    cp "$WORK/$p/"*.pkg.tar.zst "$OUT/"
done

for p in "${CHROOT_PKGS[@]}"; do
    echo "==> $p (clean chroot)"
    command -v mkarchroot >/dev/null || { echo "!! devtools missing: nog install devtools" >&2; exit 1; }
    # mkarchroot needs the parent folder to exist, or it cannot resolve the path
    # and stops with "Please specify a working directory" (2026-09-30).
    mkdir -p "$CHROOT"
    [[ -d "$CHROOT/root" ]] || sudo mkarchroot "$CHROOT/root" base-devel
    sudo arch-nspawn "$CHROOT/root" pacman -Syu --noconfirm
    git clone --depth 1 "https://aur.archlinux.org/$p.git" "$WORK/$p"
    ( cd "$WORK/$p" && makechrootpkg -c -r "$CHROOT" )
    cp "$WORK/$p/"*.pkg.tar.zst "$OUT/"
done

# (Re)generate the repo database from everything present.
rm -f "$OUT"/kognog-local.db* "$OUT"/kognog-local.files*
repo-add "$OUT/kognog-local.db.tar.gz" "$OUT"/*.pkg.tar.zst
rm -rf "$WORK"
echo
echo "local repo ready: $OUT ($(ls "$OUT"/*.pkg.tar.zst | wc -l) packages)"
