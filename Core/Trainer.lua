-- Skillwright - trainers: read what a profession trainer offers and the skill each recipe needs.
-- The client data has no "skill to learn" for trainer recipes; every trainer visit fills that in
-- (account-wide), and the route solver stops estimating for those recipes.
local ADDON, SW = ...
local T = {}
SW.Trainer = T

-- Lookups built lazily from the recipe data:
--   byItem[itemID] = { { prof, spell }, ... }      what a service's item link points at
--   byName[prof][localized recipe name] = spell   for services without an item (enchants)
local byItem, byName, rowOf

local function Index()
    if byItem then return end
    byItem, byName, rowOf = {}, {}, {}
    for prof, data in pairs(SW.Data.professions) do
        byName[prof] = {}
        for _, r in ipairs(data[2]) do
            rowOf[r[1]] = r
            if r[2] > 0 then
                byItem[r[2]] = byItem[r[2]] or {}
                table.insert(byItem[r[2]], { prof, r[1] })
            end
            local name = C_Spell.GetSpellName(r[1])
            if name and not byName[prof][name] then byName[prof][name] = r[1] end
        end
    end
end

-- Where the trainers are: what we see in game, kept account-wide, so every character is told where the
-- last one was found. The client data has no trainer locations at all, hence remembering our own.
function T.Remember(prof)
    if not prof then return end
    local who = UnitName("npc")
    -- Secret in an instance (see ScanMerchant in Prices.lua): comparing it is a Lua error, and a
    -- trainer we cannot name is not a place worth telling the next character about.
    if issecretvalue and issecretvalue(who) then return end
    if not who or who == "" then return end
    local db = SW.DB()
    db.trainers = db.trainers or {}
    local zone = GetRealZoneText and GetRealZoneText() or (GetZoneText and GetZoneText()) or nil
    local spot = GetSubZoneText and GetSubZoneText() or nil
    if spot == "" then spot = nil end
    local x, y
    local map = C_Map and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player")
    if map and C_Map.GetPlayerMapPosition then
        local pos = C_Map.GetPlayerMapPosition(map, "player")
        if pos and pos.GetXY then
            local px, py = pos:GetXY()
            if px and py and px > 0 and py > 0 then x, y = math.floor(px * 1000) / 10, math.floor(py * 1000) / 10 end
        end
    end
    local place = { who = who, zone = zone, spot = spot, x = x, y = y,
                    char = UnitName("player"), seen = SW.Now(),
                    faction = UnitFactionGroup and UnitFactionGroup("player") or nil }
    db.trainers[prof] = place
    -- The same trainer under one key, for the "who teaches this recipe" lists (T.TaughtBy).
    db.trainerPlaces = db.trainerPlaces or {}
    local key = who .. "|" .. (zone or "?")
    db.trainerPlaces[key] = place
    SW.Fire("TRAINER_PLACES")
    return key
end

-- WHO TEACHES WHAT, as seen at the trainers themselves: [spell] = { placeKey, ... }, newest first.
-- A profession has trainers of several ranks and they do not all teach the same recipes - Dusky
-- Bracers is on the Artisan and Master leatherworkers' lists and not on the others - so "the last
-- Leatherworking trainer you met" is no answer to "where do I learn this". Only what a trainer's own
-- list showed is, and the client data has no trainer lists at all, so we keep what we read.
local MAX_TEACHERS = 4
local function Teach(db, spell, key)
    db.taughtBy = db.taughtBy or {}
    local list = db.taughtBy[spell] or {}
    for i = #list, 1, -1 do
        if list[i] == key then table.remove(list, i) end
    end
    table.insert(list, 1, key)
    while #list > MAX_TEACHERS do list[#list] = nil end
    db.taughtBy[spell] = list
end

