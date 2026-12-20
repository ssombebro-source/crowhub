--!nocheck
-- Crow Hub element module: Keybind
-- Install: loadstring(game:HttpGet(thisFileUrl))()(Crow)   (Crow comes from CrowCore.lua)
return function(Crow)
	Crow:RegisterElement("Keybind", function(ctx, o)
		local T = ctx.Theme
		local add, newElement, titleLabel, headerHit, register = ctx.add, ctx.newElement, ctx.titleLabel, ctx.headerHit, ctx.register
		local scheduleSave, bindDrag, connect, fire = ctx.scheduleSave, ctx.bindDrag, ctx.connect, ctx.fire
		local tween, create, corner, stroke, esc = ctx.tween, ctx.create, ctx.corner, ctx.stroke, ctx.esc
		local UserInputService = game:GetService("UserInputService")

		o = o or {}
		local el = newElement(38)
		titleLabel(el, o.Name, -120)
		local btn = create("TextButton", {
			AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0), Size = UDim2.fromOffset(90, 24),
			BackgroundColor3 = T.Background, Font = Enum.Font.GothamMedium, TextSize = 12, TextColor3 = T.Text,
			AutoButtonColor = false, Text = "", Parent = el,
		})
		corner(btn, 5)
		local btnStroke = stroke(btn, T.Stroke, 0.3)

		local Keybind = { CurrentKeybind = "None", Type = "Keybind" }
		local listening, held = false, false
		local function render()
			btn.Text = listening and "..." or Keybind.CurrentKeybind
			tween(btnStroke, { Color = listening and T.Accent or T.Stroke, Transparency = listening and 0 or 0.3 }, 0.15)
		end
		local function keyEnum()
			local ok, k = pcall(function() return Enum.KeyCode[Keybind.CurrentKeybind] end)
			if ok then return k end
			return nil
		end
		function Keybind:Set(name)
			name = tostring(name or "None")
			local ok = pcall(function() return Enum.KeyCode[name] end)
			if name ~= "None" and not ok then return end
			Keybind.CurrentKeybind = name
			render()
			scheduleSave()
		end
		if o.CurrentKeybind then
			local n = tostring(o.CurrentKeybind)
			if pcall(function() return Enum.KeyCode[n] end) then Keybind.CurrentKeybind = n end
		end
		render()

		btn.MouseButton1Click:Connect(function()
			listening = true
			render()
		end)
		connect(UserInputService.InputBegan, function(input, gp)
			if input.UserInputType ~= Enum.UserInputType.Keyboard then return end
			if listening then
				listening = false
				if input.KeyCode == Enum.KeyCode.Backspace then
					Keybind:Set("None")
				elseif input.KeyCode ~= Enum.KeyCode.Escape and input.KeyCode ~= Enum.KeyCode.Unknown then
					Keybind:Set(input.KeyCode.Name)
				end
				render()
				return
			end
			if gp or UserInputService:GetFocusedTextBox() then return end
			local k = keyEnum()
			if k and input.KeyCode == k then
				if o.HoldToInteract then
					held = true
					fire(o.Callback, true)
				else
					fire(o.Callback)
				end
			end
		end)
		connect(UserInputService.InputEnded, function(input)
			if not (o.HoldToInteract and held) then return end
			local k = keyEnum()
			if k and input.KeyCode == k then
				held = false
				fire(o.Callback, false)
			end
		end)
		function Keybind:_Serialize() return Keybind.CurrentKeybind end
		function Keybind:_Deserialize(v) Keybind:Set(v) end
		register(o.Flag, Keybind)
		return Keybind
	end)
end
