-- Runs every test file in tests/. Use from the repo root:
--   luajit tests/run.lua

package.path = 'tests/?.lua;' .. package.path

local files = { 'test_weather', 'test_apps', 'test_gap', 'test_storage', 'test_sensors', 'test_settings', 'test_sysinfo', 'test_clockwatch' }
local passed, failed = 0, 0

_G.test = function(name, fn)
  local ok, err = pcall(fn)
  if ok then
    passed = passed + 1
  else
    failed = failed + 1
    print('FAIL ' .. name .. '\n     ' .. tostring(err))
  end
end

_G.eq = function(actual, expected, what)
  if actual ~= expected then
    error((what or 'value') .. ': expected ' .. tostring(expected) .. ', got ' .. tostring(actual), 2)
  end
end

for _, f in ipairs(files) do require(f) end

print(string.format('%d passed, %d failed', passed, failed))
os.exit(failed == 0 and 0 or 1)
