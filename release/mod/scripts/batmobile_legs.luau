-- His legs lie forward in the low seat of the 1989 car, for as long as he sits in it. It belongs in scripts, beside batmobile.luau, that tells it when.
-- A script of its own, because each script has one weight for all the joints it leads: so the legs can stay where they are while his upper body settles into the game's own seat.

local EVENT = "batmobile:legs"
local rows, told, soft, at, w, on, bad = nil, -9.0, 0.0, 0.0, 0.0, false, 0
do
    local fine, door = pcall(require, "batmobile_door")
    if fine and type(door) == "table" and door.LEGS then
        rows = {}
        for name, q in pairs(door.LEGS) do rows[name] = { rot = { x = q[1], y = q[2], z = q[3], w = q[4] } } end
    end
end
local clock = vise.time.clock
if not rows or not vise.events or not vise.events.on then return end
vise.events.on(EVENT, function(p) if type(p) == "table" then told = p.on == true and clock() or -9.0; soft = tonumber(p.soft) or 0.0 end end)
vise.events.on("batmobile:legs_who", function() vise.events.emit("batmobile:legs_here", { on = true }) end)
local opt = { weight = 1.0, ttl_ms = 300 }
vise.on_tick(function(dt)
    dt = math.clamp(dt or 0.016, 0.001, 0.1)
    if clock() - told > 0.12 or bad > 3 then
        if on then on, w = false, 0.0; pcall(vise.anim.pose.clear_all) end
        return
    end
    local fine, ped = pcall(vise.native.call, "PLAYER::PLAYER_PED_ID", "->h")
    if not fine or not ped or not vise.native.handle_valid(ped) then return end
    w = soft <= 0.0 and 1.0 or math.min(1.0, w + dt / soft)
    opt.weight = math.max(0.02, w * w * (3.0 - 2.0 * w))
    local done, ok = pcall(vise.anim.pose.set_many, ped, rows, opt)
    if done and ok ~= false then on = true else bad = bad + 1 end
end)
vise.on_unload(function() if on then pcall(vise.anim.pose.clear_all) end end)
