local _, Cell = ...
local L = Cell.L
local F = Cell.funcs
local P = Cell.pixelPerfectFuncs
local A = Cell.animations
local LibTranslit = LibStub("LibTranslit-1.0")
local LCG = LibStub("LibCustomGlow-1.0")

local GetRaidRosterInfo = GetRaidRosterInfo
local SwapRaidSubgroup = SwapRaidSubgroup
local SetRaidSubgroup = SetRaidSubgroup

local LoadRoster, UpdateRoster
local UpdateMode
local PremadeSwap, PremadeSet, PremadeApply, ProcessNext

local groups = {} -- contains girds
local changes = {} -- full name -> planned subgroup
local pendingMove, moveTimer
-- local premadeGroups = {} -- contains member nums of each sub group

local isInstantMode = true
local isProcessing = false
local modeBtn, assistantCB, processingFrame, progressBar, combatTips
local rosterRetry

local function ClearPendingMove()
    if moveTimer then
        moveTimer:Cancel()
        moveTimer = nil
    end
    pendingMove = nil
end

local function Reset(reload)
    -- print("RESET", reload)
    if rosterRetry then
        rosterRetry:Cancel()
        rosterRetry = nil
    end
    ClearPendingMove()
    isInstantMode = true
    isProcessing = false
    wipe(changes)
    UpdateMode()

    if reload then
        LoadRoster()
    end
end

-------------------------------------------------
-- raid roster frame
-------------------------------------------------
local raidRosterFrame = Cell.CreateFrame("CellRaidRosterFrame", Cell.frames.mainFrame, 405, 230)
Cell.frames.raidRosterFrame = raidRosterFrame
raidRosterFrame:SetFrameStrata("DIALOG")
raidRosterFrame:SetFrameLevel(5)

local function CreateWidgets()
    -- mode
    modeBtn = Cell.CreateButton(raidRosterFrame, L["Instant Mode"], "accent", {127, 17})
    modeBtn:SetTexture("Interface\\AddOns\\Cell\\Media\\Icons\\instant", {13, 13}, {"LEFT", 4, 0})
    modeBtn:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    modeBtn:SetScript("OnClick", function(self, button)
        if button == "LeftButton" then -- switch mode / apply changes
            if isInstantMode then
                isInstantMode = false
                UpdateMode()
            else
                if not isProcessing then
                    isProcessing = true
                    PremadeApply()
                end
            end

        else -- discard changes
            if isProcessing then
                processingFrame:Hide()
            else
                Reset(true)
            end
        end
    end)

    Cell.SetTooltips(modeBtn, "ANCHOR_TOPRIGHT", 0, 2,
        "|cffff2727EXPERIMENTAL|r",
        L["No support for rearrangement of members within a same subgroup"],
        L["No guarantee of the order of members in each subgroup"],
        "|cffffb5c5"..L["Left-Click"]..":|r "..L["change mode / apply changes"],
        "|cffffb5c5"..L["Right-Click"]..":|r "..L["discard changes"]
    )

    assistantCB = Cell.CreateCheckButton(raidRosterFrame, "|TInterface\\GroupFrame\\UI-Group-AssistantIcon:16:16|t", function(checked)
        if IsInRaid() and UnitIsGroupLeader("player") then
            SetEveryoneIsAssistant(checked)
        end
    end, ALL_ASSIST_LABEL)
    assistantCB:SetPoint("BOTTOMRIGHT", -25, 5)

    local tips = Cell.CreateScrollTextFrame(raidRosterFrame, "|cffb7b7b7"..L["raidRosterTips"], 0.02, nil, 2)
    tips:SetPoint("BOTTOMLEFT", raidRosterFrame, 5, 2)
    tips:SetPoint("RIGHT", assistantCB, "LEFT", -5, 0)
end

local function UpdateModeBtnPosition()
    if not Cell.vars.currentLayoutTable then return end
    local anchor = Cell.vars.currentLayoutTable.main.anchor
    modeBtn:ClearAllPoints()
    if anchor == "TOPLEFT" then
        modeBtn:SetPoint("BOTTOMRIGHT", raidRosterFrame, "TOPRIGHT", 0, 4)
    elseif anchor == "TOPRIGHT" then
        modeBtn:SetPoint("BOTTOMLEFT", raidRosterFrame, "TOPLEFT", 0, 4)
    elseif anchor == "BOTTOMLEFT" then
        modeBtn:SetPoint("TOPRIGHT", raidRosterFrame, "BOTTOMRIGHT", 0, -4)
    elseif anchor == "BOTTOMRIGHT" then
        modeBtn:SetPoint("TOPLEFT", raidRosterFrame, "BOTTOMLEFT", 0, -4)
    end
