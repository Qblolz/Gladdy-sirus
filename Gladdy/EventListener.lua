local select, string_gsub, tostring, pairs, ipairs = select, string.gsub, tostring, pairs, ipairs
local wipe = wipe
local unpack = unpack

local AURA_TYPE_DEBUFF = "DEBUFF"
local AURA_TYPE_BUFF = "BUFF"

local COMBATLOG_OBJECT_REACTION_HOSTILE	= COMBATLOG_OBJECT_REACTION_HOSTILE
local COMBATLOG_OBJECT_AFFILIATION_MINE = COMBATLOG_OBJECT_AFFILIATION_MINE

local UnitName, UnitAura, UnitRace, UnitClass, UnitGUID, UnitIsUnit, UnitExists = UnitName, UnitAura, UnitRace, UnitClass, UnitGUID, UnitIsUnit, UnitExists
local UnitCastingInfo, UnitChannelInfo = UnitCastingInfo, UnitChannelInfo
local GetSpellInfo = GetSpellInfo
local GetTime = GetTime

local Gladdy = LibStub("Gladdy")
local L = Gladdy.L
local Cooldowns = Gladdy.modules["Cooldowns"]
local Diminishings = Gladdy.modules["Diminishings"]

local PVP_TRINKET, NS, EM, POM, FD

local EventListener = Gladdy:NewModule("EventListener", 101, {
	test = true,
})

function EventListener:Initialize()
	self:RegisterMessage("JOINED_ARENA")
end

function EventListener.OnEvent(self, event, ...)
	local handler = self[event]
	if handler then
		handler(self, ...)
	end
end

function EventListener:Reset()
	self:UnregisterAllEvents()
	self:SetScript("OnEvent", nil)
end

local SPEC_ID_TO_NAME = {
	[62] = "Arcane", [63] = "Fire", [64] = "Frost",
	[65] = "Holy", [66] = "Protection", [70] = "Retribution", [71] = "Arms", [72] = "Fury", [73] = "Protection",
	[102] = "Balance", [103] = "Feral", [104] = "Guardian", [105] = "Restoration",
	[250] = "Blood", [251] = "Frost", [252] = "Unholy",
	[253] = "Beast Mastery", [254] = "Marksmanship", [255] = "Survival",
	[256] = "Discipline", [257] = "Holy", [258] = "Shadow",
	[259] = "Assassination", [260] = "Combat", [261] = "Subtlety",
	[262] = "Elemental", [263] = "Enhancement", [264] = "Restoration",
	[265] = "Affliction", [266] = "Demonology", [267] = "Destruction",
	[268] = "Brewmaster", [269] = "Windwalker", [270] = "Mistweaver",
}

local function ResolveArenaSpec(specID)
	local specName, specIcon, role, class
	if type(GetSpecializationInfoByID) == "function" then
		local ok, _, name, _, icon, _, specRole, specClass = pcall(GetSpecializationInfoByID, specID)
		if ok then
			specName, specIcon, role, class = name, icon, specRole, specClass
			if class then class = string.upper(class) end
		end
	end
	local english = SPEC_ID_TO_NAME[specID]
	if english then
		specName = L[english] or english
	elseif specName then
		specName = L[specName] or specName
	end
	return specName, specIcon, role, class
end

function EventListener:ApplyArenaSpec(unit)
	local button = Gladdy.buttons[unit]
	if not button then return end
	local index = tonumber(tostring(unit):match("arena(%d+)"))
	if not index or type(GetArenaOpponentSpec) ~= "function" then return end
	local ok, specID = pcall(GetArenaOpponentSpec, index)
	specID = ok and tonumber(specID)
	if not specID or specID <= 0 then return end

	local specName, specIcon, role, class = ResolveArenaSpec(specID)
	local changedSpec = specName and button.spec ~= specName

	if class then
		button.class = class
		button.classLoc = (LOCALIZED_CLASS_NAMES_MALE and LOCALIZED_CLASS_NAMES_MALE[class]) or class
	end
	button.specID = specID
	button.specIcon = specIcon
	button.specRole = role

	if specName then
		button.spec = specName
		if changedSpec then
			Gladdy:SendMessage("UNIT_SPEC", unit, specName)
		end
	end
end

