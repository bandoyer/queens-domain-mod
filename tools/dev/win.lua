local g = StaticFindObject("/Script/Engine.Default__GameUserSettings"):GetGameUserSettings()
log("mode "..tostring(g:GetFullscreenMode()))
g:SetFullscreenMode(2); g:SetScreenResolution({X=1600,Y=900}); g:ApplyResolutionSettings(false)
UEHelpers.GetPlayer().bCanBeDamaged = false
