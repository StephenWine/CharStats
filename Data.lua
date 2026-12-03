CharStats = CharStats or {}
local _, _, _, tocVersion = GetBuildInfo()
CharStats.IS_CLASSIC = (tocVersion ~= nil and tocVersion >= 11300)

CharStats.Data = {}
local Data = CharStats.Data

local scanTip = CreateFrame("GameTooltip", "CharStatsScanTooltip", nil, "GameTooltipTemplate")
scanTip:SetOwner(WorldFrame, "ANCHOR_NONE")

local cachedBonuses = {}
local lastBroadcastTime = 0
local lastGroupCount = -1

CharStats.InspectedPlayer = nil
CharStats.InspectedStats = nil
CharStats.InspectedTalents = nil

function Data:InvalidateCache(unit)
    if unit then
        cachedBonuses[unit] = nil
    else
        cachedBonuses = {}
    end
end

local function Round(num, decimals)
    if not num then return 0 end
    local mult = 10 ^ (decimals or 2)
    return math.floor(num * mult + 0.5) / mult
end

local function MatchNum(str, pattern)
    local _, _, val = string.find(str, pattern)
    return val and tonumber(val) or nil
end

local BASE_STATS_60 = {
    WARRIOR = {
        Human = {120, 80, 110, 30, 47}, Dwarf = {122, 76, 113, 29, 46},
        NightElf = {117, 85, 109, 30, 47}, Gnome = {115, 83, 109, 35, 47},
        Orc = {123, 77, 112, 27, 50}, Undead = {119, 78, 111, 28, 52},
        Tauren = {125, 75, 112, 25, 49}, Troll = {121, 82, 111, 26, 48},
    },
    PALADIN = { Human = {105, 65, 100, 70, 78}, Dwarf = {107, 61, 103, 69, 77} },
    HUNTER = {
        Dwarf = {57, 121, 93, 64, 69}, NightElf = {52, 130, 89, 65, 70},
        Orc = {58, 122, 92, 62, 73}, Tauren = {60, 120, 92, 60, 72}, Troll = {56, 127, 91, 61, 71},
    },
    ROGUE = {
        Human = {80, 130, 75, 35, 52}, Dwarf = {82, 126, 78, 34, 51},
        NightElf = {77, 135, 74, 35, 52}, Gnome = {75, 133, 74, 40, 52},
        Orc = {83, 127, 77, 32, 55}, Undead = {79, 128, 76, 33, 57}, Troll = {81, 132, 76, 31, 53},
    },
    PRIEST = {
        Human = {35, 40, 50, 120, 131}, Dwarf = {37, 36, 53, 119, 130},
        NightElf = {32, 45, 49, 120, 131}, Undead = {34, 38, 51, 118, 136}, Troll = {36, 42, 51, 116, 132},
    },
    SHAMAN = { Orc = {88, 52, 97, 87, 103}, Tauren = {90, 50, 97, 85, 102}, Troll = {86, 57, 96, 86, 101} },
    MAGE = {
        Human = {30, 35, 45, 125, 126}, Gnome = {25, 38, 44, 130, 126},
        Undead = {29, 33, 46, 123, 131}, Troll = {31, 37, 46, 121, 127},
    },
    WARLOCK = {
        Human = {45, 50, 65, 110, 121}, Gnome = {40, 53, 64, 115, 121},
        Orc = {48, 47, 67, 107, 124}, Undead = {44, 48, 66, 108, 126},
    },
    DRUID = { NightElf = {62, 65, 69, 100, 111}, Tauren = {70, 55, 72, 95, 110} }
}
local function GetTalentRank(targetName)
    for t = 1, GetNumTalentTabs() do
        for i = 1, GetNumTalents(t) do
            local name, _, _, _, rank = GetTalentInfo(t, i)
            if name == targetName then return rank or 0 end
        end
    end
    return 0
end

local function GetTargetTalentRank(targetName)
    local data = CharStats.InspectedTalents
    local _, class = UnitClass("target")
    class = class or (data and data.class)
    local trees = class and CharStats.TalentTrees and CharStats.TalentTrees[class]
    if not data or not data.ranks or not trees then return 0 end
    for t = 1, 3 do
        local tree = trees[t]
        local rStr = data.ranks[t] or ""
        if tree and tree.talents then
            for i = 1, table.getn(tree.talents) do
                if tree.talents[i].name == targetName then
                    return tonumber(string.sub(rStr, i, i)) or 0
                end
            end
        end
    end
    return 0
end

local function GetUnitStats(unit, b)
    if unit == "player" then
        local _, str = UnitStat("player", 1)
        local _, agi = UnitStat("player", 2)
        local _, sta = UnitStat("player", 3)
        local _, int = UnitStat("player", 4)
        local _, spi = UnitStat("player", 5)
        return str or 0, agi or 0, sta or 0, int or 0, spi or 0
    end
    local _, class = UnitClass(unit)
    local _, race = UnitRace(unit)
    local lvl = UnitLevel(unit) or 60
    local scale = math.max(0.1, lvl / 60)
    local raceKey = string.gsub(race or "Human", " ", "")
    local base = (BASE_STATS_60[class] and BASE_STATS_60[class][raceKey]) or {60, 60, 60, 60, 60}

    local strMult, agiMult, staMult, intMult, spiMult = 1, 1, 1, 1, 1
    if raceKey == "Gnome" then intMult = intMult * 1.05 end
    if raceKey == "Human" then spiMult = spiMult * 1.05 end

    if class == "PALADIN" then
        local ds = GetTargetTalentRank("Divine Strength")
        if ds > 0 then strMult = strMult * (1 + ds * 0.02) end
        local di = GetTargetTalentRank("Divine Intellect")
        if di > 0 then intMult = intMult * (1 + di * 0.02) end
    elseif class == "HUNTER" then
        local lr = GetTargetTalentRank("Lightning Reflexes")
        if lr > 0 then agiMult = agiMult * (1 + lr * 0.03) end
    elseif class == "DRUID" then
        local hotw = GetTargetTalentRank("Heart of the Wild")
        if hotw > 0 then intMult = intMult * (1 + hotw * 0.04) end
    elseif class == "WARLOCK" then
        local de = GetTargetTalentRank("Demonic Embrace")
        if de > 0 then
            staMult = staMult * (1 + de * 0.03)
            spiMult = spiMult * (1 - de * 0.01)
        end
    end

    local str = math.floor((math.floor(base[1] * scale) + b.str + b.allStats) * strMult)
    local agi = math.floor((math.floor(base[2] * scale) + b.agi + b.allStats) * agiMult)
    local sta = math.floor((math.floor(base[3] * scale) + b.sta + b.allStats) * staMult)
    local int = math.floor((math.floor(base[4] * scale) + b.int + b.allStats) * intMult)
    local spi = math.floor((math.floor(base[5] * scale) + b.spi + b.allStats) * spiMult)
    return str, agi, sta, int, spi
end

local function GetCritFromSpellbook(spellNames)
    local i = 1
    while true do
        local spellName = GetSpellName(i, BOOKTYPE_SPELL)
        if not spellName then break end
        for j = 1, table.getn(spellNames) do
            if spellName == spellNames[j] then
                scanTip:ClearLines()
                scanTip:SetSpell(i, BOOKTYPE_SPELL)
                for line = 1, scanTip:NumLines() do
                    local textObj = getglobal("CharStatsScanTooltipTextLeft" .. line)
                    if textObj then
                        local text = textObj:GetText()
                        if text then
                            local val = MatchNum(text, "([%d%.]+)%% chance to crit")
                            if val then return val end
                            local val2 = MatchNum(text, "([%d%.]+)%% critical")
                            if val2 then return val2 end
                        end
                    end
                end
            end
        end
        i = i + 1
    end
    return 0
