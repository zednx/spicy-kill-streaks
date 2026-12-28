-- Spicy Kill Streaks: the settings window's live preview, animated.
-- The box at the top of a page is a small slice of the game screen: callouts punch in, sparkles
-- burst, the edges flash, Kudos and help cards slide in as they really look, and combat text
-- rises. Hovering a setting plays its moment here (no sound); the sample buttons play it with
-- its sound. The motion copies the real effects (SpicyKillStreaks.lua), scaled down to the box.
local _, ns = ...
local preview = {}
ns.preview = preview

local function core() return ns.core end
local function S() return ns.core.special end
local function P() return ns.core.db().profile end

local WHITE = "Interface\\Buttons\\WHITE8X8"
local STAR = "Interface\\Cooldown\\star4"
local VIGNETTE = "Interface\\FullScreenTextures\\LowHealth"
local CHILLI = "Interface\\AddOns\\SpicyKillStreaks\\Media\\Chilli"
local MOTION = 0.42     -- the box is a slice of the screen: sparkle speeds and spreads scaled down
local TEXT_SCALE = 0.8  -- callouts a little smaller than in game
local CONFETTI = { { 1, 0.25, 0.25 }, { 1, 0.75, 0.2 }, { 0.3, 0.9, 0.4 }, { 0.3, 0.6, 1 }, { 0.85, 0.4, 1 } }
local STYLES = { -- as the game's: size, how big it starts (punch)
	kill = { size = 26, punch = 2.2 }, rank = { size = 36, punch = 3.0 }, multi = { size = 42, punch = 3.2, pulse = true },
	death = { size = 26, punch = 1 }, other = { size = 20, punch = 1.6 },
	assist = { size = 28, punch = 2.0 },
}
local MULTI_COLOR, OTHER_COLOR, DEATH_COLOR = { 1, 0.85, 0.2 }, { 0.55, 0.8, 1 }, { 1, 0.3, 0.3 }

local box, bg, flashTex, sparkLayer, textLayer, cardLayer, callHolder, callText, subText, replayButton
local driver
local running = {}   -- effects: { update(self, t, dt) -> still going, finish(self) }
local sparkPool, floatPool = {}, {}
local cards = {}     -- the cards on the stage, oldest first
local current        -- the demo playing: { run = function, key }

local function clamp01(x) if x < 0 then return 0 elseif x > 1 then return 1 end return x end
local function easeOutBack(x)
	local c1 = 1.70158
	return 1 + (c1 + 1) * (x - 1) ^ 3 + c1 * (x - 1) ^ 2
end

