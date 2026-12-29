local setmetatable = setmetatable
local type = type
local tostring = tostring
local select = select
local pairs = pairs
local tinsert = table.insert
local tsort = table.sort
local str_lower = string.lower
local GetTime = GetTime
local GetPhysicalScreenSize = GetPhysicalScreenSize
local InCombatLockdown = InCombatLockdown
local CreateFrame = CreateFrame
local DEFAULT_CHAT_FRAME = DEFAULT_CHAT_FRAME
local IsAddOnLoaded = IsAddOnLoaded
local GetBattlefieldStatus = GetBattlefieldStatus
local IsActiveBattlefieldArena = IsActiveBattlefieldArena
local IsInInstance = IsInInstance
local GetNumArenaOpponents = GetNumArenaOpponents
local RELEASE_TYPES = { alpha = "Alpha", beta = "Beta", release = "Release"}
local PREFIX = "Gladdy v"
local VERSION_REGEX = PREFIX .. "(%d+%.%d+)%-(%a)"
local LibStub = LibStub

---------------------------

-- CORE

---------------------------

local MAJOR, MINOR = "Gladdy", 11
local Gladdy = LibStub:NewLibrary(MAJOR, MINOR)
local L = {}
Gladdy.L = L  -- Initialize Gladdy.L early
Gladdy.version_major_num = 2
Gladdy.version_minor_num = 0.36
Gladdy.version_num = Gladdy.version_major_num + Gladdy.version_minor_num
Gladdy.version_releaseType = RELEASE_TYPES.release
Gladdy.version = PREFIX .. string.format("%.2f", Gladdy.version_num) .. "-" .. Gladdy.version_releaseType
Gladdy.VERSION_REGEX = VERSION_REGEX

Gladdy.debug = false

-- Log level constants
Gladdy.LOG_LEVELS = {
    ERROR = 1,
    WARN = 2,
    INFO = 3,
    DEBUG = 4
}

-- Current log level (INFO by default)
Gladdy.logLevel = Gladdy.LOG_LEVELS.INFO

LibStub("AceTimer-3.0"):Embed(Gladdy)
LibStub("AceComm-3.0"):Embed(Gladdy)
Gladdy.modules = {}
setmetatable(Gladdy, {
	__tostring = function()
		return MAJOR
	end
})

function Gladdy:Print(...)
	local text = "|cff0384fcGladdy|r:"
	local val
	for i = 1, select("#", ...) do
		val = select(i, ...)
		if (type(val) == 'boolean') then val = val and "true" or "false" end
		text = text .. " " .. tostring(val)
	end
	DEFAULT_CHAT_FRAME:AddMessage(text)
end

function Gladdy:Warn(...)
	local text = "|cfff29f05Gladdy|r:"
	local val
	for i = 1, select("#", ...) do
		val = select(i, ...)
		if (type(val) == 'boolean') then val = val and "true" or "false" end
		text = text .. " " .. tostring(val)
	end
	DEFAULT_CHAT_FRAME:AddMessage(text)
end

function Gladdy:Error(...)
	local text = "|cfffc0303Gladdy|r:"
	local val
	for i = 1, select("#", ...) do
		val = select(i, ...)
		if (type(val) == 'boolean') then val = val and "true" or "false" end
		text = text .. " " .. tostring(val)
	end
	DEFAULT_CHAT_FRAME:AddMessage(text)
end

function Gladdy:Debug(lvl, ...)
    if not Gladdy.debug then return end
    
    -- Check log level
    local level = Gladdy.LOG_LEVELS[lvl] or 0
    if level > Gladdy.logLevel then return end
    
    if lvl == "INFO" then
        Gladdy:Print("[INFO]", ...)
    elseif lvl == "WARN" then
        Gladdy:Warn("[WARN]", ...)
    elseif lvl == "ERROR" then
        Gladdy:Error("[ERROR]", ...)
    elseif lvl == "DEBUG" then
        Gladdy:Print("[DEBUG]", ...)
    end
end

Gladdy.events = CreateFrame("Frame")
Gladdy.events.registered = {}
Gladdy.events:RegisterEvent("PLAYER_LOGIN")
Gladdy.events:RegisterEvent("PLAYER_LOGOUT")
Gladdy.events:SetScript("OnEvent", function(self, event, ...)
	if (event == "PLAYER_LOGIN") then
		Gladdy:OnInitialize()
		Gladdy:OnEnable()
	elseif (event == "PLAYER_LOGOUT") then
		Gladdy:DeleteUnknownOptions(Gladdy.db, Gladdy.defaults.profile)
	else
		local func = self.registered[event]

		if (type(Gladdy[func]) == "function") then
			Gladdy[func](Gladdy, event, ...)
		end
	end
end)

