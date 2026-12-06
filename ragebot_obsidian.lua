-- ============================================================
--  Harion Ragebot — Obsidian UI wrapper
--  Build source: Harion enhancement.lua (2026-12-06)
--  Requires: executor with hookfunction, newcclosure, getgenv
--  Game: Rivals (Roblox)
-- ============================================================

-- ── Library bootstrap ────────────────────────────────────────
local Library = loadstring(game:HttpGet(
    "https://raw.githubusercontent.com/deividcomsono/Obsidian/refs/heads/main/Library.lua"
))()

local SaveManager  = loadstring(game:HttpGet(
    "https://raw.githubusercontent.com/deividcomsono/Obsidian/refs/heads/main/addons/SaveManager.lua"
))()
local ThemeManager = loadstring(game:HttpGet(
    "https://raw.githubusercontent.com/deividcomsono/Obsidian/refs/heads/main/addons/ThemeManager.lua"
))()

local Toggles = Library.Toggles
local Options  = Library.Options

-- ── Window ───────────────────────────────────────────────────
local Window = Library:CreateWindow({
    Title        = "Harion",
    Footer       = "Rivals — build 2026-12-06",
    Icon         = "crosshair",
    NotifySide   = "Right",
    Animations   = {
        ToggleWindow = true,
        TabSwitch    = true,
        Groupbox     = true,
        Dropdown     = true,
        KeyPicker    = true,
    },
    TabTransitionTime = 0.18,
    TabSwipeOffset    = 20,
    TabSwipeFrom      = "bottom",
})

-- ── Tabs ─────────────────────────────────────────────────────
local Tabs = {
    Ragebot   = Window:AddTab("Ragebot",   "crosshair"),
    Movement  = Window:AddTab("Movement",  "move"),
    Weapons   = Window:AddTab("Weapons",   "sword"),
    Misc      = Window:AddTab("Misc",      "settings"),
    UIConfig  = Window:AddTab("UI Config", "palette"),
}

-- ═══════════════════════════════════════════════════════════════
-- RAGEBOT — core logic (unchanged from source)
-- ═══════════════════════════════════════════════════════════════
local Players        = cloneref(game:GetService("Players"))
local RunService     = cloneref(game:GetService("RunService"))
local VirtualInput   = cloneref(game:GetService("VirtualInputManager"))
local ReplicatedStorage = cloneref(game:GetService("ReplicatedStorage"))

local LocalPlayer = Players.LocalPlayer

local PATH = {
    UseItemRemote    = "Remotes.Replication.Fighter.UseItem",
    Utility          = "Modules.Utility",
    EnumLibrary      = "Modules.EnumLibrary",
    FighterCtrl      = "PlayerScripts.Controllers.FighterController",
    DuelCtrl         = "PlayerScripts.Controllers.DuelController",
}

local function safeRequire(path)
    local root = (path:find("^PlayerScripts") and LocalPlayer) or ReplicatedStorage
    local ok, mod = pcall(function()
        local node = root
        for part in path:gsub("^PlayerScripts%.", ""):gmatch("[^%.]+") do
            node = node:WaitForChild(part, 5)
            if not node then error("missing: " .. part) end
        end
        return require(node)
    end)
    return ok and mod or nil
end

-- cfg is driven by Obsidian Options/Toggles after UI is created
local cfg = {
    on                      = false,
    targetMode              = "Closest",
    autoSwitch              = true,
    autoSwapSecondary       = true,
    autoReloadPrimary       = true,
    preferredWeapon         = "primary",
    weaponSpecialize        = true,
    autoEquipPreferred      = true,
    autoPriority            = true,
    priorityAttackers       = true,
    priorityVoided          = true,
    sendNotification        = false,
    prioritizedPlayer       = nil,
    primarySlot             = 1,
    secondarySlot           = 2,
    meleeSlot               = 3,
    acSpd                   = 0.05,
    shootDelay              = 0,
    shootAttempts           = 2,
    useManipulation         = true,
    voidSpam                = true,
    voidHideTime            = 0.25,
    voidShootTime           = 0.03,
    otherMatchAvoidDistance = 1000,
    mode                    = "Orbit",
    orbitDist               = 3.2,
    orbitHeight             = 2.2,
    strafeSpeed             = 6,
    teleportDelay           = 0.035,
    behindDist              = 3.5,
    undergroundDepth        = 6,
    randomMovement          = false,
    randomRefresh           = 0.08,
    hyper                   = true,
    antiAim                 = false,
    dirBack  = true,  dirFront = false,
    dirLeft  = true,  dirRight = true,
    dirUp    = true,  dirDown  = false,
    settleUntil             = 0,
}

local slotKey = {
    [1] = Enum.KeyCode.One,
    [2] = Enum.KeyCode.Two,
    [3] = Enum.KeyCode.Three,
    [4] = Enum.KeyCode.Four,
}

local state = {
    active        = false,
    target        = nil,
    conn          = nil,
    ammoThread    = nil,
    voidThread    = nil,
    voidHbConn    = nil,
    csyncHbConn   = nil,
    voidExposed   = false,
    voidTargetCF  = nil,
    nextTeleportAt      = 0,
    ammoActionAt        = 0,
    hideOrbitUntil      = 0,
    randPos       = nil,
    randT         = 0,
    lastFakePos   = nil,
    csyncCF       = nil,
    csyncLV       = nil,
    csyncAV       = nil,
    csyncLocalCF  = nil,
    csyncLocalLV  = nil,
    csyncLocalAV  = nil,
    csyncWroteFake= false,
    noclipConn    = nil,
    orbitAngle    = math.random() * math.pi * 2,
    aaPhase       = 0,
    suspended     = false,
    weaponKind    = "primary",
}

local rbGen      = 0
local rbDuelMod  = nil
local rbInMatch, rbInMatchT = false, 0
local rbTgtT     = 0

local util, enums, useItemRemote, fighterCtrl
local rbHookInstalled = false
local oldFireServerRagebot

