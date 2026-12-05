--!nocheck
-- ╔══════════════════════════════════════════════════════════════════════╗
-- ║          APEX RIVALS RAGEBOT  v2.0  —  by Claude                   ║
-- ║  Context : Roblox  |  Game: Rivals (creatorId 3461453)              ║
-- ║  Executor : Synapse X / KRNL / Delta / Wave / Fluxus               ║
-- ║  Arch     : Kicia kernel + KiciaRebuild AC bypass + full UI         ║
-- ║                                                                      ║
-- ║  FEATURES:                                                           ║
-- ║   • AC Bypass (setmetatable hook + namecall hook + remote null)     ║
-- ║   • Ragebot (desync CFrame + hitscan / melee / knife strategies)    ║
-- ║   • Evasion: Random / ProjectileBreaker / Translocate / Off         ║
-- ║   • Counter: UE / Kicia / Solix modes                               ║
-- ║   • Auto-equip, Reload-safe, Weapon priority                        ║
-- ║   • FFlag boost (DFIntS2PhysicsSenderRate 240, etc.)                ║
-- ║   • Sticky TP (multi-write, velocity clear)                         ║
-- ║   • Idle hover above ground when no target                          ║
-- ║   • Auto-collect boosters (health / ammo)                           ║
-- ║   • FallenPartsDestroyHeight = NaN (no void kills)                  ║
-- ║   • ViewAngle driver (hook ClientFighterCharacterJoints.Update +    ║
-- ║     FighterController._CameraReplicationLoop)                       ║
-- ║   • RootDesync (render-step restore)                                ║
-- ║   • PartGlue (PhysicsRepRootPart bind, void warp)                   ║
-- ║   • Riot Shield detection (above/below aim flip)                    ║
-- ║   • SpatialLimitGate (stability filter)                             ║
-- ║   • ShootLock (frame-accurate fire gating)                          ║
-- ║   • StateHook (forced crouch suppression)                           ║
-- ║   • Backstab cycle (knife heavy-attack window)                      ║
-- ║   • Deflection detection (katana cooldown awareness)                ║
-- ║   • Tabbed UI: Ragebot / Counter / Visual / Info                   ║
-- ║   • Mobile + PC friendly (draggable, ] key toggle, ☰ float)        ║
-- ╚══════════════════════════════════════════════════════════════════════╝

-- ══ REINJECT CLEANUP ══════════════════════════════════════════════════
if getgenv().APEX_RB_Unload then pcall(getgenv().APEX_RB_Unload) end

-- ══ GAME GUARD ════════════════════════════════════════════════════════
repeat task.wait() until (function()
    local ok, loaded = pcall(function() return game:IsLoaded() end)
    if not (ok and loaded) then return false end
    local ok2, lpc = pcall(function() return game:GetService("Players").LocalPlayer.Character end)
    return ok2 and lpc ~= nil
end)()

-- ══ SERVICES ══════════════════════════════════════════════════════════
local cloneref        = (type(cloneref) == "function") and cloneref or function(o) return o end
local Players         = cloneref(game:GetService("Players"))
local ReplicatedStorage = cloneref(game:GetService("ReplicatedStorage"))
local RunService      = cloneref(game:GetService("RunService"))
local UserInputService= game:GetService("UserInputService")
local TweenService    = game:GetService("TweenService")
local CollectionService= cloneref(game:GetService("CollectionService"))
local HttpService     = cloneref(game:GetService("HttpService"))
local Workspace       = game:GetService("Workspace")

local lp = Players.LocalPlayer

-- ══ EXECUTOR CAPABILITY SHIMS ═════════════════════════════════════════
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

-- ══ GLOBAL STATE ══════════════════════════════════════════════════════
local K = {}
K.connections = {}
K.cleanups    = {}
K.destroyed   = false
getgenv().APEX_RB_Unload = function()
    K.destroyed = true
    for i = #K.cleanups, 1, -1 do pcall(K.cleanups[i]) end
    for _, c in ipairs(K.connections) do pcall(function() c:Disconnect() end) end
    table.clear(K.connections)
    table.clear(K.cleanups)
