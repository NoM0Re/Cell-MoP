-- Brewmaster Stagger grows inward from the selected edge of the player's health bar.
-- In Cell > About > Code Snippets, enable AutoRun for only one Stagger snippet.
-- Reload the UI after changing the settings or switching snippets.
local config = {
    side = "RIGHT", -- "LEFT" or "RIGHT"
    alpha = 1, -- 0 to 1, e.g. 0.65 for a translucent bar
    colors = { -- RGB from 0 to 1, using the MoP Stagger colors by default
        {0.52, 1, 0.52}, -- light
        {1, 0.98, 0.72}, -- moderate
        {1, 0.42, 0.42}, -- heavy
    },
    showText = false, -- e.g. 235, 25k or 25.4k
    textColor = nil, -- nil follows the bar color, or use a fixed RGB like {1, 1, 1}
    textAlpha = 1, -- set to nil to follow the bar alpha
}

local F, P = Cell.funcs, Cell.pixelPerfectFuncs
if F.UnitClassBase("player") ~= "MONK" or Cell.snippetVars.monkStagger then return end

local left = config.side == "LEFT"
local topPoint = left and "TOPLEFT" or "TOPRIGHT"
local bottomPoint = left and "BOTTOMLEFT" or "BOTTOMRIGHT"
local driver = CreateFrame("Frame", nil, CellParent)
Cell.snippetVars.monkStagger = driver
local active
local elapsed = 0

local function CreateBar(widgets)
    -- Shields start at ARTWORK -5 on the same frame.
    local bar = widgets.midLevelFrame:CreateTexture(nil, "ARTWORK", nil, -6)
    bar:SetTexture(Cell.vars.whiteTexture)
    if config.showText then
        bar.text = widgets.highLevelFrame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmallOutline")
        bar.text:SetPoint(topPoint, bar, topPoint, P.Scale(left and 2 or -2), -P.Scale(2))
    end
    widgets.monkStagger = bar
    return bar
end

local function Clear()
    if active then
        if active.text then active.text:Hide() end
        active:Hide()
        active = nil
    end
end

local function Update(self, dt)
    elapsed = elapsed + dt
    if elapsed < 0.1 then return end
    elapsed = 0

    local amount = UnitStagger("player") or 0
    if amount <= 0 or UnitHasVehiclePlayerFrameUI("player") then return Clear() end
    local maximum = UnitHealthMax("player")
    local b = F.GetUnitButtonByGUID(UnitGUID("player"))
    if not b or not b:IsVisible() or maximum <= 0 then return Clear() end
    local unit = b.states.displayedUnit
    if not unit or not UnitIsUnit(unit, "player") then return Clear() end

    local widgets = b.widgets
    local health = widgets.healthBar
    local shield, absorb = widgets.overShieldGlow, widgets.overAbsorbGlow
    local insetLeft, insetRight, top, bottom = 0, 0, 0, 0
    if b.orientation == "horizontal" then
        if absorb and absorb:IsShown() then insetLeft = absorb:GetWidth() end
        if shield and shield:IsShown() then insetRight = shield:GetWidth() end
    else
        if shield and shield:IsShown() then top = shield:GetHeight() end
        if absorb and absorb:IsShown() then bottom = absorb:GetHeight() end
    end
    local available = health:GetWidth() - insetLeft - insetRight
    if available <= 0 or health:GetHeight() <= top + bottom then return Clear() end
    local x = left and insetLeft or -insetRight
    local fraction = math.min(1, amount / maximum)
    local width = math.min(available, math.max(P.Scale(1), available * fraction))
    local bar = widgets.monkStagger or CreateBar(widgets)
    if active ~= bar then
        Clear()
        active = bar
    end
    if bar.xOffset ~= x or bar.topInset ~= top or bar.bottomInset ~= bottom then
        bar:ClearAllPoints()
        bar:SetPoint(topPoint, health, topPoint, x, -top)
        bar:SetPoint(bottomPoint, health, bottomPoint, x, bottom)
        bar.xOffset, bar.topInset, bar.bottomInset = x, top, bottom
    end
    if bar.lastWidth ~= width then
        bar:SetWidth(width)
        bar.lastWidth = width
    end

    local level = fraction >= STAGGER_RED_TRANSITION and 3 or fraction > STAGGER_YELLOW_TRANSITION and 2 or 1
    if bar.level ~= level then
        local color = config.colors[level]
        bar:SetVertexColor(color[1], color[2], color[3], config.alpha)
        if bar.text then
            local text = config.textColor or color
            bar.text:SetTextColor(text[1], text[2], text[3], config.textAlpha or config.alpha)
        end
        bar.level = level
    end
    if not bar:IsShown() then bar:Show() end
    if bar.text then
        if bar.lastAmount ~= amount then
            bar.text:SetText(amount >= 1000 and (F.Round(amount / 100) / 10) .. "k" or amount)
            bar.lastAmount = amount
        end
        if not bar.text:IsShown() then bar.text:Show() end
    end
end

local function CheckSpec()
    local spec = GetSpecialization()
    if spec and GetSpecializationInfo(spec) == 268 then
        driver:SetScript("OnUpdate", Update)
    else
        driver:SetScript("OnUpdate", nil)
        Clear()
    end
end

driver:RegisterEvent("PLAYER_ENTERING_WORLD")
driver:RegisterEvent("PLAYER_SPECIALIZATION_CHANGED")
driver:SetScript("OnEvent", CheckSpec)
CheckSpec()