-- helpers (all identical to source)
local function getRoot(char)
    return char and char:FindFirstChild("HumanoidRootPart")
end
local function getFighter()
    if not fighterCtrl then return nil end
    if fighterCtrl.LocalFighter then return fighterCtrl.LocalFighter end
    if fighterCtrl.GetFighter then
        local ok, f = pcall(fighterCtrl.GetFighter, fighterCtrl, LocalPlayer)
        if ok then return f end
    end
end
local function pressKey(kc)
    VirtualInput:SendKeyEvent(true,  kc, false, game)
    task.wait(0.03)
    VirtualInput:SendKeyEvent(false, kc, false, game)
end
local function scanWeapon(plr)
    local vms = workspace:FindFirstChild("ViewModels")
    if not vms then return "" end
    for _, m in vms:GetChildren() do
        if m:IsA("Model") then
            local sp = m.Name:find(" - ", 1, true)
            if sp and m.Name:sub(1, sp-1) == plr.Name then
                return m.Name:sub(sp+3):lower()
            end
        end
    end
    return ""
end
local function playerIsDead(plr)
    local char = plr and plr.Character
    local hum  = char and char:FindFirstChildOfClass("Humanoid")
    return not char or not hum or hum.Health <= 0 or not getRoot(char)
end
local function isInvincible(plr)
    local char = plr and plr.Character
    if not char then return true end
    local root = getRoot(char)
    if not root then return true end
    for _, obj in root:GetChildren() do
        if obj:IsA("Attachment") and obj.Name == "Attachment" then return true end
    end
    return char:FindFirstChild("InvincibilityParticles", true) ~= nil
end
local function isKatana(plr)   return scanWeapon(plr):find("katana", 1, true) ~= nil end
local function isRiotShield(plr)
    local w = scanWeapon(plr)
    return w:find("riot",1,true) ~= nil or w:find("shield",1,true) ~= nil
end
local function IsValidMatch(plr)
    return plr:GetAttribute("EnvironmentID") == LocalPlayer:GetAttribute("EnvironmentID")
end
local function isNearOtherMatch(pos, ignore)
    local dist = cfg.otherMatchAvoidDistance or 1000
    if typeof(pos) ~= "Vector3" or dist <= 0 then return false end
    for _, plr in Players:GetPlayers() do
        if plr ~= LocalPlayer and plr ~= ignore and not IsValidMatch(plr) then
            local r = getRoot(plr.Character)
            if r and (r.Position - pos).Magnitude <= dist then return true end
        end
    end
    return false
end
local function isSafePos(pos, target) return not isNearOtherMatch(pos, target) end
local function shouldSkip(plr)
    if plr == LocalPlayer or playerIsDead(plr) then return true end
    if not IsValidMatch(plr) then return true end
    if isInvincible(plr) then return true end
    local root = getRoot(plr.Character)
    if root and isNearOtherMatch(root.Position, plr) then return true end
    return root and root:FindFirstChild("TeammateLabel") ~= nil
end
local function getBestTarget()
    local root = getRoot(LocalPlayer.Character)
    if not root then return nil end
    if cfg.prioritizedPlayer then
        local pp = Players:FindFirstChild(cfg.prioritizedPlayer)
        if pp and not shouldSkip(pp) then return pp end
    end
    local best, bestV = nil, math.huge
    local useHP = cfg.targetMode == "Lowest Health"
    for _, plr in Players:GetPlayers() do
        if not shouldSkip(plr) then
            local char = plr.Character
            local tr   = getRoot(char)
            local hum  = char and char:FindFirstChildOfClass("Humanoid")
            local val  = useHP and hum.Health or (tr.Position - root.Position).Magnitude
            if cfg.autoPriority then
                if cfg.priorityVoided   and tr.Position.Magnitude > 1e6   then val -= 2e9 end
                if cfg.priorityAttackers and scanWeapon(plr) ~= ""         then val -= 1e9 end
            end
            if val < bestV then bestV = val; best = plr end
        end
    end
    return best
end
local function hasValidTarget()
    return state.target and not playerIsDead(state.target) and not isInvincible(state.target)
end
local function isLobby()
    local pg = LocalPlayer:FindFirstChild("PlayerGui")
    local mg = pg and pg:FindFirstChild("MainGui")
    local mf = mg and mg:FindFirstChild("MainFrame")
    local lb = mf and mf:FindFirstChild("Lobby")
    local cr = lb and lb:FindFirstChild("Currency")
    return cr and cr.Visible == true
end
local function isShootingRange()
    local function matches(v)
        if v == nil then return false end
        local t = tostring(v):lower():gsub("[%s_%-]","")
        return t:find("shootingrange",1,true) ~= nil or t:find("firingrange",1,true) ~= nil
    end
    for _, obj in ipairs({workspace, LocalPlayer}) do
        for _, attr in ipairs({"Map","MapName","Mode","GameMode","Arena","Environment","EnvironmentName","ShootingRange"}) do
            local val = obj:GetAttribute(attr)
            if (val == true and attr == "ShootingRange") or matches(val) then return true end
        end
    end
    return false
end
local function getDuel()
    if not rbDuelMod then
        local ps = LocalPlayer:FindFirstChild("PlayerScripts")
        local ct = ps and ps:FindFirstChild("Controllers")
        local dc = ct and ct:FindFirstChild("DuelController")
        if dc then
            local ok, m = pcall(require, dc)
            if ok then rbDuelMod = m end
        end
    end
    if rbDuelMod and rbDuelMod.GetDuel then
        local ok, d = pcall(rbDuelMod.GetDuel, rbDuelMod, LocalPlayer)
        if ok then return d end
    end
end
local function isValidMatch()
    if isLobby() or isShootingRange() then return false end
    local char = LocalPlayer.Character
    local root = getRoot(char)
    local hum  = char and char:FindFirstChildOfClass("Humanoid")
    if not char or not root or not hum or hum.Health <= 0 then return false end
    if getDuel() ~= nil then return true end
    return getFighter() ~= nil
