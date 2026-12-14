-- Lines cards up when you drop them, like guides in a design app.
-- Each card tells the other cards where it is. When you drop a card, its left/right
-- and top/bottom are pulled (each on its own) to the closest of:
--   * the same edge of any other card (to line up columns and rows)
--   * an even gap next to, above or below a nearby card
--   * an even margin from the screen edges
-- Cards never move on load or refresh, only after you drag one, or when the card right above
-- changes height (another version of it, a graph turned on, or the Apps card resizing), so the
-- gap stays even. A card that moves wakes the others at once, so every card below it moves
-- together instead of one a second, and no card covers the next while they catch up.
-- Each card saves where it last saw the others, so this works across a refresh too, like
-- turning every graph on in Settings.inc and refreshing all cards at once.

local NAMES = { 'Welcome', 'Weather', 'CPU', 'GPU', 'Apps', 'Storage', 'Network' }
local GAP = 8      -- gap between cards
local MARGIN = 16  -- gap to the screen edges
local SNAP = 24    -- how close (in pixels) an edge must be to get pulled in

function Initialize()
    root = SKIN:GetVariable('ROOTCONFIG')
    me = SKIN:GetVariable('CURRENTCONFIG')
    myName = me:match('([^\\]+)$')
    lastX, lastY, stable, tick = nil, nil, 0, 0
    dragged = false             -- true only after you move the card
    expectX, expectY = nil, nil -- where our own move will put the card
    followUntil = -1            -- while tick <= this, tell others we moved to follow a card
    busy = false                -- true while Update runs, so a card waking us can't run it twice
    -- last known place of each other card, kept in a file so a refresh doesn't forget it
    local dir = SKIN:GetVariable('SETTINGSPATH')
    seenFile = dir and (dir .. 'FrostedGlass-Gap-' .. myName .. '.txt')
    seen = LoadSeen(seenFile)
    -- Rainmeter's own edge snapping pulls cards together with no gap, so turn it off
    SKIN:Bang('!SnapEdges', '0')
end

-- seen as text, one 'Name=x,y,w,h' line per card, and back. Global so the tests can call them.
function EncodeSeen(list)
    local lines = {}
    for n, p in pairs(list) do
        table.insert(lines, n .. '=' .. p.x .. ',' .. p.y .. ',' .. p.w .. ',' .. p.h)
    end
    table.sort(lines)
    return table.concat(lines, '\n')
end

function DecodeSeen(text)
    local list = {}
    for n, x, y, w, h in (text or ''):gmatch('(%w+)=(-?%d+),(-?%d+),(%d+),(%d+)') do
        list[n] = { x = tonumber(x), y = tonumber(y), w = tonumber(w), h = tonumber(h) }
    end
    return list
end

function LoadSeen(path)
    local f = path and io.open(path, 'r')
    if not f then return {} end
    local text = f:read('*a')
    f:close()
    return DecodeSeen(text)
end

local function saveSeen()
    local f = seenFile and io.open(seenFile, 'w')
    if not f then return end
    f:write(EncodeSeen(seen))
    f:close()
end

-- wake: also ask the other cards to check right away instead of at their next update,
-- so a whole column follows a card at once rather than one card a second
local function broadcast(x, y, w, h, wake)
    local pos = x .. ',' .. y .. ',' .. w .. ',' .. h
    -- ',f' = moved to follow the card above, so the card below should follow too
    if tick <= followUntil then pos = pos .. ',f' end
    for _, n in ipairs(NAMES) do
        if n ~= myName then
            SKIN:Bang('!SetVariable', 'Pos' .. myName, pos, root .. '\\Cards\\' .. n)
        end
    end
    if wake then
        for _, n in ipairs(NAMES) do
            if n ~= myName then SKIN:Bang('!UpdateMeasure', 'MeasureGap', root .. '\\Cards\\' .. n) end
        end
    end
end

local function others()
    local list = {}
    for _, n in ipairs(NAMES) do
        local ox, oy, ow, oh = (SKIN:GetVariable('Pos' .. n) or ''):match('^(-?%d+),(-?%d+),(%d+),(%d+)')
        if n ~= myName and ox then
            table.insert(list, { x = tonumber(ox), y = tonumber(oy), w = tonumber(ow), h = tonumber(oh) })
        end
    end
    return list
end

-- closest candidate to v within SNAP, or v itself
local function closest(v, candidates)
    local best, bestD = v, SNAP + 1
    for _, c in ipairs(candidates) do
        local d = math.abs(c - v)
        if d < bestD then best, bestD = c, d end
    end
    return best
end

-- Where a card dropped at x,y (size w,h) should go. Global so the tests can call it.
function Snap(x, y, w, h, cards, screenW, screenH)
    local xs, ys = {}, {}
    local reach = GAP + SNAP
    for _, o in ipairs(cards) do
        -- line up with its edges, wherever it is
        table.insert(xs, o.x); table.insert(xs, o.x + o.w - w)
        table.insert(ys, o.y); table.insert(ys, o.y + o.h - h)
        local sameRow = y < o.y + o.h + reach and y + h > o.y - reach
        local sameColumn = x < o.x + o.w + reach and x + w > o.x - reach
        if sameRow then table.insert(xs, o.x + o.w + GAP); table.insert(xs, o.x - w - GAP) end
        if sameColumn then table.insert(ys, o.y + o.h + GAP); table.insert(ys, o.y - h - GAP) end
    end
    if screenW and screenW > 0 then table.insert(xs, MARGIN); table.insert(xs, screenW - w - MARGIN) end
    if screenH and screenH > 0 then table.insert(ys, MARGIN); table.insert(ys, screenH - h - MARGIN) end
    return closest(x, xs), closest(y, ys)
