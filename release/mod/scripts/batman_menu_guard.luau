-- A guard for batman_menu.luau: while that menu is open he can't jump. If the menu script ever stops in that moment, this puts it back.
-- It does nothing else. It belongs to batman_menu.luau; to remove both, delete both.
local last, what, clock = nil, nil, 0.0
local function game(name, sig, ...) local fine, r = pcall(vise.native.call, name, sig, ...); return fine and r or nil end
if vise.events and vise.events.on then
    vise.events.on("batman:block", function(p)
        if type(p) == "table" and p.on == true then last, what = clock, p else last, what = nil, nil end
    end)
end
vise.on_tick(function(raw)
    clock = clock + math.clamp(raw > 0 and raw or 1 / 60, 0.001, 0.1)
    if not last or clock - last < 2.0 or not vise.native.available() then return end      -- the menu says it twice a second
    local ped = game("PLAYER::PLAYER_PED_ID", "->h")
    if not ped or not vise.native.handle_valid(ped) then return end
    if what.jump then game("PED::SET_PED_CONFIG_FLAG", "h,i32,b->", ped, 527, false) end
    if what.climb then game("PED::SET_PED_CONFIG_FLAG", "h,i32,b->", ped, 528, false) end
    if what.control then game("PLAYER::SET_PLAYER_CONTROL", "i32,i32,i32->", 0, 1, 0) end
    last, what = nil, nil
    vise.log("[vice-knight] guard: the menu fell silent, jump and control are back")
end)
vise.log("[vice-knight] guard loaded")
