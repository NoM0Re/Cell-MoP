local _, Cell = ...
local L = Cell.L
local F = Cell.funcs
local P = Cell.pixelPerfectFuncs
local A = Cell.animations

local marks, worldMarks
local CheckPermission, UpdatePixelPerfect
local pendingPixelUpdate, pendingTools, UpdateTools

local function ClearRaidTargets()
    for i = 1, 8 do
        SetRaidTarget("player", i)
    end
    SetRaidTarget("player", 0)
end

local marksFrame = CreateFrame("Frame", "CellRaidMarksFrame", Cell.frames.mainFrame, "SecureFrameTemplate")
Cell.frames.raidMarksFrame = marksFrame
marksFrame:SetSize(196, 40)
F.PixelUtil.SetPoint(marksFrame, "BOTTOMRIGHT", CellParent, "CENTER", -1, 1)
marksFrame:SetClampedToScreen(true)
marksFrame:SetMovable(true)
marksFrame:RegisterForDrag("LeftButton")
marksFrame:SetScript("OnDragStart", function()
    marksFrame:StartMoving()
    marksFrame:SetUserPlaced(false)
end)
marksFrame:SetScript("OnDragStop", function()
    marksFrame:StopMovingOrSizing()
    P.SavePosition(marksFrame, CellDB["tools"]["marks"][4])
end)

-------------------------------------------------
-- mover
-------------------------------------------------
marksFrame.moverText = marksFrame:CreateFontString(nil, "OVERLAY", "CELL_FONT_WIDGET")
marksFrame.moverText:SetPoint("TOP", 0, -3)
marksFrame.moverText:SetText(L["Mover"])
marksFrame.moverText:Hide()

local function ShowMover(show)
    if InCombatLockdown() then
        pendingTools = true
        marksFrame:RegisterEvent("PLAYER_REGEN_ENABLED")
        return
    end
    if show then
        if not CellDB["tools"]["marks"][1] then return end
        marksFrame:EnableMouse(true)
        marksFrame.moverText:Show()
        Cell.StylizeFrame(marksFrame, {0, 1, 0, 0.4}, {0, 0, 0, 0})
        marksFrame:SetAlpha(1)
    else
        marksFrame:EnableMouse(false)
        marksFrame.moverText:Hide()
        Cell.StylizeFrame(marksFrame, {0, 0, 0, 0}, {0, 0, 0, 0})
        marksFrame:SetAlpha(CellDB["tools"]["fadeOut"] and 0 or 1)
    end
    CheckPermission()
end
Cell.RegisterCallback("ShowMover", "RaidMarks_ShowMover", ShowMover)

-------------------------------------------------
-- colors
-------------------------------------------------
local markColors = {
    {1, 1, 0}, -- star
    {1, 0.5, 0}, -- circle
    {0.5, 0, 1}, -- diamond
    {0, 1, 0.2}, -- triangle
    {0.5, 0.5, 0.5}, -- moon
    {0, 0.5, 1}, -- square
    {1, 0, 0}, -- cross
    {1, 1, 1}, -- skull
    {1, 0.19, 0.19}, -- clear
}

-------------------------------------------------
-- marks
-------------------------------------------------
marks = Cell.CreateFrame("CellRaidMarksFrame_Marks", marksFrame, 196, 20, true)
marks:SetPoint("BOTTOMLEFT")
marks:Hide()

local function ResetMarkLock(button)
    if button.ticker then
        button.ticker:Cancel()
        button.ticker = nil
    end
    button.locked = nil
    button:SetBackdropBorderColor(0, 0, 0, 1)
end

