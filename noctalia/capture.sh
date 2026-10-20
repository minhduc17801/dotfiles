#!/usr/bin/env bash
# ── Kéo config Noctalia hiện tại ngược về repo ──
# Chạy sau khi chỉnh Settings UI, để những gì UI ghi vào
# $NOCTALIA_STATE_HOME/noctalia/settings.toml được commit lại vào dotfiles.
#
# Script tự sanitize để file portable giữa các máy:
#   - bỏ [wallpaper.monitors.<output>], [wallpaper.last]
#   - bỏ [lockscreen_widgets.widget."...@<output>"] + widget_order
#   - bỏ input_devices (đường dẫn /dev/input/by-id của máy này)
#   - làm sạch nhiễu float (0.59999998658895493 → 0.6)

set -euo pipefail

SCRIPT_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
STATE_FILE="${NOCTALIA_STATE_HOME:-$HOME/.local/state}/noctalia/settings.toml"
DST="$SCRIPT_DIR/settings.toml"

[ -f "$STATE_FILE" ] || {
    echo "Không thấy $STATE_FILE" >&2
    exit 1
}

python3 - "$STATE_FILE" "$DST" <<'PY'
import re
import sys

src, dst = sys.argv[1], sys.argv[2]

DROP_PREFIXES = ("wallpaper.monitors.", "wallpaper.last", "lockscreen_widgets.widget.")
DROP_KEYS = ("widget_order", "input_devices")

FLOAT_RE = re.compile(r'^(\s*[A-Za-z0-9_."-]+\s*=\s*)(-?\d+\.\d+)(\s*)$')

out = []
dropping_indent = None  # indent của section đang bị bỏ

for line in open(src, encoding="utf-8"):
    stripped = line.strip()

    header = re.match(r'^(\s*)\[([^\]]+)\]', line)
    if header:
        indent, name = len(header.group(1)), header.group(2)
        if dropping_indent is not None and indent <= dropping_indent:
            dropping_indent = None
        if dropping_indent is None and name.startswith(DROP_PREFIXES):
            dropping_indent = indent
            continue

    if dropping_indent is not None:
        continue

    key = stripped.split("=", 1)[0].strip() if "=" in stripped else None
    if key in DROP_KEYS:
        continue

    m = FLOAT_RE.match(line)
    if m:
        head, val, tail = m.groups()
        line = f"{head}{round(float(val), 4)!r}{tail}"

    out.append(line)

text = "".join(out)
# gộp dòng trống thừa (do bỏ section) nhưng giữ 1 dòng giữa các section
text = re.sub(r"\n{3,}", "\n\n", text).rstrip("\n") + "\n"

with open(dst, "w", encoding="utf-8") as f:
    f.write(text)

print(f"  settings ← {src}")
print(f"  wrote      {dst}")
PY
