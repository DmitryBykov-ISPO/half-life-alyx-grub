#!/usr/bin/env bash
# Half-Life: Alyx GRUB Theme — uninstaller
# Removes theme + rotator service, restores /etc/default/grub from backup.

set -euo pipefail

COBALT='\033[1;34m'
RED='\033[1;31m'
GREEN='\033[1;32m'
NC='\033[0m'

say()  { echo -e "${COBALT}>>>${NC} $*"; }
ok()   { echo -e "${GREEN}✓${NC} $*"; }
warn() { echo -e "${RED}!!!${NC} $*" >&2; }

[[ $EUID -eq 0 ]] || { warn "Run with sudo: sudo $0"; exit 1; }

THEME_DST="/boot/grub/themes/halflifealyx"
GRUB_DEFAULT="/etc/default/grub"
BACKUP="${GRUB_DEFAULT}.bak.halflifealyx"
ROTATE_BIN="/usr/local/bin/halflifealyx-rotate.sh"
ROTATE_SVC="/etc/systemd/system/halflifealyx-rotate.service"

# Disable + remove rotator
if [[ -f "$ROTATE_SVC" ]]; then
    systemctl disable halflifealyx-rotate.service >/dev/null 2>&1 || true
    rm -f "$ROTATE_SVC" "$ROTATE_BIN"
    systemctl daemon-reload
    ok "Removed rotator service."
fi

# Restore grub default
if [[ -f "$BACKUP" ]]; then
    cp "$BACKUP" "$GRUB_DEFAULT"
    ok "Restored $GRUB_DEFAULT from backup."
else
    say "No backup found — leaving $GRUB_DEFAULT as is."
fi

# Remove theme dir
if [[ -d "$THEME_DST" ]]; then
    rm -rf "$THEME_DST"
    ok "Removed $THEME_DST"
fi

say "Regenerating /boot/grub/grub.cfg ..."
grub-mkconfig -o /boot/grub/grub.cfg
ok "Done. Reboot to see plain GRUB."
