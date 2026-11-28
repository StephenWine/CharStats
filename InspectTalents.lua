CharStats = CharStats or {}

local CLASS_TALENT_BG = {
    WARRIOR = { "WarriorArms", "WarriorFury", "WarriorProtection" },
    PALADIN = { "PaladinCombat", "PaladinHoly", "PaladinProtection" },
    HUNTER = { "HunterBeastMastery", "HunterMarksmanship", "HunterSurvival" },
    ROGUE = { "RogueAssassination", "RogueCombat", "RogueSubtlety" },
    PRIEST = { "PriestDiscipline", "PriestHoly", "PriestShadow" },
    SHAMAN = { "ShamanElementalCombat", "ShamanEnhancement", "ShamanRestoration" },
    MAGE = { "MageArcane", "MageFire", "MageFrost" },
    WARLOCK = { "WarlockCurses", "WarlockDestruction", "WarlockSummoning" },
    DRUID = { "DruidBalance", "DruidFeralCombat", "DruidRestoration" },
}

local inspectTalentPanel = nil
local selectedTalentTab = 1
local talentButtons = {}
local branchTextures = {}
local arrowTextures = {}
local subTabs = {}

local function AcquireBranchTex(parent, idx)
    parent = parent or (inspectTalentPanel and inspectTalentPanel.scrollChild)
    if not parent then return nil end
    if not branchTextures[idx] then
        local tex = parent:CreateTexture(nil, "BACKGROUND")
        branchTextures[idx] = tex
    end
    branchTextures[idx]:Show()
    return branchTextures[idx]
end

local function AcquireArrowTex(parent, idx)
    parent = parent or (inspectTalentPanel and inspectTalentPanel.scrollChild)
    if not parent then return nil end
    if not arrowTextures[idx] then
        local tex = parent:CreateTexture(nil, "OVERLAY")
        arrowTextures[idx] = tex
    end
    arrowTextures[idx]:Show()
    return arrowTextures[idx]
end

local function SetTabBackground(bgTexName)
    if not inspectTalentPanel then return end
    local prefix = "Interface\\TalentFrame\\" .. (bgTexName or "WarriorArms") .. "-"
    inspectTalentPanel.bgTopLeft:SetTexture(prefix .. "TopLeft")
    inspectTalentPanel.bgTopRight:SetTexture(prefix .. "TopRight")
    inspectTalentPanel.bgBottomLeft:SetTexture(prefix .. "BottomLeft")
    inspectTalentPanel.bgBottomRight:SetTexture(prefix .. "BottomRight")
