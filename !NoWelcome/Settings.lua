local _, addon = ...
local Policy = addon.Policy

function addon.CreateSettings()
    if addon.panel or not Settings or not Settings.RegisterCanvasLayoutCategory then return end
    local panel = CreateFrame("Frame")
    panel.name = "NoWelcome"
    panel:Hide()
    local title = panel:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", 20, -16)
    title:SetText("NoWelcome")
    local help = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    help:SetPoint("TOPLEFT", 20, -46)
    help:SetPoint("TOPRIGHT", -24, -48)
    help:SetJustifyH("LEFT")
    help:SetText("Choose which addons can speak when you log in.\nAccount-Wide · Checked means allowed.")
    local divider = panel:CreateTexture(nil, "ARTWORK")
    divider:SetPoint("TOPLEFT", 20, -83)
    divider:SetPoint("TOPRIGHT", -24, -83)
    divider:SetHeight(1)
    divider:SetColorTexture(0.58, 0.46, 0.24, 0.7)
    local label = panel:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    label:SetPoint("TOPLEFT", 20, -98)
    label:SetText("Search Addons")
    local search = CreateFrame("EditBox", nil, panel, "InputBoxTemplate")
    search:SetPoint("TOPLEFT", 26, -119)
    search:SetPoint("TOPRIGHT", -276, -119)
    search:SetHeight(26)
    search:SetAutoFocus(false)
    search:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    local footer = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    footer:SetPoint("BOTTOMLEFT", 20, 14)
    footer:SetPoint("BOTTOMRIGHT", -32, 16)
    footer:SetHeight(52)
    footer:SetJustifyH("LEFT")
    footer:SetText("Unchecked addons have identifiable startup chat hidden. Other notices may also be hidden during startup. Some messages cannot be identified; protected chat-history sources pass through.")
    local counts = panel:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    counts:SetPoint("TOPLEFT", 20, -158)
    local showing = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    showing:SetPoint("TOPRIGHT", -40, -158)
    local session = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    session:SetPoint("TOPLEFT", 20, -175)
    session:SetJustifyH("LEFT")
    local hint = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    hint:SetPoint("TOPRIGHT", -40, -175)
    hint:SetJustifyH("RIGHT")
    local surface = panel:CreateTexture(nil, "BACKGROUND")
    surface:SetPoint("TOPLEFT", 16, -191)
    surface:SetPoint("BOTTOMRIGHT", -20, 101)
    surface:SetColorTexture(0.04, 0.045, 0.05, 0.82)
    local scroll = CreateFrame("ScrollFrame", nil, panel, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", 24, -197)
    scroll:SetPoint("BOTTOMRIGHT", -40, 107)
    local content = CreateFrame("Frame", nil, scroll)
    content:SetSize(420, 1)
    scroll:SetScrollChild(content)
    local rows = {}
    -- The addon list is enumerated once per panel show; search and clicks reuse the cache.
    local cachedEntries
    local function entries()
        if not cachedEntries then cachedEntries = addon.ListAddons() end
        return cachedEntries
    end
    local function sessionText()
        local hidden = addon.SessionHidden and addon.SessionHidden() or 0
        if hidden == 1 then return "This session: 1 startup message hidden." end
        return string.format("This session: %d startup messages hidden.", hidden)
    end
    local function updateCounts(list)
        local muted = 0
        for _, entry in ipairs(list) do
            if not Policy.IsAllowed(addon.db, entry.folder) then muted = muted + 1 end
        end
        counts:SetText(string.format("%d Addons · %d Muted", #list, muted))
        session:SetText(sessionText())
        hint:SetText(muted == 0 and "Nothing is muted yet. Uncheck an addon to mute it." or "")
    end
    -- The host calls this after each hidden message so an open panel stays current.
    addon.RefreshSessionStatus = function()
        session:SetText(sessionText())
    end
    local function refresh()
        local query = search:GetText():lower()
        local list = entries()
        local visible = 0
        for _, entry in ipairs(list) do
            if query == "" or entry.title:lower():find(query, 1, true) or entry.folder:lower():find(query, 1, true) then
                visible = visible + 1
                local row = rows[visible]
                if not row then
                    row = CreateFrame("CheckButton", nil, content, "InterfaceOptionsCheckButtonTemplate")
                    row:SetPoint("TOPLEFT", 0, -(visible - 1) * 36 - 3)
                    row.hint = row:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
                    row.Text:ClearAllPoints()
                    row.Text:SetPoint("TOPLEFT", row, "TOPRIGHT", 5, -1)
                    row.Text:SetWordWrap(false)
                    row.Text:SetHeight(16)
                    row.hint:SetPoint("TOPLEFT", row.Text, "BOTTOMLEFT", 0, -2)
                    row.hint:SetWordWrap(false)
                    row.hint:SetHeight(12)
                    row:SetScript("OnClick", function(self)
                        Policy.SetAllowed(addon.db, self.folder, self:GetChecked() == true)
                        updateCounts(entries())
                    end)
                    rows[visible] = row
                end
                row.folder = entry.folder
                row.Text:SetText(entry.title)
                row.Text:SetWidth(math.max(150, content:GetWidth() - 42))
                row.Text:SetJustifyH("LEFT")
                row.hint:SetText(entry.title ~= entry.folder and entry.folder or "")
                row.hint:SetWidth(math.max(150, content:GetWidth() - 42))
                row.hint:SetJustifyH("LEFT")
                row:SetChecked(Policy.IsAllowed(addon.db, entry.folder))
                row:Show()
            end
        end
        for i = visible + 1, #rows do rows[i]:Hide() end
        content:SetHeight(math.max(1, visible * 36))
        scroll:SetVerticalScroll(0)
        updateCounts(list)
        showing:SetText(string.format("Showing %d of %d", visible, #list))
    end
    local function setAll(allowed)
        cachedEntries = addon.ListAddons()
        for _, entry in ipairs(cachedEntries) do
            Policy.SetAllowed(addon.db, entry.folder, allowed)
        end
        refresh()
    end
    local checkAll = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
    checkAll:SetPoint("TOPRIGHT", -152, -119)
    checkAll:SetSize(110, 24)
    checkAll:SetText("Check All")
    checkAll:SetScript("OnClick", function() setAll(true) end)
    local uncheckAll = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
    uncheckAll:SetPoint("TOPRIGHT", -34, -119)
    uncheckAll:SetSize(110, 24)
    uncheckAll:SetText("Uncheck All")
    uncheckAll:SetScript("OnClick", function() setAll(false) end)
    local scope = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    scope:SetPoint("BOTTOMLEFT", 20, 73)
    scope:SetPoint("BOTTOMRIGHT", -32, 73)
    scope:SetJustifyH("LEFT")
    scope:SetText("Check All and Uncheck All include search-hidden rows. Choices save for your next login or reload.")
    scroll:SetScript("OnSizeChanged", function(_, width)
        content:SetWidth(math.max(180, width - 12))
        for _, row in ipairs(rows) do
            row.Text:SetWidth(math.max(150, content:GetWidth() - 42))
            row.hint:SetWidth(math.max(150, content:GetWidth() - 42))
        end
    end)
    search:SetScript("OnTextChanged", refresh)
    panel:SetScript("OnShow", function()
        cachedEntries = nil
        refresh()
    end)
    local category = Settings.RegisterCanvasLayoutCategory(panel, panel.name)
    Settings.RegisterAddOnCategory(category)
    addon.panel, addon.search, addon.rows, addon.scroll = panel, search, rows, scroll
    addon.checkAll, addon.uncheckAll = checkAll, uncheckAll
    addon.counts, addon.showing = counts, showing
    addon.session, addon.hint = session, hint
end