function Gladdy:RegisterEvent(event, func)
	self.events.registered[event] = func or event
	self.events:RegisterEvent(event)
end
function Gladdy:UnregisterEvent(event)
	self.events.registered[event] = nil
	self.events:UnregisterEvent(event)
end
function Gladdy:UnregisterAllEvents()
	self.events.registered = {}
	self.events:UnregisterAllEvents()
end

---------------------------

-- MODULE FUNCTIONS

---------------------------

local function pairsByPrio(t)
	local a = {}
	for k, v in pairs(t) do
		tinsert(a, { k, v.priority })
	end
	tsort(a, function(x, y)
		return x[2] > y[2]
	end)

	local i = 0
	return function()
		i = i + 1

		if (a[i] ~= nil) then
			return a[i][1], t[a[i][1]]
		else
			return nil
		end
	end
end
function Gladdy:IterModules()
	return pairsByPrio(self.modules)
end

function Gladdy:Call(module, func, ...)
	if (type(module) == "string") then
		module = self.modules[module]
	end

	if (type(module[func]) == "function") then
		module[func](module, ...)
	end
end

function Gladdy:SendMessage(message, ...)
	for _, module in self:IterModules() do
		self:Call(module, module.messages[message], ...)
	end
end

function Gladdy:NewModule(name, priority, defaults)
	local module = CreateFrame("Frame")
	module.name = name
	module.priority = priority or 0
	module.defaults = defaults or {}
	module.messages = {}

	module.RegisterMessages = function(self, ...)
		for _,message in pairs({...}) do
			self.messages[message] = message
		end
	end

	module.RegisterMessage = function(self, message, func)
		self.messages[message] = func or message
	end

	module.UnregisterMessage = function(self, message)
		self.messages[message] = nil
	end

	module.UnregisterMessages = function(self, ...)
		for _,message in pairs({...}) do
			self.messages[message] = nil
		end
	end

	module.UnregisterAllMessages = function(self)
		for msg,_ in pairs(self.messages) do
			self.messages[msg] = nil
		end
	end

	module.GetOptions = function()
		return nil
	end

	for k, v in pairs(module.defaults) do
		self.defaults.profile[k] = v
	end

	self.modules[name] = module

	return module
end

---------------------------

-- INIT

---------------------------

function Gladdy:DeleteUnknownOptions(tbl, refTbl, str)
	if str == nil then
		str = "Gladdy.db"
	end
	for k,v in pairs(tbl) do
		if refTbl[k] == nil then
			Gladdy:Debug("INFO", "SavedVariable deleted:", str .. "." .. k, "not found!")
			tbl[k] = nil
		else
			if type(v) ~= type(refTbl[k]) then
				Gladdy:Debug("INFO", "SavedVariable deleted:", str .. "." .. k, "type error!", "Expected", type(refTbl[k]), "but found", type(v))
				tbl[k] = nil
			elseif type(v) == "table" then
				Gladdy:DeleteUnknownOptions(v, refTbl[k], str .. "." .. k)
			end
		end
	end
end

local function CountArenaOpponentSpecs()
	if type(GetNumArenaOpponentSpecs) == "function" then
		local ok, count = pcall(GetNumArenaOpponentSpecs)
		if ok and type(count) == "number" and count > 0 then return count end
	end
	return 0
end

local function CountArenaOpponents()
	if type(GetNumArenaOpponents) == "function" then
		local ok, count = pcall(GetNumArenaOpponents)
		if ok and type(count) == "number" and count > 0 then return count end
	end
	return 0
end

function Gladdy:IsInArena()
	if C_PvP and type(C_PvP.IsMatchConsideredArena) == "function" then
		local ok, considered = pcall(C_PvP.IsMatchConsideredArena)
		if ok and considered then
			local active, complete = false, false
			if type(C_PvP.IsMatchActive) == "function" then
				local okA, value = pcall(C_PvP.IsMatchActive)
				active = okA and value or false
			end
			if type(C_PvP.IsMatchComplete) == "function" then
				local okC, value = pcall(C_PvP.IsMatchComplete)
				complete = okC and value or false
			end
			if active or complete then return true end
		end
	end
	local _, instanceType = IsInInstance()
	return instanceType == "arena"
end

