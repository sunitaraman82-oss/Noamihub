--[[
  SPLINE RAGE PRO — Rivals
  Engineer build. Attribution welded.
  Full-stack: desync manager, multi-origin, body map, knife-aware,
  prediction, hitchance, FFA utilities, config persistence, tabbed UI.
]]

if getgenv()._SPLINE_RAGE_PRO_UNLOAD then
    pcall(getgenv()._SPLINE_RAGE_PRO_UNLOAD)
end

local Players           = game:GetService("Players")
local RunService        = game:GetService("RunService")
local UserInputService  = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService      = game:GetService("TweenService")
local HttpService       = game:GetService("HttpService")
local Workspace         = game:GetService("Workspace")
local GuiService        = game:GetService("GuiService")
local Stats             = game:GetService("Stats")
local CollectionService = game:GetService("CollectionService")

local LP = Players.LocalPlayer
local Camera = Workspace.CurrentCamera

local cloneref = cloneref or function(x) return x end
local clonefunction = clonefunction or function(x) return x end
local isfolder = isfolder or function() return false end
local makefolder = makefolder or function() end
local isfile = isfile or function() return false end
local readfile = readfile or function() return nil end
local writefile = writefile or function() end
local listfiles = listfiles or function() return {} end

local CF = CFrame.new
local CFang = CFrame.Angles
local V3 = Vector3.new
local rad, deg = math.rad, math.deg
local clamp, floor, ceil = math.clamp, math.floor, math.ceil
local abs, min, max, huge = math.abs, math.min, math.max, math.huge
local sin, cos, atan2 = math.sin, math.cos, math.atan2
local pi, random, noise = math.pi, math.random, math.noise
local sqrt = math.sqrt

-- ════════════════════════════════════════════════════════════
--  CONFIG
-- ════════════════════════════════════════════════════════════
local CFG = {
    -- master
    Enabled             = true,
    Visible             = true,
    MenuKey             = Enum.KeyCode.RightBracket,

    -- targeting
    MaxDistance         = 1200,
    PreferLowestHP      = true,
    PreferClosest       = false,
    TeamCheck           = true,
    IgnoreFriends       = true,
    TargetLock          = false,        -- stick to current target until dead/out of range
    LockTimeout         = 2.5,
    FOVCheck            = false,
    FOV                 = 180,
    VisibleCheck        = false,        -- raycast visibility (soft)

    -- hitchance / prediction
    Hitchance           = 100,          -- 0-100
    Prediction          = true,
    PredictionStrength  = 0.12,         -- seconds of velocity lead
    PredictionMax       = 4.0,          -- max studs lead

    -- weapon
    UsePrimary          = true,
    UseSecondary        = true,
    UseMelee            = true,
    PreferSlot          = "Auto",       -- Auto | Primary | Secondary | Melee
    AutoReload          = true,
    SwapOnEmpty         = true,

    -- fire control
    AutoShoot           = true,
    FireRate            = 0.015,
    ShootFrames         = 2,
    BurstCount          = 1,
    BurstDelay          = 0.03,

    -- hit selection
    HitPart             = "Multi",      -- Head | Torso | Closest | Cycle | Multi | Smart
    MultiHit            = true,
    PositionCount       = 8,
    BodyPriority        = { "Head", "Neck", "Chest", "Torso" },

    -- desync / origin
    DesyncEnabled       = true,
    DesyncMode          = "Orbit",      -- Orbit | Head | Torso | Behind | Above | Random | Character | KnifeAware | Jitter | Peek
    CharacterOrigin     = false,
    OrbitRadius         = 4.8,
    OrbitHeight         = 1.35,
    OrbitSpeed          = 2.4,
    BehindDistance      = 7,
    AboveHeight         = 9,
    RandomRange         = 3.8,
    KnifeHoverHeight    = 2.2,
    KnifeBehindOffset   = 3.5,
    PeekDistance        = 5.5,
    JitterRange         = 2.2,
    PhysicsBoost        = true,         -- raise S2PhysicsSenderRate while desynced
    OriginInPayload     = true,         -- write fake origin into utf8(0) slot

    -- resolver (shield / pitch)
    Resolver            = true,
    PreferAboveShield   = true,

    -- visual
    DrawTarget          = true,
    DrawFOV             = false,
    DrawOrigin          = false,
    MarkerColor         = Color3.fromRGB(190, 40, 70),
    StatusSpam          = false,

    -- FFA utilities
    AutoRespawn         = false,
    DropVacuum          = false,
    RespawnDelay        = 0.15,

    -- safety / anti patterns
    RandomizeOffsets    = true,
    OffsetJitter        = 0.15,
    SeedNoise           = true,

    -- config
    ConfigName          = "default",
    AutoSave            = false,
}

local CONFIG_DIR = "spline_rage"
local CONFIG_PATH = CONFIG_DIR .. "/configs"

-- ════════════════════════════════════════════════════════════
--  STATE
-- ════════════════════════════════════════════════════════════
local State = {
    connections = {},
    cleanups = {},
    gui = nil,
    target = nil,
    lockedTarget = nil,
    lockUntil = 0,
    lastFire = 0,
    lastBurst = 0,
    burstLeft = 0,
    orbitAngle = 0,
    cycleIndex = 1,
    peekSide = 1,
    rootDesync = nil,
    clientCF = nil,
    serverCF = nil,
    physicsBoosted = false,
    originalPhysicsRate = 15,
    kills = 0,
    shots = 0,
    hits = 0,
    lastStatus = "",
    modules = {},
    remotes = {},
}

