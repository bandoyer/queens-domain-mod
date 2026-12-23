local D = dofile([[Z:\home\dlb\Work\queens-domain-mod\mods\SecretSense\Scripts\data.lua]])
local function hx(g) return string.format("%08X%08X%08X%08X",g.A&0xFFFFFFFF,g.B&0xFFFFFFFF,g.C&0xFFFFFFFF,g.D&0xFFFFFFFF) end
local got={}; for _, s in ipairs(FindAllOf("FS_SaveSlot_C") or {}) do if not s:GetFullName():find("Default__") then s.SavableActorStates:ForEach(function(k,v) got[hx(k:get())]=v:get() end) end end
local vis={}; for _, s in ipairs(FindAllOf("LevelStreaming") or {}) do pcall(function() if s:IsLevelVisible() then vis[s:GetWorldAssetPackageFName():ToString():match("[^/]+$")]=true end end) end
local live,n={},0
for _, a in ipairs(FindAllOf("SavableActor_C") or {}) do pcall(function() if a:IsValid() then local gs=a.GUIDs; for i=1,#gs do live[hx(gs[i])]=a end; n=n+1 end end) end
log("live savable actors "..n)
local R={}
local ex={}
for _, f in ipairs(D.finds) do if vis[f.m] then
  local c=false; for _,g in ipairs(f.g) do if got[g] and got[g]~=0 then c=true end end
  local a; for _,g in ipairs(f.g) do a=a or live[g] end
  local inside = f.i and "in" or ""
  local st = a and (a.bHidden and "hidden" or "shown") or "absent"
  local pos=""
  if a then local l=a:K2_GetActorLocation(); local d=math.sqrt((l.X-f.x)^2+(l.Y-f.y)^2+(l.Z-f.z)^2); if d>300 then pos=" moved" end end
  local k=f.k..inside.." "..(c and "collected" or "left").." "..st..pos
  R[k]=(R[k] or 0)+1; if a and not ex[k] then ex[k]=a:GetFullName() end
end end
local ks={}; for k in pairs(R) do ks[#ks+1]=k end; table.sort(ks); for _,k in ipairs(ks) do log(k.." "..R[k].."   "..(ex[k] or ""):sub(1,130)) end