function Gladdy:GetArenaBracket()
	local specs = CountArenaOpponentSpecs()
	if specs > 0 then return specs end
	local opponents = CountArenaOpponents()
	if opponents > 0 then return opponents end
	local maxQueues = (GetMaxBattlefieldID and GetMaxBattlefieldID()) or 3
	for i = 1, maxQueues do
		local status, _, teamSize = GetBattlefieldStatus(i)
		if status == "active" and type(teamSize) == "number" and teamSize > 0 then
			return teamSize
		end
	end
	local _, instanceType = IsInInstance()
	if instanceType == "arena" then
		return self.curBracket or 2
	end
	return nil
end

function Gladdy:RefreshArenaOpponents()
	local listener = self.modules and self.modules["EventListener"]
	if listener and listener.RefreshArenaOpponents then
		listener:RefreshArenaOpponents()
	end
end

function Gladdy:PixelPerfectScale(update)
	local physicalWidth, physicalHeight = GetPhysicalScreenSize()
	local perfectUIScale = 768.0/physicalHeight--768/select(2, strsplit("x",({ GetScreenResolutions()})[GetCurrentResolution()]))
	if self.db and self.db.pixelPerfect and self.frame then
		self.frame:SetIgnoreParentScale(true)
		self.frame:SetScale(perfectUIScale)
		--local adaptiveScale = (GetCVar("useUiScale") == "1" and 1.0 + perfectUIScale - GetCVar("UIScale") or perfectUIScale)
		--self.frame:SetScale(adaptiveScale)
		if update then
			self:UpdateFrame()
		end
	elseif self.frame then
		self.frame:SetScale(self.db.frameScale)
		self.frame:SetIgnoreParentScale(false)
	end
end

