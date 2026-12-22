--[[
	WplayUI - UI library cho executor mobile (Delta...) và PC
	Khối bo mềm, thanh viên nổi, điểm nhấn xanh chanh, sáng / tối.
	Icon: Solar của 480 Design (CC BY 4.0)
]]

local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")

local WplayUI = { Version = "1.0" }

local ICON_URL = "https://raw.githubusercontent.com/anymore-source-vietnam/my-project/main/icons/"

local function rgb(h)
	return Color3.fromRGB(math.floor(h / 65536), math.floor(h / 256) % 256, h % 256)
end

local THEMES = {
	Light = {
		bg = rgb(0xf3f3f5), card = rgb(0xffffff), soft = rgb(0xe9e9ed), float = rgb(0xffffff),
		ink = rgb(0x141418), mut = rgb(0x73737d), pop = rgb(0xc8f36b), onpop = rgb(0x17200a),
	},
	Dark = {
		bg = rgb(0x0e0e11), card = rgb(0x1a1a1f), soft = rgb(0x303038), float = rgb(0x222228),
		ink = rgb(0xf0eff3), mut = rgb(0x93929d), pop = rgb(0xc8f36b), onpop = rgb(0x17200a),
	},
}

local FONT = Enum.Font.BuilderSans
local FONT_MED = Enum.Font.BuilderSansMedium
local FONT_BOLD = Enum.Font.BuilderSansBold

local function new(class, props, parent)
	local o = Instance.new(class)
	for k, v in pairs(props or {}) do
		o[k] = v
	end
	o.Parent = parent
	return o
end

local function tween(o, props, time, style)
	local t = TweenService:Create(o, TweenInfo.new(time or 0.16, style or Enum.EasingStyle.Quint, Enum.EasingDirection.Out), props)
	t:Play()
	return t
end

local function corner(o, r)
	new("UICorner", { CornerRadius = r and UDim.new(0, r) or UDim.new(1, 0) }, o)
	return o
end

local function pad(o, l, r, t, b)
	new("UIPadding", {
		PaddingLeft = UDim.new(0, l), PaddingRight = UDim.new(0, r),
		PaddingTop = UDim.new(0, t), PaddingBottom = UDim.new(0, b),
	}, o)
end

local function list(o, gap, horizontal)
	return new("UIListLayout", {
		Padding = UDim.new(0, gap), SortOrder = Enum.SortOrder.LayoutOrder,
		FillDirection = horizontal and Enum.FillDirection.Horizontal or Enum.FillDirection.Vertical,
	}, o)
end

local function safe(fn, ...)
	if not fn then
		return
	end
	local args = table.pack(...)
	task.spawn(function()
		local ok, err = pcall(fn, table.unpack(args, 1, args.n))
		if not ok then
			warn("[WplayUI] " .. tostring(err))
		end
	end)
end

local function isPress(input)
	return input.UserInputType == Enum.UserInputType.Touch
		or input.UserInputType == Enum.UserInputType.MouseButton1
end

local function isSameMove(input, start)
	if start.UserInputType == Enum.UserInputType.Touch then
		return input == start -- chỉ theo đúng ngón đã bắt đầu
	end
	return input.UserInputType == Enum.UserInputType.MouseMovement
end

local function isSameEnd(input, start)
	return input == start
		or (start.UserInputType == Enum.UserInputType.MouseButton1
			and input.UserInputType == Enum.UserInputType.MouseButton1)
end

local function guiParent()
	local ok, ui = pcall(function()
		return gethui()
	end)
	if ok and ui then
		return ui
	end
	ok, ui = pcall(function()
		local core = game:GetService("CoreGui")
		local probe = Instance.new("Folder")
		probe.Parent = core
		probe:Destroy()
		return core
	end)
	if ok and ui then
		return ui
	end
	return Players.LocalPlayer:WaitForChild("PlayerGui")
end

