--[[
    Mori UI Library - Demo / Example Usage
    Thay URL dưới đây bằng raw URL nhánh bạn đang dùng nếu bạn đổi tên repo/branch.
]]

local Mori = loadstring(game:HttpGet("https://raw.githubusercontent.com/anymore-source-vietnam/my-project/main/Mori.lua"))()

local Window = Mori:CreateWindow({
    Title = "Mori",
    Subtitle = "Workspace",
    Theme = "Mori", -- "Mori" | "Slate" | "Sand" | "Paper"
    Size = UDim2.fromOffset(660, 450),
    Keybind = Enum.KeyCode.RightControl,
    MobileButton = true,
    MobileButtonText = "Mori",
    ConfirmClose = true,
    Footer = "Calm interface · v" .. Mori.Version,
})

-- ---------------------------------------------------------------------------
-- Tab 1: General
-- ---------------------------------------------------------------------------

local GeneralTab = Window:AddTab("General")

local IntroSection = GeneralTab:AddSection("Overview")
IntroSection:AddParagraph({
    Title = "Mori UI Library",
    Content = "Giao diện không viền, bo góc vừa phải, tông màu dịu mắt và nhiều khoảng thở. Tự động co giãn và chuyển thanh tab ngang trên màn hình điện thoại.",
})

local ControlsSection = GeneralTab:AddSection("Movement")

ControlsSection:AddToggle({
    Title = "Smooth camera",
    Description = "Làm mượt chuyển động góc nhìn khi di chuyển.",
    Default = true,
    Flag = "smooth_cam",
    Callback = function(enabled)
        Window:Notify({
            Title = "Smooth camera",
            Description = enabled and "Đã bật chế độ mượt." or "Đã tắt.",
            Duration = 2.2,
            Type = enabled and "success" or "info",
        })
    end,
})

ControlsSection:AddSlider({
    Title = "Walk speed",
    Description = "Chạm vào ô số bên phải để nhập giá trị chính xác.",
    Min = 16,
    Max = 120,
    Default = 16,
    Step = 1,
    Suffix = " ws",
    Flag = "walk_speed",
    Callback = function(value)
        local char = game:GetService("Players").LocalPlayer.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        if hum then
            hum.WalkSpeed = value
        end
    end,
})

ControlsSection:AddSlider({
    Title = "Camera sensitivity",
    Description = "Hỗ trợ bước thập phân và kéo mượt trên mobile.",
    Min = 0.2,
    Max = 3.0,
    Default = 1.0,
    Step = 0.1,
    Suffix = "x",
    Flag = "cam_sens",
    Callback = function(value)
        -- print("Sensitivity:", value)
    end,
})

ControlsSection:AddButton({
    Title = "Reset character",
    Description = "Đưa nhân vật quay lại điểm hồi sinh.",
    ButtonText = "Reset",
    Danger = true,
    Callback = function()
        Window:Confirm({
            Title = "Reset character",
            Description = "Bạn có muốn hồi sinh lại nhân vật ngay bây giờ?",
            ConfirmText = "Reset",
            CancelText = "Cancel",
            Danger = true,
            OnConfirm = function()
                local char = game:GetService("Players").LocalPlayer.Character
                local hum = char and char:FindFirstChildOfClass("Humanoid")
                if hum then
                    hum.Health = 0
                end
            end,
        })
    end,
})

-- ---------------------------------------------------------------------------
-- Tab 2: Components
-- ---------------------------------------------------------------------------

local CompTab = Window:AddTab("Components")

local SelectSection = CompTab:AddSection("Selection")

SelectSection:AddDropdown({
    Title = "Target priority",
    Description = "Dropdown mở rộng trực tiếp trong thẻ, không lỗi cuộn trên mobile.",
    Options = { "Nearest", "Lowest HP", "Highest HP", "Cursor", "Random" },
    Default = "Nearest",
    Flag = "target_priority",
    Callback = function(selected)
        Window:Notify({
            Title = "Priority updated",
            Description = "Selected: " .. tostring(selected),
            Duration = 2.0,
        })
    end,
})