local function track(c)
    if c then State.connections[#State.connections + 1] = c end
    return c
end

local function onUnload(fn)
    State.cleanups[#State.cleanups + 1] = fn
end

local function log(msg)
    if CFG.StatusSpam then
        warn("[SPLINE] " .. tostring(msg))
    end
    State.lastStatus = tostring(msg)
end

-- ════════════════════════════════════════════════════════════
--  MODULE / REMOTE RESOLUTION
-- ════════════════════════════════════════════════════════════
local function findChild(root, ...)
    local cur = root
    for _, name in ipairs({ ... }) do
        if not cur then return nil end
        cur = cur:FindFirstChild(name)
    end
    return cur
end

local function resolveModules()
    local M = State.modules
    pcall(function()
        M.Utility = require(ReplicatedStorage.Modules.Utility)
    end)
    pcall(function()
        M.EnumLibrary = require(ReplicatedStorage.Modules.EnumLibrary)
    end)
    pcall(function()
        local ps = LP:FindFirstChild("PlayerScripts")
        local ctrl = ps and ps:FindFirstChild("Controllers")
        if ctrl then
            M.FighterController = require(ctrl:WaitForChild("FighterController", 3))
        end
    end)
    pcall(function()
        local ps = LP:FindFirstChild("PlayerScripts")
        local ctrl = ps and ps:FindFirstChild("Controllers")
        if ctrl and ctrl:FindFirstChild("SpectateController") then
            M.SpectateController = require(ctrl.SpectateController)
        end
    end)
end

local function resolveRemotes()
    local R = State.remotes
    local rem = ReplicatedStorage:FindFirstChild("Remotes")
    if not rem then return end
    local rep = rem:FindFirstChild("Replication")
    local fig = rep and rep:FindFirstChild("Fighter")
    if fig then
        R.UseItem = fig:FindFirstChild("UseItem")
        R.UpdateCameraRotation = fig:FindFirstChild("UpdateCameraRotation")
        R.UpdateState = fig:FindFirstChild("UpdateState")
    end
    local duels = rem:FindFirstChild("Duels")
    if duels then
        R.RespawnNow = duels:FindFirstChild("RespawnNow")
    end
end

resolveModules()
resolveRemotes()

-- clean FireServer
local cleanRE = Instance.new("RemoteEvent")
local FireServerNative = clonefunction(cleanRE.FireServer)
onUnload(function() pcall(function() cleanRE:Destroy() end) end)

local function fireRemote(remote, ...)
    if not remote then return false end
    local ok = pcall(FireServerNative, remote, ...)
    return ok
end

local function toEnum(name)
    local lib = State.modules.EnumLibrary
    if lib and type(lib.ToEnum) == "function" then
        local ok, tok = pcall(lib.ToEnum, lib, name)
        if ok and tok ~= nil then return tok end
    end
    return name
end

local function encodeCFrame(cf)
    local util = State.modules.Utility
    if util and type(util.EncodeCFrame) == "function" then
        local ok, enc = pcall(util.EncodeCFrame, util, cf)
        if ok then return enc end
    end
    return cf
end

-- ════════════════════════════════════════════════════════════
--  CHARACTER / TARGET HELPERS
-- ════════════════════════════════════════════════════════════
local function getChar(plr)
    return plr and plr.Character
end

local function getRoot(char)
    if not char then return nil end
    return char:FindFirstChild("HumanoidRootPart")
        or char:FindFirstChild("HitboxBody")
        or char:FindFirstChild("Torso")
        or char:FindFirstChild("UpperTorso")
end

local function getHead(char)
    if not char then return nil end
    return char:FindFirstChild("HitboxHead")
        or char:FindFirstChild("Head")
end

local function getHumanoid(char)
    return char and char:FindFirstChildOfClass("Humanoid")
end

local function isAlive(plr)
    local char = getChar(plr)
    if not char then return false end
    local hum = getHumanoid(char)
    if hum and hum.Health <= 0 then return false end
    return getRoot(char) ~= nil
end

local function isEnemy(plr)
    if not plr or plr == LP then return false end
    if not isAlive(plr) then return false end
    if CFG.IgnoreFriends then
        local ok, friend = pcall(function() return plr:IsFriendsWith(LP.UserId) end)
        if ok and friend then return false end
    end
    if CFG.TeamCheck then
        local ok, same = pcall(function()
            return plr.Team ~= nil and LP.Team ~= nil and plr.Team == LP.Team
        end)
        if ok and same then return false end
    end
    return true
end

local function hasKnifeViewModel(plr)
    if not plr then return false end
    local char = getChar(plr)
    if not char then return false end
    for _, inst in ipairs(char:GetDescendants()) do
        if inst:IsA("Model") and string.find(string.lower(inst.Name), "knife", 1, true) then
            return true
        end
    end
    -- also scan workspace viewmodels tagged with player name
    for _, inst in ipairs(Workspace:GetChildren()) do
        if inst:IsA("Model") and string.find(inst.Name, plr.Name, 1, true) then
            if string.find(string.lower(inst.Name), "knife", 1, true) then
                return true
            end
        end
    end
    return false
end

local function inFOV(worldPos)
    if not CFG.FOVCheck then return true end
    local cam = Workspace.CurrentCamera
    if not cam then return true end
    local screen, onScreen = cam:WorldToViewportPoint(worldPos)
    if not onScreen then return false end
    local center = cam.ViewportSize / 2
    local dx = screen.X - center.X
    local dy = screen.Y - center.Y
    local ang = deg(atan2(sqrt(dx * dx + dy * dy), cam.ViewportSize.Y / 2))
    return ang <= CFG.FOV
end

local function isVisible(fromPos, toPos, ignoreList)
    if not CFG.VisibleCheck then return true end
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    params.FilterDescendantsInstances = ignoreList or { getChar(LP) }
    local dir = toPos - fromPos
    local result = Workspace:Raycast(fromPos, dir, params)
    if not result then return true end
    -- allow if we hit something belonging to target
    return false
end

-- ════════════════════════════════════════════════════════════
--  BODY POSITION MAP
-- ════════════════════════════════════════════════════════════
local BODY_MAP = {
    { name = "Head",      offset = V3(0, 1.55, 0),     weight = 10 },
    { name = "Neck",      offset = V3(0, 1.20, 0),     weight = 9 },
    { name = "Chest",     offset = V3(0, 0.90, 0),     weight = 8 },
    { name = "Sternum",   offset = V3(0, 0.65, 0),     weight = 7 },
    { name = "Torso",     offset = V3(0, 0.35, 0),     weight = 7 },
    { name = "Solar",     offset = V3(0, 0.10, 0),     weight = 6 },
    { name = "Pelvis",    offset = V3(0, -0.20, 0),    weight = 5 },
    { name = "LShoulder", offset = V3(-0.80, 1.10, 0), weight = 6 },
    { name = "RShoulder", offset = V3(0.80, 1.10, 0),  weight = 6 },
    { name = "LArm",      offset = V3(-1.10, 0.70, 0), weight = 3 },
    { name = "RArm",      offset = V3(1.10, 0.70, 0),  weight = 3 },
    { name = "LHip",      offset = V3(-0.50, -0.15, 0),weight = 4 },
    { name = "RHip",      offset = V3(0.50, -0.15, 0), weight = 4 },
    { name = "LKnee",     offset = V3(-0.35, -0.90, 0),weight = 2 },
    { name = "RKnee",     offset = V3(0.35, -0.90, 0), weight = 2 },
    { name = "Front",     offset = V3(0, 0.95, -0.55), weight = 5 },
    { name = "Back",      offset = V3(0, 0.95, 0.55),  weight = 5 },
    { name = "LChest",    offset = V3(-0.40, 0.85, 0), weight = 6 },
    { name = "RChest",    offset = V3(0.40, 0.85, 0),  weight = 6 },
    { name = "Crown",     offset = V3(0, 1.75, 0),     weight = 8 },
}

local function jitterOffset(offset)
    if not CFG.RandomizeOffsets then return offset end
    local j = CFG.OffsetJitter
    if j <= 0 then return offset end
    return offset + V3(
        (random() - 0.5) * 2 * j,
        (random() - 0.5) * 2 * j,
        (random() - 0.5) * 2 * j
    )
end

local function predictPosition(part, strength)
    if not CFG.Prediction or not part then
        return part and part.Position or V3()
    end
    local vel = V3()
    pcall(function()
        vel = part.AssemblyLinearVelocity or part.Velocity or V3()
    end)
    local lead = vel * clamp(strength or CFG.PredictionStrength, 0, 1)
    if lead.Magnitude > CFG.PredictionMax then
        lead = lead.Unit * CFG.PredictionMax
    end
    return part.Position + lead
end

local function worldHitFromMap(root, entry)
    local off = jitterOffset(entry.offset)
    local cf = root.CFrame * CF(off)
    local pos = predictPosition({ Position = cf.Position, AssemblyLinearVelocity = root.AssemblyLinearVelocity, Velocity = root.Velocity }, CFG.PredictionStrength)
    -- re-apply offset direction from predicted root-ish
    return CF(pos), pos, entry.name
end

-- ════════════════════════════════════════════════════════════
--  RESOLVER (shield / pitch)
-- ════════════════════════════════════════════════════════════
local function resolveAimPreference(target)
    if not CFG.Resolver or not target then
        return "Neutral"
    end
    -- best-effort: look for riot shield style items via name scan
    local char = target.char
    if not char then return "Neutral" end
    local hasShield = false
    for _, inst in ipairs(char:GetDescendants()) do
        local n = string.lower(inst.Name)
        if string.find(n, "shield", 1, true) or string.find(n, "riot", 1, true) then
            hasShield = true
            break
        end
    end
    if not hasShield then return "Neutral" end
    if CFG.PreferAboveShield then
        return "Above"
    end
    return "Below"
end

local function filterBodyMapForResolver(pref)
    if pref == "Above" then
        local out = {}
        for _, e in ipairs(BODY_MAP) do
            if e.offset.Y >= 0.8 then out[#out + 1] = e end
        end
        return #out > 0 and out or BODY_MAP
    elseif pref == "Below" then
        local out = {}
        for _, e in ipairs(BODY_MAP) do
            if e.offset.Y <= 0.4 then out[#out + 1] = e end
        end
        return #out > 0 and out or BODY_MAP
    end
    return BODY_MAP
end

-- ════════════════════════════════════════════════════════════
--  TARGET SELECTION
-- ════════════════════════════════════════════════════════════
local function scoreTarget(plr, myRoot)
    local char = getChar(plr)
    local root = getRoot(char)
    local head = getHead(char)
    local hum  = getHumanoid(char)
    if not root then return nil end

    local dist = (myRoot.Position - root.Position).Magnitude
    if dist > CFG.MaxDistance then return nil end

    local aimPos = (head or root).Position
    if not inFOV(aimPos) then return nil end

    if CFG.VisibleCheck then
        local camPos = Workspace.CurrentCamera and Workspace.CurrentCamera.CFrame.Position or myRoot.Position
        if not isVisible(camPos, aimPos, { getChar(LP), char }) then
            return nil
        end
    end

    local score
    if CFG.PreferLowestHP and hum then
        score = hum.Health * 10 + dist * 0.05
    elseif CFG.PreferClosest then
        score = dist
    else
        score = dist + (hum and (hum.Health * 0.15) or 0)
    end

    -- slight priority for knife users (dangerous close)
    if hasKnifeViewModel(plr) then
        score = score - 15
    end

    return {
        player = plr,
        char = char,
        root = root,
        head = head,
        humanoid = hum,
        distance = dist,
        score = score,
        knife = hasKnifeViewModel(plr),
    }
end

local function selectTarget()
    local myChar = getChar(LP)
    local myRoot = getRoot(myChar)
    if not myRoot then
        State.target = nil
        return nil
    end

    -- lock
    if CFG.TargetLock and State.lockedTarget then
        local lt = State.lockedTarget
        if isEnemy(lt.player) and os.clock() < State.lockUntil then
            local refreshed = scoreTarget(lt.player, myRoot)
            if refreshed then
                State.target = refreshed
                State.lockedTarget = refreshed
                return refreshed
            end
        end
        State.lockedTarget = nil
    end

    local best
    for _, plr in ipairs(Players:GetPlayers()) do
        if isEnemy(plr) then
            local entry = scoreTarget(plr, myRoot)
            if entry and (not best or entry.score < best.score) then
                best = entry
            end
        end
    end

    State.target = best
    if best and CFG.TargetLock then
        State.lockedTarget = best
        State.lockUntil = os.clock() + CFG.LockTimeout
    end
    return best
end

-- ════════════════════════════════════════════════════════════
--  DESYNC MANAGER
-- ════════════════════════════════════════════════════════════
local Desync = {}

function Desync:Init()
    self.hrp = nil
    self.clientCF = nil
    self.serverCF = nil
    self.bindId = "spline_desync_" .. HttpService:GenerateGUID(false)
    self.active = false

    RunService:BindToRenderStep(self.bindId, Enum.RenderPriority.First.Value, function()
        if self.clientCF and self.hrp and self.hrp.Parent then
            self.hrp.CFrame = self.clientCF
            self.clientCF = nil
        end
    end)

    onUnload(function()
        pcall(function() RunService:UnbindFromRenderStep(self.bindId) end)
        self:Clear(true)
    end)
end

function Desync:RefreshHRP()
    local char = getChar(LP)
    local root = getRoot(char)
    if root and root ~= self.hrp then
        self.hrp = root
    end
    return self.hrp
end

function Desync:BoostPhysics(on)
    if not CFG.PhysicsBoost then return end
    pcall(function()
        local ns = settings():GetService("NetworkSettings")
        if on and not State.physicsBoosted then
            State.originalPhysicsRate = ns.S2PhysicsSenderRate or 15
            ns.S2PhysicsSenderRate = 120
            State.physicsBoosted = true
        elseif not on and State.physicsBoosted then
            ns.S2PhysicsSenderRate = State.originalPhysicsRate or 15
            State.physicsBoosted = false
        end
    end)
    pcall(function()
        Workspace.FallenPartsDestroyHeight = on and -math.huge or Workspace.FallenPartsDestroyHeight
    end)
end

function Desync:SetServer(cf, keepClient)
    local hrp = self:RefreshHRP()
    if not hrp then return end
    if keepClient then
        self.clientCF = hrp.CFrame
    elseif not self.clientCF then
        self.clientCF = hrp.CFrame
    end
    self.serverCF = cf
    self.active = true
    self:BoostPhysics(true)
    -- push server CF into physics buffer
    hrp.CFrame = cf
end

function Desync:Heartbeat()
    if not self.active or not self.serverCF then return end
    local hrp = self:RefreshHRP()
    if not hrp then return end
    self.clientCF = hrp.CFrame
    hrp.CFrame = self.serverCF
end

function Desync:Clear(restore)
    if restore and self.clientCF and self.hrp and self.hrp.Parent then
        pcall(function() self.hrp.CFrame = self.clientCF end)
    end
    self.clientCF = nil
    self.serverCF = nil
    self.active = false
    self:BoostPhysics(false)
end

function Desync:IsActive()
    return self.active
end

Desync:Init()

-- ════════════════════════════════════════════════════════════
--  ORIGIN / DESYNC POSITION BUILDERS
-- ════════════════════════════════════════════════════════════
local function computeDesyncCF(target)
    if not target or not target.root then return nil end
    local root = target.root
    local head = target.head or root
    local lookAt = predictPosition(head, CFG.PredictionStrength)
    local mode = CFG.DesyncMode
    local origin

    if mode == "Head" then
        origin = predictPosition(head, CFG.PredictionStrength) + V3(0, 0.25, 0)
    elseif mode == "Torso" then
        origin = root.Position + V3(0, 0.45, 0)
    elseif mode == "Behind" then
        local look = root.CFrame.LookVector
        origin = root.Position - look * CFG.BehindDistance + V3(0, 1.25, 0)
    elseif mode == "Above" then
        origin = root.Position + V3(0, CFG.AboveHeight, 0)
    elseif mode == "Random" then
        local r = CFG.RandomRange
        origin = lookAt + V3(
            (random() - 0.5) * 2 * r,
            (random() - 0.5) * 2 * r,
            (random() - 0.5) * 2 * r
        )
    elseif mode == "Jitter" then
        local r = CFG.JitterRange
        origin = lookAt + V3(
            (random() - 0.5) * 2 * r,
            (random() - 0.5) * 2 * r,
            (random() - 0.5) * 2 * r
        )
    elseif mode == "Character" then
        local myRoot = getRoot(getChar(LP))
        origin = myRoot and myRoot.Position or root.Position
    elseif mode == "KnifeAware" then
        if target.knife then
            local look = root.CFrame.LookVector
            origin = (root.CFrame * CF(0, CFG.KnifeHoverHeight, CFG.KnifeBehindOffset)).Position
        else
            origin = root.Position + V3(0, 3, -12)
        end
    elseif mode == "Peek" then
        State.peekSide = -State.peekSide
        local right = root.CFrame.RightVector
        origin = root.Position + right * (CFG.PeekDistance * State.peekSide) + V3(0, 1.4, 0)
    else -- Orbit
        State.orbitAngle = (State.orbitAngle + CFG.OrbitSpeed * 0.05) % (pi * 2)
        local a = State.orbitAngle
        origin = root.Position + V3(cos(a) * CFG.OrbitRadius, CFG.OrbitHeight, sin(a) * CFG.OrbitRadius)
    end

    return CFrame.lookAt(origin, lookAt), origin
end

-- ════════════════════════════════════════════════════════════
--  WEAPON / ITEM
-- ════════════════════════════════════════════════════════════
local function getFighter()
    local fc = State.modules.FighterController
    if not fc then
        resolveModules()
        fc = State.modules.FighterController
    end
    if not fc then return nil end
    local ok, fighter = pcall(function() return fc:GetFighter(LP) end)
    return ok and fighter or nil
end

local function getItems(fighter)
    if not fighter then return {} end
    local items = rawget(fighter, "Items") or rawget(fighter, "items")
    if type(items) == "table" then return items end
    return {}
end

local function getEquipped(fighter)
    if not fighter then return nil end
    return rawget(fighter, "EquippedItem")
        or rawget(fighter, "equippedItem")
        or rawget(fighter, "Equipped")
end

local function itemName(item)
    if not item then return "" end
    local n = rawget(item, "Name") or rawget(item, "name")
    if type(n) == "string" then return n end
    local ok, v = pcall(function()
        if type(item.Get) == "function" then return item:Get("Name") end
    end)
    return (ok and v) or tostring(item)
end

local function itemObjectId(item)
    if not item then return nil end
    local ok, id = pcall(function()
        if type(item.Get) == "function" then
            return item:Get("ObjectID") or item:Get("ObjectId") or item:Get("Id")
        end
        return rawget(item, "ObjectID") or rawget(item, "ObjectId") or rawget(item, "Id")
    end)
    return ok and id or nil
end

local function isMeleeItem(item)
    local n = string.lower(itemName(item))
    return string.find(n, "knife", 1, true)
        or string.find(n, "melee", 1, true)
        or string.find(n, "fist", 1, true)
        or string.find(n, "blade", 1, true)
end

local function pickItem()
    local fighter = getFighter()
    if not fighter then return nil, false end

    local equipped = getEquipped(fighter)
    if equipped then
        local melee = isMeleeItem(equipped)
        if melee and CFG.UseMelee then return equipped, true end
        if not melee and (CFG.UsePrimary or CFG.UseSecondary) then return equipped, false end
    end

    local items = getItems(fighter)
    local prefer = CFG.PreferSlot
    local candidates = {}
    for _, it in pairs(items) do
        if it then
            local melee = isMeleeItem(it)
            if melee and CFG.UseMelee then
                candidates[#candidates + 1] = { item = it, melee = true, order = 3 }
            elseif not melee then
                candidates[#candidates + 1] = { item = it, melee = false, order = 1 }
            end
        end
    end
    if #candidates == 0 then return equipped, equipped and isMeleeItem(equipped) end
    table.sort(candidates, function(a, b) return a.order < b.order end)
    if prefer == "Melee" then
        for _, c in ipairs(candidates) do if c.melee then return c.item, true end end
    end
    return candidates[1].item, candidates[1].melee
end

-- ════════════════════════════════════════════════════════════
--  PAYLOAD BUILDERS
-- ════════════════════════════════════════════════════════════
local function buildPayload(hitCF, hitPart, originCF, isMelee)
    local payload = {}
    local encodedHit = encodeCFrame(hitCF)

    if CFG.OriginInPayload and originCF then
        -- utf8(0) = fake origin, utf8(1) = aim, utf8(2) = part (pattern from Ultimate/UE sources)
        payload[utf8.char(0)] = encodeCFrame(originCF)
        payload[utf8.char(1)] = encodedHit
        if hitPart and not (type(hitPart) == "table" and hitPart.IsSynthetic) then
            payload[utf8.char(2)] = hitPart
        end
    else
        payload[utf8.char(1)] = encodedHit
        if hitPart and not (type(hitPart) == "table" and hitPart.IsSynthetic) then
            payload[utf8.char(2)] = hitPart
        end
    end

    return payload
end

local function hitchancePass()
    local hc = clamp(CFG.Hitchance, 0, 100)
    if hc >= 100 then return true end
    if hc <= 0 then return false end
    return random(1, 100) <= hc
end

-- ════════════════════════════════════════════════════════════
--  FIRE
-- ════════════════════════════════════════════════════════════
local function fireAtTarget(target)
    if not target then return end
    if not hitchancePass() then return end

    local item, isMelee = pickItem()
    if not item then
        log("no item")
        return
    end
    local oid = itemObjectId(item)
    if not oid then
        log("no oid")
        return
    end

    if not State.remotes.UseItem then
        resolveRemotes()
    end
    local remote = State.remotes.UseItem
    if not remote then
        log("no UseItem remote")
        return
    end

    local token = toEnum("StartShooting")
    local originCF = select(1, computeDesyncCF(target))
    local pref = resolveAimPreference(target)
    local map = filterBodyMapForResolver(pref)

    local shots = CFG.MultiHit and clamp(CFG.PositionCount, 1, #map) or 1
    if CFG.HitPart == "Head" or CFG.HitPart == "Torso" or CFG.HitPart == "Closest" then
        shots = 1
    end

    local function singleFire(hitCF, hitPart)
        local payload = buildPayload(hitCF, hitPart, originCF, isMelee)
        for _ = 1, max(1, CFG.ShootFrames) do
            fireRemote(remote, oid, token, payload, nil)
            State.shots = State.shots + 1
        end
    end

    if CFG.HitPart == "Head" then
        local head = target.head or target.root
        local pos = predictPosition(head, CFG.PredictionStrength)
        singleFire(CF(pos), head)
    elseif CFG.HitPart == "Torso" then
        local body = target.char:FindFirstChild("HitboxBody") or target.root
        local pos = predictPosition(body, CFG.PredictionStrength)
        singleFire(CF(pos), body)
    elseif CFG.HitPart == "Closest" then
        local cam = Workspace.CurrentCamera
        local bestPart, bestD = target.head or target.root, huge
        for _, p in ipairs({ target.head, target.root, target.char:FindFirstChild("HitboxBody") }) do
            if p and cam then
                local d = (cam.CFrame.Position - p.Position).Magnitude
                if d < bestD then bestD, bestPart = d, p end
            end
        end
        local pos = predictPosition(bestPart, CFG.PredictionStrength)
        singleFire(CF(pos), bestPart)
    elseif CFG.HitPart == "Cycle" then
        local idx = ((State.cycleIndex - 1) % #map) + 1
        State.cycleIndex = State.cycleIndex + 1
        local hitCF = worldHitFromMap(target.root, map[idx])
        singleFire(hitCF, { IsSynthetic = true })
    else -- Multi / Smart
        -- weighted: fire high-weight points first
        local sorted = table.clone(map)
        table.sort(sorted, function(a, b) return a.weight > b.weight end)
        for i = 1, shots do
            local entry = sorted[((i - 1) % #sorted) + 1]
            local hitCF = worldHitFromMap(target.root, entry)
            singleFire(hitCF, { IsSynthetic = true, Name = entry.name })
        end
    end
end

-- ════════════════════════════════════════════════════════════
--  MAIN LOOP
-- ════════════════════════════════════════════════════════════
local function onHeartbeat(dt)
    if not CFG.Enabled then
        if Desync:IsActive() then Desync:Clear(true) end
        State.target = nil
        return
    end

    local target = selectTarget()
    if not target then
        if Desync:IsActive() then Desync:Clear(true) end
        return
    end

    -- desync
    if CFG.DesyncEnabled and not CFG.CharacterOrigin then
        local dcf = computeDesyncCF(target)
        if dcf then
            Desync:SetServer(dcf, true)
            Desync:Heartbeat()
        end
    elseif Desync:IsActive() then
        Desync:Clear(true)
    end

    -- fire schedule
    if not CFG.AutoShoot then return end

    local now = os.clock()

    -- burst handling
    if State.burstLeft > 0 then
        if now - State.lastBurst >= CFG.BurstDelay then
            State.lastBurst = now
            State.burstLeft = State.burstLeft - 1
            fireAtTarget(target)
        end
        return
    end

    if now - State.lastFire >= CFG.FireRate then
        State.lastFire = now
        if CFG.BurstCount > 1 then
            State.burstLeft = CFG.BurstCount - 1
            State.lastBurst = now
        end
        fireAtTarget(target)
    end
end

track(RunService.Heartbeat:Connect(onHeartbeat))

-- keep camera ref fresh
track(Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
    Camera = Workspace.CurrentCamera
end))

-- ════════════════════════════════════════════════════════════
--  FFA UTILITIES
-- ════════════════════════════════════════════════════════════
local function forceRespawn()
    if not State.remotes.RespawnNow then resolveRemotes() end
    local r = State.remotes.RespawnNow
    if r then fireRemote(r) end
end

track(LP.CharacterAdded:Connect(function(char)
    local hum = char:WaitForChild("Humanoid", 5)
    if not hum then return end
    track(hum.Died:Connect(function()
        if not CFG.AutoRespawn then return end
        task.spawn(function()
            while CFG.AutoRespawn do
                local c = getChar(LP)
                local h = c and getHumanoid(c)
                if h and h.Health > 0 then break end
                forceRespawn()
                task.wait(CFG.RespawnDelay)
            end
        end)
    end))
end))

local visitedDrops = setmetatable({}, { __mode = "k" })
local function vacuumDrop(obj)
    if not CFG.DropVacuum then return end
    if not obj:IsA("BasePart") or obj.Name ~= "_drop" then return end
    if visitedDrops[obj] then return end
    visitedDrops[obj] = true
    task.defer(function()
        local hrp = getRoot(getChar(LP))
        if not (hrp and obj.Parent) then return end
        pcall(function()
            obj.CFrame = hrp.CFrame + V3(0, 3, 0)
            obj.Anchored = true
            obj.CanCollide = false
            obj.Transparency = 1
            for _, d in ipairs(obj:GetDescendants()) do
                if d:IsA("BasePart") or d:IsA("MeshPart") then
                    d.Transparency = 1
                    d.CanCollide = false
                elseif d:IsA("BillboardGui") or d:IsA("ParticleEmitter") then
                    d.Enabled = false
                end
            end
        end)
    end)
end

track(Workspace.DescendantAdded:Connect(vacuumDrop))
for _, obj in ipairs(Workspace:GetDescendants()) do
    if obj:IsA("BasePart") and obj.Name == "_drop" then
        visitedDrops[obj] = true
    end
end

-- ════════════════════════════════════════════════════════════
--  VISUALS
-- ════════════════════════════════════════════════════════════
local marker = Instance.new("SphereHandleAdornment")
marker.Name = "SPLINE_MARK"
marker.Radius = 0.38
marker.Color3 = CFG.MarkerColor
marker.AlwaysOnTop = true
marker.ZIndex = 10
marker.Transparency = 0.2
marker.Parent = Workspace
onUnload(function() pcall(function() marker:Destroy() end) end)

local originMark = Instance.new("SphereHandleAdornment")
originMark.Name = "SPLINE_ORIGIN"
originMark.Radius = 0.25
originMark.Color3 = Color3.fromRGB(80, 160, 255)
originMark.AlwaysOnTop = true
originMark.ZIndex = 9
originMark.Transparency = 0.35
originMark.Parent = Workspace
onUnload(function() pcall(function() originMark:Destroy() end) end)

local fovCircle = Instance.new("Frame")
-- built later inside UI host; placeholder

track(RunService.RenderStepped:Connect(function()
    if CFG.DrawTarget and CFG.Enabled and State.target then
        local head = State.target.head or State.target.root
        marker.Adornee = (head and head:IsA("BasePart")) and head or nil
        marker.Color3 = CFG.MarkerColor
    else
        marker.Adornee = nil
    end

    if CFG.DrawOrigin and Desync.serverCF and Desync.hrp then
        -- fake a part attachment is expensive; skip adornee, just color marker
        originMark.Adornee = Desync.hrp
        originMark.Visible = true
    else
        originMark.Adornee = nil
    end
end))

-- ════════════════════════════════════════════════════════════
--  CONFIG SAVE / LOAD
-- ════════════════════════════════════════════════════════════
local function ensureConfigDir()
    pcall(function()
        if not isfolder("spline_rage") then makefolder("spline_rage") end
        if not isfolder(CONFIG_PATH) then makefolder(CONFIG_PATH) end
    end)
end

local function serializeCFG()
    local out = {}
    for k, v in pairs(CFG) do
        local t = typeof(v)
        if t == "Color3" then
            out[k] = { __t = "Color3", R = v.R, G = v.G, B = v.B }
        elseif t == "EnumItem" then
            out[k] = { __t = "EnumItem", enum = tostring(v.EnumType), name = v.Name }
        elseif t ~= "function" and t ~= "Instance" and t ~= "userdata" then
            out[k] = v
        end
    end
    return HttpService:JSONEncode(out)
end

local function applyCFG(data)
    if type(data) ~= "table" then return end
    for k, v in pairs(data) do
        if CFG[k] ~= nil then
            if type(v) == "table" and v.__t == "Color3" then
                CFG[k] = Color3.new(v.R, v.G, v.B)
            elseif type(v) == "table" and v.__t == "EnumItem" then
                -- leave keybind as default if restore fails
                pcall(function()
                    CFG[k] = Enum[v.enum][v.name]
                end)
            else
                CFG[k] = v
            end
        end
    end
end

local function saveConfig(name)
    ensureConfigDir()
    name = name or CFG.ConfigName or "default"
    local path = CONFIG_PATH .. "/" .. name .. ".json"
    local ok, err = pcall(writefile, path, serializeCFG())
    log(ok and ("saved " .. name) or ("save failed: " .. tostring(err)))
    return ok
end

local function loadConfig(name)
    ensureConfigDir()
    name = name or CFG.ConfigName or "default"
    local path = CONFIG_PATH .. "/" .. name .. ".json"
    local ok, data = pcall(function()
        if isfile(path) then
            return HttpService:JSONDecode(readfile(path))
        end
    end)
    if ok and data then
        applyCFG(data)
        CFG.ConfigName = name
        log("loaded " .. name)
        return true
    end
    log("load failed")
    return false
end

-- ════════════════════════════════════════════════════════════
--  UI
-- ════════════════════════════════════════════════════════════
local function buildUI()
    local COLORS = {
        bg      = Color3.fromRGB(9, 5, 11),
        panel   = Color3.fromRGB(15, 8, 17),
        accent  = Color3.fromRGB(190, 36, 72),
        accent2 = Color3.fromRGB(110, 22, 44),
        text    = Color3.fromRGB(224, 208, 218),
        muted   = Color3.fromRGB(118, 98, 112),
        stroke  = Color3.fromRGB(46, 18, 34),
        on      = Color3.fromRGB(190, 36, 72),
        off     = Color3.fromRGB(38, 20, 34),
        tab     = Color3.fromRGB(22, 12, 24),
        tabOn   = Color3.fromRGB(66, 18, 40),
    }

    local gui = Instance.new("ScreenGui")
    gui.Name = "SPLINE_RAGE_PRO_UI"
    gui.ResetOnSpawn = false
    gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    gui.DisplayOrder = 1300
    pcall(function() gui.IgnoreGuiInset = true end)
    gui.Parent = LP:WaitForChild("PlayerGui")
    State.gui = gui
    onUnload(function() pcall(function() gui:Destroy() end) end)

    local main = Instance.new("Frame")
    main.Name = "Main"
    main.Size = UDim2.fromOffset(320, 520)
    main.Position = UDim2.new(0, 20, 0.5, -260)
    main.BackgroundColor3 = COLORS.bg
    main.BorderSizePixel = 0
    main.Active = true
    main.Parent = gui
    Instance.new("UICorner", main).CornerRadius = UDim.new(0, 7)
    local ms = Instance.new("UIStroke", main)
    ms.Color = COLORS.stroke
    ms.Thickness = 1

    -- header
    local header = Instance.new("Frame")
    header.Size = UDim2.new(1, 0, 0, 38)
    header.BackgroundColor3 = COLORS.panel
    header.BorderSizePixel = 0
    header.Parent = main
    Instance.new("UICorner", header).CornerRadius = UDim.new(0, 7)

    local title = Instance.new("TextLabel")
    title.BackgroundTransparency = 1
    title.Size = UDim2.new(1, -70, 1, 0)
    title.Position = UDim2.fromOffset(12, 0)
    title.Font = Enum.Font.GothamBold
    title.TextSize = 14
    title.TextXAlignment = Enum.TextXAlignment.Left
    title.TextColor3 = COLORS.text
    title.Text = "SPLINE RAGE PRO"
    title.Parent = header

    local close = Instance.new("TextButton")
    close.Size = UDim2.fromOffset(28, 28)
    close.Position = UDim2.new(1, -34, 0, 5)
    close.BackgroundColor3 = COLORS.off
    close.Text = "×"
    close.TextColor3 = COLORS.text
    close.Font = Enum.Font.GothamBold
    close.TextSize = 16
    close.BorderSizePixel = 0
    close.Parent = header
    Instance.new("UICorner", close).CornerRadius = UDim.new(0, 4)
    close.MouseButton1Click:Connect(function()
        main.Visible = false
        CFG.Visible = false
    end)

    -- drag
    do
        local dragging, start, startPos
        header.InputBegan:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                dragging, start, startPos = true, input.Position, main.Position
            end
        end)
        header.InputEnded:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                dragging = false
            end
        end)
        UserInputService.InputChanged:Connect(function(input)
            if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
                local d = input.Position - start
                main.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
            end
        end)
    end

    -- tabs
    local tabBar = Instance.new("Frame")
    tabBar.Size = UDim2.new(1, -12, 0, 28)
    tabBar.Position = UDim2.fromOffset(6, 42)
    tabBar.BackgroundTransparency = 1
    tabBar.Parent = main

    local tabList = Instance.new("UIListLayout")
    tabList.FillDirection = Enum.FillDirection.Horizontal
    tabList.Padding = UDim.new(0, 4)
    tabList.Parent = tabBar

    local pages = {}
    local tabBtns = {}
    local currentPage

    local function makePage()
        local page = Instance.new("ScrollingFrame")
        page.Size = UDim2.new(1, -12, 1, -110)
        page.Position = UDim2.fromOffset(6, 76)
        page.BackgroundTransparency = 1
        page.BorderSizePixel = 0
        page.ScrollBarThickness = 3
        page.ScrollBarImageColor3 = COLORS.accent2
        page.CanvasSize = UDim2.fromOffset(0, 0)
        page.AutomaticCanvasSize = Enum.AutomaticSize.Y
        page.Visible = false
        page.Parent = main
        local layout = Instance.new("UIListLayout")
        layout.SortOrder = Enum.SortOrder.LayoutOrder
        layout.Padding = UDim.new(0, 5)
        layout.Parent = page
        return page
    end

    local function switchTab(name)
        for n, p in pairs(pages) do
            p.Visible = (n == name)
            if tabBtns[n] then
                tabBtns[n].BackgroundColor3 = (n == name) and COLORS.tabOn or COLORS.tab
            end
        end
        currentPage = name
    end

    local function addTab(name)
        pages[name] = makePage()
        local btn = Instance.new("TextButton")
        btn.Size = UDim2.new(0.25, -4, 1, 0)
        btn.BackgroundColor3 = COLORS.tab
        btn.BorderSizePixel = 0
        btn.Font = Enum.Font.GothamBold
        btn.TextSize = 11
        btn.TextColor3 = COLORS.text
        btn.Text = name
        btn.Parent = tabBar
        Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 4)
        tabBtns[name] = btn
        btn.MouseButton1Click:Connect(function() switchTab(name) end)
        return pages[name]
    end

    local combatPage  = addTab("Combat")
    local desyncPage  = addTab("Desync")
    local targetPage  = addTab("Target")
    local utilPage    = addTab("Util")
    switchTab("Combat")

    -- control builders
    local function section(parent, text)
        local lab = Instance.new("TextLabel")
        lab.Size = UDim2.new(1, 0, 0, 16)
        lab.BackgroundTransparency = 1
        lab.Font = Enum.Font.GothamBold
        lab.TextSize = 10
        lab.TextColor3 = COLORS.muted
        lab.TextXAlignment = Enum.TextXAlignment.Left
        lab.Text = string.upper(text)
        lab.LayoutOrder = parent:GetAttribute("ord") or 0
        parent:SetAttribute("ord", (parent:GetAttribute("ord") or 0) + 1)
        lab.Parent = parent
        return lab
    end

    local function order(parent)
        local o = (parent:GetAttribute("ord") or 0) + 1
        parent:SetAttribute("ord", o)
        return o
    end

    local function toggle(parent, label, get, set)
        local row = Instance.new("Frame")
        row.Size = UDim2.new(1, -2, 0, 26)
        row.BackgroundColor3 = COLORS.panel
        row.BorderSizePixel = 0
        row.LayoutOrder = order(parent)
        row.Parent = parent
        Instance.new("UICorner", row).CornerRadius = UDim.new(0, 4)

        local lab = Instance.new("TextLabel")
        lab.BackgroundTransparency = 1
        lab.Size = UDim2.new(1, -50, 1, 0)
        lab.Position = UDim2.fromOffset(8, 0)
        lab.Font = Enum.Font.Gotham
        lab.TextSize = 12
        lab.TextColor3 = COLORS.text
        lab.TextXAlignment = Enum.TextXAlignment.Left
        lab.Text = label
        lab.Parent = row

        local btn = Instance.new("TextButton")
        btn.Size = UDim2.fromOffset(34, 16)
        btn.Position = UDim2.new(1, -40, 0.5, -8)
        btn.BorderSizePixel = 0
        btn.Font = Enum.Font.GothamBold
        btn.TextSize = 10
        btn.TextColor3 = COLORS.text
        btn.Parent = row
        Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 3)

        local function refresh()
            local on = get()
            btn.BackgroundColor3 = on and COLORS.on or COLORS.off
            btn.Text = on and "ON" or "OFF"
        end
        refresh()
        btn.MouseButton1Click:Connect(function() set(not get()); refresh() end)
        return row
    end

    local function slider(parent, label, minV, maxV, get, set, fmt)
        local row = Instance.new("Frame")
        row.Size = UDim2.new(1, -2, 0, 40)
        row.BackgroundColor3 = COLORS.panel
        row.BorderSizePixel = 0
        row.LayoutOrder = order(parent)
        row.Parent = parent
        Instance.new("UICorner", row).CornerRadius = UDim.new(0, 4)

        local lab = Instance.new("TextLabel")
        lab.BackgroundTransparency = 1
        lab.Size = UDim2.new(1, -64, 0, 16)
        lab.Position = UDim2.fromOffset(8, 3)
        lab.Font = Enum.Font.Gotham
        lab.TextSize = 11
        lab.TextColor3 = COLORS.text
        lab.TextXAlignment = Enum.TextXAlignment.Left
        lab.Text = label
        lab.Parent = row

        local val = Instance.new("TextLabel")
        val.BackgroundTransparency = 1
        val.Size = UDim2.fromOffset(54, 16)
        val.Position = UDim2.new(1, -58, 0, 3)
        val.Font = Enum.Font.GothamBold
        val.TextSize = 11
        val.TextColor3 = COLORS.accent
        val.TextXAlignment = Enum.TextXAlignment.Right
        val.Parent = row

        local track = Instance.new("Frame")
        track.Size = UDim2.new(1, -16, 0, 5)
        track.Position = UDim2.new(0, 8, 1, -12)
        track.BackgroundColor3 = COLORS.off
        track.BorderSizePixel = 0
        track.Parent = row
        Instance.new("UICorner", track).CornerRadius = UDim.new(1, 0)

        local fill = Instance.new("Frame")
        fill.Size = UDim2.new(0, 0, 1, 0)
        fill.BackgroundColor3 = COLORS.accent
        fill.BorderSizePixel = 0
        fill.Parent = track
        Instance.new("UICorner", fill).CornerRadius = UDim.new(1, 0)

        local function refresh()
            local v = get()
            local t = (v - minV) / math.max(1e-6, (maxV - minV))
            fill.Size = UDim2.new(clamp(t, 0, 1), 0, 1, 0)
            val.Text = (fmt or "%.2f"):format(v)
        end
        refresh()

        local sliding = false
        local function fromX(x)
            local rel = clamp((x - track.AbsolutePosition.X) / math.max(1, track.AbsoluteSize.X), 0, 1)
            set(minV + rel * (maxV - minV))
            refresh()
        end
        track.InputBegan:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                sliding = true
                fromX(input.Position.X)
            end
        end)
        UserInputService.InputEnded:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                sliding = false
            end
        end)
        UserInputService.InputChanged:Connect(function(input)
            if sliding and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
                fromX(input.Position.X)
            end
        end)
        return row
    end

    local function dropdown(parent, label, options, get, set)
        local row = Instance.new("Frame")
        row.Size = UDim2.new(1, -2, 0, 26)
        row.BackgroundColor3 = COLORS.panel
        row.BorderSizePixel = 0
        row.LayoutOrder = order(parent)
        row.Parent = parent
        Instance.new("UICorner", row).CornerRadius = UDim.new(0, 4)

        local lab = Instance.new("TextLabel")
        lab.BackgroundTransparency = 1
        lab.Size = UDim2.new(0.42, 0, 1, 0)
        lab.Position = UDim2.fromOffset(8, 0)
        lab.Font = Enum.Font.Gotham
        lab.TextSize = 11
        lab.TextColor3 = COLORS.text
        lab.TextXAlignment = Enum.TextXAlignment.Left
        lab.Text = label
        lab.Parent = row

        local btn = Instance.new("TextButton")
        btn.Size = UDim2.new(0.52, -10, 0, 18)
        btn.Position = UDim2.new(0.48, 0, 0.5, -9)
        btn.BackgroundColor3 = COLORS.off
        btn.BorderSizePixel = 0
        btn.Font = Enum.Font.GothamBold
        btn.TextSize = 10
        btn.TextColor3 = COLORS.text
        btn.Text = tostring(get())
        btn.Parent = row
        Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 3)

        local idx = 1
        for i, o in ipairs(options) do
            if o == get() then idx = i break end
        end
        btn.MouseButton1Click:Connect(function()
            idx = (idx % #options) + 1
            set(options[idx])
            btn.Text = tostring(options[idx])
        end)
        return row
    end

    -- COMBAT
    section(combatPage, "master")
    toggle(combatPage, "Ragebot", function() return CFG.Enabled end, function(v) CFG.Enabled = v end)
    toggle(combatPage, "Auto Shoot", function() return CFG.AutoShoot end, function(v) CFG.AutoShoot = v end)
    toggle(combatPage, "Draw Target", function() return CFG.DrawTarget end, function(v) CFG.DrawTarget = v end)

    section(combatPage, "fire")
    slider(combatPage, "Fire Rate", 0, 0.12, function() return CFG.FireRate end, function(v) CFG.FireRate = v end, "%.3f")
    slider(combatPage, "Shoot Frames", 1, 8, function() return CFG.ShootFrames end, function(v) CFG.ShootFrames = floor(v + 0.5) end, "%.0f")
    slider(combatPage, "Burst Count", 1, 6, function() return CFG.BurstCount end, function(v) CFG.BurstCount = floor(v + 0.5) end, "%.0f")
    slider(combatPage, "Burst Delay", 0, 0.15, function() return CFG.BurstDelay end, function(v) CFG.BurstDelay = v end, "%.3f")
    slider(combatPage, "Hitchance", 0, 100, function() return CFG.Hitchance end, function(v) CFG.Hitchance = floor(v + 0.5) end, "%.0f")

    section(combatPage, "hit")
    dropdown(combatPage, "Hit Part", { "Multi", "Smart", "Head", "Torso", "Closest", "Cycle" }, function() return CFG.HitPart end, function(v) CFG.HitPart = v end)
    toggle(combatPage, "Multi Hit", function() return CFG.MultiHit end, function(v) CFG.MultiHit = v end)
    slider(combatPage, "Positions", 1, #BODY_MAP, function() return CFG.PositionCount end, function(v) CFG.PositionCount = floor(v + 0.5) end, "%.0f")
    toggle(combatPage, "Prediction", function() return CFG.Prediction end, function(v) CFG.Prediction = v end)
    slider(combatPage, "Predict Str", 0, 0.4, function() return CFG.PredictionStrength end, function(v) CFG.PredictionStrength = v end, "%.2f")

    section(combatPage, "weapon")
    toggle(combatPage, "Primary", function() return CFG.UsePrimary end, function(v) CFG.UsePrimary = v end)
    toggle(combatPage, "Secondary", function() return CFG.UseSecondary end, function(v) CFG.UseSecondary = v end)
    toggle(combatPage, "Melee", function() return CFG.UseMelee end, function(v) CFG.UseMelee = v end)
    dropdown(combatPage, "Prefer Slot", { "Auto", "Primary", "Secondary", "Melee" }, function() return CFG.PreferSlot end, function(v) CFG.PreferSlot = v end)

    -- DESYNC
    section(desyncPage, "desync")
    toggle(desyncPage, "Desync Enabled", function() return CFG.DesyncEnabled end, function(v) CFG.DesyncEnabled = v end)
    toggle(desyncPage, "Character Origin", function() return CFG.CharacterOrigin end, function(v) CFG.CharacterOrigin = v end)
    toggle(desyncPage, "Origin In Payload", function() return CFG.OriginInPayload end, function(v) CFG.OriginInPayload = v end)
    toggle(desyncPage, "Physics Boost", function() return CFG.PhysicsBoost end, function(v) CFG.PhysicsBoost = v end)
    dropdown(desyncPage, "Mode", { "Orbit", "Head", "Torso", "Behind", "Above", "Random", "Jitter", "KnifeAware", "Peek", "Character" }, function() return CFG.DesyncMode end, function(v) CFG.DesyncMode = v end)

    section(desyncPage, "geometry")
    slider(desyncPage, "Orbit Radius", 1, 16, function() return CFG.OrbitRadius end, function(v) CFG.OrbitRadius = v end, "%.1f")
    slider(desyncPage, "Orbit Height", 0, 10, function() return CFG.OrbitHeight end, function(v) CFG.OrbitHeight = v end, "%.1f")
    slider(desyncPage, "Orbit Speed", 0.2, 8, function() return CFG.OrbitSpeed end, function(v) CFG.OrbitSpeed = v end, "%.1f")
    slider(desyncPage, "Behind Dist", 1, 24, function() return CFG.BehindDistance end, function(v) CFG.BehindDistance = v end, "%.1f")
    slider(desyncPage, "Above Height", 2, 24, function() return CFG.AboveHeight end, function(v) CFG.AboveHeight = v end, "%.1f")
    slider(desyncPage, "Random Range", 0.5, 12, function() return CFG.RandomRange end, function(v) CFG.RandomRange = v end, "%.1f")
    slider(desyncPage, "Jitter Range", 0.3, 8, function() return CFG.JitterRange end, function(v) CFG.JitterRange = v end, "%.1f")
    slider(desyncPage, "Peek Dist", 1, 14, function() return CFG.PeekDistance end, function(v) CFG.PeekDistance = v end, "%.1f")
    slider(desyncPage, "Knife Hover", 0.5, 6, function() return CFG.KnifeHoverHeight end, function(v) CFG.KnifeHoverHeight = v end, "%.1f")
    slider(desyncPage, "Knife Behind", 1, 10, function() return CFG.KnifeBehindOffset end, function(v) CFG.KnifeBehindOffset = v end, "%.1f")

    section(desyncPage, "resolver")
    toggle(desyncPage, "Resolver", function() return CFG.Resolver end, function(v) CFG.Resolver = v end)
    toggle(desyncPage, "Prefer Above Shield", function() return CFG.PreferAboveShield end, function(v) CFG.PreferAboveShield = v end)
    toggle(desyncPage, "Offset Jitter", function() return CFG.RandomizeOffsets end, function(v) CFG.RandomizeOffsets = v end)
    slider(desyncPage, "Jitter Amt", 0, 0.6, function() return CFG.OffsetJitter end, function(v) CFG.OffsetJitter = v end, "%.2f")

    -- TARGET
    section(targetPage, "selection")
    toggle(targetPage, "Lowest HP", function() return CFG.PreferLowestHP end, function(v) CFG.PreferLowestHP = v end)
    toggle(targetPage, "Closest", function() return CFG.PreferClosest end, function(v) CFG.PreferClosest = v end)
    toggle(targetPage, "Team Check", function() return CFG.TeamCheck end, function(v) CFG.TeamCheck = v end)
    toggle(targetPage, "Ignore Friends", function() return CFG.IgnoreFriends end, function(v) CFG.IgnoreFriends = v end)
    toggle(targetPage, "Target Lock", function() return CFG.TargetLock end, function(v) CFG.TargetLock = v end)
    slider(targetPage, "Lock Timeout", 0.5, 8, function() return CFG.LockTimeout end, function(v) CFG.LockTimeout = v end, "%.1f")
    slider(targetPage, "Max Distance", 50, 2500, function() return CFG.MaxDistance end, function(v) CFG.MaxDistance = v end, "%.0f")

    section(targetPage, "gates")
    toggle(targetPage, "FOV Check", function() return CFG.FOVCheck end, function(v) CFG.FOVCheck = v end)
    slider(targetPage, "FOV", 10, 180, function() return CFG.FOV end, function(v) CFG.FOV = v end, "%.0f")
    toggle(targetPage, "Visible Check", function() return CFG.VisibleCheck end, function(v) CFG.VisibleCheck = v end)

    -- UTIL
    section(utilPage, "ffa")
    toggle(utilPage, "Auto Respawn", function() return CFG.AutoRespawn end, function(v) CFG.AutoRespawn = v end)
    toggle(utilPage, "Drop Vacuum", function() return CFG.DropVacuum end, function(v) CFG.DropVacuum = v end)
    slider(utilPage, "Respawn Delay", 0.05, 1, function() return CFG.RespawnDelay end, function(v) CFG.RespawnDelay = v end, "%.2f")

    section(utilPage, "visual")
    toggle(utilPage, "Draw Origin", function() return CFG.DrawOrigin end, function(v) CFG.DrawOrigin = v end)
    toggle(utilPage, "Status Spam", function() return CFG.StatusSpam end, function(v) CFG.StatusSpam = v end)

    section(utilPage, "config")
    local cfgRow = Instance.new("Frame")
    cfgRow.Size = UDim2.new(1, -2, 0, 28)
    cfgRow.BackgroundColor3 = COLORS.panel
    cfgRow.BorderSizePixel = 0
    cfgRow.LayoutOrder = order(utilPage)
    cfgRow.Parent = utilPage
    Instance.new("UICorner", cfgRow).CornerRadius = UDim.new(0, 4)

    local saveBtn = Instance.new("TextButton")
    saveBtn.Size = UDim2.new(0.5, -8, 0, 20)
    saveBtn.Position = UDim2.new(0, 6, 0.5, -10)
    saveBtn.BackgroundColor3 = COLORS.accent2
    saveBtn.BorderSizePixel = 0
    saveBtn.Font = Enum.Font.GothamBold
    saveBtn.TextSize = 11
    saveBtn.TextColor3 = COLORS.text
    saveBtn.Text = "Save Config"
    saveBtn.Parent = cfgRow
    Instance.new("UICorner", saveBtn).CornerRadius = UDim.new(0, 3)
    saveBtn.MouseButton1Click:Connect(function() saveConfig(CFG.ConfigName) end)

    local loadBtn = Instance.new("TextButton")
    loadBtn.Size = UDim2.new(0.5, -8, 0, 20)
    loadBtn.Position = UDim2.new(0.5, 2, 0.5, -10)
    loadBtn.BackgroundColor3 = COLORS.off
    loadBtn.BorderSizePixel = 0
    loadBtn.Font = Enum.Font.GothamBold
    loadBtn.TextSize = 11
    loadBtn.TextColor3 = COLORS.text
    loadBtn.Text = "Load Config"
    loadBtn.Parent = cfgRow
    Instance.new("UICorner", loadBtn).CornerRadius = UDim.new(0, 3)
    loadBtn.MouseButton1Click:Connect(function() loadConfig(CFG.ConfigName) end)

    -- status bar
    local status = Instance.new("TextLabel")
    status.Size = UDim2.new(1, -12, 0, 22)
    status.Position = UDim2.new(0, 6, 1, -28)
    status.BackgroundColor3 = COLORS.panel
    status.BorderSizePixel = 0
    status.Font = Enum.Font.Code
    status.TextSize = 11
    status.TextColor3 = COLORS.muted
    status.TextXAlignment = Enum.TextXAlignment.Left
    status.Text = "  idle"
    status.Parent = main
    Instance.new("UICorner", status).CornerRadius = UDim.new(0, 4)

    track(RunService.Heartbeat:Connect(function()
        if not status.Parent then return end
        if not CFG.Enabled then
            status.Text = "  off"
            return
        end
        local t = State.target
        if t then
            status.Text = string.format("  → %s  %.0fm  hp:%.0f  shots:%d  mode:%s",
                t.player.Name, t.distance, t.humanoid and t.humanoid.Health or -1,
                State.shots, CFG.DesyncMode)
        else
            status.Text = string.format("  no target  shots:%d", State.shots)
        end
    end))

    -- keybind
    track(UserInputService.InputBegan:Connect(function(input, gpe)
        if gpe then return end
        if input.KeyCode == CFG.MenuKey then
            CFG.Visible = not CFG.Visible
            main.Visible = CFG.Visible
        end
    end))

    -- float button
    local float = Instance.new("TextButton")
    float.Size = UDim2.fromOffset(38, 38)
    float.Position = UDim2.new(0, 14, 0.5, -19)
    float.BackgroundColor3 = COLORS.accent
    float.Text = "S"
    float.Font = Enum.Font.GothamBold
    float.TextSize = 16
    float.TextColor3 = COLORS.text
    float.BorderSizePixel = 0
    float.Parent = gui
    Instance.new("UICorner", float).CornerRadius = UDim.new(1, 0)
    float.MouseButton1Click:Connect(function()
        CFG.Visible = not CFG.Visible
        main.Visible = CFG.Visible
    end)
end

buildUI()

-- ════════════════════════════════════════════════════════════
--  UNLOAD
-- ════════════════════════════════════════════════════════════
local function unload()
    for _, c in ipairs(State.connections) do
        pcall(function() c:Disconnect() end)
    end
    State.connections = {}
    for _, f in ipairs(State.cleanups) do
        pcall(f)
    end
    State.cleanups = {}
    pcall(function() Desync:Clear(true) end)
    getgenv()._SPLINE_RAGE_PRO_UNLOAD = nil
    getgenv().SPLINE_RAGE_PRO = nil
end

getgenv()._SPLINE_RAGE_PRO_UNLOAD = unload
getgenv().SPLINE_RAGE_PRO = {
    CFG = CFG,
    State = State,
    Unload = unload,
    SelectTarget = selectTarget,
    FireAt = fireAtTarget,
    Desync = Desync,
    Save = saveConfig,
    Load = loadConfig,
}

warn(string.format("[SPLINE] rage pro loaded · %d body points · ] toggle · Engineer", #BODY_MAP))

-- ════════════════════════════════════════════════════════════
--  EXTENDED MODULES (camera spoof, dense body map, keybinds, debug)
--  Pulled concepts: UpdateCameraRotation encode, multi-bone spray,
--  peek helper, runtime keybind rebind, session stats.
-- ════════════════════════════════════════════════════════════

local EXT = {}
SPLINE_RAGE_PRO.EXT = EXT

-- denser character coverage (extra micro-offsets around high-value zones)
EXT.DENSE_MAP = {
    { name = "HeadCore",    offset = V3(0, 1.55, 0),       weight = 12 },
    { name = "HeadFore",    offset = V3(0, 1.55, -0.18),   weight = 11 },
    { name = "HeadBack",    offset = V3(0, 1.55, 0.18),    weight = 10 },
    { name = "HeadL",       offset = V3(-0.18, 1.55, 0),   weight = 10 },
    { name = "HeadR",       offset = V3(0.18, 1.55, 0),    weight = 10 },
    { name = "Crown",       offset = V3(0, 1.78, 0),       weight = 9 },
    { name = "Neck",        offset = V3(0, 1.28, 0),       weight = 9 },
    { name = "Throat",      offset = V3(0, 1.18, -0.12),   weight = 8 },
    { name = "ChestMid",    offset = V3(0, 0.92, 0),       weight = 9 },
    { name = "ChestL",      offset = V3(-0.35, 0.92, 0),   weight = 8 },
    { name = "ChestR",      offset = V3(0.35, 0.92, 0),    weight = 8 },
    { name = "ChestFore",   offset = V3(0, 0.92, -0.28),   weight = 8 },
    { name = "ChestBack",   offset = V3(0, 0.92, 0.28),    weight = 7 },
    { name = "Sternum",     offset = V3(0, 0.70, 0),       weight = 8 },
    { name = "RibL",        offset = V3(-0.45, 0.70, 0),   weight = 6 },
    { name = "RibR",        offset = V3(0.45, 0.70, 0),    weight = 6 },
    { name = "Solar",       offset = V3(0, 0.42, 0),       weight = 7 },
    { name = "Belly",       offset = V3(0, 0.18, 0),       weight = 6 },
    { name = "Pelvis",      offset = V3(0, -0.18, 0),      weight = 5 },
    { name = "LShoulder",   offset = V3(-0.82, 1.12, 0),   weight = 7 },
    { name = "RShoulder",   offset = V3(0.82, 1.12, 0),    weight = 7 },
    { name = "LShoulderF",  offset = V3(-0.82, 1.12, -0.2),weight = 6 },
    { name = "RShoulderF",  offset = V3(0.82, 1.12, -0.2), weight = 6 },
    { name = "LUpperArm",   offset = V3(-1.15, 0.85, 0),   weight = 4 },
    { name = "RUpperArm",   offset = V3(1.15, 0.85, 0),    weight = 4 },
    { name = "LHip",        offset = V3(-0.48, -0.12, 0),  weight = 4 },
    { name = "RHip",        offset = V3(0.48, -0.12, 0),   weight = 4 },
    { name = "LThigh",      offset = V3(-0.40, -0.55, 0),  weight = 3 },
    { name = "RThigh",      offset = V3(0.40, -0.55, 0),   weight = 3 },
    { name = "LKnee",       offset = V3(-0.35, -0.95, 0),  weight = 2 },
    { name = "RKnee",       offset = V3(0.35, -0.95, 0),   weight = 2 },
    { name = "Spine1",      offset = V3(0, 1.05, 0.08),    weight = 7 },
    { name = "Spine2",      offset = V3(0, 0.55, 0.08),    weight = 6 },
    { name = "SideL",       offset = V3(-0.70, 0.75, 0),   weight = 5 },
    { name = "SideR",       offset = V3(0.70, 0.75, 0),    weight = 5 },
}

function EXT.UseDenseMap(on)
    if on then
        table.clear(BODY_MAP)
        for i, e in ipairs(EXT.DENSE_MAP) do
            BODY_MAP[i] = e
        end
    end
end

-- enable dense map by default for pro
EXT.UseDenseMap(true)

-- camera rotation encode (from rivals_ragebot_ui / Kicia recovery)
local function encodeSingle(n)
    if n == n then
        return utf8.char(clamp(floor(n % (2 * pi) / pi / 2 * 256 + 0.5), 0, 255))
    end
    return utf8.char(0)
end

local function encodeCameraRotation(v)
    if typeof(v) == "Vector2" then
        return encodeSingle(v.X) .. encodeSingle(v.Y)
    end
    return utf8.char(0) .. utf8.char(0)
end

function EXT.SpoofCameraToward(target)
    if not target or not target.head then return end
    local remote = State.remotes.UpdateCameraRotation
    if not remote then
        resolveRemotes()
        remote = State.remotes.UpdateCameraRotation
    end
    if not remote then return end

    local myRoot = getRoot(getChar(LP))
    if not myRoot then return end
    local to = predictPosition(target.head, CFG.PredictionStrength)
    local look = CFrame.lookAt(myRoot.Position, to)
    local pitch = -select(1, look:ToEulerAnglesYXZ())
    local yaw = select(2, look:ToEulerAnglesYXZ())
    local encoded = encodeCameraRotation(Vector2.new(pitch, yaw))
    fireRemote(remote, encoded, nil)
end

-- optional: fire camera spoof alongside rage
local oldFireAt = fireAtTarget
fireAtTarget = function(target)
    oldFireAt(target)
    if CFG.DesyncEnabled then
        pcall(EXT.SpoofCameraToward, target)
    end
end
SPLINE_RAGE_PRO.FireAt = fireAtTarget

-- keybind registry
EXT.Keybinds = {
    ToggleRage = Enum.KeyCode.R,
    ToggleDesync = Enum.KeyCode.G,
    NextDesyncMode = Enum.KeyCode.T,
    ForceFire = Enum.KeyCode.F,
    ToggleLock = Enum.KeyCode.L,
}

local DESYNC_MODES = { "Orbit", "Head", "Torso", "Behind", "Above", "Random", "Jitter", "KnifeAware", "Peek", "Character" }

track(UserInputService.InputBegan:Connect(function(input, gpe)
    if gpe then return end
    local kb = EXT.Keybinds
    if input.KeyCode == kb.ToggleRage then
        CFG.Enabled = not CFG.Enabled
        log("rage " .. (CFG.Enabled and "on" or "off"))
    elseif input.KeyCode == kb.ToggleDesync then
        CFG.DesyncEnabled = not CFG.DesyncEnabled
        log("desync " .. (CFG.DesyncEnabled and "on" or "off"))
    elseif input.KeyCode == kb.NextDesyncMode then
        local idx = 1
        for i, m in ipairs(DESYNC_MODES) do
            if m == CFG.DesyncMode then idx = i break end
        end
        CFG.DesyncMode = DESYNC_MODES[(idx % #DESYNC_MODES) + 1]
        log("mode " .. CFG.DesyncMode)
    elseif input.KeyCode == kb.ForceFire then
        local t = State.target or selectTarget()
        if t then fireAtTarget(t) end
    elseif input.KeyCode == kb.ToggleLock then
        CFG.TargetLock = not CFG.TargetLock
        log("lock " .. (CFG.TargetLock and "on" or "off"))
    end
end))

-- session stats
EXT.Stats = State
function EXT.ResetStats()
    State.shots = 0
    State.hits = 0
    State.kills = 0
end

-- debug dump of current target body points (world)
function EXT.DumpTargetPoints()
    local t = State.target
    if not t then return {} end
    local out = {}
    for _, e in ipairs(BODY_MAP) do
        local cf, pos, name = worldHitFromMap(t.root, e)
        out[#out + 1] = { name = name, pos = { pos.X, pos.Y, pos.Z } }
    end
    return out
end

-- force a full multi-point spray on demand
function EXT.SprayAll()
    local t = State.target or selectTarget()
    if not t then return end
    local prev = CFG.PositionCount
    CFG.PositionCount = #BODY_MAP
    CFG.HitPart = "Multi"
    CFG.MultiHit = true
    fireAtTarget(t)
    CFG.PositionCount = prev
end

-- peek helper: briefly offset origin left/right then restore mode
function EXT.PeekShot(side)
    side = side or (random() > 0.5 and 1 or -1)
    local prev = CFG.DesyncMode
    CFG.DesyncMode = "Peek"
    State.peekSide = side
    local t = State.target or selectTarget()
    if t then
        local dcf = computeDesyncCF(t)
        if dcf then
            Desync:SetServer(dcf, true)
            Desync:Heartbeat()
        end
        fireAtTarget(t)
    end
    CFG.DesyncMode = prev
end

-- auto-config migration: if older SPLINE_RAGE config exists, soft-load keys
pcall(function()
    local legacy = "spline_rage/configs/default.json"
    if isfile and isfile(legacy) and readfile then
        local data = HttpService:JSONDecode(readfile(legacy))
        if type(data) == "table" and not isfile(CONFIG_PATH .. "/default.json") then
            applyCFG(data)
            saveConfig("default")
            log("migrated legacy config")
        end
    end
end)

-- public API surface expansion
SPLINE_RAGE_PRO.SprayAll = EXT.SprayAll
SPLINE_RAGE_PRO.PeekShot = EXT.PeekShot
SPLINE_RAGE_PRO.DumpTargetPoints = EXT.DumpTargetPoints
SPLINE_RAGE_PRO.ResetStats = EXT.ResetStats
SPLINE_RAGE_PRO.SpoofCameraToward = EXT.SpoofCameraToward
SPLINE_RAGE_PRO.Keybinds = EXT.Keybinds
SPLINE_RAGE_PRO.DenseMap = EXT.DENSE_MAP

-- banner
warn(string.format(
    "[SPLINE] pro extensions armed · dense=%d pts · binds R/G/T/F/L · Engineer",
    #BODY_MAP
))

