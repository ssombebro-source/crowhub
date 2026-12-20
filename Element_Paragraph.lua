--!nocheck
-- Crow Hub element module: Paragraph
-- Install: loadstring(game:HttpGet(thisFileUrl))()(Crow)   (Crow comes from CrowCore.lua)
return function(Crow)
	Crow:RegisterElement("Paragraph", function(ctx, o)
		local T = ctx.Theme
		local add, newElement, titleLabel, headerHit, register = ctx.add, ctx.newElement, ctx.titleLabel, ctx.headerHit, ctx.register
		local scheduleSave, bindDrag, connect, fire = ctx.scheduleSave, ctx.bindDrag, ctx.connect, ctx.fire
		local tween, create, corner, stroke, esc = ctx.tween, ctx.create, ctx.corner, ctx.stroke, ctx.esc

		o = o or {}
		local el = newElement(0)
		el.AutomaticSize = Enum.AutomaticSize.Y
		el.Size = UDim2.new(1, 0, 0, 0)
		create("UIPadding", {
			PaddingTop = UDim.new(0, 10), PaddingBottom = UDim.new(0, 10),
			PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12), Parent = el,
		})
		local l = create("TextLabel", {
			Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1,
			Font = Enum.Font.Gotham, TextSize = 13, TextColor3 = T.SubText, RichText = true, TextWrapped = true,
			TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, Parent = el,
		})
		local P = {}
		function P:Set(n)
			n = n or {}
			l.Text = string.format('<font color="#%s"><b>%s</b></font>\n%s',
				T.Text:ToHex(), esc(n.Title or ""), esc(n.Content or ""))
		end
		P:Set(o)
		return P
	end)
end
