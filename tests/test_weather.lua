local mock = require('mock')

local w = mock.load('weather.lua', mock.new())

test('clear sky is sunny by day and clear at night', function()
  eq(w.ConditionKey(0, true), 'sunny'); eq(w.ConditionKey('0', false), 'clear')
  eq(w.IconFor('sunny', true), 'clear-day'); eq(w.IconFor('clear', false), 'clear-night')
end)

test('weather codes map to conditions', function()
  eq(w.ConditionKey(2, true), 'partly'); eq(w.ConditionKey(3, true), 'overcast')
  eq(w.ConditionKey(45, true), 'fog'); eq(w.ConditionKey(53, true), 'drizzle')
  eq(w.ConditionKey(61, true), 'lightrain'); eq(w.ConditionKey(65, true), 'heavyrain')
  eq(w.ConditionKey(82, true), 'heavyrain'); eq(w.ConditionKey(67, true), 'freezing')
  eq(w.ConditionKey(75, true), 'heavysnow'); eq(w.ConditionKey(96, true), 'thunder')
end)

test('unknown or missing code is cloudy', function()
  eq(w.ConditionKey(42, true), 'cloudy'); eq(w.ConditionKey(nil, true), 'cloudy')
  eq(w.IconFor('nothing', true), 'cloudy')
end)

test('night icons for partly cloudy and showers', function()
  eq(w.IconFor('partly', true), 'partly-day'); eq(w.IconFor('partly', false), 'partly-night')
  eq(w.IconFor('showers', true), 'showers-day'); eq(w.IconFor('showers', false), 'drizzle')
  eq(w.IconFor('mainlyclear', false), 'clear-night')
end)

test('every condition has an icon file', function()
  for _, key in ipairs({ 'sunny', 'clear', 'mainlyclear', 'partly', 'overcast', 'cloudy', 'fog', 'drizzle',
      'freezing', 'lightrain', 'rain', 'heavyrain', 'snow', 'heavysnow', 'showers', 'thunder' }) do
    for _, day in ipairs({ true, false }) do
      local f = io.open('Skins/FrostedGlass/@Resources/Weather/' .. w.IconFor(key, day) .. '.png', 'rb')
      eq(f ~= nil, true, key .. ' icon')
      if f then f:close() end
    end
  end
end)

test('wind arrow points where the wind blows to', function()
  eq(w.ArrowIndex(0), 4, 'north wind blows south')
  eq(w.ArrowIndex(270), 2, 'west wind blows east')
  eq(w.ArrowIndex(135), 7, 'south-east wind blows north-west')
  eq(w.ArrowIndex(nil), 4)
end)

test('units: setting wins, otherwise the country decides', function()
  eq(w.PickUnits('m', 'US'), 'm'); eq(w.PickUnits('u', 'BD'), 'u')
  eq(w.PickUnits('', 'US'), 'u'); eq(w.PickUnits('', 'bd'), 'm'); eq(w.PickUnits('', ''), 'm')
end)

test('forecast address asks for US units only when needed', function()
  local m = w.ForecastURL('23.7', '90.4', 'm')
  eq(m:find('latitude=23.7&longitude=90.4', 1, true) ~= nil, true)
  eq(m:find('fahrenheit', 1, true), nil)
  eq(w.ForecastURL('1', '2', 'u'):find('temperature_unit=fahrenheit&wind_speed_unit=mph', 1, true) ~= nil, true)
end)

test('rounds values and keeps -- when missing', function()
  eq(w.Round('21.4'), '21'); eq(w.Round('21.5'), '22'); eq(w.Round('-3.6'), '-4'); eq(w.Round(''), '--')
end)

test('a city in the settings switches to the place search', function()
  local skin = mock.new({ vars = { WeatherLocation = 'Tokyo' } })
  local s = mock.load('weather.lua', skin)
  s.Initialize()
  eq(skin:option('MeasureWPlace', 'URL'):find('geocoding-api.open-meteo.com', 1, true) ~= nil, true)
end)

test('no city: keeps the IP lookup', function()
  local skin = mock.new({ vars = { WeatherLocation = '' } })
  local s = mock.load('weather.lua', skin)
  s.Initialize()
  eq(skin:option('MeasureWPlace', 'URL'), nil)
  eq(#skin:find('!EnableMeasure'), 1)
end)

test('weather data becomes keys and numbers', function()
  local skin = mock.new({
    vars = { WeatherLanguage = 'bn', Cond_bn_sunny = '?' },
    measures = { MeasureWCode = '61', MeasureWIsDay = '0', MeasureWTemp = '24.6', MeasureWFeels = '27.2',
      MeasureWHumidity = '88', MeasureWWind = '7.9', MeasureWWindDir = '180' } })
  local s = mock.load('weather.lua', skin)
  s.WeatherReady()
  eq(skin.vars.WCondKey, 'lightrain'); eq(skin.vars.WIcon, 'drizzle'); eq(skin.vars.WLang, 'bn')
  eq(skin.vars.WTemp, '25'); eq(skin.vars.WFeels, '27'); eq(skin.vars.WWind, '8'); eq(skin.vars.WWindDir, '0')
end)

test('a language without words falls back to English', function()
  local skin = mock.new({ vars = { WeatherLanguage = 'xx' }, measures = { MeasureWCode = '0', MeasureWIsDay = '1' } })
  local s = mock.load('weather.lua', skin)
  s.WeatherReady()
  eq(skin.vars.WLang, 'en'); eq(skin.vars.WCondKey, 'sunny')
end)

test('place found: picks units and asks for the weather', function()
  local skin = mock.new({ vars = { Units = '' }, measures = { MeasureWLat = '40.7', MeasureWLon = '-74.0', MeasureWCountry = 'US' } })
  local s = mock.load('weather.lua', skin)
  s.PlaceReady()
  eq(skin.vars.WUnit, 'u')
  eq(skin:option('MeasureWeather', 'URL'):find('latitude=40.7&longitude=-74.0', 1, true) ~= nil, true)
end)