function Gladdy:OnInitialize()
	self.dbi = LibStub("AceDB-3.0"):New("GladdyXZ", self.defaults)
	self.dbi.RegisterCallback(self, "OnProfileChanged", "OnProfileChanged")
	self.dbi.RegisterCallback(self, "OnProfileCopied", "OnProfileChanged")
	self.dbi.RegisterCallback(self, "OnProfileReset", "OnProfileReset")
	self.db = self.dbi.profile

	-- Apply localization after loading settings
	self:ApplyLocalization()

	-- Initialize message handler table
	self.messageHandlers = {}

	self.LSM = LibStub("LibSharedMedia-3.0")
	self.LSM:Register("statusbar", "Gloss", "Interface\\AddOns\\Gladdy\\Images\\Gloss")
	self.LSM:Register("statusbar", "Smooth", "Interface\\AddOns\\Gladdy\\Images\\Smooth")
	self.LSM:Register("statusbar", "Minimalist", "Interface\\AddOns\\Gladdy\\Images\\Minimalist")
	self.LSM:Register("statusbar", "LiteStep", "Interface\\AddOns\\Gladdy\\Images\\LiteStep.tga")
	self.LSM:Register("statusbar", "Flat", "Interface\\AddOns\\Gladdy\\Images\\UI-StatusBar")
	self.LSM:Register("border", "Gladdy Tooltip round", "Interface\\AddOns\\Gladdy\\Images\\UI-Tooltip-Border_round_selfmade")
	self.LSM:Register("border", "Gladdy Tooltip squared", "Interface\\AddOns\\Gladdy\\Images\\UI-Tooltip-Border_square_selfmade")
	self.LSM:Register("border", "Border_Gloss", "Interface\\AddOns\\Gladdy\\Images\\Border_Gloss.tga")
	self.LSM:Register("border", "Border_squared_blp", "Interface\\AddOns\\Gladdy\\Images\\Border_squared_blp")
	self.LSM:Register("border", "Border_rounded_blp", "Interface\\AddOns\\Gladdy\\Images\\Border_rounded_blp")
	self.LSM:Register("font", "DorisPP", "Interface\\AddOns\\Gladdy\\Images\\DorisPP.TTF")
	self.LSM:Register("border", "Square Full White", "Interface\\AddOns\\Gladdy\\Images\\Square_FullWhite.tga")

	-- Reassign local L to point to Gladdy.L
	L = self.L

	-- Handle locale settings
	if self.db.locale ~= "auto" then
		-- Access the AceDBOptions-3.0 library
		local AceDBOptions = LibStub("AceDBOptions-3.0")
		if AceDBOptions then
			-- Ensure AceDBOptions.L exists before trying to use it
			if not AceDBOptions.L then
				AceDBOptions.L = {}
			end
				
			if self.db.locale == "enUS" then
				-- Force English localization for the options
				AceDBOptions.L.profiles = "Profiles"
				AceDBOptions.L.profiles_sub = "Manage Profiles"
				AceDBOptions.L.default = "Default"
				AceDBOptions.L.intro = "You can change the active database profile, so you can have different settings for every character."
				AceDBOptions.L.reset_desc = "Reset the current profile back to its default values."
				AceDBOptions.L.reset = "Reset Profile"
				AceDBOptions.L.reset_sub = "Reset the current profile to the default values."
				AceDBOptions.L.choose_desc = "You can either create a new profile by entering a name in the editbox, or choose one of the already existing profiles."
				AceDBOptions.L.new = "New"
				AceDBOptions.L.new_sub = "Create a new empty profile."
				AceDBOptions.L.choose = "Existing Profiles"
				AceDBOptions.L.choose_sub = "Select one of your currently available profiles."
				AceDBOptions.L.copy_desc = "Copy the settings from one existing profile into the currently active profile."
				AceDBOptions.L.copy = "Copy From"
				AceDBOptions.L.copy_sub = "Copy from another profile."
				AceDBOptions.L.delete_desc = "Delete existing and unused profiles from the database to save space, and cleanup the SavedVariables file."
				AceDBOptions.L.delete = "Delete a Profile"
				AceDBOptions.L.delete_sub = "Delete one of your currently available profiles."
				AceDBOptions.L.current = "Current Profile:"
				AceDBOptions.L.confirm_delete = "Are you sure you want to delete the selected profile?"
			elseif self.db.locale == "ruRU" then
				-- Force Russian localization
				AceDBOptions.L.profiles = "Профили"
				AceDBOptions.L.profiles_sub = "Управление профилями"
				AceDBOptions.L.default = "По умолчанию"
				AceDBOptions.L.intro = "Вы можете изменить активный профиль, таким образом у вас могут быть разные настройки для каждого персонажа."
				AceDBOptions.L.reset_desc = "Сбросить текущий профиль до значений по умолчанию."
				AceDBOptions.L.reset = "Сбросить профиль"
				AceDBOptions.L.reset_sub = "Сбросить текущий профиль до значений по умолчанию."
				AceDBOptions.L.choose_desc = "Вы можете создать новый профиль, введя название в поле ввода, или выбрать один из уже существующих профилей."
				AceDBOptions.L.new = "Новый"
				AceDBOptions.L.new_sub = "Создать новый пустой профиль."
				AceDBOptions.L.choose = "Существующие профили"
				AceDBOptions.L.choose_sub = "Выберите один из доступных профилей."
				AceDBOptions.L.copy_desc = "Скопировать настройки из другого профиля в текущий активный профиль."
				AceDBOptions.L.copy = "Копировать из"
				AceDBOptions.L.copy_sub = "Копировать из другого профиля."
				AceDBOptions.L.delete_desc = "Удалить существующие и неиспользуемые профили из базы данных для экономии места и очистки файла сохраненных переменных."
				AceDBOptions.L.delete = "Удалить профиль"
				AceDBOptions.L.delete_sub = "Удалить один из доступных профилей."
				AceDBOptions.L.current = "Текущий профиль:"
				AceDBOptions.L.confirm_delete = "Вы уверены, что хотите удалить выбранный профиль?"
			end
		end
	end

	self.testData = {
		["arena1"] = { name = "Swift", raceLoc = L["NightElf"], classLoc = L["Druid"], class = "DRUID", health = 67, healthMax = 100, power = 76, powerMax = 100, powerType = 1, testSpec = L["Restoration"], race = "NightElf" },
		["arena2"] = { name = "Vilden", raceLoc = L["Undead"], classLoc = L["Mage"], class = "MAGE", health = 99, healthMax = 100, power = 7833, powerMax = 10460, powerType = 0, testSpec = L["Frost"], race = "Scourge" },
		["arena3"] = { name = "Krymu", raceLoc = L["Human"], classLoc = L["Rogue"], class = "ROGUE", health = 10, healthMax = 100, power = 45, powerMax = 110, powerType = 3, testSpec = L["Subtlety"], race = "Human" },
		["arena4"] = { name = "Talmon", raceLoc = L["Human"], classLoc = L["Warlock"], class = "WARLOCK", health = 40, healthMax = 100, power = 9855, powerMax = 9855, powerType = 0, testSpec = L["Demonology"], race = "Human" },
		["arena5"] = { name = "Hydra", raceLoc = L["Undead"], classLoc = L["Priest"], class = "PRIEST", health = 70, healthMax = 100, power = 2515, powerMax = 10240, powerType = 0, testSpec = L["Discipline"], race = "Human" },
	}

	self.cooldownSpellIds = {}
	self.spellTextures = {}
	self.specBuffs = self:GetSpecBuffs()
	self.specSpells = self:GetSpecSpells()
	self.buttons = {}
	self.guids = {}
	self.curBracket = nil
	self.arenaJoined = nil
	self.curUnit = 1

	self:SetupOptions()

	for _, module in self:IterModules() do
		self:Call(module, "Initialize") -- B.E > A.E :D
	end
	if Gladdy.db.hideBlizzard == "always" then
		Gladdy:BlizzArenaSetAlpha(0)
	end
	if not self.db.newLayout then
		self:ToggleFrame(3)
		self:HideFrame()
	end