end
local function GetTalentBonuses(unit)
    local t = {
        meleeHit = 0, rangedHit = 0, meleeCrit = 0, rangedCrit = 0,
        def = 0, dodge = 0, parry = 0, block = 0,
        spellHit = 0, spellCrit = 0, holyCrit = 0, fireCrit = 0, destructionCrit = 0,
        healingCrit = 0, lightningCrit = 0,
        spellCritCategories = {},
        castingRegenPct = 0, felineSwiftness = 0, pathfinding = 0
    }
    local _, class = UnitClass(unit)
    local _, race = UnitRace(unit)
    if race == "Night Elf" then
        t.dodge = t.dodge + 1
    end
    if not class then return t end

    local function RankOf(tName)
        if unit == "player" then return GetTalentRank(tName) end
        return GetTargetTalentRank(tName)
    end

    if class == "WARRIOR" then
        t.meleeCrit = t.meleeCrit + RankOf("Cruelty")
        t.parry = t.parry + RankOf("Deflection")
        t.def = t.def + (RankOf("Anticipation") * 2)
        t.block = t.block + RankOf("Shield Specialization")
    elseif class == "HUNTER" then
        local sf = RankOf("Surefooted")
        t.meleeHit = t.meleeHit + sf
        t.rangedHit = t.rangedHit + sf
        local ls = RankOf("Lethal Shots")
        t.rangedCrit = t.rangedCrit + ls
        local ki = RankOf("Killer Instinct")
        t.meleeCrit = t.meleeCrit + ki
        t.rangedCrit = t.rangedCrit + ki
        t.parry = t.parry + RankOf("Deflection")
        t.pathfinding = RankOf("Pathfinding") * 3
    elseif class == "ROGUE" then
        t.meleeHit = t.meleeHit + RankOf("Precision")
        t.meleeCrit = t.meleeCrit + RankOf("Malice")
        t.dodge = t.dodge + RankOf("Lightning Reflexes")
        t.parry = t.parry + RankOf("Deflection")
    elseif class == "SHAMAN" then
        local ng = RankOf("Nature's Guidance")
        t.meleeHit = t.meleeHit + ng
        t.spellHit = t.spellHit + ng + (RankOf("Elemental Precision") * 2)
        t.meleeCrit = t.meleeCrit + RankOf("Thundering Strikes")
        t.dodge = t.dodge + RankOf("Anticipation")
        t.block = t.block + RankOf("Shield Specialization")
        local tm = RankOf("Tidal Mastery")
        local cot = RankOf("Call of Thunder")
        local cotVal = (cot == 5) and 6 or cot
        if tm > 0 then
            t.healingCrit = t.healingCrit + tm
            t.spellCritCategories["healingCrit"] = {
                title = "Healing Crit",
                bonus = tm,
                sources = { "Tidal Mastery (+" .. tm .. "%)" },
                spells = {
                    { name = "Healing Wave", icon = "Spell_Nature_MagicImmunity" },
                    { name = "Lesser Healing Wave", icon = "Spell_Nature_HealingWaveLesser" },
                    { name = "Chain Heal", icon = "Spell_Nature_HealingWaveGreater" },
                }
            }
        end
        if (tm + cotVal) > 0 then
            t.lightningCrit = t.lightningCrit + tm + cotVal
            local srcs = {}
            if tm > 0 then table.insert(srcs, "Tidal Mastery (+" .. tm .. "%)") end
            if cotVal > 0 then table.insert(srcs, "Call of Thunder (+" .. cotVal .. "%)") end
            t.spellCritCategories["lightningCrit"] = {
                title = "Lightning Crit",
                bonus = tm + cotVal,
                sources = srcs,
                spells = {
                    { name = "Lightning Bolt", icon = "Spell_Nature_Lightning" },
                    { name = "Chain Lightning", icon = "Spell_Nature_ChainLightning" },
                }
            }
        end
    elseif class == "MAGE" then
        t.spellHit = t.spellHit + (RankOf("Elemental Precision") * 2) + (RankOf("Arcane Focus") * 2)
        local ai = RankOf("Arcane Instability")
        if ai > 0 then
            t.spellCrit = t.spellCrit + ai
        end
        local cm = RankOf("Critical Mass")
        if cm > 0 then
            t.fireCrit = t.fireCrit + (cm * 2)
            t.spellCritCategories["fireCrit"] = {
                title = "Fire Crit",
                bonus = cm * 2,
                sources = { "Critical Mass (+" .. (cm * 2) .. "%)" },
                spells = {
                    { name = "Fireball", icon = "Spell_Fire_FlameBolt" },
                    { name = "Fire Blast", icon = "Spell_Fire_Fireball" },
                    { name = "Scorch", icon = "Spell_Fire_SoulBurn" },
                    { name = "Pyroblast", icon = "Spell_Fire_Fireball02" },
                    { name = "Flamestrike", icon = "Spell_Fire_SelfDestruct" },
                    { name = "Blast Wave", icon = "Spell_Holy_Excorcism_02" },
                }
            }
        end
        local inc = RankOf("Incinerate")
        if inc > 0 then
            t.spellCritCategories["incinerateCrit"] = {
                title = "Incinerate Crit",
                bonus = inc * 2,
                sources = { "Incinerate (+" .. (inc * 2) .. "%)" },
                spells = {
                    { name = "Fire Blast", icon = "Spell_Fire_Fireball" },
                    { name = "Scorch", icon = "Spell_Fire_SoulBurn" },
                }
            }
        end
        local iae = RankOf("Improved Arcane Explosion")
        if iae > 0 then
            t.spellCritCategories["arcaneExpCrit"] = {
                title = "Arcane Explosion Crit",
                bonus = iae * 2,
                sources = { "Improved Arcane Explosion (+" .. (iae * 2) .. "%)" },
                spells = {
                    { name = "Arcane Explosion", icon = "Spell_Nature_WispSplode" },
                }
            }
        end
        local ifs = RankOf("Improved Flamestrike")
        if ifs > 0 then
            t.spellCritCategories["flamestrikeCrit"] = {
                title = "Flamestrike Crit",
                bonus = ifs * 5,
                sources = { "Improved Flamestrike (+" .. (ifs * 5) .. "%)" },
                spells = {
                    { name = "Flamestrike", icon = "Spell_Fire_SelfDestruct" },
                }
            }
        end
        t.castingRegenPct = t.castingRegenPct + (RankOf("Arcane Meditation") * 5)
    elseif class == "PRIEST" then
        t.spellHit = t.spellHit + (RankOf("Shadow Focus") * 2)
        local hs = RankOf("Holy Specialization")
        if hs > 0 then
            t.holyCrit = t.holyCrit + hs
            t.spellCritCategories["holyCrit"] = {
                title = "Holy Crit",
                bonus = hs,
                sources = { "Holy Specialization (+" .. hs .. "%)" },
                spells = {
                    { name = "Flash Heal", icon = "Spell_Holy_FlashHeal" },
                    { name = "Heal", icon = "Spell_Holy_Heal" },
                    { name = "Greater Heal", icon = "Spell_Holy_GreaterHeal" },
                    { name = "Prayer of Healing", icon = "Spell_Holy_PrayerOfHealing02" },
                    { name = "Smite", icon = "Spell_Holy_HolySmite" },
                    { name = "Holy Fire", icon = "Spell_Holy_SearingLight" },
                    { name = "Holy Nova", icon = "Spell_Holy_HolyNova" },
                }
            }
        end
        t.castingRegenPct = t.castingRegenPct + (RankOf("Meditation") * 5)
    elseif class == "PALADIN" then
        t.meleeCrit = t.meleeCrit + RankOf("Conviction")
        t.meleeHit = t.meleeHit + RankOf("Precision")
        t.parry = t.parry + RankOf("Deflection")
        t.def = t.def + (RankOf("Anticipation") * 2)
        local hp = RankOf("Holy Power")
        if hp > 0 then
            t.holyCrit = t.holyCrit + hp
            t.spellCritCategories["holyCrit"] = {
                title = "Holy Crit",
                bonus = hp,
                sources = { "Holy Power (+" .. hp .. "%)" },
                spells = {
                    { name = "Flash of Light", icon = "Spell_Holy_FlashHeal" },
                    { name = "Holy Light", icon = "Spell_Holy_HolyBolt" },
                    { name = "Holy Shock", icon = "Spell_Holy_SearingLight" },
                    { name = "Judgement of Righteousness", icon = "Spell_Holy_RighteousFury" },
                    { name = "Exorcism", icon = "Spell_Holy_Excorcism_02" },
                    { name = "Holy Wrath", icon = "Spell_Holy_Excorcism" },
                    { name = "Hammer of Wrath", icon = "Ability_ThunderClap" },
                }
            }
        end
    elseif class == "WARLOCK" then
        t.spellHit = t.spellHit + (RankOf("Suppression") * 2)
        local dev = RankOf("Devastation")
        if dev > 0 then
            t.destructionCrit = t.destructionCrit + dev
            t.spellCritCategories["destructionCrit"] = {
                title = "Destruction Crit",
                bonus = dev,
                sources = { "Devastation (+" .. dev .. "%)" },
                spells = {
                    { name = "Shadow Bolt", icon = "Spell_Shadow_ShadowBolt" },
                    { name = "Immolate", icon = "Spell_Fire_Immolation" },
                    { name = "Searing Pain", icon = "Spell_Fire_SoulBurn" },
                    { name = "Soul Fire", icon = "Spell_Fire_Fireball02" },
                    { name = "Shadowburn", icon = "Spell_Shadow_ScourgeBuild" },
                    { name = "Conflagrate", icon = "Spell_Fire_Fireball" },
                }
            }
        end
        local isp = RankOf("Improved Searing Pain")
        if isp > 0 then
            t.spellCritCategories["searingPainCrit"] = {
                title = "Searing Pain Crit",
                bonus = isp * 2,
                sources = { "Improved Searing Pain (+" .. (isp * 2) .. "%)" },
                spells = {
                    { name = "Searing Pain", icon = "Spell_Fire_SoulBurn" },
                }
            }
        end
    elseif class == "DRUID" then
        local imf = RankOf("Improved Moonfire")
        if imf > 0 then
            t.spellCritCategories["moonfireCrit"] = {
                title = "Moonfire Crit",
                bonus = imf * 2,
                sources = { "Improved Moonfire (+" .. (imf * 2) .. "%)" },
                spells = {
                    { name = "Moonfire", icon = "Spell_Nature_StarFall" },
                }
            }
        end
        local irg = RankOf("Improved Regrowth")
        if irg > 0 then
            t.spellCritCategories["regrowthCrit"] = {
                title = "Regrowth Crit",
                bonus = irg * 10,
                sources = { "Improved Regrowth (+" .. (irg * 10) .. "%)" },
                spells = {
                    { name = "Regrowth", icon = "Spell_Nature_ResistNature" },
                }
            }
        end
        t.castingRegenPct = t.castingRegenPct + (RankOf("Reflection") * 5)
        t.felineSwiftness = RankOf("Feline Swiftness") * 15
    end
    return t
end

local function GetRidingGearBonus(unit)
    local gearBonus = 0
    for slot = 13, 14 do
        local link = GetInventoryItemLink(unit, slot)
        if link and string.find(link, "item:11122:") then gearBonus = gearBonus + 3 end
    end
    local glovesLink = GetInventoryItemLink(unit, 10)
    if glovesLink then
        local _, _, enchantId = string.find(glovesLink, "item:%d+:(%d+):")
        if enchantId == "930" then gearBonus = gearBonus + 2 end
    end
    local bootsLink = GetInventoryItemLink(unit, 8)
    if bootsLink then
        local _, _, enchantId = string.find(bootsLink, "item:%d+:(%d+):")
        if enchantId == "464" then gearBonus = gearBonus + 4 end
    end
    return gearBonus
end
CharStats.SyncedTalents = {
    wisdomRank = 0, mightRank = 0, totemRank = 0, enhTotemRank = 0,
    motwRank = 0, thornsRank = 0, fortRank = 0, spiritRank = 0,
}

local SYNC_CHANNEL_NAME = "CharStatsSync"

function Data:InitHiddenSyncChannel()
    if CharStats.IS_CLASSIC then return end
    local id = GetChannelName(SYNC_CHANNEL_NAME)
    if not id or id == 0 then
        JoinChannelByName(SYNC_CHANNEL_NAME)
        id = GetChannelName(SYNC_CHANNEL_NAME)
    end
    if id and id > 0 and DEFAULT_CHAT_FRAME and RemoveChatWindowChannel then
        RemoveChatWindowChannel(DEFAULT_CHAT_FRAME:GetID(), SYNC_CHANNEL_NAME)
    end
end

local function SendHiddenChannelMsg(msg)
    if CharStats.IS_CLASSIC then return end
    local id = GetChannelName(SYNC_CHANNEL_NAME)
    if not id or id == 0 then
        Data:InitHiddenSyncChannel()
        id = GetChannelName(SYNC_CHANNEL_NAME)
    end
    if id and id > 0 then
        SendChatMessage("CSYNC:" .. msg, "CHANNEL", nil, id)
    end
end

local function SendAddonMsgCompat(msg, channel, target)
    if C_ChatInfo and C_ChatInfo.SendAddonMessage then
        C_ChatInfo.SendAddonMessage("CHARSTATS", msg, channel, target)
    elseif SendAddonMessage then
        SendAddonMessage("CHARSTATS", msg, channel, target)
    end
end

local function SendComm(msg)
    if IsInRaid and IsInRaid() then
        SendAddonMsgCompat(msg, "RAID")
    elseif (GetNumRaidMembers and GetNumRaidMembers() > 0) then
        SendAddonMsgCompat(msg, "RAID")
    elseif (IsInGroup and IsInGroup()) or (GetNumPartyMembers and GetNumPartyMembers() > 0) then
        SendAddonMsgCompat(msg, "PARTY")
    end
    if IsInGuild() then
        SendAddonMsgCompat(msg, "GUILD")
    end
end

function Data:BroadcastTalents(force)
    local now = GetTime()
    local groupCount = (GetNumGroupMembers and GetNumGroupMembers()) or ((GetNumRaidMembers and GetNumRaidMembers() or 0) + (GetNumPartyMembers and GetNumPartyMembers() or 0))
    if not force then
        if groupCount == lastGroupCount and (now - lastBroadcastTime) < 10 then
            return
        end
    end
    lastGroupCount = groupCount
    lastBroadcastTime = now

    local _, class = UnitClass("player")
    local payload = nil
    if class == "PALADIN" then
        local w = GetTalentRank("Improved Blessing of Wisdom")
        local m = GetTalentRank("Improved Blessing of Might")
        if w > CharStats.SyncedTalents.wisdomRank then CharStats.SyncedTalents.wisdomRank = w end
        if m > CharStats.SyncedTalents.mightRank then CharStats.SyncedTalents.mightRank = m end
        payload = string.format("WIS:%d;MIG:%d", w, m)
    elseif class == "SHAMAN" then
        local t = GetTalentRank("Restorative Totems")
        local e = GetTalentRank("Enhancing Totems")
        if t > CharStats.SyncedTalents.totemRank then CharStats.SyncedTalents.totemRank = t end
        if e > CharStats.SyncedTalents.enhTotemRank then CharStats.SyncedTalents.enhTotemRank = e end
        payload = string.format("TOT:%d;ENH:%d", t, e)
    elseif class == "DRUID" then
        local mw = GetTalentRank("Improved Mark of the Wild")
        local th = GetTalentRank("Improved Thorns")
        if mw > CharStats.SyncedTalents.motwRank then CharStats.SyncedTalents.motwRank = mw end
        if th > CharStats.SyncedTalents.thornsRank then CharStats.SyncedTalents.thornsRank = th end
        payload = string.format("MOTW:%d;THO:%d", mw, th)
    elseif class == "PRIEST" then
        local f = GetTalentRank("Improved Power Word: Fortitude")
        local s = GetTalentRank("Improved Divine Spirit")
        if f > CharStats.SyncedTalents.fortRank then CharStats.SyncedTalents.fortRank = f end
        if s > CharStats.SyncedTalents.spiritRank then CharStats.SyncedTalents.spiritRank = s end
        payload = string.format("FORT:%d;SPI:%d", f, s)
    end
    if payload and groupCount > 0 then
        if (IsInRaid and IsInRaid()) or (GetNumRaidMembers and GetNumRaidMembers() > 0) then
            SendAddonMsgCompat(payload, "RAID")
        else
            SendAddonMsgCompat(payload, "PARTY")
        end
    end
end

function Data:LoadSelfInspectData()
    local _, class = UnitClass("player")
    local pts = {}
    local ranks = {}
    for t = 1, 3 do
        local a1, a2, a3, a4, a5 = GetTalentTabInfo(t)
        local points = CharStats.IS_CLASSIC and a5 or a3
        pts[t] = tonumber(points) or 0
        local rStr = ""
        for i = 1, GetNumTalents(t) do
            local _, _, _, _, rank = GetTalentInfo(t, i)
            rStr = rStr .. tostring(rank or 0)
        end
        ranks[t] = rStr
    end
    CharStats.InspectedPlayer = UnitName("player")
    CharStats.InspectedStats = nil
    CharStats.InspectedTalents = {
        class = class or "WARRIOR",
        points = pts,
        ranks = ranks
    }
    self:InvalidateCache("target")
    if CharStats.UpdateInspectTalentsUI then
        CharStats.UpdateInspectTalentsUI()
    end
end

function Data:RequestInspectData(targetName)
    if not targetName then return end
    CharStats.InspectedPlayer = targetName
    CharStats.InspectedStats = nil
    CharStats.InspectedTalents = nil
    self:InvalidateCache("target")

    if targetName == UnitName("player") or UnitIsUnit("target", "player") then
        self:LoadSelfInspectData()
        return
    end
    SendComm("REQ:" .. targetName)
    if CharStats.IS_CLASSIC then
        if UnitIsPlayer("target") and UnitFactionGroup("target") == UnitFactionGroup("player") then
            SendAddonMsgCompat("REQ:" .. targetName, "WHISPER", targetName)
        end
    else
        SendHiddenChannelMsg("REQ:" .. targetName)
    end
