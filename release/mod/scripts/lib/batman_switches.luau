-- What the menu (scripts\batman_menu.luau) can switch and do in the Batman script. Without the menu nobody sends anything, and
-- everything keeps the numbers that stand in the files. batman_grapple_glide.luau reads this file; it belongs in scripts\lib.
local W = {}

-- T: what the main script lends: game, log, say, on (the switches it looks at), fight, cloth, sound, ped, idle, place, velocity, raycast, protect, joaat
function W.new(T)
    local M = { todo = {}, people = {}, wait = 0.0 }
    local game, log, on = T.game, T.log, T.on
    local fight, impact = nil, nil
    pcall(function() fight, impact = require("batman_fight").set, require("batman_fight_impact").set end)
    local was = {}                                                         -- the numbers of the files, to go back to
    local function keep(t, k) local n = tostring(t) .. k; if was[n] == nil then was[n] = t[k] end; return was[n] end
    local function yes(v) return v == true or type(v) == "number" and v > 0.0 end
    local function num(v, lo, hi) return type(v) == "number" and v == v and math.max(lo, math.min(hi, v)) or nil end

    -- one word each. (v: true or false, or a number)
    local set = {
        ["cape.physics"] = function(v) if T.cloth then T.cloth.set.ON = yes(v) end end,
        ["cape.stiff"] = function(v) v = num(v, 0.0, 1.0); if v and T.cloth then T.cloth.set.STIFF = v end end,
        ["cape.weight"] = function(v) v = num(v, 0.0, 1.0); if v and T.cloth then T.cloth.set.WEIGHT = v end end,
        ["cape.wind"] = function(v) v = num(v, 0.0, 2.0); if v and T.cloth then T.cloth.set.WIND = v end end,
        ["glide.on"] = function(v) on.glide = yes(v) end,
        ["grapple.on"] = function(v) on.grapple = yes(v) end,
        ["batarang.on"] = function(v) on.batarang = yes(v) end,
        ["fight.on"] = function(v) on.fight = yes(v) end,
        ["fight.back"] = function(v) v = num(v, 0.0, 2.0); if v and fight then fight.FIGHT_BACK = v end end,
        ["fight.count"] = function(v) if fight then local n = keep(fight, "COUNT"); fight.COUNT = yes(v) and (n > 0.0 and n or 1.0) or 0.0 end end,
        ["fight.slow"] = function(v) if fight then local n = keep(fight, "SLOW"); fight.SLOW = yes(v) and (n > 0.0 and n or 0.35) or 0.0 end end,
        ["fx.on"] = function(v)
            if not impact then return end
            for _, k in ipairs({ "BURST", "SPARKS", "LIGHT", "DUST", "BLADE", "LANDING", "CLOTHES", "SMOKE" }) do
                local n = keep(impact, k)
                impact[k] = yes(v) and n or 0.0
            end
        end,
        ["sound.hit"] = function(v) v = num(v, 0.0, 1.0); if v and impact then impact.VOLUME = keep(impact, "VOLUME") * v end end,
        ["sound.glide"] = function(v) v = num(v, 0.0, 1.0); if v then on.wind_glide = v end end,
        ["sound.dive"] = function(v) v = num(v, 0.0, 1.0); if v then on.wind_dive = v end end,
        ["sound.grapple"] = function(v) v = num(v, 0.0, 1.0); if v then on.hook = v end end,
    }
    -- only what is really there is offered: the menu shows the others in grey
    if fight and fight.HARD ~= nil then set["fight.hard"] = function(v) v = num(v, 0.0, 2.0); if v then fight.HARD = math.floor(v + 0.5) end end end
    if fight and fight.TAKEDOWN ~= nil then set["fight.takedown"] = function(v) fight.TAKEDOWN = yes(v) and 1.0 or 0.0 end end
    for key, at in pairs({ ["target.marks"] = { "batman_target", "MARKS", 0.0, 1.5 }, ["target.anybody"] = { "batman_target", "ANYBODY" }, ["target.choose"] = { "batman_aim", "ON" }, ["target.aim"] = { "batman_throw", "ON" }, ["glide.takedown"] = { "batman_swoop", "ON" },
        ["smoke.on"] = { "batman_smokebomb", "ON" }, ["smoke.time"] = { "batman_smokebomb", "SECONDS", 4.0, 14.0 }, ["smoke.size"] = { "batman_smokebomb", "SIZE", 3.0, 7.0 }, ["smoke.thick"] = { "batman_smoke", "THICK", 0.5, 1.5 },
        ["hero.on"] = { "batman_hero", "ON" }, ["hero.glide"] = { "batman_hero", "GLIDE" }, ["hero.height"] = { "batman_hero", "HEIGHT", 8.0, 40.0 }, ["hero.hold"] = { "batman_hero", "HOLD", 0.2, 2.0 },
        ["hero.cloud"] = { "batman_hero", "CLOUD", 0.0, 1.5 }, ["hero.ring"] = { "batman_hero", "RING", 0.0, 1.0 }, ["hero.push"] = { "batman_hero", "PUSH", 0.0, 1.5 }, ["hero.jolt"] = { "batman_hero", "CAMERA", 0.0, 1.5 },
        ["hero.film"] = { "batman_hero_view", "FILM", 0.0, 1.0 }, ["hero.lift"] = { "batman_hero_view", "LIFT" }, ["hook.mark"] = { "batman_hook", "MARK", 0.0, 1.0 }, ["hook.vehicles"] = { "batman_hook", "VEHICLES" },
        ["claw.on"] = { "batman_claw", "ON" }, ["perch.on"] = { "batman_perch", "ON" }, ["view.settle"] = { "batman_hero_view", "SETTLE" }, ["perch.grapple"] = { "batman_perch", "GRAPPLE" }, ["perch.camera"] = { "batman_perch", "CAMERA" }, ["perch.marks"] = { "batman_perch", "MARKS", 0.0, 1.0 } }) do
        local fine, lib = pcall(require, at[1])
        local t = fine and type(lib) == "table" and lib.set or nil
        if type(t) == "table" and t[at[2]] ~= nil then
            set[key] = function(v) if at[3] then v = num(v, at[3], at[4]); if v then t[at[2]] = v end else t[at[2]] = yes(v) and 1 or 0 end end
        end
    end
    do                                                                     -- the burst and the ring under a landing go together
        local fine, lib = pcall(require, "batman_smoke")
        local t = fine and type(lib) == "table" and lib.set or nil
        if type(t) == "table" and t.LANDING ~= nil and t.RING ~= nil then set["smoke.landing"] = function(v) t.LANDING, t.RING = yes(v) and 1.0 or 0.0, yes(v) and 1.0 or 0.0 end end
    end
    local function done(what, ok, text)
        log("menu: " .. what .. (ok and ", " or " didn't work: ") .. text)
        if vise.events and vise.events.emit then pcall(vise.events.emit, "batman:done", { what = what, ok = ok, text = text }) end
    end
    -- calls that were never made before: marked before the first time; if the game closes at one it stays off
    local mark = {}
    local function first(name)
        local s = mark[name]
        if s == nil then
            s = vise.storage.get("menu_" .. name) or ""
            if s == "testing" then s = "off"; vise.storage.set("menu_" .. name, "off"); log("menu: the game closed at \"" .. name .. "\" last time, so that stays off") end
            mark[name] = s
        end
        if s == "" then mark[name] = "testing"; vise.storage.set("menu_" .. name, "testing"); M.sure = 3.0 end
        return s ~= "off"
    end
    local function there(h) return h and vise.native.handle_valid(h) and game("ENTITY::DOES_ENTITY_EXIST", "h->b", h) == true end

    -- real street and gang men of this game, one row for each of the three; the first one of a row that the game knows is taken
    local FOES = {
        { "a_m_y_aa_criminalinnercity_casual_mixed_low_00", "g_m_m_polillanegra_00", "g_m_m_fap_00", "g_m_m_m7mara_00" },
        { "a_m_x_aa_criminalcitycrime_casual_mixed_mid_00", "g_m_m_m7mara_01", "g_m_m_san4san_00", "g_m_m_italian_mafia_00" },
        { "a_m_x_aa_criminalcity_casual_mixed_mid_00", "g_m_m_kingfishers_00", "g_m_m_polillanegra_01", "a_m_x_aa_criminalrural_casual_mixed_mid_00" },
    }
    local useless = {}                                                     -- names that never came
    -- a person made by a script arrives hidden (the loader's notes and its own library say so): these two calls show him
    local function show(h)
        game("ENTITY::SET_ENTITY_VISIBLE", "h,b->", h, true)
        game("ENTITY::SET_ENTITY_ALPHA", "h,i32,b->", h, 255, false)
    end
    -- no police because of them: only if he wasn't wanted before, and given back 10 seconds after the last one is gone
    local law = nil
    local function calm(ped)
        if law then law.left = 10.0; return end
        if game("PLAYER::GET_PLAYER_WANTED_LEVEL", "h->i32", ped) ~= 0 or not first("calm") then return end
        law = { ped = ped, left = 10.0, wait = 0.0 }
        game("PLAYER::SET_POLICE_IGNORE_PLAYER", "h,b->", ped, true)
    end
    local function calm_over()
        if law and there(law.ped) then game("PLAYER::SET_POLICE_IGNORE_PLAYER", "h,b->", law.ped, false) end
        law = nil
    end
    local function calm_step(ped, dt)
        if not law then return end
        law.left = (#M.people > 0 or M.asked) and 10.0 or law.left - dt
        law.wait = law.wait - dt
        if law.wait <= 0.0 then
            law.wait = 0.25
            local n = game("PLAYER::GET_PLAYER_WANTED_LEVEL", "h->i32", ped)
            if type(n) == "number" and n > 0 then game("PLAYER::CLEAR_PLAYER_WANTED_LEVEL", "h->", ped); log("menu: police called off, they came because of the opponents") end
        end
        if law.left <= 0.0 or law.ped ~= ped then calm_over() end
    end
    local function foe(i)
        for k = 0, #FOES - 1 do
            for _, name in ipairs(FOES[(i - 1 + k) % #FOES + 1]) do
                if not useless[name] then
                    local n = vise.mm3_64(name)
                    if game("STREAMING::IS_MODEL_VALID", "u64->b", n) == true and game("STREAMING::IS_MODEL_A_PED", "u64->b", n) == true then return n, name end
                end
            end
        end
        return nil
    end
    local act = {
        heal = function(ped)
            if not first("heal") then return false, "the game closed at it last time" end
            local most = game("PED::GET_PED_MAX_HEALTH", "h->i32", ped)
            if type(most) ~= "number" or most < 50 or most > 100000 then return false, "his health can't be read" end
            game("ENTITY::SET_ENTITY_HEALTH", "h,i32,h,b,b->", ped, most, ped, false, false)
            return true, "full health"
        end,
        fighters = function(ped, x, y, z, p)                                -- p.n: 1 to 3 of them, p.stand: they only stand there, p.far: how far from him
            local far = type(p.far) == "number" and p.far == p.far and math.clamp(p.far, 1.5, 30.0) or 3.0
            local many = type(p.n) == "number" and p.n == p.n and math.clamp(math.floor(p.n), 1, 3) or 3
            if not T.idle() then return false, "not in the air" end
            if #M.people > 0 or M.asked then return false, "they are there already" end
            if not first("fighters") then return false, "the game closed at it last time" end
            if not foe(1) then return false, "this game knows none of them" end
            local h = game("ENTITY::GET_ENTITY_HEADING", "h->f32", ped) or 0.0
            M.asked, M.since, M.stand = {}, 0.0, p.stand == true
            calm(ped)
            for i = 1, many do
                local a = h + (i - (many + 1) * 0.5) * 0.7
                local tx, ty = x - math.sin(a) * far, y + math.cos(a) * far
                local wx, wy = T.raycast(ped, x, y, z + 0.3, tx, ty, z + 0.3)
                if wx then tx, ty = x + (wx - x) * 0.7, y + (wy - y) * 0.7 end
                local _, _, gz = T.raycast(ped, tx, ty, z + 1.5, tx, ty, z - 4.0)
                local model, name = foe(i)
                if gz and model then
                    local id = game("VISE::_CREATE_PED_TRACKED", "u64,v3,f32->u32", model, tx, ty, gz + 1.0, a + math.pi)
                    if type(id) == "number" and id ~= 0 then table.insert(M.asked, { id = id, name = name }) end
                end
            end
            if #M.asked == 0 then M.asked = nil; return false, "no room for them here, or the game took none" end
            return nil
        end,
        clear_fighters = function()
            if #M.people == 0 then return false, "there is nobody" end
            local n = 0
            for _, h in ipairs(M.people) do
                if there(h) then
                    pcall(vise.anim.pose.clear, h)
                    game("ENTITY::DELETE_ENTITY", "buf->", buffer.fromstring(h))
                    n = n + 1
                end
            end
            M.people = {}
            return true, n .. " gone"
        end,
        test_glide = function(ped, x, y, z, p)                              -- p.up: how far
            local far = type(p.up) == "number" and p.up == p.up and math.clamp(p.up, 20.0, 400.0) or 80.0
            if not on.glide then return false, "the glide is switched off" end
            if game("PED::IS_PED_IN_ANY_VEHICLE", "h,b,b,b->b", ped, false, false, false) == true then return false, "get out of the car first" end
            if not T.idle() then return false, "he is in the air already" end
            local _, _, top = T.raycast(ped, x, y, z + 1.2, x, y, z + far + 4.0)
            local up = top and top - z - 3.0 or far
            if up < 20.0 then return false, "there is something over him, go outside" end
            T.lift(ped, x, y, z + up)
            return true, string.format("%.0f m up, now hold X or Space", up)
        end,
    }

    if vise.events and vise.events.on then
        pcall(vise.events.on, "batman:set", function(p)
            if type(p) ~= "table" or type(p.key) ~= "string" then return end
            local f = set[p.key]
            if f and (type(p.value) == "boolean" or type(p.value) == "number" and p.value == p.value) then pcall(f, p.value); M.changed = p.key end
        end)
        pcall(vise.events.on, "batman:do", function(p)
            if type(p) == "table" and type(p.what) == "string" and act[p.what] and #M.todo < 4 then table.insert(M.todo, table.clone(p)) end
        end)
        local keys, does = {}, {}
        for k in pairs(set) do table.insert(keys, k) end
        for k in pairs(act) do table.insert(does, k) end
        table.sort(keys); table.sort(does)
        local function hello() pcall(vise.events.emit, "batman:hello", { from = "glide", keys = keys, does = does }) end
        pcall(vise.events.on, "batman:who", hello)
        hello()
    end

    -- every frame while he is on foot or in the air. What he asked for is done here, one thing at a time
    function M.step(ped, x, y, z, dt)
        if M.sure then
            M.sure = M.sure - dt
            if M.sure <= 0.0 then
                M.sure = nil
                for name, s in pairs(mark) do if s == "testing" then mark[name] = "ok"; vise.storage.set("menu_" .. name, "ok") end end
            end
        end
        if M.asked then                                                     -- they are on their way
            M.since = M.since + dt
            for i = #M.asked, 1, -1 do
                local state, h = game("VISE::_CREATE_RESULT", "u32->i32,h", M.asked[i].id)
                if state == 2 or state == 3 or state == 0 or M.since > 6.0 then
                    local one = table.remove(M.asked, i)
                    game("VISE::_CREATE_RELEASE", "u32->", one.id)
                    if state ~= 2 then useless[one.name] = true; log("menu: " .. one.name .. " didn't come, state " .. tostring(state) .. "; another one next time") end
                    if state == 2 and there(h) then
                        table.insert(M.people, h)
                        show(h); M.show, M.shown = 3.0, 0.0                -- and again for 3 seconds, while his clothes load
                        if M.stand then
                            game("PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS", "h,b->", h, true)
                            game("TASK::TASK_STAND_STILL", "h,i32->", h, 600000)
                        else game("TASK::TASK_COMBAT_PED", "h,h,u32,i32,i32,i32->", h, ped, 0, 16, 0, 0) end
                    end
                end
            end
            if #M.asked == 0 then M.asked = nil; done("fighters", #M.people > 0, #M.people > 0 and #M.people .. " are there" or "they didn't come") end
        end
        calm_step(ped, dt)
        if M.show then
            M.show, M.shown = M.show - dt, M.shown - dt
            if M.shown <= 0.0 then
                M.shown = 0.25
                for _, h in ipairs(M.people) do if there(h) and game("ENTITY::IS_ENTITY_VISIBLE", "h->b", h) ~= true then show(h) end end
            end
            if M.show <= 0.0 then
                M.show = nil
                local n = 0
                for _, h in ipairs(M.people) do if there(h) and game("ENTITY::IS_ENTITY_VISIBLE", "h->b", h) == true then n = n + 1 end end
                if #M.people > 0 then log("menu: " .. n .. " of " .. #M.people .. " opponents can be seen") end
            end
        end
        if #M.people > 0 then                                               -- left behind, or gone by themselves
            M.wait = M.wait - dt
            if M.wait <= 0.0 then
                M.wait = 1.0
                for i = #M.people, 1, -1 do
                    local h = M.people[i]
                    local a, b, c = nil, nil, nil
                    if there(h) then a, b, c = game("ENTITY::GET_ENTITY_COORDS", "h,b->v3", h, true) end
                    if not a then table.remove(M.people, i)
                    elseif (a - x) ^ 2 + (b - y) ^ 2 + (c - z) ^ 2 > 120.0 ^ 2 then
                        game("ENTITY::DELETE_ENTITY", "buf->", buffer.fromstring(h)); table.remove(M.people, i)
                    end
                end
            end
        end
        local p = table.remove(M.todo, 1)
        if not p then return end
        local what = p.what
        local fine, ok, text = pcall(act[what], ped, x, y, z, p)
        if not fine then done(what, false, string.sub(tostring(ok), 1, 100)) elseif ok ~= nil then done(what, ok, text) end
    end
    -- the script goes: the people go too
    function M.close() if #M.people > 0 then pcall(act.clear_fighters) end pcall(calm_over) end
    return M
end

return W
