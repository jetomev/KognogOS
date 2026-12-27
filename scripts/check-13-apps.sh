#!/usr/bin/env bash
# check-13-apps.sh: the disc is only the system, and the installer's app picker does what it says (#13, #14).
# Installs nothing. The last part asks today's repositories (needs the internet):
#   LOCAL_REPO=<folder with kognog-local.db>  the packages no repository has (default: iso/local-repo)
set -uo pipefail
cd "$(dirname "$0")/.." || exit 1
LOCAL_REPO="$(realpath "${LOCAL_REPO:-iso/local-repo}")"
T=$(mktemp -d); trap 'rm -rf --one-file-system "$T"' EXIT
FAILS=0
ok() { echo "ok    $1"; }
no() { echo "FAIL  $1"; FAILS=$((FAILS+1)); }
P=config/profiles.toml; A=installer/tui/kognog-apps.py
has() { grep -qx "$2" "$1"; }
pick() { printf '%b' "$2" | python3 "$A" ask "$P" "$T/$1" >"$T/$1.screen" 2>&1; }
want() { local f=$1 p; shift; for p; do
    if [[ $p == -* ]]; then has "$T/$f" "${p#-}" && no "$f: ${p#-} should not be there" || ok "$f: no ${p#-}"
    else has "$T/$f" "$p" && ok "$f: $p" || no "$f: $p is missing"; fi; done; }

grep -vE '^#|^$' iso/packages.x86_64 | sort > "$T/disc"
for p in elisa kdenlive simple-scan claude-desktop claude-code google-chrome discord obsidian steam spotify \
         onlyoffice-bin gimp lutris wine retroarch vscodium; do
    has "$T/disc" "$p" && no "the disc still lists $p" || ok "the disc has no $p"
done
for p in plymouth eza bat fd fzf thunderbird brave-bin hypeforge; do has "$T/disc" "$p" && ok "the disc has $p" || no "the disc lost $p"; done

pick basic '\n\n'                 # Enter, Enter: Basic as it comes
want basic google-chrome claude-desktop claude-code simple-scan yay -elisa -kdenlive -discord -obsidian -steam -brave-bin -linux-lts -nvidia-open-dkms
pick work '2\n\n'
want work google-chrome claude-desktop claude-code simple-scan elisa kdenlive discord obsidian onlyoffice-bin -steam
n() { grep -m1 -F "] $2" "$T/$1.screen" | grep -oE '[0-9]+' | head -1; }
pick swap "1\n$(n basic 'Google Chrome') $(n basic 'Claude Desktop') $(n basic 'Steam')\n\n2\n"
want swap firefox steam lib32-vulkan-radeon claude-code -google-chrome -claude-desktop -brave-bin
pick brave "1\n$(n basic 'Google Chrome')\n\n1\n"
want brave brave-bin -google-chrome
pick none "1\n$(n basic 'Google Chrome')\n\n0\n"
want none -google-chrome -brave-bin -firefox claude-desktop
pick wrong '9\nx\n1\n99\nabc\n\n'  # wrong answers ask again and change nothing
cmp -s "$T/wrong" "$T/basic" && ok "wrong answers change nothing" || no "wrong answers changed the list"
pick early '2\n' && no "an unfinished answer went through" || ok "an unfinished answer stops"
[[ -e $T/early ]] && no "an unfinished answer left a list" || ok "an unfinished answer leaves no list"

# The script that runs inside the new system, as the installer writes it out.
( USERNAME=u FULLNAME=F HOST=h TZONE=UTC KEYMAP=us KVER=1
  eval "cat <<SETUP
$(sed -n '/^cat > \$MNT\/root\/kognog-setup.sh <<SETUP$/,/^SETUP$/p' installer/tui/kognog-install.sh | sed 1d)" ) > "$T/setup.sh"
bash -n installer/tui/kognog-install.sh && bash -n "$T/setup.sh" && [[ $(wc -l < "$T/setup.sh") -gt 100 ]] && ok "both scripts read cleanly" || no "a script does not read"

# Today's repositories: does every list work out?
sed "s|@LOCAL_REPO@|file://$LOCAL_REPO|" iso/pacman.conf > "$T/pacman.conf"
mkdir -p "$T/db/local" "$T/cache"
if fakeroot pacman -Sy --disable-sandbox --config "$T/pacman.conf" --dbpath "$T/db" --logfile /dev/null >"$T/sync" 2>&1; then
    solve() { mapfile -t L < "$2"; pacman -Sp --noconfirm --cachedir "$T/cache" --config "$T/pacman.conf" --dbpath "$T/db" --print-format '%n %s' "${L[@]}" >"$T/$1.solved" 2>"$T/$1.err" \
        && ok "$1: $(wc -l < "$T/$1.solved") packages, $(awk '{s+=$2} END {printf "%.1f GB", s/1e9}' "$T/$1.solved") to download" || { no "$1 does not work out:"; tail -5 "$T/$1.err"; }; }
    solve disc "$T/disc"
    for e in basic work swap brave; do
        { grep -vx brave-bin "$T/disc"; cat "$T/$e"; } | sort -u > "$T/$e.all"; solve "$e-installed" "$T/$e.all"
    done
    awk '{print $1}' "$T/disc.solved" | grep -xE 'elisa|kdenlive|simple-scan|claude-.*|discord|obsidian|steam|google-chrome|spotify|plasma-.*|kwin|gnome-shell|nvidia-utils' >"$T/crept" \
        && no "came in with something else: $(tr '\n' ' ' <"$T/crept")" || ok "none of them comes in with something else"
    [[ -z ${KEEP:-} ]] || cp "$T"/*.solved "$KEEP/"
    # Every free swap must be downloadable.
    for s in $(python3 -c "import tomllib;d=tomllib.load(open('$P','rb'))
apps=set(d['basic']['preinstalled_proprietary']+d['work']['adds']+d['installer']['offered'])
print(*[s for a in d['proprietary'] if a in apps for s in d['proprietary'][a]])"); do
        pacman -Sp --config "$T/pacman.conf" --dbpath "$T/db" "$s" >/dev/null 2>&1 && ok "swap $s exists" || no "swap $s is in no repository"
    done
else no "the repositories did not answer"; tail -3 "$T/sync"; fi
echo; ((FAILS)) && { echo "$FAILS failed"; exit 1; }; echo "all good"
