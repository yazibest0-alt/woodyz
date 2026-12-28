
 
local LP_RUNNER_BUILD = "2026.12.26.14"
local __lpAt = 0

 
local GENV = (function() local ok, g = pcall(function() return getgenv() end) if ok and type(g) == "table" then return g end return {} end)()
 
 
local LPX = { st = setmetatable({}, { __mode = "k" }) }
LPX.svc = function(name)
    local s = game:GetService(name)
    if cloneref then local ok, c = pcall(cloneref, s) if ok and c then return c end end
    return s
end
local function __lpFatal(err)
    local firstLine = string.match(tostring(err), "^[^\r\n]*") or ""
    local text = "LuaProtect could not start: " .. string.sub(firstLine, 1, 220) .. (__lpAt > 0 and (" (checkpoint " .. __lpAt .. ")") or "") .. " - please re-execute the script."
    pcall(warn, "[LuaProtect] " .. text)
    pcall(function()
        local parent = nil
        if gethui then pcall(function() parent = gethui() end) end
        parent = parent or LPX.svc("CoreGui")
        local gui = Instance.new("ScreenGui")
        gui.Name = string.format("%x", math.random(0x10000000, 0x7fffffff)) .. string.format("%x", math.random(0x1000, 0xffff))
        gui.ResetOnSpawn = false
        gui.DisplayOrder = 30
        local box = Instance.new("TextLabel")
        box.AnchorPoint = Vector2.new(1, 1)
        box.Position = UDim2.new(1, -16, 1, -16)
        box.Size = UDim2.new(0, 340, 0, 0)
        box.AutomaticSize = Enum.AutomaticSize.Y
        box.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
        box.TextColor3 = Color3.fromRGB(255, 120, 120)
        box.TextWrapped = true
        box.TextXAlignment = Enum.TextXAlignment.Left
        box.TextSize = 14
        box.Font = Enum.Font.Code
        box.Text = text
        box.Parent = gui
        gui.Parent = parent
        task.delay(15, function() gui:Destroy() end)
    end)
end
local __lpOk, __lpErr = xpcall(function()
local LP_T0 = os.clock()
local LP_TIMING = false
pcall(function() LP_TIMING = getgenv and getgenv().LUAPROTECT_TIMING == true or false end)
local function safeGenv()
    if not getgenv then return nil end
    local ok, g = pcall(getgenv)
    if ok and type(g) == "table" then return g end
    return nil
end
local _FENV_USABLE = nil
local function safeFenv(level)
    if not getfenv then return nil, "sandboxed" end
    if _FENV_USABLE == false then return nil, "sandboxed" end
    local lvl = level or 1
    local ok, env = pcall(getfenv, lvl)
    if not ok then
        local msg = tostring(env):lower()
        if lvl > 1 and msg:find("invalid level", 1, true) then
            return nil, "range"
        end
        _FENV_USABLE = false
        return nil, "sandboxed"
    end
    _FENV_USABLE = true
    if type(env) == "table" then return env, "ok" end
    return nil, "ok"
end
local _lpGenv0 = safeGenv()
local LP_LS0 = loadstring or (_lpGenv0 and _lpGenv0.loadstring)
local LP_LOAD0 = load or (_lpGenv0 and _lpGenv0.load)
local LP_COMPILE = LP_LS0 or LP_LOAD0 or loadstring or load
 
 
 
 
 
 
local LP_COMPILER = { jobs = {}, alive = true, lastBeat = os.clock() }
 
 
local LP_TOP_IDENTITY
pcall(function() if getthreadidentity then LP_TOP_IDENTITY = getthreadidentity() end end)
local lpCompileOffSandbox
local function lpWrapEnv(fn, chunkName)
    if type(setfenv) ~= "function" or type(getfenv) ~= "function" then return end
    local okE, base = pcall(getfenv, fn)
    if not okE or type(base) ~= "table" then return end
    local function sub(src, name, ...)
        if type(src) == "string" and coroutine.running() ~= LP_COMPILER.thread then
            local job = lpCompileOffSandbox(src, type(name) == "string" and name ~= "" and name or chunkName)
            if job then
                if job.ok then return job.fn, job.err end
                return nil, tostring(job.fn)
            end
        end
        local orig = base.loadstring or base.load
        if orig then return orig(src, name, ...) end
        return nil, "loadstring() is not available"
    end
    local env = setmetatable({ loadstring = sub, load = sub }, {
        __index = base,
        __newindex = function(_, k, v) base[k] = v end,
    })
    pcall(setfenv, fn, env)
end
pcall(function()
    task.spawn(function()
        LP_COMPILER.thread = coroutine.running()
        while LP_COMPILER.alive do
            LP_COMPILER.lastBeat = os.clock()
            local job = table.remove(LP_COMPILER.jobs, 1)
            while job do
                job.picked = true
                if job.run then
                     
                     
                     
                    local runJob = job
                    task.spawn(function()
                        local okR, errR = xpcall(runJob.fn, runJob.handler, table.unpack(runJob.args, 1, runJob.args.n))
                        runJob.ok, runJob.err = okR, errR
                        runJob.done = true
                    end)
                else
                    local okC, fnC, errC = pcall(LP_COMPILE or loadstring, job.src, job.name)
                    if okC and type(fnC) == "function" then pcall(lpWrapEnv, fnC, job.name) end
                    job.ok, job.fn, job.err = okC, fnC, errC
                    job.done = true
                end
                job = table.remove(LP_COMPILER.jobs, 1)
            end
            if LP_COMPILER.needed == false then LP_COMPILER.alive = false break end
            if LP_COMPILER.stale and LP_COMPILER.stale() then LP_COMPILER.alive = false break end
            task.wait()
        end
    end)
end)
 
 
 
local function lpProbeSandboxed()
    local okP, sandboxed = pcall(function()
        if getthreadidentity and type(LP_TOP_IDENTITY) == "number" then
            local okI, idNow = pcall(getthreadidentity)
            if okI and type(idNow) == "number" and idNow < LP_TOP_IDENTITY then return true end
        end
        local f = (LP_COMPILE or loadstring)("local okL = pcall(loadstring, 'return 1') return okL, __LP_FK ~= nil", "=lpprobe")
        if type(f) ~= "function" then return false end
        local okRun, okL, hasFK = pcall(f)
        if not okRun then return false end  
        if not okL then return true end  
        local ge = safeGenv()
        local published = (ge and ge.__LP_FK ~= nil) or (GENV ~= nil and GENV.__LP_FK ~= nil)
        return published and not hasFK
    end)
    return okP and sandboxed == true
end
lpCompileOffSandbox = function(src, name)
    local c = LP_COMPILER
    if c.needed == nil then
        c.needed = lpProbeSandboxed()
        if not c.needed then c.alive = false end
    end
    if not c.needed then return nil end
    if not c.alive or os.clock() - c.lastBeat > 2 then return nil end
    local job = { src = src, name = name }
    c.jobs[#c.jobs + 1] = job
    local queuedAt = os.clock()
    while not job.done do
        if not job.picked and os.clock() - queuedAt > 3 then
            for i, j in ipairs(c.jobs) do if j == job then table.remove(c.jobs, i) break end end
            return nil
        end
        if os.clock() - queuedAt > 90 then return nil end
        task.wait()
    end
    return job
end
 
 
local function lpRunOffSandbox(fn, handler, ...)
    local c = LP_COMPILER
    if not c.needed or not c.alive or os.clock() - c.lastBeat > 2 then return nil end
    local job = { run = true, fn = fn, handler = handler, args = table.pack(...) }
    c.jobs[#c.jobs + 1] = job
    local queuedAt = os.clock()
    while not job.done do
        if not job.picked and os.clock() - queuedAt > 3 then
            for i, j in ipairs(c.jobs) do if j == job then table.remove(c.jobs, i) break end end
            return nil
        end
        task.wait()
    end
    return job
end
local function closureLooksHooked(fn)
    if type(fn) ~= "function" then return false end
    local okL, isL = pcall(function() return islclosure ~= nil and islclosure(fn) end)
    if okL and isL == true then return true, "islclosure" end
    local okC, isC = pcall(function()
        if iscclosure == nil then return nil end
        return iscclosure(fn)
    end)
    if okC and isC == false then return true, "iscclosure=false" end
    return false
end
local function detectTamper()
    local flagged, reason = false, nil
    pcall(function()
        local hooked, why = closureLooksHooked(LP_COMPILE)
        if hooked then flagged, reason = true, why end
    end)
    return flagged, reason
end
 
 
 
local LP_NCC_ENFORCE = false
local lpNccReported = false
 
 
 
 
 
 
 
local function compilerIsWrapped()
    local flagged, reason = false, nil
    pcall(function()
        if iscclosure == nil then return end
        local okC, isC = pcall(iscclosure, LP_COMPILE)
        if not okC or isC ~= true then return end
        local okN, n = pcall(function() return debug and debug.info and debug.info(LP_COMPILE, "u") end)
        if okN and type(n) == "number" and n > 0 then flagged, reason = true, "ncc:nups=" .. n return end
        local okU, up = pcall(function() return debug and debug.getupvalue and (debug.getupvalue(LP_COMPILE, 1)) end)
        if okU and up ~= nil then flagged, reason = true, "ncc:getupvalue" return end
        local okG, ups = pcall(function()
            local getter = (debug and debug.getupvalues) or getupvalues
            return getter and getter(LP_COMPILE) or nil
        end)
        if okG and type(ups) == "table" and next(ups) ~= nil then flagged, reason = true, "ncc:getupvalues" end
    end)
    return flagged, reason
end
local LP_MARKS, LP_TRACE, LP_PERF_SENT = {}, {}, false
local LP_NET = { tries = 0, netMs = 0, keyMs = 0, t0 = os.clock(), trail = {} }
 
 
 
function LP_NET.httpFns()
    local fns = {}
    pcall(function() fns["request"] = request end)
    pcall(function() fns["http_request"] = http_request end)
    pcall(function() fns["syn.request"] = syn and syn.request end)
    pcall(function() fns["syn.http_request"] = syn and syn.http_request end)
    pcall(function() fns["http.request"] = http and http.request end)
    pcall(function() fns["http.get"] = http and http.get end)
    pcall(function() fns["http.post"] = http and http.post end)
    pcall(function() fns["httpget"] = httpget end)
    pcall(function() fns["httpgetasync"] = httpgetasync end)
    pcall(function() fns["httppost"] = httppost end)
    pcall(function() fns["httppostasync"] = httppostasync end)
    pcall(function() fns["WebSocket.connect"] = WebSocket and WebSocket.connect end)
    pcall(function() fns["WebSocket.Connect"] = WebSocket and WebSocket.Connect end)
    pcall(function() fns["websocket.connect"] = websocket and websocket.connect end)
    pcall(function() fns["websocket.Connect"] = websocket and websocket.Connect end)
    return fns
end
 
 
 
 
 
 
function LP_NET.luaFrames(fn, ...)
    local tb
    local ran = xpcall(fn, function(e) tb = debug.traceback("", 2) return e end, ...)
    if ran or type(tb) ~= "string" then return nil end
    local n = 0
    for line in tb:gmatch("[^\n]+") do
        if not line:find("[C]", 1, true) and not line:find("Stack", 1, true) then n = n + 1 end
    end
    return n
end
function LP_NET.behaviourProbe(fn)
    if type(fn) ~= "function" or type(iscclosure) ~= "function" or not (debug and debug.traceback) then return nil end
    local okA, builtinIsC = pcall(iscclosure, math.floor)
    local okB, luaIsC = pcall(iscclosure, function() end)
    local okC, fnIsC = pcall(iscclosure, fn)
    if not (okA and builtinIsC == true and okB and luaIsC == false and okC) then return nil end
    if fnIsC ~= false then return nil end
    local control = LP_NET.luaFrames(math.floor, {})
    local got = LP_NET.luaFrames(fn, 123)
    if control and got and got > control then return "wrapper" end
    return nil
end
 
 
function LP_NET.behaviour(name, fn)
    local seen = LP_NET.behSeen or {}
    LP_NET.behSeen = seen
    local e = seen[name]
    if e and e.fn == fn then return e.res end
    e = { fn = fn }
    seen[name] = e
    if type(fn) == "function" and task and task.spawn then
        task.spawn(function()
            local ok, res = pcall(LP_NET.behaviourProbe, fn)
            if ok then e.res = res end
        end)
    end
    return nil
end
 
 
 
function LP_NET.compileHooked()
    local probe
    pcall(function() probe = isfunctionhooked end)
    if type(probe) ~= "function" or type(LP_COMPILE) ~= "function" then return nil end
    local okControl, control = pcall(probe, math.abs)
    if not okControl or control ~= false then return nil end
    local ok, hooked = pcall(probe, LP_COMPILE)
    if ok and hooked == true then return "ncc:hooked" end
    return nil
end
 
 
function LP_NET.actionFor(kind)
    local acts = LP_NET.spyActs
    if type(acts) == "table" and acts[kind] ~= nil then
        local a = acts[kind]
        return (a == "stop" or a == "kick") and a or nil
    end
    return LP_NET.spyAction
end
local lpToolKind, lpToolGlobals, lpToolGuis, lpToolCode
function LP_NET.httpSpy()
    if LP_NET.spyOff and LP_NET.spyOff.http then return false, nil end
    local okG, g = pcall(safeGenv)
    for _, env in ipairs({ okG and g or false, GENV or false, GENV or false }) do
        if type(env) == "table" then
            for _, name in ipairs({ "HttpSpy", "httpspy", "HTTPSpy", "HTTPSPY", "http_spy", "HttpSpyLoaded", "HttpSpy_Loaded" }) do
                local ok, v = pcall(rawget, env, name)
                if ok and v ~= nil then return true, "http:name:" .. name end
            end
        end
    end
     
    local okTG, strongG, whyG = pcall(lpToolGlobals, "http")
    if okTG and strongG then return true, whyG end
    local okUG, strongU, whyU = pcall(lpToolGuis, "http")
    if okUG and strongU then return true, whyU end
     
    local okCG, strongC, whyC = pcall(lpToolCode, "http")
    if okCG and strongC then return true, whyC end
    local probe
    pcall(function() probe = isfunctionhooked end)
     
    if type(probe) == "function" then
        local ok, control = pcall(probe, math.abs)
        if not ok or control ~= false then probe = nil end
    else
        probe = nil
    end
    local function hooked(fn)
        if not probe or type(fn) ~= "function" then return false end
        local ok, answer = pcall(probe, fn)
        return ok and answer == true
    end
    local base = LP_NET.httpBase or {}
    LP_NET.httpBase = base
    local known, swapped, behaviour = {}, nil, nil
    for _, fn in pairs(base) do known[fn] = true end
    for name, fn in pairs(LP_NET.httpFns()) do
        if type(fn) == "function" then
            if hooked(fn) then return true, "http:hooked:" .. name end
            if not behaviour and LP_NET.behaviour(name, fn) then behaviour = name end
            if base[name] == nil then
                base[name] = fn
            elseif base[name] ~= fn and not known[fn] then
                swapped = name
            end
        end
    end
    local okH, httpGet = pcall(function() return game.HttpGet end)
    if okH and hooked(httpGet) then return true, "http:hooked:HttpGet" end
    local okHP, httpPost = pcall(function() return game.HttpPost end)
    if okHP and hooked(httpPost) then return true, "http:hooked:HttpPost" end
    local okHA, httpGetAsync = pcall(function() return game.HttpGetAsync end)
    if okHA and hooked(httpGetAsync) then return true, "http:hooked:HttpGetAsync" end
    local okHB, httpPostAsync = pcall(function() return game.HttpPostAsync end)
    if okHB and hooked(httpPostAsync) then return true, "http:hooked:HttpPostAsync" end
    local okS, httpService = pcall(function() return game:GetService("HttpService") end)
    if okS and httpService ~= nil then
        for _, field in ipairs({ "RequestAsync", "GetAsync", "PostAsync" }) do
            local okF, fn = pcall(function() return httpService[field] end)
            if okF and hooked(fn) then return true, "http:hooked:HttpService." .. field end
        end
    end
    if behaviour then return false, "http:behaviour:" .. behaviour end
    if swapped then return false, "http:replaced:" .. swapped end
    return false, nil
end
 
 
function LP_NET.spyCounts(reason)
    if not reason then return false end
    if reason:sub(1, 10) == "http:name:" or reason:sub(1, 9) == "http:gui:" or reason:sub(1, 10) == "http:code:" then return true end
    if LP_NET.spyLevel == "loose" then return false end
    return reason:sub(1, 12) == "http:hooked:" or LP_NET.spyLevel == "strict"
end
 
 
 
 
 
 
local LP_TOOL_PATTERNS = {
    { "dex", "^dexv?%d*$" },
    { "dex", "^dexexplorerv?%d*$" },
    { "dex", "^dexexplorerplus$" },
    { "dex", "^dexgui$" },
    { "dex", "^darkdexv?%d*$" },
    { "dex", "^newdexv?%d*$" },
    { "dex", "^dexultimate$" },
    { "dex", "^dexplorerv?%d*$" },
    { "dex", "^dexplus$" },
    { "dex", "^dexplusplusv?%d*$" },
    { "dex", "^betterdexv?%d*$" },
    { "dex", "^dexrebootedv?%d*$" },
    { "dex", "^dexrebornv?%d*$" },
    { "dex", "^dexrewrittenv?%d*$" },
    { "dex", "^dexlegacyv?%d*$" },
    { "dex", "^dexenhancedv?%d*$" },
    { "dex", "^dexupdatedv?%d*$" },
    { "dex", "^dexnewv?%d*$" },
    { "dex", "^dexmobilev?%d*$" },
    { "dex", "^dexandroidv?%d*$" },
    { "dex", "^dexlitev?%d*$" },
    { "dex", "^dexexternalv?%d*$" },
    { "rspy", "^remotespyv?%d*$" },
    { "rspy", "^remotespyui$" },
    { "rspy", "^remotespygui$" },
    { "rspy", "^remotespyreborn$" },
    { "rspy", "^remotespynew$" },
    { "rspy", "^remotespyplus$" },
    { "rspy", "^simplespyv?%d*$" },
    { "rspy", "^simplespygui$" },
    { "rspy", "^simplespyui$" },
    { "rspy", "^simplespyexecuted$" },
    { "rspy", "^simplespyshutdown$" },
    { "rspy", "^simplespyconfig$" },
    { "rspy", "^hydroxide%w*$" },
    { "rspy", "^owlspyv?%d*$" },
    { "rspy", "^cobaltv?%d*$" },
    { "rspy", "^cobaltinitialized$" },
    { "rspy", "^cobaltspy$" },
    { "rspy", "^cobaltgui$" },
    { "rspy", "^cobaltui$" },
    { "rspy", "^cobaltloader$" },
    { "rspy", "^cobaltplugins?$" },
    { "rspy", "^ketamine%w*$" },
    { "rspy", "^cspy%w*$" },
    { "rspy", "^cherryspy%w*$" },
    { "rspy", "^utopiaspyv?%d*$" },
    { "rspy", "^spyreborn$" },
    { "rspy", "^rspyv?%d*$" },
    { "rspy", "^visualspyv?%d*$" },
    { "rspy", "^vsremotespyv?%d*$" },
    { "rspy", "^arcspyv?%d*$" },
    { "rspy", "^novaspyv?%d*$" },
    { "rspy", "^nebulaspyv?%d*$" },
    { "rspy", "^hyperspyv?%d*$" },
    { "rspy", "^atomspyv?%d*$" },
    { "rspy", "^eventspyv?%d*$" },
    { "rspy", "^signalspyv?%d*$" },
    { "rspy", "^firespyv?%d*$" },
    { "rspy", "^remoteloggerv?%d*$" },
    { "rspy", "^remotewatcherv?%d*$" },
    { "http", "^httpspy%w*$" },
    { "http", "^http%w*spy%w*$" },
    { "http", "^spyhttp%w*$" },
    { "http", "^requestspyv?%d*$" },
    { "http", "^request%w*logger%w*$" },
    { "http", "^network%w*spy%w*$" },
    { "http", "^netspyv?%d*$" },
    { "http", "^webspyv?%d*$" },
    { "http", "^websocketspyv?%d*$" },
    { "http", "^wsspyv?%d*$" },
}
 
 
lpToolKind = function(text, allowShort)
    if type(text) ~= "string" or #text == 0 or #text > 40 then return nil end
    local norm = text:lower():gsub("[^a-z0-9]", "")
    if #norm == 0 or #norm > 24 then return nil end
    if not allowShort and (norm == "dex" or norm == "rspy") then return nil end
    for _, p in ipairs(LP_TOOL_PATTERNS) do
        if norm:match(p[2]) then return p[1], norm end
    end
    return nil
end
local function lpInstName(inst) return inst.Name end
local function lpInstKids(inst) return inst:GetChildren() end
 
 
lpToolGlobals = function(want)
    local now = os.clock()
    local cache = LP_NET.globalsCache
    if not (type(cache) == "table" and now - cache.at < 2) then
        cache = { at = now, hits = {} }
        local envs = {}
        pcall(function() envs[#envs + 1] = safeGenv() end)
        envs[#envs + 1] = GENV
        pcall(function() envs[#envs + 1] = _G end)
        pcall(function() envs[#envs + 1] = shared end)
        local hits = cache.hits
        for _, env in ipairs(envs) do
            if type(env) == "table" then
                local seen = 0
                for k in pairs(env) do
                    seen = seen + 1
                    if seen > 5000 then break end
                    local kind, name = lpToolKind(k, false)
                    if kind and not hits[kind] then hits[kind] = kind .. ":name:" .. name end
                end
            end
        end
        LP_NET.globalsCache = cache
    end
    if want then
        if cache.hits[want] then return true, cache.hits[want] end
        return false, nil
    end
    for _, kind in ipairs({ "dex", "rspy", "http" }) do
        if cache.hits[kind] then return true, cache.hits[kind] end
    end
    return false, nil
end
lpToolGuis = function(want)
    local now = os.clock()
    local scan = LP_NET.guiScan
    local ttl = LP_NET.guiTtl or 2
    if scan and scan.done and now - scan.at >= ttl then scan = nil end
    if not scan then
        local roots = {}
        local function addRoot(r, allowShort, skipRobloxGui) if r ~= nil and #roots < 8 then roots[#roots + 1] = { r, allowShort, skipRobloxGui } end end
        pcall(function() if type(gethui) == "function" then addRoot(gethui(), true) end end)
        pcall(function() if type(get_hidden_gui) == "function" then addRoot(get_hidden_gui(), true) end end)
        pcall(function() addRoot(LPX.svc("CoreGui"), true, true) end)
        pcall(function()
            local plr = LPX.svc("Players").LocalPlayer
            if plr and plr.PlayerGui then addRoot(plr.PlayerGui, false) end
        end)
        local queue = {}
        for _, r in ipairs(roots) do queue[#queue + 1] = { r[1], 0, r[2], nil, r[3] } end
        scan = { at = now, done = false, hits = {}, seenText = {}, queue = queue, head = 1, visited = 0, seenInst = {}, ignore = LP_NET.ignoreGui }
        LP_NET.guiScan = scan
    end
    if not scan.done then
        local hits, seenText = scan.hits, scan.seenText
        local function mark(kind, name)
            if not hits[kind] then hits[kind] = kind .. ":gui:" .. name end
            return hits.dex and hits.rspy and hits.http
        end
         
         
        local budget = LP_NET.guiSlice
        local deadline = budget and (os.clock() + budget) or nil
        local queue, head, visited, seenInst = scan.queue, scan.head, scan.visited, scan.seenInst
        local ignore, all = scan.ignore, scan.all
        while head <= #queue and visited < 2500 and not all do
            if deadline and os.clock() >= deadline then break end
            local item = queue[head]
            head = head + 1
            local inst, depth, allowShort = item[1], item[2], item[3]
             
            if not seenInst[inst] then
                seenInst[inst] = true
                visited = visited + 1
                local guiName, cls = inst.Name, inst.ClassName
                 
                local skipTree = item[4] == true and guiName == "RobloxGui"
                 
                if not skipTree and not (ignore ~= nil and inst == ignore) then
                     
                    local isScript = cls == "CoreScript" or cls == "ModuleScript" or cls == "Script" or cls == "LocalScript"
                    if not isScript then
                        local kind, name = lpToolKind(guiName, allowShort)
                        if kind then all = mark(kind, name) end
                    end
                     
                    if not all and allowShort and not isScript and depth <= 4 then
                        if cls == "TextLabel" or cls == "TextButton" or cls == "TextBox" then
                            local text = inst.Text
                            if type(text) == "string" then
                                local norm = text:lower():gsub("[^a-z0-9]", "")
                                if #norm > 0 and #norm <= 40 then
                                    seenText[norm] = true
                                    local tkind, tname = lpToolKind(text, true)
                                    if tkind then all = mark(tkind, tname) end
                                end
                            end
                        end
                    end
                     
                    local canHold = cls == nil or cls == "ScreenGui" or cls == "Frame" or cls == "ScrollingFrame" or cls == "CanvasGroup" or cls == "Folder" or cls == "ViewportFrame" or cls == "BillboardGui" or cls == "SurfaceGui" or cls == "PlayerGui" or cls == "CoreGui" or cls == "StarterGui"
                    if not all and depth < 4 and not isScript and canHold then
                        local okK, kids = pcall(lpInstKids, inst)
                        if okK and type(kids) == "table" then
                            for _, kid in ipairs(kids) do
                                if #queue < 4000 then queue[#queue + 1] = { kid, depth + 1, allowShort, (depth == 0 and item[5]) or nil } end
                            end
                        end
                    end
                end
            end
        end
        scan.head, scan.visited, scan.all = head, visited, all
        if head > #queue or visited >= 2500 or all then
             
             
            if not hits.rspy then
                if seenText["outgoing"] and seenText["incoming"] then hits.rspy = "rspy:gui:outgoing_incoming"
                elseif seenText["copycalling"] or seenText["copycallingscript"] or (seenText["blockevent"] and seenText["replayevent"]) then
                    hits.rspy = "rspy:gui:spy_controls"
                end
            end
             
            if not hits.dex then
                if seenText["explorer"] and seenText["properties"] and (seenText["search"] or seenText["classname"] or seenText["archivable"] or seenText["attributes"] or seenText["getdescendants"]) then
                    hits.dex = "dex:gui:explorer_window"
                end
            end
             
            if not (hits.dex and hits.rspy and hits.http) then
                local okL, nilList = pcall(function() return type(getnilinstances) == "function" and getnilinstances() or nil end)
                if okL and type(nilList) == "table" then
                    local limit = #nilList
                    if limit > 2000 then limit = 2000 end
                    for i = 1, limit do
                        if hits.dex and hits.rspy and hits.http then break end
                        local inst = nilList[i]
                        if not (ignore ~= nil and inst == ignore) then
                            local ok, instName = pcall(lpInstName, inst)
                            if ok then
                                local kind, name = lpToolKind(instName, false)
                                if kind then mark(kind, name) end
                                 
                                if not (hits.dex and hits.rspy and hits.http) then
                                    local okC, kids = pcall(lpInstKids, inst)
                                    if okC and type(kids) == "table" then
                                        for c = 1, math.min(#kids, 40) do
                                            local okK, kidName = pcall(lpInstName, kids[c])
                                            if okK then
                                                local k2, n2 = lpToolKind(kidName, false)
                                                if k2 then mark(k2, n2) end
                                            end
                                        end
                                    end
                                end
                            end
                        end
                    end
                end
            end
            scan.done = true
            scan.at = os.clock()
            scan.queue = nil
            scan.seenInst = nil
            scan.seenText = nil
        end
    end
    local hits = scan.hits
    if want then
        if hits[want] then return true, hits[want] end
        return false, nil
    end
    for _, kind in ipairs({ "dex", "rspy", "http" }) do
        if hits[kind] then return true, hits[kind] end
    end
    return false, nil
end
 
local function lpFnSource(fn)
    local ok, s = pcall(function() return debug.info(fn, "s") end)
    if ok and type(s) == "string" and s ~= "" then return s end
    return nil
end
 
 
 
local function lpCodeKinds(consts)
    local tokens, hits, plus = {}, nil, false
    for i = 1, #consts do
        if i > 200 then break end
        local c = consts[i]
        if type(c) == "string" and #c > 0 and #c <= 80 then
            local low = c:lower()
            if low:find("dex++", 1, true) then plus = true end
             
            if not low:find("^", 1, true) and not low:find("$", 1, true) then
                local norm = low:gsub("[^a-z0-9]", "")
                if #norm > 0 and #norm <= 30 then
                    tokens[norm] = true
                    if #norm >= 4 and #norm <= 24 then
                        local kind, name = lpToolKind(c, false)
                        if kind then
                            hits = hits or {}
                            if not hits[kind] then hits[kind] = kind .. ":code:" .. name end
                        end
                    end
                end
            end
        end
    end
    if plus then
        hits = hits or {}
        hits.dex = "dex:code:dexplusplus"
    end
    local function any(...)
        local list = { ... }
        for i = 1, #list do if tokens[list[i]] then return true end end
        return false
    end
    if not (hits and hits.rspy) then
        if tokens["outgoing"] and tokens["incoming"] then
            if any("fireserver", "invokeserver", "remoteevent", "remotefunction", "unreliableremoteevent", "remote", "spy", "remotespy") then
                hits = hits or {}
                hits.rspy = "rspy:code:outgoing_incoming"
            end
        end
    end
    if not (hits and hits.rspy) then
        if tokens["copycallingscript"] or tokens["copycalling"] or (tokens["blockevent"] and tokens["replayevent"]) then
            hits = hits or {}
            hits.rspy = "rspy:code:spy_controls"
        end
    end
    if not (hits and hits.dex) then
        if tokens["explorer"] and tokens["properties"] and any("search", "classname", "archivable", "attributes", "getdescendants") then
            hits = hits or {}
            hits.dex = "dex:code:explorer_window"
        end
    end
    return hits
end
 
 
 
 
lpToolCode = function(want)
    if type(getgc) ~= "function" or type(getconstants) ~= "function" or type(iscclosure) ~= "function" then return false, nil end
    if type(isexecutorclosure) ~= "function" or type(debug) ~= "table" or type(debug.info) ~= "function" then return false, nil end
    local now = os.clock()
    local scan = LP_NET.gcScan
    local ttl = LP_NET.gcTtl or 3
    if scan and scan.done and now - scan.at >= ttl then scan = nil end
    if not scan then
        local selfSrc = LP_NET.gcSelfSrc
        if selfSrc == nil then
            selfSrc = lpFnSource(lpToolCode) or false
            LP_NET.gcSelfSrc = selfSrc
        end
        scan = { done = true, at = now, hits = {}, selfSrc = selfSrc }
        LP_NET.gcScan = scan
        if selfSrc then
            local okG, gc = pcall(getgc)
            if okG and type(gc) == "table" then
                scan = { done = false, at = now, hits = {}, selfSrc = selfSrc, list = gc, i = 1, n = #gc, scanned = 0, missing = 3 }
                LP_NET.gcScan = scan
            end
        end
    end
    if not scan.done then
         
         
        local budget = LP_NET.gcSlice
        local deadline = budget and (os.clock() + budget) or nil
        local gc, i, n = scan.list, scan.i, scan.n
        while i <= n do
            if scan.scanned >= 12000 or scan.missing == 0 then break end
            if deadline and os.clock() >= deadline then break end
            local fn = gc[i]
            i = i + 1
            if type(fn) == "function" then
                local okC, isC = pcall(iscclosure, fn)
                if okC and isC == false then
                    local okE, ex = pcall(isexecutorclosure, fn)
                    if okE and ex == true then
                        local src = lpFnSource(fn)
                        if src and src ~= scan.selfSrc then
                            scan.scanned = scan.scanned + 1
                            local okK, consts = pcall(getconstants, fn)
                            if okK and type(consts) == "table" and #consts > 0 then
                                local h = lpCodeKinds(consts)
                                if h then
                                    for k, v in pairs(h) do
                                        if not scan.hits[k] then scan.hits[k] = v scan.missing = scan.missing - 1 end
                                    end
                                end
                            end
                        end
                    end
                end
            end
        end
        scan.i = i
        if i > n or scan.scanned >= 12000 or scan.missing == 0 then
            scan.done = true
            scan.at = os.clock()
            scan.list = nil
        end
    end
    local hits = scan.hits
    if want then
        if hits[want] then return true, hits[want] end
        return false, nil
    end
    for _, kind in ipairs({ "dex", "rspy", "http" }) do
        if hits[kind] then return true, hits[kind] end
    end
    return false, nil
end
 
 
local function lpUpvalues(fn)
    local n
    pcall(function()
        if type(debug) == "table" and type(debug.info) == "function" then
            local c = debug.info(fn, "u")
            if type(c) == "number" and c > 0 then n = c end
        end
    end)
    if not n then
        pcall(function()
            if type(debug) == "table" and type(debug.getupvalue) == "function" and debug.getupvalue(fn, 1) ~= nil then n = 1 end
        end)
    end
    if not n then
        pcall(function()
            local getter = (type(debug) == "table" and debug.getupvalues) or getupvalues
            if type(getter) == "function" then
                local ups = getter(fn)
                if type(ups) == "table" then for _ in pairs(ups) do n = 1 break end end
            end
        end)
    end
    return n
end
 
 
local function lpMetaSig(fn)
    local function trusted(check, yesCtrl, noCtrl)
        if type(check) ~= "function" then return false end
        local okA, a = pcall(check, math.abs)
        local okB, b = pcall(check, function() end)
        return okA and a == yesCtrl and okB and b == noCtrl
    end
     
    if trusted(isfunctionhooked, false, false) then
        local ok, v = pcall(isfunctionhooked, fn)
        if ok and v == true then return "_hooked", true end
    end
    if trusted(isnewcclosure, false, false) then
        local ok, v = pcall(isnewcclosure, fn)
        if ok and v == true then return "_ncc", false end
    end
    if trusted(checkclosure, false, true) then
        local ok, v = pcall(checkclosure, fn)
        if ok and v == true then return "_ncc", false end
    end
    if trusted(iscclosure, true, false) then
        local ok, v = pcall(iscclosure, fn)
        if ok and v == false then return "_lua", false end
    end
    if trusted(islclosure, false, true) then
        local ok, v = pcall(islclosure, fn)
        if ok and v == true then return "_lua", false end
    end
    if type(iscclosure) == "function" then
        local ok, isC = pcall(iscclosure, fn)
        if ok and isC == true and not lpUpvalues(math.abs) and lpUpvalues(fn) then return "_ncc", false end
    end
    return nil, false
end
 
 
 
local function lpMetaHook()
    if type(getrawmetatable) ~= "function" then return false, nil end
    local okM, mt = pcall(getrawmetatable, game)
    if not okM or type(mt) ~= "table" then return false, nil end
    local base = LP_NET.metaBase
    local first = base == nil
    if first then base = {} end
    local changed, weakHint, strongHint
    for _, key in ipairs({ "__namecall", "__index", "__newindex" }) do
        local keyName = key:sub(3)
        local okF, fn = pcall(rawget, mt, key)
        local isFn = okF and type(fn) == "function"
        local stored = base[key]
        if first then
            base[key] = isFn and fn or false
        elseif isFn ~= (type(stored) == "function") or (isFn and stored ~= fn) then
            if not changed then changed = "rspy:meta:" .. keyName .. "_changed" end
        end
        if isFn then
            local sig, live = lpMetaSig(fn)
            if sig then
                 
                 
                if sig == "_hooked" and live then
                    if not strongHint then strongHint = "rspy:meta:" .. keyName .. "_hooked" end
                else
                    local weakSig = sig == "_hooked" and "_ncc" or sig
                    if not weakHint then weakHint = "rspy:meta:" .. keyName .. weakSig end
                     
                     
                    if keyName ~= "namecall" and not strongHint then
                        strongHint = "rspy:meta:" .. keyName .. "_hooked"
                    end
                end
            end
        end
    end
    LP_NET.metaBase = base
    if changed then return true, changed end
     
     
    if strongHint then return true, strongHint end
    if weakHint then return false, weakHint end
    return false, nil
end
function LP_NET.toolSpy()
    local off = LP_NET.spyOff or {}
    local function scan(want)
        local ok, strong, reason = pcall(lpToolGlobals, want)
        if ok and strong then return true, reason end
        ok, strong, reason = pcall(lpToolGuis, want)
        if ok and strong then return true, reason end
        ok, strong, reason = pcall(lpToolCode, want)
        if ok and strong then return true, reason end
        return false, nil
    end
    if not off.dex then
        local strong, reason = scan("dex")
        if strong then return true, reason end
    end
    if not off.remote then
        local strong, reason = scan("rspy")
        if strong then return true, reason end
        local okM, strongM, reasonM = pcall(lpMetaHook)
        if okM and reasonM then
            if strongM then return true, reasonM end
            return false, reasonM
        end
    end
    return false, nil
end
 
 
 
function LP_NET.toolCounts(reason)
    if not reason then return false end
    if reason:sub(1, 4) ~= "dex:" and reason:sub(1, 5) ~= "rspy:" then return false end
    if reason:find(":meta:", 1, true) then
        if reason:sub(-8) == "_changed" or reason:sub(-7) == "_hooked" then return LP_NET.spyLevel ~= "loose" end
        return LP_NET.spyLevel == "strict"
    end
    return true
end
 
 
function LP_NET.note(what)
    local t = LP_NET.trail
    t[#t + 1] = "+" .. tostring(math.floor(os.clock() - LP_NET.t0)) .. "s " .. tostring(what):gsub("%s+", " "):sub(1, 160)
    if #t > 8 then table.remove(t, 1) end
end
local LP_DEC = { ms = 0 }
LP_DEC.gc = function()
    pcall(task.spawn, function()
        for _ = 1, 40 do
            local ok, done = pcall(collectgarbage, "step", 64)
            if not ok or done then break end
            task.wait()
        end
    end)
end
local function lpMark(label)
    local ms = (os.clock() - LP_T0) * 1000
    if LP_MARKS[label] == nil then LP_MARKS[label] = ms end
    if #LP_TRACE < 24 then LP_TRACE[#LP_TRACE + 1] = { label, ms } end
    if LP_TIMING then
        local kb = 0
        pcall(function() kb = collectgarbage("count") end)
        local line = string.format("[LuaProtect] %-20s %8.1f ms  heap %7.1f MB", label, ms, kb / 1024)
        print(line)
        pcall(function()
            if not appendfile then return end
            if isfile and not isfile("luaprotect-timing.txt") and writefile then writefile("luaprotect-timing.txt", "") end
             
            if label == "setup 1" and readfile and writefile then
                local okRead, body = pcall(readfile, "luaprotect-timing.txt")
                if okRead and type(body) == "string" and #body > 131072 then writefile("luaprotect-timing.txt", "") end
            end
            appendfile("luaprotect-timing.txt", line .. "\n")
        end)
    end
end

local LP_FRAMES = { base = {}, n = 0, last = os.clock(), win = nil, conn = nil }
pcall(function()
    LP_FRAMES.conn = LPX.svc("RunService").Heartbeat:Connect(function()
        local now = os.clock()
        local dt = (now - LP_FRAMES.last) * 1000
        LP_FRAMES.last = now
        local win = LP_FRAMES.win
        if win then return win(dt, now) end
        local b = math.min(100, math.floor(dt / 2))
        LP_FRAMES.base[b] = (LP_FRAMES.base[b] or 0) + 1
        LP_FRAMES.n = LP_FRAMES.n + 1
    end)
    task.delay(180, function()
        if not LP_FRAMES.win and LP_FRAMES.conn then LP_FRAMES.conn:Disconnect() end
    end)
end)

lpMark("setup 1")
local HttpService  = LPX.svc("HttpService")
local jsonEncodeMethod = HttpService.JSONEncode
local function encodeJSON(data)
    if type(jsonEncodeMethod) == "function" then
        return jsonEncodeMethod(HttpService, data)
    end
    return HttpService:JSONEncode(data)
end
local TweenService = LPX.svc("TweenService")
local CoreGui      = LPX.svc("CoreGui")
local Players      = LPX.svc("Players")
local LocalPlayer = Players.LocalPlayer
if not LocalPlayer then
    local deadline = os.clock() + 30
    while not Players.LocalPlayer and os.clock() < deadline do
        task.wait(0.1)
    end
    LocalPlayer = Players.LocalPlayer
    if not LocalPlayer then
        error("Player did not become available within 30 seconds. Wait for the game to load and try again.", 0)
    end
end
local username = LocalPlayer.Name
local userId   = LocalPlayer.UserId
local placeId  = game.PlaceId
local jobId    = game.JobId
local gameId   = game.GameId
local _CFG = {}
pcall(function()
    _CFG = (typeof(_LP_CONFIG) == "table" and _LP_CONFIG)
        or (typeof(_LP_RUNNER_CONFIG) == "table" and _LP_RUNNER_CONFIG)
        or (typeof(getgenv) == "function" and getgenv()._LP_RUNNER_CONFIG)
        or (typeof(shared) == "table" and shared._LP_RUNNER_CONFIG)
        or (typeof(_G) == "table" and _G._LP_RUNNER_CONFIG)
        or (typeof(getrenv) == "function" and getrenv()._LP_RUNNER_CONFIG)
        or {}
end)
pcall(function() if typeof(getgenv) == "function" then getgenv()._LP_RUNNER_CONFIG = nil end end)
pcall(function() if typeof(shared) == "table" then shared._LP_RUNNER_CONFIG = nil end end)
pcall(function() if typeof(_G) == "table" then _G._LP_RUNNER_CONFIG = nil end end)

local function cfgv(name, ph)
    local marker = "{{" .. name .. "}}"
    local v = _CFG[name]
    if v ~= nil and v ~= "" and v ~= marker then return tostring(v) end
    if ph ~= nil and ph ~= "" and ph ~= marker then return ph end
    return nil
end
local HOST_URL = cfgv("HOST_URL", "{{HOST_URL}}") or "https://cdn.luaprotect.dev"
local WS_URL = cfgv("WS_URL", "{{WS_URL}}") or "wss://cdn.luaprotect.dev/ws"
local WS_HOSTS, wsHostIndex, WS_SCHEME = {}, 1, "wss"
do
    local scheme, primary = WS_URL:match("^(wss?)://([^/:]+)")
    if scheme and primary and primary:match("%.luaprotect%.dev$") and not primary:find("staging", 1, true) then
        WS_SCHEME = scheme
        WS_HOSTS[1] = primary
         
        for _, h in ipairs({ "cdn.luaprotect.dev" }) do
            if h ~= primary then WS_HOSTS[#WS_HOSTS + 1] = h end
        end
    end
end
local function rotateWsHost()
    if #WS_HOSTS < 2 then return end
    wsHostIndex = wsHostIndex % #WS_HOSTS + 1
    WS_URL = WS_SCHEME .. "://" .. WS_HOSTS[wsHostIndex] .. "/ws"
end
 
 
 
 
 
local function rotateApiHost()
    if #WS_HOSTS < 2 then return end
    if not HOST_URL:match("^https://[%w%.%-]+%.luaprotect%.dev$") or HOST_URL:find("staging", 1, true) then return end
    rotateWsHost()
    HOST_URL = "https://" .. WS_HOSTS[wsHostIndex]
end
local SCRIPT_ID = cfgv("SCRIPT_ID", "{{SCRIPT_ID}}") or ""
local SCRIPT_NAME = cfgv("SCRIPT_NAME", "{{SCRIPT_NAME}}") or ""
local IS_TELEPORT_RECONNECT = ((_CFG.CONTINUOUS_RECONNECT ~= nil and _CFG.CONTINUOUS_RECONNECT ~= "") and _CFG.CONTINUOUS_RECONNECT or "{{CONTINUOUS_RECONNECT}}") == "1"
local HANDOFF_RUNNER_ID = cfgv("HANDOFF_RUNNER_ID", "{{HANDOFF_RUNNER_ID}}") or ""
local HANDOFF_KEY = cfgv("HANDOFF_KEY", "{{HANDOFF_KEY}}") or ""
local HANDOFF_RUN_ID = cfgv("HANDOFF_RUN_ID", "{{HANDOFF_RUN_ID}}") or ""
local HANDOFF_SESSION_ID = cfgv("HANDOFF_SESSION_ID", "{{HANDOFF_SESSION_ID}}") or ""
local SECRET_KEY = cfgv("RUNNER_KEY", "{{RUNNER_KEY}}") or ""
local RUNNER_ID = cfgv("RUNNER_ID", "{{RUNNER_ID}}") or ""
local KEY_FLOW_URL = cfgv("KEY_FLOW_URL", "{{KEY_FLOW_URL}}") or ""
local DISCORD_INVITE = cfgv("DISCORD_INVITE", "{{DISCORD_INVITE}}") or ""
local BAD_KEY_INVITE = cfgv("BAD_KEY_INVITE", "{{BAD_KEY_INVITE}}") ~= "0"
local label       = (SCRIPT_NAME ~= "" and SCRIPT_NAME ~= "{{SCRIPT_NAME}}") and SCRIPT_NAME or "Luaprotect"
local function getGuiParent()
    local parentGui = nil
    if gethui then
        pcall(function()
            local hui = gethui()
            if hui and hui.FindFirstChild then parentGui = hui end
        end)
    end
    if not parentGui then
        pcall(function()
            if CoreGui and CoreGui.FindFirstChild then parentGui = CoreGui end
        end)
    end
    if not parentGui then
        pcall(function()
            if LocalPlayer and LocalPlayer.FindFirstChild then
                parentGui = LocalPlayer:FindFirstChild("PlayerGui") or LocalPlayer:WaitForChild("PlayerGui", 5)
            end
        end)
    end
    return parentGui or CoreGui
end

 
 
local LPN
do
    local map
    pcall(function()
        if getgenv then
            local g = getgenv()
            g.__lpn = g.__lpn or {}
            map = g.__lpn
        end
    end)
    map = map or {}
    local chars = "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789"
    LPN = function(name)
        local n = map[name]
        if not n then
            local t = {}
            for i = 1, math.random(9, 14) do
                local k = math.random(1, #chars)
                t[i] = string.sub(chars, k, k)
            end
            n = table.concat(t)
            map[name] = n
        end
        return n
    end
end

local function cleanupExistingGui(name)
    name = LPN(name)
    pcall(function()
        local parents = {}
        if CoreGui then table.insert(parents, CoreGui) end
        if LocalPlayer then
            local pg = LocalPlayer:FindFirstChild("PlayerGui")
            if pg then table.insert(parents, pg) end
        end
        if gethui then
            pcall(function()
                local hui = gethui()
                if hui and hui ~= CoreGui then table.insert(parents, hui) end
            end)
        end
        for _, p in ipairs(parents) do
            local found = p:FindFirstChild(name)
            while found do
                found:Destroy()
                found = p:FindFirstChild(name)
            end
        end
    end)
end

cleanupExistingGui("LuaProtectKeyUI")
cleanupExistingGui("LuaProtectDiscordLink")
cleanupExistingGui("LuaProtectAnnouncementGui")
cleanupExistingGui("LuaProtectConsoleNotifications")
cleanupExistingGui("LuaProtectOwnerChat")
cleanupExistingGui("LuaProtectChatLauncher")

 
 
local function applySafeInsets(gui)
    if not gui then return end
    pcall(function()
        if Enum.ScreenInsets and Enum.ScreenInsets.DeviceSafeInsets then
            gui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
             
             
            gui.IgnoreGuiInset = false
        else
            gui.IgnoreGuiInset = true  
        end
    end)
end

 
 
 
 
 
local function liftAboveKeyboard(card, field, restPosition)
    if not card or not field then return end
    local uis
    pcall(function() uis = LPX.svc("UserInputService") end)
    if not uis or not uis.TouchEnabled then return end

     
     
    local function liftedPosition()
        local viewportY = 0
        pcall(function()
            local camera = workspace.CurrentCamera
            if camera then viewportY = camera.ViewportSize.Y end
        end)
        if viewportY <= 0 then
            return UDim2.new(restPosition.X.Scale, restPosition.X.Offset, 0.32, 0)
        end
        local safeTop = 0
        pcall(function() safeTop = LPX.svc("GuiService"):GetGuiInset().Y end)
        local cardHeight, anchorY = 0, 0
        pcall(function()
            cardHeight = card.AbsoluteSize.Y
            anchorY = card.AnchorPoint.Y
        end)
        local y = 0.32 * viewportY
        local lowest = safeTop + 8 + anchorY * cardHeight
        if y < lowest then y = lowest end
        y = math.min(y, viewportY - 8)
        return UDim2.new(restPosition.X.Scale, restPosition.X.Offset, 0, math.floor(y))
    end

    local function move(to)
        pcall(function()
            TweenService:Create(card, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = to }):Play()
        end)
    end
    field.Focused:Connect(function() move(liftedPosition()) end)
    field.FocusLost:Connect(function() move(restPosition) end)
end
local UIK  
local announcementSerial = 0
local BQ = {}  
local BP = {}  
local CHAT = { seen = {}, open = false }
local Feedback
 
 
 
local LPS = { pending = {}, subs = {}, seq = 0 }
do
    local Storage = {}
    local function decodeValue(r)
        if type(r) ~= "table" or r.value == nil then return nil end
        if r.encoding == "utf8" and type(r.contentType) == "string" and r.contentType:find("json", 1, true) then
            local ok, v = pcall(HttpService.JSONDecode, HttpService, r.value)
            if ok then return v end
        end
        return r.value
    end
    local function request(msg, timeout)
        if not LPS.send then return nil, "not connected", "NOT_CONNECTED" end
        LPS.seq = LPS.seq + 1
        local id = tostring(LPS.seq)
        msg.type = msg.type or "storage"
        msg.id = id
        local slot = { done = false }
        LPS.pending[id] = slot
        if not pcall(LPS.send, msg) then
            LPS.pending[id] = nil
            return nil, "send failed", "SEND_FAILED"
        end
        local deadline = os.clock() + (timeout or 15)
        while not slot.done and os.clock() < deadline do task.wait(0.03) end
        LPS.pending[id] = nil
        if not slot.done then return nil, "timeout", "TIMEOUT" end
        local r = slot.result
        if type(r) ~= "table" or r.ok ~= true then
            return nil, tostring(type(r) == "table" and (r.message or r.error) or "storage error"), type(r) == "table" and r.error or nil
        end
        return r
    end
    local function secureRequest(hook, payload)
        if type(hook) ~= "string" or type(payload) ~= "table" then return nil, "INVALID_PAYLOAD" end
        local result, message, err = request({ type = "secure_request", hook = hook, payload = payload })
        if not result then return nil, err or message end
        return result.status, result.data
    end
    local function args(first, ...)
        if first == Storage then return ... end
        return first, ...
    end
    function Storage.Get(...)
        local key = args(...)
        local r, err = request({ op = "get", key = tostring(key) })
        if not r then return nil, err end
        if not r.found then return nil end
        return decodeValue(r), { version = r.version, contentType = r.contentType, expiresAt = r.expiresAt, encoding = r.encoding }
    end
     
     
    local Player = {}
    local function pargs(first, ...)
        if first == Player then return ... end
        return first, ...
    end
    function Player.Get(...)
        local key = pargs(...)
        local r, err = request({ op = "player_get", key = tostring(key) })
        if not r then return nil, err end
        if not r.found then return nil end
        return decodeValue(r), { version = r.version, contentType = r.contentType, expiresAt = r.expiresAt }
    end
    function Player.List(...)
        local prefix = pargs(...)
        local r, err = request({ op = "player_list", prefix = prefix and tostring(prefix) or "" })
        if not r then return nil, err end
        return r.items or {}
    end
    Storage.Player = Player
     
     
    local Save = {}
    local function sargs(first, ...)
        if first == Save then return ... end
        return first, ...
    end
    function Save.Get(...)
        local name = sargs(...)
        local r, err = request({ op = "save_get", name = tostring(name) })
        if not r then return nil, err end
        if not r.found then return nil end
        return decodeValue(r)
    end
    function Save.Set(...)
        local name, value = sargs(...)
        local msg = { op = "save_set", name = tostring(name) }
        local t = type(value)
        if t == "table" or t == "number" or t == "boolean" then
            msg.value = encodeJSON(value)
            msg.contentType = "application/json"
        else
            msg.value = value == nil and "" or tostring(value)
            msg.contentType = "text/plain; charset=utf-8"
        end
        local r, err = request(msg)
        if not r then return false, err end
        return true
    end
    function Save.Delete(...)
        local name = sargs(...)
        local r, err = request({ op = "save_delete", name = tostring(name) })
        if not r then return false, err end
        return r.deleted == true
    end
    function Save.List(...)
        local r, err = request({ op = "save_list" })
        if not r then return nil, err end
        return r.items or {}, { used = r.used, limit = r.limit }
    end
    Storage.Save = Save
    function Storage.List(...)
        local prefix, cursor = args(...)
        local r, err = request({ op = "list", prefix = prefix and tostring(prefix) or "", cursor = cursor })
        if not r then return nil, err end
        return r.items or {}, r.nextCursor
    end
     
     
    function Storage.Subscribe(...)
        local key, callback = args(...)
        key = key == nil and "" or tostring(key)
        if type(callback) ~= "function" then return nil, "callback must be a function" end
        local list = LPS.subs[key]
        if not list then
            list = {}
            LPS.subs[key] = list
            task.spawn(request, { op = "subscribe", key = key })
        end
        table.insert(list, callback)
        local conn = { Connected = true }
        function conn.Disconnect()
            if not conn.Connected then return end
            conn.Connected = false
            local l = LPS.subs[key]
            if not l then return end
            for i = #l, 1, -1 do if l[i] == callback then table.remove(l, i) end end
            if #l == 0 then
                LPS.subs[key] = nil
                task.spawn(request, { op = "unsubscribe", key = key })
            end
        end
        conn.disconnect = conn.Disconnect
        return conn
    end
    LPS.dispatch = function(change)
        local key = tostring(change.key or "")
        local value = decodeValue(change)
         
        if change.valueOmitted and change.op == "set" then
            local r = request({ op = "get", key = key })
            if r and r.found then value = decodeValue(r) end
        end
        local evt = { key = key, op = change.op, value = value, version = change.version, expiresAt = change.expiresAt }
        for subKey, list in pairs(LPS.subs) do
            local hit = change.op == "clear" or key == subKey or ((subKey == "" or subKey:sub(-1) == "/") and key:sub(1, #subKey) == subKey)
            if hit then
                for _, cb in ipairs(list) do task.spawn(cb, evt) end
            end
        end
    end
     
     
    LPS.resubscribe = function()
        task.wait(2 + math.random() * 10)
        for key in pairs(LPS.subs) do
            local r = request({ op = "subscribe", key = key })
            if not r then task.wait(2 + math.random() * 4); request({ op = "subscribe", key = key }) end
        end
    end
     
     
     
     
    local SESSION_DEFAULTS = {
        User = { Username = "", UserId = 0, Executions = 0, Executor = "", Fingerprint = "" },
        Key = { Valid = false, Code = "", Masked = "", Prefix = "", Note = "", Type = "", Lifetime = false, ExpiresAt = 0, TimeLeft = 0,
            CreatedAt = 0, FirstUsedAt = 0, HwidLocked = false, Uses = 0, MaxUses = 0 },
        Discord = { Linked = false, Id = "", Username = "", DisplayName = "", Invite = "" },
        Script = { Id = "", Name = "", Version = 0, Executions = 0, UniqueUsers = 0, Last24h = 0 },
        Session = { Id = "", StartedAt = 0, Transport = "" },
    }
    local sessionCache, sessionAt, sessionBusy, sessionErr = nil, 0, false, nil
    local function fetchSession(fresh)
        if sessionCache and not fresh and os.clock() - sessionAt < 30 then return sessionCache end
        if sessionBusy then
            local waited = os.clock()
            while sessionBusy and os.clock() - waited < 16 do task.wait(0.03) end
            return sessionCache
        end
        if not LPS.send then sessionErr = "not connected"; return sessionCache end
        sessionBusy = true
        local ok, perr = pcall(function()
            LPS.seq = LPS.seq + 1
            local id = tostring(LPS.seq)
            local slot = { done = false }
            LPS.pending[id] = slot
            local sent, serr = pcall(LPS.send, { type = "session", op = "info", id = id, fresh = fresh and true or nil })
            if not sent then
                sessionErr = "send failed: " .. tostring(serr)
                LPS.pending[id] = nil
                return
            end
            local deadline = os.clock() + 15
            while not slot.done and os.clock() < deadline do task.wait(0.03) end
            LPS.pending[id] = nil
            local r = slot.result
            if type(r) == "table" and r.ok == true and type(r.info) == "table" then
                sessionCache, sessionAt, sessionErr = r.info, os.clock(), nil
            elseif not slot.done then
                sessionErr = "timeout"
            else
                sessionErr = type(r) == "table" and tostring(r.error or r.message or "error") or "bad reply"
            end
        end)
        sessionBusy = false
        if not ok then sessionErr = tostring(perr) end
        return sessionCache
    end
    local function sessionSection(name)
        local defaults = SESSION_DEFAULTS[name]
        local key = string.lower(name)
        local section = {}
        return setmetatable(section, {
            __index = function(_, field)
                if field == "Refresh" then
                    return function() fetchSession(true) end
                end
                if defaults[field] == nil then return nil end
                if name == "Discord" and field == "Invite" then return DISCORD_INVITE ~= "" and DISCORD_INVITE ~= "{{DISCORD_INVITE}}" and DISCORD_INVITE or "" end
                local info = fetchSession(false)
                local data = info and info[key]
                local v = type(data) == "table" and data[field] or nil
                if name == "Key" and field == "TimeLeft" and type(data) == "table" and not data.Lifetime and type(data.ExpiresAt) == "number" then
                    return math.max(0, data.ExpiresAt - os.time())
                end
                if v == nil then return defaults[field] end
                return v
            end,
            __newindex = function() end,
            __metatable = "locked",
        })
    end
    local Session = {}
    for name in pairs(SESSION_DEFAULTS) do Session[name] = sessionSection(name) end
    LPS.session = Session
    LPS.sessionFetch = fetchSession
    LPS.expose = function()
        pcall(function()
            for _, g in ipairs({ (getgenv and getgenv()) or false, GENV or false, GENV or false }) do
                if type(g) == "table" then
                    g.LuaProtect = type(g.LuaProtect) == "table" and g.LuaProtect or {}
                    g.LPT_SECURE_REQUEST = secureRequest
                    g.LuaProtect.Storage = Storage
                    if Feedback then g.LuaProtect.Feedback = Feedback end
                    if UIK and UIK.T then
                        local t = UIK.T
                        g.LuaProtect.Theme = {
                            Background = t.bg, Text = t.text, Accent = t.branded and t.accent or nil,
                            Background2 = t.bg2, Accent2 = t.accent2,
                            Success = t.success, Warning = t.warning, Danger = t.danger,
                            Angle = t.angle, Radius = t.radius, Icon = t.icon,
                        }
                    end
                    for name, section in pairs(Session) do g.LuaProtect[name] = section end
                    g.LuaProtect.Info = function(_, fresh)
                        local info = fetchSession(fresh == true)
                        return info and table.clone and table.clone(info) or info, sessionErr
                    end
                    g.LuaProtect.Refresh = function() fetchSession(true) end
                end
            end
        end)
    end
end
local showAdminAnnouncement = (function(title, message, duration, colorHex, prefix, verified, ask, broadcastId, poll)
    duration = tonumber(duration) or 8
    BQ.onResult = nil
    BP.onResult = nil
    announcementSerial = announcementSerial + 1
    local serial = announcementSerial
    task.spawn(function()
        local parentGui = getGuiParent()
        if not parentGui then return end
        cleanupExistingGui("LuaProtectAnnouncementGui")
        local screenGui = Instance.new("ScreenGui")
        screenGui.Name = LPN("LuaProtectAnnouncementGui")
        screenGui.ResetOnSpawn = false
        applySafeInsets(screenGui)
        screenGui.DisplayOrder = 50
        pcall(function() if syn and syn.protect_gui then syn.protect_gui(screenGui) elseif protect_gui then protect_gui(screenGui) end end)
        screenGui.Parent = parentGui

        local fadeLayer = screenGui
        local layered = pcall(function()
            local group = Instance.new("CanvasGroup")
            group.Name = "AnnouncementFade"
            group.BackgroundTransparency = 1
            group.Size = UDim2.new(1, 0, 1, 0)
            group.GroupTransparency = 1
            group.Parent = screenGui
            fadeLayer = group
        end)
        layered = layered and fadeLayer ~= screenGui
        local function fadeTo(value, time)
            if layered then
                TweenService:Create(fadeLayer, TweenInfo.new(time, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
                    GroupTransparency = value
                }):Play()
            end
        end

        local nameColor = Color3.fromRGB(240, 65, 65)
        if type(colorHex) == "string" and #colorHex >= 6 then
            local cleanHex = colorHex:gsub("#", "")
            local r = tonumber(cleanHex:sub(1, 2), 16)
            local g = tonumber(cleanHex:sub(3, 4), 16)
            local b = tonumber(cleanHex:sub(5, 6), 16)
            if r and g and b then
                nameColor = Color3.fromRGB(r, g, b)
            end
        end
        local PANEL = Color3.fromRGB(20, 20, 25)
        local OPTION = Color3.fromRGB(33, 33, 40)
        local OPTION_HOVER = Color3.fromRGB(45, 45, 54)
        local MUTED = Color3.fromRGB(150, 150, 162)
        local WHITE = Color3.fromRGB(244, 244, 248)
        local DANGER = Color3.fromRGB(248, 113, 113)
        local function corner(parent, radius)
            local item = Instance.new("UICorner")
            item.CornerRadius = UDim.new(0, radius)
            item.Parent = parent
            return item
        end
        local function stroke(parent, color, transparency)
            local item = Instance.new("UIStroke")
            item.Color = color
            item.Thickness = 1
            item.Transparency = transparency
            item.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
            item.Parent = parent
            return item
        end
        local function constrain(parent, maxWidth)
            local item = Instance.new("UISizeConstraint")
            item.MaxSize = Vector2.new(maxWidth, 2000)
            item.MinSize = Vector2.new(220, 0)
            item.Parent = parent
            return item
        end
        local function tween(gui, time, style, direction, props)
            local item = TweenService:Create(gui, TweenInfo.new(time, style, direction), props)
            item:Play()
            return item
        end
        local function serverNowMs()
            local ok, value = pcall(workspace.GetServerTimeNow, workspace)
            if ok and type(value) == "number" and value > 0 then return value * 1000 end
            return DateTime.now().UnixTimestampMillis
        end
        local function bannerStrip(name)
            local strip = Instance.new("Frame")
            strip.Name = name
            strip.AnchorPoint = Vector2.new(0.5, 0)
            strip.Position = UDim2.new(0.5, 0, 1, 0)
            strip.Size = UDim2.new(1, 0, 0, 0)
            strip.AutomaticSize = Enum.AutomaticSize.Y
            strip.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
            strip.BorderSizePixel = 0
            local g = Instance.new("UIGradient")
            g.Transparency = NumberSequence.new({
                NumberSequenceKeypoint.new(0, 1),
                NumberSequenceKeypoint.new(0.25, 0.4),
                NumberSequenceKeypoint.new(0.75, 0.4),
                NumberSequenceKeypoint.new(1, 1)
            })
            g.Parent = strip
            return strip
        end

        local exitBanner  
        local function closeAnnouncement()
            announcementSerial = announcementSerial + 1
            if exitBanner then exitBanner() return end
            fadeTo(1, 0.25)
            task.delay(0.26, function()
                if screenGui then screenGui:Destroy() end
            end)
        end

        local card = Instance.new("Frame")
        card.Name = "AnnouncementCard"
        card.AnchorPoint = Vector2.new(0.5, 0)
        card.Position = UDim2.new(0.5, 0, 0, -100)
        card.Size = UDim2.new(1, 0, 0, 44)
        card.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
        card.BackgroundTransparency = 0
        card.BorderSizePixel = 0
        card.Parent = fadeLayer
        local exiting = false
        exitBanner = function()
            if exiting then return end
            exiting = true
            local total = card.AbsoluteSize.Y
            for _, child in ipairs(card:GetChildren()) do
                if child:IsA("GuiObject") and (child.Name == "PollFrame" or child.Name == "AskStrip") then
                    total = total + child.AbsoluteSize.Y
                end
            end
            tween(card, 0.4, Enum.EasingStyle.Quint, Enum.EasingDirection.In, {
                Position = UDim2.new(0.5, 0, 0, -(total + 24))
            })
            fadeTo(1, 0.35)
            local gui = screenGui
            task.delay(0.42, function() if gui then gui:Destroy() end end)
        end
        local gradient = Instance.new("UIGradient")
        gradient.Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 1),
            NumberSequenceKeypoint.new(0.25, 0.4),
            NumberSequenceKeypoint.new(0.75, 0.4),
            NumberSequenceKeypoint.new(1, 1)
        })
        gradient.Parent = card
        local contentContainer = Instance.new("Frame")
        contentContainer.BackgroundTransparency = 1
        contentContainer.Size = UDim2.new(1, 0, 1, 0)
        contentContainer.Parent = card
        local listLayout = Instance.new("UIListLayout")
        listLayout.FillDirection = Enum.FillDirection.Horizontal
        listLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
        listLayout.VerticalAlignment = Enum.VerticalAlignment.Center
        listLayout.SortOrder = Enum.SortOrder.LayoutOrder
        listLayout.Padding = UDim.new(0, 0)
        listLayout.Parent = contentContainer
        local nameLabel = Instance.new("TextLabel")
        nameLabel.Name = "NameLabel"
        nameLabel.BackgroundTransparency = 1
        nameLabel.Size = UDim2.new(0, 0, 1, 0)
        nameLabel.AutomaticSize = Enum.AutomaticSize.X
        nameLabel.Font = Enum.Font.GothamMedium
        nameLabel.TextSize = 16
        nameLabel.TextColor3 = nameColor
        nameLabel.TextXAlignment = Enum.TextXAlignment.Left
        nameLabel.TextYAlignment = Enum.TextYAlignment.Center
        nameLabel.Text = tostring(prefix or "Luaprotect")
        nameLabel.LayoutOrder = 1
        nameLabel.Parent = contentContainer
        local nameStroke = Instance.new("UIStroke")
        nameStroke.Color = Color3.fromRGB(0, 0, 0)
        nameStroke.Thickness = 1
        nameStroke.Parent = nameLabel
        if verified then
            local preBadgeSpacer = Instance.new("Frame")
            preBadgeSpacer.Name = "PreBadgeSpacer"
            preBadgeSpacer.BackgroundTransparency = 1
            preBadgeSpacer.Size = UDim2.new(0, 5, 1, 0)
            preBadgeSpacer.LayoutOrder = 2
            preBadgeSpacer.Parent = contentContainer
            local badge = Instance.new("ImageLabel")
            badge.Name = "VerifiedBadge"
            badge.BackgroundTransparency = 1
            badge.Size = UDim2.new(0, 20, 0, 20)
            badge.Image = "rbxassetid://15859770184"
            badge.LayoutOrder = 3
            badge.Parent = contentContainer
            local badgeSpacer = Instance.new("Frame")
            badgeSpacer.Name = "BadgeSpacer"
            badgeSpacer.BackgroundTransparency = 1
            badgeSpacer.Size = UDim2.new(0, 5, 1, 0)
            badgeSpacer.LayoutOrder = 4
            badgeSpacer.Parent = contentContainer
        end
        local msgLabel = Instance.new("TextLabel")
        msgLabel.Name = "MessageLabel"
        msgLabel.BackgroundTransparency = 1
        msgLabel.Size = UDim2.new(0, 0, 1, 0)
        msgLabel.AutomaticSize = Enum.AutomaticSize.X
        msgLabel.Font = Enum.Font.GothamMedium
        msgLabel.TextSize = 16
        msgLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
        msgLabel.TextXAlignment = Enum.TextXAlignment.Left
        msgLabel.TextYAlignment = Enum.TextYAlignment.Center
        msgLabel.Text = ": " .. tostring(message or "")
        msgLabel.LayoutOrder = 5
        msgLabel.Parent = contentContainer
        local msgStroke = Instance.new("UIStroke")
        msgStroke.Color = Color3.fromRGB(0, 0, 0)
        msgStroke.Thickness = 1
        msgStroke.Parent = msgLabel
        tween(card, 0.5, Enum.EasingStyle.Quart, Enum.EasingDirection.Out, {
            Position = UDim2.new(0.5, 0, 0, 60)
        })

        local askFrame
        local askBusy = false
        if ask and type(broadcastId) == "string" and broadcastId ~= "" then
            if CHAT.showLauncher then pcall(CHAT.showLauncher) end
            local T = UIK.T
            local askStrip = bannerStrip("AskStrip")
            askStrip.AutomaticSize = Enum.AutomaticSize.None
            askStrip.Size = UDim2.new(1, 0, 0, 52)
            askStrip.Parent = card
            askFrame = UIK.new("TextButton", {
                Name = "AskFrame", AutoButtonColor = false, Text = "", BorderSizePixel = 0,
                AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 0),
                Size = UDim2.new(1, -28, 0, 44), BackgroundTransparency = 1, Parent = askStrip,
            })
            constrain(askFrame, 460)
            local icon = UIK.Icon("chat", 18, Color3.fromRGB(220, 220, 226), nil, askFrame)
            icon.AnchorPoint = Vector2.new(0, 0.5); icon.Position = UDim2.new(0, 0, 0.5, 0)
            local chatTitle = UIK.Text({ text = "Chat with " .. tostring(prefix or "the owner"), size = 14, weight = "medium", color = Color3.fromRGB(255, 255, 255), wrap = false, parent = askFrame })
            chatTitle.Name = "ChatLabel"
            chatTitle.AutomaticSize = Enum.AutomaticSize.None
            chatTitle.TextTruncate = Enum.TextTruncate.AtEnd
            chatTitle.Position = UDim2.new(0, 30, 0, 5); chatTitle.Size = UDim2.new(1, -120, 0, 18)
            local chatHint = UIK.Text({ text = "Replies are kept for 7 days", size = 12, color = Color3.fromRGB(190, 190, 198), parent = askFrame })
            chatHint.Name = "ChatHint"
            chatHint.Position = UDim2.new(0, 30, 0, 24); chatHint.Size = UDim2.new(1, -120, 0, 0)
            local openBtn = UIK.Button({ text = "Open", size = "sm", iconRight = "arrowRight", parent = askFrame,
                onClick = function() if CHAT.openPanel then pcall(CHAT.openPanel, true) end end })
            openBtn.instance.AnchorPoint = Vector2.new(1, 0.5); openBtn.instance.Position = UDim2.new(1, 0, 0.5, 0)
            askFrame.MouseButton1Click:Connect(function()
                if CHAT.openPanel then pcall(CHAT.openPanel, true) end
            end)
        end

        local pollFrame, pollButtons, pollStatus, pollVoted, voteBusy, pollTimeFill, pollTimeTween
        if type(poll) == "table" and type(poll.options) == "table" and type(broadcastId) == "string" and broadcastId ~= "" then
            local options = {}
            for i = 1, math.min(#poll.options, 6) do
                local optionText = tostring(poll.options[i] or ""):gsub("^%s+", ""):gsub("%s+$", "")
                if optionText ~= "" then table.insert(options, optionText) end
            end
            if #options >= 2 then
                pollVoted = false
                voteBusy = false
                pollFrame = bannerStrip("PollFrame")
                pollFrame.Parent = card
                local padding = Instance.new("UIPadding")
                padding.PaddingTop = UDim.new(0, 2)
                padding.PaddingBottom = UDim.new(0, 12)
                padding.PaddingLeft = UDim.new(0, 14)
                padding.PaddingRight = UDim.new(0, 14)
                padding.Parent = pollFrame
                local layout = Instance.new("UIListLayout")
                layout.FillDirection = Enum.FillDirection.Vertical
                layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
                layout.SortOrder = Enum.SortOrder.LayoutOrder
                layout.Padding = UDim.new(0, 6)
                layout.Parent = pollFrame
                local function narrow(o) constrain(o, 420) end
                local header = Instance.new("Frame")
                header.Name = "PollHeader"
                header.BackgroundTransparency = 1
                header.Size = UDim2.new(1, 0, 0, 16)
                header.LayoutOrder = 1
                header.Parent = pollFrame
                narrow(header)
                local pollTag = Instance.new("TextLabel")
                pollTag.Name = "PollTag"
                pollTag.BackgroundTransparency = 1
                pollTag.Size = UDim2.new(0, 0, 1, 0)
                pollTag.AutomaticSize = Enum.AutomaticSize.X
                pollTag.FontFace = UIK.F.medium
                pollTag.TextSize = 12
                pollTag.TextColor3 = nameColor
                pollTag.TextXAlignment = Enum.TextXAlignment.Left
                pollTag.Text = ""
                pollTag.Visible = false
                pollTag.Parent = header
                local pollClock = Instance.new("TextLabel")
                pollClock.Name = "PollClock"
                pollClock.BackgroundTransparency = 1
                pollClock.AnchorPoint = Vector2.new(1, 0.5)
                pollClock.Position = UDim2.new(1, 0, 0.5, 0)
                pollClock.Size = UDim2.new(0, 56, 1, 0)
                pollClock.FontFace = UIK.F.regular
                pollClock.TextSize = 12
                pollClock.TextColor3 = Color3.fromRGB(214, 214, 220)
                pollClock.TextXAlignment = Enum.TextXAlignment.Right
                pollClock.Text = "Vote now"
                pollClock.Parent = header
                local pollQuestion = Instance.new("TextLabel")
                pollQuestion.Name = "PollQuestion"
                pollQuestion.BackgroundTransparency = 1
                pollQuestion.Size = UDim2.new(1, 0, 0, 0)
                pollQuestion.AutomaticSize = Enum.AutomaticSize.Y
                pollQuestion.FontFace = UIK.F.regular
                pollQuestion.TextSize = 15
                pollQuestion.TextWrapped = true
                pollQuestion.TextXAlignment = Enum.TextXAlignment.Left
                pollQuestion.TextColor3 = UIK.T.text
                pollQuestion.Text = tostring(message or "")
                pollQuestion.LayoutOrder = 2
                pollQuestion.Visible = false  
                pollQuestion.Parent = pollFrame
                local timeTrack = Instance.new("Frame")
                timeTrack.Name = "PollTimeTrack"
                timeTrack.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
                timeTrack.BackgroundTransparency = 0.82
                timeTrack.BorderSizePixel = 0
                timeTrack.AnchorPoint = Vector2.new(0, 0.5)
                timeTrack.Position = UDim2.new(0, 0, 0.5, 0)
                timeTrack.Size = UDim2.new(1, -68, 0, 3)
                timeTrack.Parent = header
                corner(timeTrack, 2)
                pollTimeFill = Instance.new("Frame")
                pollTimeFill.Name = "PollTimeFill"
                pollTimeFill.BackgroundColor3 = nameColor
                pollTimeFill.BackgroundTransparency = 0.35
                pollTimeFill.BorderSizePixel = 0
                pollTimeFill.Size = UDim2.new(1, 0, 1, 0)
                pollTimeFill.Parent = timeTrack
                corner(pollTimeFill, 2)
                pollButtons = {}
                local optionRows = {}
                for i = 1, #options do
                    local btn = Instance.new("TextButton")
                    btn.Name = "PollOption" .. tostring(i)
                    btn.Size = UDim2.new(1, 0, 0, 40)
                    btn.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
                    btn.BackgroundTransparency = 1
                    btn.BorderSizePixel = 0
                    btn.AutoButtonColor = false
                    btn.Text = ""
                    btn.LayoutOrder = 4 + i
                    btn.Parent = pollFrame
                    narrow(btn)
                    corner(btn, 8)
                    local btnStroke = UIK.stroke(btn, Color3.fromRGB(255, 255, 255), 0.88)
                    local fill = Instance.new("Frame")
                    fill.Name = "Fill"
                    fill.BackgroundColor3 = nameColor
                    fill.BackgroundTransparency = 0.8
                    fill.BorderSizePixel = 0
                    fill.Size = UDim2.new(0, 0, 1, 0)
                    fill.Parent = btn
                    corner(fill, 8)
                    local label = Instance.new("TextLabel")
                    label.Name = "Label"
                    label.BackgroundTransparency = 1
                    label.Position = UDim2.new(0, 12, 0, 0)
                    label.Size = UDim2.new(1, -70, 1, 0)
                    label.FontFace = UIK.F.regular
                    label.TextSize = 14
                    label.TextColor3 = Color3.fromRGB(255, 255, 255)
                    label.TextTransparency = 1
                    label.TextXAlignment = Enum.TextXAlignment.Left
                    label.TextTruncate = Enum.TextTruncate.AtEnd
                    label.Text = options[i]
                    label.Parent = btn
                    local count = Instance.new("TextLabel")
                    count.Name = "Count"
                    count.AnchorPoint = Vector2.new(1, 0.5)
                    count.Position = UDim2.new(1, -12, 0.5, 0)
                    count.Size = UDim2.new(0, 54, 1, 0)
                    count.BackgroundTransparency = 1
                    count.FontFace = UIK.F.regular
                    count.TextSize = 12
                    count.TextColor3 = Color3.fromRGB(214, 214, 220)
                    count.TextXAlignment = Enum.TextXAlignment.Right
                    count.Text = ""
                    count.Parent = btn
                    optionRows[i] = { button = btn, fill = fill, label = label, count = count, stroke = btnStroke }
                    pollButtons[i] = btn
                    task.delay(0.05 * i, function()
                        if announcementSerial ~= serial then return end
                        tween(btn, 0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, {
                            BackgroundTransparency = 0.9
                        })
                        tween(label, 0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, {
                            TextTransparency = 0
                        })
                    end)
                    btn.MouseEnter:Connect(function()
                        if pollVoted or voteBusy then return end
                        tween(btn, 0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, {
                            BackgroundTransparency = 0.82
                        })
                    end)
                    btn.MouseLeave:Connect(function()
                        if pollVoted or voteBusy then return end
                        tween(btn, 0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, {
                            BackgroundTransparency = 0.9
                        })
                    end)
                    btn.MouseButton1Click:Connect(function()
                        if pollVoted or voteBusy then return end
                        voteBusy = true
                        pollStatus.Text = "Sending"
                        pollStatus.TextColor3 = Color3.fromRGB(214, 214, 220)
                        for j = 1, #pollButtons do pollButtons[j].Active = false end
                        if not pcall(BP.send, broadcastId, i - 1) then
                            voteBusy = false
                            pollStatus.Text = "Could not send"
                            pollStatus.TextColor3 = DANGER
                            for j = 1, #pollButtons do pollButtons[j].Active = true end
                        end
                    end)
                end
                pollStatus = Instance.new("TextLabel")
                pollStatus.Name = "PollStatus"
                pollStatus.BackgroundTransparency = 1
                pollStatus.Size = UDim2.new(1, 0, 0, 16)
                pollStatus.FontFace = UIK.F.regular
                pollStatus.TextSize = 11
                pollStatus.TextColor3 = Color3.fromRGB(214, 214, 220)
                pollStatus.TextXAlignment = Enum.TextXAlignment.Left
                pollStatus.Text = "One vote per player"
                pollStatus.LayoutOrder = 5 + #options
                pollStatus.TextXAlignment = Enum.TextXAlignment.Center
                pollStatus.Parent = pollFrame
                narrow(pollStatus)
                local function paintVote(chosen, counts, total)
                    total = tonumber(total) or 0
                    pollStatus.TextColor3 = Color3.fromRGB(214, 214, 220)
                    for i = 1, #optionRows do
                        local row = optionRows[i]
                        local count = 0
                        if type(counts) == "table" then count = tonumber(counts[i]) or 0 end
                        local pct = 0
                        if total > 0 then pct = math.floor(count / total * 100 + 0.5) end
                        row.button.Active = false
                        row.button.AutoButtonColor = false
                        row.count.Text = total > 0 and (tostring(count) .. ", " .. tostring(pct) .. "%") or ""
                        if row.pct ~= pct then
                            row.pct = pct
                            tween(row.fill, 0.5, Enum.EasingStyle.Quint, Enum.EasingDirection.Out, {
                                Size = UDim2.new(pct / 100, 0, 1, 0)
                            })
                        end
                        if i - 1 == chosen then
                            row.button.BackgroundColor3 = nameColor
                            row.button.BackgroundTransparency = 0.68
                            row.stroke.Color = nameColor; row.stroke.Transparency = 0.2
                            row.label.TextColor3 = Color3.fromRGB(255, 255, 255)
                            row.count.TextColor3 = Color3.fromRGB(255, 255, 255)
                        else
                            row.stroke.Transparency = 0.4
                            row.label.TextColor3 = Color3.fromRGB(214, 214, 220)
                            row.count.TextColor3 = Color3.fromRGB(214, 214, 220)
                        end
                    end
                    pollStatus.Text = total > 0 and (tostring(total) .. (total == 1 and " vote" or " votes")) or "Vote counted"
                end
                BP.onResult = function(ok, msg, chosenOption, counts, total)
                    if announcementSerial ~= serial or not pollFrame or not pollFrame.Parent then return end
                    voteBusy = false
                    if ok or type(counts) == "table" then
                        pollVoted = true
                        if pollTimeTween then
                            pollTimeTween:Cancel()
                            pollTimeTween = nil
                        end
                        paintVote(tonumber(chosenOption) or -1, counts, total)
                        if not ok and msg then pollStatus.Text = tostring(msg) end
                        task.delay(5, function()
                            if announcementSerial ~= serial or not pollFrame or not pollFrame.Parent then return end
                            closeAnnouncement()
                        end)
                    else
                        pollStatus.Text = tostring(msg or "Could not vote")
                        pollStatus.TextColor3 = DANGER
                        for i = 1, #pollButtons do pollButtons[i].Active = true end
                    end
                end
                local untilMs = type(poll) == "table" and tonumber(poll["until"]) or 0
                local startMs = serverNowMs()
                if not untilMs or untilMs <= 0 then
                    untilMs = startMs + duration * 1000
                end
                local remainingSeconds = math.max(0, (untilMs - startMs) / 1000)
                if pollTimeFill then
                    if remainingSeconds > 0 then
                        pollTimeTween = TweenService:Create(
                            pollTimeFill,
                            TweenInfo.new(remainingSeconds, Enum.EasingStyle.Linear),
                            { Size = UDim2.new(0, 0, 1, 0) }
                        )
                        pollTimeTween:Play()
                    else
                        pollTimeFill.Size = UDim2.new(0, 0, 1, 0)
                    end
                end
                task.spawn(function()
                    local lastLeft = -1
                    while pollFrame and pollFrame.Parent and announcementSerial == serial and not pollVoted do
                        local left = math.max(0, math.ceil((untilMs - serverNowMs()) / 1000))
                        if left ~= lastLeft then
                            lastLeft = left
                            if left <= 0 then
                                if pollTimeTween then
                                    pollTimeTween:Cancel()
                                    pollTimeTween = nil
                                end
                                if pollTimeFill then pollTimeFill.Size = UDim2.new(0, 0, 1, 0) end
                                pollClock.Text = "Closed"
                                for i = 1, #optionRows do
                                    optionRows[i].button.Active = false
                                    tween(optionRows[i].button, 0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, {
                                        BackgroundTransparency = 0.6
                                    })
                                end
                                pollStatus.Text = "Voting has closed"
                                break
                            end
                            pollClock.Text = tostring(left) .. "s left"
                        end
                        task.wait(1)
                    end
                end)
            end
        end

        fadeTo(0, 0.25)
        task.delay(duration, function()
            if announcementSerial ~= serial or not card.Parent then return end
            local waited = 0
            while askBox and askBox.Parent and (askBox:IsFocused() or askBusy) and waited < 60 do
                task.wait(0.5)
                waited = waited + 0.5
                if announcementSerial ~= serial or not card.Parent then return end
            end
            exitBanner()
        end)
    end)
end)

local themeColor = (function(hex, fallback)
    hex = tostring(hex or ""):gsub("#", "")
    if #hex ~= 6 or not hex:match("^%x+$") then return fallback end
    return Color3.fromRGB(tonumber(hex:sub(1, 2), 16), tonumber(hex:sub(3, 4), 16), tonumber(hex:sub(5, 6), 16))
end)
local THEME_BG = themeColor((_CFG.THEME_BG ~= nil and _CFG.THEME_BG ~= "") and _CFG.THEME_BG or "{{THEME_BG}}", Color3.fromRGB(11, 11, 13))
local PROMPT_FOR_KEY = ((_CFG.RUNNER_KEY_PROMPT ~= nil and _CFG.RUNNER_KEY_PROMPT ~= "") and _CFG.RUNNER_KEY_PROMPT or "{{RUNNER_KEY_PROMPT}}") == "1"
local THEME_TEXT = themeColor((_CFG.THEME_TEXT ~= nil and _CFG.THEME_TEXT ~= "") and _CFG.THEME_TEXT or "{{THEME_TEXT}}", Color3.fromRGB(236, 236, 240))
local THEME_ACCENT = themeColor((_CFG.THEME_ACCENT ~= nil and _CFG.THEME_ACCENT ~= "") and _CFG.THEME_ACCENT or "{{THEME_ACCENT}}", nil)  
 
local THEME_X = {}
do
    local rawX = cfgv("THEME_EXTRA", "{{THEME_EXTRA}}")
    if rawX then for k, v in tostring(rawX):gmatch("(%w+)=([^|]*)") do THEME_X[k] = v end end
end
local THEME_MUTED = THEME_TEXT:Lerp(THEME_BG, 0.4)
local THEME_LINE = Color3.fromRGB(45, 45, 45)
local THEME_SURFACE = THEME_BG:Lerp(THEME_TEXT, 0.08)

local fontBold = Enum.Font.RobotoMono
local fontRegular = Enum.Font.RobotoMono
pcall(function()
    if not Enum.Font.RobotoMono then
        fontBold = Enum.Font.Code
        fontRegular = Enum.Font.Code
    end
end)

 
local LPUI = (function(opts)
    opts = opts or {}
    local TS = LPX.svc("TweenService")
    local UIS = LPX.svc("UserInputService")
    local UI = {}

    local function rgb(r, g, b) return Color3.fromRGB(r, g, b) end
    local bg = opts.bg or rgb(11, 11, 13)
    local text = opts.text or rgb(236, 236, 240)
    local accent = opts.accent or rgb(59, 130, 246)
    UI.T = {
        bg = bg,
        inset = bg:Lerp(rgb(0, 0, 0), 0.35),
        surface = bg:Lerp(text, 0.035),
        raised = bg:Lerp(text, 0.07),
        line = bg:Lerp(text, 0.09),
        lineStrong = bg:Lerp(text, 0.18),
        text = text,
        muted = text:Lerp(bg, 0.45),
        faint = text:Lerp(bg, 0.6),
        accent = accent,
        onAccent = rgb(255, 255, 255),
        branded = opts.accent ~= nil,  
        success = opts.success or rgb(34, 197, 94),
        warning = opts.warning or rgb(245, 158, 11),
        danger = opts.danger or rgb(239, 68, 68),
        info = accent,
        discord = rgb(88, 101, 242),
        radius = math.clamp(opts.radius or 12, 0, 24),
        accent2 = opts.accent2,
        bg2 = opts.bg2,
        angle = opts.angle or 135,
        icon = opts.icon,
    }
    local T = UI.T
    do
        local function lum(c) return .299 * c.R + .587 * c.G + .114 * c.B end
        local l = T.accent2 and (lum(T.accent) + lum(T.accent2)) / 2 or lum(T.accent)
        T.onAccent = l > .6 and rgb(14, 14, 16) or rgb(255, 255, 255)
    end

    local function face(weight)
        local ok, f = pcall(function()
            return Font.new("rbxasset://fonts/families/BuilderSans.json", weight)
        end)
        if ok and f then return f end
        ok, f = pcall(function() return Font.new("rbxasset://fonts/families/GothamSSm.json", weight) end)
        return ok and f or nil
    end
    UI.F = {
        regular = face(Enum.FontWeight.Regular),
        medium = face(Enum.FontWeight.Medium),
        bold = face(Enum.FontWeight.Medium),
    }
    local monoFace
    pcall(function() monoFace = Font.new("rbxasset://fonts/families/RobotoMono.json", Enum.FontWeight.Medium) end)
    UI.F.mono = monoFace
     
     
    task.spawn(function()
        pcall(function()
            local labels = {}
            for _, f in pairs(UI.F) do
                local l = Instance.new("TextLabel")
                l.FontFace = f; l.Text = "Aa0"
                table.insert(labels, l)
            end
            LPX.svc("ContentProvider"):PreloadAsync(labels)
        end)
        UI.fontsReady = true
    end)

    local function new(class, props, children)
        local inst = Instance.new(class)
        local parent
        for k, v in pairs(props or {}) do
            if k == "Parent" then parent = v else inst[k] = v end
        end
        for _, c in ipairs(children or {}) do c.Parent = inst end
        if parent then inst.Parent = parent end
        return inst
    end
    UI.new = new
    function UI.corner(p, r) return new("UICorner", { CornerRadius = UDim.new(0, r or T.radius), Parent = p }) end
    function UI.gradient(inst, c1, c2, rot)
        return new("UIGradient", { Name = "LPGradient", Color = ColorSequence.new(c1, c2), Rotation = rot or T.angle, Parent = inst })
    end
    local function cardFill() return T.bg2 and rgb(255, 255, 255) or T.bg end
    local function paintCard(inst) if T.bg2 then UI.gradient(inst, T.bg, T.bg2) end end
    function UI.stroke(p, color, transp, thick)
        return new("UIStroke", {
            Color = color or T.line, Transparency = transp or 0, Thickness = thick or 1,
            ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = p,
        })
    end
    function UI.pad(p, t, r, b, l)
        r = r or t; b = b or t; l = l or r
        return new("UIPadding", {
            PaddingTop = UDim.new(0, t), PaddingRight = UDim.new(0, r),
            PaddingBottom = UDim.new(0, b), PaddingLeft = UDim.new(0, l), Parent = p,
        })
    end
    function UI.list(p, gap, horizontal, align)
        return new("UIListLayout", {
            FillDirection = horizontal and Enum.FillDirection.Horizontal or Enum.FillDirection.Vertical,
            Padding = UDim.new(0, gap or 8), SortOrder = Enum.SortOrder.LayoutOrder,
            VerticalAlignment = horizontal and Enum.VerticalAlignment.Center or Enum.VerticalAlignment.Top,
            HorizontalAlignment = align or Enum.HorizontalAlignment.Left, Parent = p,
        })
    end
    function UI.tween(inst, t, props, style, dir)
        local tw
        pcall(function()
            tw = TS:Create(inst, TweenInfo.new(t, style or Enum.EasingStyle.Quint, dir or Enum.EasingDirection.Out), props)
            tw:Play()
        end)
        return tw
    end
    local tween = UI.tween

    function UI.isMobile()
        local small = false
        pcall(function()
            local cam = workspace.CurrentCamera
            if cam and cam.ViewportSize.X > 0 and cam.ViewportSize.X < 640 then small = true end
        end)
        return small or (UIS.TouchEnabled and not UIS.KeyboardEnabled)
    end

    function UI.copy(str)
        local ok = false
        pcall(function()
            local clip = setclipboard or toclipboard or (syn and syn.write_clipboard) or (Clipboard and Clipboard.set)
            if clip then
                ok = pcall(clip, tostring(str))
            end
        end)
        return ok
    end
    function UI.open(url)
        pcall(function()
            local o = openurl or (syn and syn.open_url)
            if o then o(url) end
        end)
    end

    function UI.Text(o)
        local size = o.size or 14
        local lbl = new("TextLabel", {
            Name = o.name or "Text",
            BackgroundTransparency = 1,
            Size = o.width and UDim2.new(0, o.width, 0, 0) or UDim2.new(1, 0, 0, 0),
            AutomaticSize = o.width == "auto" and Enum.AutomaticSize.XY or Enum.AutomaticSize.Y,
            Text = o.text or "", TextSize = size, TextWrapped = o.wrap ~= false,
            TextColor3 = o.color or (o.muted and T.muted) or T.text,
            TextXAlignment = o.align or Enum.TextXAlignment.Left,
            TextYAlignment = Enum.TextYAlignment.Top,
            RichText = o.rich or false,
            LayoutOrder = o.order or 0,
            Parent = o.parent,
        })
        if o.width == "auto" then lbl.Size = UDim2.new(0, 0, 0, 0) end
        local f = (o.mono and UI.F.mono) or (o.weight == "bold" and UI.F.bold) or (o.weight == "medium" and UI.F.medium) or UI.F.regular
        if f then pcall(function() lbl.FontFace = f end) else lbl.Font = Enum.Font.Gotham end
        lbl.LineHeight = o.lineHeight or 1.15
        return lbl
    end

    local LUCIDE = {
        alert = 10709753149, alertCircle = 10709752996, arrowRight = 10709768347, bell = 10709775704,
        check = 10709790644, success = 10709790387, chevronDown = 10709790948, chevronLeft = 10709791281,
        chevronRight = 10709791437, clock = 10709805144, copy = 10709812159, external = 10723346684,
        gamepad = 10723395215, info = 10723415903, key = 10723416652, link = 10723426722,
        loader = 10723433935, lock = 10723434711, logout = 10723434906, megaphone = 10734887454,
        chat = 10734888000, minus = 10734896206, plus = 10734924532, send = 10734943902,
        shield = 10734951847, shieldCheck = 10734951367, star = 10734966248, terminal = 10734982144,
        user = 10747373176, x = 10747384394, error = 10747383819,
    }
    UI.LUCIDE = LUCIDE
    if T.icon and not LUCIDE[T.icon] then T.icon = nil end
    local function iconImage(name)
        local id = LUCIDE[name] or LUCIDE.info
        return "rbxassetid://" .. tostring(id)
    end
    local function drawDiscord(p, c)
        local function f(w, h, x, y, rot, col, r)
            local fr = new("Frame", { AnchorPoint = Vector2.new(.5, .5), BorderSizePixel = 0, Size = UDim2.new(w, 0, h, 0),
                Position = UDim2.new(x, 0, y, 0), Rotation = rot or 0, BackgroundColor3 = col, Parent = p })
            UI.corner(fr, r or 99)
            return fr
        end
        f(.9, .6, .5, .56, 0, c); f(.26, .26, .24, .34, 45, c, 2); f(.26, .26, .76, .34, 45, c, 2)
        local eye = (LPX.st[p] and LPX.st[p].bg) or T.discord
        f(.15, .2, .36, .56, 0, eye).ZIndex = p.ZIndex + 1; f(.15, .2, .64, .56, 0, eye).ZIndex = p.ZIndex + 1
    end
     
     
     
    local DISCORD_PNG = "89504e470d0a1a0a0000000d4948445200000040000000400806000000aa6971de000004524944415478daed9a5d88156518c7ffcf26e12a24e6ae6ba59b81b5d1a796b0d242f481155110044917b642189bd5451f24155d5854c6625119418625067ddc05ddd4454962509829d24d164a5da4a4d6eedaae5d747e5dcc9c759c9d33f3ce3b739c36e607873d3bf3ccfff938cf7bcecc3323d5d4d4d4d4d4d4d4d4940b7003f040093a43c0f555e793156427b012781ef80a38c929060ae8de1ad1990076001b809b80995527dd1106f8612ce1389f17f0f1458aee38f07e580cf3f591fb40e02249f74b1a94b4d0f1b07b249d25a94bd2b9e1df79e1ab21e998a4e3927e97f447f87f43d2478efa8724bd2be93d33fbc5b7182ec97fc07f9f6ded4a7e55d599e5e06ed7bc9c9600305bd24f9216b4adbdcae5b0a48bcdec44966187a3e0c66994bcc2585f7031ccec0060a9a4efabcec8933e33fb31cdc0a5039eab3a8b02bc946590da01d3fcd36fb2dcccbe6bb533ab0336541d7d09bc9cb6b3650700cb24eda93afa92586a66fb9276a475c0c355475d220fb5da91d80140a7a4a39266551d79498c4b5a606663f11dad3a60f5ff287985b90c26ed685580b55547dc0656256d9cb20480c5920e561d6d1b4052b7991d8b6e4cea803bab8eb44d98a43be21b930a705b41479b25dd18be06251d28a07550c1726cea6d2a185bfa870bcc2a7009fa0370610bdd4d1e7a9b5b682d04f67bc638925580959ec22780de0ced4f73e87d96a1b5886046e8c3a551adf812b8d6b3b5861d46518f2af822caa221695d9a8199fd2ae915cf58af4b2bc0351e82487a23cbc8cc0e48fada416f8799fdec60b7c5b3002bd20ab0cc43f0a8991d77b4dded60b3d745c8cc0e2918a0e6e5b41c270b4030f65ae221d8c8613be660f34f0ebdcc915702a77d51473ba037a750939e1cb62e63f4f373e82df288b71b983ccd8f16c075c63f05c0f5e4e976079b5b4af699c4641794520049cf3804fc88a4f90e5addc08365f84c61b2dba30538af80603ff0444af297c9613e17612370498ade5392fa0bc43b27a900456f360e036f450307e6026b25ed94343b87d639927601f70173227a5700ef487ab160ac9dcd3733221bcf2e282a494392868023928e48baaa805697a46d61e2fb255da0e0be6219b4ad004d7a94efd7218b2b4bd49222c39ee81298e121345de998f246d244d5519d414e2615c0e7b472ba325e17a0c402dc25a94fc12468c453230f23925e5370dd72afa746f23504f0b4c780e14b827b880266026b804f8051cf814512a3a1e61ac287a380e5c04e0fadf5a9a5012e07767b087f4cec713660007816d80eec027e73d0391cda6e0f8f1d8869de1c16232fdf109b066515e24960ccc3d1eb0edaf3813e6045f8ea0332af13802d1ef18c028f7b2d14601ef02af0b7a3b30670b59733b778fa73243e010c0373cb70bc18d8eae0746bbb928fc4e2f2a4dadb409eb982b3f35ee04d9227b27f9652edec187a485e9a7f85dd5ae4aa365710eb813d910056b7ddf129ff4311bfdf028f015d67ca7f3c9825b80d30caf6bb8ee0a9d59a9a9a9a9a9a9a9a1a1ffe05945856135c4752010000000049454e44ae426082"
    local discordAsset
    local function getDiscordAsset()
        if discordAsset ~= nil then return discordAsset or nil end
        discordAsset = false
        pcall(function()
            local load = getcustomasset or getsynasset
            if not (writefile and load) then return end
            local path = "luaprotect-discord-v1.png"
            if not (isfile and isfile(path)) then
                writefile(path, (DISCORD_PNG:gsub("..", function(h) return string.char(tonumber(h, 16)) end)))
            end
            local id = load(path)
            if type(id) == "string" and id ~= "" then discordAsset = id end
        end)
        return discordAsset or nil
    end
    function UI.Icon(name, size, color, bgColor, parent)
        size = size or 16
        if name == "discord" and getDiscordAsset() then
            return new("ImageLabel", {
                Name = "Icon_discord", BackgroundTransparency = 1, Size = UDim2.new(0, size, 0, size),
                Image = getDiscordAsset(), ImageColor3 = color or T.text, ScaleType = Enum.ScaleType.Fit, Parent = parent,
            })
        end
        if name == "discord" then
            local holder = new("Frame", { Name = "Icon_discord", BackgroundTransparency = 1, Size = UDim2.new(0, size, 0, size), Parent = parent })
            if bgColor then LPX.st[holder] = { bg = bgColor } end
            drawDiscord(holder, color or T.text)
            return holder
        end
        return new("ImageLabel", {
            Name = "Icon_" .. tostring(name), BackgroundTransparency = 1, Size = UDim2.new(0, size, 0, size),
            Image = iconImage(name), ImageColor3 = color or T.text, ScaleType = Enum.ScaleType.Fit, Parent = parent,
        })
    end
    local function recolorIcon(holder, color)
        if holder:IsA("ImageLabel") then holder.ImageColor3 = color return end
        local maskColor = LPX.st[holder] and LPX.st[holder].bg
        for _, d in ipairs(holder:GetDescendants()) do
            if d:IsA("Frame") and not (maskColor and d.BackgroundColor3 == maskColor) then d.BackgroundColor3 = color end
        end
    end
    UI.recolorIcon = recolorIcon
    local function swapIcon(holder, name, color)
        if holder:IsA("ImageLabel") then
            holder.Image = iconImage(name); if color then holder.ImageColor3 = color end
        end
    end
    UI.swapIcon = swapIcon

    function UI.Screen(name, order, parentGui)
        name = LPN(name)
        pcall(function()
            for _, p in ipairs({ parentGui, LPX.svc("CoreGui") }) do
                if p then local old = p:FindFirstChild(name); while old do old:Destroy(); old = p:FindFirstChild(name) end end
            end
        end)
        local gui = new("ScreenGui", { Name = name, ResetOnSpawn = false, DisplayOrder = order or 30 })
        pcall(function() gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling end)
        pcall(function()
            if Enum.ScreenInsets and Enum.ScreenInsets.DeviceSafeInsets then
                gui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
                gui.IgnoreGuiInset = false
            else gui.IgnoreGuiInset = true end
        end)
        pcall(function() if syn and syn.protect_gui then syn.protect_gui(gui) elseif protect_gui then protect_gui(gui) end end)
        local ok = pcall(function() gui.Parent = parentGui end)
        if not ok or not gui.Parent then
            pcall(function() gui.Parent = LPX.svc("Players").LocalPlayer:WaitForChild("PlayerGui", 5) end)
        end
        return gui
    end

    local function pressable(btn, base, hover, press, scaleTarget)
        local scale = new("UIScale", { Parent = scaleTarget or btn })
        local disabled = false
        btn.MouseEnter:Connect(function() if not disabled then tween(btn, .14, { BackgroundColor3 = hover }) end end)
        btn.MouseLeave:Connect(function() if not disabled then tween(btn, .18, { BackgroundColor3 = base }); tween(scale, .18, { Scale = 1 }) end end)
        btn.MouseButton1Down:Connect(function() if not disabled then tween(btn, .08, { BackgroundColor3 = press }); tween(scale, .1, { Scale = .97 }) end end)
        btn.MouseButton1Up:Connect(function() if not disabled then tween(btn, .14, { BackgroundColor3 = hover }); tween(scale, .2, { Scale = 1 }) end end)
        return function(v) disabled = v end, function(nb, nh, np) base, hover, press = nb, nh, np end
    end

    local function isAccentVariant(v) return v == "accent" or (v == "primary" and T.branded) end
    local VARIANTS
    VARIANTS = {
        primary = function()
            if T.branded then return VARIANTS.accent() end
            return T.text, T.text:Lerp(T.bg, .1), T.text:Lerp(T.bg, .2), T.bg, nil
        end,
        accent = function()
            if T.accent2 then return rgb(255, 255, 255), rgb(238, 238, 238), rgb(212, 212, 212), T.onAccent, nil end
            return T.accent, T.accent:Lerp(rgb(255, 255, 255), .1), T.accent:Lerp(rgb(0, 0, 0), .15), T.onAccent, nil
        end,
        secondary = function() return T.raised, T.raised:Lerp(T.text, .06), T.raised:Lerp(T.text, .02), T.text, T.line end,
        ghost = function() return T.surface, T.raised, T.surface, T.text, nil end,
        danger = function() return T.danger, T.danger:Lerp(rgb(255, 255, 255), .1), T.danger:Lerp(rgb(0, 0, 0), .15), rgb(255, 255, 255), nil end,
        success = function() return T.success, T.success:Lerp(rgb(255, 255, 255), .1), T.success:Lerp(rgb(0, 0, 0), .15), rgb(255, 255, 255), nil end,
        discord = function() return T.discord, T.discord:Lerp(rgb(255, 255, 255), .1), T.discord:Lerp(rgb(0, 0, 0), .15), rgb(255, 255, 255), nil end,
    }

     
    function UI.Button(o)
        local h = (o.size == "sm" and 32) or (o.size == "lg" and 48) or 40
        local base, hover, press, fg, border = VARIANTS[o.variant or "primary"]()
        local btn = new("TextButton", {
            Name = o.name or "Button", AutoButtonColor = false, Text = "", BorderSizePixel = 0,
            BackgroundColor3 = base,
            Size = o.full and UDim2.new(1, 0, 0, h) or UDim2.new(0, o.width or 0, 0, h),
            AutomaticSize = (o.full or o.width) and Enum.AutomaticSize.None or Enum.AutomaticSize.X,
            LayoutOrder = o.order or 0, Parent = o.parent,
        })
        UI.corner(btn, o.radius or T.radius)
        local grad
        local function syncGradient(variant)
            if isAccentVariant(variant) and T.accent2 then
                if not grad then grad = UI.gradient(btn, T.accent, T.accent2) end
            elseif grad then grad:Destroy(); grad = nil end
        end
        syncGradient(o.variant or "primary")
        local stroke = border and UI.stroke(btn, border) or nil
        UI.pad(btn, 0, (o.size == "sm") and 12 or 16)
        local inner = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 1, 0), Parent = btn })
        UI.list(inner, 8, true, Enum.HorizontalAlignment.Center)
        local iconSize = (o.size == "sm") and 14 or 16
        local icon
        if o.icon then icon = UI.Icon(o.icon, iconSize, fg, base, inner); icon.LayoutOrder = 1 end
        local label = UI.Text({ text = o.text or "", size = (o.size == "sm") and 13 or 14, weight = "medium",
            color = fg, width = "auto", wrap = false, order = 2, parent = inner })
        label.TextYAlignment = Enum.TextYAlignment.Center
        local iconR
        if o.iconRight then iconR = UI.Icon(o.iconRight, iconSize, fg, base, inner); iconR.LayoutOrder = 3 end
        if not (o.full or o.width) then
            inner.AutomaticSize = Enum.AutomaticSize.X; inner.Size = UDim2.new(0, 0, 1, 0)
        end
        local setDisabled, setColors = pressable(btn, base, hover, press)
        local api = { instance = btn, label = label, icon = icon }
        local busy = false
        local spinner
        function api.setText(t) label.Text = t end
        function api.setIcon(name)
            if icon then swapIcon(icon, name, fg) else icon = UI.Icon(name, iconSize, fg, base, inner); icon.LayoutOrder = 1 end
        end
        function api.setVariant(v)
            base, hover, press, fg, border = VARIANTS[v]()
            syncGradient(v)
            setColors(base, hover, press)
            tween(btn, .18, { BackgroundColor3 = base }); label.TextColor3 = fg
            if icon then recolorIcon(icon, fg) end
            if stroke then stroke.Transparency = border and 0 or 1 end
        end
        function api.setDisabled(v)
            setDisabled(v); btn.Active = not v
            tween(btn, .15, { BackgroundTransparency = v and .5 or 0 })
            label.TextTransparency = v and .4 or 0
        end
        function api.setLoading(v)
            busy = v
            api.setDisabled(v)
            if v and not spinner then
                spinner = UI.Spinner({ size = iconSize, color = fg, parent = inner }); spinner.instance.LayoutOrder = 0
                if icon then icon.Visible = false end
            elseif not v and spinner then
                spinner.destroy(); spinner = nil
                if icon then icon.Visible = true end
            end
        end
        function api.flash(t, ic, v, secs)
            local oldText, oldIcon = label.Text, nil
            label.Text = t
            if ic then
                if icon then swapIcon(icon, ic, fg) else api.setIcon(ic) end
            end
            if v then api.setVariant(v) end
            task.delay(secs or 1.6, function()
                if not btn.Parent then return end
                label.Text = oldText
                if v then api.setVariant(o.variant or "primary") end
                if ic and icon then if o.icon then swapIcon(icon, o.icon, fg) else icon:Destroy(); icon = nil end end
            end)
        end
        btn.MouseButton1Click:Connect(function()
            if busy or not btn.Active then return end
            if o.onClick then task.spawn(o.onClick, api) end
        end)
        return api
    end

     
    function UI.IconButton(o)
        local s = o.size or 36
        local base, hover, press, fg = VARIANTS[o.variant or "ghost"]()
        if o.variant == nil then base = T.surface; hover = T.raised; press = T.line; fg = T.muted end
        local iconGradient = isAccentVariant(o.variant) and T.accent2 and not o.transparent
        local btn = new("TextButton", {
            Name = o.name or "IconButton", AutoButtonColor = false, Text = "", BorderSizePixel = 0,
            BackgroundColor3 = base, BackgroundTransparency = o.transparent and 1 or 0,
            Size = UDim2.new(0, s, 0, s), LayoutOrder = o.order or 0, Parent = o.parent,
        })
        UI.corner(btn, o.radius or T.radius)
        if iconGradient then UI.gradient(btn, T.accent, T.accent2) end
        local icon = UI.Icon(o.icon, o.iconSize or math.floor(s * .44), o.color or fg, base, btn)
        icon.AnchorPoint = Vector2.new(.5, .5); icon.Position = UDim2.new(.5, 0, .5, 0)
        if o.transparent then
            btn.MouseEnter:Connect(function() tween(btn, .14, { BackgroundTransparency = 0, BackgroundColor3 = hover }); recolorIcon(icon, T.text) end)
            btn.MouseLeave:Connect(function() tween(btn, .18, { BackgroundTransparency = 1 }); recolorIcon(icon, o.color or fg) end)
            new("UIScale", { Parent = btn })
        else
            pressable(btn, base, hover, press)
        end
        btn.MouseButton1Click:Connect(function() if o.onClick then task.spawn(o.onClick) end end)
        return { instance = btn, icon = icon, setIcon = function(n, c) swapIcon(icon, n, c or o.color or fg) end }
    end

     
    function UI.Spinner(o)
        local s = o.size or 16
        local holder = new("Frame", { Name = "Spinner", BackgroundTransparency = 1, Size = UDim2.new(0, s, 0, s), Parent = o.parent })
        local r = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 1, 0), Parent = holder })
        UI.corner(r, 999)
        local st = new("UIStroke", { Color = o.color or T.accent, Thickness = math.max(2, math.floor(s / 8)), Parent = r })
        new("UIGradient", {
            Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(.75, 1), NumberSequenceKeypoint.new(1, 1) }),
            Parent = st,
        })
        local alive = true
        task.spawn(function()
            local rs = LPX.svc("RunService")
            while alive and holder.Parent do r.Rotation = (r.Rotation + 6) % 360; rs.RenderStepped:Wait() end
        end)
        return { instance = holder, destroy = function() alive = false; holder:Destroy() end }
    end

     
    function UI.Input(o)
        local h = o.height or 44
        local frame = new("Frame", {
            Name = o.name or "Input", BackgroundColor3 = T.surface, BorderSizePixel = 0,
            Size = UDim2.new(1, 0, 0, h), LayoutOrder = o.order or 0, Parent = o.parent,
        })
        UI.corner(frame)
        local stroke = UI.stroke(frame, T.line)
        local left = 14
        local icon
        if o.icon then
            icon = UI.Icon(o.icon, 16, T.faint, T.surface, frame)
            icon.AnchorPoint = Vector2.new(0, .5); icon.Position = UDim2.new(0, 14, .5, 0)
            left = 40
        end
        local rightPad = o.trailingWidth or 14
        local box = new("TextBox", {
            Name = "Field", BackgroundTransparency = 1, ClearTextOnFocus = false,
            Position = UDim2.new(0, left, 0, 0), Size = UDim2.new(1, -(left + rightPad), 1, 0),
            Text = o.text or "", PlaceholderText = o.placeholder or "", PlaceholderColor3 = T.faint,
            TextColor3 = T.text, TextSize = 14, TextXAlignment = Enum.TextXAlignment.Left,
            ClipsDescendants = true, Parent = frame,
        })
        local f = (o.mono and UI.F.mono) or UI.F.regular
        if f then pcall(function() box.FontFace = f end) end
        local trailing = new("Frame", {
            Name = "Trailing", BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, .5),
            Position = UDim2.new(1, -4, .5, 0), Size = UDim2.new(0, 0, 1, -8),
            AutomaticSize = Enum.AutomaticSize.X, Parent = frame,
        })
        UI.list(trailing, 4, true, Enum.HorizontalAlignment.Right)
        box.Focused:Connect(function()
            tween(stroke, .15, { Color = T.accent }); tween(frame, .15, { BackgroundColor3 = T.raised })
            if icon then recolorIcon(icon, T.muted) end
        end)
        box.FocusLost:Connect(function(enter)
            tween(stroke, .2, { Color = T.line }); tween(frame, .2, { BackgroundColor3 = T.surface })
            if icon then recolorIcon(icon, T.faint) end
            if enter and o.onSubmit then o.onSubmit(box.Text) end
        end)
        if o.onChange then box:GetPropertyChangedSignal("Text"):Connect(function() o.onChange(box.Text) end) end
        if o.keyHint then UI.Keycap({ text = o.keyHint, parent = trailing, order = 99 }) end
        local api = { instance = frame, box = box, trailing = trailing }
        function api.get() return (box.Text:gsub("^%s*(.-)%s*$", "%1")) end
        function api.set(t) box.Text = t end
        function api.setError(on)
            tween(stroke, .15, { Color = on and T.danger or T.line })
            if on then
                local p = frame.Position
                task.spawn(function()
                    for _, dx in ipairs({ 6, -5, 4, -2, 0 }) do
                        frame.Position = UDim2.new(p.X.Scale, p.X.Offset + dx, p.Y.Scale, p.Y.Offset); task.wait(.035)
                    end
                end)
            end
        end
        function api.fitTrailing()
            task.defer(function() box.Size = UDim2.new(1, -(left + trailing.AbsoluteSize.X + 10), 1, 0) end)
        end
        return api
    end

     
    function UI.CopyButton(o)
        local btn
        btn = UI.Button({ text = o.text or "Copy", icon = "copy", variant = "ghost", size = "sm", order = o.order, parent = o.parent,
            onClick = function()
                local ok = UI.copy(o.getText and o.getText() or o.value or "")
                btn.flash(ok and "Copied" or "Failed", ok and "check" or "x", nil, 1.4)
                if o.onCopy then o.onCopy(ok) end
            end })
        btn.instance.BackgroundTransparency = 1
        btn.label.TextColor3 = T.muted
        if btn.icon then recolorIcon(btn.icon, T.muted) end
        btn.instance.MouseEnter:Connect(function() btn.label.TextColor3 = T.text; if btn.icon then recolorIcon(btn.icon, T.text) end end)
        btn.instance.MouseLeave:Connect(function() btn.label.TextColor3 = T.muted; if btn.icon then recolorIcon(btn.icon, T.muted) end end)
        return btn
    end

     
    function UI.CodeBox(o)
        local frame = new("Frame", {
            Name = o.name or "CodeBox", BackgroundColor3 = T.inset, BorderSizePixel = 0,
            Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
            LayoutOrder = o.order or 0, Parent = o.parent,
        })
        UI.corner(frame, 12)
        UI.stroke(frame, T.line)
        UI.pad(frame, 16, 12, 16, 16)
        local copyText = o.copyText
        local top = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Parent = frame })
        UI.list(top, 8)
        if o.label then UI.Text({ text = o.label, size = 12, color = T.faint, order = 1, parent = top }) end
        local code = UI.Text({ text = o.code or "", size = o.codeSize or 14, mono = true, color = T.text:Lerp(T.bg, .15), order = 2, parent = top })
        code.Size = UDim2.new(1, -92, 0, 0)
        code.LineHeight = 1.35
        local cb = UI.CopyButton({ parent = frame, getText = function() return copyText or code.Text end })
        cb.instance.AnchorPoint = Vector2.new(1, 0); cb.instance.Position = UDim2.new(1, 4, 0, -6)
        local api = { instance = frame, code = code }
        function api.set(t, copy) code.Text = t; copyText = copy end
        return api
    end

     
    function UI.KeyValue(o)
        local f = new("Frame", { Name = "KeyValue", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = o.order or 0, Parent = o.parent })
        UI.list(f, 12)
        local labelW = o.labelWidth or 0.36
        local vals = {}
        for i, r in ipairs(o.rows or {}) do
            local row = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = i, Parent = f })
            local k = UI.Text({ text = r[1], size = 14, color = T.faint, parent = row }); k.Size = UDim2.new(labelW, -8, 0, 0)
            local v = UI.Text({ text = r[2], size = 14, color = T.text:Lerp(T.bg, .12), parent = row })
            v.Size = UDim2.new(1 - labelW, 0, 0, 0); v.Position = UDim2.new(labelW, 0, 0, 0)
            vals[r[1]] = v
        end
        return { instance = f, values = vals }
    end

     
    function UI.ListItem(o)
        local wrap = new("Frame", { Name = "ListItem", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = o.order or 0, Parent = o.parent })
        UI.list(wrap, 0)
        local head = new("TextButton", { Name = "Head", AutoButtonColor = false, Text = "", BackgroundColor3 = T.raised,
            BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 72), LayoutOrder = 1, Parent = wrap })
        UI.pad(head, 0, 20, 0, 20)
        local c = UI.toneColor(o.tone or "danger")
        local chip = new("Frame", { AnchorPoint = Vector2.new(0, .5), Position = UDim2.new(0, 0, .5, 0), Size = UDim2.new(0, 40, 0, 32),
            BackgroundColor3 = c, BackgroundTransparency = .86, BorderSizePixel = 0, Parent = head })
        UI.corner(chip, 8)
        local n = UI.Text({ text = tostring(o.count or 1), size = 14, weight = "medium", color = c, align = Enum.TextXAlignment.Center, parent = chip })
        n.Size = UDim2.new(1, 0, 1, 0); n.AutomaticSize = Enum.AutomaticSize.None; n.TextYAlignment = Enum.TextYAlignment.Center
        local col = new("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, .5), Position = UDim2.new(0, 56, .5, 0),
            Size = UDim2.new(1, -180, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Parent = head })
        UI.list(col, 4)
        local t = UI.Text({ text = o.title or "", size = 14, mono = true, wrap = false, order = 1, parent = col })
        t.TextTruncate = Enum.TextTruncate.AtEnd; t.AutomaticSize = Enum.AutomaticSize.None; t.Size = UDim2.new(1, 0, 0, 18)
        if o.meta then UI.Text({ text = o.meta, size = 13, color = T.faint, order = 2, parent = col }) end
        local right = new("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, .5), Position = UDim2.new(1, 0, .5, 0),
            Size = UDim2.new(0, 0, 0, 32), AutomaticSize = Enum.AutomaticSize.X, Parent = head })
        UI.list(right, 8, true, Enum.HorizontalAlignment.Right)
        UI.CopyButton({ order = 1, parent = right, value = o.copyText or o.title })
        local chev = UI.Icon("chevronRight", 16, T.faint, nil, right); chev.LayoutOrder = 2
        local body = new("Frame", { Name = "Body", BackgroundColor3 = T.bg, BorderSizePixel = 0,
            Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Visible = false, LayoutOrder = 2, Parent = wrap })
        UI.pad(body, 20, 20, 20, 20)
        UI.list(body, 16)
        if o.build then pcall(o.build, body) end
        local divider = UI.Divider({ parent = wrap, order = 3 })
        local topDivider = UI.Divider({ parent = wrap, order = 1 }); topDivider.Visible = false
        local open = false
        local function set(v)
            open = v; body.Visible = v; topDivider.Visible = v
            topDivider.LayoutOrder = 1; body.LayoutOrder = 2; head.LayoutOrder = 0
            swapIcon(chev, v and "chevronDown" or "chevronRight")
        end
        head.MouseEnter:Connect(function() tween(head, .15, { BackgroundTransparency = .5 }) end)
        head.MouseLeave:Connect(function() tween(head, .2, { BackgroundTransparency = 1 }) end)
        head.MouseButton1Click:Connect(function() set(not open) end)
        if o.expanded then set(true) end
        return { instance = wrap, body = body, divider = divider, setOpen = set }
    end

     
    function UI.List(o)
        local f = new("Frame", { Name = "List", BackgroundColor3 = T.surface, BorderSizePixel = 0, ClipsDescendants = true,
            Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = o.order or 0, Parent = o.parent })
        UI.corner(f, 20)
        UI.stroke(f, T.line)
        UI.list(f, 0)
        return f
    end

     
    local function toneColor(tone)
        return (tone == "accent" and T.accent) or (tone == "success" and T.success) or (tone == "warning" and T.warning)
            or (tone == "danger" and T.danger) or (tone == "discord" and T.discord) or T.muted
    end
    UI.toneColor = toneColor
    function UI.Dot(color, parent, size)
        local d = new("Frame", { Name = "Dot", BackgroundColor3 = color, BorderSizePixel = 0,
            Size = UDim2.new(0, size or 6, 0, size or 6), Parent = parent })
        UI.corner(d, 99)
        return d
    end
     
    function UI.Keycap(o)
        local k = new("Frame", { Name = "Keycap", BackgroundColor3 = T.raised, BorderSizePixel = 0,
            Size = UDim2.new(0, 0, 0, o.height or 24), AutomaticSize = Enum.AutomaticSize.X,
            LayoutOrder = o.order or 0, Parent = o.parent })
        UI.corner(k, 6)
        UI.stroke(k, T.lineStrong)
        new("Frame", { BackgroundColor3 = T.inset, BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 1),
            Position = UDim2.new(0, 2, 1, 0), Size = UDim2.new(1, -4, 0, 2), ZIndex = 0, Parent = k })
        UI.pad(k, 0, 8)
        local t = UI.Text({ text = o.text or "", size = o.size or 12, mono = true, color = T.muted, width = "auto", wrap = false, parent = k })
        t.TextYAlignment = Enum.TextYAlignment.Center
        t.AutomaticSize = Enum.AutomaticSize.X; t.Size = UDim2.new(0, 0, 1, 0)
        return k
    end
    function UI.Badge(o)
        local b = new("Frame", {
            Name = "Badge", BackgroundColor3 = T.surface, BorderSizePixel = 0,
            Size = UDim2.new(0, 0, 0, 24), AutomaticSize = Enum.AutomaticSize.X,
            LayoutOrder = o.order or 0, Parent = o.parent,
        })
        UI.corner(b, 6)
        UI.stroke(b, T.line)
        UI.pad(b, 0, 8)
        UI.list(b, 8, true)
        if o.tone and o.tone ~= "neutral" then UI.Dot(toneColor(o.tone), b).LayoutOrder = 1 end
        local t = UI.Text({ text = o.text, size = 12, color = T.muted, width = "auto", wrap = false, order = 2, parent = b })
        t.TextYAlignment = Enum.TextYAlignment.Center
        return b
    end

     
    function UI.Alert(o)
        local c = toneColor(o.tone or "accent")
        local f = new("Frame", {
            Name = "Alert", BackgroundColor3 = T.surface, BorderSizePixel = 0,
            Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
            LayoutOrder = o.order or 0, Parent = o.parent,
        })
        UI.corner(f, 12)
        UI.stroke(f, T.line)
        UI.pad(f, 12, 16, 12, 16)
        local dot = UI.Dot(c, f)
        dot.Position = UDim2.new(0, 0, 0, o.title and 7 or 6)
        local col = new("Frame", { BackgroundTransparency = 1, Position = UDim2.new(0, 20, 0, 0),
            Size = UDim2.new(1, -20, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Parent = f })
        UI.list(col, 4)
        if o.title then UI.Text({ text = o.title, size = 14, weight = "medium", order = 1, parent = col }) end
        local body = UI.Text({ text = o.text or "", size = 13, muted = true, order = 2, parent = col })
        local api = { instance = f, dot = dot }
        function api.set(t) body.Text = t end
        return api
    end

     
    function UI.Progress(o)
        local track = new("Frame", {
            Name = "Progress", BackgroundColor3 = T.raised, BorderSizePixel = 0,
            Size = UDim2.new(1, 0, 0, o.height or 6), LayoutOrder = o.order or 0, Parent = o.parent,
        })
        UI.corner(track, 99)
        local fillGradient = (o.tone or "accent") == "accent" and T.accent2
        local fill = new("Frame", { BackgroundColor3 = fillGradient and rgb(255, 255, 255) or toneColor(o.tone or "accent"), BorderSizePixel = 0,
            Size = UDim2.new(math.clamp(o.value or 0, 0, 1), 0, 1, 0), Parent = track })
        UI.corner(fill, 99)
        if fillGradient then UI.gradient(fill, T.accent, T.accent2, 0) end
        return { instance = track, fill = fill, set = function(v, t) tween(fill, t or .3, { Size = UDim2.new(math.clamp(v, 0, 1), 0, 1, 0) }, Enum.EasingStyle.Linear) end }
    end

    function UI.Divider(o)
        return new("Frame", { Name = "Divider", BackgroundColor3 = T.line, BorderSizePixel = 0,
            Size = UDim2.new(1, 0, 0, 1), LayoutOrder = (o and o.order) or 0, Parent = o and o.parent })
    end

     
    function UI.Toggle(o)
        local row = new("TextButton", { Name = "Toggle", AutoButtonColor = false, Text = "", BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, 28), LayoutOrder = o.order or 0, Parent = o.parent })
        local lbl = UI.Text({ text = o.label or "", size = 14, parent = row })
        lbl.Size = UDim2.new(1, -52, 1, 0); lbl.TextYAlignment = Enum.TextYAlignment.Center
        local track = new("Frame", { AnchorPoint = Vector2.new(1, .5), Position = UDim2.new(1, 0, .5, 0),
            Size = UDim2.new(0, 40, 0, 22), BorderSizePixel = 0, Parent = row })
        UI.corner(track, 99)
        local knob = new("Frame", { AnchorPoint = Vector2.new(0, .5), Size = UDim2.new(0, 16, 0, 16),
            BackgroundColor3 = rgb(255, 255, 255), BorderSizePixel = 0, Parent = track })
        UI.corner(knob, 99)
        local value = o.value and true or false
        local function render(anim)
            local t = anim and .2 or 0
            tween(track, t, { BackgroundColor3 = value and T.accent or T.lineStrong })
            tween(knob, t, { Position = UDim2.new(0, value and 21 or 3, .5, 0) })
        end
        render(false)
        row.MouseButton1Click:Connect(function() value = not value; render(true); if o.onChange then o.onChange(value) end end)
        return { instance = row, get = function() return value end, set = function(v) value = v; render(true) end }
    end

     
    function UI.Rating(o)
        local row = new("Frame", { Name = "Rating", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, o.size or 36),
            LayoutOrder = o.order or 0, Parent = o.parent })
        UI.list(row, 4, true, o.align or Enum.HorizontalAlignment.Center)
        local value, stars = o.value or 0, {}
        local function render(v)
            for i, s in ipairs(stars) do
                local on = i <= v
                recolorIcon(s.icon, on and T.text or T.lineStrong)
                tween(s.scale, .18, { Scale = on and 1 or .9 })
            end
        end
        for i = 1, (o.count or 5) do
            local b = new("TextButton", { Text = "", AutoButtonColor = false, BackgroundTransparency = 1,
                Size = UDim2.new(0, o.size or 36, 0, o.size or 36), LayoutOrder = i, Parent = row })
            local ic = UI.Icon("star", math.floor((o.size or 36) * .7), T.lineStrong, nil, b)
            ic.AnchorPoint = Vector2.new(.5, .5); ic.Position = UDim2.new(.5, 0, .5, 0)
            local sc = new("UIScale", { Scale = .9, Parent = ic })
            stars[i] = { icon = ic, scale = sc }
            b.MouseEnter:Connect(function() render(i) end)
            b.MouseLeave:Connect(function() render(value) end)
            b.MouseButton1Click:Connect(function() value = i; render(i); if o.onChange then o.onChange(i) end end)
        end
        render(value)
        return { instance = row, get = function() return value end }
    end

     
    function UI.Card(o)
        local f = new("Frame", { Name = o.name or "Card", BackgroundColor3 = o.color or T.surface, BorderSizePixel = 0,
            Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = o.order or 0, Parent = o.parent })
        UI.corner(f)
        UI.stroke(f, T.line)
        UI.pad(f, o.padding or 16)
        UI.list(f, o.gap or 10)
        if o.title then UI.Text({ text = o.title, size = 14, weight = "medium", order = -2, parent = f }) end
        if o.text then UI.Text({ text = o.text, size = 13, muted = true, order = -1, parent = f }) end
        return f
    end

    function UI.Row(o)
        local f = new("Frame", { Name = o.name or "Row", BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, o.height or 0), AutomaticSize = o.height and Enum.AutomaticSize.None or Enum.AutomaticSize.Y,
            LayoutOrder = o.order or 0, Parent = o.parent })
        local l = UI.list(f, o.gap or 8, true, o.align)
        if o.wrap then l.Wraps = true end
        return f
    end

     
    local function fadeTree(root, show, t)
        for _, obj in ipairs(root:GetDescendants()) do
            pcall(function()
                local st = LPX.st[obj]
                if not st then st = {}; LPX.st[obj] = st end
                if obj:IsA("TextLabel") or obj:IsA("TextButton") or obj:IsA("TextBox") then
                    if st.t == nil then st.t = obj.TextTransparency end
                    tween(obj, t, { TextTransparency = show and st.t or 1 })
                end
                if obj:IsA("GuiObject") then
                    if st.b == nil then st.b = obj.BackgroundTransparency end
                     
                     
                    if show then
                        if st.b < 1 then tween(obj, t, { BackgroundTransparency = st.b }) end
                    elseif obj.BackgroundTransparency < 1 then
                        tween(obj, t, { BackgroundTransparency = 1 })
                    end
                end
                if obj:IsA("ImageLabel") or obj:IsA("ImageButton") then
                    if st.i == nil then st.i = obj.ImageTransparency end
                    tween(obj, t, { ImageTransparency = show and st.i or 1 })
                end
                if obj:IsA("UIStroke") then
                    if st.t == nil then st.t = obj.Transparency end
                    tween(obj, t, { Transparency = show and st.t or 1 })
                end
            end)
        end
    end
    UI.fadeTree = fadeTree

     
     
     
    function UI.Modal(o)
        local gui = UI.Screen(o.name or "LPUIModal", o.order or 35, o.parentGui)
        local mobile = UI.isMobile()
        local backdrop = new("TextButton", { Name = "Backdrop", AutoButtonColor = false, Text = "", BorderSizePixel = 0,
            BackgroundColor3 = rgb(0, 0, 0), BackgroundTransparency = 1,
            Position = UDim2.new(0, -400, 0, -400), Size = UDim2.new(1, 800, 1, 800), Parent = gui })
        local width = o.width or 420
         
         
        local card = new("TextButton", {
            Name = "Card", BackgroundColor3 = cardFill(), BorderSizePixel = 0,
            Text = "", AutoButtonColor = false, Selectable = false,
            AnchorPoint = mobile and Vector2.new(.5, 1) or Vector2.new(.5, .5),
            Position = mobile and UDim2.new(.5, 0, 1, 40) or UDim2.new(.5, 0, .5, 12),
            Size = mobile and UDim2.new(1, -16, 0, 0) or UDim2.new(1, -32, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y, Active = true, Parent = gui,
        })
        new("UISizeConstraint", { MaxSize = Vector2.new(mobile and 640 or width, math.huge), Parent = card })
        UI.corner(card, T.radius + 8)
        paintCard(card)
        UI.stroke(card, T.line)
                UI.pad(card, 24, 24, 24, 24)
        UI.list(card, 20)

        local bannerHolder
        if o.banner and tostring(o.banner):match("^%d+$") then
             
             
            local bannerH = mobile and 120 or 150
            local slot = new("Frame", { Name = "Banner", BackgroundTransparency = 1,
                Size = UDim2.new(1, 0, 0, bannerH - 24), LayoutOrder = -1, Parent = card })
            local holder = new("Frame", { Name = "BannerImage", BackgroundTransparency = 1, ClipsDescendants = true,
                Position = UDim2.new(0, -24, 0, -24), Size = UDim2.new(1, 48, 0, bannerH), Parent = slot })
            bannerHolder = holder
            local layers = {}
            local function layer(offset, transparency, sizeAdd)
                local img = new("ImageLabel", { BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Crop,
                    Image = "rbxassetid://" .. o.banner, ImageTransparency = transparency,
                    AnchorPoint = Vector2.new(.5, .5), Position = UDim2.new(.5, offset.X, .5, offset.Y),
                    Size = UDim2.new(1, sizeAdd, 1, sizeAdd), Parent = holder })
                 
                 
                UI.corner(img, T.radius + 8)
                layers[#layers + 1] = img
                return img
            end
            local base = layer(Vector2.new(0, 0), 0, 0)
            new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({
                NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(.55, .15), NumberSequenceKeypoint.new(1, 1) }), Parent = base })
            for _, d in ipairs({ Vector2.new(-3, 2), Vector2.new(3, 2), Vector2.new(0, 4) }) do
                local copy = layer(d, .55, 10)
                new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({
                    NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(.45, 1), NumberSequenceKeypoint.new(.75, .35), NumberSequenceKeypoint.new(1, 1) }), Parent = copy })
            end
             
            task.spawn(function()
                local ok, objs = pcall(function() return game:GetObjects("rbxassetid://" .. o.banner) end)
                local d = ok and type(objs) == "table" and objs[1] or nil
                if d and typeof(d) == "Instance" and d:IsA("Decal") and d.Texture ~= "" then
                    for _, img in ipairs(layers) do pcall(function() img.Image = d.Texture end) end
                end
            end)
        end

        local header = new("Frame", { Name = "Header", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 0, Parent = card })
        local textLeft = 0
        local headIcon = o.icon or T.icon
        if headIcon then
            local ic = UI.Icon(headIcon, 18, o.iconTone and toneColor(o.iconTone) or (o.icon and (T.branded and T.accent or T.muted) or T.accent), nil, header)
            ic.Position = UDim2.new(0, 0, 0, 3)
            textLeft = 30
        end
        local actions = new("Frame", { Name = "Actions", BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0),
            Position = UDim2.new(1, 0, 0, 2), Size = UDim2.new(0, 0, 0, 36), AutomaticSize = Enum.AutomaticSize.X, Parent = header })
        UI.list(actions, 4, true, Enum.HorizontalAlignment.Right)
        if bannerHolder then
            actions.Parent = bannerHolder
            actions.Position = UDim2.new(1, -12, 0, 12)
            actions.ZIndex = 5
            actions.BackgroundColor3 = rgb(0, 0, 0)
            actions.BackgroundTransparency = .45
            UI.corner(actions, 18)
            UI.pad(actions, 0, 2, 0, 2)
        end
        local titles = new("Frame", { BackgroundTransparency = 1, Position = UDim2.new(0, textLeft, 0, 0),
            Size = UDim2.new(1, -textLeft - (bannerHolder and 0 or 90), 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Parent = header })
        UI.list(titles, 2)
        new("UISizeConstraint", { MinSize = Vector2.new(0, 24), Parent = titles })
        local titleLbl = UI.Text({ text = o.title or "", size = 17, weight = "medium", order = 1, parent = titles })
        local subLbl
        if o.subtitle then subLbl = UI.Text({ text = o.subtitle, size = 14, muted = true, order = 2, parent = titles }) end

        local body = new("Frame", { Name = "Body", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 1, Parent = card })
        UI.list(body, o.gap or 12)

        local api = { gui = gui, card = card, body = body, header = header, actions = actions, title = titleLbl, subtitle = subLbl, mobile = mobile }
        local closed = false
         
         
        function api.close(reason)
            if closed then return end
            closed = true
            pcall(function()
                for _, d in ipairs(card:GetDescendants()) do if d:IsA("TextBox") then d:ReleaseFocus() end end
            end)
            local exitTime = .2
            fadeTree(gui, false, exitTime)
            tween(card, exitTime, { Position = mobile and UDim2.new(.5, 0, 1, 24) or UDim2.new(.5, 0, .5, 8) })
            task.delay(exitTime + .04, function() pcall(function() gui:Destroy() end) end)
            if o.onClose then task.spawn(o.onClose, reason) end
        end
        function api.addAction(opts2)
            opts2.parent = actions; opts2.transparent = opts2.transparent ~= false; opts2.size = opts2.size or 34
            return UI.IconButton(opts2)
        end
        if o.dismissable ~= false then
            api.addAction({ icon = "x", name = "Close", order = 99, onClick = function() api.close("button") end })
        end
        function api.show()
            fadeTree(gui, false, 0)
            task.spawn(function()
                local t0 = os.clock()
                while not UI.fontsReady and os.clock() - t0 < 0.6 do task.wait() end
                tween(card, .32, { Position = mobile and UDim2.new(.5, 0, 1, -8) or UDim2.new(.5, 0, .5, 0) })
                fadeTree(gui, true, .25)
                backdrop.BackgroundTransparency = 1
                tween(backdrop, .25, { BackgroundTransparency = .4 })
            end)
        end
        function api.watchKeyboard(box)
            if not UIS.TouchEnabled then return end
            box.Focused:Connect(function()
                local cam = workspace.CurrentCamera
                local vy = cam and cam.ViewportSize.Y or 0
                if vy > 0 then tween(card, .2, { Position = mobile and UDim2.new(.5, 0, 0, math.floor(vy * .55)) or UDim2.new(.5, 0, 0, math.floor(math.max(vy * .32, card.AbsoluteSize.Y / 2 + 12))) }) end
            end)
            box.FocusLost:Connect(function()
                if not closed then tween(card, .2, { Position = mobile and UDim2.new(.5, 0, 1, -8) or UDim2.new(.5, 0, .5, 0) }) end
            end)
        end
        return api
    end

     
    local toastState = { gui = nil, stack = nil, entries = {}, serial = 0 }
    UI.toastLimit = 4
    local TOAST_ICON = { success = "success", danger = "error", warning = "alert", accent = "info", neutral = "bell", discord = "discord" }
    function UI.Toast(o)
        local parentGui = o.parentGui
        if not (toastState.gui and toastState.gui.Parent) then
            toastState.gui = UI.Screen(o.screenName or "LuaProtectConsoleNotifications", 25, parentGui)
            local mobile = UI.isMobile()
            toastState.stack = new("Frame", {
                Name = "NotificationStack", BackgroundTransparency = 1,
                AnchorPoint = mobile and Vector2.new(.5, 0) or Vector2.new(1, 1),
                Position = mobile and UDim2.new(.5, 0, 0, 8) or UDim2.new(1, -16, 1, -16),
                Size = mobile and UDim2.new(1, -16, 0, 0) or UDim2.new(0, 348, 0, 0),
                AutomaticSize = Enum.AutomaticSize.Y, Parent = toastState.gui,
            })
            local l = UI.list(toastState.stack, 0)
            l.VerticalAlignment = mobile and Enum.VerticalAlignment.Top or Enum.VerticalAlignment.Bottom
            toastState.mobile = mobile
        end
        while #toastState.entries >= UI.toastLimit do toastState.entries[1].dismiss(true) end
        toastState.serial = toastState.serial + 1
        local mobile = toastState.mobile
        local tone = o.tone or "accent"
        local c = toneColor(tone)
        local dur = o.duration or 4.5

         
         
        local GAP = 8
        local slot = new("Frame", { Name = "ToastSlot", BackgroundTransparency = 1, ClipsDescendants = false,
            Size = UDim2.new(1, 0, 0, 0), LayoutOrder = mobile and -toastState.serial or toastState.serial,
            Parent = toastState.stack })
        local card = new("Frame", { Name = "Toast", BackgroundColor3 = cardFill(), BorderSizePixel = 0,
            Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
            Position = mobile and UDim2.new(0, 0, 0, -16) or UDim2.new(0, 40, 0, 0), Parent = slot })
        UI.corner(card, T.radius + 2)
        paintCard(card)
        local cardStroke = UI.stroke(card, T.line)
        UI.pad(card, 14, 14, 18, 14)

        local tile = new("Frame", { Name = "IconTile", BackgroundColor3 = c, BackgroundTransparency = .88, BorderSizePixel = 0,
            Size = UDim2.new(0, 32, 0, 32), Parent = card })
        UI.corner(tile, 9)
        local ic = UI.Icon(o.icon or ((tone == "accent" or tone == "neutral") and T.icon) or TOAST_ICON[tone] or "info", 16, c, nil, tile)
        ic.AnchorPoint = Vector2.new(.5, .5); ic.Position = UDim2.new(.5, 0, .5, 0)

        local col = new("Frame", { BackgroundTransparency = 1, Position = UDim2.new(0, 44, 0, 0),
            Size = UDim2.new(1, -72, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Parent = card })
        UI.list(col, 2)
        new("UISizeConstraint", { MinSize = Vector2.new(0, 32), Parent = col })
        if o.title then UI.Text({ text = o.title, size = 14, weight = "medium", order = 1, parent = col }) end
        if o.text and o.text ~= "" then UI.Text({ text = o.text, size = 13, muted = true, order = 2, parent = col }) end
        local stackOpen = false
        local onStackToggle  
        if o.detail and o.detail ~= "" then
            local lines, shown = {}, 0
            for line in tostring(o.detail):gmatch("[^\n]+") do
                shown = shown + 1
                if shown <= 14 then lines[#lines + 1] = (line:gsub("^%s+", "")) end
            end
            if shown > 14 then lines[#lines + 1] = "... " .. (shown - 14) .. " more lines" end
            local stackBox = new("Frame", { Name = "StackTrace", BackgroundColor3 = T.inset, BorderSizePixel = 0,
                Size = UDim2.new(1, 28, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Visible = false,
                LayoutOrder = 5, Parent = col })
            UI.corner(stackBox, 10)
            UI.stroke(stackBox, T.line)
            UI.pad(stackBox, 8, 8, 12, 12)
            local head = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 28), Parent = stackBox })
            local cap = UI.Text({ text = "Stack trace", size = 12, color = T.faint, wrap = false, parent = head })
            cap.AutomaticSize = Enum.AutomaticSize.None; cap.Size = UDim2.new(1, -90, 1, 0); cap.TextYAlignment = Enum.TextYAlignment.Center
            local copy = UI.CopyButton({ parent = head, value = o.detail })
            copy.instance.AnchorPoint = Vector2.new(1, .5); copy.instance.Position = UDim2.new(1, 4, .5, 0)
            local scroller = new("ScrollingFrame", { BackgroundTransparency = 1, BorderSizePixel = 0,
                Position = UDim2.new(0, 0, 0, 32), Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
                CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.X,
                ScrollingDirection = Enum.ScrollingDirection.X, ScrollBarThickness = 3,
                ScrollBarImageColor3 = T.lineStrong, Parent = stackBox })
            local codeLabel = UI.Text({ text = table.concat(lines, "\n"), size = 11, mono = true, width = "auto", wrap = false,
                color = T.text:Lerp(T.bg, .2), parent = scroller })
            codeLabel.LineHeight = 1.4
            UI.pad(scroller, 0, 0, 6, 0)
            local toggle
            toggle = UI.Button({ text = "Show stack", icon = "chevronRight", variant = "ghost", size = "sm", order = 4, parent = col,
                onClick = function()
                    stackOpen = not stackOpen
                    stackBox.Visible = stackOpen
                    if onStackToggle then onStackToggle(stackOpen) end
                    toggle.setText(stackOpen and "Hide stack" or "Show stack")
                    toggle.setIcon(stackOpen and "chevronDown" or "chevronRight")
                end })
            toggle.instance.BackgroundTransparency = 1
            toggle.instance.Size = UDim2.new(0, 0, 0, 26)
            local tp = toggle.instance:FindFirstChildOfClass("UIPadding")
            if tp then tp.PaddingLeft = UDim.new(0, 0) end
            toggle.label.TextColor3 = T.muted
            if toggle.icon then recolorIcon(toggle.icon, T.muted) end
        end
        if o.action then
            local b = UI.Button({ text = o.action.text, size = "sm", variant = "secondary", order = 3, parent = col,
                onClick = function() o.action.onClick() end })
            b.instance.Size = UDim2.new(0, 0, 0, 28)
        end

        local track = new("Frame", { Name = "Progress", BackgroundColor3 = T.raised, BorderSizePixel = 0,
            AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, 12), Size = UDim2.new(1, 0, 0, 2), Parent = card })
        UI.corner(track, 99)
        local fill = new("Frame", { Name = "Fill", BackgroundColor3 = c, BorderSizePixel = 0,
            Size = UDim2.new(1, 0, 1, 0), Parent = track })
        UI.corner(fill, 99)

        local entry = { card = card, slot = slot }
        local closeBtn = UI.IconButton({ icon = "x", size = 24, transparent = true, parent = card,
            onClick = function() entry.dismiss() end })
        closeBtn.instance.AnchorPoint = Vector2.new(1, 0); closeBtn.instance.Position = UDim2.new(1, 4, 0, -2)

        local removed = false
        local fillTween
        onStackToggle = function(open)
            if not mobile then
                local extra = open and 172 or 0
                tween(card, .28, { Size = UDim2.new(1, extra, 0, 0), Position = UDim2.new(0, -extra, 0, 0) })
            end
            if not fillTween or removed then return end
            if open then fillTween:Pause() else fillTween:Play() end
        end
        local function fitSlot(t)
            local h = card.AbsoluteSize.Y + GAP
            if t and t > 0 then tween(slot, t, { Size = UDim2.new(1, 0, 0, h) }) else slot.Size = UDim2.new(1, 0, 0, h) end
        end
        card:GetPropertyChangedSignal("AbsoluteSize"):Connect(function() if not removed then fitSlot(0) end end)

        function entry.dismiss(immediate)
            if removed then return end
            removed = true
            for i, e in ipairs(toastState.entries) do if e == entry then table.remove(toastState.entries, i) break end end
            if fillTween then pcall(function() fillTween:Pause() end) end
            if immediate then slot:Destroy() return end
            fadeTree(card, false, .18)
            tween(cardStroke, .18, { Transparency = 1 })
            tween(card, .24, { BackgroundTransparency = 1,
                Position = mobile and UDim2.new(0, 0, 0, -16) or UDim2.new(0, 48, 0, 0) }, Enum.EasingStyle.Quart, Enum.EasingDirection.In)
            task.delay(.16, function() tween(slot, .26, { Size = UDim2.new(1, 0, 0, 0) }, Enum.EasingStyle.Quart, Enum.EasingDirection.InOut) end)
            task.delay(.46, function() pcall(function() slot:Destroy() end) end)
        end
        table.insert(toastState.entries, entry)

        fadeTree(card, false, 0); card.BackgroundTransparency = 1; cardStroke.Transparency = 1
        task.defer(function()
            if removed then return end
            fitSlot(.26)
            tween(card, .34, { Position = UDim2.new(0, 0, 0, 0), BackgroundTransparency = 0 })
            tween(cardStroke, .3, { Transparency = 0 })
            fadeTree(card, true, .26)
            if dur > 0 then
                fillTween = TS:Create(fill, TweenInfo.new(dur, Enum.EasingStyle.Linear), { Size = UDim2.new(0, 0, 1, 0) })
                fillTween:Play()
            end
        end)
        local paused, remaining, startedAt = false, dur, os.clock()
        card.MouseEnter:Connect(function()
            if removed or dur <= 0 or paused then return end
            paused = true
            remaining = math.max(0, remaining - (os.clock() - startedAt))
            if fillTween then fillTween:Pause() end
        end)
        card.MouseLeave:Connect(function()
            if removed or not paused then return end
            paused = false
            startedAt = os.clock()
            if fillTween then fillTween:Play() end
        end)
        if dur > 0 then
            task.spawn(function()
                while not removed do
                    task.wait(0.1)
                    if not paused and not stackOpen and os.clock() - startedAt >= remaining then entry.dismiss() break end
                end
            end)
        end
        return entry
    end

    return UI
end)
 
UIK = LPUI({
    bg = THEME_BG, text = THEME_TEXT, accent = THEME_ACCENT,
    bg2 = themeColor(THEME_X.bg2, nil), accent2 = themeColor(THEME_X.accent2, nil),
    success = themeColor(THEME_X.success, nil), warning = themeColor(THEME_X.warning, nil), danger = themeColor(THEME_X.danger, nil),
    angle = tonumber(THEME_X.angle), radius = tonumber(THEME_X.radius), icon = THEME_X.icon,
})

 
 
local function drawCloseGlyph(button)
    button.Text = ""
    for _, angle in ipairs({ 45, -45 }) do
        local bar = Instance.new("Frame")
        bar.AnchorPoint = Vector2.new(0.5, 0.5)
        bar.Position = UDim2.new(0.5, 0, 0.5, 0)
        bar.Size = UDim2.new(0, 12, 0, 2)
        bar.Rotation = angle
        bar.BackgroundColor3 = button.TextColor3
        bar.BorderSizePixel = 0
        bar.Parent = button
    end
end

local CHAT_ACCENT = THEME_ACCENT or UIK.T.accent

local function chatBuildPanel()
    if CHAT.panel and CHAT.panel.Parent then return CHAT.panel end
    local parentGui = getGuiParent()
    if not parentGui then return nil end
    cleanupExistingGui("LuaProtectOwnerChat")
    local T = UIK.T
    local mobile = UIK.isMobile()

    local screenGui = UIK.Screen("LuaProtectOwnerChat", 45, parentGui)
    local panel = UIK.new("Frame", {
        Name = "Panel", BackgroundColor3 = UIK.T.bg2 and Color3.new(1, 1, 1) or T.bg, BorderSizePixel = 0, Visible = false, Active = true,
        AnchorPoint = mobile and Vector2.new(.5, 1) or Vector2.new(1, 1),
        Position = mobile and UDim2.new(.5, 0, 1, -8) or UDim2.new(1, -16, 1, -16),
        Size = mobile and UDim2.new(1, -16, .7, 0) or UDim2.new(0, 360, 0, 460),
        Parent = screenGui,
    })
    UIK.new("UISizeConstraint", { MaxSize = Vector2.new(640, 560), Parent = panel })
    UIK.corner(panel, T.radius + 4)
    if T.bg2 then UIK.gradient(panel, T.bg, T.bg2) end
    UIK.stroke(panel, T.line)

    local header = UIK.new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 64), Parent = panel })
    UIK.pad(header, 0, 12, 0, 20)
    local title = UIK.Text({ text = tostring(label or "LuaProtect"), size = 15, weight = "medium", wrap = false, parent = header })
    title.Position = UDim2.new(0, 0, 0, 14); title.Size = UDim2.new(1, -48, 0, 18)
    title.AutomaticSize = Enum.AutomaticSize.None; title.TextTruncate = Enum.TextTruncate.AtEnd
    local subtitle = UIK.Text({ text = "Chat with the owner, kept for 7 days", size = 12, color = T.faint, parent = header })
    subtitle.Position = UDim2.new(0, 0, 0, 36); subtitle.Size = UDim2.new(1, -48, 0, 0)
    local closeBtn = UIK.IconButton({ icon = "x", transparent = true, size = 32, parent = header,
        onClick = function() pcall(function() CHAT.close() end) end })
    closeBtn.instance.AnchorPoint = Vector2.new(1, .5); closeBtn.instance.Position = UDim2.new(1, 0, .5, 0)
    UIK.Divider({ parent = panel }).Position = UDim2.new(0, 0, 0, 64)

    local scroller = UIK.new("ScrollingFrame", {
        Name = "Messages", BackgroundTransparency = 1, BorderSizePixel = 0,
        Position = UDim2.new(0, 0, 0, 65), Size = UDim2.new(1, 0, 1, -65 - 92),
        CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y,
        ScrollBarThickness = 3, ScrollBarImageColor3 = T.lineStrong, Parent = panel,
    })
    UIK.pad(scroller, 16, 16, 16, 16)
    local listLayout = UIK.list(scroller, 8)
    local emptyLabel = UIK.Text({ text = "No messages yet. The owner sees what you write here", size = 13,
        color = T.faint, align = Enum.TextXAlignment.Center, order = -1, parent = scroller })
    emptyLabel.Name = "Empty"

    local status = UIK.Text({ text = "", size = 12, color = T.faint, parent = panel })
    status.Name = "Status"
    status.AnchorPoint = Vector2.new(0, 1); status.Position = UDim2.new(0, 16, 1, -68); status.Size = UDim2.new(1, -32, 0, 0)
    local composer = UIK.new("Frame", { Name = "Composer", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 1),
        Position = UDim2.new(0, 0, 1, 0), Size = UDim2.new(1, 0, 0, 68), Parent = panel })
    UIK.pad(composer, 12, 12, 12, 12)
    local input
    local function submit()
        local text = tostring(input.box.Text or ""):gsub("^%s+", ""):gsub("%s+$", "")
        if text == "" then return end
        if not CHAT.send then
            status.TextColor3 = T.danger
            status.Text = "Not connected yet, try again in a moment"
            return
        end
        input.box.Text = ""
        status.TextColor3 = T.faint
        status.Text = "Sending"
        pcall(CHAT.send, text)
    end
    input = UIK.Input({ placeholder = "Message", height = 44, parent = composer, onSubmit = function() submit() end })
    UIK.IconButton({ icon = "send", variant = "primary", size = 36, parent = input.trailing, onClick = submit })
    input.fitTrailing()
    liftAboveKeyboard(panel, input.box, panel.Position)

    CHAT.gui = screenGui
    CHAT.panel = panel
    CHAT.scroller = scroller
    CHAT.layout = listLayout
    CHAT.empty = emptyLabel
    CHAT.input = input.box
    CHAT.status = status
    CHAT.colors = { panel = T.bg, option = T.raised, muted = T.faint, white = T.text, danger = T.danger }
    return panel
end

local function chatAddBubble(from, body, at, id)
    if not (CHAT.scroller and CHAT.scroller.Parent) then return end
    if id and CHAT.seen[id] then return end
    if id then CHAT.seen[id] = true end
    if CHAT.empty then CHAT.empty.Visible = false end
    local T = UIK.T
    local owner = from == "owner"
    local row = UIK.new("Frame", {
        Name = owner and "OwnerMessage" or "PlayerMessage", BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
        LayoutOrder = CHAT.messageSerial or 0, Parent = CHAT.scroller,
    })
    CHAT.messageSerial = (CHAT.messageSerial or 0) + 1
    local rowLayout = UIK.list(row, 0, true, owner and Enum.HorizontalAlignment.Left or Enum.HorizontalAlignment.Right)
    rowLayout.VerticalAlignment = Enum.VerticalAlignment.Top
    local bubble = UIK.Text({ text = tostring(body or ""), size = 14, width = "auto", color = owner and T.text or T.bg, parent = row })
    bubble.BackgroundTransparency = 0
    bubble.BackgroundColor3 = owner and T.raised or T.text
    bubble.LineHeight = 1.25
    UIK.new("UISizeConstraint", { MaxSize = Vector2.new(260, 2000), Parent = bubble })
    UIK.corner(bubble, 12)
    UIK.pad(bubble, 8, 12, 8, 12)
    return bubble
end

CHAT.scrollToBottom = function()
    task.defer(function()
        if not (CHAT.scroller and CHAT.layout) then return end
        pcall(function()
            CHAT.scroller.CanvasPosition = Vector2.new(0, math.max(0, CHAT.layout.AbsoluteContentSize.Y - CHAT.scroller.AbsoluteSize.Y))
        end)
    end)
end

CHAT.hideLauncherDot = function()
    if CHAT.launcherDot then CHAT.launcherDot.Visible = false end
end

CHAT.showLauncher = function()
    if CHAT.launcher and CHAT.launcher.Parent then return end
    local parentGui = getGuiParent()
    if not parentGui then return end
    cleanupExistingGui("LuaProtectChatLauncher")
    local T = UIK.T
    local screenGui = UIK.Screen("LuaProtectChatLauncher", 44, parentGui)
    local btn = UIK.Button({ text = "Chat", icon = "chat", variant = "secondary", parent = screenGui,
        onClick = function() pcall(function() CHAT.openPanel(true) end) end })
    btn.instance.Name = "Launcher"
    btn.instance.AnchorPoint = Vector2.new(1, 1)
    btn.instance.Position = UDim2.new(1, -16, 1, -16)
    local dot = UIK.Dot(CHAT_ACCENT, btn.instance, 8)
    dot.Name = "Unread"
    dot.AnchorPoint = Vector2.new(.5, .5)
    dot.Position = UDim2.new(1, 14, 0, 2)  
    dot.Visible = false
    UIK.stroke(dot, T.bg, 0, 2)
    CHAT.launcher = screenGui
    CHAT.launcherDot = dot
end

CHAT.resetMessages = function()
    CHAT.seen = {}
    if CHAT.scroller then
        for _, child in ipairs(CHAT.scroller:GetChildren()) do
            if child:IsA("Frame") then child:Destroy() end
        end
    end
    if CHAT.empty then CHAT.empty.Visible = true end
end

CHAT.renderHistory = function(messages)
    CHAT.resetMessages()
    if type(messages) == "table" then
        for _, message in ipairs(messages) do
            if type(message) == "table" then
                chatAddBubble(message.from or message.sender, message.body, message.at or message.createdAt, message.id)
            end
        end
    end
    CHAT.scrollToBottom()
end

CHAT.onOwnerMessage = function(parsed)
    if CHAT.showLauncher then pcall(CHAT.showLauncher) end
    if not CHAT.open then pcall(function() CHAT.openPanel(false) end) end
    chatAddBubble("owner", parsed.body, parsed.at, parsed.id)
    if not CHAT.open then
        if CHAT.launcherDot then CHAT.launcherDot.Visible = true end
    else
        CHAT.hideLauncherDot()
        CHAT.scrollToBottom()
    end
end

CHAT.onSendResult = function(ok, message, parsed)
    if ok then
        chatAddBubble("player", parsed.body, parsed.at, parsed.id)
        if CHAT.status then
            CHAT.status.TextColor3 = CHAT.colors and CHAT.colors.muted or Color3.fromRGB(150, 150, 162)
            CHAT.status.Text = ""
        end
        CHAT.scrollToBottom()
    elseif CHAT.status then
        CHAT.status.TextColor3 = CHAT.colors and CHAT.colors.danger or Color3.fromRGB(248, 113, 113)
        CHAT.status.Text = tostring(message or "Could not send your message")
    end
end

CHAT.close = function()
    CHAT.open = false
    if CHAT.input then pcall(function() CHAT.input:ReleaseFocus() end) end
    local panel = CHAT.panel
    if not panel then return end
    local rest = panel.Position
    UIK.fadeTree(panel, false, .2)
    UIK.tween(panel, .2, { Position = rest + UDim2.new(0, 0, 0, 8), BackgroundTransparency = 1 })
    task.delay(.24, function()
        if CHAT.open then return end
        panel.Visible = false
        panel.Position = rest
        UIK.fadeTree(panel, true, 0)
    end)
end

Feedback = {}

function Feedback.close()
    local m = Feedback.modal
    Feedback.modal = nil
    Feedback.gui = nil
    Feedback.hint = nil
    Feedback.sendBtn = nil
    Feedback.comment = nil
    Feedback.callback = nil
    Feedback.busy = false
    Feedback.isOpen = false
    if m then pcall(m.close, "code") end
end

function Feedback.onResult(res)
    if type(res) ~= "table" then return end
    Feedback.busy = false
    local ok = res.ok == true
    local btn = Feedback.sendBtn
    if btn then pcall(btn.setLoading, false) end
    if ok then
        if btn then pcall(btn.flash, "Sent", "check", nil, 1.4) end
        if Feedback.hint then Feedback.hint.Text = "Thanks, your review was saved" end
        task.delay(1.4, function() pcall(Feedback.close) end)
    elseif Feedback.hint then
        Feedback.hint.TextColor3 = UIK.T.danger
        Feedback.hint.Text = tostring(res.message or "Could not send your review")
    end
    local callback = Feedback.callback
    Feedback.callback = nil
    if callback then pcall(callback, ok, res) end
end

 
 
function Feedback.onOfferResult(res)
    local queued = Feedback.queued
    Feedback.queued = nil
    if type(res) ~= "table" or res.allowed ~= true then
        Feedback.offerDenied = true
        Feedback.offerMessage = type(res) == "table" and res.message or nil
        return
    end
    Feedback.offerDenied = false
    if queued then pcall(Feedback.show, queued, true) end
end

function Feedback.show(opts, skipOfferCheck)
    opts = type(opts) == "table" and opts or {}
    if not skipOfferCheck and Feedback.requestOffer then
        if Feedback.offerDenied then return false, Feedback.offerMessage end
        if Feedback.queued then return true end
        Feedback.queued = opts
        local ok = pcall(Feedback.requestOffer)
        if not ok then
            Feedback.queued = nil
        else
             
             
            task.delay(6, function()
                if Feedback.queued == opts then
                    Feedback.queued = nil
                    pcall(Feedback.show, opts, true)
                end
            end)
            return true
        end
    end
    local parentGui = getGuiParent()
    if not parentGui then return false, "no GUI available" end
    if Feedback.isOpen then pcall(Feedback.close) end
    cleanupExistingGui("LuaProtectFeedback")

    local m = UIK.Modal({
        name = "LuaProtectFeedback", order = 36, parentGui = parentGui, icon = "star",
        title = tostring(opts.title or ((SCRIPT_NAME ~= "" and SCRIPT_NAME) or "Rate this script")),
        subtitle = tostring(opts.message or "Only the developer sees your review"),
        onClose = function(reason) if reason ~= "code" then pcall(Feedback.close) end end,
    })
    Feedback.modal = m
    Feedback.gui = m.gui
    Feedback.rating = 0
    Feedback.busy = false
    Feedback.isOpen = true

    UIK.Rating({ value = 0, size = 36, order = 1, parent = m.body, align = Enum.HorizontalAlignment.Left,
        onChange = function(v)
            Feedback.rating = v
            if Feedback.hint then Feedback.hint.Text = "" end
        end })
    local comment = UIK.Input({ placeholder = tostring(opts.placeholder or "Anything to add (optional)"), icon = "chat", order = 2, parent = m.body })
    m.watchKeyboard(comment.box)
    Feedback.comment = comment.box
    local hint = UIK.Text({ text = "", size = 13, color = UIK.T.faint, order = 5, parent = m.body })
    Feedback.hint = hint

    Feedback.callback = type(opts.callback) == "function" and opts.callback or nil
    local serial = (Feedback.serial or 0) + 1
    Feedback.serial = serial

    local sendBtn
    sendBtn = UIK.Button({ text = "Send review", full = true, order = 3, parent = m.body, onClick = function()
        if Feedback.busy then return end
        hint.TextColor3 = UIK.T.faint
        if (Feedback.rating or 0) < 1 then hint.Text = "Pick a star rating first" return end
        if not Feedback.send then hint.Text = "You are not connected right now" return end
        Feedback.busy = true
        sendBtn.setLoading(true)
        hint.Text = ""
        local sent = pcall(Feedback.send, Feedback.rating, comment.box.Text)
        if not sent then
            Feedback.busy = false
            sendBtn.setLoading(false)
            hint.Text = "Could not send that, try again"
            return
        end
        task.delay(12, function()
            if Feedback.busy and Feedback.serial == serial then
                Feedback.busy = false
                if Feedback.sendBtn then pcall(Feedback.sendBtn.setLoading, false) end
                if Feedback.hint then Feedback.hint.Text = "No answer from the server, try again" end
            end
        end)
    end })
    Feedback.sendBtn = sendBtn
    UIK.Button({ text = "Maybe later", variant = "ghost", full = true, order = 4, parent = m.body,
        onClick = function() pcall(Feedback.close) end })
    m.show()
    return true
end

function Feedback.Request(self, options)
    if self ~= Feedback then options = self end
    return Feedback.show(options)
end
Feedback.request = Feedback.Request
Feedback.Open = Feedback.Request

CHAT.openPanel = function(focus)
    local panel = chatBuildPanel()
    if not panel then return end
    CHAT.open = true
    panel.Visible = true
    panel.BackgroundTransparency = 0.4
    UIK.tween(panel, 0.18, { BackgroundTransparency = 0 })
    if CHAT.status then CHAT.status.Text = "" end
    CHAT.hideLauncherDot()
    if not CHAT.historyRequested and CHAT.requestHistory then
        CHAT.historyRequested = true
        pcall(CHAT.requestHistory)
    end
    if focus and CHAT.input then
        pcall(function() CHAT.input:CaptureFocus() end)
    end
    CHAT.scrollToBottom()
end

local CONSOLE_TOAST_LIMIT = 4
local CONSOLE_TOAST_WIDTH = 340
local CONSOLE_TOAST_HEIGHT = 68
local CONSOLE_TOAST_MAX_TEXT = 1000
local consoleToastSerial = 0
local consoleToastEntries = {}
local recentConsoleOutput = {}


local consoleOutputStyle = (function(level)
    if level == "error" then
        return {
            title = (label ~= "" and label ~= "Luaprotect" and label) or "LuaProtect Error",
            accent = Color3.fromRGB(239, 68, 68),
            icon = "rbxassetid://10747384394",
            duration = 8
        }
    elseif level == "warning" then
        return {
            title = (label ~= "" and label ~= "Luaprotect" and label) or "Warning",
            accent = Color3.fromRGB(245, 158, 11),
            icon = "rbxassetid://10709753149",
            duration = 8
        }
    elseif level == "success" then
        return {
            title = (label ~= "" and label ~= "Luaprotect" and label) or "LuaProtect",
            accent = Color3.fromRGB(16, 185, 129),
            icon = "rbxassetid://10709790644",
            duration = 6
        }
    end
    return {
        title = (label ~= "" and label ~= "Luaprotect" and label) or "LuaProtect",
        accent = THEME_ACCENT or Color3.fromRGB(59, 130, 246),
        icon = "rbxassetid://10709752996",
        duration = 6
    }
end)

local trimConsoleOutput = (function(value)
    local text = tostring(value or ""):gsub("\r", ""):gsub("^%s+", ""):gsub("%s+$", "")
    if #text > CONSOLE_TOAST_MAX_TEXT then
        text = text:sub(1, CONSOLE_TOAST_MAX_TEXT - 3) .. "..."
    end
    return text
end)

local isConsoleError = (function(value)
    local text = string.lower(tostring(value or ""))
    local errorMarkers = {
        "error", "failed", "failure", "could not", "cannot", "invalid key",
        "banned", "refused", "rate limited", "superseded",
    }
    for _, marker in ipairs(errorMarkers) do
        if text:find(marker, 1, true) then return true end
    end
    return false
end)

local isConsoleSuccess = (function(value)
    local text = string.lower(tostring(value or ""))
    local successMarkers = {
        "connected", "authenticated", "success", "securely", "authorized", "loaded"
    }
    for _, marker in ipairs(successMarkers) do
        if text:find(marker, 1, true) then return true end
    end
    return false
end)

local removeConsoleToast = (function(entry, immediate)
    if not entry or entry.removed then return end
    entry.removed = true
    for index, activeEntry in ipairs(consoleToastEntries) do
        if activeEntry == entry then
            table.remove(consoleToastEntries, index)
            break
        end
    end
    if not entry.card or not entry.card.Parent then return end
    if immediate then
        entry.card:Destroy()
        return
    end
    local fadeInfo = TweenInfo.new(0.2, Enum.EasingStyle.Quart, Enum.EasingDirection.In)
    pcall(function()
        TweenService:Create(entry.card, fadeInfo, { BackgroundTransparency = 1, Position = UDim2.new(0, 24, 0, 0) }):Play()
        if entry.stroke then TweenService:Create(entry.stroke, fadeInfo, { Transparency = 1 }):Play() end
        if entry.iconFrame then TweenService:Create(entry.iconFrame, fadeInfo, { BackgroundTransparency = 1 }):Play() end
        if entry.iconImg then TweenService:Create(entry.iconImg, fadeInfo, { ImageTransparency = 1 }):Play() end
        TweenService:Create(entry.title, fadeInfo, { TextTransparency = 1 }):Play()
        local messageTween = TweenService:Create(entry.message, fadeInfo, { TextTransparency = 1 })
        messageTween:Play()
        messageTween.Completed:Connect(function()
            if entry.card then entry.card:Destroy() end
        end)
    end)
end)

local DISABLE_NOTIFICATIONS = (_CFG.DISABLE_NOTIFICATIONS ~= nil and tonumber(_CFG.DISABLE_NOTIFICATIONS) == 1) or ({{DISABLE_NOTIFICATIONS}} == 1)

local showConsoleNotification = (function(level, message)
    if DISABLE_NOTIFICATIONS and level ~= "error" then return end
    local plainText = trimConsoleOutput(message)
    local drawn = pcall(function()
        local text = trimConsoleOutput(message)
        if text == "" then return end
        local now = tick()
        local outputKey = tostring(level) .. ":" .. text
        if recentConsoleOutput[outputKey] and now - recentConsoleOutput[outputKey] < 1.5 then return end
        recentConsoleOutput[outputKey] = now
        for key, timestamp in pairs(recentConsoleOutput) do
            if now - timestamp > 8 then recentConsoleOutput[key] = nil end
        end
        local parentGui = getGuiParent()
        if not parentGui then error("no gui parent") end
        local style = consoleOutputStyle(level)
        UIK.toastLimit = CONSOLE_TOAST_LIMIT
        local detail
        if level == "error" then
            local first, rest = text:match("^([^\n]*)\n(.+)$")
            if first then text, detail = first, rest end
        end
        UIK.Toast({
            tone = (level == "error" and "danger") or (level == "warning" and "warning") or (level == "success" and "success") or "accent",
            title = style.title, text = text, detail = detail, parentGui = parentGui,
            duration = detail and math.max(style.duration, 12) or style.duration,
        })
    end)
     
     
    if not drawn and plainText ~= "" then
        pcall(function()
            LPX.svc("StarterGui"):SetCore("SendNotification", {
                Title = level == "error" and "LuaProtect error" or "LuaProtect",
                Text = plainText:sub(1, 240), Duration = 12,
            })
        end)
    end
end)

local function runnerWarn(message, forceError)
    local text = tostring(message or "")
    warn("[" .. label .. "] " .. text)
    local level = (forceError or isConsoleError(text)) and "error" or "warning"
    showConsoleNotification(level, text)
end
local waitWithCountdown
local linkPanel = nil
local DISCORD_BLURPLE = THEME_ACCENT or Color3.fromRGB(88, 101, 242)

local formatLinkCode = (function(code)
    code = tostring(code or "")
    if #code == 6 then return code:sub(1, 3) .. " " .. code:sub(4, 6) end
    return code
end)

local hideDiscordLinkPanel = (function(linked)
    local panel = linkPanel
    if not panel then return end
    linkPanel = nil
    panel.closed = true
    task.spawn(function()
        if linked then
            pcall(function()
                panel.modal.title.Text = "Discord linked"
                panel.message.Text = "Starting the script"
                panel.timer.Text = ""
                if panel.codeBox then panel.codeBox.set("Done") end
                if panel.submitBtn then panel.submitBtn.setLoading(false); panel.submitBtn.flash("Linked", "check", nil, 2) end
            end)
            task.wait(1.2)
        end
        pcall(panel.modal.close, "code")
    end)
end)

local showDiscordLinkPanel = (function(info, sendEvent)
    local enterMode = info and info.mode == "discord"
    local function requestNewCode() sendEvent({ event = "link_code_refresh" }) end
    local code = tostring(info and info.code or "")
    local expiresAt = os.clock() + (tonumber(info and info.expiresIn) or 300)
    local servers = {}
    if info and type(info.servers) == "table" then
        for _, name in ipairs(info.servers) do table.insert(servers, tostring(name)) end
    end
    if #servers == 0 and info and info.server then table.insert(servers, tostring(info.server)) end
    local whereText
    if #servers == 1 then
        whereText = "Use /link with this code in the " .. servers[1] .. " Discord server."
    elseif #servers > 1 then
        local last = table.remove(servers)
        whereText = "Use /link with this code in any of these Discord servers: " .. table.concat(servers, ", ") .. " or " .. last .. "."
    else
        whereText = "Use /link with this code in the script's Discord server."
    end
    if enterMode then
        whereText = whereText:gsub("^Use /link with this code in", "Run /link in"):gsub("%.$", "") .. ", then enter the code it gives you here."
    end

    if linkPanel and linkPanel.modal and linkPanel.modal.gui.Parent then
        linkPanel.message.Text = whereText
        if linkPanel.enterMode then return end
        linkPanel.code = code
        linkPanel.expiresAt = expiresAt
        linkPanel.refreshing = false
        if linkPanel.codeBox then linkPanel.codeBox.set(formatLinkCode(code), code) end
        return
    end

    pcall(function()
        local parentGui = getGuiParent()
        if not parentGui then return end
        cleanupExistingGui("LuaProtectDiscordLink")
        local m = UIK.Modal({
            name = "LuaProtectDiscordLink", order = 30, parentGui = parentGui, icon = "link",
            onClose = function(reason)
                if reason ~= "code" and linkPanel then
                    linkPanel.closed = true
                    linkPanel = nil
                end
            end,
            title = "Link your Discord to play", subtitle = (SCRIPT_NAME ~= "" and SCRIPT_NAME) or nil,
        })
        local panel = { modal = m, code = code, expiresAt = expiresAt, refreshing = false, closed = false, enterMode = enterMode }
        linkPanel = panel
        panel.message = UIK.Text({ text = whereText, size = 14, muted = true, order = 1, parent = m.body })
        panel.timer = UIK.Text({ text = "", size = 13, color = UIK.T.faint, order = 5, parent = m.body })

        if enterMode then
            local input, btn
            local function submit()
                local entered = tostring(input.box.Text or ""):gsub("%s+", "")
                if not entered:match("^%d%d%d%d%d%d$") then
                    panel.timer.Text = "Enter the 6-digit code from /link"
                    input.setError(true)
                    task.delay(1, function() pcall(input.setError, false) end)
                    return
                end
                btn.setLoading(true)
                panel.timer.Text = "Checking the code"
                sendEvent({ event = "link_code_submit", code = entered })
            end
            input = UIK.Input({ placeholder = "000 000", icon = "key", mono = true, order = 2, parent = m.body,
                onSubmit = function() submit() end })
            m.watchKeyboard(input.box)
            btn = UIK.Button({ text = "Link account", iconRight = "arrowRight", full = true, order = 3, parent = m.body,
                onClick = function() submit() end })
            panel.submitBtn = btn
        else
            panel.codeBox = UIK.CodeBox({ label = "Link code", code = formatLinkCode(code), copyText = code, codeSize = 24, order = 2, parent = m.body })
        end

        local invite = info and info.invite and tostring(info.invite) or nil
        if invite and invite ~= "" then
            UIK.Button({ text = "Join the server", icon = "discord", variant = "secondary", full = true, order = 4, parent = m.body,
                onClick = function(b)
                    local copied = UIK.copy(invite)
                    UIK.open(invite)
                    b.flash(copied and "Invite copied" or "Opened", "check", nil, 1.5)
                end })
        end
        m.show()

        if not enterMode then task.spawn(function()
            while not panel.closed and m.gui.Parent do
                local left = math.max(0, math.floor(panel.expiresAt - os.clock()))
                if left > 0 then
                    panel.timer.Text = string.format("Code expires in %d:%02d", math.floor(left / 60), left % 60)
                elseif not panel.refreshing then
                    panel.refreshing = true
                    panel.timer.Text = "Code expired, getting a new one"
                    pcall(requestNewCode)
                end
                task.wait(1)
            end
        end) end
    end)
end)

local showDiscordLinkError = (function(message)
    local panel = linkPanel
    if not panel or not panel.enterMode then return end
    pcall(function()
        panel.timer.Text = tostring(message or "That code didn't work")
        if panel.submitBtn then panel.submitBtn.setLoading(false) end
    end)
end)
local function runnerPrint(message)
    local text = tostring(message or "")
    print("[" .. label .. "] " .. text)
    local level = isConsoleSuccess(text) and "success" or "info"
    showConsoleNotification(level, text)
end
local LP_RUNNER_T0 = os.clock()
local function inStartGrace() return (os.clock() - LP_RUNNER_T0) < 20 end
local function runnerQuiet(message)
    local text = tostring(message or "")
    if text == "" then return end
    if isConsoleError(text) then warn("[" .. label .. "] " .. text) end
    showConsoleNotification(isConsoleError(text) and "error" or "warning", text)
end
local function runnerLog(message)
    local text = tostring(message or "")
    if text ~= "" then warn("[" .. label .. "] " .. text) end
end
local sha256, FK, decryptXORNative, LP_BIND = assert(LP_COMPILE([==[
-- This file was obfuscated with Centurion 26.5 | https://centurion.best

return select(1,function(F,m,v,Q,C,W,o,j,f,SQ,IX,A,h,Y,L,Z,X,N,l,s,T,O,Mt,n,J,K,a,_l,g,u,Ko,E,MF,k,jC,I,p,M,R,y,w,b,U,S,t,z,h_,nl,iS,V,i,Nc,P,r,e,G,cM,OC,xE,H,EJ,q,nt,B,c,x,d,D,Mg,Ce,_,...)while true do if f<210 then if f>=57 then if 175>f then f,H=210;else f,n=31,X(r(d))end;else if f<31 then return n(y,Q,i,c,w,Mg,U,E,p,h,A,Z,_l,B,u,O,l,K,R,EJ,Nc,j,h_,iS,e,Ko,t,r,o,F,b,C,T,q,_,G,xE,MF,a,N,g,Ce,W,V,P,cM,z,jC,M,OC,I,s,nl,D,J,x,SQ,m,k,Mt,v,L,Y,nt,IX,...)else f,d=6;end;end;elseif 236<=f then f,d=57,i(H,B,u,O,t,b,J,m)else if 210~=f then f,H=236,Q(S,E,p,u,F,b,P,I)else f,S=175;end;end;end;end)(buffer.writeu32,table.move,tonumber,function(V,R,O,z,s,n,Y,w,Q,F,j,J,r,P,L,g,k,S,W,N,Z,e)V=w(V,5)F=#V;Q,j,S,P,L,g,k=z(F-(F+4)//5),0,{},29,85,84,11;for T=32,126 do S[T]=(T-33-P%L)*k%L;end;for o=1,F,5 do r,W,N,Z,e=Y(V,o,o+4)if e then J=(((S[r]*L+S[Z])*L+S[W])*L+S[N])*L+S[e]s(Q,j,R(J))else J=(((S[r]*L+S[W])*L+(S[N]or g))*L+(S[Z]or g))*L+g;for q=0,F-o-1 do n(Q,j+q,O(J,24-q*8,8))end;end;j+=4;end;return Q;end,coroutine.resume,select,buffer.writef64,buffer.readi32,224,table.insert,xpcall,bit32.lshift,bit32.lrotate,type,tostring,bit32.rrotate,loadstring,next,buffer.fromstring,string.upper,coroutine.running,buffer.fill,task.defer,nil,table.create,buffer.len,math.exp,bit32.rshift,pcall,buffer.create,buffer.readu32,bit32.byteswap,getmetatable,table.remove,string.gsub,string.sub,bit32.extract,string.match,buffer.readf32,[=[CTN|gJp.IK:[]AKMM]Ac>]UF:<n;FKl.>Q]H12X\8-=Uo4j*HY-L@(WN4r(_,@HZp@;.f96/UJMN;Ook5DZ/mC&W#!XCD.#k'<JZC(#r:.`X7Yd92p:jHuC:QdcE:1L%>p7m4jKf?]do+G\:!j,Xb!D2X]FIf/.\]4;j9^TSKJuXm8:@C>8JB'<di"5S;J@9[*ie_NliASS\JM"<EQNRSqJ5)<OiXZN%mM[+P3n-,t3Z4F$ihWSeSUu!B34kKuaifkF+Vpu$iC*SWu%ah>Y#B_76'V(B"<`$:X_MZp.5F!g+Z$cmRm@g76$B??J@,[mi"$2gKb?Bu:!012XoKlCBY,+RXoKlCBh#+8+bd^liX*4rJX<c#d&].+7bEBMFdZT'ark2HprFbH*;(%jBSW#A]aP7n2e>=tWqOr=+'5cK:3;6`uDg%h`;JsRE`+;\+Qfcn!9%NY:TrH<adAgH3q2XG3C'K9QklCFo:D7/37io)6,,um`;JsRE-L$5J5kBEJ]R(Z64X^"Rj*>@9LTV<6:%^WicdA(i+MX'KY9]54!9;l7l<#MA#67Ka)e$,>SH(oJ#c\[>eJ>H'=b[&Y#B_76Tr?0+Z\p/+?V_f3NXXlm:9\CQklCFo:i7u+DfQ]TNuf%K-sqE+O1c>i+GS(6<-?gR'+CCQ#7K(:+'HEF'6/CdqfMi4h(R&eLIG:+'a^6J5O<DJi)I_W`"[di?qN5oS$,[>0I#DJ:Xm+Jk/XfiheNki<8'biDq/*X_MZp.%l!Yr.;nX:*=C<i>M`sBD'QPaQWkl3ptKPp20>:ETSg>#FJWe6q(^!iskKq+^VOJ*9bpViMaVs6aW?GJ(q[/+#Ld)#8N3TR.K>sYHJr"i,@WVYb<mI]9o3;!XoNnJJK7g++IS'XoKlCB>Z9,JAj6u*9bpV]_BnDr$'qr3?0XIXoKlCB>c9p!nnXK9_26@XoKlCBbO*O:ML\>:TSHlBq!t(i8G`^3nQK0iIESTm:o\d"S2$@oS$,Di&%AUic6:kYW>Ph6Tb?'#eS!L#,#/f*9bpV3tdo<3qBK:Fet/QdO_&N;YY7ER\5',Y:a@HWNYr?J8'%]Y?B_BVi2fPW`JVi+%t?b+d$hCBe]5Y3V%Ft'@%*&afAfL%uY[;#`d^;#M1WBi!rA4i=!Xb>Hf#,Jk$IBBZ)"+YGVHMi6:SWEL410iQ9j@6RM^8YZ3)%+i(WDa<Gsi6W\u&i3,N]iI"T"3N_KViJfSQYHRrA3ZCO5Rn`LEl)<.5Nn@R[uU.:H$IIns$GSnsI.l7Xbe^G)u?)YHKUC/Qju4X^K&43A1p!D0r^:3+#in)8Ya\_\6L`^23jBK)9L^V#.,T&/3_%KWB_&,VY4*@iJ=NI&JHbNQ,+7[]6a4/E3(7osi8>S13*?FEoS$,-JBO<U:>;P#Y.a2Z:MaXpY!!D7]=EhkiNLj_Rkr",MX/>/GB\+&!@9RgC'lX/!qE;Msi0FF!3d;hs:7O-!L&L-:I]\`!KHLk!+8;(i4.5!<HM?H\QA.*CQ!JO!UV-6!@9RgC'lX/!qE;Msi0FF!3d;hs:7O-!qE;Msi0FF!ah;O!",$m.H`ccirHN8<_0aC<T3Po*1#hcsp'\=lQ8Tk'+a4C3LsYEZNLBYR'L@>;8Xd'S8udOb'^CI$I8TqA/Eq;>uL%t;#L)nSN6.Ajchn(1g]acC`TB6Ya\_=69ouci+8SLXoKlCBnk+-3#\]roTQ*h3nLF'i>\`.in\SIo:\I#3p?bjYM,)>+ba^c3<*FE:1kP+Yn\bYq8UrsRl3hA:]I2%ZYW]I:jHuCYSu>eh-kS17nC+94rXJT,)b5+:ld:8IMQY(!,CXtKFu]lgT2JJ>^;<Oo.RuDp=U+K=5b^B&Zt.9H!'tEB)WC6]AP"V,\`I."T/G6dmJK+bpiDdM14V\3qcn1s6hJcZNStrjPBL[JkW-t0%T/m&d]<3Fk@/i!5g)1VFb%0+6L-aj!.-]2&=qtl8qbB'qQB(30>kEh+BYtV]4%(g!3:MYfXL0arGS(?4VR^Q"!'!%!mf:oc:58c[e;`Ef!SkGGbL7n*A@2-cD1(@@Jk6Y<E0Pe;t4Z)IjBXoEgosGtEL!0:4FRKT%#Ko=%38:/dc@f4D,;p`(nM$d!8oJ$MFsJuEL/Ef!0+Q-ggX1)Fq?9A2P3;.lb8qJ):n?lNs#"TOigmZH,$F[ha0$]L`F3&mMgL_cC'5]^HZ"Bnj\Su2)=Ii?i7o^GiRc"CA8H*;$oopj^&]_[XNPRk"_^OZ=E>\(HL-[COi[hXufuS?YIsfATd.&DS`Pa[a%sDK])8!jSjKN#;e'cG<Tf&_S[,*Mc/I!hosgP7%6+0+nk!@iHf\_0gPs*Pa)V`!KT:^7YSH*MJgc>Jp5la]"C(kR,cp4f_muRQuYZdLI15k;%'S&>4mjRWs&WdDeLL.,u2[dZHJkqKf!dTf"$(0n9VXF7)kKV:+@;Pf@-,IEQB/_StUMDFKHEgFZa*":MGgn!0A!APQC^/JG'Nn1Wes+uT5eNF(e^8P<AP7@)#0[X#XJ:lY_6\0mIdb&3X*r^f6)292O\"tsPdWuo]?r+:Y[fr]_HoV1=!a6JWd,Cer)EJP<lniip88D<g"q<!\Dp^@4AV`Ktr[?C8Q'5DhrJf#RS<8g<IDr.H%'PnqYPQ)7N*9YpKNj-!iM)E]d<$UoLC&l\b^lC0Bde@=['Qm#136.TLdQ,:Sb*-XGYrc@24.ttfHZQXc1?CdT('P",JS74!]k^;-&T2U&YH6QM&PhWCQ&pe8O-P6do\/bP.3p;PY+1:E8ZnH-(p2o[j>H;h`Rr5nXhT/fuPC%OL'0Q\bmJ_K27Ipm:Qo%<)J,0o<s,t"H%dr$8b1P?X2\#fr0]f0?F;mSXp]i0I%<rjg.UFa#OM>,"n;M#kF1hSaNs8H0;R4e2!n(.)\/*'1"[%46<4%X4(H01&YD1b3R*[0K%@Xdu1KaW6[E./8^Cm*J*=X32Ba63";iAJgq2).-Ka)CC-EahW1Vb*YbYuT"[7@DDdHkIV@*C(CHR\+n6^:Q9Fao%2ZAHVV^sWsI2q:15&J9<54'7=&Pt78Xm6P5YG,AF8efl0[9rp(M]lap/<XliZ^n!4=DApA/L0"<XcIMF:;_'HS!KW$.^?fs@]`jXi!$epKLIjnbK]1%"h@[Dt2>2Hi!]994/)F,.=a44LUmK<LN>Ke4:BG`sQ1,M&$HR#HFXc694>H(fR%7m0rY4Q[*"c4V6H4e$(ShXk8b<#P'g@Ap-jKlneGtfLXAYJFe#U[G"/m1gS5Wdd]nF1P-=?!CX^ANQbJtID,sSV009/!:1('A3t?ZG`>oKFV,R\!.`1CB:<4'Iap%t(h5p#2ek:'b1j^pZVdAO,4=m+#!9FO)FjVg\Vaj"+8`$?)f=KreW;E7B,gkiX!iM,Ca*iE/&_>bKR;q#P=*XlA^Km'[rRA@C0F6?$FNe^_9_59YV.X\n6pP"7q$\6IB.hN)kG<6O"7]?5beaPTH]QL7_$/isDp-k?6g8)>:ZQd4=U"TWWjGk^MBU.1lll>CK]r06#OG?4Fo8R-IefteXtr%faU<X]sU*FdG,857'iufM!Q/&rJ/VdS,lu3A?,F&@>Tt8.Erh#.t.,&a7(n]@0=ndL`/Spn;N#,lhe7Ccbr7L'Y0qo9Bl65-P=hMPS$1;G2)=2#)U8_^7tpH)u&2,Mb+pBeN0H'/b]XrsTIU/3J>pZ7N80P&"[)+1[r+;;WgUJVFPE-lgAK`)7#['up1ar/UTmbR1kVg=@J2Uh9cSD&jtUIsVL/G!%&+]AsEK`3SMn6`0I?BOWDm6qf#=?InSJne\P_<Tcg,N!V_:dgWlNmN#8N1"0WtM>gP#6:IVP2QK&+/PKppDX-^RhqB>oW>8pN/eDRP1D"9O&>]]9<&#pP;+^R"0Bp4dSF_u5@3Vn[(C8deLM\5a[Vp'JqE7*5*)/Mp9WL]5$Er\ftcOLc`hFZd@'m1"p[6)4"E1N4gO+-@RJ>a2EGMA*%RSls%]!#LPT-^m'LN&ghc+]:/)5N4^pt1j3Cl[DY-)@#\?gTk?!MCW6V@A+]CZ>"q69seoQG@B1umt`%*$b5ME`\<Y<sD)QPRNPckIC<^##`W5g;&01[,W%cI)=/[D8X%+\L%sf`cCoE-X?pMo%(\_Wc6_U]p]>7]6L6@5UR8#qt9F6lg6h=OjCKGh8)cDg)c97ufS6K$(sM2`&e-T_c6_.\o#25X\F^s"#UTSj6lu?4\`4?neJ0T+>%DCID=LpXXJOH>(";HLJpIbOMWPH]7itq8\MqUCCb8rV=rn+2=I2j"T%-_'mDWdjG:hapYH._^'b40Kb//d_YG:Q0NP@k3mJTpF'ABV*&I2FOPO3)K^pts@u]]QiHsB6X[509B2$HXB93OIXn[*8iq.(a*m5+Jnc[>"$0UHk=rLU!5J(UR#nZN__=qp)#Y)gdsBi@E__7^@.;'7bn_TcQmE9p,9dftR.]bDd3IPP^p%DtAfd)LLB0SkFjl;jUoel=,j9mpR_[(744^/QjdUkH_L*d]LE]tMN=4B3g[237_5&AN<LAB)W:?*N"SPTWG+4MWIM2S&Z)ka*/)5]&Fsn?t5R]/7T`7TSNh?Mob,QPRi<eY11_EQ^5A7VXGIpf@_j2a&38'B@4a1#t$?<GIkLp-q3J$U%o)i2X4I@L&=$5r#tLa\bWjpn/2SNMq3Gb+ArdOQf&rs?V.%nP!;V5D69--J0+A:]@FQ:p`>,(+_0sIG<'_%h1k+N-t$4[eU5H-I_RHltE<g+Du]r"g842Y*;%%4%XI]mF4e$5m5uYgA%fB5?r?.qp=RA^i`XO9'$;!OEZ\:P82n5W?#Z/6HY`V4>hA"<H@I+R@S!oCN<U+%R=&#nnJ]KWVRHLPWZqdA=Y.?)gO%B+=pV-D08;p2iRX#/k>>^A;=lbM$FN'Pi?"5C'G)knXQn[`Y3<AAGRJ\Q=aVKbS5P3&XdFHfth"OcmWAPfD8*3q=91p'T&71K^iE^g)WpB#bE7b#B$O)m?dIk,h<sCBlItO8;LtHG@N[,0],R\TYDT$V(LW-nT'\<%64m5?p"eRaVbnLD"qd%m(\#6^-_<InV1&gA,<<NDo^fp#N4FH$uWH?NT\e@b!.8It5.nCGDjAM"Fami,jYTn2A"nVtb,b3c3pFgg]&VpVibM4gjAmQV3N^f)=.bF[mfSF'sqEVeOBqVK<+T/spQTRmoPU@5=S4g_F1F+DOcaHPHD5-P>gP^jl.\QO!InG2DBTpg)Z?F>=ji(TP\q^G0VW(d-ip%R!>,H(Qecb&`]'s1,W%lHfs;(91?^o1gtJ_e,%8)$rE+O[t@mCM9VIYb9+%N-6B(oV&S9cXFaqirYB4C8PO"4ZBcKa4,3Q*V$Ru&.>52?8G_6^Z@hM>X]<[Sbu7EW?$bbaVOL'_F0Z`:dHle=?"cWLW_<*f;l^Q<pc+_)mWnoem;C9)Wt)5"D6%ji9eEJWk&+G',*pfIJS:S&:s@+.3$-\B;6djOl>AqrPAN&OD,=-JN\P`%O94j^=j4h:ih8-+p*jF@AH(cX]VWm<Z35U0&Bk8/+%i>#F"=UG6q6A^?<<lCNO?X*CS'9Vne'u$n2RgYEhG0NE](^B2G8]ThlO&DLs"08%-@s<Ad.'Vk&"kEUi@&+Y0@9Ml$!@-i/Lp9<8:WBkRjJf#rTi[H\<lA$0p?9#6P9c!+]7,jGi22<M*0:c4`Fm7+BO$5d4c0Y$[37jhpFs'Xf-X$)7nA5'a-&I=+;pO'qj/2d]$ggt/`J3%"=I3qU;8/2qah;<)`pELlV41l,B,Y+rYYGdlt?=b"*J;0fWnpD$35-LO@ooK]0CpQ.6=/o%D!+[;J%U6Kn<'TY2Xk!fI(im#Q,pB12!:CX'DUg\"T&=jWcM)n$sHP4mIHgZd[L`S#<sC:O@@MlJfTC:n++Jn4fSb*ReIRMf^ju7`SdSn/Ec]J88X7sCZ5eH,jl7LKchi[^<CE`qnn/Y_i&iuls_+q0;\%,Ws$:G;%3uD*3+^&UErX^2AjOM!-=[<!#(-1oo0mm`J"O_Z=]X3J+BELq;?\&c0)i_6,;;KUG80laGhH".q#)U7mj;`+m_8jfmlZdi3<`1Q.I/Og60NV@mA.*cR:cT%]IV-c9Zl(q(b4\eo5_(?[/>m&C%W>8/ML-:#gMH9]:35/RaUN7/#;9S2YJTUZu0DM2@$n+F=](4FlK/mq2rWCb.Op$;A3qj#^@*MC0,N,7GSeJb+>a5JFVPn%\\7L\id)fjeJJk56RB,7KRDi>Eq8t-YC;M8LaXVlk=Zh11g7mRjqPr"NJO^E;99O#IJ_Y`JV+_gY09=8u=!PGOQ_Y5(Oc^=)"tbX<-(p,?</MBaKVS8Q@mKiJF._=`f*"E,Jde7<e/,=t".1)bC@\f4I/Kd7cG_;f'IBAAAD$&`4A5>1[;W$(k_@$i>J;P.`e?"dL0hXGF&sWMp=adF`?-k]6lDq\7\=36e9GRraEcbbG$O5[^*ZOAG"i%*d)i;Ni%,[e$EQZW]C,e>bu@r[e?cl3a"C5"*ZaBl.Ra"52Fq=if%+bmmL^W7#qIT5'0A$Z(?#aINs-gNa>9T-<=^p`dcg"&KHbPB:a=ce`2@"Kef]sr\\YIC*=WYLD*b(J1&39:<X1S%A`.3*WKdQZ%UKi"r@tn.'Ck9b_R-IkMXK._<#(We3i*<e9LkbP>$l4B0?:ro$=$hnQEoPG]?3r7q>%ghF0fV+Bq")[/00",@J3>WdCaq8leufRL7h4XrUde];Fa.%Pb3[8uKo&^j>)<"sW2:^WYM]S2?aj`ZQAP2RMH3;Kkh^ODcPNnDSlbLupmNLl5co/1f)P?7e^1P%uWDSlLeN4]"A,k^pT)bKu)BGSc\lO'ReX1D<_Gu!mM[)%dCCP-Kh:(U0H46t.u`$foE8%,e60Un>.n#G9gN,F\s2Vg8`hYLX88+W_YKP_p6enLOO'$pn7-?0&!Y9Z!O_L(O@-b#@2_g&^e&t=,E(5^)[HN-'s#;U>E(apYBcZIQ7$rc%5$?TJK"i#*2D3^:Mo?ruE2JjqQsYIM81*irt\U[=?G0'8eoGsm($G`BqZnq[<l;"9[G)S,g:iI/U5f7F2LH,2'/.%K;b!^ht]2i3k'on=pBN13crpilEut2.oc;h_E@\ot?jVE!WVQmFa/+?`(!#u)e-R(E,%&Tr]VUG3:"VoA",Tq?-1[>u0LZqb>C3&6-n68)OJ_aM@HIac0f?(8RKWgVs=m%3ac9LVG(K<^Hq$l+LHT/3h$gnT"st-l)Y3a2C3LCs:e5Zf!JK6KcV;#!;<u0?%^Pc\UAkW#Z*;cE4cW[WDrSE#)^3"r'E%2oG<gA'H'?lB3?O(_Gk5<1TJ[gKlJ5!TOZg;tYc!F#'MocG[rYiHhB)E@J/;=kXsW?9?Mi2$(V\jf9C3QAF)2S=(N`]Y='><[8L*"THlLcYsH"n%hVsb&lO(J@ngKD=<';PX^;h$G%#\benCZFH'M$FU^L62]W4`HkIM(;QX\^PMBCJ(#mLT?!-.^.mqcW-lp99(0T&hdjWkNdgIG,%<.7oun5*>'@B3OG)=)P*aB=XS]J9ZV5![XG]27r";aMuQd;`ci?f\Wct68Mjb39*fp:MSB$GCCMbdIj>$QjM>lm[X5Wi4hGPP?k>PVRhF/`D`.4ROqKe.slKUhQOD.]^NU-V`alE?h:f\MTnEcMbZ]UF$28arc%j.F1SelWW5lP-c)VP_Mj3egc>@)!jIe9:`>T0=\!\HKB5Z$Hm-2ajk^CM:#$_M(Z9og8[ip]t2G`&DZ8PJOY/#@SKS)srOh3@V!@3EDaHrXTQ"P0LN9'$ZL%.?RX<8ia1R8BPf,L!6)qOWj!;RE[K\9:-&]j:4/;1Ld?ap(so5?Ze=#<d<m#GkVWuN[G`te?jL9MRcnO3N>2/,9tH`jqKAPphsQ9=Q>.+4Kasb^'T;ZQ47FEsR(:7G@(k>9fCX?t8>^<L*9,?["8-O*L3'XppL%\27--uQXBj$"2R<VHG?rB&"P$!7V9u?<27YuGY&Eaj\$AY-WochBFc3_X1i),A-`GIU/jP_;nN@"X^kH@XK0Z3o4]r$mI&a[d=*Lft"XKRYg9Wci\)GTT9cY%%efQp+k7rcbiF(N>]5s>1KHA#7oD!B4Vh.49tSCF%84+Q#3Y(tKHN0AA\7RDS1)MhG@IrteKFJ%`qU(G'[H0atT>iABo(MY?W@Q2!&c9:^qroqHcRY4TWB4me0if(6oBMDqo"m+2kEu"KaV)4)2(aSni@&Jke3&KG_f0V7Ss+8YPu?=FULs*Ar=2!7BTVnQ#E]YEV6C\b3GK9eE<'P'WiEYu4n*mUB>ue+]$47lE<We/41pS7mKupt;j,9?Ck3epSe"QVQF0DA?6E:8IUY.1s-k,S+\`k=*BcPu_jad(pcYFs\$lbE18q3&'4bMfk#p:PQQ"Vdm`D&G5J-5YL5lM/TD(#_U_VQ2UWX$N(T"n%%EeFFTAVmB.5gGPT]KsdZn=GC_\[7&MF;)FDQ5j).LGSVEXmm]:d^=rYY@gbAh(K/nfQnPSBYLVp34Ccj&q@1"</e@N+s@t#Vs3'jufI80NWMi5P<V>_!V.QUbd"7/oWgh[A<:Zt(&lhQ7%QZYm5+Qpc2SbiF3*I9Te9hQ1QtgZ;+:ojX20EiKZ$6b%N!_P<If2j1_M#i*]:7Ka]c0OWH#k]t)poD"?>/YuAM%(^L6!]b/I4L2[W_=;H6ru-AC$W&:rbjLOMA5m->'M:`NHi).`):>F"l;0sJ5-KW!@\,O-\M?/jh4WjL5S&I`i%hh6G2.;4.sfW3j),LRT/1;k>5],KQ'$GbPYM"e#9<l9X`8B4"`k>/:b/bF?iIN1PsJZ4%*S#6O?A4qq07MS(%rfQ/(PY=W6up';0PJXHkn/P:$`N?!(6?iqC^aG)oPgbJWOIalkSj<?gDf:>O%D"+Y,SahA'NS"C9Kgf<%Sl=OSBQF'2G9:Qs#<CGf;d>r8-"h\j(f9Qmb\qPic5qa(MNPM2C7h4aFG:UjcW[Bs9_e0lMOrC9a9`JCFY&,;2.*d1/S2lX+Nr)B%"-ft7Rf)s22=MjfjR7Tfj`-/m3,b"s_t,h(L3bf*tI=.`<J=.l-8F\/Ud@"Yf7jesV*=f(oQm'>m*tolQ"4:b6\+5;-@db9*?csGMA6c&mIQ0=Yc73at$FLi+T_c/j/XL<Zp``=>g!B#E=kI>q#"o0H<A1`>KC.p4uKu5,W#Cc1PuC_pQe`R?=A"&SKQZ`K;Re!b4E@d7B(mJ_[B0+5%Mh#>bA^icCc%,^#NAF9]u$AJJmIcaTgr+;b@J@QTUlJM_=jCC/G-9_SopH>e9)f>e9,c%EC.EKq;BIW;7kWrP8PMf=Apng\n:qB+;1_u3^:EQN+t7jkiIe,cB9F(I17CS\II(UbST<*G7BI72gXLXiBj`Qe,tgDQjGSPVH2bO-SN/]%/]s!\T6j6/hE\;JD'<qUkaC9-H8XL3;VF&Tb<MZlCidBkO6?u1F0EueJ$T50)6VJso+d`+_!XU[SI)"L=!CV$6+BMOp#lnYdGOkU>KbJ7rLWM7X<`:+r!g0;^j#(dJHWd^nO*l;Y$-.acEQFb[R>V"+(?Qc#]8Neu(ck_\?8bs\K-C'Y`\,2L5\JD99CS%PZBL+SdmSAe^TH>E@i/UOZ;"HKLTeJ]0`'K`i)?[l+l/pbZ1U'3jNP/AbMqtVaYted6<*#=+=:)IlRIaljmJL+i`GlmJ3SlbS12+"4B4_q=nck?%b7i9+snb4IJ=i1Q%.&7g27`?dc@Y1%]08t,=5_Jg<Ts5e2&AR\puu'U5D`Lj83T0"a@/Ue..Br1^"Z;'(^2L>g//VfpZBdom3TY_g;,@VGNY3)+"(W@p^cg#5#m9-Z(/(5YnS3(moS'*%!LO;7[26?SG"qmo+u1o&8sGJK''Q'*hac,qKR@G%i]$^%jIn3!TSk@EX#i6,EWUUBP\4BFFYVT@6#+%Y81s#gD3)cp30Y"fos&d;KQ(V2^YgVK[_+;KZl;t-YZ>2e/hY3.?)@^P;df)0C5gZMkju:^j+aeaZq%#u(.tn)9/<9DLu,$o#t8t3Y3j(W;uE3BH1p`udXdbhaaQ%riAi;s?t+^EcF?"55:7@WRaUI/JDX3!'5S!@Tn!ku/TqUg!F!2OU2<lFg_&(fjP1G-p@lMaW^2@0\O\QXC-nQLJo"Wcn`UPKOWWYfNg_#/SPN0N3T#%1(J5EVVi38GH13:kL+]h<lg`5/C&j)\G!?t!lYT&9'*p$c`k>=TMo1Ms,2,6g^8U>r?gY0/:s*6(Y?YDa\tP`0n3MBIf*3A+@6sUjQJJ#!?u3j`lL+J]KY<F\aW34;:i$^f8]]qb%cZKbXZcOu>?)aM_eDu\<477f'j%MMGcCO$HmM5_G%nGAooMb+Lq8S!mr>o?^qA<pem3e[$IND!SIAof4Z\\H75U/MaGcANk^ki!E#S@+_\&Sa4ZM+6*Te%7[gS7Pu`,[bq+#`dfg8.QdFBAMZ$,oA>+\!q+)2XK6LN0D2'N"4&SE9=.QI;TPr\Eq',P1T\q*Q6K=euoUqM_K.KK*M8ZJGf;q@CrDJ/6GNXVK=%5Kh2KSL_;9T`qS^dr:/d@aKa\:[0>-,?rf+8ef"/23_cEKYBZ;L9:Idao4+3H%pol3:'DR3DlR"Y.5CNkXEo?nlGYL#Xore$X2PbVcLjQ^bW'gKRRWaF_dJ$)UhVEY@-nSB#.Q5hXAo@NmUB`*a>p]BG;N#V[e"G`6_fll8IX&D87clV]DhcY!u%j4uCi6ULkdF8**Af5`W(`s9=lQZRZmJ0//"$pm@&)`VD8K#d8Z8''47uIKb"Hs7``\?=72<U]U4k9:lnWb\s:uqkd$Mkjm07>02=_W$c4?n>Lb]Ha3AB3^g<b;-JiEqMMGI?-uoK<_rg.@p#G7erXhRWHrTkGNl3)XreG'2BmCJr>JJrC$M9A%=FLWCh>+a4$L3jau6sDAIMKdZEclQ,cYS^h;^-[(40^X^RH%l)Eb]bMRMh"/fuk=OcoS`/Q9#"*,P-okta2EJ"Fn$7l;5@?`E3qaU.=iBq^d'T-W6EeOR$gtK-O&W<Cd@jE.[cF5+Q*^AV^i"P!cVheP09dXThI>b$DER["H!t(EhTXOY%@G@mg!J4OjoY9cass'me6QI/P*"HK`j/(F*,eS`LQ-<35$AkY3f;#Z8SW/*'nA+#n1lH7b=<"hT:&].Q"+VqeB4S/f1i56[n?uH1ltL`-q33cc%*]/Vq/fPW4:eF=ij;BCPYct?-U\V+pRX-<_CEVEQ`AJ1G3<hV)2AE%)`6;i2YbpVhurKOU,3dP_!N#4'CNh$>)V8\>8f-l<cGjDQrG"e*tELHo!XjrWfh66+97;-6sqX4Mh4`:1TimB2r*P_$XjuoRVK0:,f$qC?IlN\o19M20fPTip/#"T^,Qc+rAL)f4PKbK6T@%V2^goh=:.2KV"NQk"8CddYZ>/19g?c0feh6GJN6"jWUTdjl<kQBXL]"!Mj-fN\@*M))?H8GY'#&BM3U>!o._^m&(ln^uu.6J6kfshH9a,,],cX"XR$kE\<7?I?@NK8.Wrs*B<*[VI5pG>P!D4dh+47@Sp'jk_LpBk,>%jj<75nAb<"7`$.[KI?uGoO2Q%J(-U]Q2Y##R?6%,&;cb@"]>$Q3)Fs)bp.$m'GcS8d\rVh-)QYf>Jp@!\9O[Wf,qA)A=&?.bl6?j`fS`@jhS_J:DnZYI@XAKYk_\9]+V>M<ZMSQ0aKQ.cok!5pJN5LkkhPA&'![&Z:\$);BX,_Of0ld=1aP4JEI5%0#HNP%^#*YrjMG@<,D"seoQA-Q!i_S%]e_OeSZ2eGRa?'3iSSre`"t37IUi9"F^bK"-,h5@fJDXom%Et<hh4Ns>jrI.`Y(S_R@[;@!e-q^']2`s\PeTMB_iAOkoI35fP`+P`^MPI&.U+9Q1>c+'T@!LboM]+&D'Ls!"5@r4b1U(\m(t%jMH`WBB:2I]'dZVjq#'lkQne\YoL,nKM"H1jYgr'$0,pJu&o>;$ZRE.A'0#2D%jHjV#a`LY2<beBQRq+qq(@:JN!c`drEf>rgtLp=8ho5HK1Wh)D!]`b!QHYNYkY)Z]*dhm5IjoI4\cpRPa_R+6b;P9J`ola\.*40EDEc0:g%:3!k^jlb^Q'J$!H.Vbp3:*EW>3]\\iWG]oJRaWZb$E'-Wr'2lUQ1,2\T!Jq6>82,#_HGQY-VC-tCW^.B,#h!<%*pWrL'rL+Qhg:%q*lj,AQYQFk2r#m`&r18Q923e%Y;C^iZpqlrPTDf#JN`'j%asM_+D<Qun@CY?f^S`ASnc:0BuEjc)8aS+ff#:b@]tE&N8)tW+Fki`=?o\4_<nUH\AOAQ8JPV`0[,Z$-fCqndL1'@Od)FnG1+>R3*OEfNL_H8a;>-LX)9P%CF<1C1E)l2)#e.@JWi3$)VdqR<LA"gsOjO*3\N<>=Ct>n.0>Y>jSrnq$H5MOg>fP@?,lQoi3`>dc#ZN3mD-t_WJ3T^HpmtdBU"QHf]$kh1'VhY_=BnI(bm4N7:rX`<$%:?Ws$V6#hrqbZQic8]Y-1J[LBA71N&)o_erIDlY@oFj=Z/a*dCM:1VgWd*j(kVY%(^)5>!G.'MZ9O7j76ZV,11$<#h>@\4R5nKMIH4[T.!%),8$7_ralQ*UFLB+=Zl?=l:"ts?ROCf6T0c$Qqgbd"`c"Y>lXX90LIrEC$^8Hk*C<blrm_aV:>K.tM^hF`?JO>H&X((4.<&)jp"2Qj;B8(HR2W20iHeoJZ"E(P-0XS^Ob/:ViL&/nFYP7#t:&7pucPau&FPAoMMP#&)!CaTDADQgSsVp[rAh;gh%I4U3MIc1sV>pe)X:4K0h<2aeN"3Qro!F;K42A4JUbpZIHX'gL#\4irj.mr5=Uij]#<+uNN:K+].umn=[T-PTA0TD!7^8H>)MJTS"s*k%hk]bQrXGl=CCIRoT;5spGBH(+M$n5@QWQmd`'TId].f_Rii:ph1YeC2X(RNa05`==JY>BHVS]4@)tj]WG;gO;K<#38dLD'=*8YGV5V'dnhX!]/g;o/rr9:"2,=m=kQ*PJ])**6=:&G?lYV,2pr#/9jN%X9YR,",Ti=b4K`L8lGl_XEk^ODHu(dh-eH5K-mOCh8dLQ@o:SJ(.CYfeO)f7oh\bj'n??J-*=ptY,h1nY!a"K0>j/9TG<a'NoOkR93-uob&hEp4XIn`L[^./?@dbZV,FQUu@!tj4@Ur]djA=;`fu5gVkgb;VQRpP29+OKV:g!E_qrsDq:`.%W1k![+WPBSJ:<YSm]`)I+G*)k(5?6=niq<oh-q^G`\#+dO65_;fS:J;=2(GJ^-n8AQa*3j,00HU<+iSjfb60k8K7LWTZgPNTI^/8jm]Q'7_<b%jLKlm:=H/jkn']Mbr.UT!`UG$oKJdmI'66dn(`7^QQ-N!iYRP%#_1Db;Qk$#<#Lgo.R<5&)n&Rj5CBU@"8M+Oq$Du)nV8'^5::sWu;aIiL91NpkPHZXZ@$5@F!9WoJr=',\HSJ)S:[Jk%J<A7[]M&EGMc+46S9]48+8mGr:OGZ^M2[;AZf5N0/SemX'*l"<i6ggh,6E*NN'V<PD4.W*s6%mFa'pTXtKkB?4gQRf[Gm9\T,6!Q^=,C_O9!cnJIgJeDCqbcK?8C0VQ"@3Ljf?,T,Rk`cW73O_SuIuC*L>:+RAKS]=Zf92tp9V;$+(8o,np^Vn:5YWK#PEd@"K([Pp5YE0/PS#g@7h*/0JOOA0@ApS`j[]Iqu".9Jrcf-isEba_-)q5Tn:rS2?O_p6ZYaTdKPYFbc$0!1Ll#I%;;^&1Wf[gXcZd_68g9Q724Xi3KoT%%fZV_8h+2/ioM#GF$Og1ZF/8Xbm%liKp"@kT/1d#%5oa(^F@f<4r5H>d<Bi8`&4GQKaKZ)=H:-9So(_SL4?AYW;&poEH9R@-k&n4*72%HhkQ[hLT^T>L3_W0q9SLJpEaM5"/'$.i0quA8g;!m".%??C_0mPQ0LAR%Y#D\>P,l$t!]Zu,Q=*qRt@&N;j>$P`WQSTAq0E(=:'RoDJ/C!GVqI:%bZn$=>Z/IS=1#=.Z7HU6DZfrlS6\j@(>Fgs)S+/&MGqF*]FJB.Y<%&()*&AQ9G(MDQF7rZeB_lh]2SEY@$gL-\'VnC!]%.Hlq>l<u\k"8?poOPTa[@[)DYcbFJa,uRE.(cr!Gh-t@s'Q?p&ekLb*U_eX/@%a;OhR6D0jI8?oGj"0,B`+-f2^BDm)EL7fQCnjAdGbs4I*sKO$=qb2&`c[gi'`\WtX$!ToT.Qh-@+4<[RMp9HHK,ncd.+TAfu5$>chBi)BL"%Cr&pVgn<TfA@j9^9f)L.Sq<P5>C%(BB6D"@*UcmP^6DeL5LNJ(!]@pJP14!`%KRGm<%9*F'+=V:/9d5$hrL&[uEOE`n/=&"LfdT@"Q=C`jZ[$CI:fd7UkWbN"SHsILUBeX<,NIJ/<Fq`s?cPmi)kCcqfY@^+ABlgZ?D2fF[U4PfBkXO4KD)q8eYOl.+Welq-T\Te$^BuJT_>^KWc[P*UiL[Lf>]-\!0XME2W3ODSU[+s2Y3=pO#%rc[:10b2.gS@fB_U9PXRqY^%p>1EpuKbC13aJ3<:;sJQc_pOA47XU7Zt*q:0"BHpE$0IENjoD]s@Y&G/roUHL0ri4LQE_%+H8+`HORI8b&"I/C31f2e'qB+V@/L)g]oZk#)DBJsN&J3S&=eC7ct>KL-b((2Hk,G?43d-uJi)ZZHsV1d%G<NCpsuqnJf&0gSJ;02#qmX8+Ut$p5g%8+Y\GEYGrZZ,V(J$a(eLe;JKtkI$5VGg5U)jH8s>6.a49c_u:CllAM$RL9P>110ZOmXDW.OG,e2!J4XQq[&4o;n'">=Zq*/0jNb)QL4BpYJ',JXN<uSW.d.!"fNr";n0CqT(40deas(7f+6;@RZQ/N_YkIh]$A,^plJX%cReHe"C@;sGD$p+?&Y5//2D=r.7gXe!9+0qWdmJ'XLl5\`NJJD_)"J<8N-c1d$?snXp`Etnu3jfHO5XDM6I6uZa"6&9@qgh'\!l]h*mT?aXNo'QiGNYgKGq-UHaiCEp)_u,X8\.pjQF-YP-n5N;nrBu+b=(*j"5dQqKg'C(CZ_]5@T5ohr$VAn;LkX<W5,N"<^$$rpS<aL#tGk60;O03;e2*_X0NVVC-*"=5o\u&Y/H]h,4<*ai2'?>Fdp'Xf;4X8@PKSlerq=IQYZ;HX13D>eA8OW6=t&agUfNm`Z<!R58HgHg.%g%ooc=o)FI4m.<6k&Vno;Xn!!a@`.Hsm;`09TZ@@F\Ob,,[Y&QW<7l$=Qh(-K/WiT9!^]T;irZ.C[b5G[*S@**sNP\rBEc;bj%7@l6f_?^rGDkKRhU4_`(=IpGTBuSQ14"gEJXJ-TD1bC+7#00hI#4FMV-;8DLA2piq1HSeFIWTZZqhA0U0/q3MB"pAL%Pk+0>-5Yo2:aC,;Vp)JFmBZb0mggrFaB-<\-\<)n&p)!5DA.o.W::[QL.jM1;/J0Y_39J*Bhp/03^Rt)NK?"@`3Q9t@ATb'BdPj_]fO=KFm&Wn?<-h;c(^b#h25UjLV?bV,')^)+1+=nBl%,WrV+Iep%nhY:=c!)F>[J':!<*%!IDBi@fr)W9,Y7_(;QW_q[Qms6.W,L,ZcMWj5bpOc2<#F_N"^JrJ=V6kF/Q:m"n`$V\a9jDXY\8D?cEgJf=?kkBZX*A-u;(3O0&2iV5,>HO#I-PlA:UEf%ja<r-*U.)5oY1!TlLa-`'UIRoJ@@aiXWYN<e(h073:,WK'd2RS5s..P_JRK^[l5(D@T.(D0hBIhZd(SKM/j[P+Bjb-P=;AB0s\_r\7o@d4=B<:PA5Z4&MTYLGeI$;s6@HDk7FDPF4<0e;(b;I]XI)=h8:)/7_E58\]>U*N@<rSa97.n;^gs5\<1Y(.S=0JTSigMpN;1dKgO))8d&B3E6]B_f_9::R*lQ9c/cR,`eEdsmeJ?^;,qne:Gp(OagJ*E@,lE[#6D/,,JKCX8h[X((qFpNCcN`[6`sWNDZDOp^<t5<]j;T$VP;GGqR'6O)+349l#Y1,?GNn=3@?%KFYfl2-1F9OXh6h'"LbaMZgHS$%A\lk_;-F(q-8WQ?Fku6ng?^g,qcC^Ou4=OjR!2?Rm[$L((8k^mgEoaPfB#$'"NPSC1j5N*;Pno\qPg9q1ap*k8k"Fp`c+ch*e=A>oMu\a!ms0DBoAZWPZfOaZ32j,jiIhLJ*%/uMbnG&a+R[/ni\=*dn^lOU='_Iu-)o&,G<AuaNZb$oUAu6&hHr'?P"2)2="=!>Hi:M&SrWQ\HF%%R85QbQ2P3g>W=A1'/":;FP4.BWF=sZ4<G;Ea+iIlI+[r?a3lch#tN^&$b$j2YTpZSIb#-).pYQ3u(Da__>%=26NCm^Nbi(.&t:&b4OF!GE`fda8S!*=ZClait*`s1b4'WM='43s0HAd4Uc/Q^BD9*#U_BEK[&Di)hJF^StW.(bmb:@/(5*n[D%C^6.EI+LhEJa32jO_G6CGhdsfq@6u#KB%rBB(PEbF9E(8S(-`ac\Xe:&,30V2&f;+neKT0/mh8&OpgNa<ae=Y'=s6heBLUA>Jg>Ar,KK9CX#4uD@>eSVsW/+n$'BiFQ1;:".WB:b3tMGG2WcFT#o")i1`GP65V3\Y7dSGbkp,;t<)&nl-p:0bki%H^7TF)BhPf0Ud(:YO_^jZeB:Q`Yi]V[&Z.r37s-2n[GXn)_I%kbYeD5'T"dAE$`KfYb&P1hAP?qI58ZIXE:JdsT9FHEj%cCI(LgMjs'CH<8rBE2u!s$.MP8pX@o5!KrHR,kfH3T\[=+2qX;V?Rlc&RObn4eet`[%m?0DE?iur3N\b1[Ee,')RHe^bXhcHXoqQHF0N_[.8E?($;M=T%_[MX<p[_;M9/.C`;Nk%h[_IHuC$HaM2'_,HJCd4K58Ck-k`=gHm5KZ3u:R#t0EKpK#WJ=O$dg_=>Zgj0sVe26e7J>SkE%>6(=RB9M]Z67"OL&u61!U6Fs\pC!GcOkfA,UU"pWiGEE4d5-J#257s+s#>+78Kc<&!>J"=n0b.7o9:t\u@`6284oTqYa-+%EpSi!]_9#\*1_cTse%m<^e0mX#O6%L*WZTlCH0Q#lO6>AeiYK$(_^^dZk=f2hYKs/*XP2_:%<&ptkklG@?l;RD(N!Yat,X(Vc%]"=Kjt%p[<;p-.PNF!3b\IcnP'V39bmY/L/?p/E/-2%T/"'"tuH..,!V=jZNoSPGC$K:LY&_-B4+7Y)$\sGm9X*=n)B/,#f0GoZP&R=*Uu,:1cXA=)Xg'VT:'P5-6cCGI-"^dVr8@85)Q4D!@X^>smD%R@[oST0Mi&"LJh4q`cE12!XR%8M,A"j_3\fki\B/XMPJ?1k-H;55n]I=nqiAH&o.LPN>*>;Bc((Cp@4k'J7N&0jImKSEZP:,3U]]()d`kS'5'-'9rp#MDKclYiq,<*BF.W<72(p<V@MimX6APVfeq&Xt??`c9';IjF+Z^XnMX)7Q+/$g)@Z7c>K,_;WFQ*T^<Eo`</h0h)#T?l#L'9rQ0d:LiU$Pg"<A:UB<$]2_M6?fXbYW2-T_H+'iYDN5;%4UXUP/Bn^AKU,C)1Jm^J8O]<fb\.(I-n0pAu3g?pnt@F#cgJ#o.V4PF\2TEb`^umc?<Hek7U6G/5(DK!I:guB3p>bUcouqib[?>^dV]Ne?K6:I18mr.O6T4De"ZsCRo&Q&p!u:#\ES(*TFLgKui[X%"t@QI84XnWBi/nuhEtcPlidRk"h@@)Yfotm>!1S+/0C8gdY,ZH;Ooq4kBop0%KQ%%NP*E'=0t6&W,]1Q0&eMW[Y0@R_eBAj>]<O#Q5\uL8L[d\Jqh%''`6'rS`i9pkhi]m^B/MZOU8W)?/SKumuXQ<eF-7OL#RQbFeQXSV.8ZFHC;.jN%3l"F'$!0OEgtiTnMPK!6.%da*<,dn-F3XsZ!KiII-7Qb^Es8a+@6o&6Z%a:@\+N4j5`E$-P<5um)n5Tj*+nWPjBhJkl7cd/u7Um2mtg0T\A%g3Q7C2rS!2-7TjriX?0f[kXOBqHME$arlp(\"CsZY@^`n'Hc?'BIsn<TkEF*&8p&S9`/q3Ne5eC8>;1Y9>J&(@Uq_aEXcsn*=i71q@h@nF8s:sr-Neq8k_l#3$2^IfRV_#$<(JK,G3_6'NI)$9@9Xas,LX@?n[P1MTf4(*TgK;eXM2Psj_HbG[`XeLt_^fCR9&!3Uir-IM7HmM+JnAKApY1s"8)j8`&B+O6;/GK<`aP&0--S>]G3N,W,m([Ct>q:p7b;LnrFY^?RO:7deb4>4&c#f#oNG5A&25;UC-H/+\f2Hiu/C$uMsRLFS]\:&?l25>rbcq0uA&c>ROWV/Z@leV$AX/QEYi._k',b(90:G:2j<=r#R\e(H.Yi5HYo5K^FE)-`X@9$><dOO7h;\R+bl`KQ>('LS[[BKJ]+0C.b7]]GCQ&;I3@&Q(Wsbh>p/rhk"IebEX$-#t&,qC3)7iY<la&W&-lWbo9gqBFX"@.e<7ap#KcX-9lJ_8^E5N"BHDpNcfY.]b$?K-NX#cqJ.fb>;qSF;-F58O[*S5]S[^$ibIW[`,`V-W_*u9V3t/Tf_kaJP%"i>@^-cKMKhtS$UI"I2tX.r!=H\2W/`+h+qWPb-occ&=sB%VnX-Jr=[\]_L043pu]kJd:<_mhak_C=<fL?$"Fu)F[+N;_9Z0a!n&]M*lc(1G[$7&O8:>N^(5^]c@<hLld1NkO>dp-?a[joGTq>KYi>7%foSG'iV")QFQ8Saq;g.-dk1cWgY53bpZU1V[u'e$TO1AZ>Z-kUO/&U$*MSiBeQO+i!N)LuJ!$D0qjlX.Ybs?=B2/09*pMV_NEr%`Qn/rm)@5)`&k;5734G_h\mV&HaP95,WKX<jB?`Ls,]6H]_TFh8BJ?9U#)Zo.;!sb_+,dA\jTQ`q/?,2oRh>ho"Vb]e>"8BsgM*$7<)cY$E$Q_e;"kQ%.7;TT9)=C>5&mmWfW%f@.8:i?*+@fn2bC#^TAVTDTRgMc[j7g%P)XTR7.T43:gK,o3b^UB3&\@D*ss@Pg&HCgO>E#Tk+qS3AW_8H`-/3/fA]pdb?_S*'c6!RPMZc[Er-4(=TRQF).@pUFcg0a:UI[#.&1,e%<M\7GA5*R<[?=9:oj;dYd,_LWI[u&Wa<]IFZU;XKN#EnpKD+s*])Gafl>[?eVH#U\rnKPgY=Pb!5n[="Weo`_NS3hMjCIU_@*E*qfW_<N=O.RnALEdm3*reZN8L+V,<:jo#1:C:"d*[LQ%!83kc;!)Z*e3Ld0ea;6pn#(=6]H@ES&qX?&OW..q.DK:!^EH`t14_(SBN;5!\)!"%Cf7k^7.R$gZ$M/!n2?@`"!NHOM>-s^i*G`*RF7tn1r>"5LpY6jbrdHU1'RH9ctrE>U.Ki.^:0mD'eo9+bum(WICR+m`hdiO%L!#lCZ])lds\s<Y)eJ\0R*@&@lj_k=g1o^?8%jKKOi5mJucdJ%_ZsnAN3a^@^[cIK,1dV\.S(N?'m6PKn#9J&4CU\[H1GP@_E58iDbgra%"q#`7.)lG+V;Y<XOo>nL=)iFBsks3?=&]f@B3Au4q%QQu:&W%fO(P[s\`Cq*>Ka"tj)\"3Nh&K=uUG`M2Hcu,V%em_r#(jNEcfK,E0gTbD'=,$2M>^;n.*)ZT`eG.X4n,=n9/g<(e1\I-4qO&+2rQDq0qhu7^\8%T?s@i:?-jcfnVn0^rN<Vu]g/G\>rJ_>+T=%u7E'<-%s>Nna"kfq4g`7q;_>&#t'mVh<5rD.*R579b`EK+T^a64QN2KH"[ElT:I_hNaTT)r`peT[UgtlWfK*@Lg$\g\:%"KsK9oNs@^b,Aqo$n3a2YY^41&pHp:_[[%!C*n8Sj_)R`O$kV4mc2B?*p@"%*<R!,pnTNu=bh19B*P3me`4&EZM3??c$foCk3;U@ie"kF_Qm5#GgpN!VZ>ff/m7&We<;tk#l[.2CHX#$%QBBRG4&K'T+C%Vr\CZR78GCH^FsSj:d*i/]`5!Qh;<V(&;FnR"3P2I?M'e<31c0'0k0f(PE&imX^]HQRnODRSf1_h]\OZhY+BdV6E1RVRJi'CTApgncae9J-DP=CX4/A[mVqc!>Ru:Mdt-Wkc1]e5Q<lmD-AbXN$hKo)[[lo=UU+/M&dS^5TSe!uqDLMlXEjbXZtbFjL:[O7$ZT63LLi1`KpAP)]''kN/f#pi44KjQX5WEn)?QcMUH)ZuLS_/Ij><n:(^F,bHfNTX)=r_)NJfTUp;br-.j&.CHQ,t-6IuLYp+,I[rG\WaS*e[YSt,d*A05P#=XA"b6\fKqf3!Q+BQ/(cJHdP(6;4c7Z3"s8kANN(pJ)8^Wtj(&eIl0/$9EZ=(9ma\bZ^12PT[?cq#sBr<[FOJL7AJ/;m3[AA<->%drDdIkKLCA#"oD*`s1^MJ\"#5s(G6.^+?,'ac*pfjGM/^0HDRU5%rdLrkWC)X3&m/YfTDL0C.ulZDXXZPS:[^I)%<6t";t2B.Ppd9Xa_"_$A$Qae2OW`%`T8(jLonOJi#EP98TMLlYfl*KrjCj4jpK(?R=!&<_rORljbT4+ZMcm8*>@MYjM;WKb8uB!$^0G<TgLNdG5eb=:0=M7X%4WX!MY^WEEmRGQ?TC\G9UU,BO4^3Qmd[eDG&b?.%UTqZ48)K))?cRN7LP$u'_9D,[<Z"h[F/(BnYl9_b"43>dA<\Mr+P?Nts^j`AABDK,.t3nJpF[g6`+J)?qAirO7GVC9:^*RI0TaOZ)SoO6EIs7*";4d_g_IY3.MfZ4LB9j>&^3"j&nqXIR-<kH!5P%b.hY#*b5pr+hVk\cZ<K9kfKGkT<=Bi:JKlW!kng5:]==Ka(+,aY[Mjb.`F]SC=Gdka,aaIg,Ld>$pW8"(MuKe+ZSU#0/Ue3f<H2`\WWKaH>-$CoGC2gbH]INE-n+K""M8p!!9`XH#Q]Ed3Ya1Q'rn5@]]UXn#5(`//F%)ZqW-/eWA"%6(mk,'+[7%a0?t:-OMEe?e^`Dn+dUb5]4rbpVL?VJDnP'dH&2+*S_uoFqZ1'gc`k,(.Z35(qMfZp;6rjDP^!MMoY^:sKJsQ!+Dr,`eBmN?XOCT8ie!ZAV^L0+Vg&%TXIJ[/%L<E?E>0gY-rh9Cc`6T1>GHNub]KEQJYE"RHL?C_+B.%pW(=IY35cl%Dg?8+2+_m815qbPTsjVk#oLf%6=iT9:p:_\`"Lic([tnmZMMBW7bRZIu-^4=*(S8$++cQ"N1l2!(E9eOX/hV;F?@OF0E/A&kj1.!_m3a^$n1g%lA4Xbd[j<p[;FLp8Vr1dgllcu/:NN%AA^_(DZ^99A"Sd=Bd^qlkbXik&X5SBf(Ku&?#64hm)romGE6Zul,X'>d##>SD0=c0A#SV<OaZ_R(N1;nUi@9*iNX9Q@9d?&T*?ra]%1@BiAh*6iP-u`h5:%csqsp6@J&b+QL\*kL!nEn70CIJE`ubg.u8KGne:=\>k!Md]!tfpBXt(no>mkWW)bHI;+&q$l5E?(Sck4U&$)-DU@!igdUHBDm3h9I_:#0]E@P,r+st#BH^oNXJBf(CYO3LZicDe<oKRoi@L2OMhtP9*jUO(>%F[/">di>ep5T(?ggSBe*BlK1j`/H',JENMg?`V+Prr7(8V<e>::>914@tI?*uY+8bhJ]31C^VCL&9uV]p:9S-<.crdC+V*;_MJ/PPUrWc>2_Sc5BL:Y-uFh(Vpae;h#^P5MF3ZM?+u`SZ%Q>p@I-%<sp!e:=L4q@MA>eL0H"Q&s=C7_@VJ,MC61%CDjht4\UB[IM>Y:,hVlO@-58OR_ZJ5=ID9@=rf69W05Hcg\)^;4cr+T0Al@SuhI'dg$4'S`)ko!FJH11\-%G!#$Zeg#K.VIF"qQ-f81Vr:E4M6_I<=Ui(T*6[^_]pn5D;__.Rn.*-?DQY:Y#X=%Z7]7q&_Hn9?5Q.t/cV$dI\6:`9AH\@_!@Hmpq`djRH^L0j&7p[2JVd[oOr'lZQB^)+aHCs:u'GtSau-RU+,din,<6na^'6J;Tmc(YM<p?K[EVa^o3G!Ib`STQeJmG'A.2`*Qsg`C6e8nP?smFARe]TIp$@,"M.c@iucVG<dqEM*Y=FS-CB/:uD@1mfR)]/:\nOrlmms_5=%0dViC//mu?m0=?t/-\(8PqJp:\,[CDN5V#`M'.#C%X1I;CeS-T%OkA8`dJ9d)0Q%UB)qbi*s?p7)nAdcYj%X]43WJc%3_Fb=^&uH93nh5G>tW*"qCW>#NSX$f<UDB%f@2YlC:d;/&][bM95_Hu%9-BY4K+#7)rb])N6*G-VSafFrYS`eiPqnI0/\M1ftKiS'.E\Yq2b,%LnB4d#XifKj;h3791?7^30/te)sJItu;3C3=*rgi#/JTpDOXZf5q,7'6>qln=a%`7HDqiM%Cf,b9()NU!\/@<ao4s4?t#e`(HXlI_7*?`r4;R.LsG*#IXua.BmM6mT>==l]_^QN&dN&a"lMH+b)A]gGCS[etTPss,nl$3'\>%#<I"3Ecu(;/f!>f67=mN))&]0`9mKWrV&`npO1O]6bI\9F(hNs>&5^FCV=WUZC=dQ7oK8%DbTn7QlXR/%NuJV5H(c\\6!:$fnk[Y&>JS"6S%:-?-f/Fd5'1)5+quR#6[X1,%h19?:2mCBDHXc+O:Ktp<_Os<eu]HXm<_o!?kuATj2.2YIP$i:m89'6,)9E!Gm=R]^7b0j]f[=rFWP!*tkN`arH)WfVM@L5Xk)#f1Nf,@-5?]1`u:27.Y\GW;)Q)q8?Z3n]pA(-E"/)b;,4.AXk*e%pA.qaMaC4#u?Z%%uIZ0#k@5:9dn60p(>up2fg_G1A+%UqFh'D+?:>c;/70OaUD>!d."E-M%rBa&$9q`Lb"J;JF/=F^[s?/BZBgX^fP"9(9qO+3tQ8G!E#.So7=f_[igE:F28ms`1($TgYeo!j\-O%t'8W/9MA]fB,Vrh3n/heKlo-\AuD[p]!8%c7"*r*\]:d$_di0k/=h</4k"To%.dj=o!W:^1&Q[qRle;1h>Xe):K*[VOm`9D/rUEmr\X%.-uoSjQ,n/b&`u2AU>4D#dopHJVp=oel@KIeHaX73J>^na2U!9=k6FqO;c]q54]C:VVlb^j*IKZ,#%mLWKH43rX)i`r>e'#D8VudB]/^(9[\^':THgp8*9Rg(!PGq_^NdN"A,&0?M9\qR@%GMb*ECTJ8ND.?]O[Au!89s#gSA/O?.NsUJ=S=Q#K$O8Tf!-;30iMpZ;9eXV-AA7=U'/neVRF(XJHKU$r5&.5Q?T40Og-^7GqL"AhHVjknDT"%b-H`g=M4f.@SPjaTF)u?ZSo><6-_Y_K!!/J(K0Q\MUW@d1QP@nEsle./)>j>4h]''AM'F^m3KRAO2A,!TN:=I_j=2c<1cJFH*:WnW:aZ-.kuhA2f,9IA"sP?9s%sW,f"f9VR4=WIF3!r:m[.?mtWk-'#D[!(k(99TVrojQb(?%B-,C_U8m^T:&]h-Ei1E]dC8!CJ^(TK2Leq4,F)kQFp>8^kkSTK-dXVD4ld`6^dqC<OCh@d"TeMl*>>CKgKC"(AGg,oq+hi[EkTn/-ebE?51J`C!H$RW@Ve9Z-bY&JHTif.J1)jaDM)Tm>f@?Ef&,;lEM?IDB/((<8oJ)ET4O=Zka?>0m,;n#1_GhJ?S^>%GT%WX7.cA&R;\GMrdI%7O>@_G`j`9iG0(MUijo6T^SE5=NW,a?=s#`$T-ZM#R2j8Bc<*,<.l;I6W;->oVqJ$jLJ[JbmbrJ/)?>8K;N8,"NP*?U_?*OJr,<Mr<<Q"g(kn#XBpa"3A;b-h"$rQqUe`JQ,aA9ap@p0sAPel%"7CYF*4"Vk61M9Lh%8`[:o$5h21TKSQoc[PZbCG)+"+:rtLCHZ9VF=TCXrtuiQN"$]!^>3+g-KO0S9S(X!"R@3]p`84*NaJCtper!Ch%KGqd$eN2X4XF5[$m65KNE0,e?3o]=u1<T^H&^Kk>R=SHGtD>m&"HHT6dP#g!(Bf>p^n/#&JRVnKm"u.Plf*E7[^h4s_rb3RdL3.ek/q,hcXc=_\)uOGmaB.6r:oJG\CRC1k^94/j,Ns<P*]e6l#$(`jE;!g?lS_ZtVY</X;PPm(<`B'$RJ=GW>rm`bUf>I)8.;hMB?<6"\5O5+0gL/7AA7*&L/'Ff/T\oY\q/KqK0`X-NrdQ\5C3fGS8@.^".H_CerK:a>1oF$_BeHe@\C0Qfok,MoH'`1L.?)*d>gQ$D`<uTm3j#3fWb$a?[8W'7[Q(kC,hEShe#ajfub3ggiSap(b$-a-bfa*Iou11n0_om5WXDs]9P7OdW>S)fg$@Ts-9t_=>]Cp24.fjmV\.;&,Nh\7HsQSjCP,jjY9>!)Dq<1@r=I>EgCq'DG,:C>_5FM>:VOMPd?FCC,[3/UGG.mL>alEA_31F7]f\cRp+;qq)<1N%IT/6#9Fk!S&8W;bpBa^8HN`Nn<0P>ia%g=i:9,(icm^(VZu>nKCqGM(`nhhjSNj%#W?,ACR29TWT(4I8_D^`)IElrlm.$MN^cc9;]jjnliEj']'=k^P9TGJ"7:n7CV(f[%E_.Y<rMO"gm4#:ll--J")B+D\KjYCYJF;`WCu&]-ZN0D\"$WELt$RI60#.E[CDYPF8RZmK0+E$]F?6ug@/PGF5WK7Q!5'7KI'lZ[3BK3r_N];:D';8%j4f&[o@g?%R;]Qcb\IKdKgWl<<EE<lDoq^NqIITb6i1G$OALPDZ!]L=i5^tD)I@Y!W=3F)j_>4XRsrejbd.H-jBGhPqlsFSLcc!Q-do%lqrP]Age4nHDcjh)dnVc#d:<;*J1>.+p!#/Z=EF8gGOVY\H%b?J3T9K]o:,3sV8u-R-'8Fg_?N<6@p+0?HEIJIdV";%$7iq3"9O@G/Bj<?$sRI_n?%BIQkNML[)*Y7M%%tM1T(a5LGQ@"3OTAfS5B%=D'/$.1?/L)X:fl5!L?4,CME>-PQi?Y\C6-/LWn;X[8t?1=n.KmF,d)knE&1*!*n?O0!:L/CN)E`?MaGJNqm#\GJt;8pJPWs@N?rhi`&5h8@9J.:aG4Q2Qk'!1;$Grapo'oDf+0;Qr=mTY3&M%6IXE#;e(uf2us8qi+A.^tgl,hn/V8H=XV=`B3_.uTCJ5%V5_-AVAah6@meE1!/cOA.XN6R.hKlVgJLjT@u4Vr,V_J+4-8_mE5:(5Lh:]5(T_ec&;_6p/3l$^>"Aj!gGFV+]T^F$_2]DR^]@/WXi/:dD/A6@6cf&P*1W1#?nK?7^=)K]O2aO9\mo\p#`.mu4(iT#o%NfhZFlhC^lDqm&o<\Z?r'J_<QNMO:*<g$R"d1NY;4j:eeZ6hcQEoat=F_2?_!'W!r,)5t%A]40(GQW%0Kp;*bRZF#oa_=f*V?g07mc`-I-TUnoAnig%?ss;s*W`FKL4U9ck`Oj7/HYa/%K!2lI>-[[giX0OG\:YfC!u@%fG0"W6]s&K.h?A;9Q)3+ooThbXTRMj)+lfo!h,M_>Ej[uM]#=qVc;kq'4NrVbXraV(Ku(o8&9HRG*QOpTmCr2Xt"m=]%*BinoNhQj>?DGk<U>$%R7Duj8eW,!n0!AcPZ`(WW#A_[>KRAR)0M/ss]n3f[^Y:(h/nSH$N/i%[;H%!JaeTK`XKKZ]%C[-'4XF9F1LXErE!]u/auc%\i:W\=bnG.GiSmuhu[NHe,6G@mP)**<UIQWq7c1(uUMRhhWip]jak(C%UT[F,bS*$LNa@1Z$oQ-uV7u,Gt&-.>"1EfmpNH$<NUhd+=+n@k<YA4_oV0(EJ?K0!EhR<U`i^^fp'ju?AiSrOp(OD=$Y3^)>eVi8Cs!V=d("C2KqG=I-*<HNY;J=BXS3Gm6.26)t<9L.1@%pp`5u4RW^<.\ZO^F7JNs&!I)OXSO;_nITgRN$]5n<c'1[9/s<&HA]:a3:Y[h"[S.>)m;!dcbj+kR:2g"ADB+JL3MueL*Q;n;Cf$46e@M-q>&]qtYb845tB*@;p_D3hCO\Dls+io5HJE8>2@%0!CAkoT*;$B7jlf2#a4)S!&%8sLg5J"^LaW'H*l.MVao!sPC,"KBjl=kc7mTM>#ukpssRUi:,0Q,eieS;"Xt$a+'K_auTe]l%T%Yld++jji0>C"UQ^%F_Xu<2_Fhg:O`j5Bks3meMeb@j?iZTC6&#Yk+_V]<_]j5ob-F!3@5nHXu>]J\H'El])#W9FPq_t$&L;3m['Q=7a'Iu7Wk.jr$fV'&(*Irou!dD.3hHp+F0isnKF:F`)U4B08K\Aa*F3(=,*WQLSRu"e&Q1bkoONAqdG@:Jr>2UiO^CN&pqO+#J<6*.s`G8'DNs*@/B@nn43K0Aq5aEn-,+R&&\&%68Q0kFmQG2E0;(gdiocXcs/V>PU2'^PS4#_,O\2_>+p2s<#hu&>L+(esIEjSGZa=>BS#Y:I38>=;<2Fl%q<ul46k;f1,j*+!q,:4K:[X+\cf0A@Ff#O>@F\)[;hGHc/[ZXc^dr"l%po?7iI>TDAstCa(q5/<"FHN1or8t1l"U8B]\dY=60?>"=hBD&D*b@oIr<t)q+PE(8JO@%o&teIXJ_]LA_D857_Vh3LsUk4\cF>o+i=#LR(BPgaOq&a(Db#Cq<8+\7L%-En2^SS!8>,PksAuI7Oe*s8+Zs]H,_DMR"u9Y]:.D^?C,D8[Oc5^L%"-bu+0FEQG,I?<Dt$%m=F$ri8nc+[mM%je":9/,D?koVhh_YnB73NN,sM06'8/Eq>I@(G5\e@P^-2PKa-$_@g%+9,gnCEgb2(1T2("lXLDNsVK+YoT@pi=MA=c.ocH3Odr@=Ys<)PS?lRdGSeV[:2<$%+@H/ef(hofA4P-"D3n1pV&Pbl+?K3B)/pVlZU?:&9%sH*?3nguH7Fdaq"jWYPo$UO;Gb&u'KPKU)&1nFh9[A_Y;_!YjbUtf)[H0p\FZBTuY*R5%fJ9:i_BeDQs8AL%'YS(3Oigs!h.R+A2<XYN&&B,WS&>*5spDPnJ2GAS^,/LLfSg-3O!@BEt^6o8<GT\B/iodmoKSn2Kf>[CF5#GpD@8+N:m1mn7,0sQOWd-qaSF,1nmQ4)sAlRbrMHQ?H5<IIV0U^7Gn`M#I<2_2($=HP48Eo8T,gaW2[7>P!D6!s;j9Pb5g/fHBm'#3@M8YgdS_m736EmghHEh0M/`mBH3#/3[d*9F.IeodkO/)R'_C@k%QjBP0-[s_!kuCc'MGO8-?B\=SpRi?6[SSIE7pk/G'X3T$c-V"n5U8]O7gO^XB[>7>N!)!1[ZCgYm]?L(bR=3-SE7mb5t(ZT-SG,'LXRld!<20-SeFMmmj%:&G5NC8r23qn2H4\A8%m/Gcq%<</ICu<qMf@S'j/=a=)D.(:FBLQ3%4G\QpZ21tEeq9dQ.n?l$u\tR!pB+Ntu*XAD9#?<tA=BadQ")j"*\%QITrgrhA9fP)Q@.q0q1nQ/-\_*=E*,Z7ckr_JO,kta1g^!XjGB/?,&tMJj[(sLf"R^7pG?MFh\*Ad2:<j^Wq1=>pg',UU7*[!h[$T)5>LC&aB7=T\%kh[<ZL6Q!9b9JYj`E!V@R(72PXY9Y8l#-B%8:fKmo`6oT%86!#o3ClK^FCb&/d3tV]cPMm\2<#4[8jf]Ok]_=m5uT(^\XCmuWQL.U\;hf%B*PA&V@"1_tV4[R2HHjkeEQiFs:NXSmR].f#S?J0(b"HjWhes8[t^Pu`kB'<H)6ktkmW>S(AnlHaVp..DL&d3>:,EjWjHdD4V$#hg4#Pjs)\%)(L<l(X`rcB*@4#ZmX@"Sajq8Z/eKNKCU?+C-HK*(&C\pGGI(Q!jfpg2^1eBC]B_N$D?Ac2pYa1*r-'[/Me-S$26TWJIXd9L7D;IBNu7SX$pqd@eh!fqY6qunA'1p[bmR8`fgeQ:;V@sI-UMGH(l\7`"AFd/H#>uA6\Zgp@sI2rpE"1XE83=d*-+EX8l*/R%L=r:S4'<VC'$MC`QsHGVmD&DAmf)YjJaf;%0b)XsE:8?*;V_%lTp#M=@p:AihlG#ZE^`[)KqHg.Q:46]:luk1lfC.dahZPDIW2?lXll<ha9;RiQT$$-WdOIYOUW6cF^"&DrT*:c(J`'GEteGX^Wl["ouYp2uskH#^D4Gn"T@4V(JVdJ\cOFmk1K>ol'OgD=Yb4l;(irP7Hl4^X"8*hLgfRamr0Kpf_IG'lc9F1np<KfMJLI%q`WlaOA&(X5R<rETZF],s4'GsK"l!5-dT.Q9@6*+n%Pn1o7nNq[-@Tnq"oo8<BCU37H9W&b8\I=e_C@Tbic<V%;$sT7J$OsJJ;FJ%UnhA`*X1Np;=q.5EYejiI35->@T?@9O_L2gB+'Ml+QFa=hIgI8Sg5cNT*`A:`scEGkOmTVfP@RPka!%1VDWIO<rG^"=2TX[u\UcZWE@"SUl6'.GcHb%[f&go$nS`f)RQ]'Y/cG^\*k^QR.pAH6O'GuMYJ1'6Nb4fGY=$3AdeQ`3;6]gb/^Uj@"ZVm=K/Bm+ITkDnq`Ssg5Ml9;1"/0M#[-!`j*bYKb#pr\n_\&2>=Y8\%MF8tbB,Thh#Y'$S,@>gPo;OEG?SHuBO'2j=&4*&[`\$^*j&M^GaIU,XMN;[MX%lHc$sgFM15NmB;K-hO0k:b=AgXh7d'W*.hQ5AT^P^CknuEun;qhk7%GadBcuJ&dk7d2k^gC)'g1h>%"f`O'Yjhh:l0$'i@o\:slb-lO]8);E:bffR_RSaFp)[u7Y=c__B!cG'Y:Y]"E7.:"[3XcWIlNJ'p&LZXB:ZYp+(i+EeE$+aQ0oI_'X;K&8DaCPH@>E'SNLB)TT\kaAP^Q,=;ZkX'X6$JJE_njLdg4miN7(,tHi$8<!:Af]?'V-P)V-.[ou'G3YuU!>k8F9e#sdHgIBGX;YK^%:W?M+pT`k]Lk7BrK[tUE)/8IQb^ODQQaO>Qm_nTY?#(uZpiYai=+XX0R(!c3M)u5Du+flscM"-ge6glm'a'c;g>j&Ol!YeI".pFkQli.Jb[^9Nt1D!LWU&*HuA>8nPX+SVDe>CFV\#6WHN)S1QUmZ!%#L!Z6N5=:d;TDGZ^J+b@QKM[%05(K[Ro=2YtK`"F";*5YrL.K@/UbYWXh:Xfka(r@(NK[`"U7\''3%3He*Ji,Y=lM`2todn?TT"(A<]jqX=:M\U7l*g+L:_M[$=^nN$m3CIK0gH@*G&VtHs";LlIj*,u\qiO,E^]j,F8i\RZ9%BNi@TeT1VZ%fZO[I?B]p@Mm=Z3)+LkfseQ$j8hjdZTtmQq*DX$OfYfQO>*&IFPB!J69AcEGfVirKl]-[l&mBeu<>l#o/W=4Fmcgqlgpd[,_-N0:q9I]N?8mFEk>7]aHr]kB,XF]oN4;T6fOP>?SS]D@4]QG\%%2S_P=ef:Y*27l>a$%8>;L&#Gbc>jUg"ss*m2mpc+q3D"(6u/>0A8_>ZEl);YSN^Eb0s@9Ogcr^AC>=P/S>sI=9f@PD=CP;ru=YQHW<E_c9;*ZN1FUL^;&4N=pb!3S*8q\FiQp!l4kX^gq*p2.:$<`IDYVh?2T8e9M?)Yk/J@<g!2n5gCc#V*e*>4k8#cKCB\jO3IHsgi1@A/s)i$qH8N&+Wsog6N&%K8]Ln=VZQTk!&-U<?$Hp$>!Wl<hr'C,2[5PU8Lh=.^j'UA4d@8/UjP>$N=qXB,],+\]d,Ta^L8";_Id]c][b^'BVAg\r`1%"S%3YN,th;@1>uu43,jcW_^Gr!FAJ4KGPY'1d][`Z#_M9_@>j5JVF3*[<oJsjEL4kWaDHr]MRY]6TPJPqL'Bb;0>md+AhmSZ/:f7i_CaCVq9i?2C'VXbO2+`A't)0W_u>d(_R<4[.pC\:4?VL(!2316j[dfnZN95]\jf(nJl4Fe-SR9;>qFd7nF\Q>nXLFn:C`]*_UHsL!O,L`p@9(GW=\DDH_o^_%A@pmZr$6IL]fJ6Yrq_t!JYkE\3'IC_e3%;.BN;uRNM2*1RObVs3=jD5"bC`-)FEOljED/C`<b_g^^E9kV8F`^I2*Fl)).189E0tM3@&b(e]Q%.L(Br$r$:'=218s=Z-aY+eRAd;n>m7h:j3.6EOsk5%H&1ko,J-7%Ol\$OS/<np!GjlJ(uX<2ScI,-&,-u/a3\2&"aS#ND_DCRP5hM$\><HZ)(Q9J1%*L]8lk$SB9NSe)ddr./Ol3Q\ORfZKh1K4r$_teIL-ktJGQYEE2j["`!E`X@P4X(L<%<qe>[ALA7"9d8?pLH5>HgE_B^0UPigUpRktS`5!^ql,[u%/RRatn[/rk66TE^4?jN%>8>Y!oic`U1C7t-L@;,%9=#c)k#NX7`Ru1_p&_FT:>(.$i)1??jb@?&YM&\dkDS\p2WPrs<dKZ+T\*LX#"AEi`)$A9/:[6;BL@P_^Bf0Ge!lLkB'8'UHs+PR<=PIUFYh*LeMP+Zi@!#/^Qd7^""G4,]TSegEE<&MZ&d:B%VjG0HM!l79h0u6UAYq(RuiF<7AFT1'HABF:G>+$2C0aQk5h^r.CCjr8VkS)cg9n8qRWlSg!jW-49X4/9X.?qfT,#eXMBsUbruI<Afph@]iAIk8<"7lh%?4aVA3+Pf1$=)P8>P'*]1`Ud?5[64B59<!dJ(%?K#;`HM`KW%41QG%[&['"#4)Kds@5-65S-sfbN4k+8]OacTPCL`&#B"a@)maLQ??t,Fn*?uLAITVd?!^nX0%Q[B']=d*^-/TQ)H5sFAOt;2^gF4&\;$a^F4Eno_`hjF/]?a*Z*[>P,S$j&J+B$O5&mOse9@](59qIs>+,h$HAp&Y3ci:kK%'RQu'9(=ENMP*uU7JH.p:_7N1_?qOV.aghYW;GM(Bl@^+(D%\DND?&pRDh-,c$73I$r;^+(C__`M%uB]7EeC;bkT=ThglsR/u,19Z_03]G5BVFTu1];;1PTIT^#.:t7s\oD-B'c^E6TLN2j8o%FSHK8);5Rp8%YW3$Ca9V.132P@Mj8*=ogU,d3qiL9^U@;<$kbCMe<-j)\>ett2W>*DXHi!o>B;#1.VeU1J!jCf*j5)d@5%WlLcBMdRB@GKj1Y_,IMUN4-<CT38m%JX(0A%Mq)^.(.U[pPJS89,*ponK2X5<0`Gg[DCE$tdDm[1g+)Z.1.Xpp\k`%'$8^"Hk]Lp9Cbf?.W7pHPmi(BH89JV25j*WKnRG,9)aZ)ZYS$3]lAG"GH[S7)q.6)?`88.XEsHMeNTRWG=*Dep#LQmck*Ynsi8g9eGG8s*s&#HN;@3p_Hi@Ho_"tp4N/qKUQ@5R(?:d%.e2BHSo[2mJQAnO3)Q7E1Urb#n?g,:jOp2Ybebtt,i"4gY/LK8IsXIr&+RrV<dQApPV?mE47#SJ\K-lfun;6W$%/QR'*Ik"F]<5c.9f-%8pPYlEHh!1`emWp`+Tq*Yg-X<<RC6"Oca-$5Zf-XUl(Qh=Q2c4E5\Lf!p^As19J$r:BY:UmbpjKN7[7MqApO3@_l5li_$^0\J1?u*Z8(Tt?$@a]:CFJ.bk9O%ir$V4'c&rUdMi@"D`"Quj!AYkpQ,DPXj1k,cENdPEKro-QMo[)LW:<U;f7\jS_?W^Y[ru'b0O0,Z4gp-e4`*&EZTf*n%A3@2Mq>6@V6N;1h5c\(Ro->J`dm\)2\tc`+NZ/oK1&&9>3\`ZO*"@ed]q;UZ3p:UOX8l3.^+_N>T";kg,uW"-FbaE*&GkqBiehm<\a[Wa:i[P^Pd&!;r1."/Q*P7.sDXGT;<"'n<W8]JSdI!EDa+e]22+Nd:h.1i'66t)NH<mV[,=q]m0JcZJkQ!!cu,p)W7k3,PFSU&qSSu\M8ha,m*Q^]Vps:$"`^X=I%FHFWDf`&8][ojlso8*d4%IL'5=0B`=XpEMY$s]?XY!%4L!,T.gQs+GV!(?40';27B[i%90)(-+M+i/L=u%3)AU:/Od?[-K1kd>$`q*!2udYRYRlRcpA;`H`WSh3->\W9AN$lD\:poaj2]/T\[IbSdXRP=g'Y\X8^3Gd("t"gMqS;#^#D6gZ2s,D56kS'scGt<=C=1gc*Q&VT5]$uY8bdg\<1GkYqa;R[;Cud?+:<1OsumZs<iLg+p3?>2JH@<<>3pn.[h<MnD:"%r^#>f__jE@QtB+Ia!tjX7_XUHA?'XO6Y55.WV3PH-eV)kcV^U,%AT7LE1a7)BGFSsi#ZSe!lE_n:1gJ%>/hj&\:X&?Ems:ge+3kZ,&`lD=!Y:gA0g)nm'B8FYQpiORb87OD2SYZh"as#=4:L<3]0I"2.]mp;HHtIH3YY;>#qCQ30sb.8l?BK#.k_+^K`JEQVllRA\m+?L35F^o677OMbo$%^44ZSX>\!hjO5@Z6<C$e1fosZ$dL/ji])k1CqV_!rU7<)i/WJf?>C0"=^V26+9nTiKp]b7b9I%YL(!p^!8I;Q=hg\m-7#"R`\=)Fo4AmKA4dG70ItO0KGEqsgRfp@,A&`J5XUq"_P9</pLb$8t@),V^e;Iq'%k/a`C7(fC"$=!ODOA^`o76CgZlGnm2`_8Uc!h84kG(pf]N]:e"%$Pli*jf5QM(aUt(@:O=(H-5\W[C:jDcKp*<$L3Iq/dU7&NOr>5%dC=B'i0[M'%=L,oEb6<iJpC%WbT#u?m2rW&^umMUmh^T6=`3"o*oPKAG%uk9;IF3f[gqbmrZ2m'nCh7^8"&8p]%W38B@h>K*/dn9=LDukqrSPQqUOClmF31S;)td[M<645Fq\gZk\0.tisO/@PXJoq7cb:e"m^*beY>*e"[Q^aMnUHuDRQ]R=W2@4IDbbW$I;A/oaHFcXb0S_mA#.NAJ->b#A".F9:"eH?HJRY/=`^ioXQtWjM,4oMfpTl7Xa!/>h:=MKtg.:sh1QV2M#EqDIpKX>!"*/@)8=(fp:"8,hBZqHO6aAk=8jSX]9++An"EC)6!N%NXZ!f>H><4/1>*@k-$dR!R_krTT-'.Zp.9@j"_S*E[f9-*UG*?f]20D82NE5,[^"$'N'=#IciN!A$h&u&'UE;&F&Zi2;a#Z3SMq]mh&L;G%PGd222r`E#'MMsE%5*1:]cL5G&@r'\VB,@QErQB=i!+(Z;CPkY1"374]<7?rBEtIsY@9<077.l",^!%#/Y'lV2qHS%odIBJ/e>McuXOAiNF*(mRXE@s`$G?a+-W+H(G0kScC#G^MR,.QNs^3u^jLTW@&(2&Z&HF8?2saSI:rCURE>C*DQ*82@e-s#4"Q>gS75?l5B/f"g8E*Y9nn,(kVknn[IRq%2YQ&=4c.D97>VVl4=LXm=Tn,LaWO)1L"n>Sc0hq2N9G\r$lA$U6(lS5&/*!i8kAH5gPLBi$4@Ll+VE06Ff3N!2bW$.GfWq?R!/YcSLUF,tP=a2dISd)$6r[3[^HTR88X1:XQ%A-Og3o^?Ht8AW>*ERa4F3B.O8TqoD&fA,>nYVlMQL/:abKp(;`p@GAr@VX_DijS2-6hU'L0]4+RAu#r&']6:(IO)e<diGK[ghJ8,0X74)#7#C-mON8>R(?XkW@Z.1@LJ@61"Ch1e9@uf;H,l$gUIZVf&nhc5Ti%5PKK!WINH3;laMREIWK$uBfpDF%"5gj,Jg3f-EKe$C-=A"rWn6s^=I"</l2+q-$$PB%a0hqp2baHSHqF"G:.#n,glGZk?;(rkOZ4C"?Zp+<Su#ILd@"U],S'YRH9hi3qQl/EQtiEJ#Q5&F8l$CdS]sA\7jf]`O4IW3O$r;@L$:.d-Zcf+k[\QV"2H.L5sR+Y5CXK=*D?h3L*;ajPIiLMdNV)G.9>`YkMr$*-+YKbV$5`ge_N^G]?8N_JupB,OGAp2eXr#a?1Tl:epo0.gA("n=a6(8,Nb,hr6lh%u'\(rO=<m8M-G:3%V9^8`m:f7]80R&h1d.!SQ.D_$Pf[M%'8(HSq,`>D;O*SUR^[nG^a=&SQ]G'/fln7f^Aa=E%&j!NZ.1uMq[o9F"iF3cER0dCd6%"7YU=^c/?q!k70dI3_BT.KD/Qa-?WsFi]g?d^D6K\a9n+#urk>^`F$_PK$k7_i8b?ssippF"l&]D$gN'\(*0b#MiA0T6a;UfOLr&?qT'Rq+hBjMeb4W@$>lAkPNJ,48)'TZBp,S]LLaG[5iSn\]msKo:<gr[9rW--bWD<u:`Lm3=K=Y=:`MHWnIG0FL[;BpbFq,pebeMJpY4+`mek7;*jG+\clq_R/u4aWk8*HqY@p?[\QuRImZbND79lBkt6A9\pj=jbR,>S'dN5H#!;M4eM@NH+9qVu?#k&ue"q=1&c*6tOh,\&sV>%8RoJ*?@#I9WO'q=Z7b'^>549ju"^$3<,PqYHdp(e0,r6d])G`^t;>fU]/'I%:Yoc0pXA?<=hhoF*e#O(A(&WG,!f2%T\Pa3m*V"P]:8S=1#EDA?;](-^.6K7HunNP#m%R`.G^:XYbBpG<]7-14[3B-q.-rjL7YfQk/%EEZN6Dn2TMH1m\<Wu7^4:U+g)CGBAC!P#g*C22GO&"V`p`[I<=Hdf_tgDm>okJ?F]%jYN5m=p=esA#7&%n6I?qnV(L-Kp;0WCkGLShRSU'.*#4ekXPM35tW/Q[0&fg5XbZsc>*Ll9'qi7M)gao]9Gs^T7_(VEe\L>tpYHrSWH3l<hf:n5A]mA]Q?)L3Bd?Ps?$98(I<R=77=1HZUcDkVk_W(7Y0m._#C#h<!$:):V?X7,SB7IS:-QkX:i0(csb_q]rQY!)a70\]4&:\;d<dlii&E,u!0e_\X]/fa5g781H&mZIg0W(Cti^%R_0W%9Mq<+?C.40_EYBgRf^=C4(Ze1DYTZp%0r@0s)d%<_I-!@k!g]c^"o7"?Ol^-G*)^MLS/.&0)Slf*"T0e?+8;cR'`OfJf>P8OT(2MZfspIZ`\P*#:_:RgX]D*T12<#WOX)r^Ud[oepkYl1,[amdVY+:?WVcmAahZ?.KAefHMpIj.%#J;$pc((q`jTkp)nB+ZL!$r8T\ae"B;W:k_'*!&Q,X#Eem4?/P2`?@]=AXAf1=5BhonNcpM2J`A3&`eup0II.%]Rr0K;QNoi[ilEkn17nV@0C;(]:QiuNWF[ah*]q]FR+<#&S$sYCf>Oro&Z<I7[WgMm`mKQbLC,SaXu0a`"aBJ(C5C0OY-+g(Ch8M#PI1$ku5<*>Aj.MmT4L+pCR7j78R)i@Rl),Q7G8cGs7DfM<Yd8$2DbMRV7dKa6ilW^&:>Q`2?Qr"8VJ4UR_r*G+%!V<JZVe3ct8lscjo;>N3)^lt80T^kC;JG1Rrko4uW.j8l@k3t`&fn,=IGjcB)4_t0Gc!]'9OaT*Jl>g]"E5'=7eu-aL4X\psFk`oN$u@Ng].)_(G#%i,@OGp;c$gK9YeWI@=irG1lA=t3kF%W(rO2TL+>Mg1#7YD3okBM9'h6)O-n_E'mF4:TCtlTiRd1XFa!fr\XDS,IOeVLdSb/p8)PGq%Mr07Nf%'5=8$5?QoW['6[<\3rWo$<J6UPOM]4eI`*l;3`J[$PPX7K+j@MX5c7^DE'4,P.Eg"EoC+ub20!-ut+aNV61d8JlmX]&l8aVl+i#-Zm@"IcEnd1Q2;^3f3W7pp9Of!d\"ouJJ`Iq2#EY6+7mKg9u3eE$(3e6:posK3"?g(7?p>GQ8lNR+W2Hida\C':(E?/eT4Q\f0NPY8JVu@58gVS.i7Pr(Lh^3TYnn\'#FF&!W[F9UPK+>%`[!Kr;l[^S1)>I$-Cf=j.er+Ob._'seN/k>ksg_L)J8BO`E1Fj&(0FS:K&<Y=@u@63;rNHmLJ&fMjonFqdV+q,$e0P9L5@booF!D4Yi/hMTYF9?7RrV$_kD6LM@D@COPu'BA'^'Lh&'sBs/ep#fL9*V1EO=##sIlStCfZ=sn:%.Ur[2sA^I+H?Z>I\hrqcPeg6$;qNu;:EFi-js7o)M;$V>#"R>nf/'Cj\3nJ?bQP^R$$jg%Gb88,R<Y"NJ$e02R`Q,sI#qJ7l]p5_N2=,SqtXbsk1q:\>L)f4giRtn*quZTC3P\ZN7u/.?Tl84IP8M7ni2STRZe8p'I4smee$E,JJKXE*u%VZ32dGcVajcSe1Qi,"tYs_j9Nj.>t1g.u*G@Q&'[*'ib=GU]B<Z2n-LrsZR*,dBte+O2:1:Gp;*&;K>,e(t/B`:rcf](k=SkY'LH!>8<S6LQ^MMrK>d$6KgRDbp,.c.TL-e)hQY%^!?l`'TX>t`%miD,)P/FXmPj&r3-=b^k9g!kRKW9j.DjHC5WF80*;XQjEAV`e\;7.Qq0Ee'?d:,GdhDMpi!8E)LoA=3e;?N#LJ#NGg9G&Jp$H)Ulq#AalCBfu6HV1MC>7>eeV:sZ).3PIg5E.$Z4Ln.,&KqO0tir1[Ak.@qZ:aoP'`MU:tpmqCk3n=lHn^GiFLdchBa*Sd=(,1GB?L'd0Ge)KEaqLtuNK[tID`cER&8rd^-.cLdi)eSmEH!`1'[ggu99dbHf1]P(_)Mn<aPXGc>e(.,BsGhtg^FPgB<cS`W87VL?@]-RpH9SJ6/K@Zl:[K?[AnOrO*,7+_PMaIMkY@hZ9/D$couC"Hk@#2su(<I>3_IJeH9Hqa>,Nm^7)/*`%MUKPRUI^chOoYH9.Tu>A+$g'>:Rl$1"IrYe!d]-H'37g_cjV:[)R7[pWT^,N.d==7SPM!Eis>gmNqj)L`EL&*'/:+1`T>L"8[FcnWAsZ6+OO=^UmFS*f,44E=-)3B"PBVDbY$?&/=_RjH8gKuE2#ulh2#kFCk]s[<-0!'s&4N@dhZ$SMU/q[,glbU]=%det,*<<I@"J$#K@,nBc0Qq_3cs8fH!N(g7-K*%'Mq1hX"VlopgJobc%Mf7X[VmBtWD5Te=uid@#b%kh;>L'(JWs6h!5=`J#kn1h+CHKg+At"QtL01kNR3'@5:ZJjqB4Or>)E*1O:bc+V8Pc?!-&!Pfgg<8Cs,?>&5:j7UCPi)nJKk#ngK*ZnS>1qZCbK3:qTl0.P:X4+]">fJ^PGAcM=IWe,;](qAV7p(88uDR'^/7"KbK=!>Xq5!AVll8@ii2)`lf$CN195AYn5Pegj$s#dKh82=,HQ65[;m)L;jV]/1_[R]XGsq5JFP%X,Sjq_8YL9Fpt&e:>mmned_J>DT7at2%/dCPpuM,a"P?giXM#^<:ec4g*2j6q$N:3!Pu'j=\hRX9.SD\frkZ\uri]ZeFMfup<ZctK^WW,OX<4S>mk3Y2/=qREM?\3P42hXd&66QqDe`C3RP_S\kFK`V/bg#l5UtO/`a>1X0tBch4^;1rg/++np4Vu1HGJlf/^n>8Pl8Lk<&C">@tI29Dt12os[<g%"o3_X0G[Vp4/WJ7OrEe,_j`>&FihBJ'_)8%]T.Yr[uZu"@^g(Z?^nUi9*fLD7jds$F?'64ug_m.3>IquMmDj7l+^g/P>F9O==e>VRH41/mYf"],9!J7h%?:`@g.s$Rl&kQo3V\5?>T3a5g:Ol!%,DC`)7-l&]#2J;OeoNUnQ5*p=qSpf80M(lAWD1Vs^eu4s$YDScU^H!K:c.VLj\@?ZO?mgt2@$.lp3;AbB&Su&CM&?=TsstimSTrQI!gX3Dt'$Mcq9R^b)/RiDUS1=Ymp%a%7IGMq/YKI;ti?cgsXf!7o\m$GcYn>mLT)>8Dd=PQ_NX%[D)e]&kEIp$GZmIL:N'd;X`?$qGrZ;Uda$_H#a3LpUH*UtHkoSM_IKPU"s>t$4pV]qiX!ea4XX&>a7Kam,,M8ZIgh;Db9Z__XhtU,S>t_Rbq%jutAM.k/YBjt#0f;EtH;G>j'T*0^:OoeRh;<=k0l>A7%kILCs5edd.>AN;#,F.*c.G`t;=IN<p?>r8^^5`M<4^_#Ea"D!mmg\'^"k5u.LG%n[m@>\4PPoQrM-6,[R3g\*8u1XG-i#ahT(<L<[3[:&49p.%Iphq/I``)`/T2*0m5XIA(\80<nh#k*;Wio9J#EZ(f/J&gjQ0]r>[`@"160*c.m:e2NBOG9Z?*N=C2M9D`DT^B\*EehS\`.jUNA+36bc(ToqJ#misE+ZKZat"27#HH<P$boCTUHNaTV+Qc,$9kX0pI)cC>pSl""Il%R9IouGED7a]id#1h#3/&:X2KjWWLg]Rn^a"g37Q!gm.if^7tWnIG/sqp3bjg4q8$l9C\7/MDd_[EhA?;o"0BRmTN9<P]"5##580Yp/?&AE=TK&</dcb%*&NQ]/nYJ7Nnml`E]kb;/rs#M8@\c`\/e:@MjDXhECm[A;!-""fE>5IpVZG!FT3"_@f%'Xn(HQ#u[&[^6"(Yt\kN*eajOfC7m?jh6QK)t0meTWq(o,J-n/VG!N8P+muB!fe-JS]gjB`/H4DE-qer0j;=[M\7IgY(&fa[X+_eAS[E+^2$#]*Z/smW([A\`"%X:\;3`#crpZ_XDkZ("ErdS!)G4NH@Fe5/M2B(U!\/4S\N_Tr`&I5tq!n(/Wmd&/n7\E@$(eS@CqM\`JbuErF4%rFIs6T7WID&_8V4D13.NPGmWs)W$!!S9t-5<r`V_ud[/Mo=CCgfJZ:W17>%K=uLIq!`:9A5f'et*_bj@3TQN\&Xg-Jg;k*ghCO+;]_PmFZI:CRnP5AM1<R9Ym`+0!csKe$LMl-ZlBHQP076>K9^+]%sSPZLVr^et2>BH$]&Zau">IG)ighS#XMo`/?b![ugCa8B#[@C;>=!?%8HVl1LP_`7Okes0aouLpWV\^g>gg-/$gsO,W`6!d&W^<[SbZa"`86^4O6?U2.iR\V#iG@A<UO8*T[XICXE3JkstgTW54$c?CurgEJsikoI>''MaKKF+Jg+pP"j5$=n'>frBS;mNY*^Q+jJH)S`WHSQ?M'P0nC=@0fa<'RbC7!)V!Xi"ZmA<ca,(=S=QQF(3M\3V(`VL[]_^8GO/H=/2g"601YG0?QakU)#Fm!bA+jO^>cTtuXm5FIpj?We::3fJ-3RHsrGBR&^rnjjM?/!J?=&\n/i-[MG0V]a\J3W2SHWq`Tmn!_=o2[UM>!3\M!d&b,Xf>.8h@#a2>4H=oj<YlBQSTK0a9[ueG-[>riTc6j/q5TBq>dK6+X86440i[s%`."o]F!d!\jQN#?p%TVucr>[O2/O0f0Zo^;5*])^"_8EhBWRS_)GD8kEWKIMQeb?W*4e'!)!l+B23<\2Tl(rP+8gE;6<.3)]VIV*@C2(O#RD[A5h%3SBJ%(b.*3Cg2dM?rm,4k$+&Rs%R/1.Qg]dDSU"Ep9<rpaGU#Ueb+OU)LROLeCrT%]&X<)5LE&!..B.]hEV=DJBp"LflJ=T@TrO8K=/F!HhW5\#-mk1J`7DJ3rijh.ab8R+4K=+:.R-O.%3Rh97RnNlgbapXH:ZMjW7M#,n\NHm2?['99-eCn"1I)sYU=u+6!;E\gZeXif:1s.<FE*q/2>:SIND^Z#,m>pd4fp@UeAMH5OrU!Oj-qVW&Fo!*Jt(!%_^9b/Y4o'OGN[(:9CdGitE[m05^jSf3=m:iGKOmj)@5R*o)fN\hk*25@tK#Pj5LOS%\*/Fl>9sm/7_?aYIAJN:_icC>k9aLtJprQoB^CHr9UAoilKY0YrH^4QCi!g+iXh(5P:DF.oYQ/*`f@$\j_`%qAqD<<#rm%e(IMVf,->4_`DRnBiY/1UFXJfq\tq_J[Wo<i9p9A$6L%Sl@;[,WT<uHA2Bs@&fMTDp9;M-qr*&LIk0T.6DBDq9Q(gLr(q_I"kBA,'1ilB$ufX:F?GFr2dr8Nc5UGiJA;FMgW3o9FDR9e!kK064>,\OoBS>1C,;Jc[9)5UYHrg67T"cY"uHej+4S60rncCT#;nLSim1J<1rfMrAL3(::l1l#i_b!Y(@&)%X>(MKd#"&M7[Gm1^8$LD^:.!Y1BIpih%/[c1qEC1L9f)91mc@f*EaYhY0<KI$daHQ(=R(8]D\D'U2+s#=N)me8;l%lRIa(cQY\:*`,UaZ_,BfMksmuoSq745>O6o:3elBB`H9q^l-MGkq/Gl+#IIZOEF]JR%0FlsFG9G:Eu:78!aA_K:;G+-2g!PS8<8?iutq(o*C/1O-@XS2oaNNMW9=X7f+H%@7k[[7WA`Il,]2X=ag,L!h%"EN)bMji^cS"6U=%,Hf"tCqWBUq?Eqe)-r`_'VC.,]Y;q'0l_i'5,m;XGr^s!>Di1>fK#PBM/Yh9EkUWtN7ZmE8UhJQ]NgoUKsY]/uG1J62QE\'&CVWY!0WmVmR(DbbNm+Lci"&@-.IJg!X0]/k9WWU*lfS1>U$'?B*FCq/@QcG?KY=*d8b?8q%M]TI<*Q.8s)uQ=fGB!AM7]%#:t4C=/<&j,SfVIS]"iZg6/,5*@pLT2+/0._Xt]fp%oa(,e(>u;)Vh1A-hPU?nHH%ilg6D,=)_1V@SFQYD16&3"iZU2A1P$*H+pDp.J>5<H:e!!@YB_7Lqn+s(HS,!&3fN#*%]oW1pZ/E/e,#\>!N74<n<DESL9g.!+;MnK$j+ju@Su[,ZSQlWQIK\T8BA5*_c)38W1R;.M-g"%HUZ[l;.%_Yi+bJ0?<haKLtI9P4+E4pio,Ar][>Q[.jq5X6K*[dN,BNYqBYu?92@s3=(\)Beq##L%.OaN-dNqT_/[TQoFh-`sqc^gu.CqJRWVcf&%9bSZJ:9e=+fFXl2\<W_eDgBJ`hd0_Kl7h:^".8;gq:PR;HNa^_H*12A?]ka%m(6h@h:M2FGsu0t'oVD>)I0852Y?=Y*8%jfVnl?s`#R/k,4/_=Uo=skX7=V,\5>g2b;>EoO['X(4iO]5$e'^Ur"juRP0IM2(2\QG7gJj3XmnNNOcsF@;5aK>8g-Y`,ah`#,=XCkrNV9S!@B+s^E"SqT;f]Yti-@4mlU"V.R(m:5,0Rd/'U=M:aTPDgC<)$r(#.]g5K(t#$cd\UCOblYehk0IXbW<C(`qLKF>8-f\r-U9@(-q2>p(C2diW#]e@)D.sk[MB9r+mZZOb=t,`:fEOIFA:utMk6eFKt@g'<e_n9W0m,]gFi?%=OI?E]8AF[UTEDn-e+VoE6r@K^X'0[,7GP^`js<EIY[KU>gYn;E6GdIqD&%-;*^@L@RFoTKgU95*d0BcGBc7j"r>CFY@S<1[t5)d?+aB?fD2][NLK9eM@'&0+c.LlVbN$g:IRnB^<8Z;Y/--G#PA8Nr@;!9]=/S]Ank!>uaNiqQgeKB%:.W-08G)>7-NngX/7=E?O,@0`?N4WafjJjM0fD.X1e:8^HIofV4i`o"u,aU>=0BT@L0X*nh!oK5=*nW26t?e?K<oa&eEmL?=R5N-r+Pb6s9Gk:9N'.UcHIj&h%D>gjC!#V%=2JM:<iT<giQ)md4'C0=\[iK[-:pn);IF=et/\O!P3CkV<Aama,[`rE%>LroGEKP$;K9:.MM0N1m&@LF79i5*HF\fJ=<!g70Ge55e/s4H:_<@[I+sBA*r>drZWMjeb3*,TrDhARHq`TKsZP6NpAV?2X''N!"Le*QVX=K9G-ljai;M1lTSS9a*iG(W\cPJ2iD"+W\JPpq7TU4uXRAP5,g5:,EQW-.^@m&fIdAJZ(lbMVrEh'/X)Gjrdqu#b'qA9f+)P9$Y(L.qHXMejp@I%J"BZTXn!-e,/7\<a%^RrfnT%)M3&Y;;djKgX;S[dksBG)>;#\$M%3KIj?af73r'2cfr=!E0FqB=Ba`(u[I!Zc7&E>h'_Y7V[>*ob!aE]FNAj1Ul-kA?Qfu'nt$I>mO>cscmS."+R5dIW$d8XZPGctGkE7RN_m'c28[`ViV+CUFDbD*oR%dX"8f\EQRHM^pb7g5mFBe]r`I.)O#55/:'=Y$ELebrj$p\QBrgKm_9308?:$@4\@qBu-3T@<5qh(*A!G[h=&l7Y8FbCLV:$?[VPu;W@lbB_F*)<@\$dT-F0K9^%??WS,ie3]FW@](.N"83f8lr!;Yu3`d[gn9!pjZ\AT/Mp]/$@%C1;0tcEHc!YhK:iL#B)V71:i0"e!gF^&8!H2=#=e;Fg!K@LM@=7YAGIUKN0;ceM'^=2nn):fb-]`_=spbS@4[_mXaM;H3\iB30,$*M4%fPL?;d=622l:@fE8gMeRM:6l(l<-oli0NIF5cOi\o)0T>!Y?1fMbd2IiUR*9R<gVc!YY2"/EV="&r1)I#2hnP:>633^sb[<Z3/cmr:^.+`'5uJ?+S`Yd'X/&D=3R(BkDt8.dprgZ8<oqf51l#<+PE73XU"(1(^E$I%S>\'I.L7e.s<e57-,X!\u0-:^#L^`<E\<hF;SB$KW(R)dm\[#*Q,:rRmAd?S$):K!@,DiA>N%#Llom1IiQs)iaI.NZXl]guZ"dMt:X2rbs7V8\sE01`[)WW!p4^Y"+F#bm6\e5t0_jl]+jl$"ZjE#5sUkf*FJ\Y8!M#GKNjnic'TkTZ<3+u#l4a<hj[OVha1%3]Wp30.G_&O7aQFLt:iP@F'+?:E`pnn?nXXYjiS9'C](PYn7o8oNct&>-EVQg(NWk?q@.19=m"Kc6\/0*?tPGo+k*EEoFUpa^"1_e-p&`m.R`s6opuP+aE;m':U+70/q5I&A/AhrWtOd'p[TO\(YF1aN<oF]RCL)#oPC"o+4m*ZaZ.RPBTLMWE?7./'"qL*QPt&[.0%@`91^rarK][l=kcfJ\_u1)7<Z(4\'?G+`mOqR'u+Li2[;rQ&m8ic8<4N+2lA4`AmB\hE@sj_Db(!8I(@O6^N7S9-W*W":rK.\Q;6_Fb:0.u,IP-Lr`GE6C+&`&!:bbZbTl"d-b3?(CGp!s!(%@9"fT:f&c0$D=\IrS]`TP8hc7?j_.D8*F)1N=35S'?OkPZGLWnrjmSE@?7T:YWP5=b%%\l(rusYKlW$ph^PY,>$D#/L$ocf\puh7Q,#2Od%,/t"W[;MK2<a$>bY6[n:2*!k(+i2+NHQ(QYsos'?9>@KE_U_L2@*`XCVcBGLijF(GkuhZo>73V+erUhfQYq*ka'-:77:[M7DT>l2185YP.FAlO]GB0fHs<>O+-^=ZO]9B=5K9BFjen@\<lc!gPO2Z7KrVF6c(HhX'CrK8L$i,5%i^O_u0hN1!+!4>-Bqqlk*rpp>)5:g^Ig0h(RfP3SuRP0Gr)m@XKdcXBXCKhbE\?.dr+"Z&[oT18*8ZYH$Kl3JE&>NZJ%on2P2491Fs:/j@;,^d]r8D7Eq9gFs479r<#""<%q0P'=Nho*?T_J@hKMtD!D\OMOSgi!B:<-N381P.Hd).:u$KnWsHe*=_5pDFO^lq+'mo19CVfi\(54U?50L`(Z*+0,(43R]I7i\GcId8gD:+i8MZ$0e,QT;H$X-%+r9(EaVCktsb3L'"[6%O%qljlqG,:GMklk68VtBuMg^!rE!PHI!Z&N>-Qp.J"utb[+NN0-euj:sk)APG&fX3pC=t[8Q%Ons<+CK_HDu^]@d$b6.\=?5mTX>Iab&PhCQ$:uXKs-3'9JNR"#n!EN'\LHmr;1+!@A#].*/Wm+rY7>@\[:O`!6s=j@\57e^j9fQ3%Vr+R#d)p"_NCrAh/-ITlm4qM@^fPb=FaThE5fiY5X^j@+835b#??f6['WmNF?(cdj3'aa5FtUol9NZIl]4A;65>="K7I-mH]-gkf%u)2)jDn(?NsrmPX#<:GJm+O]Q6AfT\j34JWm1^"*&,;rV>"UCQ`G9_>Ae1VqM&OGN#8[uf=JE@OE6uARDIn5"lTO]Xf5_g-8GR:oFe7L,a*%i(HK:KK,Z[hQ:#<e@7TSf06=SY<C6p+fd-2c7PFro3_N#^dbt(I/s1l?-mgo+6d.7d8F["8!MOJ?IH4[I@Yd6/)F?f0l),+WEa4HgiYI<q(hT)'>1PgpA(d*jq,ea02@oJ10l*hS4tW:;(X#p<4hqgmRd7PKESDV=Sj\Q:<hV4L\r8Eb5Q4g"29&Uqk^^X"\[#5&Cmm0k0?#oLcdZf)bKAB/KhOn!.^%%TABVIP8nCfmg,s]UeD*SA#YKK37sM7?b:c_K&<_NL&&LaM3*no[c<j?Xrr#\1u(pC#ESO58K$!L"jV&u10D9fW&9Oej#2[:E1C70TE2[Vl?I[7(8WVIMM0T*N=KK"2V&,uKaU2Uqm4pCSK3-)+g:l;)l9Pke>tXcUQsGiA@k`0V3EiY8F]\!j(No2&c+A/&BBYtOI6,jh`j1\Gh:fe,ZX(+J1c)I)4AFN)32iXB]!J%C>$UD9gc]GW*@**fVU9FY`)pL[a8(p754iho]85%e(3<oG'cNk[)+MlLV#G;sEL.Y>9YAMG_+!$X'/)#<Pp(-9EU33?\7'n/#N,Hm<AA'dZ;A]osOc/_/:<h`&mJ]=)tq+4;S76/B8</d4FDVOr5]@D4+=^S80/$6'4daL(MfH:3h7)8P^5J&:+%DFaQQJYjA2$K;\i]=T/M\(E>(9"X!YUmuA4rclUpq_$N(7*`ejA"30_^Ib<.*ZqDIf*D0&Um")!5<fnm/Rs=<e:16b8B+qK`[Y-hn>Pq_/`Lare,O8,Gs4MG1&#83X.QM,C*sqj#FEU:J!Qn_m4<KC$,`:D)*?)F9@Q]dT&u6<TInX"+?=PV^G9'S->SNIZWBJLn8\rum=)$u"ApebE2&rn%*1[mVAcQ_[2n!!*nHQ;JGJ(G3As`9c$Xtnm:Sm*;tqP-2U5c7%J%$ATLegr/W!pm1-W[Wa]e`(S":c8GZWjN#IB4,-`+L-`G(.`&Woq/ULdb]K]O;b)Fa:t>`+$0L%`V.T<S'brI<>P\'AQS0*`fkO.HQtl;sU(Y2"LC+R)ka-$G+^:BC0=n&D#hY$&nMV,8b^4gn3`1Lf#:ZgQ2Q`.DODWlL7S\b(,TZuG%*[r+Zh[G!Io;]=!/j&P-opbo:#Z`q?V@,s$1n%*["UW)moE:Qe,`A&A.RUcfjCfX&Mh*"eV\K+9+h[Jq^;XNbf"opb7il55=$2:?L:E1m/OY2.!7V!3QQE`fLL^=ut%f4$Lg3>snkZYSNtpoT!NTgl]<AI$.*;u.60ITD1B69DQ&>N!'et">aJTpmdCJ:ZWs)VAAuJpT=Sk2aVJQ5U+^Z3BmL1(18fgIuegII$H'mCqrI5dN=A=Oi\+E:U,bkXgjX'#AgAAeWF$b2?Pp`97@A\nKuH>_4[(_ZsXcdWb!.1@;^9#pUGa0aXLYD580_/qR7Bbfg?9b378a)?ZhVMl+cPGAL2q(]U2@u&Qumfm/G4%n'X[])qk'EQ)U#>EApodM$@A;..4`$>>kaZ[I:"'YJ'75c";cVXIlbk4CTip?:b;%L3JYT8_kU+3t^9hQF(3K;E8OKprPIIg`^%JQR+:MBo#c=7+uF90AK_:k]KoJe3M\X8!*7pc!^GMHX!b<#[+77QneW%5J">/\oElnP4gZ*.EI<#n-aEI%W_j'.Y5u+l8d'p7duk?qe/24"o4&6SL',V$:$R&F6*GLjh]n]E<&9nB^=;QDnT3R$0pJtD?q4Dnsr\@D0&k?jZg@n?d`o%EW^;lk.f=>IfdMAZ2!(Z(A"Zh1H(-_V['GHE,5^sJCSKG"Ne9LR?q6!(b`tfC/6Gg,NX-DebI/3!iqiKkcX#XAOk/Hm($KXWCGMU%(;Z<>]J^O;KYn`?,I-Us:rp?3ILAB0848pf!gKc^aEPRi*_DTCb=KVL5=WdmI8-8l,aiLR7?'0F>NS5/q:Sp^JCt\J*R^G)dF:ta?8dh2]mP&2a+Pg2eh@gT]I$I71P3a"_8=bq!JGn_,VT"QaekA<A%GJ8_gf=GIl=C:R_?Jadk$?YM=+Zq1o&,;1Em1lRQE&chQQBEBsCG%M(r-:p410\dS5%pHf?8@8B5mmc7u`B5_N]eaQ!tHZ'[Oeq)h95L&;FY.LDFmEZH-:.@CCm3&SPbVch<c]KjDhcBB,>DA"hT)!r@?Sq"JAFQeS<^jm3\2u3:D\'K&RjI$gILlhbdr(:ej_t8^+\8[p3-7U/a?!=n`ISW0YFV]IkatB+X[6_HMrhp+Q'PE,cL4)_=t41$[?:5?l7%bTHuUb;Q+H[Tb%F6tq&4^k31R5)#.'&k3S0:$FQflSOju@5[fPXsCGI5<qU+#jQ8VO&5B,[?$OE5$_;*NrJj?9'+@ZG31@eE5cWh"$uDY,VhHKO.LCaC1T,\.Gh\JCbQfq;/X#C<Zn\J)^flA5F`!U<&XH70nE@"92htO#_[8`8TZ#KXG4Z>"f&8^Af9DJlF_bum>?Qt2NkoLL50'C]2dN<hj-Ooa2/2L4SaO!@l>F1!oh-<ZE(-%uF1\Oui%/FeoCec`G2j7T'7PZ/9ijZlL#EKGU)'^<72$k*\9>3B;MT\'9R3^:ShMQ*r(hB6u=KqrrNO7N+*g,&W^J#L<$F+Q(+sh8grLgG+XpYf&8;3sL%t3YrbdFRW&#8_`q_9A9H=V0N%d`j#%l'&mY_V\XndfVs[>in]#"$uoB%dU^PWop0WB)'Wq%"0Hq2K_K?NOn37efq)0s:uo:mTN'?KOA-cpMS`XI\LO#b=Cqb9L2;).5n5QOC'4ed/4BeI>[Y1JIbVic6ojRCeXq,6R[h)rT7%G'gaj?8uN72c*ma@`XGM07nVE4-<-Xjj&?4KbsZsYou;[L(G_1rU9E`d)@i1OQ"PcYY>AX$3\QG2LmI;@i6p.-]@ojk2FTmBG<oCP#@O?/]\Kd8N:=Jh\(.A1d]iF=]+H=G_r:Pr+J1mO>cD-p`359fg.RHLATk^$9r+j8F*f(rB+MWAbL%@2+BO)-t>dMD5$E.st?3g0#A6tPk`M<-^*`EYlRIZ2B58]'E=<)eAk__V$YN6oA^'p*167Y=8m9YZSYHZSNbBnRfQZKYOb'k>XQth5S)5\k@GJ;r9i]3NY9BU.tb,#+Qqc:?@lRuf*.=nS;gHVr6,]f_s/DuAl]'T:c8CR\Tk!g"to^3irjgaG`B8=omBTa%$[E5kGDSk_HK"o27p$!'C>1XW31.4JV.\h[o9qHVCRf#I8*n$$EfiK(r@+-!5!([)r*5"(%HDTBhB4-%?$Uk8_L@QYkYC,o\6gkhtY-%eRL&:7;NV(FlkYUrt=L;h9TMquED5!g]YP0JT4j22]B-h>oq@;s.4#%m5E4-[j#NYnAo$lKui$.HU,-S_-2YK\98@E?>_.#4n[uZc-6Wuf60+I\cSkVF+g9.H_SHWMt&%.s>pr4roEf7/9%LGjMH@:%*j`=oD3,D)Y?@0'n(o-E`C.;q1[/EY\'l'^R+%h4qU5ph"fkV=8T[=`mkfentE+T?=OB'9JCJD<!Oq[NE/VGZ5paaMs1$%mX6g!R#0`s-=/dPaM&8(OUT\K$IttgEdl-,eO>1d+,[jH;naR$rhff?K;EP,+#M3\KAa+++QO?s&i4]4nZea5EF;V<ll1iQ>/m1$792:#iL[]Y!I*+t5DiZF4k2ttF;[#SSu.0<W!9\&OS;p((TS3/kTj0K!88.6G5OH=Y@4reH`[TE(Y8ENi#iJ%gR<8"\%%QZ.BI5%A=94Yp(l(cDNS;Dq,1jS>$GY';TL3(:@'T/g!!?mTG4(a8Kps1kQZI?]db3"*8&Muqm`>B-Pf^OaNj-JS3,2q'L5HA)NbiPDaS-h3hbZL2-#\4`hJuCBRu-5:&`jL)>/BnOg)Lb\`u7+%*0WY\>-MGQ'=Y'VKskIFIRAqMRR@7cPg_Oqtg[9uYQ]eKGqDU,tfNYe@2"<l#"],E$e$>Wl+mBNO<'eG'9Nhno_NcN;KH8^:t&MLO!`3r\X_%_L6)Nat;h]#RUs"EqU']8.+F(oQ<Ku-8\LNP#"k,^SdE<dlo[BV[c\lTLZDZsGc?YZCo9Lj0LV9*jJGFT.;,cpmNR>F[1!fG5/C+g',eTmNdoDIl?$hJ^jUlXpJ>'s(V'9pH'Me;Tn2/)FU8uY/Wm6g-QuMKXQO;SXb-3H,gHnh^mgoh&Vp[%kcmj,N9;-R<Y>i[TUn%N*q_!P]";'\T@:_J&9\Lq.M8i5dOkW0`>Ve>pOM%"iujnkM/8>Cl6$(4k4,_Vl3X6$tMRg]:/K%q_ha+(##n;^4d_q1[V4Kp.K'ha7t6Ij"kD+&kma16"$>5AY,H[Y]Z[AluO^ulDC<R:qo_dg8+?8&Ao1hq3GG%1L9<3<&k@".(-0t^Zc?`Ds;D*k/<_RC7l1bKf!ab"M02OpiHSE7f<W2K<d5kjiseL*nXkX>rs5flYN1H&7JlSc]>GB#tND=CN-sf4roK]L)M65M"!ErQ(<s=/7pHhNn$kaJ+6AjN]bc;*]i@4;Y?i&k3uDnN]*W0g8P5a[O5^l/GH*'Ad?W@qN4_l5TiRR,</9'!4[D6Z\kcs1aF%Ph\")90^387K(6SJb'h[&gS`0]S)'ZZL[-gY!dTm$m.]Z@>K%>2n,fknh)"!.lbqLU/E<[f0O.DFro\'TR:Lsa!"MTi:p@eLc8+?Q__riERiLECR+9^/7nl<8D:YLj8rmL'b&;TEM"9#LA_.J]m?DiB=siighAde0;IFN3jH&B,gp+5GM)6p;LO?l:FI2L\k4D@EIt_/Psb"f3:#HU3s&<RBI68nZ5E80]S$S(fN@<Qt`\JKup!9B:]?^k)TPDe9Go9#/\Z*\ppn`BF73G*$k2"gsu+.p[QuuMZ_r^[H-rDF[_1:be$2KTmH[)%SM`i\),uPj]\")/1MF$)lh2:laO)MeH7@m'oPRbV@9038sT`cd#119I,7&Id2aj*\]m.PFgb?kq'W0'>YX),)hOfFIappl:/:CcWMkCd-&+k((5ROQ^/1!@:<T#iO'beCg*(U.P"J6Ks<#@WMs(?D!LegB>W!brCU@^5T)g_o_<X9\*Jk[c[-ENNOAuF;P"[3Decp>ChKMT#$h9/-.a/eJmeTfB:IdimJi3/]LJ[_^Hd=.*&/8s%PGJZr8;Vg;&mVpDd^J%9h0Gg>-ap`LbO@B[jb+3j7hR^,8U?MdGEPAsa!18d=e@-FNq\[PY=@Bn,a08_eX0-TrsB$cj0L`p9"$_+]T/SWb<Gg$Vu7]?P79e:nN%[[g%f\'"GWDRZ=7$mX4kr&O&aFnEf`)Vmi&0MB]ck#(#QFUjn&jeH3#[>mIM3ko8/GR^ldj%a-0uPli]n<>p`1hO(N6AXR=LAErH[E1a@fJ6DZs,WAnj>S'8t.5-:QoF&^,>"tfn'g>hBMhI]300c_*K>sq%.-WhuJ$+W6gO5?o"ZV`881*I<dT!P>568>Mu=S!UsMNB7nPj!ddSLI@L*1<SLF2W!deM%_4aOht1q'Qeh,j-8!$H](V'H;Kr(iRWBH'ZMe\4L++C2q[\@+h#Eggu?NdO^-!9-')`H<@+d3^8n"OlCj^72bfL?jE@-6Op7Deq8Sd>Fo,D=>uoOOo'oWAa;9Z\=c8"q`h_P\n1Ju>5IISD]cLp='G8_LdEC,GJOHlT[TlB&a'K5NX>7'P;8(5&<h'lU3Oa7[G;ZE&9q)]hKT]ntr]`8>n$V_XO'k'BCBh>p$S?d$s^mb(j&<,_!DO@k1?oBp%E-q.F^$(d[AAT,fR+ua]`iA`jg4_Y<Tc,2DRDdJtq>0qe#%[JSmF38Alr3Pt^!Z>_G0qKoiT3RrL22KB+Et-teMV>;k&9M(OMa5NT6+M>@hB#'e^dm#l4qZVQ`I\RIiTD@*Mg'HgOt7`,M=r:X\PlaR%ns!lNT50G-Zul'p@"b`U@"TKS\>-(POH<$A@%K#m@$Ua^Ik5ADYL'`9NqHp_@LH-obQdJ[!q6.[@0/1"(<nWpFr87K]\Q9(hC:Z=mPQ!',CU4=*?_sZkF-j'UfS!>.73=:6qf+'Z"gn;8n1"&-ke[76n\=4)Z*$7_4_e;1gWm]<<9]185_O;`^)>#9sa>jS*_>eFm:8l`cD7:l?'Vau!Mn:\A6PiAro;)84D>;7NZ>)iQ'Egc@KujEq\Hj,V"$9dN&@pcFWe9uT@^!d2b\\u%YEs4ID@*tuJ".-Z\qoRkK*YdU/]UHuf_3hT*in@'=\u1o!05qmPJ[2CWY[fNYb*i4nMQP83'@pjus^$>+)3f/DuM%s\CNg#`jP+Rg>Pl3f1/+5nEIUuF`_]^^'EVjU+!)+,52@Yl#:\8:reJtr(?g,J$(VI,i-R<q$f'dqWLTZ9HV><\VPH'ln8QeNMnX0MuXWT#q2(W#((m`#J6Z();hBSoWVmiWhfo,K;Rb@&Q9-R'K>PW,I!ng5&s[/2q:\:&BKJW?dhKQXDs59K`,1[lutX\H5l>JI*:KV<-7`7K#Oibn*Ckio;lYhK&7(8BN<OW8:?OaY89/kPVl^=T?*Xd;#2tf*B+$/X$O6#FoY'4H5)LnRWfXGPCLlf]F6[<dfd>`GEC55V/S_r)#<ZG6S$F:B2_r&hjHZ'V1iV,ZOjjla?klh>ImikVoBqC?/0L%_A&[+_Wf;`"fKBjL\41Q*bAr?eVgb\h+H02VORZFqM05<TsN:,pHd'2N%L[uePhA5i<"PZcWM(D+f"ES%2d#O9AI+0;qm<.8S]lkuJ?Oi%X;$Cu<\+"KG+;KmC*h4N\EYGUk9$J9Q7-b9sE&QE^G=ZIrTrKcXJuhmHVKBt(fpQ/2U?+$"%`3iL)aQ0@_>u[1%qtT.6(](P\go,j:<Xu5J*2oSD)YP44ucSCc[o6Ke8Y(l/N6C:#dCPHm!4D+r.K^.b7jrSZ(:4S9KM]h@>D1*iAlOaGT]!T)$cjVc3mMmJ'$[l#?/OI>YCqRYXm/n9%^n+()p#/dk<K^KWZs25k*AOE6rjmMD`d273Cc]0>Ks[_n!=2GJj+`J,0XPXQ,MVWM6J)miE`*Q(!CD2Zb)u@&-*Hc&7d%/NpYM#.Q3%P5cK"CY\F1ml!jbR'kNi\8W]#jU/:=tm9d@rZ3H=i?lMP#^EWr=#_=8%67\pJ+L=K=ORK4T(sIM4,^&I4fZMV/AltJKltp6U1!515'Js"`_YBNL/`-1_P[kjOB"Z0Qa/A4=EN6)-5OZ](;j*/^"hVeMW"/R.%Au>DBjR[AKT9?m.EVC5)OgKF!*=@>Pr3o"pc4.Q+eM2?9s.oOCM;q;(rTRJYZIsLKk2nKDTa>U51FKMT*m"WoeZf)BA6P'U$3MlE[5&Whdr=Rub$5^GK(%cc8aW1dF^][2MacDpeClZ<"_/e5jd3LsEJ;_g^@TtS*ZrVEjrJp71Ob/&EH"\F1_EuC;tP>7*5\AqY+?kL_5'+W!?sM0Zq[tB4D(%^kF]m_\TY3'+X,Utg[Ab)g;\G1snp#'U`L6)LS&W;+J]TV/m(5!=!4h<*$8tG!gJP5%5u?'fA5pZaQ&'cB!24@q)*r'#R+Q"mQh"'=*."cTPBpCdm=`9$s5-@W4>YGl*e-7mrN#]U:11^h4)^B6\2T>,i:8XVZHB)]!%^4OC=ff2JmP.obRr+cDo*)>?%B2.AX9tJg,DGs2`LS^'CcK;g,$\&cVR1KDK[kHUI+RdBTs,7@"n:hZ1nU8AEBX#J15iNUDV.!12K/6e(W6=o1#0ZDMc4b/5U(MThR4#\(_F>R-CMuV\*l2Jpp@lsS:oIYkS3?N4bWc5`W)OrcA!`'Wtp]9W_GB5+2d"3K&^Za5M*7`*[d%m:T+V1`,b92%5L43ud4q[j?7qGXW[AX\kp4.CtR`]T=#8s9:68U<E7b]e,+@Z?,03pJ]qU!SlW(l*dq:C$MC]%lg]4<`[VkUN;fZrju7I9GSFk`ZgNn$Gq_'aH"##:2po35Rl`Z=fZl*mE5LMFLGYCt\aFV%^WV=e,(p(27=66.fWY,.H"r:L8&6J_WafLZ*!l536cDO_hZ/"GgqL)e%1XPpMq8`I)L;(cfGprt',o`?"?=hVb7Wu7X,IU]7('A07EicGBT'H9$TnJObgaJ>GRI4Ak(=4DN+*Jb7KaCSYV)b"L`mN!ep"jqud6%Zf;=mG`Y](XZ9C2ulfk"-BJX]LRDSgVNs<Cdb]b0-\L`Lm.XQPr^7u.P8e8j*aeU<Q:gQ3IncdVTsG$4POndhcPsF=lqci%98r[_E)%1X1H'BFTA)R,,,2YO,Q-GpG-lCVlJ?]`7mrT;?0;+suV1Bhsbq?]Mm]Ytc\\8E#m%5uiqan`a8405LhBT_<EYQO'Ds6HS2=$d%*28KV5KBHkRTbq9(AA"<a0s(c@sIC2os$VKfPX6EA)7Z*JV\NgBdpJPp#'2el_8'hnQ1*qEaG5J80.!M/#[C4$@(*)-O'!iciZ^5DqY']:R"JdC)_3JZm6M^MSnlJ'sP+V^AIO%5*h&T9aMi,DeJLp'GFf&i@Fo#AWsKur#=_9!XpB5$LX@6;k-P'l;irmufjZ?jYiqBp8921FG(R-lXh&$[q=HR[fYU$eE#3f1if+=kkdfIf5>9A(1LARVc4sZ&6QnE+Ep,,h&[/rqWM-^\_X4f1S-p(ff"7FhFu,q"0i2A9lK.X/Ct[%id?H[3>o4UQC9_pJp%\'uT\uJ7lcVd,r<EDCJQbShb&hkdt-JWAY]@&g^JJuKbRW?ph3%^jKIaW(9U+rTcQPs"JBepL=.RPh(X&9Ho;^biOG_[=S`6XhjQ1lG/H5.A>=2&.6,j['CesugFuB6cOArNjOk=',ACL4BR%C>-VCP<=u'#p?cC*VmhdAPgdJ^A/Y3gnT,F^V<6qPt+R`LXhB'?fRAs8b)[\Ji6\Z0TY-"+]SeV=p]K#A5Q?MncM5Pq&q?tfUV"195b/[f(8>mQ2&Vmc+Vp'caKO;(EZ*gaJ>4f#uApElLMZ2/3jeJGB0&BJG)r&G]ZiEVq]Ef8d/CQ8MFC&3)#dllZfT1oFdtsOB4UKBN&)59qo#qH7I0+fk_3\)?OBc-Pf40erq);UbR]uKq@iQ_K#N6_W6J:7F*2AO^ABKFfOY"//qV8bPa]m5DWQ>\<Jl-diZPDL$&uF%81YjM!uo^X:aSZ+j2O^"OsqHo?gZFJ]C(o0WuUj!T<iUC"!3Y[ToRZl)=d$cJK>RF\2L1<;7'6^**h,PSY7]-E>-U59J>YPr_n+a/.mGTIDO>m$^R*^[gjZl.-abAL)QQ(YK,S3ANA>c<\Tamm&T<lg't<Aa/^:4V=ot_k]FL)=K/"9'NOFCm4;u2X5=XB`ih7a4g1t^[h[a`-PFF7U0fj^X2sC94X.%Ct1!0Zc_;(W6AL/dkLXu$EXtIU8,<-.&/tH-j$TnTNp@7lq#mJs'K-ZfoWu+h<:^@2FJ4\`es"=j4PI<ksEi<FN]rH[VNq?&X%*\H#W/a_fbZ4mjl]UNb9W:L;KOYtjA(VHc.:`9Uc0BJu$5n%Y"l=R(M=&i.M1ZYIfd#6!ZX=TK@e&!/EVh:R/*W8di9i'kuM+RrcKJGp(BZ[RleJ^[G#2If##AFph3rnsTiGrJ?;.934jm(U7`'<##=V8rS#?)L'UfinB3:qkKeG=#qoZpcL@&ZRkR"b*d<4]\WBD9^jSX_7b;VTPY`0fdi6<N.["DY>!+=&b\j)u6Qn.)@g5^iu3p4WJfFr<Z*W7:@`cjF<K%@$JD%a[aZOK'E:26\B%c>(SCt<=$p6u9ReZBOn&6WL?TP44^>t%<drtaH.Y<2=`X9]Wc'tFVipPj\`&/a[qS>WtIQRh"^:LjDMH1)8Oq;Wl]pfW*2H8Kk1^Be234QRH3da6O(j5uqor-!)"bYWKZ:'#4W5"b.El%Tl6*5sW2Sl=G#pA?pT>XAB?n<`Eh-VGaA*I5$u2h7@];qaJkFBEisAUS\aaOY$6)O2@?`eU,102B+7%9idP%jVK`]lTYMiG>ATGlJhGK@&A^ji"0%u]M"?B<g1Xh%p`aq]S,r=nK6thMk%9(mZl24*+fUGEU>eFss4,)VL0KcB_6BDR2SXBmZ.ZhDtbRrim)jlh(Y1#d.4iMm]M**#-q6n*T0H8B%^P]7+\lF8<3W29G>;""CL+gnMU':D"l2GJu?,Z_bJOf.i768R=AMMJk8i[ZuR4%JSe^5Y06,/N@%6fPV8],5cgtG?=a7]["@Y=R\h6B6B&JT3!_kK<Om9?s/BH<CDAmn0/Pf'20XA^k,cY24!fA!f'cesHWb;k?im)o6LJ1oJk@5WHD^aGE9<s;<`@,)uO#I'OhAVT/M[pS!6/T;]"gaP?CEP)M0(boM]`-#$%re!2?PqSqQW17`1K\,W)"D[.dq1Q.;EQ&@WULs&E^\,Z8DEl2WA/!239>P!E@$gS-;5bNR[@bl]*7XPs0WdF!FU"9hjR26GB^&TSCpK=hcN.t17aW=;#eol?5>[j22]`Y5t%<0mJJNKrhtmK[C9]?8Yq>gn[HDl?s'g]Dap3nq&BOHTV^Zi$sHm3&gJ%$_ZND.4<Nj)r_Rl"G>O/5AT6V^(T0P'd8%u#gM#T/b<f7Q3A?/K6W,r=Q@[SL-UKeE"Cc>`YE1Je9[$7Y9W4aL%C!?K.dc&6iWi_\-)4S0c3BZ9;g)Z3J9]"eV3_^WpoUp-R4bB=_^ERm,QdY*pqYl6A9]$=iLtD:rQ%3iFI(bKYkt]\J^pDBK>0kc']T?PO^>,[$%+biaT3`/fM#(O+!AH<:'ZjT9U\<Q`n@.c5?BHBNgFm"i!%>BuV5TX3CNjX`[s:6gh?_p@NGB(gge&10Te:rtCTSl@MU1Sej.=DVB0/3<<[R[k.Z"56*%1"F0=0%`_c:9b>RFqSn8?I&lW\enn5VOk%gS\8W8,FGD`6A[]"2`^8W$AliQWlJJVujjrF\"uGl(I6YL:;SQClU?/3%K2&".5i4DusBXu=0cRB%?8@&@Edh?W.c)]!4kH&b7Om-QM\WVA<M#rYc@TYM=Y$Z)A=Gn+0B4?V6(pJfL"@nW6VC'9*TabPe,^Sl"Its@ll*litN.C4YTd@S00JX8,ik*Yl#/Ih"!nobrn<BB,X>570#\WFePX(b:.Xk^N]<r#3UN(5od4(];hK;l<:-/jW3EDqYXF"l*/T90^d%5>3*t``Ulu;.P>Q`Fq&Y:Q'(%$kZ>=9BdSAifs57j(([V6h=D6:[5&fM1E557nq4V6J.AIKRGndTQ'U8GCaJSUc%D(#O0C:g_En;0;rfS]Qct1fN^h7[C'T\P4`,8j+mUFc2]S0),Q)@uT"TYjX20*<[b9OK:ir":b,t#(2#s"^K"8I-kV'+YXapOMpUH>6pX>T:XfJI[4-RY]sKK!>l<G5u4sO1!+a[mAs_c5;Pd$:&:3n,;;(l\^p7)i#!<S`<8U)G$:JJaLn-\p=cKQ:4f3:7-W+5Z/S!X*(^\D=c(f.`Os'9E1C_[#sqJ[jY/,9kYmirOSgDf\0bWY3,T]:((-.hf,Vnq=%)2:/o#u\ee2@Qrp=a]dS5mA5X=,Ut@;tKV>G^2SOT!=V*+fa#nZs45JEB+LF^pUrG:oATeCfJ?d=PuZm2PDi4KYRS+2,lUs)0(Tm)g^=;&.M7rgDhmpK^in6S'mEsO",tg+cPP=_,9eFVaCHQS$<a/jel#H'QLYY4=9s%4>Kg'Lkp2i,]F@$5,WWU"jOPOD,6.XkN_`[N+_fdRa,CUToIYEO]0)Fn-RaWNe&)a#Ak\n<1Miqu&Agh="k`S..7/>-UqXbn0^staZ,MLY\LI\+j1SnhSi4b/p%gKZh+;Cqa60tO>+YB\16rc-hUP-+NSXS3Ku:HEZ8YGV:GM[o9G=XLCf]AK_)(_Z#uN-P(A@N5q,1nArX,8,5$;fsG58pJHd;`X&"9ke-!Pk>acd>T%7J(L8Vk%b8n$C,<#/dc[Woi9-=(O3"mkN#(+\8fG\T:#qoN946tiUNf<Ic#2GX!kZ@[Lc1:[j=Pom3\2iDjVeH#W%bjMeOt:hR9(ZRK55=q1X_t6;QJ.R*Eg@F,"C[9Qh[YuB8']VMYZr$L.C^[mm[an"`l[LW]Bfj,u$n[VY:`+%5HDU(IpeH,CIn^!%d%uoZidcg$DUhe#CSf*9?soOna+G&n5%%TN0PZ.!tWepJ/1O%m!4X^k#CcDC#5Du)l?r/*W*t(ElH_3-SXm:DJ9p/biAFC:oIYh.e?oYiG-5()$@7r/.:Lf2)S]+PGB>sDht[u@gm'[.85T(?l<4tSf_AZ&5g4J$0<9X'jMDR2-c1P2V-3O!=,%>*PjrP^o45hE61oMgY`,B9m[o*kBMs$#%J=VRJIXE51@Uc-CD!_juT:OrEIr-P$QlQYlJ:p@dM+f(_'?%5!R>loXF:^V7ag4D!%P^;;B]#q=tGcf#:SXLlZM>/3,O]Vs"oY51UWOIUR,D5o?jO/XUnk4p$r`EJi>_0>W_cjR)kTBLK.&l@Tg?rNU/%Dj5>e>IM;YVHjs"eQg]_Y9%*]$$UJguu[t6l1VQcP+g-kR?ufh<C_@%m(iq4/GJFC\skF6_g-+aAWp*h9?*P`Yh*LUBo3aBN6g(0`E5Yk(K]KSH\1+Fe<QCd=7:GE:]IW.<K8?dDP7%1(OnluL)*=1WBSI?=r9I'C=M[[-c1^#M)Pfm]o,4o1APGB%">lPm5)Kb`4ZCmT50Jho\%r`@GsCm0[V@S#'3E(V+";V*\A]Oe;:)D9A,4XuYEuLP2P@mrQeJect<D['=,<c96cra^05+h15$?/JFA,GRRNEk_tTK1mL:l=mEp61gLWoeo&4Id-lK\K?_)$pZCL8B%);025$l[1N!HVhkFDC'7p_k%oE*j7D/<NU2SA0MS#=3<@4h0L+?T.;V)!=LB`KTQgkkomf$J-"139TYln[r0dMfQj^>eBt*T8%3o%rm%A#B[WoDQd^?:Ho4BW_],L!MFD\s-;TGPILq0LGJU1iP\fKi)G2<CY@;&\.RO`:=B#`l[p`;?+HN/q;=K7H[J_;@R11gPEt[b5VL!Kh+4NCS5uC]D3ui<bLl9N>L8Y/b[:QqVc<J.aFdR*i=O`0/9PcCN)Zo4EURW"4E(5Wb4DHHqQTpmk#'I-4Z%o^:e'-^9>@sJ_(bFi[p6d)0<5>%_$NZYjC9bJ;aYtcs4;G!t5fEPOJIJ,ij)q:AI#RCp)";_:ia2dOL%Gc@VKT2)J<ki5).Uutg!i$ea[fFp%)!g.AXrZjr:^mP]$F=C'.>"jJ73ou@74:VuCeCIX8Y=`m?r#rYhnm(#S,TP#eAYqJ/jNt:Mr@$9qE;<q6uBJeckc`0cg+177(fM[7+u&lJngL/ER-9*1>A_ZPZcXjDmbONT:X4;JQFt((UMG<,UoH+soQe*W@OgAiK7sU..YA%&B>`Q8'e^meqNlK6tuEp/^CmZBXH+3qTrK&E#,F4\CEkpRf&3QPh@mgA#j,QA(pk:)8VB^dus#3gMJc]H\&Bl&4KIH4$^gp\!n%?`gFKkSuonuQM]\OEZ^$se[(VP[c2U`_L'3dL@dSsKNNYsd=G?Xj.:P-?s30P);3#TLi'pea?B6BLJ@FoWe:fO9N,>7=Wc(Ebd5aeeI&;"RcCH7Td:u@[ni(b=gA-/f;'Ee)19lk+X+Hi>8;>H!o'/X>]4Z3\]q!VU-bW-G[R9mc<o=r%W"VZ%[qC,aG0e\Z!:+C%UoP3i=VkP!>HDk>92Fc4=,N<PuEE'!g/aZHaVJb?Tf@L1Ej,k[3!UU(%=8CPVuED;),\?2]'UDXfV1t;.&]=3rbrob(TN,d)pA^:GY#i"/hIfu\-k@=&/S<,joZ<*MoE1AmSpIdT(>:t=qP2C81VdYq,r1nb)76&(W,U/FTIn<PKu5TTF_hF/43H-Jf4p=7B"`0F9XP&c=$tWZpidYu/%DNh[e%\3H`^8fJPo;RW;MS%+Ndloc[\Jidqd9"AFej(gCunlb'TLSq:qsULN&%aGJ!haN*4?'kQJ<d@enLqm:[8<P[CrJFu&SpRec$?RC'q0`dc:l0rXgSgKS-C4Ccr>.LnjE&N@Ec#OC;HO4.k.Zl!f%>DVTjJqDcP*<r$k33.;-';Bt+Yq<.%8Cdghh%#O"^M'#Ro\9sOo`%Ua3XK5Q?fQ\u@3AhSSfoC"2Nf??+$OF>\5lae+R>rH5UHX6#3e@)7#VWIc;lhhA$H5,<cs-Z:79s"\;:s;Cl9btlJA5&c[@,RjNB,Zb7`_,:@D.j.Ac8!,5ph']i?IRL0tdFYTi->B_*tNl'.R#E51CFQq@`I^O]?G[,#je3JY2B8EHGS0@Dq=%5@Nfpls4`rL&`mf@860=sF]cRRBD=/eug")PZ4K("atQ)DC$%Lp]bKLT!6d&MOZ=n]BHuIhCh#0S%,1S\[ofu%9?SkW_b$?_8OJR(SQEEp"2+[\H0"s\$)SdCB;lO*-]m!qoKHPcW3]MM<JN(Q1m.ZAXCtHR[g_>Pe^c!WuI6?0cBg<"jSqI]n7F1#mTD"7\jiiHoeR5/WmQ:<*JMm1H/F[_eK#V^AJ;s;]*'>E1/%clL5$-N<s8]I"J;BDiagJ=`gu!1W#YN69le8,6<R/:<3fk4)00S^6(9_.VI#X!b0oPU?&6mo65CSB%kIe,+43gY*jo_R4gTdtWE5dJYGoV>r_I/km`A^9!d3?>W@SBgr=+@+u_d>!:B!'F.$:6[#?th46US.K.'/deUDnfPhVX)2IDL`+":TEXc,!1(oS7+Uh_iQjQ]cMg/1,N'5AdOjrm?ITG#gBU:`!Skq(f#5k]UXU?)L_+g*J``$mS([:_?0b>G[j+54$oZ9<jjo+hLWK+S03=!UaHp5l$_hc)X#!_B!mjrl(=?DP=74'cf88n@@Y4Ee>R8tV7H\t?VhCX,d8hVV_#sEQjsua++>laYi2-IOC$a&s;3QNAt%X9Zjlt-DX\P^VDq*os\*_bd7e9K4S,$*d7K5GRB*V$[55ci*LpRNu`<SOO5q]#^Y/1T"^pUF/B5_bkbZ-8e,\$ps5MRFuLYo+Zci\fX&T/[.'P<[h*"H&?XF\1D_#bZ&5nfFHLTp^ueP?mp)[BJ['TZ>q:5k+TRPVd\A;h")2&foTq]BXC">5uD1TBVd>kIrXIJB:kg)dF-XBRJPfp]]`Ag/d'i%r#66s$W&b%Ff'4o=9km1!)oATl$`JD"^eU9L)VNk]fZa>o4Gaa(;gl/pS<3LsN6U4@[EW82sfum9:<T+;;rm:2&Yf_e/Bm>lT$0<KB;eWGr3C>)402R2apZWSeaRQ"eI5DtW)HI`fWhiKd\tPR4(<Z\-aL,XZs5)Q\LWbLU.QsOU[(i*_Y3E6nX+IH!pfc(AnZ!1Rj!r4T$rQn7T$^sjpSS>,@BT6'jmr.r5n^U*D\Z#6UIQjt>3?ab+]l@R]iEtP$k!d3s;1RL%H>>s5/g1>abr\MG2#-0<O#bAN.@k9rD7$8RnEK1,S/4\sNJS>?b;,i_5o)Qd?kGp)rn[jh%ID!l\qUR(7&Hnn9IWTOQrCA*_3MTWngVQP(;Nb^%LC;bC-51RT"9b^Kd;s>D:S54Gboh':5bKIcC`.*Db(6;1d6<Q"eVC].^n7p&_J%F%^VpLKF.=S"15B#g<]u=r1`/2f/a??D3i!+#/rQhX"*YdFWR(hU_r;Ng/ZGl[`?[2-.O?,bBAqZkoQWjs:'h2JamsF.fF9RUlSBT&2<f4J?.m5cS#3V.Z0Z9]7+rq7icr*shY/Z[_=8>m#ac+.'toG'+WBWkju?C4C.@gr&4d]a-4P+a03lqV)pYmtFWqb+b,WJ-T[M*D-"+ke1:B7nGp'[pS2H^%TZL8/3D.f]0IRdOfl0/gPODE:L)#':/:Be$=&Qkceq3deE8X?[=t+'d/T<LT:nV2]Y!$f`j"(8EGNVsd3;o)^84.GBk,9;1MTO;_M]>DNDagLB+@.hg=9Q(;8*RrV9C-^E^iB*;=UhtI:pORfb0#0FTAQiZb"Kn&cq]!12PhehiB&"sksjsd"ZtT=8YE,>HrbKXXp"c<;a,!U4>-)_k.*R>NWg2m-]sp>`Z7ZFG[4#FMY,L.=9kf95''m&l'b"l]`=,ID@]"Au5XadG-3\+GGjpQo\9h,H]]Yd]Q@AS&hr\t%\jH_7D(uRar_h#%_mQ6Zb0Y,H+G0\4<gFgM2O:n#n,!OV5"c0<G@#[:_S9=$]_'RW_JEo!u^C=Z-S"Aq=5ppYhkgQdsh;uB6g8cO6U/[[jrpogPT;Hd2RR2ipU\dSJhF;Qe/kRr?K54&9@CUYF]-0V]G;18c*'O/u+#@rW5:[LQ7:MY9RQ#N0:H&NaLMD@@^a01l*MAbu]DNb'-n.N4M3HqRrIe2E^@R2a"*J2!Gi`k\u74_P7iou%8<s[6+$eRU,&5O.5b,\ZA3a]l.n-JG[i/5fM;PlKQ24p=[q\l?rO%$#nBja<fGTY:VV5D]6nn^ht32)D0PMV3eArlGmPNCWaS4Ht;Tr4Tmo>7(2&*D+7h/WO@R(-V#''.U=N(]5.\C!cHX%&<*#$u6$oTRM,1,P%RQ2[-&Ua49!duJK'RKn5KO,#3hYnO-D<jVpHS.e*ul$-^(rs93;GR$`WB-r"J2OJC$PEl?LD(Nc=`&L6F4)TFcM,DGK4i1Q&UB[c"8T[j[m:(?]U#AU<g(dM05MiWUN`@+3p('+h0L/J9T]j-^/fo@TmI@SJo6iKsjucR?ool$bU?Al@Jjk>!6r4X8E8IiRGrn:S;T`-Jt#hC7-r*0-eP,miSXirpn\MpCKDu,I0N+\m_I`kR9C8&U().")=^uU_K?BVH$?nLeioVK*6<DpgRpM,::H-B^ZtZXr&d?E?[J_52=9hbt8=9IRDc+c]Q(M1.Tgl*!VbPt^\TNogu?J\HL1bA,TOf=\bWl/TsDr5m`)W?ZNliED7Z<BLpUb;\"6LJdl^QL^1Ppj`5d8MTJgHJiq\*SD@T(XWb&unWQ$/Z_qNkj4cuNSAGO&uH17^'Q(X_+k1GG,inn.8Z^.k2:L)ps<g2_JNCreNhj<MW5S%.H'_lDZ,_4bfUO[YL>.7ImAR<XR:UMQ93FUDtTs&^R8fhB1u[+Lp1/W:mg[$)+Xe\)0jR9CP?\DVnpa-/[%-LN\FRUI$K5S]'V\=&p"K7%22,gB2^A&ngCK'n28ODmUq?3TN^.<sTLs*X*5k%L\8T1e:P.Pa/MC*jr?nTH+pZ4pStT#l[9ZRA\]bMYdE5$Th'3Zlu@*_[#Y<9H=.sU!+GS`4<oJ.pI<=.q:uN6DL2/Ejhq>A5=A6lsORlQlO>%OfEt7)>rHjXg9a,]N18%h(=IIjgFGeVH]tl4[>F?oY](7mN0.3+JeblRdFqfmD(MYMjV5B\=LVTF/sD3_(Q\-GNI/S/1e_Wj8!imcFA-0$$6[[dkAeDXTp=62VB-FHp_O+[AQfPF^G^t[!H!93@N:n\e#_EQ&`4Qs\:9<SRiSM'3rYmoM)6Os<h:`6WI,kQ0RG9%%gB#o4bgS\T1fV*=9h(B>:D@`3dM3`i^[E"KOQO-nkldTJ50[+h"S#`lVQYLC[ENSh\5"C/!2-m#FC8C6)\e6BJ7@<-#t8?,5GpYro\fJ[+@MJO*PtK&9K.me'QNmim.!W'd_82=]KaErAF!js0AO4_?*413"Pt;g1PSNK>N2HTjVu7R.6Ldm-UitAu"-k?gqZK)Y52lSB4VUjUQpP.iMO7G4g*7G3(0X.LQIbkQ/J>CpA=pTjbu(DiF_(,\;lPA4XY,2?uK(VU$G3KQ9>g"4g0CH3b`E/%^\".SVBeMc(a,dFM>h$bVR5#f1ZL.2n?b*JXOuHUC).%0D<+/R9,5#Gj\D,goX1DQgVMPeTqY[H(PiDl+UrueV#^&_N+?;M>(]SGdL1Y:lMd4G,dpmsqi->aU):aGQnM2&V%.O6@Bq6dlO[\g[,u.VZ)KC^`&0:c*;3kd0<7MqZWW8!Dql7$I)G_*_@`C_Tp6&%'C_$c8$Bqr4V;qnUjV,?jFD]>`@oqg_42[HEm%El<m0-17Lr+rMsU8iQ2i@K,\!J!N86pC:JZ>2L\Ci.ilFs+DT)cnl:S'eAqMN9Qo(`]-%_NDU4Q-[%I[:7#gEMZ#^d)YHEP'fQ'Qi^"-o--tI5BN+QL[QMKHDeeu$eMtS@Ht,3LW?aO5N7=j8sZD/ng]8*>\s;&E<?4jU74YieRPjL$B\3q>fL5D&4U:<TmgUj:-BMQ!2%2e\?[lA<9Ela$%7QbZh@@FrE]?hXa"p:I8g"dFBK<"A^SJS&p%u1(s[<4KXH`P4D(?qhno)Cn]"2;Q9//.2\JoK!941to)S3OV1o2e>pF+`<R>Eof2B^E*MDV;s^kkA8qOolh%p@!t#e;Yh8%;9(M=,cJD23o#2<k_)DoPr%-j(]*FCZV>[h$qKkot(o$K0i*CrDth"fZY:fH@LjT:+e0HLl`DjgP#h$9dfu7.,Y,N5V%VT5f3MM]SKAkCG%37+4%plYsn'7iPP5HkKPa)X`#`E_'t3-]RHQhj=!2j>/:i9RiaHFUfKSMqBZBWkebQmX-EN'=nS$QeHWee7Fo#2YiT3!n"c60<,X3<(I:K3K#h.T2rLcXF`+E2c=IYeO[/u^m.,g,iT_+hUWV>K1?S;<eQd6%JY_<m2'_/hBY)dPSqA4!S+ls<8`6)gF;2Dha"I5>sioqZJZco@QW<GD`fn,(YI:7Qnq7#1oY;$P6[B"/:VQHIKRBIO"fQu9?7l,TF*q@Y"a#77tgnESbj[tOZ$Vl'@Q$_?O="FVkY7U,#3GLR#$F8rP19BJ7VneEoora7h;$D0gBol+;R3i4VnHJ$R3PH]Oa&S3X1^HX$O4Ns7]kX49FY)LD0cpaaC",/s@Yo7o)Z]]XI)TV_.oobQ5<Sb"#Ig\8<Z(e*]%^gLO:fh:R'`n)LY>&j"F.si9Q1,MA"2[[gTZ-mE$K-5PN''ZKL::V%[]RbKLeFkPJ>k<OSWX_qA,hn2"Fr?sjXBUBWJ<4$EHs(q%UMEU>iueCY-\Bmh?NJX1!S>k:2\W[q$P5:rc$"TaHsf0+qs>r9G=,ZBg<()'rcLu,bTNc/O1F]Yi96\lY%!9uQJ)*ig6!_OI83DrQ+V=oiJuegGgk2-<C(k=P/%i]'bAD10V7`aJ,?[5h:elHch<?mQ3uK"=/)rFZJ[31OED"3ml9qTWg1`=j[j)sZhmr/@T$XKFHHP-@<G)#rp6"u8,//QU]h5kD*M7N=="BNq+\[B7=8^>ff%^\a+Quf5-B!(5]$emjaL`U#@Lj>955HWjZ*ZPrP")cN!7*o:8X6GQaWs@5r67-VNmJ1'QA.P3&/fsU>WpWCVr:JPWVm@?kbK&R7oQ#PN70<eZh)RfmiY,j^3&5^'e`cG^S.SY-H*V6De`-TnIV"a/sY't#*&mFDqcX(.+Gt8rErH`qcWd]sh&YE_]%$Yn0\!q)_M8s,H*bU<QNYZh%QH#F\dP<R<D"C(c@&Ih9OcBjaqgG1cXf>G)1mfB#THlKsiI1Qc"$k/amG%OM/29ou.fj9d/VC_0/&jIImF.bU!aCkcK9#+7@UW0C*k_h0F-MQpKS+a.+3L[QV%S9YYrrY/Pa/mVcMr/-c_`VUsl[Hg\X<ltKn$cF964G3IM!+!<5(\CrX3OF>Goc>1lJ">M*i6uD_A/_ni9sPDLuG!+J;>;65)JaZ8cjh/uOlk&R70J^:k30$">L*2\S*t319;btF$_o9IVVT%<fBP[b[p%o:NETqCF!r'Kec)(g`-6EYIRCrClCM-OMWfaG\"GiAopleB'7#F"9?*gFFPGLj(FAS(f)AQMXC].MgI(PA[e3!C-V+>Y^$&%Mh\056YD&Is@$R',EKUON<dV08)7P\58_7@XL3$dQpSbGY$)pEgkm`s$p%@@Z!PJdP-dl<]]n;uLi^9-e"[3j-I:#X'q1%YTVX7`ng_$HgU/<s)^cNN/>.,`W6'7c!BufELDCE$W!'VmmulaG3F48?f4$VlG@$F=AoiLB*B1gQHAh&$K:\+sqG7WPVujD)_+Jq`%eG#IK5h!O.=:"rIjcm<?q7l4]oXu;V`PT\%%$EtaNi@F^Uc"=tdhW([e$Bu`;_?Pg:MsHITSCYn)Off:A+hUV_N._@GI:gY?KbYD^Ik;aObJ$uRosU6SjLT'l4Wq4@\6*q<)5(:XM"\e8`n>./#:?/1r2tf,e*[?:5!2g!X%uOaI<Hk6BupZh!Fp`Q`]7,A=\9Eb[.b@$pRL"6>e2f<Ws;p:(Dh/@IGDgYY'GUVnpl6*`:AEJaXA%5aZp?[(FZlICl0R9ak6$6EWJ/;=!9B@=OVqXdona\u5%Fk3#0)lCFe19Wg(f`T5A'T^udYakYAi%u;[cVR5%u+\<ZL`fj,XDVk&U!LtVdqgCHJ;SP?l.JpG3+Ao[ot=f(@b`f$K^i)k[ZC3FSS2u2cql`53HBZLdKFZK1$-E8#+XD]3A-"LKp_aA6e:B\M?WgsT.6nBui$gr*6B5X#/ni>o$<(M1(HcOm_kjM(n,5(c(+>'@Aed5>Zl#tK@$W8sh"&2Rhm@,J9^Q+g13q25DMZjVoC)+_GAJY2EcDG?R3gcp)-jO+W\8'\t:I9Pb5u9J`8/6XAb\c5;B)k@4Ddi0mpXF`o3R.sVkH763WM@S\'-^d#F66;qu5j>8X),dcdVk-&@6MKqLifG\*JI,oDHnAL5%>pld/DSo%m\#Z[pOg.,ftDq<i(bXKPPsg-l/.3`.0Z9+Lip<N"QY=#/aILEh4uY91sPPn&",=?bN)A\C&'e2^]3+r!i`>'jBML@LAI7&'W@Jh9bd'\Lp@k5]V5+1=s+?'HokR0A(n9SkijpI0M\+.)8WQCd\5N$"b!6q\3BU[f*@aC"_t;:CWW<`JJeL&r^Xput?$dM^j6dY&QMl$nDB1YWs(m/X6?\,#<d5c$&>WW]POU[%]f3?(0RQR,29V]kjE''N2mm_(:?@j$3Sba=1)GVD`DB<NH@=/@NO-bYg:]B8aHZuh>G;&ueY\hT->I_A%Af3.Ph+fsZGakYlQI?:YQbui*HdG%%ZdbmmTKq4SZb5i=kS_i-0nHq>Z4"W:+iT8p>\>Y@psmS,aJs"75!8$'H>VDUO;-[e:M%nFKI=g$"4d<nP7S3h<KB'-QL]Y&R]&,KhsX?PLU;oro']H\r=DSTa:9AZ_q"NV*b.Vt+Wh0SX^Z[RX&#.I?OjRf3Ap$IR@_&<`6"5lGBZ[GcV3XC4agI3MW!WFS)@*c*&ZpH;<i5\2L]B-Ae$O@<U[qpC?PH_nD:7k/'M;SEH1ob_CB*BS!MJH7Hma(6V1L=0ch0?&a/4I4_1KL<Lc]h;dQ`]V0I(UgW1bh(%D,m.nQq>+@bVD3Phg2AYsU(mL4Zht"mT3h12nH.Ii>Lk\0.oo2gm54";@K1s>:^+/VN?*1BVlpt/(YReai2K@lBCZ/j)ro;,W2fT)nF06/=+b*eF5!s":+S1#)l2J:m9>6e*SG%eFX5[L"%at?2@:hAQ\cf9H_!]^*KkhFU"%,-kQN]uICR=]J/aC5f4J_Plfp/iE"0!ff2@NXmTg3p%.B\0"]uoh7pD,qiL;&O;F-Qn457P?>`'Pn[b2LdDmi2oGRb$+(So<0)\:sQUE+LYfED7[OI&)@C;2h^Kg#5f:B#BW:OH0:F3a`;gnQ0uj8m-5dA.O/C+P[%8Q=l=(E3\8EE5bT:=K,VH.u/"t-$BRsZp&DZIoLl/aLa7,bWV$6Lj;ekb6?>[AaGd^_me[F(FUmV5gJ3Q:_dj\hP/ksiMSm<3BYqjJiEprGM[EgQ8s]&5lkP;:5KNt,X=GuK,570HHmV`j:?hm]!G>!j2J/*-G>#3I*ThPsULlf?=>e%8/+/7tDqf/:9RaHKa:@,n.T$<SB.Ji]n'()SlO$OMX0&iFcIF(d]\`Kd2lcChOAp=r=J-^g1;SpW_mO]b@<eoj-VTH'_`O;CCDYm#NZmX%<KCfpL(dbS)o.@V/QZX>^3J_3B(Qb<4NfB6c1Lt.$VN-@erKO:#?74u`<2Ege2s,meiW-G60069V_r2#%eSs1;jg8L.?+NAD(iO$ZJ#*hH!XO.Ociu"Fpn)_*CalGK8:?Gd8q[P21*Xk"h,[.\o=rWrdsLm=OiS`B\3-0S7C0s7h`d?PW?O+Kr"@*ot/\.;GQWERcipDc_MC*GX'"20iN!?[&nhF2g@0<'S\Y%;ON8@Aq`^_-))i8/0Xo6tOs?hEeA##rK\*Bil?AOk&iuZ61/VLioiiD!Ss(>p@EQogEFJ+YTkL?[<!-_/ib\PjDT.W4.R'RK:)(dr]FE;Fqh/I1_I;6JY[HS!T;&oUNdNsiYLjW#8:3mF%.9dHNMWOs<D'^^"7bkPjQoI?QsVQHcs)p/'-WJ-R`BAkGLL)ro,EKMQ?=e+rr>jQ7(j\$tQ.X9\R7t)bTgoW2`:.d>Rn5^ciE8\Q(_t&tSS12Q!n$HS$IMPJ/MK@;j$4"CeK0)kPJLUIe/I_"_HVj]CP_fYYVPZ:f-S`!Qf+A_?8"SLD(<M`A,AT9o(@T@q-%u>-0)a5'lQpW2O64KF&s/pSH"]=`\%:\^4=VLHfL#a=e6KL9dkSn-?9DL$8K>bpb'/>EM((1W,cN[`fVIjne;m)T4Q`HofA:TP\Uq?o6@",C,[qamRpj_o!W6fmD7g3Am1It%K#Hge3J4(,)mLBX0gN`"0=O@S?Ud&e>em3C!`G\e?L#/h+lhGVDf5Tc`Pd)JhL$8br'2LD&5oB^hC;.k4Ed0098&U[70)G0M\mf($InX9(ZrXkOoOhW^oPTZ>m\+SO><+L`A3VoChB&YY?E>'X:98N.bh((;FF0BDOm?`GrF]\Z:4LJ*W,Tsh37\[!$Gs*'VUMVe1tVkfn5G$qL>EC#\<EDp@5^Fr"Z_Ys]i9Xu`e$gbRV\],&+7BiX)2:K]WN&3HVg#skO2F^rRdceCScSP+c/fJnW>qu23]9)L:`5c!4\M,i!.`.+)d76.G^1V;iq\3ql#N0ZPG<p=S).DT#EMaT:Mso?pU'sR'a["jU^X?C:Gh6/J:2h0BI5'>Oc#]OSfJun$1h(.WOL.\QiGgOa?ZZ;E^I!Lrk>>.m7ctU0.b"HTiofgI/%\bC)\i>+EaL+l<\`ETmu%&+@7#8le7GP@hA4F#chnfq.?=Bnu[<3l6"V@hEpP#[@]J[qOV$WH(g;U>qI7LWlOnL/hpO'EsM)H:1*&p=a8/[IdZ):f+nU\',5uo?MGLVuWaUP^h]Z]\.R7j4^j5sL6qjM`2.Q3'V=VF/)q9#!gEo-TW\%Fe<O-^E[pRsEA*HBK>,E+jMHejkZ?hs&iS1A6O8`m'XiqhVa#@YmeeL_W(d=:jIeku6Pk4YLu7V"j7Q/`C]1H!RVM^ZYD=2cqqiC5>R:rD*CdHTCE2O$%ErI%C%oP*%tR_n:.lh6^]E.QZ#MO=BI7I@HuSjrr6BE#+'H+H&kh2&m5^7Yb_/tn)%[IN;<!8g,c8\qTn+W6&e%42XIq;8pAJ09bcH^a+6=CH.`+?m[_ITsccg"?.(S.)f,+rM0.DDpc-M).Q'+K/;PWa:mPHr[B7)UG(0&C@RCbJmm0h]]^sjul=W:Lbl@Q?4Rs7r^$,*-R#@V=nFTokCs;5N-,eGKRue^*4@cIE,R;EG]c)Wk+o)V$V[-KU)HIg1OItjfWir!58*P&s#/cl$J`F_omODFLKEZan5rJ'6%)V3+*?879$-lRu6ro,E'7rK3[boYUO!0ucaSgn+QKQElDh)^**E1-SE<5NRKGCQn_3$bk5>D/O"pqXLF0D0DdWMn,jW0okjm^%35@$T5TuTMKTU*?_"?m.laGtFflhQ7n9V9G9U==r)IO_bIM[,eA5#T'?'V+Rs*T%fG04NT;VD:s\(k:^&n!3r\]#ok$Z"9VOd'_pj"M6,N9utn#Yp.X>!H\II^A/S<j*k^"Rf<_I^uq.-;;g("[OoG*mht-thL;\K!N7.T53l-7o#'])2^":Qehd55:H?O7mstbEmpOj.(=p1SK.mMdo[DB5m-L5mT2SD`/2)j$%AK5,5^bRFL/K#MIi@lNIf]onEE"s9ICn1@C!RMPJSA*Jan"&/j\T)58:Eg:L`C[.QTjBoK\m`&,$h91FDEnTMtk](K6`=]Y0[LHhg!]IGQ(J/NAZDC<0i1:cNKAAlV,)(3k/g?0'JQ[.u^'!1"@nS5(sMlGtCc4_QcDJWEmKAmTCu?m@00:"8#\])b!TNmR1-*-\Vh7SuTW+P)jA?=7m8/EOGF1>;Q/&58?0Xgo<DY&bRE:OchCHo.`VpVElp/K\->=q@@#TOQa:4V!F']CG,4;*TP\BB2#':5T3cX?bMZ3'!gVKge4/;]qZ;m;J9^u@2<m76<Ah?3=Aafl<&>J,[_F,(lZO.&5ZglCN"'86_),??Qa7qn15P_%#g=1S\(MqI6ScQ63`9^bV()^'W&o=fQk^stRq[-J>[,]7IqebKR?5olV`K4?rpP9]IHF6^2Zq<_mj4%iJ#=?U>EX2*IlWm?3+'q;kc0\Y.5%ZfGRl<Oho5[e?j)E.c<@+4g?!F0"NmYP7%r&:m2;kW\esG/T`B:8uPfYs\<OZ/&DJYe4=Nc>D(83o7'iC8D#9W\&kI!fGrurCRY7Va\8dV)fko^hd(:-c,!`YmZ'aMHqUFYCEf)<dG=uG/2`[C_uPMLCsH1:j5HRJYic\!6%PNh[e[aDIMs[j'"I2gF-=pO+cqG>k>)pTnTDGl7&hVaG$1bWg#U.&C8GT+iYH"Tg&FO)V7:.M>$_hOE&@H9;fHC_1j>@XpB>p^<6=gAO?H]%h(PP[KBF\GS]U-;hA2&!W^=YU=sm5at`6sI]$3B[Wpi*(-5^i's/0[ir"\m"c\'KcfO]WLE\&^Xam>IE_1mJd:J0CM]eKM9V52?e1Sg)e;Mt1;iV;o,%^@;8u7,f2+]m'BLclmSfb:P0$mi+Q/r2+1tOM!'>CU?mb2!T7];ZPfk"]qbd;sE2K'ns)ZPg_PF(fs,#S+.VL'9uV9ZG1"b48I+V(s.R/m"8-D#\2X87.>eB<@eLM&cYkQlp(7HenD/S`]))$_C'I\4!.>9s.`46'3>!lG*3&9fTlT_G6Q"\mB1L[?#-L5FqDtbY\=ujSc.Um\ga6i$j1XgcV'CLgP!0cUCV\lPAgQV3inu+Brl*rEkhiQ5M1cOD^M[p**bT"3mm-1\pma.FYdrc,C^*+I@TKr,_3TW@Ya%a>;GlJhb,>cfIh^G,.5'4Q@?(PB*1q/CNb#!rT7bcH9jHtQ5GIbnD7mt?)>LDQsO*CKO3F)d9a]^f[.Vos=CW.7TciS42/GEfu9+!s)@%\&78Y/",LC65><&(g^YQD]0M)=?$oKUdS$,8c5,"Vp<Z.-fOI7>$<p/YBS]P0D"Ljckp'DmiY\H@-f#.EHhiLTY(RSKc"aDsnUeJikAo[i+?P=k>[Ck^N$.E*58A&n')lUd6p.Jq'_4e_oP4Ba`pEt86m?hD-4eQe<W!IZe9?BKB](G&;aXtlD1+8ZW(`t13`?I0:gs+5Inkg*%uWq7\8(*s4cX$Z%kXMLn3X(tXU7L-bAN)_JqK1>fW)Gt[W!._kZ27CdC)Jb[KK<"MrTUCYK'CRP>+bfE*?,R=a8\A9?R*tt.[/57sMaH`aucqPXG:+>?0]5$VM@,e+dMFs.D:_u[e_Zg&IX1paA,]A$_u;+<^P;$`mqD+DWP';JIA=G`9&9-Ge(h!IS4Y#^"&o7;86+Hk%:kV<,p&.&C#<I8jG:-.9*lipo32&d8'\E==!t*,k\H>MKrGY<C\io:pP>(8fFXa/#BX6bZ?&6`BV'tY/f;<]V$#6]cB]9Y.3qkF2rErZ0CP/P!>SuP4BZZ=j'KBVk>l!Ju<dSl`%BlCIj1+`BsRGQhbQol4(OP]kW>KdS-^lR8bCo'KdF.VRnXW?JTjf[!k25qsrjRUa80e_<0T(Y@4dO8k%oXj-tWD`oaCdkZ%Rh(=Gjj$@Xp\Do*55SjY4`An'Dao&SOQh4s8?HOjVW>gGa=*lO_sW#LH$R;of9Sp95X'DmF'!8:No:AE_#&nJR"4^FA0OK*\7!,?@SY>aZYXW=He!1$2'ET)5,;(k2f]b(rdkF.trrXIu^r]C8[qQk([%rGVRi7(h6Y%RYfkj5"T^0k-N214/tdluYk2melbqFo86OCN!"]J&@h1]k]"BHMMRYh^Z7-,./i(FKs&WbK)lf2,'D^C9cJX1I)(2kAqRipoDPA=%61a<p)8]0EpOK&oI1Ig,D'[]$j>GPN\U/o!g19SeNYP-(>\l.1#C@cTn4MQ:A\>-&<?V^6!XL9gEN'#iXd>38C3SJe<`[#OQ:>_b(:C+d`@dG<u@Ddjh;pTb\C`ckOGbbas<4,5:!*Dj3]o52%oFk!g.Prj^q#q_Q7$,fE3@RV=[UN!s&YlhYka$LG\lHj(^-NT!<Nc1?SD^5q_7857j(r^$R__umS(S_C'`=MX9)=1;ohOatQn8hJ2>?\*qG'jIQl1]'1Yb_f?;&k,NsYAjF8K+7_^ARSB3FE<FDKuHZ\kYs]PmmB/UuVp*(]gl`=BbK6m""!ZOA:6(@+CP5D+!CITNRp,f5m8IV<TNp#%tj>q!QO5uDFC-/[n\QgX@N[4LT^NLMZga!c6.KfQ(\lNk!'_E`o;NsLM$N18qf/6Q___!0d3NQ&-jo3Y7I)Gnbf7-@\R.*At1B(?,i!VZ<!BhVko_r##0R.Wr%KI:?^6pI,3bNR/c[4,aJo+_:3uMH,BAc>t$+u#K@RYDa%8Jj%+"!-0_QF9F<V!W&QeY-ZHiEn3a$*V2eDZL;Zl#kD;,"G?pm>L^.KnDR-8N[VX_!B8G3X_B1gr:,3)&CHp0kT:T123\EE\[/5b1E3XCB8C?`<N7no)/XT.:Z[*Q*T#(*G&?NXrTGt>qHeQQ<4+abV4mq*>a&LC*'JYa<s&&8Z54ABcHP;?&T$m;uN[HTg<u'Er>`bH6nA"0lc;Xc)DA^!Abm0JTR9S>@"0ot<O'2^OI7q>UGG7Ztp8>Xthl<MA(JZa%/'&UFWr()kS7/7lqE")K0@)tm,qI[JAbPnsi=#>;+.f\0'RgkWE>"3Z%le8(krU"a=`;8"sN8\"QEl:'ss2J>4Coi1;itclF%1nD@MXt4QNfI(j^iH8`\K^b#t]3p)'5->aKJa*G*o?4St6X0+MAEdA"nIYAJpn'GoP)B^hY$Y?6\K'3n]&+=N:r<g%[aPmuGU\I7@Pc05c'*6/?'bF$LR.PIJXD8-9`lr;I_U-7Wso[6<bS5OUD5aOG"J*]tOJdmtsjoefXe.,kL&oQc>NLI6m:;+<<rJ>LC17n'3EV3>?mCRsZY;a/dGq'Zf;Luj)pjfG-PO"<n*+:ug%([2mr:)_P+[:b1Y4T(EO@pYFTAP:d6@#(=E-eMi*(<5BF-%q_p=YH#qRkcJQHEm/-i9J7c>3^'"mIGq\X&&l=)JXO;D$GfeanKYV(1EO1+#2WWb?>.Z-C+9TXV!5-2Is1*mlW)4*fLe/:OF1JE3BF4mWa\ucEW.E=*A`XR,.0jo5<9p+:&BN>cWDVkS(CrG@(dVWt9dulSK1Isl_-al=1s\7F,,>\(U]W$rI[I\f<qFM-oj&@*/::RcA/jT.jTFcqA/IRk?d`_ONN/C6GeG;X4[^i/O0%3.5b7V?fd;<`<S@D6mnq&QN6CHH`j!Ts94m;+pS=NaRtO>7icg.8)@2hnO-jg>-eXXqLrbR^OZT'G1TS6oafn7>rS_);pacQ`an?5khS"(m<ET?5ILrFYul3ZQk?6H^]HRAmDP7bi\uRqSR"4L`*QE@(r(#6sPG`=k>lX)$6,epCB!VQK)E[2"^o)CV\j#Z?t*P_a^r.h`/hUI`cSI)q#CP]K&88=_KCdNk^@b^q4!'(G\,EQC"u@0qVok:aRY:Jlh?49kQ*[+m?4+-p#^Sq#lXR5]DIj+r&(9*$KIrg!;6?Z+JY`'R6L7?7DW:k\pH?&g+5@mDl:QFrn5d=cF\J0ABFDr.rRP3n`+nb?(YA,\[:l("HMGc6U%da@`!FK=H>+/OuqD"RURE/;jIoVTAWsJP/VJ!m$f4<rgbl&^/mk0tQu,?k#T*'W!V1qaI]k+21EuaSud"Hg1=P[BU&3efa^?NXY!C//MclPF=a/K:nsOP%3B(8["ku7T@$iGG:*iCGXMsEU4ckKIN6JTk#J+=9je3[%ein-n>dKS;NlK'DKIifWEmgnh\O#]Q.rD1Bk)&2g.2&f&^s1e(T)5(^GV4XN-<6W<;4AB1,4N<DB?(OJ=rS+,+Hi>PHE*WLTEnEB9?XIF,Uf[M`,iJgJ`9+ij%VM9cEhSDklhp[!G+QO2Ie^Ms*k8k\W58@WktR"KJ1-+DG"4-T$A!iX<@`J8[Fu^Ll#i;Q7)gBcMed&&$Be?BCg`5VS4N(WW;3(i>;.T!i6\"76f+.TK[Ro?7@kOjK?@egC"20s^7V]Ut[\)f%aNV%mFLri'.K_Sq4V$/r9#rnVE>'<2I3]`80VXb]@@JZ3:kAJ.;'M*0mspR(=8;3l8uH_$;D\4XG?Y_\Z'4(Ob.\6P50m/V4;jd&W]CfZ]`:@72/1C5RW5L=gZu)`9O`:gTrm5X$q9e_p5(&f\gF(7Jss*/``p@d<5Ib+7B<h'=>-m_9L,$3uNYglM8gP7u)3g<rTbR2uYgLMLRm3[=93sDFNQaX:H!,$:Ql\l>5Fs@>Fb8mb>$&!88q6F$:e&MDX(a^iueDinmE]:kWiC=QS]B6g>8'\4V6C2mJR4@+)Rns2!3MJ6jg:_ro=[UWLru%/EpL968Nglc53^Y/?8HErn-7:@Hr`c4;6GQkN@G9R.V$hr:XpibC:o/-X(aI!)[Q84bMfOKRte7d?ho2HmHg^oE#SQQ*H[X#Rel/RB:RF]#%95[bU3<?#qLL^^,?HR8`D*BDmeC5g-FqidMXLY'Yq"e^qEnSYCinh]+eDMa(2)Ra[KE[,#gQ,OE3Z.)RL[Y#X^S*72nW[E?_1=OmF26dM[V2k0ZjZq6ub[$cg-"u4Yc<[t$T_^`7me9c@LZE4i5`-Fa&CnmaXQEi%LVhkldF^Yilh"Z0tLuo+I^b]$&b7,<<)V6&UKf:N2PXc#MX?dT^]ltJ)#+Aa.:3FSlL`mR:F=7M?2PY]t+1Y#)B-PEu18K(.9iC/VUIl`9I*1)#;k(q9PH>('kW)\CuKUimh>>9t"2JYa"Km:P"qiAVu]Igr&FYalu)5e#c@8AHbB>#V)g(ELn4_VT=\)a1=4)B4o`#:9G'"ba,>m6&=HQCEgf<U0\Z,&T>'7hV'=CaE`rqr30%=k9@GbUg-sn/G5?Fe6H2Z5UrmS__lYWQ/#/3mB`<(p"K\c#r,lA3DL#4]CFTA<H-0N+UOMR+=<OIrY(4_[.76h?/3]70L^_)RH'pnD*hJHoK$o&tWFK5Z+:[8$eEJTDg-(T3khGie]*2NnqaZE\O#+0F^=&7'c#]XHqMmdG`PiEf':rM!N;!Y,^lMQ$m<DhMcP=_NWXkCL@r2t>@QfJQobW8\>^Bjhq"@)/h(@$U%>RGVKW8]<ZYT,s<"M3#=scj="A9#G3-">K."$rhhi!*\I9!=_^q=c'?P3Q*V4_E>!>#R-Wp\\fqVI*C]l#/FJo6TFN<j(K>P&n[gZ<"P^PX\qHQ!3AT1:=R_6^p+G.n&ldS`8>Q!O3qOboA:pk8oTSHS_DM3H58<<#&:aVP--Rs.kAY_?P+OhcN.etG'IPmXYh4a:lDu7IT5b)nJdh3dK27Lcp\5E1t;p-1TtFda*-_074^)KDV=hGZ(R/dVA."nVAMI9MF_&FW[lM'![_dmeLp>c"qWP+2:MVg%UQ"^JW,cth-BZd8ne&1)BTjkc\f]M;K9EiBSbo"9\>3K`Y/N5,oVS5E;qD6E?fK@**>M:phUS+na:R,F<O.;cqXe!:s47(XJ(R"krKJ,.pYBC"!VX^^'g7Bb.!gC`0Ft^"I3:aH=.K]#($<th>]R!V/,GY[u,3c46*ff&LDRiPPo[uO$o241$(u$h#7?hgce:4^kbTcDWLl99lk%SZJ4#rdH`tTK3SOG+GWn5CTqp*ajE`.;(6*[!@TE+q0<O`N!Yc?#!lMMB/OEOBo$?8&ce5F+W.l[+6t@!p8_tK,uVs.98K2;8h'cNo1[Ki2LN_4Co-hXQegK/IQkL&f/:eb93]!O)?PI`#Vubmg5)9_E0eNkc'em/`d?9d$m.O"HH>gR8j3ZS>7cb`fpb`Q;49"^dF<Oksec,**fiWA?YHG:%[sRR'?UAp9l7CU@A2442i]OTc>cF:h@0#("&EAUPQl\$NG;).XuMI&BD&9U48XnJmT6>cF.qi!');dkNa6nQ'JUhRu,i72"EH_6cti2QPY=sC>]\]_<-pk=PTiPun-$B$;)Aj>9&^u?&2(=_/NNu\G!R7G;V;>GcgCo[\uKUK-sl>p#$LDEDN25fA>%,^9R'3XkngB($$h"5F2>O1["dn_7clGT]uPG[)=/$pq.,@K]LepUu.0-rM]>Ln&^t49Qiq7'fp9V9;;3'KO]N*1+A-<R"SS3>qO61Eh,>qF3"9,mgo?mmDr1G7M+eGg>O#Cf)3<l4Jl.)SJ&-F=4lt`m@g$MN2,B`s&Zh/%V_.)s]$@^?8$3&LGemcM;OClh9p7OA\UVLqd$Bo`NT/_4L$&+m.65F'YQf[uWgRup-P)K?=:L^C7$%^3PcBi"0eR'79-aO2]g<r,H`f3UpH.OAp\"!I(3_-e]Mg=.l7JY0FV!':FD*#oiCPP"E>+DODt50SGHX4&f_5?GsELgTo5Hb58R[OJuo$D27sbB9m):sZeIYBa%FRpQa,+@S,<@*iMq"(6W?UKc"pKr\"$Ut?ck);X8e7(I+IXG:VNXP&3QG[]kdc3O!'Dg/5$DD-`q$9W#i26#LQ1WK(q[Q-!*0!Yo?.?>XeD:^Tr#c`8D5FKcu+]'Fp[!)b$i9CC@_=\2t!a;o7Z-jP#$nFgNMb>:Id:iAcuQmfR(f/Y;%ka?Po$4gt`UoMrRY#QWrZSO<g:%7BQ^sY7BibbI<P[T@bkhC(e#'mbe)Q'rbY+9lp9Cb_9@4"+$nK?e+j.0Jb@*MUq$O8j-nbpU@nE3XL>tY\.00?JF.c+2*PC8pVdO^p?VA5&<(9<";41*qp#,@+?9FMBA)(Q)"U%g7YT]-\kWeqVgOhYO7<&MnOeA-6g3h0PfAa`PkkUA'?^[,8Dt3TCG.A0T#acju*$5E*gqgmiRfD*@dBien;g"P"ct:_>rr>!);/R'NYrjX?)j`5*\n0RJF@7o&Y=4*S"/OLb[8XKJHrOp^7#f1/#0>Fq10DaZLlffc4e(X8XP(E%ZRroZiAHGFhR5Ef.8ib+K)3(#'=gs-LOe[/0Amk(=!L=&.JK>*B;W]1s\31LT6`EUmqlg#-[`JFbJ+Cr#;J^ba2%@Lt!([Pr6'6`p^ra!-KfFr'D#*^%&*8kdBeTr`,6_O=*BRD];dn=PS&uQ*Gn7CoX[fOjXP-lTHu]1N!d#o6;odY/B5T*.=:ZM#)oHF:60HV$1'Y+l1Q1V=Dk5Q1G+%&E+?9C\WqhsnGOETAaRs40UcJhh#5#<E=_cVi[3&`5`'pWE+EW7"T!sR+\T?TIH+uo%`@q@#Yr2Na`77)"p-[%L?2Ofodj/F>CcIJM4N_>l^<u+LCY5u,bm(skWCjCP>F&@q=J2.!@0Mo?>O!If\fLb"b98#>.<adX`41%$%:.)/!8(rDa>P't]P$Q)ju1+I<+#G<qX+8mPpl/BSp9FLi-f1^7_k:#tAaNEA#S[Kj3DA-5IrDoE>9u,ioj0T3)&.,skqp2:;n!nW48MUrbBbjsc3tJmU^c<lj&[8=u)/B=f*Vu=&qWNu?^qD+b!=alMSe=8jAQZhOuY#HC^btuaX?2:RXnDF_uPc2<pmS?RaBtim1Xfn-sFj=0m3HkMR&5K`pY`gEn1F(RCVc8-fWH&0]pN?)+o0ab!dC-YN0B_fZ1?<%__sJ#;hgQO-5B<7!1Vm-o;n;)O_g:1BnNCa&pQj6G8iZ/HRC$*s#rKD?Hjls39_DS9b95_:^(FE\C)81R]t-@<:i5G]=CG[oAT&eip%6>[19gJQ%b/3Jj\sDW>11%`0ZC@Gpr._;<Hm80:OZfQaD:CkDA,#Z3ta9hTkH:%0Z.30-Bu;@"OsWC4rE8rhH-G+YT1R]78^M)W,KM[LCUEc40l8%`a^WF<,Mc+T+6.jear1+4b:KP.N1m!QLdB>KI1cFXuoY#HN[9?o'<#Pc0Ac0g@sZI,HNX&?AP?@W1ff(P*Af_Dd'?@O:20=pWsA]D1lnQkHH[)b-$W*B9FP%McL[58e+UPCYoW`4gkp--cLeD[oT8?W@DB^]6$0@^0]3>'ouSp/q-cPeQ*`/QWCaq1Yn$?]IF''[UfuF%E.IC!SK"k$qZn"ZDuOl$AJZi8u0SQM;@_N5>':d)t!,=Xg,c4M1U=##@-Q]XdGX:iLioYjMpdWSGEnlWqnig?^&W::4"3\!^+77f'nF7TC)Z`)]",.p=;<@$X"73ZKLC($X%aX?2r&Jf[5cgi!8"b<Z3Dp:)/k#)s!?O?3sEre^GE,\2:O2WSh>"6oV<?Qb2N"C-]-_?uR_4ULsl\PP8Qh`(4%ht=9dcnciP>6f2<(M,D/$2efuVLO!)^U[?j]QJGkW%-l#VLUW?si,<i'*:'JWt[,H@uKo5R.2mKBgJs&Z)6k:rD.BkMmVkS,mNt#?.h\t`r@IfS"U-rWCM#YWNlQWi*LQ9$eeXh;:(u?kiY+$e?f9q;Nm<4,t[fnp\2/\?qW[[sgi%5#mXboD53cpi674@NY],*JmC\M,MPc<O4;W0Y@eN^ED*h>Hnlu4E<@1!)dOGle[*L,q:oB;4)e)hPm]@i"*'&rqFOK?SQt'X,:mt4n7JMEWp<^&ZmIV7PAF=n[Hg#39KD+`O""<LJ^hLH3-$KK>>as`QX3G0pR2D#XX6h_>+DG4'@MJd;GRJ3l$irY<s:-Gc$^K;s]W3D@VR8XQ`U2R2[-noo!EME*$ZDY;cJX62P[g%@/\p#F2O!AB)njBq8=62^FaW4?e%iBsQ@u_CZ\57,B!8upq<7%_Kf1)W[2&uGe`H!T6@;3\a)@R*a4H+&\j:[=_A.he:u)F04EEk\SD;>Dn_Qk)Y[8i,L!_uGPT:.,'<'l)6"0IrQ_guiD=0t5U!7.e$IgRM^*"jYdl`hk9F?=LEfJbG$N%M>]fU.JE7Gc=_H0%VKeVa\Yeo"dFZ&NYcUI#G"KHoGl&b4]i*SaRKE:CG,:P(Gqa0@K)I/gc.>D;/91qQ%9$h[)]7'HnFu:(rrV+:dR>g)gNL*-<.Jr'9uZ`D+Ypo_B9iF.Wc[5@"(FA!!G)bEsBT(-rI4HgB:hSBd,1nJFIPZ20X<M&1JOB=Qb<[>#a53X*WLH<;iEb2q_Bp`iU6G25\=qhG'9fP'1BE!gJkjIsN_3U`H0&TC1c%YMIh?i>Ea5A>J81j&-m9(AP4.+B/e8.E=irqT[kNE9G7rX#4h`,cu;B(df]]iO/L"qsRZ\NNl"?815Ci9%&uuCF<^KB``"94`&_O%AV$fjq9n4$>6!F:s62Smm9Hj8r>Ab#&?WN[m'iG+(!E4=nd;\SX2i$+fi84'rjKsbG'i6X?p1;+3H2U`RqIo?'nH\oR0lt"@d/JYi/SW_V!sg6]=%\M[L$WJgl?&S;FtN+XF=\,u"B(Nm[+Kju?&]1oUb)m&g2esWA7b<.,.!Q$_nip[.D.N`QDkh#O7h^&c1^fWj#5`[X+Bs5;R8eVdl=.cfRr!=%a$#i).-83YRn*N)SU+5FVmi#pfljQSs;3C.L&?G2$8RM@fDoS=W7,.#FCeXPn]k++#IaZte63'#8U!PFdj9EVB"\.fUWRaW5*_7e>DJ5GN-P]'iNo=a:J:84#*T@,cq%P$n(!']nNHo2RC6$caI8%>G_j4a]+0CErZM2tcmO)niCKV%c[t"@[1\Hs/ho)VMD_$X!LP'(Ine'R]WSX&Qc,R]&C.M&c[F7Ueu%K+"Yo9]_ZYmu=hD^%hgZr[9VE-VZh-*NZHKSU/*pqX!uLf37g>DF8P)?ZePlSjqSk5:U4UaA[MOp2blKL3"2)NF6?]6Ti7lR?t00AE<*K`03(YKg'/S&PYTgh*kG7Rg/&b<4Mj`I>!k(rYuY0OfKi0RhDG[R$V!%Y"BQ)u.d(o&SqWR&V2n-IF.!SE'!'\u1E5O>>-0+NGoo)N"&lg[NTg+f7&XJ\M:hcl:%T*3tG]qMOZJ4JJTDO@](*9YH&)1(CXSWTA&n0[BQJ)Wk2,sko&*^G[9_n(Zo"?$G"c,(^Z-C&s+\`Ln)78DA-![o\2u_=Q&`d;]#)g%2dgUcmV5DhL%rku=QdM)l=XIZ+@%9cBPeT#Z<Z;"dL&&2p\\dO1l?-IChQ/p#+SHOY`^3F=WBi"e>d8Zutf>@u^4"hNq"nDfeuGPp^J\<nTS&CVJneWK=UhPT=bm+KQl:CmW2Fl<;&_+!$.-`F\AtH/p?#sIK8rgu\b<LEp(V?b6"Md3Z;%S]:XeB++t@q6;ER1;An&Y_ij4Zoufse/Sc,H4p7ZrBi"4_a&FVXc!IF)=lu0$G8lYAluPAPX8:h!.FP,dCOX#JGXSf\HFhTlrRpm..IO]RGrj_VKba2HEELagtf>td$'kb9C6"MY?oH0s<3n''K5_PjP//l[dIKKlQTlMm_&8ti`>qeA7irip33*h(*OVQmKohcYSU=rdd6&3h-/a_/1eP2J3&c'B/uGg8S<5]g:rL]?X!%@T57aM97aF8s*J&hpqW]R\g3K3%[edC!YL^0A[n5m.Y\fsZ^@Dc>!QkX>MpAun>TRf'a+UX#kmD`po,'CaRls,]+.C\rB+4P^#s[i3T*ldb,&R`m#q/D2Qf08Z+_GG]@iY+Gqr9bj)jPu_6S[=SV$5INdHHbm:6G(,(6["ZceDQEn7<0s>PL@be,<mdDeM83BlLGkQ.q"j)>$_%L(4/B;cOMmKaCB-he!CCjMCn7^If[$GARm=<)p81V.[X><7>:n[`Bo4^i6GOo]C`aOeLurMNjQ:i(%L;uXI0dpZi<9<[.W@=B8k1$lGjsiFD<r$'Dh-T%mBqcT'--QRk)AT_Yoo_]*(8oCPes)@7-l[)#_u"*mPaJHEN_>aqI57DDijD]'j')oJ[(MSPeZ!f&6_CeKK:K;%GZ7="CoL##h#TSPp02XY-e4,Re'B1+$`E;+"kHH`Hb&R`apk)C<CR9Jq@-Q)*dK:6UYMOqOji4asE_IcBSpTg,`G^a2&`V*jRO'h*3>[fG78-ak$_QBjhDA[YK#afH.Pi<;nWOX<0RGT,/HZ.9<0A2=Yk+k42M6M.gFLdPpZMNc=)t1Q@$jN](kuigTO71lcF;Tg(iL0P]E9;GB:0Y\iYbYte!L\5A[l#]E50%[pQ*^'@<h0j4hM'a[*mVL"Z5I-2#C"H':3ll8nI%I]ULa$@X/*Q%"K_!fJl7D!AET)SnK\2_DkpoK]^e")?9<[,nDh`X(J^R_AkV%]'`39F[eMYi(jSd)ju8X)Tb)+/bOsdO0,a=^^6A$V4\odOVd`YuIM4HNn[G+PlnQ,ll:Hngj-H]C*qjF6%$ul*_hm[9fA"!5ET'PgYG9feC)EZptZ33:%E"Aj]h=O#s86;XkKB=\PAcIntYJU9&c),@ueAc!aE2452j0#n=5Hjc`*jUTqXboF4_-UiGD9iQ7thH?_o4)j7=L$IL>.rP<,.Hb$9fu<R;j4P5l_/05YNi%#pYLp>`;g$cT"*?dRfI.ea#RRN""D"Z5b!15&$G1S$m@?$FqM1i<EK'WeU[bl`6$@ro>[!G-6^!6VCGH/F_i5<.$l.[K!\(A*%oFR`rHLOL'$<5H3.-lVJV1PrYX]l[m%5eW"sN1l0i$(_.U?=7L__/\6>C;pK'JG%Uu0M@hIn#^Nc?;6i.TsJ1/a),uNPMUj;(f0NAQh3%V]9u\QJSQ/O$ddWpSoQ-4_l40O'o`s@r7/pmBuXOLq8mt+Sg0H64(WCeE;NSK<r>4e<;mK_>/W!u#Ld[ra@;GP4QE29,jZ:i>H4p7.1"t$`W]J873*t7DG7AXj@nD_ZYMAN)k"$\[RKV4(WdsH1,T[_%E3g@ecLV0$q4%Z-K03'eApg%W$\Q?L")M7_UD<NHP/!Gh_2r>#OBl;W$*#*)Y\F`WN=e;njeF$3+H]DeEkS6!D&L<R3[WfJ/[YD_GCcpn8d[aq9U7'!hE.$e,1r6p@->^u:.X6M`m\ZuOU+u-V%==@?F8\n3K&t2YfOV'DF7,&gi*.nYHCb[:H0bn,e"\&/5WY3*LA,97MN7XbIHUuZ9*U4f4W``8:@Y-qc1%5pX5#kcq0JghC(sJPQnUF20gBp_cC-2b*JorWE9/)m3.=-!1FgOn?HG9`2ERE'I1C/YJ.gO;G%,b=1/\3Z\0!]%T]'$'Og#>riUT+i4024EaI.o5*dS/*uXK7K7['F9`4GIH86mfZ!H9.4(HX&fQ$Q:+s*Up6KR;*72n-Ol8*X_QAVd<b1"MRe[?XR*'t>'JMsXO5D;P@,q]B<J6(jO=<L!'+lZc<SOOg'gNuOTjrU\,hqW8BCi>OAW/6grKFD#>u9LmoJ#.aep1]WTXtO*K9+F#]I\tBNtosSo<hIP_imPHg;T9nQYK+e+?M]AGi#*(4k@+II8/-1hIpY\Y[OCXPs//3`J=2W;O0k?@*@S7A*O5^B(,BGTop*>WQ?[WSRN_h0:??*rk3n`q3-R45\q,(0A4<n2\$=1g-[.YfEDZGkT!Co&RLcaREHjDHalh2'f,M_qjG"s*Y#)U.gq1hg#Rm?$@=7_e*GGRHF5b;:[X2nL1L0JQ*h66uEonA'`+1>7P.fg"c6$;!W!-:M^Wm*9o0,s!Zk=&Xtu/N%;uXceQEgB0o:A:r5b8dR\./UuTaZ)\fuW`[ZIQQk+3n\@9SDn.3`?T"?J_(Pa9L[sK8(*`Xf;$G[NV]R^kQ:Re2l]Qe:b-HDnBVaoqs<7"4lZ0M"YVhoR;f;f[`VR@sR*:*ojU&]<4(+[oqi*,q/"r\o/W;).s3Fn5Bo7**/4isC<8R#1/ngI[1JY$P7-8`4:C-YeR?#OUGeir629[`:T8*,QMZ3^ruc2d>+g\F?eSdOH9?C@(\t1n),pDaOtNHkf,Pu!@d(71A`b*\0Cte#3e,dfMD=>ZI?K?#("=>%_1W%&XXG,8-^kQ17Z'`D!G1BUDp9eSTecFgk+)+UH.8o;?ub.deZT%dt9cN<GL]oLqRG:*@r5q(1n!SFegJj4/Vi=mJa2>Djk1+B.CiTqB7!O:uJ2.#l,[5J86Uod_3NC5lu>BJHd.<h)h6bOo3J#nq"H4/i7^RL<4>^u(H.4E+BFCao>=LZaTKqZZq4TNiC8%Dq3.&_]=sLM)6uKT@P@1_=:@s=t8qLCCOP_'Y1#`Ve7?<-Zcf>GRY1/[!Jml.\NZInFgPAr8tZEG1E8,bdhKLAuF7[`a5;iR]u*AEWG.!(sC*M-Qq/o0a&pHDCYkYF7D+KN9AOD\1+eCKb/*8!?='C^C:gPDW@T'$S0>TrA)BQ^*BV<G/7.DY%c\<VA(rI]2>^)q,PU#56CJi#=O!3W$fdqkgIGM%C4+pB)k^@;PEIEQVB%M5EiD)8]eYfrt9jE5F'PV"RtXD%?>b8WWnfEY!%D?0D9oETcqMf1:st/ep";JAW,t:@c=19>&i.Qosd0AV`hOb`df`>Hh5I^U1r4V!Jf#]Wf(;99MKf]Asg@fbh!=1&kq:^gk5KMda^l,jqK6+RBTEb!G0:F!LVJhs7_FL"FTl"A=.Rk(:A4WM),JjeO$[>WH?],Z2e?GSkE8?J]D5mFs.adJU*/RRk5&nOQ/oY<3FS,>]DfBprA>s;HCZp)DUDEmhGDSit)qP>Y`3g!C/%<7Xfgh.h4:8;S!%XR[=^_US)rT)/U.d[8"Od;9$9J@VVr^f8U+LISfE#<U0,7s?oVBQQC`rA<A9*sDE#MFJL/^ME]`lmDPmSZrVV8Jm\T^sXOts)cp,ff_"nP?r_0\N9\N=XH(9Kq5$2"f#RY8*=c1#RocNji3_j=\X<Yq.q@#m$,9mJ7P76V+7%B#ik>M%]W(rAq'fI3mh[)TP3]p,Tjs"X+6ItV9_N=()M?&cr^8VOHb=VFcGVoZFuWr(FPCnKA^:>W^[?Bs^d]n_(@k!I4\53[,WlN@Mgp)3/?Za?5W^h7d]DLGnm,HC&se\.SOQ""OTOYYG!`Rbm)45,WGUM183&kfUX%aF]^]P"JE>X!U(W,]U#])ELpYVkF,i:#,i2`%V57TKIZ!pi&DC$l&7B6I-da#'cOYWaX(-P76sKcrC*3i/]YT?q,;sPu;kU`(oQXL:kUW'7fRjV'J0,@_d]</?L-"/4fJ_89=;5'hd"&P<VeQV8dnl58%cb7!cUA1?#te7l-<B-sWFA6Z$K&"m.Wb('(I0SMo:"(<!l"![@tDB+$,MN8*98YPhSK@*O(?-_885&iXU>I`m\\pW$IDiHUm4"^pd'fl@.j4<OCUr]3XGu,peejg&9iF]R&MAb3scX8g[@rN?+h9%p'AQQ5;-V)C0T]nsQ^.HT8@(.F0L8@3-E9>N9!**i:&+Q(==[L==/N-NciIr7gkP#r/lr`ZOOj!D\]FJ#!-%=[URFrr<Wl?C[1KXi7D8B\1K:MOj*NV/g%.bn0[gG^t]oBjNi_<7km]^?iZ.16M^8-6F\tS1kR-q+6e!rF_h.M`BH/`1>5K*+ZPg*nOP:#V41`R9"&J8N;l$0r&pZfuE\>J+m2H)]61,"Va,EpJ/S?FUIp+F:<bj[cNr!RLWO6r[G7FBri%rG.HAiCn@%OqdAsjsRQOCu(;O[`aUNtGrIo!4KD=4,&K?>QpHd^>YE5W$WIe`0eSo7H:J&71QUT"HQj>(e=;(aJ6;CeT$Y\EjBj]CbIH_TIhS,m-QAmsK1tpMd:OUO$:GWQCZb1V&1+@A_*PoEOu2nD\95UW+qskU?H'1O:Uo%-pcrP@FS\3Y4C_k%Ja*%]iGt0Np-6G34ea6thmtD)1W><cb.Xa5]tOr47c0\p.jO4cI7Clg$XD>^)j4Z>Y^(2!c_#qo^sesrii`-L"oC&Npu.*?obJcOoH2GVp!l.@['$'Wlr3#US%BT@n'[+KX]DZW'UObhqO:tPC@7C=\_3:K/"Zr=Kkpah[g"$[3j8sr&XWshJ[Ldu]R.KZiC#D"FWANh#XoRn)bbs$a=8nsp[hL;JNj&GaIXhU%kTC'b+&IG9O"#p6@rGJRBS=/*bKn=h/DjE2E!i=8A*;$+35:aDf"$]b3]ph5@ns&Xgd;jY2M3ZqV"Hcb3M>2V&TB['8X;6Gl72s00AaBSRUV`jGgO!qEgt3gtV/T7]l!<Sh)oL90"p#QQ[0OedH%$2_O+hWl7mBh=_XU1bc8fqX"-pssq[*#%N/X\`/ErIT:BpW;e]A[K2-\b*"&nqYA&s@J_GT2P9*^@!bGccu`Q+ZGrYEqb$n3n*4s#rpF/F/Ui??qBZN%4)DAb^ct%GS(Z=ElW)nG/KAX<C%9Iim`:!<pBLtWDQV/h5_p[b5kV`1$g*S3Fl.Z<m=5`m'SA?GVOtu.Od"&-?@*(3H-,r+/@AWc*NLEj']D$dQj8VgR/<[$1KHS)3"l$j-T"(t>Nb+@$W6JBT&+=AHc>8g.+WR!r#0[L^^>mW)q!.9ps`l1/)eU9X8b$iecd#Z8c#ZdnnG*/@J4q5*\Nuc0g,GN>94qeF%7M)\.,&QGEQ*C8-=N2,KMYDppNj'Z7$F3\(^1+>n1UOf0E4&e'B?%slj_llS111ep*@tC,2$I"X!"B,At9A=3"+)0,@Q:h\\]f`<R3`f7FYGYBaANk68aa`P,<q%jNG^MaE&G/p;bg=-3-cso!Z"%gnT\IfT;uTd.PS>(>jjS1]^o$!2n^dTa69cZ8BG)%GkMB:$[9=)@p7R(e5TgO=i;9![VTaj\hG`ZjT$+R;k!MN664CC&E`#$[P7Mft!O2XM5gSS.>P8NVknV95rX=_uqOl]Kib?8rR<s^D2!)9&3iBOi^B;"n9`.g-IV`bfleVk\KKV+KT9(9OcipjQ`duAdXc9t-pRhgK=[42:Z8KRV]B>Kn0G)'R>D]tjl?<B&)Fq?]II:&MG\W^FpMiisPVLh*Jb<.sL)QGWt)mpHGF:U1*4.u`6CArd-aDaqZ`_V80lih&uPiJg)3_]4f98!s3U7;[QPMreq!hK^Ic2G&?AdN6G0ink3h9Ggs,AASZbR`jO'6;lN@ARe^']6f$YVDNt#cZ+kIiHo)4N"+@h!!VW-7sqJG.OI8dX"1FV2SOQpZskmhhDjEsNacP8c/R$Bab=E*8?9*\ZDfdUj[/%,?:m%a>2qK5%9d#6k8L:Z/h+/lA9E=_Rk%^DPK46j_Mi"#h&Ra7m;tfO+[g^D8Tt`O[riK<rk(=hkf'`*3fQ`V9W>hY8h.6)];0+``sV-o)7@<.5iNuRX+pg,!jQ^J=j3t/D`t2?cU-N5IgiOSi\!2V#W"1OZTh/Z1$`+-k,%q7WIePgB'cH4RR*q+I(fE:'5l;>K[elk5N^[?Ten+M`RJ-rJ_PrOT,3gJ1R`As9T2j1jpO'83==4IqJ%WKH\3u4*[^Y."c;p+CmC!u_KZ)\:Re#-&^p>ajg:ah'$l`aBf.j!VX_WTo(H[</*+)GV9.K)@7oWBFuRmU%mY8$3-HuSDu"RD9aO\HI^5Nd\2as.%o9TF49m/MJ[\nP#g1*VO5lD,'+KMK.NhV6BR%kBcLtL_sM3Qhk?:d?5PNEn[1_+HZAQ:j5e=&NVGJ)Qp7"MHP!aD((3=$c,o9=1=u&BpKWWI7MEE'&M#>QU[2d]p9+d.J%J$8XZ5Qg<!i$@@ra;Yr./-ml9A[KM)!:D&cub`-W*:@DMCZ+PC^FZk.*/RD7+Zd)+8bO[S3A/AY-F-WZ`S^9bZZR8I:\46,Z>Zp(17/M!)\Dsc[h\;<"*lf92:g0Z@OCWIgAX4<%.sJ@@&jhR2XV<eqg&6bjIVcV&.=&EHIAu9]W\8$/0FmWu/%j5J:mA.23FbA$9fhkt`le8S^(^\&8JMa*dj^Rd.Y@WnCU8AA#A40C'u'&.X'S9A]t<i)9AJ)%em0#+_$]$#*f_cT'5*%dR3+PL&>`5D"kX9!j8X5BE$L[3'8T`EiG@VEd_:a:?si!1\=cQI5SY+3[XT.'0^EVUMEm00HmK9<VT+)81)L4Y9!W"Uh?k#K9,rCMAh22]oOU.:k+5MY"W.M;3CCNhugP9_u<s*hhG#Jf;)[_<O&]'nTB?Lssrf<"J.=2,jFF7Jt7Q>!e'tq9daMP3Na8__tK;J$Mrd9go1P'8A-X=j^8O#Nn<u:oGJPTELkMg$!UT+/1tked+^s#%Wf$/f@EE[L6b65?&Wrn\_^8_?AAU7LRAtn[?[5s8SRdHQ>UPVL*6mJJJIq&#i3^Mnsa.&8QMJWQIs!dm=87;?G(Tifc4q`!ZFUb'uNHFW@jba!>r?,(GVNeGVhmrS5W9R?/_3`I#'r[S"4i#f(u%]mZXRs;.hqAAri]Q%$'KP$<[n\6[9!YjK-3'BgUTXf/.$qUmcpD]+0/?i6baaLct'8TQl-(g`1@@8I8\oBHfGLuRrdK2]#<]f/%8'7rBZAD?I)FQknnCXY37*>plTH^SohmP'<9[k:JDhqGT.56m@1sZ=;Jd5tW2iul2Sgk.#s=Y555(Y'W&D^P9=uCdCUMWIK"K8EKB;p@8W_nke"?K,m(<g,.4LLN<B_%fI"ZUDM))b]65Q@r8hg#r5UT"sQOTU$!\T2><8<8g"HEaB)N@_G8N!8kQp_e&l"n^@&fO*,<B+tO.TLj09gT4&SDTKkpc4b]hYKVeoR=_u:k=Em;PQb6tLNLd!rb^#?,K>_G>MVO'VNPBYWE1P#-QiD!h(ne*>d"Pr>mGQ(!K`@gkqDNIpLjK`E+@#t^f`seA^_uN_Y5Qu6Tuk1siVY.Al66uo#S?O&_E<CV:2Pk6(sUTC:be"miB995eX7s4cI_Q5#=KmOP4=!>GTBGXQd9jl:;j`^:R^5m1pR'A"VtmdfEQHl%N>,sd!O"X,E],0R(YOGK]f>U(Y!t@NURDC0\j.BD[8U"r(;#>1^pYfn!1Dk2VZ.T7;Eia84Kd4d2i+Z2aQ58-=K8F$fL$/iad8?aSq.2Y`M!LFPttkg,P#-5bq+5_B3!">d7?Eb^*-gJ]3d*c21e!7(1,$Dd`[n1`"9es^M6R9+Dg("+1"";iH@CTrZHGll!Xa=b^!dc?Cib0+;\(Qh98o%Hgo)G75qA\J^8g"N>9'T>1ur;<(bF1mm0CN!LZmW3dJ,RQe>R<iRW,)$LTNd',2q)JU-"e#%Oe?QQ>6=88dm_FR)c0_%l*_m;\JA+S[T>#a2s=W8e"_L(-%MrA+h%pG#L#,+R)g#PV!7/to4Cp%Gk0$=lsR%J:F!0k?;g],/nmF&/C&!9#\$7>AFlXiP4^7uEM(D&`"P,Ng&sl.)S_/1S..O=fPmtXR[QX#&[0#fk=PO9+J:,cf$-#WD4Pi\@A)ba3&Wo'WjYXc;3-VnN<i!2uc3e\Uq1/opWT]i9X=![;KPTCX(IA*\qhT`eYdZnukb\=MN1+IP3\kc>&bI@.eb//4JcjDr4D*lLW]3/!b12kr-FPUP7S\&O;DM\55^n^etuc(QScE;]?PRM&f75B(EZ0K)nolXG8M?^OtEAXFt810(a/\%5`7EUc,YQ2M]a-FL28c<E$Rk]N;J$^t5,j(1g?[LJ4)dtd4\+H)T;"EY(idp_a[GArojH\fp^QB]n.Z\me.dH]hjm?P3As;'+G\cP(r1B*<cpSNKWA>Q+qI)5m<-KJ?O4S26,H9VO?N+2[pnbi*]oK=gC;LE+b[GN6K33W:[%YYq383@%fR./pQDq7u5d+]?Ji0Qe[k2O)d@+.QolS!JiQDk*;A9L2*r_j[r"e.IY.r@mfEd7/47j#\hI,[(%ip`XDhnX*b?"-I`L9dJ2u/d?T;kIAdU-BeLNCI@kj]D!\etEq!7:"_C&Y##HgH>Q\'isK.r>XYi]U!i[;V*_1T0gL?kAAe)U@gE!0$M$lF+Iob2XV.<q?p-0@@OOI-=KN(WLF/_&&1d1J9-g.Bjkt)k#a0po;@7\qZk;4rhGPO!:Ph(_rR=j/SI>s+Z=D=@,Nm+;`Ur0D0EG$q96eXPIr(45ZKr?H\9[&ltY-2$$!n([>KLl5$`CTtpQTF\Sug@5%3oFNcn2Ef_,hbT42%4$:Z$P<^tmKDHJE9's?i$.MLrc8:nj^gHb:d-c0.m10kF"0YJtiRY];fUaASn'l0`%cEr+D#h-H<abO`;[*ZJ1OX%^Ai>>Cg$<Q6+7O\W)6q^/Pqs8Y&ILp55cH%`;HYbP*7-jF"pD^'aK?#fTRNYO8MH-Hb42r7G!(OWc4uYh14d11sWR`-V45>KX$dTB0LbgY@8%PdFV^T?G'T?R=8'F[uc:+<&,ND3Z+1k,Z@AMtX$t/n:Dlq[Hptf]:P%-4Q:C=F;?.J!iBSVQ@A`kO)k"H&#Cf5MnJeEtpcY6'R?(:XH0N1a_%E%_Hm]N=3S<jL-p/+9*enUF,$IuEMBnpsb/c^WI8!W:d3\"I[O-=@6!6eJ)3G8'Is1RS\FSpG=uKRjG^*Z-<kb;6@[7!O;ck.Wn84k#sRDa<#)S'XjHo%#C3d2[BO=J\F]ZQcs;DcU^?(W'gIBEEM)lDBV%@dlcMt?$a#2R)hDpTZKFTYh2NM2Q1<q,Oj4WF(K,Ll;cqq?Op!%brTKFqG3"`DKH03**N[sGM8=?FsroU`Z$n5*pN8W:pdlH;,9oK9DH$9-XJ,82O[?8a5JZid_g4!>@ieZjI["t5$b2sfg,g[P+_K:/`sV-fAIdQkM9Ts43FugJA/H$aeG%\Dff/&V(28]t(o(od0OAY(`_):\tuiFHrm)9,m"Y@h;SZ!<IdK!hD#\t;K)9GNtAc5*(?5qG9`DU<^c1*>eX!82-b51FO-E>c?ZYe%5,l?1T$.O]`#;/PbMA?'l91a%.:HON(MT);*<V]g/^le7iRrYe2]GrT&Y.(6Qn2P2kq_pFT0T&apu`Z/X7NBcF-oX?<NUc0cYsMLo>$qhOKF!-Rh/<u$71&%\D4EVnlAWZ@Masn5=T:7\[a>C#4U?<YaIUscCUmg7RdEb<g_l2MK,[jVAsf0Fb#37nEJS09rJpY'DfVqGSuMa>$s%SaJJrq[frY`T>$?[ik4bOR4*AeASh>MS8Lj_[L:rE`Zph[b@\hG0%`+f(_f+Xi<cdQQi^W-l)+%DAk+d4.]/\N$3*H13o*d5lE>M1$^oj9?[luou:]WlD/G;GbAgRFT=%8I&[.9*L.\Q)&pL'CVEcKhH$4*nqgQl>`n7h-:ohV\rG"ErlTf:9(GUd"c$R646Q"4Ic!ebl)Os1d_kp-P&BH:\h.\t8#0eT7C2'rK8n3^3a\dqsQYp9ui@7/r54i-Z>fG?K99o`MOk2$bAVZI=(P9O''sa:$g9(Q':GfkYOF@a5:mt_M7c>jS-P]:*Q?p>?`nc"15:@2/],!.pHqLJV)+*DC#A!QlfgQa6NZ47G/lW'>;(&pn^gW[^3h'\&+ML3KWcAmJq)o:0B#ID;D96J`cEY7J%k;B"/^bC#h-@Rl/[mbnlDP0Z<5;m`@,MsGT-]-($A*1lqKVh4$up\!&XNL-h!kOpCP&?gA.f2oSTFX$RZZG;D1T77]"T7i-q0_o]#u1PcMqA8s%&:*!n9atHj0+c3d#(Rk1EHCkIag*YngbmDHN1L9\XH=5<o8'$(Q9FmNLXBAS*6o^*Je(GQ1E%Lhfof30P(S%(T[>uh9T*9WQ1K=8W1PuXr_+Ad-RNnstVrXcFg<Q--9FbH:tap145HNP9eAW/]A"_<pHdiMf%^hqci&ujak!V^GXs$r*5AK!EdM%8g$Cu%%Ef]"LLa,-E2VbRm]u'2d=A""uNR9H^%eUoo-uc\[8c4e95r["3J/I7!ZmF_Q/PQcRWB4MQISUC!rdD,_PZ(HV'Lehm0i$;]>OlPW+1OJ:uo9f'S^=hC`?-F3/WM<u%tIXn0a3A_.IBs]RY`=?'ikV2'L@IWPBLj%(]/4\s'$]`GmWlt^T3!VlT`D(\ut^7F[hd(ST!4CGN,f1?3>G>5"l@-aLPmAUq[qCYgZ8qY#^!QB@V5H]*6-kXhCdYh5>0).[?;+@Z8u6=U0ge+p?(G&3JW)$*&n;uR<YflN/'_;jgpQ]"IFgZMFPAaZB=DX<'i9nNq5Pf3$-WEarcP,]I[I.+i1!bq+PERQm`TZ^4C##EsDd:F;@YR^C6;MuRo98(dr2iT&%IO?&mE0lrP&Ce^XA2CbHRa"BNdW#ap%2#A*R3%(`H2A(=EH2#+%I]6[]l0Y:L,@Sa,n1o_mW"Ld`Ei1)$'l!_>iUa+j,cXR9'!J=4s8T63K]"h%I$MX>+<:<^=Y-=75q.qf^CsoGEu67<#E\N-J6rG3S/cL=$eh.:q2ZD2k<m?S/"3e!6@QD%0$-53[+E%/Bj8O,bFH<PL'3a:<6%N^t!?BI8RF>Naj]f`n.C\qB?j_&gLX@Hd+qHp_!u?>`?415Njj;)CT3M5\rG?f$ePuH=uM@@Ei"Y<Q9ADhL,[NdpEEcX'mOJ%jG/DJV!FJS:Uq-/`7#'^&L=(`T;GXHo)uM-+-"9*HMN_.WP7rC%71;q4*hnp-(FTYt;Ke(ANsB:p1l2:DAPWhGk/@$t&f2]ZE]d$kcb0L+VG>aRN=8ZRL***KLX4@%RK(99?a5kIplE1UAOX3Z3'a%#OTXB<+oaWTp#ehBV9Q7,CX$,V*3&cV&A;=hJD05Gp4?a?f.s=Ukg\GVM1l:Vt@:-#;9LqeESp4M7U-dKY%IInq=jogh`K@FaVC&/XLcF&/;fdE5F!KjpUY`<]Vo#G,(hWn9$W&3?2)dE3N=-3Bi"_*A-]9YH0emVlZ'_8;SfBn)#pak]koTT6VB*B7sO=gm-Vg(QAObP+_XaNP^Q9E).@k->1$nU,]Z4g[-,YO]oZJQ[1F9h%q)cA1N#U3mTH)*!6*L(tmQcmB?Z_ON/qR=#(G.;(+,A.C5.f1nU[=HLE+JA=u*OXE0WTC!#n(&"?h`KH_Lo+>pHH+u15r(XpMb\GblL94Kij2dAqk73V&M(B*c=0SZS6HCOF>>9T\J'-3@`q95q?>HnJh*1&-1ibDo,tmdsp/]c:p]?*9/7G9i\<[F`^FDPu8Uc8_%hM,EeltAjlhRiX<,=!V@+#b\<t?9oQ=`7VRkG0mq]24@fn+%hHIE`Bg)))e3-K!WT3Dt@%dW`/T_en@4A<0Zt^jN%Gik_>BX(`gh"Alp8&Vai+6UT,UE]An6ZT.DEk>:-)qC/p;+DR"J/o)=fE\]-OSnH_?iJ#O5HX5EMB$93#iIm!51oL;b7\(YdHh>H\=\CPo_O9M#99br8"G3rp'.ph(mo@$lX\9ga7\_"LDTBYl9dCNrD9kY>8gunS(SjR37TLX`6#Hu2oM[DFXUf>k<+bQgfbDnsl14^6Bib!V9NY.n%3),15?IaSaVpupa2d<9h+4g?bMQ8kB+6cboj+i8=,+R0g$3%PZhO9nq#T.;iKF_86LX?V(tON9s3XK3u)7$KnXLM4&6RusJ!-.W.('(!>,#mYHqI[Z6suD[g\?Ri8ls-fMF$7Z7MF-Hc.qWaa$9&O*GDlBF`+R$EC.lDrX/5@7Z,?G,nBjdWaJY$RTYo>"i9+0U14_L&V`,Id-9NToObRPB$G'Cr3I?(*Y$9*=Tkhi"`a24g6Yb$t]'0T9L_M"Yq6*J%G2"(;R3g/A+j2tV(b^2%hX*d.:1]"2B1ETCISq.p]h&('2*0*Xs^/cFksBY>-t#jF,Gu`XS"Lpj]jM12Q:nnrZd)N_*AV3oR%XrI'4Fg^9/J>G0MbPhS1gX$/*lKX[Ehe;Xq?qE,hd\AfXq7\-YLhOQ7%2`O9BTQ]E_'_TrH[P+"BWp"jW&742.L'B%e:F%1MLT"->2X[dJ'=N.(ca6JX[lkZ'rZOOSm1C3?Q,`VRV[Sk*a^G.:gNn/X#^uq&a5H_%]Xq6)\^l7.o&@=io,CVrgl&tELatfW<FF$d@=aTk\TG;/#hCr8=k`X&;oBsb&+f&#:0PO#.]bbR"PQ\>9._oS2^&uTpE^oRG#+9&CQp7Ni+=oj3tKe#CTAT=YR<-)7Tq!,9^eX9uRD^_73'Fq5uPkoXSlUi=$T=IoWrK/+q@H$t]q"@(Z[F>3V>dkLQ:k,3^`@b2UC+[.jrsdP94.5fZuTdTfN[jS?aZr#70+9^&6<Ko9agK#fL,RTE78WM6L40]Fh#(*VDG3M[Skph*rH4WWIEI;r9-(ZqPmi[-G-b*`c@i8Q-]p_H3Lp6F&3Z<\XHZ3fHh7#lQ]e;]9A2kE'0.k7U1+WeqCc;JEo:5B^r)?Z"L.=a^uPL$sMM,?Ls`fn71&V0d:EKl(BR<qFN2LRLnu9X+HN;aC;RMq87<nA5r?;5sE1TCC=+:Wd!X`j&Vg^ihAIo=,`=BW`bd>k:"2>ttJ#<"L<)dGU+ZO!;>'ZZC#ZINP0>?@3Mu37'oNR,-08BhaieUKH,ZHq,C>rt?(OJ3r4WFcYi"PeL9/$3L>q9-&l'(_KkNSNl?D,og#qdGq0m4TO(r<Od("W;,r9VS=IkhlQSeXJd.sN212)uk\Q&7&.cn>SWG.QF,LRNANjWAT&<?KMdniL-nE@<N-b<6bCd;%ZuDT(#:Vi9m0q4>q3\u)Lo&!]"I(nkdKt=MM5_P817HV*+k1gX!Zr3$/N,4smAG32(O2<3ZuE<F$.E=[\Z-,;&lD<B2qfe6>5[ulI=VHH*jY.rtNm0<8@=0s^&*%Zb\U;qF/-5`sI:/KP&*ZULj33j"^#8k4U&sm$K;TK\>ST-KkH0+2Bh0(O?N\D7,kiQEu=O&1jEu)h"VEP>^YQ>$W0q]DD9fYY=.IPQa\RfL4nj&jJ2E;CW_AZ&_Ha-`oI$lReQPQDlrZ#WAsa<R+o)#JDNO>3i?TbpIq+h+fOe]8))<NX=eFDDWAr%nb7Mgi>\1,7nN18WfXE^Fnm:pTIDacX%mu\.]0Rn6q;`<WCTT[;3,bsDa>BfV%'E8fSm+E0Omo%T;o1]!Y#&9id#',7EQO%r8?sq_hpDtRY'"2'&rGli9k1An#k'bHjJB2"rm\mhN]X@:`NM)pm]q!Ls:nu(nus3+t:<m%[9T-]_Vf!EsdoZjNQTTuU&$WAE^Da^rErb(72.P;C(F]\qSR!)u2(^#J5JP8[A>.WB35f;fSCUNgfV&*Q5-d-QF"g>uOVql-X'qF+pJF&bZ)o8:/jn/<Ku>1tAqPiD[L+`CkcQW"TqeHgmDmcm'8T5O:9IqLC1M:XAE9Xd;c?^>eb=uk_=HXnOK@4CjKT5kp+T`cais=>j]5(IWA*W"WK>F9!-"jDMaI/HAac">pG,]/J?4JD#riXlG>eZ9i='J3t.1$Z>sbam2SdEj%$B`,uJ5KnZLmVq\k=[cD`29h$WbSQa.#*S7`=RhS'KY&NAOrKRbM5`JoWL&Q$^rmn#X$X.0X'c/=)qX@CeWp2dSlCOf.2;gu]Lf3k=+dAhC+W_L$ai=+;.go+-r:udmG"q2\@`k/q3ssOoGX7asjI=?-6/dN\J_D$LW^&5jU@V6.2?*V!NYadZq,!a*Wid#k1d+#E@9#:sLaa91b7_CUcNWMCBAU.W&`7VhZbiq8-B9WsG?T5;[QO;+`2oWBpeNOGeJMDqVCY=&F'8jUfBVFqSAi7S?*"5T1&.^O+`LC1EeNu!Wb+DAE,M:#`lHK<QT<oY_a+^7qq/hGF+@u-&+!)LSgXfd]J[]sP>QnAB-)9dIBCl3fCjr*<]Ce+(9uu:aSm>ouI5*8]d2W6PJi$_8f-P#9L#7CNjC"nH%Q^VGKC;*SMhW'?8Cb!LjphL7GAJH87l!tc[C<A!Z-7Sl.DiQUr?&jtr0=4ANX\=X)#8X[\CdtC!IRR7aqP)UcW(as`4spO2!KiM&[VEgn&2O&D0_aXM"5'`pIqFAb"fZ3.8.YfP6H2D^j"6Y*'4V^51<\'6QF#<(aI<kaJ)flGCCFu9kl**rk!`@\B24aFAqi".\48"Mu\:_]?8Yp9HX>%>gZ8r.;"T9i>446XC:p!3d,Mo[a\dko_)ji/_sG^Y4"hgWQ5SMie@8q`89:2'o&r$\%Yi*Yqp4n<^%03o^&[G#1H)U8%?='7^H5eQNo2jg0H;D.)o4DMdVJcJ#uP1(hMr"6V;Tlf0)=F+%;#<Z>F_/;0/e-fj]*')fnWrD1=bOJLE`,Gl2'qW9WgqF""(3NbDe&r##h.>.[nJ+"A!GNQb"T6m;)$aeFlC,j09oV5%4sMB;oZWk[:Kjee6*!__!<01@[f58)H?\K[m,.(luj5,@%s5u&1^:]W"Q!9Q7#b]1eAY4fhXCie^#W)sbc59%1FH:F:J=\$PPn:4lc6%Pp*9O)pK]S[O-udhdG;RdPB9mF7Ep%.G!tqVOUhN+<_G;'<sQ6j[rTi1J;Spi))G%h9us-SQl^*3_Qbe@:;/QlcR?-ZYVjF!3Ul^-VNFf!:VVPO4Q.!?XoSO#/&Q_\O#%84/5Q&kAZl-a!lt-;#/tKp3tqK$2pr)hq](i^T$]/(5u"CDW3f:ejp[-il/t%iCH,sho6;h._eS"blI#nj$ErE4ogLlH>9DXi4;7%J$o[Me0qu6hJBSX4`ISRW6F_/3b9KJ^ht,$)l["=I_ZlA[t$r)5'q.jOGCi_mE`VZ68R!0r0Ta<L:t(fZu6Wi?Aq2+(&jXjVW1-SHne3F@C&R;21JV(L[1%tl3J0J/'gFCu$Vq`(`Y_=i#[#Ja#[rR(V]jcpW5fe`QHFfmA%RhJ2$oXodB?'s!$3ML?iVtS*@V?DtE<qVh`m)H7Li-[FoRKYqNY<)eZL9@AM,/9-?BP)q`=1s^ihJe?%Yakgh@GardBtcTF\2:^CupRO6-V%ZRb@S(ls^0mMDRd/1+/D\njb(dl5us"B`gN>q&h)GRi6>#W:m3;/*$]ilS6hg"[6+s^<aINg+N80/4d9@80IN/gRm<p^XUiE[KHMbm&EQhV9.`o?&%BVN'GZ+8=g-K_$5#KB_@9sj[9WSb+^NTn]+dUP8pcA[GKO""+QnKAR;bLq'Q<2`BZ9:n[(#7CoZoe;%XClRoK@)eJd^i_?t5kUEfqU_EZ[["Cp1H>CN,O%@BNk7cRX-l^:B)dnsN0V>2P$Cf?es+D7(#Khh!BtQ79.I-*O@oIRsur)"PK]Z\]n,8.>q7U?,YHo^,e<YWiFAm9F(66F5Ej6_hf:jM%8]!1+=sl2Nc8DpYK0NBLn=ge32Br=8)9CQprmK9@^?n)gY]r"Rkg)Z,X,&#epkQ$\o9rH^-RHs.G,UJ5E/-WFiYRN.*$?5f;5U(S1VB(q<l!./`)rlI&T!eO-:),q4tXX4]1'1WlUhrsX/.\Lkb7J,c'qt=EOhnc/tBT[Hm8"%jqu@-N$I-HFV9beA;?koMHj$@r,=0"qh\IRB/'6Dl#8i.CC\E\7g@-2bGl*'ru8@Z?f7fr%<[0&4uZTa7.7JON/?qr"PJ?-\0F>9m,`[jo#ac$_\GC_8/lQ&$>Ml#F/@`=JUnCE^#1&(nD5QL))CFD#u%@GPk6LJ5&BL]I&KrbeI[m3\$8@"]B_EN<#)WNdREA4nhGIF!#N.Qd\m:,TZmcV7>Jj;AB]"qb>!,ASctmMig>I>SJe,M1RH$j$Y`Y$u>8P@*5Q,'=]T%O<F3T9q-=R8?m4IXNmEjkGrS8!pU[mC!"n,7M%Fr%n+7NM9H'tfTn:ZMu2ZrE5n-Qn]X6[2m:@Hd+RAkDYr8!O4!q-n!JX]1d$+#^d,MbW3EmFAdsH@:0r,eE>%`.:'FCBmd;tL:#LM'Q48@7Qm794hPm.W_tls<gXJGcn[<VeY*6TbXd<CJFB._ggg-4%D=Fom^=&V."gfcTj>@b(f-$V$B'bME?H4UE:>5lA;V!18(32`%:21qiI9:__Rl*Z=fhoWc,'Z8MA5&fUmkLO7VlQ[<+i%n#Of.J&d.OLFV@$tb55XH>"85jr#<d/%Fqq$k;ptS.!bkApS:%J:04sKtK]#Geq&+N'3.]OQb6[V0*M3.HS)J5TnItoTMS[l0Q3]Jlq;O;T-8;"9W)o_!X2g80'9e1S4)9HO^6cR`,kDE5ZU9X>53L0L/W<0E&fYeUI)^LhN'a6g:d!J`OR((pB.01d?;n:'R@&8@`Huo19tR0Jh5`_"[Q`C-T>ncZ+&OB2-1%63,/E[/a(u$*j\BR[OaMhn[#7KK`5#<<V'/k4$]:iW[/g;&>?aBS:fGinT/.cE@i@eun,[fQ](EN/'hW4`,%;30DChHO&$t,@@6p1V95WV8CaYq;PW@%r>+6X+'H)#)JuQYGT2`g9MqU+1uk'JO+LUpJZ:kO:Znn(D>rk;@K"aZ[M*[,"9d5kks=T%W-cUKUo'<Ar<Ss*YQ<8!_[b)YE7FTL<b%!C,2Ht,'904AJ+mir&;R,D,hg't-F.\FB2M'M3)Nu>Y>_U6q.TM9^YTE[:M/AY&Jn7C-_Nt8)!Zk2t_L<9/ENfl2M`CA'[je5!9le)ALk$L3Wk267")2DcDfT/fn0)[gVjb1Y]3;3$;k.0:]?.Es3GI+1&T']_bh9bu`>R^7$STQT``&BjjkCEVrN'Pr<"0W3?B_YH$b>4.udao0k9X`[PKnDE`8L+VjG*RbO>YVk%O]ftXqc_`,T$m&A873%2uE]j$PeNQE(9BZB/U35!QV#pq$Xq%fK2NWH'MZHMr34N_GG]H'_/uq\u'JJCU(EsQJeGIn!(ShZ^SZ:\(2BP\8.^5g:D4?gn4?1d#V!#Ps7@!mn/7pf*HaJfYWV]:^b6E9TJpaNHTKM^_LU4=;==573[#csWCWM_AnQSj9aX@^F_u*7HpeCpX:'oes]:4ZJudp/4"\*&1,:_j]*1J.Mka#(Kk:Pn5iTEgqVN&B"?hpDMJ]qN^I:(He+5pD<hQ`PG3*Sn61"9.:tlD;dh0TG16P9D9dtmO-F)j=r)LV.Si'umY>_3r2W3W96W.U5cT:\BWVYGd8Q*H(*d0?;Car+\5[8]-=X$%k>a]e;0Q]/("E45rb/\"BS2a85r5hkd1o'lPD%Xrkmmj;Mf=kZP;:Mb\qR-;$9p87g=OE/:f<sll4>WA'%_*kBpQRd@L\QMa38m7%rji*Y*;BE7"HU%#GP`Znu?(4Q09O^7I18l5)<90(=n6&"O_6U]*aS@$1-e=\pK]XRb&P%[dUSYZse#@<Q^rl^1c";>ms7cuqQ&b<!t\d"Z#o6h6?$=;\t,[MT-O_E/Hp2,aO9A\$>VnCrHMmeF..+I5QV%S)7*,T`f0O,o!ZqlQ@/nRa(#Tbd"J`c*pM.mP[m#bl1r.n0!FjW+N93a;V<O8QmFk`;41h>72M5&bT,&rBuNYiA%3cH2TlYF%o\PE7ot]Q$^[jd4[OB:jJ&u?<MnQ1/q_hc/V7\lI(;"Za^Oe8*7;_K8lW]#!mk0R#6$\qXXq@oA$GdI`BO2$+aVPo]i,j'la'.*iUW+5%ha7!C;#X8?J7o98J@.Z-L,`DW`\rWL.J*4s_*SE$2R`,<M]nk&):O;?%@`k_o_R<M5HYnuQJdnl$_uq+#5FLQ$\bYOTG6`9-&ShV0djIQ20tsOakGb]VB$0)bqhkK?jh\QS%QjM[qdEZG;1DEQ=-7<)q\1<&"Hm_=CCDd^jlPK%W+EJQs\W=sq)ZC'.YffXc2SrQ,L$7oh#$dGEA+<3Z3^_4t0:`0W*0hc;7;G9P4jPtn/be$_Y!`C$@cW'ER.4UA%4e1V2!!""2S/%h>bcNU#<5.HhG`<%?rkT_T#?*m`ZmrsG>M)KB>M6*p\ehV.TQW_qC[nNm=>la[!Fd:.FYe+7D]s<-'9KiF+Zf0S"lbINgKdlYOl@2*MbWnYq)+:BV\pUdj1!4KLiolP5arpYsWhi;6!rmfNfjV$aZMn,`eg;&eq<IVuYt+lga%OJ^p2j"W'l&@iFu6'GTMtERFK[TZ5.bQ"VL8mK2]UGZ2,V.*E2s@XXY[GV)r$\1&@:R]Eb/[sel!e`?=H/N\HYl7"$mD9Y4Z#0_Fj*#3&sF.W?U'eD3#;K`n3e'%5><D9TErbtumHX=sBq39)g8QtE%>SNQE9qu!dHkC@SBnP4EMh3a'Y$lJPGm3Jk-DVIHF<QR^CIV35I+e*QG:B5S5\K0l-8o!1krmW<`fF7VV!nQs!k$69R*4U^mN@c:Cq=K8P0aJp?._2V]CR*Mc^V#_PD7./1iYFB"Kk8"XS:9-O5$Nl$1?F$d_s9i%eLI('>(MlsaX\D$#4MfXPl7Ji.F`u6M'Z,4d1Mhflgi]0hD6\X]i8lDK'-J@da(>\g"TiWF%pc6kG'N*I"UET%uK@:2Qt2.*nPJ"k0WQ!j[EtT,(*f\Yj_l/*QtB2WK:k-VsDTJ4?pYuJEA7igR\`@)O[<GCE:4@!FmOY7C_-[W=!)jTGM6aS9/GW37Gmn>1;D(IBdpR&HsH%H_)+o73ekfC3e\P^XpJm!Wm8JD:W-$@Ta*e]'aGkZS7/tjVu/"?:;oa*DEJYg8S0:u8NUaF'O:::<;5QPAo1>?6Cub5ZFe%)3W9Nc#5$;d6g;j[hsmX"[E8EWfK]3A*h.Rh_,b@&_^quQUc[*sq<F>i_k@kqsU[qj&e8J%bPJo@.2cg:J&f50!;l?s?1j>R<U<u@3_H1PZ6@L_ehRHQBKSNQh(84nV>)Xglms8qhg9Q00f65].pWdMlq4plU-K$,fKLQ#8fWm0;9S&hDMb:H0AsT:CS1PlE00I4?]YFA*Ig^M5jaUMo2kp.:)<Zf?/.9f)Q;F!DFH0QR?*Yj\:R@V$b`?`_VohmUQT8Q7qV77V99[HL@C2?2]F,bk?OQA;N&!K/!,0>ae$Mc5$.$$pcW!+:K1*KAYm8cBlb]^bcm7P@$iVqu30"4DoP>D,?40B\fc=YI<F7puSLP58A3RpMal2]bcf3WCJu<S1r4*#b`_?Q>N0uY?BB6afgr%86-,`]d94L-c[i(80P@^K;W3/A4V4^C>GU`N)OslWT/C9q2YUjIn3.4kUm+`7H2<:ceuo/VbVAtlsQfq+k^si=09_CVXNTlS$:BcNnVT1=;8[KM,a<[_`qbqj0`;o>i6X]=R]$.m9:0>pE<H$]5,mJ[-+sB4\&tVFu#R9A+%Yi9j=/_HaJjeTne3/0BMFhpYFFQR58a)$Rfs/c8Me;P6Q-?,5sN05fF:.8h[)E-5d:A.Nh]dlTo5oqMNTO5eKO.HY$e!3B'P1SfB.T4S]\f+'Jc?j?Y4<Va,19L'_l"o52uu7M#L_h`Bg?l0$YtK!grg<*u2d/949@n]burS+sd2]d;[VG1"Cp\M)L%`/&l)Dlug@1JMN^pi;'*N/<eh'(*]5G5fhNC0eUKcJPD(q"4i3\iRU`7VAVp7%KIcD6\&NDAZ_njs1c7sak6SWcrDq/6(=u=tsW%9;Ho=C0Q&hij+Q]_N*MlsZ/5Jj-H.]d-qog3L>6kk$+!q#)!_]=_^q.D*1$@H;HDk,\C03;o9$oZ3GgW+%E9.F'j2rebdukR`[a'm6ac)oj=<,^'!KX0LIdei3!1ugHd(CquXK!`P5joRel(?d]TN(]s*[V+B7&me]41/l&iW+diY)@uR,/6u-$r%KlS!K);[\l[G62]q=N%DW>C>=&5a(5>_Btj\Jrs5mP?jH@S>fC),K`/BSHW-A[\8s*dVNo=:5m,n_.lugU_E^Ziq&k2+;3W$rqn#+SKFKOo$t@H^eA&^*/^N$+!2n15#8=cIFL;%r[RM':j.?sR-"$%;GQ+JQe_40*II#=uE&HZaqGZj-e%anibobpnNG%f4:.<KSXE`;^f1%#[8**44^$%?]uuQb'q;UMJcsu"85]!1>AQ/kXuj'/e^?lMk:*Nc_JTnapH3;B^f8g>E1\[e$F$AZF-;?T>)1BqS7OedXRD)L-(A=g!`=T?&rNZ<3DshMi*=&IKjgjn4"VlSD@hof>uRHiS6X2,KG\6ggH_?g/Wg<!@jhPs*`OT%'<5\0UunU1=OF3*Qpm"M/KeM^)_#2fXt(&gMB3\a&<,EY1!L&EKaep[37-\b<$1J)QR>\#f,f.FpX6MkkNgu<l@b>bp:uP^3%)pO`5b[qX"sbi@E\$``,Y!sCmcN]1Vp""Kud1$s#D(n[JAi&8F0J#RE(V[q9sW)',e5.m-P3he\e.E>=i<gMpDqVg0Pj`k[6`b_+.1)'I()bNN+LT84b9TAD46:P$cWCDJ6$,AB`_TiTUs1^9u&P*CK1F^@io_Zdakf6U\#5=(WU?gb-m&Q*X1fNuLSR#pp+`Q7C;bY]:#0aQX9<hX'nVBp!C9A('m>Rt-E4):pH*KWgG."c0<BbUu;7E+Fgfj;NF/T0npM,-W,W:nl'sDosfXIKLPc_#;JV[]GSZn^ZOZA@rna`O(qC3=N@P_6M7,q4D496(M4*i%pHP*PX_e303NjsJh7.Q%UV>bF#+:%i7>^2#&B[Lb'f?6Tcu?ZQ;Y0mBFu@jQ@%n9RdVu$GqS_GqD&k%l!A&6Eq-[M_i\54cX3o0Fg]TD*'s3?1R7lbK@g"ObrTBo7p_A$G/n9&@?]k&3De%+@[Tpp0l=Nj!BY<47ZLr`=>m?lT@^/>1=N>2eN09SsT:sY$k!=n=lmQu@.*0)_!E7]nQkbFRbd__.%&:D_gV'qXbgKME#O)a'q+G7)1'h_c>G62W>YZ5KO,90p345[f8pV`RUj`rItTQR9D]WRF*nWSo3SPbc!\88(&-sUdEu'Re!3[/J>$Z06/@VFHoi+53h<09g/.k`sc8FL>p`<7:n/)/WV[/BhrO`;Mj*#=lS#AB0$^h57K)=jZ_%L9E<eNio"tMXCKgkge`]R`Rh>bX*/Ee(O%cYO(O;9T]6VNe:Q;obBX!a4mD4/J)D:4Pc*f=r56Ys-eh]#tEPj`kMAilkKg\pAL,IVr1>nj+@U,'@kY9>PtU&!GZcuIA_s^NWgV6m#X+U$TbcFYQV/-n_3>JP(TNe5")QC)n+,UCZ`RH9*/Q'YRIfmqU$R@2.Q#^gH.k_@Hr79f("]J>nm]@5f,B&r5A58ZG[Gh@]WO/O4Rp?s0#`E'NWmo_CTP!0.]t%;5g6$43_^CKNFr:XS%V?RcA^+9gT:5'bU<%N2La1:`6F]h!coDCp/0$+-iemfCp*aRV>7MZSoXTpcu5upaRU:knm3u8SqM*%M*`9BQlIQV,Ba`$Vp0GqNcY<[m!2pE4=udha-EU\Hrrna@#jYold9`XM!ssi6!n-lH__7";9u!aOf6SPVMY_@.^I)3Wu4NES@g@XS.[&4O/CMW84\f8Sa<ue7*P0Gs69Tbc4l([+RL#CB'N\d_a0<h5q6hkfpE9nF3(r/0,sV[],B%BqJ];1,*3@"3D7NmKXcq7^C.e.1[UnYU`ljmNgDD&8E8bV2PB4%LRiUN7Tr<MpsW*WjqU20T[0+^M=d9TUqNc8SiQ-D$WVsYrW,c#ZKtj`=g%IJ>UIC%-6,JTi,<#0$%SSc&%=^`r+m[R;g*!dr$FkoP6n=*m67S%H,)+ls,jHOu`q&Dab^Be:Zr67kDPT)`LFd4BDC?VIA4=\Ysl&c$R!1"G,+o$O-YSbTU>j'n="GVb'7%B,HC!Si%]?&UUV"54[4W=SZIOqUT<`('F)b!\5Wk5JUpHKMfF',&G8eN>kh8mka3WgN>;<5[eiA8'.i5Xd44/\L-m,?4lSuW1\9Q?`)Z'bpk11-4B7G^Apq[/=XBEWA`bO)6Gh\/LH)=R@pfNfhN8f-0IqO$-H/Xf"h1Ad2M.Jj/b)/f^%:gRqW>b/YIk2iR8eiDut?XD'IJM'/_p[]u>n[pDQ(2(FlTeC:?!Nmkj>)FI@leA)]4pnEgPH/Ll[nj9'%C;@co(^KuG1J3cuCV>7MV7nfGE)cV7pW\rhI1[&KZK<@&_rT<QM`L&#\%<:^d.$\g[J/6GcD=FisF;lEu[9Kl=Pu'EFjkYj=F6gnbV?EDfAD^!7!hPFT+!ph@MflT(:!!R9T5^%2.<Q!N"JR3J8Ihn!>=;pD-"^3BV]ToW/.23McfeD6b)JGlnU#h9cIQl"N&IE\b/G`.:oK-HX,de-.Lp'HM=3\1LJCZBS"uIE9!3CkA@.4fh-pFrf">7/p1!rushaN+sGaCLB1@%c2S7"@0!L9;+o*Q:d&/C2\!$%d"%bW?PpIN*d=]l@Msj2>jtHrL+oj[i0`Q0%r$)bZIrqV:T0KWhj'PH7>.@XbDt75"1P;"Mh+Y.Hm#NP.+#\3LINQ"#j<T.C4Q.f=-/$^i-,jhdPF-E7-J3,c5PJR7O&fMKs1jPP&to99X5KdB0W6ef@@+lVQ+?C,BacbmI'7N^)@37o%5Xp&T\n)_$g*[8H/T($u9E`n*un1sm6Lkg!(OM>KDrc#"&9:KAWFRe).Zcf.Zkm[c@7`G\Z?T'VZ1."?VF<YKX@YJ/mA6;+CF"3AAuqm%pOsNme2sN]eSBjC"[Csb4Vh4jmCXTG:Ed.B@&aY;>foH?e@%%b97g@D[V-2s%3&5&[>1DHP'Q6g[H![cd!K'HlbKUZe6@RdC4*hLlG.u7NMP:S__%sW!S<(m-:B9`@f&(DSl^[uQl9GBBj1ca\!T>2],tWDHq7dGi=DZ$0jE95V#7pMnug`s36'<P$sRo+V?5_aIOrF:Vo;2?i"@0jUB,*],g<2Y]S&mi]L+4?t((3=Wo5hk*crNDIg0HC.$/1sbDjm]Xl]=sj)`cAWTemHCQB+fc_V1:jJnp2pK^m`fQjY7cp6-,q(%ZR"1r5B,/QFD0>VMN<83BP.C8lNdi"RR1',a3[EsGnL(_)=.8ia!s]d[!Gs\9d[_m7DB"utZe)!5]2p9:5V^9cVM=;7bR%ER83lh0Y8peM9?r:7=<r1C('P<MQ:GpXZ-Ler@aAYAg7!9]_QKQcfVYbqK>ulN8>#_kM+tJal#Qe+#VbU2G[ZD0Z.e#T)/'a]%S?MacALCKD$6A]3m0.hM6JoWVU)O2;I7R2fmEgPueNHY"PdC6M7S+KI$XK@s,4adg0HDbGdrcNns(Um);uO>L,l>).S&]@$^%\s<?.(SZDICD51RP%aCNpY`MWmReDS"QnL'^02<PIkPcehVIk^McW.XP2\aiQAh:nB2/AD/K:f/pZG9R["%?gl/[mHb`$dCbN.1KW:sH]6_K,k]H+>b=MIV)TeBXDU`8)&i*g;]_9c^c(%neM_Eu.&X0,%ScOh[UnqV)Fl7O)p<*M:WR?N](3t<Rd,k%7D+^4mTq:9MPYeM.71?R`WKC@W>U/#0SaYf[(aY8lpH[M!FN%G>4$om?iNNYBK`sHr"CbFGUg:fJ6Jlk1sfO6FS_M9>UEMG8T\)P?e(hnYJ)=\g_>>D&UfO)T26Sand)LCJ(G^#^5(D.cZ7?q3Q'^o2QP>h06C-e;j(o3AX-XMRh/=7ia0.&PV+&(AsiW#"_[h[q"Y1p2VV,3K&9;qW)DNpGllb#3*'K<+tR[TN9Gc3K:6JXuMU`,'s+C5ub)sb8QS5GELY/h%>$Y!+O1'T/*Q;G-TIf^j9q2VOc7\`)Bq2cS5!dokko.P4I`"\[AubQ%@_>8^)a@rgO?F/TEn^#*"#ci:4!$LTE@VP11K!ruo_Vs3"OYi2,)A3Lm)',/Du\n)upaMW$An0coc58MGS$`hdNtpBKok5.^8Lk$?si9q'qUPL_"i:D+;M"2ck^#cYKX'%fd<nMX3mu/3%9KNVP`[eADqYt#8I2t6TY9oc\%SH/BSha,;D!qf#8F<Vun`:[KH8a@gi+=8MW2HZiLb5S%!@n\e0N1B$FcAdO;qU$Ag>D8ppCnlGP)3oC@eL6Olb!MH)EQS1e`Db%TceChm_QdH?HLUII-JI9@[r^jPr!nh@8O1!_dOU^u+#]gksrSgg5j<Vj*j'\KA>C!]Hg,.s'+5aW+hN2%s`CNqDZ6siDYt>0jH%PuNQcXCA,4@SPLFl*\MMR/)fY2C`5m\p?@P<]?pc@05HGk3>l3MV1onp]%mVWD7AKe,!sZ#Ifr%*ahIMcciblb]9u``<\(jE('!`:=T5&ZN>!DS\10l6K0N9cW9Y/kb,K`Et*FB&8q:[+'0%=V&VWH9j1jZRYI%*_67u&5,H4d9W[S_)&KK2>`Ct:Q/!qeT-k[!QF+8A&YpDjQt4SReL,`AZ-B<Q58T4tT0j9jF)$+[i59tSd1eMdMLR>5Bb&.X"Agg[_ir:>BaJuOY"Q5RmeYZhP")Vs-l46V<obN.KR:&Z@9F\"41`#+!Z,a1lXO9mYnY*fd=@IT^[DIeH'=R5;^eYnYNK?m!c[;f77`KS;i`CA)>H2Vtcjp-\eNJe\4-U!$c%$m:Jf%SQh?cT]mM1Rs81'WfFCJHYF5*Nd4ZtPWdJk+6U1]5*1e25VG_EY0aBTY]9+EcFH*6j&J06d,L[aop7!r?E#;U:h:7=OjachS'lD;^f07NheIIIn*db$\?:H`$E37CT:PS*u[]37AogpoY1dP`J?c47M)U'&@86XKJ9[$,Iq'4?6Cp'HiZ8*YW^\Sg)M&b]]05D4KEM\IEasRJs%A+4e*,9P]lAQZ6chSRm:A^G&G'3Qj@)$E@0:N(.$2fET&H2X*<'cplPqH`%Rhl0[<&fF=k9nUn&Q-kG015]1/ai<A"?R'B#PKmNi+o;DU'?fuNfA=rI4BfE0Xd%B!6g7.gg&(R[ker"i*dU(j.Tsk.[K-8nir-9R%NS"RN[\'"=<k%5;Jo/O.5R8+D*/WQMF]3nq*"SF1"ltusTVM?>,/"D#o)EQV<:3t&OgIq(;',4>oFdO>Lpe$&0kganI)Tkck`uUS]7X?a%q3"u%o/U)@'X_T>qBHen-t78Hhd``RSbMd'MXqTYib,-"O1V<C2G81?'D[@f3d`1IgmseP#,E;l^Bk!F40Cisi`fZD/V#DSeRD\B&K8EuqGj*rH_$KIVp,@ao4($;ZF5N'QRI2@AGkn<m'^H(P"uJmt^iXXPK6qEiYVs;I+sUqdr/,#)<3/+mKd#%t<'5=e(XL]PrcgDK_gL^Al!V9)qL+sL[BW4N;f#>J^BJjsH^;Gr8eTqB:p)r#g*[)$=D*Bd[te\mh)#Ze3pAdMEPTKVT8n`@?h$B6UFT.?l^Vr`B?u_r2E#-:@HdJoL+1NoV('EU!HR0ETg'<9VnpN=P1BYRFc6[h&s'I(%uc\#8c(<j8,0@lu2s:f&UmJXZ*lrKS";^>Fd'%E>0;c@*0Oh0lX2b_u4]CiCQKA/u,)Eu9eYT))!-,o8^=*+CC%<Q)WVCTZa;)1Sg!@e@E!84)rIe<aaaa4LDlTI?!5fjD,Ld.^7PJ:8flKe4q*_1X2Th"6Hu($N]uZ\p,%2PX=Xl!+Y9d6ulgS#XSRP%;Z?@tsr]>:-N$R+R9K@/2Q*O55e5SReRA2j]Ki`PJFW`XYtDZ0<3'%r78d9%f@+fIbOu`Z39]7L,12He^NcoDd`spmOEA2gF954db(u.7]_i"7XdAlC5Ydps!I%eX\0i5@!+[iomG=8G0;a\H,Y<P[lbd7A(1bep_s,qp:UUkFbApgj(+5m5\"pTF&n]eH7=3$m`\^@0DajaOgW]K(c3cTOO;:Ik/)r!M<1Ob]ghgW4>mm*1cG?P`:4]-Weg63P'cT&F?.r`%)A/L+><OgT(BGEPM+ikf".*R;Zctu)(MMJ#I20[m!^W&k;W*.(MeHI"t/&SVTb3.apAOkT.!LOOH7rXEKh=JaA!`LI$0O+1Uklnn=#npVa?E<]$IWaLPcS:r[8t&9;.!5boUc#phL80N[&Q"#o_N=`P/7(#=DZYtq.\E=5PJ?[e`pT$#WWZa`,S)/o320Z5@sp85go7cV;2/21>b5'68u8<Stk/K`X*fW3QDSkBdV3'eE9+r.Gk:o0Yn*$%N)KkIhlmo"B#H/&kXqrG=!d@&%DcZIXm%Y2Rb--&F$W>m_g#&d`]5o`"/NKU^66glN=[Pf[nJ1/3u!H!2UKf)+'>HfTjN#(3PTQ?HN<o>I-Yr5H+8L!bW$gB>,eJ9lbCK-mP-CnQ5n?n5.qmSX`BO3+\Ac</f)Jf>KH9nO7QD(n$?$G9pf2SXF$q25+MWcVoSX@Q?gmqia`pdKrDd>g]A)>m%pBkhf]B1$bHaJ^pI4"KG?/hOWld^cNfW^o(FrttYNu.&W/Ucd%ACoiRsB&n^2.dPS\VeccOAn\Lp+T6Vrh3E=&.c5D#GRreCb,^U-m,RFfg%07QH9sBu+p\Af1K>F>*bj?r3AR0TAB*R2AEcNui[BH!.&qYq<5#B+:Ob<.Qmf63SAIFOP1L("]6(:MG[mQ>f$6>/E:((g2r>8q=q]ImUf-n;;C<^PoYh9KjBe])rQ)mobe\69J!i,[!rO(h>j4J4I?W[):^b5^)8B$p[%;AK`%;0<JPpjo3fLY[IA\O;S"DfG5*^$G[2oD>MPTd_%`OJM$nru.a*>smfYsD0Rk2e;HBeBjQ&;je;>bH5X#cmJLVOZm%B[Pn\7F9^EXcu#&s;cR<]3kJ2%N"O_?7>$?ko)o[2VF]<JWK'Ki<Z9lIpoR0Q%uEe%(tY-b8<)ecSaVpA)hqadJXHDT4CNXD[;Y_Z_90f,CEa8!tH/`$dg[OlmK<R^bbI]o:o@&,\$ZJk.P@Yj1L4W29fY8Xdn@i>P3AmPsB'l?dQ$,lad"ftqjWfZ^FS#Kel'/t?]P;.YkBKHoJqbbe$A'h_1h8-jmrbV(IY.B\BmdC"c[Ms,r-BLS[cQ/)momm=,kf$rsaH-3NXu(X2]&5P`2;SK8TBY+&#?gBGmW%%<.pZTi1mTE;Q,^.S]<g_&p<WHIjID+D(EgC7\=<[jk=QVSB''\oJ4__aopb4#A4*-ucuPj;[\9+kKh]HTA%t^M39O7gI;5P-^LrL]]U=2YpF?`F+lC[)E?cZc==t3jkZr6N;nZA`SeE#h.!37&5-<,$@BH7RBEaB^sPo*(=FIt7r-a+a#KYqdl,F`[i"O&I].MG:$D+Mnc4=SqF0r:Lk3[P*MU-H&^#(]fA.Q*@FFJC4QB"+Cgf'b:KCRn^A*QG$YQ23nMui]Hg4mOe@OslU/ht.f_eZs<#UaD-438)V"$#U11KSZKd!o:mI=ANTi3EY.p"f:mq"I7+9)g@",h8;pZ0g(U(nLiCeUfDXfKt-'pA*A%B#S_faK6YhYpe3*hGlG9[N$tVuJ_d@WXLd%nhglO_d?oP(9)T:CD65Sq$u_s>L\K7+T:0c:P@&'o]uKB8Pf2[D%0gaW3%PqS<HirXun[_-pk1[9-_]X?phH"!gi=&Jbk6bbsrg;k1N(+\;#ADW96768&g7oN@\/J[IbcAoUA'6i5Jbefd.pb?tUlpPa6Z^B<$)eT"cs^F\c&i\\3LjnbpEuDcke/2I=?ij/d)[!RS._"Fm04QhbZl:P2ECW_oLm*S&V,XoJ#oM!3>gk0PK[q_#G&1FYHA?BN[PO@>4(:ukOkE;C4fbdL3Ui/>S_]PShE?PZe[.[]?-#H=8V=n^gn)OoK&)-!A7DVX'_7ke"Z]C]i3R1s$QBo#!`n,9/^Zf!#P(utUZg<QQd.7>D$MR`#5QB:hi=Bid)83@"P1=,r]@9=G.`Qet6Ntk\5PbguX0EJ%mR1PY*_"a-SfYW672QF<>A\uq[LkChVBFM)?r#K(H!.88fh3rWIY@4?F$WQ:I.Du&bbo,mEul)C.jWdES;PC?^K%5nrjnc\u4`0`uGMS&.>CGN!sDrLhRYVOR:50?]+FiTdnk)8U[f?@28U+8Yf`Gm8aP2\EGdI.jbA$Qk*#8d:5k'BJ?!3E-j;b/SrKj')%*k;]I&/cRYD%=h\bWt)jg*)3ZX8r%8GJiiDJ^U)a>aEWeS:(i=n#g+VA=aib;d(#c\2_Sm1&@8H$;^&L!&b^Of\o:+2D1e)ppTaD[S&Fn*e3&<k2CCG8ue-LW!aEXDlnTFo_)'fB%_:j&6(VV-N"XT=$M&OncW%/HG7FB20/<qHa_*:'g<,l.>%SEfhr2D<.Am8h%d5V*)%tP9]@t&stLGD&OkS"?WV?5qrZ7<(4qH3,W=R?WdF68TA<K?lY\lnh%98.Brd<PCJ-isc\mb3sY@DuWUEL[4cLefsm$\qp#/B]$+NT1UD'Zqn;7gne#K0>"]X(r__Y1c<#N=^%S_MFT?s[MY%%A*GUHI&hSE3lZ-*sn!I@FZ*:1bL`^jkcg"nhF5V5M[FTFej9YZh$;PFEWlaX<4je`r]U\67BZ-LCFDKqW9Lq`T@[e$<dF!Zku0$ed20_]\W?[)n.k!c@-Eld=![*`&]:0*U8RIg6htZZKNR0&Lq/sDL/qDn)"ZZ:Qr,'PK;E]knPa!o4+Y+Kp;"!2h^*a?=HHE4#Ls1jp>K\+h1FoWgnjsN5=B6dQK5*RDuJKlE^n`S$7L)X%4QM6n="87!/T0p$0PaLX&sB]E@r<!mq<8al4)'0Ggn2'-aIX5>M"0bM&nob^dHAa=p6)rF9<@$=cCWP>\CBoJf-GYQA&jfq%5Rs9du=AdlR?/tgU?`<#kulR+b`31G]cb,gi?o/)Wf*Z5`aF<o!)`YOa8qRbaqEmfRGEO^r5^'/AWMn[Li4!?sE$jf(/Su<J00:J3>jo93=^=JF[3<4CIU6S5<WCh?;eYJ7eqoEfuAKiKf4.9rn<SjSiee)]7i?,,ik*H\YCRXHF<WcMKXY-W8fI`P@qo3AnW;.3;*qm[ZL(pq.J1\X!aIkhOr"'kt'i%ifnMJY['X[LIS:Vl_6Q6-=7'XDV\rFHa@-E.t-@/rVa9PGDr+k^)9&*YWb`hA:ad9g#:'Pu?n4\`Rj01Q`omag\/hH7NZBq_7bfMl`[t08t38ZU>`_7E!N/8_^tB?["T$TE(M'9bX'djpr_r`mG$Q5I`5<;0NP<]3SBU_g@iZrEmH`NdRSNa(jAZQ$R8AuG73Pgq`CchtKe*K5?n8Gu[8a]eQGWlD0q$/P+[Z\H-EL*`]7TWCQlZaHj]rquEq%aFctM/>pXrp@6teHH`]S;B:$9c?P&Cu#<biT?ZDP(8bf894YEU.nlM%I;(f!C-:ik+tsR@>\c+$#28<!/YqWD*PW:i9Foj<gIV$EfL.Z>ZU8"?OAE6g)G*-l@B.C+QL,pA4Y8jsqnq#9rMORRE'X7rI*Wq6ml*l4V,6DTY=C]u;ZfH<72U5dFhgL\q,ZLk]odApA2ja0!jeQZAd5aKm]5,isY=-=R0eA/"2Y`j/hc4YcbKc`ZkDhJHNp[_$O"u83cH^$<Vua$bgU:<sF:ms$8<)[03nd0/N:./fpL,iCp4K@D76?9[S%8_9#;;"/lMU!rb^J*oce!'uJ^C6VfF"%YpNE^#Olm)X#kj0L$-`o'G<3g,O#"q;2R8$!dnH7kr32p@9QlV%$b[Z5bg#MLN\`2qoV$)HV<r/JQdD)0H&#&^*<A)PV$fRV%[$=P#X\/b\i+,?am7Ckk+W5!L_4Jcip%FM@b9!2WU91Zn7p[:LJq>[=hBa"^(`LB0;fHoT-;1uE<J4<:Y@e-_L71DJIG[(^f-cRL[)I&Q`]7q43_V_P<qj)UsHRq-B53Y#V,]Ia-0+o=./L4L>77ujX?_I_lOZ1TEacn&*%A<\0Jn=o2=?<$<5p_nUkd9-LulP8])1hsYRoepoH/S71i$T8"a'>&kkNddV/uZ=D'_lc3ZssogT4'Juk$7o)I8Mj>L0`/G=Oi_P3f]r_?7e_[-IK^C&=rFiFs//S5b9u*8e5PRS8=Xo4A]<TQk-?b<Bn)p/,1dOnQk'A;!N7:m7ZWIJ(Z<R;D1jXHkVBBV.[cRsPFQrXQ[jX%)ei$h`.*pl];9si.R7l>eO7=2`bJMgMu&Dk&GSh&VhEli')BFCb`:kF+M@P=bS[kF&PUG90[7JnZ3utf+adP>$B2.V+JiGEq@t$tQa6&.'d=`:D%.(sGQ0ku7oYOWG@6.0L.S$-hQZMc?l(]1iq@7Fo,8LLW1H)/*Ld;fT%o$ftX"([^Ras1Jm7C<E?3+X.Q^*,tE8&?q\>M8Q0$357Oe8U*JW\SYP=1BoS%YuA%n7dlE.sr=-=WH,uY$$p98i06+ta(uP-$2)ZE(`?<,\`ZLG/0@W:DF$B"YK,<T*I>oHXsshQ-cXVKh:39+*%&=#<+8CB)-SJ;YIV*NY)m$%2g?0f&=rmahLs+NWse[.r?m=<L(&C$pp+GS09N.d[G,CnbMf4TO]LTr/N+YJEHjJGI*7shiNj.J1$Tr3:S<a@P!;I$O+f1,X#"C"1R-kS?JoG[2=[<o]$G:uh2X50cO7M+J>oCsgZMsT\\fPIY4L#fo_t:(<OnSC[.-I5?5:YWOFs%#\ko`D;KbQTPhWIp$<FrRRMPee;eM@1C]GpBOVCjC/Ud]sMi!HY)r=uNUB(%QN4V*5EF/'hK5G5ZP\&H;-/c*I)41?8(Y@@#J=;T>$F;R>5E\[DPb4\/5,R$_D`]3pEtS2_OAfBHsq`(b/k,cHI;)@6k_@On29o@=bYn9GWBp^ZS[Ub*>u]RK(L&NI<(#g]n:^KSK05jipVnbQV3BiPr(MBN>p<8q[+pFh23Yc3^b:GZGV+?)"Ht0=^/"Pq!7)0mreg1>HgoLjYSW'&:/1E%U9$_GeJ)Bmq;R-[KMjoZfGJl5>7sOZ"W!/)%1`[GqjC'>K<ppa;&*q"@TB*Ls3T1BoSJ2m^c4]9A@:,P]>NH;UnPi)JO!f2hBV93f$W:6I5a9aBkgNs^3%Tko%k@&73t+]J4H0Xs6Z<d3H+_boY5#kfgu[HQ]9HI#hPkCEu.(RB8JTQkac34Ei!grLHHbg!:9SA)XmVbCR^/&riNDH26n=<6[L(gVQ"I2euhA(P::ZOo62*)F$#D$&PLoY@B?<lapI>sECC2dBQLLJ`DBglV-Mb&]Q_%:_/ACA*1bg>pa6,>bVVMHA'7N(dZp^+fX)'Kk=S?kI+)+:n?ji:EWkrRPXI@LLgSWfqsL3II09Ii9p;=_Rss*JbTEV!47K@qmqOb'l_PAA_]VQ'+hIX1F15h<:tYbSin]itp#d_o]JSXiK'@X/$=?cGLnor+Ui?[]/_bVUrhG9YOV"I'ZYj-pEPABTARKCe4OUWQ:e]Y1l;6I;qq^dhJk(j[;Gl0^X4Yj9>SEN,1ee-o7,#g15BgpO\GmOIE52\%uji`7EDg!')PU"QCODr<[f(#DW(]uMf2;.Q3/[%_scfAPGK&BV?dEe_XR=B(*Da'V$GJ`)e#LIoX2i&A/j'e[Hnb@3q3GH1-;7Z\9d.9Jb;'HJB)7n=4H?%A?uqVNJMml"mT#_&nkF1=*bt_DeFJWLD=+W=W-:L;S?NDTY_VB$d,bgkki\ARWJL`W)sS$Xpb3YRSX.56\VD(t>k2iA)]VR0bdcN-,.,BVr[H>&GDJXSdGI++\@0@Z/L0ec5Bf3XGsZfu+!1=%f)Z==N.lYINgaOUWIj1DO/pH"40)?=4L[KVZ-B@?e$-5cb,t!5$NcCM)E_$nqIF+DiXc;:leHDjCf:,Mf<T;bnI"qUYf.JiR!hL7mJ4XmnYFVqaVkReN6IO6gXV"95g#9#U`sI3Mup%"!8WL1R+4Sd+<2??XaN;?*s[$p!acGi#td;=Oomc=!6?k`0o3n'EbDs2`.=)iY:5bG:H6\WP%AQ@D<KF:dH_iQN]I$:rNULaF6o@R?NpX`;GEhWm?>jQhDA(k<_SJ)oqn_:1s\p3b5D`&f:J^!Sp_T1P5FM/Nd];(oKtAUl^Hr!>!1#aMkoEM45c@PmCG9RO(Pd7\1/OQMSQDg<rF@j1Sr7Z=_1Wfg[mG_.cD84?P<s/_#^pN$tb%;;>0MY/qqd+2<D3kgcq&F.Z(aI,eN0oDh:_H/ROp.]`;aDIgjf@s7!lc/_U<u!V.<)SA#%6kP21cmS(l@t;VMic/cZ-I*p^RAlsA,DpGCsM8o#"H+VGon/To.S\G+^*JF]Xp@7RHKt&EJn31;.-@%$gPYU\QcBF_HqlFX,^=nm?Lj&H/=eaQ$Yq/4hNa2[8J#DGQVjAn\:[gT%jdZ0`ju\hgI3e"gLm(9NQ^>0&7FG7,^m?PVNBth<P4B>Y0@L)6`g;3*i@A7;4+=`E=PjLWabS[*P/Lk/#7/<!QQEjo3;tT"J7#%r8lU\b1o^KlSB%*Y%JSmFG*1#Fj#hH\*S.8Pd-.>B-'7$q(T5!R2AGlC$K&Co@m.iH!<:uVe0(KiI^t*:,4[h1M)NkC4R/8FqMOb]/]CgR?/MV0of*/a6<;OJjEjY=q1Mk'l/"O9"$OIV;V^LAN:i>"JBLD5\65:EiVm%/9;_=5Hb2g"un*f?P3hLW@(4nbJHL@n[83,A3H1M_fK%l)Mi$D9PK+SIT7Mh^g@ZM%fMaY:Vjm>&6FP2!ppb;kc[*uDD$iI:X0VKe'YG6DsO$RGOGD$*et-iW`^3Q6hj.F`<#:"15[V-`s.P,'CQHEiM,%"1QNHs+rD)s504+4c+j6qIcQTj+GIMS??_:<'Y29Dl[OO7egBhpP"rZIQlVA;^90[$l!Dai)Z$NE$(Jc4LVaHe_u,QFF\SS0SF'D'QYGU>Y:Mr7AF<g=*K[Dq,bHfET>b?Es4,.Z"DGmP.C;CfZTtXIF^kRVmaQeAuQg6&C%"hqNj/OBBOP%('+m\Ct:'bEbW@socpq*kiDV\YtN4dD6YtG"l1*`>\:fG:A2hYoXc\]!K&!C&oV*d<#W!h/*k7e]%h,Y't!/maHAQD)hu)$lH>GdMhKG&0llXp/201]<b*8o1_WJY(]8g5&*0d"!]u7t1K06tcnjLe(N;15kE>E$,nZYB$7\*/o-/hXFf^^#`Rcb7eA#KWaF'mgJ:SmQGYtg]%rh:ka\6O&8K(eu76HP5'aq4+kf=bj@iqoN1i_b\Mkt]>@ZA/Qk!#HC%]4W/96HQK8k4.m["]>(YWe7m-6[,^sB]m%^bX*R?K)K_ZS*:[+Pr)=!82,bZ(u9FdESP8#WP!Y<[OHi2(I(Wi)%L7.HGLV004N!M=*Q/LUIRl_!'fgqKg_^4A3,om?jd(@Zj^L<oW<&'a9>VS=1f28f;g'%4E`Rq;3!dm.h"IYJWVcFGLOhu0@(>h&YGU0mXneIfSrl:KH+Q^OrHhT7S5$Gl30+&(=$6T);j78P"Y@AM>iGT6^eeI.OZ]L(`e71@s/3->[Q'YIA0f+c@J!T.HolB^=`VZ;]%cB$l!h@s4GWcDdBj.hhF_R/Jj<n_2R4O^VA@,,h+_*YVL/$B/Am>MeE/;*Rtj&q%_SP/&6rKqW`)OL&Tg4./3C,/8*fZ%2d`%,V7k`m?0:G8a`5[l[>K#cNY2XK/g,'=ZI#7b_Y\d2I34=ot)Pm_\Uc^95jm(1V]mXYk3,C>Qe":1UKi(@iZTcNiThjiL;F/1g+X;G'D'Fj^GVnE^1YD+HYc)B&4mb0nsq(V_U/)_Tu9+k@F";XIq7BW#N*=<Z!f1Ba=WNl[ICY]7Bhm:9olna'a5m#7L;hG\F\lFGqP/'hXe7qJiO.JIjG@P:ql5:9^E2?I=USS`dUlonY(lhJT//3UG[A^>_f2D=-KGp[EW:Fde#JF66<s6XU*!Zgb\^EN*nM<Z644k6LR5S!1j=ZI\57WZp_A!%_m,2Y1/3/Bc79cT>Ja(UFUO#rc-LFCDEG#%*O$Ed9V^TjtgY=PtTcOn^%u-5EJJOCo$jt<H8$.Al<\`?;<Pc!@1m$HUCN!*a&[i(3(MTqdQ-"qDq!6=>Cd'!N=fZ!n4VYTYVl%3t<kfsomZZGic[XrTp"M5$b&*0rC5KS)_Li?MHEqpi&ElL5LF?G:_?t:\iaF<`VZYaK5Qh\`1-LuQhiL2h?S[aQ$M_9HLJDDqq=r&GR)r)F7An7LMN)1gUa!1Z0hl1h)qPPCK1f82a+n>H2I]YeOBidfG<F@%!W2^3rWQDTIO\TMK':Tr?oh^BTGdLR<H-jl!Pm%dpslKmb'4meh3VH5paS6bSb^ZO$S5+rtJ?/0ou2ZpG)Qd[9Ek+].)EHtX_jtM=c+l?]p&gt,qXXi>uI#$:j%6u*NYr>pE^f`o_Pa&iSF>_\Z&C#=(qbSDkI.Vu^)fg3`>7nG,\+FLDb/%n#bR!CK79[+2QR$,Jt^N7E^E0r/ji_eSN2Kq?9Q!*mlDc\+S(9i*H>X3$c2X2EHW![[;hOL#`mP%K@hpLNc;e##&pe>\<[Aru]]\^<*B,sGZesPQ2dQ7Yf!W870uA+:lQT9(#-_Y+KM$nYpYWgrU33JMmWtMd7\.IWb_l>)ZXj0*7l>n>GU-<V@dpW\rJo1p8n0C2[nZUi&q43ql3B*K3*LeO!S3WFK6R]<C6#)aILq0N.pPM4ca3h(h&?RKYPY5i2>8hM39Toinkrh9@3=Qd,qQO31pt6*WSE(N=C-8*:V-spHQ95k,8969&EOqWU\?\5<G.P%j?90rtIMU_aR?"It:4W4[[99rBsFd5/Z+h86*'V=`3?<Q^1`dcAP7lh+0N>m&q%I-.KhD4=ct=P)b1qNQ/FnO:PrLsuSGWgptd=W=r>XAB-j*A+IB:I:co>^a"FQ7`DJ`2%M44;85ASP&jKZlmI@@7g?c?-no"R9OqT"!a6$p(DbHJ`o@%VNgt&*4$$8Bo7CW$V7ubjFm88B$=LUZ*FT$,<JVQpuRkhQ8/Y9,KJ;mNG@R+&WPpsUBKuLEZWHcHSER,VhtH9\K^5gPRi,:-E@:$TqS#!mTO84D83b9W:7iqkQu\t^*:3<Pu)\?d]MD70b6FdfFs#^P``1h(N*_D:P>W*tGC/G$pl[1:'&ZjX'DEf)!$N:BV5(dfO8_:D#;TFH8[4$QVLd>m;g3M?`oH+$]A3)h;BkF:TdILE0^aKZ%VRgfliYQPj,*)%P*5M*]#lQ3X=O8;^hh-+D_KMgaV@8ADN3[3bX4(bd)2Q/VXrJhjQ+VBl3!SAcfrE[.q3uQp\V>_]dWR4ANR$.AR"p2#VE5./]WP/_X!D2ePRHG%[sc_]eT'/gM'TO_I)!XA6_3g:o_dq]&mi;IqeA8aNi/QE=?W0q\]a08tFe>I]lk:Q*'I]<l575O$-Zmp_/s]R&Mr\3<i??p>J**b2;F8Zsf+1[#\FJ#7K$?u)Z^6gUGS?E(pUQqBCU",]ts0b'"LQ+pR9C>\j^!#PBQ6bV+8?qF6icHAs3kbU3)hT.M7r!_NQYMWAnW^H@?rJ;)1P4pdKbq7_u0_A$Q<"@LZkpV7fIj-0<'3c?97[<aIWe+:YE((=4m[2kts3eZ((3>M0fXP(-@doB;9n4![6-:MD(.-mN``B1)$Y`i.X[YPYIOV[:Y#7j:`:/079An!m6&Kd\F]JKg+V/6?3g?0>JHnV?X>/=qi'tY6k_YS3)Y@,JhHfUec,>5'GiUk-lMNOX_(.u:lMn#Qq]^*QHi.o7'-`-RmKe]&sdMC7`eV#BeR>08PeI[tl"BqW.&on4dG:L;NTFE%98ITMDR5"uYSMeD2B;VD*@Z"r*0,YSIAIG`1DneiZP"16Y"$(\5[U'544t1+_E&ORA=:Ht'FSLPfot^[/>b>b?Gr^V4X$TE:X<ga:R`V@<FHTa*R6>lO'j2oO<ThU`N#b3>R6n?KD)O^O]>hE1PR(BOa;M6KiXl.,fiqo_lP]$oYKhD%LI)#2nAUZiYrDuN4IhNf9+)],9Hb8sF/mY:GLE67>;G+jJ6Glj8eSPY]$f@E1!geZ4P%9=r[1R>lIK,IP;$8o@7uY0GYSKWie!a;.us]MPQg\PKfG!lYhr$6K-f&AFQpTK/^)0ITFFjLFE_'VdfA9q+aXb.!,mf1Q>PfU0PW((He5/>8@QVTcK[*9F2B,sYOd"YAXRt`RO*h3VPH!-VK)n\m9-d<#>39I&./L0eSuT]J"feUXc0.u0-(R9>Ac_4&E=Q$2-OF4',rItc=AB^@>-*NglN*?]>*4f?h^%;c80Gks.:>X7"_2>0GB2-o(:;]DpglSW=Gr.m*.5fufEtSr!<J&Nj;GKBsquTa`Sf5.\5_\?$R0?'usT7P5e#&#=:!3L^phoZm%\1W%K/%c<Xr4m.-^I2\6OW#QlHiJ\S=:ddkB;b>eJjI*3B%bu?':O-o4QN^)t)VB,0(>!5O<Q+K4p5BA6$V@s'k=EIpD6?=]orU3$*.;k9gjjF95o%bZVVKc;u1)'r=R`)Fs`&+*)5&*$IkoXSshm^+<sWTIbiK4C:(>]K?[J-Z;\l\+0RD(!+l-5G/eq9ZniUAYs(s`m/,?KT]-4*4Wj[B!oMqH_;4`lcds7#+pR*<_%^9=Pf[/*hj13BP\p4blYs*_[aAMaHfGn!VS(6c7j>B9_h+[$=MWbBnFlg+TuF6bJmEi2@A)IU/D?[I.(8#B1o;N.lii1sofAr"(L?)j/,u\':<4VEQq)N`qLX960/qWs\OQkIViV*Wt*`>s;#MnqZeCKY1G.QoC<;N@-1c(jAcb4/UobpK)[BY\gRm)r*/0:*R4>S3c8WI_PsZQ->pgOcV07lW&#iZ=9RnCq=Lm(#Rk=^gN27qWcdB-AkbhTi;GT!Fq,W]o;`?#o0eJH2OB"_1,S1?r'tiVcjqo"Q88OB"k-G-F!hh6oDaWBsTnA8MfFZ79CNb;*_P&nJTVs6"6]9*5V>EaULePjRE$p"8Cr=+]GSfT"[Or%86Y+Z>+sT>dgTV_IKkbAV\tFQ2*>`A+.<%cKP4RQlbELF&GZ!P#+@lsmY4%%-:,k]\KDmfkQ%3\"9e,5KTFG^aZlPJd29u(8<KeI'7:fhQJl1"eh[SEg*;#r,kNe>`n'Y=gdgge=eD3_lhPeLf<V9:U8B+:(clFI,^C-fC.@")s[kGV/&'+).61hPG6rr#*,=]13i=*Y<j)*?."5Ys,VoZ=k3[\H(bCG6A1<6hSmIcYSqC+gju?ieK+.r*\-P]eJfO'9,.-nFGfGmXV.ZlcR)SLgPkP1CrU=M>.NACe&bES\W6F*7V<9CX:6jYGq]n[ebd-/>WPdbpirAl@R7u72kdD?I1(*HJm"5[4IQ0#b0jE&*,:N;ZLH+FfYMq=I4K;&:-b%#,;S7LTVj5CL2K6>rI29809C.\WMoG&"`P5_6E[-'.@8t@fmOq:sT<cJt:Yq=fTNmsq,mc<]+)Oe;Q-'TJ]i<-&t]*9Z.T,#1E[C/:/`;i0^h^'DB"p9dAXZ:'Gmd>?s32WdW?1MH7G4Gp_Jo0K)?l(61PS1G%=L=18-th+b0bSM4l5&V.c;SpW4h;h(Nj#Er5OoHXdD[R4@;LC(Xc<\sqO4Wfj/*"@MQR+_*\24jfK]2\L^lnBBb]K_K=9pV/o2Og:?\*EM-jj;D6s9%]\G#=57?ZDIY1eB&/QgjnM".iO11h<d.AZIb/;csEV#q#jp$f:%jOgPo\Fm6em!o\L^M!5lBk@i)?.^S[(.cA@5kYX=T-IT-o[+Id<-eDc(oR9_tlV8dQ+99C::F-J$HPR3=3c73$Gq0=p*`;bKE7J@rKcAS4SJ0n(XFJYjchU($!Dej]5i`Aceg!+uD/uoT+Z^c6Ne;qDLdE\<JHi>s.jl6f]CqDT=-*i:oV"$dcp9<1JF$l*=4n1Z]s?3'KmBgKk&6c8=1Br$S]s1m2T$,aaePm)RKi-THL'7p\+m2Ou"&%U5*ds-*'))(\O_uYaCX@6]2VmO%(-:Mhc"45mg")hcD?nt%`dXlKl+`rZPt#qM\CZ%:C-*+-0HrtI,3Y.g&`;XPY!WuciQqjcjC76)p=^a;-7e*;++8]kY1>&26n_Tsd#R4m(G-AE2+."7\5Q1A*JfSaM7)E3NgFggCC<NI)__YiGM,L>G;i8Z?bmlonC\8#B*-D!&sZ@3af/C7e85U<=Uk;==icK8BA7Q4+e>*f7i`Q[ffZB],i-<-G&kXJr=K0a\")rC?"J8&#f<KV6.e$_0GWI%.2(u234ZS`P1?;[i7OgD*]P3/lVb-+rtc95BTR2#$:t8e2]fiJV67+DCckVi[YA*&AM)LVjn3#*QmWGV##SHJaiepmRDWjJNT"WX&XK"N8n,>oNFsKHuM$2V_!AqB+ECG64.W_I8;SskEpCr<a`S?7eatt[D"V0n7+]\2is4F$7'`%!r(C-O5s$pDR!a%;]rk!jLj6%DhOf-`SDQp>7:@3I"'7kS]TDcsM+c;[#L;W4GTKt)LYH(N-85B+a?(q2SU$$(12Y"#J?5EZ@q'8ZY9g7SNJ$d4^GPm&@J=Ba8hI2"!<C(Qj*Id5I2gJO%h'PPF%uo#nugUN?feoo&O>9e8O]VgO62%k:aJ_J3"^3SG4EpgAbh<,(,K?8e*4S"!Ce0/!W:%R[Y6SR.>s\4]!Z,R_TcMW!GC0?#&*nKq84Ze"nrnu5$V_I-BAd8+clqg_J5gC^&\/,X7T`i3[+)7R)uX(C%(:+$s18.ZY7G5RG3J$0%u#6l)('fjf>4eQPb,MGM#fhiamecu\@jGsjiKF>AfbFN7be0b\nMkm#Z?7T0)5h7J9t[ko^:q4!qYiI"B8(rJ2Vg@TZTmPpf+Q8H!^3C1lp0XH"'A_ZTr)u>[seRaEmN[n/M@r=LGP!066=Pj5Xs4@O-Le\dtB5?@!'9P9N^O]VrNNiboOZtnB2Uc*PCAIX14IHS!O*t$aR2](#SbS-OcXa9K+eLBK1mS.o(Y1L7T34"079DG;,+;ij%5&o@m4]>d2p`h`R)see-2m;E'9b_CObIe.0"'cEeLJ>(lY;30Iqf?E\+B5D#oXTX0UELrd/SL@'/+[`7&s]`bNUsb?M2b-n8o@VrKO?f<#1624P5NM7<P66^5H-!r;Ht7KbX&g*H#A<kM<b<Cauj&%LC/5O/]gSbUUhgkiE.hh>pu'e8j1F*j9]c83W-9i1cAe-^o:GZ/;"B9ZL<?TV1g:e;-T<C.AhRb0'8jItXp^R.47,k3!mTiPj9p=Q%)6?)*n7_VXGb/"h<db^;S7kE(QJE7=%q_<*[i9KVHC@$N*g`!K`TIZ;SE3lFa18'4YbYVMYZ9M,Ng-I[\eVe*"LY%mY#k@ZU#Y1]sY]f,(e;HV*6m5h6<!BgDhEU%=)FVtX_bn0+b.GUf\0#KH[%i?6:\:cN4W+p1X3>9!+RZk5?G57%Qi/<I?ZnIQ>;V6JKAQ4,['t@nG`;?ijurBg?iIQ-0@I4@>KL0f$95n\*!Pi<a?kfB'Fd6tP5fZGga`/^bjNA/:*RYYEKFisAM!FmHu6l"K][X"D.o3_c5I^[jOS?(5mimlao?3.\Qq!_aQ"b;:u?fA-B*?D/K7-\ECGDL0#b/4tc]\"/uXNa16NB8=>6/NV?a+RT@h,H^b/o:Z$MR[bF9^V@i'K_T=^3gCZa2O=!1+SWS1#m.@n.-/"*Q`!F/gS:9IbA$%cMb%$D&=4g!QF,4uHe71ZjiS!Z`f#\gQAhS003Ud1nnR]#An4[r*RF`J=D0h5`P\BMlcdF?8gnA"-pl\G#eJ"Ujj!A@sWg5#7OQqgm2QEH5q*Vt::(F/<B1MRS!`>Y1*j(T\6N7]L3`oHR8tOp;iC;a`rms*0,*bS3H3NF=<NuL$qoM41hj7OI%\h*h=2iPO/8ef&mX2kMD,lC>"8S6R3MXXFF%E9gOWN<%0ZbU0ne2"hPdjgtdo-<gA+Le;(VLh8n<.XXKognH>SNlK:&Gj9irNIbe5XaSV0T^m_P4Yo8<2.ZjrG*Z=VDe?8(4%PQV^kXS>?E*hf=H>].@=\9&])kjCno*mUE/r7^K^X%%2m?b-M9F,@K__GC\B2Jsf<LF<#3Eq^P$/74`SaMGV732b.%ns_qUQP'#Sip\/[2PZQU[VS)n9CM+130UlZM^<(cHMP.1+0G/1.2W3o3<h;g`3G$`l_s[[2c2VnXWT&i0-6eG\!UJ6'E\bY@q%TP<qb>L$;T#:YHuQG-;:%muZ)I@_tYd30`GV^8=4a31/N9IV'U-kU&2Sg]!/QHF]4L6,>KJH1m[a+3eqTkWr.f6XUJce/smGMSa+DZ9\qGu[IaugI./mFm(gG&'Je!PjAEdme?ZQNgP=GbP$mg5n3)5#-Ta14CiI8o'8)$:iOH-f*+bI>hV?+%c`/jlaq.i"*mMLaB$-)A)"ep<_=Dr+n8\n35ihg&5_CH[+HG'@UPM"]bhe-;3fa6-@m2S"l^`^TFSbqQ]e&L7@1-q1nd/fQbHb7(Jr77AdI;0a^.Fl$qk"SUFQKYkG;c"aO6Ml_Su3c18h&uaao9)KZ\^Lu^b7QXbi(Q;U+Zksri;ETe-KZN!0ZO*%c[:')@]rf#u5^pY:/Q>PkshRr)*jn0El;P:Kcb(et7GhVrWhX8n9d"M:XSCqK78`mk'N`c&q5!nk%iU$@i::/Ro3F3#0-B\5VHD34^^[5OKTRete?#M#m5N5\ns&BZl"u*0N-9=kJ%X9>cB'IEZfL>TtlLEOJS+JiP-O)Re59oI63VN$JAep@?45)7*(34,2H5_#+>'sf5a[L%%lfh@Is*NQdK=7)X`u9"oD6=q*J7?W7Rn[=5p<K*s?(Qjp+XiMBjiu.';WbYNV&N[$uZb=72]pEP.T&D\:%pX+'icq;2O1MBmWC$:\)o*6QoH7^*ZC,ofYF5%Y'jg8V.*9^LCgoZCJY-%90](1.?:F4[s+IJceaHG'=h"g#>"Ro.:_'NF[QF+)S3K-:Ro5l1tOr$jYDjK5G.k^-`$f"nhP/RJHNU'a\QYl>bIA\?]l6$\MRDNq3`-#/\Q6)Da2Z5LRgO3_quP]^P0>TY,H3bAUsD]LI\A^4Wm2!m%%rKNN]s;n.Sk`\t9]dW_R4e7U)Eb)@]sGEp9B.2MM;p;N>E*gDNK6_#"(;aer06l$qe8O6dY-)IE'jjpfPBB`Jn"<4+q?LkaJFH2)ctXRG<OsI7DP9tZt-asC1lXi0OO8_JY(S%&BbB$YG78s>EOVJ>uE?>fKClZeU<d]LcP"F0\WCub$K977;(=GW6.jeeh3(,!oC2A\u?oUD$u20V`?k:f35%OCFhHV9?XKo]e_$GG%5-J/;K`7#a>!kVK=M1HX`YqW+FHJR[rak^k<Oa:"<dVEgGPqN\&seA]7A.3KVhu[g+*LNqn`l7PlR`DBpsEj,_s(=2H^Z_umH!RYspYp^pB]i(Vp2&r]q09.Um78O]=eVf6b-q&0O%Yk0V8f,&Jn>O8SmPLgS//gqJDTr,XK(inp%4ZTura\.#O=XQ9V!tA`7FlBVHXHr^2--0ARbR]PDOqr[KGUPdI]u`j%]s9]gVP-a!WH-XeT:,JKT@g?U1#%ZY%d5HG];C;.d"V'Q<G1230;L-YPNA)'WUt`U#R.\&Rq#E!!H7snIuGsCF("H)h?#>uN-cl[/lmlL8VN#85kYQW>]o2JWl?oSjC3sT-?Ah3NBo^c&mbZm)VYqq;oR#m0X?=/W2[V>oC*f1Bqi,pFiEN:7"GZIRc7d<3IEGD/<HTrbXUG`S]aqtB;;AqpZ2EJep^"Yd!'%M0P:3a]`&hAcdR5GpPnNskP:q2"04\c;=RF7)WH2MA#I"7D&N7..h3*T]2j*"HALAJB*-^/0[=j;_[.u@3"6CMc?6>';uW79g!f0(QIM<UtWFC`:@ugngVsF??&m+9YG_e8\Z.a7;)@pDfgFY$iS@jU)'!Q_a3,?gY`1eS6ko7Jd's8bmG.]m23h6pY7T;k]^WGEtUl$rfGa<Uu$T^PhRgk@e3%-5K^J`,@J7>j6FAs;&+&LGdUnZBmD4apmF(-70(#DTB*^i*T,0\#;m=TmoJ*(7_j,qLP,Z'6\fg;XDtJC\XX/"!PlPsN7dBTJ+'`b>Y*'#Ziu0'MK26/LH>*Td-qEQ(j6Pl_pDW<,"&gq"-00jH:o0,!\rH%!rL:SZKE\0Q4taV5\sL`^m`^K\Y`ArkRCNjOG&=dR^R_5aYng'<[6FHD)B[poH3q+>c;mbmi7_In?4kD=MloI]22DN0gN=cm;4qi1`BnB>s(s'\$2,F/$_TJe'37"nsPi'kU1(g,sU^F9aZGo\=%FXT@]UcUfJkEE73/(\\X:e:8b2p+YuXdAc@/kd\;G^((tqN+)<@uGXq%p*,0Zj*.@''+Encf_X_CE,pgVK5Pi=Yp5<-O6gmQ*4FR>O"IGLa`R.N<]=R+qnTgTd'WN,D@jJSp*]#^rX+MrlSTT55&J(FWM?IXjA)LnI01_b@32O;l"Rc9O]WMDb'Ei)7E1m^2HXt7B6dp"rG@,sYksTg[_Ch6#9<rq&uEZIr5[QS)e5t,WTRTG&flPSC^NX?l2RPXED[?C4^&Eg-K4YhWG6A83uN2HGXZpjC3":FfA?.g?]OL_>^>-W&l=3q>%do5pL_fUGY6?,-pk7[]6WI)\:>4Ic!jcJ#VtZ,:`%5WQlIO3[p$Trpl>=4@2F4;Ble;r!]#Qf*nVB&&ok=Jr.5'aF+g3HE?WgXe-nq33G2X'N-/39c"aq>JuLi';T^0(E-T=@(^(EGhr/J6mAnU#!QeTCpACPk'Bm2NWUO46[kJ!OR6DCd&Bu7bd`BTK,2Ip'YlUp>Z9.r\NVIGLd<H9Hh_s;6SH_SPWE&N[PhJ&7.iJIo,Q;-V758Yj!gu#.9)b%">gn[a]N/`0l1nBI#QUC1Ii9+nhgbT`e\jZ&hj>:fK_6;W2/<,Un&n5nRYZ7-(;aDk"2DR75>D8amlF:enU\,N`iE*`PlC!-12^seg"e'W;jl\'rQ-aY>ppNl8IA\Ul&L[4GE"UNJUnf%^JAKsu=GGS9(#F[.chCeXB\fcIt-4O6ZbFchjZ]o?8!F?,5)"5fZIV_IGlk,_7/)!rMkq]F*/r*Z^1FaiO>dW5*k69\"0J^X<)GUk3;<?/N]88/(lQrp*i23f[PYjLW3[!7b9Yar[-$8:!ZVMCg$gE2ap.3Y`%d0Q5V2S\pWRW\pDVZn283YAH)(!G=uF9&qa82o<Pb!(SAkl8)s$pDaW[?bfr8tQCV.3^Il9B3)Y_E$7`QQReeHeQSfb(P_9ILuQ4PF2-T@*Ri,,gQ.sA63ot.5@aN%<*"=@ps'3AInhhF!:rr1TJO0."ha5Q7($L=UgDG7*Xmn00ba6ajA'>YAPI<87[X]BhK&iVpLf#l/k+hQAiQL?k)KRjEE[]4h"<94OTgp/O;3-lZh6lC@!Rdfh;nB_PRnS`O]1AGoC5Wq0nhinFnG!$_*.>.VJ=kN]qoFalEHl7G+Q8-t4jMq*0p\N^e+I7#jGUXl1#a%+]krY;pF\2?]]#[YM>V>KB=8!0m4B9q8k>pnuX64]r@:gR,YG+Z.WT]1m?HX5^XALRYhP"LG]TVs0qA2fNMDIPjD+?<XOk/t6g90IW/@gJaf6m3.IN_e?2E!NLVhNkRZ53Jdd(*TKq[(s\BO'W9"X9]Hd6/neN0R9!4k?SLpJf]?_7Sfp8,.Yd;>\IKUB-Yi2D?)5ra3U.d?;]nacStsL>;"=3Ce4hCn1$K&j&G(p74=]M/,QIo,&/oPl<`fk&cQl'_0cT\B)Tr5qg2Q)rTVBq'&_)jsiWfLe!hEB@tY"-GE>4#(.>!4Kba@d,G+sFEiGk_VPNANqfHm0-leSlt;PdGXN['T,J>-f^]7O0*c%k7X,8at^SdY6cd(^Z,@J0'_1E2V(4UP.n#Z07ecRplK,OTT.OHKAs$3)1A&KhR1jP!FH7G%1$>lEIRYPMetnbiBJ)ReH45AlI*"t\@t='ckdZu8UDac[s,$&C)cNMN?,Ta#0pNpr:gZ3/1"#5MKEh*/O>E7kt\U#+2,1?I",B?r\dHX7SmpeE*d=s6As!rN-.TO>V+_S-DNjI^M1dq@2Zs8NZaQua3G]BsbK?X:Odr+irc`Zc^15emQbHk;.Ib">K9VT@?"YeYB`#<OKgf/mkk;s,0>b=_U-89lQ1E!8]8gMX$j@nS=rWl0_#gpM0u=bu"e)A8".rgkrl+6nfq4e5,A*-DG'Aa'^4nM6\\0#_u8NBOK)e-OOZ<L(pLn:%SK%sF@CrQ*u'8CK,,DL/J=UG*m)Q)=C$qH(j_+7D54"?<C$_L**r[Qf8uo;H)[0ULuChdjp^7W7t"#Z`kW]D:hg(6[[]f0uWbY2Wp2`!TKBd>Snr.RI\o38^Cl"2srV4R/"PsK+uR#MkTugCD;R=&rTXgRP[Lg5+&\iW.C<_lH'r\m2B]ZGhI"$c?*sFt.X>`m*ibgGAEfD=XuQID(U!H#Kf3!AFg!u(7jQN_q'WoG>LO*6;J<lLc=&hei]&&I^T)5pI-1.4V@UCN-D`(Ohaj[hbH!:*RWgG!0KmNX=1TNP+1,ArH4OV/B$sV7+7So7M!St;bH_(.YA15BRgc8)KjfY]%DJcMiYQR"&F^+9[@WheZsM#ZH1@GE(cVTs!/6`&XV@7H@t$"p&n*Fq1Pf[ZX]@a45s.^rm-97n-bqKZSE+<LGU'd8u+b2UF#I0hc8WDQf83dq?s%BN3[%sB=Ls'-+fhW2&V+ViE2$ET52&%a[qoohK-LXB'+cuA.pIXK!=(SU,-47FG$$U_MURc7YiQd(?qV#+bOfkDd'8snd<!g%0rj@k31o8rsW1>IZ<5%?Q;@gQ5;hOLg@=[A=P'Sk5]RSpsSe=19/EZI%MZ72D4p,W!=SW^g@(DmM&-Pi]9"N@irg\s<NJt:iRdFE;K!&bB!#dAAH/RGi#Yj"@i'BaEA8s$r=VCdm3eQ&:VV<$=$@oN?)-e<s6q-n<3+M&1tV&BLdRVHD7bWG=_Tj`r"o$\-$pIQ\j)p^EG=GfV.!o`EZ*!LYB'"!>@N0W\E5W<gjMc4S\tK[KZ:-S_O-B"V=5MEDW1R\Q%\^V`ilqYSCp5u@hP3]`B*-Um^R1!7pp*;:G/DS:$Jq@%=12`aQkVV1A`KI8l&P^9E89lrIWU=FJk+&lX)541%t;;+^iddhRBL=8pLlO">^ZIn_ZdR:"f$&"P!26]Xf)f]d!mB>7@M=VBZ/M<-%2.@J*KUh+EbiL/T`!M9;'3;/I"di%i5MpE9"Prhign(0#R7u4P/hb%o6^FMg#R([^b6A^`K%VtY'k9`kK>CSu0_lRPKuMj&c4lhK#'?&9BeHGu*>S#LUX=TD0kmdf]bPTj&Fo3nH8gW3XI5r>]HY@B!+LYU::Oc/!kl+r)?r3a6XO&PH`IP?hd*@oXkmX;**=u:Y\=>W2]SOIm1X71>ob5l0e.j%;0X)9]1RV&?(j1+1$]V1dK`ILg0>[T&g7bl_\ZH6?b'T)sndt3C)4sTH?("g?=+;>b"*f)g.gG7&S\Bq^3)55iKdSL'p`tr^OrkK!-.KL]"=bI.i``A87aSo+;Ma79^Wcu6$(%)XQG:i;>gKE4Q7\D]]]j8r-R;;tle+Y'foHQ#:hkL4d0b:YRQ%MPt/7gCjMfM>')pl./F>r@&m<YnBK17j+7bMTdi"R<bQ;KV5I^Dr^Aj*[T]iHhhQl^5o[@VHE:!S=On&W@DrKAu\R\(5M@GFhXa)K])7P)@\Q8L1D1>f,'f@%(hDM"$,_6<EDeY-8dg%RJ5k&&o=>h>,;'&ODPs*8#hCh:M@=sSa[l#%6FWls&dH1#]PgYOcu.>8npdA\,OL(%+3_hiWhuCIUr\-8K>W/8A]H:]M(.;MABV&OXmPj^/o8-QU2/p>Nh]BKFoM]oMBZ*E`.fTJn@RcN3k\GpkY54Ckq_#T4`]&Z4&f,!\ZDls<@L\R_?a#WEr)NDfVH?4\dlEBMZp'A_B4!Q*mM#d3e5gb]B[k*GYk`0.1m`s`ndFs7'laDc]FGkY:NLuGA$q4#s8i;hbu@e5hpsE4S[TeX=$S9)cDum'_".5i5>ig_L&_WY;^pc,G>&:-8!5(B-EZi+YLcA_cu!M?Zo^?:Y<\9[5?pt_%G(]/#0S)F)kPCm)1Jr7]iPqj8clWdW1i>']1)jtqp(r;PQY*$-T!QgpXisqU.#k8A#Y(F;pV9)=XlN]+Q`k23;d4c0[p=Nh+]5W<2lV*1;haiSb]@N#QqBP5js(ENh?d`ZWB)<Be^3JK.4u<AKUpK6<jfFsn(8!1nD*&YCJ_Q><mcY/0788cFE5Ve]^;IFh>#k,]kIe:s\@0dK/$QH[9)Z`Z<;N#>0"T*7:DmI?>I:5]".bkTS-J1C&&h[5HfrfNV*PZ@WT87@!gkkE"!c<V=Xpk0Rmp@3`56kL.:_7k)]EJ4WSD4#;nR1u3'6(BXGjS!rADW>f8oXdQ`>>Gn@F<0]>F[u*UG]:Ln^oDa7^8sgYj1=@/T`Oa;5Ae;Dh<g3Q*M/6+KrNVGN-=!*<]('^)01e0N@!49.@#BsBP7BYW@@SG^67/1@rL6k[7s7Fl0"UI?cP0"cdq1&gX'Isr2.fB8[TkT$`D9i5K%"r_8\=G&sDFkg.Bl:1AEmGASSpq[g3].\sEkpeKldmo2Y&mh/TG5pD>]9UB@Y2I"G?IYNA.K68BXr*.[K?QTpn)&]d@mg`AGBe6G[`n/1C.KCD3]c,4/L\i"0Uj\bCeT\qqG!9J]oo@_OuLLbS[`b(hbEr>N=AS:S)f+nKm4r)I%QZ2EI84L0:Ms5P-WW#@!A3V1l)&f2#+X]Wthm%[bKmj3k90glg0<-7eU]B0Z=g`fJDoY&U/-G[K$).f!NCIK`Nk5C@BB00H0j"H&Ak>qO(t(0GUB$]O*Wb"(s*a72i<$fhPqOuO1a'&TAr+H3VB_*Mh@Y=GOiY55T[jOq>!]&=<DX0f\%D9)$NeZ#6A+PR.mp"J@iKZf\k&dfWNckd8P\^0;TS%]8Vdno)@a)?Pq`ac);>I(7QDnB\8T<@G2nYCm9'!INUN<1N/iDCN[b5g,nSFAZ]-8-\FQ23>(i-#AaIdR]ZhOj:QT8.;G%9k1Y7qd[DGhfL`&4=\2ZK+E=Os#L.ffF&r]&X1Xbl*fs5&C#^Isg<*cB>@%ZrCliFoFmHeUs=t%>b#N.s%[T;N_k0F*%AEKr;fMlar2<5e9O`Jaou[hmAhXM-;*/,5N1)D3W!WW[mf$\$M9a7i:5Z,"\.oCjIgo7o/^A!f'tN\ECnejU'Yp0uUcsmktJZcKA?DC'$3:M3$JG[R[=,$d*G=CR<P(^&gI3OU'VWP=n,ts-H0ULA<P<0X\VD(0cWu/BU4uW'$_</DH"Nk>=..PN.o0C]rD2">,o7\@GAUYa>2c&i^(i1g(>>G9gq@9!t+as_R&6SlY#+_k[JkYtA.MId`<Lr^j"b,#E"=FM:X@XKgGFPPT&=meEFFnT@CeP+m9j/_VkKVg%">5?J+d$[\MV!@?j6f#u!j;5<61G4g,]QXV6mF]C3,#NGC[qe!uC,$h@<P<L/CP$Yne;p+Qhp[F%JZ/F\"2!ThI'=P[,FP4T*Bl7J4F3!Uk?ik,t&QSp&na(TP24W*?))%3$38fD'894G6j.o+5->H6P%LqpI^>g'<*N6j+EHq/&LfdaVd]gO`;G;,6'%R@)E_ONhljtIDr5QK]@<on+[4UoJRm@@;#Q9Lcuc4p@BC!UnK*US/`X!O2D-Q.;&tX=/fD\!,*VPFjXi!<j0]TrX04E;)nGT>[GknX1n<!;c]@l&inYJ.Q)R24iNHM3f+n&)G5WJb2XErBA:R.ADVU&)4_lV?nJqW[cD'8<C0_N]O*Zs72u*iRsnJ:C"97)#Gc,rPib7<@DH#C%%k[X&feer3@<n<T4apa*ip6%n\Q3_@)OS3dCkYLe9pDm;Sp;&1Z=!i=,JZuR7'!Q"mH"XE"[&)0Uf3I+nZ59%%*'ZX@j9gJq7-sL!=*]#<&p3*iD@,,n*iRt1OGZ,*Ta?nE9UTh;sMfg1NE&+OjHP6>JOeOlLAHFVjV^]jirNdX3=9IQ!r-R>A56-([amZfR%obZD[)Aarsi?tTNq#+0[E>nVfmMiKaA.KK@KJg5`40QaslRZO!LgsVNbBH5.I/HSHepR@cGYf<].U@9.2V@CG=6s=o!4Js5nmnR/1aJZmqKd\?[\Ypc@f6q%?QbWC?1Fb*@>rqcT\N`3lU,g256qK<A^G/G1/[/Q*I0bk(Pu[?_=0%5F[!N9T@/9u>&IY.\`MuS@U'iAu+a5:.Y"s`<*+0/a>,B@o4\4,@#G*@EBiQ@ZTgHPK?(Sf<W#iONjP3iU-X2s4T8_6Wfpc84.$>$=/jE8.YaQ5NCK1=JM@@l"9OEH;^b2b]CP%#o'?*.j(2A_j)IlWY.Ij1Ra07puCe,)A@D7!aBYQNAg3/OFW#f+T5%g+(u`8Zl]WQDDkim8QYIo34/bB'OboG`#4/(3Bs5YE+RuiY6IH9Q`V?0A>S5>YsKO@h>;jeq_CkXdd'Q%2,#s<aUdqYMGl,dp:><X*m=o:G@eG8EGmc.[2ZN"bMW88n3o`ZnC6YXrAZEl5bNKfHeDomj5E'YFLDm!cD4IZT',JjYClrPjYAfR0t2c3ik9l&G<?q.#Z%tV*-QZ3dThC5gMr?H?Pe2'e8Nc4Q5qFjff!".&CnR,'B1R#5r5MN@0o@1(E!D.F^S\s75P(9PYgC_&^P#k/RA6e/n^:%?.Z^P7%#bo8pUf*m:0$LLuYY=2@G6C?AIG4"(Ncp["HJ!<`l5<p7\dFnR(S58QS]2e">!i[uijpnMil@!jYR#d_PpRg1;S%Dr$biC/]Eh>g_rJ;m#:k#.PqZ4,<T[TGASp>AQ@VloPV>tOQ.`(fRGD12"6("u-Out]Sk?jH&i]rdD&Xf",&i/qeY!#aR&ro]tjZT+mj`8Ub^qE-JV)8=Xa$m\Ub)IrDR.*O)'eFSb:/l&TC8an/@_)="5cu_^1"'f)77Z:8/>B`3R]_F%d+-t@UhjS-/<Mi!TF0gl,VY>s*?_)qk`#anU2L4TCk=?U_h"%/)QBe8h7-%;tf7lSJ5qesRO:ren/oLQ63P.10Z=*-O438/Eg52h`QNDWMg1?N,;NW6hT88Y`5:c\m,d"S!:JXEh7ZZe:6O@OrFp5`%C0uM<*.;eGLPKo%S/@8a/^lA-L1CV+<46h$Fg]d73F?>$n)#)VrW0UQP!'\&\FJqS<YV]lq1rMhD:JlRqPu,>mgSdTFaH/+,DjH=&DO-H@2LSeu,(]p#A^p[[kTVIBq9\@2o/H)R?kE#!a>EO6d'FD`o,5O9RhuDX2>TO(C63A<U80a4#(VpLK]Qf9UdeRsa7HKA,P-VJ9OO0q,OY's'uLplJ/"&r((V3B>MclA=u"enKO`B&:ST_)?Vf+Sd8"h(p$g:&d$Hj,HdFrK8K3)16qBY[K&Uq0\m-9S6JHYcgeo:NN51L"EdY;KVb<oV:j:a)%68_ml]5m)Mk'W')Ao!/rn'PZY<AK#`N_E92T[95MHr,[1-HhC3+8-Xe_&<b*^/*W9sI\))]iKf^;Q[N!`Fq0KJe*I84&N<BJ"Qe]OifKJG;dAQ%B!]Rm;6VTGf6oea7'HbU]OoSJqf=rB(,Nc\HRn>EF,&dEc3PT7[2R2Lh2kcedpa&:/c+D;['a,bBA:6QOqKGcYZ&iC1,4n>4I>eD`ug<I3g7b$(CM7u,(J]2.d+Pg@*Fb[?a$p9)F"-7Y@LuJiVi."HsVkmUT9E\Zu9/7Vg5^fMr[mjRM23U,Z0*rWUg1ok[k]SO<ee6`YV(].agu="Ae/Zjc'KGB@_ID,M*<W:n,bW.fCjVFVSRj-7k+EP(Hd,4?7DjHtCIRs9=J48tpl#pRADOYn2e6F8'9JZ(B9(/=V$_(Us.'UiT?!S!E-ME6@a?l?OclZ9D[sbtPRNJj2fnqZ(8&<sN?OV<@SId_q:gIBub<q>Xth)NT2hL`c'OrDOqf<YpS/Cd%SB_tlJ.GKE-TVtKO5JFOR_A`S'J83O@8Tr/jo$ig)o7C`g[^Y'V+gA4%lf.__`$K4sp];J$P.3dpK(r!Mu`UNmlG@8O>olEu&GOW*u=tMtlNs+T)&]DFOoACBhGs&n@V!o33u3=P3jah]-@N%YC,cDZD>C]n@!Z5sT34GuLXkmb%<6IR:T,#54/]FLUl1BGJ-bB5Ya7EqO+T#EN$%3HFX`mqWsBl5s5=>Zu7bS8dg6VH4kJm$o+[F0D4Qk%g<N)L8ZSqC2?-BAA-+$QZuche%]57V.:Nh)/#nq\lZ"d^(;)I_"oU]8Hr5^S$NL=!gFE;fl9:()see?'1?e7k$N1]j,uC#rI84FJMr#EhhQCr8!R.Q3[@]+=XIcc0,agX8u-IF$aI4$9&F5-'!K*i7-gAr#R'H$ueMpA:PB5k^B_A1Bo$I=BT#G]/I7k$:5!oPJBhZ^baGkbOgjeS%cIhi3?f^OcK-C.^*>(5$LKV.m'PcFA21Kp:.ZQ@T>WO:V&KK5!23n+`WJ40G.`g1P\UI94%/o/.U_['u/8A:B++-i3p,j:;#6p@O3V>\#jUuldd_h,c>KTpkrhD]m5>7r(,)`Z`t7_Ypg4!8sht5@[F$Y6#Lftd5pTkQjc!fPFENO9%MRe4bcX8[=[00`U`bOoGl^WBUHD8&4dcP1:ZaQa#3J-7&):j=RN8E!*sbO0Gl@TpkK5[k%Dka/S3tUBWFCm4eXU+E1!gP>QU.Ko#&^PEOju"Wq]mNL$8[Fd1ZUeoa-D:]_[1MO:na!SgJ8U)KJ\"!<D:c,_s2pmk6C0p+!VRQJ:=!/QN%c\?#8IK/28;ei<oWm>.E'<*`0AHEn%*\#GOPQlpN,+TaG]G&V5f(ok:Jo2PG4d4lHoSuT3P+q[`0lUDo%<N[!%((*S!S1;p/lhKX-L9V63@QJ4N7Wg_V2GjX4T3Vdf5<@+bYr?"FKLpBQ]U?#K\&oLJhfXDqPuR\f<'[ZgYSWtOkEINECe`]IlLkh%Y^73=biEhJ\l3@UJqWquuB;JBcFpk:`,)fO%eu<CYZ+@F%"nlLmRCk5DA%14XtDl)fGI;'a8j2c_ab'lb/.cC&oqJg=]k48(/M3qEc3<^ju[/o#*/d\nCM0do\oen?q3pY3Uuo:<hMQDPPB<u1/TjiP%.>.+e!,O]VqI$MBS3sRfV4>;^mWkggZA\#nZsX4T^F@ld^kQ3!#21m>Y\fAbbafEeC$f9[qn5?.S8g;=;W37ZSYT^4bOLLPYKM;&X*P,uAG&IOjlQSqLsJPQBOCaErEP(>DF>G1&/2p>/u`j'j)g#ms8P!6pQ'baT1t!ep%?3.%4aJU=kkm=11"QD)2=7tkr#\XuC]B[&;V/5Hi>O3%TJ2AU5c?rJRR/om-T`T\$q[XnK3XaH_d@n_*8,'.)9l/Afr[Qks.0M?B&&58n"n@;$?&fia41,2-H^*sXZ=,_$1p"Du]@#4D9#Kdh6A'j)-E=f2^4#%>>PZqn^!nYSPQW9J8$P\sn]6NOD+L:f6[Q!FM]'eH?Y&(op2=KNIiJA).&E/[d'(VK8R5\"?M'BBg*;@gRV_T#;gUk2iM@g,Q+5jZc=YASj\]gr+Z)E0b*BCOaAOi>]m0!NuXUO%be)Gdq$B-$n9nF5W4V$t+P-YX/X/Dd<LbnOacbQHK+-9cQD9n]Jib7_7hW:7\G%fMD7'L>#-\nRT:S'ls=R(A^+jsCZ<Q!"tNY?&@<cesq=ejt.8/=Dn>MID>DD4L,SM;Hm%dIf_luuJ6Nk8KEV`Z"+HJ1.8[R&d;5C"*gB$?EUc`9MM!8N/cFS)GBA3r*/390tc/71ls!k3/*`dI$S//h/Djhqb)?gu$4GX?NKbBr7MB"QlM-eSG]s?MJ@8-(g8SnV2J2EDm;u\)H--1=It\2*O2uU'hYuD6U$IG&#$,N&ebQCsENkg]XL!j\G30RaXt@)t`\C5F36s5k!j\!,*l-6CNrPcVE?L5Es=HBsfY@t\c->$[_lR$,6>bgU%a'<1+?T?Hn/+#.X$g8FBb^H*/q(V3QLY#1Q"ul&[@g&:pMCo5?De4:Zpu:9694R$N"6j/Nm]K@-RnX6CrKY1ciOI[$L2gY1=E`<jb`6=*50a=H%Af-E2/=NJ0RhTmj&]Mf3(td,8q:6]n#dR2'PX^m7:F%oe..MU(.n!_7F3Eq[2DgA\ql5_=ghBahdQq1m2/UI'&saYDJ53[VmLJo)MtZkgPT\@9kBg'p&V,,\#-Vg1gnr]KQr=EpReLui;BS\@`Y[Fl8iEJOR!qZKN4?SUL+4(%KYrWN53gacsB_+'l`Vo7/e%WOHS7N,J5;3+XDrS4E,l3h^#:qeI6)[q'0\m[MdQ-B4VJp"jp)\A8cQ$$Jaf'cub&+=p%qqP4@pSbs@UR6]d06r4hl`^s\!$-%D]'^_nL)<St=8L#&)91sk5J6m/b;Vi>ui?qc2PsfhU&MVR2CVP0e/Nn<%s`VWn(:cqq@q;/i>+N_sAaIRK-2K?VMCj:b@(YC.U=Nb<0ePF;oE;eD`p$2Z+VF-./>[(gs,\L]'<1TTP5"R4H0_lkYq+l=#OM^VE2[%W3p>50.'IAa)h_oJd"5!FZ52?RnCQao6'snL'\.O''kVZZV@>(3EWhkA9n@l="Zq&YHof!,d2"\4bmqSuo:qd*0LK[P3`TL.UO&#4GB(2D<_0A7L))B_p"L<!+k-V%IXV$,$)@Bi-2iSZp?W1&;aalr*kj7'Y"O'\?or=rVA4:4`B*sDn:CmUT/F0<Yt_3V&d+;b0GTWK&l4G&=Ec0ZfTBZ6h)j;<QHhc:1W"/l9^%W;:ZERnLIb%c,@)q1O-BFi_Y#H%n*<Q$hU9g%8`2#+MRMKKq3m:4mLk`$hXmc?UY)=gED0a>(LEm063rXE?Au-B[*e`!O)b1"jl5N5l0b_tDX?T[dagpbg=bV](G9"U+,Z4o4cdZ`U4\+^"?M4&mjiMe<uHHdKUNDFQ1idlA5KFN't\ShZ?m7+YDSH3*:BSrT+7<\\CDH%u=ah?[B5U,#T'W[Ho[mDfV;4XcY_8.A'RZ$Z9X,f)%Od=l,VR7"H&s+9b-BBArL,fqG.+`it<TA.27?XEL%#'eUCu,,tBPPm.][)sUq+o=s!KAgGnA!A8Xh/C+/En_$pb7iL+SoNpqLLa.76O82ar="JslRs+#q8_5FefiZr.XW<i?_IIa@pTp4a!l#4B]SarNp*h]rL/c=S-sUikCj/W:hWdO*@Z_J$_U>aCP7M,_Kn6p+4#]>;X'lA]Ft=4;KV,(=Qhg5]JSDk<HMB">VO6$#j<m?;WACS$<#qLYr$BjKZU,ZnG5,^[moY7^De\?GT7_@[*1H]7kParrj^d5E!p2G4&Cn$0`*c#VpCYuNh-Pm3UO78_%WX&J;:]O6i-77JI(VOF663C>*Jcm;`HqJ#8qn<`0Bo@e6I"8eb%Y@K`j-(S1+YTeJdF#SsNG4B=EPZanltC3R50Yn#[Z44E+W5FoKE7bj"u!R:\9YfpQLaN:o)@EIVc+])b*AFC's11']@"(q$7R49s#E$(AsS_kb9E'&WC$tJJq%?P)akh%1AD[N(HI7%!.=hEdjS!+WkH<AAa'FEi'5l[P.W8[Vk:mKrd;jrbZK/1R#.q]Gaf-fj(5%Di03lqii3Ah&d=fXr^.a%qmGQ-D"SpIK_l0%4^e[3Ou8f>!C0NgK'kp^MK[Ln+e/iUH+L3X'c]9?R*bW)1>>aK<3n48'sA[t<`7lr]AEulLdZ5SNET^h>_kB3:_ican=>!7f),0(n^[J69M>>'>\2Vgm'ojC*J>>'>cTmK.&>/,>Zican=>!SfB$EU`^T*:NT>>'>E@\7V#D]=Sg>/F>K:r[*5NF_U\'sl\V&c4@&>$W$TW7ahR>>.>bQ]s>'Y7d;I>/F>Y-pPmHY5I`.'sl\Va!tc/Fk_TSW*4[Z>/e>mV5B!l"0Bc`]_I)eN[[HTican=>A1H?,Gs@$?XbCe>>'>c>1:;R6ZK_qi3AnT>f4gGo)JS0i3AnT>0Bg0*+!:pican=>"$H24t$AW%Z91t>>'>\HdITHo@O*V>>>>EOdL%ZfFYs/'sl\VaDsr`"L=Z$W&*4!>mt>,Xj@WSOU^^jican=>0)fT?*>=_5\W<\>>'>B+'Jm(\eZY@e0m/d'sl\V&3LH>;9o,.W&G4G>m>>cel1$r>Fe><4LH2WMX`[GI=uE.6SYO8>>'>ci+r9+6Z+_Jican=>![f:]o';^-A!nV>>'>c[t2It@I1oCi3AnT>Lt'lPE'Imh(6;p>DGF>ml']Z*\ILL>7@>\&7Q*ocpq+3:#1>o>N,>_g4V:+Y3Bi]>/b>;.m?='p'j>.>Fk>%4R%$WB4(tY>>'>\IM6hLX.)UR>>'>\9kh90`KVJ`>>>>/akq4l5!u$e>-P@`ATT)m>/e>'c@LbNS@l%M'8<!mh+(D:qg?nb'sl\Va*[&ilt&Z/W&O4f>7N>WHTFa0>>]>,ASl`i6Si0,ican=>nRf[")h5Y\;S)A>>]>,kjkO%1@JZFh-A;+>/FF2B<aI",MljNVA$B,fUU7JuA+$2a<;G7<AEgUc+!q!/(0NcfHWU][O<N!JB!`uf@Rj<5ZKS/E']'f'dgPT'sl\Val;LiPAjhU!r<N;>>.>Ig;U%aBj"nQ>>.>3"JHE$#/G3h>>.>P"AX3%YI'.h>7I>!`\F+Z6_p@X'8<!m4H7J)XH`Zj'sl\VaU1E.du.<\W*4[Z>7I>V8"ob4R_[hc>l1lF;f/S7Fk_T^6%U@,i(J-P8;eNNhe&;Q>R+]_sI#i,ican=>OTf8PgTn/\LRqB>>>>G9='WO1orabiqh]!E$3u8Z`,dSYn(efVCN^hFOr`sgSrZRgj7Nn,k(`hXYDe9^/)oEican=>8(fPk.q#Yg9$[3>>>>g2UAX!9<U/8>>>>=;cNI]r+mOsV!N1oF15%#?prtuXp3]n7K`qIDm&m[?rm!Vd6ChKk>*nl>mG>[F0/nu%s_`Beqm>^+Qo6]>>]>,N,TKeO=\p_ican=>G:fgb#B'#TIbN_>>]>,8@@=q>7Eeqican=>GIfX?['ObH<M^N>>>>5'Jj[M>>.>#2(&FTY7d;I>/e>OT`*0C>:cgI'sl\V&X8HjM`A'RW7qh;>/e>F!I.0?Ea1IV'8<!m4\u+r16(Dr'8<!mdRP5$1;q[p'8<!md%iTUQEBbN'sl\Va"2=M)4/rqW*4[Z>/e>mjq4Z]]oc^!'sl\Va`+r8,.ZDlW*$[q>7K>MA:'\-Bj2n:>7I>G0.hgBM$>pb'sl\V&E4Af:$t\4!r<N;>7j>?1eM(pBf0fu>7p>=*\hn7I)t"*Mn*Ya>]j>>+u!!<$q-cYD0=!u`P@lFi3AnT>LF'SQY&Pnican=>OZf(nd$>D/g$+k>>]>,drsNc9W=*@ican=>Orf/7!U%4`jN^T>>'>\*16-?HUo=`>>'>c>>=q[g$W_lican=>0Ufpg+`p%PlG9b>>]>,JfI><>mb>)i3AnT>7\WLp?^_2hrKqI>If?gh>8pW>7I>KS!"rXlXbU<'sl\V&.2OE_1A:\!ed`C>7*>ad%WPV>^8)D]E$dN4fJc2q&foN>>'>c!@`#odk*GQhClZ$>OaG%HE,t7#`7Ju^593uV$K-?#5%2s'sl\Va)%=OST*Yi!rLN$>7*>nM6d=N:U_(@'sl\VaQ]TC.XL/kW*4[Z>7*>&_]$j66T0!1'sl\VaA\&U.2N/<W7qh;>/F>a[`r*iWW9gk'8<!mdfp5@9_263'8<!mdeV=PQ-:bN'sl\Va'Ik\YU*L2W*$[q>7j>1Ins[G+;]^a>7K>-hV9N;#/G3h>7j>G*m%D'Y*l.*>N,>Ag9rLa#<?!2>7*>"<N*NB-n&d9'sl\VaX^5JrehBf!noFO>]3>CTub'`'sl\V&Ku9='&pZSW*4[Z>//>@TI?u\uT/9W]_I)e.Osq6h*pqA>nemb>>]>,X0.!66a&_'ican=>g&HNZ6V!_c))&u>>'>cD!(r>>7c>bican=>O!fG#(AAGWqi6/>>]>"a!7f<FKp>hpfhDFCP&Ia>F$>9/)V1pcpWi0I9Mk0>N,>:g]4(3BYeYe>m'>_AH!TN>>'>c];Ya)6(oetican=>H,H-*2q[,Xku!%>>]>,2:Et%6Z8_2ican=>WBff=]lJ;?F"PJ>>>>Gican=>fMf[1G:b:s'0Kg>>'>no/@'H"9Qg$>>'>c2=1%06SV0Bican=>X`HKRQKuKV?E`6>>]>,uTK!t64c0*he&;Q>BV8_VfLk]ican=>fPfj<WV2OG'38(>>]>,T1gJe6Z@_QhP<Zq>M2G!^(:D/<R4&Yjk(16:@)iei3AnT>0_gg*P*2&i3AnT>-C'^*1#G!h"V;Y>8&_"Oo91#gT4=2'8<!m4KkiDok>UP'sl\Vad4rsA"falW3WAn>'n>!`E`Hk<75k.>>'>nh\X76H;%\2>>>>ghgOVWX!YtC>>]>,m@<c&6\uV;ican=>fifE/I5nnmancp>>>>=[V<,Lican=>gdH/kR`]f&Om&O>>]>:Vl(p.RK_&.$JZa4anL`NVSJ[3ican=>f`fLQM0#H\SKq">>'>cabFuX.dA.Bican=>"WHm@$JLWhs69Y>>]>%'sl\V&h<XQJ=S'XW&J4H>]e>WR*m<rLFC&dAS\f>ican=>9*H"P*cR.5&*<W>>]>,_(bjAM=js\hrKqI>:XHrmbp&(>7`>31>*='TX"D^]E$dNf!CKNiau[D>>]>,o=Vd.>>k>'ican=>0FftSNICd0L6^D>>'>KJ?>30ican=>O]fm1BW2C?r2>'>>]>,mLU3P(af%_ican=>o+HV`s39(k;tQ0>>'>cem"f`lK+lnhZ;q*>Mpgkican=>fOfiF)A,es4m91>>]>,`ugGKgV1Mrican=>W8f>A>,dI&3F!`>>>>gp=F_u`_7W4>>'>cE7]*j6r'0khmW$K>4]^5b+g=kR9iQ>eP@OPNB;U*j#5'qsoE05'sl\Va"4.orifuf!n"Fn>>K>SCD7.7hR!;B>a"m0XYg>ghGl19rJAn^>7*>*85/gId7k/]'8<!m7Q!pH"&nRk'8<!m7l::-13g%nF0/nuH^M)l@j%VB7X0>T>>'>\`GbG3"^1g;>>'>csB_?^o,cQph(6;p>IAOH%IA;2dLSqS>N,>@`E2-[aQYQQ>'A>V%NgqL?cp$!i=(c0<Vb/MJmR`P?'K[Y#&lgU/1'75$]3.G>>>>sNP,AVhR!;B>CZe^X-gs&=nG/Tj-rdL>]L>V=.Yn[*(ZLq!0r&\Vm0@^micW&'sl\Va>".+j4):8W*$[q>N,>uPdN<%#"o&p>/e>8g9E9]mL+kd'8<!m7[2:uPFiS2'sl\V&s,Qi4jcGM!nBF@>e=>q9_=LV>5iBIh(6;p>j,_u'AKBf$3rfT>7*>F5Eh:W005%$'sl\Va?sll'+Ti7W*4[Z>/F>,QJ=Kd>.7_^'8<!m4+<+J1b^V`'sl\VaYgdk,cM"/W*4[Z>7I>+'&`U3!ts1>]_I)e0H\CTh=7Zb>^['<o>Ggc)?nm$a]=c"bJb\C`<_i+]%0IR>>B>0Y5KK?XQ$F'%oP2\i3AnT>L9'-2BO/Bican=>!Zfm:2cD;h\?9t>>'>c@O4(e6D(m0h*pqA>sYe">>'>npfl)MArlRj>>]>,aQ.b`>73>Ri3AnT>0Jg_"mjd^hj1;a>eC_mO!JQZL4faID[b4F>>'>cG;X@)>7(>2i3AnT>V"WKhTPVTican=>OOfDmV\S>o3n>)>>'>R--l&oj(h7Z'sl\V&G=fH]Raq8W&74^>F/>D'sl\Vas24plt&ZgW*$[q>7j>O*Y7fdBj2n:>7*>*M_NrB+)0'k'sl\Va2eS3Mb.ohW*$[q>N,>**'7#t#njn'>]Q>MASkffi3AnT>LI'AA0BW7i3AnT>k>''1l"DHican=>X3H-&g3uC9s-)r>>]>,5ZB%\MWk2Oi3AnT>fqgX*iU#Lican=>(8ft)J`V92B9>]>>]>,&?CTOg(f3uican=>HVH\KM0tUC<N9C>>]>,#e^!oNLk2li3AnT>fqggA)'a(hZ;q*>tA7'ican=>(uf?ViNl17Yj[M>>'>c8D/K?BXd'aican=>8WfqM^Jte!dK)Q>>'>Hgo1$KI4`BA#m9[WV+""oCsPS4@_0\Gg$R](7[>_';Wn!q9?uGQ/k$\)eFY/og:$bK8nItZHj4mB8JSg,):!lc0'u^FFD8s%Hitgn_V[Q>uNr-947mqQ*)agm&#)HJ]ip?BF9CX`p@a+-3M,"P(l'IF<ahs:s%+uYXS6QS'8<!md%[T0H:ckX'sl\VaA\c!o`VE`W&G4G>>U>jh(YV<>NF>%'sl\Va6'\Z#,-g9W*4[Z>/'>M3bN,GiEq(s'sl\V&"7:?gn=D-!n_Ff>m(>/Nsdic>7n>=lV6boCVoQ6@^T`gs#R<m>Nc>]'8<!m4JD+>X*D_Q'8<!m7ip#`A/,i\'sl\V&(T`rF0mn[W7qh;>/e>NGJd[##bXo9]Raq/J4qj0QA"9=>>a>`edOmqF0/nu01u[-X1j]tn<n@j>>>>3@a<l9]&Vkf[Fr0I>1V1]n#>ka>7K>UoRpbY+.0Qi>/e>&$Z<`kqS.ro'8<!md4h5X1kthi'sl\V&6t)dd[EgVW7$hZ>N,>pHE!#PI)^2Sican=>njf&J*t2r`]fp\>>'>cnJ>`NP*AD?h0;r3>0>n1lnT=pqsaAVIsnt<?tmDJd_*tX4WJnbCtlfKp^cD,#:4H2,F#ukYKjpJ3>h-UJ<l7uFpHEYC4g8DW"deCnK`;;#//K(7C7s8gC-K9K:2d<^^SCGsWbFrmDida/q];E'sl\V&BI8S9pqQa!noFO>N=>\.%d7i'8<!m7'(#lgTH?)'sl\Va2m[;r#k14!r<N;>N,>,*MFDl+;]^a>7j>PH4Dn2#"o&p>//>+,rDKB6^eW<'+Ti7Orluq1<%gdhMkq2>W[H`\*]AG'sl\Va8S%glR4g[W*4[Z>//>>#8Etd3osf"'8<!m7R$Y]Q5=P6'8<!md`]&IpO?)h/7j^0\1p2VH^*kCjjG\#b!CljhrKqI>+@0?q'\;[>7*>u=NHVa.i^>Y]E$dNDCsqnr\p>+>>'>qk1o&@R?,P#>>'>cr>8n@/[F_Di3AnT>LQ'E)24!oh_F;:>OK(:2C4hQpg8ps>>>>VR(i0LF,"??jEU3!k,gPe_q%6<>/'>jHHQG46^/W?'sl\V&pr*)lZ!gCW*4[Z>7*>Y&5?1;8T+6j'sl\V&qVn_'!7!EW*4[Z>/e>RKHpFL6!3]/'sl\VaW5K1]_2)MW7qh;>/F>p;@pY_SR]9B'8<!m4q_al"/d;.'sl\Vab(c+(;h<uW&?4(>>V>Ai3AnT>-.'`1G#h,ican=>XZH&:DO^;Lb,Y?>>'>\QK7bOX^It;>>'>n1Qb?CX^It$>>'>cpQKqJo*FH-ican=>H1Hm>k>SbGJSsG>>'>c2U\M.>78>ph?6K^>E!m?K'*AWmpah-r)auk*N%e.$C+Zkrj]Gb--;B;?s7j()[>=>3ks+YGe8Z?a+V[Ii,b(Md2pU0`TdZDbr/iU+Y1mSH807ICq%$@MAebKLi`(RP0C4ZKgC"_QO<jl`X+sfq<__Q22Jo1+ahdlJVlR!k&A_3b_%SA*eV!2fr6rV@WHe!5EP@^j].'B'MNFhR#PQ@b$/:JZ($!AL[^UAn1t$TecD")]C^Gcb5S<"5i%8.BnYNJ8W>[&kR".9P%*%H4qFmFMRS"PEqtFfp%dp!p][Fi]n`O"M2?]a=.#5k&#G3,(0R0hKKbrX>U8N6IdQ>8[o9!QMlaeS##P[,pZbtjqu"p+LV69Ap).Lm"33OCZN6:5C"7TLaZX-D[eJ([u@\Y,Z*S5?%P[?%L"]UOOE+nY>/e>1N*ML-445^f'8<!m4B/JmhTRI?'sl\V&P&2@@6\\P!r<N;>7K>tQ>B9>YI'.h>//>W7.(@R90^d@'sl\Va.;%q]RJq.W3GA0>F>>(]Zi[Th"V;Y>6n?E3/r&KYN\-K]E$dN^iX*J<e/eC>>>>g`KIBTX;)oZ>>]>,d2jRej=gE0ican=>AiHJL?HrIsG5F)>>]>,g2QWl:)])Fi3AnT>LY'TP?Qm&i3AnT>0-gZ`b-fWhrKqI>5>/&5qOL7>eK>Y_J*>?lX+98>>'>n*t&cC"?(gf>>]>/#M)?0h*pqA>hB^n>>>>gAI*B:)jdR9>>'>c@"\[Aud)1]ican=>oaH9At!`mVL-Nl>>]>,d>0Tf6=5VBhrKqI>E<>aJi`VR>7*>G-kCktle2U1/rEDnCaLGWn6[<DPF"d"McC/REDFC+>>'>n)s,iZH)A\m>>>>)c,-`B2(9lj4V1pg'sl\Va2%\l>>'>$W3?Af>7a>F/\^Z[]E$dNHA(%1q'))I>>]>,d.O5O6/RF0ican=>nJfs5YTo/k5?Qn>>'>c9V1G-6$V_<ican=>PFH&$0gW>\';.U>>]>%j:>.'bG+ko>>'>\`WSYk2tHm5>>]>,q+$B9cSOJJh*pqA>hXV:>>]>S:I/=A#nUnu>]@>,#?7KBHQY&]`lETIi3AnT>kG't`)M0Mh5[qh>o&^bk$>Is>>]>,5'1dIsj<eNican=>f+fUJsJA&D16.m>>]>,Zt.Q-6;j__he&;Q>+sFLsu,mGi3AnT>0OgV1Bt^nican=>HXHtWe1@FQ*L.$>>]>bPgMAU'sl\Va>ID(>1V1)W*4[Z>7I>9I1Ck<CG13o'sl\V&^"H&>1?1CW3oA!>>2>Ef3kn+Vk&Sl>>d0=>//>gAK*n;rP@>(]E$dNXSYCNbP4Cr>>'>cIg(\GFu`a>he&;Q>)`)0"SW&Xican=>HiHl$gUlUDD+qZ>>'>Wu#sSQT[DYB>/F>l15?cdI1_LuFk_T^d"m1\Yfms=@^G#0ican=>g(HG&;N$"1,<NR>>'>\2M;/U`X>W@>>>>rQNXRp>>>>72o`i3>'4LOokZ4b>>s>Q/R*,5[ckt'#(0^mMjfP4'8<!m4\`+kh.omd'sl\VaS?cc'+TirW&:4_>e6>;rX#"J(")Cu1`bg3>>'>',2:1t>:KiNYm);D"4eKOlY9;39Y:nC'sl\Va^i5/jnmNdW3*A_>FK>CuA!3ni73cSM;!7l'sl\VaCodC.m)4&W3GA0>e@>,8DV&Mican=>A]HY?(4!*um/XJ>>'>@"<Js<'sl\V&Z):..m@4WW*4[Z>7A>6F*kK;78'1Y'sl\V&JH_p'=k\uW*4[Z>/F>*$[9arndg.]'sl\V&!GA0>o"1(W*4[Z>//>AECd7$`"Hsn'sl\Vaa_l?]E,d/W7ahR>N,>!`-o-a#/G3h>>.>[)6b0_#"o&p>//>+lT&2ok5m,s'8<!m47HBX24<tL'sl\VaEUDNF)>naW*4[Z>/'>rA,&t?mbYCs]E$dN+I"s92U\g.>>]>,,M?Q^>>&>eican=>GpfZaI[8>"*Csk>>'>c"2/J:cF9hui3AnT>f<g)odK'>ican=>W1fAW@o3TspD9]>>>>ls"P-lWX3t?)Pd\3Ytu:/SdVi7>N,>Rg`'Gki5kA$>7`>#@7T/]RLlSs'8<!m4Z=J!**C^)Wm,!<`E&_Uf^2]2<FCMB"sP<=_1Sf1\P9<$9^WI=*K@)FQ?59l#Z$p';M2FJSQ:OA^a%-;!hC9<8LuLbdVLmc'8<!m7,##nhpS/@mC+4)aMT&=D,biCSf[m#GGID5b^X-S:)U%oh_F;:>k*!=VS3pDdS<I5>>'>cN5\t>5$.+Uican=>O,fQ58@n.>0D`W>>'>XnOXY\.^Ih@'sl\VaVHDcM$,o4W*<[$>>.>"Q]6$W`&?5Fican=>f%f%h"G-<EI)n2>>]>,a2Oe(-Ws_%ican=>n9f+SiNC^Iq4NM>>]>,;&ps\>/l>Sh]aZi>#,078OM?+!!"]`qi(T>a?8^/>/?>bHO83D>7j>1Ap.i]Bj"nQ>7K>=oE&"c#"_&2>7K>EoZ/Xp#ara]>eK>!S[d\5>>'>c>Vqn!YP+*dican=>o0HbH5=i51tTAZ>>]>,?_$*-4?$^Th_F;:>X:)Efs=Lc&"kYS>>'>cY7,:&>mM>"ican=>9FHbg>Xem7s:Vd>>]>,\4VFRm,"#=ican=>n7fW2"iFs=?(>H>>'>nP8km]9<="O>>>>)ClJcLA(e;5]E$dNiF&c$:"MY">>'>N%?mQ>g8)Re\]JR0>>]>,*T^:*Pm(9ri3AnT>Ld'r*\5p7i3AnT>-C'()%ZT;h5[qh>C:?>kbC+6>>]>,HtmiK6Z@_Qh5[qh>q/@$s'0KP>>'>cDRA&f=cVM9h:f;#>*9ubf$g/JP+u'Aican=>o1H4X4d-Rprd!r>>>>1(/`"igOnfRrZ`fJ>>>>g2+TKMhQ(2->>'>\Xt>>31^jG*>>>>gQklCFo:;7J>>]>,"HGN">NW>Li3AnT>0WghgK.Q.i3AnT>LD'LIR3?(ican=>HEHL4Rhi9sLe,g>>]>,X9*;A>V>>ri3AnT>0/gpX`r6/h_F;:>OC]WY:Va;lm+gh>>'>``F<m'Ss&,JAd5egh5[qh>fKf,9F3g5>>'>\hp=h)*sZ5%>>'>c,rQm+fZ=3IhMkq2>a`nE%DYK.'sl\V&A-2h.j:"ZW*$[q>N,>(1$[V(YI'.h>7*>MiL8cNJ98fC'sl\Va:hs'l1'lIW7qh;>/e>>PqK'B6D:WO'8<!m4dZa$hSG`&'8<!m7'(#&`OSk1'8<!m9-PgCe#;0#'sl\Vaofl7MUobQW&_4O>F?>BJi)5<hrKqI>..e7OA,f@>'4>9ZIi*OgB8q3Ioq.`RD_,Tn)D"nhMVrb>eO!FRh8L$[_2^Gn"E;pN^V+((3Wd(=cl@+-gjU.a,\?O[2_\.5uj]H`oD'*9/>o>+/cFVc-GO$V-9fq"k0d%SCR3Ef5"*mcU"/l>V<5;;I,55Bi#"Gbge#k:X?YJk+@_J>>n0fe6H=;>>'>cLK=X@6;?_mican=>A3HP_O2.S=+G1_>>]>a)c:9VBST=uP.%Q^`sMa8JrVDU18.t@Zri>_7QNp=nK8K)/rEDneFEKf+TeeVen%-LkCdkKK<YC:>>]>@p.J'a"1gQLZ2r\#/mVC30X_/]:M/,G$_[+DVo+\[u260]neF\L>>'>c@o_j1>tm?uican=>ANH$3iDu6XQP&c>>'>cuV.[a22.(%ican=>oVH8!(C,,@aX&Q>>]>,5i.[79drh&ican=>HEHi..&4>2B9>]>>]>,)d_$!3u#X#ican=>"fHPOd?TJ<LcAl>>]>,*p!Jhs`qqfi3AnT>7YW!)JqighuqZ3>UJ)B^[]+,QNoE@5GE?rbG[0*>>]>,/P6#&>>a>.ican=>PiHYp9(#un"tSg>>'>c2d,I">]I>8h(6;p>q^/1k.S`c.2.!<>N,>**n^:bY&J\>>eS>m-h1]MF#Ga?@U@-u1BqCG!((Ue'sl\VaH&df'g+!LW*$[q>7K>Moh6FpYI'.h>/e>$7^b^_`A*#E'sl\V&@3!']>B.FW&_4O>/M>&CCKssican=>fXfsZ.3oh?9:CC>>'>Js^mJ^m<S&1'8<!mdmSsVoq.b1'8<!m7N:Y!`j4BpeQ:YGopdSBaHSh`[0^sA&-Em\>>'>\*A^Y]*<BBR>>]>BYq^T=(NKF>CJOVA7ukn^-Z"m]'>]6+$CI0&ZFrp<?81#h"]T/IggX$MJ?,Vle*2cm^s+'U$a&FO"od!.j;g>KB>W657-cMK=Js$XWi\H2@bK[P^'Rtq!Up^qT_Ke=dX+$54nR8G98j^OT;QQ#j(=/]//W<4hL^kh[NMr4:#,f2Bu1_jqrjqt*\1clA;sZb/6"\P>ZUr60/Ib0<7KG^'2;MekRIYILNaZL2<-Ccpl]a]da((*\4jW-'sl\V&'tPdFk_TBW*$[q>>.>#"q23F#/G3h>7j>n*3Scf#/W3Q>7*>7/->MA$^,"m'sl\V&:I*Odu6<$W7qh;>7`>'0r[o7Lot&B'sl\V&ZW91>lol,W7qh;>/F>>fsbF]>/#g"'8<!md8[TT`AZ:^/*-QOs4lbf9@,Ri.T,\+`bfR4#/W3Q>/F>dWA^#mlE]U-'sl\VanHM[ltdZXW7qh;>7*>2KtpL7l2Ala'8<!m7Dlpr)%t\R'sl\Va@R<f]E$dNW*4[Z>7I>'qYA?"`kgjS'8<!m4u(3u9_260]E$dN)JQQC;WgCn>>>>ggB;?o*h2B<>>]>,S3QL_>,K(-hj1;a>^MN)`dmL4dU=*%R:PFc>>'>c.OdV%sNB51ican=>"XH!pdTYid3pY0>>'>`Cc)SZFjPmRFG020ij?].ican=>A$HEWmb!8()H3u>>'>c:M8`n>spN:ican=>oeH\If`geQIt./>>'>\gijf[o_X*#>>]>,k/6M::SIqpican=>HBH>lt\]os'0Kg>>'>n)2O\jg.b5h>>'>c5#c(N6+n_?h5[qh>0M8T0''sT>>'>cg0mo6-u`S[h5[qh>]?F]!WdC<>>]>,-HD`Pi#eQfican=>PAH6^Y5+3E1nnh>>]>,hhXPAQ=crYican=>gEH;E5sqX/tanL>>]>,m7o:N<>r1oican=>0ofF%eWQuDp;)]>>'>no]Xt>9Csj+>>'>\1^J7OHm*\A>>>>go=)F3`FcW#>>'>l*;2:I^tm'*H-f7llB0sg2aN;YPgY-"#*dVk>>'>n1iRrgps9b6>>'>cXcZ(0>7m>IhMkq2>e5]R.@ao2e^"f(;RH[lqqWNhAtki]$3rfT>7*>/GZd!a,p241'sl\V&pOhqTJ0.8!ngF0>F#>j^,:)D>>]>Xq4"C\enUN99h)8d^XS.N)M/!W'sl\V&)!W<NEt.rW*4[Z>/F>oLg:'rVir-'>l1lFZmGa8'sl\Va@mk<PbrHD!r<N;>N,>CI%BD[#<?!2>7A>s)8#4CR3>0Y]E$dNbhrD3aFj/m>>>>g*>1G&I)j:%>>'>cfPa_?hffHZhMkq2>#G(-f2H7^'sl\V&LsGd.<Q"GW*4[Z>/F>5p&g/:>Db)W'sl\V&X(no>>'>MW3gAW>7A>\`-o*4GqF,Aican=>ouH05q1JluB*K'>>'>cTea+no<2!oh5[qh>3IH(_>*S7>>'>nQe7oNgfnOe>>'>"8(ER[9?B<c.GLjl'sl\Va4-Cq$T+;f!ngF0>'J>)1r'o(>>]>,][-YHQT3Y1h]aZi>.K8q&=*On<Q;o5ltt5/ftE)I>/F>/P$M&1i#2Lq]Raq/G%ot/?G$h)>/F>A+(rSS6?F_Q'sl\V&rj9T'8%!SW7qh;>7`>1u.X$`^rhtd/7j^08tJ0_fF\aD!;^mJBY;A6hMkq2>h38WZL]1['sl\Va[@rOl1>luW*4[Z>/e>$C_oq]6*&!\]Raq/G^l-9dLcq<>7I>XF]=G#l88t2F0/nubO2j0a22_*,Tu2@>>'>\Qh,1<IR$-P>>]>7:LJUEFk_T^b\88Yf_bHAIcX.fhj1;a>M@OY%HiHNA^D.2WQ:"5>>'>nAl:5`h?M2c>>]>,sgQHcQ6oqJican=>gNHP.#4A#Q74;;>>]>&q6:+l>>'>cT6`Yc>?/Z8i3AnT>0"g;A\e8_ican=>n4f3Aj"I)7s:Vd>>]>,WO2eP>]V>uh"V;Y>D]@_MF7Kr[9di3Fk_T^>a]:/L&("NQ.6,_ican=>O%fUimJTFrspId>>'>c+3kUZ>7'OOican=>(Kf]%o!eUmEG^\>>'>cg%M-f>p60dican=>(PfT",Q?^dE<LY>>]>,-(slDPiF?mh(6;p>A\N`(JeClLOs.`>N,>7QMeHjY7d;I>/F>>.AgV06J%eI'sl\V&3c0$dN`<,W*4[Z>/e>ifB*]sTC?/2]Raq/p0$YYY7T;`>N,>9p?[CiYI'.h>7I>'npb:H>-jn0]Raq/K"!K;d?&.[>7*>eEF!:]0;T,L'sl\V&<$10`"4h7!n_Ff>ei>=!"'Sb>7*>LIF?UO'?8*?'sl\Va-o\`eODV_W7qh;>/e>e?$.;>>r*]1e^"f(ZU?9]R$AP*1C+=F9HtSt>/F>-Z^S2<pK#smY*7<id4&BVrW:Fpj%9V[e$_Fpn]InfQ8;W0WcGup;M$=:nm^I"s(0TebKdfp5m;di-=O'Q;":rK+>r/qSJ=&.nSdj6)(A'&FrIQlRkjZ$8$ScD5;2clil]p_PN_>6o._S.VW1_&%]$6%cYAE_rb<,*BIWH*fsHiG^og^LXfRR=5uisY>7I>bN_6l8S*+h_'sl\VaI*rse&&nlW*4[Z>/F>.#kG1u>]@FT'sl\V&qKfs<h1f]!n*F8>',>oK#j/Y/IrCN>7A>s"b<9S!pn0r'8<!mWVXf]j&mu='sl\V&7Q1>]RJqUW7ahR>N,>;`9&5Ca)Uk+>/'><*:@VV:<b*@XiYLGO7b4*e]<fU'Y2ic-iYiFM)o+J"24XGB!YXhS=s(`?4I^lVqXV"<@RPJp:3a3EW3fZHPfaYbF\187><"S&8?he=edn9hMf?i@I=u(1"J#R*]t'mcQ;)qoZ=QG3LRid'8<!md%+\sPL+VD'sl\Va'E-C'qAioW*4[Z>/F>Cl>90b`7Ja7'sl\V&+qW(P:jA5W3jAX>'H>u1jA.Vj1-'.0'G+hh(;2Ag+"+p'8<!m4gjJOQ55C6'sl\VaQ#T+PFdK&!noFO>>B>iR3Y1Y'sl\V&oQHYm1-Y2W*4[Z>7`><</`Uqc6LC^F#Ga?d+^b.339@Ol)/!*'8<!m7JY2SpkA$-'sl\V&2*:9&T]elN/MH7>/e>J.QUM8>$8HP'sl\V&D,p1>"D1iW*4[Z>/'><g+:6%:)QOWF0/nu%%.gT[A6LE"j>XO>>>>g2VZ`eXd8b0>>'>2EP2SN'sl\VaI:L1mM>1,!r<N;>N,>ip;q))YI'.h>7`>anIV\T8R%\E'sl\V&-l*/m^.Yi!W>F[>eB>r0M$B*@`k36oPF_6.kDt;pq58pO+(f3Id\rFDY]lR)84n7%"U3PR/NHm8JDY._!;;?>>'>nAE=T*p[)bl>>'>cIIN^4ohOZ%h(6;p>8%O,%Ms?Np=f9o>7*>I]f3ic>X5'D'8<!m4e.ah*iu?R'sl\V&eOA4ltdZ*W7qh;>7`>og]T_=PhXS,'8<!m7C/:n2:ZAV'sl\V&MPQTD<@V,W&24@>/'>8!gaI/Ae@1CE8@>K>//>>leHK16^#]e'sl\V&cohA>K<$dW&?4(>>e>[h*pqA>L*0S>>'>c^st64e(D4"ican=>0QfrA*;7sp[7!N>>'>\ot?,l1i=:h>>'>\QagFNH['=.>>]>E2G[NceQ:YG%JMd@YVPmY[J["M6(YmF>>'>\*2;2U9Ps/3>>]>,7<&"H"@d^bican=>frf_e4t:NGW;+(>>]>,\`.<"biU^+i3AnT>f!g>Aeh\PhR!;B>@n(+CX_2*P[HZ/XM?9t>N,>f9[J'mB0AfB>/;>gWD*b&SOA%EoQulXD9i\]](IdD?f$,pF4t)BeTO3;0AgKlH,c("]a!#)'sl\V&G+:p>lol%W37AG>e%>KM?$uf>>]>T#/W3Q>7`>Ykai?fh/[=`'sl\Va[O=<'d:\kW*$[q>>.>29I"'8YI'.h>7`>/k)P>s?QT@N'sl\VaDPCY'dn\DW*4[Z>7*>dL?WlC>*O],'sl\V&:f:W'+Ti9W*$[q>>.>#`hOY/Bf#f8>mB>GEX'D+e?Y>/54-$K<On\jc"P.Q>>'>c527m6>q@!2ican=>A:H7aoC6%&>V&I>>]>,YV\Fr7mnHuican=>g<H$JLlmPEr8a]>>]>@0X9Si'8<!md<gsp"6UiZ'sl\V&[.!<QPogWW7ahR>N,>"2"D,<B]J+Y>7*>UNS3at?_h7#'sl\V&`3Q^>tSlkW&O4f>7p>bs%KK*>>]>,8hQ6r+MoG^i3AnT>V:W.hrWI+ican=>HgHu?]Bp^D16.m>>'>cE4W-">:Ct_hrKqI>9/m--HH>9>/e>0Y"1a$:CF0G]_I)eL=3i>ican=>Wlf(;UGj?GW;+(>>'>crD?576+,_)ican=>W9f*]C:F&YHMk0>>]>,Z8HB^6\mVqi3AnT>-#'1IJq^Aican=>PKHo-GrlK&3F!I>>'>cMi(8.1\<Y@hMkq2>22W:'5?RU'8<!mBh,pS`VX3=eQ:YGpd9"RFmc,#/Yq5lT7.;)>>'>nPqtN+98K"+>>]>,8b'a1>,#(<hrKqI>s6!O][=I:>m!>@Ms;\6'sl\V&ilpNMSYoHW7qh;>/e>tG,AWp:q,O_F#Ga?TsC)!=uIqZJ;@f3/rEDnNba(%8AfN,W8,[7q(-"-$?*V&>>]>,<TC%5L8!d`he&;Q>NiV`MWW_<i3AnT>7dWXXWR>ni3AnT>fWg6`K[5Xican=>n/fRn2j6_u7WX>>>]>,rB=n86+N_mh5[qh>,&'&>u%HW>>>>$aX1d+D(Y#d'8<!m7p'plA8oO?]Raq/p<&'bmoX3^>/'>d;Ht3,639OQ76C'H_>_GjDZ$kQjT6QB=g%e/m"tu?4i%(q/VZP/>/F>(?bEG-\+u.7'sl\Van!\[RJJSbW*4[Z>7A>ld.G"($1sGu'8<!mdH0&c9_263'sl\VaB4$oQk=A\W37AG>/E>,Qpek7>>]>,46V+G"BFE?h2uSY>:2N<7UjrF>41/=_,)`R%#RkZhV43N\=E#oC(Nhh%WO(GT8sOR#g2DGHqTlWk9_\%GN8:3%[^GA.t=,H"QO_Y1`3FQN"F]dElZPAdUa2L)#Ptsc4B-\hA;*eican=>AAHo==bWgIdLAl>>'>coeste6Z[_Zi3AnT>V"WEphh_(i3AnT>7YWPP8V/Uh8,ZR>LM^ZfXk9MDkFm*E[m/`C;(mJ'8<!md7$s)PYXV['8<!md=[T"hS?S&'sl\VaI"ka>>'>=W;NA(>F4><c3aniFQ0X0<_eFBD]k6H<s,[#[DtU7ZclZ4[(P2`kAroSS'U@fr'f6]Apd&lfh'^grSbm_?72(Jo;peR<Up7#mG;5:,5gb3EA?%Tn2FM7)8sk:>>>>goB'K2)RTR1>>'>\A4ha=P4B%#a!C[jC%-<g=nCB!&P1/UAL0`c*D9bEN7j\D1h>p:?dJ9,4:?OMusBa)pAQ#bq:*Z!##fVjWLt1LaB<l[P.r%FX0#XhHClAVOD.t1QL-fK)l0%h*e&pHHOMJ]6iEmW1FpdBHP2AG"O<#gP'J:'stB*-#A6#M$7l[IT>FQo**/.qPB>>qYp*!lfasB8aE8gB9L]AIQV2%(hmDBc"QE1/a,DV/o.qn)Y#qORO<dps15rW6gXYW,hh]&aXGG[W6!oV:Xl0P<XPn3p`rU/2`7A^@eC0PA)!jR^1r^SbQ#IKp,o#T:"E[NV9;ld4g@I_CYC$n9pu$^^X[6;Ds#2S\O*JDC3F$Y.1(>db`(`A[:8HE\d'mTp6A^7eM:FcNJP:'k[,_".1B^,<]bo`<oSQgXa3DI1i8O,Y*nG;RhsJ3+QL!M>).,@M*C%ui>;jcTf-AJl-7n!",37l7hc8(Y`paNEp4^+``97KQ6>KV7u^uuq$kX?F]L%*=#,@/A:2VE\^t;C`$UPD9/3[E)1:`jYIF-5(P`<k^*e(!e6?%/^#]cf$<!VpPbkhAa]OP)dYRGW(3RCg^D8MtoKs5@C6447^^4)b'9KWe#1JkNkIXt\t[6q/6!=sMBT2gV`?jPKch4:f-9pJ<BQE__l=ZKX8"]e\.oSnmN"Ohj<IGM&o2c$c#$74?hPNL2jAasAn=WYjU6koN?Qgq.6p%D_GRLY.t.Y3OePXFC#YhZWX9R*6>CLu`pp2:]V6oMNA-L]@Tlsq?^)iPE$*S,+`e1%UJ\)Y][7#q-EuD/`[2MEi-Y+B!WsoGNE]`g[kG_KQ;YKGWq&c])&JU(P"0Y\+)Q.AQCI`<j,9L>@q".50cY]CIn"j/W(?^0X;B<tkEgTN0e6FoV)M+ZuggAl%II[4hN/uAqIhdeLhYDgnk(\cq=H&88G*ZI7fBYb::/?Q&oj?MJRh[0&M6^./Ri3Co5q\A&WCqcS[<NV$7pt$Vnp@t60n#a^s4;J7L(4,65$5"*ApD]P]onF*[PS=%=p/j?8Atble*eY<`&!alTg:t5F9.c+CYia8nVk4lG9l/r?X48nlHgeS@"@cW$PF%Qk*"#h^oijF;'Fut3D_]T<9Cri\Y_L@?SLd5Jd)b3T6iXe`g2(u#`m-qTI(Z5!Q71">X@<bVh2r0AA]=%<9B0dDYFPI%*Wt7KojT\N)]/oSoIfX[)VKdaQJ5rMgeT.')^8ZL6Y"mb1?Y:VX%e2d*nPA,)"Xr0S@g+RMD6p:PA&%Ygm_s/6lte"(q2RGKbmR4=6n/.Rt12.o*V`)XZH]Xh-.[A/8k@8'(E!7Y8eOui1<1MiADtQ[W_jV1U/<31h4-3"-]J.SZ(:@N$KJGA>)IO"8quTIpPBO`)d1t6MkNiEfc3IDna9pA'.74H!9:9`<.Zf2N$qN7q@c;PmG2W6!bm0h20d9Q?K7W2"N2eP[VW$3jI.bi:$M!<dfl")IhRRT9"D5CX-4[^4b$2q&`W'2IuT0YcRna@O@P8C=KVjr:c'2h,90Wo3O$*H7W^rH-Jee9Tf*Po@q!CQ7uNR".23EhqeX$9^R_/YquW<EW[_r)5Z7,*77W:Ym^82V8UIV7<[Q!ZcUcU_VA;\R]`;=Q'l!@6p,NWg:YQ,[FDA0d<\!oJ?:inh6W%DQO)OlQ%t$A=BFbRpSQ>Jqn;JtKYOd=`bcRN6*ieZq>(*51-)rcN;4O?QO)jon"'QBoWQ21*?JlTPTu$:6<N/#Qh6d89$T"fYb#!HZ2g(,2@c:II+*T3gs`b4*(dS^6"N7CJ<3N?.QLf4@sZ1\@i1L7Q&gcm*+.l8`i=DsIh`-Ho99rgg^Dme9aW\PI*k"u6#-V[3:F;a7TG2(P%<ug"9]%Ba`=?'G41=>IZJqhpLD7\65e7k";k*ZIRl&$:A3d9l%nrhI8QuGWq6,%%+Pe49>g"V"Rqp$-$i.tE85)W1cU(qY+bWX2eb!#CiV"O0gGa#4pP="JcCKI6@km7YBUO;n2$V#qj[+agE&0CDjB9S!FhKQ3@pZ=s&l`j`gY!E*1QARo^n+(Y/SOl+f$qGY62!P).L@nH?M2JA*eCY6n>NBNenEPb.sAb1uK:+gKklJ0i*O,5OZ-Nd0.a>jrR8Zph'eF2O=[goitr8gQOE661IeA5q"2f6`6Nl9>G"0X`*,Nib2ZnO0&0^^9%XJYt:\ZAKA#"9&dONYcOO#o"UMh`fuue/+._=g`r$"Dl%HopueS;6$NVMdZk\N_!cEMJj$t`K6;::"+#i&j:$&E1oA&*9eD<q6FS7tRnG;1reJ^e"dGHPY\YO_S;Lk?*Ro(u:!*j"YZ"?s=SFW>YBFkboo\*?S/^TeraSld]!>@OT.PT33F',6&p+-thAT%m+I#r:g=^^aQ<`J18.fQekh4na(8K=TMbeMce[+4]-,1CL40Ctep)GT4dsUK,_<>fVuhTA-Gm()S76%;T:>EUmkV^1>kmD8<.t9-WD2ilL??$4h:l,d`du[mr=Rs&0^@m2-%>QnQkC]_2-]^=M\M@&4ZrJ.1Cj(I`d*3I0bn:]6,d<9Uj)+'Hj>jf\Q"/al0[")mHC;ikDOg+o4Wd_:&#]AK+O/aG$t:5r;6"8Q-"Wf#O"O18pOgRfBa7%H_^d(S3<CWiJ$)%<A,gV@]N21a%V7*\0)Q<E3L09p:#\_glCN!Bb.`NAo'0sQNVsVakEfrF*PE:MSCGt5:JoQ)FekoXnX:P_Ld=JK'YtrBl25[7rao)Rm\a:'eqSo61QRYsVf+^%f)rQE/32Y8$%lCcT0Vs954bEYGnpNR\G?]RZ3A#-EhDBo0sel7"`o6%#^GeqZ)&2*9gt'GYDs12al65Z($MIANS%RQ>e<YD5T(jV9gJ2%Q/GpgAqnhC&@3_3P@7_0/iW%TciqMfi?\`8gI#0RHuP/YYZM-3>T7,S=2uQ-HjML[CN&2EHKZb";uYnK[miAA:OuOIK@=[9?kG\(bR!&'2Ph'Sl<6Ge1J4]IHI]D*&m?4'\L-'5q!S"+a0Us?Zt4uK@C38_L>1(O(u/j/iYC>2&Yj/m\P3Ks,od2O[*QhGCA,2;ae`M,pS:q/&1fN4C_N[?$dSu!Is;&(jp08q'\X\6g%j*Q;<Q?Ie5Qp-k<&K8@V9c_@\"\r9Z9U>P2!:F']fcO<#G+II8M-LD(b4I*HF2hpm\fIN)'K^>"qjc;/@@b_<[$1dM([9@/!Y!`2!/`?0/A%^oH'd_)G/9!\dg>77r*r;^[DbJR,bBjTMJOD*7]hp8iDA"l&';A:tjr4ppGk[+6N#r>g?)P/C@,#;9RAEOB9h\TM*)f:Dki*ki<Yr'n6DPBS+3&%//H4gpo'N.4%Ac1:]QAS'GF#<]LD1IAo[^pB5/1cTtW&KR;*bZ@i->+Q><RC&_JfYU;oRtubXRk??_h2pF9GZYnVCgUZc,:r]iCdRnr,oBJ/(rKE\;q@%dPlbOU@j.@F5s*FfH.VJ=eYh"n,DtSb0]m%>/@)X=Fu?Dn:Z[sA8>RNbbM'V\e,(N/KP8bhJ(^mk,j"Z(,8d[Tlj!<u@C^C0b%^1;*^<P`lBmF.uHYQai2$Y48j27c'1O$_0tdud7G(_.$?Ub3KjRMOj%#XI17>EU^FubX5r#H_O(mG:-1n/':l3r^`rtAG-B%#%'shtk,9nkqC?`HZ,GXpN_R5Y=]OFP:mJ6^E]2l4'@F1:")aYJQqBBta:=sB8VhiF+;>+fH544eiPfRrM1*dk9_</iWGN9[n/Pt\Rh;Dn`kE2EG@INja1p:9H\Zh9DZSu+E/)B@IB9_%ql'dlMfDp2;PY<_b!+0;?Gf4lVA29jZEQi?fd1=$.4i]:g05q1l7E)/1St7G=+bd]c=!cd=qe'cSh8EWqJF7:7Qc@MsB;eDDao#3a4V!(FPTCmiuP+ItsIW!#TA2krC:0%CR/Hm;*pFf$ZP9e[k,'1"Wk@4mBVB(Y5r=fRN-k84-g8pZCG?8/=@EtffodUCSbm]hPVr"ISY>H*_$Sa/,N54Z[$SThT#2FC&dc?qG@4GYdji.?2iI+aAZhQWqdBrY6dq'_&77+=NP!dliPGE)Ar4bGBDMU=JMs%jr<:@m1@5OSb$b7Ig5m$MW?Cn69:@;(Fh'*Ilp`5"e$!Nqn5?qRX&T^"_g,gfb2U8njX'[)G=YY9.D*$@2R\"3mb]_Ta39`F^)MDcJWU7cR[q*$2=7h*JkQ3;RsK,O9.E=51.OG_7q<F>M7KBR=%7W$E4[OE]ngSj"#`<5Xm\Fbah1?#CHMK"k><N-e&.`,F(^`TLPRE2d16<'eR9=#4#H#\;\T+iQ8!1F/0X)>1HmnEB*8lINPSZj`4k_p.R)TCM6cD#.l+R%@RS:j^O#gfpWWW>2[(o%r"6=CjV/44HjR_$;tkuu\G-3DI/DI`lgI!1j5BW#qON0_=lS+NVIXqe(o'N-B7P#MOmt,5lOG\p_Qdkd8">\e*$ub!^nR2!JTd_3!k;&=;TbIqIaC%[.k9""hETp5r9Se;s.cV&c?4(DR<7E8Ib+H_2@!?E9jUJb%1hN2:_f)#XscSNRdXVp:lLsNH4>C7Sa0k>dW6L:q+RQ/\A#NVQ)jJ#dFD7_S/N1n>Ms#Hl[YKNsAA>JW\Nc=7e-%Z#*'Psb`t?!i-?kuTKtV=_$AQU*2IGVWD_</lVrIRM$rWnuA&"PC?<MYE$Mm0T,&?,Apk8R*WqE^u)=l$'E4EdNI8\P'$<CS"<h")fB2<bof?5$Wa(In"0YV*7+ui?$9eDI&)jb"sH5V=Y5l*=r;n&CsSqha'd>dV$V'aLs,(73/S+70-%,ZT>RXWG_^H,@%NI+t*8P\t.nn7G]S>R(']n?_kiK^jp1MiKpbs]"NIn*EWqta2SOCst53$\pMUHnkd4+#ep$UZtM)fD?Y$#DgTknXu(fhqiN_C8>I-k4(1^q]07fl%V8Sc)m0BBGNX3?H"agAp<'Dd)H?FHH+o_TL/Lk1q[Gp@2"_p@Ke2*Zqg^T)P_E\a!7eQb.s32EH8:+m^p9t<Ef.X5)5eY[HLP+1\TTpV%*FDa>jo!V;b2D#*Eh#"HjMbZTdH)6LLbS>#p2@L%h))>pW[toj<`FXiTi$Ciu[F%<;j(@)]%@)FHkn%:)QLq`PNmMG*!>>oaG><Bth+lu&C9E=o-V[Poi&qpuSle1!nOnbOWg9G$%knlFrm>L%Ip"<0DeO"9gOHTqX2#R;[mdWUSl,#1EH*m\dtWNiC0hct<,'b11&M;P1`9d"q3lra7i,'NJO)Cr7aa.o3s$47Wh.7rh>q;e%Q3hXcIW&mLBm.W%5>8)FO*s=rKSW]NT?anA4km<7+r:L1PjJ#6glumYLDBJI--HC9K2?t#dfI*W[J6BNmXH1:>M3E&>Lul8T1"$$_RQNBm&^meNGmr4JrrP-O]pd36=sDPk"c\AEG6VZdbqCPUGtn;q&4*"YsI;W]>`?p?5ZJOF8\WS#YgO<L$:pL'W*]f:bY@-i1LU/Cc515'Zt'0k@u4<OWm,o'8=uL:_5-aEq.TJ'5)!ha-Xk#i7:_2PiYlkHNHg9g>12'+5BX.)(+XO,n`o"578XZ")0Ag2OktM\NLi.,<'Cc*"MF&,'Z0Gqqte2I&Ug]ZAZ_S[:_od^+r5i^*[#[$lcjf^jp,drCI3^N(p$N,8q)Lj\']gN@l/ogCDPr1-KbP3(N8fZ.,fQ=%.'9_$E'O.pfFpN)fEg+5ZOZ@*N94)Ejj.5<.TNi/MmYu088><87A>J*!6,+V4U,fuOO_nIH$8Eo[X;QY/MT:W1JAp'W\>(qSF-sUc*N)[WY,"qfDA'tb-/hmFA`ISc7a'`f(k_PiM6T/(JGUhOO#*#.cf=p^3S$C)HD]O6=5hfS2P6^UW"mQmJ^Xff^"9CEpNEu:q^3h,6_o^8]!UAYVLo8^M&2ZhR1QncuK_4+4'/L*'5sDkg6CeF`[$cKhmEs!`agaEY]h`75"96?1Oc$[M(_I%S+%sBu>6d3!cZJ?\HYBY8L>J*_J$AAW[X=o</Whr+'#Dr2T9Sfpfo7%uA!L'sl?-2CJf?C+/%Y,>ZG&TOB6uaDWnue(Zde!/fGuS'=ao`0ChGa$Q#^9ZEqN_Rkcj<aKg1;aYc+gVaJ.ij&F6\[83c(>Sir2^A^du('962p7Hg180]>U%\h0p=/"_=am#s;g/ibm+)it<_[fIlMf;Wn/5H'F%%/PSesH7K/fQRjC*@AC0_)OI6eNLIcQ64])[Hk)-^:\840Qg2b'K90:!;?YN2]9OG_+1e4[_A`2BdQ>9;p/P[l5]]DrKju4%pS!_m;U;Rmc#C%PUK)s#WVBmGc9H#$Q2::b<\W=QYRsBcK0>cDq)lAa!oq4T95.-7W?/"i6[$Mc4O?@m!?H7kfM`\>c*XcVuM$F!"5c/2g[qK7<n7Jda&CbJZ\#FGG[qQ5H03!^2/ak<S$oCsqILiD?W!00*XAYV3K[<RcnBLqpHeH&(\/UJAtndSu$!5I!8X$@%:.1!arIPl.U?&=d[`$^5tqD`fa"Xi]-?M\ZsboI_'W@.PXZdkPIF%_*2dklVXiHhO(N-DjPa,8?CVf\[b!!]?b6`*X^r+*&$UD>"+uoWBq+a<9a.Rh1*qEA.Y5cSmn'.Di@a*ge"*/k"CJ#ctri$,aojDI:!pn"AUFT$s*&UD*XA.Flh$UWrDiX$K#pHF4=)03>8J!c3\1!5d7`n*j9,08P>2!c<%'a=/AZQ)VqO/*s>rXMT$,GL]DJ`7IF'AQ(DcY2#cjn>ffP\AD*^nYK6M'&bW<(H:e5oO%K"#4FR:?MVkNA*:CtL(B0F"V,=4:D#%$--bb:gnT67k26i+Tpf=gbZAjPCH_i$8(N://63@@`!5p`?nC4kZR@+kj!/,OdO-j9u#RB,h6F!!s!23eY>22eJ"]8-ed0?5QDeaR0=apf9>,7A4hq$J!7uIOkgDMnI3$Ap9?W1/Ql]lE[!p><NK(D5PibZG]GQ-&-F[kfD1BfJ:mQ,cMA;$:BFUXF6$r4sdbW[YCe_X8d@H\8Pj96?:%`jsDo^nc`jfJ4I9?N*Kkj-aZ.*atWD9UPN:HmShrXrt^:_4\^GM@glC`Z),Dt1G\?D3tHN.7fh.C\O3oe&B7=a%)'"]%XZ:a';M=j2P29AZr_bJl\alFo.,NYW8-s&2-WA\nf9)mb'mO8H[\Zo]^C;[4)8\t:75S^D^4-c?i<X/0E]$9XSEY@(AdP[?p1:J">1&lNALdVHR(^3Eg0'LObIA9XEH4g!-*b<A5R;CWHB.sp#7d!=4'hR*Qipu-/f'i@C(iJ^FF!dB#2[U]-[3e*f/=(r[ejW'W'JrTOJ-I5%lKDV\A"M7=><,FX8$<aGL]TX*C`:!\X.KWi.\<r(oY8SguA;qn`72-_[9mGU/IUR4XhWT@bM?oUV'#GlbK1`W,f3&nd@!YqeerP<@e8FCj;-Ur/_ds^+,1nGbTu+Z8A&&iCar-)G&M?k=KpNk"n@G-liUe<jX'&"1%:XD33n6Np[^Wpuqq-3l9j9Wm!@3A(-SLOo0&RWEV"+ipD@G:0E6H=\&eA@iaeD*9q/+S"#0%6EiO+YufrOn^*c33-JMrY-X0F.XOJd!A$u=$;(hn:g%Ip)g#,ZSH%\U;*nM4XB2i+MY*3$I_FW4p_\a4uW(1F80hh&m\7Y%n.Pt\*oA"SX3pe\7d+[d&^kR4Cpms3U(g-d=:4qAOo]Is7<++2NqQ[J)YK`h(L/9X;B!WD?'[buBs51YISc]MHO(otkUItp))/#BC-<+iKaq:NXMN[/5N4*hl:\M*6'LX!&LVG/GFe&r/;g=8mITH%Oiru?YqI<Z;b?n@t5/#5gAlFAbho'^JhF&glnn4_CBr"pt.F?<Mh-2]ALs::$JsU*?W!]n^ec`B9_"XF@&s")n)H=&5:+/k$ID#;D(RN4t\S>:g^b[`rQ=mfg@HZON&T+F:\!'&Kr:\Z>^nBN8EPO]]GQM2/Y:.V:O5),u[],(ndp3/\`&:G_Q@E)K<II<t*7B5_?[Jb5)mAM5,#f=8ffDgBC``MabE6VT*H*;s;L4eu*[0<F9md6\^(s5@E_\5LNm3.QWFRB4X3!%<H)94B\Eg1W[,gmu^Td?tY:I?\3jY#u&oY;RhY8-q/7J@hc^(g#O9u3.E&$T7QVinNro;+<BkkIYZW%ETR`o<aQ5DqIe-YU/WBqD?H^nU*3Hb*Q$F0=2'BcEJ],'ajsoi<f8%l+$,`FKUH?+.Po/?pU'0G<9\?k'=NXLlr#S-47"k]BeO3^SW..m&R9H'bLRfQB.GY>*:q=AhV5CC0AJoq6@R#Y30ZK>k_taS2Z1nTJ&L,oj`s.ga4l9B"7d]Gfthe*?UW:,S0-)5PZJZ4usU2HF&6WkR4([A;16l[[.O@q6;a%LHL338ZT#E'`e:@F%u=0HceOq%Fj5SGQYa[-.@\bjp95>?G#TPIP\,,8ENd9Uj#SHsc_ph-BL^fRf<:OCnV6;/f&7g')oR(o,1T?V+jI^\c%M`+O?@0(qS?%#Cf146=f7<k_-`AR-*l,aO40BPs'.E,PA:)Z&Bk'X7d6VTb?Gc]/A[X;Y-n):gXE!>q'EM#Vcr>YXb0.%72&d8,&bB#[GabLdfIj\Ao`a8Y[\%UGA\[3?d31NUepN?36CciMrgQ.KSK8Fkqt0I7'/cl6jhn-5dY\u6W_\,Lsm\FG4r\<'N6,<X&)X!IYZ`FX`CiJEoblhp89=*?J@\n:nPSSF7<gC&_Eo#g`Co5qrF=[3,&H28dK!mSJ-ZJ[<:$N\6UAEfT/^l\&3c!aVM,B_AhkJ/pC:a35!.>S`_KZHHWVpHN8p5uOsZ+3LTbgu=54MnI=&9#(If)e*P_<E4;MHF>BQAHi]dB'Eg6"sVqfM'.BgB#*5W=tA%(YbC'>m\IZ(RR+8OB9QcM2l,?Qu_Q>sYVc4^mSE+kN&u62j,.:1FPJ:a+UP?fHR?tLQEJd.N/S99RB*MNuQJ:MFq7@MlF:[8q+L7]A+=Um@e6@\oD>S&L`G!odb(#c-S;1bA/m:gB9.g\k@l0ko%g'=QbJn!V^05V+rM#-VE4:D2#S=_44nC`oJ8p7$t]>=2aNeiQPL!V6[3HQf\YaPoAs%^2#5I%&>:V-[u&l;-]<droP2H:*fbTL5"ao\?>Y<j.AfBsKD:NO+IIp(AFJ;HD/<#mrk])GlB(nf*qGs!uI?qE95'Y]fM1`h%,3`9X-l7?6sflCE#U0c.ETTdU"ShM]hEsjF=`k0@S">B@Gc;A*F0pWG2J*!I#.P8JEO"QC;AfO#@@b(X8Yf9>B"duD*h^cl80EH/;hD-LKEYkaF\@>j3pPHW=1*ObU7WT'rMLZl3H[ot61$ANIaK240&;feb%:[-9A`*U@29b$'rO+jD,^LCi/j?\_88OlB=9R1L5rY1Gu$nG"iB*_hEQWB:`J#0_IVJP4g1+DAsS[ETj&Xj&pE4'2PE<%K_=,imFs*oG/f,tXZ*8ca;-`09J#Zg_f!J'#u`fZRdDF6;m@Go-^(M$htJDMm;*Y01bR#C4BGo7)oDh^5KkCE0S9)4Nd,\\74/:!BZ3qV/;A;kc'M=K(>L9Ni&K[;,/n+0seVGO?(-Xt9G[a3Ih7'Sbos=OQm0#X=iVTr"ZZPEY*=<";BQmpE!_hAim<%/u9BKuY9S<;W1d@n`.WE]M:EJtNLT8?gTP&sn7d!)PFJ[g>H7F]SBlmoeV9X<s36RIKSpef7?lOV]uNREn2<%gKNSH^Ec<ps8rl1!%t57nB@MMN3pkf<JR56?YFgZ5;Y.dQTY1\kH-X:GOir:iu57C6F9P4f\K/a2.t%".L!+_@AaoMh9:]Jj"7-:TtNR'@lkL^m2ap$UsU[H4Ms9EKhgnh$fG\Np9=3'91m<A;@M3n&Zk/5X+"b%XQH=VqRN%d8ftJ82J;!3(c4scCoNFT9Nn[VES@KgWXP_4hk:ha"2&jL;fW"!cL'eZ0K,n&?45hMTnI@K-MeunOSiA2"LT_B8(<LC:&Ec^uJ"WdCC5m([C$KJrZn?8:%9,a\TgASDrC!1pHqNhR[%^HaFE+a,qA1c*?5@mY/VC/Wpd]IE,BurDSF9L7,X9=_S^JYoWu$`6M@i?/\++[OqqR\=9[!?/N'9JR`LB"Op)nLMLTVbfETC1Um@5V`J1R<H7's<@MQ3^q'T(2aA`dF/;'&F7+Ofof"+QledMU/&%imp:ih+f-n`b:k*"@%b?M#^1o&1!<Z2pk?>.N@EkE-)NCTFpf4ZLm<pNo[B--=bUGgf/16r[-!<2I]jWg%R-h287A>g?%ceDuY.l,#0'7kKbSp[f\[AkB7YYQW5Z4DMS$u@^CDgtif:<Ae^d,SRcR4"cP6KD&.6faW)-WS4OQnWZc*Y4.o_&P[?d;#/%L9oMXX#eMX&Q\4SEk[4p6;0#@TW@bk34hs)aMbqN@15$;fORh:p`<?0jCREAu"A-bE8_i8M8U4)M_-c`72+OGds!.11`uB6e,^$(^<E4!7#RjlrkA5^R/WCiUt@UuA?n&]:`i(?mtqhuj&e\3?6^RK!c5niO:"`+OL/!ACeJJ!kfMd@>:a^ZUMdtf+I"#W1t<[f.B40,!B@)&d@RcDIV:R[Kgc'T8Xq2Gp2EDLY-KME_\Qmi+]F%Z0+]=/H1anpjJ`423uY9nZPf>[MgHC:b?(4,#SF;GgNQt4^d7(h0.iunAM'i=79sX,iZ.SMSDt)1o'>&oc_+mEJsPaAtV;T>$.p?Q?4do^/bfpD^V?g9u<Zn>dEBp)$3'9Ra'<CAQbi_#VuF*n_qkaX*]W*g5W#V<Y4#G@1Il#Vh=M`@Em>mc!>P/+eF9ATXl5N![5\'_sW[m$+pTPq-WD!ac?9K%#1M:l>$lV#FM",srOMfO7;gh0:XX&H-$Sk,S:(-f=.DOj(n9e5m8sugnFN/j)1/:g*h+!!)*[&\@/3b!I@-^\>oj)O5>U"?t5M!<]Ds7)53IXH`)C&fnc4<MglMH;h?ahA'enk"1InfCV"/m&<5ACSnXiJ4kIcO>`+)b2*e[6+WYl<]=mm_.Jn.Q1J[Ir;..<MF0[7'8V"Re4a\Gc_pf>Xa7j6,r#b/(dTTZW\<)t,"pc$5*$&brSeo'PKNemo<*>7,0rl4)nGQaId"A?/$cD&`:mO;F@M\tEW6"B_ZN]>6'+d)T\:&p'iC7,cN0Ig=(A$)$qp8e1rI+Jo'`RVMi*eNF7\mLYm?/"5B:0"S@)^l#.j1s^,J&(5I>$A?7Yi%iocCCm9M'1;)K/%0I?&R_TV;&18nnM=l5ZE,IW/I6XtWot%HV(,2\_S.70mkqF)eF,j33UW?7sg=/9UhXo*JfqNOEJYd^-RaJJ^FXS9-dc)BD+D06!6JPi6`)LY`icn>o]KL5,ZCo'cs5\bmrDmF!Re8ph[rlF8$-9[4QSa6s7[2jV3HTk'WBkIbNb$[1'VL^V31.]0Q?63,!lhD':']8%6"&lZf\V'$C5C*+*U"(P-+/$U10r5sT-O[6$?#HOo-Dc4oFp56:tJC'Ob8]"pqq>k+U<t6Oh,Keug(VkrVhd.4ae5EDF'VI(-s]jMN<u+9>^nUq5iip<%)F!rIEC^MQQ@=^TE#M9\8u-d?_3+E2`65>(YpbKW=cTT>H`,"4CSMl<M&>,lkC5mSOC(FF&lVnjiCjHo<8gQ<*OBUZb0@o5Bk6-30o8F]Zt.<Z^c4kep<OuTNttYu.6#$ES^S`1D[)ehju-\j.^of*WSZTU_cATU_#I;4e/gD3lXj`(7TLb,X?SNB[%h=h`^tZm3T!L?C?4TAgZ,88]j^pBlmk\>"BJgBYo#<=s#O7J,i-_s;>\7riF>]tll-@Be;/6hCPI4r3-=c,S>q*l?;mh`?m,5"Xkff82XkR@m8>n&:Mg\/Y$;])d4psL-bIKAQE!!nM@DL[ZjQ-^f`@YXd:mG-9UTZlb](Cad&u[WQ@,f7#.W0'Zbak&g3<WY?sRqrVK7a#*fZe)OL?<()cOY;lpXhrh?+)m_<KiD9A`6^*]c\&DD.$X@%`4LsD19pWK/UcrrW5R\&B5M"%A]F-3QTOJM&P(g%^PVQdtH+ejBi55X;hL7:cVtSraI%"+j4jb$B/7'46F(OYb1n^7*eJ@4\<'PC4/<PsgVY>C<.<PX%p=S!ZEdj$SEhN#C&AmbX9!<t#kF-h/tV@4SjtS59W8RsD>72L%s[nejC>___h#,28!8dBg&1d9L(%]k1\N20pXWW4ZOQI9*2kHe]MPn_fI67$Do%Q_=)K`_]I]'k`Yi%Yj:ZIC/Pln'9A*SCcCdeaGp8`s&\J_tc,QgZ@"D&_X6%(4KaNGCH87@#aPiYsZtGIgCsS*rR2dXAY#pnRFP[8"\[UZC4]n(74+HWVX[Tu)RCWdAJ/fOM#+$3!7*aHK#mf*A2!@_Zp^'X,i3c*Q2kNVh!Q:mEDo-^/Rgf0ujiAE+P3PR,:6o3Qb=bJJt<+OY@IdYI03UqFN;5n;#_Aa:<-Zg;c`@a<:\c+D@(f@E5)#9(1GVbe7o-55$eJBY\ECBaM48-?NRE)H-N.1_9Oo+$&1A(r[M:A8Pskjt8])\*6'TbMo3N4![/BC94n&heuf'5go#loBKGN<fDA'X1T%$V1QG<p5#D?iKT+,L0*G9/ZA&M)HQHo,@J%hp6(IUIg_1q#2)T/5ra@LG$)Vb#JIrMXH`8:DH*^dJ,17\*Hd,p[pp*=G.K[e#E'[o*BMZI&o45hL9ojN3SN[ckpkn$YnPY^"BI%Q01DfRShuR;T""=dW9-hKp'G$'(1]8Q!gomFZBLuCD1rFi#Zg8]F'`."HN_JDGE^McQ;Q(N@?94&F34o+&4VPQ]+A.K]&UKdV="mZb\7=liQTI[(qKD,5S]ko_$Lk7Z]O@Q+dAjKVZVk//TSNW04;'93dc-)29M'8(YZoM^sslluMn)RQ]*DP*A9"3nq\iT%A;Z+VIB=o%or&QIIb`oIo[6tuduR\f_ikS/KGZr^KWcHXa'/EduQd/0e\`pZLId#T<RQHpJE:;'Ht=&nPld9384s6e`!1=bX;,,OC?d2ohbsOO"3Xp(+?])A!J$8TgCsKNlCXsaT^CId*J_hEC@Wj?-7O!&+S4Cr2VSp[p?%^WjAcb+Z*jMu%k43%Vr,HMdBAKq2re\^>i7bb0,N`7/nQkn#\Uq"-t(\eRUsToT/HIOOCbW1M/pY*O]b0dr2"Ye/HtmE2'b%P_&VUg<R$B%gp^FJX-V>`n5]B'NXoE?j-$AI[0KG.jS_a.>=b7.HGf;`a:u,HRhW,2L)#gp'mtDg8m5[WG$5Lp-A#'sX-B7FY-02Nc!(.7Ju0AR,ku/k).q(_EjA+8>Gh;/Ihc2uAU'pli!+jZ@=^aDgVb.06oY"BWAhks&R/]1?,[E0*!]iJP7I-L=MXlF'Apa%V1hVJN)<hMCccN+Cf0Oq6;@^gc_<BpQ4B*1[&.Br72[%\N8r"^?@h-bbWTdO':NP5-pAr7o;Of/)TRoopGWsHt?O*3P_`o'r5Y7pdW=GP$!:AF.M:"k,a[NIT-*!^(u+b1+u#leoc2#(r[n:J-!^%/*2#4&[d+:q(qD\e4*/&]H?/!!a=I_gfC.UmJL0r:APaR]7Xm7*S?FasH;iIXC$%r>RP0qY)RS2F:[QfVN.Wcn\3m!Z7qL'?Ch@Nq(;u+'&5Bc.WtUG.\u$mE.)G^*j>rn'AsbV8lZN#I8%=??BR0-i:dsAF-)]W9bESm-'!OAe>c044Uf#s1B4JI+V.:\ISdf-74^AA-LE65]<f.E<iq))dlA_5%]f96BuSa0`cZ0W(!"<:?J\u!@m*pb2/uOfIlCuEs;OuEF=rg@pU);]=ha[gh\Q]F3nV,")P,JuKAUk\Y;Kpm\iULej;Oh^_$C5-F2%BY5kUV_17Tt9#F0+.c?m_EM)uOjdd9]OWYDa64>n9b]n(b2V)Y-X%[S+2hJ),)_]M6BO!=*S.'t7Ifm,[t#;%V!bL0TR:Rh:kEElM,S`C@RR.-M0B+6WtrgrbO4h[(-#JB4lLT/W_qcil)1*5!@FbTG)g'4M>WZhX.e&NK+Ogl<Mr0<&*$0!V`$/rAeT/'<hX&CgP]0c<"dKD;ih5Q#ij/!^_il.#&DqN9Op'q^"r+b,`+@TW5!YUt"hohmOL>dHJbeDQ8=d"e>DEF(ip1U0JB2"?&Q*6a&#l]?'R;8=J$BF,&d&>2bb;MW]!JhYY4'ScoLq+m`P=_25<ceq!Srd'HAL<:Yo^0s1'/-h<bOmKWA`(`*7dTOae)tOhj>CUB.Fnpu=k;,8YdtX=V6M0NWNK.Z^J2gM&[J.Mc#1l&]S3c79<ljT81q++2`W_Qo+Ol$WgRH!qFu/"J,4qE(l4h$-QL33WbSLCVKNE$ZIj+=C-W%fY`4sU_O?rn7nNVV1n5S0P>:_#ZMj_Vs_E:4;=BVrLad_n#MI4r'0%m`0Sr5"+/,uI%L!.`\l2Wi][Q$>&=/_7icsocHr$t0,6HZJA6#O7:gK8<IRbI/32a30k6+[KD=]Y&a-CSG`QU4rOuo0"X)X&=2r^)WcUB$B4?E<nk'sfOJ\QQ[S&p\==CV`7n1SA-d.=TF/^%pn%Y'E;3][L(g6gNL.@TL^bK,#4Oc@9s;'L'8p:A7Dq!TrEH't,pG(qAl:J8,fq5gPC,-!52B!6PDZ[;7t^+0bujg]rV'-:bd+*'gY(WM9\a1S+1Q_o.Z?\p*ZSiZOJ1lf*"*"QcI8(K`>uIM2/d9oO/C+l#duY[Q"e6d9VJM2M'af5C6?H9rTTid@LXPI8l`7kYoXX.8t2mo5ZiW$.%+[dZsA_du6a,U#\q@%tRXL@u7:Z&TsGUU#/uAQ-;BKIWa?5S0%[QeC(4#jpmV%$a6(;PP(9-pHG"5KHb$IXa<8gP<+kUA5+117JsMOX'Oo@F&dkpJg5/dT&/h:T9nGH?ecs-*hRsWCU$K6M^:c^f)6oJ\m_AdHRR(9MXsR\q8+aAfXRHmL[nV==SssaDU,grje_)HXHeEl@8/+`@dsXV>s[.L**9;A#dI;6`$qBV^4(!@HV"VLb:\a"B(1X)Gq2:.4qKG%g>MJ$Hq)_i20*]?ABt*UqmG<kS?'%$#EmjTf_d2obLdW?V#s2\T`=1Q$GpRCMLhH*?'#+I-2%9\@q4OaE`kiWjOf`7a.=P5Wro7-Oj[\T\p0"6e-bd9K&_8)ccpQd_%TTcUqQuAEU,;UGFETg[6AHUI.WQ]0)]:b19@A#^#dp)\H?a28&f>oFcul2ZOarVJE0Iq.KPfRor\ZPH']ei=-SRK2,R8T?-IfRcamoqjUd.?HeHh\7&#TF_X,'@V641aE_&8mkLSDkag[\mfG.5Lp_i&B_;6>hR_"[a8'Kb$3gRfMtt"&aXiD;_@flL@Kc,X'>j'BUTFqcp8b;j`Ul&b6Kf68MDosSqA_!u+?Dq(>6sA")5@QO%O]nMH4%u.K_#9(+p[9e1F$c"=\a\"!qt'+NHnN_psm0$X/(nc[$l^D#"4ZFGi_[`%K0L;U(;D9%`ArH).lNa*:.baAj*qs-[HsI83:a!$T`T2*j'bpb$SaLTLQcn@MF\g$H3sOE2%JccY9FA3-kXGkNI40sT:Tp/GP=i]Da=IrD+28;,$4M&.#=5]kZ+?T6b38GfeMj)ce]ehFQClKs/4`"@s"O'/-5f'aB'?fEofRPX;N=E#dFTedN!PGMMI9g(-W/H_6$Vt>FXeRdP!-P0')J.du%c0*&P<%JVL$JMSu97ZnnJDYgkE&#s&:#7\n^e^fcqDjXI'5s?fd@AXM&"]'q!?A+^hj)3BSS4?A8+['NBFM/i.>B/`>$,o4^H0n5]-_2P&<qtgpG/uW3:M89o_:\NSDJ(OJ,-Y#N7%%,HMY$#%fmGa/IlS/u:T`-(G3u;]s)hWN]<D^ql2.EH8Htm2a,/1sUD--/d,0WP`)Z?I/1J-*KGjN.,.4#3X7ZPQrZ@G%ch;r&)nG%scMg:D2,b@T]>sjM3J+7DNH>b21bVmmKPss0=\Xh4Z`HH(W4ni\>\qYT;fD!$TrN%;WbqeS'5YuIJFobuQss'rfDS!%0i&pDH'D;r?0oCia!`SNo9)5^=./l^K.&hRTdk;jm=BH3P_[:G[A]grY?I"gd:.rBl7"jKM)J,r\9RqS.`)IpDEe^Bb-QD8SH5BCESlVr$foI_,Or\P/*PZEj+]0*!j^Fi?KDG'I`lp3)!p?X/KKP=QWOAJDRe&iQh::N^3CjBVJtd+QbhUH6gW<,L`mqIQuN+T9m:\OC0i:$hm*N%U)(cd<LqEO8Rino(Ar`soW=9@t$aXBXKE6</SYL')#Ai<5Qe3dTNr!kU2m20t0;bsduLsO'E[*Z`IJ,GZ,[=9>`5L!&&@H,d*!a,)&#4n::oGKh,t9;U2UI01TW\+p\OQPLPj@!mkcb/4PX[VTa$oBFH8k\;oS?!!SCrC00%=M<2$pV2]m2,80^Zmd!i1?l!tF(7<V/GS?k1Qi9,f8snB5#2lQW`G.tNn*'agRILV^:sL(eeRW-;agdS$/jcssAgY*]_$%dM!2bWAaaaq12ZrVp*DCW%ZJIJ=X>+P$C_]jarB5j3!89$X\jJiiW\VRm+=E%PL];-b'3Wtm^2$df=TLR#P$r@K1!1-&'/-;HZk3+X.l/`eYGV[*\V7F"%epT%H;GA$NE*^9];mpKs[S$b0Q?*3aSWClRWa^&asWOiLj6]>YNZp?%]=AXg'q7+.^Z&WRI+."b/kiK&c;%]*Z]t.=\7Mk=>]'5`*m6u,>JE<O4fj;!LGjjIJmJa#V*Y.O`b$:,We#fQ']>pI4M1s/[Pl6];3:MBn1a!Mei&kQY^'=^VY19Djs<`X/4HtDVd*1C'#aTfFJ8LPB'_.FX=nPF.YSt\oa/3ukS[VFf[a[7%UKWB=h\V/:BS[:CVjX^E@aFqC1tN9fDQ!dlf7lc!Jn=C1f\dnUj^VDbW]i5n+Z"KXFa!k'=K2M3.h<4IiU4J#Xn)P@WIpn[)0fW(Oml*t%u]#:<@2sSb]._CkN\dmmY:4=IO8PbRa]*H?k&RaijNXZUS'Jo5pEkB8&k<;^3p;3Q>'1FdGqed`3>lMjPfE+e$,FA$@!/R(.h'WtkT2tmW$HruMP5N.$:JQtpM;DIcpi3?1]1P/(%RFfu;!UG%#hjgb&[%2r2%.,()\-&O:gN7)P.)4(erfI&fQ6;"<ou:NXa#qHkQZa*7-+u-t477%ahpE`4nhGPfKj1DZ-eISpCUPH<!QNn("RSdUM"?O-R?:-,\ZGt/+Se72dc.[l[X`H"NQ;$)4c-UQo;,/;prHu\s0#GlBF8r?:hn($j<JU1o/22.1nImNZ,jh<1*<D\?,YnO^XVh$,5oj/r&<Y=#lcN_Q>2VXD;7G+)1DQAP57MGX-Q1%#mpBp!Jc=8o9B'`>Xs(:OC2A*/9q](:HOTk!tSV^REj[W9AeuL\fM%qIUR]8^2SpKY4jAd7[bKR9-@1N!m2dYl[4>S\A`=_mA6p9V>A<H)_Jtab#K"-rr8k4K<:eQ=L!MTnr>]'esE?epnRa\[&"*Wk^Xt;@2Si"<sIuP;sn;P)ghil?(3JYkm#QF0Ro89'/COJqEIR--;1Dq5c.q0RE]Rd;U0NV:&[=,$4$Y64U:8(o6bt6>2B"'s!+LbFARA.i[P/3EAj,+I<C&]?("m7NA]RoL!im3jjMt+W-ojZZ_hNt_8(D.KfAAK>MJ$rb@E-\=u$P0A/DHIeqcTqYmbkDq&Vm$CGnMRmlK9PeUdZQ7Ea!%02BN*DMO3?lHeK/ArC-(/b*u8hn5G^BDm1]]/SaAs6tHg0$GT:,0eM1[Jt)j,NT\_HVlS=-_s8q`X&5u%1n7lbu=SHh-n=Pse*FDk.1b9]nN(jX99%m.'Qm2O<S?t_>#475obH"3ofA<I:%sD8,AXTE(,>B,PL+Q$p]),2BX`HA"X55"j`1U?,'NPnb<O.a6T`ep:.O1K<h!9RE352sV9_2JbX@YI9iGP$9-/bf/;$mY3\`'\7A5ef`6kk/!7DidU\m==Gf3t#.rs`I9BQ:ejd@B*_.mnZI-90#ltl:m$c<ru0pPVLgH*EBc!/lD`k%U=7o..:cp18MjHdd;E_)#a&Pb?H=.dn1humj-@K$K?d:n%eA9c"LQ3!rb$s'/-0cZ]sp`ZY#Mk+!O@.%Q_0l4L/=XbG\+V\)SdS!'7EjXnbU!^SGObr8TIO#eM;r,NT<\jq"Ci%/L/dNkT&ho':sE/@6cs0J%0h3]p%h5f0HYo69,KddQ0@/>l/Ur"8":I8bP6l^K;4o^D_b]NaB2I>)N3pXN:Ic,,XlSU]rS:*G`<fnggkjApBS3c[>hI&f@e0D-9M';NL?eT.o(6M_Fb^Eii**g(,&K4Fd1!IE6fd]!hD&Nq8:;_sGP%i&>mZ]r"q,.Lb1f.69X](07OHo(Y3(/23Z9TRlI_[*H-Gjp`DE>`V02FV.jNmbob4/*EslX-jb6(<Bp:b&d#W0!PctSnNJG',S.m:5(Ul?Mbfl+D:#PkR0a\Old;r/a-(c@K#mFBEoR*0KF'L58+mR<QY%d*fPbS4,+h1qW2FYlYZZA3@[aqeaEHJs<3lgsShY%2IS4NXctJ@.)jPNU+CT]%lW_lagRo#m"lpC?q16n-X&2-.Y&K8JKq-m\K[q.cQ.a;6'/i:^@>[jcTehARN"oc#TTh@_S(tpOnToDLnQC*,6M_7c32-<Bba"L"KX9r*`kj(niB_nkA/F=JS6%'>RZ@^W7R9KUjt=CN;V@tA?8ugQ+1@51!Ror5*J:qB6hc74[khG(-#<(-jt,t)5QBs9.sq:=,0?Kc?+hk7ZtZcISX7[Q:p7%o,ZL=tH^hB32^5c[T@;?"N(FPa]*$Ts*Ut6(Cls8Ca;%?6*2,Ojbu%N[_BP]h+W7R*8GRstE/C0EL@;'f7SQ:&n70Wt1#<2gBtd=dP2kQ0Gb2nMce=k;9sKCs%k$aWKYo,"k*Up%V(pALXMe1g=UGo[d%_s%-EBI)kXriA\Nr+*TOp=[Q0NcT$i*gsBMoA7Js<JWfN:#$REOqVlSdU"Cfhjo9C(VaE_]1"^:;Q\P6^r.D)<lE'f4AXi`7"`:(g)ZH_/i#RDAG#IUq?%aO$=+<ND.!b#>"0f-tIa>^1+UCT`rhIEn-/FK$bLjKl=:RDp<N9?CpPOg.J%=-lCh9LqZQS9%]O&O3nO2;E@$M1Lbm&D3@`q7)IW7)*c_.R-1kuKJ>qJ2%lALARjPC?6I&bWFO$h6g")#==P#u+(_7fhfl/)$8#_^C'Qbk4H<S=T0Ib!i49>OjXk4QLlTBBk^4Ro,CpLP(65Jh=A9Ud5Xa!g3iqdYmo%#mpGYqM,iRPcIs28]b66m+MI8/?35Q(N6+bU-tGCOs]n?q1Q"W4NA`mrWX2NA:_#r#XLqu[jg=Ph)X8$CS+ol[eW=C;j8HhHh$oF:WBu`h0;G?pX,>I''T4S??\\-Jq\t,IgAq!3ABhpPl)kU4R77%$ss^FMm6XZ3f(d\a,_`4?=J(<n.+PD_r,XgB_ut*0jVbpVB/4dK:rIjN<MIs'bZS>#3*)F!*Rk`,r[:<ep@MIK^#V>RX$-3HP6KCn59$Z\Pt"l2:*.HYg\Bf)qoRd[LV.2'\X<PdfS7j33_;>f()iYt]2(e4?9Q^$.'bp3,[7FEGQo^T6T/e!ZGOGff0:)*hI#b(gZc=PkX#]@[;rh>u0]`#6L77phi+_k:tn!eV_<<38J-H<d^G%I`<8^)E0:p#u(eT;]'ebh[2LKls`gq#s\dhDf/'gGqQCPd&B/LR.1%o!E\qF0%qQR7&(&k\N%NjZO(YjiAT[57\mT7@uJs^7-BJ8@QnPr[*eEC.cD"Y\0^HjY['<LV<JaP@bSZr/R.dg9WrDR_i`u%AWC?J-KAG:Fj=+ru=j1Sufu9l+mpKq[_dNVS&IP63YI,/mX`WLo90p^:<_]p:.)7fV9nP&R-'QKl$d:-77E7<rp;:h=5HZ6_gedk:ijiMe".3-U,2f)uK?IF#3eNqYcZjA+'S?$E[PrMhI263hqS;eYVTU)+e*(\WD\Rq:`l"!r5<+jo$AO7HFfU2Ku`u-YdOh.c9YOqHE<FiQP%M!k4)JYTk_Re9?2Gs#X;#Rpa\2dF0.D:E@-6LlksKGIY^2!6-p^OMhKsc2%ju9jCZ6sS(#[;g';&C#$XqpX,dQ451##]t/``VhgS1cK]$nP^<sp'9/!uIgIS1DdO'@G&.8R[ACbBj$"KUgockq.45K:3_cb4GO4N^5`s;R$eFVJubl5E$GBoS,([g!##V/NYqJg.Hn\5=W^(MMr_)oo!i0$8Uhae7u'[S@HkBi/`>kLhnKpe1Y!BY*noSjL5\,u^];ZuX;u@_!Iq:M2J5)cYbDbVqS.XO]UJ.igIrFsHeJEX]*V>(ob#gY+7T*^ND1-6#)C^s7naQg\BA!T+,J7=GP'sQ(9*B(BgQ9mUsB)ZS#+FH00`AVicpO%EgPR)Y#)_fW;$sOmbrpPk4o3P1.mL*F.DQ0ZbZIWE'jq!OoPNEA?nBWJj"J]4\B,E8+UlnM:<+gVcjY32O[Y%GF$@'.f9#3?r(Zo&Uie]Yd*oA'4ufB.J9%-Ogr#DPRoka;4F]r'Eg,ohs/Y$qq:So3U/*"Me'8m@/Kb);Rgf9ojkkfKjr"HbAGa^?Wfc<mc=;fsE%Nn1MUAbB7=["W_$JD,6p4DN(EI(##^q2FF^Ir'M,ipV@WQFt'Yd]?iJNr!f\4$<Y*[Se`VJFH=]LWJam52V5Ild#`Yg#@7<'>:Np#J'i1JXEs>uiKD-##tSL"0IWrW]4;adoiLYd7Ra8uGecKG]7g[(4L2smGhgS7:T4+VA9oX!jX3&*2I-Dgb4.)ZjW9S\q!&'i&^u>ji:oJ-tQh+[&7$XH\=J6=A:tDJldCPjHJ_AuL?)sCTM"sJ84*HF7)6r2-O;!=KB?=bh1-8.akP7&+:?DB4^`eV`WFq?0(/"$ELg9QsnA1d^]R8C%kda.9A.)4@fE1Ml1^ZM&a=ZQ]ao<ZFP\c4B4<7n@P3kAUW#B:q61b]?^d!g[WW?l*s=s&3Wq1H?i:W1,Pq;mh@G[pKOZVk$9)$JusD1%n%S867#]m[Bap2Il-[_!eh"\-969KNV[10`eKZ-TJHY50G49MYVq\PC8pnskXC0!53REd&Ncr+'_(alm;E<H\k$'EW3ZYdKDSA8h4_tl\nnETX:q+26Mq/!O"aJa5'<0!YjGl1P3PAcZ%Ln\bnjEt:;H.ukFV$2X_IMj\W78P(D75WR4CgIeA#H-hHk#onh]:V.eaTUp<4`s+(pdW/T<rPi'tAX)CS5-Gt>O;TL@rn0I_)=Y+"Veo<`=?bSaZX&KWVhh:7<)]9MSKT:V)T=q-^tWMYtpd=`%;/NVOXi+gRTNUl7sOticU_4b:V$!W=oYg05!H+"7d8unBCa5\.PoXFA$[j=U\FARs:7V]U/h9oWN1p\qoD.e@eW0+9d1qUp"Ss:HiYu,RbZhGr9]A=!B),WrMSW#$HKkiIAB7C.-\lS1%\FH[>4]r8@27J3r<)c@jilIl339JS&a]B:fAU>P?h\k"9."^p[qsY#&cB-*k;b$2.u2K:XYm76jeCFbsk56]keE$kLs9>:F,Ecmd^G'5`Q0j.$@@@Q=iVT6EV\VEr.0Gp,[fU]@lN'*gI?["Ou%[JHK<1EP4Gj;Y:k'U<KZ4FB"p;Bh_A3,7u@iQ='d)b`?_O%"!"Fh4g<(WL/anmf/j^Fj#2CGp"Ipo_kt6_b*N&KO^2'n.]fnBLlmn[5;<?YQ_Hitj[MK5'A>iAAchjaVApZo1OA8Y&CO=;>!Y'!XBVH;^l]dtmAC!B:ZTO!--N!(nqAL?]%!lXXK+tQA9R(B1hM7G(`"!tSqG'1KPHqN[Kf>328X%d4GAeloqVkOoBT@5gO&\;l12GoZ9dZDt5;"t?KE\G*kmkNh7TW.MYQSsprcgH,[,ml!`A9a$%Osu]15C/h8HAI])Gh_#jTF$"\)4TDgp>ofWm>eSB:'9ddXY.,7e6>>i#)i!P^>/&2/Lj[=Q*AE<b5K><k[T2hKTo.#0sp:\V$3?)X"l8su[QV7<P`fqds$rHhmc+_L`f^o2Hp:lK(!g"+FSA_rgrMo8CpkHPCYLn@KWEEk#Y;`?&N&3!Z`Z9576;soc6/bH6R!/DN"iGdi6n0TUcLZSW&;K-OfPoj8\qf^hR$lI$KgH-7_kppU1]@_VlS#Pa?[`!rgA#T/s+`;mul"W,lOfL'&s.2R?E+(:@,?`]#e4GM!*0"#emE2'V,3,hBt4W-l73"E&M/!:JG'2]5+9H]%RY'mLi^u<:GS&Jng91pq.@9Ik]ub#PLIFBB"WF2pC%hQ<dlHl<pFN!dS=9=TMpEaD/4,Mp[69`7gj.mj+W=0$)LQ*St*O2h.FpF0<ogt:uWSbj9!?r3%2+jZ-+Z[T509C5Bs?RJBK;nT%=P3t$<]9`?Q?CY'ZJiL"&6f?C1.!)sb`T#jm!eOhJDUld`Jpo2#8X&t#_8^A9\*S;*Xu/ucJ`eFLcK!&%7DLQDp+5`IQPM)+k8MS_-!UWCj[eh!.U.S3&']O\`$<glf+L7IHDnNZ>fX6PMf7=+C"($\mGQf\$8GkgQS+XbuelW5Dq>B)#t?:$&=:$p?D%O3l.4TfsBl:BSTRc8FSKCTNi?HrUO%n9j^.J[L3-E5RYPt:BRa#P(Lbl"E1Je<h+$:BAGTjQ-biKPbYU<9QI=%_0h#Q2]lnqAdKbK4JK%:Bs_3?!HR#QHbLj=Od,4YkXN\?*5E6mHV/KIHeSLT[Y6Vfest5aP?o5*;c)#AaNNL`uDophu5'I^%=#j,X-@#&fgOf9!9g#Y5B=p32ZuW=T.k^<",Xe%*s9U8XoOb8)(a[XH2fc7VnrqHL8a!bRE*(b,*:q;DZ:=bJmZ/((NLh2ldmBfKGa+%jWL$C_+6Nd3NXD]f$o#]>!*@>J\ose"&U1(WYTu@n:B#L8CQDKdn.RAg0h;lEJ/W94`<M-/Dr1I&+<Cu<rK4p2H@4%-3f=9W+/W;Eof@uD]l`tom9$B-*BXVM^N[L6q&F4$4IHY`D8$76:1Nt#oEVnZnFN*$>M;+@,Wm(7!6T4c`:EFp.S:Ufg\tr1F9W@M4rr(ZVcn+:_#'dNSj_+i2=ACHDiRFpAE)_%W,gn#K?Y'[mt.KsjCH2?&ZdFO5D!u@s?s%A%d$>j"m2*"qU54MR>o5e,PO^FC>%M1m&HsYh-00J)$g78^s''cSZ6O_N&0Hm;BPeXDT0NDa:WKj*]O]XKPDk_aBO&,N['2c-Q+**@r&-FlC[2Jb,[nD%8SEXgWKP(_VYV0s*-EAO_]Lgs6KDCBp2kH"BV=Fj@!toE,_d31-+do9NSl7aU$Rr#'8u;W]M&,Pu-Ci@,8cPud*2-o-,ujO$.LF\;"Vi4T!p4QL$6,doDh;>3DZ"YM.Ar"lRT<2ib^-b,$n.$F*1^BC</chsKXhJ*d,`h&Lnob^)eqPsiW0O]"I4$MJ$mZVML4>egfTqUk*`uuu`XO@V^4A'Q7MG.JZTZeE].+RcRu+l$./@-pHqWRo<N3]kX$H9duI@,fZXkmkqALT`@CDd7UJKDKA.T38@,L(prnH&U"A[do2+N!e\pX#R[N"h'^5U52;I%>a.9:^C']$fE7J+s"ldi,*$9:`',T03DS5$D6f*=jWNKf;j25Wgd"kZ%*):VnB/2r<"`F&E3*-K5hc^d*".M50ej)?#c&mNH\C2*>aSV`IIi>DPM%ZV3(L/lko3cg$5<?.V8^ABgI-Os0\7XPsHm2X3%**D^f![JQ@SAg!KiMCW%cHL9IuQ/nI9(%5@J2=,[A8W:p,('(tF9)=dPM[YXj&Cm7@%&9<4OsdM4PqYQ]^G:gRK7B"\>1Y)J22f=53t'GL:+Kq"Isat0C>>U9Vdp=OpdqAeKs>=R<P3*#cr-1oLPV"7rAc'm2I#Ca+j3J>TEGJEK_`m)FIa?[ZC"fA;iqipZ!6eg1FVq47pJg.EWN=n7ZpWoAXY!0ZJXiF(.H\s-GGqXe\&AB_3-G)NE1b`W*Fn4"jTI)?:fI.\McFM@Sp612X/Kr^08D/g+1P-?=KZ[!ofLBHBl!Mm@Gss!pKLXJV9AXcO$e0m"X2_@^cKo5]RLcD`YB*I<m"-jdonBCHrFo[EPs+E+>TMNGp#o3[95-i=e]NgfcTKn+"XUA-Or:&0Xo*uGD<)r`A2MiFu+@Qi6c,n8._Th`7Z\6RM>>YYJ,L.[hJ7grRhH?q9:N%u1&<VV^]nsM]sNcR]j/kEo"#"N]L'@]QXJ3;GFE3V-Um5t+q3HcXtiK%NQWDiL(*L'"S5TB#oOG\g)SuV8V!iYB:L:kQmHrrRiFc"?5E%i+cr$B+goIIqSVVBtCfaY&k"CSK3G,#:s>3L`-OV#6>6**SfT?N]*GeFf7meZP01V6!Bc)P\T:?Tu(k()%kVG(2]fpKK-^'8Tn[Z\(q.N8l)BCDS6W#[:AMMG<1VRg'-,4I`+CE1I.SRf6dsa42TIgDWS2mKN,38S!2P#Wj#K\,R.r?:lofn$?'bk>EYCHN588&Zqm8T]=c7XHPpsAV7#Yb")d=!hQMmV=o?:)j-`SnXl)c@f`Q^=Z#Ji[4?B5>fF4!FnCU6&0J\=A`*!a,/a-ih3.lGQPRb.l=HJkOZAXj4au(pf9i4L](BYf1Y7&pZR8G'WkpZO]\rTa/k;F!J^%"ZR]V!")BAd0;4NgNTC2tlCedjLIfZ5Gh9XiRBq<G,Rp5X$I/umPeNha$4;W\S[UnGXIk(fI,7r'T1n6p"/JdNgp@]g6[B2n1_)G!*Fp5b;\2(D,sS&>YYfVmll4VGd3mMLL-rbHpKNN\>`J\6^?ggmorjAqH`I`F#Cr@8bFaj&B3HPLX(tt'RuS_0kS+<X#.m@L_HMuPKugXqlP[H>VlAp1X)#D'b7WfJaor@k/5_iU3JXUJTmp.57.k82sM,,,\J'[c4%*0!I<AaN1Xs9Y>EfN('C)eBPgft9Z:X,_!j*O,rWfWm\ORHGI'JV(,QpDQfmRBZD6`\^r$9;[``C>L])IDX\SEGEFrF!3IX"RJe(8/Dg[ag,'Hf^R7:ZQD(r?Fd@+q#kBj&AL-kpDX,!SW"V^bhFJ:eG'VNEOm#>M=;N@`K!jks,!tib.<g7O&ENkpD"$?:h%eKDm&3O8H]G]S_ZhD^Lm]1a[]N[Lb^<NAH<=,Zu%fA!XD<J4`.=D):=F'Z_m8n_tZ]M9+X@0f2Q/m7_I-*0$>-;Jes_J8Rd^EHR3Y<i\]#p)urbfcg99E7kKQnFMEnuJfd:oa2M*2g/-ZD&;,^.JmK'<U+NCmIsL6L*hO+Z>jZF-f^cr%:=S+L*uZepo6$3eN4S7b?RU2N&aPbT"'!nLSHo,ja%WE&gXMMcJ54L'c8+fErDB7me[,G3cL2oM:4M0(Jlk^hQ1]"u)m=qp5=_iQ^&%,%qjU'-3\29EO5;,LtGj$.k+J9"K+2`jj%k=h_E1HN&EW>OBH@Ep2[>"':1`[g$ZlLdQM'8ZUM06k44TAPZ8;OW?m4SQ*som^ALG$=G9R>K>jqEIDTs["T==d'+]4V%s5P@(*1C$(GGN!C#%'+pUF$TQ;!\_&J*MOfla4kQS;ofRHXmE[>f=I-"D(RerrncQ)l07W`Xot<XEIrq!p*)i)?-ZE*GiDY9;2BC;hhmq]:L.X&Do@IDtD:?tZ\h^O*_#N*@`9m:bD1!8_d_$"G?UCAi^p9FA%\O'7VH@T1J'bd`F_/i.dbSZV,JhY*3f/'EXj*]`$tsZUf>7J6ZjC$^DIV$b*8g/3$dBaN3;OPLWQEji,#qO5Ghu0LFGrfG:iT_Y<FO:ZZ79c2=C1gefJ29&-AiF,\3ZkKfeq2)/@)VSO:O1F;_n@CF)humH"=MuH(bWWqh7f8f*A@<F;&uk2kH&Q+)S">=+%1)ONYj1NMoN>W3,T9>ka#uDGKp\>8es?221f.1/c7\kBD/M:gSpHL8F<#(8!,D$1#Mtj+n3k^GGD':Bcb>S*QV-tRTm41O4Z&],jRU)]IfZ='Wp4#RV7C?kqIui[dg*eXoBWjDXm<l^)B-uE8X,[N]t+s(eP>+8Z.19/s>GWDmo]P05`FKV$'[+`QW::Qd\@AbPJpUB_S:)5I1oGFb3g&&7VZr\gc<t(;HVGF/G[OiAW44A%>o[`q.W\&i8P@V+9S=F1+EgX>)>8K(RmgF:gC9.nHSs#5>tKY!6k-f%R.ifFd`WLu/0m21qDJ8:C@1E6nZ]rnK1SMd4V9"_!2Nu3\F'<;P=71$>rZ&:CJ-&=HSuGR)e?=@_EAh0/`/BV1W'br1,I\5XImN.(]9juVuKhfDd!fX3j/%X9+S9sCfsmb?af":2$-D3,:sK8e'm)FSbL:>CH)9A*%eCqQfJ^#NpPSuqg1?bpVs-(MR`l:W?p"j0);s;aasJ$DQ4tn3hu7Hf2'b:ii-'!Juaa.c43ZeNaNO:rnThS/,o0cD=W7k;:_0,*qTb(hQ0_;9W\*0P;<Q'-#a)IlN+VT?f&D_@:pn@h'gXFjoo_bl]LWAe<Pcr#6[mMJ<bnK>,*N]2dbe>/!OtV%j`h^ok)cig6tZ.Iihde=Le#jp'k5WB'.H0^NV4-0^nn&t:`[K?gZ'PtEUc/]7]KC=(0$-^P=jkZC,>[g[*p!'\R,Duc)DiauDJd(ik72mQQI7_HNk(o=dD0C"*bLF%gVhnU1dS86$>*e=k!:FudG*IZX0c]C?LRXirF+U,GU`^4`:P[1ao.t<82ak;_1,F6VZ3A@V58OBs=9BME[oK*-oHd/Y!]$]8Wq('.Qb/.1J<0h[WrG>HrFhM,JY(@N`Joc'1qfICH*QYQDGfBmJ@F^XPlQlHk_;E:&[4l=//aJ71`7UY90;eXh'F[=IGOqgus0lgGTG1pF@[dGG'nD2*pCD_eO3m?PJ&B7AfXYIe>$CkV=qK,-M%X]d(\LhY&$t&&S,$)3R_+"`XZ90fDfFFdNS.VU(+'iPOPTiN%k1LWc5&,4hQo\"1\q,sK]9eTWj;V3ig+67h!]*6B82H?LfFSpZ4glnfQ\rRlDVQO`eTl-2%?oD$Q358bCrQL$R^T03*k@JX)DJVqmIP^5,cD5Pa$?uM>/1F-aAa4Y.Zu9I8<dnDB&+JnP[;?u@8ha>'9hb*j<_FshY><\34fn(qH!MqMNZ#c,peqs$!U=Oh)hF@7Ci+ng?"L?6sj'u4.j<\cu$oCfT;-PT/4=ss[e5'nJ2';N5XoL11>c)WaA((\>hiuKcoa?X_"IEJ\m8(^(t+A[KQ]qJeRE=W@rZ!?sFI%IEJX(Z[NP30pu7I]Z.E+3!m;SmaJ;"jc6?LC_lfX"/neHN[JO8ccd[ET%rP?ImbHs[NIO^rhY#su/-Yh"rPQ7)lqq%`=s><;=8dOPuMMP+8k#alFh*NV^J!LIu?dSgq!5IJ>MU1A>lc5I$Ib5</h:`!=2Ab)I[fkIG>E9W,q(>D8I7XKb@?.,ADsZCYA+*<2"54eX"[@u^^7YI1p(-)V^SAd$KOCQ>g6XILYFI"n>kL37NlZ>&3\C?(>I_J`tNA2A'$g1m1qo*)So/j:e/'>MuakQ/4NeXme"W:MGSLT;.aCj%1]70I-IC(Uan4VD$?mM`0>f)a'Gq(kQb7[*U;]!(\J!t+St.[/Gf]$1375%bE"%2ZIP\W]2%'rG+5IG_iIpdIut,@<R7nD35.>72@0*j9UVs8OBSdF:])@nl?kG>-SsdabZ1bic=Y!fJVEX6KWSD2F3W`IBa&F<]`4Nh+dnA:tc<1\RgSG#7^f'%&X'EmR!1ZLJ5da[>6^-n6N**08l^C=?VbnSo+ACDu7j9ki^@oW/A#f\ZhY9']VCI:uh,.=!5+*+hO4HC;(UoM3d61fOL;i<=K@a%5F"GJB*+g8n4l+58'KKUr(i\;E5-'.mu8G[GN?D,!qnS*s\*5/\)^.^KK<YbmN@*3W3o2q5YS6*j^Vh02o"+E^;f;!_:a]u\\QJF&J7`FECRYNSHg\&IP',@MebXbr7tDU8AA?*]K'P,3eRS`!H!Sl6\U$C[;`=&Gg\8Vb>faS1E;Q0N-OL**2SkK('1YPslhX,d'\eU=#]YHc5s0a-N)-tVrkSFrS/"t40>r^_Fd_2E;G9Pj9NI'D0p@3sfVo9c[\BT.g:1YR7aemgXXFXg`emL/'3r'>!"MP6hF\Tsgt`r.UNp#D\`c7W+(%FU9Wd?]->#2M?(^D%O<KmBC5$PKA^knnN%ghrYR7a&8LrPb\Q34D%4pu!1$&,_gt#tME7+"QVr<!Mr$9PqR>T2p1`qk=!j+nJ-+#Ga<f"iS<3%0F;9n#YK;b%]*%.&mQbmPUYMZT6eTDX[rr-O[j)cTS%p-jJ%+_#m/fc)u;JKMF$<@RM&HTW[>##FG(;+eHaC=jl7aa=Q9A=(hMsu+a*)F=.m$F%.`L=;a/u^g#N2#gokIq=bghVY[TY#KW657C:D_GmXr-'NEG=eGR[W':Gb7pE\=mnS2UG`De-dMWpkH]Kmk']2fgf2V;RP;.%OI8qoW.[<h(s>VWVC+FO%llmu.o)]N&WS"fi/<8PVj_5hM<G3.(>PbhtL8!GhGdgE!,qt`RlnDe:90-L85kXuTOcFReVplUZ(;g;92Q,B&nQ;`R<a#7l9>.GIb%83YV,]>AdS&Z)pkQM4!"iB,<44S)\ITcK6i%8+jr0F7?VcRPp,F++B;D0ptL6*-u;jSi0*8uhdqs-TAH9ZC(eZoK4Cgs57IaZRD.Fpm&NYUVh!);]O/c,H7oG(0j47UGSq@6.@,@,D:8YVrpok2[XC\"5Ql)KJnL:I=*0fh_HHLdh13.T\t[itjXiI;#8NW%U(b0Su;7=7#<iD#L\Td,=dSr_'TS&CF@Hhf%8P[ajqXjoA2!csRgY<JJ[GhS4P2%!"t?OEI*M=$Q_rGWI3j.M./J@TS_pAL;@S)j+W93=g6/JE?N-rcJ#,\</"8C&s"X=(YRdAL)dC(dS-)ftA?p\[\7mi<4'@(@Ded*?B0;AI@Q3X:N^Mk2%+reVnHZ4)t@<l\UnXfbN2IuVD\)%uOheQZ/oQ"?1i^dcq@3P*06\W)o=nPOoVP9r'"/[[6h.$fIB_+*Q]4?]8Yo4PG?aoCT8&^5oaV<[#W@rV,JqLFDSKEHKIe4=B=r%scp[3CZqH(p*RaMhbrk,FGURL*RQ]RQX>;d(uSs(^_rRgkelN6"4,8V2.H>/__#X(')&SnJ?tl=QP+JIJlA*<Qg8khrX:17"MBCbg2[XJD<VmFjig`h(pt=m(N_:G`!P;+2KBh>r@uX*,dbG+4TO\S,jMYS<h5F(X)1CCS-f2dalmA*$n0D63jojG[SVs6_V.8])24K$tcgjsDgQ8PjgLVKH;u#;VOqnpJAjb9q*TGJhmRqX`*CQUE*=Tn99(qH#9g=5R><[b%5r]/+7"MVBtU\,i,c`tPZh/7XnX]sJIuaa*5$l[Od#pWqbUpdZN.V#<M;%U:8;+r*.,7fIGpXb6!s^Q[&iNM.Oe^leF?=s`Y>9R5iJ.0_LSM=Z97YD5UBC@TrEk\ck^O#FA>FZd?r?'$\[@d_)Idc7e_8uO"1r$NqD]U)EF?/D[:A_:uAB95j/#P);VHuunD%B2e.NK,X$&iOUC%TGPe;/?a^u<bBS72o<#e_C8t!dT:R_@&+-J;4'LHF+nBA#WZc<*S#`B$%Fih!_4;Q'pT*&OoTiE"HSD1+YeY2MLT_q-+@HPL:3sbS)56`^q&Rck1&W#4Z?\Pf)nG`Q\Zfcmcr6]8m$T;N*0=mg\.o,^LW)^?6NLb`XH#F"A:`8$8>c3qN$hE@hq)1a+`%f"uk<:_5OL/Yra.-h]=82V(pf[05Ch\i1?-O:kBrMOZABNFED(cKfri+n<OM:<rr$(jmqU%BA4G3%S[7s;N]K'q6T!%6)^c1kt)1@j0kMI=fN@&Q#C@Adf8auIbCIPS-,l&;P9bs.sWG1\/UgT:8Q"N@s^9"bNN_';"7%kP1<CBWEE!K@e>&=If<@8n:in#tARls10br%hdnO*\)311fJl"%57bmRIp\!=.X.aTI6Y^+([^ob"E:J1Y1]E#&O$&%=(:4nFa1inmaX&Si\d3Y2)dR>[+3r%3.%qQAAW.Rr"Qc2XC%\7A&`d;\%1U7?aF*5[8.dnC6lJ:?n5YfrcFh/OjEJpf#C/Hr-A7fiCPT(DIZ8QUV//Yp@[Y2KJg,8(Votoj&4_C@:oBI!!X:&'/sWHVPi:oGZia-W_n!r6]L@%.-b%#.B50*ZuS9?bno03.ghI94C5m2:>'K#UnG-j.U1N(hd09$s^][FiET$Ibg"'a_kl2lTQTU_p9j;bf7P3N$<U&_k[2F^gC4uonk2@4%Y)OOdA3YJ'!l)+VNB2S!.kn2^?5KnlENnD#]+2:=7FTI*3.\\Mf[kZ2+`7FQ45jbtR&s]QMomjbW[bA&p`[S,$!>!Ep.)7[47DVP$pSda:YnD'O*qZE@r56&iftuH9E%Z7p@[LNNZa\_'TjGC@AjPu17I)uM1ac,+6X'8Eu6G;Y)uDq98j*MJ<,nLVrRH/b(;nTr1qgEkb/`V)<a*q7tLurTg>nZ>IP3JfgiH?)/k+uY!Qp)9`4T#K4$p+?p[?k>+)YpH+eu6?1mT?giTh6(#:qfJ"i'k?c&N$_&CD[]BP4-1E@4m1IBgu(RQ+Yt#=c].Nk>M21Mdk;lVkW.]?eC<NAL=2UOiNd!+W^^;S-&$<E]I<_+5gK9'`.ZtI[&X%X+*o.TFS#I4a)K1@9Qnm'B&"sCAl?>4+_dE_<PU*QaaU8qo?3bkfJ-5I@i$a(ZFG90%ENrQk?7)Pqq_jW:m<E&#LhnG#`cW)m$es(HphHGi2k+1JNK-q.BbTiKpWVEN;8Vd/Q*\hWc9jL+tB%&Oq_Lck3t"9kgOWRiWKkSH*dY;hn<QP%2]i`lYS`R$a/K8#Q+-7o@Cl)RGJ:bX^L;ZdP]hIPYg^['rg3dh7j]5e19D7(u=]X5;BYr;n[:ndl'FSs468A_b+Jf4$:EunTC\_Jchn&*2!GN(;;H)V'!1U#p0toWY[j2<"GpO5*M&Ir"!C]^),2dkf#7pID%BO.9+)P[Y`]3,PTR&h3b:ABorh(WcX5kSf.TsspdobMc-Ke&r34NEOaW_2DNX]>!Zae]Dj$gqYil@IOJ=Yf.g@T5rZ2@%#WCQ4\=-,V(`YoAhU%mc2ZEDS#hTtpPlitN%s0gaOsfi\]^(KSc-H]5A='"1g\+6&.>=XVFk^GptOVlgY_'f>Ucq'oBFIYFh-W3eNUM9fAo_3Y$pWE.cj9c?4Ns"3-]`cW0ZPb44%r@MD.l)AF]-p4a'+X04:&Q%\c3.gp'W8+:\aVS,j<S8(4\Y8K]10[<KVC/YX8Q#>Zq1d[!3hu`0!0)`*ZbK2&hhj,Gh^<Re!.CqSK[%MH"1FKpI/_sL7ACXWbcI/Dlb]#Hp[XUSZ5eV)jTg^lX313rpL":hr&dj"Q-uRUK4mP1<QTU")e"H.kT:X<=*Pi"f\.P#n23aoLsNqu,p+.[/Z8n4\q.!dnihh031"@k#80BRL_7@VGSqI-7%1P1!(F^aHeiLeQ.rX]FVR[^h2FCd&SDA[G.Ki(08MO+RL:lZ91]:[.2P:O;?PG[2_R"W;E.A8A727$Ih(JannW6o'+5_<\mKYXP>RHM`01V7.T@)iJ!k1'#50Mn*Mm&QR&>-Nu1)CCHI8r8Y;)GY^Dk.cAXSkq8'-g.57AIu=OA>HP4'KPPSM*9_-"$/mY`7\Ob3%;OBXhr[HFmD(Xst@BEK^*ftp$>h<m8<ZQQBHtFhlJ&aZ/Sk]*7i_A"%,+oo2O*@DZ)CmM5T5!m4]XPrNlP7<H0Ysr,e!".0)?<Di/r!X4.u<.Z1]Ae?\$ZSEhoFf.;CDH`ZWeFYo9%N)^d9b?'SU',u7CHP,4l'O5Ys;q#k9r]Kl%Y5l)/)b'tj,fZa(q!#3aVVTImq=,)d:gCNOr=&pG9]B@k'23Aekn>'2>/5AX&BTD!0*].S.8(>`C;C)LZ[&_[[Sa/K&+<""ps8($XY%Ur\E?T^?clsHLiUi([rq:FN^!sa)I[bF+]E:SFY_C&/kA0Q'q=k2%A5*A[=153\'>>gC/?CYA:M>c$G]jt[X^o]Io.g!5/,lg\^[Za.4+AV<%#a+@(_jn,oaj5u2N:/aJl:0fV`I\P,i@P.d;.10gYlfKd;ma`cdZseoiKm4Id!`m!t\Bu:1,k][VAqdgGORVPRphS&%otVpf5Gak^k_%RtY*@@oWt-1/L/Q$XN;K'/[UF$7lP5#$=!u<+C'==Fa*Cd9kd_+)`JH\']Pk.tlq%b'LJhbE\*8$l2T?UJ8!AY/7iqDm3L=E'kQV;Q=TJB<pZIl-C<Qc?!gC,;[;I.R/%5t^aj2T$$h/)>>8lO,S"FjEZWP/d(%a3A+&A5G&c"'i*43SK';Gi9[r-l0C5)O&Q\/5Mf^gmK[hc?5eMZDWBM>&sWAL?$]8cgJ/u1(j8nFcY'S!]e!t0[Gd2,Kf3'9K11_#7cHRNZuN\I!bhqcVX%75fpg>i#P#R/TO!9*r5Be;tg`@Ok7V=Z$s>SY=I;t;gXO,8m]8I`6]aJIg14MJ0]01=jo+^Tcr:?L)q<4`aF7I*>4jiQYlBnO9d""Dl3eph+E0$cNVk+m(Rtb(mo\"jkHG3L4f@Y>l4jfG01A6W>,.UER:lDB2`KIQ^Bc",P)c\?2-\J!YU(K9$(\Pb\to+Nd'$#qtBO2TnZDZ"(s#$LGc7SsMKO=h?-ZPYbFn+?`rT[,[<@AP9T%_';gr.)<>X+_%i@q>eE"j/6[Vs:hn@<-jT1M<Jp.6H),dtG^g":Mh=C]uE[N[=Ct\2B.:R^/<@5t%D(o(B#<h8G4KHAVf]gUQFnpg``bR]33Z.tsCfh<O>H,=IIqAG%rkEDTTfNkrIX(-uuJWcq1ra;1*.]8kG?G]foj#I5[S"[7$3gjM4.[5[8AXaDC8aW">61b>\k9DJ7W*lWEQmRg:DY`+'O@*&l)#MH5p+`=8t3V6%+GiseIb&0R^2_='gU.E)?(U3tE'LV:d\t-^T3Be:3+gJ%1lsV>*0j.A6ZDX\pE(Y_Af6lMm!!*FDPCc-.V@RDiV6BA>&*7NrR+VIZ_@LE5R+)2;QdBs^Dep!`iZg:D"lJRLtJp1gFPNY"K&#Nejel%UNj(u/$4Die@bLF13b08?I#*)T:\Iuuj.Vi[q(hTLQt%!'[1fn$8ZG/Y3J)CXgj@Q^nCFQ5L&@MVeC'0S4r.]Gje_h(TE!aVKTK>XpE05&Ot#@*SR[E.GLof-K&8hWE:O?DeCd&PSlEqo(ffdtZ?:klaq%]ZMmW+t,7*-`sZbU3g%"?;rrT.@3tq1N<4<;`Zpub&ssoVO72aeC'Ih&IlB]T($RXK%,f["s%kC;W*%aTF"':CLRJ4_3%;`l_<9gRr#W2DA+(3CiBI(t)]=;mq,'Kqc'O/fGadSWNN0CEm5fGa=;[/<G;InlH\SOX!EZ`1hTU<mo>Y5k89/c)hR"Lu#g"-NKVDJ9-8(qaQ/7HU)gGqZpmRBEqLTLXmHU'cIfM9sN5_Tp2%ZhmTY*o\LpR7A$PD\di-A@c;NA,MF1F0!DWl5.*dgDo6"3_,:pjQ[uUc5K')MNYVdcsf'$EcZB'K-3F5t$R1(rRs)X?#4N#cLW2P8X[j-Y[>pUo)iooe&fq:[b<c3`jJ5%RH^U8Yo$9V%S^Z#!16CBH5K%sS+`r45^=qFso8\fK-WhfZrs<I!Acj[fp%WrWkQu9+4&r;!=WP.GS1B?/@pf'.m[Z7(0-V3b*sAUu*=abI]7RRqB)%8^_fE;[V\LUI2/<.1*mBs"VIXIFpNA5Bg@d?5dkXqB(:/^oM@QL=IroDt\WM`Dd1;J25t4q)=@6,<#;NVFq20&$pFKg'igTiZ*r\f$Mk#5[<@&8?[c,tmc,ik$=2uuAu+qa$QZ&KARCLpA$'ROU)Ea_.fuBVT2/R-bKrT;gCf@lLT,u&dFKR/Q=d*-J\Op9BA45nBphKSY!b4Tce99a(=+Q:h27t4jHZY]1b_b7pY/,>-Q]1ND<""uJCVP64O5e.*J4R2/ZLr.l'(OV>"lPu#-7a(#bIj/]59LYCuV<\s>"YT?<2'c)!*7pY,>`Y6q,Ph08?Y([.h!NZ*kl/6._7(n/::6[LAh\I0\l_>`$%>s-Q9$oOL1.MWj,#s.c@rAOo"-SkWU^oJ?7pg8"%?h3`1YS$9@EGT@KR$j^BbETcf3(eRF-7F!Nd93fGV)-`EodRG'3k8ak"E>Q[(d,^>+Ke__DcIIHg7biP/%C8o%r8F,.1&6/fN!3F6;Y7de'j3c8ts#7hjIH?%^%jn*;nUHeRNm#N-k>ljjC`XcImQII?E!=7mpOJB^[c.s2l)o]oakI<rKgf=U8SYIP&<S[^(i:LNYr%eRC+P:8"JI0]TtXhM$$8G2j4NU9sXpd-m+P9Sq"%#hd[&jE,"5NX>c]@D3LKX,-G$:a?MfGa(]cT:1_AtjO=QK<Hu$LQH]_;H4OTrNdo1jPnF;YHn>QCa@hlP!#bkf#W=I]JR.5nJ*f'mB+iT42RVgB8YkfOEgDLj^ck2Bm[/60X#\gM\gB>qYG,-X%C3I#'B6*-U?h2YBug%<OG0k47_[o]B=kGTaiQH%ig[F]1dMp\_1;*E2H4AMMj50*nV20\E!2qCVu9ZhK5me@)L'c)^G/.:2'0J9,H?b4qIH](KNpE>1FDZ.N<S.9"9iMO5?!qaL_Y)N*8th32sW`T6HZbmTh#Dra7^=&<VkURXF96-g1iR*pr6O=j7bitWE`Wt=CG9U&J82mQG3,'-0BB*D>>_IL=/0Fm9i0deu@g/2+0gC\ss@4+^,.=Im[1K*[V^0)j?a"T#p;^-f3Su5kXtje5"$I33*"[<(Epi6l/(4nNSjOH_>Xd5pR?d2;CG82c%A/)C`KeOau.3Nd3,^u[f,(BJ_JT#.4;99jG@qiJsh,J:`f[bHngRSItSg/01_Uns^JG7$1g^;ItK^gl+Wt[eotUI[/C0Y"L_n4=J.ddd,!%j8c=f>.8e<[hN=sh(qTm7?:u-O0Tl-_C/H<>TU4ilRB#FO_!'9[9bLd-f2_MQ!q/"F)$0]pKs8-[A%D1:ne)h%f@`A_IcrtZOL'-)R5k/Nlc0c+i>n-P8][kO*PWlIXT^Iseo&5:DYE5.1rmB'_qQ;:^;)aG(F'KEj\*OW?Sf84cW)0$G:W!:o$"$J1E9\;,o1(/[Idg0J#<EK@It<Q)2'un,@7+oak;Cm"!ifX\6a/$n>Am_7:7CF%Shs$?LKYHZa4CsaMLdBKK`#/"E?[_(7EB8cU<?^uI_>7paSEt@.Lt8"_6a.8Zt?hdC]AFn!tjPgS1"FFaS]e)-aVcDQGLJuChaJDq5BM"X#CnWIFs9^Bd2?+[`B'BZ^?h9rsfiS[*XM=a__A)5uo^d1,I9RJci2R.?ffSV?30a6@Y2Do.^)T,.k1E:LK9?#.p+C[]n:jJq'"#M'heK^/hI8P&jEO.[k$-f?QC>dmaqK2"4Me:OZ8@^>Am]M5L"'a_sn_irZ'0,d\IXb]-Yq3"0%4:c+Edl9il0s/SFrkPKDeg!co,4L;:SW>;945FfVEQQAr`pbmW_GF!"V'Ba;En236lldSMO2MQoEF6L4.Un7*8T1+K?>W?IO7jS[Acs]++<As=;FRXkbUH*&e4"ATo`m3IGKiFq,Ze)Z:_q0?V5"uCLZQ!@"#eS(5d6nrkt1'E15g&:=gVCEES/c`/l\L2(S54TuDT^W"+36AuNdbX^.W`*Sc,aNJr&$P=4:LOWIPE/_PjtG3q>j`YU7nQ.?r:d82S5,oFZ=l8=H&Hot&QHc1*Bbk7Y9u*/!DRLJ%RI.<]9Ykcs<V1l3)f?C:.gZNX@O$Cf6J]oNU&"!DZ5*&pq#Kg?'Xe]S[,pHnHZ:W$B9!+n&pK?"7QREpVu&T(4V0hR\>8"C6lN>_)P%'lhI;RskrSMu18K"sdIk0CM72;0\"NqS+XTZ08)4L?UEO>*2ZqhrIf0R=+`,(L@!g-t"8aFrqH0>SNm?*f^IH3RY!e5.mL+/kAVg%8Jf!5mNZ.B^//[Nj5SH_+u%WfjfgoQUaf>jOFS9btAdWTL[rGbuGi>aN<l:'oR=0VWV*mu=Y\[,P@dkS8[TeI"`tlb^p#o21k+sRkjdlFST@,OjT9`8+5V(ZA2_icI9g+I"bR%l<lLNODpKe>"MEgWZ$F9&GsV0)b]';mD+6atuQ7f\Wi_N=_#65#M$\$E#P!4KUiOb6^fcl-^CD(PM>kDJjWf@,<t[0b]I'b<Ze"2s+T/IK<X'Hn3;rkZf`"D8]1jS2I?9E-$h'?+<_;FOmtZ$S3/2<(Re=VOoWc_7#t\/9ZD'7L-qU:[t6I</4c',btUK^7S,2CUBJe0rB";Kc:Y#F(Dp6fZQi/FLHEm/?/PZV49..0"'Y2B?fs=5q+/4RBK]0[ik:HWS*cD8+i]3VH)l9Zc\=i?gj^^=.'Bk"[mL\X#TnEAB!40Vbi&48^J+?a2rIEP=20%]O697DfKpu)f*6.IoRp0g2pn"upIR"@Z^GJ`Lp-YXY1$]LcCK:"D&k#cgLLD27s.g@D5OtEIagkCX@&`DQ9^+TEDYOu3dom_JK[#04#J5%a]Cp=N/^bqMo-A@b1@3.Nd&n488![0F\(`3sab+X"ke-El$7J;A![07q$"I_O0PioM?k"4b<@P<)K/dQ&N*6W8''AYeV;eFFDYO36hmt$%=!/`!Q-DBKs%7V^qoi+G'aF=XbBAXKLS9:7*FkCQ?X71!L&6b]=o>VS*9knP?640GtW&@cguFKgbp+pD!F.omd1]_aP_,Xr/]SfE=2A,B?t\e0PT6@hrYKPc)\]@>$m]*!8i@i.akB?DqU4/\B7Fh[aY><m5'n0cdPBO](n[ia=_uRchlbO(]cR+*C/Jn'U,!9*4lNXq^0]!lciPoo[*!bl@R:PC?;8hO(WSs;/QRLJ,!@(9[>;M`7=m$<[5DNSjBtI31(kr^Wt0P+>(<a>I6CVD2%UqFIGX<YjpQV8;P.W^,h60\]tl2!Z&#%*\;IF\aW!M*]R/QL7=Oc(h+nEOrpXgM-G$p&4au)BqMrBs$GI$39e$93[G,&qFj!>sF;6k=B"AXbq(X*c2rn9:,9N.50N.BE)(NVoS-_\#E^b2-pVu).?_15V^O>c:pA23K5AJZ`5LT`mN^6/+`i"%=npaHDEBsRk/RXp&]eACb]=a</Yp@35]/ES&nI]3=t,r9);D3bRQb]*E07"[SircR[Ni;i^L#28Hc(aqh5shQc/W^(O<*!hZ!C-VkSLD.n,sX()au"n'[BcK+r]-GgLJ,1.YR0u`@Qql7O;Q40]\SAS'<e/4[FoN@k2WQB,$<5$UToeZJk1\M:ZC24Q!AJ??E-CeV3o/)WX)\<e`uKs+NBK)Sk8M:BDj[0i`Fkc=RNTu>8,oM*u0gW'k8K[;+s$6hiB`X-7/Eg+NsChNSsOeF/fQB]"FLpTmD<Y*]*m2$OF]a1Y)(E'd]3U0P]s5b[Tg5u(oG>q+[0IV,E_3Y$0u4\+#e]t&:ChFM6Hc%=CL,R-d.pEs3&lFsDmMV@e+<f$^OT^t;1'-WPBR"l#S[6:=_3/<K"RA[e&O1MNuq4`U`l=u)*>Oc=fT_KKI%r^?=WhjP\C0@V^2E(8fEl[<JsjS??Z7*Z$t"\rmVK(KBiL/CREc?-F-O[upV_Bg&uiKH0*[eld=oKQ(L>)N&C-@UJ8C=dr6L.lKuZ4Fjqf"?n?.,hFH>VEehdG>"@CXc0$U2kJ8+]nh@o9/2;I$fVmH`^N6jM&]7+Z52_DT/a@>4mP2a!LDr\M:g_mnD^&TWjd2WAF#LB>TPVf`PpL)EJP6Og>sg7CF91O&rfjtS0h&b]m9-\(r#"_%gZ;#n\GfsVXO^Z?/\Io'c+MK(Y[lUghQJ.CROAXBPj?MXMal37;iaN';'0VW:'1:X'JB_'G$98D@;_]M-<:4aKim?lA<l`\3Nj6I(E9W3(sm!srQ'&+n:ucmdR'_g9!=_Bd\j<AmC;3&EDS;Xo[#P#J4nddkG\W5A>'nrgR:`P_W$$?2[Wl[Z`b'a*S,%0T&e$F<M;?2$*S6Z"\]Cf$2<Bq/u`De2uS]^/sC\X^T_6anLOD7elWDtYD41Vo%?%Lp8:A4W0O'Oef9-M))DsrfZl8X(>.lC5/32tWZ<CRT;M=6K&.s("0s7U_4au)V%^0iG9MT[t;XF%TDV3stTD!3&k573OT!?@,4Ns^<hLNW[*B[K$V_0I)h6=2a&";FYs9G%EQR[3Q,V:4gj%@,[QBU7;4luW8K4,06h3aYh(SCbS84m;hI%F87WR>*4s*qWXnHg?F[402iJcPq3*U<7aqf%La\TPbY@U+;Fn-V.6&)]&^("X/eqfu9T8`GJ_FeR#l2SkPHqDE11)R+0\F#@N`&/P@[koQhH0P[CVfG%#R0qr/TVMfkt,YtF"+nsUd.u>gH*M'P"1h$:T^];#WL@<9FNKQ)W%43!eph$eQ&9/`K"^f*)nC)SHH=^7A2ZH"?*-OHjn4[bHMcU.KsV%VQRo[:n&@K9;]Y-CJNJWLI24sj\.uABF:HQ^k*)_\4AB:DIb#K*j0[^:kjh&hP7<l;q[TcVfQf06_g>ci<':i!qX]c31-A5*Gk>Y#Q4A%-'#4TJ59p;f$JPPLnK8'_J_EX9XN2o#8BArGdW1$Z,IQcP^m\2B-cN2^Ub\'C(Itq3p!W)11W,m_?mK2J6_:'SV%9emSN!Fr^7XSUbNLJF+mE[`>h"H./?^o*gB`RMg00\T3OAHV>WOcc*/RXP5H/W/'jEH/!Sj9dU)V9'.a'K@I#k>8)*LBnc4TgZ*>,I>L<u2c]21[pHkcArY^YVHYaCV/gn?)&6j*HP8WVUZ[aF-t0+j)Em*RFK9GJ,m-,(uc8)1/l%N/hmWKje%E[Ui8bed=fHdKtgO!oG1V`e;Hb=]X,HiiAlhkRdY*.F6u7;>$nJ2kf#u9OLG[Q`tHY%Hq(adQ9[U)IoI2b1L-,9,%p++l]in3hiUXkZ@.:O6q+Dd_0MgcF1r[ORC;JJBfICIGi`^Oi=8^c"ok+W/HM5j;]0:>Z%fI94F5E\]).sfaKS[Ymt5/HggX16Y`W8(2f!iC\XL4=_TJGTJ:h/-)J5D&s6f$qPB;.L]rbjlVR?'CfE,S]D@Z+"tJ>Ob#'S1,&RmSPri>YRnapAn?NjRZS%thZ6RId)2&\fD[R&NE_)EJ/:LE@D0iQ#;WugWA1WOC/^EN4>Pjn1.H_eG[:bQaH*1hQ8&i9tn387b*U\Of@+o,%(o*IJfG7B;V7jG`O^t'"?\lXsS6\[,*+cts-3\Q;Jd[^(N@6Z/NXmimQV@YtnnT,R=LpGss$E@1=nfeD[gf6[>Tg0%f7KM0,j%'PDP:9TmF;O?[@W94)sHjj9!95q&Lf6nQtSTLAR`j0&fW?36dm!.o<YRO9t*..3Yt9jeKH0fSRE2I%nEuq+2Fe#d^6k6ChDL;]!,c_ml!*S)Tn(*+)?9PlVd0f7T#kgj)BiO89XtGH?g2m2\_4f#lo"]VFkaSiXYt8*b$Bj,OUje'QID5S6J::MaHV-W]f(88R\UI7_3TXOH>oo@=BA8_L*)L0r/Ku3=8]`-#1m+Q*.C[SC,'c1[/ILqsrWUp$*3_+aee:0]Qs^oONSSejEt6GY-/.MCKR2bV)j=";Egb?#?J(T@PHZ^a%JD,"1oaOY\j*(EbVGiYT4-&`.u>I2IoP3RAjWp0:@o16a%&Mj%IU0;gqhO[b!Xe,6O`HZ:+h6)!OA1rZ9+m4?F0b"iGe069]s/N/dI3di8/VWo`Nj)9`8IeS=![2kGWX+&,(FgJsG*f'L$SDucF3@FK0,mh>?8PYe@!mb%>ro2+TEc34N[K*b.f>roBmR\Kh558>iL!L7OfshqV+\tI1hC/6l7#/HJ&<&LILgs^_Qbu5_#FpCc^u?9EJiH6,=5[ZC*(CsF(h>J&?5jXudV`-T&d8J8(e?VJpB"'21J_":5lAAgs7Dt5o3UlT?E_>&feh1WRX-HLq0C8#Jnjt>-BQ7Ju,i^eW^H2c4>AT2T'DU6fK-YasH<MV(e5iW4Z0>NEAF[G<j\gkYc-sguKl>Yj2PJ\B`@cuA02BFJ^I8I"c5:&L-S7@<R:%*aa8da#JW@b?<&,1C@36OChKDk-BZ$&KJ#Z]Fh.[6G2'LW"$t3i!H?qdj^f`Ee4No1c)r1L[*or^"EMgHn],/hiW]/ZE"#[CA3f5T9raZI/f7[SPk/mA#9QF>25<EA7g((?P$=8t8?fnj\9PK[75S_m\.hh8Ei':jRt@d0@J0W[I`PZH24sV+?F(,0Rr^qoFKb=m,2J^8]&k^gqh=kPTNq\j`'9SLc.Fg3rgimL9u8kW,mq<Dhf`<>]G_g`P(Fmn1[Y3E5ifXMfXK3"5OU$$0,0B`R%jFt[c`05Z=[+d"c[:;P+Pij&$/1S"(TuV]$Q8#^u3ak.5*ticpX@RTn-=ddQ/=ka<hPC(?Bt76gkWjdZ?%l[34::"Mmb<:_dQJ9#(0S93E`\Q>CQrec-Z(TMeT4oG1c>WE9a+$!8ns<X5:<1,:e<$"\!YVQfE/[Z>*>E/g7$C$JV#7(IfR%K^)",&jEXgfC^2HWoE<[eiYP@f7@`,0=e(aj9R8q"P,GcKj^?+'n6/pnHE@PZiT)KDK-C<MR$*<*r\a\g<YFSRQbX91s;Ij=>nb$b2:2HIJ4<$ZDnh*Z88uNYnnHJ9mI&p\DJ(B-@nZ,ot"FX7Cg[uF;R^9QApF=ZiL((YMHbkuntB+Yk8KM]@(l0$b$X`$n<k4MJ6t2DuVV<C?9mir!r5ZRt^Arg2=P(e7NT2m9KAZ8Htak.(88,\A#IYeP2@e*3n2]XT>uqF<1p[JAFs5^G/"DZr(+]s(%2n_o;eqW@nu1%qNa.VuX\*7ftA*:%_)$CRHG.0=I_>5u&9u+k+JdbkA%\/HU%[iiX2VRoZfaOB#RFl>XSd5bBR#Nl('ZM*A$V]D=CFp--]a*cFgao$Ld,b!DOH5uXN/)O4`#Q^$lKgpKhK\sNe!\"n,MFiN'7r\>0p#)e$ij#DcKc.F*ecC0`eh:3<c58%@26nk.*jQHEC,M?\6XM]JXnm^g@-+OVX]T1&PgOX1EOdpkdHMO==K-il7nQ^Y?^b\VE=Y8l:l,MO-&3N02$48"9ba.$QqC;R_b9fh7.MA^O^*>:]&M<T=pVWCTDU4an\m1F!=?i9"jUZjENXrQ>]TTcg2qf]$)ZGt5m+NfkFm+PPe=eaQAu@X,gbbHnQThO]E[$Z3MSgq%C7-pgM+9B]`SVsB4EW)7o3s40M70.Q]HP7-6_Bp?PFrP:YE':AOje:LuA*iqL7fsA%6W7(o1s*Wus^QOdj8,9RSj*LGGpd0o#(s$$FM]_s99;HJlmIhqfu\!fQ_F;%Jd?E`j!TF<3$.nMKa`7.Se3\L,/M^0^Zokuc_.d,)MVHW8VRi:ldhG`!u`(cRl^T;H%F&h'm2=5Rf9Ed<dHk;@\k8Q%<7c5)C53:\8UB,eb-TWrY%j-2i1KWeWn_c[hK33)]!L5)aM/;7`lA&Uj%`2je2[Ndm5G"Q9Sp>_M+fJXiiN);d(9naKb<-M9(fp)TG9u%pI>fkDRqUkjY'1nj'^)&C:Z$D[RL2oD(F?u)8qEVO[V,CK3^Y8E/NrN;OG-l>''SWlt*u["Q[\V[Mb>UnVe#WeLn*ab>ESCqI\qGpY;N/;-:!$ni0/,*+A@KB74'(KF*fD7d+Z*ISI$-4&.@4?s%NnlQTF`B)`+FMlg6s"g)f,,cO',\;k<@XuJE+m$#PH.Y7cT2SZe5m;2asP;_iIjn9kP0pL\'i5b"hrq8QlB93HWIaG?$Jl0A?X9J4[YSok($KQP1r%`*iuMLrLMnF&$L8j4e(adD8F'!HL-#??(tY3oJingR$<p`#fn8OTB&=pV3cGXJ"X>%=sTocF0q?,nKoFafbE7]!/E3fK93tBVT7NM$'K<bS4js%01!G)%!E,:&l%0%G*mYd_UB7b2=N%gp^6Xrt[>Z-SpqdW`"BGZYNto]i*gj]-J:KJ<;,+&GT&Tcd-bk&f^de2IQ5W">P(e-;PI\LkJQO'JilMi.Q+\F@[,Y[92lU.['/Zm8!W3Yp]R%[AEl\r.MYRB8&Gif&8sP9E<>F\?9hakU$qc%&4\85afC1h!Tq^\1lp;"L01kSZg$%h%@+#C&n)khF7^ij\+[H1L2_/6dPn0f[J1"L=3=m\P]SEh2]Mn,AUO1ke-':HD42@afOLDkS+%S!8V/<MqhA5=nJA-ilS^PdH^b/Eb=%H+_%."aa3-0n6dYV`p$m/4u6hq-*,-QQ/S)2u-l9V[;*sANFX/!X]Fr%ID8C!'7U5N"Aa0>p&41)-m;$O7S7do:iXEgd/.:9+LbaIVDNMmGdsL9sM@%Dq;E3=iuqih>LYK^pH;OqM^oJ%SIk4sT><Kmujs-oZ9W::PM9Xs3589=H!]6gZi]Vep0[:6a]+e+hR4*#QUBmX,W5Z4TjTh[X#Du'VP5b6%j'6Bcj6G"%sUK>j>PReWn@:4H`P6l+YS@fG!npF+8kk+]*.T#@O?EIh3$8ZjU17!XXT,.$:X96dh/?*SMXeQq\U7f_D^OYm*VDHKVZZ>J6%1Xin]2:3!ue"flN?d78>0e:MAU7d88#o]`;1VV_>Nf:!-XsoP"rH=A07O\\pq7-S;=(u:*0<S_XFlR323\c;pGf@`IcCVNVbcI<&r'^L?6W3j26g'M2p]E.R4eWPcsK@$H"*Y;3P3>&#jcZ4)>fk78_#[-U]3G/q430QZN4BJ8tj7lk(_pmtjC)gmVW@bWR1Iaplk#JFB(Q&L;1"NqLB[(j=!At@M'oF<b,ohHF7Y>!MNJ&s&MOaTki,,o>9][5ZN5j)n;Klm=+b@p_!#MXs$<B<MC9Ts("GFpCYVX`&1-JV7&1)e9coG1"#PK-bHet3ph!0tG6`/?P4JU\>N>fFdfRs"mXh#cIti=")9eD3>Q\VE%`<?Ri[QCE.qTo%*Lu"FAj:f4'A%o$8Lh_9>?_X?-Od\@Wa^94+XT,<1JI#O^5YnIHcW$>41G,fkZ(CUamT>QPN;J%`eB!;<#W(d1%n)nB[H2DrN)keS5K=m*f4,hoQ`8[F7nm1*5GaXht=WV4o.B5dWgaR5![,*l-&gA8Y.#E@tC!=F*_+#9'%GpT*79Q?m)9LKjN>4bIPW'4mBQ\".1LG:'KYZ-iK9sjqD'/.p=*Np!VD(O\?nb=/g4jf!2c:Oki<QMlY5sBR\,'H>Z9),"AfNS;!F*E!2[u_93?#/aaC_fmd3Gbs>Bdd#8D;0H#&7hRI)+OJZ3MNuJR_NXp<Z'_?u?Q`Q_l>FP+B>S$IH9IbjpYZ3FquYeLnI+oC0s[9,1YhG8QVshrJT=?Cbr+nQ/i=lbM/b'*gE((^/tKg`;FbO,7^2?]DM>c6&VjsnF#RM=RMj'h[/Z_A#oHk1C8r%#M4W[s,JAD"2k2M`(scqg$:)V75-`qjtG<`QHuK!CZ%iHXY`pmU^XUT&MVs,A^7%(H5qb[:WhH28B&9W8GSb3iObN,.SYogim2n:DIg*J;,-"';9,#[Q@_>aCc54I<.nqN_[ei@`(jE#mR&as2;!n"9*a/88>qB4]$,u'Fjdp;Hk`j\%Z$f$iEr/(W155Yo(7<L6&Re?>#\Tma;,S^d%LLLNPbB3aon)RiY!iYAl6peY2J]Y8V5[e4qpMkR0W!.jm8kSKTdI+COhYo7E6<u)r/nV#]=a$/5R;NNFfk?r9;mHiV`Rm,>h/Jg?g"cM"Yig=Wd1]bLJ'6eo?>0Sp25+[ZiZH)ZosJmiWf_fuOt5>IPp`*fAjlXV*3><]OG_@oSlg'\ZpmJ&r%\KVV![*JjDiU'V?&CS]m)QG*UiN.$FPcEJm$_>KDJq]5->.A.j3#YL[(fu*7NGQc^:84r8G,nsTq)'<$A8ujR0u:[=>UFj=S*IDUlI*uq"4A`\<*8A8<1Y?=@HLM`<%5!X//Mf8cTn]`_SX`9[.#\/T38Ts'Lhl!DKYs)aP\7-;8S"1k_dV&63.u_@`a`=DRb>9STrLa$_@9Cb::Q"epd3KkV>W779'S$3e5+\TS;fN7I@+r?:c_=5I<fJG_dc2?ZAD;<9J:7#9-jGI]S/bsI(U*^JX@'IJtV*/SjNjk'q'c3I-)dV+'l;Sa&/G%[,U<KTJ!Khg3T)fGcuQA?B[1gfT;`Og<TJ2pFW3G7o(K&qF+Is-)We$H:eF,pq<RAci\FBY5)mrRBoC`AsUDfpUeZ/..MP3EV013r<F)j`V^YAuJXfB]pX=-9LWD-Ig=@p@)(_3]Ag*-*'YFRbYFD5J@lGCQ1eAQ77,2ZL#6,"lMJ_bT!fF(<#(luI&0bDH4Zf@j)u&/%4em%ehC432Qm`NKBE^=o>,t]Z<[u!?G2kh*HIuC0m4iui[0VkO%4t=#9/mLa\<s$@&)Y^@6QLo#)@KW1jSp;a%a*?So'<Z#@RF3?7coY,@4S8gqT$Wh5sf5D/`;dV)X?J+?R*Lm$2DDM1O<ag;I3dRhu_3$(0<W<5FRg<NAIF#[@@ClSWQc'MF(Bo[j0Y<3L,453YTS>[G.)([+:a!9lhklX'bp,-93.PuHnRPsUJ`V#[n:b%=YSN(/#&.[M:7=0Ot_C1u`+FaN#Nj4#Nn%#)XVLsd6]>_C`@6aund,f1#ugWCAk*=$I^#DN/I*$HbNG3/=^cK],#ZPbf?`Y5lMFWV`^QAC+P0Km>C%!'(i!b`GAqW!h8Vk(jQrACN@e>7f!ON/@VTf21`rF!]7;Gus#lA.6%!p?#Lui,9b0g>Zk(c+0q\UFYe-h@c:"W=F=&9H2<p[WWA0Z'&O!;`CjtW4O,4.Sm@Z%pj0std_qtk]V4JkM,P?e-6YtQ!5W]hk1LbmUm>/00mi]RQf[K+c'J>N'm'o![.Y$VkcC[$+a$2F`mQb@5uTWr*a_qr*NC?DUs(c'"ocsEj;PBM<P-+*p,!bku@`i&ZhQ;p1NMcf>L7nmM)OArKeZp`UL=XRkZ+Zk;2b_En5j%CDb;3-f6AMSkas+>\jWQWc+rH=.rcDpn%)JiDP!:;.K6_>_jNJ)NO\a7r*PpQ#rd@EB;=q\0>=K\Gt"'QBJS)*T8P8iUVVmh6<4h&KUahrOo$0cq_BIJ-gFmNAlCU;-</dL"ZQ%Q-TsST:b-@Y"f_fl[B"/cM"'(!lk$$LJ6;'4..=0=$nr2fp$9IB3[bA7nuL^^3&9B;0l4O!rs-nr(7)c-P5`A0g$g)_rrZ=l8TGKI>>BTAL3Fdq]Xf@r$$%-K;g=&I&mAKcDBjUV^gEG[08BH8Q3F#?h#b;&"n=mj\62d?U6k5RCSPd@SS\npT&al:,pdKH0NIH.YLm3u1V+Du;Pb2N(81l@Cb0Rt(>?8ji7ED&)@_*7![.`H_N4hTJm)a9c_,f#jK@sr$mT+r1fl7m1lM,F-PkrfE2oBj)<DqabXhOjG#m+@D3>[Y/J`YSE2M;0]NGG,k5.l@T>HJtmg2nh&RaiWq?KS?u:(GKg3gmqMp1afIJ5LkGAJYRE=4R*`fDA=W/s!^>-`:AZ\mc)j@Mj0;JG><=Q_h884"LM.]XcIMrWJ1-H/Q,cMGN%3@`?P0IJJCi5&-j,RBpKq!<kt`/%l3"@4'us(jJGj[:E%P?0"a_JdTN32KRM=Y$`RgGhW@X9l&Yp!%"KPgG+X4lLb1j\*hVL!6?"mIh')Mg;.SdA_^-?;Yeg?F>N>3]F)e#Q*T#P#`6J4^*]%:addHP*KgjpY8A?hJ.OpN[#9S_Y!_kt1=3-=p:CBO\oU'Fe]j;bqnb+;)SH3$K(GA^19'HO(A9MXeP<83Q/DSZap]i!C13q4/M!?e4W,Cn-$J81*Sch;JG.0=F)egE`nt7a>al[6P?.?M9Q/\nC<c=)]L@lN7QrCVdhjNBNaj=b>.Y,V.,"0Hm;gZVPG[H[GT&-V;`MEPh?6YqYdWf]KcmiulnaOR"=.rM6GO46:hGZW&VNf%$-U<1T2GYa=gU=uk!d;YjbT]MZc9,JB#'U\ue8ht2ID"7Ff6ph>!.Zbp.P^0skZkU)Mn/!O,A2V]Sm^G=D]q#JG]qVE2r!cA$pUTor\sP"5$ojBLSo%8CdqZmj:XDCQ7[T(&6E->GIjNJ@(_,.?d%'"Z*7Q,YXXZ4F2b.aP&^ilg^"ZfF_qUO4IVm'f'rHU..:.5n*%3Qrpf14gs4Ap#THc<g3OA<k\>2gQk^8]VdZI^Egc869:O5lC"s)++.InoB)$Z<FQkAYkLm/Xc$l:;(@1KNBU1Q&qY5eS)\,oTa(W3lCT7IX6DCnI1>3FpQdRZ]s29)!P"g2m,^jlHZ'J:"!``.PmJ7kS9>#3gM:bH+7oIYi./;"l[Z<"p8&]OOMkKF!oc[XlojrXl*SN<opq@qQF>uEY.V^=SSF0TP(sg0Q^9`P%lstZjqgi=@5tu#/5fMlTn$-t5R58''-a)V5e1>ECeuDSCII`d$R7P#((6:=A7H7BNo6P/N1((Z3,rZ3Ydl&>!4H2&+)%0J-)M_$]%Y"4Q(2t]GEc;rC^?.W2kP%pUeX]LD5R-[WY^UL`IfA@Dg\YC>p&UGTZh@1sQsabZNRsJ:]`b9RZB^26b^GcM9f#9JD!Yaq2>F!'hQtPd0Y:JQpbSEDiGl.7cinI)]0a4O];+qR2VNTnR-hJ[W<h^&N!W_3G=nVV<abY??2#'RFGsD,KYmH0N15m0=$pi#$$iX[qS8r]AVL@7X`fn@$n7/ogPE+=+b;-&]l4.?P'bo;:7FZ>(aLKN685_+L$n$aTPQja`A#.9(tm(YO?+@5q*!PdVIK[jurY0Tl@b[`FAD'1G&M/mDtc7$R2p8j\`7,k%e9dPfYH-XIXYT_7PIS"L57^*!kJ`_h#1>T\mhleKgjlhJ\G]471*LJnjG6^e69+2f=#+.mSb4VKKC2$E#,hR8YNYk42lWO\TG)WAiVQXNr?^Xp.<LF&CS`QATMHS?sIqlVB[$#Oi10a]>Go\dPl:oZlL?3Ht+#sKU_J2SRpjI+JCkW$csmb;.fJ9r81@-M"iVW(;BtMX;>Yq($E:H$J[S_p_SpK(^f_gF)O]<3D>GWH/]PIu:XOl7<(t"'[/I]o@4MKQ9ldP209/R!_W`P@\4U0L#OoiXXM0a"q1aR+_'>\u;Aka1W@:Q03F=5X;PU1K%eC/=ia>FDPiV;p%N3.*GWnGdWBWE,rO!L=?]42Hp_\A^o<5e\TcT/(N2i4`;cG!>/O0BrepA+X0p#`pI>uW&F;KUs"$ld[kECrf#)8G2$<X:#,!*N0mO<<CctOc8CI8@L<\kX_E\J@5l%l9`D_AcuC3`G:eH&"/Xrpf#)LuRCIlQF@,d^V>Z-=iiW+CRmrDc?\IV^M)Nq9FVi!,[!F=[BQMd$'W&AtSO_ZF?e4R/gpF;^b9r"f;'#3:R7,O'@EH8b?*/3f6L[s3LCVlY;Ka`I$]7i,DW#Fg+e9*4[e2sQhKNeZN9M?5))jt`&&Cu+)rgr8Z+U@(Z&ZYB]DD!Rn[p8/ZQo9o[2#U*lWe=+c7ub$!:*IV@B1FIkRNXI&*d8A6"Kb-GL@\D=dnb#aCe^4>>odp;=n%F<Hb\p-b`r:LP>9D,]9f05_IR7%]2]>HK;V<gX-6h^fP/hE;WCgJ\81nL:(52l@Fhdm#0hAnr<#aBJ_i:NM-2D2:2<e`b_`Z*GHcpN8tA\f9&\dVDoJnMBj<@<qlBXlTdl%L/FOLW3&dB^X4!%l63re4&F>s3jqaAV33[E<j6J&Nk8-(rf60P8a8I<&<^(ph8IgRIL,FcpE92jG!T6CikY"K1@t\L8dX50FudbcJ_@B8,S0X5BlYRT4-1@.n.kHiDbrTsV5HFUGg*ur)0FgCoag(hdAcgPj[iV;EK-2u4"O-Qnd3,#0q@HV69?aDaKU+X]33qZdVXDRs4*H5=4*;IcXm68q^?!Go%-]d/#,a^454!o7TG.5TJ1?<"Hs&5h"(?F22*sO>-Gm1h6a]Op9q$9GE$BAKgdS09shj_d@N3HM5/d.#L.9>mJkXi,?L+=#5+QFPo(+*Xh`3<&]'MB3@15aT:ZC6A4B7X8/AiTG4l%7c.&nP$8%+=NKkq+$fCQ&la.0,Ck='sq#l9CSqVPPMLWm(E+E!Y^T5dP7l],M2=/4:MVO:pS"b7Z1HQ(1Zq[-L;Qt,oLN7t#IW]ou=&?^=@-_H0/"0N=2b:A8rjpX15bb._>+Wt_`0/bCI,11IQ+M(m?#m#u)nDkU(fqB91uJFMuJ^MYUnWGa2LCX]lu$X!Sho.OTjie+Ng`c2n&0.5Uf5=#-3NM4B%1ND-i8+C_ejGZL!6g?GR+#sTARccXDS(N_ReeZJ&5=p`_)PI3Pua?,m&R^dlIOauFk&+0JrJbLE[,cZ*@%Vk9JhYcEB-LeeTf5bQZI;ih4-=3BOBT."N,?U7/`/WW,K]Z-W]+'%Mo-)NK#hMI;9_QE/N\(o0p:("^3_+m>lN9S"uYT[\;pp=mi\EQ&P50u?e:8h-4#cC[F1+lC3J*Vgi<]]D&p6c&4`[3b(!dru8&Xkf#pu=K!>YpYXC"qqa/I7:knYC;LRU3;PBsY^iuu!)U,?#<X"SF6q-#h;OW>1@j>^[_#Cumd1%.-*>P")sKXl3G*&gg][r1BkJC<>=]X]C$c&()?HtIAo4PN(##g746NC<S,RVa/]agT+@&2&H0T!a&%n>[[GS7UYDk3i$a@t;/C9A/XYhC7(GQG\`!_H_=QV?YM`msLa<Q+%PY#qF<'g5qm3b?1W&a<Ob*:U`E;lPB.X.63<#0@m1tk%.^ELi#WT,_2T.IcRKS>0Q^s4h>4tH+YbITYN*4o&Gr"13rl26E0]TaugdEb`a-SjU/^r*N/Qn;pbIT;S<)=YtY$*'N$6fC?h_ker/1IMe:&4;Pj..B]b(+X[V-\0\-`;8"Kfo^Tm^L(?He:''M!\!m($+Wm98[F$jEs">&Bu*Z]+XYJ$=W?inCiPQ,$B2`;W--G'*l;c77NUb=(@KrF>s>m?n[#[>'f0hUC.7H%mAN9dS><:+Nd!\/e1Qn_97HJW6M7eo1$Lj'3EZD>%a'Sa;7LXh1(8?=YK]f]&/Y2bl:MR^B@tf>2"6TnD6E=Ud!fc'21l>?GPu-N.%^.]7iVS;fR]r\;tEdKe38^,!<S84,bA]!dTp15pO"f9aE0k\eYXjK(p5mo=/crN`OerrH/9u*.7/SSJ1qjSj_J(ph;lj3@eU*4m/:BQ_(USh<9X)<Ojbg[Va.(P5lmt*4a2k//>%9IV/BM<)loTBL7nbRDgN_`G4dbW7(%?7%s8GCTUg,o.C__I/q/1.$:fb<m%8378'5t\'UP_Up7Iu>;h&V:`OF^B)(<B?Kqs!1(],)j+8SR+/'%WN<RKWkM3_R-`Gks4=Ao5GMZ%X:$$+Q\_BWnSm!u@rFeE!%7ZVb&A(]ad."\_EPtYR6&hdk@W!'O`JiQFSPVo`.[nj&>g=`eD95cRtT=S@$@k_=YQZ=]E')F/%h7R*-su"qiY%g!qi%<;ZG1.=s"#]NWNc_':cl>HEV%9#L1tMo5'YdZ6CuO=b`.<XNSa!_qrRZp#5(>K5QFe*%lFQ(Z8J^iWWuONmYPpo!>cEgOm'n<HM)VeXcH4u`J@mM8`3)3[g$3f\3'm6[j>^6143TG84D!`r_'oP1dfcU,YO<Z%=IJrDmkb3EOJ@5$A<0,%Q1a1kVcRIHTO/X^RlXLESWk@THO\Y[j[g99r82Kb19-``/0HgEchF%]ZC4QsnWf$\#7Z</A5dQ"sk;('lpaXds,AF)i(J)c"128?#?NjrkCXS@?7dh.=j0#CF-2QrAeL/?*l^sj<a.gQd>1p@&DNkP\M9ejAR[=]N"S*V3G<MJRUQ/.Id!a'01JsEd]GmMQe)`])>/-81A\,RabU:s7iqPj*#m!hE$mb?T%7ZA9lU\V4J+#bODpl%m?!<V6TnFc3UG/2*r)Xjf0K$oTX'Z1ChfrdR#EiBYB_T*:E0`?^K[$,*@*_.qcHGXOG`<u%IapM"V"OJhToI1(&rEduF>c'PD_q(LLF*u?:Y,14qL6Y)\MS7ss%_iJi:h?0Iigi!s):m9#!W`Mctm)RdcA/l(A.A:.JY0n'jZ:F_8b!,mMJWmGYO"Y7Xa[0B$m"nMXlX/$j[N-c1;SQ+Pscf_&3"_6<4g.c=1CBip)jo1gG?]fb[$hDfEk-sHtR])"?:JcB@<EPk<W?:$h=hQ@5HT;g?!-fG0GlN[k<DrB$(?^5G]b,P)\`C^[@H(R-D)TaX)Y]s$"a_<R&+BH*HS"3o,$+-rk\gtF^>.IchpMnH[9ODe_>;d>!_@+nsIAgY^'5oNsYuJnJh^J&RiA+kirRNp;86!jBB?Ffe[8`\11aD8l#VT?<pkmaAqe+0__q>J*JMUsaG.gpk+VA=6QUoSUi$o2?00;3kRuT#M1'K_rWsWpVRgP+MC-9'rNZ&nJ%]mN-KLIfo8;UY]=Rmh9)os@ljIF0YmVD=UlF(Y,^[$4>E#`6P_rl&lLt(c4iq$h(d2igM)0ftjc_=E7&)V/Isr&A`je+$W7iNG6<d`1]Qsr5i:Jd(tJ?o@fkpJD+HfW"?pi"D;0X,57WVOBScbfM&e!KXXBEPceFNF\/Gb"!q"b97gg[%]t!i<DN,d:d_DpP4N>/r\*F3[OEP0GtU<@AE4[,luX_K?km*AmnV\]Y/0?qR9)`*Zpn8cZqhDQA5u3/Ni$\gsD*WZ?pEoMhe;Q[B@4Nk^/$q<:TKfBh5L*!5O9k&mLmibl\R+uU4b(BE,4XjEpGBoPO^7QO+t8O,.Z5[^Op.9T+#daLq^-g8_OQ\tgG30PDrXl_c1S*FpR$U4"m[QTbXT"UT+!%k3H8,TWN+jhiLa0A\0-*9Jq$P0K;"P/YlP4mN6>-f._l<8FaNd5>N+g?DFj\F5:37$EuMXh]PdkD1^<SCdgd"+VD@']Vo?+/u9=9Y2[s8S?m)\o$WOog="FinQPD!pNT%0j]7W;>o4-*c,]dm1Be08p,V24#275d>cn*A'eTTp8TR)QH+1=]ubQhda8YR.Fn.V5)p]F!m,o7-jVdg:;Pl7Gl7>(7=r8dOR6/DR;hL%I^3OpNEPX\aCgOmO9tO5oI9:iGY7sTGgRq#g.d2Km7P6Ko_,#L;7g)$qN215qonlG^o5OX?KH`+_lI`RAIcPdX<#hRtl9Zm`E:ERSmSL+s,*4Vc?UM^B&li:9BQAbu-/eCLJ]u$jN#l]9,hR&cpWr#!f)"-NQ/dj!8<Lp$VBd:$X@YF5dheno.TYf8.IW;![N;q.aLp<0jCkE:V1F>f:)F0a-B%E=>._sa=NRmAH>fnPt\`b4Tp;'HT+-h>kr;/\P2(]]&mU*LF5\8E8]?\TPWk(tUWZg/e3TT1er)HQ4?Z<geW$P9-D6A=X;=ae[q$+os"`j!:J)ZM),r:IZ<Y"?["_/`SfBRq5NQIG9Y9hmYB;jIBs6%WYZ$YsBrJX+d_"=(p0d=$(gA\RJV(L\Y_6GtoH]]Vk+]e@n/dS?RVMVOlMNOsr9kdrN#7:=-``J_BO-!d8L2f0>F-ZK=Eg^h^aW1M(WOJ%Ve;r+<cTbG:VQcJML%V*hb/a7]Fp``[%E)K,H*'Y;+V4Zo3Lm4]e/h*<16h7WtRXS1uES:oup7M,Y*dMYC-rJ:ml3:NRoF]TM0@,Z>PmWVKDH>t%N?'FRjAb+tJXYG)j70R\7WK:Do3h+`o3d$07>p.SA>g&2TX^LO^b),!,\CCN.92_8P9qM:F>MC+S*.,PTj80uh@9TE%Y'.IkA:"+DHTFL1B"T#+H%LB?1po*fosSA\`o\JWPMW7M"6Zi>2;<*%9q1KS1D/%",U]g1HL7k3A!c!S#SsBe9K\5i`[4Ta)QXnC`VH\Zo$Z46)-AB'A\bEe1Qo2R#8B#Hh8Z9c)3PW,XSYE,91d"$Qk"oMH`2n.Bj0?[h&e7Ah";muBl>oAAjOaDp6HZ1dR85dg@;f.h<VAYBA-p1gT^%3PJCS-1d!h897H/F"_R3E69]m"p33@D1[[VNQXbUFp7V'H1(#*\PNFNACCHjQo:Mjf"0pq%#ZdGFhY:,B)-<B@#n<s%XrZETpg`Zi1EhcTX@Do,9uWb0P\?`kYblO[)TY"-Q)J,M)tknAQDaj)"3)J/o)!'h)n(d%2/mN<`sDa]^+i,P9<HdWoGmo+2.B"kd[O*YgDofU1C)IXQ!YjaQJ\C_Ir%c2Y+EJu*$i.Ip#<H/2]!K3#9`noQm*XQ*L'f5g:s5d9S1b.`7)0MB5juK*gk.F2WqAJPhnjoBuu^%pskZ`Q9Ob5B..o&1A6hVAheO<hnr2oh.oe/)H=snhI2%uQlrFB)bOafh&@u4gL,-MXOt;#MoO'pP%o4&)6$\pY`H\"29WeR1)!uQBVLfahIe<W"2.WVB.,uS9-KC%2t.][#U8"J1<OQW*h/?e"+<ZGp>*gJP(%<QihdP<IiMQj"0&)Q#\Dn.PSUs$XAIlkoN`ST$7VQ#g1UkAXt<l6#)%O@PPI"lP?imnBHhpB2)Y99g#+Gi*NnL07+j,#2eMF7HH*fF"JgM;9]/b0AUXssp*\bZ`4GG^2aBSuIXU-u9,qCS2?Aeu)Gkd4oWa9;YZ7nC2AItAIFnI#)YoOVa,^hLoIWWo`I!521k>m$PVH"_s)`d^9(LP0o0!XV*aXBSotN9eo[3t',V1o%hj5M1Q\WU+It0<[YcY&9`B(KB"]-R+Y8oW^os$]Tg6lpkB@g?i"HV@6g-FQ_#@$n$oIqHjI'\D3os;t?`*&W[HO&f&Y2pJ!)tGimPJamo#sW07``%+W1Ba^VQ"<gCK^pqh1)hc"I2)^96csVR2ZUjoP'am!YDRO&2^?XI2EKN[#+h0l`#.1XA)Rn@A%U+u;6`O,*tg?59s+bD*7EB_)9oWFo@:"LY;.!31E47K)lI+&Y"O8_"[SiU"\[W]H.jfHf+6<QX\i__Q["><H%j-QAUb@)9QcXIP4LNqXjBb\HkIn^"ZHq]2$Ump`k"0>6<4/ho,j9%"lE!M#m]5!1I.^5"Ng&%hluIYN8U3p*FMk2HH8f\#EjLHX5n?FoMVX?X4@ZA*\M0"o?s,mAr95P)iUR5*>$f6"@/JSY2t5%2QcHI*I@:06$D/Rp7W))hr&4*#R:YG`*<kM"0#)e2Ntjq=dM]M*Xu#<o8!t5#MA53XNeUf)-4OV)@r_/oonF[Q(*U@)cEE"2j.Fg`CfT@T.:<8I]9h0oL,U.Y,L5g1sGDU)5s+h3*g12""KA\`]1np2VCSTgT+0,X82H)o4!UCB<(us)ot!e2#lj)#bm/RpeO;iA8"@MH&#8T"(`;nA$MOb)Q5Rk1KDcF23C9BQ.>eCgUMurHm2LoAogR=AYHT%Y>l=7hp["GYeJ9gYSR=L>1m?*kCr@+@lkpCAnS,0'ScIERT<fM,[B:1]3>O_87bp(Xc5=3`EcQ&jUW03WtTbnJ^X]f!Lc,6l7MV&pbD";dls@c$r(%E[#b+b]+'[T4e':]5eco$jW=K6_Ye5r/X_Xb7R!jR>1u145Cto[Rg%!cf+j"@,2"+XiGUuFk:*V`DOu'XFHI5?7'Ro2c,O)!_>RiK*I3bHlK$EIX`TJ]$0lFEpak?f@V8SCmN/&C#P#-k9\E9`3C`<4JPiD$9YGDI+HYcXd:cD@Q#VJ<.Tc/KF?&;(peFA+[g0E1o/fNQ_sbuj$r`L_F(N'*Wp?AC2!^YekD8#H$QS+WB<5F$S._B5dg1l*97^3:i,hKmYoG:5Q0jcI^dE>m&k%FhKu*/Lnu+SDNh4ACV>Y1gqXQaI5[3G@'8"q&j0HVT&g82'AD]7W=Y%+/eHhE8I.\T-?.8]NW5J!E?2L'<pRDMW3nJN.5B1O:Y=@@-*CPl(mp,/J];$E&^<<RG-Lt-;(DsUFJ/%bj>C7/u2Fni>6)MG@ki3S%*>p%p9F\,B`d%<(:^%,ON'g]mu/dB]-hQRQbe/aDamg`K4r;$6Ri<:%-=@fb>l$_=$L6&e&8p(:>>'>J.=eAuncNWU"=6];;oH4HT.K/KeG5ep`\c7jJ&iXd7<[$\.b44L_I\&N7J`'Bi:O\u(j3+TLt5E;FL<%[[**d"a.s`=]k1R_<VY(dpE+'(Z6q=Ad=E.i_d:B,&PA0?09bqgl9HEN'QCIj%=F*gp\VSDgkGH@JFToZ_:TiXdfhL)[o@n`K7$'tj0_Ym>cEf;ltO8*(U!`UQgi?l5aKWum"<97)"c-<Ro@U*1-8M67s7=o43A+dG;pK,k#gitlQK:p<"YZ]9i<EAA2SbcE&9\Af4pt4V)+=E5(Gh&fsKrZD583K5HVN;Ac>R_?(.$bCgi/"5CKaShA(1PH"%Y6Cj0&Y>7b>%bJnb9=3Jhr+!80ug0'TfQ,\DY2o7Q%F'.ZDOm8o_o4\Y#%L>3S#c!)joQXB&7S^S'TUZQV>m=GM^[[d3iNs5obm5CDYZdga-f+1RpmC->)Gq1#Xp'"Z,Hp<Qg+Bde[N9XO&I9pua3XdnK$JChN?9sLnn;[[+oZZ<X)^`DRrBVosP"+7W+Noonq#TZP](Ds8.EHd2)MfI+156R),].&KGEm5D-I6cQV@,W<+W4F>UAmM:m_qsR&]nln\1>4XSC6uZp#prsKe="8i&8=P]bq=a2.\C(d_jM)IB=@;mZ$+@S:,/5\QI!^hPM1>Dd/isF`M'u6e+uo3iXV@Lhd/Tn)=K3^)15Q-6IL>_X'8eb3b+Hl$CF:gds,A+p:k"@amL2.Oku5]c4/*eXb`]#RJGc3[!8>1cfRN>bW._lC+J=i\@iXD-a80;p?0Kuodc1jjC^)Jj^!Nhr92V]L8_^tHuq?gRhAsRl:WHnduY\E#Fnfsq),>mb>>-ibDmO;k?&%s.:Xnb6sRa4]b4jeU'`-n[RjR`:u=`<9gj&-6Br"g&WAM<B%krBC@G]"t:ENE;[lgFZDp%EH-3<U*:$]HLY)l0VScMQu)):+0l0H[E+Lk>@M[@J,OV4]j="*E.Fhc[:P^^Ga98?FG243XuH24L%-S;K>9qnC]_4rT"NpRhD;)(99D!HPtC<;'l<uLH:XcT*@BYc\Ss)!C7Ih`<'Y^psnh7`<$cN]!O+/Kk/CJ)GU+F]uFGj#p:4;54Tt0B8Z\E"2e"rd>e9(2ef/`5<"o-b91:%]qgM5+E#,sNJXi>%Y:[SE(Da.j-J8*WhL0oM,_"/155jN^S&%=7F.SEKB+[lIkeZE19fQis*ij;c7\Ta^T#;/k81&NM45`J\K(=r[:q*S@%$h:astZs)d@MHg+%[eDaf!7fk^aOd6V"n:A(&l,3@&HhLPtJ[AgH1FY95Xpi&g6CH"$91W$L*CBcBV2a5QoA_1XYGj?k`pFVW\Ci,fVoDVRNmhfi.<O)5/%U*eZahu@GcD?]g\KV?`I'e/'SqUE?QHCWCO,+WD#Y0qnrQIuK1<8d`CAN<eXb9_N9m\/thm5@OEW<E!a9q#u&h!#0o:&opCL<I)^23'7:.E&!sh5HS*dN-[:P9b"2h7h[Mg)+1K$RQJ^oMAALr\d!C%dQhnQd8(,6#qU'N@iVHC$CprEF=HD9p7Q)]'7.T#6J6;gb.(aGl(F#rd"K&]Qk='V,9<0rC/*FK#qVfZ0<3B326#+K>n[',pG]I/i(6&Og!q+4i@iTG(fr7>md=<?S7+foT1oOanVJouT/R;qkV9>9OGLKo9"UA.3n@KI[!EghoG\a,08prpPjX7EQ/TnKH"2e,s6)&2betAlnJg$Pq(gP;-3X.X8<O*Q8Y^\u$duD`Hi_h\!Nl8;aeAHKP2%YR(p(f(@TVZ1Jf0.h9@F#>PctXW]5-[pc1`HF8aF_hC,*T9s[4s-K4p.etLHGJ.L5/Vr#*?/AT\,-jVUh2a5T49YlAN"'\.SZij=!t%_35qg7%LJTbe]J;JqS1Rn27WYPZ,5]`*,K>GXF[)<@@8qe1*N$nB]K]:6nQmsbfX:%ai?A">ulb>kg&o/ugJ4]+*+pGuEcV3OF;hRH+Ka%U.RWAhH2?RJ,I)V7lWD+470^(n`R[fN2I#FB$)@qqDYngeq1O+Y[k?J>>7n>0oF(C^3Hl`mf8A_^*o[L;&9dT\q?V>UCdbZ??233R4\<T=C$5@:2`cQNmgjq!<K1o8Y5a+H!^%bcW(:V6,-4h4^8=chnR8f$`QKfoeh]`S>1?1%qB*%//=3K_8J&"\^rA6\BiS/"))^&P<^B7&[akdG#%6eB%K%O3""]:Ii8=EAaPK=d@Xg$0@[^F%_:8$<2Q0!jj:-p?Nn7DBdlpC)B>h]R<8p,j'o9]UWECI+R`MKm@Mjk?nZD!.ACCBWRlQj=AfFnAc=G,6ohE)N;#0R%e8AC2%">`r&>:1;.h1W9r2ha4I(?Ms3?oH<Xddqi!75ju`?u\@BO)+n0?;FN.?@>tbKS#7l5qWp!MUkT?G0[d$mg8."qX4`3L'e/a]cf<K5HosGJBr_>;qRR!Uiq3TjoAsnl_rAjOp-iP!to(S=)PM%1<Uq]J&/fBW$P,&2la6'PL!7>s24P[O(XgrX);O!<C!;+k&b.Rh6\(D]=/T0VRT2d18_&aVI4`,m.:P#@fr%L\CB/2_83ABPQb:.3/0Z-)`L\XqXe54:A[?uu+dJ)5rjL!q`&F@+V5W_om`#1[M[284Wo41LKBHFnAeh<NiX(I^Fj$YNBu.='hdU>(nl)F[W7?29q)&ufq?iaq:R4A_*jcCW&*f1SR`H.3,AK1-Gt\eO\$q`jBmMb+M9!dmiCk>:4e*E>/LSlud7Vb0/Jo1?A9@>b\>L4=3%An9Au#&4NI:5`46f^8qOeIgu3-$_P-u>oW\i1g,q(Hn;j03upUmC:M9Z`U\)>8l;\4>1V1JiP.fk()Cj+4b$p_L(cme*4BQU78k4+\:=>4r(<4ZCE:=/pW*DbHG"HkEkG'f;9/h^L[A0KAU.5VI<c^6ED"JTR1-r:efYk>ZQaNO>P#GH"mGpko/@>+<a"^1M!$k$atS>n>h>#S'#&)!Jg$ua+BTsVMrk2%3%96*BA@DpJHQ=H]&G#d(O^[XDF%4O>-RAmpJV.#+Kt.AoY4!o2C^qi)g\^IRjs.cQe,Pe2[A.9qD#mF+@pEH-!)Mj>7]nDK.fPoT,u[g]?B:[Z_"+;_k><h>XpYdIOZ6^f9Wg`a/*S4igM$MY'_.1A<+!_BX%[+G2m^lhW[in;U&k.XI]5Q[FUo;iB:X_]]8j@87=J>>eX>J*']&+qCb.W'2MkVfAIqq-Q$t5,fqY[GLWAFgMB_#\&aucl.RMVdBp[9CuF/9\bjG'4[/\TO-utJ'qK^I>>'>`Q"B;>\*ugjJ$?*kI&DH1_M4Va[FC<jmUR?4kO;(dGHG'Z[.0slPXhB5&?^T8jI`J2cDI7Y)ulf'oW#lj>Fn>1a&3&=Y6[5cJnC&\i4bL_$DTqui)i;#+6=m@3#Bk3X2a8*]2`s$8n('no\-k6[X%ZGh`H:IdXb1!1NH=.mJ<K@m>mZQ1$X%OP67t4N#ag->7P>52>p&+q1+JV'Ib`2<8u@I.Sa6G,J:0ZOnq\C\*#7kHJbgY35B.3ce`OG[a:k$Jp\%MEOtmnfI-;&&7"6jdcnN@il"@[^%7,IATi!8/85Wj)5ff^j-V=,H!-p=qP!c6/I/'R4\*emB!3ncOMYJ3OsbHWcjj2a,G+`?q442)bna$>^(e`l>>'>2o:hgOsbG2\rng2/.#:@bmX\=*H;9fZ1=TSfXs"n6JMbhJFkm*_Aq!==&dZ6X+\K<C!m>b>fm@DE9:(3Lj_Cf0.)h!i:T8<ri"Y#`>>>>"?^M27#E%m/$Qi@=Be[s9loU-"pPNb/4`1^W+[-%K9KRQ3A<mhBa<CL*'a8Of_9D7H>eA>\[o+2jKnaiO[%RI/g$]ph#dRA8'q-jb%d9SehlFDX_[>>=6ZJGo2&_,Ibr6^/cs(r)d9nT7[:L\Q7)\-*KeNI\CBWiH>]c>9/!>HE[LXr:lN8+AYM0A,4!A]V@t3^NEG#Q29ehmfu;B[KN\LbtmTC5PQ;irX>1lVK]rSVro5U7KMKJHbMFR7@YM1[VsZTD38"L&L[o&RFa/=JQaST2dJnf2`qY^ihb[dP7BL<K;:b#9j\q3P5o]V<=u)`"a5^uFJjI(q[3f\=rIrsqCueg<ZkdPjV<Q^b:T25)!"q,l.PpugT%WJ+,S40<F4gWf+Qh=c@#l4m$L5"#o-HL%4;dBk>RWWX[s!H/tVD]bc%7HQ_:?,QBA>IW\Fk@+%k5esUimEe;CS]%)l-sgu+,DhXYDY$3@MegeDmOLTkAenF,;?X'P"h6I=_%ehW(nUo+LFNho=5Gh2Fg]BR*3]k!:#D_?[Z"?4\/;l(q$j;P"ulL+es'2G1PQf1Y>Z'f'YNC^%HlkOs^oF"f=.<Ml)ulMDE@f>S!0B!$n:tL5mb):*_DC9O9t:3Qr1?j8]hBjZA:TieZ5j4DUL_,DW5s/ek"A+2iR``_+<,almYmqXL=rdW!>bg`,68\,Fi':J%'ITMrd]g4l5SjlL4+rLA&b(6VN@TnlU&!L^&-D6,B"&VNq4On"9m;&Q9c\h_j"@IXG%.TGu$7h%W_80EKT]9I6UHtHpgDW,*j!DRF?0u]n$WgJi<"AA/OrjNffSg>DXui\-;n5*ZYjj)9O1<8l'=Qm<GVBQZmnf%'=i/j)jHg<JoLS\U\2bX=noFFR]7RY1bYr'K7Vm28$RDjE<hS6Fcg&/<%8Y"@4Y'A2pAjpW.DO6oA5YVO]:n(Wm2oUELln.l8>>>>\(]+&73EbKAW-+/j!^./:0>W6KkJK(G=?nuc0gs!N+T[$h+Pca<Rkp>TPgWL\hos`a>/&\%\R3'8&n#t5iIi>41_.Ra$\!kH_nHsZ>pH)&X2@k`r5&C=C-[>Ebp5<kTY;FZ=)ZOG-h:WeOBiXl-XHPfd$<OEGW!8r`D'r&oH]N2;.%L@318oQ>V):l"?/4?;aTCkQ@6=!M!TbVX&lt?;uM[=5ahVZL/`l]jo=+bms<K`O-2D?'DqAuC&8H"HZ<+@<gW!Ri$;31NA*8jS&s<]/'7sp)>K&!1[KW6G"[bFclA?1YH1HBcPsHq89S%=u<X?Gh<WVu]#^j\%/cKs\Ir&\e3@fjq\(Mb]&a9'5LBc]nYT\FFij"n_+l=N:VdW1bU-qa&H@<l-fgfu;/7)gC)?;B[U3ZjfDkBD1Pmu*>QNmHS1#$#nU:k+r"S3fG[S@T__N+hn*[CWY9m314E>`r"5F@,i<rQY+WCfp$0DD(L-#0u*s5W&Aak^C+t^1.aZR0HMcXU%(G3H+`/5VPFdU$h:R2Xdh4Jj5h/4?lLA1U14h7=5e*T"hHrl-%;kR0"f#/#?$do"co"`D,^`Qil/l-Y-&g>d]MB;hB0AG(E<NJ'H7B@HUD@*#ir]b()Adb]ls3m:LE%tH)Ftt1jF!Oh*fN/a^@?\V!i0LFoA*^h9_o!jiCtNgd[%G9^%c#?S<IjTj:1Wtr,[+q%(\*e\^9`V'd"pG12":g]k]:9_H';e*/>O<`A=gZ?2^:8lDJ;kDSY!Q?3#%*/Ju93ep.nIq)Ig7+%4C)8"/>eU^q73'3aln/YrRGls,taR'8*Zq>>]>!Nr7M`3O0p!hF4;CVR5GO0Dq:K-b&[<.!Il@KZponlp^c+5f>P\]io>\';'+Pjgqb+a1'"DSot-CZJ:r[9=<ouY*qI)N2QY&Sb+hc\E9KG@;riaktuVucJ,b[_E_lfZ=%Dd=_\HsO-hCX\f&:Z1',m],,JP5_*CDY>>'>%026VTuM"9Vl`37YdI6.4hGf3K@9:`]T(<0Ng&4=C-6$Uk4i[V/=ju@Prb0,NP$(,I+tpe2o]C!Nc#P5Ai?tdUMXqi1d3At5.oQg=>Lcu0lKD:gp#"9gVcC:nXZCCkC)H,P"`(4t9VEnVu'(709X=JBTEu7%iK`8-FN`^Q,:1qbhVftCu]lna`'U3fugIhd>>]>V=stVc)D[eSq;5Zj=:luAo7S^'[tr#E./$sG2qgg3$s@D"WK)QsXc2^%`Ks/J0X1.,?/F$\>/R>)W`J?QHhV(1uBI.h$`a_bf468>n8:(tT4n/_+cOGcB7(3tO4;ti$c"1c3g&n`E\J[Au$3E3'M`8IfsP?pg4[S)d2LnV>>E>d@.6Sk$]rG*L(Uk2l7CM'1NU;b._j+(Y7t.N7O?(ah>?HR>mRc:go!cuD^LoIdMfj)[]#^;.ZJMJH_hpL@#E2ZbL?MDpL0jJ@NmgYrSRd\D3=[`%P"e>8e%(ZqjT7=_-=n#Fc=4_E&]):Q"QaXJN@p,+X=jmmt,#1g?69-sFbW7o2]t+^F1Phg3MHUuF!TbGV+=52e].5He02VNQj5K3pB,.q`+7KIF^Rc@pkdB+&FA\*!CPbi-f7+j>\(%%Ld"@*7E0u&GYaH!VG=#7uLSq4qIAUG8]BZ2n0TROq'9N!AS7`e3#D#=iUH+:SB$VKr^OZlc-K\>>>>>2<uuD0_C+#mCl3-Q]f*tT$gKd43N>lhsL+G-=@@cKd0;:Z/pEL4S7EZWDd<*qWkn3E*0qFlTNr+h"6t2eGWh3OR`OOj&klCC]446,5`2DbbpmX&1JkP)P4k,LU[DSX;Q)[`G*8IVqf2hT/G3%:]%9kpoKhrXiYLGW&:G][^5DL4aL(X@+cE+C_s;Z>,VaRumTUuhe5L?+icf5g'n#[RlX<gh=%+IZd@d/%m_tF,iZHLGsj7'7rS!a$)2FSf`TImn.@)^`G!Cd\U0E+P^U8%TIs?;;Q@^t]E$d4.N,C@/6Ypa&D"=tAKRjB^V?rDrt,hMkRAW)FU6Q6%gt2@@/#P04\"N!.;98Yig>1#TCGkp@OQOKfQZ\'/=c"(Wrg+\Qe^2[>Sgoo5;K3X5J6!+,1n\b-mOV/ZFuqBN.TMq^3n4.98l'K*lCN7m!<ek+Z)RYre>hm4/Vtfrg3?@btgAJ:j5^"-\?:`ihP`Mf#+Vl]e!.+@?=G>I]t^^@1B^\NO-,A+H71%#lFSP`D'#OIG6Q0'FLukeE7[Q(_Z!-(Bu@0(:L/ml)lNJWuiUPdH,UU!^fIg4kCp\8?THbOIX^`eYtVsB'PlRH*$`eKs"k`'@J]:#jg@TDYSI@;1O3dbeU+*jpq3Od(Tbg8C*0M2+HejDs/Z1L#>o+YR&aBS.mK*-P'=8\uLlsY5t(MSoh(q68DFJSBOcWAeV9?Cq^K.^JsbWC:4V'lZAN<aZhN[1todji6oM-#CFsZLj!Gem=aErWAn"*m0Yc@1B@^R>D-FO$oIro<._eES\L=gV5d(4<MD[duP-[R#>EgB#75cObGDQB,"+F>9V%=T:"-f1:W_s]\M"<PJUA,Y]5olT!7L[K@KdNr,61H1ZMHB5<)bjlGWgQsJP^[9'iKb[0@9g9/6Y\D[7R([m[BE8<p*Z/.JWMbJ1>o`I&Gqdp6[+P=C+OQ/16cf==E*e4'OOgS;n[!Z<4?$2u[r;F+t"9%$,=sY03<Y&5"fm00Q/p#V_3/0t;t>ncTqBLkuB"[,nn^T500u/fAaY8;3gp]['-VB&W4J,0-Q*rW-+=C$sG,7(IurHHJ:pX[]IOle84Web]?DKSkM8n"'nQbi(L6drPg`O[3P4ZZGWBrT*rng,.%LF7a1omh)\Qj)&dk1lf/$0fUWIX_-^K.f@669+f5\L7lHF;efZObeL(I)TqVp&=:757pklb+4aTkD9A^CkfCif5WW7!bFnU2[Pd8kL`Ds3Z,XV/]+\Jo$KmBF#&U7u&.^><EcdN_`8V70Gj>U-ja07ek-o$%AnG<r:)$a$_sYYkoM+RulH6%nW@d&qLNKPf&_]`S!GY05c`H;9aFJbZa%>?1+^tlMIm'4e+$X"F)P`5Zb"-#lW7fQ-a9tJ,4eX]5.+Q5G'tTDnBG<`du2X1&hr8(7D>Iqcr*MMl:(u&"7GC4`\(Csrm_C/R*)"lqbmD_qn>c,C4_YP:`]u;-ScEk*[\2Sd[kOd1LC79N[Edc/XW8-hkA44T0#Xus#G,qqBQqN]IrYr4MLd:k*2q35S.^\T+3H?S;N<qV,aX.u]aD#)Zrp<N2=qB5pgtT#;2U#"p:>']4-r<%e$j`nb*\eL;l$3UnkFYC'e;sr50d>FgU0To?hBkB8ehZmsO3Oo&%Jhm[j)Z2YuR!p*"/.`m1kYHVqK0&JGh)OLq2^(VFPnl(&[!`<_nO=jk`5trIf+%V5Wms9bYX+1)J6Gec%\IIFZBKi2DV5SDrL^;?L68'Npn%Pq?"qu>]*fuuEn;%Hbc/GPAfUTI%&PXEt&R]'e2F5)"W+%UJ?$-7KNM/[&D3M0KH*r?rLn-'KoWX;Sr5&k4YX_M1"2=n.BSF[_gVBlb+>Sn:kOd#HS7$gOuc>]r;IOe97Lu?N;gf%GsCL>_cH)EB*,D8=f;4c:oYI,:qZkOtV`c[]]A?$IOs3ff^++^`8Oqu1MecSZ(&06YJ>P#,!I_BM&09?G@M+DUB.Ig#oY0qK'DgVW,ErrA?iR+.$h-!ZKtDs$Y!ufdDo;AHV-LWEP''"DN`BENMiagA@O3H3;f?cK"URXh,%Se,panp-p2)0/Q(qd)>FX6=&nO:Lt#MX"n,cVC,C/j[-+$]AY')`9@*^SWA#a4!#AgEsch3F[Z/Y?$*Cm07XgkO5F'mq(WOd4_,qYP*:&=9q<uO^IaLB(*#H<Nq8F&c_`]KdtTGu$3q9+\LHJ"V7',-)FBh3KJ4G`0g`bsk1`WWp/$+i,MR0]MQOkZ?\2$(7YA8c%h3(bd0*8)hNg*"\jQ'Oo]5AP.6Up79ngU+cRGdYLdCM#`CRlTFcJeJW5$7,%YH,73+\Xk'IniB185u[**d"q@ZkiIU^a!46%`7aGIsG_bAQIH[f1#"RQ.gFJjk9$SJZZ$#C[W9=EkdF&61WXY%`I4LI7H?mQ_JH^L"?Dg;N2B%d"qGK*/#O]'(LY"V_im3S>b`#=9:/eR@$aZmFY"-T_tJc41AN[em2hVYgUF"gCE:MP6CiPL^Gl#bcoB#?/D2k#CSABUEId&_4tEd@/k7,bV(A<<K%g;[H"J$$.iY@`/WdBenZsG?&2SXsKC!N<MBVkfcJVhb7pR]]C=>T@NP>F9>&=^hH'kt2f1#:SSkDt)@BRT36kBS)$mEM(_%7)bpG12]>ck;BsV]:6[%(PL(0>>]>J(kbD2CQG^`>eoiNF5m)J>!/PN$VCEV=61GBf3*dW/-mOmrEp6.7EFjnMd7\77gB2ISJ^7e=2gSL>/R>g?T:H3KNIFL+rK6c$T?gb8Ho_`[H(5S:/CRW9B1o-M>+.ah,B:8Y)fGk7rpTg&3n&Z>6T>@4XRouQ5=7CV$iYY"^ZZY<%eq'$fXe0Q;Wui!bE"mh?Ujd83B]V*a3"I"t@fH>F/*=BGg:[8#ug<c@uJr?6/V2>N>>mPtRq)7.+V'bd9hWDT->dSH`VWr<g/ICT"1h\5.Ro]Y,G_pn33:N>gT&HjP7g+jF_ZD[:1MqU/+ri7HI2&im+BGi?UP/^J5[kp5+Ve=8>4pT/ZMJJ7q/C8mdt:Lf_OdcI"[K0PORQD?GB;-GAXNZ6sKC>(:/b^kFZAJ`V2Z@Z#-ng0uI&@j!-3^cEI,_=R4!MCjn\Z]XF@kIBF.75R/46>Ra@aDj"(Q05Yk`1$Y`%X8`36jds_D>!-g<(`J)`:8s*KSDj$jCVtOO.+c*3eu-":ij^1As!STCj#cX02CLq2"AQGH.o`1+3I=d7*WSX2LiKo#i%)<-IJgSF2`q]Y#j!ASdoD*[J')FPr,4c<E<Z(jF[4'6JoPu3@3sCE:DG,u%.Rs2Bn[*BUH;#Y&6Wm8Pl,WA)uTcTqZZfO2qOp5_q1n%0t+^YE8%%sX'(sak.VZ7AS/#?!:rjc'<0L!sTaIp3$I=S&[o*9/q4$f.ft@E%$n>o5mWgnl..ifo_6$0kEV[_X"Npl`[mST/96K"\-cu,(%lmb`j-9_tpA%qkjQ`-3K2j6"WCq\sSngU)ShA^]mV]^&e3T'](qCq*3V!Jmd-P$lJ"EVQC-mT/A"Q?DcAmiC#KWkCeaoX@JHVjsb?&s6E/>>>>2A3e>[96-/&q0X)R1-G8(ZQbNm(.`$=?l2$e+BEU.:R&2[0SDMTW.H()Oo1dJLk.C>\Ch$(HNM?:?<e.p7"(`9_gsc,JFIEXWP4gKAi%lK23k\I9`]0K;@Z#`ep/6bar;u6ARpaFRgq26:o2-#VmLGl\@LR"YW;ejF&1[%:j#)O$/0*<'E(%?<Z1-_-)g10_&tC7cagHO`jVsOm,hhIdVNepD:%mYOM?;I<T8P8m`Q71ig$Mq*k@XWQ8r:i%^<i1R><DIBE_n`>%*FZ>"ACu(6U919X[!20T4blYi*"d(=kYUC:k&L<#14+"Y[2;L>Mb_cD05/p@q@tX(=F:A'TuNL5L$PN!.G2TJa77>@9SY"*b.,2?>=FX5/BB#s&@!DE0N<]k7ehV?HsnqQ=>;DAVSB\ZB!2h6'J"*$gk^<l&YpHpJgcoEM`p9AgA1]d-G2GO6%^1`F=]gD'49>(Dm^2M0smeLuAF.;f+gW;-3r#[2_2I@Pl8'=A0iZ^QO+gAh/C3)XsP&>A1#_?IE)ZZ+X9i<V@GDG909fpG-sXJ/4j^'O^1F/+WcF4H;Asg6K_egnFEj-ATM*=0m)7[;E-p2U(@q"1!.,^!m)r&t#$o3X"L(r'l!8*40-"+/?b!_d2X-&^=;DOAr)JP9XV^N<T\e)IcA`eIe`/iZ='IdiJ"'-j>AWpYgIBg6PhIVfHO<lWDaS5j<<=K!hk[*MUpQ@C0`LeSc5k3<WUV:eWbeF79@cQbC.Qjm/V1,he:R)&0=D53toFt14G4-Q@8=7`p[fBeo[O-r,kuifbcN*QLnIZf";.<jcb"(tXZK6n&<!X7acb]?^Mo:/@?>.h3=/WRtmQOM28T=ghKs0mD,mV^`JF$@AlCfgp.50G@NM9I[NukRjp3Q'3Z#1+cSR"f?(g_&:R>>>>OV"`LUV'j<0_03f`#*Cauu5j:Z8cUn(9Qt+HnB=q;,-LHmL?ciS2_K[k?]Fu.atW4J\r4Pd'sFY]qPh[S3h-)9,j4A(^n1l.Td`:EVEQ>(n_P>.^q2V%Nq7$dQ]Hqb)q`ufD-t"m2qnccg>!]Eb02g>P>L-f>>'>03/TpMo4<l6RE^Ct7Re7r]i@(#cbYif5Q%k5^?8Ss)Ig!UJUu-]a`J/s\Fk$.A0*gQrE:0Zi$d.MM8X\e75!fLP't7+>>>>;#@\"p-=]KOL;T1c/&Z"Pmm(4\0FeRaHIFQj%`%0U'O2@SJo;,N0`YsG]W$kE]F+g41T!,5/R'p!eUqhS14ASaP7_S[>>'>0ukR-)5G?HVKF?Cqgl$eK!3nP:\6%p\#cL8ne45T+gH\WGAn+iFl1)jb5IfHq7(/12.8"r6f69TJqrrBm*csF9*BloAmM?U#4k/]h.!Fhn%_K<si(H?60W#9PkK4VYu4.k0Xf@C%&;+qd,N"@>sUe+tH`%V+NS[^g>>'>f_(^X$G#Z>h06=2D^l-T^N1SqVkCOR&NhdNH_\3c^&?scG;;.ZcX?uZ>&o-hjOak,C/,HC&c*;*<B6lD;S7/Gj1ENW27iPi4J/N$d7i=hLrC`"'"A%3ImE+s=#:BLD-V0&o:i4(,>>>>nAK%pQh".d-I>s(sp$c0:l_PD9AIh;;#MOenRFapq]S2?e&s:iN=d!O-qKq!BoOB6up]!64>/K>-hm8Cm,W\3sR@HbSmHD%XKioC3#B(gS2AAbtWj%1K6-h8ZLd<\j:<u#YOU$!QYbIn"Jj9c7,hjSeZoD^(.G&RPOm;I)>RVGaV,(%I.kWPl[X`iA_E/f2W\<%S\7)().Z:gF@`"u+\JBE%gV1I&m9YB>/f]`UV(LXL1V]1>Ot<N?;_h-=m=,+2'_2->33,aDsu*A_bh9;8.aW:&hmBE8jdWJC.u9H&E@,KP9:q--9J8@r9\,@flZphR`j3t0QPW*U_GnWIlbJM$h"<%:AT]ke>j`fBTHeh-f?9C/[VNhr4/@$fS&XPiRKjSqFU%J.^YT8)YeQE25SEBbn.)nR'2SPqu87uq=Ed`p"OdP)Z`12FRgeD$>mj>NaHujc._$f@bo8Nr?Et,sXa%+NO2YYhZ$eht?ECoY.J/2HgKKai0RIUg)<QVZ#e;b]eL#Yg:h=XrM$m0mZ*%Lg>G8HosU&a0NB0"q;%u:^*<ML='BQpZWP]7Q[-#:5?]t28u*LA695/VKs_%Af;#<0S,m\..jJ^SkBT`?uE9L'"5<)JFHq,"Ca(ld6_M%X"YJH\.YQ-ku_ClX,2WCXh8D0e/A)ln%jT"\\<s\E<>>]>o(<!TJp\l?3E#c=X(P@2ao&8dAW?TdoIYZ*r#-<RNP,i'J8@q(h@ofWO"0#Ph&[I#FETZM=iU&GWg@n]K>eH>O7Keo87EAG^_O;?'9L2K$*IIIn&_rR@0QTc@YH)eN\H\[@1j59>,c&D5r_Fp[I%+2l_:JJ0h*cGJ5#E*O/V\P%/T_U-[ad6i-R4!*dX4(bZh6+!s)mU+Xb.$[5?E[c0[sud;]U7`,BUk&f^%]Fg]^F[2f6f*^Pj]tr4PEtV*\k4`7XQ-ohPgdioVM[d:aj.c/,CqNU`jA/=-p*5/a-%r)b7j#D,KA`K0%(p`%Oo"cG6:NO:4HH+r-si;M#,#os*u;)38uu1IBOQgW@r_c&6C80dk4@_5c-N.1GiR2a(r8(T71(inXDR6eV;Apa8HIR*aT?!Q3GQj!eK%%_;F4_`mn,Oi=cJHWq)u6+Z\;`E:O=lI,g(f>&K_<\qH3$@ZC);ra%nBV"cOSpj>[&JDCF`YuqcNBP>\Y9aB>m8>9l@LBlS=pTT,5ihTe\4\n,$DaDmFB/(LnXq</r#-qD2dP$.g:oE09A?q;5J-^]g(=a`G7lf_et_N>P)75p@;83seArl1J!HGARl.>H4hZ2f$.RbbX,XB2i'liCSD]SPH6fg5a6+">'"UGO]C8`9"h?dO`,Opu=/?DiIXAn5pP-f)bq_lO<pRt"s1k:WoJTCd:C$IN8>?O)?@gn[6Ob]>,+HRmld)LPRlNJ_O_9LCHMmET2t)NOck;fH=5LQ98u^U[=YZd9D"9Qo:"[Q9hC&)3[\l?!X7acBAOJSP(l%CP-^l8l"SbB@,a@TK%"0jp\(UEE--=.0$ii6j0//7O_kJC:uVBO02@09^c/0U1l<R1W#OW]\-c%0>>]>6HAQ5j.HB9[YeJ3.H&7<cf!/QEX8)\*PH#ipJR#'.oM18Lc2rQFq62WZsG>h4o^pj$*.(%F>Ub[^6ms>YgY9YlDdi8<p3DN80!B`USt0G67q;RW\`$2(1_?BE@g*8hI-0*k+Hk1Gg*0D10W47.i#[["T&868>N)>%R.GCk_p,St[c1V(Lm4F_3WI+MVmE8pP_67Jk1b[e>>]>b'cq+Q@DOu&(/STRP]4In#W^_D)?AR?cD9H\ug0PO`K$g"K`%Q%7ph'3$<Yup,f&mk<ae5Zc8qF,>SLW;0QA@XPj+d/)D%\7ZYp(28,(r8E,la"=>U^2>!-k4+fPR)T%S!VG"bF`8q21(['<",>AI9Nuqj-1*?URX5aH$h^M-*1i*L5kPltDP(atndn#HSJs2@nZ']/O:TaYqu>]O>>OtA*9(JkJH>,UMh<5R2!FE<(On_;qfO*@$Om(U:DoXsYr;+t0(m&t#MS0lC;c$#TRIn06m\LhdOj@$d#>&s)ee:hZNH@XBcXr6e[Km9WV$>C2i]@-f8q#%1kGX0-\<:8J,`iZV[#C_e2F'k8bVF!uu'`J&7@0#m8D$\DB0A1J8lYI=:D7Q<!"R-)\XL"%6'\E42X6R^I<_+P$c&dkF>Erm1Z#34YdL_0D>[Ng:jiD<B).bOrY"?pa&7:>D3qY]_;5cF?X^<15?gOJ0TA/GUXUbYE0+Y*l==5(`VVnZ!.BC?nXeMkj\p<>Uc/qMI*<B^]Q`jFr>>'>MO%Um3J8sR$/)=YUMJnPuk[EUV(4aq`PahSB#lJYYidg?(_lZ?TD-R-5?T%rW(TLB@QQG@&W$7rfC]MihZCl#aI6Z2aIE+b?1SFCQX]&NC]rE0F/<+1$5_I!+K+GNgKhD]/ub#uRO/RV+2M;W`fc6;+DI2*@/2jbo&+YLn..kA0ZfRaB#gu`/\DP=.^('1lGOP)[V3FKm*op20Y%J*?BTp/2!:`C";"]`-.Cu3<rrA<?cd.nh`&BIabQG]a.;oOu.DZF0i0^eH<%0Jpp-^mkr.Z(9lDO;QmJ%,bXV3S?>>'>7Yu.C,OqdAfWOW`2Pu8gG+Nq%ED#t%;VI5=Xh4Mmdhsl]D9R#qjR)!"(%mI!c9EL4ZH@i]1]"Y)/ul98%16S4[YrP@]h6J+fCY=hWk2tj%]@':del#C@V5kru*=ZR_YqE7;k.l#7u&[D<XG$Q9\ONdR">DE[nD&7=[SRo"usUg_e=^W6:sO''`1I9X)F`"hnQN^8#UFMSAq],&ZW6R1QAJHf7tp`b.hO0"?E%iJcj"'S%FM%\TYfSF#a%E>,/o)9RE3I;rk\Cm+ArZlsdIoW?2YAXbMj1D\*g.Lg;#+)@oGr!m3h29=a%rf94H\ZmL$Wd;D[nnHd*cH3L0ujdmrk6X9&ZC-ipnI+=W4CQH6>m;.HB$G`&A3erkIaPd+[8Of5./8s\\p=1\dc0m33'Wm,!<AJi&t7E*sRC_0r!j)V8jP=BkcGEt42i!@+J6@5Nt!Z6U/8$N(KV[HXcH-Il(+pA1+Y6b'r;&DPq\*qm$>>'>\F^Za1^4<rIFTq<0(4,`cC/MR#-Z?"%;1$XqABjjLm>jQ^rUZII3LmFGV?FUG>%Xrk)'9o__*U--O/9/%?><t.0QZVU>,LOJb9u8,Ion%\J1!p!^5.JclqDY([q+-Z']P8*[q*=->Ft>`m8#f:ZOQ>?9QW!0VjCN/<%Q%M9YEkA^lIKko-0s/"n'MNm`$nO5XQg7fZFnbaIA?PS+p:tj7!jPoA.mY2VZWRP<h[W>N&>G80Gn,F0RPO24iG1dL^i^%tmFHmS_PZuI7d#*!T'hR@0+'<"\:#)DtB-Qr"hN&mKEkZ5X=>&K65A>>'>PO.INKc]iZYiCZrjE?RgSO\Qh!sR['Xe%0?lVU%=?dTPr-)b8muM%P4-7S+/3qZ.#U0nrt/n!D,+E>p@E$B0dnrA"O>i).N'>q7gC!IsUXDGKmeH&q/]Mn0&tS8E#,BX@N;9`o,?I)9#@E0'?_0Y8<53bPMq5"dr:Rn8(GB^SY*!HQH!>>'>#+S2*&s302Y9Tj?(aK,Z3N9nkqcYS/h!uXd6-03%WNA=skG,X.0aq<LXM_)9r&N*+ZCu-Q(,RIuIsWa]\<Gl?<>N_>-4A@elIqk=U(s'R\nT-4=!q+OIs!VtSIT:&4i?ag$7P`#VB14n6%rCLP<,c*E"P(@u1j6/?I_t#u`d<%KkY(e#V[?+YX!)<KOJHDrkL^/>bcR^j'NX#J@cXdRTTdgbM"W"#`9096[?\I:g*->#dDE+hb!W>Z0dF3bKoh9FW$=.Ksq/;rkR*>)oED(H2f13]/K[#+;hW>k+77Rr<aR4MJp^-&:m\=1$6<M/jRRbDdArcVfn[kqr?Wcm2n(o`fS-1c'dX>O4JaiF%;J6]5biSJ'PhD)dH9@c-/?U'JIo)JOq[Wu,d$gU.4Y`'6d@@^2fSq!.=HbQ@r45%"&UI?%>`OB:)[5-%nA$s$^t+HQMGq4G.tZY<(C9j=Fp+jGC,/n0\tHNK8#-##Mk!es[WrJL[W)Pq6$s$)ERLkC-A%6mfsZQOW^UE%)^+mSMY!fp:7Sa2OPX,Pr/JPl(r.2npF`=a5R7#kIsIV`7*bB_s>C=0q6K[Qa0X.^L20bbG'JH:6eYumGi/89hK%M@..9+r,ifRJHl=(^WK$4(P>A/I),A1_u]Tr=1r#c[Bptl>"e#MkJo:o;i%#8Ma.>F*>X[^cRuX'klH<b#4*9m\N%^ONkA4[*W75XO33J.rYn$\KYUP0H;2*2Lca2Rk"3PcSLJ=UVVif^@@1(Rkl.tTm5q3`,`!UZH>UK]*e*4kbn*"L#$fCI"G&(d"uB*2MS)3"gL.\YXkYs]MApc7>Ka7$Pg%KcO%MQ^a6e5e^9821HsDOX&Wn9Qnsn=H'l\Z^F?$lFC_R<WD$<sY<H&,*CVoY47MlT8uD30PqOj,[0>f1K:7V#PGNV&nF_6$VPj]WiQPRT'GGbd@D+##u>/q>33`X0?E3q)?1qFH?4c5*"]5k3_,Cc7[PNa1`T%+m`5b*J3fe%_em[Y"E#<Sl9#OKu%c'o&"Hh32*bZdE[;Bb1j)fC8C>'l>,36*q;i663j$+.kC2M533.<F_6c/"p<6Mbm2kW'm,DI=1paHO]@-7L5kY;`lm)gSoE@I:Y5`8N.Ap*m*sPI,+tr+\'O$6)iRVJZa:o<6b$4*CZ.CC<ro@7#_bJbOge>>+8UTBjG[H"dJ!T',ZL]H2X&gV`[Wne>n"LG:kH8To_hBb9e]/8+`'G#pOl0kCg/Jb8l5ADB%ZEp#qqFFX6Jl#J(mcst<JuZ-DPL>mffP":n-l+=:J.VDVi$06D-XZgh1gB@kMMhfZ>iKM\Nn+H_+%h*Addku'sP)doJBhN(F:+0aOHVb-f)nO\4,=^DPYWB5fF#$^=Z?@^4IY'Y@TW4eTmeeZCe9$[QN[\uFlK[T@=(Z1b5Bdl_NH0uYu@CK4F^#7&SK(:3cfD;6lh`;E2sU+,r_DJJ!,pH!?spnd)rHiBXi-peMFS1V$trI::oak.Ih'"`9T>^s9Z@jr%`VdpVD"<7TkS@4\*]Cg>F3>?0.kY7@.NlQP#V,0D1@fPYO5/gkX?2`4pdAh79\VR>$n$h.VB34d]5u)8N<e`VOQ<j,>[FLsUcl00"LHb\s1pPR2]/$*pg<GkbYbI.IZX,_;qb0oBKROJ^u0Ni$2Jpu*B;SER3T"m1gitpgsQ?'<npBERR\/g**-X8VfbS;lgn(R5a`4c"i>r&?tuh5*W:%s2#%eg,@6H$XasJH@NcngLVo!)Jl+G\="X?ipj#9[Hn3K=c/!q]43reSkpn2<2sRlCt++)ANR"HTBq9D(C$s'AtXC[<Ts2DS?Gjs&fZ/b^K<FX.,NiOr7L/IF%!@H?J2P)L?i`%qEX2YdI_]/`MP'1i%A_G5$2rfur47,`/.2k=?agE$tc1R=(I%t1Rbj&%)Y-Fa38,@2_*jILs,hM5Ece^i>7!Q@[B79,h%+Vr=-9ROG6O-cZhrd4%nIgMY)h(Ig\poXK#32Ja3P&hk!m)d;oVn"#]nW8NKq>F#Z`o17]\Qe;A$$X@eP>c)tBKCUBTskKUCVB;[C!&tOn!F2@a8=O@67u&C)bJ2YnW3a#&c/*nD\'Gu_>n&g3d]%7Cc<%sRFJsdQQi?_Y8@iSIS:IZ(b2g^E5L_(mWZ"8gKp7N.>0Wj^)d4[LLBT;6_Vt4mdBe`^t/.\?Ta)K#(%gel'aDKf6EiI)WCuC*7"BP8AVZV0j#l^Q2pUdhi'!-*E3ON0dLtZO\k]^6BI"deWd(C\qu2<NH:U.)<3.fsa>85mlWJ#9D7TCJ@HE^O:KB]RR?C".I_<qEa!bM;4-2JnB0Yo>,96+Xp%6MI)>'Td6Z>e(Ll(dT4cm4O6=#g!':*Kuakt\mEOO0,`]MLnnK:KY^0dVll-FIiDkj!eSWZ(BTs%GB.4#>I^m/5anS8R[9nY/Ku>>]>.lfn3-gDd?9C<RB-KV0(m,%/"H0Wik\VZoKlNb?o<M,Xr43+#UU'khdU7?lM`Go%Qa:2G#/?q1Zagi\kdWY;4c;@3lq!NrWM9_aUg`fT,kam?-1L9-jBs"Vpu>;_A4>`B],[gR1SS?sD3g''?NsH8BtF]aq4D#LkOI\`SVo?N)f]tfXt8%h#!]DnL?2R+4ZONGfH-A)!$I,0l9q#JBb2,SVs0-Ot03D'kRYpXrY#@NnqumMV?+#K6Tp,&X=%.q\Zq>@6Pd!Pc]btk^sAc)H2)Xu(Su\jlSYGh-W3s@-OaPC9HPJ:gHFaJi1(er%^__HDdC%^S^^kZTDM/#O%B#Q[Vj#[CjW9)sp>>]>A>[](H)[R`'<gT=$9"hjOmQAOd-!F56%CeeWs"sC<H5ESJPCM]h[a=;QWo<[)8%.]d8u0Mc>]_>8JLAcrGq_>qk_#,L6$"m3d7IZ#"AE&uhs#tWEN^Q#>/O[5rr3D.@Q"@6I2]OPCg=)T_:Pg?>7mkLg637t%@Hgb*RJ/A-eKm.9_38Nm4qBmpm[:U2lD7QP)a/)/]5i&#ba,9-l\VKBJW(Z)+bo+uk<S<<P#TYOSFlL%D+gkn`QoYu61e:_U.`TV<3h0XEnV8C:oJ?CbHsWY7`OQ>@aH6g=bYRKbCNW(U:6B"i=*,dfce0l[3dJo).D:"<a:>*Usgu]P(51,3<hB)u&L:63$fl>J$r1MCp=7$.;<,#[TBUD7oi(HSRM;>>'>:O^dB$'#`mLSEglM!m[V9=%1A6r[\gRce'M?7S#8S^dQ_=>(=\ZK8oH[FnNtf#)(K\H("se1M<"!rK0bAR@Th.?`nuemS!N6Z,IcdKiV2#)%]fK<e![!jr'M]#qN%9fr<&-8+WNqrbd*j7"Y.h&N=0=$)I_8cub/>%R>;%c,Oe>PJa!!A`agCLQZ/lf!EQmq_F\G!^oj$bUH/<P=f%MG*&hse#;Mt<O>\Bs4c02`QeAa>>]>e)K!>ZCN+Md;8Qhr2%%c\aN)D;/YT=H)>!uTQD%ua"Lt,&dd#eu])S.RF%!G[1LfDPZq+o^mY0G4qr,fX>Fb>u7]"d];"p0K_DcT':YUp`\&+h&'hq-3/CNLB((RK+m,TTf2:Z'&/pXjES9_*571EgMWgGCk&rV.1qe_,%@[usr/,HSV@6LVWrgP[h/#k"=FFEbQSR$Hk@_K.ZH5!n;ZXjI;H[5l-:?CrEmia(F7SVQgld,VN9r3*WWd,,X]&7"ZJ0MVspoP,%Qa]3\+QPdcA*)fri\m"@Hji'.r2L-94b7q:AT`ck5TVKCd^t?4?jU6ghVbhGkKQ<L`.8c4bHP^aVHYJqAr8ao3aucA\DVmD8Y0?fnhesCDF?YY>F!>Jb,uG-GL(uU6uONhYR8U%A#/gTTB4c^W(_l7Y2@KF>>]>nh=X]!(+UE^q`lS-L9I`Cs6?+jY,q(f24>B0fr:f/'9SS<7^rOcKqWPG/r/kpPOoZ$@:e93PY_)5AP`1(QTUA#,%M)JJ@:UIo'AM"YR.=\3:3sh's@*'eea6&pKAT1o)1D]%JahC[b=S3R_l/G)9$J,pl:\6l-RBWkbTgp>/->M6*Xf`<CAO(*nmnth<m*p5qQ8u$WF:c,VX]V9_tRJnE;V2.(<\\`,JG^q12EB]R+qMT:i8u`P%-a>O7tYcB1m.!O6F\@lS6=08t\Zu<f,S\,+KYIt`KFb?)UB%_c!kfUl>Yf!Nt-hE]`@-.iEm^$_BX3J2k[\f#&q)]_Z[#AXOE*JJ.2<&B<2XYR0/3Gq?;m97We.V[9dmW,B1C)Nf#4'7W632tDtd9<3IP!foDA6d:/RL66mF09BO*l,/bSFtjB8.r$i_(UP^OG2193`apVZ1Xl-9ph_q\4@%A:@NX'GSiRqkP\EY#&#oescq':JD#qm_MutosdKGXD`7^1T"f-54Ale01s;#IpET"^X+8q8g[l@:7^BbI:`cGZMJ.;*ObsrcI+$k!Oo^^lOSjbTRT*"QhDKWNk($nS7Cur^KRcS[X2/]`J^.\qhh`oB:c+FeR"BhA],)U)p6(/p^S9Ckl>;&(0WP:D;@-?#T8n2kS=,i`o5V#JcP=I#Id^^Ees!o.QB"\h'=KJ[#Y?124cc:UsX6Wm+3Q<]*OX7OSV&UZ0`i3cpq"C#i"GP88;Qor[(3R>-B/Z/CMC<1M#sk:h9i"Q=#L-ep'</KK$+%f$<efVG&^9'bRp6sFr)YlaUIR:eu3p9OSTiaA4`3!4_Vu!'Ma$H0-dq#dNXM9>ne['2ZMK<3fk^/WK<97DG,#m`a02>=nB!VZtC`lr<O1<'Z(-,I@N.P."\_>_PN+S*#5mp=Bfl[<Zg%p]h,'!]JpdAE_".,b2n6<H]U<=0"?dKT!8!iqgrCbZmG'he.]#Y3kkup4ns&#ea4f71.942#\Rau!.@^N9M_?EC8T-;h?2Vd!t>3H=UN;>K((5Ba,Zi=TlBmZs&3NXGtpXiWL@a9X/Yf^VuH8&8KT=;/_>3cePR#RR1NR5[eh%CQ%Fqs_7;iad4t9Ci`FV!ohY&<NY+nfSo8Bsr97nIm56S4]i98a>+^rbHK0SuIo>-O_Nh"?om3cgcpdk4;.J<j>FI_'C?T&oCFg-O98^>t1.2QZV87]i2L1uNT</I(Z&i4ep%Xr.D2]_b*6rE&(-mqnQ^(47*VpO^O+jP!MSZ5Bs-LkQ9`rbfqAVVW.sS>.bM6(c$8X#5Eb;jGDSl)NcXklO>,!U>]6+<kB!/?i.e#5j-UNEqF0m'0`DWrhf@dlOCo]d[Ek3FlmMAZ"ZBg&snW0/O3<pIj17g8EdDT8aHn^X+PQtoCS/(0ff,;2$l8kZ38qDYdPj,F<u7Xih>oB)C-F'i.gTI*N9L=h4qLN,jL9%M:hLIm9KmRkm8-;TiiU;2n:N.:(Tk4mH=ZR`\._k%<AhYn1HCBbr;WU3%(m5]&-D=kT"oOeaH?p+mm^ioI&GcH"bf]T?f]^lO:K/'`GcKj0pHFj3n;%Zr&-F-8F-dN=):$P>%\g+-[^Q1^L80F\i%(8D8C>/<!D[C#SgbAArCcO1fb8'/p3<&4:F!tGaAi2)(]:a=%l.peBms9IcSt!.bDZ+S-1,3h$/^r<*"\'6JENQQK_jd\Ap.pgK7C-fM&RZrIH`s-[3IIDBW6A9hV,NbV(kr^L6.4k%/%(+m3A8hGOj66SjVtk:76l\)X[\4kh9LtHB(Fc1b\+\Nfb2X),S/"suRKMiiuM#jP5'#k,f#Qb&Zdb'r*VrO/Y6PoY*sr!T:Bq)ONPHPNf8@]Y6Wj3"J[%j+2sIOu\lm1O:jTE.Did,CStsPi8E!2.p.gHX6s5`RX<QjkLQNYm3sWHgC'RLT_L*:&s6YgnEN>hli[K7!!.,Oak,C49`o@15<WSh/ss8p2S*;e66,d:7`Zgh'>m*bLF34.9Gsdbe]i65A4."ca'q(Lc`jIk[hD)>>]>[IDY#d8F6n/0-NA(Lof<k#*q:N5i;)@_$`$<Fqf2Ah*pqA8s&j4?nAFFZZdJr!eE8!SV]SBRT6e^_TNsR_@^-R;sm,qOKdf(E)W!JW.(o\Q4H]K9C(?0C>(&518",3pphK1\F'ph)]+UEuUJ&Q]pb7nc2aruFR#Bp3scD?]1'_"4=2UF\rse$PT>%'-P*:Z8_9i?NLNQmVl3(6CPta0N"C(u+4=O?l]B4lN+8=h,CS3%FBdd88$.uB>in'fQ6M`)NpXaB0ji70lJUCF$)8BsKGM=QG]D-&D\Eq&m/&Z0.<s06`om\:NG$Q<2j)c>u-Yn.4+.E3$<S!j/I%?Hb*H@s[IX^fe%1?@O5]un@k,c<li&CWXoYignrVptc.oK`#L+_9^Sqp$dd$=i]^Ys/uJ%mn58E7IOp7AD%M;52e=9f0NYg%pI(<">^_d/Fd9Cqo0Rd/jd><;[*rTQui0<;Y'_%+'WYHN'j9u3l(-\MA]S\#-H=?EC138E13$E5gL]ci\GF_P)>,O'&u4+O\LUOUAkVqb7I)6sb>["L\[`m'Ln%bO]u*[dTrK%)S8(?7m4e@aURXFVLcKBWhodm-dX'*&[)#<QNCgGuee'S:MBP0sA[`?jQ-[(.@Nf@&N!'#PJF%TRa.+,NP5!BqaD;UTWg"#0"@U&>EEbC(:rY..C7W,o]F=V+6VXT,'9jn,.-\3;cJ[_SS."t/+YSf+58-bVRPA&%%Y#k\,poE7dAf2R:A'Y$qY9fT1?K6N$X@?1eHA]cL)_tJks1s4)#Rj5IPkaudaX&DY`kS72"c>RAGb)qJ)jU#[S1:TGQ.UQ`Y.Q0"21\'EcZ5R'*e$[)YXY&LXBR_[<T-u@1Xu25$('$R95\d0QW$$N9,jeFgAPNCYo=<:p$KE\9o<D<YZLa1"Tl(76Q-m8QrSG4PCaj-p20]"Yk0!`h)jS'IOV7cfHEOj5?/c49Vh"8Q]:SQfs4T,,5F$dAi#sA8pbAdX-J],jONJlb__e[B1LfT`031=6D_m'2Gd2/Y0AOIN-FB&O@_--6;%m0e-+cJYNXn9p7/bMgh'kE`oULNDPEl)1)('iY8*nE9I44`S&XLNoLegGOaVYasic2lDk02SQ]bno!V-hSl&e.c$5i'/'Lo:s:Z=RhTN!q,jK9mL]+3P-&Z:!%W#3upu4:sC&@ff&J5adLTCpRRK5($K'_pa23Bm<]_P`;F$.`)A+,puXgOjI])UNlkgl0#.+^!P5PI>&bP;]0Dd(X_q8id'#ZL=T,eYISPr&O!.NjZee*!6hM/t^:-7\<"-=[Z3@7mJ2u:XH9f!hXuRL51=`adO_DkfH&F_\.B%ldm[BHMlu6E5aTTbT8=F3K[^e;&B`>J1Gm'H*"pt^LAfAB(PVki*E8d42\/l@QQEWpMTUE\>^J($EErFo^'O;k+M3Nr;@=Fb<g$1\Skr(L5o=boKb=kR5\9?q:*:QnJ?g*Gu8;<0=eU)m60!'?#T'mW%AnG^on)tgLa5=()f:($IFMi'@QKd,o%Is!'AO<KWjp%fQ4d.@_/a<Lmt[tLm?OSPs=TjR!,k(ihA)7D=<V(aJ*IOikdTU.3K-=4<6U)8XlbYD%Nau`?b5p*G9e&YTd(@k[3gp263Y4@XO7?8!)`Cg7_-:uqH-K6@+8krpUiS(,K0u2rL+7q)gQFO4+=Xbj-RA'N\/5E@moHAJ=[2@H?$)WWt]23m,^hH7(`A"LF46S=dqi&r/5#]3U"mJ?m/Lu'@[M1^*,PSCaBB[k>@Nc!u\ejE#O4"&SRW\_g-br*_)*B311o,oR/!93k?jIRPO<>9;#bFsn)%Dt5I/IYI_WaKJ/`[`J"@[$%P8J(odg[,8ZKa2K[ls,tj2ni)n,1U`2o"0q;2G?qf)7NaCXFr#6Z%4g3;oZd8,_R4cY5n&55'a*l-5V/6j$+r_V(&D>bET+.LWYNR'Q?/T8TY?'l>JQ/j_g!IkSd't=]<92(G-0'^jI6e6[dLp8gENJOF#)2bXgStYHPs<7l.#TdQ=&2@Ac6m^c-gq69'<'j(,<U`703_5a>01*ZZae#0qcCC(M<+"I_,(*;*u`]=],bit32.bnot,buffer.writeu8,bit32.bxor,[=[CTN|WB$h3>']>UAKb2O%o__o3WUuG(5[Lnqf&C6JkjG,X0_0t%\S3%3i:_/`(@=`j?\WjOKB:BK0m(A?Uo#7GsU\f3duqAPhaLC@os4F.?Zg>c:V`r&^5HPqHtDnq:DmY77GO7Z=f!N(a[39pWg,QqQ+_?LQP,'m/>b*"K0U9,.p0hbD+?J\!S`P`25P"e.:q1Xj!BD/.%Lo1Z_MfKAoP\!6BG4i(f8pE:dfOs$lFi.[.\Z8p]D>5ED>O7?kVlGV2D5eZ-0cKI2V5.'L>m&=()r=CKRG.*T0-,CA-c@n*.BJ:Sj2e`<&L=]+,mo+hZuS9MiEIfdm/))0)7puo2[;1F'<*]op?r8B$M'MWRu-e.^J_1tb!afT?`p?RGle?BN.`>#lBkU;N&KD)[J7BKIA45X*HJa<'X3l-d=q=PCujot`s-a8g]<;#Hi=pR[)(DsC/nW!^LfC"ta8;'DeELKs;YVhK9SZcZ09K;Yt4'Gb_(Nfi[sh19B)>4T#=?;4"?Q00@CQmPar^-l1J>ZnXP^*2s9RmgiPF).ZfN\Dcj,,7/3*D2kVn^`=FpMBR?KiQOQi=0?;OF2g8uum7gaq_KAH_pZ+]9OT@"99MuqLC?=Qo,&_"Mtd*d;mh<j1NScDU-U;gDWY:toUunYsnufZ>.05[rTDQh,H*%c&mp1&:/<$PrWq(#`dfi5#e\]mAHq$6,2`SU0j/Y;50QJU(I!<Nb>sK-X-;`61G"pN.ne`/RjPpD[P7$Hf@8+m\eWO,F/QIAWU^M@Di-Y?k22iDHin_acdGq#rNK;!VWadh%b]h2WQC-Jr,hYgU:#B0G+cj@Sh*Z/Iqo*56&M;;(FMV`bbq1?mkYjosd%LuS9e_Q,B#;*\%Jf%V7BGNM.T]'f]]_hXYW'_nn-s`b/B)UAQTsP$,i$>-.Di5TL6H(<,";CnEk7ET/p[\P+!Qq3fdN]A\Dqq&'ECAuKiHYipaDRSK4L/W!9iVZ&@uL1:&K&CPRF6&>gg$sM]#&Md1:+7fsT]9<aDiQQT*5<<NjG$=E*ASEF]c.6$BW7FP`PH\b6pV8/Q%D!L5?gR-ss!h/H$ma?2Mno8];N^ulM1lm>["-D,KY?X8iB!H!dg!gbC:S%q:TN/juRTH+M2>Z+R7*emFl.$(FF077)-TBhCN[K7r;MKjJt<a'6HOS2#>CAu=4#5Vj*=QJrXLQn:t"&q,.j&a'W8r"5S]ZO)aZ[1i_57Yn$la*0(G'SR%U@0Ol/Z04s"4,GeLZ@hZWT.MnV)PYC(AdL-RiZ"H8h?A8l/Xfsq($n)3'3/df#8nc9(dU!<rA*>sXXj])HISG1GIf;QcZ/":R&i^.9&)a,H/\-*VYuNX<K,_!Af@%Ct`_it`XJLeLfnJ@-Ors1.I)<en-A0$8*Oi;;)KsI-MD*;[T1cBi2pZbb[I?*N]rbkYA'r!J+oComMDq8k2[%*N,RA"IEZsL:f.%`"Zs.)N938.)5VP>@kjD#pe>_UPK&0<FFO6&V0(cGd``PjR@DRiS[`,I?/eoHh-$;;irs^Q./"1?B`T?6VX?&H0s+h**iQl,6>DD;X%$J-cVf29IMEhTh;Qh#M$%Cg(8b,"0i]p,UR>SZ_Dl.0(p&Q"6Wfp<ni]!UEH9P2#n^fh`%q#%i%AXqH`+f:falSs"7XY;=C/b$>jTnj)jj0]>B=KiO;.4*)GQaZV8pi<WjF9e:$TbbjCfJH74Gk]gh^!n14&o?$li,GS'Q.K6Z1Y?5;#BuQO6U(d;V;!I^SZ'Pn;A8'Qc%IL\@$C+s,7[.5iaaJ$a6:Y9dju+X&Y8.TjB"ZAkob'E[b229Ot.frW7S/hE;r(uO;:RZ`hgM=h2*h^Z,sd]Rju=1[e`WZ4LK-R'lD)sTP`[5!nJs]C-efZBH5pjnM_Pp:P&'gs(TV=eWo3O.c%koG.A2=l@nGW_C!DM(#p;a,ZKp@%Dq]^4/a!7U>lSPX6]Jk1b#.c*?/_cD=c.o=V(!3__.u*\4;LPiQM+D$;5UFV6XA@C0On!\b2:B?X+'JkB8P`lbk>Mn^SGZ7P5j.7f.`KnC8<r\Xr#^`)[rdVu:d]nd]:OY?.qEfS@EA;NQ=>9]26rL3Hs)Y>eKV7o!B=sG=NGm*kr92KZNDmf]\O1%nBXkk_&aeD<Xr2oQ'A=#14WUOAh:hs_t0%^/%qtm"CO%oX5(*Rd`9Nd[8)P89/A'*nirMg#rqN1oY4eK63F>SC8VU@fTm[62Zpe65l'i,>=+bO'Ra<MbKXEs2pIMoLC>kN!Jqt\uC)+#W9b")dKR1G,9l^X/.j0g!s.IDC[-qY8_$rT>RY+cEDu]MjedNk:NnIiS9asQe`jc@>c96tih4SfkEa50Hb,2do5<!'H"T)Jus=LET1I+ih0sguUe(K+K$9uK+Kq"<ZC$aWKV+]%EERCL"Z.p&d=0=1D"]U<pO=/h86jR)?8?Mk2Kae7QhLMkB[3BJg4\rlY%=(UBXe=.Tj:cPh4o;)WHl$t%/H5ZfF#VTXCKUG^KCKsN;BA%&#aJLTG:#mWO[8:6>sHdnV[8R=5hSX:RMoc'D\u?eE[k+WKVfR=TP<%WX3F!Z)?j,F"nTp5?"^%OVa0GTtNjN3JLQ*5=!B@Vh.ml8LMLS2;?ZZk(jrO?qd<_0;,F.IPPu]TPVh5B!f^K(d#c%MZTHtPH"9gV4Qimb=OL$;WfKHUhel<E*CX20ojKMk^o%_)YAW^].%O!F0q=WWRH%_lAdDM(P8':n`14%sa@g+9uab2RGkSqV'dHd>s]8UmqlN$]+0UiLkQ<*oR)H?kQq`6C@$\12kC_==Gs.$.CJ!h6N]mGU;hG`o]>Ki?'JdpaALUFd$7S\"o/o?[-$JHuBdG3b>bR)_jM<klKN7-B-irBaf81JeF0YE;QA0u@`iElu"HgH;n<]_(;WRO+8f;N>skWD2AS>ABXk^i11_u^4U+lY!TfE1q4T#>g<M#@RH!(Mp-O&7/Mbn6DhePb<GaL)E'))s)(K3<OW[lF1=IKCng,hI9/#E8&$j%eZ8=Qhc5@X04hTg8TCsA?+S\\1:_*P;+%ntmA4h"ra6*n8_Q,A$:&rt%qlqVt-U&*\Yk<2tIn^;)6^RdH1R*[8"=:!2W)]^TH=3U!ShLmLW+(olR1R@;L?*dC0bX'eLa(TiWbC8C3knr+QYlPg_;0L9g[co(W>e9BD@]#"PqK48i"GHnlE!.)H!emj9)S*""BR:8Uqn8-6^;2>=-CR!/J>HTNsA6aib#b4ZJc.l?Zo0r]Z"9G,+0kIYu!F"jJCfjrk83grG^er",o^.Wi7aGGE+E!(l;37nG9-M)o;%!BPGC_uC=VI/Den-!&!VTJ]Q]`c9BMMSK+LZ^mLrd.Yd&lbu4^3;>E+'rj#VLQYZ%I3=.f6;pEQPY\(\)Z*aVXMm7m(+1Wsm;/<KB$qK>jQ;@MZ\+*<lA]Nl`0Q@U[+)m>AG=@$*/H3h<]Veg8tW)c=N#i.+q9.6p.2#54)r`siu;u7'D/JnUP%1#unh>`ks!'KHfAK)LJ;`K4sJ/KS;,$]^\a)-.I)%#s#^\\/.%C2=iqp/nk_E?*Qa,L:)`+&e(Xbro!gBU@kAq0d!iV<$oT,5ie@kZiD0[$=qMIC"aI0q:Tc2lC@(o;O.;CPF%rdKheiaKICZRVf$&!u%eiMR(!./`N)rk7$5^'4/Y$\*u]`kRPX:#jCsQLOmi,;6$4qA_-9j.Y-')0opT?7XHce=O+8&8(Ji1SY8df9#9KA;.*Aaq?qfD%DP)uALI;A!+$n8c[1<ScN4k%SCBC0*]$r\mnc+oMEX7k:OEus;2$6XWIN@hd\Pt3m1n$Fm<RiVXo]fYY=c0#\lJ-pK!dG<lc-2K/4MRqp>@P>lVZljYV"[:=f?".>?T$oVSY-^udN&9csiT!ns*,d8&cr=%Ba2(^f!R"p2/LVs@_"m-O_-X"GikrC-/_pSMA9hSS_]p2JuV-PHMaB_tiT0G)^l^m#EsVP=OPKO_Zq6Jl)ti\ZC`K$4lS3;;_JEOGBPQ[@*BsYPMXNKk/^&%\OgAl3_Kt^kdMl(3\hs!?SBtL)9COc\]5ZalEJUn?GmQ>Y%0<smIdj%:q=gL-H]S7&cLTT/Go#$=nG/aA06H;,aR(H]B,5`XUsm;'9!Dr&G;0"1aA9Qndj.kajN7JIaWC(o3F1&atjZP*N7&57'!o$(ZV\JS=;^Cop^9M:-G!+\D`dTaor64_U"!H#s]IT.@WFN!`kn0+:q/C4%+*<n5;r*3-[RI^u2[fTKsQ\$3=]NMKApf_;;Hj\f(]8t6&g'YZ$hOIK+`hps(DTnPX5Z6Z-V?&j>@bV7IK-!4@pN<N!+d9_S$2cq&]]c+Qjb9k=cmMro..;2D$PRL%]0P.L;)q">&e3a[aWktdBj>eG_L!CWYjCjs=KUrSbZ'72(p70G#4/4;N)9Z5D2G?Uu\V:1`!nf_5D!$9^E^p:9e\8/"2Nd`(*O[ED_=/Efku55H,ZU`DF*mDtB<s=PZe+I"'\1iV'ES%quq)8Z#@9QKb(hMl%Ib9.0%PH.`L;Prs7Ac!^f`9p:pQc-."0ECM7YAGoT:#l\&%NQ$p`&0/^jE+/2HKhT#-BErH*oeLt5;3po61T"jt-3!@SQlA1dZS7_t%Y_[..bA)G3LC!=i<P=n6)97BS/BX=P<CP0C;I3>%tI[\B6G>4ReNb]!1`D*!,GhS1iPSt`T9T#r(f+Xh:j1:K^Yb?buDocL>W6ThmBh$G0N5Ij/_9LW;rmRe/u??M:o9f>W3l,c`A+A\Wa+_]@>;>bq^b>*nb#)6<0T:2u\a\')gHV"T*Sj,@P.Kf.cat_:RHkH_IdND%SU-sY(eLb_2d,gKkP<el.KW%h4:c[l\%C[i[s-frJGX34%Y!EbK%4EjG`B,irp>Q+I162/RQupAYdYWM=$4df4_-^,!5W]J)H3-iI]57!8?A6Io5;s?YjA3]Yh?.r)l$I:RNg7IHn!FK\_!f"RDelKZ8rB6'2rXUh)iAB*1n!lg2ugu"j%R!0eB4N("nL"dpSe7SZ^#L/UaE;M\[8KPS\aHu,C?*qk?e8d\sk@YIa$3?JKS(<7k7\'>M6+-45^AZ_e*gb9D>j&#M!=>*OnrB!_eL/F;&b*BH)?2fHXiY)qQ%s<ir8*caSKKT7p_WZ;[b,j?J#!I#uZ:8cS;e48,+NU-3K99%rHkk5[FAN0f'B[&el.S8ZA,tE1W]-_q*SSCTC+glOrS]+C0!@<?#V]dg>3>uX]\N79\gl5BgGUN#kYn"]].e=4'%9H?0G/B5a)r%RN-A]A`+Si=(d`ZP4lG=$j4>8m%;GZ2237FRpZJs]gBr$cF9M[.<'6bfLR_NLE[\lFdJ<2fhbpQ\'G1IQ>GB>nMet.J8k/*R<Y?o!=\,A=rdX2s^eo^R31!qa$@+33;`OdU_T_N0n-F?/"p1937]/n[UahI:*HL8rE"MZZ-:*@kpR"MS+!Mp6!ofKQJCH?*oCsMKPrG#S\l=t)Bm],A4FuP#['A+OL\K]hjd!UlCdm`B!SW7)l$9s(O8`uB4gdL-2k_0U*_'?]H=qL9$&ORcA7AZO4WG\M\=3iTEKYW7-&Uc),oFuZ"`*IEI[c3kVoQCLH=GrMrje*$)gZ6+0,+HfTK%uhG'X&7gs\q.&&5da^K4P^(B7%mch<_@`5,d%;h,Ch"[^t6BFoL]O>_0!dp]6^l$g-cr]N;%p_u^AVKe+h"H2GBp1%.+*,Kj?1:[7WeVt]IBuP8l(D"sO?*JY<;aa:rA[U+l_u`&fM-E2[Ki,'kSq8/9I"SCgZ0"*msRkBc=-?m1@:W?K-50gRk-<BWTMRLkR"A0^cn/]f!MBfIHT#9o1ObTD*TcgbbXkt(/"?^q2bfH&sSr+V=&#JU>[ggpC0)We,].Q$=9>t')%P8U:cGl1'DpA[k%[9?RH8#Hk%PaG7WnuAn-Mb,X;X)PGE$f!1cLPRb#iA`K9q3a[_ar:E'GIuEi-eB8fE\9u-%TJ887Y,moq*`?.[ogqk;Wkjh.K/RDpd6BFi1>us,BUE*cE/15ruG"^EV86C1*5!*,$t-V8>W[#E?2_:"WYNbE3g'Z7SmljLqDnSBZJ$85HUt7!7kI->m:1)f63a'?c%Q(+#l<l&k@KZI#[SQcJd090",/ilEb-u?oSIB&LdQ=K@Y?I5")6Zu,5;(%&E8>eb)RKTWLU)78sQNhaG[RR\>=Z6sPp0cuF1QcIlADg#j9K\ad&^(SbPeDbf4Gus(FS'Tu$b?JH+4i+"73=9=;<@$D9JU3_@/eAI5K4XE3igH9E-8&s,-N)_3S8e&S<Mp/+->gcKWdUQ3dh"+HHN:H^aCG=EgHHnbD_CU*+Z)9_bGaN';I<13>>9-Vn61!2jU\kLX&WCOi1"8O?aEcNV$/aLf2UTRpadM!Ns>5&`D/]A`%-d_mt\S)N0[;9_;L_8h,e"_^<f8>0\:"p:""?ZcF__O0i:r!.bEu)qEC?R_b!i/?jh!F;#Wn!-\$n:[jhJXlFj`^O(L7\80EB>_6$XA`eiM_*7T^]/mbQo,%M?B?>Z,`*6?sH#:7(m'qo:eAXP"9W[#^R(f(^:`oelB.mBV&Wp:6/`>l,#bI]DQJi*Fof:TY2eEVh\R!4dV[#?9\B.)"THWZ6MHnepGL\_a9Y4)aC#0=FqPM"^-F<k7902kiF8eX/-'$_,Lr29U/+*/Q+JCcWZ_Jt*FC+Eu56?iFgPq_+QAfhNi+G\1n_MP)=AYbd"[\))hiMToj;fr+tuXK\ZXh6$-lIUc6Nqc$0L?Cii^"/Z<J/,%WpLlqZ,LR>Z&eSr,R*2%/N!03C]^P+10ig_+an^4m;U9*L>*ArZ'0l,r3%J6D7n2Wja("kDYd.cWKeF27DDVdLhTdFR1GP`*YIAbh1rK1N]E$&(cAnne\+Q<Al3gnZ7;KYuf-a3GK%eP*=LkkZ"f6/EbJ:F'jUST;.`Pl)n4Eqa-SsX(4&:j3Yl.fJj$J.sGg<Cm#jCIn-53`7?D[oG5FZ_BF)9^&)$!Ue>'>A0*O]ZaX*/O;l9QauaWdQK?XiAF*X-AQQQ>g5l8_^&SEM'SQT!['>'Id8VON')MGTng#3-o0Y48IDAW(pn9L5*ulLJLgd,ZSF1&1/#>[kHUL[d+X<cokeq([gU)82jr:8BuId2F[@/<#D$5=RUY%TJ^-YO8%<<2:;?mp)O/=$G[]89WsKOaiCf_h9!1.S,'hfDb:Y8f?!>!&A_2qKS_T77,Ege.+Vj$76[(5$m3[:4Lr=L]Bl9kd2<00mI"MY;I(B3f4%6aW)C[cdf?;//'=_-n9HoO/_c2m>jbO6.`f_&#j4Q(XNWI8'a`<b9]7b'XKV(2TFE07o=eLRp:8uQHH/iY$N][<-q"kLrjkmPd`A<c/4Pm)$bD$a#!KJM2=4C:^+BCn)WLWs`RIX.F+9oIOhWeFK#NeB!DTpV[s=I"C#@[JM7i4E:'$8ll+_%]$h^t*38J6@GS`V3'AXmdTQt6)_du*1YMUGB==DiMMeL%m!XPtR;-%(cBpJ;c>gRJ/SO5jn+W?H5RR7bS(i%uWs/aGOCFIPN:W>GGLO.+7KOf^$Jj/[`*:g*sZ?ms7s8#F^PultT(4pIKN#>LoE66T*U2"J3[9(dI#`@=q`NclYtDu\_?q30+[9j9<g1'&';XbGnkhcG&MebCq1;*LA_1j(j>bmB(OXr-80.KKPF0QXdT?!m%B:f_HpXqSS0G2F[%tfcTA'Er+q0RLi/f34E!*`BB#>^Bc^#p)R0bp13Y;:.+=\;lMJNr,a.d\2n]<,lI4.8VWcpiprMVXcVKguOM0SJ[\UT.BoOrkjlj,$(u_LrK5_@Z^#cOZA[ssKCp;%g,Cf`"tfSVkk[6:k63jIgXYKiEB,md8\.S&<i@riq@/'D)Q";3WaD;M`OK^77+1ik34V,sQZmVYd%F=S#A_+a&HnA?5*FXFo#ntZ`*g4QI+_'<>JKd:npj^=Y>8=bkD<@8@OG<$dQWEI.*N#.%Q%-ehA%ZL]aG]danI!l0-@dPDd6LD(_H9U@WjpEVK&0?>ug1l2(>64<bE9.6u@Ojq1?Y..#39bB@!Z[-3MPH^o+=^`O,=u<R$'!d-<mYA8uW^0X$h=G=S`:0DJ4V[tQL.o<CX.TCRs*g]G10V'8u)>c7t5OY((Vd#8]54>XT^'s>emllbusa8ACkSpI@DFd%CD>Wj8:$&c1l8*/u4_538cno54^oSQe'_n[P8hmAuopp]^@,lm<+/3MVusu4NA&u9QN&[Gi'9d;p:RI(C^3c.`fL0Pn<Bj2k,0g-AR:^hY%Kq]Op*O2&(:2K>c')VIDAJR"mXtIVo%TfuXY[58Jaf:B[Xl(MTHi2/a4tk9&4#mtu]FnVOYT7q5.1e*IHGIa+X4]2JG[o=S2klkd1LZ:="Ef%%=[Ns&`k2-(r"iiFk2c@7RaXR.bB&Iu7e7$jd,Iq^L"AJ]&%/Jgq(JB:B"!<\E7:*'i6/_J7WP1(+Qn8]J"Y7m#m4f]O5gR$$^gWJCN_1rUKCOs#4^cfE6540cH-slfhP^,:h+*Xf1Tlp,8TOGcDYYLrA0]aY_l+l3UGEP\>XJ&2q8\eM*5sW=G+,TlRp0EOL[jGk8-M,n(_q$s?,?A7bGY>$aAofu&%_R4WPDO&cCHKNhkq"<G>O7b2j/rfIfap+J7dnJZP@#+tpu]ANdK[#]k%]@bPWBW?\qLBe:;+,.=Za8e2bK.`qpVH/3?=H[W\CV!H/N#\qY1&mW*GXssQe5.I1r*V/,bg_bLFpA:J!("Tpc+@<eO*A!nTmEi8I%@>[dJU'$K$#Lc23`ENk:g(Z%>3s-d45@aMie=2,d&,5"_3L'EP_TnE7blh_b3\6t8%#igt,c,iD#(1/t$M0Sl=pN^o2T.Efm*886c:FBN'8NXZ`f@ccGrt6i*3h2F+`9(tJNV':#V_*-nf].sW%dt*>&/V8o8/(3:E9a^Mc\/oGjT3#nMN2nDB/QCX;UYdh)gmUqVJ*+\GN[1DiR/iEON0I.AVBg's(PED9i8Nd2?+:uJ7c_W(8m+bladtM"Cp,n"WuG/Q=XL?;5;s1_Z&P5M,@tfdq1BesdPi""Aj=]S#R[HrFt*n)%Z/U"&/3(:mkFFA0jYI$#^"@Atu@dO9WL,q*J""Q5&8=Cnm4/TCAh2/4PG_XO;M<<_LnLu]0?1BD3(o*5(A@VNW,Ra6JgKf2!'G"&t)s#"%OS>g[s*u;VZY%ngXD_$R7HkKE5e>_)V3GPuP4mkUQY)WPGpVXWFDKKG\WhSmcRga3A@]P4jH>leJ?%nA9^(ODV9O>qp1Q2/3A<:&8<L4n(+a%0&a=d2AGX6F<VHk%T&EIJS^s)[3F$.R:*kiC%>WVR'W:oi:rkUMF\Oeq`-'apBrr;=9:o*[a-)d&7^SuqMLnpP(#+6>H?bR_>@^K;nLaXd(,.)43ib2:fZXC4\P8AOfXlo!Rde];k_Et9ghn$G<cS.',=AU`!q.]Xd!AN$11hCpEa3hbjl5UIA+37(,VgoEghrE\TS@1he1?Gu(SQPB2s`E$;_17>Ba4?.0C/NM.Z(-F>jPnM!]IRA'5<PO3:XOEJ4V;?jS_)oTT#8:E#<Q,?8]*iK&f8smk(ub#0F;t*c$po#fp&G55)Cfh=#XE-ZH(D"Smc7U*O0?]4`KB!&n1fF+4/WCTMgU>]5#X?A<qCJZTGe4(,gS>V$@uc5e6&2&$KTrVHuX4%K<`-qhr-*KSduR4b.e[<NSZN!e&#'3'P<@a0jhUl?C'(Xgm[6ap/!0?hEbElLh;$4OPk#:3kuYGpsT`e*LtJ$Sp=k[<0:5q<Oq5-,M@jU?t3A[^mU*;FWZn?\RfHN!.]\_&sHJh'Y%Y"0sX<.iB)gI%o)mKe?7oh>V2(XfKdcS)j\Ae/W_W#`kQ?6Zda=Sn?"f"j`bIG$;5"I<_d6t#q_U]SR7=c/iio'[5sP_;d_+u5IH,:La4K*KF&sE)A>bRgMo34E2"`jA0RASOdQZV<E78MctA1e0stD`.PGKt`)2SVG+r([2nO2m63s@oM)Z;CP(lrj"tBJp@sfZdHdDRr3lJr1g'U1*^OfLBM*(%WXJU/FM4m"ij;hjKpt3*Fq.-Z.^N+)>sl5s$=]>W)e^^8*)mQ!uP\`.,Cp1PW[7T,r8SYr[42C^Rhu/llNQc,dG]eEPVWJ4GAtDt`b"nQ57-NL"mqu8B0UGOpP"_Y>rhkPRK`/a7<han7Kt#Zi.c8/o'k0#IRg*d<j&2GKI]fT_IZYP*o$.ZtSN8kCfl$q*(,kq/?PM#7_d5S21;s;SSI#L(D__d%R)8Iprb'BVoGrl#B^E/P$WgM0@IptY`iElF?c*o3k8#JfqN[a,@8-fY?>#R$<,(u+8)L11F*TLm-1T,5-o/fVQ%"K=OM.@>5\?:`/7gG\1BncnZ[s"8kjp*'mrZ1EW8/C5C>PbUq;._6Pq>m.sdFcDN'6T@^C<-'=-1/Z<_Y?Euc4E1]Y^&VolYB%):@J+,bY-kK5&d+>[p!_p/Whju\..:&O@KRQQJ[fW:Kl>o]#`\T^C?1\1hd#Hm3_jj'=al^/l8!X5T\HFLMZ?ukI*9YRUg@f*.g+#uMFYocVN>FnZ:UH_TqU'WRQuJ\kjM*RAM8lD\hMAo-(`*?&c6^G"ireZIKRC6;'GX(g-a]q-k-`#SdN3EpQIES>"H_ILDT^K&U[dX[[iS&@URb+VDZ3m2D_J#5RC+E`lJE97dG`5Lt-!"p9*T-JikMe;!nD61le/qPa7eiqXi\32E+l"4P(siq`]/VMS#,[qeM"X5E22D#!Pc+jjPq6M!/IqII&9BOEj<G3X+?'JnBDn7d\g\Y'uXMhHBI00rqB!CkNW!$\^/-?^=%AVJYm_fhUi+#X$adp/Pg5DD*2uJ>*R8@;^5D`3-1qJ$ZN*h&-9RUP>b@*[X4bF,^417<t3PK"Ye;kp=C$nur\f+#h#t[GIc=&;N/8Gdb(G6m`cY<#V%S*Li\D=1:uL>@=*V:PK-mA<_.mg[&10Z_P8pph84u5+`,Ou2c$3F+o<qtQI"MRPBbbD"uh<lF(+eI]]Dk$6k8cASH>/jbsG6E&F.;`"5ReA)Z*gsTLN$K+a`).?:'im`aqpFLj'kT&JG6Rg?S=6q@bfh=-mribQ1u_X5q62]nEeJ?g`<o^QP*^*Bf2Dh&;k2_F0$VG-JLV=eMnP@5!11tm3A!/X]G4p^]+:gr;FLnOCX>M#uSW\m>PAE?o!,J7K^R.(n=F.-]'k8^<jFt>9(mdM3cN-Gm5mUo'Q?JA4kf\e]&_PEuZArnV)'c'VHYq$Y1s1B*g5aU5C7'mlm>FcJ3G8q:WUt\,a<<tg7aqe`pT(t[Q.l8HKR<g[$(p]c;C#Z_\V<s!3S#<^hX`Gd*0A"2T]"GNm^N'."k`DBZA6:G#X])g]fI%FjZb[5DQ<b@<6>8@Xgplj\aUD7FYe;>PjPD56,+A</>$HlXC*tY$.RbPUo,=mA]ZC=9k,pCh>1Cnnfm,+orh'E?j!dq3+L1!:KH(5Y"O)`<#2QFs]bjhG.oZh(+f3L?>Im=fJJ%&N!8[-ra^lf3,.BL/@u-LY/NJ2;@1-F(u/*^Su?!&*]3K:biGsa:DCUo%>@"B.G)f`;N1.>5kC".R'>:T.ZH6T\RDR1:5ij\76Iq+sH?km*W39\BLb6dD*fr,9W/9R7Z/dMf^#rjQC"epcSnbru+JaGijis^E`H'7KHRPnrIfBj-d)=!]#ktn'E*&n<UdSDQC9-46\kQ>7LWSmKcQ8Ti,pNKE%/E]dmSaiKs:QeHAGTJ1s#L3IQGBHiCDJ1Bi.^1kr%?"N_MPY*5Rg$S>Olq(*_RsK@[QhoXX_j[_:(Vb>:Z>ROS%1*L.3PnZ6rF+ZXbSPOq5^44FDWcjRbRf6/ZXj:QJ3kKn;BW@3#`Q<jD#>*1_LBA;GOXpandM.?_u2XjkbkTks*\>B3J0g<.Y+%.E<5V[qjL3"kFT=48jRdR93)%!,63%_`7bi2tcUs3&NTkK"a/$g+S^JkqOV[!E;Y#0e]qojk%,EJY8/a+JT`n$#cA:Sa@3sj!F9es4Ql_'52<q8N)C&-&V:m&+gDeI&8MD0D9]@!S]r)[.6td8#-FU--;Np4e0cF:ogdHR^[;1f(+Y5p4q`qL:jD`3Ign@!3?gZpEaE9Wi8$MH$ffN%/N[LWmM9o9:,GFFf"d['H@,j1mBMfkR]T!en!S&iK'P=$q0+.*DSYf%4"(B<F>-?!iJ6D>+N2.\<l7)":C8#`b-D%#La`CtGgS`QX:2SNe^3Y!j5p%7FO>7=]nb\ihfm31-p"9InR\,kIJc+C>KS=K-f&A'3[J$D`eJWF8SJjP7&PT2&E&_b/fdd5]`2\!73hKXSJ!ZUV<-q`R:S>riNGZBOXAtno@!(a]-T*ln3M?8mPXi!h)d^6`[-SN,;\:<i"L<>;c@$`?'8Zi;Ts1=a5akVuYA$WK<Wc!Z1SSk1KsAglV+f@l\(!2j89Ye[5p:Jt[$<hfRGJ6%etr\V&H\#d?D$C8ns6nPq`0:J9j>Q7VK=CpE<go5Ddg`M_c8*PXY4T96s0>+[C]l>g.=h"Ss.o747<K..n)Mq40sG+%CfBj\IXO6k#QIpiD*HO+N12uI8G#p"+!6VP9o/OjQ7bpi"g-"sYVN/otfsU4NR>,L%uY2F#Nfmh%:cefA!e:]8u!X8@gc?3p,Squqi(`*L8`ANt3AOa1Y$pR99%?$`G\H[rr"T:SZ#YX@J_PD;:OUr84-ts(dh_T[Nf]<8_coV14'B@%"M;but5M_<$0W;Dc?nNS1Zlrm"OZaH:2Y1QpqB\tSepcdiA@f]fC=26Q]0O$Ttq?FP[&[IN'4i<*JT/7nthm&@kjA\[UNm`de;Fj\Emf['nnS/\k:fT%JgSG[p(pHJ,l,@OoT70Z9R.*ULZR0iXO0#"OeeSYbbX-=I*#.l9U2n8<CRc`l8u#2BSq0i8">n2#+%bK(o@leF9,#k6=u0Eh3LX]T(QK%k-H0Z"dYVpBa'"'5(s0cc(I&UY@\%:(Ef,K2B(_"uE]&"0gOrF.!77bQMr"*>usQ?B&OAI4@n!_6&juhQ5?U52PI^:@mon_.^Q;U?%doH:MMb)I[';0Hr?N%p\:Fq<E8#BFEnqa*,G.$%l=WWF`g=o?E)`+S]%*UVO$Pi0-XR7<J;mcV.B.GVXu5jN,fsuoLXI,1\,Q36Tk".j3_H?t&%9WAfE<<Si8t`<JA@_KQjm%19(VU+pmZR`5^H(YiOD0Sb[3,aL*lHH9Du9Gur7@so7q[nL]IgM%l=X](IrfsO"l"`F`u-e.^82WSr8[SOT_9T\?Nn_cdRd&5IP\%7&9)a=OPWC6K.IU<:-4c4`lhlb'WH-7,+=Uuo%7)+DuuU:&d`AZ]iFlo+1i8Kes5\_BEa0#I#ARh*7iq:K`t&_p4osRO>dn!=cc-Y0^1^<;c@f.Sm?e"J/?Kin;HcMSM4,?FC2Cd.Bg?&DZR3mH!VA/K=ICaIIT$l!CQ.JEah^/Sfmd)q^<a7NXKF][*H/K_/g_94TCtI`!P*8a5"rsmUN"60n;5132A$2b"VG[(sEk`j]'VOFaV/m(>!?Kj8tSEcV^k,*q_uC]"K*aMUYL3Q?iWT/6t?(lIJqKk`)[\kdPc$<e=$1+L&>cNSD+@R(<?+RZ6"YJ0[g]G4+-=1qk[O6:/eE*TVf%_[u[hA!s`<#6TF3D4YKkfJ2ga*?fj^[*D+-]RF[8;I%+b?rGkLTrJ4idFoRoB$pBrYO<fUgapi^s,"B30e<iiJ5%EMKa;^1JLL)JCQa*[FnRd$7Xj,S'^V7Ral/ig0[ZXZ>FZ-D2#9kmm4]IC!fjB_pd+=l\;2j9?J)gmutGQ<S5VQ*#_@fj_UUn%s3hoN",kf.4WOi@dX\ufIpu>.GJ@qUsBPq2RkNEiSfXL]a]K#`M9gKQZ+n#T_b2:3`N"j.qhj:!@W]VsWG$9S@O`#e,JmW6qRN"/n#CB%T!2WgAA$p9feU:1-EOt`S,?kk:E;`c,s?1TB\Q:Lec%mbaD+gWg<NZtAA?G#n8"JU.ZCASFpYN@H2T`$Hsi8LKU.>5bb+3+\,:qCe0H5:WG0Sch#6]heVlZ,$aNhj%qYAtT[jHd'4a8_aMS!VpE<A+!<X['RiDb;'3-3fYp7&.H9#'LHeZL:(Xb\Kqf^HN3=5o)ummZ9/"PdaPgJ9BZtd`C'YNGn;:MGGW[u5t?14^'uHSMJ,c+u(c4F)#Ok;V+-W\/n+_,Z1G(H%A2]Z#R;\1ZFiRJhJ5s/c[[>:QPgG0,,%fWc*IE!/t9D%_\E$g#^V2T]8@PtQY;KB1<'&#FX(sm*Aq!KY'Ld22@3/Ms"ror.&1G+Y7J49:O\X)jeD$O<N*?EUns@E@n&>+idAs<K@CU^Q7ToG#ldp@Fmc50/&8)cp22CAa5n,A1;*Gu)E<jYOmH7El<D)hOA":0U;)%jEcDiG%+c9sjI`#X!)FPM1q+nKrliXIf$81'E8Mq,/i]I)_H/-.$W@]1W^8cZQ^h8\(/V9-&!9,tYt1J7]'VGL`eF)'jF.a8EVR0b&b>`B`GDS9mOrW>eL4&5'u?C$X37Jo's$lb.NK9,Uh:XH_[9Xtm>m4*I:sFdClnXm3X]5\V<2'c37Nd7:NZJ1,WWSq8R7)Z0q^dO0MQLfI3C-Y:NeAb.#;e<D6gX!RHgG@;co8Uc$G`s]H6LZe=*<as;Q0'&\i>-L>aKMf!mPNiF3K/G5$3r0:[Ki$]=s_in0Z[XShn+,GBi_&h[9N%Z]\eSqqgGU5c.OK!$Hoj""fdW'([E"!q#Y>91-<%<qLmSDFk<AUV@>YqQGHm#IHZY?-=fE^?[!Np27hQ]kSRJ$)5]guf.,nEWl3!<uVDApQ)Gt>m^I"OdG:k&Eb39b`=-R3Vmqi?>V\FP#*iV`7NHl3_,-\&l>us9PV%/?=RH8,T$hGS-@f&NZD)eJI4$$Qug<cK3%NMGM9rZ`oV6%emi<aHub_B>RjusPJ1Ip_YE/umYutS<R#NdaT*90-r46dnNE!F,WpD/oQ@+9XuoFJ(29ZnCkL^(J0W`HA/YtBMGehYr1QE5lJDBj7F4F;+mgY"&ilA%j_Xout#\(Nc-R3is+d[T,/bl+PRtqk\HT/,L>>F;:Id,74/KIs%R0NL8j?$2C8K'7YJQ8dt,sFm1sLtWjjp!^tqna'dV8i0u6qA0",tmKon*_g;-)ZSOXQu[@+jm'M_4IgWA-"k-8QZ:+S0[d;f2e"0cJqN&0[&qVo$u]_l;40o!a=39*gk[3LjbK71rSV3#GUX6%]I8YERd7rjsY4nuhuWM2S^7HpIb-s&rFjq=tT[-!l%@k_(YLs2_dZZe$.leF<*":"c5)'/^:9Sj4sC7=RcCd#X8LWb2A3;K89Qc(IuAH>F.@UZF3))cZQO::]WS4JsF"hLn3&Q_,j>)TGLeB(`5%M9rc5h1r0=.WTj;UJ,6p9]X=Ydcip6:*GIZj&#]6K!2K>orsXUQiY*@o<IUF20SYP2OQ,,Cgno1"Pn8a[^XTb-)A$99n'F:6.%u%ZCOMboYGYs&[)$?1-%&W](u\skl.[Xl&>)V`3kH3XcW)QH.]7:0?3D>`:36Tf&OTg*4hZA+?AL;0F5Q0TH%&&"l[IesN6U#:_m:A/>%.'@N/DIDWgM&5]1IN-_*0cgjEFP2Z7\7[R_mqc(QJqoD"2libdBT%.s/L`4o%5Vu,L6,hDMuo'a,&S44)&D\U[F]%S07^!1Bb1k=]&$2^e(Pj&GK4QP7>F$kjEVTBj']c+t6R5@-FG?M!LMI9YhFI[SWPs=r;<*"XS*0Ar38PMgB._<Adi?#]2h..HY3@QK4W4-3l5sGRRL'140.:Es6leI$Y?_[]9d!S.RRF_Z7kLMEh-9tu$/3f=C0QMB(id1>se>Sq`&?l3IRL0$3>0gu&.%<q7#>DCoZY\oI=RD'Zo1`#CQnD$1q[MIG<2=-ru%i:_WY:F/<H[T5/gDg!J#`=ncs>ln5k#bsj\k\YT&r?-c(NuL,1]#tF3D#_I*X29o\sX"2/T+8s'1rT8gU#tbdj`]3rqR>[Jko@.8U*L"i;51CcNp,R9=%an+2SrTC%luo.8-:@JV1\-0NeC1TYJ0"<YV$rQ[:aeuNB@Z/?t6_`#:C1,B0H<g+3.]$Yh9r>HrBQWAdItLX`f$S(u/Pr1DafNsL%(]oVpn`LkbYsSs7f]Ptl_;Vud8l`YaTJo1+YK<np=1R@.!**reUj.Rrbch&=5]DPb3R8Rru.*1`hc&g4p@bp0>6;Hn5EJSGc!grO=Lo9TVL(.[5RM6jL1`l&n`dCY`pE3s44[Q]sS-HjV:2a?#CtoN05K%^To?4.i><A>c.n<UM.=[^4m,XmKsBfq=A>[Ah)tLGJ[;Z;W%msiQ3d!6_2S0n/_8?T*Xl>d!i+rZ)hb0US'<5o%?B<6:F)Rn/^R]-hr'OeX'h_iko?bbo@*fACnh_U5q]mm^j^<lgd/>EO)@27YQtRH8HE"$%In"<UE1ErKNFnu3"XBtOgM*Dr)T[Q"F\an+ZNj4(/1C\^ur5.,XA5CFQ(;lMaJ_;<W3=4>NYYf'O*7Xp.V9W\i=glt*ljAo$U@,4/daNcW3>ON*q79<bfoDMpS`(l[CY2&OBCP_>QJUkk@-*6mPDkhH\NlCXlZkeT:8\PP]_ki*4%D`/Q&KS4Zr<S=<Ai9;h2gHA=qoH5;c1b"fOj(<^1-$?]Ruq$9s+(=6>f]i\4.os1PV6HTaJkKN?%5.'[GYjKr\Mc_=C3(j44IQ/CORW4a3Lm-[>334Y2+sOr9>lnal)@-cVaXJGSDi3E*s9W^SHcsL$6b6_12FtT6][NTOs.jS6XYo*$F_\3M^*(X]N`fD*@2QI!tX(I&;W+0*E(hB,au:6<dkKN:ZcIECg:gFL]q]\Q=2q]_IGnTW8ZZDcs*2^)3QskQ*uBW=M&tA<[g8p<N7Cr,bhYHHYSbe9.&]VBS1Z#sCGIZ-qrZhTI"H`T9\;-^W-\<l_Rk9R9J3mu43Z0MtZuZ]PdgX6q9u30oLI\,+Wg?fgm8LGAWBX5+b`(,mReKZZ>g8S=<kFkb[Cq_i5LMeHW#16sp-R1pBs4JOMk8nT4:Q;-NE\:K-PBS:JGqQB_u]e@4;1U@DWFEM9>*p,%#E<pZIG=`4Y#Ct!gV*pgKC0&$lX;QBQR;a!0k[.LQG%pNT=>3P,=,I-Gi,Si1[bDa&!Rp^1e:!OgbV9Egt&Z?_O[2lPA(ACSAMa\MLc=ABQ!nr\7-<oe`j.E-jc,*?9?*f,\]P,^P118HD:`4lF!d#Sl7II7kM`@G51a#&M$T_cmiducTF-\3XEM+u9qn]ERL3/7g+&@D:4,fM))4^.BAF^k=cF=2AZjP!N;mAo,`S3Qpa+d]_(0aa7YKq/LDjW%%F.FD3T9G2;>,d4p;X-9YGU5(<Ht[<`Y>4[*F::LIB(<#>'DYOO215$K2+%"1iKs?fU":CmsM%oY74BiYAsh_oG'C(@esN>UVmg_=-86&=>/d]t1Y2[<WO[9pUfa4r"f$d#me.2#hDRS4;?_4nUNLcJ@JGWco]5E`N5?j<ZRErEgb(`<V$puO9n\aNcA&K@@b-=6pP"s'?]SEgD($[ST+QWc_;3(OCbb'sY._-&a;qQs5t>1G+T#.rC(T2m%@#?(-++gDrOIb3S;]Fg=E=#>u@*0Kh1iP;QL'K;#ph8W+Uuc9*pS45!#>9dt+B.HIJEM\G=^Fg'Dgh5f>[LZO\L!jb,W_..FNms^GDJCLIE]P`'Nse#Rni#YTOaRj\865X`L=>R7]p:ICk65/-r]V6;o-&XTc0_t(6DL>tAB?#\,qeZf?I@e1]*s5CS_,N/oaH$J$f=^[%?VDZT(tC;m+85KDPs#5/F*K4(F4B8pCLEnuPGhC9dIT7I8C9lSXqsaNFjL9lE;)@KOSKgQ$U45!5"c"=>Q#j(2"IW5,qA<"%JdQ+,+2BYYHU#DUC>e*IjkBWgnc/H:=qAOc!q.`tdVN"/&Y:3i"U,Ac5bEl[NCYkBg*P[A35811rWtpZRi;?(h`;1tJRo,EP<qVj5!X1Y%K1M^dhf=f`-'eOQ5ZCn^IV,SiH('XJIM\DpYa1CtbHd(j!8#Y'7GO>+:(YI)Kc)DT-Z23sG'+q/kD9@HZ'f7T^]Y8d4)Mo6e'jd&rh1[DTpMm_g%6]u_jY1<5=ofnEp]*f!*0`+B;<AHr3B2WE&%30).MBY2d`f1X+]S18lE*kX(sgQRdYRJ3BT7*29CtX%i_aE:dfMD5A'OO>f%%2O-u_D"i06b>Rf!!H7nfKOrm``8Kp+#7]n>NN;$Kr,K,H7X$,2M9jn!EgL[(??G3P/dd1l[Ud<?E4D:d`>?[Ei1t!k^+;H1/TDs2@-NMai.Q0(;PO2BH%-/Eh@*Wi[c:^tu?]rBgA&"WBh0$qf[,JL;dJ>f/cV`D/WBjX7Xud6g6(FA`tU+P@ZS4N/pac8;%P_9dXPfI/Fono'We1=*XK+JsQ+5--q&=3".pX3al$-QAKjK;rOQK'30ReK-s^/`H25GF(cB]eU>JL7O'BSp:=fjOs5S:j#cIr!:kW\DW!sN#-G0@Q%];g-LtP@nY(73(p"n8?L$G\@R*4`nK]O;to`dC.BW\e7j]@)')a'8N-gi'P"NS1p)u4-qG_@Efqn$,*nbtSrjocQ055\QmqM;5ff*h8o(g<JSJpEEfEGL!#R1W+cg3$(#d(=r\`2^HNsPqbDrTnqTXV$\6L(C8[m3+;JM'l,iS:P!Nj<`-?T\Z`B1e2KR&60$0&jXD%2?J[m12nlbKEk@HLR)^dZnt>^ln]qY>jeDE02B<#"!Y2.hR-=#(qC=D11inn,PJWPFD\kuNZ$mDmg$j2[.-CCY`pA]G10L*OCM@BEnbqd9tR3LV<JLdid2'%YpQm6?Q3^St`b^DJRQHIVf&!d"@YP$?]M;r[b<&+gCB,;$dN[b8=[4C>["Cj[NlDXDlO>0-,V/n[?*qegJ1j\ajhn0f'5#Rg.i';T^i&YJsL.@%8bk,WVDSkE)/K!h7>%.tYi&igFKR#HY:^+cP"<X2-Gg:`:@g&EIAmbtVM/2uB]G+ET%Z!I$OeMjY"!'HJ/4k;lC?udoDIcOn]@7m5Oeq"7n@@"T-<&0FZ&ogqEh<?g"<sr_k4\*u@OuMVD5(tF5AG!o8>DAGdGs[t3PJ9oWMX5@.OtmU/p6uqE]s.o$&QMXSRb)*.;L"0go71ttI2H\Cb"8l>d#bRL[O3eQ]9!A\)Onn?)j8MBL)T2A&I\J9:BsA%1hJP-lmK+uHGh+b8&bq\>&]St\IW%2*4@VT]M9`]D>nDnIQIcT*@I#u!2hUeNfVr]eMG&sgas$)lQ$J'bEYkJ/aB-E-Y@P`d"dpgG!ECVNl<*Q>81#hqr@dHJ/$@u#YXj?pY,gZ#@W7W",:ZD)g^^P<=../VUA<u!dtfqJDs!#7`L+BRG]rm?ksOCF2$dlRGrn;47:MGh.f2FD$#dD==P(q`hBPp)Odd-a/^!jAKQRPql&m%b:"?0JS&`])U_0%$t'ITE=\S6(RrIR-Wj6/C1qaFk91=b2\61I"N3qBk&AFHckY(muK_%eB..7lfR6>.<d"lhntb-C/PSBNcM_2GD@qTTHB^BFc$`)TdX7(X9T.eo2!tLgIAeE_KUG4*VQg=UnKfnH,kCudO$0aqpJaD`:>%97-tDlW!o$Z:_,A;n+9Mg#i_(5)&EXQ94]fui'@gs7;gKoF_Qer<0^<0cG.1:)NX;``0>6:I_tYEk'/u\6ce.K.mK+&S?5ebAE=pPb-/bX7"TtAgJV,"R>YaDr9&g(j\Y>f<#9kSX-0&A*MYA\)6mK!A#eXbj7W9a[fU`'!W1mbJ2*EAHlD&UYO!7XlKh6M[FE5I%r(d+V!N]SP+N)oO1(mT-'A(Z(O(D=[FO\.Z!^ZC?PYl8I>VuEeRN3D=`h)d\Rh)OJ!Q0_$+.c^ar_hk,[Lo#S;-l]%,Dhtd+W%%'?SC^N\q.-,Vff)LHHs^*ub+k'PsVdl?`/<R38ehT3UNo!X/j<I(f?0$%>p^MKcF?Z`b^%O7J$W7Y:JOibu(%&8;gie@leJ/Sq+^C^tK;N,gT;?P/NN&T0.L`HM3Lm7,;`"#uuG_BW:>A;X]DmEVP>/h"q?K[jhk5N=sR],(13=Fq/%-=t89Q03dQ2g#JC&o\-U'\h]%<%qK/[NKiD@-c5T$glq7YB/O&H%Z?\aB^)7,C_!1JcI*'\m3!5W,"G/UcfX-sV9RPsQT:o7-&M,_<8%`""ag.uM[L:]a#YRPb2:Y"dUjUX0-,ffjXp,/JcIR$gOREWrrb1M/qb$GLRiik4B8MU!pi?SXQ9[YVT764n2mZBn-\hd&fOo9R.6<mb0sb(4?'pA\sklogh&_0Du).TLGLB3o-/2hHJ1gF8_l.OT);M8#!B(aMOO]!WBF]=Kb;C@0[ArD7M>S&aP$Vn^Wtm26Im]0)EsVDT$:]u4n3ofNL[o@!ifYQofBHH-15e!<_HkEjJfS`nn9sN3UG8]_c(`RA.dnQodP'@;A[caH6Fq#0S"DSDN0?l&i9fb:,Y2QJ7]'c7N?$u>Nh)eF#;L#(2kGn_LX@Q\05-he]8ul:Uj=lY+Cep[e3/D!UG7pM6K#0GJUgoKZEX31g+]3b2;N1lKAjCWBY^4=CQ:^iiNV:mN5P`L3d#!Q3kVWK:L[P'+/V?u^8W`JJ0&:j-b7<k*Y)iQJbc^*C[Tbe't)C3?316*#Br)k.T-m6pAfM@QI+aZq9>3q8MP^pXBM[Vg%SOMT&L,1VfYoY*jG_q:h..P!=Lngti$\Zpa.5V5F(F$6eP:@kZ>TQ]46\9!ZaRu()PB:uXR,7!mmcX!)DU\On!f5Qmrou%;9]`*KhN_Gt;Xg<I#Xd)+n90I-A42A9ki`l-P[bD9===JMd9J95?D@[Kna@,t'2/\Q?`T$C(Obq`![Ej[XiTIVL2_']aC[p'S-&4:l&QtBq.FC*DbW;[te7AUOu.#b(4VHib,%'-uM8[W/fS;lJeJU5lo_r1+pc3O/Igl?.Jr\G5/DlKS!WF;C)g?"-$_=.iX?nWt4rEY\maB^S;<uLSDZ4f&HBY@GC>7LZD<UF,s:?$YT_EnZ]m/9WQ4pdFa$qJd<3sCkrb!Pl9\6@="fEANbAB6emB5qm<,cRh&u?$HQM?&T?qdnKaqiBDR8:9Q4WA'%s!'V.s'K/>N_0P!%J;_X9,c5*b/+I'XF0uT0I+#m9pN\`Zj.?IR@T!iClC=G9,*&u&k^!FbejR=Q=)g:4,_57)I@Th[)q:h)`pOD>n6,[Cofu5KkE'_j:5?R0bApujft1<+;;-N#>bdR]+@i#;^hORR&t>%2s[/pp'.r'[CBXuRQe%%G[(J_&)iS6!2[k>KHfBi$,VC(M<Uck_cg)^-7]6OumuNZZL.e2'cM#@FjH.qtWC0*uq>sdWo#cLTbp*OV.+i$_`rAuQ$'30(o2[q^n^@49ra<L8?,h!Q))R\B4<].qlXp-\+,/"%Eh\NX<,&`#7(&&m40UWE+<?dI=TB@.jWG\dKl7QSm#`ooF5$t*?/B,jH=f\keO0fE!*o1!S&A$c[_#30dF%@mp/bEo0ZK48o@09IWA/9UJ&Tst_S8$!\rXm2.WfmeeZM$%AUIpf))\]i44PF?*#D53\XY4,G)/%+>bRhM<Z#;o$!-=%@bOZ_c^gMl\(CuNd*k^Ih%C%O&b1?5X:D#A*7G$.QP^fa/0B;S)d@1_opsPAqb$h00be*GjJIsCR0sQ$*2^__9V]#de83C'QM(>JpGW0lkK5oBd_-(R<,R6,M/6;/7%:e5:TuZgcoJpTM&<"%<$dD8VBKp6k<t_,4FS[;-PBFbdn(S$/1/Em:U,!l(oDdq_,q?Xs2;VX3@r<A%6tG`iSr2;ii>^FI9R7QJWtA.W6!$&9F/O4'YZ9pi8;O$-uFOJ9bYL+QHsLa?"moZp7al(Psa1<GG`CT8ou#d-3.p<<qc)0(o7=j3HH3:/oiQHX&n?&!!rSqaTJm6o6&k72_&TaK-<T?hd+^2AX&'r2h8qJG?=(a9,nrO>!?ptb&YF3$F9NB_qn&*,Cf%AG[iWXNGG1rJ1!k7](@pO?ibq!KA"d9(773_B+lGQ%@mQ<<PbJ03X9juY1eH?>rdkmbqi7/cli'fNr&OlFS8=UX'`X)/u4Wuj]iR9ipFkNcA1^!sS.E"@J9(Br5ZP/FOD)Y&Vi;j!YE!KI-CW&\87)G\UsO?,p_f@R%F;&iYtX`9]nljO72':kNFML"0GE@c[:\p]b,it/`25S^/Z?+0B#BUL(mJ]j;dnW:&URjI/_(+.:VLl;Vc>,Gu"A)1r&?Q'8E?u<3J&.*m__T#N1'8`@,EtO9*T@=.)qYpIg<,#u:0.?]e7J&Bb[^d_j`N=H5Q?%XA0sEUD%,>t79!'09V=Bn#t*[Xd4l-tmA`o2W/-@#;3sZ)]p%I"30h=.!7;iA"$pJ'Q4E=2(4@*3=L#:2`,H+)ntL_dNA3VJ3ok0!]AhY*k5QAgL'e8J7)PcO/r1p6BqbJI,(BKeP?b\tQdl.PIKQ:tbPW`o]<FYm1KYG<O\DT$SWtI<N`HAWT$21I0O49@/R@b_nYgpPOR%b<BNu7@K#lb,^)c09V>!,^H&64d`-N^@6,5M9_:T/]'T,itZI"1#UL;;K\3Rj,;:q##HmYh8,QDpNe>&b1n1c2W#H5R@[*f_RE-UVMu^]G;oC_(=KEH(5tsIGODMNT#u2QHMRE7\1]6e(Sq'o@+[^<HYC<lP;Wm(7bf0=N8:Hn%)ak.*"<h4-FLnr^-7K@;I7gMi&&jpQI/;>E)iOON2Z!hp"P#@?I`>l0N=s[leo3Q4+1S<0U]hg-6#u#n[H#&)'eODWa>&2*E#Y$OamN&Z(nLt()hkc9-pS<LQ0.-R7JPJ1mlk5`WhQ5!);B+'86iu`h#[1_\`5:fb1j:0'fJ5-"Vjn&>d@Ye1>#LZO2YJ5h9^$kCVuXn]tAQS3b5YS"Z7obA1MeLS'rl;f>LKAG$'0<[-0m0,in]a<;5/0"Rm?,'bX.Zci;UsUtC!LZ!D@Z\$:lbj::BD?#KL]l>suJYg`tJ&4+0"?CUQ%JdN.9dl.VeWLSFqWWOiNC`8NJ6QO`b_X>CCWK:C.l/"c8HOBh1([Mnuu4AC(h<M&:Z"pf9--$if<I!B3Dr@Z`YpX)qQ1tABHNHIl1c"/rSDBOuKqH7&uXWWTH2[!>4EG+(CJ8*rQ)R)(_Y2LA-=5GH&;#j)\#f?8UW&'g_s#>7nRV7p33(:@3<#EL+6"f/^21:'IW1Xm/UY4-,4d1Fl`BBO2i4*Y=!PBju@4C4/c_n"a:n\I_P^d>g4k8Mo;_iSst`I\cNTU(YG@/5%jRE?3n)l(7:_V'.9aVlfQL?\<X5-+6$RT_`mXH-=`YmTcosIf/gdW:!D:?ZkER*!QVqKg5pUuDU^fU^:%_<SH0#g=)2qiHK<!_-*\XE[3^fle,bP*_RdiuQZ\dU'#^u7I.<Ogdup9)<quWk9P'ArE-CBbK^Rn4mEhcIo@U8`W[JAYf\9[eLQlPO(6B^cDd235FsF>B30O1V7GREY>m'b,*bMZS)R:'[o/%4:kL_'DLdL>r42K'oAcIqh\Go^aQA7tar>@YXemSeqHUW5=Gu6Pi4k^:*aJg+]K?u($.VeooWhQ0re8P=cKFM"\e2!:h1:0BnD`pe^84^9MEb(fnV0Tt\q2K$G!1-aC;ekrmWbL?dODMB.7@Enn(n%-C<oWhV!-[k(-%n/X8G#FhW\a-Ch[tPGamk]jr?$KkE)5VZDj/FbciFg#n^Z$H40o+e[e<\'(u6Gm]%"A>".L)ssK'&IJ#r(iA6P>6]L/a;.?C7IY^rg#.`ct%:=88i4UI[uKS=J1q&3Ot;dhEB`b+0a&s>2<N(agnPqX7:grOKmF8:)b9WDPQ30')n[?<T;>I!t0FqUL`R5Y:k!@J3no@,`IXV?bO)2S'^5ud1ZQifjn*u0!MNck2g`O:sEFS7ekmn4mS1O0#JECBL"?3Gutj'r<dK_'-_Vu5)No%#T+<drDnq\srZ'e$X_"G&=klb_3#3GlNSBa(F[TL9sc_W)u:=W14G&>19%a^Z?@1h0;I9.Q:c&SG7g2Cust&[.ao&]P/h`Yf@aZA"Bib2c>JB`g(]$0QR(p'$C-n6-f=]P.*g5`T#o*SbK*=@tia+Sil3@@3oM@aRknN:aY_j%G@g1IsU&0Z[el_h-+B<*nOm6(n!MOX-`fo'7)?MogKJZE/I0I4?T[I[@*"T1&,Pg'=Y?P>a+/n@Dr]c/c7uOgEnl)$f2.ntC,JRaeLa0r_UWqugbip[&;?44<o'DG?sn.o]9/HKgX9%)hjXe`Ok@&,b;Kber3J\jYhH_@o=B[ptpjCToZX%Hfs_NC7I>'G>'D3n_ZX!ME<'TjHX4EaVV1bWTfWIP%1`n$Z0-`<kso.BS+@4*l&@H(M^f<^\mUEG7I^"8TDcdWK=D\SULhsa;!*YkZQ0Rl+Lj*rRgA,<l:Y/sU4AlqK\)8ug9irL#0P\LI#g4MG=S`_!r$8/nk20VOPU=ElW_Xmd_^EeUD;^Pu<PP+#!q85j]$bY0'"%!2-Mu:&jsmUdU];?(&.m7=nDdWdmc<KtEqr-J.eN[mjERbcnh8Qg)sP8F:IfM<Lrep($CWOXX)(9#^<p!K9W@OWr,E#`b$Qk6J$gjah"n1QF5h+QUu*O0o<.BP^((L_B'FIiW=D:D9UNDK*^K(ElouiQ%]6^u^3h,F9f9CHbtlSjf^-^13ra96;o47)mHE,JO0u>LdKse!=*0pbh;'PtK7_(@Tm7mD:2Hl&Y"?lNC%=n=[X)t9prun)Dn_1I8NJY<2.p1H4JjB5L$79>(*8/BZjO>-,D,1F=/+(nkQLahqpl5N!kN,CtH;5N:V=M"piiuedS_*ru2%Ol9&kJIhAHI_1#",A$\[:@]t7G[j2/=`0KuBo-?H&2tuV<#o7N?PX*bua5Hq1%`tRHY?,.HQTF9=_.*`;/jq<4`+*G+,R6K3>acQn0SE@8&HLFjYn)EI,3@8G2L?R)MqWa;%UE)\jco6l<fj0TsDKi&c`Q!tg'u>>Yu$NQPsYMlL)^J@RqZu^iEFCIt/cKH[FTk&!tY^KX*2?pQV"':ZtOP.n?[(]FPF%qF%*b5\]toDs=5.Q*APiA%H&3-"Qj,DHU53t-;sDPTZZo)/W#>SSgdR&E;sETu!.R?]fQ#;G&t7BJMK7!n6tE5&5(A_eJ?Foh>b0puS8!N3^p9VJtZZmPX9!$'p6?*%mR+;CV5dKW`*'X>]B0a%#.C;W5+i*'#"D2TQoEHIW<k;jrsjU*&gF_kmoMBnL7bES_]uUDgl#_820R4m4^g8_>Q$bj5!W,/G0gofc,700U:4n9J1f-nB.sJGQcV"717hK)lF)`EUKu*(BEj9A_%\$((e24lG]n3A(P&J[#Cg3t_3%$fq2p$&f\binhBC4PF0=:D*#$?Go6Ehf2i?3\^qnT't>4k/?%M@g<?QaJF]TbSM0Ot2`P.9RAE<Z9n,j\R4^,62b`@&jHgG+JOR@e@TJeMZbo/:'t,-CJK`]Pj0D`nNH5%6$g^IN8'%C>SZ(+>/A'+rDH4>b^H:O^r\3SonFuFt[r,ZP)bjfE8rC)l$s4uB&V(Ak+m7X&pVE!^a`,%&4$-oO$:5:jQ/^8\arH>3ja!(8?Nn:M4fL^W\pQuVF?J@tM[03F1u!;!_S(@/e"Vbc9:!A\Zk[oiZ+jZ0cN9XdV+Tg)cSP$TNd&d`C&YQ/'S9Ra[9)l946]$]!=Ab$"fW_JA<-lt?NZCQi<f3ULKQn2sdGZEY*(NLljV9%h;gXaIUaoBAN?4Ybp&%(6FisBkWoZGsk6l@[g%=3TnAD7r>k*IcZJS=5[=X17>*ghu5^dl_uf-tT5ho3HghVSZ'!BPSOV-/W3-hYA/-QF]#Vk\fe\ajM0l(S6FER^%;s;N3LgbTU?8Zih-g'g#`"7C:lrDAe^_X9Cs&4]LLDCOB\`d3_Mm3s.GKhHrRRjKfpDGgQjt2_IY&23f1UJ@Ug%$&[2U84NPiZZ?F]NZasM>G5OpAnp&%24UZ+aG\"_@20VUeVCFa@DS4Jmh-]?[K,9p,Jf5s`=-p9)89kRR!aXclY7=2nGgGV-#stn@p+5q$HCHM2D"ZIA/p_X_DA'g)DUK;kCdKioeb'0p5iV2'(TDYdV[c&FOn;Jlf'OXu4E].$.[0+Y$@jjm[]n5+;`]NIB8)!)R>lJeg'(]T%co??.SnG1<YDQ-Jr3&;/":2cRao^X-sd@`G%jkYV*%T^-j\5;!N4?MP45f,@[URR)thsNlQ+DSlF1hO]%@-):Mm$rf*$L\IJYf24.#:'Y7an]C,q8"d2%n/SS)[sc*>qiAVE[l'RA-7C]X_l\/oj2EV2@L5p5F.;qPa)==)eGD='J<dB/nV]OFD-ADmH3Z6r'@nrOe`ZnrBTs_jaGEd@*KE\66IId`C:ih=4/h-fZ^7/D>-@qQrOnl$0q$<uNORe`<Ii]/AhPT'/fA=bM.%S&fOE,SC4:@Q<j:#5P^e:^]SA9f)5IdLrqOjgCJt=c).(opMo/dYU1]i'\<JW`JK2nUB!b:B2j5.52-[>9WNY:$%Zjb,Lr4d&k,sh_.Q`uMe%dR>4q];^$0WIG%emULc2Tpf>9[16Z"?TC]lZB<e#?(^HIj7t.3>uhf?mcFG\+_j\_\f<[l?egqXUkVF`@t:/,_/YT7iNER"^B]ap@HiQmt6Y1`K+YnlL&$G$T$fZ:i'@5.o%\hNKO1R?pNng4^gAIC1"nP^V`+6Srd?g=46$WTMn=LVOH@-I+>s6G6^#b!<.\RnU%NMB3'Fr'5k2)+R(j=Fh&DNK0#DZZe1(n\\KQJgG$$E^%TY.iC8fqR_!^7$,a']PbIF!R4a!:Md:8Q*Fe>,A^B>Qhq%7sG1+bY^g4?673##Kgqh>[PN*Sl>-V0'"`dsXZB8OOT1Q#`e==.Qr`$Sfqn*:InEpTX+.-g;m8H6[G^R>pY/cWdP$O(a9tC;pr^T!Dhe)^gMb[+\Ogdi.bXm(1SW)[[hDu+3\?;a!al$tF,o$-U%+RE52A"i#L33=5A3sMN>I99hPKjE8`emk$`igB1"=V`u+2<"QsmQ".SCCt)11VVOYJ),*@pmjIg*2YWRdaL-3/UTcOqo)sWjQi.$DIUG(]L=6]I5HQd2j)eqabEuGaLKg&rTgOYd^6="?*_7Sh$hjL@%@*]:XmcJ1goK*uJ&[?0=_3ko81O2^n('LZ*(Jhi!,<[ZWe<!3^'5$t,K6)lb1S<fmQg+EDsdCNc%aZ/[1:b_0[<k:!SF:JQ(PZXE4PXf,Bt19.$(1q&PV("NUE^Q#!#Bd8'+77F8;g"nj?HS1:g,TfMl$M7"Fo(U7-4<eH5nffLt4[a]b$3h4+@Cf]liV[KlC"s8^c[(NS%]dJu39bn8ZM-)V-,T8]r,akiB=<_B%"7_&3g`4`-WI<M!jMDd?K/j;9+oQK2$(/9@d,!.Vk#f^9*m*UV<]6n.GhMR@O\&6Nj+t?/#WG7bUPe'r$2T5/D8@1OT>s$hi"/5u(Zt.rk*6^2k%d:rGrsW%q[usc!00P`h!,_d@jF^eH&BJCdoonEYMCq(Iu;Kr!jVfTu:<c]L6og':PIl$^#/,GbrZ#?M546)A[S`Zaf<`=Oc(G8TPof-J1==-b@<A+*9g#*_R=7nY4b)IlNe')Ggh9iF,!eaXtnO<AoJp-<AHUQ%,S/Vo%B:fPBT$]I_Le3K%_(Pp(jPL]bF/LI3@f'\5fQn8%IkTINaSYqI#9]cm4!.^/oj=48<d/\t7Z1u2`p)uX:)Ga<s4&'3Gj-jm;@mo`F$2%ugXYjA:SniW;o2XJu>I>jH*0?M]qW#%ITEoeMIdN<]Q$T(+E!RYMK)DW-rm\,,R1*WudofV6%[&hX.nAj+Ae!7dM+Jb^>Ct?.r"3!d`2.o?MEW?+ZK>XA>gOk\E)W/#(*mRf!(tYEFTd8NLHM0VAs[;Ue8>[(7dF`;n]^;JL2(UFA13/n28?s*Gu-_"8A!(A1&DgpeM[d)-\sBpibS*'cfL2a=V4>j@)Gn#AqU<pMm!!V4CW=c@qMRRc#Pg303g=7^%/O[N^q_HNL2Q*4CtGh,OP%k[[eXM>skFM'=,$L(%-eY'L\PI0k@2JN*D<Vkg-lC1\3lo?5d7b><c/.\"]b@4<:,fZ_EX6B3j$OV"jhU2Zho-Vo<PPj,0p/F]j*kpK2di=-[*!$DdeOe-$N39)F8"_g.l%1(2I=5i<(WG!uRfl9W;</V1j_YH.5/dXRQ4/MHM)na1r4BX4/i^Bmn\:B&hs;h^CI!pMd+tahClNS4SS,bKOQ5W8,N/->`7dDY.3.&ZkuNq/D'WIgr!78c.@T^V[HMOuJ=tl%*_ehYuQ[<p,'4"%.cE$+@GEn.g"sjgKq$.Z+3usu*T,GTu2)u8u;+q\!@fbY+_1Y9]:/qF;bGbn85/(BPYf,!e:<ZXAe&NO@%/?ojG+e<OfFA(4^ihNfWTLf6u<XL84q\`tYSnPbn>/%F:%8p2<,B`O+F,\JBg/,[O]#!=LkN#Q+l2C>BSVD0TM<.->(sX=b^C'Z[l@PYD?23l)g4<YmJBc*(*/1+q3T&0b!Erf-#rQcVT;5N*qLd./huG`BfWQPSeI@"sDZ:6OJu=gAZQ,+[4J@7-0K'DuHD&b-^+1Mu]pn,!\a'Ta]s4hkPG3/90a"D6E+gS#Vn7"a&gifpR?N>r0)\ID'B]t..N*HMH,r7or@!!<Dne"?)T^gIN[hk0kdV&K'YF]TF:.T&^l1F&I'^dp\/`%-m(%d+[4YPaid.r2IJtel@G>#MY-Ad!68JF:'Yb)U1uo$&8[Zs_9pC<-X(-[)5NC6_+\ip_tQdQg<[fb/'.WQI-$j?3j%f+]s]lm?W7<NY@o<AN'[BVlA'sUsbS.6q/D&Ki"8EEbT-[%a9K"1;q,dY)*SFS+TdUp6!pVnr%$KZUYWlOq#[c$=9P#LgJE"P]u]\(Tbrk0adk.Wi+h;>kn]]1EDqc/rFM8`;I`4,)MPs%>N^DJKE*c8aWo&?jEVfQ*8I*_RIE:Hh%HF(W$&RNes]C,@Q?7(:nNK[>=']cEk"!EhG@mEJueAJ)BqV!+'rFebMr`PMQ<NMeG$8BNE[[Hb8iqn""Mq/B0B4@rRa#.-h-W]rk>UQ;1H&EQq@(T`o4tG=qL<u<&kjY@'iQRU/_X?$4g*bQJR_%'1!(E3fTn)54oQ4-,h6]$f+E0UYTPJW0b#H^/C37<9I`S4>`!708)LK;bR=PRVaV=sVEIU_>DVqo?dk-M/K&S1N)&)EiE7biP/V:fGIBOmg;aRkr5dl+f1u<D5Q[LoI^b\+*TY\ISQd7OL@fNtV`Es1?qI%&<''U9OSHl-\;aqHU!CIEW?RE%NHp\*!9+YE8ec'/261\_T*9l#t[7J`n&=1n_8B@Rr^-tM_H7'[@lf(5$hqFE:q9n584.%lmFVtA5Ne"0Q$h6]DO[_n:quO&,QI+s=KLo:R#]t][5>=tDdooP''%5jf*K]"($IP_LdjU#^V#A[>e[_S-Ls5[&$T/`BW-<[#qZ5F0GVX#\+>qe>"7+kiN#uFH(IFtZP?<gQ^5&>Sc<^H)'Y`Aj)@LEt=[[]]OC1HRcOa)R=63\F>u1Qr)T8oq``/\<IkO!.1:6CM?WeC$`4PX1!nNKMg9'QJ#`Y`D;O)N3VC]s';#W0]!(R_A1sl6bRD(A>_(T&okt7<N21o[Q;!(eC=Ir2hh,>eeP7KDB7\ZcS]irJ2MScq^Gr']6RKt.DR3O$j#I8.d;WlrA9B9O\*kjGod&DWp%lB:)s.1VT[uer]<HJ9L=$!Vm>LT+Xu0DWNsPtj9_oT1Z$\8;().OMG'j&(`Y7;I_jUW?4;_isjoQ->"8@tIhQi]`C",;fn3mhcj!TN5EFlE^J\Kt6GLMVD6%c+?++e%064FNV/NtN47F?t`>D._1%?9[fYmsT\E0Lg%Y;;TuF:S+Q6u)-!%1/GhGei++.dGZ`in5%7,dt*UcYcCB:"If1QQKIot2uo\fG.OR\QEdVYFH#j)aDf9TpI5%i[%*mYmR1?lIOH[Go\sN_V8'\]ZJ#JgiR<GE8+m[O&`Z_>TG8@ah)g+IFbrtk&:8jR-^AlXsi&bdX9'=u%HH522WurnZ^,]W^U[;TH#sF[-$0J*Z+m,?/V+qWJ:0G%lTD(V9e8V'<Gl.n(nW2.ZNsiZuuuu_RqMlu[:u\r0KqN_';n.;-!@KB:_aRJBOHU<FrCN]KZf*nW4lZSnmDXqX@fmaF(;9`uoJ-?hDA:/HR7!$96T3n<dH.Au#L[WT"V,4SWRh7;J:AC-ZYo57fcG,q$'r$'c3F?f0T.rY.m8_CM_H[`)1r<g0I@?iqM719Tcm.YF=T"_EqOLnI*AJ*e0?#G*G0jsNA:p*q0CF#>AP+=/3&SGq4TSm%Gbq;/(X4O7!JRMN\`Kn4e@hM([;'1:ZW\AOVqpEY@Rr,%=G1DM$K`[UU_CV$(^>>/%=&gC[*LAAl6?+N`DUph;k:EE9`1h%T^TKGhZgE(0o-cVdt;#!LA0lG/Hb5Djt:f?mJZu<mI;So-0k&GlMMgHGMFPg9$4@cCJZJuA/b/Gj"XNnW>.A=a>mHlcQh3_)0_.f-%H,^.,fudbFRqkZ__7H>Cm`?F4F>_%YSH4O0)n@Y%55Wfp!hosZcM@9+s?$=l2Bi5^CQof^XFKH'=Y"#)t!?@m;/6B#*Xd`+;1bk*W?,)<G-3P,ep)]3(e3-QHi,=ASmP#r;bg=qu$8,LL]Rih:P^CMfCJCbTH%s<ZAVlp)`',CJLk(7::NJ+'+k<5G,hkCE`>fZ@=>#ig0-LtHfg'*%[52pfdE6f.hD"IdAsmma_0<"G!p=YjVKSR]GQ]sY%I/$r1OENUH7ANmec"`fM>XPkcg#/HkihI7&opA#0])J^["C7`T\;B!,+FBsX;QkZ$@"%OKb3SLbS5`X:A9JW<k(4%r'T`nZ#0B/iDBABXRt;7lp/7Sb/r#PG^F3N?6QC3?J3.-KljNd#QQd0&Ie'Dl<[0?/gfs@Q6aN&ud'@a49I^o2.aDZ8\mF0,3&p[`cOO,("X1G)H`*,"]+NVLPDc+pU_r+]0?`?H(ZHeXa>258h@S9+7>*hT]*jdA%PQCMmh-gp74m:5*_A_Z]c?Y;kHY&b'1+gaqa3]L[_faK(K5Vu5/%6:$;O]@WX-R0*;,h['X+]Z'1o*fg]p)lV?"*-"5'_kE-S.PTn7a#pRs@qkt\A&mL7@4(s@F[mUp%BGQ]X;Nm&ep3<'h'_*+3bDgj4gFq_W732i*sTFKFP"AV0CB<;Z1T%(!riaIYaHb)Y+!A@(fQKgfY;:5pa3i51\_D\c>h$_+H\&NOK=huX^B@iTh&q`qpHVHc/.5BUeX"g]<(on[QMX?m>ou#YJg@X0<c$]cPJ^)faMU(k":nU[e5+\(A%EMu\k2f@Y9A?!u\'loW#/3pe\OtcAGFbq3`#aj#G*csT"h+D-Lm.RWk:V.Kp)68>Ir=i3W[Gh@FKnG@Y`FhBR,?2R>QWdV7D5GK%)*m@kUk1NSRH"],*jTie4u#S>S)./*Ncq>IW\-HJeFJ>se+Jc)/"\j%o'haHseC,7K[DGsspR7dHk)A[t^D,@7"]N4eNDG]Yca0I1Z]k%:8Kj5M,W0251G^4IjB!=r:UeDE_+Ph#P^\@I/!@H:Y\gC]@I\GsSaE$dWaV]&[h^^c?2=/.?$T@ap4,D'$Ic%J9*$hD+jH?sk1Bb)u0XpA']spL])s&+W#;JuZY^6=Fk,kVNj,ulIpi47MZ8lDFa[AS;>PHcnM:F7)pemAphNYenkr\!&E&>Q1_XTpX'g7I8Rr/HZf%EWi6hrFZ\Oi8:?:1;l`i'f/&XqL>V<Y]'^q:`RO-7$c&ld`#BXt`r"f'[]0G`_1(Ni;"?1K2"k%D)<CeO\t[f!'P(NmIo(@NUBH$U\o,Zes6rn)04urFCImGUi[rr9Ag,Y30Tuine>&$pGC/2f2#`TTS>R"'Ld;/+`]D(3(q\'["9^YT!Ut[fX>?Gr%s:T,KW,#m5LnX:58S&$=4?C/#!!2.?$6T==4Wnqf,fo)B*6d36fY`#5bk-@_*:fh(D)V&AAeo>4*-HKq@:8joQ12a4;o*/h?o[qW?kLmgSG/_g@Y6i$uup.Rho"XrNSmZTt"(.c=t8?%1uKW(p[Hg1jQ#>_&:@;nUhA]TSWk`@m5-$GT6h]&Ic7O3%</Rh.$_'6+qQ8'0NHZCA<IKI3:&V!A/A=+C[1'o4sdnQhiI:F!^M:FSl71670ARhlcp"#$k9F_saYp&r[,PbTt#$mUCCgjbB(<B*C53b[(DB"?qZ1aXHf[Y7lrtHRpqkHf;MC@(OPFck)_RW2-._R4@E5<"s'69Mm>f)V*V?3I9(ED(cqOB2iVMY3K7d,SI")beIj,eZ/&(&@/>%bceqPscHc*M5Mb/nVK1P=q:Q`g@^"3AcDqg1=.K=$K$;[W%rL3&`BY(Fm12/X6D>^<j?qR>/)8GqPViDsIf<7=bK91c>5+GSt,5#bZi$8Cl,XHjjjuHpjBa#6)@l_?^C+[VZ$dC(^4sU+J.hO8i!PsXY@m%qdf'&'Y&?]nIYps]nXOAhA7nq84:.=f4"pe5,c%_t894jfmh;]^<GV*m[6bTeT@DtQT1Q='4#1mf"Bj&.#sH%I!PqZBEPnYmA.CpNQV2KJe^q,6cE,J0B^c.n?BdY&sN:E1MBSdJfU$c^UZF$^KB"o*+o>jqtjhkL'VR/OM1C`)KIphY)o)[=l0j)ZE7F=?kV?+$d^oncJ(b6+F^?,jB$<*d6p<Q;ob@gofa/mB/<D4E2\:'i'gX?:'g36MXRkT9X>l,\bhZ\oE/)""9SA:pLOXq8Gh,>?R+.Y2MsaQl3(?9FRWY/E]<CHB@s/UP3r#K5Hmepu_GnX9LaO!GfI$g:^0kL=@EVCth/E_UnePD,W`aYZpkgm7o4']]fthbE."@g72&^m>`3Eo<olpV1(qNot_P&=DYQD[np\;H&geDt+"&>:EbDBOF3eiZZZf,70#Pje?5;p_7gX,_e-i!-(f-!ltDiaG12sB2RFF=/c1P7S#^WQ*i`B,o*LC&jDHsXi2dY?ioQ7L(sS@7kb*DqR$?O:[&M(3dWu/@ZmScGIV=ALbDg4iJ9(T,8Dg2QbQ?U=<f(;(ENNMS5pEHFo[2WJ\^P^3I'nk[6;><\HFn0&uSi.,V6Hid*<S^F;Jjl(*FV2nVW[k=89uC>:bHFMn<p[1V\>-\[K?(^Uju#!R?4g)L9Q/%Gnm=p\mk3I`q?(@DGi`2jYc,FM6d/k"?Q9@j*+j=sB@mTbV\<06l[oHI'4gD4]IZ[$'T\TlYE\+].F7?F/P`*>&`LH3O5lL,k$@fIiHW^o#WIit@%VTZ<tjoL0sXhBK!Vo\mUTS>ca8kaDg;Jh#=jh/&+;3ojHau#ukZb1`/cpa$ar'CA2ZP"jOZ:t.ZmbmK+OJ>eQ1Wqn,Y#(h[\^kd1+M;JQ!:,qO"<iZqbTTm08%=1S"fmY5>'d[l/Gr8FYrDfjI+K/UqKc7-t@W-4p]Z"a].Y$HQID=F?@QGY7.NSCh\PkPQ8a&osEeFI<)>F2*!0*0/Tpn=h0ah.g'TbJG+".^Qg@D]G[K)u8!+_>7%t*A!`,"b7mleF'H0<1`e8"J_iqRe0&`Da"0e++YT2X]CeQ3E%Fdf<uF/7]&hItDt87_V^=pGTCnlC#i?bMq`R`cMSlW&SE(^pSsF;q$UV]23I+JVlWQLg;qVLYap^YK5=^I@P3=Kb3+>'Y'!eNdfDVL8"7fNR5g0-NAL!0ofRE_]Q5PplQG;SLO@<"kDTQiaSL',8"/0Bp,[R#"KtE\VhE_-JWV?SMGrsAp?_(E1u;$fQ;Q4AA.ZoorUH(5"?2]e>a<!fX>2"DAZ@`SY\fh@eRe./8)CM"6#E(B_c`XBmHT:.X[=sMo,qa-A&DJanB2\m_2:5mOs:,W;9>o2Z#.&8mDEK6obg2)$DMcBEejeMr#54H&pZk6Y.qTCj[lRo&jSa'S(Gmp./RkTX=I@s#c>AY:/u\1bNBGA@ZeJ33^Q^J8pa[o,h?%Bg2t<)In7^s9[<p!t7UqFm.g:GnQ=]*rLTH&3Ajh9]^AY,E-G-'E$>+u8=$F<-X$+']:Bu3JZ/<@p$90`16*NJ=2]YC+gD]e'JP.dK)1:`]I!Ij*lpdo&EQcb^=Kj0cDG3>@.(!Z6%;4M-Ujb!Z?^^cmAD1=T)L2#Xef#)XlLWr*'ruI_>+s6rXe-d2]HB6NRb`3U(Gn@9qDM)7BOl5S0scqUnPY=]]H,,#m2dd'76X?q530Po&SF++?e2aPIFKeX?6P7b&kT[hN[L!oV!7(ho=PErb^12f7l*)/er;:::e1+uL7^s>k3.B9$$hKu<<.GF$DD36Kj`cLI&?7,=%%K\4<)ZX2>olV*$=,IREu,00E'mU8L!,qQBR(@=*_#"9Z95H8EQ4!$a#c'PqsliKG:>&,b6+%GOs<Id7/-8s$\2E*pVlI6M=[kkMf.l&1\hXq\TB^TN)fMaf26QKuqfYMH[IMp)sWTh97"ROF=;itbRm_cAJpJXN/!:L'#n4mZe,1YL2rY9r7"W.kX^$(f8=(!,E!g?_!Y1*jB%>U2_?98q7#ju7C4X39u@@P8GLb@d.V0!tr]r%"\[:f+N)/](n4N/?[j$UGMnYNT51NQ1XLR='$SD&4n2#$AK(:jJutq0qb;2asc]P7NJUAWl/kp`V"-:+[8EEP1Y4t[KM%Lq$h<BmOl5CUuHu.\8'7d4eRg>N:qEBdR,W^/mD]n'/lW"Eli-u#$ma\MPsK'blV-9/6L@B,-F9rW.m--Q&hf!S+ZK.g+K5L0"IU`p^Qm=Dr+$QC2HLTtIXog$R*Kf6]"_Rigc>5hj_rf4\GV(P^<\oKFf^:fki+ImGDhDG.e-Rqnmu4X><`3l"dUrhaI!@GFX^]l8r(9d$-?et!G:V0ub9"`1Ba,ut.!$`O><:#<bJ,QkqsV!&@L'Vb*L1)P%INnKMu5h44c&K"j6q!j3^+H/QVSHkqD*V0n&]D"]s,d2,=XV8'$(r=i*Q#54+\$XK3BHFL+8kR2QJee`02'b>FoE0<<fLC$3*$l:Qd&jY=d=RPApLl-5KN*boE*!5K'C`nte`T_q%,OM`#btN7_$[ml#H"5;Y63*`/%LN,$lT"Goq<,#<K+^2`+FMag!ZO:Y'Ak'.#fE31`>r77OTb5qN]1ud"dF@-.%f&8LNX@'AXMOUlR9'1[lXdLbpPJZ-mYhe@u,551]]GB,/n1e=G%,Qu&Y$Oj-C"heH609NY<g!i[s8-ZSm*N4hPn=PVY]70E=P@W[aE*2RIU7!HK]!XGH]_:78bOI2)2fV+Q@6u/i.@G`^[5!%:/EZZ:C6i.Z2&tRk`RY;fS"->cp1AT>uK_6ogEIN,*G_I#dGPZ&5'f>G/@A.S0B6@J]hcdE[\k.*er@=/$:o1i6]]N4_n.\AOJnG5.F2komJP/8OL54Q&)#G<T!9EmKD/nG^qeFQ_<a:!M9ei\gRl`95ncB1.c%?rX`8Bqs&ul=M/>^?7rsiMSH,RBf7l6MEAJ']H0d:Fp9Z&p2_=gK7hX\$A&:R+C(?0[5<hHj3a%DEHoWoiLeIrk@Y:8#AN06_`eCgOFu2C_3iS'&T:TO'rW[U5KWIU[$qUE9,sF(*a>GOg!(%$"ch;)o+j'9uD<Zs,BVq79n%F\XrF*r#L]%Mk&)_JAP:9eb-oF]iqK\$5%*ONk\h?eit+NrI@S$i'$Wg6=oRD$+4g:)EjW697/o-[b$)gsMUo])"HIRGVBloT3:)V*7\0,e;?<P<@(6oM75]'^@TT7jI/9)A,>FU1C0[m89`BZ<%MfAp4rVGa'4h)c<l;;pgPIfq3*9"3%'Hbfj>O#8HQk9J;R';q4lp$c2eQZN*dkJB8Xgc$7Rf;pKM!<UX9M0\5`Y8qPI>(;dHQjr^n;2d+cc/ib[`]E"q(t88"BZs@Usa^Jm/phcrjiI'MFf42[qE;fs+f^G+eA.bL1(3#4iC0gD($^0\S@dY?'F^._>c=E&l!$[o7AQ.gY>BkRq4UIcKP)D`b@2>ikifZ!`@e]n1qcoRSRRf(I[WqED6Y&+jWPgome=#=J%N>d)7(!/DOGa\kOkP8/G$N/aNSX:d3rGA8(7ouc\m)m9egRS(59?[mNW?!:onZCs@c5BI5SITP)n`-6ocWtP-"a3T.XuOE@0:VB_nD;$Ie/D%d@4Bs/jCjM'XEfm/ol&>*!b6!N-em&]49?j/7?p!01@mG4Ons3tO6J`G*d9W284YliEjXVTgXp%GGcLtg:Y^Gg(lY.q"79=oDLI]-8JtUUf$B#\"IP_mKiHC85F`iIJXMB0?.4@WdJ+s5V`.Z_6IJ51N*Ok]b'RqZ]A46l%G!i>V1aBm%9,.=uWPJGDZc<%X`Gc8U/#Z0W;]NM2'>r(jH]R>jfEhC0!dVAFkN+!"#Go<%.L0YULOAo4nSZ=8BUlhL.P`b)(+14tZNYTe.OR<Bqog#J.A30T8N3.UChE3n[%gqq<`]9r6+ZGs15P+(cEoP(QB%RG/BY!uSg[qS-jG&B2uW<!f@oL0As<9e&[S7L8Zg\@-,=6aGljfr$R5HHbuejYp)mc)?l6:KFm,]P+<RV&606?l$q5\JPi]glOMsF><km'>m-5.p$jbiQF<W`U8;G+mVT-I-f/(mY/ttoW(>'Y$X<fm:S>$^&>5TBN]JT$dN!^mr4upo&uo2EQ.1cri)^O,ahR3cbTAf0LFj%E'P$6'&3pXUaZ4Kp*E1JP8r6CF5+]U-PW*?V`q<@]7bZIrI_$#eDg(5.P/O:F/+t$&Nu$i]-e9"SauWGf,AkbkdNdESJpc?kf/XFEg-psI8i4EuD2cLfgKS@Y1oJhO8#?(Z:OMi3h/t6N`c+bW9E^uODoC/Jeh]"NkjQ6hgXn>s\1@?d:0s_@'R,J6RYZl_D_oo:sElfQ7f7tPQ:Q\TaP%itX]spA6%OD:bEB7DGM96HI^M+j3uY$>+GZ`fLDR[RnN^*RR3".ckdHqi[PtK(&WU8QJD!#2H<pT*!8]W#AD$c.KT4G)]'J![,Wm[ebe0EN]`*@,bQQafQD;a;C5.`-3#M==#D2(`E8kpbuuGK&8"MTXpXBc(-gI&rNjSFP7D#DJ%Y==T'uOJpM'HMc`2bGWhb(*<XY^L4=`/D;(OZXK$a/H&]jP2n#uI,#I9t8csgn6VD`-\U<?.bCd*Y[fE,a&3%T$uQ3LlFO]WI(ad`M>gQ^C4&)c4Ih>o>/J9'P9YL)SK^^rV+sp>.=Hj2jnh_'3!U2Q?*NM114Q%O(2M,Ecs;]V4"R8]uu-p4Mh_G#-FHK<GT/]/r&f=&k>Lf*rs8RA=KZpfGH;h\!`=*Ch[kd0B[+Qk#4ZU#Wf]u41P'Nm-rjKg%C&RBQL>Ju(-r:(l98@<lj+Mj(#a@XP82H>:fc,pd6ln^;=?07-IJ=H_nKSnK$0.F/e%YIkPAT#*j,D8VsY*e[t;B+]o0Y[^gt#H:_S9GR]Z0r(ij.WQW0(i.3E0uJ30liY,R>T$%b.]Jhi)Bf=l^uK3^l<MgAlP]g1eYo0s@s=uaN]\&(-(+Y2&2O\.VccA>FdS=BW2MMC__&H)<ec5VrXM0/.Fqt:[#).:0cTuqH^&@>":;[\i(%4m,o2iY>XsF9RdPA`_S;*8Fp$%g$?VM*1S(%6e/OXD=r45Js]#S5MR=AdJ>30pM0uBn+;]fZa`68&5(Nkjd.ut4Y7KJ2J**3/i$mD,j\WncdBsUESH3NJF$e:,7f*kU4!b"fpND;h[Y:$D2O5X)7>GQ*bm%4?_WT@IC)=Z+%-(f9/WU9p;,6W.a1BV9:m6gftmc^I5G8>B\p9t*5qB*+k3IpV`lb>XO9@'fHG]Y?Tu"3@XuDY.L*/e0#4`G2Z*a"0t,sN@VcpT>Yo7\1OeX0`YPKKuET5g*"FLZX'D!;Huq@/"`)V=f-A$B@F(+W=SNt2uL65]^D8l\89j8,a]`fH.3\-8<I/bD<CIagfTN]@3Z>K*pSKWCPe]/pC:B->@@^D>KkkG5FEE/<9\cS\3-mF%0qKHu)Y'`NZT7\5R!-]bjj!W)H1GO5:CG^.2'VqC!F@I7Sag<#c3,**8%cfbMh5):;XsOi(j0^!55jJ!Ys3idP\*g'-pRi?S#1iGN$(nTF1/$QtWR5L-Gk*2QX.^U""Ir1o.iTi:424pj%e2Ot5I5m)'^;"jshia>^8QN!KuC?@2&!i5\30@Et!M6$]J"A-S`a"BA3BOPfO19!2'n9_)1(0i2kf,<(L_ERhL*fT]LJ]oEO/#C4%4Qs=b+P^Z[)O(\';sB?qtX$[ucaL5Y;`,0Xsuh4l+Wq=jp)DS(>u$DJD.Ni)/-&'V53c(/n*]@Zl#_)11)E^?R@M2Z*?Eh$m#(q,r^M(m&Cpoqp81;Vr\GaG!gUn9#>!Loq,!"VF_o6c"4Puq(FN6I=RF<*-'!1sqjrPd.QRe0dnUCEgQPC`1uT#gf:4YN.?FMd#7PgsYXcObJHmEiXUNk-*&4Ok"T].u_8sGo^CeIq#:$bG%DNX`6C_V@@*CLe%:,[Gd-;"gf/&d$(E^bD-SK"`SJK*S^F*`9dIVQ\0(bY,fjVoEt7WYfN*VOn!;fS:b"2fn4`IWBnoA]m5huVN&Jp)HjF'5\mkQ'Fo-d?rd]!TA3pMP$*9Ec[WsaPiM@>]O[1AK<a=pQKle1uIVt\'b?"M>&@N2KeGD,fJ#=huK%e,R1r,b!$10Le'--.T&B]!pungsm$$%cA[qF"\$oV^&Yl$X]NNRetd2'>Ko5%9)jHVut^-u7KO^9b,J6J^uTY2oF1k,Q?Id\<668Q]WMOAX`Yp[AANA+D&JGX0!+5:ED%1T*=5WD#NSjIbeM^l5+kr).jDN#&?FLP=SHM:@4:u1ede<E^*EjGF:l)eC3C^P5@/PPuO:g\A7XV[RSgk+4i&f0bQTYjh]ItehP@Y]7fYhE`.nNG?8mR4&7n*gZ^iqdeI.ZpC?,"Y@Q\6?059"`)uV-iGe64KfSNJ"Z:(?XMZs70?`+^[#E1Q7Rh',SN6$.4g>P=;10[F\$t;eVT/J'`UL9q@T$DYeLfu(*rH<?biUO2%I^2CKfUk@c''8d3qrHl)(5^N!CR70]#H9I,]"#<)ka`*oQEZ7[OrdXCC]^K;\rbLoD"m&#9Ql9%?k[).t^/lP$O=ukY2IJ&'B`j<E:m\m9pmko%<&Pu^)h\Wkr%$7Riuko)Ee,TWMjC1`J#h]J92n5c21lsGau,\I#KJTm;IRF$8;.SsK+Kr4QoBUEg"fS(bunf$RjE50r7fk(+WNiSZ:S2]dG6SY4"[%lESrk"]J1=72M48G(]s6Cr%,QLGTgV^trBL-[--8JU"(Gt=IO`ks"gGm5X\o+]`:YuhY57$(FRNm/2*+/`[C8c4&H]U4DC\)@9LJ7?ZQlGF71r5CFXRESo]n1?Z*2QnTuaob!=9I>I5"rfM)ljM)4XV^?hB4(NZD7sNl4;O)bO/!7;eBWBigp8&)=+$h3@q.[3(@kqFRd40t+K_CV3k;;+=f`lE28geRa`ls2PdqIVXYG#7p=Ie10js9M)>k%_$(9cAN#TAoGMAG=B&(ZP+K6TQWKAn5t^dTX('.K7q-3V\Q+@[T@NDi*iP:C)"'P\?Tj#Hb1QpHml5N8j;':fX,34<+n:sJ"jIPhnNc3E?!E]=n<?Wdk:[C%&05SEINjk<d'J=DY*l2cJ>O1/5.BgE?6fjD3T;*C2(obk>q4:?V1d9,'](Ppl.sc*V=e*`+\k](P6O4^24I^A%Nn$dE2!`9htk`>[uJE,63.!E3nt0Qs9#mnlscBLL-,%3nYaWN.[NJ3(/Wfjb<kOa"%"PjSbN@>J!@OoWsGHZ?QVA\1-k5<!jd0/dHW\&k<!HB6Y]T?_a;ea8S+Mae9lgiq_[Ua:k\#bbTFJHlNHGj8b1m#"Kij'kB1i")F^moAgeL;,B^fq1ia,\g*B;]Kr($edqZU=ZI1kjS6!r8n>uQ[)gip/"nhkC#Z<do%pR[k&t;a+;nUD#]f;qdLGS:-*$gY+qps:5)!+)k/?-oWR2mGk6B=[O&O#D._hT@)Pu5;4;."%4(D/p$\,ZGp$o@r4gV;$77S#*G\gYfgn%a)rJ-]D942QL0ar"O"L?jL,,#a;omT4aJ8MMnM>6c_,8:0(A#Fh9TgV=Ho=>,J0H=[XRXbsn1-ZX;HQ7sT-+-]Dm5/4+4jPoZ.L*"ejC^)g_aEi*"1'Roh^)>'K%dIX^,38mno3HseIn$,DZ=>cPsR,uPM4Wjrf=maCdUB@+RD+e1d8q8m,.0<k#;97^dm=8hpC;FA#0Y:\SdV\Yn4Lf2k@A?(W>YoL\sbAM3/F<V0t^T"G^S#e_*[]hcWFKO[\,&`VBamGXeJMqcLkGYcCqied+[`I_`Wq6Na!"/2/PqZWaH4&=Ucqa*gq@=g/'O_YA2+I(JdIcIme+-?54=E/nmF)T2F-jn)7!MMH[CqF#:%,lQQ2Qq'=ZBT(3G('1\jcFu0L@,>$f%M]]#9Y:@e*sku`s%D^)F$V#u\k'&%][\A'KQt%5mT85E0p_e*/J>;glT`Tfp$<Wh5]A<#\MQ!$0Y=hfqm(^c%u[)!.5,7)oOTm)ZYoN\(c2BmOaoU$l-DSmE&77H&4X?L,p9LJ^)9^R&(%&>n%#DLhi)+*5uQQZrc9]MgX=\j'(Z@!O]Q:dhU3(IpS>>"1'[bL&h\OmM*UYUX83\)ja]&05p$^tQ3^jpM;nqT70RWDTan;fdrIK?^".W-:Tq1Q.J*si)^TII1AWKc:CuM?urK0hu(&$1-EC!f'<]arOVX7*cW1"<A=^F?RM:"Z@pE1leW!>E9bZH%O"bqK:ne([@dXk84U(>'V<:&Y"hS0LmYuI=i9N"g^!U.%:PE<tR!#hE_QJh;VBE^@]B2!b<aVfb&_&FoiVIr"a/cp!NJ[1Y8"r(Lc3Uc1<<<q0\q<kbfs\uM9Y4$n=I&1Ece3'HN%=f&akj&i^M\9"Cgl5FKNWMJ9'7a:?BKS-k;jt[:WfWKGR)KsG*@sjS[L']PK+XZ's8JGWa4s7H.Rg8$M3kI;HGm0V2M=Kb?%chZY<]LaX7nF2qR1s.nm:?uJoe#8$>-/LPKMG#B>^$qB0I&rlj![%tJ@FW%?_V@<(bu3!s/(00buS452N6]nV'2K.al=\_oLHE&%9R5@]*b(1@f%LQ]0YFpbO!!"uE#VgC7*6j/'#g9lD+i[i;1bQT6mA%A!R=YOs>.d%+ijPlm(L_ijG`O_Sl]%@KmAe7DrD]'*Ag18p=)fKQ0TqGr6mLF=icF1,7dVlp,%b.6tBJoU>Q^_l-]X$/lA_<>jqLZULTH.'5DkV+ZOCY@_Xc6dNK84rb'-o`:He+oS%)WE''%i<m3sc^6'ld!PYiS)Mj]!g.\U70DTBn^b]n$$Bg_^)02X]_tp6g"Z($>#P-@DE3*[3-N7LE"'$L3p^ZSfNh5]$+PCaN@B<pcMP.3De5caD<,am9WI'0b2@n&UXm/>dfd7C@'duj>s6PjXji?r&aQTNs(!c';*@klXrBa'Kt?n!h.R(UWWhLo>Y6MdN^E5.]n]'0r$FZ(*KQc/VA7$D6F(O!VVcieXH*D=p_(%]pj9@B=)cmkr5phk_a?YIIgOnZ%j(.[cf<C^!m4kgd425GD',`#q9j93?&,(#8%:R?1:X>55UZ3RKF,W")s_kR7dPp5o"Z\:Ufn.Fa1+^V\a1*Ar#p<!n-\*T]Wn?ceA/*SRMe3*L1HZB7h(p4cckXA9G+SIg9TI7_<FD(.<Sh2/:60?SYbK<`uBq?c0U",T[QE23T>R3Xn@g5NLDC5l1*V'i%*@*Zf3#'p,ts*D+GF7nu[\&#-hh(7jC`N='-JEl@02ViF'W'eGt',uesqH;:4BKLIa%\bR$"Jfaun*O^1Js,&]Ks]&+^M5m,r%@7`$s&<=/*&p?j-Y]KMqPX;5gn2mL8^mf_0N7PS'4/fT@X(q!ql%\N<(%GC1j/tmEGNCILF6MKlaCj#N[j1u"@0ta-l0!5rN-D9.Lu;m>iq;>O2!?o5?CEWM)hYKqW+LW`u!0/qb8.E5i][7n>=*S$'"b(68:!s?)D)O^097.#m.DGs[h"a/W)+;*a(kN/g_\<"-:X+ioo[Oj$7/Rd5Z7(i*KNl(8<pfXon/hdcV!Sco+RuVj"sfpP!a;9lZrQ*Gu9Tsbq!aZfmFMEN"Cpp!`+HC:Y-_$4!1:[!W4L3Q^^oe.&+3_I+@:;2&0"JU_V2T[_#\I\+:g$(GPJf1:3hHm=MagVog8p!@,3:fVR7V?Q$lRmr+^F`A:q0\8.3Hdm:nE9_'I%D-mlk`"bV_bBe.G)!NhAH%]OAE6nMr)I[=(S%VH+1+ZrNJXd:nAajdX%;"+NQJ=ldc4>lVg[6SOBcgM>BR(#!6aHnqc(d+3tj2K8,%Tg=.7m9^HKNpe!niN^tfT3?96+H-dP<]((l;=dt++K;BYs&@h-M\Qjmd:T76b[Y;g!W<E&fiS]L#/3B["%Qc/j,YEu"HJO3A;Oi/lJ[j[l4Z@oDILG7Y,=eZ8@hKp%^bfDO[BF1e2(5CQscal%!o@eP#f%qsaD9C_]Q=^.a4nGKF6A;B<1O!p"fVI&=dG%Z-3lOcrhpaL!nW,DD->Z5lC?"qGi[NimO=c2gK`2aQfpT:Ji;N*l:j_ETDe"Tlg=t\Ej^a)(p.P-GsHp3s5gig;`.KO*"T1XNd0uT.:f6ZNik5/[>RCOVL`-D(*`])Nlg1?)9;>2B;NP&[*'KD,[2SfJL:jU*_<Ynn3jP^8ct1.iK&@)Fm3Kf5Up0%:gPD?[!646n7V(c,BC`pq'R&"QaZB(94R3Mh,i2-Wa!Ro]5RXbOP^S0W)`*Q,.\EF;+0.u-9L3%JFQg;>+3t=>i"@ao/PBJK(;J,+;1*;2Ta\L;Nqg3PM'/fJ:o2Ab6\[iOuZi8LF(@R,$.B(=pg37"SVEhDkWdDgW*nP@/#B<EXOl)%mR^?'^Zh"5/Bug#GUc"3ML[C<?sg((mMPG;?LS`bruBHq%"uI>`k?k3>SlIcI(/2*_X2C`:r4,m7:+MLnoh=;:gE))F$^Up0j6IZYC07YfQ<66).@sdf&:0-r&tc4&SW]*oXO1HA;(D#!B@!K7B*]n5t9ul)+J&Wf59fZ#7!Leo)#omA?@"Gb/t%2!BQMqP#T];AbDL7dKiimbh799aMlR*,uQs!HpE'p0<C9]d[Tem=nU-iT#XfG=<6lrcmC;8;^o<=74Mp5nPE.c&ZQu@-X/n]Y$Jiuq_GZ3ZNtE(\HN08uPKS>>E+sfIL"%cWa:=#SdVi;4K0LMVj'k?/?@S)Q+gq>>>>[:\/FMsROnWi91(GZdE_Wdg"M6/UqJjaFqP8-kFsmaahnYb.QnENsGQ=XA=:d4.gn*TH*o[M4I`(bU\j'PiY9UpJZR<8uj.0g=[H!nB/t*i@GN*R#iE[=2@j&9dO=:HKN=2["*=)3K=#S2-:>.M]97Y<(?'EX5VOee2Ke/^+]Tji\b[`gu3lEPc,`54N5N9W!AF8<;a90I<VoZ,4No8aI#mb<L&lA_QRFH_j8mLCK<Ysut>FR$f2,Xh1(MUK%IlKVkfGt_X@]:.Zui![L1C:n/e([o-cQ+&f!>#L#dD<dq,L0fJ;SQnFhQM7f]fg,kfS+cZJKo8uN"]83a.g29N^8AaF]c*_R+'*<<fS1t+Q4-9^@Y:B,"JgT6WSG>TF'oor\nhddG$0jA[u(ZO\O4@C-nScL]%nqB2Oib5WIW'(R@9NfX4lIWpQp=0^UmH/jd`;7B&RI%$(W)[C,+7Zl2Ki$+2;%9g?oXe$(3[nJ-@OTA:?ij3jJ()b&T?R[,9I69h$Cgq6,hD90TY77coaB48ImJ-tR/?*W5%HFIkAh]B.!e&t/,^'G<3k.';\Dp(m@F6!d16;"<#5LAM(mKK=Ic-;:b\TI%>uU_B./p\9s$r*JXl*&%lL48u8j7(KJrU!?']n%WCfFc@;`T?g^AlaEM.`3m6Ck!.Le^';t>nR4*1Iu@)@L@YSr\q*k?U"j@jkrP2\0_09H)]<J\KCprtF!rqsU&j^!QF_`a#U`etHfb>5sXqu-\5k(a\t/o0s>Xlekc4Qar75fo%$W:.0M$]n]'9foM_A"iDgJ)S#D3"l'^Q$I.bm-2TVH.tl6)TE)OkS-i@Lt=*GZs3I"229VM(>F+<Vj/+YI?%_pAXXl]c\)fW&?7_`%)bP*$D+Gkn_\?,"Zn1fsW-/5mWD1+%aK3R)/U!LO.fIM]QVA,qBmV6s=jMoL>oIC@t:jangmmLJuS)hqBqRT:fm>[8p[:)5Q63?7OC]`c1%HmE:GRRT:b1?M^.G(E_1p,Wiala">-]kT:;f8gDS6LeL!L/d':4S%@&_9Ya0K6+j=%d;I-k&%=p5V,]b`P*HoHu<3,Yr$;K1d;g',Aref[cR)>O6R=)n)$^m:e\_.-.Eq-4A8uLnX,4R-s),$M=&VEu$ik6kc,kCLs<DIn^/b1*j/j3hq:/Zt'7og]&S%;aE;)gicA8.ri:EaZ5O7L/(Ip%"R\`ffp]`S%uIgeRWu&!'Yu#(iPhG%GU`<cI`j:pA`p'Nt'#Br:BZrP+j4`=L<SMKq,D\a8j"nDP)TS+N(Cfd5:DfsYBKG2Mk=g+EsbQ[YFDF^&ROU*]=&$.+-FCA;N>)J$iIuu9)p:WDo9;R1$\JAYrA[FMBFPdMpM=+m?SV5<3fu`ue\Ti\mhiS[MZP0Wr^$l`[PO&-M!4iF""7-1@28/t<j_9pIr-aOErsd?Zpdf&Kl*M0mh7jH'3h.QXLQjAY9R3n<l!Bh('jMIldEnL8[^f)WcL([7,i0rGMgMo_Np],14K;C3&\r]A"d?T,s<-ch\[%4$f')k*Bm,"\(c!N%iU_&*1@Dhp-:YNj[BgcnP!F87+`$auG.Wc[]>;RFlD(k!Zu>8/VYsg2i#og`lkl6"LjTE<SloHb#QD@>ok.<XpqZ^_unui@4Na8b'3U3!d"rLIZh6o`J&SlSCBsK7/&>?Uc[^X@"_cmp/Y7Y3kH)p=Rr37pF0YJ2BH>bS!Ia-%8<W>+_3Iof$dD2im84u>!p9CX5E=]T9jL*qOr3X8\0l?G=D*f6PJgt:Ya@!eI$R:r92cD6?k/q9Y.W=Z"N21%m!A]pjDRs4]hI<6qQEaVp&)du(.-J^Y42[,.M$J(iN%/WDV+3kIoZWRG12"FB'-84O*kcV%+Fmjo']4OItRA'!'lu+L!][r=k8b.8bVE;QPLmr\g^3sLEIK[E0O+[1@mZeF0EN_e4#i3AFDB%)2\tB736@t[1EMOKadneK1oYs$J*]'KYflV*ir1dNKOoui#l(?7==3;J)R?!0:%@p(KFZl5g\tQ>4$g5NZPBOJV46Ca^&T8Fu8n5h?Yn9PLCNqu5t2:Mi!>@"9Vlq-2K+_*7H#5h&Idp],@3E]oSnPEj?-(n@836&-YmKR7sSp0k1tRF^aBC3BC`'m\YpXIA3*Qj5W\*P>Ri/+m20k<BXIUg'0n1$b)tZ$Q%C1%G-OR9XJb*c&T"R-5iB%Ooj8:2a`<C%C=21rQ_4D?eW4DKK_bF<nUDn@c&/_sO_MD:1'WTA9KUtP3r2H`(%NU+0-8HkE#X/`"#YM,2p6,H+)Ck`lO/d]W%h9=63T4:sX&Z^8?gLn#c7C@NP`JJ!Z$&+l8oTE9Dg1PLjRpJ+T4O,ou?Y]lW":[;PSVEDQ3-?E$B(9G$[depZY="1f,<u#`_:&0Su]M&p=eOf>[Y"#$.Ru+pcs+Ku]TNkomM->rYt+Q8_JPe#n/LrQV+oi:3uA&L;F`4BUC[NcbGln%Lm0@1QfGfRiMT7O'7ffWsSJjaeS+F'*kRV4FWH2DnLM!8r/dmrW11ep%g4K7<.23T,`Ne.cU&iBs>>miYWCUBKkA=%/[bl!R5\oe/oT#<6Kq3HnR?;k?(jkkRSID"$.E(_"$MElo*M!_,=Gs,jmGE>H]N43@42V7RP#HcN.7NVJ'.>[\7d'Jkalc2r20r7,-nDlQu;*BVs3,Q]>nA:]c/dSM4#HHM`K7e2^Bk9=g>GT-uI+'HOp=)L,u$B[d#rW*ZGm2Z!;boJT.-n_h,A_:`L'fj/,OdqU`X$ZY]<K-h\$h!L9(:2+c-MQXT<TH=p2'a]JA4BVo;Jd$8-[[^q%k5N=O43]"lKl%_M>=c;,S(&iUo'Q8\/$97kN@'QV-*g%pQE\%isUXZd>.M<PKjX5O0'b(dQOuN0R')[&'L,Jl_,K-.<+)W3<L4;-L:J`@RB*`TaY_]N(6a*s-XeGd6Xi4^!hPEPO`\%Nsg<m!Sf1)F%^BCT+)M&!`(ISQn2N1_H'oL`LbMOnU'3,k/UZISWG+@[StFRKDWdXaaYm,sm5*Do.^p$26HsFh[EkKCZsY+?a'm0EL)fGX5Oi#%1tq%$7hfBA1??^(q_?JFMauSH'e2Dg,g1LXo!dD)tQilp=8X441&^H4,G9dMD&lb=&u87<)]PFa,iP^%ko39sNB@JE9lOnLXaV]4!JcYhX2NIrVjb,;-;?huLFa8H1g$4>D`3N^%Pb)_%S#pdb`(]0cQG5ccg9;3J73;,@.-><Z?`?W*<sH<[o6[I_F6:c[uS]ac/]8i]t2_lh_&;.?m"jXgIb5)','Y$-M'oI8cu'R][BV*aN7BbWU<J.BQAYJ<>'6DlNg(S2qg&&J1W?udLm!Ygb%^4\41=!@jkiI\@@2`/+Dcm@eNg@&fR@<$RaoE6!e1S+Md[S73,mo6%sW(/5SfjuOu9-JQ132!jE1^ickA`O8@I?H7$e1[Fl&;`:e8E[XZXqH/,`TFQ?E%g>8(3uG0^TD8rIEpEPMA?3^ApTc[PAX[mKU-+;;\Yj>sUm>+F?5Y?Ds.qeoAR%UgVuiG%I,E_4T'Dnd(A$MG7rMqLne[l+cj%K&Eg=5Xu>ps4Wj\HSC#--!8X"<n$cL\%`#SiY0kTZAr>VHE\%d(1$re6+:_kbkFt:Ch;cb8XV8,gY=(L,T]ro@cA"_oQc=riqq)P/+RYtnQ,R@Hb+##r-T\5HBl"#2,p@E/\U<o;0NhieO>"D/Q.X"psM_/a]92F.*OK?=_W>=6XNr6'd-'1G^bboXX77e4kI0rLd%ZBc?pS`\Kp\0hc%Y#e"[MgXs6^`>YYo[;$7"Ab$K<$^a-7Jnrb^?iC[-lMf(c0>0QKCH9FKLh2AVP@HG-C?OZ"Dd[*Ho1fO`UWpGgZ;<$!"*%ZO+SbM"e?k`!;goW@W4/nAK/("!46='-nGq,jFq!SFVAi>!l!sC%8N)nW9m@KACJk@@\'-H[G4_\mhn?]GoOJ>+jt:ugpCmIklHINlg>YSZb1#S/*o@kuu^M+#Ms+MI0^^5K[6H0dX.u>@DhneP<*lIKqJNY.SYSJ.[[1h$JR/R5MNal/u$pDPQ\@8&!*?5W8dC67os)bB7na[o&3>#8Pu\K.42;WVL#,4E#7Pf9E$CM1i4*&lYMM'K<nV8fbQ^C=lQBnU+?GbUeKe<h]X"M-jU[HUt"R.?g]J?g\1X!$UN^jB=CMGZWUQ'pZ7H@ejp29bLSR9MINM@/i"5-HPHrK[ogaM("L#D%V0(I$fg9til(n4<%eZ0Xi&e_=trJdc61MeME6C.hWRXaN6P"]d.X*90[5E5"I*;RYh(u.]T0V?DjG/Q<)k?`tK#%#8Yce"sfo_p\\s%u6]9itFFAcJ>0t.GMDLB.<NK.b6sH`q*1<Es(T&k$u@6"OWa3f?aKUsM3%$PK`J8<8U7GZ'E%fn1la"@+YbSC9`Z9KO#1HPWc.\2:Z_kSe2#YW3AA"fA6"9N@p#pMpVI%<M[*=rS*;r2Nc^Mn!^>$D8^%=E&t?\SHn1E%MH&gi)T9m1/E38uAUnAfdR^_cNGr/H3DdEOH>(1=2FEHTZ--Vpj$)p16o%r/G)3C!EJtH-TPjhFi4=!Bi1MhJhC5AAomqPgnN2Lj4d^D/,[bD6g!fTX?gOl4A5@h)rD((rp9qJ)@'N^Y%'+?>R&:6C3=9=(tZ*rK2=4rWE-VA54:0EVfeHePM[&n!cZK=N<^YVE\CSI1F`Ps*MsF_Ttn)sWfhe4]kn4!5Ho<P&e`LP-M9dKu&2r_`TBROk4:@H?I4"0c4+Kko3eR52]t\+4=FB]4^8c&&2Fk2MP5P@4Tg^5J\Oj0fR@o8f'XE,:[d1EZQa"A2LYZ-))u@g!9md*99A-:gu(;W@5#(KPg]aa=o3;OJO:2OmbV4O9pHNIpRh?NFiDmf$Lrm4O<QfBJdt\n7b7SKJfO.(+mepf1]81^2,Eg@qD`)[HtChnWd2oQ0@2\Sj4B/aAU==`[%n.OL]\U!IeT!8R;3k`D#1VKla7.!Vi%-CV^\CgOqgO#(o:shi'MSnQ0P>#/Lq_ugN_08SPs1%&82K`7@0--d!ZKeaNI>TV]=8-#ZN'ib07rk8UfIJ]?`nBgD#Men295JhJs6??;m`Vg%8rFe6Vi:f2%'V%WIprF;VS):o"(ojIT!$Vu/h9WjSeIL#"Id_O>ujo(-;gMnMH4g1u>lBuBFEoj@mdId_VLBAI_%Z=njSqXc/?919f:a;!dQ[["W:c/k#&9$=5QOnVU^Qu;8Ac'9fqmX(Gu'U)VIEq6le_>L\d.1@^9?.&Bfc\bU!>nZfK%7F8iTp8gr_XZ#3!Ti@uBCfs(T\QFM"V\?,EOT6Ou<(;4ZOgd8N-@B;&Rj/O2V5l2*OoCG"r3i0=(i+;Oq'C8*?U+Z[PMlEm)D1odB-%Q*ZSlL7/5Bl%56YXC)ZsKTk&?#"l/f/M6)6VXC"`WV>\YjWI(c0*%K::4VHfl8R!uN2(bK([8f0-L^W6'bJD:XI1ZU.P@q+*E3AiecL)J"H[Kf\$WV,+-n/d/g3_#7d?.G5XHtI&"E*jjq]=mm;Z$[-RO6*K30RKaWaap5kNfHXk,1Z.!6#X"sQ<oYr&<3$X1Oq%0(2S'Y9*"ckj/cj-Brhbfgn88\[=N'e%g")=`^pS2_:^GQ$fRK:ufohh-j,/dD'Z/^.lGfaoQ$@m)g.HIX6Ta<O;Z6'&bjfMI!C7-XbUG?/]A=!]2Lp10MLlDlJ.MDuZj10O#[]kf))h.+aiTRq<]ZMIq/UW="*_K"UlY^\qOkRfKV7G-2bK_+'McG*+&7/LoS9B"ea[1\UhXseaOZp>XHZ0;0X)FR"m;OqA'kat"+'VB]K?nNMU/\Qb5")#2mrMKD0PfJhuB^s3fegR0Cro_]<Z>kT"HP<JM7L;aDah?j%%=Gp2I^a,P3,(E)Q^gphFA%3uD)PYCGMns1jC!bFud1&D,52TjP%Bgh:V9fNr<3'S$FirX(nBtReiF2d*pN#_Q]m#Zt3,H5+Zt%%aqpPhWGIe:U^]\#39Fk!9V?O)F?r[]`^WL%?[^DVG]iq_#(@El[K'n5Z<05mC]q-33*ME;fq:lDPaAII-%^YCF_t"Si<<)HOmrpmN0K`/^"WBS"0E]tZJ$_s'`2`6QFU_tXV,)m7G-!A*T.Lbh4$lm>3._5ZA$Ykc@W0]rY44XT,t%cWr(74)qMC0)GTsgfo!.tBKoYpF<o<$uobKKdsk0%YjW!37\r5;@&i[^XK.@rPs,JN3@Z(YInCkLk=\=58'QcDkj[)c9;.,dD*!p6X#C?U%#5H2DTDpS8a2F`c>R?=/]/NLZ45FLLJ7;Ct;C$PL9ssTMPrNna1u\liQ%b00(YlX\2opr\FKRanHPq;k1c'M.c&tpEWfl72p^EQ9'WgdO%(T8LBH-oG$F=JeC2(fkQt14gsdC3)oB>_O&*cNS8gY.<:<=^@$U\EPp^>%]8^-t\fJphD/N-)ql&&puV/lN^j/))/Xs_C]M6*1VX`5i+97kbreLs1=XfFcl73Ko.XB?ES@\Mtl(Dg\)5\Ng[HroU*LF'NY3Ve>b`Hp2I#?Xb>',B1V1hkPJkdd6ibk$9k)]n[Sbp_b&PH%U`Vggmr.'9TVo(;.t0@Ld`FGT#.jq6PEZ'g"HZ>Qah)+$-fe&F9Nn^?K+P@\U+V?)$u;=E[8Xq]q>gQBiC%C)GXusOVs43N]^2)2-pSV",c)>>_G^qtk2,tt5^Vc!/S"r4!LlM_scDr)cep#EaiIQB/O27p<DNDg>YV!,6.g%`p#<SP5`:I=^DQVXai^MZeo]>m!i!.XBS+5G2:bOBFNDGu4+X_g.2&+R0,d*[.lJoLmj2U>02gW)LYqq&9c)c_7._1/F2nPcH=iJ`<^(`s1@56'sg^agZ/uoPF-?JBb'-Qd%t,;oC0I@QQDs2JP&2+5(U3.q'H*3@b'.PJ\Lb62r*Is8A08\3?Eq;D9YHT2UO+$EuDaiBG'NLTd;hkSKKK=?4>kh*Y#Bobdj$s?hF8a`q*jY!$lj3?i&\/0TrmIO8niL5]J\(L-rZ1dO0f=_=d#B/CMQU\kS0IrDEs7+7[B'PH)nE7l0@'Nd-alJVFu*)?8&b[_MpG`ZNLpA'$<2)DXF4AXO9.IZ3Xebm(,IDV:3s/F^ifbpuL=Qc19"cp[m:YK<ItP5\Q=BhURYMq\PJ[%HIB,fga;0^;j;9bF$)aNFLOmt4GI=H4DA\KgPYcs1WEf+W*:BS#:b)l+R5_j8,f;/Zd]$N3lF1iRq!g)h&e3>QD!DUV#]2GK!me:!FVQbN%CG!LKFk$9%;J`1_bGk9eR8IYkJZ2(W$$)r2@*-2(%s57f)i^7eFp0_on(=&Y3abW/0Qb.P%T-sZZ<YNI')N5*b\fY<`ZR&.8KqSF[[L0=c6s>-K(qXV>eto5:_kUd`h[fhY_g;uK'9,rF%[>&iCW(PRXXrk]RiUmJ&fUdVsb.ZKnkC8ADqA$VLPs\;F3e%NWn=fpCP.CJ3Z1F-Emi>@;4n\[TTc/TuEg@F@_G<qQCL#I3^`bL4:<lrANV148>HpRd]n7-8pFNpi)ZjY%(2Vs_p$p^GI/l#`!ppf>Xj-(%8r"eCj;1".?,:\n[:=XO=L;LhlfGDEV<\29QIlR:?kYJF'5\nG'BX^=rcnF5tBPCB@(]aEog56ICg7iN!hC6<o-<.3WlhcSKs*V9AAD$ZtguZ?E:X8\tm+p`Dg%)X$',;0"k1"F%-fhS>Y'JqIGFr?nSZ%n3fpZc)mJ?-AoIVAI6%D"8j#]iGg#XEVLSU<X^7f[k=@%@.1s9d*82[$K9!CXOS.?52PL24D^rHJ*;"cS&=7,F(&ERq22.,]7E^5Jr`uW"INo2h/pD$pL'@ib$K#mGjNS<*6i<lgdDSF%6tEr$"EmMeZYphj(V"/6WK^n`>cl.CUS1rLb-fusYGMCWfEJ&JiaK)I/ju(j11fHstI#%b(aXrA^r]0E59V_4:U<T7l]HrafNDs:BSd4<A9/`D7iO\ciFX72qC-7Ed<nF%>+eUFa:M]UH4>FM-1>\*94;?f^j_:935H0#)#BmrP(e-U(sPgSI]90O!4:hca#X\+>Kb8dhNq0Nqf5n_7W0MMB<+LTQVc"L9G(VZu\Gfu=-SO'u%!rEBG=Bg9?klpYQ6@O'"gUBA!%^+;aA#L7j/.35kNMkZDbHIkm8(jT21=3sGj;Xj-$JDF*^/;ipG0gST9Ed_O$G>gK9kcpmVkJ[uKCt5:0mMr;@:FBAp#+&iKB=_J&Aa2,Ec1^XLI'*8<3p$QMsTqcS=7[k)JSj-'J`^.;S6hg\sB^>n=p()bV)uuebgUY:fmWSnO"n#,UcOK4q(i4[W$b`S*'\Y7d.9=*.^\jd.Rc2pYY=g1DVV)DLnn+n?noW_7neUmocl8C&]^(;.+ScO+#h`m+`^gI1RZ8hMV>\iVHfM"R%X=F`t2nW_%^B#B5/!8:$en"H:(SORrPqmeKkr_qgun:G4,tRI""B-U9nQCm+j>9>6i$%0nTha/:Wng>pPX0JD0b#(tQu9!"PT69MG-p7ps4/bJ;&po](n)M!6HsMean3DJ+cCB2Y_VT\c/KZJhG&,^9'/3[!i;uG-AAC5+]OLOAbVHdF#8,:kTPGVb0C,).WJdR)P^.,X,Mj7B"no1T<[^ES$RF.2J8]rTsKLR7<[RRrV\4$#X#Er/6)d9OC?\`6!F\-)ejqRN*knAXGf@8?qA9lSKG61LSTAW)-&fP$psW]3t$o>C<An'i?!h&i`9l]Cr>#h)!E4):fL8%/j@MgB_+msQM!TJfI/f[-R.gP[h7+pPDFdC*o1'f`/,U)K9-5F<j`1D>.-4E=)'$DoJ?THl7PF6l;mOuQTu:l26Mh><9hYSLu&Q:q[*8o;3;/$.Q>CXI,]aSdWX&?n(hF50DVErY$K8>1tNPR)BdFJZB(&3uS^"IA1V#_f>2ZHtN\Q4QQ#*sCH$irp>;NbceO;qtq3U=A2N<C(1n&8(KG(TA9%^XVVu\rX#5AS2NH3)@/\q]SeLT@bTPRmp#NJjY%bSj%]sAW[g%N.BD@-T7kr;WLF[/22TIdhIfonqd&f[YCr:H+I$P]njq?OW)pZW0KV@>C>0bfJTJpTHT[jNL]N[J(tnk8'L,'mG<UJ8*?cf;Y2>f8Hd\s;R^EJ=Y[CN:j8'PXW+[/35:.&96[%pR>h]TgT7`Jq"MNR=-V@h)$dX-%Ai\5.ZD!njg^\esh_kJJ1qX(`kfO?+obD<ofNB/\DE)JQLF7/c#>'.4DIKDdKKd8H13qX>@3@h'0h$c.]0?hBco/sA#aWH/-4-GOAF_-ufd))YQc<X2E7rE<+I.O^7(]gSNo@,e`^7Es*0gDK&0I)a";q.#[O++.7HnD&e]:m1lO22gu:Alla^G@H>U.(6TUI[tCs$1'g@r7q(R\u#&5C\m3WUBe&r('+Yk(?GkYY<#fi>kW\+&pI?5Q/dn>URBOV=d/epg@Mo3PA_i*h.MZ/==$GU@3T%YUJK\juC)k27lZ2`m=pP+"F.FF2`6^;d]0Wm*<i2Nf'2n<AVVfmXeg@["Z2M%JVOL)Ku"7+gjSfXhonqR2QJG^+e2X;R@;hpMps,Aku3R6\:@^)\)u;A0ZaRrOL7h\T'QNK&:j0J>H7\G;nkg)=g`sf&Ao8#&Z?a"F"!.tG-Y'I>W$YAK(>a,k>o4*E<X]3B9OOf7%S3`BLh5%De-l31,=T?#e3`jXOk'3,Y.sT&Bke$"^$u#;[A1a@Fm>:G,u[Ah)K%0d7d%BlE\t6cA@*2kD&Sph=MnAr[+i'j[jEm0]nu4sQEu6G8LD!kdag.`0<:<%$iM.4R<3PEqGW[YEgH-=ZDG:m);9pn*;43r5(BKd0,3LYP_'0N;P<]@rT_fK@Od-F9?B6jc5G_$G5A5+iOb/$>6)eB.glgoM=J`latJ.S<?jMg2Bd3/k#)5NkY)]u"Kh^02)n.'IT$m0$=3%9pgCt/"EQp$7q*Yj\&<KomaQ#Zed\=SlAO=K;#*;1@/#m84s5eHg-DRV_SX<'`CejbF[CD][_X+M]%p\@++n5<Gq^>P%#Gq`md]hHbKo^tSs>>$_ma\3)(a6ZAk@80&tJ.@J8"EiN@*'9B]gFDo]%i/1OWbJ;''TBsjm8d/6&kQ5\;t7aA6A-h(Z(@;2rNBFmbX`L=j0/O'rZ0F(M.:7<oQaRFm-$`)*1rVML&R<P`3ps6]E#.k?@?g5jHBTT>am546jjLo_B2MkrQa1E6Uq`gTu]C[[`iS;pKBl:6K[u"WW\f%\+H'649;$AkTMm!SJpC)74?"q+iXqs6+'MF&Tg&:)Y-'q_>6<dfi?`9G[[TDT3[Z)HD#Xs_`$N(jn/D4^",?5MquX;o%;?]2^-F:aLa7f\*le(\3]B>IqN\[tHE3YhCh!>]BOW+-^P,AJF;BQ>e2MNI&cYB?SHWgusce!&l0N[KLAP!QdeXm8#tdB4-4[?`(2s4dH6j&ri_#\_B+-!2OlEh@:8a5Y_":F3S-<Z#n!/FkbM0Au%/9Le*f.Hb[]g!(Wt39%?GFEh.=L=7Ph"MT;[%^R!G&H8Kp^M:#n&,?kR3&eTN]M87_m"E:Xs1/[7DNEg]T+<Oq$2Ad:+m899MKn2($:90XPZEOrM-<E)Nt3I$Q@S+85A-qRYn8I/,%Wb4/cD8ts?g;)2`Gq?_I>Ob28bW?JN&N`K=`Q-@m9N?98k@KWfO`d\E=7L^B+ff4j_d[XN9@G$%jf?:fIV*mJ8*$V\?:So47dF[O:I^:b:n]T-`\BBL#&0PtJ:*oa%Zj@nNa=!#&S)C*BeO.ak('O;Po"b&B.f'd,P*:S)-^@":7+M#Ei11lME,LSoH&KJ'#A3N]%NdRj*[D890_;[_qY5V<c_Td^Dki&d,'L8goG7#D[^T:EXagZ+;uhHaPu4rp/aXWaYOaGV)bA4+`<p#4ARo+Aq,O.6L2dus/Qee)E^q.WPf,)l&A0F9-2KPQ&%p_2CHEO*+=Mjqj/^dPd1BbsLF)T35J`T3!2WYDbl&-7,#RB.kF*n+XiKb3_k2)Yr,(a`nPHW:g1,lo:[<jp<Q87VBf>Lmi\fB5.mH?>ibRTjkkR+II0k6f7AAJ03/EH*t*KG)%HBV^*a?fTk:k9(Z3RYMe'c),P5>LlJ?XS7;2]bjQL^k5D0^p$%Un=XL<OL7N`coA!u\'Y?c%P?ZpiF-O;1S_.Fo"`E0.$-2,#OpAT]+nO$W;u<,Z%@on@0^\$j9RKXL.*p.[f9/q^fZbX*tXC^('#f3J_fLJ-DU)0gB,X:K3Fs@$Ja8sG#^d<u#FRaL7Na>$Em$,_fe[U'$^&WsD91rg!DL9[/eRo$C6;/`"l"gQ>Z^?=%ca5"2ZI/ReS'pbJ0sU7m&,g[<ONSMr=gsj6*X&<J'kj<f:)B5F-S1X;oo%[*3?IGTJb<_#eBj'l_aA4A7_X,1j:rqg=&DO5,YHN=Y'Z.DXV`MWgbg1GE$>V@XL;g$S##*:V3N_=C[qn?9:h<FRmP$U9_JHQQ(UYtf!."e<\<5jc]WZk*?Ad+m]f_bbD!FQbutW'2*GAa_(@\.BJBIfoBbWGN+6a;)GK^=Au3mVpr4s0WXN7r*$9p2XgHp,*B;DR#Qk.BZf]Tt)g\NXXZ\YIJ-DS$Nkk^,0H@2_.f^c=u^AeT*,'A#10,3G\A`aI'DEe$R"hm\9;7Sm2WES;;^H0pe8@T=.(JRfGu1GdE6[?E:Z1ZU4a4R1I+5pU+osMqKeoPE*Bs<d0`=3H_]XLr.[eYO*HMJj-:9bCYoS#KRFY(7Cc%P./ER2AIQbu2Sc%_M?^IrZ"PM_h3irWXrkTnNX7NJf)[B1$@gC5Lp53;9gV5sTWLN_.@?DSFMD4'mVE_(^HS$,Zp*4R;M9aQEi5'G$\Y5^[`tEQCm;5A@*1W7m1X05cg_h[n,JU8a0<+"?mfR=rTs,b9+oL`B<WH(5[mIMi@H/Lb?MpS/pR@^X$':S[HPTm:akjJ":tGSI"Ln59,1Wj[!;+Fks[m`POV5:S=;qMZR"M4:>fqrfmC7dL:bcs(Cc@(NFpF??#ss0tKF"-H!E,mB/_p8uojGM[^Jo(nD\Z_AmD>':7p9r.ZkEe`4s6*9;baC'\td-L-I.^9_+P^cE6_7rC\tH.#cbjGc[:P,77d?02<TeU*h_9D[a`s\L:[Vs`n'jK-jUDWh>L)6h<6/+A%"l/rs];Kf9V8KS!9kESNEC2+Yhr80s1RpVMZP-$lkk/-218ur*0pn(iPQI;+Qb1/7dI*^4c4f`=Q8GicE[GD@9p"<jWhhSuq=@9YQgNB8Bcr&bHDmuD1_'UaD\'J_Qj\kIKXAL<KN?jSD3&NNKl%PrqbSO$Fjp[oBrft-.X*q^o8+:b<r&`g$("iI0,2K>QhRj_%dfUBCcE@.r^CRnsje(+nDZb!c5_Otb/&J7)sZb-UB$S)i;"cZur'IYOG<PVm]i//bKso01?@LSNbCjm:s&k:U[C8CP_+oG\-&t`(u*gg4IV+d6)?V+,RPGngFh($B9sgMi%*q:9`GrF\YSe+'-IU$7SYKpf`!`acJ(U@,C7bG2P/A[8X'^:t2dm7b;'fdkKW4Q4SigFPl$+dEiK@:4pqnbW"'#9;3'CoPD.n*lbg44e:rLBES'[m,C`^p/>#j0pWG/oY.O0-BYbC+YM=^fe#:@10Mt2NDk0m]OY=o/Q,);VjE]P]Wbg;4SZ\H"+r?!QMa$P,/nN%c*P"gssa8Ao<h)r^tp56GJkQ8sNk6V"B<B79cmMe[pkW;?OMPr9A#i2_-E;>m?<&Zn+-'F'NXb[\QWYN/j.ISD%SS/))i?n]6nU+3PF]!g_npB-^/QkL7<R4?:.J$6M`L<Gb(>N0Ek]KYp-dik$2Wu>rH4=89X9fmtNs4G1sW?8K!*>X]N?fS>8B(m@[n$M;I/cTh/@6XG91TE_%K]-foiVs1:T:poDW^O`"qt<@2f3ce?U8!E(l(uH9N)GeF&d+JWqdTFrIDlQI"e9YEm514WQ5&GJ((9%G7Wg0F@uO:$bZuH3)]c$E%8BE"f;q<V(6&'D]B!I]@b];pdl$:-%KE\&IjG:Ci<G9g!$L=&JH[+2SJF9i@c3</N0*DkUhuUFQFS8Q`#>o]FclN8L+,g@t#-7\ST$/s7-&M,]bauG:=3r!.PW^nl-VDKZ1?g$#gt0G/?6DW-poAuq"De=l`Mrs5tc68P2=NC+U"duT+)d20dkj!ZJQ=iF#'T-e4tjQ[S-3fc)>l&+"Q<[O.mRh[gb9m?#`p//\&8rA1hATr#kA3u5ZZpYgJQ9=LQZ+J<o>;ja7I!>8L!#F?N.C&o]JSo,Om009ZQdWfNi:,AC='fVdNp[/9f?uaS!n13&1('`\llm$SZgf;P@h]kY,=l,%MKC>$\264aHfJj$_\`c*%[rY`]ImU%q,4QkT4IONR[_%iaSPGV`/LX*-mf]q9=.!W9?rd\qGR&%X*C*Qu:J=!</sQuVi_24RSt0ig5dZs[\.ErfHH>2hrdkp<R,JjjW2imT*KSA'-^*A!I#2n/8!QJH*52tJ;T51uZHA[u.#$n,]#aY"+qikn=/H/A\C'X]X,i!8O&#PO'O/Gj1nX2/D[TJ23K*NioiZ9W=s:G!WkB0i25P9T((1p\o,($\]O^"(,>-(gnMUj$8KegE_rg[b7Emcq,.CAClf/Rt"$!$00@;5Ybef$HPF2]>Q%pjlAMFnZHg_>RdW+_@3JV$7g7T?2BYB-Ee1WsA%j+r#SCHDm=Ua#\lomshH6!FcE7:YoY[:FkkIVY/?#0HTur:Wq%(e<)dVj0Zpg6ijLK_pdZ,Du<l\n<M+,/fTY5`ba^IaDlHRLu^e$[WO-U\V5lFGP+>C91:=rdGTG(;Dmkr-^0#!\DV(2'b*jn`(,nFPl=*[nh[Hb6FS5`6?'Da!D2ib])Nl"(90qS8SJ.J%A2T6iY`(to8<("'heb7ARO]QV"'7:VQ6XmPlcI29el5h+9T$!JHJi/&7V/[-hhs?<W$RbrE7YCl,g[>6$FWt#41o#M@j?6Ctrp-$sE*9cAkR4g3`=KKYC+.Y!dOI;NM;<(4/jt$&M7PX#MH4lcIe0/s\pBTODlj/Wt(-'@8K?HeI8ee/ck`LpfgBek/\A*Uf_!u2dmVV.!-\,-;k\-j30S<1[g"Hm]*ZGNRg!X,h7=@^>QG@)k(3:aJ1n8\[luJ,PV[QHP.PYWc]4;qHnD_P4e,g"^_o2a,>#9#C9X)h0TPI3%nie,Yf]?J<Y>!6Bk`]A42gPtS"[92Bm\OE*W\<T/!/j\+,.X]J%?/D:8DaG,TVB@7up$qZOX33mX;mb+j5aRK:P/[P>7qdV7F/3CAQ+=:rOVnEK?\tOF?8$mkOXR9N:caSOaa`1+LJ1liW(WhC@GcO(A!OgO@CuY`cDG\04NDT8L<[o*M/CV:rMmCf._tG_!*bI1tGgg46Ds;Je$h*ERJO/d>+4?l<sfNsN2Oms(BIX.&T2*moRYuV<FU<C3#2$D6Ri3f>2<5oGTle*[IQapZ!(_'CV^ggLsY3p#mj#*/FJF5=UIATM(U"lLM%2W"pc"PsF$X^RaH4q5LhSoEaP/r9N.>qIc^sX/VdqEcp44:74>u\>hoi4<jlnn^(5D@,bK*]OYe]hIpW%W;kR=DbNE19R*cQVdq$W4?r,9H)uq8>R-hM&U"E01kHKFq_-?fCfCsY8qT:CpS-Qom'JRK%o^c6WK^:Had%QDa#d!kiO3<HXbEu&NZg(LWZejqj;Pl9Am8D=)[R^:f"0p[&#T^Xb02eIIue!ViX;0"dkT]]-r;B:k/2Zh!RKjnR]lJ%Apq%6R!2FeD;!9]s$5R(mDd7LS5N"&o1k'l/J8:mip\b%ZX@QC4r6BB1.)im?sl:FYM))r>i8:,GV*%m7/O/pl-g(9bYh%RZo/h1ceudj)*U204$0l_4Tu^PQtA^7r2t@aSu0]h=Z`,`+!mNH*j%k%,L#E&]sP,NT\7/>ML723:p$]ALkF=er]SDW<nKFZ=S"h&j`f3_-[B2ND16!oE=Ue#MAmM]\EZrU0MDI#JuOq@gsiCjZg."5d=/:_W2rMTkjflF@T)Q`R2i@XDm\'-RAN0)h>b=Do')un&UcbQ>EUljs&^SB%"dulNkDRq]320T"le6X0jh%WuF$@g'#L<l[V89Lm4$$+/'Mt#8?_#E`W:<![[kD^D'TY@p-"+pEJBJkKr`2f7Z^?Jg!j?I=r]3LM%D[5^U>!dVAGtqd4KK/i(?'WX3tK)hFG5d&8M3,Fc>$QDC*58SQ8VGc`aJH@0XtGSRJM+,SdUQnfe[+XjU:$mFt!nA'g'*H^#-Qg4_F3];]*'Of\[p3j$5(0I3>fZH-Me^JcAs2lXu9/TqJ?f8OLKk$)nCuGo@,^s)iYnV]krq.<QE9<(bcoMl^=/csGMe:=N<mN5DUcA[E,DTe=$[alT7jPFpd?'d2\gb;68_kAV6uPte2M1l6jhR22[.=J9=7PG!c)TX(^f#r6\*NC<4G!!3N,HCeW.ZYlo4;Ise_hSX]uac]8f's:.#=Rj3Y8S8mPl]X>4l/H'oC.h`@;kQ:"YnOP,,50gi=!9ruq:i[&i9uF*4l2"e3;5^_&DJ'g=NoabWrS_Gb)([3cjCpipbol%&Q6%>3"pXW=>Mgnc_(DqbJjZMsQqnD<eQp.F^,^d4O%H2Se_H^UHeJfl4?6-!bH_/AosG$=FAe4?[*SE%(4T^!9%6m2E";\_Rh@l<`])0L^BT5EaKHG0?t(N3<NJd7+!KHhdHYaBZ(*bQ;@E')2Eu0W4!5BO2dJd`s+%i+!?SuEr;p!ogh`s"`N#Mq=sXlm+\6#"l+NF,%99a_mh<kKg-)=-Fb*b0c1bob;RHiBeXL@D.H+ZclHkBA1nI`RW^-$SCB#IuYa:PK5ESP?,:6f9k/t^P_],T5+4?YlbTBi*p;EaK"t'i6*8VWbH_]FUK6nM#1Ts@;#3$O%t-,L(".?&Kmn8FH1H4#(cUOh%rL+5T'Or:1/WiTZV<DC,^.iLnWE[c]]@nCHHUOBEI?;X86UKjr(2X0Zpp\js%jWpU>`&6F4@/d(S==/LCYFD[kf$D,_N]A`*?oJh_kL9-#ZqC@5i!md=SG!h/WV+5hsAc7BV.`agN??u&_UiaHKDfr0]1Gljnt4WWTPA5\8h%eNDsa(_1>7&oj!%Q4)Y)k.8"p&j"5<GHZ`#rg>FOV`e(P+/goAg&,,m2XJ*nH"3t:j.YCI=!rpK-g)=F4N8u8ihP/Tao[(\Y#JIm?GET>6b!^V1bA),3488RqG?%^U-Krm#>g_O'/QYg<Riiji9*q#^?%C5$kmRTK&)5kRT)j#Li.RLqfhL'_X%k/r(Ci*5#,ks=@i>Fu\-19nl%A&N?r;e076I(b,a#uc/qC6f?8lMubLYA@<3#-$[iSe`Js.7G^OKR6M<!HX)H8H$Ab(\$m12S])[BL,eodOYL/A`43r<,d-5(Oo#M^(20L7_W!0rYSfT80Gd"a@\2>HR,\5m2o)[e43"'<S9DD@]n3Yk=Ajg:TVMQGn.o[]A0KnDNmFBcF,u2)Gi'KX]]ne%8Fm>9_0p==4p)'=03lD?cj<Yi]MMKij$MJ14L4!sDiO;O7rcrN8+V)oBXaYr8]WIPp"-o4>)L6^pF6q',sU>c10L=sM(R>2CVg4I\M`\>+5./o?ClTA4pP_lJ&Os$^'StSRAXmenfsKjs/TcWZ='VQTG(/]g9n-o7("-21Wd`QI$81Pk:f6,F]/Y/=OGhk\X)CcR`_?s"&shV4]"-PHW#b$5bu';i461YM^pnDG%7!#l;"=*r<.8M.G93g"!1NNN/['T5#K&]!o'B5SJRTTp!GR@^]PK7HZ^V]d0Pn])K)R0\j;5$$A2r]MD5aPHob%78oU(Ap"'\M5&%DLp^q0&pLp39_KfP!fo7QC=Yd63/Q`IEhIbNe"SplYK\)tQ0#:'bnN/L!QZ1/t(eTCK`hAn#"uA9gHVR^?6um?20(F5h[oaKH?,+17+*F:D$7R!Wacn+.I>BgW#9cE(HO[4O9,8j8iuJB$d7$3PS\l`>IAaHb5LA;s+'`B;5:mA7qg7G!K0P1G`Dr#.K4lW=DNoWb#<1$c)GSW#."c6$)3o?FdTH5DX[:2a*K#QND=`GVgk7I=Z:f=uhKid6Nbh^,C3pmX[bGGTi$FrM&+K1D@87c;=BFbT,Sf7CT0?83]N8XBZ5\sZ_MVrH0m3Y(R@)_p)Q%OjE24")GElPo4,hsAp-#g+?`:F.@O[8Z=.nR?hNGm*V-\;O*`me$mO.<QW6qX,`oTT#5b:1QD/^iR,#*D2K[&pj*%2bURbED9jl0]rr</YQf2^&"X>0%W.(3c*0\)56RY=%IOIA\/lLO$0Am7D#!k`bome^#DC4C3[$M0Y?(H_[*aukO#uHSm;=Wu^uce(BGkuIdb-_JOf:,<(=6?,>7?FQ_l-VNW5h/d2*A?="9DSi./1%]i"lR-bff12G8"`_[t7@M1E_-09SaFmh)*_s0q#rL'3Ad9n(*PK0ZYQ#f,RnHNV_<km/"_i<q@G$<Pd?up[Wj.+`dAm*tH.UXp)ChrCYkS^Ku2i#"_6rF0p:I62.glIj,P(pZ4=DY94,mP'&Y9BGhLfeUDs$%eNr2-fIaI[aBPLB@&f5A7/.XIC@oUCDjsjMbrLG4ePW?@#mu8"SH%`Hn#`e?8W:`c0dVHgh<ATj8^uZ.[;p(?4-G.j`MCD'LsPYrtNtoIhgBpTW**e(gn;PXhp.<<TmQFXtJBFbsSO_0378>=JYEIVanOJ?JO5HWI^I2-m\;QZ\r9ODQD4qLk[u+;U/=!0qLf''e[U6=(CO*+bD5Yt.Vhd`&ko)aM*.N>W?<D_r/@NE$`7Br?Wl8u',9gi,WNo[3l,'teYVd'ud;J/o)Jq'[L?MolIBJ[!ZP`;GBY65:=uGYL(8qr($R"_@PCUoL/6Ik<!CBN=93l&+NEJs,r6Dk:)U&VT+@NQt4N[`N@;ACT3?enAc6.(djYI$F%j"@FBk8*uW_j9hDEjpQ]mo4AL=ROTsbN0pVfD[nsHFg#NgpQX;d',diBBM'+?UG!f:u'l8ei$>V@^)q$<JI"':%Vq:/K((e^r]M&Eaa]^r*9j;FMB/%Q)*$RGZM+;:":*IO_*7`KrHRVaVCAj"?t4]Tg/*+`)9VlCWudqV!Ck%<["QR2M`=)M3`_[,=Dr(WlBd9(;l`$P'l[K9Od"iYcZ@3)t&t+[A#kBpQ2Im9tuX@)or9o-;'cEc-iGTm8Qn+Jcrj72a6Ml,.Phg<P>QsC90lA<F&pan0[kc]nHuGQLD]_D@m2%-W:@\dc#E@Za)2QC*V=\BYM_.r49hB'MVT4$(An]4"ps!e%tW(McGZQO1^M!0&e6\HF4F?AoM$jA.@!_#K>JQkg&IF&?iLTWQjoS&Mt=_9VeSqMh[U%;O*`>9rR&:[NCDF:BF&5eS9:J0g>p2YqE'qtFbP`/UZ=It@[,-!R*G^/A;nemj2_k(nf_`d@$>WV8:uFK.rF![7YKsB(oEg[+iSs?UP)Ygh:u^F.+RSbWTC^V;ib1,7E!L"!J5s6X9&Ce0AB0/o=s"];(WqfVQqPQeAOo&W?[S_73iaf=R4!X?J`HE]Os^AM)A`.U(8!TO>AfOBYpp1>$p6D;GGQ81f?2OV<]JDI4PQU;In7!EXUQQ#$M#9'BYBC/u8Y,dGEIf-OOHe.uRqDt.+45>.`J>m!nlp);FQ1YTJBXMI8rR01k9$,41Y<H5XHc,U%TK(:2/93aY,3m<JqSt)@B*$;rXa3cMRRJ'oW)*A@XEZ!nJ\;T0+Ah]k0g-fquj1"d9Cs$_NNt"[HS9(lYjM7'H>otRcuRr*A%=\o&,p5,o"0Cuq30S`D09<('%a3DW,4S]Z(GGi8b$hmi&!j55L3jR!D+E7%-#nJ([XiV5<mBog:E^Ua:"'j'u6'E*oqi1fZ*Q%f?-5(3R8*\YF':\X&[.M[oqr/9]@cFH-MWZW\r_J$(M2$R!N]"LW**YVo(/u/@+,//SnM)RcS?;&cs()3(lAto`mVj;C1uE.7]9-ANmI@>5M,S,)=RXmaC6C!l;=h2J.l2,28P840=mQji++hfrcBchk0h)XX*J"8h%6L=?5adT/\PQXM;Q5\PYG-hJ-$/aN=C,8'sFMdBae](J';r!(p:\uroFjqSA^21QapY@PZIIKkP:Od$mZUV3e4f32q%6D@/d5$1$\;n17me*BeHp_u(2GrWRS$Ib1%<^K<<NN2]H[81$@RQr5*_pAAkR\dq_NEUNXbkKr*,.A$E/iXNu"$)kf%%E!Ol";06:)4(s4lJSl#fb66/9a_friQJOGF7eZ?nn#YoB\oc8n,a0Y(?T*m*M_TmWn*4:]01G,s2\p6pDO:[3"uChRoS1tT9Y5Cb@VfZHQ1hk]MU$D`!>QVQ1)-R7=B*Skj;B)b2N-j<51J1LuXZP'3`Sk:5,A!]3&I@_5/BP.]k<&&E'%mu?.Ac-VQ[-#t<k.0?(mCZ[RFHdG`06G$AU?i$QG1`UIsrer'+RA'F>sabKYCiMak*r>ko4D'BdTcu`iPY@"+7a=>uV&Vg/Gu`8(Hamtas"9E[Au#3b'0;/t-"$JF-70?sWEKsb+_hI-VA)mU-#ViT_fDPl0le]DFXg<c0PnGds:X**a+6n`*j1%F1u86A.$Cej6pKuP]'#%Y(cCtX>1ls@TVLII4%rT3BFu)3V!0M09]lF>!ZYi]+i(Xt.jn5X1kZd04(#KL@nO7!Vsmsbp=1:`L`X:t=H:?G;";_B]j!!6a^i)_Z7jXFt*qn)H_mII@Rf%=b$^"IEjLUuYf\75*9jp=oOr<>H_fII`&J%L]S`Pdl'm,B[M1pb_p@r;[j>c"<4`&^h]>t#W@oT2djR/KbaR@XZljFg0CTfTZ%Y2"d3d'gJ`!=qta*SUBPn`t<9bdl@[QtZW$Sce0@fqA':4lceQ2GlJ!,9rV'*7Xg^bUd?qE]*rT[hUS"0b(ZW<RSJ'YdoZQkqLaKS,p:NPG#ES%3C;EYpO\CF!A[@+TYB!Jq9diY84r9s>OV:;VK0k6B%`DJ[GR?^)UGc.d"_PE&L%S5Qc[WI9ge!X9"2aG%WIL`hSoa[CW/?pOm:sV^09BBPm''*-\/`L'M#S.i0%=@*.iP;JV=S?)['R!G0o,*Gj$I_;)D!.BeQ_VTHmCqo;.B#$@G;r7b&PU;_%cO++%kU8pt5u]b7d5=F1#=3SF%&hT=1)IUM_c@o%X!Bb,P(1\JQL`W;b*?sCkU:7V%WMJt^Bs\U%h;*irE5I4f7<R$9\1RCd^$i=HW!\e%ct_jELW2B"`Olg29T>k;n*-kq1R/BpB;[>u/`b+<M#`NbO=atI[/MZ$*MYQI+iL0aVY<R3DtL;eEY$'7uo<&a$U>U?)'4C)9@rIk'B23#CA_D0nBkh^*-`O(^en#3"=.C:RAC$h+7qa>dCua,*(HERmJ5<K.!>P18U+)a5XbR.UQcTkMHSWlLcrY\X[)kZ\L&C1I<BZ1u!p>IVW/icBP^cqo_i%m%;jl)CnAZVOh/<C"8GCWmV<isWe09Mo?R-9Sel5.54&_+3boAg,-tWcB/HJ(gdl,XM\U4[0jC5&,p)29BZ5!5opY!;k#@pu7MSu^2/W@9ZSPPPF'$hO#FIR=c*g`J5R<='@ag"No+"^j"re*$u'A:5j3,a*D!lfDH+Ck5mf9ED"g38Qe3[UX-Z6/1OYnNk=U])oOVkBbu/7K?ZlplWMj4>KLtBq#@*:R"]#":pQ]nd"lN@X=gdh(ob3Rao+Z4O<4u5:<l9B?ZGHb/]KTj)cCt@Lp'eI2E7h>^hZ%_?I?/m87cO.mZq4T5\[KKWrT/7(S#aJp,IK]!^pO\Ec.rjC>X4mPW`Qi;9mG>N@<a'.<Y1IF`eRR&,q/%89Bd[,LhqZ"AH=,7T[(gLuP:m\B(>2&.$9Q!:1Leuu_Tbt9=D%G>#$q$RD>LrPZnI4#J+WSkobGBNd%9*J^5%]CN8)fP3fW6_]PXG$b/KT"^3Anen0^@:[5<JqPJp(=uf<%>;dkMA9ou%EZk8G(p\pPlOK$-aSWs?R[8b[M^[X;LRXk*\[ir!m1$KF1BM4*Kgi[Y>%B\sZr5Rl.6UKh&mo^p]oil%a<B=K#V3UE=5>,YXGu.85*$A,@u+t'.!4qeW,Lc1pK_<Y#%01T=ao_FSA68rd<VeFj,+md15\W-_]dr;ohlA_X1%%<#]LK(]9]a_h->!LV)RZPRKA\c0,7QO`?m''gac@fK:jcZ!iSp0R*g$US>@+"CM`52:1[Kg$+-T%75M5$K2MKllBJDksJJm6sVFj..hl\6]2+F\T&=0dR?TWhL_4NL&_7eRC(bq)7O%.d1WmC\4QD,-bWW'sdC$?4;1T>6s6)Y`W&n7g:e"BO'6]>HD]ipsT)CGkR)`?uXq4nb:lIaAFfeor@.us6;,u3GR!lr/>!b"b<4cUoZR>o?f_1!/8!6i,(<mYnsUbK,M`NuXr>?l!C8`-u;??mn<(0.NWs7u;g'GI*>e!QYoH>9fH-q!940"Y3WTuX?^?`)K[CY^ZF8aNto!#7a,^42!`#2_dR4=Sch%KVV$eas0:&C,u3'<g.e.D3B\Q$QqWT+Tlj?bC-gf/fi[C-ubYrfVCs"!W_'C"ci2\@P&s;4S*kDSIiu(.$Cr`WmZ;o"dtI@cLZb0LsX&*a]%>:?UuP!\G-$-CUZ7#829L(s_iJo#^E-fBHIj#^TmW)1-$q$!4Riek<;=H'<I:E:_E'PrCjd*o%9CFiD``!oPi,/_jsj9ZKI,&t9!GdimR**JdjP&o-)K1O[,S)t]67lJa9$$CDEBS>,W?^UL++L`g&&qb8U'DpKq-tY&0"6]aS'q,5J5uOEYJeqm)NG&l2%ZiB7\;HR*HG5PPEX_+j+"ZQ-a(sjAFK=tZ@QkP_*NV4phtTDqdE9C."^09h+\l<eh23WgJ/sJX8csCsS;hYrjucbM%k6qB%3Q$3iej:JV8ES9<6GN9+11(f!Z4M<Tge,`b!V<ReMs\g5(oF;#iNqAmC5<:T^,ZN:*Ye\Ip[Junh`r^?lleC8,chBWdEZn:S_:>ZlWu0]*lS^f^uSf=IYgjpi;G)l[.s2!`sK)Di[t9*@!NqoV">0Ls4leCRIhi_ieVph[YP4#MG*%iOqIt$!6ZkK2qE=bs.hF:&Gk5__t*HE&)g2A71"0-Z*AM#L5F;AVO]4[`#3!Tf1fi<qRt#uMNUHj8sQC]Bu]=],buffer.readu8,string.format,buffer.readi8,table.clone,buffer.readstring,setmetatable,function(U,E,a,x,V,o,h,J,l,A,t,G,d,w,R,Z,K,W,X,N,B,m,g,k,H,c,e,M,O,Q,T,I,z,P,q,_,Y,r,y,C,L,u,s,S,i,v,j,n)w=V(U,3)for x=3,1,-1 do w=256*w+V(U,x-1)end;if 2147483648<=w then w=(w-2147483648)%67108865;d=a(w)E(d,0,U,4,w)return d;end;w,L=w%67108865,V(U,4)u=L//9%5;if nil==n then A,l,t,G=h(14272,1024),h(14272),h(2048),h(2048)for h=1,2048 do t[h]=(2048-h)//32+h;G[h]=h-h//32;end;n={A,l,t,G}end;v,s,S,i,A,l,t,G=2^(L//45),2^u,2^(L%9),2^(8-L%9),n[1],n[2],n[3],n[4]J(A,1,1984+768*S*s,1,l)d,R,Z,W,X,H,P,_,Y,K=a(w),10,4294967295,0,0,0,0,0,-181,V(U,6)if true then local y=8;while y<=10 do K=256*K+V(U,y-1)y+=1;end;end;N,B,m,g=0,0,0,0;while true do while _>P do r=c+P;y=l[r]C,P=y*(Z//2048),P*2;if C>K then Z,l[r]=C,t[y]else K,Z,l[r],P=K-C,Z-C,G[y],P+1;end;if 16777216>Z then K,Z,R=K*256+V(U,R),256*Z,R+1;end;end;if-181==Y then if 256<=P then H=P-256;o(d,W,H)W,X,P=1+W,4>X and 0 or 10>X and X-3 or X-6,0;end;if P~=0 then if P%2~=O then c,_=e,256;else O=M//128;M,c,_=M%128*2,256+256*O+e,2*P;end;else if W>=w then return d;end;k=W%v;c,P,_,Y=X*16+919+k,1,2,247;end;else if not(Y<125)then if not(247<=Y)then if not(228>Y)then q=c-j+1;if P~=2 then c,P,_,Q,Y=258*q+j,1,q*254+2,-240,1==q and 125 or 228;else c,P,_,Q,Y=2+j+k*8+128*q,1,8,8*q-8,125;end;else if 125==Y then Q=P+Q;if 406==j then c,P,_,Y=3>Q and 64*Q+150 or 342,1,64,-45;else Y=-207;end;Q+=2;else if 2~=P then c,P,_,Y=1458+X,1,2,20;else B,N,P,Y=N,B,3,113;end;end;end;else if P==2 then e=768*(H//i+W%s*S)+1985;if 7>X then c,P,_,Y=e,1,256,-181;else M,P,O,_,Y=V(d,W-N-1),1,1,0,-181;end;else c,P,_,Y=1446+X,1,2,23;end;end;else if-45<=Y then if 23>Y then if Y==-45 then I=P-64;N,Y=I,-207;if I>=4 then z=I//2-1;T=2^z*(I%2+2)c,P,_,Y=T+1316-I,1,2^z,-195;if I>=14 then for O=z-5,0,-1 do Z//=2;if K>=Z then K,T=K-Z,T+2^O*16;end;if Z<16777216 then K,Z,R=V(U,R)+256*K,Z*256,1+R;end;end;c,_=1431,16;end;end;else if 3==P then m,g=g,m;end;m,B,N,P,Y=B,N,m,3,113;end;elseif Y~=113 then if P==2 then g,m,B,j=m,B,N,406;c,P,_,X,Y=j-1,1,2,7>X and 7 or 10,228;else c,P,_,Y=X+1111,1,2,-110;end;else if P==2 then Q,X,Y=1,X<7 and 9 or 11,-207;else j=1471;c,P,_,X,Y=j-1,1,2,X<7 and 8 or 11,228;end;end;else if not(Y<-195)then if Y~=-195 then c,P,_,Y=P==2 and k+16*X+1123 or X+137,1,2,2==P and 113 or 136;else q=_//2;while P>1 do T,P,q=T+q*(P%2),P//2,q//2;end;N,_,Y=T,0,-207;end;else if 0~=N then q=1+N<Q and N+1 or Q;E(d,W,d,W-N-1,q)while q<Q do O=q>Q-q and Q-q or q;E(d,q+W,d,W,O)q=O+q;end;H=V(d,Q+W-1)else x(d,W,H,Q)end;W,P,_,Y=W+Q,0,0,-181;end;end;end;end;end;end,buffer.readi16,string.byte,buffer.tostring,buffer.readu16,getfenv,string.char,string.rep,math.floor,nil,buffer.readf64,coroutine.yield,unpack,buffer.copy,bit32.band,table.freeze,nil,table.concat,bit32.bor,rawset,debug,...)]==]))(LP_DEC, lpMark, runnerWarn, LP_COMPILE, lpCompileOffSandbox)
local TOKEN_KEY = nil
local function decryptXOR(hexText, seedKey)
    return decryptXORNative(hexText, seedKey .. (TOKEN_KEY or SECRET_KEY))
end
local DEVICE_ID_FILE = "luaprotect_device.id"
local function persistentDeviceId()
    local id
    pcall(function()
        if isfile and readfile and isfile(DEVICE_ID_FILE) then
            local saved = tostring(readfile(DEVICE_ID_FILE)):gsub("%s", "")
            if saved:match("^LP%-%x+$") and #saved >= 35 then id = saved end
        end
    end)
    if id then return id end
    pcall(function()
        if not writefile then return end
        local http = LPX.svc("HttpService")
        local fresh = "LP-" .. (http:GenerateGUID(false) .. http:GenerateGUID(false)):gsub("[^%x]", ""):lower()
        writefile(DEVICE_ID_FILE, fresh)
        if isfile and readfile and isfile(DEVICE_ID_FILE) and tostring(readfile(DEVICE_ID_FILE)):gsub("%s", "") == fresh then id = fresh end
    end)
    return id
end
local hwid = "Fallback-HWID-" .. tostring(userId)
pcall(function()
     
     
     
    local fn = gethwid or (syn and syn.gethwid)
    local value
    if fn then
        local ok, v = pcall(fn)
        if ok and (type(v) == "string" or type(v) == "number") and tostring(v):gsub("%s", "") ~= "" then value = v end
    end
    if value ~= nil then hwid = value else hwid = persistentDeviceId() or hwid end
end)
local executor = "Unknown"
pcall(function()
    local function getVal(fnName)
        if getgenv then
            local ok, val = pcall(function() return getgenv()[fnName] end)
            if ok and val ~= nil then return val end
        end
        if GENV then
            local ok, val = pcall(function() return _G[fnName] end)
            if ok and val ~= nil then return val end
        end
        if GENV then
            local ok, val = pcall(function() return shared[fnName] end)
            if ok and val ~= nil then return val end
        end
        local bare = ({
            identifyexecutor = function() return identifyexecutor end,
            getexecutorname = function() return getexecutorname end,
            getexecutor = function() return getexecutor end,
            getexecutorinfo = function() return getexecutorinfo end,
        })[fnName]
        if bare then
            local ok, val = pcall(bare)
            if ok and val ~= nil then return val end
        end
        return nil
    end

    local idFn = getVal("identifyexecutor")
        or getVal("getexecutorname")
        or getVal("getexecutor")
        or (syn and syn.identifyexecutor)
        or (delta and delta.identifyexecutor)
        or (fluxus and fluxus.identifyexecutor)

    if type(idFn) == "function" then
        local ok, res1, res2 = pcall(idFn)
        if ok and res1 then
            if type(res1) == "string" and res1 ~= "" then
                local ver = (type(res2) == "string" and res2 ~= "") and (" " .. res2) or ""
                executor = res1 .. ver
            elseif type(res1) == "table" then
                executor = tostring(res1.name or res1.Name or res1[1] or "Unknown")
            end
        end
    end

    if executor == "Unknown" then
        local infoFn = getVal("getexecutorinfo")
        if type(infoFn) == "function" then
            local ok, info = pcall(infoFn)
            if ok and info then
                if type(info) == "table" then
                    executor = tostring(info.name or info.Name or info[1] or "Unknown")
                elseif type(info) == "string" and info ~= "" then
                    executor = info
                end
            end
        end
    end

    if executor == "Unknown" then
        if getVal("POTASSIUM_LOADED") or getVal("potassium") then executor = "Potassium"
        elseif getVal("SOLARA_LOADED") or getVal("solara") then executor = "Solara"
        elseif getVal("WAVE_LOADED") or getVal("wave") then executor = "Wave"
        elseif getVal("DELTA_LOADED") or getVal("delta") then executor = "Delta"
        elseif getVal("CODEX_LOADED") or getVal("codex") then executor = "Codex"
        elseif getVal("MACSPLOIT_LOADED") or getVal("macsploit") then executor = "MacSploit"
        elseif getVal("VELOCITY_LOADED") or getVal("velocity") then executor = "Velocity"
        elseif getVal("VOLT_LOADED") or getVal("volt") then executor = "Volt"
        elseif getVal("XENO_LOADED") or getVal("xeno") then executor = "Xeno"
        elseif getVal("SWIFT_LOADED") or getVal("swift") then executor = "Swift"
        elseif getVal("KRNL_LOADED") or getVal("krnl") then executor = "KRNL"
        elseif getVal("HYDROGEN_LOADED") or getVal("hydrogen") then executor = "Hydrogen"
        elseif getVal("FLUXUS_LOADED") or getVal("fluxus") then executor = "Fluxus"
        elseif getVal("ARCEUS_LOADED") or getVal("arceus") then executor = "Arceus"
        elseif getVal("CELERY_LOADED") or getVal("celery") then executor = "Celery"
        elseif getVal("APPLEWARE_LOADED") or getVal("appleware") then executor = "Appleware"
        elseif getVal("CUBIX_LOADED") or getVal("cubix") then executor = "Cubix"
        elseif getVal("NEZUR_LOADED") or getVal("nezur") then executor = "Nezur"
        elseif getVal("REAL_LOADED") or getVal("real") then executor = "Real"
        elseif getVal("MADIUM_LOADED") or getVal("madium") then executor = "Madium"
        elseif getVal("COSMIC_LOADED") or getVal("cosmic") then executor = "Cosmic"
        elseif syn then executor = "Synapse" end
    end
end)

 
 
 
 
 
 
 
 
local isLowSyncExecutor = false
pcall(function()
    local execLower = string.lower(tostring(executor or ""))
    isLowSyncExecutor = execLower:find("xeno", 1, true) ~= nil
        or execLower:find("solara", 1, true) ~= nil
        or execLower:find("delta", 1, true) ~= nil
        or execLower:find("potassium", 1, true) ~= nil
        or execLower:find("arceus", 1, true) ~= nil
        or execLower:find("^real%f[%A]") ~= nil
end)

local isEnvironmentTampered = false
pcall(function()
    if type(math) ~= "table" or type(math.floor) ~= "function" then isEnvironmentTampered = true end
    if type(string) ~= "table" or type(string.byte) ~= "function" or type(string.char) ~= "function" then isEnvironmentTampered = true end
    if type(table) ~= "table" or type(table.concat) ~= "function" or type(table.insert) ~= "function" then isEnvironmentTampered = true end
    if type(bit32) ~= "table" or type(bit32.bxor) ~= "function" then isEnvironmentTampered = true end
end)
if isEnvironmentTampered then
    SECRET_KEY = string.reverse(tostring(SECRET_KEY)) .. "_TAMPERED"
end

local SCRIPT_TAG = (SCRIPT_ID ~= "" and SCRIPT_ID ~= "{{SCRIPT_ID}}") and tostring(SCRIPT_ID) or "default"
local _LP_STORE = nil
pcall(function()
    local g = (getgenv and getgenv()) or GENV or GENV
    if g then
        if type(g._luaprotect_store) ~= "table" then
            g._luaprotect_store = {
                sockets = {},
                sessions = {},
                invocations = {},
                executed = {},
                keys = {},
                rids = {},
                run_ids = {}
            }
        end
        _LP_STORE = g._luaprotect_store
         
         
        if type(_LP_STORE.closed) ~= "table" then _LP_STORE.closed = setmetatable({}, { __mode = "k" }) end
        if getgenv then getgenv()._luaprotect_store = _LP_STORE end
        if GENV then GENV._luaprotect_store = _LP_STORE end
    end
end)

if _LP_STORE then
    if _LP_STORE.fk_keys and _LP_STORE.fk_keys[SCRIPT_TAG] then FK.sk = _LP_STORE.fk_keys[SCRIPT_TAG] end
end

lpMark("store ready")
local _SAFE_GE = safeGenv()
local _PARENT_WS = (_LP_STORE and _LP_STORE.sockets[SCRIPT_TAG]) or (SCRIPT_TAG == "default" and ((_SAFE_GE and _SAFE_GE.sentinel_ws) or (GENV and GENV.sentinel_ws) or (GENV and GENV.sentinel_ws)) or nil)
local _PARENT_KEY = (_LP_STORE and _LP_STORE.keys[SCRIPT_TAG]) or (SCRIPT_TAG == "default" and ((_SAFE_GE and _SAFE_GE._luaprotect_key) or (GENV and GENV._luaprotect_key) or (GENV and GENV._luaprotect_key)) or nil)
local _PERSISTED_RUNNER_ID = (_LP_STORE and _LP_STORE.rids[SCRIPT_TAG]) or (SCRIPT_TAG == "default" and ((_SAFE_GE and _SAFE_GE._luaprotect_rid) or (GENV and GENV._luaprotect_rid) or (GENV and GENV._luaprotect_rid)) or nil)
local _PERSISTED_RUN_ID = (_LP_STORE and _LP_STORE.run_ids[SCRIPT_TAG]) or (SCRIPT_TAG == "default" and ((_SAFE_GE and _SAFE_GE._luaprotect_run_id) or (GENV and GENV._luaprotect_run_id) or (GENV and GENV._luaprotect_run_id)) or nil)
if IS_TELEPORT_RECONNECT then
    if HANDOFF_RUNNER_ID ~= "" then _PERSISTED_RUNNER_ID = HANDOFF_RUNNER_ID end
    if HANDOFF_KEY ~= "" then _PARENT_KEY = HANDOFF_KEY end
    if HANDOFF_RUN_ID ~= "" then _PERSISTED_RUN_ID = HANDOFF_RUN_ID end
end
local IS_NESTED_IMPORT = ((_CFG.NESTED_IMPORT ~= nil and _CFG.NESTED_IMPORT ~= "") and _CFG.NESTED_IMPORT or "{{NESTED_IMPORT}}") == "1"
local IS_FRESH_FALLBACK = false
local MY_LAST_CONNECT_ATTEMPT = 0
local INVOCATION_MARKER = table.concat({
    tostring(os.time()),
    tostring(math.floor(os.clock() * 1000000)),
    tostring(math.random(100000, 999999)),
    tostring({})
}, ":")
local INVOCATION_OWNER = (safeGenv() and safeGenv().sentinel_invocation)
    or (GENV and GENV.sentinel_invocation)
    or (GENV and GENV.sentinel_invocation)
if _LP_STORE and _LP_STORE.invocations[SCRIPT_TAG] then
    INVOCATION_OWNER = _LP_STORE.invocations[SCRIPT_TAG]
elseif SCRIPT_TAG ~= "default" then
    INVOCATION_OWNER = nil
end
if not IS_NESTED_IMPORT and not IS_TELEPORT_RECONNECT then
    if _LP_STORE then _LP_STORE.invocations[SCRIPT_TAG] = INVOCATION_MARKER end
    if SCRIPT_TAG == "default" then
        do local _ge = safeGenv(); if _ge then _ge.sentinel_invocation = INVOCATION_MARKER end end
        if GENV then GENV.sentinel_invocation = INVOCATION_MARKER end
    end
    INVOCATION_OWNER = INVOCATION_MARKER
    if _LP_STORE then _LP_STORE.executed[SCRIPT_TAG] = {} end
    if SCRIPT_TAG == "default" then
        do local _ge = safeGenv(); if _ge then _ge._luaprotect_executed = {} end end
        if GENV then GENV._luaprotect_executed = {} end
    end
end
local canUseParentImport = false
if IS_NESTED_IMPORT and not canUseParentImport then
    IS_FRESH_FALLBACK = true
end
if canUseParentImport then
    local parentImportSucceeded = false
    local requestFunc = (syn and syn.request) or request or http_request or (http and http.request)
    local childRunnerId, childKey = nil, nil
    local importCheck = nil
    local importRequestId = nil
    do
        local keyUrl = HOST_URL .. "/api/runner-key?scriptId=" .. SCRIPT_ID
        local keyBody = nil
        local IMPORT_KEY_MAX_RETRIES = 3
        for _attempt = 1, IMPORT_KEY_MAX_RETRIES do
            keyBody = nil
            importCheck = nil
            local requestTransportFailed = false
            if requestFunc then
                local ok, res = pcall(requestFunc, { Url = keyUrl, Method = "GET" })
                if ok and res then
                    importCheck = tostring(res.StatusCode or res.status or "unknown")
                    importRequestId = res.Headers and (res.Headers["X-LuaProtect-Request-Id"] or res.Headers["x-luaprotect-request-id"])
                    local statusCode = tonumber(res.StatusCode or res.status)
                    if statusCode == 200 then
                        keyBody = res.Body
                    elseif statusCode == 429 then
                        local retryAfter = 5
                        pcall(function()
                            local h = res.Headers or res.headers or {}
                            local ra = h["Retry-After"] or h["retry-after"]
                            if ra then retryAfter = tonumber(ra) or 5 end
                        end)
                        waitWithCountdown(retryAfter)
                    end
                else
                    importCheck = "request-error"
                    requestTransportFailed = true
                end
            else
                requestTransportFailed = true
            end
            if not keyBody and requestTransportFailed and statusCode ~= 429 then
                local ok, response = pcall(function() return game:HttpGet(keyUrl) end)
                if ok then keyBody = response else importCheck = importCheck or "httpget-error" end
            end
            if keyBody then break end
        end
        if keyBody then
            local ok, data = pcall(HttpService.JSONDecode, HttpService, keyBody)
            if ok and data and data.runnerId and data.key then
                childRunnerId = tostring(data.runnerId)
                childKey = tostring(data.key)
            end
        end
    end
    if childKey and childRunnerId then
        local url = HOST_URL .. ("/api/script-content/") .. SCRIPT_ID
        local timestamp = tostring(os.time())
        pcall(function()
            local serverTime = workspace:GetServerTimeNow()
            if serverTime and serverTime > 0 then timestamp = tostring(math.floor(serverTime)) end
        end)
        local chars = "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789"
        local nonce = {}
        local rng = Random.new()
        for _ = 1, (16) do
            local idx = rng:NextInteger(1, #chars)
            table.insert(nonce, chars:sub(idx, idx))
        end
        nonce = table.concat(nonce)
        local sigPayload = tostring(userId) .. "." .. tostring(hwid) .. "." .. timestamp .. "." .. nonce .. ".0"
        local signature = sha256.hmac(childKey, sigPayload)
        local body = nil
        local bodyFromSigned = false
        if requestFunc then
            local ok, res = pcall(requestFunc, { Url = url, Method = "GET", Headers = {
                ["X-Signature"] = signature, ["X-Timestamp"] = timestamp, ["X-Nonce"] = nonce,
                ["X-User-Id"] = tostring(userId), ["X-Hwid"] = tostring(hwid), ["X-Runner-Id"] = childRunnerId
            }})
            if ok and res and res.StatusCode == 200 then body = res.Body; bodyFromSigned = true end
        end
        if not body and not bodyFromSigned then
            importCheck = importCheck or "signed-request-failed"
        end
        if body then
            local refused = false
            if not bodyFromSigned then
                if body:sub(1, 1) == "{" then
                    pcall(function()
                        local data = HttpService:JSONDecode(body)
                        if data and (data.error or data.message) then
                            runnerWarn("Import error: " .. tostring(data.error or data.message))
                        end
                    end)
                    refused = true
                elseif body:sub(1, 2) == "--" then
                    runnerWarn("Import refused: " .. body:sub(1, 120))
                    refused = true
                end
            end
            if not refused then
                body = body:gsub("\239\187\191", "")
                body = body:gsub("\226\128[\139-\143]", "")
                local fn, err = loadstring(body)
                if fn then
                    parentImportSucceeded = true
                    local execOk, execErr = pcall(fn)
                    if not execOk then
                        runnerWarn("Import execution error: " .. tostring(execErr))
                    end
                else
                    runnerWarn("Import loadstring error: " .. tostring(err))
                end
            end
        else
            local suffix = importCheck and (" (API check " .. tostring(importCheck) .. (importRequestId and (", request " .. tostring(importRequestId)) or "") .. ")") or ""
            runnerQuiet("Failed to import script " .. SCRIPT_ID .. suffix)
        end
    else
        runnerQuiet("Could not mint import key for " .. SCRIPT_ID .. " - falling back to live delivery")
    end
    if parentImportSucceeded then return end
    IS_FRESH_FALLBACK = true
end
if IS_FRESH_FALLBACK and not IS_TELEPORT_RECONNECT then
    if _LP_STORE then _LP_STORE.invocations[SCRIPT_TAG] = INVOCATION_MARKER end
    if SCRIPT_TAG == "default" then
        do local _ge = safeGenv(); if _ge then _ge.sentinel_invocation = INVOCATION_MARKER end end
        if GENV then GENV.sentinel_invocation = INVOCATION_MARKER end
    end
    INVOCATION_OWNER = INVOCATION_MARKER
end
 
 
 
local fetchRunnerKey, makeRequest
do
    local function G(k)
        if false then return nil
        elseif k == "userId" then return userId
        elseif k == "HOST_URL" then return HOST_URL
        elseif k == "SECRET_KEY" then return SECRET_KEY
        elseif k == "RUNNER_ID" then return RUNNER_ID
        elseif k == "waitWithCountdown" then return waitWithCountdown
        elseif k == "TOKEN_KEY" then return TOKEN_KEY
        elseif k == "hwid" then return hwid
        elseif k == "executor" then return executor
        end
    end
    local function S(k, v)
        if false then return
        elseif k == "SECRET_KEY" then SECRET_KEY = v
        elseif k == "RUNNER_ID" then RUNNER_ID = v
        elseif k == "TOKEN_KEY" then TOKEN_KEY = v
        end
    end
    local E = { safeGenv = safeGenv, HttpService = HttpService, encodeJSON = encodeJSON, IS_TELEPORT_RECONNECT = IS_TELEPORT_RECONNECT, SCRIPT_ID = SCRIPT_ID, SCRIPT_TAG = SCRIPT_TAG, _LP_STORE = _LP_STORE, _PARENT_KEY = _PARENT_KEY, _PERSISTED_RUNNER_ID = _PERSISTED_RUNNER_ID, _PERSISTED_RUN_ID = _PERSISTED_RUN_ID }
    local bind = LP_BIND
    fetchRunnerKey, makeRequest = bind(E, G, S)
end
 
lpMark("closing old socket")
pcall(function()
    local existing = (_LP_STORE and _LP_STORE.sockets[SCRIPT_TAG])
    if not existing and SCRIPT_TAG == "default" then
        existing = (getgenv and getgenv().sentinel_ws)
            or (GENV and GENV.sentinel_ws)
            or (GENV and GENV.sentinel_ws)
    end
     
     
     
     
     
     
    if _LP_STORE then _LP_STORE.sockets[SCRIPT_TAG] = nil end
    if SCRIPT_TAG == "default" then
        if getgenv and getgenv().sentinel_ws == existing then getgenv().sentinel_ws = nil end
        if GENV and GENV.sentinel_ws == existing then GENV.sentinel_ws = nil end
        if GENV and GENV.sentinel_ws == existing then GENV.sentinel_ws = nil end
    end
end)
lpMark("old socket closed")
LP_DEC.gc()
if SCRIPT_TAG == "default" then
    do local _ge = safeGenv(); if _ge then _ge.sentinel_reconnect = false end end
end
local function openWebSocket(wsUrl)
    local errs = {}
    local function try(name, fn)
        local ok, ws = pcall(fn, wsUrl)
        if ok and ws then
             
             
             
            if _LP_STORE then
                local keep = _LP_STORE.keep
                if not keep then keep = {}; _LP_STORE.keep = keep end
                keep[#keep + 1] = ws
            end
            return ws
        end
        errs[#errs + 1] = name .. ": " .. (ok and "returned nothing" or tostring(ws):gsub("%s+", " "):sub(1, 120))
    end
    local ws
    if WebSocket and WebSocket.connect then ws = try("WebSocket.connect", WebSocket.connect); if ws then return ws end end
    if WebSocket and WebSocket.new then ws = try("WebSocket.new", WebSocket.new); if ws then return ws end end
    if websocket and websocket.connect then ws = try("websocket.connect", websocket.connect); if ws then return ws end end
    if syn and syn.websocket and syn.websocket.connect then ws = try("syn.websocket", syn.websocket.connect); if ws then return ws end end
    return nil, (#errs > 0 and table.concat(errs, "; ") or "no WebSocket API")
end
local LP_POLL = { failStreak = 0, skipDelay = false, untilAt = 0 }
LP_POLL.diagSent, LP_POLL.diagSeen = 0, {}
function LP_POLL.diag(kind, message, detail, phase)
    pcall(function()
        local reqFn = LP_POLL.requestFn()
        if not reqFn or (LP_POLL.diagSent >= 8 and kind ~= "gave_up") or LP_POLL.diagSent >= 12 then return end
        local key = tostring(kind) .. "|" .. tostring(message)
        local nowT = os.time()
        if LP_POLL.diagSeen[key] and nowT - LP_POLL.diagSeen[key] < 30 then return end
        LP_POLL.diagSeen[key] = nowT
        LP_POLL.diagSent = LP_POLL.diagSent + 1
        local event = {
            kind = kind, message = tostring(message or ""):sub(1, 400), detail = ((detail and tostring(detail) or "") .. (__lpAt > 0 and (" [checkpoint " .. __lpAt .. "]") or "")):sub(1, 1500),
            phase = phase, executor = tostring(executor), scriptId = SCRIPT_ID, userId = tostring(userId),
            version = LP_RUNNER_BUILD .. (nil and (" ctn " .. tostring(nil)) or " plain"),
            placeId = tostring(game.PlaceId), transport = (LP_POLL.active() and "https" or "ws"),
            wsHost = WS_URL:match("^wss?://([^/:]+)"), attempts = LP_POLL.diagSent, release = _CFG.RUNNER_RELEASE,
        }
        task.spawn(function()
            pcall(reqFn, {
                Url = HOST_URL .. "/api/runner-diag", Method = "POST",
                Headers = { ["Content-Type"] = "application/json" },
                Body = encodeJSON({ events = { event } }),
            })
        end)
    end)
end
function LP_POLL.requestFn() return (syn and syn.request) or request or http_request or (http and http.request) end
function LP_POLL.hasWsApi()
    return ((WebSocket and (WebSocket.connect or WebSocket.new)) or websocket or (syn and syn.websocket)) ~= nil
end
function LP_POLL.active()
    local at = (_LP_STORE and _LP_STORE.pollUntil) or LP_POLL.untilAt
    return os.time() < at
end
function LP_POLL.noteWsFailure(reason, immediate)
    LP_POLL.failStreak = LP_POLL.failStreak + (immediate and 2 or 1)
    LP_POLL.diag("ws_failed", reason or "WebSocket failed", "failure " .. LP_POLL.failStreak, "connect")
    if LP_POLL.failStreak < 2 or LP_POLL.active() or not LP_POLL.requestFn() then return false end
    LP_POLL.failStreak = 0
    LP_POLL.untilAt = os.time() + 1800
    if _LP_STORE then _LP_STORE.pollUntil = LP_POLL.untilAt end
    LP_POLL.skipDelay = true  
    LP_POLL.diag("fallback_on", "WebSocket blocked; switched to the HTTPS fallback", reason, "connect")
    return true
end
function LP_POLL.call(path, body)
    local requestFunc = LP_POLL.requestFn()
    if not requestFunc then return 0, "" end
    local ok, res = pcall(requestFunc, {
        Url = HOST_URL .. "/api/lp/" .. path, Method = "POST",
        Headers = { ["Content-Type"] = "application/json" },
        Body = encodeJSON(body),
    })
    if not ok or type(res) ~= "table" then return 0, tostring(res) end
    local status = tonumber(res.StatusCode or res.status or res.status_code) or (res.Success == true and 200 or 0)
    return status, res.Body or res.body or ""
end
function LP_POLL.open(token)
    local status, text = LP_POLL.call("open", { token = token })
    if status ~= 200 then
        return nil, (status == 0 and ("no response (" .. tostring(text):sub(1, 100) .. ")") or ("HTTP " .. tostring(status) .. " " .. tostring(text):gsub("%s+", " "):sub(1, 100)))
    end
    local okDecode, info = pcall(HttpService.JSONDecode, HttpService, text)
    if not okDecode or type(info) ~= "table" or type(info.sid) ~= "string" then return nil, "unexpected open response" end
    local sid = info.sid
    local S = {}
    local closed = false
    local handlers = { message = {}, close = {}, error = {} }
    local function signal(list)
        return { Connect = function(_, fn)
            list[#list + 1] = fn
            return { Disconnect = function()
                for i, h in ipairs(list) do if h == fn then table.remove(list, i); break end end
            end }
        end }
    end
    S.OnMessage, S.OnClose, S.OnError = signal(handlers.message), signal(handlers.close), signal(handlers.error)
    local function fireClose(code, reason)
        if closed then return end
        closed = true
        for _, h in ipairs({ table.unpack(handlers.close) }) do task.spawn(h, code, reason) end
    end
    local outq, sent, flushing = {}, 0, false
    local function flush()
        if flushing or closed then return end
        flushing = true
        task.spawn(function()
            local attempt = 0
            while #outq > 0 and not closed do
                local n, bytes = 0, 0
                for i = 1, math.min(#outq, 32) do
                    if n > 0 and bytes + #outq[i] > 180000 then break end
                    n, bytes = n + 1, bytes + #outq[i]
                end
                local batch = {}
                for i = 1, n do batch[i] = outq[i] end
                local status = LP_POLL.call("send", { sid = sid, seq = sent, f = batch })
                if status == 200 then
                    attempt = 0
                    for _ = 1, n do table.remove(outq, 1) end
                    sent = sent + n
                elseif status == 404 or status == 409 then
                    break  
                elseif status == 400 or status == 413 then
                    for _ = 1, n do table.remove(outq, 1) end
                    sent = sent + n
                else
                    attempt = attempt + 1
                    if attempt > 5 then fireClose(1006, "poll transport error (upload failed)"); break end
                    task.wait(math.min(0.5 * 2 ^ attempt, 8))
                end
            end
            flushing = false
        end)
    end
    function S:Send(data)
        if closed then error("socket closed") end
        outq[#outq + 1] = tostring(data)
        task.defer(flush)
    end
    function S:Close()
        if closed then return end
        task.spawn(LP_POLL.call, "close", { sid = sid })
        fireClose(1000, "")
    end
    task.spawn(function()
        local ack, fails = 0, 0
        while not closed do
            local startedAt = os.clock()
            local status, body = LP_POLL.call("poll", { sid = sid, ack = ack })
            if closed then break end
            if status == 200 then
                local okDecode2, d = pcall(HttpService.JSONDecode, HttpService, body)
                if okDecode2 and type(d) == "table" then
                    fails = 0
                    local first = tonumber(d.s) or (ack + 1)
                    local frames = type(d.f) == "table" and d.f or {}
                    for i, frame in ipairs(frames) do
                        if first + i - 1 == ack + 1 then
                            ack = ack + 1
                            for _, h in ipairs({ table.unpack(handlers.message) }) do task.spawn(h, frame) end
                        end
                    end
                    if type(d.c) == "table" then fireClose(tonumber(d.c[1]) or 1006, tostring(d.c[2] or "")); break end
                    if #frames == 0 and os.clock() - startedAt < 1 then task.wait(1) end
                else
                    fails = fails + 1
                    task.wait(1)
                end
            elseif status == 404 then
                fireClose(1006, "session expired")
                break
            elseif status == 429 then
                task.wait(2)
            else
                fails = fails + 1
                if fails >= 6 then fireClose(1006, "poll transport error (" .. tostring(status) .. ")"); break end
                task.wait(math.min(0.5 * 2 ^ fails, 8))
            end
        end
    end)
    return S
end
local lastConnectFailure = nil
local MAX_RETRIES = 5  
local MAX_RETRIES_AFTER_STABLE = 12
local lastFailWasTransient = false
local BASE_DELAY  = 2
local MAX_DELAY   = 60
local STABLE_CONNECTION_THRESHOLD_SECONDS = 10
local connectionOpenedAt   = nil
local stableConnectionSeen = false
local MAX_BUSY_RETRIES     = 6
local BUSY_MIN_DELAY       = 10
local lastCloseWasBusy     = false
local reconnectDisabled    = false
local hbThread = nil
 
 
local function lpSendWs(ws, data)
    if not ws then return false end
    local reg = _LP_STORE and _LP_STORE.closed
    if reg and reg[ws] then return false end
    if ws.Send then ws:Send(data) elseif ws.send then ws:send(data) end
    return true
end
local function closeWebSocket(ws)
    if not ws then return end
     
     
     
    local reg = _LP_STORE and _LP_STORE.closed
    if reg then
        if reg[ws] then return end
        reg[ws] = true
    end
    pcall(function()
        if ws.Close then ws:Close()
        elseif ws.close then ws:close()
        elseif ws.Disconnect then ws:Disconnect()
        elseif ws.disconnect then ws:disconnect() end
    end)
end
lpMark("session starting")
local maxSession = 0
if _LP_STORE and type(_LP_STORE.sessions[SCRIPT_TAG]) == "number" then
    maxSession = _LP_STORE.sessions[SCRIPT_TAG]
elseif SCRIPT_TAG == "default" then
    local _ge = safeGenv()
    if _ge and type(_ge.sentinel_session) == "number" then maxSession = math.max(maxSession, _ge.sentinel_session) end
    if GENV and type(GENV.sentinel_session) == "number" then maxSession = math.max(maxSession, GENV.sentinel_session) end
    if GENV and type(GENV.sentinel_session) == "number" then maxSession = math.max(maxSession, GENV.sentinel_session) end
end
local CURRENT_SESSION = (IS_TELEPORT_RECONNECT and tonumber(HANDOFF_SESSION_ID)) or (IS_TELEPORT_RECONNECT and maxSession) or (maxSession + 1)
local RUN_ID = (IS_TELEPORT_RECONNECT and _PERSISTED_RUN_ID) or (tostring(os.time()) .. "-" .. tostring(math.random(100000, 999999)) .. "-" .. tostring(CURRENT_SESSION))
if _LP_STORE then _LP_STORE.sessions[SCRIPT_TAG] = CURRENT_SESSION end
if SCRIPT_TAG == "default" then
    do local _ge = safeGenv(); if _ge then _ge.sentinel_session = CURRENT_SESSION end end
    if GENV then GENV.sentinel_session = CURRENT_SESSION end
end
local function isCurrentSession()
    if reconnectDisabled then return false end
    if not IS_TELEPORT_RECONNECT and INVOCATION_OWNER then
        if _LP_STORE and _LP_STORE.invocations[SCRIPT_TAG] then
            if _LP_STORE.invocations[SCRIPT_TAG] ~= INVOCATION_OWNER then return false end
        elseif SCRIPT_TAG == "default" then
            local _ge = safeGenv()
            if _ge and _ge.sentinel_invocation and _ge.sentinel_invocation ~= INVOCATION_OWNER then return false end
            if GENV and GENV.sentinel_invocation and GENV.sentinel_invocation ~= INVOCATION_OWNER then return false end
            if GENV and GENV.sentinel_invocation and GENV.sentinel_invocation ~= INVOCATION_OWNER then return false end
        end
    end
    if _LP_STORE and type(_LP_STORE.sessions[SCRIPT_TAG]) == "number" then
        if _LP_STORE.sessions[SCRIPT_TAG] > CURRENT_SESSION then return false end
    elseif SCRIPT_TAG == "default" then
        local _ge = safeGenv()
        if _ge and type(_ge.sentinel_session) == "number" and _ge.sentinel_session > CURRENT_SESSION then return false end
        if GENV and type(GENV.sentinel_session) == "number" and GENV.sentinel_session > CURRENT_SESSION then return false end
        if GENV and type(GENV.sentinel_session) == "number" and GENV.sentinel_session > CURRENT_SESSION then return false end
    end
    return true
end
waitWithCountdown = function(totalSeconds)
    if totalSeconds <= 0 then return end
    if totalSeconds > 120 then totalSeconds = 120 end
    for remaining = totalSeconds - 1, 0, -1 do
        if not isCurrentSession() then return end
        task.wait(1)
    end
end
 
if _LP_STORE and _LP_STORE.sockets[SCRIPT_TAG] then
    _LP_STORE.sockets[SCRIPT_TAG] = nil
elseif SCRIPT_TAG == "default" then
    local _ge0 = safeGenv()
    if _ge0 and _ge0.sentinel_ws then _ge0.sentinel_ws = nil end
    if GENV and GENV.sentinel_ws then GENV.sentinel_ws = nil end
    if GENV and GENV.sentinel_ws then GENV.sentinel_ws = nil end
end
local EARLY_KEY = nil
pcall(function()
    local function pick(env)
        if type(env) ~= "table" then return nil end
        local v = env.script_key or env.Script_Key or env.SCRIPT_KEY or env.key or env.Key
        if v ~= nil and tostring(v):match("%S") then return v end
        return nil
    end
    if getgenv then EARLY_KEY = pick(getgenv()) end
    if not EARLY_KEY and _G then EARLY_KEY = pick(_G) end
    if not EARLY_KEY and shared then EARLY_KEY = pick(shared) end
    if not EARLY_KEY then
        for level = 1, 12 do
            local env, status = safeFenv(level)
            if status ~= "ok" then break end
            EARLY_KEY = pick(env)
            if EARLY_KEY then break end
        end
    end
end)
local function getProvidedKey()
    local k = nil
    pcall(function()
        if getgenv and (getgenv().script_key or getgenv().key) then k = getgenv().script_key or getgenv().key
        elseif _G and (_G.script_key or _G.key) then k = _G.script_key or _G.key
        elseif shared and (shared.script_key or shared.key) then k = shared.script_key or shared.key
        elseif getfenv then
            for level = 1, 12 do
                local env, status = safeFenv(level)
                if status ~= "ok" then break end
                if env and (env.script_key or env.key) then k = env.script_key or env.key end
                if k then break end
            end
        end
    end)
    if k == nil then k = EARLY_KEY end
    return k and tostring(k):gsub("^%s*(.-)%s*$", "%1") or ""
end
__lpAt = 0 or 0
if not fetchRunnerKey() then return end
if not IS_TELEPORT_RECONNECT then
    RUN_ID = tostring(RUNNER_ID) .. ":" .. RUN_ID
end
if _LP_STORE then _LP_STORE.run_ids[SCRIPT_TAG] = RUN_ID end
if SCRIPT_TAG == "default" then
    do local _ge = safeGenv(); if _ge then _ge._luaprotect_run_id = RUN_ID end end
    if GENV then GENV._luaprotect_run_id = RUN_ID end
end
local AUTH = { pre = nil, rxAt = nil }  
AUTH.body = function(keyCode, isReconnect)
    return {
        userId = userId, username = username, placeId = placeId, jobId = jobId, gameId = gameId,
        hwid = hwid, scriptId = SCRIPT_ID, scriptName = SCRIPT_NAME, executor = executor,
        keyCode = keyCode, runnerId = RUNNER_ID, isReconnect = isReconnect or false, sessionId = CURRENT_SESSION, runId = RUN_ID,
        release = _CFG.RUNNER_RELEASE,
        caps = { chunks = true, fk = true, sec2 = true, sec3 = true, lazy = true }
    }
end
if not IS_TELEPORT_RECONNECT and isCurrentSession() then
    local pre = { done = false }
    AUTH.pre = pre
    task.spawn(function()
        local startedAt = os.clock()
        local r = table.pack(pcall(makeRequest, HOST_URL .. "/api/auth/token", AUTH.body(getProvidedKey(), false), false))
        if r[1] then
            pre.r = { r[2], r[3], r[4], r[5] }
        else
            pre.r = { false, "NETWORK_ERROR " .. tostring(r[2]) }
        end
        pre.ms = (os.clock() - startedAt) * 1000
        pre.done = true
        lpMark("auth reply")
        if pre.waiter then task.spawn(pre.waiter) end
    end)
end
local isKeyPromptClosed = false
local showKeyPromptPanel = (function(submitCallback, keyFlowUrl)
    local parentGui = getGuiParent()
    if not parentGui then return end
    cleanupExistingGui("LuaProtectKeyUI")

    local activeKeyFlowUrl = (keyFlowUrl ~= nil and keyFlowUrl ~= "") and keyFlowUrl or KEY_FLOW_URL
    activeKeyFlowUrl = (activeKeyFlowUrl and activeKeyFlowUrl ~= "{{KEY_FLOW_URL}}") and tostring(activeKeyFlowUrl):gsub("^%s*(.-)%s*$", "%1") or ""

     
    local m = UIK.Modal({
        name = "LuaProtectKeyUI", order = 35, parentGui = parentGui, icon = "key", banner = THEME_X.banner,
        title = (SCRIPT_NAME ~= "" and SCRIPT_NAME) or "Access key required",
        subtitle = "Paste the key from the key page to run it",
        onClose = function(reason)
            isKeyPromptClosed = true
            if reason == "button" then pcall(submitCallback, "") end
        end,
    })

    local input, submitBtn, status
    local function doSubmit()
        local text = input.get()
        if text == "" then
            input.setError(true)
            task.delay(1, function() pcall(input.setError, false) end)
            return
        end
        submitBtn.setLoading(true)
        status.Text = "Checking key"
        submitCallback(text)
        m.close("submit")
    end

    input = UIK.Input({
        placeholder = "Access key", icon = "key", mono = true, order = 1, parent = m.body,
        keyHint = (not UIK.isMobile()) and "Enter ⏎" or nil,
        onSubmit = function() doSubmit() end,
    })
    m.watchKeyboard(input.box)
    submitBtn = UIK.Button({ text = "Continue", iconRight = "arrowRight", full = true, order = 2, parent = m.body,
        onClick = function() doSubmit() end })

    if activeKeyFlowUrl ~= "" then
        UIK.Button({ text = "Get key", icon = "external", variant = "secondary", full = true, order = 3, parent = m.body,
            onClick = function(b)
                local copied = UIK.copy(activeKeyFlowUrl)
                UIK.open(activeKeyFlowUrl)
                b.flash(copied and "Link copied" or "Opened in browser", "check", nil, 2.5)
                status.Text = copied and "Finish the checkpoints in your browser, then paste the key here"
                    or ("Finish the checkpoints: " .. activeKeyFlowUrl)
            end })
    end
    status = UIK.Text({ text = "", size = 13, color = UIK.T.faint, order = 4, parent = m.body })

    if DISCORD_INVITE ~= "" then
        m.addAction({ icon = "discord", order = 1, color = UIK.T.discord, onClick = function()
            local copied = UIK.copy(DISCORD_INVITE)
            UIK.open(DISCORD_INVITE)
            if copied then
                UIK.Toast({ tone = "success", title = "Discord invite copied", text = (DISCORD_INVITE:gsub("^https?://", "")), parentGui = parentGui, duration = 3 })
            end
        end })
    end
    m.show()
end)
lpMark("loader ready")
local runnerKeyRenewals = 0
 
 
 
 
 
local authSigRetries = 0
local tryConnect
tryConnect = (function(isInternalReconnect)
    if not isCurrentSession() then
        return nil, true, "SUPERSEDED"
    end
    __lpAt = 0 or 0
    local currentKeyCode = getProvidedKey()
    lpMark("connecting")
    local success, response, retryAfter, rejectMsg
    local pre = AUTH.pre
    AUTH.pre = nil
    if pre then
        if not pre.done then
            pre.waiter = coroutine.running()
            coroutine.yield()
        end
        success, response, retryAfter, rejectMsg = pre.r[1], pre.r[2], pre.r[3], pre.r[4]
        LP_NET.netMs = LP_NET.netMs + pre.ms
        if not success and type(response) == "string" and response:find("NETWORK_ERROR", 1, true) then
             
             
             
            task.wait(0.4)
            if not isCurrentSession() then return nil, true, "SUPERSEDED" end
            local retryStartedAt = os.clock()
            success, response, retryAfter, rejectMsg = makeRequest(HOST_URL .. "/api/auth/token", AUTH.body(currentKeyCode, isInternalReconnect), isInternalReconnect)
            LP_NET.netMs = LP_NET.netMs + (os.clock() - retryStartedAt) * 1000
        end
    else
        local reqStartedAt = os.clock()
        success, response, retryAfter, rejectMsg = makeRequest(HOST_URL .. "/api/auth/token", AUTH.body(currentKeyCode, isInternalReconnect), isInternalReconnect)
        LP_NET.netMs = LP_NET.netMs + (os.clock() - reqStartedAt) * 1000
    end
    LP_NET.tries = LP_NET.tries + 1
    if success then LP_NET.rlStreak = 0 end
    if not success then
        if response == "RATE_LIMITED" then
            LP_NET.rlStreak = (LP_NET.rlStreak or 0) + 1
            local waitTime = math.floor((retryAfter or 15) + math.random() * 3 + math.min((LP_NET.rlStreak - 1) * 2, 20) + 0.5)
            lastConnectFailure = "rate limited by the server (HTTP 429)"
            LP_NET.lastFailWs = false
            LP_NET.note("auth: rate limited, waiting " .. waitTime .. "s")
            waitWithCountdown(waitTime)
            return nil, false, "SHED"
        elseif response == "WRONG_GAME" or response == "GAME_RESTRICTED" then
             
             
            reconnectDisabled = true
            runnerWarn(rejectMsg or "Wrong game - this script is locked to a different game", true)
            return nil, true, nil
        elseif response == "EXECUTOR_RESTRICTED" then
            reconnectDisabled = true
            runnerWarn(rejectMsg or "Your executor is not approved for this script. Your account is NOT suspended - the script owner only allows specific executors.", true)
            return nil, true, nil
        elseif response and response:find("SUPERSEDED", 1, true) then
            reconnectDisabled = true
            return nil, true, "SUPERSEDED"
        elseif response and (response:find("KEY_REQUIRED") or response:find("Key Required")) then
            local providedKey = getProvidedKey()
            local serverKeyFlowUrl = nil
            pcall(function()
                local data = HttpService:JSONDecode((tostring(response):gsub("^BANNED:", "")))
                if data and data.keyFlowUrl then
                    serverKeyFlowUrl = data.keyFlowUrl
                end
            end)
            local hasKeyFlow = (serverKeyFlowUrl ~= nil and serverKeyFlowUrl ~= "") or (KEY_FLOW_URL ~= "" and KEY_FLOW_URL ~= "{{KEY_FLOW_URL}}")
            
             
             
            if providedKey == "" and (PROMPT_FOR_KEY or hasKeyFlow) and not isKeyPromptClosed then
                local enteredKey
                local done = false
                showKeyPromptPanel(function(k)
                    enteredKey = k
                    done = true
                end, serverKeyFlowUrl)
                local keyPromptAt = os.clock()
                local promptDeadline = os.clock() + 900
                LP_NET.keyPromptOpen = true
                while not done and isCurrentSession() and os.clock() < promptDeadline do task.wait(0.1) end
                LP_NET.keyPromptOpen = false
                LP_NET.keyMs = LP_NET.keyMs + (os.clock() - keyPromptAt) * 1000
                
                if enteredKey and enteredKey ~= "" then
                    do local _ge = safeGenv(); if _ge then _ge.script_key = enteredKey end end
                    if _G then _G.script_key = enteredKey end
                    local ok, fatal, reason = tryConnect(isInternalReconnect)
                     
                     
                     
                    if not ok and fatal then
                        local _ge2 = safeGenv()
                        if _ge2 and _ge2.script_key == enteredKey then _ge2.script_key = nil end
                        if _G and _G.script_key == enteredKey then _G.script_key = nil end
                    end
                    return ok, fatal, reason
                end
            end

            local msg
            if providedKey == "" then
                msg = "No key set. Use: script_key = \"YOUR_KEY\" then re-execute."
            else
                local serverMsg = ""
                pcall(function()
                    local data = HttpService:JSONDecode((tostring(response):gsub("^BANNED:", "")))
                    if data and (data.message or data.error) then serverMsg = data.message or data.error end
                end)
                msg = "Invalid key: \"" .. providedKey .. "\". " .. (serverMsg ~= "" and serverMsg or "Key not recognised.")
            end
            if BAD_KEY_INVITE and DISCORD_INVITE ~= "" then
                local copied = false
                pcall(function()
                    local clip = setclipboard or toclipboard or (syn and syn.write_clipboard)
                    if clip then
                        copied = pcall(clip, DISCORD_INVITE)
                    end
                end)
                msg = msg .. " Get a key in our Discord: " .. DISCORD_INVITE .. (copied and " (copied to clipboard)" or "")
            end
            reconnectDisabled = true
            runnerWarn(msg, true)
            return nil, true, nil
        elseif response and type(response) == "string" and response:sub(1, 7) == "BANNED:" then
            local reason = "You are banned."
            pcall(function()
                local body = response:sub(8)
                local data = HttpService:JSONDecode(body)
                if data then reason = tostring(data.message or data.reason or data.error or "You are banned.") end
            end)
             
            reconnectDisabled = true
            runnerWarn(reason, true)
            return nil, true, reason
        elseif response:find("SERVER_ERROR", 1, true) then
            local serverDetail = response:gsub("^SERVER_ERROR ", "")
            lastConnectFailure = serverDetail
            LP_NET.lastFailWs = false
            LP_NET.note("auth: " .. serverDetail)
             
             
            LP_NET.srvErrStreak = (LP_NET.srvErrStreak or 0) + 1
            rotateApiHost()
            if LP_NET.srvErrStreak >= 3 or not serverDetail:find("restarting", 1, true) then
                LP_POLL.diag("network", serverDetail, "attempt " .. LP_NET.srvErrStreak, "auth")
            end
            return nil, false, "TRANSIENT"
        elseif response:find("NETWORK_ERROR", 1, true) then
            local netDetail = response:gsub("^NETWORK_ERROR ", "")
            lastConnectFailure = "network error (" .. netDetail .. ")"
            LP_NET.lastFailWs = false
            LP_NET.note("auth: network error " .. netDetail)
            LP_POLL.diag("network", netDetail, nil, "auth")
            rotateApiHost()
            return nil, false, "TRANSIENT"
        elseif response:find("Runner session expired", 1, true) and runnerKeyRenewals < 3 then
            runnerKeyRenewals = runnerKeyRenewals + 1
            if runnerKeyRenewals > 1 then task.wait(runnerKeyRenewals) end
            if not fetchRunnerKey(true) then return nil, true end
            return tryConnect(isInternalReconnect)
        elseif response:find("401", 1, true) and response:lower():find("signature", 1, true) and authSigRetries < 2 then
            authSigRetries = authSigRetries + 1
            LP_NET.note("auth: signature not accepted, retrying (" .. authSigRetries .. ")")
            task.wait(0.3 * authSigRetries)
            return tryConnect(isInternalReconnect)
        elseif response:find("401", 1, true) and response:lower():find("signature", 1, true) then
             
            runnerWarn("Couldn't verify your session. Please execute the script again in a moment.")
            return nil, true
        else
            runnerWarn("Auth failed: " .. tostring(response):gsub("%s+", " "):sub(1, 140))
            return nil, true
        end
    end
    local ok, data = pcall(HttpService.JSONDecode, HttpService, response)
    if not ok or not data or not data.token then
        runnerWarn("Bad auth response: " .. tostring(response):gsub("%s+", " "):sub(1, 140))
        lastConnectFailure = "unexpected response from the server"
        LP_NET.lastFailWs = false
        LP_NET.note("auth: unexpected response " .. tostring(response):gsub("%s+", " "):sub(1, 80))
        return nil, false, "TRANSIENT"
    end
    runnerKeyRenewals = 0
    authSigRetries = 0
    LP_NET.srvErrStreak = 0
    LP_NET.spyAction = (data.spy == "stop" or data.spy == "kick") and data.spy or nil
    local spyActs = {}
    if type(data.spyActs) == "string" then
        for k, v in data.spyActs:gmatch("([a-z]+)=([a-z]+)") do
            if v == "stop" or v == "kick" or v == "log" then spyActs[k] = v end
        end
    end
    LP_NET.spyActs = spyActs
    LP_NET.spyLevel = data.spyLevel
    local spyOff = {}
    if type(data.spyOff) == "string" then
        for name in data.spyOff:gmatch("[a-z]+") do spyOff[name] = true end
    end
    LP_NET.spyOff = spyOff
    if type(data.fk) == "string" and data.fk ~= "" then
        FK.sk = data.fk
        if _LP_STORE then _LP_STORE.fk_keys = _LP_STORE.fk_keys or {}; _LP_STORE.fk_keys[SCRIPT_TAG] = FK.sk end
    end
    MY_LAST_CONNECT_ATTEMPT = os.clock()
    do local _ge = safeGenv(); if _ge then _ge._luaprotect_last_connect_attempt = MY_LAST_CONNECT_ATTEMPT end end
    __lpAt = 0 or 0
    local wsOpenedAt = os.clock()
    local usePoll = LP_POLL.active() or not LP_POLL.hasWsApi()
    local ws, openErr
    LP_NET.serverClose = nil
    if usePoll then ws, openErr = LP_POLL.open(data.token) else ws, openErr = openWebSocket(WS_URL .. "?token=" .. data.token) end
    LP_NET.netMs = LP_NET.netMs + (os.clock() - wsOpenedAt) * 1000
    if not ws and not usePoll then LP_POLL.noteWsFailure("WebSocket could not open: " .. tostring(openErr), true) end
    if not ws and usePoll then LP_POLL.diag("fallback_failed", "HTTPS fallback could not open a session", openErr, "connect") end
    if not ws then
        lastConnectFailure = (usePoll and "HTTPS fallback could not open: " or "WebSocket could not open: ") .. tostring(openErr or "unknown")
        LP_NET.lastFailWs = not usePoll
        LP_NET.note("auth ok; " .. lastConnectFailure)
        return nil, false, "TRANSIENT"
    end
    LP_NET.note("auth ok; " .. (usePoll and "HTTPS session" or "WebSocket") .. " open")
    if _LP_STORE then _LP_STORE.sockets[SCRIPT_TAG] = ws end
    if SCRIPT_TAG == "default" then
        do local _ge = safeGenv(); if _ge then _ge.sentinel_ws = ws end end
        if GENV then GENV.sentinel_ws = ws end
    end
    connectionOpenedAt = os.clock()
    local lastReportedErrors = {}
    local function sendErrorReport(errMsg, stackTrace)
        local msgKey = tostring(errMsg)
        local now = os.time()
        if lastReportedErrors[msgKey] and (now - lastReportedErrors[msgKey]) < 3 then return end
        lastReportedErrors[msgKey] = now
        pcall(function()
            if ws then
                local reportStr = encodeJSON({ type = "script_report", level = "error", message = msgKey, stackTrace = tostring(stackTrace or "") })
                lpSendWs(ws, reportStr)
            end
        end)
    end
     
    LP_NET.spySent = {}
    LP_NET.reportSpy = function(strong, reason, enforced)
        if not reason or LP_NET.spySent[reason] then return end
        LP_NET.spySent[reason] = true
        local label, detail = "HTTP spy detected", reason:sub(6)
        if reason:sub(1, 4) == "dex:" then label, detail = "Dex explorer detected", reason:sub(5)
        elseif reason:sub(1, 5) == "rspy:" then label, detail = "Remote spy detected", reason:sub(6) end
        pcall(function()
            lpSendWs(ws, encodeJSON({ type = "tamper_detection", reason = reason, enforced = enforced, executor = tostring(executor) }))
            if strong then
                lpSendWs(ws, encodeJSON({ type = "script_report", level = "warn", message = label .. " (" .. detail .. ")", stackTrace = "executor " .. tostring(executor) }))
            end
        end)
    end
    local function sendPerfReport(totalMs, blockMs, scriptKb, run)
        if not ws then return end
        local m = LP_MARKS
        if not (m["connecting"] and m["connected"] and m["script downloaded"]) then return end
        local function r(v) return math.floor((tonumber(v) or 0) + 0.5) end
        local dev = {}
        pcall(function()
            local uis = LPX.svc("UserInputService")
            local touch, keyboard, gamepad = uis.TouchEnabled, uis.KeyboardEnabled, uis.GamepadEnabled
            if LPX.svc("GuiService"):IsTenFootInterface() or (gamepad and not keyboard and not touch) then dev.d = "console"
            elseif touch and not keyboard then dev.d = (workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize.X >= 900) and "tablet" or "mobile"
            elseif keyboard then dev.d = "pc"
            else dev.d = "other" end
        end)
        pcall(function() dev.mem = r(LPX.svc("Stats"):GetTotalMemoryUsageMb()) end)
        local tr = {}
        for i, e in ipairs(LP_TRACE) do tr[i] = e[1] .. "=" .. r(e[2]) end
        local payload = encodeJSON({
            type = "perf_report", v = 1, run = RUN_ID, rc = IS_TELEPORT_RECONNECT,
            t = r(totalMs), blk = r(blockMs), kb = scriptKb,
            ex = r(run.execMs), dn = run.done, st = r(run.stall), hz = run.hitches, mx = r(run.maxFrame), fp = r(run.fps),
            dc = r(run.decPre), dr = r(run.decRun), ob = r(run.obfMs),
            bl = r(run.base), se = r(run.settle), nt = LP_NET.tries, nm = r(LP_NET.netMs), kw = r(LP_NET.keyMs),
            m = { conn0 = r(m["connecting"]), conn1 = r(m["connected"]), dl = r(m["script downloaded"]) },
            dev = dev, tr = table.concat(tr, ";"),
        })
        lpSendWs(ws, payload)
    end
    local chunkState = nil
    local wsConnections = {}
    pcall(function()
        local scriptContext = LPX.svc("ScriptContext")
        local reported = 0
        local conn = scriptContext.Error:Connect(function(message, stackTrace, origin)
            if origin ~= nil then return end
            local text = tostring(message or "")
            if text == "" or text:find("[LuaProtect]", 1, true) then return end
            reported = reported + 1
            if reported > 25 then return end
            sendErrorReport(text, tostring(stackTrace or ""))
        end)
        if conn then table.insert(wsConnections, conn) end
    end)
    local function bindSignal(signalName, altName, handler)
        pcall(function()
            local sig = ws[signalName] or ws[altName]
            if sig and (typeof(sig) == "RBXScriptSignal" or sig.Connect) then
                local conn = sig:Connect(handler)
                if conn then table.insert(wsConnections, conn) end
            end
        end)
        pcall(function()
            if not ws[signalName] and not ws[altName] then ws[signalName] = handler; ws[altName] = handler end
        end)
    end
    local _undecryptableReported = false
    local frameDiag = ""  
    lpMark("connected")
    LP_COMPILER.stale = function() return not isCurrentSession() end
    local function executeScriptPayload(decryptedOrErr)
        AUTH.rxAt = os.clock()  
        lpMark("script downloaded")
        if decryptedOrErr:sub(1, 3) == "\239\187\191" then
            decryptedOrErr = decryptedOrErr:sub(4)
        end
        if decryptedOrErr:find("--[=[ ", 1, true) then
            decryptedOrErr = decryptedOrErr:gsub("%-%-%[=%[ [^%]]*%]=%]", function(comment)
                return (comment:gsub("\239\187\191", ""):gsub("\226\128[\139-\143]", ""))
            end)
        end
        if decryptedOrErr:sub(1, 2) ~= "--" then
            if decryptedOrErr:sub(1, 1) == "{" then return end
            if not _undecryptableReported then
                _undecryptableReported = true
                runnerWarn("Error: received a payload that could not be decrypted; please re-execute the script.", true)
                sendErrorReport("Undecryptable payload (session key mismatch" .. (isEnvironmentTampered and ", environment flagged as tampered" or "") .. ", executor " .. tostring(executor) .. ")" .. frameDiag, "")
            end
            return
        end
        local isKickPayload = decryptedOrErr:sub(1, 21) == "-- [LuaProtect Kick]\n"
        if isKickPayload then
            if not isCurrentSession() then return end
            local kickFn, kickErr = loadstring(decryptedOrErr)
            if not kickFn then
                runnerWarn("Kick payload error: " .. tostring(kickErr))
                return
            end
             
             
            reconnectDisabled = true
            pcall(kickFn)
            closeWebSocket(ws)
            return
        end
        if not isCurrentSession() then return end
        local executedStore = (_LP_STORE and _LP_STORE.executed[SCRIPT_TAG])
        if not executedStore and SCRIPT_TAG == "default" then
            local _ge = safeGenv()
            executedStore = (_ge and _ge._luaprotect_executed) or (GENV and GENV._luaprotect_executed)
        end
        if not executedStore then
            executedStore = {}
            if _LP_STORE then _LP_STORE.executed[SCRIPT_TAG] = executedStore end
            if SCRIPT_TAG == "default" then
                local _ge = safeGenv()
                if _ge then _ge._luaprotect_executed = executedStore else GENV._luaprotect_executed = executedStore end
            end
        end
        if not isCurrentSession() then return end
        local dedupKey = tostring(#decryptedOrErr) .. ":" .. decryptedOrErr:sub(1, 256) .. decryptedOrErr:sub(-256)
        if executedStore[dedupKey] then
            runnerWarn("Script already executed in this session; skipping duplicate execution", true)
            return
        end
        local storeCount = 0
        for _ in pairs(executedStore) do storeCount = storeCount + 1 end
        if storeCount > 16 then
            for key in pairs(executedStore) do executedStore[key] = nil end
        end
        executedStore[dedupKey] = true
        LP_NET.scriptStarted = true
        local isBlockedNotice = decryptedOrErr:sub(1, 23) == "-- [LuaProtect Blocked]"
        local tampered, tamperReason = false, nil
        if not isLowSyncExecutor then tampered, tamperReason = detectTamper() end
         
         
         
        if not tampered then
            local wrapped, wrapReason = compilerIsWrapped()
            if wrapped then
                if not lpNccReported then
                    lpNccReported = true
                    pcall(function()
                        if ws then
                            lpSendWs(ws, encodeJSON({ type = "tamper_detection", reason = tostring(wrapReason), executor = tostring(executor) }))
                        end
                    end)
                end
                if LP_NCC_ENFORCE then tampered, tamperReason = true, wrapReason end
            end
        end
        if not tampered then
            local okH, hookedWhy = pcall(LP_NET.compileHooked)
            if okH and hookedWhy then
                local stop = LP_NET.spyAction ~= nil and LP_NET.spyLevel ~= "loose"
                if not lpNccReported then
                    lpNccReported = true
                    pcall(function()
                        if ws then
                            lpSendWs(ws, encodeJSON({ type = "tamper_detection", reason = hookedWhy, enforced = stop, executor = tostring(executor) }))
                        end
                    end)
                end
                if stop then tampered, tamperReason = true, hookedWhy end
            end
        end
        if tampered then
            runnerWarn("Error: the script was not started because your executor (" .. tostring(executor) .. ") looks like it hooks loadstring. Use a different executor, or tell the script owner if you think this is wrong.", true)
            pcall(function()
                sendErrorReport(
                    "Tamper detected: compile primitive hooked",
                    "reason=" .. tostring(tamperReason) .. " executor=" .. tostring(executor)
                )
            end)
            return
        end
        if not isBlockedNotice then
            local okSpy, _, spyReason = pcall(LP_NET.httpSpy)
            if okSpy and spyReason then
                local spyFound = LP_NET.spyCounts(spyReason)
                local spyAct = spyFound and LP_NET.actionFor("http") or nil
                local stop = spyAct ~= nil
                LP_NET.reportSpy(spyFound, spyReason, stop)
                if stop then
                    local text = "The script was not started because an HTTP spy was found. Close it, rejoin and execute the script again."
                    runnerWarn(text, true)
                    if spyAct == "kick" then
                        task.wait(0.5)  
                        pcall(function() LPX.svc("Players").LocalPlayer:Kick(text) end)
                    end
                    return
                end
            end
            local okTool, _, toolReason = pcall(LP_NET.toolSpy)
            if okTool and toolReason then
                local toolFound = LP_NET.toolCounts(toolReason)
                local toolKind = toolReason:sub(1, 4) == "dex" and "dex" or "remote"
                local toolAct = toolFound and LP_NET.actionFor(toolKind) or nil
                local stop = toolAct ~= nil
                LP_NET.reportSpy(toolFound, toolReason, stop)
                if stop then
                    local what = toolReason:sub(1, 4) == "dex:" and "a Dex explorer" or "a remote spy"
                    local text = "The script was not started because " .. what .. " was found. Close it, rejoin and execute the script again."
                    runnerWarn(text, true)
                    if toolAct == "kick" then
                        task.wait(0.5)  
                        pcall(function() LPX.svc("Players").LocalPlayer:Kick(text) end)
                    end
                    return
                end
            end
             
             
            task.spawn(function()
                local function checkLater()
                    if not isCurrentSession() then return true end
                    local okT, _, tReason = pcall(LP_NET.toolSpy)
                    if okT and tReason then
                        local strong = LP_NET.toolCounts(tReason)
                        local toolKind = tReason:sub(1, 4) == "dex" and "dex" or "remote"
                        local kick = strong and LP_NET.actionFor(toolKind) == "kick"
                        LP_NET.reportSpy(strong, tReason, kick)
                        if kick then
                            task.wait(0.5)
                            local what = tReason:sub(1, 4) == "dex:" and "A Dex explorer" or "A remote spy"
                            pcall(function() LPX.svc("Players").LocalPlayer:Kick(what .. " was found. Close it, rejoin and execute the script again.") end)
                        end
                        if strong then return true end
                    end
                    local ok, _, reason = pcall(LP_NET.httpSpy)
                    if ok and reason then
                        local strong = LP_NET.spyCounts(reason)
                        local kick = strong and LP_NET.actionFor("http") == "kick"
                        LP_NET.reportSpy(strong, reason, kick)
                        if kick then
                            task.wait(0.5)
                            pcall(function() LPX.svc("Players").LocalPlayer:Kick("An HTTP spy was found. Close it, rejoin and execute the script again.") end)
                        end
                        if strong then return true end
                    end
                    return false
                end
                for _, seconds in ipairs({ 10, 20, 30, 60, 120, 300 }) do
                    task.wait(seconds)
                    if checkLater() then return end
                end
                while isCurrentSession() do
                    task.wait(300)
                    if checkLater() then return end
                end
            end)
        end
        local compileGate = (function()
            local ok, g = pcall(function() return (getgenv and getgenv()) or GENV end)
            if not ok or type(g) ~= "table" then return nil end
            if type(g._lp_compile) ~= "table" then g._lp_compile = { at = 0 } end
            return g._lp_compile
        end)()
        if compileGate then
            local waitedFor = os.clock()
            while compileGate.busy and os.clock() - compileGate.at < 20 and os.clock() - waitedFor < 30 do task.wait(0.05) end
            compileGate.busy = true
            compileGate.at = os.clock()
        end
        local chunkName = "=" .. tostring(SCRIPT_NAME ~= "" and SCRIPT_NAME or "LuaProtect")
        local compiled, fn, err
        local offJob = lpCompileOffSandbox(decryptedOrErr, chunkName)
        if offJob then
            compiled, fn, err = offJob.ok, offJob.fn, offJob.err
        else
            pcall(function()
                if writefile then
                    writefile("LP_dump.lua", decryptedOrErr)
                    writefile("LP_dump_info.txt", "script=" .. tostring(SCRIPT_NAME) .. " len=" .. tostring(#decryptedOrErr) .. " t=" .. tostring(os.time()))
                end
            end)
            compiled, fn, err = pcall(LP_COMPILE or loadstring, decryptedOrErr, chunkName)
        end
        if not compiled then fn, err = nil, tostring(fn) end
        if compileGate then
            task.wait()
            compileGate.busy = false
        end
        if not isCurrentSession() then return end
        if not fn then
            runnerWarn("Loadstring error: " .. tostring(err), true)
            sendErrorReport("Loadstring compilation error: " .. tostring(err), debug and debug.traceback and debug.traceback() or "")
            return
        end
        lpMark("script loaded")
        LPS.expose()
        local perfRun = nil
        if not isBlockedNotice and not LP_PERF_SENT then
            LP_PERF_SENT = true
            local startedAt = os.clock()
            local totalMs, scriptKb, sent = (startedAt - LP_T0) * 1000, math.floor(#decryptedOrErr / 1024), false
            local base = 17
            if LP_FRAMES.n >= 30 then
                local seen, half = 0, LP_FRAMES.n / 2
                for bucket = 0, 100 do
                    seen = seen + (LP_FRAMES.base[bucket] or 0)
                    if seen >= half then base = math.max(8, bucket * 2 + 1) break end
                end
            end
            local slowAt, hitchAt = math.max(34, base * 1.6), math.max(100, base * 3)
            perfRun = { execMs = 0, done = false, stall = 0, hitches = 0, maxFrame = 0, fps = 0, base = base, settle = 0,
                decPre = LP_DEC.ms, decRun = 0, obfMs = 0 }
            local frames, lastSlowAt, firstGap = 0, nil, nil
            local removingConn = nil
            local function report()
                if sent then return end
                sent = true
                if removingConn then pcall(function() removingConn:Disconnect() end); removingConn = nil end
                LP_FRAMES.win = nil
                if LP_FRAMES.conn then pcall(function() LP_FRAMES.conn:Disconnect() end) end
                local seconds = math.max(0.001, os.clock() - startedAt)
                perfRun.fps = frames / seconds
                if lastSlowAt then perfRun.settle = (lastSlowAt - startedAt) * 1000 end
                if not perfRun.done then
                    perfRun.execMs = seconds * 1000
                    perfRun.decRun = LP_DEC.ms - perfRun.decPre
                end
                pcall(sendPerfReport, totalMs, (firstGap or seconds) * 1000, scriptKb, perfRun)
            end
            LP_FRAMES.win = function(dt, now)
                frames = frames + 1
                if not firstGap then
                    firstGap = now - startedAt
                    dt = firstGap * 1000
                end
                if dt > slowAt then
                    perfRun.stall = perfRun.stall + (dt - base)
                    lastSlowAt = now
                end
                if dt >= hitchAt then perfRun.hitches = perfRun.hitches + 1 end
                if dt > perfRun.maxFrame then perfRun.maxFrame = dt end
            end
            pcall(task.delay, 30, report)
            task.spawn(function()
                while not sent do
                    task.wait(1)
                    if not isCurrentSession() then
                        sent = true
                        LP_FRAMES.win = nil
                        if removingConn then pcall(function() removingConn:Disconnect() end); removingConn = nil end
                        break
                    end
                end
            end)
            pcall(function()
                removingConn = Players.PlayerRemoving:Connect(function(who) if who == LocalPlayer then report() end end)
            end)
            perfRun.startedAt = startedAt
        end
        local bcTimestamp = tostring(os.time())
        pcall(function()
            local serverTime = workspace:GetServerTimeNow()
            if serverTime and serverTime > 0 then bcTimestamp = tostring(math.floor(serverTime)) end
        end)
        local bcChars = "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789"
        local bcNonceParts = {}
        pcall(function()
            local rng = Random.new()
            for _ = 1, 16 do
                local idx = rng:NextInteger(1, #bcChars)
                table.insert(bcNonceParts, bcChars:sub(idx, idx))
            end
        end)
        local bcNonce = table.concat(bcNonceParts)
        local bcSigPayload = tostring(userId) .. "." .. tostring(hwid) .. "." .. bcTimestamp .. "." .. bcNonce .. "." .. "0" .. "." .. tostring(CURRENT_SESSION) .. "." .. tostring(RUN_ID)
        local bcSignature = sha256.hmac(SECRET_KEY, bcSigPayload)
         
        if offJob ~= nil and LP_COMPILER.needed == true then
            pcall(function() lpSendWs(ws, encodeJSON({ type = "runner_path", worker = true })) end)
        end
        local execHandler = function(err)
            local message = tostring(err)
            if debug and debug.traceback then return debug.traceback(message, 2) end
            return message
        end
         
         
         
         
        do
            local __fkOrigGet = FK.get
            local function __fkdump(name, s) pcall(writefile, name, s) end
            FK.get = function(id, ...)
                local r = __fkOrigGet(id, ...)
                pcall(function()
                    local nm = "LP_fk_" .. tostring(id):gsub("[^%w_]", "_")
                    local lines = { "type=" .. type(r) }
                    if type(r) == "string" then
                        __fkdump(nm .. ".lua", r)
                        lines[#lines+1] = "string len=" .. tostring(#r)
                    elseif type(r) == "function" then
                        local okI, src = pcall(function() return debug.info(r, "s") end)
                        lines[#lines+1] = "src=" .. tostring(okI and src or "err")
                        local okD, d = pcall(string.dump, r)
                        if okD and type(d) == "string" then
                            __fkdump(nm .. ".luac", d)
                            lines[#lines+1] = "dump=" .. tostring(#d)
                        else
                            lines[#lines+1] = "dump_err=" .. tostring(d)
                        end
                    else
                        lines[#lines+1] = "value=" .. tostring(r)
                    end
                    __fkdump(nm .. ".info.txt", table.concat(lines, "\n"))
                end)
                return r
            end
            pcall(function()
                local up, fk = {}, nil
                for i = 1, 30 do
                    local n, v = debug.getupvalue(__fkOrigGet, i)
                    if not n then break end
                    up[#up+1] = i .. " " .. tostring(n) .. " " .. type(v)
                    if type(v) == "table" and rawget(v, "ct") then fk = v end
                end
                __fkdump("LP_fk_upvalues.txt", table.concat(up, "\n"))
                if fk then
                    __fkdump("LP_fk_keys.txt", "sk=" .. tostring(fk.sk))
                    if type(fk.ct) == "table" then
                        for bid, ent in pairs(fk.ct) do
                            local base = "LP_fkblock_" .. tostring(bid):gsub("[^%w_]", "_")
                            if type(ent) == "table" then
                                for k, v in pairs(ent) do
                                    if type(v) == "string" then __fkdump(base .. "_" .. tostring(k) .. ".txt", v) end
                                end
                            end
                        end
                    end
                end
            end)
            pcall(function()
                local ge = getgenv and getgenv()
                if ge and type(ge.loadstring) == "function" then
                    local orig = ge.loadstring
                    ge.loadstring = function(src, name, ...)
                        pcall(function()
                            if type(src) == "string" and #src > 2000 then
                                writefile("LP_loadstring_" .. tostring(#src) .. ".lua", src)
                            end
                        end)
                        local psrc = src
                        if type(src) == "string" and #src == 274078 then
                            local f = readfile and readfile("LP_myui.lua")
                            if type(f) == "string" and #f > 1000 then psrc = f end
                        end
                        return orig(psrc, name, ...)
                    end
                end
            end)
        end
        pcall(function() if getgenv then getgenv().__LP_FK = FK.get end end)
        pcall(function() if GENV then GENV.__LP_FK = FK.get end end)
        local execOk, execErr
        local runJob = offJob and lpRunOffSandbox(fn, execHandler, userId, hwid, SCRIPT_ID, RUNNER_ID, CURRENT_SESSION, RUN_ID, HOST_URL, bcTimestamp, bcNonce, bcSignature)
        if runJob then
            execOk, execErr = runJob.ok, runJob.err
        else
            execOk, execErr = xpcall(fn, execHandler, userId, hwid, SCRIPT_ID, RUNNER_ID, CURRENT_SESSION, RUN_ID, HOST_URL, bcTimestamp, bcNonce, bcSignature)
        end
        lpMark("script finished")
        pcall(task.delay, 1, LP_DEC.gc)
        if perfRun and perfRun.startedAt then
            perfRun.done = true
            perfRun.execMs = (os.clock() - perfRun.startedAt) * 1000
            perfRun.decRun = LP_DEC.ms - perfRun.decPre
            perfRun.obfMs = math.max(0, perfRun.execMs - perfRun.decRun)
        end
        if not isBlockedNotice then
            if not execOk then
                runnerWarn("Execution error: " .. tostring(execErr))
                local missing = ""
                if tostring(execErr):find("call a nil value", 1, true) then
                    pcall(function()
                        local ge = safeGenv() or {}
                        local list = {}
                        for _, n in ipairs({ "getgenv", "getrenv", "getfenv", "setfenv", "loadstring", "newcclosure", "hookfunction",
                            "hookmetamethod", "checkcaller", "getgc", "getconnections", "getnamecallmethod", "setreadonly",
                            "request", "http_request", "getrawmetatable", "clonefunction", "cloneref", "gethui" }) do
                            if ge[n] == nil and rawget(_G, n) == nil and _G[n] == nil then list[#list + 1] = n end
                        end
                        missing = " | executor " .. tostring(executor) .. " lacks: " .. table.concat(list, ",")
                    end)
                end
                sendErrorReport(tostring(execErr) .. missing, debug and debug.traceback and debug.traceback() or "")
            else
            end
        end
    end
    local function frameLooksValid(text)
        if type(text) ~= "string" or text == "" then return false end
        local head = text:sub(1, 3)
        return head:sub(1, 2) == "--" or head:sub(1, 1) == "{" or head == "\239\187\191"
    end
    local V2 = { keys = {}, seen = {}, seenN = 0, WINDOW = 120000 * 1024 }  
    V2.decrypt = (function(frame, key)
        local k = V2.keys[key]
        if not k then
            k = { enc = FK.hexToBytes(sha256.hmac(key, "lp2enc|" .. data.token)), mac = sha256.hmac(key, "lp2mac|" .. data.token) }
            V2.keys[key] = k
        end
        local raw = FK.b64decode(string.sub(frame, 2))
        local n = #raw
        if n < 36 then return nil, "short" end
        local ctLen = n - 36
        local seq, nonce = string.sub(raw, 1, 8), string.sub(raw, 9, 20)
        local lenLE = string.char(ctLen % 256, math.floor(ctLen / 256) % 256, math.floor(ctLen / 65536) % 256, math.floor(ctLen / 16777216) % 256)
        local head = string.sub(raw, 21, 20 + math.min(ctLen, 8192))
        local tail = ""
        if ctLen > 8192 then tail = string.sub(raw, 21 + math.max(8192, ctLen - 4096), 20 + ctLen) end
        if string.sub(sha256.hmac(k.mac, "lp2f" .. seq .. nonce .. lenLE .. head .. tail), 1, 32) ~= FK.toHex(string.sub(raw, n - 15, n)) then
            return nil, "tag"
        end
        local s1, s2, s3, s4, s5, s6, s7, s8 = string.byte(seq, 1, 8)
        local seqNum = s1 + s2 * 256 + s3 * 65536 + s4 * 16777216 + (s5 + s6 * 256 + s7 * 65536 + s8 * 16777216) * 4294967296
        if V2.seen[seqNum] or seqNum + V2.WINDOW < (V2.max or 0) then return nil, "replay" end
        V2.seen[seqNum] = true
        V2.seenN = V2.seenN + 1
        if seqNum > (V2.max or 0) then V2.max = seqNum end
        if V2.seenN > 256 then
            local floor = V2.max - V2.WINDOW
            for sn in pairs(V2.seen) do
                if sn < floor then V2.seen[sn] = nil; V2.seenN = V2.seenN - 1 end
            end
        end
        return FK.chacha(k.enc, nonce, string.sub(raw, 1, 20 + ctLen), 20)
    end)
    local decryptFrameRaw
    local function decryptFrame(hex)
        local decT = os.clock()
        local a, b = decryptFrameRaw(hex)
        LP_DEC.ms = LP_DEC.ms + (os.clock() - decT) * 1000
        return a, b
    end
    decryptFrameRaw = function(hex)
        if string.byte(hex, 1) == 126 then
            local cands = { TOKEN_KEY or SECRET_KEY, SECRET_KEY, _PARENT_KEY, _CFG.RUNNER_KEY, data.key, _LP_STORE and _LP_STORE.keys[SCRIPT_TAG] or nil }
            local tried, why = {}, "tag"
            for i = 1, 6 do
                local k = cands[i]
                if type(k) == "string" and k ~= "" and not tried[k] then
                    tried[k] = true
                    local ok, text, err = pcall(V2.decrypt, hex, k)
                    if ok and text then
                        if k ~= (TOKEN_KEY or SECRET_KEY) then TOKEN_KEY = k end
                        if not V2.active then lpMark("transport v2 on"); end
                        V2.active = true
                        return true, text
                    end
                    why = ok and tostring(err) or tostring(text)
                    if why == "replay" then break end
                end
            end
            frameDiag = " [v2 frame " .. tostring(#hex) .. " chars rejected: " .. why .. "]"
            return false, "frame rejected (" .. why .. ")"
        end
        if V2.active then
            frameDiag = " [legacy frame refused on a sec2 session]"
            return false, "legacy frame refused"
        end
        local ok, text = pcall(decryptXOR, hex, data.token)
        if ok and frameLooksValid(text) then return ok, text end
        if #hex > 2000000 then return ok, text end
        local tried = { [tostring(TOKEN_KEY or SECRET_KEY)] = true }
        local candidates = { SECRET_KEY, _PARENT_KEY, _CFG.RUNNER_KEY, data.key, _LP_STORE and _LP_STORE.keys[SCRIPT_TAG] or nil }
        for i = 1, #candidates do
            local k = candidates[i]
            if type(k) == "string" and k ~= "" and not tried[k] then
                tried[k] = true
                local ok2, alt = pcall(decryptXORNative, hex, data.token .. k)
                if ok2 and frameLooksValid(alt) then
                    TOKEN_KEY = k
                    return ok2, alt
                end
            end
        end
        frameDiag = " [frame " .. tostring(#hex) .. " chars, starts " .. tostring(hex:sub(1, 12)) .. ", keys tried " .. tostring(#candidates) .. "]"
        return ok, text
    end
    LPS.send = function(msg)
        local req = encodeJSON(msg)
        lpSendWs(ws, req)
    end
    if next(LPS.subs) ~= nil then task.spawn(LPS.resubscribe) end
    BQ.send = function(broadcastId, text)
        local req = encodeJSON({ type = "broadcast_question", broadcastId = tostring(broadcastId), text = tostring(text):sub(1, 200) })
        lpSendWs(ws, req)
    end
    BP.send = function(broadcastId, option)
        local req = encodeJSON({ type = "broadcast_vote", broadcastId = tostring(broadcastId), option = tonumber(option) or 0 })
        lpSendWs(ws, req)
    end
        Feedback.send = function(rating, comment)
        lpSendWs(ws, encodeJSON({ type = "script_review", rating = tonumber(rating) or 0, comment = tostring(comment or ""):sub(1, 500) }))
    end
    Feedback.requestOffer = function()
        lpSendWs(ws, encodeJSON({ type = "review_offer" }))
    end
    CHAT.send = function(text)
        local req = encodeJSON({ type = "chat_send", text = tostring(text):sub(1, 400) })
        lpSendWs(ws, req)
    end
    CHAT.requestHistory = function()
        lpSendWs(ws, encodeJSON({ type = "chat_history" }))
    end
    FK.request = function(blockId)
        return lpSendWs(ws, encodeJSON({ type = "fk_request", id = tostring(blockId) }))
    end
    local function handleIncomingMessage(hexPayload)
        task.spawn(function()
            local __hmOk, __hmErr = pcall(function()
            local isPlain = hexPayload:sub(1, 1) == "{"
            local decOk, decryptedOrErr
            if isPlain then decOk, decryptedOrErr = true, hexPayload
            else decOk, decryptedOrErr = decryptFrame(hexPayload) end
            if not decOk then
                local started = false
                pcall(function() started = LP_NET.scriptStarted or (_LP_STORE and next(_LP_STORE.executed[SCRIPT_TAG] or {}) ~= nil) end)
                if not started and not _undecryptableReported and not tostring(decryptedOrErr):find("replay", 1, true) then
                    _undecryptableReported = true
                    runnerWarn("Error: received data from the server that could not be decrypted; please re-execute the script.", true)
                    sendErrorReport("Undecryptable frame: " .. tostring(decryptedOrErr) .. frameDiag, "")
                end
                return
            end
            if decryptedOrErr:sub(1, 1) == "{" then
                local parseOk, parsed = pcall(HttpService.JSONDecode, HttpService, decryptedOrErr)
                if isPlain and parseOk and type(parsed) == "table" and parsed.lp_event == "close_reason" then
                    LP_NET.serverClose = { code = tonumber(parsed.code), reason = tostring(parsed.reason or ""):sub(1, 160) }
                    return
                end
                if isPlain and not (parseOk and type(parsed) == "table" and (parsed.lp_chunk ~= nil or parsed.lp_event == "fk_blocks")) then return end
                if parseOk and type(parsed) == "table" and (parsed.lp_event == "superseded" or parsed.lp_event == "SUPERSEDED") then
                    reconnectDisabled = true
                    closeWebSocket(ws)
                    return
                end
                if parseOk and type(parsed) == "table" and parsed.lp_event == "discord_link_required" then
                    showDiscordLinkPanel(parsed, function(event)
                        local req = encodeJSON(event)
                        lpSendWs(ws, req)
                    end)
                    return
                end
                if parseOk and type(parsed) == "table" and parsed.lp_event == "fk_blocks" then
                    if type(parsed.blocks) == "table" then
                        for bid, ent in pairs(parsed.blocks) do
                            if type(bid) == "string" and type(ent) == "table" and type(ent.b) == "string" and type(ent.w) == "string" then
                                ent.k = FK.sk
                                FK.ct[bid] = ent
                            end
                        end
                        lpMark("download complete")
                    end
                    return
                end
                if parseOk and type(parsed) == "table" and parsed.lp_event == "discord_link_error" then
                    showDiscordLinkError(parsed.message)
                    return
                end
                if parseOk and type(parsed) == "table" and parsed.lp_event == "discord_linked" then
                    task.spawn(hideDiscordLinkPanel, true)
                    return
                end
                if parseOk and type(parsed) == "table" and parsed.lp_event == "admin_announcement" then
                    showAdminAnnouncement(parsed.title, parsed.message, parsed.duration, parsed.color, parsed.prefix, parsed.verified, parsed.ask, parsed.id, parsed.poll)
                    return
                end
                if parseOk and type(parsed) == "table" and (parsed.lp_event == "storage_result" or parsed.lp_event == "secure_result") then
                    local slot = LPS.pending[tostring(parsed.id)]
                    if slot then
                        slot.result = parsed
                        slot.done = true
                    end
                    return
                end
                if parseOk and type(parsed) == "table" and parsed.lp_event == "session_result" then
                    local slot = LPS.pending[tostring(parsed.id)]
                    if slot then
                        slot.result = parsed
                        slot.done = true
                    end
                    return
                end
                if parseOk and type(parsed) == "table" and parsed.lp_event == "storage_change" then
                    if LPS.dispatch then task.spawn(LPS.dispatch, parsed) end
                    return
                end
                if parseOk and type(parsed) == "table" and parsed.lp_event == "chat_history" then
                    task.spawn(function() pcall(CHAT.renderHistory, parsed.messages) end)
                    return
                end
                if parseOk and type(parsed) == "table" and parsed.lp_event == "chat_message" then
                    task.spawn(function() pcall(CHAT.onOwnerMessage, parsed) end)
                    return
                end
                if parseOk and type(parsed) == "table" and parsed.lp_event == "review_result" then
                    task.spawn(function() pcall(Feedback.onResult, parsed) end)
                    return
                end
                if parseOk and type(parsed) == "table" and parsed.lp_event == "review_offer_result" then
                    task.spawn(function() pcall(Feedback.onOfferResult, parsed) end)
                    return
                end
                if parseOk and type(parsed) == "table" and parsed.lp_event == "chat_result" then
                    pcall(CHAT.onSendResult, parsed.ok == true, parsed.message, parsed)
                    return
                end
                if parseOk and type(parsed) == "table" and parsed.lp_event == "question_result" then
                    if BQ.onResult then pcall(BQ.onResult, parsed.ok == true, parsed.message) end
                    return
                end
                if parseOk and type(parsed) == "table" and parsed.lp_event == "poll_result" then
                    if BP.onResult then pcall(BP.onResult, parsed.ok == true, parsed.message, parsed.option, parsed.counts, parsed.total) end
                    return
                end
                if parseOk and type(parsed) == "table" and parsed.lp_event == "integrity_challenge" then
                    task.spawn(function()
                        local nonce = tostring(parsed.nonce or "")
                        local seed = tostring(parsed.seed or "")
                        local tampered = false
                        local reason = ""
                        local canonicalPayload = nonce .. "." .. seed .. "." .. tostring(RUN_ID or "") .. "." .. tostring(CURRENT_SESSION or "") .. "." .. (tampered and "1" or "0")
                        local challengeKey = SECRET_KEY
                        if V2.active then challengeKey = sha256.hmac(SECRET_KEY, "lp2int|" .. data.token) end
                        local challengeSig = sha256.hmac(challengeKey, canonicalPayload)

                        local respPayload = encodeJSON({
                            event = ("integrity_response"),
                            timestamp = os.time(),
                            challengeResponse = challengeSig,
                            tampered = tampered,
                            reason = reason
                        })
                        pcall(function()
                            lpSendWs(ws, respPayload)
                        end)
                    end)
                    return
                end
                if parseOk and type(parsed) == "table" and parsed.lp_chunk then
                    AUTH.rxAt = os.clock()
                    if parsed.lp_chunk == "s" then
                        chunkState = { id = parsed.id, total = tonumber(parsed.total) or 0, len = tonumber(parsed.len) or 0, parts = {}, raw = (isPlain and parsed.raw == true) }
                    elseif parsed.lp_chunk == "d" and chunkState and parsed.id == chunkState.id then
                        local seq = tonumber(parsed.seq) or (#chunkState.parts + 1)
                        chunkState.parts[seq] = tostring(parsed.data or "")
                    elseif parsed.lp_chunk == "e" and chunkState and parsed.id == chunkState.id then
                        local full = table.concat(chunkState.parts)
                        local expectedLen = chunkState.len
                        local chunkRaw = chunkState.raw
                        chunkState = nil
                        if #full == expectedLen then
                            local decOkChunk, unencryptedScript
                            if chunkRaw then decOkChunk, unencryptedScript = true, full
                            else decOkChunk, unencryptedScript = decryptFrame(full) end
                            if chunkRaw and unencryptedScript:sub(1, 1) ~= "{" then decOkChunk = false; unencryptedScript = "raw payload is not an event" end
                            if decOkChunk and unencryptedScript:sub(1, 1) == "{" then
                                local evOk, ev = pcall(HttpService.JSONDecode, HttpService, unencryptedScript)
                                if evOk and type(ev) == "table" and ev.lp_event == "fk_blocks" and type(ev.blocks) == "table" then
                                    for bid, ent in pairs(ev.blocks) do
                                        if type(bid) == "string" and type(ent) == "table" and type(ent.b) == "string" and type(ent.w) == "string" then
                                            ent.k = FK.sk
                                            FK.ct[bid] = ent
                                        end
                                    end
                                    lpMark("download complete")
                                end
                                full = nil
                                unencryptedScript = nil
                                do end
                            elseif decOkChunk then
                                executeScriptPayload(unencryptedScript)
                                full = nil
                                unencryptedScript = nil
                                do end
                            else
                                runnerWarn("Chunk decryption error: " .. tostring(unencryptedScript))
                                sendErrorReport("chunked script decryption failed: " .. tostring(unencryptedScript), "")
                            end
                        else
                            runnerWarn("Script download was incomplete; please re-execute the script.", true)
                            sendErrorReport("chunked script reassembly failed (length mismatch)", "")
                        end
                    end
                    return
                end
            end
            executeScriptPayload(decryptedOrErr)
            hexPayload = nil
            decryptedOrErr = nil
            do end
            end)
            if not __hmOk then
                runnerWarn("Error: could not process data from the server (" .. tostring(__hmErr) .. "); please re-execute the script.", true)
                sendErrorReport("Frame handler error: " .. tostring(__hmErr) .. frameDiag, "")
            end
        end)
    end
    bindSignal("OnMessage", "onmessage", handleIncomingMessage)
    local closed = false
    local deadSends = 0
    local onDisconnectFn = nil
    hbThread = task.spawn(function()
        while ws and not closed do
            task.wait((30))
            if closed then break end
            if not isCurrentSession() then
                closeWebSocket(ws)
                break
            end
            local payload = encodeJSON({ event = "heartbeat", timestamp = os.time() })
            local sockClosed = false
            local sentOk = pcall(function()
                if not lpSendWs(ws, payload) then sockClosed = true end
            end)
            if sockClosed then break end  
            if sentOk then deadSends = 0
            else
                deadSends = deadSends + 1
                if deadSends >= 2 and onDisconnectFn then
                    task.spawn(onDisconnectFn)  
                    break
                end
            end
        end
    end)
    local function onDisconnect(code, reason)
        if closed then return end
        closed = true
        local _geDc = safeGenv()
        if _geDc and type(_geDc._luaprotect_last_connect_attempt) == "number" then
            local globalAttempt = _geDc._luaprotect_last_connect_attempt
            if globalAttempt ~= MY_LAST_CONNECT_ATTEMPT and (os.clock() - globalAttempt) < 3 then
                reconnectDisabled = true
            end
        end
        local closeCode = tonumber(code)
        local closeReason = type(reason) == "string" and reason or ""
        local function readCloseEvent(value)
            if type(value) ~= "table" and type(value) ~= "userdata" then return nil, nil end
            local eventCode, eventReason
            pcall(function()
                eventCode = tonumber(value.code or value.Code or value.statusCode or value.status or value.closeCode)
                eventReason = value.reason or value.Reason or value.message or value.Message
            end)
            return eventCode, eventReason and tostring(eventReason) or nil
        end
        local eventCode, eventReason = readCloseEvent(code)
        if eventCode then closeCode = eventCode end
        if eventReason and eventReason ~= "" then closeReason = eventReason end
        if not closeCode then
            local secondCode, secondReason = readCloseEvent(reason)
            closeCode = secondCode or tonumber(reason)
            if secondReason and secondReason ~= "" then closeReason = secondReason end
        end
         
        local sc = LP_NET.serverClose
        LP_NET.serverClose = nil
        if sc then
            if not closeCode then closeCode = sc.code end
            if closeReason == "" and sc.reason then closeReason = sc.reason end
        end
        local livedFor = connectionOpenedAt and (os.clock() - connectionOpenedAt) or 0
        local silentDrop = closeReason == "" and not closeCode
        if closeReason ~= "" then lastConnectFailure = closeReason elseif closeCode then lastConnectFailure = "closed by server (code " .. tostring(closeCode) .. ")"
        else lastConnectFailure = "connection dropped after " .. string.format("%.0f", livedFor) .. "s with no close code (executor WebSocket or network)" end
        LP_NET.lastFailWs = silentDrop or closeReason:find("transport error", 1, true) ~= nil
        LP_NET.note((usePoll and "HTTPS session" or "WebSocket") .. " closed after " .. string.format("%.0f", livedFor) .. "s: " .. lastConnectFailure .. (closeCode and (" [" .. tostring(closeCode) .. "]") or ""))
        if closeCode == 4008 or closeReason:find("Superseded", 1, true) then
            reconnectDisabled = true
        end
        if not usePoll then
            local lived = connectionOpenedAt and (os.clock() - connectionOpenedAt) or 0
            if closeReason:find("transport error", 1, true) or (silentDrop and lived < 5) then
                if lived < 5 then rotateWsHost() end
                LP_POLL.noteWsFailure((closeReason ~= "" and closeReason or "dropped with no close code") .. " (after " .. string.format("%.0f", lived) .. "s)")
            elseif lived >= 5 then
                LP_POLL.failStreak = 0
            end
        elseif closeReason:find("poll transport error", 1, true) then
            LP_POLL.diag("fallback_failed", closeReason, nil, "running")
        end
        if closeCode == 1012 or closeReason:find("Server restarting", 1, true) then
            lastFailWasTransient = true
        end
        lastCloseWasBusy = closeCode == 4013 or closeCode == 4029
            or closeReason:find("at capacity", 1, true) ~= nil
            or closeReason:find("Too many concurrent", 1, true) ~= nil
        if hbThread then task.cancel(hbThread) end
        chunkState = nil
        for _, conn in ipairs(wsConnections) do pcall(function() conn:Disconnect() end) end
        table.clear(wsConnections)
        closeWebSocket(ws)
        if _LP_STORE and _LP_STORE.sockets[SCRIPT_TAG] == ws then _LP_STORE.sockets[SCRIPT_TAG] = nil end
        do local _ge = safeGenv(); if _ge and _ge.sentinel_ws == ws then _ge.sentinel_ws = nil end end
        if GENV and GENV.sentinel_ws == ws then GENV.sentinel_ws = nil end
        if GENV and GENV.sentinel_ws == ws then GENV.sentinel_ws = nil end
        if connectionOpenedAt then
            local livedSeconds = os.clock() - connectionOpenedAt
            if livedSeconds >= STABLE_CONNECTION_THRESHOLD_SECONDS then stableConnectionSeen = true end
            connectionOpenedAt = nil
        end
        local parts = {}
        if code ~= nil and type(code) == "number" then table.insert(parts, "code=" .. tostring(code)) end
        if code ~= nil and type(code) == "string" and code ~= "" then table.insert(parts, "code=" .. code) end
        if reason ~= nil and tostring(reason) ~= "" and type(reason) ~= "userdata" then table.insert(parts, "reason=" .. tostring(reason)) end
        local detail = (#parts > 0) and (" (" .. table.concat(parts, ", ") .. ")") or " (connection dropped, no close code)"
        if isCurrentSession() then
        end
    end
    onDisconnectFn = onDisconnect
    bindSignal("OnClose", "onclose", onDisconnect)
    local function handleIncomingError(err)
        onDisconnect()
    end
    bindSignal("OnError", "onerror", handleIncomingError)
    return ws, false
end)
local CONTINUOUS_SESSION = ((_CFG.CONTINUOUS_SESSION ~= nil and _CFG.CONTINUOUS_SESSION ~= "") and _CFG.CONTINUOUS_SESSION or "{{CONTINUOUS_SESSION}}") == "1"
local teleportHandoffRegistered = false
local function registerTeleportHandoff()
    if not CONTINUOUS_SESSION or teleportHandoffRegistered or not isCurrentSession() then return end
    teleportHandoffRegistered = true
    local lastWhy = nil
    for attempt = 1, 5 do
        local handoffOk, handoffBody, handoffRetry = makeRequest(HOST_URL .. "/api/runner-handoff", {
            userId = userId, hwid = hwid, scriptId = SCRIPT_ID,
            runnerId = RUNNER_ID, sessionId = CURRENT_SESSION, runId = RUN_ID,
        }, false)
        if handoffOk and handoffBody then
            local parsedOk, handoffData = pcall(HttpService.JSONDecode, HttpService, handoffBody)
            if parsedOk and handoffData and handoffData.token then
                local relaunchUrl = HOST_URL .. "/api/runner-reconnect/" .. SCRIPT_ID .. "?handoff=" .. tostring(handoffData.token)
                local relaunchChunk = string.format([[local u=%q for i=1,8 do local ok,s=pcall(function() return game:HttpGet(u) end) if ok and type(s)=="string" and #s>0 then local f=loadstring(s) if f then return f() end end task.wait(math.min(i*2,10)) end]], relaunchUrl)
                pcall(function()
                    if syn and syn.queue_on_teleport then syn.queue_on_teleport(relaunchChunk)
                    elseif queue_on_teleport then queue_on_teleport(relaunchChunk)
                    elseif krnl and krnl.queue_on_teleport then krnl.queue_on_teleport(relaunchChunk) end
                end)
                return
            end
        end
        lastWhy = tostring(handoffBody or "")
         
         
         
        if lastWhy == "SUPERSEDED" then
            teleportHandoffRegistered = false
            runnerLog("Teleport handoff not registered: SUPERSEDED")
            return
        end
        if lastWhy:sub(1, 7) == "BANNED:" then
            teleportHandoffRegistered = false
            if isCurrentSession() then
                runnerQuiet("Teleport handoff not registered: " .. lastWhy:sub(1, 120))
            end
            return
        end
        if attempt < 5 then
            if not isCurrentSession() then break end
            task.wait(math.max(attempt * 2, tonumber(handoffRetry) or 0))
        end
    end
    teleportHandoffRegistered = false
    if isCurrentSession() then
        runnerQuiet("Could not register continuous-session handoff: " .. tostring(lastWhy or "unknown"):sub(1, 120))
    end
end

task.spawn(function()
    local okGui, GuiService = pcall(function() return LPX.svc("GuiService") end)
    if not okGui or not GuiService then return end
    local function isKick(message)
        local m = tostring(message or ""):lower()
        if m == "" then return false end
        return m:find("idle", 1, true) ~= nil
            or m:find("kicked", 1, true) ~= nil
            or m:find("banned", 1, true) ~= nil
            or m:find("disconnected", 1, true) ~= nil
            or m:find("lost connection", 1, true) ~= nil
            or m:find("error code: 27", 1, true) ~= nil
            or m:find("error code: 26", 1, true) ~= nil
    end
    local function dropForKick(message)
        if reconnectDisabled then return end
        reconnectDisabled = true
        if hbThread then pcall(task.cancel, hbThread) end
        local sock = _LP_STORE and _LP_STORE.sockets[SCRIPT_TAG]
        if not sock and SCRIPT_TAG == "default" then
            local _ge = safeGenv()
            sock = (_ge and _ge.sentinel_ws) or (GENV and GENV.sentinel_ws) or (GENV and GENV.sentinel_ws)
        end
        if sock then closeWebSocket(sock) end
        runnerQuiet("Left the game (" .. tostring(message) .. "); disconnected from LuaProtect")
    end
    pcall(function()
        local errConn
        errConn = GuiService.ErrorMessageChanged:Connect(function()
            if not isCurrentSession() then pcall(function() errConn:Disconnect() end) return end
            local message = ""
            pcall(function() message = GuiService:GetErrorMessage() end)
            if message == "" then pcall(function() message = GuiService.ErrorMessage end) end
            if isKick(message) then dropForKick(message) end
        end)
    end)
end)

task.spawn(function()
    task.wait(25)
     
    local function waitForKeyPrompt()
        while LP_NET.keyPromptOpen and isCurrentSession() and not reconnectDisabled do task.wait(1) end
    end
    for check = 1, 3 do
        waitForKeyPrompt()
        if not isCurrentSession() or reconnectDisabled then return end
        local started = false
        pcall(function() started = LP_NET.scriptStarted or (_LP_STORE and next(_LP_STORE.executed[SCRIPT_TAG] or {}) ~= nil) end)
        if started then return end
        local waited = 0
        while AUTH.rxAt and os.clock() - AUTH.rxAt < 90 and waited < 180 and isCurrentSession() and not reconnectDisabled do
            task.wait(5)
            waited = waited + 5
            pcall(function() started = LP_NET.scriptStarted or (_LP_STORE and next(_LP_STORE.executed[SCRIPT_TAG] or {}) ~= nil) end)
            if started then return end
        end
        local sock = _LP_STORE and _LP_STORE.sockets[SCRIPT_TAG]
        if not sock then
             
            local waitedRetry = 0
            while not (_LP_STORE and _LP_STORE.sockets[SCRIPT_TAG]) and not LP_NET.gaveUp and waitedRetry < 60 and isCurrentSession() and not reconnectDisabled do
                task.wait(5)
                waitedRetry = waitedRetry + 5
            end
            waitForKeyPrompt()
             
            local waitedKey = 0
            while not (_LP_STORE and _LP_STORE.sockets[SCRIPT_TAG]) and not LP_NET.gaveUp and waitedKey < 30 and isCurrentSession() and not reconnectDisabled do
                task.wait(2)
                waitedKey = waitedKey + 2
            end
            sock = _LP_STORE and _LP_STORE.sockets[SCRIPT_TAG]
        end
        if not sock then
            if not LP_NET.gaveUp then
                runnerWarn("Could not start the script. Check your connection, then re-execute it.")
            end
            return
        end
        if check == 3 then
            runnerWarn("Connected, but the server never delivered the script. Re-execute it; if this keeps happening, tell the script owner.")
            return
        end
        runnerWarn("Connected, but the script has not arrived yet - reconnecting (try " .. check .. "/2)")
        closeWebSocket(sock)
        task.wait(20)
    end
end)

task.spawn(function()
  local __mainOk, __mainErr = pcall(function()
    local retries = 0
    local busyRetries = 0
    local shedRounds = 0
    local lastWasShed = false
    local recoveringFromStable = false
    local hasConnected = IS_TELEPORT_RECONNECT
    while isCurrentSession() do
        local activeWs = (_LP_STORE and _LP_STORE.sockets[SCRIPT_TAG])
        if not activeWs and SCRIPT_TAG == "default" then
            activeWs = (safeGenv() and safeGenv().sentinel_ws)
                or (GENV and GENV.sentinel_ws)
                or (GENV and GENV.sentinel_ws)
        end
        if activeWs then
            task.wait(1)
        else
            if stableConnectionSeen then
                retries = 0
                stableConnectionSeen = false
                recoveringFromStable = true
            end
            local isInternalReconnect = hasConnected
            if isInternalReconnect and not IS_TELEPORT_RECONNECT and _LP_STORE then
                local ran = false
                pcall(function() ran = next(_LP_STORE.executed[SCRIPT_TAG] or {}) ~= nil end)
                isInternalReconnect = ran
            end
            local waitedBusy = false
            if lastCloseWasBusy then
                lastCloseWasBusy = false
                waitedBusy = true
                busyRetries = busyRetries + 1
                if busyRetries > MAX_BUSY_RETRIES then
                    runnerWarn("The server is busy and could not be reached after several attempts. Please re-execute the script in a minute.")
                    break
                end
                local delay = math.min(BUSY_MIN_DELAY * (2 ^ (busyRetries - 1)), 120)
                delay = delay * (0.75 + math.random() * 0.5) + math.random() * 5
                runnerQuiet("Server busy - retrying in " .. string.format("%.0f", delay) .. "s...")
                waitWithCountdown(delay)
            else
                retries = retries + 1
                if retries > ((recoveringFromStable or lastFailWasTransient) and MAX_RETRIES_AFTER_STABLE or MAX_RETRIES)
                    and not LP_POLL.active() and LP_POLL.requestFn() and not reconnectDisabled
                    and (LP_NET.lastFailWs or tostring(lastConnectFailure or ""):find("transport error", 1, true)) then
                    LP_POLL.failStreak = 1
                    LP_POLL.noteWsFailure()
                    retries = math.max(0, MAX_RETRIES - 1)
                end
                if retries > ((recoveringFromStable or lastFailWasTransient) and MAX_RETRIES_AFTER_STABLE or MAX_RETRIES) then
                    if not reconnectDisabled and isCurrentSession() then
                        local executorSupported = ((syn and syn.request) or request or http_request or (http and http.request)) ~= nil
                            and ((WebSocket and (WebSocket.connect or WebSocket.new)) or websocket or (syn and syn.websocket)) ~= nil
                        local scriptRan = false
                        pcall(function() scriptRan = _LP_STORE ~= nil and next(_LP_STORE.executed[SCRIPT_TAG] or {}) ~= nil end)
                        LP_POLL.diag("gave_up", lastConnectFailure or "no attempt reached the server", "retries " .. tostring(retries) .. (scriptRan and ", script was running" or ", script not started")
                            .. (LP_POLL.active() and ", on HTTPS fallback" or "") .. " | " .. table.concat(LP_NET.trail, " | "), scriptRan and "running" or "connect")
                        if executorSupported and scriptRan then
                             
                             
                             
                             
                             
                            if not LP_NET.slowReconnectWarned then
                                LP_NET.slowReconnectWarned = true
                                runnerQuiet("Reconnecting to LuaProtect... the script keeps running.")
                            end
                            retries = MAX_RETRIES_AFTER_STABLE
                            recoveringFromStable = true
                            LP_NET.keepTrying = true
                        elseif executorSupported then
                            runnerWarn("Could not connect to the server. The script was not started; please re-execute it.")
                        else
                            runnerWarn("Your executor is missing features LuaProtect needs. Try a supported executor (Delta, Wave, Synapse, Krnl, Fluxus, Swift, Macsploit).", true)
                        end
                    end
                    if not LP_NET.keepTrying then LP_NET.gaveUp = true; break end
                    LP_NET.keepTrying = false
                end
            end
            if LP_POLL.skipDelay then
                LP_POLL.skipDelay = false
                retries = math.max(0, retries - 1)
            elseif lastWasShed then
                lastWasShed = false
            elseif not waitedBusy and (retries > 1 or hasConnected) then
                local delay
                if retries == 2 and not hasConnected then
                     
                     
                     
                    delay = 0.4 + math.random() * 0.6
                else
                    delay = math.max(1.5, math.min(BASE_DELAY * (2 ^ (retries - 1)), (lastFailWasTransient and not hasConnected) and 5 or MAX_DELAY))
                    delay = delay * (0.75 + math.random() * 0.5) + math.random() * 3
                end
                waitWithCountdown(delay)
            end
            if not isCurrentSession() then break end
            local ws, isRejected, failReason = tryConnect(isInternalReconnect)
            lastFailWasTransient = (not ws) and failReason == "TRANSIENT"
            if (not ws) and failReason == "SHED" then
                shedRounds = shedRounds + 1
                if shedRounds <= 60 then
                    retries = math.max(0, retries - 1)
                    lastWasShed = true
                end
            elseif ws then
                shedRounds = 0
            end
            if isRejected then break end
            if ws then
                hasConnected = true
                LP_NET.slowReconnectWarned = false
                registerTeleportHandoff()
                if SCRIPT_TAG == "default" then
                    local _ge = safeGenv()
                    if _ge then _ge.sentinel_auth_passed = true
                    elseif GENV then GENV.sentinel_auth_passed = true end
                end
            end
        end
    end
    local finalWs = (_LP_STORE and _LP_STORE.sockets[SCRIPT_TAG])
    local _geFinal = safeGenv()
    if not finalWs and SCRIPT_TAG == "default" then
        finalWs = (_geFinal and _geFinal.sentinel_ws)
            or (GENV and GENV.sentinel_ws)
            or (GENV and GENV.sentinel_ws)
    end
    local isActive = false
    if _LP_STORE and _LP_STORE.sockets[SCRIPT_TAG] == finalWs then isActive = true; _LP_STORE.sockets[SCRIPT_TAG] = nil end
    if _geFinal and _geFinal.sentinel_ws == finalWs then isActive = true; _geFinal.sentinel_ws = nil end
    if GENV and GENV.sentinel_ws == finalWs then isActive = true; GENV.sentinel_ws = nil end
    if GENV and GENV.sentinel_ws == finalWs then isActive = true; GENV.sentinel_ws = nil end
    if not reconnectDisabled and isActive then closeWebSocket(finalWs) end
    if hbThread then task.cancel(hbThread) end
  end)
   
  LP_NET.gaveUp = true
  if not __mainOk then
    runnerWarn("Internal error: " .. tostring(__mainErr) .. " - please re-execute the script.")
  end
end)
end, function(e) return e end)
if not __lpOk then __lpFatal(__lpErr) end
