#!/usr/bin/env bash
# NOTE (2026-10-06): written for the first hypeForge disc (Hyprland, retired 2026-10-05) and
# saved onto main when that branch was deleted (tag archive/hypeforge-edition-hyprland).
# Since 2026-12-26 it installs the Sway disc (#13); the login screen is SDDM with KognogOS's greeter.
# kognog-install — install KognogOS from the live disc onto one whole disk.
#
#   sudo kognog-install              shows the disks, changes nothing
#   sudo kognog-install /dev/vda
#
# The first, small version of KognogOS's installer (issue #2), written for the
# hypeForge edition's VM test (2026-09-30). installForge, the real terminal app,
# grows out of it later.
#
# How: it copies the live system exactly as it is on the disc (the method
# Calamares-based distros use), then takes out the live-only parts, sets up
# the parts every computer needs for itself: start-up (initramfs + GRUB), the
# login screen, a user, a name, a time zone, and downloads the edition's apps.
# The disc is only the operating system (#13): the apps need the internet.
#
# Layout: UEFI only. GPT, a 1 GiB EFI partition at /boot/efi, the rest btrfs with
# subvolumes @ @home @snapshots @var_log @pkg (the layout grub-btrfs snapshots use).
#
# THE WHOLE DISK IS ERASED. It asks you to type the disk's name before it does.
set -euo pipefail

LIVE=/run/archiso/airootfs              # the disc's pristine system (squashfs), read-only
LOG=/tmp/kognog-install.log             # everything shown is also saved here, then copied
                                        # into the new system as /var/log/kognog-install.log
MNT=/mnt
APPS=/usr/local/lib/kognog/kognog-apps.py   # asks for the edition and its apps
PROFILES=/usr/share/kognog/profiles.toml    # config/profiles.toml, put there by build-iso.sh
PICKED=/tmp/kognog-packages.txt             # what they came to
say()  { printf '\n\033[1;35m==> %s\033[0m\n' "$*"; }
die()  { printf '\n\033[1;31m!! %s\033[0m\n' "$*" >&2; exit 1; }
ask()  { local a; read -r -p "$1 [$2]: " a; echo "${a:-$2}"; }

exec > >(tee -a "$LOG") 2>&1
echo "kognog-install started $(date)"

# 1 · Checks -----------------------------------------------------------------------------
[[ $EUID -eq 0 ]]                || die "run it with sudo"
[[ -d $LIVE/usr ]]               || die "this only runs from the KognogOS live disc"
[[ -d /sys/firmware/efi ]]       || die "this computer did not start in UEFI mode; this version needs UEFI"
disks() { lsblk -dpno NAME,SIZE,TYPE,MODEL,SERIAL | awk '$3 == "disk" && $1 !~ /zram|ram/'; }
DISK="${1:-}"
[[ -b $DISK ]]                   || { say "The disks in this computer"; disks; die "say which one: kognog-install /dev/<disk>"; }
DISK=$(realpath "$DISK")                # a lasting name (/dev/disk/by-id/...) works too: vda, nvme0n1 can swap between starts
[[ $(lsblk -dno TYPE "$DISK") == disk ]] || die "$DISK is not a whole disk"
[[ -z $(lsblk -no MOUNTPOINTS "$DISK" | tr -d '[:space:]') ]] || die "$DISK is in use"

# 2 · Questions --------------------------------------------------------------------------
say "About you and this computer"
USERNAME=$(ask "User name (lower case)" "user")
[[ $USERNAME =~ ^[a-z_][a-z0-9_-]*$ ]] || die "a user name is lower-case letters, digits, - and _"
FULLNAME=$(ask "Full name" "$USERNAME")
HOST=$(ask "Computer name" "kognogos")
TZONE=$(ask "Time zone" "America/New_York")
[[ -f /usr/share/zoneinfo/$TZONE ]] || die "unknown time zone: $TZONE"
KEYMAP=$(ask "Keyboard layout" "us")