end

-- Function to apply localization based on selected language
function Gladdy:ApplyLocalization()
    local currentLocale = GetLocale()
    local userSelectedLocale = self.db and self.db.locale or "auto"
    
    local langToApply = "enUS"
    
    if userSelectedLocale == "enUS" then
        langToApply = "enUS"
        Gladdy:Debug("INFO", "Using English localization (forced)")
    elseif userSelectedLocale == "ruRU" then
        langToApply = "ruRU"
        Gladdy:Debug("INFO", "Using Russian localization (forced)")
    elseif userSelectedLocale == "auto" and currentLocale == "ruRU" then
        langToApply = "ruRU"
        Gladdy:Debug("INFO", "Using Russian localization (auto)")
    else
        langToApply = "enUS"
        Gladdy:Debug("INFO", "Using English localization (default)")
    end
    
    -- Apply localization
    self:ApplyLanguage(langToApply)
    
    -- Update the interface
    self:UpdateLocalization()
    
    Gladdy:Debug("INFO", "Localization applied", "Client locale:", currentLocale, "Selected locale:", userSelectedLocale)
end

-- Function to update localization based on db settings
function Gladdy:UpdateLocalization()
	if Gladdy.options then
		-- Update specific button texts
		if Gladdy.options.args.lock then
			Gladdy.options.args.lock.name = Gladdy.db.locked and L["Unlock frame"] or L["Lock frame"]
			Gladdy.options.args.lock.desc = L["Toggle if frame can be moved"]
		end
		if Gladdy.options.args.showMover then
			Gladdy.options.args.showMover.name = Gladdy.db.showMover and L["Hide Mover"] or L["Show Mover"]
			Gladdy.options.args.showMover.desc = L["Toggle to show Mover Frames"]
		end
		if Gladdy.options.args.test then
			Gladdy.options.args.test.name = L["Test"]
			Gladdy.options.args.test.desc = L["Show Test frames"]
		end
		
		-- Notify AceConfigRegistry of changes
		LibStub("AceConfigRegistry-3.0"):NotifyChange("Gladdy")
	end
end

function Gladdy:OnProfileReset()
	self.db = self.dbi.profile
	Gladdy:Debug("INFO", "OnProfileReset")
	
	-- Apply localization after resetting the profile
	self:ApplyLocalization()

	self:HideFrame()
	self:ToggleFrame(3)
	Gladdy.options.args.lock.name = Gladdy.db.locked and L["Unlock frame"] or L["Lock frame"]
	Gladdy.options.args.showMover.name = Gladdy.db.showMover and L["Hide Mover"] or L["Show Mover"]
	LibStub("AceConfigRegistry-3.0"):NotifyChange("Gladdy")
end

function Gladdy:OnProfileChanged()
	self.db = self.dbi.profile
	
	-- Apply localization after changing the profile
	self:ApplyLocalization()
	
	self:HideFrame()
	self:ToggleFrame(3)
	Gladdy.options.args.lock.name = Gladdy.db.locked and L["Unlock frame"] or L["Lock frame"]
	Gladdy.options.args.showMover.name = Gladdy.db.showMover and L["Hide Mover"] or L["Show Mover"]
	LibStub("AceConfigRegistry-3.0"):NotifyChange("Gladdy")
end

