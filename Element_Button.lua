--!nocheck
-- Crow Hub element module: Button
-- Install: loadstring(game:HttpGet(thisFileUrl))()(Crow)   (Crow comes from CrowCore.lua)
return function(Crow)
	Crow:RegisterElement("Button", function(ctx, o)
		local T = ctx.Theme
		local add, newElement, titleLabel, headerHit, register = ctx.add, ctx.newElement, ctx.titleLabel, ctx.headerHit, ctx.register
		local scheduleSave, bindDrag, connect, fire = ctx.scheduleSave, ctx.bindDrag, ctx.connect, ctx.fire
		local tween, create, corner, stroke, esc = ctx.tween, ctx.create, ctx.corner, ctx.stroke, ctx.esc

		o = o or {}
		local el = newElement(38)
		local title = titleLabel(el, o.Name)
		local hit = headerHit(el)
		local B = {}
		hit.MouseButton1Click:Connect(function()
			tween(el, { BackgroundColor3 = T.Accent }, 0.08)
			task.delay(0.1, function()
				if el.Parent then tween(el, { BackgroundColor3 = T.ElementHover }, 0.3) end
			end)
			fire(o.Callback)
		end)
		function B:Set(name) title.Text = tostring(name) end
		return B
	end)
end
