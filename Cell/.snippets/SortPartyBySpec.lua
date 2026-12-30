-------------------------------------------------
-- 2023-07-15 08:30:57 GMT+8
-- PARTY ONLY
-- sort units by SPEC_PRIORITY ↓↓↓
-- slash command (not in combat): /csort
-- re-sort after roster or layout changes
-- reload to restore

-- 仅小队
-- 将单位按专精优先级排序 ↓↓↓
-- 斜杠命令（非战斗中）：/csort, /px
-- 队伍或布局变化后重新执行排序
-- 重载界面以恢复
-------------------------------------------------

local SPEC_PRIORITY = {
    -- Tank
    250, -- Death Knight - Blood 鲜血
    104, -- Druid - Guardian 守护
    268, -- Monk - Brewmaster 酒仙
    66, -- Paladin - Protection 防护
    73, -- Warrior - Protection 防护

    -- Healer
    105, -- Druid - Restoration 恢复
    270, -- Monk - Mistweaver 织雾
    65, -- Paladin - Holy 神圣
    256, -- Priest - Discipline 戒律
    257, -- Priest - Holy 神圣
    264, -- Shaman - Restoration 恢复


    -- Melee
    251, -- Death Knight - Frost 冰霜
    252, -- Death Knight - Unholy 邪恶
    103, -- Druid - Feral 野性
    269, -- Monk - Windwalker 踏风
    70, -- Paladin - Retribution 惩戒
    259, -- Rogue - Assassination 奇袭
    260, -- Rogue - Combat 狂徒
    261, -- Rogue - Subtlety 敏锐
    263, -- Shaman - Enhancement 增强
    71, -- Warrior - Arms 武器
    72, -- Warrior - Fury 狂怒

    -- Ranged
    253, -- Hunter - Beast Mastery 野兽控制
    254, -- Hunter - Marksmanship 射击
    255, -- Hunter - Survival 生存
    102, -- Druid - Balance 平衡
    62, -- Mage - Arcane 奥术
    63, -- Mage - Fire 火焰
    64, -- Mage - Frost 冰霜
    258, -- Priest - Shadow 暗影
    262, -- Shaman - Elemental 元素
    265, -- Warlock - Affliction 痛苦
    266, -- Warlock - Demonology 恶魔
    267, -- Warlock - Destruction 毁灭
}

-------------------------------------------------
-- Other players may have no cached inspection data. Do not start inspections.
local function GetPriority(unit)
    local specID
    if UnitIsUnit(unit, "player") then
        specID = Cell.vars.playerSpecID
    else
        specID = GetInspectSpecialization(unit)
    end
    for i, id in ipairs(SPEC_PRIORITY) do
        if specID == id then return i end
    end
    return 999
end

local F = Cell.funcs

local nameList = {}
local nameToPriority = {}

SLASH_CELLSORT1 = "/csort"
SLASH_CELLSORT2 = "/px"
function SlashCmdList.CELLSORT()
    if InCombatLockdown() or IsInRaid() then return end

    wipe(nameList)
    wipe(nameToPriority)

    for unit in F.IterateGroupMembers() do
        local name = UnitName(unit)
        if not UnitExists(unit) or not UnitGUID(unit) or not name or name == UNKNOWNOBJECT then return end
        tinsert(nameList, name)

        nameToPriority[name] = GetPriority(unit)
    end

    sort(nameList, function(a, b)
        if nameToPriority[a] ~= nameToPriority[b] then
            return nameToPriority[a] < nameToPriority[b]
        else
            return a < b
        end
    end)

    local wasShown = CellPartyFrameHeader:IsShown()
    if wasShown then CellPartyFrameHeader:Hide() end
    CellPartyFrameHeader:SetAttribute("groupFilter", nil)
    CellPartyFrameHeader:SetAttribute("groupingOrder", "")
    CellPartyFrameHeader:SetAttribute("groupBy", nil)
    CellPartyFrameHeader:SetAttribute("nameList", F.TableToString(nameList, ","))
    CellPartyFrameHeader:SetAttribute("sortMethod", "INDEX")
    if wasShown then CellPartyFrameHeader:Show() end
    F.Print("re-sorted.")
end