end

UpdateMode = function()
    -- update button
    if isInstantMode then
        modeBtn:SetText(L["Instant Mode"])
        modeBtn.tex:SetTexture("Interface\\AddOns\\Cell\\Media\\Icons\\instant")
        LCG.PixelGlow_Stop(modeBtn)
    else
        modeBtn:SetText(L["Premade Mode"])
        modeBtn.tex:SetTexture("Interface\\AddOns\\Cell\\Media\\Icons\\premade")
        LCG.PixelGlow_Start(modeBtn, Cell.GetAccentColorTable(1), 12, 0.25, 10, 1)
    end
end

local function CreateProcessingFrame()
    -- processing
    processingFrame = CreateFrame("Frame", nil, raidRosterFrame)
    processingFrame:SetPoint("TOPLEFT", P.Scale(1), P.Scale(-1))
    processingFrame:SetPoint("BOTTOMRIGHT", P.Scale(-1), P.Scale(1))
    Cell.StylizeFrame(processingFrame, {0.15, 0.15, 0.15, 0.7}, {0, 0, 0, 0})
    processingFrame:SetFrameLevel(raidRosterFrame:GetFrameLevel()+30)
    processingFrame:EnableMouse(true)
    processingFrame:Hide()

    processingFrame:SetScript("OnShow", function()
        processingFrame:RegisterEvent("GROUP_ROSTER_UPDATE")
        ProcessNext()
    end)

    processingFrame:SetScript("OnHide", function()
        processingFrame:Hide()
        processingFrame:UnregisterAllEvents()
        combatTips:Hide()
        Reset(true)
    end)

    processingFrame:SetScript("OnEvent", function(self, event)
        if event == "PLAYER_REGEN_ENABLED" then
            processingFrame:UnregisterEvent("PLAYER_REGEN_ENABLED")
            combatTips:Hide()
        end
        ProcessNext()
    end)

    A.CreateFadeOut(processingFrame, 1, 0, 0.5, 0.5)

    -- progress bar
    progressBar = Cell.CreateStatusBar(nil, processingFrame, 1, 1, 100, true, nil, true, "Interface\\AddOns\\Cell\\Media\\statusbar", Cell.GetAccentColorTable())
    progressBar:SetPoint("TOPLEFT", 10, -103)
    progressBar:SetPoint("BOTTOMRIGHT", -10, 102)

    -- combat tips
    combatTips = processingFrame:CreateFontString(nil, "OVERLAY", "CELL_FONT_WIDGET")
    combatTips:SetPoint("TOP", progressBar, "BOTTOM", 0, -5)
    combatTips:SetTextColor(1, 0.2, 0.2)
    combatTips:SetText(L["Waiting for combat to end..."])
    combatTips:Hide()
end

-------------------------------------------------
-- premade
-------------------------------------------------
PremadeSwap = function(grid1, grid2)
    if (grid1._subgroup or grid1.subgroup) == (grid2._subgroup or grid2.subgroup) then
        -- NOTE: in same group, don't swap
        return
    end

    local tempPoint1 = grid1._point1 or grid1.point1
    local tempPoint2 = grid1._point2 or grid1.point2

    grid1._point1 = grid2._point1 or grid2.point1
    grid1._point2 = grid2._point2 or grid2.point2
    grid2._point1 = tempPoint1
    grid2._point2 = tempPoint2

    local anchor1 = grid1._subgroup and groups[grid1._subgroup] or groups[grid1.subgroup]
    local anchor2 = grid2._subgroup and groups[grid2._subgroup] or groups[grid2.subgroup]

    grid1._anchor = anchor2
    grid2._anchor = anchor1

    grid1:ClearAllPoints()
    grid1:SetPoint(grid1._point1[1], anchor2, grid1._point1[2], grid1._point1[3])
    grid1:SetPoint(grid1._point2[1], anchor2, grid1._point2[2], grid1._point2[3])

    grid2:ClearAllPoints()
    grid2:SetPoint(grid2._point1[1], anchor1, grid2._point1[2], grid2._point1[3])
    grid2:SetPoint(grid2._point2[1], anchor1, grid2._point2[2], grid2._point2[3])

    local subgroup = grid1._subgroup or grid1.subgroup
    grid1._subgroup = grid2._subgroup or grid2.subgroup
    grid2._subgroup = subgroup

    if grid1.hasUnit then
        changes[grid1.fullName] = grid1._subgroup ~= grid1.subgroup and grid1._subgroup or nil
    end

    if grid2.hasUnit then
        changes[grid2.fullName] = grid2._subgroup ~= grid2.subgroup and grid2._subgroup or nil
    end
