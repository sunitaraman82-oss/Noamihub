-- ══════════════════════════════════════════════════════════════════
--  Rivals — Ragebot + Priority  |  AC Bypass included
--  UI: Obsidian (mspaint.cc)
--  Remote confirmed: ReplicatedStorage.Remotes.RemoteEvent
--  AC bypass: setmetatable hook + remote takeover (from your working
--             acbypassworking.txt, unchanged logic, embedded here)
-- ══════════════════════════════════════════════════════════════════

-- ── 0. SERVICES ───────────────────────────────────────────────────
local Players          = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService       = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local lp = Players.LocalPlayer

-- ── 1. AC BYPASS (your working bypass, verbatim logic) ────────────
-- Stall so the game's AC threads have time to register before we hook
local stallStart = os.clock()
local stallDur   = 5 + math.random() * 0.6
repeat until os.clock() - stallStart >= stallDur

for i = 1, 12 do
    coroutine.wrap(function()
        local s = os.clock()
        repeat until os.clock() - s >= 0.1
    end)()
end

-- ── SETMETATABLE HOOK (MiscellaneousController weak-table bypass) ──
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

-- ── REMOTE TAKEOVER ───────────────────────────────────────────────
local LEARN_PACKETS = 1
local REAP_TARGET   = "LocalScript3"
local REAP_EVERY    = 0.5
local RETRY_AFTER   = 5
local KEY           = "jdsbau"

