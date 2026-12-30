return function(fw)
    local core=dofile(fw.path('Qingli/@Resources/Refined/WeatherCore.lua'))
    local json=dofile(fw.path('Qingli/@Resources/Refined/Json.lua'))
    local lunar=dofile(fw.path('Qingli/@Resources/Refined/Lunar.lua'))
    local storage=dofile(fw.path('Qingli/@Resources/Refined/Storage.lua'))

    local function validWeather()
        return {
            latitude=23.1,longitude=113.2,utc_offset_seconds=28800,
            current={time='2026-12-30T22:00',temperature_2m=20,weather_code=0,is_day=0},
            daily={
                time={'2026-12-30','2026-12-31','2027-01-01','2027-01-02','2027-01-03'},
                weather_code={0,1,2,3,45},
                temperature_2m_max={21,22,23,24,25},
                temperature_2m_min={11,12,13,14,15}
            }
        }
    end

    fw.test('weather core rounds temperatures and rejects non-finite values',function()
        fw.assertEqual(core.tempNum(20.4),'20')
        fw.assertEqual(core.tempNum(20.5),'21')
        fw.assertEqual(core.tempNum(-0.5),'-1')
        fw.assertEqual(core.tempNum(-0),'0')
        fw.assertEqual(core.tempNum(0/0),'--')
        fw.assertEqual(core.tempNum(math.huge),'--')
        fw.assertEqual(core.temp(21.5),'22°')
    end)

    fw.test('weather core parses real dates and rejects calendar overflow',function()
        fw.assertTrue(core.dateParts('2024-02-29'))
        fw.assertFalse(core.dateParts('2023-02-29'))
        fw.assertFalse(core.dateParts('2026-02-30'))
        fw.assertFalse(core.dateParts('1969-12-31'))
        fw.assertFalse(core.dateParts('2026-13-01'))
        fw.assertFalse(core.dateParts('not-a-date'))
    end)

    fw.test('weather core labels today tomorrow and year-end weekdays',function()
        fw.assertEqual(core.forecastDayLabel('2026-12-30','2026-12-30'),'今天')
        fw.assertEqual(core.forecastDayLabel('2026-12-31','2026-12-30'),'明天')
        local names={'周日','周一','周二','周三','周四','周五','周六'}
        local stamp=os.time{year=2027,month=1,day=1,hour=12}
        local expected=names[tonumber(os.date('%w',stamp))+1]
        fw.assertEqual(core.forecastDayLabel('2027-01-01','2026-12-30'),expected)
        fw.assertEqual(core.forecastDayLabel('2024-03-01','2024-02-29'),'明天')
        fw.assertEqual(core.forecastDayLabel('bad','2026-12-30'),'--')
    end)

    fw.test('weather core converts a UTC epoch into a location-local date',function()
        fw.assertEqual(core.todayInOffset(28800,1893528000),'2030-01-02')
        fw.assertEqual(core.todayInOffset(0,1893528000),'2030-01-01')
    end)

    fw.test('weather core validates the full forecast shape',function()
        fw.assertTrue(core.validate(validWeather()))
        local cases={
            function(d) d.current=setmetatable({},{}) end,
            function(d) d.current.weather_code=json.null end,
            function(d) d.current.is_day=2 end,
            function(d) d.current.time='2026-12-30T24:00' end,
            function(d) d.daily.time[2]='2027-01-02' end,
            function(d) d.daily.temperature_2m_max[1]=5 end,
            function(d) d.daily.temperature_2m_min[3]='x' end,
            function(d) d.daily.weather_code[5]=nil end,
            function(d) d.error=true end
        }
        for _,mutate in ipairs(cases) do
            local data=validWeather();mutate(data)
            fw.assertFalse(core.validate(data))
        end
    end)

    fw.test('weather core checks coordinates and dateline-tolerant locations',function()
        fw.assertFalse(core.coordinates(91,0))
        fw.assertFalse(core.coordinates(0,-181))
        fw.assertTrue(core.coordinates(-90,180))
        fw.assertTrue(core.matchesLocation({latitude=23.2,longitude=-179.9},{latitude=23.1,longitude=179.9}))
        fw.assertFalse(core.matchesLocation({latitude=24,longitude=113.2},{latitude=23.1,longitude=113.2}))
    end)

    fw.test('weather core cleans city names without inventing an English suffix',function()
        fw.assertEqual(core.cleanCity('  广州  ','CN'),'广州市')
        fw.assertEqual(core.cleanCity('北京市','CN'),'北京市')
        fw.assertEqual(core.cleanCity('深圳市','CN'),'深圳市')
        fw.assertEqual(core.cleanCity('Alexandria','CN'),'Alexandria')
        fw.assertEqual(core.cleanCity('A#B[1]','US'),'AB1')
        fw.assertFalse(core.cleanCity('','CN'))
        fw.assertFalse(core.cleanCity(string.rep('x',181),'US'))
    end)

    fw.test('weather core location records reject missing or out-of-range fields',function()
        fw.assertTrue(core.validLocation({city='GZ',latitude=23,longitude=113}))
        fw.assertFalse(core.validLocation({city='',latitude=23,longitude=113}))
        fw.assertFalse(core.validLocation({city='GZ',latitude=23,longitude=181}))
    end)

    fw.test('weather core detects only forecasts dated before the city today',function()
        local data=validWeather()
        fw.assertTrue(core.forecastBehind(data,'2026-12-31'))
        fw.assertFalse(core.forecastBehind(data,'2026-12-30'))
        fw.assertFalse(core.forecastBehind(data,'2026-12-29'))
        data.daily.time=nil
        fw.assertFalse(core.forecastBehind(data,'2026-12-31'))
    end)

    fw.test('json keeps null array slots and decodes surrogate pairs',function()
        local data=json.decode('{"a":[1,null,3],"text":"\\u4e2d\\u6587\\uD83D\\uDE00"}')
        fw.assertEqual(data.a[1],1)
        fw.assertEqual(data.a[2],json.null)
        fw.assertEqual(data.a[3],3)
        fw.assertEqual(#data.a,3)
        fw.assertNotContains(data.text,'\\u')
        fw.assertContains(data.text,'中文')
        fw.assertFalse(pcall(json.decode,'{"a":'))
        fw.assertFalse(pcall(json.decode,'['..string.rep('[',80)..']'..string.rep(']',80)))
    end)

    fw.test('lunar labels match known new years and leap months',function()
        local cases={
            {2024,2,10,'正月初一'}, {2025,1,29,'正月初一'}, {2025,7,25,'闰六月初一'},
            {2026,2,17,'正月初一'}, {2023,3,22,'闰二月初一'}, {2033,12,22,'闰冬月初一'}
        }
        for _,case in ipairs(cases) do
            fw.assertEqual(lunar.text(case[1],case[2],case[3]),case[4])
        end
        local first=lunar.convert(1901,2,19)
        fw.assertTrue(first~=nil)
        fw.assertEqual(first.month,1);fw.assertEqual(first.day,1)
        fw.assertFalse(lunar.convert(1901,2,18)~=nil)
        fw.assertFalse(lunar.convert(2101,1,29)~=nil)
    end)

    fw.test('storage keeps a recoverable backup and rejects unwritable paths',function()
        local dir=fw.tempDir()
        local path=dir..'settings.inc'
        fw.assertTrue(storage.write(path,'one'))
        fw.assertEqual(fw.read(path),'one')
        fw.assertTrue(storage.write(path,'two'))
        fw.assertEqual(fw.read(path),'two')
        fw.assertEqual(fw.read(path..'.bak'),'one')
        os.remove(path)
        fw.assertTrue(storage.recover(path))
        fw.assertEqual(fw.read(path),'one')
        fw.assertFalse(storage.write(dir..'missing/sub/file','x'))
        fw.assertEqual(storage.recover(dir..'nothing'),false)
    end)
end
