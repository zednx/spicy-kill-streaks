-- Headless smoke test: a permissive fake WoW API, the real addon and Ace3 libraries, then the
-- settings window, every page, the setup, the minimap button and its menu.
-- Run from the repo root: lua5.1 tests/ui_smoke.lua SpicyKillStreaks
-- It catches mistakes in our own code (nil fields, typos, bad calls); it can't show how
-- anything looks, so test in game too.
local root = arg[1] or "SpicyKillStreaks"
local errors = {}
-- Any unknown method/field on a fake object is a function returning another fake object.
-- PREVIEW (tools/preview): the same fake API also records how things are drawn (anchors, sizes,
-- colours, textures, text) so tools/preview can lay the UI out in a browser. The setters below
-- only record; the getters that change answers (text widths, scale, alpha) do so in preview only.
local PREVIEW = rawget(_G, "PREVIEW")
OBJECTS = {}
local objectCount = 0
local function textWidth(self)
  local text = tostring(self.__text or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|T.-|t", "WW")
  local size = self.__fontSize or 12
  local factor = tostring(self.__font or ""):lower():find("bangers") and 0.42 or 0.55
  return #text * size * factor
end
-- (preview) a frame's size from its anchors when it has none of its own: two points across
local function anchoredSize(self, horizontal, depth)
  depth = (depth or 0) + 1
  if depth > 30 then return 0 end
  local own = horizontal and self.__w or self.__h
  if (horizontal and self.__wset) or (not horizontal and self.__hset) or self.__isRoot then return own end
  local lo, hi
  for _, p in ipairs(self.__points or {}) do
    local rel = p.rel
    if type(rel) == "string" then rel = rawget(_G, rel) end
    rel = rel or self.__parent
    local relSize = rel and anchoredSize(rel, horizontal, depth) or 0
    local a, b = horizontal and "LEFT" or "TOP", horizontal and "RIGHT" or "BOTTOM"
    local function at(pt) return pt:find(a) and 0 or pt:find(b) and relSize or relSize / 2 end
    local off = horizontal and (p.x or 0) or -(p.y or 0)
    local pos = at(p.relPoint or p.point) + off
    if p.point:find(a) then lo = { rel = rel, pos = pos } elseif p.point:find(b) then hi = { rel = rel, pos = pos } end
  end
  if lo and hi and lo.rel == hi.rel then return math.max(0, hi.pos - lo.pos) end
  return own
end
local function stub(name)
  objectCount = objectCount + 1
  local o = { __name = name, __scripts = {}, __shown = false, __w = 100, __h = 100, __id = objectCount, __points = {} }
  OBJECTS[#OBJECTS + 1] = o
  return setmetatable(o, { __call = function() return nil end, __index = function(t, k)
    -- recording, for tools/preview
    if k == "SetPoint" then return function(self, point, a, b, c, d)
      if type(a) == "number" then a, b, c, d = nil, nil, a, b end
      if type(b) == "number" then b, c, d = nil, b, c end
      table.insert(self.__points, { point = point, rel = a, relPoint = b or point, x = c or 0, y = d or 0 })
    end end
    if k == "ClearAllPoints" then return function(self) self.__points = {} end end
    if k == "SetAllPoints" then return function(self, rel)
      self.__points = { { point = "TOPLEFT", rel = rel, relPoint = "TOPLEFT", x = 0, y = 0 },
        { point = "BOTTOMRIGHT", rel = rel, relPoint = "BOTTOMRIGHT", x = 0, y = 0 } }
    end end
    if k == "SetScale" then return function(self, v) self.__scale = v end end
    if k == "SetAlpha" then return function(self, v) self.__alpha = v end end
    if k == "SetColorTexture" then return function(self, r, g, b, a) self.__color, self.__tex, self.__grad = { r, g, b, a or 1 }, nil, nil end end
    if k == "SetTexture" then return function(self, path) self.__tex, self.__color = path, nil end end
    if k == "SetVertexColor" then return function(self, r, g, b, a) self.__vc = { r, g, b, a or 1 } end end
    if k == "SetGradient" then return function(self, orient, c1, c2, ...)
      if type(c1) == "table" and type(c2) == "table" then self.__grad = { orient, c1, c2 } else error("old SetGradient") end
    end end
    if k == "SetBlendMode" then return function(self, v) self.__blend = v end end
    if k == "SetBackdrop" then return function(self, t) self.__backdrop = t end end
    if k == "SetBackdropColor" then return function(self, r, g, b, a) self.__bdc = { r, g, b, a or 1 } end end
    if k == "SetBackdropBorderColor" then return function(self, r, g, b, a) self.__bdb = { r, g, b, a or 1 } end end
    if k == "SetTextColor" then return function(self, r, g, b, a) self.__tc = { r, g, b, a or 1 } end end
    if k == "SetShadowOffset" then return function(self, x, y) self.__so = { x, y } end end
    if k == "SetJustifyH" then return function(self, v) self.__jh = v end end
    if k == "SetJustifyV" then return function(self, v) self.__jv = v end end
    if k == "SetWordWrap" then return function(self, v) self.__ww = v end end
    if k == "SetFrameLevel" then return function(self, v) self.__level = v end end
    if k == "SetFrameStrata" then return function(self, v) self.__strata = v end end
    if k == "SetDrawLayer" then return function(self, layer, sub) self.__layer, self.__sub = layer, sub end end
    if k == "AddMaskTexture" then return function(self) self.__round = true end end
    if k == "SetClipsChildren" then return function(self, v) self.__clip = v end end
    if k == "SetEnabled" then return function(self, v) self.__disabled = not v end end
    if k == "EnableMouse" then return function(self, v) self.__nomouse = not v end end
    if k == "SetScrollChild" then return function(self, child) child.__scrollParent, self.__clip, self.__scrollChild = self, true, child end end
    if k == "SetVerticalScroll" then return function(self, v) self.__vscroll = v end end
    if PREVIEW then
      if k == "GetScale" then return function(self) return self.__scale or 1 end end
      if k == "GetAlpha" then return function(self) return self.__alpha or 1 end end
      if k == "GetFrameLevel" then return function(self) return self.__level or 1 end end
      if k == "GetStringWidth" or k == "GetTextWidth" or k == "GetUnboundedStringWidth" then return function(self) return textWidth(self) end end
      if k == "GetStringHeight" then return function(self)
        local size = self.__fontSize or 12
        local w = textWidth(self)
        local lines = (self.__wset and self.__w > 0 and self.__ww ~= false) and math.max(1, math.ceil(w / self.__w)) or 1
        return lines * size * 1.2
      end end
    end
    if k == "GetWidth" then return function(self) if PREVIEW then return anchoredSize(self, true) end return self.__w end end
    if k == "GetHeight" then return function(self) if PREVIEW then return anchoredSize(self, false) end return self.__h end end
    if k == "SetWidth" then return function(self, v) self.__w, self.__wset = v, true end end
    if k == "SetHeight" then return function(self, v) self.__h, self.__hset = v, true end end
    if k == "SetSize" then return function(self, w, h) self.__w, self.__h, self.__wset, self.__hset = w, h, true, true end end
    if k == "RegisterEvent" then return function(self, e) self.__events = self.__events or {}; self.__events[e] = true end end
    if k == "SetScript" then return function(self, n, f) self.__scripts[n] = f end end
    if k == "HookScript" then return function(self, n, f) self.__scripts[n] = f end end
    if k == "GetScript" then return function(self, n) return self.__scripts[n] end end
    if k == "Show" then return function(self) self.__shown, self.__hid = true, nil; if self.__scripts.OnShow then self.__scripts.OnShow(self) end end end
    if k == "Hide" then return function(self) self.__shown, self.__hid = false, true end end
    if k == "IsShown" or k == "IsVisible" then return function(self) return self.__shown end end
    if k == "SetShown" then return function(self, v) self.__shown = v and true or false; self.__hid = not v or nil end end
    if k == "GetText" then return function(self) return self.__text or "" end end
    -- (as in game: a font string without a font can't take text)
    if k == "SetText" then return function(self, v)
      if self.__name == "CreateFontString" and not self.__font and not self.__template then error("Font not set", 2) end
      self.__text = v end end
    if k == "SetFont" then return function(self, path, size, flags) self.__font, self.__fontSize, self.__flags = path, size, flags return true end end
    if k == "SetFontObject" then return function(self, o) self.__font = o end end
    if k == "GetCenter" then return function() return 500, 400 end end
    if k == "GetTop" then return function() return 450 end end
    if k == "GetBottom" then return function() return 350 end end
    if k == "GetLeft" then return function() return 0 end end
    if k == "GetRight" then return function() return 1000 end end
    if k == "GetEffectiveScale" or k == "GetScale" then return function() return 1 end end
    if k == "GetNumPoints" then return function() return 0 end end
    if k == "GetPoint" then return function() return "CENTER", nil, "CENTER", 0, 0 end end
    if k == "GetFrameLevel" then return function() return 1 end end
    if k == "GetStringWidth" or k == "GetStringHeight" or k == "GetTextWidth" then return function() return 10 end end
    if k == "IsMouseOver" then return function() return false end end
    if k == "GetFont" then return function(self) return self.__font or "Fonts\\FRIZQT__.TTF", self.__fontSize or 12, self.__flags or "" end end
    if k == "GetObjectType" then return function() return "Frame" end end
    if k == "GetName" then return function(self) return self.__gname end end
    if k == "GetParent" then return function(self) return self.__parent or UIParent end end
    if k == "SetParent" then return function(self, p) self.__parent = p end end
    if k == "GetChildren" or k == "GetRegions" then return function() return end end
    if k == "GetVerticalScrollRange" or k == "GetVerticalScroll" then return function() return 0 end end
    if k == "GetValue" then return function(self) return self.__value or 0 end end
    if k == "SetValue" then return function(self, v) self.__value = v end end
    if k == "SetMinMaxValues" then return function(self, a, b) self.__min, self.__max = a, b end end
    if k == "GetMinMaxValues" then return function() return 0, 1 end end
    if k == "GetChecked" then return function(self) return self.__checked end end
    if k == "SetChecked" then return function(self, v) self.__checked = v end end
    if k == "IsEnabled" then return function() return true end end
    if k == "GetFontString" or k == "GetNormalTexture" or k == "GetHighlightTexture" or k == "GetPushedTexture" or k == "GetDisabledTexture" or k == "GetCheckedTexture" or k == "GetThumbTexture" or k == "GetFontObject" or k == "GetScrollChild" then
      return function(self) self["__" .. k] = self["__" .. k] or stub(k); return self["__" .. k] end end
    if type(k) == "string" and k:match("^Create") then return function(self, ...) local c = stub(k); c.__parent = self; if k == "CreateFontString" then c.__template = select(3, ...) end; if k == "CreateTexture" or k == "CreateFontString" then c.__layer = select(2, ...); c.__sub = select(4, ...) end; if k == "CreateFontString" then FONTSTRINGS[#FONTSTRINGS + 1] = c end; return c end end
    if type(k) == "string" and k:match("^%u") then return function() end end
    return nil
  end })
end
-- globals
setmetatable(_G, { __index = function(t, k)
  if type(k) == "string" and (k:match("^%u") or k:match("^C_")) and not k:match("^Lib") and not k:match("^Ace") and not k:match("^SpicyKillStreaks") then
    local v = stub(k); rawset(t, k, v); return v
  end
end })
UIParent = stub("UIParent"); Minimap = stub("Minimap"); WorldFrame = stub("WorldFrame")
UIParent.__w, UIParent.__h, UIParent.__wset, UIParent.__hset, UIParent.__isRoot = 1366, 768, true, true, true
CreateColor = function(r, g, b, a) return { r = r, g = g, b = b, a = a or 1 } end
GameTooltip = stub("GameTooltip")
ALLFRAMES = {}
FONTSTRINGS = {} -- every font string made, to find text shown on screen
-- Forget the text shown so far (button labels stay, to find the buttons by)
function clearShown()
  for _, f in ipairs(FONTSTRINGS) do if not (f.__parent and f.__parent.__scripts.OnClick) then f.__text = nil end end
end
function CreateFrame(kind, name, parent, template) local f = stub(kind); f.__gname = name; f.__parent = parent; f.__ftemplate = template; if name then rawset(_G, name, f) end ALLFRAMES[#ALLFRAMES + 1] = f return f end
function CreateFont(n) local f = stub("Font"); rawset(_G, n, f); return f end
issecretvalue = nil
STANDARD_TEXT_FONT = "Fonts\\FRIZQT__.TTF"
table.wipe = function(t) for k in pairs(t) do t[k] = nil end return t end
UISpecialFrames = {}; tinsert = table.insert; tremove = table.remove; wipe = function(t) for k in pairs(t) do t[k] = nil end return t end
strsplit = function(sep, s, n) local out = {} for part in (s .. sep):gmatch("(.-)" .. sep:gsub("%p", "%%%0")) do out[#out + 1] = part end return unpack(out) end
string.split = function(sep, s) return strsplit(sep, s) end
strtrim = function(s) return (s:gsub("^%s+", ""):gsub("%s+$", "")) end
strlower, strupper, strsub, strmatch, strfind, strlen, strrep, format, gsub = string.lower, string.upper, string.sub, string.match, string.find, string.len, string.rep, string.format, string.gsub
floor, ceil, abs, min, max, sqrt = math.floor, math.ceil, math.abs, math.min, math.max, math.sqrt
atan2 = math.atan2
date = os.date; time = os.time
-- The game clock: CPU time, plus a minute for every step run so far (STEP_GAP), so that what one
-- step's messages used of the addon's per-sender budget (12 a sender in 10 seconds) never runs
-- into the next step's however fast the machine is
STEP_GAP, stepClock = 60, 0
GetTime = function() return os.clock() + stepClock end
GetLocale = function() return "enUS" end
GetBuildInfo = function() return "1.60.1", "12345", "", 16001 end
UnitName = function() return "Tester" end
RegionalUniqueNamesEnabled = function() return false end
UnitNameUnmodified = function() return "Tester" end
UnitFactionGroup = function() return "Horde", "Horde" end
UnitSex = function() return 2 end
GetRealmName = function() return "Realm" end
UnitRace = function() return "Orc", "Orc" end
UnitClass = function() return "Warrior", "WARRIOR" end
GetCurrentRegion = function() return 1 end
GetCurrentRegionName = function() return "US" end
UnitGUID = function() return "Player-1-0001" end
UnitLevel = function() return 60 end
UnitExists = function() return false end
IsInInstance = function() return false, "none" end
IsInGuild = function() return true end
GetGuildInfo = function() return "Spice Guild" end
IsShiftKeyDown = function() return false end
IsInGroup = function() return false end
IsInRaid = function() return false end
GetCursorPosition = function() return 600, 500 end
PlaySoundFile = function() return true end
PlaySound = function() return true end
SendChatMessage = function() end
Screenshot = function() end
hooksecurefunc = function() end
geterrorhandler = function() return function(e) errors[#errors + 1] = tostring(e) .. "\n" .. debug.traceback("", 2) end end
securecallfunction = function(f, ...) return f(...) end
-- WoW's xpcall passes extra arguments on (Lua 5.1's does not)
do
  local xp = xpcall
  xpcall = function(f, handler, ...)
    local args, n = { ... }, select("#", ...)
    return xp(function() return f(unpack(args, 1, n)) end, handler)
  end
end
-- Timers queue up; runTimers() runs the ones waiting (new ones wait for the next call)
local timerQueue = {}
C_Timer = { After = function(_, fn) timerQueue[#timerQueue + 1] = fn end, NewTicker = function() return stub("ticker") end }
local function runTimers()
  local due = timerQueue
  timerQueue = {}
  for _, fn in ipairs(due) do fn() end
end
C_ChatInfo = { RegisterAddonMessagePrefix = function() return true end, SendAddonMessage = function() return true end }
Settings = nil
SlashCmdList = {}
local printed = {}
print = function(...) local t = {} for i = 1, select("#", ...) do t[i] = tostring(select(i, ...)) end printed[#printed + 1] = table.concat(t, " ") end

-- load the .toc
local ns = {}
local function loadFile(path)
  path = path:gsub("\\", "/")
  local fh = io.open(root .. "/" .. path); if not fh then return end; fh:close()
  if path:match("%.xml$") then
    -- load the scripts an Ace xml includes
    local dir = path:match("^(.*)/")
    for line in io.lines(root .. "/" .. path) do
      local file = line:match('<Script file="([^"]+)"') or line:match('<Include file="([^"]+)"')
      if file then loadFile(dir .. "/" .. file) end
    end
    return
  end
  local chunk = assert(loadfile(root .. "/" .. path))
  chunk("SpicyKillStreaks", ns)
end
for line in io.lines(root .. "/SpicyKillStreaks.toc") do
  line = line:gsub("\r", "")
  if line ~= "" and not line:match("^#") then loadFile(line) end
end

local function fire(event, ...)
  for _, f in ipairs(ALLFRAMES) do
    if f.__events and f.__events[event] and f.__scripts.OnEvent then f.__scripts.OnEvent(f, event, ...) end
  end
end
local failed = false
local function step(name, fn)
  stepClock = stepClock + STEP_GAP
  local ok, err = pcall(fn)
  io.write((ok and "ok   " or "FAIL ") .. name .. (ok and "" or (": " .. tostring(err))), "\n")
  if not ok then failed = true end
end
-- a player who set up an older version (before 1.0.0)
SpicyKillStreaksDB = { global = { setupDone = true, sharingShown = true } }
step("ADDON_LOADED", function() fire("ADDON_LOADED", "SpicyKillStreaks") end)
step("older setup: the 1.0.0 setup opens once at login", function()
  fire("PLAYER_ENTERING_WORLD", true, false)
  runTimers()
  local setup = rawget(_G, "SpicyKillStreaksSetup")
  assert(setup and setup.__shown, "setup not shown")
  ns.core.finishSetup(true)
  setup:Hide()
  assert(ns.core.db().global.setup1Done, "setup1Done not saved")
end)
step("core exported", function() assert(ns.core and ns.core.db(), "no core/db") end)
step("theme: Classic WoW is the default; the steps below start in Modern", function()
  assert(ns.ui.theme() == "classic", "a new profile isn't Classic WoW: " .. tostring(ns.ui.theme()))
  ns.ui.setTheme("spicy")
  assert(ns.core.db().profile.theme == "spicy", "Modern not saved")
end)
-- Lines cascade in (SPECIAL.CASCADE apart) through timers; the steps below check what's on screen
-- straight away, so they run without it. The cascade has its own step at the end.
ns.core.special.CASCADE = 0
-- tools/preview: logged in and set up; now draw a screen instead of running the tests
if PREVIEW then
  PREVIEW.run({ ns = ns, fire = fire, runTimers = runTimers })
  return
end
step("minimap button made", function() assert(rawget(_G, "SpicyKillStreaksMinimapButton"), "no minimap button") end)
step("/sks opens the new window", function() SlashCmdList.SPICYKILLSTREAKS(""); assert(rawget(_G, "SpicyKillStreaksWindow").__shown, "window not shown") end)
step("the menu: pages grouped under headings", function()
  local shown = {}
  for _, fs in ipairs(FONTSTRINGS) do if fs.__text then shown[fs.__text] = true end end
  for _, label in ipairs({ "Home", "KILL STREAKS", "Voice", "Callouts", "Look", "SOCIAL", "Sharing", "Request help",
    "Kudos", "Guild board", "PVP", "KOS list", "At War", "MORE", "Extras", "Sound board", "About", "Patch notes" }) do
    assert(shown[label], "missing from the menu: " .. label)
  end
  ns.ui.show("aid")
  assert(ns.ui.current == "aid", "Request help didn't open")
  ns.ui.show("home")
end)
step("Callouts take the Modern style's look, unless Classic, the Original, or Match my style is off", function()
	local ui = ns.ui
	ui.setMode("modern")
	ui.setStyle("original"); runTimers()
	assert(ui.calloutLook() == nil, "the Original keeps the callouts as they were")
	ui.setStyle("arcade"); runTimers()
	local look = ui.calloutLook()
	assert(look and look.font, "Synthwave callouts have their own font")
	-- a callout in game takes it, then goes back with the setting off
	local core = ns.core.special
	local h = CreateFrame("Frame"); local fs = h:CreateFontString()
	local c = core.dressCallout(h, fs, "Killing Spree!", "rank", { 1, 1, 1 }, 36)
	assert(c and c ~= nil, "the line gets the style's colour")
	assert(fs:GetText() == "KILLING SPREE!", "Synthwave calls in capitals, got " .. tostring(fs:GetText()))
	ns.core.db().profile.fx.keepCallouts = true
	assert(ui.calloutLook() == nil, "Match my style off: callouts as set")
	assert(core.dressCallout(h, fs, "x", "rank", { 1, 1, 1 }, 36) == nil)
	ns.core.db().profile.fx.keepCallouts = nil
	local theme = ns.core.db().profile.theme
	ns.core.db().profile.theme = "classic"
	assert(ui.calloutLook() == nil, "Classic WoW keeps them as they were")
	ns.core.db().profile.theme = theme
	-- the live preview keeps the style's font when it sets the font again after a change
	-- (it used to switch to the font picked under Effects halfway through)
	ui.open(); ui.show("screen", true)
	local call
	ns.preview.callout("Killing Spree!", { kind = "rank", still = true })
	for _, f in ipairs(FONTSTRINGS) do if f ~= fs and f.__text == "KILLING SPREE!" and f.__font == look.font then call = f end end
	assert(call, "the preview's callout isn't in Synthwave's font")
	ns.preview.refont()
	assert(call:GetFont() == look.font, "the preview's callout lost the style's font: " .. tostring(call:GetFont()))
	ui.setStyle("original"); runTimers()
end)

step("Modern styles: picking one builds the open window again in it, on the page it was on", function()
  local order = {}
  for key in pairs(ns.ui.styles) do order[#order + 1] = key end
  table.sort(order)
  ns.ui.setMode("modern")
  ns.ui.open("sound")
  for _, key in ipairs(order) do
    ns.ui.show("sound")
    ns.ui.setStyle(key)
    runTimers()
    local after = rawget(_G, "SpicyKillStreaksWindow")
    assert(ns.ui.style() == key, "style not picked: " .. key)
    assert(after and after.__shown, key .. ": the window isn't open after the switch")
    assert(ns.ui.current == "sound", key .. ": not back on the page it was on: " .. tostring(ns.ui.current))
    for _, page in ipairs({ "home", "screen", "bounty", "kudos" }) do ns.ui.show(page) end
  end
  ns.ui.setStyle("original")
  runTimers()
  assert(ns.core.db().profile.uistyle == nil, "the Original is saved as nil")
  assert(ns.core.db().profile.style == "dota", "a Modern style leaves Kill sounds alone, got " .. tostring(ns.core.db().profile.style))
  -- (a style saved where 2.15 betas kept it moves over, and Kill sounds goes back to its default)
  ns.core.db().profile.style = "arcade"
  assert(ns.ui.style() == "arcade" and ns.core.db().profile.style == "dota", "the old saved style moves over")
  ns.ui.setStyle("original"); runTimers()
  ns.ui.show("home")
end)
for _, id in ipairs({ "home", "classic", "announcer", "sound", "screen", "heat", "friends", "aid", "kudos", "kos", "bounty", "war", "challenges", "records", "stats", "board", "extras", "soundboard", "about", "news" }) do
  step("section " .. id, function() ns.ui.show(id) end)
end
step("live preview: every moment plays on the stage, hovering a setting plays its own", function()
  local pv = ns.preview
  assert(pv and pv.box, "no preview stage")
  local function run(seconds) for _ = 1, seconds * 20 do pv.step(0.05) end end
  ns.ui.show("kudos", true)
  for name in pairs(pv.DEMOS) do
    pv.lastError = nil
    pv.play(name); run(5)
    assert(not pv.lastError, name .. ": " .. tostring(pv.lastError))
  end
  for _, key in ipairs({ "off", "plain", "text", "spicy", "max" }) do
    pv.play("fx:" .. key); run(3)
    assert(not pv.lastError, "fx:" .. key .. ": " .. tostring(pv.lastError))
  end
  -- the kudos I get: one card counting up, with its combat text
  clearShown()
  pv.play("got"); run(5)
  local shown = {}
  for _, fs in ipairs(FONTSTRINGS) do if fs.__text then shown[fs.__text] = true end end
  assert(shown["+5"], "the got card should count up to +5")
  -- hovering Sparkle burst on Look plays it, even with sparkles off
  local P = ns.core.db().profile
  local saved = P.fx.sparkles
  P.fx.sparkles = false
  ns.ui.show("screen", true)
  local f = ns.ui.pageFrame("screen").labels["Sparkle burst"]
  assert(f and f.__scripts.OnEnter, "Sparkle burst has no hover")
  f.__scripts.OnEnter(f)
  assert(type(pv.playing()) == "table" and pv.playing().text == "TRIPLE KILL!", "hover didn't play the sparkles")
  run(2)
  assert(not pv.lastError, tostring(pv.lastError))
  P.fx.sparkles = saved
  -- a sample button plays its moment
  ns.ui.show("kos", true)
  assert(pv.playing() == "kosSight", "KOS page should open on its sighting")
  ns.ui.show("home", true)
end)
step("enemy radar page: nameplates only in combat, or not far: a card offers to fix both", function()
  local R = ns.radar
  local cv = { nameplateShowEnemies = "1", nameplateShowAll = "0", nameplateMaxDistance = "41" }
  local savedGet, savedSet, savedBool = rawget(_G, "GetCVar"), rawget(_G, "SetCVar"), rawget(_G, "GetCVarBool")
  GetCVar = function(k) return cv[k] end
  GetCVarBool = function(k) return cv[k] == "1" end
  SetCVar = function(k, v) cv[k] = tostring(v) return true end
  local issues = R.plateIssues()
  assert(issues and issues.always and issues.far == 41, "the nameplate checks")
  local function shownFix() -- (the newest: the page is built again each time)
    for n = #FONTSTRINGS, 1, -1 do
      local fs = FONTSTRINGS[n]
      if (fs.__text == "Fix both" or fs.__text == "Always show them" or fs.__text == "Show them farther")
        and fs.__parent and fs.__parent.__shown ~= false and fs.__parent.__scripts.OnClick then return fs.__parent, fs.__text end
    end
  end
  clearShown()
  ns.ui.show("radar", true)
  assert(ns.ui.current == "radar", "the radar page didn't open: " .. tostring(ns.ui.current))
  local btn, label = shownFix()
  assert(btn and label == "Fix both", "no card to fix the nameplates: " .. tostring(label))
  btn.__scripts.OnClick(btn)
  assert(cv.nameplateShowAll == "1" and cv.nameplateMaxDistance == tostring(R.PLATE_FAR), "Fix both didn't set them")
  assert(not R.plateIssues(), "still issues after the fix")
  -- only the distance: its own button
  cv.nameplateMaxDistance = "50"
  clearShown()
  ns.ui.show("radar", true)
  local _, label2 = shownFix()
  assert(label2 == "Show them farther", "the distance alone: " .. tostring(label2))
  -- in combat: nothing changes
  local savedLock = InCombatLockdown
  InCombatLockdown = function() return true end
  assert(R.fixPlates() == false and cv.nameplateMaxDistance == "50", "changed nameplates in combat")
  InCombatLockdown = savedLock
  GetCVar, SetCVar, GetCVarBool = savedGet, savedSet, savedBool
  ns.ui.show("home", true)
end)
step("NEW tags: on the new pages for players updating from before 3.0, until opened; none for a new install or from 3.2", function()
  local g = ns.core.db().global
  local savedTags, savedSeen = g.newTags, g.newSeen
  ns.ui.open()
  g.newTags, g.newSeen = "3.0.0", nil
  ns.ui.show("home", true)
  local heat, bounty, sharing = ns.ui.newTag("heat"), ns.ui.newTag("bounty"), ns.ui.newTag("friends")
  assert(heat and heat.__shown, "no NEW tag on Heat")
  assert(bounty.__shown and sharing.__shown, "no NEW tag on Bounties or Sharing")
  assert(not ns.ui.newTag("records"), "a NEW tag on an old page")
  local themeTag = false
  for _, fs in ipairs(FONTSTRINGS) do
    if fs.__text == "NEW" and fs.__parent and fs.__parent ~= heat and fs.__parent ~= bounty and fs.__parent ~= sharing then themeTag = true end
  end
  assert(themeTag, "no NEW on the Theme card")
  ns.ui.show("heat", true)
  assert(not heat.__shown and g.newSeen.heat, "Heat's tag didn't go once it was opened")
  assert(bounty.__shown, "opening Heat took Bounties' tag off")
  -- a new install: none
  g.newTags, g.newSeen = nil, nil
  ns.ui.show("home", true)
  assert(not bounty.__shown and not sharing.__shown, "NEW tags for a new install")
  -- from 3.2: none
  g.newTags = "3.0.0"
  local version = ns.core.VERSION
  ns.core.VERSION = "3.2.0"
  ns.ui.show("home", true)
  assert(not bounty.__shown, "NEW tags still showing at 3.2")
  ns.core.VERSION = version
  g.newTags, g.newSeen = savedTags, savedSeen
  ns.ui.show("home", true)
end)
step("patch notes: newest open, a click opens another, /sks news", function()
  assert(ns.patchNotes and ns.patchNotes[1].version == ns.core.VERSION, "PatchNotes.lua has no entry for " .. ns.core.VERSION)
  local function shownText()
    local out = {}
    for _, f in ipairs(FONTSTRINGS) do if f.__text then out[#out + 1] = f.__text end end
    return table.concat(out, "|")
  end
  clearShown()
  SlashCmdList.SPICYKILLSTREAKS("news")
  assert(ns.ui.current == "news")
  local out = shownText()
  local newest = ns.patchNotes[1]
  assert(out:find((newest.new or newest.fixed or newest.changed)[1][2], 1, true), "newest notes not open")
  local older = ns.patchNotes[2]
  assert(not out:find(older.summary or (older.new or older.fixed or older.changed)[1][2], 1, true), "older notes should start closed")
  -- click the second version's header
  local second
  for _, fs in ipairs(FONTSTRINGS) do
    if fs.__text == ns.core.TITLE .. " " .. ns.patchNotes[2].version then second = fs.__parent end
  end
  assert(second and second.__scripts.OnClick, "no header for " .. ns.patchNotes[2].version)
  clearShown()
  second.__scripts.OnClick(second); runTimers()
  assert(shownText():find(older.summary or (older.new or older.fixed)[1][2], 1, true), "a click should open it")
end)
step("an update says where the patch notes are, once", function()
  local g = ns.core.db().global
  local said = {}
  local oldPrint = print
  print = function(...) said[#said + 1] = table.concat({ ... }, " ") end
  -- from 1.x: the chat lines (the What's new popup comes as for any update from before 2.7.0)
  g.notesSeen = "1.8.3"
  ns.core.db().profile.radar.enabled = nil -- (as before 2.8: never set)
  fire("PLAYER_ENTERING_WORLD", false, false); fire("PLAYER_ENTERING_WORLD", false, false)
  local n = 0
  for _, line in ipairs(said) do if line:find("/sks news", 1, true) then n = n + 1 end end
  assert(n == 1, "the update should say where the patch notes are, once: " .. n)
  assert(g.notesSeen == ns.core.VERSION)
  assert(not rawget(_G, "SpicyKillStreaksWhatsNew"), "the old 2.0 What's new window is gone")
  -- (the popup opens from a timer: left for the next step, as at the next login)
  ns.core.special.assistsOfferQueued = false
  print = oldPrint
  -- the note lists new features (a few at most), and says when it was only fixes
  local sp = ns.core.special
  local lines = sp.whatsNew("1.8.3")
  assert(lines[1]:find("New:", 1, true) and #lines <= sp.WHATS_NEW_MAX + 2, table.concat(lines, " / "))
  assert(lines[#lines]:find("more", 1, true), "should say there's more: " .. lines[#lines])
  local saved = ns.patchNotes
  ns.patchNotes = { { version = "9.9.9", fixed = { { "X", "a fix" } } }, { version = "9.9.8" } }
  lines = sp.whatsNew("9.9.8")
  ns.patchNotes = saved
  assert(#lines == 1 and lines[1]:find("(fixes)", 1, true), table.concat(lines, " / "))
end)
step("Assists: off by default, offered once in a popup after an update (preview, sound pick, where)", function()
  local g, P = ns.core.db().global, ns.core.db().profile
  assert(ns.core.defaults.profile.doassist == false and ns.core.defaults.profile.doassistworld == false, "assists should be off by default")
  local sp = ns.core.special
  assert(sp.versionBefore("2.6.1", "2.7.0") and sp.versionBefore("1.8.3", "2.7.0") and not sp.versionBefore("2.7.0", "2.7.0")
    and not sp.versionBefore("2.10.0", "2.7.0") and sp.versionBefore(nil, "2.7.0"), "versionBefore")
  local function popup() return rawget(_G, "SpicyKillStreaksAssistsNews") end
  local function find(textValue)
    for _, fs in ipairs(FONTSTRINGS) do
      local b = fs.__parent
      if fs.__text == textValue and b and b.__scripts.OnClick and (not b.__parent or b.__parent.__shown ~= false) then return b end
    end
  end
  -- updating from 1.x in the step before left it pending
  assert(g.assistsOffer == "pending", "updating from 1.x didn't leave the What's new popup pending: " .. tostring(g.assistsOffer))
  sp.assistsOfferQueued = false -- (a new session)
  P.doassist, P.doassistworld, P.assistset = false, false, "stars"
  local played = {}
  local savedPSF = PlaySoundFile
  PlaySoundFile = function(f) played[#played + 1] = tostring(f) return true end
  fire("PLAYER_ENTERING_WORLD", false, false)
  runTimers(); runTimers() -- (the popup opens from a timer, and its demo runs on timers)
  local f = popup()
  assert(f and f.__shown and g.assistsOffer == "shown", "no assists popup at the next login")
  -- it demos Stars climbing; a card picks a set and plays its climb on the stage
  local function levels(set)
    local out = {}
    for _, p in ipairs(played) do local l = p:match("Stingers\\" .. set .. "\\(%d)%.ogg$") if l then out[#out + 1] = l end end
    return table.concat(out)
  end
  -- nothing plays as it opens, and no sound is picked yet
  assert(#played == 0, "the popup played a sound as it opened: " .. table.concat(played, " "))
  assert(f.pick.set == "none", "the popup should start on None")
  -- first 3.0: the heat gauge on a stage, a card per new feature, then on to the older screens
  assert(g.v3Offer == "shown" and g.newTags == "3.0.0", "3.0 not offered: " .. tostring(g.v3Offer))
  assert(f.page == "v3" and f.v3Page.__shown and not f.emotesPage.__shown and f.chainEmotes, "the popup should open on 3.0")
  assert(f.v3Heat, "no heat gauge on 3.0's page")
  assert(#f.v3Cards == 4 and f.v3Cards[1].title:GetText() == "Heat meter", "3.0's feature cards")
  assert(not f.emotesLink.__shown, "the 2.11 link shows while the emote buttons come next anyway")
  local v3next = find("Next: Emote buttons   >")
  assert(v3next, "3.0's button should lead on to the emote buttons")
  v3next.__scripts.OnClick(v3next)
  -- then Emote buttons (2.11): the card as it will look, and a pick of up to eight
  assert(g.emotesOffer == "shown", "Emote buttons not offered: " .. tostring(g.emotesOffer))
  assert(f.page == "emotes" and f.emotesPage.__shown and not f.radarPage.__shown and f.chainRadar, "the popup should go on to the emote buttons")
  assert(not f.radarLink.__shown, "the 2.8 link shows while the radar comes next anyway")
  P.emotebar.enabled, P.emotebar.emotes = true, { "SPIT", "LAUGH", "CRY", "ROAR" }
  assert(#f.emotePick == 4, "the pick doesn't start from the saved emotes")
  local function previewButtons() return f.emoteCard and #f.emoteCard.buttons or 0 end
  local function chip(token) for _, b in ipairs(f.emoteChips) do if b.token == token then return b end end end
  local flex, spit = chip("FLEX"), chip("SPIT")
  flex.__scripts.OnClick(flex)
  spit.__scripts.OnClick(spit)
  assert(table.concat(f.emotePick, ",") == "LAUGH,CRY,ROAR,FLEX", table.concat(f.emotePick, ","))
  assert(flex.badge:GetText() == "4" and spit.badge:GetText() == "", "chips don't show the order")
  assert(previewButtons() == 4, "the preview card doesn't follow the pick: " .. previewButtons())
  for _, t in ipairs({ "BOW", "WAVE", "DANCE", "CHICKEN", "KISS" }) do local c = chip(t) c.__scripts.OnClick(c) end
  assert(#f.emotePick == 8, "more than eight picked: " .. #f.emotePick)
  assert(P.emotebar.emotes[1] == "SPIT", "saved before the button")
  local esave = find("Save emote buttons")
  esave.__scripts.OnClick(esave)
  assert(P.emotebar.enabled and P.emotebar.emotes[1] == "LAUGH" and P.emotebar.emotes[8] == "CHICKEN", "Save didn't keep the pick")
  P.emotebar.emotes = { "SPIT", "LAUGH", "CRY", "ROAR" }
  -- then the Enemy radar (2.8): off for players updating, until they turn it on here
  assert(g.radarOffer == "shown" and P.radar.enabled == false, "updating should leave the radar off and offered")
  assert(f.page == "radar" and f.radarPage.__shown and not f.lookPage.__shown and f.chain, "the popup should open on the radar")
  assert(not f.olderBtn.__shown, "the 2.7 link shows while 2.7's screens come next anyway")
  assert(f.radarStage and f.radarPreview, "no radar preview")
  -- the preview runs: a sample player on the card, joining the list
  local tick = f.radarStage.__scripts.OnUpdate
  assert(tick, "the radar preview doesn't run")
  tick(f.radarStage, 0.5)
  assert(f.radarPreview.alert.name:GetText() == ns.radar.SAMPLES[1].name, "the preview shows no player")
  assert(f.radarPreview.list.rows[1].name:GetText():find(ns.radar.SAMPLES[1].name, 1, true) == 1, "the preview list is empty")
  assert(#played == 0, "the radar preview played a sound before one was picked")
  local sonar = find("Sonar")
  sonar.__scripts.OnClick(sonar)
  f.radarStage.__scripts.OnUpdate(f.radarStage, 0.1)
  assert(f.radarPick.kit == "sonar" and #played == 1 and played[1]:find("sonar.ogg", 1, true), "picking Sonar didn't play it")
  local flaggedCard = find("Only when I'm flagged")
  flaggedCard.__scripts.OnClick(flaggedCard)
  assert(P.radar.enabled == false, "the radar turned on before the button")
  local ron = find("Turn on radar")
  ron.__scripts.OnClick(ron)
  assert(P.radar.enabled == true and P.radar.kit == "sonar" and P.radar.sound and P.radar.mineflagged and P.radar.list,
    "Turn on radar didn't save the picks")
  assert(f.__shown and f.page == 1, "after the radar, 2.7's screens should follow")
  P.radar.kit, P.radar.mineflagged, P.radar.list = "simmer", false, false
  played = {}
  -- screen 1 is the new look (on the look they had); Next goes to Assists
  assert(f.page == 1 and f.lookPage.__shown and not f.assistPage.__shown, "the popup should open on the look")
  local nextBtn = find("Next: Assists   >")
  assert(nextBtn, "no Next button")
  nextBtn.__scripts.OnClick(nextBtn)
  assert(f.page == 2 and f.assistPage.__shown and not f.lookPage.__shown, "Next didn't go to Assists")
  local blaster = find("BLASTER")
  assert(blaster, "no Blaster card")
  blaster.__scripts.OnClick(blaster); runTimers()
  assert(levels("blaster") == "12345", "picking Blaster didn't play its climb: " .. levels("blaster"))
  assert(f.pick.set == "blaster")
  local seen = false
  for _, fs in ipairs(FONTSTRINGS) do if fs.__text == "ASSIST x5!" then seen = true end end
  assert(seen, "the stage didn't show the climb")
  -- None: the callouts without a sound
  local none = find("NONE")
  played = {}
  none.__scripts.OnClick(none); runTimers()
  assert(f.pick.set == "none" and #played == 0, "None played a sound")
  blaster.__scripts.OnClick(blaster); runTimers()
  -- where: battlegrounds on, world off at first; a click flips world on
  assert(f.pick.bg and not f.pick.world)
  local world = find("World PvP")
  world.__scripts.OnClick(world)
  assert(f.pick.world, "World PvP card didn't switch on")
  -- nothing saved until the button
  assert(P.doassist == false and P.assistset == "stars", "the popup changed settings before Turn on")
  local on = find("Turn on assists")
  on.__scripts.OnClick(on)
  assert(P.doassist and P.doassistworld and P.assistset == "blaster", "Turn on didn't save the picks")
  assert(not f.__shown, "the popup didn't close")
  -- only once
  fire("PLAYER_ENTERING_WORLD", false, false); runTimers()
  assert(not f.__shown, "the assists popup came back")
  -- No thanks leaves them off
  P.doassist, P.doassistworld = false, false
  ns.ui.openAssistsNews(2)
  local no = find("No thanks")
  no.__scripts.OnClick(no)
  assert(P.doassist == false and not f.__shown, "No thanks turned assists on")
  -- the Patch notes page's switch: no popup after an update, and nothing left waiting
  assert(g.whatsNewPopup == true, "the What's new popup should be on by default")
  g.whatsNewPopup, g.emotesOffer, g.v3Offer = false, "pending", "pending"
  f:Hide()
  sp.assistsOfferQueued = false
  fire("PLAYER_ENTERING_WORLD", false, false); runTimers()
  assert(not f.__shown and g.emotesOffer == "shown" and g.v3Offer == "shown", "the popup opened while switched off")
  g.whatsNewPopup = true
  -- /sks new opens on 3.0 alone: Got it closes it, a card opens its page, a link goes to 2.11
  local wn = ns.ui.openWhatsNew()
  assert(wn.page == "v3" and not wn.chainEmotes and wn.emotesLink.__shown, "/sks new should open on 3.0 alone")
  local gotIt = find("Got it")
  assert(gotIt, "3.0 alone should end with Got it")
  gotIt.__scripts.OnClick(gotIt)
  assert(not wn.__shown, "Got it didn't close What's new")
  wn = ns.ui.openWhatsNew()
  local bountyCard = wn.v3Cards[3]
  bountyCard.__scripts.OnClick(bountyCard)
  assert(not wn.__shown and ns.ui.current == "bounty", "the bounties card didn't open its page: " .. tostring(ns.ui.current))
  wn = ns.ui.openWhatsNew()
  wn.emotesLink.__scripts.OnClick(wn.emotesLink)
  -- the emote buttons alone (a link to the radar); Turn them off closes it
  assert(wn.page == "emotes" and not wn.chainRadar and wn.radarLink.__shown, "the 2.11 link should open the emote buttons alone")
  local eoff = find("Turn them off")
  eoff.__scripts.OnClick(eoff)
  assert(P.emotebar.enabled == false and not wn.__shown, "Turn them off didn't")
  P.emotebar.enabled = true
  -- the radar's No thanks, from its link: off, and closed (no chain)
  wn = ns.ui.openWhatsNew()
  wn.showPage("emotes")
  wn.radarLink.__scripts.OnClick(wn.radarLink)
  assert(wn.page == "radar" and not wn.chain and wn.olderBtn.__shown, "the 2.8 link should open the radar alone")
  local rno = find("No thanks")
  rno.__scripts.OnClick(rno)
  assert(P.radar.enabled == false and not wn.__shown, "the radar's No thanks didn't leave it off")
  P.radar.enabled = true
  -- a new install never sees it
  local savedSeen, savedDone = g.notesSeen, g.setup1Done
  g.notesSeen, g.setup1Done, g.assistsOffer = nil, false, nil
  fire("PLAYER_ENTERING_WORLD", false, false); runTimers()
  assert(g.assistsOffer == nil and not f.__shown, "a new install got the assists popup")
  g.notesSeen, g.setup1Done, g.assistsOffer = savedSeen, savedDone, "shown"
  PlaySoundFile = savedPSF
  P.doassist, P.doassistworld, P.assistset = false, false, "stars"
end)
step("Show in game matches the chosen sample", function()
  ns.ui.open(); ns.ui.show("screen")
  local P = ns.core.db().profile
  local savedPack = P.soundpack
  P.soundpack = "zealot"
  local labels = { Kill = "HEADSHOT!", Rank = "KILLING SPREE!", Multi = "TRIPLE KILL!", Payback = "RETRIBUTION!", Godlike = "GODLIKE!", Gank = "Bully!" }
  local function find(label)
    for _, fs in ipairs(FONTSTRINGS) do
      if fs.__text == label and fs.__parent and fs.__parent.__scripts.OnClick then return fs.__parent end
    end
  end
  local real = assert(find("Show in game"), "no Show in game button")
  for label, want in pairs(labels) do
    local b = assert(find(label), "no sample button " .. label)
    b.__scripts.OnClick(b)
    local played = {}
    local old = PlaySoundFile
    PlaySoundFile = function(f) played[#played + 1] = tostring(f) return true end
    clearShown()
    real.__scripts.OnClick(real)
    PlaySoundFile = old
    local shown = {}
    for _, f in ipairs(FONTSTRINGS) do if f.__text then shown[#shown + 1] = f.__text end end
    shown = table.concat(shown, "|")
    assert(shown:find(want, 1, true), label .. ": expected " .. want .. " on screen, got " .. shown)
    assert(#played > 0, label .. ": no sound")
  end
  P.soundpack = savedPack
end)
step("test kills and deaths leave the real streak alone", function()
  local before, deathsBefore = ns.core.streak()
  ns.core.runTest("kill"); ns.core.runTest("kill")
  local after, deathsAfter = ns.core.streak()
  assert(after == before and deathsAfter == deathsBefore, "test kills changed the streak: " .. before .. " -> " .. after)
  ns.core.runTest("death")
  after, deathsAfter = ns.core.streak()
  assert(after == before and deathsAfter == deathsBefore, "a test death changed the streak")
end)
step("guild board: one row per player, with or without the family name", function()
  local sp = ns.core.special
  local g = ns.core.db().global
  -- a board saved before 1.9.0, with the same player twice
  g.boards = g.boards or {}
  g.boards["Spice Guild"] = { month = sp.monthKey(), players = {
    ["Cora"] = { best = 10, kills = 37, deaths = 22 }, ["Cora Nado"] = { best = 9, kills = 39, deaths = 23 } } }
  local board = sp.board()
  local n = 0
  for _ in pairs(board.players) do n = n + 1 end
  assert(n == 1, "expected one Cora, got " .. n)
  local e = board.players["Cora Nado"]
  assert(e and e.best == 10 and e.kills == 39 and e.deaths == 23, "merge kept the highest, under the full name")
  -- live: a first name only, then the full name with a realm
  sp.boardNote("Rook", 3, 1, 4)
  sp.boardNote("Rook Revels-SomeRealm", 5, 2, 4)
  sp.boardNote("Rook Revels", 5, 2, 4)
  local rows = 0
  for _, entry in ipairs(sp.top(50)) do if entry.name:find("^Rook") then rows = rows + 1; assert(entry.name == "Rook Revels" or entry.name == "Rook", entry.name) end end
  assert(rows <= 2, "Rook listed " .. rows .. " times")
  assert(not board.players["Rook"] and board.players["Rook Revels"].best == 5, "Rook should join Rook Revels")
  -- a mute by either name covers both
  local F = ns.friends
  F.mute("Cora", true)
  assert(F.isMuted("Cora Nado") and F.isMuted("Cora-SomeRealm"), "mute by first name")
  F.mute("Cora Nado", false)
  assert(not F.isMuted("Cora"), "unmute")
  g.boards["Spice Guild"] = nil
end)
step("KOS: an enemy target fills in Add, and is added by GUID; sighting sounds", function()
  local K = ns.kos
  local saved = { UnitExists, UnitIsPlayer, UnitCanAttack, UnitGUID, GetUnitName }
  UnitExists = function(u) return u == "target" end
  UnitIsPlayer = function(u) return u == "target" end
  UnitCanAttack = function() return true end
  UnitGUID = function(u) return u == "target" and "Player-1-0777" or nil end
  GetUnitName = function(u) return u == "target" and "Grim" or nil end
  ns.ui.open(); ns.ui.show("kos", true)
  local add
  for _, fs in ipairs(FONTSTRINGS) do
    if fs.__text == "Add" and fs.__parent and fs.__parent.__scripts.OnClick then add = fs.__parent end
  end
  assert(add, "no Add button")
  add.__scripts.OnClick(add); runTimers()
  local e = K.entry("Player-1-0777")
  assert(e and e.name == "Grim" and not e.unconfirmed, "the target wasn't added by GUID")
  K.remove("Player-1-0777")
  -- /sks kos with the target's name (any case) adds them by GUID too
  GetUnitName = function(u) return u == "target" and "Grim Reaper" or nil end
  SlashCmdList.SPICYKILLSTREAKS("kos grim")
  e = K.entry("Player-1-0777")
  assert(e and not e.unconfirmed, "/sks kos <target> wasn't added by GUID")
  K.remove("Player-1-0777")
  UnitExists, UnitIsPlayer, UnitCanAttack, UnitGUID, GetUnitName = unpack(saved)
  -- sighting sounds: a kit by name, the raid warning when the client lacks it
  local kits, files = {}, {}
  local oldPS, oldPSF, oldKit = PlaySound, PlaySoundFile, rawget(_G, "SOUNDKIT")
  PlaySound = function(id) kits[#kits + 1] = id return true end
  PlaySoundFile = function(f) files[#files + 1] = f return true end
  SOUNDKIT = { ALARM_CLOCK_WARNING_3 = 12889 }
  K.playSight("alarm", true); K.playSight("queue", true); K.playSight("drum", true); K.playSight("agony", true); K.playSight("chime", true)
  PlaySound, PlaySoundFile, SOUNDKIT = oldPS, oldPSF, oldKit
  assert(kits[1] == 12889 and #kits == 1 and files[1] == 567397 and files[2] == 1487136 and files[3] == 543937 and files[4] == 4191882, "kits " .. #kits .. " files " .. #files)
end)
step("the streak survives a /reload, not a long logout", function()
  local sp, c = ns.core.special, ns.core.db().char
  c.carry = { streak = 7, deaths = 0, rank = 7, at = time() - 30 }
  sp.restoreStreak()
  assert(ns.core.streak() == 7 and c.carry == nil, "streak not carried over")
  sp.saveStreak() -- (what PLAYER_LOGOUT does; firing it would also run AceDB's logout clean-up)
  assert(c.carry and c.carry.streak == 7, "streak not saved at logout")
  c.carry.at = time() - 3600
  sp.restoreStreak()
  assert(ns.core.streak() == 7, "(an old save leaves the current streak as it is)")
  c.carry = { streak = 0, deaths = 0, at = time() }
  sp.restoreStreak()
  assert(ns.core.streak() == 0)
end)
step("the game's 'no player named' for our hidden whisper is hidden, and they aren't asked again", function()
  local sp, F = ns.core.special, ns.friends
  local targets = {}
  local old = C_ChatInfo.SendAddonMessage
  C_ChatInfo.SendAddonMessage = function(_, _, channel, target) targets[#targets + 1] = tostring(target) return 0 end
  ns.core.sendAddonMessage("F?\t1.0.0", "WHISPER", "Festering Rotshaft")
  C_ChatInfo.SendAddonMessage = old
  assert(targets[1] == "Festering Rotshaft", "whispered " .. tostring(targets[1]))
  ERR_CHAT_PLAYER_NOT_FOUND_S = "No player named '%s' is currently playing."
  sp.notFoundPattern = nil
  assert(sp.hideNotFound(nil, "CHAT_MSG_SYSTEM", "No player named 'Festering Rotshaft' is currently playing.") == true)
  assert(F.cantReach["festeringrotshaft"], "not remembered as unreachable")
  assert(sp.hideNotFound(nil, "CHAT_MSG_SYSTEM", "No player named 'Somebody' is currently playing.") == false)
  assert(sp.hideNotFound(nil, "CHAT_MSG_SYSTEM", "You have learned a new spell.") == false)
  F.cantReach["festeringrotshaft"] = nil
end)
step("Do not kill: add the target, reminded once, on the tooltip, off the KOS list", function()
  local K = ns.kos
  local saved = { UnitExists, UnitIsPlayer, UnitCanAttack, UnitGUID, GetUnitName, UnitIsUnit }
  UnitExists = function(u) return u == "target" end
  UnitIsPlayer = function(u) return u == "target" end
  UnitCanAttack = function() return true end
  UnitIsUnit = function() return false end
  UnitGUID = function(u) return u == "target" and "Player-1-0888" or nil end
  GetUnitName = function(u) return u == "target" and "Pal Friendly" or nil end
  K.add("Player-1-0888", "Pal Friendly")
  SlashCmdList.SPICYKILLSTREAKS("dnk pal")
  assert(K.dnkFind("Player-1-0888"), "not on Do not kill")
  assert(not K.entry("Player-1-0888"), "still on the KOS list")
  local said = {}
  local oldPrint = print
  print = function(...) said[#said + 1] = table.concat({ ... }, " ") end
  fire("PLAYER_TARGET_CHANGED"); fire("PLAYER_TARGET_CHANGED")
  print = oldPrint
  local n = 0
  for _, line in ipairs(said) do if line:find("Do not kill list", 1, true) then n = n + 1 end end
  assert(n == 1, "expected one reminder, got " .. n)
  assert(K.tooltipLine("target") == "Do not kill")
  local lines = {}
  local tip = { GetUnit = function() return "Pal", "target" end, AddLine = function(_, l) lines[#lines + 1] = l end, Show = function() end }
  K.onTooltip(tip)
  assert(lines[1] == "Do not kill", "tooltip: " .. tostring(lines[1]))
  -- a typed name, then the page with its card
  assert(K.dnkAdd(nil, "Someone Else"))
  ns.ui.open(); ns.ui.show("kos", true)
  -- back to KOS: off Do not kill
  K.add("Player-1-0888", "Pal Friendly")
  assert(not K.dnkFind("Player-1-0888") and K.tooltipLine("target") == "KOS list")
  K.remove("Player-1-0888")
  for _, item in ipairs(K.dnkSorted()) do K.dnkRemove(item.key) end
  UnitExists, UnitIsPlayer, UnitCanAttack, UnitGUID, GetUnitName, UnitIsUnit = unpack(saved)
end)
step("KOS guild sharing: theirs on our tooltips, ours in answer, on by default", function()
  local K = ns.kos
  local P = ns.core.db().profile
  assert(P.kos.guildshare == true, "guild sharing should be on by default")
  P.kos.guildshare = false
  local saved = { UnitIsPlayer, UnitGUID }
  UnitIsPlayer = function() return true end
  UnitGUID = function() return "Player-1-0999" end
  local msg = table.concat({ "G", "1.12.0", "L", "Spice Guild", "K:Player-1-0999:Badguy;D:Player-1-0998:Niceguy" }, "\t")
  fire("CHAT_MSG_ADDON", "SpicyKS", msg, "GUILD", "Bob")
  assert(K.guildLine("mouseover") == nil, "shown while sharing is off")
  P.kos.guildshare, P.sync.shareguild = true, true
  K.add("Player-1-0997", "Mine")
  local sent = {}
  local old = C_ChatInfo.SendAddonMessage
  C_ChatInfo.SendAddonMessage = function(_, m, channel) sent[#sent + 1] = channel .. ":" .. m return 0 end
  fire("CHAT_MSG_ADDON", "SpicyKS", msg, "GUILD", "Bob")
  runTimers(); runTimers()
  C_ChatInfo.SendAddonMessage = old
  local line = K.guildLine("mouseover")
  assert(line == "Guild KOS (Bob)", tostring(line))
  local answered = false
  for _, m in ipairs(sent) do if m:find("^GUILD:G\t[^\t]+\tR\t") and m:find("Player-1-0997", 1, true) then answered = true end end
  assert(answered, "no answer with our list: " .. table.concat(sent, " / "))
  -- taken off by Bob
  fire("CHAT_MSG_ADDON", "SpicyKS", table.concat({ "G", "1.12.0", "-", "Spice Guild", "Player-1-0999" }, "\t"), "GUILD", "Bob")
  assert(K.guildLine("mouseover") == nil, "still shown after Bob removed them")
  UnitGUID = function() return "Player-1-0998" end
  assert(K.guildLine("mouseover") == "Guild: Do not kill (Bob)")
  -- a long list goes out in several messages, the rest marked "+"
  local items = {}
  for i = 1, 30 do items[i] = { k = "K", guid = "Player-1-1" .. string.format("%03d", i), name = "Someone" .. i } end
  sent = {}
  C_ChatInfo.SendAddonMessage = function(_, m, channel) sent[#sent + 1] = m return 0 end
  K.guildSend("L", items); runTimers(); runTimers()
  C_ChatInfo.SendAddonMessage = old
  assert(#sent > 1 and sent[1]:find("\tL\t") and sent[2]:find("\t%+\t"), "chunks: " .. #sent)
  for _, m in ipairs(sent) do assert(#m <= 255, "message too long: " .. #m) end
  K.remove("Player-1-0997")
  P.kos.guildshare = false
  UnitIsPlayer, UnitGUID = unpack(saved)
end)
step("the window opens on Home, and the preview follows the page", function()
  local function button(label)
    -- (in the window that's open: a style switch leaves the old window's hidden buttons behind)
    local win = rawget(_G, "SpicyKillStreaksWindow")
    local function inWin(o)
      while o do if o == win then return true end o = o.__parent end
    end
    for _, fs in ipairs(FONTSTRINGS) do
      if fs.__text == label and fs.__parent and fs.__parent.__scripts.OnClick and inWin(fs) then return fs.__parent end
    end
  end
  ns.ui.open()
  ns.ui.show("kudos")
  local friendsKill = button("Friend's kill")
  assert(friendsKill and friendsKill.__shown, "Kudos page: no Kudos samples in the preview")
  local real = button("Show in game")
  real.__scripts.OnClick(real) -- the Kudos sample in game
  ns.ui.show("kos")
  local sighting = button("Sighting")
  assert(sighting and sighting.__shown, "KOS page: no KOS samples")
  ns.ui.show("board")
  assert(not real.__shown, "the Guild board shouldn't show a preview")
  assert(not sighting.__shown, "the sample buttons should hide with it")
  ns.ui.show("screen")
  assert(real.__shown and button("Godlike") and button("Godlike").__shown, "callouts preview back on Screen")
  if ns.kudos then ns.kudos.clear() end
end)
step("At War: officers declare, kills earn Scoville, sightings alert, the kill goal ends it", function()
  local W = ns.war
  local P = ns.core.db().profile
  P.sync.shareguild, P.war.enabled, P.war.resting = true, true, true
  local saved = { GetGuildInfo, GetNumGuildMembers, GetGuildRosterInfo, UnitExists, UnitIsPlayer, UnitGUID, UnitName,
    UnitCanAttack, GetPlayerInfoByGUID, IsInInstance, UnitLevel }
  local myRank = 3
  GetGuildInfo = function(u) if u == "player" then return "Spice Guild", "Rank", myRank end return "Bad Company" end
  GetNumGuildMembers = function() return 2 end
  GetGuildRosterInfo = function(i) if i == 1 then return "Boss Lady-Realm", "Officer", 1 end return "Peon-Realm", "Member", 4 end
  -- characters sharing a first name: each by their whole name (an alt's rank doesn't hide the officer)
  local plainRoster = GetGuildRosterInfo
  GetNumGuildMembers = function() return 3 end
  GetGuildRosterInfo = function(i)
    return ({ { "Spicy Boss-Realm", "GM", 0 }, { "Spicy Alt-Realm", "Member", 4 }, { "Peon-Realm", "Member", 4 } })[i][1],
      "r", ({ 0, 4, 4 })[i]
  end
  W.forgetRoster()
  assert(W.isOfficer("Spicy Boss-Realm") and W.isOfficer("Spicy Boss"), "the officer wasn't seen past an alt with their first name")
  assert(not W.isOfficer("Spicy Alt-Realm") and not W.isOfficer("Peon-Realm"), "a member counted as an officer")
  assert(W.isOfficer("Spicy-Realm"), "a sender without a family name wasn't matched by first name")
  -- by GUID when the message has one, whatever form the sender's name comes in
  GetGuildRosterInfo = function(i)
    local row = ({ { "Spicy Boss-Realm", 0, "Player-1-00000B05" }, { "Peon-Realm", 4, "Player-1-00000BE0" } })[i] or {}
    return row[1], "r", row[2], nil, nil, nil, nil, nil, nil, nil, nil, nil, nil, nil, nil, nil, row[3]
  end
  GetNumGuildMembers = function() return 2 end
  W.forgetRoster()
  assert(W.isOfficer("Somebody Else-Realm", "Player-1-00000B05") == true, "the officer wasn't found by GUID")
  assert(W.isOfficer("Spicy Boss-Realm", "Player-1-00000BE0") == false, "the GUID didn't win over the name")
  assert(W.isOfficer("Peon-Realm", "Player-1-0000FFFF") == nil, "a name match turned down a sender whose GUID isn't in the roster")
  GetNumGuildMembers, GetGuildRosterInfo = function() return 2 end, plainRoster
  W.forgetRoster()
  local sent, said = {}, {}
  local oldSend, oldPrint = C_ChatInfo.SendAddonMessage, print
  C_ChatInfo.SendAddonMessage = function(_, m, channel) sent[#sent + 1] = m return 0 end
  print = function(...) said[#said + 1] = table.concat({ ... }, " ") end
  -- not an officer: can't declare
  assert(not W.declare("Bad Company", 2, 0), "a member declared war")
  -- a member's "+" is ignored, an officer's is taken
  local function msg(sender, ...) fire("CHAT_MSG_ADDON", "SpicyKS", table.concat({ "Z", "1.15.0", ... }, "\t"), "GUILD", sender) end
  msg("Peon-Realm", "+", "Spice Guild", "Bad Company", "2", "0", tostring(time()))
  assert(not W.against("Bad Company"), "a member's declaration was taken")
  msg("Boss Lady-Realm", "+", "Spice Guild", "Bad Company", "2", "0", tostring(time()))
  assert(W.against("Bad Company"), "the officer's declaration wasn't taken")
  -- the roster not loaded yet (nobody opened the Guild window): asked for, the declaration taken once it comes
  local asked, loaded, fullNum = 0, false, GetNumGuildMembers
  local oldCGI = C_GuildInfo
  C_GuildInfo = setmetatable({ GuildRoster = function() asked = asked + 1 end }, { __index = oldCGI })
  GetNumGuildMembers = function() return loaded and 2 or 0 end
  W.forgetRoster()
  msg("Boss Lady-Realm", "+", "Spice Guild", "Evil Inc", "0", "0", tostring(time()))
  assert(not W.against("Evil Inc") and asked > 0, "the roster wasn't asked for")
  loaded = true
  fire("GUILD_ROSTER_UPDATE")
  assert(W.against("Evil Inc"), "the declaration wasn't taken once the roster came")
  W.store().active[W.guildKey("Evil Inc")] = nil
  -- the roster never comes: trusted after the wait (the sender's addon checked its rank)
  loaded = false
  W.forgetRoster()
  msg("Somebody New-Realm", "+", "Spice Guild", "Never Roster", "0", "0", tostring(time()))
  assert(not W.against("Never Roster"), "not held for the roster")
  W.flushPending()
  assert(W.against("Never Roster"), "a declaration from someone not in the roster wasn't trusted")
  W.store().active[W.guildKey("Never Roster")] = nil
  GetNumGuildMembers, C_GuildInfo = fullNum, oldCGI
  W.forgetRoster()
  -- we meet one: an alert; the tooltip says so
  IsInInstance = function() return false, "none" end
  fire("PLAYER_ENTERING_WORLD", false, false); runTimers()
  UnitExists = function(u) return u == "target" or u == "player" end
  UnitIsPlayer = function(u) return u == "target" end
  UnitCanAttack = function() return true end
  UnitGUID = function(u) if u == "target" then return "Player-1-0900" end return "Player-1-0001" end
  UnitName = function(u) if u == "target" then return "Grim" end return "Tester" end
  UnitLevel = function() return 40 end
  fire("PLAYER_TARGET_CHANGED")
  local out = table.concat(said, "\n")
  assert(out:find("AT WAR: Grim of Bad Company nearby!", 1, true), "no sighting alert: " .. out)
  assert(W.tooltipLine("target") == "At war: Bad Company")
  -- killing them: Scoville, our kill count, and the guild told
  UnitExists = function(u) return u == "player" end
  GetPlayerInfoByGUID = function() return nil, nil, nil, nil, nil, "Grim" end
  sent = {}
  local played = {}
  local oldPSF = PlaySoundFile
  PlaySoundFile = function(f) played[#played + 1] = tostring(f) return true end
  P.dosound = true
  ns.core.db().global.snoozeUntil = 0
  fire("PARTY_KILL", "Player-1-0001", "Player-1-0900")
  runTimers(); runTimers()
  PlaySoundFile = oldPSF
  local heardSizzle, heardKill = false, false
  for _, f in ipairs(played) do
    if f == "566261" then heardSizzle = true elseif f:find("%.ogg$") then heardKill = true end
  end
  assert(heardSizzle and heardKill, "war kill: sizzle and the normal kill sound together: " .. table.concat(played, " "))
  local w, key = W.against("Bad Company")
  -- the page's scoreboard lists us
  for _, f in ipairs(FONTSTRINGS) do if not (f.__parent and f.__parent.__scripts.OnClick) then f.__text = nil end end
  ns.ui.open(); ns.ui.show("war", true)
  local board = {}
  for _, f in ipairs(FONTSTRINGS) do if f.__text then board[#board + 1] = f.__text end end
  board = table.concat(board, "|")
  assert(board:find("SCOREBOARD", 1, true) and board:find("1.  Tester", 1, true), "no scoreboard: " .. board)
  assert(w.ours == 1 and W.rep()[key] == 10, "ours " .. tostring(w.ours) .. " rep " .. tostring(W.rep()[key]))
  local told = false
  for _, m in ipairs(sent) do if m:find("^Z\t[^\t]+\tK\tSpice Guild\tBad Company\tPlayer%-1%-0900") then told = true end end
  assert(told, "the guild wasn't told: " .. table.concat(sent, " / "))
  -- a guildmate's kill takes it to the kill target (2): over, a victory, in the history
  msg("Peon-Realm", "K", "Spice Guild", "Bad Company", "Player-1-0901")
  assert(not W.against("Bad Company"), "the war didn't end at its kill target")
  local h = W.store().history[1]
  assert(h and h.name == "Bad Company" and h.why == "kill goal reached" and h.ours == 2, "history")
  assert(h.top:find("Tester 1", 1, true) and h.top:find("Peon 1", 1, true), "top killers: " .. tostring(h.top))
  -- the recap keeps the podium, our share and Scoville
  assert(#h.members == 2 and h.people == 2 and h.myKills == 1 and h.myPoints == 10 and h.myScoville == 10,
    "recap data: " .. tostring(h.myKills) .. " " .. tostring(h.myPoints))
  assert(SpicyKillStreaksWarRecap and SpicyKillStreaksWarRecap.__shown, "the recap didn't open")
  -- an officer of ours can declare (and end) a war
  myRank = 1
  sent = {}
  assert(W.declare("Rival Crew", 0, 7))
  assert(sent[1] and sent[1]:find("\t%+\tSpice Guild\tRival Crew\t0\t%d+"), tostring(sent[1]))
  local f9 = select(9, strsplit("\t", sent[1]))
  assert(f9 and f9:find("^Player%-") and W.GUID_AT["+"] == 9, "the declaration doesn't carry our GUID: " .. tostring(sent[1]))
  ns.ui.open(); ns.ui.show("war", true)
  assert(W.makePeace("Rival Crew") and not W.against("Rival Crew"))
  -- an officer gets a card to post the end in guild chat (a click: the game needs one)
  local post
  for _, fs in ipairs(FONTSTRINGS) do
    if fs.__text == "Post to guild" and fs.__parent and fs.__parent.__scripts.OnClick then post = fs.__parent end
  end
  assert(post, "no Post to guild button on the recap")
  local posted
  local oldChat = SendChatMessage
  SendChatMessage = function(m, channel) posted = channel .. ": " .. m end
  post.__scripts.OnClick(post)
  SendChatMessage = oldChat
  assert(posted and posted:find("^GUILD: {skull} War with Rival Crew is over: 0 kills in 1 hour!"), tostring(posted))
  assert(rawget(_G, "SpicyKillStreaksWarRecap") and SpicyKillStreaksWarRecap.__shown, "no war recap for everyone")
  C_ChatInfo.SendAddonMessage, print = oldSend, oldPrint
  GetGuildInfo, GetNumGuildMembers, GetGuildRosterInfo, UnitExists, UnitIsPlayer, UnitGUID, UnitName,
    UnitCanAttack, GetPlayerInfoByGUID, IsInInstance, UnitLevel = unpack(saved)
  W.forgetRoster()
  W.store().history = {}
end)
step("one death counts once, even when the game sends PLAYER_DEAD twice (a pet out)", function()
  local saved = { IsInInstance, UnitIsDeadOrGhost }
  IsInInstance = function() return false, "none" end
  local dead = true
  UnitIsDeadOrGhost = function() return dead end
  local function deaths() local _, d = ns.core.streak() return d end
  local before = deaths()
  fire("PLAYER_DEAD")
  for _ = 1, 6 do runTimers() end
  fire("PLAYER_DEAD") -- the second one, a moment later
  for _ = 1, 6 do runTimers() end
  assert(deaths() == before + 1, "counted " .. (deaths() - before) .. " deaths for one")
  -- released (still a ghost): not alive yet
  fire("PLAYER_ALIVE")
  fire("PLAYER_DEAD")
  for _ = 1, 6 do runTimers() end
  assert(deaths() == before + 1, "a ghost's PLAYER_DEAD counted")
  -- back alive, then a real second death
  dead = false
  fire("PLAYER_UNGHOST")
  dead = true
  fire("PLAYER_DEAD")
  for _ = 1, 6 do runTimers() end
  assert(deaths() == before + 2, "the next real death wasn't counted")
  dead = false
  fire("PLAYER_ALIVE")
  IsInInstance, UnitIsDeadOrGhost = unpack(saved)
end)
step("Classic and Modern: the setup's first choice, the extras off, one page for everything", function()
  local P = ns.core.db().profile
  -- the setup starts with the choice, Modern picked
  SlashCmdList.SPICYKILLSTREAKS("setup")
  assert(ns.ui.mode() == "modern")
  ns.ui.setupStep(1)
  -- Classic: fewer steps, the extras switched off, the Classic page and its own menu
  ns.ui.setMode("classic")
  assert(not P.kudos.give and not P.kos.enabled and not P.war.enabled and not P.aid.enabled and not P.sync.shareguild
    and not P.dogank, "Classic left an extra on")
  assert(P.doheadshot and P.doretribution, "Classic switched a classic callout off")
  for n = 1, 6 do ns.ui.setupStep(n) end -- (5 steps; 6 stays on the last)
  ns.ui.open()
  assert(ns.ui.current == "classic", "Classic opens on " .. tostring(ns.ui.current))
  -- back to Modern: the extras come back
  ns.ui.setMode("modern")
  assert(P.kudos.give and P.kos.enabled and P.war.enabled and P.sync.shareguild, "Modern didn't put the extras back")
  assert(ns.ui.current == "home", "Modern shows " .. tostring(ns.ui.current))
  for n = 1, 7 do ns.ui.setupStep(n) end
  ns.ui.openSetup(); ns.core.finishSetup(true)
end)
step("Female, Sexy and Baby play their own sounds for lines they don't have", function()
  local P = ns.core.db().profile
  local saved = P.soundpack
  P.dosound = true
  ns.core.db().global.snoozeUntil = 0
  local played = {}
  local old = PlaySoundFile
  PlaySoundFile = function(f) played[#played + 1] = tostring(f) return true end
  P.soundpack = "female"
  ns.core.playSound("headshot.ogg"); ns.core.playSound("pancake.ogg"); ns.core.playSound("retribution.ogg")
  ns.core.playSound("triplekill.ogg")
  P.soundpack = "sexy"
  ns.core.playSound("firstblood.ogg")
  P.soundpack = "male"
  ns.core.playSound("headshot.ogg")
  PlaySoundFile = old
  P.soundpack = saved
  local all = table.concat(played, " ")
  assert(played[1]:find("female\\ownage%.ogg$"), "female headshot: " .. all)
  assert(played[2]:find("female\\humiliation%.ogg$"), "female pancake: " .. all)
  assert(played[3]:find("female\\%a+%.ogg$") and not played[3]:find("retribution"), "female retribution: " .. all)
  assert(played[4]:find("female\\multikill%.ogg$"), "female triple kill: " .. all)
  assert(played[5]:find("sexy\\firstblood%.ogg$"), "sexy keeps its own First Blood: " .. all)
  assert(played[6]:find("sounds\\headshot%.ogg$", 1), "male unchanged: " .. all)
  -- no Headshot with a voice that lacks it: the first kill of a streak is a plain kill
  assert(not ns.core.special.hasHeadshot("female") and ns.core.special.hasHeadshot("male")
    and ns.core.special.hasHeadshot("zealot"), "hasHeadshot wrong")
end)
step("search: every page's settings; a result opens its page", function()
  local ui = ns.ui
  ui.open(); ui.forgetSearch()
  local function find(results, label)
    for _, e in ipairs(results) do if e.text == label then return e end end
  end
  local sparkles = find(ui.search("sparkle"), "Sparkles")
  assert(sparkles and sparkles.page == "screen", "Sparkles not found on Look")
  assert(find(ui.search("loud"), "Play sounds"), "everyday words: 'loud' should find Play sounds")
  assert(#ui.search("zzzzqq") == 0)
  assert(find(ui.search("voice"), "Voice pack"), "the voice cards are searchable")
  ui.jumpTo(sparkles)
  runTimers()
  assert(ui.current == "screen", "jumped to " .. tostring(ui.current))
  -- nothing is folded away any more
  local shown = {}
  for _, fs in ipairs(FONTSTRINGS) do if fs.__text then shown[fs.__text] = true end end
  assert(shown["Sparkles"] and not shown["+  More options (2)"], "Look's switches should all show")
end)
step("voice cards: click one to pick it", function()
  local P = ns.core.db().profile
  local saved = P.soundpack
  ns.ui.show("sound", true)
  local zealot
  for _, fs in ipairs(FONTSTRINGS) do
    if fs.__text and fs.__text:match("^ZEALOT%s*$") and fs.__parent and fs.__parent.__scripts.OnClick then zealot = fs.__parent end
  end
  assert(zealot, "no Zealot card on the Sound page")
  zealot.__scripts.OnClick(zealot)
  assert(P.soundpack == "zealot")
  P.soundpack = saved
  -- a status on each card (Zealot has every line now, Baby doesn't), the details on hover
  local baby
  for _, fs in ipairs(FONTSTRINGS) do
    if fs.__text and fs.__text:match("^BABY%s*$") and fs.__parent and fs.__parent.__scripts.OnClick then baby = fs.__parent end
  end
  local status = {}
  for _, fs in ipairs(FONTSTRINGS) do
    if fs.__parent == zealot and (fs.__text == "Complete" or fs.__text == "Incomplete") then status.zealot = fs.__text end
    if baby and fs.__parent == baby and (fs.__text == "Complete" or fs.__text == "Incomplete") then status.baby = fs.__text end
  end
  assert(status.zealot == "Complete" and status.baby == "Incomplete", "voice card statuses wrong")
  assert(zealot.__scripts.OnEnter, "no tooltip on the voice cards")
  zealot.__scripts.OnEnter(zealot)
  zealot.__scripts.OnLeave(zealot)
end)
step("bundles: the defaults match one, picking one sets its switches, a mix is Custom", function()
  local P = ns.core.db().profile
  local function button(label) -- (the newest: the page just built, not a menu button with the same name)
    for i = #FONTSTRINGS, 1, -1 do
      local fs = FONTSTRINGS[i]
      if fs.__text == label and fs.__parent and fs.__parent.__scripts.OnClick then return fs.__parent end
    end
  end
  local function noteSays(text)
    for _, fs in ipairs(FONTSTRINGS) do if fs.__text and fs.__text:find(text, 1, true) then return true end end
  end
  local saved = { P.doscreen, P.fx.fancytext, P.fx.sparkles, P.fx.flash, P.sync.shareparty, P.sync.shareguild, P.sync.sharefriends,
    P.sync.party.sound, P.sync.guild.text, P.dogank, P.dobiggame }
  -- Look: effects
  ns.ui.show("screen", true)
  local plain = button("Plain")
  assert(plain, "no effects bundle on Look")
  plain.__scripts.OnClick(plain)
  assert(P.doscreen and not P.fx.fancytext and not P.fx.sparkles and not P.fx.flash, "Plain didn't set the effects")
  button("Max").__scripts.OnClick(button("Max"))
  assert(P.fx.fancytext and P.fx.sparkles and P.fx.flash)
  -- Sharing: who and how loud
  ns.ui.show("friends", true)
  button("Party").__scripts.OnClick(button("Party"))
  assert(P.sync.shareparty and not P.sync.shareguild and not P.sync.sharefriends, "Party didn't set sharing")
  button("Chat only").__scripts.OnClick(button("Chat only"))
  assert(P.sync.party.feed and not P.sync.party.text and not P.sync.guild.sound, "Chat only didn't set their kills")
  -- a switch of your own: Custom
  P.sync.party.sound = true
  ns.ui.show("friends", true)
  assert(noteSays("your own mix"), "a mix should say Custom")
  button("Party & guild").__scripts.OnClick(button("Party & guild"))
  button("Loud").__scripts.OnClick(button("Loud"))
  -- Callouts
  ns.ui.show("announcer", true)
  assert(not button("Custom"), "the callouts still have a Custom button")
  -- a new profile is All the spice (assists, off until turned on, aren't part of it)
  local d = ns.core.defaults.profile
  for _, k in ipairs(ns.ui.bundles.callouts.classic) do assert(d[k], "default off: " .. k) end
  for _, k in ipairs(ns.ui.bundles.callouts.extra) do assert(d[k], "default off: " .. k) end
  button("The basics").__scripts.OnClick(button("The basics"))
  assert(P.doheadshot and P.doretribution and not P.dogank and not P.dobiggame, "The basics callouts")
  button("All the spice").__scripts.OnClick(button("All the spice"))
  assert(P.dogank and P.dobiggame and P.doflagsounds, "All the spice")
  -- a switch of your own: neither lit, and the note says so
  P.dogank = false
  ns.ui.show("announcer", true)
  assert(noteSays("Your own mix, set below."), "a callouts mix should say so")
  P.doscreen, P.fx.fancytext, P.fx.sparkles, P.fx.flash, P.sync.shareparty, P.sync.shareguild, P.sync.sharefriends,
    P.sync.party.sound, P.sync.guild.text, P.dogank, P.dobiggame = unpack(saved)
end)
step("unreal style section", function() ns.core.db().profile.style = "ut"; ns.ui.show("announcer") end)
step("flamboyant preview", function() ns.core.db().profile.soundpack = "flamboyant"; ns.ui.show("screen") end)
step("setup opens", function() SlashCmdList.SPICYKILLSTREAKS("setup"); assert(rawget(_G, "SpicyKillStreaksSetup").__shown) end)
for n = 1, 7 do step("setup step " .. n, function() ns.ui.setupStep(n) end) end
step("setup at sharing", function() ns.ui.openSetup(true) end)
step("the setup: mode, theme, voice, flair, sharing, kudos, done; who sees my kills sets sharing; done links to the pages", function()
  local P = ns.core.db().profile
  local function shown(text)
    for i = #FONTSTRINGS, 1, -1 do if FONTSTRINGS[i].__text == text then return FONTSTRINGS[i] end end
  end
  ns.ui.setMode("modern")
  ns.ui.openSetup()
  -- step 2: the look, Classic WoW and every Modern style as one choice; a click switches at once and
  -- the setup stays on the step
  ns.ui.setupStep(2)
  assert(shown("Pick a look"), "step 2 isn't Pick a look")
  local function lookCard(key)
    local page = rawget(_G, "SpicyKillStreaksSetup").pages[9]
    for _, b in ipairs(page.lookCards) do if b.key == key then return b end end
  end
  assert(#rawget(_G, "SpicyKillStreaksSetup").pages[9].lookCards == #ns.ui.styleOrder() + 1, "Classic WoW and every style")
  local classicCard = lookCard("classic")
  classicCard.__scripts.OnClick(classicCard); runTimers()
  assert(ns.ui.theme() == "classic", "Classic WoW didn't set the theme")
  local arcade = lookCard("arcade")
  arcade.__scripts.OnClick(arcade); runTimers()
  assert(ns.ui.theme() == "spicy" and P.theme == "spicy" and ns.ui.style() == "arcade", "Synthwave didn't set Modern and its style")
  local rebuilt = rawget(_G, "SpicyKillStreaksSetup")
  assert(rebuilt.__shown and rebuilt.title:GetText() == "Pick a look", "the setup didn't stay on the look step")
  assert(lookCard("arcade").check.__shown and not lookCard("classic").check.__shown, "the picked look isn't ticked")
  local original = lookCard("original")
  original.__scripts.OnClick(original); runTimers()
  assert(ns.ui.theme() == "spicy" and ns.ui.style() == "original", "the Original didn't set back")
  ns.ui.setupStep(5)
  assert(shown("Who sees your kills?"), "step 5 isn't Who sees your kills")
  local party = shown("Party")
  assert(party and party.__parent.__scripts.OnClick, "no Party card")
  party.__parent.__scripts.OnClick(party.__parent)
  assert(P.sync.shareparty and not P.sync.shareguild, "Party didn't set sharing")
  local guild = shown("Party & guild")
  guild.__parent.__scripts.OnClick(guild.__parent)
  assert(P.sync.shareguild, "Party & guild didn't set sharing")
  -- the Instances choices: there with sharing, hidden with Just me
  local dungeons
  for i = #FONTSTRINGS, 1, -1 do
    local fs = FONTSTRINGS[i]
    local card = fs.__parent
    if fs.__text == "Dungeons" and card and card.__parent and card.__parent.__parent == rawget(_G, "SpicyKillStreaksSetup") then
      dungeons = fs break
    end
  end
  assert(dungeons, "no Dungeons choice in the setup")
  dungeons.__parent.__scripts.OnClick(dungeons.__parent)
  assert(P.sync.dungeonfeed, "the setup's Dungeons didn't switch it on")
  dungeons.__parent.__scripts.OnClick(dungeons.__parent)
  local me = shown("Nobody sees your kills, and you don't see anyone's.")
  me.__parent.__scripts.OnClick(me.__parent)
  assert(dungeons.__parent.__hid, "Dungeons should hide with Just me")
  guild.__parent.__scripts.OnClick(guild.__parent)
  -- step 6: Kudos, on or off, with the real cards as a preview
  ns.ui.setupStep(6)
  assert(shown("Kudos") and shown("No cards, and no kudos shown"), "step 6 isn't Kudos")
  assert(ns.preview.playing() == "offer", "the Kudos step should start with a friend's kill")
  runTimers()
  assert(ns.preview.playing() == "got", "then the kudos for yours, by itself")
  -- (the cards by their descriptions: "On" and "Off" are on other pages too)
  local off = shown("No cards, and no kudos shown")
  off.__parent.__scripts.OnClick(off.__parent)
  assert(not P.kudos.give and not P.kudos.receive, "Off didn't switch Kudos off")
  local on = shown("Cards for friends' kills and deaths, and their kudos for yours")
  on.__parent.__scripts.OnClick(on.__parent)
  assert(P.kudos.give and P.kudos.receive, "On didn't switch Kudos on")
  ns.ui.setupStep(9)
  assert(shown("S T E P   7   O F   7"), "Modern should have 7 steps")
  local kos = shown("KOS list")
  for i = #FONTSTRINGS, 1, -1 do
    local fs = FONTSTRINGS[i]
    if fs.__text == "KOS list" and fs.__parent and fs.__parent.__scripts.OnClick then kos = fs.__parent break end
  end
  kos.__scripts.OnClick(kos)
  assert(ns.ui.current == "kos", "Done's KOS list link didn't open the page")
end)
local mini = rawget(_G, "SpicyKillStreaksMinimapButton")
step("minimap left click", function() mini.__scripts.OnClick(mini, "LeftButton") end)
step("minimap right click menu", function() mini.__scripts.OnClick(mini, "RightButton"); assert(rawget(_G, "SpicyKillStreaksMinimapMenu").__shown) end)
step("minimap tooltip", function() mini.__scripts.OnEnter(mini) end)
step("minimap drag", function() mini.__scripts.OnDragStart(mini); mini.__scripts.OnUpdate(mini) end)
step("snooze + badge", function() ns.core.special.snooze(30); ns.ui.updateMinimap(); assert(ns.core.special.snoozedUntil()) end)
step("menu with snooze", function() mini.__scripts.OnClick(mini, "RightButton"); mini.__scripts.OnClick(mini, "RightButton") end)
step("sound board plays", function() for _, e in ipairs(ns.core.special.soundBoard()) do if not e.section then ns.core.special.playForced(e[3]) end end end)
-- (The classic AceConfig window needs WoW's own templates, which the fake API lacks; it is
-- unchanged library code, so these buttons are left out here.)
ns.core.openStats = function() end
-- Click every control on every page: switches, dropdowns (and the rows of their lists), sliders,
-- text boxes and buttons
for _, id in ipairs({ "home", "classic", "announcer", "sound", "screen", "heat", "friends", "aid", "kudos", "kos", "bounty", "war", "challenges", "records", "stats", "board", "extras", "soundboard", "about", "news" }) do
  step("every control on " .. id, function()
    ns.ui.open()
    local before = #ALLFRAMES
    ns.ui.show(id, true)
    local made = {}
    for i = before + 1, #ALLFRAMES do made[#made + 1] = ALLFRAMES[i] end
    for _, f in ipairs(made) do
      local sc = f.__scripts
      if sc.OnClick then
        sc.OnClick(f, "LeftButton")
        -- a dropdown's list: pick its first row
        local list = rawget(_G, "SpicyKillStreaksDropdown")
        if list and list.__shown then
          for _, row in ipairs(list.rows) do if row.__scripts.OnClick then row.__scripts.OnClick(row) break end end
        end
      end
      if sc.OnValueChanged then sc.OnValueChanged(f, 1) end
      if sc.OnEnterPressed then sc.OnEnterPressed(f) end
      if sc.OnMouseWheel then sc.OnMouseWheel(f, -1) end
    end
    ns.ui.open()
  end)
end
step("theme: players updating from before 2.7.0 keep their look (Modern, unless they had picked Classic WoW)", function()
  local g, P, sp = ns.core.db().global, ns.core.db().profile, ns.core.special
  local was = { g.notesSeen, g.assistsOffer, P.theme, sp.assistsOfferQueued }
  SpicyKillStreaksDB.profiles = SpicyKillStreaksDB.profiles or {}
  local picked, blank = { theme = "classic" }, {}
  SpicyKillStreaksDB.profiles["Test - A"], SpicyKillStreaksDB.profiles["Test - B"] = picked, blank
  g.notesSeen, g.assistsOffer, P.theme, sp.assistsOfferQueued = "2.6.1", "shown", nil, true
  fire("PLAYER_ENTERING_WORLD", false, false)
  assert(P.theme == "spicy" and blank.theme == "spicy", "an existing player's look changed to Classic WoW")
  assert(picked.theme == "classic", "a player who picked Classic WoW lost it")
  -- once only: Classic WoW picked after the update stays
  ns.ui.setTheme("classic")
  fire("PLAYER_ENTERING_WORLD", false, false)
  assert(ns.ui.theme() == "classic", "the update moved the theme again")
  SpicyKillStreaksDB.profiles["Test - A"], SpicyKillStreaksDB.profiles["Test - B"] = nil, nil
  g.notesSeen, g.assistsOffer, P.theme, sp.assistsOfferQueued = was[1], was[2], was[3], was[4]
end)
step("Classic WoW theme: the setup, What's new, Assists, match summary and war recap use WoW's dialog look", function()
  local function dialog(f) return f and f.__backdrop and tostring(f.__backdrop.edgeFile):find("DialogBox") ~= nil end
  local was = ns.core.db().profile.theme
  ns.ui.setTheme("classic")
  ns.ui.openSetup()
  local setup = rawget(_G, "SpicyKillStreaksSetup")
  assert(dialog(setup), "setup not in the dialog look")
  ns.ui.setupStep(2)
  -- picking Spicy on the theme step builds the setup again in it, on the same step
  ns.ui.setTheme("spicy")
  ns.ui.reskinSetup()
  local spicy = rawget(_G, "SpicyKillStreaksSetup")
  assert(spicy ~= setup and spicy.__shown and not setup.__shown and not dialog(spicy), "setup not rebuilt in Spicy")
  assert(spicy.title:GetText() == "Pick a look", "not on the same step: " .. tostring(spicy.title:GetText()))
  ns.core.finishSetup(true)
  ns.ui.setTheme("classic")
  local wn = ns.ui.openWhatsNew()
  assert(dialog(wn), "What's new not in the dialog look")
  wn:Hide()
  ns.ui.setTheme("spicy")
  local wn2 = ns.ui.openWhatsNew()
  assert(wn2 ~= wn and not dialog(wn2), "What's new not rebuilt in Spicy")
  -- opened again with assists on: it shows what's set, and saves rather than turns on
  local P = ns.core.db().profile
  if P.doassist or P.doassistworld then
    assert(wn2.pick.set == (P.assistset or "stars") and wn2.pick.bg == (P.doassist and true or false), "What's new should show the assists as set")
  end
  wn2:Hide()
  ns.ui.setTheme("classic")
  local an = ns.ui.openAssistsNews()
  assert(dialog(an), "Assists not in the dialog look")
  -- its look cards switch at once, and it stays on that screen
  an.showPage(1)
  local modern
  for _, fs in ipairs(FONTSTRINGS) do
    if fs.__text == "MODERN" and fs.__parent and fs.__parent.__parent == an.lookPage then modern = fs.__parent end
  end
  assert(modern, "no Modern card on the look screen")
  modern.__scripts.OnClick(modern)
  local an1 = ns.ui.assistsNews
  assert(ns.ui.theme() == "spicy" and an1 ~= an and an1.__shown and not dialog(an1) and an1.page == 1, "the look card didn't switch at once")
  an1:Hide()
  ns.ui.setTheme("classic")
  ns.ui.matchSummary({ zone = "Warsong Gulch", kills = 2, best = 2, result = "win" })
  local ms = rawget(_G, "SpicyKillStreaksMatchSummary")
  assert(dialog(ms) and ms.badge.text:GetText() == "VICTORY", "match summary not in the dialog look")
  ms:Hide()
  local wr = ns.ui.warRecap({ name = "Bad Company", at = 0, ended = 0, members = {} })
  assert(dialog(wr), "war recap not in the dialog look")
  -- a new theme shows at once: what's open is built again in it (picks kept)
  local an2 = ns.ui.openAssistsNews()
  an2.pick.set, an2.pick.world = "blaster", true
  ns.ui.setTheme("spicy")
  local wr2 = rawget(_G, "SpicyKillStreaksWarRecap")
  assert(wr2 ~= wr and wr2.__shown and not wr.__shown and not dialog(wr2), "war recap not rebuilt at once")
  local an3 = ns.ui.assistsNews
  assert(an3 ~= an2 and an3.__shown and not dialog(an3), "Assists popup not rebuilt at once")
  assert(an3.pick.set == "blaster" and an3.pick.world, "Assists picks lost")
  an3:Hide() wr2:Hide()
  ns.ui.setTheme(was or "spicy")
end)
step("Assists: picking another sound starts Play from level 1 again", function()
  local P, sp = ns.core.db().profile, ns.core.special
  local savedTheme, savedSet, savedPSF = P.theme, P.assistset, PlaySoundFile
  P.theme, P.assistset = "spicy", "blaster"
  local played = {}
  PlaySoundFile = function(f) played[#played + 1] = tostring(f) return true end
  sp.assistPlay = { at = GetTime(), level = 3, stack = 1 } -- (three clicks into Blaster)
  local before = #ALLFRAMES
  ns.ui.open("announcer")
  ns.ui.show("announcer", true)
  local box
  for i = before + 1, #ALLFRAMES do
    local f = ALLFRAMES[i]
    if f.__scripts.OnClick then
      for _, fs in ipairs(FONTSTRINGS) do if fs.__parent == f and fs.__text == "Blaster" then box = f end end
    end
  end
  assert(box, "no Assist sound dropdown showing Blaster (page: " .. tostring(ns.ui.current) .. ")")
  box.__scripts.OnClick(box, "LeftButton")
  local list = rawget(_G, "SpicyKillStreaksDropdown")
  local picked = false
  for _, row in ipairs(list.rows) do
    for _, fs in ipairs(FONTSTRINGS) do
      if fs.__parent == row and fs.__text == "Synth" then row.__scripts.OnClick(row); picked = true break end
    end
    if picked then break end
  end
  assert(picked and P.assistset == "synth", "couldn't pick Synth: " .. tostring(P.assistset))
  runTimers(); played = {} -- (sounds still queued by earlier steps' Play buttons)
  sp.assistPreview(); runTimers()
  assert(played[#played]:find("synth\\1%.ogg$"), "after a new sound Play didn't start at 1: " .. tostring(played[#played]))
  PlaySoundFile, P.theme, P.assistset = savedPSF, savedTheme, savedSet
  sp.assistPlay = nil
end)
step("resize handle lays the page out again", function()
  local win = rawget(_G, "SpicyKillStreaksWindow")
  local grip
  for _, f in ipairs(ALLFRAMES) do if f.__parent == win and f.__scripts.OnMouseUp then grip = f end end
  assert(grip, "no resize handle")
  grip.__scripts.OnMouseDown(grip); grip.__scripts.OnMouseUp(grip)
end)
step("guild board post: one line, top killers then most deaths", function()
  local sp = ns.core.special
  sp.readStats("Panda", { "V!", "1.0.0", sp.monthKey(), "12", "40", "Spice Guild", "3" }, false)
  sp.readStats("Bob", { "V!", "1.0.0", sp.monthKey(), "9", "15", "Spice Guild", "14" }, false)
  sp.noteMyKill(1); sp.noteMyDeath()
  local sent = {}
  SendChatMessage = function(msg, channel) sent[#sent + 1] = channel .. ": " .. msg end
  sp.shareBoard("GUILD")
  runTimers()
  assert(#sent == 1, "expected one message, got " .. #sent)
  assert(sent[1]:find("^GUILD: {skull} Top kill streaks of %a+: 1%. Panda %(12%), 2%. Bob %(9%)"), sent[1])
  assert(sent[1]:find("{cross} Most deaths: Bob %(14%), Panda %(3%)"), sent[1])
  assert(#sent[1] <= 255 + #"GUILD: ")
end)
step("guild board page with deaths", function() ns.ui.open(); ns.ui.show("board") end)
step("kudos: offer, send, chat post, receive", function()
  local core, kudos, sp = ns.core, ns.kudos, ns.core.special
  local P = core.db().profile
  local PREFIX = "SpicyKS"
  local addon, said = {}, {}
  C_ChatInfo.SendAddonMessage = function(_, msg, channel) addon[#addon + 1] = channel .. ": " .. msg return true end
  SendChatMessage = function(msg, channel) said[#said + 1] = channel .. ": " .. msg end
  kudos.clear()
  -- on by default now; switched off: nothing offered
  assert(ns.core.defaults.profile.kudos.give == true, "kudos should be on by default")
  P.kudos.give = false
  local bob = "Player-1-0002"
  local kill = table.concat({ "K", "1.0.1", "Alice", "3", "0", "2", "60", "60", "-", bob }, "\t")
  fire("CHAT_MSG_ADDON", PREFIX, kill, "GUILD", "Bob-Realm")
  assert(#kudos.rows == 0, "offered while off")
  P.kudos.give, P.kudos.chat, P.kudos.receive = true, true, true
  P.sync.shareguild, P.sync.shareparty = true, true -- (the click-everything test above flips them)
  fire("CHAT_MSG_ADDON", PREFIX, table.concat({ "K", "1.0.1", "Carl", "4", "0", "3", "60", "60", "-", bob }, "\t"), "GUILD", "Bob-Realm")
  assert(#kudos.rows == 1, "no kudos row for a friend's kill")
  local row = kudos.rows[1]
  assert(row.label:GetText():find("Rampage"), row.label:GetText())
  assert(#row.buttons == 10, "expected 10 emoji, got " .. #row.buttons)
  row.buttons[1].__scripts.OnClick(row.buttons[1])
  assert(#addon == 1 and addon[1] == "GUILD: R\t" .. core.VERSION .. "\t" .. bob .. "\tlaugh\tK\tH\tOrc\t2\tPlayer-1-0001", addon[1])
  assert(#said == 1 and said[1] == "GUILD: LOL! (to Bob for Rampage)", said[1])
  row.buttons[2].__scripts.OnClick(row.buttons[2])
  assert(#addon == 1, "a second reaction for the same kill")
  -- a friend's death: RIP and F
  fire("CHAT_MSG_ADDON", PREFIX, table.concat({ "D", "1.0.1", "Orcbro", "0", "60", "60", "-", bob }, "\t"), "GUILD", "Bob-Realm")
  local drow = kudos.rows[#kudos.rows]
  assert(#drow.buttons == 10 and drow.label:GetText():find("killed by Orcbro"), drow.label:GetText())
  drow.buttons[7].__scripts.OnClick(drow.buttons[7])
  assert(addon[2]:find("\tskull\tD\t"), addon[2])
  assert(#said == 1, "chat cooldown ignored")
  -- getting kudos: only for something we just did, once per player, only when meant for us
  kudos.clear()
  for k in pairs(kudos.own) do kudos.own[k] = nil end -- (earlier steps' test kills don't count)
  local before = tonumber(P.kudos.got) or 0
  local function kudo(target, id, kind, from)
    fire("CHAT_MSG_ADDON", PREFIX, table.concat({ "R", "1.0.1", target, id, kind, "A", "Dwarf", "3", from or bob }, "\t"), "GUILD", "Bob-Realm")
  end
  kudo("Player-1-0001", "hell", "K")
  assert(#kudos.rows == 0, "kudos accepted with no kill of ours")
  sp.ownEvent("K", "r2")
  kudo("Player-1-0009", "hell", "K")
  assert(#kudos.rows == 0, "kudos for someone else shown")
  kudo("Player-1-0001", "bogus", "K")
  assert(#kudos.rows == 0, "an unknown reaction shown")
  local played = {}
  local oldPSF = PlaySoundFile
  PlaySoundFile = function(f) played[#played + 1] = f return true end
  P.dosound, P.kudos.sound = true, true
  kudo("Player-1-0001", "faction", "K")
  PlaySoundFile = oldPSF
  assert(played[1] == 540014 or played[1] == 539977, "expected a female dwarf cheer, got " .. tostring(played[1]))
  assert(#played == 1, "kudos sounds should play once, got " .. #played)
  assert(#kudos.rows == 1 and kudos.rows[1].label:GetText():find("Bob|r  For the Alliance!.*your Killing Spree"), kudos.rows[1] and kudos.rows[1].label:GetText())
  kudo("Player-1-0001", "heart", "K")
  assert(#kudos.rows == 1, "two kudos from one player for one kill")
  -- an emoji kudos from another friend shows the image
  fire("CHAT_MSG_ADDON", PREFIX, table.concat({ "R", "1.3.0", "Player-1-0001", "party", "K", "H", "Orc", "2", "Player-1-0004" }, "\t"), "GUILD", "Dan-Realm")
  assert(#kudos.rows == 2 and kudos.rows[2].label:GetText():find("|TInterface\\AddOns\\SpicyKillStreaks\\Media\\Emoji\\party:0|t", 1, true), kudos.rows[2] and kudos.rows[2].label:GetText())
  assert(P.kudos.got == before + 2, "got not counted")
  -- 😂 plays the sender's laugh instead of their cheer
  played = {}
  PlaySoundFile = function(f) played[#played + 1] = f return true end
  fire("CHAT_MSG_ADDON", PREFIX, table.concat({ "R", "1.13.3", "Player-1-0001", "laugh", "K", "H", "Orc", "2", "Player-1-0005" }, "\t"), "GUILD", "Eve-Realm")
  PlaySoundFile = oldPSF
  assert(played[1] == 541230, "expected an orc male laugh, got " .. tostring(played[1]))
  -- the chilli: the last chip, bottom right (in the grinning face's place, which still shows when an older version
  -- sends one), and a chilli kudos splashes big chillies across the screen with a flare
  assert(kudos.ORDER[10] == "chilli" and kudos.ORDER[5] == "pray" and kudos.reactionText("smile"), "the chilli should take the grinning face's chip")
  local savedFx = { P.doscreen, P.fx.sparkles, P.fx.scale }
  P.doscreen, P.fx.sparkles, P.fx.scale = true, true, 1
  local function chillies()
    local n = 0
    for _, o in ipairs(OBJECTS) do
      if o.__shown and type(o.__tex) == "string" and o.__tex:sub(-12) == "Media\\Chilli" and (o.__w or 0) >= 24 then n = n + 1 end
    end
    return n
  end
  local celebrated, oldCelebrate, chilliBefore = nil, core.celebrate, chillies()
  core.celebrate = function(kind, n) celebrated = kind .. ":" .. tostring(n) return oldCelebrate(kind, n) end
  played = {}
  PlaySoundFile = function(f) played[#played + 1] = f return true end
  fire("CHAT_MSG_ADDON", PREFIX, table.concat({ "R", "2.14.0", "Player-1-0001", "chilli", "K", "H", "Orc", "2", "Player-1-0006" }, "\t"), "GUILD", "Fay-Realm")
  core.celebrate = oldCelebrate
  local function oneOf(list, v) for _, x in ipairs(list) do if x == v then return true end end return false end
  assert(oneOf(kudos.CHARGES.Orc[2], played[1]), "a chilli should play the sender's /charge, got " .. tostring(played[1]))
  assert(kudos.rows[#kudos.rows].label:GetText():find("Media\\Emoji\\chilli:0|t", 1, true), kudos.rows[#kudos.rows].label:GetText())
  -- 😭 plays their /cry, 👏 a clap, in place of the cheer
  played = {}
  fire("CHAT_MSG_ADDON", PREFIX, table.concat({ "R", "2.14.0", "Player-1-0001", "cry", "K", "A", "Gnome", "3", "Player-1-0007" }, "\t"), "GUILD", "Gus-Realm")
  assert(played[1] == kudos.CRIES.Gnome[3][1], "😭 should play a female gnome /cry, got " .. tostring(played[1]))
  played = {}
  fire("CHAT_MSG_ADDON", PREFIX, table.concat({ "R", "2.14.0", "Player-1-0001", "clap", "K", "H", "Troll", "2", "Player-1-0008" }, "\t"), "GUILD", "Hal-Realm")
  assert(oneOf(kudos.CLAPS, played[1]), "👏 should clap, got " .. tostring(played[1]))
  PlaySoundFile = oldPSF
  assert(celebrated == "chilli:4", "a chilli kudos should splash chillies, got " .. tostring(celebrated))
  for _ = 1, 6 do for _, f in ipairs(ALLFRAMES) do if f.__shown and f.__scripts.OnUpdate and f.__parent == nil then f.__scripts.OnUpdate(f, 0.05) end end end
  assert(chillies() - chilliBefore >= 8, "expected a splash of big chillies, got " .. (chillies() - chilliBefore))
  for _ = 1, 60 do for _, f in ipairs(ALLFRAMES) do if f.__shown and f.__scripts.OnUpdate and f.__parent == nil then f.__scripts.OnUpdate(f, 0.05) end end end
  assert(chillies() <= chilliBefore, "the chillies should be gone after the splash")
  P.doscreen, P.fx.sparkles, P.fx.scale = savedFx[1], savedFx[2], savedFx[3]
  -- preview, move, lock
  kudos.previewGot(); for _ = 1, 5 do runTimers() end; kudos.previewDeath(); kudos.clear()
  SlashCmdList.SPICYKILLSTREAKS("kudos got"); runTimers()
  kudos.preview(); kudos.unlock(true); assert(kudos.isUnlocked()); kudos.unlock(false); kudos.resetPosition()
  -- any card drags the stack
  kudos.clear()
  local grip = kudos.grip; assert(grip, "no move handle without cards")
  grip.__scripts.OnEnter(grip); grip.__scripts.OnDragStart(grip); grip.__scripts.OnDragStop(grip); grip.__scripts.OnLeave(grip)
  assert(P.kudos.lx and P.kudos.ly, "position not saved"); kudos.resetPosition(); kudos.clear()
  -- growing upwards: lay out, drag, and back
  kudos.setWidth(300); assert(P.kudos.width == 300); kudos.preview(); assert(kudos.rows[1].w == 300, "new cards not wider")
  kudos.setWidth(9999); assert(P.kudos.width == 380, "width not capped"); kudos.setWidth(220); kudos.clear()
  kudos.setGrowUp(true); assert(P.kudos.growup)
  kudos.preview(); kudos.unlock(true)
  for _, f in ipairs(ALLFRAMES) do if f.__scripts.OnDragStop and f.__parent == rawget(_G, "SpicyKillStreaksKudos") then f.__scripts.OnDragStart(f); f.__scripts.OnDragStop(f) end end
  kudos.unlock(false); kudos.clear(); kudos.setGrowUp(false); assert(not P.kudos.growup)
  SlashCmdList.SPICYKILLSTREAKS("kudos"); SlashCmdList.SPICYKILLSTREAKS("kudos")
  kudos.clear()
  P.kudos.give, P.kudos.chat = false, false
end)
step("zealot pack: taunts on screen, standard text in chat, its own sounds", function()
  local P = ns.core.db().profile
  local sp = ns.core.special
  local saved = { P.soundpack, P.dochat, P.doscreen, P.dosound, P.humiliationvoice }
  P.soundpack, P.dochat, P.doscreen, P.dosound, P.humiliationvoice = "zealot", true, true, true, "pack"
  ns.core.db().global.snoozeUntil = 0
  P.mutebg, P.mutedungeon, P.muteraid = false, false, false
  local said, played = {}, {}
  local oldPrint, oldPSF = print, PlaySoundFile
  print = function(...) said[#said + 1] = table.concat({ ... }, " ") end
  PlaySoundFile = function(f) played[#played + 1] = tostring(f) return true end
  local before = #FONTSTRINGS
  clearShown()
  ns.core.announce("RAMPAGE!", "rank", 3)
  ns.core.announce("GODLIKE!", "rank", 6, "DEATH WARRANT ENFORCED!")
  ns.core.playHumiliation(); ns.core.playHumiliation()
  print, PlaySoundFile = oldPrint, oldPSF
  local shown = {}
  for _, f in ipairs(FONTSTRINGS) do if f.__text then shown[#shown + 1] = f.__text end end
  shown = table.concat(shown, "|")
  local out = table.concat(said, "\n")
  assert(out:find("RAMPAGE!") and not out:find("JUSTICE"), "chat keeps the standard text: " .. out)
  assert(shown:find("HIS JUSTICE IS SWIFT!", 1, true) and shown:find("GODLIKE!", 1, true), shown)
  assert(shown:find("DEATH WARRANT ENFORCED!", 1, true), shown)
  assert(played[1]:find("zealot\\humiliation%.ogg$") and played[#played]:find("zealot\\humiliation2%.ogg$"), table.concat(played, " "))
  P.soundpack, P.dochat, P.doscreen, P.dosound, P.humiliationvoice = unpack(saved)
end)
step("trailer pack: its clips for Humiliation, Gank and Ganked take turns", function()
  local P = ns.core.db().profile
  local saved = { P.soundpack, P.dosound, P.humiliationvoice }
  P.soundpack, P.dosound, P.humiliationvoice = "trailer", true, "pack"
  ns.core.db().global.snoozeUntil = 0
  P.mutebg, P.mutedungeon, P.muteraid = false, false, false
  local played = {}
  local oldPSF = PlaySoundFile
  PlaySoundFile = function(f) played[#played + 1] = tostring(f) return true end
  local function names(n, play)
    played = {}
    for _ = 1, n do play() end
    for i, f in ipairs(played) do played[i] = f:match("([^\\]+)$") end
    return table.concat(played, " ")
  end
  for k in pairs(ns.core.special.turn) do ns.core.special.turn[k] = nil end -- (start each rotation from its first clip)
  local gank = names(4, function() ns.core.playSound("gank.ogg") end)
  local ganked = names(3, function() ns.core.playSound("ganked.ogg") end)
  local humiliation = names(3, ns.core.playHumiliation)
  -- its lines show under the callout, for multikills too
  local doscreen, oldPrint = P.doscreen, print
  P.doscreen, print = true, function() end
  clearShown()
  ns.core.announce("RAMPAGE!", "rank", 3)
  ns.core.announce("TRIPLE KILL!", "multi", 2)
  print = oldPrint
  local shown = {}
  for _, f in ipairs(FONTSTRINGS) do if f.__text then shown[#shown + 1] = f.__text end end
  shown = table.concat(shown, "|")
  PlaySoundFile = oldPSF
  P.soundpack, P.dosound, P.humiliationvoice, P.doscreen = saved[1], saved[2], saved[3], doscreen
  assert(shown:find("NOTHING SURVIVES THE RAMPAGE!", 1, true) and shown:find("THREE BODIES. ONE SURVIVOR.", 1, true), shown)
  assert(gank:find("^gank%.ogg gank2%.ogg gank3%.ogg gank%.ogg$"), gank)
  assert(ganked:find("^ganked%.ogg ganked2%.ogg ganked%.ogg$"), ganked)
  assert(humiliation:find("^humiliation%.ogg humiliation2%.ogg humiliation%.ogg$"), humiliation)
end)
step("nature pack: Wicked Sick, Holy Shit and Humiliation take turns; every rotating clip ships", function()
  local P = ns.core.db().profile
  local saved = { P.soundpack, P.dosound, P.humiliationvoice, P.multivoice, P.doscreen }
  P.soundpack, P.dosound, P.humiliationvoice, P.multivoice = "nature", true, "pack", "pack"
  ns.core.db().global.snoozeUntil = 0
  P.mutebg, P.mutedungeon, P.muteraid = false, false, false
  local played = {}
  local oldPSF = PlaySoundFile
  PlaySoundFile = function(f) played[#played + 1] = tostring(f) return true end
  local function names(n, play)
    played = {}
    for _ = 1, n do play() end
    for i, f in ipairs(played) do played[i] = f:match("([^\\]+)$") end
    return table.concat(played, " ")
  end
  for k in pairs(ns.core.special.turn) do ns.core.special.turn[k] = nil end
  local wicked = names(4, function() ns.core.playSound("whickedsick.ogg") end)
  local holy = names(3, function() ns.core.playSound("holyshit.ogg") end)
  local humiliation = names(5, ns.core.playHumiliation)
  local oldPrint = print
  P.doscreen, print = true, function() end
  clearShown()
  ns.core.announce("KILLING SPREE!", "rank", 2)
  ns.core.announce("MEGA KILL!", "multi", 4)
  print = oldPrint
  local shown = {}
  for _, f in ipairs(FONTSTRINGS) do if f.__text then shown[#shown + 1] = f.__text end end
  shown = table.concat(shown, "|")
  PlaySoundFile = oldPSF
  P.soundpack, P.dosound, P.humiliationvoice, P.multivoice, P.doscreen = unpack(saved)
  assert(shown:find("PLAYS WITH ITS FOOD.", 1, true) and shown:find("A FEEDING FRENZY! EXTRAORDINARY!", 1, true), shown)
  assert(wicked == "whickedsick.ogg whickedsick2.ogg whickedsick3.ogg whickedsick.ogg", wicked)
  assert(holy == "holyshit.ogg holyshit2.ogg holyshit.ogg", holy)
  assert(humiliation == "humiliation.ogg humiliation2.ogg humiliation3.ogg humiliation4.ogg humiliation.ogg", humiliation)
  -- every clip a pack takes turns through is in its folder
  local soundDir = root .. "/sounds/"
  for pack, sounds in pairs(ns.core.special.ROTATION) do
    for _, clips in pairs(sounds) do
      for _, clip in ipairs(clips) do
        local fh = io.open(soundDir .. pack .. "/" .. clip, "rb")
        assert(fh, "missing " .. pack .. "/" .. clip)
        fh:close()
      end
    end
  end
end)
step("inquisitor pack: Holy Shit and Gank take turns, and its lines show under the callouts", function()
  local P = ns.core.db().profile
  local saved = { P.soundpack, P.dosound, P.multivoice, P.doscreen }
  P.soundpack, P.dosound, P.multivoice = "inquisitor", true, "pack"
  ns.core.db().global.snoozeUntil = 0
  P.mutebg, P.mutedungeon, P.muteraid = false, false, false
  local played = {}
  local oldPSF = PlaySoundFile
  PlaySoundFile = function(f) played[#played + 1] = tostring(f) return true end
  local function names(n, play)
    played = {}
    for _ = 1, n do play() end
    for i, f in ipairs(played) do played[i] = f:match("([^\\]+)$") end
    return table.concat(played, " ")
  end
  for k in pairs(ns.core.special.turn) do ns.core.special.turn[k] = nil end
  local holy = names(5, function() ns.core.playSound("holyshit.ogg") end)
  local gank = names(4, function() ns.core.playSound("gank.ogg") end)
  local oldPrint = print
  P.doscreen, print = true, function() end
  clearShown()
  ns.core.announce("RAMPAGE!", "rank", 3)
  ns.core.announce("LUDICROUS KILL!!!", "multi", 7)
  print = oldPrint
  local shown = {}
  for _, f in ipairs(FONTSTRINGS) do if f.__text then shown[#shown + 1] = f.__text end end
  shown = table.concat(shown, "|")
  PlaySoundFile = oldPSF
  P.soundpack, P.dosound, P.multivoice, P.doscreen = unpack(saved)
  assert(shown:find("LET THEM BURN!", 1, true) and not shown:find("HERESY", 1, true), shown) -- she says the multikills themselves
  assert(holy == "holyshit.ogg holyshit2.ogg holyshit3.ogg holyshit4.ogg holyshit.ogg", holy)
  assert(gank == "gank.ogg gank2.ogg gank3.ogg gank.ogg", gank)
end)
step("gank line at most once a minute, Headshot and Ownage in between", function()
  local played = {}
  local old = PlaySoundFile
  PlaySoundFile = function(f) played[#played + 1] = tostring(f) return true end
  local P = ns.core.db().profile
  P.dosound, P.soundpack = true, "male"
  ns.core.db().global.snoozeUntil = 0
  P.mutebg, P.mutedungeon, P.muteraid = false, false, false
  local sp = ns.core.special
  sp.lastGankLine = nil
  sp.playGank(); sp.playGank(); sp.playGank()
  PlaySoundFile = old
  assert(played[1]:find("gank%.ogg$"), played[1])
  assert(played[2]:find("headshot%.ogg$") and played[3]:find("ownage%.ogg$"), table.concat(played, " "))
  -- a pack with a few gank lines plays the next one every time
  played, P.soundpack, sp.lastGankLine = {}, "inquisitor", nil
  for k in pairs(sp.turn) do sp.turn[k] = nil end
  PlaySoundFile = function(f) played[#played + 1] = tostring(f):match("([^\\]+)$") return true end
  sp.playGank(); sp.playGank(); sp.playGank()
  PlaySoundFile = old
  P.soundpack = "male"
  assert(table.concat(played, " ") == "gank.ogg gank2.ogg gank3.ogg", table.concat(played, " "))
  -- Documentary too: five gank lines in turn
  played, P.soundpack = {}, "nature"
  PlaySoundFile = function(f) played[#played + 1] = tostring(f):match("([^\\]+)$") return true end
  for _ = 1, 6 do sp.playGank() end
  PlaySoundFile = old
  P.soundpack = "male"
  assert(table.concat(played, " ") == "gank.ogg gank2.ogg gank3.ogg gank4.ogg gank5.ogg gank.ogg", table.concat(played, " "))
end)
step("battleground probes write to the debug log", function()
  local sp = ns.core.special
  ns.core.debugLog.setEnabled(true)
  GetNumBattlefieldScores = function() return 2 end
  C_PvP.GetScoreInfo = function(i) return { name = i == 1 and "Tester" or "Other", killingBlows = 3, deaths = 1, honorableKills = 5, stats = { { pvpStatID = 1, name = "Flags", pvpStatValue = 0 } } } end
  sp.probeScore(); sp.probeHonor(); sp.probePartyKill("Player-1-0001", "Player-1-0002")
  fire("PARTY_KILL", nil, nil)
  fire("CHAT_MSG_COMBAT_HONOR_GAIN", "Someone dies, honorable kill")
  GetStatisticsCategoryList = function() return 1, 2 end
  GetCategoryNumAchievements = function(c) return c == 1 and 2 or 1 end
  GetAchievementInfo = function(c, i) if c == 1 and i == 1 then return 382, "Battleground killing blows" end return 100 + i, "Other stat" end
  GetStatistic = function(id) return "7" end
  sp.probeStats("test:"); sp.probeLookup("Player-1-0001")
  SlashCmdList.SPICYKILLSTREAKS("stats")
  SlashCmdList.SPICYKILLSTREAKS("note mine")
  local text = ns.core.debugLog.text()
  assert(text:find("probe: our score row:.*honorableKills=5"), "no score row probe")
  assert(text:find("NOTE: mine"), "no note")
  assert(text:find("probe: stats test: Battleground killing blows %(382%)=7"), "no stats probe")
  assert(text:find("table lookup of the hidden attacker: us"), "no lookup probe")
  ns.core.debugLog.setEnabled(false)
end)
step("battleground best guess: our enemy target disappears with the hidden killing blow", function()
  local sp = ns.core.special
  local clock = 1000
  local saved = { GetTime, IsInInstance, UnitExists, UnitIsPlayer, UnitCanAttack, GetUnitName, UnitIsDeadOrGhost }
  local playerDead, hasTarget, targetName = false, true, "Victim"
  GetTime = function() return clock end
  IsInInstance = function() return true, "pvp" end
  UnitAffectingCombat = function() return true end
  UnitExists = function(u) return u == "target" and hasTarget end
  UnitIsPlayer = function(u) return u == "target" end
  UnitCanAttack = function() return true end
  GetUnitName = function(u) if u == "target" then return hasTarget and targetName or nil end return "Tester" end
  UnitIsDeadOrGhost = function(u) if u == "target" then return false end return playerDead end
  ns.core.db().profile.dobgguess = true
  fire("PLAYER_ENTERING_WORLD", false, false)
  runTimers()
  local function target(name) hasTarget, targetName = name ~= nil, name; fire("PLAYER_TARGET_CHANGED") end
  local function kb() fire("PARTY_KILL", nil, nil) end
  -- killing blow, then the client clears our dead target: ours, and named
  target("Victim"); clock = clock + 0.5; kb(); clock = clock + 0.1; target(nil); runTimers()
  assert(sp.hiddenCount == 1, "expected 1, got " .. tostring(sp.hiddenCount))
  -- target cleared first, killing blow just after: ours
  clock = clock + 10; target("Second"); clock = clock + 0.5; target(nil); clock = clock + 0.2; kb(); runTimers()
  assert(sp.hiddenCount == 2, "expected 2, got " .. tostring(sp.hiddenCount))
  -- a party member's kill while our target lives on: not ours
  clock = clock + 10; target("Third"); clock = clock + 0.5; kb(); clock = clock + 1; runTimers()
  assert(sp.hiddenCount == 2, "counted with our target still alive")
  -- our target cleared well after the killing blow: not ours
  clock = clock + 10; target("Fourth"); clock = clock + 0.5; kb(); runTimers(); clock = clock + 2; target(nil)
  assert(sp.hiddenCount == 2, "counted a late target clear")
  -- switching to another enemy at the moment of a kill: not ours
  clock = clock + 10; target("Fifth"); clock = clock + 0.5; kb(); target("Sixth"); runTimers()
  assert(sp.hiddenCount == 2, "counted a target switch")
  -- a teammate's killing blow just as we die (our target clears because we died): not ours
  clock = clock + 10; target("Bash"); clock = clock + 0.5; kb(); clock = clock + 0.1; target(nil); playerDead = true; runTimers()
  assert(sp.hiddenCount == 2, "counted a kill as we died")
  -- the debug log times our death against the target clearing
  ns.core.debugLog.setEnabled(true)
  clock = clock + 0.12
  fire("PLAYER_DEAD")
  runTimers()
  assert(ns.core.debugLog.text():find("timing: PLAYER_DEAD 12%d ms after our target Bash cleared"), "no death timing in the log")
  ns.core.debugLog.setEnabled(false)
  fire("PLAYER_ALIVE"); fire("PLAYER_UNGHOST")
  playerDead = false
  -- dead or out of combat: nothing
  playerDead = true
  clock = clock + 10; target("Seventh"); clock = clock + 0.5; kb(); target(nil)
  playerDead = false
  UnitAffectingCombat = function() return false end
  clock = clock + 10; target("Eighth"); clock = clock + 0.5; kb(); target(nil); runTimers()
  assert(sp.hiddenCount == 2, "counted while dead or out of combat")
  -- the attacker's unit token: none = a teammate's killing blow on our target (not ours); one = ours
  UnitAffectingCombat = function() return true end
  local attackerToken = nil
  UnitTokenFromGUID = function() return attackerToken end
  clock = clock + 10; target("Ninth"); clock = clock + 0.5; kb(); clock = clock + 0.1; target(nil); runTimers()
  assert(sp.hiddenCount == 2, "counted a teammate's kill (no attacker token)")
  attackerToken = "player"
  clock = clock + 10; target("Tenth"); clock = clock + 0.5; kb(); clock = clock + 0.1; target(nil); runTimers()
  assert(sp.hiddenCount == 3, "our kill (with a token) not counted")
  -- a group member's killing blow also has a token: readable, it says whose it is
  attackerToken = "party1"
  clock = clock + 10; target("Eleventh"); clock = clock + 0.5; kb(); clock = clock + 0.1; target(nil); runTimers()
  assert(sp.hiddenCount == 3, "counted a group member's kill (token party1)")
  -- a hidden token: UnitIsUnit answers when it can
  local SECRET = {}
  local savedSecret, savedIsUnit = issecretvalue, UnitIsUnit
  issecretvalue = function(v) return v == SECRET end
  attackerToken = SECRET
  local isUs = false
  UnitIsUnit = function(a, b) if a == SECRET then return b == "player" and isUs or false end return false end
  clock = clock + 10; target("Twelfth"); clock = clock + 0.5; kb(); clock = clock + 0.1; target(nil); runTimers()
  assert(sp.hiddenCount == 3, "counted a group member's kill (UnitIsUnit says it isn't us)")
  isUs = true
  clock = clock + 10; target("Thirteenth"); clock = clock + 0.5; kb(); clock = clock + 0.1; target(nil); runTimers()
  assert(sp.hiddenCount == 4, "our kill (UnitIsUnit says it's us) not counted")
  local partyOnTarget = true
  UnitIsUnit = function(a, b)
    if a == SECRET then return SECRET end
    if a == "party1target" and b == "target" then return partyOnTarget end
    return false
  end
  local savedExists = UnitExists
  UnitExists = function(u) return (u == "target" and hasTarget) or u == "party1" end
  -- can't tell: counted, whether or not a group member was on our target too (never miss a kill)
  clock = clock + 10; target("Fourteenth"); clock = clock + 0.5; kb(); clock = clock + 0.1; target(nil); runTimers()
  assert(sp.hiddenCount == 5, "a kill the game won't attribute wasn't counted (group member on it too)")
  -- in a battleground the game hides the party's answers too: comparing them is an error there,
  -- and must not stop our target from being remembered (2.4.2 counted no kills because of it)
  partyOnTarget = SECRET
  local savedEq = getmetatable(SECRET)
  setmetatable(SECRET, { __eq = function() error("compared a secret") end })
  clock = clock + 10; target("Hidden"); clock = clock + 0.5; kb(); clock = clock + 0.1; target(nil); runTimers()
  assert(sp.hiddenCount == 6, "a kill wasn't counted when the party's answers are hidden: " .. tostring(sp.hiddenCount))
  setmetatable(SECRET, savedEq)
  sp.hiddenCount = 5
  partyOnTarget = false
  clock = clock + 10; target("Fifteenth"); clock = clock + 0.5; kb(); clock = clock + 0.1; target(nil); runTimers()
  assert(sp.hiddenCount == 6, "a kill the game won't attribute wasn't counted")
  UnitExists, issecretvalue, UnitIsUnit = savedExists, savedSecret, savedIsUnit
  UnitTokenFromGUID = nil
  -- ASSIST!: our target died (an honorable kill came) and the killing blow wasn't ours
  local P = ns.core.db().profile
  P.doscreen, P.doassist, P.doassistworld, P.assistset = true, true, false, "stars"
  P.dosound, P.mutebg = true, false
  ns.core.db().global.snoozeUntil = 0
  local function assistShown(text)
    for _, f in ipairs(FONTSTRINGS) do if f.__text == (text or "ASSIST!") then return true end end
    return false
  end
  local stung = {}
  local savedPSF = PlaySoundFile
  PlaySoundFile = function(f) if tostring(f):find("Stingers", 1, true) then stung[#stung + 1] = tostring(f) end return true end
  local before = sp.hiddenCount
  clearShown()
  clock = clock + 10; target("Teamed"); clock = clock + 0.5; target(nil); clock = clock + 0.3
  fire("PLAYER_PVP_KILLS_CHANGED", "player"); clock = clock + 1.3; runTimers(); runTimers()
  assert(assistShown(), "no ASSIST! for an enemy we fought that a teammate killed")
  assert(sp.hiddenCount == before, "an assist counted as a kill")
  assert(stung[1] and stung[1]:find("Stingers\\stars\\1%.ogg$"), "assist 1 didn't play Stars level 1: " .. tostring(stung[1]))
  -- another within 30 seconds: a level up
  clearShown()
  clock = clock + 10; target("Teamed2"); clock = clock + 0.5; target(nil); clock = clock + 0.3
  fire("PLAYER_PVP_KILLS_CHANGED", "player"); clock = clock + 1.3; runTimers(); runTimers()
  assert(assistShown("ASSIST x2!"), "the second assist in a row isn't ASSIST x2!")
  assert(stung[2] and stung[2]:find("stars\\2%.ogg$"), "assist 2 didn't play level 2: " .. tostring(stung[2]))
  assert(sp.assistStack == 1, "an assist 10 seconds later shouldn't stack its punch")
  -- one more while ASSIST x2! is still on screen: it punches harder
  clock = clock + 0.4; target("Teamed3"); clock = clock + 0.3; target(nil); clock = clock + 0.1
  fire("PLAYER_PVP_KILLS_CHANGED", "player"); clock = clock + 0.4; runTimers(); runTimers()
  assert(sp.assistStack == 2, "an assist while the last still shows didn't stack: " .. tostring(sp.assistStack))
  assert(sp.assistStyle(2).punch > sp.assistStyle(1).punch and sp.assistStyle(2).size > sp.assistStyle(1).size, "no harder punch")
  sp.assistLevel = 2
  -- our own killing blow: no assist on top
  clearShown()
  local tok = "player"
  UnitTokenFromGUID = function() return tok end
  clock = clock + 10; target("Mine"); clock = clock + 0.5; kb(); clock = clock + 0.1; target(nil)
  fire("PLAYER_PVP_KILLS_CHANGED", "player"); clock = clock + 1.6; runTimers(); runTimers()
  assert(sp.hiddenCount == before + 1, "our kill wasn't counted")
  assert(not assistShown() and not assistShown("ASSIST x3!"), "an ASSIST! on top of our own kill")
  UnitTokenFromGUID = nil
  -- our target vanished with no honorable kill (stealth, out of range): nothing
  clearShown()
  clock = clock + 10; target("Stealthy"); clock = clock + 0.5; target(nil); clock = clock + 1.6; runTimers(); runTimers()
  assert(not assistShown() and not assistShown("ASSIST x3!"), "an ASSIST! for a target that just vanished")
  -- a long gap: back to level 1
  clearShown()
  clock = clock + 40; target("Later"); clock = clock + 0.5; target(nil); clock = clock + 0.3
  fire("PLAYER_PVP_KILLS_CHANGED", "player"); clock = clock + 1.3; runTimers(); runTimers()
  assert(assistShown(), "an assist after a long gap isn't back to ASSIST!")
  assert(stung[#stung]:find("stars\\1%.ogg$"), "after a gap: " .. stung[#stung])
  -- switched off: nothing
  P.doassist = false
  clearShown()
  clock = clock + 10; target("Off"); clock = clock + 0.5; target(nil); clock = clock + 0.3
  fire("PLAYER_PVP_KILLS_CHANGED", "player"); clock = clock + 1.3; runTimers(); runTimers()
  assert(not assistShown() and not assistShown("ASSIST x2!"), "an assist with assists off")
  P.doassist = true
  -- world PvP: off by default, then on (our own killing blows come through PARTY_KILL there)
  IsInInstance = function() return false, "none" end
  fire("PLAYER_ENTERING_WORLD", false, false)
  runTimers()
  clearShown()
  clock = clock + 40; target("Roamer"); clock = clock + 0.5; target(nil); clock = clock + 0.3
  fire("PLAYER_PVP_KILLS_CHANGED", "player"); clock = clock + 1.3; runTimers(); runTimers()
  assert(not assistShown(), "a world PvP assist with In world PvP off")
  P.doassistworld = true
  clock = clock + 40; target("Roamer2"); clock = clock + 0.5; target(nil); clock = clock + 0.3
  fire("PLAYER_PVP_KILLS_CHANGED", "player"); clock = clock + 1.3; runTimers(); runTimers()
  assert(assistShown(), "no world PvP assist with In world PvP on")
  clearShown()
  clock = clock + 40; target("MyKill"); clock = clock + 0.5; target(nil); sp.lastOwnKillAt = clock; clock = clock + 0.3
  fire("PLAYER_PVP_KILLS_CHANGED", "player"); clock = clock + 1.3; runTimers(); runTimers()
  assert(not assistShown(), "a world PvP assist on top of our own killing blow")
  -- None: the callout without a sound
  P.assistset = "none"
  local n = #stung
  clock = clock + 40; target("Quiet"); clock = clock + 0.5; target(nil); clock = clock + 0.3
  fire("PLAYER_PVP_KILLS_CHANGED", "player"); clock = clock + 1.3; runTimers(); runTimers()
  assert(assistShown() and #stung == n, "assist sound None still played a stinger")
  P.assistset, P.doassistworld = "stars", false
  PlaySoundFile = savedPSF
  GetTime, IsInInstance, UnitExists, UnitIsPlayer, UnitCanAttack, GetUnitName, UnitIsDeadOrGhost = unpack(saved)
  UnitAffectingCombat = function() return false end
  fire("PLAYER_ENTERING_WORLD", false, false)
  runTimers()
end)
step("messages refused by the lockdown are held and sent after combat", function()
  local sp = ns.core.special
  local result, sent = 11, {}
  local old = C_ChatInfo.SendAddonMessage
  C_ChatInfo.SendAddonMessage = function(_, msg, channel) sent[#sent + 1] = channel return result end
  sp.held = {}
  sp.holdMessage("D\ttest", "GUILD")
  assert(#sp.held == 1, "not held")
  sp.sendHeld()
  assert(#sp.held == 1, "dropped while still locked down")
  result = 0
  fire("PLAYER_REGEN_ENABLED"); runTimers()
  assert(#sp.held == 0, "not sent after combat")
  C_ChatInfo.SendAddonMessage = old
  sp.retryScheduled = false
end)
step("an unnamed victim is never a Retribution", function()
  local sp = ns.core.special
  ns.core.db().char.recentKillers = ns.core.db().char.recentKillers or {}
  ns.core.db().char.recentKillers["an"] = time()
  assert(sp.takeRetribution("an enemy") == false, "\"an enemy\" matched a killer named An")
  ns.core.db().char.recentKillers["an"] = nil
end)
step("battlegrounds: nothing is sent", function()
  local core = ns.core
  local sent = {}
  local old, oldInst = C_ChatInfo.SendAddonMessage, IsInInstance
  C_ChatInfo.SendAddonMessage = function(_, msg, channel) sent[#sent + 1] = channel return 0 end
  IsInInstance = function() return true, "pvp" end
  fire("PLAYER_ENTERING_WORLD", false, false); runTimers()
  assert(core.sendAddonMessage("D\ttest", "GUILD") == false and #sent == 0, "sent from a battleground")
  IsInInstance = function() return false, "none" end
  fire("PLAYER_ENTERING_WORLD", false, false); runTimers()
  sent = {}
  assert(core.sendAddonMessage("D\ttest", "GUILD") and #sent == 1, "not sent outside")
  C_ChatInfo.SendAddonMessage, IsInInstance = old, oldInst
end)
step("friends' sounds play the quiet copies, ours the normal ones", function()
  local P = ns.core.db().profile
  local played = {}
  local old = PlaySoundFile
  PlaySoundFile = function(f) played[#played + 1] = tostring(f) return true end
  P.dosound, P.soundpack, P.sync.shareguild, P.sync.guild.sound = true, "female", true, true
  fire("CHAT_MSG_ADDON", "SpicyKS", table.concat({ "K", "1.2.0", "Alice", "3", "0", "2", "60", "60", "-", "Player-1-0003" }, "\t"), "GUILD", "Carl-Realm")
  assert(played[1] and played[1]:find("sounds\\quiet\\female\\killingspree%.ogg$"), "friend: " .. tostring(played[1]))
  played = {}
  ns.core.playSound("killingspree.ogg")
  assert(played[1]:find("sounds\\female\\killingspree%.ogg$"), "own: " .. tostring(played[1]))
  assert(not ns.core.special.quiet, "quiet left on")
  PlaySoundFile = old
  P.soundpack, P.sync.guild.sound = "male", false
end)
step("match summary at the end of a battleground, shared only on a click", function()
  local sp = ns.core.special
  local said = {}
  local oldInst = IsInInstance
  SendChatMessage = function(msg, channel) said[#said + 1] = channel .. ": " .. msg end
  GetRealZoneText = function() return "Warsong Gulch" end
  ns.core.db().profile.dobgsummary = true -- (the click-everything test above flips it)
  local old = rawget(_G, "SpicyKillStreaksMatchSummary"); if old then old:Hide() end
  IsInInstance = function() return true, "pvp" end
  fire("PLAYER_ENTERING_WORLD", false, false); runTimers()
  assert(sp.match and sp.match.zone == "Warsong Gulch", "no match started")
  sp.matchNote(3); sp.matchNote(5); sp.matchNote(1)
  ns.core.db().profile.doflagcap = true
  fire("CHAT_MSG_BG_SYSTEM_HORDE", "Bob captured the Alliance flag!")
  assert((sp.match.caps or 0) == 0, "someone else's capture counted")
  fire("CHAT_MSG_BG_SYSTEM_HORDE", "Tester captured the Alliance flag!")
  assert(sp.match.caps == 1, "our capture not counted")
  -- the scoreboard's killing blows win over the addon's count
  GetNumBattlefieldScores = function() return 1 end
  C_PvP.GetScoreInfo = function() return { name = "Tester", killingBlows = 4 } end
  fire("PVP_MATCH_COMPLETE"); runTimers()
  local card = rawget(_G, "SpicyKillStreaksMatchSummary")
  assert(card and card.__shown, "no summary card")
  assert(#said == 0, "posted without a click")
  card.shareGuild.__scripts.OnClick(card.shareGuild)
  assert(said[1] and said[1]:find("^GUILD: {skull} Warsong Gulch %(0:0%d%): 4 killing blows, best kill streak 5, 1 flag capture$"), tostring(said[1]))
  card:Hide()
  IsInInstance = function() return false, "none" end
  fire("PLAYER_ENTERING_WORLD", false, false); runTimers()
  assert(not card.__shown and not sp.match, "shown twice or not ended")
  SlashCmdList.SPICYKILLSTREAKS("summary")
  assert(card.__shown, "no sample card"); card:Hide()
  IsInInstance = oldInst
end)
step("match summary: honor, honorable kills, deaths, nemesis, favourite target, result, teams, party share", function()
  local sp = ns.core.special
  local said = {}
  local saved = { IsInInstance, GetPVPSessionStats, GetNumBattlefieldScores, C_PvP.GetScoreInfo, GetBattlefieldWinner, IsInGroup }
  SendChatMessage = function(msg, channel) said[#said + 1] = channel .. ": " .. msg end
  GetRealZoneText = function() return "Warsong Gulch" end
  ns.core.db().profile.dobgsummary = true
  local card = rawget(_G, "SpicyKillStreaksMatchSummary"); if card then card:Hide() end
  local hk = 100
  GetPVPSessionStats = function() return hk, 0 end
  IsInInstance = function() return true, "pvp" end
  fire("PLAYER_ENTERING_WORLD", false, false); runTimers()
  local m = sp.match
  assert(m and m.hkFrom == 100, "no session HK baseline")
  fire("CHAT_MSG_COMBAT_HONOR_GAIN", "You have been awarded 12 Honor.")
  fire("CHAT_MSG_COMBAT_HONOR_GAIN", "Someone dies, honorable kill.")
  fire("CHAT_MSG_COMBAT_HONOR_GAIN", "You have been awarded 300 Honor.")
  assert(m.honor == 312, "honor " .. tostring(m.honor))
  sp.feat("kill", { victim = "Shadowstep-Realm", multi = 2 })
  sp.feat("kill", { victim = "Shadowstep", multi = 1 })
  sp.feat("death", { killer = "Grumbletusk" })
  sp.feat("death", { killer = "Grumbletusk" })
  assert(m.victims.Shadowstep == 2 and m.killers.Grumbletusk == 2 and m.deaths == 2 and m.multi == 2, "tallies")
  hk = 123
  GetNumBattlefieldScores = function() return 3 end
  C_PvP.GetScoreInfo = function(i)
    if i == 1 then return { name = "Tester", killingBlows = 7, faction = 1, classToken = "PALADIN", damageDone = 5000,
      stats = { { name = "Flag Captures", pvpStatValue = 2 } } } end
    return { name = i == 2 and "Grumbletusk" or "Shadowstep", killingBlows = 0, faction = 0, classToken = "WARRIOR" }
  end
  GetBattlefieldWinner = function() return 1 end
  IsInGroup = function(cat) return true end
  fire("PVP_MATCH_COMPLETE"); runTimers()
  card = rawget(_G, "SpicyKillStreaksMatchSummary")
  assert(card and card.__shown, "no card")
  assert(m.hk == 23 and m.result == "win" and m.teams[1] == 1 and m.teams[0] == 2, "read: " .. tostring(m.hk) .. " " .. tostring(m.result))
  assert(card.badge.__shown and card.badge.text.__text == "VICTORY", "no victory badge")
  assert(card.honor.value.__text == "+312" and card.deaths.value.__text == "2", "tiles")
  local labels = {}
  for _, r in ipairs(card.moments.rows) do if r.label.__shown ~= false and r.label.__text then labels[#labels + 1] = r.label.__text end end
  local all = table.concat(labels, ",")
  assert(all:find("Your nemesis") and all:find("Your favourite target") and all:find("Biggest multikill"), all)
  assert(card.shareParty.__shown, "no party button")
  card.shareParty.__scripts.OnClick(card.shareParty)
  assert(said[1] and said[1]:find("^PARTY: {skull} Warsong Gulch %(victory, %d+:%d%d%): 7 killing blows, best kill streak %d+, %+312 honor"), tostring(said[1]))
  card:Hide()
  IsInInstance = function() return false, "none" end
  fire("PLAYER_ENTERING_WORLD", false, false); runTimers()
  IsInInstance, GetPVPSessionStats, GetNumBattlefieldScores, C_PvP.GetScoreInfo, GetBattlefieldWinner, IsInGroup = unpack(saved)
end)
step("battleground awards: from the final scoreboard, on the card and in the guild/party share", function()
  local sp = ns.core.special
  local said = {}
  local saved = { IsInInstance, GetNumBattlefieldScores, C_PvP.GetScoreInfo, GetBattlefieldWinner, IsInGroup, GetPVPSessionStats }
  SendChatMessage = function(msg, channel) said[#said + 1] = channel .. ": " .. msg end
  GetRealZoneText = function() return "Warsong Gulch" end
  GetPVPSessionStats = function() return 0, 0 end
  ns.core.db().profile.dobgsummary = true
  local card = rawget(_G, "SpicyKillStreaksMatchSummary"); if card then card:Hide() end
  -- 5 v 5: we top our team's damage (not the BG's), the whole BG's killing blows and our team's
  -- flag captures; healing and honorable kills are tied or beaten
  local rows = {
    { name = "Tester", faction = 1, damageDone = 90000, healingDone = 1000, killingBlows = 9, honorableKills = 20,
      stats = { { pvpStatID = 1, name = "Flag Captures", pvpStatValue = 2 } } },
    { name = "Ally1", faction = 1, damageDone = 80000, healingDone = 50000, killingBlows = 3, honorableKills = 20,
      stats = { { pvpStatID = 1, name = "Flag Captures", pvpStatValue = 1 } } },
    { name = "Ally2", faction = 1, damageDone = 10000, healingDone = 0, killingBlows = 1, honorableKills = 18 },
    { name = "Foe1", faction = 0, damageDone = 120000, healingDone = 0, killingBlows = 4, honorableKills = 30,
      stats = { { pvpStatID = 1, name = "Flag Captures", pvpStatValue = 3 } } },
    { name = "Foe2", faction = 0, damageDone = 5000, healingDone = 60000, killingBlows = 0, honorableKills = 25 },
    { name = "Foe3", faction = 0, damageDone = 5000, healingDone = 100, killingBlows = 0, honorableKills = 25 },
  }
  local function run(list)
    IsInInstance = function() return true, "pvp" end
    fire("PLAYER_ENTERING_WORLD", false, false); runTimers()
    GetNumBattlefieldScores = function() return #list end
    C_PvP.GetScoreInfo = function(i) return list[i] end
    GetBattlefieldWinner = function() return 1 end
    IsInGroup = function() return true end
    local m = sp.match
    fire("PVP_MATCH_COMPLETE"); runTimers()
    return m
  end
  local m = run(rows)
  assert(sp.awardsText(m.awards) == "Top damage on the team, Most killing blows in the BG, Most flag captures on the team",
    sp.awardsText(m.awards))
  card = rawget(_G, "SpicyKillStreaksMatchSummary")
  local labels = {}
  for _, r in ipairs(card.moments.rows) do if r.label.__shown ~= false and r.label.__text then labels[#labels + 1] = r.label.__text .. "=" .. tostring(r.value.__text) end end
  local all = table.concat(labels, ",")
  assert(all:find("Top damage=Best on your team", 1, true) and all:find("Most killing blows=Best in the battleground", 1, true), all)
  card.shareGuild.__scripts.OnClick(card.shareGuild)
  assert(said[1] and said[1]:find(": 9 killing blows, best kill streak %d+%. {star} Top damage on the team, Most killing blows in the BG, Most flag captures on the team$"), tostring(said[1]))
  card.shareParty.__scripts.OnClick(card.shareParty)
  assert(said[2] and said[2]:find("^PARTY: .*{star} Top damage on the team"), tostring(said[2]))
  assert(#said[1] - #"GUILD: " <= 255, "too long for chat")
  card:Hide()
  IsInInstance = function() return false, "none" end
  fire("PLAYER_ENTERING_WORLD", false, false); runTimers()
  -- the top healer of the whole BG; a hidden damage value on our team means no damage award;
  -- a tie on killing blows is no award
  rows[1].healingDone, rows[2].healingDone = 70000, 1000
  rows[2].damageDone = setmetatable({}, { __secret = true })
  rows[2].killingBlows = 9
  local oldSecret = issecretvalue
  issecretvalue = function(v) return type(v) == "table" and getmetatable(v) and getmetatable(v).__secret or (oldSecret and oldSecret(v)) or false end
  m = run(rows)
  issecretvalue = oldSecret
  assert(sp.awardsText(m.awards) == "Top healer in the BG, Most flag captures on the team", sp.awardsText(m.awards))
  card = rawget(_G, "SpicyKillStreaksMatchSummary"); card:Hide()
  IsInInstance = function() return false, "none" end
  fire("PLAYER_ENTERING_WORLD", false, false); runTimers()
  -- a team under three: nothing claimed
  m = run({ rows[1], rows[4], rows[5], rows[6] })
  assert(#m.awards == 0, sp.awardsText(m.awards))
  card = rawget(_G, "SpicyKillStreaksMatchSummary"); card:Hide()
  IsInInstance = function() return false, "none" end
  fire("PLAYER_ENTERING_WORLD", false, false); runTimers()
  -- a long line keeps to chat's 255: the awards that don't fit are left off
  local long = { zone = string.rep("Very Long Battleground Name ", 4), kills = 3, best = 2, honor = 400, caps = 2,
    awards = { { label = "Top healer", scope = "bg" }, { label = "Top damage", scope = "bg" },
      { label = "Most killing blows", scope = "team" }, { label = "Most honorable kills", scope = "team" } } }
  local line = sp.matchLine(long)
  assert(#line <= 255 and line:find("%. {star} Top healer") and line:find("Top damage in the BG") and not line:find("killing blows on"), line)
  IsInInstance, GetNumBattlefieldScores, C_PvP.GetScoreInfo, GetBattlefieldWinner, IsInGroup, GetPVPSessionStats = unpack(saved)
end)
step("emote buttons: a card after a player kill, the picked emotes, a click emotes at the victim", function()
  local core, eb, kudos = ns.core, ns.emotebar, ns.kudos
  local P = core.db().profile
  assert(eb, "no ns.emotebar")
  local did = {}
  local savedPE, savedLock, savedIn = C_ChatInfo.PerformEmote, InCombatLockdown, IsInInstance
  C_ChatInfo.PerformEmote = function(e, t) did[#did + 1] = e .. ">" .. tostring(t) return true end
  InCombatLockdown = function() return false end
  IsInInstance = function() return false, "none" end
  fire("ZONE_CHANGED_NEW_AREA")
  local function card()
    for _, r in ipairs(kudos.rows) do if r.emotebar and r:IsShown() then return r end end
  end
  P.emotebar.enabled, P.emotebar.inpvp, P.emotebar.window, P.emotebar.pinned = true, false, false, false
  eb.refresh()
  P.emotebar.emotes = { "SPIT", "LAUGH", "CRY", "ROAR" }
  kudos.clear()
  -- the defaults: four buttons, Spit Laugh Cry Roar, at the victim (realm left off)
  core.registerKill("Gorrak-Realm")
  local row = card()
  assert(row and #row.buttons == 4, "no emote card with 4 buttons")
  assert(row.label:GetText():find("Emote at.*Gorrak") and not row.label:GetText():find("Realm"), row.label:GetText())
  local labels = {}
  for i, b in ipairs(row.buttons) do labels[i] = b.token end
  assert(table.concat(labels, ",") == "SPIT,LAUGH,CRY,ROAR", table.concat(labels, ","))
  -- /target first: a secure macro button over each card button, with the full name
  local sec = eb.secure
  assert(#sec == 4 and sec[2].macro == "/target Gorrak-Realm" and sec[2].target == row.buttons[2] and sec[2]:IsShown(),
    "no /target button over the card's buttons")
  assert(eb.macroName("Bad\n/run x;y") == "Badrun xy", eb.macroName("Bad\n/run x;y"))
  -- the click goes through the secure button (only on the press it acts on), then emotes
  local savedCVar = GetCVarBool
  GetCVarBool = function() return false end
  sec[2].__scripts.PostClick(sec[2], "LeftButton", true)
  assert(#did == 0, "emoted on the press /target didn't use")
  sec[2].__scripts.PostClick(sec[2], "LeftButton", false)
  GetCVarBool = savedCVar
  assert(did[#did] == "LAUGH>Gorrak", tostring(did[#did]))
  assert(not card(), "the card stayed after a click")
  assert(not sec[2]:IsShown() and sec[2].target == nil, "the /target button stayed")
  -- secure buttons come off when a fight starts and go back on after it
  core.registerKill("Gorrak")
  assert(sec[1]:IsShown())
  fire("PLAYER_REGEN_DISABLED")
  assert(not sec[1]:IsShown(), "/target button left on in combat")
  fire("PLAYER_REGEN_ENABLED"); runTimers()
  assert(sec[1]:IsShown() and sec[1].macro == "/target Gorrak", "/target button not back after the fight")
  -- the preview gets none
  kudos.clear()
  eb.offer({ victim = "Gorrak", preview = true })
  for _, b in ipairs(sec) do assert(not b:IsShown() or not b.target or not b.target:IsShown(), "secure button on the preview") end
  kudos.clear()
  fire("PLAYER_REGEN_DISABLED"); fire("PLAYER_REGEN_ENABLED"); runTimers()
  -- one card at a time: a new kill takes over
  core.registerKill("One"); core.registerKill("Two")
  local n = 0
  for _, r in ipairs(kudos.rows) do if r.emotebar and r:IsShown() then n = n + 1 end end
  assert(n == 1 and card().label:GetText():find("Two"), "more than one emote card")
  -- in combat: queued for after the fight, not sent now
  InCombatLockdown = function() return true end
  local before = #did
  card().buttons[1].__scripts.OnClick(card().buttons[1])
  assert(#did == before, "emoted in combat")
  InCombatLockdown = function() return false end
  fire("PLAYER_REGEN_ENABLED"); runTimers(); runTimers()
  assert(did[#did] == "SPIT>Two", "the queued emote didn't go out after combat: " .. tostring(did[#did]))
  -- picked slots: "none" left out; all none = no card
  P.emotebar.emotes = { "BOW", "none", "none", "WAVE" }
  kudos.clear(); core.registerKill("Three")
  assert(#card().buttons == 2, "none slots shown")
  -- up to eight, in four lines of two
  P.emotebar.emotes = { "SPIT", "LAUGH", "CRY", "ROAR", "BOW", "WAVE", "DANCE", "FLEX", "CHICKEN" }
  kudos.clear(); core.registerKill("Eight")
  assert(#card().buttons == 8, "not eight buttons: " .. #card().buttons)
  assert(#eb.secure == 8 and eb.secure[8].macro == "/target Eight", "no /target on the eighth")
  P.emotebar.emotes = { "none", "none", "none", "none" }
  kudos.clear(); core.registerKill("Four")
  assert(not card(), "a card with no emotes")
  P.emotebar.emotes = { "SPIT", "LAUGH", "CRY", "ROAR" }
  -- switched off; and not in battlegrounds unless asked
  P.emotebar.enabled = false
  kudos.clear(); core.registerKill("Five")
  assert(not card(), "card while switched off")
  P.emotebar.enabled = true
  IsInInstance = function() return true, "pvp" end
  fire("ZONE_CHANGED_NEW_AREA")
  kudos.clear(); core.registerKill("Six")
  assert(not card(), "card in a battleground")
  P.emotebar.inpvp = true
  kudos.clear(); core.registerKill("Seven")
  assert(card(), "no card in a battleground with inpvp on")
  P.emotebar.inpvp = false
  -- in its own window: not in the Kudos stack; dragged, the spot is saved
  P.emotebar.window = true
  kudos.clear(); core.registerKill("Solo")
  for _, r in ipairs(kudos.rows) do assert(not r.emotebar, "the emote card went in the Kudos stack") end
  local w = rawget(_G, "SpicyKillStreaksEmoteWindow")
  local own = eb.offer({ victim = "Solo", preview = true })
  assert(w and own.ownWindow and own.__points[1].rel == w and own:IsShown(), "no emote window")
  assert(#own.buttons == 4, "the window card has no buttons")
  own.__scripts.OnDragStart(own); own.__scripts.OnDragStop(own)
  assert(type(P.emotebar.point) == "table", "the window's spot wasn't saved")
  eb.resetWindow()
  assert(P.emotebar.point == nil, "Reset spot didn't")
  own.close.__scripts.OnClick(own.close)
  assert(not own:IsShown(), "the window card's cross didn't close it")
  P.emotebar.window = false
  -- the preview emotes nothing
  kudos.clear()
  local pv = eb.offer({ victim = "Gorrak", preview = true })
  before = #did
  pv.buttons[1].__scripts.OnClick(pv.buttons[1])
  assert(#did == before, "the preview emoted")
  kudos.clear()
  -- keys: hidden secure buttons with plain emote macros; /target only while a kill's card is up
  IsInInstance = function() return false, "none" end
  fire("ZONE_CHANGED_NEW_AREA")
  local keys = eb.keys
  assert(#keys == 8 and keys[1].__gname == "SpicyKillStreaksEmoteKey1", "no key buttons")
  assert(rawget(_G, "BINDING_NAME_CLICK SpicyKillStreaksEmoteKey3:LeftButton") == "Emote button 3", "no binding name")
  assert(eb.slashFor("GOLFCLAP") == "/golfclap", eb.slashFor("GOLFCLAP"))
  rawset(_G, "EMOTE1_TOKEN", "SPIT"); rawset(_G, "EMOTE1_CMD1", "/crache")
  assert(eb.macroFor("ROAR", "Bad\n/run x") == "/target Badrun x\n/roar", eb.macroFor("ROAR", "Bad\n/run x"))
  eb.refresh()
  assert(keys[1].macro == "/spit" or keys[1].macro == "/crache", tostring(keys[1].macro))
  assert(keys[5].macro == "", "an empty slot has a macro")
  kudos.clear(); core.registerKill("Keyed-Realm")
  assert(keys[2].macro == "/target Keyed-Realm\n/laugh", tostring(keys[2].macro))
  -- a fight starts: no /target to an old name; a key press closes the card
  fire("PLAYER_REGEN_DISABLED")
  assert(keys[2].macro == "/laugh", "the key kept /target in combat: " .. keys[2].macro)
  InCombatLockdown = function() return true end
  local savedCVar2 = GetCVarBool
  GetCVarBool = function() return false end
  keys[2].__scripts.PostClick(keys[2], "LeftButton", false)
  assert(not card(), "a key press didn't close the card")
  InCombatLockdown = function() return false end
  fire("PLAYER_REGEN_ENABLED"); runTimers()
  -- the card going (expired or closed) takes /target off
  kudos.clear(); core.registerKill("Gone")
  assert(keys[1].macro:find("Gone"))
  local gone = card(); gone:Hide(); gone.__scripts.OnHide(gone)
  assert(not keys[1].macro:find("Gone"), "the key kept /target after the card went")
  -- the card shows the bound keys
  local savedGBK = GetBindingKey
  GetBindingKey = function(b) if b == "CLICK SpicyKillStreaksEmoteKey1:LeftButton" then return "SHIFT-1" end end
  kudos.clear(); core.registerKill("Hint")
  local t1 = card().buttons[1].text:GetText()
  assert(t1 and t1:find("S%-1"), "no key on the button: " .. tostring(t1))
  GetBindingKey = savedGBK
  -- the pinned bar: always there, secure buttons on it, no card in the stack
  kudos.clear()
  P.emotebar.pinned = true
  eb.refresh()
  local bar = eb.bar()
  assert(bar and bar:IsShown() and #bar.buttons == 4 and rawget(_G, "SpicyKillStreaksEmoteBar"):IsShown(), "no pinned bar")
  local bs = eb.barSecure
  assert(bs[3]:IsShown() and bs[3].target == bar.buttons[3] and bs[3].macro == "/cry", tostring(bs[3].macro))
  core.registerKill("Pinned")
  assert(not card(), "a card with the bar pinned")
  assert(bar.label:GetText():find("Pinned") and bs[1].macro:find("/target Pinned"), "the bar didn't point at the victim")
  -- in combat the bar stays and its buttons work (their macros); a click puts it back to idle
  fire("PLAYER_REGEN_DISABLED")
  InCombatLockdown = function() return true end
  assert(bs[1]:IsShown() and not bs[1].macro:find("target"), "the bar's buttons in combat")
  before = #did
  bs[1].__scripts.PostClick(bs[1], "LeftButton", false)
  assert(#did == before, "the bar's click emoted from code too (the macro does it)")
  assert(bar.label:GetText():find("Emotes"), "the bar didn't go back to idle")
  -- settings changed in combat: rebuilt after the fight
  P.emotebar.emotes = { "SPIT", "LAUGH" }
  eb.refresh()
  assert(eb.bar() == bar, "rebuilt in combat")
  InCombatLockdown = function() return false end
  GetCVarBool = savedCVar2
  fire("PLAYER_REGEN_ENABLED"); runTimers()
  assert(eb.bar() ~= bar and #eb.bar().buttons == 2 and not bs[3]:IsShown(), "not rebuilt after the fight")
  eb.bar().__scripts.OnDragStart(eb.bar()); eb.bar().__scripts.OnDragStop(eb.bar())
  eb.resetBar()
  assert(P.emotebar.barPoint == nil)
  P.emotebar.pinned = false
  P.emotebar.emotes = { "SPIT", "LAUGH", "CRY", "ROAR" }
  eb.refresh()
  assert(not rawget(_G, "SpicyKillStreaksEmoteBar"):IsShown(), "the bar stayed after unpinning")
  rawset(_G, "EMOTE1_TOKEN", nil); rawset(_G, "EMOTE1_CMD1", nil)
  IsInInstance, InCombatLockdown, C_ChatInfo.PerformEmote = savedIn, savedLock, savedPE
  fire("ZONE_CHANGED_NEW_AREA")
end)
step("request aid: offer on a player kill, send, a friend's request, on my way, avenged", function()
  local core, aid, kudos = ns.core, ns.aid, ns.kudos
  local P = core.db().profile
  local addon, said = {}, {}
  local oldSend = C_ChatInfo.SendAddonMessage
  C_ChatInfo.SendAddonMessage = function(_, msg, channel) addon[#addon + 1] = channel .. ": " .. msg return true end
  SendChatMessage = function(msg, channel) said[#said + 1] = channel .. ": " .. msg end
  GetRealZoneText = function() return "Ashenvale" end
  GetSubZoneText = function() return "Splintertree Post" end
  P.aid.enabled, P.aid.receive, P.aid.location, P.aid.chat, P.aid.sound = true, true, false, true, true
  P.sync.shareguild, P.sync.shareparty = true, true
  kudos.clear()
  -- our "Need help!" card, and the request it sends (zone only: location is off)
  local row = aid.offer({ killer = "Orcbro", level = 62 })
  assert(row and row.button, "no Need help card")
  row.button.__scripts.OnClick(row.button)
  assert(#addon == 1 and addon[1]:find("^GUILD: A\t" .. core.VERSION .. "\tOrcbro\t62\tAshenvale\tSplintertree Post\t%-\t%-\t%-\tPlayer%-1%-0001$"), addon[1])
  assert(#said == 1 and said[1]:find("Need help in Ashenvale %- Splintertree Post! Killed by Orcbro %(62%)"), said[1])
  -- a second request within the minute is refused
  local row2 = aid.offer({ killer = "Orcbro", level = 62 }); row2.button.__scripts.OnClick(row2.button)
  assert(#addon == 1, "asked twice within the cooldown")
  -- a friend's request, with a position: card, waypoint, on my way
  kudos.clear()
  fire("CHAT_MSG_ADDON", "SpicyKS", table.concat({ "A", "1.5.0", "Gankster", "60", "Barrens", "Crossroads", "1413", "0.5", "0.3", "Player-1-0005" }, "\t"), "GUILD", "Panda-Realm")
  assert(#kudos.rows == 1 and kudos.rows[1].label:GetText():find("Panda.*needs help"), kudos.rows[1] and kudos.rows[1].label:GetText())
  local req = kudos.rows[1]
  assert(req.sub:GetText():find("Barrens %- Crossroads %(50, 30%)"), req.sub:GetText())
  req.onMyWay.__scripts.OnClick(req.onMyWay)
  assert(addon[#addon] == "GUILD: W\t" .. core.VERSION .. "\tPlayer-1-0005\tPlayer-1-0001", addon[#addon])
  -- the same friend again within a minute: ignored
  fire("CHAT_MSG_ADDON", "SpicyKS", table.concat({ "A", "1.5.0", "Gankster", "60", "Barrens", "", "-", "-", "-", "Player-1-0005" }, "\t"), "GUILD", "Panda-Realm")
  assert(#kudos.rows == 1, "a repeated request shown")
  -- bad coordinates are dropped
  fire("CHAT_MSG_ADDON", "SpicyKS", table.concat({ "A", "1.5.0", "Other", "60", "Barrens", "", "99", "5", "-1", "Player-1-0006" }, "\t"), "GUILD", "Carl-Realm")
  assert(#kudos.rows == 2 and not kudos.rows[2].sub:GetText():find("%(%d+, %d+%)"), kudos.rows[2].sub:GetText())
  -- an answer to our request
  fire("CHAT_MSG_ADDON", "SpicyKS", table.concat({ "W", "1.5.0", "Player-1-0001", "Player-1-0007" }, "\t"), "GUILD", "Dan-Realm")
  assert(kudos.rows[#kudos.rows].label:GetText():find("Dan.*on the way"), kudos.rows[#kudos.rows].label:GetText())
  -- we kill Gankster: avenged Panda
  assert(aid.requests["gankster"], "request not remembered")
  local oldInfo = GetPlayerInfoByGUID
  GetPlayerInfoByGUID = function() return nil, nil, nil, nil, nil, "Gankster" end
  P.doretribution = true
  fire("PARTY_KILL", "Player-1-0001", "Player-1-0099")
  GetPlayerInfoByGUID = oldInfo
  assert(not aid.requests["gankster"], "avenge not taken")
  assert(addon[#addon] == "GUILD: X\t" .. core.VERSION .. "\tPlayer-1-0005\tGankster\tPlayer-1-0001", addon[#addon])
  -- a friend tells us they avenged us, and their kill also arrives in the feed: shown once
  kudos.clear()
  fire("CHAT_MSG_ADDON", "SpicyKS", table.concat({ "X", "1.6.0", "Player-1-0001", "Brute", "Player-1-0008" }, "\t"), "GUILD", "Eve-Realm")
  assert(#kudos.rows == 1 and kudos.rows[1].label:GetText():find("Eve.*avenged you"), kudos.rows[1] and kudos.rows[1].label:GetText())
  core.db().char.recentKillers = core.db().char.recentKillers or {}
  core.db().char.recentKillers["brute"] = time()
  aid.allyKill({ kind = "K", who = "Eve", other = "Brute" })
  assert(#kudos.rows == 1, "avenged shown twice")
  -- a friend kills who killed us: they avenged us
  core.db().char.recentKillers = core.db().char.recentKillers or {}
  core.db().char.recentKillers["orcbro"] = time()
  aid.allyKill({ kind = "K", who = "Bob", other = "Orcbro" })
  aid.previewOffer(); aid.previewRequest(); SlashCmdList.SPICYKILLSTREAKS("aid")
  kudos.clear()
  runTimers(); runTimers() -- (the kill's own broadcast, still queued)
  C_ChatInfo.SendAddonMessage = oldSend
  P.aid.chat = false
end)
step("guild board sync: merge the highest, reply with only what's higher", function()
  local core, sp = ns.core, ns.core.special
  local P = core.db().profile
  P.sync.shareguild = true
  core.db().global.boards = nil
  sp.boardSeen = {}
  sp.boardReplyPending = false
  local sent = {}
  local old = C_ChatInfo.SendAddonMessage
  C_ChatInfo.SendAddonMessage = function(_, msg, channel) sent[#sent + 1] = channel .. ": " .. msg return true end
  sp.boardNote("Panda", 12, 40, 3); sp.boardNote("Bob", 9, 15, 14)
  local head = table.concat({ "B", "1.5.0", sp.monthKey(), "Spice Guild" }, "\t")
  fire("CHAT_MSG_ADDON", "SpicyKS", head .. "\tL\tZed:7:20:2;Panda:15:41:3;Tester:99:99:99", "GUILD", "Carl-Realm")
  local players = sp.board().players
  assert(players.Zed and players.Zed.best == 7, "new player not merged")
  assert(players.Panda.best == 15 and players.Panda.kills == 41, "higher values not taken")
  assert(not players.Tester or players.Tester.best ~= 99, "an entry naming us was taken")
  -- a lower value never lowers ours
  fire("CHAT_MSG_ADDON", "SpicyKS", head .. "\tR\tPanda:3:1:0", "GUILD", "Dan-Realm")
  assert(players.Panda.best == 15, "a lower value lowered the board")
  -- our reply: only Bob (nobody sent him); Panda and Zed were already seen at least as high
  runTimers(); runTimers()
  assert(#sent == 1 and sent[1]:find("\tR\tBob:9:15:14$"), tostring(sent[1]))
  -- wrong guild or month: ignored
  fire("CHAT_MSG_ADDON", "SpicyKS", table.concat({ "B", "1.5.0", sp.monthKey(), "Other Guild", "R", "Evil:500:1:1" }, "\t"), "GUILD", "Eve-Realm")
  fire("CHAT_MSG_ADDON", "SpicyKS", table.concat({ "B", "1.5.0", "1999-01", "Spice Guild", "R", "Evil:500:1:1" }, "\t"), "GUILD", "Eve-Realm")
  assert(not players.Evil, "a board from another guild or month merged")
  -- at login: our whole board goes out as an "L"
  sent = {}
  sp.boardLoginSync(); runTimers(); runTimers()
  local all = table.concat(sent, "\n")
  assert(all:find("\tL\t") and all:find("Panda:15:41:3") and all:find("Bob:9:15:14") and all:find("Zed:7:20:2"), all)
  assert(not all:find("Tester:"), "our own entry sent in a board")
  C_ChatInfo.SendAddonMessage = old
end)
step("secrets: 15 is the male voice only; five ganks in five minutes play the secret line", function()
  local sp, P = ns.core.special, ns.core.db().profile
  P.dosurprises = true -- (the click-everything test above may have picked the Classic callouts)
  P.soundpack = "male"; assert(sp.secretFor(15) == "secret15.ogg" and sp.secretFor(25) and sp.secretFor(30) and sp.secretFor(40))
  P.soundpack = "female"; assert(sp.secretFor(15) == nil and sp.secretFor(30) == "secret30.ogg", "15 for another pack")
  P.soundpack = "male"
  local played = {}
  local old = PlaySoundFile
  PlaySoundFile = function(f) played[#played + 1] = tostring(f) return true end
  P.dosound = true; ns.core.db().global.snoozeUntil = 0
  sp.gankRun, sp.lastGankLine = {}, nil
  for _ = 1, 5 do sp.registerGank("Lowbie") end
  PlaySoundFile = old
  assert(played[#played]:find("secret30%.ogg$"), "the fifth gank: " .. tostring(played[#played]))
  local third
  for _, f in ipairs(played) do if f:find("secretgank%.ogg$") then third = true end end
  assert(third, "the third gank didn't play its secret")
  assert(not played[1]:find("secret30"), "the first gank played the secret")
end)
step("ganks in a group: no honor check", function()
  local sp = ns.core.special
  local oldGroup, oldCand = IsInGroup, sp.gankCandidate
  local ganked = {}
  local oldReg = sp.registerGank
  sp.registerGank = function(v) ganked[#ganked + 1] = v end
  sp.gankCandidate = function() return true end
  ns.core.db().profile.dogank = true
  IsInGroup = function() return true end
  local oldInfo = GetPlayerInfoByGUID
  GetPlayerInfoByGUID = function() return nil, nil, nil, nil, nil, "Lowbie" end
  fire("PARTY_KILL", "Player-1-0001", "Player-1-0123")
  assert(#ganked == 1 and ganked[1] == "Lowbie", "a gank in a group waited for honor")
  -- solo: still waits for honor, and honor rules it out
  IsInGroup = function() return false end
  GetPlayerInfoByGUID = function() return nil, nil, nil, nil, nil, "Lowbie2" end
  fire("PARTY_KILL", "Player-1-0001", "Player-1-0124")
  assert(#ganked == 1, "a solo gank didn't wait for honor")
  fire("PLAYER_PVP_KILLS_CHANGED", "player"); runTimers(); runTimers()
  assert(#ganked == 1, "honor didn't rule out a solo gank")
  IsInGroup, sp.gankCandidate, sp.registerGank, GetPlayerInfoByGUID = oldGroup, oldCand, oldReg, oldInfo
end)
step("flag sounds from the battleground's lines", function()
  local sp, P = ns.core.special, ns.core.db().profile
  P.doflagsounds, P.dosound, P.soundpack = true, true, "male"
  P.mutebg = false
  local played = {}
  local old = PlaySoundFile
  PlaySoundFile = function(f) played[#played + 1] = tostring(f) return true end
  local lines = {
    { "The Alliance Flag was picked up by Bob!", "flag_blue_taken" },
    { "The Horde flag was dropped by Ann!", "flag_red_dropped" },
    { "The Alliance Flag was returned to its base by Cid!", "flag_blue_returned" },
    { "Bob captured the Horde flag!", "flag_blue_scores" },
    { "Ann captured the Alliance flag!", "flag_red_scores" },
    { "The Horde have captured the flag!", "flag_red_scores" },
  }
  for _, l in ipairs(lines) do
    played = {}
    fire("CHAT_MSG_BG_SYSTEM_ALLIANCE", l[1])
    assert(played[1] and played[1]:find(l[2] .. "%.ogg$"), l[1] .. " -> " .. tostring(played[1]))
  end
  played = {}; fire("CHAT_MSG_BG_SYSTEM_HORDE", "Something else happened."); assert(#played == 0, "played for an unrelated line")
  PlaySoundFile = old
end)
step("screenshots: every kill, ganks too, a moment later", function()
  local sp, P = ns.core.special, ns.core.db().profile
  local shots = 0
  local old = Screenshot
  Screenshot = function() shots = shots + 1 end
  P.shotkill = true
  sp.registerGank("Lowbie"); assert(shots == 0, "taken at once, not a moment later")
  runTimers(); assert(shots == 1, "no screenshot for a gank")
  Screenshot = old
  P.shotkill = false
end)
step("friends: who's online, sharing by whisper, receiving only from friends, mute, status", function()
  local core, F, sp = ns.core, ns.friends, ns.core.special
  local P = core.db().profile
  local saved = { C_FriendList, C_BattleNet, BNGetNumFriends, GetNormalizedRealmName, WOW_PROJECT_ID, IsInInstance }
  IsInInstance = function() return false, "none" end
  fire("PLAYER_ENTERING_WORLD", false, false); runTimers()
  C_FriendList = {
    GetNumFriends = function() return 3 end,
    GetFriendInfoByIndex = function(i)
      return ({ { name = "Alice", connected = true }, { name = "Offline", connected = false }, { name = "Bob", connected = true } })[i]
    end,
  }
  GetNormalizedRealmName = function() return "MyRealm" end
  WOW_PROJECT_ID = 99
  BNGetNumFriends = function() return 4 end
  C_BattleNet = { GetFriendAccountInfo = function(i)
    local games = {
      { isOnline = true, clientProgram = "WoW", wowProjectID = 99, characterName = "Carl", realmName = "MyRealm", factionName = "Horde" },
      { isOnline = true, clientProgram = "WoW", wowProjectID = 99, characterName = "Dee", realmName = "MyRealm", factionName = "Alliance" },
      { isOnline = true, clientProgram = "App", characterName = "Eve", realmName = "MyRealm", factionName = "Horde" },
      { isOnline = true, clientProgram = "WoW", wowProjectID = 99, characterName = "Fay", factionName = "Horde" }, -- no realm given
    }
    return { gameAccountInfo = games[i] }
  end }
  F.forget()
  local list = F.online()
  local names = {}
  for _, f in ipairs(list) do names[#names + 1] = f.name end
  assert(table.concat(names, ",") == "Alice,Bob,Carl,Fay", "online friends: " .. table.concat(names, ","))
  -- sharing: off by default, then one whisper per friend we share with
  assert(core.defaults.profile.sync.sharefriends == false, "sharing with friends should be off by default")
  local sent = {}
  local old = C_ChatInfo.SendAddonMessage
  C_ChatInfo.SendAddonMessage = function(_, msg, channel, target) sent[#sent + 1] = channel .. ":" .. tostring(target) .. ":" .. msg:sub(1, 1) return 0 end
  P.sync.sharefriends, P.sync.shareparty, P.sync.shareguild = false, false, false
  F.broadcast("K\tx"); assert(#sent == 0, "sent with sharing off")
  P.sync.sharefriends = true
  -- nobody has answered yet: nobody gets it
  F.broadcast("K\tx"); assert(#sent == 0, "sent to friends who haven't said they run it")
  -- Alice, Bob and Carl run it (Bob answered by asking us); Bob is switched off
  for _, who in ipairs({ "Alice", "Bob", "Carl" }) do
    fire("CHAT_MSG_ADDON", "SpicyKS", table.concat({ "F!", "1.8.3", "1", "Player-1-0060" }, "\t"), "WHISPER", who)
  end
  sent = {}
  F.setPref("Bob", "share", false)
  F.broadcast("K\tx")
  assert(#sent == 2 and sent[1] == "WHISPER:Alice:K" and sent[2] == "WHISPER:Carl:K", table.concat(sent, " "))
  -- Fay's realm is unknown: shared with once she has answered
  fire("CHAT_MSG_ADDON", "SpicyKS", table.concat({ "F!", "1.8.3", "1", "Player-1-0050" }, "\t"), "WHISPER", "Fay")
  sent = {}; F.broadcast("K\tx")
  local toFay = false
  for _, m in ipairs(sent) do if m == "WHISPER:Fay:K" then toFay = true end end
  assert(toFay, "an answered friend with an unknown realm wasn't shared with: " .. table.concat(sent, " "))
  F.setPref("Bob", "share", true)
  assert(F.pref("Bob").share, "share not back on")
  -- a whispered kill: shown from a friend, ignored from a stranger, ignored when muted
  P.sync.friends.feed = true
  local lines = {}
  local oldPrint = print
  print = function(...) lines[#lines + 1] = table.concat({ ... }, " ") end
  local kill = function(victim, from) fire("CHAT_MSG_ADDON", "SpicyKS", table.concat({ "K", core.VERSION, victim, "1", "0", "0", "60", "60", "-", "Player-1-0042" }, "\t"), "WHISPER", from) end
  kill("Target1", "Alice")
  local shown = table.concat(lines, "\n")
  assert(shown:find("Target1"), "a friend's whispered kill wasn't shown")
  lines = {}
  kill("Target2", "Stranger")
  assert(not table.concat(lines, "\n"):find("Target2"), "a stranger's whispered kill was shown")
  F.mute("Alice", true); lines = {}
  kill("Target3", "Alice")
  assert(not table.concat(lines, "\n"):find("Target3"), "a muted friend's kill was shown")
  SlashCmdList.SPICYKILLSTREAKS("unmute Alice"); assert(not F.isMuted("Alice"), "unmute didn't work")
  SlashCmdList.SPICYKILLSTREAKS("mute Guildie Name"); assert(F.isMuted("Guildie Name"), "mute by slash didn't work")
  F.mute("Guildie Name", false)
  print = oldPrint
  -- status: we ask, a friend answers, and we answer their question
  sent = {}
  assert(F.check() == 4, "didn't ask every online friend")
  fire("CHAT_MSG_ADDON", "SpicyKS", table.concat({ "F!", "1.8.0", "1", "Player-1-0043" }, "\t"), "WHISPER", "Alice")
  assert(F.status.alice and F.status.alice.version == "1.8.0" and F.status.alice.sharing, "status not saved")
  -- /sks who asks friends too, and prints their answers
  sent = {}
  SlashCmdList.SPICYKILLSTREAKS("who")
  assert(#sent <= 2, "friends asked all at once, not spaced out: " .. table.concat(sent, " "))
  for _ = 1, 10 do runTimers() end
  local whispered = 0
  for _, m in ipairs(sent) do if m:find("^WHISPER:") then whispered = whispered + 1 end end
  assert(whispered == 4, "/sks who didn't ask the online friends: " .. table.concat(sent, " "))
  local said = {}
  local oldPrint2 = print
  print = function(...) said[#said + 1] = table.concat({ ... }, " ") end
  fire("CHAT_MSG_ADDON", "SpicyKS", table.concat({ "F!", "1.8.0", "0", "Player-1-0045" }, "\t"), "WHISPER", "Carl")
  print = oldPrint2
  assert(table.concat(said, "\n"):find("Carl %(friend%) runs"), "friend's answer not printed")
  -- when the asking is done, one line with the count: 1 here (Carl), then 0 when nobody answers
  said = {}
  print = function(...) said[#said + 1] = table.concat({ ... }, " ") end
  SlashCmdList.SPICYKILLSTREAKS("who")
  fire("CHAT_MSG_ADDON", "SpicyKS", table.concat({ "F!", "1.8.0", "0", "Player-1-0045" }, "\t"), "WHISPER", "Carl")
  for _ = 1, 10 do runTimers() end
  assert(table.concat(said, "\n"):find("Done: 1 other player runs", 1, true), "no count at the end: " .. table.concat(said, " / "))
  said = {}
  SlashCmdList.SPICYKILLSTREAKS("who")
  for _ = 1, 10 do runTimers() end
  print = oldPrint2
  assert(table.concat(said, "\n"):find("Done: nobody else", 1, true), "no line for 0 answers: " .. table.concat(said, " / "))
  sent = {}
  fire("CHAT_MSG_ADDON", "SpicyKS", table.concat({ "F?", "1.8.0", "0", "Player-1-0044" }, "\t"), "WHISPER", "Bob")
  assert(sent[1] == "WHISPER:Bob:F", "didn't answer a friend's question: " .. tostring(sent[1]))
  -- a Kudos reaction to a friend's kill goes back to them by whisper
  local kudos = ns.kudos
  kudos.clear(); P.kudos.give = true
  kudos.allyEvent({ kind = "K", sender = "Alice", channel = "WHISPER", who = "Alice", other = "Foe", rank = 0, multi = 0,
    streak = 1, guid = "Player-1-0042" })
  assert(#kudos.rows == 1, "no Kudos card for a friend's kill")
  sent = {}
  kudos.rows[1].buttons[1].__scripts.OnClick(kudos.rows[1].buttons[1])
  assert(sent[1] == "WHISPER:Alice:R", "kudos not whispered back: " .. tostring(sent[1]))
  kudos.clear()
  -- a friend who's also a guildmate: reached through the guild, never whispered (while we share with it)
  local oldRoster, oldNum, oldInGuild = GetGuildRosterInfo, GetNumGuildMembers, IsInGuild
  GetNumGuildMembers = function() return 1 end
  GetGuildRosterInfo = function() return "Carl-MyRealm" end
  IsInGuild = function() return true end
  P.sync.shareguild = true
  sent = {}; F.broadcast("K\tx")
  for _, m in ipairs(sent) do assert(m ~= "WHISPER:Carl:K", "whispered a guildmate") end
  P.sync.shareguild = false
  sent = {}; F.broadcast("K\tx")
  local toCarl = false
  for _, m in ipairs(sent) do if m == "WHISPER:Carl:K" then toCarl = true end end
  assert(toCarl, "not sharing with the guild, a guildmate friend should be whispered")
  -- but still asked whether they run it (or they'd drop off the Friends page once the roster loads)
  P.sync.shareguild = true
  F.status.carl, F.status.Carl = nil, nil
  F.askedAt, F.cantReach = {}, {}
  sent = {}; F.check()
  for _ = 1, 10 do runTimers() end
  local askedCarl = false
  for _, m in ipairs(sent) do if m:find("^WHISPER:Carl:F") then askedCarl = true end end
  assert(askedCarl, "a guildmate friend wasn't asked whether they run it: " .. table.concat(sent, " "))
  fire("CHAT_MSG_ADDON", "SpicyKS", table.concat({ "F!", "1.8.0", "1", "Player-1-0045" }, "\t"), "WHISPER", "Carl")
  P.sync.shareguild = false
  GetGuildRosterInfo, GetNumGuildMembers, IsInGuild = oldRoster, oldNum, oldInGuild
  -- finding friends by itself: asks only those who haven't said they run it, not again too soon
  sent = {}; F.askedAt = {}
  F.askNew()
  local asked = {}
  for _, m in ipairs(sent) do asked[#asked + 1] = m end
  assert(#asked == 0, "asked friends who already answered: " .. table.concat(asked, " "))
  -- /sks friends explains who's in and who's out, and why
  local said2 = {}
  local oldPrint3 = print
  print = function(...) said2[#said2 + 1] = table.concat({ ... }, " ") end
  SlashCmdList.SPICYKILLSTREAKS("friends")
  print = oldPrint3
  local out = table.concat(said2, "\n")
  assert(out:find("Carl %- included") and out:find("Dee %- other faction") and out:find("Eve %- not in WoW"), out)
  -- the Friends page with the list and the mute card
  ns.ui.open(); ns.ui.show("friends", true)
  C_ChatInfo.SendAddonMessage = old
  C_FriendList, C_BattleNet, BNGetNumFriends, GetNormalizedRealmName, WOW_PROJECT_ID, IsInInstance = unpack(saved)
  P.sync.sharefriends, P.sync.shareparty, P.sync.shareguild = false, true, true
  F.forget()
  runTimers(); runTimers()
end)
step("kudos popup fades out in combat and back after, cards paused", function()
  local kudos, P = ns.kudos, ns.core.db().profile
  local clock = 5000
  local oldTime = GetTime
  GetTime = function() return clock end
  P.kudos.combathide = true
  kudos.clear(); kudos.preview()
  local holder = rawget(_G, "SpicyKillStreaksKudos")
  local fader
  for _, f in ipairs(ALLFRAMES) do if f.__scripts.OnUpdate and not f.__parent and f.__events == nil and f ~= holder then fader = fader or f end end
  holder.__alpha = 1
  holder.GetAlpha = function(self) return self.__alpha end
  holder.SetAlpha = function(self, a) self.__alpha = a end
  holder:Show()
  fire("PLAYER_REGEN_DISABLED")
  for _ = 1, 20 do for _, f in ipairs(ALLFRAMES) do if f.__shown and f.__scripts.OnUpdate and f.__parent == nil and f ~= holder then f.__scripts.OnUpdate(f, 0.05) end end end
  assert(holder.__alpha == 0 and not holder.__shown, "popup not hidden in combat: alpha " .. tostring(holder.__alpha))
  local before = #kudos.rows
  clock = clock + 60 -- a long fight: the cards wait for us
  fire("PLAYER_REGEN_ENABLED")
  assert(holder.__shown and #kudos.rows == before, "popup not back, or cards dropped after combat")
  GetTime = oldTime
  kudos.clear()
end)
step("KOS list: offer, nemesis, payback, typed name confirmed on sight, sighting alert", function()
  local core, K, kudos = ns.core, ns.kos, ns.kudos
  local P = core.db().profile
  core.db().global.kos, core.db().global.rivals = {}, {}
  P.kos.enabled, P.kos.offer, P.kos.nemesis, P.kos.sightings, P.kos.sightsound = true, true, true, true, true
  P.dochat, P.doretribution = true, true
  kudos.clear()
  local said = {}
  local oldPrint = print
  print = function(...) said[#said + 1] = table.concat({ ... }, " ") end
  -- killed twice by Orcbro: "Add to KOS?"
  K.onDeath("Orcbro", "Player-1-0777", 60)
  assert(#kudos.rows == 0, "offered after one death")
  K.onDeath("Orcbro", "Player-1-0777", 60)
  assert(#kudos.rows == 1, "no Add to KOS card after two deaths")
  local addButton
  for _, f in ipairs(ALLFRAMES) do if f.__parent == kudos.rows[1] and f.text and f.text.__text == "Add to KOS" then addButton = f end end
  assert(addButton, "no Add to KOS button"); addButton.__scripts.OnClick(addButton)
  local e = K.entry("Player-1-0777")
  assert(e and e.name == "Orcbro" and e.killedMe == 2, "not added with the tally")
  -- three in a row by Brute: nemesis, by itself
  for _ = 1, 3 do K.onDeath("Brute", "Player-1-0888", 61) end
  assert(K.entry("Player-1-0888") and K.entry("Player-1-0888").nemesis, "no nemesis after 3 deaths in a row")
  -- payback: killing the nemesis is NEMESIS SLAIN!
  local oldInfo = GetPlayerInfoByGUID
  GetPlayerInfoByGUID = function() return nil, nil, nil, nil, nil, "Brute" end
  said = {}
  local played = {}
  local oldPSF = PlaySoundFile
  PlaySoundFile = function(f) played[#played + 1] = tostring(f) return true end
  P.dosound = true
  fire("PARTY_KILL", "Player-1-0001", "Player-1-0888")
  PlaySoundFile = oldPSF
  GetPlayerInfoByGUID = oldInfo
  assert(table.concat(said, "\n"):find("NEMESIS SLAIN"), "no NEMESIS SLAIN: " .. table.concat(said, " | "))
  local nemesisSound = false
  for _, f in ipairs(played) do if f:find("nemesis%.ogg$") then nemesisSound = true end end
  assert(nemesisSound, "the nemesis line didn't play: " .. table.concat(played, " "))
  assert(K.entry("Player-1-0888").iKilled == 1, "kill not tallied")
  -- typed name: unconfirmed, then confirmed when seen
  SlashCmdList.SPICYKILLSTREAKS("kos Sneaky Pete")
  assert(core.db().global.kos["name:sneakypete"] and core.db().global.kos["name:sneakypete"].unconfirmed, "typed name not added")
  local saved = { UnitExists, UnitIsPlayer, UnitCanAttack, UnitGUID, GetUnitName, UnitLevel }
  UnitExists = function() return true end; UnitIsPlayer = function() return true end; UnitCanAttack = function() return true end
  UnitGUID = function(u) if u == "player" then return "Player-1-0001" end return "Player-1-0999" end
  GetUnitName = function() return "Sneaky Pete" end; UnitLevel = function() return 58 end
  kudos.clear()
  K.sight("target")
  local yes
  for _, f in ipairs(ALLFRAMES) do if kudos.rows[1] and f.__parent == kudos.rows[1] and f.text and f.text.__text == "Yes" then yes = f end end
  assert(yes, "no confirm card for a typed name"); yes.__scripts.OnClick(yes)
  assert(K.entry("Player-1-0999") and not core.db().global.kos["name:sneakypete"], "typed name not linked to the player")
  -- a sighting of a listed player: an alert
  said = {}
  GetUnitName = function() return "Orcbro" end
  UnitGUID = function(u) if u == "player" then return "Player-1-0001" end return "Player-1-0777" end
  K.sight("mouseover")
  assert(table.concat(said, "\n"):find("KOS: Orcbro %(58%) nearby"), "no sighting alert: " .. table.concat(said, " | "))
  UnitExists, UnitIsPlayer, UnitCanAttack, UnitGUID, GetUnitName, UnitLevel = unpack(saved)
  print = oldPrint
  ns.ui.open("kos"); ns.ui.show("kos", true)
  kudos.clear()
  runTimers(); runTimers()
end)
step("muting covers kudos and help requests too, and the guild board has Mute buttons", function()
  local core, F, kudos, sp = ns.core, ns.friends, ns.kudos, ns.core.special
  local P = core.db().profile
  P.kudos.receive, P.aid.receive = true, true
  kudos.clear()
  F.mute("Noisy", true)
  sp.ownEvent("K", "r2")
  fire("CHAT_MSG_ADDON", "SpicyKS", table.concat({ "R", "1.9.0", "Player-1-0001", "party", "K", "H", "Orc", "2", "Player-1-0070" }, "\t"), "GUILD", "Noisy-Realm")
  fire("CHAT_MSG_ADDON", "SpicyKS", table.concat({ "A", "1.9.0", "Foe", "60", "Barrens", "", "-", "-", "-", "Player-1-0070" }, "\t"), "GUILD", "Noisy-Realm")
  assert(#kudos.rows == 0, "a muted player's kudos or help request was shown")
  F.mute("Noisy", false)
  -- the board's Mute button
  sp.boardNote("Pal", 4, 10, 2)
  ns.ui.open("board"); ns.ui.show("board", true)
  local muteButton
  for _, f in ipairs(ALLFRAMES) do if f.text and f.text.__text == "Mute" and f.__scripts.OnClick then muteButton = f end end
  assert(muteButton, "no Mute button on the guild board")
  kudos.clear()
end)
step("the kill line in chat ends with the streak", function()
  local P = ns.core.db().profile
  P.dochat = true
  local saved = { UnitExists, UnitName, UnitLevel, UnitIsPlayer, GetPlayerInfoByGUID, IsInInstance }
  IsInInstance = function() return false, "none" end
  fire("PLAYER_ENTERING_WORLD", false, false); runTimers()
  UnitExists = function(u) return u == "target" or u == "player" end
  UnitIsPlayer = function(u) return u == "target" end
  UnitLevel = function() return 48 end
  local said = {}
  local oldPrint = print
  print = function(...) said[#said + 1] = table.concat({ ... }, " ") end
  for i, name in ipairs({ "Firstfoe", "Secondfoe" }) do
    UnitName = function(u) if u == "target" then return name end return "Tester" end
    GetPlayerInfoByGUID = function() return nil, nil, nil, nil, nil, name end
    fire("PLAYER_TARGET_CHANGED")
    fire("PARTY_KILL", "Player-1-0001", "Player-1-050" .. i)
    runTimers(); runTimers()
  end
  print = oldPrint
  UnitExists, UnitName, UnitLevel, UnitIsPlayer, GetPlayerInfoByGUID, IsInInstance = unpack(saved)
  local out = table.concat(said, "\n")
  assert(out:find("killed Secondfoe! (", 1, true) and out:find(" streak)", 1, true), "no streak in chat: " .. out)
  assert(not out:find("(1 streak)", 1, true), "a first kill shouldn't say (1 streak)")
end)
step("the same player killed again later counts again (a repeat at once doesn't)", function()
  local P = ns.core.db().profile
  P.dochat = true
  local saved = { UnitExists, UnitName, UnitLevel, UnitIsPlayer, GetPlayerInfoByGUID, IsInInstance, GetTime }
  IsInInstance = function() return false, "none" end
  fire("PLAYER_ENTERING_WORLD", false, false); runTimers()
  UnitExists = function(u) return u == "player" end
  UnitIsPlayer = function() return false end
  UnitLevel = function() return 48 end
  UnitName = function() return "Tester" end
  GetPlayerInfoByGUID = function() return nil, nil, nil, nil, nil, "Repeatfoe" end
  local clock = 1000
  GetTime = function() return clock end
  local said = {}
  local oldPrint = print
  print = function(...) said[#said + 1] = table.concat({ ... }, " ") end
  local function killed()
    local n = 0
    for _, line in ipairs(said) do if line:find("killed Repeatfoe!", 1, true) then n = n + 1 end end
    return n
  end
  fire("PARTY_KILL", "Player-1-0001", "Player-1-0600")
  fire("PARTY_KILL", "Player-1-0001", "Player-1-0600") -- the game repeating itself
  runTimers(); runTimers()
  local first = killed()
  clock = clock + 60
  fire("PARTY_KILL", "Player-1-0001", "Player-1-0600")
  runTimers(); runTimers()
  print = oldPrint
  UnitExists, UnitName, UnitLevel, UnitIsPlayer, GetPlayerInfoByGUID, IsInInstance, GetTime = unpack(saved)
  assert(first == 1, "the first kill counted " .. first .. " times")
  assert(killed() == 2, "killing them again a minute later wasn't counted")
end)
step("NPC kills: local only, their own streak, nothing sent, real streak untouched", function()
  local P = ns.core.db().profile
  P.dochat, P.dopve = true, true
  P.sync.shareguild, P.sync.shareparty = true, true
  local saved = { UnitExists, UnitName, IsInInstance, GetPlayerInfoByGUID, UnitNameFromGUID }
  IsInInstance = function() return false, "none" end
  fire("PLAYER_ENTERING_WORLD", false, false); runTimers()
  UnitExists = function(u) return u == "player" end
  UnitName = function() return "Tester" end
  UnitNameFromGUID = function() return "Boar" end
  local before = ns.core.streak()
  local m = ns.core.db().char
  local monthKills = m.monthKills or 0
  local sent, said = {}, {}
  local oldSend, oldPrint = C_ChatInfo.SendAddonMessage, print
  C_ChatInfo.SendAddonMessage = function(_, msg) sent[#sent + 1] = msg return 0 end
  print = function(...) said[#said + 1] = table.concat({ ... }, " ") end
  fire("PARTY_KILL", "Player-1-0001", "Creature-0-1-0-1-100-0000000001")
  fire("PARTY_KILL", "Player-1-0001", "Creature-0-1-0-1-100-0000000002")
  runTimers(); runTimers()
  C_ChatInfo.SendAddonMessage, print = oldSend, oldPrint
  UnitExists, UnitName, IsInInstance, GetPlayerInfoByGUID, UnitNameFromGUID = unpack(saved)
  P.dopve = false
  local out = table.concat(said, "\n")
  assert(out:find("killed Boar!", 1, true), "no NPC kill shown: " .. out)
  assert(out:find("(2 streak)", 1, true), "the NPC kills' own streak isn't counting: " .. out)
  assert(#sent == 0, "an NPC kill was sent: " .. table.concat(sent, " / "))
  assert(ns.core.streak() == before, "the real streak changed")
  assert((m.monthKills or 0) == monthKills, "an NPC kill counted in this month's stats")
end)
step("NPC kills by our pet: no PARTY_KILL and no health update, found when the fight ends", function()
  local P = ns.core.db().profile
  P.dochat, P.dopve = true, true
  local saved = { UnitExists, UnitName, UnitIsPlayer, UnitIsDead, UnitCanAttack, UnitAffectingCombat, UnitGUID,
    rawget(_G, "UnitTokenFromGUID"), rawget(_G, "UnitIsTapDenied"), IsInInstance }
  IsInInstance = function() return false, "none" end
  local mob = { target = nil, pettarget = nil } -- unit -> GUID
  local dead, fighting = {}, true
  UnitExists = function(u) return u == "player" or u == "pet" or mob[u] ~= nil end
  UnitGUID = function(u) if u == "player" then return "Player-1-0001" end if u == "pet" then return "Pet-0-1" end return mob[u] end
  UnitName = function(u) if mob[u] then return "Strider" end return "Tester" end
  UnitIsPlayer = function(u) return u == "player" end
  UnitIsDead = function(u) return mob[u] ~= nil and dead[mob[u]] or false end
  UnitCanAttack = function() return true end
  UnitAffectingCombat = function(u) return fighting end
  UnitIsTapDenied = function() return false end
  UnitTokenFromGUID = function(g) for u, id in pairs(mob) do if id == g then return u end end end
  local said, oldPrint = {}, print
  print = function(...) said[#said + 1] = table.concat({ ... }, " ") end
  local function kills() local n = 0 for _, l in ipairs(said) do if l:find("killed Strider!", 1, true) then n = n + 1 end end return n end
  -- 1. our target, killed by the pet: no UNIT_HEALTH comes for the death
  local A = "Creature-0-1-0-1-200-00000000A1"
  mob.target, mob.pettarget = A, A
  fire("PLAYER_TARGET_CHANGED"); fire("UNIT_TARGET", "pet"); fire("PLAYER_REGEN_DISABLED")
  dead[A] = true; fighting = false
  fire("PLAYER_REGEN_ENABLED"); runTimers(); runTimers(); runTimers()
  local first = kills()
  -- 2. not our target: only the pet's (it drops its target when the mob dies; a nameplate still shows it)
  local B = "Creature-0-1-0-1-200-00000000B2"
  mob.target, mob.pettarget = nil, B; fighting = true
  fire("PLAYER_TARGET_CHANGED"); fire("UNIT_TARGET", "pet"); fire("PLAYER_REGEN_DISABLED")
  dead[B] = true; mob.pettarget = nil; mob.nameplate1 = B; fighting = false
  fire("UNIT_TARGET", "pet"); fire("PLAYER_REGEN_ENABLED"); runTimers(); runTimers(); runTimers()
  local second = kills()
  print = oldPrint
  UnitExists, UnitName, UnitIsPlayer, UnitIsDead, UnitCanAttack, UnitAffectingCombat, UnitGUID,
    UnitTokenFromGUID, UnitIsTapDenied, IsInInstance = unpack(saved)
  P.dopve = false
  assert(first == 1, "the pet's kill of our target counted " .. first .. " times: " .. table.concat(said, " / "))
  assert(second == 2, "the pet's kill of its own target wasn't counted: " .. table.concat(said, " / "))
end)
step("a grey player with a family name is a gank (UnitName gives only the first name)", function()
  local P = ns.core.db().profile
  P.dochat, P.dogank = true, true
  local sp = ns.core.special
  assert(sp.greyLevel(41) == 32 and sp.greyLevel(60) == 47 and sp.greyLevel(20) == 13, "grey levels")
  local saved = { UnitExists, UnitName, UnitLevel, UnitIsPlayer, GetPlayerInfoByGUID, IsInInstance, IsInGroup }
  IsInInstance = function() return false, "none" end
  IsInGroup = function() return false end
  fire("PLAYER_ENTERING_WORLD", false, false); runTimers()
  UnitExists = function(u) return u == "target" or u == "player" end
  UnitIsPlayer = function(u) return u == "target" end
  UnitName = function(u) if u == "target" then return "Xc" end return "Tester" end
  UnitLevel = function(u) if u == "target" then return 32 end return 41 end
  fire("PLAYER_TARGET_CHANGED")
  UnitExists = function(u) return u == "player" end -- (they're dead and gone from the target)
  GetPlayerInfoByGUID = function() return nil, nil, nil, nil, nil, "Xc Bnm" end
  local said = {}
  local oldPrint = print
  print = function(...) said[#said + 1] = table.concat({ ... }, " ") end
  fire("PARTY_KILL", "Player-1-0001", "Player-1-0700")
  for _ = 1, 3 do runTimers() end
  print = oldPrint
  UnitExists, UnitName, UnitLevel, UnitIsPlayer, GetPlayerInfoByGUID, IsInInstance, IsInGroup = unpack(saved)
  local out = table.concat(said, "\n")
  assert(out:find("ganked a level 32 Xc Bnm", 1, true), "not a gank: " .. out)
end)
step("big game hunter: a player 10+ levels above us", function()
  local core = ns.core
  local P = core.db().profile
  P.dobiggame, P.dochat, P.dosound = true, true, true
  local saved = { UnitExists, UnitName, UnitLevel, UnitIsPlayer, GetPlayerInfoByGUID, IsInInstance }
  IsInInstance = function() return false, "none" end
  fire("PLAYER_ENTERING_WORLD", false, false); runTimers()
  UnitExists = function(u) return u == "target" or u == "player" end
  UnitName = function(u) if u == "target" then return "Giant" end return "Tester" end
  UnitLevel = function(u) if u == "target" then return 60 end return 48 end
  UnitIsPlayer = function(u) return u == "target" end
  fire("PLAYER_TARGET_CHANGED")
  GetPlayerInfoByGUID = function() return nil, nil, nil, nil, nil, "Giant" end
  local said, played, sent = {}, {}, {}
  local oldPrint, oldPSF, oldSend = print, PlaySoundFile, C_ChatInfo.SendAddonMessage
  print = function(...) said[#said + 1] = table.concat({ ... }, " ") end
  PlaySoundFile = function(f) played[#played + 1] = tostring(f) return true end
  C_ChatInfo.SendAddonMessage = function(_, msg, channel) sent[#sent + 1] = msg return 0 end
  P.sync.shareguild = true
  fire("PARTY_KILL", "Player-1-0001", "Player-1-0444")
  runTimers(); runTimers()
  print, PlaySoundFile, C_ChatInfo.SendAddonMessage = oldPrint, oldPSF, oldSend
  UnitExists, UnitName, UnitLevel, UnitIsPlayer, GetPlayerInfoByGUID, IsInInstance = unpack(saved)
  local out = table.concat(said, "\n")
  assert(out:find("BIG GAME HUNTER") and out:find("level 60 Giant"), out)
  local heard = false
  for _, f in ipairs(played) do if f:find("biggame%.ogg$") then heard = true end end
  assert(heard, "no big game sound: " .. table.concat(played, " "))
  local flagged = false
  for _, m in ipairs(sent) do if m:find("^K\t.-\tGiant\t.-\tB\t%u*:%u*\tPlayer") then flagged = true end end
  assert(flagged, "the kill wasn't shared as big game: " .. table.concat(sent, " | "))
end)
step("debug log window", function() ns.core.debugLog.setEnabled(true); ns.core.debugLog.add("hello"); ns.core.debugLog.setEnabled(false) end)
step("/sks minimap hides", function() ns.core.db().global.minimap.hide = false; SlashCmdList.SPICYKILLSTREAKS("minimap"); assert(ns.core.db().global.minimap.hide) end)
step("a priest's Spirit of Redemption is one death", function()
  local saved = { IsInInstance, UnitIsDeadOrGhost, rawget(_G, "C_UnitAuras") }
  IsInInstance = function() return false, "none" end
  local dead, spirit = true, false
  UnitIsDeadOrGhost = function() return dead end
  C_UnitAuras = { GetPlayerAuraBySpellID = function(id) if spirit and id == 27827 then return { spellId = id } end end }
  local function deaths() local _, d = ns.core.streak() return d end
  local before = deaths()
  fire("PLAYER_DEAD")
  for _ = 1, 6 do runTimers() end
  -- the spirit: "alive", then dead again when it fades
  dead, spirit = false, true
  fire("PLAYER_ALIVE"); fire("PLAYER_UNGHOST")
  dead, spirit = true, false
  fire("PLAYER_DEAD")
  for _ = 1, 6 do runTimers() end
  assert(deaths() == before + 1, "Spirit of Redemption counted " .. (deaths() - before) .. " deaths")
  dead = false
  fire("PLAYER_UNGHOST")
  IsInInstance, UnitIsDeadOrGhost, C_UnitAuras = saved[1], saved[2], saved[3]
end)
step("lowbie spam limit: 3 ganks shared, then a bundle of levels every 5 minutes", function()
  local sp, P = ns.core.special, ns.core.db().profile
  local sent = {}
  local oldSend, oldTime = C_ChatInfo.SendAddonMessage, GetTime
  local clock = 1000
  GetTime = function() return clock end
  C_ChatInfo.SendAddonMessage = function(_, m, channel) sent[#sent + 1] = m return 0 end
  P.sync.shareguild, P.sync.limitganks = true, true
  sp.gankShares, sp.gankHold = nil, nil
  for i = 1, 3 do sp.registerGank("Lowbie" .. i); clock = clock + 10; runTimers() end
  sp.registerGank("Lowbie4"); sp.registerGank("Lowbie5") -- (the 5 minutes haven't passed: no runTimers)
  local kills, bundles = 0, {}
  for _, m in ipairs(sent) do
    if m:find("^K\t") then kills = kills + 1 elseif m:find("^Y\t") then bundles[#bundles + 1] = m end
  end
  assert(kills == 3 and #bundles == 0, "sent " .. kills .. " kills before the limit")
  local said = table.concat(printed, "\n")
  assert(said:find("Lowbie spree! Your ganks are now shared once every 5 minutes"), "no rate limit line")
  assert(sp.gankHold and #sp.gankHold.levels == 2, "the 4th and 5th weren't held")
  runTimers(); runTimers() -- the 5 minutes pass: the bundle goes out
  for _, m in ipairs(sent) do if m:find("^Y\t") then bundles[#bundles + 1] = m end end
  assert(#bundles == 1 and bundles[1]:find("^Y\t[%d.]+\t2\t0,0\tPlayer"), tostring(bundles[1]))
  runTimers() -- a quiet 5 minutes: the limit ends
  assert(sp.gankHold == nil, "the limit didn't end")
  -- off: every gank is shared
  P.sync.limitganks = false
  local before = #sent
  for i = 1, 5 do sp.registerGank("Lowbie" .. i); runTimers() end
  assert(#sent == before + 5, "the switch didn't turn the limit off")
  P.sync.limitganks = true
  -- a friend's bundle: levels only, and a youngling line
  local n = #printed
  local oldFeed = P.sync.guild.feed
  P.sync.guild.feed = true
  fire("CHAT_MSG_ADDON", "SpicyKS", table.concat({ "Y", "2.5.0", "3", "12,9,-1", "Player-1-0005" }, "\t"), "GUILD", "Panda-Realm")
  local line = printed[#printed] or ""
  assert(#printed > n and line:find("Panda.* ganked 3 lowbies %(levels 12, 9, %?%?%)%. "), line)
  -- junk is dropped
  n = #printed
  fire("CHAT_MSG_ADDON", "SpicyKS", table.concat({ "Y", "2.5.0", "x", "|cff", "Player-1-0006" }, "\t"), "GUILD", "Carl-Realm")
  assert(#printed == n, "a broken bundle was shown")
  P.sync.guild.feed = oldFeed
  C_ChatInfo.SendAddonMessage, GetTime = oldSend, oldTime
end)
step("settings always open: /sks, /sks options, and again after a failed build", function()
  local win = rawget(_G, "SpicyKillStreaksWindow")
  win:Hide()
  SlashCmdList.SPICYKILLSTREAKS("")
  assert(rawget(_G, "SpicyKillStreaksWindow").__shown, "/sks didn't open the window")
  SlashCmdList.SPICYKILLSTREAKS("options")
  assert(rawget(_G, "SpicyKillStreaksWindow").__shown, "/sks options didn't open the window")
  -- the window breaks: /sks builds it again
  ns.ui.reset()
  SlashCmdList.SPICYKILLSTREAKS("")
  assert(rawget(_G, "SpicyKillStreaksWindow").__shown, "/sks didn't rebuild the window")
  -- Stats is a page now, with a reset that asks twice
  ns.ui.show("stats", true)
  assert(ns.ui.current == "stats")
  local P = ns.core.db().profile
  P.maxstreak = 9
  local function button(label)
    for i = #FONTSTRINGS, 1, -1 do
      local fs = FONTSTRINGS[i]
      if fs.__text == label and fs.__parent and fs.__parent.__scripts.OnClick then return fs.__parent end
    end
  end
  local b = button("Reset stats"); b.__scripts.OnClick(b)
  assert(P.maxstreak == 9, "one click shouldn't reset")
  b = button("Click again to delete all stats"); b.__scripts.OnClick(b)
  assert(P.maxstreak == 0, "two clicks should reset")
  ns.ui.show("home", true)
end)
step("guild board: two of our characters with the same first name each keep their row", function()
  local sp = ns.core.special
  local g = ns.core.db().global
  g.boards, g.mine = {}, {}
  local savedGUID, savedName = UnitGUID, UnitName
  local roster = { { "Cora Nado-Realm", "Player-1-MAIN" }, { "Cora Smith-Realm", "Player-1-ALT" }, { "Bob Stone-Realm", "Player-1-BOB" } }
  GetNumGuildMembers = function() return #roster end
  GetGuildRosterInfo = function(i)
    local r = roster[i]
    return r[1], "", 2, 60, "", "", "", "", true, 0, "", 0, 0, false, false, 0, r[2]
  end
  UnitName = function(u) if u == "player" then return "Cora" end return savedName(u) end
  local function login(guid)
    UnitGUID = function(u) if u == "player" then return guid end return savedGUID(u) end
    sp.nameLookedAt = nil
    fire("PLAYER_ENTERING_WORLD", false, false)
  end
  -- the main: a 9 streak this month
  login("Player-1-MAIN")
  for i = 1, 9 do sp.noteMyKill(i) end
  assert(sp.myFullName() == "Cora Nado", "main's full name: " .. tostring(sp.myFullName()))
  sp.top(10)
  -- the alt: a 2 streak; the main stays on the board, under its own name
  login("Player-1-ALT")
  sp.noteMyKill(1); sp.noteMyKill(2)
  assert(sp.myFullName() == "Cora Smith", "alt's full name: " .. tostring(sp.myFullName()))
  local rows = {}
  for _, e in ipairs(sp.top(10)) do rows[e.name] = e.best end
  assert(rows["Cora Nado"] == 9, "the main is missing from the alt's board")
  assert(rows["Cora Smith"] == 2, "the alt's own row is missing")
  -- a guildmate's board with the main on it isn't taken as "us" on the alt
  assert(not sp.isMeOnBoard("Cora Nado") and sp.isMeOnBoard("Cora Smith"))
  -- back to the main: its numbers weren't touched by the alt's
  login("Player-1-MAIN")
  assert((sp.myMonth().monthBest or 0) == 9, "the main's month changed")
  UnitGUID, UnitName = savedGUID, savedName
  GetNumGuildMembers, GetGuildRosterInfo = nil, nil
  login("Player-1-0001")
end)
step("records: bests per character, a NEW RECORD callout once, the page shows them", function()
  local sp, R = ns.core.special, ns.records
  ns.core.db().global.records = {}
  local P = ns.core.db().profile
  P.doscreen = true
  local said = {}
  local oldShow = ns.core.showText
  ns.core.showText = function(t) said[#said + 1] = t end
  -- a first streak of 4 sets the best quietly
  for i = 1, 4 do sp.feat("kill", { victim = "Orcbro", streak = i }) end
  assert(R.mine().streak.v == 4 and #said == 0, "the first best shouldn't be announced")
  -- a new streak of 6: one callout, at 5
  for i = 1, 6 do sp.feat("kill", { victim = i % 2 == 0 and "Orcbro" or "Grim", streak = i, multi = i == 6 and 2 or 0 }) end
  local n = 0
  for _, t in ipairs(said) do if t:find("NEW RECORD: best kill streak") then n = n + 1 end end
  assert(n == 1, "expected one streak callout, got " .. n .. ": " .. table.concat(said, " | "))
  sp.feat("kill", { victim = "Tauren", streak = 7, bigGame = 60, myLevel = 52, grudge = "nemesis" })
  sp.feat("kudosGot", { count = 8, deed = "Rampage" })
  sp.feat("death", { streak = 2, killer = "Grim" })
  ns.core.showText = oldShow
  local r = R.mine()
  assert(r.streak.v == 7 and r.multi.v == 2 and r.bigGame.v == 60 and r.bigGame.mine == 52, "bests not kept")
  assert(r.nemeses.v == 1 and r.grudges.v == 1 and r.kudosOne.v == 8 and r.deathStreak.v == 2, "counts not kept")
  assert(R.top(r.victims) == "Orcbro" and R.top(r.killers) == "Grim", "rivals wrong")
  -- the page: tiles and rows, the fresh one gold
  clearShown()
  ns.ui.open("records")
  local shown = {}
  for _, fs in ipairs(FONTSTRINGS) do if fs.__text then shown[fs.__text] = true end end
  for _, want in ipairs({ "Best kill streak", "7", "TRIPLE", "NEW RECORD", "Most killed", "Orcbro", "+8", "at level 52", "Grim" }) do
    assert(shown[want], "Records page lacks " .. want)
  end
  assert(next(R.mine().fresh) == nil, "opening the page should clear the gold")
end)
step("challenges: picked by the date, done with a callout, jingle and card, friends see a blue line", function()
  local sp, C = ns.core.special, ns.challenges
  local P = ns.core.db().profile
  P.doscreen, P.dosound = true, true
  P.sync.shareguild = true
  P.challenges.enabled, P.challenges.share = true, true
  ns.core.db().global.snoozeUntil = 0
  ns.core.db().global.challenges = {}
  local st = C.state()
  assert(#st.daily == 3 and #st.weekly == 3, "expected three of each")
  -- the same picks for anyone else today (the same features on)
  local again = {}
  ns.core.db().global.challenges = {}
  for i, e in ipairs(C.state().daily) do again[i] = e.id end
  for i, e in ipairs(st.daily) do assert(again[i] == e.id, "picks differ for the same day") end
  -- a known one: five killing blows
  st = C.state()
  st.daily = { { id = "d_kills5", p = 0 }, { id = "d_streak3", p = 0 }, { id = "d_flag", p = 0 } }
  local said, jingles, sent = {}, 0, {}
  local oldShow, oldPlay, oldSend = ns.core.showText, PlaySoundFile, C_ChatInfo.SendAddonMessage
  ns.core.showText = function(t, kind) said[#said + 1] = t .. "|" .. tostring(kind) end
  PlaySoundFile = function(f) if f == C.SOUND then jingles = jingles + 1 end return true end
  C_ChatInfo.SendAddonMessage = function(_, m, channel) sent[#sent + 1] = channel .. ":" .. m return 0 end
  for i = 1, 5 do sp.feat("kill", { victim = "Orc", streak = i }) end
  runTimers()
  ns.core.showText, PlaySoundFile = oldShow, oldPlay
  C_ChatInfo.SendAddonMessage = oldSend
  assert(st.daily[1].done and st.daily[2].done and not st.daily[3].done, "progress wrong")
  local done = 0
  for _, t in ipairs(said) do if t == "CHALLENGE COMPLETE!|done" then done = done + 1 end end
  assert(done == 2 and jingles == 2, "callouts " .. done .. ", jingles " .. jingles)
  local told = false
  for _, m in ipairs(sent) do if m:find("^GUILD:C	[^	]+	d_streak3	") or m:find("^GUILD:C	[^	]+	d_kills5	") then told = true end end
  assert(told, "the guild wasn't told: " .. table.concat(sent, " / "))
  -- a guildmate's: a small blue line; an unknown id shows nothing
  said = {}
  ns.core.showText = function(t, kind) said[#said + 1] = t .. "|" .. tostring(kind) end
  P.sync.guild.text, P.sync.guild.sound = true, true
  local friendSound = 0
  PlaySoundFile = function(f) if f == C.FRIEND_SOUND then friendSound = friendSound + 1 end return true end
  fire("CHAT_MSG_ADDON", "SpicyKS", table.concat({ "C", "2.0.0", "d_flag", "Player-1-0444" }, "\t"), "GUILD", "Bob Stone-Realm")
  fire("CHAT_MSG_ADDON", "SpicyKS", table.concat({ "C", "2.0.0", "|cffnope", "Player-1-0444" }, "\t"), "GUILD", "Bob Stone-Realm")
  -- the same news again by party (a guildmate in our group): shown once
  fire("CHAT_MSG_ADDON", "SpicyKS", table.concat({ "C", "2.0.0", "d_flag", "Player-1-0444" }, "\t"), "PARTY", "Bob Stone-Realm")
  ns.core.showText, PlaySoundFile = oldShow, oldPlay
  assert(#said == 1 and said[1] == "Bob Stone finished a challenge: Capture a flag|note", table.concat(said, " / "))
  assert(friendSound == 1, "the friend's jingle played " .. friendSound .. " times")
  -- the page and its badge
  clearShown()
  ns.ui.open("challenges")
  local shown = {}
  for _, fs in ipairs(FONTSTRINGS) do if fs.__text then shown[fs.__text] = true end end
  assert(shown["Get 5 killing blows"] and shown["5/5"] and shown["0/1"] and shown["2/3"], "Challenges page or badge missing")
end)
step("multikills in a voice of their own: the sound and the line under the callout follow it", function()
  local P = ns.core.db().profile
  local sp = ns.core.special
  local saved = { P.soundpack, P.multivoice }
  P.dosound = true
  ns.core.db().global.snoozeUntil = 0
  local played = {}
  local old = PlaySoundFile
  PlaySoundFile = function(f) played[#played + 1] = tostring(f) return true end
  P.soundpack, P.multivoice = "male", "zealot"
  ns.core.playSound("triplekill.ogg"); ns.core.playSound("rampage.ogg")
  P.soundpack, P.multivoice = "zealot", "pack"
  ns.core.playSound("triplekill.ogg")
  P.soundpack, P.multivoice = "zealot", "male"
  ns.core.playSound("triplekill.ogg")
  PlaySoundFile = old
  local all = table.concat(played, " ")
  assert(played[1]:find("zealot\\triplekill%.ogg$"), "multivoice zealot: " .. all)
  assert(played[2]:find("sounds\\rampage%.ogg$"), "the rank stays in the voice pack: " .. all)
  assert(played[3]:find("zealot\\triplekill%.ogg$"), "\"same as the voice pack\": " .. all)
  assert(played[4]:find("sounds\\triplekill%.ogg$"), "multivoice male under zealot: " .. all)
  -- the line under the callout is the multikill voice's
  P.soundpack, P.multivoice = "male", "zealot"
  P.doscreen, P.fx.fancytext = true, true
  clearShown()
  sp.screenCallout("TRIPLE KILL!", "multi", 2)
  local seen = false
  for _, fs in ipairs(FONTSTRINGS) do if fs.__text == "NOW IS THE TIME TO STRIKE!" then seen = true end end
  assert(seen and sp.multiPack() == "zealot", "the multikill voice's line didn't show")
  -- Retribution and Pancake in a voice of their own
  played = {}
  PlaySoundFile = function(f) played[#played + 1] = tostring(f) return true end
  P.soundpack, P.retributionvoice, P.pancakevoice = "male", "zealot", "trailer"
  ns.core.special.playForced("retribution.ogg"); ns.core.special.playForced("pancake.ogg")
  PlaySoundFile = old
  assert(played[1]:find("zealot\\retribution%.ogg$") and played[2]:find("trailer\\pancake%.ogg$"), table.concat(played, " "))
  P.retributionvoice, P.pancakevoice = "pack", "pack"
  P.soundpack, P.multivoice = saved[1], saved[2]
end)
step("the end of a battleground: the final scoreboard's killing blows aren't announced (no Holy Shit)", function()
  local saved = { GetNumBattlefieldScores, C_PvP.GetScoreInfo, GetBattlefieldWinner, UnitName }
  local kb, winner = 0, nil
  UnitName = function(u) if u == "player" then return "Tester" end return saved[4](u) end
  GetNumBattlefieldScores = function() return 1 end
  C_PvP.GetScoreInfo = function() return { name = "Tester", killingBlows = kb, deaths = 0 } end
  GetBattlefieldWinner = function() return winner end
  local before = ns.core.streak()
  fire("UPDATE_BATTLEFIELD_SCORE")           -- the baseline: 0
  kb = 8; fire("UPDATE_BATTLEFIELD_SCORE")   -- the hidden ones all at once
  assert(ns.core.streak() == before, "a jump of 8 was announced as kills")
  kb = 9; winner = 1; fire("UPDATE_BATTLEFIELD_SCORE")
  assert(ns.core.streak() == before, "a kill after the match ended was announced")
  -- during a match, one new killing blow still counts
  winner = nil; kb = 10; fire("UPDATE_BATTLEFIELD_SCORE")
  assert(ns.core.streak() == before + 1, "a single new killing blow should count")
  GetNumBattlefieldScores, C_PvP.GetScoreInfo, GetBattlefieldWinner, UnitName = unpack(saved)
end)
step("the match summary names the battleground, not the zone we queued from", function()
  local sp = ns.core.special
  local saved = { IsInInstance, GetInstanceInfo, GetRealZoneText }
  sp.match = nil
  IsInInstance = function() return true, "pvp" end
  GetRealZoneText = function() return "Thunder Bluff" end
  -- zoning in: the instance isn't named yet, then it is
  GetInstanceInfo = function() return "Thunder Bluff", "none" end
  fire("ZONE_CHANGED_NEW_AREA")
  GetInstanceInfo = function() return "Warsong Gulch", "pvp" end
  fire("ZONE_CHANGED_NEW_AREA")
  assert(sp.match and sp.match.zone == "Warsong Gulch", "match named " .. tostring(sp.match and sp.match.zone))
  IsInInstance = function() return false, "none" end
  fire("ZONE_CHANGED_NEW_AREA")
  IsInInstance, GetInstanceInfo, GetRealZoneText = unpack(saved)
end)
step("KOS list: nothing in battlegrounds (no tally, no offer, no nemesis, no alerts)", function()
  local K = ns.kos
  local saved = IsInInstance
  IsInInstance = function() return true, "pvp" end
  fire("ZONE_CHANGED_NEW_AREA")
  assert(ns.core.inPvP(), "not in a battleground")
  for _ = 1, 5 do K.onDeath("Basher", "Player-1-0555", 60) end
  assert(not K.entry("Player-1-0555"), "a battleground killer became a nemesis")
  assert(K.onKill("Basher", "Player-1-0555") == nil, "a battleground kill counted for the KOS list")
  IsInInstance = saved
  fire("ZONE_CHANGED_NEW_AREA")
end)
step("comeback: Meat's back on the menu with surprises on (one in three for packs with their own line)", function()
  local sp, P, c = ns.core.special, ns.core.db().profile, ns.core.db().char
  local saved = { P.soundpack, P.dosurprises, P.docomeback, math.random, PlaySoundFile, GetTime }
  P.docomeback = true
  local clock = 100000
  GetTime = function() return clock end
  local function comeback(roll, pack, surprises)
    P.soundpack, P.dosurprises = pack, surprises
    math.random = function(a) if a then return a end return roll end
    clock = clock + 600 -- (no multikill)
    c.carry = { streak = 0, deaths = 3, at = time() }
    sp.restoreStreak()
    local played = {}
    PlaySoundFile = function(f) played[#played + 1] = tostring(f) return true end
    ns.core.registerKill("Comeback-Victim-" .. pack .. roll)
    PlaySoundFile = saved[5]
    local text = table.concat(played, " ")
    return text:find(tostring(sp.MEAT), 1, true) ~= nil, text:find("comeback%.ogg") ~= nil, P.log[1] or ""
  end
  local meat, own, line = comeback(0, "zealot", true)
  assert(meat and not own and line:find("MEAT'S BACK"), "a lucky roll: no meat " .. line)
  meat, own, line = comeback(0.9, "zealot", true)
  assert(not meat and own and line:find("COMEBACK!"), "zealot's own line expected " .. line)
  meat, own, line = comeback(0, "zealot", false)
  assert(not meat and own, "surprises off still played the meat")
  meat, own, line = comeback(0.9, "male", true)
  assert(meat and not own and line:find("MEAT'S BACK"), "male (no line of its own): always the meat " .. line)
  meat, own, line = comeback(0.9, "male", false)
  assert(not meat and not own and line:find("COMEBACK!"), "male, surprises off: the headshot line expected " .. line)
  assert(math.abs(sp.MEAT_CHANCE - 1 / 3) < 0.001)
  P.soundpack, P.dosurprises, P.docomeback, math.random, GetTime = saved[1], saved[2], saved[3], saved[4], saved[6]
end)
step("surprises: a switch for the bonus sounds, and no candle in battlegrounds", function()
  local sp, P = ns.core.special, ns.core.db().profile
  local saved = { P.soundpack, P.dosurprises, math.random, IsInInstance }
  P.soundpack = "male"
  P.dosurprises = true
  assert(sp.secretFor(10), "secrets should be on by default")
  P.dosurprises = false
  assert(not sp.secretFor(10) and not sp.secretFor(20), "Surprises off should stop the secret streak sounds")
  P.dosurprises = true
  -- a Retribution in a battleground, with the dice always rolling the candle: still the normal line
  math.random = function(a, b) if a then return a end return 0 end
  IsInInstance = function() return true, "pvp" end
  fire("ZONE_CHANGED_NEW_AREA")
  local played = {}
  local old = PlaySoundFile
  PlaySoundFile = function(f) played[#played + 1] = tostring(f) return true end
  sp.rememberKiller("Grim")
  ns.core.registerKill("Grim")
  PlaySoundFile = old
  local candle = false
  for _, f in ipairs(played) do if f == tostring(sp.CANDLE) then candle = true end end
  assert(not candle, "the candle played in a battleground: " .. table.concat(played, " "))
  local retri = false
  for _, f in ipairs(played) do if f:find("retribution%.ogg$") then retri = true end end
  assert(retri, "no Retribution line: " .. table.concat(played, " "))
  assert(sp.CANDLE_CHANCE == 0.15)
  -- Classic (the mode, or the Callouts choice) means no surprises; Modern and All the spice bring them back
  ns.ui.setMode("classic")
  assert(not P.dosurprises, "Classic mode left Surprises on")
  ns.ui.setMode("modern")
  assert(P.dosurprises, "Modern should bring Surprises back")
  ns.ui.bundles.callouts.set("classic")
  assert(not P.dosurprises, "the Classic callouts left Surprises on")
  ns.ui.bundles.callouts.set("all")
  assert(P.dosurprises, "All the spice should switch Surprises on")
  P.soundpack, P.dosurprises, math.random, IsInInstance = saved[1], saved[2], saved[3], saved[4]
  fire("ZONE_CHANGED_NEW_AREA")
end)
step("party and guild sync: the classes travel with a kill, and colour both names", function()
  local sp = ns.core.special
  local P = ns.core.db().profile
  RAID_CLASS_COLORS = RAID_CLASS_COLORS or {}
  RAID_CLASS_COLORS.SHAMAN = { colorStr = "ff0070dd" }
  RAID_CLASS_COLORS.WARRIOR = { colorStr = "ffc69b6d" }
  -- what we send: our class, then the victim's
  local saved = { UnitClass, GetPlayerInfoByGUID }
  UnitClass = function() return "Shaman", "SHAMAN" end
  GetPlayerInfoByGUID = function() return "Warrior", "WARRIOR" end
  assert(sp.classField("Player-1-0999") == "SHAMAN:WARRIOR", sp.classField("Player-1-0999"))
  UnitClass, GetPlayerInfoByGUID = saved[1], saved[2]
  -- a guildmate's kill with classes: both names coloured, in chat and on screen
  P.sync.guild.feed, P.sync.guild.text = true, true
  local said = {}
  local oldPrint = print
  print = function(...) said[#said + 1] = table.concat({ ... }, " ") end
  clearShown()
  fire("CHAT_MSG_ADDON", "SpicyKS", table.concat({ "K", "2.1.0", "Grim", "3", "0", "0", "60", "60", "-", "SHAMAN:WARRIOR",
    "Player-1-0333" }, "\t"), "GUILD", "Bob Stone-Realm")
  print = oldPrint
  local line = table.concat(said, " / ")
  assert(line:find("|cff0070ddBob Stone", 1, true) and line:find("|cffc69b6dGrim|r", 1, true), "chat not coloured: " .. line)
  -- an unknown class (or none: an older version) leaves the name as it was
  local a, b = sp.classesIn("K", { "K", "1", "x", "1", "0", "0", "1", "1", "-", "HACKER:|cff", "Player-1" })
  assert(a == nil and b == nil, "unknown classes should be ignored")
  a, b = sp.classesIn("K", { "K", "1", "x", "1", "0", "0", "1", "1", "-", "Player-1" })
  assert(a == nil and b == nil, "an older message has no classes")
end)
step("session-only sharing from the minimap menu: just me, party only, guild only, and back", function()
  local sp, P = ns.core.special, ns.core.db().profile
  P.sync.shareparty, P.sync.shareguild = true, true
  P.sync.guild.feed, P.sync.party.feed = true, true
  local saved = { IsInGroup, C_ChatInfo.SendAddonMessage, print }
  IsInGroup = function() return true end
  local sent, said = {}, {}
  C_ChatInfo.SendAddonMessage = function(_, m, channel) sent[#sent + 1] = channel return 0 end
  print = function(...) said[#said + 1] = table.concat({ ... }, " ") end
  local n = 0
  local function guildKill()
    n = n + 1
    fire("CHAT_MSG_ADDON", "SpicyKS", table.concat({ "K", "2.2.0", "Foe" .. n, "1", "0", "0", "60", "60", "-", ":", "Player-1-0" .. (500 + n) }, "\t"),
      "GUILD", "Gil Mate-Realm")
  end
  sp.sessionScope = "party"
  said = {}; guildKill()
  assert(#said == 0, "Party only showed a guild kill: " .. table.concat(said, " / "))
  sent = {}; sp.sendChallenge("d_flag"); runTimers()
  local guildSent = false
  for _, ch in ipairs(sent) do if ch == "GUILD" then guildSent = true end end
  assert(not guildSent and #sent > 0, "Party only should send to the party alone: " .. table.concat(sent, ","))
  sp.sessionScope = "self"
  sent = {}; sp.sendChallenge("d_flag"); runTimers()
  assert(#sent == 0, "Just me sent something")
  sp.sessionScope = nil
  said = {}; guildKill()
  assert(#said > 0, "back to normal: the guild kill should show")
  IsInGroup, C_ChatInfo.SendAddonMessage, print = saved[1], saved[2], saved[3]
end)
step("snooze quiets everything but chat: text, effects, popups, friends' kills", function()
  local sp, g = ns.core.special, ns.core.db().global
  local kudos = ns.kudos
  g.snoozeUntil = time() + 600
  assert(sp.quietScreen(), "snoozed should quiet the screen")
  kudos.clear()
  local row = kudos.offer({ kind = "K", who = "Bob", other = "Alice", rank = 2, multi = 0, streak = 3 })
  assert(row and row.snoozed and #kudos.rows == 0, "a Kudos card showed while snoozed")
  -- a preview the player asked for still shows
  kudos.preview()
  assert(#kudos.rows > 0, "Show in game should still work while snoozed")
  kudos.clear()
  g.snoozeUntil = 0
  assert(not sp.quietScreen())
end)
step("in dungeons and raids, allies' kills are just a chat line unless switched on (the Instances card)", function()
  local P = ns.core.db().profile
  local kudos = ns.kudos
  local saved = { IsInInstance, print }
  IsInInstance = function() return true, "party" end
  P.sync.shareguild, P.sync.guild.feed, P.sync.guild.text, P.kudos.give = true, true, true, true
  P.sync.dungeonfeed = false
  ns.core.special.sessionScope = nil
  ns.core.db().global.snoozeUntil = 0
  local said = {}
  print = function(...) said[#said + 1] = table.concat({ ... }, " ") end
  local function guildKill(victim)
    fire("CHAT_MSG_ADDON", "SpicyKS", table.concat({ "K", "2.2.0", victim, "3", "0", "2", "60", "60", "-", ":", "Player-1-0777" }, "\t"),
      "GUILD", "Gil Mate-Realm")
  end
  kudos.clear()
  guildKill("DungeonFoe")
  assert(#kudos.rows == 0, "a Kudos card in a dungeon with the switch off")
  assert(table.concat(said, " "):find("DungeonFoe", 1, true), "the chat line should still come")
  P.sync.dungeonfeed = true
  guildKill("SecondFoe")
  assert(#kudos.rows > 0, "switched on, the Kudos card should show")
  kudos.clear()
  -- raids have their own switch
  P.sync.dungeonfeed, P.sync.raidfeed = true, false
  kudos.clear()
  IsInInstance = function() return true, "raid" end
  guildKill("RaidFoe")
  assert(#kudos.rows == 0, "a Kudos card in a raid with Raids off")
  P.sync.raidfeed = true
  guildKill("RaidFoe2")
  assert(#kudos.rows > 0, "Raids on: the Kudos card should show")
  kudos.clear()
  P.sync.raidfeed = false
  -- the Instances card: Battlegrounds locked, Dungeons and Raids to switch
  clearShown()
  ns.ui.open("friends")
  local shown = {}
  for _, fs in ipairs(FONTSTRINGS) do if fs.__text then shown[fs.__text] = true end end
  assert(shown["Instances"] and shown["Battlegrounds"] and shown["Dungeons"] and shown["Raids"], "no Instances card")
  P.sync.dungeonfeed = false
  IsInInstance, print = saved[1], saved[2]
end)
step("WoW's Settings > AddOns: every page of the window as its own entry", function()
  local cats, byId, open = {}, {}, nil
  local function cat(frame, name, parent)
    local c = { frame = frame, name = name, parent = parent, id = #cats + 1 }
    function c:GetID() return self.id end
    cats[#cats + 1], byId[c.id] = c, c
    return c
  end
  local added
  Settings = {
    RegisterCanvasLayoutCategory = function(frame, name) return cat(frame, name) end,
    RegisterCanvasLayoutSubcategory = function(parent, frame, name) return cat(frame, name, parent) end,
    RegisterAddOnCategory = function(c) added = c end,
    OpenToCategory = function(id)
      if open then open:Hide() end
      open = byId[id].frame
      open:Show()
    end,
  }
  assert(ns.ui.registerSettings(), "not registered")
  assert(added == cats[1] and cats[1].name == "Spicy Kill Streaks", "no main entry")
  -- (in game a new frame starts shown, and Show() on a shown frame fires no OnShow: an entry
  -- made shown stays blank on its first visit)
  for _, c in ipairs(cats) do assert(c.frame.__hid, "entry " .. c.name .. " isn't created hidden (blank on first click)") end
  -- the entries follow the window's menu, Patch notes last
  local names = {}
  for i = 2, #cats do names[#names + 1] = cats[i].name; assert(cats[i].parent == cats[1]) end
  assert(names[1] == "Voice" and names[#names] == "Patch notes", table.concat(names, ", "))
  for _, want in ipairs({ "Sharing", "KOS list", "At War", "Challenges", "Records", "Sound board", "About" }) do
    assert(table.concat(names, ","):find(want, 1, true), "no entry for " .. want)
  end
  -- every entry opens its page, with no error
  local pages = ns.ui.settingsPages()
  for i, c in ipairs(cats) do
    Settings.OpenToCategory(c.id)
    runTimers()
    local want = i == 1 and (ns.ui.mode() == "classic" and "classic" or "home") or pages[i - 1].id
    assert(not c.frame.err, c.name .. ": " .. tostring(c.frame.err and c.frame.err.__text))
    assert(ns.ui.current == want and ns.ui.pageFrame(want), c.name .. " showed " .. tostring(ns.ui.current))
    assert(ns.ui.visible(), c.name .. " not visible")
  end
  -- a link to another page (Home's What's new) opens that entry
  Settings.OpenToCategory(cats[1].id); runTimers()
  ns.ui.show("news")
  runTimers()
  assert(open == cats[#cats].frame and ns.ui.current == "news", "the link didn't open Patch notes' entry")
  -- a setting changed here rebuilds the page here
  ns.ui.show("news", true, true)
  assert(open == cats[#cats].frame and ns.ui.current == "news")
  -- search finds a setting on another page and opens its entry
  local hit = ns.ui.search("kudos")[1]
  assert(hit, "no search result")
  ns.ui.jumpTo(hit)
  runTimers(); runTimers()
  assert(ns.ui.current == hit.page, "search went to " .. tostring(ns.ui.current))
  -- /sks: the window takes over
  if open then open:Hide() end
  ns.ui.open("kos")
  assert(ns.ui.current == "kos" and ns.ui.pageFrame("kos"), "the window didn't take over")
  -- the Classic WoW theme: /sks opens WoW's Options (the window closes); in combat, the window
  local P = ns.core.db().profile
  P.theme = "classic"
  if open then open:Hide() end
  open = nil
  SlashCmdList.SPICYKILLSTREAKS("")
  assert(open == cats[1].frame, "/sks with Classic WoW didn't open WoW's Options")
  assert(not rawget(_G, "SpicyKillStreaksWindow").__shown, "the window should close")
  open:Hide()
  open = nil
  local oldCombat = InCombatLockdown
  InCombatLockdown = function() return true end
  SlashCmdList.SPICYKILLSTREAKS("")
  InCombatLockdown = oldCombat
  assert(open == nil and rawget(_G, "SpicyKillStreaksWindow").__shown, "in combat, /sks should open the window")
  P.theme = "spicy"
  -- picking a theme shows at once: Classic WoW moves the window's page to WoW's Options, Spicy back
  ns.ui.open("kos")
  ns.ui.setTheme("classic")
  runTimers()
  assert(open and open ~= cats[1].frame, "Classic WoW didn't move the KOS page to WoW's Options")
  assert(not rawget(_G, "SpicyKillStreaksWindow").__shown, "the window should close for Classic WoW")
  ns.ui.setTheme("spicy")
  runTimers()
  assert(rawget(_G, "SpicyKillStreaksWindow").__shown and ns.ui.current == "kos", "Spicy didn't bring the window back on the KOS page")
  -- Run the setup again from Home in WoW's Options, with the window never opened this session
  ns.ui.reset()
  Settings.OpenToCategory(cats[1].id); runTimers()
  local run
  for i = #FONTSTRINGS, 1, -1 do
    local fs = FONTSTRINGS[i]
    if fs.__text == "Run the setup again" and fs.__parent and fs.__parent.__scripts.OnClick then run = fs.__parent break end
  end
  assert(run, "no Run the setup again on Home in WoW's Options")
  local setupFrame = rawget(_G, "SpicyKillStreaksSetup")
  if setupFrame then setupFrame:Hide() end
  run.__scripts.OnClick(run)
  assert(rawget(_G, "SpicyKillStreaksSetup").__shown, "Run the setup again didn't open the setup from WoW's Options")
  rawget(_G, "SpicyKillStreaksSetup"):Hide()
  P.theme = "spicy"
  Settings = nil
end)
step("Classic WoW theme: Kudos and help cards in WoW's tooltip look", function()
  local P = ns.core.db().profile
  local kudos, aid = ns.kudos, ns.aid
  P.theme = "classic"
  P.kudos.give = true
  kudos.clear()
  local row = kudos.offer({ kind = "K", sender = "Bob", channel = "GUILD", who = "Bob", other = "Foe", rank = 0,
    multi = 0, streak = 1, guid = "Player-1-0042", class = "ROGUE" })
  assert(row.classic and #row.buttons == 10, "no classic offer card")
  assert(row.label.__text:find("Bob") and row.label.__text:find("|cffffd100%- "), "title: " .. row.label.__text)
  assert(row.sub and row.sub.__text == "React? (20 sec)", "no React? line")
  assert(row.height > 100 and row.bar.__shown, "slots and the timer bar")
  row.buttons[1].__scripts.OnClick(row.buttons[1])
  assert(not row.sub.__shown and row.label.__text:find("Sent"), "sent: " .. row.label.__text)
  -- Spicy's colours become WoW's
  assert(not row.label.__text:find("9a8f86"), "Spicy grey left in: " .. row.label.__text)
  kudos.showGot("Alice", "LOL!", "Godlike", 3, nil, true)
  local got = kudos.rows[#kudos.rows]
  assert(got.classic and got.label.__text:find("your Godlike") and got.label.__text:find("x3"), got.label.__text)
  assert(not got.badge.__shown, "no +n badge in this look")
  local help = aid.offer({ killer = "Orcbro", level = 62, class = "WARRIOR", preview = true })
  assert(help.classic and help.button and help.button.__ftemplate == "UIPanelButtonTemplate", "no Blizzard Need help! button")
  assert(help.height == 94, "room for the timer bar: " .. tostring(help.height))
  kudos.clear()
  P.theme = "spicy"
  -- and Spicy again
  local spicy = kudos.offer({ kind = "K", sender = "Bob", channel = "GUILD", who = "Bob", other = "Foe", rank = 0,
    multi = 0, streak = 1, guid = "Player-1-0042" })
  assert(not spicy.classic and spicy.label.__text:find("ff8a4a"), "Spicy card: " .. spicy.label.__text)
  kudos.clear()
end)
step("debug window: scoreboard killing blows in the header (hidden ones shown as they are), and a marker button", function()
  local dl, sp = ns.core.debugLog, ns.core.special
  local savedKB, savedInstance = sp.ourScoreKB, IsInInstance
  dl.setEnabled(true)
  local w = dl.window
  assert(w.kbValue and w.kbValue.__text == "-", "outside a battleground: " .. tostring(w.kbValue and w.kbValue.__text))
  IsInInstance = function() return true, "pvp" end
  fire("PLAYER_ENTERING_WORLD", false, false)
  runTimers()
  local SECRET = setmetatable({}, { __tostring = function() return "<hidden 3>" end })
  sp.ourScoreKB = function() return SECRET end
  sp.hiddenCount = 2
  dl.updateKB()
  assert(w.kbValue.__text == SECRET, "the hidden number goes to the text as it is")
  assert(w.kbCounted.__text == "addon counted: 2", tostring(w.kbCounted.__text))
  local marker
  for _, fs in ipairs(FONTSTRINGS) do
    if fs.__text == "Add marker" and fs.__parent and fs.__parent.__scripts.OnClick then marker = fs.__parent end
  end
  assert(marker, "no Add marker button")
  marker.__scripts.OnClick(marker)
  marker.__scripts.OnClick(marker)
  local text = dl.text()
  assert(text:find("MARKER 1 ", 1, true) and text:find("MARKER 2 ", 1, true) and text:find("addon counted 2 hidden kills", 1, true), "markers: " .. text:sub(-300))
  sp.ourScoreKB, IsInInstance = savedKB, savedInstance
  fire("PLAYER_ENTERING_WORLD", false, false)
  runTimers()
  dl.setEnabled(false)
end)
step("Assist: a live preview on hover, and Play plays one, climbing a level with each click", function()
  local P = ns.core.db().profile
  P.doscreen, P.assistset = true, "blaster"
  clearShown()
  ns.preview.sample({ text = "ASSIST!", kind = "assist", color = { 0.55, 0.8, 1 }, small = "Mage died to a teammate" })
  local seen = false
  for _, f in ipairs(FONTSTRINGS) do if f.__text == "ASSIST!" then seen = true end end
  assert(seen, "no ASSIST! in the live preview")
  local sp = ns.core.special
  local clock = 5000
  local savedTime, savedPSF = GetTime, PlaySoundFile
  GetTime = function() return clock end
  local played = {}
  PlaySoundFile = function(f) played[#played + 1] = tostring(f) return true end
  local function shown(t) for _, f in ipairs(FONTSTRINGS) do if f.__text == t then return true end end return false end
  sp.assistPlay = nil
  clearShown()
  sp.assistPreview(); runTimers()
  assert(shown("ASSIST!") and #played == 1 and played[1]:find("blaster\\1%.ogg$"), "Play didn't play one assist: " .. table.concat(played, " "))
  -- clicked again while it still shows: a level up, a harder punch
  clock = clock + 1
  clearShown()
  sp.assistPreview(); runTimers()
  assert(shown("ASSIST x2!") and played[2]:find("blaster\\2%.ogg$"), "a second click didn't climb")
  assert(sp.assistPlay.stack == 2, "a click while the last still shows didn't punch harder")
  -- later, but within the window: still climbing, normal punch
  clock = clock + 10
  sp.assistPreview(); runTimers()
  assert(played[3]:find("blaster\\3%.ogg$") and sp.assistPlay.stack == 1, "the third click: " .. tostring(played[3]))
  -- after the window: back to level 1
  clock = clock + 40
  sp.assistPreview(); runTimers()
  assert(played[4]:find("blaster\\1%.ogg$"), "after a pause Play didn't start again at 1")
  GetTime, PlaySoundFile = savedTime, savedPSF
  P.assistset = "stars"
end)
step("stinger sets: every level's file ships, custom plays from sounds\\custom, and they respect the sound settings", function()
  local st = ns.stingers
  for _, set in ipairs(st.SETS) do
    if set.key ~= "custom" then
      for level = 1, st.LEVELS do
        local f = io.open(root .. "/Media/Stingers/" .. set.key .. "/" .. level .. ".ogg", "rb")
        assert(f, "missing Media/Stingers/" .. set.key .. "/" .. level .. ".ogg")
        f:close()
      end
    end
  end
  local P = ns.core.db().profile
  local played = {}
  local savedPSF = PlaySoundFile
  PlaySoundFile = function(f) played[#played + 1] = tostring(f) return not tostring(f):find("%.ogg$") or not tostring(f):find("custom") end
  assert(st.play("custom", 9, true), "custom: the .mp3 wasn't tried after the .ogg")
  assert(played[1]:find("sounds\\custom\\stingers\\5%.ogg$") and played[2]:find("5%.mp3$"), table.concat(played, " "))
  played = {}
  P.dosound = false
  assert(not st.play("stars", 1), "a stinger played with sounds off")
  assert(st.play("stars", 1, true), "a forced stinger (preview) didn't play with sounds off")
  P.dosound = true
  assert(not st.play("none", 1, true) and not st.play("nope", 1, true), "None or an unknown set played")
  PlaySoundFile = savedPSF
end)
step("kudos: the stacking sound plays a stinger level per kudos, or the loot toasts", function()
  local K = ns.core.db().profile.kudos
  local played = {}
  local savedPSF = PlaySoundFile
  PlaySoundFile = function(f) played[#played + 1] = tostring(f) return true end
  K.sound, K.stinger = true, "inferno"
  ns.kudos.playKudosSound({ kind = "K" }, 3, true)
  local hit = false
  for _, f in ipairs(played) do if f:find("Stingers\\inferno\\3%.ogg$") then hit = true end end
  assert(hit, "kudos 3 didn't play Inferno level 3: " .. table.concat(played, " "))
  played = {}
  K.stinger = "toasts"
  ns.kudos.playKudosSound({ kind = "K" }, 3, true)
  hit = false
  for _, f in ipairs(played) do if f == tostring(ns.kudos.STACK_SOUNDS[3]) then hit = true end
    assert(not f:find("Stingers", 1, true), "a stinger with Loot toasts picked") end
  assert(hit, "kudos 3 didn't play the loot toast: " .. table.concat(played, " "))
  PlaySoundFile = savedPSF
end)
step("match end: killing blows the addon couldn't see (a pet's) top up kill challenges, quietly", function()
  local sp = ns.core.special
  local savedFeat = sp.feat
  local fed = {}
  sp.feat = function(name, data) fed[#fed + 1] = { name = name, data = data } end
  local now = time()
  -- seen from the start: scoreboard 7, counted 5 -> 2 quiet kills
  sp.topUpKills({ kills = 5, scoreKB = 7, start = now - 600, over = now, gameTime = 610 })
  assert(#fed == 2 and fed[1].name == "kill" and fed[1].data.pvp and fed[1].data.streak == 0, "topped up " .. #fed)
  -- nothing missed, or more counted than the scoreboard: nothing
  fed = {}
  sp.topUpKills({ kills = 7, scoreKB = 7, start = now - 600, over = now, gameTime = 610 })
  sp.topUpKills({ kills = 8, scoreKB = 7, start = now - 600, over = now, gameTime = 610 })
  assert(#fed == 0, "topped up with nothing missed")
  -- joined late (a /reload): the gap isn't all missed kills
  sp.topUpKills({ kills = 0, scoreKB = 7, start = now - 120, over = now, gameTime = 610 })
  assert(#fed == 0, "topped up a match joined late")
  -- the number hidden: nothing
  sp.topUpKills({ kills = 0, scoreKB = setmetatable({}, {}), start = now - 600, over = now, gameTime = 610 })
  assert(#fed == 0, "topped up from a hidden number")
  sp.feat = savedFeat
end)
step("several things at once cascade in: the voiced callout first, with its taunt and the kill line, then the rest", function()
  local special, core = ns.core.special, ns.core
  local savedTime, savedCascade, savedAfter = GetTime, special.CASCADE, C_Timer.After
  local clock = 1000
  GetTime = function() return clock end
  special.CASCADE, special.cascadeAt = 0.3, 0
  runTimers()
  -- record each timer's delay; the 0 one is the burst being collected
  local delays = {}
  C_Timer.After = function(d, fn) delays[#delays + 1] = d; savedAfter(d, fn) end
  local order = {}
  local function onShow(name) return { onShow = function() order[#order + 1] = name end } end
  core.showText("Tester killed Victim!", "kill", 1, onShow("kill"))
  core.showText("TRIPLE KILL!", "multi", 3, { lead = true, onShow = function() order[#order + 1] = "multi" end })
  core.showText("A taunt", "taunt", 3, onShow("taunt"))
  core.showText("NEW RECORD: Test!", "rank", 5, onShow("record"))
  core.showText("CHALLENGE COMPLETE!", "done", nil, onShow("challenge"))
  assert(#order == 0, "collected first, shown together")
  clearShown()
  runTimers() -- the burst: the kill line, the voiced callout and its taunt show now
  assert(table.concat(order, ",") == "kill,multi,taunt", "first: " .. table.concat(order, ","))
  local later = {}
  for _, d in ipairs(delays) do if d > 0 and d < 2 then later[#later + 1] = string.format("%.1f", d) end end
  assert(table.concat(later, ",") == "0.3,0.6", "then 0.3s apart: " .. table.concat(later, ","))
  runTimers()
  assert(table.concat(order, ",") == "kill,multi,taunt,record,challenge", "then the rest in order: " .. table.concat(order, ","))
  local shown = {}
  for _, f in ipairs(FONTSTRINGS) do if f.__text then shown[#shown + 1] = f.__text end end
  shown = table.concat(shown, "|")
  assert(shown:find("TRIPLE KILL!", 1, true) and shown:find("CHALLENGE COMPLETE!", 1, true), "on screen: " .. shown)
  -- a lone line a while later: straight away
  clock = clock + 5
  order, delays = {}, {}
  core.showText("HEADSHOT!", "rank", 1, { lead = true, onShow = function() order[#order + 1] = "headshot" end })
  runTimers()
  assert(order[1] == "headshot", "a lone line waits for nothing")
  for _, d in ipairs(delays) do assert(d == 0 or d >= 2, "a lone line was delayed " .. d) end
  GetTime, special.CASCADE, C_Timer.After = savedTime, savedCascade, savedAfter
end)
step("enemy radar: flagged enemies alert once, quietly; not unflagged, not in battlegrounds; the Nearby list", function()
  local R, P = ns.radar, ns.core.db().profile
  -- the icon a row or the alert shows (kos, war, hostile, peaceful), or nil
  local function badge(f)
    local t = f.badge
    if not t or t.__shown == false or not t.__shown then return nil end
    return tostring(t.__texture or t.__tex or ""):match("Icons\\(%w+)$")
  end
  -- the alert starts just above the Kudos cards (left, above the chat window), unless moved
  do
    local savedChat = rawget(_G, "ChatFrame1")
    ChatFrame1 = CreateFrame("Frame", "ChatFrame1", UIParent)
    ChatFrame1.GetTop = function() return 300 end
    P.radar.ax, P.radar.ay = nil, nil
    R.resetPlaces()
    local pt = R.alertFrame().__points[1]
    assert(pt and pt.point == "BOTTOMLEFT" and pt.rel == ChatFrame1 and pt.relPoint == "TOPLEFT" and pt.y > 160,
      "the radar alert should start above the Kudos cards")
    ChatFrame1 = savedChat
    R.resetPlaces()
  end
  local saved = { UnitExists, UnitIsPlayer, UnitCanAttack, UnitClass, UnitGUID, GetUnitName, UnitLevel, GetGuildInfo,
    rawget(_G, "UnitIsPVP"), IsInInstance, GetTime, PlaySound, rawget(_G, "RAID_CLASS_COLORS"), rawget(_G, "IsResting") }
  local clock = 5000
  GetTime = function() return clock end
  IsInInstance = function() return false, "none" end
  IsResting = function() return false end
  RAID_CLASS_COLORS = { ROGUE = { colorStr = "fffff468" }, WARRIOR = { colorStr = "ffc69b6d" } }
  local units = {} -- unit -> { guid, name, class, flagged }
  UnitExists = function(u) return u == "player" or units[u] ~= nil end
  UnitIsPlayer = function(u) return u == "player" or units[u] ~= nil end
  UnitCanAttack = function(_, u) return units[u] ~= nil end
  UnitClass = function(u) local x = units[u] return x and x.class or "Warrior", x and x.class or "WARRIOR" end
  UnitGUID = function(u) if u == "player" then return "Player-1-0001" end return units[u] and units[u].guid end
  GetUnitName = function(u) return units[u] and units[u].name or "Tester" end
  UnitLevel = function() return 60 end
  GetGuildInfo = function(u) return units[u] and units[u].guild end
  UnitIsPVP = function(u) return units[u] and units[u].flagged or false end
  local sounds = 0
  local savedKits = rawget(_G, "SOUNDKIT")
  SOUNDKIT = { MAP_PING = 3175 }
  PlaySound = function() sounds = sounds + 1 return true end
  local savedFile = PlaySoundFile
  PlaySoundFile = function() sounds = sounds + 1 return true end
  P.radar.enabled, P.radar.alert, P.radar.list, P.radar.sound = true, true, true, true
  P.dosound = true
  R.forget()
  local alert = R.alertFrame()
  alert:Hide()
  units.nameplate1 = { guid = "Player-1-0901", name = "Gorrak-Realm", class = "WARRIOR", guild = "Bad Company", flagged = true }
  fire("NAME_PLATE_UNIT_ADDED", "nameplate1")
  assert(alert.__shown, "no alert for a flagged enemy on a nameplate")
  assert(alert.name.__text == "Gorrak", "the alert's name: " .. tostring(alert.name.__text))
  assert(tostring(alert.sub.__text):find("Bad Company", 1, true), "no guild on the alert: " .. tostring(alert.sub.__text))
  assert(sounds == 1, "the alert played " .. sounds .. " sounds")
  assert(alert.takesMouse == false, "the alert takes the mouse")
  -- the same player again (another nameplate, target): no second alert
  alert:Hide()
  units.target = units.nameplate1
  fire("PLAYER_TARGET_CHANGED")
  assert(not alert.__shown and sounds == 1, "the same player alerted twice")
  units.target = nil
  -- a second player while the first alert is up: "+1 more", no sound
  units.nameplate2 = { guid = "Player-1-0902", name = "Shadowfen", class = "ROGUE", flagged = true }
  R.forget(); R.seen["Player-1-0901"] = nil
  fire("NAME_PLATE_UNIT_ADDED", "nameplate1")
  local before = sounds
  fire("NAME_PLATE_UNIT_ADDED", "nameplate2")
  assert(alert.tag.__text == "+1 more" and sounds == before, "a second enemy at once: " .. tostring(alert.tag.__text))
  -- not flagged: nothing
  alert:Hide()
  units.nameplate3 = { guid = "Player-1-0903", name = "Peaceful", class = "ROGUE", flagged = false }
  fire("NAME_PLATE_UNIT_ADDED", "nameplate3")
  assert(not alert.__shown and not R.seen["Player-1-0903"], "an unflagged enemy was noticed")
  -- the Nearby list: both flagged players, the one still on a nameplate first
  local list = rawget(_G, "SpicyKillStreaksRadarList")
  assert(list and list.__shown, "no Nearby list")
  assert(list.rows[1].__shown and list.rows[2].__shown and not list.rows[3].__shown, "the list doesn't have two rows")
  fire("NAME_PLATE_UNIT_REMOVED", "nameplate1"); units.nameplate1 = nil
  clock = clock + 30
  R.refreshList()
  assert(list.rows[1].entry.name == "Shadowfen", "the player still in sight isn't first: " .. tostring(list.rows[1].name.__text))
  assert(tostring(list.rows[2].info.__text):find("30s", 1, true), "the age: " .. tostring(list.rows[2].info.__text))
  -- our score against them after the name: kills-deaths, from the rivals we keep; nothing without one
  do
    local _, rivals = ns.kos.store()
    local guid = list.rows[1].entry.guid
    local saved = rivals[guid]
    rivals[guid] = { iKilled = 2, killedMe = 5 }
    R.refreshList()
    assert(list.rows[1].name.__text:find("2-5", 1, true), "no score after the name: " .. tostring(list.rows[1].name.__text))
    assert(not list.rows[2].name.__text:find("%d%-%d"), "a score for someone we never fought: " .. tostring(list.rows[2].name.__text))
    rivals[guid] = saved
    R.refreshList()
  end
  -- right-click a row: add to KOS, then Do not kill (which takes them off KOS), then copy the name
  do
    local row = list.rows[1]
    local who = row.entry
    assert(who and who.name == "Shadowfen" and row.__scripts.OnMouseUp, "the row has no player or no right-click")
    local savedChat, savedGuild = ns.core.chat, ns.kos.guildChanged
    ns.core.chat, ns.kos.guildChanged = function() end, function() end
    local function item(m, text)
      for _, b in ipairs(m.items) do if b.__shown ~= false and b.text.__text == text then return b end end
    end
    row.__scripts.OnMouseUp(row, "LeftButton")
    assert(not rawget(_G, "SpicyKillStreaksRadarMenu") or not SpicyKillStreaksRadarMenu.__shown, "a left click opened the menu")
    row.__scripts.OnMouseUp(row, "RightButton")
    local m = rawget(_G, "SpicyKillStreaksRadarMenu")
    assert(m and m.__shown and m.title.__text == "Shadowfen", "no menu on right-click")
    -- it opens on the side with room: left of a list on the right half, right of one on the left half
    do
      local savedCenter, savedW = list.GetCenter, UIParent.GetWidth
      UIParent.GetWidth = function() return 1000 end
      list.GetCenter = function() return 900, 400 end
      row.__scripts.OnMouseUp(row, "RightButton")
      assert(m.side == "left" and m.__points[1].point == "TOPRIGHT", "a list on the right should open its menu to the left")
      list.GetCenter = function() return 100, 400 end
      row.__scripts.OnMouseUp(row, "RightButton")
      assert(m.side == "right" and m.__points[1].point == "TOPLEFT", "a list on the left should open its menu to the right")
      list.GetCenter, UIParent.GetWidth = savedCenter, savedW
    end
    local add = item(m, "Add to KOS")
    assert(add and item(m, "Do not kill") and item(m, "Copy name"), "the menu's choices")
    add.__scripts.OnClick(add)
    assert(not m.__shown and ns.kos.entry(who.guid), "Add to KOS didn't add them")
    assert(badge(list.rows[1]) == "kos" or badge(list.rows[2]) == "kos",
      "the list didn't tag them KOS")
    row.__scripts.OnMouseUp(row, "RightButton")
    assert(item(m, "Remove from KOS"), "the menu should offer to take them off KOS")
    local dnk = item(m, "Do not kill")
    dnk.__scripts.OnClick(dnk)
    assert(ns.kos.dnkFind(who.guid, who.name) and not ns.kos.entry(who.guid), "Do not kill didn't move them off KOS")
    row.__scripts.OnMouseUp(row, "RightButton")
    local undnk = item(m, "Remove from Do not kill")
    assert(undnk, "the menu should offer to take them off Do not kill")
    undnk.__scripts.OnClick(undnk)
    assert(not ns.kos.dnkFind(who.guid, who.name), "Remove from Do not kill")
    row.__scripts.OnMouseUp(row, "RightButton")
    local copy = item(m, "Copy name")
    copy.__scripts.OnClick(copy)
    local box = rawget(_G, "SpicyKillStreaksRadarCopy")
    assert(box and box.__shown and box.edit:GetText() == "Shadowfen", "Copy name didn't show the name to copy")
    box:Hide()
    -- a "Try it" sample stays off the real lists
    local sample = { guid = "Player-0-SAMPLE9", name = "Sample", sample = true }
    for _, it in ipairs(R.menuItems(sample)) do it.run() end
    assert(not ns.kos.entry(sample.guid) and not ns.kos.dnkFind(sample.guid, "Sample"), "a sample player went on a list")
    box:Hide()
    ns.core.chat, ns.kos.guildChanged = savedChat, savedGuild
  end
  -- gone a minute: off the list, which hides when empty
  fire("NAME_PLATE_UNIT_REMOVED", "nameplate2"); units.nameplate2 = nil
  clock = clock + 61
  R.refreshList()
  assert(not list.__shown, "the empty list still shows")
  -- a KOS player: no radar alert (KOS has its own), but listed with a tag
  local savedEntry = ns.kos.entry
  ns.kos.entry = function(g) return g == "Player-1-0904" and { name = "Rival" } or nil end
  alert:Hide()
  units.nameplate4 = { guid = "Player-1-0904", name = "Rival", class = "ROGUE", flagged = true }
  fire("NAME_PLATE_UNIT_ADDED", "nameplate4")
  ns.kos.entry = savedEntry
  assert(not alert.__shown, "a KOS player got the radar alert too")
  assert(badge(list.rows[1]) == "kos", "no KOS icon: " .. tostring(badge(list.rows[1])))
  -- in a battleground: nothing
  R.forget()
  fire("PLAYER_ENTERING_WORLD", false, false)
  IsInInstance = function() return true, "pvp" end
  fire("PLAYER_ENTERING_WORLD", false, false); runTimers()
  alert:Hide()
  fire("NAME_PLATE_UNIT_ADDED", "nameplate4")
  assert(not alert.__shown and not R.seen["Player-1-0904"], "the radar ran in a battleground")
  IsInInstance = function() return false, "none" end
  fire("PLAYER_ENTERING_WORLD", false, false); runTimers()
  -- Simple mode keeps it off (unless switched on there); the theme rebuilds the list in the new look
  local mode = P.mode
  P.mode = "classic"; P.radar.enabled = nil
  assert(not R.on(), "the radar is on in Simple mode")
  P.mode = mode; P.radar.enabled = true
  ns.ui.setTheme("classic")
  R.sampleList()
  assert(rawget(_G, "SpicyKillStreaksRadarList") and R.listFrame().look == "classic", "the list isn't in the Classic WoW look")
  ns.ui.setTheme("spicy")
  assert(R.listFrame().look == "spicy" and R.listFrame().__shown, "the list didn't switch back to Modern")
  R.unlock(true); assert(R.alertFrame().__shown and R.alertFrame().takesMouse, "Move doesn't let the alert be dragged")
  R.unlock(false)
  R.clearSamples(); R.forget()
  -- Hostile and Peaceful: how they've behaved around us
  do
    local g = ns.core.db().global
    local savedMood, savedIsUnit, savedLock = g.radarMood, rawget(_G, "UnitIsUnit"), InCombatLockdown
    g.radarMood = {}
    local targets = {} -- unit -> what it targets
    UnitIsUnit = function(a, b)
      local base = a:match("^(.-)target$")
      return base and targets[base] == b or a == b
    end
    local foe = { guid = "Player-1-0950", name = "Brute", class = "WARRIOR", flagged = true }
    units.nameplate5 = foe
    fire("NAME_PLATE_UNIT_ADDED", "nameplate5")
    -- a fight starts while they target us and we don't target them: engaged once, however often we look
    targets.nameplate5 = "player"
    fire("PLAYER_REGEN_DISABLED"); runTimers(); R.checkEngaged()
    assert(R.moodOf(foe.guid).e == 1, "engaged once per fight: " .. tostring(R.moodOf(foe.guid).e))
    assert(R.mood(R.seen[foe.guid]) == nil, "hostile after one fight")
    -- a fight we started (we target them): not counted
    units.target = foe
    fire("PLAYER_REGEN_DISABLED"); runTimers()
    assert(R.moodOf(foe.guid).e == 1, "a fight we started counted against them")
    units.target = nil
    -- mid-fight they turn on us: counted
    InCombatLockdown = function() return true end
    fire("PLAYER_REGEN_DISABLED"); targets.nameplate5 = nil; runTimers()
    targets.nameplate5 = "player"
    fire("UNIT_TARGET", "nameplate5")
    InCombatLockdown = savedLock
    assert(R.moodOf(foe.guid).e == 2 and R.mood(R.seen[foe.guid]) == "hostile", "turning on us mid-fight didn't make them hostile")
    P.radar.list = true
    R.refreshList()
    local list = R.listFrame()
    local found
    for _, row in ipairs(list.rows) do if row.entry and row.entry.guid == foe.guid then found = row end end
    assert(found and badge(found) == "hostile", "no Hostile icon on the list: " .. tostring(found and badge(found)))
    found.__scripts.OnEnter(found)
    assert(R.moodLine(R.seen[foe.guid]) == "Engaged you 2x", "the tooltip line: " .. tostring(R.moodLine(R.seen[foe.guid])))
    -- the alert says so too
    R.seen[foe.guid].alerted = nil
    alert:Hide()
    R.showAlert(R.seen[foe.guid], true)
    assert(badge(alert) == "hostile", "no Hostile icon on the alert: " .. tostring(badge(alert)))
    -- switched off: no tags
    P.radar.mood = false
    assert(R.mood(R.seen[foe.guid]) == nil, "tags while switched off")
    P.radar.mood = true
    -- a gank alone makes them hostile
    R.onDeath("Player-1-0951", true)
    assert(R.mood({ guid = "Player-1-0951" }) == "hostile", "a gank didn't count")
    -- passing by: on a nameplate a while, no fight, gone
    local calm = { guid = "Player-1-0960", name = "Calm", class = "ROGUE", flagged = true }
    units.nameplate6 = calm
    targets.nameplate6 = nil
    local function visit(seconds)
      fire("NAME_PLATE_UNIT_ADDED", "nameplate6")
      clock = clock + seconds
      fire("NAME_PLATE_UNIT_REMOVED", "nameplate6")
    end
    visit(2)
    assert(not R.moodOf(calm.guid), "a quick glimpse counted as passing by")
    visit(10)
    assert(R.moodOf(calm.guid).p == 1, "passing by wasn't counted")
    visit(10)
    assert(R.moodOf(calm.guid).p == 1, "passing by counted twice within 10 minutes")
    for _ = 1, 4 do R.moodOf(calm.guid).pt = time() - 700 visit(10) end
    assert(R.moodOf(calm.guid).p == 5 and R.mood(R.seen[calm.guid]) == "peaceful", "five passes didn't make them peaceful")
    -- a visit with a fight in it doesn't count
    R.moodOf(calm.guid).pt = time() - 700
    fire("NAME_PLATE_UNIT_ADDED", "nameplate6")
    targets.nameplate6 = "player"
    fire("PLAYER_REGEN_DISABLED"); runTimers()
    clock = clock + 10
    fire("NAME_PLATE_UNIT_REMOVED", "nameplate6")
    local m = R.moodOf(calm.guid)
    assert(m.p == 5 and m.e == 1 and R.mood(R.seen[calm.guid]) == nil, "a fight still counted as passing by, or they stayed peaceful")
    -- your own mark: a skull and a sprig beside each row, outside the list
    R.refreshList()
    local crow
    for _, row in ipairs(list.rows) do if row.entry and row.entry.guid == calm.guid then crow = row end end
    local hb, pb = crow and crow.marks and crow.marks.hostile, crow and crow.marks and crow.marks.peaceful
    assert(hb and pb and hb.__shown and pb.__shown and not hb.on and not pb.on, "no mark buttons on the row")
    assert(hb.__points[1].rel == crow and hb.__points[1].relPoint == "RIGHT" and hb.__points[1].x > 0, "the buttons aren't outside the row")
    hb.__scripts.OnClick(hb)
    assert(R.markOf(R.seen[calm.guid]) == "hostile" and R.mood(R.seen[calm.guid]) == "hostile", "the skull didn't mark Hostile")
    assert(hb.on and not pb.on and badge(crow) == "hostile", "the row doesn't show the mark")
    pb.__scripts.OnClick(pb)
    assert(R.mood(R.seen[calm.guid]) == "peaceful" and pb.on and not hb.on, "the sprig didn't mark Peaceful")
    -- the mark wins over the guess, and shows with the guesses switched off
    P.radar.mood = false
    assert(R.mood(R.seen[calm.guid]) == "peaceful", "the mark hidden with the guesses off")
    P.radar.mood = true
    pb.__scripts.OnClick(pb)
    assert(R.markOf(R.seen[calm.guid]) == nil and R.mood(R.seen[calm.guid]) == nil and not pb.on, "clicking the lit one didn't clear it")
    -- KOS and At War players: no mark buttons
    R.seen[calm.guid].tag = "KOS"
    R.refreshList()
    assert(not hb.__shown and not pb.__shown, "mark buttons on a KOS player")
    R.seen[calm.guid].tag = nil
    -- the right-click menu has them too
    local function item(e, text) for _, it in ipairs(R.menuItems(e)) do if it.text == text then return it end end end
    item(R.seen[calm.guid], "Mark Hostile").run()
    assert(R.markOf(R.seen[calm.guid]) == "hostile" and item(R.seen[calm.guid], "Clear my mark") and not item(R.seen[calm.guid], "Mark Hostile"),
      "the menu's marks")
    item(R.seen[calm.guid], "Clear my mark").run()
    assert(R.markOf(R.seen[calm.guid]) == nil)
    -- a mark on someone never seen in a fight is saved (a new record)
    R.setMark({ guid = "Player-1-0970" }, "peaceful")
    assert(R.mood({ guid = "Player-1-0970" }) == "peaceful", "a mark on a new player wasn't saved")
    units.nameplate5, units.nameplate6 = nil, nil
    g.radarMood, UnitIsUnit = savedMood, savedIsUnit
    R.forget()
  end
  P.radar.list = false
  UnitExists, UnitIsPlayer, UnitCanAttack, UnitClass, UnitGUID, GetUnitName, UnitLevel, GetGuildInfo,
    UnitIsPVP, IsInInstance, GetTime, PlaySound, RAID_CLASS_COLORS, IsResting = unpack(saved, 1, 14)
  SOUNDKIT = savedKits
  PlaySoundFile = savedFile
end)
step("healer: top healer from the final scoreboard, records, the card's line, and the probe", function()
  local H, core = ns.healer, ns.core
  assert(H, "no ns.healer")
  local P = core.db().profile
  local isMe = function(n) return n == "Tester" end
  local function row(name, faction, heal) return { name = name, faction = faction, healingDone = heal } end
  -- our share and place on our team (the other team doesn't count)
  local rows = { row("Tester", 1, 40000), row("A", 1, 30000), row("B", 1, 20000), row("C", 1, 10000), row("X", 0, 90000) }
  local h = H.fromRows(rows, isMe)
  assert(h and h.mine == 40000 and h.team == 100000 and h.rank == 1 and h.of == 4, "wrong share")
  assert(H.isTop(h) and H.shareText(h) == "40% of your team's (1st of 4)", H.shareText(h))
  rows[2].healingDone = 50000
  h = H.fromRows(rows, isMe)
  assert(h.rank == 2 and not H.isTop(h) and H.shareText(h):find("2nd of 4"), H.shareText(h))
  -- not for a tiny share (a team with no healers), a 2v2, no healing, or hidden numbers
  assert(not H.isTop(H.fromRows({ row("Tester", 1, 500), row("A", 1, 400), row("B", 1, 3000) }, isMe)) )
  assert(not H.isTop(H.fromRows({ row("Tester", 1, 5000), row("A", 1, 400) }, isMe)), "top healer in a 2v2")
  assert(H.fromRows({ row("Tester", 1, 0), row("A", 1, 400) }, isMe) == nil, "no healing still counted")
  local savedSecret = issecretvalue
  issecretvalue = function(v) return v == 30000 end
  assert(H.fromRows({ row("Tester", 1, 40000), row("A", 1, 30000), row("B", 1, 1) }, isMe) == nil, "a hidden number was used")
  issecretvalue = savedSecret
  -- the match's end: the callout, the chat line and the records
  local said, texts = {}, {}
  local savedShow, savedChat = core.showText, core.chat
  core.showText = function(t) texts[#texts + 1] = t end
  core.chat = function(t) said[#said + 1] = t end
  P.dohealer, P.doscreen = true, true
  local match = {}
  H.onMatch(match, { row("Tester", 1, 40000), row("A", 1, 30000), row("B", 1, 20000), row("C", 1, 10000) })
  assert(match.heal and texts[#texts] == "TOP HEALER!", "no TOP HEALER callout")
  assert(said[#said] == "Top healer: 40% of your team's (1st of 4).", tostring(said[#said]))
  local r = ns.records.mine()
  assert(r.healMatch and r.healMatch.v == 40000 and r.topHealer and r.topHealer.v >= 1, "not in the records")
  -- switched off: no callout, still a record
  P.dohealer = false
  local n = #texts
  H.onMatch({}, { row("Tester", 1, 90000), row("A", 1, 30000), row("B", 1, 20000) })
  assert(#texts == n and r.healMatch.v == 90000, "callout while off, or no record")
  P.dohealer = true
  core.showText, core.chat = savedShow, savedChat
  -- the match card's moment, and the Records page's rows
  if ns.ui and ns.ui.matchSummary then
    clearShown()
    ns.ui.matchSummary(core.special.sampleMatch())
    local found = false
    for _, fs in ipairs(FONTSTRINGS) do if type(fs.__text) == "string" and fs.__text:find("38%% of your team's") then found = true end end
    assert(found, "no healing share on the match card")
  end
  -- the probe: our group's health, hidden or not, and a save as it would be counted
  core.debugLog.setEnabled(true)
  local saved = { UnitExists, UnitHealth, UnitHealthMax, UnitIsDeadOrGhost, InCombatLockdown, GetTime }
  local hp, now = 15, 100
  UnitExists = function(u) return u == "party1" end
  UnitHealth = function(u) return u == "party1" and hp or 100 end
  UnitHealthMax = function() return 100 end
  UnitIsDeadOrGhost = function() return false end
  GetTime = function() return now end
  InCombatLockdown = function() return true end
  fire("PLAYER_REGEN_DISABLED")
  H.onCast("player", "cast-1", 2061)
  now, hp = 102, 70
  H.sample(false)
  fire("UNIT_HEALTH", "party1")
  UnitIsDeadOrGhost = function() return true end
  now = 103
  H.sample(false)
  InCombatLockdown = function() return false end
  fire("PLAYER_REGEN_ENABLED")
  local text = core.debugLog.text()
  assert(text:find("heal probe: fight started"), "no probe at the fight's start")
  assert(text:find("heal probe: world party1 health ok max ok"), "no health line")
  assert(text:find("would be a SAVE: party1 from 15%% to 70%%"), "no save")
  assert(text:find("heal probe: our casts 1"), "no tally")
  assert(text:find("group member: none %(no match%)"), "no group member in the cast line")
  assert(text:find("heal probe: party1 died %- our last cast"), "no death line")
  assert(text:find("dead or alive readable in 3"), "no dead tally")
  SlashCmdList.SPICYKILLSTREAKS("healprobe")
  assert(core.debugLog.text():find("heal probe: snapshot"), "no snapshot")
  core.debugLog.setEnabled(false)
  UnitExists, UnitHealth, UnitHealthMax, UnitIsDeadOrGhost, InCombatLockdown, GetTime = unpack(saved, 1, 6)
end)
step("healer: SAVED! and the lifeline streak, from who our target is and whether they died", function()
  local H, core = ns.healer, ns.core
  local P = core.db().profile
  local saved = { UnitIsUnit, UnitExists, UnitIsDeadOrGhost, IsInRaid, C_Spell }
  local texts, said = {}, {}
  local savedShow, savedChat = core.showText, core.chat
  core.showText = function(t) texts[#texts + 1] = t end
  core.chat = function(t) said[#said + 1] = t end
  P.dolifeline, P.doscreen = true, true
  local names = { [1] = "Flash of Light", [2] = "Blessing of Protection", [3] = "Seal of Justice", [4] = "Cleanse" }
  C_Spell = setmetatable({ GetSpellName = function(id) return names[id] end }, { __index = saved[5] })
  local target, dead = "raid3", false
  IsInRaid = function() return true end
  UnitIsUnit = function(a, b) return a == "target" and b == target end
  UnitExists = function(u) return u == "raid3" or u == "raid4" end
  UnitIsDeadOrGhost = function() return dead end
  fire("ZONE_CHANGED_NEW_AREA")
  assert(H.targetMember() == "raid3")
  -- one heal, or dispels alone, on a teammate who lived: a top-up, not counted
  H.onCast("player", "c", 1); runTimers()
  H.onCast("player", "c", 4); H.onCast("player", "c", 4); runTimers()
  assert(H.streak == 0, "counted a single heal or dispels: " .. H.streak)
  -- five teammates who needed two heals each and lived: LIFELINE!
  local repeatGap = H.REPEAT
  H.REPEAT = 0
  for i = 1, 5 do H.onCast("player", "c", 1); H.onCast("player", "c", 1); runTimers() end
  local card = rawget(_G, "SpicyKillStreaksLifeline")
  local function cardText(fs) return fs.__text end
  assert(H.streak == 5 and card and card:IsShown() and cardText(card.title) == "LIFELINE!",
    "no LIFELINE card: " .. H.streak .. " " .. tostring(card and cardText(card.title)))
  assert(tostring(cardText(card.lines[1])):find("Kept teammates alive 5 times", 1, true)
    and tostring(cardText(card.lines[2])):find("10 heals", 1, true), "the card's lines: " .. tostring(cardText(card.lines[1])) .. " / " .. tostring(cardText(card.lines[2])))
  -- the card can be moved: shown still while moving, its spot saved, Reset puts it back
  H.unlock(true)
  assert(card.moving and card:IsShown(), "Move didn't show the card")
  card.GetPoint = function() return "TOPLEFT", UIParent, "TOPLEFT", 100, -200 end -- (where the drag left it)
  card:GetScript("OnDragStop")(card)
  local hp = P.healpoint
  assert(type(hp) == "table" and hp[1] == "TOPLEFT" and hp[3] == 100 and hp[4] == -200, "the moved spot wasn't saved")
  card:GetScript("OnMouseUp")(card, "RightButton")
  assert(not card.moving and not card:IsShown(), "right-click didn't finish moving")
  H.resetCard()
  assert(P.healpoint == nil, "Reset didn't clear the spot")
  card.GetPoint = nil
  -- more heals on the same teammate before the watch ends count once, and don't push the watch back
  H.onCast("player", "c", 1); H.onCast("player", "c", 1); H.onCast("player", "c", 4); H.onCast("player", "c", 1); runTimers()
  assert(H.streak == 6, "three heals in one watch counted more than once: " .. H.streak)
  local pending = 0
  H.onCast("player", "c", 1)
  for _, w in pairs(H.watching) do pending = w.id end
  H.onCast("player", "c", 1)
  for _, w in pairs(H.watching) do assert(w.id == pending, "a second heal restarted the watch") end
  runTimers()
  assert(H.streak == 7, "the watch didn't count: " .. H.streak)
  -- after a fight, a small summary of it (once the watches are done; not if we're fighting again)
  local savedICL = InCombatLockdown
  InCombatLockdown = function() return false end
  fire("PLAYER_REGEN_DISABLED")
  H.onCast("player", "c", 1); H.onCast("player", "c", 4); H.onCast("player", "c", 1)
  fire("PLAYER_REGEN_ENABLED")
  runTimers(); runTimers()
  assert(card:IsShown() and card.title.__text == H.PULL_TITLES[H.titleAt] and card.lines[1].__text:find("Kept teammates alive 1 time", 1, true)
    and card.lines[2].__text:find("2 heals and 1 dispel", 1, true) and card.lines[3].__text:find("8 in a row without losing anyone", 1, true), "no summary after the fight: " .. tostring(card.title.__text) .. " / " .. tostring(card.lines[2].__text))
  card:Hide()
  fire("PLAYER_REGEN_DISABLED"); fire("PLAYER_REGEN_ENABLED"); runTimers(); runTimers()
  assert(not card:IsShown() and not H.pull, "a summary for a fight with nobody kept alive")
  -- the titles take turns
  local t1 = H.nextTitle(); local t2 = H.nextTitle()
  assert(t1 ~= t2, "the after-fight title didn't change")
  InCombatLockdown = savedICL
  H.streak, H.countedAt = 7, {}
  -- a dungeon run: EVERYONE MADE IT at the end when nobody died, nothing when someone did
  local savedInInst, savedInfo, savedRaid = IsInInstance, GetInstanceInfo, IsInRaid
  IsInInstance = function() return true, "party" end
  GetInstanceInfo = function() return "Deadmines", "party", 1, "", 5, 0, false, 36 end
  IsInRaid = function() return false end
  fire("PLAYER_ENTERING_WORLD")
  assert(H.dungeon and H.dungeon.id == 36, "no dungeon run")
  H.dungeon.kept, H.dungeon.started = 12, GetTime() - 900
  card:Hide()
  fire("LFG_COMPLETION_REWARD")
  assert(card:IsShown() and card.title.__text == "EVERYONE MADE IT" and card.lines[1].__text:find("Not one death", 1, true)
    and card.lines[2].__text:find("Kept teammates alive 12 times", 1, true), "no EVERYONE MADE IT: " .. tostring(card.title.__text))
  assert(not H.dungeon, "the run wasn't over")
  card:Hide()
  GetInstanceInfo = function() return "Wailing Caverns", "party", 1, "", 5, 0, false, 43 end
  fire("PLAYER_ENTERING_WORLD")
  H.dungeon.kept = 12
  local savedExists = UnitExists
  UnitExists = function(u) return u == "party1" end
  H.checkDeaths()
  dead = true; H.checkDeaths(); dead = false
  UnitExists = savedExists
  fire("LFG_COMPLETION_REWARD")
  assert(not card:IsShown(), "EVERYONE MADE IT after a death")
  IsInInstance, GetInstanceInfo, IsInRaid = savedInInst, savedInfo, savedRaid
  fire("PLAYER_ENTERING_WORLD")
  IsInRaid = function() return true end
  -- the same teammate counts again only REPEAT seconds later
  H.REPEAT = repeatGap
  local savedTime, now = GetTime, 1000
  GetTime = function() return now end
  H.countedAt = { raid3 = now }
  H.onCast("player", "c", 1); H.onCast("player", "c", 1); runTimers()
  assert(H.streak == 7, "counted the same teammate again too soon")
  now = now + repeatGap + 1
  H.onCast("player", "c", 1); H.onCast("player", "c", 1); runTimers()
  assert(H.streak == 8, "didn't count them again after the gap")
  GetTime = savedTime
  H.REPEAT, H.streak = 0, 6
  -- a mouseover heal (our target is someone else): the teammate is found by the name the cast was sent to
  local savedUnitName0 = UnitName
  UnitName = function(u) if u == "raid4" then return "Healme" end if u == "player" then return "Tester" end return "Other" end
  target = "nobody"
  H.onSent("player", "Healme", "cast-1", 1)
  H.onCast("player", "cast-1", 1); H.onSent("player", "Healme-Realm", "cast-2", 1); H.onCast("player", "cast-2", 1)
  local w4 = H.watching.raid4
  assert(w4 and w4.heals == 2 and w4.name == "Healme", "a mouseover heal wasn't tracked: " .. tostring(w4 and w4.heals) .. " " .. tostring(w4 and w4.name) .. " " .. tostring(H.memberByName("Healme")))
  runTimers()
  assert(H.streak == 7, "the mouseover watch didn't count: " .. H.streak)
  UnitName, target = savedUnitName0, "raid3"
  H.streak, H.countedAt, H.REPEAT = 6, {}, repeatGap
  -- not for a seal, ourselves, or someone outside the group
  H.onCast("player", "c", 3); runTimers()
  target = "player"; H.onCast("player", "c", 1); runTimers()
  target = "nobody"; H.onCast("player", "c", 1); runTimers()
  assert(H.streak == 6, "counted a seal, a self-heal or a stranger")
  -- a big defensive and they lived: SAVED!, on the match and in the records
  target = "raid4"
  local savedUnitName = UnitName
  UnitName = function(u) return u == "target" and "Tank" or "Tester" end
  core.special.match = { kills = 0 }
  H.onCast("player", "c", 2); runTimers()
  assert(texts[#texts - 1] == "SAVED!" and texts[#texts] == "Tank - Blessing of Protection", "SAVED! without who and how: " .. tostring(texts[#texts]))
  UnitName = savedUnitName
  assert(core.special.match.saves == 1 and core.special.match.lifeline == 7, "no SAVED!")
  local r = ns.records.mine()
  assert(r.saves and r.saves.v >= 1 and r.lifeline and r.lifeline.v >= 7, "not in the records")
  -- a teammate we healed died: the streak ends
  H.onCast("player", "c", 1)
  dead = true
  runTimers()
  assert(H.streak == 0 and said[#said]:find("Lifeline streak over at 7"), "the streak didn't end: " .. tostring(said[#said]))
  -- a teammate we healed twice lands a killing blow: our assist (by GUID, or a guess where it's hidden)
  dead = false
  local savedGUID, savedInst, savedAssist, assists = UnitGUID, IsInInstance, core.special.assist, {}
  UnitGUID = function(u) if u == "raid4" then return "Player-1-AAAA" end return savedGUID(u) end
  IsInInstance = function() return false, "none" end
  fire("ZONE_CHANGED_NEW_AREA")
  P.doassistworld = true
  core.special.assist = function(w) assists[#assists + 1] = w end
  core.special.assistAt, H.assistAt = nil, nil
  H.onCast("player", "c", 1)
  H.teammateKill("Player-1-AAAA")
  assert(#assists == 0, "an assist after only one heal")
  H.onCast("player", "c", 1)
  H.teammateKill("Player-1-BBBB")
  assert(#assists == 0, "an assist for someone we didn't heal")
  H.teammateKill("Player-1-AAAA")
  assert(#assists == 1 and assists[1] == "raid4", "no assist for the teammate we healed")
  H.teammateKill(nil)
  assert(#assists == 2, "no assist for a hidden teammate's kill")
  P.doassistworld = false
  H.teammateKill(nil)
  assert(#assists == 2, "an assist with world assists off")
  runTimers()
  fire("ZONE_CHANGED_NEW_AREA") -- (starts the streak over)
  core.special.assist, UnitGUID, IsInInstance = savedAssist, savedGUID, savedInst
  -- switched off: nothing
  P.dolifeline = false
  H.onCast("player", "c", 1); runTimers()
  assert(H.streak == 0, "counted while off")
  P.dolifeline = true
  -- the callouts play the healers' own stinger set
  local savedPlay, files = PlaySoundFile, {}
  PlaySoundFile = function(f) files[#files + 1] = f; return true end
  P.healset = "inferno"
  H.preview("save")
  P.healset = "none"
  H.preview("save")
  PlaySoundFile = savedPlay
  local inferno = 0
  for _, f in ipairs(files) do if f:find("Stingers\\inferno\\4.ogg", 1, true) then inferno = inferno + 1 end end
  assert(inferno == 1, "the healer sound didn't follow its setting: " .. table.concat(files, ", "))
  P.healset = "stars"
  core.special.match = nil
  core.showText, core.chat = savedShow, savedChat
  UnitIsUnit, UnitExists, UnitIsDeadOrGhost, IsInRaid, C_Spell = unpack(saved, 1, 5)
end)
step("team combos: the party's kills chain into one TEAM COMBO, once each, with the MVP and a record", function()
  local CB, core = ns.combo, ns.core
  local P = core.db().profile
  local saved = { IsInGroup, IsInRaid, GetNumGroupMembers, UnitGUID, UnitName, UnitClass, GetTime, IsInInstance, PlaySoundFile, GetPlayerInfoByGUID }
  local savedChat = core.chat
  local said, files = {}, {}
  core.chat = function(t) said[#said + 1] = t end
  local now = 5000
  GetTime = function() return now end
  IsInGroup = function() return true end
  IsInRaid = function() return false end
  GetNumGroupMembers = function() return 3 end
  local guids = { player = "Player-1-0001", party1 = "Player-1-B0B0", partypet1 = "Pet-0-1-B0B0", party2 = "Player-1-A770" }
  local names = { player = "Tester", party1 = "Bob", party2 = "Ann" }
  local classes = { player = "WARRIOR", party1 = "ROGUE", party2 = "MAGE" }
  UnitGUID = function(u) return guids[u] end
  UnitName = function(u) return names[u] or "Tester" end
  UnitClass = function(u) return "x", classes[u] or "WARRIOR" end
  GetPlayerInfoByGUID = function() return nil end
  PlaySoundFile = function(f) files[#files + 1] = f; return true end
  local savedDochat = P.dochat
  P.doscreen, P.dochat, P.combo.enabled, P.combo.sound, P.combo.window, P.combo.chat = true, true, true, "inferno", 8, true
  CB.chain, CB.recent = nil, {}
  local card = function() return rawget(_G, "SpicyKillStreaksTeamCombo") end
  if card() then CB.unlock(false) end -- (the Sharing page's Show and Move buttons, from the page tests)
  local function kmsg(from, victim, guid, kind)
    fire("CHAT_MSG_ADDON", "SpicyKS", table.concat({ kind or "K", "2.14.0", victim, "1", "0", "0", "60", "60", "-", "ROGUE:PRIEST", guid }, "\t"), "PARTY", from)
  end
  -- our kill alone: a chain of one, nothing on screen yet (one player's kills are a multikill)
  core.registerKill("Zorkon", false)
  assert(CB.chain and CB.chain.kills == 1 and not (card() and card():IsShown()), "a team combo of one")
  -- Bob's killing blow (PARTY_KILL): TEAM COMBO x2
  now = now + 3
  fire("PARTY_KILL", guids.party1, "Player-1-DEAD1")
  local f = card()
  assert(f and f:IsShown() and f.title.__text:find("TEAM COMBO", 1, true) and f.title.__text:find("x2", 1, true), "no TEAM COMBO x2: " .. tostring(f and f.title.__text))
  assert(f.tag.__text == "Tag team!", "tag: " .. tostring(f.tag.__text))
  assert(f.chillies[2]:IsShown() and not f.chillies[3]:IsShown(), "a chilli a kill")
  -- the same kill again through Bob's own message: once
  now = now + 0.5
  kmsg("Bob-Realm", "Priestly", guids.party1)
  assert(CB.chain.kills == 2, "the same kill counted twice: " .. CB.chain.kills)
  -- Ann out of PARTY_KILL's range: her message counts
  now = now + 4
  kmsg("Ann-Realm", "Healbot", guids.party2)
  assert(CB.chain.kills == 3 and f.tag.__text == "Hat trick!", "Ann's kill: " .. CB.chain.kills)
  -- Bob's pet gets one: Bob's
  now = now + 2
  files = {}
  fire("PARTY_KILL", guids.partypet1, "Player-1-DEAD2")
  assert(CB.chain.kills == 4 and CB.chain.members[guids.party1].n == 2, "a pet's kill isn't its owner's")
  assert(f.names.__text:find("Bob", 1, true) and f.names.__text:find("x2", 1, true), "names line: " .. tostring(f.names.__text))
  local climbed = false
  for _, file in ipairs(files) do if file:find("Stingers\\inferno\\3.ogg", 1, true) then climbed = true end end
  assert(climbed, "the stinger didn't climb: " .. table.concat(files, ", "))
  -- a guildmate outside the group: not part of it
  fire("CHAT_MSG_ADDON", "SpicyKS", table.concat({ "K", "2.14.0", "Somebody", "1", "0", "0", "60", "60", "-", "ROGUE:PRIEST", "Player-1-0FFF" }, "\t"), "GUILD", "Stranger-Realm")
  assert(CB.chain.kills == 4, "a guildmate outside the group joined the combo")
  -- the bar drains, and flickers near the end
  now = now + 7
  CB.step(f, 0.1)
  assert(f.bar.__w < CB.BAR_W * 0.2, "the bar didn't drain: " .. tostring(f.bar.__w))
  -- time's up: the summary, the MVP, chat, a record and challenge progress
  now = now + 2
  runTimers()
  assert(CB.chain == nil and f.final, "the chain didn't end")
  assert(f.title.__text:find("COMBO", 1, true) and f.title.__text:find("x4", 1, true) and f.tag.__text:find("4 kills in", 1, true), "summary: " .. tostring(f.title.__text) .. " / " .. tostring(f.tag.__text))
  assert(f.mvp.__text:find("MVP", 1, true) and f.mvp.__text:find("Bob", 1, true), "no MVP: " .. tostring(f.mvp.__text))
  local line = said[#said] or ""
  assert(line:find("Team combo x4", 1, true) and line:find("Bob 2", 1, true) and line:find("MVP: Bob", 1, true), "chat: " .. line)
  local r = ns.records.mine()
  assert(r.teamCombo and r.teamCombo.v == 4, "no record")
  for i = 1, 60 do CB.step(f, 0.1) end
  assert(not f:IsShown(), "the summary stayed up")
  -- a kill after the chain broke starts a new one
  now = now + 1
  fire("PARTY_KILL", guids.party1, "Player-1-DEAD3")
  assert(CB.chain and CB.chain.kills == 1, "the old chain carried on")
  -- a test kill chains, but it's no record
  now = now + 1
  kmsg("Ann-Realm", "Dummy", guids.party2, "T")
  assert(CB.isTeam(CB.chain) and CB.chain.test, "a test kill didn't chain")
  now = now + 20
  runTimers()
  assert(r.teamCombo.v == 4 and (said[#said] or ""):find("(test)", 1, true), "a test combo counted as a record")
  -- off, in a battleground, or solo: nothing
  P.combo.enabled = false
  core.registerKill("Zorkon", false); now = now + 1; fire("PARTY_KILL", guids.party1, "Player-1-DEAD4")
  assert(CB.chain == nil, "chained while off")
  P.combo.enabled = true
  IsInInstance = function() return true, "pvp" end
  fire("PARTY_KILL", guids.party1, "Player-1-DEAD5")
  kmsg("Ann-Realm", "Healbot2", guids.party2)
  assert(CB.chain == nil, "chained in a battleground")
  IsInInstance = saved[8]
  IsInGroup = function() return false end
  CB.ownKill("Zorkon")
  assert(CB.chain == nil, "a chain while solo")
  IsInGroup = function() return true end
  -- Show, Move and Reset, the settings preview and the slash command
  CB.demo()
  for i = 1, 12 do runTimers() end
  assert(f:IsShown(), "Show didn't show the card")
  CB.unlock(true)
  assert(f.moving and f:IsShown(), "Move didn't show the card")
  f.GetPoint = function() return "TOP", UIParent, "TOP", 40, -300 end
  f:GetScript("OnDragStop")(f)
  assert(P.combo.point and P.combo.point[3] == 40, "the moved spot wasn't saved")
  f:GetScript("OnMouseUp")(f, "RightButton")
  assert(not f.moving, "right-click didn't finish moving")
  CB.resetCard()
  assert(P.combo.point == nil, "Reset didn't clear the spot")
  f.GetPoint = nil
  assert(ns.preview.DEMOS.teamCombo, "no preview demo")
  CB.chain = nil
  SlashCmdList.SPICYKILLSTREAKS("combo")
  for i = 1, 12 do runTimers() end
  CB.chain, CB.recent = nil, {}
  core.chat, P.dochat = savedChat, savedDochat
  IsInGroup, IsInRaid, GetNumGroupMembers, UnitGUID, UnitName, UnitClass, GetTime, IsInInstance, PlaySoundFile, GetPlayerInfoByGUID = unpack(saved, 1, 10)
end)
step("heat: kills heat the gauge up to ON FIRE, it cools, a death douses it; friends' heat from what they share", function()
  local core, HT, sp = ns.core, ns.heat, ns.core.special
  local P = core.db().profile
  local d = core.defaults.profile.heat
  assert(HT and d.enabled and d.gauge and d.tooltip and d.allies and d.callout, "heat defaults")
  P.heat.enabled, P.heat.gauge, P.heat.tooltip, P.heat.allies, P.heat.callout = true, true, true, true, true
  P.doscreen, P.dochat = true, true
  P.sync.shareguild, P.sync.shareparty = true, true
  local clock = 1000000
  local savedNow, savedChat, savedShow, savedPSF = HT.now, core.chat, core.showText, PlaySoundFile
  local said, shown, played = {}, {}, {}
  HT.now = function() return clock end
  core.chat = function(t) said[#said + 1] = t end
  core.showText = function(t) shown[#shown + 1] = t end
  PlaySoundFile = function(f) played[#played + 1] = f return true end
  local g = core.db().global
  g.heat = nil
  HT.allies = {}
  local function saidHas(text) for _, l in ipairs(said) do if l:find(text, 1, true) then return true end end end
  -- the numbers: a kill a pepper, five to catch fire
  local st = HT.mine()
  assert(st and HT.value(st) == 0, "a new character starts cold")
  HT.onFeat("kill", { victim = "A", streak = 1, multi = 0 })
  assert(HT.value(st) == 20 and HT.tier(20).key == "mild", "one kill: Mild")
  for i = 2, 4 do HT.onFeat("kill", { victim = "A" .. i, streak = i, multi = 0 }) end
  assert(HT.tier(HT.value(st)).key == "ghost", "four kills: Ghost Pepper, not " .. HT.tier(HT.value(st)).key)
  assert(not st.fire, "on fire too soon")
  P.dosound = true
  HT.onFeat("kill", { victim = "A5", streak = 5, multi = 0 })
  assert(st.fire and HT.value(st) == 100, "five kills: ON FIRE")
  assert(saidHas("ON FIRE") and saidHas("5 kills in"), "no ON FIRE line in chat")
  local found = false
  for _, t in ipairs(shown) do if t == "ON FIRE!" then found = true end end
  assert(found, "no ON FIRE callout")
  runTimers()
  assert(played[#played] and played[#played]:find("Heat\\ignite.ogg", 1, true), "no ignite sound: " .. tostring(played[#played]))
  local r = ns.records.mine()
  assert(r.heatFires and r.heatFires.v == 1, "the fire wasn't counted")
  local gauge = rawget(_G, "SpicyKillStreaksHeat")
  assert(gauge and gauge.__shown, "the gauge isn't up")
  -- it holds for the grace, then cools a pepper every two minutes; the fire burns down to 70
  clock = clock + HT.GRACE
  assert(HT.value(st) == 100, "cooled during the grace")
  clock = clock + 60
  assert(math.abs(HT.value(st) - 90) < 0.01, "a minute cools 10, got " .. HT.value(st))
  assert(HT.check(st) == nil and st.fire, "the fire went out above 70")
  clock = clock + 240
  local burned = HT.check(st)
  assert(burned and math.abs(burned - (HT.GRACE + 180)) < 1 and not st.fire, "the fire should burn out after " .. (HT.GRACE + 180) .. " seconds, got " .. tostring(burned))
  -- a death douses half (and cools at once)
  local before = HT.value(st)
  HT.onFeat("death", { streak = 1 })
  assert(math.abs(HT.value(st) - before * HT.DOUSE) < 0.01, "a death should douse half")
  -- bigger kills heat more, ganks less; the match's hidden kills topped up at the end don't
  assert(HT.worth("kill", { multi = 2, bigGame = 61, retribution = true }) == HT.KILL + 2 * HT.MULTI + HT.BIG + HT.PAYBACK, "kill worth")
  assert(HT.worth("gank", {}) == HT.GANK and HT.worth("kill", { topUp = true }) == nil and HT.worth("duel", {}) == nil, "worth")
  -- a real kill gets here (SPECIAL.feat)
  local v0 = HT.value(st)
  core.registerKill("Wiredvictim")
  runTimers()
  assert(HT.value(st) > v0, "a kill didn't reach the heat meter")
  -- tooltips: ours
  local savedIsPlayer, savedGUID = UnitIsPlayer, UnitGUID
  UnitIsPlayer = function() return true end
  local line = HT.tooltipLine("player")
  assert(line and line:find("heat", 1, true), "no heat on our tooltip: " .. tostring(line))
  -- a friend's kills (guild): their heat climbs, ON FIRE once, a line in chat; the same message twice counts once
  local bob, PREFIX = "Player-1-0002", "SpicyKS"
  local function kill(victim, multi)
    fire("CHAT_MSG_ADDON", PREFIX, table.concat({ "K", "2.14.0", victim, "1", tostring(multi or 0), "0", "60", "60", "-", "PALADIN:MAGE", bob }, "\t"), "GUILD", "Bob-Realm")
  end
  said = {}
  kill("V1"); kill("V1")
  local e = HT.allies[bob]
  assert(e and HT.value(e) == 20, "a friend's kill (once) should heat them 20, got " .. tostring(e and HT.value(e)))
  assert(e.name:find("^Bob") and e.class == "PALADIN", "name / class: " .. tostring(e.name) .. " " .. tostring(e.class))
  for i = 2, 5 do kill("V" .. i) end
  assert(e.fire, "five kills: the friend is ON FIRE")
  assert(saidHas("is |cffff4422ON FIRE!|r 5 kills in"), "no line for a friend catching fire")
  kill("V6")
  local lines = 0
  for _, l in ipairs(said) do if l:find("ON FIRE", 1, true) then lines = lines + 1 end end
  assert(lines == 1, "a friend's fire said more than once: " .. lines)
  local quiet = 0
  for _, f in ipairs(played) do if f:find("Heat\\ignite-quiet.ogg", 1, true) then quiet = quiet + 1 end end
  assert(quiet == 1, "a friend's fire plays the quiet copy once: " .. quiet .. " " .. table.concat(played, ", "))
  -- their tooltip, and Who's hot
  UnitGUID = function() return bob end
  line = HT.tooltipLine("mouseover")
  assert(line and line:find("ON FIRE!", 1, true) and line:find("6 kills lately", 1, true), "friend's tooltip: " .. tostring(line))
  P.heat.tooltip = false
  assert(HT.tooltipLine("mouseover") == nil, "tooltip line while switched off")
  P.heat.tooltip = true
  local hot = HT.hotList()
  assert(hot[1] and hot[1].name:find("^Bob") and hot[1].fire, "Bob should top Who's hot")
  said = {}
  HT.slash()
  assert(saidHas("Who's hot") and saidHas("Bob"), "/sks heat")
  -- a duel lost, a test kill: nothing; a real death douses them
  local hv = HT.value(e)
  fire("CHAT_MSG_ADDON", PREFIX, table.concat({ "D", "2.14.0", "Orc", "1", "60", "60", "-", ":", bob }, "\t"), "GUILD", "Bob-Realm")
  fire("CHAT_MSG_ADDON", PREFIX, table.concat({ "T", "2.14.0", "Test-Victim", "3", "0", "2", "60", "62", bob }, "\t"), "GUILD", "Bob-Realm")
  assert(HT.value(e) == hv, "a duel or a test changed their heat")
  fire("CHAT_MSG_ADDON", PREFIX, table.concat({ "D", "2.14.0", "Orc", "0", "60", "60", "-", ":", bob }, "\t"), "GUILD", "Bob-Realm")
  assert(math.abs(HT.value(e) - hv * HT.DOUSE) < 0.01 and not e.fire, "a friend's death should douse them")
  -- a gank bundle heats a little; junk is dropped
  local carl = "Player-1-0003"
  fire("CHAT_MSG_ADDON", PREFIX, table.concat({ "Y", "2.14.0", "3", "12,14,9", carl }, "\t"), "GUILD", "Carl-Realm")
  assert(HT.allies[carl] and HT.value(HT.allies[carl]) == 3 * HT.GANK, "a gank bundle")
  fire("CHAT_MSG_ADDON", PREFIX, table.concat({ "K", "2.14.0", "X", "1", "zz", "0", "Player-1-0004" }, "\t"), "GUILD", "Dan-Realm")
  assert(not HT.allies["Player-1-0004"], "a junk kill heated someone")
  -- the page, with Who's hot
  ns.ui.show("heat")
  -- the gauge and the page's preview run their frames without errors (fire, douse, cooling, again)
  for _ = 1, 400 do HT.step(gauge, 0.05) end
  HT.preview()
  for _ = 1, 300 do HT.step(gauge, 0.05) end
  assert(not gauge.demo, "the sample run should end")
  local holder = CreateFrame("Frame")
  local demo = HT.buildDemo(holder, "classic")
  for _ = 1, 600 do HT.step(demo, 0.05) end
  assert(demo.demo, "the page's preview should keep going")
  HT.unlock(true)
  assert(HT.isUnlocked(), "Move")
  HT.unlock(false)
  ns.ui.setTheme("classic"); ns.ui.setTheme("spicy")
  assert(rawget(_G, "SpicyKillStreaksHeat"), "the gauge after a theme change")
  -- switched off: nothing heats up
  P.heat.enabled = false
  local off = HT.value(st)
  HT.onFeat("kill", { victim = "Z", multi = 0 })
  kill("V9")
  assert(HT.value(st) == off and HT.tooltipLine("mouseover") == nil, "heat while switched off")
  P.heat.enabled = true
  UnitIsPlayer, UnitGUID = savedIsPlayer, savedGUID
  HT.now, core.chat, core.showText, PlaySoundFile = savedNow, savedChat, savedShow, savedPSF
end)
step("team combos: the party leader's seconds between kills count for everyone", function()
  local CB, core = ns.combo, ns.core
  local P = core.db().profile
  local saved = { IsInGroup, IsInRaid, GetNumGroupMembers, UnitGUID, UnitName, UnitIsGroupLeader, C_ChatInfo.SendAddonMessage, P.combo.window, P.sync.shareparty }
  IsInGroup = function() return true end
  IsInRaid = function() return false end
  GetNumGroupMembers = function() return 3 end
  local guids = { player = "Player-1-0001", party1 = "Player-1-B0B0", party2 = "Player-1-A770" }
  UnitGUID = function(u) return guids[u] end
  UnitName = function(u) return ({ party1 = "Bob", party2 = "Ann" })[u] or "Tester" end
  local leader = "party1"
  UnitIsGroupLeader = function(u) return u == leader end
  CB.leader = nil
  P.combo.window = nil
  assert(CB.window() == 15, "the default isn't 15: " .. CB.window())
  P.combo.window = 10
  local function pmsg(guid, secs, from)
    fire("CHAT_MSG_ADDON", "SpicyKS", table.concat({ "P", "2.15.0", tostring(secs), guid }, "\t"), "PARTY", from)
  end
  -- Ann doesn't lead: her setting is ignored; Bob does: his counts
  pmsg(guids.party2, 5, "Leadann-Realm")
  assert(CB.window() == 10, "a member who doesn't lead set the window")
  pmsg(guids.party1, 18, "Leadbob-Realm")
  assert(CB.window() == 18 and CB.leaderSetting().name == "Bob", "the leader's setting didn't count: " .. CB.window())
  -- out of range: kept within the slider's ends; through the guild: ignored
  pmsg(guids.party1, 99, "Leadbob-Realm")
  assert(CB.window() == CB.WINDOW_MAX, "not clamped: " .. CB.window())
  fire("CHAT_MSG_ADDON", "SpicyKS", table.concat({ "P", "2.15.0", "6", guids.party1 }, "\t"), "GUILD", "Leadbob-Realm")
  assert(CB.window() == CB.WINDOW_MAX, "took a setting through the guild")
  -- the lead passes to Ann: Bob's setting stops counting until she sends hers
  leader = "party2"
  assert(CB.window() == 10, "an old leader's setting still counted")
  -- we lead: our own counts, and the group hears it after the roster changes
  leader = "player"
  local sent = {}
  C_ChatInfo.SendAddonMessage = function(prefix, msg, channel) sent[#sent + 1] = channel .. ": " .. msg return 0 end
  P.sync.shareparty = true
  CB.announcePending = nil
  fire("GROUP_ROSTER_UPDATE")
  for _ = 1, 3 do runTimers() end
  assert(CB.window() == 10, "our own setting didn't count while we lead")
  local found = false
  for _, m in ipairs(sent) do if m:find("^%u+_?%u*: P\t") and m:find("\t10\tPlayer%-1%-0001$") then found = true end end
  assert(found, "the group didn't hear our setting: " .. table.concat(sent, " | "))
  -- not with party sharing off
  sent = {}
  P.sync.shareparty = false
  CB.announcePending = nil
  fire("GROUP_ROSTER_UPDATE")
  for _ = 1, 3 do runTimers() end
  for _, m in ipairs(sent) do assert(not m:find("P\t", 1, true), "sent with party sharing off") end
  CB.leader = nil
  IsInGroup, IsInRaid, GetNumGroupMembers, UnitGUID, UnitName, UnitIsGroupLeader, C_ChatInfo.SendAddonMessage, P.combo.window, P.sync.shareparty = unpack(saved, 1, 9)
end)
step("bounties: post on the target, WANTED on tooltips and the radar, a guildmate's adds up, a sighting", function()
  local B, core = ns.bounty, ns.core
  local P = core.db().profile
  P.sync.shareguild = true
  -- (the click-every-control step above flipped the page's switches, and left the poster unlocked)
  for _, key in ipairs({ "enabled", "sightings", "sound", "posters", "claims", "chat" }) do P.bounty[key] = true end
  ns.ui.bountyForm.moving = false
  B.unlock(false)
  B.loginAt = -100
  local me = core.playerGUID()
  assert(me == "Player-1-0001", "player GUID " .. tostring(me))
  local saved = { UnitExists, UnitIsPlayer, UnitCanAttack, UnitGUID, GetUnitName, UnitClass, C_ChatInfo.SendAddonMessage, core.showText }
  local T = "Player-1-0B01"
  UnitExists = function(u) return u == "target" end
  UnitIsPlayer = function(u) return u == "target" or u == "mouseover" end
  UnitCanAttack = function() return true end
  UnitGUID = function(u) if u == "target" or u == "mouseover" then return T end return "Player-1-0001" end
  GetUnitName = function(u) return u == "target" and "Grim Reaper" or nil end
  UnitClass = function(u) if u == "target" then return "Rogue", "ROGUE" end return "Warrior", "WARRIOR" end
  local sent = {}
  C_ChatInfo.SendAddonMessage = function(_, m, channel) sent[#sent + 1] = channel .. ":" .. m return 0 end
  -- /sks bounty <gold> <note> on the target: a "+" to the guild, and they go on our KOS list
  SlashCmdList.SPICYKILLSTREAKS("bounty 150 ganked me |cffff0000twice|r")
  local total, list = B.forTarget(T)
  assert(total == 150 and #list == 1 and list[1].own and list[1].class == "ROGUE", "not posted: " .. tostring(total))
  assert(not list[1].note:find("|", 1, true), "a pipe got into the note: " .. list[1].note)
  assert(ns.kos.entry(T), "not added to the KOS list")
  local post = sent[#sent]
  assert(post and post:find("^GUILD:H\t[^\t]+\t%+\tSpice Guild\tPlayer%-1%-0B01\tGrim Reaper\t150\t") and post:find("\tROGUE\t")
    and post:find("\tPlayer%-1%-0001$") and #post <= 255 + 6, "the post: " .. tostring(post))
  -- a long note is cut to fit one message
  assert(B.post(T, "Grim Reaper", 150, string.rep("x", 200)))
  assert(#sent[#sent] - 6 <= 255, "too long: " .. #sent[#sent])
  B.post(T, "Grim Reaper", 150, "ganked me twice", 7, "ROGUE")
  -- tooltips
  local a, b = B.tooltipLines("mouseover")
  assert(a == "WANTED: 150g bounty" and b:find("Posted by Tester", 1, true), tostring(a) .. " / " .. tostring(b))
  local lines = {}
  local tip = { GetUnit = function() return "Grim", "mouseover" end, AddLine = function(_, l) lines[#lines + 1] = l end, Show = function() end }
  ns.kos.onTooltip(tip)
  local found = false
  for _, l in ipairs(lines) do if l == "WANTED: 150g bounty" then found = true end end
  assert(found, "not on the tooltip: " .. table.concat(lines, " / "))
  -- our own kill doesn't claim our own bounty
  assert(B.onKill("Grim Reaper", T) == nil and B.forTarget(T) == 150, "claimed our own bounty")
  -- Bob's bounty on them too: added up, a "new bounty" poster
  local now = time()
  local function from(who, guid, ...) return table.concat({ "H", "2.14.0", ... }, "\t") .. "\t" .. guid end
  local bob = "Player-1-0B0B"
  fire("CHAT_MSG_ADDON", "SpicyKS", from("Bob", bob, "+", "Spice Guild", T, "Grim Reaper", "100", tostring(now), tostring(now + 86400), "", "camped the |Hlink|h FP"), "GUILD", "Bob")
  total, list = B.forTarget(T)
  assert(total == 250 and #list == 2 and list[2].by == "Bob" and not list[2].note:find("|", 1, true), "Bob's bounty: " .. tostring(total))
  local toast = rawget(_G, "SpicyKillStreaksBounty")
  assert(toast and toast:IsShown() and toast.kind == "new", "no new bounty poster")
  assert(#B.board() == 1 and B.board()[1].total == 250, "the board")
  -- bad ones are turned down: too much gold, a bad GUID, another guild, a whisper, too few fields
  for _, m in ipairs({
    from("Eve", "Player-1-0E0E", "+", "Spice Guild", "Player-1-0C01", "Bad", "9999999", tostring(now), tostring(now + 86400), "", ""),
    from("Eve", "Player-1-0E0E", "+", "Spice Guild", "Player-1-0C01;x", "Bad", "10", tostring(now), tostring(now + 86400), "", ""),
    from("Eve", "Player-1-0E0E", "+", "Other Guild", "Player-1-0C01", "Bad", "10", tostring(now), tostring(now + 86400), "", ""),
    from("Eve", "Player-1-0E0E", "+", "Spice Guild", "Player-1-0C01", "Bad", "10", tostring(now), tostring(now + 99 * 86400), "", ""),
    from("Eve", "Player-1-0E0E", "+", "Spice Guild", "Player-1-0C01", "Bad"),
  }) do fire("CHAT_MSG_ADDON", "SpicyKS", m, "GUILD", "Eve") end
  fire("CHAT_MSG_ADDON", "SpicyKS", from("Eve", "Player-1-0E0E", "+", "Spice Guild", "Player-1-0C01", "Bad", "10", tostring(now), tostring(now + 86400), "", ""), "WHISPER", "Eve")
  assert(B.forTarget("Player-1-0C01") == nil, "a bad bounty got in")
  -- the radar tags them, shows the gold, and offers to raise ours
  ns.radar.seen[T] = { guid = T, name = "Grim Reaper", last = GetTime(), first = GetTime() }
  ns.radar.retag()
  assert(ns.radar.seen[T].tag == "WANTED", "radar tag " .. tostring(ns.radar.seen[T].tag))
  assert(ns.radar.bountyText(ns.radar.seen[T]):find("250g", 1, true), ns.radar.bountyText(ns.radar.seen[T]))
  local raise = false
  for _, it in ipairs(ns.radar.menuItems(ns.radar.seen[T])) do if it.text == "Raise my bounty" then raise = true end end
  assert(raise, "no Raise my bounty on the radar's menu")
  ns.radar.seen[T] = nil
  -- a sighting: once, then quiet for a while
  local shown = {}
  core.showText = function(t) shown[#shown + 1] = t end
  B.forgetSightings()
  fire("PLAYER_TARGET_CHANGED"); fire("PLAYER_TARGET_CHANGED")
  local n = 0
  for _, t in ipairs(shown) do if t:find("^WANTED: Grim Reaper %(60%) nearby! 250g bounty") then n = n + 1 end end
  assert(n == 1, "sightings: " .. n .. " " .. table.concat(shown, " / "))
  UnitExists, UnitIsPlayer, UnitCanAttack, UnitGUID, GetUnitName, UnitClass, C_ChatInfo.SendAddonMessage, core.showText = unpack(saved, 1, 8)
end)

step("bounties: the killing blow claims a guildmate's (the poster stamped), and a stale post gets the claim back", function()
  local B, core = ns.bounty, ns.core
  local T, bob = "Player-1-0B01", "Player-1-0B0B"
  local saved = C_ChatInfo.SendAddonMessage
  local sent = {}
  C_ChatInfo.SendAddonMessage = function(_, m, channel) sent[#sent + 1] = channel .. ":" .. m return 0 end
  local before = B.stats().claimed or 0
  local P = core.db().profile
  local savedGank = P.dogank
  P.dogank = false
  core.special.lastVictimGUID = T
  core.registerKill("Grim Reaper")
  core.special.lastVictimGUID = nil
  P.dogank = savedGank
  local claim
  for _, m in ipairs(sent) do if m:find("^GUILD:H\t[^\t]+\tC\tSpice Guild\tPlayer%-1%-0B01\tGrim Reaper\t100\t") then claim = m end end
  assert(claim, "no claim sent: " .. table.concat(sent, " / "))
  -- Bob's is claimed, ours stays up
  local total, list = B.forTarget(T)
  assert(total == 150 and #list == 1 and list[1].own, "after the claim: " .. tostring(total))
  local owed = B.ledger().owed[1]
  assert(owed and owed.from == "Bob" and owed.gold == 100 and owed.target == "Grim Reaper", "not owed by Bob")
  assert(B.stats().claimed == before + 1 and B.stats().best >= 100, "stats")
  runTimers()
  local toast = rawget(_G, "SpicyKillStreaksBounty")
  assert(toast.kind == "claimed" and toast:IsShown(), "no claimed poster")
  -- the stamp comes down, then coins, and the poster goes after a while
  for _ = 1, 20 do B.step(toast, 0.05) end
  assert(toast.slammed and toast.poster.stamp:IsShown(), "the stamp didn't come down")
  for _ = 1, 200 do B.step(toast, 0.05) end
  assert(not toast:IsShown(), "the poster stayed up")
  -- Bob comes back online with his old bounty: ignored, and we tell him it was claimed
  sent = {}
  local claimT = B.store().claims[T].t
  fire("CHAT_MSG_ADDON", "SpicyKS", table.concat({ "H", "2.14.0", "+", "Spice Guild", T, "Grim Reaper", "100", tostring(claimT - 60),
    tostring(claimT + 86400), "", "", bob }, "\t"), "GUILD", "Bob")
  runTimers()
  assert(B.forTarget(T) == 150, "a stale bounty came back")
  assert(#sent == 1 and sent[1]:find("\tC\t", 1, true), "the claim wasn't sent again: " .. table.concat(sent, " / "))
  C_ChatInfo.SendAddonMessage = saved
end)

step("bounties: a guildmate claims ours (we owe them), the mailbox fills it in, taking one down", function()
  local B, core = ns.bounty, ns.core
  local T, alice = "Player-1-0B01", "Player-1-0A0A"
  local saved = { C_ChatInfo.SendAddonMessage, MoneyInputFrame_SetCopper, MailFrameTab_OnClick }
  local sent = {}
  C_ChatInfo.SendAddonMessage = function(_, m, channel) sent[#sent + 1] = channel .. ":" .. m return 0 end
  fire("CHAT_MSG_ADDON", "SpicyKS", table.concat({ "H", "2.14.0", "C", "Spice Guild", T, "Grim Reaper", "150", tostring(time()), alice }, "\t"), "GUILD", "Alice")
  assert(B.forTarget(T) == nil, "our bounty is still up after Alice's claim")
  local owe = B.unpaid()
  assert(owe and owe.to == "Alice" and owe.gold == 150, "not owed to Alice")
  -- the same claim again changes nothing
  fire("CHAT_MSG_ADDON", "SpicyKS", table.concat({ "H", "2.14.0", "C", "Spice Guild", T, "Grim Reaper", "150", tostring(B.store().claims[T].t), alice }, "\t"), "GUILD", "Alice")
  local count = 0
  for _, e in ipairs(B.ledger().owe) do if e.to == "Alice" and not e.paid then count = count + 1 end end
  assert(count == 1, "owed twice")
  -- the page: posters, what's owed, the hunting tiles
  ns.ui.open(); ns.ui.show("bounty", true)
  -- at a mailbox: Pay bounty fills it in; Send marks it paid
  local mail = CreateFrame("Frame", "MailFrame")
  mail:Show()
  local copper
  MoneyInputFrame_SetCopper = function(_, v) copper = v end
  MailFrameTab_OnClick = function() end
  fire("MAIL_SHOW")
  local pay
  for _, f in ipairs(ALLFRAMES) do if f.__parent == mail and f.__scripts.OnClick and f:IsShown() then pay = f end end
  assert(pay, "no Pay bounty button at the mailbox")
  pay.__scripts.OnClick(pay)
  assert(SendMailNameEditBox:GetText() == "Alice" and SendMailSubjectEditBox:GetText() == "Bounty: Grim Reaper" and copper == 1500000,
    "the mail: " .. tostring(SendMailNameEditBox:GetText()) .. " " .. tostring(copper))
  fire("MAIL_SEND_SUCCESS")
  assert(owe.paid and not B.unpaid(), "not marked paid")
  fire("MAIL_CLOSED")
  -- take one down: a "-" to the guild
  assert(B.post(T, "Grim Reaper", 0, nil, 1))
  assert(B.forTarget(T) == 0, "a bounty for glory")
  sent = {}
  assert(B.withdraw(T) and B.forTarget(T) == nil, "not taken down")
  assert(sent[1] and sent[1]:find("\t%-\tSpice Guild\tPlayer%-1%-0B01\tPlayer%-1%-0001$"), tostring(sent[1]))
  -- Bob takes his down too
  local now = time()
  fire("CHAT_MSG_ADDON", "SpicyKS", table.concat({ "H", "2.14.0", "+", "Spice Guild", "Player-1-0C02", "Other", "20", tostring(now), tostring(now + 86400), "", "", "Player-1-0B0B" }, "\t"), "GUILD", "Bob")
  assert(B.forTarget("Player-1-0C02") == 20)
  fire("CHAT_MSG_ADDON", "SpicyKS", table.concat({ "H", "2.14.0", "-", "Spice Guild", "Player-1-0C02", "Player-1-0B0B" }, "\t"), "GUILD", "Bob")
  assert(B.forTarget("Player-1-0C02") == nil, "Bob's still up")
  -- at login: we ask, guildmates answer with theirs; and theirs end on time
  fire("CHAT_MSG_ADDON", "SpicyKS", table.concat({ "H", "2.14.0", "+", "Spice Guild", "Player-1-0C03", "Ends", "20", tostring(now), tostring(now + 5), "", "", "Player-1-0B0B" }, "\t"), "GUILD", "Bob")
  B.prune(now + 10)
  assert(B.forTarget("Player-1-0C03") == nil, "didn't end")
  assert(B.post("Player-1-0C04", "Answer", 5))
  sent = {}
  fire("CHAT_MSG_ADDON", "SpicyKS", table.concat({ "H", "2.14.0", "L", "Spice Guild", "Player-1-0B0B" }, "\t"), "GUILD", "Bob")
  runTimers(); runTimers()
  local answers = {}
  for _, m in ipairs(sent) do if m:find("^GUILD:H\t") then answers[#answers + 1] = m end end
  assert(#answers == 1 and answers[1]:find("\t%+\tSpice Guild\tPlayer%-1%-0C04\t"), "no answer: " .. table.concat(sent, " / "))
  B.withdraw("Player-1-0C04")
  -- a gank still claims it (the GUID waits with the gank's honor check)
  fire("CHAT_MSG_ADDON", "SpicyKS", table.concat({ "H", "2.14.0", "+", "Spice Guild", "Player-1-0C05", "Lowbie", "30", tostring(now + 1), tostring(now + 86400), "", "", "Player-1-0B0B" }, "\t"), "GUILD", "Bob")
  local P, sp = ns.core.db().profile, ns.core.special
  local savedGank, savedCand = P.dogank, sp.gankCandidate
  P.dogank, sp.gankCandidate = true, function() return true end
  sent = {}
  sp.lastVictimGUID = "Player-1-0C05"
  ns.core.registerKill("Lowbie")
  sp.lastVictimGUID = nil
  runTimers()
  P.dogank, sp.gankCandidate = savedGank, savedCand
  local gankClaim = false
  for _, m in ipairs(sent) do if m:find("\tC\tSpice Guild\tPlayer%-1%-0C05\t") then gankClaim = true end end
  assert(gankClaim and B.forTarget("Player-1-0C05") == nil, "a gank didn't claim it: " .. table.concat(sent, " / "))
  runTimers()
  -- switched off: nothing shows
  ns.core.db().profile.bounty.enabled = false
  assert(not B.on() and B.forTarget("Player-1-0B01") == nil)
  ns.core.db().profile.bounty.enabled = true
  -- samples, moving the poster
  B.sample("claimed"); B.sample("guildclaim"); B.sample("new"); B.sampleSighting()
  B.unlock(true); B.unlock(false); B.resetPlace()
  mail:Hide()
  C_ChatInfo.SendAddonMessage, MoneyInputFrame_SetCopper, MailFrameTab_OnClick = unpack(saved, 1, 3)
  ns.kos.remove("Player-1-0B01"); ns.kos.remove("Player-1-0C04")
end)
step("bounties: the claim history, who's paid, the hunters leaderboard, and claims heard again at login", function()
  local B, core = ns.bounty, ns.core
  local P = core.db().profile
  P.sync.shareguild, P.bounty.enabled = true, true
  B.loginAt = -100
  local s = B.store()
  s.history, s.list, s.claims = {}, {}, {}
  local ledger = B.ledger()
  ledger.owe, ledger.owed = {}, {}
  local saved = C_ChatInfo.SendAddonMessage
  local sent = {}
  C_ChatInfo.SendAddonMessage = function(_, m) sent[#sent + 1] = m return 0 end
  local now = time()
  local function msg(guid, ...) return table.concat({ "H", "2.14.0", ... }, "\t") .. "\t" .. guid end
  local bob, ann, T, U = "Player-1-0B0B", "Player-1-0A77", "Player-1-0D01", "Player-1-0D02"
  -- Bob and we put bounties on T; Ann claims them: the history has both posters, unpaid
  fire("CHAT_MSG_ADDON", "SpicyKS", msg(bob, "+", "Spice Guild", T, "Vex", "80", tostring(now - 60), tostring(now + 86400), "", ""), "GUILD", "Bob")
  assert(B.post(T, "Vex", 40))
  fire("CHAT_MSG_ADDON", "SpicyKS", msg(ann, "C", "Spice Guild", T, "Vex", "120", tostring(now)), "GUILD", "Ann")
  local h = B.findClaim(T, now)
  assert(h and h.hunter == "Ann" and h.gold == 120, "no history entry")
  local state, posters = B.claimState(h)
  assert(state == "unpaid" and #posters == 2 and posters[1].by == "Bob", "state " .. tostring(state) .. " posters " .. #posters)
  -- Bob pays Ann: part paid
  fire("CHAT_MSG_ADDON", "SpicyKS", msg(bob, "P", "Spice Guild", T, tostring(now), "80", "Ann"), "GUILD", "Bob")
  assert(B.claimState(h) == "part", "after Bob paid: " .. B.claimState(h))
  -- we pay ours (marked paid): a "P" to the guild, and the claim is paid
  local owe = B.unpaid()
  assert(owe and owe.to == "Ann" and owe.guid == T, "we don't owe Ann")
  sent = {}
  B.markPaid(owe)
  assert(sent[1] and sent[1]:find("^H\t[^\t]+\tP\tSpice Guild\tPlayer%-1%-0D01\t" .. now .. "\t40\tAnn\t"), tostring(sent[1]))
  assert(B.claimState(h) == "paid", "after we paid: " .. B.claimState(h))
  -- our own claim on U, Bob's bounty: Bob's payment clears what he owes us
  fire("CHAT_MSG_ADDON", "SpicyKS", msg(bob, "+", "Spice Guild", U, "Kor", "300", tostring(now - 30), tostring(now + 86400), "", ""), "GUILD", "Bob")
  assert(B.forTarget(U) == 300, "Bob's bounty on Kor: " .. tostring(B.forTarget(U)))
  local savedGank = P.dogank
  P.dogank = false
  core.special.lastVictimGUID = U
  core.registerKill("Kor")
  core.special.lastVictimGUID = nil
  P.dogank = savedGank
  runTimers()
  local mine
  for _, e in ipairs(s.history) do if e.target == U then mine = e end end
  assert(mine and mine.mine and mine.hunter == B.myName() and mine.gold == 300, "our claim isn't in the history")
  fire("CHAT_MSG_ADDON", "SpicyKS", msg(bob, "P", "Spice Guild", U, tostring(mine.t), "300", B.myName()), "GUILD", "Bob")
  assert(ledger.owed[1].paid, "Bob's payment didn't clear what he owes us")
  -- the leaderboard: us first (300g), then Ann (120g)
  local top = B.leaders()
  assert(#top == 2 and top[1].who == B.myName() and top[1].gold == 300 and top[2].who == "Ann", "leaders")
  assert(B.leadersLine():find("1. " .. B.myName(), 1, true), B.leadersLine())
  -- a guildmate logs in: we answer with our recent claim and our payment
  sent = {}
  fire("CHAT_MSG_ADDON", "SpicyKS", msg("Player-1-0E0E", "L", "Spice Guild"), "GUILD", "Eve")
  for _ = 1, 6 do runTimers() end
  local c, p = false, false
  for _, m in ipairs(sent) do
    if m:find("\tC\tSpice Guild\tPlayer%-1%-0D02\t") then c = true end
    if m:find("\tP\tSpice Guild\tPlayer%-1%-0D01\t") then p = true end
  end
  assert(c and p, "login answer: " .. table.concat(sent, " / "))
  -- an old claim heard at login comes in quietly (no poster), but goes in the history
  local toast = rawget(_G, "SpicyKillStreaksBounty")
  if toast then toast:Hide() end
  fire("CHAT_MSG_ADDON", "SpicyKS", msg(ann, "C", "Spice Guild", "Player-1-0D03", "Old", "10", tostring(now - 5 * 86400)), "GUILD", "Ann")
  assert(B.findClaim("Player-1-0D03", now - 5 * 86400), "an old claim wasn't kept")
  assert(not (toast and toast:IsShown()), "a poster for an old claim")
  -- the page shows it all
  ns.ui.open(); ns.ui.show("bounty", true)
  C_ChatInfo.SendAddonMessage = saved
  ns.kos.remove(T); ns.kos.remove(U)
end)
step("deaths: the zone or dungeon at the end of the chat line, and the sender can turn it off", function()
  local P = ns.core.db().profile
  local saved = { IsInInstance, GetInstanceInfo, GetRealZoneText, UnitIsDeadOrGhost, C_ChatInfo.SendAddonMessage, IsInGuild }
  assert(ns.core.defaults.profile.sync.sharezone == true, "saying where we die should be on by default")
  -- (the click-everything step above flips every switch, this one too)
  P.sync.shareguild, P.sync.guild.feed, P.sync.guild.deaths, P.sync.sharezone = true, true, true, true
  IsInGuild = function() return true end
  local bob = "Player-1-0Z02"
  local function lastLine(pattern)
    for i = #printed, 1, -1 do if printed[i]:find(pattern, 1, true) then return printed[i] end end
  end
  -- a friend on 3.1.0: the place before their GUID
  fire("CHAT_MSG_ADDON", "SpicyKS", table.concat({ "D", "3.1.0", "Zonebro", "0", "60", "60", "-", ":", "The Deadmines", bob }, "\t"), "GUILD", "Bob-Realm")
  local line = lastLine("Zonebro")
  assert(line and line:find(" in |cffffd100The Deadmines|r.", 1, true), tostring(line))
  -- an older version (no place), and one who turned it off (empty): the line as before
  fire("CHAT_MSG_ADDON", "SpicyKS", table.concat({ "D", "3.0.0", "Oldbro", "0", "60", "60", "-", ":", bob }, "\t"), "GUILD", "Bob-Realm")
  line = lastLine("Oldbro")
  assert(line and not line:find(" in ", 1, true) and line:find("|r.$"), tostring(line))
  fire("CHAT_MSG_ADDON", "SpicyKS", table.concat({ "D", "3.1.0", "Offbro", "0", "60", "60", "-", ":", "", bob }, "\t"), "GUILD", "Bob-Realm")
  line = lastLine("Offbro")
  assert(line and not line:find(" in ", 1, true), tostring(line))
  -- a pancake and a gank end with it too
  fire("CHAT_MSG_ADDON", "SpicyKS", table.concat({ "D", "3.1.0", ns.core.special.UNKNOWN_KILLER, "0", "60", "0", "-", ":", "Thousand Needles", bob }, "\t"), "GUILD", "Cat-Realm")
  line = lastLine("PANCAKED")
  assert(line and line:find("drowning in |cffffd100Thousand Needles|r.", 1, true), tostring(line))
  -- what we send: the dungeon's own name inside one, the zone outside, nothing when it's off
  local sent = {}
  C_ChatInfo.SendAddonMessage = function(_, m) sent[#sent + 1] = m return 0 end
  local dead = true
  UnitIsDeadOrGhost = function() return dead end
  local function die()
    dead = true
    fire("PLAYER_DEAD")
    for _ = 1, 6 do runTimers() end
    dead = false
    fire("PLAYER_ALIVE")
    for i = #sent, 1, -1 do if sent[i]:find("^D\t") then return sent[i] end end
  end
  local function fields(m) local t = {} for v in (m .. "\t"):gmatch("([^\t]*)\t") do t[#t + 1] = v end return t end
  IsInInstance = function() return true, "party" end
  GetInstanceInfo = function() return "The Deadmines", "party" end
  GetRealZoneText = function() return "Westfall" end
  local m = die()
  assert(m, "no D message sent: " .. table.concat(sent, " / "))
  local f = fields(m)
  assert(#f == 10 and f[9] == "The Deadmines" and f[10] == "Player-1-0001", m)
  sent = {}
  IsInInstance = function() return false, "none" end
  m = die()
  f = fields(assert(m, "no second D message"))
  assert(f[9] == "Westfall", m)
  sent = {}
  P.sync.sharezone = false
  m = die()
  f = fields(assert(m, "no third D message"))
  assert(#f == 10 and f[9] == "", m)
  P.sync.sharezone = true
  IsInInstance, GetInstanceInfo, GetRealZoneText, UnitIsDeadOrGhost, C_ChatInfo.SendAddonMessage, IsInGuild = unpack(saved)
end)
for _, e in ipairs(errors) do io.write("handler error: " .. e, "\n"); failed = true end
for _, l in ipairs(printed) do if l:find("failed") or l:find("Could not") then io.write("chat: ", l, "\n") end end
os.exit(failed and 1 or 0)
