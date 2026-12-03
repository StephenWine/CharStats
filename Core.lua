CharStats = CharStats or {}
local Data = CharStats.Data

local defaults = {
    isOpen = true,
    inspectIsOpen = true,
    showQualityBorders = false,
    categories = {
        general = true,
        melee = true,
        ranged = true,
        defense = true,
        spell = true,
    }
}

local WOW_YELLOW = "ffd100"

local STAT_LIST = {
    {
        key = "general",
        title = "General",
        stats = {
            { label = "Movement Speed", func = function(u) return Data:GetMovementSpeed(u) end },
            { label = "Mount Speed", func = function(u) return Data:GetMountSpeed(u) end },
        }
    },
    {
        key = "melee",
        title = "Melee",
        stats = {
            { label = "Attack Power", func = function(u) return Data:GetMeleeAP(u) end },
            { label = "Crit Chance", func = function(u) return Data:GetMeleeCrit(u) end },
            { label = "Hit Bonus", func = function(u) return Data:GetMeleeHitBonus(u) end },
            { label = "Miss (Boss +3)", func = function(u) return Data:GetMeleeMissBoss(u) end },
            { label = "Attack Speed", func = function(u) return Data:GetMeleeSpeed(u) end },
        }
    },
    {
        key = "ranged",
        title = "Ranged",
        titleFunc = function(u)
            local _, c = UnitClass(u)
            if c == "MAGE" or c == "PRIEST" or c == "WARLOCK" then return "Wand" end
            return "Ranged"
        end,
        hideIf = function(u)
            if u == "player" then return UnitHasRelicSlot("player") end
            local _, c = UnitClass(u)
            return (c == "PALADIN" or c == "SHAMAN" or c == "DRUID")
        end,
        stats = {
            {
                label = "Ranged AP",
                hideIf = function(u)
                    local _, c = UnitClass(u)
                    return (c == "MAGE" or c == "PRIEST" or c == "WARLOCK")
                end,
                func = function(u) return Data:GetRangedAP(u) end
            },
            {
                label = "Ranged Crit",
                hideIf = function(u)
                    local _, c = UnitClass(u)
                    return (c == "MAGE" or c == "PRIEST" or c == "WARLOCK")
                end,
                func = function(u) return Data:GetRangedCrit(u) end
            },
            {
                label = "Hit Bonus",
                hideIf = function(u)
                    local _, c = UnitClass(u)
                    return (c == "MAGE" or c == "PRIEST" or c == "WARLOCK")
                end,
                func = function(u) return Data:GetRangedHitBonus(u) end
            },
            {
                label = "Miss (Boss +3)",
                hideIf = function(u)
                    local _, c = UnitClass(u)
                    return (c == "MAGE" or c == "PRIEST" or c == "WARLOCK")
                end,
                func = function(u) return Data:GetRangedMissBoss(u) end
            },
            { label = "Attack Speed", func = function(u) return Data:GetRangedSpeed(u) end },
        }
    },
    {
        key = "defense",
        title = "Defense",
        stats = {
            { label = "Armor", func = function(u) return Data:GetArmor(u) end },
            { label = "Defense", func = function(u) return Data:GetDefense(u) end },
            { label = "Dodge", func = function(u) return Data:GetDodge(u) end },
            { label = "Parry", func = function(u) return Data:GetParry(u) end },
            { label = "Block", func = function(u) return Data:GetBlock(u) end },
            { label = "Avoidance", func = function(u) return Data:GetAvoidance(u) end },
        }
    },
    {
        key = "spell",
        title = "Spell & Mana",
        hideIf = function(u)
            local _, c = UnitClass(u)
            if c == "WARRIOR" or c == "ROGUE" then
                return not Data:HasAnySpellBonus(u)
            end
            return false
        end,
        stats = {
            {
                label = "Spell Damage",
                dmgCat = "ALL",
                hideIf = function(u)
                    local _, c = UnitClass(u)
                    if c == "WARRIOR" or c == "ROGUE" or c == "HUNTER" then
                        return not Data:HasSingleSpellStat("spellDmg", u)
                    end
                    return false
                end,
                func = function(u) return Data:GetSpellDamage(u) end
            },
            { label = "  Arcane Dmg", color = "80deea", dmgCat = "arcane", hideIf = function(u) return not Data:HasSpecificSchoolDamage("arcane", u) end, func = function(u) return Data:GetSchoolDamage("arcane", u) end },
            { label = "  Fire Dmg", color = "ff5252", dmgCat = "fire", hideIf = function(u) return not Data:HasSpecificSchoolDamage("fire", u) end, func = function(u) return Data:GetSchoolDamage("fire", u) end },
            { label = "  Frost Dmg", color = "40c4ff", dmgCat = "frost", hideIf = function(u) return not Data:HasSpecificSchoolDamage("frost", u) end, func = function(u) return Data:GetSchoolDamage("frost", u) end },
            { label = "  Holy Dmg", color = "ffea80", dmgCat = "holy", hideIf = function(u) return not Data:HasSpecificSchoolDamage("holy", u) end, func = function(u) return Data:GetSchoolDamage("holy", u) end },
            { label = "  Nature Dmg", color = "69f0ae", dmgCat = "nature", hideIf = function(u) return not Data:HasSpecificSchoolDamage("nature", u) end, func = function(u) return Data:GetSchoolDamage("nature", u) end },
            { label = "  Shadow Dmg", color = "d580ff", dmgCat = "shadow", hideIf = function(u) return not Data:HasSpecificSchoolDamage("shadow", u) end, func = function(u) return Data:GetSchoolDamage("shadow", u) end },
            {
                label = "Healing Power",
                hideIf = function(u)
                    local _, c = UnitClass(u)
                    if c == "WARRIOR" or c == "ROGUE" or c == "HUNTER" then
                        return not Data:HasSingleSpellStat("heal", u)
                    end
                    return false
                end,
                func = function(u) return Data:GetHealingPower(u) end
            },
            {
                label = "Spell Crit",
                critCat = "ALL",
                hideIf = function(u)
                    local _, c = UnitClass(u)
                    if c == "WARRIOR" or c == "ROGUE" or c == "HUNTER" then
                        return not Data:HasSingleSpellStat("spellCrit", u)
                    end
                    return false
                end,
                func = function(u) return Data:GetSpellCrit(u) end
            },
            { label = "  Holy Crit", color = "ffea80", critCat = "holyCrit", hideIf = function(u) return not Data:HasSpecificSpellCrit("holyCrit", u) end, func = function(u) return Data:GetSpecificSpellCrit("holyCrit", u) end },
            { label = "  Fire Crit", color = "ff5252", critCat = "fireCrit", hideIf = function(u) return not Data:HasSpecificSpellCrit("fireCrit", u) end, func = function(u) return Data:GetSpecificSpellCrit("fireCrit", u) end },
            { label = "  Incinerate Crit", color = "ff5252", critCat = "incinerateCrit", hideIf = function(u) return not Data:HasSpecificSpellCrit("incinerateCrit", u) end, func = function(u) return Data:GetSpecificSpellCrit("incinerateCrit", u) end },
            { label = "  Arcane Exp. Crit", color = "80deea", critCat = "arcaneExpCrit", hideIf = function(u) return not Data:HasSpecificSpellCrit("arcaneExpCrit", u) end, func = function(u) return Data:GetSpecificSpellCrit("arcaneExpCrit", u) end },
            { label = "  Flamestrike Crit", color = "ff5252", critCat = "flamestrikeCrit", hideIf = function(u) return not Data:HasSpecificSpellCrit("flamestrikeCrit", u) end, func = function(u) return Data:GetSpecificSpellCrit("flamestrikeCrit", u) end },
            { label = "  Destruction Crit", color = "d580ff", critCat = "destructionCrit", hideIf = function(u) return not Data:HasSpecificSpellCrit("destructionCrit", u) end, func = function(u) return Data:GetSpecificSpellCrit("destructionCrit", u) end },
            { label = "  Searing Pain Crit", color = "ff5252", critCat = "searingPainCrit", hideIf = function(u) return not Data:HasSpecificSpellCrit("searingPainCrit", u) end, func = function(u) return Data:GetSpecificSpellCrit("searingPainCrit", u) end },
            { label = "  Moonfire Crit", color = "80deea", critCat = "moonfireCrit", hideIf = function(u) return not Data:HasSpecificSpellCrit("moonfireCrit", u) end, func = function(u) return Data:GetSpecificSpellCrit("moonfireCrit", u) end },
            { label = "  Regrowth Crit", color = "69f0ae", critCat = "regrowthCrit", hideIf = function(u) return not Data:HasSpecificSpellCrit("regrowthCrit", u) end, func = function(u) return Data:GetSpecificSpellCrit("regrowthCrit", u) end },
            { label = "  Healing Crit", color = "69f0ae", critCat = "healingCrit", hideIf = function(u) return not Data:HasSpecificSpellCrit("healingCrit", u) end, func = function(u) return Data:GetSpecificSpellCrit("healingCrit", u) end },
            { label = "  Lightning Crit", color = "40c4ff", critCat = "lightningCrit", hideIf = function(u) return not Data:HasSpecificSpellCrit("lightningCrit", u) end, func = function(u) return Data:GetSpecificSpellCrit("lightningCrit", u) end },
            {
                label = "Spell Hit",
                hideIf = function(u)
                    local _, c = UnitClass(u)
                    if c == "WARRIOR" or c == "ROGUE" or c == "HUNTER" then
                        return not Data:HasSingleSpellStat("spellHit", u)
                    end
                    return false
                end,
                func = function(u) return Data:GetSpellHitBonus(u) end
            },
                        {
                label = "MP5 (Regen/Cast)",
                hideIf = function(u)
                    local _, c = UnitClass(u)
                    if c == "WARRIOR" or c == "ROGUE" then
                        return not Data:HasSingleSpellStat("mp5", u)
                    end
                    return UnitPowerType(u) ~= 0
                end,
                func = function(u) return Data:GetMP5(u) end
            },
        }
    }
}