end

function Data:PushStatsOnGearChange()
    self:InvalidateCache("player")
    local inGroup = (IsInRaid and IsInRaid()) or (IsInGroup and IsInGroup()) or (GetNumRaidMembers and GetNumRaidMembers() > 0) or (GetNumPartyMembers and GetNumPartyMembers() > 0)
    if inGroup or IsInGuild() then
        self:SendMyInspectData(nil)
    end
end

function Data:SendMyInspectData(requester)
    local myName = UnitName("player")
    local _, class = UnitClass("player")
    local s = string.format(
        "STATS:%s;%s;%s;%s;%s;%s;%s;%s;%s;%s;%s;%s;%s;%s;%s;%s;%s;%s;%s;%s;%s;%s;%s;%s;%s;%s",
        myName,
        tostring(self:GetMovementSpeed("player")), tostring(self:GetMountSpeed("player")),
        tostring(self:GetMeleeAP("player")), tostring(self:GetMeleeCrit("player")), tostring(self:GetMeleeHitBonus("player")), tostring(self:GetMeleeMissBoss("player")), tostring(self:GetMeleeSpeed("player")),
        tostring(self:GetRangedAP("player")), tostring(self:GetRangedCrit("player")), tostring(self:GetRangedHitBonus("player")), tostring(self:GetRangedMissBoss("player")), tostring(self:GetRangedSpeed("player")),
        tostring(self:GetArmor("player")), tostring(self:GetDefense("player")), tostring(self:GetDodge("player")), tostring(self:GetParry("player")), tostring(self:GetBlock("player")), tostring(self:GetAvoidance("player")),
        tostring(self:GetSpellDamage("player")), tostring(self:GetHealingPower("player")), tostring(self:GetSpellCrit("player")), tostring(self:GetSpellHitBonus("player")), tostring(self:GetMP5("player")),
        string.format("%d/%d/%d/%d/%d/%d", self:GetSchoolDamage("arcane","player"), self:GetSchoolDamage("fire","player"), self:GetSchoolDamage("frost","player"), self:GetSchoolDamage("holy","player"), self:GetSchoolDamage("nature","player"), self:GetSchoolDamage("shadow","player")),
        class or "WARRIOR"
    )

    local tabPts = {}
    local tabRanks = {}
    for t = 1, 3 do
        local a1, a2, a3, a4, a5 = GetTalentTabInfo(t)
        local points = CharStats.IS_CLASSIC and a5 or a3
        table.insert(tabPts, tostring(tonumber(points) or 0))
        local rStr = ""
        for i = 1, GetNumTalents(t) do
            local _, _, _, _, rank = GetTalentInfo(t, i)
            rStr = rStr .. tostring(rank or 0)
        end
        table.insert(tabRanks, rStr)
    end
    local talMsg = string.format("TAL:%s;%s;%s;%s", myName, class or "WARRIOR", table.concat(tabPts, "/"), table.concat(tabRanks, "~"))

    SendComm(s)
    SendComm(talMsg)
    if requester and requester ~= "" and requester ~= myName then
        local cleanTarget = string.gsub(requester, "%-.*$", "")
        if CharStats.IS_CLASSIC then
            SendAddonMsgCompat(s, "WHISPER", cleanTarget)
            SendAddonMsgCompat(talMsg, "WHISPER", cleanTarget)
        else
            SendHiddenChannelMsg(s)
            SendHiddenChannelMsg(talMsg)
        end
    end
end

local function SplitStr(str, sep)
    local res = {}
    local start = 1
    while true do
        local pos = string.find(str, sep, start, true)
        if not pos then
            table.insert(res, string.sub(str, start))
            break
        end
        table.insert(res, string.sub(str, start, pos - 1))
        start = pos + string.len(sep)
    end
    return res
end

function Data:OnAddonMessage(prefix, msg, sender)
    if prefix ~= "CHARSTATS" or not msg then return end
    local changed = false

    local w = MatchNum(msg, "WIS:(%d+)")
    if w and w > CharStats.SyncedTalents.wisdomRank then CharStats.SyncedTalents.wisdomRank = w; changed = true end
    local m = MatchNum(msg, "MIG:(%d+)")
    if m and m > CharStats.SyncedTalents.mightRank then CharStats.SyncedTalents.mightRank = m; changed = true end
    local t = MatchNum(msg, "TOT:(%d+)")
    if t and t > CharStats.SyncedTalents.totemRank then CharStats.SyncedTalents.totemRank = t; changed = true end
    local mw = MatchNum(msg, "MOTW:(%d+)")
    if mw and mw > CharStats.SyncedTalents.motwRank then CharStats.SyncedTalents.motwRank = mw; changed = true end
    local th = MatchNum(msg, "THO:(%d+)")
    if th and th > CharStats.SyncedTalents.thornsRank then CharStats.SyncedTalents.thornsRank = th; changed = true end
    local f = MatchNum(msg, "FORT:(%d+)")
    if f and f > CharStats.SyncedTalents.fortRank then CharStats.SyncedTalents.fortRank = f; changed = true end
    local s = MatchNum(msg, "SPI:(%d+)")
    if s and s > CharStats.SyncedTalents.spiritRank then CharStats.SyncedTalents.spiritRank = s; changed = true end
    if changed then self:InvalidateCache("player") end

    if msg == "PING" then
        local ver = CharStats.IS_CLASSIC and "1.14" or "1.12"
        SendComm("PONG:" .. ver)
        return
    end

    if string.sub(msg, 1, 5) == "PONG:" then
        if sender then
            local cleanSender = string.gsub(sender, "%-.*$", "")
            CharStats.AddonUsers = CharStats.AddonUsers or {}
            CharStats.AddonUsers[cleanSender] = string.sub(msg, 6)
        end
        return
    end

    if msg == "AMMO_REQ" then
        local _, class = UnitClass("player")
        if class == "HUNTER" or class == "WARRIOR" or class == "ROGUE" then
            local ammoName, minLvl = self:GetUnitAmmoInfo("player")
            local lvl = UnitLevel("player") or 60
            local hasRangedAmmoWeapon = (class == "HUNTER") and 1 or (self:UnitUsesAmmo("player") and 1 or 0)
            SendComm(string.format("AMMO_RESP:%s;%s;%d;%s;%d;%d", UnitName("player") or "?", class, lvl, ammoName or "NONE", minLvl or 0, hasRangedAmmoWeapon))
        end
        return
    end

    if string.sub(msg, 1, 10) == "AMMO_RESP:" then
        local p = SplitStr(string.sub(msg, 11), ";")
        if p and p[1] then
            CharStats.SyncedAmmo = CharStats.SyncedAmmo or {}
            CharStats.SyncedAmmo[p[1]] = {
                class = p[2] or "HUNTER",
                lvl = tonumber(p[3]) or 60,
                name = (p[4] and p[4] ~= "NONE") and p[4] or nil,
                minLvl = tonumber(p[5]) or 0,
                usesAmmo = (tonumber(p[6]) == 1)
            }
        end
        return
    end

    if string.sub(msg, 1, 4) == "REQ:" then
        local target = string.gsub(string.sub(msg, 5), "%-.*$", "")
        if target == UnitName("player") then
            self:SendMyInspectData(sender)
        end
        return
    end

    if string.sub(msg, 1, 6) == "STATS:" then
        local p = SplitStr(string.sub(msg, 7), ";")
        if p[1] and p[1] == CharStats.InspectedPlayer then
            local sch = SplitStr(p[25] or "0/0/0/0/0/0", "/")
            CharStats.InspectedStats = {
                move = p[2], mount = p[3],
                mAP = p[4], mCrit = p[5], mHit = p[6], mMiss = p[7], mSpd = p[8],
                rAP = p[9], rCrit = p[10], rHit = p[11], rMiss = p[12], rSpd = p[13],
                armor = p[14], def = p[15], dodge = p[16], parry = p[17], block = p[18], avoid = p[19],
                sDmg = p[20], heal = p[21], sCrit = p[22], sHit = p[23], mp5 = p[24],
                arcane = sch[1], fire = sch[2], frost = sch[3], holy = sch[4], nature = sch[5], shadow = sch[6],
                class = p[26]
            }
        end
        return
    end

    if string.sub(msg, 1, 4) == "TAL:" then
        local p = SplitStr(string.sub(msg, 5), ";")
        local who = p[1]
        if who and who == CharStats.InspectedPlayer then
            local pts = SplitStr(p[3] or "0/0/0", "/")
            local ranks = SplitStr(p[4] or "~~", "~")
            CharStats.InspectedTalents = {
                class = p[2] or "WARRIOR",
                points = { tonumber(pts[1]) or 0, tonumber(pts[2]) or 0, tonumber(pts[3]) or 0 },
                ranks = { ranks[1] or "", ranks[2] or "", ranks[3] or "" }
            }
            self:InvalidateCache("target")
            if CharStats.UpdateInspectTalentsUI then
                CharStats.UpdateInspectTalentsUI()
            end
            if CharStats.RefreshAllPanels then
                CharStats.RefreshAllPanels()
            end
        end
    end
