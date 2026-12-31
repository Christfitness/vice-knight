-- The suits he has, and changing them while playing. Story mode only.
--   list() > { {id, name, rig}, ... }   worn() > id or nil   wear(id) > ok, why
-- Any trousers of his show Classic, but one pair, which nobody else in the game wears, shows the 1970s suit: changing suits is
-- changing trousers. Which pair it is, the suit setup writes into batman_suits_installed.luau. Without that word there, the setup
-- before it is still in, and the suit sits on his plain sports T-shirt (there it is too dark in the shade).
-- Only what is drawn on him changes: his clothes, his wardrobe and his save are left alone. After loading he wears Classic again,
-- and the suit he chose is put on once more. The way back is always open: "classic" here, or other trousers in the wardrobe.
-- Before each change to the 1970s suit every piece he has on is written down, and which of them make room for it. "classic" puts
-- all of them back on. After a change he is looked at once more: it is undone only when the suit isn't on him or many other pieces
-- are gone; a single one is only written into the log, nothing of his own is seen under the suit anyway.
-- Loaded with require; the script that loads it calls tick(dt) every frame. Without that, wear() still starts the change itself.

local S = {}
S.set = { AGAIN = 1, LOG = 1, LOST = 3 }          -- AGAIN 1 = after a load, a death or a cutscene the chosen suit comes back by itself. LOST: so many lost pieces undo a change

local BASE = "44E21C90"
local SUIT2 = "692C2E42"                        -- the T-shirt; installed() puts the trousers here
local SHIRTS = { "692C2E42", "E042E546", "629D3016", "56D63153", "BC50D476", "CA91710B", "B84F4C87", "54EB05C0", "85CDE785", "137F6F9A", "AF2C26F1" }      -- one of them may still be on him from the versions before
local TROUSERS = "0x" .. BASE .. "AFB01376"   -- his work trousers: Classic, when he had no trousers on before
local ALL = { { id = "classic", name = "Batman Classic", rig = 2 }, { id = "seventies", name = "Batman 1970s", rig = 2 } }
local NONE = "0x0000000000000000"
local SHIRT = {}
for _, h in ipairs(SHIRTS) do SHIRT[h] = true end
local own = nil                         -- his look from before the 1970s suit, see below

local function log(t) if S.set.LOG ~= 0 then vise.log("[suits] " .. t) end end
local function call(name, sig, ...)
    local fine, r = pcall(vise.native.call, name, sig, ...)
    if fine then return r end
    return nil, tostring(r)
end

-- crash guard: a step that was running when the game closed stays off at the next start
local open_step = vise.storage.get("suits_step")
local off = vise.storage.get("suits_off")
if type(off) ~= "table" then off = {} end
if type(open_step) == "string" then
    off[open_step] = true
    vise.storage.set("suits_off", off)
    log("the game closed during \"" .. open_step .. "\" last time: changing suits stays off. To try again: suits.reset()")
end
vise.storage.set("suits_step", nil)
local seen = {}
local function step(name)               -- true when the step may run; its first use is written down before
    if off[name] then return false end
    if not seen[name] then seen[name] = true; vise.storage.set("suits_step", name) end
    return true
end
local function passed() vise.storage.set("suits_step", nil) end
function S.reset() off, seen = {}, {}; vise.storage.set("suits_off", off); vise.storage.set("suits_step", nil) end

