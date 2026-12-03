-- tools/preview/scene.lua: loads the addon in the smoke test's fake WoW (tests/ui_smoke.lua),
-- opens one screen, and writes everything drawn to a JSON scene for tools/preview/render.js.
--   lua5.1 tools/preview/scene.lua <screen> <out.json> [tall]
-- Screens: page:<id> (a settings page: home, sound, friends...), setup:<step 1-6>, whatsnew,
-- recap, match (the end-of-battleground card, with sample data), kudos (the Kudos cards on screen). "tall": a taller screen, so a long page shows whole.
-- clicks: object ids to click, in turn, after the screen opens ("12,340"): the preview's
-- interactivity (the same run replayed, then those clicks: ids come out the same every time)
local screen, out, tall, clicks = arg[1] or "page:home", arg[2] or "scene.json", arg[3] == "tall", arg[4] or ""

PREVIEW = {}
local W, H = 1366, tall and 2600 or 768

-- JSON ---------------------------------------------------------------------------------------
local function encode(v, ids)
	local t = type(v)
	if t == "nil" then return "null" end
	if t == "boolean" then return v and "true" or "false" end
	if t == "number" then
		if v ~= v or v == math.huge or v == -math.huge then return "0" end
		return string.format("%.4f", v):gsub("%.?0+$", "")
	end
	if t == "string" then
		return '"' .. v:gsub('[%c"\\]', function(c)
			if c == '"' then return '\\"' elseif c == "\\" then return "\\\\" elseif c == "\n" then return "\\n" end
			return string.format("\\u%04x", c:byte())
		end) .. '"'
	end
	if t == "table" then
		if ids and ids[v] then return tostring(ids[v]) end -- (an object: its id)
		if #v > 0 or next(v) == nil then
			local parts = {}
			for i = 1, #v do parts[i] = encode(v[i], ids) end
			return "[" .. table.concat(parts, ",") .. "]"
		end
		local parts = {}
		for k, val in pairs(v) do parts[#parts + 1] = encode(tostring(k)) .. ":" .. encode(val, ids) end
		return "{" .. table.concat(parts, ",") .. "}"
	end
	return "null"
end

local KEYS = { "__name", "__w", "__h", "__wset", "__hset", "__scale", "__alpha", "__hid", "__layer", "__sub", "__level",
	"__strata", "__color", "__tex", "__vc", "__grad", "__blend", "__bdc", "__bdb", "__text", "__font", "__fontSize",
	"__flags", "__template", "__tc", "__so", "__jh", "__jv", "__ww", "__round", "__clip", "__vscroll", "__isRoot",
	"__disabled", "__gname", "__nomouse" }

local function dump(path)
	local ids = {}
	for _, o in ipairs(OBJECTS) do ids[o] = o.__id end
	local list = {}
	for _, o in ipairs(OBJECTS) do
		local e = { id = o.__id, parent = o.__parent and ids[o.__parent] or nil, scrollParent = o.__scrollParent and ids[o.__scrollParent] }
		for _, k in ipairs(KEYS) do
			local v = rawget(o, k)
			if v ~= nil then e[k:sub(3)] = v end
		end
		if o.__backdrop then e.backdrop = { edgeSize = o.__backdrop.edgeSize or 0 } end
		if o.__scripts and o.__scripts.OnClick then e.click = true end
		local points = {}
		for _, p in ipairs(o.__points or {}) do
			local rel = p.rel
			if type(rel) == "string" then rel = rawget(_G, rel) end
			points[#points + 1] = { point = p.point, rel = rel and ids[rel] or nil, relPoint = p.relPoint, x = p.x, y = p.y }
		end
		if #points > 0 then e.points = points end
		list[#list + 1] = e
	end
	local fh = assert(io.open(path, "w"))
	fh:write(encode({ width = W, height = H, screen = screen, objects = list }))
	fh:close()
end

-- Screens ------------------------------------------------------------------------------------
function PREVIEW.run(env)
	local ns, runTimers = env.ns, env.runTimers
	UIParent.__w, UIParent.__h = W, H
	local ui = ns.ui
	local kind, name = screen:match("^(%w+):?(.*)$")
	if kind == "page" then
		ui.open(name ~= "" and name or "home")
		local win = rawget(_G, "SpicyKillStreaksWindow")
		if tall and win then
			win:SetSize(940, H - 60)
			ui.show(name ~= "" and name or "home", true)
		end
	elseif kind == "setup" then
		ui.setMode("modern")
		ui.openSetup()
		ui.setupStep(tonumber(name) or 1)
	elseif kind == "whatsnew" then
		ui.openWhatsNew()
	elseif kind == "recap" then
		ui.warRecap({ name = "Bad Company", at = time() - 4 * 86400, ended = time(), ours = 100, why = "kill goal reached",
			target = 100, people = 14, me = "Cora Nado", myPlace = 3, myKills = 22, myPoints = 260, myScoville = 860,
			members = { { who = "Cora Nado", n = 31 }, { who = "Bulwark Darkhoof", n = 24 }, { who = "Forsaken Panda", n = 22 } },
			top = "Cora Nado 31, Bulwark Darkhoof 24, Forsaken Panda 22" })
	elseif kind == "match" then
		-- (as in a battleground with our own party: every share button; class colours as in game)
		IsInGroup = function() return true end
		RAID_CLASS_COLORS = { ROGUE = { colorStr = "fffff468" }, WARRIOR = { colorStr = "ffc69b6d" } }
		AbbreviateNumbers = function(n) return n >= 1000 and string.format("%.0fK", n / 1000) or tostring(n) end
		ui.matchSummary(ns.core.special.sampleMatch())
	elseif kind == "kudos" then
		ns.kudos.preview()
	else
		error("unknown screen: " .. tostring(screen))
	end
	for _ = 1, 3 do runTimers() end
	for id in clicks:gmatch("%d+") do
		local o = OBJECTS[tonumber(id)]
		if o and o.__scripts.OnClick then
			local ok, err = pcall(o.__scripts.OnClick, o, "LeftButton")
			if not ok then io.stderr:write("click " .. id .. ": " .. tostring(err) .. "\n") end
			for _ = 1, 3 do runTimers() end
		end
	end
	if ns.preview and ns.preview.step then for _ = 1, 20 do ns.preview.step(0.05) end end -- (animations a second in)
	dump(out)
end

-- Load the addon in the fake WoW, logged in; tests/ui_smoke.lua then calls PREVIEW.run
local here = debug.getinfo(1, "S").source:match("^@(.*)/tools/preview/scene%.lua$") or "."
arg = { here .. "/SpicyKillStreaks" }
dofile(here .. "/tests/ui_smoke.lua")