say "The edition and its apps"
python3 "$APPS" ask "$PROFILES" "$PICKED"
if ! curl -fsS --max-time 15 -o /dev/null https://archlinux.org; then
    echo "No internet right now. Without it you get the system and its basic apps, none of the ones above."
    [[ $(ask "Go on without them? (yes/no)" "no") == yes ]] || die "stopped; nothing was changed. Connect (nmtui does Wi-Fi) and start again"
fi

# Another system's entry in the computer's start-up list (a hard disk's, not this disk's own old one).
OWN=$(lsblk -lnpo PARTUUID "$DISK" | grep . || true)
OTHERS=$(efibootmgr | grep -E '^Boot[0-9A-Fa-f]{4}' | grep -F 'HD(' | grep -viFf <(echo "${OWN:-none}") || true)
FIRST=yes
if [[ -n $OTHERS ]]; then
    say "This computer already starts something else"
    sed -E 's/^Boot[0-9A-Fa-f]{4}\*? +/  /; s/\t.*//' <<<"$OTHERS"
    echo "yes: the computer starts this KognogOS first from now on."
    echo "no:  its start-up list is left alone. You start this KognogOS from the other system's menu or the computer's own start-up menu."
    until FIRST=$(ask "Start this KognogOS first? (yes/no)" "yes"); [[ $FIRST == yes || $FIRST == no ]]; do echo "yes or no, please."; done
fi
# grub-install takes out every start-up entry whose line has the name it is given, so a second
# KognogOS on the computer needs a name of its own, or the first one stops starting.
BOOTID=KognogOS; n=2
while grep -qiF "$BOOTID" <<<"$OTHERS" && [[ $FIRST == yes ]]; do BOOTID="KognogOS-$n"; n=$((n+1)); done

say "The disk"
echo "All the disks in this computer:"
disks
echo
echo "The one to erase: $DISK, $(lsblk -dno SIZE "$DISK" | xargs), $(lsblk -dno MODEL,SERIAL "$DISK" | xargs)"
HOLDS=$(wipefs --no-act --noheadings "$DISK" 2>/dev/null || echo unreadable)
if [[ -n $HOLDS || $(lsblk -no NAME "$DISK" | wc -l) -gt 1 ]]; then
    printf '\033[1;31m!! THIS DISK IS NOT EMPTY. It holds:\033[0m\n'
    lsblk -po NAME,SIZE,FSTYPE,LABEL,PARTTYPENAME "$DISK"
else
    echo "It looks empty: no partitions and no file system on it."
fi
echo
echo "EVERYTHING on $DISK will be erased."
read -r -p "Type the disk's name ($DISK or ${DISK#/dev/}) to go ahead, anything else stops: " CONFIRM
[[ $CONFIRM == "$DISK" || $CONFIRM == "${DISK#/dev/}" ]] || die "stopped; nothing was changed"

# 3 · Disk -------------------------------------------------------------------------------
say "Partitioning $DISK"
sgdisk --zap-all "$DISK"
sgdisk -n1:0:+1G -t1:EF00 -c1:EFI -n2:0:0 -t2:8300 -c2:KognogOS "$DISK"
partprobe "$DISK"; udevadm settle
P1=$(lsblk -lnpo NAME "$DISK" | sed -n 2p)
P2=$(lsblk -lnpo NAME "$DISK" | sed -n 3p)
mkfs.fat -F32 -n EFI "$P1"
mkfs.btrfs -f -L KognogOS "$P2"

say "btrfs subvolumes"
mount "$P2" $MNT
for sv in @ @home @snapshots @var_log @pkg; do btrfs subvolume create "$MNT/$sv"; done
umount $MNT
OPTS=noatime,compress=zstd:1
mount -o $OPTS,subvol=@ "$P2" $MNT
mkdir -p $MNT/{home,.snapshots,var/log,var/cache/pacman/pkg,boot/efi}
mount -o $OPTS,subvol=@home      "$P2" $MNT/home
mount -o $OPTS,subvol=@snapshots "$P2" $MNT/.snapshots
mount -o $OPTS,subvol=@var_log   "$P2" $MNT/var/log
mount -o $OPTS,subvol=@pkg       "$P2" $MNT/var/cache/pacman/pkg
mount "$P1" $MNT/boot/efi

