#!/usr/bin/env bash
# Half-Life: Alyx GRUB — random background rotator.
# Picks a random wallpaper from /boot/grub/themes/halflifealyx/backgrounds-pool/
# and copies it as background.jpg. Runs once per boot via systemd.

set -euo pipefail

THEME_DIR="/boot/grub/themes/halflifealyx"
POOL_DIR="$THEME_DIR/backgrounds-pool"
BG="$THEME_DIR/background.jpg"

[[ -d "$POOL_DIR" ]] || exit 0

mapfile -t POOL < <(find "$POOL_DIR" -maxdepth 1 -type f \( -name '*.jpg' -o -name '*.png' \) | sort)

[[ ${#POOL[@]} -gt 0 ]] || exit 0

# Pick uniformly at random
PICK="${POOL[$((RANDOM % ${#POOL[@]}))]}"

# Skip if same as current (avoid useless write on noatime fs)
if [[ -f "$BG" ]] && cmp -s "$PICK" "$BG"; then
    exit 0
fi

cp "$PICK" "$BG"
sync