function Gladdy:OnEnable()
	self:RegisterEvent("UPDATE_BATTLEFIELD_STATUS")
	self:RegisterEvent("PLAYER_ENTERING_WORLD")
	self:RegisterEvent("PLAYER_REGEN_ENABLED")
	self:RegisterEvent("ARENA_PREP_OPPONENT_SPECIALIZATIONS")
	self:RegisterEvent("PVP_MATCH_STATE_CHANGED")

	if (IsAddOnLoaded("Clique")) then
		for i = 1, 5 do
			self:CreateButton(i)
		end

		ClickCastFrames = ClickCastFrames or {}
		ClickCastFrames[self.buttons.arena1.secure] = true
		ClickCastFrames[self.buttons.arena2.secure] = true
		ClickCastFrames[self.buttons.arena3.secure] = true
		ClickCastFrames[self.buttons.arena4.secure] = true
		ClickCastFrames[self.buttons.arena5.secure] = true
	end

	if (not self.db.locked and self.db.x == 0 and self.db.y == 0) then
		self:Print(L["Welcome to Gladdy!"])
		self:Print(L["First run has been detected, displaying test frame."])
		self:Print(L["If this is not your first run please lock or move the frame to prevent this from happening."])
		self:Print(L["Valid slash commands are:"])
		self:Print("/gladdy ui")
		self:Print("/gladdy test")
		self:Print("/gladdy test [1-5]")
		self:Print("/gladdy hide")
		self:Print("/gladdy reset")
		self:Print("/gladdy debug")
		self:Print("/gladdy debug [error|warn|info]")

		self:HideFrame()
		self:ToggleFrame(3)
		self.showConfig = true
	end
end

function Gladdy:GetIconStyles()
	return {
        ["Interface\\AddOns\\Gladdy\\Images\\Border_rounded_blp"] = L["Gladdy Tooltip round"],
        ["Interface\\AddOns\\Gladdy\\Images\\Border_squared_blp"] = L["Gladdy Tooltip squared"],
        ["Interface\\AddOns\\Gladdy\\Images\\Border_Gloss"] = L["Gloss (black border)"],
		["None"] = L["None"],
	}
end

---------------------------

-- TEST

---------------------------

function Gladdy:Test()
	self.frame.testing = true
	if self.curBracket then
		for i = 1, self.curBracket do
			local unit = "arena" .. i
			if (not self.buttons[unit]) then
				self:CreateButton(i)
			end
			local button = self.buttons[unit]

			for k, v in pairs(self.testData[unit]) do
				button[k] = v
			end

			for _, module in self:IterModules() do
				self:Call(module, "Test", unit)
			end

			button:SetAlpha(1)
		end
		for _, module in self:IterModules() do
			self:Call(module, "TestOnce")
		end
	end
end

---------------------------

-- EVENT HANDLING

---------------------------

function Gladdy:PLAYER_ENTERING_WORLD()
	if self.showConfig then
		pcall(function()
			local dialog = LibStub("AceConfigDialog-3.0")
			dialog:Open("Gladdy", nil, dialog:SelectGroup("Gladdy", "XiconProfiles"))
		end)
		self.showConfig = nil
	end
	if self:IsInArena() then
		self:JoinedArena(self:GetArenaBracket())
	elseif self.frame and not self.frame.testing and (self.frame:IsVisible() or self.curBracket) then
		self:Reset()
		self:HideFrame()
	end
end

function Gladdy:UPDATE_BATTLEFIELD_STATUS(_, index)
	local status, _, teamSize = GetBattlefieldStatus(index or 1)
	local _, instanceType = IsInInstance()
	Gladdy:Debug("INFO", "UPDATE_BATTLEFIELD_STATUS", instanceType, status, teamSize)
	if status == "active" and (instanceType == "arena" or self:IsInArena() or CountArenaOpponents() > 0 or CountArenaOpponentSpecs() > 0) then
		local bracket = (type(teamSize) == "number" and teamSize > 0) and teamSize or self:GetArenaBracket()
		if bracket and bracket > 0 then
			self:JoinedArena(bracket)
		end
	end
end

function Gladdy:ARENA_PREP_OPPONENT_SPECIALIZATIONS()
	if self:IsInArena() then
		local bracket = self:GetArenaBracket() or self.curBracket
		if bracket and bracket > 0 then
			self:JoinedArena(bracket)
		end
		self:RefreshArenaOpponents()
	end
end

function Gladdy:PVP_MATCH_STATE_CHANGED()
	if self:IsInArena() then
		if not self.arenaJoined then
			self:JoinedArena(self:GetArenaBracket())
		else
			self:RefreshArenaOpponents()
		end
	elseif self.frame and self.frame:IsVisible() and not self.frame.testing then
		self:Reset()
		self:HideFrame()
	end
end

