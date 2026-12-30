local _, Cell = ...
local L = Cell.L
local F = Cell.funcs
local I = Cell.iFuncs
local P = Cell.pixelPerfectFuncs

local Serializer = LibStub:GetLibrary("LibSerialize")
local LibDeflate = LibStub:GetLibrary("LibDeflate")

local toLayout, toLayoutName
local imported
local isImport

local relatedIndicators = {
    aoeHealings = "aoeHealing",
    defensives = "defensiveCooldowns",
    externals = "externalCooldowns",
    debuffBlacklist = "debuffs",
    bigDebuffs = "debuffs",
    dispelBlacklist = "dispels",
    targetedSpellsList = "targetedSpells",
    targetedSpellsGlow = "targetedSpells",
    actions = "actions",
}
local glowTypes = {None = true, Normal = true, Pixel = true, Shine = true, Proc = true}

local function IsColor(color)
    return type(color) == "table" and type(color[1]) == "number" and type(color[2]) == "number" and type(color[3]) == "number"
        and (color[4] == nil or type(color[4]) == "number")
end

local function PrepareSpells(spells, kind)
    if type(spells) ~= "table" or F.Getn(spells) ~= #spells then return false end
    for i = 1, #spells do
        local spell = spells[i]
        if kind == "actions" or kind == "bars" or kind == "blocks" or kind == "border" then
            if type(spell) ~= "table" or type(spell[1]) ~= "number" then return false end
            if kind == "actions" then
                local action = spell[2]
                if type(action) ~= "table" or type(action[1]) ~= "string" or not IsColor(action[2]) then return false end
                if not action[1]:match("^[ABDEFG]$") and not action[1]:match("^C[123]$") then return false end
            elseif not IsColor(spell[2]) then
                return false
            end
        elseif type(spell) ~= "number" then
            return false
        end
    end
    F.FilterInvalidSpells(spells, kind == "icons")
    return true
end

local function DecodeIndicators(data)
    data = LibDeflate:DecodeForPrint(data)
    data = LibDeflate:DecompressDeflate(data)
    local success, decoded = Serializer:Deserialize(data)
    if not success or type(decoded) ~= "table" or type(decoded.indicators) ~= "table" or type(decoded.related) ~= "table" then return end

    -- Selected indicator indices can be sparse. Validate the entire selection before merging.
    local builtIn, custom, included = 0, 0, {}
    for index, t in pairs(decoded.indicators) do
        if type(index) ~= "number" or index < 1 or index % 1 ~= 0 then return end
        if type(t) ~= "table" or type(t.name) ~= "string" or type(t.indicatorName) ~= "string" then return end
        if type(t.enabled) ~= "boolean" then return end
        if t.size ~= nil and type(t.size) ~= "table" then return end
        if t.position ~= nil and type(t.position) ~= "table" then return end
        if t.font ~= nil and type(t.font) ~= "table" then return end
        if t.num ~= nil and (type(t.num) ~= "number" or t.num < 1 or t.num > 10 or t.num % 1 ~= 0) then return end
        if t.type == "built-in" then
            if included[t.indicatorName] then return end
            included[t.indicatorName] = true
            builtIn = builtIn + 1
            if t.indicatorName == "powerText" then F.EnsurePowerTextFilters(t) end
        else
            if not I.IsCustomIndicatorType(t.type) or (t.auraType ~= "buff" and t.auraType ~= "debuff") then return end
            if not PrepareSpells(t.auras, t.type) then return end
            custom = custom + 1
        end
    end
    if included.allCooldowns then
        included.defensiveCooldowns, included.externalCooldowns = true, true
    end

    for key, value in pairs(decoded.related) do
        if not included[relatedIndicators[key]] or type(value) ~= "table" then return end
        if key == "aoeHealings" or key == "defensives" or key == "externals" then
            if type(value.disabled) ~= "table" or not PrepareSpells(value.custom) then return end
            for id, disabled in pairs(value.disabled) do
                if type(id) ~= "number" or type(disabled) ~= "boolean" then return end
            end
        elseif key == "targetedSpellsGlow" then
            if not glowTypes[value[1]] or not IsColor(value[2]) then return end
            for i = 3, #value do
                if type(value[i]) ~= "number" then return end
            end
        elseif not PrepareSpells(value, key) then
            return
        end
    end
    return decoded, builtIn, custom
end

-------------------------------------------------
-- import frame
-------------------------------------------------
local importFrame, title, textArea