end

PremadeSet = function(grid, emptyGrid)
    -- premadeGroups[grid._subgroup or grid.subgroup] = premadeGroups[grid._subgroup or grid.subgroup] - 1
    -- premadeGroups[emptyGrid._subgroup or emptyGrid.subgroup] = premadeGroups[emptyGrid._subgroup or emptyGrid.subgroup] + 1

    PremadeSwap(grid, emptyGrid)
end

-- Raid indices can change after every move. An unrelated roster event is not a confirmation.
local function GetPendingChanges()
    local sizes, moves, seen = {}, {}, {}
    for i = 1, GetNumGroupMembers() do
        local name, _, subgroup = GetRaidRosterInfo(i)
        if not name or not subgroup or seen[name] then return end
        seen[name] = true
        sizes[subgroup] = (sizes[subgroup] or 0) + 1
        if pendingMove and pendingMove[name] and pendingMove[name] ~= subgroup then return end
        local target = changes[name]
        if target and target ~= subgroup then
            moves[#moves+1] = {name = name, index = i, from = subgroup, to = target}
        end
    end
    for name in pairs(changes) do
        if not seen[name] then return end
    end
    return moves, sizes
end

local function FindNextMove(moves, sizes)
    local free, swap, partner
    for _, move in ipairs(moves) do
        if (sizes[move.to] or 0) < 5 then free = move end
        for _, other in ipairs(moves) do
            if other.from == move.to then
                if other.to == move.from then return move, other end
                -- Break a cycle between full groups using a member who must leave anyway.
                swap, partner = move, other
            end
        end
    end
    if free then return free end
    return swap, partner
end

local function WaitForRoster()
    if moveTimer then return end
    local retries = 0
    moveTimer = F.C_Timer.NewTicker(0.5, function()
        retries = retries + 1
        ProcessNext(retries >= 10)
    end)
end

ProcessNext = function(lastAttempt)
    if not IsInRaid() or not F.HasPermission() then
        processingFrame:Hide()
        return
    end
    local moves, sizes = GetPendingChanges()
    if not moves then
        if lastAttempt then
            F.Print(L["Premade Mode"].." - "..L["Timeout"])
            processingFrame:Hide()
        else
            WaitForRoster()
        end
        return
    end
    ClearPendingMove()
    progressBar:SetSmoothedValue(F.Getn(changes) - #moves)
    if #moves == 0 then
        processingFrame:UnregisterAllEvents()
        processingFrame:FadeOut()
        return
    end
    if InCombatLockdown() then
        processingFrame:RegisterEvent("PLAYER_REGEN_ENABLED")
        combatTips:Show()
        return
    end

    local move, partner = FindNextMove(moves, sizes)
    if not move then
        F.Print(L["Premade Mode"].." - "..L["Invalid"])
        processingFrame:Hide()
        return
    end
    pendingMove = {[move.name] = move.to}
    WaitForRoster()
    if partner then
        pendingMove[partner.name] = move.from
        SwapRaidSubgroup(move.index, partner.index)
    else
        SetRaidSubgroup(move.index, move.to)
    end
end

PremadeApply = function()
    local n = F.Getn(changes)
    if n ~= 0 then
        progressBar:SetMaxValue(n)
        progressBar:SetValue(0)
        processingFrame:Show()
    else
        Reset(true)
    end
end

-------------------------------------------------
-- roster
-------------------------------------------------
local movingGrid

local function HandleGridDrop(target)
    if movingGrid and movingGrid ~= target and target:IsMouseOver() then
        if isInstantMode then
            if not InCombatLockdown() then
                if target.hasUnit then
                    SwapRaidSubgroup(movingGrid.raidIndex, target.raidIndex)
                else
                    SetRaidSubgroup(movingGrid.raidIndex, target.subgroup)
                end
            end
        else
            if target.hasUnit then
                PremadeSwap(movingGrid, target)
            else
                PremadeSet(movingGrid, target)
            end
        end
        movingGrid = nil
        return true
    end
end

local function CreateRaidRosterGrid(parent, index)
    local grid = CreateFrame("Button", parent:GetName().."Unit"..index, parent)
    P.Size(grid, 100, 17)
    Cell.StylizeFrame(grid, {0.1, 0.1, 0.1, 0.5})
    grid.color = {0.5, 0.5, 0.5}

    grid:SetFrameLevel(7)

    local roleIconBg = grid:CreateTexture(nil, "BORDER")
    roleIconBg:SetPoint("TOPLEFT", 2, -2)
    roleIconBg:SetSize(13, 13)
    roleIconBg:SetTexture(0, 0, 0, 1)

    local roleIcon = grid:CreateTexture(nil, "ARTWORK")
    roleIcon:SetPoint("TOPLEFT", roleIconBg, P.Scale(1), P.Scale(-1))
    roleIcon:SetPoint("BOTTOMRIGHT", roleIconBg, P.Scale(-1), P.Scale(1))
    roleIcon:SetTexCoord(0.1, 0.9, 0.1, 0.9)

    local nameText = grid:CreateFontString(nil, "OVERLAY", "CELL_FONT_WIDGET")
    nameText:SetPoint("LEFT", roleIcon, "RIGHT", 2, 0)
    nameText:SetPoint("RIGHT", -2, 0)
    nameText:SetWordWrap(false)
    nameText:SetJustifyH("LEFT")

    -- click
    grid:RegisterForClicks("RightButtonDown")
    grid:SetScript("OnClick", function()
        if IsAltKeyDown() then
            if grid.fullName and F.GetRaidInfoByName(grid.fullName) then
                UninviteUnit(grid.fullName, nil, 1)
            end
        else
            if not UnitIsGroupLeader("player") then return end

            if UnitIsGroupLeader(grid.unit) or IsEveryoneAssistant() then return end

            if UnitIsGroupAssistant(grid.unit) then
                DemoteAssistant(grid.unit)
            else
                PromoteToAssistant(grid.unit)
            end
        end
    end)

    -- drag
    grid:SetMovable(true)
    grid:RegisterForDrag("LeftButton")
    grid:SetScript("OnDragStart", function()
        grid:SetFrameLevel(9)
        grid:StartMoving()
        grid:SetUserPlaced(false)
        grid:SetBackdropBorderColor(unpack(grid.color))
        grid:SetBackdropColor(0.1, 0.1, 0.1, 0.9)
        grid.isMoving = true
        movingGrid = grid
    end)
    grid:SetScript("OnDragStop", function(self, noDrop)
        grid:SetFrameLevel(7)
        grid:StopMovingOrSizing()
        grid:ClearAllPoints()
        if grid._anchor then
            grid:SetPoint(grid._point1[1], grid._anchor, grid._point1[2], grid._point1[3])
            grid:SetPoint(grid._point2[1], grid._anchor, grid._point2[2], grid._point2[3])
        else
            grid:SetPoint(unpack(grid.point1))
            grid:SetPoint(unpack(grid.point2))
        end
        grid:SetBackdropBorderColor(0, 0, 0, 1)
        grid:SetBackdropColor(0.1, 0.1, 0.1, 0.5)
        grid.isMoving = nil

        if noDrop ~= true then
            for groupIndex = 1, 8 do
                for gridIndex = 1, 5 do
                    if HandleGridDrop(groups[groupIndex][gridIndex]) then
                        return
                    end
                end
            end
        end

        movingGrid = nil
    end)

    -- hover
    grid:SetScript("OnEnter", function()
        if not grid.isMoving then
            grid:SetBackdropColor(grid.color[1], grid.color[2], grid.color[3], 0.2)
        end
    end)
    grid:SetScript("OnLeave", function()
        if not grid.isMoving then
            grid:SetBackdropColor(0.1, 0.1, 0.1, 0.5)
        end
    end)

    function grid:Update()
        nameText:SetText(grid.name)
        nameText:SetTextColor(unpack(grid.color))

        roleIcon:Show()
        roleIconBg:Show()
        if not grid.role or grid.role == "NONE" then
            roleIcon:SetTexture("Interface\\Icons\\INV_Misc_QuestionMark")
        else
            roleIcon:SetTexture(F.GetDefaultRoleIcon(grid.role))
        end

        if grid.isLeader then
            roleIconBg:SetTexture(1, 0.84, 0, 1)
        elseif grid.isAssistant then
            roleIconBg:SetTexture(0.7, 0.7, 0.7, 1)
        else
            roleIconBg:SetTexture(0, 0, 0, 1)
        end
    end

    function grid:Reset()
        F.RemoveElementsByKeys(grid,
            "hasUnit", "raidIndex", "unit", "fullName", "name", "role", "isLeader", "isAssistant",
            "_subgroup", "_point1", "_point2", "_anchor" -- premade temps
        )
        grid.color[1], grid.color[2], grid.color[3] = 0.5, 0.5, 0.5

        nameText:SetText("")
        nameText:SetTextColor(1, 1, 1)
        roleIconBg:SetTexture(0, 0, 0, 1)
        roleIconBg:Hide()
        roleIcon:Hide()

        grid:ClearAllPoints()
        grid:SetPoint(unpack(grid.point1))
        grid:SetPoint(unpack(grid.point2))

        grid:EnableMouse(false)
    end

    function grid:Set(raidIndex)
        local name, _, subgroup, _, _, classFileName = GetRaidRosterInfo(raidIndex)

        if not name then
            return false
        end



        -- save
        grid.fullName = name -- contains server name for cross-realm players

        if string.find(name, "-") then
            name = strsplit("-", name)
        end

        if CellDB["general"]["translit"] then
            name = LibTranslit:Transliterate(name)
        end

        grid.hasUnit = true
        grid.raidIndex = raidIndex
        grid.unit = "raid"..raidIndex
        grid.name = name
        grid.role = UnitGroupRolesAssigned("raid"..raidIndex)
        grid.color[1], grid.color[2], grid.color[3] = F.GetClassColor(classFileName)
        grid.isLeader = UnitIsGroupLeader(grid.unit)
        grid.isAssistant = UnitIsGroupAssistant(grid.unit)

        -- update
        grid:Update()
        grid:EnableMouse(true)
        return true
    end

    return grid
end

local function CreateRaidRosterGroup(parent, groupIndex)
    local group = CreateFrame("Frame", parent:GetName().."Subgroup"..groupIndex, parent)
    P.Size(group, 95, 81)
    Cell.StylizeFrame(group, {0.1, 0.1, 0.1, 0.5})

    local headerText = group:CreateFontString(nil, "OVERLAY", "CELL_FONT_WIDGET")
    headerText:SetPoint("BOTTOM", group, "TOP", 0, 1)
    headerText:SetText("|cFFEEC900"..GROUP.." "..groupIndex)

    for i = 1, 5 do
        group[i] = CreateRaidRosterGrid(group, i)
        group[i].point1 = {"TOPLEFT", 0, -(i-1)*16}
        group[i]:SetPoint(unpack(group[i].point1))
        group[i].point2 = {"TOPRIGHT", 0, -(i-1)*16}
        group[i]:SetPoint(unpack(group[i].point2))
        group[i].subgroup = groupIndex
    end

    group.numMembers = 0

    function group:Reset()
        group.numMembers = 0
        for i = 1, 5 do
            group[i]:Reset()
        end
    end

    function group:Insert(raidIndex)
        local nextIndex = group.numMembers + 1
        local grid = group[nextIndex]
        if not grid or not grid:Set(raidIndex) then
            return false
        end
        group.numMembers = nextIndex
        return true
    end

    return group
end

local function CreateRosterContainer()
    local rosterContainer = CreateFrame("Frame", "CellRaidRosterFrameContainer", raidRosterFrame)
    rosterContainer:SetPoint("TOPLEFT", 5, -5)
    rosterContainer:SetPoint("BOTTOMRIGHT", raidRosterFrame, "TOPRIGHT", -5, -207)

    for i = 1, 8 do
        groups[i] = CreateRaidRosterGroup(rosterContainer, i)

        if i % 4 == 1 then
            groups[i]:SetPoint("TOPLEFT", 0, -20-(math.modf(i/4)*(groups[i]:GetHeight()+20)))
        else
            groups[i]:SetPoint("TOPLEFT", groups[i-1], "TOPRIGHT", 5, 0)
        end
    end
end

-------------------------------------------------
-- functions
-------------------------------------------------
local function ScheduleRosterReload()
    if rosterRetry then return end

    rosterRetry = F.C_Timer.NewTimer(0.5, function()
        rosterRetry = nil
        if raidRosterFrame:IsShown() and isInstantMode then
            LoadRoster(false)
        end
    end)
end

LoadRoster = function(allowRetry)
    if rosterRetry then
        rosterRetry:Cancel()
        rosterRetry = nil
    end

    if movingGrid then
        movingGrid:GetScript("OnDragStop")(movingGrid, true)
    end

    -- reset
    for i = 1, 8 do
        groups[i]:Reset()
        -- premadeGroups[i] = 0
    end

    -- insert
    local incomplete
    for i = 1, GetNumGroupMembers() do
        local subgroup = select(3, GetRaidRosterInfo(i))
        if not subgroup or not groups[subgroup] or not groups[subgroup]:Insert(i) then
            incomplete = true
        end
        -- premadeGroups[subgroup] = premadeGroups[subgroup] + 1
    end

    if incomplete and allowRetry ~= false then
        ScheduleRosterReload()
    end
end

UpdateRoster = function()

end

-------------------------------------------------
-- scripts
-------------------------------------------------
local function CheckPermission()
    local leader = UnitIsGroupLeader("player")
    assistantCB:SetChecked(IsEveryoneAssistant())
    assistantCB:SetEnabled(IsInRaid() and leader)
    if leader or UnitIsGroupAssistant("player") then
        if raidRosterFrame.mask then raidRosterFrame.mask:Hide() end
    else
        Cell.CreateMask(raidRosterFrame, L["You don't have permission to do this"], {1, -1, -1, 1})
    end
end

raidRosterFrame:SetScript("OnEvent", function(self, event)
    -- Keep permissions current without rebuilding the staged roster.
    if isInstantMode and not isProcessing and (event == "GROUP_ROSTER_UPDATE" or event == "PLAYER_ROLES_ASSIGNED") then
        LoadRoster()
    end
    CheckPermission()
end)

raidRosterFrame:SetScript("OnShow", function()
    raidRosterFrame:RegisterEvent("GROUP_ROSTER_UPDATE")
    raidRosterFrame:RegisterEvent("PLAYER_ROLES_ASSIGNED")
    raidRosterFrame:RegisterEvent("PARTY_LEADER_CHANGED")
    LoadRoster()
    CheckPermission()
end)

raidRosterFrame:SetScript("OnHide", function()
    if movingGrid then
        movingGrid:GetScript("OnDragStop")(movingGrid, true)
    end
    raidRosterFrame:UnregisterEvent("GROUP_ROSTER_UPDATE")
    raidRosterFrame:UnregisterEvent("PLAYER_ROLES_ASSIGNED")
    raidRosterFrame:UnregisterEvent("PARTY_LEADER_CHANGED")
    Reset()
end)

-------------------------------------------------
-- callbacks
-------------------------------------------------
local function GroupTypeChanged(groupType)
    raidRosterFrame:Hide()
end
Cell.RegisterCallback("GroupTypeChanged", "RaidRosterFrame_GroupTypeChanged", GroupTypeChanged)

local function UpdateLayout(layout, which)
    if Cell.vars.isHidden then
        raidRosterFrame:Hide()
        return
    end

    layout = Cell.vars.currentLayoutTable
    if not which or which == "main-arrangement" then
        raidRosterFrame:ClearAllPoints()
        raidRosterFrame:SetPoint(layout["main"]["anchor"], Cell.frames.mainFrame)

        if modeBtn then UpdateModeBtnPosition() end
    end
end
Cell.RegisterCallback("UpdateLayout", "RaidRosterFrame_UpdateLayout", UpdateLayout)

-------------------------------------------------
-- show
-------------------------------------------------
local init
function F.ShowRaidRosterFrame()
    if not init then
        init = true
        raidRosterFrame:UpdatePixelPerfect()
        CreateWidgets()
        CreateProcessingFrame()
        UpdateModeBtnPosition()
        CreateRosterContainer()
    end

    if raidRosterFrame:IsShown() then
        raidRosterFrame:Hide()
    else
        raidRosterFrame:Show()
        -- texplore(changes)
    end
end