local SLOT_NAMES = {
    "CharacterHeadSlot", "CharacterNeckSlot", "CharacterShoulderSlot", "CharacterBackSlot",
    "CharacterChestSlot", "CharacterWristSlot", "CharacterHandsSlot", "CharacterWaistSlot",
    "CharacterLegsSlot", "CharacterFeetSlot", "CharacterFinger0Slot", "CharacterFinger1Slot",
    "CharacterTrinket0Slot", "CharacterTrinket1Slot", "CharacterMainHandSlot",
    "CharacterSecondaryHandSlot", "CharacterRangedSlot"
}

local function UpdateGearBorders()
    for i = 1, table.getn(SLOT_NAMES) do
        local slotFrame = getglobal(SLOT_NAMES[i])
        if slotFrame then
            if not slotFrame.csQualityBorder then
                local border = slotFrame:CreateTexture(nil, "OVERLAY")
                border:SetTexture("Interface\\Buttons\\UI-ActionButton-Border")
                border:SetBlendMode("ADD")
                border:SetAlpha(0.75)
                border:SetPoint("TOPLEFT", slotFrame, "TOPLEFT", -11, 11)
                border:SetPoint("BOTTOMRIGHT", slotFrame, "BOTTOMRIGHT", 11, -11)
                slotFrame.csQualityBorder = border
            end

            if not CharStatsDB.showQualityBorders then
                slotFrame.csQualityBorder:Hide()
            else
                local quality = GetInventoryItemQuality("player", slotFrame:GetID())
                if quality and quality > 1 then
                    local r, g, b = GetItemQualityColor(quality)
                    slotFrame.csQualityBorder:SetVertexColor(r, g, b)
                    slotFrame.csQualityBorder:Show()
                else
                    slotFrame.csQualityBorder:Hide()
                end
            end
        end
    end
