--!nocheck
-- Crow Hub element module: Section
-- Install: loadstring(game:HttpGet(thisFileUrl))()(Crow)   (Crow comes from CrowCore.lua)
return function(Crow)
	Crow:RegisterElement("Section", function(ctx, text)
		local T = ctx.Theme
		local add, newElement, titleLabel, headerHit, register = ctx.add, ctx.newElement, ctx.titleLabel, ctx.headerHit, ctx.register
		local scheduleSave, bindDrag, connect, fire = ctx.scheduleSave, ctx.bindDrag, ctx.connect, ctx.fire
		local tween, create, corner, stroke, esc = ctx.tween, ctx.create, ctx.corner, ctx.stroke, ctx.esc

		local f = add("Frame", { Size = UDim2.new(1, 0, 0, 26), BackgroundTransparency = 1 })
		local l = create("TextLabel", {
			Position = UDim2.new(0, 2, 0, 0), Size = UDim2.new(1, -2, 1, -2), BackgroundTransparency = 1,
			Font = Enum.Font.GothamBold, TextSize = 12, TextColor3 = T.SubText,
			TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Bottom,
			Text = string.upper(tostring(text or "")), Parent = f,
		})
		local S = {}
		function S:Set(t) l.Text = string.upper(tostring(t)) end
		return S
	end)
end
