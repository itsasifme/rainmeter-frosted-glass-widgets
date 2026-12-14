local mock = require('mock')

-- A Storage card (213 x 77) and a CPU card sitting at 1692,226 (213 x 121).
local function card(x, y, others)
  local vars = { ROOTCONFIG = 'FrostedGlass', CURRENTCONFIG = 'FrostedGlass\\Cards\\Storage' }
  for k, v in pairs(others or { PosCPU = '1692,226,213,121' }) do vars[k] = v end
  local skin = mock.new({ vars = vars, pos = { x = x, y = y, w = 213, h = 77 } })
  local s = mock.load('gap.lua', skin)
  s.Initialize()
  return skin, s
end

-- loads the card far away, drags it to x,y, then waits until it is still
local function drop(x, y, others)
  local skin, s = card(100, 100, others)
  s.Update()                                 -- loaded
  skin.pos.x, skin.pos.y = x, y; s.Update()  -- dragged
  s.Update()                                 -- still: snaps here
  local m = skin:find('!SetWindowPosition')
  if #m == 0 then return nil end
  return m[1][2], m[1][3]
end

test('loaded near a slot: stays where it is', function()
  local skin, s = card(1700, 226 + 121 + 15)
  for _ = 1, 40 do s.Update() end
  eq(#skin:find('!SetWindowPosition'), 0, 'moves')
end)

test('its own snap does not count as another drag', function()
  local skin, s = card(100, 100)
  s.Update()
  skin.pos.x, skin.pos.y = 1700, 226 + 121 + 15; s.Update(); s.Update()
  eq(#skin:find('!SetWindowPosition'), 1, 'first snap')
  skin.pos.x, skin.pos.y = 1692, 226 + 121 + 8   -- Rainmeter applies the !Move
  for _ = 1, 40 do s.Update() end
  eq(#skin:find('!SetWindowPosition'), 1, 'moves after the snap')
end)

test('snaps only once per drag', function()
  local skin, s = card(100, 100)
  s.Update()
  skin.pos.x, skin.pos.y = 1700, 226 + 121 + 15
  for _ = 1, 40 do s.Update() end
  eq(#skin:find('!SetWindowPosition'), 1, 'moves')
end)

test('dropped near the slot below: moves to an 8 px gap', function()
  local x, y = drop(1700, 226 + 121 + 15)
  eq(x, 1692); eq(y, 226 + 121 + 8)
end)

test('dropped near the slot above', function()
  local x, y = drop(1680, 226 - 77 - 20)
  eq(x, 1692); eq(y, 226 - 77 - 8)
end)

test('dropped near the left side', function()
  local x, y = drop(1692 - 213 - 15, 240)
  eq(x, 1692 - 213 - 8); eq(y, 226)
end)

test('dropped far away: stays where it is', function()
  eq(drop(1300, 400), nil)
end)

test('already in the slot: no move', function()
  eq(drop(1692, 226 + 121 + 8), nil)
end)

test('picks the closest of two slots', function()
  local others = { PosCPU = '1692,226,213,121', PosGPU = '1692,355,213,94' }
  -- under CPU would be 355 (taken by GPU's top), under GPU is 457
  local x, y = drop(1692, 452, others)
  eq(x, 1692); eq(y, 457)
end)

test('tells the other cards where it is', function()
  local skin, s = card(10, 20)
  s.Update()
  local sent = skin:find('!SetVariable')
  eq(#sent, 6, 'cards told')
  eq(sent[1][2], 'PosStorage'); eq(sent[1][3], '10,20,213,77')
  eq(sent[1][4], 'FrostedGlass\\Cards\\Welcome')
end)

test('ignores broken position values', function()
  eq(drop(1700, 360, { PosCPU = 'abc' }), nil)
end)

test('lines up with a card far away in the same column', function()
  -- dropped 300 px below the CPU card, 10 px off its column
  local x, y = drop(1682, 700)
  eq(x, 1692); eq(y, 700)
end)

test('lines up top edges with a card in the same row', function()
  local x, y = drop(1300, 236)
  eq(x, 1300); eq(y, 226)
end)

test('keeps a 16 px margin from the screen edges', function()
  local s = mock.load('gap.lua', mock.new({ vars = { CURRENTCONFIG = 'R\\Cards\\Storage' } }))
  local x, y = s.Snap(1920 - 213 - 5, 10, 213, 77, {}, 1920, 1032)
  eq(x, 1920 - 213 - 16); eq(y, 16)
end)

test('turns off Rainmeter edge snapping', function()
  local skin = card(100, 100)
  eq(skin:find('!SnapEdges')[1][2], '0')
end)
test('reset stacks the card under the loaded cards above it', function()
  local skin = mock.new({ vars = { ROOTCONFIG = 'CG', CURRENTCONFIG = 'CG\\Cards\\Storage', WORKAREAWIDTH = '1920',
    PosWelcome = '1691,16,213,92', PosWeather = '1691,116,213,102', PosCPU = '900,-40,213,140', PosApps = '1691,700,213,72' },
    pos = { x = 50, y = 50, w = 213, h = 77 } })
  local s = mock.load('gap.lua', skin)
  s.Initialize()
  s.ResetColumn()
  local b = skin:find('!SetWindowPosition')[1]
  -- GPU is not loaded, Apps is below: 16 + 92+8 + 102+8 + 140+8
  eq(b[2], '16R'); eq(b[3], 16 + 100 + 110 + 148); eq(b[4], '100%')
end)

test('a reset move does not count as a drag', function()
  local skin = mock.new({ vars = { ROOTCONFIG = 'CG', CURRENTCONFIG = 'CG\\Cards\\Welcome', WORKAREAWIDTH = '1920' },
    pos = { x = 50, y = 50, w = 213, h = 92 } })
  local s = mock.load('gap.lua', skin)
  s.Initialize(); s.Update()
  s.ResetColumn()
  skin.pos.x, skin.pos.y = 1920 - 213 - 16, 16
  for _ = 1, 10 do s.Update() end
  eq(#skin:find('!SetWindowPosition'), 1, 'moves')
end)
-- a GPU card sitting 8 px under a CPU card at 1691,226 that is 140 tall
local function gpuUnderCpu(cpuPos)
  local skin = mock.new({ vars = { ROOTCONFIG = 'CG', CURRENTCONFIG = 'CG\\Cards\\GPU', PosCPU = '1691,226,213,140' },
    pos = { x = 1691, y = 374, w = 213, h = 94 } })
  local s = mock.load('gap.lua', skin)
  s.Initialize(); s.Update(); s.Update()   -- loaded, has seen the CPU card
  skin.vars.PosCPU = cpuPos; s.Update()    -- CPU card changes
  return skin
end

test('card above gets taller: card below moves down to keep the gap', function()
  local skin = gpuUnderCpu('1691,226,213,153')
  local b = skin:find('!SetWindowPosition')[1]
  eq(b[2], 1691); eq(b[3], 226 + 153 + 8)
end)

test('card above gets shorter: card below moves up', function()
  local skin = gpuUnderCpu('1691,226,213,121')
  eq(skin:find('!SetWindowPosition')[1][3], 226 + 121 + 8)
end)

test('card above dragged away: card below stays', function()
  local skin = gpuUnderCpu('900,500,213,140')
  eq(#skin:find('!SetWindowPosition'), 0)
end)

test('card above moved down to follow: card below follows too', function()
  local skin = gpuUnderCpu('1691,239,213,140,f')
  eq(skin:find('!SetWindowPosition')[1][3], 239 + 140 + 8)
end)

test('a card that followed tells the next card, and is not a drag', function()
  local skin = mock.new({ vars = { ROOTCONFIG = 'CG', CURRENTCONFIG = 'CG\\Cards\\GPU', PosCPU = '1691,226,213,140' },
    pos = { x = 1691, y = 374, w = 213, h = 94 } })
  local s = mock.load('gap.lua', skin)
  s.Initialize(); s.Update(); s.Update()
  skin.vars.PosCPU = '1691,226,213,153'; s.Update()
  skin.bangs = {}
  skin.pos.y = 226 + 153 + 8; s.Update()          -- Rainmeter applied the move
  local sent = skin:find('!SetVariable')
  eq(sent[1][3], '1691,387,213,94,f', 'broadcast')
  for _ = 1, 10 do s.Update() end
  eq(#skin:find('!SetWindowPosition'), 0, 'snaps after following')
end)
test('card not attached to the one above: no follow', function()
  local skin = mock.new({ vars = { ROOTCONFIG = 'CG', CURRENTCONFIG = 'CG\\Cards\\GPU', PosCPU = '1691,226,213,140' },
    pos = { x = 1691, y = 400, w = 213, h = 94 } })
  local s = mock.load('gap.lua', skin)
  s.Initialize(); s.Update(); s.Update()
  skin.vars.PosCPU = '1691,226,213,153'; s.Update()
  eq(#skin:find('!SetWindowPosition'), 0)
end)
-- ---------- a whole column moving at once ----------

-- Cards wired together like Rainmeter does: !SetVariable reaches the other card,
-- !UpdateMeasure runs its script now, and !SetWindowPosition moves the card.
local function column(list)
  local cards = {}
  for _, c in ipairs(list) do
    local skin = mock.new({ vars = { ROOTCONFIG = 'CG', CURRENTCONFIG = 'CG\\Cards\\' .. c.name },
      pos = { x = 1691, y = c.y, w = 213, h = c.h } })
    cards[c.name] = { skin = skin, script = mock.load('gap.lua', skin) }
  end
  for _, card in pairs(cards) do
    local record = card.skin.Bang
    card.skin.Bang = function(self, ...)
      record(self, ...)
      local b = { ... }
      local config = b[1] == '!UpdateMeasure' and b[3] or b[4]
      local target = type(config) == 'string' and cards[config:match('([^\\]+)$')]
      if b[1] == '!SetVariable' and target then target.skin.vars[b[2]] = tostring(b[3]) end
      if b[1] == '!UpdateMeasure' and target then target.script.Update() end
      if b[1] == '!SetWindowPosition' and b[5] == 0 then self.pos.x, self.pos.y = b[2], b[3] end
    end
  end
  for _, c in ipairs(list) do cards[c.name].script.Initialize() end
  for _ = 1, 2 do for _, c in ipairs(list) do cards[c.name].script.Update() end end
  return cards
end

local COLUMN = {
  { name = 'CPU', y = 226, h = 140 },
  { name = 'GPU', y = 374, h = 94 },
  { name = 'Storage', y = 476, h = 77 },
  { name = 'Network', y = 561, h = 110 },
}

test('a card gets taller: every card below moves in the same moment', function()
  local cards = column(COLUMN)
  local cpu = cards.CPU
  cpu.skin.pos.h = 186                       -- graph turned on, the card refreshes
  cpu.script.Initialize(); cpu.script.Update()
  eq(cards.GPU.skin.pos.y, 226 + 186 + 8, 'GPU')
  eq(cards.Storage.skin.pos.y, 226 + 186 + 8 + 94 + 8, 'Storage')
  eq(cards.Network.skin.pos.y, 226 + 186 + 8 + 94 + 8 + 77 + 8, 'Network')
end)

test('a card gets shorter: every card below moves up in the same moment', function()
  local cards = column(COLUMN)
  local cpu = cards.CPU
  cpu.skin.pos.h = 110
  cpu.script.Initialize(); cpu.script.Update()
  eq(cards.GPU.skin.pos.y, 226 + 110 + 8, 'GPU')
  eq(cards.Network.skin.pos.y, 226 + 110 + 8 + 94 + 8 + 77 + 8, 'Network')
end)

test('after moving together, the cards stay put', function()
  local cards = column(COLUMN)
  local cpu = cards.CPU
  cpu.skin.pos.h = 186
  cpu.script.Initialize(); cpu.script.Update()
  local moves = #cards.Network.skin:find('!SetWindowPosition')
  for _ = 1, 20 do for _, c in ipairs(COLUMN) do cards[c.name].script.Update() end end
  eq(#cards.Network.skin:find('!SetWindowPosition'), moves, 'Network moved again')
  eq(cards.Network.skin.pos.y, 226 + 186 + 8 + 94 + 8 + 77 + 8, 'Network')
end)

test('the regular "I am here" message does not wake the other cards', function()
  local skin, s = card(10, 20)
  s.Update()                                   -- loaded: wakes the others once
  skin.bangs = {}
  for _ = 1, 10 do s.Update() end
  eq(#skin:find('!UpdateMeasure'), 0)
end)

-- ---------- keeping the gap across a refresh ----------

test('saved card places read back the same', function()
  local s = mock.load('gap.lua', mock.new())
  local list = s.DecodeSeen(s.EncodeSeen({ CPU = { x = 1691, y = 226, w = 213, h = 140 }, Weather = { x = -5, y = 16, w = 213, h = 99 } }))
  eq(list.CPU.y, 226); eq(list.CPU.h, 140); eq(list.Weather.x, -5)
  eq(next(s.DecodeSeen(nil)), nil, 'no file')
  eq(next(s.DecodeSeen('CPU=broken')), nil, 'broken line')
end)

-- a GPU card under the CPU card; its first session sees the CPU card at 140 tall and saves that
local function gpuSession(dir, cpuPos)
  local skin = mock.new({ vars = { ROOTCONFIG = 'CG', CURRENTCONFIG = 'CG\\Cards\\GPU', SETTINGSPATH = dir, PosCPU = cpuPos },
    pos = { x = 1691, y = 374, w = 213, h = 94 } })
  local s = mock.load('gap.lua', skin)
  s.Initialize(); s.Update(); s.Update()
  return skin
end

test('after a refresh, a card still follows the card above when it got taller', function()
  local dir = os.tmpname(); os.remove(dir); dir = dir .. '-'
  gpuSession(dir, '1691,226,213,140')                       -- before: CPU 140 tall
  local skin = gpuSession(dir, '1691,226,213,186')          -- refreshed: CPU has its graph now
  local b = skin:find('!SetWindowPosition')[1]
  os.remove(dir .. 'FrostedGlass-Gap-GPU.txt')
  eq(b ~= nil, true, 'moves'); eq(b[3], 226 + 186 + 8)
end)

test('after a refresh with nothing changed, the card stays put', function()
  local dir = os.tmpname(); os.remove(dir); dir = dir .. '-'
  gpuSession(dir, '1691,226,213,140')
  local skin = gpuSession(dir, '1691,226,213,140')
  os.remove(dir .. 'FrostedGlass-Gap-GPU.txt')
  eq(#skin:find('!SetWindowPosition'), 0)
end)
