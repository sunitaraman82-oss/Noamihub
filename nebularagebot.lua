-- nebula_rc.lua
-- Standalone lift of the Nebula (RIVALS) ragebot and counter modes.
--
-- Source: dump4 closure factories, bound with work/bindings4.json. Each function
-- carries its factory id. Anything tagged INFERRED existed only inside the Luraph
-- VM buffer (factory 9452) and is reconstructed from how the readable code uses it.
--
-- Sections
--   1. services, cfg
--   2. ctx shim (fighter lookup, equip, players, misc)
--   3. rage: weapon / timing helpers
--   4. rage: safety (shield, melee, LoS, spot safety, blockers)
--   5. rage: hide spots (candidates, score, pick, cache, hop)
--   6. rage: positioning (void, pose, applyPose)
--   7. rage: target pick
--   8. rage: fire (real shot, fallback, Kicia fire)
--   9. rage: phase machine
--  10. rage: camera, stop, tick
--  11. counter: classify
--  12. counter: UE engage, melee, Kicia/Solix
--  13. counter: camera, HUD, markers, stop, controller
--  14. driver

---------------------------------------------------------------------------
-- 1. services, cfg
---------------------------------------------------------------------------

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local CollectionService = game:GetService("CollectionService")
local LocalPlayer = Players.LocalPlayer

local rng = Random.new()

-- Defaults are the ones the UI passes to the getters (plan, section 5).
local cfg = {
	-- ragebot
	RageOn = false,
	RageKey = nil, -- { Key = Enum.KeyCode.X } to require a held key
	RageAutoEquip = true,
	RageAutoSwap = true,
	RageWeapon = "Primary",
	RageVoid = true,
	RageVoidMode = "Between every shot",
	RageVoidMin = 150,
	RageVoidSpread = 2000,
	RageKiciaFire = true,
	RageShootFrames = 2,
	RageLinger = 1,
	RageJitter = true,
	RageJitterMs = 40,
	RageArrive = 0,
	RageHeight = 12,
	RageSpinSpeed = 360,
	RageHopMs = 600,
	RageSpawnGrace = 3,
	RageAvoidShield = true,
	RageShieldAngle = 80,
	RageBackShieldAngle = 60,
	RageMeleeSafe = true,
	RageMeleeDist = 10,
	RageLeadHide = true,
	RageLeadMargin = 1,
	RageSmart = true,
	RageSafeOnly = true,
	RageSpotMin = 3,
	RageSpotMax = 14,
	RageWalls = true,
	RageHoldView = true,
	RageDesync = true,
	RageCamSpeed = 40,
	RageCamSens = 30,
	SafeMaxSize = 20,
	SafeMinCover = 75,
	-- counter
	CtrOn = false,
	CtrMode = "ue counter", -- "ue counter" | "Kicia counter" | "Solix counter"
	CtrTeamCheck = true,
	CtrDeadCheck = true,
	CtrLegits = true,
	CtrLegitDelay = 3,
	CtrMaxLegits = 1,
	CtrPriority = "Lowest health", -- "Lowest health" | "Random" | "A to Z" | "Z to A"
	CtrBots = true,
	CtrBotStay = 35,
	CtrBotGap = 50,
	CtrBotLead = 6,
	CtrLegitStay = 35,
	CtrLegitGap = 50,
	CtrLegitLead = 6,
	CtrVoidSpeed = 3000,
	CtrMelee = true,
	CtrMeleeEvery = 30,
	CtrHud = true,
	CtrMarker = true,
	CtrCamSpeed = 50,
	CtrCamSens = 1,
	CtrKiciaDepth = 6,
	CtrKiciaRadius = 30,
	CtrKiciaCycleMs = 50,
	CtrKiciaFlyMs = 25,
	CtrKiciaFlySpeed = 15000,
	CtrKiciaBoost = 100000,
	CtrKiciaBoostMs = 600,
	CtrKiciaZigFreq = 8,
	CtrKiciaZigAmp = 400,
	-- INFERRED: the counter start binds to the ambiguous pair 3074|7023
	-- (autoshoot.running = false | true). true is the reading that makes the
	-- melee-equip loop useful; this toggle exists so it can be turned off.
	CtrAutoShoot = true,
	-- shared keys the rage/counter code reads from the silent-aim page
	SilentTeamCheck = true,
	SilentDeadCheck = true,
	SilentTargetPart = "Head",
	SkipProtected = true,
	ZombieTower = false,
	NoclipOn = false,
	-- standalone only
	DebugStatus = false, -- print status strings when they change
}

-- The UI exposed two getters (factories 100 and 115, bool and value). One is enough.
local function opt(key, default)
	local v = cfg[key]
	if v == nil then
		return default
	end
	return v
end

---------------------------------------------------------------------------
-- 2. ctx shim
---------------------------------------------------------------------------

local ctx = {}
ctx.rageActive = false
ctx.collideOrig = {}
ctx.playerList = Players:GetPlayers()
ctx.zombies = {}
ctx.dummyByModel = {}
ctx.SILENT = { targetPart = nil, canShoot = false, currentTarget = nil }
ctx.ui = { RageStatus = "RageStatus", CounterStatus = "CounterStatus" }
ctx.status = {}
ctx.menuOpen = false -- stands in for the UI library's WindowOpenState / Toggled
ctx.Fire = { syncRate = function() end } -- VM-only rapid-fire sync; no-op here
ctx.Identity = {
	get = getthreadidentity or (syn and syn.get_thread_identity) or getthreadcontext,
	set = setthreadidentity or (syn and syn.set_thread_identity) or setthreadcontext,
}

-- 123: status sink. Was label:SetText with a per-label cache.
function ctx.say(key, text)
	if not key or ctx.status[key] == text then
		return
	end
	ctx.status[key] = text
	if opt("DebugStatus", false) then
		print(("[nebula_rc] %s: %s"):format(tostring(key), tostring(text)))
	end
end

-- Shared pattern from 10583 / 1977 / 6278 / 11483 / 12880: run fn under thread identity 2.
local function withIdentity2(fn)
	local prev = ctx.Identity.get and ctx.Identity.get() or nil
	if ctx.Identity.set then
		pcall(ctx.Identity.set, 2)
	end
	local ok, err = pcall(fn)
	if ctx.Identity.set and prev then
		pcall(ctx.Identity.set, prev)
	end
	return ok, err
end

-- 29
function ctx.isMobile()
	-- A tablet with a keyboard is still mobile; a touchscreen PC with a mouse is not.
	return UserInputService.TouchEnabled and not UserInputService.MouseEnabled
end

-- 87
local unboundKeys = { [""] = true, ["Enum.KeyCode.Backspace"] = true, ["Enum.KeyCode.None"] = true, ["Enum.KeyCode.Unknown"] = true }
function ctx.keyBound(name)
	if ctx.isMobile() then
		return false
	end
	local bind = cfg[name]
	if type(bind) ~= "table" or not bind.Key then
		return false
	end
	return not unboundKeys[tostring(bind.Key)]
end

-- 88 (not lifted; key-held check)
local function keyHeld(name)
	local bind = cfg[name]
	if type(bind) ~= "table" or typeof(bind.Key) ~= "EnumItem" then
		return false
	end
	return UserInputService:IsKeyDown(bind.Key)
end

-- 49 / 92 / 6653
local function getCharacter()
	return LocalPlayer.Character
end
local function getHRP()
	local char = getCharacter()
	return char and char:FindFirstChild("HumanoidRootPart")
end
local function getRoot()
	local char = getCharacter()
	return char and (char:FindFirstChild("HumanoidRootPart") or char:FindFirstChild("Torso"))
end

-- 33
function ctx.fighterController()
	if ctx._fc then
		return ctx._fc
	end
	local now = os.clock()
	if now - (ctx._fcTriedAt or 0) < 1 then
		return nil
	end
	ctx._fcTriedAt = now
	local ok, mod = pcall(function()
		local controllers = LocalPlayer.PlayerScripts:FindFirstChild("Controllers")
		local fc = controllers and controllers:FindFirstChild("FighterController")
		return fc and require(fc)
	end)
	if ok and type(mod) == "table" then
		ctx._fc = mod
	end
	return ctx._fc
end

-- 12
function ctx.localFighter()
	local fc = ctx.fighterController()
	local lf = fc and rawget(fc, "LocalFighter")
	if type(lf) ~= "table" then
		return nil
	end
	local hasInput = false
	pcall(function()
		hasInput = type(lf.Input) == "function"
	end)
	return hasInput and lf or nil
end

-- 11789
local fighterScanAt, fighterScanBackoff = 0, 0
function ctx.fighter()
	local lf = ctx.localFighter()
	if lf then
		if getgenv then
			getgenv().__nb_cf = lf
		end
		return lf
	end
	local cached = getgenv and getgenv().__nb_cf or nil
	if cached then
		local ok = false
		pcall(function()
			ok = type(cached.Input) == "function"
		end)
		if ok then
			return cached
		end
		if getgenv then
			getgenv().__nb_cf = nil
		end
	end
	local now = os.clock()
	if now - fighterScanAt < fighterScanBackoff then
		return nil
	end
	if getgc then
		for _, obj in ipairs(getgc(true)) do
			if type(obj) == "table" and rawget(obj, "IsLocalPlayer") == true then
				local hasInput = false
				pcall(function()
					hasInput = type(obj.Input) == "function"
				end)
				if hasInput then
					if getgenv then
						getgenv().__nb_cf = obj
					end
					fighterScanAt, fighterScanBackoff = 0, 0
					return obj
				end
			end
		end
	end
	fighterScanAt = now
	fighterScanBackoff = math.min(fighterScanBackoff > 0 and fighterScanBackoff * 2 or 1, 15)
	return nil
end

-- 2401: refreshFighters().byPlayer. INFERRED: the writer is VM-only, fall back to _player_to_fighter.
function ctx.refreshFighters()
	local map
	pcall(function()
		local fc = ctx.fighterController()
		map = fc and rawget(fc, "_player_to_fighter")
	end)
	return type(map) == "table" and map or {}
end

-- 13151
local function slotItemOf(fighter, slot)
	if not fighter then
		return nil
	end
	local items
	pcall(function()
		items = fighter.Items
	end)
	return type(items) == "table" and items[slot] or nil
end

-- 9010
function ctx.slotItem(slot)
	return slotItemOf(ctx.fighter and ctx.fighter(), slot)
end

-- 2356
function ctx.isEquipped(slot)
	local fighter = ctx.fighter and ctx.fighter()
	local item = slotItemOf(fighter, slot)
	return item ~= nil and fighter.EquippedItem == item
end

-- 6278
local function equipItem(fighter, slotOrItem)
	withIdentity2(function()
		fighter:EquipItem(slotOrItem)
	end)
end

-- 4141
local function waitEquipped(fighter, item)
	for _ = 1, 8 do
		task.wait(0.03)
		if fighter.EquippedItem == item then
			return true
		end
	end
	return false
end

-- 7427
local slotKeyCodes = { 49, 50, 51, 52 }
local slotKeyEnums = { Enum.KeyCode.One, Enum.KeyCode.Two, Enum.KeyCode.Three, Enum.KeyCode.Four }
local function keyTap(slot)
	pcall(function()
		if type(keypress) == "function" and type(keyrelease) == "function" then
			keypress(slotKeyCodes[slot])
			task.wait(0.05)
			keyrelease(slotKeyCodes[slot])
		else
			local vim = game:GetService("VirtualInputManager")
			vim:SendKeyEvent(true, slotKeyEnums[slot], false, game)
			task.wait(0.05)
			vim:SendKeyEvent(false, slotKeyEnums[slot], false, game)
		end
	end)
end

-- 11688
local equipBusyTbl = {}
local equipSlots = { [1] = true, [2] = true, [3] = true, [4] = true }
local equipMethodOk, equipMethod, equipFails = nil, nil, 0
function ctx.equipSlot(slot)
	if equipBusyTbl[slot] or not equipSlots[slot] then
		return
	end
	local fighter = ctx.fighter and ctx.fighter()
	local item = slotItemOf(fighter, slot)
	if not item or fighter.EquippedItem == item then
		return
	end
	equipBusyTbl[slot] = true
	task.spawn(function()
		local done, hasEquip = false, false
		pcall(function()
			hasEquip = type(fighter.EquipItem) == "function"
		end)
		if equipMethodOk ~= false and hasEquip then
			local methods = equipMethod and { equipMethod } or { "slot", "item" }
			for _, method in ipairs(methods) do
				equipItem(fighter, method == "slot" and slot or item)
				if waitEquipped(fighter, item) then
					equipMethodOk, equipMethod, equipFails, done = true, method, 0, true
					break
				end
			end
			if not done and not equipMethodOk then
				equipFails += 1
				if equipFails >= 3 then
					equipMethodOk = false
				end
			end
		end
		if not done and not ctx.menuOpen then
			keyTap(slot)
		end
		equipBusyTbl[slot] = nil
	end)
end

function ctx.equipBusy()
	return next(equipBusyTbl) ~= nil
end

-- 14615
local enemyCacheAt, enemyCacheVal = {}, {}
function ctx.isEnemy(plr, teamCheck)
	if not plr or not plr.Character then
		return false
	end
	if not teamCheck then
		return true
	end
	if type(plr) == "table" and plr.IsZombie then
		return true
	end
	local myTeam, theirTeam = LocalPlayer:GetAttribute("TeamID"), plr:GetAttribute("TeamID")
	if myTeam ~= nil and theirTeam ~= nil then
		return myTeam ~= theirTeam
	end
	local now = tick()
	if enemyCacheAt[plr] and now - enemyCacheAt[plr] < 0.4 then
		return enemyCacheVal[plr]
	end
	local friendly = false
	for _, d in ipairs(plr.Character:GetDescendants()) do
		if d:IsA("BillboardGui") or d:IsA("Highlight") then
			friendly = true
			break
		end
	end
	enemyCacheVal[plr] = not friendly
	enemyCacheAt[plr] = now
	return not friendly
end

-- 15754
function ctx.isAlive(plr, deadCheck)
	if not deadCheck then
		return true
	end
	if not plr or not plr.Character then
		return false
	end
	local hum = plr.Character:FindFirstChildOfClass("Humanoid")
	return hum ~= nil and hum.Health > 0
end

-- 8741
local function firstPart(char, names)
	for _, name in ipairs(names) do
		local p = char:FindFirstChild(name)
		if p and p:IsA("BasePart") then
			return p
		end
	end
	return nil
end

-- 10048. INFERRED: the two 4-name lists are not in the dump; the strings are.
local BODY_NAMES = { "HitboxBody", "HumanoidRootPart", "UpperTorso", "Torso" }
local HEAD_NAMES = { "HitboxHead", "Head", "HitboxBody", "HumanoidRootPart" }
function ctx.findTargetPart(char, which)
	if not char or not which then
		return nil
	end
	if which == "Body" then
		return firstPart(char, BODY_NAMES)
	end
	if which == "Head" then
		return firstPart(char, HEAD_NAMES)
	end
	local p = char:FindFirstChild(which)
	if p and p:IsA("BasePart") then
		return p
	end
	return firstPart(char, BODY_NAMES)
end

-- 14833
function ctx.targets()
	if opt("ZombieTower", false) then
		return ctx.zombies
	end
	return ctx.playerList
end

-- 997
local protectedCache = {}
function ctx.spawnProtected(char)
	if not char then
		return false
	end
	local now = os.clock()
	local c = protectedCache[char]
	if c and now - c.at < 0.2 then
		return c.v
	end
	local v = char:FindFirstChildOfClass("ForceField") ~= nil or char:FindFirstChild("InvincibilityParticles", true) ~= nil
	if not v then
		local root = char:FindFirstChild("HumanoidRootPart")
		if root then
			for _, ch in ipairs(root:GetChildren()) do
				if ch:IsA("Attachment") and ch.Name == "Attachment" then
					v = true
					break
				end
			end
		end
	end
	protectedCache[char] = { at = now, v = v }
	return v
end

-- 7680
function ctx.skipProtected(char)
	return opt("SkipProtected", true) and ctx.spawnProtected(char)
end

-- 15986
function ctx.getPlayerFromPart(part)
	if not part then
		return nil
	end
	local model = part:FindFirstAncestorOfClass("Model")
	while model do
		local plr = Players:GetPlayerFromCharacter(model)
		if plr then
			return plr
		end
		local dummy = ctx.dummyByModel and ctx.dummyByModel[model]
		if dummy then
			return dummy
		end
		model = model:FindFirstAncestorOfClass("Model")
	end
	return nil
end

-- 111
function ctx.noCollide(part)
	if part.CanCollide then
		if ctx.collideOrig[part] == nil then
			ctx.collideOrig[part] = true
		end
		part.CanCollide = false
	end
end

-- 4563
function ctx.restoreCollide()
	for part, v in pairs(ctx.collideOrig) do
		if part.Parent then
			pcall(function()
				part.CanCollide = v
			end)
		end
	end
	table.clear(ctx.collideOrig)
end

-- 8035
local function envId()
	local id = LocalPlayer:GetAttribute("EnvironmentID")
	if id == nil and LocalPlayer.Character then
		id = LocalPlayer.Character:GetAttribute("EnvironmentID")
	end
	return id
end

