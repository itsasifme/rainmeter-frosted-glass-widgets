-- Uses the Anurati font for the day name when Anurati.otf is in @Resources\Fonts,
-- otherwise Bruno Ace, which comes with the widgets. Anurati is a little narrower, so each
-- clock version gives its own sizes for it (AnuratiShortSize and so on) that still fit WEDNESDAY.
function Initialize()
    local names = { 'Anurati.otf', 'Anurati-Regular.otf', 'Anurati.ttf' }
    for _, n in ipairs(names) do
        local f = io.open(SKIN:GetVariable('@') .. 'Fonts\\' .. n, 'r')
        if f then
            f:close()
            SKIN:Bang('!SetVariable', 'DayFace', 'Anurati')
            for _, v in ipairs({ 'ShortSize', 'ShortSpacing', 'LongSize', 'LongSpacing' }) do
                local value = SKIN:GetVariable('Anurati' .. v)
                if value and value ~= '' then SKIN:Bang('!SetVariable', v, value) end
            end
            break
        end
    end
    SKIN:Bang('!UpdateMeasure', 'MeasureDay')
end

function Update()
    return 0
end
