-- Reads the file sensors.ps1 writes (see sensors-setup.ps1) and sets CPUTemp, GPUTemp,
-- GPUHotSpot, GPUPower and GPULine for the "sensors" versions of the CPU and GPU cards.
-- A value the PC doesn't have shows as --.

-- the file is old when the reader hasn't written it for this many seconds (it writes every 2)
local STALE = 15

-- which sensor fills each variable: hardware (start of the name), sensor type, then sensor
-- names, best first
local RULES = {
    { var = 'CPUTemp',    hw = 'Cpu', type = 'Temperature',
      names = { 'Core (Tctl/Tdie)', 'CPU Package', 'Core (Tctl)', 'Core (Tdie)', 'Core Average' } },
    { var = 'GPUTemp',    hw = 'Gpu', type = 'Temperature', names = { 'GPU Core' } },
    { var = 'GPUHotSpot', hw = 'Gpu', type = 'Temperature', names = { 'GPU Hot Spot' } },
    { var = 'GPUPower',   hw = 'Gpu', type = 'Power',       names = { 'GPU Package', 'GPU Power', 'GPU Board Power' } },
}

-- Global so the tests can call it. The file's text: Time=<seconds>, then Hardware|Type|Name=Value
-- lines. Returns the time and a table keyed by 'Hardware|Type|Name'.
function Parse(text)
    local time, values = nil, {}
    for line in (text or ''):gmatch('[^\r\n]+') do
        local t = line:match('^Time=(%d+)$')
        if t then
            time = tonumber(t)
        else
            local key, value = line:match('^(.-)=([%-%d%.]+)$')
            if key then values[key] = tonumber(value) end
        end
    end
    return time, values
end

-- The number for each variable, or nil. A 0 means the sensor can't be read (no driver), so it
-- counts as missing too.
function Pick(values)
    local out = {}
    for _, rule in ipairs(RULES) do
        for _, name in ipairs(rule.names) do
            for key, value in pairs(values) do
                local hw, kind, sensor = key:match('^(.-)|(.-)|(.*)$')
                if hw and hw:sub(1, #rule.hw) == rule.hw and kind == rule.type and sensor == name
                    and value ~= 0 then
                    out[rule.var] = value
                    break
                end
            end
            if out[rule.var] then break end
        end
    end
    return out
end

-- '48 °C' and '31 W'. deg comes from the skin, because a non-English character can't be written here.
function Show(picked, deg)
    local out = {}
    for _, rule in ipairs(RULES) do
        local v = picked[rule.var]
        if v == nil then
            out[rule.var] = '--'
        elseif rule.type == 'Power' then
            out[rule.var] = string.format('%d W', math.floor(v + 0.5))
        else
            out[rule.var] = string.format('%d %sC', math.floor(v + 0.5), deg or '')
        end
    end
    return out
end

-- The GPU card's line with only the values the GPU has (a GT 1030, for one, reports no power).
-- sep comes from the skin like deg.
function GPULine(v, sep, ready)
    if not ready then return 'Right-click > Set up sensors' end
    local parts = {}
    if v.GPUTemp ~= '--' then table.insert(parts, 'Temp ' .. v.GPUTemp) end
    if v.GPUHotSpot ~= '--' then table.insert(parts, 'Hot ' .. v.GPUHotSpot) end
    if v.GPUPower ~= '--' then table.insert(parts, v.GPUPower) end
    if #parts == 0 then return 'No GPU sensors found' end
    return table.concat(parts, ' ' .. (sep or '-') .. ' ')
end

function ReadFile(path)
    local f = path and io.open(path, 'r')
    if not f then return nil end
    local text = f:read('*a')
    f:close()
    return text
end

function Update()
    local time, values = Parse(ReadFile(SKIN:GetVariable('SensorsFile')))
    local ready = time ~= nil and math.abs(os.time() - time) <= STALE
    local shown = Show(ready and Pick(values) or {}, SKIN:GetVariable('Deg'))
    for var, value in pairs(shown) do
        SKIN:Bang('!SetVariable', var, value)
    end
    SKIN:Bang('!SetVariable', 'SensorsReady', ready and '1' or '0')
    SKIN:Bang('!SetVariable', 'GPULine', GPULine(shown, SKIN:GetVariable('Dot'), ready))
    return 0
end