end
local function DrawPrereqBranches(scrollChild, tal, rank, branchIdx, arrowIdx)
    if not tal.prereqTier or tal.prereqTier == 0 or not tal.prereqCol or tal.prereqCol == 0 then
        return branchIdx, arrowIdx
    end

    local isUnlocked = (rank and rank > 0)
    local function StyleTex(tex)
        if not tex then return end
        if isUnlocked then
            tex:SetDesaturated(nil)
            tex:SetVertexColor(1.0, 1.0, 1.0)
        else
            tex:SetDesaturated(1)
            tex:SetVertexColor(0.8, 0.8, 0.8)
        end
    end

    local startX = 34 + (tal.prereqCol - 1) * 62 + 18.5
    local startY = -28 - (tal.prereqTier - 1) * 58 - 18.5
    local endX = 34 + (tal.col - 1) * 62 + 18.5
    local endY = -28 - (tal.tier - 1) * 58 - 18.5

    if tal.prereqCol == tal.col then
        local h = math.abs(endY - startY) - 36
        if h > 0 then
            branchIdx = branchIdx + 1
            local line = AcquireBranchTex(scrollChild, branchIdx)
            if line then
                line:SetTexture("Interface\\TalentFrame\\UI-TalentBranches")
                line:SetTexCoord(0.125, 0.25, 0.0, 0.5)
                StyleTex(line)
                line:SetWidth(32)
                line:SetHeight(h)
                line:ClearAllPoints()
                line:SetPoint("TOP", scrollChild, "TOPLEFT", startX, startY - 18)
            end
        end
        arrowIdx = arrowIdx + 1
        local arrow = AcquireArrowTex(scrollChild, arrowIdx)
        if arrow then
            arrow:SetTexture("Interface\\TalentFrame\\UI-TalentArrows")
            arrow:SetTexCoord(0.0, 0.5, 0.0, 0.5)
            StyleTex(arrow)
            arrow:SetWidth(32)
            arrow:SetHeight(32)
            arrow:ClearAllPoints()
            arrow:SetPoint("BOTTOM", scrollChild, "TOPLEFT", endX + 1, endY + 8)
        end

    elseif tal.prereqTier == tal.tier then
        local w = math.abs(endX - startX) - 36
        if w > 0 then
            branchIdx = branchIdx + 1
            local line = AcquireBranchTex(scrollChild, branchIdx)
            if line then
                line:SetTexture("Interface\\TalentFrame\\UI-TalentBranches")
                line:SetTexCoord(0.125, 0.5, 0.25, 0.5, 0.125, 0.0, 0.25, 0.0)
                StyleTex(line)
                line:SetWidth(w)
                line:SetHeight(32)
                line:ClearAllPoints()
                line:SetPoint("LEFT", scrollChild, "TOPLEFT", math.min(startX, endX) + 18, startY)
            end
        end
        arrowIdx = arrowIdx + 1
        local arrow = AcquireArrowTex(scrollChild, arrowIdx)
        if arrow then
            arrow:SetTexture("Interface\\TalentFrame\\UI-TalentArrows")
            arrow:ClearAllPoints()
            if endX > startX then
                arrow:SetTexCoord(0.5, 0.0, 0.0, 0.0, 0.5, 0.5, 0.0, 0.5)
                arrow:SetPoint("RIGHT", scrollChild, "TOPLEFT", endX - 8, endY - 1)
            else
                arrow:SetTexCoord(0.0, 0.5, 0.5, 0.5, 0.0, 0.0, 0.5, 0.0)
                arrow:SetPoint("LEFT", scrollChild, "TOPLEFT", endX + 8, endY - 1)
            end
            StyleTex(arrow)
            arrow:SetWidth(32)
            arrow:SetHeight(32)
        end

    else
        local w = math.abs(endX - startX) - 14
        if w > 0 then
            branchIdx = branchIdx + 1
            local hLine = AcquireBranchTex(scrollChild, branchIdx)
            if hLine then
                hLine:SetTexture("Interface\\TalentFrame\\UI-TalentBranches")
                hLine:SetTexCoord(0.125, 0.5, 0.25, 0.5, 0.125, 0.0, 0.25, 0.0)
                StyleTex(hLine)
                hLine:SetWidth(w)
                hLine:SetHeight(32)
                hLine:ClearAllPoints()
                if endX > startX then
                    hLine:SetPoint("LEFT", scrollChild, "TOPLEFT", startX + 18, startY)
                else
                    hLine:SetPoint("RIGHT", scrollChild, "TOPLEFT", startX - 18, startY)
                end
            end
        end

        local h = math.abs(endY - startY) - 14
        if h > 0 then
            branchIdx = branchIdx + 1
            local vLine = AcquireBranchTex(scrollChild, branchIdx)
            if vLine then
                vLine:SetTexture("Interface\\TalentFrame\\UI-TalentBranches")
                vLine:SetTexCoord(0.125, 0.25, 0.0, 0.5)
                StyleTex(vLine)
                vLine:SetWidth(32)
                vLine:SetHeight(h)
                vLine:ClearAllPoints()
                vLine:SetPoint("TOP", scrollChild, "TOPLEFT", endX, startY + 4)
            end
        end

        arrowIdx = arrowIdx + 1
        local arrow = AcquireArrowTex(scrollChild, arrowIdx)
        if arrow then
            arrow:SetTexture("Interface\\TalentFrame\\UI-TalentArrows")
            arrow:SetTexCoord(0.0, 0.5, 0.0, 0.5)
            StyleTex(arrow)
            arrow:SetWidth(32)
            arrow:SetHeight(32)
            arrow:ClearAllPoints()
            arrow:SetPoint("BOTTOM", scrollChild, "TOPLEFT", endX + 1, endY + 8)
        end
    end
    return branchIdx, arrowIdx
