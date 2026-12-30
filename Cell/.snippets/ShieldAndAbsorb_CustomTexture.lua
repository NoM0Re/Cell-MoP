-- 2024-05-18 02:24:31 GMT+8
Cell.funcs.IterateAllUnitButtons(function(b)
    -- current health bar texture / 当前血条材质: Cell.vars.texture
    -- default health bar texture / 默认血条材质: "Interface\\AddOns\\Cell\\Media\\statusbar.tga"

    -- shield texture / 护盾材质
    -- default/默认: "Interface\\AddOns\\Cell\\Media\\shield.tga"
    b.widgets.shieldBar:SetTexture("Interface\\AddOns\\Cell\\Media\\shield.tga", true, true)
    b.widgets.shieldBarR:SetTexture("Interface\\AddOns\\Cell\\Media\\shield.tga", true, true)

    -- heal absorb texture / 治疗吸收材质
    -- default/默认: "Interface\\AddOns\\Cell\\Media\\shield.tga"
    if b.widgets.absorbsBar then
        b.widgets.absorbsBar:SetTexture("Interface\\AddOns\\Cell\\Media\\shield.tga", true, true)
    end
end)
