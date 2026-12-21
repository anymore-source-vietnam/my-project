# Mori UI Library

Thư viện UI Roblox (Luau) chạy được trên executor và hỗ trợ đầy đủ **mobile**.

## Điểm nổi bật

- **Không viền (no border)**: Không dùng `UIStroke`, phân tầng hoàn toàn bằng sắc độ nền dịu và khoảng trắng.
- **Bo tròn vừa phải**: Cửa sổ `12px`, thẻ `8px`, nút/input `6px` — mềm mại nhưng không bị kiểu viên thuốc quá tròn.
- **Không AI-look**: Không gradient neon, không đen kịt/xanh chói. Có sẵn 4 bảng màu matte dịu mắt: `Mori` (mặc định), `Slate`, `Sand`, `Paper` (nền sáng dịu).
- **Nhiều không gian & mượt mà**: Padding rộng, chuyển động tween `Quint`, mở rộng dropdown/color picker trực tiếp bên trong danh sách cuộn.
- **Hỗ trợ mobile thực thụ**:
  - Tự động chuyển thanh **tab ngang** khi màn hình dọc hẹp (`< 580px`) và giữ **sidebar trái** trên màn hình ngang / PC.
  - Kéo cửa sổ & nút nổi bằng cả **touch** và **mouse**, tự động kẹp không bị trôi ra ngoài màn hình.
  - Tự động khoá cuộn trang khi đang kéo **Slider** hoặc **ColorPicker** trên điện thoại.
  - Nút nổi thu gọn / mở lại có thể kéo di chuyển tự do.
- **Tương thích executor**: Hỗ trợ `cloneref`, `gethui()`, `syn.protect_gui`, fallback `CoreGui` / `PlayerGui`, tự dọn cửa sổ cũ khi execute lại. Không phụ thuộc asset ID bên ngoài nên không bao giờ bị lỗi mất icon.

## Cách dùng nhanh

```lua
local Mori = loadstring(game:HttpGet("https://raw.githubusercontent.com/anymore-source-vietnam/my-project/main/Mori.lua"))()

local Window = Mori:CreateWindow({
    Title = "Mori",
    Subtitle = "Workspace",
    Theme = "Mori", -- "Mori" | "Slate" | "Sand" | "Paper"
    Size = UDim2.fromOffset(660, 450),
    Keybind = Enum.KeyCode.RightControl,
    MobileButton = true,
    ConfirmClose = false,
})

local Tab = Window:AddTab("General")
local Section = Tab:AddSection("Controls")

Section:AddToggle({
    Title = "Smooth camera",
    Description = "Làm mượt góc nhìn.",
    Default = false,
    Flag = "smooth_cam",
    Callback = function(state)
        print("Toggle:", state)
    end,
})

Section:AddSlider({
    Title = "Walk speed",
    Min = 16,
    Max = 100,
    Default = 16,
    Step = 1,
    Suffix = " ws",
    Flag = "walk_speed",
    Callback = function(value)
        print("Speed:", value)
    end,
})
```

Xem ví dụ đầy đủ tại [Example.lua](Example.lua).

## Các component hỗ trợ

- `Section:AddParagraph({ Title, Content })`
- `Section:AddLabel(text)`
- `Section:AddDivider()`
- `Section:AddButton({ Title, Description, ButtonText, Danger, Callback })`
- `Section:AddToggle({ Title, Description, Default, Flag, Callback })`
- `Section:AddSlider({ Title, Description, Min, Max, Default, Step, Suffix, Flag, Callback })`
- `Section:AddDropdown({ Title, Description, Options, Default, Multi, Search, Flag, Callback })`
- `Section:AddInput({ Title, Description, Placeholder, Default, Numeric, FinishOnly, ClearOnFocus, Flag, Callback })`
- `Section:AddKeybind({ Title, Description, Default, Flag, Callback, ChangedCallback })`
- `Section:AddColorPicker({ Title, Description, Default, Flag, Callback })`

## API cửa sổ & thư viện

- `Window:Notify({ Title, Description, Duration, Type })` — `Type`: `"info"` | `"success"` | `"warning"` | `"danger"`
- `Window:Confirm({ Title, Description, ConfirmText, CancelText, Danger, OnConfirm })`
- `Window:SetTheme(nameOrTable)` — đổi theme trực tiếp theo thời gian thực
- `Window:SetVisible(bool)` / `Window:Toggle()`
- `Window:SetToggleKey(enumKeyCode)`
- `Window:Destroy()`
- `Mori:RegisterTheme(name, paletteTable)` — đăng ký theme tuỳ chỉnh
- `Mori.Flags` — lưu trạng thái của mọi control có đặt `Flag`
