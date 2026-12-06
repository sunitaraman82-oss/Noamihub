--!nocheck
-- ╔══════════════════════════════════════════════════════════════════════╗
-- ║  RIVALS RAGE v7.0  — Full Ragebot Rebuild                           ║
-- ║  Game: Rivals (Roblox)                                              ║
-- ║                                                                     ║
-- ║  CHANGES FROM v6:                                                   ║
-- ║   • Ragebot (gun + generic melee) completely rebuilt to match       ║
-- ║     Ragebot.lua reference line-for-line:                            ║
-- ║     - getEquippedItem: character:FindFirstChild("EquippedItem")     ║
-- ║     - getHitbox: HitboxHead → Head → HumanoidRootPart               ║
-- ║     - getRotationCFrame: part.CFrame.Rotation (NOT GetRotationCF)  ║
-- ║     - getAnimationKeys: item.ViewModel:GetAnimationKeys()           ║
-- ║     - voidSpamRanged payload: NO startAiming field (gun omits it)   ║
-- ║     - voidSpamMelee payload: startAiming=true, heavyAttackNum       ║
-- ║     - Revolver: id only, no objectId, no startAiming                ║
-- ║     - fireUseItem: UseItemRemote:FireServer(payload) single-arg     ║
-- ║     - Riot Shield rotation: checks hasRiotShield on the target      ║
-- ║       character, then passes hitbox to getRotationCFrame            ║
-- ║     - Reload: item:StartReloading() only (no remote fire)           ║
-- ║     - Item access: character:FindFirstChild("EquippedItem"), NOT    ║
-- ║       FighterController.LocalFighter.EquippedItem                   ║
-- ║     - weapon name string: itemName(item) used as "item" field       ║
-- ║       (closest to Options.ragebot_weapon.Value in reference)        ║
-- ║     - Attack cooldown check for melee: HeavyAttackCooldown          ║
-- ║     - ammo check: item.Data.Ammo / item.Data.AmmoReserve            ║
-- ║   • Knife ragebot: UNCHANGED from v5/v6 (reported sometimes works   ║
-- ║     — do not touch per instructions)                                ║
-- ║   • Void system: UNCHANGED from v5/v6                               ║
-- ║                                                                     ║
-- ║  KNOWN UNKNOWNS (same as before — not invented):                    ║
-- ║   • Options.ragebot_weapon.Value from the reference is a UI string  ║
-- ║     we don't have — itemName(item) is used instead; if hits still   ║
-- ║     miss, this field is the first thing to verify in Cheat Engine   ║
-- ║     (spy the FireServer call and check what "item" contains).       ║
-- ║   • hasRiotShield checks item.Name == "Riot Shield" on the target   ║
-- ║     character's equipped item — unverified on this build.           ║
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
local Players          = cloneref(game:GetService("Players"))
local RepS             = cloneref(game:GetService("ReplicatedStorage"))
local RunService       = cloneref(game:GetService("RunService"))
local UserInputService = game:GetService("UserInputService")
local HttpService      = game:GetService("HttpService")
local Workspace        = game:GetService("Workspace")
local lp               = Players.LocalPlayer

-- ══ EXECUTOR SHIMS ════════════════════════════════════════════════════
local function fn(name)
    local v
    pcall(function() v = getfenv(0)[name] end)
    if type(v) ~= "function" then pcall(function() v = getfenv()[name] end) end
    return type(v) == "function" and v or nil
end
local sethiddenproperty_ = fn("sethiddenproperty")
local getthreadidentity_ = fn("getthreadidentity") or fn("getidentity")
local setthreadidentity_ = fn("setthreadidentity") or fn("setidentity")
local hookfunction_      = fn("hookfunction")
local hookmetamethod_    = fn("hookmetamethod")
local newcclosure_       = fn("newcclosure")
local getnamecallmethod_ = fn("getnamecallmethod")
local getconnections_    = fn("getconnections")
local checkcaller_       = fn("checkcaller")
local getrenv_           = fn("getrenv")
local setfflag_          = fn("setfflag") or fn("sfflag")
local newcclosure        = newcclosure_ or function(f) return f end
local clonefunction      = (type(clonefunction) == "function") and clonefunction or function(f) return f end

