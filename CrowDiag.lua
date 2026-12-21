--!nocheck
--[[
	Crow Hub diagnostic. Run this in the executor (Xeno or any other) and send back the printed report.
	It only checks what Crow Hub relies on. It changes nothing and cleans up after itself.

	loadstring(game:HttpGet("https://raw.githubusercontent.com/YOUR_USERNAME/crowhub/main/CrowDiag.lua"))()
]]
local lines = {}
local function report(name, ok, note)
	lines[#lines + 1] = string.format("[%s] %s%s", ok and "OK  " or "FAIL", name, note and (" - " .. tostring(note)) or "")
end
local function try(name, fn)
	local ok, res = pcall(fn)
	report(name, ok and res ~= false, (not ok) and res or nil)
end
local function has(name, v) report("global " .. name, type(v) == "function") end

has("loadstring", loadstring)
try("game:HttpGet", function() return type(game.HttpGet) == "function" end)
has("gethui", gethui)
has("writefile", writefile)
has("readfile", readfile)
has("isfile", isfile)
has("isfolder", isfolder)
has("makefolder", makefolder)
has("request/http_request", request or http_request or (type(syn) == "table" and syn.request))
has("setclipboard", setclipboard)

local holder
try("GUI parent (gethui or CoreGui)", function()
	local g = Instance.new("ScreenGui")
	g.Parent = (type(gethui) == "function" and gethui()) or game:GetService("CoreGui")
	holder = g
	return g.Parent ~= nil
end)
try("PlayerGui fallback", function()
	local g = Instance.new("ScreenGui")
	g.Parent = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui", 5)
	local ok = g.Parent ~= nil
	g:Destroy()
	return ok
end)
local parent = holder or Instance.new("ScreenGui")
for _, class in ipairs({ "CanvasGroup", "UIGradient", "UIScale", "UIStroke", "UICorner", "UIListLayout", "UIGridLayout", "ScrollingFrame" }) do
	try("create " .. class, function()
		local i = Instance.new(class)
		i.Parent = parent
		i:Destroy()
		return true
	end)
end
try("TextService:GetTextSize", function()
	return game:GetService("TextService"):GetTextSize("Crow", 13, Enum.Font.GothamMedium, Vector2.new(400, 30)).X > 0
end)
try("TweenService tween", function()
	local f = Instance.new("Frame")
	f.Parent = parent
	game:GetService("TweenService"):Create(f, TweenInfo.new(0.1), { BackgroundTransparency = 0.5 }):Play()
	f:Destroy()
	return true
end)
try("Random + os.clock + task", function() return Random.new():NextNumber() >= 0 and os.clock() > 0 and type(task.spawn) == "function" end)
try("UserInputService InputBegan/InputEnded", function()
	local u = game:GetService("UserInputService")
	local a = u.InputBegan:Connect(function() end)
	local b = u.InputEnded:Connect(function() end)
	a:Disconnect()
	b:Disconnect()
	return true
end)
try("Player.Chatted", function()
	local c = game:GetService("Players").LocalPlayer.Chatted:Connect(function() end)
	c:Disconnect()
	return true
end)
try("TextChatService.MessageReceived", function()
	local c = game:GetService("TextChatService").MessageReceived:Connect(function() end)
	c:Disconnect()
	return true
end)
try("CoreGui readable (for Hide username)", function()
	local n = #game:GetService("CoreGui"):GetDescendants()
	return n >= 0
end)
if type(writefile) == "function" and type(readfile) == "function" and type(delfile) == "function" then
	try("file round trip", function()
		writefile("CrowDiag.tmp", "ok")
		local v = readfile("CrowDiag.tmp")
		delfile("CrowDiag.tmp")
		return v == "ok"
	end)
end
if holder then holder:Destroy() end

local text = "Crow Hub diagnostic\n" .. table.concat(lines, "\n")
print(text)
if type(setclipboard) == "function" then pcall(setclipboard, text) end
return text
