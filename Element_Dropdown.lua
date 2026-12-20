--!nocheck
-- Crow Hub element module: Dropdown
-- Install: loadstring(game:HttpGet(thisFileUrl))()(Crow)   (Crow comes from CrowCore.lua)
return function(Crow)
	Crow:RegisterElement("Dropdown", function(ctx, o)
		local T = ctx.Theme
		local add, newElement, titleLabel, headerHit, register = ctx.add, ctx.newElement, ctx.titleLabel, ctx.headerHit, ctx.register
		local scheduleSave, bindDrag, connect, fire = ctx.scheduleSave, ctx.bindDrag, ctx.connect, ctx.fire
		local tween, create, corner, stroke, esc = ctx.tween, ctx.create, ctx.corner, ctx.stroke, ctx.esc

		o = o or {}
		local options = {}
		for _, v in ipairs(o.Options or {}) do table.insert(options, tostring(v)) end
		local multi = o.MultipleOptions == true
		local selected = {}
		local open = false

		local el = newElement(38)
		titleLabel(el, o.Name, -190)
		local hit = headerHit(el)
		local valueLabel = create("TextLabel", {
			AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -32, 0, 0), Size = UDim2.new(0, 150, 0, 38),
			BackgroundTransparency = 1, Font = Enum.Font.Gotham, TextSize = 13, TextColor3 = T.SubText,
			TextXAlignment = Enum.TextXAlignment.Right, TextTruncate = Enum.TextTruncate.AtEnd, Text = "None", Parent = el,
		})
		local arrow = create("TextLabel", {
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -16, 0, 19), Size = UDim2.fromOffset(14, 14),
			BackgroundTransparency = 1, Font = Enum.Font.GothamBold, TextSize = 14, TextColor3 = T.SubText,
			Text = ">", Parent = el,
		})
		local list = create("ScrollingFrame", {
			Position = UDim2.new(0, 8, 0, 42), Size = UDim2.new(1, -16, 0, 0), BackgroundTransparency = 1,
			BorderSizePixel = 0, ScrollBarThickness = 3, ScrollBarImageColor3 = T.Accent,
			CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, Parent = el,
		})
		create("UIListLayout", { Padding = UDim.new(0, 3), SortOrder = Enum.SortOrder.LayoutOrder, Parent = list })

		local function listHeight() return math.min(#options, 5) * 29 end
		local function setOpen(state)
			open = state
			list.Size = UDim2.new(1, -16, 0, listHeight())
			tween(arrow, { Rotation = open and 90 or 0 }, 0.2)
			tween(el, { Size = UDim2.new(1, 0, 0, open and (38 + 4 + listHeight() + 8) or 38) }, 0.25)
		end
		local function currentList()
			local r = {}
			for _, n in ipairs(options) do
				if selected[n] then r[#r + 1] = n end
			end
			return r
		end
		local Dropdown = { Type = "Dropdown" }
		local function updateText()
			local l = currentList()
			Dropdown.CurrentOption = l
			valueLabel.Text = (#l == 0) and "None" or table.concat(l, ", ")
		end
		local rebuild
		local function commit()
			updateText()
			rebuild()
			fire(o.Callback, currentList())
			scheduleSave()
		end
		rebuild = function()
			for _, c in ipairs(list:GetChildren()) do
				if c:IsA("TextButton") then c:Destroy() end
			end
			for i, name in ipairs(options) do
				local on = selected[name] == true
				local b = create("TextButton", {
					LayoutOrder = i, Size = UDim2.new(1, -6, 0, 26), AutoButtonColor = false,
					BackgroundColor3 = on and T.Accent or T.Background, BackgroundTransparency = on and 0.55 or 0,
					Font = Enum.Font.Gotham, TextSize = 13, TextColor3 = on and T.Text or T.SubText,
					Text = name, TextTruncate = Enum.TextTruncate.AtEnd, Parent = list,
				})
				corner(b, 5)
				b.MouseButton1Click:Connect(function()
					if multi then
						selected[name] = (not selected[name]) or nil
					else
						selected = { [name] = true }
						setOpen(false)
					end
					commit()
				end)
			end
		end

		function Dropdown:Set(value, silent)
			local want = type(value) == "table" and value or { value }
			selected = {}
			for _, v in ipairs(want) do
				local name = tostring(v)
				if table.find(options, name) then
					selected[name] = true
					if not multi then break end
				end
			end
			updateText()
			rebuild()
			if not silent then fire(o.Callback, currentList()) end
			scheduleSave()
		end
		function Dropdown:Refresh(newOptions)
			options = {}
			for _, v in ipairs(newOptions or {}) do table.insert(options, tostring(v)) end
			for name in pairs(selected) do
				if not table.find(options, name) then selected[name] = nil end
			end
			updateText()
			rebuild()
			if open then setOpen(true) end
		end
		function Dropdown:_Serialize() return currentList() end
		function Dropdown:_Deserialize(v) Dropdown:Set(v) end

		do
			local initial = o.CurrentOption
			if initial ~= nil then
				local want = type(initial) == "table" and initial or { initial }
				for _, v in ipairs(want) do
					local name = tostring(v)
					if table.find(options, name) then
						selected[name] = true
						if not multi then break end
					end
				end
			end
		end
		updateText()
		rebuild()
		hit.MouseButton1Click:Connect(function() setOpen(not open) end)
		register(o.Flag, Dropdown)
		return Dropdown
	end)
end
