-- test copy: press Confirm on a visible dialog
for _, m in ipairs(FindAllOf("FS_Modal_C") or {}) do pcall(function()
    if m:IsVisible() and m.ConfirmButton:IsVisible() then
        log("confirm")
        m["BndEvt__FS_Modal_ConfirmButton_K2Node_ComponentBoundEvent_1_CommonButtonBaseClicked__DelegateSignature"](m, m.ConfirmButton)
    end
end) end