end

local configFrame
local playerPanel, inspectPanel

local function AdjustCenterAndRightFrames()
    local leftFrame = GetLeftFrame and GetLeftFrame()
    if not leftFrame or not leftFrame:IsVisible() then return end

    local extraWidth = 0
    if leftFrame == CharacterFrame and playerPanel and playerPanel:IsVisible() then
        extraWidth = 203
    elseif leftFrame == InspectFrame and inspectPanel and inspectPanel:IsVisible() then
        extraWidth = 203
    end

    local centerFrame = GetCenterFrame and GetCenterFrame()
    if centerFrame and centerFrame:IsVisible() and centerFrame ~= leftFrame then
        local leftEdge = leftFrame:GetLeft() or 0
        local desiredLeft = leftEdge + 384 + extraWidth
        local curLeft = centerFrame:GetLeft() or 0
        if math.abs(curLeft - desiredLeft) > 2 then
            centerFrame:ClearAllPoints()
            centerFrame:SetPoint("TOPLEFT", leftFrame, "TOPLEFT", 384 + extraWidth, 0)
        end
    end
end

local function SyncPanelWidths()
    local charOpen = (playerPanel and playerPanel:IsVisible()) and true or false
    local inspOpen = (inspectPanel and inspectPanel:IsVisible()) and true or false
    if UIPanelWindows then
        if UIPanelWindows["CharacterFrame"] then
            UIPanelWindows["CharacterFrame"].width = charOpen and 587 or 384
        end
        if UIPanelWindows["InspectFrame"] then
            UIPanelWindows["InspectFrame"].width = inspOpen and 587 or 384
        end
    end
end

local function UpdatePanelLayout()
    if not CharStats.IS_CLASSIC then
        SyncPanelWidths()
        if UpdateUIPanelPositions then
            UpdateUIPanelPositions()
        end
        AdjustCenterAndRightFrames()
        return
    end

    if InCombatLockdown and InCombatLockdown() then return end

    local charW = (playerPanel and playerPanel:IsVisible()) and 595 or 384
    if UIPanelWindows and UIPanelWindows["CharacterFrame"] then
        UIPanelWindows["CharacterFrame"].width = charW
    end

    local inspW = (inspectPanel and inspectPanel:IsVisible()) and 595 or 384
    if UIPanelWindows and UIPanelWindows["InspectFrame"] then
        UIPanelWindows["InspectFrame"].width = inspW
    end

    if InspectFrame and InspectFrame:IsVisible() and CharacterFrame and CharacterFrame:IsVisible() then
        local offset = (inspectPanel and inspectPanel:IsVisible()) and 205 or 0
        CharacterFrame:ClearAllPoints()
        CharacterFrame:SetPoint("TOPLEFT", InspectFrame, "TOPRIGHT", offset, 0)
    end
end

if not CharStats.IS_CLASSIC then
    local origShowUIPanel = ShowUIPanel
    ShowUIPanel = function(frame, force)
        SyncPanelWidths()
        origShowUIPanel(frame, force)
        SyncPanelWidths()
        if UpdateUIPanelPositions then
            UpdateUIPanelPositions()
        end
        AdjustCenterAndRightFrames()
    end

    local origHideUIPanel = HideUIPanel
    HideUIPanel = function(frame)
        origHideUIPanel(frame)
        SyncPanelWidths()
        if UpdateUIPanelPositions then
            UpdateUIPanelPositions()
        end
        AdjustCenterAndRightFrames()
    end
end