end

-- If the card right above this one changed height in place (or moved to follow its own
-- card above), returns the Y that keeps the even gap. was/now are {x, y, w, h, follow}.
-- Global so the tests can call it.
function FollowY(x, y, w, was, now)
    if not was or (was.y == now.y and was.h == now.h) then return nil end
    local attached = y == was.y + was.h + GAP and x < was.x + was.w and x + w > was.x
    local resized = was.x == now.x and was.y == now.y and was.h ~= now.h
    if attached and (resized or now.follow) then return now.y + now.h + GAP end
    return nil
end

-- checks every other card against where it was last time
local function follow(x, y, w)
    local target, changed = nil, false
    for _, n in ipairs(NAMES) do
        local v = SKIN:GetVariable('Pos' .. n) or ''
        local ox, oy, ow, oh = v:match('^(-?%d+),(-?%d+),(%d+),(%d+)')
        if n ~= myName and ox then
            local now = { x = tonumber(ox), y = tonumber(oy), w = tonumber(ow), h = tonumber(oh),
                follow = v:find(',f$') ~= nil }
            local was = seen[n]
            target = FollowY(x, y, w, was, now) or target
            if not was or was.x ~= now.x or was.y ~= now.y or was.w ~= now.w or was.h ~= now.h then
                changed = true
            end
            seen[n] = now
        end
    end
    if changed then saveSeen() end
    return target
end

-- top-down order of the column that "Reset card positions" builds
local COLUMN = { 'Welcome', 'Weather', 'CPU', 'GPU', 'Storage', 'Network', 'Apps' }

-- Y for this card in the column: under the loaded cards above it, using their real
-- heights, so taller or shorter versions of a card still get even gaps. Global for the tests.
function ColumnY(name, heights)
    local y = MARGIN
    for _, n in ipairs(COLUMN) do
        if n == name then break end
        if heights[n] then y = y + heights[n] + GAP end
    end
    return y
end

-- Called from the "Reset card positions" menu: puts this card back in the right-hand column.
function ResetColumn()
    local heights = {}
    for _, n in ipairs(NAMES) do
        local _, _, _, h = (SKIN:GetVariable('Pos' .. n) or ''):match('^(-?%d+),(-?%d+),(%d+),(%d+)')
        if n ~= myName and h then heights[n] = tonumber(h) end
    end
    local y = ColumnY(myName, heights)
    local screenW = tonumber(SKIN:GetVariable('WORKAREAWIDTH')) or 0
    expectX, expectY = screenW - SKIN:GetW() - MARGIN, y
    -- "16R" = 16 px from the right edge of the screen, on any screen size
    SKIN:Bang('!SetWindowPosition', MARGIN .. 'R', y, '100%', '0%')
end

local step

function Update()
    -- another card woke this one while it was still busy, for example while it was waking
    -- the others: nothing to do, and running again here would mix up its state
    if busy then return 0 end
    busy = true
    local ok, err = pcall(step)
    busy = false
    if not ok then error(err) end
    return 0
end

step = function()
    local x, y, w, h = SKIN:GetX(), SKIN:GetY(), SKIN:GetW(), SKIN:GetH()
    tick = tick + 1

    -- where the card was loaded: never snap here, so cards stay put on refresh and login.
    -- The size may be new (a graph turned on), so wake the cards below.
    if lastX == nil then
        lastX, lastY = x, y
        broadcast(x, y, w, h, true)
        return 0
    end

    if x ~= lastX or y ~= lastY then
        lastX, lastY, stable = x, y, 0
        if x == expectX and y == expectY then
            expectX, expectY = nil, nil -- our own snap, not a drag
        else
            dragged = true
        end
        broadcast(x, y, w, h, true)
        return 0
    end
    if tick % 5 == 0 then broadcast(x, y, w, h) end -- also reach cards loaded later

    if not dragged then
        -- keep the gap when the card above changes height
        local fy = follow(x, y, w)
        if fy and fy ~= y then
            expectX, expectY = x, fy
            followUntil = tick + 3
            SKIN:Bang('!SetWindowPosition', x, fy, 0, 0)
            -- tell the card below where this one is going now, so it moves at the same time
            broadcast(x, fy, w, h, true)
        end
        return 0
    end
    stable = stable + 1
    if stable ~= 1 then return 0 end -- act once, a second after the card stops moving
    dragged = false

    local nx, ny = Snap(x, y, w, h, others(),
        tonumber(SKIN:GetVariable('WORKAREAWIDTH')), tonumber(SKIN:GetVariable('WORKAREAHEIGHT')))
    if nx ~= x or ny ~= y then
        expectX, expectY = nx, ny
        -- set the top-left corner in pixels, whatever anchor the layout used
        SKIN:Bang('!SetWindowPosition', nx, ny, 0, 0)
    end
    return 0
end
