#!/usr/bin/env bash
# Issue #9: does a fresh install get nog's signing key? Old installer (main) vs this one.
# Safe anywhere: reads the installer text, fetches the public key from GitHub into a
# throwaway keyring under /tmp, and removes it. Nothing is installed or trusted here.
# Logs to logs/check-9-<time>.log (+ -latest).
set -uo pipefail
cd "$(dirname "$0")/.."
mkdir -p logs
log="logs/check-9-$(date +%Y%m%d-%H%M%S).log"; ln -sfn "$(basename "$log")" logs/check-9-latest.log
exec > >(tee "$log") 2>&1
KEY=32E1D2AB9380BFD6BFE3BC1EAC2A3407CC070F9E
T=$(mktemp -d /tmp/kognog-check-9.XXXXXX); mkdir -m700 "$T/gnupg"
render() { awk '/^cat > \$MNT\/root\/kognog-setup.sh <<SETUP/{f=1;print "cat <<SETUP";next} f{print} /^SETUP$/{exit}' | HOST=h TZONE=UTC KEYMAP=us FULLNAME=f USERNAME=u bash; }
git show main:installer/tui/kognog-install.sh | render > "$T/old.sh"
render < installer/tui/kognog-install.sh > "$T/new.sh"
for w in old new; do
  if grep -q "pacman-key --lsign-key $KEY\|lsign-key \$NOG_KEY" "$T/$w.sh" && grep -q "NOG_KEY=$KEY" "$T/$w.sh"; then
    echo "$w installer: adds and trusts nog's key ($KEY)"
  else
    echo "$w installer: no step adds nog's key"
  fi
done
bash -n "$T/new.sh" && echo "new installer's setup part: written correctly (no typing errors)"
if curl -fsSL https://github.com/jetomev.gpg -o "$T/key.asc" && gpg --homedir "$T/gnupg" --quiet --import "$T/key.asc" 2>/dev/null \
   && gpg --homedir "$T/gnupg" --list-keys --with-colons 2>/dev/null | grep -q "^fpr:::::::::$KEY:"; then
  echo "GitHub serves nog's key: yes, the fingerprint matches"
else
  echo "GitHub serves nog's key: NO (no network, or the key moved)"
fi
grep -q "signing key: trusted" installer/tui/kognog-install.sh && grep -q "pacman -Q fakeroot base-devel" installer/tui/kognog-install.sh && echo "new installer checks fakeroot, base-devel and that the key is trusted, at the end"
rm -rf "$T"
