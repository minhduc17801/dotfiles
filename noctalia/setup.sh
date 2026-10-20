#!/usr/bin/env bash
# ── Deploy Noctalia config lên máy mới ──
# Đẩy settings.toml (clean), wallpaper, community palette và plugins vào đúng
# chỗ Noctalia đọc: $NOCTALIA_STATE_HOME/~/.local/state/noctalia.
#
#   ./noctalia/setup.sh           # deploy (backup settings.toml cũ trước)
#   ./noctalia/setup.sh --force   # ghi đè cả wallpaper/palette/plugins đã có
#
# Lưu ý: Settings UI ghi vào CHÍNH settings.toml đó, nên sau khi chỉnh UI ở máy
# nhà, chạy ./noctalia/capture.sh để kéo thay đổi ngược về repo.

set -euo pipefail

SCRIPT_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
STATE_DIR="${NOCTALIA_STATE_HOME:-$HOME/.local/state}/noctalia"
WALLPAPER_NAME="wallhaven-zpvvyo_2560x1440.png"
WALLPAPER_DIR="$HOME/Pictures/Wallpapers"
SOURCE_HOME="/home/minh"

FORCE=0
for arg in "$@"; do
    case "$arg" in
        --force | -f) FORCE=1 ;;
        -h | --help)
            sed -n '2,13p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'
            exit 0
            ;;
        *)
            echo "Unknown option: $arg" >&2
            exit 1
            ;;
    esac
done

echo "→ state dir: $STATE_DIR"

mkdir -p "$STATE_DIR/community-palettes" "$STATE_DIR/plugins/materialized" "$WALLPAPER_DIR"

# ── Wallpaper ──
if [ ! -f "$WALLPAPER_DIR/$WALLPAPER_NAME" ] || [ "$FORCE" -eq 1 ]; then
    cp "$SCRIPT_DIR/assets/$WALLPAPER_NAME" "$WALLPAPER_DIR/$WALLPAPER_NAME"
    echo "  wallpaper  → $WALLPAPER_DIR/$WALLPAPER_NAME"
else
    echo "  wallpaper  = đã có, bỏ qua"
fi

# ── Community palette ──
cp "$SCRIPT_DIR/assets/Oxocarbon.json" "$STATE_DIR/community-palettes/Oxocarbon.json"
echo "  palette    → $STATE_DIR/community-palettes/Oxocarbon.json"

# ── Plugins ──
mkdir -p "$STATE_DIR/plugins/materialized/community" "$STATE_DIR/plugins/materialized/official"
for src in "$SCRIPT_DIR"/assets/plugins/materialized/*/*/; do
    scope=$(basename "$(dirname "$src")")
    name=$(basename "$src")
    dest="$STATE_DIR/plugins/materialized/$scope/$name"
    if [ -d "$dest" ] && [ "$FORCE" -eq 0 ]; then
        echo "  plugin     = $scope/$name đã có, bỏ qua"
    else
        rm -rf "$dest"
        cp -r "$src" "$dest"
        echo "  plugin     → $scope/$name"
    fi
done

# ── Community theme templates (opencode/bat/tmux trong settings.toml) ──
mkdir -p "$STATE_DIR/community-templates"
for src in "$SCRIPT_DIR"/assets/community-templates/*/; do
    name=$(basename "$src")
    dest="$STATE_DIR/community-templates/$name"
    if [ -d "$dest" ] && [ "$FORCE" -eq 0 ]; then
        echo "  template   = $name đã có, bỏ qua"
    else
        rm -rf "$dest"
        cp -r "$src" "$dest"
        echo "  template   → $name"
    fi
done

# ── settings.toml (file mà Settings UI ghi và override mọi *.toml khác) ──
tmp=$(mktemp)
if [ "$HOME" = "$SOURCE_HOME" ]; then
    cp "$SCRIPT_DIR/settings.toml" "$tmp"
else
    sed "s|$SOURCE_HOME/|$HOME/|g" "$SCRIPT_DIR/settings.toml" >"$tmp"
    echo "  (rewrote $SOURCE_HOME/ → $HOME/ trong settings.toml)"
fi

if [ -f "$STATE_DIR/settings.toml" ] && cmp -s "$tmp" "$STATE_DIR/settings.toml"; then
    echo "  settings   = đã khớp, không đổi"
    rm -f "$tmp"
else
    if [ -f "$STATE_DIR/settings.toml" ]; then
        backup="$STATE_DIR/settings.toml.bak.$(date +%Y%m%d-%H%M%S)"
        cp "$STATE_DIR/settings.toml" "$backup"
        echo "  backup     → $backup"
    fi
    mv "$tmp" "$STATE_DIR/settings.toml"
    echo "  settings   → $STATE_DIR/settings.toml"
fi

# ── Reload nếu shell đang chạy ──
if noctalia msg config-reload >/dev/null 2>&1; then
    echo "→ đã reload Noctalia đang chạy"
    noctalia msg templates-apply >/dev/null 2>&1 && echo "→ đã apply theme templates"
else
    echo "→ Noctalia chưa chạy (hoặc chưa có): config sẽ được đọc ở lần start sau"
fi

echo "Done."