end
local function inMatch()
    local now = tick()
    if now - rbInMatchT < 0.25 then return rbInMatch end
    rbInMatchT = now
    rbInMatch  = isValidMatch()
    return rbInMatch
end
local function isRagebotSettling()
    return os.clock() < (cfg.settleUntil or 0)
end
local function buildCameraData(fromPos, part)
    if not util or not part then return nil end
    local look = CFrame.new(fromPos, part.Position)
    local d = {}
    d[utf8.char(1)] = {
        [utf8.char(0)] = util:EncodeCFrame(look),
        [utf8.char(1)] = util:EncodeCFrame(look),
        [utf8.char(2)] = part,
        [utf8.char(3)] = util:EncodeCFrame(part.CFrame:ToObjectSpace(CFrame.new(part.Position))),
    }
    return d
end
local function doFire(part)
    local fighter = getFighter()
    local item    = fighter and fighter.EquippedItem
    if not item or not part then return false end
    local cam     = workspace.CurrentCamera
    local fromPos = (state.csyncCF and state.csyncCF.Position)
                 or (cam and cam.CFrame.Position)
                 or part.Position
    local attempts = math.max(1, math.floor(cfg.shootAttempts or 1))
    local anyFired = false
    for _ = 1, attempts do
        local fired = false
        if cfg.useManipulation and useItemRemote and enums and util then
            local ammo = item.Get and item:Get("Ammo") or 0
            if ammo > 0 then
                local oid       = item:Get("ObjectID")
                local shootEnum = enums:ToEnum("StartShooting")
                local data      = buildCameraData(fromPos, part)
                if oid and shootEnum and data then
                    fired = pcall(useItemRemote.FireServer, useItemRemote, oid, shootEnum, data, nil)
                end
            end
        end
        if not fired and item.UseItem  then fired = pcall(item.UseItem,  item)    end
        if not fired and fighter and fighter.UseItem then fired = pcall(fighter.UseItem, fighter) end
        anyFired = anyFired or fired
    end
    return anyFired
end
local function setCsync(cf, pos, dt)
    local old = state.lastFakePos
    state.csyncCF     = cf
    state.csyncLV     = old and dt and dt > 0 and (pos - old) / dt or Vector3.zero
    state.csyncAV     = Vector3.zero
    state.lastFakePos = pos
end
local function clearCsync()
    state.csyncCF = nil; state.csyncLV = nil; state.csyncAV = nil
    state.lastFakePos = nil
end
local function restoreLocalRoot(root)
    if not root or not state.csyncLocalCF then return false end
    root.CFrame = state.csyncLocalCF
    if state.csyncLocalLV then
        local lv = state.csyncLocalLV
        root.AssemblyLinearVelocity = Vector3.new(lv.X, root.AssemblyLinearVelocity.Y, lv.Z)
    end
    if state.csyncLocalAV then root.AssemblyAngularVelocity = state.csyncLocalAV end
    return true
end
local function startCsync()
    if state.csyncHbConn then return end
    state.csyncHbConn = RunService.Heartbeat:Connect(function()
        local root = getRoot(LocalPlayer.Character)
        if not root then return end
        if state.csyncWroteFake and state.csyncLocalCF then restoreLocalRoot(root) end
        state.csyncLocalCF = root.CFrame
        state.csyncLocalLV = root.AssemblyLinearVelocity
        state.csyncLocalAV = root.AssemblyAngularVelocity
        if state.csyncCF then
            root.CFrame = state.csyncCF
            local fv = state.csyncLV or state.csyncLocalLV
            root.AssemblyLinearVelocity  = Vector3.new(fv.X, state.csyncLocalLV.Y, fv.Z)
            root.AssemblyAngularVelocity = state.csyncAV or state.csyncLocalAV
            state.csyncWroteFake = true
        else
            state.csyncWroteFake = false
        end
    end)
    RunService:BindToRenderStep("RB_Csync", Enum.RenderPriority.Camera.Value - 1, function()
        local root = getRoot(LocalPlayer.Character)
        if not root or not state.csyncLocalCF then return end
        if state.csyncWroteFake then
            restoreLocalRoot(root)
            state.csyncWroteFake = false
        end
    end)
end
local function stopCsync()
    if state.csyncHbConn then state.csyncHbConn:Disconnect(); state.csyncHbConn = nil end
    pcall(RunService.UnbindFromRenderStep, RunService, "RB_Csync")
    restoreLocalRoot(getRoot(LocalPlayer.Character))
    clearCsync()
    state.csyncLocalCF = nil; state.csyncLocalLV = nil
    state.csyncLocalAV = nil; state.csyncWroteFake = false
end
local function voidRand()
    local n
    repeat n = math.random(-2147483646, 2147483646)
    until n < -1147483646 or n > 1147483646
    return n
end
local function voidRandCF()
    return CFrame.new(voidRand(), voidRand(), voidRand()) * CFrame.Angles(math.pi, math.pi, math.pi)
end
local setVoidCsync, enterVoidState
setVoidCsync = function(cf, lv, av)
    state.csyncCF     = cf
    state.csyncLV     = lv or Vector3.zero
    state.csyncAV     = av or Vector3.zero
    state.lastFakePos = cf and cf.Position or nil
end
enterVoidState = function()
    state.voidTargetCF = nil; state.voidExposed = false; state.orbitClientCF = nil
    if not state.active or not cfg.on then clearCsync(); return end
    if cfg.voidSpam then setVoidCsync(voidRandCF()) else clearCsync() end
end
local function enableVoidCsync()
    if state.voidHbConn then return end
    startCsync()
    state.voidHbConn = RunService.Heartbeat:Connect(function()
        if isRagebotSettling() then
            state.voidTargetCF = nil; state.voidExposed = false; clearCsync(); return
        end
        if state.voidTargetCF then
            setVoidCsync(state.voidTargetCF, Vector3.zero, Vector3.zero)
        elseif cfg.voidSpam then
            setVoidCsync(voidRandCF())
        else
            clearCsync()
        end
    end)