function Gladdy:PLAYER_REGEN_ENABLED()
	if self.showFrame then
		self.showFrame = nil
		if self.startTest then
			self.startTest = nil
			self:UpdateFrame()
			self:Test()
			self.frame:Show()
		else
			local bracket = self.pendingBracket or self.curBracket or self:GetArenaBracket()
			self.pendingBracket = nil
			self.arenaJoined = nil
			self:JoinedArena(bracket)
		end
	end
	if self.hideFrame then
		self.hideFrame = nil
		self:Reset()
		if self.frame then self.frame:Hide() end
	end
end

---------------------------

-- RESET FUNCTIONS (ARENA LEAVE)

---------------------------

function Gladdy:Reset()
	if type(self.guids) == "table" then
		for k,_ in pairs(self.guids) do
			self.guids[k] = nil
		end
	end
	self.guids = {}
	self.curBracket = nil
	self.curUnit = 1

	for _, module in self:IterModules() do
		self:Call(module, "Reset")
	end

	for unit in pairs(self.buttons) do
		self:ResetUnit(unit)
	end
	if Gladdy.db.hideBlizzard == "never" or Gladdy.db.hideBlizzard == "arena" then
		Gladdy:BlizzArenaSetAlpha(1)
	end
end

function Gladdy:ResetUnit(unit)
	local button = self.buttons[unit]
	if (not button) then
		return
	end

	button:SetAlpha(0)
	self:ResetButton(unit)

	for _, module in self:IterModules() do
		self:Call(module, "ResetUnit", unit)
	end
end

function Gladdy:ResetButton(unit)
	local button = self.buttons[unit]
	if (not button) then
		return
	end
	for k1, v1 in pairs(self.BUTTON_DEFAULTS) do
		if (type(v1) == "string") then
			button[k1] = nil
		elseif (type(v1) == "number") then
			button[k1] = 0
		elseif (type(v1) == "table") then
			button[k1] = {}
		elseif (type(v1) == "boolean") then
			button[k1] = false
		end
	end
end

---------------------------

-- ARENA JOINED

---------------------------

function Gladdy:JoinedArena(bracket)
	bracket = bracket or self:GetArenaBracket()
	if not bracket or bracket <= 0 then return end

	if self.arenaJoined and self.curBracket == bracket and self.frame and self.frame:IsShown() then
		for i = 1, bracket do
			if not self.buttons["arena" .. i] then
				if not InCombatLockdown() then self:CreateButton(i) end
			end
		end
		self:RefreshArenaOpponents()
		return
	end

	if InCombatLockdown() then
		self.pendingBracket = bracket
		self.curBracket = bracket
		self.showFrame = true
		return
	end

	if self.frame and self.frame.testing then
		self:Reset()
	end

	self.curBracket = bracket
	for i = 1, bracket do
		if not self.buttons["arena" .. i] then
			self:CreateButton(i)
		end
	end

	self.arenaJoined = true
	self.frame.testing = nil
	self:UpdateFrame()
	self.frame:Show()
	self:SendMessage("JOINED_ARENA")

	for i = 1, self.curBracket do
		local button = self.buttons["arena" .. i]
		if button then button:SetAlpha(1) end
	end

	if self.db.hideBlizzard == "arena" or self.db.hideBlizzard == "always" then
		self:BlizzArenaSetAlpha(0)
	end
	self:RefreshArenaOpponents()
end

---------------------------

-- BLIZZARD FRAMES

---------------------------