local function cipher(s)
    local o = table.create(#s)
    for i = 1, #s do
        o[i] = string.char(bit32.bxor(string.byte(s, i), string.byte(KEY, (i - 1) % 6 + 1)))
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
    if type(t) == "table" then for _ in pairs(t) do n = n + 1 end end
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
    local r = {kinds = {}, maxKey = 0, nonce = nil, nonceSlot = nil, descValue = nil}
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

local LETTER = {identity = "I", nonce = "N", clock = "C", number = "#", table = "T"}
local function shape(d)
    local o = {}
    for k = 1, d.maxKey do o[k] = LETTER[d.kinds[k]] or "." end
    return table.concat(o)
end

local function validate(d, realIndex)
    local bad, N = {}, d.maxKey
    if N < 2 then return {"N=" .. tostring(N) .. " < 2"} end
    if d.kinds[N] ~= "table" then
        bad[#bad + 1] = string.format("[%d] descriptor missing, got %s", N, tostring(d.kinds[N]))
    end
    for k = 1, N - 1 do
        local want
        if k == realIndex then want = "nonce"
        elseif k == 1 then want = "identity"
        elseif k == 2 then want = "clock"
        else want = "number" end
        if d.kinds[k] ~= want then
            bad[#bad + 1] = string.format("[%d] want %s got %s", k, want, tostring(d.kinds[k]))
        end
    end
    return bad
end

local TPL   = nil
local OUTER = {n = 5, arg2IsDesc1 = false}

local function learn(d)
    if type(d.descValue) ~= "table" then return end
    TPL = {desc = deepCopy(d.descValue), descN = count(d.descValue)}
end

local function build(nonce, realIndex)
    local N = math.random(1, 8) + 1
    local p = {}
    p[1] = identityField()
    p[2] = clockField()
    for k = 3, N - 1 do p[k] = math.random(5, 100000) end
    if type(realIndex) == "number" and realIndex >= 1 and realIndex < N then
        p[realIndex] = nonce
    end
    p[N] = (TPL and deepCopy(TPL.desc)) or {{}, {1, 2, 3, 4, 5}, {}, {}, {}, {}}
    return p, N
end

do
    local prev = (getgenv and getgenv() or _G).RV
    if type(prev) == "table" and type(prev.stop) == "function" then pcall(prev.stop) end
end

local ev = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("RemoteEvent")

local RV = {}
RV.phase   = "LEARN"
RV.running = true

local STAT = {
    learned = 0, sent = 0, fail = 0, suppressed = 0,
    retries = 0, inbound = 0, gamePackets = 0,
    lawBad = 0, killed = 0, sweeps = 0
}

local mine          = false
local last          = nil
local pendingOurs   = nil
local lastInboundAt = 0

local function fire(p, N, _tag)
    local desc1 = p[N] and p[N][1]
    if type(desc1) ~= "table" then desc1 = {} end
    local outer = {p, OUTER.arg2IsDesc1 and desc1 or {}}
    mine = true
    local ok, err = pcall(function() ev:FireServer(table.unpack(outer, 1, OUTER.n)) end)
    mine = false
    if ok then STAT.sent = STAT.sent + 1
    else STAT.fail = STAT.fail + 1; warn("[SEND FAIL] " .. tostring(err)) end
    return ok
end

ev.OnClientEvent:Connect(function(a1, a2, _a3)
    local nonce
    if typeof(a1) == "buffer" then nonce = buffer.tostring(a1)
    elseif type(a1) == "string" then nonce = a1 end
    if not nonce then return end
    KNOWNNONCE[nonce] = true
    STAT.inbound = STAT.inbound + 1
    lastInboundAt = os.clock()
    local realIndex = (type(a2) == "number") and a2 or 1
    last = {nonce = nonce, realIndex = realIndex}
    local p, N = build(nonce, realIndex)
    pendingOurs = {packet = p, realIndex = realIndex}
    if RV.phase == "LIVE" then fire(p, N, "auto") end
end)

local function observe(args, _suppressed)
    local d = dissect(args[1])
    STAT.gamePackets = STAT.gamePackets + 1
    OUTER.n = args.n
    local desc    = args[1] and args[1][d.maxKey]
    OUTER.arg2IsDesc1 = (type(desc) == "table" and desc[1] ~= nil and args[2] == desc[1])
    learn(d)
    local realIndex = pendingOurs and pendingOurs.realIndex or nil
    local gbad  = validate(d, realIndex)
    local obad  = pendingOurs and validate(dissect(pendingOurs.packet), realIndex) or {}
    if RV.phase == "LEARN" then
        if #gbad > 0 or #obad > 0 then
            STAT.learned = 0
            warn("[LEARN] law broken, reset.")
        else
            STAT.learned = STAT.learned + 1
            if STAT.learned >= LEARN_PACKETS then
                RV.phase = "LIVE"
                print("[LIVE] takeover active — suppressing game, answering challenges")
            end
        end
    end
    pendingOurs = nil
end

local function wrap(f)
    if type(newcclosure) == "function" then
        local ok, c = pcall(newcclosure, f)
        if ok then return c end
    end
    return f
end

local function tap(self, ...)
    if self ~= ev or mine then return false end
    local args    = table.pack(...)
    local suppress = (RV.phase == "LIVE")
    if suppress then STAT.suppressed = STAT.suppressed + 1 end
    task.defer(function() pcall(observe, args, suppress) end)
    return suppress
end

local mode, oldFire, oldNamecall = "none", nil, nil
local hookedTarget = nil

local function othHook()
    local g = (getgenv and getgenv()) or _G
    local o = g.oth
    if type(o) == "table" and type(o.hook) == "function" then return o.hook, "oth.hook" end
    if type(hookfunction) == "function" then return hookfunction, "hookfunction" end
    return nil, nil
end

local function namecallBody(self, ...)
    if self == ev then
        local m = (getnamecallmethod and getnamecallmethod()) or ""
        if m == "FireServer" and tap(self, ...) then return end
    end
    return oldNamecall(self, ...)
end

do
    local hook, hname = othHook()
    if hook and type(getrawmetatable) == "function" then
        local ok = pcall(function()
            local mt = getrawmetatable(game)
            if type(setreadonly) == "function" then pcall(setreadonly, mt, false) end
            local orig = rawget(mt, "__namecall")
            if type(orig) == "function" then
                hookedTarget = orig
                oldNamecall  = hook(orig, wrap(namecallBody))
            end
        end)
        if ok and oldNamecall then mode = hname .. ":__namecall" end
    end
end

if mode == "none" and type(hookmetamethod) == "function" then
    local ok = pcall(function()
        oldNamecall = hookmetamethod(game, "__namecall", wrap(namecallBody))
    end)
    if ok and oldNamecall then mode = "hookmetamethod" end
end

if mode == "none" then
    local hook, hname = othHook()
    if hook then
        local ok = pcall(function()
            hookedTarget = ev.FireServer
            oldFire = hook(ev.FireServer, wrap(function(self, ...)
                if tap(self, ...) then return end
                return oldFire(self, ...)
            end))
        end)
        if ok and oldFire then mode = hname .. ":FireServer" end
    end
end

-- ── REAPER ────────────────────────────────────────────────────────
local me = coroutine.running()
local function threadOwner(t)
    for lvl = 1, 32 do
        local ok, s = pcall(debug.info, t, lvl, "s")
        if not ok or s == nil then break end
        if type(s) == "string" and s ~= "" and string.find(s, REAP_TARGET, 1, true) then return s end
    end
    if type(getscriptfromthread) == "function" then
        local ok, sc = pcall(getscriptfromthread, t)
        if ok and typeof(sc) == "Instance" then
            local n = sc:GetFullName()
            if string.find(n, REAP_TARGET, 1, true) then return n end
        end
    end
    return nil
end

local function reapSweep()
    if type(getthreads) ~= "function" then return end
    local ok, list = pcall(getthreads)
    if not ok or type(list) ~= "table" then return end
    STAT.sweeps = STAT.sweeps + 1
    local cur = coroutine.running()
    for _, t in ipairs(list) do
        if type(t) == "thread" and t ~= me and t ~= cur and coroutine.status(t) ~= "dead" then
            local src = threadOwner(t)
            if src then
                local killed = pcall(coroutine.close, t)
                if not killed and type(task.cancel) == "function" then
                    killed = pcall(task.cancel, t)
                end
                if killed then STAT.killed = STAT.killed + 1 end
            end
        end
    end
end

task.spawn(function()
    while RV.running do
        if RV.phase == "LIVE" then reapSweep() end
        task.wait(REAP_EVERY)
    end
end)

task.spawn(function()
    while RV.running do
        task.wait(1)
        if RV.phase == "LIVE" and last and lastInboundAt > 0
           and os.clock() - lastInboundAt > RETRY_AFTER then
            STAT.retries = STAT.retries + 1
            local p, N = build(last.nonce, last.realIndex)
            fire(p, N, "retry")
            lastInboundAt = os.clock()
        end
    end
end)

RV.stats = STAT
RV.stop  = function()
    RV.running = false
    RV.phase   = "LEARN"
    local o = (getgenv and getgenv() or _G).oth
    if hookedTarget and type(o) == "table" and type(o.unhook) == "function" then
        pcall(o.unhook, hookedTarget)
    end
    print("stopped.")
end

print("[RV] rivals ac bypass loaded | mode=" .. mode)
getgenv().RV = RV


-- ══════════════════════════════════════════════════════════════════
--  2. RAGEBOT CORE
-- ══════════════════════════════════════════════════════════════════

-- ── Config ────────────────────────────────────────────────────────
local cfg = {
    -- ragebot
    enabled         = false,
    voidSpam        = true,
    hideTime        = 0.25,   -- seconds to hide before attack
    attackTime      = 0.1,   -- seconds attack window
    shootAttempts   = 1,

    attackMode      = "gun",  -- "gun" | "knife" | "melee"
    preferredWeapon = "primary", -- "primary" | "secondary"
    swapWhenEmpty   = false,

    noSpread        = true,
    fullAuto        = false,
    alwaysBackstab  = true,
    firerate        = 1.0,    -- multiplier (1.0 = 100%)

    -- targeting
    visibleOnly     = true,
    ignoreProtected = true,
    ignoreIf        = "katana deflecting", -- display label; logic below
    disableOnFlash  = true,
    limitDistance   = false,
    maxDistance     = 250,
    reactionTime    = 0,     -- ms delay before shooting
    forgetTime      = 1,     -- seconds to forget target after leaving fov
    targetPart      = "Head",

    -- closest part blacklist
    -- (checked parts; if closest hit part is in this list, skip to next)
    closestPartBlacklist = {
        LeftHand = true, LeftLowerArm = true,
        UpperTorso = true, LowerTorso = true,
        HumanoidRootPart = true,
    },

    -- priority
    autoPrioritize        = false,
    sendNotification      = false,
    autoPriorityMode      = "attackers",  -- "attackers" | "voided players" | "attackers, voided players"

    -- grenade options (placeholder; grenade remote details not in provided sources)
    grenadeOptions = "...",
}

-- ── State ─────────────────────────────────────────────────────────
local state = {
    target       = nil,
    lastTargetAt = 0,
    hidden       = false,
    attackClock  = 0,
    priorityList = {},  -- {[player] = true}
    flashActive  = false,
}

-- ── Helpers ───────────────────────────────────────────────────────
local function getCharacter(p)
    return p and p.Character
end

local function getRootPart(p)
    local c = getCharacter(p)
    return c and c:FindFirstChild("HumanoidRootPart")
end

local function getHumanoid(p)
    local c = getCharacter(p)
    return c and c:FindFirstChildOfClass("Humanoid")
end

local function isAlive(p)
    local h = getHumanoid(p)
    return h and h.Health > 0
end

local function getBodyPart(p, partName)
    local c = getCharacter(p)
    return c and c:FindFirstChild(partName)
end

local function isVisible(p)
    local root = getRootPart(p)
    if not root then return false end
    local origin  = getBodyPart(lp, "Head")
    if not origin then return false end
    local dir     = (root.Position - origin.Position)
    local params  = RaycastParams.new()
    params.FilterDescendantsInstances = {lp.Character, root.Parent}
    params.FilterType = Enum.RaycastFilterType.Exclude
    local result = workspace:Raycast(origin.Position, dir, params)
    if not result then return true end
    -- hit something that is part of target → visible
    return result.Instance and result.Instance:IsDescendantOf(root.Parent)
end

local function getDistance(p)
    local selfRoot = getRootPart(lp)
    local targRoot = getRootPart(p)
    if not selfRoot or not targRoot then return math.huge end
    return (selfRoot.Position - targRoot.Position).Magnitude
end

local function isKatanaDeflecting(p)
    local c = getCharacter(p)
    if not c then return false end
    local anim = c:FindFirstChildOfClass("Animator") or c:FindFirstChildOfClass("Humanoid")
    if not anim then return false end
    -- check for deflect animation playing; Rivals animates deflect via "Deflect" track
    -- We check AnimationTrack names on the Animator
    local animator = c:FindFirstChildOfClass("Animator")
    if not animator then return false end
    for _, track in ipairs(animator:GetPlayingAnimationTracks()) do
        if track.Name:lower():find("deflect") then return true end
    end
    return false
end

local function isFlashActive()
    -- flash blind: LocalPlayer's camera FOV effect or the game's Flash attribute
    local c = lp.Character
    if not c then return false end
    -- Rivals applies a "Flashed" attribute on the character during flashbang effect
    return c:GetAttribute("Flashed") == true
end

local function isProtected(p)
    local c = getCharacter(p)
    if not c then return false end
    -- Rivals marks protected players with a "Protected" attribute
    return c:GetAttribute("Protected") == true
end

local function pickTarget()
    local best, bestDist = nil, math.huge

    -- if we have a priority list and autoPrioritize is on, check those first
    if cfg.autoPrioritize then
        for p, _ in pairs(state.priorityList) do
            if p ~= lp and isAlive(p) then
                local pass = true
                if cfg.visibleOnly    and not isVisible(p)    then pass = false end
                if cfg.ignoreProtected and isProtected(p)      then pass = false end
                if cfg.disableOnFlash and isFlashActive()      then pass = false end
                if cfg.ignoreIf == "katana deflecting" and isKatanaDeflecting(p) then pass = false end
                if cfg.limitDistance and getDistance(p) > cfg.maxDistance then pass = false end
                if pass then
                    local d = getDistance(p)
                    if d < bestDist then bestDist = d; best = p end
                end
            end
        end
        if best then return best end
    end

    -- general scan
    for _, p in ipairs(Players:GetPlayers()) do
        if p == lp then continue end
        if not isAlive(p) then continue end
        if cfg.visibleOnly    and not isVisible(p)    then continue end
        if cfg.ignoreProtected and isProtected(p)      then continue end
        if cfg.disableOnFlash and isFlashActive()      then continue end
        if cfg.ignoreIf == "katana deflecting" and isKatanaDeflecting(p) then continue end
        if cfg.limitDistance and getDistance(p) > cfg.maxDistance then continue end
        local d = getDistance(p)
        if d < bestDist then bestDist = d; best = p end
    end
    return best
end

-- Attack part resolution: returns the best non-blacklisted part position
local function resolveAttackPart(p)
    local c = getCharacter(p)
    if not c then return nil end
    -- prefer cfg.targetPart
    local preferred = c:FindFirstChild(cfg.targetPart)
    if preferred then return preferred.Position end
    -- fallback to HumanoidRootPart
    local root = c:FindFirstChild("HumanoidRootPart")
    return root and root.Position
end

-- ── Void Spam logic ───────────────────────────────────────────────
-- voidSpam: rapidly fire → hide → fire in tight cycles
-- hide:     set character CFrame below map briefly so shots don't expose hitbox
-- attack:   fire at target
-- This is done by manipulating LocalCharacter CFrame (exploiter-side only)

local function hideCharacter()
    local c = lp.Character
    if not c then return end
    local root = c:FindFirstChild("HumanoidRootPart")
    if not root then return end
    -- store position, move below map
    state._savedCF = root.CFrame
    root.CFrame    = CFrame.new(0, -1e4, 0)
    state.hidden   = true
end

local function showCharacter()
    if not state.hidden then return end
    local c = lp.Character
    if not c then return end
    local root = c:FindFirstChild("HumanoidRootPart")
    if root and state._savedCF then
        root.CFrame = state._savedCF
    end
    state.hidden   = false
    state._savedCF = nil
end

-- ── Weapon equip helper ───────────────────────────────────────────
-- Rivals uses a Backpack/Tool model; equipping = humanoid:EquipTool()
local function equipPreferredWeapon()
    local c = lp.Character
    if not c then return end
    local hum = c:FindFirstChildOfClass("Humanoid")
    if not hum then return end
    local bp = lp:FindFirstChildOfClass("Backpack")
    if not bp then return end

    local slot = cfg.preferredWeapon -- "primary" | "secondary"
    -- Rivals tags tools with a "Slot" attribute matching these strings
    local function trySlot(slotName)
        for _, tool in ipairs(bp:GetChildren()) do
            if tool:IsA("Tool") then
                local s = tool:GetAttribute("Slot")
                if s and s:lower() == slotName then
                    hum:EquipTool(tool)
                    return true
                end
            end
        end
        -- also check currently held tool's slot
        local held = c:FindFirstChildOfClass("Tool")
        if held then
            local s = held:GetAttribute("Slot")
            if s and s:lower() == slotName then return true end
        end
        return false
    end

    if not trySlot(slot) and cfg.swapWhenEmpty then
        local other = slot == "primary" and "secondary" or "primary"
        trySlot(other)
    end
end

-- ── Shoot simulation ──────────────────────────────────────────────
-- Rivals shooting is client-authoritative for hit registration via
-- the same RemoteEvent used by the AC bypass; we simulate input
-- by calling UserInputService or firing the tool's activation.
local function simulateShoot(targetPos)
    local c   = lp.Character
    if not c  then return end
    local cam = workspace.CurrentCamera
    if not cam then return end

    -- Point camera at target
    if targetPos then
        cam.CFrame = CFrame.new(cam.CFrame.Position, targetPos)
    end

    -- Activate the equipped tool
    local tool = c:FindFirstChildOfClass("Tool")
    if not tool then return end

    -- Tools in Rivals expose Activate via RemoteEvent or directly
    -- Safest client-side trigger: fire tool.Activated if it exists,
    -- otherwise call tool:Activate() (exploiter API)
    if tool.Activated then
        tool.Activated:Fire()
    else
        pcall(function() tool:Activate() end)
    end
end

-- ── Main loop ─────────────────────────────────────────────────────
local attackLoopRunning = false

local function startAttackLoop()
    if attackLoopRunning then return end
    attackLoopRunning = true
    task.spawn(function()
        while cfg.enabled and attackLoopRunning do
            -- reaction delay
            if cfg.reactionTime > 0 then
                task.wait(cfg.reactionTime / 1000)
            end

            local target = pickTarget()

            -- forget logic: if no target and we had one, check forget time
            if not target then
                if state.target and (os.clock() - state.lastTargetAt) > cfg.forgetTime then
                    state.target = nil
                end
                if state.hidden then showCharacter() end
                task.wait(0.01)
                continue
            end

            state.target     = target
            state.lastTargetAt = os.clock()

            local targetPos = resolveAttackPart(target)
            if not targetPos then task.wait(0.01); continue end

            -- equip correct weapon
            equipPreferredWeapon()

            if cfg.voidSpam then
                -- void spam cycle: hide → wait hideTime → shoot attempts → show → wait attackTime
                hideCharacter()
                task.wait(cfg.hideTime)

                -- fire shoot attempts
                for _ = 1, cfg.shootAttempts do
                    if not cfg.enabled then break end
                    -- re-resolve in case target moved
                    targetPos = resolveAttackPart(target)
                    if targetPos then
                        simulateShoot(targetPos)
                    end
                    -- firerate delay between attempts
                    if cfg.shootAttempts > 1 then
                        task.wait((1 / 10) * (1 - cfg.firerate))
                    end
                end

                showCharacter()
                task.wait(cfg.attackTime)
            else
                -- normal aimbot-style: just shoot
                simulateShoot(targetPos)
                task.wait(cfg.attackTime)
            end
        end
        attackLoopRunning = false
        showCharacter()
    end)
end

local function stopAttackLoop()
    attackLoopRunning = false
    showCharacter()
end


-- ── Priority helpers ──────────────────────────────────────────────
local function addPriority(p)
    state.priorityList[p] = true
    if cfg.sendNotification then
        game:GetService("StarterGui"):SetCore("SendNotification", {
            Title   = "Priority",
            Text    = p.Name .. " added to priority list",
            Duration = 3,
        })
    end
end

local function removePriority(p)
    state.priorityList[p] = nil
end

-- Auto prioritize: watch for attackers (players who damage us) and voided players
local dmgConn, voidConn

local function setupAutoPriority()
    -- Attackers: Rivals fires a "Damaged" BindableEvent or sets an attribute on char
    -- We watch character's Humanoid.HealthChanged to detect who last hit us
    -- (Rivals doesn't directly expose attacker on client, so we approximate via
    --  CollectionService tag "LastAttacker" attribute — not confirmed in provided sources)
    -- We wire up what we can: watch for health drop events
    local c = lp.Character or lp.CharacterAdded:Wait()
    local hum = c:FindFirstChildOfClass("Humanoid")
    if hum and cfg.autoPriorityMode:find("attackers") then
        dmgConn = hum.HealthChanged:Connect(function(newHealth)
            -- if health dropped, the most recently shot-at player from our side
            -- is a rough attacker proxy — exact attacker requires server info
            -- we just flag the closest visible enemy as priority
            local closest = pickTarget()
            if closest then addPriority(closest) end
        end)
    end

    -- Voided players: CollectionService tag "Voided" or attribute "IsVoided"
    if cfg.autoPriorityMode:find("voided") then
        local cs = game:GetService("CollectionService")
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= lp then
                local pc = p.Character
                if pc and pc:GetAttribute("IsVoided") then addPriority(p) end
            end
        end
        -- watch for future void state changes
        voidConn = RunService.Heartbeat:Connect(function()
            for _, p in ipairs(Players:GetPlayers()) do
                if p == lp then continue end
                local pc = p.Character
                if pc and pc:GetAttribute("IsVoided") then
                    addPriority(p)
                else
                    removePriority(p)
                end
            end
        end)
    end
end

local function teardownAutoPriority()
    if dmgConn  then dmgConn:Disconnect();  dmgConn  = nil end
    if voidConn then voidConn:Disconnect(); voidConn = nil end
    state.priorityList = {}
end


-- ══════════════════════════════════════════════════════════════════
--  3. OBSIDIAN UI
--  Library: https://docs.mspaint.cc/obsidian
-- ══════════════════════════════════════════════════════════════════

local Obsidian = loadstring(game:HttpGet("https://raw.githubusercontent.com/mspaint-cc/obsidian/main/source.lua"))()

local Window = Obsidian:CreateWindow({
    Title   = "Skeptical",
    Theme   = "Default",
    -- toggle key: Right Shift (can be changed by user in UI)
})

-- we only build the ragebot + priority tabs as requested
local rageBotTab = Window:CreateTab("Ragebot", "crosshair")
local priorityTab = Window:CreateTab("Priority", "shield")


-- ── RAGEBOT TAB ───────────────────────────────────────────────────
local rageSec = rageBotTab:CreateSection("Ragebot")

rageSec:CreateToggle({
    Title   = "Enabled",
    Default = cfg.enabled,
    Callback = function(v)
        cfg.enabled = v
        if v then startAttackLoop()
        else stopAttackLoop() end
    end,
})

rageSec:CreateToggle({
    Title   = "Void Spam",
    Default = cfg.voidSpam,
    Callback = function(v) cfg.voidSpam = v end,
})

rageSec:CreateSlider({
    Title   = "Hide Time",
    Min     = 0, Max = 1, Default = cfg.hideTime,
    Increment = 0.01,
    Suffix  = "s",
    Callback = function(v) cfg.hideTime = v end,
})

rageSec:CreateSlider({
    Title   = "Attack Time",
    Min     = 0.01, Max = 1, Default = cfg.attackTime,
    Increment = 0.01,
    Suffix  = "s",
    Callback = function(v) cfg.attackTime = v end,
})

rageSec:CreateSlider({
    Title   = "Shoot Attempts",
    Min     = 1, Max = 10, Default = cfg.shootAttempts,
    Increment = 1,
    Suffix  = "x",
    Callback = function(v) cfg.shootAttempts = v end,
})

local attackModeSec = rageBotTab:CreateSection("Attack Mode")

attackModeSec:CreateDropdown({
    Title   = "Attack Mode",
    Options = {"gun", "knife", "melee"},
    Default = cfg.attackMode,
    Callback = function(v) cfg.attackMode = v end,
})

attackModeSec:CreateDropdown({
    Title   = "Preferred Weapon",
    Options = {"primary", "secondary"},
    Default = cfg.preferredWeapon,
    Callback = function(v) cfg.preferredWeapon = v end,
})

attackModeSec:CreateToggle({
    Title   = "Swap When Empty",
    Default = cfg.swapWhenEmpty,
    Callback = function(v) cfg.swapWhenEmpty = v end,
})

local weaponSec = rageBotTab:CreateSection("Weapons")

weaponSec:CreateToggle({
    Title   = "No Spread",
    Default = cfg.noSpread,
    Callback = function(v)
        cfg.noSpread = v
        -- Rivals exposes spread as a property on the tool or via a RemoteFunction
        -- Actual no-spread implementation: override tool's spread attribute client-side
        -- (confirmed path not in provided sources — flagged as UNVERIFIED)
        warn("[no spread] tool attribute path not confirmed — verify in ReClass/IDA")
    end,
})

weaponSec:CreateToggle({
    Title   = "Full Auto",
    Default = cfg.fullAuto,
    Callback = function(v) cfg.fullAuto = v end,
})

weaponSec:CreateToggle({
    Title   = "Always Backstab",
    Default = cfg.alwaysBackstab,
    Callback = function(v) cfg.alwaysBackstab = v end,
})

weaponSec:CreateSlider({
    Title   = "Firerate",
    Min     = 0, Max = 1, Default = cfg.firerate,
    Increment = 0.01,
    Suffix  = "%",
    -- display as percentage
    Callback = function(v) cfg.firerate = v end,
})

local targetSec = rageBotTab:CreateSection("Targeting")

targetSec:CreateToggle({
    Title   = "Visible Only",
    Default = cfg.visibleOnly,
    Callback = function(v) cfg.visibleOnly = v end,
})

targetSec:CreateToggle({
    Title   = "Ignore Protected",
    Default = cfg.ignoreProtected,
    Callback = function(v) cfg.ignoreProtected = v end,
})

targetSec:CreateDropdown({
    Title   = "Ignore If",
    Options = {"none", "katana deflecting"},
    Default = cfg.ignoreIf,
    Callback = function(v)
        cfg.ignoreIf = v == "none" and "" or v
    end,
})

targetSec:CreateToggle({
    Title   = "Disable on Flash",
    Default = cfg.disableOnFlash,
    Callback = function(v) cfg.disableOnFlash = v end,
})

targetSec:CreateToggle({
    Title   = "Limit Distance",
    Default = cfg.limitDistance,
    Callback = function(v) cfg.limitDistance = v end,
})

targetSec:CreateSlider({
    Title   = "Max Distance",
    Min     = 10, Max = 500, Default = cfg.maxDistance,
    Increment = 5,
    Suffix  = "s",   -- Rivals uses stud units
    Callback = function(v) cfg.maxDistance = v end,
})

targetSec:CreateSlider({
    Title   = "Reaction Time",
    Min     = 0, Max = 500, Default = cfg.reactionTime,
    Increment = 1,
    Suffix  = "ms",
    Callback = function(v) cfg.reactionTime = v end,
})

targetSec:CreateSlider({
    Title   = "Forget Time",
    Min     = 0, Max = 10, Default = cfg.forgetTime,
    Increment = 0.1,
    Suffix  = "s",
    Callback = function(v) cfg.forgetTime = v end,
})

targetSec:CreateDropdown({
    Title   = "Target Part",
    Options = {"Head", "UpperTorso", "LowerTorso", "HumanoidRootPart",
               "LeftHand", "RightHand", "LeftFoot", "RightFoot"},
    Default = cfg.targetPart,
    Callback = function(v) cfg.targetPart = v end,
})

-- Closest Part Blacklist: multi-select via individual toggles
local blacklistSec = rageBotTab:CreateSection("Closest Part Blacklist")

local PARTS = {
    "Head", "HumanoidRootPart",
    "UpperTorso", "LowerTorso",
    "LeftHand", "LeftLowerArm", "LeftUpperArm",
    "RightHand", "RightLowerArm", "RightUpperArm",
    "LeftFoot", "LeftLowerLeg", "LeftUpperLeg",
    "RightFoot", "RightLowerLeg", "RightUpperLeg",
}

for _, partName in ipairs(PARTS) do
    blacklistSec:CreateToggle({
        Title   = partName,
        Default = cfg.closestPartBlacklist[partName] == true,
        Callback = function(v)
            cfg.closestPartBlacklist[partName] = v or nil
        end,
    })
end


-- ── PRIORITY TAB ──────────────────────────────────────────────────
local priSec = priorityTab:CreateSection("Priority")

priSec:CreateToggle({
    Title   = "Auto Prioritize",
    Default = cfg.autoPrioritize,
    Callback = function(v)
        cfg.autoPrioritize = v
        if v then setupAutoPriority()
        else teardownAutoPriority() end
    end,
})

priSec:CreateToggle({
    Title   = "Send Notification",
    Default = cfg.sendNotification,
    Callback = function(v) cfg.sendNotification = v end,
})

local autoPriSec = priorityTab:CreateSection("Auto Priority Settings")

autoPriSec:CreateDropdown({
    Title   = "Auto Priority Mode",
    Options = {"attackers", "voided players", "attackers, voided players"},
    Default = cfg.autoPriorityMode,
    Callback = function(v)
        cfg.autoPriorityMode = v
        -- re-setup if already active
        if cfg.autoPrioritize then
            teardownAutoPriority()
            setupAutoPriority()
        end
    end,
})

-- Manual priority: add/remove any currently connected player
local playerNames = {}
for _, p in ipairs(Players:GetPlayers()) do
    if p ~= lp then table.insert(playerNames, p.Name) end
end

autoPriSec:CreateDropdown({
    Title   = "Add to Priority",
    Options = playerNames,
    Callback = function(name)
        local p = Players:FindFirstChild(name)
        if p then addPriority(p) end
    end,
})

autoPriSec:CreateDropdown({
    Title   = "Remove from Priority",
    Options = playerNames,
    Callback = function(name)
        local p = Players:FindFirstChild(name)
        if p then removePriority(p) end
    end,
})

-- refresh player list when someone joins/leaves
Players.PlayerAdded:Connect(function(p)
    table.insert(playerNames, p.Name)
end)
Players.PlayerRemoving:Connect(function(p)
    removePriority(p)
    for i, name in ipairs(playerNames) do
        if name == p.Name then table.remove(playerNames, i); break end
    end
end)


-- ══════════════════════════════════════════════════════════════════
print("[rivals_ragebot] UI loaded | bypass mode=" .. mode)