end
    local function ParseTooltipText(text, b, isBuff)
    if not text or text == "" then return end
    local cleanText = string.gsub(text, "|c%x%x%x%x%x%x%x%x", "")
    cleanText = string.gsub(cleanText, "|r", "")
    local lowerText = string.lower(cleanText)
    local v = nil

    v = MatchNum(lowerText, "%+(%d+) strength") or MatchNum(lowerText, "strength %+(%d+)")
    if v then b.str = b.str + v end

    v = MatchNum(lowerText, "%+(%d+) agility") or MatchNum(lowerText, "agility %+(%d+)")
    if v then b.agi = b.agi + v end

    v = MatchNum(lowerText, "%+(%d+) stamina") or MatchNum(lowerText, "stamina %+(%d+)")
    if v then b.sta = b.sta + v end

    v = MatchNum(lowerText, "%+(%d+) intellect") or MatchNum(lowerText, "intellect %+(%d+)")
    if v then b.int = b.int + v end

    v = MatchNum(lowerText, "%+(%d+) spirit") or MatchNum(lowerText, "spirit %+(%d+)")
    if v then b.spi = b.spi + v end

    v = MatchNum(lowerText, "%+(%d+) all stats") or MatchNum(lowerText, "all attributes by (%d+)")
    if v then b.allStats = b.allStats + v end

    v = MatchNum(lowerText, "%+(%d+) attack power")
    if v and not string.find(lowerText, "ranged") then b.ap = b.ap + v end

    v = MatchNum(lowerText, "melee attack power by (%d+)")
    if v then
        b.meleeAP = b.meleeAP + v
    else
        v = MatchNum(lowerText, "ranged attack power by (%d+)")
        if v then
            b.rap = b.rap + v
        else
            v = MatchNum(lowerText, "attack power.-by (%d+)")
            if v then b.ap = b.ap + v end
        end
    end

    v = MatchNum(lowerText, "%+(%d+) ranged attack power")
    if v then b.rap = b.rap + v end
    v = MatchNum(lowerText, "ranged attack speed by (%d+)%%")
    if v then b.rangedHaste = b.rangedHaste + v end

    v = MatchNum(lowerText, "critical strike by (%d+)%%")
    if v and not string.find(lowerText, "spells") then b.meleeCrit = b.meleeCrit + v end
    v = MatchNum(lowerText, "%+(%d+)%% critical strike")
    if v and not string.find(lowerText, "spell") then b.meleeCrit = b.meleeCrit + v end

    v = MatchNum(lowerText, "increased defense %+(%d+)")
    if v then b.def = b.def + v end
    v = MatchNum(lowerText, "defense %+(%d+)")
    if v and not string.find(lowerText, "increased defense") then b.def = b.def + v end
    v = MatchNum(lowerText, "chance to dodge an attack by (%d+)%%") or MatchNum(lowerText, "dodge %+(%d+)%%")
    if v then b.dodge = b.dodge + v end
    v = MatchNum(lowerText, "armor %+(%d+)")
    if v then b.armor = b.armor + v end
    v = MatchNum(lowerText, "chance to parry an attack by (%d+)%%")
    if v then b.parry = b.parry + v end
    v = MatchNum(lowerText, "chance to block attacks with your shield by (%d+)%%")
    if v then b.block = b.block + v end

    v = MatchNum(lowerText, "chance to hit with ranged weapons by (%d+)%%")
    if v then
        b.rangedHit = b.rangedHit + v
    else
        v = MatchNum(lowerText, "chance to hit by (%d+)%%")
        if v and not string.find(lowerText, "with spells") then
            b.meleeHit = b.meleeHit + v
            b.rangedHit = b.rangedHit + v
        end
    end
    v = MatchNum(lowerText, "%+(%d+)%% hit")
    if v and not string.find(lowerText, "spell") and not string.find(lowerText, "ranged") then
        b.meleeHit = b.meleeHit + v
        b.rangedHit = b.rangedHit + v
    end
    v = MatchNum(lowerText, "%+(%d+)%% ranged hit")
    if v then b.rangedHit = b.rangedHit + v end

    v = MatchNum(lowerText, "chance to hit with spells by (%d+)%%") or MatchNum(lowerText, "%+(%d+)%% spell hit")
    if v then b.spellHit = b.spellHit + v end

    local hSplit = MatchNum(lowerText, "%+(%d+) healing and %+%d+ spell damage")
    local sSplit = MatchNum(lowerText, "%+%d+ healing and %+(%d+) spell damage")
    if hSplit and sSplit then
        b.heal = b.heal + hSplit
        b.spellDmg = b.spellDmg + sSplit
    else
        v = MatchNum(lowerText, "damage and healing done by magical spells and effects by up to (%d+)")
            or MatchNum(lowerText, "damage and healing done by magical spells and effects by (%d+)")
            or MatchNum(lowerText, "damage and healing done by spells and effects by up to (%d+)")
            or MatchNum(lowerText, "%+(%d+) spell damage and healing")
            or MatchNum(lowerText, "healing and spell damage %+(%d+)")
            or MatchNum(lowerText, "spell power %+(%d+)")
            or MatchNum(lowerText, "%+(%d+) spell power")
        if v then
            b.spellDmg = b.spellDmg + v
            b.heal = b.heal + v
        end

        if not string.find(lowerText, "healing") then
            v = MatchNum(lowerText, "%+(%d+) spell damage")
                or MatchNum(lowerText, "spell damage %+(%d+)")
                or MatchNum(lowerText, "spell damage increased by up to (%d+)")
                or MatchNum(lowerText, "increases spell damage by up to (%d+)")
                or MatchNum(lowerText, "increases spell damage by (%d+)")
                or MatchNum(lowerText, "damage done by magical spells and effects by up to (%d+)")
            if v then b.spellDmg = b.spellDmg + v end
        end

        if not string.find(lowerText, "damage") then
            v = MatchNum(lowerText, "healing done by spells and effects by up to (%d+)")
                or MatchNum(lowerText, "healing done by magical spells and effects by up to (%d+)")
                or MatchNum(lowerText, "increases healing done by up to (%d+)")
                or MatchNum(lowerText, "increases healing done by spells and effects by up to (%d+)")
                or MatchNum(lowerText, "increases healing by up to (%d+)")
                or MatchNum(lowerText, "healing increased by up to (%d+)")
                or MatchNum(lowerText, "%+(%d+) healing spells")
                or MatchNum(lowerText, "healing spells %+(%d+)")
                or MatchNum(lowerText, "healing power %+(%d+)")
                or MatchNum(lowerText, "%+(%d+) healing power")
                or MatchNum(lowerText, "healing %+(%d+)")
                or MatchNum(lowerText, "%+(%d+) healing")
            if v then b.heal = b.heal + v end
        end
    end

    v = MatchNum(lowerText, "damage done by arcane spells and effects by up to (%d+)")
        or MatchNum(lowerText, "%+(%d+) arcane spell damage")
        or MatchNum(lowerText, "arcane damage %+(%d+)")
    if v then b.arcane = b.arcane + v end

    v = MatchNum(lowerText, "damage done by fire spells and effects by up to (%d+)")
        or MatchNum(lowerText, "%+(%d+) fire spell damage")
        or MatchNum(lowerText, "fire damage %+(%d+)")
    if v then b.fire = b.fire + v end

    v = MatchNum(lowerText, "damage done by frost spells and effects by up to (%d+)")
        or MatchNum(lowerText, "%+(%d+) frost spell damage")
        or MatchNum(lowerText, "frost damage %+(%d+)")
    if v then b.frost = b.frost + v end

    v = MatchNum(lowerText, "damage done by holy spells and effects by up to (%d+)")
        or MatchNum(lowerText, "%+(%d+) holy spell damage")
        or MatchNum(lowerText, "holy damage %+(%d+)")
    if v then b.holy = b.holy + v end

    v = MatchNum(lowerText, "damage done by nature spells and effects by up to (%d+)")
        or MatchNum(lowerText, "%+(%d+) nature spell damage")
        or MatchNum(lowerText, "nature damage %+(%d+)")
    if v then b.nature = b.nature + v end

    v = MatchNum(lowerText, "damage done by shadow spells and effects by up to (%d+)")
        or MatchNum(lowerText, "%+(%d+) shadow spell damage")
        or MatchNum(lowerText, "shadow damage %+(%d+)")
    if v then b.shadow = b.shadow + v end

    v = MatchNum(lowerText, "critical strike chance with spells and melee attacks increased by (%d+)%%")
        or MatchNum(lowerText, "critical strike chance with spells and attacks by (%d+)%%")
    if v then b.spellCrit = b.spellCrit + v; b.meleeCrit = b.meleeCrit + v end

    v = MatchNum(lowerText, "critical strike with spells by (%d+)%%")
        or MatchNum(lowerText, "critical hit with spells by (%d+)%%")
        or MatchNum(lowerText, "critical chance of spells by (%d+)%%")
        or MatchNum(lowerText, "spell critical chance by (%d+)%%")
        or MatchNum(lowerText, "%+(%d+)%% spell critical strike")
    if v then b.spellCrit = b.spellCrit + v end

    v = MatchNum(lowerText, "critical strike with holy spells by (%d+)%%")
    if v then b.holyCrit = b.holyCrit + v end

    v = MatchNum(lowerText, "restores (%d+) mana per 5 sec")
        or MatchNum(lowerText, "mana regen (%d+) per 5 sec")
        or MatchNum(lowerText, "%+(%d+) mana every 5 sec")
    if v then b.mp5 = b.mp5 + v end

    v = MatchNum(lowerText, "restores (%d+) mana every 5 seconds")
    if v then
        if isBuff then
            local _, class = UnitClass("player")
            local wisRank = (class == "PALADIN") and GetTalentRank("Improved Blessing of Wisdom") or CharStats.SyncedTalents.wisdomRank
            if wisRank and wisRank > 0 then v = v * (1 + (wisRank * 0.10)) end
        end
        b.mp5 = b.mp5 + v
    end

    v = MatchNum(lowerText, "restores (%d+) mana every 2 seconds")
    if v then
        v = v * 2.5
        if isBuff then
            local _, class = UnitClass("player")
            local totRank = (class == "SHAMAN") and GetTalentRank("Restorative Totems") or CharStats.SyncedTalents.totemRank
            if totRank and totRank > 0 then v = v * (1 + (totRank * 0.05)) end
        end
        b.mp5 = b.mp5 + v
    end

    v = MatchNum(lowerText, "allows (%d+)%% of your mana regeneration to continue while casting")
        or MatchNum(lowerText, "(%d+)%% of your mana regeneration continuing while casting")
    if v then b.castingRegenPct = b.castingRegenPct + v end

    if string.find(lowerText, "mana regeneration increased by 400%%") then
        b.spiritRegenMult = 4
        b.castingRegenPct = 100
    end

    v = MatchNum(lowerText, "movement speed by (%d+)%% while in bear, cat, or travel form")
    if v then b.druidFormSetSpeed = b.druidFormSetSpeed + v end
end

local function ScanAllBonuses(unit)
    unit = unit or "player"
    if cachedBonuses[unit] then return cachedBonuses[unit] end

    local b = {
        str = 0, agi = 0, sta = 0, int = 0, spi = 0, allStats = 0,
        ap = 0, meleeAP = 0, rap = 0, meleeCrit = 0, rangedCrit = 0, armor = 0, def = 0, dodge = 0, parry = 0, block = 0,
        meleeHit = 0, rangedHit = 0, spellHit = 0, spellDmg = 0, heal = 0,
        spellCrit = 0, holyCrit = 0, fireCrit = 0, destructionCrit = 0, healingCrit = 0, lightningCrit = 0,
        spellCritCategories = {},
        mp5 = 0, castingRegenPct = 0, spiritRegenMult = 1,
        arcane = 0, fire = 0, frost = 0, holy = 0, nature = 0, shadow = 0,
        moveBonus = 0, mountBonus = 0, druidFormSetSpeed = 0, rangedHaste = 0,
        mhSpeed = 0, ohSpeed = 0, rSpeed = 0,
        inTravelForm = false, inCatForm = false, inBearForm = false, hasCheetah = false
    }
    local countedSetBonuses = {}

    for slot = 1, 18 do
        if GetInventoryItemLink(unit, slot) then
            scanTip:ClearLines()
            scanTip:SetInventoryItem(unit, slot)
            for line = 1, scanTip:NumLines() do
                local rightObj = getglobal("CharStatsScanTooltipTextRight" .. line)
                if rightObj then
                    local rText = rightObj:GetText()
                    if rText then
                        local spd = MatchNum(rText, "Speed ([%d%.]+)")
                        if spd then
                            if slot == 16 then
                                b.mhSpeed = spd
                            elseif slot == 17 then
                                local l1 = getglobal("CharStatsScanTooltipTextLeft2") and string.lower(getglobal("CharStatsScanTooltipTextLeft2"):GetText() or "") or ""
                                local l2 = getglobal("CharStatsScanTooltipTextLeft3") and string.lower(getglobal("CharStatsScanTooltipTextLeft3"):GetText() or "") or ""
                                local slotType = l1 .. " " .. l2
                                local isOffhandWeapon = (string.find(slotType, "one%-hand") or string.find(slotType, "off hand")) and not string.find(slotType, "held in off%-hand") and not string.find(slotType, "shield")
                                if isOffhandWeapon then
                                    b.ohSpeed = spd
                                end
                            elseif slot == 18 then
                                b.rSpeed = spd
                            end
                        end
                    end
                end
                local textObj = getglobal("CharStatsScanTooltipTextLeft" .. line)
                if textObj then
                    local text = textObj:GetText()
                    if text then
                        local arm = MatchNum(text, "^(%d+) Armor$")
                        if arm then b.armor = b.armor + arm end

                        local isSetLine = string.find(text, "Set:")
                        local shouldCount = true
                        if isSetLine then
                            if countedSetBonuses[text] then
                                shouldCount = false
                            else
                                countedSetBonuses[text] = true
                            end
                            local r, g, _ = textObj:GetTextColor()
                            if r < 0.6 and g < 0.6 then shouldCount = false end
                        end
                        if shouldCount and not string.find(text, "^Use:") and not string.find(text, "^Chance on hit:") then
                            ParseTooltipText(text, b, false)
                        end
                    end
                end
            end
        end
    end

    for i = 0, 31 do
        local hasBuff = false
        local buffName = ""
        scanTip:ClearLines()
        if unit == "player" and not CharStats.IS_CLASSIC then
            local buffIndex = GetPlayerBuff(i, "HELPFUL")
            if buffIndex >= 0 then
                hasBuff = true
                scanTip:SetPlayerBuff(buffIndex)
            end
        else
            if UnitBuff(unit, i + 1) then
                hasBuff = true
                scanTip:SetUnitBuff(unit, i + 1)
            end
        end

        if hasBuff then
            buffName = getglobal("CharStatsScanTooltipTextLeft1") and getglobal("CharStatsScanTooltipTextLeft1"):GetText() or ""
            if buffName == "Travel Form" then b.inTravelForm = true end
            if buffName == "Cat Form" then b.inCatForm = true end
            if buffName == "Bear Form" or buffName == "Dire Bear Form" then b.inBearForm = true end
            if buffName == "Aspect of the Cheetah" or buffName == "Aspect of the Pack" then
                b.hasCheetah = true
                if 30 > b.moveBonus then b.moveBonus = 30 end
            end

            for line = 1, scanTip:NumLines() do
                local textObj = getglobal("CharStatsScanTooltipTextLeft" .. line)
                if textObj then
                    local text = textObj:GetText()
                    if text then
                        ParseTooltipText(text, b, true)
                        local mVal = MatchNum(text, "Increases speed by (%d+)%%")
                        if mVal and mVal > b.mountBonus then b.mountBonus = mVal end
                        local rVal1 = MatchNum(text, "[Ii]ncreases.-movement speed.-by (%d+)%%")
                        if rVal1 and rVal1 > b.moveBonus then b.moveBonus = rVal1 end
                        local rVal2 = MatchNum(text, "[Mm]ovement speed increased by (%d+)%%")
                        if rVal2 and rVal2 > b.moveBonus then b.moveBonus = rVal2 end
                        local rVal3 = MatchNum(text, "(%d+)%% increased movement speed")
                        if rVal3 and rVal3 > b.moveBonus then b.moveBonus = rVal3 end
                        if string.find(text, "Blue Dragon") then b.castingRegenPct = 100 end
                    end
                end
            end
        end
    end

    b.slowPct = 0
    for i = 0, 31 do
        local hasDebuff = false
        scanTip:ClearLines()
        if unit == "player" and not CharStats.IS_CLASSIC then
            local debuffIndex = GetPlayerBuff(i, "HARMFUL")
            if debuffIndex >= 0 then
                hasDebuff = true
                scanTip:SetPlayerBuff(debuffIndex)
            end
        else
            if UnitDebuff(unit, i + 1) then
                hasDebuff = true
                scanTip:SetUnitDebuff(unit, i + 1)
            end
        end
        if hasDebuff then
            for line = 1, scanTip:NumLines() do
                local textObj = getglobal("CharStatsScanTooltipTextLeft" .. line)
                if textObj then
                    local text = textObj:GetText()
                    if text then
                        local s1 = MatchNum(text, "[Mm]ovement speed reduced by (%d+)%%")
                        if s1 and s1 > b.slowPct then b.slowPct = s1 end
                        local s2 = MatchNum(text, "[Ss]lows.-movement speed by (%d+)%%")
                        if s2 and s2 > b.slowPct then b.slowPct = s2 end
                        local s3 = MatchNum(text, "reduces.-movement speed by (%d+)%%")
                        if s3 and s3 > b.slowPct then b.slowPct = s3 end
                        local s4 = MatchNum(text, "movement speed slowed by (%d+)%%")
                        if s4 and s4 > b.slowPct then b.slowPct = s4 end
                    end
                end
            end
        end
    end

    local tal = GetTalentBonuses(unit)
    b.meleeHit = b.meleeHit + tal.meleeHit
    b.rangedHit = b.rangedHit + tal.rangedHit
    b.meleeCrit = b.meleeCrit + tal.meleeCrit
    b.rangedCrit = b.rangedCrit + tal.rangedCrit
    b.def = b.def + tal.def
    b.dodge = b.dodge + tal.dodge
    b.parry = b.parry + tal.parry
    b.block = b.block + tal.block
    b.spellHit = b.spellHit + tal.spellHit
    b.spellCrit = b.spellCrit + tal.spellCrit
    b.holyCrit = b.holyCrit + tal.holyCrit
    b.fireCrit = b.fireCrit + tal.fireCrit
    b.destructionCrit = b.destructionCrit + tal.destructionCrit
    b.healingCrit = b.healingCrit + tal.healingCrit
    b.lightningCrit = b.lightningCrit + tal.lightningCrit
    b.spellCritCategories = tal.spellCritCategories or {}
    b.castingRegenPct = b.castingRegenPct + tal.castingRegenPct

    if b.hasCheetah and tal.pathfinding > 0 then b.moveBonus = b.moveBonus + tal.pathfinding end

    local inInstance, instanceType = IsInInstance()
    local isOutdoor = not inInstance or (instanceType ~= "party" and instanceType ~= "raid")
    if isOutdoor then
        if b.inCatForm and tal.felineSwiftness > 0 then b.moveBonus = b.moveBonus + tal.felineSwiftness end
        if (b.inTravelForm or b.inCatForm or b.inBearForm) and b.druidFormSetSpeed > 0 then b.moveBonus = b.moveBonus + b.druidFormSetSpeed end
    end

    local _, class = UnitClass(unit)
    if class == "PRIEST" then
        local sgRank = (unit == "player") and GetTalentRank("Spiritual Guidance") or GetTargetTalentRank("Spiritual Guidance")
        if sgRank > 0 then
            local _, _, _, _, spi = GetUnitStats(unit, b)
            local bonus = math.floor(spi * (sgRank * 0.05))
            b.spellDmg = b.spellDmg + bonus
            b.heal = b.heal + bonus
        end
    end

    if b.castingRegenPct > 100 then b.castingRegenPct = 100 end
    if b.moveBonus == 0 then
        local bootsLink = GetInventoryItemLink(unit, 8)
        if bootsLink then
            local _, _, enchantId = string.find(bootsLink, "item:%d+:(%d+):")
            if enchantId == ("9" .. "11") then b.moveBonus = 8 end
        end
    end

    cachedBonuses[unit] = b
    return b
