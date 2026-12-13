-- Right-click menu actions: change a setting in Settings.inc and refresh the widgets.
-- Every Frosted Glass skin is in the group FrostedGlass, so one refresh updates all of them.

local CLOCK_12, CLOCK_24 = '%#I:%M %p', '%H:%M'
-- never matches, so nothing is hidden. No brackets: !SetVariable reads (...) as a formula
local SHOW_ALL = '[^\\s\\S]'

local function settingsFile() return SKIN:GetVariable('@') .. 'Settings.inc' end

local function save(key, value)
    SKIN:Bang('!WriteKeyValue', 'Variables', key, value, settingsFile())
end

-- Next values, global so the tests can call them
function NextClock(current)
    if current == CLOCK_24 then return CLOCK_12 end
    return CLOCK_24
end

function NextUnits(current)
    if current == 'm' then return 'u' end
    if current == 'u' then return '' end
    return 'm'
end

function HidePattern(hidden)
    if hidden == '1' then return '^.+$' end
    return SHOW_ALL
end

-- Settings.inc key for a card's graph, from its config: FrostedGlass\Cards\CPU -> GraphCPU.
-- Global so the tests can call it.
function GraphKey(config)
    return 'Graph' .. ((config or ''):match('([^\\]+)$') or '')
end

function NextGraph(current)
    if current == '1' then return '0' end
    return '1'
end

-- Right-click > Show/hide graph: flips this card's graph and reloads the card
function ToggleGraph()
    local key = GraphKey(SKIN:GetVariable('CURRENTCONFIG'))
    save(key, NextGraph(SKIN:GetVariable(key)))
    SKIN:Bang('!Refresh')
end

-- ---------- keeping your settings when a new version is installed ----------
-- Settings.inc is UTF-16, so text is searched as UTF-16 bytes. Lua 5.1 patterns cannot hold
-- zero bytes, so only plain find and sub are used on them.
local function utf16(s)
    local out = {}
    for i = 1, #s do out[#out + 1] = s:sub(i, i) .. string.char(0) end
    return table.concat(out)
end
local FRESH, KEPT = utf16('FreshInstall=1'), utf16('FreshInstall=0')
local LOCK_SECONDS = 120 -- a restore that has not finished by then is treated as failed

-- What to do on load, from the bytes of Settings.inc and of the saved copy (nil when missing):
-- 'restore' copy the saved values into a freshly installed file
-- 'fresh'   first install, nothing saved yet: mark the file as seen and load every card
-- 'save'    keep a copy of the current settings
-- 'none'    the copy is up to date. Global so the tests can call it.
function KeepAction(settings, copy)
    if not settings then return 'none' end
    if settings:find(FRESH, 1, true) then
        if copy then return 'restore' end
        return 'fresh'
    end
    if settings ~= copy then return 'save' end
    return 'none'
end

local function readBytes(path)
    local f = io.open(path, 'rb')
    if not f then return nil end
    local data = f:read('*a')
    f:close()
    return data
end

local function writeBytes(path, data)
    local f = io.open(path, 'wb')
    if not f then return end
    f:write(data)
    f:close()
end

function KeepSettings()
    local file = settingsFile()
    local copy = SKIN:GetVariable('SETTINGSPATH') .. 'FrostedGlass-Settings.inc'
    local settings = readBytes(file)
    local action = KeepAction(settings, readBytes(copy))
    if action == 'save' then
        writeBytes(copy, settings)
    elseif action == 'fresh' then
        local at = settings:find(FRESH, 1, true)
        local seen = settings:sub(1, at - 1) .. KEPT .. settings:sub(at + #FRESH)
        writeBytes(file, seen)
        writeBytes(copy, seen)
        -- the package loads only the Welcome card, so updates keep your cards as they are;
        -- on the very first install, load the layout with every card
        SKIN:Bang('!LoadLayout', 'Frosted Glass')
    elseif action == 'restore' and SKIN:GetMeasure('MeasureKeepSettings') then
        -- every card loads at once: only the first one runs the restore
        local lock = copy .. '.lock'
        local started = tonumber(readBytes(lock) or '')
        if started and os.time() - started < LOCK_SECONDS then return end
        writeBytes(lock, tostring(os.time()))
        SKIN:Bang('!CommandMeasure', 'MeasureKeepSettings', 'Run')
    end
end

function Initialize()
    SKIN:Bang('!SetVariable', 'IPHidePattern', HidePattern(SKIN:GetVariable('HidePublicIP')))
    KeepSettings()
end

function ToggleClock()
    save('TimeFormat', NextClock(SKIN:GetVariable('TimeFormat')))
    SKIN:Bang('!RefreshGroup', 'FrostedGlass')
end

function CycleUnits()
    save('Units', NextUnits(SKIN:GetVariable('Units') or ''))
    SKIN:Bang('!RefreshGroup', 'FrostedGlass')
end

function ToggleIP()
    local hidden = SKIN:GetVariable('HidePublicIP') == '1' and '0' or '1'
    save('HidePublicIP', hidden)
    SKIN:Bang('!SetVariable', 'HidePublicIP', hidden)
    SKIN:Bang('!SetVariable', 'IPHidePattern', HidePattern(hidden))
    SKIN:Bang('!UpdateMeasure', '*')
    SKIN:Bang('!UpdateMeter', '*')
    SKIN:Bang('!Redraw')
end

function Update()
    return 0
end
