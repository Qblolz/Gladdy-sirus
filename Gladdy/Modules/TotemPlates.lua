local select, pairs, ipairs, tonumber, string_lower = select, pairs, ipairs, tonumber, string.lower
local format = string.format
local UnitExists, UnitIsUnit, UnitIsEnemy, UnitIsPlayer, UnitGUID, UnitName = UnitExists, UnitIsUnit, UnitIsEnemy, UnitIsPlayer, UnitGUID, UnitName
local C_NamePlate = C_NamePlate
local CreateFrame, GetSpellInfo, GetSpellTexture = CreateFrame, GetSpellInfo, GetSpellTexture
local GetTime, InCombatLockdown = GetTime, InCombatLockdown

local Gladdy = LibStub("Gladdy")
local L = Gladdy.L
local oldTotemData = select(1, Gladdy:GetTotemData()) or {}

-- Wrath 3.3.5 totem spell IDs. Spell data is converted into a locale-aware name
-- lookup table via GetSpellInfo() in BuildTotemTable().
local TOTEM_SPELL_IDS = {
	-- Earth
	8075, -- Strength of Earth Totem
	8071, -- Stoneskin Totem
	5730, -- Stoneclaw Totem
	2484, -- Earthbind Totem
	8143, -- Tremor Totem
	2062, -- Earth Elemental Totem
	-- Fire
	3599, -- Searing Totem
	8190, -- Magma Totem
	2894, -- Fire Elemental Totem
	1535, -- Fire Nova Totem
	8227, -- Flametongue Totem
	8184, -- Fire Resistance Totem
	8181, -- Frost Resistance Totem
	-- Water
	5394, -- Healing Stream Totem
	5675, -- Mana Spring Totem
	16190, -- Mana Tide Totem
	8170, -- Poison Cleansing Totem
	8171, -- Disease Cleansing Totem
	30706, -- Totem of Wrath
	-- Air
	8177, -- Grounding Totem
	8512, -- Windfury Totem
	3738, -- Wrath of Air Totem
	6495, -- Sentry Totem
	10595, -- Nature Resistance Totem
	25908, -- Tranquil Air Totem
}

local TICK_DEFAULTS = {
	[8143] = 3, -- Tremor Totem
	[8170] = 3, -- Poison Cleansing Totem
	[8171] = 3, -- Disease Cleansing Totem
	[5394] = 2, -- Healing Stream Totem
	[5675] = 2, -- Mana Spring Totem
	[16190] = 3, -- Mana Tide Totem
}

local TOTEM_ENGLISH = {
	[8075] = "Strength of Earth Totem",
	[8071] = "Stoneskin Totem",
	[5730] = "Stoneclaw Totem",
	[2484] = "Earthbind Totem",
	[8143] = "Tremor Totem",
	[2062] = "Earth Elemental Totem",
	[3599] = "Searing Totem",
	[8190] = "Magma Totem",
	[2894] = "Fire Elemental Totem",
	[1535] = "Fire Nova Totem",
	[8227] = "Flametongue Totem",
	[8184] = "Fire Resistance Totem",
	[8181] = "Frost Resistance Totem",
	[5394] = "Healing Stream Totem",
	[5675] = "Mana Spring Totem",
	[16190] = "Mana Tide Totem",
	[8170] = "Poison Cleansing Totem",
	[8171] = "Disease Cleansing Totem",
	[30706] = "Totem of Wrath",
	[8177] = "Grounding Totem",
	[8512] = "Windfury Totem",
	[3738] = "Wrath of Air Totem",
	[6495] = "Sentry Totem",
	[10595] = "Nature Resistance Totem",
	[25908] = "Tranquil Air Totem",
}

local TEST_TARGET_SPELL_ID = 8143 -- Tremor Totem
local TEST_DUMMY_NAMES = {
	"Тренировочный манекен",
	"Рейдовый манекен",
	"Training Dummy",
	"Training dummy",
	"Raid Dummy",
	"Raid dummy",
}

local SWIPE_TEXTURE = "Interface\\AddOns\\Gladdy\\Images\\Swipe"
local SWIPE_GRID = 16
local SWIPE_FRAMES = SWIPE_GRID * SWIPE_GRID
local TICK_STATE_TTL = 60

local LEVEL_COUNT = 10
local LEVEL_STEP = 40
local LEVEL_TOP_STRATA = "TOOLTIP"

local NATIVE_PARTS = { "healthBar", "name", "LevelFrame", "castBar", "RaidTargetFrame",
                       "ClassificationFrame", "selectionHighlight" }

-- [localized totem name] = { spellID = n, icon = texture, label = "Grounding Totem" }
local totemByName = {}
local totemBySpellID = {}

local function trimString(name)
	if type(name) ~= "string" then return "" end
	local trimmed = name:gsub("^%s+", "")
	trimmed = trimmed:gsub("%s+$", "")
	return trimmed
end

local function AddTotemAlias(alias, entry)
	if type(alias) ~= "string" or alias == "" then return end
	totemByName[alias] = entry
	local lower = alias:lower()
	if lower ~= alias then
		totemByName[lower] = entry
	end
end

local function BuildTotemTable()
	totemByName = {}
	totemBySpellID = {}
	for _, spellID in ipairs(TOTEM_SPELL_IDS) do
		local name, _, icon = GetSpellInfo(spellID)
		local english = TOTEM_ENGLISH[spellID]
		if name or english then
			local entry = {
				spellID = spellID,
				icon = (GetSpellTexture and GetSpellTexture(spellID)) or icon or ("Interface\\Icons\\INV_Misc_QuestionMark"),
				label = english or name or ("Totem " .. spellID),
			}
			totemBySpellID[spellID] = entry
			AddTotemAlias(name, entry)
			AddTotemAlias(english, entry)
		end
	end
