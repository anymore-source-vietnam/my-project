--[[
    Mori UI Library
    Calm, borderless, spacious Roblox UI library built for executors & mobile.

    Design principles:
      - Zero borders (no UIStroke anywhere; pure tonal elevation & spacing)
      - Balanced rounded corners (6px-12px; soft, not overly pill-shaped)
      - Restrained, eye-friendly matte palettes (no neon / harsh contrast)
      - Generous breathing room & comfortable touch targets
      - Full mobile support (touch drag, scroll-lock on sliders/pickers,
        responsive portrait/landscape layouts, draggable floating toggle pill)
      - Zero external asset dependencies (all glyphs drawn with UI primitives)
]]

local Mori = {
    Version = "1.0.0",
    Flags = {},
    Themes = {},
    _windows = {},
}

-- ---------------------------------------------------------------------------
-- Services & Executor Compatibility
-- ---------------------------------------------------------------------------

local cloneref = (type(cloneref) == "function") and cloneref or function(inst)
    return inst
end

local function GetService(name)
    return cloneref(game:GetService(name))
end

local TweenService = GetService("TweenService")
local UserInputService = GetService("UserInputService")
local Players = GetService("Players")
local CoreGui = GetService("CoreGui")

local LocalPlayer = Players.LocalPlayer

local function GetGuiParent()
    if type(gethui) == "function" then
        local ok, result = pcall(gethui)
        if ok and typeof(result) == "Instance" then
            return result
        end
    end

    if type(syn) == "table" and type(syn.protect_gui) == "function" then
        return CoreGui
    end

    local ok = pcall(function()
        local probe = Instance.new("Folder")
        probe.Name = "__mori_probe"
        probe.Parent = CoreGui
        probe:Destroy()
    end)
    if ok then
        return CoreGui
    end

    return LocalPlayer and LocalPlayer:WaitForChild("PlayerGui") or CoreGui
end

local function ProtectGui(gui)
    if type(syn) == "table" and type(syn.protect_gui) == "function" then
        pcall(syn.protect_gui, gui)
    end
end

local function GetEnv()
    if type(getgenv) == "function" then
        local ok, env = pcall(getgenv)
        if ok and type(env) == "table" then
            return env
        end
    end
    return _G
end

local function SafeCall(fn, ...)
    if type(fn) ~= "function" then
        return
    end
    local args = table.pack(...)
    task.spawn(function()
        local ok, err = pcall(fn, table.unpack(args, 1, args.n))
        if not ok then
            warn("[Mori] Callback error: " .. tostring(err))
        end
    end)
end

local function IsPointerInput(input)
    local t = input.UserInputType
    return t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch
end

local function IsMoveInput(input)
    local t = input.UserInputType
    return t == Enum.UserInputType.MouseMovement or t == Enum.UserInputType.Touch
end

local function IsTouchOnly()
    return UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
end

local function GetViewport()
    local cam = workspace.CurrentCamera
    if cam then
        return cam.ViewportSize
    end
    return Vector2.new(1280, 720)
end

-- ---------------------------------------------------------------------------
-- Color & Theme Palettes (Muted, Matte, Eye-Friendly)
-- ---------------------------------------------------------------------------

local function Hex(str)
    str = str:gsub("#", "")
    return Color3.fromRGB(
        tonumber(str:sub(1, 2), 16),
        tonumber(str:sub(3, 4), 16),
        tonumber(str:sub(5, 6), 16)
    )
end

Mori.Themes = {
    -- Default: Warm charcoal + dusty sage (calm, organic, zero glare)
    Mori = {
        WindowBg     = Hex("#1A1B1E"),
        SidebarBg    = Hex("#16171A"),
        HeaderBg     = Hex("#1A1B1E"),
        CardBg       = Hex("#222429"),
        CardHover    = Hex("#282B31"),
        CardActive   = Hex("#2F323A"),
        InputBg      = Hex("#181A1E"),
        PopupBg      = Hex("#25282F"),
        TabActive    = Hex("#24272D"),
        TabHover     = Hex("#1E2025"),
        Divider      = Hex("#272A30"),
        Text         = Hex("#E6E6E9"),
        TextSub      = Hex("#9A9DA6"),
        TextMuted    = Hex("#6D717B"),
        Accent       = Hex("#86A89B"),
        AccentHover  = Hex("#96B6AA"),
        AccentSoft   = Hex("#25312D"),
        AccentText   = Hex("#141917"),
        TrackOff     = Hex("#32353D"),
        Knob         = Hex("#EAEAEF"),
        Danger       = Hex("#C57B7B"),
        DangerSoft   = Hex("#322324"),
        Warning      = Hex("#C8A879"),
        Success      = Hex("#86A89B"),
        Overlay      = Hex("#0E0F11"),
        ShadowTint   = Hex("#0C0D10"),
    },

    -- Cool muted slate + mist blue
    Slate = {
        WindowBg     = Hex("#191C21"),
        SidebarBg    = Hex("#15181C"),
        HeaderBg     = Hex("#191C21"),
        CardBg       = Hex("#21252C"),
        CardHover    = Hex("#272C34"),
        CardActive   = Hex("#2E343E"),
        InputBg      = Hex("#171A1F"),
        PopupBg      = Hex("#242932"),
        TabActive    = Hex("#232831"),
        TabHover     = Hex("#1D2128"),
        Divider      = Hex("#262B34"),
        Text         = Hex("#E4E7EC"),
        TextSub      = Hex("#98A0AD"),
        TextMuted    = Hex("#6B7380"),
        Accent       = Hex("#829DB6"),
        AccentHover  = Hex("#92ABC2"),
        AccentSoft   = Hex("#232C36"),
        AccentText   = Hex("#12171D"),
        TrackOff     = Hex("#313742"),
        Knob         = Hex("#EBF0F5"),
        Danger       = Hex("#C57B84"),
        DangerSoft   = Hex("#322327"),
        Warning      = Hex("#C9AE7E"),
        Success      = Hex("#83AB9C"),
        Overlay      = Hex("#0D0F12"),
        ShadowTint   = Hex("#0A0C10"),
    },

    -- Warm stone espresso + soft clay
    Sand = {
        WindowBg     = Hex("#1C1A18"),
        SidebarBg    = Hex("#171514"),
        HeaderBg     = Hex("#1C1A18"),
        CardBg       = Hex("#25221F"),
        CardHover    = Hex("#2C2925"),
        CardActive   = Hex("#34302B"),
        InputBg      = Hex("#191716"),
        PopupBg      = Hex("#2A2623"),
        TabActive    = Hex("#282421"),
        TabHover     = Hex("#211E1B"),
        Divider      = Hex("#2B2723"),
        Text         = Hex("#ECE7E1"),
        TextSub      = Hex("#A69E95"),
        TextMuted    = Hex("#787068"),
        Accent       = Hex("#C1A589"),
        AccentHover  = Hex("#CEB59C"),
        AccentSoft   = Hex("#312A23"),
        AccentText   = Hex("#1B1612"),
        TrackOff     = Hex("#38332E"),
        Knob         = Hex("#F0ECE7"),
        Danger       = Hex("#C77E78"),
        DangerSoft   = Hex("#332321"),
        Warning      = Hex("#CCA970"),
        Success      = Hex("#92AD95"),
        Overlay      = Hex("#100E0D"),
        ShadowTint   = Hex("#0C0A09"),
    },

    -- Soft warm paper light theme (matte, gentle for daylight)
    Paper = {
        WindowBg     = Hex("#F2F0EC"),
        SidebarBg    = Hex("#E9E6E0"),
        HeaderBg     = Hex("#F2F0EC"),
        CardBg       = Hex("#FAF9F7"),
        CardHover    = Hex("#EFECE7"),
        CardActive   = Hex("#E6E2DC"),
        InputBg      = Hex("#E7E3DD"),
        PopupBg      = Hex("#FFFFFF"),
        TabActive    = Hex("#E0DCD5"),
        TabHover     = Hex("#E4E0D9"),
        Divider      = Hex("#E0DDD6"),
        Text         = Hex("#262523"),
        TextSub      = Hex("#68655E"),
        TextMuted    = Hex("#948F87"),
        Accent       = Hex("#5C8073"),
        AccentHover  = Hex("#4F7165"),
        AccentSoft   = Hex("#E0E8E4"),
        AccentText   = Hex("#F8FAF9"),
        TrackOff     = Hex("#CFCAC2"),
        Knob         = Hex("#FFFFFF"),
        Danger       = Hex("#B86262"),
        DangerSoft   = Hex("#F1E2E2"),
        Warning      = Hex("#B38E52"),
        Success      = Hex("#5C8073"),
        Overlay      = Hex("#1E1D1B"),
        ShadowTint   = Hex("#3A3732"),
    },
}

function Mori:RegisterTheme(name, palette)
    assert(type(name) == "string" and type(palette) == "table", "[Mori] RegisterTheme requires (string, table)")
    local base = {}
    for k, v in pairs(Mori.Themes.Mori) do
        base[k] = palette[k] or v
    end
    Mori.Themes[name] = base
    return base
end

-- ---------------------------------------------------------------------------
-- UI Primitive & Animation Helpers
-- ---------------------------------------------------------------------------

local function Tween(obj, props, duration, style, direction)
    if not obj or not obj.Parent then
        return nil
    end
    local info = TweenInfo.new(
        duration or 0.2,
        style or Enum.EasingStyle.Quint,
        direction or Enum.EasingDirection.Out
    )
    local tw = TweenService:Create(obj, info, props)
    tw:Play()
    return tw
end

local function Create(className, props, children)
    local inst = Instance.new(className)
    if props then
        for k, v in pairs(props) do
            if k ~= "Parent" then
                inst[k] = v
            end
        end
    end
    if children then
        for _, child in ipairs(children) do
            if child then
                child.Parent = inst
            end
        end
    end
    if props and props.Parent then
        inst.Parent = props.Parent
    end
    return inst
end

local function Corner(radius)
    return Create("UICorner", {
        CornerRadius = UDim.new(0, radius),
    })
end

local function Padding(top, right, bottom, left)
    return Create("UIPadding", {
        PaddingTop = UDim.new(0, top or 0),
        PaddingRight = UDim.new(0, right or top or 0),
        PaddingBottom = UDim.new(0, bottom or top or 0),
        PaddingLeft = UDim.new(0, left or right or top or 0),
    })
end

local function FormatNumber(n, step)
    step = step or 1
    local str = tostring(step)
    local dot = str:find("%.")
    if dot then
        local decimals = #str - dot
        return string.format("%." .. decimals .. "f", n)
    end
    return tostring(math.floor(n + 0.5))
end

local function RoundStep(value, min, max, step)
    step = (step and step > 0) and step or 1
    local clamped = math.clamp(value, min, max)
    local snapped = min + math.floor(((clamped - min) / step) + 0.5) * step
    -- Avoid floating-point tails like 0.30000000000000004
    local factor = 10000
    snapped = math.floor(snapped * factor + 0.5) / factor
    return math.clamp(snapped, min, max)
end

local function KeyCodeLabel(key)
    if typeof(key) ~= "EnumItem" then
        return "None"
    end
    local name = key.Name
    local short = {
        RightControl = "RCtrl",
        LeftControl = "LCtrl",
        RightShift = "RShift",
        LeftShift = "LShift",
        RightAlt = "RAlt",
        LeftAlt = "LAlt",
        Backspace = "Bksp",
        Return = "Enter",
        Escape = "Esc",
        Space = "Space",
        CapsLock = "Caps",
        PageUp = "PgUp",
        PageDown = "PgDn",
        Insert = "Ins",
        Delete = "Del",
    }
    return short[name] or name
end

-- Auto-size a ScrollingFrame's CanvasSize accurately from its UIListLayout
local function BindScrollCanvas(scroll, layout, padTop, padBottom)
    local function update()
        scroll.CanvasSize = UDim2.fromOffset(0, layout.AbsoluteContentSize.Y + (padTop or 0) + (padBottom or 0))
    end
    update()
    return layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(update)
end

local function BindHorizontalCanvas(scroll, layout, padLeft, padRight)
    local function update()
        scroll.CanvasSize = UDim2.fromOffset(layout.AbsoluteContentSize.X + (padLeft or 0) + (padRight or 0), 0)
    end
    update()
    return layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(update)
end

-- Pure-frame geometric glyphs (zero asset IDs, crisp on all DPI & executors)
local function MakeChevron(parent, colorFn)
    local holder = Create("Frame", {
        Name = "Chevron",
        Size = UDim2.fromOffset(12, 12),
        BackgroundTransparency = 1,
        Parent = parent,
    })
    local left = Create("Frame", {
        Size = UDim2.fromOffset(6, 1.5),
        Position = UDim2.new(0.5, -2, 0.5, 0),
        AnchorPoint = Vector2.new(0.5, 0.5),
        Rotation = 45,
        BorderSizePixel = 0,
        BackgroundColor3 = colorFn(),
        Parent = holder,
    }, { Corner(2) })
    local right = Create("Frame", {
        Size = UDim2.fromOffset(6, 1.5),
        Position = UDim2.new(0.5, 2, 0.5, 0),
        AnchorPoint = Vector2.new(0.5, 0.5),
        Rotation = -45,
        BorderSizePixel = 0,
        BackgroundColor3 = colorFn(),
        Parent = holder,
    }, { Corner(2) })
    return holder, { left, right }
end

local function MakeCloseGlyph(parent, color)
    local holder = Create("Frame", {
        Name = "CloseGlyph",
        Size = UDim2.fromOffset(12, 12),
        Position = UDim2.fromScale(0.5, 0.5),
        AnchorPoint = Vector2.new(0.5, 0.5),
        BackgroundTransparency = 1,
        Parent = parent,
    })
    local a = Create("Frame", {
        Size = UDim2.fromOffset(12, 1.5),
        Position = UDim2.fromScale(0.5, 0.5),
        AnchorPoint = Vector2.new(0.5, 0.5),
        Rotation = 45,
        BorderSizePixel = 0,
        BackgroundColor3 = color,
        Parent = holder,
    }, { Corner(2) })
    local b = Create("Frame", {
        Size = UDim2.fromOffset(12, 1.5),
        Position = UDim2.fromScale(0.5, 0.5),
        AnchorPoint = Vector2.new(0.5, 0.5),
        Rotation = -45,
        BorderSizePixel = 0,
        BackgroundColor3 = color,
        Parent = holder,
    }, { Corner(2) })
    return holder, { a, b }
end

local function MakeMinusGlyph(parent, color)
    local bar = Create("Frame", {
        Name = "MinusGlyph",
        Size = UDim2.fromOffset(11, 1.5),
        Position = UDim2.fromScale(0.5, 0.5),
        AnchorPoint = Vector2.new(0.5, 0.5),
        BorderSizePixel = 0,
        BackgroundColor3 = color,
        Parent = parent,
    }, { Corner(2) })
    return bar
end

local function MakeMenuGlyph(parent, color)
    local holder = Create("Frame", {
        Name = "MenuGlyph",
        Size = UDim2.fromOffset(14, 11),
        BackgroundTransparency = 1,
        Parent = parent,
    })
    local bars = {}
    for i = 0, 2 do
        local width = (i == 1) and 10 or 14
        local bar = Create("Frame", {
            Size = UDim2.fromOffset(width, 1.5),
            Position = UDim2.new(0, 0, 0, i * 4.5),
            BorderSizePixel = 0,
            BackgroundColor3 = color,
            Parent = holder,
        }, { Corner(2) })
        table.insert(bars, bar)
    end
    return holder, bars
