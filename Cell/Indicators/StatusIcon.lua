local _, Cell = ...
---@type CellFuncs
local F = Cell.funcs
---@class CellIndicatorFuncs
local I = Cell.iFuncs
---@type PixelPerfectFuncs
local P = Cell.pixelPerfectFuncs

local ResurrectionTexture = "Interface\\RaidFrame\\Raid-Icon-Rez"
local UnitExists = UnitExists
local statusIconEnabled

local function UpdateStatusIcons()
    F.IterateAllUnitButtons(function(button)
        local unit = button.states.unit
        if unit then
            I.UpdateStatusIcon(button)
        end
    end)
end

local eventFrame = CreateFrame("Frame")
eventFrame:SetScript("OnEvent", UpdateStatusIcons)

local function DiedWithSoulstone(b)
    b.states.hasSoulstone = true
    I.UpdateStatusIcon(b)
end

local rez = {}
local soulstones = {}
local SOULSTONE = F.GetSpellInfo(20707)

local function SetResurrection(guid, button)
    if not guid then return end

    local start, duration = GetTime(), 60
    if guid == Cell.vars.playerGUID then
        duration = duration + GetCorpseRecoveryDelay()
    end
    local entry = {start, duration}
    rez[guid] = entry

    F.C_Timer.After(duration, function()
        if rez[guid] == entry then
            rez[guid] = nil
        end
    end)

    if button then
        I.UpdateStatusIcon_Resurrection(button, start, duration)
    else
        F.HandleUnitButton("guid", guid, I.UpdateStatusIcon_Resurrection, start, duration)
    end
end

local cleuFrame = CreateFrame("Frame")
cleuFrame:SetScript("OnEvent", function(self, event, ...)
    local timestamp, subEvent, hideCaster, sourceGUID, sourceName, sourceFlags, sourceRaidFlags, destGUID, destName, destFlags, destRaidFlags, spellId, spellName = ...

    if subEvent == "SPELL_AURA_REMOVED" then
        if spellName == SOULSTONE then
            -- print("soulstone removed", timestamp, destName)
            soulstones[destGUID] = timestamp
            F.C_Timer.After(0.1, function()
                soulstones[destGUID] = nil
            end)
        end
    elseif subEvent == "UNIT_DIED" then
        -- print("died", timestamp, destName)
        if soulstones[destGUID] then
            F.HandleUnitButton("guid", destGUID, DiedWithSoulstone)
        end
        soulstones[destGUID] = nil
    elseif subEvent == "SPELL_RESURRECT" then
        SetResurrection(destGUID)
    end
end)

-------------------------------------------------
-- create
-------------------------------------------------
function I.CreateStatusIcon(parent)
    local statusIcon = CreateFrame("Frame", parent:GetName().."StatusIcon", parent.widgets.indicatorFrame)
    parent.indicators.statusIcon = statusIcon
    statusIcon:Hide()

    statusIcon.tex = statusIcon:CreateTexture(nil, "OVERLAY")
    statusIcon.tex:SetAllPoints(statusIcon)

    function statusIcon:SetTexture(tex)
        statusIcon.tex:SetTexture(tex)
    end

    function statusIcon:SetTexCoord(...)
        statusIcon.tex:SetTexCoord(...)
    end

    function statusIcon:SetVertexColor(...)
        statusIcon.tex:SetVertexColor(...)
    end

    -- resurrection icon ----------------------------------
    local resurrectionIcon = CreateFrame("Frame", parent:GetName().."ResurrectionIcon", parent.widgets.indicatorFrame)
    parent.indicators.resurrectionIcon = resurrectionIcon
    resurrectionIcon:SetAllPoints(statusIcon)
    resurrectionIcon:Hide()

    resurrectionIcon.tex = resurrectionIcon:CreateTexture(nil, "ARTWORK")
    F.FixTextureDesaturation(resurrectionIcon.tex)
    resurrectionIcon.tex:SetAllPoints(resurrectionIcon)
    resurrectionIcon.tex:SetDesaturated(true)
    resurrectionIcon.tex:SetVertexColor(0.4, 0.4, 0.4, 0.5)
    resurrectionIcon.tex:SetTexture(ResurrectionTexture)

    local fillIcon = resurrectionIcon:CreateTexture(nil, "ARTWORK", nil, 1)
    fillIcon:SetTexture(ResurrectionTexture)

    local timerFrame = CreateFrame("Frame", nil, resurrectionIcon)
    timerFrame:SetAllPoints(resurrectionIcon)
    timerFrame.elapsedTime = 0
    timerFrame:SetScript("OnUpdate", function(self, elapsed)
        if not timerFrame.startTime or not timerFrame.duration then
            timerFrame.startTime = nil
            timerFrame.duration = nil
            resurrectionIcon:Hide()
            return
        end

        if timerFrame.elapsedTime >= 0.25 then
            local value = GetTime() - timerFrame.startTime
            if value >= timerFrame.duration then
                timerFrame.startTime = nil
                timerFrame.duration = nil
                resurrectionIcon:Hide()
                return
            end
            local progress = max(0, min(1, (timerFrame.duration - value) / timerFrame.duration))
            F.SetVerticalTextureFill(fillIcon, resurrectionIcon, progress, false)
            timerFrame.elapsedTime = 0
        end
        timerFrame.elapsedTime = timerFrame.elapsedTime + elapsed
    end)

    function resurrectionIcon:SetTimer(start, duration)
        resurrectionIcon:Hide() -- pause OnUpdate
        timerFrame.startTime = start
        timerFrame.duration = duration + 13
        timerFrame.elapsedTime = 0.25
        local value = max(0, GetTime() - start)
        local progress = max(0, min(1, (timerFrame.duration - value) / timerFrame.duration))
        F.SetVerticalTextureFill(fillIcon, resurrectionIcon, progress, false)
        resurrectionIcon:Show()
    end

    resurrectionIcon:SetScript("OnHide", function()
        fillIcon:Hide()
        if resurrectionIcon.timer then
            resurrectionIcon.timer:Cancel()
            resurrectionIcon.timer = nil
        end
    end)
    -------------------------------------------------------

    statusIcon._SetFrameLevel = statusIcon.SetFrameLevel
    function statusIcon:SetFrameLevel(level)
        level = F.ClampFrameLevel(level)
        statusIcon:_SetFrameLevel(level)
        resurrectionIcon:SetFrameLevel(level)
    end
