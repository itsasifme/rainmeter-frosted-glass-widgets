-- Hardware facts (RAM type and speed, cores, VRAM, swap size) come from sysinfo.ps1,
-- which starts PowerShell. To start it only once, sysinfo.ps1 saves its line in a cache
-- file, and cards with SysInfoRefresh=0 read that file instead of running it again.

local CACHE = 'FrostedGlass-sysinfo.txt'

-- the cached line, or nil. Global so the tests can call it.
function ReadCache(tempDir)
    if not tempDir or tempDir == '' then return nil end
    local f = io.open(tempDir .. '\\' .. CACHE, 'r')
    if not f then return nil end
    local line = (f:read('*l') or ''):gsub('%s+$', '')
    f:close()
    -- VRAM|RAM speed|RAM type|cores|CPU|GPU|physical cores|swap
    local _, bars = line:gsub('|', '')
    if bars < 7 then return nil end
    return line
end

function Initialize()
    local line = ReadCache(os.getenv('TEMP'))
    if line then
        SKIN:Bang('!SetVariable', 'SysInfoText', line)
        SKIN:Bang('!UpdateMeasureGroup', 'SysInfo')
        SKIN:Bang('!UpdateMeterGroup', 'SysInfo')
    end
    if not line or SKIN:GetVariable('SysInfoRefresh') == '1' then
        SKIN:Bang('!CommandMeasure', 'MeasureSysInfo', 'Run')
    end
end

function Update()
    return 0
end