end

local lastInspectedName = nil

local function GetTalentTooltipLines(class, talentName, rank, maxRank)
    local clsTable = CharStats.TalentDesc and CharStats.TalentDesc[class]
    local entry = clsTable and clsTable[talentName]
    if not entry then return nil, nil end

    local tpl = entry[1]
    local function FormatRank(r)
        local val = entry[r + 1]
        if not val then return tpl end
        if type(val) == "table" then
            return string.format(tpl, unpack(val))
        end
        return string.format(tpl, tostring(val))
    end

    if rank == 0 then
        return FormatRank(1), nil
    elseif rank < maxRank then
        return FormatRank(rank), FormatRank(rank + 1)
    else
        return FormatRank(maxRank), nil
    end
end

local function AcquireTalentButton(parent, idx)
    parent = parent or (inspectTalentPanel and inspectTalentPanel.scrollChild)
    if not parent then return nil end
    if not talentButtons[idx] then
        local btn = CreateFrame("Button", "CharStatsInspectTalentBtn" .. idx, parent)
        btn:SetWidth(37)
        btn:SetHeight(37)

        local bg = btn:CreateTexture(nil, "BACKGROUND")
        bg:SetTexture("Interface\\Buttons\\UI-EmptySlot-White")
        bg:SetWidth(64)
        bg:SetHeight(64)
        bg:SetPoint("CENTER", btn, "CENTER", 0, 0)
        btn.slotBg = bg

        local icon = btn:CreateTexture(nil, "BORDER")
        icon:SetAllPoints(btn)
        btn.iconTex = icon

        local rankBorder = btn:CreateTexture(nil, "OVERLAY")
        rankBorder:SetTexture("Interface\\TalentFrame\\TalentFrame-RankBorder")
        rankBorder:SetWidth(32)
        rankBorder:SetHeight(32)
        rankBorder:SetPoint("CENTER", btn, "BOTTOMRIGHT", 0, 0)
        btn.rankBorder = rankBorder

        local rankText = btn:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        rankText:SetPoint("CENTER", rankBorder, "CENTER", 0, 0)
        btn.rankText = rankText

        btn:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square")
        btn:SetScript("OnEnter", function(self)
            local obj = self or this
            if obj.talentName then
                GameTooltip:SetOwner(obj, "ANCHOR_RIGHT")
                GameTooltip:SetText(obj.talentName, 1, 1, 1)
                local r = obj.talentRank or 0
                local mr = obj.talentMaxRank or 1
                GameTooltip:AddLine(string.format("Rank %d/%d", r, mr), 1, 1, 1)
                local curDesc, nextDesc = GetTalentTooltipLines(obj.talentClass, obj.talentName, r, mr)
                if curDesc then
                    GameTooltip:AddLine(curDesc, 1.0, 0.82, 0.0, 1)
                end
                if nextDesc then
                    GameTooltip:AddLine(" ")
                    GameTooltip:AddLine("Next rank:", 1, 1, 1)
                    GameTooltip:AddLine(nextDesc, 1.0, 0.82, 0.0, 1)
                end
                GameTooltip:Show()
            end
        end)
        btn:SetScript("OnLeave", function() GameTooltip:Hide() end)

        talentButtons[idx] = btn
    end
    talentButtons[idx]:Show()
    return talentButtons[idx]