end

-------------------------------------------------
-- resurrection
-------------------------------------------------
function I.UpdateStatusIcon_Resurrection(button, start, duration)
    if not statusIconEnabled then return end
    local guid = button.states.guid
    local unit = button.states.unit
    local resurrectionIcon = button.indicators.resurrectionIcon

    if not (guid and unit) then
        resurrectionIcon:Hide()
        return
    end

    if not start then
        if rez[guid] then --! check saved data (unit button changed)
            start = rez[guid][1]
            duration = rez[guid][2]
        else
            resurrectionIcon:Hide()
            return
        end
    end

    --! alive or expired
    if not UnitIsDeadOrGhost(unit) or start + duration <= GetTime() then
        rez[guid] = nil
        resurrectionIcon:Hide()
        return
    end

    resurrectionIcon:SetTimer(start, duration)
    -- timer
    if resurrectionIcon.timer then resurrectionIcon.timer:Cancel() end
    resurrectionIcon.timer = F.C_Timer.NewTimer(start + duration - GetTime(), function()
        resurrectionIcon:Hide()
    end)
end

-------------------------------------------------
-- update (UnitButton_UpdateAuras)
-------------------------------------------------
function I.UpdateStatusIcon(button)
    if not statusIconEnabled then return end
    local unit = button.states.unit
    if not unit or not UnitExists(unit) then
        button.indicators.statusIcon:Hide()
        return
    end

    local icon = button.indicators.statusIcon

    -- Interface\FrameXML\CompactUnitFrame.lua, CompactUnitFrame_UpdateCenterStatusIcon
    if UnitInOtherParty(unit) then
        icon:SetVertexColor(1, 1, 1, 1)
        icon:SetTexture("Interface\\LFGFrame\\LFG-Eye")
        icon:SetTexCoord(0.14, 0.235, 0.28, 0.47)
        icon:Show()
    elseif UnitIsDeadOrGhost(unit) and UnitHasIncomingResurrection(unit) then
        icon:SetVertexColor(1, 1, 1, 1)
        icon:SetTexture(ResurrectionTexture)
        icon:SetTexCoord(0, 1, 0, 1)
        icon:Show()
    elseif button.states.hasRezDebuff or button.states.hasSoulstone then
        icon:SetVertexColor(0.6, 1, 0.6, 1)
        icon:SetTexture(ResurrectionTexture)
        icon:SetTexCoord(0, 1, 0, 1)
        icon:Show()
    elseif UnitIsPlayer(unit) and UnitIsConnected(unit) and not UnitInPhase(unit) and not button.states.inVehicle then
        icon:SetVertexColor(1, 1, 1, 1)
        icon:SetTexture("Interface\\TargetingFrame\\UI-PhasingIcon")
        icon:SetTexCoord(0.1, 0.9, 0.1, 0.9)
        icon:Show()
    -- elseif UnitIsDeadOrGhost(unit) then
    --     icon:SetTexture("Interface\\TargetingFrame\\UI-TargetingFrame-Skull")
    --     icon:SetTexCoord(0, 1, 0, 1)
    --     icon:Show()
    elseif button.states.BGFlag then
        icon:SetVertexColor(1, 1, 1, 1)
        F.SetTexture(icon, button.states.BGFlag)
        icon:Show()
    else
        icon:Hide()
    end
end

-------------------------------------------------
-- enable
-------------------------------------------------
function I.EnableStatusIcon(enabled)
    local wasEnabled = statusIconEnabled
    statusIconEnabled = enabled
    if enabled then
        eventFrame:RegisterEvent("INCOMING_RESURRECT_CHANGED")
        eventFrame:RegisterEvent("UNIT_CONNECTION")
        eventFrame:RegisterEvent("UNIT_OTHER_PARTY_CHANGED")
        eventFrame:RegisterEvent("UNIT_PHASE")
        eventFrame:RegisterEvent("GROUP_ROSTER_UPDATE")
        UpdateStatusIcons()
        -- Resume outstanding offers with their original expiry after a settings toggle.
        if not wasEnabled then
            for guid in pairs(rez) do
                F.HandleUnitButton("guid", guid, I.UpdateStatusIcon_Resurrection)
            end
        end
        cleuFrame:RegisterEvent("COMBAT_LOG_EVENT_UNFILTERED")
    else
        eventFrame:UnregisterAllEvents()
        cleuFrame:UnregisterAllEvents()
        F.IterateAllUnitButtons(function(b)
            b.indicators.statusIcon:Hide()
            b.indicators.resurrectionIcon:Hide()
        end)
    end
end
