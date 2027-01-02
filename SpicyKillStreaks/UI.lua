-- Spicy Kill Streaks: the settings window, the first-run setup and the minimap button.
--
-- Everything here talks to SpicyKillStreaks.lua through ns.core (see the bottom of that file).
-- All controls are drawn here (switches, dropdowns, sliders, text boxes, buttons) in the same
-- dark style as the setup. (WoW's Options > AddOns panel only has a button that opens this window.)
local ADDON, ns = ...

local ui = {}
ns.ui = ui

local function core() return ns.core end
local function db() return ns.core.db() end
local function P() return ns.core.db().profile end
local function S() return ns.core.special end
-- skin.native: controls being built for WoW's Settings > AddOns, in Blizzard's own style
-- (checkboxes, red panel buttons, radio buttons, gold headings) instead of the window's
local skin = { native = false }
local NATIVE_TEXT, NATIVE_MUTED = { 1, 1, 1 }, { 0.62, 0.62, 0.62 }

local WHITE = "Interface\\Buttons\\WHITE8X8"
local COLORS = {
	bg = { 0.086, 0.071, 0.059 },
	panel = { 0.125, 0.10, 0.085 },
	field = { 0.07, 0.06, 0.05 },
	border = { 0.29, 0.24, 0.20 },
	accent = { 0.91, 0.33, 0.16 },
	gold = { 0.95, 0.76, 0.31 },
	text = { 0.93, 0.90, 0.87 },
	muted = { 0.66, 0.61, 0.56 },
	on = { 0.35, 1, 0.48 },
	-- (the styles' own: a second and third accent for gradients, a deep red, the menu's ground, a
	-- picked tile, the header band)
	hot = { 0.91, 0.33, 0.16 },
	violet = { 0.69, 0.32, 0.87 },
	deep = { 0.66, 0.13, 0.08 },
	nav = { 0.07, 0.058, 0.048 },
	sel = { 0.17, 0.11, 0.09 },
	chrome = { 0.20, 0.07, 0.05 },
}
-- The Modern theme's styles (profile.uistyle; nil is the Original, the Modern look from before styles). Each has its colours (copied into
-- COLORS when picked, so every COLORS user follows) and how its pieces are drawn: band (the header),
-- nav (the picked page in the menu), card (the cards' look), button (primary buttons), glow (how much
-- of the soft glows shows, 0 none), depth ("glass", "carved" or none), edge (border width), shadow (a
-- hard offset shadow under raised panels), fonts (head: the window's name, title: card titles, label:
-- (labelFont) small caps labels and buttons, body: every other line, nil for WoW's own) and caps (titles in capitals).
-- light: dark text on light panels (Hot sauce label), so light text colours are turned to ST.ink.
local ST = {} -- (the styles' tables and helpers: one local, as the main chunk is near Lua's 200)
ST.FONTS = "Interface\\AddOns\\SpicyKillStreaks\\Media\\Fonts\\"
ST.STYLES = {
	original = {
		label = "Original", short = "Original", blurb = "Spicy Kill Streaks' own Modern look: flat and dark, Bangers headings.",
		band = "original", nav = "original", card = "original", button = "original", glow = 0, edge = 1, headScale = 1,
		head = "Bangers", labelFont = "BebasNeue", caps = false,
		colors = {
			bg = { 0.086, 0.071, 0.059 }, panel = { 0.125, 0.10, 0.085 }, field = { 0.07, 0.06, 0.05 },
			border = { 0.29, 0.24, 0.20 }, accent = { 0.91, 0.33, 0.16 }, gold = { 0.95, 0.76, 0.31 },
			text = { 0.93, 0.90, 0.87 }, muted = { 0.66, 0.61, 0.56 }, on = { 0.35, 1, 0.48 },
			hot = { 0.91, 0.33, 0.16 }, violet = { 0.69, 0.32, 0.87 }, deep = { 0.66, 0.13, 0.08 },
			nav = { 0.07, 0.058, 0.048 }, sel = { 0.17, 0.11, 0.09 }, chrome = { 0.20, 0.07, 0.05 },
		},
	},
	sauce = {
		label = "Hot sauce label", short = "Hot sauce", blurb = "A small-batch hot sauce label after dark: ink, cream, chilli red and slab type.",
		band = "sauce", nav = "ink", card = "sauce", button = "stamp", glow = 0, edge = 2, shadow = true, headScale = 0.78,
		head = "AlfaSlabOne", title = "AlfaSlabOne", titleSize = 17, labelFont = "BebasNeue", caps = true,
		colors = {
			bg = { 0.075, 0.055, 0.045 }, panel = { 0.13, 0.095, 0.075 }, field = { 0.06, 0.045, 0.035 },
			border = { 0.80, 0.70, 0.52 }, accent = { 0.86, 0.20, 0.14 }, gold = { 0.93, 0.70, 0.20 },
			text = { 0.95, 0.90, 0.79 }, muted = { 0.72, 0.62, 0.48 }, on = { 0.40, 0.85, 0.40 },
			hot = { 0.93, 0.70, 0.20 }, violet = { 0.86, 0.20, 0.14 }, deep = { 0.55, 0.10, 0.07 },
			nav = { 0.055, 0.04, 0.032 }, sel = { 0.30, 0.08, 0.06 }, chrome = { 0.945, 0.89, 0.77 },
		},
	},
	arcade = {
		label = "Synthwave arcade", short = "Synthwave", blurb = "A neon night drive: an indigo night sky with stars, orange and pink neon.",
		band = "arcade", nav = "neon", card = "arcade", button = "arcade", glow = 0.8, edge = 1, headScale = 1.25,
		head = "Teko", title = "Teko", titleSize = 24, labelFont = "Teko", caps = false, toggleTo = "hot", titleDY = -3,
		colors = {
			bg = { 0.055, 0.05, 0.13 }, panel = { 0.085, 0.075, 0.175 }, field = { 0.04, 0.035, 0.10 },
			border = { 0.25, 0.23, 0.48 }, accent = { 1, 0.48, 0.10 }, gold = { 1, 0.62, 0.18 },
			text = { 0.95, 0.94, 1 }, muted = { 0.68, 0.66, 0.86 }, on = { 0.30, 0.85, 1 },
			hot = { 1, 0.27, 0.62 }, violet = { 0.32, 0.47, 1 }, deep = { 0.62, 0.14, 0.42 },
			nav = { 0.035, 0.03, 0.085 }, sel = { 0.12, 0.11, 0.27 }, chrome = { 0.06, 0.05, 0.16 },
		},
	},
	hud = {
		label = "War room HUD", short = "War room", blurb = "An amber war-room terminal: monospaced readouts and corner brackets.",
		band = "hud", nav = "terminal", card = "hud", button = "terminal", glow = 0.35, edge = 1, headScale = 0.86,
		head = "ShareTechMono", title = "ShareTechMono", titleSize = 15, labelFont = "ShareTechMono", caps = true,
		body = "ShareTechMono", bodyScale = 0.96,
		colors = {
			bg = { 0.043, 0.039, 0.027 }, panel = { 0.062, 0.054, 0.032 }, field = { 0.025, 0.022, 0.012 },
			border = { 0.42, 0.29, 0 }, accent = { 1, 0.69, 0 }, gold = { 1, 0.79, 0.29 },
			text = { 1, 0.80, 0.42 }, muted = { 0.70, 0.52, 0.16 }, on = { 1, 0.69, 0 },
			hot = { 1, 0.23, 0.19 }, violet = { 1, 0.69, 0 }, deep = { 0.50, 0.33, 0 },
			nav = { 0.03, 0.027, 0.018 }, sel = { 0.20, 0.14, 0 }, chrome = { 0.043, 0.039, 0.027 },
		},
	},
	forged = {
		label = "Forged in Azeroth", short = "Forged", blurb = "Iron, carved stone and gold trim, with a blood-red banner for the page you're on.",
		band = "forged", nav = "banner", card = "forged", button = "forged", glow = 0.5, depth = "carved", edge = 2, headScale = 0.8,
		head = "CinzelDecorative", title = "CinzelDecorative", titleSize = 16, labelFont = "CinzelDecorative", caps = false,
		colors = {
			bg = { 0.067, 0.055, 0.047 }, panel = { 0.114, 0.098, 0.082 }, field = { 0.055, 0.047, 0.04 },
			border = { 0.30, 0.26, 0.21 }, accent = { 0.62, 0.15, 0.09 }, gold = { 0.91, 0.78, 0.43 },
			text = { 0.87, 0.80, 0.66 }, muted = { 0.66, 0.59, 0.46 }, on = { 0.55, 0.85, 0.40 },
			hot = { 0.79, 0.64, 0.29 }, violet = { 0.79, 0.64, 0.29 }, deep = { 0.35, 0.07, 0.05 },
			nav = { 0.05, 0.043, 0.036 }, sel = { 0.22, 0.10, 0.07 }, chrome = { 0.09, 0.078, 0.066 },
		},
	},
	veil = {
		label = "Veil", short = "Veil", blurb = "For immersion: a see-through window, WoW's own quest font in gold, and the world left in view.",
		band = "veil", nav = "veil", card = "veil", button = "veil", glow = 0, edge = 1, headScale = 0.9, veil = true, noOutline = true,
		head = "Fonts\\MORPHEUS.TTF", title = "Fonts\\MORPHEUS.TTF", titleSize = 22, caps = false,
		colors = {
			bg = { 0.03, 0.025, 0.035 }, panel = { 0.06, 0.05, 0.06 }, field = { 0.02, 0.018, 0.025 },
			border = { 0.55, 0.45, 0.26 }, accent = { 0.85, 0.66, 0.30 }, gold = { 1, 0.84, 0.48 },
			text = { 0.94, 0.91, 0.85 }, muted = { 0.76, 0.71, 0.62 }, on = { 0.55, 0.85, 0.45 },
			hot = { 1, 0.84, 0.48 }, violet = { 0.85, 0.66, 0.30 }, deep = { 0.45, 0.33, 0.12 },
			nav = { 0.02, 0.018, 0.025 }, sel = { 0.20, 0.16, 0.08 }, chrome = { 0.02, 0.018, 0.025 },
		},
	},
}
ST.ORDER = { "original", "sauce", "arcade", "hud", "forged", "veil" }
-- Each style's callouts (SpicyKillStreaks.lua SPECIAL.dressCallout, through ui.calloutLook): the font,
-- its size (scale), capitals, then the big lines (head: ranks, multikills, ASSIST!, deaths...) and the
-- rest (line): colour (or ramp: one a level, climbing with the streak), shadow { x, y, r, g, b, a },
-- what goes behind (deco: glow, shade, rules or strip, in decoColor), a prefix; a death's colour,
-- the sparkles' colours, quiet: no screen-edge flash. The Original has none: callouts as they were.
ST.STYLES.sauce.callout = {
	font = ST.FONTS .. "AlfaSlabOne.ttf", scale = 0.8, flags = "OUTLINE", upper = true,
	head = { color = { 0.95, 0.89, 0.77 }, shadow = { 3, -3, 0.78, 0.16, 0.12, 1 } },
	line = { color = { 0.10, 0.07, 0.06 }, flags = "", shadow = { 0, 0, 0, 0, 0, 0 }, deco = "strip", decoColor = { 0.95, 0.89, 0.77 } },
	death = { 0.80, 0.70, 0.52 }, spark = { { 0.86, 0.20, 0.14 }, { 0.95, 0.89, 0.77 }, { 0.93, 0.70, 0.20 } },
}
ST.STYLES.arcade.callout = {
	font = ST.FONTS .. "Teko.ttf", scale = 1.25, flags = "OUTLINE", upper = true,
	head = { ramp = { { 1, 0.31, 0.62 }, { 1, 0.36, 0.50 }, { 1, 0.42, 0.32 }, { 1, 0.48, 0.10 }, { 1, 0.58, 0.16 }, { 1, 0.70, 0.26 }, { 1, 0.82, 0.38 } },
		shadow = { 0, -2, 0.16, 0.04, 0.18, 1 }, deco = "glow", decoColor = { 1, 0.27, 0.62 }, decoAlpha = 0.5 },
	line = { color = { 1, 1, 1 }, shadow = { 0, -2, 0.16, 0.04, 0.18, 1 }, deco = "glow", decoColor = { 0.32, 0.47, 1 }, decoAlpha = 0.3 },
	death = { 0.45, 0.55, 1 }, spark = { { 1, 0.31, 0.62 }, { 1, 0.48, 0.10 }, { 1, 0.82, 0.38 }, { 0.32, 0.47, 1 } },
}
ST.STYLES.hud.callout = {
	font = ST.FONTS .. "ShareTechMono.ttf", scale = 0.9, flags = "OUTLINE", upper = true,
	head = { color = { 1, 0.80, 0.42 }, shadow = { 0, 0, 0, 0, 0, 0 }, deco = "rules", decoColor = { 1, 0.69, 0 }, decoAlpha = 0.9 },
	line = { color = { 1, 0.69, 0 }, prefix = "> ", shadow = { 1, -1, 0, 0, 0, 1 } },
	death = { 1, 0.23, 0.19 }, spark = { { 1, 0.69, 0 }, { 1, 0.80, 0.42 } },
}
ST.STYLES.forged.callout = {
	font = ST.FONTS .. "CinzelDecorative.ttf", scale = 0.85, flags = "OUTLINE",
	head = { color = { 0.91, 0.78, 0.43 }, shadow = { 0, -2, 0, 0, 0, 1 }, deco = "rules", decoColor = { 0.79, 0.64, 0.29 }, decoAlpha = 0.8, ruleH = 1 },
	line = { color = { 0.95, 0.87, 0.69 }, shadow = { 0, -2, 0, 0, 0, 1 } },
	death = { 0.75, 0.25, 0.18 }, spark = { { 0.91, 0.78, 0.43 }, { 0.79, 0.64, 0.29 } },
}
ST.STYLES.veil.callout = {
	font = "Fonts\\MORPHEUS.TTF", scale = 0.95, flags = "",
	head = { color = { 1, 0.84, 0.48 }, shadow = { 1, -2, 0, 0, 0, 1 }, deco = "shade", decoColor = { 0, 0, 0 }, decoAlpha = 0.5 },
	line = { color = { 0.94, 0.91, 0.85 }, shadow = { 1, -2, 0, 0, 0, 1 } },
	death = { 0.70, 0.68, 0.75 }, quiet = true, spark = { { 1, 0.84, 0.48 }, { 0.94, 0.91, 0.85 } },
}
local SKIN = {}
-- One of the style's fonts (by its key in STYLES: head, title, label, body), as a path, or nil
local function sfont(key)
	local name = SKIN[key]
	if name and name:find("\\", 1, true) then return name end -- (one of WoW's own, by its path)
	return name and (ST.FONTS .. name .. ".ttf") or nil
end
-- Copy the picked style's colours into COLORS (in place: everything holding a COLORS entry follows)
function ST.apply()
	if ST.swapped then return end -- (a light style's popup is being built in its popup colours)
	local ok, p = pcall(function() return ns.core.db().profile end)
	if ok and p and ST.STYLES[p.style] then
		-- (2.15 betas kept the style in profile.style, which is the Kill sounds choice: move it, and
		-- Kill sounds goes back to its default, a sound on every kill)
		p.uistyle, p.style = p.style ~= "original" and p.style or nil, "dota"
	end
	local key = ok and p and p.uistyle
	local pick = ST.STYLES[key] or ST.STYLES.original
	for k in pairs(SKIN) do SKIN[k] = nil end
	for k, v in pairs(pick) do SKIN[k] = v end
	SKIN.key = ST.STYLES[key] and key or "original"
	for k, c in pairs(SKIN.colors) do
		local into = COLORS[k]
		into[1], into[2], into[3] = c[1], c[2], c[3]
	end
end
for k, v in pairs(ST.STYLES.original) do SKIN[k] = v end
SKIN.key = "original"

-- New tags (3.0): a NEW pill beside the menu's new pages and on the cards for new features, for
-- players who updated from before 3.0 (not a new install: everything is new to them). A page's tag
-- goes once it has been opened (db.global.newSeen); all of them go from 3.2 on.
ST.NEW_SINCE, ST.NEW_UNTIL = "3.0.0", "3.2.0"
ST.NEW_PAGES = { heat = true, friends = true, bounty = true } -- (Sharing: team combos)
function ST.vbefore(a, b)
	local function parts(v)
		local x, y, z = tostring(v or ""):match("^(%d+)%.?(%d*)%.?(%d*)")
		return tonumber(x) or 0, tonumber(y) or 0, tonumber(z) or 0
	end
	local a1, a2, a3 = parts(a)
	local b1, b2, b3 = parts(b)
	if a1 ~= b1 then return a1 < b1 end
	if a2 ~= b2 then return a2 < b2 end
	return a3 < b3
end
function ST.newOn()
	local ok, g = pcall(function() return db().global end)
	if not (ok and g) or not ST.vbefore(core().VERSION, ST.NEW_UNTIL) then return false end
	if g.newTags == ST.NEW_SINCE then return true end
	-- (logging in after the update, before the login code has noted it: WoW's settings list is
	-- registered before then)
	return g.setup1Done and g.notesSeen ~= core().VERSION and ST.vbefore(g.notesSeen or "1", ST.NEW_SINCE) and true or false
end
function ST.isNew(id)
	if not (ST.NEW_PAGES[id] and ST.newOn()) then return false end
	local seen = db().global.newSeen
	return not (type(seen) == "table" and seen[id])
end
function ST.markSeen(id)
	if not ST.isNew(id) then return end
	local g = db().global
	if type(g.newSeen) ~= "table" then g.newSeen = {} end
	g.newSeen[id] = true
end
-- Each page's colour (its menu tile, and the strip and title icon on its cards)
local NAV_TINT = {
	home = { 0.95, 0.76, 0.31 }, announcer = { 0.91, 0.33, 0.16 }, sound = { 0.91, 0.33, 0.16 },
	screen = { 0.91, 0.33, 0.16 }, friends = { 0.37, 0.71, 1 }, kudos = { 1, 0.44, 0.68 }, board = { 0.95, 0.76, 0.31 },
	kos = { 1, 0.29, 0.29 }, bounty = { 1, 0.82, 0.2 }, war = { 1, 0.29, 0.29 }, extras = { 0.73, 0.55, 1 }, soundboard = { 0.73, 0.55, 1 },
	about = { 0.66, 0.61, 0.56 }, news = { 0.66, 0.61, 0.56 }, classic = { 0.91, 0.33, 0.16 },
	aid = { 1, 0.4, 0.3 }, healers = { 0.4, 1, 0.5 }, heat = { 1, 0.42, 0.12 }, radar = { 1, 0.55, 0.3 }, stats = { 1, 0.82, 0.3 }, records = { 1, 0.82, 0.3 }, challenges = { 0.91, 0.33, 0.16 },
}

-- ---------------------------------------------------------------------------------------------
-- Drawing helpers
-- ---------------------------------------------------------------------------------------------
-- The Classic WoW look for the popups (setup, What's new, Assists, match summary, war recap). While
-- one is built in it (inLook), paint gives WoW's dialog frame for the window and the tooltip edge for
-- panels and cards, text takes WoW's colours, buttons are Blizzard's (skin.native) and headings are
-- gold Friz instead of Bangers (headFont).
local DIALOG_BACKDROP = {
	bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background-Dark", edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
	tile = true, tileSize = 32, edgeSize = 32, insets = { left = 11, right = 11, top = 11, bottom = 11 },
}
local TOOLTIP_BACKDROP = {
	bgFile = "Interface\\Tooltips\\UI-Tooltip-Background", edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
	edgeSize = 16, insets = { left = 4, right = 4, top = 4, bottom = 4 },
}
local CLASSIC_GOLD, CLASSIC_EDGE = { 1, 0.82, 0 }, { 0.6, 0.6, 0.6 }

-- The styles' drawing pieces: soft gradients and glows over the flat colours.
-- fade(tex, "VERTICAL" | "HORIZONTAL", from, to): from is the bottom (vertical) or left end, { r, g, b, a }
local function fade(tex, orient, c1, c2)
	tex:SetColorTexture(1, 1, 1, 1)
	local ok = CreateColor and pcall(tex.SetGradient, tex, orient, CreateColor(c1[1], c1[2], c1[3], c1[4] or 1),
		CreateColor(c2[1], c2[2], c2[3], c2[4] or 1))
	if not ok then tex:SetColorTexture(c1[1], c1[2], c1[3], ((c1[4] or 1) + (c2[4] or 1)) / 2) end
end
-- One colour all over a texture that had a fade (SetColorTexture alone keeps the old gradient)
function ST.flat(tex, r, g, b, a)
	fade(tex, "HORIZONTAL", { r, g, b, a or 1 }, { r, g, b, a or 1 })
end
-- A soft round glow (the heat gauge's), tinted and added to what is under it
local function glow(parent, color, alpha, layer, sub)
	local t = parent:CreateTexture(nil, layer or "BACKGROUND", nil, sub or -8)
	t:SetTexture(ns.core.MEDIA .. "Heat\\glow")
	-- (each style shows its own share of the glow; on a light style none)
	local g = skin.classic and 1 or (SKIN.glow or 1)
	t:SetVertexColor(color[1], color[2], color[3], (alpha or 0.5) * g)
	t:SetBlendMode("ADD")
	if g <= 0 then t:Hide() t.Show = t.Hide t.SetShown = t.Hide end
	return t
end
-- A 1 px line that fades out towards its far end (a divider, the header's edge)
local function hairline(parent, color, alpha, layer)
	local t = parent:CreateTexture(nil, layer or "ARTWORK")
	t:SetHeight(1)
	fade(t, "HORIZONTAL", { color[1], color[2], color[3], alpha or 0.6 }, { color[1], color[2], color[3], 0 })
	return t
end
-- Depth on a painted frame: a light sheen down from the top edge and a 1 px highlight along it
-- (raised), or a shade under the top edge (inset, for fields). Made once per frame, then reused.
local function depth(frame, inset)
	local d = frame.emberDepth
	if not d then
		d = {}
		d.sheen = frame:CreateTexture(nil, "BACKGROUND", nil, 2)
		d.sheen:SetPoint("TOPLEFT", 1, -1)
		d.sheen:SetPoint("BOTTOMRIGHT", frame, "RIGHT", -1, 0)
		d.top = frame:CreateTexture(nil, "BORDER", nil, 7)
		d.top:SetPoint("TOPLEFT", 1, -1)
		d.top:SetPoint("TOPRIGHT", -1, -1)
		d.top:SetHeight(1)
		frame.emberDepth = d
	end
	if SKIN.depth ~= "glass" and SKIN.depth ~= "carved" then
		d.sheen:Hide()
		d.top:Hide()
		return
	end
	if SKIN.depth == "carved" then
		-- (Forged: carved in, the light catching the top edge, shadow pooling under it)
		fade(d.sheen, "VERTICAL", { 0, 0, 0, 0 }, { 0, 0, 0, inset and 0.45 or 0.30 })
		d.top:SetColorTexture(1, 0.85, 0.55, inset and 0.05 or 0.10)
	elseif inset then
		fade(d.sheen, "VERTICAL", { 0, 0, 0, 0 }, { 0, 0, 0, 0.35 })
		d.top:SetColorTexture(0, 0, 0, 0.5)
	else
		fade(d.sheen, "VERTICAL", { 1, 1, 1, 0 }, { 1, 1, 1, 0.05 })
		d.top:SetColorTexture(1, 1, 1, 0.08)
	end
	d.sheen:Show()
	d.top:Show()
end

local function paint(frame, color, alpha, border)
	if skin.classic then
		frame.classicLook = true
		if frame.emberDepth then frame.emberDepth.sheen:Hide() frame.emberDepth.top:Hide() end
		if color == COLORS.bg then
			frame:SetBackdrop(DIALOG_BACKDROP)
			frame:SetBackdropColor(1, 1, 1, 1)
			frame:SetBackdropBorderColor(1, 1, 1, 1)
		else
			frame:SetBackdrop(TOOLTIP_BACKDROP)
			frame:SetBackdropColor(0.03, 0.03, 0.07, 0.92 * (alpha or 1))
			local b = border == COLORS.accent and CLASSIC_GOLD or CLASSIC_EDGE
			frame:SetBackdropBorderColor(b[1], b[2], b[3], 1)
		end
		return
	end
	-- (a light style: a dark colour of the old palette, a popup's or a tile's, becomes a panel)
	if SKIN.light and not frame.keepDark and color ~= COLORS.bg and color[1] + color[2] + color[3] < 0.9 then
		color = COLORS.panel
	end
	local edge = (color == COLORS.bg or frame.flat) and 1 or (SKIN.edge or 1)
	frame:SetBackdrop({ bgFile = WHITE, edgeFile = WHITE, edgeSize = edge })
	-- (Veil: see-through, so the world shows behind the window, with faint edges)
	local ba = 1
	if SKIN.veil and not frame.keepDark then
		alpha = color == COLORS.bg and 0.80 or math.min(alpha or 0.97, color == COLORS.field and 0.55 or 0.40)
		ba = color == COLORS.bg and 0 or 0.45
	end
	frame:SetBackdropColor(color[1], color[2], color[3], alpha or 0.97)
	local b = border or COLORS.border
	frame:SetBackdropBorderColor(b[1], b[2], b[3], ba)
	-- (the window itself gets its own glows; a field is sunk in, anything else lifted a little)
	if color ~= COLORS.bg and not frame.flat then depth(frame, color == COLORS.field) end
	-- a hard offset shadow under raised panels (Hot sauce, Arcade): the strips it shows past the edge
	local raised = color ~= COLORS.bg and color ~= COLORS.field and not frame.flat
	if SKIN.shadow and raised and not frame.noShadow then
		if not frame.hardShadow then
			local r = frame:CreateTexture(nil, "BACKGROUND", nil, -8)
			r:SetPoint("TOPLEFT", frame, "TOPRIGHT", 0, -4)
			r:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", 4, -4)
			local u = frame:CreateTexture(nil, "BACKGROUND", nil, -8)
			u:SetPoint("TOPLEFT", frame, "BOTTOMLEFT", 4, 0)
			u:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", 0, -4)
			frame.hardShadow = { r, u }
		end
		local c = SKIN.light and COLORS.border or COLORS.accent
		for _, t in ipairs(frame.hardShadow) do t:SetColorTexture(c[1], c[2], c[3], 1) t:Show() end
	elseif frame.hardShadow then
		for _, t in ipairs(frame.hardShadow) do t:Hide() end
	end
end

-- On a light style (Hot sauce label) a font string turns light colours to ink, in SetTextColor and in
-- the |c codes of its text, so lines written for the dark styles still read. ST.ink.off: leave it be
-- (text over the live preview's dark stage).
ST.ink = { off = false }
function ST.ink.color(r, g, b)
	local lum = 0.3 * r + 0.59 * g + 0.11 * b
	if lum > 0.82 then return 0.10, 0.07, 0.06 end
	if lum > 0.48 then return r * 0.55, g * 0.5, b * 0.5 end
	return r, g, b
end
function ST.ink.codes(t)
	if type(t) ~= "string" or not t:find("|c", 1, true) then return t end
	return (t:gsub("|c(%x%x)(%x%x)(%x%x)(%x%x)", function(a, r, g, b)
		local R, G, B = ST.ink.color(tonumber(r, 16) / 255, tonumber(g, 16) / 255, tonumber(b, 16) / 255)
		return string.format("|c%s%02x%02x%02x", a, math.floor(R * 255 + 0.5), math.floor(G * 255 + 0.5), math.floor(B * 255 + 0.5))
	end))
end
-- Capitals, keeping |c colour codes and |r working
function ST.upper(t)
	if type(t) ~= "string" then return t end
	return (string.upper(t):gsub("|C(%x%x%x%x%x%x%x%x)", "|c%1"):gsub("|R", "|r"):gsub("|T(.-)|T", "|T%1|t"))
end
-- Set a colour as given, past an inked string's remap (a raw method only on inked strings: rawget,
-- as a missing method is nil in WoW)
function ST.raw(fs, r, g, b, a)
	local f = rawget(fs, "SetRawTextColor") or fs.SetTextColor
	return f(fs, r, g, b, a)
end
function ST.ink.apply(fs)
	if fs.inked then return end
	fs.inked = true
	local setText, setColor = fs.SetText, fs.SetTextColor
	fs.SetRawTextColor = setColor
	if setText then fs.SetText = function(self, t, ...) return setText(self, ST.ink.codes(t), ...) end end
	if setColor then
		fs.SetTextColor = function(self, r, g, b, a)
			if type(r) == "number" and type(g) == "number" and type(b) == "number" then r, g, b = ST.ink.color(r, g, b) end
			return setColor(self, r, g, b, a)
		end
	end
end
local function font(fs, size, flags, path)
	local modern = not skin.native and not skin.classic
	if not path and modern and SKIN.body then
		path, size = sfont("body"), math.floor(size * (SKIN.bodyScale or 1) + 0.5)
	end
	fs:SetFont(path or STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF", size, flags or "")
	-- (a font the client hasn't got leaves the text unseen: WoW's own instead)
	if path and fs.GetFont and not fs:GetFont() then fs:SetFont(STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF", size, flags or "") end
	if modern and SKIN.light and not ST.ink.off then ST.ink.apply(fs) end
end

local function text(parent, size, color, layer)
	local fs = parent:CreateFontString(nil, layer or "OVERLAY")
	font(fs, size)
	local c = color or COLORS.text
	if skin.native then
		if c == COLORS.text then c = NATIVE_TEXT elseif c == COLORS.muted then c = NATIVE_MUTED end
	end
	if skin.classic and c == COLORS.gold then c = CLASSIC_GOLD end
	fs:SetTextColor(c[1], c[2], c[3])
	fs:SetJustifyH("LEFT")
	return fs
end
-- The NEW pill, drawn in the style's look: an orange tab (Original), a cream label tab with ink
-- letters (Hot sauce), a pink neon tab (Synthwave), a red [NEW] readout (War room), gold on a
-- blood-red plate with a gold edge (Forged), a gold hairline box (Veil). In WoW's settings it's just the word, in orange.
ST.NEW_TEXT = "|cffff8a4aNEW|r"
function ST.newPill(parent)
	local p = CreateFrame("Frame", nil, parent)
	p.bg = p:CreateTexture(nil, "ARTWORK")
	p.bg:SetAllPoints()
	p.text = p:CreateFontString(nil, "OVERLAY")
	p.text:SetPoint("CENTER", 0, 0)
	local kind = SKIN.nav
	local label, size, fontPath = "NEW", 11, sfont("labelFont")
	local bg, fg
	if kind == "ink" then
		bg, fg, size = COLORS.chrome, COLORS.bg, 13
	elseif kind == "neon" then
		bg, fg, size = COLORS.hot, { 1, 1, 1 }, 15
	elseif kind == "terminal" then
		bg, fg, label, size = nil, COLORS.hot, "[NEW]", 11
	elseif kind == "banner" then
		bg, fg, size, label = COLORS.deep, COLORS.gold, 9, "New"
	elseif kind == "veil" then
		bg, fg, size, label = nil, COLORS.gold, 10, "NEW"
	else
		bg, fg, size = COLORS.accent, { 1, 1, 1 }, 12
	end
	font(p.text, size, "", fontPath)
	ST.raw(p.text, fg[1], fg[2], fg[3])
	p.text:SetText(label)
	if bg then p.bg:SetColorTexture(bg[1], bg[2], bg[3], 1) else p.bg:SetColorTexture(0, 0, 0, 0) end
	if kind == "banner" or kind == "ink" or kind == "veil" then
		-- (a thin edge: gold trim on the plate, chilli red round the label, a gold hairline box for Veil)
		local c = (kind == "banner" or kind == "veil") and COLORS.gold or COLORS.accent
		for _, side in ipairs({ { "TOPLEFT", "TOPRIGHT", true }, { "BOTTOMLEFT", "BOTTOMRIGHT", true },
			{ "TOPLEFT", "BOTTOMLEFT", false }, { "TOPRIGHT", "BOTTOMRIGHT", false } }) do
			local e = p:CreateTexture(nil, "OVERLAY")
			e:SetColorTexture(c[1], c[2], c[3], 1)
			e:SetPoint(side[1])
			e:SetPoint(side[2])
			if side[3] then e:SetHeight(1) else e:SetWidth(1) end
		end
	end
	local w = math.floor((p.text:GetStringWidth() or 20) + ((bg or kind == "veil") and 10 or 0) + 0.5)
	p:SetSize(math.max(w, bg and 26 or 20), kind == "neon" and 16 or 15)
	return p
end

local function gradient(tex, r1, g1, b1, r2, g2, b2)
	tex:SetColorTexture(1, 1, 1, 1)
	local ok = CreateColor and pcall(tex.SetGradient, tex, "HORIZONTAL", CreateColor(r1, g1, b1, 1), CreateColor(r2, g2, b2, 1))
	if not ok then ok = pcall(tex.SetGradient, tex, "HORIZONTAL", r1, g1, b1, r2, g2, b2) end
	if not ok then tex:SetColorTexture(r1, g1, b1, 1) end
end

-- A flat button. kind: "primary" (orange), "secondary" (dark, bordered) or "ghost" (text only)
local function nativeButton(parent, label, onClick, width, height)
	local b = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
	b.text = b:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	b.text:SetPoint("CENTER", 0, 1)
	b.text:SetText(label)
	b:SetSize(width or math.max(90, (b.text:GetStringWidth() or 60) + 28), math.min(height or 22, 24))
	b:SetScript("OnClick", onClick)
	function b:SetLabel(t) self.text:SetText(t) end
	-- (the window's code marks the picked button by its border: here it stays lit)
	function b:SetBackdropBorderColor(r, g)
		if r == COLORS.accent[1] and g == COLORS.accent[2] then self:LockHighlight() else self:UnlockHighlight() end
	end
	function b:SetBackdropColor() end
	return b
end

local function makeButton(parent, label, onClick, kind, width, height)
	if skin.native and kind ~= "ghost" then return nativeButton(parent, label, onClick, width, height) end
	local b = CreateFrame("Button", nil, parent, "BackdropTemplate")
	kind = kind or "secondary"
	b.text = text(b, 13, kind == "ghost" and COLORS.gold or COLORS.text)
	b.text:SetPoint("CENTER")
	b.text:SetJustifyH("CENTER")
	local styled = not skin.classic and SKIN.button ~= "original" and kind ~= "ghost"
	if styled then
		-- (the style's label font, in capitals where it has them)
		font(b.text, SKIN.button == "forged" and 12 or (SKIN.button == "stamp" and 15 or 13), "", sfont("labelFont"))
		b.caps = SKIN.caps
	end
	b.text:SetText(b.caps and type(label) == "string" and ST.upper(label) or label)
	if kind == "primary" and styled then
		-- stamp (label): chilli red, an ink edge and a hard ink shadow; arcade: magenta with a yellow
		-- shadow; terminal: solid amber, dark text; forged: blood red in a gold edge
		local k = SKIN.button
		b.noShadow = k == "terminal" or k == "forged" or k == "veil"
		paint(b, COLORS.accent, 1, k == "forged" and COLORS.gold or COLORS.border)
		if k == "arcade" then
			-- (neon: pink into orange, with a glow round it)
			b:SetBackdropBorderColor(1, 0.72, 0.40, 1)
			local fill = b:CreateTexture(nil, "BACKGROUND", nil, 1)
			fill:SetPoint("TOPLEFT", 1, -1)
			fill:SetPoint("BOTTOMRIGHT", -1, 1)
			fade(fill, "HORIZONTAL", { COLORS.hot[1], COLORS.hot[2], COLORS.hot[3], 1 }, { COLORS.accent[1], COLORS.accent[2], COLORS.accent[3], 1 })
			local aura = glow(b, COLORS.hot, 0.45)
			aura:SetPoint("TOPLEFT", -14, 12)
			aura:SetPoint("BOTTOMRIGHT", 14, -12)
		end
		local raw = ST.raw
		if k == "veil" then
			-- (gold leaf, lit from above, with dark text)
			b:SetBackdropBorderColor(0.54, 0.39, 0.13, 1)
			local fill = b:CreateTexture(nil, "BACKGROUND", nil, 1)
			fill:SetPoint("TOPLEFT", 1, -1)
			fill:SetPoint("BOTTOMRIGHT", -1, 1)
			fade(fill, "VERTICAL", { 0.79, 0.60, 0.23, 1 }, { 1, 0.84, 0.48, 1 })
			b.text:SetShadowOffset(0, 0)
		end
		local on = ({ stamp = COLORS.text, arcade = { 1, 1, 1 }, terminal = COLORS.bg, forged = { 1, 0.92, 0.75 }, veil = { 0.11, 0.08, 0.02 } })[k] or { 1, 1, 1 }
		raw(b.text, on[1], on[2], on[3])
		if k == "arcade" then ST.outlined(b.text, 13) end
		if k == "forged" then
			local fill = b:CreateTexture(nil, "BACKGROUND", nil, 1)
			fill:SetPoint("TOPLEFT", 2, -2)
			fill:SetPoint("BOTTOMRIGHT", -2, 2)
			fade(fill, "VERTICAL", { 0.30, 0.05, 0.03, 1 }, { 0.62, 0.15, 0.09, 1 })
		end
	elseif kind == "secondary" and styled then
		paint(b, SKIN.light and COLORS.field or COLORS.panel, 1, SKIN.button == "arcade" and COLORS.accent or COLORS.border)
		if SKIN.button == "arcade" then b:SetBackdropColor(COLORS.field[1], COLORS.field[2], COLORS.field[3], 1) end
		if SKIN.button == "terminal" then b:SetBackdropColor(COLORS.field[1], COLORS.field[2], COLORS.field[3], 1) end
	elseif kind == "primary" then
		paint(b, { 0.76, 0.27, 0.12 }, 1, COLORS.accent)
	elseif kind == "secondary" then
		paint(b, { 0.17, 0.135, 0.115 }, 1, { 0.38, 0.31, 0.26 })
	end
	local hl = b:CreateTexture(nil, "HIGHLIGHT")
	hl:SetPoint("TOPLEFT", 1, -1)
	hl:SetPoint("BOTTOMRIGHT", -1, 1)
	if not styled then
		hl:SetColorTexture(1, 1, 1, kind == "ghost" and 0.04 or 0.08)
	else
		fade(hl, "VERTICAL", { 1, 1, 1, 0.02 }, { 1, 1, 1, kind == "primary" and 0.16 or 0.09 })
	end
	b:SetSize(width or math.max(90, (b.text:GetStringWidth() or 60) + 32), height or 30)
	b:SetScript("OnClick", onClick)
	function b:SetLabel(t) self.text:SetText(self.caps and type(t) == "string" and ST.upper(t) or t) end
	return b
end

-- A small "x" close button
local function makeClose(parent, onClick)
	local b = CreateFrame("Button", nil, parent)
	b:SetSize(28, 28)
	b.text = text(b, 18, COLORS.muted)
	b.text:SetPoint("CENTER", 0, 1)
	b.text:SetText("x")
	b:SetScript("OnEnter", function() b.text:SetTextColor(1, 1, 1) end)
	b:SetScript("OnLeave", function() b.text:SetTextColor(COLORS.muted[1], COLORS.muted[2], COLORS.muted[3]) end)
	b:SetScript("OnClick", onClick)
	return b
end

-- Run fn (with its arguments) with the Classic WoW look on or off, then put the skin back
local function inLook(classic, fn, ...)
	local native, was = skin.native, skin.classic
	skin.native, skin.classic = classic and true or native, classic and true or false
	-- (a light style's popups are dark, in its popup colours: their text is WoW's light templates)
	local swapped
	if not classic and SKIN.popup then
		swapped = {}
		for k, c in pairs(SKIN.popup) do
			swapped[k] = { COLORS[k][1], COLORS[k][2], COLORS[k][3] }
			COLORS[k][1], COLORS[k][2], COLORS[k][3] = c[1], c[2], c[3]
		end
		SKIN.light, SKIN.shadow = false, false
		ST.swapped = true
	end
	local res = { pcall(fn, ...) }
	if swapped then
		ST.swapped = nil
		for k, c in pairs(swapped) do COLORS[k][1], COLORS[k][2], COLORS[k][3] = c[1], c[2], c[3] end
		SKIN.light, SKIN.shadow = ST.STYLES[SKIN.key].light, ST.STYLES[SKIN.key].shadow
	end
	skin.native, skin.classic = native, was
	if not res[1] then error(res[2], 0) end
	return unpack(res, 2)
end

-- A heading: Bangers with an outline, or (Classic WoW) WoW's gold Friz with a shadow, a bit smaller
local function headFont(fs, size, path, color)
	if skin.classic then
		font(fs, math.floor(size * 0.66 + 0.5), "")
		local c = color or CLASSIC_GOLD
		fs:SetTextColor(c[1], c[2], c[3])
		fs:SetShadowOffset(1, -1)
		if fs.SetShadowColor then fs:SetShadowColor(0, 0, 0, 1) end
	else
		-- (a style with its own heading font draws Bangers headings in it)
		local bangers = core().fonts and core().fonts.bangers and core().fonts.bangers.path
		if path == bangers and SKIN.head ~= "Bangers" then
			path, size = sfont("head"), math.floor(size * (SKIN.headScale or 1) + 0.5)
		end
		font(fs, size, (SKIN.light or SKIN.key == "sauce" or SKIN.noOutline) and "" or "OUTLINE", path)
		if color then fs:SetTextColor(color[1], color[2], color[3]) end
	end
end

-- A round texture (a circle mask over a flat colour); square where the client has no masks
local CIRCLE = "Interface\\CHARACTERFRAME\\TempPortraitAlphaMask"
local function circle(parent, size, layer)
	local t = parent:CreateTexture(nil, layer or "ARTWORK")
	t:SetSize(size, size)
	t:SetColorTexture(1, 1, 1, 1)
	if parent.CreateMaskTexture then
		pcall(function()
			local mask = parent:CreateMaskTexture()
			mask:SetTexture(CIRCLE, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
			mask:SetAllPoints(t)
			t:AddMaskTexture(mask)
		end)
	end
	return t
end

-- The header band (the window's and the popups'): the Original's gradient from deep red to plum and
-- its orange-to-violet line under it, or another style's (ST.band). Returns the band.
local function emberBand(f, height)
	if SKIN.band ~= "original" then return ST.band(f, height) end
	local band = f:CreateTexture(nil, "BORDER")
	band:SetPoint("TOPLEFT", 1, -1)
	band:SetPoint("TOPRIGHT", -1, -1)
	band:SetHeight(height)
	gradient(band, 0.20, 0.07, 0.05, 0.13, 0.06, 0.16)
	local line = f:CreateTexture(nil, "ARTWORK")
	line:SetPoint("TOPLEFT", band, "BOTTOMLEFT")
	line:SetPoint("TOPRIGHT", band, "BOTTOMRIGHT")
	line:SetHeight(2)
	gradient(line, COLORS.accent[1], COLORS.accent[2], COLORS.accent[3], 0.69, 0.32, 0.87)
	return band
end

-- The other styles' header bands: the band, and the rule under it
function ST.band(f, height)
	local kind = SKIN.band
	local c = COLORS.chrome
	local band = f:CreateTexture(nil, "BORDER")
	band:SetPoint("TOPLEFT", 1, -1)
	band:SetPoint("TOPRIGHT", -1, -1)
	band:SetHeight(height)
	band:SetColorTexture(c[1], c[2], c[3], 1)
	local function line(y, h, col, a)
		local t = f:CreateTexture(nil, "ARTWORK")
		t:SetPoint("TOPLEFT", band, "BOTTOMLEFT", 0, -y)
		t:SetPoint("TOPRIGHT", band, "BOTTOMRIGHT", 0, -y)
		t:SetHeight(h)
		t:SetColorTexture(col[1], col[2], col[3], a or 1)
		return t
	end
	if kind == "sauce" then
		-- a label's double rule: thick ink, a gap, thin ink, and a red pinstripe under
		line(0, 3, COLORS.border)
		line(5, 1, COLORS.border)
		line(8, 1, COLORS.accent)
	elseif kind == "arcade" then
		-- a night sky: indigo at the top warming to a purple dusk at the horizon, a few stars, a
		-- pink glow along the horizon, and a neon edge (blue, pink, orange)
		fade(band, "VERTICAL", { 0.26, 0.09, 0.30, 1 }, { c[1], c[2], c[3], 1 })
		local stars = { { 0.08, 0.30 }, { 0.17, 0.72 }, { 0.29, 0.20 }, { 0.36, 0.55 }, { 0.47, 0.18 }, { 0.55, 0.62 },
			{ 0.66, 0.28 }, { 0.74, 0.70 }, { 0.83, 0.16 }, { 0.92, 0.45 }, { 0.97, 0.78 }, { 0.42, 0.82 } }
		-- The stars twinkle, and embers drift up off the neon edge and fade: WoW's own animations
		-- (no code runs each frame), playing only while the window or popup is shown
		band.anims = {}
		local function animate(tex, build)
			if not tex.CreateAnimationGroup then return end
			local ok, g = pcall(tex.CreateAnimationGroup, tex)
			if ok and g then build(g) band.anims[#band.anims + 1] = g end
		end
		band.stars = {}
		for n, st in ipairs(stars) do
			local d = f:CreateTexture(nil, "BORDER", nil, 1)
			d:SetSize(n % 3 == 0 and 2 or 1, n % 3 == 0 and 2 or 1)
			d:SetColorTexture(1, 1, 1, n % 2 == 0 and 0.8 or 0.55)
			d:SetPoint("CENTER", band, "LEFT", 0, 0)
			d.rel = st
			band.stars[#band.stars + 1] = d
			animate(d, function(g)
				g:SetLooping("BOUNCE")
				local a = g:CreateAnimation("Alpha")
				a:SetFromAlpha(1)
				a:SetToAlpha(0.2)
				a:SetDuration(1.4 + (n * 0.37) % 1.6)
				a:SetStartDelay((n * 0.53) % 1.2)
				a:SetSmoothing("IN_OUT")
			end)
		end
		local glowTex = core().MEDIA .. "Heat\\glow"
		band.embers = {}
		local EMBERS = 14
		for n = 1, EMBERS do
			local e = f:CreateTexture(nil, "BORDER", nil, 4)
			local size = 4 + (n % 3) * 2
			e:SetSize(size, size)
			e:SetTexture(glowTex)
			e:SetBlendMode("ADD")
			local col = n % 3 == 0 and COLORS.gold or (n % 2 == 0 and COLORS.hot or COLORS.accent)
			e:SetVertexColor(col[1], col[2], col[3], 1)
			e:SetAlpha(0)
			e.rel = { ((n * 0.618) % 1) * 0.94 + 0.03 }
			e:SetPoint("CENTER", band, "BOTTOMLEFT", 0, 0)
			band.embers[n] = e
			animate(e, function(g)
				g:SetLooping("REPEAT")
				local life = 2.6 + (n * 0.41) % 1.8
				local delay = (n * 0.77) % 3.4
				local up = g:CreateAnimation("Translation")
				up:SetOffset(((n % 5) - 2) * 4, height * (0.55 + (n % 4) * 0.08))
				up:SetDuration(life)
				up:SetStartDelay(delay)
				up:SetSmoothing("OUT")
				local fadeIn = g:CreateAnimation("Alpha")
				fadeIn:SetFromAlpha(0)
				fadeIn:SetToAlpha(0.85)
				fadeIn:SetDuration(life * 0.25)
				fadeIn:SetStartDelay(delay)
				local fadeOut = g:CreateAnimation("Alpha")
				fadeOut:SetFromAlpha(0.85)
				fadeOut:SetToAlpha(0)
				fadeOut:SetDuration(life * 0.75)
				fadeOut:SetStartDelay(delay + life * 0.25)
			end)
		end
		-- (the stars and embers spread across the band once it has a width)
		local function spread()
			local w = band:GetWidth() or 0
			if w <= 0 then return end
			for _, d in ipairs(band.stars) do
				d:ClearAllPoints()
				d:SetPoint("CENTER", band, "TOPLEFT", w * d.rel[1], -height * d.rel[2] * 0.8)
			end
			for _, e in ipairs(band.embers) do
				e:ClearAllPoints()
				e:SetPoint("CENTER", band, "BOTTOMLEFT", w * e.rel[1], 2)
			end
		end
		spread()
		if C_Timer and C_Timer.After then C_Timer.After(0, spread) end
		local function play() for _, g in ipairs(band.anims) do g:Play() end end
		local function stop() for _, g in ipairs(band.anims) do g:Stop() end end
		if f.HookScript then
			f:HookScript("OnShow", function() spread() play() end)
			f:HookScript("OnHide", stop)
		end
		if f.IsShown and f:IsShown() then play() end
		local horizon = f:CreateTexture(nil, "BORDER", nil, 2)
		horizon:SetPoint("BOTTOMLEFT", band, "BOTTOMLEFT")
		horizon:SetPoint("BOTTOMRIGHT", band, "BOTTOMRIGHT")
		horizon:SetHeight(math.floor(height * 0.45))
		fade(horizon, "VERTICAL", { COLORS.hot[1], COLORS.hot[2], COLORS.hot[3], 0.22 }, { COLORS.hot[1], COLORS.hot[2], COLORS.hot[3], 0 })
		local left = line(0, 2, COLORS.violet)
		left:SetPoint("TOPRIGHT", band, "BOTTOM", 0, 0)
		gradient(left, COLORS.violet[1], COLORS.violet[2], COLORS.violet[3], COLORS.hot[1], COLORS.hot[2], COLORS.hot[3])
		local right = line(0, 2, COLORS.hot)
		right:SetPoint("TOPLEFT", band, "BOTTOM", 0, 0)
		gradient(right, COLORS.hot[1], COLORS.hot[2], COLORS.hot[3], COLORS.accent[1], COLORS.accent[2], COLORS.accent[3])
		local spill = f:CreateTexture(nil, "BORDER", nil, 6)
		spill:SetPoint("TOPLEFT", band, "BOTTOMLEFT", 0, -2)
		spill:SetPoint("TOPRIGHT", band, "BOTTOMRIGHT", 0, -2)
		spill:SetHeight(18)
		fade(spill, "VERTICAL", { COLORS.hot[1], COLORS.hot[2], COLORS.hot[3], 0 }, { COLORS.hot[1], COLORS.hot[2], COLORS.hot[3], 0.14 })
	elseif kind == "veil" then
		-- no band: the name over the world, and a gold line under it, brightest in the middle
		band:SetColorTexture(0, 0, 0, 0)
		local a = line(0, 1, COLORS.gold)
		a:SetPoint("TOPRIGHT", band, "BOTTOM", 0, 0)
		fade(a, "HORIZONTAL", { COLORS.gold[1], COLORS.gold[2], COLORS.gold[3], 0 }, { COLORS.gold[1], COLORS.gold[2], COLORS.gold[3], 0.55 })
		local b = line(0, 1, COLORS.gold)
		b:SetPoint("TOPLEFT", band, "BOTTOM", 0, 0)
		fade(b, "HORIZONTAL", { COLORS.gold[1], COLORS.gold[2], COLORS.gold[3], 0.55 }, { COLORS.gold[1], COLORS.gold[2], COLORS.gold[3], 0 })
	elseif kind == "hud" then
		-- a hairline of amber, and a faint second one under it
		line(0, 1, COLORS.accent, 0.9)
		line(3, 1, COLORS.accent, 0.25)
	elseif kind == "forged" then
		-- iron: a dark seam, a lit ridge, another seam, and a thin gold trim
		line(0, 2, { 0, 0, 0 }, 0.9)
		line(2, 2, { 0.43, 0.38, 0.32 })
		line(4, 1, { 0, 0, 0 }, 0.9)
		line(6, 1, COLORS.gold, 0.55)
		local sheen = f:CreateTexture(nil, "BORDER", nil, 1)
		sheen:SetAllPoints(band)
		fade(sheen, "VERTICAL", { 0, 0, 0, 0.35 }, { 1, 0.9, 0.7, 0.06 })
	end
	return band
end

-- A big title in the style's way: its colour and shadow (the Original: as it was, white Bangers)
-- (onBand: on the header band, which is cream on the label, so the title is ink there)
function ST.title(fs, onBand)
	local k = SKIN.band
	if k == "sauce" then
		local raw = rawget(fs, "SetRawTextColor") or fs.SetTextColor
		local c = onBand and { 0.10, 0.07, 0.06 } or COLORS.text
		raw(fs, c[1], c[2], c[3])
		fs:SetShadowOffset(2, -2)
		if fs.SetShadowColor then fs:SetShadowColor(COLORS.accent[1], COLORS.accent[2], COLORS.accent[3], 1) end
	elseif k == "arcade" then
		fs:SetTextColor(1, 1, 1)
		fs:SetShadowOffset(0, -2)
		if fs.SetShadowColor then fs:SetShadowColor(COLORS.hot[1] * 0.6, COLORS.hot[2] * 0.4, COLORS.hot[3] * 0.6, 0.9) end
	elseif k == "hud" then
		fs:SetTextColor(COLORS.gold[1], COLORS.gold[2], COLORS.gold[3])
		fs:SetShadowOffset(0, 0)
	elseif k == "veil" then
		fs:SetTextColor(COLORS.gold[1], COLORS.gold[2], COLORS.gold[3])
		fs:SetShadowOffset(1, -2)
		if fs.SetShadowColor then fs:SetShadowColor(0, 0, 0, 1) end
	elseif k == "forged" then
		fs:SetTextColor(COLORS.gold[1], COLORS.gold[2], COLORS.gold[3])
		fs:SetShadowOffset(0, -2)
		if fs.SetShadowColor then fs:SetShadowColor(0, 0, 0, 1) end
	end
end

-- Synthwave's white labels on its bright orange and pink fills: plain white reads at under 3:1 there,
-- so they get a dark outline and a plum shadow under it (off: back to plain, for an unpicked choice)
-- (body: in the body font, as the choices in a row are, not the label font)
function ST.outlined(fs, size, off, body)
	font(fs, size, off and "" or "OUTLINE", not body and sfont("labelFont") or nil)
	if off then fs:SetShadowOffset(0, 0) return end
	ST.raw(fs, 1, 1, 1)
	fs:SetShadowOffset(1, -2)
	if fs.SetShadowColor then fs:SetShadowColor(0.30, 0.04, 0.24, 1) end
end

-- A popup's banner: the gradient, the chilli and a Bangers title over a tagline (Spicy), or the chilli
-- and a gold title on WoW's dark dialog with a faint gold line under them (Classic WoW).
-- o = { height, chilli = size, x = the chilli's left, title, classicTitle, tagline, titleSize, close }
local function popupBanner(f, o)
	local chilli = f:CreateTexture(nil, "ARTWORK")
	chilli:SetTexture(core().MEDIA .. "Chilli")
	local name = f:CreateFontString(nil, "OVERLAY")
	local tagline = f:CreateFontString(nil, "OVERLAY", o.smallTagline and "GameFontHighlight" or "GameFontHighlightLarge")
	if skin.classic then
		local size = math.floor(o.chilli * 0.7)
		chilli:SetSize(size, size)
		chilli:SetPoint("TOPLEFT", o.x + 10, -math.floor((o.height - size) / 2))
		headFont(name, o.titleSize)
		name:SetPoint("LEFT", chilli, "RIGHT", 18, 10)
		name:SetText(o.classicTitle or o.title)
		tagline:SetPoint("TOPLEFT", name, "BOTTOMLEFT", 2, -6)
		local line = f:CreateTexture(nil, "ARTWORK")
		line:SetPoint("TOPLEFT", 24, -o.height)
		line:SetPoint("TOPRIGHT", -24, -o.height)
		line:SetHeight(1)
		line:SetColorTexture(CLASSIC_GOLD[1], CLASSIC_GOLD[2], CLASSIC_GOLD[3], 0.3)
	else
		local banner = emberBand(f, o.height)
		chilli:SetSize(o.chilli, o.chilli)
		chilli:SetPoint("TOPLEFT", o.x, -math.floor((o.height - o.chilli) / 2))
		headFont(name, o.titleSize, core().fonts and core().fonts.bangers and core().fonts.bangers.path)
		ST.title(name, true)
		name:SetPoint("LEFT", chilli, "RIGHT", o.chilli > 90 and 24 or 18, o.chilli > 90 and 10 or 8)
		name:SetText(SKIN.caps and ST.upper(o.title) or o.title)
		tagline:SetPoint("TOPLEFT", name, "BOTTOMLEFT", o.chilli > 90 and 4 or 2, o.chilli > 90 and -4 or -2)
		local tc = SKIN.band == "sauce" and { 0.43, 0.32, 0.22 } or (SKIN.band == "original" and { 0.85, 0.80, 0.75 } or COLORS.muted)
		tagline:SetTextColor(tc[1], tc[2], tc[3])
	end
	tagline:SetText(o.tagline or "")
	local close = makeClose(f, o.close)
	close:SetPoint("TOPRIGHT", skin.classic and -12 or -8, skin.classic and -12 or -8)
	return name, tagline
end

-- For the debug log window in SpicyKillStreaks.lua
-- (and the styles' pieces, for the Modern look of the cards drawn in the other files)
-- A card that shows in the world (Kudos, the radar, the heat gauge) in the Modern style picked: dark
-- in every style (the label's is a black label in a cream edge, with a red shadow); the arcade's has
-- a yellow shadow, the terminal's amber corners, the forged one a gold inner trim. Returns false for
-- the Original, which the cards draw themselves.
function ST.worldCard(f)
	ST.apply()
	if SKIN.band == "original" or not f.SetBackdrop then return false end
	local k = SKIN.band
	local c = ({
		sauce = { bg = { 0.094, 0.067, 0.055 }, edge = { 0.945, 0.89, 0.77 }, shadow = { 0.78, 0.16, 0.12 } },
		arcade = { bg = COLORS.panel, edge = { 0.25, 0.23, 0.48 }, neon = true },
		hud = { bg = { 0.03, 0.027, 0.018 }, edge = COLORS.border, corners = COLORS.accent },
		forged = { bg = COLORS.panel, edge = { 0.43, 0.38, 0.32 }, trim = COLORS.gold },
		veil = { bg = { 0.03, 0.025, 0.035 }, edge = { 0.55, 0.45, 0.26 }, veil = true },
	})[k]
	f:SetBackdrop({ bgFile = WHITE, edgeFile = WHITE, edgeSize = SKIN.edge or 1 })
	f:SetBackdropColor(c.bg[1], c.bg[2], c.bg[3], 0.94)
	f:SetBackdropBorderColor(c.edge[1], c.edge[2], c.edge[3], 1)
	f.styled = k
	if c.shadow then
		local r = f:CreateTexture(nil, "BACKGROUND", nil, -8)
		r:SetPoint("TOPLEFT", f, "TOPRIGHT", 0, -3)
		r:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", 3, -3)
		local u = f:CreateTexture(nil, "BACKGROUND", nil, -8)
		u:SetPoint("TOPLEFT", f, "BOTTOMLEFT", 3, 0)
		u:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", 0, -3)
		for _, t in ipairs({ r, u }) do t:SetColorTexture(c.shadow[1], c.shadow[2], c.shadow[3], 1) end
	end
	if c.veil then
		f:SetBackdropColor(c.bg[1], c.bg[2], c.bg[3], 0.72)
		f:SetBackdropBorderColor(c.edge[1], c.edge[2], c.edge[3], 0.35)
	end
	if c.neon then
		local top = f:CreateTexture(nil, "ARTWORK", nil, 1)
		top:SetPoint("TOPLEFT", 1, -1)
		top:SetPoint("TOPRIGHT", -1, -1)
		top:SetHeight(2)
		fade(top, "HORIZONTAL", { COLORS.violet[1], COLORS.violet[2], COLORS.violet[3], 1 }, { COLORS.hot[1], COLORS.hot[2], COLORS.hot[3], 1 })
	end
	if c.corners then
		local a = c.corners
		for _, p in ipairs({ { "TOPLEFT", -1, 1 }, { "TOPRIGHT", 1, 1 }, { "BOTTOMLEFT", -1, -1 }, { "BOTTOMRIGHT", 1, -1 } }) do
			local h = f:CreateTexture(nil, "OVERLAY")
			h:SetColorTexture(a[1], a[2], a[3], 1)
			h:SetSize(10, 2)
			h:SetPoint(p[1], p[2], p[3])
			local v = f:CreateTexture(nil, "OVERLAY")
			v:SetColorTexture(a[1], a[2], a[3], 1)
			v:SetSize(2, 10)
			v:SetPoint(p[1], p[2], p[3])
		end
	end
	if c.trim then
		local g = c.trim
		local t = f:CreateTexture(nil, "BORDER", nil, 6)
		t:SetColorTexture(g[1], g[2], g[3], 0.25)
		t:SetPoint("TOPLEFT", 3, -3)
		t:SetPoint("TOPRIGHT", -3, -3)
		t:SetHeight(1)
		local b = f:CreateTexture(nil, "BORDER", nil, 6)
		b:SetColorTexture(g[1], g[2], g[3], 0.25)
		b:SetPoint("BOTTOMLEFT", 3, 3)
		b:SetPoint("BOTTOMRIGHT", -3, 3)
		b:SetHeight(1)
		depth(f)
	end
	return true, k
end

ui.kit = { plain = function() ST.apply() return SKIN.band == "original" end, paint = paint, makeButton = makeButton, makeClose = makeClose, COLORS = COLORS,
	fade = fade, glow = glow, hairline = hairline, depth = depth, worldCard = function(f) return ST.worldCard(f) end,
	style = function() ST.apply() return SKIN.key end }

-- ---------------------------------------------------------------------------------------------
-- Controls. Each returns an item for a card: { frame, height = n or fit = function(width) }.
-- `changed` runs after any change (the live preview listens).
-- ---------------------------------------------------------------------------------------------
local changed = function() end


-- A pill-shaped track: two round ends and a bar between them, all one colour
local function pill(parent, width, height)
	local p = { parts = {} }
	local left = circle(parent, height)
	left:SetPoint("TOPLEFT", 0, -2)
	local right = circle(parent, height)
	right:SetPoint("TOPLEFT", width - height, -2)
	local mid = parent:CreateTexture(nil, "ARTWORK")
	mid:SetPoint("TOPLEFT", height / 2, -2)
	mid:SetSize(width - height, height)
	p.parts = { left, right, mid }
	p.left, p.right, p.mid = left, right, mid
	function p:SetColor(r, g, b)
		self.left:SetColorTexture(r, g, b, 1)
		self.right:SetColorTexture(r, g, b, 1)
		ST.flat(self.mid, r, g, b, 1)
	end
	-- (from one colour at the left end to another at the right)
	function p:SetFade(c1, c2)
		self.left:SetColorTexture(c1[1], c1[2], c1[3], 1)
		self.right:SetColorTexture(c2[1], c2[2], c2[3], 1)
		fade(self.mid, "HORIZONTAL", { c1[1], c1[2], c1[3], 1 }, { c2[1], c2[2], c2[3], 1 })
	end
	p.anchor = left
	return p
end

-- Blizzard's checkbox, the label beside it and the description under it
local function nativeToggle(label, desc, get, set)
	local f = CreateFrame("Button", nil, UIParent)
	local cb = CreateFrame("CheckButton", nil, f, "UICheckButtonTemplate")
	cb:SetSize(26, 26)
	cb:SetPoint("TOPLEFT", -4, 5)
	local title = f:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	title:SetPoint("TOPLEFT", 26, -1)
	title:SetJustifyH("LEFT")
	title:SetText(label)
	local sub
	if desc then
		sub = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
		sub:SetTextColor(NATIVE_MUTED[1], NATIVE_MUTED[2], NATIVE_MUTED[3])
		sub:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -3)
		sub:SetJustifyH("LEFT")
		sub:SetText(desc)
	end
	local function refresh() cb:SetChecked(get() and true or false) end
	local function click()
		set(not get())
		refresh()
		changed()
	end
	cb:SetScript("OnClick", click)
	f:SetScript("OnClick", click)
	refresh()
	return {
		frame = f, refresh = refresh, label = label, desc = desc,
		fit = function(width)
			title:SetWidth(width - 30)
			if sub then sub:SetWidth(width - 30) end
			return sub and (20 + (sub:GetStringHeight() or 11)) or 20
		end,
	}
end

-- A switch with a label and an optional line of description
local function toggle(label, desc, get, set)
	if skin.native then return nativeToggle(label, desc, get, set) end
	local f = CreateFrame("Button", nil, UIParent)
	local track = pill(f, 34, 18)
	local aura = glow(f, COLORS.hot, 0.65, "BACKGROUND", 1)
	aura:SetPoint("CENTER", track.anchor, "LEFT", 17, 0)
	aura:SetSize(70, 44)
	local knob = circle(f, 14, "OVERLAY")
	local title = text(f, 13)
	title:SetPoint("TOPLEFT", 46, -3)
	title:SetText(label)
	local sub
	if desc then
		sub = text(f, 11, COLORS.muted)
		sub:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -4)
		sub:SetText(desc)
	end
	local function refresh()
		local on = get() and true or false
		if on and SKIN.band == "original" then
			track:SetColor(0.76, 0.27, 0.12)
			knob:SetColorTexture(1, 1, 1, 1)
		elseif on then
			track:SetFade(COLORS.accent, SKIN.toggleTo and COLORS[SKIN.toggleTo] or COLORS.accent)
			knob:SetColorTexture(1, 1, 1, 1)
		elseif SKIN.band == "original" then
			track:SetColor(0.23, 0.19, 0.16)
			knob:SetColorTexture(0.75, 0.70, 0.65, 1)
		else
			track:SetColor(COLORS.field[1] + 0.10, COLORS.field[2] + 0.09, COLORS.field[3] + 0.09)
			knob:SetColorTexture(COLORS.muted[1], COLORS.muted[2], COLORS.muted[3], 1)
		end
		aura:SetShown(on)
		knob:ClearAllPoints()
		knob:SetPoint("TOPLEFT", track.anchor, "TOPLEFT", on and 18 or 2, -2)
	end
	f:SetScript("OnClick", function()
		set(not get())
		refresh()
		changed()
	end)
	refresh()
	return {
		frame = f, refresh = refresh, label = label, desc = desc, title = title,
		fit = function(width)
			title:SetWidth(width - 50)
			if sub then sub:SetWidth(width - 50) end
			return sub and (24 + (sub:GetStringHeight() or 12)) or 24
		end,
	}
end

-- The shared popup list for dropdowns, and an invisible layer that closes it on outside clicks
local popup, catcher
local POPUP_ROWS = 12
local function closePopup()
	if popup then popup:Hide() end
	if catcher then catcher:Hide() end
end

local function openPopup(anchor, list, order, current, onPick)
	if not popup then
		catcher = CreateFrame("Button", nil, UIParent)
		catcher:SetAllPoints(UIParent)
		catcher:SetFrameStrata("FULLSCREEN")
		catcher:SetScript("OnClick", closePopup)
		catcher:Hide()
		popup = CreateFrame("Frame", "SpicyKillStreaksDropdown", UIParent, "BackdropTemplate")
		popup:SetFrameStrata("FULLSCREEN_DIALOG")
		paint(popup, { 0.06, 0.05, 0.05 }, 1, { 0.42, 0.26, 0.20 })
		popup:EnableMouse(true)
		popup:EnableMouseWheel(true)
		popup.rows = {}
		for i = 1, POPUP_ROWS do
			local row = CreateFrame("Button", nil, popup)
			row:SetHeight(24)
			row:SetPoint("TOPLEFT", 4, -4 - (i - 1) * 24)
			row:SetPoint("TOPRIGHT", -4, -4 - (i - 1) * 24)
			row.text = text(row, 13)
			row.text:SetPoint("LEFT", 10, 0)
			row.mark = row:CreateTexture(nil, "BACKGROUND")
			row.mark:SetAllPoints()
			if SKIN.band == "original" then
				row.mark:SetColorTexture(COLORS.accent[1], COLORS.accent[2], COLORS.accent[3], 0.25)
			else
				fade(row.mark, "HORIZONTAL", { COLORS.accent[1], COLORS.accent[2], COLORS.accent[3], 0.38 }, { COLORS.hot[1], COLORS.hot[2], COLORS.hot[3], 0.04 })
			end
			local hl = row:CreateTexture(nil, "HIGHLIGHT")
			hl:SetAllPoints()
			fade(hl, "HORIZONTAL", { 1, 1, 1, 0.09 }, { 1, 1, 1, 0.01 })
			popup.rows[i] = row
		end
		tinsert(UISpecialFrames, "SpicyKillStreaksDropdown")
		popup:SetScript("OnHide", function() if catcher then catcher:Hide() end end)
	end
	popup.offset = 0
	if anchor.native then
		popup:SetBackdropColor(0, 0, 0, 0.95)
		popup:SetBackdropBorderColor(0.5, 0.5, 0.5, 1)
	else
		paint(popup, { 0.06, 0.05, 0.05 }, 1, { 0.42, 0.26, 0.20 })
	end
	local function render()
		for i, row in ipairs(popup.rows) do
			local key = order[popup.offset + i]
			if key then
				row.text:SetText(list[key])
				if anchor.native then row.text:SetTextColor(1, 1, 1) else row.text:SetTextColor(COLORS.text[1], COLORS.text[2], COLORS.text[3]) end
				row.mark:SetShown(key == current)
				row:SetScript("OnClick", function()
					closePopup()
					onPick(key)
				end)
				row:Show()
			else
				row:Hide()
			end
		end
	end
	popup:SetScript("OnMouseWheel", function(_, delta)
		popup.offset = math.max(0, math.min(#order - POPUP_ROWS, popup.offset - delta))
		render()
	end)
	-- Start scrolled to the current choice
	for i, key in ipairs(order) do
		if key == current then popup.offset = math.max(0, math.min(#order - POPUP_ROWS, i - 3)) end
	end
	render()
	popup:SetSize(math.max(anchor:GetWidth(), 180), math.min(#order, POPUP_ROWS) * 24 + 8)
	popup:ClearAllPoints()
	popup:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -2)
	catcher:Show()
	popup:Show()
end

local function fieldLabel(f, label)
	local l = skin.native and f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall") or text(f, 11, COLORS.muted)
	l:SetJustifyH("LEFT")
	l:SetPoint("TOPLEFT", 0, 0)
	l:SetText(label)
	return l
end

-- A dropdown: a label, then a field showing the choice; click for the list
local function dropdown(label, list, order, get, set)
	local f = CreateFrame("Frame", nil, UIParent)
	fieldLabel(f, label)
	local b = CreateFrame("Button", nil, f, "BackdropTemplate")
	local native = skin.native
	b.native = native
	b:SetPoint("TOPLEFT", 0, -16)
	b:SetPoint("TOPRIGHT", 0, -16)
	local value = text(b, native and 12 or 13)
	value:SetPoint("LEFT", 10, 0)
	value:SetPoint("RIGHT", -28, 0)
	value:SetWordWrap(false)
	local arrow = b:CreateTexture(nil, "OVERLAY")
	if native then
		-- (Blizzard's round down-arrow button at the end of a dark field)
		paint(b, { 0, 0, 0 }, 0.55, { 0.42, 0.42, 0.42 })
		b:SetHeight(24)
		arrow:SetTexture("Interface\\ChatFrame\\UI-ChatIcon-ScrollDown-Up")
		arrow:SetSize(22, 22)
		arrow:SetPoint("RIGHT", -1, 0)
	else
		paint(b, COLORS.field, 1)
		b:SetHeight(30)
		arrow:SetTexture("Interface\\ChatFrame\\ChatFrameExpandArrow")
		arrow:SetSize(14, 14)
		arrow:SetPoint("RIGHT", -8, 0)
		pcall(arrow.SetRotation, arrow, -math.pi / 2)
	end
	local hl = b:CreateTexture(nil, "HIGHLIGHT")
	hl:SetAllPoints()
	hl:SetColorTexture(1, 1, 1, 0.05)
	local function refresh() value:SetText(list[get()] or tostring(get() or "")) end
	b:SetScript("OnClick", function()
		if popup and popup:IsShown() then closePopup() return end
		openPopup(b, list, order, get(), function(key)
			set(key)
			refresh()
			changed()
		end)
	end)
	refresh()
	return { frame = f, height = native and 42 or 48, refresh = refresh, labelled = true, label = label }
end

-- A slider with its value on the right
local function slider(label, min, max, step, get, set, isPercent)
	local f = CreateFrame("Frame", nil, UIParent)
	fieldLabel(f, label)
	local shown = text(f, 11, COLORS.gold)
	shown:SetPoint("TOPRIGHT", 0, 0)
	shown:SetJustifyH("RIGHT")
	local s = CreateFrame("Slider", nil, f, "BackdropTemplate")
	s:SetOrientation("HORIZONTAL")
	s:SetPoint("TOPLEFT", 0, -22)
	s:SetPoint("TOPRIGHT", 0, -22)
	if skin.native then
		-- (Blizzard's slider bar and its knob)
		s:SetHeight(17)
		s:SetBackdrop({ bgFile = "Interface\\Buttons\\UI-SliderBar-Background", edgeFile = "Interface\\Buttons\\UI-SliderBar-Border",
			tile = true, tileSize = 8, edgeSize = 8, insets = { left = 3, right = 3, top = 6, bottom = 6 } })
		local knob = s:CreateTexture(nil, "OVERLAY")
		knob:SetTexture("Interface\\Buttons\\UI-SliderBar-Button-Horizontal")
		knob:SetSize(32, 32)
		s:SetThumbTexture(knob)
	elseif SKIN.band == "original" then
		s:SetHeight(8)
		paint(s, COLORS.field, 1)
		s:SetThumbTexture(WHITE)
		local thumb = s:GetThumbTexture()
		if thumb then
			thumb:SetSize(10, 18)
			thumb:SetVertexColor(COLORS.accent[1], COLORS.accent[2], COLORS.accent[3], 1)
		end
	else
		-- the other styles: a sunk track, filled from the left up to a round white knob (the
		-- slider's own thumb is an invisible handle under the knob)
		s:SetHeight(8)
		s.flat = true
		paint(s, COLORS.field, 1)
		s:SetThumbTexture(WHITE)
		local thumb = s:GetThumbTexture()
		if thumb then
			thumb:SetSize(16, 20)
			thumb:SetVertexColor(1, 1, 1, 0)
		end
		s.fill = s:CreateTexture(nil, "ARTWORK")
		s.fill:SetPoint("TOPLEFT", 1, -1)
		s.fill:SetPoint("BOTTOMLEFT", 1, 1)
		fade(s.fill, "HORIZONTAL", { COLORS.deep[1], COLORS.deep[2], COLORS.deep[3], 1 }, { COLORS.accent[1], COLORS.accent[2], COLORS.accent[3], 1 })
		s.aura = glow(s, COLORS.accent, 0.8, "OVERLAY", 1)
		s.aura:SetSize(40, 40)
		s.aura:SetPoint("CENTER", s.fill, "RIGHT")
		s.knob = circle(s, 14, "OVERLAY")
		s.knob:SetColorTexture(1, 1, 1, 1)
		s.knob:SetPoint("CENTER", s.fill, "RIGHT")
		local tip = s:CreateTexture(nil, "OVERLAY", nil, 1)
		tip:SetSize(2, 6)
		tip:SetColorTexture(1, 1, 1, 1)
		tip:SetPoint("RIGHT", s.fill, "RIGHT")
	end
	s:SetMinMaxValues(min, max)
	s:SetValueStep(step)
	if s.SetObeyStepOnDrag then s:SetObeyStepOnDrag(true) end
	local function place(v)
		if not s.fill then return end
		local w = (s.trackW or s:GetWidth() or 0) - 2
		local t = (max > min) and math.max(0, math.min(1, ((v or min) - min) / (max - min))) or 0
		s.fill:SetWidth(math.max(1, w * t))
	end
	local function show(v)
		shown:SetText(isPercent and (math.floor(v * 100 + 0.5) .. "%") or tostring(v))
		place(v)
	end
	local quiet = false
	s:SetScript("OnValueChanged", function(_, v)
		v = math.floor(v / step + 0.5) * step
		show(v)
		if quiet then return end
		set(v)
		changed()
	end)
	s:EnableMouseWheel(true)
	s:SetScript("OnMouseWheel", function(self, delta) self:SetValue(self:GetValue() + delta * step) end)
	local function refresh()
		quiet = true
		s:SetValue(get())
		show(get())
		quiet = false
	end
	refresh()
	return {
		frame = f, refresh = refresh, label = label,
		fit = function(width)
			s.trackW = width
			place(s:GetValue())
			return 40
		end,
	}
end

-- A one-line text box; saves on Enter or when it loses focus
local function edit(label, get, set)
	local f = CreateFrame("Frame", nil, UIParent)
	fieldLabel(f, label)
	local native = skin.native
	local e = CreateFrame("EditBox", nil, f, native and "InputBoxTemplate" or "BackdropTemplate")
	if native then
		-- (the template draws its edges just outside the box)
		e:SetPoint("TOPLEFT", 6, -16)
		e:SetPoint("TOPRIGHT", 0, -16)
		e:SetHeight(24)
		e:SetFontObject(ChatFontNormal)
	else
		paint(e, COLORS.field, 1)
		e:SetPoint("TOPLEFT", 0, -16)
		e:SetPoint("TOPRIGHT", 0, -16)
		e:SetHeight(30)
		font(e, 13)
		e:SetTextColor(COLORS.text[1], COLORS.text[2], COLORS.text[3])
		e:SetTextInsets(10, 10, 0, 0)
	end
	e:SetAutoFocus(false)
	local function save()
		set(e:GetText())
		changed()
	end
	e:SetScript("OnEnterPressed", function(self) save() self:ClearFocus() end)
	e:SetScript("OnEditFocusLost", save)
	e:SetScript("OnEscapePressed", function(self) self:SetText(get() or "") self:ClearFocus() end)
	local function refresh() e:SetText(get() or "") end
	refresh()
	return { frame = f, height = native and 42 or 48, refresh = refresh, labelled = true, label = label }
end

local function button(label, onClick, kind)
	local b = makeButton(UIParent, label, onClick, kind)
	return { frame = b, height = skin.native and 22 or 30, stretch = true, button = true, label = label }
end

-- Text that wraps to the card's width
local function para(str, size, color)
	local f = CreateFrame("Frame", nil, UIParent)
	local fs = text(f, size or 13, color)
	fs:SetPoint("TOPLEFT")
	fs:SetText(str)
	return {
		frame = f, fs = fs,
		fit = function(width)
			fs:SetWidth(width)
			return math.max(size or 13, fs:GetStringHeight() or 13) + 2
		end,
	}
end

-- A small label line over a control that has none of its own
local function fieldTitle(str)
	local f = CreateFrame("Frame", nil, UIParent)
	local l = text(f, 11, COLORS.muted)
	l:SetPoint("TOPLEFT")
	l:SetText(str)
	return { frame = f, height = 14 }
end

local function gap(height) return { frame = CreateFrame("Frame", nil, UIParent), height = height or 6 } end

-- ---------------------------------------------------------------------------------------------
-- Cards and pages
-- ---------------------------------------------------------------------------------------------
local CARD_PAD, ITEM_GAP_X, ITEM_GAP_Y = 18, 18, 12

-- A card holds items laid out left to right in rows; `width` is a share of the row (default 1)
local function newCard(title)
	local card = { title = title, items = {} }
	function card:add(item, width)
		item.width = width or 1
		self.items[#self.items + 1] = item
		return item
	end
	-- The switches a bundle sets, under it (all shown for now; to review which to keep)
	function card:more(item, width)
		return self:add(item, width)
	end
	return card
end

-- Place a card's items inside `frame` at `width`; returns the card's height
-- look: the page's { tint, icon } for the title's icon and the divider under it (or nil)
local function layoutCard(frame, card, width, look)
	-- (WoW's settings: no box around a card, so less padding, and Blizzard's heading)
	local native = look and look.native
	local pad = native and 4 or CARD_PAD
	local inner = width - pad * 2
	local y = pad
	if card.title and not (native and look.pageLabel == card.title) then
		local x, tileAt = pad, nil
		if look and look.icon and not native and SKIN.card == "original" then
			local icon = frame:CreateTexture(nil, "ARTWORK")
			icon:SetSize(15, 15)
			icon:SetPoint("TOPLEFT", pad, -pad + 1)
			icon:SetTexture(look.icon)
			icon:SetVertexColor(look.tint[1], look.tint[2], look.tint[3])
			x = x + 22
		elseif look and look.icon and not native then
			-- (the page's icon on a small tile of its colour; the label: an ink stamp)
			local tile = frame:CreateTexture(nil, "ARTWORK")
			tile:SetSize(22, 22)
			tile:SetPoint("TOPLEFT", pad, -pad + 4)
			if SKIN.card == "sauce" then tile:SetColorTexture(COLORS.border[1], COLORS.border[2], COLORS.border[3], 1)
			elseif SKIN.card == "hud" then tile:SetColorTexture(look.tint[1], look.tint[2], look.tint[3], 0.10)
			elseif SKIN.card == "arcade" then tile:SetColorTexture(COLORS.violet[1], COLORS.violet[2], COLORS.violet[3], 0.22)
			elseif SKIN.card == "veil" then tile:SetColorTexture(0, 0, 0, 0)
			else tile:SetColorTexture(look.tint[1], look.tint[2], look.tint[3], 0.18) end
			local icon = frame:CreateTexture(nil, "OVERLAY")
			icon:SetSize(14, 14)
			icon:SetPoint("CENTER", tile, "CENTER")
			icon:SetTexture(look.icon)
			if SKIN.card == "sauce" then icon:SetVertexColor(COLORS.panel[1], COLORS.panel[2], COLORS.panel[3])
			elseif SKIN.card == "hud" or SKIN.card == "veil" then icon:SetVertexColor(COLORS.accent[1], COLORS.accent[2], COLORS.accent[3])
			else icon:SetVertexColor(look.tint[1], look.tint[2], look.tint[3]) end
			x = x + 30
			tileAt = tile
		end
		local t
		if native then
			t = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
			t:SetPoint("TOPLEFT", x, -pad + 2)
		elseif SKIN.card == "original" then
			t = text(frame, 15, COLORS.gold)
			t:SetPoint("TOPLEFT", x, -pad + 2)
		else
			-- the title in the style's font: slab (label), Bungee (arcade), amber mono (terminal), gold Cinzel (forged)
			t = frame:CreateFontString(nil, "OVERLAY")
			font(t, SKIN.titleSize or 21, "", sfont("title"))
			local tc = ({ sauce = COLORS.text, arcade = COLORS.accent, hud = COLORS.gold, forged = COLORS.gold, veil = { 1, 0.93, 0.76 } })[SKIN.card]
				or { 1, 0.96, 0.92 }
			t:SetTextColor(tc[1], tc[2], tc[3])
			t:SetJustifyH("LEFT")
			t:SetShadowOffset(0, SKIN.light and 0 or -1)
			if t.SetShadowColor then t:SetShadowColor(0, 0, 0, SKIN.light and 0 or 0.8) end
			-- (centred on the icon's tile, whatever the font's own spacing above and below)
			-- (titleDY: a nudge for a font that sits high in its own line, as Teko does)
			if tileAt then t:SetPoint("LEFT", tileAt, "RIGHT", 8, SKIN.titleDY or 0) else t:SetPoint("TOPLEFT", x, -pad + 7) end
		end
		t:SetText(SKIN.caps and not native and ST.upper(card.title) or card.title)
		-- (a card for a new feature: NEW after its title, until 3.2)
		if card.newTag and ST.newOn() then
			if native then
				t:SetText(card.title .. "  " .. ST.NEW_TEXT)
			else
				local pill = ST.newPill(frame)
				pill:SetPoint("LEFT", t, "RIGHT", 10, 0)
			end
		end
		if card.note then
			local n = text(frame, 11, COLORS.muted)
			n:SetPoint("TOPRIGHT", -pad, -pad + 1)
			n:SetText(card.note)
		end
		if look then
			local line
			if native then
				line = frame:CreateTexture(nil, "ARTWORK")
				line:SetColorTexture(1, 1, 1, 0.14)
			elseif SKIN.card == "sauce" then
				-- (a dotted leader, as on a label)
				line = frame:CreateTexture(nil, "ARTWORK")
				line:SetColorTexture(COLORS.border[1], COLORS.border[2], COLORS.border[3], 0.8)
			elseif SKIN.card == "original" then
				line = frame:CreateTexture(nil, "ARTWORK")
				line:SetColorTexture(COLORS.border[1], COLORS.border[2], COLORS.border[3], 0.6)
			else line = hairline(frame, SKIN.card == "arcade" and COLORS.violet or COLORS.gold, (SKIN.card == "forged" or SKIN.card == "veil") and 0.4 or 0.7) end
			line:SetHeight(1)
			line:SetPoint("TOPLEFT", pad, -(pad + 23))
			line:SetPoint("TOPRIGHT", -pad, -(pad + 23))
			y = y + 4
		end
		y = y + 28
	end
	local items = card.items
	local x, rowHeight, used = 0, 0, 0
	-- A button in a row with a labelled field (dropdown, text box) lines up with the field's box,
	-- below its label: which rows have one
	local labelledRow, row, rowUsed = {}, 1, 0
	for _, item in ipairs(items) do
		if rowUsed + item.width > 1.001 then row, rowUsed = row + 1, 0 end
		rowUsed = rowUsed + item.width
		if item.labelled then labelledRow[row] = true end
	end
	row = 1
	for _, item in ipairs(items) do
		local w = math.floor(inner * item.width - (item.width < 1 and ITEM_GAP_X * (1 - item.width) or 0))
		if used + item.width > 1.001 then
			y = y + rowHeight + ITEM_GAP_Y
			x, rowHeight, used = 0, 0, 0
			row = row + 1
		end
		local f = item.frame
		f:SetParent(frame)
		f:ClearAllPoints()
		local drop = (item.button and labelledRow[row]) and 16 or 0
		f:SetPoint("TOPLEFT", frame, "TOPLEFT", pad + x, -(y + drop))
		local h = item.fit and item.fit(w) or item.height or 24
		f:SetSize(w, h)
		f:Show()
		if look and look.labels and item.label then look.labels[item.label] = f end
		if look and look.demo and item.label then look.demo(f, item.label) end
		x = x + w + ITEM_GAP_X
		used = used + item.width
		rowHeight = math.max(rowHeight, h + drop)
	end
	return y + rowHeight + pad
end

-- ---------------------------------------------------------------------------------------------
-- Lists the settings use
-- ---------------------------------------------------------------------------------------------
local PACKS = { male = "Male", female = "Female", sexy = "Sexy", baby = "Baby", flamboyant = "Flamboyant", zealot = "Zealot",
	trailer = "Movie Trailer", nature = "Documentary", inquisitor = "Inquisitor" }
local PACK_ORDER = { "male", "female", "sexy", "baby", "flamboyant", "zealot", "trailer", "nature", "inquisitor" }
local HUMILIATION = {
	humiliation = "Humiliation (classic)", pack = "Same as the voice pack", male = "Male", female = "Female",
	sexy = "Sexy", baby = "Baby", flamboyant = "Flamboyant", zealot = "Zealot", trailer = "Movie Trailer", nature = "Documentary",
	inquisitor = "Inquisitor",
	custom = "Custom file",
}
-- The multikills' voice (multivoice): the voice pack's own, or another pack's
local MULTIVOICE = { pack = "Same as the voice pack", male = "Male", female = "Female", sexy = "Sexy", baby = "Baby",
	flamboyant = "Flamboyant", zealot = "Zealot", trailer = "Movie Trailer", nature = "Documentary",
	inquisitor = "Inquisitor" }
local MULTIVOICE_ORDER = { "pack", "male", "female", "sexy", "baby", "flamboyant", "zealot", "trailer", "nature", "inquisitor" }
-- Retribution and Pancake in a voice of their own (retributionvoice / pancakevoice), as the multikills
local OWN_VOICES = {
	{ key = "retributionvoice", label = "Retribution", file = "retribution.ogg" },
	{ key = "pancakevoice", label = "Pancake", file = "pancake.ogg" },
}
local HUMILIATION_ORDER = { "humiliation", "pack", "male", "female", "sexy", "baby", "flamboyant", "zealot", "trailer", "nature", "inquisitor", "custom" }
local CHANNELS = { Master = "Master", SFX = "Effects", Dialog = "Dialog", Music = "Music", Ambience = "Ambience" }
local CHANNEL_ORDER = { "Master", "SFX", "Dialog", "Music", "Ambience" }
local SPARKLES = { mix = "Mix", star = "Stars", chilli = "Chillies", confetti = "Confetti" }
local SPARKLE_ORDER = { "mix", "star", "chilli", "confetti" }
local STYLES = { dota = "On every kill (DotA style)", ut = "First kill, then every few kills (Unreal style)" }

-- Voice packs as cards to click (and hear): the name in the logo's font, a sample of what it says,
-- and how complete it is (Complete or Incomplete, with what's missing in the tooltip)
local VOICE_NOTE = {
	female = "Killing blows and multikills are voiced by this pack. Some bonus lines play in the default voice.",
	sexy = "Killing blows and multikills are voiced by this pack. Some bonus lines play in the default voice.",
	baby = "Killing blows and multikills are voiced by this pack. Some bonus lines play in the default voice.",
	flamboyant = "Killing blows and multikills are voiced by this pack. Some bonus lines play in the default voice.",
	trailer = "Killing blows and multikills are voiced by this pack. Some bonus lines play in the default voice.",
}
local VOICE_COMPLETE = "All features are fully voiced by this pack."
local VOICE_SAMPLE = {
	male = "KILLING SPREE!", female = "KILLING SPREE!", sexy = "KILLING SPREE!", baby = "KILLING SPREE!",
	flamboyant = "HOMICIDAL!", zealot = "INSTRUMENT OF DEATH!", trailer = "THE BODY COUNT RISES!",
	nature = "IT KILLS FOR JOY.", inquisitor = "LET THEM BURN!",
}
local function voicePicker(onPick)
	local f = CreateFrame("Frame", nil, UIParent)
	local cards = {}
	local logo = core().fonts and core().fonts.bangers and core().fonts.bangers.path
	-- (WoW's settings: Blizzard's font and colours, a gold border on the one picked)
	local native = skin.native
	local function refresh()
		for _, b in ipairs(cards) do
			local on = P().soundpack == b.key
			if native then
				b:SetBackdropColor(0, 0, 0, on and 0.6 or 0.35)
				if on then b:SetBackdropBorderColor(1, 0.82, 0, 1) else b:SetBackdropBorderColor(0.4, 0.4, 0.4, 1) end
				b.play:SetVertexColor(on and 1 or 0.6, on and 0.82 or 0.6, on and 0 or 0.6)
			elseif on then
				b:SetBackdropColor(COLORS.sel[1], COLORS.sel[2], COLORS.sel[3], 1)
				b:SetBackdropBorderColor(COLORS.accent[1], COLORS.accent[2], COLORS.accent[3], 1)
				b.play:SetVertexColor(COLORS.accent[1], COLORS.accent[2], COLORS.accent[3])
			else
				b:SetBackdropColor(COLORS.field[1], COLORS.field[2], COLORS.field[3], 1)
				b:SetBackdropBorderColor(COLORS.border[1], COLORS.border[2], COLORS.border[3], 1)
				b.play:SetVertexColor(COLORS.muted[1], COLORS.muted[2], COLORS.muted[3])
			end
		end
	end
	for i, key in ipairs(PACK_ORDER) do
		local b = CreateFrame("Button", nil, f, "BackdropTemplate")
		b:SetBackdrop({ bgFile = WHITE, edgeFile = WHITE, edgeSize = 1 })
		b.key = key
		if native then
			b.name = b:CreateFontString(nil, "OVERLAY", "GameFontNormal")
			b.name:SetPoint("TOPLEFT", 10, -10)
			b.name:SetText(PACKS[key])
			b.sample = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
		else
			b.name = b:CreateFontString(nil, "OVERLAY")
			font(b.name, 20, SKIN.light and "" or "OUTLINE", logo)
			b.name:SetTextColor(1, 1, 1)
			b.name:SetPoint("TOPLEFT", 10, -8)
			b.name:SetText(strupper(PACKS[key]) .. " ") -- the space keeps the slanted font's last letter from being clipped
			b.sample = b:CreateFontString(nil, "OVERLAY")
			font(b.sample, 13, SKIN.light and "" or "OUTLINE", logo)
			b.sample:SetTextColor(1, 0.6, 0.15)
		end
		b.sample:SetPoint("TOPLEFT", b.name, "BOTTOMLEFT", 0, native and -6 or -3)
		b.sample:SetPoint("RIGHT", -8, 0)
		b.sample:SetJustifyH("LEFT")
		b.sample:SetWordWrap(false)
		b.sample:SetText(key == "flamboyant" and S().rainbow(VOICE_SAMPLE[key]) or VOICE_SAMPLE[key])
		-- how complete it is: a dot and one word, the details on hover
		local note = VOICE_NOTE[key]
		local tint = note and { 1, 0.82, 0.25 } or { 0.35, 1, 0.48 }
		local dot = b:CreateTexture(nil, "OVERLAY")
		dot:SetSize(6, 6)
		dot:SetColorTexture(tint[1], tint[2], tint[3], 1)
		dot:SetPoint("BOTTOMLEFT", 10, 12)
		b.note = text(b, 11, tint)
		-- (both ends on the card's bottom edge, level with the dot)
		b.note:SetPoint("BOTTOMLEFT", b, "BOTTOMLEFT", 22, 9)
		b.note:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -8, 9)
		b.note:SetJustifyH("LEFT")
		b.note:SetWordWrap(false)
		b.note:SetText(note and "Incomplete" or "Complete")
		b:SetScript("OnEnter", function(self)
			GameTooltip:SetOwner(self, "ANCHOR_TOP")
			GameTooltip:AddLine(PACKS[key])
			GameTooltip:AddLine(note and "Incomplete" or "Complete", tint[1], tint[2], tint[3])
			GameTooltip:AddLine(note or VOICE_COMPLETE, 1, 1, 1, true)
			GameTooltip:Show()
		end)
		b:SetScript("OnLeave", function() GameTooltip:Hide() end)
		-- a speaker: click to hear it
		b.play = b:CreateTexture(nil, "OVERLAY")
		b.play:SetSize(14, 14)
		b.play:SetPoint("TOPRIGHT", -8, -9)
		b.play:SetTexture(core().MEDIA .. "Icons\\sound")
		if not native then depth(b) end
		local hl = b:CreateTexture(nil, "HIGHLIGHT")
		hl:SetAllPoints()
		fade(hl, "VERTICAL", { 1, 1, 1, 0.02 }, { 1, 1, 1, 0.08 })
		b:SetScript("OnClick", function()
			P().soundpack = key
			S().playForced("killingspree.ogg")
			refresh()
			changed()
			if onPick then onPick(key) end
		end)
		cards[i] = b
	end
	refresh()
	return {
		frame = f, refresh = refresh, label = "Voice pack", desc = "Pick the announcer: click one to hear it",
		fit = function(width)
			local per, gapX, h = math.ceil(#cards / 2), 8, native and 72 or 82 -- two rows
			local w = math.floor((width - gapX * (per - 1)) / per)
			for i, b in ipairs(cards) do
				local col, row = (i - 1) % per, math.floor((i - 1) / per)
				b:ClearAllPoints()
				b:SetPoint("TOPLEFT", f, "TOPLEFT", col * (w + gapX), -row * (h + gapX))
				b:SetSize(w, h)
			end
			local rows = math.ceil(#cards / per)
			return rows * h + (rows - 1) * gapX
		end,
	}
end

-- A segmented choice (a bundle): one row of buttons, the picked one lit, a line under it saying
-- what it does. get() returns the picked key, or nil when the settings are a mix of their own
-- ("Custom"); note(key) returns the line.
-- Blizzard's radio buttons in a row (the native look of a segmented choice)
local function nativeRadios(label, options, get, set, note, onHover)
	local f = CreateFrame("Frame", nil, UIParent)
	local top = 0
	if label then
		fieldLabel(f, label)
		top = 18
	end
	local radios = {}
	local line = note and text(f, 11, COLORS.muted) or nil
	local function refresh()
		local picked = get()
		for _, r in ipairs(radios) do r.button:SetChecked(r.key == picked) end
		if line then line:SetText(note(picked)) end
	end
	for i, o in ipairs(options) do
		local r = CreateFrame("Button", nil, f)
		r.key = o[1]
		r.button = CreateFrame("CheckButton", nil, r, "UIRadioButtonTemplate")
		r.button:SetSize(16, 16)
		r.button:SetPoint("LEFT", 0, 0)
		r.label = r:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
		r.label:SetPoint("LEFT", r.button, "RIGHT", 4, 0)
		r.label:SetText(o[2])
		local function pick()
			set(o[1])
			refresh()
			changed()
		end
		r:SetScript("OnClick", pick)
		r.button:SetScript("OnClick", pick)
		if onHover then r:SetScript("OnEnter", function() onHover(o[1]) end) end
		radios[i] = r
	end
	refresh()
	return {
		frame = f, refresh = refresh, label = label, desc = note and note(get()) or nil,
		fit = function(width)
			-- (as many to a row as fit)
			local x, y = 0, top
			for _, r in ipairs(radios) do
				local w = 26 + math.ceil(r.label:GetStringWidth() or 60)
				if x > 0 and x + w > width then x, y = 0, y + 22 end
				r:ClearAllPoints()
				r:SetPoint("TOPLEFT", f, "TOPLEFT", x, -y)
				r:SetSize(w, 20)
				x = x + w + 16
			end
			local h = y + 20
			if line then
				line:ClearAllPoints()
				line:SetPoint("TOPLEFT", f, "TOPLEFT", 0, -(h + 4))
				line:SetWidth(width)
				h = h + 4 + math.max(12, line:GetStringHeight() or 12)
			end
			return h
		end,
	}
end

local function segmented(label, options, get, set, note, onHover)
	if skin.native then return nativeRadios(label, options, get, set, note, onHover) end
	local f = CreateFrame("Frame", nil, UIParent)
	local top = 0
	if label then
		fieldLabel(f, label)
		top = 16
	end
	local buttons = {}
	local line = note and text(f, 12, COLORS.muted) or nil
	local function refresh()
		local picked = get()
		for _, b in ipairs(buttons) do
			local on = b.key == picked
			if on and SKIN.band ~= "original" then
				-- (the other styles: the picked one solid in the accent)
				b:SetBackdropColor(COLORS.accent[1], COLORS.accent[2], COLORS.accent[3], 1)
				b:SetBackdropBorderColor(COLORS.border[1], COLORS.border[2], COLORS.border[3], 1)
				local raw = ST.raw
				local c = (SKIN.band == "hud" or SKIN.band == "veil") and COLORS.bg or (SKIN.light and COLORS.panel or { 1, 1, 1 })
				raw(b.text, c[1], c[2], c[3])
				if SKIN.band == "arcade" then ST.outlined(b.text, 13, false, true) end
			elseif on then
				b:SetBackdropColor(0.23, 0.10, 0.06, 1)
				b:SetBackdropBorderColor(COLORS.border[1], COLORS.border[2], COLORS.border[3], 1)
				b.text:SetTextColor(1, 1, 1)
			else
				b:SetBackdropColor(COLORS.field[1], COLORS.field[2], COLORS.field[3], 1)
				b:SetBackdropBorderColor(COLORS.border[1], COLORS.border[2], COLORS.border[3], 1)
				if SKIN.band == "arcade" then ST.outlined(b.text, 13, true, true) end
				b.text:SetTextColor(COLORS.muted[1], COLORS.muted[2], COLORS.muted[3])
			end
			b.under:SetShown(on and SKIN.band == "original")
		end
		if line then line:SetText(note(picked)) end
	end
	for i, o in ipairs(options) do
		local b = CreateFrame("Button", nil, f, "BackdropTemplate")
		b:SetBackdrop({ bgFile = WHITE, edgeFile = WHITE, edgeSize = 1 })
		b:SetBackdropBorderColor(COLORS.border[1], COLORS.border[2], COLORS.border[3], 1)
		b.key = o[1]
		b.text = text(b, 13)
		b.text:SetPoint("CENTER")
		b.text:SetJustifyH("CENTER")
		b.text:SetText(o[2])
		b.under = b:CreateTexture(nil, "OVERLAY")
		b.under:SetColorTexture(COLORS.accent[1], COLORS.accent[2], COLORS.accent[3], 1)
		b.under:SetPoint("BOTTOMLEFT", 1, 1)
		b.under:SetPoint("BOTTOMRIGHT", -1, 1)
		b.under:SetHeight(2)
		local hl = b:CreateTexture(nil, "HIGHLIGHT")
		hl:SetAllPoints()
		fade(hl, "VERTICAL", { 1, 1, 1, 0.07 }, { 1, 1, 1, 0.01 })
		b:SetScript("OnClick", function()
			set(o[1])
			refresh()
			changed()
		end)
		if onHover then b:SetScript("OnEnter", function() onHover(o[1]) end) end
		buttons[i] = b
	end
	refresh()
	return {
		frame = f, refresh = refresh, label = label, desc = note and note(get()) or nil,
		fit = function(width)
			local w = (width - (#buttons - 1) * -1) / #buttons
			for i, b in ipairs(buttons) do
				b:ClearAllPoints()
				b:SetPoint("TOPLEFT", f, "TOPLEFT", math.floor((i - 1) * (w - 1)), -top)
				b:SetSize(math.floor(w), 30)
			end
			local h = top + 30
			if line then
				line:ClearAllPoints()
				line:SetPoint("TOPLEFT", f, "TOPLEFT", 0, -(h + 8))
				line:SetWidth(width)
				h = h + 8 + math.max(14, line:GetStringHeight() or 14)
			end
			return h
		end,
	}
end

-- The theme: Spicy (our window and cards) or Classic WoW ("classic": /sks opens WoW's Options >
-- AddOns, see ui.openPreferred, and the Kudos and help cards take WoW's tooltip look, Kudos.lua).
-- Not the same thing as Classic *mode* (ui.mode: fewer features).
-- Classic WoW is the default (nil); Modern is saved as "spicy", its name before 2.7.0
function ui.theme() return P().theme == "spicy" and "spicy" or "classic" end
-- What a popup was built in: "classic", or Modern with its style ("spicy:arcade"), so a new style
-- builds it again (and picks up the style's colours first)
function ui.lookKey()
	ST.apply()
	return ui.theme() == "classic" and "classic" or ("spicy:" .. SKIN.key)
end
-- The Modern theme's style (profile.uistyle, nil for the Original), and picking one: whatever is open
-- is built again in it
function ui.style() ST.apply() return ST.STYLES[P().uistyle] and P().uistyle or "original" end
-- The callouts' look in the Modern style picked, or nil (Classic WoW, the Original, or "Match my
-- style" off: the font and fire colours as set); and capitals that keep WoW's colour codes
function ui.calloutLook()
	if ui.theme() ~= "spicy" or (P().fx and P().fx.keepCallouts) then return nil end
	local st = ST.STYLES[ui.style()]
	return st and st.callout or nil
end
function ui.upper(t) return ST.upper(t) end
ui.styles = ST.STYLES -- (for the smoke test)
function ui.styleOrder() return ST.ORDER end
function ui.setStyle(key)
	if not ST.STYLES[key] or key == ui.style() then return end
	P().uistyle = key ~= "original" and key or nil
	ST.apply()
	-- (the window's locals come later in the file: ui.rebuild, by ui.reset, reaches them)
	C_Timer.After(0, function()
		if ui.rebuild then ui.rebuild() end
		if ui.applyTheme then ui.applyTheme() end
	end)
end
function ui.setTheme(theme)
	local before = ui.theme()
	P().theme = theme == "spicy" and "spicy" or nil
	if ui.theme() ~= before and ui.applyTheme then ui.applyTheme() end
end
local function themeChoice()
	return segmented(nil, { { "classic", "Classic WoW" }, { "spicy", "Modern" } }, ui.theme, ui.setTheme, function(key)
		if key == "classic" then
			return "Fits in with WoW's own UI: /sks opens Options > AddOns, and Kudos and help cards look like WoW's tooltips."
		end
		return "Our own window with bold, colourful cards. /sks opens this window."
	end)
end

-- The Modern styles, as a row of tiles each drawn in its own style: its ground, edge and accent, its
-- name in its heading font and three of its colours. A click switches (ui.setStyle).
function ST.picker()
	local f = CreateFrame("Frame", nil, UIParent)
	local tiles = {}
	ST.ink.off = true
	for i, key in ipairs(ST.ORDER) do
		local st = ST.STYLES[key]
		local c = st.colors
		local b = CreateFrame("Button", nil, f, "BackdropTemplate")
		b:SetBackdrop({ bgFile = WHITE, edgeFile = WHITE, edgeSize = 2 })
		b:SetBackdropColor(c.panel[1], c.panel[2], c.panel[3], 1)
		b:SetBackdropBorderColor(c.border[1], c.border[2], c.border[3], 1)
		local top = b:CreateTexture(nil, "ARTWORK")
		top:SetPoint("TOPLEFT", 2, -2)
		top:SetPoint("TOPRIGHT", -2, -2)
		top:SetHeight(4)
		top:SetColorTexture(c.accent[1], c.accent[2], c.accent[3], 1)
		b.name = b:CreateFontString(nil, "OVERLAY")
		local head = st.head:find("\\", 1, true) and st.head or (ST.FONTS .. st.head .. ".ttf")
		b.name:SetFont(head, math.floor(15 * (st.headScale or 1) + 0.5), st.light and "" or "OUTLINE")
		local tc = st.light and c.text or c.gold
		b.name:SetTextColor(tc[1], tc[2], tc[3])
		b.name:SetPoint("LEFT", b, "TOPLEFT", 10, -24)
		b.name:SetJustifyH("LEFT")
		b.name:SetWordWrap(false)
		local nm = st.short or st.label
		b.name:SetText(st.caps and ST.upper(nm) or nm)
		for j, k in ipairs({ "accent", "gold", "hot" }) do
			local sw = b:CreateTexture(nil, "ARTWORK")
			sw:SetSize(12, 12)
			sw:SetPoint("BOTTOMLEFT", 10 + (j - 1) * 16, 10)
			sw:SetColorTexture(c[k][1], c[k][2], c[k][3], 1)
		end
		-- (the picked one: a tick in its accent, bottom right, clear of the swatches on a narrow tile)
		b.check = b:CreateTexture(nil, "OVERLAY")
		b.check:SetTexture("Interface\\Buttons\\UI-CheckBox-Check")
		b.check:SetSize(20, 20)
		b.check:SetVertexColor(c.accent[1], c.accent[2], c.accent[3])
		b.check:SetPoint("BOTTOMRIGHT", -4, 4)
		local hl = b:CreateTexture(nil, "HIGHLIGHT")
		hl:SetAllPoints()
		hl:SetColorTexture(1, 1, 1, 0.06)
		b:SetScript("OnClick", function() ui.setStyle(key) end)
		b.key = key
		tiles[i] = b
	end
	ST.ink.off = false
	local function refresh()
		for _, b in ipairs(tiles) do
			local on = b.key == ui.style()
			local c = ST.STYLES[b.key].colors
			-- (only the picked one has a bright edge, in its accent; the rest a quiet one, as a
			-- light border like the label's cream reads as picked)
			local e = on and c.accent or { c.panel[1] + 0.12, c.panel[2] + 0.11, c.panel[3] + 0.12 }
			b:SetBackdropBorderColor(e[1], e[2], e[3], 1)
			b.check:SetShown(on)
		end
	end
	refresh()
	return {
		frame = f, refresh = refresh, label = "Style",
		fit = function(width)
			local w = math.floor((width - (#tiles - 1) * 10) / #tiles)
			for i, b in ipairs(tiles) do
				b:ClearAllPoints()
				b:SetPoint("TOPLEFT", f, "TOPLEFT", (i - 1) * (w + 10), 0)
				b:SetSize(w, 66)
				b.name:SetWidth(w - 18)
			end
			return 66
		end,
	}
end

-- The bundles: one choice that sets a group of switches. A mix that matches none shows as Custom.
local BUNDLES = {}
ui.bundles = BUNDLES -- (for the smoke test)
BUNDLES.effects = {
	options = { { "off", "Off" }, { "plain", "Plain" }, { "text", "Text" }, { "spicy", "Spicy" }, { "max", "Max" } },
	levels = {
		off = { screen = false }, plain = { screen = true, fancytext = false, sparkles = false, flash = false },
		text = { screen = true, fancytext = true, sparkles = false, flash = false },
		spicy = { screen = true, fancytext = true, sparkles = true, flash = false },
		max = { screen = true, fancytext = true, sparkles = true, flash = true },
	},
	notes = {
		off = "Nothing on screen. Sounds only.", plain = "Plain red lines, like the original announcer addons.",
		text = "Animated callouts in your font, no sparkles or flash.", spicy = "Animated callouts and a sparkle burst.",
		max = "Everything: animated callouts, a sparkle burst and the screen-edge flash.",
	},
}
function BUNDLES.effects.get()
	local p = P()
	if not p.doscreen then return "off" end
	for key, l in pairs(BUNDLES.effects.levels) do
		if l.screen and (p.fx.fancytext and true or false) == l.fancytext and (p.fx.sparkles and true or false) == l.sparkles
			and (p.fx.flash and true or false) == l.flash then return key end
	end
	return nil
end
function BUNDLES.effects.set(key)
	local l, p = BUNDLES.effects.levels[key], P()
	p.doscreen = l.screen
	if l.screen then p.fx.fancytext, p.fx.sparkles, p.fx.flash = l.fancytext, l.sparkles, l.flash end
end
-- (hovering one shows it in the preview)
function BUNDLES.effects.hover(key)
	local box = ui.previewBox and ui.previewBox()
	if ns.preview and box then
		ns.preview.use(box)
		ns.preview.play("fx:" .. key)
	end
end

BUNDLES.who = {
	options = { { "me", "Just me" }, { "party", "Party" }, { "guild", "Party & guild" }, { "all", "+ friends" } },
	levels = { me = { false, false, false }, party = { true, false, false }, guild = { true, true, false }, all = { true, true, true } },
	notes = {
		me = "Nobody sees your kills, and you don't see anyone's.", party = "Your party sees your kills.",
		guild = "Your party and guild see your kills, and you're on this month's guild board.",
		all = "Your party, guild and friends on your realm see your kills.",
	},
}
function BUNDLES.who.get()
	local s = P().sync
	for key, l in pairs(BUNDLES.who.levels) do
		if (s.shareparty and true or false) == l[1] and (s.shareguild and true or false) == l[2]
			and (s.sharefriends and true or false) == l[3] then return key end
	end
	return nil
end
function BUNDLES.who.set(key)
	local l, s = BUNDLES.who.levels[key], P().sync
	s.shareparty, s.shareguild, s.sharefriends = l[1], l[2], l[3]
end

-- Their kills on my screen: { feed, text, sound, deaths } for party / guild, and for friends
BUNDLES.theirs = {
	options = { { "chat", "Chat only" }, { "normal", "Normal" }, { "loud", "Loud" } },
	levels = {
		chat = { group = { true, false, false, true }, friends = { true, false, false, true } },
		normal = { group = { true, true, false, true }, friends = { true, false, false, true } },
		loud = { group = { true, true, true, true }, friends = { true, false, true, true } },
	},
	notes = {
		chat = "Their kills and deaths show as a line in chat.",
		normal = "Their kills and deaths show in chat and as combat text (friends': chat only).",
		loud = "In chat, as combat text and with their sounds (friends': chat and sounds).",
	},
}
local SOURCE_KEYS = { "feed", "text", "sound", "deaths" }
function BUNDLES.theirs.get()
	local s = P().sync
	for key, l in pairs(BUNDLES.theirs.levels) do
		local match = true
		for _, who in ipairs({ "party", "guild", "friends" }) do
			local want = who == "friends" and l.friends or l.group
			for i, k in ipairs(SOURCE_KEYS) do
				if (s[who][k] and true or false) ~= want[i] then match = false end
			end
		end
		if match then return key end
	end
	return nil
end
function BUNDLES.theirs.set(key)
	local l, s = BUNDLES.theirs.levels[key], P().sync
	for _, who in ipairs({ "party", "guild", "friends" }) do
		local want = who == "friends" and l.friends or l.group
		for i, k in ipairs(SOURCE_KEYS) do s[who][k] = want[i] end
	end
end

BUNDLES.callouts = {
	-- (a mix of your own lights neither and says so, as the other bundles do: no Custom button,
	-- which had nothing to do when clicked)
	options = { { "classic", "The basics" }, { "all", "All the spice" } },
	classic = { "doheadshot", "dofirstblood", "doretribution", "dopancake" },
	extra = { "dobiggame", "docomeback", "dosurprises", "dogank", "doganked", "doflagcap", "doflagsounds", "dobgsummary", "dohealer", "dolifeline" }, -- (not assists: off until turned on, with their own switches)
	notes = {
		classic = "Headshot, First Blood, Retribution and Pancake: the announcer basics.",
		all = "Everything: also Big Game Hunter, ganks, comebacks, surprises, flag sounds and the match summary.",
		custom = "Your own mix, set below.",
	},
}
function BUNDLES.callouts.get()
	local p, allOn, extraOff = P(), true, true
	for _, k in ipairs(BUNDLES.callouts.classic) do if not p[k] then allOn = false end end
	for _, k in ipairs(BUNDLES.callouts.extra) do if p[k] then extraOff = false else allOn = false end end
	local classicOn = true
	for _, k in ipairs(BUNDLES.callouts.classic) do if not p[k] then classicOn = false end end
	if allOn then return "all" end
	if classicOn and extraOff then return "classic" end
	return "custom"
end
function BUNDLES.callouts.set(key)
	local p = P()
	for _, k in ipairs(BUNDLES.callouts.classic) do p[k] = true end
	for _, k in ipairs(BUNDLES.callouts.extra) do p[k] = (key == "all") end
end

-- A bundle as a control
local function bundle(name, label)
	local b = BUNDLES[name]
	return segmented(label, b.options, b.get, b.set, function(key)
		return key and b.notes[key] or "Custom: your own mix, picked below."
	end, b.hover)
end

local function sortedKeys(list, first)
	local keys = {}
	for key in pairs(list) do if key ~= first then keys[#keys + 1] = key end end
	table.sort(keys, function(a, b) return tostring(list[a]) < tostring(list[b]) end)
	if first and list[first] then table.insert(keys, 1, first) end
	return keys
end

local function sample(file) return function() S().playForced(file) end end

-- Shortcuts for settings in the saved profile
local function ptoggle(key, label, desc)
	return toggle(label, desc, function() return P()[key] end, function(v) P()[key] = v end)
end
local function fxtoggle(key, label, desc)
	return toggle(label, desc, function() return P().fx[key] end, function(v) P().fx[key] = v end)
end
-- Callouts in the Modern style's look (on, the default), or as set below whatever the style
function ST.matchToggle()
	local new = ST.newOn() -- (new in 3.0: NEW after its name, until 3.2)
	local item = toggle("Callouts match my style" .. (new and skin.native and ("  " .. ST.NEW_TEXT) or ""),
		"Off: the font below and the fire colours, whatever the style",
		function() return not P().fx.keepCallouts end, function(v) P().fx.keepCallouts = not v or nil end)
	if new and not skin.native and item.title and item.frame then
		local tag = ST.newPill(item.frame)
		tag:SetPoint("LEFT", item.title, "LEFT", math.floor((item.title:GetStringWidth() or 150) + 8), 0)
	end
	return item
end
-- path: { "shareparty" } or { "party", "feed" } inside profile.sync
local function synctoggle(path, label, desc)
	local function tbl()
		local t = P().sync
		for i = 1, #path - 1 do t = t[path[i]] end
		return t
	end
	return toggle(label, desc, function() return tbl()[path[#path]] end, function(v) tbl()[path[#path]] = v end)
end

-- ---------------------------------------------------------------------------------------------
-- Settings window
-- ---------------------------------------------------------------------------------------------
local WIN_W, WIN_H = 940, 790   -- default size (it can be resized; the scale makes it a bit smaller)
local WIN_SCALE = 0.85
local NAV_W = 200
local HEADER_H = 58
local CONTENT_X = NAV_W + 24
local CONTENT_RIGHT = 28        -- space right of the content
local PREVIEW_H = 132

local win, scroll, navButtons, current
local preview = {}
-- Pages are drawn in a host: the settings window, or WoW's own Settings > AddOns panel
-- (ui.registerSettings). Each has its own scroll frame, preview, built pages and current page;
-- the one in use is swapped into the locals above (useHost, below the page code).
local hosts = { window = { preview = preview } }
local host = hosts.window
function ui.previewBox() return preview.box end
local sections = {}

-- The live preview: the chosen font, size, colours and the voice pack's words
local SAMPLES = {
	-- level: the rank index (its colour); multi: the multikill colour; grey: the gank colour
	{ key = "kill", label = "Kill", text = "HEADSHOT!", small = "You killed Rogue!", level = 1, sound = "headshot.ogg" },
	{ key = "rank", label = "Rank", text = "KILLING SPREE!", small = "You killed Mage! (3 in a row)", level = 2, sound = "killingspree.ogg" },
	{ key = "multi", label = "Multi", text = "TRIPLE KILL!", small = "You killed Priest!", multi = true, sound = "triplekill.ogg" },
	{ key = "payback", label = "Payback", text = "RETRIBUTION!", small = "You killed the Warrior who killed you", level = 4, sound = "retribution.ogg" },
	{ key = "big", label = "Godlike", text = "GODLIKE!", small = "You killed Paladin! (9 in a row)", level = 6, sound = "godlike.ogg" },
	{ key = "gank", label = "Gank", text = "Bully!", small = "You ganked a level 12 Gnome.", grey = true, sound = "gank.ogg" },
}

-- The preview follows the page: each page shows samples of its own feature (or none).
--   big / small: the two lines; color: the big line's colour; play(): its sound; show(): in game
local function kudosRow(...)
	local out = {}
	for _, id in ipairs({ ... }) do out[#out + 1] = ns.kudos and ns.kudos.emoji(id, 26) or id end
	return table.concat(out, "  ")
end
local PREVIEW_SETS = {
	callouts = SAMPLES,
	kudos = {
		{ label = "Friend's kill", big = function() return kudosRow("laugh", "thumbsup", "clap", "heart", "party") end,
			color = { 1, 0.82, 0.3 }, demo = "offer",
			show = function() if ns.kudos then ns.kudos.preview() end end },
		-- (as the combat text says it: "Name: <emoji>  +count", warmer as kudos stack up)
		{ label = "Kudos I get", big = function() return "Mira: " .. kudosRow("chilli") .. "  +5" end,
			color = function() local _, c = S().kudosStyle(5) return c end, demo = "got",
			show = function() if ns.kudos then ns.kudos.previewGot() end end },
		{ label = "A death", big = function() return "Panda: " .. kudosRow("pray") end,
			color = function() local _, c = S().kudosStyle(1) return c end, demo = "offerDeath",
			show = function() if ns.kudos then ns.kudos.previewDeath() end end },
	},
	challenges = {
		{ label = "Done", demo = "challenge", play = function() if ns.challenges then ns.challenges.jingle() end end,
			show = function()
				core().showText("CHALLENGE COMPLETE!", "done")
				core().celebrate("rank", 3)
				if ns.challenges then
					ns.challenges.jingle()
					ns.challenges.card("Reach a 3 kill streak", "One more today: take down a player 10+ levels above you")
				end
			end },
		{ label = "A friend's", demo = "challengeNote",
			play = function() if ns.challenges then S().playForced(ns.challenges.FRIEND_SOUND) end end,
			show = function()
				core().showText("Bob finished a challenge: Capture a flag", "note")
				if ns.challenges then S().playForced(ns.challenges.FRIEND_SOUND) end
			end },
	},
	aid = {
		{ label = "Need help!", demo = "aid", show = function() if ns.aid then ns.aid.previewRequest() end end },
	},
	kos = {
		{ label = "Sighting", big = "KOS: Grim (60) nearby!", 
			color = { 1, 0.3, 0.3 }, demo = "kosSight",
			play = function() if ns.kos then ns.kos.playSight(P().kos.sightkit, true) end end,
			show = function() core().showText("KOS: Grim (60) nearby!", "death") if ns.kos then ns.kos.playSight(P().kos.sightkit, true) end end },
		{ label = "Payback", big = "GRUDGE SETTLED!", level = 5, sound = "grudge.ogg", demo = "grudge",
			show = function() core().showText("GRUDGE SETTLED!", "rank", 5) S().playForced("grudge.ogg") end },
		{ label = "Nemesis", big = "NEMESIS SLAIN!", level = 6, sound = "nemesis.ogg", demo = "nemesis",
			show = function() core().showText("NEMESIS SLAIN!", "rank", 6) S().playForced("nemesis.ogg") end },
		{ label = "Do not kill", big = "Pal is on your Do not kill list.", 
			color = { 0.4, 0.85, 0.45 }, demo = "dnk", show = function() core().showText("Pal is on your Do not kill list.", "other") end },
	},
	friends = {
		{ label = "Party kill", big = "Bob (60) killed Alice (58)! (3 streak)", 
			color = { 0.55, 0.8, 1 }, demo = "partyKill", show = function() core().preview("other") end },
		{ label = "Guild death", big = "Grug (60) was killed by Orcbro.", 
			color = { 1, 0.4, 0.4 }, demo = "guildDeath", show = function() core().showText("Grug (60) was killed by Orcbro.", "death") end },
		{ label = "Kudos", demo = "offer", show = function() if ns.kudos then ns.kudos.preview() end end },
	},
}
PREVIEW_SETS.war = {
	{ label = "Sighting", big = "AT WAR: Grim of Bad Company nearby!", 
		color = { 1, 0.3, 0.3 }, demo = "warSight",
		play = function() if ns.kos then ns.kos.playSight(P().war.sightkit, true) end end,
		show = function()
			core().showText("AT WAR: Grim of Bad Company nearby!", "death")
			if ns.kos then ns.kos.playSight(P().war.sightkit, true) end
		end },
	{ label = "War kill", big = "+10 Scoville (Bad Company)",
		color = function() local _, c = S().kudosStyle(2) return c end, demo = "warKill",
		play = function() if ns.war then ns.war.play("kill", true) end end,
		show = function() core().showText("+10 Scoville (Bad Company)", "kudos", 2) if ns.war then ns.war.play("kill", true) end end },
	{ label = "Tier up", big = "HABANERO!", level = 6, demo = "warTier",
		play = function() if ns.war then ns.war.play("tier", true) end end,
		show = function() core().showText("HABANERO!", "rank", 6) core().celebrate("rank", 6) if ns.war then ns.war.play("tier", true) end end },
	{ label = "Goal", big = "KILL GOAL REACHED!", level = 6, demo = "warGoal",
		play = function() if ns.war then ns.war.play("goal", true) end end,
		show = function() core().showText("KILL GOAL REACHED!", "rank", 6) core().celebrate("rank", 6) if ns.war then ns.war.play("goal", true) end end },
}
-- Which preview each page shows (none: the page uses the space)
local PREVIEW_FOR = { home = "callouts", classic = "callouts", announcer = "callouts", sound = "callouts", screen = "callouts",
	friends = "friends", aid = "aid", kudos = "kudos", kos = "kos", war = "war", challenges = "challenges" }

-- Hovering a setting plays its moment in the preview (no sound). By page, then the setting's label:
-- a demo's name (Preview.lua's DEMOS), "fx:<effects bundle>", or a callout sample (with fx: the
-- effect switched on for the moment, so you see what it does even while it's off)
local DEMO_ON = { screen = true, fancytext = true }
local DEMO_FOR = {
	screen = {
		["Big callouts on screen"] = SAMPLES[2], ["Animated text"] = { text = "KILLING SPREE!", level = 2, small = "You killed Mage! (3 in a row)", fx = DEMO_ON },
		["Font"] = SAMPLES[2], ["Text size"] = SAMPLES[2],
		["Sparkle burst"] = { text = "TRIPLE KILL!", multi = true, small = "You killed Priest!", fx = { screen = true, fancytext = true, sparkles = true } },
		["Sparkles"] = { text = "TRIPLE KILL!", multi = true, small = "You killed Priest!", fx = { screen = true, fancytext = true, sparkles = true } },
		["How many"] = { text = "TRIPLE KILL!", multi = true, small = "You killed Priest!", fx = { screen = true, fancytext = true, sparkles = true } },
		["Screen-edge flash"] = { text = "GODLIKE!", level = 6, small = "You killed Paladin! (9 in a row)", fx = { screen = true, fancytext = true, flash = true } },
	},
	announcer = {
		["Headshot"] = SAMPLES[1],
		["First Blood"] = { text = "FIRST BLOOD!", level = 3, small = "Your first kill today" },
		["Retribution"] = SAMPLES[4],
		["Big Game Hunter"] = { text = "BIG GAME HUNTER!", level = 5, small = "You took down a level 60 Tauren!" },
		["Comeback"] = { text = "COMEBACK!", level = 3 },
		["Shame ganks"] = SAMPLES[6],
		["Got ganked"] = { text = "You got ganked by Orcbro (60).", kind = "death", color = { 1, 0.3, 0.3 }, small = "" },
		["Pancake"] = { text = "You just PANCAKED from falling or drowning.", kind = "death", color = { 1, 0.3, 0.3 }, small = "" },
		["Flag captures"] = { text = "FLAG CAPTURED!", level = 5, small = "Warsong Gulch" },
		["In battlegrounds"] = { text = "ASSIST!", kind = "assist", color = { 0.55, 0.8, 1 }, small = "Mage died to a teammate" },
		["In world PvP"] = { text = "ASSIST!", kind = "assist", color = { 0.55, 0.8, 1 }, small = "Mage died to a teammate" },
		["Assist sound"] = { text = "ASSIST x2!", kind = "assist", color = { 0.55, 0.8, 1 }, small = "Rogue died to a teammate" },
		["Kill sounds"] = SAMPLES[2],
	},
	sound = { ["Multikills in"] = { text = "TRIPLE KILL!", multi = true, small = "You killed Priest!" } },
	classic = { ["Multikills in"] = { text = "TRIPLE KILL!", multi = true, small = "You killed Priest!" } },
	friends = {
		["Combat text"] = "partyKill", ["Chat feed"] = "partyKill", ["Sounds"] = "partyKill", ["Their deaths"] = "guildDeath",
		["My party"] = "partyKill", ["My guild"] = "partyKill", ["My friends"] = "partyKill",
		["Team combos"] = "teamCombo", ["Seconds between kills"] = "teamCombo",
	},
	aid = {
		["Show friends' help requests"] = "aid", ["Raid warning sound for requests"] = "aid",
		["\"Need help!\" when a player kills you"] = "aid", ["Include where I died"] = "aid",
	},
	kudos = {
		["Kudos popup for friends' kills and deaths"] = "offer", ["Grow upwards"] = "offer", ["Hide in combat"] = "offer",
		["Popup size"] = "offer", ["Card width"] = "offer", ["Show kudos friends send me"] = "got", ["Kudos sounds"] = "got", ["Stacking sound"] = "got",
		["Also post my reactions in chat"] = "offer",
	},
	kos = {
		["KOS list and payback"] = "grudge", ["Nemeses"] = "nemesis", ["Sighting alerts"] = "kosSight", ["Sighting sound"] = "kosSight",
	},
	war = {
		["At War"] = "warKill", ["Sighting alerts"] = "warSight", ["Alert sound"] = "warSight", ["War sounds"] = "warTier",
		["Alerts in cities and inns"] = "warSight",
	},
}
DEMO_FOR.home = { ["Callouts on screen"] = SAMPLES[2], ["Kudos popup"] = "offer", ["Shame ganks"] = SAMPLES[6] }

-- Play a moment on the stage (only while the page shows the preview)
local function demo(what)
	if not (ns.preview and preview.kind and preview.box and preview.box:IsShown()) then return end
	ns.preview.use(preview.box)
	if ns.preview.playing() == what then return end
	ns.preview.play(what)
end

local function refreshPreview()
	if not preview.box or not ui.visible() then return end
	if not preview.kind then return end -- (a page without a preview)
	local set = PREVIEW_SETS[preview.kind] or SAMPLES
	local index = preview.index or 1
	for i, b in ipairs(preview.buttons) do
		local sample = set[i]
		b:SetShown(sample ~= nil and #set > 1)
		if sample then b:SetLabel(sample.label) end
		b:SetBackdropBorderColor(unpack(i == index and COLORS.accent or { 0.38, 0.31, 0.26 }))
	end
	local s = set[index] or set[1]
	if ns.preview then
		ns.preview.use(preview.box)
		ns.preview.play(set == SAMPLES and s or s.demo)
	end
end

-- Any change redraws the preview, and once more shortly after (a font used for the first time
-- can take a moment to load)
local replayToken = 0
changed = function()
	-- once, just after the change (a few switches can change at once), then the font again in
	-- case it needed a moment to load
	replayToken = replayToken + 1
	local token = replayToken
	C_Timer.After(0.1, function()
		if token ~= replayToken then return end
		if ns.preview and ui.visible() and preview.box then ns.preview.use(preview.box) end
		if ns.preview and ns.preview.playing() then ns.preview.replay() else refreshPreview() end
	end)
	C_Timer.After(0.6, function() if token == replayToken and ns.preview then ns.preview.refont() end end)
end

-- left, top, right: where it goes in parent (the window's spot by default)
local function buildPreview(parent, left, top, right)
	left, top, right = left or CONTENT_X, top or (HEADER_H + 14), right or CONTENT_RIGHT
	local box = CreateFrame("Frame", nil, parent, "BackdropTemplate")
	box:SetPoint("TOPLEFT", parent, "TOPLEFT", left, -top)
	box:SetPoint("TOPRIGHT", parent, "TOPRIGHT", -(right + 186), -top)
	box:SetHeight(PREVIEW_H)
	box.keepDark, box.noShadow = true, true
	paint(box, { 0.05, 0.065, 0.06 }, 1)
	if not skin.native then
		box:SetBackdropBorderColor(COLORS.border[1], COLORS.border[2], COLORS.border[3], 1)
	end
	-- (the animated stage, Preview.lua; if it fails the window still opens, without it)
	if ns.preview then ns.preview.attach(box) end
	if ns.preview then ns.preview.FX = BUNDLES.effects.levels end
	-- the label on top of the stage
	local over = CreateFrame("Frame", nil, box)
	over:SetAllPoints()
	over:SetFrameLevel((box:GetFrameLevel() or 1) + 9)
	local tag
	if SKIN.band == "original" or skin.native then
		tag = text(over, 11, COLORS.muted)
		tag:SetPoint("TOPLEFT", 10, -8)
		tag:SetText("LIVE PREVIEW")
	else
		-- the styles: a vignette round the stage, and a broadcast-style LIVE tag with a red dot
		local vig = over:CreateTexture(nil, "BACKGROUND")
		vig:SetPoint("TOPLEFT", 1, -1)
		vig:SetPoint("BOTTOMRIGHT", -1, 1)
		fade(vig, "VERTICAL", { 0, 0, 0, 0.45 }, { 0, 0, 0, 0 })
		local dot = circle(over, 7, "OVERLAY")
		dot:SetColorTexture(1, 0.22, 0.25, 1)
		dot:SetPoint("TOPLEFT", 10, -10)
		local dotGlow = glow(over, { 1, 0.2, 0.25 }, 0.8, "ARTWORK")
		dotGlow:SetPoint("CENTER", dot, "CENTER")
		dotGlow:SetSize(26, 26)
		tag = over:CreateFontString(nil, "OVERLAY")
		ST.ink.off = true -- (over the dark stage, on every style)
		font(tag, 14, "", core().fonts.bebas and core().fonts.bebas.path)
		ST.ink.off = false
		tag:SetTextColor(1, 0.9, 0.86)
		tag:SetPoint("LEFT", dot, "RIGHT", 6, 0)
		tag:SetText("LIVE PREVIEW")
	end

	-- Sample buttons (the page's set): show that moment, and play its sound
	preview.box, preview.tag = box, tag
	preview.buttons = {}
	for i = 1, 6 do
		local b = makeButton(parent, "", function()
			local set = PREVIEW_SETS[preview.kind or "callouts"] or SAMPLES
			local s = set[i]
			if not s then return end
			preview.index = i
			refreshPreview()
			if s.play then s.play() elseif s.sound then S().playForced(s.sound) end
		end, "secondary", 84, 28)
		b:SetPoint("TOPLEFT", box, "TOPRIGHT", 14 + ((i - 1) % 2) * 90, -((math.floor((i - 1) / 2)) * 34))
		preview.buttons[i] = b
	end
	local real = makeButton(parent, "Show in game", function()
		local set = PREVIEW_SETS[preview.kind or "callouts"] or SAMPLES
		local s = set[preview.index or 1] or set[1]
		if set == SAMPLES then S().previewSample(s) elseif s and s.show then s.show() end
	end, "primary", 174, 28)
	real:SetPoint("TOPLEFT", box, "TOPRIGHT", 14, -104)
	preview.real = real
	preview.kind, preview.index = "callouts", 2
end

-- Show the preview this page wants (or none, and the page moves up into its space)
local function setPreviewFor(id)
	local kind = PREVIEW_FOR[id]
	if kind ~= preview.kind then
		preview.kind = kind
		preview.index = kind == "callouts" and 2 or 1
	end
	local shown = kind ~= nil
	if preview.box then
		preview.box:SetShown(shown)
		preview.real:SetShown(shown)
		for _, b in ipairs(preview.buttons) do if not shown then b:Hide() end end
	end
	if host.layout then
		host.layout(shown)
	elseif scroll then
		local top = HEADER_H + 14 + (shown and (PREVIEW_H + 16) or 0)
		scroll:ClearAllPoints()
		scroll:SetPoint("TOPLEFT", win, "TOPLEFT", CONTENT_X, -top)
		scroll:SetPoint("BOTTOMRIGHT", win, "BOTTOMRIGHT", -(CONTENT_RIGHT + 6), 16)
	end
end

-- ---------------------------------------------------------------------------------------------
-- Sections: each returns a list of cards
-- ---------------------------------------------------------------------------------------------
-- Home: the page the window opens on. The voice, snooze and the main features in one place,
-- with shortcuts to the pages that have the rest.
-- Home's welcome (the styles): a small WELCOME BACK over the player's name in Bangers
function ST.heroLine(who)
	local f = CreateFrame("Frame", nil, UIParent)
	local over = f:CreateFontString(nil, "OVERLAY")
	font(over, 14, "", sfont("labelFont"))
	local oc = SKIN.band == "forged" and COLORS.muted or COLORS.accent
	over:SetTextColor(oc[1], oc[2], oc[3])
	over:SetPoint("TOPLEFT", 0, 0)
	over:SetText("WELCOME BACK")
	local name = f:CreateFontString(nil, "OVERLAY")
	headFont(name, 32, core().fonts.bangers and core().fonts.bangers.path)
	name:SetTextColor(1, 0.86, 0.42)
	ST.title(name)
	name:SetShadowOffset(0, -2)
	if name.SetShadowColor then name:SetShadowColor(0.45, 0.08, 0.02, 0.9) end
	name:SetPoint("TOPLEFT", over, "BOTTOMLEFT", 0, -2)
	name:SetText("HEY, " .. string.upper(who) .. "!")
	return { frame = f, height = 52 }
end
-- A number on a small sunk tile, a line of its colour along the bottom, what it counts above that
function ST.statTile(value, label, color)
	local f = CreateFrame("Frame", nil, UIParent, "BackdropTemplate")
	paint(f, COLORS.field, 0.85)
	f:SetBackdropBorderColor(color[1] * 0.4 + 0.08, color[2] * 0.4 + 0.06, color[3] * 0.4 + 0.06, 1)
	local under = f:CreateTexture(nil, "ARTWORK")
	under:SetPoint("BOTTOMLEFT", 1, 1)
	under:SetPoint("BOTTOMRIGHT", -1, 1)
	under:SetHeight(2)
	fade(under, "HORIZONTAL", { color[1], color[2], color[3], 0.9 }, { color[1], color[2], color[3], 0 })
	local v = f:CreateFontString(nil, "OVERLAY")
	headFont(v, 26, core().fonts.bangers and core().fonts.bangers.path)
	v:SetTextColor(math.min(1, color[1] * 0.5 + 0.55), math.min(1, color[2] * 0.5 + 0.5), math.min(1, color[3] * 0.5 + 0.5))
	do local g = SKIN.light and COLORS.text or COLORS.gold v:SetTextColor(g[1], g[2], g[3]) end
	v:SetPoint("TOPLEFT", 12, -8)
	v:SetText(tostring(value))
	-- (the label sits clear of the line along the bottom; smaller in the monospaced style)
	local l = text(f, SKIN.body and 10 or 11, COLORS.muted)
	l:SetPoint("BOTTOMLEFT", 12, 10)
	l:SetPoint("RIGHT", f, "RIGHT", -8, 0)
	l:SetWordWrap(false)
	l:SetText(label)
	return { frame = f, height = 62, label = label }
end

sections[#sections + 1] = { id = "home", label = "Home", hint = "Quick settings", dynamic = true, build = function()
	local cards = {}
	local char = S().myMonth() or {}
	local who = (type(UnitName) == "function" and UnitName("player")) or "you"
	local c = newCard(nil)
	local C = ns.challenges
	local st = C and C.enabled() and ui.mode() ~= "classic" and C.state()
	if skin.native or SKIN.band == "original" then
		c:add(para("|cffffd100Hey, " .. tostring(who) .. "!|r", 20), 0.7)
		c:add(button("What's new", function() ui.openWhatsNew() end), 0.3)
		c:add(para("Best streak this month |cffff8a4a" .. (char.monthBest or 0) .. "|r   ·   Kills this month |cffff8a4a"
			.. (char.monthKills or 0) .. "|r   ·   Kudos received |cffff8a4a" .. (tonumber(P().kudos.got) or 0)
			.. "|r   ·   Version " .. core().VERSION, 12, COLORS.muted), 1)
	else
		-- the styles: a welcome in the style's heading, then this month at a glance on four tiles
		c:add(ST.heroLine(tostring(who)), 0.7)
		c:add(button("What's new", function() ui.openWhatsNew() end), 0.3)
		c:add(ST.statTile(char.monthBest or 0, "Best streak this month", COLORS.accent), 0.25)
		c:add(ST.statTile(char.monthKills or 0, "Kills this month", COLORS.hot), 0.25)
		c:add(ST.statTile(tonumber(P().kudos.got) or 0, "Kudos received", { 1, 0.44, 0.68 }), 0.25)
		if st then
			c:add(ST.statTile(C.doneCount(st.daily) .. "/" .. #st.daily, "Challenges today", COLORS.gold), 0.25)
		else
			c:add(ST.statTile(core().VERSION, "Version", COLORS.violet), 0.25)
		end
	end
	-- today's challenges at a glance
	if st then
		local nextOne
		for _, e in ipairs(st.daily) do if not e.done then nextOne = C.byId[e.id] and C.byId[e.id].text break end end
		c:add(para("Challenges: |cffff8a4a" .. C.doneCount(st.daily) .. "/" .. #st.daily .. "|r today   ·   |cffb98cff"
			.. C.doneCount(st.weekly) .. "/" .. #st.weekly .. "|r this week" .. (nextOne and ("   ·   next: " .. nextOne) or ""), 12), 0.75)
		c:add(button("Challenges", function() ui.show("challenges") end), 0.25)
	end
	cards[#cards + 1] = c

	c = newCard("Theme")
	c.newTag = true -- (the Modern theme's styles, new in 3.0)
	c:add(themeChoice(), 1)
	if ui.theme() == "spicy" and not skin.native then
		c:add(fieldTitle("Modern style: " .. (ST.STYLES[ui.style()].label)), 1)
		c:add(ST.picker(), 1)
	end
	cards[#cards + 1] = c

	c = newCard("Announcer")
	c:add(voicePicker(), 1)
	c:add(button("Test a kill", function() core().runTest("kill") end, "primary"), 0.25)
	cards[#cards + 1] = c

	c = newCard("Snooze sounds")
	local untilTime = S().snoozedUntil()
	c:add(para(untilTime and ("|cffffd100Snoozed until " .. date("%H:%M", untilTime) .. ".|r")
		or "Need some quiet? Snooze every sound for a while.", 13), 1)
	local function snooze(arg)
		return function()
			S().snooze(arg)
			if win and win.snoozeText then
				local t = S().snoozedUntil()
				win.snoozeText:SetText(t and ("Sounds snoozed\nuntil " .. date("%H:%M", t)) or "")
			end
			if ui.updateMinimap then pcall(ui.updateMinimap) end
			C_Timer.After(0, function() ui.show("home", true, true) end)
		end
	end
	c:add(button("30 minutes", snooze("30")), 0.25)
	c:add(button("1 hour", snooze("60")), 0.25)
	c:add(button("2 hours", snooze("120")), 0.25)
	c:add(button("Sounds back on", snooze("off")), 0.25)
	cards[#cards + 1] = c

	c = newCard("Features")
	local function sub(tableName, key, label, desc)
		return toggle(label, desc, function() return P()[tableName][key] end, function(v) P()[tableName][key] = v end)
	end
	c:add(ptoggle("dosound", "Announcer sounds", nil), 0.5)
	c:add(ptoggle("doscreen", "Callouts on screen", nil), 0.5)
	c:add(sub("sync", "shareparty", "Share with my party", nil), 0.5)
	c:add(sub("sync", "shareguild", "Share with my guild", nil), 0.5)
	c:add(sub("kudos", "give", "Kudos popup", "React to friends' kills and deaths"), 0.5)
	c:add(sub("kos", "enabled", "KOS list", "Grudges, nemeses and sightings"), 0.5)
	c:add(sub("aid", "enabled", "Request help", "\"Need help!\" when a player kills you"), 0.5)
	c:add(ptoggle("dogank", "Shame ganks", "Killing a grey-level player"), 0.5)
	c:add(sub("war", "enabled", "At War", "Guild wars, Scoville and alerts"), 0.5)
	cards[#cards + 1] = c

	c = newCard("Go to")
	for _, go in ipairs({ { "sound", "Voice" }, { "announcer", "Callouts" }, { "screen", "Look" }, { "friends", "Sharing" },
		{ "kudos", "Kudos" }, { "kos", "KOS list" }, { "war", "At War" }, { "board", "Guild board" } }) do
		c:add(button(go[2], function() ui.show(go[1]) end), 0.25)
	end
	cards[#cards + 1] = c
	return cards
end }

sections[#sections + 1] = { id = "announcer", label = "Callouts", hint = "Callouts and streaks", build = function()
	local cards = {}
	local c = newCard("When to call it")
	c:add(dropdown("Kill sounds", STYLES, { "dota", "ut" }, function() return P().style end, function(v)
		P().style = v
		C_Timer.After(0, function() ui.show("announcer", true) end)
	end), P().style == "ut" and 0.6 or 1)
	if P().style == "ut" then
		c:add(slider("Kills between sounds", 1, 10, 1, function() return P().utrank end, function(v) P().utrank = v end), 0.4)
	end
	cards[#cards + 1] = c

	-- Callouts: one choice (a bundle), then each switch
	c = newCard("Callouts")
	c:add(bundle("callouts", nil), 1)
	c:more(para("|cffffd100KILLS|r", 11), 1)
	c:more(ptoggle("doheadshot", "Headshot", "Your first kill of a streak"), 0.5)
	c:more(ptoggle("dofirstblood", "First Blood", "Your first kill of the day"), 0.5)
	c:more(ptoggle("doretribution", "Retribution", "Killing someone who killed you in the last hour"), 0.5)
	c:more(ptoggle("dobiggame", "Big Game Hunter", "Killing a player 10+ levels above you"), 0.5)
	c:more(ptoggle("dopancake", "Pancake", "Dying from a fall or drowning"), 0.5)
	c:more(ptoggle("docomeback", "Comeback", "Your first kill after dying 3 times in a row"), 0.5)
	c:more(ptoggle("dosurprises", "Surprises", "Certain moments have a chance to trigger a bonus effect"), 0.5)
	c:more(para("|cffffd100GANKS|r", 11), 1)
	c:more(ptoggle("dogank", "Shame ganks", "Killing a grey-level player (worth no honor)"), 0.5)
	c:more(ptoggle("doganked", "Got ganked", "Killed by a player 10+ levels above you"), 0.5)
	c:more(para("|cffffd100BATTLEGROUNDS|r", 11), 1)
	c:more(ptoggle("dobgguess", "Kills (best guess)", "The game hides killing blows; may count a party member's"), 0.5)
	c:more(ptoggle("dobgsummary", "Match summary", "Your killing blows and best streak at the end"), 0.5)
	c:more(ptoggle("doflagcap", "Flag captures", "\"FLAG CAPTURED!\" when you capture one"), 0.5)
	c:more(ptoggle("doflagsounds", "Flag sounds", "Taken, dropped, returned and captured"), 0.5)
	c:more(button("Preview the summary", function() SlashCmdList.SPICYKILLSTREAKS("summary") end), 0.5)
	c:more(para("|cffffd100ASSISTS|r", 11), 1)
	c:more(ptoggle("doassist", "In battlegrounds",
		"\"ASSIST!\" when an enemy you fought dies to a teammate or your pet, or a teammate you're healing gets a kill"), 0.5)
	c:more(ptoggle("doassistworld", "In world PvP", "The same outside instances"), 0.5)
	do
		local list, order = ns.stingers.choices()
		c:more(dropdown("Assist sound", list, order, function() return P().assistset or "stars" end, function(v)
			P().assistset = v
			ns.core.special.assistPlay = nil -- (Play starts this set from level 1)
			ns.stingers.play(v, 1, true)
		end), 0.7)
		-- Play: one assist, as it comes in game; click again to climb a level
		c:more(button("Play", function() ns.core.special.assistPreview() end), 0.3)
	end
	c:more(para("Each assist within 30 seconds of the last plays the next sound up, until you die. Click Play again to hear it climb.", 12, COLORS.muted), 1)
	cards[#cards + 1] = c

	c = newCard("Streaks")
	c:add(ptoggle("dozonechange", "Reset when changing zone", nil), 0.5)
	c:add(ptoggle("dopve", "Count NPC kills", "Just for you: not shared, no stats, own streak"), 0.5)
	cards[#cards + 1] = c

	c = newCard("Streak ladder")
	local ladder = {
		{ "Headshot", "1", "ffd95a" }, { "Ownage", "2", "ffd95a" }, { "Killing Spree", "3", "ff9a26" },
		{ "Rampage", "4", "ff5a1a" }, { "Dominating", "5", "ff3d3d" }, { "Unstoppable", "6", "ff5fa8" },
		{ "Wicked Sick", "7", "c07bff" }, { "Godlike", "8+", "57e3ff" },
	}
	for _, step in ipairs(ladder) do
		local f = CreateFrame("Frame", nil, UIParent, "BackdropTemplate")
		paint(f, COLORS.field, 1)
		local count = text(f, 24, { 1, 1, 1 })
		count:SetPoint("TOP", 0, -10)
		count:SetJustifyH("CENTER")
		count:SetText(step[2])
		local name = text(f, 11)
		name:SetPoint("BOTTOM", 0, 8)
		name:SetJustifyH("CENTER")
		name:SetText("|cff" .. step[3] .. step[1] .. "|r")
		c:add({ frame = f, height = 66, fit = function(w) name:SetWidth(w - 4) return 66 end }, 1 / #ladder)
	end
	c:add(para("Kills in a row without dying. Godlike plays on every kill from 8 on. There are a couple of secrets too.",
		12, COLORS.muted), 1)
	cards[#cards + 1] = c
	return cards
end }

sections[#sections + 1] = { id = "sound", label = "Voice", hint = "Voice, muting, snooze", build = function()
	local cards = {}
	local c = newCard("Voice")
	c:add(ptoggle("dosound", "Play sounds", nil), 1)
	c:add(voicePicker(), 1)
	c:add(dropdown("Multikills in", MULTIVOICE, MULTIVOICE_ORDER, function() return P().multivoice or "pack" end,
		function(v)
			P().multivoice = v
			S().playForced("triplekill.ogg")
			changed()
		end), 0.7)
	c:add(button("Play it", function() S().playForced("triplekill.ogg") end), 0.3)
	c:more(dropdown("When you die, play", HUMILIATION, HUMILIATION_ORDER, function() return P().humiliationvoice end,
		function(v)
			P().humiliationvoice = v
			S().playForced("humiliation")
		end), 0.7)
	c:more(button("Play it", sample("humiliation")), 0.3)
	for _, o in ipairs(OWN_VOICES) do
		c:more(dropdown(o.label, MULTIVOICE, MULTIVOICE_ORDER, function() return P()[o.key] or "pack" end,
			function(v)
				P()[o.key] = v
				S().playForced(o.file)
			end), 0.7)
		c:more(button("Play it", function() S().playForced(o.file) end), 0.3)
	end
	c:more(dropdown("Sound channel", CHANNELS, CHANNEL_ORDER, function() return P().soundchannel end,
		function(v) P().soundchannel = v end), 0.7)
	c:more(gap(1), 0.3)
	c:more(ptoggle("dodeathsound", "Humiliation when you die", nil), 0.5)
	c:more(ptoggle("doprepare", "\"Prepare\" before a battleground or duel", nil), 0.5)
	cards[#cards + 1] = c

	c = newCard("Quiet time")
	c:add(para("Mute sounds in", 12, COLORS.muted), 1)
	c:add(ptoggle("mutebg", "Battlegrounds", nil), 0.34)
	c:add(ptoggle("mutedungeon", "Dungeons", nil), 0.33)
	c:add(ptoggle("muteraid", "Raids", nil), 0.33)
	local t = S().snoozedUntil()
	c:add(para(t and ("|cffffd100Snoozed|r until " .. date("%H:%M", t) .. ". Text and effects still show.")
		or "Snooze all sounds for a while:", 13), 1)
	local function snooze(arg) return function() S().snooze(arg) ui.show("sound", true) end end
	c:add(button("30 minutes", snooze(30)), 0.25)
	c:add(button("1 hour", snooze(60)), 0.25)
	c:add(button("Wake up", snooze("off"), "primary"), 0.25)
	cards[#cards + 1] = c
	return cards
end }

sections[#sections + 1] = { id = "screen", label = "Look", hint = "Text, effects, position", build = function()
	local cards = {}
	local c = newCard("Where kills show")
	c:add(ptoggle("doscreen", "Big callouts on screen", nil), 0.5)
	c:add(ptoggle("dochat", "A line in chat", nil), 0.5)
	c:add(edit("Kill text  ($k you, $v victim, $s streak)", function() return P().kstext end,
		function(v) P().kstext = v end), 1)
	cards[#cards + 1] = c

	-- Effects: one choice (a bundle), the font and size, then each switch
	c = newCard("Effects")
	c:add(bundle("effects", nil), 1)
	local choices = S().fontChoices()
	c:add(dropdown("Font", choices, sortedKeys(choices, "bangers"), function() return P().fx.font end,
		function(v) P().fx.font = v end), 0.5)
	c:add(slider("Text size", 0.5, 2, 0.05, function() return P().fx.scale end, function(v) P().fx.scale = v end, true), 0.5)
	if ui.theme() == "spicy" then c:add(ST.matchToggle(), 1) end
	c:more(fxtoggle("fancytext", "Animated text", "Off: simple red lines, like the original addon"), 1)
	c:more(fxtoggle("sparkles", "Sparkle burst", "Bigger for new ranks and multikills"), 1)
	c:more(dropdown("Sparkles", SPARKLES, SPARKLE_ORDER, function() return P().fx.sparklestyle end,
		function(v) P().fx.sparklestyle = v end), 0.5)
	c:more(slider("How many", 5, 80, 1, function() return P().fx.sparklecount end,
		function(v) P().fx.sparklecount = v end), 0.5)
	c:more(fxtoggle("flash", "Screen-edge flash", "On multikills and big streaks"), 1)
	cards[#cards + 1] = c

	c = newCard("Position")
	c:add(button("Unlock to move", function() core().unlock(true) core().chat("Drag the orange box, then press Lock.") end), 0.25)
	c:add(button("Lock", function() core().unlock(false) end), 0.25)
	c:add(button("Reset position", function()
		P().fx.x, P().fx.y = core().defaults.profile.fx.x, core().defaults.profile.fx.y
		core().placeAnchor()
	end), 0.25)
	c:add(button("Show in game", function() core().preview("big") end, "primary"), 0.25)
	cards[#cards + 1] = c
	return cards
end }

-- Simple mode ("classic" in code): every setting the announcer has, on one page (Full spreads them
-- over several). Shown as Full and Simple since 2.7.0, so they aren't confused with the Classic WoW
-- and Modern themes.
sections[#sections + 1] = { id = "classic", label = "Simple", hint = "The announcer", icon = "announcer",
	classicOnly = true, dynamic = true, build = function()
	local cards = {}
	local c = newCard(nil)
	c:add(para("|cffffd100Simple mode|r: the announcer and your kill streaks, with voices and combat text. "
		.. "Everything is on this page.", 14), 1)
	c:add(para("|cffff8a4aFull mode|r adds Kudos for your friends' kills, a KOS list, guild wars, the guild board "
		.. "and more.", 13, COLORS.muted), 0.7)
	c:add(button("Switch to Full", function() ui.setMode("modern") end, "primary"), 0.3)
	cards[#cards + 1] = c

	c = newCard("Theme")
	c.newTag = true -- (the Modern theme's styles, new in 3.0)
	c:add(themeChoice(), 1)
	cards[#cards + 1] = c

	c = newCard("Voice")
	c:add(ptoggle("dosound", "Play sounds", nil), 0.5)
	c:add(ptoggle("dodeathsound", "Humiliation when you die", nil), 0.5)
	c:add(voicePicker(), 1)
	c:add(dropdown("Multikills in", MULTIVOICE, MULTIVOICE_ORDER, function() return P().multivoice or "pack" end,
		function(v) P().multivoice = v S().playForced("triplekill.ogg") end), 0.7)
	c:add(button("Play it", function() S().playForced("triplekill.ogg") end), 0.3)
	c:add(dropdown("When you die, play", HUMILIATION, HUMILIATION_ORDER, function() return P().humiliationvoice end,
		function(v) P().humiliationvoice = v S().playForced("humiliation") end), 0.7)
	c:add(button("Play it", sample("humiliation")), 0.3)
	for _, o in ipairs(OWN_VOICES) do
		c:add(dropdown(o.label, MULTIVOICE, MULTIVOICE_ORDER, function() return P()[o.key] or "pack" end,
			function(v) P()[o.key] = v S().playForced(o.file) end), 0.7)
		c:add(button("Play it", function() S().playForced(o.file) end), 0.3)
	end
	c:add(dropdown("Sound channel", CHANNELS, CHANNEL_ORDER, function() return P().soundchannel end,
		function(v) P().soundchannel = v end), 0.5)
	cards[#cards + 1] = c

	c = newCard("Callouts")
	c:add(dropdown("Kill sounds", STYLES, { "dota", "ut" }, function() return P().style end, function(v)
		P().style = v
		C_Timer.After(0, function() ui.show("classic", true, true) end)
	end), P().style == "ut" and 0.6 or 1)
	if P().style == "ut" then
		c:add(slider("Kills between sounds", 1, 10, 1, function() return P().utrank end, function(v) P().utrank = v end), 0.4)
	end
	c:add(ptoggle("doheadshot", "Headshot", "Your first kill of a streak"), 0.5)
	c:add(ptoggle("dofirstblood", "First Blood", "Your first kill of the day"), 0.5)
	c:add(ptoggle("doretribution", "Retribution", "Killing someone who killed you in the last hour"), 0.5)
	c:add(ptoggle("dopancake", "Pancake", "Dying from a fall or drowning"), 0.5)
	c:add(ptoggle("dosurprises", "Surprises", "Certain moments have a chance to trigger a bonus effect"), 0.5)
	c:add(ptoggle("dozonechange", "Reset streaks when changing zone", nil), 0.5)
	c:add(ptoggle("dopve", "Count NPC kills", "Just for you, handy for trying it out"), 0.5)
	cards[#cards + 1] = c

	c = newCard("On screen")
	c:add(ptoggle("doscreen", "Big callouts on screen", nil), 0.5)
	c:add(ptoggle("dochat", "A line in chat", nil), 0.5)
	c:add(fxtoggle("fancytext", "Animated text", "Off: simple red lines"), 0.5)
	c:add(fxtoggle("sparkles", "Sparkle burst", nil), 0.5)
	c:add(fxtoggle("flash", "Screen-edge flash", nil), 0.5)
	c:add(gap(1), 0.5)
	local choices = S().fontChoices()
	c:add(dropdown("Font", choices, sortedKeys(choices, "bangers"), function() return P().fx.font end,
		function(v) P().fx.font = v end), 0.5)
	c:add(slider("Text size", 0.5, 2, 0.05, function() return P().fx.scale end, function(v) P().fx.scale = v end, true), 0.5)
	if ui.theme() == "spicy" then c:add(ST.matchToggle(), 1) end
	c:add(button("Move the text", function() core().unlock(true) core().chat("Drag the orange box, then press Lock.") end), 0.25)
	c:add(button("Lock", function() core().unlock(false) end), 0.25)
	c:add(button("Show in game", function() core().preview("big") end, "primary"), 0.25)
	cards[#cards + 1] = c

	c = newCard("Quiet time")
	c:add(ptoggle("mutebg", "Mute in battlegrounds", nil), 0.34)
	c:add(ptoggle("mutedungeon", "In dungeons", nil), 0.33)
	c:add(ptoggle("muteraid", "In raids", nil), 0.33)
	local t = S().snoozedUntil()
	c:add(para(t and ("|cffffd100Snoozed|r until " .. date("%H:%M", t) .. ".") or "Snooze all sounds for a while:", 13), 1)
	local function snooze(arg) return function() S().snooze(arg) ui.show("classic", true, true) end end
	c:add(button("30 minutes", snooze(30)), 0.25)
	c:add(button("1 hour", snooze(60)), 0.25)
	c:add(button("Sounds back on", snooze("off")), 0.25)
	cards[#cards + 1] = c
	return cards
end }

sections[#sections + 1] = { id = "friends", label = "Sharing", hint = "Party, guild and friends", build = function()
	local cards = {}
	-- Sharing: two choices (bundles), then each switch
	local c = newCard("Sharing")
	c:add(segmented("Who sees my kills", BUNDLES.who.options, BUNDLES.who.get, BUNDLES.who.set), 1)
	c:add(segmented("Their kills on my screen", BUNDLES.theirs.options, BUNDLES.theirs.get, BUNDLES.theirs.set,
		function()
			local who, theirs = BUNDLES.who.get(), BUNDLES.theirs.get()
			local first = who and BUNDLES.who.notes[who] or "You share your own mix."
			if who == "me" then return first end
			return first .. " " .. (theirs and BUNDLES.theirs.notes[theirs] or "Their kills show your own mix.")
		end), 1)
	c:add(para("Only players running Spicy Kill Streaks see anything.", 12, COLORS.muted), 1)
	c:add(synctoggle({ "limitganks" }, "Limit lowbie kill spam", "After 3 ganks in 2 minutes, share them in one bundle every 5 minutes"), 1)
	c:add(synctoggle({ "sharezone" }, "Say where I die", "Your deaths in their chat end with the zone or dungeon"), 1)
	c:more(para("|cffffd100SHARE WITH|r", 11), 1)
	c:more(synctoggle({ "shareparty" }, "My party", "Also raids"), 0.34)
	c:more(synctoggle({ "shareguild" }, "My guild", "And the guild board"), 0.33)
	c:more(synctoggle({ "sharefriends" }, "My friends", "On your realm and faction"), 0.33)
	for _, who in ipairs({ { "party", "PARTY MEMBERS' KILLS" }, { "guild", "GUILD MEMBERS' KILLS" }, { "friends", "FRIENDS' KILLS" } }) do
		c:more(para("|cffffd100" .. who[2] .. "|r", 11), 1)
		c:more(synctoggle({ who[1], "feed" }, "Chat feed", nil), 0.25)
		c:more(synctoggle({ who[1], "text" }, "Combat text", nil), 0.25)
		c:more(synctoggle({ who[1], "sound" }, "Sounds", nil), 0.25)
		c:more(synctoggle({ who[1], "deaths" }, "Their deaths", nil), 0.25)
	end
	cards[#cards + 1] = c

	-- Team combos (Combo.lua): the party's kills chained into one TEAM COMBO
	local CB = ns.combo
	if CB then
		local function C() return CB.cfg() end
		c = newCard("Team combos")
		c.newTag = true -- (new in 3.0)
		c:add(para("Kills by anyone in your party within a few seconds chain into one TEAM COMBO on everyone's screen: "
			.. "who got them, a chilli a kill, and a bar that drains until the chain breaks. Party members need Spicy Kill Streaks to see it.",
			12, COLORS.muted), 1)
		c:add(toggle("Team combos", "Two or more of you, kills a few seconds apart",
			function() return C().enabled ~= false end, function(v) C().enabled = v end), 0.5)
		c:add(slider("Seconds between kills", CB.WINDOW_MIN, CB.WINDOW_MAX, 1, function() return CB.ownWindow() end,
			function(v)
				C().window = v
				if CB.weLead() then CB.announceSoon() end
			end), 0.5)
		do
			local lead = CB.leaderSetting()
			c:add(para(lead and ("In this group " .. (lead.name or "the leader") .. " leads, so their " .. lead.window
				.. " seconds count for everyone.")
				or "In a group, the party leader's setting counts for everyone, so every screen shows the same combo.",
				12, COLORS.muted), 1)
		end
		do
			local list, order = ns.stingers.choices()
			c:add(dropdown("Sound", list, order, function() return C().sound or "inferno" end, function(v)
				C().sound = v
				ns.stingers.play(v, 3, true)
			end), 0.7)
			c:add(button("Play", function() ns.stingers.ladder(C().sound or "inferno") end), 0.3)
		end
		c:add(toggle("Summary in chat", "When a combo ends: who got how many, and the MVP",
			function() return C().chat ~= false end, function(v) C().chat = v end), 1)
		c:add(button("Show", function() CB.demo() end), 0.34)
		c:add(button("Move", function() CB.unlock(not (CB.card and CB.card.moving)) end), 0.33)
		c:add(button("Reset", function() CB.resetCard() end), 0.33)
		local r = ns.records and ns.records.mine()
		if r and r.teamCombo and (r.teamCombo.v or 0) > 0 then c.note = "Your biggest team combo: x" .. r.teamCombo.v end
		cards[#cards + 1] = c
	end

	-- Instances: allies' kills and deaths on screen in dungeons and raids (battlegrounds can't share)
	c = newCard("Instances")
	c:add(para("Turn these on to see your allies' kills and deaths on screen while you're in an instance. "
		.. "They always show in chat.", 12, COLORS.muted), 1)
	local bg = toggle("Battlegrounds", "Sharing is disabled in battlegrounds due to Blizzard limitations",
		function() return false end, function() end)
	bg.frame:SetAlpha(0.45)
	bg.frame:EnableMouse(false)
	c:add(bg, 0.34)
	c:add(synctoggle({ "dungeonfeed" }, "Dungeons", nil), 0.33)
	c:add(synctoggle({ "raidfeed" }, "Raids", nil), 0.33)
	cards[#cards + 1] = c

	c = newCard("Guild extras")
	c:add(synctoggle({ "logincount" }, "At login, count guildmates using it", nil), 0.5)
	c:add(synctoggle({ "loginboard" }, "At login, show the top 3 killers", nil), 0.5)
	c:add(synctoggle({ "updatenotice" }, "Tell me when a newer version is out", nil), 1)
	c:add(button("Send a test kill", function() core().sendTestSync() end), 0.3)
	c:add(button("Who runs it?", function() core().versionCheck() end), 0.3)
	cards[#cards + 1] = c

	-- Online friends: who runs it, and per friend "Share with them" / "Show their kills"
	local F = ns.friends
	if F then
		c = newCard("Friends with Spicy Kill Streaks")
		local list = F.withSKS()
		c:add(para(#list == 0 and "No online friends with Spicy Kill Streaks found yet. They're found by themselves when "
			.. "My friends is on (at login and when a friend comes online), or press Who runs it?."
			or "Switch a friend off to stop sharing with them, or to stop showing their kills.", 12, COLORS.muted), 0.7)
		c:add(button("Who runs it?", function()
			local asked = F.check()
			core().chat("Asked " .. asked .. " online friend" .. (asked == 1 and "" or "s") .. " whether they run it.")
			C_Timer.After(3, function() ui.show("friends", true) end)
		end), 0.3)
		do
			for _, f in ipairs(list) do
				local st = F.status[(strsplit("-", f.key))]
				local status = "|cff5aff7aSKS " .. (st.version or "?") .. "|r" .. (st.sharing and " · sharing" or " · not sharing")
				c:add(para(f.label .. (f.bnet and " |cff9a8f86(Battle.net)|r" or "") .. "\n" .. status, 12), 0.4)
				c:add(toggle("Share with them", nil, function() return F.pref(f.name).share end,
					function(v) F.setPref(f.name, "share", v) end), 0.3)
				c:add(toggle("Show their kills", nil, function() return F.pref(f.name).show end,
					function(v) F.setPref(f.name, "show", v) end), 0.3)
			end
		end
		cards[#cards + 1] = c

		c = newCard("Muted players")
		local names = {}
		for key, name in pairs(F.mutedList()) do names[#names + 1] = { key = key, name = type(name) == "string" and name or key } end
		table.sort(names, function(a, b) return a.key < b.key end)
		c:add(para("Muted players' kills, deaths, kudos and help requests aren't shown.\n"
			.. "To mute someone: press |cffffd100Mute|r next to them on the Guild board, or type |cffffd100/sks mute name|r.",
			12, COLORS.muted), 1)
		if #names == 0 then
			c:add(para("Nobody muted.", 12, COLORS.muted), 1)
		end
		for _, m in ipairs(names) do
			c:add(para(m.name, 13), 0.7)
			c:add(button("Unmute", function() F.mute(m.key, false) ui.show("friends", true) end), 0.3)
		end
		cards[#cards + 1] = c
		F.onStatus = function()
			local win = _G.SpicyKillStreaksWindow
			if ui.current == "friends" and ui.visible() then ui.show("friends", true) end
		end
	end
	return cards
end, dynamic = true }

-- Request help (Aid.lua): "Need help!" for your party and guild when a player kills you
sections[#sections + 1] = { id = "aid", label = "Request help", hint = "Call for backup", build = function()
	local cards = {}
	local c = newCard("Request help")
	local function atoggle(key, label, desc)
		return toggle(label, desc, function() return P().aid[key] end, function(v) P().aid[key] = v end)
	end
	c:add(atoggle("enabled", "\"Need help!\" when a player kills you", "Asks your party and guild; not from battlegrounds"), 0.5)
	c:add(atoggle("receive", "Show friends' help requests", "With On my way and a waypoint"), 0.5)
	c:add(atoggle("location", "Include where I died", "Your map position (the zone is always included)"), 0.5)
	c:add(atoggle("sound", "Raid warning sound for requests", nil), 0.5)
	c:add(atoggle("chat", "Also post my request in chat", "Everyone sees it; once a minute at most"), 1)
	c:add(para("Kill the player who killed a friend who asked, and you've AVENGED them.", 12, COLORS.muted), 1)
	c:add(button("Preview my request", function() if ns.aid then ns.aid.previewOffer() end end), 0.5)
	c:add(button("Preview a friend's request", function() if ns.aid then ns.aid.previewRequest() end end), 0.5)
	cards[#cards + 1] = c

	return cards
end }

sections[#sections + 1] = { id = "kudos", label = "Kudos", hint = "React to friends' kills", build = function()
	local cards = {}
	local function ktoggle(key, label, desc)
		return toggle(label, desc, function() return P().kudos[key] end, function(v) P().kudos[key] = v end)
	end
	local sync = P().sync
	local c = newCard(nil)
	c:add(para("Kudos need sharing with your party or guild switched on (Sharing page)."
		.. ((sync.shareparty or sync.shareguild) and "" or "  |cffff7733Both are off right now.|r"), 13), 1)
	c:add(para("Reactions only reach the friend you send them to (and anyone in chat, if you post there). "
		.. "Kudos received so far: |cffffd100" .. (tonumber(P().kudos.got) or 0) .. "|r", 12, COLORS.muted), 1)
	cards[#cards + 1] = c

	c = newCard("Kudos")
	c:add(ktoggle("give", "Kudos popup for friends' kills and deaths",
		"Ten emoji to pick from, for kills and deaths alike. A chilli splashes chillies across their screen"), 1)
	c:add(ktoggle("sound", "Kudos sounds"), 0.5)
	do
		local list, order = ns.stingers.choices({ { "toasts", "Loot toasts (3 and 5)" } })
		c:add(dropdown("Stacking sound", list, order, function() return P().kudos.stinger or "toasts" end, function(v)
			P().kudos.stinger = v
			if v ~= "toasts" then ns.stingers.play(v, 1, true) end
		end), 0.7)
		c:add(button("Play", function()
			local v = P().kudos.stinger or "toasts"
			if v == "toasts" then
				local toasts = ns.kudos and ns.kudos.STACK_SOUNDS
				if toasts then ns.core.special.playForced(toasts[3]) end
			else
				ns.stingers.ladder(v)
			end
		end), 0.3)
	end
	c:more(ktoggle("receive", "Show kudos friends send me", nil), 0.5)
	c:more(ktoggle("chat", "Also post my reactions in chat", "Everyone sees it; one every 15 seconds at most"), 1)
	cards[#cards + 1] = c

	c = newCard("Popup")
	c:add(slider("Popup size", 0.6, 1.2, 0.05, function() return P().kudos.scale or 0.85 end,
		function(v) if ns.kudos then ns.kudos.setScale(v) else P().kudos.scale = v end end, true), 0.5)
	c:add(slider("Card width", 180, 380, 10, function() return P().kudos.width or 260 end,
		function(v) if ns.kudos then ns.kudos.setWidth(v) else P().kudos.width = v end end), 0.5)
	c:add(toggle("Grow upwards", "New cards stack up from the popup's spot instead of down",
		function() return P().kudos.growup end, function(v) if ns.kudos then ns.kudos.setGrowUp(v) else P().kudos.growup = v end end), 0.5)
	c:add(toggle("Hide in combat", "Fades out when a fight starts, back after (kudos you get still flash)",
		function() return P().kudos.combathide end, function(v)
			P().kudos.combathide = v
			if not v and ns.kudos then ns.kudos.fadeHolder(1) end
		end), 0.5)
	c:add(para("Move it any time: mouse over the spot where cards appear and drag the handle.", 12, COLORS.muted), 1)
	c:add(button("Unlock to move", function()
		if not ns.kudos then return end
		ns.kudos.unlock(true)
		ns.kudos.preview()
		core().chat("Drag the Kudos popup by its bar where you want it, then press Lock.")
	end), 0.34)
	c:add(button("Lock", function() if ns.kudos then ns.kudos.unlock(false) end end), 0.33)
	c:add(button("Reset position", function() if ns.kudos then ns.kudos.resetPosition() end end), 0.33)
	cards[#cards + 1] = c

	c = newCard("Preview")
	c:add(button("Friends' kills", function() if ns.kudos then ns.kudos.preview() end end), 0.34)
	c:add(button("Kudos I get", function() if ns.kudos then ns.kudos.previewGot() end end), 0.33)
	c:add(button("A death", function() if ns.kudos then ns.kudos.previewDeath() end end), 0.33)
	cards[#cards + 1] = c
	return cards
end, dynamic = true }

sections[#sections + 1] = { id = "kos", label = "KOS list", hint = "Grudges and nemeses", build = function()
	local cards = {}
	local K = ns.kos
	local function kt(key, label, desc)
		return toggle(label, desc, function() return P().kos[key] end, function(v) P().kos[key] = v end)
	end
	local c = newCard(nil)
	c:add(para("Your kill-on-sight list: players who keep killing you. Kill one for |cffffd100GRUDGE SETTLED!|r "
		.. "(|cffffd100NEMESIS SLAIN!|r for a nemesis). Players are matched exactly, never by name alone.", 13), 1)
	cards[#cards + 1] = c

	c = newCard("Settings")
	c:add(kt("enabled", "KOS list and payback", nil), 0.5)
	c:add(kt("sightings", "Sighting alerts", "When a listed player is your target, mouseover or nameplate"), 0.5)
	c:more(kt("offer", "Offer \"Add to KOS\"", "After a player kills you twice"), 0.5)
	c:more(kt("nemesis", "Nemeses", "3 deaths in a row to one player adds them by itself"), 0.5)
	c:more(toggle("Share with the guild", "Your lists show on guildmates' tooltips, theirs on yours (needs guild sharing on)",
		function() return P().kos.guildshare end, function(v)
			P().kos.guildshare = v
			if v and K then K.guildSend("L", K.myShared()) end
		end), 1)
	if K then
		local list, order = { none = "None" }, { "none" }
		for _, snd in ipairs(K.SIGHT_SOUNDS) do list[snd.key] = snd.label; order[#order + 1] = snd.key end
		c:more(dropdown("Sighting sound", list, order, function()
			return P().kos.sightsound and (P().kos.sightkit or "raidwarning") or "none"
		end, function(v)
			P().kos.sightsound = v ~= "none"
			if v ~= "none" then P().kos.sightkit = v; K.playSight(v, true) end
		end), 0.7)
		c:more(button("Play", function() if P().kos.sightsound then K.playSight(P().kos.sightkit, true) end end), 0.3)
	end
	cards[#cards + 1] = c
	if not K then return cards end

	c = newCard("Add a player")
	-- An enemy player in our target: their name is filled in, and Add uses their exact ID
	local targetGUID, targetName = K.targetEnemy()
	local typed = targetName or ""
	c:add(edit("Name (then Add, or Enter)", function() return typed end, function(v) typed = v or "" end), 0.7)
	c:add(button("Add", function()
		local ok, why
		if targetGUID and typed == targetName then
			if K.entry(targetGUID) then
				ok, why = false, targetName .. " is already on your list"
			else
				ok = K.add(targetGUID, targetName) ~= nil
			end
			core().chat(ok and (targetName .. " is on your KOS list.") or ("Not added: " .. tostring(why) .. "."))
		else
			ok, why = K.addByName(typed)
			core().chat(ok and (typed .. " is on your KOS list (unconfirmed until you see them).") or ("Not added: " .. tostring(why) .. "."))
		end
		if ok then typed = "" C_Timer.After(0, function() ui.show("kos", true) end) end
	end, "primary"), 0.3)
	-- A new target while this page is open: fill in the new name
	K.onTarget = function()
		if ui.current == "kos" and ui.visible() then ui.show("kos", true, true) end
	end
	c:add(para("Target an enemy player to fill in their name: they're added for sure. "
		.. "A typed name is |cff9a8f86unconfirmed|r until you see a player with that name and say it's them; "
		.. "only then does payback play for them.", 12, COLORS.muted), 1)
	cards[#cards + 1] = c

	c = newCard("On your list")
	local list = K.sorted()
	if #list == 0 then c:add(para("Nobody yet.", 12, COLORS.muted), 1) end
	for _, item in ipairs(list) do
		local e = item.entry
		local tag = e.nemesis and "|cffff5544Nemesis|r" or (e.unconfirmed and "|cff9a8f86unconfirmed|r" or "|cffff8a4aKOS|r")
		c:add(para((e.name or "?") .. "  " .. tag .. "\n|cff9a8f86killed you " .. (e.killedMe or 0) .. ", you killed them "
			.. (e.iKilled or 0) .. "|r", 12), 0.7)
		c:add(button("Remove", function() K.remove(item.key) ui.show("kos", true) end), 0.3)
	end
	cards[#cards + 1] = c

	local rivals = K.rivals(8)
	if #rivals > 0 then
		c = newCard("Rivals (not on the list)")
		for _, r in ipairs(rivals) do
			c:add(para((r.rival.name or "?") .. "\n|cff9a8f86killed you " .. (r.rival.killedMe or 0) .. ", you killed them "
				.. (r.rival.iKilled or 0) .. "|r", 12), 0.7)
			c:add(button("Add to KOS", function() K.add(r.guid, r.rival.name) ui.show("kos", true) end), 0.3)
		end
		cards[#cards + 1] = c
	end

	-- Do not kill: a reminder when you target them (once per session)
	c = newCard("Do not kill")
	c:add(para("Players you'd rather leave alone. Target one and you're reminded, once per session.", 12, COLORS.muted), 1)
	local dnkGUID, dnkName = K.targetPlayer()
	local dnkTyped = dnkName or ""
	c:add(edit("Name (or target them)", function() return dnkTyped end, function(v) dnkTyped = v or "" end), 0.7)
	c:add(button("Add to Do not kill", function()
		local ok, why = K.dnkAdd((dnkGUID and dnkTyped == dnkName) and dnkGUID or nil, dnkTyped)
		core().chat(ok and (dnkTyped .. " is on your Do not kill list.") or ("Not added: " .. tostring(why) .. "."))
		if ok then C_Timer.After(0, function() ui.show("kos", true, true) end) end
	end), 0.3)
	for _, item in ipairs(K.dnkSorted()) do
		c:add(para("|cff66d973" .. (item.entry.name or "?") .. "|r", 13), 0.7)
		c:add(button("Remove", function() K.dnkRemove(item.key) ui.show("kos", true, true) end), 0.3)
	end
	cards[#cards + 1] = c
	return cards
end, dynamic = true }

-- Guild bounties (Bounty.lua): post one, the guild's WANTED posters, what's owed, your hunting
ui.bountyForm = ui.bountyForm or { gold = "50", typed = "", note = "" }
sections[#sections + 1] = { id = "bounty", label = "Bounties", hint = "Prices on enemy heads", dynamic = true, build = function()
	local cards = {}
	local B = ns.bounty
	local form = ui.bountyForm
	local c = newCard(nil)
	c:add(para("Put a price on an enemy player's head. Guildmates with Spicy Kill Streaks see |cffffd100WANTED|r on their "
		.. "tooltip and the radar, and get an alert when they're near. Whoever lands the killing blow claims it: "
		.. "|cffffd100BOUNTY CLAIMED!|r", 14), 1)
	if B and S().guildName() and not P().sync.shareguild then
		c:add(toggle("Share with my guild", "Bounties need this on", function() return P().sync.shareguild end,
			function(v) P().sync.shareguild = v C_Timer.After(0, function() ui.show("bounty", true, true) end) end), 1)
	end
	if B then
		c:add(button("Claimed", function() B.sample("claimed") end), 0.25)
		c:add(button("Guild claim", function() B.sample("guildclaim") end), 0.25)
		c:add(button("New bounty", function() B.sample("new") end), 0.25)
		c:add(button("Sighting", function() B.sampleSighting() end), 0.25)
	end
	cards[#cards + 1] = c
	if not B then return cards end
	if not S().guildName() then
		c:add(para("Join a guild to post and claim bounties.", 12, COLORS.muted), 1)
	end

	-- Post one: the targeted enemy, the player picked on the radar, or anyone on the KOS list
	if S().guildName() then
		c = newCard("Post a bounty")
		local choices, order = {}, {}
		local info = {}
		local function offer(guid, name, class, tag)
			if not guid or choices[guid] then return end
			choices[guid] = name .. (tag and ("  |cff9a8f86" .. tag .. "|r") or "")
			info[guid] = { name = name, class = class }
			order[#order + 1] = guid
		end
		local tg, tn, tc = B.targetEnemy()
		offer(tg, tn, tc, "(target)")
		if B.picked then offer(B.picked.guid, B.picked.name, B.picked.class, "(from the radar)") end
		if ns.kos then
			for _, item in ipairs(ns.kos.sorted()) do
				if not item.entry.unconfirmed and item.key:match("^Player%-") then
					offer(item.key, item.entry.name or "?", nil, item.entry.nemesis and "nemesis" or "KOS")
				end
			end
		end
		if not form.target or not choices[form.target] then form.target = (B.picked and choices[B.picked.guid] and B.picked.guid) or order[1] end
		if #order == 0 then
			c:add(para("Target an enemy player, or add some to your KOS list, to put a bounty on them.", 12, COLORS.muted), 1)
		else
			c:add(dropdown("Wanted", choices, order, function() return form.target end, function(v) form.target = v end), 0.5)
			local prices, porder = {}, {}
			for _, g in ipairs(B.PRICES) do
				local key = tostring(g)
				prices[key] = g == 0 and "Glory (no gold)" or B.goldText(g)
				porder[#porder + 1] = key
			end
			c:add(dropdown("Reward", prices, porder, function() return form.gold end, function(v) form.gold = v form.typed = "" end), 0.25)
			c:add(edit("Or type it (gold)", function() return form.typed end, function(v) form.typed = v or "" end), 0.25)
			c:add(edit("Why? (shown on the poster)", function() return form.note end, function(v) form.note = v or "" end), 0.75)
			local days, dorder = {}, {}
			for _, d in ipairs(B.DAYS) do days[tostring(d)] = d == 1 and "1 day" or (d .. " days") dorder[#dorder + 1] = tostring(d) end
			c:add(dropdown("Up for", days, dorder, function() return tostring(P().bounty.days or 7) end,
				function(v) P().bounty.days = tonumber(v) end), 0.25)
			c:add(button("Post bounty", function()
				local pick = info[form.target]
				if not pick then return end
				local gold = tonumber(form.typed) or tonumber(form.gold) or 0
				local ok, why = B.post(form.target, pick.name, gold, form.note ~= "" and form.note or nil, P().bounty.days, pick.class)
				core().chat(ok and ("Bounty posted: " .. pick.name .. ", " .. B.goldText(gold) .. ". Your guild can see it.")
					or ("No bounty: " .. tostring(why) .. "."))
				if ok then
					form.note, form.typed, B.picked = "", "", nil
					B.toast({ name = pick.name, class = pick.class, gold = B.forTarget(form.target) or gold, note = why.note, by = B.myName() }, "new")
					C_Timer.After(0, function() ui.show("bounty", true, true) end)
				end
			end, "primary"), 0.5)
			c:add(para("The gold is a promise: you pay whoever claims it, by mail. At a mailbox, |cffffd100Pay bounty|r "
				.. "fills the mail in for you. Posting a bounty adds them to your KOS list.", 12, COLORS.muted), 0.5)
		end
		cards[#cards + 1] = c
	end

	-- The guild's posters
	local board = B.board()
	c = newCard("Wanted")
	c.note = #board > 0 and (#board .. (#board == 1 and " player" or " players")) or nil
	if #board == 0 then
		c:add(para(B.on() and "Nobody's wanted right now." or "Bounties are off (switched off, no guild, or guild sharing off).", 12, COLORS.muted), 1)
	end
	for i = 1, math.min(#board, 6) do
		local t = board[i]
		local item = B.posterItem({ name = t.name, class = t.class, gold = t.total, note = t.note, by = B.posters(t.list) }, false, 0.78)
		local left = math.max(0, (t.ends or 0) - time())
		local cap = item.frame:CreateFontString(nil, "OVERLAY")
		cap:SetFont(STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF", 11, "")
		cap:SetTextColor(COLORS.muted[1], COLORS.muted[2], COLORS.muted[3])
		cap:SetPoint("TOP", item.poster, "BOTTOM", 0, -4)
		cap:SetText(left > 86400 and ("up " .. math.floor(left / 86400 + 0.5) .. " more days") or "ends today")
		item.height = item.height + 16
		c:add(item, 1 / 3)
	end
	cards[#cards + 1] = c

	-- Every open bounty, in a line each
	if #board > 0 then
		c = newCard("Open bounties")
		for _, t in ipairs(board) do
			local who = {}
			for i, b in ipairs(t.list) do
				if i > 3 then who[#who + 1] = "+" .. (#t.list - 3) break end
				who[#who + 1] = (b.by or "?") .. (tonumber(b.gold) and b.gold > 0 and (" " .. B.goldText(b.gold)) or "")
			end
			local left = math.max(0, (t.ends or 0) - time())
			c:add(para("|cffffffff" .. (t.name or "?") .. "|r  " .. B.goldText(t.total, true) .. "\n|cff9a8f86from "
				.. table.concat(who, ", ") .. "  ·  " .. (left > 86400 and (math.floor(left / 86400 + 0.5) .. " days left") or "ends today")
				.. "|r", 12), 1)
		end
		cards[#cards + 1] = c
	end

	-- The leaderboard: who's claimed the most
	local leaders = B.on() and B.leaders(10) or {}
	if #leaders > 0 then
		c = newCard("Top hunters")
		c.note = "last " .. B.HISTORY_DAYS .. " days"
		for i, e in ipairs(leaders) do
			local medal = i == 1 and "|cffffd100" or (i == 2 and "|cffd8d8e0" or (i == 3 and "|cffe0915a" or "|cff9a8f86"))
			c:add(para(medal .. i .. ".|r  |cffffffff" .. e.who .. "|r", 13), 0.4)
			c:add(para(e.claims .. (e.claims == 1 and " bounty" or " bounties"), 12, COLORS.muted), 0.25)
			c:add(para(B.goldText(e.gold, true) .. (e.bestName and ("\n|cff9a8f86best: " .. e.bestName .. "|r") or ""), 12), 0.35)
		end
		c:add(button("Post the top 3 to guild chat", function()
			local line = B.leadersLine()
			if line then B.sayInGuild(line) end
		end), 0.5)
		cards[#cards + 1] = c
	end

	-- Claims: who took whom down, and whether the posters have paid
	local s = B.on() and B.store()
	local history = s and s.history or {}
	if #history > 0 then
		c = newCard("Claimed bounties")
		local STATE = { paid = "|cff66dd77Paid|r", part = "|cffffd100Part paid|r", unpaid = "|cffff6655Unpaid|r",
			glory = "|cff9a8f86For glory|r", unknown = "|cff9a8f86Not known|r" }
		for i = 1, math.min(#history, 12) do
			local h = history[i]
			local state, posters = B.claimState(h)
			local who = {}
			for j, p in ipairs(posters) do
				if j > 4 then who[#who + 1] = "+" .. (#posters - 4) break end
				if p.gold > 0 then
					who[#who + 1] = p.by .. " " .. B.goldText(p.gold) .. (p.paid and " |cff66dd77paid|r|cff9a8f86" or " |cffff6655unpaid|r|cff9a8f86")
				end
			end
			c:add(para("|cffffffff" .. (h.name or "?") .. "|r, claimed by |cffffd100" .. (h.hunter or "?") .. "|r  "
				.. B.goldText(h.gold or 0, true) .. "\n|cff9a8f86" .. date("%b %d", h.t or time())
				.. (#who > 0 and ("  ·  " .. table.concat(who, ", ")) or "") .. "|r", 12), 0.75)
			c:add(para(STATE[state] or "", 13), 0.25)
		end
		cards[#cards + 1] = c
	end

	-- Ours
	local mine = B.on() and B.mine() or {}
	if #mine > 0 then
		c = newCard("Your bounties")
		for _, b in ipairs(mine) do
			local left = math.max(0, (b.ends or 0) - time())
			c:add(para((b.name or "?") .. "  " .. B.goldText(b.gold, true) .. "\n|cff9a8f86" .. (b.note and ("\"" .. b.note .. "\"  ") or "")
				.. (left > 86400 and (math.floor(left / 86400 + 0.5) .. " days left") or "ends today") .. "|r", 12), 0.5)
			c:add(button("Tell the guild", function() B.sayInGuild(B.wantedLine(b)) end), 0.25)
			c:add(button("Take down", function()
				B.withdraw(b.target)
				core().chat("Your bounty on " .. (b.name or "?") .. " is down.")
				ui.show("bounty", true, true)
			end), 0.25)
		end
		cards[#cards + 1] = c
	end

	-- Gold promised: ours to pay, theirs to pay us
	local ledger = B.ledger()
	local owe, owed = {}, {}
	for _, e in ipairs(ledger.owe) do if not e.paid then owe[#owe + 1] = e end end
	for _, e in ipairs(ledger.owed) do if not e.paid then owed[#owed + 1] = e end end
	if #owe + #owed > 0 then
		c = newCard("Gold owed")
		for i = 1, math.min(#owe, 6) do
			local e = owe[i]
			c:add(para("You owe |cffffffff" .. (e.to or "?") .. "|r " .. B.goldText(e.gold, true) .. "\n|cff9a8f86for "
				.. (e.target or "?") .. ", " .. date("%b %d", e.t or time()) .. "|r", 12), 0.7)
			c:add(button("Paid", function() B.markPaid(e) ui.show("bounty", true, true) end), 0.3)
		end
		for i = 1, math.min(#owed, 6) do
			local e = owed[i]
			c:add(para("|cffffffff" .. (e.from or "?") .. "|r owes you " .. B.goldText(e.gold, true) .. "\n|cff9a8f86for "
				.. (e.target or "?") .. ", " .. date("%b %d", e.t or time()) .. "|r", 12), 0.7)
			c:add(button("Got it", function() B.markPaid(e) ui.show("bounty", true, true) end), 0.3)
		end
		cards[#cards + 1] = c
	end

	-- This character's hunting
	local st = B.stats()
	if (st.claimed or 0) > 0 then
		c = newCard("Your hunting")
		for _, tile in ipairs({ { tostring(st.claimed), st.claimed == 1 and "bounty claimed" or "bounties claimed" },
			{ B.goldText(st.gold or 0), "gold earned" }, { B.goldText(st.best or 0), "biggest" .. (st.bestName and (": " .. st.bestName) or "") } }) do
			local f = CreateFrame("Frame", nil, UIParent, "BackdropTemplate")
			paint(f, COLORS.field, 1)
			local big = text(f, 20, COLORS.gold)
			big:SetPoint("TOP", 0, -10)
			big:SetJustifyH("CENTER")
			big:SetText(tile[1])
			local small = text(f, 12, COLORS.muted)
			small:SetPoint("BOTTOM", 0, 9)
			small:SetJustifyH("CENTER")
			small:SetText(tile[2])
			c:add({ frame = f, height = 64, fit = function(w) small:SetWidth(w - 6) return 64 end }, 1 / 3)
		end
		cards[#cards + 1] = c
	end

	local function bt(key, label, desc)
		return toggle(label, desc, function() return P().bounty[key] end, function(v) P().bounty[key] = v end)
	end
	c = newCard("Settings")
	c:add(bt("enabled", "Bounties", "Post, see and claim the guild's bounties"), 0.5)
	c:add(bt("sightings", "Sighting alerts", "When a wanted player is your target, mouseover or nameplate"), 0.5)
	c:more(bt("posters", "New bounty posters", "When a guildmate puts one up"), 0.5)
	c:more(bt("claims", "Guild claims", "A poster when a guildmate claims one"), 0.5)
	c:more(bt("sound", "Bounty sounds", "The ka-ching and the wanted sting"), 0.5)
	c:more(bt("chat", "Lines in chat", "New bounties and claims"), 0.5)
	c:more(button("Move the poster", function()
		form.moving = not form.moving
		B.unlock(form.moving)
		core().chat(form.moving and "Drag the poster where you want it, then click Move the poster again." or "Poster placed.")
	end), 0.5)
	c:more(button("Reset its place", function() B.resetPlace() end), 0.5)
	cards[#cards + 1] = c
	return cards
end }

-- At War (War.lua): guild wars declared by officers, Scoville reputation, sighting alerts
local warDays = 0
sections[#sections + 1] = { id = "war", label = "At War", hint = "Guild wars and Scoville", dynamic = true, build = function()
	local cards = {}
	local W = ns.war
	local c = newCard(nil)
	c:add(para("Go to war with another guild. Kills on their members earn you |cffff8a4aScoville|r "
		.. "and count towards your guild's total.", 14), 1)
	if W and S().guildName() and not P().sync.shareguild then
		c:add(toggle("Share with my guild", "At War needs this on", function() return P().sync.shareguild end,
			function(v) P().sync.shareguild = v C_Timer.After(0, function() ui.show("war", true, true) end) end), 1)
	end
	cards[#cards + 1] = c
	if not W then return cards end

	-- How it works: a label on the left, a line on the right
	local function rows(card, list)
		for _, row in ipairs(list) do
			card:add(para("|cffffd100" .. row[1] .. "|r", 13), 0.2)
			card:add(para(row[2], 13), 0.8)
		end
	end
	c = newCard("How it works")
	rows(c, {
		{ "Declaring", "Your GM or an officer declares war on a guild, by targeting a member or typing its name. "
			.. "They can set a kill goal, a time limit, or both." },
		{ "Ending", "A war ends at its kill goal or time limit, or when an officer ends it." },
		{ "Kills", "Each kill on their members earns you Scoville and adds to your guild's total." },
		{ "Alerts", "You're notified when a member of that guild is seen nearby, and it shows on their tooltip." },
	})
	cards[#cards + 1] = c

	c = newCard("Scoville per kill")
	rows(c, {
		{ "|cffff8a4a+10|r", "Each kill" },
		{ "|cffff8a4a+5|r", "Bonus if they're on your KOS list" },
		{ "|cffff8a4a+10|r", "Bonus if they're 10+ levels above you" },
		{ "|cffff8a4a+2|r", "The same player again within 10 minutes" },
		{ "|cff9a8f860|r", "Grey-level players" },
	})
	cards[#cards + 1] = c

	c = newCard("Scoville tiers")
	for _, tier in ipairs({ { "Bell Pepper", "0", "7fd35b", "" }, { "Jalape\195\177o", "100", "3fae49", "~10 kills" },
		{ "Habanero", "400", "ff9a26", "~40 kills" }, { "Ghost Pepper", "1,000", "ff5a3a", "~100 kills" },
		{ "Carolina Reaper", "2,500", "e0203f", "~250 kills" } }) do
		local f = CreateFrame("Frame", nil, UIParent, "BackdropTemplate")
		paint(f, COLORS.field, 1)
		local count = text(f, 20, { 1, 1, 1 })
		count:SetPoint("TOP", 0, -10)
		count:SetJustifyH("CENTER")
		count:SetText(tier[2])
		local name = text(f, 12)
		name:SetPoint("BOTTOM", 0, 8)
		name:SetJustifyH("CENTER")
		name:SetText("|cff" .. tier[3] .. tier[1] .. "|r" .. (tier[4] ~= "" and ("\n|cff9a8f86" .. tier[4] .. "|r") or ""))
		c:add({ frame = f, height = 74, fit = function(w) name:SetWidth(w - 4) return 74 end }, 0.2)
	end
	c:add(para("Scoville is per character and per war.", 12, COLORS.muted), 1)
	cards[#cards + 1] = c
	if not S().guildName() then
		c:add(para("Join a guild to go to war.", 12, COLORS.muted), 1)
		return cards
	end

	local function wtoggle(key, label, desc)
		return toggle(label, desc, function() return P().war[key] end, function(v) P().war[key] = v end)
	end
	c = newCard("Settings")
	c:add(wtoggle("enabled", "At War", "Wars, Scoville and alerts"), 0.5)
	c:add(wtoggle("sightings", "Sighting alerts", "When one of them is nearby"), 0.5)
	c:more(wtoggle("resting", "Alerts in cities and inns", nil), 0.5)
	c:more(wtoggle("sounds", "War sounds", "Declared, kills, new tiers and the end"), 0.5)
	if ns.kos then
		local list, order = { none = "None" }, { "none" }
		for _, snd in ipairs(ns.kos.SIGHT_SOUNDS) do list[snd.key] = snd.label; order[#order + 1] = snd.key end
		c:more(dropdown("Alert sound", list, order, function()
			return P().war.sightsound and (P().war.sightkit or "drum") or "none"
		end, function(v)
			P().war.sightsound = v ~= "none"
			if v ~= "none" then P().war.sightkit = v; ns.kos.playSight(v, true) end
		end), 0.7)
		c:more(button("Play", function() if P().war.sightsound then ns.kos.playSight(P().war.sightkit, true) end end), 0.3)
	end
	cards[#cards + 1] = c

	c = newCard("Declare war")
	if W.iAmOfficer() then
		local name, target = W.targetGuild() or "", ""
		c:add(edit("Guild name (or target one of them)", function() return name end, function(v) name = v or "" end), 0.5)
		c:add(edit("Kill goal (optional)", function() return target end, function(v) target = v or "" end), 0.25)
		local days = { ["0"] = "Until ended", ["1"] = "1 day", ["3"] = "3 days", ["7"] = "7 days", ["14"] = "14 days" }
		c:add(dropdown("Lasts", days, { "0", "1", "3", "7", "14" }, function() return tostring(warDays) end,
			function(v) warDays = tonumber(v) or 0 end), 0.25)
		c:add(button("Declare war", function()
			local ok, why = W.declare(name, target, warDays)
			if not ok then core().chat("Not declared: " .. tostring(why) .. ".") end
			C_Timer.After(0, function() ui.show("war", true, true) end)
		end, "primary"), 0.33)
		c:add(para("No kill goal and \"Until ended\": the war runs until an officer ends it.",
			12, COLORS.muted), 1)
	else
		c:add(para("Only your GM and officers can start or end a war.", 12, COLORS.muted), 1)
	end
	cards[#cards + 1] = c

	local wars = W.sortedActive()
	if #wars == 0 then
		c = newCard("Wars")
		c:add(para("No wars right now.", 12, COLORS.muted), 1)
		cards[#cards + 1] = c
	end
	for _, item in ipairs(wars) do
		local w = item.war
		c = newCard("At war with " .. w.name)
		c:add(para("|cffff8a4a" .. (w.ours or 0) .. "|r kills" .. ((tonumber(w.target) or 0) > 0 and (" of " .. w.target) or ""), 18), 0.5)
		local terms = {}
		if (tonumber(w.untilTime) or 0) > 0 then
			terms[#terms + 1] = "Ends " .. date("%d/%m %H:%M", w.untilTime)
		end
		c:add(para(#terms > 0 and table.concat(terms, "  ·  ") or "No end date", 12, COLORS.muted), 0.5)
		local mine = W.rep()[item.key] or 0
		local tier, nextTier = W.tierOf(mine)
		c:add(para("Your Scoville: |cffff8a4a" .. mine .. "|r  ·  |cffffd100" .. tier.name .. "|r"
			.. (nextTier and ("  (next: " .. nextTier.name .. " at " .. nextTier.at .. ")") or "  (the top!)"), 13), 1)
		-- The scoreboard: every guildmate with a kill in this war, most first (yours highlighted)
		local board = {}
		for who, n in pairs(w.members or {}) do board[#board + 1] = { who = who, n = n } end
		table.sort(board, function(a, b) if a.n ~= b.n then return a.n > b.n end return a.who < b.who end)
		local me = strmatch(tostring(UnitName("player") or ""), "^([^%s%-]+)")
		if #board > 0 then
			c:add(gap(4), 1)
			c:add(para("SCOREBOARD", 11, COLORS.muted), 0.7)
			c:add(para("KILLS", 11, COLORS.muted), 0.3)
		end
		for i = 1, math.min(10, #board) do
			local row = board[i]
			local color = row.who == me and "|cffff8a4a" or (i <= 3 and "|cffffd100" or "|cffffffff")
			c:add(para(color .. i .. ".  " .. row.who .. "|r", 13), 0.7)
			c:add(para(color .. row.n .. "|r", 13), 0.3)
		end
		if #board > 10 then c:add(para("+" .. (#board - 10) .. " more", 11, COLORS.muted), 1) end
		if W.iAmOfficer() then
			c:add(button("End war", function()
				W.makePeace(w.name)
				C_Timer.After(0, function() ui.show("war", true, true) end)
			end), 0.33)
		end
		cards[#cards + 1] = c
	end

	local history = (W.store() or {}).history or {}
	if #history > 0 then
		c = newCard("Past wars")
		for i = 1, math.min(10, #history) do
			local h = history[i]
			c:add(para(h.name .. "  |cffff8a4a" .. (h.ours or 0) .. " kills|r"
				.. ((h.top and h.top ~= "") and ("  ·  top: " .. h.top) or "")
				.. "  |cff9a8f86" .. date("%d/%m", h.ended or 0) .. "|r", 12), 0.8)
			c:add(button("Recap", function() ui.warRecap(h) end), 0.2)
		end
		cards[#cards + 1] = c
	end
	return cards
end }

local function bangers() return core().fonts and core().fonts.bangers and core().fonts.bangers.path end
local function when(at) return type(at) == "number" and date("%b %d", at) or "" end

-- The At War recap: when a war ends (War.lua's endWar), for everyone in the guild; again from
-- Past wars. h: a history entry.
local recap
local function buildWarRecap(h)
	local f = CreateFrame("Frame", "SpicyKillStreaksWarRecap", UIParent, "BackdropTemplate")
	recap = f
	f:SetSize(600, 372)
	f:SetPoint("CENTER", 0, 120)
	f:SetFrameStrata("DIALOG")
	f:SetToplevel(true)
	f:SetClampedToScreen(true)
	f:SetMovable(true)
	f:EnableMouse(true)
	f:RegisterForDrag("LeftButton")
	f:SetScript("OnDragStart", f.StartMoving)
	f:SetScript("OnDragStop", f.StopMovingOrSizing)
	local classic = skin.classic
	-- a tile: dark with a red-brown line, or WoW's tooltip edge
	local function tile(b, border)
		if classic then
			b:SetBackdrop(TOOLTIP_BACKDROP)
			b:SetBackdropColor(0.03, 0.03, 0.07, 0.92)
			local c = border or CLASSIC_EDGE
			b:SetBackdropBorderColor(c[1], c[2], c[3], 1)
		else
			b:SetBackdrop({ bgFile = WHITE, edgeFile = WHITE, edgeSize = 1 })
			b:SetBackdropColor(0, 0, 0, 0.25)
			local c = border or { 0.29, 0.16, 0.13 }
			b:SetBackdropBorderColor(c[1], c[2], c[3], 1)
		end
	end
	if classic then
		paint(f, COLORS.bg)
	else
		f:SetBackdrop({ bgFile = WHITE, edgeFile = WHITE, edgeSize = 1 })
		f:SetBackdropColor(0.105, 0.075, 0.063, 0.97)
		f:SetBackdropBorderColor(0.42, 0.16, 0.10, 1)
		local wash = f:CreateTexture(nil, "BORDER")
		wash:SetPoint("TOPLEFT", 1, -1)
		wash:SetPoint("TOPRIGHT", -1, -1)
		wash:SetHeight(120)
		gradient(wash, 0.10, 0.07, 0.06, 0.17, 0.07, 0.05)
	end
	tinsert(UISpecialFrames, "SpicyKillStreaksWarRecap")
	local close = makeClose(f, function() f:Hide() end)
	close:SetPoint("TOPRIGHT", classic and -12 or -6, classic and -12 or -6)

	local W = ns.war
	local title = f:CreateFontString(nil, "OVERLAY")
	headFont(title, classic and 30 or 30, bangers())
	title:SetPoint("TOPLEFT", 18, classic and -22 or -16)
	title:SetPoint("RIGHT", -40, 0)
	title:SetJustifyH("LEFT")
	title:SetWordWrap(false)
	title:SetText(classic and ("The war with " .. (h.name or "?") .. " is over") or ("WAR WITH " .. strupper(h.name or "?") .. " IS OVER"))
	local sub = text(f, 11, COLORS.muted)
	sub:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -4)
	local why = h.why and (h.why:sub(1, 1):upper() .. h.why:sub(2)) or "Ended"
	sub:SetText(why .. "  -  " .. W.lasted(h) .. "  -  " .. date("%b %d", h.at or 0) .. " to " .. date("%b %d", h.ended or 0))

	-- four numbers
	local stats = {
		{ tostring(h.ours or 0), (h.target or 0) > 0 and ("guild kills (goal " .. h.target .. ")") or "guild kills", { 1, 0.6, 0.15 } },
		{ tostring(h.people or #(h.members or {})), "members took part" },
		{ tostring(h.myKills or 0), (h.myPlace and h.myKills and h.myKills > 0) and ("your kills, " .. h.myPlace
			.. ((h.myPlace == 1 and "st") or (h.myPlace == 2 and "nd") or (h.myPlace == 3 and "rd") or "th") .. " place")
			or "your kills", COLORS.gold },
		{ "+" .. (h.myPoints or 0), "your Scoville", { 1, 0.48, 0.18 } },
	}
	local sw = (600 - 36 - 3 * 10) / 4
	for i, st in ipairs(stats) do
		local b = CreateFrame("Frame", nil, f, "BackdropTemplate")
		tile(b)
		b:SetSize(sw, 62)
		b:SetPoint("TOPLEFT", 18 + (i - 1) * (sw + 10), -84)
		local v = b:CreateFontString(nil, "OVERLAY")
		local c = st[3] or { 1, 1, 1 }
		if classic and c == COLORS.gold then c = CLASSIC_GOLD end
		headFont(v, classic and 34 or 28, bangers(), c)
		v:SetPoint("TOPLEFT", 10, -8)
		v:SetText(st[1])
		local k = text(b, 11, COLORS.muted)
		k:SetPoint("TOPLEFT", v, "BOTTOMLEFT", 0, -3)
		k:SetText(st[2])
	end

	-- the podium: 2nd, 1st (taller), 3rd
	local members = h.members or {}
	local medal = { { 1, 0.82, 0.3 }, { 0.75, 0.75, 0.75 }, { 0.8, 0.5, 0.2 } }
	local pw = (600 - 36 - 2 * 8) / 3
	for slot, place in ipairs({ 2, 1, 3 }) do
		local e = members[place]
		local b = CreateFrame("Frame", nil, f, "BackdropTemplate")
		local m = medal[place]
		tile(b, place == 1 and m or nil)
		local hgt = place == 1 and 84 or 70
		b:SetSize(pw, hgt)
		b:SetPoint("TOPLEFT", 18 + (slot - 1) * (pw + 8), -(158 + (84 - hgt)))
		local n = b:CreateFontString(nil, "OVERLAY")
		headFont(n, classic and 30 or 24, bangers(), m)
		n:SetPoint("TOP", 0, -8)
		n:SetText(tostring(place))
		local who = text(b, 13)
		who:SetPoint("TOP", n, "BOTTOM", 0, -2)
		who:SetWidth(pw - 12)
		who:SetJustifyH("CENTER")
		who:SetWordWrap(false)
		who:SetText(e and e.who or "-")
		local k = text(b, 11, COLORS.muted)
		k:SetPoint("TOP", who, "BOTTOM", 0, -3)
		k:SetText(e and (e.n .. (e.n == 1 and " kill" or " kills")) or "")
	end

	-- our Scoville tier now
	local tier, nextTier = W.tierOf(h.myScoville or 0)
	local me = text(f, 13)
	me:SetPoint("TOPLEFT", 18, -256)
	me:SetPoint("RIGHT", -18, 0)
	me:SetJustifyH("LEFT")
	me:SetText("Your Scoville from this war: |cffffffff+" .. (h.myPoints or 0) .. "|r   now |cffff7a2e" .. strupper(tier.name) .. "|r"
		.. (nextTier and ("   |cffa89c90" .. (nextTier.at - (h.myScoville or 0)) .. " to " .. nextTier.name .. "|r") or "   |cffa89c90the top!|r"))

	local post = makeButton(f, "Post to guild", function() pcall(SendChatMessage, W.recapLine(h), "GUILD") end, "primary", 150, 30)
	post:SetPoint("BOTTOMLEFT", 18, 18)
	local shut = makeButton(f, "Close", function() f:Hide() end, "secondary", 100, 30)
	shut:SetPoint("LEFT", post, "RIGHT", 8, 0)
	if classic then post:SetPoint("BOTTOMLEFT", 20, 22) end
	return f
end

-- Built in the theme's look (Spicy, or Classic WoW's dialog)
function ui.warRecap(h)
	if not h then return end
	if recap then recap:Hide() end
	recap = inLook(ui.theme() == "classic", buildWarRecap, h)
	recap.h, recap.look = h, ui.lookKey()
	recap:Show()
	return recap
end

-- Records (Records.lua): all-time bests for this character. Big tiles for the main ones, then
-- rivals and moments side by side. A best beaten since the page was last seen is gold.
local function recordTile(value, label, sub, color, fresh)
	local f = CreateFrame("Frame", nil, UIParent, "BackdropTemplate")
	f:SetBackdrop({ bgFile = WHITE, edgeFile = WHITE, edgeSize = 1 })
	if fresh then
		f:SetBackdropColor(0.14, 0.11, 0.06, 1)
		f:SetBackdropBorderColor(COLORS.gold[1], COLORS.gold[2], COLORS.gold[3], 1)
	else
		f:SetBackdropColor(COLORS.field[1], COLORS.field[2], COLORS.field[3], 1)
		f:SetBackdropBorderColor(0.18, 0.15, 0.13, 1)
	end
	local top = 10
	if fresh then
		local tag = CreateFrame("Frame", nil, f, "BackdropTemplate")
		tag:SetBackdrop({ bgFile = WHITE })
		tag:SetBackdropColor(COLORS.gold[1], COLORS.gold[2], COLORS.gold[3], 1)
		local t = text(tag, 9, { 0.12, 0.08, 0.04 })
		t:SetPoint("CENTER")
		t:SetText("NEW RECORD")
		tag:SetSize(78, 15)
		tag:SetPoint("TOPLEFT", 12, -10)
		top = 30
	end
	local c = color or { 1, 1, 1 }
	if not skin.native and SKIN.band ~= "original" then
		-- the styles: sunk in, lit from the left in the record's colour, a line under it
		depth(f, true)
		local tint = fresh and COLORS.gold or c
		local under = f:CreateTexture(nil, "ARTWORK")
		under:SetPoint("BOTTOMLEFT", 1, 1)
		under:SetPoint("BOTTOMRIGHT", -1, 1)
		under:SetHeight(2)
		fade(under, "HORIZONTAL", { tint[1], tint[2], tint[3], 0.9 }, { tint[1], tint[2], tint[3], 0 })
	end
	local v = f:CreateFontString(nil, "OVERLAY")
	font(v, 38, "OUTLINE", bangers())
	v:SetPoint("TOPLEFT", 12, -top)
	v:SetText(value)
	v:SetTextColor(c[1], c[2], c[3])
	local l = text(f, 12, COLORS.muted)
	l:SetPoint("TOPLEFT", v, "BOTTOMLEFT", 0, -4)
	l:SetText(label)
	local w = text(f, 10, { 0.49, 0.44, 0.40 })
	w:SetPoint("TOPLEFT", l, "BOTTOMLEFT", 0, -3)
	w:SetText(sub or "")
	-- (every tile is as tall as one with the NEW RECORD tag, so a row of them stays one height)
	return { frame = f, label = label, height = 110 }
end
-- A row: what (and a line under it), the number, and who or when on the right
local function recordRow(label, sub, value, right, color)
	local f = CreateFrame("Frame", nil, UIParent)
	local l = text(f, 13)
	l:SetPoint("TOPLEFT", 0, -2)
	l:SetText(label)
	local u
	if sub then
		u = text(f, 11, { 0.49, 0.44, 0.40 })
		u:SetPoint("TOPLEFT", l, "BOTTOMLEFT", 0, -2)
		u:SetText(sub)
	end
	local r = text(f, 11, { 0.49, 0.44, 0.40 })
	r:SetPoint("RIGHT", f, "RIGHT", 0, 0)
	r:SetJustifyH("RIGHT")
	r:SetText(right or "")
	local v = f:CreateFontString(nil, "OVERLAY")
	font(v, 20, "OUTLINE", bangers())
	v:SetPoint("RIGHT", f, "RIGHT", -96, 0)
	v:SetText(value)
	local c = color or { 1, 1, 1 }
	v:SetTextColor(c[1], c[2], c[3])
	local line = f:CreateTexture(nil, "ARTWORK")
	line:SetColorTexture(COLORS.border[1], COLORS.border[2], COLORS.border[3], 0.45)
	line:SetHeight(1)
	line:SetPoint("BOTTOMLEFT")
	line:SetPoint("BOTTOMRIGHT")
	return { frame = f, label = label, height = sub and 38 or 28 }
end

-- Enemy radar (Radar.lua): a quiet alert for PvP-flagged enemy players, and the Nearby list
sections[#sections + 1] = { id = "radar", label = "Enemy radar", hint = "Enemy players nearby", dynamic = true, build = function()
	local cards = {}
	local R = ns.radar
	local function rt(key, label, desc, after)
		return toggle(label, desc, function() return P().radar[key] end, function(v)
			P().radar[key] = v
			if after then after(v) end
		end)
	end
	local c = newCard(nil)
	c:add(para("A small, quiet alert when an enemy player flagged for PvP shows up near you, in the open world. "
		.. "It sees what the game shows you: enemy nameplates, your target and mouseover, and your group's targets. "
		.. "Players in stealth or out of sight can't be seen.", 13), 1)
	cards[#cards + 1] = c
	if not R then return cards end

	c = newCard("Settings")
	c:add(rt("enabled", "Enemy radar", nil, function() R.refreshList() end), 0.5)
	c:add(rt("alert", "Alert", "A small card for each new enemy"), 0.5)
	c:add(rt("list", "Nearby list", "Who you've seen in the last minute", function() R.refreshList() end), 0.5)
	c:add(rt("sound", "Sound", "A soft sound with an alert"), 0.5)
	local list, order = {}, {}
	for _, snd in ipairs(R.SOUNDS) do list[snd.key] = snd.label; order[#order + 1] = snd.key end
	c:more(dropdown("Alert sound", list, order, function() return P().radar.kit or "simmer" end, function(v)
		P().radar.kit = v
		R.play(v, true)
	end), 0.7)
	c:more(button("Play", function() R.play(P().radar.kit or "simmer", true) end), 0.3)
	c:more(rt("mood", "Hostile and Peaceful tags", "A best guess from how they've behaved around you", function() R.refreshList() end), 0.5)
	c:more(rt("mineflagged", "Only when I'm flagged", "Quiet while you aren't flagged for PvP yourself"), 0.5)
	c:more(rt("resting", "In cities and inns", "Off: no alerts while resting", function() R.refreshList() end), 0.5)
	cards[#cards + 1] = c

	c = newCard("Try it")
	c:add(button("Show an alert", function() R.unlock(false) R.sample() end, "primary"), 0.34)
	local moving = R.alertFrame().unlocked
	c:add(button(moving and "Done moving" or "Move", function()
		R.unlock(not R.alertFrame().unlocked)
		C_Timer.After(0, function() ui.show("radar", true, true) end)
	end), 0.33)
	c:add(button("Reset position", function() R.resetPlaces() end), 0.33)
	c:add(para(moving and "Drag the alert and the Nearby list where you want them, then press Done moving."
		or "The alert sits on the left, just above where Kudos cards appear, and fades after a few seconds. Mouse clicks go straight through it.",
		12, COLORS.muted), 1)
	cards[#cards + 1] = c

	if not R.platesOn() then
		c = newCard("Enemy nameplates are off")
		c:add(para("The radar sees most players through enemy nameplates. Turn them on (or press V in game).", 12, COLORS.muted), 0.66)
		c:add(button("Turn them on", function()
			if not R.turnPlatesOn() then core().chat("Can't change that in combat: try again after.") end
			C_Timer.After(0, function() ui.show("radar", true, true) end)
		end, "primary"), 0.34)
		cards[#cards + 1] = c
	elseif R.plateIssues() then
		local issues = R.plateIssues()
		local lines = {}
		if issues.always then lines[#lines + 1] = "Nameplates only show in combat, so the radar misses players while you're out of it." end
		if issues.far then
			lines[#lines + 1] = ("Nameplates show up to %d yards away; they can go to %d."):format(issues.far, R.PLATE_FAR)
		end
		c = newCard("See more players")
		c:add(para(table.concat(lines, " "), 12, COLORS.muted), 0.66)
		c:add(button(issues.always and issues.far and "Fix both" or (issues.always and "Always show them" or "Show them farther"),
			function()
				if not R.fixPlates() then core().chat("Can't change that in combat: try again after.") end
				C_Timer.After(0, function() ui.show("radar", true, true) end)
			end, "primary"), 0.34)
		cards[#cards + 1] = c
	end
	return cards
end }

-- Healers (Healer.lua): SAVED!, lifeline streaks and TOP HEALER, and your healing records
sections[#sections + 1] = { id = "healers", label = "Healers", hint = "Saves, lifelines, top healer", dynamic = true, build = function()
	local cards = {}
	local H = ns.healer
	local c = newCard(nil)
	c:add(para("Callouts for keeping your team alive: heal a teammate, and they're still standing a few seconds later.", 13), 1)
	cards[#cards + 1] = c

	c = newCard("Callouts")
	c:add(ptoggle("dolifeline", "Saves and lifeline streaks", "Teammates you heal twice who stay alive"), 0.5)
	c:add(ptoggle("dohealer", "Top healer", "Most healing on your team in a battleground"), 0.5)
	if H then
		c:add(button("SAVED!", function() H.preview("save") end), 0.25)
		c:add(button("LIFELINE!", function() H.preview(5) end), 0.25)
		c:add(button("GUARDIAN ANGEL!", function() H.preview(10) end), 0.25)
		c:add(button("TOP HEALER!", function() H.preview("top") end), 0.25)
	end
	do
		local list, order = ns.stingers.choices()
		c:add(dropdown("Sound", list, order, function() return P().healset or "stars" end, function(v)
			P().healset = v
			ns.stingers.play(v, 1, true)
		end), 0.7)
		c:add(button("Play", function() ns.stingers.ladder(P().healset or "stars") end), 0.3)
	end
	if H then
		c:add(dropdown("Lifeline card", { right = "Right side", left = "Left side" }, { "right", "left" },
			function() return P().healside or "right" end, function(v)
				P().healside = v
				P().healpoint = nil -- (back halfway out on the new side)
				if H.card and H.card.moving then H.unlock(true) else H.preview(10) end
			end), 0.4)
		c:add(button("Show", function() H.preview(10) end), 0.2)
		c:add(button("Move", function() H.unlock(not (H.card and H.card.moving)) end), 0.2)
		c:add(button("Reset", function() H.resetCard() end), 0.2)
	end
	cards[#cards + 1] = c

	local r = ns.records and ns.records.mine()
	if r then
		local function v(key) return r[key] and r[key].v or 0 end
		local function dash(n) return n > 0 and tostring(n) or "-" end
		local healed = v("healMatch")
		local fn = AbbreviateNumbers or AbbreviateLargeNumbers
		local ok, short = false, nil
		if fn and healed > 0 then ok, short = pcall(fn, healed) end
		c = newCard("Your healing")
		c:add(recordTile(dash(v("saves")), "Teammates saved", "", { 0.4, 1, 0.5 }), 0.25)
		c:add(recordTile(dash(v("lifeline")), "Best lifeline streak", when(r.lifeline and r.lifeline.at), { 0.4, 1, 0.5 }, r.fresh and r.fresh.lifeline), 0.25)
		c:add(recordTile(dash(v("topHealer")), "Top healer finishes", "battlegrounds", COLORS.gold), 0.25)
		c:add(recordTile(healed > 0 and ((ok and short) or tostring(healed)) or "-", "Most healing in a match", when(r.healMatch and r.healMatch.at),
			{ 0.37, 0.71, 1 }, r.fresh and r.fresh.healMatch), 0.25)
		if H and H.streak > 0 then c.note = "Lifeline streak now: " .. H.streak end
		cards[#cards + 1] = c
	end
	return cards
end }

sections[#sections + 1] = { id = "heat", label = "Heat", hint = "Your heat, and who's on fire", dynamic = true, build = function()
	local cards = {}
	local HT = ns.heat
	if not HT then return cards end
	local function H() return P().heat end
	local function htoggle(key, label, desc)
		return toggle(label, desc, function() return H()[key] end, function(v)
			H()[key] = v
			HT.refresh()
		end)
	end
	-- the intro, with a gauge running a sample: five kills, ON FIRE, a death, cooling off
	local c = newCard(nil)
	c:add(para("A chilli gauge that fills with every kill and cools when you stop. Fill it and you're ON FIRE. "
		.. "Friends with Spicy Kill Streaks see your heat on your tooltip, and you see theirs.", 13), 1)
	do
		local holder = CreateFrame("Frame", nil, UIParent)
		HT.buildDemo(holder, skin.native and "classic" or ui.theme()):SetScale(1.25)
		c:add({ frame = holder, height = 92 }, 1)
	end
	cards[#cards + 1] = c

	c = newCard("Heat meter")
	c:add(htoggle("enabled", "Heat meter", "Kills heat you up, a death douses it"), 0.5)
	c:add(htoggle("gauge", "Show the gauge", "On screen while you have heat"), 0.5)
	c:add(htoggle("callout", "ON FIRE! callout", "With chillies, when the gauge is full"), 0.5)
	c:add(htoggle("tooltip", "Heat on tooltips", "Yours and friends', on mouseover"), 0.5)
	c:add(htoggle("allies", "Friends catching fire", "A line when one is ON FIRE (as Sharing shows their kills)"), 0.5)
	c:add(slider("Gauge size", 0.6, 1.6, 0.05, function() return tonumber(H().scale) or 1 end, function(v)
		H().scale = v
		local g = HT.frame()
		if g then g:SetScale(v) end
	end, true), 0.5)
	do
		local list, order = ns.stingers.choices({ { "ignite", "Ignite" } })
		c:add(dropdown("ON FIRE! sound", list, order, function() return H().sound or "ignite" end, function(v)
			H().sound = v
			HT.playSound(v, false, true)
		end), 0.4)
		c:add(button("Play", function() HT.playSound(H().sound or "ignite", false, true) end), 0.15)
	end
	c:add(button("Show", function() HT.preview() end), 0.15)
	c:add(button("Move", function() HT.unlock(not HT.isUnlocked()) end), 0.15)
	c:add(button("Reset", function() HT.resetPlace() end), 0.15)
	cards[#cards + 1] = c

	-- the peppers, a kill apart
	c = newCard("The peppers")
	c.half = true
	for i = 2, #HT.TIERS do
		local t = HT.TIERS[i]
		local kills = i - 1
		c:add(para(HT.hex(t.color) .. t.name .. "|r  " .. "|cffa89c90" .. (i == #HT.TIERS and "5 quick kills (a Carolina Reaper)"
			or (kills .. (kills == 1 and " kill" or " kills"))) .. "|r", 13), 1)
	end
	c:add(para("It holds for " .. HT.GRACE .. " seconds after a kill, then cools a pepper every two minutes. Multikills, big game and paybacks heat you up more, ganks less. Dying douses half of it.", 11, COLORS.muted), 1)
	cards[#cards + 1] = c

	-- who's hot now: us and friends, from the kills they share
	c = newCard("Who's hot")
	c.half = true
	local hot = HT.hotList()
	if #hot == 0 then
		c:add(para("Nobody's hot right now. Heat shows here when you or friends in your party, guild or friends list get kills.", 12, COLORS.muted), 1)
	else
		for i = 1, math.min(#hot, 8) do c:add(para(HT.hotLine(hot[i]), 13), 1) end
	end
	c:add(button("Refresh", function() ui.show("heat") end), 0.4)
	cards[#cards + 1] = c

	local r = ns.records and ns.records.mine()
	if r then
		local function v(key) return r[key] and r[key].v or 0 end
		local function dash(n) return n > 0 and tostring(n) or "-" end
		local st = HT.mine()
		local now = HT.value(st)
		local t = HT.tier(now, st and st.fire)
		c = newCard("Your heat")
		c:add(recordTile(st and st.fire and "ON FIRE" or t.name, "Heat now", HT.scoville(now) .. " Scoville", t.color), 0.25)
		c:add(recordTile(dash(v("heatFires")), "Times on fire", when(r.heatFires and r.heatFires.at), { 1, 0.36, 0.12 }), 0.25)
		c:add(recordTile(v("heatLongest") > 0 and HT.clock(v("heatLongest")) or "-", "Longest on fire", when(r.heatLongest and r.heatLongest.at), { 1, 0.6, 0.15 }), 0.25)
		c:add(recordTile(dash(v("heatFireKills")), "Most kills in one fire", when(r.heatFireKills and r.heatFireKills.at), COLORS.gold), 0.25)
		cards[#cards + 1] = c
	end
	return cards
end }

sections[#sections + 1] = { id = "records", label = "Records", hint = "Your all-time bests", dynamic = true,
	badge = function()
		local r = ns.records and ns.records.mine()
		return (r and r.fresh and next(r.fresh)) and "NEW" or ""
	end,
	build = function()
	local R = ns.records
	local r = R and R.mine()
	local cards = {}
	if not r then
		local c = newCard("Your bests")
		c:add(para("Your records start with your next kill.", 13, COLORS.muted), 1)
		return { c }
	end
	local fresh = r.fresh or {}
	local function v(key) return r[key] and r[key].v or 0 end
	local function dash(n) return n > 0 and tostring(n) or "-" end
	local c = newCard("Your bests")
	c.note = (S().myFullName() or UnitName("player") or "") .. "  -  since " .. when(r.since)
	local function place(key) local e = r[key] return e and (when(e.at) .. (e.where and ("  -  " .. e.where) or "")) or "" end
	c:add(recordTile(dash(v("streak")), "Best kill streak", place("streak"), COLORS.gold, fresh.streak), 0.25)
	c:add(recordTile(dash(v("dayKills")), "Most kills in a day", when(r.dayKills and r.dayKills.at), { 1, 0.6, 0.15 }, fresh.dayKills), 0.25)
	local multi = v("multi")
	local multiName = multi > 0 and (core().multiTexts[multi] or ""):match("^([%a ]-) ?K") or "-"
	if multi >= #core().multiTexts then multiName = "HOLY SHIT" end
	c:add(recordTile(multiName, "Biggest multikill", place("multi"), { 0.37, 0.71, 1 }, fresh.multi), 0.25)
	local m = S().myMonth()
	local kills, deaths = m.monthKills or 0, m.monthDeaths or 0
	local kd = deaths > 0 and string.format("%.1f", kills / deaths) or (kills > 0 and tostring(kills) or "-")
	c:add(recordTile(kd, "Kills per death (this month)", kills .. " kills  -  " .. deaths .. " deaths"), 0.25)
	cards[#cards + 1] = c

	c = newCard("Rivals")
	c.half = true
	local prey, preyN = R.top(r.victims)
	local killer, killerN = R.top(r.killers)
	c:add(recordRow("Most killed", "your favourite target", dash(preyN), prey or ""), 1)
	c:add(recordRow("Killed you most", "your nemesis", dash(killerN), killer or "", { 1, 0.3, 0.3 }), 1)
	c:add(recordRow("Nemeses slain", nil, dash(v("nemeses")), r.nemeses and ("last " .. when(r.nemeses.at)) or ""), 1)
	c:add(recordRow("Grudges settled", nil, dash(v("grudges")), "KOS list"), 1)
	cards[#cards + 1] = c

	c = newCard("Moments")
	c.half = true
	c:add(recordRow("Big Game Hunter", "highest level taken down", dash(v("bigGame")),
		r.bigGame and r.bigGame.mine and ("at level " .. r.bigGame.mine) or ""), 1)
	c:add(recordRow("Most kudos on one kill", nil, v("kudosOne") > 0 and ("+" .. v("kudosOne")) or "-",
		r.kudosOne and r.kudosOne.deed or "", COLORS.gold), 1)
	c:add(recordRow("Friends avenged", nil, dash(v("avenged")), "Request help"), 1)
	if v("teamCombo") > 0 then
		c:add(recordRow("Biggest team combo", "kills chained with your party", "x" .. v("teamCombo"), place("teamCombo"), { 1, 0.45, 0.12 }), 1)
	end
	local healed = v("healMatch")
	if v("saves") > 0 or v("lifeline") > 0 then
		c:add(recordRow("Teammates saved", "a big defensive, and they lived", dash(v("saves")), "", { 0.4, 1, 0.5 }), 1)
		c:add(recordRow("Best lifeline streak", "teammates you healed who stayed alive", dash(v("lifeline")),
			place("lifeline"), { 0.4, 1, 0.5 }), 1)
	end
	if healed > 0 then
		local fn = AbbreviateNumbers or AbbreviateLargeNumbers
		local ok, short = false, nil
		if fn then ok, short = pcall(fn, healed) end
		c:add(recordRow("Most healing in a match", "from the final scoreboard", (ok and short) or tostring(healed),
			place("healMatch"), { 0.4, 1, 0.5 }), 1)
		c:add(recordRow("Top healer", "matches you healed the most", dash(v("topHealer")), "battlegrounds", { 0.4, 1, 0.5 }), 1)
	end
	c:add(recordRow("Longest death streak", "the one you'd rather forget", dash(v("deathStreak")), when(r.deathStreak and r.deathStreak.at),
		COLORS.muted), 1)
	cards[#cards + 1] = c
	-- seen: the gold goes next time
	R.seen()
	return cards
end }
function ui.refreshRecords()
	for _, b in ipairs(navButtons or {}) do
		if b.id == "records" and b.badge then b.badge:SetText(b.section.badge()) end
	end
	if ui.visible() and current == "records" then ui.show("records", true, true) end
end

-- Challenges (Challenges.lua): three for today and three for the week, with progress bars
local function inWords(secs)
	local h = math.floor(secs / 3600)
	if h >= 48 then return math.floor(h / 24) .. " days" end
	return h .. "h " .. math.floor((secs % 3600) / 60) .. "m"
end
local function challengeRow(entry)
	local C = ns.challenges
	local def = C.byId[entry.id]
	local f = CreateFrame("Frame", nil, UIParent)
	local box = CreateFrame("Frame", nil, f, "BackdropTemplate")
	box:SetBackdrop({ bgFile = WHITE, edgeFile = WHITE, edgeSize = 1 })
	box:SetSize(34, 34)
	box:SetPoint("LEFT", 0, 0)
	if entry.done then
		box:SetBackdropColor(0.09, 0.23, 0.12, 1)
		box:SetBackdropBorderColor(0.18, 0.48, 0.24, 1)
		local tick = box:CreateTexture(nil, "OVERLAY")
		tick:SetTexture("Interface\\RaidFrame\\ReadyCheck-Ready")
		tick:SetSize(20, 20)
		tick:SetPoint("CENTER")
	else
		box:SetBackdropColor(COLORS.field[1], COLORS.field[2], COLORS.field[3], 1)
		box:SetBackdropBorderColor(COLORS.border[1], COLORS.border[2], COLORS.border[3], 1)
		local n = box:CreateFontString(nil, "OVERLAY")
		font(n, 17, "OUTLINE", bangers())
		n:SetPoint("CENTER", 0, -1)
		n:SetText(tostring(def.n))
		n:SetTextColor(COLORS.gold[1], COLORS.gold[2], COLORS.gold[3])
	end
	local t = text(f, 14, entry.done and COLORS.muted or nil)
	t:SetPoint("TOPLEFT", 46, -5)
	t:SetPoint("RIGHT", -70, 0)
	t:SetJustifyH("LEFT")
	t:SetWordWrap(false)
	t:SetText(def.text)
	local track = f:CreateTexture(nil, "ARTWORK")
	track:SetColorTexture(0.18, 0.15, 0.13, 1)
	track:SetHeight(6)
	track:SetPoint("BOTTOMLEFT", 46, 6)
	track:SetPoint("BOTTOMRIGHT", -70, 6)
	local fill = f:CreateTexture(nil, "OVERLAY")
	local c = entry.done and { 0.35, 1, 0.48 } or COLORS.accent
	fill:SetColorTexture(c[1], c[2], c[3], 1)
	fill:SetHeight(6)
	fill:SetPoint("LEFT", track, "LEFT")
	local share = math.min(1, (entry.p or 0) / def.n)
	fill:SetShown(share > 0)
	local count = f:CreateFontString(nil, "OVERLAY")
	font(count, 20, "OUTLINE", bangers())
	count:SetPoint("TOPRIGHT", 0, -3)
	count:SetText((entry.p or 0) .. "/" .. def.n)
	local state = text(f, 10, { 0.49, 0.44, 0.40 })
	state:SetPoint("TOPRIGHT", count, "BOTTOMRIGHT", 0, -2)
	state:SetText(entry.done and "done" or "")
	return { frame = f, label = def.text, height = 44, fit = function(width)
		fill:SetWidth(math.max(1, (width - 46 - 70) * share))
		return 44
	end }
end

sections[#sections + 1] = { id = "challenges", label = "Challenges", hint = "Daily and weekly goals", dynamic = true,
	badge = function()
		local C = ns.challenges
		local st = C and C.enabled() and C.state()
		return st and (C.doneCount(st.daily) .. "/" .. #st.daily) or ""
	end,
	build = function()
	local C = ns.challenges
	local cards = {}
	local st = C and C.state()
	local p = P().challenges
	if st and p.enabled then
		local c = newCard("Today")
		c.note = "new ones in " .. inWords(C.untilDaily())
		for _, e in ipairs(st.daily) do c:add(challengeRow(e), 1) end
		if #st.daily == 0 then c:add(para("None today.", 13, COLORS.muted), 1) end
		cards[#cards + 1] = c
		c = newCard("This week")
		c.note = "resets Tuesday, in " .. inWords(C.untilWeekly())
		for _, e in ipairs(st.weekly) do c:add(challengeRow(e), 1) end
		cards[#cards + 1] = c
	end
	local c = newCard("Settings")
	c:add(toggle("Daily and weekly challenges", "The same three for everyone each day, and three each week",
		function() return p.enabled end, function(v) p.enabled = v ui.show("challenges", true, true) end), 0.5)
	c:add(toggle("Tell my party, guild and friends", "A small line for them when you finish one (as you share your kills)",
		function() return p.share end, function(v) p.share = v end), 0.5)
	if st then c:add(para("This month: |cffffd100" .. (st.monthDone or 0) .. "|r challenges done.", 13, COLORS.muted), 1) end
	cards[#cards + 1] = c
	return cards
end }
function ui.refreshChallenges()
	for _, b in ipairs(navButtons or {}) do
		if b.badge and b.section and b.section.badge then
			local ok, note = pcall(b.section.badge)
			b.badge:SetText(ok and note or "")
		end
	end
	if ui.visible() and current == "challenges" then ui.show("challenges", true, true) end
end

-- Stats: your streaks, who you kill most and who kills you most, and the last kills
local resetArmed = false
sections[#sections + 1] = { id = "stats", label = "Stats", hint = "Your streaks and rivals", icon = "board", dynamic = true,
	build = function()
	local st = core().stats()
	local cards = {}
	local c = newCard("Streaks")
	c:add(para("Kill streak: |cffffd100" .. st.streak .. "|r   (longest |cffffd100" .. (st.best or 0) .. "|r)", 14), 0.5)
	c:add(para("Death streak: |cffff6666" .. st.deaths .. "|r   (longest |cffff6666" .. (st.worst or 0) .. "|r)", 14), 0.5)
	cards[#cards + 1] = c
	local function list(title, rows)
		local card = newCard(title)
		if #rows == 0 then card:add(para("Nobody yet.", 13, COLORS.muted), 1) end
		for i, r in ipairs(rows) do
			card:add(para(i .. ".  " .. r.name, 13), 0.5)
			card:add(para("|cffffd100" .. r.count .. "|r", 13), 0.15)
			card:add(para("last " .. r.last, 12, COLORS.muted), 0.35)
		end
		return card
	end
	cards[#cards + 1] = list("Top prey", st.prey)
	cards[#cards + 1] = list("Top predators", st.predators)
	c = newCard("Recent")
	if #st.log == 0 then c:add(para("Nothing yet.", 13, COLORS.muted), 1) end
	for _, line in ipairs(st.log) do c:add(para(line, 12), 1) end
	cards[#cards + 1] = c
	c = newCard(nil)
	c:add(button(resetArmed and "Click again to delete all stats" or "Reset stats", function()
		if resetArmed then
			core().resetStats()
			resetArmed = false
		else
			resetArmed = true
			C_Timer.After(5, function() resetArmed = false end)
		end
		ui.show("stats", true, true)
	end), 0.4)
	cards[#cards + 1] = c
	return cards
end }

sections[#sections + 1] = { id = "board", label = "Guild board", hint = "This month's top killers", build = function()
	local cards = {}
	local c = newCard("Guild board, " .. date("%B"))
	if not S().guildName() then
		c:add(para("You are not in a guild.", 14), 1)
		return { c }
	end
	local list = S().top(10)
	if #list == 0 then
		c:add(para("Nobody has a kill streak this month yet. Get out there!", 14), 1)
	else
		local head = function(str) return para("|cffa89c90" .. str .. "|r", 11) end
		local F = ns.friends
		c:add(head("PLAYER"), 0.38)
		c:add(head("BEST STREAK"), 0.16)
		c:add(head("KILLS"), 0.14)
		c:add(head("DEATHS"), 0.14)
		c:add(head(""), 0.18)
		for i, entry in ipairs(list) do
			local medal = (i == 1 and "ffd100") or (i == 2 and "c0c0c0") or (i == 3 and "cd7f32") or "ffffff"
			local muted = F and F.isMuted(entry.name)
			c:add(para("|cff" .. medal .. i .. ".|r   " .. entry.name .. (muted and " |cff9a8f86(muted)|r" or ""), 14), 0.38)
			c:add(para("|cff57e3ff" .. entry.best .. "|r", 14), 0.16)
			c:add(para(tostring(entry.kills), 14), 0.14)
			c:add(para(tostring(entry.deaths or 0), 14), 0.14)
			if F and not S().isMe(entry.name) then
				c:add(button(muted and "Unmute" or "Mute", function()
					F.mute(entry.name, not muted)
					ui.show("board", true)
				end), 0.18)
			else
				c:add(gap(1), 0.18)
			end
		end
	end
	local deaths = S().topDeaths(3)
	if #deaths > 0 then
		local parts = {}
		for i, entry in ipairs(deaths) do parts[i] = entry.name .. " (" .. entry.deaths .. ")" end
		c:add(gap(4), 1)
		c:add(para("|cffff5555Most deaths:|r " .. table.concat(parts, ", "), 13), 1)
	end
	c:add(gap(4), 1)
	c:add(para("Best kill streak this month, from guildmates who run the addon and share with the guild. "
		.. "It starts again on the 1st.", 12, COLORS.muted), 1)
	c:add(button("Post to guild chat", function() S().shareBoard("GUILD") end, "primary"), 0.33)
	c:add(button("Post to party chat", function() S().shareBoard("PARTY") end), 0.33)
	c:add(button("Ask guildmates now", function()
		core().versionCheck()
		C_Timer.After(6, function() if current == "board" then ui.show("board", true) end end)
	end), 0.33)
	cards[#cards + 1] = c
	return cards
end, dynamic = true }

sections[#sections + 1] = { id = "extras", label = "Extras", hint = "Emotes, duels, screenshots", build = function()
	local cards = {}
	local emotes = core().emotes
	local emoteOrder = sortedKeys(emotes, "none")
	local c = newCard("Emotes after a kill")
	c:add(dropdown("Emote", emotes, emoteOrder, function() return P().doemote end, function(v) P().doemote = v end), 0.5)
	c:add(ptoggle("dotxtemote", "Send a custom emote message", nil), 0.5)
	c:add(edit("Custom message  ($v victim, $s streak)", function() return P().ksemote end,
		function(v) P().ksemote = v end), 1)
	c:add(para("WoW Forever only lets a custom message go out from a key press: put /sks emote in a macro.", 12,
		COLORS.muted), 1)
	cards[#cards + 1] = c

	-- The emote buttons card (Emotes.lua)
	local function EB() return P().emotebar end
	c = newCard("Emote buttons")
	local function refresh() if ns.emotebar then ns.emotebar.refresh() end end
	c:add(para("After you kill a player, a card (by your Kudos, or in its own window) offers up to eight emotes: one click and you spit, "
		.. "laugh or cry at them. WoW doesn't let addons emote in combat, so a click on the card in combat waits until the fight ends. "
		.. "To emote in combat, pin the bar, or bind keys: Options > Keybindings > AddOns > Spicy Kill Streaks (Emote button 1-8).", 12, COLORS.muted), 1)
	c:add(toggle("Show emote buttons after a kill", nil, function() return EB().enabled end,
		function(v) EB().enabled = v refresh() end), 0.5)
	c:add(toggle("In battlegrounds", nil, function() return EB().inpvp end,
		function(v) EB().inpvp = v end), 0.5)
	for i = 1, (ns.emotebar and ns.emotebar.SLOTS or 8) do
		c:add(dropdown("Button " .. i, emotes, emoteOrder, function() return EB().emotes[i] or "none" end,
			function(v) EB().emotes[i] = v refresh() end), 0.25)
	end
	c:add(toggle("In its own window", "Off: in the Kudos stack. Drag it to move",
		function() return EB().window end, function(v) EB().window = v and true or false end), 0.5)
	c:add(toggle("Pinned bar (works in combat)", "Always on screen. Drag it to move, out of combat",
		function() return EB().pinned end, function(v) EB().pinned = v and true or false refresh() end), 0.5)
	c:add(button("Show it", function() if ns.emotebar then ns.emotebar.offer({ victim = "Gorrak", preview = true }) end end), 0.25)
	c:add(button("Reset spot", function() if ns.emotebar then ns.emotebar.resetWindow() ns.emotebar.resetBar() end end), 0.25)
	cards[#cards + 1] = c

	c = newCard("Duels")
	c:add(edit("Duel win text  ($k you, $v opponent)", function() return P().dueltext end,
		function(v) P().dueltext = v end), 1)
	c:add(dropdown("Emote after a win", emotes, emoteOrder, function() return P().duelemotewin end,
		function(v) P().duelemotewin = v end), 0.5)
	c:add(dropdown("Emote after a loss", emotes, emoteOrder, function() return P().duelemoteloss end,
		function(v) P().duelemoteloss = v end), 0.5)
	c:add(ptoggle("duelhumiliation", "Humiliation when you flee a duel", nil), 1)
	cards[#cards + 1] = c

	c = newCard("Screenshots")
	c:add(ptoggle("shotkill", "Every kill", nil), 0.34)
	c:add(ptoggle("shotstreak", "New best streak", nil), 0.33)
	c:add(ptoggle("shotmultikill", "Multikill", nil), 0.33)
	c:add(ptoggle("shotduelwin", "Duel win", nil), 0.34)
	c:add(ptoggle("shotduelloss", "Duel loss", nil), 0.33)
	c:add(ptoggle("shotdeath", "Death", nil), 0.33)
	cards[#cards + 1] = c
	return cards
end }

sections[#sections + 1] = { id = "soundboard", label = "Sound board", hint = "Hear every sound", build = function()
	local cards = {}
	local c = newCard(nil)
	c:add(para("Click a sound to hear it in your voice pack (" .. (PACKS[P().soundpack] or P().soundpack)
		.. "). It plays even with sounds off, muted or snoozed.", 13), 1)
	cards[#cards + 1] = c
	for _, entry in ipairs(S().soundBoard()) do
		if entry.section then
			c = newCard(entry.section)
			cards[#cards + 1] = c
		else
			if entry[3] then
				c:add(button(entry[1], sample(entry[3])), 0.3)
			else
				-- a secret: named, never playable
				c:add(para("|cffffd100" .. entry[1] .. "|r  ???", 13), 0.3)
			end
			local p = para(entry[2], 12, COLORS.muted)
			local fit = p.fit
			-- (centred on the button's height)
			p.fit = function(w) fit(w) p.fs:ClearAllPoints() p.fs:SetPoint("LEFT", p.frame, "LEFT") return 30 end
			c:add(p, 0.7)
		end
	end
	return cards
end, dynamic = true }

sections[#sections + 1] = { id = "about", label = "About", hint = "Who made it, feedback", build = function()
	local cards = {}
	local c = newCard(nil)
	local head = CreateFrame("Frame", nil, UIParent)
	local icon = head:CreateTexture(nil, "ARTWORK")
	icon:SetTexture(core().MEDIA .. "Chilli")
	icon:SetSize(64, 64)
	icon:SetPoint("LEFT")
	local name = text(head, 26, COLORS.gold)
	name:SetPoint("TOPLEFT", icon, "TOPRIGHT", 16, -6)
	name:SetText(core().TITLE)
	local tagline = text(head, 13, COLORS.muted)
	tagline:SetPoint("TOPLEFT", name, "BOTTOMLEFT", 0, -6)
	tagline:SetText("Version " .. core().VERSION .. "  ·  Announcer voices for your killing blows in WoW Forever")
	c:add({ frame = head, height = 70 }, 1)
	cards[#cards + 1] = c

	c = newCard("Made by")
	c:add(para("|cffff7733Spicy Bubbletea|r", 20), 1)
	c:add(para("Horde  ·  WoW Forever  ·  PvP realm", 12, COLORS.muted), 1)
	c:add(gap(2), 1)
	c:add(para("Ideas, bugs, or a kill you're proud of? I'd love to hear it.", 13), 1)
	cards[#cards + 1] = c

	c = newCard("Discord and support")
	-- A link in a box: click it and it's selected, ready for Ctrl+C (the game can't open links)
	local function linkBox(url)
		local f = CreateFrame("Frame", nil, UIParent)
		local e = CreateFrame("EditBox", nil, f, "BackdropTemplate")
		paint(e, COLORS.field, 1)
		e:SetPoint("TOPLEFT")
		e:SetPoint("TOPRIGHT")
		e:SetHeight(26)
		e:SetAutoFocus(false)
		font(e, 13)
		e:SetTextColor(1, 0.47, 0.2)
		e:SetTextInsets(8, 8, 0, 0)
		e:SetText(url)
		e:SetCursorPosition(0)
		e:SetScript("OnEditFocusGained", function(self) self:HighlightText() end)
		e:SetScript("OnMouseUp", function(self) self:SetFocus() self:HighlightText() end)
		e:SetScript("OnTextChanged", function(self, user) if user then self:SetText(url) self:HighlightText() end end)
		e:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
		e:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
		return { frame = f, height = 30 }
	end
	for _, line in ipairs({
		{ "Discord", "https://discord.gg/BUYXTCjXYy", "Releases, help, ideas, and a feed to show off your kills." },
		{ "Ko-fi", "https://ko-fi.com/zednx", "Free, no ads, no tracking. Enjoying it? Buy me a chilli." },
	}) do
		c:add(para("|cffffd100" .. line[1] .. "|r", 13), 0.18)
		c:add(linkBox(line[2]), 0.5)
		c:add(para("", 13), 0.32)
		c:add(para("", 13), 0.18)
		c:add(para(line[3], 12, COLORS.muted), 0.82)
	end
	c:add(para("Click a link, then Ctrl+C to copy it.", 12, COLORS.muted), 1)
	cards[#cards + 1] = c

	c = newCard("Feedback and bugs")
	for _, line in ipairs({
		{ "Discord", "Post in #sks-bugs or #sks-ideas on the Discord." },
		{ "In game", "Send Spicy Bubbletea a message (Horde)." },
		{ "GitHub", "github.com/zednx/spicy-kill-streaks (Issues)" },
		{ "Bugs", "Open the Debug log at the top, then Select all, Ctrl+C, and send it along." },
	}) do
		c:add(para("|cffffd100" .. line[1] .. "|r", 13), 0.18)
		c:add(para(line[2], 13), 0.82)
	end
	cards[#cards + 1] = c

	c = newCard("Credits")
	for _, line in ipairs({
		{ "Inspired by", "dG KillShot by Lance Inman" },
		{ "Voices", "Unreal Tournament (Epic Games), Heroes of Newerth Flamboyant (S2 Games / Frostburn) and a few of WoW's own lines (Blizzard). Details in sounds\\CREDITS.txt" },
		{ "Fonts", "Google Fonts, under the SIL Open Font License and Apache 2.0 (Media\\Fonts)" },
		{ "Licence", "GNU GPL v2" },
	}) do
		c:add(para(line[1], 12, COLORS.muted), 0.18)
		c:add(para(line[2], 12), 0.82)
	end
	cards[#cards + 1] = c

	c = newCard("More")
	c:add(toggle("Show the minimap button", nil, function() return not db().global.minimap.hide end, function(v)
		db().global.minimap.hide = not v
		ui.updateMinimap()
	end), 1)
	c:add(button("Run the setup again", function() ui.openSetup() end, "primary"), 0.33)
	c:add(button("Simple mode (just the announcer)", function() ui.setMode("classic") end), 0.66)
	c:add(button("Stats", function() ui.show("stats") end), 0.33)
	c:add(button("Patch notes", function() ui.show("news") end), 0.33)
	cards[#cards + 1] = c
	return cards
end }

-- Patch notes (PatchNotes.lua): at the bottom of the list on the left. Each version is a card
-- that opens and closes; the newest starts open.
local notesOpen = {}
local function noteHeader(v, open)
	local b = CreateFrame("Button", nil, UIParent)
	local icon = b:CreateTexture(nil, "ARTWORK")
	icon:SetSize(16, 16)
	icon:SetPoint("LEFT")
	icon:SetTexture(open and "Interface\\Buttons\\UI-MinusButton-Up" or "Interface\\Buttons\\UI-PlusButton-Up")
	local title = text(b, 17)
	title:SetPoint("LEFT", icon, "RIGHT", 10, 0)
	title:SetText(core().TITLE .. " " .. v.version)
	local when = text(b, 12, COLORS.muted)
	when:SetPoint("RIGHT")
	when:SetJustifyH("RIGHT")
	when:SetText(v.date or "")
	local hl = b:CreateTexture(nil, "HIGHLIGHT")
	hl:SetAllPoints()
	hl:SetColorTexture(1, 1, 1, 0.03)
	b:SetScript("OnClick", function()
		notesOpen[v.version] = not open
		ui.show("news", true, true)
	end)
	return { frame = b, height = 26 }
end

sections[#sections + 1] = { id = "news", label = "Patch notes", hint = "What changed", bottom = true, dynamic = true, build = function()
	local cards = {}
	local c = newCard("Patch notes")
	c:add(para("What changed in each version. Click a version to open or close it.", 13, COLORS.muted), 1)
	c:add(toggle("What's new popup after an update", "Off: just the short note in chat",
		function() return db().global.whatsNewPopup ~= false end,
		function(v) db().global.whatsNewPopup = v and true or false end), 1)
	cards[1] = c
	for i, v in ipairs(ns.patchNotes or {}) do
		local open = notesOpen[v.version]
		if open == nil then open = i == 1 end
		c = newCard(nil)
		c:add(noteHeader(v, open), 1)
		if open then
			if v.summary then c:add(para(v.summary, 13, COLORS.gold), 1) end
			for _, group in ipairs({ { "New", v.new }, { "Changed", v.changed }, { "Fixed", v.fixed } }) do
				if group[2] and #group[2] > 0 then
					c:add(gap(2), 1)
					c:add(para(group[1], 14), 1)
					for _, line in ipairs(group[2]) do
						c:add(para("|cffff8a4a" .. line[1] .. "|r  -  " .. line[2], 13), 1)
					end
				end
			end
		end
		cards[#cards + 1] = c
	end
	return cards
end }

-- ---------------------------------------------------------------------------------------------
-- Window
-- ---------------------------------------------------------------------------------------------
local sectionById = {}
for _, s in ipairs(sections) do sectionById[s.id] = s end

local pages = {} -- section id -> content frame (built once; "dynamic" sections are rebuilt)
hosts.window.pages = pages

-- Draw pages in host h from now on (see hosts)
local function useHost(h)
	if host == h then return end
	host.scroll, host.current = scroll, current
	host = h
	scroll, preview, pages, current = h.scroll, h.preview, h.pages, h.current
	ui.current = current
end
-- Is a page showing (in the window, or in WoW's settings)?
function ui.visible()
	if host == hosts.window then return win ~= nil and win:IsShown() end
	return host.stage ~= nil and host.stage:IsVisible() and true or false
end
function ui.pageFrame(id) return pages[id] end -- (for the smoke test)
function ui.newTag(id) -- (the menu's NEW tag for a page, for the smoke test)
	for _, b in ipairs(navButtons or {}) do if b.id == id and b.newTag then return b.newTag end end
end

-- The menu: pages in groups, each with a line icon (Media\Icons) in a tile of its colour
local NAV_GROUPS = {
	{ nil, { "home" } },
	{ "KILL STREAKS", { "sound", "announcer", "screen", "heat" } },
	{ "SOCIAL", { "friends", "aid", "kudos", "board" } },
	{ "PVP", { "kos", "bounty", "war", "radar", "healers" } },
	{ "MORE", { "challenges", "records", "stats", "extras", "soundboard", "about" } },
}
-- Classic mode: the announcer's settings on one page
local NAV_GROUPS_CLASSIC = {
	{ nil, { "classic" } },
	{ "MORE", { "records", "stats", "soundboard", "about" } },
}
local NAV_ROW, NAV_STEP, NAV_HEADER = 26, 27, 21

-- Modern (everything) or Classic (just the announcer and kill streaks: voices and combat text).
-- Classic switches the newer extras off; Modern puts them back to their defaults.
local CLASSIC_OFF = {
	{ nil, "dogank" }, { nil, "doganked" }, { nil, "dobiggame" }, { nil, "docomeback" }, { nil, "dosurprises" }, { nil, "doflagcap" },
	{ nil, "doflagsounds" }, { nil, "dobgsummary" }, { nil, "dohealer" }, { nil, "dolifeline" },
	{ "kudos", "give" }, { "kudos", "receive" }, { "kos", "enabled" }, { "heat", "enabled" }, { "bounty", "enabled" }, { "war", "enabled" }, { "radar", "enabled" },
	{ "aid", "enabled" }, { "aid", "receive" }, { "challenges", "enabled" }, { "combo", "enabled" },
	{ "sync", "shareparty" }, { "sync", "shareguild" }, { "sync", "sharefriends" },
}
function ui.mode() return P().mode == "classic" and "classic" or "modern" end
function ui.setMode(mode)
	local p, defaults = P(), core().defaults.profile
	p.mode = mode
	for _, key in ipairs(CLASSIC_OFF) do
		local t, d = key[1] and p[key[1]] or p, key[1] and defaults[key[1]] or defaults
		if t and d then t[key[2]] = (mode ~= "classic") and d[key[2]] or false end
	end
	if ui.applyMode then ui.applyMode() end
end

local function styleNav(b, selected)
	local t = b.tint
	if b.newTag then b.newTag:SetShown(ST.isNew(b.id)) end
	if b.badge and b.section and b.section.badge then
		local ok, note = pcall(b.section.badge)
		b.badge:SetText(ok and note or "")
	end
	local kind = SKIN.nav
	local raw = ST.raw
	if kind == "original" then
		-- (as it was: the picked row on a warm dark ground)
		if selected then
			ST.flat(b.bg, 0.17, 0.11, 0.09, 1)
			b.name:SetTextColor(1, 1, 1)
			b.tile:SetColorTexture(t[1], t[2], t[3], 0.22)
		else
			ST.flat(b.bg, 0, 0, 0, 0)
			b.name:SetTextColor(COLORS.text[1], COLORS.text[2], COLORS.text[3])
			b.tile:SetColorTexture(0.14, 0.11, 0.09, 1)
		end
		if b.bar then b.bar:SetShown(false) end
		return
	end
	if kind == "veil" then
		-- (the picked page in gold, a faint gold light fading from its left; the rest in cream)
		if selected then
			fade(b.bg, "HORIZONTAL", { COLORS.gold[1], COLORS.gold[2], COLORS.gold[3], 0.12 }, { COLORS.gold[1], COLORS.gold[2], COLORS.gold[3], 0 })
			b.name:SetTextColor(COLORS.gold[1], COLORS.gold[2], COLORS.gold[3])
		else
			ST.flat(b.bg, 0, 0, 0, 0)
			b.name:SetTextColor(COLORS.text[1] * 0.92, COLORS.text[2] * 0.92, COLORS.text[3] * 0.92)
		end
		b.tile:SetColorTexture(0, 0, 0, 0)
		if b.bar then b.bar:SetShown(false) end
		return
	end
	if kind == "neon" then
		-- (Synthwave: the picked row lit in indigo, a neon bar blue into pink down its left edge)
		if selected then
			fade(b.bg, "HORIZONTAL", { COLORS.sel[1], COLORS.sel[2], COLORS.sel[3], 1 }, { COLORS.sel[1], COLORS.sel[2], COLORS.sel[3], 0.25 })
			b.name:SetTextColor(1, 1, 1)
			b.tile:SetColorTexture(t[1], t[2], t[3], 0.20)
		else
			ST.flat(b.bg, 0, 0, 0, 0)
			b.name:SetTextColor(COLORS.text[1] * 0.88, COLORS.text[2] * 0.88, COLORS.text[3] * 0.92)
			b.tile:SetColorTexture(0, 0, 0, 0)
		end
		if b.bar then
			b.bar:SetShown(selected)
			fade(b.bar, "VERTICAL", { COLORS.hot[1], COLORS.hot[2], COLORS.hot[3], 1 }, { COLORS.violet[1], COLORS.violet[2], COLORS.violet[3], 1 })
		end
		return
	end
	if kind ~= "wash" then
		-- the other styles: ink block (label), yellow block (arcade), amber bar with a prompt
		-- (terminal), a blood-red banner with gold edges (forged)
		local fill = ({ ink = COLORS.border, block = COLORS.gold, terminal = COLORS.accent, banner = COLORS.accent })[kind]
		local on = ({ ink = COLORS.panel, block = COLORS.bg, terminal = COLORS.bg, banner = COLORS.gold })[kind]
		if selected then
			ST.flat(b.bg, fill[1], fill[2], fill[3], 1)
			raw(b.name, on[1], on[2], on[3])
			b.tile:SetColorTexture(0, 0, 0, kind == "ink" and 0.25 or 0.18)
		else
			ST.flat(b.bg, 0, 0, 0, 0)
			b.name:SetTextColor(COLORS.text[1], COLORS.text[2], COLORS.text[3])
			b.tile:SetColorTexture(t[1], t[2], t[3], kind == "ink" and 0 or 0.12)
		end
		if b.label then b.name:SetText((kind == "terminal" and selected and "> " or "") .. b.label) end
		if b.bar then
			b.bar:SetShown(selected and kind == "banner")
			b.bar:SetColorTexture(COLORS.gold[1], COLORS.gold[2], COLORS.gold[3], 1)
		end
		return
	end
	if selected then
		fade(b.bg, "HORIZONTAL", { t[1], t[2], t[3], 0.26 }, { t[1], t[2], t[3], 0 })
		b.name:SetTextColor(1, 1, 1)
		b.tile:SetColorTexture(t[1], t[2], t[3], 0.28)
	else
		ST.flat(b.bg, 0, 0, 0, 0)
		b.name:SetTextColor(0.80, 0.76, 0.73)
		b.tile:SetColorTexture(1, 1, 1, 0.045)
	end
	if b.bar then b.bar:SetShown(selected) end
end

-- A page's card in the other styles
-- sauce: a cream label with an ink edge and a hard shadow; arcade: an indigo panel with a thick bar of
-- the page's colour; hud: a dark readout with amber corner brackets; forged: carved stone in an iron
-- edge with a thin gold inner trim.
function ST.card(f, card, tint)
	local kind = SKIN.card
	paint(f, COLORS.panel, kind == "hud" and 0.85 or 1)
	if kind == "veil" then
		-- (no panel: a gold line along the top, brightest at the left, over the world)
		f:SetBackdropColor(0, 0, 0, 0.18)
		f:SetBackdropBorderColor(0, 0, 0, 0)
		local top = f:CreateTexture(nil, "ARTWORK")
		top:SetPoint("TOPLEFT", 0, 0)
		top:SetPoint("TOPRIGHT", 0, 0)
		top:SetHeight(1)
		fade(top, "HORIZONTAL", { COLORS.gold[1], COLORS.gold[2], COLORS.gold[3], 0.5 }, { COLORS.gold[1], COLORS.gold[2], COLORS.gold[3], 0 })
	elseif kind == "sauce" then
		f:SetBackdropBorderColor(COLORS.border[1], COLORS.border[2], COLORS.border[3], 1)
	elseif kind == "arcade" then
		-- (a neon edge along the top, blue into pink, and a faint dusk from it)
		f:SetBackdropBorderColor(0.16, 0.15, 0.32, 1)
		local top = f:CreateTexture(nil, "ARTWORK")
		top:SetPoint("TOPLEFT", 1, -1)
		top:SetPoint("TOPRIGHT", -1, -1)
		top:SetHeight(2)
		fade(top, "HORIZONTAL", { COLORS.violet[1], COLORS.violet[2], COLORS.violet[3], 1 }, { COLORS.hot[1], COLORS.hot[2], COLORS.hot[3], 1 })
		local dusk = f:CreateTexture(nil, "BORDER")
		dusk:SetPoint("TOPLEFT", 1, -3)
		dusk:SetPoint("TOPRIGHT", -1, -3)
		dusk:SetHeight(46)
		fade(dusk, "VERTICAL", { COLORS.violet[1], COLORS.violet[2], COLORS.violet[3], 0 }, { COLORS.hot[1], COLORS.hot[2], COLORS.hot[3], 0.08 })
	elseif kind == "hud" then
		f:SetBackdropBorderColor(COLORS.border[1], COLORS.border[2], COLORS.border[3], 1)
		local a = COLORS.accent
		local function corner(p, dx, dy)
			local h = f:CreateTexture(nil, "OVERLAY")
			h:SetColorTexture(a[1], a[2], a[3], 1)
			h:SetSize(14, 2)
			h:SetPoint(p, dx, dy)
			local v = f:CreateTexture(nil, "OVERLAY")
			v:SetColorTexture(a[1], a[2], a[3], 1)
			v:SetSize(2, 14)
			v:SetPoint(p, dx, dy)
		end
		corner("TOPLEFT", -1, 1)
		corner("TOPRIGHT", 1, 1)
		corner("BOTTOMLEFT", -1, -1)
		corner("BOTTOMRIGHT", 1, -1)
	elseif kind == "forged" then
		f:SetBackdropBorderColor(0.30, 0.26, 0.21, 1)
		local g = COLORS.gold
		local function trim(p1, p2, w, h)
			local t = f:CreateTexture(nil, "BORDER", nil, 6)
			t:SetColorTexture(g[1], g[2], g[3], 0.22)
			t:SetPoint(p1, p1 == "TOPLEFT" and 4 or -4, p1:find("TOP") and -4 or 4)
			t:SetPoint(p2, p2:find("RIGHT") and -4 or 4, p2:find("BOTTOM") and 4 or -4)
			if w then t:SetWidth(w) end
			if h then t:SetHeight(h) end
		end
		trim("TOPLEFT", "TOPRIGHT", nil, 1)
		trim("BOTTOMLEFT", "BOTTOMRIGHT", nil, 1)
		trim("TOPLEFT", "BOTTOMLEFT", 1, nil)
		trim("TOPRIGHT", "BOTTOMRIGHT", 1, nil)
	end
end

local function buildPage(section)
	local width = math.floor(scroll:GetWidth() - 14)
	local content = CreateFrame("Frame", nil, scroll)
	content:SetWidth(width)
	local y = 0
	local native = host.native and true or false
	skin.native = native
	local ok, cards = pcall(section.build)
	if not ok then
		local c = newCard("Could not build this page")
		c:add(para(tostring(cards), 12, { 1, 0.4, 0.4 }), 1)
		cards = { c }
	end
	-- The page's colour: a strip down each card, its icon by each title, a wash on the intro card
	local tint = NAV_TINT[section.id] or COLORS.muted
	content.labels = {}
	local look = { tint = tint, icon = core().MEDIA .. "Icons\\" .. (section.icon or section.id), page = section.id,
		labels = content.labels , native = native, pageLabel = section.label }
	-- hovering a setting plays its moment in the preview
	local demos = DEMO_FOR[section.id]
	if demos then
		look.demo = function(f, label)
			local what = demos[label]
			if not what then return end
			local function enter() demo(what) end
			f:HookScript("OnEnter", enter)
			for _, child in ipairs({ f:GetChildren() }) do pcall(child.HookScript, child, "OnEnter", enter) end
		end
	end
	-- (two "half" cards in a row sit side by side)
	local pairedH, pairedX = nil, 0
	for i, card in ipairs(cards) do
		local w, x = width, 0
		if card.half and (pairedH or (cards[i + 1] and cards[i + 1].half)) then
			w = math.floor((width - 12) / 2)
			x = pairedH and (w + 12) or 0
		end
		local f = CreateFrame("Frame", nil, content, "BackdropTemplate")
		f:SetPoint("TOPLEFT", x, -y)
		if not native and SKIN.card ~= "original" then
			ST.card(f, card, tint)
		elseif not native then
			-- the Original: the panel, a strip of the page's colour down its left edge, and a faint
			-- wash of it over the intro card (the one with no title)
			paint(f, COLORS.panel, 1)
			local strip = f:CreateTexture(nil, "ARTWORK")
			strip:SetColorTexture(tint[1], tint[2], tint[3], 0.85)
			strip:SetPoint("TOPLEFT", 1, -1)
			strip:SetPoint("BOTTOMLEFT", 1, 1)
			strip:SetWidth(3)
			if not card.title then
				local wash = f:CreateTexture(nil, "BORDER")
				wash:SetPoint("TOPLEFT", 1, -1)
				wash:SetPoint("BOTTOMRIGHT", -1, 1)
				wash:SetColorTexture(tint[1], tint[2], tint[3], 0.07)
			end
		end
		local h = layoutCard(f, card, w, look)
		f:SetSize(w, h)
		if w < width and not pairedH then
			pairedH, pairedX = h, f -- (the left one: wait for its partner)
		elseif pairedH then
			-- the pair: both as tall as the taller
			local tall = math.max(pairedH, h)
			pairedX:SetHeight(tall)
			f:SetHeight(tall)
			y = y + tall + 14
			pairedH = nil
		else
			y = y + h + 14
		end
	end
	if pairedH then y = y + pairedH + 14 end
	content:SetHeight(math.max(y, 10))
	skin.native = false
	return content
end

local function updateScrollbar()
	local range = scroll:GetVerticalScrollRange() or 0
	local track = scroll:GetHeight()
	if range <= 0 then scroll.thumb:Hide() return end
	local size = math.max(30, track * track / (track + range))
	scroll.thumb:SetHeight(size)
	scroll.thumb:ClearAllPoints()
	scroll.thumb:SetPoint("TOPRIGHT", scroll, "TOPRIGHT", scroll.thumbX or 10, -(track - size) * (scroll:GetVerticalScroll() / range))
	scroll.thumb:Show()
end

-- rebuild: build the page again (its numbers changed); keepScroll: stay where the page was scrolled to
-- The At War page, again, when a war changes while it's open (War.lua)
function ui.refreshWar()
	if ui.current == "war" and ui.visible() then ui.show("war", true, true) end
end
function ui.refreshBounty()
	if ui.current == "bounty" and ui.visible() then ui.show("bounty", true, true) end
end

function ui.show(id, rebuild, keepScroll)
	ST.markSeen(id) -- (its NEW tag goes once it's opened)
	-- (in WoW's settings, another page is another entry in its list)
	if host.go and host.go(id) then return end
	local scrolled = keepScroll and scroll and scroll:GetVerticalScroll() or 0
	current = id
	ui.current = id
	closePopup()
	if host == hosts.window then
		for _, b in ipairs(navButtons) do styleNav(b, b.id == id) end
	end
	setPreviewFor(id)
	for _, page in pairs(pages) do page:Hide() end
	for _, s in ipairs(sections) do
		if s.id == id then
			if rebuild or s.dynamic or not pages[id] then
				if pages[id] then pages[id]:Hide() end
				pages[id] = buildPage(s)
			end
			scroll:SetScrollChild(pages[id])
			pages[id]:Show()
		end
	end
	scroll:SetVerticalScroll(0)
	if scrolled > 0 then
		-- (the new page's height is known a frame later)
		C_Timer.After(0, function()
			scroll:SetVerticalScroll(math.min(scrolled, scroll:GetVerticalScrollRange() or 0))
			updateScrollbar()
		end)
	end
	C_Timer.After(0, updateScrollbar)
	refreshPreview()
end

local function buildWindow()
	ST.apply()
	local saved = db().global.window
	win = CreateFrame("Frame", "SpicyKillStreaksWindow", UIParent, "BackdropTemplate")
	win:SetSize(saved.width or WIN_W, math.max(750, saved.height or WIN_H)) -- (the menu needs 750; older versions allowed less)
	win:SetScale(WIN_SCALE)
	win:SetResizable(true)
	if win.SetResizeBounds then win:SetResizeBounds(780, 750, 1600, 1200)
	elseif win.SetMinResize then win:SetMinResize(780, 750) end
	if saved.point then win:SetPoint(saved.point, UIParent, saved.point, saved.x or 0, saved.y or 0) else win:SetPoint("CENTER") end
	win:SetFrameStrata("HIGH")
	win:SetToplevel(true)
	win:SetClampedToScreen(true)
	win:SetMovable(true)
	win:EnableMouse(true)
	win:RegisterForDrag("LeftButton")
	win:SetScript("OnDragStart", win.StartMoving)
	win:SetScript("OnDragStop", function()
		win:StopMovingOrSizing()
		local point, _, _, x, y = win:GetPoint()
		saved.point, saved.x, saved.y = point, x, y
	end)
	win:SetScript("OnHide", closePopup)
	paint(win, COLORS.bg, 0.98)
	tinsert(UISpecialFrames, "SpicyKillStreaksWindow")

	-- the styles: a soft shadow round the window, lifting it off the world
	local shadow = win:CreateTexture(nil, "BACKGROUND", nil, -8)
	shadow:SetTexture(core().MEDIA .. "Heat\\glow")
	shadow:SetVertexColor(0, 0, 0, 0.7)
	shadow:SetPoint("TOPLEFT", -60, 50)
	shadow:SetPoint("BOTTOMRIGHT", 60, -70)
	shadow:SetShown(SKIN.band ~= "original")
	-- the dark glows warm from the top left, cooler violet from the far corner
	local warm = glow(win, COLORS.accent, 0.20, "BACKGROUND", 1)
	warm:SetPoint("CENTER", win, "TOPLEFT", 360, -230)
	warm:SetSize(720, 460)
	local cool = glow(win, COLORS.violet, 0.14, "BACKGROUND", 1)
	cool:SetPoint("CENTER", win, "BOTTOMRIGHT", -300, 210)
	cool:SetSize(600, 420)
	-- Header: the band, the chilli in its glow, the name, the version on a chip, and actions
	local band = emberBand(win, HEADER_H)
	local icon = win:CreateTexture(nil, "ARTWORK")
	icon:SetTexture(core().MEDIA .. "Chilli")
	icon:SetSize(38, 38)
	icon:SetPoint("TOPLEFT", 14, -10)
	local halo = glow(win, COLORS.accent, 0.6, "BORDER", 4)
	halo:SetPoint("CENTER", icon, "CENTER")
	halo:SetSize(96, 96)
	local name = win:CreateFontString(nil, "OVERLAY")
	headFont(name, 30, core().fonts.bangers and core().fonts.bangers.path)
	if SKIN.band == "original" then font(name, 30, "OUTLINE", core().fonts.bangers and core().fonts.bangers.path) end
	name:SetPoint("LEFT", icon, "RIGHT", 10, 0)
	ST.title(name, true)
	local a = COLORS.accent
	local hex = string.format("%02x%02x%02x", math.floor(a[1] * 255), math.floor(a[2] * 255), math.floor(a[3] * 255))
	local titles = {
		original = "SPICY |cffe8552aKILL STREAKS|r", sauce = "SPICY |cff" .. hex .. "KILL STREAKS|r",
		arcade = "SPICY |cffff7a1aKILL STREAKS|r", hud = "SPICY KILL STREAKS |cffb07a00// WAR ROOM|r",
		forged = "Spicy Kill Streaks", veil = "Spicy Kill Streaks",
	}
	name:SetText(titles[SKIN.band] or titles.original)
	-- (a line over the name on the label and the terminal)
	local over = ({ sauce = "EST. AZEROTH  ·  SMALL BATCH  ·  EXTRA HOT", hud = "SYS ONLINE  ·  LINK OK" })[SKIN.band]
	if over then
		local o = win:CreateFontString(nil, "OVERLAY")
		font(o, 10, "", sfont("labelFont"))
		o:SetTextColor(COLORS.accent[1], COLORS.accent[2], COLORS.accent[3])
		o:SetPoint("BOTTOMLEFT", name, "TOPLEFT", 1, 1)
		o:SetText(over)
	end
	if SKIN.band == "hud" then
		local dot = circle(win, 9, "OVERLAY")
		dot:SetColorTexture(COLORS.hot[1], COLORS.hot[2], COLORS.hot[3], 1)
		dot:SetSize(6, 6)
		dot:SetPoint("BOTTOMLEFT", name, "TOPLEFT", -10, 4)
	end
	local chip = CreateFrame("Frame", nil, win, "BackdropTemplate")
	chip.flat = true
	local sauce = SKIN.band == "sauce" -- (an ink chip on the cream band)
	paint(chip, sauce and COLORS.bg or { 0, 0, 0 }, sauce and 1 or 0.35, COLORS.border)
	local version = text(SKIN.band == "original" and win or chip, SKIN.band == "original" and 12 or 11, sauce and COLORS.text or COLORS.muted)
	version:SetText("v" .. core().VERSION)
	if SKIN.band == "original" then
		-- (the Original: the version as plain text after the name)
		chip:Hide()
		version:SetPoint("BOTTOMLEFT", name, "BOTTOMRIGHT", 10, 4)
	else
		version:SetPoint("CENTER", 0, 0)
		version:SetJustifyH("CENTER")
		chip:SetSize(math.max(44, (version:GetStringWidth() or 36) + 16), 18)
		chip:SetPoint("BOTTOMLEFT", name, "BOTTOMRIGHT", 10, 4)
	end
	win.band = band

	local close = makeClose(win, function() win:Hide() end)
	close:SetPoint("TOPRIGHT", -8, -14)
	local debug = makeButton(win, "Debug log", function() core().debugLog.setEnabled(not core().isDebugOn()) end)
	debug:SetPoint("RIGHT", close, "LEFT", -8, 0)
	local stats = makeButton(win, "Stats", function() ui.show("stats") end)
	stats:SetPoint("RIGHT", debug, "LEFT", -8, 0)
	local test = makeButton(win, "Test a kill", function() core().runTest("kill") end, "primary")
	test:SetPoint("RIGHT", stats, "LEFT", -8, 0)

	-- Navigation
	local nav = CreateFrame("Frame", nil, win, "BackdropTemplate")
	nav:SetPoint("TOPLEFT", 1, -(HEADER_H + 3))
	nav:SetPoint("BOTTOMLEFT", 1, 1)
	nav:SetWidth(NAV_W)
	nav:SetBackdrop({ bgFile = WHITE })
	nav:SetBackdropColor(COLORS.nav[1], COLORS.nav[2], COLORS.nav[3], SKIN.light and 1 or (SKIN.veil and 0.35 or 0.92))
	-- (lighter at the top, and a fading edge on its right)
	local navSheen = nav:CreateTexture(nil, "BACKGROUND", nil, 1)
	navSheen:SetPoint("TOPLEFT")
	navSheen:SetPoint("BOTTOMRIGHT", nav, "RIGHT")
	navSheen:Hide()
	local navEdge = nav:CreateTexture(nil, "BORDER")
	navEdge:SetPoint("TOPRIGHT")
	navEdge:SetPoint("BOTTOMRIGHT")
	if SKIN.band == "original" then
		navEdge:Hide()
	else
		-- (the label's double rule, the arcade's yellow, the terminal's amber, the iron seam)
		local e = ({ sauce = COLORS.border, arcade = { 0.16, 0.15, 0.32 }, veil = { 0.30, 0.25, 0.15 }, hud = COLORS.border, forged = { 0.30, 0.26, 0.21 } })[SKIN.band] or COLORS.border
		navEdge:SetWidth((SKIN.band == "hud" or SKIN.band == "arcade") and 1 or (SKIN.band == "sauce" and 3 or 2))
		navEdge:SetColorTexture(e[1], e[2], e[3], 1)
	end
	navButtons = {}
	local function navButton(parent, s)
		local b = CreateFrame("Button", nil, parent)
		b:SetSize(NAV_W - 16, NAV_ROW)
		b.bg = b:CreateTexture(nil, "BACKGROUND")
		b.bg:SetAllPoints()
		local hl = b:CreateTexture(nil, "HIGHLIGHT")
		hl:SetAllPoints()
		if SKIN.nav == "original" then hl:SetColorTexture(1, 1, 1, 0.04)
		else fade(hl, "HORIZONTAL", { 1, 1, 1, 0.06 }, { 1, 1, 1, 0 }) end
		b.tint = NAV_TINT[s.id] or COLORS.muted
		-- (the picked page: a bar of its colour on the left edge, glowing)
		b.bar = b:CreateTexture(nil, "ARTWORK")
		b.bar:SetPoint("TOPLEFT", -8, 0)
		b.bar:SetPoint("BOTTOMLEFT", -8, 0)
		b.bar:SetWidth(3)
		b.bar:SetColorTexture(b.tint[1], b.tint[2], b.tint[3], 1)
		b.tile = b:CreateTexture(nil, "ARTWORK")
		b.tile:SetSize(24, 24)
		b.tile:SetPoint("LEFT", 4, 0)
		b.icon = b:CreateTexture(nil, "OVERLAY")
		b.icon:SetSize(16, 16)
		b.icon:SetPoint("CENTER", b.tile, "CENTER")
		b.icon:SetTexture(core().MEDIA .. "Icons\\" .. (s.icon or s.id))
		b.icon:SetVertexColor(b.tint[1], b.tint[2], b.tint[3])
		b.name = text(b, SKIN.nav == "original" and 14 or 13)
		b.name:SetPoint("LEFT", b.tile, "RIGHT", 10, 0)
		if SKIN.nav ~= "original" then
			-- (the style's label font, in capitals where it has them)
			local size = ({ ink = 16, neon = 18, terminal = 13, banner = 12, veil = 14 })[SKIN.nav] or 13
			font(b.name, size, "", sfont("labelFont"))
			b.label = SKIN.caps and ST.upper(s.label) or s.label
		end
		b.name:SetText(b.label or s.label)
		-- a small note on the right ("2/3" on Challenges), from the section's badge()
		b.badge = text(b, 10, COLORS.accent)
		b.badge:SetPoint("RIGHT", b, "RIGHT", -10, 0)
		b.badge:SetText(s.badge and s.badge() or "")
		-- NEW beside a new page's name, until it's opened (ST.isNew)
		if ST.NEW_PAGES[s.id] then
			b.newTag = ST.newPill(b)
			b.newTag:SetPoint("LEFT", b.name, "RIGHT", 8, 0)
			b.newTag:SetShown(ST.isNew(s.id))
		end
		b.section = s
		b.id = s.id
		b:SetScript("OnClick", function() ui.show(s.id) end)
		navButtons[#navButtons + 1] = b
		return b
	end
	-- One menu per mode: the pages in their groups from the top, Patch notes pinned to the bottom
	local byId = {}
	for _, s in ipairs(sections) do byId[s.id] = s end
	local function buildMenu(groups, extras)
		local menu = CreateFrame("Frame", nil, nav)
		menu:SetAllPoints()
		menu.pages = {}
		local y, placed = 44, {}
		local function place(s)
			navButton(menu, s):SetPoint("TOPLEFT", 8, -y)
			placed[s.id], menu.pages[s.id] = true, true
			y = y + NAV_STEP
		end
		for _, group in ipairs(groups) do
			if group[1] then
				local header = menu:CreateFontString(nil, "OVERLAY")
				if SKIN.nav == "original" then
					font(header, 10)
					header:SetTextColor(0.49, 0.44, 0.40)
				else
					font(header, SKIN.nav == "terminal" and 11 or 10, "", SKIN.nav ~= "banner" and (sfont("body") or sfont("labelFont")) or nil)
					header:SetTextColor(COLORS.muted[1], COLORS.muted[2], COLORS.muted[3])
				end
				header:SetPoint("TOPLEFT", 14, -(y + 8))
				local label = group[1]
				if SKIN.nav == "neon" or SKIN.nav == "veil" then
					-- (spaced capitals, as on a synth's panel, or a quiet heading over the world)
					font(header, SKIN.nav == "veil" and 10 or 14, "", sfont("labelFont"))
					label = ST.upper(label):gsub("(.)", "%1 "):gsub(" +$", "")
				end
				header:SetText(SKIN.nav == "terminal" and ("-- " .. label) or label)
				if SKIN.nav ~= "original" then
					local rule = hairline(menu, SKIN.nav == "neon" and COLORS.violet or COLORS.accent, (SKIN.nav == "neon" or SKIN.nav == "veil") and 0.3 or 0.5)
					rule:SetPoint("LEFT", header, "RIGHT", 8, 0)
					rule:SetPoint("RIGHT", menu, "RIGHT", -14, 0)
				end
				y = y + NAV_HEADER
			end
			for _, id in ipairs(group[2]) do if byId[id] then place(byId[id]) end end
		end
		for _, s in ipairs(sections) do
			if s.bottom then
				menu.bottom = navButton(menu, s)
				menu.bottom:SetPoint("BOTTOMLEFT", 8, 12)
				menu.pages[s.id] = true
			elseif extras and not placed[s.id] and not s.classicOnly then
				place(s) -- (a page not in a group yet: at the end of the list)
			end
		end
		return menu
	end
	win.menus = { modern = buildMenu(NAV_GROUPS, true), classic = buildMenu(NAV_GROUPS_CLASSIC, false) }
	ui.buildSearch(nav)
	local bottom = win.menus.modern.bottom
	win.snoozeText = text(nav, 12, COLORS.gold)
	if bottom then
		win.snoozeText:SetPoint("BOTTOMLEFT", bottom, "TOPLEFT", 8, 10)
	else
		win.snoozeText:SetPoint("BOTTOMLEFT", 16, 16)
	end
	win.snoozeText:SetWidth(NAV_W - 32)

	buildPreview(win)

	-- The scrolling page, with a thin scrollbar of our own
	local top = HEADER_H + 14 + PREVIEW_H + 16
	scroll = CreateFrame("ScrollFrame", nil, win)
	scroll:SetPoint("TOPLEFT", win, "TOPLEFT", CONTENT_X, -top)
	scroll:SetPoint("BOTTOMRIGHT", win, "BOTTOMRIGHT", -(CONTENT_RIGHT + 6), 16)
	scroll:EnableMouseWheel(true)
	scroll:SetScript("OnMouseWheel", function(self, delta)
		local range = self:GetVerticalScrollRange() or 0
		self:SetVerticalScroll(math.max(0, math.min(range, self:GetVerticalScroll() - delta * 60)))
		updateScrollbar()
	end)
	scroll:SetScript("OnScrollRangeChanged", updateScrollbar)
	scroll.thumb = win:CreateTexture(nil, "OVERLAY")
	scroll.thumb:SetWidth(4)
	if SKIN.band == "original" then scroll.thumb:SetColorTexture(COLORS.accent[1], COLORS.accent[2], COLORS.accent[3], 0.7)
	else fade(scroll.thumb, "VERTICAL", { COLORS.hot[1], COLORS.hot[2], COLORS.hot[3], 0.75 }, { COLORS.accent[1], COLORS.accent[2], COLORS.accent[3], 0.9 }) end

	-- Resize handle: drag the bottom-right corner; the page is laid out again for the new width
	local grip = CreateFrame("Button", nil, win)
	grip:SetSize(18, 18)
	grip:SetPoint("BOTTOMRIGHT", -3, 3)
	grip:SetNormalTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
	grip:SetHighlightTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Highlight")
	grip:SetPushedTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Down")
	grip:SetScript("OnMouseDown", function() closePopup() win:StartSizing("BOTTOMRIGHT") end)
	grip:SetScript("OnMouseUp", function()
		win:StopMovingOrSizing()
		saved.width, saved.height = win:GetSize()
		local point, _, _, x, y = win:GetPoint()
		saved.point, saved.x, saved.y = point, x, y
		for id, page in pairs(pages) do page:Hide() pages[id] = nil end
		ui.show(current or "home", true)
	end)

	win:SetScript("OnShow", function()
		local t = S().snoozedUntil()
		win.snoozeText:SetText(t and ("Sounds snoozed\nuntil " .. date("%H:%M", t)) or "")
		refreshPreview()
	end)
end

-- ---------------------------------------------------------------------------------------------
-- Search: the box at the top of the menu. The index is every page's controls (their labels and
-- descriptions), built the first time it's needed; a result opens its page, scrolls to it and
-- flashes it.
-- ---------------------------------------------------------------------------------------------
-- Everyday words for what the labels call something else
local SEARCH_WORDS = {
	loud = { "sound", "voice", "channel", "humiliation" }, volume = { "sound", "channel" },
	quiet = { "mute", "snooze", "in combat" }, silence = { "mute", "snooze" },
	friends = { "friend", "party", "guild", "share", "kudos" }, pvp = { "kos", "war", "gank", "battleground", "radar", "bounty" },
	wanted = { "bounty" }, reward = { "bounty" }, gold = { "bounty" }, hunt = { "bounty" }, price = { "bounty" },
	spy = { "radar", "nearby", "enemy" }, enemy = { "radar", "nearby", "kos" }, nearby = { "radar" },
	look = { "font", "text", "sparkle", "flash", "size" }, effects = { "sparkle", "flash", "animated" },
	move = { "unlock", "position" }, annoying = { "mute", "snooze", "chat", "hide" },
}
local searchIndex
local function plain(s) return (tostring(s or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|T.-|t", "")) end

function ui.searchIndex()
	if searchIndex then return searchIndex end
	searchIndex = {}
	local menu = win and win.menus and win.menus[ui.mode()]
	for _, s in ipairs(sections) do
		if s.id ~= "news" and (not menu or menu.pages[s.id]) then
			local ok, cards = pcall(s.build)
			if ok and type(cards) == "table" then
				for _, card in ipairs(cards) do
					for _, item in ipairs(card.items or {}) do
						if item.frame then item.frame:Hide() end
						local label = plain(item.label)
						-- (short buttons like "Play" or "Lock" only add noise)
						if label ~= "" and not (item.button and #label < 8) then
							searchIndex[#searchIndex + 1] = { page = s.id, pageLabel = s.label, label = item.label,
								text = label, desc = plain(item.desc), card = card.title }
						end
					end
				end
			end
		end
	end
	return searchIndex
end
function ui.forgetSearch() searchIndex = nil end

function ui.search(query)
	local q = strlower(strtrim(query or ""))
	if q == "" then return {} end
	local terms, extra = {}, {}
	for word in q:gmatch("%S+") do
		terms[#terms + 1] = word
		for _, x in ipairs(SEARCH_WORDS[word] or {}) do extra[#extra + 1] = x end
	end
	local hits = {}
	for _, e in ipairs(ui.searchIndex()) do
		local label = strlower(e.text)
		local hay = label .. " " .. strlower(e.desc) .. " " .. strlower(plain(e.card)) .. " " .. strlower(e.pageLabel)
		local score, all = 0, true
		for _, t in ipairs(terms) do
			if label:find(t, 1, true) then score = score + 3
			elseif hay:find(t, 1, true) then score = score + 2
			else all = false end
		end
		if not all then score = 0 end
		for _, x in ipairs(extra) do if hay:find(x, 1, true) then score = score + 1 end end
		if score > 0 then hits[#hits + 1] = { score = score, entry = e } end
	end
	table.sort(hits, function(a, b)
		if a.score ~= b.score then return a.score > b.score end
		return a.entry.text < b.entry.text
	end)
	local out = {}
	for i = 1, math.min(#hits, 30) do out[i] = hits[i].entry end
	return out
end

-- A gold glow over a control that fades out
local flasher
function ui.flash(f)
	if not f then return end
	f.searchGlow = f.searchGlow or f:CreateTexture(nil, "BACKGROUND")
	local glow = f.searchGlow
	glow:ClearAllPoints()
	glow:SetPoint("TOPLEFT", -6, 4)
	glow:SetPoint("BOTTOMRIGHT", 6, -4)
	glow:SetColorTexture(COLORS.gold[1], COLORS.gold[2], COLORS.gold[3], 0.35)
	glow:Show()
	flasher = flasher or CreateFrame("Frame")
	local started = GetTime()
	flasher:SetScript("OnUpdate", function(self)
		local t = GetTime() - started
		if t >= 1.8 then glow:Hide() self:SetScript("OnUpdate", nil) return end
		glow:SetAlpha(t < 0.9 and 1 or (1.8 - t) / 0.9)
	end)
end

-- Open a result: its page, and the control itself
function ui.jumpTo(e)
	ui.show(e.page, true)
	local tries = 0
	local function go()
		local page = current == e.page and pages[e.page]
		local f = page and page.labels and page.labels[e.label]
		if not f then
			tries = tries + 1
			if tries < 6 then C_Timer.After(0.05, go) end
			return
		end
		local okTop, top = pcall(f.GetTop, f)
		local okPage, pageTop = pcall(page.GetTop, page)
		if okTop and okPage and type(top) == "number" and type(pageTop) == "number" then
			local range = scroll:GetVerticalScrollRange() or 0
			scroll:SetVerticalScroll(math.max(0, math.min(range, pageTop - top - 24)))
			updateScrollbar()
		end
		ui.flash(f)
	end
	C_Timer.After(0, go)
end

-- The box and its results list
local RESULT_ROWS = 8
-- parent: where the box goes; owner: the window (or WoW's settings page) it belongs to; place:
-- anchors the box (default: the top of the window's menu)
function ui.buildSearch(parent, owner, place)
	owner = owner or win
	local native = skin.native
	local box = CreateFrame("EditBox", nil, parent, native and "InputBoxTemplate" or "BackdropTemplate")
	if not native then paint(box, COLORS.field, 1) end
	if place then
		place(box)
	else
		box:SetPoint("TOPLEFT", 8, -10)
		box:SetPoint("TOPRIGHT", -8, -10)
	end
	box:SetHeight(native and 22 or 26)
	box:SetAutoFocus(false)
	font(box, 13)
	box:SetTextColor(1, 1, 1)
	if not native then box:SetTextColor(COLORS.text[1], COLORS.text[2], COLORS.text[3]) end
	box:SetTextInsets(native and 20 or 30, 8, 0, 0)
	local glass = box:CreateTexture(nil, "OVERLAY")
	glass:SetSize(14, 14)
	glass:SetPoint("LEFT", native and 2 or 9, 0)
	glass:SetTexture(core().MEDIA .. "Icons\\search")
	glass:SetVertexColor(COLORS.muted[1], COLORS.muted[2], COLORS.muted[3])
	if not native then
		box:SetScript("OnEditFocusGained", function() box:SetBackdropBorderColor(COLORS.accent[1], COLORS.accent[2], COLORS.accent[3], 1) end)
		box:SetScript("OnEditFocusLost", function() box:SetBackdropBorderColor(COLORS.border[1], COLORS.border[2], COLORS.border[3], 1) end)
	end
	local hint = text(box, native and 12 or 13, COLORS.muted)
	hint:SetPoint("LEFT", native and 20 or 30, 0)
	hint:SetText("Search settings")
	owner.search = box

	local list = CreateFrame("Frame", nil, owner, "BackdropTemplate")
	paint(list, COLORS.panel, 1, COLORS.accent)
	list:SetFrameStrata(owner == win and "DIALOG" or "FULLSCREEN_DIALOG")
	list:SetPoint("TOPLEFT", box, "BOTTOMLEFT", 0, -4)
	list:SetWidth(380)
	list:Hide()
	list.rows = {}
	for i = 1, RESULT_ROWS do
		local r = CreateFrame("Button", nil, list)
		r:SetHeight(38)
		r:SetPoint("TOPLEFT", 1, -1 - (i - 1) * 38)
		r:SetPoint("TOPRIGHT", -1, -1 - (i - 1) * 38)
		local hl = r:CreateTexture(nil, "HIGHLIGHT")
		hl:SetAllPoints()
		hl:SetColorTexture(1, 1, 1, 0.06)
		r.name = text(r, 13)
		r.name:SetPoint("TOPLEFT", 12, -5)
		r.name:SetPoint("RIGHT", -12, 0)
		r.name:SetWordWrap(false)
		r.sub = text(r, 11, COLORS.muted)
		r.sub:SetPoint("TOPLEFT", r.name, "BOTTOMLEFT", 0, -3)
		r.sub:SetPoint("RIGHT", -12, 0)
		r.sub:SetWordWrap(false)
		r:SetScript("OnClick", function()
			list:Hide()
			box:ClearFocus()
			if r.entry then ui.jumpTo(r.entry) end
		end)
		list.rows[i] = r
	end
	list.none = text(list, 12, COLORS.muted)
	list.none:SetPoint("TOPLEFT", 12, -10)
	owner.searchList = list

	local function update()
		local query = box:GetText() or ""
		hint:SetShown(query == "")
		if strtrim(query) == "" then list:Hide() return end
		local results = ui.search(query)
		for i, r in ipairs(list.rows) do
			local e = results[i]
			r.entry = e
			r:SetShown(e ~= nil)
			if e then
				r.name:SetText(e.text)
				r.sub:SetText("|cffffd100" .. e.pageLabel .. "|r" .. ((e.desc ~= "" and ("  " .. e.desc)) or (e.card and ("  " .. plain(e.card)) or "")))
			end
		end
		list.none:SetText(#results == 0 and ("Nothing for \"" .. strtrim(query) .. "\". Try sound, guild or text.") or "")
		list:SetHeight(#results == 0 and 34 or (math.min(#results, RESULT_ROWS) * 38 + 2))
		list:Show()
	end
	box:SetScript("OnTextChanged", update)
	box:SetScript("OnEnterPressed", function(self)
		local first = list.rows[1].entry
		self:ClearFocus()
		list:Hide()
		if first then ui.jumpTo(first) end
	end)
	box:SetScript("OnEscapePressed", function(self) self:SetText("") self:ClearFocus() list:Hide() end)
	owner:HookScript("OnHide", function() list:Hide() end)
	return box, list
end

-- Show the menu for the mode, and a page that belongs to it
function ui.applyMode()
	ui.forgetSearch()
	if hosts.blizz and hosts.blizz.applyMode then hosts.blizz.applyMode() end
	if not win or not win.menus then return end
	local mode = ui.mode()
	win.menus.modern:SetShown(mode == "modern")
	win.menus.classic:SetShown(mode == "classic")
	if win:IsShown() and host == hosts.window then
		local menu = win.menus[mode]
		ui.show((current and menu.pages[current]) and current or (mode == "classic" and "classic" or "home"), true)
	end
end

-- Forget the window (and its pages): the next ui.open builds it again from scratch
function ui.reset()
	if win then pcall(win.Hide, win) end
	useHost(hosts.window)
	win, current = nil, nil
	for id in pairs(pages) do pages[id] = nil end
end

-- Build the window again in the style just picked, on the page it was on, if it was open
function ui.rebuild()
	if not win then return end
	useHost(hosts.window) -- (the window's page, even while WoW's Options draw theirs)
	local page, shown = current, win:IsShown()
	local point = { win:GetPoint() }
	ui.reset()
	if shown then
		ui.open(page)
		-- (where it was: the new window opens where the old one stood)
		if point[1] and win then pcall(function() win:ClearAllPoints() win:SetPoint(unpack(point)) end) end
	end
end

function ui.open(page)
	-- (WoW's settings close: one place at a time)
	if host ~= hosts.window and ui.visible() and SettingsPanel then pcall(HideUIPanel, SettingsPanel) end
	useHost(hosts.window)
	if not win then
		local ok, err = pcall(buildWindow)
		if not ok then
			ui.reset()
			error(err, 0)
		end
	end
	win:Show()
	ui.applyMode()
	local menu = win.menus[ui.mode()]
	if type(page) ~= "string" then
		page = (current and menu.pages[current]) and current or (ui.mode() == "classic" and "classic" or "home")
	end
	ui.show(page)
end

-- ---------------------------------------------------------------------------------------------
-- WoW's Settings > AddOns: every page of the window as an entry under Spicy Kill Streaks, drawn
-- by the same code (so nothing differs). The main entry is Home (Classic in Classic mode), then
-- the menu's pages in order. One stage (a title bar, the preview and the scrolling page) moves to
-- whichever entry is open.
-- ---------------------------------------------------------------------------------------------
local BLIZZ_HEADER = 46
local function blizzRoot() return ui.mode() == "classic" and "classic" or "home" end

-- The pages under the main entry, in the window's menu order (Patch notes last)
function ui.settingsPages()
	local out, seen, byId = {}, { home = true, classic = true }, {}
	for _, s in ipairs(sections) do byId[s.id] = s end
	local function add(s) if s and not seen[s.id] then out[#out + 1] = s seen[s.id] = true end end
	for _, group in ipairs(NAV_GROUPS) do
		for _, id in ipairs(group[2]) do add(byId[id]) end
	end
	-- (a page not in a group yet, as the window's menu does; Patch notes last)
	for _, s in ipairs(sections) do if not s.bottom and not s.classicOnly then add(s) end end
	for _, s in ipairs(sections) do if s.bottom then add(s) end end
	return out
end

local function buildStage(B)
	-- (in Blizzard's style, like its own settings pages: no background of our own)
	skin.native = true
	local stage = CreateFrame("Frame", nil, UIParent)
	B.stage = stage
	-- The page's name in gold, what it's for under it, the window's actions and search on the right
	B.title = stage:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
	B.title:SetPoint("TOPLEFT", 18, -14)
	B.hint = stage:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	B.hint:SetTextColor(NATIVE_MUTED[1], NATIVE_MUTED[2], NATIVE_MUTED[3])
	B.hint:SetPoint("TOPLEFT", B.title, "BOTTOMLEFT", 0, -6)
	local window = makeButton(stage, "Full window", function() ui.open(current) end, "secondary", 100, 22)
	window:SetPoint("TOPRIGHT", -18, -10)
	local debug = makeButton(stage, "Debug log", function() core().debugLog.setEnabled(not core().isDebugOn()) end,
		"secondary", 90, 22)
	debug:SetPoint("RIGHT", window, "LEFT", -4, 0)
	local test = makeButton(stage, "Test a kill", function() core().runTest("kill") end, "primary", 90, 22)
	test:SetPoint("RIGHT", debug, "LEFT", -4, 0)
	ui.buildSearch(stage, stage, function(box)
		box:SetPoint("TOPRIGHT", window, "BOTTOMRIGHT", 0, -6)
		box:SetWidth(288)
	end)
	local line = stage:CreateTexture(nil, "ARTWORK")
	line:SetColorTexture(1, 1, 1, 0.14)
	line:SetHeight(1)
	line:SetPoint("TOPLEFT", 18, -(BLIZZ_HEADER + 22))
	line:SetPoint("TOPRIGHT", -18, -(BLIZZ_HEADER + 22))

	-- The preview, under the title bar (the page moves up when it has none)
	local top = BLIZZ_HEADER + 34
	buildPreview(stage, 18, top, 18)
	scroll = CreateFrame("ScrollFrame", nil, stage)
	scroll:EnableMouseWheel(true)
	scroll:SetScript("OnMouseWheel", function(self, delta)
		local range = self:GetVerticalScrollRange() or 0
		self:SetVerticalScroll(math.max(0, math.min(range, self:GetVerticalScroll() - delta * 60)))
		updateScrollbar()
	end)
	scroll:SetScript("OnScrollRangeChanged", updateScrollbar)
	scroll.thumb = stage:CreateTexture(nil, "OVERLAY")
	scroll.thumbX = 0 -- (in the gap right of the cards)
	scroll.thumb:SetWidth(4)
	scroll.thumb:SetColorTexture(0.6, 0.6, 0.6, 0.6)
	B.scroll = scroll
	B.layout = function(shown)
		local y = top + (shown and (PREVIEW_H + 14) or 0)
		B.scroll:ClearAllPoints()
		B.scroll:SetPoint("TOPLEFT", stage, "TOPLEFT", 18, -y)
		B.scroll:SetPoint("BOTTOMRIGHT", stage, "BOTTOMRIGHT", -4, 10)
	end
	B.layout(true)
	skin.native = false
end

-- An entry was opened: move the stage there and show its page
local function showEntry(B, canvas)
	useHost(B)
	if not B.stage then buildStage(B) end
	local stage = B.stage
	stage:SetParent(canvas)
	stage:ClearAllPoints()
	stage:SetAllPoints(canvas)
	stage:SetFrameLevel((canvas:GetFrameLevel() or 1) + 2)
	stage:Show()
	local id = canvas.page()
	B.section = id
	ST.markSeen(id)
	for _, s in ipairs(sections) do
		if s.id == id then
			B.title:SetText(s.label)
			B.hint:SetText(s.hint or "")
		end
	end
	local tries = 0
	local function go()
		if B.section ~= id or not stage:IsVisible() then return end
		-- (the page is laid out for the scroll frame's width, known once the panel is drawn)
		if (scroll:GetWidth() or 0) < 100 and tries < 30 then
			tries = tries + 1
			C_Timer.After(0, go)
			return
		end
		B.opening = true
		local ok, err = pcall(ui.show, id, true)
		B.opening = false
		if not ok then error(err, 0) end
	end
	go()
end

-- Register the entries. Returns true when WoW's Settings API is there (else the old button stays).
function ui.registerSettings()
	if hosts.blizz then return true end
	if not (Settings and Settings.RegisterCanvasLayoutCategory and Settings.RegisterCanvasLayoutSubcategory
		and Settings.RegisterAddOnCategory) then return false end
	local B = { preview = {}, pages = {}, ids = {}, native = true }
	-- Another page: open its entry (a page that has none opens in the window)
	B.go = function(id)
		if B.opening or id == B.section then return false end
		local target = (id == blizzRoot()) and B.rootID or B.ids[id]
		if target and Settings.OpenToCategory then
			Settings.OpenToCategory(target)
		else
			ui.open(id)
		end
		return true
	end
	-- Classic and Modern swap the main entry's page
	B.applyMode = function()
		if B.section and B.stage and B.stage:IsVisible() and (B.section == "home" or B.section == "classic") then
			B.section = nil
			showEntry(B, B.root)
		end
	end
	local function canvas(page)
		local f = CreateFrame("Frame")
		-- (hidden until WoW shows it: a frame made shown gets no OnShow from Show(), so the
		-- page would stay blank on its first visit)
		f:Hide()
		f.page = page
		-- (WoW's settings call these on its own buttons; nothing to do: every change saves at once)
		f.OnCommit, f.OnDefault, f.OnRefresh = function() end, function() end, function() end
		f:SetScript("OnShow", function(self)
			local ok, err = pcall(showEntry, B, self)
			if not ok then
				self.err = self.err or self:CreateFontString(nil, "OVERLAY", "GameFontRedSmall")
				self.err:SetPoint("TOPLEFT", 16, -16)
				self.err:SetPoint("RIGHT", -16, 0)
				self.err:SetJustifyH("LEFT")
				self.err:SetText("This page failed to load: " .. tostring(err))
			end
		end)
		f:SetScript("OnHide", function() closePopup() if ns.preview and ns.preview.clear then pcall(ns.preview.clear) end end)
		return f
	end
	B.root = canvas(blizzRoot)
	local category = Settings.RegisterCanvasLayoutCategory(B.root, core().TITLE)
	for _, s in ipairs(ui.settingsPages()) do
		local id = s.id
		-- (NEW after a new page's name: WoW's list keeps its names until the next /reload)
		local label = ST.isNew(id) and (s.label .. "  " .. ST.NEW_TEXT) or s.label
		local sub = Settings.RegisterCanvasLayoutSubcategory(category, canvas(function() return id end), label)
		B.ids[id] = sub and sub.GetID and sub:GetID() or sub
	end
	Settings.RegisterAddOnCategory(category)
	B.rootID = category.GetID and category:GetID() or category
	B.category = category
	hosts.blizz = B
	return true
end

-- /sks and the minimap button: the Classic WoW theme opens WoW's Options > AddOns (out of combat,
-- where WoW allows it), else the window
function ui.openPreferred(page)
	local B = hosts.blizz
	if ui.theme() == "classic" and B and B.rootID and Settings and Settings.OpenToCategory
		and not (InCombatLockdown and InCombatLockdown()) then
		local target = (type(page) == "string" and page ~= blizzRoot() and B.ids[page]) or B.rootID
		if pcall(Settings.OpenToCategory, target) then
			if win and win:IsShown() then win:Hide() end
			return
		end
	end
	ui.open(page)
end
-- Is our page showing in WoW's Options?
function ui.inSettingsPanel() return host ~= hosts.window and ui.visible() end

-- ---------------------------------------------------------------------------------------------
-- First-run setup: a banner, a centred step title, clickable cards and one big button
-- ---------------------------------------------------------------------------------------------
local SETUP_W, SETUP_H = 920, 660
local BANNER_H = 150
local PAGE_TOP = BANNER_H + 96 -- below the banner, step line, title and subtitle
local PAGE_W = SETUP_W - 60
local SHARING_STEP = 5 -- (in the Modern flow)
local setup, setupStep, finish
local STEPS = {}

-- A card: title, a line of description, an optional sample line on top, a tick when selected
local function makeCard(parent)
	local b = CreateFrame("Button", nil, parent, "BackdropTemplate")
	paint(b, COLORS.panel, 1)
	b.sample = b:CreateFontString(nil, "OVERLAY")
	font(b.sample, 22, "OUTLINE")
	b.sample:SetPoint("TOP", 0, -26)
	b.title = b:CreateFontString(nil, "OVERLAY", skin.classic and "GameFontNormalLarge" or "GameFontHighlightLarge")
	b.title:SetPoint("TOP", b.sample, "BOTTOM", 0, -12)
	b.desc = b:CreateFontString(nil, "OVERLAY", "GameFontDisable")
	b.desc:SetPoint("TOP", b.title, "BOTTOM", 0, -8)
	b.desc:SetJustifyH("CENTER")
	b.desc:SetJustifyV("TOP")
	b.check = b:CreateTexture(nil, "OVERLAY")
	b.check:SetTexture("Interface\\Buttons\\UI-CheckBox-Check")
	b.check:SetSize(24, 24)
	b.check:SetPoint("TOPLEFT", 6, -6)
	b.badge = b:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
	b.badge:SetPoint("TOPRIGHT", -10, -10)
	local hl = b:CreateTexture(nil, "HIGHLIGHT")
	hl:SetPoint("TOPLEFT", 1, -1)
	hl:SetPoint("BOTTOMRIGHT", -1, 1)
	hl:SetColorTexture(1, 1, 1, 0.04)
	return b
end

-- info = { title, desc, sample = text, sampleFont = path, sampleColor = { r, g, b }, badge = text }
local function setCard(b, info, selected)
	b.title:SetText(info.title or "")
	b.title:SetWidth(b:GetWidth() - 12)
	b.title:SetWordWrap(false)
	b.desc:SetWidth(b:GetWidth() - 24)
	b.desc:SetText(info.desc or "")
	if info.sample then
		local size, path, c = info.sampleSize or 22, info.sampleFont, info.sampleColor or { 1, 1, 1 }
		if b.classicLook and path and core().fonts.bangers and path == core().fonts.bangers.path and not info.keepFont then
			-- (Classic WoW: a Bangers sample in WoW's gold Friz, as the other headings)
			size, path, c = math.floor(size * 0.6 + 0.5), nil, CLASSIC_GOLD
		end
		font(b.sample, size, b.classicLook and not path and "" or "OUTLINE", path)
		b.sample:SetText("")
		b.sample:SetText(info.sample)
		b.sample:SetTextColor(c[1], c[2], c[3])
		b.sample:Show()
		b.title:SetPoint("TOP", b.sample, "BOTTOM", 0, -12)
	else
		b.sample:Hide()
		b.title:SetPoint("TOP", b, "TOP", 0, -28)
	end
	b.badge:SetText(info.badge or "")
	b.check:SetShown(selected and true or false)
	if b.classicLook then -- (WoW's tooltip edge: gold when picked)
		local c = selected and CLASSIC_GOLD or CLASSIC_EDGE
		b:SetBackdropColor(selected and 0.12 or 0.03, selected and 0.09 or 0.03, selected and 0.02 or 0.07, 0.92)
		b:SetBackdropBorderColor(c[1], c[2], c[3], 1)
	elseif selected then
		b:SetBackdropColor(COLORS.sel[1], COLORS.sel[2], COLORS.sel[3], 1)
		b:SetBackdropBorderColor(COLORS.accent[1], COLORS.accent[2], COLORS.accent[3], 1)
	else
		b:SetBackdropColor(COLORS.panel[1], COLORS.panel[2], COLORS.panel[3], 1)
		b:SetBackdropBorderColor(COLORS.border[1], COLORS.border[2], COLORS.border[3], 1)
	end
end

-- Lay `count` cards out in a centred row at `top` (pixels below the page top)
local function cardRow(page, count, top, height, maxWidth)
	local gap = 14
	local width = math.min(maxWidth or 220, (PAGE_W - gap * (count - 1)) / count)
	local total = width * count + gap * (count - 1)
	local cards = {}
	for i = 1, count do
		local b = makeCard(page)
		b:SetSize(width, height)
		b:SetPoint("TOPLEFT", page, "TOPLEFT", (PAGE_W - total) / 2 + (i - 1) * (width + gap), -top)
		cards[i] = b
	end
	return cards
end

local function pageText(page, text, top, fontObject)
	local fs = page:CreateFontString(nil, "OVERLAY", fontObject or "GameFontHighlight")
	fs:SetPoint("TOP", page, "TOP", 0, -top)
	fs:SetWidth(PAGE_W - 80)
	fs:SetJustifyH("CENTER")
	fs:SetText(text)
	return fs
end

local function fontInfo(key)
	local f = core().fonts[key]
	return f and f.path
end

-- A setup card's bullet lines, each with its own square centred on it (an inline texture sits off
-- the line's middle)
local function bulletLines(b, lines)
	if b.bullets then return end
	b.bullets = {}
	for j, line in ipairs(lines) do
		local fs = b:CreateFontString(nil, "OVERLAY", "GameFontDisable")
		fs:SetPoint("TOPLEFT", b, "TOPLEFT", 40, -84 - (j - 1) * 26)
		fs:SetPoint("RIGHT", b, "RIGHT", -16, 0)
		fs:SetJustifyH("LEFT")
		fs:SetWordWrap(false)
		fs:SetTextColor(0.85, 0.80, 0.75)
		fs:SetText(line)
		local dot = b:CreateTexture(nil, "OVERLAY")
		dot:SetSize(6, 6)
		dot:SetColorTexture(COLORS.accent[1], COLORS.accent[2], COLORS.accent[3], 1)
		dot:SetPoint("RIGHT", fs, "LEFT", -12, 0)
		b.bullets[j] = fs
	end
end

-- The first choice: Full ("modern": everything; recommended) or Simple ("classic": just the announcer)
STEPS[1] = {
	title = "How do you want to play?",
	subtitle = "Pick one to get going. You can switch any time in /sks.",
	primary = "Next",
	hint = "Full is the recommended way to use Spicy Kill Streaks.",
	build = function(page)
		local cards = cardRow(page, 2, 0, 250, 410)
		local info = {
			{ key = "modern", sample = "FULL", sampleColor = COLORS.accent, badge = "|cffffd100Recommended|r",
				bullets = { "Announcer for killing blows, kill streaks and deaths", "Multiple effects options",
					"Kudos - react to friends' victories or failures", "Kill On Sight, Nemesis and Guild Wars",
					"Monthly guild scoreboard", "Share your kills with your party, guild and friends" } },
			{ key = "classic", sample = "SIMPLE", sampleColor = { 0.85, 0.80, 0.75 },
				bullets = { "Announcer for killing blows, streaks and deaths", "Voices and combat text options",
					"Simplified settings" } },
		}
		return function()
			for i, b in ipairs(cards) do
				local v = info[i]
				-- (the heading in the logo's font; no small title under it)
				setCard(b, { title = "", desc = "", sample = v.sample, sampleColor = v.sampleColor,
					sampleSize = 40, sampleFont = fontInfo("bangers"), badge = v.badge }, ui.mode() == v.key)
				bulletLines(b, v.bullets)
				b:SetScript("OnClick", function()
					ui.setMode(v.key)
					ui.setupStep(1) -- (the number of steps depends on the mode)
				end)
			end
		end
	end,
}

local VOICE_INFO = {
	{ key = "male", title = "Male", desc = "The classic announcer", sample = "KILLING SPREE!" },
	{ key = "female", title = "Female", desc = "Cool and sharp", sample = "KILLING SPREE!" },
	{ key = "sexy", title = "Sexy", desc = "Breathy and sultry", sample = "KILLING SPREE!" },
	{ key = "baby", title = "Baby", desc = "Silly", sample = "KILLING SPREE!" },
	{ key = "flamboyant", title = "Flamboyant", desc = "Fabulous, with rainbow callouts", sample = "HOMICIDAL!", rainbow = true },
	{ key = "zealot", title = "Zealot", desc = "Holy-warrior taunts, as callouts too", sample = "INSTRUMENT OF DEATH!", sampleSize = 14 },
	{ key = "trailer", title = "Movie Trailer", desc = "A narrator who slowly loses it", sample = "RAMPAGE!" },
	{ key = "nature", title = "Documentary", desc = "A wildlife narrator who loves a kill", sample = "IT KILLS FOR JOY." },
	{ key = "inquisitor", title = "Inquisitor", desc = "A zealous inquisitor who loves a purge", sample = "LET THEM BURN!" },
}
STEPS[2] = {
	title = "Pick a voice",
	subtitle = "Click one to hear it.",
	primary = "Next",
	hint = "More voice settings (Humiliation, mute, snooze) are under Sound in /sks.",
	build = function(page)
		-- two rows, the top one taking the odd card, all the same width
		local perRow = math.ceil(#VOICE_INFO / 2)
		local width = math.min(190, (PAGE_W - 14 * (perRow - 1)) / perRow)
		local cards = cardRow(page, perRow, 0, 138, width)
		for _, b in ipairs(cardRow(page, #VOICE_INFO - perRow, 152, 138, width)) do cards[#cards + 1] = b end
		return function()
			for i, b in ipairs(cards) do
				local v = VOICE_INFO[i]
				setCard(b, {
					title = v.title, desc = v.desc,
					sample = v.rainbow and S().rainbow(v.sample) or v.sample, sampleSize = v.sampleSize or 18,
					sampleColor = { 1, 0.6, 0.15 }, sampleFont = S().fontPath(P().fx.font),
					badge = P().soundpack == v.key and "|cffffd100Selected|r" or nil,
				}, P().soundpack == v.key)
				b:SetScript("OnClick", function()
					P().soundpack = v.key
					S().playForced("killingspree.ogg")
					setup.refresh()
				end)
			end
		end
	end,
}

-- A little picture of an effects level on its setup card: a dark slice of screen with GODLIKE!
-- as that level shows it (nothing, plain red, animated text, + sparkles, + the edge glow)
local function setupEffectPreview(card, key)
	local stage = CreateFrame("Frame", nil, card)
	stage:SetPoint("TOPLEFT", 10, -40)
	stage:SetPoint("BOTTOMRIGHT", -10, 10)
	local bg = stage:CreateTexture(nil, "BACKGROUND")
	bg:SetAllPoints()
	bg:SetColorTexture(0.05, 0.065, 0.05, 1)
	if key == "max" then
		local glow = stage:CreateTexture(nil, "BORDER")
		glow:SetAllPoints()
		glow:SetTexture("Interface\\FullScreenTextures\\LowHealth")
		glow:SetBlendMode("ADD")
		glow:SetVertexColor(1, 0.45, 0.1)
		glow:SetAlpha(0.8)
	end
	if key == "spicy" or key == "max" then
		local spots = { { -48, 10, 14 }, { 50, 12, 12 }, { -36, -12, 10 }, { 40, -11, 13 }, { -6, 16, 9 }, { 8, -16, 8 } }
		for _, sp in ipairs(spots) do
			local star = stage:CreateTexture(nil, "ARTWORK")
			star:SetTexture("Interface\\Cooldown\\star4")
			star:SetBlendMode("ADD")
			star:SetVertexColor(1, 0.75, 0.25)
			star:SetSize(sp[3], sp[3])
			star:SetPoint("CENTER", stage, "CENTER", sp[1], sp[2])
		end
	end
	local t = stage:CreateFontString(nil, "OVERLAY")
	t:SetPoint("CENTER", 0, 0)
	font(t, 14, "OUTLINE")
	return {
		refresh = function()
			if key == "off" then
				font(t, 11)
				t:SetText("sounds only")
				t:SetTextColor(0.45, 0.42, 0.38)
			elseif key == "plain" then
				font(t, 14, "OUTLINE")
				t:SetText("GODLIKE!")
				t:SetTextColor(1, 0.2, 0.1)
			else
				local path = S().fontPath(P().fx.font)
				font(t, 20, "THICKOUTLINE", path)
				t:SetText("")
				t:SetText("GODLIKE!")
				local c = core().rankColors[6] or { 1, 0.8, 0.2 }
				t:SetTextColor(c[1], c[2], c[3])
			end
		end,
	}
end

local FONT_ROWS = {
	{ "bangers", "impact", "luckiest", "anton", "russo", "bebas" },
	{ "blackops", "expressway", "grandstander", "orbitron", "pressstart", "marker" },
}
-- Some fonts are wider or taller than others: their sample size on the cards
local FONT_SAMPLE_SIZE = { pressstart = 11, orbitron = 16, blackops = 18, russo = 18, luckiest = 18, grandstander = 18 }
STEPS[3] = {
	title = "How much flair?",
	subtitle = "What shows on screen when you get a kill, and in which font. Each click shows it in game.",
	primary = "Next",
	hint = "Drag the text somewhere else later with /sks unlock.",
	build = function(page)
		local levels = BUNDLES.effects.options
		-- only the first click plays the sound; after that, just the effects
		local heard = false
		local function show(what)
			S().noSound = heard
			pcall(core().preview, what)
			S().noSound = false
			heard = true
		end
		local levelCards = cardRow(page, #levels, 0, 104, 170)
		-- Two rows of fonts (Expressway only when Daylight UI is installed)
		local fontKeys, fontCards = {}, {}
		for r, row in ipairs(FONT_ROWS) do
			local keys = {}
			for _, key in ipairs(row) do
				if core().fonts[key] and S().fontAvailable(key) then keys[#keys + 1] = key end
			end
			local cards = cardRow(page, #keys, 114 + (r - 1) * 92, 84, 140)
			for i, b in ipairs(cards) do
				fontKeys[#fontKeys + 1] = keys[i]
				fontCards[#fontCards + 1] = b
			end
		end
		return function()
			local p = P()
			local picked = BUNDLES.effects.get()
			for i, b in ipairs(levelCards) do
				local key, name = levels[i][1], levels[i][2]
				setCard(b, { title = name }, picked == key)
				b.title:SetPoint("TOP", b, "TOP", 0, -12)
				b.preview = b.preview or setupEffectPreview(b, key)
				b.preview.refresh()
				b:SetScript("OnClick", function()
					BUNDLES.effects.set(key)
					if key ~= "off" then show(key == "max" and "big" or "rank") end
					setup.refresh()
				end)
			end
			for i, b in ipairs(fontCards) do
				local key = fontKeys[i]
				local f = core().fonts[key]
				local name = f and f.name:gsub(" %(.*%)", "") or key
				setCard(b, { title = name, sample = "GODLIKE!", sampleFont = f and f.path,
					sampleSize = FONT_SAMPLE_SIZE[key] or 22, sampleColor = { 0.34, 0.89, 1 } }, p.fx.font == key)
				b.sample:SetPoint("TOP", 0, -18)
				b:SetScript("OnClick", function()
					p.fx.font = key
					show("big")
					setup.refresh()
				end)
			end
		end
	end,
}

STEPS[5] = {
	title = "Who sees your kills?",
	subtitle = "Party members, guildmates and friends with the addon light up when you go on a spree, and you see theirs.",
	primary = "Next",
	hint = "Only players running Spicy Kill Streaks see anything. Just me shares nothing.",
	build = function(page)
		local options = BUNDLES.who.options
		local cards = cardRow(page, #options, 0, 140, 210)
		-- Instances: allies' kills on screen in dungeons and raids too (not with Just me)
		local label = pageText(page, "|cffa89c90Allies' kills and deaths on screen in instances (they always show in chat)|r", 156,
			"GameFontNormalSmall")
		local instances = cardRow(page, 2, 176, 56, 220)
		local INSTANCES = { { key = "dungeonfeed", title = "Dungeons" }, { key = "raidfeed", title = "Raids" } }
		return function()
			local picked = BUNDLES.who.get()
			local sync = P().sync
			local shown = picked ~= "me"
			label:SetShown(shown)
			for i, b in ipairs(instances) do
				local inst = INSTANCES[i]
				b:SetShown(shown)
				setCard(b, { title = inst.title, badge = sync[inst.key] and "|cff5aff7aON|r" or "|cffa89c90OFF|r" }, sync[inst.key])
				b.title:SetPoint("TOP", b, "TOP", 0, -20)
				b:SetScript("OnClick", function() sync[inst.key] = not sync[inst.key] setup.refresh() end)
			end
			for i, b in ipairs(cards) do
				local key, name = options[i][1], options[i][2]
				setCard(b, { title = name, desc = BUNDLES.who.notes[key], badge = key == "guild" and "|cffffd100Recommended|r" or nil },
					picked == key)
				b:SetScript("OnClick", function()
					BUNDLES.who.set(key)
					setup.refresh()
				end)
			end
		end
	end,
}

-- Kudos (Modern only): what it looks like, and on or off. Its other settings are on its page.
STEPS[8] = {
	title = "Kudos",
	subtitle = "React to your friends' kills and deaths with one click, and see their reactions to yours.",
	primary = "Next",
	hint = "Size, position and sounds are on the Kudos page in /sks.",
	build = function(page)
		-- the same animated preview as the Kudos page, playing its moments in turn by itself
		local stage = CreateFrame("Frame", nil, page, "BackdropTemplate")
		stage:SetSize(560, 150)
		stage:SetPoint("TOP", page, "TOP", 0, 0)
		paint(stage, { 0.05, 0.065, 0.06 }, 1)
		local attached = ns.preview and ns.preview.attach(stage)
		local moments = { "offer", "got", "offerDeath" }
		local turn, cycle = 0, 0
		local function play()
			if not attached then return end
			cycle = cycle + 1
			local mine = cycle
			local function nextMoment()
				-- (stop when the step is left, or a newer cycle started)
				if mine ~= cycle or not page.showing or not page:IsShown() or not (setup and setup:IsShown()) then
					page.showing = false
					return
				end
				turn = turn % #moments + 1
				ns.preview.attach(stage) -- (back to this stage, if the settings used theirs since)
				ns.preview.play(moments[turn])
				C_Timer.After(turn == 2 and 7 or 5, nextMoment)
			end
			turn = 0
			page.showing = true
			nextMoment()
		end
		page.playKudos = play
		page.stage = stage
		page:HookScript("OnHide", function() page.showing = false end)
		local cards = cardRow(page, 2, 166, 104, 270)
		local info = {
			{ on = true, title = "On", desc = "Cards for friends' kills and deaths, and their kudos for yours", badge = "|cffffd100Recommended|r" },
			{ on = false, title = "Off", desc = "No cards, and no kudos shown" },
		}
		return function()
			-- (the sample plays when the step shows, not again on each click below)
			if page.playKudos and (not page.showing or ns.preview.box ~= page.stage) then page.playKudos() end
			local k = P().kudos
			local isOn = k.give and true or false
			for i, b in ipairs(cards) do
				local c = info[i]
				setCard(b, { title = c.title, desc = c.desc, badge = c.badge }, isOn == c.on)
				b:SetScript("OnClick", function()
					k.give, k.receive = c.on, c.on
					setup.refresh()
				end)
			end
		end
	end,
}

STEPS[6] = {
	title = "You're ready!",
	subtitle = "Go get some kills.",
	primary = "Done",
	hint = "Made by Spicy Bubbletea (Horde, WoW Forever PvP). Ideas or bugs? Send me a message in game.",
	build = function(page)
		local cards = cardRow(page, 3, 0, 150, 260)
		-- Modern: the callouts and extras are all on; a way to change them
		local note = pageText(page, "", 168, "GameFontHighlight")
		note:SetTextColor(0.85, 0.80, 0.75)
		local function goTo(id)
			finish(false)
			ui.open(id)
		end
		local links = {
			makeButton(page, "Callouts", function() goTo("announcer") end, "secondary", 150, 30),
			makeButton(page, "Kudos", function() goTo("kudos") end, "secondary", 150, 30),
			makeButton(page, "KOS list", function() goTo("kos") end, "secondary", 150, 30),
			makeButton(page, "At War", function() goTo("war") end, "secondary", 150, 30),
		}
		for i, b in ipairs(links) do b:SetPoint("TOP", page, "TOP", (i - 2.5) * 162, -200) end
		return function()
			local modern = ui.mode() ~= "classic"
			note:SetText(modern and "Every callout and extra is on: Kudos, the KOS list, At War, Request help and more. Change any of them here or in /sks."
				or "")
			for _, b in ipairs(links) do b:SetShown(modern) end
			local info = ui.mode() == "classic" and {
				{ title = "Settings", desc = "All of the announcer's settings, on one page", sample = "/sks", sampleColor = COLORS.gold },
				{ title = "Need quiet?", desc = "Sounds off for 30 minutes", sample = "/sks snooze", sampleColor = COLORS.gold },
				{ title = "Want more?", desc = "Switch to Full any time in /sks for Kudos, the KOS list and more",
					sample = "Full", sampleColor = COLORS.accent },
			} or {
				{ title = "Settings", desc = "Everything, with a live preview", sample = "/sks", sampleColor = COLORS.gold },
				{ title = "Need quiet?", desc = "Sounds off for 30 minutes", sample = "/sks snooze", sampleColor = COLORS.gold },
				{ title = "Minimap chilli", desc = "Right-click it for snooze, test and more", sample = "Chilli", sampleColor = COLORS.accent },
			}
			for i, b in ipairs(cards) do
				setCard(b, info[i], false)
				b:EnableMouse(false)
			end
		end
	end,
}

-- The theme: Classic WoW (the default) or Modern ("spicy"), each with a Kudos card drawn in its look
-- The two looks, as cards: a sample name, three lines and a friend's kill drawn in that look. A click
-- switches at once (ui.applyTheme builds what's open again); then `after`, if given.
local LOOK_INFO = {
	{ key = "classic", sample = "CLASSIC WOW", sampleColor = { 1, 0.82, 0 }, font = STANDARD_TEXT_FONT,
		bullets = { "Settings in WoW's Options > AddOns", "/sks and the minimap button open them there",
			"Kudos and help cards in WoW's tooltip style" } },
	{ key = "spicy", sample = "MODERN", sampleColor = COLORS.accent, bangers = true,
		bullets = { "Our own settings window, with a live preview", "/sks and the minimap button open it",
			"Bold, colourful cards for Kudos and help" } },
}
local function fillLookCards(cards, after)
	for i, b in ipairs(cards) do
		local v = LOOK_INFO[i]
		local function pick()
			ui.setTheme(v.key)
			if after then after() end
		end
		setCard(b, { title = "", desc = "", sample = v.sample, sampleColor = v.sampleColor, keepFont = true,
			sampleSize = v.key == "spicy" and 40 or 30, sampleFont = v.bangers and fontInfo("bangers") or v.font },
			ui.theme() == v.key)
		bulletLines(b, v.bullets)
		-- a friend's kill, as it would pop up
		if not b.kudos and ns.kudos and ns.kudos.drawCard then
			local row = ns.kudos.drawCard(b, 62, "kill", 220, v.key)
			ns.kudos.setOfferText(row, "Bob", "Rampage", false, "ROGUE")
			ns.kudos.addChips(row, pick)
			row:SetPoint("TOP", b, "TOP", 0, -156)
			row.close:SetScript("OnClick", pick)
			row:EnableMouse(false)
			row.bar:SetWidth((row.barMax or 214) * 0.6)
			row.bar:Show()
			b.kudos = row
		end
		b:SetScript("OnClick", pick)
	end
end

-- The look: Classic WoW (WoW's own) and the Modern theme's styles, side by side as one choice, a card
-- each drawn in its own colours: its name in its heading font, a line about it and a callout as it
-- shows it. A click switches at once (ui.setTheme / ui.setStyle build the setup again in it, on this step)
ST.LOOKS = { "classic" }
for _, key in ipairs(ST.ORDER) do ST.LOOKS[#ST.LOOKS + 1] = key end
ST.CLASSIC_LOOK = {
	label = "Classic WoW", blurb = "WoW's own look: settings in Options > AddOns, and Kudos cards like WoW's tooltips.",
	head = STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF", headScale = 0.95,
	colors = { panel = { 0.03, 0.03, 0.07 }, accent = CLASSIC_GOLD, gold = CLASSIC_GOLD, muted = { 0.75, 0.75, 0.75 } },
}
function ST.lookPicked(key)
	if key == "classic" then return ui.theme() == "classic" end
	return ui.theme() == "spicy" and ui.style() == key
end
function ST.pickLook(key)
	if key == "classic" then ui.setTheme("classic") return end
	if ui.theme() ~= "spicy" then ui.setTheme("spicy") end
	ui.setStyle(key)
end
STEPS[9] = {
	title = "Pick a look",
	subtitle = "WoW's own look, or one of our Modern styles, which dress your callouts to match.",
	primary = "Next",
	hint = "You can switch any time: Theme, on the Home page.",
	build = function(page)
		local perRow, gap, h = 4, 12, 140
		local w = math.floor((PAGE_W - gap * (perRow - 1)) / perRow)
		local cards = {}
		ST.ink.off = true -- (each card in its own colours, whatever the setup is drawn in)
		for i, key in ipairs(ST.LOOKS) do
			local st = key == "classic" and ST.CLASSIC_LOOK or ST.STYLES[key]
			local c = st.colors
			local b = CreateFrame("Button", nil, page, "BackdropTemplate")
			b:SetSize(w, h)
			-- (four on the first row, the rest centred under them)
			local row, col = math.floor((i - 1) / perRow), (i - 1) % perRow
			local inRow = math.min(perRow, #ST.LOOKS - row * perRow)
			local x0 = (PAGE_W - (inRow * w + (inRow - 1) * gap)) / 2
			b:SetPoint("TOPLEFT", page, "TOPLEFT", x0 + col * (w + gap), -row * (h + gap))
			b:SetBackdrop({ bgFile = WHITE, edgeFile = WHITE, edgeSize = 2 })
			b:SetBackdropColor(c.panel[1], c.panel[2], c.panel[3], st.veil and 0.55 or 1)
			local top = b:CreateTexture(nil, "ARTWORK")
			top:SetPoint("TOPLEFT", 2, -2)
			top:SetPoint("TOPRIGHT", -2, -2)
			top:SetHeight(key == "classic" and 1 or 4)
			top:SetColorTexture(c.accent[1], c.accent[2], c.accent[3], 1)
			b.name = b:CreateFontString(nil, "OVERLAY")
			local head = st.head:find("\\", 1, true) and st.head or (ST.FONTS .. st.head .. ".ttf")
			b.name:SetFont(head, math.floor(18 * (st.headScale or 1) + 0.5), (st.light or key == "classic") and "" or "OUTLINE")
			local tc = st.light and c.text or c.gold
			b.name:SetTextColor(tc[1], tc[2], tc[3])
			if key == "classic" then b.name:SetShadowOffset(1, -1) end
			b.name:SetPoint("TOPLEFT", 12, -14)
			b.name:SetWidth(w - 40)
			b.name:SetJustifyH("LEFT")
			b.name:SetWordWrap(false)
			b.name:SetText(st.caps and ST.upper(st.label) or st.label)
			b.blurb = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
			b.blurb:SetPoint("TOPLEFT", b.name, "BOTTOMLEFT", 0, -7)
			b.blurb:SetWidth(w - 24)
			b.blurb:SetJustifyH("LEFT")
			b.blurb:SetTextColor(c.muted[1], c.muted[2], c.muted[3])
			b.blurb:SetText(st.blurb or "")
			-- a callout as it shows (Classic WoW and the Original: Bangers, in the fire colours)
			local co = st.callout
			b.sample = b:CreateFontString(nil, "OVERLAY")
			local sfontPath = co and co.font or fontInfo("bangers") or STANDARD_TEXT_FONT
			pcall(b.sample.SetFont, b.sample, sfontPath, math.floor(18 * (co and co.scale or 1) + 0.5), co and co.flags or "OUTLINE")
			local hc = co and co.head and (co.head.color or (co.head.ramp and co.head.ramp[4])) or { 1, 0.45, 0.12 }
			b.sample:SetTextColor(hc[1], hc[2], hc[3])
			b.sample:SetPoint("BOTTOMLEFT", 12, 10)
			b.sample:SetText((co and co.upper) and "KILLING SPREE!" or "Killing Spree!")
			b.check = b:CreateTexture(nil, "OVERLAY")
			b.check:SetTexture("Interface\\Buttons\\UI-CheckBox-Check")
			b.check:SetSize(22, 22)
			b.check:SetVertexColor(c.accent[1], c.accent[2], c.accent[3])
			b.check:SetPoint("TOPRIGHT", -6, -8)
			local hl = b:CreateTexture(nil, "HIGHLIGHT")
			hl:SetAllPoints()
			hl:SetColorTexture(1, 1, 1, 0.06)
			b:SetScript("OnClick", function()
				ST.pickLook(key)
				if setup and setup.refresh then setup.refresh() end
			end)
			b.key = key
			cards[i] = b
		end
		ST.ink.off = false
		page.lookCards = cards -- (for the smoke test)
		return function()
			for _, b in ipairs(cards) do
				local on = ST.lookPicked(b.key)
				local c = b.key == "classic" and ST.CLASSIC_LOOK.colors or ST.STYLES[b.key].colors
				local e = on and c.accent or (b.key == "classic" and CLASSIC_EDGE)
					or { c.panel[1] + 0.12, c.panel[2] + 0.11, c.panel[3] + 0.12 }
				b:SetBackdropBorderColor(e[1], e[2], e[3], 1)
				b.check:SetShown(on)
			end
		end
	end,
}

-- The steps for each mode (numbers in STEPS)
local FLOWS = {
	modern = { 1, 9, 2, 3, 5, 8, 6 },  -- mode, look, voice, flair, who sees my kills, kudos, ready
	classic = { 1, 9, 2, 3, 6 },    -- mode, look, voice, flair, ready
}
local function flow() return FLOWS[ui.mode()] end

finish = function(skipped)
	setup:Hide()
	core().finishSetup(skipped)
end

local function buildSetup()
	setup = CreateFrame("Frame", "SpicyKillStreaksSetup", UIParent, "BackdropTemplate")
	setup:SetSize(SETUP_W, SETUP_H)
	setup:SetPoint("CENTER")
	setup:SetFrameStrata("HIGH")
	setup:SetToplevel(true)
	setup:SetClampedToScreen(true)
	setup:SetMovable(true)
	setup:EnableMouse(true)
	setup:RegisterForDrag("LeftButton")
	setup:SetScript("OnDragStart", setup.StartMoving)
	setup:SetScript("OnDragStop", setup.StopMovingOrSizing)
	paint(setup, COLORS.bg, 0.98)
	tinsert(UISpecialFrames, "SpicyKillStreaksSetup")

	-- Banner
	popupBanner(setup, { height = BANNER_H, chilli = 104, x = 150, titleSize = 58,
		title = "SPICY |cffe8552aKILL STREAKS|r", classicTitle = "Spicy Kill Streaks",
		tagline = "Announcer voices for your killing blows in WoW Forever", close = function() finish(true) end })

	-- Step line, title and subtitle
	setup.stepLine = setup:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
	setup.stepLine:SetPoint("TOP", setup, "TOP", 0, -(BANNER_H + 16))
	setup.stepLine:SetTextColor(unpack(skin.classic and NATIVE_MUTED or COLORS.muted))
	setup.title = setup:CreateFontString(nil, "OVERLAY")
	font(setup.title, 30)
	if skin.classic then setup.title:SetTextColor(CLASSIC_GOLD[1], CLASSIC_GOLD[2], CLASSIC_GOLD[3]) setup.title:SetShadowOffset(1, -1) end
	setup.title:SetPoint("TOP", setup.stepLine, "BOTTOM", 0, -8)
	setup.subtitle = setup:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	setup.subtitle:SetPoint("TOP", setup.title, "BOTTOM", 0, -8)
	setup.subtitle:SetWidth(SETUP_W - 120)
	if not skin.classic then setup.subtitle:SetTextColor(0.80, 0.76, 0.72) end

	-- Footer: the big button, its hint, Back and Skip
	local function goNext()
		if setupStep >= #flow() then finish(false) else ui.setupStep(setupStep + 1) end
	end
	local primary
	if skin.classic then
		primary = nativeButton(setup, "", goNext, 240, 24)
		primary:SetPoint("BOTTOM", 0, 52)
	else
		primary = CreateFrame("Button", nil, setup, "BackdropTemplate")
		primary:SetSize(340, 46)
		primary:SetPoint("BOTTOM", 0, 44)
		primary:SetBackdrop({ bgFile = WHITE, edgeFile = WHITE, edgeSize = 1 })
		primary:SetBackdropColor(0.76, 0.27, 0.12, 1)
		primary:SetBackdropBorderColor(COLORS.accent[1], COLORS.accent[2], COLORS.accent[3], 1)
		-- (the Original: flat, as its primary buttons; another style: its accent)
		if SKIN.button ~= "original" then
			primary:SetBackdrop({ bgFile = WHITE, edgeFile = WHITE, edgeSize = SKIN.edge or 1 })
			primary:SetBackdropColor(COLORS.accent[1], COLORS.accent[2], COLORS.accent[3], 1)
			local e = SKIN.button == "forged" and COLORS.gold or (SKIN.button == "arcade" and { 1, 0.72, 0.40 } or (SKIN.button == "veil" and { 0.54, 0.39, 0.13 } or COLORS.border))
			primary:SetBackdropBorderColor(e[1], e[2], e[3], 1)
			if SKIN.button == "arcade" or SKIN.button == "veil" then
				local fill = primary:CreateTexture(nil, "BACKGROUND", nil, 1)
				fill:SetPoint("TOPLEFT", 1, -1)
				fill:SetPoint("BOTTOMRIGHT", -1, 1)
				if SKIN.button == "veil" then fade(fill, "VERTICAL", { 0.79, 0.60, 0.23, 1 }, { 1, 0.84, 0.48, 1 })
				else fade(fill, "HORIZONTAL", { COLORS.hot[1], COLORS.hot[2], COLORS.hot[3], 1 }, { COLORS.accent[1], COLORS.accent[2], COLORS.accent[3], 1 }) end
			end
			primary.styledText = SKIN.button
		end
		local phl = primary:CreateTexture(nil, "HIGHLIGHT")
		phl:SetAllPoints()
		fade(phl, "VERTICAL", { 1, 1, 1, 0.02 }, { 1, 1, 1, 0.16 })
		primary.text = primary:CreateFontString(nil, "OVERLAY")
		font(primary.text, 18, "", primary.styledText and sfont("labelFont") or nil)
		if primary.styledText == "terminal" then primary.text:SetTextColor(COLORS.bg[1], COLORS.bg[2], COLORS.bg[3]) end
		if primary.styledText == "veil" then primary.text:SetTextColor(0.11, 0.08, 0.02) primary.text:SetShadowOffset(0, 0) end
		if primary.styledText == "arcade" then ST.outlined(primary.text, 18) end
		primary.text:SetPoint("CENTER")
		primary:SetScript("OnClick", goNext)
	end
	setup.primary = primary
	setup.hint = setup:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	setup.hint:SetPoint("TOP", primary, "BOTTOM", 0, -10)
	setup.hint:SetWidth(SETUP_W - 120)
	setup.hint:SetTextColor(unpack(skin.classic and NATIVE_MUTED or COLORS.muted))

	local function textButton(text, onClick)
		if skin.classic then return nativeButton(setup, text, onClick, 120, 22) end
		local b = CreateFrame("Button", nil, setup)
		b:SetSize(120, 30)
		b.text = b:CreateFontString(nil, "OVERLAY", "GameFontNormal")
		b.text:SetPoint("CENTER")
		b.text:SetText(text)
		b:SetScript("OnClick", onClick)
		b:SetScript("OnEnter", function() b.text:SetTextColor(1, 1, 1) end)
		b:SetScript("OnLeave", function() b.text:SetTextColor(COLORS.gold[1], COLORS.gold[2], COLORS.gold[3]) end)
		return b
	end
	setup.back = textButton("<  Back", function() ui.setupStep(math.max(1, setupStep - 1)) end)
	setup.back:SetPoint("RIGHT", primary, "LEFT", -24, 0)
	setup.skip = textButton("Skip setup", function() finish(true) end)
	setup.skip:SetPoint("BOTTOMRIGHT", skin.classic and -20 or -16, skin.classic and 20 or 14)

	setup.pages = {}
	setup.refresh = function()
		local page = setup.pages[flow()[setupStep]]
		if page and page.refresh then inLook(setup.look == "classic", page.refresh) end
	end
end

function ui.setupStep(n)
	n = math.max(1, math.min(n, #flow()))
	setupStep = n
	local id = flow()[n]
	for _, page in pairs(setup.pages) do page:Hide() end
	local page = setup.pages[id]
	if not page then
		page = CreateFrame("Frame", nil, setup)
		page:SetPoint("TOPLEFT", setup, "TOPLEFT", 30, -PAGE_TOP)
		page:SetSize(PAGE_W, SETUP_H - PAGE_TOP - 120)
		local ok, refresh = inLook(setup.look == "classic", pcall, STEPS[id].build, page)
		if not ok then pageText(page, "|cffff5555Could not build this step:|r " .. tostring(refresh), 20) end
		page.refresh = ok and refresh or nil
		setup.pages[id] = page
	end
	page:Show()
	if page.refresh then inLook(setup.look == "classic", page.refresh) end
	local step = STEPS[id]
	setup.stepLine:SetText(("S T E P   %d   O F   %d"):format(n, #flow()))
	setup.title:SetText(step.title)
	setup.subtitle:SetText(step.subtitle or "")
	setup.primary.text:SetText(setup.primary.styledText and SKIN.caps and ST.upper(step.primary .. (n < #flow() and "   >" or ""))
		or (step.primary .. (n < #flow() and "   >" or "")))
	setup.hint:SetText(step.hint or "")
	setup.back:SetShown(n > 1)
end

-- Built in the theme's look (Classic WoW or Modern); built again when the theme has changed since
local function newSetup()
	local look = ui.lookKey()
	inLook(look == "classic", buildSetup)
	setup.look = look
end

-- Picking a look on the theme step: the setup is built again in it, on the same step and spot
function ui.reskinSetup()
	if not setup or setup.look == ui.lookKey() then return end
	local old, step = setup, setupStep
	local point = { pcall(old.GetPoint, old) }
	old:Hide()
	newSetup()
	if point[1] and point[2] then
		setup:ClearAllPoints()
		setup:SetPoint(point[2], UIParent, point[4] or point[2], point[5] or 0, point[6] or 0)
	end
	setup:Show()
	ui.setupStep(step)
end

function ui.openSetup(atSharing)
	if setup and setup.look ~= ui.lookKey() then setup:Hide() setup = nil end
	if not setup then newSetup() end
	-- (one place at a time: the window, or WoW's Options when the page is showing there)
	if win then win:Hide() end
	if ui.inSettingsPanel() and SettingsPanel then pcall(HideUIPanel, SettingsPanel) end
	setup:Show()
	ui.setupStep(atSharing and SHARING_STEP or 1)
end

-- ---------------------------------------------------------------------------------------------
-- What's new: "New in 2.7", the latest. Once after updating from before 2.7.0 (SpicyKillStreaks.lua),
-- and any time from /sks new. Two screens: the new look (Classic WoW or Modern), then Assists.
-- (2.0's own What's new window is gone: the patch notes page has every version.)
-- ---------------------------------------------------------------------------------------------
-- The Assists popup (once, after updating to 2.7.0 or later from an older version): what an assist
-- is, a live preview, a pick of stinger set and where it plays. Assists stay off unless turned on here
-- (or on the Callouts page).
ui.ASSIST_SETS = { -- the sets shown here, with their callout colour and a line each
	{ key = "stars", color = { 1, 0.85, 0.35 }, desc = "Bright and sparkly" },
	{ key = "synth", color = { 0.55, 0.8, 1 }, desc = "Punchy power chords" },
	{ key = "inferno", color = { 1, 0.45, 0.2 }, desc = "Explosion and growl" },
	{ key = "blaster", color = { 0.75, 0.5, 1 }, desc = "Laser shot, big boom" },
	{ key = "none", color = { 0.62, 0.58, 0.55 }, desc = "Just the callout" },
}
ui.NEWS_SCALE = 0.78 -- What's new, smaller than the setup window
local function buildAssistsNews()
	local H = 654
	local f = CreateFrame("Frame", "SpicyKillStreaksAssistsNews", UIParent, "BackdropTemplate")
	ui.assistsNews = f
	f:SetSize(SETUP_W, H)
	f:SetScale(ui.NEWS_SCALE) -- (laid out at the setup's size, shown smaller)
	f:SetPoint("CENTER")
	f:SetFrameStrata("HIGH")
	f:SetToplevel(true)
	f:SetClampedToScreen(true)
	f:SetMovable(true)
	f:EnableMouse(true)
	f:RegisterForDrag("LeftButton")
	f:SetScript("OnDragStart", f.StartMoving)
	f:SetScript("OnDragStop", f.StopMovingOrSizing)
	paint(f, COLORS.bg, 0.98)
	tinsert(UISpecialFrames, "SpicyKillStreaksAssistsNews")
	-- the banner, as in What's new
	local bannerH = 64
	local bannerTitle, bannerLine = popupBanner(f, { height = bannerH, chilli = 44, x = 26, titleSize = 26, smallTagline = true,
		title = "NEW IN |cff8ccdff2.8|r", classicTitle = "New in 2.8",
		tagline = "", close = function() f:Hide() end })
	local BANNERS = {
		v3 = { "NEW IN |cff8ccdff3.0|r", "New in 3.0", "Spicy Kill Streaks 3.0: a heat meter, team combos, guild bounties and new looks." },
		emotes = { "NEW IN |cff8ccdff2.11|r", "New in 2.11", "Emote buttons: spit, laugh or cry at whoever you just killed, in one click." },
		radar = { "NEW IN |cff8ccdff2.8|r", "New in 2.8", "The Enemy radar: a quiet heads-up when a flagged enemy player is near." },
		older = { "NEW IN |cff8ccdff2.7|r", "New in 2.7", "A new look that fits in with WoW, and assists: your share of the kill." },
	}

	-- Five screens: 3.0, Emote buttons (2.11), the Enemy radar (2.8), then from 2.7 the new look and Assists (Next)
	local ep, rp, lp, ap = CreateFrame("Frame", nil, f), CreateFrame("Frame", nil, f), CreateFrame("Frame", nil, f), CreateFrame("Frame", nil, f)
	local vp = CreateFrame("Frame", nil, f)
	vp:SetAllPoints()
	f.v3Page = vp
	ep:SetAllPoints()
	f.emotesPage = ep
	rp:SetAllPoints()
	lp:SetAllPoints()
	ap:SetAllPoints()
	f.radarPage, f.lookPage, f.assistPage = rp, lp, ap
	function f.showPage(n)
		f.page = (n == 2 or n == 1 or n == "emotes" or n == "v3") and n or "radar"
		vp:SetShown(f.page == "v3")
		ep:SetShown(f.page == "emotes")
		rp:SetShown(f.page == "radar")
		lp:SetShown(f.page == 1)
		ap:SetShown(f.page == 2)
		local b = BANNERS[(f.page == "radar" or f.page == "emotes" or f.page == "v3") and f.page or "older"]
		bannerTitle:SetText(skin.classic and b[2] or b[1])
		bannerLine:SetText(b[3])
		if f.page == 2 then f.idle() end
		if f.radarPreview then f.radarPreview.running(f.page == "radar") end
	end

	-- 3.0: the heat gauge running on a stage, then a card for each new feature; a click opens its page.
	-- After it: Emote buttons, the radar or 2.7's screens, when the player updated from before them.
	local v3Title = vp:CreateFontString(nil, "OVERLAY")
	font(v3Title, 22)
	if skin.classic then v3Title:SetTextColor(CLASSIC_GOLD[1], CLASSIC_GOLD[2], CLASSIC_GOLD[3]) v3Title:SetShadowOffset(1, -1) end
	v3Title:SetPoint("TOP", f, "TOP", 0, -(bannerH + 22))
	v3Title:SetText("Spicy Kill Streaks 3.0")
	local v3Intro = vp:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	v3Intro:SetPoint("TOP", v3Title, "BOTTOM", 0, -8)
	v3Intro:SetWidth(SETUP_W - 140)
	v3Intro:SetText("The biggest update yet. Click a card to open its page; each one is marked NEW in the menu until you do.")
	local vstage = CreateFrame("Frame", nil, vp, "BackdropTemplate")
	vstage:SetSize(600, 104)
	vstage:SetPoint("TOP", f, "TOP", 0, -(bannerH + 86))
	paint(vstage, { 0.05, 0.065, 0.06 }, 1)
	f.v3Stage = vstage
	if ns.heat and ns.heat.buildDemo then
		local ok, g = pcall(ns.heat.buildDemo, vstage, skin.classic and "classic" or "spicy")
		if ok then f.v3Heat = g if g and g.SetScale then g:SetScale(1.4) end end
	end
	local styleCount = #ST.ORDER - 1
	ui.V3_FEATURES = {
		{ id = "heat", icon = "heat", title = "Heat meter", where = "Kill Streaks > Heat",
			desc = "A chilli gauge that fills with every kill and cools when you stop. Five quick kills and you're ON FIRE! "
				.. "Friends see your heat on your tooltip." },
		{ id = "friends", icon = "friends", title = "Team combos", where = "Social > Sharing",
			desc = "Your party's kills a few seconds apart chain into one TEAM COMBO on everyone's screen, "
				.. "with the MVP when it breaks." },
		{ id = "bounty", icon = "bounty", title = "Guild bounties", where = "PvP > Bounties",
			desc = "Put a price on an enemy's head. The killing blow gets a WANTED poster stamped CLAIMED, "
				.. "and the bounty board keeps who's paid." },
		{ id = "home", icon = "home", title = "New looks", where = "Home > Theme",
			desc = styleCount .. " new styles for the Modern theme, from a hot sauce label to see-through Veil, "
				.. "and kill callouts that match. Pick one under Theme on Home." },
	}
	local fcw, fch, fgap = 404, 112, 14
	local featureCards = {}
	for i, v in ipairs(ui.V3_FEATURES) do
		local b = makeCard(vp)
		b:SetSize(fcw, fch)
		local col, line = (i - 1) % 2, math.floor((i - 1) / 2)
		b:SetPoint("TOPLEFT", f, "TOPLEFT", (SETUP_W - (fcw * 2 + fgap)) / 2 + col * (fcw + fgap), -(bannerH + 206 + line * (fch + fgap)))
		b.tile = b:CreateTexture(nil, "ARTWORK")
		b.tile:SetSize(40, 40)
		b.tile:SetPoint("TOPLEFT", 14, -14)
		local tint = NAV_TINT[v.id] or COLORS.accent
		b.tile:SetColorTexture(tint[1], tint[2], tint[3], 0.18)
		b.icon = b:CreateTexture(nil, "OVERLAY")
		b.icon:SetSize(24, 24)
		b.icon:SetPoint("CENTER", b.tile, "CENTER")
		b.icon:SetTexture(core().MEDIA .. "Icons\\" .. v.icon)
		b.icon:SetVertexColor(tint[1], tint[2], tint[3])
		b.feature = v
		b:SetScript("OnClick", function()
			f:Hide()
			if v.id == "home" then ui.open("home") else ui.openPreferred(v.id) end
		end)
		featureCards[i] = b
	end
	f.v3Cards = featureCards
	local function v3Done()
		if f.chainEmotes then f.showPage("emotes") elseif f.chainRadar then f.showPage("radar")
		elseif f.chain then f.showPage(1) else f:Hide() end
	end
	f.v3Next = makeButton(vp, "Got it", v3Done, "primary", skin.classic and 200 or 260, 42)
	f.v3Next:SetPoint("BOTTOM", 0, skin.classic and 44 or 34)
	local toEmotes = makeButton(vp, "2.11: Emote buttons  >", function() f.showPage("emotes") end, "ghost", 200, 28)
	toEmotes:SetPoint("BOTTOMRIGHT", -24, 18)
	f.emotesLink = toEmotes

	-- Emote buttons: what they do, the card as it will look, and the emotes on it (up to eight).
	-- (On for everyone: this screen picks the emotes, or turns them off.)
	local emoteTitle = ep:CreateFontString(nil, "OVERLAY")
	font(emoteTitle, 22)
	if skin.classic then emoteTitle:SetTextColor(CLASSIC_GOLD[1], CLASSIC_GOLD[2], CLASSIC_GOLD[3]) emoteTitle:SetShadowOffset(1, -1) end
	emoteTitle:SetPoint("TOP", f, "TOP", 0, -(bannerH + 24))
	emoteTitle:SetText("Emote buttons")
	local emoteIntro = ep:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	emoteIntro:SetPoint("TOP", emoteTitle, "BOTTOM", 0, -10)
	emoteIntro:SetWidth(SETUP_W - 140)
	emoteIntro:SetText("After you kill a player, a card by your Kudos: click an emote and you target them and do it. "
		.. "In combat it waits until the fight ends.")
	local estage = CreateFrame("Frame", nil, ep, "BackdropTemplate")
	estage:SetSize(600, 170)
	estage:SetPoint("TOP", f, "TOP", 0, -(bannerH + 96))
	paint(estage, { 0.05, 0.065, 0.06 }, 1)
	f.emoteStage = estage
	local drawEmotes = ns.emotebar and ns.emotebar.drawPreview(estage, skin.classic and "classic" or "spicy")
	local eb0 = P().emotebar or {}
	local epick = {}
	for i = 1, (ns.emotebar and ns.emotebar.SLOTS or 8) do
		local t = eb0.emotes and eb0.emotes[i]
		if t and t ~= "none" and core().emotes[t] then epick[#epick + 1] = t end
	end
	f.emotePick = epick
	local SLOTS = ns.emotebar and ns.emotebar.SLOTS or 8
	local emoteHead = ep:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	emoteHead:SetPoint("TOP", estage, "BOTTOM", 0, -16)
	emoteHead:SetText("PICK UP TO " .. SLOTS .. "  " .. (skin.classic and "|cff9d9d9d" or "|cff9a8f86") .. "(click to add or take off)|r")
	local emoteOrder = sortedKeys(core().emotes, "none")
	table.remove(emoteOrder, 1)
	local PER, ecw, ech, egap = 8, 96, 26, 8
	local etotal = ecw * PER + egap * (PER - 1)
	local chips = {}
	for i, token in ipairs(emoteOrder) do
		local b = makeCard(ep)
		b:SetSize(ecw, ech)
		local col, line = (i - 1) % PER, math.floor((i - 1) / PER)
		b:SetPoint("TOPLEFT", f, "TOPLEFT", (SETUP_W - etotal) / 2 + col * (ecw + egap), -(bannerH + 312 + line * (ech + egap)))
		b.title:SetFontObject(skin.classic and "GameFontNormal" or "GameFontHighlight")
		local path, _, flags = b.title:GetFont()
		if path then b.title:SetFont(path, 13, flags or "") end
		b.token = token
		b:SetScript("OnClick", function()
			for j, t in ipairs(epick) do
				if t == token then table.remove(epick, j) f.refresh() return end
			end
			if #epick < SLOTS then epick[#epick + 1] = token end
			f.refresh()
		end)
		chips[i] = b
	end
	f.emoteChips = chips
	local function emotesDone()
		if f.chainRadar then f.showPage("radar") elseif f.chain then f.showPage(1) else f:Hide() end
	end
	f.emotesSave = makeButton(ep, "Save emote buttons", function()
		local e = P().emotebar
		e.enabled = #epick > 0
		e.emotes = {}
		for i = 1, SLOTS do e.emotes[i] = epick[i] or "none" end
		if ns.emotebar then ns.emotebar.refresh() end
		core().chat(#epick > 0 and "Emote buttons are on. Change them any time: |cffffd100/sks|r > Extras."
			or "Emote buttons are off. Turn them on any time: |cffffd100/sks|r > Extras.")
		emotesDone()
	end, "primary", skin.classic and 200 or 260, 42)
	f.emotesSave:SetPoint("BOTTOM", 0, skin.classic and 44 or 34)
	local emotesNo = makeButton(ep, "Turn them off", function()
		P().emotebar.enabled = false
		if ns.emotebar then ns.emotebar.refresh() end
		core().chat("Emote buttons are off. Turn them on any time: |cffffd100/sks|r > Extras.")
		emotesDone()
	end, "ghost", 130, 32)
	emotesNo:SetPoint("LEFT", f.emotesSave, "RIGHT", 18, 0)
	local toRadar = makeButton(ep, "2.8: Enemy radar  >", function() f.showPage("radar") end, "ghost", 190, 28)
	toRadar:SetPoint("BOTTOMRIGHT", -24, 18)
	f.radarLink = toRadar

	-- The Enemy radar: what it does, a live preview, a sound and two switches; on or off.
	-- (Players from before 2.8 have it off until they turn it on here, or on its page.)
	local radarTitle = rp:CreateFontString(nil, "OVERLAY")
	font(radarTitle, 22)
	if skin.classic then radarTitle:SetTextColor(CLASSIC_GOLD[1], CLASSIC_GOLD[2], CLASSIC_GOLD[3]) radarTitle:SetShadowOffset(1, -1) end
	radarTitle:SetPoint("TOP", f, "TOP", 0, -(bannerH + 24))
	radarTitle:SetText("Enemy radar")
	local radarIntro = rp:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	radarIntro:SetPoint("TOP", radarTitle, "BOTTOM", 0, -10)
	radarIntro:SetWidth(SETUP_W - 140)
	radarIntro:SetText("In the open world, a small card when an enemy player flagged for PvP shows up: on a nameplate, "
		.. "your target or mouseover, or a groupmate's target. KOS and At War players keep their own alerts.")
	local rstage = CreateFrame("Frame", nil, rp, "BackdropTemplate")
	rstage:SetSize(600, 150)
	rstage:SetPoint("TOP", f, "TOP", 0, -(bannerH + 108))
	paint(rstage, { 0.05, 0.065, 0.06 }, 1)
	f.radarStage = rstage
	local rp0 = P().radar or {}
	local radarOn = rawget(rp0, "enabled") == true
	local rpick = { kit = rp0.sound == false and "none" or (rp0.kit or "simmer"), list = rp0.list and true or false,
		flagged = rp0.mineflagged and true or false }
	if not radarOn then rpick.list = true end -- (shown in the preview: easy to leave off)
	f.radarPick = rpick
	local preview = ns.radar and ns.radar.buildPreview(rstage, skin.classic and "classic" or "spicy")
	if preview then
		local live = true
		function preview.running(on) live = on and true or false if not live then preview.pause() else preview.resume() end end
		preview.setList(rpick.list)
	end
	f.radarPreview = preview

	local soundHead = rp:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	soundHead:SetPoint("TOP", rstage, "BOTTOM", 0, -18)
	soundHead:SetText("ALERT SOUND  " .. (skin.classic and "|cff9d9d9d" or "|cff9a8f86") .. "(click one to hear it)|r")
	ui.RADAR_SOUNDS = ui.RADAR_SOUNDS or {
		{ key = "simmer", title = "Simmer", desc = "A warm swell" },
		{ key = "sonar", title = "Sonar", desc = "One low ping" },
		{ key = "ping", title = "Map ping", desc = "WoW's own" },
		{ key = "none", title = "None", desc = "Just the card" },
	}
	local rgap, rcw, rch = 14, 170, 66
	local rtotal = rcw * #ui.RADAR_SOUNDS + rgap * (#ui.RADAR_SOUNDS - 1)
	local soundCards = {}
	for i, v in ipairs(ui.RADAR_SOUNDS) do
		local b = makeCard(rp)
		b:SetSize(rcw, rch)
		b:SetPoint("TOPLEFT", f, "TOPLEFT", (SETUP_W - rtotal) / 2 + (i - 1) * (rcw + rgap), -(bannerH + 300))
		b:SetScript("OnClick", function()
			rpick.kit = v.key
			if preview then preview.play(v.key) end
			f.refresh()
		end)
		soundCards[i] = b
	end
	local rswitch = {
		{ key = "list", title = "Nearby list", desc = "Who's been near in the last minute" },
		{ key = "flagged", title = "Only when I'm flagged", desc = "Quiet while you're not flagged" },
	}
	local switchCards = {}
	for i, w in ipairs(rswitch) do
		local b = makeCard(rp)
		b:SetSize(300, 64)
		b:SetPoint("TOPLEFT", f, "TOPLEFT", (SETUP_W - 614) / 2 + (i - 1) * 314, -(bannerH + 384))
		b:SetScript("OnClick", function()
			rpick[w.key] = not rpick[w.key]
			if w.key == "list" and preview then preview.setList(rpick.list) end
			f.refresh()
		end)
		switchCards[i] = b
	end
	-- after the radar: on to 2.7's screens when the player is updating from before them, else done
	local function radarDone()
		if f.chain then f.showPage(1) else f:Hide() end
	end
	f.radarOn = makeButton(rp, radarOn and "Save radar" or "Turn on radar", function()
		local r = P().radar
		r.enabled, r.alert = true, true
		r.sound = rpick.kit ~= "none"
		if rpick.kit ~= "none" then r.kit = rpick.kit end
		r.list, r.mineflagged = rpick.list, rpick.flagged
		if ns.radar and ns.radar.refreshList then pcall(ns.radar.refreshList) end
		core().chat("The Enemy radar is on. Change it any time: |cffffd100/sks|r > Enemy radar.")
		radarDone()
	end, "primary", skin.classic and 200 or 260, 42)
	f.radarOn:SetPoint("BOTTOM", 0, skin.classic and 44 or 34)
	local radarNo = makeButton(rp, "No thanks", function()
		P().radar.enabled = false
		if ns.radar and ns.radar.refreshList then pcall(ns.radar.refreshList) end
		core().chat("The Enemy radar stays off. Turn it on any time: |cffffd100/sks|r > Enemy radar.")
		radarDone()
	end, "ghost", 120, 32)
	radarNo:SetPoint("LEFT", f.radarOn, "RIGHT", 18, 0)
	f.radarNo = radarNo
	local older = makeButton(rp, "2.7: look and assists  >", function() f.showPage(1) end, "ghost", 190, 28)
	older:SetPoint("BOTTOMRIGHT", -24, 18)
	f.olderBtn = older

	-- 1: the look. Classic WoW is the new default; players from before keep theirs, and can try it here.
	local lookTitle = lp:CreateFontString(nil, "OVERLAY")
	font(lookTitle, 22)
	if skin.classic then lookTitle:SetTextColor(CLASSIC_GOLD[1], CLASSIC_GOLD[2], CLASSIC_GOLD[3]) lookTitle:SetShadowOffset(1, -1) end
	lookTitle:SetPoint("TOP", f, "TOP", 0, -(bannerH + 28))
	lookTitle:SetText("A new look")
	local lookIntro = lp:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	lookIntro:SetPoint("TOP", lookTitle, "BOTTOM", 0, -10)
	lookIntro:SetWidth(SETUP_W - 120)
	lookIntro:SetText("Spicy Kill Streaks can now fit in with WoW's own UI. You're on the look you had: "
		.. "click a card to switch, and it changes straight away. Theme, on the Home page, switches back any time.")
	local lookCards = {}
	for i = 1, 2 do
		local b = makeCard(lp)
		b:SetSize(410, 298)
		b:SetPoint("TOPLEFT", f, "TOPLEFT", (SETUP_W - 834) / 2 + (i - 1) * 424, -(bannerH + 120))
		lookCards[i] = b
	end
	local nextBtn = makeButton(lp, "Next: Assists   >", function() f.showPage(2) end, "primary", skin.classic and 200 or 260, 42)
	nextBtn:SetPoint("BOTTOM", 0, skin.classic and 44 or 34)
	local lookBack = makeButton(lp, "<  Radar", function() f.showPage("radar") end, "ghost", 100, 32)
	lookBack:SetPoint("RIGHT", nextBtn, "LEFT", -18, 0)

	-- 2: Assists
	local intro = ap:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	intro:SetPoint("TOP", f, "TOP", 0, -(bannerH + 20))
	intro:SetWidth(SETUP_W - 120)
	intro:SetJustifyH("CENTER")
	intro:SetText("When an enemy you were fighting dies to a teammate or your pet, you get an |cff8ccdffASSIST!|r "
		.. "and a sound. Each one in a row climbs a level: |cff8ccdffASSIST x2!|r, |cff8ccdffx3!|r and up, with the next sound up.")

	-- the live preview
	local stage = CreateFrame("Frame", nil, ap, "BackdropTemplate")
	stage:SetSize(560, 140)
	stage:SetPoint("TOP", f, "TOP", 0, -(bannerH + 66))
	paint(stage, { 0.05, 0.065, 0.06 }, 1)
	local attached = ns.preview and ns.preview.attach(stage)
	f.stage = stage

	-- what we'll turn on: picked here, saved by the button
	-- (no sound picked to start with: nothing plays until a card is clicked)
	local p0 = P()
	local already = p0.doassist or p0.doassistworld -- (opened again from /sks new: what's set now)
	local pick = already and { set = p0.assistset or "stars", bg = p0.doassist and true or false, world = p0.doassistworld and true or false }
		or { set = "none", bg = true, world = false }
	f.pick = pick

	-- Five assists in a row on the stage, with the picked set's sounds (a newer demo stops an older one)
	local demoRun = 0
	function f.demo()
		demoRun = demoRun + 1
		local mine, set = demoRun, pick.set
		if attached then
			ns.preview.attach(stage)
			ns.preview.setReplay(function() f.demo() end)
		end
		for level = 1, 5 do
			C_Timer.After((level - 1) * (ns.stingers and ns.stingers.LADDER_GAP or 1.1), function()
				if mine ~= demoRun or not f:IsShown() then return end
				if attached then
					ns.preview.attach(stage) -- (back to this stage, if the settings used theirs since)
					local st = S().assistStyle(level) -- (each lands while the last still shows: a harder punch)
					ns.preview.sample({ text = S().assistText(level), kind = "assist", color = { 0.55, 0.8, 1 },
						size = st.size, punch = st.punch,
						small = level == 1 and "Mage died to a teammate" or "Another one, within 30 seconds" })
				end
				if ns.stingers then ns.stingers.play(set, level, true) end
			end)
		end
	end
	f:HookScript("OnHide", function() demoRun = demoRun + 1 end)
	-- before anything is clicked: a still ASSIST! and what to do
	function f.idle()
		if not attached then return end
		ns.preview.attach(stage)
		ns.preview.clear()
		ns.preview.callout("ASSIST!", { kind = "assist", color = { 0.55, 0.8, 1 }, still = true,
			sub = "Click a sound below to hear five in a row" })
	end

	local heading = ap:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	heading:SetPoint("TOP", stage, "BOTTOM", 0, -18)
	heading:SetText("PICK A SOUND  " .. (skin.classic and "|cff9d9d9d" or "|cff9a8f86") .. "(click one to hear it climb)|r")

	-- the sets: four cards across
	local gap, cw, chh = 14, 160, 96
	local total = cw * #ui.ASSIST_SETS + gap * (#ui.ASSIST_SETS - 1)
	local setCards = {}
	for i, v in ipairs(ui.ASSIST_SETS) do
		local b = makeCard(ap)
		b:SetSize(cw, chh)
		b:SetPoint("TOPLEFT", f, "TOPLEFT", (SETUP_W - total) / 2 + (i - 1) * (cw + gap), -(bannerH + 250))
		b:SetScript("OnClick", function()
			pick.set = v.key
			f.refresh()
			f.demo()
		end)
		setCards[i] = b
	end

	-- where: two switch cards
	local where = ap:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	where:SetPoint("TOP", f, "TOP", 0, -(bannerH + 362))
	where:SetText("WHERE")
	local wcw, wch = 300, 76
	local wtotal = wcw * 2 + gap
	local whereInfo = {
		{ key = "bg", title = "Battlegrounds", desc = "Where most assists happen" },
		{ key = "world", title = "World PvP", desc = "Outside instances too" },
	}
	local whereCards = {}
	for i, w in ipairs(whereInfo) do
		local b = makeCard(ap)
		b:SetSize(wcw, wch)
		b:SetPoint("TOPLEFT", f, "TOPLEFT", (SETUP_W - wtotal) / 2 + (i - 1) * (wcw + gap), -(bannerH + 386))
		b:SetScript("OnClick", function()
			pick[w.key] = not pick[w.key]
			f.refresh()
		end)
		whereCards[i] = b
	end

	local classic = skin.classic -- (set names in Bangers, or WoW's gold Friz)
	function f.refresh()
		for i, v in ipairs(ui.RADAR_SOUNDS) do
			local b = soundCards[i]
			setCard(b, { title = v.title, desc = v.desc }, rpick.kit == v.key)
			b.title:ClearAllPoints()
			b.title:SetPoint("TOP", b, "TOP", 0, -14)
			b.desc:ClearAllPoints()
			b.desc:SetPoint("TOP", b.title, "BOTTOM", 0, -6)
		end
		for i, w in ipairs(rswitch) do
			local b = switchCards[i]
			setCard(b, { title = w.title, desc = w.desc }, rpick[w.key])
			b.title:ClearAllPoints()
			b.title:SetPoint("TOP", b, "TOP", 0, -14)
			b.desc:ClearAllPoints()
			b.desc:SetPoint("TOP", b.title, "BOTTOM", 0, -6)
		end
		older:SetShown(not f.chain)
		toRadar:SetShown(not f.chainRadar)
		toEmotes:SetShown(not f.chainEmotes)
		local nextLabel = f.chainEmotes and "Next: Emote buttons   >" or (f.chainRadar and "Next: Enemy radar   >")
			or (f.chain and "Next: look and assists   >") or "Got it"
		if f.v3Next.SetLabel then f.v3Next:SetLabel(nextLabel) else f.v3Next:SetText(nextLabel) end
		for _, b in ipairs(featureCards) do
			local v = b.feature
			setCard(b, { title = v.title, desc = v.desc, badge = (skin.classic and "|cff9d9d9d" or "|cff9a8f86") .. v.where .. "|r" }, false)
			b.title:ClearAllPoints()
			b.title:SetPoint("TOPLEFT", b.tile, "TOPRIGHT", 14, -1)
			b.title:SetJustifyH("LEFT")
			b.title:SetWidth(fcw - 90)
			b.desc:ClearAllPoints()
			b.desc:SetPoint("TOPLEFT", b.title, "BOTTOMLEFT", 0, -6)
			b.desc:SetWidth(fcw - 86)
			b.desc:SetJustifyH("LEFT")
			b.badge:ClearAllPoints()
			b.badge:SetPoint("TOPRIGHT", b, "TOPRIGHT", -12, -14)
		end
		for _, b in ipairs(chips) do
			local at
			for j, t in ipairs(epick) do if t == b.token then at = j end end
			setCard(b, { title = core().emotes[b.token], badge = at and tostring(at) or nil }, at ~= nil)
			b.check:Hide()
			b.title:ClearAllPoints()
			b.title:SetPoint("CENTER", b, "CENTER", 0, 0)
			b.badge:ClearAllPoints()
			b.badge:SetPoint("LEFT", b, "LEFT", 6, 0)
		end
		if drawEmotes then f.emoteCard = drawEmotes(epick) end
		fillLookCards(lookCards, function() if f:IsShown() then f.refresh() end end)
		for i, v in ipairs(ui.ASSIST_SETS) do
			local label = ns.stingers and ns.stingers.label(v.key) or v.key
			label = label:sub(1, 1):upper() .. label:sub(2)
			setCard(setCards[i], { sample = classic and label or strupper(label), sampleColor = classic and CLASSIC_GOLD or v.color,
				sampleSize = classic and 20 or 30, sampleFont = not classic and fontInfo("bangers") or nil, title = "", desc = v.desc },
				pick.set == v.key)
			setCards[i].desc:ClearAllPoints()
			setCards[i].desc:SetPoint("TOP", setCards[i].sample, "BOTTOM", 0, -12)
		end
		for i, w in ipairs(whereInfo) do
			local b = whereCards[i]
			setCard(b, { title = w.title, desc = w.desc }, pick[w.key])
			b.title:ClearAllPoints()
			b.title:SetPoint("TOP", b, "TOP", 0, -16)
			b.desc:ClearAllPoints()
			b.desc:SetPoint("TOP", b.title, "BOTTOM", 0, -8)
		end
		f.turnOn:SetEnabled(pick.bg or pick.world)
		f.turnOn:SetAlpha((pick.bg or pick.world) and 1 or 0.5)
	end

	-- Turn on (with the picks), or leave them off
	f.turnOn = makeButton(ap, already and "Save assists" or "Turn on assists", function()
		local p = P()
		p.doassist, p.doassistworld, p.assistset = pick.bg and true or false, pick.world and true or false, pick.set
		f:Hide()
		core().chat("Assists are on (" .. (ns.stingers and ns.stingers.label(pick.set) or "no sound")
			.. "). Change them any time: |cffffd100/sks|r > Callouts > Assists.")
	end, "primary", skin.classic and 200 or 260, 42)
	f.turnOn:SetPoint("BOTTOM", 0, skin.classic and 44 or 34)
	local no = makeButton(ap, "No thanks", function()
		f:Hide()
		core().chat("Assists stay off. Turn them on any time: |cffffd100/sks|r > Callouts > Assists.")
	end, "ghost", 120, 32)
	no:SetPoint("LEFT", f.turnOn, "RIGHT", 18, 0)
	local back = makeButton(ap, "<  Back", function() f.showPage(1) end, "ghost", 100, 32)
	back:SetPoint("RIGHT", f.turnOn, "LEFT", -18, 0)
	return f
end

-- Built in the theme's look, and again if the theme has changed since. Nothing plays on opening.
-- page: "v3" (3.0), "emotes" (2.11), "radar" (2.8), 1 (2.7's look) or 2 (Assists). chain: after the radar, go on to
-- 2.7's screens (opened after an update from before 2.7); chainRadar: after the emotes, go on to the
-- radar (an update from before 2.8)
function ui.openAssistsNews(page, chain, chainRadar, chainEmotes)
	local f = ui.assistsNews
	if f and f.look ~= ui.lookKey() then f:Hide() f = nil end
	if not f then
		local look = ui.lookKey()
		f = inLook(look == "classic", buildAssistsNews)
		f.look = look
		-- (its picks are drawn again later: in its own look too, a light style's popup colours)
		for _, key in ipairs({ "refresh", "showPage" }) do
			local fn = f[key]
			if fn then f[key] = function(...) return inLook(look == "classic", fn, ...) end end
		end
	end
	if chain ~= nil then f.chain = chain and true or false end
	if chainRadar ~= nil then f.chainRadar = chainRadar and true or false end
	if chainEmotes ~= nil then f.chainEmotes = chainEmotes and true or false end
	f.refresh()
	f:Show()
	f.showPage(page or f.page or 1)
	return f
end
-- /sks new and the Home page's What's new: the latest (3.0). After an update, chainEmotes, chainRadar and
-- chain go on to the older screens the player hasn't seen
function ui.openWhatsNew(chain, chainRadar, chainEmotes)
	return ui.openAssistsNews("v3", chain or false, chainRadar or false, chainEmotes or false)
end

-- ---------------------------------------------------------------------------------------------
-- Minimap button
-- ---------------------------------------------------------------------------------------------
local mini, menu

local function placeMini()
	local angle = math.rad(db().global.minimap.angle or 200)
	local radius = (Minimap:GetWidth() / 2) + 10
	mini:ClearAllPoints()
	mini:SetPoint("CENTER", Minimap, "CENTER", math.cos(angle) * radius, math.sin(angle) * radius)
end

local function updateBadge()
	if mini then mini.badge:SetShown(S().snoozedUntil() ~= nil) end
end

local function menuItems()
	local snoozed = S().snoozedUntil()
	local items = {}
	if snoozed then
		items[#items + 1] = { "Wake up now", function() S().snooze("off") end }
	end
	items[#items + 1] = { "Snooze 30 minutes", function() S().snooze(30) end }
	items[#items + 1] = { "Snooze 1 hour", function() S().snooze(60) end }
	items[#items + 1] = { "-" }
	-- Some peace for this session: share and see only so much (until a /reload or logout)
	local scope = S().sessionScope
	local function pick(key, label)
		return { (scope == key and "|cffffd100> " or "") .. label .. (scope == key and "|r" or ""), function()
			S().sessionScope = key
			core().chat(key == nil and "Back to your usual sharing." or
				("Until you log out: " .. label .. ". Pick Back to normal in this menu to undo."))
		end }
	end
	items[#items + 1] = pick("self", "Just me this session")
	items[#items + 1] = pick("party", "Party only this session")
	items[#items + 1] = pick("guild", "Guild only this session")
	if scope then items[#items + 1] = pick(nil, "Back to normal") end
	items[#items + 1] = { "-" }
	items[#items + 1] = { "Open settings", function() ui.openPreferred() end }
	items[#items + 1] = { "Test a kill", function() core().runTest("kill") end }
	items[#items + 1] = { "Debug log", function() core().debugLog.setEnabled(not core().isDebugOn()) end }
	items[#items + 1] = { "-" }
	items[#items + 1] = { "Hide minimap button", function()
		db().global.minimap.hide = true
		ui.updateMinimap()
		core().chat("Minimap button hidden. /sks minimap brings it back.")
	end }
	return items, snoozed
end

local function showMenu()
	if not menu then
		menu = CreateFrame("Frame", "SpicyKillStreaksMinimapMenu", UIParent, "BackdropTemplate")
		menu:SetFrameStrata("DIALOG")
		paint(menu, { 0.06, 0.05, 0.04 })
		menu.title = menu:CreateFontString(nil, "OVERLAY", "GameFontNormal")
		menu.title:SetPoint("TOPLEFT", 10, -8)
		menu.title:SetText(core().TITLE)
		menu.status = menu:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
		menu.status:SetPoint("TOPLEFT", menu.title, "BOTTOMLEFT", 0, -2)
		menu.rows = {}
		tinsert(UISpecialFrames, "SpicyKillStreaksMinimapMenu")
		-- Close when the mouse has been away from it (and the button) for a moment
		menu:SetScript("OnUpdate", function(self, elapsed)
			if self:IsMouseOver() or mini:IsMouseOver() then self.away = 0 return end
			self.away = (self.away or 0) + elapsed
			if self.away > 1.5 then self:Hide() end
		end)
	end
	local items, snoozed = menuItems()
	local scopes = { self = "Just me", party = "Party only", guild = "Guild only" }
	menu.status:SetText((snoozed and ("Snoozed until " .. date("%H:%M", snoozed)) or "Sounds on")
		.. (S().sessionScope and ("  -  " .. scopes[S().sessionScope] .. " this session") or ""))
	for _, row in ipairs(menu.rows) do row:Hide() end
	local y = -40
	for i, item in ipairs(items) do
		local row = menu.rows[i]
		if not row then
			row = CreateFrame("Button", nil, menu)
			row:SetSize(180, 22)
			row.text = row:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
			row.text:SetPoint("LEFT", 10, 0)
			local hl = row:CreateTexture(nil, "HIGHLIGHT")
			hl:SetAllPoints()
			hl:SetColorTexture(1, 1, 1, 0.08)
			row.line = row:CreateTexture(nil, "ARTWORK")
			row.line:SetColorTexture(COLORS.border[1], COLORS.border[2], COLORS.border[3], 1)
			row.line:SetPoint("LEFT", 6, 0)
			row.line:SetPoint("RIGHT", -6, 0)
			row.line:SetHeight(1)
			menu.rows[i] = row
		end
		row:ClearAllPoints()
		row:SetPoint("TOPLEFT", 4, y)
		if item[1] == "-" then
			row:SetHeight(8)
			row.text:SetText("")
			row.line:Show()
			row:EnableMouse(false)
			y = y - 8
		else
			row:SetHeight(22)
			row.text:SetText(item[1])
			row.line:Hide()
			row:EnableMouse(true)
			row:SetScript("OnClick", function()
				menu:Hide()
				item[2]()
				updateBadge()
			end)
			y = y - 22
		end
		row:Show()
	end
	menu:SetSize(190, -y + 8)
	menu:ClearAllPoints()
	menu:SetPoint("TOPRIGHT", mini, "BOTTOMLEFT", 0, 0)
	menu.away = 0
	menu:Show()
end

local function buildMinimap()
	mini = CreateFrame("Button", "SpicyKillStreaksMinimapButton", Minimap)
	mini:SetSize(31, 31)
	mini:SetFrameStrata("MEDIUM")
	mini:SetFrameLevel(8)
	mini:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	mini:RegisterForDrag("LeftButton")
	mini:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
	local bg = mini:CreateTexture(nil, "BACKGROUND")
	bg:SetTexture("Interface\\Minimap\\UI-Minimap-Background")
	bg:SetSize(20, 20)
	bg:SetPoint("CENTER")
	local icon = mini:CreateTexture(nil, "ARTWORK")
	icon:SetTexture(core().MEDIA .. "Chilli")
	icon:SetSize(20, 20)
	icon:SetPoint("CENTER")
	local border = mini:CreateTexture(nil, "OVERLAY")
	border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
	border:SetSize(53, 53)
	border:SetPoint("TOPLEFT")
	mini.badge = mini:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
	mini.badge:SetPoint("TOPRIGHT", 4, 2)
	mini.badge:SetText("|cff8fb3ffzZ|r")

	mini:SetScript("OnClick", function(_, which)
		if which == "RightButton" then
			if menu and menu:IsShown() then menu:Hide() else showMenu() end
		elseif IsShiftKeyDown() then
			S().snooze(S().snoozedUntil() and "off" or 30)
			updateBadge()
		elseif win and win:IsShown() then
			win:Hide()
		elseif ui.inSettingsPanel() and SettingsPanel then
			pcall(HideUIPanel, SettingsPanel)
		else
			ui.openPreferred()
		end
	end)
	mini:SetScript("OnDragStart", function(self)
		self:SetScript("OnUpdate", function()
			local mx, my = Minimap:GetCenter()
			local px, py = GetCursorPosition()
			local scale = Minimap:GetEffectiveScale()
			db().global.minimap.angle = math.deg((math.atan2 or atan2)(py / scale - my, px / scale - mx))
			placeMini()
		end)
	end)
	mini:SetScript("OnDragStop", function(self) self:SetScript("OnUpdate", nil) end)
	mini:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_LEFT")
		GameTooltip:AddLine(core().TITLE)
		local t = S().snoozedUntil()
		if t then GameTooltip:AddLine("Sounds snoozed until " .. date("%H:%M", t), 0.56, 0.7, 1) end
		GameTooltip:AddLine("Left-click: settings", 1, 1, 1)
		GameTooltip:AddLine("Right-click: menu", 1, 1, 1)
		GameTooltip:AddLine("Shift-click: snooze 30 min / wake up", 1, 1, 1)
		GameTooltip:AddLine("Drag: move", 0.6, 0.6, 0.6)
		GameTooltip:Show()
	end)
	mini:SetScript("OnLeave", function() GameTooltip:Hide() end)
	placeMini()
	updateBadge()
	-- Keep the zZ badge right when a snooze runs out
	local function tick()
		updateBadge()
		C_Timer.After(10, tick)
	end
	C_Timer.After(10, tick)
end

-- ---------------------------------------------------------------------------------------------
-- Match summary: at the end of a battleground or arena, a wide card: the result, score and time
-- in the header; killing blows, best kill streak, honor and deaths as tiles; the scoreboard (from
-- the game) and the match's moments (counted by the addon) in two columns; buttons to share it
-- (nothing is posted unless one is clicked)
-- ---------------------------------------------------------------------------------------------
local summary

local SUMMARY_W = 640
local SUMMARY_PAD = 18
local SUMMARY_ROWS = 8
local SUMMARY_ROW_H = 26

-- A stat tile: a coloured strip on top, a big number, a small label, and a line under it
local function statBox(parent, label, accent, width)
	local box = CreateFrame("Frame", nil, parent, "BackdropTemplate")
	paint(box, COLORS.field, 1)
	box:SetSize(width, 90)
	local strip = box:CreateTexture(nil, "ARTWORK")
	local inset = skin.classic and 4 or 1
	strip:SetPoint("TOPLEFT", inset, -inset)
	strip:SetPoint("TOPRIGHT", -inset, -inset)
	strip:SetHeight(skin.classic and 2 or 3)
	strip:SetColorTexture(accent[1], accent[2], accent[3], 1)
	box.value = text(box, 34, { 1, 1, 1 })
	headFont(box.value, 34, fontInfo("bangers"), { 1, 1, 1 })
	box.value:SetPoint("TOP", 0, -12)
	box.value:SetJustifyH("CENTER")
	box.label = text(box, 11, COLORS.muted)
	box.label:SetPoint("TOP", 0, -54)
	box.label:SetJustifyH("CENTER")
	box.label:SetText(label)
	box.extra = text(box, 10, COLORS.on)
	box.extra:SetPoint("TOP", 0, -70)
	box.extra:SetJustifyH("CENTER")
	return box
end

-- A column: a heading with its icon and a note on the right, a line, then rows of label and value
local function summaryColumn(parent, title, icon, tint, note)
	local col = CreateFrame("Frame", nil, parent)
	col:SetSize((SUMMARY_W - SUMMARY_PAD * 2 - 24) / 2, 40 + SUMMARY_ROWS * SUMMARY_ROW_H)
	local ic = col:CreateTexture(nil, "ARTWORK")
	ic:SetTexture(core().MEDIA .. "Icons\\" .. icon)
	ic:SetVertexColor(tint[1], tint[2], tint[3])
	ic:SetSize(14, 14)
	ic:SetPoint("TOPLEFT", 0, -2)
	local head = text(col, 14, COLORS.gold)
	head:SetPoint("LEFT", ic, "RIGHT", 7, 0)
	head:SetText(title)
	if note then
		local n = text(col, 10, COLORS.muted)
		n:SetPoint("TOPRIGHT", 0, -4)
		n:SetJustifyH("RIGHT")
		n:SetText(note)
	end
	local line = col:CreateTexture(nil, "ARTWORK")
	line:SetPoint("TOPLEFT", 0, -24)
	line:SetPoint("TOPRIGHT", 0, -24)
	line:SetHeight(1)
	if skin.classic then line:SetColorTexture(CLASSIC_GOLD[1], CLASSIC_GOLD[2], CLASSIC_GOLD[3], 0.3)
	else line:SetColorTexture(0.23, 0.19, 0.16, 1) end
	col.rows = {}
	for i = 1, SUMMARY_ROWS do
		local y = -24 - (i - 1) * SUMMARY_ROW_H
		local row = {}
		row.label = text(col, 12, COLORS.text)
		row.label:SetPoint("TOPLEFT", 0, y - 7)
		row.value = text(col, 12, { 1, 1, 1 })
		row.value:SetPoint("TOPRIGHT", 0, y - 7)
		row.value:SetJustifyH("RIGHT")
		row.line = col:CreateTexture(nil, "ARTWORK")
		row.line:SetPoint("TOPLEFT", 0, y - SUMMARY_ROW_H)
		row.line:SetPoint("TOPRIGHT", 0, y - SUMMARY_ROW_H)
		row.line:SetHeight(1)
		if skin.classic then row.line:SetColorTexture(1, 1, 1, 0.08) else row.line:SetColorTexture(0.165, 0.133, 0.114, 1) end
		col.rows[i] = row
	end
	col.empty = text(col, 12, COLORS.muted)
	col.empty:SetPoint("TOPLEFT", 0, -31)
	-- Fill with { label, value[, color] }: a value may be hidden (secret), shown but never read
	function col:Fill(list)
		local n = 0
		for _, item in ipairs(list) do
			local row = self.rows[n + 1]
			if not row then break end
			local c = item[3] or { 1, 1, 1 }
			row.value:SetTextColor(c[1], c[2], c[3])
			local value = item[2]
			-- big numbers as the scoreboard writes them ("14K"), if the game's own helper takes the
			-- value (it may be hidden); else as they are
			if item.short then
				local fn = AbbreviateNumbers or AbbreviateLargeNumbers
				local ok, short = false, nil
				if fn then ok, short = pcall(fn, value) end
				if ok and short ~= nil then value = short end
			end
			if pcall(row.value.SetText, row.value, value) then
				n = n + 1
				row.label:SetText(item[1])
			end
		end
		for i, row in ipairs(self.rows) do
			local on = i <= n
			row.label:SetShown(on)
			row.value:SetShown(on)
			row.line:SetShown(on and i < n)
		end
		self.empty:SetShown(n == 0)
		return n
	end
	return col
end

-- 754 -> "12:34"; an hour or more -> "1:02:34"
local function clockText(secs)
	secs = math.floor(secs or 0)
	local h, m, s = math.floor(secs / 3600), math.floor(secs % 3600 / 60), secs % 60
	if h > 0 then return string.format("%d:%02d:%02d", h, m, s) end
	return string.format("%d:%02d", m, s)
end
ui.clockText = clockText

local function buildSummary()
	local f = CreateFrame("Frame", "SpicyKillStreaksMatchSummary", UIParent, "BackdropTemplate")
	f:SetSize(SUMMARY_W, 400)
	f:SetPoint("TOP", UIParent, "TOP", 0, -120)
	f:SetFrameStrata("DIALOG")
	f:SetClampedToScreen(true)
	f:SetMovable(true)
	f:EnableMouse(true)
	f:RegisterForDrag("LeftButton")
	f:SetScript("OnDragStart", f.StartMoving)
	f:SetScript("OnDragStop", f.StopMovingOrSizing)
	paint(f, COLORS.bg, 0.97)
	-- Header: the setup's gradient, the chilli, the map in Bangers, the result; score and time on the right
	local band = f:CreateTexture(nil, "BORDER")
	band:SetPoint("TOPLEFT", 1, -1)
	band:SetPoint("TOPRIGHT", -1, -1)
	band:SetHeight(58)
	local line = f:CreateTexture(nil, "ARTWORK")
	line:SetHeight(1)
	if skin.classic then -- (no band on WoW's dialog: a faint gold line under the header)
		band:Hide()
		line:SetPoint("TOPLEFT", 16, -62)
		line:SetPoint("TOPRIGHT", -16, -62)
		line:SetColorTexture(CLASSIC_GOLD[1], CLASSIC_GOLD[2], CLASSIC_GOLD[3], 0.3)
	else
		gradient(band, 0.20, 0.07, 0.05, 0.13, 0.06, 0.16)
		line:SetPoint("TOPLEFT", band, "BOTTOMLEFT")
		line:SetPoint("TOPRIGHT", band, "BOTTOMRIGHT")
		line:SetColorTexture(COLORS.accent[1], COLORS.accent[2], COLORS.accent[3], 0.6)
	end
	local chilli = f:CreateTexture(nil, "ARTWORK")
	chilli:SetTexture(core().MEDIA .. "Chilli")
	chilli:SetSize(30, 30)
	chilli:SetPoint("TOPLEFT", SUMMARY_PAD - 4, -14)
	f.title = text(f, 22, COLORS.gold)
	headFont(f.title, skin.classic and 27 or 22, fontInfo("bangers"))
	f.title:SetPoint("TOPLEFT", SUMMARY_PAD + 32, skin.classic and -14 or -9)
	f.title:SetPoint("RIGHT", f, "RIGHT", -190, 0)
	f.title:SetWordWrap(false)
	-- the result: a filled badge (VICTORY green, DEFEAT red), or a plain "Match summary"
	f.badge = CreateFrame("Frame", nil, f)
	f.badge:SetPoint("TOPLEFT", SUMMARY_PAD + 32, -35)
	f.badge.bg = f.badge:CreateTexture(nil, "ARTWORK")
	f.badge.bg:SetAllPoints()
	f.badge.text = text(f.badge, 13, { 0.05, 0.04, 0.035 })
	if skin.classic then font(f.badge.text, 12, "") f.badge.text:SetShadowOffset(1, -1) else font(f.badge.text, 13, nil, fontInfo("bangers")) end
	f.badge.text:SetPoint("CENTER", 0, 0)
	f.sub = text(f, 11, COLORS.muted)
	f.sub:SetPoint("TOPLEFT", SUMMARY_PAD + 32, -37)
	local close = makeClose(f, function() f:Hide() end)
	close:SetPoint("TOPRIGHT", skin.classic and -10 or -8, -15)
	local function meta(label)
		local m = CreateFrame("Frame", nil, f)
		m:SetSize(70, 44)
		m.value = text(m, 22, { 1, 1, 1 })
		headFont(m.value, skin.classic and 27 or 22, fontInfo("bangers"), { 1, 1, 1 })
		m.value:SetPoint("TOP", 0, -2)
		m.value:SetJustifyH("CENTER")
		m.label = text(m, 10, COLORS.muted)
		m.label:SetPoint("TOP", 0, -28)
		m.label:SetJustifyH("CENTER")
		m.label:SetText(label)
		return m
	end
	f.time = meta("Time")
	f.time:SetPoint("TOPRIGHT", -40, -8)
	f.score = meta("Score")
	f.score:SetPoint("TOPRIGHT", f.time, "TOPLEFT", -12, 0)
	-- Tiles
	local tileW = (SUMMARY_W - SUMMARY_PAD * 2 - 30) / 4
	f.kills = statBox(f, "Killing blows", COLORS.accent, tileW)
	f.best = statBox(f, "Best kill streak", COLORS.gold, tileW)
	f.honor = statBox(f, "Honor", { 0.37, 0.71, 1 }, tileW)
	f.deaths = statBox(f, "Deaths", { 1, 0.29, 0.29 }, tileW)
	for i, box in ipairs({ f.kills, f.best, f.honor, f.deaths }) do
		box:SetPoint("TOPLEFT", SUMMARY_PAD + (i - 1) * (tileW + 10), -76)
	end
	-- where the killing blows came from, on hover
	f.kills:EnableMouse(true)
	f.kills:SetScript("OnEnter", function(self)
		if not self.tip then return end
		GameTooltip:SetOwner(self, "ANCHOR_TOP")
		GameTooltip:AddLine("Killing blows")
		GameTooltip:AddLine(self.tip, 1, 1, 1, true)
		GameTooltip:Show()
	end)
	f.kills:SetScript("OnLeave", function() GameTooltip:Hide() end)
	-- Columns
	f.board = summaryColumn(f, "Scoreboard", "board", COLORS.gold, "from the game")
	f.board:SetPoint("TOPLEFT", SUMMARY_PAD, -186)
	f.board.empty:SetText("Not on the scoreboard.")
	f.moments = summaryColumn(f, "Moments", "announcer", COLORS.accent)
	f.moments:SetPoint("TOPRIGHT", -SUMMARY_PAD, -186)
	f.moments.empty:SetText("A quiet one.")
	-- Footer: a divider, the status on the left, the share buttons on the right
	f.divider = f:CreateTexture(nil, "ARTWORK")
	f.divider:SetHeight(1)
	if skin.classic then f.divider:SetColorTexture(CLASSIC_GOLD[1], CLASSIC_GOLD[2], CLASSIC_GOLD[3], 0.3)
	else f.divider:SetColorTexture(COLORS.border[1], COLORS.border[2], COLORS.border[3], 1) end
	f.status = text(f, 11, COLORS.on)
	local function share(channel)
		if not f.match or not channel then return end
		local shared, hidden = S().matchLine(f.match)
		-- Posted in the click itself: WoW Forever only lets an addon post to chat from a click.
		-- A hidden scoreboard number may not be allowed in chat: then without it.
		if pcall(SendChatMessage, shared, channel) then
			f.status:SetText("Shared!")
		elseif hidden and pcall(SendChatMessage, S().matchLine(f.match, true), channel) then
			f.status:SetText("Shared (without the killing blows).")
		else
			f.status:SetText("Could not post to chat.")
		end
	end
	f.shareGroup = makeButton(f, "Share to battleground", function() share(f.groupChannel) end, "primary", nil, 28)
	f.shareGuild = makeButton(f, "Share to guild", function() share("GUILD") end, "secondary", nil, 28)
	f.shareParty = makeButton(f, "Share to party", function() share("PARTY") end, "secondary", nil, 28)
	tinsert(UISpecialFrames, "SpicyKillStreaksMatchSummary") -- Escape closes it
	return f
end

-- Place the divider and buttons under the columns, and fit the card's height to them
local function layoutSummary(f, rows)
	local footerY = 186 + 24 + math.max(1, rows) * SUMMARY_ROW_H + 18
	f.divider:ClearAllPoints()
	local edge = f.look == "classic" and 16 or 1
	f.divider:SetPoint("TOPLEFT", edge, -footerY)
	f.divider:SetPoint("TOPRIGHT", -edge, -footerY)
	-- buttons packed from the right
	local x = -SUMMARY_PAD
	for _, b in ipairs({ f.shareGroup, f.shareGuild, f.shareParty }) do
		b:ClearAllPoints()
		if b:IsShown() then
			b:SetPoint("TOPRIGHT", x, -(footerY + 12))
			x = x - b:GetWidth() - 8
		end
	end
	f.status:ClearAllPoints()
	f.status:SetPoint("TOPLEFT", SUMMARY_PAD, -(footerY + 20))
	f:SetHeight(footerY + 12 + 28 + (f.look == "classic" and 20 or 14))
end

-- "TRIPLE KILL!" -> "Triple kill"
local function multiName(t)
	t = tostring(t or ""):gsub("[!]", ""):gsub("%s%s+", " ")
	if t:find("^H O L Y") then return "Holy Shit" end
	return t:sub(1, 1):upper() .. t:sub(2):lower()
end

function ui.matchSummary(match)
	-- (built in the theme's look, and again if the theme has changed since)
	if summary and summary.look ~= ui.lookKey() then summary:Hide() summary = nil end
	if not summary then
		local look = ui.lookKey()
		summary = inLook(look == "classic", buildSummary)
		summary.look = look
	end
	local f = summary
	f.match = match
	f.title:SetText(match.zone)
	-- Result badge, or a plain subtitle
	local result = match.result
	f.badge:SetShown(result == "win" or result == "loss")
	f.sub:SetShown(not f.badge:IsShown())
	if f.badge:IsShown() then
		local c = result == "win" and COLORS.on or { 1, 0.29, 0.29 }
		if f.look == "classic" then -- (no fill: green or red text, as WoW writes it)
			c = result == "win" and { 0.1, 1, 0.1 } or { 1, 0.13, 0.13 }
			f.badge.bg:SetColorTexture(0, 0, 0, 0)
			f.badge.text:SetTextColor(c[1], c[2], c[3])
		else
			f.badge.bg:SetColorTexture(c[1], c[2], c[3], 1)
		end
		f.badge.text:SetText(result == "win" and "VICTORY" or "DEFEAT")
		f.badge:SetSize((f.badge.text:GetStringWidth() or 50) + 14, 18)
	else
		f.sub:SetText(result == "draw" and "Draw" or "Match summary")
	end
	-- Score (ours first) and time
	local s1, s2 = match.score1, match.score2
	f.score:SetShown(s1 ~= nil and s2 ~= nil)
	if s1 and s2 then
		-- (the widgets give Alliance's first, Horde's second; faction 0 is Horde)
		-- Each side's score in its faction's colour (Alliance blue, Horde red)
		local a, h = "|cff4a9eff" .. s1 .. "|r", "|cffff4d4d" .. s2 .. "|r"
		if match.faction == 0 then a, h = h, a
		elseif match.faction ~= 1 then a, h = tostring(s1), tostring(s2) end
		f.score.value:SetText(a .. " - " .. h)
	end
	local secs = S().matchDuration and S().matchDuration(match)
	f.time:SetShown(secs ~= nil)
	if secs then f.time.value:SetText(clockText(secs)) end
	-- Tiles. Killing blows: the scoreboard's when there are some (a hidden value can't be read, but
	-- the game may still let it be shown), otherwise the addon's own count.
	local fromScoreboard = match.scoreKB ~= nil and pcall(f.kills.value.SetText, f.kills.value, match.scoreKB)
	if not fromScoreboard then f.kills.value:SetText(tostring(match.kills)) end
	f.kills.tip = fromScoreboard and "From the scoreboard."
		or "Counted by Spicy Kill Streaks: a best guess, as battlegrounds hide them."
	f.best.value:SetText(tostring(match.best))
	f.best.extra:SetText((match.recordBefore and match.best > match.recordBefore and match.best >= 3) and "New record!" or "")
	local row = match.row or {}
	local honor = match.honor or 0
	if honor > 0 or not (row.honorGained ~= nil and pcall(f.honor.value.SetText, f.honor.value, row.honorGained)) then
		f.honor.value:SetText((honor > 0 and "+" or "") .. honor)
	end
	f.deaths.value:SetText(tostring(match.deaths or 0))
	-- Scoreboard column: honorable kills (ours, readable, when we have them), damage, healing, objectives
	local board = {}
	if match.hk then board[#board + 1] = { "Honorable kills", match.hk }
	elseif row.honorableKills ~= nil then board[#board + 1] = { "Honorable kills", row.honorableKills } end
	if row.damageDone ~= nil then board[#board + 1] = { "Damage done", row.damageDone, short = true } end
	if row.healingDone ~= nil then board[#board + 1] = { "Healing done", row.healingDone, short = true } end
	-- our share of the team's healing (Healer.lua), when the scoreboard let us read it
	local heal = match.heal
	local healTop = ns.healer and heal and ns.healer.isTop(heal)
	for _, stat in ipairs(type(row.stats) == "table" and row.stats or {}) do
		-- (a readable 0 is left off, as the scoreboard leaves it blank)
		local v = type(stat) == "table" and stat.pvpStatValue
		local zero = type(v) == "number" and not (issecretvalue and issecretvalue(v)) and v == 0
		if type(stat) == "table" and type(stat.name) == "string" and v ~= nil and not zero then
			board[#board + 1] = { stat.name, stat.pvpStatValue }
		end
	end
	if (match.caps or 0) > 0 and #board == 0 then board[#board + 1] = { "Flag captures", match.caps } end
	-- Moments column
	local moments = {}
	if match.multiText then moments[#moments + 1] = { "Biggest multikill", multiName(match.multiText), COLORS.gold } end
	local classes = match.classes or {}
	local function who(name, n)
		return S().classColored(name, classes[name]) .. "  |cffa89c8fx" .. n .. "|r"
	end
	local victim, v = S().topOf(match.victims)
	if victim and v >= 2 then moments[#moments + 1] = { "Your favourite target", who(victim, v) } end
	local killer, k = S().topOf(match.killers)
	if killer and k >= 2 then moments[#moments + 1] = { "Your nemesis", who(killer, k) } end
	if heal and ns.healer then
		moments[#moments + 1] = { healTop and "Top healer" or "Your healing", ns.healer.shareText(heal), healTop and COLORS.gold or nil }
	end
	-- the awards (SPECIAL.matchAwards; Top healer has its own line above)
	for _, a in ipairs(match.awards or {}) do
		if a.key ~= "heal" and type(a.label) == "string" then
			moments[#moments + 1] = { a.label, a.scope == "bg" and "Best in the battleground" or "Best on your team", COLORS.gold }
		end
	end
	if (match.saves or 0) > 0 then moments[#moments + 1] = { "Teammates saved", tostring(match.saves), { 0.4, 1, 0.5 } } end
	if (match.lifeline or 0) >= 5 then moments[#moments + 1] = { "Best lifeline", tostring(match.lifeline), { 0.4, 1, 0.5 } } end
	if (match.longestLife or 0) >= 60 then moments[#moments + 1] = { "Longest life", clockText(match.longestLife) } end
	local teams = match.teams or {}
	if match.faction and teams[0] and teams[1] then
		moments[#moments + 1] = { "Teams", teams[match.faction] .. " v " .. teams[1 - match.faction] }
	end
	local rows = math.max(f.board:Fill(board), f.moments:Fill(moments))
	f.status:SetText("")
	-- Battleground chat only while we are still in the match's group; party chat for our own party in it
	f.groupChannel = core().groupChannel()
	f.shareGroup:SetShown(f.groupChannel ~= nil)
	f.shareGroup:SetLabel(f.groupChannel == "INSTANCE_CHAT" and "Share to battleground"
		or (f.groupChannel == "RAID" and "Share to raid" or "Share to party"))
	f.shareGroup:SetWidth(math.max(90, (f.shareGroup.text:GetStringWidth() or 60) + 32))
	local okParty, inParty = pcall(IsInGroup, LE_PARTY_CATEGORY_HOME)
	f.shareParty:SetShown(okParty and inParty == true and f.groupChannel ~= "PARTY")
	f.shareGuild:SetShown(core().inGuild())
	layoutSummary(f, rows)
	f:Show()
end

-- A new theme shows at once: whatever is open is built again in the new look, where it was, and the
-- settings move between our window and WoW's Options > AddOns, on the same page
function ui.applyTheme()
	local look = ui.lookKey()
	local function keepSpot(old, new)
		if not (old and new) or old == new then return end
		local point = { pcall(old.GetPoint, old) }
		if point[1] and point[2] then
			new:ClearAllPoints()
			new:SetPoint(point[2], UIParent, point[4] or point[2], point[5] or 0, point[6] or 0)
		end
	end
	if setup and setup:IsShown() and setup.look ~= look then ui.reskinSetup() end
	local an = ui.assistsNews
	if an and an:IsShown() and an.look ~= look then
		local picked, rpicked, epicked = an.pick, an.radarPick, an.emotePick
		an:Hide()
		local new = ui.openAssistsNews(an.page, an.chain, an.chainRadar, an.chainEmotes)
		for k, v in pairs(picked) do new.pick[k] = v end -- (what was picked stays picked, on the same screen)
		if epicked and new.emotePick then
			wipe(new.emotePick)
			for i, v in ipairs(epicked) do new.emotePick[i] = v end
		end
		for k, v in pairs(rpicked or {}) do new.radarPick[k] = v end
		if new.radarPreview then new.radarPreview.setList(new.radarPick.list) end
		new.refresh()
		new.showPage(an.page)
		keepSpot(an, new)
	end
	if summary and summary:IsShown() and summary.look ~= look and summary.match then
		local old = summary
		ui.matchSummary(old.match)
		keepSpot(old, summary)
	end
	if recap and recap:IsShown() and recap.look ~= look and recap.h then
		local old = recap
		keepSpot(old, ui.warRecap(old.h))
	end
	if ns.radar then pcall(ns.radar.applyTheme) end
	if ns.heat then pcall(ns.heat.applyTheme) end
	-- the settings: Classic WoW opens WoW's Options (out of combat), Spicy our window. Done just after
	-- the click that changed it, so the page that has the switch finishes with it first.
	local page = ui.current
	local inWindow, inOptions = win and win:IsShown(), ui.inSettingsPanel()
	if (look == "classic" and inWindow) or (look ~= "classic" and inOptions) then
		C_Timer.After(0, function()
			if look == "classic" then ui.openPreferred(page) else ui.open(page) end
		end)
	end
end

function ui.updateMinimap()
	if not mini then buildMinimap() end
	mini:SetShown(not db().global.minimap.hide)
	updateBadge()
end

-- Called by SpicyKillStreaks.lua once the saved settings are loaded
function ui.init()
	ui.updateMinimap()
	if ns.kudos and ns.kudos.init then pcall(ns.kudos.init) end
end