end
function Data:DebugBuffs()
    local _, class = UnitClass("player")
    local s = CharStats.SyncedTalents
    local wis = (class == "PALADIN") and GetTalentRank("Improved Blessing of Wisdom") or s.wisdomRank
    local mig = (class == "PALADIN") and GetTalentRank("Improved Blessing of Might") or s.mightRank
    local tot = (class == "SHAMAN") and GetTalentRank("Restorative Totems") or s.totemRank
    local enh = (class == "SHAMAN") and GetTalentRank("Enhancing Totems") or s.enhTotemRank
    local motw = (class == "DRUID") and GetTalentRank("Improved Mark of the Wild") or s.motwRank
    local tho = (class == "DRUID") and GetTalentRank("Improved Thorns") or s.thornsRank
    local fort = (class == "PRIEST") and GetTalentRank("Improved Power Word: Fortitude") or s.fortRank
    local spi = (class == "PRIEST") and GetTalentRank("Improved Divine Spirit") or s.spiritRank
    local bs = (class == "WARRIOR") and GetTalentRank("Improved Battle Shout") or 0
    local imp = (class == "WARLOCK") and GetTalentRank("Improved Imp") or 0
    local hawk = (class == "HUNTER") and GetTalentRank("Improved Aspect of the Hawk") or 0

    DEFAULT_CHAT_FRAME:AddMessage("|cff69e2ff[CharStats Debug]|r")
    DEFAULT_CHAT_FRAME:AddMessage("|cffffd100Own Buff Talents:|r")
    if class == "WARRIOR" then
        DEFAULT_CHAT_FRAME:AddMessage(string.format("  Improved Battle Shout: %d/5", bs))
    elseif class == "PALADIN" then
        DEFAULT_CHAT_FRAME:AddMessage(string.format("  Improved Blessing of Wisdom: %d/2 | Improved Blessing of Might: %d/5", wis, mig))
    elseif class == "SHAMAN" then
        DEFAULT_CHAT_FRAME:AddMessage(string.format("  Restorative Totems: %d/5 | Enhancing Totems: %d/2", tot, enh))
    elseif class == "DRUID" then
        DEFAULT_CHAT_FRAME:AddMessage(string.format("  Improved Mark of the Wild: %d/5 | Improved Thorns: %d/3", motw, tho))
    elseif class == "PRIEST" then
        DEFAULT_CHAT_FRAME:AddMessage(string.format("  Improved Power Word: Fortitude: %d/2 | Improved Divine Spirit: %d/2", fort, spi))
    elseif class == "WARLOCK" then
        DEFAULT_CHAT_FRAME:AddMessage(string.format("  Improved Imp (Blood Pact): %d/3", imp))
    elseif class == "HUNTER" then
        DEFAULT_CHAT_FRAME:AddMessage(string.format("  Improved Aspect of the Hawk: %d/5", hawk))
    else
        DEFAULT_CHAT_FRAME:AddMessage("  None")
    end

    DEFAULT_CHAT_FRAME:AddMessage("|cffffd100Active Buffs:|r")
    for i = 0, 31 do
        local buffIndex = GetPlayerBuff(i, "HELPFUL")
        if buffIndex >= 0 then
            local stacks = GetPlayerBuffApplications(buffIndex) or 1
            scanTip:ClearLines()
            scanTip:SetPlayerBuff(buffIndex)
            local name = getglobal("CharStatsScanTooltipTextLeft1") and getglobal("CharStatsScanTooltipTextLeft1"):GetText() or "?"
            local desc = getglobal("CharStatsScanTooltipTextLeft2") and getglobal("CharStatsScanTooltipTextLeft2"):GetText() or ""

            local impTag = ""
            if string.find(name, "Wisdom") then
                impTag = (wis > 0) and string.format(" |cff00ff00[Improved: %d/2]|r", wis) or " |cffff5252[Not Improved: 0/2]|r"
            elseif string.find(name, "Might") then
                impTag = (mig > 0) and string.format(" |cff00ff00[Improved: %d/5]|r", mig) or " |cffff5252[Not Improved: 0/5]|r"
            elseif string.find(name, "Mana Spring") then
                impTag = (tot > 0) and string.format(" |cff00ff00[Improved: %d/5]|r", tot) or " |cffff5252[Not Improved: 0/5]|r"
            elseif string.find(name, "Mark of the Wild") or string.find(name, "Gift of the Wild") then
                impTag = (motw > 0) and string.format(" |cff00ff00[Improved: %d/5]|r", motw) or " |cffff5252[Not Improved: 0/5]|r"
            elseif string.find(name, "Thorns") then
                impTag = (tho > 0) and string.format(" |cff00ff00[Improved: %d/3]|r", tho) or " |cffff5252[Not Improved: 0/3]|r"
            elseif string.find(name, "Fortitude") then
                impTag = (fort > 0) and string.format(" |cff00ff00[Improved: %d/2]|r", fort) or " |cffff5252[Not Improved: 0/2]|r"
            elseif string.find(name, "Divine Spirit") or string.find(name, "Prayer of Spirit") then
                impTag = (spi > 0) and string.format(" |cff00ff00[Improved: %d/2]|r", spi) or " |cffff5252[Not Improved: 0/2]|r"
            end

            DEFAULT_CHAT_FRAME:AddMessage(string.format("  #%d (%dx) [%s]%s: %s", i, stacks, name, impTag, desc))
        end
    end
end

function Data:HasOffhandWeapon(unit)
    unit = unit or "player"
    if not GetInventoryItemLink(unit, 17) then return false end
    if unit == "player" then
        local _, off = UnitAttackSpeed("player")
        if off and off > 0 then return true end
        if OffhandHasWeapon then
            local hasOH = OffhandHasWeapon()
            return (hasOH == 1 or hasOH == true)
        end
    end
    local b = ScanAllBonuses(unit)
    return (b.ohSpeed and b.ohSpeed > 0) and true or false
end

function Data:GetMovementSpeed(unit)
    unit = unit or "player"
    if unit == "target" and CharStats.InspectedStats then return CharStats.InspectedStats.move end
    if CharStats.IS_CLASSIC and GetUnitSpeed then
        local _, runSpeed = GetUnitSpeed(unit)
        if runSpeed and runSpeed > 0 then
            return math.floor((runSpeed / 7) * 100 + 0.5) .. "%"
        end
    end
    local b = ScanAllBonuses(unit)
    local mult = (100 + (b.moveBonus or 0)) / 100
    if (b.slowPct or 0) > 0 then
        mult = mult * ((100 - b.slowPct) / 100)
    end
    return math.floor(mult * 100 + 0.5) .. "%"
end

function Data:GetMountSpeed(unit)
    unit = unit or "player"
    if unit == "target" and CharStats.InspectedStats then return CharStats.InspectedStats.mount end
    local b = ScanAllBonuses(unit)
    return (b.mountBonus > 0) and ((b.mountBonus + GetRidingGearBonus(unit)) .. "%") or "0%"
end

function Data:GetMeleeAP(unit)
    unit = unit or "player"
    if unit == "target" and CharStats.InspectedStats then return CharStats.InspectedStats.mAP end
    if unit == "player" then
        local base, pos, neg = UnitAttackPower("player")
        return (base or 0) + (pos or 0) + (neg or 0)
    end
    local b = ScanAllBonuses(unit)
    local str, agi = GetUnitStats(unit, b)
    local _, class = UnitClass(unit)
    local lvl = UnitLevel(unit) or 60
    local ap = b.ap + b.meleeAP
    if class == "WARRIOR" or class == "PALADIN" then ap = ap + (lvl * 3) + (str * 2) - 20
    elseif class == "DRUID" then ap = ap + (str * 2) - 20
    elseif class == "ROGUE" or class == "HUNTER" or class == "SHAMAN" then ap = ap + (lvl * 2) + str + agi - 20
    else ap = ap + str - 10 end
    return math.max(0, ap)
end

function Data:GetMeleeCrit(unit)
    unit = unit or "player"
    if unit == "target" and CharStats.InspectedStats then return CharStats.InspectedStats.mCrit end
    if unit == "player" then
        if CharStats.IS_CLASSIC and GetCritChance then
            return string.format("%.2f%%", GetCritChance())
        end
        return string.format("%.2f%%", GetCritFromSpellbook({ "Attack", "Auto Attack" }))
    end
    local b = ScanAllBonuses(unit)
    local _, agi = GetUnitStats(unit, b)
    local _, class = UnitClass(unit)
    local agiPerCrit = 20
    if class == "ROGUE" then agiPerCrit = 29
    elseif class == "HUNTER" then agiPerCrit = 53 end
    return string.format("%.2f%%", (agi / agiPerCrit) + b.meleeCrit)
