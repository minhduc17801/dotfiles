# noctalia

Đồng bộ cấu hình Noctalia (bar, dock, theme, wallpaper, plugins) giữa các máy.

Stow **không** link gì từ package này (`.stow-local-ignore` chặn toàn bộ) — lý do:
Noctalia đọc config từ `$XDG_STATE_HOME`, không phải `~/.config`, và file mà
Settings UI ghi (`settings.toml`) **override** mọi `~/.config/noctalia/*.toml`.
Nên deploy bằng `setup.sh`, không bằng symlink.

## Nội dung

| File | Vai trò |
|---|---|
| `settings.toml` | config chuẩn hoá, **portable** (đã bỏ phần riêng máy) |
| `assets/wallhaven-zpvvyo_2560x1440.png` | wallpaper |
| `assets/Oxocarbon.json` | community palette đang dùng |
| `assets/plugins/materialized/` | 4 plugin đã bật: `cat`, `bongocat`, `screen_recorder`, `translator` |
| `assets/community-templates/` | template cộng đồng đang bật: `opencode`, `bat`, `tmux` |
| `setup.sh` | deploy repo → máy (có backup) |
| `capture.sh` | kéo config đang chạy → repo (có sanitize) |

## Dùng trên máy mới

```bash
cd ~/dotfiles
./noctalia/setup.sh          # deploy
./noctalia/setup.sh --force  # ghi đè cả wallpaper/plugin/template đã có
noctalia &                   # hoặc logout/login lại (niri spawn-at-startup)
```

`setup.sh` làm:
1. `cp` wallpaper → `~/Pictures/Wallpapers/` (đúng path trong settings.toml)
2. `cp` palette → `~/.local/state/noctalia/community-palettes/`
3. `cp` plugins → `~/.local/state/noctalia/plugins/materialized/`
4. `cp` templates → `~/.local/state/noctalia/community-templates/`
5. backup `settings.toml` hiện có rồi ghi `settings.toml` của repo
   (nếu `$HOME` khác `/home/minh`, tự rewrite path trong file)
6. `noctalia msg config-reload` + `templates-apply` nếu shell đang chạy

## Sau khi chỉnh Settings UI ở máy nhà

Settings UI ghi thẳng vào `~/.local/state/noctalia/settings.toml`. Kéo về repo:

```bash
./noctalia/capture.sh   # sanitize rồi ghi đè noctalia/settings.toml
git diff noctalia/settings.toml
```

`capture.sh` tự bỏ:
- `[wallpaper.monitors.<output>]`, `[wallpaper.last]` — tên output mỗi máy khác nhau
- `[lockscreen_widgets.widget."…@<output>"]` + `widget_order` — gắn cứng theo output
- `input_devices` — `/dev/input/by-id/...` của riêng máy đó
- nhiễu float (`0.59999998658895493` → `0.6`)

Muốn giữ lại phần nào thì sửa `DROP_PREFIXES` / `DROP_KEYS` trong `capture.sh`.

## Cấu trúc Noctalia liên quan

- config người dùng: `~/.config/noctalia/*.toml` (load theo alphabet, **không** đệ quy)
- config UI ghi ra: `~/.local/state/noctalia/settings.toml` → **thắng** lớp trên
- state nội bộ: `~/.local/state/noctalia/state.toml` (migration + template đã apply; xoá được, tự sinh lại)
- cache/log: `~/.cache/noctalia/`

Kiểm tra config thật sự có hiệu lực:

```bash
noctalia config export merged   # config home + settings.toml override
noctalia config validate        # như shell load
```
