local _, Cell = ...
local L = Cell.L
local F = Cell.funcs
local P = Cell.pixelPerfectFuncs
local A = Cell.animations

local readyBtn, pullBtn
local UpdateTools, updatePending

local buttonsFrame = CreateFrame("Frame", "CellReadyAndPullFrame", Cell.frames.mainFrame, "SecureFrameTemplate")
Cell.frames.readyAndPullFrame = buttonsFrame
P.Size(buttonsFrame, 60, 55)
F.PixelUtil.SetPoint(buttonsFrame, "TOPRIGHT", CellParent, "CENTER", -1, -1)
buttonsFrame:SetClampedToScreen(true)
buttonsFrame:SetMovable(true)
buttonsFrame:RegisterForDrag("LeftButton")
buttonsFrame:SetScript("OnDragStart", function()
    buttonsFrame:StartMoving()
    buttonsFrame:SetUserPlaced(false)
end)
buttonsFrame:SetScript("OnDragStop", function()
    buttonsFrame:StopMovingOrSizing()
    P.SavePosition(buttonsFrame, CellDB["tools"]["readyAndPull"][4])
end)

-------------------------------------------------
-- mover
-------------------------------------------------
buttonsFrame.moverText = buttonsFrame:CreateFontString(nil, "OVERLAY", "CELL_FONT_WIDGET")
buttonsFrame.moverText:SetPoint("TOP", 0, -3)
buttonsFrame.moverText:SetText(L["Mover"])
buttonsFrame.moverText:Hide()

local function ShowMover(show)
    if InCombatLockdown() then
        updatePending = true
        buttonsFrame:RegisterEvent("PLAYER_REGEN_ENABLED")
        return
    end
    if show then
        if not CellDB["tools"]["readyAndPull"][1] then return end
        buttonsFrame:EnableMouse(true)
        buttonsFrame.moverText:Show()
        Cell.StylizeFrame(buttonsFrame, {0, 1, 0, 0.4}, {0, 0, 0, 0})
        if not F.HasPermission() then -- button not shown
            readyBtn:Show()
            pullBtn:Show()
        end
        buttonsFrame:SetAlpha(1)
    else
        buttonsFrame:EnableMouse(false)
        buttonsFrame.moverText:Hide()
        Cell.StylizeFrame(buttonsFrame, {0, 0, 0, 0}, {0, 0, 0, 0})
        if not F.HasPermission() then -- button should not shown
            readyBtn:Hide()
            pullBtn:Hide()
        end
        buttonsFrame:SetAlpha(CellDB["tools"]["fadeOut"] and 0 or 1)
    end
end
Cell.RegisterCallback("ShowMover", "RaidButtons_ShowMover", ShowMover)

-------------------------------------------------
-- pull
-------------------------------------------------
pullBtn = Cell.CreateStatusBarButton(buttonsFrame, L["Pull"], {60, 17}, 7, "SecureActionButtonTemplate")
pullBtn:RegisterForClicks("LeftButtonUp", "RightButtonUp")
pullBtn:Hide()

-------------------------------------------------
-- pull bar
-------------------------------------------------
pullBtn:SetScript("OnEvent", function(self, event, ...)
    self[event](self, ...)
end)

local pullTicker, isPullTickerRunning
local function PullChannel(warning)
    if IsInGroup(LE_PARTY_CATEGORY_INSTANCE) then return "INSTANCE_CHAT" end
    if IsInRaid() then return warning and "RAID_WARNING" or "RAID" end
    return "PARTY"
end

local function SetPullText(text)
    if CellDB["tools"]["readyAndPull"][2] == "text_button" then pullBtn:SetText(text) end
end