end

function CharStats.UpdateInspectTalentsUI()
    if not inspectTalentPanel or not inspectTalentPanel:IsVisible() then return end

    local curTargetName = UnitName("target")
    if curTargetName and curTargetName ~= lastInspectedName then
        lastInspectedName = curTargetName
        selectedTalentTab = 1
        if CharStats.Data then
            CharStats.Data:RequestInspectData(curTargetName)
        end
    end

    for i = 1, table.getn(talentButtons) do talentButtons[i]:Hide() end
    for i = 1, table.getn(branchTextures) do branchTextures[i]:Hide() end
    for i = 1, table.getn(arrowTextures) do arrowTextures[i]:Hide() end

    if inspectTalentPanel.headerBg then inspectTalentPanel.headerBg:Hide() end
    if inspectTalentPanel.headerText then inspectTalentPanel.headerText:Hide() end

    local data = CharStats.InspectedTalents
    local _, class = UnitClass("target")
    class = class or (data and data.class) or (CharStats.InspectedStats and CharStats.InspectedStats.class) or "WARRIOR"
    if data and data.class and data.class ~= class then
        data = nil
    end
    local bgList = CLASS_TALENT_BG[class] or CLASS_TALENT_BG["WARRIOR"]
    local trees = CharStats.TalentTrees and CharStats.TalentTrees[class]
    SetTabBackground(bgList[selectedTalentTab] or bgList[1])

    local textWidths = {}
    local sumTextWidth = 0
    for t = 1, 3 do
        local treeTab = trees and trees[t]
        local tName = (treeTab and treeTab.name) or ("Tree " .. t)
        if subTabs[t] then
            local fs = getglobal("CharStatsInspectSubTab" .. t .. "Text")
            if fs then
                fs:SetWidth(0)
                fs:SetFont("Fonts\\FRIZQT__.TTF", 10)
            end
            if data and data.points then
                subTabs[t]:SetText(string.format("%s (%d)", tName, data.points[t] or 0))
            else
                subTabs[t]:SetText(tName)
            end
            local w = fs and fs:GetStringWidth() or 60
            textWidths[t] = w
            sumTextWidth = sumTextWidth + w
        end
    end

    if CharStats.IS_CLASSIC then
        local maxTextBudget = 216
        if sumTextWidth > maxTextBudget and sumTextWidth > 0 then
            local ratio = maxTextBudget / sumTextWidth
            local fontSize = math.max(7.5, math.floor(10 * ratio * 10) / 10)
            for t = 1, 3 do
                if subTabs[t] then
                    local fs = getglobal("CharStatsInspectSubTab" .. t .. "Text")
                    if fs then
                        fs:SetWidth(0)
                        fs:SetFont("Fonts\\FRIZQT__.TTF", fontSize)
                        textWidths[t] = fs:GetStringWidth()
                    end
                end
            end
        end

        for t = 1, 3 do
            if subTabs[t] then
                local tabName = "CharStatsInspectSubTab" .. t
                local tabW = math.floor((textWidths[t] or 50) + 22)
                local fs = getglobal(tabName .. "Text")
                if fs then fs:SetWidth(0) end
                PanelTemplates_TabResize(subTabs[t], 0, nil, tabW, tabW)
                subTabs[t]:SetWidth(tabW)
                local midW = math.max(10, tabW - 24)
                local m1 = getglobal(tabName .. "Middle")
                local m2 = getglobal(tabName .. "MiddleDisabled")
                if m1 then m1:SetWidth(midW) end
                if m2 then m2:SetWidth(midW) end
                if subTabs[t].Middle then subTabs[t].Middle:SetWidth(midW) end
                if subTabs[t].MiddleDisabled then subTabs[t].MiddleDisabled:SetWidth(midW) end
                if subTabs[t].HighlightTexture then subTabs[t].HighlightTexture:SetWidth(tabW) end
                if t == selectedTalentTab then
                    PanelTemplates_SelectTab(subTabs[t])
                else
                    PanelTemplates_DeselectTab(subTabs[t])
                end
                local labelFS = fs or subTabs[t]:GetFontString() or subTabs[t].Text
                if labelFS then
                    labelFS:ClearAllPoints()
                    labelFS:SetWidth(0)
                    labelFS:SetJustifyH("CENTER")
                    local anchor = m1 or m2 or subTabs[t]
                    labelFS:SetPoint("CENTER", anchor, "CENTER", 0, t == selectedTalentTab and -1 or -2)
                end
            end
        end
    else
        local maxTextBudget = 226
        if sumTextWidth > maxTextBudget and sumTextWidth > 0 then
            local ratio = maxTextBudget / sumTextWidth
            local fontSize = math.max(7.5, math.floor(10 * ratio * 10) / 10)
            for t = 1, 3 do
                if subTabs[t] then
                    local fs = getglobal("CharStatsInspectSubTab" .. t .. "Text")
                    if fs then
                        fs:SetWidth(0)
                        fs:SetFont("Fonts\\FRIZQT__.TTF", fontSize)
                        textWidths[t] = fs:GetStringWidth()
                    end
                end
            end
        end

        for t = 1, 3 do
            if subTabs[t] then
                local tabW = math.floor((textWidths[t] or 50) + 18)
                PanelTemplates_TabResize(0, subTabs[t], tabW)
                local fs = getglobal("CharStatsInspectSubTab" .. t .. "Text")
                if fs then fs:SetWidth(tabW - 10) end
                if t == selectedTalentTab then
                    PanelTemplates_SelectTab(subTabs[t])
                else
                    PanelTemplates_DeselectTab(subTabs[t])
                end
            end
        end
    end

    local curTree = trees and trees[selectedTalentTab]
    if not curTree then
        if inspectTalentPanel.footerText then
            inspectTalentPanel.footerText:SetText("Waiting for talent data (Target needs CharStats)")
            inspectTalentPanel.footerText:Show()
        end
        if inspectTalentPanel.scrollChild then inspectTalentPanel.scrollChild:SetHeight(1) end
        return
    end

    local hasData = (data and data.ranks and data.ranks[selectedTalentTab] and data.ranks[selectedTalentTab] ~= "")
    if hasData then
        if inspectTalentPanel.footerText then inspectTalentPanel.footerText:Hide() end
    else
        if inspectTalentPanel.footerText then
            inspectTalentPanel.footerText:SetText("Waiting for talent data (Target needs CharStats)")
            inspectTalentPanel.footerText:Show()
        end
    end

    local sc = inspectTalentPanel.scrollChild
    if not sc then return end
    sc:SetHeight(450)

    local rankStr = (hasData and data.ranks[selectedTalentTab]) or ""
    local branchIdx = 0
    local arrowIdx = 0
    for i = 1, table.getn(curTree.talents) do
        local tal = curTree.talents[i]
        local charRank = string.sub(rankStr, i, i)
        local rank = tonumber(charRank) or 0

        branchIdx, arrowIdx = DrawPrereqBranches(sc, tal, rank, branchIdx, arrowIdx)

        local btn = AcquireTalentButton(sc, i)
        if btn then
            btn.talentName = tal.name
            btn.talentRank = rank
            btn.talentMaxRank = tal.maxRank
            btn.talentClass = class
            btn:ClearAllPoints()
            local x = 34 + (tal.col - 1) * 62
            local y = -28 - (tal.tier - 1) * 58
            btn:SetPoint("TOPLEFT", sc, "TOPLEFT", x, y)

            btn.iconTex:SetTexture("Interface\\Icons\\" .. tal.icon)
            btn.rankText:SetText(rank)

            if rank == 0 then
                btn.iconTex:SetDesaturated(1)
                btn.iconTex:SetVertexColor(0.5, 0.5, 0.5)
                btn.rankBorder:Hide()
                btn.rankText:Hide()
            else
                btn.iconTex:SetDesaturated(nil)
                btn.iconTex:SetVertexColor(1, 1, 1)
                btn.rankBorder:Show()
                btn.rankText:Show()
                if rank == tal.maxRank then
                    btn.rankText:SetTextColor(1.0, 0.82, 0.0)
                else
                    btn.rankText:SetTextColor(0.1, 1.0, 0.1)
                end
            end
        end
    end
