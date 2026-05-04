#!/usr/bin/env bash
# Half-Life: Alyx GRUB Theme — installer
# https://github.com/DmitryBykov-ISPO/half-life-alyx-grub

set -euo pipefail

# ==== Pretty output ====
COBALT='\033[1;34m'
YELLOW='\033[1;33m'
GREY='\033[0;37m'
GREEN='\033[1;32m'
RED='\033[1;31m'
NC='\033[0m'

say()  { echo -e "${COBALT}>>>${NC} $*"; }
warn() { echo -e "${RED}!!!${NC} $*" >&2; }
ok()   { echo -e "${GREEN}✓${NC} $*"; }
ask()  { echo -ne "${YELLOW}?${NC} $* "; }

THEME_NAME="halflifealyx"
THEME_SRC="$(cd "$(dirname "$0")" && pwd)/${THEME_NAME}"
THEME_DST="/boot/grub/themes/${THEME_NAME}"
GRUB_DEFAULT="/etc/default/grub"
ROTATE_BIN="/usr/local/bin/halflifealyx-rotate.sh"
ROTATE_SVC="/etc/systemd/system/halflifealyx-rotate.service"

# ==== Sanity ====
if [[ $EUID -ne 0 ]]; then
    warn "Run with sudo: sudo $0"
    exit 1
fi

[[ -d "$THEME_SRC" ]]  || { warn "Theme source not found: $THEME_SRC"; exit 1; }
[[ -f "$GRUB_DEFAULT" ]] || { warn "$GRUB_DEFAULT not found"; exit 1; }

# ==== Detect screen resolution → bucket ====
detect_resolution() {
    local raw=""
    if [[ -r /sys/class/graphics/fb0/virtual_size ]]; then
        raw=$(cat /sys/class/graphics/fb0/virtual_size 2>/dev/null || true)
    fi
    if [[ -z "$raw" ]] && command -v xrandr &>/dev/null && [[ -n "${DISPLAY:-}" ]]; then
        raw=$(xrandr 2>/dev/null | awk '/\*/ {print $1; exit}' | tr 'x' ',')
    fi
    echo "$raw" | tr ',' 'x'
}

pick_res_bucket() {
    local w
    w=$(echo "$1" | cut -dx -f1 2>/dev/null || echo 0)
    if   (( w >= 2400 )); then echo "2560x1440"
    elif (( w >= 1700 )); then echo "1920x1080"
    else                       echo "1366x768"
    fi
}

NATIVE_RES=$(detect_resolution)
RES_BUCKET=$(pick_res_bucket "$NATIVE_RES")
say "Native resolution: ${NATIVE_RES:-unknown} → bucket $RES_BUCKET"

# ==== Discover available wallpaper stems ====
mapfile -t STEMS < <(ls "$THEME_SRC/backgrounds/" \
    | grep -E "_${RES_BUCKET}\.jpg$" \
    | sed -E "s/_${RES_BUCKET}\.jpg\$//" \
    | sort -u)

