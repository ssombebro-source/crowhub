--[[
	Crow Hub core (Luau, Roblox executor environment)
	Window, tabs, notifications, themes, config saving, key system and the element registry.
	Elements (Toggle, Slider, ...) are separate scripts: Element_<Name>.lua. Each one is installed with
		loadstring(game:HttpGet(url))()(Crow)
	CrowLoader.lua does the fetching for you.
	Not compiled or run by the author of this file. Test it in your executor first.
]]
--!nocheck

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local HttpService = game:GetService("HttpService")

local Crow = { Version = "0.2.0", Flags = {}, _elements = {} }

local hasFS = type(writefile) == "function" and type(readfile) == "function"
	and type(isfile) == "function" and type(isfolder) == "function" and type(makefolder) == "function"

---------------------------------------------------------------------------
-- Themes
---------------------------------------------------------------------------
function Crow:RegisterElement(name, builder)
	assert(type(name) == "string" and type(builder) == "function", "RegisterElement(name, builder)")
	Crow._elements[name] = builder
end

Crow.Themes = {
	Dark = {
		Background = Color3.fromRGB(18, 18, 24), Topbar = Color3.fromRGB(24, 24, 32),
		Sidebar = Color3.fromRGB(21, 21, 28), Element = Color3.fromRGB(30, 30, 40),
		ElementHover = Color3.fromRGB(39, 39, 52), Accent = Color3.fromRGB(140, 95, 255),
		Text = Color3.fromRGB(240, 240, 245), SubText = Color3.fromRGB(150, 150, 168),
		Stroke = Color3.fromRGB(52, 52, 68), Error = Color3.fromRGB(235, 80, 80),
	},
	Ocean = {
		Background = Color3.fromRGB(14, 22, 30), Topbar = Color3.fromRGB(18, 29, 40),
		Sidebar = Color3.fromRGB(16, 26, 36), Element = Color3.fromRGB(24, 38, 52),
		ElementHover = Color3.fromRGB(32, 50, 68), Accent = Color3.fromRGB(60, 170, 255),
		Text = Color3.fromRGB(235, 245, 255), SubText = Color3.fromRGB(140, 165, 190),
		Stroke = Color3.fromRGB(44, 68, 92), Error = Color3.fromRGB(235, 80, 80),
	},
	Rose = {
		Background = Color3.fromRGB(26, 16, 20), Topbar = Color3.fromRGB(34, 20, 26),
		Sidebar = Color3.fromRGB(30, 18, 23), Element = Color3.fromRGB(44, 27, 34),
		ElementHover = Color3.fromRGB(58, 35, 44), Accent = Color3.fromRGB(255, 90, 130),
		Text = Color3.fromRGB(255, 240, 244), SubText = Color3.fromRGB(190, 150, 160),
		Stroke = Color3.fromRGB(80, 48, 58), Error = Color3.fromRGB(255, 120, 90),
	},
}

local function resolveTheme(t)
	if type(t) == "string" then
		return Crow.Themes[t] or Crow.Themes.Dark
	elseif type(t) == "table" then
		local merged = {}
		for k, v in pairs(Crow.Themes.Dark) do merged[k] = v end
		for k, v in pairs(t) do merged[k] = v end
		return merged
	end
	return Crow.Themes.Dark
end

---------------------------------------------------------------------------
-- Helpers
---------------------------------------------------------------------------
local function tween(obj, props, duration, style, direction)
	duration = duration or 0.2
	if duration <= 0 then
		for k, v in pairs(props) do obj[k] = v end
		return nil
	end
	local tw = TweenService:Create(obj, TweenInfo.new(duration, style or Enum.EasingStyle.Quint,
		direction or Enum.EasingDirection.Out), props)
	tw:Play()
	return tw
end

local function create(class, props)
	local inst = Instance.new(class)
	local parent = props.Parent
	for k, v in pairs(props) do
		if k ~= "Parent" then inst[k] = v end
	end
	inst.Parent = parent
	return inst
end

local function corner(parent, radius)
	return create("UICorner", { CornerRadius = UDim.new(0, radius), Parent = parent })
end

local function stroke(parent, color, transparency)
	return create("UIStroke", { Color = color, Thickness = 1, Transparency = transparency or 0.4, Parent = parent })
end

