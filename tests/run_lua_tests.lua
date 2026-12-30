-- Run from the repository root: lua5.1 tests/run_lua_tests.lua
-- The suite is offline and never reads real Rainmeter settings or credentials.
local root=os.getenv('QINGLI_ROOT') or '.'
local framework=dofile(root..'/tests/lua/framework.lua')
local fw=framework.new(root)

local files={
    'tests/lua/test_core.lua',
    'tests/lua/test_qweather.lua',
    'tests/lua/test_weather.lua'
}
for _,file in ipairs(files) do
    local register=assert(dofile(root..'/'..file))
    register(fw)
end

local ok,passed,failed=fw.run()
if not ok then
    io.stderr:write(string.format('%d Lua test(s) failed\n',failed))
    os.exit(1)
end
print(string.format('%d Lua test(s) passed\n',passed))