end

function CharStats.ResetInspectTalents()
    lastInspectedName = nil
    selectedTalentTab = 1
    CharStats.InspectedPlayer = nil
    CharStats.InspectedStats = nil
    CharStats.InspectedTalents = nil
end

function CharStats.InitInspectTalentsUI()
    if not InspectFrame or inspectTalentPanel then return end

    inspectTalentPanel = CreateFrame("Frame", "CharStatsInspectTalentPanel", InspectFrame)
    inspectTalentPanel:SetWidth(384)
    inspectTalentPanel:SetHeight(512)
    inspectTalentPanel:SetPoint("TOPLEFT", InspectFrame, "TOPLEFT", 0, 0)
    inspectTalentPanel:Hide()

    local fTL = inspectTalentPanel:CreateTexture(nil, "BORDER")
    fTL:SetTexture("Interface\\PaperDollInfoFrame\\UI-Character-General-TopLeft")
    fTL:SetWidth(256)
    fTL:SetHeight(256)
    fTL:SetPoint("TOPLEFT", inspectTalentPanel, "TOPLEFT", 0, 0)

    local fTR = inspectTalentPanel:CreateTexture(nil, "BORDER")
    fTR:SetTexture("Interface\\PaperDollInfoFrame\\UI-Character-General-TopRight")
    fTR:SetWidth(128)
    fTR:SetHeight(256)
    fTR:SetPoint("TOPRIGHT", inspectTalentPanel, "TOPRIGHT", 0, 0)

    local fBL = inspectTalentPanel:CreateTexture(nil, "BORDER")
    fBL:SetTexture("Interface\\PaperDollInfoFrame\\UI-Character-General-BottomLeft")
    fBL:SetWidth(256)
    fBL:SetHeight(256)
    fBL:SetPoint("BOTTOMLEFT", inspectTalentPanel, "BOTTOMLEFT", 0, 0)

    local fBR = inspectTalentPanel:CreateTexture(nil, "BORDER")
    fBR:SetTexture("Interface\\PaperDollInfoFrame\\UI-Character-General-BottomRight")
    fBR:SetWidth(128)
    fBR:SetHeight(256)
    fBR:SetPoint("BOTTOMRIGHT", inspectTalentPanel, "BOTTOMRIGHT", 0, 0)

    local bgTopLeft = inspectTalentPanel:CreateTexture(nil, "ARTWORK")
    bgTopLeft:SetWidth(256)
    bgTopLeft:SetHeight(256)
    bgTopLeft:SetPoint("TOPLEFT", inspectTalentPanel, "TOPLEFT", 22, -77)
    inspectTalentPanel.bgTopLeft = bgTopLeft

    local bgTopRight = inspectTalentPanel:CreateTexture(nil, "ARTWORK")
    bgTopRight:SetWidth(52)
    bgTopRight:SetHeight(256)
    bgTopRight:SetPoint("TOPLEFT", bgTopLeft, "TOPRIGHT", 0, 0)
    inspectTalentPanel.bgTopRight = bgTopRight

    local bgBottomLeft = inspectTalentPanel:CreateTexture(nil, "ARTWORK")
    bgBottomLeft:SetWidth(256)
    bgBottomLeft:SetHeight(128)
    bgBottomLeft:SetPoint("TOPLEFT", bgTopLeft, "BOTTOMLEFT", 0, 0)
    inspectTalentPanel.bgBottomLeft = bgBottomLeft

    local bgBottomRight = inspectTalentPanel:CreateTexture(nil, "ARTWORK")
    bgBottomRight:SetWidth(52)
    bgBottomRight:SetHeight(128)
    bgBottomRight:SetPoint("TOPLEFT", bgTopRight, "BOTTOMLEFT", 0, 0)
    inspectTalentPanel.bgBottomRight = bgBottomRight

    local sbTop = inspectTalentPanel:CreateTexture(nil, "ARTWORK")
    sbTop:SetTexture("Interface\\PaperDollInfoFrame\\UI-Character-ScrollBar")
    sbTop:SetTexCoord(0, 0.484375, 0, 1.0)
    sbTop:SetWidth(31)
    sbTop:SetHeight(256)
    sbTop:SetPoint("TOPLEFT", inspectTalentPanel, "TOPRIGHT", -74, -75)

    local sbBot = inspectTalentPanel:CreateTexture(nil, "ARTWORK")
    sbBot:SetTexture("Interface\\PaperDollInfoFrame\\UI-Character-ScrollBar")
    sbBot:SetTexCoord(0.515625, 1.0, 0.10546875, 0.4140625)
    sbBot:SetWidth(31)
    sbBot:SetHeight(79)
    sbBot:SetPoint("TOPLEFT", sbTop, "BOTTOMLEFT", 0, 0)

    local bottomBar = CreateFrame("Frame", nil, inspectTalentPanel, CharStats.IS_CLASSIC and "BackdropTemplate" or nil)
    bottomBar:SetWidth(324)
    bottomBar:SetHeight(25)
    bottomBar:SetPoint("BOTTOMLEFT", inspectTalentPanel, "BOTTOMLEFT", 19, 78)
    bottomBar:SetFrameLevel(inspectTalentPanel:GetFrameLevel() + 4)
    bottomBar:SetBackdrop({
        bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = true, tileSize = 16, edgeSize = 12,
        insets = { left = 3, right = 3, top = 3, bottom = 3 }
    })
    bottomBar:SetBackdropColor(0.05, 0.05, 0.05, 1.0)
    bottomBar:SetBackdropBorderColor(0.85, 0.72, 0.25, 1)

    for t = 1, 3 do
        local tab
        if CharStats.IS_CLASSIC then
            tab = CreateFrame("Button", "CharStatsInspectSubTab" .. t, inspectTalentPanel, "OptionsFrameTabButtonTemplate")
            tab:SetID(t)
            tab:SetText("Tree " .. t)
            if t == 1 then
                tab:SetPoint("TOPLEFT", inspectTalentPanel, "TOPLEFT", 72, -48)
            else
                tab:SetPoint("LEFT", subTabs[t - 1], "RIGHT", -2, 0)
            end
            PanelTemplates_TabResize(tab, 0)
        else
            tab = CreateFrame("Button", "CharStatsInspectSubTab" .. t, inspectTalentPanel, "TabButtonTemplate")
            tab:SetID(t)
            tab:SetText("Tree " .. t)
            if t == 1 then
                tab:SetPoint("TOPLEFT", inspectTalentPanel, "TOPLEFT", 76, -42)
            else
                tab:SetPoint("LEFT", subTabs[t - 1], "RIGHT", -6, 0)
            end
            PanelTemplates_TabResize(-10, tab)
        end
        local tabIdx = t
        tab:SetScript("OnClick", function()
            selectedTalentTab = tabIdx
            CharStats.UpdateInspectTalentsUI()
        end)
        subTabs[t] = tab
    end

    local footerText = bottomBar:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    footerText:SetFont("Fonts\\FRIZQT__.TTF", 10)
    footerText:SetPoint("CENTER", bottomBar, "CENTER", 0, 0)
    inspectTalentPanel.footerText = footerText

    local scrollFrame = CreateFrame("ScrollFrame", "CharStatsInspectTalentScroll", inspectTalentPanel, "UIPanelScrollFrameTemplate")
    scrollFrame:SetPoint("TOPLEFT", inspectTalentPanel, "TOPLEFT", 22, -78)
    scrollFrame:SetPoint("BOTTOMRIGHT", inspectTalentPanel, "BOTTOMRIGHT", -73, 108)
    inspectTalentPanel.scrollFrame = scrollFrame

    local scrollChild = CreateFrame("Frame", "CharStatsInspectTalentScrollChild", scrollFrame)
    scrollChild:SetWidth(280)
    scrollChild:SetHeight(1)
    scrollFrame:SetScrollChild(scrollChild)
    inspectTalentPanel.scrollChild = scrollChild

    local tab3 = CreateFrame("Button", "InspectFrameTab3", InspectFrame, "CharacterFrameTabButtonTemplate")
    tab3:SetID(3)
    tab3:SetText("Talents")
    tab3:SetPoint("LEFT", InspectFrameTab2, "RIGHT", -16, 0)
    PanelTemplates_SetNumTabs(InspectFrame, 3)
    if CharStats.IS_CLASSIC then
        PanelTemplates_TabResize(tab3, 0)
    else
        PanelTemplates_TabResize(0, tab3)
    end

    tab3:SetScript("OnClick", function()
        PanelTemplates_SetTab(InspectFrame, 3)
        if InspectPaperDollFrame then InspectPaperDollFrame:Hide() end
        if InspectHonorFrame then InspectHonorFrame:Hide() end
        if InspectPVPFrame then InspectPVPFrame:Hide() end
        inspectTalentPanel:Show()
        if UnitExists("target") and CharStats.Data then
            local tName = UnitName("target")
            if not CharStats.InspectedTalents or CharStats.InspectedPlayer ~= tName then
                CharStats.Data:RequestInspectData(tName)
            end
        end
        CharStats.UpdateInspectTalentsUI()
    end)

    local origTab1Click = InspectFrameTab1:GetScript("OnClick")
    InspectFrameTab1:SetScript("OnClick", function(self)
        inspectTalentPanel:Hide()
        if origTab1Click then
            if CharStats.IS_CLASSIC then
                origTab1Click(self)
            else
                origTab1Click()
            end
        end
    end)

    local origTab2Click = InspectFrameTab2:GetScript("OnClick")
    InspectFrameTab2:SetScript("OnClick", function(self)
        inspectTalentPanel:Hide()
        if origTab2Click then
            if CharStats.IS_CLASSIC then
                origTab2Click(self)
            else
                origTab2Click()
            end
        end
    end)

    if InspectFrameTab_OnClick then
        local origInspectTabOnClick = InspectFrameTab_OnClick
        InspectFrameTab_OnClick = function(self)
            local obj = self or this
            if obj and obj:GetID() ~= 3 then
                inspectTalentPanel:Hide()
            end
            if CharStats.IS_CLASSIC then
                origInspectTabOnClick(self)
            else
                origInspectTabOnClick()
            end
        end
    end

    if InspectFrame.HookScript then
        InspectFrame:HookScript("OnHide", function()
            if inspectTalentPanel then inspectTalentPanel:Hide() end
        end)
        InspectFrame:HookScript("OnShow", function()
            if inspectTalentPanel then inspectTalentPanel:Hide() end
            if InspectPaperDollFrame then InspectPaperDollFrame:Show() end
            PanelTemplates_SetTab(InspectFrame, 1)
        end)
    end

    local scrollBar = getglobal("CharStatsInspectTalentScrollScrollBar")
    if scrollBar then
        scrollBar:ClearAllPoints()
        scrollBar:SetPoint("TOPLEFT", sbTop, "TOPLEFT", 8, -20)
        scrollBar:SetPoint("BOTTOMLEFT", sbBot, "BOTTOMLEFT", 8, 18)
    end
end