end
local function disableVoidCsync()
    if state.voidHbConn then state.voidHbConn:Disconnect(); state.voidHbConn = nil end
    state.voidTargetCF = nil; state.voidThread = nil; state.voidExposed = false
end
local function enableNoclip()
    if state.noclipConn then return end
    state.noclipConn = RunService.Stepped:Connect(function()
        local char = LocalPlayer.Character
        if not char then return end
        for _, p in char:GetDescendants() do
            if p:IsA("BasePart") then p.CanCollide = false end
        end
    end)
end
local function handleAmmo()
    local fighter = getFighter()
    local item    = fighter and fighter.EquippedItem
    if not fighter or not item then return false end
    local ammo = item:Get("Ammo") or 0
    local slot = item:Get("Slot") or 1
    local now  = tick()
    if fighter:Get("Reloading") then
        state.hideOrbitUntil = math.max(state.hideOrbitUntil or 0, now + 0.25)
        state.ammoActionAt   = math.max(state.ammoActionAt   or 0, now + 0.1)
        return true
    end
    if ammo > 0 then return false end
    if now < (state.ammoActionAt or 0) then return true end
    local primary   = cfg.primarySlot   or 1
    local secondary = cfg.secondarySlot or 2
    if slot == primary and cfg.autoSwapSecondary then
        state.ammoActionAt   = now + 0.45
        state.hideOrbitUntil = math.max(state.hideOrbitUntil or 0, now + 0.45)
        pressKey(slotKey[secondary] or Enum.KeyCode.Two)
        return true
    end
    if slot == secondary and cfg.autoReloadPrimary then
        state.ammoActionAt   = now + 0.6
        state.hideOrbitUntil = math.max(state.hideOrbitUntil or 0, now + 0.75)
        pressKey(slotKey[primary] or Enum.KeyCode.One)
        task.delay(0.18, function()
            if not state.active then return end
            local f2 = getFighter()
            local i2 = f2 and f2.EquippedItem
            if f2 and i2 and (i2:Get("Slot") or 1) == primary
               and (i2:Get("Ammo") or 0) <= 0 and not f2:Get("Reloading") then
                pressKey(Enum.KeyCode.R)
            end
        end)
        return true
    end
    if slot == primary and cfg.autoReloadPrimary then
        state.ammoActionAt   = now + 0.5
        state.hideOrbitUntil = math.max(state.hideOrbitUntil or 0, now + 0.75)
        pressKey(Enum.KeyCode.R)
        return true
    end
    return true
end
local function getEquippedSlot()
    local fighter = getFighter()
    local item    = fighter and fighter.EquippedItem
    if not item then return nil end
    return tonumber(item:Get("Slot"))
end
local function equipSlot(slot)
    slot = tonumber(slot) or 1
    pressKey(slotKey[slot] or Enum.KeyCode.One)
end
local function applyWeaponProfile()
    if not cfg.weaponSpecialize then return end
    local slot = getEquippedSlot()
    local pref = cfg.preferredWeapon or "primary"
    if cfg.autoEquipPreferred then
        local want = (pref=="secondary" and (cfg.secondarySlot or 2))
                  or (pref=="melee"     and (cfg.meleeSlot     or 3))
                  or (cfg.primarySlot   or 1)
        if slot ~= want then equipSlot(want); slot = want end
    end
    local kind = (slot==(cfg.meleeSlot or 3) or pref=="melee") and "melee"
              or (slot==(cfg.secondarySlot or 2) or pref=="secondary") and "secondary"
              or "primary"
    if kind == "primary" then
        cfg.mode="Orbit"; cfg.hyper=true; cfg.orbitDist=3.2; cfg.orbitHeight=2.2
        cfg.strafeSpeed=6; cfg.teleportDelay=0.035; cfg.behindDist=3.5
        cfg.randomMovement=false
    elseif kind == "secondary" then
        cfg.mode="Teleport"; cfg.hyper=false; cfg.orbitDist=2.6; cfg.orbitHeight=1.6
        cfg.strafeSpeed=4; cfg.teleportDelay=0.028; cfg.behindDist=3.0
        cfg.randomMovement=true; cfg.randomRefresh=0.07
    else
        cfg.mode="Underground"; cfg.hyper=true; cfg.orbitDist=1.6; cfg.orbitHeight=0.6
        cfg.strafeSpeed=8; cfg.teleportDelay=0.02; cfg.behindDist=2.2
        cfg.undergroundDepth=4; cfg.randomMovement=false; cfg.dirDown=true
    end
    state.weaponKind = kind
end
local function rndDir()
    local a = math.random() * math.pi * 2
    return Vector3.new(math.cos(a), 0, math.sin(a))
end
local function rnd() return math.random() * 2 - 1 end
local function getDirs(tr)
    local look  = tr.CFrame.LookVector
    local right = tr.CFrame.RightVector
    local dirs  = {}
    if cfg.dirBack  then table.insert(dirs, -look)  end
    if cfg.dirFront then table.insert(dirs,  look)  end
    if cfg.dirLeft  then table.insert(dirs, -right) end
    if cfg.dirRight then table.insert(dirs,  right) end
    if #dirs == 0 then dirs = {-look, right, -right} end
    return dirs