local function Start(sec, sendToChat)
    -- TauriWigs sends both BWPull and a DBM-compatible PT for one pull.
    if not sendToChat and isPullTickerRunning and pullBtn.sec == sec then return end
    isPullTickerRunning = true
    pullBtn:SetMaxValue(sec)
    pullBtn:Start()

    -- update button text
    SetPullText(sec)
    if pullTicker then
        pullTicker:Cancel()
        pullTicker = nil
    end
    pullBtn.sec = sec
    pullTicker = F.C_Timer.NewTicker(1, function()
        if sendToChat and (not CellDB["tools"]["readyAndPull"][1] or not IsInGroup() or not F.HasPermission()) then
            sendToChat = false
        end
        pullBtn.sec = pullBtn.sec - 1
        if pullBtn.sec == 0 then
            isPullTickerRunning = false
            SetPullText(L["Go!"])
            if sendToChat then
                SendChatMessage(L["Go!"], PullChannel(true))
            end
        elseif pullBtn.sec == -1 then
            SetPullText(L["Pull"])
        else
            SetPullText(pullBtn.sec)
            if sendToChat then
                if pullBtn.sec > 3 then
                    SendChatMessage(pullBtn.sec, PullChannel(false))
                else
                    SendChatMessage(pullBtn.sec, PullChannel(true))
                end
            end
        end
    end, sec+1)
end

local function Stop()
    isPullTickerRunning = false
    pullBtn:Stop()

    -- update button text
    SetPullText(L["Pull"])
    if pullTicker then
        pullTicker:Cancel()
        pullTicker = nil
    end
end

function pullBtn:ENCOUNTER_START()
    if isPullTickerRunning then Stop() end
end

local function SendBossPull(mode, sec)
    local dbm = DBM and SlashCmdList.DEADLYBOSSMODS
    if mode ~= "bw" and type(dbm) == "function" then
        dbm("pull "..sec)
        return true
    end

    -- TauriWigs loads the Bars plugin with its on-demand core.
    if BigWigsLoader and not BigWigs and not InCombatLockdown() then
        LoadAddOn("BigWigs_Core")
    end
    if BigWigs and type(SlashCmdList.BIGWIGSPULL) == "function" then
        SlashCmdList.BIGWIGSPULL(tostring(sec))
        return true
    elseif type(dbm) == "function" then
        dbm("pull "..sec)
        return true
    end
end

local function PullSeconds(value)
    return math.max(1, math.min(60, math.floor(tonumber(value) or 7)))
end

pullBtn:HookScript("PostClick", function(_, button)
    local config = CellDB["tools"]["readyAndPull"]
    local mode = config[3][1]
    if not config[1] or mode == "mrt" or not IsInGroup() or not F.HasPermission() or IsEncounterInProgress() then return end

    local sec = button == "LeftButton" and PullSeconds(config[3][2]) or 0
    local sent = SendBossPull(mode, sec)
    if sec > 0 then
        if not sent then SendChatMessage(L["Pull in %d sec"]:format(sec), PullChannel(true)) end
        Start(sec, not sent)
    elseif isPullTickerRunning then
        if not sent then SendChatMessage(L["Pull timer cancelled"], PullChannel(true)) end
        Stop()
    end
end)

function pullBtn:CHAT_MSG_ADDON(prefix, text, channel, sender)
    local sec, mapID
    if prefix == "D4" then
        local command
        command, sec, mapID = strsplit("\t", text)
        if command ~= "PT" then return end
    elseif prefix == "DBMv4-PT" then
        sec = strsplit("\t", text)
    elseif prefix == "BigWigs" then
        sec = strmatch(text, "^T:BWPull (%d+)$")
    end
    sec = tonumber(sec)
    if not sec or sec < 0 or sec > 60 or sec ~= math.floor(sec) then return end
    if channel ~= "PARTY" and channel ~= "RAID" and channel ~= "INSTANCE_CHAT" then return end
    if not sender or not IsInGroup() or IsEncounterInProgress() then return end
    if tonumber(mapID) and tonumber(mapID) ~= select(8, GetInstanceInfo()) then return end
    if not UnitIsGroupLeader(sender) and not UnitIsGroupAssistant(sender) then return end
    if sec > 0 then
        Start(sec)
    elseif isPullTickerRunning then
        Stop()
    end
end

-------------------------------------------------
-- ready
-------------------------------------------------
readyBtn = Cell.CreateStatusBarButton(buttonsFrame, L["Ready"], {60, 17}, 35)
-- P.Point(readyBtn, "BOTTOMLEFT", pullBtn, "TOPLEFT", 0, 3)
readyBtn:Hide()

