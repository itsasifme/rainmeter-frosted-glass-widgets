-- Reruns clockcolor.ps1 when the wallpaper changes (a slideshow can change it every minute)
-- or when the clock is moved. Checking is cheap: Windows rewrites its wallpaper copy,
-- TranscodedWallpaper, on every change, so its size changes; and the clock's position.
-- PowerShell only starts when one of them changed and then stayed the same for WAIT seconds.

local WAIT = 2
local last, pending = nil, 0

-- size of a file in bytes, or 0. Global so the tests can call it.
function FileSize(path)
    local f = path and io.open(path, 'rb')
    if not f then return 0 end
    local size = f:seek('end') or 0
    f:close()
    return size
end

-- what we compare from one second to the next. Global so the tests can call it.
function Signature(size, x, y)
    return size .. '|' .. x .. '|' .. y
end

function Update()
    local wallpaper = (os.getenv('APPDATA') or '') .. '\\Microsoft\\Windows\\Themes\\TranscodedWallpaper'
    local now = Signature(FileSize(wallpaper), SKIN:GetX(), SKIN:GetY())
    if now ~= last then
        last = now
        pending = WAIT
    elseif pending > 0 then
        pending = pending - 1
        if pending == 0 then SKIN:Bang('!CommandMeasure', 'MeasureColorRun', 'Run') end
    end
    return 0
end
