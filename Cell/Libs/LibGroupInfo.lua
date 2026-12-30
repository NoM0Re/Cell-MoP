---------------------------------------------------------------------
-- File: Cell\Libs\LibGroupInfo.lua
-- Author: enderneko (enderneko-dev@outlook.com)
-- Created : 2022-07-29 15:04 +08:00
-- Modified: 2025-07-07 08:59 +08:00
-- Backport: NoM0Re (MoP 5.4.8)
---------------------------------------------------------------------

local MAJOR, MINOR = "LibGroupInfo", 7
local lib = LibStub:NewLibrary(MAJOR, MINOR)
if not lib then return end -- already loaded

lib.callbacks = LibStub("CallbackHandler-1.0"):New(lib)
if not lib.callbacks then error(MAJOR.." requires CallbackHandler") end

local UPDATE_EVENT = "GroupInfo_Update" -- guid, unit, cache[guid]
local UPDATE_BASE_EVENT = "GroupInfo_UpdateBase" -- guid, unit, cache[guid]
local QUEUE_EVENT = "GroupInfo_QueueStatus"

local PLAYER_GUID
local RETRY_INTERVAL = 1.5
local MAX_ATTEMPTS = 3

-- store inspect data
local cache = {
    -- [guid] = {
    --     unit = (string),
    --     name = (string),
    --     realm = (string),
    --     class = (string, EN uppercase),
    --     level = (number),
    --     race = (string, EN),
    --     gender = ("unknown", "male", "female"),
    --     faction = ("Alliance", "Horde", "Neutral", nil),
    --     assignedRole = ("TANK", "HEALER", "DAMAGER", "NONE"),
    --     specId = (number, 0 if unknown),
    --     specName = (string, nil),
    --     role = ("TANK", "HEALER", "DAMAGER", nil),
    --     specRole = ("TANK", "MELEE", "RANGED", "HEALER", nil),
    --     specIcon = (string, texture path in 5.4.8, or nil),
    --     inspected = (boolean, nil),
    -- }
}
lib.cache = cache

function lib:GetCachedInfo(guid)
    return guid and cache[guid]
end

function lib:GuidToUnit(guid)
    if cache[guid] then
        return cache[guid].unit
    end
end

local _, Cell = ...
local F = Cell.funcs
local C_Timer = F.C_Timer

-- static data
local genders = {"unknown", "male", "female"}

-- functions
local NotifyInspect = NotifyInspect
local UnitGUID = UnitGUID
local UnitClassBase = UnitClassBase
local UnitIsDead = UnitIsDead
local UnitIsConnected = UnitIsConnected
local CanInspect = CanInspect
local GetSpecialization = GetSpecialization
local GetSpecializationInfo = GetSpecializationInfo
local GetInspectSpecialization = GetInspectSpecialization
local UnitFullName = UnitFullName
local UnitLevel = UnitLevel
local UnitRace = UnitRace
local UnitSex = UnitSex
local UnitFactionGroup = UnitFactionGroup
local IsInRaid = IsInRaid
local IsInGroup = IsInGroup
local UnitInParty = UnitInParty
local UnitInRaid = UnitInRaid
local UnitGroupRolesAssigned = UnitGroupRolesAssigned

-- event frame
local frame = CreateFrame("Frame", MAJOR.."Frame")
frame:Hide()
frame:RegisterEvent("PLAYER_LOGIN")
frame:SetScript("OnEvent", function(self, event, ...)
    self[event](self, ...)
end)

local function UpdateBaseInfo(unit, guid)
    local info = cache[guid] or {}
    cache[guid] = info

    -- general
    info.unit = unit
    info.name, info.realm = UnitFullName(unit)
    if not info.realm or info.realm == "" then
        info.realm = F.GetNormalizedRealmName()
    end
    info.class = select(2, UnitClassBase(unit))
    info.level = UnitLevel(unit)
    info.race = select(2, UnitRace(unit))
    info.gender = genders[UnitSex(unit)]
    info.faction = UnitFactionGroup(unit)
    info.assignedRole = UnitGroupRolesAssigned(unit)

    --! fire
    lib.callbacks:Fire(UPDATE_BASE_EVENT, guid, unit, info)
    return info
end

