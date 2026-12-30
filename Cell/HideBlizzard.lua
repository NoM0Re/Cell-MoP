local _, Cell = ...
local F = Cell.funcs

-- stolen from elvui
local hiddenParent = CreateFrame("Frame", nil, _G.UIParent)
hiddenParent:SetAllPoints()
hiddenParent:Hide()

local function HideFrame(frame)
    if not frame then return end

    frame:UnregisterAllEvents()
    frame:Hide()
    frame:SetParent(hiddenParent)

    local health = frame.healthBar or frame.healthbar
    if health then
        health:UnregisterAllEvents()
    end

    local power = frame.manabar
    if power then
        power:UnregisterAllEvents()
    end

    local spell = frame.castBar or frame.spellbar
    if spell then
        spell:UnregisterAllEvents()
    end

    local altpowerbar = frame.powerBarAlt
    if altpowerbar then
        altpowerbar:UnregisterAllEvents()
    end

    local buffFrame = frame.BuffFrame
    if buffFrame then
        buffFrame:UnregisterAllEvents()
    end

    local petFrame = frame.PetFrame
    if petFrame then
        petFrame:UnregisterAllEvents()
    end
end

-- MoP rebuilds compact parties and raids inside the same container.
-- Filter its parent so Blizzard can still show and hide the container itself.
local compactParent
local function FilterCompactFrames(visibility)
    local container = _G.CompactRaidFrameContainer
    if not container then return end

    compactParent = CreateFrame("Frame", nil, container:GetParent(), "SecureFrameTemplate")
    compactParent:SetAllPoints()
    RegisterAttributeDriver(compactParent, "state-visibility", visibility)
    container:SetParent(compactParent)
end

function F.HideBlizzardParty()
    for i = 1, 4 do
        HideFrame(_G["PartyMemberFrame"..i])
    end
    HideFrame(_G.PartyMemberBackground)

    if not CellDB["general"]["hideBlizzardRaid"] then
        FilterCompactFrames("[group:raid] show; hide")
    end
end

function F.HideBlizzardRaid()
    if not CellDB["general"]["hideBlizzardParty"] then
        FilterCompactFrames("[group:raid] hide; [group:party] show; hide")
    elseif _G.CompactRaidFrameContainer then
        _G.CompactRaidFrameContainer:UnregisterAllEvents()
        _G.CompactRaidFrameContainer:SetParent(hiddenParent)
    end
end

function F.HideBlizzardRaidManager()
    local manager = _G.CompactRaidFrameManager
    if not manager then return end

    -- The manager also controls the visibility of the compact unit frames.
    local frames = compactParent or _G.CompactRaidFrameContainer
    if not frames or frames:GetParent() == hiddenParent then
        manager:UnregisterAllEvents()
    elseif frames:GetParent() == manager then
        frames:SetParent(_G.UIParent)
    end
    manager:SetParent(hiddenParent)
end
