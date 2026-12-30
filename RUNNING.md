# 🎮 ROGUE KING - Hướng dẫn chạy game

## 📋 Yêu cầu hệ thống

- **Windows 10/11** (64-bit)
- **Godot 4.7.2** (để development)
- **GPU**: Hỗ trợ OpenGL 3.3+ (cho build export)

---

## 🚀 CÁCH 1: Chạy trong Godot Editor (Development)

### Bước 1: Mở Godot Editor
```powershell
# Double-click file project.godot
& 'e:\projects\games\rogue-king\rouge-king\project.godot'

# HOẶC mở Godot và import project
```

### Bước 2: Chạy game
- Nhấn **F5** hoặc nút **Play** (▶️) ở góc phải trên
- Game sẽ mở trong cửa sổ 1280x720

### Bước 3: Chơi game
1. Nhấn **New Run**
2. Click vào node **N** (Normal Fight) trên map
3. Trong battle:
   - Click thẻ bài → Click ô mục tiêu trên board
   - Nhấn **End Turn** khi hết thẻ
   - Xem resolution animation
4. Chọn card reward sau khi thắng
5. Tiếp tục đến khi đánh bại Boss (White King)

---

## 🎯 CÁCH 2: Chạy Build Exported (Production)

### Bước 1: Export build (trong Godot Editor)
1. Vào **Project → Export**
2. Chọn **Windows Desktop**
3. Nhấn **Export Project...**
4. Lưu thành `e:\projects\games\rogue-king\builds\rogue-king.exe`

### Bước 2: Chạy build
```powershell
# Chạy trực tiếp
& 'e:\projects\games\rogue-king\builds\rogue-king.exe'

# HOẶC double-click file .exe trong File Explorer
```

---

## 🧪 CÁCH 3: Chạy Tests (GUT Framework)

### Chạy toàn bộ test suite
```powershell
# Import project (một lần duy nhất)
& 'e:\projects\engine\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe' `
  --headless --path 'e:\projects\games\rogue-king\rouge-king' --import

# Chạy tất cả tests
& 'e:\projects\engine\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe' `
  --headless --path 'e:\projects\games\rogue-king\rouge-king' `
  -s addons/gut/gut_cmdln.gd -gdir=res://tests -ginclude_subdirs -gexit
```

**Kết quả mong đợi**: 
```
Tests: 155/155
Asserts: 41,570
All tests passed!
```

### Chạy trong Godot Editor
1. Mở panel **GUT** (bottom dock)
2. Nhấn **Run All**

---

## ⚙️ CÁCH 4: Headless Mode (CI/CD)

```powershell
# Kiểm tra project boot được (không có giao diện)
& 'e:\projects\engine\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe' `
  --headless --path 'e:\projects\games\rogue-king\rouge-king' --quit

# Exit code 0 = thành công
```

---

## 🎮 Game Controls

### Mouse
- **Left click**: Chọn thẻ bài, di chuyển quân, tương tác UI
- **Right click**: Hủy chọn card/basic action
- **Scroll wheel**: Cuộn hand cards
- **Drag**: Kéo hand cards để cuộn (ngưỡng 12px)

### Keyboard
- **F5**: Play scene trong Godot Editor
- **Escape**: Quay lại menu (một số scene)

---

## 🐛 Troubleshooting

### Lỗi: "Godot không mở được"
**Nguyên nhân**: Path Godot engine sai
**Giải pháp**:
```powershell
# Kiểm tra file có tồn tại
Test-Path 'e:\projects\engine\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe'

# Nếu không có, tải Godot 4.7.2 từ https://godotengine.org/download/
```

### Lỗi: "Export preset not found"
**Giải pháp**:
1. Vào **Project → Export**
2. Nhấn **Add...**
3. Chọn **Windows Desktop**
4. Nhấn **Add Preset**

### Lỗi: "Script parse error"
**Giải pháp**:
1. Mở **Output** panel trong Godot
2. Xem chi tiết lỗi
3. Sửa file GDScript được chỉ định

### Lỗi: "Cannot find scene"
**Giải pháp**:
```powershell
# Import lại project
& 'e:\projects\engine\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe' `
  --headless --path 'e:\projects\games\rogue-king\rouge-king' --import
```

### Build .exe không chạy
**Nguyên nhân**: Thiếu Visual C++ Redistributable
**Giải pháp**: Tải từ https://aka.ms/vs/17/release/vc_redist.x64.exe

---

## 📊 Project Structure

```
rouge-king/
├── src/
│   ├── core/              # Pure logic engine (no Node)
│   │   ├── types.gd       # All enums
│   │   ├── config.gd      # Balance constants
│   │   ├── game_state.gd  # Complete battle state
│   │   ├── actions.gd     # Single mutator
│   │   ├── cards.gd       # Card effects
│   │   └── ...
│   ├── ui/                # Godot scenes/nodes
│   │   ├── scenes/        # Main scenes (menu, battle, map...)
│   │   ├── board_view.gd  # Board rendering + animation
│   │   └── ...
│   └── save/              # Save/load logic
├── tests/                 # GUT test suite
├── addons/gut/            # GUT 9.7.1 framework
├── docs/                  # Architecture docs
├── builds/                # Exported builds
└── project.godot          # Project config
```

---

## 🎯 Quick Start Checklist

- [ ] Mở Godot Editor (F5)
- [ ] Chạy game thành công
- [ ] Chơi 1 full run (menu → boss → victory/defeat)
- [ ] Chạy tests (155/155 passed)
- [ ] Export build .exe
- [ ] Test build trên máy khác

---

## 📞 Support

Nếu gặp vấn đề:
1. Kiểm tra **Output** panel trong Godot
2. Chạy tests để xác định lỗi
3. Xem logs trong `user://rogue_king_save.json`

---

**Version**: 1.0  
**Last Updated**: 2026-12-10  
**Engine**: Godot 4.7.2  
**Tests**: 155/155 passed (41,570 asserts)