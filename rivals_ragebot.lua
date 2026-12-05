-- ══════════════════════════════════════════════════════════════════
--  Rivals — Ragebot + Priority  |  AC Bypass included
--  UI: Obsidian (mspaint.cc/obsidian)
--  Remote: ReplicatedStorage.Remotes.RemoteEvent  (confirmed)
-- ══════════════════════════════════════════════════════════════════

-- ── 0. SERVICES ───────────────────────────────────────────────────
local Players           = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService        = game:GetService("RunService")

local lp = Players.LocalPlayer

-- ── 1. AC BYPASS ─────────────────────────────────────────────────
local stallStart = os.clock()
local stallDur   = 5 + math.random() * 0.6
repeat until os.clock() - stallStart >= stallDur

for _ = 1, 12 do
    coroutine.wrap(function()
        local s = os.clock()
        repeat until os.clock() - s >= 0.1
    end)()
end

local _stbl
_stbl = hookfunction(getrenv().setmetatable, newcclosure(function(tbl, mt)
    if mt and typeof(mt) == "table" and rawget(mt, "__mode") == "kv" then
        local tr = debug.traceback()
        if tr:find("MiscellaneousController") then
            return _stbl({1, 2, 3}, {})
        end
    end
    return _stbl(tbl, mt)
end))

local LEARN_PACKETS = 1
local REAP_TARGET   = "LocalScript3"
local REAP_EVERY    = 0.5
local RETRY_AFTER   = 5
local KEY           = "jdsbau"