local function start(effect)
	effect.t = 0
	running[#running + 1] = effect
	if driver then driver:Show() end
	return effect
end

-- Runs the effects; also called by the smoke test, which has no frames ticking
function preview.step(dt)
	for i = #running, 1, -1 do
		local e = running[i]
		e.t = e.t + dt
		local ok, alive = pcall(e.update, e, e.t, dt)
		if not ok then preview.lastError = alive end
		if not ok or not alive then
			if e.finish then pcall(e.finish, e) end
			table.remove(running, i)
		end
	end
	if #running == 0 and driver then driver:Hide() end
end

local function fontPath()
	return S().fontPath(P().fx.font) or STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF"
end
local function setFont(fs, size, flags)
	if not pcall(fs.SetFont, fs, fontPath(), size, flags or "THICKOUTLINE") then
		fs:SetFont(STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF", size, flags or "THICKOUTLINE")
	end
end

-- ---------------------------------------------------------------------------------------------
-- The stage
-- ---------------------------------------------------------------------------------------------
local function build(frame)
	box = frame
	preview.box = frame
	pcall(box.SetClipsChildren, box, true)
	-- a dusky field, darker at the top
	bg = box:CreateTexture(nil, "BACKGROUND", nil, 2)
	bg:SetPoint("TOPLEFT", 1, -1)
	bg:SetPoint("BOTTOMRIGHT", -1, 1)
	bg:SetTexture(WHITE)
	bg:SetVertexColor(0.07, 0.09, 0.06)
	if CreateColor then
		pcall(bg.SetGradient, bg, "VERTICAL", CreateColor(0.11, 0.15, 0.09, 1), CreateColor(0.035, 0.045, 0.03, 1))
	end
	-- the screen-edge flash
	flashTex = box:CreateTexture(nil, "BORDER")
	flashTex:SetPoint("TOPLEFT", 1, -1)
	flashTex:SetPoint("BOTTOMRIGHT", -1, 1)
	flashTex:SetTexture(VIGNETTE)
	flashTex:SetBlendMode("ADD")
	pcall(flashTex.SetDesaturated, flashTex, true)
	flashTex:Hide()
	local level = box:GetFrameLevel() or 1
	sparkLayer = CreateFrame("Frame", nil, box)
	sparkLayer:SetAllPoints()
	sparkLayer:SetFrameLevel(level + 2)
	textLayer = CreateFrame("Frame", nil, box)
	textLayer:SetAllPoints()
	textLayer:SetFrameLevel(level + 4)
	cardLayer = CreateFrame("Frame", nil, box)
	cardLayer:SetAllPoints()
	cardLayer:SetFrameLevel(level + 6)
	-- the callout: in a holder that scales for the punch
	callHolder = CreateFrame("Frame", nil, textLayer)
	callHolder:SetSize(1200, 80)
	callHolder:SetPoint("CENTER", box, "CENTER", 0, 12)
	callText = callHolder:CreateFontString(nil, "OVERLAY")
	callText:SetFont(STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF", 28, "THICKOUTLINE") -- (in game a font string can't take text before it has a font)
	callText:SetPoint("CENTER")
	callText:SetShadowOffset(2, -2)
	callText:SetShadowColor(0, 0, 0, 0.9)
	subText = textLayer:CreateFontString(nil, "OVERLAY")
	subText:SetFont(STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF", 13, "OUTLINE")
	subText:SetPoint("TOP", box, "CENTER", 0, -14)
	subText:SetShadowOffset(1, -1)
	subText:SetShadowColor(0, 0, 0, 0.9)
	-- Replay, bottom right
	replayButton = CreateFrame("Button", nil, box)
	replayButton:SetSize(56, 18)
	replayButton:SetPoint("BOTTOMRIGHT", -6, 5)
	replayButton:SetFrameLevel(level + 8)
	local label = replayButton:CreateFontString(nil, "OVERLAY")
	label:SetFont(STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF", 11, "")
	label:SetPoint("RIGHT")
	label:SetTextColor(0.66, 0.6, 0.55)
	label:SetText("Replay")
	replayButton:SetScript("OnEnter", function() label:SetTextColor(1, 1, 1) end)
	replayButton:SetScript("OnLeave", function() label:SetTextColor(0.66, 0.6, 0.55) end)
	replayButton:SetScript("OnClick", function() preview.replay() end)
	driver = CreateFrame("Frame", nil, box)
	driver:Hide()
	driver:SetScript("OnUpdate", function(_, elapsed) preview.step(elapsed or 0) end)
end

-- More than one stage (the settings window's box, the setup's Kudos step): each keeps its own
-- layers and effects; preview.use switches which one plays
local stages = {}
local function saveStage()
	if not box then return end
	stages[box] = { box = box, bg = bg, flashTex = flashTex, sparkLayer = sparkLayer, textLayer = textLayer,
		cardLayer = cardLayer, callHolder = callHolder, callText = callText, subText = subText, replayButton = replayButton,
		driver = driver, running = running, sparkPool = sparkPool, floatPool = floatPool, cards = cards, current = current }
end
local function loadStage(st)
	box, bg, flashTex, sparkLayer, textLayer = st.box, st.bg, st.flashTex, st.sparkLayer, st.textLayer
	cardLayer, callHolder, callText, subText, replayButton = st.cardLayer, st.callHolder, st.callText, st.subText, st.replayButton
	driver, running, sparkPool, floatPool, cards, current = st.driver, st.running, st.sparkPool, st.floatPool, st.cards, st.current
	preview.box = box
end

-- Play on this stage from now on (one already attached)
function preview.use(frame)
	if not frame or frame == box or not stages[frame] then return end
	preview.clear()
	saveStage()
	loadStage(stages[frame])
end

-- Set up a stage in a frame (the settings window's preview box, or another), and play on it. If
-- anything fails, there's no stage (and the window works as before).
function preview.attach(frame)
	if stages[frame] then preview.use(frame) return true end
	if box then
		preview.clear()
		saveStage()
		running, sparkPool, floatPool, cards, current = {}, {}, {}, {}, nil
	end
	local ok, err = pcall(build, frame)
	if not ok then
		box, preview.box, preview.lastError = nil, nil, err
		if driver then driver:Hide() end
		return false
	end
	saveStage()
	return ok
end

-- Everything off the stage
function preview.clear()
	for i = #running, 1, -1 do
		local e = running[i]
		if e.finish then pcall(e.finish, e) end
		running[i] = nil
	end
	if driver then driver:Hide() end
	if not box then return end
	callText:SetText("")
	subText:SetText("")
	callHolder:SetScale(1)
	callHolder:SetAlpha(1)
	flashTex:Hide()
	for _, c in ipairs(cards) do c:Hide() end
	cards = {}
end

-- ---------------------------------------------------------------------------------------------
-- Effects
-- ---------------------------------------------------------------------------------------------
-- The callout. o: { kind, color, sub, subColor, plain, still, size }
function preview.callout(text, o)
	o = o or {}
	local style = STYLES[o.kind or "rank"] or STYLES.rank
	local color = o.color or { 1, 1, 1 }
	-- (the Modern style's look on the callout and its line, as in game: SPECIAL.dressCallout)
	local function undress(h) if h and h.calloutDeco then for _, t in pairs(h.calloutDeco) do t:Hide() end end end
	undress(callHolder)
	undress(textLayer)
	if o.plain then
		-- Plain text: red lines in the standard font, no motion (as in game)
		callText:SetFont(STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF", 20, "OUTLINE")
		callText:SetText(text)
		callText:SetTextColor(1, 0.2, 0.1)
		callHolder:SetScale(1)
		callHolder:SetAlpha(1)
	else
		local size = math.floor((o.size or style.size) * (P().fx.scale or 1) * TEXT_SCALE + 0.5)
		local punch = o.punch or style.punch
		callText:SetText("")
		setFont(callText, size)
		callText:SetText(text)
		callText:SetTextColor(color[1], color[2], color[3])
		if S().dressCallout then
			S().rampAt = (o.kind == "multi" and 7) or (type(o.level) == "number" and o.level) or 1
			color = S().dressCallout(callHolder, callText, text, o.kind or "rank", color, size) or color
		end
		if o.still then
			callHolder:SetScale(1)
			callHolder:SetAlpha(1)
		else
			start({
				update = function(self, t)
					local scale, alpha = 1, 1
					if t < 0.35 then
						local x = t / 0.35
						scale = punch + (1 - punch) * easeOutBack(x)
						alpha = clamp01(x * 3)
					end
					if style.pulse and t < 2.4 then
						local p = (0.5 + 0.5 * math.sin(t * 14)) * 0.6
						callText:SetTextColor(color[1] + (1 - color[1]) * p, color[2] + (1 - color[2]) * p, color[3] + (1 - color[3]) * p)
					end
					callHolder:SetScale(math.max(scale, 0.05))
					callHolder:SetAlpha(alpha)
					if t >= 2.4 then
						callText:SetTextColor(color[1], color[2], color[3])
						return false
					end
					return true
				end,
			})
		end
	end
	setFont(subText, 13, "OUTLINE")
	subText:SetText(o.sub or "")
	local sc = o.subColor or { 1, 0.91, 0.84 }
	subText:SetTextColor(sc[1], sc[2], sc[3])
	if not o.plain and o.sub and o.sub ~= "" and S().dressCallout then S().dressCallout(textLayer, subText, o.sub, "kill", sc, 13) end
end

local function spark()
	local t = table.remove(sparkPool) or sparkLayer:CreateTexture(nil, "ARTWORK")
	t:Hide()
	return t
end
local function dress(tex, shape, color)
	tex:SetTexCoord(0, 1, 0, 1)
	if shape == "chilli" then
		tex:SetTexture(CHILLI)
		tex:SetBlendMode("BLEND")
		tex:SetVertexColor(1, 1, 1, 1)
	elseif shape == "confetti" then
		tex:SetTexture(WHITE)
		tex:SetBlendMode("BLEND")
		local c = CONFETTI[math.random(#CONFETTI)]
		tex:SetVertexColor(c[1], c[2], c[3], 1)
	else
		tex:SetTexture(STAR)
		tex:SetBlendMode("ADD")
		local w = math.random() < 0.5 and 0.7 or 0
		tex:SetVertexColor(color[1] + (1 - color[1]) * w, color[2] + (1 - color[2]) * w, color[3] + (1 - color[3]) * w, 1)
	end
end

-- A sparkle burst from the callout (the player's sparkle style), with a flare for big moments
-- splash: chillies thrown up and falling back (a chilli kudos, as SpicyKillStreaks.lua's sparkleBurst)
function preview.sparkles(color, amount, flare, splash)
	color = S().sparkColor and S().sparkColor(color) or color
	local count = math.min(math.floor((amount or 20) + 0.5), 70)
	if count < 1 then return end
	local style = splash and "chilli" or P().fx.sparklestyle or "mix"
	local sparks = {}
	for i = 1, count do
		local shape = style
		if style == "mix" then
			local roll = math.random(5)
			shape = roll <= 3 and "star" or (roll == 4 and "chilli" or "confetti")
		end
		local tex = spark()
		dress(tex, shape, color)
		local angle = math.random() * 2 * math.pi
		local speed = (90 + math.random() * 260) * MOTION
		local size = (shape == "chilli" and 18 + math.random() * 8) or (shape == "confetti" and 7 + math.random() * 5)
			or (14 + math.random() * 14)
		sparks[i] = {
			tex = tex, shape = shape, x0 = (math.random() - 0.5) * 160 * MOTION, y0 = 12 + (math.random() - 0.5) * 8,
			vx = math.cos(angle) * speed, vy = math.sin(angle) * speed * 0.8 + 140 * MOTION,
			gravity = (shape == "confetti" and -200 or -520) * MOTION, life = 0.8 + math.random() * 0.8,
			size = size * 0.7, rot = math.random() * 6.28, spin = (math.random() - 0.5) * 12, delay = math.random() * 0.12,
		}
		if splash then
			local s, up = sparks[i], math.pi / 2 + (math.random() - 0.5) * 1.9
			local throw = (200 + math.random() * 140) * MOTION
			s.x0, s.y0 = (math.random() - 0.5) * 24 * MOTION, -14
			s.vx, s.vy = math.cos(up) * throw, math.sin(up) * throw
			s.gravity = -600 * MOTION
			s.size = (26 + math.random() * 16) * 0.7
			s.life = 1.1 + math.random() * 0.6
			s.spin = (math.random() - 0.5) * 8
			s.delay = math.random() * 0.25
		end
	end
	local big
	if flare then
		big = spark()
		dress(big, "star", color)
		big:ClearAllPoints()
		big:SetPoint("CENTER", box, "CENTER", 0, 12)
	end
	start({
		update = function(self, t)
			local alive = false
			for _, s in ipairs(sparks) do
				local lt = t - s.delay
				if lt < 0 then
					alive = true
				elseif lt < s.life then
					alive = true
					local x = s.x0 + s.vx * lt
					local y = s.y0 + s.vy * lt + 0.5 * s.gravity * lt * lt
					local w, h = s.size, s.size
					if s.shape == "confetti" then
						x = x + math.sin(lt * 9 + s.rot) * 5
						h = math.max(1, s.size * 0.6 * math.abs(math.sin(lt * 10 + s.rot)))
					elseif s.shape == "star" then
						local tw = 0.75 + 0.25 * math.sin(lt * 25 + s.rot)
						w, h = w * tw, h * tw
					end
					s.tex:ClearAllPoints()
					s.tex:SetPoint("CENTER", box, "CENTER", x, y)
					s.tex:SetSize(w, h)
					s.tex:SetAlpha(1 - (lt / s.life) ^ 2)
					if s.tex.SetRotation then pcall(s.tex.SetRotation, s.tex, s.rot + s.spin * lt) end
					s.tex:Show()
				else
					s.tex:Hide()
				end
			end
			if big then
				if t < 0.45 then
					alive = true
					local x = t / 0.45
					local size = (30 + 150 * x)
					big:SetSize(size, size)
					big:SetAlpha(1 - x)
					big:Show()
				else
					big:Hide()
				end
			end
			return alive
		end,
		finish = function()
			for _, s in ipairs(sparks) do s.tex:Hide() sparkPool[#sparkPool + 1] = s.tex end
			if big then big:Hide() sparkPool[#sparkPool + 1] = big end
		end,
	})
end

-- The edges glow in the colour, then fade
function preview.flash(color)
	if S().quietFlash and S().quietFlash() then return end -- (a style that keeps the world in view)
	flashTex:SetVertexColor(color[1], color[2], color[3])
	flashTex:SetAlpha(0)
	flashTex:Show()
	start({
		update = function(self, t)
			if t >= 0.9 then return false end
			flashTex:SetAlpha((t < 0.08 and t / 0.08 or 1 - (t - 0.08) / 0.82) * 0.9)
			return true
		end,
		finish = function() flashTex:Hide() end,
	})
end

-- A line of combat text on the right that punches in, rises and fades (kudos we get)
function preview.float(text, n)
	local style, color = S().kudosStyle(n or 1)
	local holder = table.remove(floatPool)
	if not holder then
		holder = CreateFrame("Frame", nil, textLayer)
		holder:SetSize(400, 40)
		holder.text = holder:CreateFontString(nil, "OVERLAY")
		holder.text:SetFont(STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF", 18, "THICKOUTLINE")
		holder.text:SetPoint("CENTER")
		holder.text:SetShadowOffset(2, -2)
		holder.text:SetShadowColor(0, 0, 0, 0.9)
	end
	holder.text:SetText("")
	setFont(holder.text, math.floor(style.size * TEXT_SCALE * (P().fx.scale or 1) + 0.5))
	holder.text:SetText(text)
	holder.text:SetTextColor(color[1], color[2], color[3])
	holder:Show()
	start({
		update = function(self, t)
			local life = style.life
			if t >= life then return false end
			local scale, alpha = 1, 1
			if t < 0.35 then
				local x = t / 0.35
				scale = style.punch + (1 - style.punch) * easeOutBack(x)
				alpha = clamp01(x * 3)
			end
			if t > life - 0.7 then alpha = clamp01((life - t) / 0.7) end
			scale = math.max(scale, 0.05)
			holder:SetScale(scale)
			holder:SetAlpha(alpha)
			holder:ClearAllPoints()
			holder:SetPoint("CENTER", box, "RIGHT", -120 / scale, (10 + 30 * t / life) / scale)
			return true
		end,
		finish = function() holder:Hide() floatPool[#floatPool + 1] = holder end,
	})
end

-- Cards stack up from the bottom left, as the Kudos popup grows upwards
local function placeCards()
	local y = 8
	-- (a card taller than the stage, as the Classic WoW look's offer card is, is drawn smaller,
	-- clear of the "Live preview" label)
	local room = math.max(60, (box:GetHeight() or 150) - 30)
	for i = #cards, 1, -1 do
		local c = cards[i]
		local scale = math.min(1, room / (c.height or 32))
		c:SetScale(scale)
		c:ClearAllPoints()
		c:SetPoint("BOTTOMLEFT", box, "BOTTOMLEFT", (10 + (c.dx or 0)) / scale, y / scale)
		y = y + (c.height or 32) * scale + 5
	end
end

-- Slide a card in (from the right, as in game), its timer bar running down over `seconds`
local function slideIn(row, seconds)
	cards[#cards + 1] = row
	if #cards > 2 then table.remove(cards, 1):Hide() end
	row.dx = 24
	row:SetAlpha(0)
	row:Show()
	placeCards()
	if seconds then row.bar:Show() end
	start({
		update = function(self, t)
			local x = math.min(t / 0.18, 1)
			row.dx = 24 * (1 - x) * (1 - x)
			row:SetAlpha(x)
			placeCards()
			if seconds then
				row.bar:SetWidth(math.max(1, (row.barMax or ((row.w or 220) - 6)) * math.max(seconds - t, 0) / seconds))
			end
			return t < (seconds or 0.2)
		end,
	})
end

local function card(height, tone)
	if not (ns.kudos and ns.kudos.drawCard) then return nil end
	local row = ns.kudos.drawCard(cardLayer, height, tone, 220)
	row:SetFrameLevel((cardLayer:GetFrameLevel() or 1) + 1)
	return row
end

-- A friend's kill (or death) with the ten emoji to react with
function preview.offerCard(who, deed, death)
	local row = card(62, death and "death" or "kill")
	if not row then return end
	ns.kudos.setOfferText(row, who, deed, death, "ROGUE")
	ns.kudos.addChips(row, function() end)
	slideIn(row, 8)
	return row
end

-- Kudos we get: one card that counts up ("+n"), and a line of combat text for each.
-- list: { who, emoji text, chilli } (chilli: the chilli's splash in place of the sparkles)
function preview.gotSequence(list, deed)
	local row
	for i, entry in ipairs(list) do
		start({
			update = function(self, t)
				if t < (i - 1) * 0.9 then return true end
				if not row then
					row = card(32, "got")
					if not row then return false end
					slideIn(row)
				end
				ns.kudos.setGotText(row, entry[1], entry[2], deed, "MAGE")
				row.setBadge(row, i)
				if P().doscreen then
					preview.float(entry[1] .. ": " .. entry[2] .. (i > 1 and ("  +" .. i) or ""), i)
					if entry[3] and P().fx.sparkles then
						-- a chilli: chillies splash out
						preview.sparkles({ 1, 0.3, 0.15 }, math.max((P().fx.sparklecount or 30) * math.min(0.45 + 0.05 * i, 0.7), 8), true, true)
					elseif i >= 2 and P().fx.sparkles then
						local _, c = S().kudosStyle(i)
						preview.sparkles(c, (P().fx.sparklecount or 30) * math.min(0.08 * i, 0.6), false)
					end
				end
				return false
			end,
		})
	end
end

-- A friend's call for help, with its two buttons
function preview.aidCard()
	local classic = ns.kudos and ns.kudos.classicLook()
	local row = card(classic and 94 or 80, "aid")
	if not row then return end
	row.label:SetText((classic and ns.kudos.nameIn("Panda", "MONK") or "|cffffffffPanda|r") .. " |cffff5544needs help!|r")
	local sub = row:CreateFontString(nil, "OVERLAY")
	sub:SetFont(STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF", 11, "")
	sub:SetPoint("TOPLEFT", classic and 12 or 34, -27)
	sub:SetPoint("RIGHT", -10, 0)
	sub:SetJustifyH("LEFT")
	sub:SetWordWrap(false)
	sub:SetText(classic and "|cffffffffAshenvale, Splintertree Post|r  |cff9d9d9dkilled by|r |cffc69b6dOrcbro|r |cff9d9d9d(60)|r"
		or "|cffd8cfc6Ashenvale, Splintertree Post|r  |cff9a8f86killed by|r |cffff5555Orcbro (60)|r")
	local kit = ns.ui and ns.ui.kit
	if classic then
		ns.kudos.classicButton(row, "On my way", function() end, 100):SetPoint("BOTTOMLEFT", 12, 24)
		ns.kudos.classicButton(row, "Waypoint", function() end, 90):SetPoint("BOTTOMLEFT", 118, 24)
		row.bar:SetWidth(row.barMax * 0.6)
		row.bar:Show()
	elseif kit then
		local go = kit.makeButton(row, "On my way", function() end, "primary", 100, 24)
		go:SetPoint("BOTTOMLEFT", 12, 10)
		local way = kit.makeButton(row, "Waypoint", function() end, "secondary", 90, 24)
		way:SetPoint("BOTTOMLEFT", 118, 10)
	end
	slideIn(row, 8)
	return row
end

-- ---------------------------------------------------------------------------------------------
-- What to show
-- ---------------------------------------------------------------------------------------------
-- A callout sample from the settings (UI.lua's SAMPLES): the player's font, size, voice pack
-- words and effects. fx: settings to use instead of the player's (an effects bundle being hovered)
function preview.sample(s, fx)
	local p = P()
	local cfg = {
		screen = p.doscreen, fancytext = p.fx.fancytext, sparkles = p.fx.sparkles, flash = p.fx.flash,
		count = p.fx.sparklecount or 30,
	}
	if fx then for k, v in pairs(fx) do cfg[k] = v end end
	if not cfg.screen then
		callText:SetFont(STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF", 13, "")
		callText:SetText("Nothing on screen: sounds only")
		callText:SetTextColor(0.5, 0.5, 0.5)
		return
	end
	if not cfg.fancytext then
		preview.callout(s.text, { plain = true, sub = s.small })
		return
	end
	local special = S()
	local kind = s.multi and "multi" or (s.grey and "other" or (s.kind or "rank"))
	local pack = s.multi and special.multiPack() or p.soundpack
	local packText = special.PACK_TEXT[pack]
	local level = special.LEVEL[s.level] or s.level
	local color = s.color or (s.grey and { 0.7, 0.7, 0.7 }) or (s.multi and MULTI_COLOR)
		or core().rankColors[level] or { 1, 1, 1 }
	local text = s.text
	if packText and not s.grey and not s.kind then
		text = special.rainbow(packText[s.text] or s.text)
		color = { 1, 1, 1 }
	end
	local taunts = not s.grey and not s.kind and special.PACK_TAUNTS[pack]
	local taunt = taunts and taunts[s.text]
	preview.callout(text, { kind = kind, color = color, sub = taunt or s.small, level = level,
		subColor = taunt and { 1, 1, 1 } or nil, size = s.size, punch = s.punch })
	-- sparkles and flash as the game does them
	if cfg.sparkles then
		local factor = (kind == "multi" and 1.4) or ((kind == "other" or kind == "assist") and 0.25) or (0.8 + 0.1 * (level or 1))
		preview.sparkles(color, cfg.count * factor * 0.6, kind == "multi" or kind == "rank")
	end
	if cfg.flash and (kind == "multi" or (kind == "rank" and (level or 1) >= 3)) then preview.flash(color) end
end

local function feed(text, color)
	preview.callout(text, { kind = "other", color = color })
end

-- Named moments (hovered settings and the pages' sample buttons)
local DEMOS = {
	offer = function() preview.offerCard("Bob", "Rampage") end,
	offerDeath = function() preview.offerCard("Panda", "was killed by Orcbro", true) end,
	got = function()
		local e = ns.kudos and ns.kudos.emoji or function(id) return id end
		preview.gotSequence({ { "Bob", e("thumbsup") }, { "Panda", e("laugh") }, { "Alice", e("heart") },
			{ "Grug", e("party") }, { "Mira", e("chilli"), true } }, "Rampage")
	end,
	gotDeath = function()
		local e = ns.kudos and ns.kudos.emoji or function(id) return id end
		preview.gotSequence({ { "Panda", e("pray") }, { "Bob", e("cry") } }, "death")
	end,
	aid = function() preview.aidCard() end,
	challenge = function()
		preview.callout("CHALLENGE COMPLETE!", { kind = "rank", color = { 0.35, 1, 0.48 }, size = 34, sub = "Reach a 3 kill streak  -  2 of 3 today" })
		if P().fx.sparkles then preview.sparkles({ 0.35, 1, 0.48 }, (P().fx.sparklecount or 30) * 0.5, true) end
		local row = card(48, "sent")
		if row then
			row.label:SetText("|cff5aff7aChallenge complete:|r |cffffffffReach a 3 kill streak|r")
			local sub = row:CreateFontString(nil, "OVERLAY")
			sub:SetFont(STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF", 11, "")
			sub:SetPoint("TOPLEFT", 34, -27)
			sub:SetText("|cffa89c90One more today: take down a player 10+ levels above you|r")
			slideIn(row, 8)
		end
	end,
	challengeNote = function()
		preview.callout("Bob finished a challenge: Capture a flag", { kind = "other", color = OTHER_COLOR, size = 15 })
	end,
	partyKill = function() feed("Bob (60) killed Alice (58)! (3 streak)", OTHER_COLOR) end,
	guildDeath = function() preview.callout("Grug (60) was killed by Orcbro.", { kind = "death", color = { 1, 0.4, 0.4 } }) end,
	kosSight = function()
		preview.callout("KOS: Grim (60) nearby!", { kind = "death", color = DEATH_COLOR, sub = "Target, mouseover or nameplate" })
		preview.flash({ 1, 0.2, 0.2 })
	end,
	grudge = function() preview.sample({ text = "GRUDGE SETTLED!", level = 5 }) end,
	nemesis = function() preview.sample({ text = "NEMESIS SLAIN!", level = 6 }) end,
	dnk = function() feed("Pal is on your Do not kill list.", { 0.4, 0.85, 0.45 }) end,
	warSight = function()
		preview.callout("AT WAR: Grim of Bad Company nearby!", { kind = "death", color = DEATH_COLOR, size = 22 })
		preview.flash({ 1, 0.2, 0.2 })
	end,
	warKill = function()
		preview.sample({ text = "HEADSHOT!", level = 1, small = "You killed Grim of Bad Company" })
		preview.float("+10 Scoville (Bad Company)", 2)
	end,
	warTier = function() preview.sample({ text = "HABANERO!", level = 6, small = "Scoville tier 3" }) end,
	warGoal = function() preview.sample({ text = "KILL GOAL REACHED!", level = 6, small = "100 kills on Bad Company" }) end,
}
preview.DEMOS = DEMOS

-- Play a moment: a demo's name, or a callout sample (with fx overrides). Clears the stage first.
function preview.play(what, fx)
	if not box then return end
	current = { what = what, fx = fx }
	local ok, err = pcall(preview.playNow, what, fx)
	if not ok then preview.lastError = err end
end

function preview.playNow(what, fx)
	preview.clear()
	if type(what) == "table" then
		preview.sample(what, fx or what.fx)
	elseif type(what) == "string" and what:find("^fx:") then
		local level = what:sub(4)
		preview.sample(preview.fxSample or { text = "GODLIKE!", level = 6, small = "You killed Paladin! (9 in a row)" },
			preview.FX and preview.FX[level])
	elseif DEMOS[what] then
		DEMOS[what]()
	elseif type(what) == "function" then
		what()
	end
end

-- What Replay plays on this stage (a function: a moment played some other way, such as the Assists popup's climb)
function preview.setReplay(what)
	current = { what = what }
end

function preview.replay()
	if current then preview.play(current.what, current.fx) end
end

-- Set the callout's font again (a font used for the first time can take a moment to load): the
-- font each line already has, so a Modern style's callout font (or Plain's standard font) stays,
-- rather than the font picked under Effects
function preview.refont()
	if not box then return end
	for _, fs in ipairs({ callText, subText }) do
		local text = fs:GetText()
		local path, size, flags = fs:GetFont()
		if text and text ~= "" and size then
			fs:SetText("")
			pcall(fs.SetFont, fs, path or fontPath(), size, flags)
			fs:SetText(text)
		end
	end
end

-- The moment playing (what a hover compares with, so moving within one setting doesn't restart it)
function preview.playing() return current and current.what end