local function esc(s)
	return (tostring(s):gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;"))
end

local function fire(cb, ...)
	if type(cb) ~= "function" then return end
	task.spawn(function(...)
		local ok, err = pcall(cb, ...)
		if not ok then warn("[Crow Hub] callback error: " .. tostring(err)) end
	end, ...)
end

local function isPress(input)
	return input.UserInputType == Enum.UserInputType.MouseButton1
		or input.UserInputType == Enum.UserInputType.Touch
end

local function isMove(input)
	return input.UserInputType == Enum.UserInputType.MouseMovement
		or input.UserInputType == Enum.UserInputType.Touch
end

---------------------------------------------------------------------------
-- Window
---------------------------------------------------------------------------
function Crow:CreateWindow(settings)
	settings = settings or {}
	local T = resolveTheme(settings.Theme)
	local Window = { Tabs = {}, Flags = {}, Visible = true, ActiveTab = nil }
	Crow.Flags = Window.Flags
	local connections = {}
	local destroyed = false

	local function connect(signal, fn)
		local c = signal:Connect(fn)
		table.insert(connections, c)
		return c
	end

	-- config -------------------------------------------------------------
	local cfg = settings.ConfigurationSaving or {}
	local folder = cfg.FolderName or "CrowHub"
	local cfgPath
	if cfg.Enabled and hasFS then
		pcall(function()
			if not isfolder(folder) then makefolder(folder) end
		end)
		cfgPath = folder .. "/" .. (cfg.FileName or "Config") .. ".json"
	end
	local configLoaded, loading, savePending = false, false, false

	function Window:SaveConfiguration()
		if not cfgPath then return false end
		local data = {}
		for flag, el in pairs(Window.Flags) do
			local ok, v = pcall(el._Serialize, el)
			if ok and v ~= nil then data[flag] = v end
		end
		local ok, json = pcall(function() return HttpService:JSONEncode(data) end)
		if not ok then return false end
		return (pcall(writefile, cfgPath, json))
	end

	function Window:LoadConfiguration()
		if cfgPath then
			local exists = false
			local okE, r = pcall(isfile, cfgPath)
			exists = okE and r
			if exists then
				local ok, data = pcall(function() return HttpService:JSONDecode(readfile(cfgPath)) end)
				if ok and type(data) == "table" then
					loading = true
					for flag, v in pairs(data) do
						local el = Window.Flags[flag]
						if el and el._Deserialize then pcall(el._Deserialize, el, v) end
					end
					loading = false
				end
			end
		end
		configLoaded = true
	end

	local function scheduleSave()
		if not cfgPath or not configLoaded or loading or savePending then return end
		if cfg.AutoSave == false then return end
		savePending = true
		task.delay(1, function()
			savePending = false
			if not destroyed then Window:SaveConfiguration() end
		end)
	end

	-- gui root -----------------------------------------------------------
	local gui = create("ScreenGui", {
		Name = settings.GuiName or "CrowHubGui", ResetOnSpawn = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 999, IgnoreGuiInset = true,
	})
	if syn and type(syn.protect_gui) == "function" then pcall(syn.protect_gui, gui) end
	local parented = pcall(function()
		gui.Parent = (type(gethui) == "function" and gethui()) or game:GetService("CoreGui")
	end)
	if not parented or not gui.Parent then
		gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	end
	for _, other in ipairs(gui.Parent:GetChildren()) do
		if other ~= gui and other.Name == gui.Name then other:Destroy() end
	end

	function Window:Destroy()
		if destroyed then return end
		destroyed = true
		for _, c in ipairs(connections) do c:Disconnect() end
		table.clear(connections)
		gui:Destroy()
	end

	-- notifications ------------------------------------------------------
	local notifyHolder = create("Frame", {
		AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -16, 1, -16),
		Size = UDim2.new(0, 300, 1, -32), BackgroundTransparency = 1, Parent = gui,
	})
	create("UIListLayout", {
		Padding = UDim.new(0, 8), VerticalAlignment = Enum.VerticalAlignment.Bottom,
		SortOrder = Enum.SortOrder.LayoutOrder, Parent = notifyHolder,
	})
	local notifyCount = 0

	function Window:Notify(n)
		n = n or {}
		local duration = n.Duration or 4
		notifyCount = notifyCount + 1
		local wrap = create("Frame", {
			Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1, LayoutOrder = notifyCount, Parent = notifyHolder,
		})
		local box = create("Frame", {
			Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
			Position = UDim2.new(1, 40, 0, 0), BackgroundColor3 = T.Element, Parent = wrap,
		})
		corner(box, 8)
		stroke(box, T.Accent, 0.5)
		create("UIPadding", {
			PaddingTop = UDim.new(0, 10), PaddingBottom = UDim.new(0, 10),
			PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12), Parent = box,
		})
		create("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder, Parent = box })
		create("TextLabel", {
			LayoutOrder = 1, Size = UDim2.new(1, 0, 0, 16), AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1, Font = Enum.Font.GothamBold, TextSize = 14,
			TextColor3 = T.Text, TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = true,
			Text = tostring(n.Title or "Crow Hub"), Parent = box,
		})
		if n.Content then
			create("TextLabel", {
				LayoutOrder = 2, Size = UDim2.new(1, 0, 0, 14), AutomaticSize = Enum.AutomaticSize.Y,
				BackgroundTransparency = 1, Font = Enum.Font.Gotham, TextSize = 13,
				TextColor3 = T.SubText, TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = true,
				Text = tostring(n.Content), Parent = box,
			})
		end
		local bar = create("Frame", {
			LayoutOrder = 3, Size = UDim2.new(1, 0, 0, 2), BackgroundColor3 = T.Accent,
			BorderSizePixel = 0, Parent = box,
		})
		tween(box, { Position = UDim2.new(0, 0, 0, 0) }, 0.35, Enum.EasingStyle.Back)
		tween(bar, { Size = UDim2.new(0, 0, 0, 2) }, duration, Enum.EasingStyle.Linear)
		task.delay(duration, function()
			if destroyed then return end
			tween(box, { Position = UDim2.new(1, 40, 0, 0) }, 0.3)
			task.wait(0.32)
			if wrap.Parent then wrap:Destroy() end
		end)
	end

	-- key system ---------------------------------------------------------
	local ks = settings.KeySettings
	if type(ks) == "table" and type(ks.Key) == "table" and #ks.Key > 0 then
		local function valid(k)
			for _, good in ipairs(ks.Key) do
				if k == good then return true end
			end
			return false
		end
		local keyPath = folder .. "/Key.txt"
		local passed = false
		if ks.SaveKey and hasFS then
			pcall(function()
				if not isfolder(folder) then makefolder(folder) end
				if isfile(keyPath) and valid(readfile(keyPath)) then passed = true end
			end)
		end
		if not passed then
			local prompt = create("CanvasGroup", {
				AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 0),
				Size = UDim2.fromOffset(320, 190), BackgroundColor3 = T.Background,
				GroupTransparency = 1, Parent = gui,
			})
			corner(prompt, 10)
			stroke(prompt, T.Stroke, 0.2)
			create("TextLabel", {
				Position = UDim2.new(0, 16, 0, 12), Size = UDim2.new(1, -32, 0, 24), BackgroundTransparency = 1,
				Font = Enum.Font.GothamBold, TextSize = 18, TextColor3 = T.Text,
				TextXAlignment = Enum.TextXAlignment.Left, Text = ks.Title or "Key System", Parent = prompt,
			})
			create("TextLabel", {
				Position = UDim2.new(0, 16, 0, 40), Size = UDim2.new(1, -32, 0, 36), BackgroundTransparency = 1,
				Font = Enum.Font.Gotham, TextSize = 13, TextColor3 = T.SubText, TextWrapped = true,
				TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top,
				Text = ks.Note or "Enter your key to continue.", Parent = prompt,
			})
			local box = create("TextBox", {
				Position = UDim2.new(0, 16, 0, 88), Size = UDim2.new(1, -32, 0, 34), BackgroundColor3 = T.Element,
				Font = Enum.Font.Gotham, TextSize = 14, TextColor3 = T.Text, PlaceholderText = "Key",
				PlaceholderColor3 = T.SubText, ClearTextOnFocus = false, Text = "", Parent = prompt,
			})
			corner(box, 6)
			local boxStroke = stroke(box, T.Stroke, 0.2)
			local submit = create("TextButton", {
				Position = UDim2.new(0, 16, 0, 134), Size = UDim2.new(1, -32, 0, 36), BackgroundColor3 = T.Accent,
				Font = Enum.Font.GothamBold, TextSize = 14, TextColor3 = Color3.new(1, 1, 1),
				Text = "Submit", AutoButtonColor = false, Parent = prompt,
			})
			corner(submit, 6)
			local function try()
				local k = box.Text
				if valid(k) then
					if ks.SaveKey and hasFS then pcall(writefile, keyPath, k) end
					passed = true
				else
					boxStroke.Color = T.Error
					tween(boxStroke, { Transparency = 0 }, 0.1)
					task.delay(0.8, function()
						if boxStroke.Parent then
							boxStroke.Color = T.Stroke
							tween(boxStroke, { Transparency = 0.2 }, 0.3)
						end
					end)
				end
			end
			submit.MouseButton1Click:Connect(try)
			box.FocusLost:Connect(function(enter) if enter then try() end end)
			tween(prompt, { GroupTransparency = 0 }, 0.3)
			while not passed and not destroyed do task.wait(0.1) end
			tween(prompt, { GroupTransparency = 1 }, 0.25)
			task.wait(0.27)
			prompt:Destroy()
		end
	end

	-- main window --------------------------------------------------------
	local vp = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or Vector2.new(1280, 720)
	local W = math.max(360, math.min(settings.Width or 580, vp.X - 20))
	local H = math.max(240, math.min(settings.Height or 370, vp.Y - 20))
	local TOP = 40
	local SIDE = 140

	local main = create("CanvasGroup", {
		Name = "Main", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 0),
		Size = UDim2.fromOffset(W * 0.92, H * 0.92), BackgroundColor3 = T.Background,
		GroupTransparency = 1, Parent = gui,
	})
	corner(main, 10)
	stroke(main, T.Stroke, 0.2)

	local topbar = create("Frame", {
		Size = UDim2.new(1, 0, 0, TOP), BackgroundColor3 = T.Topbar, BorderSizePixel = 0, Parent = main,
	})
	create("TextLabel", {
		Position = UDim2.new(0, 14, 0, 0), Size = UDim2.new(1, -100, 1, 0), BackgroundTransparency = 1,
		Font = Enum.Font.GothamBold, TextSize = 16, TextColor3 = T.Text,
		TextXAlignment = Enum.TextXAlignment.Left, Text = settings.Name or "Crow Hub", Parent = topbar,
	})
	local accentLine = create("Frame", {
		AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, 0), Size = UDim2.new(1, 0, 0, 1),
		BackgroundColor3 = T.Accent, BackgroundTransparency = 0.6, BorderSizePixel = 0, Parent = topbar,
	})

	local function topButton(text, xOffset)
		local b = create("TextButton", {
			AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, xOffset, 0.5, 0),
			Size = UDim2.fromOffset(26, 26), BackgroundColor3 = T.Element, BackgroundTransparency = 1,
			Font = Enum.Font.GothamBold, TextSize = 16, TextColor3 = T.SubText, Text = text,
			AutoButtonColor = false, Parent = topbar,
		})
		corner(b, 6)
		b.MouseEnter:Connect(function()
			tween(b, { BackgroundTransparency = 0, TextColor3 = T.Text }, 0.15)
		end)
		b.MouseLeave:Connect(function()
			tween(b, { BackgroundTransparency = 1, TextColor3 = T.SubText }, 0.15)
		end)
		return b
	end
	local closeBtn = topButton("×", -10)
	local minBtn = topButton("–", -42)

	-- dragging the window by the topbar
	do
		local dragging, dragStart, startPos = false, nil, nil
		topbar.InputBegan:Connect(function(input)
			if isPress(input) then
				dragging = true
				dragStart = input.Position
				startPos = main.Position
				input.Changed:Connect(function()
					if input.UserInputState == Enum.UserInputState.End then dragging = false end
				end)
			end
		end)
		connect(UserInputService.InputChanged, function(input)
			if dragging and isMove(input) then
				local d = input.Position - dragStart
				main.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X,
					startPos.Y.Scale, startPos.Y.Offset + d.Y)
			end
		end)
	end

	local body = create("Frame", {
		Position = UDim2.new(0, 0, 0, TOP), Size = UDim2.new(1, 0, 1, -TOP),
		BackgroundTransparency = 1, Parent = main,
	})
	local sidebar = create("Frame", {
		Size = UDim2.new(0, SIDE, 1, 0), BackgroundColor3 = T.Sidebar, BorderSizePixel = 0, Parent = body,
	})
	local tabList = create("ScrollingFrame", {
		Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, BorderSizePixel = 0,
		ScrollBarThickness = 0, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y,
		Parent = sidebar,
	})
	create("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder, Parent = tabList })
	create("UIPadding", {
		PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8),
		PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8), Parent = tabList,
	})
	local content = create("Frame", {
		Position = UDim2.new(0, SIDE, 0, 0), Size = UDim2.new(1, -SIDE, 1, 0),
		BackgroundTransparency = 1, ClipsDescendants = true, Parent = body,
	})

	-- open animation
	tween(main, { GroupTransparency = 0, Size = UDim2.fromOffset(W, H) }, 0.45, Enum.EasingStyle.Back)

	-- visibility / minimize / close
	local minimized = false
	function Window:SetVisibility(v)
		v = v and true or false
		Window.Visible = v
		if v then
			main.Visible = true
			tween(main, { GroupTransparency = 0, Size = UDim2.fromOffset(W, minimized and TOP or H) }, 0.35, Enum.EasingStyle.Back)
		else
			local tw = tween(main, { GroupTransparency = 1, Size = UDim2.fromOffset(W * 0.94, (minimized and TOP or H) * 0.94) }, 0.25)
			if tw then
				tw.Completed:Connect(function()
					if not Window.Visible then main.Visible = false end
				end)
			end
		end
	end

	function Window:SetMinimized(state)
		minimized = state and true or false
		tween(main, { Size = UDim2.fromOffset(W, minimized and TOP or H) }, 0.35)
	end

	minBtn.MouseButton1Click:Connect(function() Window:SetMinimized(not minimized) end)
	closeBtn.MouseButton1Click:Connect(function()
		tween(main, { GroupTransparency = 1, Size = UDim2.fromOffset(W * 0.9, H * 0.9) }, 0.25)
		task.delay(0.27, function() Window:Destroy() end)
	end)

	local toggleKey = settings.ToggleKey or Enum.KeyCode.RightShift
	connect(UserInputService.InputBegan, function(input, gp)
		if gp or UserInputService:GetFocusedTextBox() then return end
		if input.KeyCode == toggleKey then Window:SetVisibility(not Window.Visible) end
	end)

	-- shared drag helper (sliders, color picker)
	local function bindDrag(hit, onPos)
		local dragging = false
		hit.InputBegan:Connect(function(input)
			if isPress(input) then
				dragging = true
				onPos(input.Position)
				input.Changed:Connect(function()
					if input.UserInputState == Enum.UserInputState.End then dragging = false end
				end)
			end
		end)
		connect(UserInputService.InputChanged, function(input)
			if dragging and isMove(input) then onPos(input.Position) end
		end)
	end

	-- tabs ---------------------------------------------------------------
	local function selectTab(tab)
		if Window.ActiveTab == tab then return end
		for _, t in ipairs(Window.Tabs) do
			if t ~= tab then
				t._page.Visible = false
				tween(t._button, { BackgroundTransparency = 1 }, 0.2)
				tween(t._label, { TextColor3 = T.SubText }, 0.2)
				tween(t._indicator, { BackgroundTransparency = 1 }, 0.2)
				if t._icon then tween(t._icon, { ImageColor3 = T.SubText }, 0.2) end
			end
		end
		Window.ActiveTab = tab
		tab._page.Position = UDim2.new(0, 0, 0, 14)
		tab._page.Visible = true
		tween(tab._page, { Position = UDim2.new(0, 0, 0, 0) }, 0.3)
		tween(tab._button, { BackgroundTransparency = 0 }, 0.2)
		tween(tab._label, { TextColor3 = T.Text }, 0.2)
		tween(tab._indicator, { BackgroundTransparency = 0 }, 0.2)
		if tab._icon then tween(tab._icon, { ImageColor3 = T.Accent }, 0.2) end
	end

	function Window:CreateTab(name, icon)
		local Tab = {}
		local button = create("TextButton", {
			Size = UDim2.new(1, 0, 0, 32), BackgroundColor3 = T.Element, BackgroundTransparency = 1,
			Text = "", AutoButtonColor = false, LayoutOrder = #Window.Tabs + 1, Parent = tabList,
		})
		corner(button, 6)
		local indicator = create("Frame", {
			AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 0, 0.5, 0), Size = UDim2.fromOffset(3, 16),
			BackgroundColor3 = T.Accent, BackgroundTransparency = 1, BorderSizePixel = 0, Parent = button,
		})
		corner(indicator, 2)
		local iconLabel
		local textX = 12
		if icon then
			textX = 34
			iconLabel = create("ImageLabel", {
				AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 10, 0.5, 0), Size = UDim2.fromOffset(16, 16),
				BackgroundTransparency = 1, ImageColor3 = T.SubText,
				Image = type(icon) == "number" and ("rbxassetid://" .. icon) or tostring(icon), Parent = button,
			})
		end
		local label = create("TextLabel", {
			Position = UDim2.new(0, textX, 0, 0), Size = UDim2.new(1, -textX - 4, 1, 0), BackgroundTransparency = 1,
			Font = Enum.Font.GothamMedium, TextSize = 13, TextColor3 = T.SubText,
			TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
			Text = tostring(name), Parent = button,
		})
		local page = create("ScrollingFrame", {
			Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, BorderSizePixel = 0, Visible = false,
			ScrollBarThickness = 3, ScrollBarImageColor3 = T.Accent, CanvasSize = UDim2.new(),
			AutomaticCanvasSize = Enum.AutomaticSize.Y, Parent = content,
		})
		create("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder, Parent = page })
		create("UIPadding", {
			PaddingTop = UDim.new(0, 10), PaddingBottom = UDim.new(0, 10),
			PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 12), Parent = page,
		})

		Tab._button, Tab._label, Tab._indicator, Tab._icon, Tab._page = button, label, indicator, iconLabel, page
		table.insert(Window.Tabs, Tab)

		button.MouseEnter:Connect(function()
			if Window.ActiveTab ~= Tab then tween(button, { BackgroundTransparency = 0.6 }, 0.15) end
		end)
		button.MouseLeave:Connect(function()
			if Window.ActiveTab ~= Tab then tween(button, { BackgroundTransparency = 1 }, 0.15) end
		end)
		button.MouseButton1Click:Connect(function() selectTab(Tab) end)
		if #Window.Tabs == 1 then selectTab(Tab) end

		function Tab:Select() selectTab(Tab) end

		-- element plumbing -------------------------------------------------
		local order = 0
		local function add(class, props)
			order = order + 1
			props.Parent = page
			props.LayoutOrder = order
			return create(class, props)
		end

		local function newElement(height)
			local f = add("Frame", {
				Size = UDim2.new(1, 0, 0, height or 38), BackgroundColor3 = T.Element, ClipsDescendants = true,
			})
			corner(f, 6)
			stroke(f, T.Stroke, 0.5)
			return f
		end

		local function titleLabel(parent, text, width)
			return create("TextLabel", {
				Position = UDim2.new(0, 12, 0, 0), Size = UDim2.new(1, width or -70, 0, 38), BackgroundTransparency = 1,
				Font = Enum.Font.GothamMedium, TextSize = 14, TextColor3 = T.Text,
				TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
				Text = tostring(text or ""), Parent = parent,
			})
		end

		local function headerHit(parent)
			local hit = create("TextButton", {
				Size = UDim2.new(1, 0, 0, 38), BackgroundTransparency = 1, Text = "", AutoButtonColor = false,
				ZIndex = 2, Parent = parent,
			})
			hit.MouseEnter:Connect(function() tween(parent, { BackgroundColor3 = T.ElementHover }, 0.15) end)
			hit.MouseLeave:Connect(function() tween(parent, { BackgroundColor3 = T.Element }, 0.15) end)
			return hit
		end

		local function register(flag, obj)
			if flag then Window.Flags[flag] = obj end
		end

		-- element modules ------------------------------------------------
		-- Tab:CreateXxx(...) is resolved at call time from Crow._elements, so each
		-- element lives in its own script and can be loaded separately.
		local ctx = {
			Window = Window, Tab = Tab, Theme = T, Page = page,
			add = add, newElement = newElement, titleLabel = titleLabel, headerHit = headerHit,
			register = register, scheduleSave = scheduleSave, bindDrag = bindDrag, connect = connect,
			fire = fire, tween = tween, create = create, corner = corner, stroke = stroke, esc = esc,
		}
		setmetatable(Tab, {
			__index = function(_, key)
				if type(key) ~= "string" then return nil end
				local name = key:match("^Create(%u.*)$")
				if not name then return nil end
				return function(_, ...)
					local builder = Crow._elements[name]
					if not builder then
						error("Crow Hub: element module '" .. name .. "' is not loaded", 2)
					end
					return builder(ctx, ...)
				end
			end,
		})

		return Tab
	end

	return Window
end

return Crow
