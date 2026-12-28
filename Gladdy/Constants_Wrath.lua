local tbl_sort, select, string_lower = table.sort, select, string.lower

local GetSpellInfo = GetSpellInfo
local GetItemInfo = GetItemInfo

local Gladdy = LibStub("Gladdy")
local L = Gladdy.L
local AURA_TYPE_DEBUFF, AURA_TYPE_BUFF = "DEBUFF", "BUFF"

local function safeSpellName(spellID)
    return select(1, GetSpellInfo(spellID)) or ("Spell #" .. tostring(spellID))
end

Gladdy.expansion = "Wrath"
Gladdy.CLASSES = { "MAGE", "PRIEST", "DRUID", "SHAMAN", "PALADIN", "WARLOCK", "WARRIOR", "HUNTER", "ROGUE", "DEATHKNIGHT" }
tbl_sort(Gladdy.CLASSES)

local specBuffs = {
	-- WARRIOR
	[safeSpellName(56638)] = L["Arms"], -- Taste for Blood
	[safeSpellName(64976)] = L["Arms"], -- Juggernaut
	[safeSpellName(57522)] = L["Arms"], -- Enrage
	[safeSpellName(52437)] = L["Arms"], -- Sudden Death
	[safeSpellName(46857)] = L["Arms"], -- Trauma
	[safeSpellName(56112)] = L["Fury"], -- Furious Attacks
	[safeSpellName(29801)] = L["Fury"], -- Rampage
	[safeSpellName(46916)] = L["Fury"], -- Slam!
	[safeSpellName(50227)] = L["Protection"], -- Sword and Board
	[safeSpellName(50720)] = L["Protection"], -- Vigilance
	[safeSpellName(74347)] = L["Protection"], -- Silenced - Gag Order
	-- PALADIN
	[safeSpellName(20375)] = L["Retribution"], -- Seal of Command
	[safeSpellName(59578)] = L["Retribution"], -- The Art of War
	[safeSpellName(31836)] = L["Holy"], -- Light's Grace
	[safeSpellName(53563)] = L["Holy"], -- Beacon of Light
	[safeSpellName(54149)] = L["Holy"], -- Infusion of Light
	[safeSpellName(63529)] = L["Protection"], -- Silenced - Shield of the Templar
	-- ROGUE
	[safeSpellName(36554)] = L["Subtlety"], -- Shadowstep
	[safeSpellName(44373)] = L["Subtlety"], -- Shadowstep Speed
	[safeSpellName(36563)] = L["Subtlety"], -- Shadowstep DMG
	[safeSpellName(51713)] = L["Subtlety"], -- Shadow Dance
	[safeSpellName(31665)] = L["Subtlety"], -- Master of Subtlety
	[safeSpellName(14278)] = L["Subtlety"], -- Ghostly Strike
	[safeSpellName(51690)] = L["Combat"], -- Killing Spree
	[safeSpellName(13877)] = L["Combat"], -- Blade Flurry
	[safeSpellName(13750)] = L["Combat"], -- Adrenaline Rush
	[safeSpellName(14177)] = L["Assassination"], -- Cold Blood
	-- PRIEST
	[safeSpellName(47788)] = L["Holy"], -- Guardian Spirit
	[safeSpellName(52800)] = L["Discipline"], -- Borrowed Time
	[safeSpellName(63944)] = L["Discipline"], -- Renewed Hope
	[safeSpellName(15473)] = L["Shadow"], -- Shadowform
	[safeSpellName(15286)] = L["Shadow"], -- Vampiric Embrace
	-- DEATHKNIGHT
	[safeSpellName(49222)] = L["Unholy"], -- Bone Shield
	[safeSpellName(49016)] = L["Blood"], -- Hysteria
	[safeSpellName(53138)] = L["Blood"], -- Abomination's Might
	[safeSpellName(55610)] = L["Frost"], -- Imp. Icy Talons
	-- MAGE
	[safeSpellName(43039)] = L["Frost"], -- Ice Barrier
	[safeSpellName(74396)] = L["Frost"], -- Fingers of Frost
	[safeSpellName(57761)] = L["Frost"], -- Fireball!
	[safeSpellName(11129)] = L["Fire"], -- Combustion
	[safeSpellName(64346)] = L["Fire"], -- Fiery Payback
	[safeSpellName(48108)] = L["Fire"], -- Hot Streak
	[safeSpellName(54741)] = L["Fire"], -- Firestarter
	[safeSpellName(55360)] = L["Fire"], -- Living Bomb
	[safeSpellName(31583)] = L["Arcane"], -- Arcane Empowerment
	[safeSpellName(44413)] = L["Arcane"], -- Incanter's Absorption
	-- WARLOCK
	[safeSpellName(30302)] = L["Destruction"], -- Nether Protection
	[safeSpellName(63244)] = L["Destruction"], -- Pyroclasm
	[safeSpellName(54277)] = L["Destruction"], -- Backdraft
	[safeSpellName(47283)] = L["Destruction"], -- Empowered Imp
	[safeSpellName(34936)] = L["Destruction"], -- Backlash
	[safeSpellName(47193)] = L["Demonology"], -- Demonic Empowerment
	[safeSpellName(64371)] = L["Affliction"], -- Eradication
	-- SHAMAN
	[safeSpellName(57663)] = L["Elemental"], -- Totem of Wrath
	[safeSpellName(65264)] = L["Elemental"], -- Lava Flows
	[safeSpellName(51470)] = L["Elemental"], -- Elemental Oath
	[safeSpellName(52179)] = L["Elemental"], -- Astral Shift
	[safeSpellName(49284)] = L["Restoration"], -- Earth Shield
	[safeSpellName(53390)] = L["Restoration"], -- Tidal Waves
	[safeSpellName(30809)] = L["Enhancement"], -- Unleashed Rage
	[safeSpellName(53817)] = L["Enhancement"], -- Maelstrom Weapon
	[safeSpellName(63685)] = L["Enhancement"], -- Freeze (Frozen Power)
	-- HUNTER
	[safeSpellName(20895)] = L["Beast Mastery"], -- Spirit Bond
	[safeSpellName(34471)] = L["Beast Mastery"], -- The Beast Within
	[safeSpellName(75447)] = L["Beast Mastery"], -- Ferocious Inspiration
	[safeSpellName(19506)] = L["Marksmanship"], -- Trueshot Aura
	[safeSpellName(64420)] = L["Survival"], -- Sniper Training
	-- DRUID
	[safeSpellName(24932)] = L["Feral"], -- Leader of the Pack
	[safeSpellName(16975)] = L["Feral"], -- Predatory Strikes
	[safeSpellName(50334) .. " Feral"] = L["Feral"], -- Berserk
	[safeSpellName(24907)] = L["Balance"], -- Moonkin Aura
	[safeSpellName(24858)] = L["Balance"], -- Moonkin Form
	[safeSpellName(48504)] = L["Restoration"], -- Living Seed
	[safeSpellName(45283)] = L["Restoration"], -- Natural Perfection
	[safeSpellName(53251)] = L["Restoration"], -- Wild Growth
	[safeSpellName(16188)] = L["Restoration"], -- Nature's Swiftness
	[safeSpellName(33891)] = L["Restoration"], -- Tree of Life
}
function Gladdy:GetSpecBuffs()
	return specBuffs
