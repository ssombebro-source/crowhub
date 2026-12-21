return function(Crow)
	Crow:RegisterElement("Toggle", function(ctx, o)
		local T = ctx.Theme
		local newElement, titleLabel, headerHit, register = ctx.newElement, ctx.titleLabel, ctx.headerHit, ctx.register
		local scheduleSave, fire, connect = ctx.scheduleSave, ctx.fire, ctx.connect
		local tween, create, corner = ctx.tween, ctx.create, ctx.corner
		local UserInputService = game:GetService("UserInputService")

		o = o or {}
		local el = newElement(38)
		titleLabel(el, o.Name)
		local hit = headerHit(el)
		local sw = create("Frame", {
			AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0), Size = UDim2.fromOffset(40, 20),
			BackgroundColor3 = T.Stroke, Parent = el,
		})
		corner(sw, 10)
		local knob = create("Frame", {
			AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 3, 0.5, 0), Size = UDim2.fromOffset(14, 14),
			BackgroundColor3 = Color3.new(1, 1, 1), Parent = sw,
		})
		corner(knob, 7)

		local Toggle = { CurrentValue = o.CurrentValue == true, Type = "Toggle" }
		local listeners = {}
		local function render(duration)
			local on = Toggle.CurrentValue
			tween(sw, { BackgroundColor3 = on and T.Accent or T.Stroke }, duration)
			tween(knob, { Position = on and UDim2.new(0, 23, 0.5, 0) or UDim2.new(0, 3, 0.5, 0) }, duration, Enum.EasingStyle.Back)
		end
		render(0)
		function Toggle:Set(v, silent)
			Toggle.CurrentValue = v == true
			render(0.2)
			for _, f in ipairs(listeners) do pcall(f, Toggle.CurrentValue) end
			if not silent then fire(o.Callback, Toggle.CurrentValue) end
			scheduleSave()
		end
		function Toggle:OnChanged(fn)
			listeners[#listeners + 1] = fn
			return function()
				for i, f in ipairs(listeners) do
					if f == fn then
						table.remove(listeners, i)
						break
					end
				end
			end
		end
		function Toggle:_Serialize() return Toggle.CurrentValue end
		function Toggle:_Deserialize(v) Toggle:Set(v == true) end

		local pressed, suppress, token = false, false, 0
		hit.InputBegan:Connect(function(input)
			local kind = input.UserInputType
			if kind == Enum.UserInputType.MouseButton1 or kind == Enum.UserInputType.Touch then
				pressed, suppress = true, false
				token = token + 1
				local mine = token
				task.delay(0.6, function()
					if pressed and mine == token then
						suppress = true
						ctx.Window:AskPin(Toggle, o.Name)
					end
				end)
			end
		end)
		connect(UserInputService.InputEnded, function(input)
			local kind = input.UserInputType
			if kind == Enum.UserInputType.MouseButton1 or kind == Enum.UserInputType.Touch then
				pressed = false
				token = token + 1
			end
		end)
		hit.MouseButton1Click:Connect(function()
			if suppress then
				suppress = false
				return
			end
			Toggle:Set(not Toggle.CurrentValue)
		end)
		register(o.Flag, Toggle)
		return Toggle
	end)
end