if [[ ${#STEMS[@]} -eq 0 ]]; then
    warn "No wallpapers for $RES_BUCKET in $THEME_SRC/backgrounds/"
    exit 1
fi

# ==== Mode menu ====
echo
say "Pick install mode:"
echo "  1) Single wallpaper       (one fixed background)"
echo "  2) Random one-time pick   (rolls now, then fixed)"
echo "  3) Random pool            (different wallpaper every boot)"
ask "Choose [1/2/3] (default: 1):"
read -r MODE
MODE="${MODE:-1}"
[[ "$MODE" =~ ^[123]$ ]] || { warn "Invalid mode."; exit 1; }

# Selected stems for installation
SELECTED_STEMS=()

select_one() {
    echo
    say "Available wallpapers (${#STEMS[@]}):"
    for i in "${!STEMS[@]}"; do
        printf "  ${YELLOW}%2d)${NC} %s\n" "$((i+1))" "${STEMS[$i]}"
    done
    echo
    ask "Pick a number [1-${#STEMS[@]}] (default: 1):"
    read -r CHOICE
    CHOICE="${CHOICE:-1}"
    [[ "$CHOICE" =~ ^[0-9]+$ && "$CHOICE" -ge 1 && "$CHOICE" -le "${#STEMS[@]}" ]] \
        || { warn "Invalid choice."; exit 1; }
    SELECTED_STEMS=( "${STEMS[$((CHOICE-1))]}" )
}

select_pool() {
    echo
    say "Pool selection. Available wallpapers (${#STEMS[@]}):"
    for i in "${!STEMS[@]}"; do
        printf "  ${YELLOW}%2d)${NC} %s\n" "$((i+1))" "${STEMS[$i]}"
    done
    echo
    echo "  Enter:  'all'           — use every wallpaper"
    echo "          '3,5,7'         — only these (comma separated)"
    echo "          '1-10'          — range"
    echo "          '1-5,12,20-24'  — mixed"
    echo
    ask "Pool [default: all]:"
    read -r SPEC
    SPEC="${SPEC:-all}"

    if [[ "$SPEC" == "all" ]]; then
        SELECTED_STEMS=( "${STEMS[@]}" )
        return
    fi

    declare -A picked=()
    IFS=',' read -ra PARTS <<< "$SPEC"
    for part in "${PARTS[@]}"; do
        part=$(echo "$part" | tr -d ' ')
        if [[ "$part" =~ ^[0-9]+-[0-9]+$ ]]; then
            local a=${part%-*}
            local b=${part#*-}
            for ((i=a;i<=b;i++)); do
                if (( i >= 1 && i <= ${#STEMS[@]} )); then
                    picked[$i]=1
                fi
            done
        elif [[ "$part" =~ ^[0-9]+$ ]]; then
            if (( part >= 1 && part <= ${#STEMS[@]} )); then
                picked[$part]=1
            fi
        fi
    done

    if (( ${#picked[@]} == 0 )); then
        warn "No valid indices in '$SPEC'."
        exit 1
    fi

    for idx in $(printf '%s\n' "${!picked[@]}" | sort -n); do
        SELECTED_STEMS+=( "${STEMS[$((idx-1))]}" )
    done
}

case "$MODE" in
    1) select_one ;;
    2) PICK_IDX=$((RANDOM % ${#STEMS[@]}))
       SELECTED_STEMS=( "${STEMS[$PICK_IDX]}" )
       say "Random one-time pick: ${SELECTED_STEMS[0]}"
       ;;
    3) select_pool ;;
esac

say "Will install ${#SELECTED_STEMS[@]} wallpaper(s)."

# ==== Copy theme files ====
say "Installing theme into $THEME_DST ..."
mkdir -p "$THEME_DST"
# Copy theme.txt, icons, select_*, but NOT all backgrounds (we ship only chosen ones)
cp -r "$THEME_SRC/icons" "$THEME_DST/"
cp "$THEME_SRC/theme.txt" "$THEME_DST/"
cp "$THEME_SRC"/select_*.png "$THEME_DST/"

# First wallpaper as the "current" background.jpg
FIRST_STEM="${SELECTED_STEMS[0]}"
cp "$THEME_SRC/backgrounds/${FIRST_STEM}_${RES_BUCKET}.jpg" "$THEME_DST/background.jpg"
ok "Theme files copied. Current background: $FIRST_STEM"

# ==== Random pool setup (mode 3) ====
if [[ "$MODE" == "3" ]]; then
    POOL_DIR="$THEME_DST/backgrounds-pool"
    mkdir -p "$POOL_DIR"
    # Wipe stale pool files (case of re-run)
    find "$POOL_DIR" -maxdepth 1 -type f -delete

    for stem in "${SELECTED_STEMS[@]}"; do
        cp "$THEME_SRC/backgrounds/${stem}_${RES_BUCKET}.jpg" "$POOL_DIR/${stem}.jpg"
    done
    ok "Pool of ${#SELECTED_STEMS[@]} wallpapers copied to $POOL_DIR"

    # Install rotator script
    install -m 755 "$THEME_SRC/../tools/halflifealyx-rotate.sh" "$ROTATE_BIN"
    install -m 644 "$THEME_SRC/../tools/halflifealyx-rotate.service" "$ROTATE_SVC"
    systemctl daemon-reload
    systemctl enable halflifealyx-rotate.service >/dev/null 2>&1
    ok "Rotator service enabled (runs once per boot)."
else
    # Disable any previously installed rotator if re-running in single mode
    if [[ -f "$ROTATE_SVC" ]]; then
        systemctl disable halflifealyx-rotate.service >/dev/null 2>&1 || true
        rm -f "$ROTATE_SVC" "$ROTATE_BIN"
        ok "Removed any previous rotator setup."
    fi
fi

# ==== Backup grub default once ====
if [[ ! -f "${GRUB_DEFAULT}.bak.halflifealyx" ]]; then
    cp "$GRUB_DEFAULT" "${GRUB_DEFAULT}.bak.halflifealyx"
    ok "Backup of $GRUB_DEFAULT saved."
fi

# ==== Patch /etc/default/grub ====
patch_grub_var() {
    local key="$1" val="$2" file="$GRUB_DEFAULT"
    if grep -qE "^[#[:space:]]*${key}=" "$file"; then
        sed -i -E "s|^[#[:space:]]*${key}=.*$|${key}=${val}|" "$file"
    else
        echo "${key}=${val}" >> "$file"
    fi
}

patch_grub_var "GRUB_THEME"           "\"${THEME_DST}/theme.txt\""
patch_grub_var "GRUB_GFXMODE"         "\"${RES_BUCKET},auto\""
patch_grub_var "GRUB_TIMEOUT"         "5"
patch_grub_var "GRUB_TERMINAL_OUTPUT" "\"gfxterm\""
ok "Patched $GRUB_DEFAULT"

# ==== Regenerate grub.cfg ====
say "Regenerating /boot/grub/grub.cfg ..."
grub-mkconfig -o /boot/grub/grub.cfg
ok "GRUB config regenerated."

echo
case "$MODE" in
    1) ok "Done. Reboot to see Half-Life: Alyx GRUB with: ${FIRST_STEM}" ;;
    2) ok "Done. Reboot to see Half-Life: Alyx GRUB with: ${FIRST_STEM} (random one-time)" ;;
    3) ok "Done. Reboot — random wallpaper from pool of ${#SELECTED_STEMS[@]} on every boot."
       echo -e "   ${GREY}Pool: $(printf '%s ' "${SELECTED_STEMS[@]}")${NC}"
       ;;
esac
echo -e "${GREY}Tip: re-run sudo ./install.sh anytime to switch mode or pool.${NC}"
