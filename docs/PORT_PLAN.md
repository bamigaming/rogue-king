# Rogue King — Kế hoạch port sang Godot 4.7

Port 1:1 từ prototype web (TypeScript + Vite + Phaser 3.90, hoàn thành 7 phase,
243 test) sang Godot 4.7 + GDScript. Giữ nguyên toàn bộ cơ chế; chỉ đổi runtime.

## Quyết định đã chốt (2026-11-14)

| # | Quyết định | Chọn | Lý do |
|---|---|---|---|
| 1 | Kiến trúc thư mục | `src/core` thuần tách `src/ui` | Giữ nguyên tắc "pure engine" của prototype, test headless được |
| 2 | Test harness | GUT 9.7.1 (`addons/gut`) | Chuẩn cộng đồng, chạy CLI headless, có panel trong editor |
| 3 | Renderer | `gl_compatibility` | Docs Godot khuyến nghị cho game 2D; duy nhất hỗ trợ web export; phủ phần cứng rộng nhất. Forward+/Mobile bị loại vì không chạy trên web và cần GPU Vulkan/D3D12 mới |
| 4 | Tên project | `Rogue King` | Sửa lỗi chính tả "rouge king" |
| 5 | `test.gd` placeholder | Đã xóa | File template rỗng, không dùng |

## Trạng thái các giai đoạn

- [x] **Giai đoạn 1 — Khảo sát & kế hoạch.** Đọc prototype (17 file core, 4 file
  content, 243 test), chốt kiến trúc + 5 quyết định trên.
- [x] **Giai đoạn 1.5 — Hạ tầng.** `project.godot` (tên, viewport 1280x720,
  stretch canvas_items+expand, gl_compatibility, dọn Jolt/D3D12); xóa `test.gd`;
  cây thư mục; cài GUT 9.7.1 + `.gutconfig.json`; bật plugin.
- [x] **Giai đoạn 2 — Nền móng core.** Port: `types.gd`, `config.gd`, `rng.gd`
  (mulberry32 bit-identical), `board.gd`, `entity.gd`, `entities.gd`,
  `buff.gd`, `intent.gd`, `bridge.gd`, `fire_tile.gd`, `ally_action.gd`,
  `hit.gd`, `collision_info.gd`, `resolution_event.gd`, `game_state.gd` (clone
  sâu), `invariants.gd` (17 bất biến), `content/pieces.gd`.
  **Kết quả: 53/53 test GUT headless PASSED (388 asserts).**
- [x] **Giai đoạn 3 — Battle core.** `chess.gd`, `intent_ai.gd`, `resolution.gd`
  (strike/walk/cancel + charge collision), `turn.gd`, `battle.gd`, `actions.gd`
  (single mutator), `content/encounters.gd`; UI: `battle.tscn` (board, telegraph,
  End Turn, HUD). **55/55 test PASSED.**
- [x] **Giai đoạn 4 — Thẻ bài.** `cards.gd` (targeting + 9 effect primitives),
  `content/cards.gd` (24 thẻ + upgrade), HandView, click-to-play, Authority,
  draw/reshuffle, PileOverlay, PreviewView (simulate_resolution).
- [x] **Giai đoạn 5 — Run meta.** `mapgen.gd` (3 làn × 8 tầng, seeded, 200-seed
  property test), `run.gd`, `allies.gd`, `buffs.gd`, relics; RunStore autoload,
  Map/Reward/Rest/Treasure/End scenes, main.tscn navigation.
