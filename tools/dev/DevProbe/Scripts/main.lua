-- test copy only: confirm the load dialog, then run whatever is in cmd.lua (a live console)
UEHelpers = require("UEHelpers")
function log(s) print("[DevProbe] " .. tostring(s) .. "\n") end
local DIR = debug.getinfo(1, "S").source:match("^@(.*)[/\\]") .. "/"
local confirmed, last = false, ""
LoopInGameThreadWithDelay(500, function() local ok, e = pcall(function()
    if not confirmed then
        for _, m in ipairs(FindAllOf("FS_Modal_C") or {}) do
            if m:IsValid() and not m:GetFullName():find("Default__", 1, true) then
                local ok3, on = pcall(function() return m.ConfirmButton:IsVisible() and m:IsVisible() and m:HasUserFocusedDescendants(UEHelpers.GetPlayerController()) end)
                if ok3 and on == true then confirmed = true; log("confirm")
                    m["BndEvt__FS_Modal_ConfirmButton_K2Node_ComponentBoundEvent_1_CommonButtonBaseClicked__DelegateSignature"](m, m.ConfirmButton) end
            end end end
    local f = io.open(DIR .. "cmd.lua", "r"); if not f then return end
    local src = f:read("a"); f:close()
    if src == last then return end
    last = src
    local fn, err = load(src, "cmd"); if not fn then log("syntax " .. err) return end
    local r = table.pack(pcall(fn)); log((r[1] and "done " or "ERR ") .. tostring(r[2]))
end) if not ok then log("err " .. tostring(e)) end end)
log("console " .. DIR)