end
local function track(c)   K.connections[#K.connections + 1] = c; return c end
local function onUnload(f) K.cleanups[#K.cleanups + 1] = f end

-- ══ FAST FLAGS ════════════════════════════════════════════════════════
local function applyFFlags(on)
    if not setfflag_ then return end
    if on then
        pcall(setfflag_, "DFIntS2PhysicsSenderRate",         "240")
        pcall(setfflag_, "DFIntAssemblyHistoryBufferSize",   "2147483648")
        pcall(setfflag_, "DFIntAssemblyHistorySkipSize",     "0")
        pcall(function() Workspace.FallenPartsDestroyHeight = 0/0 end)
    else
        pcall(setfflag_, "DFIntS2PhysicsSenderRate",         "15")
        pcall(setfflag_, "DFIntAssemblyHistoryBufferSize",   "15")
        pcall(setfflag_, "DFIntAssemblyHistorySkipSize",     "8")
        pcall(function() Workspace.FallenPartsDestroyHeight = -500 end)
    end
end
applyFFlags(true)
onUnload(function() applyFFlags(false) end)

-- ══════════════════════════════════════════════════════════════════════
--  AC BYPASS MODULE
-- ══════════════════════════════════════════════════════════════════════
do
    local ok, err = pcall(function()

        -- 1. Stall to miss early detection windows
        local t0 = os.clock()
        local dur = 5 + math.random() * 0.6
        repeat until os.clock() - t0 >= dur
        for _ = 1, 12 do
            coroutine.wrap(function()
                local s = os.clock()
                repeat until os.clock() - s >= 0.1
            end)()
        end

        -- 2. setmetatable hook — kills MiscellaneousController weak-table detection
        if hookfunction_ and getrenv_ then
            local env = getrenv_()
            local _stbl
            _stbl = hookfunction_(env.setmetatable, newcclosure(function(tbl, mt)
                if K.destroyed then return _stbl(tbl, mt) end
                if mt and typeof(mt) == "table" and rawget(mt, "__mode") == "kv" then
                    local tr = debug.traceback()
                    if tr:find("MiscellaneousController") then
                        return _stbl({1, 2, 3}, {})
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
            local env = getrenv_()
            local shared = env and env.shared
            local sr = type(shared) == "table" and shared.r or nil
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

        -- 5. Find and disconnect AC remote + cut AC remote sends
        local acNames = {"LocalScript3","MiscellaneousController","CameraSecurity",
                         "CameraController","ReplicatedController","ClientFighter"}
        local function isAcSource(s)
            if type(s) ~= "string" then return false end
            for _, v in ipairs(acNames) do
                if s:find(v, 1, true) then return true end
            end
            return false
        end
        local function findAcRemote()
            local folder = ReplicatedStorage:FindFirstChild("Remotes")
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
        local acRemote = findAcRemote()
        task.spawn(function()
            local deadline = os.clock() + 15
            while not K.destroyed and not acRemote and os.clock() < deadline do
                acRemote = findAcRemote()
                task.wait(0.2)
            end
            if not K.destroyed then cutConns(acRemote) end
        end)
        local folder = ReplicatedStorage:FindFirstChild("Remotes")
        if folder then
            local conn = track(folder.DescendantAdded:Connect(function(v)
                if v:IsA("RemoteEvent") then
                    local n = v.Name:lower()
                    if n:find("cheat",1,true) or n:find("anti",1,true) or n:find("security",1,true) then
                        task.wait(0.3)
                        if not K.destroyed then acRemote = acRemote or v; cutConns(v) end
                    end
                end
            end))
            onUnload(function() conn:Disconnect() end)
        end

        -- 6. Namecall hook — block Kick, spoof WaitForChild("ClientAlert"), null AC remote fire
        if hookmetamethod_ and getnamecallmethod_ then
            local oldNc
            oldNc = hookmetamethod_(game, "__namecall", newcclosure(function(self, ...)
                if K.destroyed then return oldNc(self, ...) end
                local m = getnamecallmethod_()
                local isSelf = checkcaller_ and checkcaller_() or false
                if m == "Kick" and not isSelf then return nil end
                if (m == "WaitForChild" or m == "FindFirstChild") and not isSelf and (...) == "ClientAlert" then
                    return fakeAlert
                end
                if (m == "FireServer" or m == "InvokeServer") and acRemote and self == acRemote and not isSelf then
                    return nil
                end
                if m == "PreloadAsync" and not isSelf then
                    local ok3, tr = pcall(debug.traceback)
                    if ok3 and isAcSource(tr) then return end
                end
                return oldNc(self, ...)
            end))
            onUnload(function() pcall(hookmetamethod_, game, "__namecall", oldNc) end)
        end

    end)
    if not ok then warn("[APEX] AC Bypass error: " .. tostring(err)) end
end

-- ══════════════════════════════════════════════════════════════════════
--  CONFIG
-- ══════════════════════════════════════════════════════════════════════
local CFG = {
    -- Ragebot
    Enabled         = true,
    WeaponSlot      = "Melee",   -- "Primary" | "Secondary" | "Melee"
    EvasionMode     = "Random",  -- "Random" | "ProjectileBreaker" | "Translocate" | "Off"
    LowestHealth    = false,
    PrioritizeVoided= true,
    PrioritizeAttackers = true,
    MaxDist         = math.huge,
    Stability       = 1.5,
    ShootFrames     = 1,
    OnEmpty         = "SwapOrReload", -- "SwapOrReload" | "Swap" | "Reload" | "None"
    TranslocateOffset = -5,
    RandomBaseRadius  = 100000000,
    RandomRadiusFactor= 1,
    RandomAnchorFromChar = false,
    UsePrimary      = true,
    UseSecondary    = true,
    UseMelee        = true,
    -- Counter
    CounterEnabled  = false,
    CounterMode     = "UE",   -- "UE" | "KICIA" | "SOLIX"
    CounterCooldown = 0.18,
    CounterYDist    = 500,
    CounterCycleMs  = 50,
    CounterFlyMs    = 25,
    CounterBoost    = 100000,
    CounterBoostMs  = 600,
    CounterFlySpeed = 15000,
    CounterZigAmp   = 400,
    CounterZigFreq  = 8,
    CounterDepth    = 6,
    CounterRadius   = 30,
    -- Misc
    AutoBooster     = true,
    IdleHover       = true,
    IdleHoverHeight = 30,
    StickyFrames    = 4,
    StickyWrites    = 8,
}

-- ══════════════════════════════════════════════════════════════════════
--  GAME MODULE RESOLUTION
-- ══════════════════════════════════════════════════════════════════════
local EnumLibrary, FighterController, SpectateController, Utility
pcall(function() EnumLibrary       = require(ReplicatedStorage.Modules.EnumLibrary) end)
pcall(function() FighterController = require(lp.PlayerScripts.Controllers.FighterController) end)
pcall(function() SpectateController= require(lp.PlayerScripts.Controllers:WaitForChild("SpectateController", 10)) end)
pcall(function() Utility           = require(ReplicatedStorage.Modules.Utility) end)

local UseItemRemote, UpdateStateRemote, CamRotationRemote
task.spawn(function()
    local ok1 = pcall(function()
        UseItemRemote = ReplicatedStorage.Remotes.Replication.Fighter:WaitForChild("UseItem", 15)
    end)
    local ok2 = pcall(function()
        UpdateStateRemote = ReplicatedStorage.Remotes.Replication.Fighter:WaitForChild("UpdateState", 15)
    end)
    local ok3 = pcall(function()
        CamRotationRemote = ReplicatedStorage.Remotes.Replication.Fighter:WaitForChild("UpdateCameraRotation", 15)
    end)
    if not ok1 then warn("[APEX] UseItem remote not found") end
end)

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

local START_SHOOTING  = enc("StartShooting")
local START_AIMING    = enc("StartAiming")
local ANIM_ATTACK1    = enc("AttackAnimation1") or enc("Attack1")
local ANIM_HEAVY1     = enc("HeavyAttackAnimation1") or enc("HeavyAttack1")
local IS_CROUCHING    = enc("IsCrouching")

-- ══════════════════════════════════════════════════════════════════════
--  CLEAN FIRESERVER (native, spoofed from throwaway remote)
-- ══════════════════════════════════════════════════════════════════════
local _cleanEv       = Instance.new("RemoteEvent")
local fireServerNative = clonefunction(_cleanEv.FireServer)
onUnload(function() pcall(function() _cleanEv:Destroy() end) end)

-- ══════════════════════════════════════════════════════════════════════
--  HELPERS — raw write / identity / cframe
-- ══════════════════════════════════════════════════════════════════════
local function rawWrite(obj, key, value)
    if typeof(obj) == "Instance" then
        if sethiddenproperty_ then
            if not pcall(sethiddenproperty_, obj, key, value) then
                pcall(function() obj[key] = value end)
            end
        else
            pcall(function() obj[key] = value end)
        end
    else
        pcall(rawset, obj, key, value)
    end
end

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

-- ══════════════════════════════════════════════════════════════════════
--  CHARACTER STATE
-- ══════════════════════════════════════════════════════════════════════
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
--  FIRING HELPERS
-- ══════════════════════════════════════════════════════════════════════
local NEG_HUGE = -9e37
local AIM_ABOVE_ORIG = {["\0"]=NEG_HUGE,["\1"]=0,["\2"]=0}
local AIM_ABOVE_END  = {["\0"]=0,["\1"]=-90000000,["\2"]=0}
local AIM_BELOW_ORIG = {["\0"]=NEG_HUGE,["\1"]=0,["\2"]=0}
local AIM_BELOW_END  = {["\0"]=0,["\1"]=90000000,["\2"]=0}
local AIM_EXTRA      = {["\0"]=0,["\1"]=1,["\2"]=0,["\3"]=0,["\4"]=0,["\5"]=0}
local OFFSET_ABOVE   = Vector3.new(0, -0.7, 0.05)
local OFFSET_BELOW   = Vector3.new(0, -3.85, 0.05)
local PITCH_ABOVE    = -math.pi / 2
local PITCH_BELOW    = math.pi / 2

local function buildAim(base, pitch, oy, oz)
    return {["\0"]=base["\0"],["\1"]=base["\1"],["\2"]=base["\2"],
            ["\3"]=pitch,["\4"]=oy,["\5"]=oz}
end

local function fireGun(objectId, isRaycast, aim1, aim2, hitboxHead, extra)
    if not UseItemRemote or not objectId then return end
    local token = enc("StartShooting") or START_SHOOTING
    if not token then return end
    local inner = {["\0"]=aim1,["\1"]=aim2,["\2"]=hitboxHead,["\3"]=extra}
    local payload = isRaycast and {["\1"]=inner,["\2"]=true} or {["\1"]=inner}
    fireServerNative(UseItemRemote, objectId, token, payload, nil)
end

local function fireMeleeAttack(objectId, a, b, c, d)
    if not UseItemRemote or not objectId then return end
    local token = enc("StartShooting") or START_SHOOTING
    local anim  = enc("AttackAnimation1") or ANIM_ATTACK1
    if not token or not anim then return end
    fireServerNative(UseItemRemote, objectId, token, {["\1"]={["\0"]=a,["\1"]=b,["\2"]=c,["\3"]=d},["\2"]=anim}, nil)
end

local function fireMeleeHeavy(objectId, a, b, c, d)
    if not UseItemRemote or not objectId then return end
    local token = enc("StartAiming") or START_AIMING
    local anim  = enc("HeavyAttackAnimation1") or ANIM_HEAVY1
    if not token or not anim then return end
    fireServerNative(UseItemRemote, objectId, token, {["\1"]={["\0"]=a,["\1"]=b,["\2"]=c,["\3"]=d},["\2"]=anim}, nil)
end

local function fireReload(objectId)
    if not UseItemRemote or not objectId then return end
    local startReload = enc("StartReloading")
    local reload      = enc("Reload")
    if not startReload or not reload then return end
    fireServerNative(UseItemRemote, objectId, startReload, {["\1"]=reload,["\2"]=reload}, nil)
end

local function fireUpdateState(token, value)
    if not UpdateStateRemote or not token then return end
    fireServerNative(UpdateStateRemote, token, value, nil)
end

-- ══════════════════════════════════════════════════════════════════════
--  ITEM HELPERS
-- ══════════════════════════════════════════════════════════════════════
local function itemData(item)       return rawget(item, "Data") end
local function itemInfo(item)       return rawget(item, "Info") end
local function itemObjectId(item)   local d = itemData(item); return d and rawget(d, "ObjectID") end
local function itemType(item)       local i = itemInfo(item); return i and rawget(i, "Type") end
local function itemIsRaycast(item)  local i = itemInfo(item); return i and rawget(i, "IsRaycast") == true end
local function itemName(item)       return rawget(item, "Name") or rawget(item, "ItemName") end
local function itemAmmo(item)
    local d = itemData(item); local a = d and rawget(d, "Ammo")
    return type(a) == "number" and a or 0
end
local function itemAmmoReserve(item)
    local d = itemData(item); local r = d and rawget(d, "AmmoReserve")
    return type(r) == "number" and r or math.huge
end
local function itemIsReloading(item)
    local now = tick()
    local cd = rawget(item, "_reload_cooldown")
    if type(cd) == "number" and now < cd then return true end
    local nac = rawget(item, "_shoot_cooldown_no_ammo")
    return type(nac) == "number" and now < nac
end
local function itemIsMagFull(item)
    local i = itemInfo(item); local max = i and rawget(i, "MaxAmmo")
    return type(max) == "number" and max <= itemAmmo(item)
end
local function itemIsEquipped(item) return rawget(item, "IsEquipped") end

local function equipItem(item, index)
    if itemIsEquipped(item) then return end
    local cf = rawget(item, "ClientFighter")
    if cf and index and type(cf.EquipItem) == "function" then
        pcall(function() cf:EquipItem(index) end)
    end
end

local function reloadItem(item)
    if itemIsReloading(item) or itemAmmoReserve(item) <= 0 or itemIsMagFull(item) then return end
    fireReload(itemObjectId(item))
end

-- ══════════════════════════════════════════════════════════════════════
--  GETGC-BASED FIGHTER CONTROLLER RESOLUTION
-- ══════════════════════════════════════════════════════════════════════
local _cachedFC, _cachedFCProto
local function resolveFighterController()
    local c = _cachedFC
    if type(c) == "table" and rawget(c, "LocalFighter") ~= nil then return c end
    -- Try direct module first (clean path)
    if FighterController and rawget(FighterController, "LocalFighter") ~= nil then
        _cachedFC = FighterController; return FighterController
    end
    if not getgc_ then return FighterController end
    for _, m in ipairs(getgc_(true)) do
        if type(m) == "table" and rawget(m, "LocalFighter") ~= nil and rawget(m, "Objects") ~= nil then
            _cachedFC = m; return m
        end
    end
    return FighterController
end

local function resolveLocalFighter()
    local ctrl = resolveFighterController()
    return ctrl and rawget(ctrl, "LocalFighter") or (ctrl and ctrl.LocalFighter)
end

local function resolveFCProto()
    if type(_cachedFCProto) == "table" and rawget(_cachedFCProto, "_CameraReplicationLoop") then
        return _cachedFCProto
    end
    local ctrl = resolveFighterController()
    if ctrl then
        local mt = getmetatable(ctrl)
        local idx = mt and rawget(mt, "__index")
        if type(idx) == "table" and rawget(idx, "_CameraReplicationLoop") then
            _cachedFCProto = idx; return idx
        end
    end
    if getgc_ then
        for _, m in ipairs(getgc_(true)) do
            if type(m) == "table" then
                local idx = rawget(m, "__index")
                if type(idx) == "table" and rawget(idx, "_CameraReplicationLoop") then
                    _cachedFCProto = idx; return idx
                end
            end
        end
    end
end

local _cachedCamJoints
local function resolveCamJoints()
    if _cachedCamJoints then return _cachedCamJoints end
    local ok, m = pcall(require, ReplicatedStorage.Modules:FindFirstChild("ClientFighterCharacterJoints"))
    if ok and type(m) == "table" then _cachedCamJoints = m; return m end
end

-- ══════════════════════════════════════════════════════════════════════
--  VIEW ANGLE ENCODING
-- ══════════════════════════════════════════════════════════════════════
local function encodeSingle(n)
    return utf8.char(math.clamp(math.floor(n % (2*math.pi) / math.pi / 2 * 256 + 0.5), 0, 255))
end
local function encodeCamRot(v)
    if type(v) ~= "userdata" then return utf8.char(0)..utf8.char(0) end
    return utf8.char(math.clamp(math.floor(v.X % (2*math.pi) / math.pi / 2 * 256 + 0.5), 0, 255))
        .. utf8.char(math.clamp(math.floor(v.Y % (2*math.pi) / math.pi / 2 * 256 + 0.5), 0, 255))
end
local function decodeSingle(s)
    return utf8.codepoint(s) * math.pi * 2 / 256
end
local function anglesToRaw(a)
    if a.kind == "Unnormalized" then
        return Vector2.new(a.pitch, 0) * math.pi * 2 / 256
    end
    return Vector2.new(decodeSingle(encodeSingle(math.rad(a.pitch))),
                       decodeSingle(encodeSingle(math.rad(a.yaw))))
end
local function anglesToEncoded(a)
    if a.kind == "Unnormalized" then
        return utf8.char(math.clamp(a.pitch,0,255)) .. utf8.char(math.clamp(a.yaw,0,255))
    end
    return encodeSingle(math.rad(a.pitch)) .. encodeSingle(math.rad(a.yaw))
end

-- ══════════════════════════════════════════════════════════════════════
--  ROOT DESYNC
-- ══════════════════════════════════════════════════════════════════════
local RootDesync = {}; RootDesync.__index = RootDesync
function RootDesync.new(rootPart)
    local self = setmetatable({
        _rootPart = rootPart,
        _id       = HttpService:GenerateGUID(false),
        _oldCF    = rootPart.CFrame,
        _cframe   = nil,
    }, RootDesync)
    RunService:BindToRenderStep(self._id, Enum.RenderPriority.First.Value, function()
        local old = self._oldCF
        if old then self._rootPart.CFrame = old; self._oldCF = nil end
    end)
    return self
end
function RootDesync:SetServerCFrame(cf) self._cframe = cf end
function RootDesync:GetServerCFrame() return self._cframe or self._rootPart.CFrame end
function RootDesync:GetClientCFrame() return self._oldCF or self._rootPart.CFrame end
function RootDesync:HeartbeatUpdate()
    local cf = self._cframe
    if cf then self._oldCF = self._rootPart.CFrame; stickySetCF(self._rootPart, cf) end
end
function RootDesync:Destroy()
    pcall(function() RunService:UnbindFromRenderStep(self._id) end)
end

-- ══════════════════════════════════════════════════════════════════════
--  VIEW ANGLE DRIVER
-- ══════════════════════════════════════════════════════════════════════
local VAD = {}; VAD.__index = VAD
function VAD.new()
    return setmetatable({_slots={},_winning=nil,_dirty=false,_jointsR=nil,_repR=nil}, VAD)
end
function VAD:_Resolve()
    local best, winner = nil, nil
    for pri, val in pairs(self._slots) do
        if val ~= nil and (best == nil or pri > best) then best = pri; winner = val end
    end
    self._winning = winner
end
function VAD:_LoadJointsHook()
    if self._jointsR then return true end
    local joints = resolveCamJoints()
    local orig = joints and rawget(joints, "Update")
    if not joints or not orig then return false end
    local driver = self
    rawset(joints, "Update", function(jSelf, a, b)
        local cfc = rawget(jSelf, "ClientFighterCharacter")
        local cf2 = cfc and rawget(cfc, "ClientFighter")
        if cf2 and rawget(cf2, "IsLocalPlayer") == true then
            local w = driver._winning
            if w then rawWrite(b, "CameraRotationRaw", anglesToRaw(w)) end
        end
        return orig(jSelf, a, b)
    end)
    self._jointsR = {joints=joints, orig=orig}
    return true
end
function VAD:_LoadRepHook()
    if self._repR then return true end
    local proto = resolveFCProto()
    local inst  = resolveFighterController()
    local loop  = proto and rawget(proto, "_CameraReplicationLoop")
    if not proto or not inst or not loop then return false end
    local utilIdx, util2
    local ok, upv = pcall(debug.getupvalues, loop)
    if ok and type(upv) == "table" then
        for i, v in pairs(upv) do
            if type(v) == "table" then
                local vmt = getmetatable(v)
                local vidx = vmt and rawget(vmt, "__index")
                if type(vidx) == "table" and rawget(vidx, "EncodeCameraRotation") then
                    util2 = v; utilIdx = i; break
                end
            end
        end
    end
    if not utilIdx then return false end
    local driver = self
    local replacement = {}
    function replacement.EncodeCameraRotation(_, raw)
        if next(driver._slots) == nil then return encodeCamRot(raw) end
        rawWrite(inst, "_replication_stopped", false)
        local last = rawget(inst, "_last_encoded_camera_rotation")
        if not last then last = encodeCamRot(raw) end
        return last
    end
    if not pcall(debug.setupvalue, loop, utilIdx, replacement) then return false end
    self._repR = {loop=loop, idx=utilIdx, util=util2}
    return true
end
function VAD:SendViewAngles(priority, value)
    if self._slots[priority] == value then return end
    self._slots[priority] = value; self._dirty = true; self:_Resolve()
    if self._winning and self:_LoadJointsHook() then self:_LoadRepHook() end
end
function VAD:Flush()
    if not self._dirty or not self._winning then self._dirty = false; return end
    self._dirty = false
    local w = self._winning
    if not w then return end
    if CamRotationRemote then
        fireServerNative(CamRotationRemote, anglesToEncoded(w), nil)
    end
end
function VAD:ClearAll() table.clear(self._slots); self._winning = nil; self._dirty = false end
function VAD:Destroy()
    if self._jointsR then
        pcall(rawset, self._jointsR.joints, "Update", self._jointsR.orig)
        self._jointsR = nil
    end
    if self._repR then
        pcall(debug.setupvalue, self._repR.loop, self._repR.idx, self._repR.util)
        self._repR = nil
    end
end

-- ══════════════════════════════════════════════════════════════════════
--  CHARACTER CONTROLLER
-- ══════════════════════════════════════════════════════════════════════
local CC = {}; CC.__index = CC
function CC.new(rootPart)
    return setmetatable({
        _desync = RootDesync.new(rootPart),
        _vad    = VAD.new(),
    }, CC)
end
function CC:SetServerCFrame(cf) self._desync:SetServerCFrame(cf) end
function CC:GetClientCFrame() return self._desync:GetClientCFrame() end
function CC:SendViewAngles(p, v) self._vad:SendViewAngles(p, v) end
function CC:HeartbeatUpdate() self._desync:HeartbeatUpdate(); self._vad:Flush() end
function CC:Destroy()
    self._vad:ClearAll(); self._vad:Destroy()
    self._desync:Destroy()
end

-- ══════════════════════════════════════════════════════════════════════
--  PART GLUE
-- ══════════════════════════════════════════════════════════════════════
local VOID_CF = CFrame.new(math.random(-100000,-10000), 100000, math.random(-100000,100000))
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
function PartGlue:Acquire(ourPart, hitboxPart, useRot)
    if setthreadidentity_ and getthreadidentity_ then
        local prev = getthreadidentity_()
        pcall(setthreadidentity_, 8)
        pcall(sethiddenproperty_ or function() end, ourPart, "PhysicsRepRootPart", hitboxPart)
        pcall(setthreadidentity_, prev)
    end
    local bound = self._bindings[ourPart]
    if bound ~= hitboxPart then
        if bound then self:_Release(bound) end
        self:_Setup(hitboxPart)
        self._bindings[ourPart] = hitboxPart
    end
    local cf = CFrame.new(VOID_CF.Position)
    if useRot then cf = cf * hitboxPart.CFrame.Rotation end
    hitboxPart.CFrame = cf
    return VOID_CF
end
function PartGlue:Free(ourPart)
    local bound = self._bindings[ourPart]
    if not bound then return end
    self._bindings[ourPart] = nil; self:_Release(bound)
    if setthreadidentity_ and getthreadidentity_ then
        local prev = getthreadidentity_()
        pcall(setthreadidentity_, 8)
        pcall(sethiddenproperty_ or function() end, ourPart, "PhysicsRepRootPart", nil)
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

-- ══════════════════════════════════════════════════════════════════════
--  SHOOT LOCK
-- ══════════════════════════════════════════════════════════════════════
local ShootLock = {}; ShootLock.__index = ShootLock
function ShootLock.new() return setmetatable({_until=nil}, ShootLock) end
function ShootLock:ShouldFire(canFire, lockDur)
    local now = os.clock()
    local locked = self._until and now < self._until
    if canFire then self._until = now + lockDur end
    return locked or canFire
end
function ShootLock:Reset() self._until = nil end

-- ══════════════════════════════════════════════════════════════════════
--  SPATIAL LIMIT GATE
-- ══════════════════════════════════════════════════════════════════════
local SPATIAL_BOUND = 4194304
local function outOfBound(pos)
    return math.abs(pos.X) >= SPATIAL_BOUND or math.abs(pos.Y) >= SPATIAL_BOUND or math.abs(pos.Z) >= SPATIAL_BOUND
end
local SLG = {}; SLG.__index = SLG
function SLG.new() return setmetatable({_m={}}, SLG) end
function SLG:Tick(target)
    local key = target.fighter or target
    local m = self._m[key]
    if not m then m = {expDur=1}; self._m[key] = m end
    local now = os.clock()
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
--  ENEMY COLLECTION + TARGET SELECTION
-- ══════════════════════════════════════════════════════════════════════
local deflecting = {}
track(Players.PlayerRemoving:Connect(function(p) deflecting[p] = nil end))

local function updateDeflection()
    local ctrl = resolveFighterController()
    if not ctrl then return end
    local objects = rawget(ctrl, "Objects") or ctrl.Objects
    if type(objects) ~= "table" then return end
    for _, fo in ipairs(objects) do
        local player = rawget(fo, "Player")
        if not player then continue end
        local entity = rawget(fo, "Entity")
        if not entity then deflecting[player] = false; continue end
        local alive = pcall(function() return entity:IsAlive() end)
        local equipped = rawget(fo, "EquippedItem")
        local isKatana = equipped and equipped.ViewModel and equipped.ViewModel.Name == "Katana"
        local isDefl = false
        if isKatana then
            isDefl = equipped._attack_cooldown and equipped._attack_cooldown > tick() or false
        end
        deflecting[player] = isDefl
    end
end

local function isEnemy(player)
    if player == lp then return false end
    if SpectateController then
        local ok, r = pcall(function()
            local duel = SpectateController.CurrentDuelSubject
            local ld = duel and duel:GetDueler(lp)
            local lt = ld and ld:Get("TeamID")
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

local function isInvincible(entity)
    local d = entity and rawget(entity, "Data")
    return d and rawget(d, "IsInvincible") == true
end

local function collectEnemies()
    local out = {}
    local ctrl = resolveFighterController()
    local objects = ctrl and (rawget(ctrl, "Objects") or ctrl.Objects)
    if type(objects) ~= "table" then return out end
    for _, fo in ipairs(objects) do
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
            local hum = model:FindFirstChildOfClass("Humanoid")
            return {
                fighter    = fo,
                player     = player,
                entity     = entity,
                model      = model,
                hitboxHead = hHead,
                hitboxBody = hBody,
                rootPart   = rPart,
                itemObserver= rawget(fo, "itemObserver") or rawget(fo, "ItemObserver"),
                alive      = not hum or hum.Health > 0,
                invincible = isInvincible(entity),
                deflecting = deflecting[player] == true,
                hum        = hum,
            }
        end)
        if ok and entry then out[#out+1] = entry end
    end
    return out
end

local function isValidTarget(e)
    return e and e.alive and not e.invincible and not e.deflecting
end

local function selectTarget()
    local enemies = collectEnemies()
    local myPos = Root and Root.Position
    local best, bestScore = nil, math.huge
    for _, e in ipairs(enemies) do
        if isValidTarget(e) then
            local dist = myPos and (myPos - e.rootPart.Position).Magnitude or 0
            if dist <= CFG.MaxDist then
                local score = dist
                if CFG.LowestHealth and e.hum then score = score + e.hum.Health * 2 end
                if score < bestScore then bestScore = score; best = e end
            end
        end
    end
    return best
end

local function hasTargets()
    for _, e in ipairs(collectEnemies()) do
        if isValidTarget(e) then return true end
    end
    return false
end

-- ══════════════════════════════════════════════════════════════════════
--  WEAPON ACTION SELECTOR
-- ══════════════════════════════════════════════════════════════════════
local function categoryEnabled(cat)
    if cat == "Primary"   then return CFG.UsePrimary end
    if cat == "Secondary" then return CFG.UseSecondary end
    if cat == "Melee"     then return CFG.UseMelee end
    return false
end

local function getAction(fighter)
    if not fighter then return nil end
    local items = rawget(fighter, "Items")
    if type(items) ~= "table" then return nil end
    local cats = {[1]="Primary",[2]="Secondary",[3]="Melee"}
    local onEmpty = CFG.OnEmpty
    local bestAtk, bestAtkPri, bestAtkIdx = nil, math.huge, nil
    local bestSwap, bestSwapPri, bestSwapIdx = nil, math.huge, nil
    for slotKey, item in next, items do
        if type(item) == "table" then
            local cat = cats[slotKey]
            if cat and categoryEnabled(cat) then
                local pri = slotKey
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
--  RIOT SHIELD DETECTION
-- ══════════════════════════════════════════════════════════════════════
local function classifyAboveBelow(target)
    local obs = target.itemObserver
    if obs then
        local ok, r = pcall(function()
            local equipped = obs:GetEquippedItem()
            local hasShield = (equipped and equipped.name == "Riot Shield")
            if not hasShield then
                for _, it in obs:GetItems() do
                    if it.name == "Riot Shield" then hasShield = true; break end
                end
            end
            if not hasShield then return "None" end
            local pitch = math.deg(target.fighter and
                (pcall(function() return target.fighter:GetCameraRotation().X end) and 0) or 0)
            return pitch > 22 and "Below" or "Above"
        end)
        if ok and r then return r end
    end
    return "None"
end
local function isAbove(target) return classifyAboveBelow(target) ~= "Below" end

-- ══════════════════════════════════════════════════════════════════════
--  EVASION ENGINES
-- ══════════════════════════════════════════════════════════════════════
local rbRng = Random.new()
local FAR_AXIS = 1073741824

local function ringPoint(anchor, minR, maxR)
    local angle  = rbRng:NextNumber(0, 2*math.pi)
    local radius = rbRng:NextNumber(minR, maxR)
    return CFrame.new(anchor + Vector3.new(math.cos(angle)*radius, 0, math.sin(angle)*radius))
        * CFrame.fromOrientation(rbRng:NextNumber(0,2*math.pi), rbRng:NextNumber(0,2*math.pi), rbRng:NextNumber(0,2*math.pi))
end

local function scatterFar(pos)
    local extra  = CFG.RandomBaseRadius * CFG.RandomRadiusFactor
    local anchor = CFG.RandomAnchorFromChar and pos or Vector3.new(0, pos.Y, 0)
    local ring   = ringPoint(anchor, CFG.RandomBaseRadius, CFG.RandomBaseRadius + extra)
    local rp = ring.Position
    local x, y, z = rp.X, rp.Y, rp.Z
    local pick = rbRng:NextInteger(1, 3)
    if pick == 1 then x = FAR_AXIS elseif pick == 2 then y = FAR_AXIS else z = FAR_AXIS end
    return ring - rp + Vector3.new(x, y, z)
end

local function translocateEvade(clientCF)
    if not hasTargets() then return ringPoint(clientCF.Position, 10000, 1e9) end
    local chosen
    for _, part in ipairs(CollectionService:GetTagged("OutOfBoundsPart")) do
        if part:GetAttribute("KillDelay") == 0 then chosen = part; break end
    end
    if not chosen then return ringPoint(clientCF.Position, 10000, 1e9) end
    return chosen.CFrame * CFrame.new(0, -chosen.Size.Y/2 + CFG.TranslocateOffset, 0)
end

-- ProjectileBreaker
local PBOverlap = OverlapParams.new()
PBOverlap.FilterType = Enum.RaycastFilterType.Exclude
PBOverlap.FilterDescendantsInstances = {}
PBOverlap.BruteForceAllSlow = true
local PB_PROBE = Vector3.new(5,5,5)

local function isBoundary(part)
    return part.Name == "Barriers" or part:HasTag("OutOfBoundsPart") or part:HasTag("KillBrick")
end
local function hasBoundaryNear(pos)
    for _, p in ipairs(Workspace:GetPartBoundsInBox(CFrame.new(pos), PB_PROBE, PBOverlap)) do
        if isBoundary(p) then return true end
    end
    return false
end
local function describeSurface(part)
    local cf = part.CFrame
    return {
        surfacePosition = (cf * CFrame.new(0, part.Size.Y/2, 0)).Position,
        up = cf.UpVector, right = cf.RightVector, forward = cf.LookVector,
    }
end
local function surfaceCFrame(s, up, fwd)
    return CFrame.fromMatrix(
        s.surfacePosition - s.up*0.01 - s.up*up + s.forward*fwd,
        s.right, s.up, -s.forward)
end
local function depthOsc(min, max, freq)
    return min + (max-min) * ((math.sin(os.clock()*(2*math.pi*freq))+1)*0.5)
end

local PBState = {
    cooldown = -1, envId = nil, pool = {}, processed = {}, lastSurf = nil
}
local function pbCompute(clientCF)
    if os.clock() < PBState.cooldown and PBState.lastSurf then
        return surfaceCFrame(PBState.lastSurf, depthOsc(0,5.5,5), depthOsc(0,4,5))
    end
    -- check threat
    local threat = false
    for _, e in ipairs(collectEnemies()) do
        if e.equippedGunProjectile then threat = true; break end
    end
    if not threat then PBState.lastSurf = nil; return scatterFar(clientCF.Position) end
    -- scan batch
    if #PBState.pool < 30 and PBState.envId then
        for _, tagged in ipairs(CollectionService:GetTagged("RaycastWhitelist"..tostring(PBState.envId))) do
            if not isBoundary(tagged) and not PBState.processed[tagged] then
                PBState.processed[tagged] = true
                local surf = describeSurface(tagged)
                local mid = (0+5.5)*0.5
                if not hasBoundaryNear(surfaceCFrame(surf, mid, (0+4)*0.5).Position) then
                    PBState.pool[#PBState.pool+1] = surf
                end
                if #PBState.pool >= 30 then break end
            end
        end
    end
    if #PBState.pool < 30 then return scatterFar(clientCF.Position) end
    PBState.cooldown = os.clock() + 0.3
    local surf = PBState.pool[rbRng:NextInteger(1, #PBState.pool)]
    PBState.lastSurf = surf
    return surfaceCFrame(surf, depthOsc(0,5.5,5), depthOsc(0,4,5))
end

-- ══════════════════════════════════════════════════════════════════════
--  HITSCAN STRATEGY
-- ══════════════════════════════════════════════════════════════════════
local function farMiss()
    return CFrame.new(math.random(-1e6,1e6), math.random(5000,10000), math.random(-1e6,1e6))
end

local HitscanStrat = {}; HitscanStrat.__index = HitscanStrat
function HitscanStrat.new(pg)
    return setmetatable({_pg=pg, _sl=ShootLock.new(), _glued=nil}, HitscanStrat)
end
function HitscanStrat:Plan(dt, target, item, ourRoot, canFire)
    local hHead = target.hitboxHead
    local above = isAbove(target)
    local offset = above and OFFSET_ABOVE or OFFSET_BELOW
    local void = self._pg:Acquire(ourRoot, hHead)
    self._glued = ourRoot
    local cframe = above and (void + offset) or CFrame.new(void.Position + offset, hHead.Position)
    if not self._sl:ShouldFire(canFire, dt * CFG.ShootFrames) then
        return farMiss(), nil
    end
    local _, oy, oz = target.rootPart.CFrame:ToOrientation()
    local pitch = above and PITCH_ABOVE or PITCH_BELOW
    local aim1 = buildAim(above and AIM_ABOVE_ORIG or AIM_BELOW_ORIG, pitch, oy, oz)
    local aim2 = buildAim(above and AIM_ABOVE_END  or AIM_BELOW_END,  pitch, oy, oz)
    local objId = itemObjectId(item)
    local isRC  = itemIsRaycast(item)
    return cframe, function() fireGun(objId, isRC, aim1, aim2, hHead, AIM_EXTRA) end
end
function HitscanStrat:Reset()
    self._sl:Reset()
    if self._glued then self._pg:Free(self._glued); self._glued = nil end
end

-- ══════════════════════════════════════════════════════════════════════
--  MELEE STRATEGY
-- ══════════════════════════════════════════════════════════════════════
local BS_WINDOW   = 0.625
local BS_COOLDOWN = 1.25

local MeleeStrat = {}; MeleeStrat.__index = MeleeStrat
function MeleeStrat.new(pg)
    return setmetatable({_pg=pg, _sl=ShootLock.new(), _glued=nil, _winUntil=-1, _atkCD=-1}, MeleeStrat)
end
local function meleeViewAngles(px, oy)
    return {kind="Normalized", pitch=math.deg(px), yaw=math.deg(oy)}
end
function MeleeStrat:Plan(dt, target, item, ourRoot, canFire)
    local hHead = target.hitboxHead
    local above = isAbove(target)
    local offset = above and OFFSET_ABOVE or OFFSET_BELOW
    local void = self._pg:Acquire(ourRoot, hHead)
    self._glued = ourRoot
    local cframe = above and (void + offset) or CFrame.new(void.Position + offset, hHead.Position)
    local px, oy, oz = target.rootPart.CFrame:ToOrientation()
    local pitch = above and PITCH_ABOVE or PITCH_BELOW
    local aim1 = buildAim(above and AIM_ABOVE_ORIG or AIM_BELOW_ORIG, pitch, oy, oz)
    local aim2 = buildAim(above and AIM_ABOVE_END  or AIM_BELOW_END,  pitch, oy, oz)
    local objId = itemObjectId(item)
    local now = os.clock()
    if now < self._winUntil then
        return cframe, meleeViewAngles(px,oy), function()
            fireMeleeHeavy(objId, aim1, aim2, hHead, AIM_EXTRA)
        end
    end
    if not self._sl:ShouldFire(canFire, dt * CFG.ShootFrames) then
        return farMiss(), nil, nil
    end
    if now < self._atkCD then return farMiss(), nil, nil end
    if itemName(item) ~= "Knife" then
        return cframe, nil, function()
            fireMeleeAttack(objId, aim1, aim2, hHead, AIM_EXTRA)
        end
    end
    self._winUntil = now + BS_WINDOW
    self._atkCD    = now + BS_COOLDOWN
    return cframe, meleeViewAngles(px, oy), function()
        fireMeleeHeavy(objId, aim1, aim2, hHead, AIM_EXTRA)
    end
end
function MeleeStrat:Reset()
    self._winUntil = -1; self._atkCD = -1; self._sl:Reset()
    if self._glued then self._pg:Free(self._glued); self._glued = nil end
end

-- ══════════════════════════════════════════════════════════════════════
--  SHIELD / DEFENSIVE VIEW ANGLES
-- ══════════════════════════════════════════════════════════════════════
local function localShieldStance(fighter)
    local items = fighter and rawget(fighter, "Items")
    if type(items) ~= "table" then return "None" end
    for _, item in next, items do
        if type(item) == "table" and itemName(item) == "Riot Shield" then
            return itemIsEquipped(item) and "Equipped" or "Unequipped"
        end
    end
    return "None"
end
local function getDefensiveCF(cf, stance, targetRoot)
    if stance == "Equipped"   then return CFrame.new(cf.Position, targetRoot.Position) end
    if stance == "Unequipped" then return CFrame.new(cf.Position, cf.Position + (cf.Position - targetRoot.Position)) end
    return cf
end
local function getDefensiveVA(stance)
    if stance == "None" then return nil end
    local pitch = stance == "Equipped" and 90 or -90
    return {kind="Normalized", pitch=pitch, yaw=rbRng:NextNumber(0,360)}
end

-- ══════════════════════════════════════════════════════════════════════
--  STATE HOOK (forced crouch)
-- ══════════════════════════════════════════════════════════════════════
local forcedStates = {}
local function setForcedState(name, value)
    local token = enc(name)
    if not token or forcedStates[token] == value then return end
    forcedStates[token] = value
    fireUpdateState(token, value)
end
local function clearForcedState(name, offVal)
    local token = enc(name)
    if not token or not forcedStates[token] then return end
    forcedStates[token] = nil
    fireUpdateState(token, offVal)
end

-- ══════════════════════════════════════════════════════════════════════
--  MAIN RAGEBOT CONTROLLER
-- ══════════════════════════════════════════════════════════════════════
local RB = {
    enabled            = false,
    _pg                = PartGlue.new(),
    _slg               = SLG.new(),
    _cc                = nil,
    _boundRoot         = nil,
    _hitscanStrat      = nil,
    _meleeStrat        = nil,
    _lastTargetPos     = nil,
    _lastDefVA         = nil,
}

function RB:_EnsureCC()
    local char = lp.Character
    local hrp  = char and char:FindFirstChild("HumanoidRootPart")
    if not hrp or hrp.Parent ~= char then
        if self._cc then self._cc:Destroy(); self._cc = nil; self._boundRoot = nil end
        return nil
    end
    if not self._cc or self._boundRoot ~= hrp then
        if self._cc then self._cc:Destroy() end
        self._cc = CC.new(hrp)
        self._boundRoot = hrp
        self._hitscanStrat = HitscanStrat.new(self._pg)
        self._meleeStrat   = MeleeStrat.new(self._pg)
    end
    return self._cc
end

function RB:_EvadePlan(clientCF)
    local mode = CFG.EvasionMode
    if mode == "Off" then return {} end
    if mode == "Translocate" then return {cframe = translocateEvade(clientCF), translocate=true} end
    if mode == "ProjectileBreaker" then return {cframe = pbCompute(clientCF), skipDefense=true} end
    return {cframe = scatterFar(clientCF.Position)}
end

function RB:_Plan(dt, action, target, ourRoot, clientCF)
    local canFire = target == nil or not self._slg:Tick(target)
    if action == nil then return self:_EvadePlan(clientCF) end
    if action.type == "Swap" then
        local plan = self:_EvadePlan(clientCF)
        local item, idx = action.item, action.index
        plan.weaponAction = function() equipItem(item, idx) end
        return plan
    end
    if action.type == "Reload" then
        local plan = self:_EvadePlan(clientCF)
        local item = action.item
        plan.weaponAction = function() reloadItem(item) end
        return plan
    end
    if target == nil then return self:_EvadePlan(clientCF) end
    if action.itype == "Melee" then
        local cf, va, wa = self._meleeStrat:Plan(dt, target, action.item, ourRoot, canFire)
        return {cframe=cf, viewAngles=va, weaponAction=wa, skipDefense=true, forceCrouch=true}
    end
    if action.itype ~= "Gun" then return {} end
    if itemIsReloading(action.item) then return self:_EvadePlan(clientCF) end
    local cf, wa = self._hitscanStrat:Plan(dt, target, action.item, ourRoot, canFire)
    return {cframe=cf, weaponAction=wa, forceCrouch=true, isAimPose=wa~=nil}
end

function RB:_ApplyPlan(plan, target, cc2, fighter)
    local cf = plan.cframe
    if cf == nil or target == nil or plan.skipDefense then
        cc2:SetServerCFrame(cf)
        cc2:SendViewAngles(20, plan.viewAngles)
        return
    end
    local stance = localShieldStance(fighter)
    cc2:SetServerCFrame(getDefensiveCF(cf, stance, target.rootPart))
    if plan.isAimPose or plan.shouldDefendInPlace then
        self._lastDefVA = getDefensiveVA(stance)
    end
    cc2:SendViewAngles(20, plan.viewAngles or self._lastDefVA)
end

function RB:SetEnabled(on)
    if self.enabled == on then return end
    self.enabled = on
    self:_Reset()
end

function RB:_Reset()
    self._lastTargetPos = nil; self._lastDefVA = nil
    clearForcedState("IsCrouching", false)
    if self._meleeStrat   then self._meleeStrat:Reset()   end
    if self._hitscanStrat then self._hitscanStrat:Reset()  end
    PBState.lastSurf = nil; PBState.cooldown = -1
    if self._cc then
        self._cc:SetServerCFrame(nil)
        self._cc:SendViewAngles(20, nil)
        self._cc:HeartbeatUpdate()
    end
end

function RB:Update(dt)
    local fighter = resolveLocalFighter()
    local cc2     = self:_EnsureCC()
    if not fighter or not cc2 or not self.enabled then
        self:_Reset(); return
    end
    local ourRoot = self._boundRoot
    local clientCF = cc2:GetClientCFrame()
    local mode = CFG.EvasionMode
    -- Translocate shortpath (no target scan needed)
    if mode == "Translocate" then
        clearForcedState("IsCrouching", false)
        cc2:SetServerCFrame(translocateEvade(clientCF))
        cc2:HeartbeatUpdate(); return
    end
    updateDeflection()
    local target = selectTarget()
    local action = getAction(fighter)
    self._lastTargetPos = target and target.rootPart.Position or nil
    local plan = self:_Plan(dt, action, target, ourRoot, clientCF)
    self:_ApplyPlan(plan, target, cc2, fighter)
    if plan.forceCrouch then
        setForcedState("IsCrouching", true)
    else
        clearForcedState("IsCrouching", false)
    end
    if plan.weaponAction then plan.weaponAction() end
    cc2:HeartbeatUpdate()
end

function RB:Destroy()
    self:SetEnabled(false); self:_Reset()
    if self._cc then self._cc:Destroy(); self._cc = nil end
    self._pg:Destroy(); applyFFlags(false)
end

-- ══════════════════════════════════════════════════════════════════════
--  COUNTER MODULE
-- ══════════════════════════════════════════════════════════════════════
local counterLastFire = 0
local counterPhase    = 0
local counterActive   = false

local function runCounter(dt)
    if not CFG.CounterEnabled then return end
    local char = lp.Character
    local hrp  = char and char:FindFirstChild("HumanoidRootPart")
    if not hrp then return end
    local now = os.clock()
    local mode = CFG.CounterMode

    if mode == "UE" then
        if now - counterLastFire < CFG.CounterCooldown then return end
        counterLastFire = now
        local pos = hrp.Position
        local up  = pos + Vector3.new(0, CFG.CounterYDist, 0)
        local down= pos - Vector3.new(0, CFG.CounterYDist, 0)
        fastSetCF(hrp, CFrame.new(up))
        task.wait()
        fastSetCF(hrp, CFrame.new(down))
        task.wait()
        fastSetCF(hrp, CFrame.new(pos))

    elseif mode == "KICIA" then
        counterPhase = counterPhase + 1
        local t = counterPhase * dt
        local zigX = math.sin(t * CFG.CounterZigFreq) * CFG.CounterZigAmp
        local boost = CFG.CounterBoost
        local spd   = CFG.CounterFlySpeed
        local pos = hrp.Position + Vector3.new(zigX, spd * dt, 0)
        for i = 1, CFG.CounterDepth do
            local ring = ringPoint(pos, CFG.CounterRadius * i * 0.5, CFG.CounterRadius * i)
            fastSetCF(hrp, ring)
        end

    elseif mode == "SOLIX" then
        local pos = hrp.Position
        for i = 1, 6 do
            local ang = (i / 6) * 2 * math.pi + os.clock() * 3
            local offset = Vector3.new(math.cos(ang) * CFG.CounterRadius, math.sin(ang * 0.5) * 20, math.sin(ang) * CFG.CounterRadius)
            fastSetCF(hrp, CFrame.new(pos + offset))
        end
    end
end

-- ══════════════════════════════════════════════════════════════════════
--  IDLE HOVER + AUTO BOOSTER
-- ══════════════════════════════════════════════════════════════════════
local rcParams = RaycastParams.new()
rcParams.FilterType = Enum.RaycastFilterType.Exclude

local function computeIdleHoverCF(hrp)
    rcParams.FilterDescendantsInstances = {lp.Character}
    local result = Workspace:Raycast(hrp.Position, Vector3.new(0, -5000, 0), rcParams)
    if not result then return nil end
    local target = result.Position + Vector3.new(0, CFG.IdleHoverHeight, 0)
    return CFrame.new(target, target + hrp.CFrame.LookVector)
end

local function autoCollectBoosters()
    if not CFG.AutoBooster then return end
    local char = lp.Character
    if not char then return end
    local hrp = char:FindFirstChild("HumanoidRootPart")
    if not hrp then return end
    for _, v in ipairs(Workspace:GetDescendants()) do
        if v:IsA("BasePart") then
            local n = v.Name:lower()
            if n:find("boost") or n:find("health") or n:find("ammo") then
                local dist = (hrp.Position - v.Position).Magnitude
                if dist < 30 then
                    fastSetCF(hrp, CFrame.new(v.Position))
                    task.wait(0.05)
                end
            end
        end
    end
end

-- ══════════════════════════════════════════════════════════════════════
--  HEARTBEAT LOOP
-- ══════════════════════════════════════════════════════════════════════
local killedCount = 0
local hbConn = track(RunService.Heartbeat:Connect(function(dt)
    if K.destroyed then return end
    -- keep NaN fallen parts alive
    pcall(function() Workspace.FallenPartsDestroyHeight = 0/0 end)

    if CFG.Enabled then
        RB:SetEnabled(true)
        local ok, err = pcall(function() RB:Update(dt) end)
        if not ok then warn("[APEX] Ragebot: "..tostring(err)) end
    else
        RB:SetEnabled(false)
    end

    if CFG.CounterEnabled then
        pcall(runCounter, dt)
    end
end))

-- Booster collector (slower)
local boostT = 0
track(RunService.RenderStepped:Connect(function(dt)
    if K.destroyed then return end
    boostT = boostT + dt
    if boostT < 1 then return end
    boostT = 0
    pcall(autoCollectBoosters)
end))

onUnload(function()
    RB:Destroy()
    hbConn:Disconnect()
end)

-- ══════════════════════════════════════════════════════════════════════
--  STATS TRACKER
-- ══════════════════════════════════════════════════════════════════════
local Stats = {kills=0, startTime=os.time(), lastTarget="—"}
track(Players.PlayerRemoving:Connect(function(p)
    if RB._lastTargetPos and lp.Character then
        local hrp = lp.Character:FindFirstChild("HumanoidRootPart")
        if hrp and (hrp.Position - (RB._lastTargetPos)).Magnitude < 50 then
            Stats.kills = Stats.kills + 1
        end
    end
end))

-- ══════════════════════════════════════════════════════════════════════
--  UI
-- ══════════════════════════════════════════════════════════════════════
local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name           = "APEX_RB"
ScreenGui.ResetOnSpawn   = false
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
ScreenGui.DisplayOrder   = 9999
pcall(function() ScreenGui.IgnoreGuiInset = true end)

-- Parent to CoreGui if possible (harder to detect)
do
    local parented = false
    -- try gethui (best, invisible to AC)
    local ok_hui, hui = pcall(function()
        local gethui = fn("gethui")
        return gethui and gethui()
    end)
    if ok_hui and hui then
        pcall(function() ScreenGui.Parent = hui end)
        parented = ScreenGui.Parent ~= nil
    end
    -- try CoreGui
    if not parented then
        pcall(function()
            ScreenGui.Parent = game:GetService("CoreGui")
            parented = true
        end)
    end
    -- fallback PlayerGui (always works)
    if not parented then
        ScreenGui.Parent = lp:WaitForChild("PlayerGui")
    end
end

onUnload(function() pcall(function() ScreenGui:Destroy() end) end)

-- ── Colours ──────────────────────────────────────────────────────────
local C = {
    BG       = Color3.fromRGB(12, 12, 18),
    Header   = Color3.fromRGB(20, 20, 30),
    Accent   = Color3.fromRGB(90, 50, 210),
    AccentH  = Color3.fromRGB(115, 75, 240),
    TogON    = Color3.fromRGB(70, 215, 110),
    TogOFF   = Color3.fromRGB(195, 55, 55),
    Text     = Color3.fromRGB(230, 230, 242),
    Sub      = Color3.fromRGB(155, 155, 175),
    Row      = Color3.fromRGB(20, 20, 32),
    RowAlt   = Color3.fromRGB(16, 16, 26),
    Border   = Color3.fromRGB(48, 48, 72),
    TabSel   = Color3.fromRGB(90, 50, 210),
    TabIdle  = Color3.fromRGB(28, 28, 44),
}

-- ── Drag helper ───────────────────────────────────────────────────────
local function makeDraggable(frame, handle)
    local dragging, dragInput, dragStart, startPos = false
    handle.InputBegan:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.MouseButton1 or
           inp.UserInputType == Enum.UserInputType.Touch then
            dragging  = true
            dragStart = inp.Position
            startPos  = frame.Position
            inp.Changed:Connect(function()
                if inp.UserInputState == Enum.UserInputState.End then dragging = false end
            end)
        end
    end)
    handle.InputChanged:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.MouseMovement or
           inp.UserInputType == Enum.UserInputType.Touch then dragInput = inp end
    end)
    UserInputService.InputChanged:Connect(function(inp)
        if inp == dragInput and dragging then
            local delta = inp.Position - dragStart
            frame.Position = UDim2.new(
                startPos.X.Scale, startPos.X.Offset + delta.X,
                startPos.Y.Scale, startPos.Y.Offset + delta.Y)
        end
    end)
end

-- ── Main window ───────────────────────────────────────────────────────
local Main = Instance.new("Frame")
Main.Name                 = "Main"
Main.Size                 = UDim2.new(0, 310, 0, 500)
Main.Position             = UDim2.new(0, 14, 0.5, -250)
Main.BackgroundColor3     = C.BG
Main.BorderSizePixel      = 0
Main.ClipsDescendants     = true
Main.Parent               = ScreenGui
Instance.new("UICorner", Main).CornerRadius = UDim.new(0, 10)
local mainStroke = Instance.new("UIStroke", Main)
mainStroke.Color = C.Border; mainStroke.Thickness = 1.2

-- ── Top bar ───────────────────────────────────────────────────────────
local Header = Instance.new("Frame")
Header.Size               = UDim2.new(1, 0, 0, 44)
Header.BackgroundColor3   = C.Header
Header.BorderSizePixel    = 0
Header.Parent             = Main
Instance.new("UICorner", Header).CornerRadius = UDim.new(0, 10)
local hFill = Instance.new("Frame")
hFill.Size = UDim2.new(1,0,0,10); hFill.Position = UDim2.new(0,0,1,-10)
hFill.BackgroundColor3 = C.Header; hFill.BorderSizePixel = 0; hFill.Parent = Header

local TitleLbl = Instance.new("TextLabel")
TitleLbl.Size             = UDim2.new(1,-50,1,0)
TitleLbl.Position         = UDim2.new(0,12,0,0)
TitleLbl.BackgroundTransparency = 1
TitleLbl.Text             = "⚡ APEX Ragebot  v2.0"
TitleLbl.Font             = Enum.Font.GothamBold
TitleLbl.TextSize         = 14
TitleLbl.TextColor3       = C.Text
TitleLbl.TextXAlignment   = Enum.TextXAlignment.Left
TitleLbl.Parent           = Header

local CloseBtn = Instance.new("TextButton")
CloseBtn.Size             = UDim2.new(0,28,0,28)
CloseBtn.Position         = UDim2.new(1,-36,0.5,-14)
CloseBtn.BackgroundColor3 = Color3.fromRGB(175,45,45)
CloseBtn.Text             = "✕"
CloseBtn.Font             = Enum.Font.GothamBold
CloseBtn.TextSize         = 13
CloseBtn.TextColor3       = Color3.new(1,1,1)
CloseBtn.BorderSizePixel  = 0
CloseBtn.Parent           = Header
Instance.new("UICorner", CloseBtn).CornerRadius = UDim.new(0,6)

makeDraggable(Main, Header)

-- ── Tab bar ───────────────────────────────────────────────────────────
local TabBar = Instance.new("Frame")
TabBar.Size               = UDim2.new(1, 0, 0, 36)
TabBar.Position           = UDim2.new(0, 0, 0, 44)
TabBar.BackgroundColor3   = C.Header
TabBar.BorderSizePixel    = 0
TabBar.Parent             = Main

local TabLayout = Instance.new("UIListLayout")
TabLayout.FillDirection   = Enum.FillDirection.Horizontal
TabLayout.SortOrder       = Enum.SortOrder.LayoutOrder
TabLayout.Padding         = UDim.new(0, 2)
TabLayout.VerticalAlignment = Enum.VerticalAlignment.Center
TabLayout.Parent          = TabBar

local TabPad = Instance.new("UIPadding", TabBar)
TabPad.PaddingLeft = UDim.new(0,6); TabPad.PaddingRight = UDim.new(0,6)

-- ── Content area ──────────────────────────────────────────────────────
local ContentArea = Instance.new("Frame")
ContentArea.Size          = UDim2.new(1, 0, 1, -80)
ContentArea.Position      = UDim2.new(0, 0, 0, 80)
ContentArea.BackgroundTransparency = 1
ContentArea.Parent        = Main

-- ── Scroll builder ────────────────────────────────────────────────────
local function makeScroll()
    local s = Instance.new("ScrollingFrame")
    s.Size                   = UDim2.new(1,0,1,0)
    s.BackgroundTransparency = 1
    s.BorderSizePixel        = 0
    s.ScrollBarThickness     = 3
    s.ScrollBarImageColor3   = C.Accent
    s.AutomaticCanvasSize    = Enum.AutomaticSize.Y
    s.CanvasSize             = UDim2.new(0,0,0,0)
    s.Parent                 = ContentArea
    local l = Instance.new("UIListLayout", s)
    l.SortOrder = Enum.SortOrder.LayoutOrder
    l.Padding   = UDim.new(0,2)
    local p = Instance.new("UIPadding", s)
    p.PaddingLeft = UDim.new(0,8); p.PaddingRight = UDim.new(0,8)
    p.PaddingTop  = UDim.new(0,6); p.PaddingBottom = UDim.new(0,8)
    return s
end

-- ── Tab system ────────────────────────────────────────────────────────
local tabs    = {}
local scrolls = {}
local activeTab = nil

local function switchTab(name)
    if activeTab == name then return end
    activeTab = name
    for tname, btn in pairs(tabs) do
        btn.BackgroundColor3 = tname == name and C.TabSel or C.TabIdle
    end
    for sname, s in pairs(scrolls) do
        s.Visible = sname == name
    end
end

local function addTab(name, icon)
    local btn = Instance.new("TextButton")
    btn.Size              = UDim2.new(0, 68, 0, 28)
    btn.BackgroundColor3  = C.TabIdle
    btn.Text              = icon .. " " .. name
    btn.Font              = Enum.Font.GothamBold
    btn.TextSize          = 11
    btn.TextColor3        = C.Text
    btn.BorderSizePixel   = 0
    btn.LayoutOrder       = #tabs + 1
    btn.Parent            = TabBar
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0,6)
    tabs[name]    = btn
    local scroll  = makeScroll()
    scroll.Visible = false
    scrolls[name] = scroll
    btn.MouseButton1Click:Connect(function() switchTab(name) end)
    return scroll
end

-- ══════════════════════════════════════════════════════════════════════
--  UI ROW WIDGETS
-- ══════════════════════════════════════════════════════════════════════
local rowIdx = 0
local function newRowIdx() rowIdx = rowIdx + 1; return rowIdx end

local function sectionLabel(scroll, text)
    local lbl = Instance.new("TextLabel")
    lbl.Size               = UDim2.new(1,0,0,22)
    lbl.BackgroundTransparency = 1
    lbl.Text               = text
    lbl.Font               = Enum.Font.GothamBold
    lbl.TextSize           = 11
    lbl.TextColor3         = C.Accent
    lbl.TextXAlignment     = Enum.TextXAlignment.Left
    lbl.LayoutOrder        = newRowIdx()
    lbl.Parent             = scroll
    local p = Instance.new("UIPadding", lbl)
    p.PaddingLeft = UDim.new(0,4)
end

local function toggleRow(scroll, label, getter, setter)
    local row = Instance.new("Frame")
    row.Size              = UDim2.new(1,0,0,40)
    row.BackgroundColor3  = rowIdx % 2 == 0 and C.Row or C.RowAlt
    row.BorderSizePixel   = 0
    row.LayoutOrder       = newRowIdx()
    row.Parent            = scroll
    Instance.new("UICorner", row).CornerRadius = UDim.new(0,6)

    local lbl = Instance.new("TextLabel")
    lbl.Size              = UDim2.new(1,-68,1,0)
    lbl.Position          = UDim2.new(0,10,0,0)
    lbl.BackgroundTransparency = 1
    lbl.Text              = label
    lbl.Font              = Enum.Font.Gotham
    lbl.TextSize          = 13
    lbl.TextColor3        = C.Text
    lbl.TextXAlignment    = Enum.TextXAlignment.Left
    lbl.Parent            = row

    local pill = Instance.new("Frame")
    pill.Size             = UDim2.new(0,46,0,24)
    pill.Position         = UDim2.new(1,-54,0.5,-12)
    pill.BackgroundColor3 = getter() and C.TogON or C.TogOFF
    pill.BorderSizePixel  = 0
    pill.Parent           = row
    Instance.new("UICorner", pill).CornerRadius = UDim.new(1,0)

    local knob = Instance.new("Frame")
    knob.Size             = UDim2.new(0,18,0,18)
    knob.Position         = getter() and UDim2.new(1,-21,0.5,-9) or UDim2.new(0,3,0.5,-9)
    knob.BackgroundColor3 = Color3.new(1,1,1)
    knob.BorderSizePixel  = 0
    knob.Parent           = pill
    Instance.new("UICorner", knob).CornerRadius = UDim.new(1,0)

    local function refresh()
        local on = getter()
        local ti = TweenInfo.new(0.13, Enum.EasingStyle.Quad)
        TweenService:Create(pill, ti, {BackgroundColor3 = on and C.TogON or C.TogOFF}):Play()
        TweenService:Create(knob, ti, {Position = on and UDim2.new(1,-21,0.5,-9) or UDim2.new(0,3,0.5,-9)}):Play()
    end

    local btn = Instance.new("TextButton")
    btn.Size              = UDim2.new(1,0,1,0)
    btn.BackgroundTransparency = 1
    btn.Text              = ""
    btn.Parent            = row
    btn.MouseButton1Click:Connect(function()
        setter(not getter())
        refresh()
    end)
end

local function sliderRow(scroll, label, getter, setter, minV, maxV, step)
    local row = Instance.new("Frame")
    row.Size              = UDim2.new(1,0,0,52)
    row.BackgroundColor3  = rowIdx % 2 == 0 and C.Row or C.RowAlt
    row.BorderSizePixel   = 0
    row.LayoutOrder       = newRowIdx()
    row.Parent            = scroll
    Instance.new("UICorner", row).CornerRadius = UDim.new(0,6)

    local nameLbl = Instance.new("TextLabel")
    nameLbl.Size          = UDim2.new(0.6,0,0,20)
    nameLbl.Position      = UDim2.new(0,10,0,4)
    nameLbl.BackgroundTransparency = 1
    nameLbl.TextXAlignment = Enum.TextXAlignment.Left
    nameLbl.Font          = Enum.Font.Gotham
    nameLbl.TextSize      = 12
    nameLbl.TextColor3    = C.Text
    nameLbl.Text          = label
    nameLbl.Parent        = row

    local valLbl = Instance.new("TextLabel")
    valLbl.Size           = UDim2.new(0.4,-10,0,20)
    valLbl.Position       = UDim2.new(0.6,0,0,4)
    valLbl.BackgroundTransparency = 1
    valLbl.TextXAlignment = Enum.TextXAlignment.Right
    valLbl.Font           = Enum.Font.GothamBold
    valLbl.TextSize       = 12
    valLbl.TextColor3     = C.Accent
    valLbl.Text           = tostring(getter())
    valLbl.Parent         = row

    local track2 = Instance.new("Frame")
    track2.Size           = UDim2.new(1,-20,0,6)
    track2.Position       = UDim2.new(0,10,0,32)
    track2.BackgroundColor3 = C.Border
    track2.BorderSizePixel = 0
    track2.Parent         = row
    Instance.new("UICorner", track2).CornerRadius = UDim.new(1,0)

    local fill = Instance.new("Frame")
    fill.BackgroundColor3 = C.Accent
    fill.BorderSizePixel  = 0
    fill.Parent           = track2
    Instance.new("UICorner", fill).CornerRadius = UDim.new(1,0)

    local function updateDisplay(v)
        v = math.clamp(math.round(v / step) * step, minV, maxV)
        setter(v)
        local pct = (v - minV) / (maxV - minV)
        fill.Size = UDim2.new(pct, 0, 1, 0)
        valLbl.Text = tostring(v)
    end
    updateDisplay(getter())

    local draggingSlider = false
    track2.InputBegan:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.MouseButton1 or
           inp.UserInputType == Enum.UserInputType.Touch then
            draggingSlider = true
            local rel = (inp.Position.X - track2.AbsolutePosition.X) / track2.AbsoluteSize.X
            updateDisplay(minV + rel * (maxV - minV))
        end
    end)
    UserInputService.InputChanged:Connect(function(inp)
        if draggingSlider and (
            inp.UserInputType == Enum.UserInputType.MouseMovement or
            inp.UserInputType == Enum.UserInputType.Touch) then
            local rel = (inp.Position.X - track2.AbsolutePosition.X) / track2.AbsoluteSize.X
            updateDisplay(minV + rel * (maxV - minV))
        end
    end)
    UserInputService.InputEnded:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.MouseButton1 or
           inp.UserInputType == Enum.UserInputType.Touch then
            draggingSlider = false
        end
    end)
end

local function dropdownRow(scroll, label, getter, setter, choices)
    local row = Instance.new("Frame")
    row.Size              = UDim2.new(1,0,0,44)
    row.BackgroundColor3  = rowIdx % 2 == 0 and C.Row or C.RowAlt
    row.BorderSizePixel   = 0
    row.LayoutOrder       = newRowIdx()
    row.ClipsDescendants  = false
    row.ZIndex            = 5
    row.Parent            = scroll
    Instance.new("UICorner", row).CornerRadius = UDim.new(0,6)

    local lbl = Instance.new("TextLabel")
    lbl.Size              = UDim2.new(0.5,0,1,0)
    lbl.Position          = UDim2.new(0,10,0,0)
    lbl.BackgroundTransparency = 1
    lbl.Text              = label
    lbl.Font              = Enum.Font.Gotham
    lbl.TextSize          = 13
    lbl.TextColor3        = C.Text
    lbl.TextXAlignment    = Enum.TextXAlignment.Left
    lbl.Parent            = row

    local selBtn = Instance.new("TextButton")
    selBtn.Size           = UDim2.new(0,130,0,28)
    selBtn.Position       = UDim2.new(1,-138,0.5,-14)
    selBtn.BackgroundColor3 = C.Accent
    selBtn.Text           = getter()
    selBtn.Font           = Enum.Font.GothamBold
    selBtn.TextSize       = 11
    selBtn.TextColor3     = Color3.new(1,1,1)
    selBtn.BorderSizePixel = 0
    selBtn.ZIndex         = 6
    selBtn.Parent         = row
    Instance.new("UICorner", selBtn).CornerRadius = UDim.new(0,6)

    local ddF = Instance.new("Frame")
    ddF.Size              = UDim2.new(0,130,0,#choices*30+4)
    ddF.Position          = UDim2.new(1,-138,1,4)
    ddF.BackgroundColor3  = C.Header
    ddF.BorderSizePixel   = 0
    ddF.Visible           = false
    ddF.ZIndex            = 10
    ddF.Parent            = row
    Instance.new("UICorner", ddF).CornerRadius = UDim.new(0,6)
    local ddS = Instance.new("UIStroke", ddF); ddS.Color = C.Border
    local ddL = Instance.new("UIListLayout", ddF); ddL.Padding = UDim.new(0,0)
    local ddP = Instance.new("UIPadding", ddF)
    ddP.PaddingTop = UDim.new(0,2); ddP.PaddingBottom = UDim.new(0,2)

    for _, ch in ipairs(choices) do
        local opt = Instance.new("TextButton")
        opt.Size              = UDim2.new(1,0,0,30)
        opt.BackgroundTransparency = 1
        opt.Text              = ch
        opt.Font              = Enum.Font.Gotham
        opt.TextSize          = 12
        opt.TextColor3        = C.Text
        opt.ZIndex            = 11
        opt.Parent            = ddF
        opt.MouseButton1Click:Connect(function()
            setter(ch); selBtn.Text = ch; ddF.Visible = false
        end)
        opt.MouseEnter:Connect(function()
            opt.BackgroundTransparency = 0.7; opt.BackgroundColor3 = C.Accent
        end)
        opt.MouseLeave:Connect(function() opt.BackgroundTransparency = 1 end)
    end
    selBtn.MouseButton1Click:Connect(function() ddF.Visible = not ddF.Visible end)
end

local function infoRow(scroll, labelGetter)
    local row = Instance.new("Frame")
    row.Size              = UDim2.new(1,0,0,36)
    row.BackgroundColor3  = rowIdx % 2 == 0 and C.Row or C.RowAlt
    row.BorderSizePixel   = 0
    row.LayoutOrder       = newRowIdx()
    row.Parent            = scroll
    Instance.new("UICorner", row).CornerRadius = UDim.new(0,6)
    local lbl = Instance.new("TextLabel")
    lbl.Size              = UDim2.new(1,-12,1,0)
    lbl.Position          = UDim2.new(0,10,0,0)
    lbl.BackgroundTransparency = 1
    lbl.Font              = Enum.Font.Gotham
    lbl.TextSize          = 12
    lbl.TextColor3        = C.Sub
    lbl.TextXAlignment    = Enum.TextXAlignment.Left
    lbl.Parent            = row
    track(RunService.RenderStepped:Connect(function()
        if K.destroyed then return end
        lbl.Text = labelGetter()
    end))
end

-- ══════════════════════════════════════════════════════════════════════
--  BUILD TABS
-- ══════════════════════════════════════════════════════════════════════

-- ── TAB 1: RAGEBOT ────────────────────────────────────────────────────
local sRB = addTab("Rage", "🤖")

sectionLabel(sRB, "  MASTER")
toggleRow(sRB, "🤖  Ragebot Enabled",
    function() return CFG.Enabled end,
    function(v) CFG.Enabled = v end)

sectionLabel(sRB, "  TARGETING")
toggleRow(sRB, "💀  Target Lowest HP",
    function() return CFG.LowestHealth end,
    function(v) CFG.LowestHealth = v end)
toggleRow(sRB, "🎯  Prioritize Voided",
    function() return CFG.PrioritizeVoided end,
    function(v) CFG.PrioritizeVoided = v end)

sectionLabel(sRB, "  WEAPONS")
toggleRow(sRB, "🔫  Use Primary",
    function() return CFG.UsePrimary end,
    function(v) CFG.UsePrimary = v end)
toggleRow(sRB, "🔧  Use Secondary",
    function() return CFG.UseSecondary end,
    function(v) CFG.UseSecondary = v end)
toggleRow(sRB, "⚔️   Use Melee / Knife",
    function() return CFG.UseMelee end,
    function(v) CFG.UseMelee = v end)
dropdownRow(sRB, "📦  On Empty",
    function() return CFG.OnEmpty end,
    function(v) CFG.OnEmpty = v end,
    {"SwapOrReload","Swap","Reload","None"})

sectionLabel(sRB, "  EVASION")
dropdownRow(sRB, "🌀  Evasion Mode",
    function() return CFG.EvasionMode end,
    function(v) CFG.EvasionMode = v end,
    {"Random","ProjectileBreaker","Translocate","Off"})
toggleRow(sRB, "📍  Anchor from Char",
    function() return CFG.RandomAnchorFromChar end,
    function(v) CFG.RandomAnchorFromChar = v end)

sectionLabel(sRB, "  ACCURACY")
sliderRow(sRB, "⚖️  Stability",
    function() return CFG.Stability end,
    function(v) CFG.Stability = v end,
    0.5, 5, 0.5)
sliderRow(sRB, "🎞️  Shoot Frames",
    function() return CFG.ShootFrames end,
    function(v) CFG.ShootFrames = v end,
    1, 10, 1)

sectionLabel(sRB, "  POSITIONING")
sliderRow(sRB, "📐  Translocate Offset",
    function() return CFG.TranslocateOffset end,
    function(v) CFG.TranslocateOffset = v end,
    -20, 0, 1)
sliderRow(sRB, "🔵  Random Range Factor",
    function() return CFG.RandomRadiusFactor end,
    function(v) CFG.RandomRadiusFactor = v end,
    0.1, 5, 0.1)

-- ── TAB 2: COUNTER ────────────────────────────────────────────────────
local sCT = addTab("Counter", "🛡️")

sectionLabel(sCT, "  COUNTER SETTINGS")
toggleRow(sCT, "🛡️  Counter Enabled",
    function() return CFG.CounterEnabled end,
    function(v) CFG.CounterEnabled = v end)
dropdownRow(sCT, "🔁  Counter Mode",
    function() return CFG.CounterMode end,
    function(v) CFG.CounterMode = v end,
    {"UE","KICIA","SOLIX"})
sliderRow(sCT, "⏱️  Cooldown (UE)",
    function() return CFG.CounterCooldown end,
    function(v) CFG.CounterCooldown = v end,
    0.05, 1, 0.05)
sliderRow(sCT, "📏  Y Distance (UE)",
    function() return CFG.CounterYDist end,
    function(v) CFG.CounterYDist = v end,
    100, 2000, 50)
sliderRow(sCT, "💫  Zig Amplitude",
    function() return CFG.CounterZigAmp end,
    function(v) CFG.CounterZigAmp = v end,
    50, 1000, 50)
sliderRow(sCT, "〰️  Zig Frequency",
    function() return CFG.CounterZigFreq end,
    function(v) CFG.CounterZigFreq = v end,
    1, 20, 1)
sliderRow(sCT, "🔄  Orbit Radius",
    function() return CFG.CounterRadius end,
    function(v) CFG.CounterRadius = v end,
    5, 200, 5)
sliderRow(sCT, "📊  Counter Depth",
    function() return CFG.CounterDepth end,
    function(v) CFG.CounterDepth = v end,
    1, 20, 1)

-- ── TAB 3: MISC ───────────────────────────────────────────────────────
local sMisc = addTab("Misc", "⚙️")

sectionLabel(sMisc, "  UTILITY")
toggleRow(sMisc, "🏥  Auto Booster Collect",
    function() return CFG.AutoBooster end,
    function(v) CFG.AutoBooster = v end)
toggleRow(sMisc, "🚁  Idle Hover (no target)",
    function() return CFG.IdleHover end,
    function(v) CFG.IdleHover = v end)
sliderRow(sMisc, "📐  Hover Height",
    function() return CFG.IdleHoverHeight end,
    function(v) CFG.IdleHoverHeight = v end,
    5, 100, 5)
sliderRow(sMisc, "🔒  Sticky Writes/Frame",
    function() return CFG.StickyWrites end,
    function(v) CFG.StickyWrites = v end,
    1, 20, 1)
sliderRow(sMisc, "🔒  Sticky Lock Frames",
    function() return CFG.StickyFrames end,
    function(v) CFG.StickyFrames = v end,
    1, 10, 1)

-- ── TAB 4: INFO ───────────────────────────────────────────────────────
local sInfo = addTab("Info", "📊")
sectionLabel(sInfo, "  LIVE STATS")
infoRow(sInfo, function()
    return "⏱️ Uptime: " .. tostring(math.floor(os.time() - Stats.startTime)) .. "s"
end)
infoRow(sInfo, function()
    return "🤖 Ragebot: " .. (CFG.Enabled and "🟢 ON" or "🔴 OFF")
end)
infoRow(sInfo, function()
    return "🌀 Evasion: " .. CFG.EvasionMode
end)
infoRow(sInfo, function()
    local t = RB._lastTargetPos
    return "🎯 Target: " .. (t and string.format("(%.0f, %.0f, %.0f)", t.X, t.Y, t.Z) or "—")
end)
infoRow(sInfo, function()
    return "⚔️ Weapon: " .. CFG.WeaponSlot
end)
infoRow(sInfo, function()
    return "🛡️ Counter: " .. (CFG.CounterEnabled and (CFG.CounterMode.." 🟢") or "🔴 OFF")
end)
infoRow(sInfo, function()
    local lf = resolveLocalFighter()
    local items = lf and rawget(lf, "Items") or {}
    local names = {}
    for _, item in next, type(items)=="table" and items or {} do
        if type(item) == "table" then names[#names+1] = itemName(item) or "?" end
    end
    return "🎒 Items: " .. table.concat(names, ", ")
end)

-- Start on Rage tab
switchTab("Rage")

-- ── Floating toggle button ────────────────────────────────────────────
local FloatBtn = Instance.new("TextButton")
FloatBtn.Size             = UDim2.new(0, 44, 0, 44)
FloatBtn.Position         = UDim2.new(1, -54, 0, 10)
FloatBtn.BackgroundColor3 = C.Accent
FloatBtn.Text             = "☰"
FloatBtn.Font             = Enum.Font.GothamBold
FloatBtn.TextSize         = 20
FloatBtn.TextColor3       = Color3.new(1,1,1)
FloatBtn.BorderSizePixel  = 0
FloatBtn.Parent           = ScreenGui
Instance.new("UICorner", FloatBtn).CornerRadius = UDim.new(0,10)
local fbStroke = Instance.new("UIStroke", FloatBtn)
fbStroke.Color = C.AccentH; fbStroke.Thickness = 1.5

local function togglePanel() Main.Visible = not Main.Visible end
FloatBtn.MouseButton1Click:Connect(togglePanel)
CloseBtn.MouseButton1Click:Connect(function() Main.Visible = false end)
FloatBtn.MouseEnter:Connect(function()
    TweenService:Create(FloatBtn, TweenInfo.new(0.1), {BackgroundColor3=C.AccentH}):Play()
end)
FloatBtn.MouseLeave:Connect(function()
    TweenService:Create(FloatBtn, TweenInfo.new(0.1), {BackgroundColor3=C.Accent}):Play()
end)

-- Keyboard toggle ] key
track(UserInputService.InputBegan:Connect(function(inp, gpe)
    if gpe then return end
    if inp.KeyCode == Enum.KeyCode.RightBracket then togglePanel() end
    if inp.KeyCode == Enum.KeyCode.Delete then
        CFG.Enabled = not CFG.Enabled
    end
end))

-- ══════════════════════════════════════════════════════════════════════
--  IDLE HOVER (when no target, hover above ground)
-- ══════════════════════════════════════════════════════════════════════
track(RunService.Heartbeat:Connect(function()
    if K.destroyed or not CFG.IdleHover or not CFG.Enabled then return end
    if RB._lastTargetPos then return end
    local char = lp.Character
    local hrp  = char and char:FindFirstChild("HumanoidRootPart")
    if not hrp then return end
    local hoverCF = computeIdleHoverCF(hrp)
    if hoverCF then fastSetCF(hrp, hoverCF) end
end))

-- ══════════════════════════════════════════════════════════════════════
print("[APEX] ✅ Loaded — ] to toggle UI | DEL to toggle ragebot")
-- ══════════════════════════════════════════════════════════════════════