end
BuildTotemTable()

local ROMAN_RANKS = {}
do
	local pieces = {
		{ 1000, "M" }, { 900, "CM" }, { 500, "D" }, { 400, "CD" },
		{ 100, "C" }, { 90, "XC" }, { 50, "L" }, { 40, "XL" },
		{ 10, "X" }, { 9, "IX" }, { 5, "V" }, { 4, "IV" }, { 1, "I" },
	}
	for value = 1, 30 do
		local remaining, out = value, {}
		for _, piece in ipairs(pieces) do
			while remaining >= piece[1] do
				out[#out + 1] = piece[2]
				remaining = remaining - piece[1]
			end
		end
		ROMAN_RANKS[table.concat(out)] = true
	end
end

local function IsRankSuffix(rest)
	rest = rest:gsub("^[%s%-:%%.]+", "")
	rest = rest:gsub("[%(%)%[%]]", "")
	rest = rest:gsub("%s+", " "):gsub("^%s+", ""):gsub("%s+$", "")
	if rest == "" then return true end
	for token in rest:gmatch("%S+") do
		if not (ROMAN_RANKS[token:upper()] or token:match("^%d+$")) then
			return false
		end
	end
	return true
end

local function IsTestDummyName(name)
	name = trimString(name)
	if name == "" then return false end
	local lower = name:lower()
	for _, dummy in ipairs(TEST_DUMMY_NAMES) do
		local dummyTrim = trimString(dummy)
		if name == dummyTrim or name:sub(1, #dummyTrim) == dummyTrim then
			return true
		end
		local dummyLower = dummyTrim:lower()
		if dummyLower ~= "" and (lower == dummyLower or lower:sub(1, #dummyLower) == dummyLower) then
			return true
		end
	end
	return false
end

local function LookupTotemName(name)
	if type(name) ~= "string" then return nil end
	name = trimString(name)
	local lower = name:lower()
	local info = totemByName[name] or totemByName[lower]
	if info then return info end

	for known, knownInfo in pairs(totemByName) do
		if #name > #known then
			local prefixMatch = (name:sub(1, #known) == known)
				or (lower:sub(1, #known) == known)
			if prefixMatch then
				local restName = name:sub(#known + 1)
				local restLower = lower:sub(#known + 1)
				if IsRankSuffix(restName) or IsRankSuffix(restLower) then
					return knownInfo
				end
			end
		end
	end
	return nil
end

local function getTotemSpellName(id)
	return select(1, GetSpellInfo(id)) or TOTEM_ENGLISH[id] or ("Totem #" .. tostring(id))
end

local function GetTotemColorDefaultOptions()
	local defaultDB = {}
	local options = {}
	local indexedList = {}
	for _, spellID in ipairs(TOTEM_SPELL_IDS) do
		local info = totemBySpellID[spellID]
		if info then
			local old = oldTotemData[string_lower(info.label)]
			indexedList[#indexedList + 1] = {
				name = info.label,
				id = spellID,
				texture = info.icon,
				color = old and old.color or { r = 0, g = 0, b = 0, a = 1 },
			}
		end
	end
	table.sort(indexedList, function(a, b) return a.name < b.name end)

	options["npTotemsHideDisabledTotems"] = {
		order = 1,
		name = L["Hide Disabled Totem Plates"],
		desc = L["Hide Disabled Totem Plates"],
		type = "toggle",
		width = "full",
		get = function() return Gladdy.dbi.profile.npTotemsHideDisabledTotems end,
		set = function(_, value)
			Gladdy.dbi.profile.npTotemsHideDisabledTotems = value
			Gladdy:UpdateFrame()
		end
	}

	for i = 1, #indexedList do
		local spellID = indexedList[i].id
		local key = "totem" .. spellID
		local function cfg()
			local colors = Gladdy.dbi.profile.npTotemColors
			if not colors then return {} end
			local c = colors[key]
			if type(c) ~= "table" then
				c = { color = indexedList[i].color, enabled = true, alpha = 0, size = 0, tick = TICK_DEFAULTS[spellID] or 0, level = 0, customText = "" }
				colors[key] = c
			end
			return c
		end

		defaultDB[key] = {
			color = indexedList[i].color,
			enabled = true,
			alpha = 0,
			size = 0,
			tick = TICK_DEFAULTS[spellID] or 0,
			level = 0,
			customText = "",
		}

		options[key] = {
			order = i + 1,
			name = getTotemSpellName(spellID),
			width = "3.0",
			type = "group",
			icon = indexedList[i].texture,
			args = {
				headerTotemConfig = {
					type = "header",
					name = format("|T%s:20|t %s", indexedList[i].texture or "", getTotemSpellName(spellID)),
					order = 1,
				},
				enabled = {
					order = 2,
					name = L["Enabled"],
					desc = L["Enabled"] .. " " .. format("|T%s:20|t %s", indexedList[i].texture or "", getTotemSpellName(spellID)),
					type = "toggle",
					width = "full",
					get = function() return cfg().enabled ~= false end,
					set = function(_, value)
						cfg().enabled = value and true or false
						Gladdy:UpdateFrame()
					end
				},
				size = {
					type = "range",
					name = L["Icon size"],
					desc = L["Icon size (0 = default)"],
					order = 3,
					min = 0,
					max = 150,
					step = 1,
					width = "full",
					get = function() return cfg().size or 0 end,
					set = function(_, value)
						cfg().size = value > 0 and value or 0
						Gladdy:UpdateFrame()
					end
				},
				tick = {
					type = "range",
					name = L["Tick interval"],
					desc = L["Pulse interval in seconds (0 = off)"],
					order = 4,
					min = 0,
					max = 10,
					step = 0.5,
					width = "full",
					get = function() return cfg().tick or 0 end,
					set = function(_, value)
						cfg().tick = value > 0 and value or 0
						Gladdy:UpdateFrame()
					end
				},
				alpha = {
					type = "range",
					name = L["Alpha"],
					desc = L["Alpha of the icon (0 = default)"],
					order = 5,
					min = 0,
					max = 1,
					step = 0.05,
					width = "full",
					get = function() return cfg().alpha or 0 end,
					set = function(_, value)
						cfg().alpha = value > 0 and value or 0
						Gladdy:UpdateFrame()
					end
				},
				level = {
					type = "range",
					name = L["Display level"],
					desc = L["Display level (0 = default)"],
					order = 6,
					min = 0,
					max = LEVEL_COUNT,
					step = 1,
					width = "full",
					get = function() return cfg().level or 0 end,
					set = function(_, value)
						cfg().level = value > 0 and value or 0
						Gladdy:UpdateFrame()
					end
				},
				color = {
					type = "color",
					name = L["Border color"],
					desc = L["Color of the border"],
					order = 7,
					hasAlpha = true,
					width = "full",
					get = function()
						local c = cfg().color or {}
						return c.r or 0, c.g or 0, c.b or 0, c.a or 1
					end,
					set = function(_, r, g, b, a)
						cfg().color = { r = r, g = g, b = b, a = a }
						Gladdy:UpdateFrame()
					end,
				},
				customText = {
					type = "input",
					name = L["Custom totem name"],
					order = 8,
					width = "full",
					get = function() return cfg().customText or "" end,
					set = function(_, value)
						cfg().customText = value or ""
						Gladdy:UpdateFrame()
					end
				},
			}
		}
	end
	return defaultDB, options, indexedList
end

local defaultTotemColors, totemOptionGroups = GetTotemColorDefaultOptions()

---------------------------------------------------

-- Core

---------------------------------------------------

local TotemPlates = Gladdy:NewModule("Totem Plates", 2, {
	npTotems = true,
	npTotemsShowFriendly = true,
	npTotemsShowEnemy = true,
	npTotemTestMode = false,
	npTotemShowName = false,
	npTotemExpandClickArea = true,
	npTotemDisplayLevel = 1,
	npTotemPlatesBorderStyle = "None",
	npTotemPlatesSize = 28,
	npTotemPlatesWidthFactor = 1,
	npTremorFont = "DorisPP",
	npTremorFontSize = 10,
	npTremorFontXOffset = 0,
	npTremorFontYOffset = 2,
	npTotemPlatesAlpha = 1,
	npTotemColors = defaultTotemColors,
	npTotemsHideDisabledTotems = false,
})

local function ConfigFor(spellID)
	local db = Gladdy.db
	db.npTotemColors = db.npTotemColors or {}
	local key = "totem" .. spellID
	local cfg = db.npTotemColors[key]
	if type(cfg) ~= "table" then
		cfg = { color = { r = 0, g = 0, b = 0, a = 1 }, enabled = true, alpha = 0, size = 0, level = 0, customText = "" }
		db.npTotemColors[key] = cfg
	end
	if cfg.tick == nil then
		cfg.tick = TICK_DEFAULTS[spellID] or 0
	end
	return cfg
end

local function SizeFor(cfg)
	local size = cfg and cfg.size
	if size and size > 0 then return size end
	return Gladdy.db.npTotemPlatesSize or 28
end

local function AlphaFor(cfg)
	local alpha = cfg and cfg.alpha
	if alpha and alpha > 0 then return alpha end
	return Gladdy.db.npTotemPlatesAlpha or 1
end

local function LevelFor(cfg)
	local level = cfg and cfg.level
	if not level or level <= 0 then level = Gladdy.db.npTotemDisplayLevel or 1 end
	if level < 1 then level = 1 elseif level > LEVEL_COUNT then level = LEVEL_COUNT end
	return level
end

local function SetCvarIfExists(name, value)
	if not GetCVar or GetCVar(name) == nil then return end
	if GetCVar(name) ~= value then
		pcall(SetCVar, name, value)
	end
end

local function PlateUnit(frame)
	if not frame then return nil end
	if frame.GetUnit then return frame:GetUnit() end
	return frame.namePlateUnitToken or frame.unitToken or (frame.UnitFrame and frame.UnitFrame.unit)
end

local function SetNativePartsAlpha(frame, alpha)
	local unitFrame = frame and frame.UnitFrame
	if not unitFrame then return end

	if alpha == 0 then
		if not frame.GladdyTotemNativeState then
			local saved = {}
			for i = 1, #NATIVE_PARTS do
				local key = NATIVE_PARTS[i]
				local region = unitFrame[key]
				if region and region.GetAlpha then
					saved[key] = region:GetAlpha()
				end
			end
			local highlight = unitFrame.selectionHighlight
			if highlight and highlight.GetIgnoreParentAlpha then
				local ok, value = pcall(highlight.GetIgnoreParentAlpha, highlight)
				if ok then saved.selectionIgnoreParentAlpha = value end
			end
			if unitFrame.aggroHighlight and unitFrame.aggroHighlight.GetAlpha then
				saved.aggroHighlight = unitFrame.aggroHighlight:GetAlpha()
			end
			if unitFrame.aggroFlash and unitFrame.aggroFlash.GetAlpha then
				saved.aggroFlash = unitFrame.aggroFlash:GetAlpha()
			end
			frame.GladdyTotemNativeState = saved
		end

		for i = 1, #NATIVE_PARTS do
			local region = unitFrame[NATIVE_PARTS[i]]
			if region then region:SetAlpha(0) end
		end
		local highlight = unitFrame.selectionHighlight
		if highlight and highlight.SetIgnoreParentAlpha then
			highlight:SetIgnoreParentAlpha(false)
		end
		if unitFrame.aggroHighlight then unitFrame.aggroHighlight:SetAlpha(0) end
		if unitFrame.aggroFlash then unitFrame.aggroFlash:SetAlpha(0) end
	else
		local saved = frame.GladdyTotemNativeState
		if not saved then return end
		for i = 1, #NATIVE_PARTS do
			local key = NATIVE_PARTS[i]
			local region = unitFrame[key]
			if region then
				local value = saved[key]
				if value == nil then
					value = (key == "selectionHighlight") and 0.25 or 1
				end
				region:SetAlpha(value)
			end
		end
		local highlight = unitFrame.selectionHighlight
		if highlight and highlight.SetIgnoreParentAlpha then
			highlight:SetIgnoreParentAlpha(saved.selectionIgnoreParentAlpha ~= false)
		end
		if unitFrame.aggroHighlight then unitFrame.aggroHighlight:SetAlpha(saved.aggroHighlight or 0) end
		if unitFrame.aggroFlash then unitFrame.aggroFlash:SetAlpha(saved.aggroFlash or 0) end
		frame.GladdyTotemNativeState = nil
	end
end

local function RaiseTickHolder(frame, plateLevel)
	local visual = frame.GladdyTotemTick
	local holder = visual and visual.holder
	if holder and holder:GetFrameLevel() ~= plateLevel + 2 then
		pcall(holder.SetFrameLevel, holder, plateLevel + 2)
	end
end

local function RestorePlateLevel(frame)
	if not frame then return end
	local baseLevel = frame.GladdyTotemBaseLevel
	local baseStrata = frame.GladdyTotemBaseStrata
	frame.GladdyTotemBaseLevel = nil
	frame.GladdyTotemBaseStrata = nil
	frame.GladdyTotemWantLevel = nil
	frame.GladdyTotemWantStrata = nil
	if not baseLevel then return end
	if baseStrata then pcall(frame.SetFrameStrata, frame, baseStrata) end
	pcall(frame.SetFrameLevel, frame, baseLevel)
	RaiseTickHolder(frame, baseLevel)
end

local function ApplyPlateLevel(frame, level)
	if not frame then return end
	level = level or 1
	if level <= 1 then
		RestorePlateLevel(frame)
		return
	end
	if not frame.GladdyTotemBaseLevel then
		frame.GladdyTotemBaseLevel = frame:GetFrameLevel()
		frame.GladdyTotemBaseStrata = frame:GetFrameStrata()
	end
	local wantStrata = (level >= LEVEL_COUNT) and LEVEL_TOP_STRATA or frame.GladdyTotemBaseStrata
	local wantLevel = frame.GladdyTotemBaseLevel + (level - 1) * LEVEL_STEP
	frame.GladdyTotemWantLevel = wantLevel
	frame.GladdyTotemWantStrata = wantStrata
	if frame:GetFrameStrata() ~= wantStrata then
		pcall(frame.SetFrameStrata, frame, wantStrata)
	end
	if frame:GetFrameLevel() ~= wantLevel then
		pcall(frame.SetFrameLevel, frame, wantLevel)
	end
	RaiseTickHolder(frame, wantLevel)
end

local function ReassertPlateLevels()
	if not Gladdy.db or not Gladdy.db.npTotems then return end
	if not (C_NamePlate and C_NamePlate.GetNamePlates) then return end
	local ok, plates = pcall(C_NamePlate.GetNamePlates)
	if not ok or type(plates) ~= "table" then return end
	for i = 1, #plates do
		local frame = plates[i]
		local wantLevel = frame.GladdyTotemWantLevel
		if wantLevel then
			if frame:GetFrameLevel() < wantLevel then
				pcall(frame.SetFrameLevel, frame, wantLevel)
			end
			local wantStrata = frame.GladdyTotemWantStrata
			if wantStrata and frame:GetFrameStrata() ~= wantStrata then
				pcall(frame.SetFrameStrata, frame, wantStrata)
			end
			RaiseTickHolder(frame, wantLevel)
		end
	end
end

-- Tick indicator -----------------------------------------------------------

local tickState = {}

local function PruneTickStates()
	local now = GetTime()
	for guid, state in pairs(tickState) do
		if now - (state.lastSeen or 0) > TICK_STATE_TTL then
			tickState[guid] = nil
		end
	end
end

local function GetTickState(guid, interval)
	if not guid then return nil end
	local state = tickState[guid]
	if not state or state.interval ~= interval then
		state = { interval = interval, start = GetTime() }
		tickState[guid] = state
	end
	state.lastSeen = GetTime()
	return state
end

local function GetTickVisual(frame)
	local visual = frame.GladdyTotemTick
	if not visual then
		local sweep = frame:CreateTexture(nil, "OVERLAY", nil, 5)
		sweep:SetTexture(SWIPE_TEXTURE)
		sweep:SetAlpha(1)

		local holder = CreateFrame("Frame", nil, frame)
		holder:SetAllPoints(frame)
		holder:SetFrameLevel(frame:GetFrameLevel() + 2)

		local digits = holder:CreateFontString(nil, "OVERLAY")
		local font = SystemFont_NamePlate:GetFont()
		digits:SetFont(font, 14, "OUTLINE")
		digits:SetPoint("CENTER", holder, "CENTER", 0, 0)
		digits:SetTextColor(1, 1, 1)

		local driver = CreateFrame("Frame", nil, frame)
		driver:SetSize(1, 1)
		driver:SetAlpha(0)
		driver.sweep = sweep
		driver.digits = digits
		driver:SetScript("OnUpdate", function(self)
			local state, icon, texture = self.state, self.icon, self.sweep
			if not state or not icon then return end

			local elapsed = (GetTime() - state.start) % state.interval
			local remaining = 1 - (elapsed / state.interval)

			local index = math.floor(remaining * (SWIPE_FRAMES - 1) + 0.5)
			if index < 0 then index = 0 elseif index > SWIPE_FRAMES - 1 then index = SWIPE_FRAMES - 1 end
			if index ~= self.lastIndex then
				self.lastIndex = index
				local row = math.floor(index / SWIPE_GRID)
				local column = index - row * SWIPE_GRID
				texture:SetTexCoord((column + 1) / SWIPE_GRID, column / SWIPE_GRID,
					row / SWIPE_GRID, (row + 1) / SWIPE_GRID)
			end

			local text = string.format("%.1f", math.ceil(state.interval * remaining * 10) / 10)
			if text ~= self.lastText then
				self.lastText = text
				self.digits:SetText(text)
			end
		end)

		visual = { sweep = sweep, digits = digits, holder = holder, driver = driver }
		frame.GladdyTotemTick = visual
	end
	return visual
end

local function HideTick(frame)
	local visual = frame and frame.GladdyTotemTick
	if not visual then return end
	visual.driver.state = nil
	visual.driver.icon = nil
	visual.driver.lastIndex = nil
	visual.driver.lastText = nil
	visual.driver:Hide()
	visual.sweep:Hide()
	visual.digits:Hide()
end

local function ShowTick(frame, unit, icon, size, interval)
	local visual = GetTickVisual(frame)
	if not interval or interval <= 0 then
		HideTick(frame)
		return
	end

	local state = GetTickState(UnitGUID(unit), interval)
	if not state then
		HideTick(frame)
		return
	end

	local font = SystemFont_NamePlate:GetFont()
	visual.digits:SetFont(font, math.max(10, math.floor(size * 0.34)), "OUTLINE")
	visual.digits:Show()

	visual.sweep:ClearAllPoints()
	visual.sweep:SetAllPoints(icon)
	visual.sweep:Show()

	visual.driver.icon = icon
	visual.driver.state = state
	visual.driver:Show()
end

local function GetIcon(frame)
	local icon = frame.GladdyTotemIcon
	if not icon then
		icon = frame:CreateTexture(nil, "OVERLAY")
		frame.GladdyTotemIcon = icon
	end
	return icon
end

local function GetIconBorder(frame)
	local border = frame.GladdyTotemBorder
	if not border then
		border = frame:CreateTexture(nil, "OVERLAY", nil, 4)
		frame.GladdyTotemBorder = border
	end
	return border
end

local function GetCaption(frame)
	local caption = frame.GladdyTotemName
	if not caption then
		caption = frame:CreateFontString(nil, "OVERLAY", "SystemFont_NamePlate")
		caption:SetJustifyH("CENTER")
		caption:SetWordWrap(false)
		frame.GladdyTotemName = caption
	end
	return caption
end

local function ClearTotem(frame)
	if not frame then return end
	if frame.GladdyTotemIcon then frame.GladdyTotemIcon:Hide() end
	if frame.GladdyTotemBorder then frame.GladdyTotemBorder:Hide() end
	HideTick(frame)
	if frame.GladdyTotemName then frame.GladdyTotemName:Hide() end
	SetNativePartsAlpha(frame, 1)
	RestorePlateLevel(frame)
end

local function HideTotem(frame)
	if not frame then return end
	ClearTotem(frame)
	SetNativePartsAlpha(frame, 0)
end

local function ShowTotem(frame, unit, info, cfg)
	local size = SizeFor(cfg)
	local widthFactor = Gladdy.db.npTotemPlatesWidthFactor or 1
	local iconWidth = size * widthFactor
	local alpha = AlphaFor(cfg)
	local unitName = UnitName(unit)

	local icon = GetIcon(frame)
	icon:ClearAllPoints()
	icon:SetSize(iconWidth, size)
	icon:SetPoint("CENTER", frame, "CENTER", 0, 0)
	icon:SetTexture(info.icon)
	icon:SetAlpha(alpha)
	icon:SetTexCoord(0, 1, 0, 1)
	icon:Show()

	local border = GetIconBorder(frame)
	border:ClearAllPoints()
	border:SetAllPoints(icon)
	local style = Gladdy.db.npTotemPlatesBorderStyle
	if style and style ~= "None" and style ~= "" then
		local color = cfg and cfg.color or { r = 0, g = 0, b = 0, a = 1 }
		border:SetTexture(style)
		border:SetVertexColor(color.r or 0, color.g or 0, color.b or 0, color.a or 1)
		border:Show()
	else
		border:Hide()
	end

	frame.GladdyTotemGuid = UnitGUID(unit)
	ShowTick(frame, unit, icon, size, (cfg and cfg.tick) or 0)

	SetNativePartsAlpha(frame, 0)

	local caption = GetCaption(frame)
	caption:ClearAllPoints()
	local text = (cfg and cfg.customText) or ""
	if text == "" and Gladdy.db.npTotemShowName and unitName and unitName ~= "" then
		text = unitName
	end
	if text ~= "" then
		caption:SetFont(Gladdy:SMFetch("font", "npTremorFont"), Gladdy.db.npTremorFontSize or 10, "OUTLINE")
		caption:SetPoint("BOTTOM", icon, "TOP", Gladdy.db.npTremorFontXOffset or 0, Gladdy.db.npTremorFontYOffset or 2)
		caption:SetText(text)
		caption:SetAlpha(alpha)
		caption:Show()
	else
		caption:Hide()
	end

	ApplyPlateLevel(frame, LevelFor(cfg))
end

-- Click area -------------------------------------------------------------

local hitOverrideUnits = {}
local pendingUnits = {}

local function ApplyHitOverride(unit, frame, cfg)
	local manager = C_NamePlateManager
	if not unit or not Gladdy.db.npTotemExpandClickArea then return end
	if not (manager and manager.SetNamePlateHitTestInsetsOverride) then return end
	if InCombatLockdown() then
		pendingUnits[unit] = "set"
		return
	end
	local width, height = frame:GetWidth() or 0, frame:GetHeight() or 0
	if width <= 0 or height <= 0 then
		pendingUnits[unit] = "set"
		return
	end
	local size = SizeFor(cfg)
	local widthFactor = Gladdy.db.npTotemPlatesWidthFactor or 1
	size = math.max(size, size * widthFactor)
	local slack = 2
	local insetX = (width - size) / 2 - slack
	local insetY = (height - size) / 2 - slack
	local ok = pcall(manager.SetNamePlateHitTestInsetsOverride, unit, insetX, insetX, insetY, insetY)
	if ok then
		hitOverrideUnits[unit] = true
		pendingUnits[unit] = nil
	else
		pendingUnits[unit] = "set"
	end
end

local function ClearHitOverride(unit)
	if not unit or (not hitOverrideUnits[unit] and not pendingUnits[unit]) then return end
	local manager = C_NamePlateManager
	if not (manager and manager.ClearNamePlateHitTestInsetsOverride) then
		hitOverrideUnits[unit] = nil
		pendingUnits[unit] = nil
		return
	end
	if InCombatLockdown() then
		pendingUnits[unit] = "clear"
		return
	end
	pcall(manager.ClearNamePlateHitTestInsetsOverride, unit)
	hitOverrideUnits[unit] = nil
	pendingUnits[unit] = nil
end

local function ResolveTotemInfo(unit)
	if not unit or not UnitExists(unit) then return nil end
	if UnitIsPlayer(unit) then return nil end
	if not (Gladdy.db and Gladdy.db.npTotems) then return nil end
	if not next(totemByName) then BuildTotemTable() end

	local name = UnitName(unit)
	if not name then return nil end

	local isDummy = Gladdy.db.npTotemTestMode and IsTestDummyName(name)
	if not isDummy then
		local isEnemy = UnitIsEnemy("player", unit)
		if (isEnemy and not Gladdy.db.npTotemsShowEnemy) or (not isEnemy and not Gladdy.db.npTotemsShowFriendly) then
			return nil
		end
	end

	if isDummy then
		return totemBySpellID[TEST_TARGET_SPELL_ID] or totemByName["Tremor Totem"]
	end
	return LookupTotemName(name)
end

local function FlushPendingHitOverrides()
	local units = {}
	for unit in pairs(pendingUnits) do
		units[#units + 1] = unit
	end
	for i = 1, #units do
		local unit = units[i]
		if pendingUnits[unit] == "clear" then
			ClearHitOverride(unit)
		else
			local frame = C_NamePlate and C_NamePlate.GetNamePlateForUnit and C_NamePlate.GetNamePlateForUnit(unit)
			local info = ResolveTotemInfo(unit)
			if frame and info then
				local cfg = ConfigFor(info.spellID)
				if cfg.enabled ~= false then
					ApplyHitOverride(unit, frame, cfg)
				else
					ClearHitOverride(unit)
				end
			else
				ClearHitOverride(unit)
			end
		end
	end
end

local driverHooked = false

local function HookDriver()
	if driverHooked then return end
	if not (NamePlateDriverMixin and NamePlateDriverMixin.UpdateNamePlateHitTestArea) then return end
	driverHooked = true
	hooksecurefunc(NamePlateDriverMixin, "UpdateNamePlateHitTestArea", function(_, unit)
		if not Gladdy.db or not Gladdy.db.npTotems or not Gladdy.db.npTotemExpandClickArea then return end
		if InCombatLockdown() then return end
		local frame = C_NamePlate and C_NamePlate.GetNamePlateForUnit and C_NamePlate.GetNamePlateForUnit(unit)
		if frame and frame.UnitFrame then
			local info = ResolveTotemInfo(unit)
			if info then
				local cfg = ConfigFor(info.spellID)
				if cfg.enabled ~= false then
					ApplyHitOverride(unit, frame, cfg)
				end
			end
		end
	end)
end

-- Core events / update ----------------------------------------------------

local function UpdatePlate(self, frame, attempt)
	if not frame then return end
	if not frame.UnitFrame or not PlateUnit(frame) then
		attempt = (attempt or 0) + 1
		if attempt <= 10 and C_Timer and C_Timer.After then
			C_Timer.After(0.1, function() UpdatePlate(self, frame, attempt) end)
		end
		return
	end

	local unit = PlateUnit(frame)
	local info = ResolveTotemInfo(unit)
	if info then
		local cfg = ConfigFor(info.spellID)
		if cfg.enabled ~= false then
			ShowTotem(frame, unit, info, cfg)
			self.activeFrames[unit] = frame
			ApplyHitOverride(unit, frame, cfg)
			return
		elseif Gladdy.db.npTotemsHideDisabledTotems then
			HideTotem(frame)
			if self.activeFrames[unit] == frame then self.activeFrames[unit] = nil end
			ClearHitOverride(unit)
			return
		end
	end
	ClearTotem(frame)
	if self.activeFrames[unit] == frame then self.activeFrames[unit] = nil end
	ClearHitOverride(unit)
end

function TotemPlates:UpdateAllPlates()
	if not Gladdy.db then return end
	if not (C_NamePlate and C_NamePlate.GetNamePlates) then return end
	local ok, plates = pcall(C_NamePlate.GetNamePlates)
	if not ok or type(plates) ~= "table" then return end
	for i = 1, #plates do
		UpdatePlate(self, plates[i])
	end
end

function TotemPlates:RefreshNamePlates()
	self:UpdateAllPlates()
end

function TotemPlates.OnEvent(self, event, ...)
	local func = TotemPlates[event]
	if func then
		func(self, ...)
	end
end

function TotemPlates:Initialize()
	self.activeFrames = {}
	self.testFrame = nil
	BuildTotemTable()
	HookDriver()

	if C_Timer and C_Timer.NewTicker then
		pcall(C_Timer.NewTicker, 60, PruneTickStates)
		pcall(C_Timer.NewTicker, 0.25, ReassertPlateLevels)
	end

	self:UpdateFrameOnce()
	if C_Timer and C_Timer.After then
		C_Timer.After(0, function() TotemPlates:UpdateAllPlates() end)
	end
end

function TotemPlates:UpdateFrameOnce()
	local enabled = Gladdy.db and Gladdy.db.npTotems
	local events = {
		"NAME_PLATE_UNIT_ADDED",
		"NAME_PLATE_UNIT_REMOVED",
		"PLAYER_ENTERING_WORLD",
		"PLAYER_REGEN_ENABLED",
		"COMBAT_LOG_EVENT_UNFILTERED",
	}
	if enabled then
		for _, event in ipairs(events) do
			self:RegisterEvent(event)
		end
		self:SetScript("OnEvent", TotemPlates.OnEvent)
	else
		for _, event in ipairs(events) do
			self:UnregisterEvent(event)
		end
		self:SetScript("OnEvent", nil)
	end

	if enabled then
		SetCvarIfExists("nameplateShowEnemyTotems", "1")
		SetCvarIfExists("nameplateShowFriendlyTotems", "1")
	end

	if self.activeFrames then
		for unit, frame in pairs(self.activeFrames) do
			if not enabled then
				ClearTotem(frame)
				ClearHitOverride(unit)
				self.activeFrames[unit] = nil
			end
		end
	end

	if enabled then
		self:UpdateAllPlates()
	end
end

function TotemPlates:NAME_PLATE_UNIT_ADDED(unit)
	local frame = C_NamePlate and C_NamePlate.GetNamePlateForUnit and C_NamePlate.GetNamePlateForUnit(unit)
	if frame then
		if C_Timer and C_Timer.After then
			C_Timer.After(0, function() UpdatePlate(TotemPlates, frame) end)
		else
			UpdatePlate(self, frame)
		end
	end
end

function TotemPlates:NAME_PLATE_UNIT_REMOVED(unit)
	local frame = self.activeFrames and self.activeFrames[unit]
	if not frame and C_NamePlate and C_NamePlate.GetNamePlateForUnit then
		frame = C_NamePlate.GetNamePlateForUnit(unit)
	end
	if frame then
		ClearTotem(frame)
	end
	if self.activeFrames then
		self.activeFrames[unit] = nil
	end
	PruneTickStates()
	ClearHitOverride(unit)
end

function TotemPlates:PLAYER_ENTERING_WORLD()
	HookDriver()
	if self.activeFrames then
		for unit, frame in pairs(self.activeFrames) do
			ClearTotem(frame)
			self.activeFrames[unit] = nil
		end
	end
	if C_Timer and C_Timer.After then
		C_Timer.After(0, function() TotemPlates:UpdateAllPlates() end)
	else
		self:UpdateAllPlates()
	end
end

function TotemPlates:PLAYER_REGEN_ENABLED()
	if C_Timer and C_Timer.After then
		C_Timer.After(0, FlushPendingHitOverrides)
	else
		FlushPendingHitOverrides()
	end
end

function TotemPlates:COMBAT_LOG_EVENT_UNFILTERED(...)
	local _, subevent, _, _, _, _, _, destGUID = ...
	if (subevent == "UNIT_DIED" or subevent == "UNIT_DESPAWNED") and destGUID then
		tickState[destGUID] = nil
	end
end

function TotemPlates:TestOnce()
	if not Gladdy.db or not Gladdy.db.npTotems then
		if self.testFrame then
			ClearTotem(self.testFrame)
			self.testFrame:Hide()
		end
		return
	end
	local test = self.testFrame
	if not test then
		test = CreateFrame("Frame", nil, UIParent)
		test:SetSize(64, 64)
		test:SetPoint("CENTER", UIParent, "CENTER", 0, -175)
		self.testFrame = test
	end
	local info = totemBySpellID[TEST_TARGET_SPELL_ID] or totemByName["Tremor Totem"]
	if not info then
		test:Hide()
		return
	end
	local cfg = ConfigFor(info.spellID)
	test:Show()
	ShowTotem(test, "player", info, cfg)
	local caption = GetCaption(test)
	if Gladdy.db.npTotemShowName or (cfg.customText and cfg.customText ~= "") then
		caption:SetText((cfg.customText and cfg.customText ~= "") and cfg.customText or info.label)
		caption:Show()
	end
end

function TotemPlates:Reset()
	if self.testFrame then
		ClearTotem(self.testFrame)
		self.testFrame:Hide()
	end
end

---------------------------------------------------

-- Interface options

---------------------------------------------------

function TotemPlates:GetOptions()
	return {
		headerTotems = {
			type = "header",
			name = L["Totem Plates"],
			order = 2,
		},
		npTotems = Gladdy:option({
			type = "toggle",
			name = L["Enabled"],
			desc = L["Turns totem icons instead of nameplates on or off."],
			order = 3,
			width = 0.9,
		}),
		npTotemsShowFriendly = Gladdy:option({
			type = "toggle",
			name = L["Show friendly"],
			desc = L["Show friendly"],
			disabled = function() return not Gladdy.db.npTotems end,
			order = 4,
			width = 0.65,
		}),
		npTotemsShowEnemy = Gladdy:option({
			type = "toggle",
			name = L["Show enemy"],
			desc = L["Show enemy"],
			disabled = function() return not Gladdy.db.npTotems end,
			order = 5,
			width = 0.6,
		}),
		npTotemTestMode = Gladdy:option({
			type = "toggle",
			name = L["Test mode"],
			desc = L["Test mode: treat training dummies as Tremor Totem"],
			disabled = function() return not Gladdy.db.npTotems end,
			order = 6,
			width = "full",
		}),
		npTotemExpandClickArea = Gladdy:option({
			type = "toggle",
			name = L["Expand clickable area to icon"],
			desc = L["Widen the nameplate hit area so the totem icon is clickable."],
			disabled = function() return not Gladdy.db.npTotems end,
			order = 7,
			width = "full",
		}),
		npTotemShowName = Gladdy:option({
			type = "toggle",
			name = L["Show totem name above icon"],
			desc = L["Show the totem name above the icon."],
			disabled = function() return not Gladdy.db.npTotems end,
			order = 8,
			width = "full",
		}),
		npTotemDisplayLevel = Gladdy:option({
			type = "range",
			name = L["Display level"],
			desc = L["1 = normal, 10 = on top of the UI"],
			disabled = function() return not Gladdy.db.npTotems end,
			order = 9,
			min = 1,
			max = LEVEL_COUNT,
			step = 1,
			width = "full",
		}),
		group = {
			type = "group",
			childGroups = "tree",
			name = L["Frame"],
			disabled = function() return not Gladdy.db.npTotems end,
			order = 4,
			args = {
				icon = {
					type = "group",
					name = L["Icon"],
					order = 1,
					args = {
						header = {
							type = "header",
							name = L["Icon"],
							order = 1,
						},
						npTotemPlatesSize = Gladdy:option({
							type = "range",
							name = L["Totem size"],
							desc = L["Size of totem icons"],
							order = 5,
							min = 16,
							max = 150,
							step = 1,
							width = "full",
						}),
						npTotemPlatesWidthFactor = Gladdy:option({
							type = "range",
							name = L["Icon Width Factor"],
							desc = L["Stretches the icon"],
							order = 6,
							min = 0.5,
							max = 2,
							step = 0.05,
							width = "full",
						}),
					},
				},
				font = {
					type = "group",
					name = L["Font"],
					order = 2,
					args = {
						header = {
							type = "header",
							name = L["Font"],
							order = 1,
						},
						npTremorFont = Gladdy:option({
							type = "select",
							name = L["Font"],
							desc = L["Font of the custom totem name"],
							order = 11,
							dialogControl = "LSM30_Font",
							values = AceGUIWidgetLSMlists.font,
						}),
						npTremorFontSize = Gladdy:option({
							type = "range",
							name = L["Size"],
							desc = L["Scale of the font"],
							order = 12,
							min = 1,
							max = 50,
							step = 0.1,
							width = "full",
						}),
						npTremorFontXOffset = Gladdy:option({
							type = "range",
							name = L["Horizontal offset"],
							desc = L["Horizontal offset"],
							order = 13,
							min = -300,
							max = 300,
							step = 1,
							width = "full",
						}),
						npTremorFontYOffset = Gladdy:option({
							type = "range",
							name = L["Vertical offset"],
							desc = L["Vertical offset"],
							order = 14,
							min = -300,
							max = 300,
							step = 1,
							width = "full",
						}),
					},
				},
				alpha = {
					type = "group",
					name = L["Alpha"],
					order = 4,
					args = {
						header = {
							type = "header",
							name = L["Alpha"],
							order = 1,
						},
						npTotemPlatesAlpha = Gladdy:option({
							type = "range",
							name = L["Alpha of the icon"],
							desc = L["Alpha of the icon"],
							order = 20,
							min = 0,
							max = 1,
							step = 0.05,
							width = "full",
						}),
						npAllTotemAlphas = {
							type = "range",
							name = L["All totem alphas (configurable per totem)"],
							min = 0,
							max = 1,
							step = 0.05,
							width = "full",
							order = 23,
							get = function()
								local alpha, i = nil, 1
								for _, v in pairs(Gladdy.dbi.profile.npTotemColors) do
									if i == 1 then
										alpha = v.alpha or 0
										i = i + 1
									else
										if (v.alpha or 0) ~= alpha then
											return 0
										end
									end
								end
								return alpha or 0
							end,
							set = function(_, value)
								for _, v in pairs(Gladdy.dbi.profile.npTotemColors) do
									v.alpha = value
								end
								Gladdy:UpdateFrame()
							end,
						},
					},
				},
				border = {
					type = "group",
					name = L["Border"],
					order = 5,
					args = {
						header = {
							type = "header",
							name = L["Border"],
							order = 1,
						},
						npTotemPlatesBorderStyle = Gladdy:option({
							type = "select",
							name = L["Totem icon border style"],
							order = 41,
							values = Gladdy:GetIconStyles()
						}),
						npAllTotemColors = {
							type = "color",
							name = L["All totem border color"],
							order = 42,
							hasAlpha = true,
							get = function()
								local color
								local i = 1
								for _, v in pairs(Gladdy.dbi.profile.npTotemColors) do
									if i == 1 then
										color = v.color or { r = 0, g = 0, b = 0, a = 1 }
										i = i + 1
									else
										local c = v.color or { r = 0, g = 0, b = 0, a = 1 }
										if c.r ~= color.r or c.g ~= color.g or c.b ~= color.b or c.a ~= color.a then
											return 0, 0, 0, 0
										end
									end
								end
								if not color then return 0, 0, 0, 1 end
								return color.r or 0, color.g or 0, color.b or 0, color.a or 1
							end,
							set = function(_, r, g, b, a)
								for _, v in pairs(Gladdy.dbi.profile.npTotemColors) do
									v.color = { r = r, g = g, b = b, a = a }
								end
								Gladdy:UpdateFrame()
							end,
						},
					},
				},
			},
		},
		npTotemColors = {
			order = 50,
			name = L["Customize Totems"],
			type = "group",
			childGroups = "tree",
			disabled = function() return not Gladdy.db.npTotems end,
			args = totemOptionGroups,
		},
	}
end
