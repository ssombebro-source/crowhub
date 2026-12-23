local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local HttpService = game:GetService("HttpService")
local TextService = game:GetService("TextService")

local DEFAULT_LOGO = 137752722964814

local Crow = { Version = "0.3.0", Flags = {}, _elements = {} }

local hasFS = type(writefile) == "function" and type(readfile) == "function"
	and type(isfile) == "function" and type(isfolder) == "function" and type(makefolder) == "function"

function Crow:RegisterElement(name, builder)
	assert(type(name) == "string" and type(builder) == "function", "RegisterElement(name, builder)")
	Crow._elements[name] = builder
end

local THEME_KEYS = {
	"Background", "Topbar", "Sidebar", "Element", "ElementHover",
	"Accent", "Text", "SubText", "Stroke", "Error",
}
local DEFAULT_THEME = "Midnight Black"

Crow.ThemeOrder = { "Midnight Black", "Ocean Blue", "Crimson Fire", "Oak Brown", "Orange Sun" }
Crow.Themes = {
	["Midnight Black"] = {
		Background = Color3.fromRGB(4, 4, 6), Topbar = Color3.fromRGB(9, 9, 12),
		Sidebar = Color3.fromRGB(6, 6, 9), Element = Color3.fromRGB(16, 16, 21),
		ElementHover = Color3.fromRGB(27, 27, 34), Accent = Color3.fromRGB(150, 155, 185),
		Text = Color3.fromRGB(246, 246, 250), SubText = Color3.fromRGB(125, 125, 140),
		Stroke = Color3.fromRGB(36, 36, 46), Error = Color3.fromRGB(235, 80, 80),
		Preview = { Color3.fromRGB(0, 0, 0), Color3.fromRGB(70, 70, 86) },
		Dots = true,
	},
	["Ocean Blue"] = {
		Background = Color3.fromRGB(10, 18, 28), Topbar = Color3.fromRGB(14, 26, 40),
		Sidebar = Color3.fromRGB(12, 22, 34), Element = Color3.fromRGB(20, 36, 54),
		ElementHover = Color3.fromRGB(28, 50, 74), Accent = Color3.fromRGB(45, 170, 255),
		Text = Color3.fromRGB(232, 244, 255), SubText = Color3.fromRGB(130, 160, 190),
		Stroke = Color3.fromRGB(38, 64, 92), Error = Color3.fromRGB(235, 80, 80),
		Preview = { Color3.fromRGB(20, 80, 200), Color3.fromRGB(60, 220, 255) },
	},
	["Crimson Fire"] = {
		Background = Color3.fromRGB(22, 10, 12), Topbar = Color3.fromRGB(32, 14, 18),
		Sidebar = Color3.fromRGB(27, 12, 15), Element = Color3.fromRGB(42, 20, 24),
		ElementHover = Color3.fromRGB(58, 28, 34), Accent = Color3.fromRGB(235, 50, 60),
		Text = Color3.fromRGB(255, 238, 236), SubText = Color3.fromRGB(185, 140, 140),
		Stroke = Color3.fromRGB(84, 38, 44), Error = Color3.fromRGB(255, 160, 60),
		Preview = { Color3.fromRGB(120, 10, 25), Color3.fromRGB(255, 90, 40) },
	},
	["Oak Brown"] = {
		Background = Color3.fromRGB(24, 18, 13), Topbar = Color3.fromRGB(33, 25, 18),
		Sidebar = Color3.fromRGB(28, 21, 15), Element = Color3.fromRGB(44, 34, 25),
		ElementHover = Color3.fromRGB(58, 45, 33), Accent = Color3.fromRGB(196, 140, 80),
		Text = Color3.fromRGB(250, 242, 230), SubText = Color3.fromRGB(170, 150, 125),
		Stroke = Color3.fromRGB(82, 64, 46), Error = Color3.fromRGB(225, 95, 70),
		Preview = { Color3.fromRGB(90, 55, 28), Color3.fromRGB(205, 150, 90) },
	},
	["Orange Sun"] = {
		Background = Color3.fromRGB(26, 17, 8), Topbar = Color3.fromRGB(36, 23, 10),
		Sidebar = Color3.fromRGB(31, 20, 9), Element = Color3.fromRGB(48, 32, 16),
		ElementHover = Color3.fromRGB(64, 43, 20), Accent = Color3.fromRGB(255, 160, 30),
		Text = Color3.fromRGB(255, 244, 225), SubText = Color3.fromRGB(195, 160, 115),
		Stroke = Color3.fromRGB(92, 62, 28), Error = Color3.fromRGB(240, 80, 60),
		Preview = { Color3.fromRGB(255, 110, 20), Color3.fromRGB(255, 210, 70) },
	},
}

local function copyTheme(src)
	local t = { Preview = src.Preview, Dots = src.Dots == true }
	for _, key in ipairs(THEME_KEYS) do t[key] = src[key] end
	return t
end

local function resolveTheme(t)
	if type(t) == "string" and Crow.Themes[t] then
		return copyTheme(Crow.Themes[t]), t
	elseif type(t) == "table" then
		local base = copyTheme(Crow.Themes[DEFAULT_THEME])
		for _, key in ipairs(THEME_KEYS) do
			if typeof(t[key]) == "Color3" then base[key] = t[key] end
		end
		if t.Preview then base.Preview = t.Preview end
		base.Dots = t.Dots == true
		return base, "Custom"
	end
	return copyTheme(Crow.Themes[DEFAULT_THEME]), DEFAULT_THEME
end

local function colorKey(c)
	return string.format("%d,%d,%d", math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5))
end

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

local function textWidth(text, size, font)
	local ok, v = pcall(function()
		return TextService:GetTextSize(tostring(text), size, font, Vector2.new(400, 30)).X
	end)
	if ok and type(v) == "number" then return v end
	return #tostring(text) * size * 0.55
end

local function indexOf(list, value)
	for i, v in ipairs(list) do
		if v == value then return i end
	end
	return nil
end

local PROPS_FRAME = { "BackgroundColor3" }
local PROPS_TEXT = { "BackgroundColor3", "TextColor3" }
local PROPS_TEXTBOX = { "BackgroundColor3", "TextColor3", "PlaceholderColor3" }
local PROPS_IMAGE = { "BackgroundColor3", "ImageColor3" }
local PROPS_SCROLL = { "BackgroundColor3", "ScrollBarImageColor3" }
local PROPS_STROKE = { "Color" }

local function colorProps(inst)
	if inst:IsA("UIStroke") then return PROPS_STROKE end
	if not inst:IsA("GuiObject") then return nil end
	if inst:IsA("TextBox") then return PROPS_TEXTBOX end
	if inst:IsA("TextLabel") or inst:IsA("TextButton") then return PROPS_TEXT end
	if inst:IsA("ImageLabel") or inst:IsA("ImageButton") then return PROPS_IMAGE end
	if inst:IsA("ScrollingFrame") then return PROPS_SCROLL end
	return PROPS_FRAME