local markButtons = {}
for i = 1, 9 do
    markButtons[i] = Cell.CreateButton(marks, "", "accent-hover", {20, 20})
    markButtons[i].texture = markButtons[i]:CreateTexture(nil, "ARTWORK")
    P.Point(markButtons[i].texture, "TOPLEFT", markButtons[i], "TOPLEFT", 2, -2)
    P.Point(markButtons[i].texture, "BOTTOMRIGHT", markButtons[i], "BOTTOMRIGHT", -2, 2)

    if i == 9 then
        -- clear all marks
        markButtons[i].texture:SetTexture("Interface\\Buttons\\UI-GroupLoot-Pass-Up")
        markButtons[i]:SetScript("OnClick", function()
            ClearRaidTargets()
            -- markButtons[i]:SetEnabled(false)
            -- markButtons[i].texture:SetDesaturated(true)
            -- for j = 1, 8 do
            --     SetRaidTarget("player", j)
            -- end
            -- F.C_Timer.After(0.5, function()
            --     SetRaidTarget("player", 0)
            --     markButtons[i]:SetEnabled(true)
            --     markButtons[i].texture:SetDesaturated(false)
            -- end)
        end)
    else
        markButtons[i].texture:SetTexture("Interface\\TargetingFrame\\UI-RaidTargetingIcons")
        SetRaidTargetIconTexture(markButtons[i].texture, i)
        markButtons[i]:RegisterForClicks("LeftButtonDown", "RightButtonDown")
        markButtons[i]:SetScript("OnClick", function(self, button)
            if button == "LeftButton" then
                -- set raid target icon
                if GetRaidTargetIndex("target") == i then
                    SetRaidTarget("target", 0)
                else
                    SetRaidTarget("target", i)
                end
            elseif button == "RightButton" then
                local locked = self.locked
                if locked then
                    F.NotifyMarkUnlock(i, locked.name, locked.class)
                    if UnitGUID(locked.unit) == locked.guid and GetRaidTargetIndex(locked.unit) == i then
                        SetRaidTarget(locked.unit, 0)
                    end
                    ResetMarkLock(self)
                    return
                end

                -- lock raid target icon
                local unit, name, class = F.GetTargetUnitInfo()
                local guid = unit and UnitGUID(unit)
                if name and guid then
                    F.NotifyMarkLock(i, name, class)
                    SetRaidTarget(unit, i)
                    self:SetBackdropBorderColor(markColors[i][1], markColors[i][2], markColors[i][3], 1)
                    self.locked = {unit = unit, guid = guid, name = name, class = class}
                    self.ticker = F.C_Timer.NewTicker(1.5, function()
                        if UnitGUID(unit) ~= guid then
                            ResetMarkLock(self)
                        elseif GetRaidTargetIndex(unit) ~= i then
                            SetRaidTarget(unit, i)
                        end
                    end)
                end
            end
        end)
    end

    markButtons[i].bg:SetTexture(0.1, 0.1, 0.1, 0.7)
    markButtons[i]:SetBackdropColor(0, 0, 0, 0)
    markButtons[i].color = {0, 0, 0, 0}
    markButtons[i].hoverColor = {markColors[i][1], markColors[i][2], markColors[i][3], 0.35}

    -- if i == 1 then
    --     P.Point(markButtons[i], "TOPLEFT")
    -- else
    --     P.Point(markButtons[i], "LEFT", markButtons[i-1], "RIGHT", 2, 0)
    -- end
end

marks:SetScript("OnHide", function()
    for i = 1, 8 do
        ResetMarkLock(markButtons[i])
    end
end)

-------------------------------------------------
-- world marks
-------------------------------------------------
worldMarks = Cell.CreateFrame("CellRaidMarksFrame_WorldMarks", marksFrame, 130, 20, true)
worldMarks:Hide()

-- 18414 has five markers. Keep the same color order as the target buttons.
local worldMarkIndices = {5, 3, 2, 1, 4}
local worldMarkColors = {1, 3, 4, 6, 7, 9}
local worldMarkButtons = {}
for i, colorIndex in ipairs(worldMarkColors) do
    local b = Cell.CreateButton(worldMarks, "", "accent-hover", {20, 20}, false, false, nil, nil, "SecureActionButtonTemplate")
    worldMarkButtons[i] = b
    b:RegisterForClicks("LeftButtonUp")
    b:SetAttribute("type", "worldmarker")
    b.texture = b:CreateTexture(nil, "ARTWORK")
    local color = markColors[colorIndex]
    if worldMarkIndices[i] then
        P.Point(b.texture, "TOPLEFT", b, "TOPLEFT", 1, -1)
        P.Point(b.texture, "BOTTOMRIGHT", b, "BOTTOMRIGHT", -1, 1)
        b.texture:SetTexture(color[1], color[2], color[3], 0.4)
        b:SetAttribute("marker", worldMarkIndices[i])
    else
        P.Point(b.texture, "TOPLEFT", b, "TOPLEFT", 2, -2)
        P.Point(b.texture, "BOTTOMRIGHT", b, "BOTTOMRIGHT", -2, 2)
        b.texture:SetTexture("Interface\\Buttons\\UI-GroupLoot-Pass-Up")
        b:SetAttribute("action", "clear")
    end
    b.bg:SetTexture(0.1, 0.1, 0.1, 0.7)
    b:SetBackdropColor(0, 0, 0, 0)
    b.color = {0, 0, 0, 0}
    b.hoverColor = {color[1], color[2], color[3], 0.35}
end

local function UpdateWorldMarks()
    for i, marker in ipairs(worldMarkIndices) do
        if IsRaidMarkerActive(marker) then
            local color = markColors[worldMarkColors[i]]
            worldMarkButtons[i]:SetBackdropBorderColor(color[1], color[2], color[3], 1)
        else
            worldMarkButtons[i]:SetBackdropBorderColor(0, 0, 0, 1)
        end
    end
end

local worldMarksTimer
worldMarks:SetScript("OnShow", function()
    UpdateWorldMarks()
    worldMarksTimer = F.C_Timer.NewTicker(0.5, UpdateWorldMarks)
end)
worldMarks:SetScript("OnHide", function()
    if worldMarksTimer then
        worldMarksTimer:Cancel()
        worldMarksTimer = nil
    end
end)