local function CreateStatPanel(name, parent, unit)
    local panel = CreateFrame("Frame", name, parent, CharStats.IS_CLASSIC and "BackdropTemplate" or nil)
    panel:SetWidth(235)
    panel:SetHeight(428)
    panel:SetPoint("TOPLEFT", parent, "TOPLEFT", 352, -12)
    panel:SetBackdrop({
        bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background",
        edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
        tile = true, tileSize = 32, edgeSize = 32,
        insets = { left = 11, right = 12, top = 12, bottom = 11 }
    })
    panel:SetBackdropColor(0.05, 0.05, 0.05, 0.94)

    local title = panel:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    title:SetPoint("TOP", panel, "TOP", 0, -14)
    title:SetText(unit == "player" and "Character Stats" or "Inspect Stats")
    panel.titleText = title

    local cfgBtn = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
    cfgBtn:SetWidth(205)
    cfgBtn:SetHeight(20)
    cfgBtn:SetPoint("TOP", panel, "TOP", 0, -32)
    cfgBtn:SetText("Settings")
    cfgBtn:SetScript("OnClick", function()
        if configFrame:IsVisible() then configFrame:Hide() else configFrame:Show() end
    end)

    local scrollFrame = CreateFrame("ScrollFrame", name .. "Scroll", panel, "UIPanelScrollFrameTemplate")
    scrollFrame:SetPoint("TOPLEFT", panel, "TOPLEFT", 12, -58)
    scrollFrame:SetPoint("BOTTOMRIGHT", panel, "BOTTOMRIGHT", -32, 14)

    local scrollChild = CreateFrame("Frame", name .. "ScrollChild", scrollFrame)
    scrollChild:SetWidth(190)
    scrollChild:SetHeight(400)
    scrollFrame:SetScrollChild(scrollChild)

    panel.unit = unit
    panel.scrollChild = scrollChild
    panel.linePool = {}
    panel.activeLines = {}
    return panel
end

local csTooltipIcons = {}

local function HideTooltipIcons()
    for i = 1, table.getn(csTooltipIcons) do
        csTooltipIcons[i]:Hide()
    end
end

local function GetTooltipIcon(idx)
    if not csTooltipIcons[idx] then
        local tex = GameTooltip:CreateTexture(nil, "OVERLAY")
        tex:SetWidth(14)
        tex:SetHeight(14)
        csTooltipIcons[idx] = tex
    end
    return csTooltipIcons[idx]
end

local function ShowSpellCritTooltip(owner, unit, critCat)
    HideTooltipIcons()
    local baseTotal, catData, allCats = Data:GetSpellCritCategoryDetails(critCat, unit)
    GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
    if critCat == "ALL" then
        GameTooltip:SetText("Spell Critical Strike", 1, 1, 1)
        GameTooltip:AddLine(string.format("Base Spell Crit: %.2f%%", baseTotal), 1.0, 0.82, 0.0)
        local hasAny = false
        for k, v in pairs(allCats) do
            if not hasAny then
                GameTooltip:AddLine(" ")
                GameTooltip:AddLine("Talent / School Bonuses:", 0.8, 0.8, 0.8)
                hasAny = true
            end
            GameTooltip:AddLine(string.format("%s: %.2f%% (+%d%%)", v.title, baseTotal + v.bonus, v.bonus), 0.1, 1.0, 0.1)
        end
        if not hasAny then
            GameTooltip:AddLine("No specific spell crit talents active.", 0.6, 0.6, 0.6)
        end
    elseif catData then
        GameTooltip:SetText(string.format("%s: %.2f%%", catData.title, baseTotal + catData.bonus), 1, 1, 1)
        for i = 1, table.getn(catData.sources) do
            GameTooltip:AddLine(catData.sources[i], 0.1, 1.0, 0.1)
        end
        if catData.spells and table.getn(catData.spells) > 0 then
            GameTooltip:AddLine(" ")
            GameTooltip:AddLine("Affected Spells:", 0.8, 0.8, 0.8)
            for i = 1, table.getn(catData.spells) do
                local sp = catData.spells[i]
                GameTooltip:AddLine("     " .. sp.name, 1.0, 0.82, 0.0)
                local lineIdx = GameTooltip:NumLines()
                local tex = GetTooltipIcon(i)
                local leftFS = getglobal("GameTooltipTextLeft" .. lineIdx)
                if tex and leftFS and sp.icon then
                    tex:SetTexture("Interface\\Icons\\" .. sp.icon)
                    tex:ClearAllPoints()
                    tex:SetPoint("LEFT", leftFS, "LEFT", 0, 0)
                    tex:Show()
                end
            end
        end
    end
    GameTooltip:Show()
end

local function ShowSpellDamageTooltip(owner, unit, dmgCat)
    HideTooltipIcons()
    local baseDmg, catData, allSchools = Data:GetSchoolDamageCategoryDetails(dmgCat, unit)
    GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
    if dmgCat == "ALL" then
        GameTooltip:SetText("Spell Damage", 1, 1, 1)
        GameTooltip:AddLine(string.format("Base Spell Damage: +%d", baseDmg), 1.0, 0.82, 0.0)
        local hasAny = false
        for k, v in pairs(allSchools) do
            if not hasAny then
                GameTooltip:AddLine(" ")
                GameTooltip:AddLine("School Damage Bonuses:", 0.8, 0.8, 0.8)
                hasAny = true
            end
            GameTooltip:AddLine(string.format("%s: +%d (+%d school)", v.title, v.total, v.bonus), 0.1, 1.0, 0.1)
        end
        if not hasAny then
            GameTooltip:AddLine("No specific school damage bonuses active.", 0.6, 0.6, 0.6)
        end
    elseif catData then
        GameTooltip:SetText(string.format("%s: +%d", catData.title, catData.total), 1, 1, 1)
        GameTooltip:AddLine(string.format("Base Spell Damage (+%d) + School Bonus (+%d)", baseDmg, catData.bonus), 0.1, 1.0, 0.1)
        if catData.spells and table.getn(catData.spells) > 0 then
            GameTooltip:AddLine(" ")
            GameTooltip:AddLine("Affected Spells:", 0.8, 0.8, 0.8)
            for i = 1, table.getn(catData.spells) do
                local sp = catData.spells[i]
                GameTooltip:AddLine("     " .. sp.name, 1.0, 0.82, 0.0)
                local lineIdx = GameTooltip:NumLines()
                local tex = GetTooltipIcon(i)
                local leftFS = getglobal("GameTooltipTextLeft" .. lineIdx)
                if tex and leftFS and sp.icon then
                    tex:SetTexture("Interface\\Icons\\" .. sp.icon)
                    tex:ClearAllPoints()
                    tex:SetPoint("LEFT", leftFS, "LEFT", 0, 0)
                    tex:Show()
                end
            end
        end
    end
    GameTooltip:Show()