-- Tải PNG một lần rồi dùng getcustomasset. Executor không hỗ trợ thì bỏ icon, chỉ hiện chữ.
local assetCache = {}
local function loadAsset(file)
	if assetCache[file] then
		return assetCache[file]
	end
	local ok, id = pcall(function()
		local getAsset = getcustomasset or getsynasset
		if not isfolder("wplayui") then
			makefolder("wplayui")
		end
		local path = "wplayui/" .. file
		if not isfile(path) then
			local data = game:HttpGet(ICON_URL .. file)
			assert(string.sub(data, 2, 4) == "PNG", "not a png")
			writefile(path, data)
		end
		return getAsset(path)
	end)
	if ok then
		assetCache[file] = id
		return id
	end
	return nil
end

function WplayUI:CreateWindow(cfg)
	cfg = cfg or {}
	local Window = { Flags = {} }
	local themeName = THEMES[cfg.Theme] and cfg.Theme or "Dark"
	local palette = table.clone(THEMES[themeName])
	palette.pop = cfg.Accent or palette.pop
	palette.onpop = cfg.OnAccent or palette.onpop

	local painted = setmetatable({}, { __mode = "k" })
	local conns, refreshers = {}, {}
	local alive = true

	local function paint(o, prop, role)
		painted[o] = painted[o] or {}
		painted[o][prop] = role
		o[prop] = palette[role]
		return o
	end
	local function repaint(o, prop, role)
		painted[o] = painted[o] or {}
		painted[o][prop] = role
		tween(o, { [prop] = palette[role] })
	end
	local function connect(signal, fn)
		local c = signal:Connect(fn)
		table.insert(conns, c)
		return c
	end

	local function frame(props, parent, role, radius)
		props.BorderSizePixel = 0
		local f = new("Frame", props, parent)
		if role then
			paint(f, "BackgroundColor3", role)
		else
			f.BackgroundTransparency = 1
		end
		if radius ~= false and role then
			corner(f, radius)
		end
		return f
	end
	local function text(props, parent, role)
		props.BackgroundTransparency = 1
		props.Font = props.Font or FONT_MED
		props.TextSize = props.TextSize or 15
		props.TextXAlignment = props.TextXAlignment or Enum.TextXAlignment.Left
		props.TextTruncate = Enum.TextTruncate.AtEnd
		return paint(new("TextLabel", props, parent), "TextColor3", role or "ink")
	end
	local function button(props, parent, role, radius)
		props.BorderSizePixel = 0
		props.AutoButtonColor = false
		props.Text = props.Text or ""
		local b = new("TextButton", props, parent)
		if role then
			paint(b, "BackgroundColor3", role)
			corner(b, radius)
		else
			b.BackgroundTransparency = 1
		end
		return b
	end
	-- Chạm thì thu còn 0.97
	local function pressable(b)
		local s = new("UIScale", {}, b)
		connect(b.InputBegan, function(i)
			if isPress(i) then
				tween(s, { Scale = 0.97 }, 0.12)
			end
		end)
		connect(b.InputEnded, function(i)
			if isPress(i) then
				tween(s, { Scale = 1 }, 0.16, Enum.EasingStyle.Back)
			end
		end)
	end
	local function icon(parent, name, role, size, pos, anchor)
		local img = new("ImageLabel", {
			Size = UDim2.fromOffset(size, size), Position = pos, AnchorPoint = anchor or Vector2.zero,
			BackgroundTransparency = 1, Image = "",
		}, parent)
		paint(img, "ImageColor3", role)
		local api = { gui = img, loaded = false }
		function api.set(n)
			api.name = n
			task.spawn(function()
				local id = loadAsset(n .. ".png")
				if id and alive and api.name == n then
					img.Image = id
					api.loaded = true
					if api.onLoad then
						api.onLoad()
					end
				end
			end)
		end
		api.set(name)
		return api
	end

	local parent = guiParent()
	local guiName = "WplayUI_" .. (cfg.Title or "Window")
	local old = parent:FindFirstChild(guiName)
	if old then
		old:Destroy()
	end
	local gui = new("ScreenGui", {
		Name = guiName, ResetOnSpawn = false, DisplayOrder = 999,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	}, parent)

	local W, H = 340, 440
	local main = frame({
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(W, H), Active = true, ClipsDescendants = true,
	}, gui, "bg", 26)
	local scale = new("UIScale", { Scale = 0.9 }, main)

	-- Đầu cửa sổ: cũng là tay nắm kéo
	local header = frame({ Size = UDim2.new(1, 0, 0, 62), Active = true }, main)
	frame({
		AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 5), Size = UDim2.fromOffset(36, 4),
	}, header, "soft")
	text({
		Position = UDim2.fromOffset(16, 12), Size = UDim2.new(1, -120, 0, 24),
		Font = FONT_BOLD, TextSize = 20, Text = cfg.Title or "wplayui",
	}, header)
	text({
		Position = UDim2.fromOffset(16, 37), Size = UDim2.new(1, -120, 0, 16),
		TextSize = 13, Text = cfg.Subtitle or "Kéo phần này để di chuyển",
	}, header, "mut")

	local function roundButton(x, iconName, fallback)
		local b = button({
			AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, x, 0.5, 4), Size = UDim2.fromOffset(40, 40),
			Font = FONT_BOLD, TextSize = 18, Text = fallback,
		}, header, "card")
		paint(b, "TextColor3", "ink")
		local ic = icon(b, iconName, "ink", 20, UDim2.fromScale(0.5, 0.5), Vector2.new(0.5, 0.5))
		ic.onLoad = function()
			b.Text = ""
		end
		pressable(b)
		return b
	end
	local closeBtn = roundButton(-10, "close-circle-linear", "×")
	local minBtn = roundButton(-56, "minimize-square-linear", "–")

	local body = frame({
		Position = UDim2.fromOffset(0, 62), Size = UDim2.new(1, 0, 1, -62), ClipsDescendants = true,
	}, main)

	-- Thanh viên nổi dưới
	local shadow = frame({
		AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -7),
		Size = UDim2.fromOffset(0, 58), ZIndex = 4,
	}, main, "ink")
	shadow.BackgroundColor3 = Color3.new(0, 0, 0)
	painted[shadow] = nil
	shadow.BackgroundTransparency = 0.82
	local nav = frame({
		AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -10),
		Size = UDim2.fromOffset(0, 56), ZIndex = 5,
	}, main, "float")
	list(nav, 2, true).VerticalAlignment = Enum.VerticalAlignment.Center
	pad(nav, 6, 6, 0, 0)

	-- Nút tròn khi thu gọn
	local bubble = button({
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, 36, 0.4, 0), Size = UDim2.fromOffset(54, 54),
		Visible = false, Font = FONT_BOLD, TextSize = 22, Text = "w",
	}, gui, "pop")
	paint(bubble, "TextColor3", "onpop")
	local bubbleScale = new("UIScale", {}, bubble)

	-- Kéo thả
	local function clampPoint(target, x, y)
		local screen, size, a = gui.AbsoluteSize, target.AbsoluteSize, target.AnchorPoint
		return math.clamp(x, size.X * a.X, math.max(size.X * a.X, screen.X - size.X * (1 - a.X))),
			math.clamp(y, size.Y * a.Y, math.max(size.Y * a.Y, screen.Y - size.Y * (1 - a.Y)))
	end
	local function draggable(handle, target, onRelease)
		local start, from, origin, moved
		connect(handle.InputBegan, function(input)
			if start or not isPress(input) then
				return
			end
			local p, s = target.Position, gui.AbsoluteSize
			start, from, moved = input, input.Position, false
			origin = Vector2.new(p.X.Scale * s.X + p.X.Offset, p.Y.Scale * s.Y + p.Y.Offset)
		end)
		connect(UIS.InputChanged, function(input)
			if not start or not isSameMove(input, start) then
				return
			end
			local d = input.Position - from
			if math.abs(d.X) + math.abs(d.Y) > 7 then
				moved = true
			end
			if moved then
				target.Position = UDim2.fromOffset(clampPoint(target, origin.X + d.X, origin.Y + d.Y))
			end
		end)
		connect(UIS.InputEnded, function(input)
			if start and isSameEnd(input, start) then
				start = nil
				if onRelease then
					onRelease(moved)
				end
			end
		end)
	end

	local fitScale = 1
	local function fit()
		local s = gui.AbsoluteSize
		if s.X < 1 then
			return
		end
		-- màn thấp (điện thoại xoay ngang) thì giảm chiều cao trước, rồi mới thu nhỏ
		local h = math.clamp(s.Y - 24, 300, H)
		main.Size = UDim2.fromOffset(W, h)
		fitScale = math.min(1, (s.X - 16) / W, (s.Y - 16) / h)
		tween(scale, { Scale = fitScale }, 0.2)
		if main.Position.X.Scale == 0 then
			main.Position = UDim2.fromOffset(clampPoint(main, main.Position.X.Offset, main.Position.Y.Offset))
		end
	end
	connect(gui:GetPropertyChangedSignal("AbsoluteSize"), fit)
	task.defer(fit)

	local function setMinimized(min)
		main.Visible = not min
		bubble.Visible = min
		if min then
			bubbleScale.Scale = 0.5
			tween(bubbleScale, { Scale = 1 }, 0.2, Enum.EasingStyle.Back)
		else
			scale.Scale = fitScale * 0.9
			tween(scale, { Scale = fitScale }, 0.2, Enum.EasingStyle.Back)
		end
	end

	draggable(header, main)
	draggable(bubble, bubble, function(moved)
		if not moved then
			setMinimized(false)
		end
	end)
	connect(minBtn.Activated, function()
		setMinimized(true)
	end)

	-- Bảng trượt (dùng cho Dropdown)
	local overlay = button({ Size = UDim2.fromScale(1, 1), Visible = false, ZIndex = 8 }, main)
	overlay.BackgroundColor3 = Color3.new(0, 0, 0)
	local sheet = frame({
		AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, 320),
		Size = UDim2.new(1, -16, 0, 200), ZIndex = 9, Active = true, Visible = false,
	}, main, "float", 32)
	local sheetTitle = text({
		Position = UDim2.fromOffset(20, 14), Size = UDim2.new(1, -40, 0, 24), Font = FONT_BOLD, TextSize = 17, Text = "",
	}, sheet)
	local sheetList = new("ScrollingFrame", {
		Position = UDim2.fromOffset(8, 46), Size = UDim2.new(1, -16, 1, -54), BackgroundTransparency = 1,
		BorderSizePixel = 0, ScrollBarThickness = 0, CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
	}, sheet)
	list(sheetList, 8)
	local sheetOpen = false
	local function closeSheet()
		sheetOpen = false
		tween(overlay, { BackgroundTransparency = 1 })
		tween(sheet, { Position = UDim2.new(0.5, 0, 1, 320) }, 0.2)
		task.delay(0.2, function()
			if not sheetOpen then
				overlay.Visible, sheet.Visible = false, false
			end
		end)
	end
	local function openSheet(title, options, selected, onPick)
		sheetOpen = true
		sheetTitle.Text = title
		for _, c in ipairs(sheetList:GetChildren()) do
			if c:IsA("TextButton") then
				c:Destroy()
			end
		end
		for i, v in ipairs(options) do
			local b = button({
				Size = UDim2.new(1, 0, 0, 44), LayoutOrder = i, Font = FONT_MED, TextSize = 15, Text = tostring(v),
			}, sheetList, v == selected and "pop" or "soft")
			paint(b, "TextColor3", v == selected and "onpop" or "ink")
			b.Activated:Connect(function()
				closeSheet()
				onPick(v)
			end)
		end
		local height = math.min(54 + #options * 52, main.Size.Y.Offset * 0.86)
		sheet.Size = UDim2.new(1, -16, 0, height)
		sheetList.CanvasPosition = Vector2.zero
		overlay.Visible, sheet.Visible = true, true
		overlay.BackgroundTransparency = 1
		tween(overlay, { BackgroundTransparency = 0.45 })
		tween(sheet, { Position = UDim2.new(0.5, 0, 1, -8) }, 0.2)
	end
	connect(overlay.Activated, closeSheet)

	-- Tab
	local tabs, current = {}, nil

	local function layoutNav()
		local total = 12 + math.max(0, #tabs - 1) * 2
		for _, t in ipairs(tabs) do
			local on = t == current
			local w
			if on then
				w = t.ic.loaded and 112 or 96
			else
				w = t.ic.loaded and 46 or 58
			end
			total += w
			tween(t.button, { Size = UDim2.fromOffset(w, 44), BackgroundTransparency = on and 0 or 1 }, 0.2)
			repaint(t.label, "TextColor3", on and "onpop" or "mut")
			repaint(t.ic.gui, "ImageColor3", on and "onpop" or "mut")
			t.label.Visible = on or not t.ic.loaded
			t.label.Position = UDim2.fromOffset((on and t.ic.loaded) and 40 or 4, 0)
			t.label.Size = UDim2.new(1, (on and t.ic.loaded) and -46 or -8, 1, 0)
			t.label.TextXAlignment = (on and t.ic.loaded) and Enum.TextXAlignment.Left or Enum.TextXAlignment.Center
			t.ic.gui.Position = on and UDim2.new(0, 14, 0.5, 0) or UDim2.new(0.5, -11, 0.5, 0)
		end
		tween(nav, { Size = UDim2.fromOffset(total, 56) }, 0.2)
		tween(shadow, { Size = UDim2.fromOffset(total + 4, 58) }, 0.2)
	end

	local function select(tab)
		if current == tab then
			return
		end
		local previous = current
		current = tab
		for _, t in ipairs(tabs) do
			t.page.Visible = t == tab
			t.ic.set(t.iconName .. (t == tab and "-bold" or "-linear"))
		end
		layoutNav()
		local dir = (previous and previous.index > tab.index) and -40 or 40
		tab.page.Position = UDim2.fromOffset(dir, 0)
		tween(tab.page, { Position = UDim2.new() }, 0.2)
	end

	function Window:Tab(title, iconName)
		assert(#tabs < 5, "WplayUI: tối đa 5 tab")
		local Tab = {}
		iconName = iconName or "widget"

		local b = button({ Size = UDim2.fromOffset(46, 44), LayoutOrder = #tabs, ZIndex = 6 }, nav, "pop")
		b.BackgroundTransparency = 1
		local ic = icon(b, iconName .. "-linear", "mut", 22, UDim2.new(0.5, -11, 0.5, 0), Vector2.new(0, 0.5))
		ic.gui.ZIndex = 7
		ic.onLoad = layoutNav
		local lbl = text({ Size = UDim2.fromScale(1, 1), Font = FONT_BOLD, TextSize = 13, Text = title, ZIndex = 7 }, b, "mut")

		local page = new("ScrollingFrame", {
			Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, Visible = false,
			ScrollBarThickness = 0, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y,
			ScrollingDirection = Enum.ScrollingDirection.Y,
		}, body)
		list(page, 8)
		pad(page, 8, 8, 2, 76) -- chừa chỗ để thanh nổi không che nội dung cuối

		local entry = { button = b, label = lbl, ic = ic, iconName = iconName, page = page, index = #tabs + 1 }
		table.insert(tabs, entry)
		connect(b.Activated, function()
			select(entry)
		end)
		if #tabs == 1 then
			select(entry)
		else
			layoutNav()
		end

		local order = 0
		local function nextOrder()
			order += 1
			return order
		end
		local function card(height, clickable)
			local props = { Size = UDim2.new(1, 0, 0, height), LayoutOrder = nextOrder() }
			local c
			if clickable then
				c = button(props, page, "card", 22)
				pressable(c)
			else
				c = frame(props, page, "card", 22)
			end
			return c
		end
		local function title_(c, o, right)
			if o.Description then
				text({ Position = UDim2.fromOffset(16, 10), Size = UDim2.new(1, -right, 0, 20), Text = o.Name }, c)
				text({ Position = UDim2.fromOffset(16, 31), Size = UDim2.new(1, -right, 0, 16), TextSize = 12, Text = o.Description }, c, "mut")
			else
				text({ Position = UDim2.fromOffset(16, 0), Size = UDim2.new(1, -right, 0, 56), Text = o.Name }, c)
			end
		end
		local function register(flag, api)
			if flag then
				Window.Flags[flag] = api
			end
			return api
		end

		function Tab:Section(value)
			return text({
				Size = UDim2.new(1, 0, 0, 24), LayoutOrder = nextOrder(), Font = FONT_BOLD, TextSize = 13,
				Text = "   " .. value, TextYAlignment = Enum.TextYAlignment.Bottom,
			}, page, "mut")
		end

		function Tab:Label(value)
			local c = frame({ Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = nextOrder() }, page, "card", 22)
			pad(c, 16, 16, 14, 14)
			local l = text({ Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, TextSize = 14, TextWrapped = true, Text = value }, c, "mut")
			return { Set = function(_, v) l.Text = tostring(v) end }
		end

		function Tab:Button(o)
			local c = card(56, true)
			title_(c, o, 72)
			local pill = frame({ AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0), Size = UDim2.fromOffset(40, 36) }, c, "pop")
			local arrow = text({ Size = UDim2.fromScale(1, 1), Font = FONT_BOLD, TextSize = 18, Text = ">", TextXAlignment = Enum.TextXAlignment.Center }, pill, "onpop")
			local ai = icon(pill, "alt-arrow-right-bold", "onpop", 18, UDim2.fromScale(0.5, 0.5), Vector2.new(0.5, 0.5))
			ai.onLoad = function()
				arrow.Visible = false
			end
			connect(c.Activated, function()
				safe(o.Callback)
			end)
			return c
		end

		function Tab:Toggle(o)
			local c = card(56, true)
			title_(c, o, 92)
			local track = frame({ AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0), Size = UDim2.fromOffset(52, 30) }, c, "soft")
			local knob = frame({ Position = UDim2.fromOffset(4, 4), Size = UDim2.fromOffset(22, 22) }, track, "mut")
			local value = false
			local function render()
				repaint(track, "BackgroundColor3", value and "pop" or "soft")
				repaint(knob, "BackgroundColor3", value and "onpop" or "mut")
				tween(knob, { Position = UDim2.fromOffset(value and 26 or 4, 4) }, 0.2, Enum.EasingStyle.Back)
			end
			local api = {}
			function api:Set(v)
				v = v and true or false
				if v == value then
					return
				end
				value = v
				render()
				safe(o.Callback, v)
			end
			function api:Get()
				return value
			end
			table.insert(refreshers, render)
			connect(c.Activated, function()
				api:Set(not value)
			end)
			if o.Default then
				api:Set(true)
			end
			return register(o.Flag, api)
		end

		function Tab:Slider(o)
			local min, max, step = o.Min or 0, o.Max or 100, o.Step or 1
			local c = card(72)
			text({ Position = UDim2.fromOffset(16, 12), Size = UDim2.new(1, -110, 0, 20), Text = o.Name }, c)
			local num = text({
				AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -16, 0, 12), Size = UDim2.fromOffset(80, 20),
				Font = FONT_BOLD, TextXAlignment = Enum.TextXAlignment.Right, Text = "",
			}, c)
			local hit = button({ Position = UDim2.fromOffset(16, 34), Size = UDim2.new(1, -32, 0, 34) }, c)
			local rail = frame({ AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0, 0.5), Size = UDim2.new(1, 0, 0, 10) }, hit, "soft")
			local fill = frame({ Size = UDim2.fromScale(0, 1) }, rail, "pop")
			local thumb = frame({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0, 0.5), Size = UDim2.fromOffset(20, 20) }, rail, "ink")

			local value
			local api = {}
			function api:Set(v)
				v = math.clamp(min + math.floor((v - min) / step + 0.5) * step, min, max)
				v = tonumber(string.format("%.4f", v))
				if v == value then
					return
				end
				local first = value == nil
				value = v
				local a = max > min and (v - min) / (max - min) or 0
				num.Text = tostring(v) .. (o.Suffix or "")
				tween(fill, { Size = UDim2.fromScale(a, 1) }, 0.12)
				tween(thumb, { Position = UDim2.fromScale(a, 0.5) }, 0.12)
				if not first then
					safe(o.Callback, v)
				end
			end
			function api:Get()
				return value
			end
			api:Set(o.Default or min)

			local start
			local function setFromX(x)
				api:Set(min + (max - min) * math.clamp((x - hit.AbsolutePosition.X) / math.max(1, hit.AbsoluteSize.X), 0, 1))
			end
			connect(hit.InputBegan, function(input)
				if start or not isPress(input) then
					return
				end
				start = input
				page.ScrollingEnabled = false
				setFromX(input.Position.X)
			end)
			connect(UIS.InputChanged, function(input)
				if start and isSameMove(input, start) then
					setFromX(input.Position.X)
				end
			end)
			connect(UIS.InputEnded, function(input)
				if start and isSameEnd(input, start) then
					start = nil
					page.ScrollingEnabled = true
				end
			end)
			return register(o.Flag, api)
		end

		function Tab:Dropdown(o)
			local c = card(56, true)
			title_(c, o, 160)
			local chip = frame({ AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0), Size = UDim2.fromOffset(128, 36) }, c, "soft")
			local shown = text({ Position = UDim2.fromOffset(10, 0), Size = UDim2.new(1, -20, 1, 0), TextSize = 14, TextXAlignment = Enum.TextXAlignment.Center, Text = "Chọn" }, chip)
			local options, value = o.Options or {}, nil
			local api = {}
			function api:Set(v)
				value = v
				shown.Text = v ~= nil and tostring(v) or "Chọn"
				safe(o.Callback, v)
			end
			function api:Get()
				return value
			end
			function api:Refresh(newOptions)
				options = newOptions
			end
			connect(c.Activated, function()
				openSheet(o.Name, options, value, function(v)
					api:Set(v)
				end)
			end)
			if o.Default ~= nil then
				api:Set(o.Default)
			end
			return register(o.Flag, api)
		end

		function Tab:Chips(o)
			local row = new("ScrollingFrame", {
				Size = UDim2.new(1, 0, 0, 36), BackgroundTransparency = 1, BorderSizePixel = 0, LayoutOrder = nextOrder(),
				ScrollBarThickness = 0, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.X,
				ScrollingDirection = Enum.ScrollingDirection.X,
			}, page)
			list(row, 8, true)
			local value, chips = nil, {}
			local api = {}
			function api:Set(v)
				value = v
				for option, chipButton in pairs(chips) do
					repaint(chipButton, "BackgroundColor3", option == v and "pop" or "card")
					repaint(chipButton, "TextColor3", option == v and "onpop" or "ink")
				end
				safe(o.Callback, v)
			end
			function api:Get()
				return value
			end
			for i, v in ipairs(o.Options or {}) do
				local chipButton = button({
					Size = UDim2.fromOffset(0, 36), AutomaticSize = Enum.AutomaticSize.X, LayoutOrder = i,
					Font = FONT_BOLD, TextSize = 13, Text = tostring(v),
				}, row, "card")
				pad(chipButton, 16, 16, 0, 0)
				paint(chipButton, "TextColor3", "ink")
				chips[v] = chipButton
				connect(chipButton.Activated, function()
					api:Set(v)
				end)
			end
			if o.Default ~= nil then
				api:Set(o.Default)
			end
			return register(o.Flag, api)
		end

		-- Lưới 3 cột: icon trên, nhãn dưới
		function Tab:Grid(items)
			local grid = frame({ Size = UDim2.new(1, 0, 0, math.ceil(#items / 3) * 88 - 8), LayoutOrder = nextOrder() }, page)
			new("UIGridLayout", {
				CellSize = UDim2.new(1 / 3, -6, 0, 80), CellPadding = UDim2.fromOffset(8, 8),
				SortOrder = Enum.SortOrder.LayoutOrder,
			}, grid)
			for i, item in ipairs(items) do
				local cell = button({ LayoutOrder = i }, grid, "card", 22)
				pressable(cell)
				icon(cell, (item.Icon or "widget") .. "-linear", "ink", 26, UDim2.new(0.5, 0, 0, 15), Vector2.new(0.5, 0))
				text({ Position = UDim2.fromOffset(4, 50), Size = UDim2.new(1, -8, 0, 18), TextSize = 13, TextXAlignment = Enum.TextXAlignment.Center, Text = item.Name }, cell)
				connect(cell.Activated, function()
					safe(item.Callback)
				end)
			end
			return grid
		end

		function Tab:Input(o)
			local c = card(56)
			title_(c, o, 180)
			local box = new("TextBox", {
				AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0), Size = UDim2.fromOffset(148, 36),
				BorderSizePixel = 0, ClearTextOnFocus = false, Font = FONT, TextSize = 15, ClipsDescendants = true,
				Text = o.Default or "", PlaceholderText = o.Placeholder or "Nhập...",
			}, c)
			corner(box)
			pad(box, 12, 12, 0, 0)
			paint(box, "BackgroundColor3", "soft")
			paint(box, "TextColor3", "ink")
			paint(box, "PlaceholderColor3", "mut")
			connect(box.FocusLost, function()
				safe(o.Callback, box.Text)
			end)
			return register(o.Flag, {
				Set = function(_, v)
					box.Text = tostring(v)
					safe(o.Callback, box.Text)
				end,
				Get = function()
					return box.Text
				end,
			})
		end

		return Tab
	end

	local toast
	function Window:Notify(message, seconds)
		if toast then
			toast:Destroy()
		end
		local t = new("TextLabel", {
			AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, -60), Size = UDim2.fromOffset(280, 46),
			BorderSizePixel = 0, Font = FONT_BOLD, TextSize = 15, TextWrapped = true, Text = message,
		}, gui)
		corner(t, 23)
		t.BackgroundColor3, t.TextColor3 = palette.pop, palette.onpop
		toast = t
		tween(t, { Position = UDim2.new(0.5, 0, 0, 10) }, 0.2, Enum.EasingStyle.Back)
		task.delay(seconds or 2.5, function()
			if t.Parent then
				tween(t, { Position = UDim2.new(0.5, 0, 0, -90) }, 0.2)
				task.wait(0.22)
				t:Destroy()
			end
		end)
	end

	function Window:SetTheme(name)
		if not THEMES[name] then
			return
		end
		themeName = name
		local pop, onpop = palette.pop, palette.onpop
		palette = table.clone(THEMES[name])
		palette.pop, palette.onpop = pop, onpop
		for o, props in pairs(painted) do
			for prop, role in pairs(props) do
				tween(o, { [prop] = palette[role] }, 0.2)
			end
		end
	end

	function Window:GetTheme()
		return themeName
	end

	function Window:Destroy()
		if not alive then
			return
		end
		-- tắt mọi công tắc để hoàn tác hiệu ứng trước khi đóng
		for _, api in pairs(Window.Flags) do
			if type(api:Get()) == "boolean" then
				api:Set(false)
			end
		end
		alive = false
		for _, c in ipairs(conns) do
			c:Disconnect()
		end
		gui:Destroy()
		safe(cfg.OnClose)
	end
	connect(closeBtn.Activated, function()
		Window:Destroy()
	end)

	return Window
end

return WplayUI
