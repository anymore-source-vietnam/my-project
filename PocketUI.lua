--[[
	PocketUI - thư viện UI cho executor mobile (Delta, v.v.) và PC
	- Kéo thanh tiêu đề để di chuyển; không bị ngón đang giữ joystick kéo theo
	- Thu gọn thành "tai" dính mép màn hình, hiện số công tắc đang bật
	- Cả hàng là vùng chạm; thanh trượt kéo ngang trên cả hàng, vuốt dọc vẫn cuộn
]]

local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")

local PocketUI = {}

local THEMES = {
	Dark = {
		bg = Color3.fromRGB(30, 41, 46), rail = Color3.fromRGB(24, 33, 37),
		row = Color3.fromRGB(42, 56, 62), fill = Color3.fromRGB(105, 78, 45),
		text = Color3.fromRGB(236, 241, 239), sub = Color3.fromRGB(158, 176, 178),
		accent = Color3.fromRGB(240, 166, 70), onAccent = Color3.fromRGB(35, 24, 10),
		off = Color3.fromRGB(78, 95, 101),
	},
	Light = {
		bg = Color3.fromRGB(241, 245, 245), rail = Color3.fromRGB(225, 233, 233),
		row = Color3.fromRGB(255, 255, 255), fill = Color3.fromRGB(250, 214, 165),
		text = Color3.fromRGB(28, 42, 47), sub = Color3.fromRGB(86, 105, 110),
		accent = Color3.fromRGB(168, 91, 8), onAccent = Color3.fromRGB(255, 255, 255),
		off = Color3.fromRGB(184, 199, 201),
	},
}

local FONT = Enum.Font.BuilderSans
local FONT_MED = Enum.Font.BuilderSansMedium
local FONT_BOLD = Enum.Font.BuilderSansBold

local function new(class, props, parent)
	local o = Instance.new(class)
	for k, v in pairs(props or {}) do o[k] = v end
	o.Parent = parent
	return o
end

local function tween(o, props, t)
	TweenService:Create(o, TweenInfo.new(t or 0.18, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), props):Play()
end

local function corner(o, r)
	new("UICorner", { CornerRadius = UDim.new(0, r or 10) }, o)
end

local function pad(o, l, r, t, b)
	new("UIPadding", {
		PaddingLeft = UDim.new(0, l), PaddingRight = UDim.new(0, r or l),
		PaddingTop = UDim.new(0, t or 0), PaddingBottom = UDim.new(0, b or t or 0),
	}, o)
end

local function list(o, gap)
	return new("UIListLayout", { Padding = UDim.new(0, gap), SortOrder = Enum.SortOrder.LayoutOrder }, o)
end

local function isPress(input)
	return input.UserInputType == Enum.UserInputType.Touch
		or input.UserInputType == Enum.UserInputType.MouseButton1
end

local function isMove(input, start)
	if start.UserInputType == Enum.UserInputType.Touch then
		return input == start -- chỉ đúng ngón đã bắt đầu
	end
	return input.UserInputType == Enum.UserInputType.MouseMovement
end

local function safe(fn, ...)
	if not fn then return end
	local args = { ... }
	task.spawn(function()
		local ok, err = pcall(fn, table.unpack(args))
		if not ok then warn("[PocketUI] " .. tostring(err)) end
	end)
end

local function guiParent()
	local ok, ui = pcall(function() return gethui() end)
	if ok and ui then return ui end
	ok, ui = pcall(function()
		local core = game:GetService("CoreGui")
		local probe = Instance.new("Folder")
		probe.Parent = core
		probe:Destroy()
		return core
	end)
	if ok and ui then return ui end
	return Players.LocalPlayer:WaitForChild("PlayerGui")
end

