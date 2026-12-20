--!nocheck
-- Crow Hub element module: Input
-- Install: loadstring(game:HttpGet(thisFileUrl))()(Crow)   (Crow comes from CrowCore.lua)
return function(Crow)
	Crow:RegisterElement("Input", function(ctx, o)
		local T = ctx.Theme
		local add, newElement, titleLabel, headerHit, register = ctx.add, ctx.newElement, ctx.titleLabel, ctx.headerHit, ctx.register
		local scheduleSave, bindDrag, connect, fire = ctx.scheduleSave, ctx.bindDrag, ctx.connect, ctx.fire
		local tween, create, corner, stroke, esc = ctx.tween, ctx.create, ctx.corner, ctx.stroke, ctx.esc

		o = o or {}
		local el = newElement(38)
		titleLabel(el, o.Name, -170)
		local box = create("TextBox", {
			AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0), Size = UDim2.fromOffset(150, 24),
			BackgroundColor3 = T.Background, Font = Enum.Font.Gotham, TextSize = 13, TextColor3 = T.Text,
			PlaceholderText = o.PlaceholderText or "", PlaceholderColor3 = T.SubText, ClearTextOnFocus = false,
			Text = "", TextTruncate = Enum.TextTruncate.AtEnd, Parent = el,
		})
		corner(box, 5)
		local boxStroke = stroke(box, T.Stroke, 0.3)
		box.Focused:Connect(function() tween(boxStroke, { Color = T.Accent, Transparency = 0 }, 0.15) end)

		local Input = { CurrentValue = "", Type = "Input" }
		function Input:Set(text, silent)
			text = tostring(text or "")
			Input.CurrentValue = text
			box.Text = text
			if not silent then fire(o.Callback, text) end
			scheduleSave()
		end
		box.FocusLost:Connect(function()
			tween(boxStroke, { Color = T.Stroke, Transparency = 0.3 }, 0.15)
			Input.CurrentValue = box.Text
			fire(o.Callback, box.Text)
			scheduleSave()
			if o.RemoveTextAfterFocusLost then box.Text = "" end
		end)
		if o.CurrentValue then
			Input.CurrentValue = tostring(o.CurrentValue)
			box.Text = Input.CurrentValue
		end
		function Input:_Serialize() return Input.CurrentValue end
		function Input:_Deserialize(v) Input:Set(v) end
		register(o.Flag, Input)
		return Input
	end)
end