end

local function MakeCheckGlyph(parent, color)
    local holder = Create("Frame", {
        Name = "CheckGlyph",
        Size = UDim2.fromOffset(10, 10),
        Position = UDim2.fromScale(0.5, 0.5),
        AnchorPoint = Vector2.new(0.5, 0.5),
        BackgroundTransparency = 1,
        Parent = parent,
    })
    local short = Create("Frame", {
        Size = UDim2.fromOffset(4, 1.5),
        Position = UDim2.new(0, 2, 0.5, 1),
        AnchorPoint = Vector2.new(0.5, 0.5),
        Rotation = 45,
        BorderSizePixel = 0,
        BackgroundColor3 = color,
        Parent = holder,
    }, { Corner(2) })
    local long = Create("Frame", {
        Size = UDim2.fromOffset(7.5, 1.5),
        Position = UDim2.new(0, 6, 0.5, -0.5),
        AnchorPoint = Vector2.new(0.5, 0.5),
        Rotation = -45,
        BorderSizePixel = 0,
        BackgroundColor3 = color,
        Parent = holder,
    }, { Corner(2) })
    return holder, { short, long }
end

-- ---------------------------------------------------------------------------
-- Window Constructor
-- ---------------------------------------------------------------------------

function Mori:CreateWindow(config)
    config = config or {}

    local title = config.Title or "Mori"
    local subtitle = config.Subtitle
    local themeName = config.Theme or "Mori"
    local initialTheme = (type(themeName) == "table" and themeName) or Mori.Themes[themeName] or Mori.Themes.Mori
    local requestedSize = config.Size or UDim2.fromOffset(660, 450)
    local toggleKey = (config.Keybind ~= nil) and config.Keybind or Enum.KeyCode.RightControl
    local showMobileButton = (config.MobileButton ~= false)
    local startMinimized = config.MinimizeOnStart == true
    local alwaysShowPill = (config.AlwaysShowPill == true) or IsTouchOnly()
    local buttonText = config.MobileButtonText or title

    -- Clean up previous Mori window on re-execute
    local env = GetEnv()
    if env.__MoriActiveWindow and type(env.__MoriActiveWindow.Destroy) == "function" then
        pcall(function()
            env.__MoriActiveWindow:Destroy()
        end)
    end
    local guiParent = GetGuiParent()
    local stale = guiParent:FindFirstChild("MoriUI_Root")
    if stale then
        pcall(function()
            stale:Destroy()
        end)
    end

    local Window = {
        Theme = {},
        _connections = {},
        _themeBindings = {},
        _tabs = {},
        _activeTab = nil,
        _destroyed = false,
        _visible = not startMinimized,
        _compact = false,
        _isTouch = IsTouchOnly(),
        _toggleKey = toggleKey,
        _activeScroll = nil,
        _modalOpen = false,
        _userMoved = false,
    }

    for k, v in pairs(initialTheme) do
        Window.Theme[k] = v
    end

    local function Track(conn)
        table.insert(Window._connections, conn)
        return conn
    end

    local function Bind(inst, prop, tokenOrFn, animate)
        local entry = {
            inst = inst,
            prop = prop,
            token = tokenOrFn,
        }
        table.insert(Window._themeBindings, entry)
        local val = (type(tokenOrFn) == "function") and tokenOrFn(Window.Theme) or Window.Theme[tokenOrFn]
        if val ~= nil then
            if animate then
                Tween(inst, { [prop] = val }, 0.24)
            else
                inst[prop] = val
            end
        end
        return inst
    end

    local function ApplyTheme(animate)
        local alive = {}
        for _, entry in ipairs(Window._themeBindings) do
            if entry.inst and entry.inst.Parent then
                local val = (type(entry.token) == "function") and entry.token(Window.Theme) or Window.Theme[entry.token]
                if val ~= nil then
                    if animate then
                        Tween(entry.inst, { [entry.prop] = val }, 0.22)
                    else
                        entry.inst[entry.prop] = val
                    end
                end
                table.insert(alive, entry)
            end
        end
        Window._themeBindings = alive
    end

    local function Color(token)
        return Window.Theme[token]
    end

    -- Helper for smooth hover/press surface feedback respecting live themes
    local function AttachCardState(frame, hitArea, baseToken, hoverToken, activeToken)
        local state = { hovered = false, pressed = false }
        local function currentColor()
            if state.pressed then
                return Color(activeToken or "CardActive")
            elseif state.hovered then
                return Color(hoverToken or "CardHover")
            end
            return Color(baseToken or "CardBg")
        end

        Bind(frame, "BackgroundColor3", function()
            return currentColor()
        end)

        if hitArea then
            Track(hitArea.MouseEnter:Connect(function()
                if not Window._isTouch then
                    state.hovered = true
                    Tween(frame, { BackgroundColor3 = currentColor() }, 0.16)
                end
            end))
            Track(hitArea.MouseLeave:Connect(function()
                state.hovered = false
                state.pressed = false
                Tween(frame, { BackgroundColor3 = currentColor() }, 0.18)
            end))
            Track(hitArea.InputBegan:Connect(function(input)
                if IsPointerInput(input) then
                    state.pressed = true
                    Tween(frame, { BackgroundColor3 = currentColor() }, 0.1)
                end
            end))
            Track(hitArea.InputEnded:Connect(function(input)
                if IsPointerInput(input) then
                    state.pressed = false
                    Tween(frame, { BackgroundColor3 = currentColor() }, 0.16)
                end
            end))
        end

        return state
    end

    -- -----------------------------------------------------------------------
    -- Root ScreenGui
    -- -----------------------------------------------------------------------

    local ScreenGui = Create("ScreenGui", {
        Name = "MoriUI_Root",
        ResetOnSpawn = false,
        ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
        IgnoreGuiInset = true,
        DisplayOrder = 100,
    })
    ProtectGui(ScreenGui)
    ScreenGui.Parent = guiParent
    Window.ScreenGui = ScreenGui

    -- -----------------------------------------------------------------------
    -- Main Window Container (Borderless, soft elevation shadow via layered frame)
    -- -----------------------------------------------------------------------

    local MainScale = Create("UIScale", {
        Scale = startMinimized and 0.94 or 1,
    })

    -- Wrapper holds shadow + window so scale animates together cleanly
    local WindowHolder = Create("Frame", {
        Name = "WindowHolder",
        Size = UDim2.fromOffset(requestedSize.X.Offset, requestedSize.Y.Offset),
        Position = UDim2.fromOffset(100, 80),
        BackgroundTransparency = 1,
        Visible = not startMinimized,
        Parent = ScreenGui,
    }, { MainScale })

    -- Soft diffused ambient shadow (no hard border, very gentle opacity)
    local ShadowOuter = Create("Frame", {
        Name = "AmbientShadow",
        Size = UDim2.new(1, 20, 1, 20),
        Position = UDim2.fromOffset(-10, -6),
        BorderSizePixel = 0,
        BackgroundTransparency = 0.86,
        ZIndex = 0,
        Parent = WindowHolder,
    }, { Corner(18) })
    Bind(ShadowOuter, "BackgroundColor3", "ShadowTint")

    local ShadowInner = Create("Frame", {
        Name = "SoftShadow",
        Size = UDim2.new(1, 8, 1, 10),
        Position = UDim2.fromOffset(-4, -2),
        BorderSizePixel = 0,
        BackgroundTransparency = 0.82,
        ZIndex = 0,
        Parent = WindowHolder,
    }, { Corner(14) })
    Bind(ShadowInner, "BackgroundColor3", "ShadowTint")

    -- Main rounded matte window surface (12px radius, strictly no border)
    local MainFrame = Create("Frame", {
        Name = "MainFrame",
        Size = UDim2.fromScale(1, 1),
        BorderSizePixel = 0,
        ClipsDescendants = true,
        ZIndex = 1,
        Parent = WindowHolder,
    }, { Corner(12) })
    Bind(MainFrame, "BackgroundColor3", "WindowBg")

    -- -----------------------------------------------------------------------
    -- Sidebar (Wide layout)
    -- -----------------------------------------------------------------------

    local Sidebar = Create("Frame", {
        Name = "Sidebar",
        Size = UDim2.new(0, 170, 1, 0),
        Position = UDim2.fromOffset(0, 0),
        BorderSizePixel = 0,
        ZIndex = 2,
        Parent = MainFrame,
    })
    Bind(Sidebar, "BackgroundColor3", "SidebarBg")

    -- Brand block at top of sidebar
    local BrandArea = Create("Frame", {
        Name = "Brand",
        Size = UDim2.new(1, 0, 0, 62),
        BackgroundTransparency = 1,
        ZIndex = 3,
        Parent = Sidebar,
    }, {
        Padding(16, 18, 8, 18),
    })

    local BrandTitle = Create("TextLabel", {
        Name = "Title",
        Size = UDim2.new(1, 0, 0, 20),
        BackgroundTransparency = 1,
        Font = Enum.Font.GothamBold,
        Text = title,
        TextSize = 15,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
        Parent = BrandArea,
    })
    Bind(BrandTitle, "TextColor3", "Text")

    local BrandSub = Create("TextLabel", {
        Name = "Subtitle",
        Size = UDim2.new(1, 0, 0, 16),
        Position = UDim2.fromOffset(0, 19),
        BackgroundTransparency = 1,
        Font = Enum.Font.Gotham,
        Text = subtitle or "",
        TextSize = 11,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
        Visible = (subtitle ~= nil and subtitle ~= ""),
        Parent = BrandArea,
    })
    Bind(BrandSub, "TextColor3", "TextMuted")

    -- Sidebar vertical tab scrolling list
    local SideTabScroll = Create("ScrollingFrame", {
        Name = "TabList",
        Size = UDim2.new(1, 0, 1, -104),
        Position = UDim2.fromOffset(0, 64),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ScrollBarThickness = 0,
        ScrollingDirection = Enum.ScrollingDirection.Y,
        ElasticBehavior = Enum.ElasticBehavior.WhenScrollable,
        CanvasSize = UDim2.fromOffset(0, 0),
        ZIndex = 3,
        Parent = Sidebar,
    }, {
        Padding(4, 12, 12, 12),
    })

    local SideTabLayout = Create("UIListLayout", {
        SortOrder = Enum.SortOrder.LayoutOrder,
        Padding = UDim.new(0, 4),
        Parent = SideTabScroll,
    })
    Track(BindScrollCanvas(SideTabScroll, SideTabLayout, 4, 12))

    -- Calm minimal footer note inside sidebar
    local SideFooter = Create("TextLabel", {
        Name = "Footer",
        Size = UDim2.new(1, -36, 0, 20),
        Position = UDim2.new(0, 18, 1, -30),
        BackgroundTransparency = 1,
        Font = Enum.Font.Gotham,
        Text = config.Footer or ("v" .. Mori.Version),
        TextSize = 11,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
        ZIndex = 3,
        Parent = Sidebar,
    })
    Bind(SideFooter, "TextColor3", "TextMuted")

    -- -----------------------------------------------------------------------
    -- Right Content Area + Header (Draggable with Mouse & Touch)
    -- -----------------------------------------------------------------------

    local BodyFrame = Create("Frame", {
        Name = "Body",
        Size = UDim2.new(1, -170, 1, 0),
        Position = UDim2.fromOffset(170, 0),
        BackgroundTransparency = 1,
        ZIndex = 2,
        Parent = MainFrame,
    })

    local Header = Create("Frame", {
        Name = "Header",
        Size = UDim2.new(1, 0, 0, 54),
        BackgroundTransparency = 1,
        Active = true,
        ZIndex = 4,
        Parent = BodyFrame,
    })

    -- Subtle drag region spanning top of sidebar too in wide mode
    local SidebarDrag = Create("Frame", {
        Name = "SidebarDrag",
        Size = UDim2.new(1, 0, 0, 58),
        BackgroundTransparency = 1,
        Active = true,
        ZIndex = 4,
        Parent = Sidebar,
    })

    local HeaderTitle = Create("TextLabel", {
        Name = "ActiveTabTitle",
        Size = UDim2.new(1, -110, 0, 22),
        Position = UDim2.new(0, 22, 0.5, 0),
        AnchorPoint = Vector2.new(0, 0.5),
        BackgroundTransparency = 1,
        Font = Enum.Font.GothamMedium,
        Text = title,
        TextSize = 15,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
        ZIndex = 5,
        Parent = Header,
    })
    Bind(HeaderTitle, "TextColor3", "Text")

    local HeaderSub = Create("TextLabel", {
        Name = "MobileSubtitle",
        Size = UDim2.new(1, -110, 0, 14),
        Position = UDim2.new(0, 18, 0.5, 9),
        AnchorPoint = Vector2.new(0, 0.5),
        BackgroundTransparency = 1,
        Font = Enum.Font.Gotham,
        Text = subtitle or "",
        TextSize = 11,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
        Visible = false,
        ZIndex = 5,
        Parent = Header,
    })
    Bind(HeaderSub, "TextColor3", "TextMuted")

    -- Window control buttons (Minimize & Close) — spacious hit targets for touch
    local ControlsHolder = Create("Frame", {
        Name = "WindowControls",
        Size = UDim2.fromOffset(72, 34),
        Position = UDim2.new(1, -14, 0.5, 0),
        AnchorPoint = Vector2.new(1, 0.5),
        BackgroundTransparency = 1,
        ZIndex = 5,
        Parent = Header,
    }, {
        Create("UIListLayout", {
            FillDirection = Enum.FillDirection.Horizontal,
            HorizontalAlignment = Enum.HorizontalAlignment.Right,
            VerticalAlignment = Enum.VerticalAlignment.Center,
            Padding = UDim.new(0, 6),
        }),
    })

    local MinBtn = Create("TextButton", {
        Name = "MinimizeBtn",
        Size = UDim2.fromOffset(32, 32),
        AutoButtonColor = false,
        Text = "",
        BorderSizePixel = 0,
        BackgroundTransparency = 1,
        ZIndex = 6,
        Parent = ControlsHolder,
    }, { Corner(7) })
    Bind(MinBtn, "BackgroundColor3", "CardHover")
    local minGlyph = MakeMinusGlyph(MinBtn, Color("TextSub"))
    Bind(minGlyph, "BackgroundColor3", "TextSub")

    local CloseBtn = Create("TextButton", {
        Name = "CloseBtn",
        Size = UDim2.fromOffset(32, 32),
        AutoButtonColor = false,
        Text = "",
        BorderSizePixel = 0,
        BackgroundTransparency = 1,
        ZIndex = 6,
        Parent = ControlsHolder,
    }, { Corner(7) })
    Bind(CloseBtn, "BackgroundColor3", "DangerSoft")
    local _, closeBars = MakeCloseGlyph(CloseBtn, Color("TextSub"))
    for _, bar in ipairs(closeBars) do
        Bind(bar, "BackgroundColor3", "TextSub")
    end

    Track(MinBtn.MouseEnter:Connect(function()
        if not Window._isTouch then
            Tween(MinBtn, { BackgroundTransparency = 0 }, 0.14)
        end
    end))
    Track(MinBtn.MouseLeave:Connect(function()
        Tween(MinBtn, { BackgroundTransparency = 1 }, 0.16)
    end))
    Track(CloseBtn.MouseEnter:Connect(function()
        if not Window._isTouch then
            Tween(CloseBtn, { BackgroundTransparency = 0 }, 0.14)
            for _, bar in ipairs(closeBars) do
                Tween(bar, { BackgroundColor3 = Color("Danger") }, 0.14)
            end
        end
    end))
    Track(CloseBtn.MouseLeave:Connect(function()
        Tween(CloseBtn, { BackgroundTransparency = 1 }, 0.16)
        for _, bar in ipairs(closeBars) do
            Tween(bar, { BackgroundColor3 = Color("TextSub") }, 0.16)
        end
    end))

    -- -----------------------------------------------------------------------
    -- Compact Top Tab Bar (Auto-shown on narrow portrait mobile screens!)
    -- -----------------------------------------------------------------------

    local CompactTabBar = Create("ScrollingFrame", {
        Name = "CompactTabBar",
        Size = UDim2.new(1, 0, 0, 42),
        Position = UDim2.fromOffset(0, 50),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ScrollBarThickness = 0,
        ScrollingDirection = Enum.ScrollingDirection.X,
        CanvasSize = UDim2.fromOffset(0, 0),
        Visible = false,
        ZIndex = 4,
        Parent = BodyFrame,
    }, {
        Padding(4, 14, 6, 14),
    })

    local CompactTabLayout = Create("UIListLayout", {
        FillDirection = Enum.FillDirection.Horizontal,
        VerticalAlignment = Enum.VerticalAlignment.Center,
        SortOrder = Enum.SortOrder.LayoutOrder,
        Padding = UDim.new(0, 6),
        Parent = CompactTabBar,
    })
    Track(BindHorizontalCanvas(CompactTabBar, CompactTabLayout, 14, 14))

    -- Page Container (hosts tab ScrollingFrames)
    local PageHolder = Create("Frame", {
        Name = "Pages",
        Size = UDim2.new(1, 0, 1, -54),
        Position = UDim2.fromOffset(0, 54),
        BackgroundTransparency = 1,
        ClipsDescendants = true,
        ZIndex = 3,
        Parent = BodyFrame,
    })

    -- -----------------------------------------------------------------------
    -- Modal Overlay (for Window:Confirm)
    -- -----------------------------------------------------------------------

    local ModalBackdrop = Create("TextButton", {
        Name = "ModalBackdrop",
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        AutoButtonColor = false,
        Text = "",
        BorderSizePixel = 0,
        Visible = false,
        ZIndex = 30,
        Parent = MainFrame,
    }, { Corner(12) })
    Bind(ModalBackdrop, "BackgroundColor3", "Overlay")

    local ModalCard = Create("Frame", {
        Name = "ModalCard",
        Size = UDim2.fromOffset(310, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        Position = UDim2.fromScale(0.5, 0.5),
        AnchorPoint = Vector2.new(0.5, 0.5),
        BorderSizePixel = 0,
        ZIndex = 31,
        Parent = ModalBackdrop,
    }, {
        Corner(10),
        Padding(20, 20, 18, 20),
        Create("UIListLayout", {
            SortOrder = Enum.SortOrder.LayoutOrder,
            Padding = UDim.new(0, 12),
        }),
    })
    Bind(ModalCard, "BackgroundColor3", "PopupBg")

    local ModalTitle = Create("TextLabel", {
        Size = UDim2.new(1, 0, 0, 20),
        BackgroundTransparency = 1,
        Font = Enum.Font.GothamMedium,
        TextSize = 15,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextWrapped = true,
        AutomaticSize = Enum.AutomaticSize.Y,
        LayoutOrder = 1,
        ZIndex = 32,
        Parent = ModalCard,
    })
    Bind(ModalTitle, "TextColor3", "Text")

    local ModalDesc = Create("TextLabel", {
        Size = UDim2.new(1, 0, 0, 16),
        BackgroundTransparency = 1,
        Font = Enum.Font.Gotham,
        TextSize = 13,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextWrapped = true,
        AutomaticSize = Enum.AutomaticSize.Y,
        LayoutOrder = 2,
        ZIndex = 32,
        Parent = ModalCard,
    })
    Bind(ModalDesc, "TextColor3", "TextSub")

    local ModalActions = Create("Frame", {
        Size = UDim2.new(1, 0, 0, 36),
        BackgroundTransparency = 1,
        LayoutOrder = 3,
        ZIndex = 32,
        Parent = ModalCard,
    }, {
        Create("UIListLayout", {
            FillDirection = Enum.FillDirection.Horizontal,
            HorizontalAlignment = Enum.HorizontalAlignment.Right,
            VerticalAlignment = Enum.VerticalAlignment.Center,
            Padding = UDim.new(0, 8),
        }),
    })

    local ModalCancelBtn = Create("TextButton", {
        Size = UDim2.fromOffset(88, 34),
        AutoButtonColor = false,
        Font = Enum.Font.GothamMedium,
        Text = "Cancel",
        TextSize = 12.5,
        BorderSizePixel = 0,
        ZIndex = 33,
        Parent = ModalActions,
    }, { Corner(6) })
    Bind(ModalCancelBtn, "BackgroundColor3", "CardHover")
    Bind(ModalCancelBtn, "TextColor3", "TextSub")

    local ModalConfirmBtn = Create("TextButton", {
        Size = UDim2.fromOffset(96, 34),
        AutoButtonColor = false,
        Font = Enum.Font.GothamMedium,
        Text = "Confirm",
        TextSize = 12.5,
        BorderSizePixel = 0,
        ZIndex = 33,
        Parent = ModalActions,
    }, { Corner(6) })
    Bind(ModalConfirmBtn, "BackgroundColor3", "Accent")
    Bind(ModalConfirmBtn, "TextColor3", "AccentText")

    local modalDanger = false
    Bind(ModalConfirmBtn, "BackgroundColor3", function()
        return modalDanger and Color("Danger") or Color("Accent")
    end)

    local modalOnConfirm = nil
    local function CloseModal()
        Window._modalOpen = false
        modalOnConfirm = nil
        Tween(ModalBackdrop, { BackgroundTransparency = 1 }, 0.16)
        task.delay(0.16, function()
            if not Window._modalOpen and ModalBackdrop.Parent then
                ModalBackdrop.Visible = false
            end
        end)
    end

    Track(ModalCancelBtn.MouseButton1Click:Connect(CloseModal))
    Track(ModalBackdrop.MouseButton1Click:Connect(CloseModal))
    Track(ModalConfirmBtn.MouseButton1Click:Connect(function()
        local cb = modalOnConfirm
        CloseModal()
        if cb then
            SafeCall(cb)
        end
    end))

    function Window:Confirm(opts)
        opts = opts or {}
        ModalTitle.Text = opts.Title or "Confirm"
        ModalDesc.Text = opts.Description or opts.Text or "Are you sure?"
        ModalCancelBtn.Text = opts.CancelText or "Cancel"
        ModalConfirmBtn.Text = opts.ConfirmText or "Confirm"
        modalOnConfirm = opts.OnConfirm or opts.Callback
        modalDanger = opts.Danger == true
        ModalConfirmBtn.BackgroundColor3 = modalDanger and Color("Danger") or Color("Accent")

        local w = math.clamp(MainFrame.AbsoluteSize.X - 44, 220, 320)
        ModalCard.Size = UDim2.fromOffset(w, 0)
        Window._modalOpen = true
        ModalBackdrop.Visible = true
        ModalBackdrop.BackgroundTransparency = 1
        Tween(ModalBackdrop, { BackgroundTransparency = 0.45 }, 0.18)
    end

    -- -----------------------------------------------------------------------
    -- Draggable Floating Pill Button (Essential for Mobile & Minimized state)
    -- -----------------------------------------------------------------------

    local PillBtn = Create("TextButton", {
        Name = "FloatingToggle",
        Size = UDim2.fromOffset(0, 38),
        AutomaticSize = Enum.AutomaticSize.X,
        Position = UDim2.new(0, 18, 0, 110),
        AutoButtonColor = false,
        Text = "",
        BorderSizePixel = 0,
        Visible = showMobileButton and (alwaysShowPill or startMinimized),
        ZIndex = 50,
        Parent = ScreenGui,
    }, {
        Corner(10),
        Padding(0, 14, 0, 12),
        Create("UIListLayout", {
            FillDirection = Enum.FillDirection.Horizontal,
            VerticalAlignment = Enum.VerticalAlignment.Center,
            Padding = UDim.new(0, 8),
        }),
    })
    Bind(PillBtn, "BackgroundColor3", "PopupBg")

    local pillShadow = Create("Frame", {
        Name = "PillShadow",
        Size = UDim2.new(1, 10, 1, 10),
        Position = UDim2.fromOffset(-5, -3),
        BorderSizePixel = 0,
        BackgroundTransparency = 0.85,
        ZIndex = 49,
        Parent = ScreenGui,
    }, { Corner(13) })
    Bind(pillShadow, "BackgroundColor3", "ShadowTint")
    pillShadow.Visible = PillBtn.Visible

    local _, pillBars = MakeMenuGlyph(PillBtn, Color("Accent"))
    for _, bar in ipairs(pillBars) do
        Bind(bar, "BackgroundColor3", "Accent")
    end

    local PillLabel = Create("TextLabel", {
        Size = UDim2.fromOffset(0, 18),
        AutomaticSize = Enum.AutomaticSize.X,
        BackgroundTransparency = 1,
        Font = Enum.Font.GothamMedium,
        Text = buttonText,
        TextSize = 12.5,
        Visible = (buttonText ~= ""),
        ZIndex = 51,
        Parent = PillBtn,
    })
    Bind(PillLabel, "TextColor3", "Text")

    local function SyncPillShadow()
        if not pillShadow.Parent or not PillBtn.Parent then
            return
        end
        pillShadow.Position = UDim2.fromOffset(PillBtn.AbsolutePosition.X - 5, PillBtn.AbsolutePosition.Y - 3)
        pillShadow.Size = UDim2.fromOffset(PillBtn.AbsoluteSize.X + 10, PillBtn.AbsoluteSize.Y + 10)
        pillShadow.Visible = PillBtn.Visible
    end
    Track(PillBtn:GetPropertyChangedSignal("AbsolutePosition"):Connect(SyncPillShadow))
    Track(PillBtn:GetPropertyChangedSignal("AbsoluteSize"):Connect(SyncPillShadow))
    Track(PillBtn:GetPropertyChangedSignal("Visible"):Connect(SyncPillShadow))

    -- -----------------------------------------------------------------------
    -- Notifications (Calm, borderless, auto-stacking, mobile-aware anchor)
    -- -----------------------------------------------------------------------

    local NotifContainer = Create("Frame", {
        Name = "Notifications",
        Size = UDim2.new(0, 290, 1, -36),
        Position = UDim2.new(1, -18, 1, -18),
        AnchorPoint = Vector2.new(1, 1),
        BackgroundTransparency = 1,
        ZIndex = 60,
        Parent = ScreenGui,
    }, {
        Create("UIListLayout", {
            SortOrder = Enum.SortOrder.LayoutOrder,
            VerticalAlignment = Enum.VerticalAlignment.Bottom,
            HorizontalAlignment = Enum.HorizontalAlignment.Right,
            Padding = UDim.new(0, 10),
        }),
    })

    local notifCount = 0
    function Window:Notify(opts)
        if Window._destroyed then
            return
        end
        opts = opts or {}
        notifCount += 1

        local duration = opts.Duration or 3.5
        local kind = string.lower(opts.Type or "info")
        local accentToken = "Accent"
        if kind == "danger" or kind == "error" then
            accentToken = "Danger"
        elseif kind == "warning" or kind == "warn" then
            accentToken = "Warning"
        elseif kind == "success" then
            accentToken = "Success"
        end

        local vp = GetViewport()
        local isNarrow = vp.X < 560
        local cardWidth = isNarrow and math.min(vp.X - 32, 340) or 286

        local outer = Create("Frame", {
            Name = "Toast_" .. notifCount,
            Size = UDim2.fromOffset(cardWidth, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            LayoutOrder = notifCount,
            ZIndex = 61,
            Parent = NotifContainer,
        })

        local card = Create("Frame", {
            Size = UDim2.new(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            Position = UDim2.fromOffset(isNarrow and 0 or 26, isNarrow and -18 or 0),
            BorderSizePixel = 0,
            ClipsDescendants = true,
            ZIndex = 62,
            Parent = outer,
        }, { Corner(10) })
        Bind(card, "BackgroundColor3", "PopupBg")

        -- Subtle vertical accent indicator on left
        local bar = Create("Frame", {
            Size = UDim2.new(0, 3, 1, -20),
            Position = UDim2.fromOffset(10, 10),
            BorderSizePixel = 0,
            ZIndex = 63,
            Parent = card,
        }, { Corner(3) })
        Bind(bar, "BackgroundColor3", accentToken)

        local content = Create("Frame", {
            Size = UDim2.new(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            ZIndex = 63,
            Parent = card,
        }, {
            Padding(12, 14, 14, 22),
            Create("UIListLayout", {
                SortOrder = Enum.SortOrder.LayoutOrder,
                Padding = UDim.new(0, 3),
            }),
        })

        local nTitle = Create("TextLabel", {
            Size = UDim2.new(1, 0, 0, 18),
            BackgroundTransparency = 1,
            Font = Enum.Font.GothamMedium,
            Text = opts.Title or "Notice",
            TextSize = 13,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextWrapped = true,
            AutomaticSize = Enum.AutomaticSize.Y,
            LayoutOrder = 1,
            ZIndex = 64,
            Parent = content,
        })
        Bind(nTitle, "TextColor3", "Text")

        if opts.Description or opts.Content then
            local nDesc = Create("TextLabel", {
                Size = UDim2.new(1, 0, 0, 16),
                BackgroundTransparency = 1,
                Font = Enum.Font.Gotham,
                Text = opts.Description or opts.Content,
                TextSize = 12,
                TextXAlignment = Enum.TextXAlignment.Left,
                TextWrapped = true,
                AutomaticSize = Enum.AutomaticSize.Y,
                LayoutOrder = 2,
                ZIndex = 64,
                Parent = content,
            })
            Bind(nDesc, "TextColor3", "TextSub")
        end

        -- Whisper-thin draining progress line along bottom edge
        local progress = Create("Frame", {
            Size = UDim2.new(1, 0, 0, 2),
            Position = UDim2.new(0, 0, 1, -2),
            BorderSizePixel = 0,
            BackgroundTransparency = 0.25,
            ZIndex = 64,
            Parent = card,
        })
        Bind(progress, "BackgroundColor3", accentToken)

        -- Allow tapping notification to dismiss immediately
        local dismissHit = Create("TextButton", {
            Size = UDim2.fromScale(1, 1),
            BackgroundTransparency = 1,
            Text = "",
            AutoButtonColor = false,
            ZIndex = 65,
            Parent = card,
        })

        -- Slide in smoothly
        Tween(card, { Position = UDim2.fromOffset(0, 0) }, 0.28, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
        Tween(progress, { Size = UDim2.new(0, 0, 0, 2) }, duration, Enum.EasingStyle.Linear)

        local dismissed = false
        local function dismiss()
            if dismissed or not outer.Parent then
                return
            end
            dismissed = true
            Tween(card, {
                Position = UDim2.fromOffset(isNarrow and 0 or 30, isNarrow and -18 or 0),
                BackgroundTransparency = 1,
            }, 0.2)
            Tween(bar, { BackgroundTransparency = 1 }, 0.18)
            Tween(progress, { BackgroundTransparency = 1 }, 0.16)
            Tween(nTitle, { TextTransparency = 1 }, 0.16)
            for _, child in ipairs(content:GetChildren()) do
                if child:IsA("TextLabel") then
                    Tween(child, { TextTransparency = 1 }, 0.16)
                end
            end
            task.delay(0.22, function()
                if outer and outer.Parent then
                    outer:Destroy()
                end
            end)
        end

        Track(dismissHit.MouseButton1Click:Connect(dismiss))
        task.delay(duration, dismiss)
    end

    -- -----------------------------------------------------------------------
    -- Responsive Layout & Safe Viewport Clamping
    -- -----------------------------------------------------------------------

    local function ClampPosition(pos, size, margin)
        local vp = GetViewport()
        margin = margin or 10
        local maxX = math.max(margin, vp.X - size.X - margin)
        local maxY = math.max(margin, vp.Y - size.Y - margin)
        return Vector2.new(
            math.clamp(pos.X, margin, maxX),
            math.clamp(pos.Y, margin, maxY)
        )
    end

    local function ApplyResponsiveLayout()
        if Window._destroyed then
            return
        end
        local vp = GetViewport()
        local compact = vp.X < 580
        Window._compact = compact

        -- Compute safe window dimensions with comfortable breathing margin
        local padX = compact and 24 or 36
        local padY = (vp.Y < 480) and 24 or 44
        local targetW = math.clamp(requestedSize.X.Offset, 280, math.max(280, vp.X - padX))
        local targetH = math.clamp(requestedSize.Y.Offset, 260, math.max(260, vp.Y - padY))

        WindowHolder.Size = UDim2.fromOffset(targetW, targetH)

        if not Window._userMoved then
            local cx = math.floor((vp.X - targetW) / 2)
            local cy = math.floor((vp.Y - targetH) / 2)
            local clamped = ClampPosition(Vector2.new(cx, cy), Vector2.new(targetW, targetH), 12)
            WindowHolder.Position = UDim2.fromOffset(clamped.X, clamped.Y)
        else
            local cur = Vector2.new(WindowHolder.Position.X.Offset, WindowHolder.Position.Y.Offset)
            local clamped = ClampPosition(cur, Vector2.new(targetW, targetH), 10)
            WindowHolder.Position = UDim2.fromOffset(clamped.X, clamped.Y)
        end

        -- Switch cleanly between Left Sidebar (wide) and Top Horizontal Tabs (portrait phone)
        Sidebar.Visible = not compact
        CompactTabBar.Visible = compact

        if compact then
            BodyFrame.Size = UDim2.fromScale(1, 1)
            BodyFrame.Position = UDim2.fromOffset(0, 0)
            Header.Size = UDim2.new(1, 0, 0, 50)
            HeaderTitle.Position = UDim2.new(0, 18, 0.5, (subtitle and subtitle ~= "") and -5 or 0)
            HeaderTitle.Text = title
            HeaderSub.Visible = (subtitle ~= nil and subtitle ~= "")
            CompactTabBar.Position = UDim2.fromOffset(0, 48)
            PageHolder.Size = UDim2.new(1, 0, 1, -92)
            PageHolder.Position = UDim2.fromOffset(0, 92)
        else
            local sideW = (targetW < 580) and 146 or 170
            Sidebar.Size = UDim2.new(0, sideW, 1, 0)
            BodyFrame.Size = UDim2.new(1, -sideW, 1, 0)
            BodyFrame.Position = UDim2.fromOffset(sideW, 0)
            Header.Size = UDim2.new(1, 0, 0, 54)
            HeaderTitle.Position = UDim2.new(0, 22, 0.5, 0)
            HeaderTitle.Text = Window._activeTab and Window._activeTab.Title or title
            HeaderSub.Visible = false
            PageHolder.Size = UDim2.new(1, 0, 1, -54)
            PageHolder.Position = UDim2.fromOffset(0, 54)
        end

        -- Reposition notifications cleanly on mobile vs desktop
        if vp.X < 560 then
            NotifContainer.Size = UDim2.new(1, -24, 0, 220)
            NotifContainer.Position = UDim2.new(0.5, 0, 0, 14)
            NotifContainer.AnchorPoint = Vector2.new(0.5, 0)
            local nl = NotifContainer:FindFirstChildOfClass("UIListLayout")
            if nl then
                nl.VerticalAlignment = Enum.VerticalAlignment.Top
                nl.HorizontalAlignment = Enum.HorizontalAlignment.Center
            end
        else
            NotifContainer.Size = UDim2.new(0, 290, 1, -36)
            NotifContainer.Position = UDim2.new(1, -18, 1, -18)
            NotifContainer.AnchorPoint = Vector2.new(1, 1)
            local nl = NotifContainer:FindFirstChildOfClass("UIListLayout")
            if nl then
                nl.VerticalAlignment = Enum.VerticalAlignment.Bottom
                nl.HorizontalAlignment = Enum.HorizontalAlignment.Right
            end
        end

        -- Keep floating pill clamped inside viewport
        local pillPos = Vector2.new(PillBtn.AbsolutePosition.X, PillBtn.AbsolutePosition.Y)
        local pillClamped = ClampPosition(pillPos, PillBtn.AbsoluteSize, 10)
        if PillBtn.Position.X.Scale == 0 and PillBtn.Position.Y.Scale == 0 then
            PillBtn.Position = UDim2.fromOffset(pillClamped.X, pillClamped.Y)
        end
    end

    ApplyResponsiveLayout()

    local function BindCamera()
        local cam = workspace.CurrentCamera
        if cam then
            Track(cam:GetPropertyChangedSignal("ViewportSize"):Connect(ApplyResponsiveLayout))
        end
    end
    BindCamera()
    Track(workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
        BindCamera()
        ApplyResponsiveLayout()
    end))

    -- -----------------------------------------------------------------------
    -- Smooth Dragging (Mouse & Touch) for Window + Floating Pill
    -- -----------------------------------------------------------------------

    local function MakeDraggable(handle, target, onTap)
        local dragging = false
        local dragInput = nil
        local startPointer = Vector2.zero
        local startPos = Vector2.zero
        local moved = false

        Track(handle.InputBegan:Connect(function(input)
            if not IsPointerInput(input) then
                return
            end
            dragging = true
            dragInput = input
            moved = false
            startPointer = Vector2.new(input.Position.X, input.Position.Y)
            startPos = Vector2.new(target.AbsolutePosition.X, target.AbsolutePosition.Y)
        end))

        Track(UserInputService.InputChanged:Connect(function(input)
            if not dragging or not IsMoveInput(input) then
                return
            end
            if input.UserInputType == Enum.UserInputType.Touch and input ~= dragInput then
                return
            end
            local cur = Vector2.new(input.Position.X, input.Position.Y)
            local delta = cur - startPointer
            if delta.Magnitude > 5 then
                moved = true
            end
            if moved then
                local clamped = ClampPosition(startPos + delta, target.AbsoluteSize, 8)
                target.Position = UDim2.fromOffset(clamped.X, clamped.Y)
                if target == WindowHolder then
                    Window._userMoved = true
                end
            end
        end))

        Track(UserInputService.InputEnded:Connect(function(input)
            if not dragging then
                return
            end
            if input == dragInput or (input.UserInputType == Enum.UserInputType.MouseButton1 and dragInput.UserInputType == Enum.UserInputType.MouseButton1) then
                dragging = false
                dragInput = nil
                if not moved and onTap then
                    onTap()
                end
            end
        end))
    end

    MakeDraggable(Header, WindowHolder)
    MakeDraggable(SidebarDrag, WindowHolder)
    MakeDraggable(PillBtn, PillBtn, function()
        Window:Toggle()
    end)

    -- -----------------------------------------------------------------------
    -- Visibility, Theme Switching, Cleanup
    -- -----------------------------------------------------------------------

    local visibilityToken = 0
    function Window:SetVisible(visible)
        if Window._destroyed then
            return
        end
        visible = visible and true or false
        if Window._visible == visible then
            return
        end
        Window._visible = visible
        visibilityToken += 1
        local myToken = visibilityToken

        if visible then
            WindowHolder.Visible = true
            MainScale.Scale = 0.94
            Tween(MainScale, { Scale = 1 }, 0.24, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
            if showMobileButton then
                PillBtn.Visible = alwaysShowPill
            end
        else
            Tween(MainScale, { Scale = 0.94 }, 0.16, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
            task.delay(0.16, function()
                if myToken == visibilityToken and not Window._visible and WindowHolder.Parent then
                    WindowHolder.Visible = false
                end
            end)
            if showMobileButton then
                PillBtn.Visible = true
            end
        end
    end

    function Window:Toggle()
        Window:SetVisible(not Window._visible)
    end

    function Window:SetTheme(theme)
        local palette = (type(theme) == "table" and theme) or Mori.Themes[theme]
        if not palette then
            warn("[Mori] Unknown theme: " .. tostring(theme))
            return
        end
        for k, v in pairs(Mori.Themes.Mori) do
            Window.Theme[k] = palette[k] or v
        end
        ApplyTheme(true)
    end

    function Window:SetToggleKey(keyCode)
        Window._toggleKey = keyCode
    end

    function Window:Destroy()
        if Window._destroyed then
            return
        end
        Window._destroyed = true
        for _, conn in ipairs(Window._connections) do
            pcall(function()
                conn:Disconnect()
            end)
        end
        Window._connections = {}
        Window._themeBindings = {}
        if ScreenGui and ScreenGui.Parent then
            ScreenGui:Destroy()
        end
        if env.__MoriActiveWindow == Window then
            env.__MoriActiveWindow = nil
        end
    end

    Track(MinBtn.MouseButton1Click:Connect(function()
        Window:SetVisible(false)
    end))

    Track(CloseBtn.MouseButton1Click:Connect(function()
        if config.ConfirmClose then
            Window:Confirm({
                Title = "Close " .. title,
                Description = "Close this interface window? You can re-execute the script to open it again.",
                ConfirmText = "Close",
                CancelText = "Keep open",
                Danger = true,
                OnConfirm = function()
                    Window:Destroy()
                end,
            })
        else
            Window:Destroy()
        end
    end))

    Track(UserInputService.InputBegan:Connect(function(input, processed)
        if processed or Window._destroyed then
            return
        end
        if Window._toggleKey and input.KeyCode == Window._toggleKey then
            Window:Toggle()
        end
    end))

    -- -----------------------------------------------------------------------
    -- Tab Builder
    -- -----------------------------------------------------------------------

    local function SelectTab(tab)
        if Window._activeTab == tab then
            return
        end
        Window._activeTab = tab
        Window._activeScroll = tab.Page

        if not Window._compact then
            HeaderTitle.Text = tab.Title
        end

        for _, t in ipairs(Window._tabs) do
            local isActive = (t == tab)
            t.Page.Visible = isActive
            if isActive then
                t.Page.Position = UDim2.fromOffset(0, 8)
                Tween(t.Page, { Position = UDim2.fromOffset(0, 0) }, 0.22, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
            end

            -- Sidebar button animation
            Tween(t.SideBtn, {
                BackgroundColor3 = isActive and Color("TabActive") or Color("SidebarBg"),
                BackgroundTransparency = isActive and 0 or 1,
            }, 0.18)
            Tween(t.SideLabel, {
                TextColor3 = isActive and Color("Text") or Color("TextMuted"),
            }, 0.18)
            Tween(t.SideIndicator, {
                Size = isActive and UDim2.fromOffset(3, 16) or UDim2.fromOffset(3, 0),
                BackgroundTransparency = isActive and 0 or 1,
            }, 0.2)

            -- Compact top tab animation
            Tween(t.TopBtn, {
                BackgroundColor3 = isActive and Color("AccentSoft") or Color("CardBg"),
                BackgroundTransparency = isActive and 0 or 0.4,
            }, 0.18)
            Tween(t.TopLabel, {
                TextColor3 = isActive and Color("Accent") or Color("TextSub"),
            }, 0.18)
        end
    end

    function Window:AddTab(tabConfig)
        if type(tabConfig) == "string" then
            tabConfig = { Title = tabConfig }
        end
        tabConfig = tabConfig or {}

        local tabTitle = tabConfig.Title or ("Tab " .. (#Window._tabs + 1))
        local order = #Window._tabs + 1

        -- Wide Sidebar Tab Button
        local sideBtn = Create("TextButton", {
            Name = "Tab_" .. tabTitle,
            Size = UDim2.new(1, 0, 0, 36),
            AutoButtonColor = false,
            Text = "",
            BorderSizePixel = 0,
            BackgroundTransparency = 1,
            LayoutOrder = order,
            ZIndex = 4,
            Parent = SideTabScroll,
        }, { Corner(7) })

        local sideIndicator = Create("Frame", {
            Name = "Indicator",
            Size = UDim2.fromOffset(3, 0),
            Position = UDim2.new(0, 6, 0.5, 0),
            AnchorPoint = Vector2.new(0, 0.5),
            BorderSizePixel = 0,
            BackgroundTransparency = 1,
            ZIndex = 5,
            Parent = sideBtn,
        }, { Corner(3) })
        Bind(sideIndicator, "BackgroundColor3", "Accent")

        local sideLabel = Create("TextLabel", {
            Size = UDim2.new(1, -24, 1, 0),
            Position = UDim2.fromOffset(16, 0),
            BackgroundTransparency = 1,
            Font = Enum.Font.GothamMedium,
            Text = tabTitle,
            TextSize = 13,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd,
            ZIndex = 5,
            Parent = sideBtn,
        })

        -- Compact Horizontal Tab Chip (mobile portrait)
        local topBtn = Create("TextButton", {
            Name = "TopTab_" .. tabTitle,
            Size = UDim2.fromOffset(0, 32),
            AutomaticSize = Enum.AutomaticSize.X,
            AutoButtonColor = false,
            Text = "",
            BorderSizePixel = 0,
            BackgroundTransparency = 0.4,
            LayoutOrder = order,
            ZIndex = 5,
            Parent = CompactTabBar,
        }, {
            Corner(7),
            Padding(0, 14, 0, 14),
        })

        local topLabel = Create("TextLabel", {
            Size = UDim2.fromOffset(0, 32),
            AutomaticSize = Enum.AutomaticSize.X,
            BackgroundTransparency = 1,
            Font = Enum.Font.GothamMedium,
            Text = tabTitle,
            TextSize = 12.5,
            ZIndex = 6,
            Parent = topBtn,
        })

        -- Tab Content Scrolling Page (generous breathing room)
        local page = Create("ScrollingFrame", {
            Name = "Page_" .. tabTitle,
            Size = UDim2.fromScale(1, 1),
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            ScrollBarThickness = Window._isTouch and 2 or 3,
            ScrollBarImageTransparency = 0.55,
            ScrollingDirection = Enum.ScrollingDirection.Y,
            ElasticBehavior = Enum.ElasticBehavior.WhenScrollable,
            CanvasSize = UDim2.fromOffset(0, 0),
            Visible = false,
            ZIndex = 4,
            Parent = PageHolder,
        })
        Bind(page, "ScrollBarImageColor3", "TextMuted")

        local pagePad = Padding(6, 20, 22, 20)
        pagePad.Parent = page

        local pageLayout = Create("UIListLayout", {
            SortOrder = Enum.SortOrder.LayoutOrder,
            Padding = UDim.new(0, 18),
            Parent = page,
        })
        Track(BindScrollCanvas(page, pageLayout, 6, 22))

        local Tab = {
            Title = tabTitle,
            SideBtn = sideBtn,
            SideLabel = sideLabel,
            SideIndicator = sideIndicator,
            TopBtn = topBtn,
            TopLabel = topLabel,
            Page = page,
            _sections = {},
            _defaultSection = nil,
        }

        -- Live theme bindings reflecting active/inactive state cleanly
        Bind(sideBtn, "BackgroundColor3", function()
            return (Window._activeTab == Tab) and Color("TabActive") or Color("TabHover")
        end)
        Bind(sideLabel, "TextColor3", function()
            return (Window._activeTab == Tab) and Color("Text") or Color("TextMuted")
        end)
        Bind(topBtn, "BackgroundColor3", function()
            return (Window._activeTab == Tab) and Color("AccentSoft") or Color("CardBg")
        end)
        Bind(topLabel, "TextColor3", function()
            return (Window._activeTab == Tab) and Color("Accent") or Color("TextSub")
        end)

        Track(sideBtn.MouseEnter:Connect(function()
            if not Window._isTouch and Window._activeTab ~= Tab then
                Tween(sideBtn, { BackgroundColor3 = Color("TabHover"), BackgroundTransparency = 0 }, 0.14)
                Tween(sideLabel, { TextColor3 = Color("TextSub") }, 0.14)
            end
        end))
        Track(sideBtn.MouseLeave:Connect(function()
            if Window._activeTab ~= Tab then
                Tween(sideBtn, { BackgroundTransparency = 1 }, 0.16)
                Tween(sideLabel, { TextColor3 = Color("TextMuted") }, 0.16)
            end
        end))
        Track(sideBtn.MouseButton1Click:Connect(function()
            SelectTab(Tab)
        end))
        Track(topBtn.MouseButton1Click:Connect(function()
            SelectTab(Tab)
        end))

        table.insert(Window._tabs, Tab)

        -- -------------------------------------------------------------------
        -- Section Builder (Borderless grouped list with quiet header)
        -- -------------------------------------------------------------------

        function Tab:AddSection(secConfig)
            if type(secConfig) == "string" then
                secConfig = { Title = secConfig }
            end
            secConfig = secConfig or {}
            local secTitle = secConfig.Title

            local secFrame = Create("Frame", {
                Name = "Section_" .. (secTitle or "Group"),
                Size = UDim2.new(1, 0, 0, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                BackgroundTransparency = 1,
                LayoutOrder = #Tab._sections + 1,
                ZIndex = 4,
                Parent = page,
            }, {
                Create("UIListLayout", {
                    SortOrder = Enum.SortOrder.LayoutOrder,
                    Padding = UDim.new(0, 8),
                }),
            })

            if secTitle and secTitle ~= "" then
                local headerLbl = Create("TextLabel", {
                    Name = "SectionHeader",
                    Size = UDim2.new(1, -4, 0, 18),
                    BackgroundTransparency = 1,
                    Font = Enum.Font.GothamMedium,
                    Text = secTitle,
                    TextSize = 12,
                    TextXAlignment = Enum.TextXAlignment.Left,
                    LayoutOrder = 0,
                    ZIndex = 5,
                    Parent = secFrame,
                })
                Bind(headerLbl, "TextColor3", "TextMuted")
            end

            local Section = {
                Frame = secFrame,
                _count = 0,
            }

            local function NextOrder()
                Section._count += 1
                return Section._count
            end

            -- Helper: build a clean, spacious, borderless control row card
            local function MakeRowCard(opts, rightReserveWidth, clickable)
                local rowH = Window._isTouch and 48 or 44
                local card = Create("Frame", {
                    Name = "Row_" .. (opts.Title or "Item"),
                    Size = UDim2.new(1, 0, 0, 0),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    BorderSizePixel = 0,
                    LayoutOrder = NextOrder(),
                    ZIndex = 5,
                    Parent = secFrame,
                }, {
                    Corner(8),
                    Create("UISizeConstraint", {
                        MinSize = Vector2.new(0, rowH),
                    }),
                })

                local inner = Create("Frame", {
                    Name = "Inner",
                    Size = UDim2.new(1, 0, 0, 0),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    BackgroundTransparency = 1,
                    ZIndex = 6,
                    Parent = card,
                }, {
                    Padding(11, 14, 11, 14),
                    Create("UISizeConstraint", {
                        MinSize = Vector2.new(0, rowH),
                    }),
                })

                local textCol = Create("Frame", {
                    Name = "TextColumn",
                    Size = UDim2.new(1, -(rightReserveWidth or 0), 0, 0),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    BackgroundTransparency = 1,
                    ZIndex = 6,
                    Parent = inner,
                }, {
                    Create("UISizeConstraint", {
                        MinSize = Vector2.new(0, rowH - 22),
                    }),
                    Create("UIListLayout", {
                        SortOrder = Enum.SortOrder.LayoutOrder,
                        VerticalAlignment = Enum.VerticalAlignment.Center,
                        Padding = UDim.new(0, 2),
                    }),
                })

                local titleLbl = Create("TextLabel", {
                    Name = "Title",
                    Size = UDim2.new(1, 0, 0, 17),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    BackgroundTransparency = 1,
                    Font = Enum.Font.GothamMedium,
                    Text = opts.Title or "",
                    TextSize = 13,
                    TextXAlignment = Enum.TextXAlignment.Left,
                    TextWrapped = true,
                    LayoutOrder = 1,
                    ZIndex = 7,
                    Parent = textCol,
                })
                Bind(titleLbl, "TextColor3", "Text")

                local descLbl = nil
                if opts.Description and opts.Description ~= "" then
                    descLbl = Create("TextLabel", {
                        Name = "Description",
                        Size = UDim2.new(1, 0, 0, 14),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        BackgroundTransparency = 1,
                        Font = Enum.Font.Gotham,
                        Text = opts.Description,
                        TextSize = 11.5,
                        TextXAlignment = Enum.TextXAlignment.Left,
                        TextWrapped = true,
                        LayoutOrder = 2,
                        ZIndex = 7,
                        Parent = textCol,
                    })
                    Bind(descLbl, "TextColor3", "TextSub")
                end

                local hit = nil
                if clickable then
                    hit = Create("TextButton", {
                        Name = "HitArea",
                        Size = UDim2.fromScale(1, 1),
                        BackgroundTransparency = 1,
                        AutoButtonColor = false,
                        Text = "",
                        ZIndex = 8,
                        Parent = card,
                    })
                end

                AttachCardState(card, hit, "CardBg", "CardHover", "CardActive")
                return card, inner, textCol, titleLbl, descLbl, hit
            end

            -- ---------------------------------------------------------------
            -- Control: Label
            -- ---------------------------------------------------------------
            function Section:AddLabel(text)
                local lbl = Create("TextLabel", {
                    Name = "Label",
                    Size = UDim2.new(1, -4, 0, 16),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    BackgroundTransparency = 1,
                    Font = Enum.Font.Gotham,
                    Text = tostring(text or ""),
                    TextSize = 12,
                    TextXAlignment = Enum.TextXAlignment.Left,
                    TextWrapped = true,
                    LayoutOrder = NextOrder(),
                    ZIndex = 5,
                    Parent = secFrame,
                })
                Bind(lbl, "TextColor3", "TextMuted")
                return {
                    Set = function(_, newText)
                        lbl.Text = tostring(newText or "")
                    end,
                }
            end

            -- ---------------------------------------------------------------
            -- Control: Divider (Whisper-soft horizontal spacing line)
            -- ---------------------------------------------------------------
            function Section:AddDivider()
                local wrap = Create("Frame", {
                    Name = "Divider",
                    Size = UDim2.new(1, 0, 0, 10),
                    BackgroundTransparency = 1,
                    LayoutOrder = NextOrder(),
                    ZIndex = 5,
                    Parent = secFrame,
                })
                local line = Create("Frame", {
                    Size = UDim2.new(1, 0, 0, 1),
                    Position = UDim2.fromScale(0, 0.5),
                    AnchorPoint = Vector2.new(0, 0.5),
                    BorderSizePixel = 0,
                    BackgroundTransparency = 0.25,
                    ZIndex = 5,
                    Parent = wrap,
                })
                Bind(line, "BackgroundColor3", "Divider")
                return wrap
            end

            -- ---------------------------------------------------------------
            -- Control: Paragraph
            -- ---------------------------------------------------------------
            function Section:AddParagraph(opts)
                opts = opts or {}
                local card = Create("Frame", {
                    Name = "Paragraph",
                    Size = UDim2.new(1, 0, 0, 0),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    BorderSizePixel = 0,
                    LayoutOrder = NextOrder(),
                    ZIndex = 5,
                    Parent = secFrame,
                }, {
                    Corner(8),
                    Padding(13, 15, 13, 15),
                    Create("UIListLayout", {
                        SortOrder = Enum.SortOrder.LayoutOrder,
                        Padding = UDim.new(0, 4),
                    }),
                })
                Bind(card, "BackgroundColor3", "CardBg")

                local pTitle
                if opts.Title and opts.Title ~= "" then
                    pTitle = Create("TextLabel", {
                        Size = UDim2.new(1, 0, 0, 17),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        BackgroundTransparency = 1,
                        Font = Enum.Font.GothamMedium,
                        Text = opts.Title,
                        TextSize = 13,
                        TextXAlignment = Enum.TextXAlignment.Left,
                        TextWrapped = true,
                        LayoutOrder = 1,
                        ZIndex = 6,
                        Parent = card,
                    })
                    Bind(pTitle, "TextColor3", "Text")
                end

                local pBody = Create("TextLabel", {
                    Size = UDim2.new(1, 0, 0, 16),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    BackgroundTransparency = 1,
                    Font = Enum.Font.Gotham,
                    Text = opts.Content or opts.Text or "",
                    TextSize = 12,
                    TextXAlignment = Enum.TextXAlignment.Left,
                    TextWrapped = true,
                    LineHeight = 1.25,
                    LayoutOrder = 2,
                    ZIndex = 6,
                    Parent = card,
                })
                Bind(pBody, "TextColor3", "TextSub")

                return {
                    Set = function(_, newTitle, newBody)
                        if pTitle and newTitle ~= nil then
                            pTitle.Text = tostring(newTitle)
                        end
                        if newBody ~= nil then
                            pBody.Text = tostring(newBody)
                        end
                    end,
                }
            end

            -- ---------------------------------------------------------------
            -- Control: Button
            -- ---------------------------------------------------------------
            function Section:AddButton(opts)
                opts = opts or {}
                local btnLabel = opts.ButtonText
                local reserve = (btnLabel and btnLabel ~= "") and 86 or 32
                local _, inner, _, titleLbl, _, hit = MakeRowCard(opts, reserve, true)

                if btnLabel and btnLabel ~= "" then
                    local chip = Create("Frame", {
                        Size = UDim2.fromOffset(0, 26),
                        AutomaticSize = Enum.AutomaticSize.X,
                        Position = UDim2.fromScale(1, 0.5),
                        AnchorPoint = Vector2.new(1, 0.5),
                        BorderSizePixel = 0,
                        ZIndex = 7,
                        Parent = inner,
                    }, {
                        Corner(6),
                        Padding(0, 11, 0, 11),
                    })
                    Bind(chip, "BackgroundColor3", function()
                        return opts.Danger and Color("DangerSoft") or Color("AccentSoft")
                    end)
                    local chipLbl = Create("TextLabel", {
                        Size = UDim2.fromOffset(0, 26),
                        AutomaticSize = Enum.AutomaticSize.X,
                        BackgroundTransparency = 1,
                        Font = Enum.Font.GothamMedium,
                        Text = btnLabel,
                        TextSize = 11.5,
                        ZIndex = 8,
                        Parent = chip,
                    })
                    Bind(chipLbl, "TextColor3", function()
                        return opts.Danger and Color("Danger") or Color("Accent")
                    end)
                else
                    -- Quiet right-facing chevron glyph
                    local chev, chevBars = MakeChevron(inner, function()
                        return Color("TextMuted")
                    end)
                    chev.Position = UDim2.fromScale(1, 0.5)
                    chev.AnchorPoint = Vector2.new(1, 0.5)
                    chev.Rotation = -90
                    chev.ZIndex = 7
                    for _, b in ipairs(chevBars) do
                        Bind(b, "BackgroundColor3", "TextMuted")
                    end
                end

                if opts.Danger then
                    Bind(titleLbl, "TextColor3", "Danger")
                end

                Track(hit.MouseButton1Click:Connect(function()
                    SafeCall(opts.Callback)
                end))

                return {
                    Click = function()
                        SafeCall(opts.Callback)
                    end,
                }
            end

            -- ---------------------------------------------------------------
            -- Control: Toggle (Smooth matte switch, touch friendly)
            -- ---------------------------------------------------------------
            function Section:AddToggle(opts)
                opts = opts or {}
                local state = opts.Default == true
                local flag = opts.Flag
                if flag then
                    Mori.Flags[flag] = state
                end

                local _, inner, _, _, _, hit = MakeRowCard(opts, 56, true)

                local track = Create("Frame", {
                    Name = "SwitchTrack",
                    Size = UDim2.fromOffset(40, 22),
                    Position = UDim2.fromScale(1, 0.5),
                    AnchorPoint = Vector2.new(1, 0.5),
                    BorderSizePixel = 0,
                    ZIndex = 7,
                    Parent = inner,
                }, { Corner(11) })

                local knob = Create("Frame", {
                    Name = "Knob",
                    Size = UDim2.fromOffset(16, 16),
                    Position = state and UDim2.new(1, -3, 0.5, 0) or UDim2.new(0, 3, 0.5, 0),
                    AnchorPoint = state and Vector2.new(1, 0.5) or Vector2.new(0, 0.5),
                    BorderSizePixel = 0,
                    ZIndex = 8,
                    Parent = track,
                }, { Corner(8) })
                Bind(knob, "BackgroundColor3", function()
                    return state and Color("AccentText") or Color("Knob")
                end)
                Bind(track, "BackgroundColor3", function()
                    return state and Color("Accent") or Color("TrackOff")
                end)

                local function Apply(newVal, silent)
                    state = newVal and true or false
                    if flag then
                        Mori.Flags[flag] = state
                    end
                    Tween(track, {
                        BackgroundColor3 = state and Color("Accent") or Color("TrackOff"),
                    }, 0.18)
                    Tween(knob, {
                        Position = state and UDim2.new(1, -3, 0.5, 0) or UDim2.new(0, 3, 0.5, 0),
                        AnchorPoint = state and Vector2.new(1, 0.5) or Vector2.new(0, 0.5),
                        BackgroundColor3 = state and Color("AccentText") or Color("Knob"),
                    }, 0.2, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)

                    if not silent then
                        SafeCall(opts.Callback, state)
                    end
                end

                Track(hit.MouseButton1Click:Connect(function()
                    Apply(not state, false)
                end))

                return {
                    Set = function(_, val, silent)
                        Apply(val, silent)
                    end,
                    Get = function()
                        return state
                    end,
                }
            end

            -- ---------------------------------------------------------------
            -- Control: Slider (Touch drag scroll-lock + editable numeric box!)
            -- ---------------------------------------------------------------
            function Section:AddSlider(opts)
                opts = opts or {}
                local minVal = opts.Min or 0
                local maxVal = opts.Max or 100
                local step = opts.Step or opts.Increment or 1
                local suffix = opts.Suffix or ""
                local value = RoundStep(opts.Default or minVal, minVal, maxVal, step)
                local flag = opts.Flag
                if flag then
                    Mori.Flags[flag] = value
                end

                local card = Create("Frame", {
                    Name = "Slider_" .. (opts.Title or "Item"),
                    Size = UDim2.new(1, 0, 0, 0),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    BorderSizePixel = 0,
                    LayoutOrder = NextOrder(),
                    ZIndex = 5,
                    Parent = secFrame,
                }, {
                    Corner(8),
                    Padding(11, 14, 13, 14),
                    Create("UIListLayout", {
                        SortOrder = Enum.SortOrder.LayoutOrder,
                        Padding = UDim.new(0, 9),
                    }),
                })
                AttachCardState(card, card, "CardBg", "CardHover", "CardBg")

                local topRow = Create("Frame", {
                    Size = UDim2.new(1, 0, 0, 0),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    BackgroundTransparency = 1,
                    LayoutOrder = 1,
                    ZIndex = 6,
                    Parent = card,
                })

                local textCol = Create("Frame", {
                    Size = UDim2.new(1, -78, 0, 0),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    BackgroundTransparency = 1,
                    ZIndex = 6,
                    Parent = topRow,
                }, {
                    Create("UIListLayout", {
                        SortOrder = Enum.SortOrder.LayoutOrder,
                        Padding = UDim.new(0, 2),
                    }),
                })

                local titleLbl = Create("TextLabel", {
                    Size = UDim2.new(1, 0, 0, 17),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    BackgroundTransparency = 1,
                    Font = Enum.Font.GothamMedium,
                    Text = opts.Title or "Slider",
                    TextSize = 13,
                    TextXAlignment = Enum.TextXAlignment.Left,
                    TextWrapped = true,
                    LayoutOrder = 1,
                    ZIndex = 7,
                    Parent = textCol,
                })
                Bind(titleLbl, "TextColor3", "Text")

                if opts.Description and opts.Description ~= "" then
                    local descLbl = Create("TextLabel", {
                        Size = UDim2.new(1, 0, 0, 14),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        BackgroundTransparency = 1,
                        Font = Enum.Font.Gotham,
                        Text = opts.Description,
                        TextSize = 11.5,
                        TextXAlignment = Enum.TextXAlignment.Left,
                        TextWrapped = true,
                        LayoutOrder = 2,
                        ZIndex = 7,
                        Parent = textCol,
                    })
                    Bind(descLbl, "TextColor3", "TextSub")
                end

                -- Tap/click value box to enter an exact number cleanly
                local valBox = Create("TextBox", {
                    Size = UDim2.fromOffset(66, 24),
                    Position = UDim2.new(1, 0, 0, -2),
                    AnchorPoint = Vector2.new(1, 0),
                    BorderSizePixel = 0,
                    ClearTextOnFocus = false,
                    Font = Enum.Font.GothamMedium,
                    Text = FormatNumber(value, step) .. suffix,
                    TextSize = 11.5,
                    TextXAlignment = Enum.TextXAlignment.Center,
                    ZIndex = 7,
                    Parent = topRow,
                }, { Corner(6) })
                Bind(valBox, "BackgroundColor3", "InputBg")
                Bind(valBox, "TextColor3", "Accent")

                -- Track hit zone (generous vertical height for thumbs on mobile!)
                local hitZone = Create("Frame", {
                    Name = "SliderTrackHit",
                    Size = UDim2.new(1, 0, 0, Window._isTouch and 24 or 18),
                    BackgroundTransparency = 1,
                    Active = true,
                    LayoutOrder = 2,
                    ZIndex = 7,
                    Parent = card,
                })

                local rail = Create("Frame", {
                    Name = "Rail",
                    Size = UDim2.new(1, 0, 0, 5),
                    Position = UDim2.fromScale(0, 0.5),
                    AnchorPoint = Vector2.new(0, 0.5),
                    BorderSizePixel = 0,
                    ZIndex = 7,
                    Parent = hitZone,
                }, { Corner(3) })
                Bind(rail, "BackgroundColor3", "TrackOff")

                local rel = (maxVal > minVal) and ((value - minVal) / (maxVal - minVal)) or 0
                local fill = Create("Frame", {
                    Name = "Fill",
                    Size = UDim2.new(rel, 0, 1, 0),
                    BorderSizePixel = 0,
                    ZIndex = 8,
                    Parent = rail,
                }, { Corner(3) })
                Bind(fill, "BackgroundColor3", "Accent")

                local thumb = Create("Frame", {
                    Name = "Thumb",
                    Size = UDim2.fromOffset(14, 14),
                    Position = UDim2.new(rel, 0, 0.5, 0),
                    AnchorPoint = Vector2.new(0.5, 0.5),
                    BorderSizePixel = 0,
                    ZIndex = 9,
                    Parent = rail,
                }, { Corner(7) })
                Bind(thumb, "BackgroundColor3", "Knob")

                local function ApplyValue(newVal, silent, instant)
                    local rounded = RoundStep(newVal, minVal, maxVal, step)
                    value = rounded
                    if flag then
                        Mori.Flags[flag] = value
                    end
                    valBox.Text = FormatNumber(value, step) .. suffix
                    local frac = (maxVal > minVal) and ((value - minVal) / (maxVal - minVal)) or 0
                    if instant then
                        fill.Size = UDim2.new(frac, 0, 1, 0)
                        thumb.Position = UDim2.new(frac, 0, 0.5, 0)
                    else
                        Tween(fill, { Size = UDim2.new(frac, 0, 1, 0) }, 0.14)
                        Tween(thumb, { Position = UDim2.new(frac, 0, 0.5, 0) }, 0.14)
                    end
                    if not silent then
                        SafeCall(opts.Callback, value)
                    end
                end

                local function UpdateFromX(xPos)
                    local width = rail.AbsoluteSize.X
                    if width <= 0 then
                        return
                    end
                    local frac = math.clamp((xPos - rail.AbsolutePosition.X) / width, 0, 1)
                    local raw = minVal + (maxVal - minVal) * frac
                    local nextVal = RoundStep(raw, minVal, maxVal, step)
                    if nextVal ~= value then
                        ApplyValue(nextVal, false, true)
                    else
                        fill.Size = UDim2.new(frac, 0, 1, 0)
                        thumb.Position = UDim2.new(frac, 0, 0.5, 0)
                    end
                end

                local dragging = false
                local dragInput = nil

                Track(hitZone.InputBegan:Connect(function(input)
                    if not IsPointerInput(input) then
                        return
                    end
                    dragging = true
                    dragInput = input
                    -- Pause parent scroll so mobile slider drags feel effortless
                    page.ScrollingEnabled = false
                    Tween(thumb, { Size = UDim2.fromOffset(17, 17) }, 0.12)
                    UpdateFromX(input.Position.X)
                end))

                Track(UserInputService.InputChanged:Connect(function(input)
                    if not dragging or not IsMoveInput(input) then
                        return
                    end
                    if input.UserInputType == Enum.UserInputType.Touch and input ~= dragInput then
                        return
                    end
                    UpdateFromX(input.Position.X)
                end))

                Track(UserInputService.InputEnded:Connect(function(input)
                    if not dragging then
                        return
                    end
                    if input == dragInput or (input.UserInputType == Enum.UserInputType.MouseButton1 and dragInput.UserInputType == Enum.UserInputType.MouseButton1) then
                        dragging = false
                        dragInput = nil
                        page.ScrollingEnabled = true
                        Tween(thumb, { Size = UDim2.fromOffset(14, 14) }, 0.14)
                        local frac = (maxVal > minVal) and ((value - minVal) / (maxVal - minVal)) or 0
                        Tween(fill, { Size = UDim2.new(frac, 0, 1, 0) }, 0.12)
                        Tween(thumb, { Position = UDim2.new(frac, 0, 0.5, 0) }, 0.12)
                    end
                end))

                Track(valBox.Focused:Connect(function()
                    valBox.Text = FormatNumber(value, step)
                end))
                Track(valBox.FocusLost:Connect(function()
                    local parsed = tonumber((valBox.Text:gsub("[^%d%.%-]", "")))
                    if parsed then
                        ApplyValue(parsed, false, false)
                    else
                        valBox.Text = FormatNumber(value, step) .. suffix
                    end
                end))

                return {
                    Set = function(_, val, silent)
                        ApplyValue(val, silent, false)
                    end,
                    Get = function()
                        return value
                    end,
                }
            end

            -- ---------------------------------------------------------------
            -- Control: Input / TextBox
            -- ---------------------------------------------------------------
            function Section:AddInput(opts)
                opts = opts or {}
                local textValue = tostring(opts.Default or "")
                local finishOnly = (opts.FinishOnly ~= false)
                local numericOnly = opts.Numeric == true
                local flag = opts.Flag
                if flag then
                    Mori.Flags[flag] = textValue
                end

                local card = Create("Frame", {
                    Name = "Input_" .. (opts.Title or "Item"),
                    Size = UDim2.new(1, 0, 0, 0),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    BorderSizePixel = 0,
                    LayoutOrder = NextOrder(),
                    ZIndex = 5,
                    Parent = secFrame,
                }, {
                    Corner(8),
                    Padding(11, 14, 12, 14),
                    Create("UIListLayout", {
                        SortOrder = Enum.SortOrder.LayoutOrder,
                        Padding = UDim.new(0, 8),
                    }),
                })
                Bind(card, "BackgroundColor3", "CardBg")

                local textCol = Create("Frame", {
                    Size = UDim2.new(1, 0, 0, 0),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    BackgroundTransparency = 1,
                    LayoutOrder = 1,
                    ZIndex = 6,
                    Parent = card,
                }, {
                    Create("UIListLayout", {
                        SortOrder = Enum.SortOrder.LayoutOrder,
                        Padding = UDim.new(0, 2),
                    }),
                })

                local titleLbl = Create("TextLabel", {
                    Size = UDim2.new(1, 0, 0, 17),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    BackgroundTransparency = 1,
                    Font = Enum.Font.GothamMedium,
                    Text = opts.Title or "Input",
                    TextSize = 13,
                    TextXAlignment = Enum.TextXAlignment.Left,
                    TextWrapped = true,
                    LayoutOrder = 1,
                    ZIndex = 7,
                    Parent = textCol,
                })
                Bind(titleLbl, "TextColor3", "Text")

                if opts.Description and opts.Description ~= "" then
                    local descLbl = Create("TextLabel", {
                        Size = UDim2.new(1, 0, 0, 14),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        BackgroundTransparency = 1,
                        Font = Enum.Font.Gotham,
                        Text = opts.Description,
                        TextSize = 11.5,
                        TextXAlignment = Enum.TextXAlignment.Left,
                        TextWrapped = true,
                        LayoutOrder = 2,
                        ZIndex = 7,
                        Parent = textCol,
                    })
                    Bind(descLbl, "TextColor3", "TextSub")
                end

                local boxWrap = Create("Frame", {
                    Size = UDim2.new(1, 0, 0, Window._isTouch and 38 or 34),
                    BorderSizePixel = 0,
                    LayoutOrder = 2,
                    ZIndex = 6,
                    Parent = card,
                }, {
                    Corner(6),
                    Padding(0, 12, 0, 12),
                })
                Bind(boxWrap, "BackgroundColor3", "InputBg")

                local box = Create("TextBox", {
                    Size = UDim2.fromScale(1, 1),
                    BackgroundTransparency = 1,
                    Font = Enum.Font.Gotham,
                    Text = textValue,
                    PlaceholderText = opts.Placeholder or "Type here...",
                    TextSize = 12.5,
                    TextXAlignment = Enum.TextXAlignment.Left,
                    ClearTextOnFocus = opts.ClearOnFocus == true,
                    ZIndex = 7,
                    Parent = boxWrap,
                })
                Bind(box, "TextColor3", "Text")
                Bind(box, "PlaceholderColor3", "TextMuted")

                Track(box.Focused:Connect(function()
                    Tween(boxWrap, { BackgroundColor3 = Color("CardHover") }, 0.14)
                end))
                Track(box:GetPropertyChangedSignal("Text"):Connect(function()
                    if numericOnly then
                        local cleaned = box.Text:gsub("[^%d%.%-]", "")
                        if cleaned ~= box.Text then
                            box.Text = cleaned
                            return
                        end
                    end
                    textValue = box.Text
                    if flag then
                        Mori.Flags[flag] = textValue
                    end
                    if not finishOnly then
                        SafeCall(opts.Callback, textValue, false)
                    end
                end))
                Track(box.FocusLost:Connect(function(enterPressed)
                    Tween(boxWrap, { BackgroundColor3 = Color("InputBg") }, 0.16)
                    textValue = box.Text
                    if flag then
                        Mori.Flags[flag] = textValue
                    end
                    if finishOnly then
                        SafeCall(opts.Callback, textValue, enterPressed)
                    end
                end))

                return {
                    Set = function(_, newText, silent)
                        textValue = tostring(newText or "")
                        box.Text = textValue
                        if flag then
                            Mori.Flags[flag] = textValue
                        end
                        if not silent then
                            SafeCall(opts.Callback, textValue, false)
                        end
                    end,
                    Get = function()
                        return textValue
                    end,
                }
            end

            -- ---------------------------------------------------------------
            -- Control: Dropdown (Inline smooth expand — flawless inside scroll!)
            -- ---------------------------------------------------------------
            function Section:AddDropdown(opts)
                opts = opts or {}
                local options = {}
                for _, v in ipairs(opts.Options or {}) do
                    table.insert(options, tostring(v))
                end
                local isMulti = opts.Multi == true
                local enableSearch = (opts.Search == true) or (opts.Search == nil and #options > 7)
                local flag = opts.Flag
                local open = false

                local selected = isMulti and {} or nil
                if isMulti then
                    if type(opts.Default) == "table" then
                        for _, item in ipairs(opts.Default) do
                            selected[tostring(item)] = true
                        end
                    elseif opts.Default ~= nil then
                        selected[tostring(opts.Default)] = true
                    end
                else
                    if opts.Default ~= nil then
                        selected = tostring(opts.Default)
                    end
                end

                local function GetSelectionResult()
                    if isMulti then
                        local list = {}
                        for _, opt in ipairs(options) do
                            if selected[opt] then
                                table.insert(list, opt)
                            end
                        end
                        return list
                    end
                    return selected
                end

                local function FormatSelection()
                    if isMulti then
                        local list = GetSelectionResult()
                        if #list == 0 then
                            return "None"
                        elseif #list <= 2 then
                            return table.concat(list, ", ")
                        end
                        return #list .. " selected"
                    end
                    return (selected ~= nil and selected ~= "") and selected or "Select..."
                end

                if flag then
                    Mori.Flags[flag] = GetSelectionResult()
                end

                local rowH = Window._isTouch and 48 or 44
                local card = Create("Frame", {
                    Name = "Dropdown_" .. (opts.Title or "Item"),
                    Size = UDim2.new(1, 0, 0, 0),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    BorderSizePixel = 0,
                    ClipsDescendants = true,
                    LayoutOrder = NextOrder(),
                    ZIndex = 5,
                    Parent = secFrame,
                }, {
                    Corner(8),
                    Create("UIListLayout", {
                        SortOrder = Enum.SortOrder.LayoutOrder,
                    }),
                })
                Bind(card, "BackgroundColor3", "CardBg")

                local headerArea = Create("Frame", {
                    Name = "Header",
                    Size = UDim2.new(1, 0, 0, 0),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    BackgroundTransparency = 1,
                    LayoutOrder = 1,
                    ZIndex = 6,
                    Parent = card,
                }, {
                    Padding(11, 14, 11, 14),
                    Create("UISizeConstraint", {
                        MinSize = Vector2.new(0, rowH),
                    }),
                })

                local textCol = Create("Frame", {
                    Size = UDim2.new(0.54, 0, 0, 0),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    BackgroundTransparency = 1,
                    ZIndex = 6,
                    Parent = headerArea,
                }, {
                    Create("UISizeConstraint", {
                        MinSize = Vector2.new(0, rowH - 22),
                    }),
                    Create("UIListLayout", {
                        SortOrder = Enum.SortOrder.LayoutOrder,
                        VerticalAlignment = Enum.VerticalAlignment.Center,
                        Padding = UDim.new(0, 2),
                    }),
                })

                local titleLbl = Create("TextLabel", {
                    Size = UDim2.new(1, 0, 0, 17),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    BackgroundTransparency = 1,
                    Font = Enum.Font.GothamMedium,
                    Text = opts.Title or "Dropdown",
                    TextSize = 13,
                    TextXAlignment = Enum.TextXAlignment.Left,
                    TextWrapped = true,
                    LayoutOrder = 1,
                    ZIndex = 7,
                    Parent = textCol,
                })
                Bind(titleLbl, "TextColor3", "Text")

                if opts.Description and opts.Description ~= "" then
                    local descLbl = Create("TextLabel", {
                        Size = UDim2.new(1, 0, 0, 14),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        BackgroundTransparency = 1,
                        Font = Enum.Font.Gotham,
                        Text = opts.Description,
                        TextSize = 11.5,
                        TextXAlignment = Enum.TextXAlignment.Left,
                        TextWrapped = true,
                        LayoutOrder = 2,
                        ZIndex = 7,
                        Parent = textCol,
                    })
                    Bind(descLbl, "TextColor3", "TextSub")
                end

                local rightPill = Create("Frame", {
                    Size = UDim2.new(0.43, 0, 0, 28),
                    Position = UDim2.fromScale(1, 0.5),
                    AnchorPoint = Vector2.new(1, 0.5),
                    BorderSizePixel = 0,
                    ZIndex = 6,
                    Parent = headerArea,
                }, {
                    Corner(6),
                    Padding(0, 10, 0, 10),
                })
                Bind(rightPill, "BackgroundColor3", "InputBg")

                local valueLbl = Create("TextLabel", {
                    Size = UDim2.new(1, -18, 1, 0),
                    BackgroundTransparency = 1,
                    Font = Enum.Font.Gotham,
                    Text = FormatSelection(),
                    TextSize = 12,
                    TextXAlignment = Enum.TextXAlignment.Left,
                    TextTruncate = Enum.TextTruncate.AtEnd,
                    ZIndex = 7,
                    Parent = rightPill,
                })
                Bind(valueLbl, "TextColor3", function()
                    local hasVal = isMulti and (#GetSelectionResult() > 0) or (selected ~= nil and selected ~= "")
                    return hasVal and Color("Text") or Color("TextMuted")
                end)

                local chev, chevBars = MakeChevron(rightPill, function()
                    return Color("TextSub")
                end)
                chev.Position = UDim2.fromScale(1, 0.5)
                chev.AnchorPoint = Vector2.new(1, 0.5)
                chev.ZIndex = 7
                for _, b in ipairs(chevBars) do
                    Bind(b, "BackgroundColor3", "TextSub")
                end

                local headerHit = Create("TextButton", {
                    Size = UDim2.new(1, 28, 1, 22),
                    Position = UDim2.fromOffset(-14, -11),
                    BackgroundTransparency = 1,
                    Text = "",
                    AutoButtonColor = false,
                    ZIndex = 8,
                    Parent = headerArea,
                })

                -- Expandable tray (animated height)
                local tray = Create("Frame", {
                    Name = "Tray",
                    Size = UDim2.new(1, 0, 0, 0),
                    BackgroundTransparency = 1,
                    ClipsDescendants = true,
                    Visible = false,
                    LayoutOrder = 2,
                    ZIndex = 6,
                    Parent = card,
                })

                local trayInner = Create("Frame", {
                    Size = UDim2.new(1, 0, 0, 0),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    BackgroundTransparency = 1,
                    ZIndex = 6,
                    Parent = tray,
                }, {
                    Padding(0, 12, 12, 12),
                    Create("UIListLayout", {
                        SortOrder = Enum.SortOrder.LayoutOrder,
                        Padding = UDim.new(0, 6),
                    }),
                })

                local searchQuery = ""
                local searchBox = nil
                if enableSearch then
                    local searchWrap = Create("Frame", {
                        Size = UDim2.new(1, 0, 0, 32),
                        BorderSizePixel = 0,
                        LayoutOrder = 1,
                        ZIndex = 7,
                        Parent = trayInner,
                    }, {
                        Corner(6),
                        Padding(0, 10, 0, 10),
                    })
                    Bind(searchWrap, "BackgroundColor3", "InputBg")

                    searchBox = Create("TextBox", {
                        Size = UDim2.fromScale(1, 1),
                        BackgroundTransparency = 1,
                        Font = Enum.Font.Gotham,
                        Text = "",
                        PlaceholderText = "Filter options...",
                        TextSize = 12,
                        TextXAlignment = Enum.TextXAlignment.Left,
                        ClearTextOnFocus = false,
                        ZIndex = 8,
                        Parent = searchWrap,
                    })
                    Bind(searchBox, "TextColor3", "Text")
                    Bind(searchBox, "PlaceholderColor3", "TextMuted")
                end

                local listScroll = Create("ScrollingFrame", {
                    Size = UDim2.new(1, 0, 0, 0),
                    BackgroundTransparency = 1,
                    BorderSizePixel = 0,
                    ScrollBarThickness = 2,
                    ScrollBarImageTransparency = 0.6,
                    ScrollingDirection = Enum.ScrollingDirection.Y,
                    CanvasSize = UDim2.fromOffset(0, 0),
                    LayoutOrder = 2,
                    ZIndex = 7,
                    Parent = trayInner,
                })
                Bind(listScroll, "ScrollBarImageColor3", "TextMuted")

                local optLayout = Create("UIListLayout", {
                    SortOrder = Enum.SortOrder.LayoutOrder,
                    Padding = UDim.new(0, 3),
                    Parent = listScroll,
                })

                local optItemHeight = Window._isTouch and 36 or 32
                local optionRows = {}

                local function ComputeTrayHeight()
                    local visibleCount = 0
                    for _, row in ipairs(optionRows) do
                        if row.btn.Visible then
                            visibleCount += 1
                        end
                    end
                    local rawListH = (visibleCount > 0) and (visibleCount * optItemHeight + (visibleCount - 1) * 3) or 28
                    local listH = math.min(rawListH, 168)
                    listScroll.Size = UDim2.new(1, 0, 0, listH)
                    listScroll.CanvasSize = UDim2.fromOffset(0, rawListH)
                    local searchH = enableSearch and 38 or 0
                    return listH + searchH + 12
                end

                local function RefreshOptionVisuals()
                    valueLbl.Text = FormatSelection()
                    local hasVal = isMulti and (#GetSelectionResult() > 0) or (selected ~= nil and selected ~= "")
                    valueLbl.TextColor3 = hasVal and Color("Text") or Color("TextMuted")
                    for _, row in ipairs(optionRows) do
                        local isSel = isMulti and (selected[row.value] == true) or (selected == row.value)
                        Tween(row.btn, {
                            BackgroundColor3 = isSel and Color("AccentSoft") or Color("InputBg"),
                            BackgroundTransparency = isSel and 0 or 1,
                        }, 0.14)
                        Tween(row.lbl, {
                            TextColor3 = isSel and Color("Accent") or Color("TextSub"),
                        }, 0.14)
                        row.check.Visible = isSel
                    end
                end

                local function SetOpen(nextOpen)
                    open = nextOpen
                    Tween(chev, { Rotation = open and 180 or 0 }, 0.2, Enum.EasingStyle.Quint)
                    if open then
                        tray.Visible = true
                        local targetH = ComputeTrayHeight()
                        Tween(tray, { Size = UDim2.new(1, 0, 0, targetH) }, 0.22, Enum.EasingStyle.Quint)
                    else
                        Tween(tray, { Size = UDim2.new(1, 0, 0, 0) }, 0.18, Enum.EasingStyle.Quint)
                        task.delay(0.19, function()
                            if not open and tray.Parent then
                                tray.Visible = false
                            end
                        end)
                    end
                end

                local function BuildOptions()
                    for _, child in ipairs(listScroll:GetChildren()) do
                        if child:IsA("TextButton") then
                            child:Destroy()
                        end
                    end
                    optionRows = {}

                    for i, optVal in ipairs(options) do
                        local isSel = isMulti and (selected[optVal] == true) or (selected == optVal)
                        local rowBtn = Create("TextButton", {
                            Name = "Opt_" .. optVal,
                            Size = UDim2.new(1, 0, 0, optItemHeight),
                            AutoButtonColor = false,
                            Text = "",
                            BorderSizePixel = 0,
                            BackgroundTransparency = isSel and 0 or 1,
                            LayoutOrder = i,
                            ZIndex = 8,
                            Parent = listScroll,
                        }, {
                            Corner(6),
                            Padding(0, 10, 0, 12),
                        })
                        Bind(rowBtn, "BackgroundColor3", function()
                            local s = isMulti and (selected[optVal] == true) or (selected == optVal)
                            return s and Color("AccentSoft") or Color("CardHover")
                        end)

                        local lbl = Create("TextLabel", {
                            Size = UDim2.new(1, -22, 1, 0),
                            BackgroundTransparency = 1,
                            Font = Enum.Font.Gotham,
                            Text = optVal,
                            TextSize = 12.5,
                            TextXAlignment = Enum.TextXAlignment.Left,
                            TextTruncate = Enum.TextTruncate.AtEnd,
                            ZIndex = 9,
                            Parent = rowBtn,
                        })
                        Bind(lbl, "TextColor3", function()
                            local s = isMulti and (selected[optVal] == true) or (selected == optVal)
                            return s and Color("Accent") or Color("TextSub")
                        end)

                        local checkHolder, checkBars = MakeCheckGlyph(rowBtn, Color("Accent"))
                        checkHolder.Position = UDim2.fromScale(1, 0.5)
                        checkHolder.AnchorPoint = Vector2.new(1, 0.5)
                        checkHolder.Visible = isSel
                        checkHolder.ZIndex = 9
                        for _, b in ipairs(checkBars) do
                            Bind(b, "BackgroundColor3", "Accent")
                        end

                        rowBtn.MouseEnter:Connect(function()
                            if not Window._isTouch then
                                local s = isMulti and (selected[optVal] == true) or (selected == optVal)
                                if not s then
                                    Tween(rowBtn, { BackgroundColor3 = Color("CardHover"), BackgroundTransparency = 0 }, 0.12)
                                end
                            end
                        end)
                        rowBtn.MouseLeave:Connect(function()
                            local s = isMulti and (selected[optVal] == true) or (selected == optVal)
                            if not s then
                                Tween(rowBtn, { BackgroundTransparency = 1 }, 0.14)
                            end
                        end)
                        rowBtn.MouseButton1Click:Connect(function()
                            if isMulti then
                                selected[optVal] = not selected[optVal]
                                if not selected[optVal] then
                                    selected[optVal] = nil
                                end
                            else
                                selected = optVal
                                SetOpen(false)
                            end
                            local res = GetSelectionResult()
                            if flag then
                                Mori.Flags[flag] = res
                            end
                            RefreshOptionVisuals()
                            SafeCall(opts.Callback, res)
                        end)

                        table.insert(optionRows, {
                            value = optVal,
                            btn = rowBtn,
                            lbl = lbl,
                            check = checkHolder,
                        })
                    end

                    if searchQuery ~= "" then
                        local q = string.lower(searchQuery)
                        for _, row in ipairs(optionRows) do
                            row.btn.Visible = (string.find(string.lower(row.value), q, 1, true) ~= nil)
                        end
                    end

                    if open then
                        tray.Size = UDim2.new(1, 0, 0, ComputeTrayHeight())
                    else
                        ComputeTrayHeight()
                    end
                end

                BuildOptions()

                if searchBox then
                    Track(searchBox:GetPropertyChangedSignal("Text"):Connect(function()
                        searchQuery = searchBox.Text
                        local q = string.lower(searchQuery)
                        for _, row in ipairs(optionRows) do
                            row.btn.Visible = (q == "" or string.find(string.lower(row.value), q, 1, true) ~= nil)
                        end
                        if open then
                            Tween(tray, { Size = UDim2.new(1, 0, 0, ComputeTrayHeight()) }, 0.14)
                        end
                    end))
                end

                Track(headerHit.MouseEnter:Connect(function()
                    if not Window._isTouch then
                        Tween(rightPill, { BackgroundColor3 = Color("CardHover") }, 0.14)
                    end
                end))
                Track(headerHit.MouseLeave:Connect(function()
                    Tween(rightPill, { BackgroundColor3 = Color("InputBg") }, 0.16)
                end))
                Track(headerHit.MouseButton1Click:Connect(function()
                    SetOpen(not open)
                end))

                return {
                    Set = function(_, val, silent)
                        if isMulti then
                            selected = {}
                            if type(val) == "table" then
                                for _, item in ipairs(val) do
                                    selected[tostring(item)] = true
                                end
                            elseif val ~= nil then
                                selected[tostring(val)] = true
                            end
                        else
                            selected = (val ~= nil) and tostring(val) or nil
                        end
                        local res = GetSelectionResult()
                        if flag then
                            Mori.Flags[flag] = res
                        end
                        RefreshOptionVisuals()
                        if not silent then
                            SafeCall(opts.Callback, res)
                        end
                    end,
                    Get = function()
                        return GetSelectionResult()
                    end,
                    Refresh = function(_, newOptions, keepSelected)
                        options = {}
                        for _, v in ipairs(newOptions or {}) do
                            table.insert(options, tostring(v))
                        end
                        if not keepSelected then
                            selected = isMulti and {} or nil
                            if flag then
                                Mori.Flags[flag] = GetSelectionResult()
                            end
                        end
                        BuildOptions()
                        RefreshOptionVisuals()
                    end,
                }
            end

            -- ---------------------------------------------------------------
            -- Control: Keybind (Graceful on desktop & mobile touch devices)
            -- ---------------------------------------------------------------
            function Section:AddKeybind(opts)
                opts = opts or {}
                local currentKey = opts.Default
                local listening = false
                local flag = opts.Flag
                if flag then
                    Mori.Flags[flag] = currentKey
                end

                local _, inner, _, _, _, hit = MakeRowCard(opts, 84, true)

                local badge = Create("Frame", {
                    Size = UDim2.fromOffset(0, 26),
                    AutomaticSize = Enum.AutomaticSize.X,
                    Position = UDim2.fromScale(1, 0.5),
                    AnchorPoint = Vector2.new(1, 0.5),
                    BorderSizePixel = 0,
                    ZIndex = 7,
                    Parent = inner,
                }, {
                    Corner(6),
                    Padding(0, 10, 0, 10),
                })
                Bind(badge, "BackgroundColor3", function()
                    return listening and Color("AccentSoft") or Color("InputBg")
                end)

                local keyLbl = Create("TextLabel", {
                    Size = UDim2.fromOffset(0, 26),
                    AutomaticSize = Enum.AutomaticSize.X,
                    BackgroundTransparency = 1,
                    Font = Enum.Font.GothamMedium,
                    Text = KeyCodeLabel(currentKey),
                    TextSize = 11.5,
                    ZIndex = 8,
                    Parent = badge,
                })
                Bind(keyLbl, "TextColor3", function()
                    return listening and Color("Accent") or Color("TextSub")
                end)

                Track(hit.MouseButton1Click:Connect(function()
                    if listening then
                        listening = false
                        keyLbl.Text = KeyCodeLabel(currentKey)
                        Tween(badge, { BackgroundColor3 = Color("InputBg") }, 0.14)
                        Tween(keyLbl, { TextColor3 = Color("TextSub") }, 0.14)
                        return
                    end
                    listening = true
                    keyLbl.Text = "..."
                    Tween(badge, { BackgroundColor3 = Color("AccentSoft") }, 0.14)
                    Tween(keyLbl, { TextColor3 = Color("Accent") }, 0.14)
                end))

                Track(UserInputService.InputBegan:Connect(function(input, processed)
                    if Window._destroyed then
                        return
                    end
                    if listening then
                        if input.UserInputType == Enum.UserInputType.Keyboard then
                            listening = false
                            if input.KeyCode == Enum.KeyCode.Escape then
                                -- Cancel rebind cleanly
                            elseif input.KeyCode == Enum.KeyCode.Backspace then
                                currentKey = nil
                            else
                                currentKey = input.KeyCode
                            end
                            if flag then
                                Mori.Flags[flag] = currentKey
                            end
                            keyLbl.Text = KeyCodeLabel(currentKey)
                            Tween(badge, { BackgroundColor3 = Color("InputBg") }, 0.14)
                            Tween(keyLbl, { TextColor3 = Color("TextSub") }, 0.14)
                            SafeCall(opts.ChangedCallback, currentKey)
                        end
                    elseif not processed and currentKey and input.KeyCode == currentKey then
                        SafeCall(opts.Callback, currentKey)
                    end
                end))

                return {
                    Set = function(_, newKey)
                        currentKey = newKey
                        if flag then
                            Mori.Flags[flag] = currentKey
                        end
                        keyLbl.Text = KeyCodeLabel(currentKey)
                        SafeCall(opts.ChangedCallback, currentKey)
                    end,
                    Get = function()
                        return currentKey
                    end,
                }
            end

            -- ---------------------------------------------------------------
            -- Control: ColorPicker (Smooth inline HSV picker, touch friendly)
            -- ---------------------------------------------------------------
            function Section:AddColorPicker(opts)
                opts = opts or {}
                local currentColor = opts.Default or Color3.fromRGB(134, 168, 155)
                local h, s, v = Color3.toHSV(currentColor)
                local open = false
                local flag = opts.Flag
                if flag then
                    Mori.Flags[flag] = currentColor
                end

                local rowH = Window._isTouch and 48 or 44
                local card = Create("Frame", {
                    Name = "ColorPicker_" .. (opts.Title or "Item"),
                    Size = UDim2.new(1, 0, 0, 0),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    BorderSizePixel = 0,
                    ClipsDescendants = true,
                    LayoutOrder = NextOrder(),
                    ZIndex = 5,
                    Parent = secFrame,
                }, {
                    Corner(8),
                    Create("UIListLayout", {
                        SortOrder = Enum.SortOrder.LayoutOrder,
                    }),
                })
                Bind(card, "BackgroundColor3", "CardBg")

                local headerArea = Create("Frame", {
                    Size = UDim2.new(1, 0, 0, 0),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    BackgroundTransparency = 1,
                    LayoutOrder = 1,
                    ZIndex = 6,
                    Parent = card,
                }, {
                    Padding(11, 14, 11, 14),
                    Create("UISizeConstraint", {
                        MinSize = Vector2.new(0, rowH),
                    }),
                })

                local textCol = Create("Frame", {
                    Size = UDim2.new(1, -60, 0, 0),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    BackgroundTransparency = 1,
                    ZIndex = 6,
                    Parent = headerArea,
                }, {
                    Create("UISizeConstraint", {
                        MinSize = Vector2.new(0, rowH - 22),
                    }),
                    Create("UIListLayout", {
                        SortOrder = Enum.SortOrder.LayoutOrder,
                        VerticalAlignment = Enum.VerticalAlignment.Center,
                        Padding = UDim.new(0, 2),
                    }),
                })

                local titleLbl = Create("TextLabel", {
                    Size = UDim2.new(1, 0, 0, 17),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    BackgroundTransparency = 1,
                    Font = Enum.Font.GothamMedium,
                    Text = opts.Title or "Color",
                    TextSize = 13,
                    TextXAlignment = Enum.TextXAlignment.Left,
                    TextWrapped = true,
                    LayoutOrder = 1,
                    ZIndex = 7,
                    Parent = textCol,
                })
                Bind(titleLbl, "TextColor3", "Text")

                if opts.Description and opts.Description ~= "" then
                    local descLbl = Create("TextLabel", {
                        Size = UDim2.new(1, 0, 0, 14),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        BackgroundTransparency = 1,
                        Font = Enum.Font.Gotham,
                        Text = opts.Description,
                        TextSize = 11.5,
                        TextXAlignment = Enum.TextXAlignment.Left,
                        TextWrapped = true,
                        LayoutOrder = 2,
                        ZIndex = 7,
                        Parent = textCol,
                    })
                    Bind(descLbl, "TextColor3", "TextSub")
                end

                local swatch = Create("Frame", {
                    Size = UDim2.fromOffset(36, 22),
                    Position = UDim2.fromScale(1, 0.5),
                    AnchorPoint = Vector2.new(1, 0.5),
                    BackgroundColor3 = currentColor,
                    BorderSizePixel = 0,
                    ZIndex = 7,
                    Parent = headerArea,
                }, { Corner(6) })

                local headerHit = Create("TextButton", {
                    Size = UDim2.new(1, 28, 1, 22),
                    Position = UDim2.fromOffset(-14, -11),
                    BackgroundTransparency = 1,
                    Text = "",
                    AutoButtonColor = false,
                    ZIndex = 8,
                    Parent = headerArea,
                })

                -- Expandable HSV Tray
                local tray = Create("Frame", {
                    Size = UDim2.new(1, 0, 0, 0),
                    BackgroundTransparency = 1,
                    ClipsDescendants = true,
                    Visible = false,
                    LayoutOrder = 2,
                    ZIndex = 6,
                    Parent = card,
                })

                local trayInner = Create("Frame", {
                    Size = UDim2.new(1, 0, 0, 148),
                    BackgroundTransparency = 1,
                    ZIndex = 6,
                    Parent = tray,
                }, {
                    Padding(2, 14, 14, 14),
                    Create("UIListLayout", {
                        SortOrder = Enum.SortOrder.LayoutOrder,
                        Padding = UDim.new(0, 10),
                    }),
                })

                -- Saturation/Value Canvas
                local svCanvas = Create("Frame", {
                    Size = UDim2.new(1, 0, 0, 104),
                    BackgroundColor3 = Color3.fromHSV(h, 1, 1),
                    BorderSizePixel = 0,
                    ClipsDescendants = true,
                    Active = true,
                    LayoutOrder = 1,
                    ZIndex = 7,
                    Parent = trayInner,
                }, { Corner(7) })

                Create("Frame", {
                    Size = UDim2.fromScale(1, 1),
                    BackgroundColor3 = Color3.new(1, 1, 1),
                    BorderSizePixel = 0,
                    ZIndex = 8,
                    Parent = svCanvas,
                }, {
                    Corner(7),
                    Create("UIGradient", {
                        Transparency = NumberSequence.new({
                            NumberSequenceKeypoint.new(0, 0),
                            NumberSequenceKeypoint.new(1, 1),
                        }),
                    }),
                })

                Create("Frame", {
                    Size = UDim2.fromScale(1, 1),
                    BackgroundColor3 = Color3.new(0, 0, 0),
                    BorderSizePixel = 0,
                    ZIndex = 9,
                    Parent = svCanvas,
                }, {
                    Corner(7),
                    Create("UIGradient", {
                        Rotation = 90,
                        Transparency = NumberSequence.new({
                            NumberSequenceKeypoint.new(0, 1),
                            NumberSequenceKeypoint.new(1, 0),
                        }),
                    }),
                })

                local svThumb = Create("Frame", {
                    Size = UDim2.fromOffset(12, 12),
                    Position = UDim2.new(s, 0, 1 - v, 0),
                    AnchorPoint = Vector2.new(0.5, 0.5),
                    BackgroundColor3 = Color3.new(1, 1, 1),
                    BorderSizePixel = 0,
                    ZIndex = 10,
                    Parent = svCanvas,
                }, { Corner(6) })

                -- Hue Bar
                local hueBar = Create("Frame", {
                    Size = UDim2.new(1, 0, 0, 16),
                    BackgroundColor3 = Color3.new(1, 1, 1),
                    BorderSizePixel = 0,
                    Active = true,
                    LayoutOrder = 2,
                    ZIndex = 7,
                    Parent = trayInner,
                }, {
                    Corner(6),
                    Create("UIGradient", {
                        Color = ColorSequence.new({
                            ColorSequenceKeypoint.new(0.00, Color3.fromRGB(235, 95, 95)),
                            ColorSequenceKeypoint.new(0.17, Color3.fromRGB(235, 210, 95)),
                            ColorSequenceKeypoint.new(0.33, Color3.fromRGB(115, 215, 115)),
                            ColorSequenceKeypoint.new(0.50, Color3.fromRGB(95, 215, 215)),
                            ColorSequenceKeypoint.new(0.67, Color3.fromRGB(95, 130, 235)),
                            ColorSequenceKeypoint.new(0.83, Color3.fromRGB(205, 95, 235)),
                            ColorSequenceKeypoint.new(1.00, Color3.fromRGB(235, 95, 95)),
                        }),
                    }),
                })

                local hueThumb = Create("Frame", {
                    Size = UDim2.fromOffset(8, 20),
                    Position = UDim2.new(h, 0, 0.5, 0),
                    AnchorPoint = Vector2.new(0.5, 0.5),
                    BackgroundColor3 = Color3.new(1, 1, 1),
                    BorderSizePixel = 0,
                    ZIndex = 9,
                    Parent = hueBar,
                }, { Corner(4) })

                local function ApplyColor(silent)
                    currentColor = Color3.fromHSV(h, s, v)
                    swatch.BackgroundColor3 = currentColor
                    svCanvas.BackgroundColor3 = Color3.fromHSV(h, 1, 1)
                    svThumb.Position = UDim2.new(s, 0, 1 - v, 0)
                    hueThumb.Position = UDim2.new(h, 0, 0.5, 0)
                    if flag then
                        Mori.Flags[flag] = currentColor
                    end
                    if not silent then
                        SafeCall(opts.Callback, currentColor)
                    end
                end

                local function BindAreaDrag(area, onMove)
                    local drag = false
                    local dragInp = nil
                    Track(area.InputBegan:Connect(function(input)
                        if not IsPointerInput(input) then
                            return
                        end
                        drag = true
                        dragInp = input
                        page.ScrollingEnabled = false
                        onMove(input.Position)
                    end))
                    Track(UserInputService.InputChanged:Connect(function(input)
                        if not drag or not IsMoveInput(input) then
                            return
                        end
                        if input.UserInputType == Enum.UserInputType.Touch and input ~= dragInp then
                            return
                        end
                        onMove(input.Position)
                    end))
                    Track(UserInputService.InputEnded:Connect(function(input)
                        if not drag then
                            return
                        end
                        if input == dragInp or (input.UserInputType == Enum.UserInputType.MouseButton1 and dragInp.UserInputType == Enum.UserInputType.MouseButton1) then
                            drag = false
                            dragInp = nil
                            page.ScrollingEnabled = true
                        end
                    end))
                end

                BindAreaDrag(svCanvas, function(pos)
                    local sz = svCanvas.AbsoluteSize
                    if sz.X <= 0 or sz.Y <= 0 then
                        return
                    end
                    s = math.clamp((pos.X - svCanvas.AbsolutePosition.X) / sz.X, 0, 1)
                    v = 1 - math.clamp((pos.Y - svCanvas.AbsolutePosition.Y) / sz.Y, 0, 1)
                    ApplyColor(false)
                end)

                BindAreaDrag(hueBar, function(pos)
                    local w = hueBar.AbsoluteSize.X
                    if w <= 0 then
                        return
                    end
                    h = math.clamp((pos.X - hueBar.AbsolutePosition.X) / w, 0, 1)
                    ApplyColor(false)
                end)

                Track(headerHit.MouseButton1Click:Connect(function()
                    open = not open
                    if open then
                        tray.Visible = true
                        Tween(tray, { Size = UDim2.new(1, 0, 0, 148) }, 0.22, Enum.EasingStyle.Quint)
                    else
                        Tween(tray, { Size = UDim2.new(1, 0, 0, 0) }, 0.18, Enum.EasingStyle.Quint)
                        task.delay(0.19, function()
                            if not open and tray.Parent then
                                tray.Visible = false
                            end
                        end)
                    end
                end))

                return {
                    Set = function(_, color, silent)
                        if typeof(color) ~= "Color3" then
                            return
                        end
                        h, s, v = Color3.toHSV(color)
                        ApplyColor(silent)
                    end,
                    Get = function()
                        return currentColor
                    end,
                }
            end

            table.insert(Tab._sections, Section)
            return Section
        end

        -- Allow calling Tab:AddToggle / AddSlider etc. directly without manually creating a section
        local function DefaultSection()
            if not Tab._defaultSection then
                Tab._defaultSection = Tab:AddSection({ Title = "" })
            end
            return Tab._defaultSection
        end
        for _, method in ipairs({
            "AddLabel", "AddDivider", "AddParagraph", "AddButton",
            "AddToggle", "AddSlider", "AddInput", "AddDropdown",
            "AddKeybind", "AddColorPicker",
        }) do
            Tab[method] = function(_, ...)
                local sec = DefaultSection()
                return sec[method](sec, ...)
            end
        end

        -- Auto-select first tab
        if not Window._activeTab then
            SelectTab(Tab)
        end

        return Tab
    end

    env.__MoriActiveWindow = Window
    table.insert(Mori._windows, Window)

    -- Gentle entrance scale
    if not startMinimized then
        MainScale.Scale = 0.96
        Tween(MainScale, { Scale = 1 }, 0.28, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
    end

    return Window
end

return Mori
