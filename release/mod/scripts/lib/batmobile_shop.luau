-- Writes one line to vise.log each time he takes the wheel of a car, any car: what the game says about it.
-- To compare the Batmobile with a car that Moses takes. Reads only, changes nothing.
-- In batmobile.luau: local shop = require("batmobile_shop").new(B), then every tick shop.step(the car he uses, or nil)

local P = {}
P.set = {
    LOG = 1,            -- 0 = write nothing
    GARAGE = 0,         -- 1 = also say when a workshop's garage opens. VISE then hooks a function of the game, so leave it at 0 unless it is needed
}
local PAUSE = 3.0       -- a call that was never used before gets this long alone: if the game closes, exactly that one stays off next time

local function yes(v) if v == nil then return "?" end; return v == true and "yes" or "no" end

function P.new(B)
    local M, game, first = {}, B.game, B.first
    local car, at, wait, got, done = nil, 0, 0.0, {}, false

    local function size(_, model)
        local a, b = buffer.create(32), buffer.create(32)
        game("MISC::GET_MODEL_DIMENSIONS", "u64,buf,buf->", model, a, b)
        local d = {}
        for i = 0, 2 do d[i] = buffer.readf32(b, i * 4) - buffer.readf32(a, i * 4) end
        if not (d[0] > 0.1 and d[0] < 60.0 and d[1] > 0.1 and d[1] < 60.0) then return "?" end
        return string.format("%.2f long, %.2f wide, %.2f high, lowest point %.2f", d[1], d[0], d[2], buffer.readf32(a, 8))
    end
    local ask = {
        { "shop_size", "size", size },
        { "shop_big", "big", function(h) return yes(game("VEHICLE::IS_BIG_VEHICLE", "h->b", h)) end },
        { "shop_large1", "large (first list)", function(_, m) return yes(game("VEHICLE::_IS_LARGE_VEHICLE_MODEL_PRIMARY", "u64->b", m)) end },
        { "shop_large2", "large (second list)", function(_, m) return yes(game("VEHICLE::_IS_LARGE_VEHICLE_MODEL_SECONDARY", "u64->b", m)) end },
        { "shop_stolen", "stolen", function(h) return yes(game("VEHICLE::IS_VEHICLE_STOLEN", "h->b", h)) end },
        { "shop_held", "held by a script", function(h) return yes(game("ENTITY::IS_ENTITY_A_MISSION_ENTITY", "h->b", h)) end },
        { "shop_class", "class", function(h) return tostring(game("VEHICLE::GET_VEHICLE_CLASS", "h->u32", h)) end },
        { "shop_type", "type", function(_, m) return tostring(game("VEHICLE::_GET_VEHICLE_TYPE_CLASS_OF_MODEL", "u64->u32", m)) end },
    }
    local function say(model)
        if done or #got == 0 then return end
        done = true
        B.log("car check: " .. (B.ours(car) and "the Batmobile" or "another car") .. " " .. tostring(model) .. ": " .. table.concat(got, "; ") .. (at < #ask and " (left before the rest was asked)" or ""))
    end

    local model, seated, look = nil, false, 0.0
    function M.step(v)
        if P.set.LOG == 0 then return end
        if v ~= car then
            if car and seated then say(model) end
            car, at, wait, got, done, model, seated, look = v, 0, 0.0, {}, false, nil, false, 0.0
        end
        if not car or done or not B.there(car) then return end
        if not seated then                                   -- four times a second: does he sit at the wheel yet?
            look = look - B.dt
            if look > 0.0 then return end
            look = 0.25
            if not first("driver") or game("VEHICLE::GET_PED_IN_VEHICLE_SEAT", "h,i32->h", car, -1) ~= B.ped then return end
            seated, model = true, game("ENTITY::GET_ENTITY_MODEL", "h->u64", car)
            if model == nil then done = true; return end
        end
        wait = wait - B.dt
        while wait <= 0.0 and at < #ask do
            at = at + 1
            local q = ask[at]
            local known = vise.storage.get("car_" .. q[1]) == "ok"
            if first(q[1]) then
                local fine, r = pcall(q[3], car, model)
                got[#got + 1] = q[2] .. ": " .. (fine and tostring(r) or "?")
                if not known then wait = PAUSE end
            else
                got[#got + 1] = q[2] .. ": off"
            end
        end
        if at >= #ask then say(model) end
    end

    local token, last = nil, nil
    if P.set.GARAGE ~= 0 then
        local mine = vise.joaat("emerus_base_spec")
        token = vise.events.on("vise:vehicle_shop", function(visit)
            if type(visit) ~= "table" or visit.vehicle == last then return end      -- the game asks every second: say it once
            last = visit.vehicle
            B.log("a workshop's garage opened for " .. (last == mine and "the Batmobile" or "another car") .. " (" .. tostring(last) .. ")")
        end)
    end
    function M.stop() if token then vise.events.off(token) end; token, car = nil, nil end
    return M
end

return P
