-- ragebot.lua
-- Rebuilt from skeptical_readable.lua ragebot subtree.
-- Assumes the same context/dependency injection shape as the original.

------------------------------------------------------------------------
-- Priority selection
------------------------------------------------------------------------

local function ragebot_select_priority_impl(
    duelCache,
    fallbackCallback,
    resolveEnemy,
    prioritySettings,
    localPlayer,
    characters,
    context,
    priorityList,
    ...
)
    local players = duelCache.list
    if not players then
        fallbackCallback(getfenv().priority)
        return
    end

    local selTarget, selFlag, selData, selPos, selDir, selPlayer

    local function consider(player, playerData)
        local t, flag, data, pos, dir = resolveEnemy(player, playerData)
        if not t or flag then return end
        selTarget, selFlag, selData, selPos, selDir, selPlayer = t, flag, data, pos, dir, player
        return true
    end

    if getfenv().ragebot_priority then
        -- voided-player sub-pass
        if prioritySettings and prioritySettings["voided players"] then
            for player, playerData in players do
                if player ~= localPlayer and not playerData._is_ally then
                    local char = characters[player]
                    if char then
                        local root = char.HumanoidRootPart
                        if root and root.Position.Magnitude > 1000000 then
                            context.utility:add_ragebot_priority(player)
                        end
                    end
                end
            end
        end

        -- iterate the priority set first
        for player in priorityList do
            local pd = players[player]
            if pd and consider(player, pd) then break end
        end
    end

    -- fallback: iterate all
    if not selTarget then
        for player, pd in players do
            if consider(player, pd) then break end
        end
    end

    return selTarget, selFlag, selData, selPos, selDir, selPlayer
end

------------------------------------------------------------------------
-- Main initialization
------------------------------------------------------------------------

