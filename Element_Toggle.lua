--!nocheck
-- Crow Hub element module: Toggle
-- Install: loadstring(game:HttpGet(thisFileUrl))()(Crow)   (Crow comes from CrowCore.lua)
return function(Crow)
	Crow:RegisterElement("Toggle", function(ctx, o)
		local T = ctx.Theme
		local add, newElement, titleLabel, headerHit, register = ctx.add, ctx.newElement, ctx.titleLabel, ctx.headerHit, ctx.register
		local scheduleSave, bindDrag, connect, fire = ctx.scheduleSave, ctx.bindDrag, ctx.connect, ctx.fire
		local tween, create, corner, stroke, esc = ctx.tween, ctx.create, ctx.corner, ctx.stroke, ctx.esc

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
		local function render(duration)
			local on = Toggle.CurrentValue
			tween(sw, { BackgroundColor3 = on and T.Accent or T.Stroke }, duration)
			tween(knob, { Position = on and UDim2.new(0, 23, 0.5, 0) or UDim2.new(0, 3, 0.5, 0) }, duration, Enum.EasingStyle.Back)
		end
		render(0)
		function Toggle:Set(v, silent)
			Toggle.CurrentValue = v == true
			render(0.2)
			if not silent then fire(o.Callback, Toggle.CurrentValue) end
			scheduleSave()
		end
		function Toggle:_Serialize() return Toggle.CurrentValue end
		function Toggle:_Deserialize(v) Toggle:Set(v == true) end
		hit.MouseButton1Click:Connect(function() Toggle:Set(not Toggle.CurrentValue) end)
		register(o.Flag, Toggle)
		return Toggle
	end)
end
