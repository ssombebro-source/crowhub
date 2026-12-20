--!nocheck
-- Crow Hub element module: Slider
-- Install: loadstring(game:HttpGet(thisFileUrl))()(Crow)   (Crow comes from CrowCore.lua)
return function(Crow)
	Crow:RegisterElement("Slider", function(ctx, o)
		local T = ctx.Theme
		local add, newElement, titleLabel, headerHit, register = ctx.add, ctx.newElement, ctx.titleLabel, ctx.headerHit, ctx.register
		local scheduleSave, bindDrag, connect, fire = ctx.scheduleSave, ctx.bindDrag, ctx.connect, ctx.fire
		local tween, create, corner, stroke, esc = ctx.tween, ctx.create, ctx.corner, ctx.stroke, ctx.esc

		o = o or {}
		local range = o.Range or { 0, 100 }
		local minV, maxV = range[1], range[2]
		local inc = (o.Increment and o.Increment > 0) and o.Increment or 1
		local suffix = o.Suffix and (" " .. o.Suffix) or ""
		local el = newElement(54)
		titleLabel(el, o.Name, -110)
		local valueLabel = create("TextLabel", {
			AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 0), Size = UDim2.new(0, 100, 0, 34),
			BackgroundTransparency = 1, Font = Enum.Font.Gotham, TextSize = 13, TextColor3 = T.SubText,
			TextXAlignment = Enum.TextXAlignment.Right, Text = "", Parent = el,
		})
		local bar = create("Frame", {
			Position = UDim2.new(0, 12, 0, 38), Size = UDim2.new(1, -24, 0, 6), BackgroundColor3 = T.Stroke, Parent = el,
		})
		corner(bar, 3)
		local fill = create("Frame", { Size = UDim2.new(0, 0, 1, 0), BackgroundColor3 = T.Accent, Parent = bar })
		corner(fill, 3)
		local dot = create("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, 0, 0.5, 0), Size = UDim2.fromOffset(12, 12),
			BackgroundColor3 = Color3.new(1, 1, 1), Parent = fill,
		})
		corner(dot, 6)
		local hit = create("TextButton", {
			Position = UDim2.new(0, 0, 0, 30), Size = UDim2.new(1, 0, 0, 24), BackgroundTransparency = 1,
			Text = "", AutoButtonColor = false, ZIndex = 2, Parent = el,
		})

		local Slider = { CurrentValue = minV, Type = "Slider" }
		local function snap(v)
			v = math.clamp(v, minV, maxV)
			v = math.floor((v - minV) / inc + 0.5) * inc + minV
			v = math.clamp(v, minV, maxV)
			return tonumber(string.format("%.6f", v))
		end
		local function render(duration)
			local alpha = (maxV > minV) and ((Slider.CurrentValue - minV) / (maxV - minV)) or 0
			tween(fill, { Size = UDim2.new(alpha, 0, 1, 0) }, duration)
			valueLabel.Text = tostring(Slider.CurrentValue) .. suffix
		end
		function Slider:Set(v, silent)
			v = tonumber(v)
			if not v then return end
			v = snap(v)
			local changed = v ~= Slider.CurrentValue
			Slider.CurrentValue = v
			render(0.08)
			if changed and not silent then fire(o.Callback, v) end
			if changed then scheduleSave() end
		end
		Slider.CurrentValue = snap(o.CurrentValue or minV)
		render(0)
		function Slider:_Serialize() return Slider.CurrentValue end
		function Slider:_Deserialize(v) Slider:Set(v) end

		bindDrag(hit, function(pos)
			local alpha = math.clamp((pos.X - bar.AbsolutePosition.X) / math.max(bar.AbsoluteSize.X, 1), 0, 1)
			Slider:Set(minV + (maxV - minV) * alpha)
		end)
		register(o.Flag, Slider)
		return Slider
	end)
end