local function CreateIndicatorsImportFrame()
    if not Cell.frames.indicatorsTab.mask then
        Cell.CreateMask(Cell.frames.indicatorsTab, nil, {1, -1, -1, 1})
        Cell.frames.indicatorsTab.mask:Hide()
    end

    importFrame = Cell.CreateFrame("CellOptionsFrame_IndicatorsImport", Cell.frames.indicatorsTab, 430, 297)
    importFrame:SetFrameLevel(Cell.frames.indicatorsTab:GetFrameLevel() + 50)
    Cell.StylizeFrame(importFrame, nil, Cell.GetAccentColorTable())
    importFrame:SetPoint("BOTTOMLEFT", P.Scale(1), 24)

    -- title
    title = importFrame:CreateFontString(nil, "OVERLAY", "CELL_FONT_CLASS")
    title:SetPoint("TOPLEFT", 5, -5)

    -- list
    local listFrame = CreateFrame("Frame", nil, importFrame)
    Cell.StylizeFrame(listFrame, {0, 0, 0, 0}, Cell.GetAccentColorTable())
    listFrame:SetPoint("TOPLEFT", 5, -20)
    listFrame:SetPoint("BOTTOMRIGHT", importFrame, "BOTTOMLEFT", 139, 29)
    Cell.CreateScrollFrame(listFrame)
    listFrame.scrollFrame:SetScrollStep(19)

    -- buttons
    local importBtn = Cell.CreateButton(importFrame, L["Import"], "green", {67, 20})
    importBtn:SetPoint("BOTTOMLEFT", 5, 5)
    importBtn:SetEnabled(false)
    importBtn:SetScript("OnClick", function()
        -- lower frame level
        importFrame:SetFrameLevel(Cell.frames.indicatorsTab:GetFrameLevel() + 20)

        local text = L["Import"].." > "..Cell.GetAccentColorString()..toLayoutName.."|r\n"
            ..L["This may overwrite built-in indicators"].."\n"
            ..L["|cff1Aff1AYes|r - Overwrite"].."\n|cffff1A1A"..L["No"].."|r - "..L["Cancel"]

        local popup = Cell.CreateConfirmPopup(Cell.frames.indicatorsTab, 250, text, function(self)
            local toLayoutTable = CellDB["layouts"][toLayout]
            if not toLayoutTable or not imported then return end

            -- indicators
            for i, t in pairs(imported.indicators) do
                if t["type"] == "built-in" then
                    -- filter invalid
                    if Cell.defaults.indicatorIndices[t.indicatorName] then
                        -- NOTE: overwrite built-in
                        toLayoutTable.indicators[Cell.defaults.indicatorIndices[t.indicatorName]] = t
                    end
                else
                    -- NOTE: add customs
                    t["indicatorName"] = F.GetNextCustomIndicatorName(toLayoutTable["indicators"])
                    tinsert(toLayoutTable["indicators"], t)
                end
            end

            -- texplore(toLayoutTable)

            -- related
            for k, v in pairs(imported.related) do
                CellDB[k] = v

                if k == "debuffBlacklist" then
                    Cell.vars.debuffBlacklist = F.ConvertTable(CellDB[k])
                elseif k == "dispelBlacklist" then
                    Cell.vars.dispelBlacklist = F.ConvertTable(CellDB[k])
                elseif k == "bigDebuffs" then
                    Cell.vars.bigDebuffs = F.ConvertTable(CellDB[k])
                elseif k == "aoeHealings" then
                    I.UpdateAoEHealings(CellDB[k])
                elseif k == "defensives" then
                    I.UpdateDefensives(CellDB[k])
                elseif k == "externals" then
                    I.UpdateExternals(CellDB[k])
                elseif k == "targetedSpellsList" then
                    Cell.vars.targetedSpellsList = F.ConvertTable(CellDB[k])
                elseif k == "targetedSpellsGlow" then
                    Cell.vars.targetedSpellsGlow = CellDB[k]
                elseif k == "actions" then
                    Cell.vars.actions = I.ConvertActions(CellDB[k])
                end
            end

            if imported.related["targetedSpellsList"] then
                I.UpdateTargetedSpellsList()
            elseif imported.related["targetedSpellsGlow"] then
                I.RefreshTargetedSpells()
            end

            -- fire events
            Cell.Fire("UpdateIndicators", F.GetNotifiedLayoutName(toLayout))
            Cell.Fire("IndicatorsChanged", toLayout)

            importFrame:Hide()
        end, function(self)
            importFrame:Hide()
        end, true)
        popup:SetPoint("TOPLEFT", importFrame, 75, -40)

        textArea.eb:ClearFocus()
    end)

    local closeBtn = Cell.CreateButton(importFrame, L["Close"], "red", {67, 20})
    closeBtn:SetPoint("BOTTOMLEFT", importBtn, "BOTTOMRIGHT", P.Scale(-1), 0)
    closeBtn:SetScript("OnClick", function()
        importFrame:Hide()
    end)

    -- content
    local function Failed(reason)
        title:SetText(L["Import"].." > "..toLayoutName..": |cffff2222"..reason)
        importBtn:SetEnabled(false)
        listFrame.scrollFrame:Reset()
    end

    textArea = Cell.CreateScrollEditBox(importFrame, function(eb, userChanged)
        if userChanged then
            imported = nil
            listFrame.scrollFrame:Reset()
            local text = eb:GetText()
            -- check
            local version, count, data = string.match(text, "^!CELL:(%d+):INDICATOR:(%d+)!(.+)$")
            version = tonumber(version)
            count = tonumber(count)

            if version and count and data then
                if version >= Cell.MIN_INDICATORS_VERSION then
                    local success, builtIn, custom
                    success, data, builtIn, custom = pcall(DecodeIndicators, data)

                    if success and data then
                        if count > 0 and builtIn + custom == count then
                            title:SetText(L["Import"].." > "..toLayoutName..": |cff90EE90"..builtIn.." "..L["built-in(s)"].."|r, |cffFFB5C5"..custom.." "..L["custom(s)"].."|r")
                            importBtn:SetEnabled(true)
                            imported = data

                            -- create buttons, update list
                            local last
                            for i, t in pairs(data["indicators"]) do
                                local b
                                if t["type"] == "built-in" then
                                    local color = Cell.defaults.indicatorIndices[t.indicatorName] and "" or "|cff777777"
                                    b = Cell.CreateButton(listFrame.scrollFrame.content, color..L[t["name"]], "transparent-accent", {20, 20})
                                else
                                    b = Cell.CreateButton(listFrame.scrollFrame.content, t["name"], "transparent-accent", {20, 20})
                                    b.typeIcon = b:CreateTexture(nil, "ARTWORK")
                                    b.typeIcon:SetPoint("RIGHT", -2, 0)
                                    b.typeIcon:SetSize(16, 16)
                                    b.typeIcon:SetTexture("Interface\\AddOns\\Cell\\Media\\Indicators\\indicator-"..t["type"])
                                    b.typeIcon:SetAlpha(0.5)

                                    b:GetFontString():ClearAllPoints()
                                    b:GetFontString():SetPoint("LEFT", 5, 0)
                                    b:GetFontString():SetPoint("RIGHT", b.typeIcon, "LEFT", -2, 0)
                                end

                                b:HookScript("OnEnter", function()
                                    if b:GetFontString():IsTruncated() then
                                        CellTooltip:SetOwner(b, "ANCHOR_NONE")
                                        CellTooltip:SetPoint("RIGHT", b, "LEFT", -1, 0)
                                        CellTooltip:AddLine(b:GetText())
                                        CellTooltip:Show()
                                    end
                                end)

                                b:HookScript("OnLeave", function()
                                    CellTooltip:Hide()
                                end)

                                b:SetPoint("RIGHT")
                                if last then
                                    b:SetPoint("TOPLEFT", last, "BOTTOMLEFT", 0, 1)
                                else
                                    b:SetPoint("TOPLEFT")
                                end
                                last = b
                            end
                            listFrame.scrollFrame:SetContentHeight(20, count, -1)
                        else
                            Failed(L["Error"])
                        end
                    else
                        Failed(L["Error"])
                    end
                else -- incompatible version
                    Failed(L["Incompatible Version"])
                end
            else
                Failed(L["Error"])
            end
        end
    end)
    Cell.StylizeFrame(textArea.scrollFrame, {0, 0, 0, 0}, Cell.GetAccentColorTable())
    textArea:SetPoint("TOPLEFT", listFrame, "TOPRIGHT", 5, 0)
    textArea:SetPoint("BOTTOMRIGHT", -5, 5)

    -- highlight text
    textArea.eb:SetScript("OnEditFocusGained", function() textArea.eb:HighlightText() end)
    textArea.eb:SetScript("OnMouseUp", function()
        if not isImport then
            textArea.eb:HighlightText()
        end
    end)

    -- scripts
    importFrame:SetScript("OnHide", function()
        imported = nil
        importFrame:Hide()
        Cell.frames.indicatorsTab.mask:Hide()
        textArea:SetText("")
        listFrame.scrollFrame:Reset()
        importBtn:SetEnabled(false)
    end)

    importFrame:SetScript("OnShow", function()
        -- raise frame level
        importFrame:SetFrameLevel(Cell.frames.indicatorsTab:GetFrameLevel() + 50)
        Cell.frames.indicatorsTab.mask:Show()
    end)
end

-------------------------------------------------
-- functions
-------------------------------------------------
local init
function F.ShowIndicatorsImportFrame(layout)
    if not init then
        init = true
        CreateIndicatorsImportFrame()
    end

    importFrame:Show()
    toLayout = layout
    toLayoutName = toLayout == "default" and _G.DEFAULT or toLayout
    title:SetText(L["Import"].." > "..toLayoutName)
end