end

local specSpells = {
	-- WARRIOR
	[safeSpellName(47486)] = L["Arms"], -- Mortal Strike
	[safeSpellName(46924)] = L["Arms"], -- Bladestorm
	[safeSpellName(23881)] = L["Fury"], -- Bloodthirst
	[safeSpellName(12809)] = L["Protection"], -- Concussion Blow
	[safeSpellName(47498)] = L["Protection"], -- Devastate
	[safeSpellName(46968)] = L["Protection"], -- Shockwave
	[safeSpellName(50720)] = L["Protection"], -- Vigilance
	-- PALADIN
	[safeSpellName(48827)] = L["Protection"], -- Avenger's Shield
	[safeSpellName(48825)] = L["Holy"], -- Holy Shock
	[safeSpellName(53563)] = L["Holy"], -- Beacon of Light
	[safeSpellName(35395)] = L["Retribution"], -- Crusader Strike
	[safeSpellName(66006)] = L["Retribution"], -- Divine Storm
	[safeSpellName(20066)] = L["Retribution"], -- Repentance
	-- ROGUE
	[safeSpellName(48666)] = L["Assassination"], -- Mutilate
	[safeSpellName(14177)] = L["Assassination"], -- Cold Blood
	[safeSpellName(51690)] = L["Combat"], -- Killing Spree
	[safeSpellName(13877)] = L["Combat"], -- Blade Flurry
	[safeSpellName(13750)] = L["Combat"], -- Adrenaline Rush
	[safeSpellName(36554)] = L["Subtlety"], -- Shadowstep
	[safeSpellName(48660)] = L["Subtlety"], -- Hemorrhage
	[safeSpellName(51713)] = L["Subtlety"], -- Shadow Dance
	-- PRIEST
	[safeSpellName(53007)] = L["Discipline"], -- Penance
	[safeSpellName(10060)] = L["Discipline"], -- Power Infusion
	[safeSpellName(33206)] = L["Discipline"], -- Pain Suppression
	[safeSpellName(34861)] = L["Holy"], -- Circle of Healing
	[safeSpellName(15487)] = L["Shadow"], -- Silence
	[safeSpellName(48160)] = L["Shadow"], -- Vampiric Touch
	-- DEATHKNIGHT
	[safeSpellName(55262)] = L["Blood"], -- Heart Strike
	[safeSpellName(49203)] = L["Frost"], -- Hungering Cold
	[safeSpellName(55268)] = L["Frost"], -- Frost Strike
	[safeSpellName(51411)] = L["Frost"], -- Howling Blast
	[safeSpellName(55271)] = L["Unholy"], -- Scourge Strike
	-- MAGE
	[safeSpellName(44781)] = L["Arcane"], -- Arcane Barrage
	[safeSpellName(55360)] = L["Fire"], -- Living Bomb
	[safeSpellName(42950)] = L["Fire"], -- Dragon's Breath
	[safeSpellName(42945)] = L["Fire"], -- Blast Wave
	[safeSpellName(44572)] = L["Frost"], -- Deep Freeze
	-- WARLOCK
	[safeSpellName(59164)] = L["Affliction"], -- Haunt
	[safeSpellName(47843)] = L["Affliction"], -- Unstable Affliction
	[safeSpellName(59672)] = L["Demonology"], -- Metamorphosis
	[safeSpellName(47193)] = L["Demonology"], -- Demonic Empowerment
	[safeSpellName(47996) .. " Felguard"] = L["Demonology"], -- Intercept Felguard
	[safeSpellName(59172)] = L["Destruction"], -- Chaos Bolt
	[safeSpellName(47847)] = L["Destruction"], -- Shadowfury
	-- SHAMAN
	[safeSpellName(59159)] = L["Elemental"], -- Thunderstorm
	[safeSpellName(16166)] = L["Elemental"], -- Elemental Mastery
	[safeSpellName(51533)] = L["Enhancement"], -- Feral Spirit
	[safeSpellName(30823)] = L["Enhancement"], -- Shamanistic Rage
	[safeSpellName(17364)] = L["Enhancement"], -- Stormstrike
	[safeSpellName(61301)] = L["Restoration"], -- Riptide
	[safeSpellName(51886)] = L["Restoration"], -- Cleanse Spirit
	-- HUNTER
	[safeSpellName(19577)] = L["Beast Mastery"], -- Intimidation
	[safeSpellName(34490)] = L["Marksmanship"], -- Silencing Shot
	[safeSpellName(53209)] = L["Marksmanship"], -- Chimera Shot
	[safeSpellName(60053)] = L["Survival"], -- Explosive Shot
	[safeSpellName(49012)] = L["Survival"], -- Wyvern Sting
	-- DRUID
	[safeSpellName(53201)] = L["Balance"], -- Starfall
	[safeSpellName(61384)] = L["Balance"], -- Typhoon
	[safeSpellName(24858)] = L["Balance"], -- Moonkin Form
	[safeSpellName(48566)] = L["Feral"], -- Mangle (Cat)
	[safeSpellName(48564)] = L["Feral"], -- Mangle (Bear)
	[safeSpellName(50334) .. " Feral"] = L["Feral"], -- Berserk
	[safeSpellName(18562)] = L["Restoration"], -- Swiftmend
	[safeSpellName(17116)] = L["Restoration"], -- Nature's Swiftness
	[safeSpellName(33891)] = L["Restoration"], -- Tree of Life
	[safeSpellName(53251)] = L["Restoration"], -- Wild Growth
}
function Gladdy:GetSpecSpells()
	return specSpells
end

-- Function to check if a player's spec is enabled
-- In WoW 3.3.5, we can't directly check specs, so we assume all specs are enabled
function Gladdy:SpecEnabled(class, specRequired, unit)
	-- In Classic/WoW 3.3.5, there's no proper way to detect specs
	-- For compatibility, we'll just assume all specs are enabled
	-- This could be improved by checking for certain abilities or talents
	return true
end