-- The native DAMAGER role does not distinguish melee from ranged.
local function GetSpecRole(info)
    if info.role ~= "DAMAGER" then return info.role end
    local class = info.class
    if class == "HUNTER" or class == "MAGE" or class == "PRIEST" or class == "WARLOCK"
        or info.specId == 102 or info.specId == 262 then -- Balance, Elemental
        return "RANGED"
    end
    return "MELEE"
end

local function BuildAndNotify(unit, guid, specId)
    local info = UpdateBaseInfo(unit, guid)

    -- spec
    local id, name, icon, role, _
    if specId and specId > 0 then
        -- 5.4.8 returns the background before the role.
        id, name, _, icon, _, role = GetSpecializationInfoByID(specId)
    end
    info.specId = id or 0
    info.specName = name
    info.specIcon = icon
    info.role = role
    info.specRole = GetSpecRole(info)
    info.inspected = id ~= nil

    --! fire
    lib.callbacks:Fire(UPDATE_EVENT, guid, unit, info)
end

local function UpdatePlayer()
    local index = GetSpecialization()
    local specId = index and GetSpecializationInfo(index)
    local raidIndex = UnitInRaid("player")
    local unit = raidIndex and "raid"..raidIndex or "player"
    if UnitGUID(unit) ~= PLAYER_GUID then unit = "player" end
    BuildAndNotify(unit, PLAYER_GUID, specId)
end

---------------------------------------------------------------------
-- inspection queue
---------------------------------------------------------------------
local queue = {}
lib.queue = queue
local queueGUIDs = {}
lib.queueGUIDs = queueGUIDs

local function CanQuery(unit)
    return UnitIsConnected(unit) and CheckInteractDistance(unit, 1) and CanInspect(unit)
end

local function AddToQueue(unit, guid)
    if queueGUIDs[guid] then
        queueGUIDs[guid].unit = unit
        return
    end
    if not CanQuery(unit) then return end

    queueGUIDs[guid] = {
        ["unit"] = unit,
        ["attempts"] = 0,
        ["status"] = "waiting",
    }
    tinsert(queue, guid)
    lib.callbacks:Fire(QUEUE_EVENT, guid, unit, "INSPECT_WAITING")

    if not InCombatLockdown() then
        frame:Show()
    end
end

local elapsedTime = 0
frame:SetScript("OnUpdate", function(self, elapsed)
    elapsedTime = elapsedTime + elapsed
    if elapsedTime < 0.25 then return end
    elapsedTime = 0

    local guid = queue[1]
    while guid and not queueGUIDs[guid] do
        tremove(queue, 1)
        guid = queue[1]
    end
    if not guid then
        self:Hide()
        return
    end
    local inspectFrame = _G.InspectFrame
    if InCombatLockdown() or UnitIsDead("player") or (inspectFrame and inspectFrame:IsShown()) then return end

    local request = queueGUIDs[guid]
    local unit = request.unit
    local now = GetTime()
    if request.lastRequest and now - request.lastRequest < RETRY_INTERVAL then return end
    if request.attempts >= MAX_ATTEMPTS or UnitGUID(unit) ~= guid or not CanQuery(unit) then
        queueGUIDs[guid] = nil
        lib.callbacks:Fire(QUEUE_EVENT, guid, unit, "INSPECT_FAILED")
        return
    end

    request.status = "requesting"
    request.attempts = request.attempts + 1
    request.lastRequest = now
    lib.callbacks:Fire(QUEUE_EVENT, guid, unit, request.attempts == 1 and "INSPECT_REQUESTING" or "INSPECT_RETRYING")
    NotifyInspect(unit)
end)

---------------------------------------------------------------------
-- INSPECT_READY: ready to query
---------------------------------------------------------------------
function frame:INSPECT_READY(guid)
    local request = queueGUIDs[guid]
    if not request or request.status ~= "requesting" or UnitGUID(request.unit) ~= guid then return end

    local unit = request.unit
    local specId = GetInspectSpecialization(unit)
    if not specId or specId == 0 then return end
    queueGUIDs[guid] = nil
    lib.callbacks:Fire(QUEUE_EVENT, guid, unit, "INSPECT_READY")
    BuildAndNotify(unit, guid, specId)
end

