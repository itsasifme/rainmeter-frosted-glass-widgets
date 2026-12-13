-- Apps card: shows 1 to 3 apps from Settings.inc and sizes the card to fit.
-- Each version of the card sets AppCount (1, 2 or 3): how many of App1..App3 it shows.
-- App1 falls back to Chrome when empty. Empty App2/App3 rows are hidden and
-- the rows below move up. The Docker disk line shows when DockerDisk is set, or in the
-- three-app version when Docker Desktop is installed (its disk is found automatically).

local ROW_TOP, ROW_STEP, BAR_OFFSET = 36, 32, 21
-- with the graph on, the bars hide and the rows sit closer, like the Storage card
local GRAPH_ROW_STEP, TEXT_H = 22, 15

-- Names of the graph line colors, in the order of the Graph meter's LineColor options
local LINE_COLORS = { 'blue', 'white', 'soft blue', 'faint white', 'light blue', 'faintest white', 'mid blue', 'pale blue' }

-- Hover text for the graph: what each line is. Global so the tests can call it.
function GraphTip(intro, names)
    local parts = {}
    for i, n in ipairs(names) do
        table.insert(parts, LINE_COLORS[i] .. ': ' .. n)
    end
    local list = table.concat(parts, ', ')
    return intro .. ' ' .. list:sub(1, 1):upper() .. list:sub(2)
end

local function trim(s) return (s or ''):gsub('^%s+', ''):gsub('%s+$', '') end

local function readFile(path)
    local f = path and io.open(path, 'r')
    if not f then return nil end
    local text = f:read('*a')
    f:close()
    return text
end

-- Where Docker Desktop keeps its disk, from the text of Docker's settings file:
-- the folder you picked in Docker (CustomWslDistroDir), or Docker's default folder.
-- Returns nil when Docker Desktop isn't installed. Global so the tests can call it.
-- Text of the disk line, with the drive the disk is on. %1 is the size.
function DiskText(path)
    local drive = (path or ''):match('^(%a:)')
    if drive then return 'Docker disk on ' .. drive:upper() .. ' %1B' end
    return 'Docker disk %1B'
end

function FindDockerDisk(settingsText, localAppData)
    if not settingsText then return nil end
    local dir = settingsText:match('"CustomWslDistroDir"%s*:%s*"(.-)"')
    if dir and dir ~= '' then
        dir = dir:gsub('\\\\', '\\'):gsub('[\\/]+$', '')
        return dir .. '\\disk\\docker_data.vhdx'
    end
    if localAppData and localAppData ~= '' then
        return localAppData .. '\\Docker\\wsl\\disk\\docker_data.vhdx'
    end
    return nil
end

function Initialize()
    local meters = { 'ChromeLabel', 'ChromeValue', 'ChromeBar', 'CodeLabel', 'CodeValue', 'CodeBar', 'DockerLabel', 'DockerValue', 'DockerBar' }
    local slots = { 'Chrome', 'Code', 'Docker' }

    if trim(SKIN:GetVariable('App1Name')) == '' then
        local settings = SKIN:GetVariable('@') .. 'Settings.inc'
        SKIN:Bang('!WriteKeyValue', 'Variables', 'App1Name', 'chrome', settings)
        SKIN:Bang('!WriteKeyValue', 'Variables', 'App1Label', 'Chrome', settings)
        SKIN:Bang('!Refresh')
        return
    end

    -- logical cores, to turn a process's CPU time into % of the whole CPU
    SKIN:Bang('!SetVariable', 'LogicalCores', os.getenv('NUMBER_OF_PROCESSORS') or '1')

    local count = tonumber(SKIN:GetVariable('AppCount')) or 3
    -- the graph strip under the title pushes the rows down
    local graphH = SKIN:ParseFormula(SKIN:GetVariable('GraphH') or '0') or 0
    local top = ROW_TOP + graphH
    local step = graphH > 0 and GRAPH_ROW_STEP or ROW_STEP
    local row = 0
    local labels = {}
    for i = 1, 3 do
        local name = trim(SKIN:GetVariable('App' .. i .. 'Name'))
        local slot = slots[i]
        if i == 1 or (i <= count and name ~= '') then
            local y = top + row * step
            SKIN:Bang('!SetOption', slot .. 'Label', 'Y', y)
            SKIN:Bang('!SetOption', slot .. 'Value', 'Y', y)
            SKIN:Bang('!SetOption', slot .. 'Bar', 'Y', y + BAR_OFFSET)
            SKIN:Bang('!EnableMeasureGroup', 'App' .. i)
            SKIN:Bang('!ShowMeterGroup', 'App' .. i)
            if graphH > 0 then SKIN:Bang('!HideMeter', slot .. 'Bar') end
            row = row + 1
            table.insert(labels, trim(SKIN:GetVariable('App' .. i .. 'Label')) ~= '' and trim(SKIN:GetVariable('App' .. i .. 'Label')) or name)
            -- one graph line per row shown, in the same order
            SKIN:Bang('!SetOption', 'Graph', row == 1 and 'MeasureName' or 'MeasureName' .. row, 'MeasureGraphApp' .. i)
        else
            SKIN:Bang('!DisableMeasureGroup', 'App' .. i)
            SKIN:Bang('!HideMeterGroup', 'App' .. i)
        end
    end

    -- Docker disk: the path from Settings.inc, or found from Docker's own settings
    -- when the card shows all three apps
    local disk = trim(SKIN:GetVariable('DockerDisk'))
    if disk == '' and count >= 3 and trim(SKIN:GetVariable('App3Name')) ~= '' then
        local appData = os.getenv('APPDATA') or ''
        local text = readFile(appData .. '\\Docker\\settings-store.json') or readFile(appData .. '\\Docker\\settings.json')
        disk = FindDockerDisk(text, os.getenv('LOCALAPPDATA')) or ''
        if disk ~= '' then SKIN:Bang('!SetVariable', 'DockerDisk', disk) end
    end

    SKIN:Bang('!SetOption', 'Graph', 'LineCount', row)
    SKIN:Bang('!SetOption', 'Graph', 'ToolTipText', GraphTip('RAM over the last few minutes.', labels))

    -- bottom of the last row: its bar, or its text when the bars are hidden
    local lastBarBottom = top + (row - 1) * step + (graphH > 0 and TEXT_H or BAR_OFFSET + 4)
    local cardH
    if disk ~= '' then
        local diskY = lastBarBottom + 11
        SKIN:Bang('!SetOption', 'DockerDiskValue', 'Y', diskY)
        SKIN:Bang('!SetOption', 'DockerDiskValue', 'Text', DiskText(disk))
        SKIN:Bang('!EnableMeasureGroup', 'Disk')
        SKIN:Bang('!ShowMeterGroup', 'Disk')
        cardH = diskY + 24
    else
        SKIN:Bang('!DisableMeasureGroup', 'Disk')
        SKIN:Bang('!HideMeterGroup', 'Disk')
        cardH = lastBarBottom + 15
    end

    SKIN:Bang('!SetVariable', 'CardH', cardH)
    SKIN:Bang('!UpdateMeter', '*')
    SKIN:Bang('!Redraw')

    -- the window must match the scaled card so cards snap with an even gap
    local scale = tonumber(SKIN:GetVariable('Scale')) or 1
    local winH = math.ceil(cardH * scale)
    if tonumber(SKIN:GetVariable('AppsWinH')) ~= winH then
        SKIN:Bang('!WriteKeyValue', 'Variables', 'AppsWinH', winH)
        SKIN:Bang('!Refresh')
    end
end

function Update()
    return 0
end