-------------------------------------------------
-- fade out
-------------------------------------------------
local buttons = {}
for _, b in pairs(markButtons) do
    tinsert(buttons, b)
end
for _, b in ipairs(worldMarkButtons) do
    tinsert(buttons, b)
end
A.ApplyFadeInOutToParent(marksFrame, function()
    return CellDB["tools"]["fadeOut"] and not marksFrame.moverText:IsShown()
end, unpack(buttons))

-------------------------------------------------
-- functions
-------------------------------------------------
local function ArrangeButtons(frame, list, horizontal)
    local size = P.Scale(20)
    local length = size * #list + P.Scale(2) * (#list - 1)
    frame:SetSize(horizontal and length or size, horizontal and size or length)
    P.ClearPoints(frame)
    P.Point(frame, "BOTTOMLEFT")
    for i, b in ipairs(list) do
        P.ClearPoints(b)
        if i == 1 then
            P.Point(b, "TOPLEFT")
        elseif horizontal then
            P.Point(b, "TOPLEFT", list[i-1], "TOPRIGHT", 2, 0)
        else
            P.Point(b, "TOPLEFT", list[i-1], "BOTTOMLEFT", 0, -2)
        end
    end
    return length
end

local function Rearrange(marksConfig)
    local horizontal = strfind(marksConfig, "_h$")
    local targetLength = ArrangeButtons(marks, markButtons, horizontal)
    local worldLength = ArrangeButtons(worldMarks, worldMarkButtons, horizontal)
    local length = strfind(marksConfig, "^world") and worldLength or targetLength
    local thickness = P.Scale(20)
    if strfind(marksConfig, "^both") then
        thickness = thickness * 2 + P.Scale(2)
        P.ClearPoints(marks)
        if horizontal then
            P.Point(marks, "BOTTOMLEFT", worldMarks, "TOPLEFT", 0, 2)
        else
            P.Point(marks, "BOTTOMLEFT", worldMarks, "BOTTOMRIGHT", 2, 0)
        end
    end
    marksFrame:SetSize(horizontal and length or thickness, (horizontal and thickness or length) + P.Scale(20))
end

CheckPermission = function()
    if InCombatLockdown() then
        marksFrame:RegisterEvent("PLAYER_REGEN_ENABLED")
        return
    end
    marksFrame:UnregisterEvent("PLAYER_REGEN_ENABLED")
    local config = CellDB["tools"]["marks"]
    local show = config[1] and (marksFrame.moverText:IsShown() or Cell.vars.hasPartyMarkPermission)
    local solo = config[1] and Cell.vars.groupType == "solo" and config[2]
    marks:SetShown((show or solo) and not strfind(config[3], "^world"))
    worldMarks:SetShown(show and not strfind(config[3], "^target"))
    if config[1] then Rearrange(config[3]) end
end

marksFrame:SetScript("OnEvent", function()
    if pendingTools then
        UpdateTools()
    else
        CheckPermission()
    end
    if pendingPixelUpdate then UpdatePixelPerfect() end
end)

Cell.RegisterCallback("PermissionChanged", "RaidMarks_PermissionChanged", CheckPermission)
Cell.RegisterCallback("GroupTypeChanged", "RaidMarks_GroupTypeChanged", function()
    -- Solo and regular raid members can have the same mark permissions.
    local config = CellDB["tools"]["marks"]
    if config[1] and config[2] and not Cell.vars.hasPartyMarkPermission and not F.HasPermission(true) then
        CheckPermission()
    end
end)

UpdateTools = function(which)
    if InCombatLockdown() then
        pendingTools = true
        marksFrame:RegisterEvent("PLAYER_REGEN_ENABLED")
        return
    end
    pendingTools = nil
    F.Debug("|cffBBFFFFUpdateTools:|r", which)
    if not which or which == "marks" then
        ShowMover(Cell.vars.showMover and CellDB["tools"]["marks"][1])
    end

    if not which or which == "fadeOut" then
        if CellDB["tools"]["fadeOut"] and not marksFrame.moverText:IsShown() then
            marksFrame:SetAlpha(0)
        else
            marksFrame:SetAlpha(1)
        end
    end

    if not which then -- position
        P.LoadPosition(marksFrame, CellDB["tools"]["marks"][4])
    end
end
Cell.RegisterCallback("UpdateTools", "RaidMarks_UpdateTools", UpdateTools)

UpdatePixelPerfect = function()
    if InCombatLockdown() then
        pendingPixelUpdate = true
        marksFrame:RegisterEvent("PLAYER_REGEN_ENABLED")
        return
    end
    pendingPixelUpdate = nil
    CheckPermission()
    for _, b in ipairs(worldMarkButtons) do
        b:UpdatePixelPerfect()
        P.Repoint(b.texture)
    end

    for i = 1, 9 do
        markButtons[i]:UpdatePixelPerfect()
        P.Repoint(markButtons[i].texture)
    end
end
Cell.RegisterCallback("UpdatePixelPerfect", "Marks_UpdatePixelPerfect", UpdatePixelPerfect)