end

local function RefreshPanel(panel)
    if not panel or not panel:IsVisible() then return end
    local unit = panel.unit
    if unit == "target" and not UnitExists("target") then return end
    Data:InvalidateCache(unit)

    panel.hitPool = panel.hitPool or {}
    panel.activeHits = panel.activeHits or {}
    for i = 1, table.getn(panel.activeHits) do
        panel.activeHits[i]:Hide()
        table.insert(panel.hitPool, panel.activeHits[i])
    end
    panel.activeHits = {}

    for i = 1, table.getn(panel.activeLines) do
        panel.activeLines[i]:Hide()
        table.insert(panel.linePool, panel.activeLines[i])
    end
    panel.activeLines = {}

    local function AcquireLine()
        local count = table.getn(panel.linePool)
        if count > 0 then
            local l = table.remove(panel.linePool, count)
            l:Show()
            return l
        end
        local l = panel.scrollChild:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        l:SetJustifyH("LEFT")
        return l
    end

    local function AcquireHitBox()
        local count = table.getn(panel.hitPool)
        if count > 0 then
            local hb = table.remove(panel.hitPool, count)
            hb:Show()
            return hb
        end
        local hb = CreateFrame("Button", nil, panel.scrollChild)
        hb:SetHeight(15)
        hb:SetWidth(175)
        hb:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight")
        return hb
    end

    local yOffset = -5
    for i = 1, table.getn(STAT_LIST) do
        local cat = STAT_LIST[i]
        local isCatHidden = cat.hideIf and cat.hideIf(unit)
        if CharStatsDB.categories[cat.key] and not isCatHidden then
            local header = AcquireLine()
            header:SetFontObject(GameFontNormal)
            header:SetPoint("TOPLEFT", panel.scrollChild, "TOPLEFT", 8, yOffset)
            local catTitle = (cat.titleFunc and cat.titleFunc(unit)) or cat.title
            header:SetText("|cff" .. WOW_YELLOW .. catTitle .. "|r")
            table.insert(panel.activeLines, header)
            yOffset = yOffset - 18

            for j = 1, table.getn(cat.stats) do
                local stat = cat.stats[j]
                local isStatHidden = stat.hideIf and stat.hideIf(unit)
                if not isStatHidden then
                    local row = AcquireLine()
                    row:SetFontObject(GameFontHighlightSmall)
                    row:SetPoint("TOPLEFT", panel.scrollChild, "TOPLEFT", 12, yOffset)
                    local labelColor = stat.color or WOW_YELLOW
                    local statLabel = (stat.labelFunc and stat.labelFunc(unit)) or stat.label
                    row:SetText(string.format("|cff%s%s:|r |cffffffff%s|r", labelColor, statLabel, tostring(stat.func(unit))))
                    table.insert(panel.activeLines, row)

                    if stat.critCat then
                        local hb = AcquireHitBox()
                        hb:SetPoint("TOPLEFT", panel.scrollChild, "TOPLEFT", 8, yOffset + 2)
                        local uRef = unit
                        local cRef = stat.critCat
                        hb:SetScript("OnEnter", function(self) ShowSpellCritTooltip(self or this, uRef, cRef) end)
                        hb:SetScript("OnLeave", function() HideTooltipIcons(); GameTooltip:Hide() end)
                        table.insert(panel.activeHits, hb)
                    elseif stat.dmgCat then
                        local hb = AcquireHitBox()
                        hb:SetPoint("TOPLEFT", panel.scrollChild, "TOPLEFT", 8, yOffset + 2)
                        local uRef = unit
                        local dRef = stat.dmgCat
                        hb:SetScript("OnEnter", function(self) ShowSpellDamageTooltip(self or this, uRef, dRef) end)
                        hb:SetScript("OnLeave", function() HideTooltipIcons(); GameTooltip:Hide() end)
                        table.insert(panel.activeHits, hb)
                    end

                    yOffset = yOffset - 15
                end
            end
            yOffset = yOffset - 8
        end
    end
    panel.scrollChild:SetHeight(math.abs(yOffset) + 20)
    local sf = panel.scrollChild:GetParent()
    if sf and sf.UpdateScrollChildRect then
        sf:UpdateScrollChildRect()
    end
end

local function RefreshAllPanels()
    RefreshPanel(playerPanel)
    RefreshPanel(inspectPanel)
end
CharStats.RefreshAllPanels = RefreshAllPanels

