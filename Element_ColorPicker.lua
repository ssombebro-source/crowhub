--!nocheck
-- Crow Hub element module: ColorPicker
-- Install: loadstring(game:HttpGet(thisFileUrl))()(Crow)   (Crow comes from CrowCore.lua)
return function(Crow)
	Crow:RegisterElement("ColorPicker", function(ctx, o)
		local T = ctx.Theme
		local add, newElement, titleLabel, headerHit, register = ctx.add, ctx.newElement, ctx.titleLabel, ctx.headerHit, ctx.register
		local scheduleSave, bindDrag, connect, fire = ctx.scheduleSave, ctx.bindDrag, ctx.connect, ctx.fire
		local tween, create, corner, stroke, esc = ctx.tween, ctx.create, ctx.corner, ctx.stroke, ctx.esc

		o = o or {}
		local el = newElement(38)
		titleLabel(el, o.Name, -70)
		local hit = headerHit(el)
		local preview = create("Frame", {
			AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0, 19), Size = UDim2.fromOffset(34, 18),
			BackgroundColor3 = Color3.new(1, 1, 1), Parent = el,
		})
		corner(preview, 4)
		stroke(preview, T.Stroke, 0.2)

		local body = create("Frame", {
			Position = UDim2.new(0, 12, 0, 46), Size = UDim2.new(1, -24, 0, 110), BackgroundTransparency = 1, Parent = el,
		})
		local sv = create("Frame", {
			Size = UDim2.new(1, -30, 1, 0), BackgroundColor3 = Color3.new(1, 0, 0), ClipsDescendants = true, Parent = body,
		})
		corner(sv, 4)
		local white = create("Frame", { Size = UDim2.new(1, 0, 1, 0), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, Parent = sv })
		create("UIGradient", { Transparency = NumberSequence.new(0, 1), Parent = white })
		local black = create("Frame", { Size = UDim2.new(1, 0, 1, 0), BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, Parent = sv })
		create("UIGradient", { Rotation = 90, Transparency = NumberSequence.new(1, 0), Parent = black })
		local svCursor = create("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(10, 10), BackgroundTransparency = 1, Parent = sv,
		})
		corner(svCursor, 5)
		create("UIStroke", { Color = Color3.new(1, 1, 1), Thickness = 2, Parent = svCursor })
		local svHit = create("TextButton", { Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, Text = "", ZIndex = 3, Parent = sv })

		local hueBar = create("Frame", {
			Position = UDim2.new(1, -18, 0, 0), Size = UDim2.new(0, 18, 1, 0), BackgroundColor3 = Color3.new(1, 1, 1), Parent = body,
		})
		corner(hueBar, 4)
		local keys = {}
		for i = 0, 6 do keys[#keys + 1] = ColorSequenceKeypoint.new(i / 6, Color3.fromHSV(math.min(i / 6, 0.999), 1, 1)) end
		create("UIGradient", { Rotation = 90, Color = ColorSequence.new(keys), Parent = hueBar })
		local hueCursor = create("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.new(1, 4, 0, 4), BackgroundColor3 = Color3.new(1, 1, 1), Parent = hueBar,
		})
		corner(hueCursor, 2)
		local hueHit = create("TextButton", { Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, Text = "", ZIndex = 3, Parent = hueBar })

		local ColorPicker = { Type = "ColorPicker" }
		local h, s, v = Color3.toHSV(o.Color or Color3.new(1, 1, 1))
		local open = false

		local function apply(notify)
			local c = Color3.fromHSV(h, s, v)
			ColorPicker.Color = c
			sv.BackgroundColor3 = Color3.fromHSV(h, 1, 1)
			preview.BackgroundColor3 = c
			svCursor.Position = UDim2.new(s, 0, 1 - v, 0)
			hueCursor.Position = UDim2.new(0.5, 0, h, 0)
			if notify then
				fire(o.Callback, c)
				scheduleSave()
			end
		end
		apply(false)

		bindDrag(svHit, function(pos)
			s = math.clamp((pos.X - sv.AbsolutePosition.X) / math.max(sv.AbsoluteSize.X, 1), 0, 1)
			v = 1 - math.clamp((pos.Y - sv.AbsolutePosition.Y) / math.max(sv.AbsoluteSize.Y, 1), 0, 1)
			apply(true)
		end)
		bindDrag(hueHit, function(pos)
			h = math.clamp((pos.Y - hueBar.AbsolutePosition.Y) / math.max(hueBar.AbsoluteSize.Y, 1), 0, 0.999)
			apply(true)
		end)
		hit.MouseButton1Click:Connect(function()
			open = not open
			tween(el, { Size = UDim2.new(1, 0, 0, open and 166 or 38) }, 0.25)
		end)

		function ColorPicker:Set(color, silent)
			if typeof(color) ~= "Color3" then return end
			h, s, v = Color3.toHSV(color)
			apply(not silent)
		end
		function ColorPicker:_Serialize()
			local c = ColorPicker.Color
			return { math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5) }
		end
		function ColorPicker:_Deserialize(t)
			if type(t) == "table" and #t == 3 then
				ColorPicker:Set(Color3.fromRGB(t[1], t[2], t[3]))
			end
		end
		register(o.Flag, ColorPicker)
		return ColorPicker
	end)
end