function EventListener:RefreshArenaOpponents()
	if not Gladdy.buttons then return end
	for i = 1, (Gladdy.curBracket or 5) do
		local unit = "arena" .. i
		if Gladdy.buttons[unit] then
			self:ApplyArenaSpec(unit)
			Gladdy:SpotEnemy(unit, true)
		end
		local petUnit = "arenapet" .. i
		if UnitExists(petUnit) then
			Gladdy:SendMessage("PET_SPOTTED", petUnit)
		end
	end
end

function EventListener:JOINED_ARENA()
	self:SetScript("OnEvent", EventListener.OnEvent)

	local events = {
		"COMBAT_LOG_EVENT_UNFILTERED",
		"ARENA_OPPONENT_UPDATE",
		"ARENA_PREP_OPPONENT_SPECIALIZATIONS",
		"UNIT_AURA",
		"UNIT_SPELLCAST_START",
		"UNIT_SPELLCAST_CHANNEL_START",
		"UNIT_SPELLCAST_SUCCEEDED",
	}
	for _, event in ipairs(events) do
		self:RegisterEvent(event)
	end

	for i = 1, (Gladdy.curBracket or 5) do
		local unit = "arena" .. i
		local button = Gladdy.buttons[unit]
		if button then
			button.auras = {}
			button.lastAuras = {}
		end
		self:ApplyArenaSpec(unit)
		if UnitExists(unit) then
			Gladdy:SpotEnemy(unit, true)
		elseif button and button.class then
			Gladdy:SendMessage("ENEMY_SPOTTED", unit)
		end
		local petUnit = "arenapet" .. i
		if UnitExists(petUnit) then
			Gladdy:SendMessage("PET_SPOTTED", petUnit)
		end
	end
end

function EventListener:ARENA_PREP_OPPONENT_SPECIALIZATIONS()
	for i = 1, (Gladdy.curBracket or 5) do
		local button = Gladdy.buttons["arena" .. i]
		if button then
			button.spec = nil
			button.specID = nil
		end
	end
	self:RefreshArenaOpponents()
end

function Gladdy:SpotEnemy(unit, auraScan)
	local button = self.buttons[unit]
	if not unit or not button then
		return
	end

	if not button.class or not button.spec then
		EventListener:ApplyArenaSpec(unit)
	end

	if UnitExists(unit) then
		button.raceLoc, button.race = UnitRace(unit)
		local classLoc, class = UnitClass(unit)
		if class then
			button.classLoc, button.class = classLoc, class
		end
		button.name = UnitName(unit)
		local guid = UnitGUID(unit)
		if guid then
			Gladdy.guids[guid] = unit
		end
		button.constellation = EventListener:detectConstellation(unit) or button.constellation
	end

	if button.class then
		Gladdy:Debug("INFO", "SpotEnemy", "ENEMY_SPOTTED", unit)
		Gladdy:SendMessage("ENEMY_SPOTTED", unit)
	end

	if auraScan and not button.spec then
		Gladdy:SendMessage("AURA_FADE", unit, AURA_TYPE_BUFF)
		for n = 1, 40 do
			local spellName, rank, texture, count, dispelType, duration, expirationTime, unitCaster, _, _, spellID = UnitAura(unit, n, "HELPFUL")
			if not spellName then
				Gladdy:SendMessage("AURA_GAIN_LIMIT", unit, AURA_TYPE_BUFF, n - 1)
				break
			end
			if Gladdy.exceptionNames[spellID] then
				spellName = Gladdy.exceptionNames[spellID]
			end
			if not button.constellation then
				button.constellation = EventListener:detectConstellation(unit)
			end
			if Gladdy.specBuffs and Gladdy.specBuffs[spellName] and unitCaster then
				local unitPet = string_gsub(unit, "%d$", "pet%1")
				if UnitIsUnit(unit, unitCaster) or UnitIsUnit(unitPet, unitCaster) then
					EventListener:DetectSpec(unit, Gladdy.specBuffs[spellName])
				end
			end
			if Gladdy.cooldownBuffs and Gladdy.cooldownBuffs[spellName] and unitCaster then
				for arenaUnit, v in pairs(self.buttons) do
					if UnitIsUnit(arenaUnit, unitCaster) then
						Cooldowns:CooldownUsed(arenaUnit, v.class, Gladdy.cooldownBuffs[spellName].spellId, Gladdy.cooldownBuffs[spellName].cd(expirationTime - GetTime()))
					end
				end
			end
			Gladdy:SendMessage("AURA_GAIN", unit, AURA_TYPE_BUFF, spellID, spellName, texture, duration, expirationTime, count, dispelType, n, unitCaster)
		end
	end