function PocketUI:CreateWindow(cfg)
	cfg = cfg or {}
	local Window = { Flags = {} }
	local themeName = THEMES[cfg.Theme] and cfg.Theme or "Dark"
	local painted, conns, refreshers = {}, {}, {}
	local activeToggles = 0

	local function theme() return THEMES[themeName] end
	local function paint(o, prop, role)
		painted[o] = painted[o] or {}
		painted[o][prop] = role
		o[prop] = theme()[role]
		return o
	end
	local function connect(signal, fn)
		local c = signal:Connect(fn)
		table.insert(conns, c)
		return c
	end

	local name = "PocketUI_" .. (cfg.Title or "Window")
	local parent = guiParent()
	local old = parent:FindFirstChild(name)
	if old then old:Destroy() end -- chạy lại script không bị chồng 2 menu

	local gui = new("ScreenGui", {
		Name = name, ResetOnSpawn = false, DisplayOrder = 999,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	}, parent)

	local W, H = 470, 300
	local main = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(W, H), BorderSizePixel = 0, ClipsDescendants = true,
		Active = true,
	}, gui)
	corner(main, 16)
	paint(main, "BackgroundColor3", "bg")
	local scale = new("UIScale", {}, main)

	local header = new("Frame", { Size = UDim2.new(1, 0, 0, 48), BackgroundTransparency = 1, Active = true }, main)
	paint(new("TextLabel", {
		Position = UDim2.fromOffset(16, 0), Size = UDim2.new(1, -112, 1, 0), BackgroundTransparency = 1,
		Font = FONT_BOLD, TextSize = 20, TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd, Text = cfg.Title or "PocketUI",
	}, header), "TextColor3", "text")

	local function headerButton(offset, lines)
		local b = new("TextButton", {
			Position = UDim2.new(1, offset, 0, 2), Size = UDim2.fromOffset(44, 44),
			BackgroundTransparency = 1, Text = "",
		}, header)
		for _, rot in ipairs(lines) do
			local l = new("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
				Size = UDim2.fromOffset(16, 2), Rotation = rot, BorderSizePixel = 0,
			}, b)
			paint(l, "BackgroundColor3", "sub")
		end
		return b
	end
	local minBtn = headerButton(-92, { 0 })
	local closeBtn = headerButton(-48, { 45, -45 })

	local rail = new("ScrollingFrame", {
		Position = UDim2.fromOffset(0, 48), Size = UDim2.new(0, 112, 1, -48), BorderSizePixel = 0,
		ScrollBarThickness = 0, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y,
	}, main)
	paint(rail, "BackgroundColor3", "rail")
	list(rail, 4)
	pad(rail, 8, 8, 8)

	local body = new("Frame", {
		Position = UDim2.fromOffset(112, 48), Size = UDim2.new(1, -112, 1, -48),
		BackgroundTransparency = 1, ClipsDescendants = true,
	}, main)

	-- Tai thu gọn
	local ear = new("TextButton", {
		AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 0, 0.4, 0),
		Size = UDim2.fromOffset(52, 52), Visible = false, Font = FONT_BOLD, TextSize = 20, Text = "",
	}, gui)
	corner(ear, 16)
	paint(ear, "BackgroundColor3", "accent")
	paint(ear, "TextColor3", "onAccent")

	local function updateEar()
		ear.Text = activeToggles > 0 and tostring(activeToggles) or "UI"
	end
	updateEar()

	local function clampTo(frame, x, y)
		local screen, size = gui.AbsoluteSize, frame.AbsoluteSize
		local a = frame.AnchorPoint
		return math.clamp(x, size.X * a.X, math.max(size.X * a.X, screen.X - size.X * (1 - a.X))),
			math.clamp(y, size.Y * a.Y, math.max(size.Y * a.Y, screen.Y - size.Y * (1 - a.Y)))
	end

	local function draggable(handle, frame, onRelease)
		local start, from, startPos, moved
		connect(handle.InputBegan, function(input)
			if start or not isPress(input) then return end
			local p, s = frame.Position, gui.AbsoluteSize
			-- chép lại Position: InputObject cảm ứng tự đổi khi ngón di chuyển
			start, from, moved = input, input.Position, false
			startPos = Vector2.new(p.X.Scale * s.X + p.X.Offset, p.Y.Scale * s.Y + p.Y.Offset)
		end)
		connect(UIS.InputChanged, function(input)
			if not start or not isMove(input, start) then return end
			local d = input.Position - from
			if d.Magnitude > 6 then moved = true end
			if moved then
				frame.Position = UDim2.fromOffset(clampTo(frame, startPos.X + d.X, startPos.Y + d.Y))
			end
		end)
		connect(UIS.InputEnded, function(input)
			if not start then return end
			if input == start or (start.UserInputType == Enum.UserInputType.MouseButton1
				and input.UserInputType == Enum.UserInputType.MouseButton1) then
				start = nil
				if onRelease then onRelease(moved) end
			end
		end)
	end

	local function fit()
		local s = gui.AbsoluteSize
		if s.X < 1 then return end
		scale.Scale = math.min(1, (s.X - 16) / W, (s.Y - 16) / H)
		if main.Position.X.Scale == 0 then
			main.Position = UDim2.fromOffset(clampTo(main, main.Position.X.Offset, main.Position.Y.Offset))
		end
	end
	connect(gui:GetPropertyChangedSignal("AbsoluteSize"), fit)
	task.defer(fit)

	local function setMinimized(min)
		main.Visible = not min
		ear.Visible = min
	end

	draggable(header, main)
	draggable(ear, ear, function(moved)
		if not moved then
			setMinimized(false)
			return
		end
		-- hút vào mép gần nhất
		local s, w = gui.AbsoluteSize, ear.AbsoluteSize.X
		local x = ear.Position.X.Offset
		local y = ear.Position.Y.Scale * s.Y + ear.Position.Y.Offset
		tween(ear, { Position = UDim2.fromOffset(x + w / 2 < s.X / 2 and 0 or s.X - w, y) }, 0.25)
	end)
	connect(minBtn.Activated, function() setMinimized(true) end)

	local tabs, current = {}, nil

	local function select(tab)
		if current == tab then return end
		current = tab
		for _, t in ipairs(tabs) do
			local on = t == tab
			t.page.Visible = on
			painted[t.button].TextColor3 = on and "text" or "sub"
			t.button.TextColor3 = theme()[on and "text" or "sub"]
			tween(t.button, { BackgroundTransparency = on and 0 or 1 })
		end
		tab.page.Position = UDim2.fromOffset(0, 14)
		tween(tab.page, { Position = UDim2.new() }, 0.22)
	end

	function Window:Tab(title)
		local Tab = {}
		local button = new("TextButton", {
			Size = UDim2.new(1, 0, 0, 44), BackgroundTransparency = 1, Font = FONT_MED,
			TextSize = 16, Text = title, TextTruncate = Enum.TextTruncate.AtEnd,
			AutoButtonColor = false, LayoutOrder = #tabs,
		}, rail)
		corner(button)
		paint(button, "BackgroundColor3", "row")
		paint(button, "TextColor3", "sub")

		local page = new("ScrollingFrame", {
			Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, Visible = false,
			ScrollBarThickness = 3, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y,
			ScrollingDirection = Enum.ScrollingDirection.Y,
		}, body)
		paint(page, "ScrollBarImageColor3", "off")
		list(page, 6)
		pad(page, 10, 10, 8)

		local entry = { button = button, page = page }
		table.insert(tabs, entry)
		connect(button.Activated, function() select(entry) end)
		if #tabs == 1 then select(entry) end

		local order = 0
		local function row(height, class)
			order += 1
			local r = new(class or "TextButton", {
				Size = UDim2.new(1, 0, 0, height or 46), BorderSizePixel = 0,
				LayoutOrder = order, ClipsDescendants = true,
			}, page)
			if r:IsA("TextButton") then r.Text, r.AutoButtonColor = "", false end
			corner(r)
			paint(r, "BackgroundColor3", "row")
			return r
		end
		local function label(r, text, right)
			return paint(new("TextLabel", {
				Position = UDim2.fromOffset(12, 0), Size = UDim2.new(1, -(right or 24), 0, 46),
				BackgroundTransparency = 1, Font = FONT_MED, TextSize = 16, Text = text,
				TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 2,
			}, r), "TextColor3", "text")
		end
		local function register(flag, api)
			if flag then Window.Flags[flag] = api end
			return api
		end

		function Tab:Section(text)
			order += 1
			return paint(new("TextLabel", {
				Size = UDim2.new(1, 0, 0, 24), BackgroundTransparency = 1, LayoutOrder = order,
				Font = FONT_BOLD, TextSize = 14, Text = text,
				TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Bottom,
			}, page), "TextColor3", "sub")
		end

		function Tab:Label(text)
			order += 1
			local l = new("TextLabel", {
				Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1,
				LayoutOrder = order, Font = FONT, TextSize = 15, TextWrapped = true, Text = text,
				TextXAlignment = Enum.TextXAlignment.Left,
			}, page)
			paint(l, "TextColor3", "sub")
			return { Set = function(_, v) l.Text = v end }
		end

		function Tab:Button(o)
			local r = row()
			label(r, o.Name)
			connect(r.Activated, function()
				r.BackgroundColor3 = theme().fill
				tween(r, { BackgroundColor3 = theme().row }, 0.35)
				safe(o.Callback)
			end)
			return r
		end

		function Tab:Toggle(o)
			local r = row()
			label(r, o.Name, 84)
			local track = new("Frame", {
				AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0),
				Size = UDim2.fromOffset(46, 26), BorderSizePixel = 0,
			}, r)
			corner(track, 13)
			local knob = new("Frame", { Size = UDim2.fromOffset(20, 20), BorderSizePixel = 0 }, track)
			corner(knob, 10)
			local value = false
			local function render()
				tween(track, { BackgroundColor3 = theme()[value and "accent" or "off"] })
				tween(knob, {
					Position = UDim2.fromOffset(value and 23 or 3, 3),
					BackgroundColor3 = value and theme().onAccent or theme().text,
				})
			end
			local api = {}
			function api:Set(v)
				v = v and true or false
				if v == value then return end
				value = v
				activeToggles += v and 1 or -1
				updateEar()
				render()
				safe(o.Callback, v)
			end
			function api:Get() return value end
			table.insert(refreshers, render)
			connect(r.Activated, function() api:Set(not value) end)
			render()
			if o.Default then api:Set(true) end
			return register(o.Flag, api)
		end

		function Tab:Slider(o)
			local min, max, step = o.Min or 0, o.Max or 100, o.Step or 1
			local r = row(46, "Frame")
			r.Active = true
			local fill = new("Frame", { Size = UDim2.fromScale(0, 1), BorderSizePixel = 0 }, r)
			corner(fill)
			paint(fill, "BackgroundColor3", "fill")
			label(r, o.Name, 100)
			local num = paint(new("TextLabel", {
				AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 0),
				Size = UDim2.fromOffset(76, 46), BackgroundTransparency = 1, Font = FONT_BOLD,
				TextSize = 17, TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 2,
			}, r), "TextColor3", "text")

			local value
			local api = {}
			function api:Set(v)
				v = math.clamp(min + math.floor((v - min) / step + 0.5) * step, min, max)
				v = tonumber(string.format("%.4f", v))
				if v == value then return end
				local first = value == nil
				value = v
				num.Text = tostring(v) .. (o.Suffix or "")
				fill.Size = UDim2.fromScale(max > min and (v - min) / (max - min) or 0, 1)
				if not first then safe(o.Callback, v) end
			end
			function api:Get() return value end
			api:Set(o.Default or min)

			local start, from, sliding
			local function setFromX(x)
				api:Set(min + (max - min) * math.clamp((x - r.AbsolutePosition.X) / math.max(1, r.AbsoluteSize.X), 0, 1))
			end
			connect(r.InputBegan, function(input)
				if start or not isPress(input) then return end
				start, from, sliding = input, input.Position, false
			end)
			connect(UIS.InputChanged, function(input)
				if not start or not isMove(input, start) then return end
				local d = input.Position - from
				if not sliding then
					if math.abs(d.Y) > 8 and math.abs(d.Y) > math.abs(d.X) then
						start = nil -- người dùng đang cuộn
						return
					end
					if math.abs(d.X) <= 8 then return end
					sliding = true
					page.ScrollingEnabled = false
				end
				setFromX(input.Position.X)
			end)
			connect(UIS.InputEnded, function(input)
				if not start then return end
				if input == start or (start.UserInputType == Enum.UserInputType.MouseButton1
					and input.UserInputType == Enum.UserInputType.MouseButton1) then
					if not sliding and (input.Position - from).Magnitude <= 8 then setFromX(input.Position.X) end
					start = nil
					page.ScrollingEnabled = true
				end
			end)
			return register(o.Flag, api)
		end

		function Tab:Dropdown(o)
			local r = row(46, "Frame")
			local head = new("TextButton", { Size = UDim2.new(1, 0, 0, 46), BackgroundTransparency = 1, Text = "" }, r)
			label(head, o.Name, 160)
			local chosen = paint(new("TextLabel", {
				AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 0),
				Size = UDim2.new(0.5, -12, 1, 0), BackgroundTransparency = 1, Font = FONT, TextSize = 15,
				TextXAlignment = Enum.TextXAlignment.Right, TextTruncate = Enum.TextTruncate.AtEnd,
			}, head), "TextColor3", "accent")
			local holder = new("Frame", {
				Position = UDim2.fromOffset(0, 46), Size = UDim2.new(1, 0, 0, 0), BackgroundTransparency = 1,
			}, r)
			list(holder, 0)

			local value, open, options, optionConns = nil, false, {}, {}
			local api = {}
			local function resize()
				tween(r, { Size = UDim2.new(1, 0, 0, 46 + (open and #options * 44 or 0)) }, 0.22)
			end
			function api:Set(v)
				value = v
				chosen.Text = v ~= nil and tostring(v) or "Chọn"
				for _, b in ipairs(holder:GetChildren()) do
					if b:IsA("TextButton") then
						local role = b.Text == tostring(v) and "accent" or "sub"
						painted[b].TextColor3 = role
						b.TextColor3 = theme()[role]
					end
				end
				safe(o.Callback, v)
			end
			function api:Get() return value end
			function api:Refresh(newOptions)
				for _, c in ipairs(optionConns) do c:Disconnect() end
				table.clear(optionConns)
				for _, b in ipairs(holder:GetChildren()) do
					if b:IsA("TextButton") then painted[b] = nil; b:Destroy() end
				end
				options = newOptions
				holder.Size = UDim2.new(1, 0, 0, #options * 44)
				if #options == 0 then chosen.Text = "Trống" end
				for i, v in ipairs(options) do
					local b = new("TextButton", {
						Size = UDim2.new(1, 0, 0, 44), BackgroundTransparency = 1, LayoutOrder = i,
						Font = FONT_MED, TextSize = 15, Text = tostring(v),
					}, holder)
					paint(b, "TextColor3", v == value and "accent" or "sub")
					table.insert(optionConns, b.Activated:Connect(function()
						open = false
						resize()
						api:Set(v)
					end))
				end
				resize()
			end
			connect(head.Activated, function()
				open = not open
				resize()
			end)
			api:Refresh(o.Options or {})
			if o.Default ~= nil then api:Set(o.Default) elseif #options > 0 then chosen.Text = "Chọn" end
			return register(o.Flag, api)
		end

		function Tab:Input(o)
			local r = row(46, "Frame")
			label(r, o.Name, 180)
			local box = new("TextBox", {
				AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0),
				Size = UDim2.new(0.5, -8, 0, 34), BorderSizePixel = 0, ClearTextOnFocus = false,
				Font = FONT, TextSize = 15, Text = o.Default or "", PlaceholderText = o.Placeholder or "Nhập...",
				ClipsDescendants = true,
			}, r)
			corner(box, 8)
			paint(box, "BackgroundColor3", "bg")
			paint(box, "TextColor3", "text")
			paint(box, "PlaceholderColor3", "sub")
			connect(box.FocusLost, function() safe(o.Callback, box.Text) end)
			return register(o.Flag, {
				Set = function(_, v) box.Text = tostring(v); safe(o.Callback, box.Text) end,
				Get = function() return box.Text end,
			})
		end

		return Tab
	end

	local toast
	function Window:Notify(text, seconds)
		if toast then toast:Destroy() end
		local t = new("TextLabel", {
			AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, -60),
			Size = UDim2.new(0.8, 0, 0, 44), Font = FONT_MED, TextSize = 16, Text = text,
			TextWrapped = true, BorderSizePixel = 0,
		}, gui)
		new("UISizeConstraint", { MaxSize = Vector2.new(360, 80) }, t)
		corner(t, 12)
		t.BackgroundColor3, t.TextColor3 = theme().text, theme().bg
		toast = t
		tween(t, { Position = UDim2.new(0.5, 0, 0, 8) }, 0.28)
		task.delay(seconds or 2.5, function()
			if t.Parent then
				tween(t, { Position = UDim2.new(0.5, 0, 0, -90) }, 0.25)
				task.wait(0.3)
				t:Destroy()
			end
		end)
	end

	function Window:SetTheme(n)
		if not THEMES[n] then return end
		themeName = n
		for o, props in pairs(painted) do
			for prop, role in pairs(props) do o[prop] = theme()[role] end
		end
		for _, f in ipairs(refreshers) do f() end
	end

	function Window:Destroy()
		-- tắt mọi công tắc để hoàn tác hiệu ứng trước khi đóng
		for _, api in pairs(Window.Flags) do
			if type(api.Get()) == "boolean" then api:Set(false) end
		end
		for _, c in ipairs(conns) do c:Disconnect() end
		gui:Destroy()
		if cfg.OnClose then safe(cfg.OnClose) end
	end
	connect(closeBtn.Activated, function() Window:Destroy() end)

	return Window
end

return PocketUI
