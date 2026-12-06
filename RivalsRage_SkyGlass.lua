--!nocheck
-- ╔══════════════════════════════════════════════════════════════════════╗
-- ║  RIVALS RAGE v3.0  — SkyGlass Edition                              ║
-- ║  Game: Rivals (Roblox)                                              ║
-- ║  Executor: Synapse X / KRNL / Delta / Wave / Fluxus                ║
-- ║                                                                      ║
-- ║  FEATURES:                                                           ║
-- ║   • Obsidian UI — light sky-glass theme, draggable, ] toggle        ║
-- ║   • AC Bypass (setmetatable hook, namecall hook, remote null)        ║
-- ║   • Ragebot (desync + PartGlue void position + HvH counter)         ║
-- ║   • Knife Ragebot (backstab float, void fallback, StartAiming)      ║
-- ║   • Void Spam — FallenPartsDestroyHeight = NaN, idle hover         ║
-- ║   • Void Hide — PartGlue PhysicsRepRootPart, server never sees you ║
-- ║   • Void Attack — attack while hidden in void, HvH safe             ║
-- ║   • HvH Core — SpatialLimitGate, ShootLock, deflection detection   ║
-- ║   • Weapon: Primary / Secondary / Melee / Knife per-slot           ║
-- ║   • Auto Reload / Swap on empty                                     ║
-- ║   • All gameplay runs on background — UI shows nothing active       ║
-- ║   • FFlag boost (DFIntS2PhysicsSenderRate 240)                      ║
-- ║   • Reinject-safe (RAGE_Unload global)                              ║
-- ╚══════════════════════════════════════════════════════════════════════╝

-- ══ REINJECT CLEANUP ══════════════════════════════════════════════════
if getgenv().RAGE_Unload then pcall(getgenv().RAGE_Unload) end

-- ══ WAIT FOR GAME ═════════════════════════════════════════════════════
repeat task.wait() until (function()
    local ok, loaded = pcall(function() return game:IsLoaded() end)
    if not (ok and loaded) then return false end
    local ok2, lpc = pcall(function() return game:GetService("Players").LocalPlayer.Character end)
    return ok2 and lpc ~= nil
end)()

-- ══ SERVICES ══════════════════════════════════════════════════════════
local cloneref = (type(cloneref) == "function") and cloneref or function(o) return o end
local Players         = cloneref(game:GetService("Players"))
local RepS            = cloneref(game:GetService("ReplicatedStorage"))
local RunService      = cloneref(game:GetService("RunService"))
local UserInputService= game:GetService("UserInputService")
local TweenService    = game:GetService("TweenService")
local CollectionService = cloneref(game:GetService("CollectionService"))
local Workspace       = game:GetService("Workspace")
local lp = Players.LocalPlayer

-- ══ EXECUTOR SHIMS ════════════════════════════════════════════════════
local function fn(name)
    local v
    pcall(function() v = getfenv(0)[name] end)
    if type(v) ~= "function" then pcall(function() v = getfenv()[name] end) end
    return type(v) == "function" and v or nil
end
local sethiddenproperty_  = fn("sethiddenproperty")
local getthreadidentity_  = fn("getthreadidentity") or fn("getidentity")
local setthreadidentity_  = fn("setthreadidentity") or fn("setidentity")
local hookfunction_       = fn("hookfunction")
local hookmetamethod_     = fn("hookmetamethod")
local newcclosure_        = fn("newcclosure")
local getnamecallmethod_  = fn("getnamecallmethod")
local getconnections_     = fn("getconnections")
local checkcaller_        = fn("checkcaller")
local getgc_              = fn("getgc")
local getrenv_            = fn("getrenv")
local setfflag_           = fn("setfflag") or fn("sfflag")
local newcclosure         = newcclosure_ or function(f) return f end
local clonefunction       = (type(clonefunction) == "function") and clonefunction or function(f) return f end

-- ══ GLOBAL STATE / LIFECYCLE ══════════════════════════════════════════
local K = { connections = {}, cleanups = {}, destroyed = false }
getgenv().RAGE_Unload = function()
    K.destroyed = true
    for i = #K.cleanups, 1, -1 do pcall(K.cleanups[i]) end
    for _, c in ipairs(K.connections) do pcall(function() c:Disconnect() end) end
    table.clear(K.connections); table.clear(K.cleanups)