end

function EventListener:COMBAT_LOG_EVENT_UNFILTERED(...)
	local _, subEvent, _, sourceGUID, sourceName, sourceFlags, _, destGUID, destName, destFlags, _, spellID, spellName, spellSchool, extraSpellId, extraSpellName, extraSpellSchool = ...

	if type(subEvent) ~= "string" then return end

	if Gladdy.exceptionNames[spellID] then
		spellName = Gladdy.exceptionNames[spellID]
	end

	local srcUnit = Gladdy:GetArenaUnitByGUID(sourceGUID)
	local destUnit = Gladdy:GetArenaUnitByGUID(destGUID)

	if subEvent == "SPELL_AURA_APPLIED" and spellID == 34709 then
		local st = Gladdy.modules["Shadowsight Timer"]
		if st and st.AURA_GAIN then
			st:AURA_GAIN(nil, nil, 34709)
		end
	end

	if destUnit and Gladdy.buttons[destUnit] then
		if Gladdy.db.drEnabled then
			if subEvent == "SPELL_AURA_APPLIED" or subEvent == "SPELL_AURA_REFRESH" then
				Diminishings:AuraGain(destUnit, spellID)
			elseif subEvent == "SPELL_AURA_REMOVED" then
				Diminishings:AuraFade(destUnit, spellID)
			end
		end

		if subEvent == "UNIT_DIED" or subEvent == "PARTY_KILL" or subEvent == "SPELL_INSTAKILL" then
			if not Gladdy:isFeignDeath(destUnit) then
				Gladdy:SendMessage("UNIT_DEATH", destUnit)
			end
		end

		if not Gladdy.buttons[destUnit].class or not Gladdy.buttons[destUnit].race then
			Gladdy:SpotEnemy(destUnit, true)
		end

		if subEvent == "SPELL_INTERRUPT" then
			Gladdy:SendMessage("SPELL_INTERRUPT", destUnit, spellID, spellName, spellSchool, extraSpellId, extraSpellName, extraSpellSchool)
		end
	end

	if srcUnit and Gladdy.buttons[srcUnit] then
		local srcButton = Gladdy.buttons[srcUnit]
		if not srcButton.class or not srcButton.race or not srcButton.spec then
			Gladdy:SpotEnemy(srcUnit, true)
		end

		if not srcButton.spec and Gladdy.specSpells and Gladdy.specSpells[spellName] then
			self:DetectSpec(srcUnit, Gladdy.specSpells[spellName])
		end

		if subEvent == "SPELL_CAST_SUCCESS" or subEvent == "SPELL_MISSED" then
			if Gladdy.db.cooldown and Cooldowns.cooldownSpellIds and Cooldowns.cooldownSpellIds[spellName] then
				local canonical = Cooldowns.cooldownSpellIds[spellName]
				if spellID == 16188 or spellID == 17116 then
					canonical = spellID
				end
				if Gladdy.db.cooldownCooldowns and Gladdy.db.cooldownCooldowns[tostring(canonical)] then
					local unitClass
					local cooldownList = Gladdy:GetCooldownList()
					if cooldownList and srcButton.class and cooldownList[srcButton.class] and cooldownList[srcButton.class][canonical] then
						unitClass = srcButton.class
					else
						unitClass = srcButton.race
					end
					if unitClass and spellID ~= 16188 and spellID ~= 17116 and spellID ~= 16166 and spellID ~= 12043 and spellID ~= 5384 then
						Cooldowns:CooldownUsed(srcUnit, unitClass, canonical)
					end
				end
			end

			if spellID == 42292 then
				Gladdy:SendMessage("TRINKET_USED", srcUnit)
			end

			local constellation = srcButton.constellation
			if constellation and (constellation.id == spellID or (constellation.alt and constellation.alt[tostring(spellID)])) then
				Gladdy:SendMessage("RACIAL_USED", srcUnit)
			end
		end

		if subEvent == "SPELL_AURA_REMOVED" and (spellID == 16188 or spellID == 17116 or spellID == 16166 or spellID == 12043) and srcButton.class then
			Cooldowns:CooldownUsed(srcUnit, srcButton.class, spellID)
		end

		if subEvent == "SPELL_AURA_REMOVED" and Gladdy.db.cooldown and Cooldowns.cooldownSpellIds and Cooldowns.cooldownSpellIds[spellName] then
			local unit = Gladdy:GetArenaUnit(srcUnit, true)
			local canonical = Cooldowns.cooldownSpellIds[spellName]
			if spellID == 16188 or spellID == 17116 then
				canonical = spellID
			end
			if unit then
				Cooldowns:AURA_FADE(unit, canonical)
			end
		end
	end

	if subEvent == "SPELL_AURA_APPLIED" and sourceFlags and (spellID == 51514 or spellID == 17928) then
		local sourceIsHostile = bit.band(sourceFlags, COMBATLOG_OBJECT_REACTION_HOSTILE) == COMBATLOG_OBJECT_REACTION_HOSTILE
		if sourceIsHostile and srcUnit and Gladdy.buttons[srcUnit] and Gladdy.buttons[srcUnit].class then
			Cooldowns:CooldownUsed(srcUnit, Gladdy.buttons[srcUnit].class, spellID)
		end
	end