# 4 · Copy the live system ---------------------------------------------------------------
say "Copying KognogOS onto the disk (a few minutes)"
rsync -aAXH --info=progress2 --exclude='/home/liveuser' "$LIVE/" $MNT/
KVER=$(ls $MNT/usr/lib/modules | head -1)
install -m644 "$MNT/usr/lib/modules/$KVER/vmlinuz" $MNT/boot/vmlinuz-linux
genfstab -U $MNT > $MNT/etc/fstab

# 5 · Inside the new system --------------------------------------------------------------
say "Setting up the new system"
install -m644 "$PICKED" $MNT/root/kognog-packages.txt
cat > $MNT/root/kognog-setup.sh <<SETUP
set -euo pipefail
cd /

# Take out the live-only parts: the live user and its auto-login, the disc's own
# start-up recipe, and services that only make sense on the disc.
userdel liveuser 2>/dev/null || true
groupdel liveuser 2>/dev/null || true
rm -f /etc/sudoers.d/00-live /etc/motd /root/.automated_script.sh /root/.zlogin
rm -rf /etc/systemd/system/getty@tty1.service.d /etc/ssh/sshd_config.d/10-archiso.conf \\
       /etc/systemd/journald.conf.d/volatile-storage.conf /etc/systemd/logind.conf.d/do-not-suspend.conf \\
       /etc/systemd/resolved.conf.d/archiso.conf /etc/systemd/system-generators/systemd-gpt-auto-generator \\
       /etc/mkinitcpio.conf.d/archiso.conf /etc/pacman.d/hooks/uncomment-mirrors.hook \\
       /etc/pacman.d/hooks/zzzz99-remove-custom-hooks-from-airootfs.hook
