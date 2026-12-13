local mock = require('mock')

local function run(vars)
  local base = { ['@'] = 'X:\\Res\\', Scale = '0.85', App1Name = 'chrome', App2Name = '', App3Name = '', DockerDisk = '', AppsWinH = '0' }
  for k, v in pairs(vars or {}) do base[k] = v end
  local skin = mock.new({ vars = base })
  -- no real Docker settings from this PC in the tests
  local s = mock.load('apps.lua', skin, { os = { getenv = function() return nil end } })
  s.Initialize()
  return skin
end

local function shown(skin, group)
  for _, b in ipairs(skin:find('!ShowMeterGroup')) do if b[2] == group then return true end end
  return false
end

test('empty App1 is set back to Chrome', function()
  local skin = run({ App1Name = '  ' })
  local writes = skin:find('!WriteKeyValue')
  eq(writes[1][3], 'App1Name'); eq(writes[1][4], 'chrome')
  eq(writes[2][3], 'App1Label'); eq(writes[2][4], 'Chrome')
  eq(#skin:find('!Refresh'), 1, 'refreshes')
end)

test('only Chrome: one row, other rows hidden', function()
  local skin = run()
  eq(shown(skin, 'App1'), true, 'App1 shown')
  eq(shown(skin, 'App2'), false, 'App2 shown')
  eq(shown(skin, 'App3'), false, 'App3 shown')
  eq(shown(skin, 'Disk'), false, 'Disk shown')
end)

test('App3 without App2 moves up to the second row', function()
  local skin = run({ App3Name = 'docker' })
  eq(skin:option('DockerLabel', 'Y'), 36 + 32, 'App3 row')
  eq(skin:option('DockerBar', 'Y'), 36 + 32 + 21, 'App3 bar')
  eq(shown(skin, 'App2'), false, 'App2 shown')
end)

test('each extra app makes the card one row taller', function()
  local one = tonumber(run().vars.CardH)
  local two = tonumber(run({ App2Name = 'code' }).vars.CardH)
  local three = tonumber(run({ App2Name = 'code', App3Name = 'docker' }).vars.CardH)
  eq(two - one, 32, 'one to two'); eq(three - two, 32, 'two to three')
end)

test('Docker disk line goes under the last app', function()
  local skin = run({ App2Name = 'code', DockerDisk = 'E:\\Docker\\disk.vhdx' })
  eq(shown(skin, 'Disk'), true, 'Disk shown')
  eq(skin:option('DockerDiskValue', 'Y'), 36 + 32 + 21 + 4 + 11, 'disk line')
end)

test('window height is saved when it changes, then left alone', function()
  local skin = run()
  local w = skin:find('!WriteKeyValue')
  eq(w[1][3], 'AppsWinH')
  local again = run({ AppsWinH = tostring(w[1][4]) })
  eq(#again:find('!WriteKeyValue'), 0, 'writes on second load')
  eq(#again:find('!Refresh'), 0, 'refreshes on second load')
end)

test('one-app version shows only App1 even when App2 and App3 are set', function()
  local skin = run({ AppCount = '1', App2Name = 'Code', App3Name = 'vmmemWSL' })
  eq(shown(skin, 'App1'), true); eq(shown(skin, 'App2'), false); eq(shown(skin, 'App3'), false)
end)

test('two-app version shows App1 and App2', function()
  local skin = run({ AppCount = '2', App2Name = 'Code', App3Name = 'vmmemWSL' })
  eq(shown(skin, 'App2'), true); eq(shown(skin, 'App3'), false)
end)

test('three-app version shows all three', function()
  local skin = run({ AppCount = '3', App2Name = 'Code', App3Name = 'vmmemWSL' })
  eq(shown(skin, 'App3'), true)
  eq(skin:option('DockerLabel', 'Y'), 36 + 64, 'third row')
end)
test('Docker disk from the folder picked in Docker Desktop', function()
  local s = mock.load('apps.lua', mock.new())
  local text = '{"AutoStart": false, "CustomWslDistroDir": "E:\\\\DockerDesktopWSL", "Other": 1}'
  eq(s.FindDockerDisk(text, 'C:\\Users\\x\\AppData\\Local'), 'E:\\DockerDesktopWSL\\disk\\docker_data.vhdx')
end)

test('Docker disk in the default folder', function()
  local s = mock.load('apps.lua', mock.new())
  eq(s.FindDockerDisk('{"AutoStart": true}', 'C:\\L'), 'C:\\L\\Docker\\wsl\\disk\\docker_data.vhdx')
  eq(s.FindDockerDisk('{"CustomWslDistroDir": ""}', 'C:\\L'), 'C:\\L\\Docker\\wsl\\disk\\docker_data.vhdx')
end)

test('no Docker Desktop: no disk line', function()
  local s = mock.load('apps.lua', mock.new())
  eq(s.FindDockerDisk(nil, 'C:\\L'), nil)
end)

test('disk path set by hand shows in every version', function()
  local skin = run({ AppCount = '1', DockerDisk = 'D:\\d.vhdx' })
  eq(shown(skin, 'Disk'), true)
end)
test('disk line names the drive', function()
  local s = mock.load('apps.lua', mock.new())
  eq(s.DiskText('e:\\Docker\\disk.vhdx'), 'Docker disk on E: %1B')
  eq(s.DiskText('\\\\server\\d.vhdx'), 'Docker disk %1B')
  local skin = run({ App2Name = 'code', DockerDisk = 'E:\\Docker\\disk.vhdx' })
  eq(skin:option('DockerDiskValue', 'Text'), 'Docker disk on E: %1B')
end)

test('graph lines follow the rows shown, rows start under the graph', function()
  local skin = run({ AppCount = '3', App2Name = '', App3Name = 'vmmemWSL', GraphH = '(1 * 54)' })
  eq(skin:option('ChromeLabel', 'Y'), 90); eq(skin:option('DockerLabel', 'Y'), 112, 'rows closer without bars')
  local hidden = {}
  for _, b in ipairs(skin:find('!HideMeter')) do hidden[b[2]] = true end
  eq(hidden.ChromeBar, true); eq(hidden.DockerBar, true)
  eq(skin:option('Graph', 'LineCount'), 2)
  eq(skin:option('Graph', 'MeasureName'), 'MeasureGraphApp1'); eq(skin:option('Graph', 'MeasureName2'), 'MeasureGraphApp3')
end)

test('no graph: rows start right under the title', function()
  local skin = run({ AppCount = '1' })
  eq(skin:option('ChromeLabel', 'Y'), 36); eq(skin:option('Graph', 'LineCount'), 1)
  eq(#skin:find('!HideMeter'), 0, 'bars stay')
end)

test('graph hover names the apps shown, by color', function()
  local skin = run({ AppCount = '3', App1Label = 'Chrome', App2Name = 'Code', App2Label = 'VS Code', App3Name = 'vmmemWSL', App3Label = '', GraphH = '(1 * 54)' })
  eq(skin:option('Graph', 'ToolTipText'), 'RAM over the last few minutes. Blue: Chrome, white: VS Code, soft blue: vmmemWSL')
end)