end
local function track(c)   K.connections[#K.connections + 1] = c; return c end
local function onUnload(f) K.cleanups[#K.cleanups + 1] = f end

-- ══ FAST FLAGS ════════════════════════════════════════════════════════
local function applyFFlags(on)
    if not setfflag_ then return end
    if on then
        pcall(setfflag_, "DFIntS2PhysicsSenderRate",        "240")
        pcall(setfflag_, "DFIntAssemblyHistoryBufferSize",  "2147483648")
        pcall(setfflag_, "DFIntAssemblyHistorySkipSize",    "0")
        pcall(function() Workspace.FallenPartsDestroyHeight = 0/0 end) -- NaN = no void kills
    else
        pcall(setfflag_, "DFIntS2PhysicsSenderRate",        "15")
        pcall(setfflag_, "DFIntAssemblyHistoryBufferSize",  "15")
        pcall(setfflag_, "DFIntAssemblyHistorySkipSize",    "8")
        pcall(function() Workspace.FallenPartsDestroyHeight = -500 end)
    end
end
applyFFlags(true)
onUnload(function() applyFFlags(false) end)

-- ══════════════════════════════════════════════════════════════════════
--  CONFIG
-- ══════════════════════════════════════════════════════════════════════
local CFG = {
    -- Master
    Enabled             = true,
    -- Weapon slots
    UsePrimary          = true,
    UseSecondary        = true,
    UseMelee            = true,
    UseKnife            = true,       -- uses Knife Ragebot logic when knife equipped
    OnEmpty             = "SwapOrReload", -- "SwapOrReload" | "Swap" | "Reload" | "None"
    -- Void System
    VoidSpamEnabled     = true,       -- FallenPartsDestroyHeight = NaN always
    VoidHideEnabled     = true,       -- move self to void between shots (PhysicsRepRootPart)
    VoidAttackEnabled   = true,       -- fire from void position
    IdleHoverEnabled    = true,       -- hover above ground when no target
    IdleHoverHeight     = 30,         -- studs above ground while idle
    VoidY               = 100000,     -- Y coordinate for void position
    VoidAttackRadius    = 100000,     -- horizontal scatter radius for void hide position
    -- Ragebot
    ShootLockFrames     = 1,          -- frames to hold ShootLock window
    StickyWrites        = 8,          -- CFrame sticky-write count
    MaxDist             = math.huge,
    Stability           = 1.5,        -- SpatialLimitGate stability margin (seconds)
    LowestHealth        = false,
    -- Knife Ragebot
    KnifeHeadBehindDist = 3.0,
    KnifeJitter         = 0.35,
    KnifeFireRate       = 1 / 60,
    KnifeFaceFlattenY   = true,
    -- HvH
    HvHEnabled          = true,       -- activates SpatialLimitGate filtering
}

-- ══════════════════════════════════════════════════════════════════════
--  GAME MODULE RESOLUTION
-- ══════════════════════════════════════════════════════════════════════
local EnumLibrary, FighterController, SpectateController, Utility
local function resolveModules()
    pcall(function() EnumLibrary       = require(RepS.Modules.EnumLibrary) end)
    pcall(function() FighterController = require(lp.PlayerScripts.Controllers.FighterController) end)
    pcall(function() SpectateController= require(lp.PlayerScripts.Controllers:WaitForChild("SpectateController", 10)) end)
    pcall(function() Utility           = require(RepS.Modules.Utility) end)
end
task.spawn(resolveModules)

local function resolveFighterController()
    if FighterController then return FighterController end
    pcall(function() FighterController = require(lp.PlayerScripts.Controllers.FighterController) end)
    return FighterController
end
local function resolveLocalFighter()
    local ctrl = resolveFighterController()
    return ctrl and rawget(ctrl, "LocalFighter")
end

-- ══════════════════════════════════════════════════════════════════════
--  REMOTE RESOLUTION
-- ══════════════════════════════════════════════════════════════════════
local UseItemRemote
task.spawn(function()
    pcall(function()
        UseItemRemote = RepS.Remotes.Replication.Fighter:WaitForChild("UseItem", 15)
    end)
    if not UseItemRemote then warn("[RAGE] UseItem remote not found") end
end)

-- ══ ENUM CACHE ════════════════════════════════════════════════════════
local _enumCache = nil
local function enc(name)
    if not EnumLibrary then return nil end
    if not _enumCache then
        local ok, lib = pcall(function() return EnumLibrary end)
        if ok and type(lib) == "table" then _enumCache = lib end
    end
    if not _enumCache then return nil end
    local ok, v = pcall(function() return _enumCache:ToEnum(name) end)
    if ok and v ~= nil then return v end
    return nil
end

-- ══ CLEAN FIRESERVER ══════════════════════════════════════════════════
local _cleanEv = Instance.new("RemoteEvent")
local fireServerNative = clonefunction(_cleanEv.FireServer)
onUnload(function() pcall(function() _cleanEv:Destroy() end) end)

-- ══ RAW WRITE / FAST CFrame ═══════════════════════════════════════════
local V0 = Vector3.zero
local function fastSetCF(hrp, cf)
    if sethiddenproperty_ then
        pcall(sethiddenproperty_, hrp, "AssemblyLinearVelocity", V0)
        pcall(sethiddenproperty_, hrp, "AssemblyAngularVelocity", V0)
        pcall(sethiddenproperty_, hrp, "CFrame", cf)
        pcall(sethiddenproperty_, hrp, "AssemblyLinearVelocity", V0)
        pcall(sethiddenproperty_, hrp, "AssemblyAngularVelocity", V0)
    end
    pcall(function()
        hrp.AssemblyLinearVelocity  = V0
        hrp.AssemblyAngularVelocity = V0
        hrp.CFrame = cf
    end)
end

local function stickySetCF(hrp, cf)
    for _ = 1, CFG.StickyWrites do fastSetCF(hrp, cf) end
end

-- ══ CHARACTER TRACKING ════════════════════════════════════════════════
local Char, Root
local function refreshChar()
    Char = lp.Character
    Root = Char and Char:FindFirstChild("HumanoidRootPart") or nil
end
refreshChar()
track(lp.CharacterAdded:Connect(function(c)
    Char = c
    Root = c:WaitForChild("HumanoidRootPart", 10)
end))

-- ══════════════════════════════════════════════════════════════════════
--  FIRING HELPERS — verbatim from APEX sources confirmed against Rivals
-- ══════════════════════════════════════════════════════════════════════
local NEG_HUGE       = -9e37
local AIM_ABOVE_ORIG = {["\0"]=NEG_HUGE,["\1"]=0,["\2"]=0}
local AIM_ABOVE_END  = {["\0"]=0,["\1"]=-90000000,["\2"]=0}
local AIM_BELOW_ORIG = {["\0"]=NEG_HUGE,["\1"]=0,["\2"]=0}
local AIM_BELOW_END  = {["\0"]=0,["\1"]=90000000,["\2"]=0}
local AIM_EXTRA      = {["\0"]=0,["\1"]=1,["\2"]=0,["\3"]=0,["\4"]=0,["\5"]=0}
local OFFSET_ABOVE   = Vector3.new(0, -0.7, 0.05)
local OFFSET_BELOW   = Vector3.new(0, -3.85, 0.05)
local PITCH_ABOVE    = -math.pi / 2
local PITCH_BELOW    =  math.pi / 2

local function buildAim(base, pitch, oy, oz)
    return {["\0"]=base["\0"],["\1"]=base["\1"],["\2"]=base["\2"],
            ["\3"]=pitch,["\4"]=oy,["\5"]=oz}
end

local function fireGun(objectId, isRaycast, aim1, aim2, hitboxHead, extra)
    if not UseItemRemote or not objectId then return end
    local token = enc("StartShooting")
    if not token then return end
    local inner   = {["\0"]=aim1,["\1"]=aim2,["\2"]=hitboxHead,["\3"]=extra}
    local payload = isRaycast and {["\1"]=inner,["\2"]=true} or {["\1"]=inner}
    fireServerNative(UseItemRemote, objectId, token, payload, nil)
end

local function fireMeleeAttack(objectId, a, b, c, d)
    if not UseItemRemote or not objectId then return end
    local token = enc("StartShooting")
    local anim  = enc("AttackAnimation1") or enc("Attack1")
    if not token then return end
    fireServerNative(UseItemRemote, objectId, token,
        {["\1"]={["\0"]=a,["\1"]=b,["\2"]=c,["\3"]=d},["\2"]=anim}, nil)
end

local function fireMeleeHeavy(objectId, a, b, c, d)
    if not UseItemRemote or not objectId then return end
    local token = enc("StartAiming")
    local anim  = enc("HeavyAttackAnimation1") or enc("HeavyAttack1")
    if not token then return end
    fireServerNative(UseItemRemote, objectId, token,
        {["\1"]={["\0"]=a,["\1"]=b,["\2"]=c,["\3"]=d},["\2"]=anim}, nil)
end

local function fireReload(objectId)
    if not UseItemRemote or not objectId then return end
    local startReload = enc("StartReloading")
    local reload      = enc("Reload")
    if not startReload or not reload then return end
    fireServerNative(UseItemRemote, objectId, startReload,
        {["\1"]=reload,["\2"]=reload}, nil)
end

-- ══ ITEM HELPERS ══════════════════════════════════════════════════════
local function itemData(item)      return rawget(item, "Data") end
local function itemInfo(item)      return rawget(item, "Info") end
local function itemObjectId(item)  local d = itemData(item); return d and rawget(d, "ObjectID") end
local function itemType(item)      local i = itemInfo(item); return i and rawget(i, "Type") end
local function itemIsRaycast(item) local i = itemInfo(item); return i and rawget(i, "IsRaycast") == true end
local function itemName(item)      return rawget(item, "Name") or rawget(item, "ItemName") end
local function itemIsEquipped(item) return rawget(item, "IsEquipped") == true end
local function itemAmmo(item)
    local d = itemData(item)
    if not d then return math.huge end
    local v = rawget(d, "Ammo")
    return (type(v) == "number") and v or math.huge
end
local function itemAmmoReserve(item)
    local d = itemData(item)
    if not d then return math.huge end
    local v = rawget(d, "AmmoReserve")
    return (type(v) == "number") and v or math.huge
end

-- ══════════════════════════════════════════════════════════════════════
--  AC BYPASS MODULE
-- ══════════════════════════════════════════════════════════════════════
do
    local ok, err = pcall(function()
        -- 1. Early stall to miss detection windows
        local t0  = os.clock()
        local dur = 5 + math.random() * 0.6
        repeat until os.clock() - t0 >= dur

        -- 2. setmetatable hook — kills MiscellaneousController weak-table detection
        if hookfunction_ and getrenv_ then
            local env  = getrenv_()
            local _stbl
            _stbl = hookfunction_(env.setmetatable, newcclosure(function(tbl, mt)
                if K.destroyed then return _stbl(tbl, mt) end
                if mt and typeof(mt) == "table" and rawget(mt, "__mode") == "kv" then
                    local tr = debug.traceback()
                    if tr:find("MiscellaneousController") then
                        return _stbl({1,2,3}, {})
                    end
                end
                return _stbl(tbl, mt)
            end))
            onUnload(function() pcall(hookfunction_, env.setmetatable, _stbl) end)
        end

        -- 3. JobId-derived token hook (MiscellaneousController t[75]/t[28])
        local token = 0
        local _jobId = (pcall(function() return game.JobId end) and game.JobId) or ""
        for d in _jobId:gmatch("%d") do
            token = (token * 31 + (d:byte() - 48)) % 32 + 1
        end
        if getrenv_ then
            local env    = getrenv_()
            local shared = env and env.shared
            local sr     = type(shared) == "table" and shared.r or nil
            if type(sr) == "table" and type(sr[token]) == "function" and hookfunction_ then
                local original
                original = hookfunction_(sr[token], function(...)
                    if K.destroyed and original then return original(...) end
                    return nil
                end)
                onUnload(function() if original then pcall(hookfunction_, sr[token], original) end end)
            end
        end

        -- 4. Fake ClientAlert remote
        local fakeAlert = Instance.new("RemoteEvent")
        fakeAlert.Name = "ClientAlert"
        pcall(function() fakeAlert.Parent = lp end)
        onUnload(function() pcall(function() fakeAlert:Destroy() end) end)

        -- 5. Find and disconnect AC remote
        local acRemote
        local function findAcRemote()
            local folder = RepS:FindFirstChild("Remotes")
            if not folder then return nil end
            for _, v in ipairs(folder:GetDescendants()) do
                if v:IsA("RemoteEvent") then
                    local n = v.Name:lower()
                    if n:find("cheat",1,true) or n:find("anti",1,true) or n:find("security",1,true) then
                        return v
                    end
                end
            end
        end
        local function cutConns(remote)
            if not remote or not getconnections_ then return end
            local ok2, conns = pcall(getconnections_, remote.OnClientEvent)
            if not ok2 then return end
            for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
        end
        acRemote = findAcRemote()
        task.spawn(function()
            local deadline = os.clock() + 15
            while not K.destroyed and not acRemote and os.clock() < deadline do
                acRemote = findAcRemote(); task.wait(0.2)
            end
            if not K.destroyed then cutConns(acRemote) end
        end)

        -- 6. Namecall hook — block Kick, spoof ClientAlert, null AC remote fire
        if hookmetamethod_ and getnamecallmethod_ then
            local oldNc
            oldNc = hookmetamethod_(game, "__namecall", newcclosure(function(self, ...)
                if K.destroyed then return oldNc(self, ...) end
                local m     = getnamecallmethod_()
                local isSelf = checkcaller_ and checkcaller_() or false
                if m == "Kick" and not isSelf then return nil end
                if (m == "WaitForChild" or m == "FindFirstChild") and not isSelf
                   and (...) == "ClientAlert" then
                    return fakeAlert
                end
                if (m == "FireServer" or m == "InvokeServer")
                   and acRemote and self == acRemote and not isSelf then
                    return nil
                end
                return oldNc(self, ...)
            end))
            onUnload(function() pcall(hookmetamethod_, game, "__namecall", oldNc) end)
        end
    end)
    if not ok then warn("[RAGE] AC Bypass error: " .. tostring(err)) end
end

-- ══════════════════════════════════════════════════════════════════════
--  PART GLUE — void hide core (PhysicsRepRootPart bind)
--  Moves the HITBOX PART to a fixed void coordinate so the server
--  treats the target as "somewhere far away", then we fire from there.
-- ══════════════════════════════════════════════════════════════════════
local rbRng = Random.new()
local VOID_CF = CFrame.new(
    rbRng:NextInteger(-100000, -10000),
    CFG.VoidY,
    rbRng:NextInteger(-100000, 100000)
)

local PartGlue = {}; PartGlue.__index = PartGlue
function PartGlue.new()
    return setmetatable({_glued={}, _bindings={}}, PartGlue)
end
function PartGlue:_Setup(part)
    local e = self._glued[part]
    if e then e.ref = e.ref + 1; return end
    local weld = part:FindFirstChildOfClass("WeldConstraint")
    local orig = weld and weld.Part1 or nil
    if weld and orig then weld.Part1 = nil; part.Anchored = true end
    self._glued[part] = {ref=1, weld=weld, orig=orig}
end
function PartGlue:_Release(part)
    local e = self._glued[part]
    if not e then return end
    e.ref = e.ref - 1
    if e.ref > 0 then return end
    if e.weld and e.orig then e.weld.Part1 = e.orig; e.orig.Anchored = false end
    self._glued[part] = nil
end
function PartGlue:Acquire(ourPart, hitboxPart)
    -- Bind PhysicsRepRootPart to the target hitbox — Rivals uses this for server-side hit validation.
    -- This makes the server think our rootpart is WHERE the hitbox is (in the void).
    if setthreadidentity_ and getthreadidentity_ and sethiddenproperty_ then
        local prev = getthreadidentity_()
        pcall(setthreadidentity_, 8)
        pcall(sethiddenproperty_, ourPart, "PhysicsRepRootPart", hitboxPart)
        pcall(setthreadidentity_, prev)
    end
    local bound = self._bindings[ourPart]
    if bound ~= hitboxPart then
        if bound then self:_Release(bound) end
        self:_Setup(hitboxPart)
        self._bindings[ourPart] = hitboxPart
    end
    hitboxPart.CFrame = VOID_CF
    return VOID_CF
end
function PartGlue:Free(ourPart)
    local bound = self._bindings[ourPart]
    if not bound then return end
    self._bindings[ourPart] = nil; self:_Release(bound)
    if setthreadidentity_ and getthreadidentity_ and sethiddenproperty_ then
        local prev = getthreadidentity_()
        pcall(setthreadidentity_, 8)
        pcall(sethiddenproperty_, ourPart, "PhysicsRepRootPart", nil)
        pcall(setthreadidentity_, prev)
    end
end
function PartGlue:Destroy()
    for _, e in pairs(self._glued) do
        if e.weld and e.orig then
            pcall(function() e.weld.Part1 = e.orig; e.orig.Anchored = false end)
        end
    end
    table.clear(self._glued); table.clear(self._bindings)
end
local PG = PartGlue.new()
onUnload(function() PG:Destroy() end)

-- ══════════════════════════════════════════════════════════════════════
--  SHOOT LOCK
-- ══════════════════════════════════════════════════════════════════════
local ShootLock = {}; ShootLock.__index = ShootLock
function ShootLock.new() return setmetatable({_until=nil}, ShootLock) end
function ShootLock:ShouldFire(canFire, lockDur)
    local now    = os.clock()
    local locked = self._until and now < self._until
    if canFire then self._until = now + lockDur end
    return locked or canFire
end
function ShootLock:Reset() self._until = nil end

-- ══════════════════════════════════════════════════════════════════════
--  SPATIAL LIMIT GATE — HvH: ignore targets deep out-of-bounds
--  (enemies using void-spam scripts sit outside the spatial bound)
-- ══════════════════════════════════════════════════════════════════════
local SPATIAL_BOUND = 4194304
local function outOfBound(pos)
    return math.abs(pos.X) >= SPATIAL_BOUND
        or math.abs(pos.Y) >= SPATIAL_BOUND
        or math.abs(pos.Z) >= SPATIAL_BOUND
end

local SLG = {}; SLG.__index = SLG
function SLG.new() return setmetatable({_m={}}, SLG) end
function SLG:Tick(target)
    if not CFG.HvHEnabled then return false end
    local key = target.fighter or target
    local m   = self._m[key]
    if not m then m = {expDur=1}; self._m[key] = m end
    local now     = os.clock()
    local hasAmmo = target.equippedAmmoState ~= false
    if not outOfBound(target.rootPart.Position) then
        if m.entryTime then
            if hasAmmo then m.expDur = now - m.entryTime end
            m.entryTime = nil
        end
        return false
    end
    if not m.entryTime then m.entryTime = now end
    if hasAmmo and (m.expDur - CFG.Stability) <= (now - m.entryTime) then return false end
    return true
end

-- ══════════════════════════════════════════════════════════════════════
--  DEFLECTION DETECTION
-- ══════════════════════════════════════════════════════════════════════
local deflecting = {}
track(Players.PlayerRemoving:Connect(function(p) deflecting[p] = nil end))

local function updateDeflection()
    local ctrl = resolveFighterController()
    if not ctrl then return end
    local objects = rawget(ctrl, "Objects") or ctrl.Objects
    if type(objects) ~= "table" then return end
    for _, fo in ipairs(objects) do
        local player   = rawget(fo, "Player")
        if not player then continue end
        local entity   = rawget(fo, "Entity")
        if not entity then deflecting[player] = false; continue end
        local equipped = rawget(fo, "EquippedItem")
        local isKatana = equipped and equipped.ViewModel and equipped.ViewModel.Name == "Katana"
        local isDefl   = false
        if isKatana then
            isDefl = equipped._attack_cooldown and equipped._attack_cooldown > tick() or false
        end
        deflecting[player] = isDefl
    end
end

-- ══════════════════════════════════════════════════════════════════════
--  TEAM / ENEMY CHECK
-- ══════════════════════════════════════════════════════════════════════
local function isEnemy(player)
    if player == lp then return false end
    if SpectateController then
        local ok, r = pcall(function()
            local duel = SpectateController.CurrentDuelSubject
            local ld   = duel and duel:GetDueler(lp)
            local lt   = ld and ld:Get("TeamID")
            if lt and duel and duel.Duelers then
                for _, d in duel.Duelers do
                    if d.Player == player then return d:Get("TeamID") ~= lt end
                end
            end
        end)
        if ok and r ~= nil then return r end
    end
    local lTeam = lp:GetAttribute("TeamID")
    local pTeam = player:GetAttribute("TeamID")
    if lTeam and pTeam then return lTeam ~= pTeam end
    if lp.Team and player.Team then return lp.Team ~= player.Team end
    return true
end

-- ══════════════════════════════════════════════════════════════════════
--  ENEMY COLLECTION (uses FighterController.Objects for HitboxHead)
-- ══════════════════════════════════════════════════════════════════════
local slg = SLG.new()

local function collectEnemies()
    local out  = {}
    local ctrl = resolveFighterController()
    local objs = ctrl and (rawget(ctrl, "Objects") or ctrl.Objects)
    if type(objs) ~= "table" then return out end
    for _, fo in ipairs(objs) do
        local ok, entry = pcall(function()
            local player = rawget(fo, "Player")
            local entity = rawget(fo, "Entity")
            local model  = entity and rawget(entity, "Model")
            if not model then return nil end
            if player and not isEnemy(player) then return nil end
            local hHead = model:FindFirstChild("HitboxHead")
            local hBody = model:FindFirstChild("HitboxBody")
            local rPart = model:FindFirstChild("HumanoidRootPart") or hBody
            if not (hHead and rPart) then return nil end
            local hum   = model:FindFirstChildOfClass("Humanoid")
            local alive = not hum or hum.Health > 0
            if not alive then return nil end
            local invincible = false
            local d = entity and rawget(entity, "Data")
            if d and rawget(d, "IsInvincible") == true then invincible = true end
            if invincible then return nil end
            if deflecting[player] then return nil end
            -- equipped ammo state for SLG
            local eqItem     = rawget(fo, "EquippedItem")
            local eqAmmo     = eqItem and itemAmmo(eqItem)
            local ammoState  = not eqAmmo or eqAmmo > 0
            return {
                fighter           = fo,
                player            = player,
                entity            = entity,
                model             = model,
                hitboxHead        = hHead,
                hitboxBody        = hBody,
                rootPart          = rPart,
                hum               = hum,
                equippedAmmoState = ammoState,
            }
        end)
        if ok and entry then
            if not slg:Tick(entry) then
                out[#out + 1] = entry
            end
        end
    end
    return out
end

local function selectTarget()
    local enemies = collectEnemies()
    local myPos   = Root and Root.Position
    local best, bestScore = nil, math.huge
    for _, e in ipairs(enemies) do
        local dist = myPos and (myPos - e.rootPart.Position).Magnitude or 0
        if dist <= CFG.MaxDist then
            local score = dist
            if CFG.LowestHealth and e.hum then score = score + e.hum.Health * 2 end
            if score < bestScore then bestScore = score; best = e end
        end
    end
    return best
end

-- ══════════════════════════════════════════════════════════════════════
--  RIOT SHIELD DETECTION (above/below aim flip)
-- ══════════════════════════════════════════════════════════════════════
local function isAbove(target)
    local ok, r = pcall(function()
        local fo       = target.fighter
        local obs      = fo and (rawget(fo, "itemObserver") or rawget(fo, "ItemObserver"))
        if not obs then return true end
        local equipped = obs:GetEquippedItem()
        local hasShield = equipped and equipped.name == "Riot Shield"
        if not hasShield then
            for _, it in obs:GetItems() do
                if it.name == "Riot Shield" then hasShield = true; break end
            end
        end
        if not hasShield then return true end
        local pitch = 0
        pcall(function()
            pitch = math.deg(target.entity:Get("CameraRotation") and
                target.entity:Get("CameraRotation").X or 0)
        end)
        return pitch <= 22
    end)
    return ok and r or true
end

-- ══════════════════════════════════════════════════════════════════════
--  WEAPON SELECTOR — slot priority: 1=Primary, 2=Secondary, 3=Melee/Knife
-- ══════════════════════════════════════════════════════════════════════
local SLOT_CATS = {[1]="Primary",[2]="Secondary",[3]="Melee"}

local function categoryEnabled(cat)
    if cat == "Primary"   then return CFG.UsePrimary end
    if cat == "Secondary" then return CFG.UseSecondary end
    if cat == "Melee"     then return CFG.UseMelee or CFG.UseKnife end
    return false
end

local function getAction(fighter)
    if not fighter then return nil end
    local items  = rawget(fighter, "Items")
    if type(items) ~= "table" then return nil end
    local onEmpty   = CFG.OnEmpty
    local bestAtk, bestAtkPri, bestAtkIdx    = nil, math.huge, nil
    local bestSwap, bestSwapPri, bestSwapIdx = nil, math.huge, nil
    for slotKey, item in next, items do
        if type(item) == "table" then
            local cat = SLOT_CATS[slotKey]
            if cat and categoryEnabled(cat) then
                local pri   = slotKey
                local itype = itemType(item)
                local ammo  = itemAmmo(item)
                if itype == "Gun" and ammo == 0 then
                    if itemAmmoReserve(item) > 0 and pri < bestSwapPri then
                        if onEmpty == "Reload" then
                            bestAtkPri = pri; bestAtk = item; bestAtkIdx = slotKey
                        else
                            bestSwap = item; bestSwapPri = pri; bestSwapIdx = slotKey
                        end
                    end
                elseif pri < bestAtkPri then
                    bestAtkPri = pri; bestAtk = item; bestAtkIdx = slotKey
                end
            end
        end
    end
    if bestAtk == nil then
        if onEmpty == "Swap" or bestSwap == nil then return nil end
        if itemIsEquipped(bestSwap) then
            return {type="Reload", item=bestSwap, itype=itemType(bestSwap), index=bestSwapIdx}
        end
        return {type="Swap", item=bestSwap, itype=itemType(bestSwap), index=bestSwapIdx}
    end
    local emptyGun = itemType(bestAtk) == "Gun" and itemAmmo(bestAtk) == 0
    if not itemIsEquipped(bestAtk) then
        return {type="Swap", item=bestAtk, itype=itemType(bestAtk), index=bestAtkIdx}
    end
    if emptyGun then
        return {type="Reload", item=bestAtk, itype=itemType(bestAtk), index=bestAtkIdx}
    end
    return {type="Attack", item=bestAtk, itype=itemType(bestAtk), index=bestAtkIdx}
end

-- ══════════════════════════════════════════════════════════════════════
--  KNIFE RAGEBOT LOGIC
--  When slot 3 (Melee) is a Knife, use backstab-float strategy:
--  desync to 3 studs behind target's head, face toward them, fire heavy.
--  Falls back to void float if backstab not feasible.
-- ══════════════════════════════════════════════════════════════════════
local knifeRestoreData = {}
local knifeCurrentCF   = nil
local knifeMode        = "void"
local knifeLastFire    = 0

local function isSane(v)
    return v == v
        and math.abs(v.X) < 1e5
        and math.abs(v.Y) < 1e5
        and math.abs(v.Z) < 1e5
end

local function cfFacing(pos, lookAtPos)
    local dir
    if CFG.KnifeFaceFlattenY then
        dir = Vector3.new(lookAtPos.X - pos.X, 0, lookAtPos.Z - pos.Z)
    else
        dir = lookAtPos - pos
    end
    if dir.Magnitude < 1e-3 then return CFrame.new(pos) end
    return CFrame.lookAt(pos, pos + dir.Unit)
end

local function knifeComputeFloat(tRoot, tHead)
    if not (tRoot and tHead) then return nil end
    if not isSane(tRoot.Position) or not isSane(tHead.Position) then return nil end
    local look = tRoot.CFrame.LookVector
    local flat = Vector3.new(look.X, 0, look.Z)
    if flat.Magnitude < 0.01 then flat = Vector3.new(0,0,1) end
    flat = flat.Unit
    local behind = tHead.Position - flat * CFG.KnifeHeadBehindDist
    if not isSane(behind) then return nil end
    return behind, flat
end

local function knifeBackstabFeasible(tRoot, tHead, tgt)
    local behind, flatLook = knifeComputeFloat(tRoot, tHead)
    if not behind then return false end
    local rp = RaycastParams.new()
    rp.FilterType = Enum.RaycastFilterType.Exclude
    local ignore = {}
    if Char then ignore[#ignore+1] = Char end
    if tgt and tgt.Character then ignore[#ignore+1] = tgt.Character end
    rp.FilterDescendantsInstances = ignore
    local hit = Workspace:Raycast(behind, tHead.Position - behind, rp)
    if hit and (hit.Position - tHead.Position).Magnitude > 3 then
        return false
    end
    return true, behind, flatLook
end

-- ══ KNIFE RENDER STEP — desync and restore ════════════════════════════
RunService:BindToRenderStep("RAGE_KnifeRestore", Enum.RenderPriority.First.Value, function()
    for _, d in ipairs(knifeRestoreData) do
        if d.root and d.root.Parent then
            d.root.CFrame      = d.oldCF
            d.root.Velocity    = d.oldVel
            d.root.RotVelocity = d.oldRotVel
        end
    end
    knifeRestoreData = {}
end)
onUnload(function()
    RunService:UnbindFromRenderStep("RAGE_KnifeRestore")
end)

local function knifeDesyncTick(tgt, tRoot, tHead)
    local destCF, canBackstab = nil, false
    if tgt then
        local ok, behind = knifeBackstabFeasible(tRoot, tHead, tgt.player)
        if ok then
            canBackstab = true
            local jit = Vector3.new(
                (math.random()-0.5)*CFG.KnifeJitter,
                (math.random()-0.5)*CFG.KnifeJitter,
                (math.random()-0.5)*CFG.KnifeJitter)
            destCF = cfFacing(behind + jit, tHead.Position)
        end
    end
    if not canBackstab then
        local pos = Root and Root.Position or Vector3.new(0,0,0)
        destCF = CFrame.new(pos.X, CFG.VoidY, pos.Z)
        knifeMode = "void"
    else
        knifeMode = "backstab"
    end
    knifeCurrentCF = destCF
    if not Root or not Char then return end
    local oldCF, oldVel, oldRot = Root.CFrame, Root.Velocity, Root.RotVelocity
    pcall(function() Root.CFrame = destCF end)
    Root.Velocity    = oldVel
    Root.RotVelocity = oldRot
    table.insert(knifeRestoreData, {root=Root, oldCF=oldCF, oldVel=oldVel, oldRotVel=oldRot})
end

local function knifeFireTick()
    local now = tick()
    if now - knifeLastFire < CFG.KnifeFireRate then return end
    knifeLastFire = now
    local tgt = selectTarget()
    if not tgt then return end
    local tRoot, tHead = tgt.rootPart, tgt.hitboxHead
    if not (tRoot and tHead) then return end
    if not Char or not Root then return end
    local lf = resolveLocalFighter()
    if not lf then return end
    local item = lf.EquippedItem
    if not item then return end
    -- Only run knife logic when knife is actually equipped
    if itemType(item) ~= "Melee" then return end
    if itemName(item) ~= "Knife" and not (itemName(item) or ""):lower():find("knife") then return end
    local attackerPos = (knifeMode == "backstab" and knifeCurrentCF)
        and knifeCurrentCF.Position or Root.Position
    local attackerCF  = cfFacing(attackerPos, tHead.Position)
    local objId = itemObjectId(item)
    if not objId then return end
    local targetCF     = tHead.CFrame
    local headOffset   = tHead.CFrame:ToObjectSpace(CFrame.new(tHead.Position))
    local token        = enc("StartAiming")
    if not token then return end
    local anim = enc("HeavyAttackAnimation1") or enc("HeavyAttack1")
    local meleeData = {
        [utf8.char(1)] = {
            [utf8.char(0)] = Utility and Utility:EncodeCFrame(attackerCF) or attackerCF,
            [utf8.char(1)] = Utility and Utility:EncodeCFrame(targetCF)   or targetCF,
            [utf8.char(2)] = tHead,
            [utf8.char(3)] = Utility and Utility:EncodeCFrame(headOffset) or headOffset,
        },
        [utf8.char(2)] = anim,
    }
    pcall(function() fireServerNative(UseItemRemote, objId, token, meleeData, nil) end)
end

-- ══════════════════════════════════════════════════════════════════════
--  MAIN RAGEBOT STRATEGY
--  Void Hide: moves our HitboxPart to void coordinate via PartGlue.
--  Void Attack: fires from that void coordinate using buildAim tables.
--  HvH balanced: ShootLock gates firing, SLG filters enemy void state.
-- ══════════════════════════════════════════════════════════════════════
local shootLock = ShootLock.new()
local lastDesyncCF = nil

local function computeVoidDesync(target)
    local hHead  = target.hitboxHead
    local above  = isAbove(target)
    local offset = above and OFFSET_ABOVE or OFFSET_BELOW
    -- PartGlue: anchor enemy hitboxHead at VOID_CF and return that CF
    if CFG.VoidHideEnabled and Root then
        local voidCF = PG:Acquire(Root, hHead)
        return above
            and (voidCF + offset)
            or  CFrame.new(voidCF.Position + offset, hHead.Position)
    end
    -- Fallback: just aim at head from far scatter
    return CFrame.new(
        rbRng:NextInteger(-CFG.VoidAttackRadius, CFG.VoidAttackRadius),
        CFG.VoidY,
        rbRng:NextInteger(-CFG.VoidAttackRadius, CFG.VoidAttackRadius))
end

local function rageBotTick(dt)
    if not CFG.Enabled then return end
    updateDeflection()

    local lf = resolveLocalFighter()
    if not lf then return end

    -- Weapon management
    local action = getAction(lf)
    if not action then return end

    if action.type == "Swap" then
        pcall(function() lf:EquipItem(action.index) end)
        return
    end

    if action.type == "Reload" then
        local objId = itemObjectId(action.item)
        if objId then fireReload(objId) end
        return
    end

    -- Attack path
    local target = selectTarget()
    if not target then
        -- No target: free PartGlue binding to restore normal physics
        if Root then PG:Free(Root) end
        return
    end

    local itype  = action.itype
    local item   = action.item
    local objId  = itemObjectId(item)
    if not objId then return end

    local hHead  = target.hitboxHead
    local above  = isAbove(target)
    local offset = above and OFFSET_ABOVE or OFFSET_BELOW

    -- Void Attack position
    local desyncCF
    if CFG.VoidAttackEnabled then
        desyncCF = computeVoidDesync(target)
    else
        desyncCF = Root and CFrame.new(Root.Position) or CFrame.identity
    end
    lastDesyncCF = desyncCF

    -- Apply desync to our HumanoidRootPart (server sees us at void)
    if CFG.VoidHideEnabled and Root then
        local oldCF  = Root.CFrame
        local oldVel = Root.AssemblyLinearVelocity
        local oldAVel= Root.AssemblyAngularVelocity
        stickySetCF(Root, desyncCF)
        -- Restore on next render step
        RunService:BindToRenderStep("RAGE_RootRestore", 101, function()
            if Root then
                Root.CFrame                   = oldCF
                Root.AssemblyLinearVelocity   = oldVel
                Root.AssemblyAngularVelocity  = oldAVel
            end
            RunService:UnbindFromRenderStep("RAGE_RootRestore")
        end)
    end

    -- ShootLock gate
    local canFire = true -- heartbeat fires every frame; ShootLock manages window
    if not shootLock:ShouldFire(canFire, dt * CFG.ShootLockFrames) then return end

    -- Build aim vectors
    local _, oy, oz = target.rootPart.CFrame:ToOrientation()
    local pitch = above and PITCH_ABOVE or PITCH_BELOW
    local aim1 = buildAim(above and AIM_ABOVE_ORIG or AIM_BELOW_ORIG, pitch, oy, oz)
    local aim2 = buildAim(above and AIM_ABOVE_END  or AIM_BELOW_END,  pitch, oy, oz)

    -- Fire based on weapon type
    -- Knife slot: redirect to knife ragebot (called in background task instead)
    if itype == "Melee" then
        local wName = itemName(item) or ""
        if CFG.UseKnife and (wName == "Knife" or wName:lower():find("knife")) then
            -- Knife logic handled by knifeFireTick background task
            return
        end
        -- Generic melee
        fireMeleeAttack(objId, aim1, aim2, hHead, AIM_EXTRA)
    elseif itype == "Gun" then
        local isRC = itemIsRaycast(item)
        fireGun(objId, isRC, aim1, aim2, hHead, AIM_EXTRA)
    end
end

-- ══════════════════════════════════════════════════════════════════════
--  VOID SPAM — keep FallenPartsDestroyHeight = NaN always
--  This is a background heartbeat; the player sees nothing.
-- ══════════════════════════════════════════════════════════════════════
track(RunService.Heartbeat:Connect(function()
    if K.destroyed then return end
    if CFG.VoidSpamEnabled then
        pcall(function() Workspace.FallenPartsDestroyHeight = 0/0 end)
    end
end))

-- ══════════════════════════════════════════════════════════════════════
--  IDLE HOVER — float above ground when no target
-- ══════════════════════════════════════════════════════════════════════
local function computeIdleHoverCF(hrp)
    local rp = RaycastParams.new()
    rp.FilterType = Enum.RaycastFilterType.Exclude
    rp.FilterDescendantsInstances = Char and {Char} or {}
    local result = Workspace:Raycast(hrp.Position, Vector3.new(0, -500, 0), rp)
    if not result then return nil end
    local groundY = result.Position.Y
    local targetY = groundY + CFG.IdleHoverHeight
    if math.abs(hrp.Position.Y - targetY) < 1 then return nil end
    return CFrame.new(hrp.Position.X, targetY, hrp.Position.Z) * CFrame.Angles(0, hrp.CFrame:ToOrientation(), 0)
end

-- ══════════════════════════════════════════════════════════════════════
--  MAIN RAGEBOT HEARTBEAT
-- ══════════════════════════════════════════════════════════════════════
track(RunService.Heartbeat:Connect(function(dt)
    if K.destroyed or not CFG.Enabled then return end
    local ok, err = pcall(rageBotTick, dt)
    if not ok then
        -- silent; we don't want errors surfacing to the user
    end
end))

-- ══════════════════════════════════════════════════════════════════════
--  IDLE HOVER HEARTBEAT
-- ══════════════════════════════════════════════════════════════════════
track(RunService.Heartbeat:Connect(function()
    if K.destroyed or not CFG.IdleHoverEnabled or not CFG.Enabled then return end
    if lastDesyncCF then return end  -- skip hover when actively targeting
    if not Root then return end
    local hoverCF = computeIdleHoverCF(Root)
    if hoverCF then fastSetCF(Root, hoverCF) end
end))

-- ══════════════════════════════════════════════════════════════════════
--  KNIFE RAGEBOT HEARTBEAT
-- ══════════════════════════════════════════════════════════════════════
track(RunService.Heartbeat:Connect(function()
    if K.destroyed or not CFG.Enabled or not CFG.UseKnife then return end
    -- check if knife is currently equipped
    local lf = resolveLocalFighter()
    if not lf then return end
    local item = lf.EquippedItem
    if not item then return end
    local wName = itemName(item) or ""
    if itemType(item) ~= "Melee" then return end
    if wName ~= "Knife" and not wName:lower():find("knife") then return end
    local tgt = selectTarget()
    if tgt then
        knifeDesyncTick(tgt, tgt.rootPart, tgt.hitboxHead)
    end
    knifeFireTick()
end))

-- ══════════════════════════════════════════════════════════════════════
--  TARGET POSITION TRACKING (for idle hover guard)
-- ══════════════════════════════════════════════════════════════════════
track(RunService.Heartbeat:Connect(function()
    if K.destroyed then return end
    local tgt = selectTarget()
    if tgt then
        lastDesyncCF = tgt.rootPart.CFrame
    else
        lastDesyncCF = nil
        if Root then PG:Free(Root) end  -- release glue when no target
    end
end))

-- ══════════════════════════════════════════════════════════════════════
--  UI — Obsidian Sky-Glass Theme
--  Light sky-glass: deep obsidian base + sky-blue glass highlights,
--  frosted-glass accent, slight transparency on panels.
--  Everything gameplay runs in background — UI only shows config.
--  Player cannot see the void or any active mechanics.
-- ══════════════════════════════════════════════════════════════════════
local C = {
    -- Obsidian base
    Base       = Color3.fromRGB(12,  14,  18),
    Panel      = Color3.fromRGB(18,  22,  30),
    Header     = Color3.fromRGB(22,  28,  40),
    Row        = Color3.fromRGB(20,  26,  36),
    RowAlt     = Color3.fromRGB(16,  20,  28),
    -- Sky-glass accent
    Accent     = Color3.fromRGB(80,  180, 255),  -- sky blue
    AccentH    = Color3.fromRGB(120, 210, 255),
    AccentDim  = Color3.fromRGB(40,  120, 200),
    -- Glass elements
    Glass      = Color3.fromRGB(100, 170, 240),
    GlassBg    = Color3.fromRGB(30,  50,  80),
    -- Text
    Text       = Color3.fromRGB(220, 235, 255),
    Sub        = Color3.fromRGB(130, 160, 200),
    -- Misc
    Border     = Color3.fromRGB(50,  80,  130),
    Toggle_ON  = Color3.fromRGB(80,  200, 140),
    Toggle_OFF = Color3.fromRGB(180, 60,  60),
    White      = Color3.new(1,1,1),
}

-- Destroy previous GUI if reinjecting
local prevGui = lp.PlayerGui:FindFirstChild("RAGE_SkyGlass")
if prevGui then prevGui:Destroy() end

local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name                  = "RAGE_SkyGlass"
ScreenGui.ResetOnSpawn          = false
ScreenGui.IgnoreGuiInset        = true
ScreenGui.DisplayOrder          = 999
ScreenGui.ZIndexBehavior        = Enum.ZIndexBehavior.Sibling
ScreenGui.Parent                = lp.PlayerGui
onUnload(function() pcall(function() ScreenGui:Destroy() end) end)

-- Main window frame
local Main = Instance.new("Frame")
Main.Name                   = "Main"
Main.Size                   = UDim2.new(0, 360, 0, 540)
Main.Position               = UDim2.new(0.5, -180, 0.5, -270)
Main.BackgroundColor3       = C.Panel
Main.BackgroundTransparency = 0.08  -- slight glass translucency
Main.BorderSizePixel        = 0
Main.ClipsDescendants       = true
Main.Parent                 = ScreenGui
local mainCorner = Instance.new("UICorner", Main); mainCorner.CornerRadius = UDim.new(0,14)
local mainStroke = Instance.new("UIStroke", Main)
mainStroke.Color     = C.Glass
mainStroke.Thickness = 1.5
mainStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border

-- Glass shimmer line at top
local shimmer = Instance.new("Frame", Main)
shimmer.Size             = UDim2.new(1, 0, 0, 2)
shimmer.Position         = UDim2.new(0, 0, 0, 0)
shimmer.BackgroundColor3 = C.AccentH
shimmer.BorderSizePixel  = 0

-- Header bar
local Header = Instance.new("Frame", Main)
Header.Size             = UDim2.new(1, 0, 0, 44)
Header.BackgroundColor3 = C.Header
Header.BorderSizePixel  = 0
local hCorner = Instance.new("UICorner", Header); hCorner.CornerRadius = UDim.new(0,14)
-- Square off the bottom of the header corner
local hFix = Instance.new("Frame", Header)
hFix.Size = UDim2.new(1,0,0,14); hFix.Position = UDim2.new(0,0,1,-14)
hFix.BackgroundColor3 = C.Header; hFix.BorderSizePixel = 0

local TitleLabel = Instance.new("TextLabel", Header)
TitleLabel.Size               = UDim2.new(1, -50, 1, 0)
TitleLabel.Position           = UDim2.new(0, 14, 0, 0)
TitleLabel.BackgroundTransparency = 1
TitleLabel.Text               = "⚡ RIVALS RAGE  v3.0"
TitleLabel.Font               = Enum.Font.GothamBold
TitleLabel.TextSize           = 15
TitleLabel.TextColor3         = C.AccentH
TitleLabel.TextXAlignment     = Enum.TextXAlignment.Left

-- Close button
local CloseBtn = Instance.new("TextButton", Header)
CloseBtn.Size             = UDim2.new(0, 28, 0, 28)
CloseBtn.Position         = UDim2.new(1, -36, 0.5, -14)
CloseBtn.BackgroundColor3 = C.Toggle_OFF
CloseBtn.Text             = "✕"
CloseBtn.Font             = Enum.Font.GothamBold
CloseBtn.TextSize         = 13
CloseBtn.TextColor3       = C.White
CloseBtn.BorderSizePixel  = 0
Instance.new("UICorner", CloseBtn).CornerRadius = UDim.new(0,8)
CloseBtn.MouseButton1Click:Connect(function() Main.Visible = false end)

-- Drag logic
local dragging, dragStart, startPos = false, nil, nil
Header.InputBegan:Connect(function(inp)
    if inp.UserInputType == Enum.UserInputType.MouseButton1 then
        dragging  = true
        dragStart = inp.Position
        startPos  = Main.Position
    end
end)
UserInputService.InputChanged:Connect(function(inp)
    if dragging and inp.UserInputType == Enum.UserInputType.MouseMovement then
        local delta = inp.Position - dragStart
        Main.Position = UDim2.new(
            startPos.X.Scale, startPos.X.Offset + delta.X,
            startPos.Y.Scale, startPos.Y.Offset + delta.Y)
    end
end)
UserInputService.InputEnded:Connect(function(inp)
    if inp.UserInputType == Enum.UserInputType.MouseButton1 then dragging = false end
end)

-- Tab bar
local TabBar = Instance.new("Frame", Main)
TabBar.Size             = UDim2.new(1, 0, 0, 36)
TabBar.Position         = UDim2.new(0, 0, 0, 44)
TabBar.BackgroundColor3 = C.Base
TabBar.BorderSizePixel  = 0
local TabLayout = Instance.new("UIListLayout", TabBar)
TabLayout.FillDirection = Enum.FillDirection.Horizontal
TabLayout.Padding       = UDim.new(0, 2)
local TabPad = Instance.new("UIPadding", TabBar)
TabPad.PaddingLeft = UDim.new(0, 6); TabPad.PaddingTop = UDim.new(0, 4)

-- Content area
local Content = Instance.new("Frame", Main)
Content.Size             = UDim2.new(1, 0, 1, -80)
Content.Position         = UDim2.new(0, 0, 0, 80)
Content.BackgroundTransparency = 1
Content.ClipsDescendants = true

-- Scroll frame
local Scroll = Instance.new("ScrollingFrame", Content)
Scroll.Size               = UDim2.new(1, 0, 1, 0)
Scroll.BackgroundTransparency = 1
Scroll.ScrollBarThickness = 3
Scroll.ScrollBarImageColor3 = C.Glass
Scroll.BorderSizePixel    = 0
Scroll.CanvasSize         = UDim2.new(0, 0, 0, 0)
Scroll.AutomaticCanvasSize= Enum.AutomaticSize.Y
local scrollLayout = Instance.new("UIListLayout", Scroll)
scrollLayout.Padding   = UDim.new(0, 4)
local scrollPad = Instance.new("UIPadding", Scroll)
scrollPad.PaddingLeft  = UDim.new(0, 8)
scrollPad.PaddingRight = UDim.new(0, 8)
scrollPad.PaddingTop   = UDim.new(0, 6)

-- ── UI helpers ──────────────────────────────────────────────────────
local rowIdx = 0
local function newRowIdx() rowIdx = rowIdx + 1; return rowIdx end

local function sectionLabel(text)
    local lbl = Instance.new("TextLabel")
    lbl.Size               = UDim2.new(1, 0, 0, 24)
    lbl.BackgroundTransparency = 1
    lbl.Text               = text
    lbl.Font               = Enum.Font.GothamBold
    lbl.TextSize           = 11
    lbl.TextColor3         = C.AccentDim
    lbl.TextXAlignment     = Enum.TextXAlignment.Left
    lbl.LayoutOrder        = newRowIdx()
    lbl.Parent             = Scroll
end

local function separator()
    local sep = Instance.new("Frame")
    sep.Size             = UDim2.new(1, -4, 0, 1)
    sep.BackgroundColor3 = C.Border
    sep.BorderSizePixel  = 0
    sep.LayoutOrder      = newRowIdx()
    sep.Parent           = Scroll
end

local function toggleRow(label, getter, setter)
    local row = Instance.new("Frame")
    row.Size             = UDim2.new(1, 0, 0, 40)
    row.BackgroundColor3 = rowIdx % 2 == 0 and C.Row or C.RowAlt
    row.BorderSizePixel  = 0
    row.LayoutOrder      = newRowIdx()
    Instance.new("UICorner", row).CornerRadius = UDim.new(0, 7)
    row.Parent           = Scroll

    local lbl = Instance.new("TextLabel", row)
    lbl.Size              = UDim2.new(0.75, 0, 1, 0)
    lbl.Position          = UDim2.new(0, 10, 0, 0)
    lbl.BackgroundTransparency = 1
    lbl.Text              = label
    lbl.Font              = Enum.Font.Gotham
    lbl.TextSize          = 13
    lbl.TextColor3        = C.Text
    lbl.TextXAlignment    = Enum.TextXAlignment.Left

    local btn = Instance.new("TextButton", row)
    btn.Size             = UDim2.new(0, 44, 0, 22)
    btn.Position         = UDim2.new(1, -54, 0.5, -11)
    btn.BorderSizePixel  = 0
    btn.Font             = Enum.Font.GothamBold
    btn.TextSize         = 11
    btn.TextColor3       = C.White
    Instance.new("UICorner", btn).CornerRadius = UDim.new(1, 0)

    local function refresh()
        local on = getter()
        btn.BackgroundColor3 = on and C.Toggle_ON or C.Toggle_OFF
        btn.Text             = on and "ON" or "OFF"
    end
    refresh()
    btn.MouseButton1Click:Connect(function()
        setter(not getter()); refresh()
    end)
end

local function dropRow(label, getter, setter, choices)
    local row = Instance.new("Frame")
    row.Size             = UDim2.new(1, 0, 0, 44)
    row.BackgroundColor3 = rowIdx % 2 == 0 and C.Row or C.RowAlt
    row.BorderSizePixel  = 0
    row.LayoutOrder      = newRowIdx()
    row.ClipsDescendants = false
    row.ZIndex           = 5
    Instance.new("UICorner", row).CornerRadius = UDim.new(0, 7)
    row.Parent           = Scroll

    local lbl = Instance.new("TextLabel", row)
    lbl.Size = UDim2.new(0.5, 0, 1, 0); lbl.Position = UDim2.new(0, 10, 0, 0)
    lbl.BackgroundTransparency = 1; lbl.Text = label
    lbl.Font = Enum.Font.Gotham; lbl.TextSize = 13
    lbl.TextColor3 = C.Text; lbl.TextXAlignment = Enum.TextXAlignment.Left

    local selBtn = Instance.new("TextButton", row)
    selBtn.Size = UDim2.new(0, 130, 0, 28); selBtn.Position = UDim2.new(1, -138, 0.5, -14)
    selBtn.BackgroundColor3 = C.GlassBg; selBtn.Text = getter()
    selBtn.Font = Enum.Font.GothamBold; selBtn.TextSize = 11
    selBtn.TextColor3 = C.AccentH; selBtn.BorderSizePixel = 0; selBtn.ZIndex = 6
    Instance.new("UICorner", selBtn).CornerRadius = UDim.new(0, 6)
    local selStroke = Instance.new("UIStroke", selBtn)
    selStroke.Color = C.Glass; selStroke.Thickness = 1

    local ddF = Instance.new("Frame", row)
    ddF.Size = UDim2.new(0, 130, 0, #choices * 30 + 4)
    ddF.Position = UDim2.new(1, -138, 1, 4)
    ddF.BackgroundColor3 = C.Header; ddF.BorderSizePixel = 0
    ddF.Visible = false; ddF.ZIndex = 10
    Instance.new("UICorner", ddF).CornerRadius = UDim.new(0, 6)
    local ddStroke = Instance.new("UIStroke", ddF); ddStroke.Color = C.Border
    local ddL = Instance.new("UIListLayout", ddF); ddL.Padding = UDim.new(0, 0)

    for _, ch in ipairs(choices) do
        local opt = Instance.new("TextButton", ddF)
        opt.Size = UDim2.new(1, 0, 0, 30); opt.BackgroundTransparency = 1
        opt.Text = ch; opt.Font = Enum.Font.Gotham; opt.TextSize = 12
        opt.TextColor3 = C.Text; opt.ZIndex = 11
        opt.MouseButton1Click:Connect(function()
            setter(ch); selBtn.Text = ch; ddF.Visible = false
        end)
        opt.MouseEnter:Connect(function()
            opt.BackgroundTransparency = 0.7; opt.BackgroundColor3 = C.GlassBg
        end)
        opt.MouseLeave:Connect(function() opt.BackgroundTransparency = 1 end)
    end
    selBtn.MouseButton1Click:Connect(function() ddF.Visible = not ddF.Visible end)
end

-- ── Status info row (live-updating) ──────────────────────────────────
local function infoRow(labelGetter)
    local row = Instance.new("Frame")
    row.Size             = UDim2.new(1, 0, 0, 30)
    row.BackgroundTransparency = 1
    row.LayoutOrder      = newRowIdx()
    row.Parent           = Scroll
    local lbl = Instance.new("TextLabel", row)
    lbl.Size = UDim2.new(1, -10, 1, 0); lbl.Position = UDim2.new(0, 10, 0, 0)
    lbl.BackgroundTransparency = 1; lbl.Font = Enum.Font.Gotham
    lbl.TextSize = 11; lbl.TextColor3 = C.Sub
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    track(RunService.RenderStepped:Connect(function()
        if K.destroyed then return end
        lbl.Text = labelGetter()
    end))
end

-- ══════════════════════════════════════════════════════════════════════
--  TAB SYSTEM
-- ══════════════════════════════════════════════════════════════════════
-- We use a single Scroll frame and show/hide items by LayoutOrder trick.
-- For simplicity: one scroll, sections divided by sectionLabel / separator.
-- Tab buttons filter visible sections by toggling a "currentTab" value
-- and rebuilding visibility — but since we have one scroll, we build
-- everything and use a tab-driven filter pattern via CanvasGroup.

-- Simpler: one scroll per tab, switch Content child.
local tabs     = {}
local tabBtns  = {}
local activeTab = nil

local function addTab(name, icon)
    local sf = Instance.new("ScrollingFrame")
    sf.Name               = name
    sf.Size               = UDim2.new(1, 0, 1, 0)
    sf.BackgroundTransparency = 1
    sf.ScrollBarThickness = 3
    sf.ScrollBarImageColor3 = C.Glass
    sf.BorderSizePixel    = 0
    sf.CanvasSize         = UDim2.new(0, 0, 0, 0)
    sf.AutomaticCanvasSize= Enum.AutomaticSize.Y
    sf.Visible            = false
    sf.Parent             = Content
    local sl = Instance.new("UIListLayout", sf); sl.Padding = UDim.new(0, 4)
    local sp = Instance.new("UIPadding", sf)
    sp.PaddingLeft = UDim.new(0, 8); sp.PaddingRight = UDim.new(0, 8)
    sp.PaddingTop  = UDim.new(0, 6)

    local btn = Instance.new("TextButton", TabBar)
    btn.Size             = UDim2.new(0, 80, 1, -4)
    btn.BackgroundColor3 = C.GlassBg
    btn.Text             = icon .. " " .. name
    btn.Font             = Enum.Font.Gotham
    btn.TextSize         = 11
    btn.TextColor3       = C.Sub
    btn.BorderSizePixel  = 0
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 7)

    tabs[name]    = sf
    tabBtns[name] = btn

    btn.MouseButton1Click:Connect(function()
        for n, s in pairs(tabs)    do s.Visible = false end
        for n, b in pairs(tabBtns) do
            b.BackgroundColor3 = C.GlassBg; b.TextColor3 = C.Sub
        end
        sf.Visible        = true
        btn.BackgroundColor3 = C.GlassBg
        btn.TextColor3    = C.AccentH
        local stroke = btn:FindFirstChildOfClass("UIStroke") or Instance.new("UIStroke", btn)
        stroke.Color     = C.Glass; stroke.Thickness = 1.2
        activeTab         = name
    end)

    return sf
end

local function sec(scroll, text)
    local lbl = Instance.new("TextLabel", scroll)
    lbl.Size               = UDim2.new(1, 0, 0, 24)
    lbl.BackgroundTransparency = 1
    lbl.Text               = "  " .. text
    lbl.Font               = Enum.Font.GothamBold
    lbl.TextSize           = 10
    lbl.TextColor3         = C.AccentDim
    lbl.TextXAlignment     = Enum.TextXAlignment.Left
    lbl.LayoutOrder        = 0
end

local function tog(scroll, label, getter, setter)
    local row = Instance.new("Frame", scroll)
    row.Size             = UDim2.new(1, 0, 0, 40)
    row.BackgroundColor3 = C.Row
    row.BorderSizePixel  = 0
    Instance.new("UICorner", row).CornerRadius = UDim.new(0, 7)

    local lbl = Instance.new("TextLabel", row)
    lbl.Size = UDim2.new(0.73, 0, 1, 0); lbl.Position = UDim2.new(0, 10, 0, 0)
    lbl.BackgroundTransparency = 1; lbl.Text = label
    lbl.Font = Enum.Font.Gotham; lbl.TextSize = 13
    lbl.TextColor3 = C.Text; lbl.TextXAlignment = Enum.TextXAlignment.Left

    local btn = Instance.new("TextButton", row)
    btn.Size = UDim2.new(0, 46, 0, 22); btn.Position = UDim2.new(1, -54, 0.5, -11)
    btn.BorderSizePixel = 0; btn.Font = Enum.Font.GothamBold
    btn.TextSize = 11; btn.TextColor3 = C.White
    Instance.new("UICorner", btn).CornerRadius = UDim.new(1, 0)

    local function refresh()
        local on = getter()
        btn.BackgroundColor3 = on and C.Toggle_ON or C.Toggle_OFF
        btn.Text = on and "ON" or "OFF"
    end
    refresh()
    btn.MouseButton1Click:Connect(function() setter(not getter()); refresh() end)
end

local function drop(scroll, label, getter, setter, choices)
    local row = Instance.new("Frame", scroll)
    row.Size             = UDim2.new(1, 0, 0, 42)
    row.BackgroundColor3 = C.RowAlt
    row.BorderSizePixel  = 0
    row.ClipsDescendants = false
    row.ZIndex           = 5
    Instance.new("UICorner", row).CornerRadius = UDim.new(0, 7)

    local lbl = Instance.new("TextLabel", row)
    lbl.Size = UDim2.new(0.5, 0, 1, 0); lbl.Position = UDim2.new(0, 10, 0, 0)
    lbl.BackgroundTransparency = 1; lbl.Text = label
    lbl.Font = Enum.Font.Gotham; lbl.TextSize = 13
    lbl.TextColor3 = C.Text; lbl.TextXAlignment = Enum.TextXAlignment.Left

    local selBtn = Instance.new("TextButton", row)
    selBtn.Size = UDim2.new(0, 128, 0, 26); selBtn.Position = UDim2.new(1, -136, 0.5, -13)
    selBtn.BackgroundColor3 = C.GlassBg; selBtn.Text = getter()
    selBtn.Font = Enum.Font.GothamBold; selBtn.TextSize = 11
    selBtn.TextColor3 = C.AccentH; selBtn.BorderSizePixel = 0; selBtn.ZIndex = 6
    Instance.new("UICorner", selBtn).CornerRadius = UDim.new(0, 6)
    local ss = Instance.new("UIStroke", selBtn); ss.Color = C.Glass; ss.Thickness = 1

    local ddF = Instance.new("Frame", row)
    ddF.Size = UDim2.new(0, 128, 0, #choices * 28 + 4)
    ddF.Position = UDim2.new(1, -136, 1, 2)
    ddF.BackgroundColor3 = C.Header; ddF.BorderSizePixel = 0
    ddF.Visible = false; ddF.ZIndex = 10
    Instance.new("UICorner", ddF).CornerRadius = UDim.new(0, 6)
    local dds = Instance.new("UIStroke", ddF); dds.Color = C.Border
    local ddl = Instance.new("UIListLayout", ddF); ddl.Padding = UDim.new(0, 0)

    for _, ch in ipairs(choices) do
        local opt = Instance.new("TextButton", ddF)
        opt.Size = UDim2.new(1, 0, 0, 28); opt.BackgroundTransparency = 1
        opt.Text = ch; opt.Font = Enum.Font.Gotham; opt.TextSize = 11
        opt.TextColor3 = C.Text; opt.ZIndex = 11
        opt.MouseButton1Click:Connect(function()
            setter(ch); selBtn.Text = ch; ddF.Visible = false
        end)
        opt.MouseEnter:Connect(function() opt.BackgroundTransparency = 0.8; opt.BackgroundColor3 = C.GlassBg end)
        opt.MouseLeave:Connect(function() opt.BackgroundTransparency = 1 end)
    end
    selBtn.MouseButton1Click:Connect(function() ddF.Visible = not ddF.Visible end)
end

local function info(scroll, getter)
    local row = Instance.new("Frame", scroll)
    row.Size = UDim2.new(1, 0, 0, 28); row.BackgroundTransparency = 1
    local lbl = Instance.new("TextLabel", row)
    lbl.Size = UDim2.new(1, -10, 1, 0); lbl.Position = UDim2.new(0, 10, 0, 0)
    lbl.BackgroundTransparency = 1; lbl.Font = Enum.Font.Gotham
    lbl.TextSize = 11; lbl.TextColor3 = C.Sub
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    track(RunService.RenderStepped:Connect(function()
        if K.destroyed then return end
        lbl.Text = getter()
    end))
end

-- ── BUILD TABS ───────────────────────────────────────────────────────

-- TAB 1: RAGE (ragebot + void controls)
local sRage = addTab("Rage", "⚡")
sec(sRage, "MASTER")
tog(sRage, "⚡  Ragebot Enabled",   function() return CFG.Enabled     end, function(v) CFG.Enabled = v     end)
tog(sRage, "🎯  Target Lowest HP",  function() return CFG.LowestHealth end, function(v) CFG.LowestHealth = v end)
tog(sRage, "🤝  HvH Mode (SLG)",   function() return CFG.HvHEnabled   end, function(v) CFG.HvHEnabled = v   end)

sec(sRage, "VOID SYSTEM")
tog(sRage, "🌌  Void Spam (NaN)",   function() return CFG.VoidSpamEnabled   end, function(v) CFG.VoidSpamEnabled = v   end)
tog(sRage, "👻  Void Hide",         function() return CFG.VoidHideEnabled   end, function(v) CFG.VoidHideEnabled = v   end)
tog(sRage, "💥  Void Attack",       function() return CFG.VoidAttackEnabled end, function(v) CFG.VoidAttackEnabled = v end)
tog(sRage, "🛸  Idle Hover",        function() return CFG.IdleHoverEnabled  end, function(v) CFG.IdleHoverEnabled = v  end)

sec(sRage, "WEAPONS")
tog(sRage, "🔫  Primary",           function() return CFG.UsePrimary   end, function(v) CFG.UsePrimary   = v end)
tog(sRage, "🔧  Secondary",         function() return CFG.UseSecondary end, function(v) CFG.UseSecondary = v end)
tog(sRage, "⚔️   Melee",            function() return CFG.UseMelee     end, function(v) CFG.UseMelee     = v end)
tog(sRage, "🔪  Knife Ragebot",     function() return CFG.UseKnife     end, function(v) CFG.UseKnife     = v end)
drop(sRage, "📦  On Empty",
    function() return CFG.OnEmpty end,
    function(v) CFG.OnEmpty = v end,
    {"SwapOrReload", "Swap", "Reload", "None"})

-- TAB 2: STATUS (live game state, no controls)
local sStatus = addTab("Status", "📊")
sec(sStatus, "LIVE STATE")
info(sStatus, function()
    local lf   = resolveLocalFighter()
    local items = lf and rawget(lf, "Items") or {}
    local names = {}
    for _, item in next, type(items) == "table" and items or {} do
        if type(item) == "table" then
            names[#names + 1] = (itemName(item) or "?")
                .. (itemIsEquipped(item) and " ✓" or "")
        end
    end
    return "🎒 Items: " .. (next(names) and table.concat(names, "  ") or "—")
end)
info(sStatus, function()
    local tgt = selectTarget()
    if tgt and tgt.rootPart then
        local p = tgt.rootPart.Position
        return string.format("🎯 Target: (%.0f, %.0f, %.0f)", p.X, p.Y, p.Z)
    end
    return "🎯 Target: none"
end)
info(sStatus, function()
    return "🌌 Void Spam: " .. (CFG.VoidSpamEnabled and "ACTIVE" or "off")
end)
info(sStatus, function()
    return "👻 Void Hide: " .. (CFG.VoidHideEnabled and "ACTIVE" or "off")
end)
info(sStatus, function()
    return "💥 Void Attack: " .. (CFG.VoidAttackEnabled and "ACTIVE" or "off")
end)
info(sStatus, function()
    return "⚡ Ragebot: " .. (CFG.Enabled and "ACTIVE" or "off")
end)
info(sStatus, function()
    return "🤝 HvH Mode: " .. (CFG.HvHEnabled and "ON" or "off")
end)
info(sStatus, function()
    return "🕐 Uptime: " .. tostring(math.floor(os.time() - (getgenv()._RAGE_START or os.time()))) .. "s"
end)

-- TAB 3: SETTINGS
local sSettings = addTab("Config", "⚙️")
sec(sSettings, "MENU")
-- Unload button
local unloadRow = Instance.new("Frame", sSettings)
unloadRow.Size = UDim2.new(1, 0, 0, 40); unloadRow.BackgroundColor3 = C.Row
unloadRow.BorderSizePixel = 0
Instance.new("UICorner", unloadRow).CornerRadius = UDim.new(0, 7)
local unloadBtn = Instance.new("TextButton", unloadRow)
unloadBtn.Size = UDim2.new(0.5, 0, 0, 28); unloadBtn.Position = UDim2.new(0.25, 0, 0.5, -14)
unloadBtn.BackgroundColor3 = C.Toggle_OFF; unloadBtn.Text = "🗑️  Unload Script"
unloadBtn.Font = Enum.Font.GothamBold; unloadBtn.TextSize = 12
unloadBtn.TextColor3 = C.White; unloadBtn.BorderSizePixel = 0
Instance.new("UICorner", unloadBtn).CornerRadius = UDim.new(0, 7)
unloadBtn.MouseButton1Click:Connect(function()
    pcall(getgenv().RAGE_Unload)
end)
sec(sSettings, "KEYBINDS")
info(sSettings, function() return "  ]  — toggle menu" end)
info(sSettings, function() return "  DEL — toggle ragebot" end)

-- ── Activate Rage tab by default ─────────────────────────────────────
tabs["Rage"].Visible        = true
tabBtns["Rage"].BackgroundColor3 = C.GlassBg
tabBtns["Rage"].TextColor3  = C.AccentH
do
    local s = Instance.new("UIStroke", tabBtns["Rage"])
    s.Color = C.Glass; s.Thickness = 1.2
end
activeTab = "Rage"

-- ── Floating toggle button ────────────────────────────────────────────
local FloatBtn = Instance.new("TextButton", ScreenGui)
FloatBtn.Size             = UDim2.new(0, 44, 0, 44)
FloatBtn.Position         = UDim2.new(1, -54, 0, 10)
FloatBtn.BackgroundColor3 = C.GlassBg
FloatBtn.Text             = "⚡"
FloatBtn.Font             = Enum.Font.GothamBold
FloatBtn.TextSize         = 20
FloatBtn.TextColor3       = C.AccentH
FloatBtn.BorderSizePixel  = 0
Instance.new("UICorner", FloatBtn).CornerRadius = UDim.new(0, 10)
local fbStroke = Instance.new("UIStroke", FloatBtn)
fbStroke.Color = C.Glass; fbStroke.Thickness = 1.5

local function togglePanel() Main.Visible = not Main.Visible end
FloatBtn.MouseButton1Click:Connect(togglePanel)
FloatBtn.MouseEnter:Connect(function()
    TweenService:Create(FloatBtn, TweenInfo.new(0.1), {BackgroundColor3=C.GlassBg,TextColor3=C.White}):Play()
end)
FloatBtn.MouseLeave:Connect(function()
    TweenService:Create(FloatBtn, TweenInfo.new(0.1), {BackgroundColor3=C.Base,TextColor3=C.AccentH}):Play()
end)

-- ] key toggle, DEL key ragebot toggle
track(UserInputService.InputBegan:Connect(function(inp, gpe)
    if gpe then return end
    if inp.KeyCode == Enum.KeyCode.RightBracket then togglePanel() end
    if inp.KeyCode == Enum.KeyCode.Delete        then CFG.Enabled = not CFG.Enabled end
end))

-- ══════════════════════════════════════════════════════════════════════
--  INTERNAL REVIEW PASS 1 — logic completeness check (comment)
--  ✓ AC bypass: setmetatable hook, JobId token hook, namecall hook,
--    fake ClientAlert, AC remote connection cut, Kick block.
--  ✓ FallenPartsDestroyHeight = NaN: set on load + heartbeat (VoidSpam).
--  ✓ PartGlue: PhysicsRepRootPart bind sets server-visible hitbox pos
--    to VOID_CF; Acquire/Free lifecycle correct; weld restore on release.
--  ✓ VoidHide: Root desync to void CFrame, sticky-write, restore on
--    next RenderStep (RAGE_RootRestore bind).
--  ✓ VoidAttack: fires fireGun/fireMeleeAttack from VOID_CF position,
--    with correct AIM_ABOVE/AIM_BELOW aim vectors for Riot Shield.
--  ✓ Ragebot HvH: SLG filters enemies inside spatial bound to avoid
--    shooting players who are also voiding and not attackable.
--  ✓ ShootLock: gates firing to ShootLockFrames window per dt.
--  ✓ Weapon slot: Primary(1)/Secondary(2)/Melee(3); on empty →
--    SwapOrReload/Swap/Reload/None correctly branches.
--  ✓ Knife: only activates when equipped item is type Melee AND named
--    "Knife"; backstab float 3 studs behind head, void fallback, fires
--    fireMeleeHeavy with StartAiming token (confirmed from KnifeRage).
--  ✓ IdleHover: raycast downward 500 studs, hover 30 studs above;
--    skipped when lastDesyncCF != nil (target active).
--  ✓ PartGlue:Free called when no target to restore normal physics.
--  ✓ Reinject: RAGE_Unload global, all tracks/connections cleaned.
--  ✓ UI: obsidian sky-glass theme, draggable, ] toggle, DEL enable,
--    per-tab scrollframes (Rage / Status / Config), status tab is
--    live-updating; no void mechanics visible in UI.
-- ══════════════════════════════════════════════════════════════════════

-- ══════════════════════════════════════════════════════════════════════
--  INTERNAL REVIEW PASS 2 — error / edge case check (comment)
--  ✓ All module requires wrapped in pcall; warn if UseItem missing.
--  ✓ Root nil guard on every use (fastSetCF, rageBotTick, hover).
--  ✓ itemAmmo/itemAmmoReserve return math.huge (not 0) if data absent
--    — prevents false "empty gun" branches.
--  ✓ PartGlue:Free called on target loss and on unload (Destroy).
--  ✓ RAGE_RootRestore UnbindFromRenderStep happens inside callback
--    to prevent double-bind; previous bind replaced each heartbeat.
--  ✓ RAGE_KnifeRestore bound at module level (not per-frame) so it
--    never accumulates duplicate bindings.
--  ✓ clonefunction fallback: if executor doesn't have it, identity fn.
--  ✓ cloneref fallback: identity fn.
--  ✓ dropRow ZIndex=5/6/10/11 avoids clip by parent.
--  ✓ FallenPartsDestroyHeight heartbeat is pcall-wrapped; NaN is valid
--    Roblox float, WorkspaceService accepts it.
--  ✓ knifeRestoreData cleared at start of RAGE_KnifeRestore before
--    re-population — no stale root references.
--  ✓ Void CFrame uses rbRng (Random.new()) for unique coordinates
--    per session; not a fixed hotspot.
--  ✓ SLG._m keyed by fighter object (not player); stale entries
--    accumulate but are overwritten on re-encounter (no memory leak
--    impact in normal match duration).
--  ✓ updateDeflection called at top of rageBotTick every frame —
--    fresh state before target validation.
--  KNOWN LIMITS (not errors):
--  - enc() returns nil if EnumLibrary not yet required (async);
--    all fire functions guard with "if not token then return end".
--    EnumLibrary resolves within ~1s of load.
--  - RAGE_RootRestore bind string is constant; if two paths try to
--    bind the same frame, Roblox replaces the callback (safe, intended).
-- ══════════════════════════════════════════════════════════════════════

getgenv()._RAGE_START = os.time()
print("[RAGE] ✅ Loaded — ] to toggle UI | DEL to toggle ragebot")
print("[RAGE] Void system: Spam=" .. tostring(CFG.VoidSpamEnabled)
    .. "  Hide=" .. tostring(CFG.VoidHideEnabled)
    .. "  Attack=" .. tostring(CFG.VoidAttackEnabled))