for u in choose-mirror pacman-init livecd-talk livecd-alsa-unmuter etc-pacman.d-gnupg; do
    rm -f /etc/systemd/system/\$u.* /etc/systemd/system/*/\$u.*
done
systemctl disable sshd.service vboxservice.service vmtoolsd.service vmware-vmblock-fuse.service \\
    hv_fcopy_daemon.service hv_kvp_daemon.service hv_vss_daemon.service 2>/dev/null || true
rm -rf /etc/systemd/system/cloud-init.target.wants
# Package signing keys: the disc kept them in memory only.
pacman-key --init
pacman-key --populate archlinux
pacman -Q chaotic-keyring >/dev/null 2>&1 && pacman-key --populate chaotic || true
# nog's signing key (#9): signed nog packages install by file on a fresh system.
# Fetched from GitHub, where the key lives, and only the pinned fingerprint is trusted.
NOG_KEY=32E1D2AB9380BFD6BFE3BC1EAC2A3407CC070F9E
if curl -fsSL https://github.com/jetomev.gpg -o /root/nog-key.asc \\
   && pacman-key --add /root/nog-key.asc && pacman-key --lsign-key \$NOG_KEY; then
    echo "nog's signing key: added and trusted"
else
    echo "WARNING: nog's signing key could not be added (no network?). Later: nog install by file will ask for it."
fi
rm -f /root/nog-key.asc
# The package lists: the disc carries none, and without them nog and nogForge can't tell
# where a package comes from. No network: the first update fetches them.
pacman -Sy || echo "WARNING: the package lists could not be downloaded (no network?). The first update fetches them."

# Name, time, language, keyboard.
echo "$HOST" > /etc/hostname
ln -sf /usr/share/zoneinfo/$TZONE /etc/localtime
hwclock --systohc
sed -i 's/^#en_US.UTF-8/en_US.UTF-8/' /etc/locale.gen
locale-gen
echo LANG=en_US.UTF-8 > /etc/locale.conf
echo KEYMAP=$KEYMAP > /etc/vconsole.conf

# Start-up: KognogOS's initramfs recipe (issue #2: an install must not boot like stock Arch).
cat > /etc/mkinitcpio.d/linux.preset <<'EOF'
# mkinitcpio preset for the 'linux' package (KognogOS)
ALL_kver='/boot/vmlinuz-linux'
PRESETS=('default' 'fallback')
default_image='/boot/initramfs-linux.img'
fallback_image='/boot/initramfs-linux-fallback.img'
fallback_options='-S autodetect'
EOF
cat > /etc/mkinitcpio.conf.d/kognog.conf <<'EOF'
# KognogOS: the splash (plymouth) right after base + udev.
HOOKS=(base udev plymouth autodetect microcode modconf kms keyboard keymap consolefont block filesystems fsck)
EOF
for p in mkinitcpio-archiso archinstall clonezilla cloud-init livecd-sounds; do
    pacman -Q \$p >/dev/null 2>&1 && pacman -Rns --noconfirm \$p || true
done
# (removed after the start-up recipe above is in place, so the rebuild pacman
# triggers uses KognogOS's recipe, not the disc's)
mkinitcpio -P

# GRUB, with the KognogOS theme and the splash on the kernel line (F-1).
install -d /boot/grub/themes
cp -r /usr/share/kognog/grub-theme/kognogos /boot/grub/themes/
sed -i 's/^GRUB_DISTRIBUTOR=.*/GRUB_DISTRIBUTOR="KognogOS"/; s/^GRUB_CMDLINE_LINUX_DEFAULT=.*/GRUB_CMDLINE_LINUX_DEFAULT="quiet splash loglevel=3"/' /etc/default/grub
sed -i 's|^#\?GRUB_THEME=.*|GRUB_THEME="/boot/grub/themes/kognogos/theme.txt"|; s|^#\?GRUB_GFXMODE=.*|GRUB_GFXMODE=auto|' /etc/default/grub
grep -q '^GRUB_THEME=' /etc/default/grub || echo 'GRUB_THEME="/boot/grub/themes/kognogos/theme.txt"' >> /etc/default/grub
# GRUB 2.16 lists every firmware boot entry as "(EFI BootNext)" (DVD drive, shell,
# firmware apps). KognogOS's menu shows systems, not firmware plumbing (F-19).
grep -q '^GRUB_DISABLE_BOOTNEXT=' /etc/default/grub || echo 'GRUB_DISABLE_BOOTNEXT=true' >> /etc/default/grub
# The everyday kernel starts by default; GRUB alone would put linux-lts, the backup, first.
grep -q '^GRUB_TOP_LEVEL=' /etc/default/grub || echo 'GRUB_TOP_LEVEL="/boot/vmlinuz-linux"' >> /etc/default/grub
[[ $FIRST == yes ]] && LIST="" || LIST=--no-nvram
grub-install --target=x86_64-efi --efi-directory=/boot/efi --bootloader-id=$BOOTID \$LIST
# Also the standard fallback copy, EFI/BOOT/BOOTX64.EFI (F-18): firmware always looks
# there, so the system still starts when the firmware's own boot list is reset or lost
# (a BIOS update, a CMOS reset, some VMs). Found when the VM lost its KognogOS entry.
grub-install --target=x86_64-efi --efi-directory=/boot/efi --removable
grub-mkconfig -o /boot/grub/grub.cfg

# Login: KognogOS's own SDDM greeter (D-38), without the disc's auto-login.
rm -f /etc/sddm.conf.d/autologin.conf
# The first login is hypeForge's normal desktop. With no last login to go by, SDDM offers the
# first entry of its list, which is the safe mode (#13, seen in the test machine 2026-12-26).
install -d -o sddm -g sddm -m 750 /var/lib/sddm
printf '[Last]\nSession=/usr/share/wayland-sessions/sway-hypeforge.desktop\nUser=$USERNAME\n' > /var/lib/sddm/state.conf
chown sddm:sddm /var/lib/sddm/state.conf
# ... and with a lock screen: the disc's stand-in goes, the real gtklock answers (F-17).
rm -f /usr/local/bin/gtklock

