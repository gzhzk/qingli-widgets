return function(fw)
    local Q=dofile(fw.path('Qingli/@Resources/Refined/QWeather.lua'))
    local json=dofile(fw.path('Qingli/@Resources/Refined/Json.lua'))
    local location={latitude=23.11667,longitude=113.25,city='Guangzhou'}
    local key='23.11667,113.25000'

    local function fixtures(now)
        local localNow=now+28800
        local date=os.date('!%Y-%m-%d',localNow)
        local update=os.date('!%Y-%m-%dT%H:%M:00',localNow)..'+08:00'
        local current={code='200',updateTime=update,
            fxLink='https://www.qweather.com/weather/guangzhou-101280101.html',
            now={obsTime=update,temp='20',icon='150',text='Sunny'}}
        local rows={}
        for i=0,6 do
            rows[#rows+1]={fxDate=os.date('!%Y-%m-%d',localNow+i*86400),
                tempMax='21',tempMin='11',iconDay='150',textDay='Sunny',iconNight='150',textNight='Clear',
                sunrise='07:05',sunset='17:50'}
        end
        local daily={code='200',updateTime=update,
            fxLink='https://www.qweather.com/weather/guangzhou-101280101.html',daily=rows}
        return current,daily,date
    end

    local function harness(now)
        local fixtureCurrent,fixtureDaily,date=fixtures(now)
        local state={events={},current=nil,daily=nil,written={}}
        local ctx={json=json,cityOnly=true,resources=fw.root..'/Qingli/@Resources/Refined/',
            cacheDir='/unused/',changed=function() end,log=function() end,
            quote=function(s) return '"'..tostring(s):gsub('\\','\\\\'):gsub('"','\\"')..'"' end,
            set=function(name,field,value) state.events[#state.events+1]='SET '..tostring(name)..' '..tostring(field) end,
            read=function(path)
                if path:find('QWeather.local.json',1,true) then
                    return {apiHost='abcxyz.qweatherapi.com',apiKey='0123456789abcdef0123'}
                elseif path:find('qweather-current-cache.json',1,true) then return state.current
                elseif path:find('qweather-daily-cache.json',1,true) then return state.daily end
                return nil
            end}
        ctx.storage={recover=function() return false end,
            write=function(path,data) state.written[path]=data;return true end}
        ctx.skin={
            Bang=function(self,...)
                local parts={...}
                for i=1,#parts do parts[i]=tostring(parts[i]) end
                state.events[#state.events+1]=table.concat(parts,' | ')
            end,
            GetMeasure=function(self,name)
                return {GetStringValue=function()
                    if name=='QWeatherCurrent' then return state.currentRaw or '' end
                    if name=='QWeatherDaily' then return state.dailyRaw or '' end
                    return ''
                end}
            end}
        local function saved(data,at)
            return {version=2,key=key,at=at,data=data}
        end
        ctx.state=state
        ctx.fixtureCurrent,ctx.fixtureDaily,ctx.date=fixtureCurrent,fixtureDaily,date
        ctx.saved=saved
        function ctx.count(kind)
            local count=0
            for _,event in ipairs(state.events) do
                if event:find('!CommandMeasure',1,true) and event:find(kind,1,true) then count=count+1 end
            end
            return count
        end
        function ctx.clear() state.events={} end
        return ctx
    end

    fw.test('qweather timestamp parses explicit offsets and rejects malformed input',function()
        local first,offset=Q.timestamp('2026-12-30T22:00:00+08:00')
        local second=Q.timestamp('2026-12-30T14:00:00Z')
        fw.assertEqual(first,second)
        fw.assertEqual(offset,28800)
        fw.assertFalse(Q.timestamp('2026-12-30T22:00:00'))
        fw.assertFalse(Q.timestamp('2026-02-30T00:00:00Z'))
        fw.assertFalse(Q.timestamp('2026-12-30T24:00:00Z'))
    end)

    fw.test('qweather credentials reject lookalike hosts and malformed keys',function()
        fw.assertTrue(Q.credentials({apiHost='abcxyz.qweatherapi.com',apiKey='0123456789abcdef0123'}))
        fw.assertFalse(Q.credentials({apiHost='qweatherapi.com.evil.example',apiKey='0123456789abcdef0123'}))
        fw.assertFalse(Q.credentials({apiHost='abc..qweatherapi.com',apiKey='0123456789abcdef0123'}))
        fw.assertFalse(Q.credentials({apiHost='abcxyz.qweatherapi.com',apiKey='short'}))
        fw.assertFalse(Q.credentials({apiHost='abcxyz.qweatherapi.com',apiKey='0123456789abcdef 123'}))
    end)

    fw.test('qweather map codes use day and night icon variants',function()
        fw.assertEqual(Q.icon('100',1),'sunny')
        fw.assertEqual(Q.icon('100',0),'night')
        fw.assertEqual(Q.icon('104',1),'overcast')
        fw.assertEqual(Q.icon('302',0),'thunder-night')
        fw.assertEqual(Q.icon('309',1),'drizzle')
        fw.assertEqual(Q.icon('not-a-code',1),'unknown')
    end)

    fw.test('qweather normalizes and validates city-v7 current and daily data',function()
        fw.setClock(fw.localEpoch(2030,6,15,12,0,0))
        local now=os.time()
        local ctx=harness(now)
        local current=Q.normalizeCurrent(ctx.fixtureCurrent)
        fw.assertTrue(Q.validCurrent(current))
        fw.assertEqual(current.source_api,'city-v7')
        local daily=Q.normalizeDaily(ctx.fixtureDaily)
        fw.assertTrue(Q.validDaily(daily))
        fw.assertEqual(#daily.days,7)
        local view=Q.view({data=current,at=now},{data=daily,at=now},now)
        fw.assertTrue(view~=nil and view.current~=nil and view.daily~=nil)
        fw.assertEqual(view.daily.time[1],ctx.date)
        fw.assertTrue(Q.validDaily(daily))
        local broken=Q.normalizeDaily({code='200',updateTime=ctx.fixtureDaily.updateTime,
            daily={ctx.fixtureDaily.daily[1],ctx.fixtureDaily.daily[1]}})
        fw.assertFalse(Q.validDaily(broken))
        fw.assertFalse(Q.validCurrent({condition={code='150',text='Sunny'},temperature={value=20,unit='F'}}))
    end)

    fw.test('qweather fresh current and daily caches suppress startup requests',function()
        fw.setClock(fw.localEpoch(2030,6,15,12,0,0))
        local now=os.time()
        local ctx=harness(now)
        ctx.state.current=ctx.saved(ctx.fixtureCurrent,now-100)
        ctx.state.daily=ctx.saved(ctx.fixtureDaily,now-1800)
        local adapter=Q.new(ctx)
        fw.assertFalse(adapter.configError~=nil)
        adapter:setLocation(location,key)
        fw.assertEqual(ctx.count('QWeatherCurrent'),0)
        fw.assertEqual(ctx.count('QWeatherDaily'),0)
        fw.assertTrue(adapter:view()~=nil)

        fw.advance(801)
        adapter:tick()
        fw.assertEqual(ctx.count('QWeatherCurrent'),1)
        fw.assertEqual(ctx.count('QWeatherDaily'),0)
    end)

    fw.test('qweather daily TTL is independent from the current TTL',function()
        fw.setClock(fw.localEpoch(2030,6,15,12,0,0))
        local now=os.time()
        local ctx=harness(now)
        ctx.state.current=ctx.saved(ctx.fixtureCurrent,now-100)
        ctx.state.daily=ctx.saved(ctx.fixtureDaily,now-3700)
        local adapter=Q.new(ctx)
        adapter:setLocation(location,key)
        fw.assertEqual(ctx.count('QWeatherCurrent'),0)
        fw.assertEqual(ctx.count('QWeatherDaily'),1)
    end)

    fw.test('qweather stale caches still display and trigger both refreshes',function()
        fw.setClock(fw.localEpoch(2030,6,15,12,0,0))
        local now=os.time()
        local ctx=harness(now)
        ctx.state.current=ctx.saved(ctx.fixtureCurrent,now-2000)
        ctx.state.daily=ctx.saved(ctx.fixtureDaily,now-4000)
        local adapter=Q.new(ctx)
        adapter:setLocation(location,key)
        fw.assertEqual(ctx.count('QWeatherCurrent'),1)
        fw.assertEqual(ctx.count('QWeatherDaily'),1)
        fw.assertTrue(adapter:view()~=nil)
    end)

    fw.test('qweather manual retry bypasses fresh-cache deferral',function()
        fw.setClock(fw.localEpoch(2030,6,15,12,0,0))
        local now=os.time()
        local ctx=harness(now)
        ctx.state.current=ctx.saved(ctx.fixtureCurrent,now-100)
        ctx.state.daily=ctx.saved(ctx.fixtureDaily,now-1800)
        local adapter=Q.new(ctx)
        adapter:setLocation(location,key)
        ctx.clear()
        adapter:retry()
        fw.assertEqual(ctx.count('QWeatherCurrent'),1)
        fw.assertEqual(ctx.count('QWeatherDaily'),1)
    end)
end
