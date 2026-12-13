local mock = require('mock')

local s = mock.load('sensors.lua', mock.new())

-- what sensors.ps1 writes on a Ryzen with a GT 1030 once PawnIO is installed
local RYZEN = table.concat({
  'Time=1000',
  'Cpu|Load|CPU Total=12.5',
  'Cpu|Power|Package=0.0',
  'Cpu|Temperature|Core (Tctl/Tdie)=48.3',
  'GpuNvidia|Clock|GPU Core=835.0',
  'GpuNvidia|Load|GPU Core=6.0',
  'GpuNvidia|Temperature|GPU Core=34.0',
  'GpuNvidia|Temperature|GPU Hot Spot=42.8',
}, '\r\n')

test('parses the time and every sensor line', function()
  local time, v = s.Parse(RYZEN)
  eq(time, 1000); eq(v['Cpu|Temperature|Core (Tctl/Tdie)'], 48.3); eq(v['GpuNvidia|Load|GPU Core'], 6)
end)

test('no file gives no time and no values', function()
  local time, v = s.Parse(nil)
  eq(time, nil); eq(next(v), nil)
end)

test('picks the temperature, not the clock or load with the same name', function()
  local _, v = s.Parse(RYZEN)
  local p = s.Pick(v)
  eq(p.CPUTemp, 48.3); eq(p.GPUTemp, 34); eq(p.GPUHotSpot, 42.8); eq(p.GPUPower, nil)
end)

test('Intel package temperature and AMD GPU power', function()
  local p = s.Pick({ ['Cpu|Temperature|CPU Package'] = 61, ['Cpu|Temperature|Core Average'] = 55,
    ['GpuAmd|Power|GPU Package'] = 180.4 })
  eq(p.CPUTemp, 61); eq(p.GPUPower, 180.4)
end)

test('a 0 reading counts as missing (no driver yet)', function()
  local p = s.Pick({ ['Cpu|Temperature|Core (Tctl/Tdie)'] = 0 })
  eq(p.CPUTemp, nil)
end)

test('shows whole degrees and watts, -- when missing', function()
  local v = s.Show({ CPUTemp = 48.6, GPUPower = 31.2 }, 'o')
  eq(v.CPUTemp, '49 oC'); eq(v.GPUPower, '31 W'); eq(v.GPUTemp, '--'); eq(v.GPUHotSpot, '--')
end)

test('GPU line shows only the values the GPU has', function()
  eq(s.GPULine({ GPUTemp = '48 C', GPUHotSpot = '--', GPUPower = '31 W' }, '|', true), 'Temp 48 C | 31 W')
  eq(s.GPULine({ GPUTemp = '48 C', GPUHotSpot = '60 C', GPUPower = '--' }, nil, true), 'Temp 48 C - Hot 60 C')
  eq(s.GPULine({ GPUTemp = '--', GPUHotSpot = '--', GPUPower = '--' }, nil, true), 'No GPU sensors found')
  eq(s.GPULine({ GPUTemp = '48 C' }, nil, false), 'Right-click > Set up sensors')
end)

-- writes text to a temp file and runs Update with the clock at now
local function run(text, now)
  local path = os.tmpname()
  if text then local f = io.open(path, 'w'); f:write(text); f:close() else os.remove(path) end
  local skin = mock.new({ vars = { SensorsFile = path, Deg = 'o', Dot = '|' } })
  local fakeOs = setmetatable({ time = function() return now end }, { __index = os })
  mock.load('sensors.lua', skin, { os = fakeOs }).Update()
  os.remove(path)
  return skin.vars
end

test('Update sets every variable from a fresh file', function()
  local v = run(RYZEN, 1005)
  eq(v.SensorsReady, '1'); eq(v.CPUTemp, '48 oC'); eq(v.GPUHotSpot, '43 oC'); eq(v.GPUPower, '--')
  eq(v.GPULine, 'Temp 34 oC | Hot 43 oC')
end)

test('an old file means the reader stopped: everything shows --', function()
  local v = run(RYZEN, 1100)
  eq(v.SensorsReady, '0'); eq(v.CPUTemp, '--'); eq(v.GPULine, 'Right-click > Set up sensors')
end)

test('no file at all: set up sensors', function()
  local v = run(nil, 1000)
  eq(v.SensorsReady, '0'); eq(v.GPUTemp, '--'); eq(v.GPULine, 'Right-click > Set up sensors')
end)
