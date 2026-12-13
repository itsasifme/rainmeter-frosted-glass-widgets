-- Weather card logic. Data comes from Open-Meteo (free, no key):
--   1. MeasureWPlace finds where you are: your IP (ipinfo.io), or the city in WeatherLocation
--      (Open-Meteo place search). Then PlaceReady() runs.
--   2. MeasureWeather gets the current weather for that place. Then WeatherReady() runs.
-- Text in other languages can't pass through Lua in Rainmeter, so this script only sets keys
-- (like WCondKey=rain) and the card shows the words from Conditions.inc.

-- WMO weather code -> condition key (see Conditions.inc)
local CODES = {
    [0] = 'clear', [1] = 'mainlyclear', [2] = 'partly', [3] = 'overcast',
    [45] = 'fog', [48] = 'fog',
    [51] = 'drizzle', [53] = 'drizzle', [55] = 'drizzle',
    [56] = 'freezing', [57] = 'freezing', [66] = 'freezing', [67] = 'freezing',
    [61] = 'lightrain', [63] = 'rain', [65] = 'heavyrain',
    [71] = 'snow', [73] = 'snow', [77] = 'snow', [85] = 'snow',
    [75] = 'heavysnow', [86] = 'heavysnow',
    [80] = 'showers', [81] = 'showers', [82] = 'heavyrain',
    [95] = 'thunder', [96] = 'thunder', [99] = 'thunder',
}

-- countries that use °F and mph
local US_UNITS = { US = true, LR = true, MM = true }

-- Everything below marked "Global" can be called by the tests.

-- Global: condition key for a weather code; clear is "sunny" by day
function ConditionKey(code, isDay)
    local key = CODES[tonumber(code) or -1] or 'cloudy'
    if key == 'clear' then return isDay and 'sunny' or 'clear' end
    return key
end

-- Global: icon file name (in @Resources\Weather) for a condition key
function IconFor(key, isDay)
    local day = {
        sunny = 'clear-day', clear = 'clear-night', mainlyclear = 'clear-day', partly = 'partly-day',
        overcast = 'overcast', cloudy = 'cloudy', fog = 'fog', drizzle = 'drizzle', freezing = 'sleet',
        lightrain = 'drizzle', rain = 'rain', heavyrain = 'heavy-rain', snow = 'snow', heavysnow = 'snow',
        showers = 'showers-day', thunder = 'thunder',
    }
    local night = { mainlyclear = 'clear-night', partly = 'partly-night', showers = 'drizzle' }
    if not isDay and night[key] then return night[key] end
    return day[key] or 'cloudy'
end

-- Global: arrow number 0-7 (0 = up) showing where the wind blows to; Open-Meteo gives where it comes from
function ArrowIndex(fromDegrees)
    local to = ((tonumber(fromDegrees) or 0) + 180) % 360
    return math.floor((to + 22.5) / 45) % 8
end

-- Global: 'm' or 'u' from the Units setting, or from the country when the setting is empty
function PickUnits(setting, countryCode)
    if setting == 'm' or setting == 'u' then return setting end
    return US_UNITS[(countryCode or ''):upper()] and 'u' or 'm'
end

-- Global: Open-Meteo forecast address
function ForecastURL(lat, lon, units)
    local url = 'https://api.open-meteo.com/v1/forecast?latitude=' .. lat .. '&longitude=' .. lon
        .. '&current=temperature_2m,relative_humidity_2m,apparent_temperature,is_day,weather_code,wind_speed_10m,wind_direction_10m'
        .. '&timezone=auto'
    if units == 'u' then url = url .. '&temperature_unit=fahrenheit&wind_speed_unit=mph' end
    return url
end

-- Global: rounds "21.4" to "21", keeps "--" for missing values
function Round(value)
    local n = tonumber(value)
    if not n then return '--' end
    return tostring(math.floor(n + 0.5))
end

local function value(measure)
    return SKIN:GetMeasure(measure):GetStringValue()
end

function Initialize()
    -- a city in the settings: look it up by name (the name itself stays in Rainmeter, so any
    -- language works); otherwise MeasureWPlace keeps its ipinfo.io address
    local city = (SKIN:GetVariable('WeatherLocation') or ''):gsub('^%s+', ''):gsub('%s+$', '')
    if city ~= '' then
        SKIN:Bang('!SetOption', 'MeasureWPlace', 'URL',
            'https://geocoding-api.open-meteo.com/v1/search?name=#WeatherLocation#&count=1&format=json&language=#WeatherLanguage#')
    end
    SKIN:Bang('!EnableMeasure', 'MeasureWPlace')
    SKIN:Bang('!CommandMeasure', 'MeasureWPlace', 'Update')
end

function PlaceReady()
    local lat, lon = value('MeasureWLat'), value('MeasureWLon')
    if lat == '' or lon == '' then return end
    local units = PickUnits(SKIN:GetVariable('Units') or '', value('MeasureWCountry'))
    SKIN:Bang('!SetVariable', 'WUnit', units)
    SKIN:Bang('!SetOption', 'MeasureWeather', 'URL', ForecastURL(lat, lon, units))
    SKIN:Bang('!EnableMeasure', 'MeasureWeather')
    SKIN:Bang('!CommandMeasure', 'MeasureWeather', 'Update')
end

function WeatherReady()
    local code = value('MeasureWCode')
    if code == '' then return end
    local isDay = value('MeasureWIsDay') == '1'
    local key = ConditionKey(code, isDay)

    -- words in the chosen language, or English when Conditions.inc doesn't have it
    local lang = (SKIN:GetVariable('WeatherLanguage') or 'en'):lower()
    if not SKIN:GetVariable('Cond_' .. lang .. '_sunny') then lang = 'en' end

    SKIN:Bang('!SetVariable', 'WLang', lang)
    SKIN:Bang('!SetVariable', 'WCondKey', key)
    SKIN:Bang('!SetVariable', 'WIcon', IconFor(key, isDay))
    SKIN:Bang('!SetVariable', 'WTemp', Round(value('MeasureWTemp')))
    SKIN:Bang('!SetVariable', 'WFeels', Round(value('MeasureWFeels')))
    SKIN:Bang('!SetVariable', 'WHum', Round(value('MeasureWHumidity')))
    SKIN:Bang('!SetVariable', 'WWind', Round(value('MeasureWWind')))
    SKIN:Bang('!SetVariable', 'WWindDir', ArrowIndex(value('MeasureWWindDir')))
    SKIN:Bang('!UpdateMeasure', 'MeasureFontPick')
    SKIN:Bang('!UpdateMeterGroup', 'Weather')
    SKIN:Bang('!Redraw')
end

function Update()
    return 0
end
