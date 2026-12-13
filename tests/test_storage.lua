local mock = require('mock')

local function load(vars, drives)
  local skin = mock.new({ vars = vars, measures = { MeasureDrives = drives } })
  local s = mock.load('storage.lua', skin)
  s.Initialize()
  return s, skin
end

local function shown(skin, group)
  for _, b in ipairs(skin:find('!ShowMeterGroup')) do if b[2] == group then return true end end
  return false
end

test('reads the drive list', function()
  local s = load({}, '')
  local d = s.ParseDrives('C:|e:|D:\r\n')
  eq(#d, 3); eq(d[1], 'C:'); eq(d[2], 'E:'); eq(d[3], 'D:')
  eq(#s.ParseDrives('C:|D:|E:|F:|G:|H:|I:|J:|K:|L:'), 8, 'at most 8')
end)

test('drives from the settings come first, without repeats', function()
  local s = load({}, '')
  local d = s.ChooseDrives({ 'C:', 'D:', 'E:' }, 'e:', '', 8)
  eq(d[1], 'E:'); eq(d[2], 'C:'); eq(d[3], 'D:'); eq(#d, 3)
end)

test('empty settings use the drives found, cut to the count', function()
  local s = load({}, '')
  local d = s.ChooseDrives({ 'C:', 'E:', 'F:' }, '', '', 2)
  eq(#d, 2); eq(d[1], 'C:'); eq(d[2], 'E:')
end)

test('a drive that is not found still shows when set by hand', function()
  local s = load({}, '')
  local d = s.ChooseDrives({ 'C:' }, '', 'Z:', 2)
  eq(d[1], 'Z:'); eq(d[2], 'C:')
end)

test('no drives at all falls back to C:', function()
  local s = load({}, '')
  eq(s.ChooseDrives({}, '', '', 2)[1], 'C:')
end)

test('card heights match the other cards', function()
  local s = load({}, '')
  eq(s.WindowHeight(2, 0.85), 72, 'two drives')
  eq(s.WindowHeight(1, 0.85), 53, 'one drive')
  eq(s.WindowHeight(3, 0.85), 91, 'three drives')
end)

test('two-drive card on a PC with C: and E: shows both and hides the rest', function()
  local s, skin = load({ DriveCount = '2', Drive1 = '', Drive2 = '', Scale = '0.85', StorageWinH = '72' }, 'C:|E:')
  s.Setup()
  eq(shown(skin, 'Drive1'), true); eq(shown(skin, 'Drive2'), true); eq(shown(skin, 'Drive3'), false)
  eq(skin:option('D2Label', 'Text'), 'E:')
  eq(skin:option('MeasureD2Free', 'Drive'), 'E:')
  eq(skin:option('D2Label', 'Y'), 58)
  eq(#skin:find('!WriteKeyValue'), 0, 'height already right')
end)

test('all-drives card grows and saves its height once', function()
  local s, skin = load({ DriveCount = '8', Scale = '0.85', StorageWinH = '72' }, 'C:|D:|E:|F:')
  s.Setup()
  local w = skin:find('!WriteKeyValue')[1]
  eq(w[3], 'StorageWinH'); eq(w[4], s.WindowHeight(4, 0.85))
  eq(#skin:find('!Refresh'), 1)
end)

test('the graph strip makes the window taller', function()
  local s = load({}, '')
  eq(s.WindowHeight(2, 1), 84); eq(s.WindowHeight(2, 1, 54), 138); eq(s.WindowHeight(1, 0.85, 54), math.ceil((84 - 22 + 54) * 0.85))
end)

test('with the graph on, drive rows start under it', function()
  local skin = mock.new({ vars = { DriveCount = '1', Drive1 = '', Drive2 = '', Scale = '1', StorageWinH = '0', GraphH = '(1 * 54)' }, measures = { MeasureDrives = 'C:' } })
  local s = mock.load('storage.lua', skin)
  s.Setup()
  eq(skin:option('D1Label', 'Y'), 90)
  eq(skin:find('!HideMeter')[1][2], 'D1Bar', 'graph replaces the bar')
  eq(skin:option('Graph', 'MeasureName'), 'MeasureD1Pct'); eq(skin:option('Graph', 'LineCount'), 1)
end)

test('graph hover names each drive line by color', function()
  local s = load({}, '')
  eq(s.GraphTip('Used space over the last few minutes.', { 'C:', 'E:' }), 'Used space over the last few minutes. Blue: C:, white: E:')
end)