local function CreateConfigWindow()
    configFrame = CreateFrame("Frame", "CharStatsConfigFrame", UIParent, CharStats.IS_CLASSIC and "BackdropTemplate" or nil)
    configFrame:SetWidth(230)
    configFrame:SetHeight(280)
    configFrame:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
    configFrame:SetFrameStrata("DIALOG")
    configFrame:SetBackdrop({
        bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background",
        edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
        tile = true, tileSize = 32, edgeSize = 32,
        insets = { left = 11, right = 12, top = 12, bottom = 11 }
    })
    configFrame:SetBackdropColor(0.05, 0.05, 0.05, 0.94)
    configFrame:SetMovable(true)
    configFrame:EnableMouse(true)
    configFrame:RegisterForDrag("LeftButton")
    configFrame:SetScript("OnDragStart", function(self) (self or this):StartMoving() end)
    configFrame:SetScript("OnDragStop", function(self) (self or this):StopMovingOrSizing() end)
    configFrame:Hide()
    table.insert(UISpecialFrames, "CharStatsConfigFrame")

    local closeBtn = CreateFrame("Button", nil, configFrame, "UIPanelCloseButton")
    closeBtn:SetPoint("TOPRIGHT", configFrame, "TOPRIGHT", -5, -5)

    local title = configFrame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    title:SetPoint("TOP", configFrame, "TOP", 0, -16)
    title:SetText("Character Stats Settings")

    local y = -42
    local borderCb = CreateFrame("CheckButton", "CharStatsBorderCB", configFrame, "UICheckButtonTemplate")
    borderCb:SetPoint("TOPLEFT", configFrame, "TOPLEFT", 18, y)
    getglobal("CharStatsBorderCBText"):SetText("Item Quality Borders")
    borderCb:SetChecked(CharStatsDB.showQualityBorders)
    borderCb:SetScript("OnClick", function(self)
        local obj = self or this
        CharStatsDB.showQualityBorders = (obj:GetChecked() == 1 or obj:GetChecked() == true)
        UpdateGearBorders()
    end)
    y = y - 32

    for i = 1, table.getn(STAT_LIST) do
        local cat = STAT_LIST[i]
        local cbName = "CharStatsCatCB" .. i
        local cb = CreateFrame("CheckButton", cbName, configFrame, "UICheckButtonTemplate")
        cb:SetPoint("TOPLEFT", configFrame, "TOPLEFT", 18, y)
        getglobal(cbName .. "Text"):SetText(cat.title)
        cb:SetChecked(CharStatsDB.categories[cat.key])
        local catKey = cat.key
        cb:SetScript("OnClick", function(self)
            local obj = self or this
            CharStatsDB.categories[catKey] = (obj:GetChecked() == 1 or obj:GetChecked() == true)
            RefreshAllPanels()
        end)
        y = y - 28
    end
end

local function InitInspectUI()
    if not InspectFrame or inspectPanel then return end

    inspectPanel = CreateStatPanel("CharStatsInspectFrame", InspectFrame, "target")

    local toggleBtn = CreateFrame("Button", "CharStatsInspectToggleButton", InspectPaperDollFrame, "UIPanelButtonTemplate")
    toggleBtn:SetWidth(54)
    toggleBtn:SetHeight(20)
    toggleBtn:SetPoint("BOTTOMRIGHT", InspectPaperDollFrame, "BOTTOMRIGHT", -40, 86)
    toggleBtn:SetText(CharStatsDB.inspectIsOpen and "< Stats" or "Stats >")
    toggleBtn:SetScript("OnClick", function(self)
        local obj = self or this
        CharStatsDB.inspectIsOpen = not CharStatsDB.inspectIsOpen
        if CharStatsDB.inspectIsOpen then
            inspectPanel:Show()
            obj:SetText("< Stats")
            RefreshPanel(inspectPanel)
        else
            inspectPanel:Hide()
            obj:SetText("Stats >")
        end
        UpdatePanelLayout()
    end)

    if CharStatsDB.inspectIsOpen then inspectPanel:Show() else inspectPanel:Hide() end
    inspectPanel:SetScript("OnShow", function() RefreshPanel(inspectPanel) end)

    local origInspectShow = InspectFrame:GetScript("OnShow")
    InspectFrame:SetScript("OnShow", function(self)
        if origInspectShow then
            if CharStats.IS_CLASSIC then origInspectShow(self) else origInspectShow() end
        end
        if CharStats.ResetInspectTalents then CharStats.ResetInspectTalents() end
        if UnitExists("target") then
            Data:RequestInspectData(UnitName("target"))
        end
        if CharStats.UpdateInspectTalentsUI then CharStats.UpdateInspectTalentsUI() end
        if CharStatsDB.inspectIsOpen then
            inspectPanel:Show()
            RefreshPanel(inspectPanel)
        else
            inspectPanel:Hide()
        end
        UpdatePanelLayout()
    end)

    local origInspectHide = InspectFrame:GetScript("OnHide")
    InspectFrame:SetScript("OnHide", function(self)
        if origInspectHide then
            if CharStats.IS_CLASSIC then origInspectHide(self) else origInspectHide() end
        end
        if CharStats.ResetInspectTalents then CharStats.ResetInspectTalents() end
        UpdatePanelLayout()
    end)

    if CharStats.InitInspectTalentsUI then
        CharStats.InitInspectTalentsUI()
    end
    UpdatePanelLayout()
end