-- which suits are really in the game files: the installer writes this beside the lib
local have = nil
local function installed()
    if have then return have end
    have = {}
    local fine, t = pcall(require, "batman_suits_installed")
    for _, s in ipairs(ALL) do
        local r = fine and type(t) == "table" and t[s.id]
        if s.id == "seventies" and type(r) == "table" and type(r.on) == "string" then SUIT2 = r.on end
        if r or (s.id == "classic" and not (fine and type(t) == "table")) then have[#have + 1] = { id = s.id, name = s.name, rig = type(r) == "table" and r.rig or (fine and 2 or 1) } end
    end
    return have
end
function S.list() local o = {}; for i, s in ipairs(installed()) do o[i] = { id = s.id, name = s.name, rig = s.rig } end; return o end
function S.rig() local w = S.worn() or "classic"; for _, s in ipairs(installed()) do if s.id == w then return s.rig end end; return 1 end

local function ped() return call("PLAYER::PLAYER_PED_ID", "->h") end
local function there(p) return p ~= nil and call("ENTITY::DOES_ENTITY_EXIST", "h->b", p) == true and call("ENTITY::IS_ENTITY_DEAD", "h->b", p) ~= true end
local function free(c) if c then call("MISC::_RELEASE_OUTFIT_COLLECTION", "i32->", c) end end
local function copy(p)                   -- what he wears as a collection of ours
    local c = call("MISC::_REQUEST_OUTFIT_COLLECTION", "->i32")
    if type(c) ~= "number" or c % 65536 == 65535 then return nil end
    if call("MISC::_COPY_PED_OUTFIT_TO_COLLECTION", "h,i32->b", p, c) ~= true then free(c); return nil end
    return c
end
local function items(c)
    local o = {}
    for i = 0, 95 do
        local x = call("VISE::_GET_OUTFIT_COLLECTION_ITEM", "i32,i32->u64", c, i)
        if type(x) ~= "string" or x == NONE then break end
        o[#o + 1] = string.upper(string.sub(x, 3))
    end
    return o
end

local function low(x) return string.sub(x, -8) end              -- a piece without its variant
local function plain(list) for _, x in ipairs(list) do if low(x) == SUIT2 then return true end end; return false end
local function shirts(list)              -- the T-shirts on him that aren't his own: an older version of this file put them on, instead of his trousers
    local o, on = {}, {}
    for _, x in ipairs(list) do on[low(x)] = true end
    for _, x in ipairs(own and own.legs or {}) do if on[low(x)] then return o end end
    for _, x in ipairs(list) do
        if own and SHIRT[low(x)] and low(x) ~= SUIT2 then
            local his = false
            for _, y in ipairs(own.all) do his = his or low(y) == low(x) end
            if not his then o[#o + 1] = low(x) end
        end
    end
    return o
end
local function is2(list) return plain(list) or #shirts(list) > 0 end
local function take_off(c, list)         -- the 1970s suit out of a collection of ours
    for _, h in ipairs({ SUIT2, table.unpack(shirts(list)) }) do call("MISC::_REMOVE_OUTFIT_COLLECTION_ITEM", "u32,u32->b", c, tonumber(h, 16)) end
end
local function missing(want, list)       -- the pieces of `want` that aren't in `list`
    local has, o = {}, {}
    for _, x in ipairs(list) do has[low(x)] = true end
    for _, x in ipairs(want) do if not has[low(x)] and low(x) ~= SUIT2 then o[#o + 1] = x end end
    return o
end
local function said(list) return #list == 0 and "none" or table.concat(list, " ") end

-- what he wears, asked at most twice a second
local cache, cached = nil, -9.0
local stale = false                     -- only the T-shirt of the setup before is on him: with this setup it shows nothing
local clock = 0.0
function S.worn(now)
    if not now and clock - cached < 0.5 and cached >= 0.0 then return cache end
    if vise.native.available and not vise.native.available() then return cache end
    local p = ped()
    if not there(p) or not step("read") then return cache end
    local c = copy(p)
    if not c then passed(); return cache end
    local list = items(c)
    local id = #list > 0 and (is2(list) and "seventies" or "classic") or nil
    if id then stale = #shirts(list) > 0 and not plain(list) end
    free(c); passed()
    if id then cache, cached = id, clock end
    return cache
end

local after = nil
local job = nil                         -- the change that is running
installed()                             -- which piece carries the 1970s suit
own = vise.storage.get("suits_own")         -- { all = every piece he had on, mine = those that made room for the 1970s suit, legs = the trousers among them, lack = Classic came back incomplete }
if type(own) ~= "table" or type(own.all) ~= "table" or type(own.mine) ~= "table" or #own.all == 0 or plain(own.all) then own = nil end
local kept = nil                        -- the same look as the game handed it over, in case it doesn't take the pieces one by one
local wish = nil                        -- a change asked for while another one was running
local check = nil                       -- a look at him shortly after a change
local chosen = vise.storage.get("suit")
local tries, wait, looks = 0, 0.0, 0
local function let_go() if job and job.c then free(job.c) end; job = nil end
local function drop_kept()               -- only while it is still ours: after a load the number may stand for something else
    if kept then if own and #missing(own.all, items(kept)) == 0 then free(kept) end; kept = nil end
end
local function give_up()                 -- the change that is running won't come
    local id = job and job.id
    let_go()
    if id == "seventies" then drop_kept() end
end

local function legs() return type(own.legs) == "table" and #own.legs > 0 and own.legs or own.mine end      -- (written down by the version before: only mine)

-- his whole look from before the 1970s suit, as a collection. now = what he wears, as a collection of ours: if the look can't be had in one,
-- it is changed piece by piece. > the collection or nil (then it is `now`), the pieces it lacks, whether Classic shows with it
local function his_look(now)
    local n = call("MISC::_REQUEST_OUTFIT_COLLECTION", "->i32")
    if type(n) == "number" and n % 65536 ~= 65535 then
        local put = 0
        for _, x in ipairs(own.all) do if call("MISC::_INSERT_OUTFIT_COLLECTION_ITEM", "i32,u64->b", n, x) == true then put = put + 1 end end
        if put == #own.all and #missing(own.all, items(n)) == 0 then return n, {}, true end
        free(n)
    end
    if kept then
        local k = kept
        kept = nil
        if #missing(own.all, items(k)) == 0 then return k, {}, true end
    end
    take_off(now, items(now))
    for _, x in ipairs(missing(own.all, items(now))) do call("MISC::_INSERT_OUTFIT_COLLECTION_ITEM", "i32,u64->b", now, x) end
    local list = items(now)
    -- without his own trousers the work trousers show Classic as well
    return nil, missing(own.all, list), #missing(legs(), list) == 0 or call("MISC::_INSERT_OUTFIT_COLLECTION_ITEM", "i32,u64->b", now, TROUSERS) == true
end

local function begin(id)
    local p = ped()
    if not there(p) then return false, "He isn't there right now" end
    if call("PED::IS_PED_IN_ANY_VEHICLE", "h,b,b,b->b", p, false, false, false) == true then return false, "Get out of the car first" end
    if not step("copy") then return false, "Changing suits is off: it closed the game last time" end
    local c = copy(p)
    if not c then passed(); return false, "The game didn't hand over his clothes" end
    local list = items(c)
    if #list == 0 then free(c); passed(); return false, "His clothes couldn't be read" end
    if id == "seventies" then
        if plain(list) then free(c); passed(); cache, cached = id, clock; return true, "He wears it already" end
        local all = {}
        for i, x in ipairs(list) do all[i] = "0x" .. x end
        if #shirts(list) > 0 then all = own.all; take_off(c, list) end        -- one is still on him: that isn't his look, the one from before it is
        if own and own.lack and #missing(all, own.all) == 0 then all = own.all end      -- Classic lacked something: his real look is still the one from before
        for _, tag in ipairs({ "bottoms", "shorts" }) do
            for _ = 1, 8 do if call("MISC::_REMOVE_OUTFIT_COLLECTION_ITEMS_WITH_TAG", "i32,u32->b", c, vise.joaat(tag)) ~= true then break end end
        end
        local tagged = missing(all, items(c))
        call("MISC::_INSERT_OUTFIT_COLLECTION_ITEM", "i32,u64->b", c, "0x" .. BASE .. SUIT2)
        local new = items(c)
        if not plain(new) then free(c); passed(); return false, "The 1970s suit isn't loaded, Classic stays" end
        -- what isn't in there any more made room for the suit: the trousers, and whatever the game took out by itself
        drop_kept()
        own = { all = all, mine = missing(all, new), legs = tagged }          -- written down before anything changes on him
        vise.storage.set("suits_own", own)
        if #missing(all, list) == 0 then kept = copy(p) end
        log("room for the 1970s suit, " .. #own.mine .. " of " .. #all .. " pieces: " .. said(own.mine))
    elseif is2(list) then
        local n, lacks, shows
        if own then
            n, lacks, shows = his_look(c)
            if n then free(c); c = n elseif #lacks > 0 then log("not all of his look could be taken, it lacks " .. said(lacks)) end
        else
            take_off(c, list)
            shows = call("MISC::_INSERT_OUTFIT_COLLECTION_ITEM", "i32,u64->b", c, TROUSERS) == true
        end
        if not shows then free(c); passed(); return false, "His own clothes aren't loaded yet" end
    else                                 -- no 1970s suit on him: that is Classic
        free(c); passed(); cache, cached = id, clock
        return true, "He wears it already"
    end
    local ok, why = call("VISE::_LOAD_OUTFIT_COLLECTION", "i32->b", c)
    if ok ~= true then free(c); if id == "seventies" then drop_kept() end; passed(); return false, why and "This VISE can't load clothes" or "The game refused it" end
    passed()
    job = { c = c, id = id, t = 0.0, p = p }
    return true
end

local function go(dt)                    -- one look at a change that is running
    local j = job
    if not j then return end
    j.t = j.t + dt
    if call("PED::IS_PED_IN_ANY_VEHICLE", "h,b,b,b->b", j.p, false, false, false) == true then      -- he got into a car while it loaded: nothing is put on in there
        passed()
        if j.last then j.t = 0.0 else give_up(); log("he got into a car: the change to " .. j.id .. " is dropped") end
        return
    end
    if not step("put on") then give_up(); return end
    local req = call("MISC::_GET_APPEARANCE_OF_OUTFIT_COLLECTION", "i32->h", j.c)
    if req and call("MISC::_HAS_OUTFIT_REQUEST_LOADED", "h->b", req) == true and there(j.p) then
        call("INVENTORY::_APPLY_INVENTORY_ITEM_TO_PED", "h,h,b->b", j.p, req, false)
        after = 2.5                      -- the mark stays that long: the game could still close over it
        local id = j.id
        let_go(); cached = -9.0
        check = { t = 0.6, id = id }
        log("on him now: " .. id .. string.format(" (%.2f s)", j.t))
    elseif j.t > 5.0 then
        passed(); give_up(); log("the clothes of " .. j.id .. " didn't load within 5 s")
    else passed() end
end

local function look_again(ck)            -- a look at him after a change
    local p = ped()
    if not own or not there(p) or not step("read") then return end
    local c = copy(p)
    if not c then passed(); return end
    local list = items(c)
    if #list == 0 then free(c); passed(); return end
    local on = plain(list)
    if ck.id == "classic" then on = is2(list) end
    local gone = missing(own.all, list)
    if ck.id == "classic" then
        free(c); passed()
        if on then return end
        drop_kept()
        if (own.lack == true) ~= (#gone > 0) then own.lack = #gone > 0; vise.storage.set("suits_own", own) end
        if #gone > 0 then log("Classic is on him, his look lacks " .. #gone .. ": " .. said(gone)) end
        return
    end
    local expected, lost = {}, {}
    for _, x in ipairs(own.mine) do expected[low(x)] = true end
    for _, x in ipairs(gone) do if not expected[low(x)] then lost[#lost + 1] = x end end
    if on and #lost < S.set.LOST then
        free(c); passed()
        if #lost > 0 then log("the suit stays on. Also gone: " .. said(lost)) end
        return
    end
    if not ck.twice then free(c); passed(); check = { t = 1.0, id = ck.id, twice = true }; return end      -- one more look before anything is undone
    -- after a load the game may dress him from his save a moment after the change: then nothing is missing, and it simply comes once more
    if not on and #gone == 0 and tries > 0 and tries < 3 then
        free(c); passed(); wait = 0.0
        log("the game dressed him anew after the change: the 1970s suit comes once more")
        return
    end
    log((on and #lost .. " other pieces are gone" or "the 1970s suit isn't on him") .. ", his look from before goes back on. Gone: " .. said(lost))
    chosen, wish = "classic", nil
    vise.storage.set("suit", chosen)
    local n, lacks = his_look(c)
    if n then free(c) else n = c; if #lacks > 0 then log("not all of it could be taken, it lacks " .. said(lacks)) end end
    if call("VISE::_LOAD_OUTFIT_COLLECTION", "i32->b", n) ~= true then
        free(n); passed(); log("the game didn't take it. Any change in the wardrobe dresses him anew")
        return
    end
    passed()
    job = { c = n, id = "classic", t = 0.0, p = p, last = true }
end

function S.wear(id)
    local known = false
    for _, s in ipairs(installed()) do known = known or s.id == id end
    if not known then return false, "That suit isn't installed" end
    if job or after or check then        -- it comes as soon as the running one is through
        wish = id
        return true, "One moment, a change is still running"
    end
    wish = nil
    local fine, ok, why = pcall(begin, id)
    if not fine then let_go(); log("change failed: " .. tostring(ok)); return false, "That didn't work" end
    if ok then chosen, tries, wait = id, 0, 0.0; vise.storage.set("suit", id); if why then log(id .. ": he wears it already") end else log(id .. ": " .. tostring(why)) end
    return ok, why
end

function S.tick(dt)
    clock = clock + dt
    if vise.native.available and not vise.native.available() then looks = 0; return end
    if after then after = after - dt; if after <= 0.0 then after = nil; passed() end end
    if job then local fine, e = pcall(go, dt); if not fine then log("put on: " .. tostring(e)); give_up() end; return end
    if check then
        check.t = check.t - dt
        if check.t > 0.0 then return end
        local ck = check
        check = nil
        local fine, e = pcall(look_again, ck)
        if not fine then log("look again: " .. tostring(e)) end
        return
    end
    if wish and not after then
        local id = wish
        wish = nil
        S.wear(id)
        return
    end
    -- Classic chosen: only the first looks after a start or a load, for the T-shirt of the setup before
    if S.set.AGAIN == 0 or tries >= 3 or chosen ~= "seventies" and (looks >= 4 or not own) then return end
    wait = wait + dt
    if wait < 3.0 then return end
    wait = 0.0
    local p = ped()
    if not there(p) or call("PED::IS_PED_IN_ANY_VEHICLE", "h,b,b,b->b", p, false, false, false) == true then return end
    looks = looks + 1
    local on = S.worn(true)
    if on == "seventies" and stale then
        tries = tries + 1
        local id = chosen == "seventies" and chosen or "classic"
        local ok, why = begin(id)
        log(ok and "the T-shirt of the setup before was still on him: " .. id .. " goes on" or "the T-shirt of the setup before is still on him: " .. tostring(why))
    elseif chosen ~= "seventies" then tries = 0
    elseif on == "classic" then
        -- the trousers from before: a load or a cutscene dressed him. Other trousers: he changed them himself, so that counts
        local c = copy(p)
        if not c then return end
        local same = not own or #missing(#legs() > 0 and legs() or own.all, items(c)) == 0
        free(c)
        if not same then chosen = "classic"; vise.storage.set("suit", chosen); log("he put on other trousers: Classic stays"); return end
        tries = tries + 1
        local ok, why = begin("seventies")
        if ok then log("after a load or a change of clothes: the 1970s suit again") elseif tries == 3 then log("the 1970s suit doesn't come back by itself: " .. tostring(why)) end
    else tries = 0 end
end

vise.on_unload(function(reason)
    if reason ~= "shutdown" then let_go(); pcall(drop_kept); passed() end      -- read anew: that isn't a crash
end)
return S
