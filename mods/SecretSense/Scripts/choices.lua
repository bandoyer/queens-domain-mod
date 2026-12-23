-- The legend's on/off choices, kept in choices.txt next to the scripts.
local C = {}

function C.load(path, defaults)
    local on = {}
    for kind, v in pairs(defaults) do on[kind] = v end
    local f = io.open(path, "r")
    if not f then return on end
    for line in f:lines() do
        local kind, v = line:match("^(%w+)=(%w+)")
        if on[kind] ~= nil then on[kind] = v == "on" end
    end
    f:close()
    return on
end

function C.save(path, on)
    local f = io.open(path, "w")
    if not f then return false end
    for kind, v in pairs(on) do f:write(kind, "=", v and "on" or "off", "\n") end
    f:close()
    return true
end

return C