SelectSection:AddDropdown({
    Title = "Visible layers",
    Description = "Chọn nhiều mục cùng lúc kèm thanh lọc nhanh.",
    Options = {
        "Players",
        "NPCs",
        "Items",
        "Chests",
        "Vehicles",
        "Waypoints",
        "Checkpoints",
        "Zones",
    },
    Default = { "Players", "Items" },
    Multi = true,
    Flag = "visible_layers",
    Callback = function(list)
        -- print("Layers:", table.concat(list, ", "))
    end,
})

local InputSection = CompTab:AddSection("Inputs & Color")

InputSection:AddInput({
    Title = "Preset name",
    Description = "Nhấn Enter hoặc rời ô để lưu tên cấu hình.",
    Placeholder = "Ví dụ: relaxed_default",
    Default = "",
    FinishOnly = true,
    Flag = "preset_name",
    Callback = function(text)
        if text ~= "" then
            Window:Notify({
                Title = "Preset saved",
                Description = "Name: " .. text,
                Type = "success",
                Duration = 2.5,
            })
        end
    end,
})

InputSection:AddColorPicker({
    Title = "Highlight tint",
    Description = "Bảng chọn màu HSV mở gọn ngay bên dưới.",
    Default = Color3.fromRGB(134, 168, 155),
    Flag = "highlight_tint",
    Callback = function(color)
        -- print("Picked color:", color)
    end,
})

InputSection:AddKeybind({
    Title = "Quick notify key",
    Description = "Nhấn Backspace để xoá, Esc để huỷ gán phím.",
    Default = Enum.KeyCode.F,
    Flag = "quick_key",
    Callback = function()
        Window:Notify({
            Title = "Shortcut triggered",
            Description = "Bạn vừa nhấn phím tắt nhanh.",
            Duration = 2.0,
        })
    end,
})

InputSection:AddDivider()
InputSection:AddLabel("Tất cả giá trị có Flag đều được lưu tự động trong Mori.Flags.")

-- ---------------------------------------------------------------------------
-- Tab 3: Appearance
-- ---------------------------------------------------------------------------

local StyleTab = Window:AddTab("Appearance")

local ThemeSection = StyleTab:AddSection("Theme")

ThemeSection:AddDropdown({
    Title = "Color palette",
    Description = "Đổi bảng màu dịu mắt theo thời gian thực.",
    Options = { "Mori", "Slate", "Sand", "Paper" },
    Default = "Mori",
    Callback = function(themeName)
        Window:SetTheme(themeName)
    end,
})

ThemeSection:AddKeybind({
    Title = "Toggle window key",
    Description = "Phím ẩn/hiện giao diện trên máy tính.",
    Default = Enum.KeyCode.RightControl,
    ChangedCallback = function(newKey)
        Window:SetToggleKey(newKey)
    end,
})

ThemeSection:AddButton({
    Title = "Preview notifications",
    Description = "Kiểm tra kiểu thông báo xếp chồng mượt mà.",
    ButtonText = "Show",
    Callback = function()
        Window:Notify({ Title = "Information", Description = "Thông báo nhẹ nhàng, tự đóng.", Type = "info", Duration = 3 })
        task.delay(0.25, function()
            Window:Notify({ Title = "Success", Description = "Đã áp dụng cấu hình.", Type = "success", Duration = 3.5 })
        end)
        task.delay(0.5, function()
            Window:Notify({ Title = "Warning", Description = "Lưu ý khi thay đổi thông số.", Type = "warning", Duration = 4 })
        end)
    end,
})

Window:Notify({
    Title = "Mori ready",
    Description = "Chạm giữ thanh tiêu đề hoặc nút nổi để kéo di chuyển.",
    Duration = 3.2,
    Type = "success",
})