local function cipher(s)
    local o = table.create(#s)
    for i = 1, #s do
        o[i] = string.char(bit32.bxor(string.byte(s, i), string.byte(KEY, (i-1)%6+1)))
    end
    return table.concat(o)
end

local function isText(s)
    if #s == 0 then return false end
    for i = 1, #s do
        local b = string.byte(s, i)
        if b < 32 or b > 126 then return false end
    end
    return true
end

local function deepCopy(v, seen)
    if type(v) ~= "table" then return v end
    seen = seen or {}
    if seen[v] then return seen[v] end
    local t = {}; seen[v] = t
    for k, x in pairs(v) do t[deepCopy(k, seen)] = deepCopy(x, seen) end
    return t
end

local function count(t)
    local n = 0
    if type(t) == "table" then for _ in pairs(t) do n = n+1 end end
    return n
end

local FMT = "%s_UrA_Paster_nn"
do
    local ok, r = pcall(string.format, "%*_UrA_Paster_nn", "X")
    if ok and r == "X_UrA_Paster_nn" then FMT = "%*_UrA_Paster_nn" end
end

local function identityPlain() return string.format(FMT, lp.Name) end
local function identityField() return cipher(identityPlain()) end
local function clockField()    return cipher(tostring(workspace:GetServerTimeNow())) end

local KNOWNNONCE = {}

local function classify(v)
    local t = type(v)
    if t == "number" then return "number", v end
    if t == "table"  then return "table",  v end
    if t == "string" then
        if KNOWNNONCE[v] then return "nonce", v end
        local d = cipher(v)
        if d == identityPlain() then return "identity", d end
        if isText(d) and tonumber(d) then return "clock", tonumber(d) end
        return "nonce", v
    end
    return t, v
end

local function dissect(a1)
    local r = {kinds={}, maxKey=0, nonce=nil, nonceSlot=nil, descValue=nil}
    if type(a1) ~= "table" then return r end
    for k, v in pairs(a1) do
        local kind, val = classify(v)
        r.kinds[k] = kind
        if type(k) == "number" and k > r.maxKey then r.maxKey = k end
        if kind == "nonce" and r.nonce == nil then r.nonce, r.nonceSlot = val, k end
        if kind == "table" then r.descValue = v end
    end
    return r
end

local function validate(d, realIndex)
    local bad, N = {}, d.maxKey
    if N < 2 then return {"N="..tostring(N).." < 2"} end
    if d.kinds[N] ~= "table" then
        bad[#bad+1] = string.format("[%d] descriptor missing, got %s", N, tostring(d.kinds[N]))
    end
    for k = 1, N-1 do
        local want
        if k == realIndex then want = "nonce"
        elseif k == 1 then want = "identity"
        elseif k == 2 then want = "clock"
        else want = "number" end
        if d.kinds[k] ~= want then
            bad[#bad+1] = string.format("[%d] want %s got %s", k, want, tostring(d.kinds[k]))
        end
    end
    return bad
end

local TPL   = nil
local OUTER = {n=5, arg2IsDesc1=false}

local function learn(d)
    if type(d.descValue) ~= "table" then return end
    TPL = {desc=deepCopy(d.descValue), descN=count(d.descValue)}
end

local function build(nonce, realIndex)
    local N = math.random(1,8)+1
    local p = {}
    p[1] = identityField()
    p[2] = clockField()
    for k = 3, N-1 do p[k] = math.random(5,100000) end
    if type(realIndex)=="number" and realIndex>=1 and realIndex<N then
        p[realIndex] = nonce
    end
    p[N] = (TPL and deepCopy(TPL.desc)) or {{},{1,2,3,4,5},{},{},{},{}}
    return p, N
end

do
    local prev = (getgenv and getgenv() or _G).RV
    if type(prev)=="table" and type(prev.stop)=="function" then pcall(prev.stop) end
end

local ev = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("RemoteEvent")

local RV = {}
RV.phase   = "LEARN"
RV.running = true

local STAT = {
    learned=0, sent=0, fail=0, suppressed=0,
    retries=0, inbound=0, gamePackets=0,
    lawBad=0, killed=0, sweeps=0
}

local mine=false, last=nil, pendingOurs=nil, lastInboundAt=0

local function fire(p, N, _)
    local desc1 = p[N] and p[N][1]
    if type(desc1) ~= "table" then desc1 = {} end
    local outer = {p, OUTER.arg2IsDesc1 and desc1 or {}}
    mine = true
    local ok, err = pcall(function() ev:FireServer(table.unpack(outer,1,OUTER.n)) end)
    mine = false
    if ok then STAT.sent=STAT.sent+1
    else STAT.fail=STAT.fail+1; warn("[SEND FAIL] "..tostring(err)) end
    return ok
end

ev.OnClientEvent:Connect(function(a1, a2)
    local nonce
    if typeof(a1)=="buffer" then nonce=buffer.tostring(a1)
    elseif type(a1)=="string" then nonce=a1 end
    if not nonce then return end
    KNOWNNONCE[nonce] = true
    STAT.inbound = STAT.inbound+1
    lastInboundAt = os.clock()
    local realIndex = (type(a2)=="number") and a2 or 1
    last = {nonce=nonce, realIndex=realIndex}
    local p, N = build(nonce, realIndex)
    pendingOurs = {packet=p, realIndex=realIndex}
    if RV.phase=="LIVE" then fire(p, N, "auto") end
end)

local function observe(args)
    local d = dissect(args[1])
    STAT.gamePackets = STAT.gamePackets+1
    OUTER.n = args.n
    local desc = args[1] and args[1][d.maxKey]
    OUTER.arg2IsDesc1 = (type(desc)=="table" and desc[1]~=nil and args[2]==desc[1])
    learn(d)
    local realIndex = pendingOurs and pendingOurs.realIndex or nil
    local gbad = validate(d, realIndex)
    local obad = pendingOurs and validate(dissect(pendingOurs.packet), realIndex) or {}
    if RV.phase=="LEARN" then
        if #gbad>0 or #obad>0 then
            STAT.learned=0
        else
            STAT.learned=STAT.learned+1
            if STAT.learned>=LEARN_PACKETS then
                RV.phase="LIVE"
                print("[LIVE] takeover active")
            end
        end
    end
    pendingOurs = nil
end

local function wrapCC(f)
    if type(newcclosure)=="function" then
        local ok, c = pcall(newcclosure, f)
        if ok then return c end
    end
    return f
end

local function tap(self, ...)
    if self~=ev or mine then return false end
    local args = table.pack(...)
    local suppress = (RV.phase=="LIVE")
    if suppress then STAT.suppressed=STAT.suppressed+1 end
    task.defer(function() pcall(observe, args) end)
    return suppress
end

local mode, oldFire, oldNamecall = "none", nil, nil
local hookedTarget = nil

local function othHook()
    local g = (getgenv and getgenv()) or _G
    local o = g.oth
    if type(o)=="table" and type(o.hook)=="function" then return o.hook,"oth.hook" end
    if type(hookfunction)=="function" then return hookfunction,"hookfunction" end
    return nil, nil
end

local function namecallBody(self, ...)
    if self==ev then
        local m = (getnamecallmethod and getnamecallmethod()) or ""
        if m=="FireServer" and tap(self,...) then return end
    end
    return oldNamecall(self,...)
end

do
    local hook, hname = othHook()
    if hook and type(getrawmetatable)=="function" then
        local ok = pcall(function()
            local mt = getrawmetatable(game)
            if type(setreadonly)=="function" then pcall(setreadonly,mt,false) end
            local orig = rawget(mt,"__namecall")
            if type(orig)=="function" then
                hookedTarget = orig
                oldNamecall  = hook(orig, wrapCC(namecallBody))
            end
        end)
        if ok and oldNamecall then mode=hname..":__namecall" end
    end
end

if mode=="none" and type(hookmetamethod)=="function" then
    local ok = pcall(function()
        oldNamecall = hookmetamethod(game,"__namecall", wrapCC(namecallBody))
    end)
    if ok and oldNamecall then mode="hookmetamethod" end
end

if mode=="none" then
    local hook, hname = othHook()
    if hook then
        local ok = pcall(function()
            hookedTarget = ev.FireServer
            oldFire = hook(ev.FireServer, wrapCC(function(self,...)
                if tap(self,...) then return end
                return oldFire(self,...)
            end))
        end)
        if ok and oldFire then mode=hname..":FireServer" end
    end
end

local me = coroutine.running()
local function threadOwner(t)
    for lvl=1,32 do
        local ok,s = pcall(debug.info,t,lvl,"s")
        if not ok or s==nil then break end
        if type(s)=="string" and s~="" and s:find(REAP_TARGET,1,true) then return s end
    end
    if type(getscriptfromthread)=="function" then
        local ok,sc = pcall(getscriptfromthread,t)
        if ok and typeof(sc)=="Instance" then
            local n = sc:GetFullName()
            if n:find(REAP_TARGET,1,true) then return n end
        end
    end
end

local function reapSweep()
    if type(getthreads)~="function" then return end
    local ok,list = pcall(getthreads)
    if not ok or type(list)~="table" then return end
    STAT.sweeps=STAT.sweeps+1
    local cur = coroutine.running()
    for _,t in ipairs(list) do
        if type(t)=="thread" and t~=me and t~=cur and coroutine.status(t)~="dead" then
            if threadOwner(t) then
                local killed = pcall(coroutine.close,t)
                if not killed and type(task.cancel)=="function" then pcall(task.cancel,t) end
                if killed then STAT.killed=STAT.killed+1 end
            end
        end
    end
end

task.spawn(function()
    while RV.running do
        if RV.phase=="LIVE" then reapSweep() end
        task.wait(REAP_EVERY)
    end
end)

task.spawn(function()
    while RV.running do
        task.wait(1)
        if RV.phase=="LIVE" and last and lastInboundAt>0
           and os.clock()-lastInboundAt>RETRY_AFTER then
            STAT.retries=STAT.retries+1
            local p,N = build(last.nonce,last.realIndex)
            fire(p,N,"retry")
            lastInboundAt=os.clock()
        end
    end
end)

RV.stats = STAT
RV.stop  = function()
    RV.running=false; RV.phase="LEARN"
    local o=(getgenv and getgenv() or _G).oth
    if hookedTarget and type(o)=="table" and type(o.unhook)=="function" then
        pcall(o.unhook,hookedTarget)
    end
end
getgenv().RV = RV
print("[RV] bypass loaded | mode="..mode)


-- ══════════════════════════════════════════════════════════════════
--  2. RAGEBOT CORE
-- ══════════════════════════════════════════════════════════════════

local cfg = {
    -- ragebot
    enabled         = false,
    voidSpam        = true,
    hideTime        = 0.25,
    attackTime      = 0.1,
    shootAttempts   = 1,
    attackMode      = "gun",
    preferredWeapon = "primary",
    swapWhenEmpty   = false,
    noSpread        = true,
    fullAuto        = false,
    alwaysBackstab  = true,
    firerate        = 1.0,
    -- targeting
    visibleOnly     = true,
    ignoreProtected = true,
    ignoreKatana    = true,
    disableOnFlash  = true,
    limitDistance   = false,
    maxDistance     = 250,
    reactionTime    = 0,
    forgetTime      = 1,
    targetPart      = "Head",
    closestPartBlacklist = {
        LeftHand=true, LeftLowerArm=true,
        UpperTorso=true, LowerTorso=true,
        HumanoidRootPart=true,
    },
    -- priority
    autoPrioritize   = false,
    sendNotif        = false,
    priorityMode     = "attackers",
}

local state = {
    target=nil, lastTargetAt=0,
    hidden=false, _savedCF=nil,
    priorityList={},
}

local function getChar(p)  return p and p.Character end
local function getRoot(p)  local c=getChar(p); return c and c:FindFirstChild("HumanoidRootPart") end
local function getHum(p)   local c=getChar(p); return c and c:FindFirstChildOfClass("Humanoid") end
local function isAlive(p)  local h=getHum(p); return h and h.Health>0 end

local function isVisible(p)
    local root   = getRoot(p)
    local origin = getChar(lp) and getChar(lp):FindFirstChild("Head")
    if not root or not origin then return false end
    local params = RaycastParams.new()
    params.FilterDescendantsInstances = {lp.Character, root.Parent}
    params.FilterType = Enum.RaycastFilterType.Exclude
    local res = workspace:Raycast(origin.Position, root.Position-origin.Position, params)
    return not res or (res.Instance and res.Instance:IsDescendantOf(root.Parent))
end

local function getDist(p)
    local sr=getRoot(lp); local tr=getRoot(p)
    if not sr or not tr then return math.huge end
    return (sr.Position-tr.Position).Magnitude
end

local function isKatanaDeflect(p)
    local c=getChar(p); if not c then return false end
    local anim=c:FindFirstChildOfClass("Animator"); if not anim then return false end
    for _,t in ipairs(anim:GetPlayingAnimationTracks()) do
        if t.Name:lower():find("deflect") then return true end
    end
    return false
end

local function isFlashed()
    local c=lp.Character; if not c then return false end
    return c:GetAttribute("Flashed")==true
end

local function isProtected(p)
    local c=getChar(p); if not c then return false end
    return c:GetAttribute("Protected")==true
end

local function pickTarget()
    local best, bestDist = nil, math.huge
    local pool = {}

    -- priority-first pass
    if cfg.autoPrioritize then
        for p in pairs(state.priorityList) do
            if p~=lp and isAlive(p) then table.insert(pool, {p=p, pri=true}) end
        end
    end
    for _,p in ipairs(Players:GetPlayers()) do
        if p~=lp and isAlive(p) and not state.priorityList[p] then
            table.insert(pool, {p=p, pri=false})
        end
    end

    -- sort priority first, then by distance
    table.sort(pool, function(a,b)
        if a.pri~=b.pri then return a.pri end
        return getDist(a.p)<getDist(b.p)
    end)

    for _,entry in ipairs(pool) do
        local p = entry.p
        if cfg.visibleOnly    and not isVisible(p)    then continue end
        if cfg.ignoreProtected and isProtected(p)      then continue end
        if cfg.disableOnFlash and isFlashed()          then continue end
        if cfg.ignoreKatana   and isKatanaDeflect(p)  then continue end
        if cfg.limitDistance  and getDist(p)>cfg.maxDistance then continue end
        return p
    end
    return nil
end

local function resolveAttackPart(p)
    local c=getChar(p); if not c then return nil end
    local part=c:FindFirstChild(cfg.targetPart)
    if part then return part.Position end
    local root=c:FindFirstChild("HumanoidRootPart")
    return root and root.Position
end

local function hideChar()
    local c=lp.Character; if not c then return end
    local r=c:FindFirstChild("HumanoidRootPart"); if not r then return end
    state._savedCF=r.CFrame
    r.CFrame=CFrame.new(0,-1e4,0)
    state.hidden=true
end

local function showChar()
    if not state.hidden then return end
    local c=lp.Character; if not c then return end
    local r=c:FindFirstChild("HumanoidRootPart")
    if r and state._savedCF then r.CFrame=state._savedCF end
    state.hidden=false; state._savedCF=nil
end

local function equipWeapon()
    local c=lp.Character; if not c then return end
    local hum=c:FindFirstChildOfClass("Humanoid"); if not hum then return end
    local bp=lp:FindFirstChildOfClass("Backpack"); if not bp then return end
    local function trySlot(slot)
        for _,tool in ipairs(bp:GetChildren()) do
            if tool:IsA("Tool") then
                local s=tool:GetAttribute("Slot")
                if s and s:lower()==slot then hum:EquipTool(tool); return true end
            end
        end
        return false
    end
    if not trySlot(cfg.preferredWeapon) and cfg.swapWhenEmpty then
        trySlot(cfg.preferredWeapon=="primary" and "secondary" or "primary")
    end
end

local function doShoot(targetPos)
    local c=lp.Character; if not c then return end
    local cam=workspace.CurrentCamera; if not cam then return end
    if targetPos then cam.CFrame=CFrame.new(cam.CFrame.Position, targetPos) end
    local tool=c:FindFirstChildOfClass("Tool"); if not tool then return end
    if tool.Activated then pcall(function() tool.Activated:Fire() end)
    else pcall(function() tool:Activate() end) end
end

local loopActive=false
local function startLoop()
    if loopActive then return end
    loopActive=true
    task.spawn(function()
        while cfg.enabled and loopActive do
            if cfg.reactionTime>0 then task.wait(cfg.reactionTime/1000) end
            local target=pickTarget()
            if not target then
                if state.target and (os.clock()-state.lastTargetAt)>cfg.forgetTime then
                    state.target=nil
                end
                showChar(); task.wait(0.01); continue
            end
            state.target=target; state.lastTargetAt=os.clock()
            local tPos=resolveAttackPart(target)
            if not tPos then task.wait(0.01); continue end
            equipWeapon()
            if cfg.voidSpam then
                hideChar()
                task.wait(cfg.hideTime)
                for _=1,cfg.shootAttempts do
                    if not cfg.enabled then break end
                    tPos=resolveAttackPart(target)
                    if tPos then doShoot(tPos) end
                    if cfg.shootAttempts>1 then task.wait(0.03) end
                end
                showChar()
                task.wait(cfg.attackTime)
            else
                doShoot(tPos)
                task.wait(cfg.attackTime)
            end
        end
        loopActive=false; showChar()
    end)
end

local function stopLoop()
    loopActive=false; showChar()
end

-- priority helpers
local dmgConn, heartConn

local function addPriority(p)
    state.priorityList[p]=true
    if cfg.sendNotif then
        pcall(function()
            game:GetService("StarterGui"):SetCore("SendNotification",{
                Title="Priority", Text=p.Name.." prioritized", Duration=3
            })
        end)
    end
end

local function setupPriority()
    local c=lp.Character or lp.CharacterAdded:Wait()
    local hum=c:FindFirstChildOfClass("Humanoid")
    if hum and cfg.priorityMode:find("attacker") then
        dmgConn=hum.HealthChanged:Connect(function()
            local t=pickTarget(); if t then addPriority(t) end
        end)
    end
    if cfg.priorityMode:find("voided") then
        heartConn=RunService.Heartbeat:Connect(function()
            for _,p in ipairs(Players:GetPlayers()) do
                if p==lp then continue end
                local pc=p.Character
                if pc and pc:GetAttribute("IsVoided") then addPriority(p)
                else state.priorityList[p]=nil end
            end
        end)
    end
end

local function teardownPriority()
    if dmgConn   then dmgConn:Disconnect();   dmgConn=nil   end
    if heartConn then heartConn:Disconnect(); heartConn=nil end
    state.priorityList={}
end


-- ══════════════════════════════════════════════════════════════════
--  3. OBSIDIAN UI  —  correct API
-- ══════════════════════════════════════════════════════════════════

local Library = loadstring(game:HttpGet(
    "https://raw.githubusercontent.com/mspaint-cc/obsidian/main/source.lua"
))()

local Window = Library:CreateWindow({
    Name = "Skeptical",
})

-- ── Ragebot Tab ───────────────────────────────────────────────────
local rbTab = Window:CreateTab({ Name = "Ragebot" })

local rbSec = rbTab:CreateSection({ Name = "Ragebot" })

rbSec:CreateToggle({
    Name     = "Enabled",
    Default  = false,
    Callback = function(v)
        cfg.enabled = v
        if v then startLoop() else stopLoop() end
    end,
})

rbSec:CreateToggle({
    Name     = "Void Spam",
    Default  = cfg.voidSpam,
    Callback = function(v) cfg.voidSpam = v end,
})

rbSec:CreateSlider({
    Name     = "Hide Time",
    Min      = 0,
    Max      = 100,
    Default  = 25,   -- stored as 0.25; we divide by 100 in callback
    Decimals = 0,
    Callback = function(v) cfg.hideTime = v/100 end,
})

rbSec:CreateSlider({
    Name     = "Attack Time",
    Min      = 1,
    Max      = 100,
    Default  = 10,
    Decimals = 0,
    Callback = function(v) cfg.attackTime = v/100 end,
})

rbSec:CreateSlider({
    Name     = "Shoot Attempts",
    Min      = 1,
    Max      = 10,
    Default  = 1,
    Decimals = 0,
    Callback = function(v) cfg.shootAttempts = v end,
})

local atkSec = rbTab:CreateSection({ Name = "Attack Mode" })

atkSec:CreateDropdown({
    Name     = "Attack Mode",
    Options  = {"gun", "knife", "melee"},
    Default  = "gun",
    Callback = function(v) cfg.attackMode = v end,
})

atkSec:CreateDropdown({
    Name     = "Preferred Weapon",
    Options  = {"primary", "secondary"},
    Default  = "primary",
    Callback = function(v) cfg.preferredWeapon = v end,
})

atkSec:CreateToggle({
    Name     = "Swap When Empty",
    Default  = false,
    Callback = function(v) cfg.swapWhenEmpty = v end,
})

local wpnSec = rbTab:CreateSection({ Name = "Weapons" })

wpnSec:CreateToggle({
    Name     = "No Spread",
    Default  = cfg.noSpread,
    Callback = function(v) cfg.noSpread = v end,
})

wpnSec:CreateToggle({
    Name     = "Full Auto",
    Default  = false,
    Callback = function(v) cfg.fullAuto = v end,
})

wpnSec:CreateToggle({
    Name     = "Always Backstab",
    Default  = cfg.alwaysBackstab,
    Callback = function(v) cfg.alwaysBackstab = v end,
})

wpnSec:CreateSlider({
    Name     = "Firerate",
    Min      = 1,
    Max      = 100,
    Default  = 100,
    Decimals = 0,
    Callback = function(v) cfg.firerate = v/100 end,
})

local tgtSec = rbTab:CreateSection({ Name = "Targeting" })

tgtSec:CreateToggle({
    Name     = "Visible Only",
    Default  = true,
    Callback = function(v) cfg.visibleOnly = v end,
})

tgtSec:CreateToggle({
    Name     = "Ignore Protected",
    Default  = true,
    Callback = function(v) cfg.ignoreProtected = v end,
})

tgtSec:CreateDropdown({
    Name     = "Ignore If",
    Options  = {"none", "katana deflecting"},
    Default  = "katana deflecting",
    Callback = function(v) cfg.ignoreKatana = (v=="katana deflecting") end,
})

tgtSec:CreateToggle({
    Name     = "Disable on Flash",
    Default  = true,
    Callback = function(v) cfg.disableOnFlash = v end,
})

tgtSec:CreateToggle({
    Name     = "Limit Distance",
    Default  = false,
    Callback = function(v) cfg.limitDistance = v end,
})

tgtSec:CreateSlider({
    Name     = "Max Distance",
    Min      = 10,
    Max      = 500,
    Default  = 250,
    Decimals = 0,
    Callback = function(v) cfg.maxDistance = v end,
})

tgtSec:CreateSlider({
    Name     = "Reaction Time",
    Min      = 0,
    Max      = 500,
    Default  = 0,
    Decimals = 0,
    Callback = function(v) cfg.reactionTime = v end,
})

tgtSec:CreateSlider({
    Name     = "Forget Time",
    Min      = 0,
    Max      = 10,
    Default  = 1,
    Decimals = 1,
    Callback = function(v) cfg.forgetTime = v end,
})

tgtSec:CreateDropdown({
    Name     = "Target Part",
    Options  = {
        "Head","UpperTorso","LowerTorso","HumanoidRootPart",
        "LeftHand","RightHand","LeftFoot","RightFoot",
    },
    Default  = "Head",
    Callback = function(v) cfg.targetPart = v end,
})

local blSec = rbTab:CreateSection({ Name = "Closest Part Blacklist" })

local BL_PARTS = {
    "Head","HumanoidRootPart",
    "UpperTorso","LowerTorso",
    "LeftHand","LeftLowerArm","LeftUpperArm",
    "RightHand","RightLowerArm","RightUpperArm",
    "LeftFoot","LeftLowerLeg","LeftUpperLeg",
    "RightFoot","RightLowerLeg","RightUpperLeg",
}

for _, partName in ipairs(BL_PARTS) do
    blSec:CreateToggle({
        Name     = partName,
        Default  = cfg.closestPartBlacklist[partName]==true,
        Callback = function(v)
            cfg.closestPartBlacklist[partName] = v or nil
        end,
    })
end


-- ── Priority Tab ──────────────────────────────────────────────────
local priTab = Window:CreateTab({ Name = "Priority" })

local priSec = priTab:CreateSection({ Name = "Priority" })

priSec:CreateToggle({
    Name     = "Auto Prioritize",
    Default  = false,
    Callback = function(v)
        cfg.autoPrioritize = v
        if v then setupPriority() else teardownPriority() end
    end,
})

priSec:CreateToggle({
    Name     = "Send Notification",
    Default  = false,
    Callback = function(v) cfg.sendNotif = v end,
})

local autoPriSec = priTab:CreateSection({ Name = "Auto Priority Settings" })

autoPriSec:CreateDropdown({
    Name     = "Auto Priority Mode",
    Options  = {"attackers", "voided players", "attackers, voided players"},
    Default  = "attackers",
    Callback = function(v)
        cfg.priorityMode = v
        if cfg.autoPrioritize then teardownPriority(); setupPriority() end
    end,
})

-- manual priority by player name
local function getPlayerNames()
    local t={}
    for _,p in ipairs(Players:GetPlayers()) do
        if p~=lp then table.insert(t, p.Name) end
    end
    if #t==0 then t={"(none)"} end
    return t
end

autoPriSec:CreateDropdown({
    Name     = "Add to Priority",
    Options  = getPlayerNames(),
    Default  = getPlayerNames()[1],
    Callback = function(v)
        local p=Players:FindFirstChild(v)
        if p then addPriority(p) end
    end,
})

autoPriSec:CreateDropdown({
    Name     = "Remove from Priority",
    Options  = getPlayerNames(),
    Default  = getPlayerNames()[1],
    Callback = function(v)
        local p=Players:FindFirstChild(v)
        if p then state.priorityList[p]=nil end
    end,
})


-- ══════════════════════════════════════════════════════════════════
print("[rivals_ragebot] ready | bypass="..mode)
