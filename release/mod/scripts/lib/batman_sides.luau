-- Who is a robber and who is a victim. The crimes are a script of their own and say it by event; the fight and the marks ask here.
-- It makes no call to the game. Without any crime the list is empty and nothing is different.
local S = { n = 0 }
local list = {}                                      -- h > { side = "foe" | "victim", with = "none" | "bat" | "knife" | "gun", fights }

function S.of(h) local p = list[h]; return p and p.side or nil end
function S.with(h) local p = list[h]; return p and p.with or nil end
function S.all() return list end
function S.fights(h) local p = list[h]; return p ~= nil and p.side == "foe" and p.fights end      -- false: he isn't told to go for him, or he runs
function S.drop(h) local p = list[h]; if p then p.with = "none" end end        -- his weapon is gone
function S.out(h) if list[h] and vise.events and vise.events.emit then pcall(vise.events.emit, "batman:out", { h = h }) end end
function S.hurt(h) if list[h] and vise.events and vise.events.emit then pcall(vise.events.emit, "batman:hurt", { h = h }) end end

if vise.events and vise.events.on then
    pcall(vise.events.on, "batman:side", function(p)
        if type(p) ~= "table" or type(p.h) ~= "string" or #p.h ~= 16 then return end
        if p.side == "foe" or p.side == "victim" then
            if not list[p.h] then S.n = S.n + 1 end
            list[p.h] = { side = p.side, with = type(p.with) == "string" and p.with or "none", fights = p.fights == true }
            if p.with == "gun" and S.armed then pcall(vise.events.emit, "batman:armed_here", {}) end      -- the fight can handle a gun
        elseif list[p.h] then list[p.h] = nil; S.n = S.n - 1 end
    end)
    pcall(vise.events.emit, "batman:side_who", {})
end
return S