- [x] **Giai đoạn 6 — Save + polish.** `serialize.gd` + `save/storage.gd`
  (user://, versioned, round-trip cả battle đang chơi), tutorial overlay,
  SFX placeholder (beep sinh runtime), nút Continue ở menu.
- [x] **Giai đoạn 7 — Tổng kiểm thử.** `test_collision.gd` (5 kịch bản charge
  collision), export_presets.cfg (Windows Desktop).
  **Kết quả cuối: 107/107 test GUT headless PASSED (41.450 asserts).**

Còn lại (tuỳ chọn, chưa làm): tween di chuyển quân, settings, touch, dev
autoplay button, build export thật (cần cài export templates).

## Đợt bổ sung (2026-11-14) — hoàn tất các mục tuỳ chọn

- [x] **Tween di chuyển quân.** `board_view.gd` thêm lớp animation
  presentation-only: quân tween giữa ô cũ → ô mới (0.28s, ease-out), quân mất
  HP flash đỏ (0.4s), quân chết fade-out thành ghost (0.45s). Logic state
  không bị đụng đến; `_draw_pieces` đọc vị trí visual theo entity id.
- [x] **Settings.** `SettingsStore` (class_name, `user://rogue_king_settings.json`,
  hỏng file → fallback mặc định im lặng) + autoload `Settings` (master volume,
  sfx on/off, fullscreen; apply vào AudioServer bus + window mode) + scene
  `settings.tscn` (slider volume, 2 checkbox, Back) + nút Settings ở menu.
  `Sfx.play()` tôn trọng `Settings.sfx_enabled`.
- [x] **Touch.** `project.godot`: `emulate_mouse_from_touch=true` (touch sinh
  mouse event → toàn bộ UI mouse-driven chạy được trên màn hình cảm ứng),
  `emulate_touch_from_mouse=false`, handheld orientation landscape.
- [x] **Dev autoplay.** `Autoplay.pick_action()` (thuần, test được: chơi thẻ
  đầu tiên còn chơi được, hết thì End Turn, tính cả discount Grave Sigil) +
  nút "Auto: ON/OFF" trong battle scene điều khiển player side.
- [x] **Export build.** Cài Godot export templates 4.7.2.stable, export
  Windows Desktop release ra `builds/rogue-king.exe` (exclude GUT + tests).
  **Kết quả: 16 scripts, 41.466 asserts — All tests passed; smoke 3 scene
  (settings/battle/main) EXIT:0; bản build `rogue-king.exe` +
  `rogue-king.pck` boot headless EXIT:0.**
  Lỗi đã gặp: (1) thư mục đích `builds/` chưa tồn tại → Godot báo
  "export path doesn't exist"; (2) `Start-Process` nối args không quote →
  preset name "Windows Desktop" bị cắt thành "Windows"; (3) **bsdtar truncates
  các entry lớn trong zip64** — `windows_release_x86_64.exe` chỉ được giải nén
  35/109MB khiến exe export hỏng ("not a valid application"); fix bằng giải
  nén lại bằng .NET `ZipFile::ExtractToDirectory` (kích thước đúng
  109,268,480 bytes) rồi export lại.

## Đợt sửa theo feedback (2026-11-14)

- [x] **Nút Menu trong game.** `UIKit.make_menu_button()` (factory chung) +
  `RunStore.go_to_menu()` (về menu không đụng run — Continue vẫn hoạt động).
  Thêm nút ở battle (góc phải HUD, trên nút Auto), map, reward, rest, treasure
  (góc phải trên). Riêng battle **lưu battle đang chơi vào run trước khi rời**
  (`run.battle = state` + `set_run`) nên Continue resume đúng chỗ.
- [x] **Resume battle giữa phase RESOLUTION.** Trước đây rời battle giữa lượt
  White rồi quay lại sẽ kẹt (chỉ có nhánh INTENT được xử lý); giờ `_ready`
  gọi `_step_resolution()` khi phase là RESOLUTION.
- [x] **Scroll cho khu thẻ bài.** `hand_view.gd`: `clip_contents` (thẻ không
  tràn ra ngoài panel), cuộn bằng mouse wheel hoặc **kéo** (chuột/cảm ứng,
  ngưỡng 12px để phân biệt click vs drag), hover highlight thẻ dưới con trỏ,
  mũi tên `<` `>` ở mép khi còn thẻ ngoài màn, click mapping theo offset,
  tự clamp offset khi tay bài co lại. Math clamp tách thành static
  `clamp_scroll()` để test headless (5 test mới).
  **Kết quả: 17 scripts, 41.474 asserts — All tests passed; smoke 5 scene
  (battle/map/reward/rest/treasure) EXIT:0; build lại exe EXIT:0.**
- Fix kèm: dời nút Auto từ (664,320) — trước đó đè lên tiêu đề "Battle log" —
  lên góc phải HUD (1100,80), nút Menu đặt trên nó (1100,36).

## Đợt sửa layout (2026-11-14)

- [x] **Board không còn bị khu thẻ bài che.** Nguyên nhân: board chiếm
  y 104..616 (`BOARD_ORIGIN (80,104)` + 8×64px) trong khi hand panel nằm
  y 596..708 → 20px cuối hàng rank 1 bị che. Fix: `BOARD_ORIGIN` → (80, 48)
  (board y 48..560), hand panel xuống sát đáy y 608..720 (sửa cả offsets
  trong `battle.tscn` lẫn `HAND_RECT` trong `layout.gd`) → cách nhau 48px.
  Preview overlay tự theo board vì dùng `UILayout.square_*`. Cập nhật lại exe.
  **Kết quả: 41.474 asserts — All tests passed; smoke battle EXIT:0; build
  mới boot EXIT:0.**

## Đợt sửa chữ thẻ bài (2026-11-14)

- [x] **Chữ trong thẻ tự động xuống dòng.** Nguyên nhân: `hand_view.gd` dùng
  `draw_string()` — hàm này chỉ **cắt** chữ tại giới hạn width, không wrap,
  nên mô tả dài bị mất chữ. Fix: đổi sang `draw_multiline_string()` (word-wrap
  native của Godot) + `font.get_multiline_string_size()` để đo:
  tên thẻ wrap tối đa 2 dòng (font 13), mô tả bắt đầu **động** dưới tên thực
  tế, wrap tối đa 3 dòng (tự giảm còn 2 dòng nếu tên đã wrap 2 dòng để không
  đè group label ở đáy thẻ), group label ghim đáy (font 9).
- [x] **Nút chọn thẻ ở Reward** bật `autowrap_mode = AUTOWRAP_WORD_SMART`
  (qua `set()` để an toàn trên mọi phiên bản engine) — mô tả dài xuống dòng
  trong nút thay vì bị cắt.
  **Kết quả: All tests passed; smoke battle + reward EXIT:0; build mới
  boot EXIT:0.**

## Đợt sửa telegraph + legend (2026-11-14)

- [x] **Mũi tên chỉ mục tiêu của quân Trắng.** Trước đây telegraph chỉ có ô
  màu (đỏ = attack, vàng = move) + highlight đường đi; giờ mỗi Intent vẽ thêm
  **mũi tên** từ tâm quân (`intent.from_square`) đến tâm ô mục tiêu, cùng màu
  với loại intent. Hình học tách thành hàm thuần `UILayout.arrow_geometry()`
  (line bắt đầu ngoài rim quân 26px, đầu mũi tên tam giác cách tâm ô đích
  8px, guard cho arrow quá ngắn) — test headless được (3 test mới).
- [x] **Legend giải thích ô đặc biệt.** Panel chữ nhỏ dưới board (2 hàng ×
  2 cột, y 578/596): ô **Abyss** (đen — chặn slider, quân bị đẩy vào chết),
  ô **Fire** (cam — 1 damage mỗi lượt), ô **đỏ** (attack target), ô
  **vàng** (move target). Mỗi entry gồm ô màu 12×12 + chữ giải thích.
  **Kết quả: All tests passed; smoke battle EXIT:0; build mới boot EXIT:0.**

Mỗi giai đoạn dừng chờ xác nhận trước khi sang giai đoạn tiếp theo.

## Cách kiểm tra giai đoạn hiện tại

```powershell
# Từ thư mục bất kỳ; phải in "All tests passed!" và exit 0
& 'e:\projects\engine\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe' `
  --headless --path 'e:\projects\games\rogue-king\rouge-king' `
  -s addons/gut/gut_cmdln.gd -gdir=res://tests -ginclude_subdirs -gexit
```

Trong Godot editor: panel **GUT** (bottom dock) → *Run All*.

## Ghi chú kỹ thuật

- RNG được port bit-identical từ mulberry32 của prototype: cùng seed cho cùng
  dãy số với bản web (đối chiếu bằng Node tại `.tools/node` của prototype).
- `Square` của TS → `Vector2i` của Godot; so sánh ô = so sánh giá trị.
- State bất biến kiểu TS → `clone()` sâu rồi mutate bản sao; mutator duy nhất
  là `Actions.apply_action()` (sẽ có ở Giai đoạn 3).
- Prototype gốc nằm ở `C:\Users\dumpl\.cline\data\workspaces\chat\rogue-king`
  (chỉ đọc tham chiếu, không sửa).

## Bổ sung sau port: Admin Settings + Basic Actions (2026-11-14)

### RulesConfig (`src/core/rules_config.gd`)
Bộ luật tinh chỉnh được cho playtest cân bằng, sống trong `RunState` (áp dụng
cho cả run) và trong mỗi `GameState` (battle), serialize cùng save:

| Trường | Mặc định | Ý nghĩa |
|---|---|---|
| `discard_hand_at_end_turn` | `false` | true: hết lượt, thẻ dư trong tay vào discard (draw rỗng sẽ shuffle discard vào draw — sẵn có); false: giữ nguyên tay (luật gốc) |
| `authority_per_turn` | `3` | Authority mỗi lượt (Black Banner vẫn +1) |
| `basic_actions_enabled` | `true` | Bật/tắt basic actions |
| `basic_action_cost` | `1` | Giá Authority mỗi basic move/attack |

### Basic Actions (`src/core/basic_actions.gd`)
Quân Đen (King + allies) đi/đánh theo luật cờ, trả Authority, chỉ trong phase
CHAOS, qua 2 action type mới `BASIC_MOVE` / `BASIC_ATTACK` trong mutator duy
nhất `Actions.apply_action()`. Target sinh từ chính `Chess.move_options /
attack_options` (Abyss, Pact of Wind, friendly fire đều đúng như Intent).
UI: click quân Đen → highlight xanh (đi) / đỏ (đánh) + vòng vàng; chuột phải
hủy; hint ở HUD.

### Admin Settings (`src/ui/scenes/admin_settings.tscn`)
Màn chỉnh 4 luật trên, mở từ menu (nút **Admin Settings**). Mọi thay đổi được
áp dụng **ngay lập tức**: lưu làm mặc định (`Settings.admin_rules` qua
`SettingsStore`), đẩy vào run đang chơi và battle đang diễn ra
(`Settings.set_admin_rules`), nên chỉnh giữa trận được khi playtest.

### Kiểm thử
- `tests/test_rules.gd`: 15 test (mặc định, roundtrip dict + save, override
  Authority, Black Banner, discard on/off, basic move/attack/friendly-fire/
  ally, 5 case bị chặn, cost 0, helpers, rules chảy vào battle từ run).
- Full suite: **19 scripts, 146/146 tests, 41.545 asserts — All passed**.
- Smoke: battle / admin_settings / menu chạy headless sạch; build
  `rogue-king.exe` export lại và boot headless EXIT 0.

### Lỗi đã gặp và xử lý
1. `RulesConfig` không vào global class cache sau khi thêm file mới → parse
   error dây chuyền ở autoload. Nguyên nhân: lệnh `--import` foreground bị
   ngắt giữa chừng. Fix: chạy import detached (`Start-Process`), chờ xong rồi
   mới chạy test; xác minh qua `global_script_class_cache.cfg`.
2. Export lại báo `Invalid export preset name: Windows` — `Start-Process`
   nối args không quote, preset `"Windows Desktop"` bị cắt. Fix: nhúng quote
   thủ công `'"Windows Desktop"'` trong ArgumentList.
3. Bản build cũ đang chạy giữ khóa `rogue-king.exe` → không ghi đè được. Fix:
   rename exe/pck cũ thành `*.old.*` (rename được phép trên Windows với file
   đang chạy) rồi export bản mới; file `.old` sẽ xóa được sau khi đóng game.


## Hotfix: HUD biến mất trong battle (2026-11-14)

### Nguyên nhân gốc
Khi thêm `set_hint()` vào `hud_view.gd` (tính năng basic actions), edit đã
chèn **giữa hàm `set_state`**: phần còn lại của `set_state` (battle log +
result overlay) thành code mồ côi bên trong `set_hint`, tham chiếu `state`
không tồn tại trong scope đó → **parse error → script HUD không load → node
HUD trống trơn → toàn bộ stats bên phải biến mất**.

Bài học quy trình: smoke test trước đó chỉ grep **stdout**; parse error của
Godot nằm ở **stderr** — từ giờ smoke test phải check cả hai luồng.

### Sửa
1. `hud_view.gd`: gộp lại `set_state` (log + result về đúng chỗ), `set_hint`
   chỉ còn 2 dòng. Nhân tiện làm đẹp: thêm **panel nền** (`COL_PANEL`) cho
   cột stats và **đường kẻ mảnh** phía trên Battle log.
2. `battle.gd _ready`: fix luôn bug resume — mở lại battle đã lưu **giữa lượt
   CHAOS** trước đây chỉ `_open_chaos()` (không làm gì khi phase đã là CHAOS)
   → màn hình trống. Giờ luôn `_refresh()` sau khi advance; battle đã kết thúc
   khi resume được vẽ kết quả rồi trả về run.
3. Regression test mới `tests/test_hud.gd`: (a) `hud_view.gd` parse được,
   (b) instantiate `battle.tscn` → HUD giữ script, label Authority/Turn có
   nội dung, log không rỗng, End Turn bật. GUT không tự load hud_view.gd nên
   test này là lưới bắt lỗi parse cho UI scene.

### Xác thực
- Full suite: **20 scripts, 148/148 tests, 41.552 asserts — All passed**.
- Smoke battle scene: stdout + stderr đều sạch (trước đây stderr có 4 parse
  error).
- Export lại `rogue-king.exe` (pck 192.9KB) — boot headless EXIT 0; dọn xong
  các file build cũ (`*.old.*`, `~RF*.TMP`).


## Nâng cấp scroll khu thẻ bài: scrollbar hiển thị (2026-11-14)

### Vấn đề
Scroll cũ chỉ gồm wheel + kéo mù + chevron chữ nhỏ — về mặt kỹ thuật hoạt động
nhưng **vô hình** với người chơi: không có gì chỉ ra tay bài có thể cuộn, và
khi rút nhiều thẻ mới, các thẻ mới nằm ngoài màn hình bên phải.

### `hand_view.gd` — cơ chế scroll hiển thị rõ
1. **Scrollbar thật** ở đáy panel khi tay bài tràn (track + thumb):
   - **Kéo thumb** → cuộn chính xác (thumb bám theo con trỏ, giữ điểm cầm)
   - **Click track** (phần trống) → cuộn một trang về phía click
   - Thumb sáng hơn khi đang kéo; ẩn hẳn khi tất cả thẻ vừa panel
2. **Auto-scroll khi rút thẻ mới**: hand tăng so với lần set_state trước →
   nhảy tới cuối hàng để thẻ mới nhìn thấy ngay; hand co lại chỉ clamp, không
   giật vị trí.
3. Wheel nhanh hơn (120px/notch), giữ nguyên kéo-thẻ-để-cuộn (ngưỡng 12px
   phân biệt click), chevron `<` `>` sáng hơn làm chỉ dẫn.
4. Toán học tách hàm static pure để test headless: `content_width`,
   `page_step`, `scrollbar_geometry` (track/thumb/max_offset),
   `offset_from_thumb_x` (pointer + grab dx → offset).

### Kiểm thử
- `tests/test_hand_view.gd` +7 test: scrollbar ẩn khi vừa; geometry track/
  thumb hợp lệ; thumb đi hết track theo offset; map pointer→offset (đầu/giữa/
  cuối); page_step; auto-scroll khi rút; giữ vị trí khi chơi thẻ.
- Full suite: **20 scripts, 155/155 tests, 41.570 asserts — All passed**.
- Smoke battle scene (stdout + stderr) sạch; export lại `rogue-king.exe`
  (pck 195.1KB) — boot headless EXIT 0.

### Lỗi đã gặp và xử lý
Insert test vào `test_hand_view.gd` bằng `insert_line` đã nhân bản một hàm và
để lại một dòng assert mồ côi cuối file → parse error → GUT bỏ qua cả file
(19 scripts, mất 12 test). Phát hiện qua cảnh báo "does not extend GutTest"
và số script/test giảm; sửa bằng cách gỡ bản nhân bản + dòng mồ côi.