-- 14182
local blockersCache = {}
function ctx.rageBlockers()
	local env, now = envId(), os.clock()
	if blockersCache.params and blockersCache.env == env and now - blockersCache.at < 5 then
		return blockersCache
	end
	local list, roots, seen = {}, {}, {}
	local function noteRoot(inst)
		local top = inst
		while top.Parent and top.Parent ~= Workspace do
			top = top.Parent
		end
		if top.Parent == Workspace and not seen[top] then
			seen[top] = true
			roots[#roots + 1] = top
		end
	end
	local function collect(inst)
		if inst:IsA("BasePart") then
			list[#list + 1] = inst
		end
		for _, d in ipairs(inst:GetDescendants()) do
			if d:IsA("BasePart") then
				list[#list + 1] = d
			end
		end
		noteRoot(inst)
	end
	if env ~= nil then
		for _, inst in ipairs(CollectionService:GetTagged("RaycastWhitelist" .. tostring(env))) do
			collect(inst)
		end
	end
	if #list == 0 then
		for _, tag in ipairs(CollectionService:GetAllTags()) do
			if tag:sub(1, 16) == "RaycastWhitelist" then
				for _, inst in ipairs(CollectionService:GetTagged(tag)) do
					collect(inst)
				end
			end
		end
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = list
	blockersCache = { env = env, at = now, list = list, params = params, roots = roots }
	return blockersCache
end

-- 8589
local hazardCache = {}
local function hazards()
	local now = os.clock()
	if hazardCache.params and now - hazardCache.at < 5 then
		return hazardCache
	end
	local list = {}
	local function collect(inst)
		if inst:IsA("BasePart") then
			list[#list + 1] = inst
		end
		for _, d in ipairs(inst:GetDescendants()) do
			if d:IsA("BasePart") then
				list[#list + 1] = d
			end
		end
	end
	for _, inst in ipairs(CollectionService:GetTagged("KillBrick")) do
		collect(inst)
	end
	for _, inst in ipairs(CollectionService:GetTagged("OutOfBoundsPart")) do
		if inst:GetAttribute("KillDelay") ~= 0 then
			collect(inst)
		end
	end
	for _, root in ipairs(ctx.rageBlockers().roots or {}) do
		local barriers = root:FindFirstChild("Barriers", true)
		if barriers then
			collect(barriers)
		end
	end
	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = list
	hazardCache = { at = now, params = params, count = #list }
	return hazardCache
end

-- 3976
function ctx.rageSpotSafe(pos)
	if pos.Y < Workspace.FallenPartsDestroyHeight + 40 then
		return false
	end
	local hz = hazards()
	if hz.count == 0 then
		return true
	end
	local ok, hits = pcall(function()
		return Workspace:GetPartBoundsInBox(CFrame.new(pos + Vector3.new(0, 0.5, 0)), Vector3.new(4, 7, 4), hz.params)
	end)
	return ok and #hits == 0
end

-- ctx.counterOn / counterTarget / counterStop / rageStop / rageNote are assigned
-- further down once their state exists.

---------------------------------------------------------------------------
-- 3. rage: weapon / timing helpers
---------------------------------------------------------------------------

-- Shared rage state. Names follow the role map in PROGRESS.md (slot letters of 12135).
local rageStarted = false -- Y
local rageStartPos = nil -- i   engaged position; also the free-camera position (1115)
local rageStatus = "off" -- I
local noTargetSince = nil -- W
local rageStartCF = nil -- J
local rageSpin = 0 -- m
local rageMode = nil -- B   "void" | "attack" | nil
local attackDeadline = 0 -- U
local hideSpot = nil -- q   CFrame of the current hide spot
local attackTarget = nil -- d
local lastShot = 0 -- j
local attackItem = nil -- o
local arrivedFrames = 0 -- D
local lastFired = nil -- y
local attackStart = 0 -- L
local desyncSavedCF, desyncSavedVel = nil, nil -- 12416 h, s
local phase = { phase = "void", fired = 0, lingered = 0, nextAt = 0, confirm = nil, hitCheck = nil, shielded = false, noSafe = false } -- Z

-- 4076
local function desyncOn()
	return opt("RageDesync", true)
end

-- 15670
local function ammoAndItem()
	local fighter = ctx.fighter and ctx.fighter()
	local item = fighter and fighter.EquippedItem
	local data = item and rawget(item, "Data")
	local ammo = data and rawget(data, "Ammo")
	return type(ammo) == "number" and ammo or nil, item
end

-- 9135
local function itemAmmo(item)
	if not item then
		return nil
	end
	local info = rawget(item, "Info")
	local max = info and rawget(info, "MaxAmmo")
	if type(max) ~= "number" or max <= 0 then
		return nil
	end
	local data = rawget(item, "Data")
	local ammo = data and rawget(data, "Ammo")
	return type(ammo) == "number" and ammo or nil
end

-- 14146
local function isReloading(item)
	local cd = rawget(item, "_reload_cooldown")
	return type(cd) == "number" and tick() < cd
end

-- 1977
local function reloadItem(fighter, item)
	withIdentity2(function()
		local ok = pcall(function()
			item:SimulateInputFromGameplayMechanic("StartReloading")
		end)
		if not ok then
			pcall(function()
				fighter:Input("StartReloading")
			end)
		end
	end)
end

-- 11849
local function shootCooldown()
	local ok, cd = pcall(function()
		local fighter = ctx.fighter and ctx.fighter()
		local item = fighter and fighter.EquippedItem
		return item and item.Info and item.Info.ShootCooldown
	end)
	return ok and type(cd) == "number" and cd > 0 and cd or 0.12
end

-- 7444
local function cooldownElapsed()
	local ok, cd = pcall(function()
		local fighter = ctx.fighter and ctx.fighter()
		local item = fighter and fighter.EquippedItem
		return item and rawget(item, "_shoot_cooldown")
	end)
	if not ok or type(cd) ~= "number" or cd >= 1e9 then
		return true
	end
	return tick() >= cd
end

-- 9688
local function reloadRemaining()
	local _, item = ammoAndItem()
	local cd = item and rawget(item, "_reload_cooldown")
	if type(cd) ~= "number" or cd >= 1e9 then
		return nil
	end
	local left = cd - tick()
	return left > 0 and left or nil
end

-- 10565
local function readyToFire()
	local ok, ready = pcall(function()
		local fighter = ctx.fighter and ctx.fighter()
		local item = fighter and fighter.EquippedItem
		if not item then
			return false
		end
		local info = rawget(item, "Info")
		local max = info and rawget(info, "MaxAmmo")
		if type(max) ~= "number" or max <= 0 then
			return true
		end
		local data = rawget(item, "Data")
		local ammo = data and rawget(data, "Ammo")
		if type(ammo) == "number" and ammo <= 0 then
			return false
		end
		local now = tick()
		local function num(key)
			local v = rawget(item, key)
			return type(v) == "number" and v or nil
		end
		local noAmmoCd = num("_shoot_cooldown_no_ammo")
		if noAmmoCd and now < noAmmoCd then
			return false
		end
		local reloadCd = num("_reload_cooldown")
		if reloadCd and now < reloadCd then
			local cancelCd, cancelExp = num("_reload_cancel_cooldown") or 0, num("_reload_cancel_expiration") or 0
			if now < cancelCd or cancelExp <= now then
				return false
			end
			local okE, equipping = pcall(function()
				return item:IsEquipping()
			end)
			if okE and equipping then
				return false
			end
			return true
		end
		local threads = rawget(item, "_reload_threads")
		if type(threads) == "table" then
			for _, th in pairs(threads) do
				if type(th) == "thread" and coroutine.status(th) ~= "dead" then
					return false
				end
			end
		end
		return true
	end)
	return ok and ready or false
end

-- 9234
local function magEmpty()
	local ok, empty = pcall(function()
		local fighter = ctx.fighter and ctx.fighter()
		local item = fighter and fighter.EquippedItem
		if not item then
			return false
		end
		local info = rawget(item, "Info")
		local max = info and rawget(info, "MaxAmmo")
		if type(max) ~= "number" or max <= 0 then
			return false
		end
		local data = rawget(item, "Data")
		local ammo = data and rawget(data, "Ammo")
		return type(ammo) == "number" and ammo <= 0
	end)
	return ok and empty or false
end

-- 992
local function holdingUtility()
	local ok, util = pcall(function()
		local fighter = ctx.fighter and ctx.fighter()
		local item = fighter and fighter.EquippedItem
		if not item then
			return false
		end
		if ctx.slotItem and ctx.slotItem(4) == item then
			return true
		end
		local info = rawget(item, "Info")
		local kind = info and rawget(info, "Type")
		return kind ~= nil and kind ~= "Gun" and kind ~= "Melee"
	end)
	return ok and util or false
end

-- 948 + 5507: arrive time, adapted by the hit check unless RageArrive is set.
-- Measured 11-24 (rivals_ac/PROGRESS.md): the server validates a hit by a raycast from the
-- REPLICATED body, so the body must have been at the spot >= ~150 ms before the shot remote
-- leaves (0/6 hits at <= 100 ms, 4/4 at 150-200 ms). Nebula's original floor was 0.06/0.03;
-- ARRIVE_MIN keeps the adaptation from drifting into the band the server rejects.
local ARRIVE_MIN = 0.15
local arriveAdaptive = nil
local function arriveTime()
	local fixed = opt("RageArrive", 0)
	if fixed and fixed > 0 then
		return math.max(fixed / 1000, ARRIVE_MIN)
	end
	if not arriveAdaptive then
		local ping = 0.08
		pcall(function()
			ping = LocalPlayer:GetNetworkPing()
		end)
		arriveAdaptive = math.clamp(ping + 0.03, ARRIVE_MIN, 0.35)
	end
	return arriveAdaptive
end
local function adaptArrive(hit)
	local fixed = opt("RageArrive", 0)
	if (fixed and fixed > 0) or not arriveAdaptive then
		return
	end
	arriveAdaptive = hit and math.max(ARRIVE_MIN, arriveAdaptive - 0.015) or math.min(0.5, arriveAdaptive + 0.025)
end

-- 1988
local autoSwapAt = 0
local function autoSwap(force)
	if not (force or opt("RageAutoSwap", true)) then
		return
	end
	if not (ctx.slotItem and ctx.equipSlot) then
		return
	end
	local now = os.clock()
	if now < autoSwapAt then
		return
	end
	local fighter = ctx.fighter and ctx.fighter()
	local item = fighter and fighter.EquippedItem
	local ammo = itemAmmo(item)
	if ammo == nil or ammo > 0 then
		return
	end
	local primary, secondary = ctx.slotItem(1), ctx.slotItem(2)
	if item == primary then
		local secAmmo = itemAmmo(secondary)
		if secAmmo and secAmmo > 0 then
			autoSwapAt = now + 0.5
			ctx.equipSlot(2)
		elseif not isReloading(item) then
			autoSwapAt = now + 0.5
			reloadItem(fighter, item)
		end
	elseif item == secondary then
		if itemAmmo(primary) ~= nil then
			autoSwapAt = now + 0.6
			ctx.equipSlot(1)
		end
	end
end

---------------------------------------------------------------------------
-- 4. rage: safety
---------------------------------------------------------------------------

-- 13818: returns (shield look vector, cone angle) or nil.
local function shieldDir(char)
	if not opt("RageAvoidShield", true) or not char then
		return nil
	end
	local plr = Players:GetPlayerFromCharacter(char)
	if not plr then
		return nil
	end
	local fighter
	pcall(function()
		local fc = ctx.fighterController and ctx.fighterController()
		local map = fc and rawget(fc, "_player_to_fighter")
		fighter = type(map) == "table" and map[plr] or nil
	end)
	if not fighter and ctx.refreshFighters then
		fighter = ctx.refreshFighters()[plr]
	end
	if not fighter then
		return nil
	end
	local function isRiot(item)
		return type(item) == "table" and tostring(rawget(item, "Name") or ""):lower():find("riot shield", 1, true) ~= nil
	end
	if isRiot(rawget(fighter, "EquippedItem")) then
		local p = char:FindFirstChild("Head") or char:FindFirstChild("HumanoidRootPart")
		return p and p.CFrame.LookVector or nil, opt("RageShieldAngle", 80)
	end
	local carried = false
	pcall(function()
		for _, item in pairs(rawget(fighter, "Items") or {}) do
			if isRiot(item) then
				carried = true
				break
			end
		end
	end)
	if not carried then
		return nil
	end
	local p = char:FindFirstChild("UpperTorso") or char:FindFirstChild("HumanoidRootPart")
	return p and -p.CFrame.LookVector or nil, opt("RageBackShieldAngle", 60)
end

-- 1809
local function shieldBlocked(dir, themPos, mePos, angle)
	local d = mePos - themPos
	if d.Magnitude < 0.001 then
		return true
	end
	return dir:Dot(d.Unit) > math.cos(math.rad(angle or opt("RageShieldAngle", 80)))
end

-- 7019: enemies holding a melee weapon -> { {root=, head=}, ... }
local function meleeThreats()
	local out = {}
	if not opt("RageMeleeSafe", true) then
		return out
	end
	local map
	pcall(function()
		local fc = ctx.fighterController and ctx.fighterController()
		map = fc and rawget(fc, "_player_to_fighter")
	end)
	for _, plr in ipairs(ctx.playerList or {}) do
		local char = plr ~= LocalPlayer and plr.Character
		if char and ctx.isEnemy(plr, opt("SilentTeamCheck", true)) then
			local hum, root = char:FindFirstChildOfClass("Humanoid"), char:FindFirstChild("HumanoidRootPart")
			local fighter = type(map) == "table" and map[plr] or nil
			local item = fighter and rawget(fighter, "EquippedItem")
			local info = type(item) == "table" and rawget(item, "Info")
			if hum and hum.Health > 0 and root and info and rawget(info, "Type") == "Melee" then
				local head = ctx.findTargetPart(char, "Head") or root
				out[#out + 1] = { root = root.Position, head = head.Position }
			end
		end
	end
	return out
end

-- 13262
local function meleeNear(pos, threats)
	local dist, blk = opt("RageMeleeDist", 10), ctx.rageBlockers()
	for _, t in ipairs(threats) do
		if (pos - t.root).Magnitude < dist then
			local hit = Workspace:Raycast(t.head, pos - t.head, blk.params)
			if not hit or not (hit.Distance < (pos - t.head).Magnitude - 0.05) then
				return true
			end
		end
	end
	return false
end

-- 3900
local function hasLoS(from, to)
	return Workspace:Raycast(from, to - from, ctx.rageBlockers().params) == nil
end

-- 13947
local function safeOnlyBlocked()
	return hideSpot == nil and opt("RageSmart", true) and opt("RageSafeOnly", true)
end

-- 10551
local deflectAnims = { ["14761221711"] = true, ["14761223422"] = true, ["14761225204"] = true, ["14761232380"] = true, ["14761234917"] = true }
local function isDeflecting(char)
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local animator = hum and hum:FindFirstChildOfClass("Animator")
	if not animator then
		return false
	end
	local ok, tracks = pcall(function()
		return animator:GetPlayingAnimationTracks()
	end)
	if not ok then
		return false
	end
	for _, track in ipairs(tracks) do
		local id = track.Animation and tostring(track.Animation.AnimationId):match("(%d+)")
		if id and deflectAnims[id] then
			return true
		end
	end
	return false
end

-- 3384. INFERRED: the spawn-time table writer is VM-only; CharacterAdded -> os.clock().
local spawnAt = {}
local function spawnGrace(plr, char)
	if char:FindFirstChildOfClass("ForceField") then
		return true
	end
	if ctx.skipProtected and ctx.skipProtected(char) then
		return true
	end
	local at = spawnAt[plr]
	if not at then
		return false
	end
	local grace = opt("RageSpawnGrace", 3)
	if grace <= 0 then
		return false
	end
	return os.clock() - at < grace
end

-- 8127: (myHp, topEnemyHp) when ahead by RageLeadMargin, else nil.
local function leadHide()
	if not opt("RageLeadHide", true) then
		return nil
	end
	local char = LocalPlayer.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 then
		return nil
	end
	local myEnv, any, top = LocalPlayer:GetAttribute("EnvironmentID"), false, 0
	for _, plr in ipairs(ctx.playerList or {}) do
		if plr ~= LocalPlayer and ctx.isEnemy(plr, opt("SilentTeamCheck", true)) then
			local env = plr:GetAttribute("EnvironmentID")
			if myEnv == nil or env == nil or env == myEnv then
				local c = plr.Character
				local h = c and c:FindFirstChildOfClass("Humanoid")
				if h and h.Health > 0 then
					any = true
					if h.Health > top then
						top = h.Health
					end
				end
			end
		end
	end
	if not any then
		return nil
	end
	if hum.Health >= top + opt("RageLeadMargin", 1) then
		return hum.Health, top
	end
	return nil
end

---------------------------------------------------------------------------
-- 5. rage: hide spots
---------------------------------------------------------------------------

-- 8143 W. INFERRED: a 56-entry direction table that is not in the dump.
-- 8 yaws x 7 pitches (-60..60 deg) gives 56 unit vectors.
local SPOT_DIRS = {}
do
	for yi = 0, 7 do
		local yaw = yi * (math.pi * 2 / 8)
		for pi = -3, 3 do
			local pitch = math.rad(pi * 20)
			SPOT_DIRS[#SPOT_DIRS + 1] = Vector3.new(math.cos(pitch) * math.cos(yaw), math.sin(pitch), math.cos(pitch) * math.sin(yaw))
		end
	end
end

-- 8143 x / 8917 P: world-only params (characters and the camera excluded)
local worldParams = RaycastParams.new()
worldParams.FilterType = Enum.RaycastFilterType.Exclude
-- 8143 m: include-only params for measuring one wall's thickness
local hugParams = RaycastParams.new()
hugParams.FilterType = Enum.RaycastFilterType.Include

-- shared between 8143 and 8917 (boxes T, A, p)
local spotShieldDir, spotShieldAngle, spotMelee = nil, nil, {}

-- 10055: nearest 4 enemy head positions to pos, excluding char
local function nearestEnemyHeads(char, pos)
	local heads = {}
	for _, plr in ipairs(ctx.playerList or {}) do
		local c = plr ~= LocalPlayer and plr.Character
		if c and c ~= char and ctx.isEnemy(plr, opt("SilentTeamCheck", true)) then
			local hum = c:FindFirstChildOfClass("Humanoid")
			local head = hum and hum.Health > 0 and (ctx.findTargetPart(c, "Head") or c:FindFirstChild("Head"))
			if head then
				heads[#heads + 1] = head.Position
			end
		end
	end
	table.sort(heads, function(a, b)
		return (a - pos).Magnitude < (b - pos).Magnitude
	end)
	while #heads > 4 do
		table.remove(heads)
	end
	return heads
end

-- 8917
local function scoreSpot(spot, targetPos, headPos, heads)
	if spotShieldDir and shieldBlocked(spotShieldDir, headPos, spot, spotShieldAngle) then
		return nil
	end
	if not hasLoS(spot, targetPos) then
		return nil
	end
	if not ctx.rageSpotSafe(spot) then
		return nil
	end
	if #spotMelee > 0 and meleeNear(spot, spotMelee) then
		return nil
	end
	local blk = ctx.rageBlockers()
	local score = 0
	for _, off in ipairs({ Vector3.zero, Vector3.new(0, 1.6, 0) }) do
		local probe = spot + off
		local hit = Workspace:Raycast(headPos, probe - headPos, blk.params)
		if hit and hit.Distance < (probe - headPos).Magnitude - 0.05 then
			score += 45
		end
	end
	for _, head in ipairs(heads) do
		if Workspace:Raycast(head, spot - head, blk.params) == nil then
			score -= 35
		end
	end
	if Workspace:Raycast(headPos, spot - headPos, worldParams) then
		score += 10
	end
	score -= (targetPos - spot).Magnitude * 1.2
	if spotShieldDir then
		local d = spot - headPos
		if d.Magnitude > 0.001 then
			score += -spotShieldDir:Dot(d.Unit) * 30
		end
	end
	return score
end

-- 8143
local function spotCandidates(part)
	if not opt("RageSmart", true) then
		return nil
	end
	local char, targetPos = part.Parent, part.Position
	local headPart = char and (ctx.findTargetPart(char, "Head") or char:FindFirstChild("Head"))
	local headPos = (headPart or part).Position
	local minD = opt("RageSpotMin", 3)
	local maxD = math.max(minD + 1, opt("RageSpotMax", 14))
	local blk = ctx.rageBlockers()
	local exclude = {}
	for _, plr in ipairs(ctx.playerList or {}) do
		if plr.Character then
			exclude[#exclude + 1] = plr.Character
		end
	end
	exclude[#exclude + 1] = Workspace.CurrentCamera
	worldParams.FilterDescendantsInstances = exclude
	local heads = nearestEnemyHeads(char, targetPos)
	local walls = opt("RageWalls", true)
	spotShieldDir, spotShieldAngle = shieldDir(char)
	spotMelee = meleeThreats()
	local out = {}
	local function add(pos, bonus)
		local s = scoreSpot(pos, targetPos, headPos, heads)
		if s then
			out[#out + 1] = { pos = pos, score = s + bonus }
		end
	end
	for _, dir in ipairs(SPOT_DIRS) do
		local hit = Workspace:Raycast(targetPos, dir * maxD, blk.params)
		if hit and walls and hit.Distance >= 1 and hit.Instance.Name ~= "Barriers" then
			hugParams.FilterDescendantsInstances = { hit.Instance }
			local back = Workspace:Raycast(hit.Position + dir * 12, -dir * 12, hugParams)
			local thick = back and (back.Position - hit.Position).Magnitude or 12
			if thick >= 0.8 then
				add(hit.Position + dir * math.min(thick * 0.5, 2.5), 25)
			end
		end
		local reach = hit and math.min(hit.Distance - 1.5, maxD) or maxD
		if reach >= minD then
			add(targetPos + dir * rng:NextNumber(minD, reach), 0)
		end
	end
	return out
end

-- Spot memory. INFERRED: "note visited" (14553.A) and "recently visited?" (4144.i)
-- are VM-only. 2 s TTL, 2 stud radius.
local visitedSpots = {}
local function noteVisited(pos)
	visitedSpots[#visitedSpots + 1] = { pos = pos, at = os.clock() }
	while #visitedSpots > 32 do
		table.remove(visitedSpots, 1)
	end
end
local function recentlyVisited(pos)
	local now = os.clock()
	for _, v in ipairs(visitedSpots) do
		if now - v.at < 2 and (v.pos - pos).Magnitude < 2 then
			return true
		end
	end
	return false
end

-- 4144
local function pickSpot(cands)
	if #cands == 0 then
		return nil
	end
	table.sort(cands, function(a, b)
		return a.score > b.score
	end)
	local fresh = {}
	for _, c in ipairs(cands) do
		if not recentlyVisited(c.pos) then
			fresh[#fresh + 1] = c
		end
	end
	if #fresh == 0 then
		fresh = cands
	end
	local best, top = fresh[1].score, {}
	for i = 1, math.min(#fresh, 5) do
		if fresh[i].score >= best - 25 then
			top[#top + 1] = fresh[i]
		end
	end
	return top[rng:NextInteger(1, #top)].pos
end

-- 1250
local function spotStillValid(spotPos, part, threats)
	if not hasLoS(spotPos, part.Position) then
		return false
	end
	local dir, angle = shieldDir(part.Parent)
	if dir and shieldBlocked(dir, part.Position, spotPos, angle) then
		return false
	end
	if #threats > 0 and meleeNear(spotPos, threats) then
		return false
	end
	return true
end

-- 14553: per-target candidate cache (0.5 s TTL, 0.25 s backoff when empty)
local spotCache, spotCacheTarget, spotCacheAt, spotEmptyAt = nil, nil, -1e9, -1e9
local function spotFor(part)
	local now = os.clock()
	if not (spotCache and spotCacheTarget == part and now - spotCacheAt < 0.5) then
		if spotCacheTarget == part and now - spotEmptyAt < 0.25 then
			return nil
		end
		spotCache, spotCacheTarget, spotCacheAt = spotCandidates(part), part, now
		if not spotCache or #spotCache == 0 then
			spotEmptyAt = now
			return nil
		end
	end
	local threats, valid = meleeThreats(), {}
	for _, c in ipairs(spotCache) do
		if spotStillValid(c.pos, part, threats) then
			valid[#valid + 1] = c
		end
	end
	local pos = pickSpot(valid)
	if not pos then
		spotCacheAt = -1e9
		return nil
	end
	noteVisited(pos)
	return CFrame.lookAt(pos, part.Position)
end

-- 8844
local hopAt = 0
local function hop(part, force, quick)
	local now = os.clock()
	if not force and hideSpot then
		local every = quick and 0 or opt("RageHopMs", 600)
		local due = every > 0 and now - hopAt >= every / 1000
		if not due and spotStillValid(hideSpot.Position, part, meleeThreats()) then
			return
		end
	end
	hideSpot, hopAt = spotFor(part), now
end

---------------------------------------------------------------------------
-- 6. rage: positioning
---------------------------------------------------------------------------

-- 12490
local function voidPoint()
	local lo = opt("RageVoidMin", 150) * 1e6
	local hi = lo + opt("RageVoidSpread", 2000) * 1e6
	return Vector3.new(rng:NextNumber(lo, hi), rng:NextNumber(lo, hi), rng:NextNumber(lo, hi))
end

-- 9121
local function attackPose(part)
	if hideSpot then
		return CFrame.new(hideSpot.Position) * CFrame.Angles(0, rageSpin, 0)
	end
	return CFrame.new(part.Position + Vector3.new(0, opt("RageHeight", 12), 0)) * CFrame.Angles(0, rageSpin, 0)
end

-- 12416. Only applyPose(true) counts an arrived frame; under desync only
-- applyPose(true) moves the body at all.
local function applyPose(isFrame)
	if not (rageStartPos and rageMode) then
		return
	end
	local desync = desyncOn()
	if desync and not isFrame then
		return
	end
	local root = getRoot()
	if not root then
		return
	end
	if desync and not desyncSavedCF then
		local real = ctx.solixPendingReal and ctx.solixPendingReal() or nil
		desyncSavedCF, desyncSavedVel = real or root.CFrame, root.AssemblyLinearVelocity
	end
	local cf
	if rageMode == "attack" and attackTarget and attackTarget.Parent then
		cf = attackPose(attackTarget)
		if isFrame then
			arrivedFrames += 1
		end
	elseif rageMode == "void" then
		local drop = ctx.dropVisit
		local solix = ctx.solixHidePose and ctx.solixHidePose(desyncSavedCF or root.CFrame) or nil
		if drop and drop.part.Parent and os.clock() < drop.untilAt then
			cf = CFrame.new(drop.part.Position)
		else
			cf = solix or CFrame.new(voidPoint())
		end
	else
		return
	end
	if desync then
		root.CFrame = CFrame.new(cf.Position) * desyncSavedCF.Rotation
		return
	end
	root.CFrame = cf
	root.AssemblyLinearVelocity = Vector3.zero
	root.AssemblyAngularVelocity = Vector3.zero
end

---------------------------------------------------------------------------
-- 7. rage: target pick
---------------------------------------------------------------------------

-- 12074
local function pickTarget()
	local root = getRoot()
	if not root then
		return nil
	end
	local myPos = root.Position
	local teamCheck, deadCheck, partName = opt("SilentTeamCheck", true), opt("SilentDeadCheck", true), opt("SilentTargetPart", "Head")
	local best, bestD = nil, math.huge
	for _, plr in ipairs(ctx.targets() or {}) do
		if plr ~= LocalPlayer and not (type(plr) == "table" and plr.IsExplosive) then
			local char = plr.Character
			if char and typeof(char) == "Instance" then
				local hum = char:FindFirstChildOfClass("Humanoid")
				local helmet = type(plr) == "table" and plr.IsHelmet == true
				local part = ctx.findTargetPart(char, helmet and "Body" or partName)
				if part and hum and hum.Health > 0
					and ctx.isEnemy(plr, teamCheck) and ctx.isAlive(plr, deadCheck)
					and not isDeflecting(char) and not spawnGrace(plr, char) then
					local d = part.Position - myPos
					local dd = d:Dot(d)
					if dd < bestD then
						bestD, best = dd, part
					end
				end
			end
		end
	end
	return best
end

---------------------------------------------------------------------------
-- 8. rage: fire
---------------------------------------------------------------------------

-- 1636: the real shot. Sends UseItem StartShooting with an aim payload built
-- from the hide spot (or target + RageHeight) looking at the part.
local Utility, EnumLibrary, UseItemRemote = nil, nil, nil
local function realShot(fighter, part)
	if not (Utility and EnumLibrary and UseItemRemote) then
		pcall(function()
			Utility = Utility or require(ReplicatedStorage.Modules.Utility)
			EnumLibrary = EnumLibrary or require(ReplicatedStorage.Modules.EnumLibrary)
			UseItemRemote = UseItemRemote or ReplicatedStorage.Remotes.Replication.Fighter.UseItem
		end)
		if not (Utility and EnumLibrary and UseItemRemote) then
			return false
		end
	end
	local item = fighter.EquippedItem
	if not (item and part and part.Parent) then
		return false
	end
	local ammo = 0
	pcall(function()
		ammo = item:Get("Ammo") or 0
	end)
	if ammo <= 0 then
		return false
	end
	local objectId
	pcall(function()
		objectId = item:Get("ObjectID")
	end)
	if not objectId then
		return false
	end
	if not part.Name:find("Hitbox", 1, true) and ctx.findTargetPart then
		part = ctx.findTargetPart(part.Parent, part.Name:find("Head", 1, true) and "Head" or "Body") or part
	end
	local origin = hideSpot and hideSpot.Position or part.Position + Vector3.new(0, opt("RageHeight", 12), 0)
	-- Shaped like the game's own record (measured 11-24, rivals_ac/PROGRESS.md): \1 = aim ray, \0 = the same ray
	-- + 0.02-0.32 deg spread and a 0.1 stud offset, \3 = the ray/box hit ON the surface rotated to the normal.
	-- Nebula's original sent the same CFrame twice and a point 0.05 of the size inside the box.
	local look = CFrame.lookAt(origin, part.Position)
	local sp = math.rad(0.02 + math.random() * math.random() * 0.3)
	local th = math.random() * math.pi * 2
	local look0 = (look * CFrame.Angles(math.sin(th) * sp, math.cos(th) * sp, 0)) + (look.RightVector * 0.07 - look.UpVector * 0.07)
	local hitLocal
	do
		local cf, half = part.CFrame, part.Size / 2
		local o, d = cf:PointToObjectSpace(look.Position), cf:VectorToObjectSpace(look.LookVector)
		local tmin, tmax, nmin, ok = -math.huge, math.huge, nil, true
		for _, ax in ipairs({ "X", "Y", "Z" }) do
			local oa, da, ha = o[ax], d[ax], half[ax]
			if math.abs(da) < 1e-9 then
				if math.abs(oa) > ha then ok = false break end
			else
				local t1, t2, n = (-ha - oa) / da, (ha - oa) / da, -1
				if t1 > t2 then t1, t2, n = t2, t1, 1 end
				if t1 > tmin then
					tmin = t1
					nmin = Vector3.new(ax == "X" and n or 0, ax == "Y" and n or 0, ax == "Z" and n or 0)
				end
				if t2 < tmax then tmax = t2 end
				if tmin > tmax then ok = false break end
			end
		end
		if ok and nmin and tmin > 0 then
			local hit = cf:PointToWorldSpace(o + d * tmin)
			local normal = cf:VectorToWorldSpace(nmin)
			hitLocal = cf:ToObjectSpace(CFrame.lookAt(hit, hit + normal))
		else
			hitLocal = CFrame.new(0, 0, -half.Z)
		end
	end
	-- camera stream sync (UpdateCameraRotation = 2 signed bytes, round(deg * 255 / 360), pitch then yaw): the server
	-- only knows the camera from this report, so a shot aimed > 1.5 deg away from the real camera reports its own rotation first.
	pcall(function()
		local cam = workspace.CurrentCamera
		local lv = look.LookVector
		if cam and lv:Dot(cam.CFrame.LookVector) < 0.99966 then
			local remote = ReplicatedStorage.Remotes.Replication.Fighter:FindFirstChild("UpdateCameraRotation")
			if remote then
				local p = math.round(math.deg(math.asin(math.clamp(lv.Y, -1, 1))) * 255 / 360)
				local y = math.round(math.deg(math.atan2(-lv.X, -lv.Z)) * 255 / 360)
				remote:FireServer(utf8.char(p % 256) .. utf8.char(y % 256))
			end
		end
	end)
	local payload = {}
	payload[utf8.char(1)] = {
		[utf8.char(0)] = Utility:EncodeCFrame(look0),
		[utf8.char(1)] = Utility:EncodeCFrame(look),
		[utf8.char(2)] = part,
		[utf8.char(3)] = Utility:EncodeCFrame(hitLocal),
	}
	payload[utf8.char(2)] = true
	return (pcall(function()
		UseItemRemote:FireServer(objectId, EnumLibrary:ToEnum("StartShooting"), payload, nil)
	end))
end

-- 6259
local function shootAt(part)
	local fighter = ctx.fighter and ctx.fighter()
	if fighter and part then
		return realShot(fighter, part)
	end
	return false
end

-- 10583: real shot first, then fighter:Input("StartShooting") under identity 2.
local function fire(part)
	local fighter = ctx.fighter and ctx.fighter()
	if not fighter then
		return false
	end
	if part and realShot(fighter, part) then
		return true
	end
	local ok = withIdentity2(function()
		fighter:Input("StartShooting")
	end)
	return ok
end

-- 3357: Kicia fire. One pending shot, confirmed by an ammo drop.
local pendingShot = nil
local function kiciaFire(part, now, dt)
	local ammo, item = ammoAndItem()
	if pendingShot and pendingShot.item ~= item then
		pendingShot = nil
	end
	if pendingShot then
		if ammo and pendingShot.ammo and ammo < pendingShot.ammo then
			local ping = 0.08
			pcall(function()
				ping = LocalPlayer:GetNetworkPing()
			end)
			lastShot, pendingShot = math.max(pendingShot.start, now - ping * 2), nil
			return true
		end
		if now - pendingShot.start > math.max(0.35, shootCooldown()) then
			lastShot, pendingShot = pendingShot.start, nil
			return false
		end
		shootAt(part)
		return true
	end
	local frames = math.clamp(math.floor(opt("RageShootFrames", 2)), 1, 5)
	if now - lastShot < shootCooldown() - frames * (dt or 0.016) then
		return false
	end
	pendingShot = { start = now, ammo = ammo, item = item }
	shootAt(part)
	return true
end

---------------------------------------------------------------------------
-- 9. rage: phase machine
---------------------------------------------------------------------------

-- 14086
local function phaseReset()
	phase.phase = "void"
	phase.fired = 0
	phase.lingered = 0
	phase.confirm = nil
	phase.shielded = false
	phase.noSafe = false
end

-- 7341: void -> arrive -> fire -> linger. Returns the phase name.
local function phaseStep(part, now, dt, ready, swapping)
	local cd = shootCooldown()
	local left = math.max(0, cd - (now - lastShot))
	local reload = reloadRemaining()
	local wait = ready and left or math.max(left, reload or math.huge)
	local frames = math.clamp(math.floor(opt("RageShootFrames", 2)), 1, 5)
	local ammo = ammoAndItem()

	if phase.confirm then
		if ammo and phase.confirm.ammo and ammo < phase.confirm.ammo then
			phase.confirm = nil
		elseif now > phase.confirm.deadline then
			lastShot = now - cd
			phase.confirm = nil
		end
	end
	local hc = phase.hitCheck
	if hc then
		if hc.hum.Parent and hc.hum.Health < hc.hp then
			adaptArrive(true)
			phase.hitCheck = nil
		elseif now > hc.deadline then
			adaptArrive(false)
			phase.hitCheck = nil
		end
	end

	local arrive = arriveTime()
	if phase.phase ~= "void" and swapping then
		phase.phase = "void"
		hideSpot = nil
	end

	if phase.phase == "void" then
		if swapping then
			rageMode = "void"
		elseif now >= phase.nextAt and wait <= arrive then
			hop(part, true)
			local shielded = if hideSpot then false else shieldDir(part.Parent) ~= nil
			if shielded or safeOnlyBlocked() then
				rageMode, phase.shielded, phase.noSafe = "void", shielded, not shielded
			else
				phase.phase, phase.shielded, phase.noSafe = "arrive", false, false
				rageMode, attackTarget, arrivedFrames, attackStart = "attack", part, 0, now
			end
		else
			rageMode = "void"
		end
	end

	if phase.phase == "arrive" then
		attackTarget = part
		hop(part, false, true)
		if safeOnlyBlocked() then
			phase.phase, rageMode, phase.noSafe = "void", "void", true
		end
	end

	if phase.phase == "arrive" then
		local slack = (frames - 1) * (dt or 0.016)
		if arrivedFrames >= 1 and now - attackStart >= arrive and ready and left <= slack then
			phase.phase, phase.fired, lastShot = "fire", 0, now
			local ping = 0.08
			pcall(function()
				ping = LocalPlayer:GetNetworkPing()
			end)
			phase.confirm = { ammo = ammo, deadline = now + ping * 2 + 0.2 }
			local hum = part.Parent and part.Parent:FindFirstChildOfClass("Humanoid")
			if hum and hum.Health > 0 then
				phase.hitCheck = { hum = hum, hp = hum.Health, deadline = now + ping * 2 + 0.25 }
			end
		elseif now - attackStart > arrive + 0.08 then
			phase.phase, hideSpot, rageMode = "void", nil, "void"
			phase.nextAt = now + 0.1
		end
	end

	if phase.phase == "fire" then
		attackTarget = part
		shootAt(part)
		phase.fired += 1
		if phase.fired >= frames then
			phase.phase, phase.lingered = "linger", 0
		end
	elseif phase.phase == "linger" then
		phase.lingered += 1
		if phase.lingered >= opt("RageLinger", 1) then
			phase.phase, hideSpot, rageMode = "void", nil, "void"
			local jitter = opt("RageJitter", true) and opt("RageJitterMs", 40) / 1000 or 0
			phase.nextAt = now + rng:NextNumber(0, jitter)
		end
	end

	pcall(applyPose, false)
	return phase.phase
end

---------------------------------------------------------------------------
-- 10. rage: camera, stop, tick
---------------------------------------------------------------------------

-- Shared touch controls for both free cameras. Kept in one namespace to stay below
-- Luau's per-chunk active-local limit.
ctx.mobileCam = { state = {}, connections = {}, lookDelta = Vector2.zero }
do
	local function makeButton(parent, label, position, stateKey)
		local button = Instance.new("TextButton")
		button.Name = "Nebula_" .. stateKey
		button.AnchorPoint = Vector2.new(0.5, 0.5)
		button.Position = position
		button.Size = UDim2.fromOffset(52, 52)
		button.BackgroundColor3 = Color3.fromRGB(24, 28, 36)
		button.BackgroundTransparency = 0.2
		button.BorderSizePixel = 0
		button.Text = label
		button.TextColor3 = Color3.new(1, 1, 1)
		button.TextSize = 20
		button.Font = Enum.Font.GothamBold
		button.AutoButtonColor = true
		button.Active = true
		button.Parent = parent
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(1, 0)
		corner.Parent = button
		button.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
				ctx.mobileCam.state[stateKey] = true
			end
		end)
		button.InputEnded:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
				ctx.mobileCam.state[stateKey] = false
			end
		end)
		return button
	end

	ctx.mobileCam.start = function()
		if not ctx.isMobile() or ctx.mobileCam.gui then
			return
		end
		local playerGui = LocalPlayer:FindFirstChildOfClass("PlayerGui")
		if not playerGui then
			return
		end
		local gui = Instance.new("ScreenGui")
		gui.Name = "NebulaMobileCamera"
		gui.ResetOnSpawn = false
		gui.IgnoreGuiInset = true
		gui.DisplayOrder = 10000
		gui.Parent = playerGui

		local pad = Instance.new("Frame")
		pad.Name = "MovePad"
		pad.AnchorPoint = Vector2.new(0, 1)
		pad.Position = UDim2.new(0, 18, 1, -24)
		pad.Size = UDim2.fromOffset(164, 164)
		pad.BackgroundTransparency = 1
		pad.Parent = gui

		makeButton(pad, "W", UDim2.new(0.5, 0, 0.18, 0), "forward")
		makeButton(pad, "S", UDim2.new(0.5, 0, 0.82, 0), "back")
		makeButton(pad, "A", UDim2.new(0.18, 0, 0.5, 0), "left")
		makeButton(pad, "D", UDim2.new(0.82, 0, 0.5, 0), "right")

		local vertical = Instance.new("Frame")
		vertical.Name = "VerticalPad"
		vertical.AnchorPoint = Vector2.new(1, 1)
		vertical.Position = UDim2.new(1, -18, 1, -24)
		vertical.Size = UDim2.fromOffset(116, 58)
		vertical.BackgroundTransparency = 1
		vertical.Parent = gui
		makeButton(vertical, "+", UDim2.new(0.25, 0, 0.5, 0), "up")
		makeButton(vertical, "−", UDim2.new(0.75, 0, 0.5, 0), "down")

		ctx.mobileCam.gui = gui
		table.clear(ctx.mobileCam.state)
	end

	ctx.mobileCam.stop = function()
		if ctx.mobileCam.gui then
			ctx.mobileCam.gui:Destroy()
			ctx.mobileCam.gui = nil
		end
		table.clear(ctx.mobileCam.state)
		ctx.mobileCam.lookInput, ctx.mobileCam.lookLast, ctx.mobileCam.lookDelta = nil, nil, Vector2.zero
	end

	ctx.mobileCam.moveVector = function()
		local v = Vector3.zero
		if ctx.mobileCam.state.forward then v += Vector3.new(0, 0, -1) end
		if ctx.mobileCam.state.back then v += Vector3.new(0, 0, 1) end
		if ctx.mobileCam.state.left then v += Vector3.new(-1, 0, 0) end
		if ctx.mobileCam.state.right then v += Vector3.new(1, 0, 0) end
		return v
	end

	ctx.mobileCam.vertical = function()
		return (ctx.mobileCam.state.up and 1 or 0) - (ctx.mobileCam.state.down and 1 or 0)
	end

	ctx.mobileCam.consumeLookDelta = function()
		local delta = ctx.mobileCam.lookDelta
		ctx.mobileCam.lookDelta = Vector2.zero
		return delta
	end

	ctx.mobileCam.connections[#ctx.mobileCam.connections + 1] = UserInputService.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch and ctx.mobileCam.gui and not ctx.menuOpen then
			local camera = Workspace.CurrentCamera
			local width = camera and camera.ViewportSize.X or 0
			local height = camera and camera.ViewportSize.Y or 0
			if input.Position.X >= width * 0.45 and input.Position.Y < height - 110 then
				ctx.mobileCam.lookInput = input
				ctx.mobileCam.lookLast = input.Position
			end
		end
	end)
	ctx.mobileCam.connections[#ctx.mobileCam.connections + 1] = UserInputService.InputChanged:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch and input == ctx.mobileCam.lookInput and ctx.mobileCam.lookLast then
			local current = input.Position
			ctx.mobileCam.lookDelta += current - ctx.mobileCam.lookLast
			ctx.mobileCam.lookLast = current
		end
	end)
	ctx.mobileCam.connections[#ctx.mobileCam.connections + 1] = UserInputService.InputEnded:Connect(function(input)
		if input == ctx.mobileCam.lookInput then
			ctx.mobileCam.lookInput, ctx.mobileCam.lookLast = nil, nil
		end
	end)
end

-- 1115 / 10238: Scriptable free-look while the body is away. Not started under desync.
local rageCamOn, rageCamSavedType, rageCamSavedCF, rageCamYaw, rageCamPitch = false, nil, nil, 0, 0

-- 1115 N[17]. INFERRED: WASD -> local move vector, same layout as the counter camera.
local function wasdVector()
	local v = Vector3.zero
	if UserInputService:IsKeyDown(Enum.KeyCode.W) then
		v += Vector3.new(0, 0, -1)
	end
	if UserInputService:IsKeyDown(Enum.KeyCode.S) then
		v += Vector3.new(0, 0, 1)
	end
	if UserInputService:IsKeyDown(Enum.KeyCode.A) then
		v += Vector3.new(-1, 0, 0)
	end
	if UserInputService:IsKeyDown(Enum.KeyCode.D) then
		v += Vector3.new(1, 0, 0)
	end
	return v
end

local function rageCamStart()
	if rageCamOn or desyncOn() then
		return
	end
	rageCamOn = true
	ctx.mobileCam.start()
	pcall(function()
		local cam = Workspace.CurrentCamera
		rageCamSavedType, rageCamSavedCF = cam.CameraType, cam.CFrame
		local look = cam.CFrame.LookVector
		rageCamYaw = math.atan2(-look.X, -look.Z)
		rageCamPitch = math.asin(math.clamp(look.Y, -1, 1))
		if opt("RageHoldView", true) then
			cam.CameraType = Enum.CameraType.Scriptable
		end
	end)
	pcall(function()
		RunService:BindToRenderStep("\0NBRageCamera", Enum.RenderPriority.Camera.Value, function(dt)
			-- INFERRED: the camera position box is the engaged-position box (010cf), so the
			-- free camera starts where the body was when the ragebot engaged.
			if not rageStartPos or not opt("RageHoldView", true) then
				return
			end
			dt = dt or 0.016
			local cam = Workspace.CurrentCamera
			local sens = opt("RageCamSens", 30) / 100
			local delta = ctx.isMobile() and ctx.mobileCam.consumeLookDelta() or UserInputService:GetMouseDelta()
			rageCamYaw -= delta.X * 0.004 * sens * 10
			rageCamPitch = math.clamp(rageCamPitch - delta.Y * 0.004 * sens * 10, math.rad(-88), math.rad(88))
			local rot = CFrame.Angles(0, rageCamYaw, 0) * CFrame.Angles(rageCamPitch, 0, 0)
			local move = wasdVector() + ctx.mobileCam.moveVector()
			local up = (UserInputService:IsKeyDown(Enum.KeyCode.Space) and 1 or 0)
				- (UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) and 1 or 0) + ctx.mobileCam.vertical()
			local speed = opt("RageCamSpeed", 40)
			if UserInputService:IsKeyDown(Enum.KeyCode.LeftShift) then
				speed *= 2.5
			end
			if move.Magnitude > 0 then
				rageStartPos += rot:VectorToWorldSpace(move) * speed * dt
			end
			if up ~= 0 then
				rageStartPos += Vector3.new(0, up, 0) * speed * dt
			end
			cam.CFrame = CFrame.new(rageStartPos) * rot
		end)
	end)
end

local function rageCamStop()
	if not rageCamOn then
		return
	end
	rageCamOn = false
	ctx.mobileCam.stop()
	pcall(function()
		RunService:UnbindFromRenderStep("\0NBRageCamera")
	end)
	pcall(function()
		local cam = Workspace.CurrentCamera
		if cam.CameraType == Enum.CameraType.Scriptable then
			cam.CameraType = rageCamSavedType or Enum.CameraType.Custom
			if rageCamSavedCF then
				cam.CFrame = rageCamSavedCF
			end
			if not cam.CameraSubject then
				local hum = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
				if hum then
					cam.CameraSubject = hum
				end
			end
		end
	end)
	rageCamSavedType, rageCamSavedCF = nil, nil
end

-- 6551: put a stray Scriptable camera back unless hold-view (without desync) owns it.
local rageCamRestoreType = nil
local function rageCamRestore()
	local cam = Workspace.CurrentCamera
	if ctx.rageActive and opt("RageHoldView", true) and not opt("RageDesync", true) then
		rageCamRestoreType = nil
		return
	end
	pcall(function()
		if cam.CameraType == Enum.CameraType.Scriptable then
			local t = rageCamRestoreType
			cam.CameraType = if t and t ~= Enum.CameraType.Scriptable then t else Enum.CameraType.Custom
			local hum = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
			if hum then
				cam.CameraSubject = hum
			end
		end
	end)
	rageCamRestoreType = nil
end

-- 4136
local function rageStop()
	rageMode, attackDeadline, attackTarget, arrivedFrames, lastFired, attackItem, hideSpot = nil, 0, nil, 0, nil, nil, nil
	phaseReset()
	rageCamStop()
	ctx.rageActive = false
	noTargetSince = nil
	pcall(function()
		ctx.Fire.syncRate()
	end)
	if ctx.SILENT then
		ctx.SILENT.targetPart, ctx.SILENT.canShoot, ctx.SILENT.currentTarget = nil, false, nil
	end
	local root = getRoot()
	if desyncSavedCF then
		if root then
			pcall(function()
				root.CFrame = desyncSavedCF
			end)
		end
		desyncSavedCF, desyncSavedVel, rageStartCF = nil, nil, nil
	elseif desyncOn() then
		rageStartCF = nil
	end
	if rageStartCF and root then
		pcall(function()
			root.CFrame = rageStartCF
			root.AssemblyLinearVelocity = Vector3.zero
		end)
	end
	rageStartCF, rageStartPos, rageStatus = nil, nil, "off"
end
ctx.rageStop = rageStop
ctx.rageNote = function()
	return rageStatus
end

local function clearSilent()
	if ctx.SILENT then
		ctx.SILENT.targetPart, ctx.SILENT.canShoot, ctx.SILENT.currentTarget = nil, false, nil
	end
end

local function engage(root)
	rageStartCF = root.CFrame
	rageStartPos, rageSpin = root.Position, 0
	ctx.rageActive = true
	rageCamStart()
end

-- 12135: the rage tick. Call every Heartbeat with dt.
local function rageTick(dt)
	dt = dt or 0.016
	if not opt("RageOn", false) then
		rageStarted = false
		if rageStartPos then
			rageStop()
		end
		return
	end
	-- host hook (standalone: nil). Returns a status string while another system owns the body.
	local blockedBy = ctx.rageBlocked and ctx.rageBlocked()
	if blockedBy then
		rageStarted = false
		if rageStartPos then
			rageStop()
		end
		rageStatus = blockedBy
		return
	end
	if ctx.keyBound("RageKey") and not keyHeld("RageKey") then
		rageStarted = false
		if rageStartPos then
			rageStop()
		end
		local bind = cfg.RageKey
		local key = type(bind) == "table" and bind.Key or "?"
		rageStatus = "hold " .. (tostring(key):gsub("^Enum%.KeyCode%.", "")) .. " to run"
		return
	end
	if ctx.counterOn and ctx.counterOn() and ctx.counterStop then
		pcall(ctx.counterStop, true)
	end
	if not rageStarted then
		rageStarted = true
		if opt("RageAutoEquip", true) and ctx.equipSlot then
			ctx.equipSlot(opt("RageWeapon", "Primary") == "Secondary" and 2 or 1)
		end
	end
	pcall(autoSwap)

	local root = getRoot()
	if not root then
		if rageStartPos then
			rageStop()
		end
		rageStatus = "no character"
		return
	end

	local target, voidOn = pickTarget(), opt("RageVoid", true)
	if not target then
		if voidOn then
			noTargetSince = nil
			if not rageStartPos then
				engage(root)
			end
			clearSilent()
			rageMode, attackDeadline, hideSpot = "void", 0, nil
			phaseReset()
			pcall(applyPose, false)
			rageStatus = "nobody in range - in the void"
			return
		end
		rageMode = nil
		if rageStartPos then
			noTargetSince = noTargetSince or os.clock()
			if os.clock() - noTargetSince > 0.5 then
				rageStop()
				rageStatus = "nobody left"
				return
			end
			if not desyncOn() then
				pcall(function()
					root.AssemblyLinearVelocity = Vector3.zero
				end)
			end
			rageStatus = "holding, nobody in range"
			return
		end
		rageStatus = "nobody in range"
		return
	end

	noTargetSince = nil
	if not rageStartPos then
		engage(root)
		pcall(function()
			ctx.Fire.syncRate()
		end)
	end
	if ctx.SILENT then
		ctx.SILENT.targetPart = target
		ctx.SILENT.canShoot = true
		ctx.SILENT.currentTarget = ctx.getPlayerFromPart and ctx.getPlayerFromPart(target) or nil
	end
	local name = (target.Parent and target.Parent.Name or "target"):sub(1, 14)

	local myHp, topHp = leadHide()
	if holdingUtility() or myHp then
		hideSpot, attackTarget = nil, nil
		phaseReset()
		clearSilent()
		rageMode = voidOn and "void" or nil
		pcall(applyPose, false)
		local msg = myHp and ("ahead %d vs %d HP - securing the round"):format(math.floor(myHp), math.floor(topHp)) or "holding a utility"
		rageStatus = voidOn and msg .. " - in the void" or msg
		return
	end

	if voidOn then
		local now = os.clock()
		rageSpin = (rageSpin + math.rad(opt("RageSpinSpeed", 360)) * dt) % (math.pi * 2)
		local ready = readyToFire()
		local cdOk = now - lastShot >= shootCooldown() and cooldownElapsed()
		local item
		pcall(function()
			item = ctx.fighter and ctx.fighter().EquippedItem
		end)
		local equipping = false
		pcall(function()
			equipping = item ~= nil and item:IsEquipping() == true
		end)
		local busy = equipping or ctx.equipBusy and ctx.equipBusy()
		local swapping = busy or rageMode == "attack" and attackItem ~= nil and item ~= attackItem
		local kicia = opt("RageKiciaFire", true)
		local arrive = arriveTime()
		local reload = kicia and not ready and reloadRemaining() or nil
		local reloadSoon = reload ~= nil and reload <= arrive
		local between = opt("RageVoidMode", "Between every shot") == "Between every shot"

		if kicia and between then
			local ph = phaseStep(target, now, dt, ready, swapping)
			if ph == "void" then
				rageStatus = swapping and "swapping weapon - in the void"
					or phase.shielded and ("%s has a shield up - waiting in the void"):format(name)
					or phase.noSafe and "no safe spot (melee in reach) - waiting in the void"
					or ("in the void, next shot in %.2fs (arrive %dms)"):format(math.max(0, shootCooldown() - (now - lastShot)), math.floor(arriveTime() * 1000))
			elseif ph == "arrive" then
				rageStatus = ("arriving at %s%s"):format(name, hideSpot and "" or " (above)")
			else
				rageStatus = ("shooting %s"):format(name)
			end
			return
		end

		-- void mode without the phase machine
		if phase.phase ~= "void" then
			phaseReset()
		end
		local wantShot = rageMode ~= "attack" and (ready or reloadSoon)
		if wantShot and (cdOk or kicia) and not swapping then
			hop(target, true)
		end
		local blocked = rageMode ~= "attack" and not hideSpot and (shieldDir(target.Parent) ~= nil or safeOnlyBlocked())
		if wantShot and (cdOk or kicia) and not swapping and not blocked then
			rageMode, attackTarget, arrivedFrames, attackItem, lastFired, attackStart = "attack", target, 0, item, nil, now
			attackDeadline = now + arrive * 2 + 1
		end
		if rageMode == "attack" then
			hop(target, false)
			if safeOnlyBlocked() then
				rageMode, lastFired, attackItem = "void", nil, nil
			end
		end
		if rageMode == "attack" then
			attackTarget = target
			pcall(applyPose, false)
			if arrivedFrames >= 1 and now - attackStart >= arrive and ready then
				if kicia then
					if kiciaFire(target, now, dt) then
						lastFired = now
					end
				elseif cdOk then
					lastShot = now
					fire(target)
					lastFired = now
				end
			end
			local left = shootCooldown() - (now - lastShot)
			local done = between and lastFired and now - lastFired >= arrive and left > arrive
			if not between and lastFired then
				attackDeadline = now + 5
			end
			local bail = (between and not ready or magEmpty()) and not reloadSoon
			if done or bail or swapping or now >= attackDeadline then
				rageMode, lastFired, attackItem, hideSpot = "void", nil, nil, nil
				pcall(applyPose, false)
			end
			rageStatus = ("shooting %s"):format(name)
		else
			rageMode = "void"
			pcall(applyPose, false)
			rageStatus = swapping and "swapping weapon - in the void"
				or ready and ("in the void, next shot in %.2fs"):format(math.max(0, shootCooldown() - (now - lastShot)))
				or "reloading - in the void"
		end
		return
	end

	-- hover mode (RageVoid off)
	local prevMode = rageMode
	rageMode = nil
	if desyncOn() then
		local now = os.clock()
		rageSpin = (rageSpin + math.rad(opt("RageSpinSpeed", 360)) * dt) % (math.pi * 2)
		if not readyToFire() then
			rageStatus = "reloading - with you on the ground"
			return
		end
		if attackTarget ~= target or prevMode ~= "attack" then
			attackStart, arrivedFrames = now, 0
			hop(target, true)
		else
			hop(target, false)
		end
		if safeOnlyBlocked() then
			rageStatus = "no safe spot - not attacking"
			return
		end
		rageMode, attackTarget = "attack", target
		if arrivedFrames >= 1 and now - attackStart >= arriveTime() then
			if opt("RageKiciaFire", true) then
				kiciaFire(target, now, dt)
			elseif now - lastShot >= shootCooldown() and cooldownElapsed() then
				lastShot = now
				fire(target)
			end
		end
		rageStatus = ("over %s, %dst up (desync)"):format(name, math.floor(opt("RageHeight", 12)))
		return
	end
	if os.clock() - lastShot >= shootCooldown() and cooldownElapsed() and readyToFire() then
		lastShot = os.clock()
		fire(target)
	end
	if not readyToFire() then
		pcall(function()
			root.CFrame = rageStartCF
			root.AssemblyLinearVelocity = Vector3.zero
		end)
		rageStatus = "reloading - back on the ground"
		return
	end
	rageSpin = (rageSpin + math.rad(opt("RageSpinSpeed", 360)) * dt) % (math.pi * 2)
	local pos = target.Position + Vector3.new(0, opt("RageHeight", 12), 0)
	pcall(function()
		root.CFrame = CFrame.new(pos) * CFrame.Angles(0, rageSpin, 0)
		root.AssemblyLinearVelocity = Vector3.zero
	end)
	rageStatus = ("over %s, %dst up"):format(name, math.floor(opt("RageHeight", 12)))
end

---------------------------------------------------------------------------
-- 11. counter: classify
---------------------------------------------------------------------------

-- Counter state (slot letters of 10278 / 190 / 5185).
local ctrRunning = false -- 10278 t
local ctrStatus = "off" -- x
local ctrMode = nil -- z   mode locked at start
local ctrStartedAt = 0 -- A
local ctrStartCF, ctrStartCF2 = nil, nil -- P, p
local ctrVoidPhase = 1 -- W
local ctrPhaseAt = 0 -- J
local ctrHopAt = 0 -- m
local ctrLegitArmBase = 0 -- _   (writer not lifted; stays 0)
local ctrEnemyCount = 0 -- O
local ctrTarget = nil -- n
local ctrTargetKind = "waiting" -- V
local legitStayAt, legitStayOn = 0, false -- 190 s, t
local botStayAt, botStayOn = 0, false -- 190 I, x
local autoshoot = { hooked = false, running = false, fighter = nil } -- q

-- 14980 Y / 190 W: per-player tracks { centre, status, normalAt }
local tracks = {}

-- centre writer. INFERRED (VM-only): the player's spawn position, seeded from the
-- first sane HumanoidRootPart position after CharacterAdded, or lazily on first
-- classification. Legits stay within 250 studs per axis of it; a void-parked
-- ragebot does not.
local function sanePos(p)
	return p.Y > -5000 and math.abs(p.X) < 1e5 and math.abs(p.Y) < 1e5 and math.abs(p.Z) < 1e5
end
local function seedCentre(plr)
	local t = tracks[plr]
	if not t then
		t = { normalAt = os.clock() }
		tracks[plr] = t
	end
	if t.centre then
		return t
	end
	local char = plr.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if root and sanePos(root.Position) then
		t.centre = root.Position
	end
	return t
end

-- 12007
local function underMap(pos)
	return pos.Y < -5000
end

-- 14980: "Legit" | "RAGEBOT" | "waiting" | "unknown"
local function classifyPlayer(plr, now)
	if type(plr) == "table" and plr.IsZombie then
		return "Legit"
	end
	local t = seedCentre(plr)
	if not t.centre then
		return "waiting"
	end
	local char = plr.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not root then
		return "unknown"
	end
	local d = root.Position - t.centre
	if math.abs(d.X) > 250 or math.abs(d.Y) > 250 or math.abs(d.Z) > 250 then
		t.status = "RAGEBOT"
		t.normalAt = now
	elseif t.status ~= "Legit" then
		if now - t.normalAt >= 0.6 then
			t.status = "Legit"
		end
	else
		t.normalAt = now
	end
	return t.status
end

-- 15891: legits, bots, count
local function classifyAll(now)
	local teamCheck, deadCheck = opt("CtrTeamCheck", true), opt("CtrDeadCheck", true)
	local legits, bots, count = {}, {}, 0
	for _, plr in ipairs(ctx.targets() or {}) do
		if plr ~= LocalPlayer and ctx.isEnemy(plr, teamCheck) and ctx.isAlive(plr, deadCheck) then
			local char = plr.Character
			local root = char and char:FindFirstChild("HumanoidRootPart")
			if root and not underMap(root.Position) and not (ctx.skipProtected and ctx.skipProtected(char)) then
				count += 1
				local kind = classifyPlayer(plr, now)
				if kind == "Legit" then
					legits[#legits + 1] = plr
				elseif kind == "RAGEBOT" then
					bots[#bots + 1] = plr
				end
			end
		end
	end
	return legits, bots, count
end

-- 9814: (legit target or nil, legit count)
local function pickLegit(list)
	local n = #list
	if n == 0 then
		return nil, 0
	end
	if n > math.floor(opt("CtrMaxLegits", 1)) then
		return nil, n
	end
	if n == 1 then
		return list[1], n
	end
	local prio = opt("CtrPriority", "Lowest health")
	if prio == "Random" then
		return list[math.random(1, n)], n
	end
	if prio == "A to Z" or prio == "Z to A" then
		local az, best = prio == "A to Z", list[1]
		for i = 2, n do
			local a, b = list[i].Name:lower(), best.Name:lower()
			if (az and a < b) or (not az and a > b) then
				best = list[i]
			end
		end
		return best, n
	end
	local lowest, best = math.huge, nil
	for i = 1, n do
		local hum = list[i].Character and list[i].Character:FindFirstChildOfClass("Humanoid")
		local hp = hum and hum.Health or math.huge
		if hp < lowest then
			lowest, best = hp, list[i]
		end
	end
	return best or list[1], n
end

---------------------------------------------------------------------------
-- 12. counter: UE engage, melee, Kicia/Solix
---------------------------------------------------------------------------

-- 4123: park at Y = 10000, pitched
local function park(root)
	root.CFrame = CFrame.new(root.Position.X, 10000, root.Position.Z) * CFrame.Angles(-math.pi / 2, 0, 0)
	root.AssemblyLinearVelocity = Vector3.zero
	root.AssemblyAngularVelocity = Vector3.zero
end

-- 6828
local function noclipChar(char)
	for _, d in ipairs(char:GetDescendants()) do
		if d:IsA("BasePart") and d.CanCollide then
			ctx.noCollide(d)
		end
	end
end

-- 190: UE engage. Cycles stay/gap on the target, otherwise hides in its own void.
local function ueEngage(now, dt, target, isLegit)
	local root = getHRP()
	local char = getCharacter()
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not (root and hum) then
		return
	end
	noclipChar(char)
	pcall(function()
		hum.PlatformStand = true
		hum.WalkSpeed = 0
	end)

	if target then
		local tRoot = target.Character and target.Character:FindFirstChild("HumanoidRootPart")
		if tRoot then
			local stay = (isLegit and opt("CtrLegitStay", 35) or opt("CtrBotStay", 35)) / 100
			local gap = (isLegit and opt("CtrLegitGap", 50) or opt("CtrBotGap", 50)) / 100
			local lead = isLegit and opt("CtrLegitLead", 6) or opt("CtrBotLead", 6)
			local at, on
			if isLegit then
				at, on = legitStayAt, legitStayOn
			else
				at, on = botStayAt, botStayOn
			end
			if on then
				if now - at >= stay then
					pcall(park, root)
					on, at = false, now
				end
			elseif now - at >= gap then
				on, at = true, now
			end
			if isLegit then
				legitStayOn, legitStayAt = on, at
			else
				botStayOn, botStayAt = on, at
			end
			if on then
				local pos = tRoot.Position
				local vel = tRoot.AssemblyLinearVelocity
				if vel.Magnitude > 0.5 then
					pos += vel.Unit * lead
				end
				if underMap(pos) then
					pcall(park, root)
					ctrStatus = "target went under the map"
					return
				end
				pcall(function()
					root.CFrame = CFrame.new(pos + Vector3.new(0, 0, 1), pos + tRoot.CFrame.LookVector) * CFrame.Angles(-math.pi / 2, 0, 0)
					root.AssemblyLinearVelocity = Vector3.zero
				end)
				ctrStatus = ("on %s"):format(target.Name:sub(1, 14))
				return
			end
			pcall(park, root)
			ctrStatus = ("waiting on %s"):format(target.Name:sub(1, 14))
			return
		end
	end

	-- idle void
	local elapsed = now - ctrPhaseAt
	if ctrVoidPhase == 1 then
		if elapsed >= 15 then
			ctrVoidPhase, ctrPhaseAt = 2, now
		else
			pcall(function()
				root.AssemblyLinearVelocity = Vector3.new(0, opt("CtrVoidSpeed", 3000), 0)
			end)
			if now - ctrHopAt >= 10 then
				ctrHopAt = now
				pcall(function()
					root.CFrame = CFrame.new(root.Position + Vector3.new(math.random(-2500, 2500), math.random(500, 1200), math.random(-2500, 2500))) * CFrame.Angles(-math.pi / 2, 0, 0)
				end)
			end
		end
	else
		local floorY = root.Position.Y - 1000
		if target and tracks[target] and tracks[target].centre then
			floorY = tracks[target].centre.Y
		end
		local y = root.Position.Y
		pcall(function()
			root.CFrame = CFrame.new(root.Position.X, y - (y - floorY) * 0.5, root.Position.Z) * CFrame.Angles(-math.pi / 2, 0, 0)
		end)
		ctrVoidPhase, ctrPhaseAt, ctrHopAt = 1, now, now
	end
	ctrStatus = "in the void"
end

-- 5497: keep the melee (slot 3) equipped every CtrMeleeEvery
local meleeAt = 0
local function meleeTick(now)
	if not opt("CtrMelee", true) then
		return
	end
	if now - meleeAt < opt("CtrMeleeEvery", 30) / 100 then
		return
	end
	meleeAt = now
	if ctx.equipSlot and ctx.isEquipped then
		if not ctx.isEquipped(3) then
			ctx.equipSlot(3)
		end
		return
	end
	if ctx.menuOpen then
		return
	end
	task.spawn(function()
		keyTap(3)
	end)
end

-- 12880: StartShooting every tick while autoshoot.running
local function autoshootTick()
	if not autoshoot.running then
		return
	end
	local fighter = autoshoot.fighter
	if not fighter then
		fighter = ctx.fighter and ctx.fighter()
		if not fighter then
			return
		end
		autoshoot.fighter = fighter
	end
	if not fighter.EquippedItem then
		return
	end
	local ok = withIdentity2(function()
		fighter:Input("StartShooting")
	end)
	if not ok then
		autoshoot.fighter = nil
	end
end

-- 11013
local function counterBase(root)
	if typeof(ctx.counterBase) == "Vector3" then
		return ctx.counterBase
	end
	if LocalPlayer.RespawnLocation then
		return LocalPlayer.RespawnLocation.Position
	end
	local spawn = Workspace:FindFirstChildOfClass("SpawnLocation")
	if spawn then
		return spawn.Position
	end
	return root and root.Position or Vector3.new(0, 10, 0)
end

-- 6816: cycle length, fly length (seconds)
local function ksTiming()
	local cycle = math.max(opt("CtrKiciaCycleMs", 50), 5) / 1000
	return cycle, math.min(opt("CtrKiciaFlyMs", 25) / 1000, cycle * 0.95)
end

-- 1919: Solix buried-spot list (up to 16 from 60 rays)
local solix = { last = nil, list = {}, spawn = nil }
local function solixBuild(spawn)
	solix.spawn = spawn
	solix.list = {}
	local blk = ctx.rageBlockers and ctx.rageBlockers()
	local params = blk and blk.params
	if not params then
		return
	end
	local depth, radius, r = opt("CtrKiciaDepth", 6), opt("CtrKiciaRadius", 30), Random.new()
	for _ = 1, 60 do
		if #solix.list >= 16 then
			break
		end
		local ang, dist = r:NextNumber(0, math.pi * 2), r:NextNumber(4, math.max(radius, 5))
		local from = spawn + Vector3.new(math.cos(ang) * dist, 8, math.sin(ang) * dist)
		local ok, hit = pcall(function()
			return Workspace:Raycast(from, Vector3.new(0, -30, 0), params)
		end)
		if ok and hit and hit.Normal.Y > 0.7 then
			local pos = hit.Position - Vector3.new(0, depth, 0)
			if not ctx.rageSpotSafe or ctx.rageSpotSafe(pos) then
				solix.list[#solix.list + 1] = pos
			end
		end
	end
end

-- 10450: where to sit during the stop phase
local function stopSpot(spawn)
	local kicia = spawn - Vector3.new(0, opt("CtrKiciaDepth", 6), 0)
	if ctrMode ~= "Solix counter" then
		return kicia
	end
	if solix.spawn ~= spawn then
		solixBuild(spawn)
	end
	local n = #solix.list
	if n == 0 then
		return kicia
	end
	local i = math.random(1, n)
	if n > 1 and i == solix.last then
		i = i % n + 1
	end
	solix.last = i
	return solix.list[i]
end

-- 11273
local ks = { t0 = 0, boostAt = 0, fly = Vector3.zero, spawn = Vector3.zero, stopIdx = nil, stop = nil }
local function ksInit(root, now)
	ks.t0 = now
	ks.boostAt = now
	ks.fly = root.Position
	ks.spawn = counterBase(root)
	ks.stopIdx = nil
	ks.stop = nil
	local char = getCharacter()
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.AutoRotate = false
	end
end

-- 16340: fly phase (climb, zig-zag, boosts) then sit buried for the rest of the cycle
local function ksTick(dt)
	if not ctrRunning or (ctrMode ~= "Kicia counter" and ctrMode ~= "Solix counter") then
		return
	end
	local root = getHRP()
	if not root then
		return
	end
	local now = os.clock()
	local t = now - ks.t0
	local cycle, fly = ksTiming()
	local flying = t % cycle < fly
	if now >= ks.boostAt then
		if flying then
			ks.fly = ks.fly + Vector3.new(0, opt("CtrKiciaBoost", 100000), 0)
		end
		ks.boostAt = now + opt("CtrKiciaBoostMs", 600) / 1000
	end
	if flying then
		local zig = math.cos(t * opt("CtrKiciaZigFreq", 8)) * opt("CtrKiciaZigAmp", 400) * dt
		ks.fly = ks.fly + Vector3.new(zig, opt("CtrKiciaFlySpeed", 15000) * dt, 0)
		root.CFrame = CFrame.new(ks.fly) * CFrame.Angles(-math.pi / 2, 0, 0)
	else
		local idx = math.floor(t / cycle)
		if idx ~= ks.stopIdx or not ks.stop then
			ks.stopIdx, ks.stop = idx, stopSpot(ks.spawn)
		end
		root.CFrame = CFrame.new(ks.stop) * CFrame.Angles(math.pi / 2, 0, 0)
	end
	root.AssemblyLinearVelocity = Vector3.zero
end

-- 8995
local function ksStatus()
	local root = getHRP()
	local y = root and root.Position.Y or 0
	ctrStatus = ("height %s"):format(y >= 1e6 and ("%.1fM"):format(y / 1e6) or ("%d"):format(y))
end

---------------------------------------------------------------------------
-- 13. counter: camera, HUD, markers, stop, controller
---------------------------------------------------------------------------

-- 9149 / 3064: free camera "\0NBCounterCam"
local ctrCamOn, ctrCamSavedType, ctrCamCF = false, nil, nil
local ctrCamRot = { pitch = 0, yaw = 0 }
local function ctrCamStart()
	if ctrCamOn then
		return
	end
	ctrCamOn = true
	ctx.mobileCam.start()
	pcall(function()
		local cam = Workspace.CurrentCamera
		ctrCamSavedType = cam.CameraType
		ctrCamCF = ctrCamCF or cam.CFrame
		local pitch, yaw = cam.CFrame:ToOrientation()
		ctrCamRot.pitch, ctrCamRot.yaw = pitch, yaw
		cam.CameraType = Enum.CameraType.Scriptable
	end)
	pcall(function()
		RunService:BindToRenderStep("\0NBCounterCam", Enum.RenderPriority.Camera.Value + 10, function(dt)
			if not ctrCamCF then
				return
			end
			dt = dt or 0.016
			local cam = Workspace.CurrentCamera
			if not ctx.isMobile() then
				if ctx.menuOpen then
					if UserInputService.MouseBehavior ~= Enum.MouseBehavior.Default then
						UserInputService.MouseBehavior = Enum.MouseBehavior.Default
					end
				else
					if UserInputService.MouseBehavior ~= Enum.MouseBehavior.LockCenter then
						UserInputService.MouseBehavior = Enum.MouseBehavior.LockCenter
					end
					local delta = UserInputService:GetMouseDelta()
					local sens = 0.004 * opt("CtrCamSens", 1)
					ctrCamRot.yaw -= delta.X * sens
					ctrCamRot.pitch = math.clamp(ctrCamRot.pitch - delta.Y * sens, -1.55, 1.55)
				end
			elseif not ctx.menuOpen then
				local delta = ctx.mobileCam.consumeLookDelta()
				local sens = 0.004 * opt("CtrCamSens", 1)
				ctrCamRot.yaw -= delta.X * sens
				ctrCamRot.pitch = math.clamp(ctrCamRot.pitch - delta.Y * sens, -1.55, 1.55)
			end
			local rot = CFrame.fromOrientation(ctrCamRot.pitch, ctrCamRot.yaw, 0)
			local K = Enum.KeyCode
			local move = Vector3.zero
			if not ctx.menuOpen then
				move += ctx.mobileCam.moveVector()
				if UserInputService:IsKeyDown(K.W) or UserInputService:IsKeyDown(K.Z) then
					move += Vector3.new(0, 0, -1)
				end
				if UserInputService:IsKeyDown(K.S) then
					move += Vector3.new(0, 0, 1)
				end
				if UserInputService:IsKeyDown(K.A) or UserInputService:IsKeyDown(K.Q) then
					move += Vector3.new(-1, 0, 0)
				end
				if UserInputService:IsKeyDown(K.D) then
					move += Vector3.new(1, 0, 0)
				end
			end
			local dir = move.Magnitude > 0 and rot:VectorToWorldSpace(move.Unit) or Vector3.zero
			if not ctx.menuOpen then
				if UserInputService:IsKeyDown(K.Space) then
					dir += Vector3.yAxis
				end
				if UserInputService:IsKeyDown(K.LeftControl) then
					dir -= Vector3.yAxis
				end
				dir += Vector3.yAxis * ctx.mobileCam.vertical()
			end
			local pos = ctrCamCF.Position
			if dir.Magnitude > 0 then
				local speed = opt("CtrCamSpeed", 50)
				if UserInputService:IsKeyDown(K.LeftShift) then
					speed *= 3
				end
				pos += dir.Unit * speed * dt
			end
			ctrCamCF = CFrame.new(pos) * rot
			if cam.CameraType ~= Enum.CameraType.Scriptable then
				cam.CameraType = Enum.CameraType.Scriptable
			end
			cam.CFrame = ctrCamCF
		end)
	end)
end

local function ctrCamStop()
	if not ctrCamOn then
		return
	end
	ctrCamOn = false
	ctx.mobileCam.stop()
	pcall(function()
		RunService:UnbindFromRenderStep("\0NBCounterCam")
	end)
	pcall(function()
		local cam = Workspace.CurrentCamera
		if cam.CameraType == Enum.CameraType.Scriptable then
			cam.CameraType = ctrCamSavedType or Enum.CameraType.Custom
			local char = getCharacter()
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			if hum then
				cam.CameraSubject = hum
			end
		end
	end)
	pcall(function()
		UserInputService.MouseBehavior = Enum.MouseBehavior.Default
	end)
	ctrCamCF = nil
end

-- 6989: Drawing HUD
local hudTitle, hudTarget, hudLine
local function hudEnsure()
	if hudTitle or typeof(Drawing) ~= "table" then
		return hudTitle ~= nil
	end
	local function mk(size)
		local t = Drawing.new("Text")
		t.Size = size
		t.Center = true
		t.Outline = true
		t.Font = 2
		t.Visible = false
		return t
	end
	hudTitle, hudTarget, hudLine = mk(24), mk(18), mk(18)
	return true
end
local function hudTick()
	if not hudEnsure() then
		return
	end
	if not (ctrRunning and opt("CtrHud", true)) then
		hudTitle.Visible, hudTarget.Visible, hudLine.Visible = false, false, false
		return
	end
	local cam = Workspace.CurrentCamera
	local now = os.clock()
	local ph = now * 1.5 % 4
	local colour
	if ph < 1 then
		colour = Color3.fromRGB(140, 0, 255):Lerp(Color3.fromRGB(0, 120, 255), ph)
	elseif ph < 2 then
		colour = Color3.fromRGB(0, 120, 255):Lerp(Color3.fromRGB(255, 255, 255), ph - 1)
	elseif ph < 3 then
		colour = Color3.fromRGB(255, 255, 255):Lerp(Color3.fromRGB(15, 15, 15), ph - 2)
	else
		colour = Color3.fromRGB(15, 15, 15):Lerp(Color3.fromRGB(140, 0, 255), ph - 3)
	end
	local tag = ctrMode == "Kicia counter" and "KICIA" or ctrMode == "Solix counter" and "SOLIX" or "UE"
	hudTitle.Text = ("NEBULA COUNTER [%s]"):format(tag)
	hudTitle.Position = Vector2.new(cam.ViewportSize.X / 2, 125)
	hudTitle.Color = colour
	hudTitle.Visible = true
	local t = ctrTarget
	if t and t.Parent ~= nil then
		hudTarget.Text = ("Target: %s  |  %s  |  Enemies: %d"):format(tostring(t.DisplayName or t.Name), ctrTargetKind, ctrEnemyCount)
		hudTarget.Color = ctrTargetKind == "Legit" and Color3.new(0.2, 1, 0.2) or Color3.new(1, 0.35, 0.35)
		hudTarget.Position = Vector2.new(cam.ViewportSize.X / 2, cam.ViewportSize.Y - 150)
		hudTarget.Visible = true
	else
		hudTarget.Visible = false
	end
	if t then
		hudLine.Text = ("attempt to hit %s"):format(tostring(t.DisplayName or t.Name))
	else
		hudLine.Text = "counter" .. ("."):rep(math.floor(now * 2.5 % 3) + 1)
	end
	hudLine.Color = colour
	hudLine.Position = Vector2.new(cam.ViewportSize.X / 2, cam.ViewportSize.Y - 120)
	hudLine.Visible = true
end

-- 7146 / 6391: Highlight on my character + "YOU <dist>" billboard
local marker = { hl = nil, bb = nil, txt = nil }
local function markersOff()
	if marker.hl then
		marker.hl.Enabled = false
	end
	if marker.bb then
		marker.bb.Enabled = false
	end
end
local function markersTick()
	local char, root = getCharacter(), getHRP()
	if not (char and root and opt("CtrMarker", true)) then
		markersOff()
		return
	end
	if not (marker.hl and marker.hl.Parent) then
		local hl = Instance.new("Highlight")
		hl.Name = "\0"
		hl.FillColor = Color3.fromRGB(150, 60, 255)
		hl.FillTransparency = 0.45
		hl.OutlineColor = Color3.new(1, 1, 1)
		hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
		hl.Parent = Workspace.CurrentCamera
		marker.hl = hl
	end
	if not (marker.bb and marker.bb.Parent) then
		local bb = Instance.new("BillboardGui")
		bb.Name = "\0"
		bb.AlwaysOnTop = true
		bb.LightInfluence = 0
		bb.ResetOnSpawn = false
		bb.Size = UDim2.fromOffset(160, 36)
		bb.StudsOffset = Vector3.new(0, 4, 0)
		local txt = Instance.new("TextLabel")
		txt.BackgroundTransparency = 1
		txt.Size = UDim2.fromScale(1, 1)
		txt.Font = Enum.Font.GothamBold
		txt.TextSize = 15
		txt.TextColor3 = Color3.fromRGB(235, 215, 255)
		txt.TextStrokeTransparency = 0
		txt.Parent = bb
		bb.Parent = LocalPlayer:FindFirstChildOfClass("PlayerGui")
		marker.bb, marker.txt = bb, txt
	end
	if marker.hl.Adornee ~= char then
		marker.hl.Adornee = char
	end
	if marker.bb.Adornee ~= root then
		marker.bb.Adornee = root
	end
	marker.hl.Enabled, marker.bb.Enabled = true, true
	local d = (Workspace.CurrentCamera.CFrame.Position - root.Position).Magnitude
	marker.txt.Text = d < 10000 and ("YOU  %d"):format(d) or d < 1e6 and ("YOU  %.1fk"):format(d / 1000) or ("YOU  %.1fM"):format(d / 1e6)
end

-- 5185
local function counterStop(keepPos)
	if not ctrRunning then
		return
	end
	ctrRunning = false
	autoshoot.running = false -- 3074
	ctrCamStop()
	local char = getCharacter()
	if char then
		local hum = char:FindFirstChildOfClass("Humanoid")
		if hum then
			pcall(function()
				hum.PlatformStand = false
				hum.WalkSpeed = 16
				hum:ChangeState(Enum.HumanoidStateType.GettingUp)
			end)
		end
		if not opt("NoclipOn", false) then
			ctx.restoreCollide()
		end
		local cf = keepPos and (ctrStartCF or ctrStartCF2) or (ctrStartCF2 or ctrStartCF)
		if cf then
			local _, yaw = cf:ToOrientation()
			pcall(function()
				char:PivotTo(CFrame.new(cf.Position) * CFrame.fromOrientation(0, yaw, 0))
			end)
		end
		if hum then
			pcall(function()
				hum.AutoRotate = true
			end)
		end
		local root = getHRP()
		if root then
			pcall(function()
				root.AssemblyLinearVelocity = Vector3.zero
				root.AssemblyAngularVelocity = Vector3.zero
			end)
		end
	end
	ctrStartCF, ctrStartCF2, ctrMode, legitStayOn, botStayOn = nil, nil, nil, false, false
	markersOff()
	ctrStatus = "off"
end
ctx.counterStop = counterStop
ctx.counterOn = function()
	return ctrRunning
end
ctx.counterTarget = function()
	return ctrRunning and ctrTarget or nil
end

-- 10278: the counter controller. Call every Heartbeat with dt.
local function counterTick(dt)
	pcall(hudTick)
	local now = os.clock()
	local on = opt("CtrOn", false)
	local ragePaused = ctx.rageActive or (ctx.rageWanted and ctx.rageWanted())
	if on and ragePaused then
		if ctrRunning then
			counterStop(true)
		end
		ctrStatus = "paused - ragebot is on"
		ctx.say(ctx.ui.CounterStatus, ctrStatus)
		return
	end
	if not on then
		if ctrRunning then
			counterStop()
		end
		ctx.say(ctx.ui.CounterStatus, "off")
		return
	end
	-- host hook (standalone: nil), same contract as ctx.rageBlocked
	local blockedBy = ctx.counterBlocked and ctx.counterBlocked()
	if blockedBy then
		if ctrRunning then
			counterStop()
		end
		ctrStatus = blockedBy
		ctx.say(ctx.ui.CounterStatus, blockedBy)
		return
	end
	local mode = opt("CtrMode", "ue counter")
	if ctrRunning and ctrMode and mode ~= ctrMode then
		ctrStatus = ("restart to switch to %s"):format(mode)
		ctx.say(ctx.ui.CounterStatus, ctrStatus)
		mode = ctrMode
	end
	local root = getHRP()
	if not root then
		ctx.say(ctx.ui.CounterStatus, "no character")
		return
	end
	if not ctrRunning then
		ctrRunning, ctrMode, ctrStartedAt = true, mode, now
		ctrStartCF = root.CFrame
		ctrStartCF2, ctrVoidPhase, ctrPhaseAt, ctrHopAt = root.CFrame, 1, now, now
		if ctrMode == "Kicia counter" or ctrMode == "Solix counter" then
			ksInit(root, now)
		end
		autoshoot.running = opt("CtrAutoShoot", true) -- 3074|7023, see cfg note
		ctrCamStart()
		if ctrMode == "ue counter" then
			pcall(noclipChar, root.Parent)
		end
	end
	if not ragePaused then
		if autoshoot.running then
			pcall(autoshootTick)
		end
		pcall(meleeTick, now)
	end
	if ctrMode == "Kicia counter" or ctrMode == "Solix counter" then
		pcall(ksStatus)
	else
		local legits, bots, count = classifyAll(now)
		local delay, base = opt("CtrLegitDelay", 3), math.max(ctrStartedAt, ctrLegitArmBase)
		local armed = delay <= 0 or now - base >= delay
		ctrEnemyCount = count
		local target, isLegit = nil, false
		if opt("CtrLegits", true) and armed then
			local pick, n = pickLegit(legits)
			if pick then
				target, isLegit = pick, true
			elseif n > math.floor(opt("CtrMaxLegits", 1)) then
				ctrStatus = ("%d legits, over the cap"):format(n)
			end
		end
		if not target and opt("CtrBots", true) and #bots > 0 then
			target, isLegit = bots[1], false
		end
		ctrTarget = target
		ctrTargetKind = target and (isLegit and "Legit" or "RAGEBOT") or "waiting"
		pcall(ueEngage, now, dt, target, isLegit)
		if not armed and ctrStatus == "in the void" then
			ctrStatus = ("legits arm in %.1fs"):format(delay - (now - base))
		end
		if count == 0 then
			ctrStatus = "nobody in the server"
		end
	end
	pcall(markersTick)
	ctx.say(ctx.ui.CounterStatus, ("%s - %s"):format(ctrMode or "?", ctrStatus))
end

---------------------------------------------------------------------------
-- 14. driver
---------------------------------------------------------------------------

-- 3384 spawn times and the centre tracker both hang off CharacterAdded.
local function watchPlayer(plr)
	plr.CharacterAdded:Connect(function(char)
		spawnAt[plr] = os.clock()
		tracks[plr] = nil
		task.defer(function()
			local root = char:WaitForChild("HumanoidRootPart", 5)
			if root then
				task.wait(0.1)
				seedCentre(plr)
			end
		end)
	end)
	plr.CharacterRemoving:Connect(function()
		protectedCache[plr.Character] = nil
	end)
end
for _, plr in ipairs(Players:GetPlayers()) do
	watchPlayer(plr)
end
Players.PlayerAdded:Connect(watchPlayer)
Players.PlayerRemoving:Connect(function(plr)
	spawnAt[plr], tracks[plr], enemyCacheAt[plr], enemyCacheVal[plr] = nil, nil, nil, nil
end)

local connections = {}

-- Heartbeat: rage tick, then the frame call of applyPose (the VM driveRage did
-- this; INFERRED), then the counter.
connections[#connections + 1] = RunService.Heartbeat:Connect(function(dt)
	ctx.playerList = Players:GetPlayers()
	pcall(rageTick, dt)
	pcall(applyPose, true)
	pcall(counterTick, dt)
	pcall(ksTick, dt)
	ctx.say(ctx.ui.RageStatus, rageStatus)
end)

-- INFERRED: with desync on, the body is put back to its real pose before render
-- so the local view stays normal while the replicated position is the pose.
connections[#connections + 1] = RunService.RenderStepped:Connect(function()
	if ctx.rageActive and desyncOn() and desyncSavedCF then
		local root = getRoot()
		if root then
			root.CFrame = desyncSavedCF
			root.AssemblyLinearVelocity = desyncSavedVel or Vector3.zero
		end
		rageCamRestore()
	end
end)

local api = {
	cfg = cfg,
	ctx = ctx,
	rageStop = rageStop,
	counterStop = counterStop,
	status = function()
		return rageStatus, ctrStatus
	end,
	unload = function()
		cfg.RageOn, cfg.CtrOn = false, false
		pcall(rageStop)
		pcall(counterStop)
		for _, c in ipairs(connections) do
			c:Disconnect()
		end
		for _, c in ipairs(ctx.mobileCam.connections) do
			c:Disconnect()
		end
		ctx.mobileCam.stop()
		if hudTitle then
			hudTitle:Remove()
			hudTarget:Remove()
			hudLine:Remove()
		end
		if marker.hl then
			marker.hl:Destroy()
		end
		if marker.bb then
			marker.bb:Destroy()
		end
	end,
}
if getgenv then
	getgenv().NebulaRC = api
end

---------------------------------------------------------------------------
-- 15. Sleepy.gg embed: second menu window built from the menu's own parts
---------------------------------------------------------------------------
-- Loaded by network_rivals.lua from NEBULA_HVH_SOURCE. The host calls
--   api.install({ library = <Sleepy menu library>, flags = <its flags table>,
--                 column = <menu column for the "nebula hvh" section>, GetImage = <icon loader> })
--
-- The window shell copies library:window's layout (196px side bar, sub-tab strip, shadow, info
-- bar) but is parented inside the menu's ScreenGui, so the library's popups (dropdowns, keybind
-- modes) draw over it and it hides with the menu. Tabs, columns, sections and every element come
-- from the library itself (library.tab/column/section/toggle/slider/dropdown/keybind/label), so
-- the window looks like the menu, follows theme presets, and its nebula_* flags save in Sleepy
-- configs. The arming toggles are added to CONFIG_EXCLUDED so a config load never turns them on.

local NOTE = "this should only be used in HVH"

-- Built inside a function: the main chunk is near Luau's 200-local limit.
local function install(opts)
	local library, flags = opts.library, opts.flags
	local GetImage = opts.GetImage or function()
		return ""
	end
	local rgb, dim2, dim, vec2 = Color3.fromRGB, UDim2.new, UDim.new, Vector2.new

	local function icon(name)
		local ok, img = pcall(GetImage, name)
		return ok and img or nil
	end

	local excluded = getgenv and getgenv().CONFIG_EXCLUDED
	if type(excluded) == "table" then
		excluded.nebula_window_open = true
		excluded.nebula_RageOn = true
		excluded.nebula_CtrOn = true
		-- the configs tab's own inputs (name box, list pick, import box)
		excluded.nebula_cfg_name = true
		excluded.nebula_cfg_list = true
		excluded.nebula_cfg_import = true
	end

	local gui = library.items
	local menuMain = library.ui_scale and library.ui_scale.Parent

	-- the menu title carries the live accent colour and the menu font
	local accent, titleFont = rgb(0, 162, 255), nil
	pcall(function()
		for _, d in ipairs(menuMain:GetDescendants()) do
			if d:IsA("TextLabel") and d.RichText and d.TextSize == 30 then
				accent, titleFont = d.TextColor3, d.FontFace
				break
			end
		end
	end)
	local function textProps(props)
		if titleFont then
			props.FontFace = titleFont
		else
			props.Font = Enum.Font.GothamMedium
		end
		return props
	end

	-------------------------------------------------------------------------
	-- window shell (same layout and colours as library:window)
	-------------------------------------------------------------------------
	local W, H = 680, 565
	local win = setmetatable({ items = {} }, library)
	local items = win.items

	items.main = library:create("Frame", {
		Parent = gui,
		Name = "\0",
		Size = dim2(0, W, 0, H),
		Position = dim2(0, 100, 0, 100),
		BorderColor3 = rgb(0, 0, 0),
		BorderSizePixel = 0,
		Active = true,
		Visible = false,
		BackgroundColor3 = rgb(14, 14, 16),
	})
	local uiScale = library:create("UIScale", { Parent = items.main, Scale = 1 })
	library:create("UICorner", { Parent = items.main, CornerRadius = dim(0, 10) })
	library:create("UIStroke", { Parent = items.main, Color = rgb(23, 23, 29), ApplyStrokeMode = Enum.ApplyStrokeMode.Border })

	items.side_frame = library:create("Frame", {
		Parent = items.main,
		Name = "\0",
		BackgroundTransparency = 1,
		BorderColor3 = rgb(0, 0, 0),
		Size = dim2(0, 196, 1, -25),
		BorderSizePixel = 0,
		BackgroundColor3 = rgb(14, 14, 16),
	})
	library:create("Frame", {
		Parent = items.side_frame,
		AnchorPoint = vec2(1, 0),
		Position = dim2(1, 0, 0, 0),
		BorderColor3 = rgb(0, 0, 0),
		Size = dim2(0, 1, 1, 0),
		BorderSizePixel = 0,
		BackgroundColor3 = rgb(21, 21, 23),
	})
	items.button_holder = library:create("Frame", {
		Parent = items.side_frame,
		Name = "\0",
		BackgroundTransparency = 1,
		Position = dim2(0, 0, 0, 60),
		BorderColor3 = rgb(0, 0, 0),
		Size = dim2(1, 0, 1, -60),
		BorderSizePixel = 0,
		BackgroundColor3 = rgb(255, 255, 255),
	})
	library:create("UIListLayout", { Parent = items.button_holder, Padding = dim(0, 5), SortOrder = Enum.SortOrder.LayoutOrder })
	library:create("UIPadding", {
		Parent = items.button_holder,
		PaddingTop = dim(0, 16),
		PaddingBottom = dim(0, 36),
		PaddingRight = dim(0, 11),
		PaddingLeft = dim(0, 10),
	})

	items.title = library:create("TextLabel", textProps({
		Parent = items.side_frame,
		Name = "\0",
		BorderColor3 = rgb(0, 0, 0),
		Text = '<u>nebula</u><font color = "rgb(255, 255, 255)">hvh</font>',
		RichText = true,
		BackgroundTransparency = 1,
		Size = dim2(1, 0, 0, 70),
		TextColor3 = accent,
		BorderSizePixel = 0,
		TextSize = 30,
		BackgroundColor3 = rgb(255, 255, 255),
	}))
	library:apply_theme(items.title, "accent", "TextColor3")

	items.multi_holder = library:create("Frame", {
		Parent = items.main,
		Name = "\0",
		BackgroundTransparency = 1,
		Position = dim2(0, 196, 0, 0),
		BorderColor3 = rgb(0, 0, 0),
		Size = dim2(1, -196, 0, 56),
		BorderSizePixel = 0,
		BackgroundColor3 = rgb(255, 255, 255),
	})
	library:create("Frame", {
		Parent = items.multi_holder,
		AnchorPoint = vec2(0, 1),
		Position = dim2(0, 0, 1, 0),
		BorderColor3 = rgb(0, 0, 0),
		Size = dim2(1, 0, 0, 1),
		BorderSizePixel = 0,
		BackgroundColor3 = rgb(21, 21, 23),
	})

	items.shadow = library:create("ImageLabel", {
		Parent = items.main,
		Name = "\0",
		ImageColor3 = rgb(0, 0, 0),
		ScaleType = Enum.ScaleType.Slice,
		BorderColor3 = rgb(0, 0, 0),
		BackgroundColor3 = rgb(255, 255, 255),
		Size = dim2(1, 75, 1, 75),
		AnchorPoint = vec2(0.5, 0.5),
		Image = "rbxassetid://112971167999062",
		BackgroundTransparency = 1,
		Position = dim2(0.5, 0, 0.5, 0),
		SliceScale = 0.75,
		ZIndex = -100,
		BorderSizePixel = 0,
		SliceCenter = Rect.new(vec2(112, 112), vec2(147, 147)),
	})
	library:create("UICorner", { Parent = items.shadow, CornerRadius = dim(0, 5) })

	items.global_fade = library:create("Frame", {
		Parent = items.main,
		Name = "\0",
		BackgroundTransparency = 1,
		Position = dim2(0, 196, 0, 56),
		BorderColor3 = rgb(0, 0, 0),
		Size = dim2(1, -196, 1, -81),
		BorderSizePixel = 0,
		BackgroundColor3 = rgb(14, 14, 16),
		ZIndex = 2,
	})

	items.info = library:create("Frame", {
		Parent = items.main,
		Name = "\0",
		AnchorPoint = vec2(0, 1),
		Position = dim2(0, 0, 1, 0),
		BorderColor3 = rgb(0, 0, 0),
		Size = dim2(1, 0, 0, 25),
		BorderSizePixel = 0,
		BackgroundColor3 = rgb(23, 23, 25),
	})
	library:create("UICorner", { Parent = items.info, CornerRadius = dim(0, 10) })
	library:create("Frame", {
		Parent = items.info,
		Name = "\0",
		BorderColor3 = rgb(0, 0, 0),
		Size = dim2(1, 0, 0, 6),
		BorderSizePixel = 0,
		BackgroundColor3 = rgb(23, 23, 25),
	})
	items.note = library:create("TextLabel", textProps({
		Parent = items.info,
		Name = "\0",
		TextColor3 = accent,
		BorderColor3 = rgb(0, 0, 0),
		Text = NOTE,
		Size = dim2(1, 0, 0, 0),
		AnchorPoint = vec2(0, 0.5),
		Position = dim2(0, 10, 0.5, -1),
		BackgroundTransparency = 1,
		TextXAlignment = Enum.TextXAlignment.Left,
		BorderSizePixel = 0,
		AutomaticSize = Enum.AutomaticSize.XY,
		TextSize = 14,
		BackgroundColor3 = rgb(255, 255, 255),
	}))
	library:apply_theme(items.note, "accent", "TextColor3")
	items.other_info = library:create("TextLabel", textProps({
		Parent = items.info,
		Name = "\0",
		RichText = true,
		TextColor3 = rgb(72, 72, 73),
		BorderColor3 = rgb(0, 0, 0),
		Text = "nebula ragebot + counter",
		Size = dim2(1, 0, 0, 0),
		Position = dim2(0, -10, 0.5, -1),
		AnchorPoint = vec2(0, 0.5),
		BorderSizePixel = 0,
		BackgroundTransparency = 1,
		TextXAlignment = Enum.TextXAlignment.Right,
		AutomaticSize = Enum.AutomaticSize.XY,
		TextSize = 14,
		BackgroundColor3 = rgb(255, 255, 255),
	}))

	library:draggify(items.main)

	-- Fit the panel to the viewport on phones/tablets while respecting the host menu scale.
	local conns = {}
	local function updatePanelScale()
		local camera = Workspace.CurrentCamera
		local viewport = camera and camera.ViewportSize or vec2(1920, 1080)
		local hostScale = library.ui_scale and library.ui_scale.Scale or 1
		local fit = math.min(1, math.max(0.2, (viewport.X - 16) / W), math.max(0.2, (viewport.Y - 16) / H))
		uiScale.Scale = math.min(hostScale, fit)
		if UserInputService.TouchEnabled and items.main.Visible then
			local width, height = W * uiScale.Scale, H * uiScale.Scale
			items.main.Position = dim2(0, math.max(0, (viewport.X - width) * 0.5), 0, math.max(0, (viewport.Y - height) * 0.5))
		end
	end
	updatePanelScale()
	if library.ui_scale then
		conns[#conns + 1] = library.ui_scale:GetPropertyChangedSignal("Scale"):Connect(updatePanelScale)
	end
	local function watchCamera(camera)
		if camera then
			conns[#conns + 1] = camera:GetPropertyChangedSignal("ViewportSize"):Connect(updatePanelScale)
		end
	end
	watchCamera(Workspace.CurrentCamera)
	conns[#conns + 1] = Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
		watchCamera(Workspace.CurrentCamera)
		updatePanelScale()
	end)

	-------------------------------------------------------------------------
	-- element helpers (real library elements; flag = "nebula_" .. cfg key)
	-------------------------------------------------------------------------
	local function flagOf(key)
		return "nebula_" .. key
	end
	local function toggle(sec, key, name)
		return sec:toggle({
			type = "toggle",
			name = name,
			flag = flagOf(key),
			default = opt(key, false) and true or false,
			callback = function(v)
				cfg[key] = v and true or false
			end,
		})
	end
	-- mul: shown value = cfg value * mul (e.g. the x10ms counter timings shown in ms)
	local function slider(sec, key, name, min, max, step, suffix, mul)
		mul = mul or 1
		return sec:slider({
			name = name,
			flag = flagOf(key),
			min = min,
			max = max,
			interval = step,
			suffix = suffix or "",
			default = opt(key, 0) * mul,
			callback = function(v)
				if type(v) == "number" then
					cfg[key] = v / mul
				end
			end,
		})
	end
	local function dropdown(sec, key, name, list)
		return sec:dropdown({
			name = name,
			flag = flagOf(key),
			items = list,
			default = opt(key, list[1]),
			callback = function(v)
				if type(v) == "table" then
					v = v[1]
				end
				if type(v) == "string" then
					cfg[key] = v
				end
			end,
		})
	end
	-- arming toggle + inline key (the menu's owner/attach pattern): key mode Always = on while the
	-- toggle is on; Hold / Toggle gate it with the key
	local function armed(sec, key, name, keyFlag)
		local t = sec:toggle({
			type = "toggle",
			name = name,
			flag = flagOf(key),
			default = false,
			callback = function(v)
				cfg[key] = v and true or false
			end,
		})
		-- Touch devices use the toggle directly; a keyboard bind is not actionable there.
		if not ctx.isMobile() then
			sec:keybind({
				name = name,
				flag = keyFlag,
				key = "NONE",
				owner = flagOf(key),
				attach = t,
				callback = function(live)
					cfg[key] = live and true or false
				end,
			})
		end
		return t
	end

	-------------------------------------------------------------------------
	-- tabs
	-------------------------------------------------------------------------
	local savedFirstTab = library.first_tab
	pcall(function()
		win:seperator({ name = "hvh" })
	end)
	local rMain, rPos, rSafety = win:tab({ name = "ragebot", tabs = { "main", "position", "safety" }, icon = icon("Bullet.png") })
	local cMain, cTiming, cKs = win:tab({ name = "counter", tabs = { "main", "timing", "kicia / solix" }, icon = icon("Snapline.png") })
	local gConfigs = win:tab({ name = "configs", tabs = { "configs" }, icon = icon("Settings.png") })
	library.first_tab = savedFirstTab

	local secIcon = icon("ESP.png")
	local function cols(page)
		return page:column({}), page:column({})
	end
	local function section(column, name, img)
		return column:section({ name = name, icon = img or secIcon })
	end

	local status = {}

	-- ragebot / main
	do
		local L, R = cols(rMain)
		local s = section(L, "ragebot", icon("Bullet.png"))
		armed(s, "RageOn", "enabled", "nebula_rage_key")
		toggle(s, "RageAutoEquip", "auto equip")
		dropdown(s, "RageWeapon", "weapon", { "Primary", "Secondary" })
		toggle(s, "RageAutoSwap", "auto swap")
		toggle(s, "RageKiciaFire", "kicia fire")
		s = section(L, "status", icon("Settings.png"))
		status.rage = s:label({ name = "off", wrapped = true })
		toggle(s, "DebugStatus", "print to console")

		s = section(R, "void")
		toggle(s, "RageVoid", "void")
		-- second label is mine; only "Between every shot" is in the dump
		dropdown(s, "RageVoidMode", "void mode", { "Between every shot", "Stay until empty" })
		slider(s, "RageVoidMin", "void min", 0, 1000, 10, "M")
		slider(s, "RageVoidSpread", "void spread", 0, 5000, 50, "M")
		toggle(s, "RageJitter", "jitter")
		slider(s, "RageJitterMs", "jitter", 0, 200, 1, "ms")
		s = section(R, "timing")
		slider(s, "RageShootFrames", "shoot frames", 1, 5, 1, "")
		slider(s, "RageLinger", "linger frames", 0, 10, 1, "")
		slider(s, "RageArrive", "arrive (0 = auto)", 0, 500, 5, "ms")
	end

	-- ragebot / position
	do
		local L, R = cols(rPos)
		local s = section(L, "hover")
		slider(s, "RageHeight", "height", 0, 50, 1, "st")
		slider(s, "RageSpinSpeed", "spin speed", 0, 1440, 10, "°/s")
		slider(s, "RageHopMs", "hop every", 0, 3000, 50, "ms")
		s = section(L, "camera")
		toggle(s, "RageDesync", "desync")
		toggle(s, "RageHoldView", "hold view")
		slider(s, "RageCamSpeed", "camera speed", 1, 200, 1, "")
		slider(s, "RageCamSens", "camera sensitivity", 1, 100, 1, "")

		s = section(R, "hide spots")
		toggle(s, "RageSmart", "smart spots")
		toggle(s, "RageSafeOnly", "safe spots only")
		toggle(s, "RageWalls", "wall spots")
		slider(s, "RageSpotMin", "spot min", 1, 30, 1, "st")
		slider(s, "RageSpotMax", "spot max", 2, 60, 1, "st")
		s = section(R, "cover")
		slider(s, "SafeMaxSize", "max part size", 1, 100, 1, "st")
		slider(s, "SafeMinCover", "min cover", 0, 100, 1, "%")
	end

	-- ragebot / safety
	do
		local L, R = cols(rSafety)
		local s = section(L, "shields")
		toggle(s, "RageAvoidShield", "avoid shields")
		slider(s, "RageShieldAngle", "front angle", 0, 180, 1, "°")
		slider(s, "RageBackShieldAngle", "back angle", 0, 180, 1, "°")
		s = section(L, "melee")
		toggle(s, "RageMeleeSafe", "avoid melee")
		slider(s, "RageMeleeDist", "melee distance", 1, 50, 1, "st")

		s = section(R, "round")
		toggle(s, "RageLeadHide", "hide when ahead")
		slider(s, "RageLeadMargin", "lead margin", 0, 100, 1, "hp")
		slider(s, "RageSpawnGrace", "spawn grace", 0, 10, 0.5, "s")
		s = section(R, "targets")
		toggle(s, "SilentTeamCheck", "team check")
		toggle(s, "SilentDeadCheck", "dead check")
		dropdown(s, "SilentTargetPart", "target part", { "Head", "Body" })
		toggle(s, "SkipProtected", "skip protected")
		toggle(s, "ZombieTower", "zombie tower")
	end

	-- counter / main
	do
		local L, R = cols(cMain)
		local s = section(L, "counter", icon("Snapline.png"))
		armed(s, "CtrOn", "enabled", "nebula_ctr_key")
		dropdown(s, "CtrMode", "mode", { "ue counter", "Kicia counter", "Solix counter" })
		toggle(s, "CtrAutoShoot", "auto shoot")
		toggle(s, "CtrMelee", "keep melee out")
		slider(s, "CtrMeleeEvery", "melee every", 50, 2000, 10, "ms", 10)
		s = section(L, "status", icon("Settings.png"))
		status.counter = s:label({ name = "off", wrapped = true })

		s = section(R, "targets")
		toggle(s, "CtrTeamCheck", "team check")
		toggle(s, "CtrDeadCheck", "dead check")
		toggle(s, "CtrBots", "hunt ragebots")
		toggle(s, "CtrLegits", "hunt legits")
		slider(s, "CtrLegitDelay", "legits arm after", 0, 30, 0.5, "s")
		slider(s, "CtrMaxLegits", "max legits", 0, 10, 1, "")
		dropdown(s, "CtrPriority", "priority", { "Lowest health", "Random", "A to Z", "Z to A" })
	end

	-- counter / timing
	do
		local L, R = cols(cTiming)
		local s = section(L, "ragebots")
		slider(s, "CtrBotStay", "stay", 50, 3000, 10, "ms", 10)
		slider(s, "CtrBotGap", "gap", 50, 3000, 10, "ms", 10)
		slider(s, "CtrBotLead", "lead", 0, 30, 0.5, "st")
		s = section(L, "legits")
		slider(s, "CtrLegitStay", "stay", 50, 3000, 10, "ms", 10)
		slider(s, "CtrLegitGap", "gap", 50, 3000, 10, "ms", 10)
		slider(s, "CtrLegitLead", "lead", 0, 30, 0.5, "st")

		s = section(R, "void")
		slider(s, "CtrVoidSpeed", "climb speed", 0, 20000, 100, "st/s")
		s = section(R, "display")
		toggle(s, "CtrHud", "hud")
		toggle(s, "CtrMarker", "self marker")
		slider(s, "CtrCamSpeed", "camera speed", 1, 300, 1, "")
		slider(s, "CtrCamSens", "camera sensitivity", 0.1, 5, 0.1, "")
	end

	-- counter / kicia / solix
	do
		local L, R = cols(cKs)
		local s = section(L, "cycle")
		slider(s, "CtrKiciaCycleMs", "cycle", 5, 500, 1, "ms")
		slider(s, "CtrKiciaFlyMs", "fly part", 1, 500, 1, "ms")
		slider(s, "CtrKiciaBoostMs", "boost every", 50, 5000, 50, "ms")
		slider(s, "CtrKiciaDepth", "stop depth", 0, 30, 0.5, "st")
		slider(s, "CtrKiciaRadius", "solix radius", 5, 200, 1, "st")

		s = section(R, "flight")
		slider(s, "CtrKiciaFlySpeed", "fly speed", 0, 50000, 500, "st/s")
		slider(s, "CtrKiciaBoost", "boost", 0, 1000000, 10000, "st")
		slider(s, "CtrKiciaZigFreq", "zig-zag rate", 0, 50, 0.5, "")
		slider(s, "CtrKiciaZigAmp", "zig-zag width", 0, 2000, 10, "")
	end

	-- configs: nebula-only configs, one JSON file per config in <menu dir>/nebula_configs, holding the nebula_*
	-- settings as the menu stores them (slider values as shown, keybinds as key + mode). Separate from the menu's
	-- configs, which hold these settings too. The enable toggles are never saved and a loaded keybind keeps its
	-- current live state, so loading a config (or an import) never turns ragebot / counter on or off.
	do
		local DIR = library.directory .. "/nebula_configs"
		local SKIP = {
			nebula_RageOn = true,
			nebula_CtrOn = true,
			nebula_window_open = true,
			nebula_cfg_name = true,
			nebula_cfg_list = true,
			nebula_cfg_import = true,
		}
		local http = game:GetService("HttpService")
		local libFlags = library.flags or flags

		local function notify(text, lifetime)
			pcall(function()
				library.notifications:create_notification({ name = "nebula configs", info = text, lifetime = lifetime or 5 })
			end)
		end
		local function ensureDir()
			pcall(function()
				if not isfolder(DIR) then
					makefolder(DIR)
				end
			end)
		end
		local function cleanName(name)
			name = tostring(name or ""):gsub('[\\/:%*%?"<>|]', ""):match("^%s*(.-)%s*$")
			return name
		end
		local function pathOf(name)
			return DIR .. "/" .. name .. ".json"
		end
		local function isNebula(key)
			return type(key) == "string" and key:sub(1, 7) == "nebula_" and not SKIP[key]
		end

		local function snapshot()
			local out, count = {}, 0
			for key, value in next, libFlags do
				if isNebula(key) then
					local kind = typeof(value)
					if kind == "table" and value.key ~= nil then
						out[key] = { key = tostring(value.key), mode = value.mode, active = false }
					elseif kind == "table" and value.Transparency and typeof(value.Color) == "Color3" then
						out[key] = { Transparency = value.Transparency, Color = value.Color:ToHex() }
					elseif kind == "boolean" or kind == "number" or kind == "string" or kind == "table" then
						out[key] = value
					end
					if out[key] ~= nil then
						count += 1
					end
				end
			end
			return out, count
		end
		local function apply(values)
			local setters, applied = library.config_flags or {}, 0
			for key, value in next, values do
				local set = setters[key]
				if set and isNebula(key) then
					if type(value) == "table" and value.key ~= nil then
						-- key + mode from the config, live state stays what it is now
						local current = libFlags[key]
						value = table.clone(value)
						value.active = type(current) == "table" and current.active == true
					end
					local ok = pcall(function()
						if type(value) == "table" and value.Transparency and type(value.Color) == "string" then
							set(Color3.fromHex(value.Color), value.Transparency)
						else
							set(value)
						end
					end)
					if ok then
						applied += 1
					end
				end
			end
			return applied
		end
		local function decode(text)
			if type(text) ~= "string" or text == "" then
				return nil
			end
			local ok, value = pcall(http.JSONDecode, http, text)
			return ok and type(value) == "table" and value or nil
		end
		local function names()
			ensureDir()
			local list = {}
			local ok, files = pcall(listfiles, DIR)
			if ok and type(files) == "table" then
				for _, file in ipairs(files) do
					local name = (tostring(file):match("[^/\\]+$") or ""):match("^(.*)%.json$")
					if name and name ~= "" then
						list[#list + 1] = name
					end
				end
			end
			table.sort(list, function(a, b)
				return a:lower() < b:lower()
			end)
			return list
		end
		local function write(name)
			ensureDir()
			local values, count = snapshot()
			local ok, err = pcall(function()
				writefile(pathOf(name), http:JSONEncode(values))
			end)
			return ok, ok and count or tostring(err)
		end

		local L, R = cols(gConfigs)
		local s = section(L, "nebula configs", icon("Settings.png"))
		local listEl
		local function refresh()
			if listEl then
				pcall(listEl.refresh_options, names())
			end
		end
		local function picked()
			local v = libFlags.nebula_cfg_list
			if type(v) == "table" then
				v = v[1]
			end
			return type(v) == "string" and v ~= "" and v or nil
		end

		listEl = s:list({ options = {}, flag = "nebula_cfg_list", callback = function() end })
		s:textbox({ name = "config name:", flag = "nebula_cfg_name", tall = true, placeholder = "my counter..." })
		s:button({
			name = "save",
			callback = function()
				local name = cleanName(libFlags.nebula_cfg_name)
				if name == "" then
					notify("type a config name first")
					return
				end
				local ok, info = write(name)
				refresh()
				notify(ok and ("saved " .. name .. " (" .. info .. " settings)") or ("save failed:\n" .. info), ok and 5 or 9)
			end,
		})
		s:button({
			name = "overwrite",
			safemode = true,
			callback = function()
				local name = picked()
				if not name then
					notify("pick a config in the list first")
					return
				end
				local ok, info = write(name)
				notify(ok and ("overwrote " .. name .. " (" .. info .. " settings)") or ("overwrite failed:\n" .. info), ok and 5 or 9)
			end,
		})
		s:button({
			name = "load",
			callback = function()
				local name = picked()
				if not name then
					notify("pick a config in the list first")
					return
				end
				local ok, text = pcall(readfile, pathOf(name))
				local values = ok and decode(text)
				if not values then
					notify("could not read " .. name, 9)
					refresh()
					return
				end
				notify("loaded " .. name .. " (" .. apply(values) .. " settings)")
			end,
		})
		s:button({
			name = "delete",
			safemode = true,
			callback = function()
				local name = picked()
				if not name then
					notify("pick a config in the list first")
					return
				end
				pcall(delfile, pathOf(name))
				libFlags.nebula_cfg_list = nil
				refresh()
				notify("deleted " .. name)
			end,
		})
		s:button({ name = "refresh list", callback = refresh })

		s = section(R, "share", icon("Settings.png"))
		s:button({
			name = "copy to clipboard",
			callback = function()
				local values, count = snapshot()
				local ok = pcall(setclipboard, http:JSONEncode(values))
				notify(ok and ("copied " .. count .. " settings") or "this executor has no setclipboard", ok and 5 or 9)
			end,
		})
		local importBox
		local importGen = 0
		importBox = s:textbox({
			name = "import from clipboard:",
			flag = "nebula_cfg_import",
			tall = true,
			placeholder = "paste a nebula config here...",
			callback = function(text)
				importGen += 1
				if (text or "") == "" then
					return
				end
				local gen = importGen
				task.delay(0.35, function()
					if gen ~= importGen then
						return
					end
					local values = decode(text)
					if not values then
						notify("that is not a nebula config", 9)
						return
					end
					local applied = apply(values)
					notify(applied > 0 and ("imported " .. applied .. " settings") or "nothing in it is a nebula setting", applied > 0 and 5 or 9)
					if applied > 0 and importBox then
						pcall(importBox.set, "")
					end
				end)
			end,
		})
		s:label({ name = "configs only hold the nebula hvh settings. the enabled toggles are never saved, so loading one never turns ragebot or counter on.", wrapped = true })

		task.defer(refresh)
	end

	-------------------------------------------------------------------------
	-- show / hide, docked next to the menu on first open
	-------------------------------------------------------------------------
	local docked = false
	local function dock()
		if not menuMain then
			return
		end
		local cam = Workspace.CurrentCamera
		local vp = cam and cam.ViewportSize or vec2(1920, 1080)
		local mPos, mSize = menuMain.AbsolutePosition, menuMain.AbsoluteSize
		local w, h = W * uiScale.Scale, H * uiScale.Scale
		local x, y
		if UserInputService.TouchEnabled then
			x = (vp.X - w) * 0.5
			y = (vp.Y - h) * 0.5
		else
			x = mPos.X + mSize.X + 12
			if x + w > vp.X then
				x = mPos.X - w - 12
			end
			y = mPos.Y
		end
		x = math.clamp(x, 0, math.max(0, vp.X - w))
		y = math.clamp(y, 0, math.max(0, vp.Y - h))
		items.main.Position = dim2(0, x, 0, y)
	end
	local function setVisible(v)
		v = v and true or false
		if v and not docked then
			docked = true
			pcall(dock)
		end
		items.main.Visible = v
	end

	-------------------------------------------------------------------------
	-- the main-menu section: note + plain window toggle (on = open, off = closed)
	-------------------------------------------------------------------------
	pcall(function()
		local s = opts.column:section({ name = "nebula hvh", icon = icon("Bullet.png") })
		s:label({ name = NOTE, wrapped = true })
		s:toggle({
			type = "toggle",
			name = "nebula window",
			flag = "nebula_window_open",
			default = false,
			callback = function(v)
				setVisible(v)
			end,
		})
	end)

	-- never fight Sleepy's own ragebot for the body
	ctx.rageBlocked = function()
		if flags and flags.ragebot_enabled then
			return "paused - sleepy ragebot is on"
		end
		return nil
	end
	ctx.counterBlocked = ctx.rageBlocked

	-------------------------------------------------------------------------
	-- live status + menuOpen
	-------------------------------------------------------------------------
	local function esc(s)
		return (tostring(s):gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;"))
	end
	local lastRage, lastCtr, lastAt = nil, nil, 0
	conns[#conns + 1] = RunService.Heartbeat:Connect(function()
		ctx.menuOpen = gui and gui.Enabled or false
		local now = os.clock()
		if not items.main.Visible or now - lastAt < 0.15 then
			return
		end
		lastAt = now
		local r, c = api.status()
		if r ~= lastRage and status.rage then
			lastRage = r
			pcall(status.rage.set, esc(r))
		end
		if c ~= lastCtr and status.counter then
			lastCtr = c
			pcall(status.counter.set, esc(c))
		end
	end)

	local coreUnload = api.unload
	api.unload = function()
		for _, c in ipairs(conns) do
			c:Disconnect()
		end
		for _, c in ipairs(ctx.mobileCam.connections) do
			c:Disconnect()
		end
		ctx.mobileCam.stop()
		pcall(function()
			items.main:Destroy()
		end)
		coreUnload()
	end
	api.window = { frame = items.main, setVisible = setVisible }
	return api
end

api.install = function(opts)
	local ok, err = pcall(install, opts)
	if not ok then
		warn("[nebula_rc] install failed: " .. tostring(err))
	end
	return api
end

--------------------------------------------------------------------------
-- 16. standalone responsive configuration UI
local function createStandaloneUI()
	if getgenv then
		local env = getgenv()
		local previous = env.NebulaStandaloneUI
		if previous and previous.Destroy then pcall(function() previous:Destroy() end) end
	end

	local gui = Instance.new("ScreenGui")
	gui.Name = "NebulaStandaloneUI"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 999
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	local parent
	if type(gethui) == "function" then local ok, value = pcall(gethui); if ok then parent = value end end
	if not parent then local ok, value = pcall(function() return game:GetService("CoreGui") end); if ok then parent = value end end
	if parent then local ok = pcall(function() gui.Parent = parent end); if not ok then parent = nil end end
	if not parent then gui.Parent = LocalPlayer:WaitForChild("PlayerGui") end

	local C = {
		bg = Color3.fromRGB(13, 11, 22), panel = Color3.fromRGB(22, 18, 34), card = Color3.fromRGB(29, 24, 43),
		line = Color3.fromRGB(91, 53, 137), purple = Color3.fromRGB(166, 83, 255), text = Color3.fromRGB(242, 237, 250),
		muted = Color3.fromRGB(166, 153, 184), green = Color3.fromRGB(65, 177, 125), red = Color3.fromRGB(180, 65, 78)
	}
	local function make(class, props, parentObj)
		local obj = Instance.new(class)
		for k,v in pairs(props or {}) do obj[k] = v end
		obj.Parent = parentObj
		return obj
	end
	local function round(obj, radius)
		make("UICorner", {CornerRadius = UDim.new(0, radius or 7)}, obj)
	end
	local function outline(obj, color, thickness)
		make("UIStroke", {Color = color or C.line, Thickness = thickness or 1}, obj)
	end

	local root = make("Frame", {Name="Panel", Size=UDim2.fromOffset(590, 520), Position=UDim2.new(.5,-295,.5,-260), BackgroundColor3=C.bg, BorderSizePixel=0, ClipsDescendants=true}, gui)
	round(root, 12); outline(root, C.line, 1.5)
	local scale = make("UIScale", {Scale=1}, root)
	local header = make("Frame", {Size=UDim2.new(1,0,0,48), BackgroundColor3=C.panel, BorderSizePixel=0}, root)
	local title = make("TextLabel", {BackgroundTransparency=1, Position=UDim2.fromOffset(15,0), Size=UDim2.new(1,-120,1,0), Font=Enum.Font.GothamBold, Text="SKEPTICAL  /  NEBULA", TextSize=16, TextColor3=C.text, TextXAlignment=Enum.TextXAlignment.Left}, header)
	local close = make("TextButton", {Size=UDim2.fromOffset(34,30), Position=UDim2.new(1,-44,0,9), BackgroundColor3=C.card, Text="×", TextSize=22, Font=Enum.Font.Gotham, TextColor3=C.text, BorderSizePixel=0}, header); round(close,7)
	local nav = make("ScrollingFrame", {Position=UDim2.fromOffset(10,58), Size=UDim2.fromOffset(138,450), BackgroundColor3=C.panel, BorderSizePixel=0, ScrollBarThickness=3, ScrollBarImageColor3=C.purple, CanvasSize=UDim2.new()}, root); round(nav,8)
	local navLayout = make("UIListLayout", {Padding=UDim.new(0,5), SortOrder=Enum.SortOrder.LayoutOrder}, nav)
	make("UIPadding", {PaddingTop=UDim.new(0,7), PaddingLeft=UDim.new(0,6), PaddingRight=UDim.new(0,6), PaddingBottom=UDim.new(0,7)}, nav)
	local content = make("ScrollingFrame", {Name="Settings", Position=UDim2.fromOffset(158,58), Size=UDim2.new(1,-168,1,-98), BackgroundColor3=C.panel, BorderSizePixel=0, ScrollBarThickness=4, ScrollBarImageColor3=C.purple, CanvasSize=UDim2.new()}, root); round(content,8)
	local contentLayout = make("UIListLayout", {Padding=UDim.new(0,7), SortOrder=Enum.SortOrder.LayoutOrder}, content)
	make("UIPadding", {PaddingTop=UDim.new(0,8), PaddingLeft=UDim.new(0,8), PaddingRight=UDim.new(0,8), PaddingBottom=UDim.new(0,8)}, content)
	local footer = make("TextLabel", {Position=UDim2.new(0,158,1,-32), Size=UDim2.new(1,-168,0,22), BackgroundTransparency=1, Font=Enum.Font.Gotham, Text="Ready  •  settings update live", TextSize=10, TextColor3=C.muted, TextXAlignment=Enum.TextXAlignment.Left}, root)

	local pages = {
		["Rage Main"] = {"RageOn","RageAutoEquip","RageWeapon","RageAutoSwap","RageKiciaFire","RageVoid","RageVoidMode","RageVoidMin","RageVoidSpread","RageJitter","RageJitterMs","RageShootFrames","RageLinger","RageArrive"},
		["Position"] = {"RageHeight","RageSpinSpeed","RageHopMs","RageSmart","RageSafeOnly","RageWalls","RageSpotMin","RageSpotMax","SafeMaxSize","SafeMinCover","RageDesync","RageHoldView","RageCamSpeed","RageCamSens"},
		["Safety"] = {"RageAvoidShield","RageShieldAngle","RageBackShieldAngle","RageMeleeSafe","RageMeleeDist","RageLeadHide","RageLeadMargin","RageSpawnGrace","SilentTeamCheck","SilentDeadCheck","SilentTargetPart","SkipProtected","ZombieTower"},
		["Counter"] = {"CtrOn","CtrMode","CtrAutoShoot","CtrMelee","CtrMeleeEvery","CtrTeamCheck","CtrDeadCheck","CtrBots","CtrLegits","CtrLegitDelay","CtrMaxLegits","CtrPriority"},
		["Counter Timing"] = {"CtrBotStay","CtrBotGap","CtrBotLead","CtrLegitStay","CtrLegitGap","CtrLegitLead","CtrVoidSpeed","CtrHud","CtrMarker","CtrCamSpeed","CtrCamSens"},
		["Kicia / Solix"] = {"CtrKiciaCycleMs","CtrKiciaFlyMs","CtrKiciaBoostMs","CtrKiciaDepth","CtrKiciaRadius","CtrKiciaFlySpeed","CtrKiciaBoost","CtrKiciaZigFreq","CtrKiciaZigAmp"},
		["Other"] = {"NoclipOn","DebugStatus"},
		["About"] = {}
	}
	local labels = {
		RageOn="Ragebot enabled", RageAutoEquip="Auto equip", RageWeapon="Preferred weapon", RageAutoSwap="Swap when empty", RageKiciaFire="Kicia fire path",
		RageVoid="Void movement", RageVoidMode="Void mode", RageVoidMin="Void minimum", RageVoidSpread="Void spread", RageJitter="Randomized delay", RageJitterMs="Jitter (ms)",
		RageShootFrames="Shoot attempts", RageLinger="Linger frames", RageArrive="Arrival delay (0 = auto)", RageHeight="Attack height", RageSpinSpeed="Spin speed", RageHopMs="Hide-spot refresh (ms)",
		RageSmart="Smart hide spots", RageSafeOnly="Safe spots only", RageWalls="Use wall cover", RageSpotMin="Minimum spot distance", RageSpotMax="Maximum spot distance", SafeMaxSize="Maximum cover-part size", SafeMinCover="Minimum cover (%)",
		RageDesync="Desync positioning", RageHoldView="Hold camera view", RageCamSpeed="Camera speed", RageCamSens="Camera sensitivity", RageAvoidShield="Avoid Riot Shields", RageShieldAngle="Front shield angle", RageBackShieldAngle="Back shield angle",
		RageMeleeSafe="Avoid melee threats", RageMeleeDist="Melee safety distance", RageLeadHide="Hide while health-leading", RageLeadMargin="Health lead margin", RageSpawnGrace="Spawn protection grace", SilentTeamCheck="Team check", SilentDeadCheck="Dead-player check", SilentTargetPart="Target part", SkipProtected="Skip protected players", ZombieTower="Zombie tower mode",
		CtrOn="Counter enabled", CtrMode="Counter mode", CtrAutoShoot="Auto shoot", CtrMelee="Keep melee equipped", CtrMeleeEvery="Melee refresh (x10 ms)", CtrTeamCheck="Team check", CtrDeadCheck="Dead check", CtrBots="Target ragebots", CtrLegits="Target legitimate players", CtrLegitDelay="Legit delay (s)", CtrMaxLegits="Maximum legit targets", CtrPriority="Legit target priority",
		CtrBotStay="Ragebot stay (x10 ms)", CtrBotGap="Ragebot gap (x10 ms)", CtrBotLead="Ragebot lead", CtrLegitStay="Legit stay (x10 ms)", CtrLegitGap="Legit gap (x10 ms)", CtrLegitLead="Legit lead", CtrVoidSpeed="Void climb speed", CtrHud="Counter HUD", CtrMarker="Self marker", CtrCamSpeed="Counter camera speed", CtrCamSens="Counter camera sensitivity",
		CtrKiciaCycleMs="Cycle (ms)", CtrKiciaFlyMs="Flight duration (ms)", CtrKiciaBoostMs="Boost interval (ms)", CtrKiciaDepth="Stop depth", CtrKiciaRadius="Solix radius", CtrKiciaFlySpeed="Flight speed", CtrKiciaBoost="Boost amount", CtrKiciaZigFreq="Zig-zag frequency", CtrKiciaZigAmp="Zig-zag amplitude", NoclipOn="Counter noclip", DebugStatus="Print debug status"
	}
	local options = {
		RageWeapon={"Primary","Secondary"}, RageVoidMode={"Between every shot","Stay until empty"}, SilentTargetPart={"Head","Body"},
		CtrMode={"ue counter","Kicia counter","Solix counter"}, CtrPriority={"Lowest health","Random","A to Z","Z to A"}
	}
	local ranges = {
		RageVoidMin={0,1000,10}, RageVoidSpread={0,5000,50}, RageJitterMs={0,200,1}, RageShootFrames={1,5,1}, RageLinger={0,10,1}, RageArrive={0,500,5},
		RageHeight={0,50,1}, RageSpinSpeed={0,1440,10}, RageHopMs={0,3000,50}, RageSpotMin={1,30,1}, RageSpotMax={2,60,1}, SafeMaxSize={1,100,1}, SafeMinCover={0,100,1}, RageCamSpeed={1,200,1}, RageCamSens={1,100,1},
		RageShieldAngle={0,180,1}, RageBackShieldAngle={0,180,1}, RageMeleeDist={1,50,1}, RageLeadMargin={0,100,1}, RageSpawnGrace={0,10,.5}, CtrMeleeEvery={5,200,1}, CtrLegitDelay={0,30,.5}, CtrMaxLegits={0,10,1},
		CtrBotStay={5,300,5}, CtrBotGap={5,300,5}, CtrBotLead={0,30,.5}, CtrLegitStay={5,300,5}, CtrLegitGap={5,300,5}, CtrLegitLead={0,30,.5}, CtrVoidSpeed={0,20000,100}, CtrCamSpeed={1,300,1}, CtrCamSens={.1,5,.1},
		CtrKiciaCycleMs={5,500,1}, CtrKiciaFlyMs={1,500,1}, CtrKiciaBoostMs={50,5000,50}, CtrKiciaDepth={0,30,.5}, CtrKiciaRadius={5,200,1}, CtrKiciaFlySpeed={0,50000,500}, CtrKiciaBoost={0,1000000,10000}, CtrKiciaZigFreq={0,50,.5}, CtrKiciaZigAmp={0,2000,10}
	}
	local function clearContent()
		for _, child in ipairs(content:GetChildren()) do if child ~= contentLayout and child.ClassName ~= "UIPadding" then child:Destroy() end end
	end
	local function addHeader(text)
		local h = make("TextLabel", {Size=UDim2.new(1,-4,0,26), BackgroundColor3=C.card, BorderSizePixel=0, Font=Enum.Font.GothamBold, Text=text:upper(), TextSize=11, TextColor3=C.purple}, content); round(h,5)
	end
	local function addRow(key)
		local value = cfg[key]
		local row = make("Frame", {Size=UDim2.new(1,-4,0,38), BackgroundColor3=C.card, BorderSizePixel=0}, content); round(row,6)
		local label = make("TextLabel", {BackgroundTransparency=1, Position=UDim2.fromOffset(9,0), Size=UDim2.new(.53,-8,1,0), Font=Enum.Font.Gotham, Text=labels[key] or key, TextSize=11, TextColor3=C.text, TextXAlignment=Enum.TextXAlignment.Left}, row)
		if type(value)=="boolean" then
			local b = make("TextButton", {AnchorPoint=Vector2.new(1,.5), Position=UDim2.new(1,-8,.5,0), Size=UDim2.fromOffset(72,26), BackgroundColor3=value and C.green or C.panel, BorderSizePixel=0, Font=Enum.Font.GothamBold, Text=value and "ON" or "OFF", TextSize=10, TextColor3=C.text}, row); round(b,6)
			b.Activated:Connect(function() cfg[key]=not cfg[key]; b.Text=cfg[key] and "ON" or "OFF"; b.BackgroundColor3=cfg[key] and C.green or C.panel end)
		elseif options[key] then
			local list=options[key]; local idx=1; for i,v in ipairs(list) do if v==value then idx=i end end
			local b=make("TextButton", {AnchorPoint=Vector2.new(1,.5), Position=UDim2.new(1,-8,.5,0), Size=UDim2.new(.43,-4,0,26), BackgroundColor3=C.panel, BorderSizePixel=0, Font=Enum.Font.Gotham, Text=tostring(value), TextSize=10, TextColor3=C.purple}, row); round(b,5)
			b.Activated:Connect(function() idx=idx%#list+1; cfg[key]=list[idx]; b.Text=tostring(cfg[key]) end)
		elseif type(value)=="number" and ranges[key] then
			local r=ranges[key]; local vlabel=make("TextLabel", {BackgroundTransparency=1, AnchorPoint=Vector2.new(1,.5), Position=UDim2.new(1,-42,.5,0), Size=UDim2.fromOffset(75,22), Font=Enum.Font.GothamBold, Text=tostring(value), TextSize=10, TextColor3=C.purple, TextXAlignment=Enum.TextXAlignment.Right}, row)
			local minus=make("TextButton", {AnchorPoint=Vector2.new(1,.5), Position=UDim2.new(1,-119,.5,0), Size=UDim2.fromOffset(24,24), BackgroundColor3=C.panel, BorderSizePixel=0, Text="−", TextSize=16, TextColor3=C.text}, row); round(minus,5)
			local plus=make("TextButton", {AnchorPoint=Vector2.new(1,.5), Position=UDim2.new(1,-8,.5,0), Size=UDim2.fromOffset(24,24), BackgroundColor3=C.panel, BorderSizePixel=0, Text="+", TextSize=16, TextColor3=C.text}, row); round(plus,5)
			local function change(dir) cfg[key]=math.clamp(math.floor((cfg[key]+r[3]*dir)/r[3]+.5)*r[3],r[1],r[2]); vlabel.Text=string.format("%.2f",cfg[key]):gsub("%.?0+$","") end
			minus.Activated:Connect(function() change(-1) end); plus.Activated:Connect(function() change(1) end)
		else
			make("TextLabel", {BackgroundTransparency=1, AnchorPoint=Vector2.new(1,.5), Position=UDim2.new(1,-9,.5,0), Size=UDim2.new(.4,0,1,0), Font=Enum.Font.Gotham, Text=tostring(value), TextSize=10, TextColor3=C.muted, TextXAlignment=Enum.TextXAlignment.Right}, row)
		end
	end
	local function showPage(name)
		clearContent()
		if name=="About" then
			addHeader("Source coverage")
			local note = "This build exposes every setting present in the uploaded Nebula source. The screenshots also show separate Silent Aim/Aimbot, ESP, attacker/voided-player priority, flash handling, reaction/forget timers, no-spread and grenade controls. Their underlying implementations are not present in this source, so they are not presented as working toggles."
			local t=make("TextLabel", {Size=UDim2.new(1,-6,0,170), BackgroundColor3=C.card, BorderSizePixel=0, Font=Enum.Font.Gotham, Text=note, TextWrapped=true, TextYAlignment=Enum.TextYAlignment.Top, TextXAlignment=Enum.TextXAlignment.Left, TextSize=12, TextColor3=C.text}, content); round(t,7); make("UIPadding",{PaddingTop=UDim.new(0,10),PaddingLeft=UDim.new(0,10),PaddingRight=UDim.new(0,10)},t)
		else
			addHeader(name)
			for _,key in ipairs(pages[name] or {}) do addRow(key) end
		end
		task.defer(function() content.CanvasSize=UDim2.fromOffset(0,contentLayout.AbsoluteContentSize.Y+18) end)
		for _,child in ipairs(nav:GetChildren()) do if child:IsA("TextButton") then child.BackgroundColor3=(child.Name==name) and C.purple or C.card end end
	end
	for i,name in ipairs({"Rage Main","Position","Safety","Counter","Counter Timing","Kicia / Solix","Other","About"}) do
		local b=make("TextButton", {Name=name, Size=UDim2.new(1,0,0,38), BackgroundColor3=C.card, BorderSizePixel=0, Font=Enum.Font.GothamSemibold, Text=name, TextSize=11, TextColor3=C.text}, nav); round(b,6); b.LayoutOrder=i
		b.Activated:Connect(function() showPage(name) end)
	end
	navLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function() nav.CanvasSize=UDim2.fromOffset(0,navLayout.AbsoluteContentSize.Y+15) end)

	local rage = make("TextButton", {Position=UDim2.new(0,158,1,-32), Size=UDim2.fromOffset(82,22), BackgroundColor3=C.card, BorderSizePixel=0, Font=Enum.Font.GothamBold, Text="RAGE OFF", TextSize=9, TextColor3=C.text}, root); round(rage,5)
	local counter = make("TextButton", {Position=UDim2.new(0,246,1,-32), Size=UDim2.fromOffset(96,22), BackgroundColor3=C.card, BorderSizePixel=0, Font=Enum.Font.GothamBold, Text="COUNTER OFF", TextSize=9, TextColor3=C.text}, root); round(counter,5)
	local function refreshMain() rage.Text=cfg.RageOn and "RAGE ON" or "RAGE OFF"; rage.BackgroundColor3=cfg.RageOn and C.green or C.card; counter.Text=cfg.CtrOn and "COUNTER ON" or "COUNTER OFF"; counter.BackgroundColor3=cfg.CtrOn and C.green or C.card end
	rage.Activated:Connect(function() cfg.RageOn=not cfg.RageOn; if not cfg.RageOn then pcall(rageStop) end; refreshMain() end)
	counter.Activated:Connect(function() cfg.CtrOn=not cfg.CtrOn; if not cfg.CtrOn then pcall(counterStop) end; refreshMain() end)
	close.Activated:Connect(function() api.unload(); gui:Destroy() end)

	-- Dragging works with mouse and touch.
	local dragging, dragStart, startPos
	header.InputBegan:Connect(function(input)
		if input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch then dragging=true; dragStart=input.Position; startPos=root.Position; input.Changed:Connect(function() if input.UserInputState==Enum.UserInputState.End then dragging=false end end) end
	end)
	UserInputService.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType==Enum.UserInputType.MouseMovement or input.UserInputType==Enum.UserInputType.Touch) then local d=input.Position-dragStart; root.Position=UDim2.new(startPos.X.Scale,startPos.X.Offset+d.X,startPos.Y.Scale,startPos.Y.Offset+d.Y) end
	end)
	local function fit()
		local cam=Workspace.CurrentCamera; if not cam then return end
		local vp=cam.ViewportSize; scale.Scale=math.clamp(math.min((vp.X-16)/590,(vp.Y-16)/520),.48,1)
		root.Position=UDim2.new(.5,-295*scale.Scale,.5,-260*scale.Scale)
	end
	fit(); if Workspace.CurrentCamera then Workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit) end
	showPage("Rage Main"); refreshMain()
	if getgenv then getgenv().NebulaStandaloneUI=gui end
	return gui
end

api.showUI = function()
	local ok, result = pcall(createStandaloneUI)
	if not ok then warn("[nebula_rc] UI creation failed: " .. tostring(result)); return nil end
	return result
end

api.showUI()
return api