---------------------------------------------------------------------
-- GROUP_ROSTER_UPDATE: update queue
---------------------------------------------------------------------
local currentMembers = {}
local function IterateAllUnits()
    wipe(currentMembers)
    currentMembers[PLAYER_GUID] = true
    cache[PLAYER_GUID].unit = "player"

    for unit in F.IterateGroupMembers() do
        local guid = UnitGUID(unit)
        if guid then
            currentMembers[guid] = true
            local info = UpdateBaseInfo(unit, guid)
            if guid ~= PLAYER_GUID and not info.inspected then
                AddToQueue(unit, guid)
            end
        end
    end

    -- remove not in group
    for guid in pairs(cache) do
        if not currentMembers[guid] then
            cache[guid] = nil
            queueGUIDs[guid] = nil
        end
    end
    if not IsInGroup() then
        frame:Hide()
        wipe(queue)
        wipe(queueGUIDs)
    end
end

local timer
function frame:GROUP_ROSTER_UPDATE(immediate)
    if timer then timer:Cancel() end
    if immediate then
        IterateAllUnits()
    else
        timer = C_Timer.NewTimer(1, IterateAllUnits)
    end
end

---------------------------------------------------------------------
-- login & reload & enter/leave instance
---------------------------------------------------------------------
function frame:PLAYER_LOGIN()
    PLAYER_GUID = UnitGUID("player")
    cache[PLAYER_GUID] = {}
    frame:RegisterEvent("PLAYER_SPECIALIZATION_CHANGED")
    frame:RegisterEvent("PLAYER_ENTERING_WORLD")
    frame:RegisterEvent("PLAYER_REGEN_ENABLED")
    frame:RegisterEvent("PLAYER_REGEN_DISABLED")
    frame:RegisterEvent("INSPECT_READY")
    frame:RegisterEvent("GROUP_ROSTER_UPDATE")
    frame:RegisterEvent("UNIT_LEVEL")
    frame:RegisterEvent("UNIT_NAME_UPDATE")
    frame:RegisterEvent("UNIT_CONNECTION")
end

function frame:PLAYER_ENTERING_WORLD()
    frame:Hide()
    wipe(queue)
    wipe(queueGUIDs)
    for _, info in pairs(cache) do
        info.inspected = nil
    end
    -- update self
    UpdatePlayer()

    -- update group
    frame:GROUP_ROSTER_UPDATE(true)
end

local forceUpdateAvailable = true
function lib:ForceUpdate()
    if not forceUpdateAvailable then return end
    forceUpdateAvailable = false
    C_Timer.After(10, function()
        forceUpdateAvailable = true
    end)
    frame:PLAYER_ENTERING_WORLD()
end

---------------------------------------------------------------------
-- other events: update
---------------------------------------------------------------------
function frame:PLAYER_SPECIALIZATION_CHANGED(unit)
    if not unit then return end
    local guid = UnitGUID(unit)
    if guid == PLAYER_GUID then
        UpdatePlayer()
    elseif guid and cache[guid] and (UnitInParty(unit) or UnitInRaid(unit)) then
        unit = cache[guid].unit
        if UnitGUID(unit) ~= guid then return end
        BuildAndNotify(unit, guid, nil)
        local request = queueGUIDs[guid]
        if request then
            -- Ignore replies for the old specialization until the next request.
            request.status = "waiting"
            request.attempts = 0
        else
            AddToQueue(unit, guid)
        end
    end
end

function frame:UNIT_NAME_UPDATE(unit)
    if not unit or not (unit == "player" or unit:find("^party%d+$") or unit:find("^raid%d+$")) then return end
    if unit == "player" and IsInRaid() then return end
    local guid = UnitGUID(unit)
    if not guid then return end
    local info = UpdateBaseInfo(unit, guid)
    if guid ~= PLAYER_GUID and not info.inspected then
        AddToQueue(unit, guid)
    end
end

frame.UNIT_CONNECTION = frame.UNIT_NAME_UPDATE

function frame:UNIT_LEVEL(unit)
    local guid = UnitGUID(unit)
    if cache[guid] then
        cache[guid].level = UnitLevel(unit)
    end
end

---------------------------------------------------------------------
-- combat check
---------------------------------------------------------------------
function frame:PLAYER_REGEN_ENABLED()
    if #queue ~= 0 then
        frame:Show()
    end
end

function frame:PLAYER_REGEN_DISABLED()
    frame:Hide()
end