end

function EventListener:ARENA_OPPONENT_UPDATE(unitToken, updateReason)
	local unit = Gladdy:GetArenaUnit(unitToken) or unitToken
	local petId = type(unit) == "string" and unit:match("^arenapet(%d+)$")
	local arenaId = type(unit) == "string" and unit:match("^arena(%d+)$")
	local arenaUnit = arenaId and unit or nil
	local petUnit = petId and unit or (arenaId and ("arenapet" .. arenaId)) or nil
	local button = arenaUnit and Gladdy.buttons[arenaUnit] or nil
	local pets = Gladdy.modules["Pets"]
	local pet = petUnit and pets and pets.frames and pets.frames[petUnit] or nil
	if not button and not pet then
		return
	end

	if updateReason == "seen" then
		if button then
			button.stealthed = false
			Gladdy:SendMessage("ENEMY_STEALTH", arenaUnit, false)
			if not button.class or not button.race or not button.spec then
				Gladdy:SpotEnemy(arenaUnit, true)
			end
		end
		if pet then
			Gladdy:SendMessage("PET_SPOTTED", petUnit)
		end
	elseif updateReason == "unseen" then
		if button then
			button.stealthed = true
			Gladdy:SendMessage("ENEMY_STEALTH", arenaUnit, true)
		end
		if pet then
			Gladdy:SendMessage("PET_STEALTH", petUnit)
		end
	elseif updateReason == "destroyed" or updateReason == "cleared" then
		if button then
			Gladdy:SendMessage("UNIT_DESTROYED", arenaUnit)
		end
		if pet then
			Gladdy:SendMessage("PET_DESTROYED", petUnit)
		end
	end
end

