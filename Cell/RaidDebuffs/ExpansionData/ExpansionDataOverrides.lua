---------------------------------------------------------------------
-- File: ExpansionDataOverrides.lua
-- Author: enderneko (enderneko-dev@outlook.com)
-- Created : 2025-03-31 16:35 +08:00
-- Modified: 2025-12-26 12:19 +08:00
---------------------------------------------------------------------

-- The journal can omit encounters for the current difficulty or faction.
-- Insert only missing IDs, in journal order.
Cell_ExpansionData.instanceBossOverrides = {
    [63] = {{6, 95}}, -- Vanessa VanCleef
    [72] = {{5, 168}}, -- Sinestra
    [239] = {{2, 468}}, -- The Lost Dwarves
    [250] = {{3, 536}}, -- Yor
    [252] = {{2, 542}}, -- Anzu
    [259] = {{2, 728}}, -- Blood Guard Porung
    [271] = {{4, 583}}, -- Amanitar
    [274] = {{4, 595}}, -- Eck the Ferocious
    [281] = {{1, 617}, {2, 833}}, -- Commander Stoutbeard and Commander Kolurg
    [362] = {{13, 831}}, -- Ra-den
}

-- Journal encounter ID -> existing Cell key for saved debuffs and sharing.
Cell_ExpansionData.bossIds = {
    [435] = 1141, -- Amnennar the Coldbringer
    [442] = 901, -- Charlga Razorflank
    [634] = 834, -- Grand Champions
    [881] = 868, -- Galakras
}