end

function Data:GetMeleeHitBonus(unit)
    unit = unit or "player"
    if unit == "target" and CharStats.InspectedStats then return CharStats.InspectedStats.mHit end
    return string.format("%.2f%%", ScanAllBonuses(unit).meleeHit)
end

function Data:GetMeleeMissBoss(unit)
    unit = unit or "player"
    if unit == "target" and CharStats.InspectedStats then return CharStats.InspectedStats.mMiss end
    local enemyDef = ((UnitLevel(unit) or 60) + 3) * 5
    local hit = ScanAllBonuses(unit).meleeHit
    if unit == "player" then
        local mainBase, mainMod, offBase, offMod = UnitAttackBothHands("player")
        local mhDelta = enemyDef - ((mainBase or 300) + (mainMod or 0))
        local mhMiss = math.max(0, math.min(100, ((mhDelta > 10) and (6 + mhDelta * 0.2) or (5 + mhDelta * 0.1)) - hit))
        local _, offHand = UnitAttackSpeed("player")
        if self:HasOffhandWeapon("player") and offHand and offHand > 0 then
            local ohDelta = enemyDef - ((offBase or 300) + (offMod or 0))
            local ohMiss = math.max(0, math.min(100, (((ohDelta > 10) and (6 + ohDelta * 0.2) or (5 + ohDelta * 0.1)) + 19) - hit))
            return string.format("%.2f%% / %.2f%%", mhMiss, ohMiss)
        end
        return string.format("%.2f%%", mhMiss)
    end
    local _, race = UnitRace(unit)
    local mhSkill = (UnitLevel(unit) or 60) * 5
    local mhLink = GetInventoryItemLink(unit, 16)
    if mhLink and (race == "Human" or race == "Orc") then
        scanTip:ClearLines()
        scanTip:SetInventoryItem(unit, 16)
        for line = 1, scanTip:NumLines() do
            local rObj = getglobal("CharStatsScanTooltipTextRight" .. line)
            local rTxt = rObj and string.lower(rObj:GetText() or "") or ""
            if race == "Human" and (string.find(rTxt, "sword") or string.find(rTxt, "mace")) then
                mhSkill = mhSkill + 5; break
            elseif race == "Orc" and string.find(rTxt, "axe") then
                mhSkill = mhSkill + 5; break
            end
        end
    end
    local delta = enemyDef - mhSkill
    local singleMiss = (delta > 10) and (6 + delta * 0.2) or (5 + delta * 0.1)
    local baseMiss = self:HasOffhandWeapon(unit) and (singleMiss + 19) or singleMiss
    return string.format("%.2f%%", math.max(0, baseMiss - hit))
end

function Data:GetMeleeSpeed(unit)
    unit = unit or "player"
    if unit == "target" and CharStats.InspectedStats then return CharStats.InspectedStats.mSpd end
    if unit == "player" then
        local main, off = UnitAttackSpeed("player")
        if self:HasOffhandWeapon("player") and off and off > 0 then
            return string.format("%.2fs / %.2fs", main or 0, off)
        end
        return string.format("%.2fs", main or 0)
    end
    local b = ScanAllBonuses(unit)
    if b.mhSpeed > 0 then
        return (b.ohSpeed > 0) and string.format("%.2fs / %.2fs", b.mhSpeed, b.ohSpeed) or string.format("%.2fs", b.mhSpeed)
    end
    return "N/A"
end

function Data:GetRangedAP(unit)
    unit = unit or "player"
    if unit == "target" and CharStats.InspectedStats then return CharStats.InspectedStats.rAP end
    if unit == "player" then
        local base, pos, neg = UnitRangedAttackPower("player")
        return (base or 0) + (pos or 0) + (neg or 0)
    end
    local b = ScanAllBonuses(unit)
    local _, agi = GetUnitStats(unit, b)
    local _, class = UnitClass(unit)
    local lvl = UnitLevel(unit) or 60
    local rap = b.ap + b.rap
    if class == "HUNTER" then rap = rap + (lvl * 2) + (agi * 2) - 10
    elseif class == "WARRIOR" or class == "ROGUE" then rap = rap + lvl + (agi * 2) - 20
    else rap = rap + agi - 10 end
    return math.max(0, rap)
end

function Data:GetRangedCrit(unit)
    unit = unit or "player"
    if unit == "target" and CharStats.InspectedStats then return CharStats.InspectedStats.rCrit end
    if unit == "player" then
        if CharStats.IS_CLASSIC and GetRangedCritChance then
            return string.format("%.2f%%", GetRangedCritChance())
        end
        local crit = GetCritFromSpellbook({ "Auto Shot", "Shoot", "Shoot Bow", "Shoot Crossbow", "Shoot Gun" })
        if crit == 0 then
            local _, class = UnitClass("player")
            local meleeCrit = GetCritFromSpellbook({ "Attack", "Auto Attack" })
            if class == "HUNTER" then
                local tal = GetTalentBonuses("player")
                crit = meleeCrit - GetTalentRank("Killer Instinct") + tal.rangedCrit
            else
                crit = meleeCrit
            end
        end
        return string.format("%.2f%%", math.max(0, crit))
    end
    local b = ScanAllBonuses(unit)
    local _, agi = GetUnitStats(unit, b)
    local _, class = UnitClass(unit)
    local agiPerCrit = (class == "HUNTER") and 53 or 20
    return string.format("%.2f%%", (agi / agiPerCrit) + b.rangedCrit)
end

function Data:GetRangedHitBonus(unit)
    unit = unit or "player"
    if unit == "target" and CharStats.InspectedStats then return CharStats.InspectedStats.rHit end
    return string.format("%.2f%%", ScanAllBonuses(unit).rangedHit)
end

function Data:GetRangedMissBoss(unit)
    unit = unit or "player"
    if unit == "target" and CharStats.InspectedStats then return CharStats.InspectedStats.rMiss end
    local hit = ScanAllBonuses(unit).rangedHit
    if unit == "player" then
        local rangedBase, rangedMod = UnitRangedAttack("player")
        local enemyDef = (UnitLevel("player") + 3) * 5
        local rDelta = enemyDef - ((rangedBase or 300) + (rangedMod or 0))
        local rBaseMiss = (rDelta > 10) and (6 + rDelta * 0.2) or (5 + rDelta * 0.1)
        return string.format("%.2f%%", math.max(0, math.min(100, rBaseMiss - hit)))
    end
    local _, race = UnitRace(unit)
    local rSkill = (UnitLevel(unit) or 60) * 5
    local rLink = GetInventoryItemLink(unit, 18)
    if rLink and (race == "Dwarf" or race == "Troll") then
        scanTip:ClearLines()
        scanTip:SetInventoryItem(unit, 18)
        for line = 1, scanTip:NumLines() do
            local rObj = getglobal("CharStatsScanTooltipTextRight" .. line)
            local rTxt = rObj and string.lower(rObj:GetText() or "") or ""
            if race == "Dwarf" and string.find(rTxt, "gun") then
                rSkill = rSkill + 5; break
            elseif race == "Troll" and string.find(rTxt, "bow") then
                rSkill = rSkill + 5; break
            end
        end
    end
    local enemyDef = ((UnitLevel(unit) or 60) + 3) * 5
    local delta = enemyDef - rSkill
    local baseMiss = (delta > 10) and (6 + delta * 0.2) or (5 + delta * 0.1)
    return string.format("%.2f%%", math.max(0, baseMiss - hit))
end

function Data:GetRangedSpeed(unit)
    unit = unit or "player"
    if unit == "target" and CharStats.InspectedStats then return CharStats.InspectedStats.rSpd end
    if unit == "player" then
        local speed = UnitRangedDamage("player")
        return string.format("%.2fs", speed or 0)
    end
    local b = ScanAllBonuses(unit)
    if b.rSpeed > 0 then
        local spd = b.rSpeed / (1 + (b.rangedHaste / 100))
        return string.format("%.2fs", spd)
    end
    return "N/A"
end

function Data:GetArmor(unit)
    unit = unit or "player"
    if unit == "target" and CharStats.InspectedStats then return CharStats.InspectedStats.armor end
    if unit == "player" then
        local _, a = UnitArmor("player")
        return Round(a or 0, 0)
    end
    local b = ScanAllBonuses(unit)
    local _, agi = GetUnitStats(unit, b)
    return Round(b.armor + (agi * 2), 0)
end

function Data:GetDefense(unit)
    unit = unit or "player"
    if unit == "target" and CharStats.InspectedStats then return CharStats.InspectedStats.def end
    if unit == "player" then
        local base, mod = UnitDefense("player")
        return (base or 0) + (mod or 0)
    end
    return ((UnitLevel(unit) or 60) * 5) + ScanAllBonuses(unit).def
end

function Data:GetDodge(unit)
    unit = unit or "player"
    if unit == "target" and CharStats.InspectedStats then return CharStats.InspectedStats.dodge end
    if unit == "player" then
        return string.format("%.2f%%", GetDodgeChance and GetDodgeChance() or 0)
    end
    local b = ScanAllBonuses(unit)
    local _, agi = GetUnitStats(unit, b)
    local _, class = UnitClass(unit)
    local agiPerDodge = (class == "ROGUE") and 14.5 or ((class == "HUNTER") and 26.5 or 20)
    return string.format("%.2f%%", (agi / agiPerDodge) + b.dodge)
end

function Data:GetParry(unit)
    unit = unit or "player"
    if unit == "target" and CharStats.InspectedStats then return CharStats.InspectedStats.parry end
    if unit == "player" then
        return string.format("%.2f%%", GetParryChance and GetParryChance() or 0)
    end
    return string.format("%.2f%%", 5 + ScanAllBonuses(unit).parry)
end

function Data:GetBlock(unit)
    unit = unit or "player"
    if unit == "target" and CharStats.InspectedStats then return CharStats.InspectedStats.block end
    if unit == "player" then
        return string.format("%.2f%%", GetBlockChance and GetBlockChance() or 0)
    end
    return string.format("%.2f%%", 5 + ScanAllBonuses(unit).block)
end

function Data:GetAvoidance(unit)
    unit = unit or "player"
    if unit == "target" and CharStats.InspectedStats then return CharStats.InspectedStats.avoid end
    if unit == "player" then
        local miss = 5 + ((self:GetDefense("player") - (UnitLevel("player") * 5)) * 0.04)
        return string.format("%.2f%%", miss + (GetDodgeChance and GetDodgeChance() or 0) + (GetParryChance and GetParryChance() or 0) + (GetBlockChance and GetBlockChance() or 0))
    end
    local b = ScanAllBonuses(unit)
    local _, agi = GetUnitStats(unit, b)
    local _, class = UnitClass(unit)
    local agiPerDodge = (class == "ROGUE") and 14.5 or ((class == "HUNTER") and 26.5 or 20)
    local miss = 5 + (b.def * 0.04)
    return string.format("%.2f%%", miss + (agi / agiPerDodge) + b.dodge + 5 + b.parry + 5 + b.block)
end
function Data:GetSpellDamage(unit)
    unit = unit or "player"
    if unit == "target" and CharStats.InspectedStats then return CharStats.InspectedStats.sDmg end
    if unit == "player" and CharStats.IS_CLASSIC and GetSpellBonusDamage then
        local minDmg = GetSpellBonusDamage(2) or 0
        for school = 3, 7 do
            local d = GetSpellBonusDamage(school) or 0
            if d < minDmg then minDmg = d end
        end
        return minDmg
    end
    return ScanAllBonuses(unit).spellDmg
end

function Data:GetSchoolDamage(school, unit)
    unit = unit or "player"
    if unit == "target" and CharStats.InspectedStats then return CharStats.InspectedStats[school] or 0 end
    if unit == "player" and CharStats.IS_CLASSIC and GetSpellBonusDamage then
        local schoolMap = { holy = 2, fire = 3, nature = 4, frost = 5, shadow = 6, arcane = 7 }
        local id = schoolMap[school]
        if id then return GetSpellBonusDamage(id) or 0 end
    end
    local b = ScanAllBonuses(unit)
    return b.spellDmg + (b[school] or 0)
end

function Data:GetHealingPower(unit)
    unit = unit or "player"
    if unit == "target" and CharStats.InspectedStats then return CharStats.InspectedStats.heal end
    local scannedHeal = ScanAllBonuses(unit).heal or 0
    if unit == "player" and CharStats.IS_CLASSIC and GetSpellBonusHealing then
        local apiHeal = GetSpellBonusHealing() or 0
        return math.max(apiHeal, scannedHeal)
    end
    return scannedHeal
end

