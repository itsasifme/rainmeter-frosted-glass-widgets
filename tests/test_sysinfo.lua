local mock = require('mock')

local s = mock.load('sysinfo.lua', mock.new())
local dir = os.getenv('TEMP') or '.'
local path = dir .. '\\FrostedGlass-sysinfo-test\\'

local function write(text)
  os.execute('mkdir "' .. path .. '" 2>nul')
  local f = assert(io.open(path .. 'FrostedGlass-sysinfo.txt', 'w'))
  f:write(text); f:close()
end

test('no folder or no file means no cache', function()
  eq(s.ReadCache(nil), nil); eq(s.ReadCache(''), nil); eq(s.ReadCache(path .. 'missing'), nil)
end)

test('a full line is used', function()
  write('8|3200|DDR4|16|Ryzen|RTX|8|17179869184\r\n')
  eq(s.ReadCache(path:sub(1, -2)), '8|3200|DDR4|16|Ryzen|RTX|8|17179869184')
end)

test('a cut-off line is ignored', function()
  write('8|3200|DDR4')
  eq(s.ReadCache(path:sub(1, -2)), nil)
end)

os.remove(path .. 'FrostedGlass-sysinfo.txt')
os.execute('rmdir "' .. path .. '" 2>nul')
