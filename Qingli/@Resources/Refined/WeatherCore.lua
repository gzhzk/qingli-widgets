-- Pure Open-Meteo weather helpers shared by Weather.lua and tests.
-- CC BY-NC-SA 4.0. No Rainmeter globals are used at load time.
local M = {}

local function finite(n) return type(n)=='number' and n==n and math.abs(n)<10000 end

function M.tempNum(n)
    if not finite(n) then return '--' end
    local v=n<0 and math.ceil(n-0.5) or math.floor(n+0.5)
    return tostring(v==0 and 0 or v)
end

function M.temp(n) return M.tempNum(n)..'°' end

function M.dateParts(s)
    if type(s)~='string' then return nil end
    local y,m,d=s:match('^(%d%d%d%d)%-(%d%d)%-(%d%d)$')
    if not y then return nil end
    y,m,d=tonumber(y),tonumber(m),tonumber(d)
    if y<1970 or y>2200 or m<1 or m>12 or d<1 or d>31 then return nil end
    local ok,t=pcall(os.time,{year=y,month=m,day=d,hour=12})
    if not ok or not t or os.date('%Y-%m-%d',t)~=s then return nil end
    local previousYear=y-1
    local offsets={0,31,59,90,120,151,181,212,243,273,304,334}
    local leap=y%4==0 and (y%100~=0 or y%400==0)
    local ordinal=365*previousYear+math.floor(previousYear/4)-math.floor(previousYear/100)
        +math.floor(previousYear/400)+offsets[m]+d+((leap and m>2) and 1 or 0)
    return t,ordinal
end

function M.forecastDayLabel(date,todayDate)
    local stamp,day=M.dateParts(date)
    local _,today=M.dateParts(todayDate)
    if not stamp then return '--' end
    local distance=today and day-today or nil
    if distance==0 then return '今天' end
    if distance==1 then return '明天' end
    local names={'周日','周一','周二','周三','周四','周五','周六'}
    return names[tonumber(os.date('%w',stamp))+1]
end

function M.todayInOffset(utcOffset,now)
    now=now or os.time()
    if type(utcOffset)=='number' and utcOffset==utcOffset and math.abs(utcOffset)<=50400 then
        return os.date('!%Y-%m-%d',now+utcOffset)
    end
    return os.date('%Y-%m-%d',now)
end

function M.validate(data)
    if type(data)~='table' or data.error then return false end
    local c,d=data.current,data.daily
    if type(c)~='table' or type(d)~='table' then return false end
    if not finite(c.temperature_2m) or not finite(c.weather_code) or (c.is_day~=0 and c.is_day~=1) then return false end
    if type(c.time)~='string' then return false end
    local currentDate,hour,minute=c.time:match('^(%d%d%d%d%-%d%d%-%d%d)T(%d%d):(%d%d)$')
    if not currentDate or tonumber(hour)>23 or tonumber(minute)>59 then return false end
    local currentStamp,currentDay=M.dateParts(currentDate)
    if not currentStamp then return false end
    for _,key in ipairs({'time','weather_code','temperature_2m_min','temperature_2m_max'}) do
        if type(d[key])~='table' or #d[key]<5 then return false end
    end
    for i=1,5 do
        local t,day=M.dateParts(d.time[i])
        if not t or day~=currentDay+i-1 then return false end
        if not finite(d.weather_code[i]) or not finite(d.temperature_2m_min[i]) or not finite(d.temperature_2m_max[i]) then return false end
        if d.temperature_2m_min[i]>d.temperature_2m_max[i] then return false end
    end
    return true
end

function M.coordinates(lat,lon)
    return finite(lat) and finite(lon) and lat>=-90 and lat<=90 and lon>=-180 and lon<=180
end

function M.matchesLocation(data,loc)
    return type(data)=='table' and M.coordinates(data.latitude,data.longitude)
        and math.abs(data.latitude-loc.latitude)<=0.35
        and math.min(math.abs(data.longitude-loc.longitude),360-math.abs(data.longitude-loc.longitude))<=0.35
end

function M.cleanCity(city,country)
    if type(city)~='string' then return nil end
    city=city:gsub('[%z\1-\31#%[%]]',''):match('^%s*(.-)%s*$')
    if city=='' or #city>180 then return nil end
    -- Append 市 only to Chinese names from mainland China, never to an English
    -- fallback, or an existing county, district, prefecture or administrative name.
    if country=='CN' and city:find('[\228-\233][\128-\191][\128-\191]') then
        local suffixes={'市','县','区','自治州','旗','盟','地区','林区','特别行政区'}
        for _,suffix in ipairs(suffixes) do
            if city:sub(-#suffix)==suffix then return city end
        end
        city=city..'市'
    end
    return city
end

function M.validLocation(loc)
    return type(loc)=='table' and type(loc.city)=='string' and #loc.city>0 and #loc.city<=180
        and M.coordinates(loc.latitude,loc.longitude)
end

-- True only when the first daily row is dated before the location's current day.
function M.forecastBehind(data,todayDate)
    return type(data)=='table' and type(data.daily)=='table' and type(data.daily.time)=='table'
        and type(data.daily.time[1])=='string' and type(todayDate)=='string' and data.daily.time[1]<todayDate
end

return M
