return function(fw)
    local KEY='23.11667,113.25000'
    local BASE=1907712000 -- 2030-06-15 00:00 UTC, 08:00 in the test city
    local weatherSource=fw.decode(fw.path('Qingli/@Resources/Refined/Weather.lua'))

    local function openMeteoJson(dates,currentTime,latitude,longitude)
        local quotedDates={}
        for i=1,#dates do quotedDates[i]='"'..dates[i]..'"' end
        return table.concat({
            '{"latitude":',tostring(latitude or 23.1),',"longitude":',tostring(longitude or 113.2),
            ',"utc_offset_seconds":28800,"current":{"time":"',currentTime,
            '","temperature_2m":20,"weather_code":0,"is_day":0},"daily":{"time":[',
            table.concat(quotedDates,','),
            '],"weather_code":[0,1,2,3,45],"temperature_2m_max":[21,22,23,24,25],"temperature_2m_min":[11,12,13,14,15]}}'
        })
    end

    local function makeWeather(name,variableOverrides)
        local w={logs={},vars={
            WeatherProvider='OpenMeteo',LocationMode='Manual',DirectRouteVerified='0',
            LocationRefreshSeconds='3600',Scale='0.9',ManualCity='Guangzhou',
            ManualLatitude='23.11667',ManualLongitude='113.25'
        },locationRaw='',weatherRaw=''}
        for k,value in pairs(variableOverrides or {}) do w.vars[k]=value end
        w.dir=fw.tempDir()
        local skin={}
        function skin:GetVariable(key,default)
            if key=='@' then return fw.root..'/Qingli/@Resources/' end
            if key=='CURRENTPATH' then return w.dir end
            if w.vars[key]~=nil then return w.vars[key] end
            return default or ''
        end
        function skin:Bang(...)
            local parts={...}
            for i=1,#parts do parts[i]=tostring(parts[i]) end
            w.logs[#w.logs+1]=table.concat(parts,' | ')
        end
        function skin:GetMeasure(measure)
            return {GetStringValue=function()
                if measure=='LocationDownload' then return w.locationRaw end
                if measure=='WeatherDownload' then return w.weatherRaw end
                return ''
            end}
        end
        function skin:GetMeter() return nil end
        local env=setmetatable({},{__index=_G})
        env.SKIN=skin
        env.os=os
        env.dofile=function(path) return dofile((tostring(path):gsub('\\','/'))) end
        local chunk=fw.loadChunk(weatherSource,'@Weather.lua',env)
        chunk()
        w.env,w.skin=env,skin
        function w.clear() w.logs={} end
        function w.count(pattern)
            local count=0
            for _,event in ipairs(w.logs) do
                if event:find(pattern,1,true) then count=count+1 end
            end
            return count
        end
        function w.weatherUpdates() return w.count('!CommandMeasure | WeatherDownload | Update') end
        function w.locationUpdates() return w.count('!CommandMeasure | LocationDownload | Update') end
        function w.lastOption(meter,field)
            local prefix='!SetOption | '..meter..' | '..field..' | '
            for i=#w.logs,1,-1 do
                if w.logs[i]:sub(1,#prefix)==prefix then return w.logs[i]:sub(#prefix+1) end
            end
            return nil
        end
        function w.saveWeatherCache(raw,fetchedAt,key)
            local file=assert(io.open(w.dir..'weather-auto-cache.json','wb'))
            file:write('{"version":2,"key":"'..(key or KEY)..'","fetched_at":'..tostring(fetchedAt)..',"data":'..raw..'}')
            file:close()
        end
        return w
    end

    local function boot(w)
        w.env.Initialize()
        w.env.Update()
    end

    fw.test('open-meteo fresh cache defers the request until its fifteen-minute TTL',function()
        fw.setClock(BASE)
        local w=makeWeather('fresh')
        local raw=openMeteoJson({'2030-06-15','2030-06-16','2030-06-17','2030-06-18','2030-06-19'},'2030-06-15T08:00')
        w.saveWeatherCache(raw,BASE-60)
        boot(w)
        fw.assertEqual(w.weatherUpdates(),0)
        fw.advance(839);w.env.Update()
        fw.assertEqual(w.weatherUpdates(),0)
        fw.advance(2);w.env.Update()
        fw.assertEqual(w.weatherUpdates(),1)
    end)

    fw.test('open-meteo stale cache still renders and refreshes immediately',function()
        fw.setClock(BASE)
        local w=makeWeather('stale')
        local raw=openMeteoJson({'2030-06-15','2030-06-16','2030-06-17','2030-06-18','2030-06-19'},'2030-06-15T08:00')
        w.saveWeatherCache(raw,BASE-901)
        boot(w)
        fw.assertEqual(w.weatherUpdates(),1)
        fw.assertEqual(w.lastOption('Condition','Text'),'晴')
        fw.assertEqual(w.lastOption('ForecastDay1','Text'),'今天')
    end)

    fw.test('open-meteo failure backs off and a successful reload resets the schedule',function()
        fw.setClock(BASE)
        local w=makeWeather('backoff')
        boot(w)
        fw.assertEqual(w.weatherUpdates(),1)
        w.env.Failed()
        fw.advance(899);w.env.Update()
        fw.assertEqual(w.weatherUpdates(),1)
        fw.advance(2);w.env.Update()
        fw.assertEqual(w.weatherUpdates(),2)
        w.weatherRaw=openMeteoJson({'2030-06-15','2030-06-16','2030-06-17','2030-06-18','2030-06-19'},'2030-06-15T08:15')
        w.env.Reload()
        fw.advance(899);w.env.Update()
        fw.assertEqual(w.weatherUpdates(),2)
        fw.advance(2);w.env.Update()
        fw.assertEqual(w.weatherUpdates(),3)
    end)

    fw.test('open-meteo manual refresh bypasses a fresh cache with cooldown',function()
        fw.setClock(BASE)
        local w=makeWeather('manual')
        local raw=openMeteoJson({'2030-06-15','2030-06-16','2030-06-17','2030-06-18','2030-06-19'},'2030-06-15T08:00')
        w.saveWeatherCache(raw,BASE-60)
        boot(w)
        w.env.Retry()
        fw.assertEqual(w.weatherUpdates(),1)
        fw.advance(1);w.env.Retry()
        fw.assertEqual(w.weatherUpdates(),1)
        fw.advance(10);w.env.Retry()
        fw.assertEqual(w.weatherUpdates(),2)
    end)

    fw.test('open-meteo relocation to new coordinates sends one weather update',function()
        fw.setClock(BASE)
        local w=makeWeather('relocate',{LocationMode='AutoIP'})
        w.env.Initialize();w.env.Update()
        fw.assertEqual(w.locationUpdates(),1)
        w.locationRaw='{"success":true,"country_code":"CN","city":"Guangzhou","latitude":23.11667,"longitude":113.25}'
        w.env.LocationLoaded()
        w.env.Update()
        fw.assertEqual(w.weatherUpdates(),1)
        w.weatherRaw=openMeteoJson({'2030-06-15','2030-06-16','2030-06-17','2030-06-18','2030-06-19'},'2030-06-15T08:00')
        w.env.Reload()
        w.clear()
        w.env.LocateNow()
        w.locationRaw='{"success":true,"country_code":"CN","city":"Shenzhen","latitude":22.5431,"longitude":114.0579}'
        w.env.LocationLoaded()
        fw.assertEqual(w.weatherUpdates(),1)
        w.env.Update()
        fw.assertEqual(w.weatherUpdates(),1)
    end)

    fw.test('open-meteo location retry still sends a fresh location request',function()
        fw.setClock(BASE)
        local w=makeWeather('location-retry',{LocationMode='AutoIP'})
        w.env.Initialize();w.env.Update()
        fw.assertEqual(w.locationUpdates(),1)
        w.env.LocationFailed()
        w.clear()
        w.env.Retry()
        fw.assertEqual(w.locationUpdates(),1)
    end)

    fw.test('open-meteo past-midnight forecast refreshes even while the cache is fresh',function()
        local beforeMidnight=1907769000 -- 2030-06-15 23:50:00 in UTC+08
        fw.setClock(beforeMidnight)
        local w=makeWeather('rollover')
        local first=openMeteoJson({'2030-06-15','2030-06-16','2030-06-17','2030-06-18','2030-06-19'},'2030-06-15T23:00')
        w.saveWeatherCache(first,beforeMidnight-60)
        boot(w)
        fw.assertEqual(w.lastOption('ForecastDay1','Text'),'今天')
        fw.assertEqual(w.weatherUpdates(),0)

        fw.advance(600)
        w.env.Update()
        fw.assertEqual(w.weatherUpdates(),1)
        local staleLabel=w.lastOption('ForecastDay1','Text')
        fw.assertTrue(staleLabel~='今天', 'yesterday must not remain labelled today')
        fw.advance(1);w.env.Update()
        fw.assertEqual(w.weatherUpdates(),1)

        w.weatherRaw=openMeteoJson({'2030-06-16','2030-06-17','2030-06-18','2030-06-19','2030-06-20'},'2030-06-16T00:05')
        w.env.Reload()
        fw.assertEqual(w.lastOption('ForecastDay1','Text'),'今天')
        fw.advance(1);w.env.Update()
        fw.assertEqual(w.weatherUpdates(),1)
    end)
end