readyBtn:RegisterForClicks("LeftButtonDown", "RightButtonDown")
readyBtn:SetScript("OnClick", function(self, button)
    if not F.HasPermission() then return end
    if button == "LeftButton" then
        DoReadyCheck()
    elseif button == "RightButton" and not HasLFGRestrictions() then
        InitiateRolePoll()
    end
end)

local ready = {}
readyBtn:SetScript("OnEvent", function(self, event, arg1, arg2)
    if event == "READY_CHECK" then
        readyBtn:SetMaxValue(arg2)
        readyBtn:Start()
        wipe(ready)
        local guid = UnitGUID(arg1)
        if guid then tinsert(ready, guid) end
        readyBtn:SetText(#ready.." / "..GetNumGroupMembers())
    elseif event == "READY_CHECK_FINISHED" then
        readyBtn:Stop()
        readyBtn:SetText(L["Ready"])
    else
        if arg2 then -- isReady
            local guid = UnitGUID(arg1)
            if guid and not tContains(ready, guid) then
                tinsert(ready, guid)
            end
            readyBtn:SetText(#ready.." / "..GetNumGroupMembers())
        end
    end
end)

-------------------------------------------------
-- style
-------------------------------------------------
local function CreateTexture(b, tex)
    b.tex = b:CreateTexture(nil, "ARTWORK")
    b.tex:SetPoint("CENTER")
    P.Size(b.tex, 16, 16)
    b.tex:SetTexture(tex)

    -- push effect
    b.onMouseDown = function()
        b.tex:ClearAllPoints()
        b.tex:SetPoint("CENTER", 0, -1)
    end
    b.onMouseUp = function()
        b.tex:ClearAllPoints()
        b.tex:SetPoint("CENTER")
    end
    b:SetScript("OnMouseDown", b.onMouseDown)
    b:SetScript("OnMouseUp", b.onMouseUp)

    -- enable / disable
    b:HookScript("OnEnable", function()
        b.tex:SetVertexColor(1, 1, 1)
        b:SetScript("OnMouseDown", b.onMouseDown)
        b:SetScript("OnMouseUp", b.onMouseUp)
    end)
    b:HookScript("OnDisable", function()
        b.tex:SetVertexColor(0.4, 0.4, 0.4)
        b:SetScript("OnMouseDown", nil)
        b:SetScript("OnMouseUp", nil)
    end)
end

local function UpdateStyle()
    P.ClearPoints(pullBtn)
    P.ClearPoints(readyBtn)

    if CellDB["tools"]["readyAndPull"][2] == "text_button" then
        readyBtn:RegisterEvent("READY_CHECK")
        readyBtn:RegisterEvent("READY_CHECK_FINISHED")
        readyBtn:RegisterEvent("READY_CHECK_CONFIRM")

        P.Size(buttonsFrame, 60, 55)
        P.Size(pullBtn, 60, 17)
        P.Size(readyBtn, 60, 17)

        P.Point(pullBtn, "BOTTOMLEFT")
        P.Point(readyBtn, "BOTTOMLEFT", pullBtn, "TOPLEFT", 0, 3)

        pullBtn.tex:Hide()
        pullBtn:SetText(L["Pull"])
        readyBtn.tex:Hide()
        readyBtn:SetText(L["Ready"])
    else
        Stop()
        readyBtn:Stop()

        pullBtn:UnregisterAllEvents()
        readyBtn:UnregisterAllEvents()

        if CellDB["tools"]["readyAndPull"][2] == "icon_button_h" then -- horizontal
            buttonsFrame:SetSize(P.Scale(40)+P.Scale(2), P.Scale(40))
            P.Size(pullBtn, 20, 20)
            P.Size(readyBtn, 20, 20)

            P.Point(readyBtn, "BOTTOMLEFT")
            P.Point(pullBtn, "BOTTOMLEFT", readyBtn, "BOTTOMRIGHT", 2, 0)
        else -- vertical
            P.Size(buttonsFrame, 20, 62)
            P.Size(pullBtn, 20, 20)
            P.Size(readyBtn, 20, 20)

            P.Point(pullBtn, "BOTTOMLEFT")
            P.Point(readyBtn, "BOTTOMLEFT", pullBtn, "TOPLEFT", 0, 2)
        end

        pullBtn.tex:Show()
        pullBtn:SetText("")
        readyBtn.tex:Show()
        readyBtn:SetText("")
    end
end

-------------------------------------------------
-- fade out
-------------------------------------------------
A.ApplyFadeInOutToParent(buttonsFrame, function()
    return CellDB["tools"]["fadeOut"] and not buttonsFrame.moverText:IsShown()
end, readyBtn, pullBtn)

-------------------------------------------------
-- functions
-------------------------------------------------
local function CheckPermission()
    if InCombatLockdown() then
        buttonsFrame:RegisterEvent("PLAYER_REGEN_ENABLED")
    else
        buttonsFrame:UnregisterEvent("PLAYER_REGEN_ENABLED")
        if F.HasPermission() and CellDB["tools"]["readyAndPull"][1] then
            readyBtn:Show()
            readyBtn:SetEnabled(true)
            pullBtn:Show()
            pullBtn:SetEnabled(true)
        else
            readyBtn:Hide()
            readyBtn:SetEnabled(false)
            pullBtn:Hide()
            pullBtn:SetEnabled(false)
        end
    end
end

buttonsFrame:SetScript("OnEvent", function()
    if updatePending then
        UpdateTools()
    else
        CheckPermission()
    end
end)

Cell.RegisterCallback("PermissionChanged", "RaidButtons_PermissionChanged", CheckPermission)

UpdateTools = function(which)
    if InCombatLockdown() then
        updatePending = true
        buttonsFrame:RegisterEvent("PLAYER_REGEN_ENABLED")
        return
    end
    updatePending = nil
    if not which or which == "buttons" then
        CheckPermission()
        ShowMover(Cell.vars.showMover and CellDB["tools"]["readyAndPull"][1])
    end

    if not which or which == "readyAndPull" or which == "buttons" then
        if not pullBtn.tex then CreateTexture(pullBtn, "Interface\\AddOns\\Cell\\Media\\Icons\\pull") end
        if not readyBtn.tex then CreateTexture(readyBtn, "Interface\\AddOns\\Cell\\Media\\Icons\\ready") end

        pullBtn:UnregisterAllEvents()
        local config = CellDB["tools"]["readyAndPull"][3]
        local mrt = config[1] == "mrt"
        pullBtn:SetAttribute("type1", mrt and "macro" or nil)
        pullBtn:SetAttribute("type2", mrt and "macro" or nil)
        pullBtn:SetAttribute("macrotext1", mrt and ("/ert pull "..PullSeconds(config[2])) or nil)
        pullBtn:SetAttribute("macrotext2", mrt and "/ert pull 0" or nil)
        if not CellDB["tools"]["readyAndPull"][1] then
            Stop()
            readyBtn:Stop()
            readyBtn:UnregisterAllEvents()
        elseif CellDB["tools"]["readyAndPull"][2] == "text_button" then
            for _, prefix in ipairs({"D4", "BigWigs", "DBMv4-PT"}) do
                if not IsAddonMessagePrefixRegistered(prefix) then RegisterAddonMessagePrefix(prefix) end
            end
            pullBtn:RegisterEvent("CHAT_MSG_ADDON")
        end

        if CellDB["tools"]["readyAndPull"][1] then
            UpdateStyle()
            pullBtn:RegisterEvent("ENCOUNTER_START")
        end
    end

    if not which or which == "fadeOut" then
        if CellDB["tools"]["fadeOut"] and not buttonsFrame.moverText:IsShown() then
            buttonsFrame:SetAlpha(0)
        else
            buttonsFrame:SetAlpha(1)
        end
    end

    if not which then -- position
        P.LoadPosition(buttonsFrame, CellDB["tools"]["readyAndPull"][4])
    end
end
Cell.RegisterCallback("UpdateTools", "RaidButtons_UpdateTools", UpdateTools)

local function UpdatePixelPerfect()
    -- P.Resize(buttonsFrame)
    readyBtn:UpdatePixelPerfect()
    pullBtn:UpdatePixelPerfect()
end
Cell.RegisterCallback("UpdatePixelPerfect", "RaidButtons_UpdatePixelPerfect", UpdatePixelPerfect)
