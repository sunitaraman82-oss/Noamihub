-- ============================================================
--  Harion Ragebot Module
--  Drop this inside the enhancement.lua run() queue,
--  after Combat catalog is defined.
--  Compatible: PC + Mobile (no keyboard-only paths)
-- ============================================================

run(function()
    -- ── lazy refs ────────────────────────────────────────────
    local rs         = cloneref(game:GetService("ReplicatedStorage"))
    local ps         = cloneref(game:GetService("Players"))
    local RunSvc     = cloneref(game:GetService("RunService"))
    local VIM        = cloneref(game:GetService("VirtualInputManager"))
    local lplr       = ps.LocalPlayer

    -- ── config (live-updated by UI callbacks) ────────────────
    local cfg = {
        -- targeting
        targetMode              = "Closest",   -- "Closest" | "Lowest Health"
        autoSwitch              = true,
        autoPriority            = true,
        priorityAttackers       = true,
        priorityVoided          = true,
        prioritizedPlayer       = nil,
        otherMatchAvoidDistance = 1000,
        -- fire
        useManipulation         = true,
        shootAttempts           = 2,
        shootDelay              = 0,
        acSpd                   = 0.05,
        -- void
        voidSpam                = true,
        voidHideTime            = 0.25,
        voidShootTime           = 0.03,
        -- movement
        mode                    = "Orbit",     -- Orbit|Teleport|Underground|Void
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
        -- weapons
        preferredWeapon         = "primary",
        weaponSpecialize        = true,
        autoEquipPreferred      = true,
        autoSwapSecondary       = true,
        autoReloadPrimary       = true,
        primarySlot             = 1,
        secondarySlot           = 2,
        meleeSlot               = 3,
        settleUntil             = 0,
    }

    local slotKey = {
        [1] = Enum.KeyCode.One,
        [2] = Enum.KeyCode.Two,
        [3] = Enum.KeyCode.Three,
        [4] = Enum.KeyCode.Four,
    }

    -- ── state ────────────────────────────────────────────────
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
        nextTeleportAt     = 0,
        ammoActionAt       = 0,
        hideOrbitUntil     = 0,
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

    local rbGen     = 0
    local rbDuelMod = nil
    local rbInMatch, rbInMatchT = false, 0
    local rbTgtT    = 0

    local util, enums, useItemRemote, fighterCtrl
    local rbHookInstalled      = false
    local oldFireServerRagebot = nil

    -- ── helpers ──────────────────────────────────────────────
    local function getRoot(char)
        return char and char:FindFirstChild("HumanoidRootPart")
    end

    local function getFighter()
        if not fighterCtrl then return nil end
        if fighterCtrl.LocalFighter then return fighterCtrl.LocalFighter end
        if fighterCtrl.GetFighter then
            local ok, f = pcall(fighterCtrl.GetFighter, fighterCtrl, lplr)
            if ok then return f end
        end
    end

    local function pressKey(kc)
        VIM:SendKeyEvent(true,  kc, false, game)
        task.wait(0.03)
        VIM:SendKeyEvent(false, kc, false, game)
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

    local function isKatana(plr)
        return scanWeapon(plr):find("katana", 1, true) ~= nil
    end

    local function isRiotShield(plr)
        local w = scanWeapon(plr)
        return w:find("riot",1,true) ~= nil or w:find("shield",1,true) ~= nil
    end

    local function IsValidMatch(plr)
        return plr:GetAttribute("EnvironmentID") == lplr:GetAttribute("EnvironmentID")
    end

    local function isNearOtherMatch(pos, ignore)
        local dist = cfg.otherMatchAvoidDistance or 1000
        if typeof(pos) ~= "Vector3" or dist <= 0 then return false end
        for _, plr in ps:GetPlayers() do
            if plr ~= lplr and plr ~= ignore and not IsValidMatch(plr) then
                local r = getRoot(plr.Character)
                if r and (r.Position - pos).Magnitude <= dist then return true end
            end
        end
        return false
    end

    local function isSafePos(pos, target)
        return not isNearOtherMatch(pos, target)
    end

    local function shouldSkip(plr)
        if plr == lplr or playerIsDead(plr) then return true end
        if not IsValidMatch(plr) then return true end
        if isInvincible(plr) then return true end
        local root = getRoot(plr.Character)
        if root and isNearOtherMatch(root.Position, plr) then return true end
        return root and root:FindFirstChild("TeammateLabel") ~= nil
    end

    local function getBestTarget()
        local root = getRoot(lplr.Character)
        if not root then return nil end
        if cfg.prioritizedPlayer then
            local pp = ps:FindFirstChild(cfg.prioritizedPlayer)
            if pp and not shouldSkip(pp) then return pp end
        end
        local best, bestV = nil, math.huge
        local useHP = cfg.targetMode == "Lowest Health"
        for _, plr in ps:GetPlayers() do
            if not shouldSkip(plr) then
                local char = plr.Character
                local tr   = getRoot(char)
                local hum  = char and char:FindFirstChildOfClass("Humanoid")
                local val  = useHP and hum.Health or (tr.Position - root.Position).Magnitude
                if cfg.autoPriority then
                    if cfg.priorityVoided    and tr.Position.Magnitude > 1e6 then val -= 2e9 end
                    if cfg.priorityAttackers and scanWeapon(plr) ~= ""        then val -= 1e9 end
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
        local pg = lplr:FindFirstChild("PlayerGui")
        local mg = pg and pg:FindFirstChild("MainGui")
        local mf = mg and mg:FindFirstChild("MainFrame")
        local lb = mf and mf:FindFirstChild("Lobby")
        local cr = lb and lb:FindFirstChild("Currency")
        return cr and cr.Visible == true
    end

    local shootingRangeCache, shootingRangeChecked2 = false, 0
    local function isShootingRangeRB()
        -- re-use mainapi's cached version if available
        if isShootingRange then return isShootingRange() end
        local now = os.clock()
        if now - shootingRangeChecked2 < 0.5 then return shootingRangeCache end
        shootingRangeChecked2 = now
        local function matches(v)
            if v == nil then return false end
            local t = tostring(v):lower():gsub("[%s_%-]","")
            return t:find("shootingrange",1,true) ~= nil or t:find("firingrange",1,true) ~= nil
        end
        for _, obj in ipairs({workspace, lplr}) do
            for _, attr in ipairs({"Map","MapName","Mode","GameMode","Arena","Environment","EnvironmentName","ShootingRange"}) do
                local val = obj:GetAttribute(attr)
                if (val == true and attr == "ShootingRange") or matches(val) then
                    shootingRangeCache = true; return true
                end
            end
        end
        shootingRangeCache = false; return false
    end

    local function getDuel()
        if not rbDuelMod then
            local ps2 = lplr:FindFirstChild("PlayerScripts")
            local ct  = ps2 and ps2:FindFirstChild("Controllers")
            local dc  = ct  and ct:FindFirstChild("DuelController")
            if dc then
                local ok, m = pcall(require, dc)
                if ok then rbDuelMod = m end
            end
        end
        if rbDuelMod and rbDuelMod.GetDuel then
            local ok, d = pcall(rbDuelMod.GetDuel, rbDuelMod, lplr)
            if ok then return d end
        end
    end

    local function isValidMatch()
        if isLobby() or isShootingRangeRB() then return false end
        local char = lplr.Character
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

    -- ── camera data ──────────────────────────────────────────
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

    -- ── fire ─────────────────────────────────────────────────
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

    -- ── csync ────────────────────────────────────────────────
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
        state.csyncHbConn = RunSvc.Heartbeat:Connect(function()
            local root = getRoot(lplr.Character)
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
        RunSvc:BindToRenderStep("RB_Csync", Enum.RenderPriority.Camera.Value - 1, function()
            local root = getRoot(lplr.Character)
            if not root or not state.csyncLocalCF then return end
            if state.csyncWroteFake then
                restoreLocalRoot(root)
                state.csyncWroteFake = false
            end
        end)
    end

    local function stopCsync()
        if state.csyncHbConn then state.csyncHbConn:Disconnect(); state.csyncHbConn = nil end
        pcall(RunSvc.UnbindFromRenderStep, RunSvc, "RB_Csync")
        restoreLocalRoot(getRoot(lplr.Character))
        clearCsync()
        state.csyncLocalCF = nil; state.csyncLocalLV = nil
        state.csyncLocalAV = nil; state.csyncWroteFake = false
    end

    -- ── void csync ───────────────────────────────────────────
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
        state.voidTargetCF = nil; state.voidExposed = false
        if not state.active or not Ragebot.Enabled then clearCsync(); return end
        if cfg.voidSpam then setVoidCsync(voidRandCF()) else clearCsync() end
    end

    local function enableVoidCsync()
        if state.voidHbConn then return end
        startCsync()
        state.voidHbConn = RunSvc.Heartbeat:Connect(function()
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

    -- ── noclip ───────────────────────────────────────────────
    local function enableNoclip()
        if state.noclipConn then return end
        state.noclipConn = RunSvc.Stepped:Connect(function()
            local char = lplr.Character
            if not char then return end
            for _, p in char:GetDescendants() do
                if p:IsA("BasePart") then p.CanCollide = false end
            end
        end)
    end

    -- ── ammo / weapon management ─────────────────────────────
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

    -- ── position helpers ─────────────────────────────────────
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

    -- ── void hook ────────────────────────────────────────────
    local function installRagebotHook()
        if rbHookInstalled or not hookfunction then return end
        if not useItemRemote or not enums then return end
        rbHookInstalled = true
        local shootEnum = enums:ToEnum("StartShooting")
        oldFireServerRagebot = hookfunction(useItemRemote.FireServer, newcclosure(function(self, oid, action, camdata, ...)
            if state.active and Ragebot.Enabled and cfg.mode == "Void" and cfg.useManipulation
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
            while state.active and Ragebot.Enabled and rbGen == myGen and not state.suspended do
                if isRagebotSettling() then
                    state.voidTargetCF = nil; state.voidExposed = false; clearCsync()
                    task.wait(0.03); continue
                end
                if not inMatch() or not hasValidTarget() or isKatana(state.target) then
                    enterVoidState(); task.wait(0.1); continue
                end
                enterVoidState()
                if cfg.voidHideTime > 0 then task.wait(cfg.voidHideTime) end
                if not state.active or not Ragebot.Enabled or rbGen ~= myGen or state.suspended or not inMatch() then break end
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
                if isShootingRangeRB() then task.wait(0.1); continue end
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

    -- ── start / stop ─────────────────────────────────────────
    local charConn

    local function stopRagebot()
        rbGen += 1
        state.active = false
        if state.conn       then state.conn:Disconnect();       state.conn       = nil end
        if state.noclipConn then state.noclipConn:Disconnect(); state.noclipConn = nil end
        if charConn         then charConn:Disconnect();         charConn         = nil end
        state.target = nil; state.voidExposed = false
        state.nextTeleportAt = 0; state.ammoActionAt = 0; state.hideOrbitUntil = 0
        state.randPos = nil; state.randT = 0; state.lastFakePos = nil
        rbInMatchT = 0; rbInMatch = false
        stopCsync(); disableVoidCsync()
        local char = lplr.Character
        if char then
            for _, p in char:GetDescendants() do
                if p:IsA("BasePart") then pcall(function() p.CanCollide = true end) end
            end
        end
        setRagebotStatus(false, nil, false)
        print("[Ragebot] stopped")
    end

    local function startRagebot()
        if state.active then stopRagebot() end

        util        = safeRequire and safeRequire("Modules.Utility")
                   or pcall(function() return require(rs.Modules.Utility) end) and require(rs.Modules.Utility)
        enums       = safeRequire and safeRequire("Modules.EnumLibrary")
                   or pcall(function() return require(rs.Modules.EnumLibrary) end) and require(rs.Modules.EnumLibrary)
        fighterCtrl = safeRequire and safeRequire("PlayerScripts.Controllers.FighterController")

        -- fallback if safeRequire unavailable
        if not util then
            local ok, v = pcall(require, rs.Modules.Utility); if ok then util = v end
        end
        if not enums then
            local ok, v = pcall(require, rs.Modules.EnumLibrary); if ok then enums = v end
        end
        if not fighterCtrl then
            local ps2 = lplr:FindFirstChild("PlayerScripts")
            local ct  = ps2 and ps2:FindFirstChild("Controllers")
            local fc  = ct  and ct:FindFirstChild("FighterController")
            if fc then local ok, v = pcall(require, fc); if ok then fighterCtrl = v end end
        end

        local remotes = rs:FindFirstChild("Remotes")
        local repl    = remotes and remotes:FindFirstChild("Replication")
        local fighter = repl   and repl:FindFirstChild("Fighter")
        useItemRemote = fighter and fighter:FindFirstChild("UseItem")

        if not (util and enums and fighterCtrl and useItemRemote) then
            warn("[Ragebot] missing required modules — check build paths")
            mainapi:SafeNotify({ Text = "Ragebot: missing modules", Duration = 3 })
            return
        end

        state.active      = true
        state.settleUntil = 0
        state.suspended   = isShootingRangeRB()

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

        state.conn = RunSvc.Stepped:Connect(function(_, dt)
            if not state.active or not Ragebot.Enabled then
                if state.conn then state.conn:Disconnect(); state.conn = nil end
                return
            end

            -- shooting range suspend
            if isShootingRangeRB() then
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

            local root = getRoot(lplr.Character)
            if not root then return end
            if isRagebotSettling() then
                state.voidTargetCF = nil; state.voidExposed = false; clearCsync(); return
            end
            if not inMatch() then
                clearCsync(); state.target = nil
                if cfg.mode == "Orbit" then enterVoidState() end
                setRagebotStatus(true, nil, true)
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
                setRagebotStatus(true, nil, true)
                return
            end

            setRagebotStatus(true, state.target, false)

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

            local radius = math.clamp(cfg.orbitDist   or 3, 1.25, 5)
            local height = math.clamp(cfg.orbitHeight or 2, -2, 6)
            local targetPos

            if isRiotShield(state.target) then
                targetPos = tr.Position - tr.CFrame.LookVector * (cfg.behindDist or 3)
            elseif cfg.mode == "Underground" then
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

        charConn = lplr.CharacterAdded:Connect(function()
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

        print("[Ragebot] started — mode:", cfg.mode, "| target:", cfg.targetMode)
    end

    -- ════════════════════════════════════════════════════════
    -- UI
    -- ════════════════════════════════════════════════════════
    Ragebot = Combat:AddModule({
        Name = "Ragebot",
        Function = function(enabled)
            if enabled then startRagebot() else stopRagebot() end
        end,
        ExtraText = function()
            return state.target and (" → " .. state.target.Name) or ""
        end,
    })

    -- ── Core ─────────────────────────────────────────────────
    Ragebot:AddDropdown({
        Name = "mode",
        Text = "movement mode",
        List = { "Orbit", "Teleport", "Underground", "Void" },
        Default = "Orbit",
        Function = function(v) cfg.mode = v end,
    })

    Ragebot:AddDropdown({
        Name = "weapon",
        Text = "preferred weapon",
        List = { "primary", "secondary", "melee" },
        Default = "primary",
        Function = function(v) cfg.preferredWeapon = v end,
    })

    Ragebot:AddDropdown({
        Name = "target mode",
        Text = "target mode",
        List = { "Closest", "Lowest Health" },
        Default = "Closest",
        Function = function(v) cfg.targetMode = v end,
    })

    Ragebot:AddToggle({
        Name = "priority",
        Text = "auto priority",
        Default = true,
        Function = function(v) cfg.autoPriority = v end,
    })

    Ragebot:AddDropdown({
        Name = "priority settings",
        Text = "priority settings",
        List = { "voided players", "attackers" },
        Default = { ["voided players"] = true, ["attackers"] = true },
        Multi = true,
        Function = function(v)
            cfg.priorityVoided    = v["voided players"] == true
            cfg.priorityAttackers = v["attackers"] == true
        end,
    })

    Ragebot:AddToggle({
        Name = "auto switch",
        Text = "auto switch target",
        Default = true,
        Function = function(v) cfg.autoSwitch = v end,
    })

    -- ── Settings ─────────────────────────────────────────────
    Ragebot:AddToggle({
        Name = "void spam",
        Text = "void spam",
        Tab = "settings",
        Default = true,
        Function = function(v) cfg.voidSpam = v end,
    })

    Ragebot:AddToggle({
        Name = "manipulation",
        Text = "camera manipulation",
        Tab = "settings",
        Default = true,
        Function = function(v) cfg.useManipulation = v end,
    })

    Ragebot:AddToggle({
        Name = "hyper",
        Text = "hyper fire",
        Tab = "settings",
        Default = true,
        Function = function(v) cfg.hyper = v end,
    })

    Ragebot:AddToggle({
        Name = "anti aim",
        Text = "anti-aim",
        Tab = "settings",
        Default = false,
        Function = function(v) cfg.antiAim = v end,
    })

    Ragebot:AddToggle({
        Name = "weapon specialize",
        Text = "weapon specialization",
        Tab = "settings",
        Default = true,
        Function = function(v) cfg.weaponSpecialize = v end,
    })

    Ragebot:AddToggle({
        Name = "swap weapons when empty",
        Text = "swap weapons when empty",
        Tab = "settings",
        Default = true,
        Function = function(v) cfg.autoSwapSecondary = v end,
    })

    Ragebot:AddToggle({
        Name = "prefer projectile weapon",
        Text = "prefer projectile weapon",
        Tab = "settings",
        Default = true,
        Function = function(v) cfg.autoReloadPrimary = v end,
    })

    -- ── Sliders ──────────────────────────────────────────────
    Ragebot:AddSlider({
        Name = "shoot attempts",
        Tab = "settings",
        Min = 1, Max = 6, Default = 2, Decimal = 1,
        Function = function(v) cfg.shootAttempts = v end,
    })

    Ragebot:AddSlider({
        Name = "void spam attack",
        Tab = "settings",
        Min = 1, Max = 100, Default = 3, Decimal = 100,
        Function = function(v) cfg.voidShootTime = v end,
    })

    Ragebot:AddSlider({
        Name = "void spam hide",
        Tab = "settings",
        Min = 1, Max = 100, Default = 25, Decimal = 100,
        Function = function(v) cfg.voidHideTime = v end,
    })

    Ragebot:AddSlider({
        Name = "orbit distance",
        Tab = "settings",
        Min = 125, Max = 800, Default = 320, Decimal = 100,
        Function = function(v) cfg.orbitDist = v end,
    })

    Ragebot:AddSlider({
        Name = "orbit height",
        Tab = "settings",
        Min = -200, Max = 600, Default = 220, Decimal = 100,
        Function = function(v) cfg.orbitHeight = v end,
    })

    Ragebot:AddSlider({
        Name = "strafe speed",
        Tab = "settings",
        Min = 1, Max = 20, Default = 6, Decimal = 1,
        Function = function(v) cfg.strafeSpeed = v end,
    })

    Ragebot:AddSlider({
        Name = "underground depth",
        Tab = "settings",
        Min = 3, Max = 12, Default = 6, Decimal = 1,
        Function = function(v) cfg.undergroundDepth = v end,
    })

    Ragebot:AddSlider({
        Name = "avoid distance",
        Tab = "settings",
        Min = 0, Max = 5000, Default = 1000, Decimal = 1,
        Function = function(v) cfg.otherMatchAvoidDistance = v end,
    })

    -- ── Priority target input ─────────────────────────────────
    Ragebot:AddInputBox({
        Name = "priority target",
        Tab = "settings",
        Placeholder = "exact username or blank",
        Default = "",
        Function = function(v)
            cfg.prioritizedPlayer = (v and v ~= "") and v or nil
        end,
    })
end)