Gladdy.cooldownBuffs = {
	[GetSpellInfo(6346)] = { cd = function(expTime) -- 180s uptime == cd
		return expTime
	end, spellId = 6346 }, -- Fear Ward
	[GetSpellInfo(11305)] = { cd = function(expTime) -- 15s uptime
		return 300 - (15 - expTime)
	end, spellId = 11305 }, -- Sprint
	[36554] = { cd = function(expTime) -- 3s uptime
		return 30 - (3 - expTime)
	end, spellId = 36554 }, -- Shadowstep speed buff
	[36563] = { cd = function(expTime) -- 10s uptime
		return 30 - (10 - expTime)
	end, spellId = 36554 }, -- Shadowstep dmg buff
	[GetSpellInfo(26889)] = { cd = function(expTime) -- 3s uptime
		return 180 - (10 - expTime)
	end, spellId = 26889 }, -- Vanish
	racials = {
		[GetSpellInfo(20600)] = { cd = function(expTime) -- 20s uptime
			return GetTime() - (20 - expTime)
		end, spellId = 20600 }, -- Perception
	}
}
--[[
/run local f,sn,dt for i=1,2 do f=(i==1 and "HELPFUL"or"HARMFUL")for n=1,30 do sn,_,_,dt=UnitAura("player",n,f) if(not sn)then break end print(sn,dt,dt and dt:len())end end
--]]
function EventListener:UNIT_AURA(unit)
	local button = Gladdy.buttons[unit]
	if not button then return end
	if not button.auras then button.auras = {} end
	button.auras = {}
	if not button.lastAuras then button.lastAuras = {} end

	Gladdy:SendMessage("AURA_FADE", unit, AURA_TYPE_BUFF)
	Gladdy:SendMessage("AURA_FADE", unit, AURA_TYPE_DEBUFF)

	for i = 1, 2 do
		if not button.class or not button.race then
			Gladdy:SpotEnemy(unit, false)
		end
		local filter = (i == 1 and "HELPFUL" or "HARMFUL")
		local auraType = (i == 1 and AURA_TYPE_BUFF or AURA_TYPE_DEBUFF)

		for n = 1, 40 do
			local spellName, rank, texture, count, dispelType, duration, expirationTime, unitCaster, _, shouldConsolidate, spellID = UnitAura(unit, n, filter)
			if not spellID then
				Gladdy:SendMessage("AURA_GAIN_LIMIT", unit, auraType, n - 1)
				break
			end
			if Gladdy.exceptionNames[spellID] then
				spellName = Gladdy.exceptionNames[spellID]
			end
			if not button.constellation then
				button.constellation = EventListener:detectConstellation(unit)
				if button.class then
					Gladdy:SendMessage("ENEMY_SPOTTED", unit)
				end
			end
			button.auras[spellID] = { auraType, spellID, spellName, texture, duration, expirationTime, count, dispelType }

			if not button.spec and Gladdy.specBuffs and Gladdy.specBuffs[spellName] and unitCaster then
				local unitPet = string_gsub(unit, "%d$", "pet%1")
				if UnitIsUnit(unit, unitCaster) or UnitIsUnit(unitPet, unitCaster) then
					self:DetectSpec(unit, Gladdy.specBuffs[spellName])
				end
			end

			if Gladdy.cooldownBuffs and (Gladdy.cooldownBuffs[spellName] or Gladdy.cooldownBuffs[spellID]) and unitCaster and not (button.lastAuras and button.lastAuras[spellID]) then
				local cooldownBuff = Gladdy.cooldownBuffs[spellID] or Gladdy.cooldownBuffs[spellName]
				for arenaUnit, v in pairs(Gladdy.buttons) do
					if UnitIsUnit(arenaUnit, unitCaster) then
						Cooldowns:CooldownUsed(arenaUnit, v.class, cooldownBuff.spellId, cooldownBuff.cd(expirationTime - GetTime()))
					end
				end
			end

			if Gladdy.cooldownBuffs and Gladdy.cooldownBuffs.racials and Gladdy.cooldownBuffs.racials[spellName] then
				Gladdy:SendMessage("RACIAL_USED", unit)
			end

			Gladdy:SendMessage("AURA_GAIN", unit, auraType, spellID, spellName, texture, duration, expirationTime, count, dispelType, n, unitCaster)
		end
	end

	for spellID, v in pairs(button.lastAuras) do
		if not button.auras[spellID] then
			if Gladdy.db.cooldown and Cooldowns.cooldownSpellIds and Cooldowns.cooldownSpellIds[v[3]] then
				local canonical = Cooldowns.cooldownSpellIds[v[3]]
				if spellID == 16188 or spellID == 17116 then
					canonical = spellID
				end
				Cooldowns:AURA_FADE(unit, canonical)
				if spellID == 5384 and button.class then
					Cooldowns:CooldownUsed(unit, button.class, 5384)
				end
			end
		end
	end

	button.lastAuras = Gladdy:DeepCopy(button.auras)
end

function EventListener:UNIT_SPELLCAST_START(unit)
	local button = Gladdy.buttons[unit]
	if not button then return end
	local spellName = UnitCastingInfo(unit)
	if spellName and Gladdy.specSpells and Gladdy.specSpells[spellName] and not button.spec then
		self:DetectSpec(unit, Gladdy.specSpells[spellName])
	end
end

function EventListener:UNIT_SPELLCAST_CHANNEL_START(unit)
	local button = Gladdy.buttons[unit]
	if not button then return end
	local spellName = UnitChannelInfo(unit)
	if spellName and Gladdy.specSpells and Gladdy.specSpells[spellName] and not button.spec then
		self:DetectSpec(unit, Gladdy.specSpells[spellName])
	end
