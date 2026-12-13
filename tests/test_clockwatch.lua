local mock = require('mock')

local function runs(skin) return #skin:find('!CommandMeasure') end

test('file size of a missing file is 0', function()
  local s = mock.load('clockwatch.lua', mock.new())
  eq(s.FileSize(nil), 0); eq(s.FileSize('no-such-file.jpg'), 0)
  eq(s.FileSize('tests/run.lua') > 0, true)
end)

test('colors are picked once at start, after the clock settles', function()
  local skin = mock.new()
  local s = mock.load('clockwatch.lua', skin)
  s.Update(); eq(runs(skin), 0)
  s.Update(); eq(runs(skin), 0)
  s.Update(); eq(runs(skin), 1)
  for _ = 1, 10 do s.Update() end
  eq(runs(skin), 1, 'nothing changed, no more runs')
end)

test('moving the clock picks colors again once it stops', function()
  local skin = mock.new()
  local s = mock.load('clockwatch.lua', skin)
  for _ = 1, 3 do s.Update() end
  for x = 10, 50, 10 do skin.pos.x = x; s.Update() end
  eq(runs(skin), 1, 'not while dragging')
  s.Update(); s.Update()
  eq(runs(skin), 2)
end)

test('signature changes with size and position', function()
  local s = mock.load('clockwatch.lua', mock.new())
  eq(s.Signature(10, 1, 2) == s.Signature(11, 1, 2), false)
  eq(s.Signature(10, 1, 2) == s.Signature(10, 1, 2), true)
end)
