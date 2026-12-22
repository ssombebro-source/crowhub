local ALL_ELEMENTS = {
	"Section", "Divider", "Label", "Paragraph", "Button", "Toggle",
	"Slider", "Input", "Dropdown", "Keybind", "ColorPicker",
}

local function fetch(url)
	local ok, body = pcall(function() return game:HttpGet(url, true) end)
	if not ok then ok, body = pcall(function() return game:HttpGet(url) end) end
	if ok and type(body) == "string" and body ~= "" then return body end
	local firstError = body

	local req = (type(syn) == "table" and syn.request) or request or http_request
		or (type(http) == "table" and http.request)
	if type(req) == "function" then
		local ok2, res = pcall(req, { Url = url, Method = "GET" })
		if ok2 and type(res) == "table" and type(res.Body) == "string" and res.Body ~= ""
			and (res.StatusCode == nil or res.StatusCode == 200) then
			return res.Body
		end
	end
	error("Crow Hub loader: could not download " .. tostring(url) .. " (" .. tostring(firstError) .. ")", 3)
end

local function run(url)
	local fn, err = loadstring(fetch(url))
	if not fn then
		error("Crow Hub loader: syntax error in " .. url .. ": " .. tostring(err), 3)
	end
	local ok, result = pcall(fn)
	if not ok then
		error("Crow Hub loader: error while running " .. url .. ": " .. tostring(result), 3)
	end
	return result
end

return function(source, elements)
	local coreUrl
	local names, urls = {}, {}

	if type(source) == "string" then
		assert(source ~= "", "Crow Hub loader: empty base URL")
		if source:sub(-1) ~= "/" then source = source .. "/" end
		coreUrl = source .. "CrowCore.lua"
		for _, name in ipairs(elements or ALL_ELEMENTS) do
			names[#names + 1] = name
			urls[name] = source .. "Element_" .. name .. ".lua"
		end
	elseif type(source) == "table" then
		coreUrl = source.Core
		assert(type(coreUrl) == "string" and coreUrl ~= "", "Crow Hub loader: the table needs a Core = \"url\" entry")
		for name, url in pairs(source) do
			if name ~= "Core" then
				assert(type(name) == "string" and type(url) == "string", "Crow Hub loader: element entries must be Name = \"url\"")
				names[#names + 1] = name
				urls[name] = url
			end
		end
		table.sort(names)
	else
		error("Crow Hub loader: pass a base URL string or a table of URLs", 2)
	end

	local Crow = run(coreUrl)
	for _, name in ipairs(names) do
		local install = run(urls[name])
		install(Crow)
	end
	return Crow
end