end
local function pickOffset(tr, head)
    local dirs   = getDirs(tr)
    local dir    = dirs[math.random(1, #dirs)]
    local radius = math.clamp(cfg.orbitDist   or 3, 1.25, 5)
    local height = math.clamp(cfg.orbitHeight or 2, -2, 6)
    local pos    = head.Position + dir * radius + Vector3.new(0, height, 0)
    if cfg.dirUp   and math.random() < 0.2  then pos += Vector3.new(0,  math.max(1, height), 0) end
    if cfg.dirDown and math.random() < 0.15 then pos += Vector3.new(0, -math.max(1, math.min(3, cfg.undergroundDepth or 2)), 0) end
    return pos
end
local function undergroundPos(head, tr)
    local depth  = math.clamp(cfg.undergroundDepth or 6, 3, 8)
    local radius = math.clamp(cfg.orbitDist         or 3, 1.25, 4)
    return head.Position - tr.CFrame.LookVector * radius + Vector3.new(0, -depth, 0)
end
local function installRagebotHook()
    if rbHookInstalled then return end
    if not useItemRemote then return end
    rbHookInstalled = true
    local shootEnum = enums:ToEnum("StartShooting")
    oldFireServerRagebot = hookfunction(useItemRemote.FireServer, newcclosure(function(self, oid, action, camdata, ...)
        if state.active and cfg.on and cfg.mode == "Void" and cfg.useManipulation
           and action == shootEnum then
            if isLobby() or not inMatch() then
                return oldFireServerRagebot(self, oid, action, camdata, ...)
            end
            local target = state.target
            if hasValidTarget() and not isKatana(target) then
                local tc   = target.Character
                local tr   = getRoot(tc)
                local head = tc and (tc:FindFirstChild("Head") or tr)
                if tr and head then
                    local shootPos = isRiotShield(target)
                        and (tr.Position - tr.CFrame.LookVector * (cfg.behindDist or 4))
                        or  (tr.Position - tr.CFrame.LookVector * 2.5 + Vector3.new(0, 1.5, 0))
                    if not isSafePos(shootPos, target) then
                        enterVoidState()
                        return oldFireServerRagebot(self, oid, action, camdata, ...)
                    end
                    local shootCF = CFrame.new(shootPos, head.Position)
                    state.voidExposed  = true
                    state.voidTargetCF = shootCF
                    setVoidCsync(shootCF, Vector3.zero, Vector3.zero)
                    task.wait(0.02)
                    local newData = buildCameraData(shootPos, head) or camdata
                    task.spawn(function() task.wait(0.05); enterVoidState() end)
                    return oldFireServerRagebot(self, oid, action, newData, ...)
                end
            end
        end
        return oldFireServerRagebot(self, oid, action, camdata, ...)
    end))
end
local function startVoidLoop(myGen)
    if state.voidThread then return end
    enableVoidCsync()
    local vt
    vt = task.spawn(function()
        while state.active and cfg.on and rbGen == myGen and not state.suspended do
            if isRagebotSettling() then
                state.voidTargetCF = nil; state.voidExposed = false; clearCsync()
                task.wait(0.03); continue
            end
            if not inMatch() or not hasValidTarget() or isKatana(state.target) then
                enterVoidState(); task.wait(0.1); continue
            end
            enterVoidState()
            if cfg.voidHideTime > 0 then task.wait(cfg.voidHideTime) end
            if not state.active or not cfg.on or rbGen ~= myGen or state.suspended or not inMatch() then break end
            local target = state.target
            if hasValidTarget() and not isKatana(target) then
                local tc   = target.Character
                local tr   = getRoot(tc)
                local head = tc and (tc:FindFirstChild("Head") or tr)
                if tr and head then
                    local shootPos = isRiotShield(target)
                        and (tr.Position - tr.CFrame.LookVector * (cfg.behindDist or 4))
                        or  (tr.Position - tr.CFrame.LookVector * 2.5 + Vector3.new(0, 1.5, 0))
                    if not isSafePos(shootPos, target) then enterVoidState(); task.wait(0.1); continue end
                    local shootCF  = CFrame.new(shootPos, head.Position)
                    state.voidExposed  = true
                    state.voidTargetCF = shootCF
                    setVoidCsync(shootCF, Vector3.zero, Vector3.zero)
                    if cfg.voidShootTime > 0 then task.wait(cfg.voidShootTime) end
                    if hasValidTarget() and not isKatana(target) then doFire(head) end
                    task.wait(0.05)
                    enterVoidState()
                end
            end
        end
        if state.voidThread == vt then state.voidThread = nil end
        if rbGen == myGen and not state.suspended and state.voidThread == nil then disableVoidCsync() end
    end)
    state.voidThread = vt
end
local function startAmmoLoop()
    if state.ammoThread then return end
    state.ammoThread = task.spawn(function()
        while state.active do
            if isShootingRange() then task.wait(0.1); continue end
            if not handleAmmo() and not cfg.hyper then
                local tc   = state.target and state.target.Character
                local head = tc and (tc:FindFirstChild("Head") or getRoot(tc))
                if head then
                    if cfg.shootDelay > 0 then task.wait(cfg.shootDelay) end
                    doFire(head)
                end
            end
            task.wait(math.max(0.01, cfg.acSpd))
        end
        state.ammoThread = nil
    end)
end

local charConn
local function stopRagebot()
    rbGen += 1
    cfg.on       = false
    state.active = false
    if state.conn       then state.conn:Disconnect();       state.conn       = nil end
    if state.noclipConn then state.noclipConn:Disconnect(); state.noclipConn = nil end
    if charConn         then charConn:Disconnect();         charConn         = nil end
    state.target = nil; state.voidExposed = false
    state.nextTeleportAt = 0; state.ammoActionAt = 0; state.hideOrbitUntil = 0
    state.randPos = nil; state.randT = 0; state.lastFakePos = nil
    rbInMatchT = 0; rbInMatch = false
    stopCsync(); disableVoidCsync()
    local char = LocalPlayer.Character
    if char then
        for _, p in char:GetDescendants() do
            if p:IsA("BasePart") then pcall(function() p.CanCollide = true end) end
        end
    end
    if cfg.sendNotification then
        Library:Notify("Ragebot stopped", 2)
    end
    print("[Ragebot] stopped")
end
local function startRagebot()
    if state.active then stopRagebot() end
    util        = safeRequire("Modules.Utility")
    enums       = safeRequire("Modules.EnumLibrary")
    fighterCtrl = safeRequire("PlayerScripts.Controllers.FighterController")
    local remotes = ReplicatedStorage:FindFirstChild("Remotes")
    local repl    = remotes and remotes:FindFirstChild("Replication")
    local fighter = repl   and repl:FindFirstChild("Fighter")
    useItemRemote = fighter and fighter:FindFirstChild("UseItem")
    if not (util and enums and fighterCtrl and useItemRemote) then
        warn("[Ragebot] missing required modules — check build paths")
        Library:Notify("Missing modules — check build paths", 4)
        return
    end
    cfg.on       = true
    state.active = true
    state.settleUntil = 0
    state.suspended   = isShootingRange()
    rbGen += 1
    local myGen = rbGen
    installRagebotHook()
    startAmmoLoop()
    if not state.suspended then
        enableNoclip()
        if cfg.mode == "Void" then
            startVoidLoop(myGen)
        elseif cfg.mode == "Orbit" then
            enableVoidCsync()
        else
            startCsync()
        end
    end
    state.conn = RunService.Stepped:Connect(function(_, dt)
        if not state.active or not cfg.on then
            if state.conn then state.conn:Disconnect(); state.conn = nil end
            return
        end
        if isShootingRange() then
            if not state.suspended then
                state.suspended = true; state.target = nil
                state.voidTargetCF = nil; state.voidExposed = false
                if state.noclipConn then state.noclipConn:Disconnect(); state.noclipConn = nil end
                stopCsync(); disableVoidCsync()
            end
            return
        end
        if state.suspended then
            state.suspended = false
            enableNoclip()
            if cfg.mode == "Void" then startVoidLoop(myGen)
            elseif cfg.mode == "Orbit" then enableVoidCsync()
            else startCsync() end
        end
        local root = getRoot(LocalPlayer.Character)
        if not root then return end
        if isRagebotSettling() then
            state.voidTargetCF = nil; state.voidExposed = false
            clearCsync(); return
        end
        if not inMatch() then
            clearCsync(); state.target = nil
            if cfg.mode == "Orbit" then enterVoidState() end
            return
        end
        local now = tick()
        if state.target and playerIsDead(state.target) then state.target = nil end
        if state.target and isInvincible(state.target) then
            clearCsync()
            if cfg.mode == "Orbit" then enterVoidState() end
            return
        end
        if now - rbTgtT >= 0.05 and (cfg.autoSwitch or not state.target) then
            rbTgtT = now
            local t = getBestTarget()
            if t then state.target = t end
        end
        if not state.target then
            clearCsync()
            if cfg.mode == "Orbit" then enterVoidState() end
            return
        end
        local tc   = state.target.Character
        local tr   = getRoot(tc)
        local head = tc and (tc:FindFirstChild("Head") or tr)
        if not tc or not tr or not head then state.target = nil; return end
        if isNearOtherMatch(tr.Position, state.target) then
            state.target = nil; state.randPos = nil
            if cfg.mode == "Orbit" or cfg.mode == "Void" then enterVoidState() else clearCsync() end
            return
        end
        applyWeaponProfile()
        if cfg.mode == "Void" then return end
        if cfg.mode == "Orbit" and (now < (state.hideOrbitUntil or 0) or handleAmmo()) then
            state.voidTargetCF = nil; state.voidExposed = false; enterVoidState(); return
        end
        local isShield      = isRiotShield(state.target)
        local isUnderground = cfg.mode == "Underground"
        local radius = math.clamp(cfg.orbitDist   or 3, 1.25, 5)
        local height = math.clamp(cfg.orbitHeight or 2, -2, 6)
        local targetPos
        if isShield then
            targetPos = tr.Position - tr.CFrame.LookVector * (cfg.behindDist or 3)
        elseif isUnderground then
            targetPos = undergroundPos(head, tr)
        elseif cfg.mode == "Teleport" then
            if cfg.randomMovement then
                if not state.randPos or (now - (state.randT or 0)) >= (cfg.randomRefresh or 0.08) then
                    state.randT   = now
                    state.randPos = pickOffset(tr, head) + rndDir() * (math.random() * 1.05) + Vector3.new(0, rnd() * 0.7, 0)
                end
                targetPos = state.randPos
            else
                targetPos = pickOffset(tr, head)
            end
        elseif cfg.mode == "Orbit" then
            state.orbitAngle = (state.orbitAngle or 0) + dt * math.max(1, (cfg.strafeSpeed or 5) * 1.5)
            targetPos = head.Position + Vector3.new(math.cos(state.orbitAngle) * radius, height, math.sin(state.orbitAngle) * radius)
        else
            targetPos = undergroundPos(head, tr)
        end
        if not isSafePos(targetPos, state.target) then
            state.randPos = nil
            if cfg.mode == "Orbit" then enterVoidState() else clearCsync() end
            return
        end
        local faceCF = CFrame.new(targetPos, head.Position)
        if cfg.antiAim then
            state.aaPhase = (state.aaPhase or 0) + dt * 20
            faceCF = CFrame.new(targetPos, head.Position) * CFrame.Angles(0, math.rad(math.sin(state.aaPhase) * 70), 0)
        end
        if cfg.mode == "Orbit" then
            state.voidExposed  = true
            state.voidTargetCF = faceCF
            setCsync(faceCF, targetPos, dt)
            if cfg.hyper then doFire(head) end
        else
            setCsync(faceCF, targetPos, dt)
            if cfg.hyper then
                doFire(head)
            elseif cfg.mode == "Teleport" and now >= (state.nextTeleportAt or 0) then
                state.nextTeleportAt = now + math.max(0.01, cfg.teleportDelay or 0.04)
                doFire(head)
            end
        end
    end)
    charConn = LocalPlayer.CharacterAdded:Connect(function()
        stopCsync(); disableVoidCsync()
        state.target = nil; clearCsync()
        state.csyncLocalCF = nil; state.csyncLocalLV = nil
        state.csyncLocalAV = nil; state.csyncWroteFake = false
        state.voidExposed = false; state.hideOrbitUntil = 0
        if state.active then
            task.wait(0.5)
            if state.active then
                if cfg.mode == "Void" then startVoidLoop(myGen)
                elseif cfg.mode == "Orbit" then enableVoidCsync()
                else startCsync() end
            end
        end
    end)
    if cfg.sendNotification then
        Library:Notify("Ragebot started — " .. cfg.mode, 2)
    end
    print("[Ragebot] started — mode:", cfg.mode, "| target:", cfg.targetMode)
end

-- ═══════════════════════════════════════════════════════════════
-- OBSIDIAN UI BUILD
-- ═══════════════════════════════════════════════════════════════

-- ── Tab: Ragebot ─────────────────────────────────────────────
local RBLeft  = Tabs.Ragebot:AddGroupbox({ Side = "Left",  Name = "Core" })
local RBRight = Tabs.Ragebot:AddGroupbox({ Side = "Right", Name = "Settings" })

RBLeft:AddToggle("RagebotOn", {
    Text    = "Enable Ragebot",
    Default = false,
    Tooltip = "Master on/off (P key also toggles)",
    Callback = function(state_val)
        cfg.on = state_val
        if state_val then startRagebot() else stopRagebot() end
    end,
})

RBLeft:AddDropdown("TargetMode", {
    Text    = "Target Mode",
    Default = "Closest",
    Values  = { "Closest", "Lowest Health" },
    Callback = function(val) cfg.targetMode = val end,
})

RBLeft:AddToggle("AutoSwitch", {
    Text     = "Auto Switch Target",
    Default  = true,
    Callback = function(v) cfg.autoSwitch = v end,
})

RBLeft:AddToggle("AutoPriority", {
    Text     = "Auto Priority",
    Default  = true,
    Callback = function(v) cfg.autoPriority = v end,
})

RBLeft:AddToggle("PriorityAttackers", {
    Text     = "Priority Attackers",
    Default  = true,
    Callback = function(v) cfg.priorityAttackers = v end,
})

RBLeft:AddToggle("PriorityVoided", {
    Text     = "Priority Voided",
    Default  = true,
    Callback = function(v) cfg.priorityVoided = v end,
})

RBLeft:AddInput("PrioritizedPlayer", {
    Text        = "Prioritize Player",
    Default     = "",
    Placeholder = "exact username or blank",
    Callback    = function(v)
        cfg.prioritizedPlayer = (v and v ~= "") and v or nil
    end,
})

RBRight:AddToggle("UseManipulation", {
    Text     = "Camera Manipulation",
    Default  = true,
    Tooltip  = "Encode fake camera data on shots",
    Callback = function(v) cfg.useManipulation = v end,
})

RBRight:AddToggle("VoidSpam", {
    Text     = "Void Spam",
    Default  = true,
    Tooltip  = "Randomise position while hidden",
    Callback = function(v) cfg.voidSpam = v end,
})

RBRight:AddSlider("ShootAttempts", {
    Text    = "Shoot Attempts",
    Default = 2,
    Min     = 1,
    Max     = 6,
    Rounding = 0,
    Callback = function(v) cfg.shootAttempts = v end,
})

RBRight:AddSlider("ShootDelay", {
    Text     = "Shoot Delay (s)",
    Default  = 0,
    Min      = 0,
    Max      = 0.5,
    Rounding = 3,
    Callback = function(v) cfg.shootDelay = v end,
})

RBRight:AddSlider("VoidHideTime", {
    Text     = "Void Hide Time (s)",
    Default  = 0.25,
    Min      = 0,
    Max      = 1,
    Rounding = 2,
    Callback = function(v) cfg.voidHideTime = v end,
})

RBRight:AddSlider("VoidShootTime", {
    Text     = "Void Shoot Window (s)",
    Default  = 0.03,
    Min      = 0.01,
    Max      = 0.2,
    Rounding = 3,
    Callback = function(v) cfg.voidShootTime = v end,
})

RBRight:AddSlider("AcSpd", {
    Text     = "Ammo Poll Interval (s)",
    Default  = 0.05,
    Min      = 0.01,
    Max      = 0.5,
    Rounding = 2,
    Callback = function(v) cfg.acSpd = v end,
})

RBRight:AddToggle("SendNotification", {
    Text     = "Notifications",
    Default  = false,
    Callback = function(v) cfg.sendNotification = v end,
})

-- ── Tab: Movement ─────────────────────────────────────────────
local MVLeft  = Tabs.Movement:AddGroupbox({ Side = "Left",  Name = "Mode" })
local MVRight = Tabs.Movement:AddGroupbox({ Side = "Right", Name = "Direction Flags" })

MVLeft:AddDropdown("MoveMode", {
    Text    = "Movement Mode",
    Default = "Orbit",
    Values  = { "Orbit", "Teleport", "Underground", "Void" },
    Callback = function(val) cfg.mode = val end,
})

MVLeft:AddToggle("Hyper", {
    Text     = "Hyper Fire",
    Default  = true,
    Callback = function(v) cfg.hyper = v end,
})

MVLeft:AddToggle("AntiAim", {
    Text     = "Anti-Aim",
    Default  = false,
    Callback = function(v) cfg.antiAim = v end,
})

MVLeft:AddToggle("RandomMovement", {
    Text     = "Random Movement",
    Default  = false,
    Callback = function(v) cfg.randomMovement = v end,
})

MVLeft:AddSlider("OrbitDist", {
    Text     = "Orbit Distance",
    Default  = 3.2,
    Min      = 1.25,
    Max      = 8,
    Rounding = 1,
    Callback = function(v) cfg.orbitDist = v end,
})

MVLeft:AddSlider("OrbitHeight", {
    Text     = "Orbit Height",
    Default  = 2.2,
    Min      = -2,
    Max      = 6,
    Rounding = 1,
    Callback = function(v) cfg.orbitHeight = v end,
})

MVLeft:AddSlider("StrafeSpeed", {
    Text     = "Strafe Speed",
    Default  = 6,
    Min      = 1,
    Max      = 20,
    Rounding = 1,
    Callback = function(v) cfg.strafeSpeed = v end,
})

MVLeft:AddSlider("TeleportDelay", {
    Text     = "Teleport Delay (s)",
    Default  = 0.035,
    Min      = 0.01,
    Max      = 0.2,
    Rounding = 3,
    Callback = function(v) cfg.teleportDelay = v end,
})

MVLeft:AddSlider("BehindDist", {
    Text     = "Behind Distance",
    Default  = 3.5,
    Min      = 1,
    Max      = 8,
    Rounding = 1,
    Callback = function(v) cfg.behindDist = v end,
})

MVLeft:AddSlider("UndergroundDepth", {
    Text     = "Underground Depth",
    Default  = 6,
    Min      = 3,
    Max      = 12,
    Rounding = 1,
    Callback = function(v) cfg.undergroundDepth = v end,
})

MVLeft:AddSlider("RandomRefresh", {
    Text     = "Random Refresh (s)",
    Default  = 0.08,
    Min      = 0.02,
    Max      = 0.5,
    Rounding = 2,
    Callback = function(v) cfg.randomRefresh = v end,
})

MVLeft:AddSlider("AvoidDistance", {
    Text     = "Match Avoid Distance",
    Default  = 1000,
    Min      = 0,
    Max      = 5000,
    Rounding = 0,
    Callback = function(v) cfg.otherMatchAvoidDistance = v end,
})

MVRight:AddToggle("DirBack", {
    Text     = "Back",
    Default  = true,
    Callback = function(v) cfg.dirBack = v end,
})
MVRight:AddToggle("DirFront", {
    Text     = "Front",
    Default  = false,
    Callback = function(v) cfg.dirFront = v end,
})
MVRight:AddToggle("DirLeft", {
    Text     = "Left",
    Default  = true,
    Callback = function(v) cfg.dirLeft = v end,
})
MVRight:AddToggle("DirRight", {
    Text     = "Right",
    Default  = true,
    Callback = function(v) cfg.dirRight = v end,
})
MVRight:AddToggle("DirUp", {
    Text     = "Up",
    Default  = true,
    Callback = function(v) cfg.dirUp = v end,
})
MVRight:AddToggle("DirDown", {
    Text     = "Down",
    Default  = false,
    Callback = function(v) cfg.dirDown = v end,
})

-- ── Tab: Weapons ──────────────────────────────────────────────
local WPLeft  = Tabs.Weapons:AddGroupbox({ Side = "Left",  Name = "Weapon Profile" })
local WPRight = Tabs.Weapons:AddGroupbox({ Side = "Right", Name = "Slots" })

WPLeft:AddDropdown("PreferredWeapon", {
    Text    = "Preferred Weapon",
    Default = "primary",
    Values  = { "primary", "secondary", "melee" },
    Callback = function(v) cfg.preferredWeapon = v end,
})

WPLeft:AddToggle("WeaponSpecialize", {
    Text     = "Weapon Specialization",
    Default  = true,
    Tooltip  = "Auto-tune movement mode per weapon class",
    Callback = function(v) cfg.weaponSpecialize = v end,
})

WPLeft:AddToggle("AutoEquipPreferred", {
    Text     = "Auto Equip Preferred",
    Default  = true,
    Callback = function(v) cfg.autoEquipPreferred = v end,
})

WPLeft:AddToggle("AutoSwapSecondary", {
    Text     = "Auto Swap to Secondary (empty)",
    Default  = true,
    Callback = function(v) cfg.autoSwapSecondary = v end,
})

WPLeft:AddToggle("AutoReloadPrimary", {
    Text     = "Auto Reload Primary",
    Default  = true,
    Callback = function(v) cfg.autoReloadPrimary = v end,
})

WPRight:AddSlider("PrimarySlot", {
    Text     = "Primary Slot",
    Default  = 1,
    Min      = 1,
    Max      = 4,
    Rounding = 0,
    Callback = function(v) cfg.primarySlot = v end,
})

WPRight:AddSlider("SecondarySlot", {
    Text     = "Secondary Slot",
    Default  = 2,
    Min      = 1,
    Max      = 4,
    Rounding = 0,
    Callback = function(v) cfg.secondarySlot = v end,
})

WPRight:AddSlider("MeleeSlot", {
    Text     = "Melee Slot",
    Default  = 3,
    Min      = 1,
    Max      = 4,
    Rounding = 0,
    Callback = function(v) cfg.meleeSlot = v end,
})

-- ── Tab: Misc ─────────────────────────────────────────────────
local MiscLeft = Tabs.Misc:AddGroupbox({ Side = "Left", Name = "Keybind" })

MiscLeft:AddKeybind("ToggleKeybind", {
    Text    = "Toggle Ragebot",
    Default = "P",
    Callback = function()
        local t = Toggles.RagebotOn
        t:SetValue(not t.Value)
    end,
})

MiscLeft:AddLabel({ Text = "Confirm all build paths in PATH table match your game build." })

-- ── Tab: UI Config ────────────────────────────────────────────
local UILeft  = Tabs.UIConfig:AddGroupbox({ Side = "Left",  Name = "Theme" })
local UIRight = Tabs.UIConfig:AddGroupbox({ Side = "Right", Name = "Save" })

ThemeManager:SetLibrary(Library)
SaveManager:SetLibrary(Library)
SaveManager:IgnoreThemeSettings()
SaveManager:SetFolder("Harion")

ThemeManager:ApplyToGroupbox(UILeft)
SaveManager:ApplyToGroupbox(UIRight)

-- ── Finalize ─────────────────────────────────────────────────
SaveManager:LoadAutoloadConfig()