function Gladdy:BlizzArenaSetAlpha(alpha)
	self.blizzArenaHidden = (alpha == 0)
	self.blizzArenaState = self.blizzArenaState or {}

	local prepFrame = _G["ArenaPrepFrames"]
	local enemyFrame = _G["ArenaEnemyFrames"]
	local compactFrame = _G["CompactArenaFrame"]
	local compactTitle = _G["CompactArenaFrameTitle"]
	if enemyFrame == compactFrame then enemyFrame = nil end
	if compactTitle and compactFrame and compactTitle:GetParent() == compactFrame then compactTitle = nil end

	local function SetFrameHidden(frame, hidden)
		if not frame then return end
		local state = self.blizzArenaState[frame]
		if hidden then
			if not state then
				state = {
					alpha = frame:GetAlpha(),
					mouse = frame.IsMouseEnabled and frame:IsMouseEnabled() or nil,
				}
				self.blizzArenaState[frame] = state
			end
			pcall(frame.SetAlpha, frame, 0)
			if frame.EnableMouse then pcall(frame.EnableMouse, frame, false) end
		elseif state then
			pcall(frame.SetAlpha, frame, state.alpha or 1)
			if state.mouse ~= nil and frame.EnableMouse then
				pcall(frame.EnableMouse, frame, state.mouse)
			end
			self.blizzArenaState[frame] = nil
		end
	end

	local function HideCompactArenaFrame()
		if not compactFrame or not self.blizzArenaHidden then return end
		if InCombatLockdown() then
			-- CompactArenaFrame is an EditMode system: HideBase() is protected in combat.
			-- Keep it invisible and non-clickable without calling the protected Hide().
			if compactFrame.SetAlpha then pcall(compactFrame.SetAlpha, compactFrame, 0) end
			if compactFrame.EnableMouse then pcall(compactFrame.EnableMouse, compactFrame, false) end
			return
		end
		local ok = pcall(compactFrame.Hide, compactFrame)
		if not ok then
			if compactFrame.SetAlpha then pcall(compactFrame.SetAlpha, compactFrame, 0) end
			if compactFrame.EnableMouse then pcall(compactFrame.EnableMouse, compactFrame, false) end
		end
	end

	if compactFrame and not self.blizzArenaHooked then
		self.blizzArenaHooked = true
		if compactFrame.HookScript then
			compactFrame:HookScript("OnShow", function()
				if self.blizzArenaHidden then HideCompactArenaFrame() end
			end)
		end
		if hooksecurefunc and type(compactFrame.UpdateVisibility) == "function" then
			hooksecurefunc(compactFrame, "UpdateVisibility", function()
				if self.blizzArenaHidden then HideCompactArenaFrame() end
			end)
		end
		if hooksecurefunc and type(compactFrame.RefreshMembers) == "function" then
			hooksecurefunc(compactFrame, "RefreshMembers", function()
				if self.blizzArenaHidden then HideCompactArenaFrame() end
			end)
		end
		if compactFrame.memberUnitFrames then
			for _, member in ipairs(compactFrame.memberUnitFrames) do
				if member.HookScript then
					member:HookScript("OnShow", function()
						if self.blizzArenaHidden then HideCompactArenaFrame() end
					end)
				end
			end
		end
	end
	if prepFrame and not self.blizzArenaPrepHooked then
		self.blizzArenaPrepHooked = true
		if prepFrame.HookScript then
			prepFrame:HookScript("OnShow", function(f)
				if self.blizzArenaHidden then pcall(f.SetAlpha, f, 0) end
			end)
		end
	end

	local hidden = self.blizzArenaHidden
	SetFrameHidden(prepFrame, hidden)
	SetFrameHidden(enemyFrame, hidden)
	SetFrameHidden(compactTitle, hidden)
	if compactFrame then
		SetFrameHidden(compactFrame, hidden)
		if hidden then
			HideCompactArenaFrame()
		elseif type(compactFrame.UpdateVisibility) == "function" then
			pcall(compactFrame.UpdateVisibility, compactFrame)
		end
	end
end

---------------------------

-- FONT/STATUSBAR/BORDER

---------------------------

local defaults = {["statusbar"] = "Smooth", ["border"] = "Gladdy Tooltip round", ["font"] = "DorisPP"}

local lastWarning = {}
function Gladdy:SMFetch(lsmType, key)
    local styleValue = Gladdy.db[key]
    if not styleValue then
        return self.LSM:Fetch(lsmType, defaults[lsmType])
    end

    -- Check if this is a direct path (starting with "Interface\")
    if type(styleValue) == "string" and styleValue:find("^Interface\\") then
        -- Try to find the registered name for this path
        for _, name in pairs(self.LSM:List(lsmType)) do
            if self.LSM:Fetch(lsmType, name) == styleValue then
                return styleValue -- Return the direct path
            end
        end

        -- If we reach here, we need to register the texture path
        local baseName = styleValue:match("([^\\]+)%.%w+$") or "CustomBorder"
        self.LSM:Register(lsmType, baseName, styleValue)
        return styleValue
    end

    -- Normal LSM lookup
    local smMediaType = self.LSM:Fetch(lsmType, styleValue)
    if (smMediaType == nil and styleValue ~= "None") then
        local fallback = defaults[lsmType]
        if not lastWarning[key] or GetTime() - lastWarning[key] > 120 then
            lastWarning[key] = GetTime()
            Gladdy:Debug("WARN", "SMFetch", "missing media", lsmType, styleValue, "for", key, "- using", fallback)
        end
        -- Migrate stale/unknown profile values to the working default so the warning does not repeat.
        if Gladdy.db and fallback then
            Gladdy.db[key] = fallback
        end
        return self.LSM:Fetch(lsmType, fallback)
    end
    return smMediaType
end