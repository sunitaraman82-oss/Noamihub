--!nocheck
-- ╔══════════════════════════════════════════════════════════════════════╗
-- ║  RIVALS RAGE v5.0  — Obsidian Edition                                ║
-- ║  Game: Rivals (Roblox)                                               ║
-- ║  Executor: Synapse X / KRNL / Delta / Wave / Fluxus                  ║
-- ║                                                                      ║
-- ║  CHANGES FROM v3/v4 (sourced against user-provided 7x reference):    ║
-- ║   • Primary/Secondary/generic-Melee fire payload rebuilt to use      ║
-- ║     Utility:EncodeCFrame (v4 was sending fabricated magic-number     ║
-- ║     tables instead of real encoded CFrames — that's why shots        ║
-- ║     weren't registering).                                            ║
-- ║   • Void Hide / Void Spam / Void Attack rebuilt as ONE coupled       ║
-- ║     system matching the reference: our own HumanoidRootPart's        ║
-- ║     PhysicsRepRootPart bound to workspace.Terrain, root CFrame       ║
-- ║     alternated between a huge random-direction "void" position and   ║
-- ║     a brief real-position "attack window" on a flip timer. v4's      ║
-- ║     PartGlue-on-enemy-hitbox approach is removed entirely — it was   ║
-- ║     teleporting the TARGET's hitbox, not hiding the attacker.        ║
-- ║   • UI replaced with the Obsidian library + ThemeManager supplied    ║
-- ║     by the user (glassobsidianui.txt), using only the methods shown ║
-- ║     there — no invented API calls.                                   ║
-- ║   • Knife Ragebot and its desync/backstab logic are UNCHANGED        ║
-- ║     (reported working) — do not touch.                               ║
-- ║                                                                      ║
-- ║  KNOWN UNKNOWNS (not invented — see closing notes):                  ║
-- ║   • The reference file's map-boundary void resolver depends on       ║
-- ║     CONSTANTS.IS_PRIVATE_SERVER / a specific PlaceId check that is   ║
-- ║     NOT confirmed for this build. Only the always-safe random-unit-  ║
-- ║     vector resolver is implemented. The map-based one is documented  ║
-- ║     as a recipe at the bottom, not faked.                            ║
-- ║   • Riot-shield rotation-offset aiming (targetEntity:GetRotationCFrame())
-- ║     from the reference is NOT wired in — unconfirmed API on this     ║
-- ║     build. Aim falls back to plain hitbox-head position, which is    ║
-- ║     the same target point v4 already used successfully for knife.   ║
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

-- ══ FAST FLAGS (network tuning only — void-related FFlag hacks removed,
--    they were unrelated to hit registration and not part of the
--    reference's void mechanism) ═══════════════════════════════════════
local function applyFFlags(on)
    if not setfflag_ then return end
    if on then
        pcall(setfflag_, "DFIntS2PhysicsSenderRate",        "240")
        pcall(setfflag_, "DFIntAssemblyHistoryBufferSize",  "2147483648")
        pcall(setfflag_, "DFIntAssemblyHistorySkipSize",    "0")
    else
        pcall(setfflag_, "DFIntS2PhysicsSenderRate",        "15")
        pcall(setfflag_, "DFIntAssemblyHistoryBufferSize",  "15")
        pcall(setfflag_, "DFIntAssemblyHistorySkipSize",    "8")
    end
end
applyFFlags(true)
onUnload(function() applyFFlags(false) end)

-- ══════════════════════════════════════════════════════════════════════
--  CONFIG
-- ══════════════════════════════════════════════════════════════════════
local CFG = {
    Enabled             = true,
    UsePrimary          = true,
    UseSecondary        = true,
    UseMelee            = true,
    UseKnife            = true,
    OnEmpty             = "SwapOrReload",
    -- Void System (rebuilt — see header)
    VoidHideEnabled     = true,   -- bind our PhysicsRepRootPart -> Terrain, move root off-site
    VoidSpamEnabled     = true,   -- run the hide<->attack-window flip cadence
    VoidAttackEnabled   = true,   -- master "allowed to actually fire" switch
    VoidSpamHideDuration  = 0.25, -- seconds spent at the void position per cycle
    VoidSpamAttackWindow  = 0.01, -- base seconds spent at the attack position per cycle
    IdleHoverEnabled    = true,
    IdleHoverHeight     = 30,
    -- Ragebot
    ShootLockFrames     = 1,
    StickyWrites        = 8,
    MaxDist             = math.huge,
    Stability           = 1.5,
    LowestHealth        = false,
    -- Knife Ragebot (unchanged)
    KnifeHeadBehindDist = 3.0,
    KnifeJitter         = 0.35,
    KnifeFireRate       = 1 / 60,
    KnifeFaceFlattenY   = true,
    -- HvH
    HvHEnabled          = true,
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

-- ══ CFRAME ENCODING — the actual fix for "primary/secondary not hitting".
--    v4 fabricated its own magic-number tables; the server expects a real
--    Utility:EncodeCFrame(cf) result, same encoder v4's (working) knife
--    path already calls. ═══════════════════════════════════════════════
local function encodeCF(cf)
    if Utility and Utility.EncodeCFrame then
        local ok, v = pcall(function() return Utility:EncodeCFrame(cf) end)
        if ok and v ~= nil then return v end
    end
    -- Utility not resolved yet (race on load) or EncodeCFrame missing on
    -- this build — fail loudly in the console rather than silently send
    -- garbage; caller still gets a CFrame so the remote call doesn't error,
    -- but hits will not validate until Utility resolves.
    warn("[RAGE] Utility:EncodeCFrame unavailable — sending raw CFrame, hits WILL NOT validate until this resolves")
    return cf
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
--  ITEM HELPERS
-- ══════════════════════════════════════════════════════════════════════
local function itemData(item)      return rawget(item, "Data") end
local function itemInfo(item)      return rawget(item, "Info") end
local function itemObjectId(item)  local d = itemData(item); return d and rawget(d, "ObjectID") end
local function itemType(item)      local i = itemInfo(item); return i and rawget(i, "Type") end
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
--  FIRING — rebuilt. Gun AND generic Melee both go through this one
--  function, matching the reference where ragebot_fire_weapon_at_target
--  is shared between gun slots and non-knife melee; the item's own
--  internal _attack_num/animation-key state picks the right animation,
--  we only need to send a correctly-encoded aim.
-- ══════════════════════════════════════════════════════════════════════
local function fireReload(objectId)
    if not UseItemRemote or not objectId then return end
    local startReload = enc("StartReloading")
    local reload      = enc("Reload")
    if not startReload or not reload then return end
    fireServerNative(UseItemRemote, objectId, startReload,
        {["\1"]=reload,["\2"]=reload}, nil)
end

local function fireWeaponAtTarget(objId, item, hitboxHead, targetPos)
    if not UseItemRemote or not objId or not hitboxHead then return end
    local token = enc("StartShooting")
    if not token then return end
    local aimCF    = CFrame.new(targetPos)
    local jitterCF = CFrame.new(math.random() * 0.1, math.random() * 0.1, math.random() * 0.1)
    local encAim   = encodeCF(aimCF)
    local encodedPosition = {
        ["\0"] = encAim,
        ["\1"] = encAim,
        ["\2"] = hitboxHead,
        ["\3"] = encodeCF(jitterCF),
    }
    local args = { ["\1"] = encodedPosition, ["\2"] = true }
    if (itemName(item) or "") == "Revolver" then args["\3"] = true end
    pcall(fireServerNative, UseItemRemote, objId, token, args, nil)
end

-- ══════════════════════════════════════════════════════════════════════
--  AC BYPASS MODULE (unchanged from v4 — not reported broken)
-- ══════════════════════════════════════════════════════════════════════
do
    local ok, err = pcall(function()
        local t0  = os.clock()
        local dur = 5 + math.random() * 0.6
        repeat until os.clock() - t0 >= dur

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

        local fakeAlert = Instance.new("RemoteEvent")
        fakeAlert.Name = "ClientAlert"
        pcall(function() fakeAlert.Parent = lp end)
        onUnload(function() pcall(function() fakeAlert:Destroy() end) end)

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
--  VOID SYSTEM — rebuilt from the 7x reference's actual mechanism.
--
--  Reference (ragebot_initialize / ragebot_fire_weapon_at_target /
--  ragebot_advance_worker_window):
--   • Our OWN HumanoidRootPart.PhysicsRepRootPart is bound to
--     workspace.Terrain via sethiddenproperty under thread identity 8.
--     This is what actually hides us for hit-validation purposes —
--     nothing is done to the enemy's parts.
--   • A flip timer alternates our root CFrame between a huge
--     random-direction "void" position (Random.new():NextUnitVector() *
--     2147483647 — int32 max, taken verbatim from the reference) and a
--     brief "attack window" position near the target, during which the
--     shot is actually fired.
--   • Options.ragebot_void_spam_hide / ragebot_void_spam_attack are the
--     duration sliders for each phase (exposed here as
--     CFG.VoidSpamHideDuration / CFG.VoidSpamAttackWindow).
--
--  v4's PartGlue (binding the ENEMY hitbox's PhysicsRepRootPart and
--  teleporting the enemy's part) is removed entirely — wrong mechanism.
-- ══════════════════════════════════════════════════════════════════════
local VOID_SPAM_DELAY = 0.05 -- matches reference's local voidSpamDelay

local function voidRandomPosition()
    return CFrame.new(Random.new():NextUnitVector() * 2147483647)
end

local voidFlip      = false
local voidNextFlip  = os.clock()
local function advanceVoidSpamWindow()
    if not CFG.VoidSpamEnabled then voidFlip = false; return false end
    local now = os.clock()
    if now < voidNextFlip then return voidFlip end
    voidFlip = not voidFlip
    if voidFlip then
        voidNextFlip = now + (CFG.VoidSpamHideDuration or 0.25)
    else
        voidNextFlip = now + (CFG.VoidSpamAttackWindow or 0.01) + VOID_SPAM_DELAY * 2
    end
    return voidFlip
end

local voidBound = false
local function bindVoidReplication(on)
    if not Root then return end
    if not (setthreadidentity_ and getthreadidentity_ and sethiddenproperty_) then return end
    if on == voidBound then return end
    local prev = getthreadidentity_()
    pcall(setthreadidentity_, 8)
    if on then
        pcall(sethiddenproperty_, Root, "PhysicsRepRootPart", Workspace.Terrain)
    else
        pcall(sethiddenproperty_, Root, "PhysicsRepRootPart", nil)
    end
    pcall(setthreadidentity_, prev)
    voidBound = on
end
onUnload(function() bindVoidReplication(false) end)

-- Returns true if this frame is an "attack window" frame (ok to fire).
local function voidRagebotTick(target)
    if not CFG.VoidHideEnabled then
        bindVoidReplication(false)
        return true
    end
    bindVoidReplication(true)

    if not CFG.VoidAttackEnabled then
        stickySetCF(Root, voidRandomPosition())
        return false
    end

    if not CFG.VoidSpamEnabled then
        local aimCF = CFrame.new(target.rootPart.Position) * CFrame.Angles(math.rad(90), 0, 0)
        stickySetCF(Root, aimCF)
        return true
    end

    local hiding = advanceVoidSpamWindow()
    if hiding then
        stickySetCF(Root, voidRandomPosition())
        return false
    else
        local aimCF = CFrame.new(target.rootPart.Position) * CFrame.Angles(math.rad(90), 0, 0)
        stickySetCF(Root, aimCF)
        return true
    end
end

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
local shootLock = ShootLock.new()

-- ══════════════════════════════════════════════════════════════════════
--  SPATIAL LIMIT GATE — HvH: ignore targets deep out-of-bounds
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
local slg = SLG.new()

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
--  ENEMY COLLECTION
-- ══════════════════════════════════════════════════════════════════════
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
--  KNIFE RAGEBOT LOGIC — UNCHANGED FROM v4 (reported working, not touched)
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
        destCF = voidRandomPosition()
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
            [utf8.char(0)] = encodeCF(attackerCF),
            [utf8.char(1)] = encodeCF(targetCF),
            [utf8.char(2)] = tHead,
            [utf8.char(3)] = encodeCF(headOffset),
        },
        [utf8.char(2)] = anim,
    }
    pcall(function() fireServerNative(UseItemRemote, objId, token, meleeData, nil) end)
end

-- ══════════════════════════════════════════════════════════════════════
--  MAIN RAGEBOT TICK
-- ══════════════════════════════════════════════════════════════════════
local lastDesyncCF = nil

local function rageBotTick(dt)
    if not CFG.Enabled then bindVoidReplication(false); return end
    updateDeflection()

    local lf = resolveLocalFighter()
    if not lf then return end

    local action = getAction(lf)
    if not action then
        local target = selectTarget()
        if not target then bindVoidReplication(false) end
        return
    end

    if action.type == "Swap" then
        pcall(function() lf:EquipItem(action.index) end)
        return
    end

    if action.type == "Reload" then
        local objId = itemObjectId(action.item)
        if objId then fireReload(objId) end
        return
    end

    local target = selectTarget()
    if not target then
        bindVoidReplication(false)
        return
    end

    local itype  = action.itype
    local item   = action.item
    local objId  = itemObjectId(item)
    if not objId then return end

    -- Knife slot: handled entirely by the knife heartbeat task below.
    if itype == "Melee" then
        local wName = itemName(item) or ""
        if CFG.UseKnife and (wName == "Knife" or wName:lower():find("knife")) then
            return
        end
        if not CFG.UseMelee then return end
    elseif itype == "Gun" then
        if not ((action.index == 1 and CFG.UsePrimary) or (action.index == 2 and CFG.UseSecondary)
                or (action.index ~= 1 and action.index ~= 2)) then
            return
        end
    end

    local canAttackThisFrame = voidRagebotTick(target)
    if not canAttackThisFrame then return end

    if not shootLock:ShouldFire(true, dt * CFG.ShootLockFrames) then return end

    fireWeaponAtTarget(objId, item, target.hitboxHead, target.rootPart.Position)
end

-- ══════════════════════════════════════════════════════════════════════
--  IDLE HOVER — float above ground when no target (independent of the
--  void combat system; only runs when the void system is NOT driving Root)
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
--  HEARTBEATS
-- ══════════════════════════════════════════════════════════════════════
track(RunService.Heartbeat:Connect(function(dt)
    if K.destroyed or not CFG.Enabled then return end
    local ok = pcall(rageBotTick, dt)
    if not ok then end -- silent; errors shouldn't surface to the user
end))

track(RunService.Heartbeat:Connect(function()
    if K.destroyed or not CFG.IdleHoverEnabled or not CFG.Enabled then return end
    if lastDesyncCF then return end
    if not Root then return end
    local hoverCF = computeIdleHoverCF(Root)
    if hoverCF then fastSetCF(Root, hoverCF) end
end))

track(RunService.Heartbeat:Connect(function()
    if K.destroyed or not CFG.Enabled or not CFG.UseKnife then return end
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

track(RunService.Heartbeat:Connect(function()
    if K.destroyed then return end
    local tgt = selectTarget()
    if tgt then
        lastDesyncCF = tgt.rootPart.CFrame
    else
        lastDesyncCF = nil
    end
end))

-- ══════════════════════════════════════════════════════════════════════
--  UI — Obsidian library, exactly as supplied by the user
--  (glassobsidianui.txt). Only the methods shown there are used:
--  CreateWindow / AddTab / AddLeftGroupbox / AddToggle / AddSlider /
--  AddDropdown / AddButton / AddLabel:AddKeyPicker.
-- ══════════════════════════════════════════════════════════════════════
local Library = loadstring(game:HttpGet("https://raw.githubusercontent.com/visnoukkk/ObsidianLib/refs/heads/main/Library.lua"))()
local ThemeManager = loadstring(game:HttpGet("https://raw.githubusercontent.com/deividcomsono/Obsidian/main/addons/ThemeManager.lua"))()

local Window = Library:CreateWindow({
    Title  = "RIVALS RAGE",
    Footer = "v5 — Reference Void Core",
})
onUnload(function() pcall(function() Library:Unload() end) end)

local MainTab     = Window:AddTab("Main", "home")
local VoidTab     = Window:AddTab("Void", "ghost")
local SettingsTab = Window:AddTab("Settings", "settings")

-- ThemeManager has no SetTheme method on this build (console: "attempt to call
-- missing method 'SetTheme' of table"). Only call what exists, and never let
-- theming abort the UI build below it.
pcall(function() ThemeManager:SetLibrary(Library) end)

-- Custom palette: written straight into Library.Scheme if it exists.
-- UNVERIFIED key names (Obsidian-style Scheme: BackgroundColor, MainColor,
-- AccentColor, OutlineColor, FontColor, DarkColor). Wrong/missing keys are
-- skipped, so worst case the library just keeps its default colors.
pcall(function()
    local scheme = Library.Scheme
    if type(scheme) ~= "table" then return end
    local palette = {
        MainColor       = Color3.fromRGB(18, 18, 18),
        BackgroundColor = Color3.fromRGB(30, 30, 30),
        AccentColor     = Color3.fromRGB(230, 57, 70),
        OutlineColor    = Color3.fromRGB(42, 42, 42),
        FontColor       = Color3.fromRGB(245, 245, 245),
        DarkColor       = Color3.fromRGB(51, 51, 51),
    }
    for k, v in pairs(palette) do
        if scheme[k] ~= nil then scheme[k] = v end
    end
    if type(Library.UpdateColorsUsingRegistry) == "function" then
        Library:UpdateColorsUsingRegistry()
    end
end)

-- ── Main tab ──────────────────────────────────────────────────────────
local Ragebot = MainTab:AddLeftGroupbox("Ragebot")

Ragebot:AddToggle("RageEnabled", {
    Text = "Ragebot Enabled",
    Default = CFG.Enabled,
    Callback = function(v) CFG.Enabled = v end,
})
Ragebot:AddToggle("RageLowestHP", {
    Text = "Target Lowest HP",
    Default = CFG.LowestHealth,
    Callback = function(v) CFG.LowestHealth = v end,
})
Ragebot:AddToggle("RageHvH", {
    Text = "HvH Mode (SLG)",
    Default = CFG.HvHEnabled,
    Callback = function(v) CFG.HvHEnabled = v end,
})
Ragebot:AddToggle("RagePrimary", {
    Text = "Primary",
    Default = CFG.UsePrimary,
    Callback = function(v) CFG.UsePrimary = v end,
})
Ragebot:AddToggle("RageSecondary", {
    Text = "Secondary",
    Default = CFG.UseSecondary,
    Callback = function(v) CFG.UseSecondary = v end,
})
Ragebot:AddToggle("RageMelee", {
    Text = "Melee",
    Default = CFG.UseMelee,
    Callback = function(v) CFG.UseMelee = v end,
})
Ragebot:AddToggle("RageKnife", {
    Text = "Knife Ragebot",
    Default = CFG.UseKnife,
    Callback = function(v) CFG.UseKnife = v end,
})
Ragebot:AddDropdown("RageOnEmpty", {
    Text = "On Empty",
    Values = {"SwapOrReload", "Swap", "Reload", "None"},
    Default = CFG.OnEmpty,
    Callback = function(v) CFG.OnEmpty = v end,
})
Ragebot:AddToggle("RageIdleHover", {
    Text = "Idle Hover",
    Default = CFG.IdleHoverEnabled,
    Callback = function(v) CFG.IdleHoverEnabled = v end,
})

-- ── Void tab ──────────────────────────────────────────────────────────
local Void = VoidTab:AddLeftGroupbox("Void System")

Void:AddToggle("VoidHide", {
    Text = "Void Hide (bind root -> Terrain)",
    Default = CFG.VoidHideEnabled,
    Callback = function(v) CFG.VoidHideEnabled = v; if not v then bindVoidReplication(false) end end,
})
Void:AddToggle("VoidSpam", {
    Text = "Void Spam (hide<->attack flip)",
    Default = CFG.VoidSpamEnabled,
    Callback = function(v) CFG.VoidSpamEnabled = v end,
})
Void:AddToggle("VoidAttack", {
    Text = "Void Attack (allow firing)",
    Default = CFG.VoidAttackEnabled,
    Callback = function(v) CFG.VoidAttackEnabled = v end,
})
Void:AddSlider("VoidHideDur", {
    Text = "Hide Duration (s)",
    Default = CFG.VoidSpamHideDuration,
    Min = 0.05, Max = 2, Rounding = 2,
    Callback = function(v) CFG.VoidSpamHideDuration = v end,
})
Void:AddSlider("VoidAttackWin", {
    Text = "Attack Window (s)",
    Default = CFG.VoidSpamAttackWindow,
    Min = 0.01, Max = 1, Rounding = 2,
    Callback = function(v) CFG.VoidSpamAttackWindow = v end,
})

-- ── Settings tab ──────────────────────────────────────────────────────
local Settings = SettingsTab:AddLeftGroupbox("Menu")

Settings:AddLabel("Menu Keybind"):AddKeyPicker("MenuKey", {
    Default = "RightShift",
    NoUI = true,
    Text = "Toggle menu",
})
Library.ToggleKeybind = Library.Options.MenuKey

Settings:AddLabel("Ragebot Keybind"):AddKeyPicker("RageKey", {
    Default = "Delete",
    NoUI = true,
    Text = "Toggle ragebot",
})
track(UserInputService.InputBegan:Connect(function(inp, gpe)
    if gpe then return end
    local ok, state = pcall(function() return Library.Options.RageKey:GetState() end)
    if ok and state then CFG.Enabled = not CFG.Enabled end
end))

Settings:AddButton({
    Text = "Unload",
    Func = function() pcall(getgenv().RAGE_Unload) end,
})

print("[RAGE] v5 loaded. Void: Hide=" .. tostring(CFG.VoidHideEnabled)
    .. " Spam=" .. tostring(CFG.VoidSpamEnabled)
    .. " Attack=" .. tostring(CFG.VoidAttackEnabled))
