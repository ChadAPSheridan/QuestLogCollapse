-- QuestLogCollapse Configuration Panel
-- Author: Gaspode
-- Contributors: Artherion77 (significant ui revamp in 1.4.0)
-- Version: 1.7.5
-- Updated: 2026-12-06

local _, ns = ...

local iconPath = "Interface\\AddOns\\QuestLogCollapse\\Media\\QLC.tga"
local minimapButton, menuFrame, compartmentEntry, registeredCompartment

local function OpenMenu(owner)
    if MenuUtil and MenuUtil.CreateContextMenu then
        MenuUtil.CreateContextMenu(owner, function(_, root)
            root:CreateTitle("QuestLogCollapse")
            root:CreateButton("Configuration", function() ns.HandleSlashCommand("config") end)
            root:CreateButton("Show/Hide Tracker", ns.ToggleTrackers)
            root:CreateButton("Drop Gray Quests", ns.DropGrayQuests)
        end)
    else
        if not menuFrame then
            menuFrame = CreateFrame("Frame", nil, UIParent, "UIDropDownMenuTemplate")
        end
        UIDropDownMenu_Initialize(menuFrame, function()
            local entries = {
                { text = "QuestLogCollapse", isTitle = true },
                { text = "Configuration", func = function() ns.HandleSlashCommand("config") end },
                { text = "Show/Hide Tracker", func = ns.ToggleTrackers },
                { text = "Drop Gray Quests", func = ns.DropGrayQuests },
            }
            for _, entry in ipairs(entries) do
                entry.notCheckable = true
                UIDropDownMenu_AddButton(entry)
            end
        end, "MENU")
        ToggleDropDownMenu(1, nil, menuFrame, owner, 0, 0)
    end
end

local function OnIconClick(owner, button)
    if button == "RightButton" then
        OpenMenu(owner)
    else
        ns.HandleSlashCommand("config")
    end
end

local function PositionMinimapButton()
    local angle = ns.charDB.minimapAngle or 225
    local radians = math.rad(angle)
    minimapButton:ClearAllPoints()
    minimapButton:SetPoint("CENTER", Minimap, "CENTER", 110 * math.cos(radians), 110 * math.sin(radians))
end

local function CreateMinimapButton()
    if not Minimap then return end
    minimapButton = CreateFrame("Button", nil, Minimap)
    minimapButton:SetSize(32, 32)
    minimapButton:SetFrameStrata("MEDIUM")
    minimapButton:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    minimapButton:RegisterForDrag("LeftButton")
    local icon = minimapButton:CreateTexture(nil, "BACKGROUND")
    icon:SetSize(20, 20)
    icon:SetPoint("CENTER")
    icon:SetTexture(iconPath)
    local border = minimapButton:CreateTexture(nil, "OVERLAY")
    border:SetSize(53, 53)
    border:SetPoint("TOPLEFT")
    border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
    minimapButton:SetScript("OnClick", OnIconClick)
    minimapButton:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:SetText("QuestLogCollapse")
        GameTooltip:AddLine("Left-click: Configuration", 1, 1, 1)
        GameTooltip:AddLine("Right-click: Actions", 1, 1, 1)
        GameTooltip:AddLine("Left-drag: Move icon", 1, 1, 1)
        GameTooltip:Show()
    end)
    minimapButton:SetScript("OnLeave", function() GameTooltip:Hide() end)
    minimapButton:SetScript("OnDragStart", function(self)
        self:SetScript("OnUpdate", function()
            local x, y = GetCursorPosition()
            local scale = Minimap:GetEffectiveScale()
            local centerX, centerY = Minimap:GetCenter()
            if centerX and centerY then
                ns.charDB.minimapAngle = math.deg(math.atan2(y / scale - centerY, x / scale - centerX))
                PositionMinimapButton()
            end
        end)
    end)
    minimapButton:SetScript("OnDragStop", function(self) self:SetScript("OnUpdate", nil) end)
    PositionMinimapButton()
end

local function UpdateCompartment(show)
    if registeredCompartment and (not show or registeredCompartment ~= AddonCompartmentFrame) then
        local entries = registeredCompartment.registeredAddons
        if entries then
            for i = #entries, 1, -1 do
                if entries[i] == compartmentEntry then
                    table.remove(entries, i)
                    registeredCompartment:UpdateDisplay()
                    break
                end
            end
        end
        registeredCompartment = nil
    end
    if show and not registeredCompartment and AddonCompartmentFrame
        and AddonCompartmentFrame.RegisterAddon then
        if not compartmentEntry then
            compartmentEntry = {
                text = "QuestLogCollapse",
                icon = iconPath,
                notCheckable = true,
                func = function(_, input)
                    if input and input.buttonName == "RightButton" then
                        -- The compartment closes all menus after its callback returns.
                        C_Timer.After(0, function() OpenMenu(AddonCompartmentFrame) end)
                    else
                        ns.HandleSlashCommand("config")
                    end
                end,
            }
        end
        AddonCompartmentFrame:RegisterAddon(compartmentEntry)
        registeredCompartment = AddonCompartmentFrame
    end
end

function ns.UpdateIcons()
    if not ns.charDB then return end
    local location = ns.charDB.iconLocation or "both"
    local showMinimap = location == "minimap" or location == "both"
    if showMinimap and not minimapButton then CreateMinimapButton() end
    if minimapButton then
        if showMinimap then minimapButton:Show() else minimapButton:Hide() end
    end
    UpdateCompartment(location == "compartment" or location == "both")
end
