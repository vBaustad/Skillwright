-- Skillwright - shared UI building blocks, in the style of Blizzard's Options panel
-- (Forever swaps the art behind Blizzard's atlas names, so these come out in Forever's bronze).
local ADDON, SW = ...
local U = {}
SW.UI = U

function U.Window(name, parent, w, h, title)
    local f = CreateFrame("Frame", name, parent or UIParent, "SettingsFrameTemplate")
    f:SetSize(w, h)
    f:SetClampedToScreen(true)
    f:EnableMouse(true)
    f.NineSlice.Text:SetText(title or "")
    local bg = f:CreateTexture(nil, "BACKGROUND")
    bg:SetPoint("TOPLEFT", 7, -18)
    bg:SetPoint("BOTTOMRIGHT", -3, 3)
    bg:SetAtlas("heavybronze-frame-background")
    if f.Bg then f.Bg:Hide() end
    return f
end

function U.Tabs(parent, items, onSelect)
    local ctl = { buttons = {} }
    local prev
    for _, item in ipairs(items) do
        local b = CreateFrame("Button", nil, parent, "MinimalTabTemplate")
        b:SetHeight(33)
        b.value = item.value
        b.Text:SetText(item.label)
        b:SetWidth(b.Text:GetStringWidth() + 28)
        if prev then b:SetPoint("TOPLEFT", prev, "TOPRIGHT", 3, 0) end
        b:SetScript("OnClick", function() ctl:Select(item.value, true) end)
        ctl.buttons[#ctl.buttons + 1] = b
        prev = b
    end
    function ctl:SetPoint(...) self.buttons[1]:SetPoint(...) end
    function ctl:Select(value, fire)
        self.value = value
        for _, b in ipairs(self.buttons) do b:SetSelected(b.value == value) end
        if fire and onSelect then onSelect(value) end
    end
    return ctl
end

function U.Text(parent, template, justify, wrap)
    local fs = parent:CreateFontString(nil, "OVERLAY", template or "GameFontHighlightSmall")
    fs:SetJustifyH(justify or "LEFT")
    fs:SetWordWrap(wrap and true or false)
    return fs
end

function U.Button(parent, text, w, h)
    local b = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    b:SetSize(w or 80, h or 22)
    b:SetText(text)
    local fs = b:GetFontString()
    if fs then fs:SetFontObject("GameFontNormalSmall") end
    return b
end

function U.Checkbox(parent, label)
    local cb = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
    cb:SetSize(24, 24)
    local l = cb:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    l:SetPoint("LEFT", cb, "RIGHT", 3, 0)
    l:SetText(label)
    cb.label = l
    return cb
end

--- A small (i) that answers on hover. The settings page used to print two or three grey lines
--- under every switch - nine switches of that is a page you scroll past instead of reading.
--- Drawn with text rather than a texture on purpose: there is no (i) in this client's atlas table,
--- and the art files are not in our extract, so a texture name here could only be a guess.
function U.Info(parent, title, tip)
    local b = CreateFrame("Button", nil, parent)
    local fs = b:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
    fs:SetPoint("CENTER")
    fs:SetText("|cff8a8a8a(|r|cffffd100i|r|cff8a8a8a)|r")
    b:SetSize((fs:GetStringWidth() or 12) + 4, 16)
    b.fs, b.title, b.tip = fs, title, tip
    b:SetScript("OnEnter", function(self)
        if not self.tip then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        if self.title then GameTooltip:AddLine(self.title, 1, 0.82, 0.3) end
        GameTooltip:AddLine(self.tip, 0.85, 0.85, 0.85, true)
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    return b
end

-- Two or more choices in a row, like the Options panel's category list.
function U.Segmented(parent, items, width, onSelect)
    local ctl = CreateFrame("Frame", nil, parent)
    local segW = math.floor(width / #items)
    ctl:SetSize(segW * #items, 22)
    ctl.buttons = {}
    for i, item in ipairs(items) do
        local b = CreateFrame("Button", nil, ctl)
        b:SetSize(segW - 2, 22)
        b:SetPoint("LEFT", (i - 1) * segW, 0)
        -- A plain colour, not an atlas: an atlas that is missing in this client fails silently and
        -- the control then has no visible selection at all, which is how it shipped.
        b.bg = b:CreateTexture(nil, "BACKGROUND")
        b.bg:SetAllPoints()
        b.bg:SetColorTexture(1, 0.82, 0.2, 0.16)
        b.edge = b:CreateTexture(nil, "ARTWORK")
        b.edge:SetPoint("BOTTOMLEFT", 2, 0)
        b.edge:SetPoint("BOTTOMRIGHT", -2, 0)
        b.edge:SetHeight(2)
        b.edge:SetColorTexture(1, 0.82, 0.2, 0.9)
        local hl = b:CreateTexture(nil, "HIGHLIGHT")
        hl:SetAllPoints()
        hl:SetAtlas("Options_List_Hover")
        local fs = b:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        fs:SetPoint("CENTER")
        fs:SetText(item.label)
        b.fs = fs
        b.value = item.value
        b:SetScript("OnClick", function() ctl:Select(item.value, true) end)
        if item.tooltip then
            b:SetScript("OnEnter", function(self)
                GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
                -- whatever the button says right now, and the reason it says it
                GameTooltip:AddLine(self.fs:GetText() or item.label, 1, 0.82, 0.3)
                GameTooltip:AddLine(self.altTooltip or item.tooltip, 0.85, 0.85, 0.85, true)
                GameTooltip:Show()
            end)
            b:SetScript("OnLeave", function() GameTooltip:Hide() end)
        end
        ctl.buttons[i] = b
    end
    function ctl:Select(value, fire)
        self.value = value
        for _, b in ipairs(self.buttons) do
            local on = b.value == value
            b.bg:SetShown(on)
            b.edge:SetShown(on)
            -- white on the one you are using, grey on the one you are not. The old pair was
            -- GameFontHighlight against GameFontNormal - white against gold - which reads as two
            -- styles of label rather than on against off.
            b.fs:SetFontObject(on and "GameFontHighlightSmall" or "GameFontDisableSmall")
        end
        if fire and onSelect then onSelect(value) end
    end
    ctl:Select(items[1].value)
    return ctl
end

function U.Heading(parent, text)
    local fs = parent:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    fs:SetText(text)
    local line = parent:CreateTexture(nil, "ARTWORK")
    line:SetAtlas("Options_HorizontalDivider")
    line:SetHeight(1)
    line:SetPoint("LEFT", fs, "RIGHT", 6, 0)
    line:SetPoint("RIGHT", parent, "RIGHT", -4, 0)
    fs.line = line
    return fs
end

-- A vertical scroll area; content goes on .child, whose height the caller sets after layout.
function U.Scroll(parent)
    local sf = CreateFrame("ScrollFrame", nil, parent, "ScrollFrameTemplate")
    local child = CreateFrame("Frame", nil, sf)
    child:SetSize(1, 1)
    sf:SetScrollChild(child)
    sf:SetScript("OnSizeChanged", function(self, w) child:SetWidth(w) end)
    sf.child = child
    return sf
end

-- ---------------------------------------------------------------------------
-- Items and recipes
-- ---------------------------------------------------------------------------
function U.ItemName(id)
    return SW.ItemName(id)
end

function U.ItemIcon(id)
    return (C_Item.GetItemIconByID and C_Item.GetItemIconByID(id)) or 134400
end

function U.ItemQualityColor(id)
    local q = C_Item.GetItemQualityByID and C_Item.GetItemQualityByID(id)
    local c = q and ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[q]
    return c and c.hex or "|cffffffff"
end

-- Spell names don't change once the client knows them, so they are remembered: the route and shopping
-- lists ask for every row on every refresh.
local spellNames = {}
function U.RecipeName(spell)
    local cached = spellNames[spell]
    if cached then return cached end
    local name = C_Spell.GetSpellName and C_Spell.GetSpellName(spell)
    if name then
        spellNames[spell] = name
        return name
    end
    return "recipe " .. spell
end

-- HOW TO GET A RECIPE you do not have, from the data (SW.RecipeOrigin): a word for the list row, and the
-- lines for its tooltip. Vendors and quests of your own faction first; the other faction's are named
-- only when they are all there is, and say so. NPC and quest names are the data's (English: the client
-- cannot look up one it has not met); zones come from the client, in the player's own language.
local ORIGIN_WORD = { v = "vendor", m = "favor", q = "quest", d = "drop", o = "chest", f = "fishing", p = "pickpocket",
                      c = "crafted" }
local FAVOR = 3402           -- Merchant's Favor (currencytypes, build 70959)

function U.OriginWord(spell)
    local src = SW.RecipeOrigin(spell)
    local k = src and src.k or ""
    for i = 1, #k do
        local word = ORIGIN_WORD[k:sub(i, i)]
        if word then return word end
    end
    return nil
end

-- A zone is an AreaID, named by the client in the player's language - or, the few the client has no
-- area for, the name itself.
local function ZoneName(zone)
    if type(zone) == "string" then return zone ~= "" and zone or nil end
    if not zone or zone == 0 or not (C_Map and C_Map.GetAreaInfo) then return nil end
    local ok, name = pcall(C_Map.GetAreaInfo, zone)
    return ok and type(name) == "string" and name ~= "" and name or nil
end

-- "Name (Zone)", and for a drop the chance: "Riptear (Tirisfal Glades, 0.98%)"
local function Who(row, chance)
    local bits = {}
    bits[#bits + 1] = ZoneName(row[3])
    local pct = chance and tonumber(row[4])
    if pct and pct > 0 then bits[#bits + 1] = ("%.2g%%"):format(pct) end
    return #bits > 0 and ("%s (%s)"):format(row[2], table.concat(bits, ", ")) or row[2]
end

local function Names(rows, max, chance)
    local out = {}
    for i = 1, math.min(#rows, max) do out[#out + 1] = Who(rows[i], chance) end
    local text = table.concat(out, ", ")
    if #rows > max then text = text .. (" and %d more"):format(#rows - max) end
    return text
end

local function FavorName()
    local ok, info = pcall(function()
        return C_CurrencyInfo and C_CurrencyInfo.GetCurrencyInfo and C_CurrencyInfo.GetCurrencyInfo(FAVOR)
    end)
    return ok and type(info) == "table" and type(info.name) == "string" and info.name ~= "" and info.name
        or "Merchant's Favor"
end

-- rows this character's faction can use, and the rest. A row with no faction ("" unknown, or AH) is
-- everyone's.
local function ByFaction(rows, at)
    local mine = UnitFactionGroup and UnitFactionGroup("player")
    local letter = (mine == "Alliance" and "A") or (mine == "Horde" and "H") or nil
    local own, other = {}, {}
    for _, r in ipairs(rows or {}) do
        local f = r[at] or ""
        if not letter or f == "" or f:find(letter, 1, true) then own[#own + 1] = r else other[#other + 1] = r end
    end
    local otherName = (letter == "A" and "Horde") or (letter == "H" and "Alliance") or "the other faction"
    return own, other, otherName
end

-- Where to buy a plan the route counts on buying, in one line for a card: "Magnus Frostwake (Western
-- Plaguelands) - 1g". nil when no vendor of this faction is known to sell it.
function U.PlanVendor(spell)
    local src = SW.RecipeOrigin(spell)
    if not src or not src.p then return nil end
    local cost = SW.MoneyShort and (" |cff8a8a8a- %s|r"):format(SW.MoneyShort(src.p)) or ""
    if src.vc then return "a vendor in any capital city" .. cost end
    local own = ByFaction(src.v, 4)
    if #own == 0 then return nil end
    return Names(own, 2) .. cost
end

function U.OriginLines(tt, spell)
    local src = SW.RecipeOrigin(spell)
    if not src then return false end
    local k = src.k or ""
    local function has(c) return k:find(c, 1, true) ~= nil end
    local function line(label, text)
        tt:AddLine(("|cffffd100%s:|r %s"):format(label, text), 0.9, 0.9, 0.9, true)
    end
    tt:AddLine(" ")
    tt:AddLine("How to get the recipe", 1, 0.82, 0)
    -- what it costs at the vendor: an item when it is paid in one, else the price
    local price = src.vi and ("%d %s"):format(src.vi[2] or 1, src.vi[1] or "?")
        or (src.p and SW.MoneyShort and SW.MoneyShort(src.p)) or nil
    local cost = price and (" |cff8a8a8a- %s|r"):format(price) or ""
    if src.v then
        local own, other, otherName = ByFaction(src.v, 4)
        if #own > 0 then
            line("Sold by", Names(own, 3) .. cost)
        else
            line("Sold by", Names(other, 3) .. cost .. (" |cffff8040- %s only|r"):format(otherName))
        end
    end
    if src.vc then
        line("Sold by", "a vendor in every capital city" .. cost)
    elseif has("v") and not src.v then
        line("Sold by", "a vendor - we don't know which one yet" .. cost)
    end
    if src.m then
        local own, other, otherName = ByFaction(src.m, 4)
        local amount = (src.ma or 0) > 0 and (" |cff8a8a8a- %d|r"):format(src.ma) or ""
        if #own > 0 then
            line(FavorName(), Names(own, 2) .. amount)
        else
            line(FavorName(), Names(other, 2) .. amount .. (" |cffff8040- %s only|r"):format(otherName))
        end
    end
    if src.r then line("Needs", src.r) end
    if src.q then
        local own, other, otherName = ByFaction(src.q, 5)
        local rows = #own > 0 and own or other
        local q = rows[1]
        line("Quest", q[2] .. (((q[3] or 0) > 0) and (" (level %d)"):format(q[3]) or "")
            .. (#rows > 1 and (" and %d more"):format(#rows - 1) or "")
            .. (#own == 0 and (" |cffff8040- %s only|r"):format(otherName) or ""))
    elseif has("q") then
        line("Quest", "a quest gives it")
    end
    if src.d then
        local more = (src.dn or #src.d) - #src.d
        line("Drops from", Names(src.d, 3, true) .. (more > 0 and (" and %d more"):format(more) or ""))
    end
    if src.dz then
        local zones = {}
        for _, z in ipairs(src.dz) do zones[#zones + 1] = ZoneName(z) end
        if #zones > 0 then line("Drops in", table.concat(zones, ", ")) end
    end
    if src.w then
        local levels = src.wl and ("creatures level %d to %d"):format(src.wl[1], src.wl[2])
        if src.d then
            if levels then line("World drop", "also from other " .. levels) end
        else
            line("Drops", levels and ("a world drop, from " .. levels) or "a world drop - many creatures can carry it")
        end
    end
    if src.o then line("Found in", Names(src.o, 2)) end
    if has("f") then line("Fishing", "it can be fished up") end
    if has("p") then line("Pickpocket", "rogues can steal it") end
    return true
end

-- Icon of what a recipe makes (the enchant's spell icon for enchants).
function U.RecipeIcon(item, spell)
    if item and item > 0 then return U.ItemIcon(item) end
    return (spell and C_Spell.GetSpellTexture and C_Spell.GetSpellTexture(spell)) or 134400
end

function U.ItemLink(id)
    local _, link = C_Item.GetItemInfo(id)
    return link
end

-- Shift-click an item into chat (or any other modified click the game supports).
function U.HandleItemClick(id)
    local link = id and U.ItemLink(id)
    if link and IsModifiedClick() then HandleModifiedItemClick(link) return true end
end

-- Small icon button that shows an item's (or spell's) real tooltip and links on shift-click.
function U.IconButton(parent, size)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(size, size)
    local t = b:CreateTexture(nil, "ARTWORK")
    t:SetAllPoints()
    t:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    b.tex = t
    local hl = b:CreateTexture(nil, "HIGHLIGHT")
    hl:SetAllPoints()
    hl:SetColorTexture(1, 1, 1, 0.15)
    b:SetScript("OnEnter", function(self)
        if not self.item and not self.spell then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        if self.item and self.item > 0 then GameTooltip:SetItemByID(self.item) else GameTooltip:SetSpellByID(self.spell) end
        if self.extra then self.extra(GameTooltip) end
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    b:SetScript("OnClick", function(self)
        if self.item and self.item > 0 then U.HandleItemClick(self.item) end
    end)
    function b:Set(item, spell, extra)
        self.item, self.spell, self.extra = item, spell, extra
        if item or spell then self.tex:SetTexture(U.RecipeIcon(item, spell)) end
    end
    return b
end

-- Difficulty colours, as the profession window shows them.
U.COLOR = { orange = "ffff8040", yellow = "ffffff00", green = "ff40bf40", grey = "ff808080" }

function U.Colored(color, text)
    return "|c" .. (U.COLOR[color] or "ffffffff") .. text .. "|r"
end
