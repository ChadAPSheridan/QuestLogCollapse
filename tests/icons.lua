-- Run from the repository root with: lua5.1 tests/icons.lua
local frames, calls, menu, timers = {}, {}, {}, {}
local methods = {}
local function frame()
    return setmetatable({ scripts = {}, shown = true }, { __index = methods })
end
function methods:SetSize() end
function methods:SetPoint(...) self.point = { ... } end
function methods:ClearAllPoints() end
function methods:SetFrameStrata() end
function methods:RegisterForClicks(...) self.clicks = { ... } end
function methods:RegisterForDrag(button) self.drag = button end
function methods:SetTexture() end
function methods:CreateTexture() return frame() end
function methods:SetScript(event, callback) self.scripts[event] = callback end
function methods:Show() self.shown = true end
function methods:Hide() self.shown = false end
function methods:GetEffectiveScale() return 2 end
function methods:GetCenter() return 100, 100 end

local compartment = { registeredAddons = { { text = "Other" } } }
function compartment:RegisterAddon(entry)
    self.registeredAddons[#self.registeredAddons + 1] = entry
    self:UpdateDisplay()
end
function compartment:UpdateDisplay() self.updates = (self.updates or 0) + 1 end
local globals = setmetatable({
    Minimap = frame(), UIParent = frame(), AddonCompartmentFrame = compartment,
    CreateFrame = function(_, _, _, template)
        local result = frame()
        result.template = template
        frames[#frames + 1] = result
        return result
    end,
    GetCursorPosition = function() return 200, 400 end,
    C_Timer = { After = function(_, callback) timers[#timers + 1] = callback end },
}, { __index = _G })
globals.MenuUtil = {
    CreateContextMenu = function(owner, generator)
        menu = { owner = owner }
        local root = {
            CreateTitle = function(_, title) menu.title = title end,
            CreateButton = function(_, title, callback) menu[title] = callback end,
        }
        generator(owner, root)
    end,
}
local ns = {
    charDB = { iconLocation = "both" },
    HandleSlashCommand = function(command) calls[#calls + 1] = command end,
    ToggleTrackers = function() calls[#calls + 1] = "toggle" end,
    DropGrayQuests = function() calls[#calls + 1] = "drop" end,
}
local chunk = assert(loadfile("QuestLogCollapse_Icons.lua"))
setfenv(chunk, globals)
chunk("QuestLogCollapse", ns)
ns.UpdateIcons()
local button = frames[1]
assert(button and button.shown and button.drag == "LeftButton", "Minimap button missing")
assert(#compartment.registeredAddons == 2, "Compartment entry missing")
ns.UpdateIcons()
assert(#compartment.registeredAddons == 2, "Duplicate compartment entry")
button.scripts.OnClick(button, "LeftButton")
button.scripts.OnClick(button, "RightButton")
assert(menu.owner == button and menu.title == "QuestLogCollapse")
menu["Configuration"]()
menu["Show/Hide Tracker"]()
menu["Drop Gray Quests"]()
local entry = compartment.registeredAddons[2]
entry.func(nil, { buttonName = "LeftButton" })
entry.func(nil, { buttonName = "RightButton" })
assert(#timers == 1, "Compartment menu must wait for the compartment to close")
timers[1]()
assert(menu.owner == compartment, "Compartment menu not opened")
menu["Show/Hide Tracker"]()
menu["Drop Gray Quests"]()
assert(table.concat(calls, ",") == "config,config,toggle,drop,config,toggle,drop", "Incorrect menu actions")
button.scripts.OnDragStart(button)
button.scripts.OnUpdate()
button.scripts.OnDragStop(button)
assert(math.abs(ns.charDB.minimapAngle - 90) < 0.001 and button.scripts.OnUpdate == nil, "Minimap drag not saved")

ns.charDB.iconLocation = "minimap"
ns.UpdateIcons()
assert(button.shown and #compartment.registeredAddons == 1 and compartment.registeredAddons[1].text == "Other")
ns.charDB.iconLocation = "compartment"
ns.UpdateIcons()
assert(not button.shown and #compartment.registeredAddons == 2)
ns.charDB.iconLocation = "none"
ns.UpdateIcons()
assert(not button.shown and #compartment.registeredAddons == 1)

-- Clients without a compartment still support the minimap and legacy dropdown.
globals.AddonCompartmentFrame = nil
globals.MenuUtil = nil
globals.UIDropDownMenu_Initialize = function(_, initialize) initialize() end
globals.UIDropDownMenu_AddButton = function(info) menu[info.text] = info.func end
globals.ToggleDropDownMenu = function(_, _, _, owner) menu.owner = owner end
ns.charDB.iconLocation = "both"
ns.UpdateIcons()
menu = {}
button.scripts.OnClick(button, "RightButton")
assert(button.shown and menu.owner == button and menu["Drop Gray Quests"], "Legacy menu missing")
menu["Drop Gray Quests"]()
assert(calls[#calls] == "drop")
print("Icon and compartment checks passed")