# The Broadcom Wi-Fi driver only stays on a computer with such a card: it is built for every kernel.
grep -qs 0x14e4 \$(grep -ls '^0x0280' /sys/bus/pci/devices/*/class | sed 's/class\$/vendor/') /dev/null \\
    || pacman -Rns --noconfirm broadcom-wl-dkms || true

# The backup kernel, the graphics drivers and the edition's apps (#13, #14).
# The system already starts by itself at this point, so a failed
# download leaves a working computer and a list of what is missing, never a half install.
missing() { grep -vxFf <(pacman -Qq) /root/kognog-packages.txt || true; }
mapfile -t WANT < <(missing)
if ((\${#WANT[@]})); then
    echo "Downloading \${#WANT[@]} packages and what they need"
    # With the system's own updates (-u): new apps on old libraries is how an Arch system breaks.
    if ! pacman -Syu --needed --noconfirm "\${WANT[@]}"; then
        echo "All at once did not work; one at a time."
        for p in "\${WANT[@]}"; do pacman -S --needed --noconfirm "\$p" || true; done
    fi
fi
mapfile -t LEFT < <(missing)
if ((\${#LEFT[@]})); then
    printf '%s\n' "\${LEFT[@]}" > /var/log/kognog-missing-apps.txt
    echo "WARNING: not installed: \${LEFT[*]} (also in /var/log/kognog-missing-apps.txt)"
else
    echo "the kernels, drivers and the edition's apps: all installed"
fi
# NVIDIA (#2, step 4): the splash only paints if the driver loads early, in the initramfs, with
# modesetting on. The driver itself must be there for every kernel: nvidia-utils alone proves
# nothing, and switches the kernel's own driver off, so a driver that did not build is taken out.
if pacman -Qq | grep -qxE 'nvidia-(open|580xx)-dkms'; then
    BUILT=yes
    for d in /usr/lib/modules/*/; do
        [[ ! -e \$d/vmlinuz ]] || modinfo -k "\$(basename "\$d")" nvidia >/dev/null 2>&1 || BUILT=no
    done
    if [[ \$BUILT == yes ]]; then
        # the ? lets a later kernel without the driver still get its start-up image
        echo 'MODULES=(nvidia? nvidia_modeset? nvidia_uvm? nvidia_drm?)' > /etc/mkinitcpio.conf.d/kognog-nvidia.conf
        sed -i '/^GRUB_CMDLINE_LINUX_DEFAULT=/s/"\$/ nvidia_drm.modeset=1 nvidia_drm.fbdev=1"/' /etc/default/grub
        echo "NVIDIA driver: built for every kernel"
    else
        echo "WARNING: the NVIDIA driver could not be built, so the kernel's own driver (nouveau) is used."
        pacman -Rns --noconfirm \$(pacman -Qq | grep -E '^(lib32-)?nvidia-|^libva-nvidia-driver\$') || true
    fi
fi
# Start-up images and menu again, now with every kernel and driver that is there.
mkinitcpio -P || echo "WARNING: a start-up image had errors, see above"
grub-mkconfig -o /boot/grub/grub.cfg
# The browser: Brave is the disc's own, and stays only when picked or when the picked one is not there.
BROWSER=""; ENTRY=""
for b in google-chrome:google-chrome firefox:firefox brave-bin:brave-browser; do
    grep -qx "\${b%%:*}" /root/kognog-packages.txt && { BROWSER=\${b%%:*}; ENTRY=\${b##*:}; break; }
done
if [[ -n \$BROWSER ]] && ! pacman -Q "\$BROWSER" >/dev/null 2>&1; then
    echo "WARNING: \$BROWSER is not there, so Brave stays as the browser."
else
    [[ \$BROWSER == brave-bin ]] || pacman -Rns --noconfirm brave-bin || true
    if [[ -n \$ENTRY ]]; then
        sed -i "s/brave-browser\.desktop/\$ENTRY.desktop/g" /etc/skel/.config/mimeapps.list
    else
        sed -i '/brave-browser\.desktop/d' /etc/skel/.config/mimeapps.list
    fi
fi
rm -f /root/kognog-packages.txt

# The user. /etc/skel holds the KognogOS shell; hypeForge fills in the desktop at the first login.
useradd -m -G wheel -s /usr/bin/fish -c "$FULLNAME" "$USERNAME"
echo '%wheel ALL=(ALL:ALL) ALL' > /etc/sudoers.d/20-wheel
chmod 440 /etc/sudoers.d/20-wheel

systemctl enable NetworkManager.service bluetooth.service sddm.service
# Printing (cups starts when something prints; avahi finds printers on the network).
systemctl enable cups.socket cups.path avahi-daemon.service
# The firewall: nothing comes in unless this computer asked for it. Written by hand, because
# "ufw enable" would load the rules into the disc's running system instead.
sed -i 's/^ENABLED=.*/ENABLED=yes/' /etc/ufw/ufw.conf
systemctl enable ufw.service
# KognogOS's update check, on for every user (its preset file only counts when something applies it).
systemctl --global enable kognog-updates.timer
SETUP
arch-chroot $MNT bash /root/kognog-setup.sh
rm $MNT/root/kognog-setup.sh

say "A password for $USERNAME"
until arch-chroot $MNT passwd "$USERNAME"; do echo "Try again."; done

say "Boot identity check (#2)"
# The built start-up image must hold the splash, its screen driver and KognogOS's theme.
INIT=$(arch-chroot $MNT lsinitcpio /boot/initramfs-linux.img 2>/dev/null)
for piece in plymouthd renderers/drm.so themes/kognog; do
    grep -q "$piece" <<<"$INIT" && echo "start-up image has $piece" || echo "WARNING: start-up image lacks $piece (#2)"
done

say "Checks"
for u in cups.socket avahi-daemon.service ufw.service; do
    arch-chroot $MNT systemctl is-enabled "$u" >/dev/null 2>&1 && echo "$u: on" || echo "WARNING: $u is not on"
done
grep -q '^ENABLED=yes' $MNT/etc/ufw/ufw.conf && grep -q '^DEFAULT_INPUT_POLICY="DROP"' $MNT/etc/default/ufw \
    && echo "firewall: on, nothing comes in unasked" || echo "WARNING: the firewall is not set"
for k in linux linux-lts; do
    [[ -s $MNT/boot/vmlinuz-$k && -s $MNT/boot/initramfs-$k.img ]] && grep -q "vmlinuz-$k " $MNT/boot/grub/grub.cfg \
        && echo "kernel $k: in the start-up menu" || echo "WARNING: kernel $k is not in the start-up menu"
done
[[ $FIRST == no ]] && echo "start-up list: left alone" \
    || { efibootmgr | grep -qE "\* $BOOTID[[:space:]]" && echo "start-up entry: $BOOTID" || echo "WARNING: no start-up entry $BOOTID"; }
arch-chroot $MNT pacman -Q fakeroot base-devel >/dev/null 2>&1 && echo "fakeroot and base-devel: installed" || echo "WARNING: fakeroot or base-devel missing (#9, #11)"
# Trusted, not just present: gpg marks a signed-and-trusted key f or u, a merely present one -.
case "$(arch-chroot $MNT gpg --homedir /etc/pacman.d/gnupg --batch --with-colons --list-keys 32E1D2AB9380BFD6BFE3BC1EAC2A3407CC070F9E 2>/dev/null | grep '^pub:' | cut -d: -f2)" in
    f|u) echo "nog's signing key: trusted" ;;
    "")  echo "WARNING: nog's signing key is missing from pacman's keyring (#9)" ;;
    *)   echo "WARNING: nog's signing key is there but not trusted (#9)" ;;
esac

say "Done"
echo "== INSTALL FINISHED OK"
cp "$LOG" $MNT/var/log/kognog-install.log
umount -R $MNT
echo "KognogOS is installed on $DISK. Take the disc out and restart: sudo reboot"
