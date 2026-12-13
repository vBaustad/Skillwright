-- Skillwright - the settings, built the same way into the guide's Settings tab and into the page under
-- Blizzard's Options > AddOns, so the two can't drift apart. The shared YippYapp page is gone, so the one
-- choice it carried for us - whether Skillwright is in the YippYapp minimap button - is here, and so is
-- the help text that used to be a welcome page of its own.
--
-- Every element is anchored below the one before it, so wrapped text of any length leaves neither gaps nor
-- overlaps, at the guide tab's width as well as the wider Options page.
local ADDON, SW = ...
local U = SW.UI
local Plan = SW.Plan
local Page = {}
SW.SettingsPage = Page

local GREY = "|cff9a9a9a"

-- The help that used to be Skillwright's page in the shared welcome window. It sits at the bottom of
-- this page: whoever opens settings came for the switches and scrolls for the rest. The last two
-- sections were already on this page under their own "Good to know" heading, which is why they read
-- as one block now instead of appearing twice under two headings of the same name.
local HELP = {
    { "What it does",
      "Plans your profession from your current skill to 300 from the game's own recipe data: which recipe to "
      .. "make, how many, the materials and the cost. Pick |cffffd100Cheapest|r or |cffffd100Fastest|r; recipes "
      .. "with vendor materials come first, and tools like enchanting rods get their own steps." },
    { "Getting started",
      "Open your profession window and the guide opens beside it - or click the Skillwright icon on the "
      .. "minimap (behind the YippYapp button if you use several YippYapp addons), or type |cffffd100/skw|r. "
      .. "Craft from the Now tab; Route and Shopping show the rest. Settings: the guide's Settings tab "
      .. "(|cffffd100/skw config|r or right-click the icon), or Options > AddOns > Skillwright." },
    { "Trainers, vendors and the auction house",
      "Visit a trainer and Skillwright learns what each recipe needs and offers to train your route. At a vendor "
      .. "it buys what you're short of. At the auction house, |cffffd100Scan prices|r gives Cheapest real prices."
      .. "\n\n|cffffd100Prices|r come from Auctionator or TSM when installed, else from your own scan. Without "
      .. "them only vendor prices are known - nothing else is guessed, and the guide shows the shortest route "
      .. "instead of the cheapest." },
    { "Good to know",
      "|cffffd100Trainer recipes:|r Skillwright knows the skill nearly every one needs. The few it doesn't "
      .. "know it estimates (marked estimated) until you see them at a trainer."
      .. "\n\n|cffffd100Plans a vendor sells|r for gold are planned from the start, and so are plans on the "
      .. "auction house when they make Cheapest cheaper. Every one is on the Shopping tab. |cffffd100Recipes you "
      .. "have to find|r - behind reputation, or not on the auction house - are planned once you know them. On "
      .. "the Route tab, point at one under Find the recipe to see who sells it, which quest gives it or what "
      .. "drops it. Built from WoW: Forever data." },
}