function Data:GetSpellCrit(unit)
    unit = unit or "player"
    if unit == "target" and CharStats.InspectedStats then return CharStats.InspectedStats.sCrit end
    if unit == "player" and CharStats.IS_CLASSIC and GetSpellCritChance then
        local minCrit = GetSpellCritChance(2) or 0
        for school = 3, 7 do
            local c = GetSpellCritChance(school) or 0
            if c < minCrit then minCrit = c end
        end
        return string.format("%.2f%%", minCrit)
    end
    local b = ScanAllBonuses(unit)
    local _, _, _, int = GetUnitStats(unit, b)
    local _, class = UnitClass(unit)
    local intCrit = 0
    if class == "PALADIN" then intCrit = int / 29.5
    elseif class == "MAGE" then intCrit = 0.2 + (int / 59.5)
    elseif class == "PRIEST" then intCrit = 0.8 + (int / 59.5)
    elseif class == "WARLOCK" then intCrit = 1.7 + (int / 60.6)
    elseif class == "DRUID" then intCrit = 1.8 + (int / 60.0)
    elseif class == "SHAMAN" then intCrit = 1.8 + (int / 59.5) end
    return string.format("%.2f%%", intCrit + b.spellCrit)
end

function Data:GetSpellHitBonus(unit)
    unit = unit or "player"
    if unit == "target" and CharStats.InspectedStats then return CharStats.InspectedStats.sHit end
    return string.format("%.2f%%", ScanAllBonuses(unit).spellHit)
end

function Data:GetMP5(unit)
    unit = unit or "player"
    if unit == "target" and CharStats.InspectedStats then return CharStats.InspectedStats.mp5 end
    if unit == "player" and CharStats.IS_CLASSIC and GetManaRegen then
        local base, casting = GetManaRegen()
        return string.format("%.1f / %.1f", Round((base or 0) * 5, 1), Round((casting or 0) * 5, 1))
    end
    local b = ScanAllBonuses(unit)
    local _, _, _, _, spi = GetUnitStats(unit, b)
    local _, class = UnitClass(unit)
    local baseSpiritMp5
    if class == "PRIEST" or class == "MAGE" then
        baseSpiritMp5 = (13 + (spi / 4)) * 2.5
    elseif class == "WARLOCK" then
        baseSpiritMp5 = (8 + (spi / 4)) * 2.5
    else
        baseSpiritMp5 = (15 + (spi / 5)) * 2.5
    end
    local spiritMp5 = baseSpiritMp5 * b.spiritRegenMult
    return string.format("%.1f / %.1f", Round(b.mp5 + spiritMp5, 1), Round(b.mp5 + (spiritMp5 * (b.castingRegenPct / 100)), 1))
end

function Data:HasSpecificSpellCrit(catKey, unit)
    unit = unit or "player"
    local b = ScanAllBonuses(unit)
    return (b.spellCritCategories and b.spellCritCategories[catKey]) and true or false
end

function Data:GetSpecificSpellCrit(catKey, unit)
    unit = unit or "player"
    local b = ScanAllBonuses(unit)
    local cat = b.spellCritCategories and b.spellCritCategories[catKey]
    local bonus = (cat and cat.bonus) or 0
    if unit == "target" and CharStats.InspectedStats and CharStats.InspectedStats.sCrit then
        local baseNum = tonumber((string.gsub(CharStats.InspectedStats.sCrit, "%%", ""))) or 0
        return string.format("%.2f%%", baseNum + bonus)
    end
    if unit == "player" and CharStats.IS_CLASSIC and GetSpellCritChance then
        local minCrit = GetSpellCritChance(2) or 0
        for school = 3, 7 do
            local c = GetSpellCritChance(school) or 0
            if c < minCrit then minCrit = c end
        end
        return string.format("%.2f%%", minCrit + bonus)
    end
    local _, _, _, int = GetUnitStats(unit, b)
    local _, class = UnitClass(unit)
    local intCrit = 0
    if class == "PALADIN" then intCrit = int / 29.5
    elseif class == "MAGE" then intCrit = 0.2 + (int / 59.5)
    elseif class == "PRIEST" then intCrit = 0.8 + (int / 59.5)
    elseif class == "WARLOCK" then intCrit = 1.7 + (int / 60.6)
    elseif class == "DRUID" then intCrit = 1.8 + (int / 60.0)
    elseif class == "SHAMAN" then intCrit = 1.8 + (int / 59.5) end
    return string.format("%.2f%%", intCrit + b.spellCrit + bonus)
end

function Data:GetSpellCritCategoryDetails(catKey, unit)
    unit = unit or "player"
    local b = ScanAllBonuses(unit)
    local baseTotal = 0
    if unit == "target" and CharStats.InspectedStats and CharStats.InspectedStats.sCrit then
        baseTotal = tonumber((string.gsub(CharStats.InspectedStats.sCrit, "%%", ""))) or 0
    elseif unit == "player" and CharStats.IS_CLASSIC and GetSpellCritChance then
        local minCrit = GetSpellCritChance(2) or 0
        for school = 3, 7 do
            local c = GetSpellCritChance(school) or 0
            if c < minCrit then minCrit = c end
        end
        baseTotal = minCrit
    else
        local _, _, _, int = GetUnitStats(unit, b)
        local _, class = UnitClass(unit)
        local intCrit = 0
        if class == "PALADIN" then intCrit = int / 29.5
        elseif class == "MAGE" then intCrit = 0.2 + (int / 59.5)
        elseif class == "PRIEST" then intCrit = 0.8 + (int / 59.5)
        elseif class == "WARLOCK" then intCrit = 1.7 + (int / 60.6)
        elseif class == "DRUID" then intCrit = 1.8 + (int / 60.0)
        elseif class == "SHAMAN" then intCrit = 1.8 + (int / 59.5) end
        baseTotal = intCrit + b.spellCrit
    end
    return baseTotal, b.spellCritCategories and b.spellCritCategories[catKey], b.spellCritCategories or {}
end

function Data:HasSingleSpellStat(statKey, unit)
    unit = unit or "player"
    if statKey == "heal" then
        return (tonumber(self:GetHealingPower(unit)) or 0) > 0
    end
    if statKey == "spellDmg" then
        return (tonumber(self:GetSpellDamage(unit)) or 0) > 0
    end
    if statKey == "mp5" then
        if unit == "target" and CharStats.InspectedStats then
            local mStr = CharStats.InspectedStats.mp5 or "0.0 / 0.0"
            local m1 = MatchNum(mStr, "([%d%.]+)") or 0
            return m1 > 0
        end
        local b = ScanAllBonuses(unit)
        return (b.mp5 or 0) > 0
    end
    if unit == "target" and CharStats.InspectedStats then
        local s = CharStats.InspectedStats
        if statKey == "spellHit" then
            local h = tonumber((string.gsub(s.sHit or "0", "%%", ""))) or 0
            return h > 0
        end
        if statKey == "spellCrit" then
            local c = tonumber((string.gsub(s.sCrit or "0", "%%", ""))) or 0
            return c > 0
        end
        return (tonumber(s[statKey]) or 0) > 0
    end
    local b = ScanAllBonuses(unit)
    return (b[statKey] or 0) > 0
end

function Data:HasAnySpellBonus(unit)
    unit = unit or "player"
    return self:HasSingleSpellStat("spellDmg", unit)
        or self:HasSingleSpellStat("heal", unit)
        or self:HasSingleSpellStat("spellCrit", unit)
        or self:HasSingleSpellStat("spellHit", unit)
        or self:HasSingleSpellStat("mp5", unit)
        or self:HasSpecificSchoolDamage("arcane", unit)
        or self:HasSpecificSchoolDamage("fire", unit)
        or self:HasSpecificSchoolDamage("frost", unit)
        or self:HasSpecificSchoolDamage("holy", unit)
        or self:HasSpecificSchoolDamage("nature", unit)
        or self:HasSpecificSchoolDamage("shadow", unit)
end

function Data:HasSpecificSchoolDamage(school, unit)
    unit = unit or "player"
    local baseDmg = tonumber(self:GetSpellDamage(unit)) or 0
    local schDmg = tonumber(self:GetSchoolDamage(school, unit)) or 0
    return schDmg > baseDmg
end

function Data:GetSchoolDamageBonusOnly(school, unit)
    unit = unit or "player"
    local baseDmg = tonumber(self:GetSpellDamage(unit)) or 0
    local schDmg = tonumber(self:GetSchoolDamage(school, unit)) or 0
    return math.max(0, schDmg - baseDmg)
end

local SCHOOL_SPELLS_LIST = {
    arcane = {
        title = "Arcane Spell Damage",
        spells = {
            { name = "Arcane Missiles", icon = "Spell_Nature_StarFall", class = "MAGE" },
            { name = "Arcane Explosion", icon = "Spell_Nature_WispSplode", class = "MAGE" },
            { name = "Starfire", icon = "Spell_Arcane_StarFire", class = "DRUID" },
            { name = "Moonfire", icon = "Spell_Nature_StarFall", class = "DRUID" },
        }
    },
    fire = {
        title = "Fire Spell Damage",
        spells = {
            { name = "Fireball", icon = "Spell_Fire_FlameBolt", class = "MAGE" },
            { name = "Fire Blast", icon = "Spell_Fire_Fireball", class = "MAGE" },
            { name = "Scorch", icon = "Spell_Fire_SoulBurn", class = "MAGE" },
            { name = "Pyroblast", icon = "Spell_Fire_Fireball02", class = "MAGE" },
            { name = "Flamestrike", icon = "Spell_Fire_SelfDestruct", class = "MAGE" },
            { name = "Blast Wave", icon = "Spell_Holy_Excorcism_02", class = "MAGE" },
            { name = "Immolate", icon = "Spell_Fire_Immolation", class = "WARLOCK" },
            { name = "Searing Pain", icon = "Spell_Fire_SoulBurn", class = "WARLOCK" },
            { name = "Soul Fire", icon = "Spell_Fire_Fireball02", class = "WARLOCK" },
            { name = "Conflagrate", icon = "Spell_Fire_Fireball", class = "WARLOCK" },
            { name = "Flame Shock", icon = "Spell_Fire_FlameShock", class = "SHAMAN" },
        }
    },
    frost = {
        title = "Frost Spell Damage",
        spells = {
            { name = "Frostbolt", icon = "Spell_Frost_FrostBolt02", class = "MAGE" },
            { name = "Cone of Cold", icon = "Spell_Frost_Glacier", class = "MAGE" },
            { name = "Frost Nova", icon = "Spell_Frost_FrostNova", class = "MAGE" },
            { name = "Blizzard", icon = "Spell_Frost_IceStorm", class = "MAGE" },
            { name = "Ice Barrier", icon = "Spell_Ice_Lament", class = "MAGE" },
            { name = "Frost Shock", icon = "Spell_Frost_FrostShock", class = "SHAMAN" },
        }
    },
    holy = {
        title = "Holy Spell Damage",
        spells = {
            { name = "Smite", icon = "Spell_Holy_HolySmite", class = "PRIEST" },
            { name = "Holy Fire", icon = "Spell_Holy_SearingLight", class = "PRIEST" },
            { name = "Holy Nova", icon = "Spell_Holy_HolyNova", class = "PRIEST" },
            { name = "Holy Shock", icon = "Spell_Holy_SearingLight", class = "PALADIN" },
            { name = "Exorcism", icon = "Spell_Holy_Excorcism_02", class = "PALADIN" },
            { name = "Holy Wrath", icon = "Spell_Holy_Excorcism", class = "PALADIN" },
            { name = "Hammer of Wrath", icon = "Ability_ThunderClap", class = "PALADIN" },
            { name = "Consecration", icon = "Spell_Holy_InnerFire", class = "PALADIN" },
        }
    },
    nature = {
        title = "Nature Spell Damage",
        spells = {
            { name = "Lightning Bolt", icon = "Spell_Nature_Lightning", class = "SHAMAN" },
            { name = "Chain Lightning", icon = "Spell_Nature_ChainLightning", class = "SHAMAN" },
            { name = "Earth Shock", icon = "Spell_Nature_EarthShock", class = "SHAMAN" },
            { name = "Wrath", icon = "Spell_Nature_AbolishMagic", class = "DRUID" },
            { name = "Insect Swarm", icon = "Spell_Nature_InsectSwarm", class = "DRUID" },
            { name = "Hurricane", icon = "Spell_Nature_Cyclone", class = "DRUID" },
        }
    },
    shadow = {
        title = "Shadow Spell Damage",
        spells = {
            { name = "Shadow Bolt", icon = "Spell_Shadow_ShadowBolt", class = "WARLOCK" },
            { name = "Corruption", icon = "Spell_Shadow_AbominationExplosion", class = "WARLOCK" },
            { name = "Curse of Agony", icon = "Spell_Shadow_CurseOfSargeras", class = "WARLOCK" },
            { name = "Drain Life", icon = "Spell_Shadow_LifeDrain02", class = "WARLOCK" },
            { name = "Siphon Life", icon = "Spell_Shadow_Requiem", class = "WARLOCK" },
            { name = "Shadowburn", icon = "Spell_Shadow_ScourgeBuild", class = "WARLOCK" },
            { name = "Mind Blast", icon = "Spell_Shadow_UnholyFrenzy", class = "PRIEST" },
            { name = "Mind Flay", icon = "Spell_Shadow_SiphonMana", class = "PRIEST" },
            { name = "Shadow Word: Pain", icon = "Spell_Shadow_ShadowWordPain", class = "PRIEST" },
        }
    }
}

