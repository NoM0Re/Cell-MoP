local _, Cell = ...
local L = Cell.L
---@type CellFuncs
local F = Cell.funcs
---@class CellIndicatorFuncs
local I = Cell.iFuncs

local UnitGUID = UnitGUID
local UnitCanAttack = UnitCanAttack
local UnitIsOtherPlayersPet = UnitIsOtherPlayersPet

-------------------------------------------------
-- events
-------------------------------------------------
local useNameplates
local nameplates = {}

local counter = {
    -- friendGUID = {enemyGUID=true, ...},
}

local knownEnemies = {
    -- enemyGUID = unitId,
}

local eventFrame = CreateFrame("Frame")
eventFrame:SetScript("OnEvent", function(self, event, ...)
    self[event](self, ...)
end)

function eventFrame:NAME_PLATE_UNIT_REMOVED(unit)
    if unit then nameplates[unit] = nil end
end

function eventFrame:NAME_PLATE_UNIT_ADDED(unit)
    if not unit or not UnitCanAttack(unit, "player") or UnitIsOtherPlayersPet(unit) then return end
    nameplates[unit] = true
end

local function AddKnownEnemy(unit)
    if not unit
        or not UnitCanAttack(unit, "player")
        or UnitIsOtherPlayersPet(unit)
    then
        return
    end

    local guid = UnitGUID(unit)
    if guid and not knownEnemies[guid] then
        knownEnemies[guid] = unit
    end
end

local function ScanKnownEnemies()
    wipe(knownEnemies)

    AddKnownEnemy("target")
    AddKnownEnemy("focus")
    AddKnownEnemy("mouseover")

    for i = 1, MAX_BOSS_FRAMES do
        AddKnownEnemy("boss"..i)
    end

    for i = 1, 5 do
        AddKnownEnemy("arena"..i)
    end

    for unit in F.IterateGroupMembers() do
        AddKnownEnemy(unit == "player" and "target" or unit.."target")
    end

    for unit in F.IterateGroupPets() do
        AddKnownEnemy(unit.."target")
    end
end

local function CountEnemy(unit, enemyGUID)
    local target = UnitGUID(unit.."target")
    if target and Cell.vars.guids[target] then
        if not counter[target] then counter[target] = {} end
        counter[target][enemyGUID] = true
    end
end

local ticker
function I.UpdateTargetCounter(b)
    if not ticker then return end

    local unit = b:IsVisible() and b.states.unit
    local enemies = unit and counter[UnitGUID(unit)]
    b.indicators.targetCounter:SetCount(enemies and F.Getn(enemies) or 0)
end

local function StartTicker()
    if ticker then ticker:Cancel() end
    ticker = F.C_Timer.NewTicker(0.25, function()
        -- reset
        for guid, ct in pairs(counter) do
            if Cell.vars.guids[guid] then
                wipe(ct)
            else
                counter[guid] = nil
            end
        end

        -- check & calculate
        if useNameplates then
            for unit in pairs(nameplates) do
                CountEnemy(unit, UnitGUID(unit) or unit)
            end
        else
            ScanKnownEnemies()
            for enemyGUID, unit in pairs(knownEnemies) do
                CountEnemy(unit, enemyGUID)
            end
        end

        -- update indicator
        for guid in pairs(Cell.vars.guids) do
            F.HandleUnitButton("guid", guid, I.UpdateTargetCounter)
        end
    end)
end

local function StopTicker()
    if ticker then ticker:Cancel() end
    ticker = nil
end

local counterEnabled, zoneFilters = false, {}
function eventFrame:PLAYER_ENTERING_WORLD()
    -- reset
    if useNameplates then
        eventFrame:UnregisterEvent("NAME_PLATE_UNIT_ADDED")
        eventFrame:UnregisterEvent("NAME_PLATE_UNIT_REMOVED")
        wipe(nameplates)
        useNameplates = false
    end
    wipe(counter)
    F.IterateAllUnitButtons(function(b)
        b.indicators.targetCounter:SetCount(0)
    end, true)

    local isIn, iType = IsInInstance()

    local isValidZone
    if not isIn or iType == "none" then
        isValidZone = zoneFilters["outdoor"]
    elseif iType == "pvp" or iType == "arena" then
        isValidZone = zoneFilters["pvp"]
    else -- party, raid, scenario
        isValidZone = zoneFilters["pve"]
    end

    if counterEnabled and isValidZone then
        local plates = F.RegisterNameplateEvents(eventFrame)
        if plates then
            useNameplates = true
            for _, nameplate in pairs(plates) do
                eventFrame:NAME_PLATE_UNIT_ADDED(nameplate.unit or nameplate.namePlateUnitToken)
            end
        end
        StartTicker()
    else
        StopTicker()
    end
end

function I.TargetCounterUsesNameplates()
    return useNameplates
end

function I.EnableTargetCounter(enabled)
    if enabled then
        eventFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
        counterEnabled = true
    else
        eventFrame:UnregisterEvent("PLAYER_ENTERING_WORLD")
        counterEnabled = false
    end
    eventFrame:PLAYER_ENTERING_WORLD() -- check now
end

function I.UpdateTargetCounterFilters(filters, noUpdate)
    if filters then zoneFilters = filters end
    if not noUpdate and counterEnabled then
        eventFrame:PLAYER_ENTERING_WORLD()
    end
end

-------------------------------------------------
-- CreateTargetCounter
-------------------------------------------------
function I.CreateTargetCounter(parent)
    local targetCounter = CreateFrame("Frame", parent:GetName().."TargetCounter", parent)
    parent.indicators.targetCounter = targetCounter
    targetCounter:Hide()

    local text = targetCounter:CreateFontString(nil, "OVERLAY", "CELL_FONT_STATUS")
    targetCounter.text = text
    -- stack:SetJustifyH("RIGHT")
    text:SetPoint("CENTER", 1, 0)

    function targetCounter:SetFont(font, size, outline, shadow)
        font = F.GetFont(font)

        local flags
        if outline == "None" then
            flags = ""
        elseif outline == "Outline" then
            flags = "OUTLINE"
        else
            flags = "OUTLINE,MONOCHROME"
        end

        text:SetFont(font, size, flags)

        if shadow then
            text:SetShadowOffset(1, -1)
            text:SetShadowColor(0, 0, 0, 1)
        else
            text:SetShadowOffset(0, 0)
            text:SetShadowColor(0, 0, 0, 0)
        end

        local point = targetCounter:GetPoint(1)
        text:ClearAllPoints()
        if string.find(point, "LEFT") then
            text:SetPoint("LEFT")
        elseif string.find(point, "RIGHT") then
            text:SetPoint("RIGHT")
        else
            text:SetPoint("CENTER")
        end
        targetCounter:SetSize(size+3, size+3)
    end

    targetCounter._SetPoint = targetCounter.SetPoint
    function targetCounter:SetPoint(point, relativeTo, relativePoint, x, y)
        text:ClearAllPoints()
        if string.find(point, "LEFT") then
            text:SetPoint("LEFT")
        elseif string.find(point, "RIGHT") then
            text:SetPoint("RIGHT")
        else
            text:SetPoint("CENTER")
        end
        targetCounter:_SetPoint(point, relativeTo, relativePoint, x, y)
    end

    function targetCounter:SetCount(n)
        if n == 0 then
            targetCounter:Hide()
        else
            targetCounter:Show()
        end
        text:SetText(n)
    end

    function targetCounter:SetColor(r, g, b)
        text:SetTextColor(r, g, b)
    end
end
