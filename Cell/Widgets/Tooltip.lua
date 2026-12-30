local _, Cell = ...
local F = Cell.funcs
local P = Cell.pixelPerfectFuncs

-----------------------------------------
-- Tooltip
-----------------------------------------
local function CreateTooltip(name, hasIcon)
    local tooltip = CreateFrame("GameTooltip", name, CellParent, "CellTooltipTemplate")
    tooltip:SetBackdrop({bgFile = Cell.vars.whiteTexture, edgeFile = Cell.vars.whiteTexture, edgeSize = 1})
    tooltip:SetBackdropColor(0.1, 0.1, 0.1, 0.9)
    tooltip:SetBackdropBorderColor(Cell.GetAccentColorRGB())
    tooltip:SetOwner(CellParent, "ANCHOR_NONE")

    if hasIcon then
        local iconBG = tooltip:CreateTexture(nil, "BACKGROUND")
        tooltip.iconBG = iconBG
        iconBG:SetSize(35, 35)
        iconBG:SetPoint("TOPRIGHT", tooltip, "TOPLEFT", -1, 0)
        iconBG:SetTexture(Cell.GetAccentColorRGB())
        iconBG:Hide()

        local icon = tooltip:CreateTexture(nil, "ARTWORK")
        tooltip.icon = icon
        P.Point(icon, "TOPLEFT", iconBG, 1, -1)
        P.Point(icon, "BOTTOMRIGHT", iconBG, -1, 1)
        icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        icon:Hide()

        local setSpellByID = tooltip.SetSpellByID
        function tooltip:SetSpellByID(id, tex)
            local result = setSpellByID(self, id or 0)
            if tex then
                iconBG:Show()
                icon:SetTexture(tex)
                icon:Show()
            else
                iconBG:Hide()
                icon:Hide()
            end
            return result
        end
    end

    tooltip:SetScript("OnTooltipCleared", function()
        -- reset border color
        tooltip:SetBackdropBorderColor(Cell.GetAccentColorRGB())
    end)

    -- tooltip:SetScript("OnTooltipSetItem", function()
    --     -- color border with item quality color
    --     tooltip:SetBackdropBorderColor(_G[name.."TextLeft1"]:GetTextColor())
    -- end)

    tooltip:SetScript("OnHide", function()
        -- SetX with invalid data may or may not clear the tooltip's contents.
        tooltip:ClearLines()

        if hasIcon then
            tooltip.iconBG:Hide()
            tooltip.icon:Hide()
        end
    end)

    function tooltip:UpdatePixelPerfect()
        tooltip:SetBackdrop({bgFile = Cell.vars.whiteTexture, edgeFile = Cell.vars.whiteTexture, edgeSize = P.Scale(1)})
        tooltip:SetBackdropColor(0.1, 0.1, 0.1, 0.9)
        tooltip:SetBackdropBorderColor(Cell.GetAccentColorRGB())
        if hasIcon then
            P.Repoint(tooltip.icon)
            tooltip.iconBG:SetTexture(Cell.GetAccentColorRGB())
        end
    end
end

CreateTooltip("CellTooltip")
CreateTooltip("CellSpellTooltip", true)
-- CreateTooltip("CellScanningTooltip")

-- MoP has no ANCHOR_CURSOR_LEFT.
local cursorAnchor = CreateFrame("Frame", nil, UIParent)
cursorAnchor:SetSize(1, 1)
cursorAnchor:EnableMouse(false)
cursorAnchor:Hide()
local function UpdateCursorAnchor(self)
    local scale = UIParent:GetEffectiveScale()
    local x, y = GetCursorPosition()
    self:ClearAllPoints()
    self:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", x / scale, y / scale)
end
cursorAnchor:SetScript("OnUpdate", UpdateCursorAnchor)

GameTooltip:HookScript("OnHide", function()
    cursorAnchor:Hide()
end)

function F.ShowSpellTooltips(tooltip, spellID)
    tooltip:SetSpellByID(spellID)
    tooltip:Show()
end

local function ShowTooltip(anchor, unit, aura, filter)
    cursorAnchor:Hide()
    local settings = CellDB["general"]["tooltipsPosition"]
    local position = settings[2]
    if position == "Default" then
        GameTooltip_SetDefaultAnchor(GameTooltip, anchor)
    elseif position == "Cell" then
        GameTooltip:SetOwner(Cell.frames.mainFrame, "ANCHOR_NONE")
        GameTooltip:SetPoint(settings[1], Cell.frames.mainFrame, settings[3], settings[4], settings[5])
    elseif position == "Unit Button" then
        GameTooltip:SetOwner(anchor, "ANCHOR_NONE")
        GameTooltip:SetPoint(settings[1], anchor, settings[3], settings[4], settings[5])
    elseif position == "Cursor" then
        GameTooltip:SetOwner(anchor, "ANCHOR_CURSOR")
    elseif position == "Cursor Left" then
        UpdateCursorAnchor(cursorAnchor)
        GameTooltip:SetOwner(anchor, "ANCHOR_NONE")
        GameTooltip:ClearAllPoints()
        GameTooltip:SetPoint("BOTTOMRIGHT", cursorAnchor, "BOTTOMLEFT", settings[4], settings[5])
    elseif position == "Cursor Right" then
        GameTooltip:SetOwner(anchor, "ANCHOR_CURSOR_RIGHT", settings[4], settings[5])
    end

    if aura then
        GameTooltip:SetUnitAura(unit, aura, filter)
    else
        GameTooltip:SetUnit(unit)
    end
    if position == "Cursor Left" and GameTooltip:IsShown() then
        cursorAnchor:Show()
    end
end

local function TooltipsEnabled(tooltipType)
    local general = CellDB["general"]
    return general["enableTooltips"] and not (tooltipType == "unit" and general["hideTooltipsInCombat"] and InCombatLockdown())
end

-- The client can fade the previous mouseover after OnEnter. Show only the latest unit.
local pendingButton, pendingUnit, pendingOwner
local function ShowUnitTooltip()
    local button, unit, owner = pendingButton, pendingUnit, pendingOwner
    pendingButton, pendingUnit, pendingOwner = nil, nil, nil
    if not unit or not TooltipsEnabled("unit") then return end
    if GetMouseFocus() ~= button or not button:IsVisible() or button.states.displayedUnit ~= unit then return end
    if GameTooltip:IsShown() and GameTooltip:GetOwner() ~= owner then return end
    ShowTooltip(button, unit)
end

function F.ShowTooltips(anchor, tooltipType, unit, aura, filter)
    if not unit or not TooltipsEnabled(tooltipType) then return end

    if tooltipType == "unit" then
        if not pendingButton then F.RunNextFrame(ShowUnitTooltip) end
        pendingButton, pendingUnit, pendingOwner = anchor, unit, GameTooltip:GetOwner()
    elseif (tooltipType == "spell" or tooltipType == "aura") and aura then
        pendingUnit = nil
        ShowTooltip(anchor, unit, aura, filter)
    end
end
