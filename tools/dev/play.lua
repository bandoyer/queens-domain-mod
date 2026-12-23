-- test copy: choose the first save on the title screen, as a click would
for _, w in ipairs(FindAllOf("TitleScreenUI_C") or {}) do
    if w:IsInViewport() then
        local s = w.SaveSlotWidget_0
        s["BndEvt__SaveSlotWidget_FS_Button_K2Node_ComponentBoundEvent_0_CommonButtonBaseClicked__DelegateSignature"](s, s.FS_Button)
        log("chose slot")
    end
end