end

function Crow:CreateWindow(settings)
	settings = settings or {}
	local T, themeName = resolveTheme(settings.Theme)
	local Window = { Flags = {}, Visible = true, ActiveTab = nil, ThemeName = themeName }
	Crow.Flags = Window.Flags
	local connections = {}
	local destroyed = false

	local function connect(signal, fn)
		local c = signal:Connect(fn)
		table.insert(connections, c)
		return c
	end

	local function safely(label, fn)
		local ok, err = pcall(fn)
		if not ok then warn("[Crow Hub] " .. label .. " failed: " .. tostring(err)) end
	end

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
			local okE, exists = pcall(isfile, cfgPath)
			if okE and exists then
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

	local gui = create("ScreenGui", {
		Name = settings.GuiName or "CrowHubGui", ResetOnSpawn = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 999, IgnoreGuiInset = true,
	})
	pcall(function()
		if syn and type(syn.protect_gui) == "function" then syn.protect_gui(gui) end
	end)
	local parented = pcall(function()
		gui.Parent = (type(gethui) == "function" and gethui()) or game:GetService("CoreGui")
	end)
	local seen = false
	if parented and gui.Parent then
		pcall(function() seen = gui:IsDescendantOf(game) end)
	end
	if not seen then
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

	safely("intro", function()
		local intro = settings.Intro
		if intro == nil or intro == true then intro = {} end
		if type(intro) == "table" and intro.Enabled ~= false then
			local splash = create("Frame", {
				Name = "Splash", Size = UDim2.new(1, 0, 1, 0), ZIndex = 100, BorderSizePixel = 0,
				BackgroundColor3 = intro.Background or Color3.fromRGB(244, 244, 247),
				BackgroundTransparency = 1, Parent = gui,
			})
			local text = create("TextLabel", {
				AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 0),
				Size = UDim2.new(1, 0, 0, 80), BackgroundTransparency = 1, ZIndex = 101,
				Font = Enum.Font.GothamBlack, TextSize = 54, TextColor3 = intro.TextColor or Color3.new(0, 0, 0),
				TextTransparency = 1, Text = intro.Text or "Crow Hub", Parent = splash,
			})
			local line = create("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 44),
				Size = UDim2.fromOffset(0, 3), BackgroundColor3 = intro.TextColor or Color3.new(0, 0, 0),
				BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 101, Parent = splash,
			})
			corner(line, 2)
			tween(splash, { BackgroundTransparency = 0 }, 0.5, Enum.EasingStyle.Sine)
			task.wait(0.4)
			tween(text, { TextTransparency = 0 }, 0.8, Enum.EasingStyle.Sine)
			tween(line, { Size = UDim2.fromOffset(190, 3), BackgroundTransparency = 0 }, 0.9)
			task.wait(0.8 + (intro.Hold or 1.1))
			tween(text, { TextTransparency = 1 }, 0.5, Enum.EasingStyle.Sine)
			tween(line, { BackgroundTransparency = 1, Size = UDim2.fromOffset(0, 3) }, 0.5)
			task.wait(0.55)
			tween(splash, { BackgroundTransparency = 1 }, 0.5, Enum.EasingStyle.Sine)
			task.wait(0.5)
			splash:Destroy()
		end
	end)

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

	local vp = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or Vector2.new(1280, 720)
	local W = math.max(380, math.min(settings.Width or 600, vp.X - 20))
	local H = math.max(260, math.min(settings.Height or 400, vp.Y - 20))
	local TOP, BAR = 44, 38
	local HEAD = TOP + BAR

	local main = create("CanvasGroup", {
		Name = "Main", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 0),
		Size = UDim2.fromOffset(W * 0.92, H * 0.92), BackgroundColor3 = T.Background,
		GroupTransparency = 1, Parent = gui,
	})
	corner(main, 12)
	stroke(main, T.Stroke, 0.2)

	local dotLayer = create("CanvasGroup", {
		Name = "Dots", Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1,
		GroupTransparency = T.Dots and 0 or 1, Parent = main,
	})
	local DOT_COUNT = settings.DotCount or 44
	local rng = Random.new()
	safely("dots", function()
	for _ = 1, DOT_COUNT do
		local size = rng:NextInteger(2, 4)
		local x = rng:NextNumber()
		local dot = create("Frame", {
			Size = UDim2.fromOffset(size, size), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0,
			BackgroundTransparency = rng:NextNumber(0.45, 0.85), Position = UDim2.new(x, 0, rng:NextNumber(), 0),
			Parent = dotLayer,
		})
		corner(dot, 2)
		TweenService:Create(dot, TweenInfo.new(rng:NextNumber(1.2, 3.2), Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true,
			rng:NextNumber(0, 2)), { BackgroundTransparency = rng:NextNumber(0.05, 0.25) }):Play()
		task.spawn(function()
			local startY = dot.Position.Y.Scale
			local speed = rng:NextNumber(0.018, 0.05)
			local drift = rng:NextNumber(-0.04, 0.04)
			local first = true
			while not destroyed and dot.Parent do
				local from = first and startY or 1.04
				first = false
				local dur = (from + 0.04) / speed
				dot.Position = UDim2.new(x, 0, from, 0)
				tween(dot, { Position = UDim2.new(math.clamp(x + drift, 0, 1), 0, -0.04, 0) }, dur, Enum.EasingStyle.Linear)
				task.wait(dur)
			end
		end)
	end
	end)

	local topbar = create("Frame", {
		Size = UDim2.new(1, 0, 0, TOP), BackgroundColor3 = T.Topbar, BorderSizePixel = 0, Parent = main,
	})
	local dot = create("Frame", {
		AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 16, 0.5, 0), Size = UDim2.fromOffset(10, 10),
		BackgroundColor3 = T.Accent, BorderSizePixel = 0, Parent = topbar,
	})
	corner(dot, 5)
	local logoId = settings.Logo == nil and DEFAULT_LOGO or settings.Logo
	local logoImage = function(id) return type(id) == "number" and ("rbxassetid://" .. id) or tostring(id) end
	if logoId then
		local titleLogo = create("ImageLabel", {
			AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 10, 0.5, 0), Size = UDim2.fromOffset(26, 26),
			BackgroundTransparency = 1, Image = logoImage(logoId), ScaleType = Enum.ScaleType.Fit, ImageTransparency = 1,
			Parent = topbar,
		})
		task.spawn(function()
			local waited = 0
			while not titleLogo.IsLoaded and waited < 5 and not destroyed do
				task.wait(0.1)
				waited = waited + 0.1
			end
			if titleLogo.IsLoaded and not destroyed then
				dot.Visible = false
				tween(titleLogo, { ImageTransparency = 0 }, 0.4)
			else
				titleLogo:Destroy()
			end
		end)
	end
	create("TextLabel", {
		Position = UDim2.new(0, 42, 0, 0), Size = UDim2.new(1, -128, 1, 0), BackgroundTransparency = 1,
		Font = Enum.Font.GothamBold, TextSize = 17, TextColor3 = T.Text,
		TextXAlignment = Enum.TextXAlignment.Left, Text = settings.Name or "Crow Hub", Parent = topbar,
	})

	TweenService:Create(dot, TweenInfo.new(1.4, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
		{ BackgroundTransparency = 0.55 }):Play()

	local shimmer = create("Frame", {
		AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, 0), Size = UDim2.new(1, 0, 0, 2),
		BackgroundColor3 = T.Accent, BorderSizePixel = 0, Parent = topbar,
	})
	local shimmerGradient = create("UIGradient", {
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0), NumberSequenceKeypoint.new(1, 1),
		}),
		Offset = Vector2.new(-1, 0), Parent = shimmer,
	})
	TweenService:Create(shimmerGradient, TweenInfo.new(2.6, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, false, 0.4),
		{ Offset = Vector2.new(1, 0) }):Play()

	local function topButton(text, xOffset)
		local b = create("TextButton", {
			AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, xOffset, 0.5, 0),
			Size = UDim2.fromOffset(28, 28), BackgroundColor3 = T.Element, BackgroundTransparency = 1,
			Font = Enum.Font.GothamBold, TextSize = 16, TextColor3 = T.SubText, Text = text,
			AutoButtonColor = false, Parent = topbar,
		})
		corner(b, 7)
		b.MouseEnter:Connect(function()
			tween(b, { BackgroundTransparency = 0, TextColor3 = T.Text }, 0.15)
		end)
		b.MouseLeave:Connect(function()
			tween(b, { BackgroundTransparency = 1, TextColor3 = T.SubText }, 0.15)
		end)
		return b
	end
	local closeBtn = topButton("×", -10)
	local minBtn = topButton("–", -44)

	do
		local dragging, dragStart, startPos = false, nil, nil
		topbar.InputBegan:Connect(function(input)
			if isPress(input) then
				dragging = true
				dragStart = input.Position
				startPos = main.Position
			end
		end)
		connect(UserInputService.InputEnded, function(input)
			if isPress(input) then dragging = false end
		end)
		connect(UserInputService.InputChanged, function(input)
			if dragging and isMove(input) then
				local d = input.Position - dragStart
				main.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X,
					startPos.Y.Scale, startPos.Y.Offset + d.Y)
			end
		end)
	end

	local TAB_PAD, TAB_GAP = 10, 4
	local tabBar = create("Frame", {
		Position = UDim2.new(0, 0, 0, TOP), Size = UDim2.new(1, 0, 0, BAR),
		BackgroundColor3 = T.Sidebar, BorderSizePixel = 0, Parent = main,
	})
	create("Frame", {
		AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, 0), Size = UDim2.new(1, 0, 0, 1),
		BackgroundColor3 = T.Stroke, BorderSizePixel = 0, Parent = tabBar,
	})
	local scroller = create("ScrollingFrame", {
		Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 0,
		ScrollingDirection = Enum.ScrollingDirection.X, CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.X, Parent = tabBar,
	})
	local row = create("Frame", {
		Position = UDim2.new(0, TAB_PAD, 0, 0), Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X,
		BackgroundTransparency = 1, Parent = scroller,
	})
	create("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, TAB_GAP),
		VerticalAlignment = Enum.VerticalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder, Parent = row,
	})
	local indicator = create("Frame", {
		Position = UDim2.new(0, TAB_PAD, 1, -3), Size = UDim2.new(0, 0, 0, 3), BackgroundColor3 = T.Accent,
		BorderSizePixel = 0, Parent = scroller,
	})
	corner(indicator, 2)

	local content = create("Frame", {
		Position = UDim2.new(0, 0, 0, HEAD), Size = UDim2.new(1, 0, 1, -HEAD),
		BackgroundTransparency = 1, ClipsDescendants = true, Parent = main,
	})

	local minimized = false
	function Window:SetVisibility(v)
		v = v and true or false
		Window.Visible = v
		if v then
			main.Visible = true
			tween(main, { GroupTransparency = 0, Size = UDim2.fromOffset(W, minimized and TOP or H) }, 0.4, Enum.EasingStyle.Back)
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

	local lastToggle = 0
	function Window:Toggle()
		local now = os.clock()
		if now - lastToggle < 0.4 then return end
		lastToggle = now
		Window:SetVisibility(not Window.Visible)
	end

	local launcher
	minBtn.MouseButton1Click:Connect(function() Window:SetMinimized(not minimized) end)
	closeBtn.MouseButton1Click:Connect(function()
		if launcher then
			Window:SetVisibility(false)
		else
			tween(main, { GroupTransparency = 1, Size = UDim2.fromOffset(W * 0.9, H * 0.9) }, 0.25)
			task.delay(0.27, function() Window:Destroy() end)
		end
	end)

	local toggleKey = settings.ToggleKey or Enum.KeyCode.RightShift
	connect(UserInputService.InputBegan, function(input, gp)
		if gp or UserInputService:GetFocusedTextBox() then return end
		if input.UserInputType ~= Enum.UserInputType.Keyboard then return end
		if input.KeyCode == Enum.KeyCode.Unknown or input.KeyCode ~= toggleKey then return end
		Window:Toggle()
	end)

	local function bindDrag(hit, onPos)
		local dragging = false
		hit.InputBegan:Connect(function(input)
			if isPress(input) then
				dragging = true
				onPos(input.Position)
			end
		end)
		connect(UserInputService.InputEnded, function(input)
			if isPress(input) then dragging = false end
		end)
		connect(UserInputService.InputChanged, function(input)
			if dragging and isMove(input) then onPos(input.Position) end
		end)
	end

	local pins = {}
	local pinCount = 0

	local function closeFloating(box, scale)
		tween(box, { GroupTransparency = 1 }, 0.2)
		tween(scale, { Scale = 0.9 }, 0.2)
		task.delay(0.22, function() box:Destroy() end)
	end

	function Window:PinToggle(toggle, name)
		if pins[toggle] then return end
		name = tostring(name or "Toggle")
		local textW = textWidth(name, 13, Enum.Font.GothamMedium)
		local width = math.clamp(math.ceil(textW) + 138, 176, 330)
		pinCount = pinCount + 1
		local box = create("CanvasGroup", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, ((pinCount - 1) % 4) * 26, 0, 70 + ((pinCount - 1) % 6) * 48),
			Size = UDim2.fromOffset(width, 40), BackgroundColor3 = T.Element, GroupTransparency = 1, ZIndex = 60,
			Parent = gui,
		})
		corner(box, 10)
		stroke(box, T.Stroke, 0.3)
		local scale = create("UIScale", { Scale = 0.9, Parent = box })
		create("TextLabel", {
			Position = UDim2.new(0, 38, 0, 0), Size = UDim2.new(1, -112, 1, 0), BackgroundTransparency = 1,
			Font = Enum.Font.GothamMedium, TextSize = 13, TextColor3 = T.Text, TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd, Text = name, Parent = box,
		})
		local sw = create("Frame", {
			AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -34, 0.5, 0), Size = UDim2.fromOffset(40, 20),
			BackgroundColor3 = T.Stroke, Parent = box,
		})
		corner(sw, 10)
		local knob = create("Frame", {
			AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 3, 0.5, 0), Size = UDim2.fromOffset(14, 14),
			BackgroundColor3 = Color3.new(1, 1, 1), Parent = sw,
		})
		corner(knob, 7)
		local closeBtn = create("TextButton", {
			AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0), Size = UDim2.fromOffset(20, 20),
			BackgroundColor3 = T.ElementHover, BackgroundTransparency = 1, Font = Enum.Font.GothamBold, TextSize = 17,
			TextColor3 = Color3.new(1, 1, 1), Text = "×", AutoButtonColor = false, Parent = box,
		})
		corner(closeBtn, 10)
		closeBtn.MouseEnter:Connect(function() tween(closeBtn, { BackgroundTransparency = 0 }, 0.15) end)
		closeBtn.MouseLeave:Connect(function() tween(closeBtn, { BackgroundTransparency = 1 }, 0.15) end)

		local function render(duration)
			local on = toggle.CurrentValue
			tween(sw, { BackgroundColor3 = on and T.Accent or T.Stroke }, duration)
			tween(knob, { Position = on and UDim2.new(0, 23, 0.5, 0) or UDim2.new(0, 3, 0.5, 0) }, duration, Enum.EasingStyle.Back)
		end
		render(0)
		local off = toggle:OnChanged(function() render(0.2) end)
		pins[toggle] = true

		local dragging, moved, dragStart, startPos = false, false, nil, nil

		local locked = false
		local lockBtn = create("TextButton", {
			AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 8, 0.5, 0), Size = UDim2.fromOffset(22, 22),
			BackgroundColor3 = T.ElementHover, BackgroundTransparency = 1, Text = "", AutoButtonColor = false, Parent = box,
		})
		corner(lockBtn, 6)
		local lockBody = create("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(11, 15), Size = UDim2.fromOffset(12, 9),
			BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, Parent = lockBtn,
		})
		corner(lockBody, 2)
		local shackle = create("Frame", {
			AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromOffset(14, 7), Size = UDim2.fromOffset(8, 9),
			Rotation = 25, BackgroundTransparency = 1, BorderSizePixel = 0, Parent = lockBtn,
		})
		corner(shackle, 4)
		local shackleStroke = create("UIStroke", { Color = Color3.new(1, 1, 1), Thickness = 2, Parent = shackle })
		local function renderLock(duration)
			if locked then
				tween(shackle, { Position = UDim2.fromOffset(11, 11), Rotation = 0 }, duration, Enum.EasingStyle.Back)
			else
				tween(shackle, { Position = UDim2.fromOffset(14, 7), Rotation = 25 }, duration, Enum.EasingStyle.Back)
			end
			local tint = locked and T.Accent or Color3.new(1, 1, 1)
			tween(lockBody, { BackgroundColor3 = tint }, duration)
			tween(shackleStroke, { Color = tint }, duration)
		end
		renderLock(0)
		lockBtn.MouseEnter:Connect(function() tween(lockBtn, { BackgroundTransparency = 0 }, 0.15) end)
		lockBtn.MouseLeave:Connect(function() tween(lockBtn, { BackgroundTransparency = 1 }, 0.15) end)
		lockBtn.MouseButton1Click:Connect(function()
			locked = not locked
			dragging = false
			renderLock(0.25)
		end)

		box.InputBegan:Connect(function(input)
			if isPress(input) and not dragging then
				dragging, moved = true, false
				dragStart = input.Position
				startPos = box.Position
			end
		end)
		connect(UserInputService.InputEnded, function(input)
			if dragging and isPress(input) then
				dragging = false
				if not moved then toggle:Set(not toggle.CurrentValue) end
			end
		end)
		connect(UserInputService.InputChanged, function(input)
			if dragging and isMove(input) then
				local d = input.Position - dragStart
				if d.Magnitude > 5 then moved = true end
				if moved and not locked then
					box.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
				end
			end
		end)
		closeBtn.MouseButton1Click:Connect(function()
			pins[toggle] = nil
			off()
			closeFloating(box, scale)
		end)

		tween(box, { GroupTransparency = 0 }, 0.3, Enum.EasingStyle.Sine)
		tween(scale, { Scale = 1 }, 0.35, Enum.EasingStyle.Back)
	end

	function Window:AskPin(toggle, name)
		if pins[toggle] then
			Window:Notify({ Title = tostring(name or "Toggle"), Content = "Already on your screen", Duration = 2.5 })
			return
		end
		if Window._popup and Window._popup.Parent then return end
		local pop = create("CanvasGroup", {
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.fromOffset(310, 134),
			BackgroundColor3 = T.Background, GroupTransparency = 1, ZIndex = 80, Parent = gui,
		})
		Window._popup = pop
		corner(pop, 12)
		stroke(pop, T.Accent, 0.3)
		local scale = create("UIScale", { Scale = 0.9, Parent = pop })
		create("TextLabel", {
			Position = UDim2.new(0, 16, 0, 14), Size = UDim2.new(1, -32, 0, 50), BackgroundTransparency = 1,
			Font = Enum.Font.GothamBold, TextSize = 15, TextColor3 = T.Text, TextWrapped = true,
			Text = "Do you want to display this toggle on your screen", Parent = pop,
		})
		local function button(text, x, bg, fg)
			local b = create("TextButton", {
				Position = UDim2.new(x, x == 0 and 16 or 6, 0, 84), Size = UDim2.new(0.5, -22, 0, 34),
				BackgroundColor3 = bg, Font = Enum.Font.GothamBold, TextSize = 14, TextColor3 = fg, Text = text,
				AutoButtonColor = false, Parent = pop,
			})
			corner(b, 8)
			local bs = create("UIScale", { Scale = 1, Parent = b })
			b.MouseEnter:Connect(function() tween(bs, { Scale = 1.05 }, 0.15, Enum.EasingStyle.Back) end)
			b.MouseLeave:Connect(function() tween(bs, { Scale = 1 }, 0.15) end)
			return b
		end
		local yes = button("Yes", 0, T.Accent, T.Background)
		local no = button("No", 0.5, T.Element, T.Text)
		local function close() closeFloating(pop, scale) end
		yes.MouseButton1Click:Connect(function()
			close()
			Window:PinToggle(toggle, name)
		end)
		no.MouseButton1Click:Connect(close)
		tween(pop, { GroupTransparency = 0 }, 0.25, Enum.EasingStyle.Sine)
		tween(scale, { Scale = 1 }, 0.3, Enum.EasingStyle.Back)
	end

	local switching = false
	local refreshCards = function() end

	local function recolor(map)
		for _, inst in ipairs(gui:GetDescendants()) do
			local props = colorProps(inst)
			if props then
				local goal
				for _, prop in ipairs(props) do
					local target = map[colorKey(inst[prop])]
					if target then
						goal = goal or {}
						goal[prop] = target
					end
				end
				if goal then tween(inst, goal, 0.5, Enum.EasingStyle.Quad) end
			end
		end
	end

	function Window:SetTheme(name)
		local target = Crow.Themes[name]
		if not target or name == Window.ThemeName or switching then return false end
		switching = true
		local map = {}
		for _, key in ipairs(THEME_KEYS) do map[colorKey(T[key])] = target[key] end
		for _, key in ipairs(THEME_KEYS) do T[key] = target[key] end
		T.Preview = target.Preview
		T.Dots = target.Dots == true
		tween(dotLayer, { GroupTransparency = T.Dots and 0 or 1 }, 0.6, Enum.EasingStyle.Sine)
		Window.ThemeName = name
		recolor(map)
		refreshCards()
		scheduleSave()
		task.delay(0.55, function() switching = false end)
		return true
	end

	Window.Flags.CrowStyle = {
		_Serialize = function() return Window.ThemeName end,
		_Deserialize = function(_, v)
			if type(v) == "string" then Window:SetTheme(v) end
		end,
	}

	local order = {}
	Window.Tabs = order
	local styleTab
	local userPicked = false

	local DIV_W = 2
	local divider = create("Frame", {
		Size = UDim2.fromOffset(DIV_W, 20), BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0,
		Visible = false, Parent = row,
	})
	corner(divider, 1)
	stroke(divider, T.Stroke, 0.35)

	local function relayout()
		local userCount = 0
		for i, t in ipairs(order) do
			t._button.LayoutOrder = i * 2
			if not t._default then userCount = userCount + 1 end
		end
		divider.Visible = userCount > 0 and userCount < #order
		divider.LayoutOrder = (userCount + 1) * 2 - 1
	end

	local function placeIndicator(tab, duration)
		if not tab then return end
		local x = TAB_PAD
		local crossed = false
		for _, t in ipairs(order) do
			if t._default and not crossed and divider.Visible then
				x = x + DIV_W + TAB_GAP
				crossed = true
			end
			if t == tab then
				tween(indicator, { Position = UDim2.new(0, x, 1, -3), Size = UDim2.new(0, t._w, 0, 3) },
					duration, Enum.EasingStyle.Quint)
				tween(scroller, { CanvasPosition = Vector2.new(math.max(0, x - 60), 0) }, duration)
				return
			end
			x = x + t._w + TAB_GAP
		end
	end

	local function selectTab(tab)
		if Window.ActiveTab == tab then return end
		local prev = Window.ActiveTab
		local direction = 1
		if prev then
			direction = (indexOf(order, tab) or 1) >= (indexOf(order, prev) or 1) and 1 or -1
		end
		for _, t in ipairs(order) do
			if t ~= tab then
				t._page.Visible = false
				tween(t._button, { BackgroundTransparency = 1 }, 0.2)
				tween(t._label, { TextColor3 = T.SubText }, 0.2)
				if t._icon then tween(t._icon, { ImageColor3 = T.SubText }, 0.2) end
			end
		end
		Window.ActiveTab = tab
		tab._page.Position = UDim2.new(0, 32 * direction, 0, 0)
		tab._page.Visible = true
		tween(tab._page, { Position = UDim2.new(0, 0, 0, 0) }, 0.35)
		tween(tab._label, { TextColor3 = T.Text }, 0.2)
		if tab._icon then tween(tab._icon, { ImageColor3 = T.Accent }, 0.2) end
		placeIndicator(tab, prev and 0.35 or 0)
	end

	local function attachElements(Tab, page)
		local count = 0
		local function add(class, props)
			count = count + 1
			props.Parent = page
			props.LayoutOrder = count
			return create(class, props)
		end

		local function newElement(height)
			local f = add("Frame", {
				Size = UDim2.new(1, 0, 0, height or 38), BackgroundColor3 = T.Element, ClipsDescendants = true,
			})
			corner(f, 8)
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
		return ctx
	end

	local function makeTab(name, icon, isDefault)
		local Tab = {}
		local textW = textWidth(name, 13, Enum.Font.GothamMedium)
		local textX = icon and 30 or 0
		local width = math.ceil(textW) + 28 + (icon and 20 or 0)
		local button = create("TextButton", {
			Size = UDim2.fromOffset(width, 28), BackgroundColor3 = T.Element, BackgroundTransparency = 1,
			Text = "", AutoButtonColor = false, Parent = row,
		})
		corner(button, 7)
		local iconLabel
		if icon then
			iconLabel = create("ImageLabel", {
				AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 10, 0.5, 0), Size = UDim2.fromOffset(16, 16),
				BackgroundTransparency = 1, ImageColor3 = T.SubText,
				Image = type(icon) == "number" and ("rbxassetid://" .. icon) or tostring(icon), Parent = button,
			})
		end
		local label = create("TextLabel", {
			Position = UDim2.new(0, textX, 0, 0), Size = UDim2.new(1, -textX, 1, 0), BackgroundTransparency = 1,
			Font = Enum.Font.GothamMedium, TextSize = 13, TextColor3 = T.SubText,
			TextXAlignment = icon and Enum.TextXAlignment.Left or Enum.TextXAlignment.Center,
			Text = tostring(name), Parent = button,
		})
		local page = create("ScrollingFrame", {
			Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, BorderSizePixel = 0, Visible = false,
			ScrollBarThickness = 3, ScrollBarImageColor3 = T.Accent, CanvasSize = UDim2.new(),
			AutomaticCanvasSize = Enum.AutomaticSize.Y, Parent = content,
		})
		create("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder, Parent = page })
		create("UIPadding", {
			PaddingTop = UDim.new(0, 12), PaddingBottom = UDim.new(0, 12),
			PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 14), Parent = page,
		})

		Tab._button, Tab._label, Tab._icon, Tab._page, Tab._w = button, label, iconLabel, page, width
		Tab._default = isDefault == true
		if Tab._default then
			table.insert(order, Tab)
		else
			local at = 1
			for _, t in ipairs(order) do
				if not t._default then at = at + 1 end
			end
			table.insert(order, at, Tab)
		end
		relayout()
		placeIndicator(Window.ActiveTab, 0)

		button.MouseEnter:Connect(function()
			if Window.ActiveTab ~= Tab then tween(button, { BackgroundTransparency = 0.6 }, 0.15) end
		end)
		button.MouseLeave:Connect(function()
			if Window.ActiveTab ~= Tab then tween(button, { BackgroundTransparency = 1 }, 0.15) end
		end)
		button.MouseButton1Click:Connect(function()
			userPicked = true
			selectTab(Tab)
		end)

		function Tab:Select()
			userPicked = true
			selectTab(Tab)
		end

		local ctx = attachElements(Tab, page)
		return Tab, ctx.add, ctx
	end

	function Window:CreateTab(name, icon)
		local Tab = makeTab(name, icon, false)
		if Window.ActiveTab == nil or (Window.ActiveTab._default and not userPicked) then
			selectTab(Tab)
		end
		return Tab
	end

	safely("style tab", function()
		local add
		styleTab, add = makeTab("Style", nil, true)
		Window.StyleTab = styleTab

		local head = add("Frame", { Size = UDim2.new(1, 0, 0, 40), BackgroundTransparency = 1 })
		create("TextLabel", {
			Position = UDim2.new(0, 2, 0, 0), Size = UDim2.new(1, -2, 0, 20), BackgroundTransparency = 1,
			Font = Enum.Font.GothamBold, TextSize = 12, TextColor3 = T.SubText,
			TextXAlignment = Enum.TextXAlignment.Left, Text = "STYLE", Parent = head,
		})
		create("TextLabel", {
			Position = UDim2.new(0, 2, 0, 18), Size = UDim2.new(1, -2, 0, 18), BackgroundTransparency = 1,
			Font = Enum.Font.Gotham, TextSize = 13, TextColor3 = T.SubText, TextXAlignment = Enum.TextXAlignment.Left,
			Text = "Pick a look for the whole window. It switches live.", Parent = head,
		})

		local grid = add("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1 })
		create("UIGridLayout", {
			CellSize = UDim2.new(0.5, -5, 0, 98), CellPadding = UDim2.new(0, 10, 0, 10),
			SortOrder = Enum.SortOrder.LayoutOrder, Parent = grid,
		})

		local cards = {}
		for i, name in ipairs(Crow.ThemeOrder) do
			local th = Crow.Themes[name]
			local card = create("Frame", { LayoutOrder = i, BackgroundColor3 = T.Element, Parent = grid })
			corner(card, 9)
			local cardStroke = stroke(card, T.Stroke, 0.3)
			local swatch = create("Frame", {
				Position = UDim2.new(0, 6, 0, 6), Size = UDim2.new(1, -12, 0, 50), BackgroundColor3 = Color3.new(1, 1, 1),
				BorderSizePixel = 0, Parent = card,
			})
			corner(swatch, 6)
			local gradient = create("UIGradient", {
				Color = ColorSequence.new(th.Preview[1], th.Preview[2]), Rotation = 20, Offset = Vector2.new(-0.3, 0),
				Parent = swatch,
			})
			TweenService:Create(gradient, TweenInfo.new(2.2 + i * 0.25, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
				{ Offset = Vector2.new(0.3, 0) }):Play()
			local tag = create("TextLabel", {
				AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -6, 0, 6), Size = UDim2.fromOffset(58, 18),
				BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 1, Font = Enum.Font.GothamBold,
				TextSize = 10, TextColor3 = Color3.new(1, 1, 1), TextTransparency = 1, Text = "ACTIVE", Parent = swatch,
			})
			corner(tag, 9)
			create("TextLabel", {
				Position = UDim2.new(0, 10, 0, 60), Size = UDim2.new(1, -20, 0, 16), BackgroundTransparency = 1,
				Font = Enum.Font.GothamBold, TextSize = 13, TextColor3 = T.Text, TextXAlignment = Enum.TextXAlignment.Left,
				Text = name, Parent = card,
			})
			local sub = create("TextLabel", {
				Position = UDim2.new(0, 10, 0, 77), Size = UDim2.new(1, -20, 0, 14), BackgroundTransparency = 1,
				Font = Enum.Font.Gotham, TextSize = 11, TextColor3 = T.SubText, TextXAlignment = Enum.TextXAlignment.Left,
				Text = "Tap to apply", Parent = card,
			})
			local hit = create("TextButton", {
				Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, Text = "", AutoButtonColor = false,
				ZIndex = 5, Parent = card,
			})
			hit.MouseEnter:Connect(function() tween(card, { BackgroundColor3 = T.ElementHover }, 0.15) end)
			hit.MouseLeave:Connect(function() tween(card, { BackgroundColor3 = T.Element }, 0.15) end)
			hit.MouseButton1Click:Connect(function() Window:SetTheme(name) end)
			cards[name] = { stroke = cardStroke, tag = tag, sub = sub, card = card }
		end

		refreshCards = function()
			for name, c in pairs(cards) do
				local active = name == Window.ThemeName
				tween(c.stroke, { Color = active and T.Accent or T.Stroke, Thickness = active and 2 or 1, Transparency = active and 0 or 0.3 }, 0.3)
				tween(c.tag, { BackgroundTransparency = active and 0.35 or 1, TextTransparency = active and 0 or 1 }, 0.3)
				c.sub.Text = active and "Active style" or "Tap to apply"
			end
		end
		refreshCards()
	end)

	local mainScale = create("UIScale", { Scale = 1, Parent = main })
	safely("settings tab", function()
		local LocalPlayer = Players.LocalPlayer
		local sTab, add, ctx = makeTab("Settings", nil, true)
		Window.SettingsTab = sTab
		local newElement, titleLabel, headerHit = ctx.newElement, ctx.titleLabel, ctx.headerHit

		local function sectionHeader(text)
			local f = add("Frame", { Size = UDim2.new(1, 0, 0, 26), BackgroundTransparency = 1 })
			create("TextLabel", {
				Position = UDim2.new(0, 2, 0, 0), Size = UDim2.new(1, -2, 1, -2), BackgroundTransparency = 1,
				Font = Enum.Font.GothamBold, TextSize = 12, TextColor3 = T.SubText,
				TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Bottom,
				Text = text, Parent = f,
			})
		end
		local function hint(text)
			local f = add("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1 })
			create("TextLabel", {
				Position = UDim2.new(0, 2, 0, 0), Size = UDim2.new(1, -4, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
				BackgroundTransparency = 1, Font = Enum.Font.Gotham, TextSize = 12, TextColor3 = T.SubText,
				TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, Text = text, Parent = f,
			})
		end

		local hiding = false
		local touched = {}
		local humanoids = {}
		local nameList = {}

		local function refreshNames()
			local list, seen = {}, {}
			if LocalPlayer then
				for _, n in ipairs({ LocalPlayer.Name, LocalPlayer.DisplayName }) do
					local low = type(n) == "string" and n:lower() or nil
					if low and #low >= 2 and not seen[low] and not ("hidden"):find(low, 1, true) then
						seen[low] = true
						list[#list + 1] = n
					end
				end
				table.sort(list, function(a, b) return #a > #b end)
			end
			nameList = list
		end

		local function scrub(text)
			local out, changed = text, false
			for _, n in ipairs(nameList) do
				local lowerN, lowerOut, i, pieces = n:lower(), out:lower(), 1, {}
				while true do
					local a, b = lowerOut:find(lowerN, i, true)
					if not a then break end
					pieces[#pieces + 1] = out:sub(i, a - 1)
					pieces[#pieces + 1] = "Hidden"
					i = b + 1
					changed = true
				end
				pieces[#pieces + 1] = out:sub(i)
				out = table.concat(pieces)
			end
			return out, changed
		end

		local function handle(obj)
			if touched[obj] or obj:IsDescendantOf(gui) then return end
			local text = obj.Text
			if text == "" then return end
			local new, changed = scrub(text)
			if not changed then return end
			local rec = { orig = text, shown = new }
			touched[obj] = rec
			rec.conn = obj:GetPropertyChangedSignal("Text"):Connect(function()
				if not hiding then return end
				local cur = obj.Text
				if cur == rec.shown then return end
				local t2, c2 = scrub(cur)
				rec.orig = cur
				if c2 then
					rec.shown = t2
					obj.Text = t2
				else
					rec.shown = nil
				end
			end)
			obj.Text = new
		end

		local function roots()
			local list = {}
			local okCore, core = pcall(function() return game:GetService("CoreGui") end)
			if okCore and core then list[#list + 1] = core end
			if LocalPlayer then
				local pg = LocalPlayer:FindFirstChildOfClass("PlayerGui")
				if pg then list[#list + 1] = pg end
			end
			return list
		end

		local function sweep()
			refreshNames()
			for _, root in ipairs(roots()) do
				local okList, all = pcall(function() return root:GetDescendants() end)
				if okList then
					for i, obj in ipairs(all) do
						if obj:IsA("TextLabel") or obj:IsA("TextButton") then pcall(handle, obj) end
						if i % 200 == 0 then task.wait() end
					end
				end
			end
		end

		local function hideHumanoid(char)
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			if hum and hiding then
				if humanoids[hum] == nil then humanoids[hum] = hum.DisplayName end
				hum.DisplayName = "Hidden"
			end
		end

		local function restoreAll()
			for obj, rec in pairs(touched) do
				if rec.conn then rec.conn:Disconnect() end
				if obj.Parent and rec.shown and obj.Text == rec.shown then obj.Text = rec.orig end
				touched[obj] = nil
			end
			for hum, original in pairs(humanoids) do
				if hum.Parent then hum.DisplayName = original end
				humanoids[hum] = nil
			end
		end

		local function applyHide(state)
			hiding = state
			if state then
				task.spawn(function()
					sweep()
					if LocalPlayer then hideHumanoid(LocalPlayer.Character) end
				end)
			else
				restoreAll()
			end
		end

		if LocalPlayer then
			connect(LocalPlayer.CharacterAdded, function(char)
				if not hiding then return end
				task.spawn(function()
					char:WaitForChild("Humanoid", 10)
					hideHumanoid(char)
				end)
			end)
		end
		task.spawn(function()
			while not destroyed do
				if hiding then pcall(sweep) end
				task.wait(3)
			end
		end)
		local baseDestroy = Window.Destroy
		function Window:Destroy()
			pcall(restoreAll)
			hiding = false
			baseDestroy(Window)
		end

		sectionHeader("SETTINGS")

		local hideEl = newElement(38)
		titleLabel(hideEl, "Hide username")
		local hideHit = headerHit(hideEl)
		local sw = create("Frame", {
			AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0), Size = UDim2.fromOffset(40, 20),
			BackgroundColor3 = T.Stroke, Parent = hideEl,
		})
		corner(sw, 10)
		local knob = create("Frame", {
			AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 3, 0.5, 0), Size = UDim2.fromOffset(14, 14),
			BackgroundColor3 = Color3.new(1, 1, 1), Parent = sw,
		})
		corner(knob, 7)
		local Hide = { CurrentValue = true, Type = "Toggle" }
		local function renderHide(duration)
			local on = Hide.CurrentValue
			tween(sw, { BackgroundColor3 = on and T.Accent or T.Stroke }, duration)
			tween(knob, { Position = on and UDim2.new(0, 23, 0.5, 0) or UDim2.new(0, 3, 0.5, 0) }, duration, Enum.EasingStyle.Back)
		end
		function Hide:Set(v)
			Hide.CurrentValue = v == true
			renderHide(0.2)
			applyHide(Hide.CurrentValue)
			scheduleSave()
		end
		function Hide:_Serialize() return Hide.CurrentValue end
		function Hide:_Deserialize(v) if type(v) == "boolean" then Hide:Set(v) end end
		hideHit.MouseButton1Click:Connect(function() Hide:Set(not Hide.CurrentValue) end)
		Window.Flags.HideUsername = Hide
		renderHide(0)
		applyHide(true)
		hint("Visual only. Replaces your username and display name with \"Hidden\" on your screen.")

		local minPct = 60
		local maxPct = math.floor(math.min(140, 100 * math.min((vp.X - 20) / W, (vp.Y - 20) / H)) / 5) * 5
		if maxPct < minPct + 5 then maxPct = minPct + 5 end

		local sizeEl = newElement(54)
		titleLabel(sizeEl, "UI size", -110)
		local sizeValue = create("TextLabel", {
			AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 0), Size = UDim2.new(0, 100, 0, 34),
			BackgroundTransparency = 1, Font = Enum.Font.Gotham, TextSize = 13, TextColor3 = T.SubText,
			TextXAlignment = Enum.TextXAlignment.Right, Text = "", Parent = sizeEl,
		})
		local bar = create("Frame", {
			Position = UDim2.new(0, 12, 0, 38), Size = UDim2.new(1, -24, 0, 6), BackgroundColor3 = T.Stroke, Parent = sizeEl,
		})
		corner(bar, 3)
		local fill = create("Frame", { Size = UDim2.new(0, 0, 1, 0), BackgroundColor3 = T.Accent, Parent = bar })
		corner(fill, 3)
		local thumb = create("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, 0, 0.5, 0), Size = UDim2.fromOffset(12, 12),
			BackgroundColor3 = Color3.new(1, 1, 1), Parent = fill,
		})
		corner(thumb, 6)
		local sizeHit = create("TextButton", {
			Position = UDim2.new(0, 0, 0, 30), Size = UDim2.new(1, 0, 0, 24), BackgroundTransparency = 1,
			Text = "", AutoButtonColor = false, ZIndex = 2, Parent = sizeEl,
		})
		local Size = { CurrentValue = math.min(100, maxPct), Type = "Slider" }
		local function renderSize(duration)
			local alpha = (Size.CurrentValue - minPct) / (maxPct - minPct)
			tween(fill, { Size = UDim2.new(alpha, 0, 1, 0) }, duration)
			sizeValue.Text = tostring(Size.CurrentValue) .. "%"
		end
		function Size:Set(v)
			v = tonumber(v)
			if not v then return end
			v = math.clamp(math.floor(v / 5 + 0.5) * 5, minPct, maxPct)
			local changed = v ~= Size.CurrentValue
			Size.CurrentValue = v
			renderSize(0.08)
			tween(mainScale, { Scale = v / 100 }, 0.15, Enum.EasingStyle.Quad)
			if changed then scheduleSave() end
		end
		function Size:_Serialize() return Size.CurrentValue end
		function Size:_Deserialize(v) Size:Set(v) end
		bindDrag(sizeHit, function(pos)
			local alpha = math.clamp((pos.X - bar.AbsolutePosition.X) / math.max(bar.AbsoluteSize.X, 1), 0, 1)
			Size:Set(minPct + (maxPct - minPct) * alpha)
		end)
		Window.Flags.UISize = Size
		renderSize(0)
		mainScale.Scale = Size.CurrentValue / 100

		local revertEl = newElement(0)
		revertEl.AutomaticSize = Enum.AutomaticSize.Y
		revertEl.Size = UDim2.new(1, 0, 0, 0)
		create("UIPadding", {
			PaddingTop = UDim.new(0, 10), PaddingBottom = UDim.new(0, 10),
			PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12), Parent = revertEl,
		})
		create("TextLabel", {
			Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1,
			Font = Enum.Font.GothamMedium, TextSize = 13, TextColor3 = T.Text, TextWrapped = true,
			TextXAlignment = Enum.TextXAlignment.Left, Text = "Say :Revert to place UI position to the centre",
			Parent = revertEl,
		})

		local function revertPosition()
			tween(main, { Position = UDim2.new(0.5, 0, 0.5, 0) }, 0.5, Enum.EasingStyle.Quint)
		end
		local function onChat(msg)
			if type(msg) ~= "string" then return end
			local trimmed = msg:lower():match("^%s*(.-)%s*$")
			if trimmed == ":revert" then revertPosition() end
		end
		if LocalPlayer then
			connect(LocalPlayer.Chatted, onChat)
			pcall(function()
				local tcs = game:GetService("TextChatService")
				connect(tcs.MessageReceived, function(message)
					local source = message.TextSource
					if source and source.UserId == LocalPlayer.UserId then onChat(message.Text) end
				end)
			end)
		end
	end)

	safely("launcher", function()
	if settings.Launcher ~= false then
		launcher = create("TextButton", {
			Name = "Launcher", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, 46, 0.5, 0),
			Size = UDim2.fromOffset(52, 52), BackgroundColor3 = T.Topbar, Text = "", AutoButtonColor = false,
			ZIndex = 50, Parent = gui,
		})
		corner(launcher, 26)
		stroke(launcher, T.Accent, 0.1).Thickness = 2
		local lscale = create("UIScale", { Scale = 0, Parent = launcher })
		local ring = create("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.new(1, 0, 1, 0),
			BackgroundTransparency = 1, ZIndex = 49, Parent = launcher,
		})
		corner(ring, 40)
		local ringStroke = create("UIStroke", { Color = T.Accent, Thickness = 2, Transparency = 0.3, Parent = ring })
		local pulse = TweenInfo.new(2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, -1, false, 0.5)
		TweenService:Create(ring, pulse, { Size = UDim2.new(1.7, 0, 1.7, 0) }):Play()
		TweenService:Create(ringStroke, pulse, { Transparency = 1 }):Play()
		local launcherText = create("TextLabel", {
			Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, Font = Enum.Font.GothamBlack, TextSize = 18,
			TextColor3 = T.Accent, Text = "CH", ZIndex = 51, Parent = launcher,
		})
		if logoId then
			local launcherLogo = create("ImageLabel", {
				AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.new(0.7, 0, 0.7, 0),
				BackgroundTransparency = 1, Image = logoImage(logoId), ScaleType = Enum.ScaleType.Fit,
				ImageTransparency = 1, ZIndex = 52, Parent = launcher,
			})
			task.spawn(function()
				local waited = 0
				while not launcherLogo.IsLoaded and waited < 5 and not destroyed do
					task.wait(0.1)
					waited = waited + 0.1
				end
				if launcherLogo.IsLoaded and not destroyed then
					launcherText.Visible = false
					tween(launcherLogo, { ImageTransparency = 0 }, 0.4)
				else
					launcherLogo:Destroy()
				end
			end)
		end

		local dragging, moved, dragStart, startPos = false, false, nil, nil
		launcher.MouseEnter:Connect(function()
			if not dragging then tween(lscale, { Scale = 1.1 }, 0.2, Enum.EasingStyle.Back) end
		end)
		launcher.MouseLeave:Connect(function()
			if not dragging then tween(lscale, { Scale = 1 }, 0.2) end
		end)
		launcher.InputBegan:Connect(function(input)
			if isPress(input) and not dragging then
				dragging, moved = true, false
				dragStart = input.Position
				startPos = launcher.Position
				tween(lscale, { Scale = 0.92 }, 0.1)
			end
		end)
		connect(UserInputService.InputEnded, function(input)
			if dragging and isPress(input) then
				dragging = false
				tween(lscale, { Scale = 1 }, 0.25, Enum.EasingStyle.Back)
				if not moved then Window:Toggle() end
			end
		end)
		connect(UserInputService.InputChanged, function(input)
			if dragging and isMove(input) then
				local d = input.Position - dragStart
				if d.Magnitude > 6 then moved = true end
				if moved then
					launcher.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X,
						startPos.Y.Scale, startPos.Y.Offset + d.Y)
				end
			end
		end)
		task.delay(0.6, function()
			if not destroyed then tween(lscale, { Scale = 1 }, 0.5, Enum.EasingStyle.Back) end
		end)
	end
	end)

	tween(main, { GroupTransparency = 0, Size = UDim2.fromOffset(W, H) }, 0.55, Enum.EasingStyle.Back)
	task.defer(function()
		if not destroyed and Window.ActiveTab == nil then selectTab(styleTab) end
	end)

	return Window
end

return Crow
