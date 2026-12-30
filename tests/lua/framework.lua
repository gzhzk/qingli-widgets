-- Tiny dependency-free test harness. Keeps Lua tests compatible with 5.1 and 5.2+.
local F = {}

local function isWindows() return package.config:sub(1,1)=='\\' end
local function normalize(path) return (tostring(path):gsub('\\','/')) end
local function shellQuote(path) return '"'..tostring(path)..'"' end

local function makeDir(path)
    local command
    if isWindows() then
        command='mkdir '..shellQuote((path:gsub('/','\\')))..' >nul 2>nul'
    else
        command='mkdir -p '..shellQuote(path)
    end
    local ok=os.execute(command)
    return ok==true or ok==0
end

local function removeDir(path)
    local command
    if isWindows() then
        command='rmdir /s /q '..shellQuote((path:gsub('/','\\')))..' >nul 2>nul'
    else
        command='rm -rf '..shellQuote(path)
    end
    os.execute(command)
end

local function loadChunk(source,name,env)
    if setfenv then
        local chunk,err=loadstring(source,name)
        if not chunk then error(err,0) end
        setfenv(chunk,env)
        return chunk
    end
    local chunk,err=load(source,name,'t',env)
    if not chunk then error(err,0) end
    return chunk
end

-- Rainmeter stores some scripts as UTF-16LE BOM. Tests read the actual bytes.
local function decodeSource(path)
    local file=assert(io.open(path,'rb'))
    local raw=file:read('*a');file:close()
    if raw:sub(1,2)~='\255\254' then
        if raw:sub(1,3)=='\239\187\191' then return raw:sub(4) end
        return raw
    end
    local out={}
    local i=3
    while i<=#raw do
        local low=raw:byte(i) or 0
        local high=raw:byte(i+1) or 0
        local n=low+high*256
        i=i+2
        if n>=0xD800 and n<=0xDBFF then
            local low2=raw:byte(i) or 0
            local high2=raw:byte(i+1) or 0
            local tail=low2+high2*256
            if tail>=0xDC00 and tail<=0xDFFF then
                n=0x10000+(n-0xD800)*1024+(tail-0xDC00)
                i=i+2
            end
        end
        if n<128 then
            out[#out+1]=string.char(n)
        elseif n<2048 then
            out[#out+1]=string.char(192+math.floor(n/64),128+n%64)
        elseif n<65536 then
            out[#out+1]=string.char(224+math.floor(n/4096),128+math.floor(n/64)%64,128+n%64)
        else
            out[#out+1]=string.char(240+math.floor(n/262144),128+math.floor(n/4096)%64,
                128+math.floor(n/64)%64,128+n%64)
        end
    end
    return table.concat(out)
end

function F.new(root)
    local self={root=normalize(root or '.'),tests={},cleanups={},clock=nil}
    self.realTime=os.time
    self.realDate=os.date

    function self.test(name,fn) self.tests[#self.tests+1]={name=name,fn=fn} end
    function self.after(fn) self.cleanups[#self.cleanups+1]=fn end

    function self.assertEqual(actual,expected,message)
        if actual~=expected then
            error((message and (message..': ') or '')..'expected '..tostring(expected)
                ..', got '..tostring(actual),2)
        end
    end
    function self.assertTrue(value,message)
        if not value then error(message or 'expected a truthy value',2) end
    end
    function self.assertFalse(value,message)
        if value then error(message or 'expected a falsy value',2) end
    end
    function self.assertContains(text,needle,message)
        if type(text)~='string' or not text:find(needle,1,true) then
            error((message and (message..': ') or '')..'expected to find '..tostring(needle)
                ..' in '..tostring(text),2)
        end
    end
    function self.assertNotContains(text,needle,message)
        if type(text)=='string' and text:find(needle,1,true) then
            error((message and (message..': ') or '')..'did not expect '..tostring(needle)
                ..' in '..tostring(text),2)
        end
    end

    function self.path(relative) return self.root..'/'..relative end
    function self.read(path)
        local file=assert(io.open(path,'rb'));local raw=file:read('*a');file:close();return raw
    end
    function self.decode(path) return decodeSource(path) end
    function self.loadChunk(source,name,env) return loadChunk(source,name,env or _G) end

    function self.tempDir()
        for _=1,10 do
            local path=os.tmpname()
            os.remove(path)
            path=normalize(path)
            if makeDir(path) then
                local probe=io.open(path..'/.probe','wb')
                if probe then
                    probe:close();os.remove(path..'/.probe')
                    self.after(function() removeDir(path) end)
                    return path..'/'
                end
            end
        end
        error('could not create a temporary directory')
    end

    function self.setClock(epoch)
        if not self.clock then
            local clock={epoch=epoch}
            self.clock=clock
            local realTime,realDate=self.realTime,self.realDate
            os.time=function(t)
                if t==nil then return clock.epoch end
                return realTime(t)
            end
            os.date=function(format,t)
                if t==nil then t=clock.epoch end
                return realDate(format,t)
            end
            self.after(function() self.restoreClock() end)
        end
        self.clock.epoch=epoch
    end

    function self.advance(seconds)
        if not self.clock then error('clock has not been installed') end
        self.clock.epoch=self.clock.epoch+(tonumber(seconds) or 0)
    end

    function self.restoreClock()
        os.time=self.realTime
        os.date=self.realDate
        self.clock=nil
    end

    function self.localEpoch(year,month,day,hour,minute,second)
        return self.realTime{year=year,month=month,day=day,hour=hour or 12,min=minute or 0,sec=second or 0}
    end

    function self.run()
        local passed,failed=0,0
        for _,case in ipairs(self.tests) do
            self.cleanups={}
            local ok,err=pcall(case.fn)
            for i=#self.cleanups,1,-1 do
                local cleanupOk,cleanupErr=pcall(self.cleanups[i])
                if not cleanupOk and ok then ok=false;err='cleanup failed: '..tostring(cleanupErr) end
            end
            if ok then
                passed=passed+1
                print('PASS '..case.name)
            else
                failed=failed+1
                print('FAIL '..case.name..'\n  '..tostring(err):gsub('\n','\n  '))
            end
        end
        print(string.format('Lua tests: %d passed, %d failed, %d total',passed,failed,passed+failed))
        return failed==0,passed,failed
    end

    return self
end

return F