-- ══ GLOBAL STATE / LIFECYCLE ══════════════════════════════════════════
local K = { connections = {}, cleanups = {}, destroyed = false }
getgenv().RAGE_Unload = function()
    K.destroyed = true
    for i = #K.cleanups, 1, -1 do pcall(K.cleanups[i]) end
    for _, c in ipairs(K.connections) do pcall(function() c:Disconnect() end) end
    table.clear(K.connections); table.clear(K.cleanups)
end
local function track(c)    K.connections[#K.connections + 1] = c; return c end
local function onUnload(f) K.cleanups[#K.cleanups + 1] = f end

-- ══ FAST FLAGS ════════════════════════════════════════════════════════
local function applyFFlags(on)
    if not setfflag_ then return end
    if on then
        pcall(setfflag_, "DFIntS2PhysicsSenderRate",       "240")
        pcall(setfflag_, "DFIntAssemblyHistoryBufferSize", "2147483648")
        pcall(setfflag_, "DFIntAssemblyHistorySkipSize",   "0")
    else
        pcall(setfflag_, "DFIntS2PhysicsSenderRate",       "15")
        pcall(setfflag_, "DFIntAssemblyHistoryBufferSize", "15")
        pcall(setfflag_, "DFIntAssemblyHistorySkipSize",   "8")
    end
end
applyFFlags(true)
onUnload(function() applyFFlags(false) end)

-- ══════════════════════════════════════════════════════════════════════
--  CONFIG
-- ══════════════════════════════════════════════════════════════════════
local CFG = {
    Enabled              = true,
    UsePrimary           = true,
    UseSecondary         = true,
    UseMelee             = true,
    UseKnife             = true,
    OnEmpty              = "SwapOrReload",  -- "SwapOrReload" | "Swap" | "Reload" | "None"
    -- Void system
    VoidHideEnabled      = true,
    VoidSpamEnabled      = true,
    VoidAttackEnabled    = true,
    VoidSpamHideDuration = 0.25,
    VoidSpamAttackWindow = 0.01,
    -- Misc
    IdleHoverEnabled     = true,
    IdleHoverHeight      = 30,
    ShootLockFrames      = 1,
    StickyWrites         = 8,
    MaxDist              = math.huge,
    Stability            = 1.5,
    LowestHealth         = false,
    HvHEnabled           = true,
    -- Knife (unchanged)
    KnifeHeadBehindDist  = 3.0,
    KnifeJitter          = 0.35,
    KnifeFireRate        = 1 / 60,
    KnifeFaceFlattenY    = true,
    -- Melee heavy-attack cooldown (seconds); 0 = use item's own HeavyAttackCooldown
    MeleeAttackCooldown  = 0,
}

-- ══════════════════════════════════════════════════════════════════════
--  MODULE RESOLUTION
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

-- ══ CFRAME ENCODING ═══════════════════════════════════════════════════
local function encodeCF(cf)
    if Utility and Utility.EncodeCFrame then
        local ok, v = pcall(function() return Utility:EncodeCFrame(cf) end)
        if ok and v ~= nil then return v end
    end
    warn("[RAGE] Utility:EncodeCFrame unavailable — hits won't validate")
    return cf
end

-- ══ CLEAN FIRESERVER ══════════════════════════════════════════════════
local _cleanEv         = Instance.new("RemoteEvent")
local fireServerNative = clonefunction(_cleanEv.FireServer)
onUnload(function() pcall(function() _cleanEv:Destroy() end) end)

-- ══ RAW WRITE / FAST CFRAME ═══════════════════════════════════════════
local V0 = Vector3.zero
local function fastSetCF(hrp, cf)
    if sethiddenproperty_ then
        pcall(sethiddenproperty_, hrp, "AssemblyLinearVelocity",  V0)
        pcall(sethiddenproperty_, hrp, "AssemblyAngularVelocity", V0)
        pcall(sethiddenproperty_, hrp, "CFrame",                  cf)
        pcall(sethiddenproperty_, hrp, "AssemblyLinearVelocity",  V0)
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
--  ┌────────────────────────────────────────────────────────────────┐
--  │  RAGEBOT CORE — rebuilt verbatim from Ragebot.lua reference    │
--  └────────────────────────────────────────────────────────────────┘
--
--  Design note: the reference is a class (Ragebot.new()) that accesses
--  the equipped item through character:FindFirstChild("EquippedItem").
--  It does NOT go through FighterController.Objects for item access —
--  only for the priority-target scan. We replicate that exactly.
-- ══════════════════════════════════════════════════════════════════════

-- Running counters (match reference self.attackNum / self.heavyAttackNum)
local _attackNum      = 0
local _heavyAttackNum = 0
local _lastAttack     = 0
local _reloadCooldown = 0

-- ── Helpers matching the reference's private functions exactly ─────────

-- reference: getEquippedItem(character)
local function getEquippedItem(character)
    return character and character:FindFirstChild("EquippedItem")
end

-- reference: getRotationCFrame(part) → part.CFrame.Rotation
local function getRotationCFrame(part)
    return part and part.CFrame.Rotation or CFrame.new()
end

-- reference: getAnimationKeys(item) → item.ViewModel:GetAnimationKeys()
local function getAnimationKeys(item)
    local ok, keys = pcall(function()
        local vm = item and item.ViewModel
        if vm and type(vm.GetAnimationKeys) == "function" then
            return vm:GetAnimationKeys()
        end
        return {}
    end)
    return (ok and type(keys) == "table") and keys or {}
end

-- reference: hasRiotShield(character) → equippedItem.Name == "Riot Shield"
local function hasRiotShield(character)
    local item = getEquippedItem(character)
    return item and item.Name == "Riot Shield" or false
end

-- reference: getHitbox(char) → HitboxHead → Head → HumanoidRootPart
local function getHitbox(char)
    if not char then return nil end
    return char:FindFirstChild("HitboxHead")
        or char:FindFirstChild("Head")
        or char:FindFirstChild("HumanoidRootPart")
end

-- reference: randomUnitVector()
local function randomUnitVector()
    return Random.new():NextUnitVector()
end

-- reference: generateGUID()
local function generateGUID()
    return HttpService:GenerateGUID(false)
end

-- reference: fireUseItem(payload) → UseItemRemote:FireServer(payload)
local function fireUseItem(payload)
    if not UseItemRemote then return false end
    local ok = pcall(fireServerNative, UseItemRemote, payload)
    return ok
end

-- ── voidSpamMelee — matches reference exactly ──────────────────────────
--  reference: self:voidSpamMelee(target)   target = char (Model)
local function voidSpamMelee(targetChar)
    local myChar = lp.Character
    local item   = getEquippedItem(myChar)
    if not item then return false end
    -- type guard
    if item.Info and item.Info.Type ~= "Melee" then return false end

    -- HeavyAttackCooldown gate (reference: item.Info.HeavyAttackCooldown or 0.2)
    local now      = tick()
    local cooldown = CFG.MeleeAttackCooldown > 0
        and CFG.MeleeAttackCooldown
        or  (item.Info and item.Info.HeavyAttackCooldown or 0.2)
    if now - _lastAttack < cooldown then return false end
    _lastAttack = now

    _heavyAttackNum = _heavyAttackNum + 1

    local hitbox = getHitbox(targetChar)
    if not hitbox then return false end

    -- riot shield rotation: if target has a riot shield, use the hitbox's rotation
    local rotPart = hasRiotShield(targetChar) and hitbox or targetChar
    local aimPos  = hitbox.Position + randomUnitVector() * 0.35

    local ok = fireUseItem({
        id             = generateGUID(),
        objectId       = generateGUID(),
        item           = item.Name or "",
        position       = aimPos,
        heavyAttackNum = _heavyAttackNum,
        animationKeys  = getAnimationKeys(item),
        rotation       = getRotationCFrame(rotPart),
        one            = Vector3.one,
        startAiming    = true,
        packed         = { "\x00", "\x01", "\x02", "\x03" },
    })

    if ok then
        pcall(function() item:StartAiming(aimPos) end)
        pcall(function() item:HeavyAttack(aimPos)  end)
    end
    return ok
end

-- ── voidSpamRanged — matches reference exactly ─────────────────────────
--  reference: self:voidSpamRanged(target)   NO startAiming field for guns
local function voidSpamRanged(targetChar)
    local myChar = lp.Character
    local item   = getEquippedItem(myChar)
    if not item then return false end
    if item.Info and item.Info.Type ~= "Gun" then return false end

    _attackNum = _attackNum + 1

    local hitbox  = getHitbox(targetChar)
    if not hitbox then return false end

    local rotPart = hasRiotShield(targetChar) and hitbox or targetChar
    local aimPos  = hitbox.Position + randomUnitVector() * 0.5

    local ok = fireUseItem({
        id            = generateGUID(),
        objectId      = generateGUID(),
        item          = item.Name or "",
        position      = aimPos,
        attackNum     = _attackNum,
        animationKeys = getAnimationKeys(item),
        rotation      = getRotationCFrame(rotPart),
        one           = Vector3.one,
        -- NOTE: gun payload does NOT have startAiming=true (reference omits it)
        packed        = { "\x00", "\x01", "\x02", "\x03" },
    })

    if ok then
        pcall(function() item:StartShooting(aimPos) end)
    end
    return ok
end

-- ── voidSpamRevolver — reference has a separate Revolver path ──────────
local function voidSpamRevolver(targetChar)
    local myChar = lp.Character
    local item   = getEquippedItem(myChar)
    if not item then return end

    _attackNum = _attackNum + 1

    local hitbox = getHitbox(targetChar)
    if not hitbox then return end

    local aimPos = hitbox.Position + randomUnitVector() * 0.5
    -- reference: id only, no objectId, no one, no packed, no startAiming
    fireUseItem({
        id            = generateGUID(),
        item          = item.Name or "",
        position      = aimPos,
        attackNum     = _attackNum,
        animationKeys = getAnimationKeys(item),
        rotation      = getRotationCFrame(hitbox),
    })
end

-- ── voidLoop — the reference's main per-tick dispatch ─────────────────
--  reference: self:voidLoop() — called every Heartbeat when ragebot+void
--  enabled. We call this from our Heartbeat.
local function voidLoop(targetChar)
    if not targetChar then return end

    local myChar = lp.Character
    if not myChar then return end

    local item = getEquippedItem(myChar)
    if not item then return end

    local weaponType = item.Info and item.Info.Type
    local data       = rawget(item, "Data") or item.Data
    local ammo       = data and data.Ammo
    local reserve    = data and data.AmmoReserve
    local now        = tick()

    if weaponType == "Gun" then
        -- ammo check
        if ammo and ammo <= 0 then
            if reserve and reserve > 0 then
                -- reload cooldown: reference uses 0.4 s gate
                if now > _reloadCooldown then
                    pcall(function() item:StartReloading() end)
                    _reloadCooldown = now + 0.4
                end
                return
            end
            -- no reserve → swap logic handled by caller (getAction)
            return
        end

        if item.Name == "Revolver" then
            voidSpamRevolver(targetChar)
            return
        end

        voidSpamRanged(targetChar)
        return
    end

    if weaponType == "Melee" then
        -- knife is handled by the separate knifeFireTick heartbeat below;
        -- generic melee goes here
        local wName = item.Name or ""
        if CFG.UseKnife and (wName == "Knife" or wName:lower():find("knife")) then
            return  -- knife path owns this weapon
        end
        if CFG.UseMelee then
            voidSpamMelee(targetChar)
        end
        return
    end
end

-- ══════════════════════════════════════════════════════════════════════
--  VOID SYSTEM (unchanged from v5/v6)
-- ══════════════════════════════════════════════════════════════════════
local VOID_SPAM_DELAY = 0.05

local function voidRandomPosition()
    return CFrame.new(Random.new():NextUnitVector() * 2147483647)
end

local voidFlip     = false
local voidNextFlip = os.clock()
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

-- Returns true when this frame is an attack window (ok to fire)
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
--  SPATIAL LIMIT GATE (HvH)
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
        local player = rawget(fo, "Player")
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
--  ENEMY COLLECTION — via FighterController.Objects (for target scan)
--  Item access uses character:FindFirstChild("EquippedItem"), not Objects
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
            -- hitbox: HitboxHead → Head → HumanoidRootPart (matches getHitbox)
            local hHead = model:FindFirstChild("HitboxHead")
                       or model:FindFirstChild("Head")
            local hBody = model:FindFirstChild("HitboxBody")
            local rPart = model:FindFirstChild("HumanoidRootPart") or hBody
            if not (hHead and rPart) then return nil end
            local hum   = model:FindFirstChildOfClass("Humanoid")
            if hum and hum.Health <= 0 then return nil end
            local d = entity and rawget(entity, "Data")
            if d and rawget(d, "IsInvincible") == true then return nil end
            if deflecting[player] then return nil end
            -- ammo state from character's equipped item, not fo.EquippedItem
            local charItem  = getEquippedItem(model)
            local eqAmmo    = charItem and charItem.Data and charItem.Data.Ammo
            local ammoState = not eqAmmo or eqAmmo > 0
            return {
                fighter           = fo,
                player            = player,
                entity            = entity,
                model             = model,       -- the character Model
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
--  WEAPON SELECTOR — slot priority: 1=Primary, 2=Secondary, 3=Melee
--  Uses LocalFighter.Items for slot presence, but actual fire uses
--  character:FindFirstChild("EquippedItem") matching the reference.
-- ══════════════════════════════════════════════════════════════════════
local SLOT_CATS = { [1]="Primary", [2]="Secondary", [3]="Melee" }

local function categoryEnabled(cat)
    if cat == "Primary"   then return CFG.UsePrimary end
    if cat == "Secondary" then return CFG.UseSecondary end
    if cat == "Melee"     then return CFG.UseMelee or CFG.UseKnife end
    return false
end

-- itemAmmo / itemAmmoReserve using the character-side item (Data table)
local function charItemAmmo(item)
    local d = item and (rawget(item, "Data") or item.Data)
    if not d then return math.huge end
    local v = rawget(d, "Ammo") or d.Ammo
    return type(v) == "number" and v or math.huge
end
local function charItemAmmoReserve(item)
    local d = item and (rawget(item, "Data") or item.Data)
    if not d then return math.huge end
    local v = rawget(d, "AmmoReserve") or d.AmmoReserve
    return type(v) == "number" and v or math.huge
end

local function getAction(fighter)
    if not fighter then return nil end
    local items = rawget(fighter, "Items")
    if type(items) ~= "table" then return nil end
    local onEmpty = CFG.OnEmpty
    local bestAtk, bestAtkPri, bestAtkIdx    = nil, math.huge, nil
    local bestSwap, bestSwapPri, bestSwapIdx = nil, math.huge, nil
    for slotKey, item in next, items do
        if type(item) == "table" then
            local cat = SLOT_CATS[slotKey]
            if cat and categoryEnabled(cat) then
                local pri   = slotKey
                local itype = item.Info and rawget(item.Info, "Type") or (item.Info and item.Info.Type)
                local ammo  = charItemAmmo(item)
                if itype == "Gun" and ammo == 0 then
                    if charItemAmmoReserve(item) > 0 and pri < bestSwapPri then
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
        local eqItem = getEquippedItem(lp.Character)
        local eqName = eqItem and eqItem.Name
        local swName = bestSwap and (rawget(bestSwap, "Name") or rawget(bestSwap, "ItemName"))
        if eqName == swName then
            return { type="Reload", item=bestSwap, itype=bestSwap.Info and bestSwap.Info.Type, index=bestSwapIdx }
        end
        return { type="Swap", item=bestSwap, itype=bestSwap.Info and bestSwap.Info.Type, index=bestSwapIdx }
    end
    local emptyGun = (bestAtk.Info and bestAtk.Info.Type) == "Gun" and charItemAmmo(bestAtk) == 0
    local eqItem   = getEquippedItem(lp.Character)
    local eqName   = eqItem and eqItem.Name
    local atkName  = rawget(bestAtk, "Name") or rawget(bestAtk, "ItemName") or ""
    if eqName ~= atkName then
        return { type="Swap", item=bestAtk, itype=bestAtk.Info and bestAtk.Info.Type, index=bestAtkIdx }
    end
    if emptyGun then
        return { type="Reload", item=bestAtk, itype=bestAtk.Info and bestAtk.Info.Type, index=bestAtkIdx }
    end
    return { type="Attack", item=bestAtk, itype=bestAtk.Info and bestAtk.Info.Type, index=bestAtkIdx }
end

-- ══════════════════════════════════════════════════════════════════════
--  AC BYPASS MODULE (unchanged)
-- ══════════════════════════════════════════════════════════════════════
do
    local ok, err = pcall(function()
        local t0  = os.clock()
        local dur = 5 + math.random() * 0.6
        repeat until os.clock() - t0 >= dur

        if hookfunction_ and getrenv_ then
            local env = getrenv_()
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
        fakeAlert.Name  = "ClientAlert"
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
                local m      = getnamecallmethod_()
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
--  ┌────────────────────────────────────────────────────────────────┐
--  │  KNIFE RAGEBOT — UNCHANGED from v5/v6 (do not touch)          │
--  └────────────────────────────────────────────────────────────────┘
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
onUnload(function() RunService:UnbindFromRenderStep("RAGE_KnifeRestore") end)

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
        destCF    = voidRandomPosition()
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
    table.insert(knifeRestoreData, { root=Root, oldCF=oldCF, oldVel=oldVel, oldRotVel=oldRot })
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
    if (item.Info and item.Info.Type) ~= "Melee" then return end
    local wName = item.Name or rawget(item, "Name") or ""
    if wName ~= "Knife" and not wName:lower():find("knife") then return end
    -- ObjectID: :Get() first, then rawget Data
    local objId
    local ok1, v1 = pcall(function() return item:Get("ObjectID") end)
    if ok1 and v1 ~= nil then
        objId = v1
    else
        local d = rawget(item, "Data") or item.Data
        objId = d and (rawget(d, "ObjectID") or d.ObjectID)
    end
    if not objId then return end
    local attackerPos = (knifeMode == "backstab" and knifeCurrentCF)
        and knifeCurrentCF.Position or Root.Position
    local attackerCF  = cfFacing(attackerPos, tHead.Position)
    local targetCF    = tHead.CFrame
    local headOffset  = tHead.CFrame:ToObjectSpace(CFrame.new(tHead.Position))
    local token = enc("StartAiming")
    if not token then
        for _, name in ipairs({"StartAim","AimStart"}) do
            token = enc(name); if token then break end
        end
    end
    if not token then return end
    local meleeData = {
        [utf8.char(1)] = {
            [utf8.char(0)] = encodeCF(attackerCF),
            [utf8.char(1)] = encodeCF(targetCF),
            [utf8.char(2)] = tHead,
            [utf8.char(3)] = encodeCF(headOffset),
        },
        [utf8.char(2)] = token,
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
        if not selectTarget() then bindVoidReplication(false) end
        return
    end

    -- Swap: equip via LocalFighter
    if action.type == "Swap" then
        pcall(function() lf:EquipItem(action.index) end)
        return
    end

    -- Reload: item:StartReloading() (reference doesn't fire remote for reload)
    if action.type == "Reload" then
        local myChar = lp.Character
        local item   = getEquippedItem(myChar)
        local now    = tick()
        if item and now > _reloadCooldown then
            pcall(function() item:StartReloading() end)
            _reloadCooldown = now + 0.4
        end
        return
    end

    -- Attack
    local target = selectTarget()
    if not target then
        bindVoidReplication(false)
        return
    end

    local itype = action.itype

    -- Knife: knife heartbeat owns this, skip
    if itype == "Melee" then
        local wName = (action.item and (rawget(action.item,"Name") or rawget(action.item,"ItemName"))) or ""
        if CFG.UseKnife and (wName == "Knife" or wName:lower():find("knife")) then
            return
        end
        if not CFG.UseMelee then return end
    elseif itype == "Gun" then
        if not ((action.index == 1 and CFG.UsePrimary)
             or (action.index == 2 and CFG.UseSecondary)
             or (action.index ~= 1 and action.index ~= 2)) then
            return
        end
    end

    local canFire = voidRagebotTick(target)
    if not canFire then return end
    if not shootLock:ShouldFire(true, dt * CFG.ShootLockFrames) then return end

    -- Fire via the rebuilt voidLoop (matches reference dispatch)
    voidLoop(target.model)
end

-- ══════════════════════════════════════════════════════════════════════
--  IDLE HOVER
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
    return CFrame.new(hrp.Position.X, targetY, hrp.Position.Z)
        * CFrame.Angles(0, hrp.CFrame:ToOrientation(), 0)
end

-- ══════════════════════════════════════════════════════════════════════
--  HEARTBEATS
-- ══════════════════════════════════════════════════════════════════════
track(RunService.Heartbeat:Connect(function(dt)
    if K.destroyed or not CFG.Enabled then return end
    pcall(rageBotTick, dt)
end))

track(RunService.Heartbeat:Connect(function()
    if K.destroyed or not CFG.IdleHoverEnabled or not CFG.Enabled then return end
    if lastDesyncCF then return end
    if not Root then return end
    local hoverCF = computeIdleHoverCF(Root)
    if hoverCF then fastSetCF(Root, hoverCF) end
end))

-- Knife heartbeat
track(RunService.Heartbeat:Connect(function()
    if K.destroyed or not CFG.Enabled or not CFG.UseKnife then return end
    local lf = resolveLocalFighter()
    if not lf then return end
    local item = lf.EquippedItem
    if not item then return end
    if (item.Info and item.Info.Type) ~= "Melee" then return end
    local wName = item.Name or rawget(item, "Name") or ""
    if wName ~= "Knife" and not wName:lower():find("knife") then return end
    local tgt = selectTarget()
    if tgt then knifeDesyncTick(tgt, tgt.rootPart, tgt.hitboxHead) end
    knifeFireTick()
end))

-- lastDesyncCF tracker (for idle hover gate)
track(RunService.Heartbeat:Connect(function()
    if K.destroyed then return end
    local tgt = selectTarget()
    lastDesyncCF = tgt and tgt.rootPart.CFrame or nil
end))

-- ══════════════════════════════════════════════════════════════════════
--  UI
-- ══════════════════════════════════════════════════════════════════════
local Library      = loadstring(game:HttpGet("https://raw.githubusercontent.com/visnoukkk/ObsidianLib/refs/heads/main/Library.lua"))()
local ThemeManager = loadstring(game:HttpGet("https://raw.githubusercontent.com/deividcomsono/Obsidian/main/addons/ThemeManager.lua"))()

local Window = Library:CreateWindow({
    Title  = "RIVALS RAGE",
    Footer = "v7 — Full Rebuild",
})
onUnload(function() pcall(function() Library:Unload() end) end)

local MainTab     = Window:AddTab("Main",     "home")
local VoidTab     = Window:AddTab("Void",     "ghost")
local SettingsTab = Window:AddTab("Settings", "settings")

pcall(function() ThemeManager:SetLibrary(Library) end)

pcall(function()
    local scheme = Library.Scheme
    if type(scheme) ~= "table" then return end
    local palette = {
        MainColor       = Color3.fromRGB(18,  18,  18),
        BackgroundColor = Color3.fromRGB(30,  30,  30),
        AccentColor     = Color3.fromRGB(230, 57,  70),
        OutlineColor    = Color3.fromRGB(42,  42,  42),
        FontColor       = Color3.fromRGB(245, 245, 245),
        DarkColor       = Color3.fromRGB(51,  51,  51),
    }
    for k, v in pairs(palette) do
        if scheme[k] ~= nil then scheme[k] = v end
    end
    if type(Library.UpdateColorsUsingRegistry) == "function" then
        Library:UpdateColorsUsingRegistry()
    end
end)

-- ── Main tab ──────────────────────────────────────────────────────────
local RagebotGroup = MainTab:AddLeftGroupbox("Ragebot")

RagebotGroup:AddToggle("RageEnabled", {
    Text     = "Ragebot Enabled",
    Default  = CFG.Enabled,
    Callback = function(v) CFG.Enabled = v end,
})
RagebotGroup:AddToggle("RageLowestHP", {
    Text     = "Target Lowest HP",
    Default  = CFG.LowestHealth,
    Callback = function(v) CFG.LowestHealth = v end,
})
RagebotGroup:AddToggle("RageHvH", {
    Text     = "HvH Mode (SLG)",
    Default  = CFG.HvHEnabled,
    Callback = function(v) CFG.HvHEnabled = v end,
})
RagebotGroup:AddToggle("RagePrimary", {
    Text     = "Primary",
    Default  = CFG.UsePrimary,
    Callback = function(v) CFG.UsePrimary = v end,
})
RagebotGroup:AddToggle("RageSecondary", {
    Text     = "Secondary",
    Default  = CFG.UseSecondary,
    Callback = function(v) CFG.UseSecondary = v end,
})
RagebotGroup:AddToggle("RageMelee", {
    Text     = "Melee",
    Default  = CFG.UseMelee,
    Callback = function(v) CFG.UseMelee = v end,
})
RagebotGroup:AddToggle("RageKnife", {
    Text     = "Knife Ragebot",
    Default  = CFG.UseKnife,
    Callback = function(v) CFG.UseKnife = v end,
})
RagebotGroup:AddDropdown("RageOnEmpty", {
    Text     = "On Empty",
    Values   = { "SwapOrReload", "Swap", "Reload", "None" },
    Default  = CFG.OnEmpty,
    Callback = function(v) CFG.OnEmpty = v end,
})
RagebotGroup:AddToggle("RageIdleHover", {
    Text     = "Idle Hover",
    Default  = CFG.IdleHoverEnabled,
    Callback = function(v) CFG.IdleHoverEnabled = v end,
})
RagebotGroup:AddSlider("RageMeleeCooldown", {
    Text     = "Melee Attack Cooldown (0=auto)",
    Default  = CFG.MeleeAttackCooldown,
    Min      = 0, Max = 1, Rounding = 2,
    Callback = function(v) CFG.MeleeAttackCooldown = v end,
})

-- ── Void tab ──────────────────────────────────────────────────────────
local VoidGroup = VoidTab:AddLeftGroupbox("Void System")

VoidGroup:AddToggle("VoidHide", {
    Text     = "Void Hide (bind root -> Terrain)",
    Default  = CFG.VoidHideEnabled,
    Callback = function(v) CFG.VoidHideEnabled = v; if not v then bindVoidReplication(false) end end,
})
VoidGroup:AddToggle("VoidSpam", {
    Text     = "Void Spam (hide <-> attack flip)",
    Default  = CFG.VoidSpamEnabled,
    Callback = function(v) CFG.VoidSpamEnabled = v end,
})
VoidGroup:AddToggle("VoidAttack", {
    Text     = "Void Attack (allow firing)",
    Default  = CFG.VoidAttackEnabled,
    Callback = function(v) CFG.VoidAttackEnabled = v end,
})
VoidGroup:AddSlider("VoidHideDur", {
    Text     = "Hide Duration (s)",
    Default  = CFG.VoidSpamHideDuration,
    Min = 0.05, Max = 2, Rounding = 2,
    Callback = function(v) CFG.VoidSpamHideDuration = v end,
})
VoidGroup:AddSlider("VoidAttackWin", {
    Text     = "Attack Window (s)",
    Default  = CFG.VoidSpamAttackWindow,
    Min = 0.01, Max = 1, Rounding = 2,
    Callback = function(v) CFG.VoidSpamAttackWindow = v end,
})

-- ── Settings tab ──────────────────────────────────────────────────────
local SettingsGroup = SettingsTab:AddLeftGroupbox("Menu")

SettingsGroup:AddLabel("Menu Keybind"):AddKeyPicker("MenuKey", {
    Default = "RightShift",
    NoUI    = true,
    Text    = "Toggle menu",
})
Library.ToggleKeybind = Library.Options.MenuKey

SettingsGroup:AddLabel("Ragebot Keybind"):AddKeyPicker("RageKey", {
    Default = "Delete",
    NoUI    = true,
    Text    = "Toggle ragebot",
})
track(UserInputService.InputBegan:Connect(function(inp, gpe)
    if gpe then return end
    local ok, state = pcall(function() return Library.Options.RageKey:GetState() end)
    if ok and state then CFG.Enabled = not CFG.Enabled end
end))

SettingsGroup:AddButton({
    Text = "Unload",
    Func = function() pcall(getgenv().RAGE_Unload) end,
})

print("[RAGE] v7 loaded — full ragebot rebuild. Void: Hide=" .. tostring(CFG.VoidHideEnabled)
    .. " Spam=" .. tostring(CFG.VoidSpamEnabled)
    .. " Attack=" .. tostring(CFG.VoidAttackEnabled))