local importantAuras = {
	--- Crowd control
    [safeSpellName(33786)] = {  -- Cyclone
        track = AURA_TYPE_DEBUFF,
        priority = 40,
        spellID = 33786,
    },
	[safeSpellName(18658)] = { -- Hibernate
		track = AURA_TYPE_DEBUFF,
		priority = 40,
		spellID = 18658,
	},
	[safeSpellName(14309)] = { -- Freezing Trap Effect
		track = AURA_TYPE_DEBUFF,
		priority = 40,
		spellID = 14309,
	},
	[safeSpellName(60210)] = { -- Freezing arrow effect
		track = AURA_TYPE_DEBUFF,
		priority = 40,
		spellID = 60210,
	},
	[safeSpellName(6770)] = { -- Sap
		track = AURA_TYPE_DEBUFF,
		priority = 40,
		spellID = 6770,
	},
	[safeSpellName(2094)] = { -- Blind
		track = AURA_TYPE_DEBUFF,
		priority = 40,
		spellID = 2094,
	},
	[safeSpellName(5782)] = { -- Fear
		track = AURA_TYPE_DEBUFF,
		priority = 40,
		spellID = 5782,
	},
	[safeSpellName(47860)] = { -- Death Coil Warlock
		track = AURA_TYPE_DEBUFF,
		priority = 40,
		spellID = 47860,
	},
	[safeSpellName(6358)] = { -- Seduction
		track = AURA_TYPE_DEBUFF,
		priority = 40,
		spellID = 6358,
	},
	[safeSpellName(5484)] = { -- Howl of Terror
		track = AURA_TYPE_DEBUFF,
		priority = 40,
		spellID = 5484,
	},
	[safeSpellName(5246)] = { -- Intimidating Shout
		track = AURA_TYPE_DEBUFF,
		priority = 40,
		spellID = 5246,
	},
	[safeSpellName(8122)] = { -- Psychic Scream
		track = AURA_TYPE_DEBUFF,
		priority = 40,
		spellID = 8122,
	},
	[safeSpellName(64044)] = { -- Psychic Horror
		track = AURA_TYPE_DEBUFF,
		priority = 40,
		spellID = 64044,
	},
	[safeSpellName(12826)] = { -- Polymorph
		track = AURA_TYPE_DEBUFF,
		priority = 40,
		spellID = 12826,
		texture = select(3, GetSpellInfo(12826)),
	},
	[safeSpellName(51514)] = { -- Hex
		track = AURA_TYPE_DEBUFF,
		priority = 40,
		spellID = 51514,
	},
	[safeSpellName(18647)] = { -- Banish
		track = AURA_TYPE_DEBUFF,
		priority = 40,
		spellID = 18647,
	},
	[safeSpellName(605)] = { -- Mind Control
		track = AURA_TYPE_DEBUFF,
		priority = 40,
		spellID = 605,
	},
	[safeSpellName(14327)] = { -- Scare Beast
		track = AURA_TYPE_DEBUFF,
		priority = 40,
		spellID = 14327,
	},

	-- Entangling Roots
	[safeSpellName(26989)] = {
		track = AURA_TYPE_DEBUFF,
		priority = 30,
		spellID = 26989,
	},
	[safeSpellName(27010) .. " " .. safeSpellName(16689)] = {
		track = AURA_TYPE_DEBUFF,
		priority = 30,
		spellID = 27010,
		altName = safeSpellName(27010) .. " " .. safeSpellName(16689),
	},
	[safeSpellName(42917)] = { -- Frost Nova
		track = AURA_TYPE_DEBUFF,
		priority = 30,
		spellID = 42917,
	},
	[safeSpellName(33395)] = { -- Freeze (Water Elemental)
		track = AURA_TYPE_DEBUFF,
		priority = 30,
		spellID = 33395,
	},
	[safeSpellName(55080)] = { -- Shattered Barrier
		track = AURA_TYPE_DEBUFF,
		priority = 30,
		spellID = 55080,
	},
	[safeSpellName(16979)] = { -- Feral Charge
		track = AURA_TYPE_DEBUFF,
		priority = 30,
		spellID = 16979,
	},
	[safeSpellName(23694)] = { -- Improved Hamstring
		track = AURA_TYPE_DEBUFF,
		priority = 30,
		spellID = 23694,
	},
	[safeSpellName(4167)] = { -- Web (Hunter Pet)
		track = AURA_TYPE_DEBUFF,
		priority = 30,
		spellID = 4167,
	},
	[safeSpellName(47168)] = { -- Improved Wingclip
		track = AURA_TYPE_DEBUFF,
		priority = 30,
		spellID = 47168,
	},

	--- Stuns and incapacitates
	[safeSpellName(8983)] = { -- Bash
		track = AURA_TYPE_DEBUFF,
		priority = 40,
		spellID = 8983,
	},
	[safeSpellName(1833)] = { -- Cheap Shot
		track = AURA_TYPE_DEBUFF,
		priority = 40,
		spellID = 1833,
	},
	[safeSpellName(8643)] = { -- Kidney Shot
		track = AURA_TYPE_DEBUFF,
		priority = 40,
		spellID = 8643,
	},
	[safeSpellName(1776)] = { -- Gouge
		track = AURA_TYPE_DEBUFF,
		priority = 40,
		spellID = 1776,
	},
	[safeSpellName(44572)] = { -- Deep Freeze
		track = AURA_TYPE_DEBUFF,
		priority = 40,
		spellID = 44572,
	},
	[safeSpellName(49012)] = { -- Wyvern Sting
		track = AURA_TYPE_DEBUFF,
		priority = 40,
		spellID = 49012,
	},
	[safeSpellName(19503)] = { -- Scatter Shot
		track = AURA_TYPE_DEBUFF,
		priority = 40,
		spellID = 19503,
	},
	[safeSpellName(49803)] = { -- Pounce
		track = AURA_TYPE_DEBUFF,
		priority = 40,
		spellID = 49803,
	},
	[safeSpellName(49802)] = { -- Maim
		track = AURA_TYPE_DEBUFF,
		priority = 40,
		spellID = 49802,
	},
	[safeSpellName(10308)] = { -- Hammer of Justice
		track = AURA_TYPE_DEBUFF,
		priority = 40,
		spellID = 10308,
	},
	[safeSpellName(20066)] = { -- Repentance
		track = AURA_TYPE_DEBUFF,
		priority = 40,
		spellID = 20066,
	},
	[safeSpellName(46968)] = { -- Shockwave
		track = AURA_TYPE_DEBUFF,
		priority = 40,
		spellID = 46968,
	},
	[safeSpellName(49203)] = { -- Hungering Cold
		track = AURA_TYPE_DEBUFF,
		priority = 40,
		spellID = 49203,
	},
	[safeSpellName(47481)] = { -- Gnaw (dk pet stun)
		track = AURA_TYPE_DEBUFF,
		priority = 40,
		spellID = 47481,
	},
	[safeSpellName(47847)] = { -- Shadowfury Stun
		track = AURA_TYPE_DEBUFF,
		priority = 40,
		spellID = 47847,
	},
	[safeSpellName(16922)] = { -- Imp Starfire Stun
		track = AURA_TYPE_DEBUFF,
		priority = 40,
		spellID = 16922,
	},
	[safeSpellName(5530)] = { -- Mace Stun Effect
		track = AURA_TYPE_DEBUFF,
		priority = 40,
		texture = select(3, GetSpellInfo(12284)),
		spellID = 5530,
	},
	[safeSpellName(20549)] = { -- War Stomp
		track = AURA_TYPE_DEBUFF,
		priority = 40,
		spellID = 20549,
	},
	[safeSpellName(7922)] = { -- Charge Stun
		track = AURA_TYPE_DEBUFF,
		priority = 40,
		spellID = 7922,
		texture = select(3, GetSpellInfo(100))
	},
	[safeSpellName(25274)] = { -- Intercept Stun
		track = AURA_TYPE_DEBUFF,
		priority = 40,
		spellID = 25274,
		texture = select(3, GetSpellInfo(25272))
	},
	[safeSpellName(12809)] = { -- Concussion Blow
		track = AURA_TYPE_DEBUFF,
		priority = 40,
		spellID = 12809,
	},
	[safeSpellName(12355)] = { -- Impact
		track = AURA_TYPE_DEBUFF,
		priority = 40,
		spellID = 12355,
	},
	[safeSpellName(19577)] = {-- Intimidation
		track = AURA_TYPE_DEBUFF,
		priority = 40,
		spellID = 19577,
	},
	[safeSpellName(31661)] = { -- Dragon's Breath
		track = AURA_TYPE_DEBUFF,
		priority = 40,
		spellID = 31661,
	},
	[safeSpellName(10955)] = { -- Shackle Undead
		track = AURA_TYPE_DEBUFF,
		priority = 40,
		spellID = 10955,
	},

	--- Silences
	[safeSpellName(18469)] = { -- Improved Counterspell
		track = AURA_TYPE_DEBUFF,
		priority = 20,
		spellID = 18469,
	},
	[safeSpellName(15487)] = { -- Silence
		track = AURA_TYPE_DEBUFF,
		priority = 20,
		spellID = 15487,
	},
	[safeSpellName(34490)] = { -- Silencing Shot
		track = AURA_TYPE_DEBUFF,
		priority = 20,
		spellID = 34490,
	},
	[safeSpellName(18425)] = { -- Improved Kick
		track = AURA_TYPE_DEBUFF,
		priority = 20,
		spellID = 18425,
	},
	[safeSpellName(49916)] = { -- Strangulate
		track = AURA_TYPE_DEBUFF,
		priority = 20,
		spellID = 49916,
	},
	[safeSpellName(74347)] = { -- Silenced - Gag Order
		track = AURA_TYPE_DEBUFF,
		priority = 20,
		spellID = 74347,
	},
	[safeSpellName(63529)] = { -- Silenced - Shield of the Templar
		track = AURA_TYPE_DEBUFF,
		priority = 20,
		spellID = 63529,
	},
	[safeSpellName(31117) .. " Silence"] = { -- Unstable Affliction Silence (GetSpellInfo returns "Unstable Affliction")
		track = AURA_TYPE_DEBUFF,
		altName = safeSpellName(31117) .. " Silence",
		priority = 20,
		spellID = 31117,
	},
	[safeSpellName(24259)] = { -- Spell Lock (Felhunter)
		track = AURA_TYPE_DEBUFF,
		priority = 20,
		spellID = 24259,
	},

	[safeSpellName(1330)] = { -- Garrote - Silence
		track = AURA_TYPE_DEBUFF,
		priority = 20,
		spellID = 1330,
	},

	--- Disarms
	[safeSpellName(676)] = { -- Disarm
		track = AURA_TYPE_DEBUFF,
		priority = 20,
		spellID = 676,
	},
	[safeSpellName(51722)] = { -- Dismantle
		track = AURA_TYPE_DEBUFF,
		priority = 20,
		spellID = 51722,
	},
	[safeSpellName(53359)] = { -- Chimera Shot - Scorpid
		track = AURA_TYPE_DEBUFF,
		priority = 20,
		spellID = 53359,
	},
	[safeSpellName(64058)] = { -- Psychic Horror Disarm
		track = AURA_TYPE_DEBUFF,
		priority = 20,
		spellID = 64058,
	},

	--- Buffs
	[safeSpellName(1022)] = { -- Hand of Protection
		track = AURA_TYPE_BUFF,
		priority = 20,
		spellID = 1022,
	},
	[safeSpellName(1044)] = { -- Hand of Freedom
		track = AURA_TYPE_BUFF,
		priority = 20,
		spellID = 1044,
	},
	[safeSpellName(6940)] = { -- Hand of Sacrifice
		track = AURA_TYPE_BUFF,
		priority = 20,
		spellID = 6940,
	},
	[safeSpellName(64205)] = { -- Divine Sacrifice
		track = AURA_TYPE_BUFF,
		priority = 20,
		spellID = 64205,
	},
	[safeSpellName(53271)] = { -- Master's Call (Hunter Pet Hand of Freedom)
		track = AURA_TYPE_BUFF,
		priority = 20,
		spellID = 53271,
	},
	[safeSpellName(2825)] = { -- Bloodlust
		track = AURA_TYPE_BUFF,
		priority = 9,
		spellID = 2825,
	},
	[safeSpellName(32182)] = { -- Heroism
		track = AURA_TYPE_BUFF,
		priority = 20,
		spellID = 32182,
	},
	[safeSpellName(33206)] = { -- Pain Suppression
		track = AURA_TYPE_BUFF,
		priority = 20,
		spellID = 33206,
	},
	[safeSpellName(29166)] = { -- Innervate
		track = AURA_TYPE_BUFF,
		priority = 20,
		spellID = 29166,
	},
	[safeSpellName(18708)] = { -- Fel Domination
		track = AURA_TYPE_BUFF,
		priority = 20,
		spellID = 18708,
	},
	[safeSpellName(54428)] = { -- Divine Plea
		track = AURA_TYPE_BUFF,
		priority = 15,
		spellID = 54428,
	},
	[safeSpellName(31821)] = { -- Aura mastery
		track = AURA_TYPE_BUFF,
		priority = 21,
		spellID = 31821,
	},
	[safeSpellName(51713)] = { -- Shadow Dance
		track = AURA_TYPE_BUFF,
		priority = 20,
		spellID = 51713,
	},
	[safeSpellName(12292)] = { -- Death Wish
		track = AURA_TYPE_BUFF,
		priority = 15,
		spellID = 12292,
	},
	[safeSpellName(23920)] = { -- Spell Reflection
		track = AURA_TYPE_BUFF,
		priority = 40,
		spellID = 23920,
	},
	[safeSpellName(6346)] = {-- Fear Ward
		track = AURA_TYPE_BUFF,
		priority = 9,
		spellID = 6346,
	},
	[safeSpellName(50334) .. " Feral"] = {-- Berserk
		track = AURA_TYPE_BUFF,
		priority = 20,
		spellID = 50334,
	},
	[safeSpellName(46924)] = { -- Bladestorm
		track = AURA_TYPE_BUFF,
		priority = 20,
		spellID = 46924,
	},

	--- Turtling abilities
	[safeSpellName(871)] = { -- Shield Wall
		track = AURA_TYPE_BUFF,
		priority = 25,
		spellID = 871,
	},
	[safeSpellName(48707)] = { -- Anti-Magic Shell
		track = AURA_TYPE_BUFF,
		priority = 25,
		spellID = 48707,
	},
	[safeSpellName(31224)] = { -- Cloak of Shadows
		track = AURA_TYPE_BUFF,
		priority = 25,
		spellID = 31224,
	},
	[safeSpellName(19263)] = { -- Deterrence
		track = AURA_TYPE_BUFF,
		priority = 25,
		spellID = 19263,
	},
	[safeSpellName(26669)] = { -- Evasion
		track = AURA_TYPE_BUFF,
		priority = 10,
		spellID = 26669,
	},

	--- Immunities
	[safeSpellName(34471)] = { -- The Beast Within (CC Immune)
		track = AURA_TYPE_BUFF,
		priority = 20,
		spellID = 34471,
	},
	[safeSpellName(45438)] = { -- Ice Block
		track = AURA_TYPE_BUFF,
		priority = 30,
		spellID = 45438,
	},
	[safeSpellName(41425)] = { -- Hypothermia (Ice Block Immune
		track = AURA_TYPE_DEBUFF,
		priority = 8,
		spellID = 41425,
	},
	[safeSpellName(642)] = { -- Divine Shield
		track = AURA_TYPE_BUFF,
		priority = 30,
		spellID = 642,
	},
	[safeSpellName(18499)] = { -- Berserker Rage (Flee Immune)
		track = AURA_TYPE_BUFF,
		priority = 30,
		spellID = 18499,
	},
	[safeSpellName(1719)] = { -- Recklessness (Flee Immune)
		track = AURA_TYPE_BUFF,
		priority = 30,
		spellID = 1719,
	},
	[safeSpellName(48792)] = { -- Icebound Fortitude
		track = AURA_TYPE_BUFF,
		priority = 15,
		spellID = 48792,
	},
	[safeSpellName(49039)] = { -- Lichborne
		track = AURA_TYPE_BUFF,
		priority = 15,
		spellID = 49039,
	},

	--- Alt Stuff
	[safeSpellName(34709)] = { -- Shadowsight Buff
		track = AURA_TYPE_DEBUFF,
		duration = 15,
		priority = 9,
		magic = true,
		spellID = 34709,
	},
	[safeSpellName(50461)] = { -- Anti-Magic Zone
		track = AURA_TYPE_BUFF,
		duration = 0,
		priority = 15,
		spellID = 50461,
	},
	[safeSpellName(8178)] = { -- Grounding Totem Effect
		track = AURA_TYPE_BUFF,
		duration = 0,
		priority = 15,
		spellID = 8178
	},
	[safeSpellName(5024)] = { -- Flee (Skull of impending Doom) -- 5024
		track = AURA_TYPE_BUFF,
		priority = 15,
		spellID = 5024,
		altName = safeSpellName(5024) .. " - " .. (select(1, GetItemInfo(4984)) or "Skull of Impending Doom"),
	},
}

function Gladdy:GetImportantAuras()
	return importantAuras
end

local interrupts = {
	[safeSpellName(19675)] = { duration = 4, spellID = 19675, track = AURA_TYPE_DEBUFF, texture = select(3, GetSpellInfo(19675)), priority = 15 }, -- Feral Charge Effect (Druid)
	[safeSpellName(2139)] = { duration = 8, spellID = 2139, track = AURA_TYPE_DEBUFF, texture = select(3, GetSpellInfo(2139)), priority = 15 }, -- Counterspell (Mage)
	[safeSpellName(1766)] = { duration = 5, spellID = 1766, track = AURA_TYPE_DEBUFF, texture = select(3, GetSpellInfo(1766)), priority = 15 }, -- Kick (Rogue)
	[safeSpellName(6552)] = { duration = 4, spellID = 6552, track = AURA_TYPE_DEBUFF, texture = select(3, GetSpellInfo(6552)), priority = 15 }, -- Pummel (Warrior)
	[safeSpellName(72)] = { duration = 6, spellID = 72, track = AURA_TYPE_DEBUFF, texture = select(3, GetSpellInfo(72)), priority = 15 }, -- Shield Bash (Warrior)
	[safeSpellName(57994)] = { duration = 2, spellID = 57994, track = AURA_TYPE_DEBUFF, texture = select(3, GetSpellInfo(57994)), priority = 15 }, -- Wind Shear (Shaman)
	[safeSpellName(19244)] = { duration = 5, spellID = 19244, track = AURA_TYPE_DEBUFF, texture = select(3, GetSpellInfo(19244)), priority = 15 }, -- Spell Lock (Warlock
	[safeSpellName(47528)] = { duration = 5, spellID = 47528, track = AURA_TYPE_DEBUFF, texture = select(3, GetSpellInfo(47528)), priority = 15 }, -- Mind Freeze (Deathknight)
}
function Gladdy:GetInterrupts()
	return interrupts
end

local cooldownList = {
	-- Spell Name			   Cooldown[, Spec]
	-- Mage
	["MAGE"] = {
		[1953] = 15, -- Blink
		[42917] = 25, -- Frost Nova
		[2139] = 24, -- Counterspell
		[55342] = 180, -- Mirror Image
		[12051] = 480, --Evocation
		[45438] = { cd = 300, [L["Frost"]] = 240, }, -- Ice Block
		[44572] = { cd = 30, spec = L["Frost"], }, -- Deep Freeze
		[12472] = { cd = 180, spec = L["Frost"], }, -- Icy Veins
		[31687] = { cd = 180, spec = L["Frost"], }, -- Summon Water Elemental
		[12043] = { cd = 120, spec = L["Arcane"], }, -- Presence of Mind
		[12042] = { cd = 180, spec = L["Arcane"], }, -- Arcane Power
		[42950] = { cd = 20, spec = L["Fire"] }, -- Dragon's Breath
		[11129] = { cd = 120, spec = L["Fire"] }, -- Combustion
		[11958] = { cd = 480, spec = L["Frost"], -- Coldsnap
					resetCD = {
						[12472] = true,
						[45438] = true,
						[42917] = true,
						[31687] = true,
						[44572] = true,
					},
		},
	},

	-- Priest
	["PRIEST"] = {
		[10890] = { cd = 27, [L["Shadow"]] = 23, }, -- Psychic Scream
		[34433] = { cd = 300, [L["Shadow"]] = 180, }, -- Shadowfiend
		[15487] = { cd = 45, spec = L["Shadow"], }, -- Silence
		[64044] = { cd = 120, spec = L["Shadow"], }, -- Psychic Horror
		[64843] = 480, -- Divine Hymn
		[64901] = 360, -- Hymn of Hope
		[32379] = 12, -- Shadow Word: Death
		[6346] = 180, -- Fear Ward
		[47585] = { cd = 75, spec = L["Shadow"], }, -- Dispersion (+ Glyph)
		[10060] = { cd = 120, spec = L["Discipline"], }, -- Power Infusion
		[33206] = { cd = 180, spec = L["Discipline"], }, -- Pain Suppression
	},

	-- Death Knight
	["DEATHKNIGHT"] = {
		[47476] = 120, -- Strangulate
		[47528] = 10, -- Mind Freeze
		[48707] = 45, -- Anti-Magic Shell
		[48792] = 120, -- Icebound Fortitude
		[49576] = 35, -- Death Grip
		[47568] = 300, -- Empower Rune Weapon
		[48743] = 120, -- Death Pact
		[49039] = 120, -- Lichborne
		[47481] = { cd = 60, spec = L["Unholy"], }, -- Pet Gnaw
		[51052] = { cd = 120, spec = L["Unholy"], }, -- Anti-Magic Zone
		[46584] = { cd = 180, notSpec = L["Unholy"], }, -- Raise Dead
		[49206] = { cd = 180, spec = L["Unholy"], }, -- Summon Gargoyle
		[49028] = { cd = 90, spec = L["Blood"], }, -- Dancing Rune Weapon
		[49203] = { cd = 60, spec = L["Frost"], }, -- Hungering Cold
	},

	-- Druid
	["DRUID"] = {
		[22812] = 60, -- Barkskin
		[29166] = 180, -- Innervate
		[8983] = 60, -- Bash
		[53312] = 60, -- Natures Grasp
		[48505] = { cd = 90, spec = L["Balance"], }, -- Starfall
		[50334] = { cd = 180, spec = L["Feral"], altName = safeSpellName(50334) .. " Feral" }, -- Berserk
		[17116] = { cd = 120, spec = L["Restoration"], }, -- Natures Swiftness
		[18562] = { cd = 15, spec = L["Restoration"], }, -- Swiftmend
		[33831] = { cd = 180, spec = L["Balance"], }, -- Force of Nature
		[61384] = { cd = 20, spec = L["Balance"], }, -- Typhoon
	},

	-- Shaman
	["SHAMAN"] = {
		[57994] = 6, -- Wind Shear
		[51514] = 45, -- Hex
		[8177] = 15, -- Grounding Totem
		[30823] = { cd = 60, spec = L["Enhancement"], }, -- Shamanistic Rage
		[16166] = { cd = 180, spec = L["Elemental"], }, -- Elemental Mastery
		[59159] = { cd = 45, spec = L["Elemental"], }, -- Thunderstorm
		[16188] = { cd = 120, spec = L["Restoration"], }, -- Natures Swiftness
		[51533] = { cd = 180, spec = L["Enhancement"], }, -- Feral Spirit
		[16190] = { cd = 300, spec = L["Restoration"], }, -- Mana Tide Totem
	},

	-- Paladin
	["PALADIN"] = {
		[10278] = 300, -- Hand of Protection
		[1044] = 25, -- Hand of Freedom
		[54428] = 60, -- Divine Plea
		[6940] = 120, -- Hand of Sacrifice
		[64205] = 120, -- Divine Sacrifice
		[10308] = { cd = 60, [L["Protection"]] = 40, [L["Retribution"]] = 40, }, -- Hammer of Justice
		[642] = { cd = 300, -- Divine Shield
				  sharedCD = {
					  cd = 30,
					  [31884] = true,
				  },
		},
		[31884] = { cd = 180, -- Avenging Wrath
					sharedCD = {
						cd = 30,
						[642] = true,
					},
					[L["Retribution"]] = 120,
		},
		[31821] = { cd = 120, spec = L["Holy"], }, -- Aura Mastery
		[20066] = { cd = 60, spec = L["Retribution"], }, -- Repentance
		[20216] = { cd = 120, spec = L["Holy"], }, -- Divine Favor
		[31842] = { cd = 180, spec = L["Holy"], }, -- Divine Illumination
		[31935] = { cd = 30, spec = L["Protection"], }, -- Avengers Shield

	},

	-- Warlock
	["WARLOCK"] = {
		[17928] = 40, -- Howl of Terror
		[47860] = 120, -- Death Coil
		[18708] = 180, -- Feldom
		[48020] = 30, -- Demonic Circle: Port
		[19647] = { cd = 24, pet = true, }, -- Spell Lock
		[27277] = { cd = 8, pet = true, },  -- Devour Magic
		[61290] = 15,  -- Shadowflame
		[47847] = { cd = 20, spec = L["Destruction"], }, -- Shadowfury
		[17877] = { cd = 15, spec = L["Destruction"], }, -- Shadowburn
		[17962] = { cd = 10, spec = L["Destruction"], }, -- Conflagrate
		[59172] = { cd = 12, spec = L["Destruction"], }, -- Chaos Bolt
		[47241] = { cd = 180, spec = L["Demonology"], }, -- Metamorphosis
		[47996] = { cd = 30, spec = L["Demonology"], pet = true, altName = safeSpellName(47996) .. " Felguard" }, -- Intercept
		[1122] = { cd = 600, spec = L["Demonology"], }, -- Inferno
	},

	-- Warrior
	["WARRIOR"] = {
		[6552] = { cd = 10, -- Pummel
				   sharedCD = {
					   [72] = true,
				   },
		},
		[72] = { cd = 12, -- Shield Bash
				 sharedCD = {
					 [6552] = true,
				 },
		},
		[18499] = 30, -- Berserker Rage
		[23920] = 10, -- Spell Reflection
		[3411] = 30, -- Intervene
		[20252] = { cd = 30, [L["Arms"]] = 20, }, -- Intercept
		[676] = 60, -- Disarm
		[5246] = 120, -- Intimidating Shout
		[2565] = 60, -- Shield Block
		[55694] = 180, -- Enraged Regeneration
		[20230] = 300, -- Retaliation
		[1719] = 300, -- Recklessness
		[871] = 300, -- Shield Wall
		[64382] = 300, -- Shattering Throw
		[12292] = { cd = 180, spec = L["Fury"], }, -- Death Wish
		[46924] = { cd = 90, spec = L["Arms"], }, -- Bladestorm
		[46968] = { cd = 20, spec = L["Protection"], }, -- Shockwave
		[12975] = { cd = 180, spec = L["Protection"], }, -- Last Stand
		[12809] = { cd = 30, spec = L["Protection"], }, -- Concussion Blow

	},

	-- Hunter
	["HUNTER"] = {
		--[53548] 	= 28,    -- Crab Prin
		--[53562] 	= 40,    -- Ravager Stun

		[19503] = 30, -- Scatter Shot
		[19263] = 90, -- Deterrence
		[781] = 15, -- Disengage
		[5384] = 30, -- Feign Death
		[3045] = 20, -- Rapid Fire
		[60192] = { cd = 28, -- Freezing Arrow
					sharedCD = {
						[14311] = true, -- Freezing Trap
						[13809] = true, -- Frost Trap
					},
		},
		[14311] = { cd = 28, -- Freezing Trap
					sharedCD = {
						[60192] = true, -- Freezing Arrow
						[13809] = true, -- Frost Trap
					},
		},
		[13809] = { cd = 28, -- Frost Trap
					sharedCD = {
						[14311] = true, -- Freezing Trap
						[60192] = true, -- Freezing Arrow
					},
		},
		[34600] = { cd = 28, }, -- Snake Trap
		[34490] = { cd = 20, spec = L["Marksmanship"], }, -- Silencing Shot
		[19386] = { cd = 60, spec = L["Survival"], }, -- Wyvern Sting
		[53271] = { cd = 60, pet = true, }, -- Masters Call
		[19577] = { cd = 60, pet = true, }, -- Intimidation
		[19574] = { cd = 120, pet = true, }, -- Bestial Wrath
		[23989] = { cd = 180, -- Readiness
					resetCD = {
						[19503] = true, -- Scatter Shot
						[19263] = true, -- Deterrence
						[781] = true, -- Disengage
						[60192] = true, -- Freezing Arrow
						[14311] = true, -- Freezing Trap
						[13809] = true, -- Frost Trap
						[34600] = true, -- Snake Trap
						[34490] = true, -- Silencing Shot
						[19386] = true, -- Wyvern Sting
						[53271] = true, -- Masters call
						[19577] = true, -- Intimidation
					},
		},
	},

	-- Rogue
	["ROGUE"] = {
		[1766] = 10, -- Kick
		[8643] = 20, -- Kidney Shot
		[26669] = 180, -- Evasion
		[31224] = 60, -- Cloak of Shadow
		[26889] = 180, -- Vanish
		[2094] = 180, -- Blind
		[51722] = 60, -- Dismantle
		[11305] = 180, -- Sprint
		[14177] = { cd = 180, spec = L["Assassination"], }, -- Cold Blood
		[51713] = { cd = 60, spec = L["Subtlety"], }, -- Shadow Dance
		[13750] = { cd = 180, spec = L["Combat"], }, -- Adrenaline Rush
		[13877] = { cd = 120, spec = L["Combat"], }, -- Blade Flurry
		[51690] = { cd = 120, spec = L["Combat"], }, -- Killing Spree
		[36554] = { cd = 30, spec = L["Subtlety"], }, -- Shadowstep
		[14185] = { cd = 480, spec = L["Subtlety"], -- Preparation
					resetCD = {
						[26669] = true,
						[11305] = true,
						[26889] = true,
						[14177] = true,
						[36554] = true,
					},
		},
	},
	["Scourge"] = {

	},
	["BloodElf"] = {

	},
	["Tauren"] = {

	},
	["Orc"] = {

	},
	["Troll"] = {

	},
	["NightElf"] = {

	},
	["Draenei"] = {

	},
	["Human"] = {

	},
	["Gnome"] = {
	},
	["Dwarf"] = {

	},
}
function Gladdy:GetCooldownList()
	return cooldownList
end

local racials = {
	["Scourge"] = {
		[7744] = true, -- Will of the Forsaken
		duration = 120,
		spellName = select(1, GetSpellInfo(7744)),
		texture = select(3, GetSpellInfo(7744))
	},
	["BloodElf"] = {
		[28730] = true, -- Arcane Torrent
		duration = 120,
		spellName = select(1, GetSpellInfo(28730)),
		texture = select(3, GetSpellInfo(28730))
	},
	["Tauren"] = {
		[20549] = true, -- War Stomp
		duration = 120,
		spellName = select(1, GetSpellInfo(20549)),
		texture = select(3, GetSpellInfo(20549))
	},
	["Orc"] = {
		[20572] = true,
		[33697] = true,
		[33702] = true,
		duration = 120,
		spellName = select(1, GetSpellInfo(20572)),
		texture = select(3, GetSpellInfo(20572))
	},
	["Troll"] = {
		[26297] = true,
		duration = 180,
		spellName = select(1, GetSpellInfo(26297)),
		texture = select(3, GetSpellInfo(26297))
	},
	["NightElf"] = {
		[58984] = true,
		duration = 120,
		spellName = select(1, GetSpellInfo(58984)),
		texture = select(3, GetSpellInfo(58984))
	},
	["Draenei"] = {
		[28880] = true,
		duration = 180,
		spellName = select(1, GetSpellInfo(28880)),
		texture = select(3, GetSpellInfo(28880))
	},
	["Human"] = {
		[59752] = true, -- Perception
		duration = 120,
		spellName = select(1, GetSpellInfo(59752)),
		texture = select(3, GetSpellInfo(59752))
	},
	["Gnome"] = {
		[20589] = true, -- Escape Artist
		duration = 105,
		spellName = select(1, GetSpellInfo(20589)),
		texture = select(3, GetSpellInfo(20589))
	},
	["Dwarf"] = {
		[20594] = true, -- Stoneform
		duration = 180,
		spellName = select(1, GetSpellInfo(20594)),
		texture = select(3, GetSpellInfo(20594))
	},
}
function Gladdy:Racials()
	return racials
end

local constellations = {
	[371796] = {
        id = 375015,
        icon = select(3, GetSpellInfo(375015)),
        cd = 120,
    },
    [371804] = {
        id = 374992,
        icon = select(3, GetSpellInfo(374992)),
        cd = 120,
    },
    [371798] = {
        id = 374999,
        icon = select(3, GetSpellInfo(374999)),
        cd = 120,
    },
    [371808] = {
        id = 375038,
        icon = select(3, GetSpellInfo(375038)),
        cd = 120,
    },
    [371795] = {
        id = 374997,
        icon = select(3, GetSpellInfo(374997)),
        cd = 120,
    },
    [371791] = {
        id = 375020,
        icon = select(3, GetSpellInfo(375020)),
        cd = 120,
    },
    [371801] = {
        id = 374988,
        icon = select(3, GetSpellInfo(374988)),
        cd = 120,
    },
    [371803] = {
        id = 375024,
        icon = select(3, GetSpellInfo(375024)),
        cd = 120,
    },
    [371788] = { -- Blood Elf (Sindorei)
        id = 375001,
        alt = {["316421"] = 1, ["302387"] = 1, ["316419"] = 1, ["316420"] = 1},
        icon = select(3, GetSpellInfo(375001)),
        cd = 120,
    },
    [371805] = {
        id = 374994,
        icon = select(3, GetSpellInfo(374994)),
        cd = 120,
    },
    [371806] = {
        id = 374996,
        icon = select(3, GetSpellInfo(374996)),
        cd = 120,
    },
    [371800] = {
        id = 375018,
        icon = select(3, GetSpellInfo(375018)),
        cd = 120,
    },
    [371802] = {
        id = 375035,
        icon = select(3, GetSpellInfo(375035)),
        cd = 120,
    },
    [371792] = {
        id = 375016,
        icon = select(3, GetSpellInfo(375016)),
        cd = 120,
    },
    [371794] = {
        id = 375019,
        icon = select(3, GetSpellInfo(375019)),
        cd = 120,
    },
    [371809] = {
        id = 375022,
        icon = select(3, GetSpellInfo(375022)),
        cd = 120,
    },
    [371799] = {
        id = 375006,
        icon = select(3, GetSpellInfo(375006)),
        cd = 120,
    },
    [371807] = {
        id = 375026,
        icon = select(3, GetSpellInfo(375026)),
        cd = 120,
    },
    [371789] = {
        id = 375029,
        icon = select(3, GetSpellInfo(375029)),
        cd = 120,
    },
    [371793] = {
        id = 375010,
        icon = select(3, GetSpellInfo(375010)),
        cd = 120,
    },
    [371810] = {
        id = 375013,
        icon = select(3, GetSpellInfo(375013)),
        cd = 120,
    },
    [371797] = {
        id = 375033,
        icon = select(3, GetSpellInfo(375033)),
        cd = 120,
    },
    [371790] = {
        id = 375040,
        icon = select(3, GetSpellInfo(375040)),
        cd = 120,
    }
}

local constellationFallbackIcons = {
	[371796] = "Interface\\Icons\\Human_Lion",
	[371804] = "Interface\\Icons\\Scourge_Ghoul",
	[371798] = "Interface\\Icons\\Naga_Snake",
	[371808] = "Interface\\Icons\\Vulpera_Fox",
	[371795] = "Interface\\Icons\\Goblin_Merchant",
	[371791] = "Interface\\Icons\\Draenei_Wanderer",
	[371801] = "Interface\\Icons\\Orc_Barbarian",
	[371803] = "Interface\\Icons\\Queldo_Aristocrat",
	[371788] = "Interface\\Icons\\BloodElf_Phoenix",
	[371805] = "Interface\\Icons\\Tauren_Bull",
	[371806] = "Interface\\Icons\\Troll_Voodoo",
	[371800] = "Interface\\Icons\\NightElf_Sentinel",
	[371802] = "Interface\\Icons\\Pandaren_Harmony",
	[371792] = "Interface\\Icons\\Dwarf_Anvil",
	[371794] = "Interface\\Icons\\Gnome_Inventor",
	[371809] = "Interface\\Icons\\Worgen_Wolf",
	[371799] = "Interface\\Icons\\Nightborne_Magister",
	[371807] = "Interface\\Icons\\VoidElf_Faceless",
	[371789] = "Interface\\Icons\\DarkIronDwarf_Vulkan",
	[371793] = "Interface\\Icons\\Eredar_Demon",
	[371810] = "Interface\\Icons\\ZandalariTroll_Lizard",
	[371797] = "Interface\\Icons\\Lightforged_Naaru",
	[371790] = "Interface\\Icons\\Dracthyr_Dragon",
	[371788] = "Interface\\Icons\\BloodElf_Phoenix",
}

local constellationSharedCooldown = {
	[371796] = 90,
	[371804] = 90,
}

for auraID, data in pairs(constellations) do
	if data.icon == nil or data.icon == "" then
		data.icon = constellationFallbackIcons[auraID] or "Interface\\Icons\\INV_Misc_QuestionMark"
	end
	data.auraID = auraID
	data.sharedCD = constellationSharedCooldown[auraID]
end

function Gladdy:Constellations()
	return constellations
end

---------------------
-- TOTEM STUFF
---------------------

local totemData = {
	-- Fire
	-- Water
	[string_lower("Disease Cleansing Totem")] = {id = 8170,texture = select(3, GetSpellInfo(8170)), color = {r = 0, g = 0, b = 0, a = 1}, pulse = 3},
	[string_lower("Mana Spring Totem")] = { id = 5675, texture = select(3, GetSpellInfo(5675)), color = { r = 0, g = 0, b = 0, a = 1 } },
	-- Earth
	-- Air
}

local totemSpellIdToPulse = {
	[GetSpellInfo(totemData[string_lower("Disease Cleansing Totem")].id)] = totemData[string_lower("Disease Cleansing Totem")].pulse,
	[8170] = totemData[string_lower("Disease Cleansing Totem")].pulse,
}

local totemDataShared, totemNameTotemData, totemSpellIdToPulseShared = Gladdy:GetSharedTotemData()
Gladdy:AddEntriesToTable(totemData, totemDataShared)
Gladdy:AddEntriesToTable(totemSpellIdToPulse, totemSpellIdToPulseShared)

local totemNpcIdsToTotemData = {}
local totemNpcIds = {
	-- Fire
	{ "Searing Totem", { 2523, 3902, 3903, 3904, 7400, 7402, 15480, 31162, 31164, 31165, 21995, 22209, 22895, 22896, 34687, 36532, 43423, 67380, 73477, 9637 } },
	{ "Flametongue Totem", { 5950, 6012, 7423, 10557, 15485, 31132, 31133, 31158, 42605 } },
	{ "Magma Totem", { 5929, 7464, 7465, 7466, 15484, 31166, 31167, 32887, 42211 } },
	{ "Fire Nova Totem", { 5879, 6110, 6111, 7844, 7845, 14662, 15482, 15483, 24320, 32775, 32776 } },
	{ "Totem of Wrath", { 17539, 22970, 22971, 30652, 30653, 30654 } },
	{ "Fire Elemental Totem", { 15439, 40830, 41337, 41346 } },
	{ "Earth Elemental Totem", { 15430, 24649, 39387, 40247 } },
	-- Water
	{ "Disease Cleansing Totem", { 5924 } },
	{ "Healing Stream Totem", { 3527, 3906, 3907, 3908, 3909, 14664, 15488, 18235, 31181, 31182, 31185, 34686, 36542, 37810, 38428, 47077, 8179, 3844, 3560, 10218, 14987, 18036, 23757 } },
	{ "Mana Tide Totem", { 10467, 11100, 11101, 17061 } },
	{ "Mana Spring Totem", { 3573, 7414, 7415, 7416, 15304, 15489, 31186, 31189, 31190 } },
	-- Earth
	{ "Earthbind Totem", { 2630, 22486, 40233 } },
	{ "Stoneclaw Totem", { 3579, 3911, 3912, 3913, 7398, 7399, 14870, 15478, 31120, 31121, 31122, 40258 } },
	{ "Stoneskin Totem", { 5873, 5919, 5920, 7366, 7367, 7368, 14663, 15470, 15474, 18177, 21994, 31175, 31176, 36550, 40267, 41967 } },
	{ "Strength of Earth Totem", { 5874, 5921, 5922, 7403, 15464, 15479, 21992, 30647, 31129, 40266 } },
	{ "Tremor Totem", { 5913, 41938, 41939 } },
	-- Air
	{ "Grounding Totem", { 5925 } },
	{ "Windfury Totem", { 6112, 7483, 7484, 14666, 15496, 15497, 22897, 41940, 41941 } },
	{ "Wrath of Air Totem", { 15447, 36556 } },
}
for _, entry in ipairs(totemNpcIds) do
	local data = totemData[string_lower(entry[1])]
	if data then
		for _, npcId in ipairs(entry[2]) do
			totemNpcIdsToTotemData[npcId] = data
		end
	end
end

function Gladdy:GetTotemData()
	return totemData, totemNameTotemData, totemSpellIdToPulse, totemNpcIdsToTotemData
end
