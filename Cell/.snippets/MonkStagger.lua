-- Optional Brewmaster stagger strip on the player's Cell health bar.
local F = Cell.funcs
if F.UnitClassBase("player") ~= "MONK" or Cell.snippetVars.monkStagger then return end

local driver = CreateFrame("Frame", nil, CellParent)
Cell.snippetVars.monkStagger = driver
local previous
local elapsed = 0

local function Update(self, dt)
    elapsed = elapsed + dt
    if elapsed < 0.1 then return end
    elapsed = 0

    local amount = UnitStagger("player") or 0
    local maximum = UnitHealthMax("player")
    local b = amount > 0 and maximum > 0 and F.GetUnitButtonByGUID(UnitGUID("player"))
    if b and (not b.states.displayedUnit or not UnitIsUnit(b.states.displayedUnit, "player")) then
        b = nil
    end
    if previous and previous ~= b then previous.widgets.monkStagger:Hide() end
    previous = b
    if not b then return end

    local bar = b.widgets.healthBar
    local strip = b.widgets.monkStagger
    if not strip then
        strip = b.widgets.indicatorFrame:CreateTexture(nil, "OVERLAY")
        strip:SetPoint("BOTTOMLEFT", bar)
        strip:SetHeight(3)
        b.widgets.monkStagger = strip
    end
    local percent = amount / maximum
    local level = percent >= STAGGER_RED_TRANSITION and 3 or percent >= STAGGER_YELLOW_TRANSITION and 2 or 1
    local color = PowerBarColor.STAGGER[level]
    strip:SetTexture(color.r, color.g, color.b, 1)
    strip:SetWidth(math.min(1, percent) * bar:GetWidth())
    strip:Show()
end

local function CheckSpec()
    local spec = GetSpecialization()
    if spec and GetSpecializationInfo(spec) == 268 then
        driver:SetScript("OnUpdate", Update)
    else
        driver:SetScript("OnUpdate", nil)
        if previous then previous.widgets.monkStagger:Hide() end
        previous = nil
    end
end

driver:RegisterEvent("PLAYER_ENTERING_WORLD")
driver:RegisterEvent("PLAYER_SPECIALIZATION_CHANGED")
driver:SetScript("OnEvent", CheckSpec)
CheckSpec()
