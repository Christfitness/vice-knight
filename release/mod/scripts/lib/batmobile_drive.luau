-- How strongly the Batmobile pulls, on top of its 4x4 data. Only our cars are touched.
-- Each of these calls makes the loader look through the game's memory and holds up the frame for about 20 ms. So it is done once for a car,
-- when he walks up to it, one call in a frame, and it stays until the mode is changed or the script ends.
-- drive.mode: 0 = as the car's data say (the stock truck's drive), 1 = strong, 2 = sport
-- A car with armour = true in batmobile_cars.luau also gets no visible dents: one call, once for a car as well. Glass, wheels and engine stay as they are.
-- batmobile.luau calls step() every tick and off() at the end.

local P = {}
P.set = {
    MODE = 1,                           -- without the menu
    AGAIN = 120.0,                      -- seconds without him near it: then it is set once more, the game may have put the car away in the meantime
}
-- power: extra pull, 0.35 = 35 % more. top: per cent more top speed (it makes every gear longer and adds the same share of pull)
local MODES = {
    [0] = { name = "stock truck" },
    [1] = { name = "strong", power = 0.35 },
    [2] = { name = "sport", power = 0.60, top = 12.0 },
}
local FIELDS = { { "power", "fCheatPowerIncrease", "drive_power" }, { "top", "fTopSpeedModifierPct", "drive_top" } }

function P.new(B)
    local M, game, first = {}, B.game, B.first
    local cars, jobs, told, near_for = {}, {}, {}, 0.0           -- cars: handle > { mode, seen, fields that are set }

    local function wanted()
        local v = B.menu and B.menu["drive.mode"]
        if type(v) ~= "number" then v = P.set.MODE end
        return MODES[v] and v or 1
    end
    local function job(car, f, v) jobs[#jobs + 1] = { car = car, f = f, v = v } end
    local function undo(car)                                     -- in the next frames
        local c = cars[car]
        if c then for _, f in ipairs(FIELDS) do if c.set[f[1]] then job(car, f) end end end
        if c and c.armour then jobs[#jobs + 1] = { car = car, dents = true } end
        cars[car] = nil
    end
    local function run(j)
        if not B.real(j.car) then return end
        if j.dents ~= nil then                                   -- false = it can't be dented any more, true = as the game has it
            if first("no_dents") then
                game("VEHICLE::SET_VEHICLE_CAN_BE_VISIBLY_DAMAGED", "h,b->", j.car, j.dents)
                if not j.dents and told.dents ~= j.car then told.dents = j.car; B.log("drive: this car takes no visible dents") end
            end
            return
        end
        if j.v == nil then game("VISE::_RESET_VEHICLE_HANDLING_FIELD", "h,u32->b", j.car, vise.joaat(j.f[2])); return end
        if not first(j.f[3]) then return end
        local ok = game("VISE::_SET_VEHICLE_HANDLING_F32", "h,u32,f32->b", j.car, vise.joaat(j.f[2]), j.v)
        local mode = cars[j.car] and cars[j.car].mode
        if mode and told[j.f[1] .. mode] ~= j.car then
            told[j.f[1] .. mode] = j.car
            B.log("drive: " .. MODES[mode].name .. " (" .. j.f[1] .. " +" .. string.format("%.2f", j.v) .. (ok == true and "" or " REFUSED") .. ")")
        end
    end
    function M.step()
        if #jobs > 0 then
            if not B.busy then run(table.remove(jobs, 1)) end        -- never in the middle of a way in or out
            return
        end
        local car = B.driving and B.car or not B.busy and B.near or nil
        if not car then near_for = 0.0; return end
        near_for = near_for + B.dt
        local want, c = wanted(), cars[car]
        if c and c.mode == want and B.now - c.seen < P.set.AGAIN then c.seen = B.now; return end
        if B.busy or not B.driving and near_for < 0.3 then return end
        if c and c.mode ~= want then undo(car) end
        c = { mode = want, seen = B.now, set = {} }
        for _, f in ipairs(FIELDS) do local v = MODES[want][f[1]]; if v then c.set[f[1]] = true; job(car, f, v) end end
        local kind = B.kind_of and B.kind_of(car)
        if kind and kind.armour then c.armour = true; jobs[#jobs + 1] = { car = car, dents = false } end
        cars[car] = c
        for h in pairs(cars) do if not B.there(h) then cars[h] = nil end end
    end
    function M.off(why)
        if why == "another car" then return end                  -- that one is taken away in a moment, the others keep theirs
        jobs = {}
        for car in pairs(cars) do undo(car) end
        if why == "script reload" then for _, j in ipairs(jobs) do run(j) end; jobs = {} end      -- there is no next frame
    end
    return M
end

return P