local function ragebot_initialize(
    context,
    httpService,
    characterWaitTimeout,
    runService,
    localPlayer,
    resolvePath,
    replicatedStorage,
    vec3,          -- Vector3.new
    dep8,          -- zero Vector3 accumulator seed
    dep9,          -- CFrame.new (position)
    dep10,         -- math.random / Random scalar
    dep11,         -- local character controller
    dep12,         -- shield-check fn
    dep13,         -- remote fire fn
    dep14,         -- item enum codec
    dep15,         -- CFrame encoder
    dep16,         -- tick-delta lerp
    dep17,         -- CFrame angles
    dep18,         -- character look-at setter
    dep19,         -- physics network ownership setter
    dep20,         -- physics rep-root setter
    dep21,         -- math.rad
    dep22,         -- target-rejected check
    dep23,         -- blocked-target check
    dep24,         -- priority fallback
    dep25,         -- indicator string resolver
    dep26,         -- indicator draw fn
    dep27,         -- indicator draw arg1
    dep28,         -- newproxy / instance index getter
    dep29,         -- ready-check fn
    ...
)
    -- desync state
    local clientCFrame, clientPos, serverCFrame, hrp, ragebotActive, currentChar

    local function resetState()
        ragebotActive = nil
        clientCFrame  = nil
        clientPos     = nil
        serverCFrame  = nil
    end

    context.desync.get_client = function() return clientCFrame end
    context.desync.get_server = function() return serverCFrame end

    -- bind HRP render step for client-side desync
    local guid = httpService:GenerateGUID()
    local function bindCharacter(char)
        local root = char:WaitForChild("HumanoidRootPart", characterWaitTimeout)
        currentChar = char
        hrp = root
        pcall(runService.UnbindFromRenderStep, runService, guid)
        runService:BindToRenderStep(guid, Enum.RenderPriority.Camera.Value - 1, function()
            if clientCFrame then hrp.CFrame = clientCFrame end
        end)
    end
    local function unbindCharacter(char)
        if char ~= currentChar then return end
        pcall(runService.UnbindFromRenderStep, runService, guid)
        hrp, clientCFrame, serverCFrame, clientPos = nil, nil, nil, nil
    end
    localPlayer.CharacterAdded:Connect(bindCharacter)
    localPlayer.CharacterRemoving:Connect(unbindCharacter)
    if localPlayer.Character then task.spawn(bindCharacter, localPlayer.Character) end

    local function storeTargetPart(part)
        clientCFrame = part
        clientPos    = part.Position
        serverCFrame = nil
    end
    local function storeServerCFrame(cf)
        serverCFrame = cf
    end

    context.utility.is_ragebot = function() return ragebotActive end

    -- toggle/keybind
    local enabled = Toggles.ragebot_enabled.Value
    local keybind = Options.ragebot_keybind
    Toggles.ragebot_enabled:OnChanged(function(v) enabled = v end)
    local function isEnabled()
        if not enabled then return false end
        return keybind:GetState()
    end

    -- duel / attack cache
    local duelCache = context.duel_cache

    -- unit direction table for map-position raycasting
    local unitDirs = {}
    for x = -1, 1, 0.1 do
        for y = -1, 1, 0.1 do
            for z = -1, 1, 0.1 do
                if x ~= 0 or y ~= 0 or z ~= 0 then
                    table.insert(unitDirs, vec3(x, y, z).Unit)
                end
            end
        end
    end

    local function computeMapPositions(matchData)
        local map = matchData.Map
        if not map then return end
        local model = map.Model
        if not model then return end
        local spawns   = model:FindFirstChild("Spawns")
        local barriers = model:FindFirstChild("Barriers")
        if not spawns or not barriers then return end

        local origin = dep8
        local n = 0
        for _, part in spawns:GetDescendants() do
            if part:IsA("BasePart") then
                n += 1
                origin += part.Position
            end
        end
        origin = n > 0 and origin / n or clientPos
        if not origin then return end

        local barrierList = barriers:GetChildren()
        if #barrierList == 0 then return end

        local candidates = {}
        local rp = RaycastParams.new()
        rp.FilterType = Enum.RaycastFilterType.Whitelist
        rp.BruteForceAllSlow = true

        for _, dir in unitDirs do
            local active = table.clone(barrierList)
            rp.FilterDescendantsInstances = active
            local hit = workspace:Raycast(origin, dir * 500, rp)
            while true do
                rp.FilterDescendantsInstances = active
                local castFrom = hit and hit.Position or (origin + dir * 500)
                local next = workspace:Raycast(castFrom, origin - castFrom, rp)
                if next then
                    hit = next
                    table.remove(active, table.find(active, hit.Instance))
                else
                    if hit then table.insert(candidates, hit.Position - dir * 10) end
                    break
                end
            end
        end
        return candidates, origin
    end

    local attackCache = {}
    local selectedAttackResolver

    local function resolveCurrentAttack()
        local duel = duelCache.current
        if not duel then return end
        local rec = attackCache[duel]
        if not rec then
            local pos = computeMapPositions(duel)
            if not pos or #pos == 0 then return end
            attackCache[duel] = { pos, #pos }
            return selectedAttackResolver()
        end
        return dep9(rec[1][dep10(1, rec[2])])
    end

    local constants = require(resolvePath(replicatedStorage, "Modules", "CONSTANTS"))
    if constants.IS_PRIVATE_SERVER or game.PlaceId ~= 17625359962 then
        selectedAttackResolver = function()
            return dep9(Random.new():NextUnitVector() * 2147483647)
        end
    else
        selectedAttackResolver = resolveCurrentAttack
    end

    -- void spam state
    local VOID_DELAY = 0.05
    local voidEnabled, voidHide, voidAttackOffset
    local voidTick = tick()
    local voidFlip = false
    Toggles.ragebot_void_spam:OnChanged(function(v) voidEnabled = v end)
    Options.ragebot_void_spam_hide:OnChanged(function(v) voidHide = v end)
    Options.ragebot_void_spam_attack:OnChanged(function(v) voidAttackOffset = v + VOID_DELAY * 2 end)

    local function advanceVoidWindow()
        if voidEnabled and voidTick < tick() then
            voidFlip = not voidFlip
            if not voidFlip and voidHide then
                voidTick = tick() + voidHide
            end
        end
        return voidFlip
    end

    ------------------------------------------------------------------------
    -- Attack workers
    ------------------------------------------------------------------------

    -- Knife/backstab worker
    local knifeLastTarget, knifeReadyAt = nil, 0
    local KNIFE_INTERVAL = 0.5

    local function backstabTarget(item, targetPart, _, targetEntity, deltaTime, targetName)
        if dep11.EquippedItem ~= item then
            task.spawn(dep11.EquipItem, dep11, item.Data.ItemIndex)
            storeServerCFrame(selectedAttackResolver())
            return "void..."
        end
        if not targetPart then
            storeServerCFrame(selectedAttackResolver())
            return "void..."
        end
        local t = tick()
        if targetPart ~= knifeLastTarget and knifeReadyAt < t then
            knifeLastTarget = targetPart
            knifeReadyAt    = t + KNIFE_INTERVAL
        end
        local pos = targetPart.Position
        local hasShield, side = dep12(targetEntity, "Riot Shield")
        local aimCF
        if hasShield then
            aimCF = dep9(pos) * targetEntity:GetRotationCFrame() * dep9(0, 0, side and 5 or -5)
        else
            aimCF = dep9(pos) + Random.new():NextUnitVector() * 5
        end
        local encoded = dep9(aimCF.Position, pos)
        local attackCF = targetPart.CFrame * dep9(0, 0, 3)

        if knifeReadyAt < t then
            item._heavy_attack_num = item._heavy_attack_num % #item.ViewModel:GetAnimationKeys("HeavyAttack") + 1
            local anim = "HeavyAttack" .. item._heavy_attack_num
            local encPos = {
                ["\0"] = dep15(attackCF),
                ["\1"] = dep15(attackCF + Vector3.one * 0.01),
                ["\2"] = targetPart,
                ["\3"] = dep15(dep9(dep10() * 0.1, dep10() * 0.1, dep10() * 0.1)),
            }
            dep13(Options.ragebot_keybind --[[useItemRemote]], item:Get("ObjectID"), dep14:ToEnum("StartAiming"), { ["\1"] = encPos, ["\2"] = dep14:ToEnum(anim) }, nil)
            knifeReadyAt = t + item.Info.HeavyAttackCooldown * 0.75
            storeServerCFrame(selectedAttackResolver())
            return "backstabbing " .. targetName .. "..."
        end
        if knifeReadyAt < t + dep16(deltaTime, VOID_DELAY) then
            storeServerCFrame(encoded * dep17(0, dep10() / 10, 0))
            dep18(attackCF, true)
            return "backstabbing " .. targetName .. "..."
        end
        storeServerCFrame(selectedAttackResolver())
        return "stabbing " .. targetName .. " in " .. string.format("%.2f", knifeReadyAt - t - VOID_DELAY) .. "... (void)"
    end

    -- Gun fire worker (melee/projectile single-fire)
    local attackTs = tick()
    local reloadTs = tick()

    local function updateTimedVoid()
        storeServerCFrame(selectedAttackResolver())
        attackTs = tick() + VOID_DELAY
    end

    local useItemRemote = cloneref(resolvePath(replicatedStorage, "Remotes", "Replication", "Fighter", "UseItem"))

    local function fireWeapon(item, targetPart, _, targetEntity, _, targetName)
        if dep11.EquippedItem ~= item then
            task.spawn(dep11.EquipItem, dep11, item.Data.ItemIndex)
            updateTimedVoid()
            return "void..."
        end
        if not targetPart then
            updateTimedVoid()
            return "void..."
        end
        if advanceVoidWindow() then
            updateTimedVoid()
            return "void spamming..."
        end
        local t   = tick()
        local pos = targetPart.Position
        local hasShield, side = dep12(targetEntity, "Riot Shield")
        local aimCF
        if hasShield then
            aimCF = dep9(pos) * targetEntity:GetRotationCFrame() * dep9(0, 0, side and 3 or -3)
        else
            aimCF = dep9(pos) + Random.new():NextUnitVector() * 3
        end
        local encoded = dep9(aimCF.Position, pos)
        storeServerCFrame(encoded)
        if t >= attackTs and t >= reloadTs then
            item._attack_num = item._attack_num % #item.ViewModel:GetAnimationKeys("Attack") + 1
            local anim = "Attack" .. item._attack_num
            reloadTs = t + 1 / 60
            local encPos = {
                ["\0"] = dep15(encoded),
                ["\1"] = dep15(encoded + Vector3.one * 0.01),
                ["\2"] = targetPart,
                ["\3"] = dep15(dep9(dep10() * 0.1, dep10() * 0.1, dep10() * 0.1)),
            }
            dep13(useItemRemote, item:Get("ObjectID"), dep14:ToEnum("StartShooting"), { ["\1"] = encPos, ["\2"] = dep14:ToEnum(anim) }, nil)
        end
        return "attacking " .. targetName .. "..."
    end

    -- Reload helper
    local function forwardReload(item)
        local res  = { item:StartReloading() }
        table.remove(res, 1)
        local action = table.remove(res, 1)
        local enc = {}
        for b, v in pairs(res) do enc[utf8.char(b)] = v end
        dep13(useItemRemote, item:Get("ObjectID"), dep14:ToEnum(action), enc, nil)
    end

    -- Ammo check
    local function hasAmmo(weaponState)
        local ammo = weaponState.Data.Ammo or 0
        if ammo > 0 then return true end
        local reserve = weaponState.Data.AmmoReserve or 0
        if reserve ~= 0 then return nil end
        return nil, true   -- nil ammo, nil reserve = truly empty
    end

    -- Weapon preferences
    local upperOff = vec3(0, 1.75, 0)
    local lowerOff = vec3(0, 0.25, 0)
    local swapOnEmpty, preferProjectile, shootAttempts, usePrimary

    Options.ragebot_settings:OnChanged(function(t)
        swapOnEmpty      = t["swap weapons when empty"]
        preferProjectile = t["prefer projectile weapon"]
    end)
    Options.ragebot_weapon:OnChanged(function()
        usePrimary = Options.ragebot_weapon.Value == "primary"
    end)
    Options.ragebot_shoot_attempts:OnChanged(function(v) shootAttempts = v end)

    -- Physics state
    local lastPhys  = tick()
    local terrain   = workspace.Terrain

    local function updatePhysics(cf)
        lastPhys = tick() + VOID_DELAY
        local target = cf or selectedAttackResolver()
        storeServerCFrame(target)
        dep19(8)
        dep20(hrp, "PhysicsRepRootPart", terrain)
    end

    -- Full gun attack
    local lastHeartbeat = tick()

    local function runWeaponAttack(weaponItems, targetPart, _, targetEntity, _, targetName, blocked, duelStatus)
        -- build candidate list respecting primary/secondary preference
        local first, last, step = usePrimary and 1 or #weaponItems, usePrimary and #weaponItems or 1, usePrimary and 1 or -1
        local candidates = {}
        for i = first, last, step do
            local item = weaponItems[i]
            local ok, noRes = hasAmmo(item)
            if ok or not noRes then table.insert(candidates, { item, ok, noRes }) end
        end

        local selItem, selOk, selNoRes
        for _, c in candidates do
            selItem, selOk, selNoRes = c[1], c[2], c[3]
            if selOk or swapOnEmpty then break end
        end

        if not selItem then updatePhysics(); return "no usable item(s)... (void)" end

        if dep11.EquippedItem ~= selItem then
            task.spawn(dep11.EquipItem, dep11, selItem.Data.ItemIndex)
            updatePhysics()
            return "void..."
        end

        -- segmented-reload guard
        if selItem.Info.ReloadType == "Segmented" then
            local threads = selItem._reload_threads
            local t = threads[#threads]
            if t and coroutine.status(t) ~= "dead" then
                updatePhysics()
                return "reloading..."
            end
        end

        local t = tick()
        if selOk or not context.picked_up_drop then
            if t < selItem._reload_cooldown then
                updatePhysics()
                return "reloading..."
            end
        end

        if duelStatus ~= "RoundStarted" then updatePhysics(); return "void..." end

        if not selOk and not selNoRes then
            forwardReload(selItem)
            updatePhysics()
            return "reloading..."
        end

        if not targetPart or blocked then updatePhysics(); return "void..." end
        if advanceVoidWindow()         then updatePhysics(); return "void spamming..." end

        local pos = targetPart.Position
        local hasShield, side = dep12(targetEntity, "Riot Shield")
        local aimPos
        if hasShield then
            aimPos = (dep9(pos) * targetEntity:GetRotationCFrame() * dep9(0, 0, side and 2 or -2)).Position
        else
            aimPos = pos + vec3(0, 3, 0)
        end

        local aimOffset  = dep11:IsCrouching() and lowerOff or upperOff
        local encoded    = dep9(aimPos + aimOffset, pos)
        local rotatedCF  = dep9(aimPos) * dep17(dep21(90), 0, 0)

        dep19(8)
        storeServerCFrame(rotatedCF)
        dep20(hrp, "PhysicsRepRootPart", terrain)

        if t >= lastPhys and t >= lastHeartbeat then
            lastHeartbeat = t + 1 / 120
            for _ = 1, shootAttempts do
                local encPos = {
                    ["\0"] = dep15(encoded),
                    ["\1"] = dep15(encoded),
                    ["\2"] = targetPart,
                    ["\3"] = dep15(dep9(dep10() * 0.1, dep10() * 0.1, dep10() * 0.1)),
                }
                local args = { ["\1"] = encPos, ["\2"] = true }
                if selItem.Name == "Revolver" then args["\3"] = true end
                dep13(useItemRemote, selItem:Get("ObjectID"), dep14:ToEnum("StartShooting"), args, nil)
            end
        end

        return "killing " .. targetName .. "..."
    end

    ------------------------------------------------------------------------
    -- Target resolution
    ------------------------------------------------------------------------

    local characters = context.characters

    local function resolveEnemy(player, pd)
        if player == localPlayer or pd._is_ally then return end
        local char = characters[player]
        if not char then return end
        local hum = char.Humanoid
        if not hum or hum.Health <= 0 then return end
        local hitbox = char.HitboxHead
        if not hitbox then return end
        local fighter = pd.ClientFighter
        if not fighter then return end
        if dep22(fighter) then return end
        local blocked = dep23(fighter)
        return hitbox, blocked, char, fighter, player.Name
    end

    -- Priority management
    local priorityList = {}
    local notifyOnAdd, prioritySettings_v

    getfenv().ragebot_priority = Toggles.ragebot_priority.Value
    Toggles.ragebot_priority:OnChanged(function(v) getfenv().ragebot_priority = v end)
    Toggles.ragebot_priority_notification:OnChanged(function(v) notifyOnAdd = v end)
    Options.ragebot_priority_settings:OnChanged(function(v) prioritySettings_v = v end)

    local function addPriority(_, player)
        if player == localPlayer or priorityList[player] then return end
        priorityList[player] = true
        player.AncestryChanged:Once(function() priorityList[player] = nil end)
        if notifyOnAdd then
            context.events.safe_call:Fire(function()
                Library:Notify("added " .. player.Name .. " to ragebot priority")
            end)
        end
    end

    context.utility.add_ragebot_priority = addPriority

    local function selectPriority(...)
        return ragebot_select_priority_impl(
            duelCache, dep24, resolveEnemy,
            prioritySettings_v, localPlayer,
            characters, context, priorityList,
            ...
        )
    end

    ------------------------------------------------------------------------
    -- Mode & attack cycle
    ------------------------------------------------------------------------

    local ragebotMode = Options.ragebot_mode.Value
    Options.ragebot_mode:OnChanged(function(v) ragebotMode = v end)

    local indicatorToggle = Toggles.indicator_ragebot
    local indicatorStyle  = Options.indicator_ragebot_style
    local indicatorColors = context.misc.indicator_colors

    local function executeAttackCycle(deltaTime)
        ragebotActive = true
        local items   = dep11.Items
        local isKnife = ragebotMode == "knife"
        local isMelee = ragebotMode == "melee"
        local gunItems = {}
        local selItem, hasGun, hasKnife, hasMelee

        for _, item in items do
            if item.Info.Type == "Gun" then
                table.insert(gunItems, item)
                hasGun = true
            elseif isKnife and item.Name == "Knife" then
                hasKnife = true
                selItem  = item
                break
            elseif isMelee and item.Info.Type == "Melee" then
                hasMelee = true
                selItem  = item
                break
            end
        end

        local worker, wArg
        if hasKnife then
            worker, wArg = backstabTarget, selItem
        elseif hasMelee then
            worker, wArg = fireWeapon, selItem
        elseif hasGun then
            worker, wArg = runWeaponAttack, gunItems
        end

        -- t1 hitbox, t2 blocked, t3 character, t4 fighter, t5 name, t6 player
        local t1, t2, t3, t4, t5, t6
        local status
        if worker then
            local duel   = duelCache.current
            local data   = duel and duel.Data
            local duelSt = data and data.Status
            if duelSt == "RoundStarted" then
                t1, t2, t3, t4, t5, t6 = selectPriority()
            end
            status = worker(wArg, t1, t3, t4, deltaTime, t5, t2, duelSt)
        else
            status = "invalid weapons for ragebot"
        end

        local msg = ""
        if indicatorToggle.Value then
            local opts = indicatorStyle.Value
            local sep  = ""
            if opts.text then
                msg = dep25("ragebot text", "ragebot")
                sep = dep25("ragebot text", ": ")
            end
            if opts.status then
                msg ..= sep .. dep25("ragebot status", status or "?")
            end
            if msg ~= "" then msg ..= "\n" end
        end

        dep26(dep27, t3 and t3.character, t1, nil, false, msg, t4, t6, "ragebot")
        return true
    end

    table.insert(indicatorColors, executeAttackCycle)

    ------------------------------------------------------------------------
    -- Anti-aim / floor hide
    ------------------------------------------------------------------------

    local antiAimCbs = {}
    local floorHide, floorHideKey = false, Options.anti_aim_floor_hide_keybind
    local floorOff = vec3(0, 5, 0)

    Toggles.anti_aim_floor_hide:OnChanged(function(v) floorHide = v end)

    local function floorHideStep()
        if not floorHide then return end
        if not floorHideKey:GetState() then return end
        local cf = dep9(clientPos - floorOff) * dep17(dep21(90), 0, 0)
        serverCFrame = cf
    end
    table.insert(antiAimCbs, floorHideStep)

    ------------------------------------------------------------------------
    -- Heartbeat frame step
    ------------------------------------------------------------------------

    local instanceIndex = dep28(Instance.new("Part")).__index

    runService.Heartbeat:Connect(function(dt)
        if not hrp then return resetState() end
        if not dep29() then return resetState() end

        storeTargetPart(instanceIndex(hrp, "CFrame"))

        if isEnabled() then
            executeAttackCycle(dt)
        elseif ragebotActive then
            ragebotActive = nil
        end

        if not serverCFrame then
            for _, cb in antiAimCbs do
                if cb() then break end
            end
        end

        if serverCFrame then
            hrp.CFrame = serverCFrame
        else
            clientCFrame = nil
            clientPos    = nil
        end
    end)
end

------------------------------------------------------------------------
-- Event interceptor (damage numbers + attacker priority tracking)
------------------------------------------------------------------------

local function ragebot_create_event_interceptor(
    damageNumberEvent,
    transformDmg,
    suppressDmgHandler,
    trackedEntity,
    playersService,
    isPriorityEnabled,
    prioritySettingsOpt,
    context,
    itemEnum,
    decodeItem,
    originalHandler
)
    local suppress = suppressDmgHandler
    local decode   = decodeItem

    return function(self, eventName, ...)
        if eventName == "DamageNumberEffect" then
            local target, value, meta = ...
            damageNumberEvent:Fire(target, transformDmg(value), meta)
            if suppress then return end

        elseif eventName == "EntityChanged" then
            local entity, record = ...
            if entity == trackedEntity and type(record) == "table" then
                local char = record["\2"]
                if char then char = char.Parent end
                local player = char and playersService:GetPlayerFromCharacter(char)
                if player and isPriorityEnabled() and prioritySettingsOpt.Value.attackers then
                    context.utility:add_ragebot_priority(player)
                end
            end

        elseif eventName == "ItemAdded" then
            local item = ...
            local data = item[itemEnum:ToEnum("Data")]
            local oid  = data[itemEnum:ToEnum("ObjectID")]
            if oid then
                context.misc.skin_cache[oid] = decode(item)
            end
        end

        return originalHandler(self, eventName, ...)
    end
end

------------------------------------------------------------------------

return {
    initialize         = ragebot_initialize,
    create_interceptor = ragebot_create_event_interceptor,
}
