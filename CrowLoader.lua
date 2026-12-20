--!nocheck
--[[
	Crow Hub loader. Fetches CrowCore.lua and the element scripts you ask for from one base URL.

	local Crow = loadstring(game:HttpGet("https://YOUR-RAW-URL/CrowLoader.lua"))()(
		"https://YOUR-RAW-URL/",            -- base URL, must end with "/"
		{ "Toggle", "Slider", "Button" }    -- optional; omit to load every element
	)

	Files expected at the base URL: CrowCore.lua and Element_<Name>.lua for each name requested.
]]

local ALL_ELEMENTS = {
	"Section", "Divider", "Label", "Paragraph", "Button", "Toggle",
	"Slider", "Input", "Dropdown", "Keybind", "ColorPicker",
}

local function fetch(url)
	local ok, body = pcall(game.HttpGet, game, url)
	if not ok or type(body) ~= "string" or body == "" then
		error("Crow Hub loader: could not download " .. url .. " (" .. tostring(body) .. ")", 3)
	end
	return body
end

local function run(url)
	local fn, err = loadstring(fetch(url), "=" .. url)
	if not fn then
		error("Crow Hub loader: syntax error in " .. url .. ": " .. tostring(err), 3)
	end
	return fn()
end

return function(baseUrl, elements)
	assert(type(baseUrl) == "string" and baseUrl ~= "", "Crow Hub loader: pass the base URL as the first argument")
	if baseUrl:sub(-1) ~= "/" then baseUrl = baseUrl .. "/" end
	elements = elements or ALL_ELEMENTS

	local Crow = run(baseUrl .. "CrowCore.lua")
	for _, name in ipairs(elements) do
		local install = run(baseUrl .. "Element_" .. name .. ".lua")
		install(Crow)
	end
	return Crow
end