-- The trainers seen teaching `spell`, newest first, or nil. The saved table is account-wide, so a
-- trainer a character of the other faction met is left out: Una in Thunder Bluff is no help to a
-- night elf. A place saved before factions were recorded is kept - we cannot tell.
function T.TaughtBy(spell)
    local db = SW.DB()
    local list = db.taughtBy and db.taughtBy[spell]
    if not list then return nil end
    local mine = UnitFactionGroup and UnitFactionGroup("player") or nil
    local out = {}
    for _, key in ipairs(list) do
        local p = db.trainerPlaces and db.trainerPlaces[key]
        if p and (not p.faction or not mine or p.faction == mine) then out[#out + 1] = p end
    end
    return #out > 0 and out or nil
end

-- "Una - Thunder Bluff, the Middle Rise (45, 52)", and who found it when it was another character.
function T.Describe(p)
    local place = p.spot and p.zone and ("%s, %s"):format(p.zone, p.spot) or p.zone or "somewhere you have been"
    local at = (p.x and p.y) and (" (%.0f, %.0f)"):format(p.x, p.y) or ""
    local mine = p.char == UnitName("player")
    return ("%s - %s%s%s"):format(p.who, place, at,
        mine and "" or ("  |cff8a8a8a(found by %s)|r"):format(p.char or "?"))
end

-- The rank of trainer a recipe is taught at, for the Classic hint when no trainer has been seen
-- teaching it: anything from 200 is on the Artisan lists, from 125 on the Expert ones, and below that
-- any trainer in a capital has it (TrainerHints names none).
function T.TierFor(learn)
    learn = learn or 0
    if learn >= 200 then return "Artisan" end
    if learn >= 125 then return "Expert" end
    return nil
end

-- One line about where to find a trainer for this profession, and whether it is something we saw
-- ourselves (true) or Classic knowledge that may be wrong in Forever (false).
function T.WhereIs(prof, tier)
    local seen = SW.DB().trainers and SW.DB().trainers[prof]
    if seen and seen.who then return T.Describe(seen), true end
    return tier and SW.TrainerHint and SW.TrainerHint(prof, tier) or nil, false
end

local function LinkItem(i)
    if not GetTrainerServiceItemLink then return nil end
    local link = GetTrainerServiceItemLink(i)
    return link and tonumber(link:match("item:(%d+)"))
end

-- Name and kind of a trainer service. The kind is found by VALUE, not by position: we read the third slot
-- for two releases, which in this client is the texture, so "header" never matched and nothing was ever
-- "available" - the Train button simply never appeared, and nothing failed loudly enough to notice.
-- Taking whichever field actually says one of the four kinds cannot make that mistake, and if Blizzard
-- moves the fields again it comes back nil (visible) instead of a texture (silently wrong).
-- Forever returns (name, type, texture, reqLevel, subText). Found by ballzac81.
local KINDS = { available = true, unavailable = true, used = true, header = true }
local function ServiceInfo(i)
    if not GetTrainerServiceInfo then return nil, nil end
    local a, b, c = GetTrainerServiceInfo(i)
    local kind = (type(b) == "string" and KINDS[b] and b)
        or (type(c) == "string" and KINDS[c] and c)
        or nil
    return a, kind
end

-- The trainer window hides services by default ("available" only), and the hidden ones are exactly the
-- interesting ones: a recipe the character can't train yet still states the skill it needs. So every
-- filter is turned on for the read and the player's own filters are put back straight after.
local FILTERS = { "available", "unavailable", "used" }
local saved       -- the player's own filters while we have ours on
local busy        -- true while WE are changing filters: every event in that window is ours, so ignore it
local deepDone    -- the one deep read of this trainer window has been done

-- Blizzard's trainer frame redraws its rows on TRAINER_UPDATE, so our own filter change makes the list
-- visibly rebuild twice, whatever we do about our own scanning. While our filters are moving we hold that
-- redraw, then put the frame's own function back and let it draw once with the player's filters.
-- Held for two frames at most, and only when the window is open; if anything else has replaced the
-- function in the meantime we leave it alone rather than clobber it.
local heldUpdate
local function HoldRedraw()
    if heldUpdate or type(_G.ClassTrainerFrame_Update) ~= "function" then return end
    heldUpdate = _G.ClassTrainerFrame_Update
    _G.ClassTrainerFrame_Update = function(...)
        if busy then return end
        return heldUpdate(...)
    end
end

local function ReleaseRedraw()
    if not heldUpdate then return end
    local mine = _G.ClassTrainerFrame_Update
    local original = heldUpdate
    heldUpdate = nil
    if type(mine) == "function" then _G.ClassTrainerFrame_Update = original end
    -- one honest redraw, with the player's own filters back in place
    if ClassTrainerFrame and ClassTrainerFrame:IsShown() then pcall(original, true) end
end

-- Turning a filter on rebuilds the list and fires TRAINER_UPDATE. Reacting to that event would set the
-- filters again, and the list would flicker for as long as the window is open (seen in beta4). So the
-- deep read happens once per trainer window and every event it causes is ignored.
local function OpenAllFilters()
    if not (GetTrainerServiceTypeFilter and SetTrainerServiceTypeFilter) then return false end
    local mine, changed = {}, false
    for _, f in ipairs(FILTERS) do
        local on = not not GetTrainerServiceTypeFilter(f)
        mine[f] = on
        if not on then changed = true end
    end
    if not changed then return false end       -- everything is already visible: nothing to do, no blink
    saved = mine
    busy = true
    HoldRedraw()
    for _, f in ipairs(FILTERS) do
        if not mine[f] then SetTrainerServiceTypeFilter(f, true) end
    end
    return true
end

local function RestoreFilters()
    if not saved then
        busy = false
        ReleaseRedraw()
        return
    end
    local mine = saved
    saved = nil
    for _, f in ipairs(FILTERS) do
        if not mine[f] then SetTrainerServiceTypeFilter(f, false) end
    end
    -- the events from putting them back arrive next frame: stay deaf until they have passed
    C_Timer.After(0, function()
        busy = false
        ReleaseRedraw()
    end)
end


T.services = {}     -- [spell] = { index, type } for the open trainer
T.offers = {}       -- [service name] = true for the open trainer, rank-ups ("Artisan Leatherworking") too
T.prof = nil        -- profession of the open trainer

-- Match every service to a recipe. Recipe names aren't unique (two "Faction Banner"s, two "Dark Leather
-- Boots"), so the item a service makes decides first - within the trainer's own profession - and the
-- name is only used for services that make no item.
local function Read()
    wipe(T.services)
    wipe(T.offers)
    T.prof = nil
    Index()
    local db = SW.DB()
    local n = GetNumTrainerServices() or 0

    -- 1. which profession is this trainer for? The one most of its item links belong to.
    -- A bar never says: Mining smelts Gold and Truesilver and Alchemy transmutes them, and those two hits
    -- made the Stormwind mining trainer the user's Alchemy trainer (found in their saved data, 2026-11-22).
    -- They are the only products of ours another skill line makes (build 70959).
    local profCount = {}
    for i = 1, n do
        local _, kind = ServiceInfo(i)
        local id = kind ~= "header" and LinkItem(i)
        if id and not SW.Data.smelting[id] then
            for _, hit in ipairs(byItem[id] or {}) do profCount[hit[1]] = (profCount[hit[1]] or 0) + 1 end
        end
    end
    local prof, bestN = nil, 0
    for p, c in pairs(profCount) do if c > bestN then prof, bestN = p, c end end
    if not prof then
        -- An enchanting trainer's services make no items: fall back to names - but only of services that ask
        -- for a profession skill. A warlock trainer's Corruption and Nightfall are Blacksmithing recipes by
        -- name and ask for none; without this it was "our" trainer, filters changed and all.
        local nameCount = {}
        for i = 1, n do
            local name, kind = ServiceInfo(i)
            if name and kind ~= "header" then
                local _, need = GetTrainerServiceSkillReq(i)
                for p, names in pairs(byName) do
                    if names[name] and need and need > 0 then nameCount[p] = (nameCount[p] or 0) + 1 end
                end
            end
        end
        for p, c in pairs(nameCount) do if c > bestN then prof, bestN = p, c end end
    end
    T.prof = prof
    local here = T.Remember(prof)          -- nil when the trainer cannot be named (an instance)

    -- 2. each service -> its recipe in that profession
    local learned = 0
    for i = 1, (prof and n or 0) do
        local name, kind = ServiceInfo(i)
        if name and kind ~= "header" then
            T.offers[name] = true
            local spell
            local id = LinkItem(i)
            local named = byName[prof][name]
            for _, hit in ipairs(id and byItem[id] or {}) do
                -- two transmutes make Essence of Earth: of recipes for one item, the one named is the one
                if hit[1] == prof and (not spell or hit[2] == named) then spell = hit[2] end
            end
            if not spell and not id then spell = named end
            if spell then
                T.services[spell] = { index = i, type = kind, prof = prof }
                db.trainerSeen[spell] = true
                if here then Teach(db, spell, here) end
                local _, rank = GetTrainerServiceSkillReq(i)
                local cost = GetTrainerServiceCost and GetTrainerServiceCost(i)
                if rank and rank > 0 and db.learnRanks[spell] ~= rank then
                    -- How far our estimate was from the game's own number: a measure of how much Forever
                    -- moved away from what the recipe data implies.
                    local row = rowOf[spell]
                    if row and (row[4] or 0) == 0 then
                        local guess = math.max(1, (row[5] or 1) - 10)
                        local d = db.drift or { n = 0, sum = 0, worst = 0 }
                        d.n, d.sum = d.n + 1, d.sum + math.abs(rank - guess)
                        if math.abs(rank - guess) > math.abs(d.worst) then
                            d.worst, d.worstSpell = rank - guess, spell
                        end
                        db.drift = d
                    end
                    db.learnRanks[spell] = rank
                    learned = learned + 1
                end
                if cost and cost > 0 then
                    db.trainerCost = db.trainerCost or {}
                    db.trainerCost[spell] = cost
                end
                -- Abilities it asks for beyond the profession itself = a specialization.
                local cp = SW.CharProf(prof)
                for j = 1, GetTrainerServiceNumAbilityReq(i) or 0 do
                    local ability, has = GetTrainerServiceAbilityReq(i, j)
                    if ability and ability ~= SW.ProfName(prof) then
                        db.specReq[spell] = ability
                        if has then cp.specName = ability end
                    end
                end
            end
        end
    end
    if learned > 0 then
        local d = db.drift
        SW.dbg("trainer: learned the required skill of %d recipes%s", learned,
            d and d.n > 0 and (" (estimate off by %.1f on average over %d, worst %+d)"):format(d.sum / d.n, d.n, d.worst) or "")
        SW.Fire("TRAINER_FACTS")
    end
    SW.Fire("TRAINER_CHANGED")
end

-- Services at the open trainer that the current route uses and can be learned now.
function T.RouteServices(prof, route)
    local list = {}
    if not route or T.prof ~= prof then return list end
    local seen = {}
    for _, s in ipairs(route.steps) do
        local svc = T.services[s.spell]
        if svc and svc.type == "available" and not seen[s.spell] then
            seen[s.spell] = true
            list[#list + 1] = svc
        end
    end
    return list
end

function T.Train(list)
    if SW.CombatBlocked("train") then return end
    -- what they just learned has to be believed immediately, or the guide asks for it again
    C_Timer.After(0.5, function()
        SW.Prof.ScanKnownSpells()
        SW.Fire("RECIPES_CHANGED")
    end)
    -- Highest index first: learning a service can shift the ones after it.
    table.sort(list, function(a, b) return a.index > b.index end)
    for _, svc in ipairs(list) do BuyTrainerService(svc.index) end
end

-- Read what the player's own filters show. Once per trainer window, and only if they asked for it,
-- also read the hidden services: filters on, read, filters back, done - one blink, never a loop.
local function Scan()
    if busy then return end
    Read()
    if deepDone or SW.Settings().deepTrainerScan == false then return end
    deepDone = true
    -- NOT OUR TRAINER, NOT OUR FILTERS. TRAINER_SHOW fires for every trainer there is - class,
    -- pet, riding - and changing a filter from addon code marks that trainer's service list as
    -- addon-touched. The Train button runs through a secure path which then refuses, and the
    -- player is told an action was blocked and to disable their addons. It is not a Lua error,
    -- so it never reaches BugGrabber either; a tester hit it trying to train pet skills.
    --
    -- Read() has already decided whether this trainer teaches a profession we plan, by matching
    -- its services against our own recipe data. A pet trainer matches nothing, so T.prof is nil.
    -- Reading a trainer is harmless; altering one is not, so only ours is ever altered.
    if not T.prof then return end
    if not OpenAllFilters() then return end       -- already all visible: the read above was the deep one
    C_Timer.After(0.05, function()
        Read()
        RestoreFilters()
        SW.Fire("TRAINER_CHANGED")
    end)
end

SW.On("TRAINER_SHOW", function()
    deepDone = false
    SW.Debounce("trainer", 0.2, Scan)
end)
SW.On("TRAINER_UPDATE", function()
    if busy then return end                        -- our own filter change: not a reason to scan again
    SW.Debounce("trainer", 0.3, Scan)
end)
SW.On("TRAINER_CLOSED", function()
    RestoreFilters()
    deepDone = false
    wipe(T.services)
    wipe(T.offers)
    T.prof = nil
    SW.Fire("TRAINER_CHANGED")
end)

-- Whether any recipe is still recorded as taught at this place.
local function Teaches(db, key)
    for _, keys in pairs(db.taughtBy or {}) do
        for _, k in ipairs(keys) do
            if k == key then return true end
        end
    end
    return false
end

-- What the mining trainer left in saved data before Read() could tell it apart (2026-11-22): what a bar's
-- transmute needs and costs, who teaches it, and that trainer as the profession's. Runs at most once
-- (SkillwrightDB.migrations). A trainer recorded teaching a recipe of ours is real and stays; one we cannot
-- vouch for goes, and the next visit to a real one puts it back.
local function ForgetMiningTrainer()
    local db = SW.DB()
    if db.migrations.miningNotAlchemy then return end
    db.migrations.miningNotAlchemy = true
    for prof, data in pairs(SW.Data.professions) do
        local fooled, places = false, {}
        for _, r in ipairs(data[2]) do
            local spell = r[1]
            if SW.Data.smelting[r[2]] and db.trainerSeen[spell] then
                fooled = true
                for _, key in ipairs(db.taughtBy and db.taughtBy[spell] or {}) do places[key] = true end
                db.trainerSeen[spell], db.learnRanks[spell] = nil, nil
                if db.trainerCost then db.trainerCost[spell] = nil end
                if db.taughtBy then db.taughtBy[spell] = nil end
            end
        end
        if fooled then
            local last = db.trainers and db.trainers[prof]
            if last and last.who then
                local key = last.who .. "|" .. (last.zone or "?")
                if not Teaches(db, key) then db.trainers[prof], places[key] = nil, true end
            end
            for key in pairs(places) do
                if db.trainerPlaces and not Teaches(db, key) then db.trainerPlaces[key] = nil end
            end
        end
    end
end
SW.Listen("LOGIN", ForgetMiningTrainer)