local function InitUI()
    playerPanel = CreateStatPanel("CharStatsFrame", PaperDollFrame, "player")

    local toggleBtn = CreateFrame("Button", "CharStatsToggleButton", PaperDollFrame, "UIPanelButtonTemplate")
    toggleBtn:SetWidth(54)
    toggleBtn:SetHeight(20)
    toggleBtn:SetPoint("BOTTOMRIGHT", PaperDollFrame, "BOTTOMRIGHT", -40, 86)
    toggleBtn:SetText(CharStatsDB.isOpen and "< Stats" or "Stats >")
    toggleBtn:SetScript("OnClick", function(self)
        local obj = self or this
        CharStatsDB.isOpen = not CharStatsDB.isOpen
        if CharStatsDB.isOpen then
            playerPanel:Show()
            obj:SetText("< Stats")
            RefreshPanel(playerPanel)
        else
            playerPanel:Hide()
            obj:SetText("Stats >")
        end
        UpdatePanelLayout()
    end)

    if CharStatsDB.isOpen then playerPanel:Show() else playerPanel:Hide() end
    playerPanel:SetScript("OnShow", function()
        RefreshPanel(playerPanel)
        UpdatePanelLayout()
    end)
    playerPanel:SetScript("OnHide", UpdatePanelLayout)

    local origOnShow = PaperDollFrame:GetScript("OnShow")
    PaperDollFrame:SetScript("OnShow", function(self)
        if origOnShow then origOnShow(self) end
        UpdateGearBorders()
        RefreshPanel(playerPanel)
        UpdatePanelLayout()
    end)

    CreateConfigWindow()
    if InspectFrame then InitInspectUI() end
end

local eventFrame = CreateFrame("Frame")
eventFrame:RegisterEvent("ADDON_LOADED")
eventFrame:RegisterEvent("PLAYER_LOGIN")
if not CharStats.IS_CLASSIC then
    eventFrame:RegisterEvent("PLAYER_AURAS_CHANGED")
    eventFrame:RegisterEvent("PARTY_MEMBERS_CHANGED")
else
    eventFrame:RegisterEvent("GROUP_ROSTER_UPDATE")
    eventFrame:RegisterEvent("PLAYER_EQUIPMENT_CHANGED")
    eventFrame:RegisterEvent("INSPECT_READY")
end
eventFrame:RegisterEvent("UNIT_INVENTORY_CHANGED")
eventFrame:RegisterEvent("UNIT_STATS")
eventFrame:RegisterEvent("UNIT_AURA")
eventFrame:RegisterEvent("UNIT_ATTACK_POWER")
eventFrame:RegisterEvent("UNIT_ATTACK_SPEED")
eventFrame:RegisterEvent("UPDATE_SHAPESHIFT_FORMS")
eventFrame:RegisterEvent("CHARACTER_POINTS_CHANGED")
eventFrame:RegisterEvent("CHAT_MSG_ADDON")
if not CharStats.IS_CLASSIC then
    eventFrame:RegisterEvent("CHAT_MSG_CHANNEL")
    local origChatFrameOnEvent = ChatFrame_OnEvent
    ChatFrame_OnEvent = function(event)
        if event == "CHAT_MSG_CHANNEL" and arg1 and string.sub(arg1, 1, 6) == "CSYNC:" then
            return
        end
        if (event == "CHAT_MSG_CHANNEL_NOTICE" or event == "CHAT_MSG_CHANNEL_JOIN" or event == "CHAT_MSG_CHANNEL_LEAVE") and arg9 and string.lower(arg9) == "charstatssync" then
            return
        end
        origChatFrameOnEvent(event)
    end
end
eventFrame:RegisterEvent("RAID_ROSTER_UPDATE")
eventFrame:RegisterEvent("PLAYER_TARGET_CHANGED")

local delayTimer = 0
local inspectTimer = 0
local pushTimer = 0
local loginRescanTimer = 0
local loginRescanCount = 0
local needsUpdate = false
local needsBorderUpdate = false
local needsStatPush = false

eventFrame:SetScript("OnUpdate", function(self, elapsed)
    local dt = elapsed or arg1 or 0
    if loginRescanCount < 3 then
        loginRescanTimer = loginRescanTimer + dt
        if loginRescanTimer >= 1.5 then
            loginRescanTimer = 0
            loginRescanCount = loginRescanCount + 1
            Data:InvalidateCache("player")
            UpdateGearBorders()
            RefreshAllPanels()
        end
    end
    if inspectPanel and inspectPanel:IsVisible() then
        inspectTimer = inspectTimer + dt
        if inspectTimer >= 0.5 then
            inspectTimer = 0
            RefreshPanel(inspectPanel)
        end
    end
    if needsUpdate then
        delayTimer = delayTimer + dt
        if delayTimer >= 0.05 then
            needsUpdate = false
            delayTimer = 0
            RefreshAllPanels()
            if needsBorderUpdate then
                needsBorderUpdate = false
                UpdateGearBorders()
            end
        end
    end
    if needsStatPush then
        pushTimer = pushTimer + dt
        if pushTimer >= 0.25 then
            needsStatPush = false
            pushTimer = 0
            Data:PushStatsOnGearChange()
        end
    end
end)

