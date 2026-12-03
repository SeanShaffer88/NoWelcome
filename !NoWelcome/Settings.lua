local _, addon = ...
local Policy = addon.Policy

function addon.CreateSettings()
    if addon.panel or not Settings or not Settings.RegisterCanvasLayoutCategory then return end
    local panel = CreateFrame("Frame")
    panel.name = "NoWelcome"
    panel:Hide()
    local title = panel:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", 16, -16)
    title:SetText("NoWelcome")
    local help = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    help:SetPoint("TOPLEFT", 16, -48)
    help:SetPoint("TOPRIGHT", -24, -48)
    help:SetJustifyH("LEFT")
    help:SetText("Checked addons may show startup messages. Changes save for your account and apply on your next login or UI reload.")
    local label = panel:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    label:SetPoint("TOPLEFT", 16, -94)
    label:SetText("Search Addons")
    local search = CreateFrame("EditBox", nil, panel, "InputBoxTemplate")
    search:SetPoint("TOPLEFT", 22, -116)
    search:SetPoint("TOPRIGHT", -40, -116)
    search:SetHeight(26)
    search:SetAutoFocus(false)
    search:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    local footer = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    footer:SetPoint("BOTTOMLEFT", 16, 16)
    footer:SetPoint("BOTTOMRIGHT", -32, 16)
    footer:SetHeight(68)
    footer:SetJustifyH("LEFT")
    footer:SetText("Unchecked addons have their startup chat messages hidden. Other notices from those addons may also be hidden during startup. Some messages cannot be identified.")
    local scroll = CreateFrame("ScrollFrame", nil, panel, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", 16, -210)
    scroll:SetPoint("BOTTOMRIGHT", -40, 92)
    local content = CreateFrame("Frame", nil, scroll)
    content:SetSize(420, 1)
    scroll:SetScrollChild(content)
    local rows = {}
    local function refresh()
        local query = search:GetText():lower()
        local entries = addon.ListAddons()
        local visible = 0
        for _, entry in ipairs(entries) do
            if query == "" or entry.title:lower():find(query, 1, true) or entry.folder:lower():find(query, 1, true) then
                visible = visible + 1
                local row = rows[visible]
                if not row then
                    row = CreateFrame("CheckButton", nil, content, "InterfaceOptionsCheckButtonTemplate")
                    row:SetPoint("TOPLEFT", 0, -(visible - 1) * 30)
                    row:SetScript("OnClick", function(self)
                        Policy.SetAllowed(addon.db, self.folder, self:GetChecked() == true)
                    end)
                    rows[visible] = row
                end
                row.folder = entry.folder
                row.Text:SetText(entry.title)
                row.Text:SetWidth(380)
                row.Text:SetJustifyH("LEFT")
                row:SetChecked(Policy.IsAllowed(addon.db, entry.folder))
                row:Show()
            end
        end
        for i = visible + 1, #rows do rows[i]:Hide() end
        content:SetHeight(math.max(1, visible * 30))
        scroll:SetVerticalScroll(0)
    end
    local function setAll(allowed)
        for _, entry in ipairs(addon.ListAddons()) do
            Policy.SetAllowed(addon.db, entry.folder, allowed)
        end
        refresh()
    end
    local checkAll = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
    checkAll:SetPoint("TOPLEFT", 16, -152)
    checkAll:SetSize(110, 24)
    checkAll:SetText("Check All")
    checkAll:SetScript("OnClick", function() setAll(true) end)
    local uncheckAll = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
    uncheckAll:SetPoint("TOPLEFT", 134, -152)
    uncheckAll:SetSize(110, 24)
    uncheckAll:SetText("Uncheck All")
    uncheckAll:SetScript("OnClick", function() setAll(false) end)
    local scope = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    scope:SetPoint("TOPLEFT", 16, -184)
    scope:SetPoint("TOPRIGHT", -40, -184)
    scope:SetJustifyH("LEFT")
    scope:SetText("All controls affect every listed addon, including search-hidden rows.")
    search:SetScript("OnTextChanged", refresh)
    panel:SetScript("OnShow", refresh)
    local category = Settings.RegisterCanvasLayoutCategory(panel, panel.name)
    Settings.RegisterAddOnCategory(category)
    addon.panel, addon.search, addon.rows, addon.scroll = panel, search, rows, scroll
    addon.checkAll, addon.uncheckAll = checkAll, uncheckAll
end
