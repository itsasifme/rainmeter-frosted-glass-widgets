local mock = require('mock')

local s = mock.load('settings.lua', mock.new())

test('clock switches between 12 and 24 hours', function()
  eq(s.NextClock('%#I:%M %p'), '%H:%M'); eq(s.NextClock('%H:%M'), '%#I:%M %p'); eq(s.NextClock(nil), '%H:%M')
end)

test('units go auto, metric, US, auto', function()
  eq(s.NextUnits(''), 'm'); eq(s.NextUnits('m'), 'u'); eq(s.NextUnits('u'), '')
end)

test('hide pattern hides only when asked', function()
  eq(s.HidePattern('1'), '^.+$'); eq(s.HidePattern('0'), '[^\\s\\S]'); eq(s.HidePattern(nil), '[^\\s\\S]')
  -- !SetVariable treats (...) as maths, so the pattern must have no brackets
  eq(s.HidePattern('0'):find('[()]'), nil)
end)

test('toggling the IP saves the setting and redraws', function()
  local skin = mock.new({ vars = { ['@'] = 'R\\', HidePublicIP = '0' } })
  local t = mock.load('settings.lua', skin)
  t.ToggleIP()
  local w = skin:find('!WriteKeyValue')[1]
  eq(w[3], 'HidePublicIP'); eq(w[4], '1'); eq(w[5], 'R\\Settings.inc')
  eq(skin.vars.IPHidePattern, '^.+$'); eq(#skin:find('!Redraw'), 1)
end)

test('clock and units refresh every widget', function()
  local skin = mock.new({ vars = { ['@'] = 'R\\', TimeFormat = '%H:%M', Units = 'u' } })
  local t = mock.load('settings.lua', skin)
  t.ToggleClock(); t.CycleUnits()
  local w = skin:find('!WriteKeyValue')
  eq(w[1][4], '%#I:%M %p'); eq(w[2][4], '')
  eq(#skin:find('!RefreshGroup'), 2)
end)

test('each card has its own graph setting', function()
  eq(s.GraphKey('FrostedGlass\\Cards\\CPU'), 'GraphCPU'); eq(s.GraphKey('FrostedGlass\\Cards\\Storage'), 'GraphStorage')
  eq(s.NextGraph('0'), '1'); eq(s.NextGraph('1'), '0'); eq(s.NextGraph(nil), '1')
end)

test('show/hide graph saves the card setting and reloads only that card', function()
  local skin = mock.new({ vars = { ['@'] = 'R\\', CURRENTCONFIG = 'FrostedGlass\\Cards\\Network', GraphNetwork = '0' } })
  local t = mock.load('settings.lua', skin)
  t.ToggleGraph()
  local w = skin:find('!WriteKeyValue')[1]
  eq(w[3], 'GraphNetwork'); eq(w[4], '1'); eq(#skin:find('!Refresh'), 1)
end)

-- ---------- keeping settings over a new install ----------
local function utf16(s)
  local out = {}
  for i = 1, #s do out[#out + 1] = s:sub(i, i) .. string.char(0) end
  return table.concat(out)
end
local function write(path, data) local f = assert(io.open(path, 'wb')); f:write(data); f:close() end
local function read(path) local f = io.open(path, 'rb'); if not f then return nil end; local d = f:read('*a'); f:close(); return d end

-- a folder for the skin files and one for the saved copy, both in TEMP
local tmp = (os.getenv('TEMP') or os.getenv('TMPDIR') or '/tmp') .. '/'
local function fresh_skin()
  local res, keep = tmp .. 'cg-test-res-', tmp .. 'cg-test-keep-'
  os.remove(res .. 'Settings.inc'); os.remove(keep .. 'FrostedGlass-Settings.inc'); os.remove(keep .. 'FrostedGlass-Settings.inc.lock')
  local skin = mock.new({ vars = { ['@'] = res, SETTINGSPATH = keep, HidePublicIP = '0' } })
  return skin, res .. 'Settings.inc', keep .. 'FrostedGlass-Settings.inc'
end

test('keep action: restore, first install, save or nothing', function()
  local installed, mine = utf16('Units=\r\nFreshInstall=1'), utf16('Units=m\r\nFreshInstall=0')
  eq(s.KeepAction(installed, mine), 'restore')
  eq(s.KeepAction(installed, nil), 'fresh')
  eq(s.KeepAction(mine, nil), 'save')
  eq(s.KeepAction(mine, mine), 'none')
  eq(s.KeepAction(nil, mine), 'none', 'no settings file')
end)

test('settings in use are copied to the saved copy', function()
  local skin, file, copy = fresh_skin()
  write(file, utf16('Units=m\r\nFreshInstall=0'))
  mock.load('settings.lua', skin).KeepSettings()
  eq(read(copy), read(file))
  eq(#skin:find('!CommandMeasure'), 0)
end)

test('first install: the file is marked as seen and copied, and every card loads', function()
  local skin, file, copy = fresh_skin()
  write(file, utf16('Units=\r\nFreshInstall=1'))
  mock.load('settings.lua', skin).KeepSettings()
  eq(read(file), utf16('Units=\r\nFreshInstall=0'))
  eq(read(copy), read(file))
  local l = skin:find('!LoadLayout')
  eq(#l, 1); eq(l[1][2], 'Frosted Glass')
end)

test('an update loads no layout, so your cards stay as they are', function()
  local skin, file, copy = fresh_skin()
  write(copy, utf16('Units=m\r\nFreshInstall=0'))
  write(file, utf16('Units=\r\nFreshInstall=1'))
  skin.measures.MeasureKeepSettings = ''
  mock.load('settings.lua', skin).KeepSettings()
  eq(#skin:find('!LoadLayout'), 0)
  os.remove(copy .. '.lock')
end)

test('new install over old settings: one card starts the restore', function()
  local skin, file, copy = fresh_skin()
  write(file, utf16('Units=\r\nFreshInstall=1'))
  write(copy, utf16('Units=m\r\nFreshInstall=0'))
  mock.load('settings.lua', skin).KeepSettings()
  eq(#skin:find('!CommandMeasure'), 1); eq(skin:find('!CommandMeasure')[1][2], 'MeasureKeepSettings')
  -- the next card loading at the same moment sees the lock and waits
  local other = mock.new({ vars = skin.vars })
  mock.load('settings.lua', other).KeepSettings()
  eq(#other:find('!CommandMeasure'), 0)
  eq(read(file), utf16('Units=\r\nFreshInstall=1'), 'the script does the merge, not Lua')
  os.remove(copy .. '.lock')
end)