eventFrame:SetScript("OnEvent", function(self, ev, a1, a2, a3, a4)
    ev = ev or event
    a1 = a1 or arg1
    a2 = a2 or arg2
    a4 = a4 or arg4

    if ev == "ADDON_LOADED" then
        if a1 == "CharStats" then
            if C_ChatInfo and C_ChatInfo.RegisterAddonMessagePrefix then
                C_ChatInfo.RegisterAddonMessagePrefix("CHARSTATS")
            end
            CharStatsDB = CharStatsDB or {}
            if CharStatsDB.isOpen == nil then CharStatsDB.isOpen = defaults.isOpen end
            if CharStatsDB.inspectIsOpen == nil then CharStatsDB.inspectIsOpen = defaults.inspectIsOpen end
            if CharStatsDB.showQualityBorders == nil then CharStatsDB.showQualityBorders = defaults.showQualityBorders end
            CharStatsDB.categories = CharStatsDB.categories or {}
            for k, v in pairs(defaults.categories) do
                if CharStatsDB.categories[k] == nil then
                    CharStatsDB.categories[k] = v
                end
            end
        elseif a1 == "Blizzard_InspectUI" then
            InitInspectUI()
        end
    elseif ev == "PLAYER_LOGIN" then
        InitUI()
        if Data.InitHiddenSyncChannel then
            Data:InitHiddenSyncChannel()
        end
        Data:BroadcastTalents(true)
    elseif ev == "CHAT_MSG_ADDON" then
        Data:OnAddonMessage(a1, a2, a4)
        Data:InvalidateCache("target")
        needsUpdate = true
        delayTimer = 0
    elseif ev == "CHAT_MSG_CHANNEL" then
        if a1 and string.sub(a1, 1, 6) == "CSYNC:" then
            Data:OnAddonMessage("CHARSTATS", string.sub(a1, 7), a2)
            Data:InvalidateCache("target")
            needsUpdate = true
            delayTimer = 0
        end
    elseif ev == "CHARACTER_POINTS_CHANGED" then
        Data:BroadcastTalents(true)
        needsUpdate = true
    elseif ev == "PARTY_MEMBERS_CHANGED" or ev == "GROUP_ROSTER_UPDATE" or ev == "RAID_ROSTER_UPDATE" then
        Data:BroadcastTalents(false)
    elseif ev == "PLAYER_TARGET_CHANGED" then
        if CharStats.ResetInspectTalents then CharStats.ResetInspectTalents() end
        if InspectFrame and InspectFrame:IsVisible() and UnitExists("target") then
            Data:RequestInspectData(UnitName("target"))
            if CharStats.UpdateInspectTalentsUI then
                CharStats.UpdateInspectTalentsUI()
            end
            needsUpdate = true
        end
    elseif ev == "PLAYER_EQUIPMENT_CHANGED" or ev == "INSPECT_READY" then
        Data:InvalidateCache("player")
        Data:InvalidateCache("target")
        if ev == "PLAYER_EQUIPMENT_CHANGED" then
            needsStatPush = true
            pushTimer = 0
        end
        needsUpdate = true
        needsBorderUpdate = true
        delayTimer = 0
    else
        if (ev == "UNIT_INVENTORY_CHANGED" or ev == "UNIT_STATS" or ev == "UNIT_AURA" or ev == "UNIT_ATTACK_POWER" or ev == "UNIT_ATTACK_SPEED") and a1 ~= "player" and a1 ~= "target" then
            return
        end
        if ev == "UNIT_INVENTORY_CHANGED" and a1 == "player" then
            Data:InvalidateCache("player")
            needsStatPush = true
            pushTimer = 0
            needsBorderUpdate = true
        end
        needsUpdate = true
        delayTimer = 0
    end
end)

SLASH_CHARSTATS1 = "/cs"
SLASH_CHARSTATS2 = "/charstats"
SlashCmdList["CHARSTATS"] = function(msg)
    local cmd = string.lower(msg or "")
    if cmd == "config" or cmd == "settings" then
        if configFrame:IsVisible() then configFrame:Hide() else configFrame:Show() end
    elseif cmd == "debug" then
        Data:DebugBuffs()
    elseif cmd == "missing" or cmd == "users" or cmd == "check" then
        Data:PingAddonUsers()
        DEFAULT_CHAT_FRAME:AddMessage("|cff69e2ff[CharStats]|r Checking party/raid for CharStats addon...")
        local waitFrame = CreateFrame("Frame")
        local t = 0
        waitFrame:SetScript("OnUpdate", function(self, elapsed)
            t = t + (elapsed or arg1 or 0)
            if t >= 1.2 then
                waitFrame:SetScript("OnUpdate", nil)
                Data:PrintMissingAddonUsers()
            end
        end)
    elseif cmd == "ammo" or cmd == "ammo say" or cmd == "ammo raid" or cmd == "ammo party" then
        local announce = (cmd ~= "ammo")
        Data:RequestGroupHunterAmmo()
        DEFAULT_CHAT_FRAME:AddMessage("|cff69e2ff[CharStats Ammo]|r Requesting ammo data from group...")
        local waitFrame = CreateFrame("Frame")
        local t = 0
        waitFrame:SetScript("OnUpdate", function(self, elapsed)
            t = t + (elapsed or arg1 or 0)
            if t >= 1.2 then
                waitFrame:SetScript("OnUpdate", nil)
                Data:PrintGroupHunterAmmo(announce)
            end
        end)
    else
        CharStatsDB.isOpen = not CharStatsDB.isOpen
        if CharStatsDB.isOpen then
            playerPanel:Show()
            if CharStatsToggleButton then CharStatsToggleButton:SetText("< Stats") end
            RefreshPanel(playerPanel)
        else
            playerPanel:Hide()
            if CharStatsToggleButton then CharStatsToggleButton:SetText("Stats >") end
        end
        UpdatePanelLayout()
    end
end