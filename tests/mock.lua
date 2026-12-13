-- A fake Rainmeter SKIN object for running the skin scripts outside Rainmeter.
-- It keeps variables and measure values in tables and records every bang.

local M = {}

local RES = 'Skins/FrostedGlass/@Resources/'

function M.new(opts)
  opts = opts or {}
  local skin = {
    vars = opts.vars or {},
    measures = opts.measures or {},
    pos = opts.pos or { x = 0, y = 0, w = 100, h = 100 },
    bangs = {},
  }

  function skin:GetVariable(name) return self.vars[name] end
  -- enough of Rainmeter's formulas for the tests: plain arithmetic like (1 * 54)
  function skin:ParseFormula(text)
    local f = load('return ' .. tostring(text))
    local ok, v = pcall(f or error)
    if ok then return v end
  end
  function skin:GetMeasure(name)
    local value = self.measures[name] or ''
    return { GetStringValue = function() return skin.measures[name] or value end }
  end
  function skin:GetX() return self.pos.x end
  function skin:GetY() return self.pos.y end
  function skin:GetW() return self.pos.w end
  function skin:GetH() return self.pos.h end
  function skin:Bang(...)
    local b = { ... }
    table.insert(self.bangs, b)
    if b[1] == '!SetVariable' and b[4] == nil then self.vars[b[2]] = tostring(b[3]) end
  end

  -- all bangs with this name, e.g. skin:find('!Move')
  function skin:find(name)
    local out = {}
    for _, b in ipairs(self.bangs) do if b[1] == name then table.insert(out, b) end end
    return out
  end

  -- value set by !SetOption meter option value
  function skin:option(meter, option)
    local v
    for _, b in ipairs(self.bangs) do
      if b[1] == '!SetOption' and b[2] == meter and b[3] == option then v = b[4] end
    end
    return v
  end

  return skin
end

-- Loads a skin script into a fresh environment with its own SKIN.
-- extra: globals to replace for this script, e.g. a fake os.date
function M.load(file, skin, extra)
  local env = setmetatable({ SKIN = skin }, { __index = _G })
  for k, v in pairs(extra or {}) do env[k] = v end
  local chunk = assert(loadfile(RES .. file))
  setfenv(chunk, env)
  chunk()
  return env
end

return M