function Page.Build(f)
    local sf = U.Scroll(f)
    sf:SetPoint("TOPLEFT", 0, 0)
    sf:SetPoint("BOTTOMRIGHT", -22, 0)
    local p = sf.child
    f.sf, f.p = sf, p
    f.checks = {}

    local last, lastX = nil, 0
    -- Put `w` under the previous element at indent `x`; `stretch` makes text use the full width.
    local function place(w, x, gap, stretch)
        w:ClearAllPoints()
        if last then
            w:SetPoint("TOPLEFT", last, "BOTTOMLEFT", x - lastX, -(gap or 0))
        else
            w:SetPoint("TOPLEFT", p, "TOPLEFT", x, -(gap or 0))
        end
        if stretch then w:SetPoint("RIGHT", p, "RIGHT", -8, 0) end
        last, lastX = w, x
        return w
    end
    local function text(str, template, x, gap)
        local fs = U.Text(p, template or "GameFontHighlightSmall", "LEFT", true)
        fs:SetText(str)
        return place(fs, x or 4, gap, true)
    end
    local function heading(str)
        return place(U.Heading(p, str), 2, 18)
    end
    -- A checkbox, with whatever needs explaining behind an (i) beside it. key = a Settings()
    -- field. The explanation used to be two or three grey lines under every switch, which turned
    -- a page of nine switches into a page of prose you scroll through to find them.
    local function checkbox(label, key, explain, after)
        local cb = U.Checkbox(p, label)
        cb.key = key
        cb:SetScript("OnClick", function(self)
            SW.Settings()[key] = self:GetChecked() and true or false
            if after then after() end
        end)
        f.checks[#f.checks + 1] = cb
        place(cb, 4, 8)
        if explain then
            cb.info = U.Info(p, label, explain)
            cb.info:SetPoint("LEFT", cb.label, "RIGHT", 4, 0)
        end
        return cb
    end

    -- Title and what it is
    local title = p:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    title:SetJustifyH("LEFT")
    title:SetText(("Skillwright %sv%s|r"):format(GREY, SW.VERSION))
    place(title, 4, 6)
    local subtitle = text("The cheapest or fastest route to max profession skill, planned from the game's "
        .. "own recipe data and your prices.", "GameFontHighlight", 4, 4)
    -- Options > AddOns puts an "Open the guide" button in this corner. Only the first two lines run
    -- that high, so only they give way to it - the rest of the page uses the full width.
    f.subtitle = subtitle
    if f.headerRight then
        subtitle:SetPoint("RIGHT", p, "RIGHT", -8 - f.headerRight, 0)
    end

    -- Route: what the plan looks like
    heading("Route")
    local modeRow = CreateFrame("Frame", nil, p)
    modeRow:SetHeight(24)
    place(modeRow, 4, 8, true)
    local modeLabel = U.Text(modeRow, "GameFontHighlight")
    modeLabel:SetPoint("LEFT", 0, 0)
    modeLabel:SetText("Plan for")
    f.mode = U.Segmented(modeRow, {
        { value = "cheap", label = "Cheapest", tooltip = "The least gold per skill point, from market prices." },
        { value = "fast", label = "Fastest", tooltip = "The fewest crafts per skill point." },
    }, 180, function(v) SW.SetMode(v) end)
    f.mode:SetPoint("LEFT", 70, 0)

    -- Fastest counts crafts. The two sentences that used to be here described a tolerance and
    -- then a material tie-break, and both are gone: the user's rule is that Fastest does not read
    -- price of any kind, and "which materials are easier to come by" was vendor sell value wearing
    -- a friendlier name. What is left sits on the (i), not above the buttons it describes.
    local modeInfo = U.Info(modeRow, "Plan for",
        "Fastest is the fewest crafts, and never more than that. It reads no prices at all and asks "
        .. "nothing about your gold - it assumes you can buy or farm what a step needs - so the "
        .. "Fastest route is the same for everyone.\n\nCheapest is the mode that spends your money, "
        .. "and the one that asks what things cost.")
    modeInfo:SetPoint("LEFT", f.mode, "RIGHT", 6, 0)
    checkbox("Prefer materials from vendors", "preferVendor",
        "Recipes whose materials you can simply buy come first, even if that means a few more crafts.",
        function() Plan.Invalidate(nil, "the vendor-materials setting changed", true) end)
    checkbox("Use materials I already have", "useOwned",
        "Steps you can already make from what's in your bags or bank come first. Valuable (over 1g each) or "
        .. "rare materials are never counted as free.",
        function() Plan.Invalidate(nil, "the use-my-materials setting changed", true) end)
    checkbox("Plans from the auction house", "ahPlans",
        "Cheapest uses a plan no vendor sells - one that drops, or comes from a quest - when the auction house "
        .. "has it and it makes the route more than 1g cheaper. Off: only plans a vendor sells. Every plan to "
        .. "buy is on the Shopping tab.",
        function() Plan.Invalidate(nil, "the auction-house plans setting changed", true) end)
    -- Specialization: only Leatherworking and Engineering have one, so the profession it belongs to is
    -- always named (and picked here when the character has both).
    local spec = CreateFrame("Frame", nil, p)
    spec:SetHeight(1)
    place(spec, 4, 8, true)
    f.specBox = spec
    f.specLabel = U.Text(spec, "GameFontHighlight")
    f.specLabel:SetPoint("TOPLEFT", 0, 0)
    f.specProfBtn = CreateFrame("Button", nil, spec)
    f.specProfBtn:SetHeight(20)
    f.specProfBtn:SetPoint("LEFT", f.specLabel, "RIGHT", 6, 0)
    f.specProfText = U.Text(f.specProfBtn, "GameFontNormal")
    f.specProfText:SetPoint("LEFT", 0, 0)
    f.specProfArrow = f.specProfBtn:CreateTexture(nil, "ARTWORK")
    f.specProfArrow:SetAtlas("common-dropdown-a-button")
    f.specProfArrow:SetSize(16, 16)
    f.specProfArrow:SetPoint("LEFT", f.specProfText, "RIGHT", 2, -1)
    local hl = f.specProfBtn:CreateTexture(nil, "HIGHLIGHT")
    hl:SetAllPoints()
    hl:SetAtlas("Options_List_Hover")

    -- The guide window
    heading("Guide window")
    checkbox("Open with the profession window", "autoOpen",
        "The guide opens and closes with your profession window. If you close it yourself, it stays "
        .. "closed until you open it again with the Skillwright tab on that window.")
    checkbox("Attach to the profession window", "attach",
        "It sits beside the profession window and moves with it. Drag it away to place it anywhere.",
        function() SW.Anchor() end)
    checkbox("Minimal window", "minimal",
        "Just the recipe to make, its materials and the Craft button. The - / + button by the close button "
        .. "switches too.", function() SW.SetMinimal(SW.Settings().minimal) end)

    checkbox("Auction price on item tooltips", "tooltipPrice",
        "One line on any item tooltip with what the auction house wants for it, and where that number "
        .. "came from. Nothing is shown for items we have no price for. Off unless you ask: if you run "
        .. "Auctionator or TSM they already put that number there.")
    checkbox("Disenchant results on item tooltips", "tooltipDisenchant",
        "For an enchanter, one line with what disenchanting items like this has actually given you - "
        .. "counted from your own disenchants, not a table. Nothing is shown until there is something "
        .. "to show.")

    -- Blizzard's profession window
    heading("Profession window")
    checkbox("Mark what you can make with a *", "recipeMarks",
        "A gold * beside every recipe you have all the materials for, apart from what a vendor sells. "
        .. "With Blizzard's [3] beside it you can make it now; without, buy the vendor materials first.",
        function() SW.RecipeMarks.Refresh() end)

    -- Trainers
    heading("Trainers")
    checkbox("Read everything a trainer teaches", "deepTrainerScan",
        "Once per trainer, Skillwright also reads what you can't learn yet, to get the real skill each "
        .. "recipe needs. The trainer's list blinks once while it does. Your own filters are put back.")

    -- Enchanting
    heading("Enchanting")
    checkbox("Say Yes to \"replace enchant\" automatically", "autoReplaceEnchant",
        "Only for enchants you start from Skillwright's own Craft button. One you start in the "
        .. "profession window always asks, because there we do not know what you picked - and gear "
        .. "you are wearing asks too, since that enchant is probably one you want, unless the new enchant is "
        .. "the same one.")

    -- YippYapp: one grouped minimap button for the suite, and whether we are in it. Not a Settings()
    -- field - the library owns that state - so it is set and read on its own, not through f.checks.
    local LIB = SW.LIB
    if LIB.SetMinimapButtonShown and LIB.IsMinimapButtonShown then
        heading("YippYapp")
        local cb = U.Checkbox(p, "Show Skillwright on the minimap")
        cb:SetScript("OnClick", function(self)
            LIB.SetMinimapButtonShown("Skillwright", self:GetChecked() and true or false)
        end)
        place(cb, 4, 8)
        f.minimapCheck = cb
        cb.info = U.Info(p, "Show Skillwright on the minimap",
            "YippYapp addons share one minimap button. This is whether Skillwright is in it - the "
            .. "guide also opens from your profession window and from /skw.")
        cb.info:SetPoint("LEFT", cb.label, "RIGHT", 4, 0)
    end
    text(GREY .. "|cffffd100/skw|r opens the guide, |cffffd100/skw config|r these settings.\n"
        .. "Part of YippYapp - addons for WoW: Forever that work even better together.|r", nil, 4, 12)
    f.lastWidget = last
end

-- Fit the scroll child to what was laid out (heights of wrapped text are only known once shown).
local function FitHeight(f)
    local top, bottom = f.p:GetTop(), f.lastWidget and f.lastWidget:GetBottom()
    if not (top and bottom) then f.p:SetHeight(900) return end
    local y = -(top - bottom) - 18
    -- The help is laid out here and not in Build because AddHelp wraps to the page's real width, and
    -- at Build time the page has no width to wrap to. Calling it again replaces the text.
    local LIB = SW.LIB
    if LIB and LIB.AddHelp then y = LIB.AddHelp(f.p, HELP, y) end
    f.p:SetHeight(-y + 16)
end

function Page.Refresh(f, prof)
    for _, cb in ipairs(f.checks) do cb:SetChecked(SW.Settings()[cb.key] and true or false) end
    if f.minimapCheck and SW.LIB.IsMinimapButtonShown then
        f.minimapCheck:SetChecked(SW.LIB.IsMinimapButtonShown("Skillwright"))
    end
    f.mode:Select(SW.Settings().mode)

    -- Which profession the specialization belongs to: the one the guide last showed when it has one,
    -- else the character's first. Never guessed silently - the name is always on screen.
    local owned = {}
    for _, id in ipairs(SW.Prof.Mine()) do
        if SW.PROFESSIONS[id] and SW.PROFESSIONS[id].specs then owned[#owned + 1] = id end
    end
    local wanted = prof or f.specProf or SW.DefaultProf()
    local specProf
    for _, id in ipairs(owned) do
        if id == wanted then specProf = id end
    end
    if not specProf and f.specProf then
        for _, id in ipairs(owned) do
            if id == f.specProf then specProf = id end
        end
    end
    specProf = specProf or owned[1]
    f.specProf = specProf
    prof = specProf
    local specs = prof and SW.PROFESSIONS[prof] and SW.PROFESSIONS[prof].specs
    if f.spec then f.spec:Hide() end
    if specs then
        f.specLabel:SetText("Specialization for")
        f.specLabel:Show()
        f.specProfText:SetText(SW.ProfName(prof))
        f.specProfBtn:SetWidth(f.specProfText:GetStringWidth() + (#owned > 1 and 22 or 4))
        f.specProfArrow:SetShown(#owned > 1)
        f.specProfBtn:SetShown(true)
        f.specProfBtn:SetScript("OnClick", (#owned > 1) and function(self)
            MenuUtil.CreateContextMenu(self, function(_, root)
                root:CreateTitle("Specialization for")
                for _, id in ipairs(owned) do
                    root:CreateRadio(SW.ProfName(id), function() return f.specProf == id end, function()
                        f.specProf = id
                        Page.Refresh(f, id)
                    end)
                end
            end)
        end or nil)
        f.specProfBtn:SetEnabled(#owned > 1)
        f.specCtl = f.specCtl or {}
        local ctl = f.specCtl[prof]
        if not ctl then
            local items = { { value = "none", label = "None" } }
            for _, s in ipairs(specs) do items[#items + 1] = { value = s, label = s } end
            ctl = U.Segmented(f.specBox, items, math.min(80 * #items, 300), function(v)
                SW.CharProf(prof).spec = (v ~= "none") and v or nil
                Plan.Invalidate(prof, "you picked a specialization", true)
            end)
            ctl:SetPoint("TOPLEFT", f.specLabel, "BOTTOMLEFT", 0, -4)
            f.specCtl[prof] = ctl
        end
        ctl:Select(Plan.Spec(prof) or "none")
        ctl:Show()
        f.spec = ctl
        f.specBox:SetHeight(44)
    else
        f.specLabel:Hide()
        f.specProfBtn:Hide()
        f.specBox:SetHeight(1)
    end
    FitHeight(f)
    C_Timer.After(0, function() FitHeight(f) end)
end