function Data:GetSchoolDamageCategoryDetails(schoolKey, unit)
    unit = unit or "player"
    local _, unitClass = UnitClass(unit)
    local baseDmg = tonumber(self:GetSpellDamage(unit)) or 0
    local allSchools = {}
    local keys = { "arcane", "fire", "frost", "holy", "nature", "shadow" }
    for i = 1, table.getn(keys) do
        local k = keys[i]
        local total = tonumber(self:GetSchoolDamage(k, unit)) or 0
        if total > baseDmg then
            local info = SCHOOL_SPELLS_LIST[k]
            local filteredSpells = {}
            if info and info.spells then
                for j = 1, table.getn(info.spells) do
                    local sp = info.spells[j]
                    if not unitClass or not sp.class or sp.class == unitClass then
                        table.insert(filteredSpells, sp)
                    end
                end
            end
            allSchools[k] = {
                title = info and info.title or k,
                total = total,
                bonus = total - baseDmg,
                spells = filteredSpells
            }
        end
    end
    return baseDmg, allSchools[schoolKey], allSchools
end

CharStats.AddonUsers = CharStats.AddonUsers or {}
CharStats.SyncedAmmo = CharStats.SyncedAmmo or {}

function Data:PingAddonUsers()
    CharStats.AddonUsers = {}
    local me = UnitName("player")
    if me then
        CharStats.AddonUsers[me] = CharStats.IS_CLASSIC and "1.14" or "1.12"
    end
    SendComm("PING")
end

function Data:PrintMissingAddonUsers()
    local total = 0
    local found = {}
    local missing = {}

    local function CheckUnit(u)
        if UnitExists(u) then
            local name = UnitName(u)
            if name then
                total = total + 1
                if CharStats.AddonUsers[name] then
                    table.insert(found, string.format("%s (%s)", name, CharStats.AddonUsers[name]))
                else
                    table.insert(missing, name)
                end
            end
        end
    end

    local numRaid = (GetNumGroupMembers and IsInRaid and IsInRaid() and GetNumGroupMembers()) or (GetNumRaidMembers and GetNumRaidMembers()) or 0
    if numRaid > 0 then
        for i = 1, numRaid do CheckUnit("raid" .. i) end
    else
        CheckUnit("player")
        local numParty = (GetNumGroupMembers and not (IsInRaid and IsInRaid()) and (GetNumGroupMembers() - 1)) or (GetNumPartyMembers and GetNumPartyMembers()) or 0
        for i = 1, numParty do CheckUnit("party" .. i) end
    end

    DEFAULT_CHAT_FRAME:AddMessage(string.format("|cff69e2ff[CharStats Check]|r Addon active: %d/%d", table.getn(found), total))
    if table.getn(missing) > 0 then
        DEFAULT_CHAT_FRAME:AddMessage("  |cffff5252NOT using CharStats:|r " .. table.concat(missing, ", "))
    else
        DEFAULT_CHAT_FRAME:AddMessage("  |cff00ff00Everyone in your party/raid is using CharStats!|r")
    end
    if table.getn(found) > 0 then
        DEFAULT_CHAT_FRAME:AddMessage("  |cff00ff00Using CharStats:|r " .. table.concat(found, ", "))
    end
end

local AMMO_DB_BY_ID = {
    [2512] = { name = "Rough Arrow", req = 1, dps = 1.5 },
    [2516] = { name = "Light Shot", req = 1, dps = 1.5 },
    [2515] = { name = "Sharp Arrow", req = 10, dps = 3.5 },
    [2519] = { name = "Heavy Shot", req = 10, dps = 3.5 },
    [3465] = { name = "Smooth Pebble", req = 15, dps = 4.5 },
    [10513] = { name = "Exploding Shot", req = 20, dps = 6.0 },
    [3030] = { name = "Razor Arrow", req = 25, dps = 7.5 },
    [3033] = { name = "Solid Shot", req = 25, dps = 7.5 },
    [3464] = { name = "Feathered Arrow", req = 30, dps = 9.0 },
    [11285] = { name = "Jagged Arrow", req = 40, dps = 13.0 },
    [11284] = { name = "Accurate Slugs", req = 40, dps = 13.0 },
    [10512] = { name = "Mithril Gyro-Shot", req = 44, dps = 15.0 },
    [19316] = { name = "Ice Threaded Arrow", req = 51, dps = 16.5 },
    [19317] = { name = "Ice Threaded Bullet", req = 51, dps = 16.5 },
    [18042] = { name = "Thorium Headed Arrow", req = 52, dps = 17.5 },
    [15997] = { name = "Thorium Shells", req = 52, dps = 17.5 },
    [12654] = { name = "Doomshot", req = 54, dps = 20.0 },
    [13377] = { name = "Miniature Cannon Balls", req = 55, dps = 20.5 },
}

local function GetExpectedMinAmmoLvl(charLvl)
    if charLvl >= 52 then return 52, "Thorium Headed Arrow / Thorium Shells (Lvl 52+)"
    elseif charLvl >= 40 then return 40, "Jagged Arrow / Accurate Slugs (Lvl 40+)"
    elseif charLvl >= 25 then return 25, "Razor Arrow / Solid Shot (Lvl 25+)"
    elseif charLvl >= 10 then return 10, "Sharp Arrow / Heavy Shot (Lvl 10+)"
    end
    return 1, "Any Ammo"
end

function Data:GetUnitAmmoInfo(unit)
    unit = unit or "player"
    local link = GetInventoryItemLink(unit, 0)
    local itemId = nil
    if link then
        local _, _, itemIdStr = string.find(link, "item:(%d+)")
        itemId = tonumber(itemIdStr)
        if itemId and AMMO_DB_BY_ID[itemId] then
            local entry = AMMO_DB_BY_ID[itemId]
            return entry.name, entry.req, link
        end
    end

    scanTip:ClearLines()
    local hasAmmo = scanTip:SetInventoryItem(unit, 0)
    local name = nil
    local minLevel = 0
    if hasAmmo then
        local t1 = getglobal("CharStatsScanTooltipTextLeft1")
        name = t1 and t1:GetText() or nil
        for line = 1, scanTip:NumLines() do
            local obj = getglobal("CharStatsScanTooltipTextLeft" .. line)
            local txt = obj and obj:GetText() or ""
            local req = MatchNum(txt, "Requires Level (%d+)")
            if req then minLevel = req end
        end
    end

    if not name and link then
        local _, _, bracketName = string.find(link, "%[(.-)%]")
        name = bracketName
    end
    if not name then return nil, 0, nil end

    if minLevel == 0 then
        local lName = string.lower(name)
        if string.find(lName, "miniature cannon") then minLevel = 55
        elseif string.find(lName, "doomshot") then minLevel = 54
        elseif string.find(lName, "thorium") then minLevel = 52
        elseif string.find(lName, "ice threaded") then minLevel = 51
        elseif string.find(lName, "mithril gyro") then minLevel = 44
        elseif string.find(lName, "jagged") or string.find(lName, "accurate") then minLevel = 40
        elseif string.find(lName, "feathered") then minLevel = 30
        elseif string.find(lName, "razor") or string.find(lName, "solid") then minLevel = 25
        elseif string.find(lName, "exploding") then minLevel = 20
        elseif string.find(lName, "sharp") or string.find(lName, "heavy") then minLevel = 10
        elseif string.find(lName, "rough") or string.find(lName, "light") then minLevel = 1 end
    end
    return name, minLevel, link
end

function Data:UnitUsesAmmo(unit)
    unit = unit or "player"
    local _, class = UnitClass(unit)
    if class == "HUNTER" then return true end
    if class ~= "WARRIOR" and class ~= "ROGUE" then return false end
    if GetInventoryItemTexture(unit, 0) then return true end
    local rLink = GetInventoryItemLink(unit, 18)
    if not rLink then return false end
    scanTip:ClearLines()
    scanTip:SetInventoryItem(unit, 18)
    for line = 1, scanTip:NumLines() do
        local rObj = getglobal("CharStatsScanTooltipTextRight" .. line)
        local lObj = getglobal("CharStatsScanTooltipTextLeft" .. line)
        local combined = string.lower((rObj and rObj:GetText() or "") .. " " .. (lObj and lObj:GetText() or ""))
        if string.find(combined, "bow") or string.find(combined, "gun") or string.find(combined, "crossbow") then
            return true
        end
    end
    return false
end

function Data:RequestGroupHunterAmmo()
    CharStats.SyncedAmmo = {}
    local _, myClass = UnitClass("player")
    if myClass == "HUNTER" or myClass == "WARRIOR" or myClass == "ROGUE" then
        local ammoName, minLvl = self:GetUnitAmmoInfo("player")
        CharStats.SyncedAmmo[UnitName("player")] = {
            class = myClass,
            lvl = UnitLevel("player") or 60,
            name = ammoName,
            minLvl = minLvl or 0,
            usesAmmo = self:UnitUsesAmmo("player")
        }
    end
    SendComm("AMMO_REQ")
end

function Data:PrintGroupHunterAmmo(announceToChat)
    local targets = {}

    local function CollectUnit(u)
        if UnitExists(u) then
            local _, class = UnitClass(u)
            if class == "HUNTER" or class == "WARRIOR" or class == "ROGUE" then
                table.insert(targets, u)
            end
        end
    end

    local numRaid = (GetNumGroupMembers and IsInRaid and IsInRaid() and GetNumGroupMembers()) or (GetNumRaidMembers and GetNumRaidMembers()) or 0
    if numRaid > 0 then
        for i = 1, numRaid do CollectUnit("raid" .. i) end
    else
        CollectUnit("player")
        local numParty = (GetNumGroupMembers and not (IsInRaid and IsInRaid()) and (GetNumGroupMembers() - 1)) or (GetNumPartyMembers and GetNumPartyMembers()) or 0
        for i = 1, numParty do CollectUnit("party" .. i) end
    end

    local checkedCount = 0
    local lines = {}

    for i = 1, table.getn(targets) do
        local u = targets[i]
        local name = UnitName(u)
        local _, class = UnitClass(u)
        local uLvl = UnitLevel(u) or 60
        local synced = name and CharStats.SyncedAmmo[name]
        local ammoName, minLvl, usesAmmo

        if synced then
            uLvl = synced.lvl
            ammoName = synced.name
            minLvl = synced.minLvl
            usesAmmo = synced.usesAmmo
        else
            ammoName, minLvl = self:GetUnitAmmoInfo(u)
            usesAmmo = self:UnitUsesAmmo(u)
        end

        if class == "HUNTER" or usesAmmo or ammoName then
            checkedCount = checkedCount + 1
            local expectedLvl, expectedDesc = GetExpectedMinAmmoLvl(uLvl)
            if not ammoName then
                if synced then
                    table.insert(lines, string.format("  %s (%s Lvl %d): |cffff5252No ammo equipped!|r", name, class, uLvl))
                else
                    table.insert(lines, string.format("  %s (%s Lvl %d): |cffaaaaaaNo addon (unable to check ammo)|r", name, class, uLvl))
                end
            elseif minLvl > 0 and minLvl < expectedLvl then
                local warn = string.format("%s (%s Lvl %d) is using weak ammo: [%s] (Req Lvl %d -> should use %s)!", name, class, uLvl, ammoName, minLvl, expectedDesc)
                table.insert(lines, "  |cffff5252[BAD AMMO]|r " .. warn)
                if announceToChat then
                    local ch = ((GetNumGroupMembers and IsInRaid and IsInRaid() and GetNumGroupMembers() > 0) or (GetNumRaidMembers and GetNumRaidMembers() > 0)) and "RAID" or "PARTY"
                    SendChatMessage("[CharStats] " .. warn, ch)
                end
            else
                table.insert(lines, string.format("  %s (%s Lvl %d): |cff00ff00[%s] (Req Lvl %d) - OK|r", name, class, uLvl, ammoName, minLvl))
            end
        end
    end

    if checkedCount == 0 then
        DEFAULT_CHAT_FRAME:AddMessage("|cff69e2ff[CharStats Ammo]|r No Hunters or ranged-ammo users found in your party/raid.")
        return
    end

    DEFAULT_CHAT_FRAME:AddMessage(string.format("|cff69e2ff[CharStats Ammo]|r Results for %d player(s):", checkedCount))
    for i = 1, table.getn(lines) do
        DEFAULT_CHAT_FRAME:AddMessage(lines[i])
    end
end