end

function EventListener:UNIT_SPELLCAST_SUCCEEDED(...)
	local unit, castGUID, spellID = ...
	if type(spellID) ~= "number" and type(castGUID) == "number" then
		spellID = castGUID
	end
	if type(spellID) ~= "number" then return end

	unit = Gladdy:GetArenaUnit(unit, true) or unit
	local button = Gladdy.buttons[unit]
	if not button then return end

	local spellName = select(1, GetSpellInfo(spellID))
	if spellName and button.spec == nil and Gladdy.specSpells and Gladdy.specSpells[spellName] then
		self:DetectSpec(unit, Gladdy.specSpells[spellName])
	end

	if spellID == 42292 then
		Gladdy:SendMessage("TRINKET_USED", unit)
	end

	local constellation = button.constellation
	if constellation and (constellation.id == spellID or (constellation.alt and constellation.alt[tostring(spellID)])) then
		Gladdy:SendMessage("RACIAL_USED", unit)
	end

	local canonical = spellID
	if Cooldowns.cooldownSpellIds and spellName and Cooldowns.cooldownSpellIds[spellName] then
		canonical = Cooldowns.cooldownSpellIds[spellName]
	end
	local cooldownList = Gladdy:GetCooldownList()
	local unitClass
	if cooldownList and button.class and cooldownList[button.class] and cooldownList[button.class][canonical] then
		unitClass = button.class
	elseif cooldownList and button.race and cooldownList[button.race] and cooldownList[button.race][canonical] then
		unitClass = button.race
	end
	if unitClass and spellID ~= 16188 and spellID ~= 17116 and spellID ~= 16166 and spellID ~= 12043 and spellID ~= 5384 then
		Cooldowns:CooldownUsed(unit, unitClass, canonical)
	end
end

function EventListener:DetectSpec(unit, spec)
	local button = Gladdy.buttons[unit]
	if (not button or not spec or button.spec) then return end
    spec = L[spec]
	if button.class == "PALADIN" and not Gladdy:contains(spec, {L["Holy"], L["Retribution"], L["Protection"]}) or
	   button.class == "SHAMAN" and not Gladdy:contains(spec, {L["Restoration"], L["Enhancement"], L["Elemental"]}) or
	   button.class == "ROGUE" and not Gladdy:contains(spec, {L["Subtlety"], L["Assassination"], L["Combat"]}) or
	   button.class == "WARLOCK" and not Gladdy:contains(spec, {L["Demonology"], L["Destruction"], L["Affliction"]}) or
	   button.class == "PRIEST" and not Gladdy:contains(spec, {L["Shadow"], L["Discipline"], L["Holy"]}) or
	   button.class == "MAGE" and not Gladdy:contains(spec, {L["Frost"], L["Fire"], L["Arcane"]}) or
	   button.class == "DRUID" and not Gladdy:contains(spec, {L["Restoration"], L["Feral"], L["Balance"]}) or
	   button.class == "HUNTER" and not Gladdy:contains(spec, {L["Beast Mastery"], L["Marksmanship"], L["Survival"]}) or
	   button.class == "WARRIOR" and not Gladdy:contains(spec, {L["Arms"], L["Protection"], L["Fury"]}) or
	   button.class == "DEATHKNIGHT" and not Gladdy:contains(spec, {L["Unholy"], L["Blood"], L["Frost"]}) then
		return
	end
	
	-- Set the spec only if it is not set yet
	if not button.spec then
		button.spec = spec
		Gladdy:SendMessage("UNIT_SPEC", unit, spec)
	end
end

function EventListener:Test(unit)
	local button = Gladdy.buttons[unit]
	if (button and Gladdy.testData[unit].testSpec) then
		button.spec = nil
		Gladdy:SpotEnemy(unit, false)
		self:DetectSpec(unit, button.testSpec)
	end
end

function EventListener:detectConstellation(unit)
	local constellations = Gladdy:Constellations()
	for key = 1, 40 do
		local arg1, _, icon, _, _, duration, expirationTime, _, _, _, spellID = UnitAura(unit, key, "HARMFUL")
		if spellID ~= nil and constellations[spellID] then
			Gladdy:Debug("INFO", "detectConstellation", "Found constellation:", spellID)
			return constellations[spellID]
		end
	end

	return;
end