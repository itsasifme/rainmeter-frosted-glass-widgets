-- Storage card: shows fixed drives and sizes the card to fit. Each version of the card sets
-- DriveCount: 1, 2, or 8 for all drives. Drive1 and Drive2 in Settings.inc pick the first
-- two drives; when empty, the drives are found automatically.
-- MeasureDrives lists the drives, like C:|D:|E:. Setup() runs when that list is ready.

local MAX = 8
local ROW_TOP, ROW_STEP, BAR_OFFSET = 36, 22, 7

-- Drive letters from a list like "C:|D:|E:", at most MAX. Global so the tests can call it.
function ParseDrives(list)
    local drives = {}
    for d in (list or ''):gmatch('(%a:)') do
        if #drives < MAX then table.insert(drives, d:upper()) end
    end
    return drives
end

-- Window height for n rows, plus the graph strip when it is shown (extra). Global for the tests.
function WindowHeight(n, scale, extra)
    n = math.max(n, 1)
    return math.ceil((84 + (n - 2) * ROW_STEP + (extra or 0)) * scale)
end

-- Height of the graph strip under the title: GraphH is a formula like (1 * 54)
function GraphHeight()
    return SKIN:ParseFormula(SKIN:GetVariable('GraphH') or '0') or 0
end

-- Drives to show: Drive1/Drive2 from the settings first, then the found drives, at most count.
-- Global so the tests can call it.
function ChooseDrives(found, drive1, drive2, count)
    local out, seen = {}, {}
    local function add(d)
        d = (d or ''):match('^%s*(%a:)')
        if d then
            d = d:upper()
            if not seen[d] and #out < count then table.insert(out, d); seen[d] = true end
        end
    end
    add(drive1); add(drive2)
    for _, d in ipairs(found) do add(d) end
    if #out == 0 then out = { 'C:' } end
    return out
end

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

function Initialize() end

function Setup()
    local count = math.min(tonumber(SKIN:GetVariable('DriveCount')) or MAX, MAX)
    local drives = ChooseDrives(ParseDrives(SKIN:GetMeasure('MeasureDrives'):GetStringValue()),
        SKIN:GetVariable('Drive1'), SKIN:GetVariable('Drive2'), count)

    local extra = GraphHeight()
    for i = 1, MAX do
        local d = drives[i]
        if d then
            local y = ROW_TOP + extra + (i - 1) * ROW_STEP
            SKIN:Bang('!SetOption', 'MeasureD' .. i .. 'Free', 'Drive', d)
            SKIN:Bang('!SetOption', 'MeasureD' .. i .. 'Total', 'Drive', d)
            SKIN:Bang('!SetOption', 'D' .. i .. 'Label', 'Text', d)
            SKIN:Bang('!SetOption', 'D' .. i .. 'Label', 'Y', y)
            SKIN:Bang('!SetOption', 'D' .. i .. 'Value', 'Y', y)
            SKIN:Bang('!SetOption', 'D' .. i .. 'Bar', 'Y', y + BAR_OFFSET)
            SKIN:Bang('!EnableMeasureGroup', 'Drive' .. i)
            SKIN:Bang('!UpdateMeasureGroup', 'Drive' .. i)
            SKIN:Bang('!ShowMeterGroup', 'Drive' .. i)
            -- the graph replaces the small bars
            if extra > 0 then SKIN:Bang('!HideMeter', 'D' .. i .. 'Bar') end
            -- one graph line per drive, the same value as its bar
            SKIN:Bang('!SetOption', 'Graph', i == 1 and 'MeasureName' or 'MeasureName' .. i, 'MeasureD' .. i .. 'Pct')
        else
            SKIN:Bang('!DisableMeasureGroup', 'Drive' .. i)
            SKIN:Bang('!HideMeterGroup', 'Drive' .. i)
        end
    end
    SKIN:Bang('!SetOption', 'Graph', 'LineCount', #drives)
    SKIN:Bang('!SetOption', 'Graph', 'ToolTipText', GraphTip('Used space over the last few minutes.', drives))
    SKIN:Bang('!UpdateMeter', '*')
    SKIN:Bang('!Redraw')

    -- the window must match the card so cards snap with an even gap
    local scale = tonumber(SKIN:GetVariable('Scale')) or 1
    local winH = WindowHeight(#drives, scale, extra)
    if tonumber(SKIN:GetVariable('StorageWinH')) ~= winH then
        SKIN:Bang('!WriteKeyValue', 'Variables', 'StorageWinH', winH)
        SKIN:Bang('!Refresh')
    end
end

function Update()
    return 0
end
