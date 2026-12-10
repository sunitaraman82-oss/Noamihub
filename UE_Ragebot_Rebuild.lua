--[[
	UE ragebot rebuild  |  live-reload label: UE_Rebuild_Ragebot
	Target: Rivals (Roblox), Luau, executor environment.

	PROVENANCE (read this before trusting any path or field)
	Every game-specific name below was read from the three files supplied in this
	session, not from a running game:
	  [S1] ue.txt                       ragebot at lines ~15100-16900, helpers at 3651, 4070, 7158, 13656, 14092, 19390, 19585
	  [S2] UE_FULL_SRC.lua              ragebot_* functions at lines 106-1051
	  [S3] 7x_UE_Pro_1.7_Deobfuscated   searched for the same markers only
	Label meaning: "S1/S2" = measured from that file on 2026-12-10. Nothing in this
	script was run against a live Rivals build, so nothing here is "current".

	SOURCE CONFLICTS and the choice made (each is a one-line edit in Config):
	  1. Void-spam timing. S1 alternates a hide phase and an attack phase with the
	     two slider durations; S2's lowered version never uses the attack duration.
	     S1 is used because it matches the UI tooltips in S1:10230 and 10238.
	  2. swap-weapons-when-empty. S1 skips empty guns when the option is ON; S2 stops
	     at the first candidate when it is ON. S1 is used (matches the option name).
	  3. Melee fallback. S1 falls back to a melee item when no gun exists; S2 returns
	     "invalid weapons". Config.fallbackToMelee selects (default true = S1).
	  4. EntityChanged payload layout. S1 reads the 4th vararg, S2 the 2nd. The hook
	     here scans every table vararg for the "\002" part, so both layouts work.

	UNRESOLVED on this build (needs a live measurement, see the notes at the bottom):
	  - that the upvalue lookup in FighterController._CameraReplicationLoop still finds
	    ReplicatedStorage and Utility (S1:19616-19741 only proves the previous build).
	  - the default value of PhysicsRepRootPart (restore on unload is Assumed = nil).
]]

------------------------------------------------------------------------------
-- single live instance
------------------------------------------------------------------------------
local ENV = (typeof(getgenv) == "function" and getgenv()) or _G
local LABEL = "UE_Rebuild_Ragebot"

do
	local previous = rawget(ENV, LABEL)
	if type(previous) == "table" and type(previous.Unload) == "function" then
		pcall(previous.Unload)
	end
end

------------------------------------------------------------------------------
-- cached services
------------------------------------------------------------------------------
local function service(name)
	if typeof(cloneref) == "function" then
		return cloneref(game:GetService(name))
	end
	return game:GetService(name)
end

local Players = service("Players")
local RunService = service("RunService")
local UserInputService = service("UserInputService")
local HttpService = service("HttpService")
local StarterGui = service("StarterGui")
local ReplicatedStorage = service("ReplicatedStorage")
-- The game's own upvalue is the plain service object, so the hook compares against this one.
local RawReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = workspace
local Terrain = Workspace.Terrain

local LocalPlayer = Players.LocalPlayer

------------------------------------------------------------------------------
-- config  (every value is read each frame, edit ENV.UE_Rebuild_Ragebot.Config live)
------------------------------------------------------------------------------
local Config = {
	game = {
		name = "Rivals", -- S1:6832 path prefix "unnamed/rivals/", S1:6807 kick text
		placeId = 17625359962, -- S1:15214, S2:416 (public queue place; other places use random void)
		measured = "2026-12-10, from supplied files only",
	},

	-- Defaults copied from the UI definitions in S1:10218-10283.
	mode = "gun", -- "gun" | "knife" | "melee"
	weapon = "primary", -- "primary" | "secondary"
	swapWeaponsWhenEmpty = false,
	shootAttempts = 1, -- 1..2
	fallbackToMelee = true, -- conflict 3 above

	voidSpam = true,
	voidSpamHide = 0.25, -- seconds spent hidden
	voidSpamAttack = 0.1, -- seconds attacking (+0.1 as in S1:15229)

	priority = {
		enabled = false,
		notify = true,
		attackers = true,
		voided = true,
	},

	floorHide = false, -- S1:15974-15991 anti-aim floor hide (held with keys.floorHide)

	-- Choices made here, not in the sources.
	keys = {
		toggle = Enum.KeyCode.X,
		floorHide = Enum.KeyCode.Z,
		unload = Enum.KeyCode.End,
	},
	indicator = true,
	-- Touch devices: no keyboard means no keybinds and no RightShift, so use on-screen buttons.
	touchGui = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled,
	applyFFlags = true, -- S1:6821-6827
	physicsSenderRate = "120", -- S1:6825
	waitSeconds = 30, -- how long to wait for each game object before aborting
}

-- Game paths, S1 lines noted. Roots: PS = LocalPlayer.PlayerScripts, RS = ReplicatedStorage.
local Paths = {
	sideTasks = { "PS", "Modules", "UserInterface", "SideTasks" }, -- S1:6926
	enumLibrary = { "RS", "Modules", "EnumLibrary" }, -- S1:6931
	constants = { "RS", "Modules", "CONSTANTS" }, -- S1:15195
	useItem = { "RS", "Remotes", "Replication", "Fighter", "UseItem" }, -- S1:15120
	cameraRotation = { "RS", "Remotes", "Replication", "Fighter", "UpdateCameraRotation" }, -- S1:14073
	spectate = { "PS", "Controllers", "SpectateController" }, -- S1:13717
	fighterController = { "PS", "Controllers", "FighterController" }, -- S1:19598
	utility = { "RS", "Modules", "Utility" }, -- S1:19599
}

------------------------------------------------------------------------------
-- cleanup table
------------------------------------------------------------------------------
local Cleanup = {
	connections = {},
	drawings = {},
	threads = {},
	restores = {}, -- functions run on unload, in reverse order
	renderBindings = {},
}

local State = {
	enabled = false,
	active = false, -- true while the attack cycle ran this frame (S1 is_ragebot / S2 ragebotActive)
	status = "idle",
	hrp = nil,
	character = nil,
	real = nil, -- real root CFrame this frame
	realPos = nil,
	spoof = nil, -- CFrame sent to the server this frame
	floorKeyDown = false,
	blockCameraLoop = false,
	physicsGate = 0, -- no shots before this time (S2 lastPhysicsUpdate)
	shotGate = 0, -- S2 lastHeartbeatUpdate
	unloaded = false,
}

local function track(connection)
	table.insert(Cleanup.connections, connection)
	return connection
end

local Library, Options, Toggles, ThemeManager, SaveManager

local function notify(text)
	print("[UE ragebot] " .. tostring(text))
	if Library then
		pcall(Library.Notify, Library, tostring(text))
	end
end

local function abort(reason)
	warn("[UE ragebot] aborted: " .. tostring(reason))
	return nil
end

-- LinoriaLib, repo and addon paths as in the supplied linoriaui.txt:4-8.
do
	local repo = "https://raw.githubusercontent.com/mstudio45/LinoriaLib/main/"
	-- game:HttpGet first, then whichever request function this executor exposes.
	local function httpGet(url)
		local ok, body = pcall(function()
			return game:HttpGet(url)
		end)
		if ok and type(body) == "string" and #body > 0 then
			return body
		end
		local requesters = {}
		if typeof(request) == "function" then
			table.insert(requesters, request)
		end
		if typeof(http_request) == "function" then
			table.insert(requesters, http_request)
		end
		if typeof(syn) == "table" and typeof(syn.request) == "function" then
			table.insert(requesters, syn.request)
		end
		if typeof(http) == "table" and typeof(http.request) == "function" then
			table.insert(requesters, http.request)
		end
		for _, requester in ipairs(requesters) do
			local okRequest, response = pcall(requester, { Url = url, Method = "GET" })
			if okRequest and type(response) == "table" and type(response.Body) == "string" and #response.Body > 0 then
				return response.Body
			end
		end
		error("no HTTP function could fetch " .. url)
	end

	local function load(path)
		local ok, result = pcall(function()
			return loadstring(httpGet(repo .. path))()
		end)
		if ok and type(result) == "table" then
			return result
		end
		return nil, tostring(result)
	end
	local reason
	Library, reason = load("Library.lua")
	if not Library then
		return abort("LinoriaLib failed to load: " .. tostring(reason))
	end
	Options, Toggles = Library.Options, Library.Toggles
	ThemeManager = load("addons/ThemeManager.lua")
	SaveManager = load("addons/SaveManager.lua")
	if not (ThemeManager and SaveManager) then
		warn("[UE ragebot] ThemeManager/SaveManager failed to load: config and theme sections skipped")
	end
end

------------------------------------------------------------------------------
-- executor surface (each one is only called after a typeof check)
------------------------------------------------------------------------------
local Exec = {
	setthreadidentity = typeof(setthreadidentity) == "function" and setthreadidentity or nil,
	sethiddenproperty = typeof(sethiddenproperty) == "function" and sethiddenproperty or nil,
	getrawmetatable = typeof(getrawmetatable) == "function" and getrawmetatable or nil,
	getupvalues = typeof(getupvalues) == "function" and getupvalues or nil,
	setupvalue = typeof(setupvalue) == "function" and setupvalue or nil,
	clonefunction = typeof(clonefunction) == "function" and clonefunction or nil,
	setfflag = typeof(setfflag) == "function" and setfflag or nil,
	setfenv = typeof(setfenv) == "function" and setfenv or nil,
	getfenv = typeof(getfenv) == "function" and getfenv or nil,
}

if not (Exec.setthreadidentity and Exec.sethiddenproperty) then
	warn("[UE ragebot] setthreadidentity/sethiddenproperty missing: PhysicsRepRootPart will not be set (kill path degraded)")
end

------------------------------------------------------------------------------
-- validation + game object resolution
------------------------------------------------------------------------------
if not LocalPlayer then
	return abort("Players.LocalPlayer is nil")
end
if not Workspace.CurrentCamera then
	return abort("workspace.CurrentCamera is nil")
end

local PlayerScripts = LocalPlayer:WaitForChild("PlayerScripts", Config.waitSeconds)
if not PlayerScripts then
	return abort("PlayerScripts not found")
end

local function resolve(path)
	local node
	if path[1] == "PS" then
		node = PlayerScripts
	else
		node = ReplicatedStorage
	end
	for index = 2, #path do
		node = node:WaitForChild(path[index], Config.waitSeconds)
		if not node then
			return nil, table.concat(path, ".", 1, index)
		end
	end
	return node
end

local function requireAt(path)
	local instance, missing = resolve(path)
	if not instance then
		return nil, "missing " .. tostring(missing)
	end
	local ok, module = pcall(require, instance)
	if not ok then
		return nil, "require failed for " .. table.concat(path, ".") .. ": " .. tostring(module)
	end
	return module
end

local SideTasks, err = requireAt(Paths.sideTasks)
if not SideTasks then
	return abort(err)
end
local EnumLibrary
EnumLibrary, err = requireAt(Paths.enumLibrary)
if not EnumLibrary then
	return abort(err)
end
local Constants
Constants, err = requireAt(Paths.constants)
if not Constants then
	return abort(err)
end
local SpectateController
SpectateController, err = requireAt(Paths.spectate)
if not SpectateController then
	return abort(err)
end

local UseItem, UpdateCameraRotation
do
	local missing
	UseItem, missing = resolve(Paths.useItem)
	if not UseItem then
		return abort("missing " .. tostring(missing))
	end
	UpdateCameraRotation, missing = resolve(Paths.cameraRotation)
	if not UpdateCameraRotation then
		return abort("missing " .. tostring(missing))
	end
end

-- S1:6925-6930 waits for the local fighter to appear on SideTasks.
local Fighter
do
	local deadline = os.clock() + Config.waitSeconds
	while not Fighter and os.clock() < deadline do
		Fighter = rawget(SideTasks, "_local_fighter")
		if not Fighter then
			task.wait()
		end
	end
	if not Fighter then
		return abort("SideTasks._local_fighter never appeared")
	end
end

-- S1:6910: a clean copy of FireServer so remote calls do not go through instance hooks.
local fireServer
do
	local ok, method = pcall(function()
		return Instance.new("RemoteEvent").FireServer
	end)
	if ok and type(method) == "function" then
		fireServer = method
		if Exec.clonefunction then
			local cloned = Exec.clonefunction(method)
			if type(cloned) == "function" then
				fireServer = cloned
			end
		end
	else
		fireServer = function(remote, ...)
			return remote:FireServer(...)
		end
	end
end
local cameraFireServer = UpdateCameraRotation.FireServer -- S1:14074

local function toEnum(name)
	return EnumLibrary:ToEnum(name)
end

------------------------------------------------------------------------------
-- CFrame encoding (S1:7160-7186)
------------------------------------------------------------------------------
local TWO_PI = 6.283185307179586
local PI = 3.141592653589793
local toOrientation = CFrame.identity.ToOrientation

local function serializeCFrame(cframe)
	local rx, ry, rz = toOrientation(cframe)
	return {
		["\000"] = cframe.X,
		["\001"] = cframe.Y,
		["\002"] = cframe.Z,
		["\003"] = rx,
		["\004"] = ry,
		["\005"] = rz,
	}
end

local function encodeOrientation(cframe)
	local rx, ry = toOrientation(cframe)
	local a = math.clamp(math.floor(rx % TWO_PI / PI / 2 * 256 + 0.5), 0, 255)
	local b = math.clamp(math.floor(ry % TWO_PI / PI / 2 * 256 + 0.5), 0, 255)
	return utf8.char(a) .. utf8.char(b)
end

local function jitterCFrame()
	local random = math.random
	return serializeCFrame(CFrame.new(random() * 0.1, random() * 0.1, random() * 0.1))
end

------------------------------------------------------------------------------
-- raw CFrame read (S2:957 reads the Part __index so our own writes cannot feed back)
------------------------------------------------------------------------------
local readCFrame
do
	local probe = Instance.new("Part")
	local index
	if Exec.getrawmetatable then
		local ok, meta = pcall(Exec.getrawmetatable, probe)
		if ok and type(meta) == "table" and type(meta.__index) == "function" then
			index = meta.__index
		end
	end
	probe:Destroy()
	if index then
		readCFrame = function(part)
			return index(part, "CFrame")
		end
	else
		readCFrame = function(part)
			return part.CFrame
		end
	end
end

------------------------------------------------------------------------------
-- character tracker (S1:13656-13716)
------------------------------------------------------------------------------
local Chars = {}

local function trackPlayer(player)
	local entry = {}
	local connections = {}
	Chars[player] = entry

	local function onChild(child)
		if child:IsA("BasePart") then
			entry[child.Name] = child
		end
	end

	local function onCharacter(character)
		entry.character = character
		entry.spawnTime = tick()
		table.insert(connections, character.ChildAdded:Connect(onChild))
		table.insert(connections, character.ChildRemoved:Connect(function(child)
			if entry[child.Name] == child then
				entry[child.Name] = nil
			end
		end))
		for _, child in ipairs(character:GetChildren()) do
			onChild(child)
		end
		local humanoid = character:WaitForChild("Humanoid", Config.waitSeconds)
		if entry.character == character then
			entry.Humanoid = humanoid
		end
	end

	track(player.CharacterAdded:Connect(onCharacter))
	track(player.CharacterRemoving:Connect(function(character)
		if character == entry.character then
			table.clear(entry)
			for _, connection in ipairs(connections) do
				connection:Disconnect()
			end
			table.clear(connections)
		end
	end))
	table.insert(Cleanup.restores, function()
		for _, connection in ipairs(connections) do
			connection:Disconnect()
		end
	end)

	if player.Character then
		task.spawn(onCharacter, player.Character)
	end
end

track(Players.PlayerAdded:Connect(trackPlayer))
track(Players.PlayerRemoving:Connect(function(player)
	Chars[player] = nil
end))
for _, player in ipairs(Players:GetPlayers()) do
	task.spawn(trackPlayer, player)
end

------------------------------------------------------------------------------
-- duel cache (S1:13718-13755): current duel subject and its dueler table
------------------------------------------------------------------------------
local Duel = { list = {}, current = {} }

local function refreshDuel()
	local subject = SpectateController.CurrentDuelSubject
	if subject then
		Duel.list = subject._duelers_by_player or {}
		Duel.current = subject
	else
		Duel.list = {}
		Duel.current = {}
	end
end
refreshDuel()
if SpectateController.DuelSubjectChanged then
	track(SpectateController.DuelSubjectChanged:Connect(refreshDuel))
end

------------------------------------------------------------------------------
-- fighter helpers
------------------------------------------------------------------------------
-- S1:14092. Returns (holding, equipped).
local function isHoldingItem(fighter, name)
	local equipped = fighter.EquippedItem
	if equipped and equipped.Name == name then
		return true, true
	end
	for _, item in pairs(fighter.Items) do
		if item.Name == name then
			return true, false
		end
	end
	return false, false
end

-- S1:14108-14119: a katana mid-deflect cannot be hit.
local function isDeflecting(fighter)
	local equipped = fighter.EquippedItem
	if not equipped or not equipped._deflect_hash then
		return false
	end
	local cooldown = equipped._attack_cooldown
	return cooldown ~= nil and tick() < cooldown
end

-- S1:14156-14161
local function isInvulnerable(fighter)
	local entity = fighter.Entity
	return (not entity) or (entity._invincibility_visual and true or false)
end

local function localAlive()
	local entry = Chars[LocalPlayer]
	local humanoid = entry and entry.Humanoid
	if not humanoid or humanoid.Health <= 0 then
		return false
	end
	return type(Fighter.Items) == "table" and next(Fighter.Items) ~= nil
end

------------------------------------------------------------------------------
-- spoofing state helpers
------------------------------------------------------------------------------
local function setSpoof(cframe)
	State.spoof = cframe
end

local function applyPhysicsRep()
	if Exec.setthreadidentity and Exec.sethiddenproperty and State.hrp then
		pcall(Exec.setthreadidentity, 8)
		pcall(Exec.sethiddenproperty, State.hrp, "PhysicsRepRootPart", Terrain)
	end
end

------------------------------------------------------------------------------
-- void position (S2:329-423)
------------------------------------------------------------------------------
local DIRECTIONS = {}
do
	for x = -1, 1, 0.1 do
		for y = -1, 1, 0.1 do
			for z = -1, 1, 0.1 do
				if x ~= 0 or y ~= 0 or z ~= 0 then
					table.insert(DIRECTIONS, Vector3.new(x, y, z).Unit)
				end
			end
		end
	end
end

local MapSpots = setmetatable({}, { __mode = "k" }) -- duel subject -> {spots = {...}} | "pending" | "none"

local function computeMapSpots(duel)
	local map = duel.Map
	local model = map and map.Model
	if not model then
		return nil
	end
	local spawns = model:FindFirstChild("Spawns")
	local barriersFolder = model:FindFirstChild("Barriers")
	if not spawns or not barriersFolder then
		return nil
	end
	local origin = Vector3.zero
	local count = 0
	for _, part in ipairs(spawns:GetDescendants()) do
		if part:IsA("BasePart") then
			count = count + 1
			origin = origin + part.Position
		end
	end
	if count > 0 then
		origin = origin / count
	elseif State.realPos then
		origin = State.realPos
	else
		return nil
	end
	local barriers = barriersFolder:GetChildren()
	if #barriers == 0 then
		return nil
	end

	local spots = {}
	for index, direction in ipairs(DIRECTIONS) do
		local active = table.clone(barriers)
		local params = RaycastParams.new()
		params.FilterDescendantsInstances = active
		params.FilterType = Enum.RaycastFilterType.Include
		params.BruteForceAllSlow = true
		local scaled = direction * 500
		local hit = Workspace:Raycast(origin, scaled, params)
		while true do
			params.FilterDescendantsInstances = active
			local from = hit and hit.Position or (origin + scaled)
			local nextHit = Workspace:Raycast(from, origin - from, params)
			if not nextHit then
				if hit then
					table.insert(spots, hit.Position - direction * 10)
				end
				break
			end
			hit = nextHit
			local at = table.find(active, hit.Instance)
			if not at then
				break
			end
			table.remove(active, at)
		end
		if index % 250 == 0 then
			task.wait() -- spread the work, the source does it in one frame
		end
	end
	return spots
end

local function randomVoid()
	return CFrame.new(Random.new():NextUnitVector() * 2147483647)
end

local function voidCFrame()
	if Constants.IS_PRIVATE_SERVER or game.PlaceId ~= Config.game.placeId then
		return randomVoid()
	end
	local duel = Duel.current
	if not duel then
		return nil
	end
	local cached = MapSpots[duel]
	if cached == nil then
		MapSpots[duel] = "pending"
		task.spawn(function()
			local ok, spots = pcall(computeMapSpots, duel)
			if ok and spots and #spots > 0 then
				MapSpots[duel] = spots
			else
				MapSpots[duel] = "none"
			end
		end)
		return randomVoid() -- Assumed: random void while the spot scan runs
	end
	if type(cached) == "table" then
		return CFrame.new(cached[math.random(1, #cached)])
	end
	if cached == "pending" then
		return randomVoid()
	end
	return nil -- no map data: no spoof (S2:406)
end

local function hide(untilGate)
	setSpoof(voidCFrame())
	if untilGate then
		State.physicsGate = tick() + 0.05
	end
end

------------------------------------------------------------------------------
-- void-spam phases (S1:15233-15254)
------------------------------------------------------------------------------
local Spam = { hiding = false, nextFlip = tick() }

local function voidSpamHiding()
	if not Config.voidSpam then
		return false
	end
	local now = tick()
	if now > Spam.nextFlip then
		Spam.hiding = not Spam.hiding
		local attackTime = Config.voidSpamAttack + 0.05 * 2
		local duration = attackTime
		if Spam.hiding then
			duration = Config.voidSpamHide or attackTime
		end
		Spam.nextFlip = now + duration
	end
	return Spam.hiding
end

------------------------------------------------------------------------------
-- camera rotation sender (S1:3651-3668)
------------------------------------------------------------------------------
local cameraBlockTimer
local function sendCameraRotation(cframe, blockLoop)
	cameraFireServer(UpdateCameraRotation, encodeOrientation(cframe), nil)
	if blockLoop then
		State.blockCameraLoop = true
		if cameraBlockTimer then
			pcall(task.cancel, cameraBlockTimer)
		end
		cameraBlockTimer = task.delay(1, function()
			State.blockCameraLoop = false
		end)
	end
end

------------------------------------------------------------------------------
-- UseItem payloads
------------------------------------------------------------------------------
local function fireUseItem(item, enumName, payload)
	if not UseItem or not UseItem:IsDescendantOf(game) then
		return false
	end
	fireServer(UseItem, item:Get("ObjectID"), toEnum(enumName), payload, nil)
	return true
end

local function aimPayload(aimA, aimB, part, extra)
	local payload = {
		["\001"] = {
			["\000"] = serializeCFrame(aimA),
			["\001"] = serializeCFrame(aimB),
			["\002"] = part,
			["\003"] = jitterCFrame(),
		},
	}
	for key, value in pairs(extra) do
		payload[key] = value
	end
	return payload
end

------------------------------------------------------------------------------
-- target selection (S1:15730-15849, S2:106-184, 758-784)
------------------------------------------------------------------------------
local Priority = {}

local function addPriority(player)
	if player == LocalPlayer or Priority[player] then
		return
	end
	Priority[player] = true
	player.AncestryChanged:Once(function()
		Priority[player] = nil
	end)
	if Config.priority.notify then
		notify("added " .. player.Name .. " to ragebot priority")
	end
end

local function evaluate(player, dueler)
	if player == LocalPlayer or dueler._is_ally then
		return nil
	end
	local entry = Chars[player]
	if not entry then
		return nil
	end
	local humanoid = entry.Humanoid
	if not humanoid or humanoid.Health <= 0 then
		return nil
	end
	local head = entry.HitboxHead
	if not head or not head.Parent then
		return nil
	end
	local fighter = dueler.ClientFighter
	if not fighter then
		return nil
	end
	if isDeflecting(fighter) or isInvulnerable(fighter) then
		return nil
	end
	return { part = head, entry = entry, fighter = fighter, name = player.Name, player = player }
end

local function selectTarget()
	local list = Duel.list
	if not list then
		table.clear(Priority)
		return nil
	end
	if Config.priority.enabled then
		if Config.priority.voided then
			for player, dueler in pairs(list) do
				if player ~= LocalPlayer and not dueler._is_ally then
					local entry = Chars[player]
					local root = entry and entry.HumanoidRootPart
					if root and root.Position.Magnitude > 1000000 then
						addPriority(player)
					end
				end
			end
		end
		for player in pairs(Priority) do
			local dueler = list[player]
			if dueler then
				local target = evaluate(player, dueler)
				if target then
					return target
				end
			end
		end
	end
	for player, dueler in pairs(list) do
		local target = evaluate(player, dueler)
		if target then
			return target
		end
	end
	return nil
end

------------------------------------------------------------------------------
-- weapon workers
------------------------------------------------------------------------------
local STAND_OFFSET = Vector3.new(0, 1.75, 0)
local CROUCH_OFFSET = Vector3.new(0, 0.25, 0)

-- Position beside/behind a target holding a Riot Shield, or a random spot around it.
local function approachCFrame(target, shieldDistance, randomDistance)
	local position = target.part.Position
	local holding, equipped = isHoldingItem(target.fighter, "Riot Shield")
	local base
	if holding then
		base = CFrame.new(position) * target.fighter:GetRotationCFrame() * CFrame.new(0, 0, equipped and shieldDistance or -shieldDistance)
	else
		base = CFrame.new(position) + Random.new():NextUnitVector() * randomDistance
	end
	return CFrame.new(base.Position, position)
end

-- Knife: heavy-attack backstab (S2:462-513, S1:15259-15337)
local Knife = { lastPart = nil, readyAt = 0, switchDelay = 0.5 }

local function knifeStep(item, target, dt)
	if Fighter.EquippedItem ~= item then
		task.spawn(Fighter.EquipItem, Fighter, item.Data.ItemIndex)
		hide()
		return "void..."
	end
	if not target then
		hide()
		return "void..."
	end
	local now = tick()
	local part = target.part
	if part ~= Knife.lastPart and Knife.readyAt < now then
		Knife.lastPart = part
		Knife.readyAt = now + Knife.switchDelay
	end
	local aim = approachCFrame(target, 5, 5)
	local strike = part.CFrame * CFrame.new(0, 0, 3)
	if Knife.readyAt < now then
		local keys = item.ViewModel:GetAnimationKeys("HeavyAttack")
		item._heavy_attack_num = item._heavy_attack_num % #keys + 1
		local payload = aimPayload(strike, strike + Vector3.one * 0.01, part, {
			["\002"] = toEnum("HeavyAttack" .. item._heavy_attack_num),
		})
		fireUseItem(item, "StartAiming", payload)
		Knife.readyAt = tick() + item.Info.HeavyAttackCooldown * 0.75
		hide()
		return "backstabbing " .. target.name .. "..."
	end
	if Knife.readyAt < now + math.max(dt, 0.05) then
		setSpoof(aim * CFrame.fromOrientation(0, math.random() / 10, 0))
		sendCameraRotation(strike, true)
		return "backstabbing " .. target.name .. "..."
	end
	hide()
	return string.format("stabbing %s in %.2f... (void)", target.name, Knife.readyAt - tick() - 0.05)
end

-- Melee: spam normal attacks (S2:528-571, S1:15347-15404)
local Melee = { pauseUntil = tick(), nextAttack = tick() }

local function meleeStep(item, target)
	if Fighter.EquippedItem ~= item then
		task.spawn(Fighter.EquipItem, Fighter, item.Data.ItemIndex)
		hide()
		Melee.pauseUntil = tick() + 0.05
		return "void..."
	end
	if not target then
		hide()
		Melee.pauseUntil = tick() + 0.05
		return "void..."
	end
	if voidSpamHiding() then
		hide()
		Melee.pauseUntil = tick() + 0.05
		return "void spamming..."
	end
	local now = tick()
	local aim = approachCFrame(target, 3, 3)
	setSpoof(aim)
	if now >= Melee.pauseUntil and now >= Melee.nextAttack then
		local keys = item.ViewModel:GetAnimationKeys("Attack")
		item._attack_num = item._attack_num % #keys + 1
		Melee.nextAttack = now + 1 / 60
		local payload = aimPayload(aim, aim + Vector3.one * 0.01, target.part, {
			["\002"] = toEnum("Attack" .. item._attack_num),
		})
		fireUseItem(item, "StartShooting", payload)
	end
	return "attacking " .. target.name .. "..."
end

-- Gun (S2:654-753, S1:15451-15727)
-- Returns hasAmmo, noReserve (S2:586-602): usable when hasAmmo or not noReserve.
local function ammoState(item)
	local ammo = item.Data.Ammo or 0
	if ammo > 0 then
		return true, false
	end
	if (item.Data.AmmoReserve or 0) ~= 0 then
		return false, false
	end
	return false, true
end

local function reloadItem(item)
	local results = { item:StartReloading() }
	if not table.remove(results, 1) then
		return
	end
	local action = table.remove(results, 1)
	local args = {}
	for index, value in pairs(results) do
		args[utf8.char(index)] = value
	end
	fireUseItem(item, action, args)
end

local function reloadInProgress(item)
	if item.Info.ReloadType ~= "Segmented" then
		return false
	end
	local threads = item._reload_threads
	local latest = threads and threads[#threads]
	return latest ~= nil and coroutine.status(latest) ~= "dead"
end

local function gunStep(guns, target, status)
	local candidates = {}
	local first, last, step = 1, #guns, 1
	if Config.weapon ~= "primary" then
		first, last, step = #guns, 1, -1
	end
	for index = first, last, step do
		local item = guns[index]
		local hasAmmo, noReserve = ammoState(item)
		if hasAmmo or not noReserve then
			table.insert(candidates, { item, hasAmmo, noReserve })
		end
	end

	local chosen, hasAmmo, noReserve
	for _, candidate in ipairs(candidates) do
		chosen, hasAmmo, noReserve = candidate[1], candidate[2], candidate[3]
		if hasAmmo or not Config.swapWeaponsWhenEmpty then -- conflict 2: S1 semantics
			break
		end
	end

	if not chosen then
		hide(true)
		return "no usable item(s)... (void)"
	end
	if Fighter.EquippedItem ~= chosen then
		task.spawn(Fighter.EquipItem, Fighter, chosen.Data.ItemIndex)
		hide(true)
		return "void..."
	end
	if reloadInProgress(chosen) then
		hide(true)
		return "reloading..."
	end
	local now = tick()
	-- S1:15496 reads settings.picked_up_drop, a separate pick-up feature. Assumed false here.
	if now < (chosen._reload_cooldown or 0) then
		hide(true)
		return "reloading..."
	end
	if status ~= "RoundStarted" then
		hide(true)
		return "void..."
	end
	if not hasAmmo and not noReserve then
		reloadItem(chosen)
		hide(true)
		return "reloading..."
	end
	if not target then
		hide(true)
		return "void..."
	end
	if voidSpamHiding() then
		hide(true)
		return "void spamming..."
	end

	local head = target.part
	local position = head.Position
	local holding, equipped = isHoldingItem(target.fighter, "Riot Shield")
	local aimPosition
	if holding then
		aimPosition = (CFrame.new(position) * target.fighter:GetRotationCFrame() * CFrame.new(0, 0, equipped and 2 or -2)).Position
	else
		aimPosition = position + Vector3.new(0, 3, 0)
	end
	local offset = Fighter:IsCrouching() and CROUCH_OFFSET or STAND_OFFSET
	local aimCFrame = CFrame.new(aimPosition + offset, position)

	setSpoof(CFrame.new(aimPosition) * CFrame.fromOrientation(math.rad(90), 0, 0))
	applyPhysicsRep()

	if now >= State.physicsGate and now >= State.shotGate then
		State.shotGate = now + 1 / 120
		for _ = 1, math.clamp(math.floor(Config.shootAttempts), 1, 2) do
			local extra = { ["\002"] = true }
			if chosen.Name == "Revolver" then
				extra["\003"] = true
			end
			fireUseItem(chosen, "StartShooting", aimPayload(aimCFrame, aimCFrame, head, extra))
		end
	end
	return "killing " .. target.name .. "..."
end

------------------------------------------------------------------------------
-- indicator (Drawing only if the runtime exposes it)
------------------------------------------------------------------------------
local Indicator
if Config.indicator and typeof(Drawing) == "table" and typeof(Drawing.new) == "function" then
	local ok, text = pcall(Drawing.new, "Text")
	if ok and text then
		Indicator = text
		text.Center = true
		text.Outline = true
		text.Size = 16
		text.Color = Color3.new(1, 1, 1)
		text.Visible = false
		table.insert(Cleanup.drawings, text)
	end
end

local function updateIndicator()
	if State.label then
		State.label.Text = "ragebot: " .. (State.enabled and State.status or "off")
	end
	if not Indicator then
		return
	end
	local camera = Workspace.CurrentCamera
	if not camera then
		Indicator.Visible = false
		return
	end
	Indicator.Position = camera.ViewportSize / 2 + Vector2.new(0, 20)
	Indicator.Text = "ragebot: " .. State.status
	Indicator.Visible = State.enabled and Config.indicator
end

------------------------------------------------------------------------------
-- attack cycle (S2:855-921, S1:15863-15968)
------------------------------------------------------------------------------
local function attackCycle(dt)
	State.active = true
	local mode = Config.mode
	local guns = {}
	local knife, melee, fallbackMelee

	for _, item in pairs(Fighter.Items) do
		local kind = item.Info.Type
		if kind == "Gun" then
			table.insert(guns, item)
		elseif mode == "knife" and item.Name == "Knife" then
			knife = item
			break
		elseif kind == "Melee" then
			fallbackMelee = fallbackMelee or item
			if mode == "melee" then
				melee = item
				break
			end
		end
	end

	local worker, argument
	if knife then
		worker, argument = "knife", knife
	elseif melee then
		worker, argument = "melee", melee
	elseif #guns > 0 then
		worker, argument = "gun", guns
	elseif Config.fallbackToMelee and fallbackMelee then
		worker, argument = "melee", fallbackMelee
	end

	if not worker then
		State.status = "invalid weapons for ragebot"
		return
	end

	local status = Duel.current and Duel.current.Data and Duel.current.Data.Status
	local target
	if status == "RoundStarted" then
		target = selectTarget()
	end

	if worker == "knife" then
		State.status = knifeStep(argument, target, dt)
	elseif worker == "melee" then
		State.status = meleeStep(argument, target)
	else
		State.status = gunStep(argument, target, status)
	end
end

------------------------------------------------------------------------------
-- frame loop (S2:962-992)
------------------------------------------------------------------------------
local function resetFrame()
	State.active = false
	State.real = nil
	State.realPos = nil
	State.spoof = nil
end

local antiAim = {
	function()
		if Config.floorHide and State.floorKeyDown and State.realPos then
			setSpoof(CFrame.new(State.realPos - Vector3.new(0, 5, 0)) * CFrame.fromOrientation(math.rad(90), 0, 0))
		end
	end,
}

local function onHeartbeat(dt)
	-- S1:15110-15118: enabled toggle AND keybind state
	local toggle, keybind = Toggles.ragebot_enabled, Options.ragebot_keybind
	State.enabled = (toggle and toggle.Value and keybind and keybind:GetState()) and true or false
	local floorKey = Options.anti_aim_floor_hide_keybind
	State.floorKeyDown = (floorKey and floorKey:GetState()) and true or false

	local hrp = State.hrp
	if not hrp or not hrp.Parent or not localAlive() then
		resetFrame()
		updateIndicator()
		return
	end

	local real = readCFrame(hrp)
	State.real = real
	State.realPos = real.Position
	State.spoof = nil

	if State.enabled then
		local ok, problem = pcall(attackCycle, dt)
		if not ok then
			State.status = "error"
			warn("[UE ragebot] attack cycle error: " .. tostring(problem))
		end
	elseif State.active then
		State.active = false
	end

	if not State.spoof then
		for _, callback in ipairs(antiAim) do
			if callback() then
				break
			end
		end
	end

	if State.spoof then
		hrp.CFrame = State.spoof
	else
		State.real = nil
		State.realPos = nil
	end
	updateIndicator()
end

-- Put the real CFrame back before the camera runs (S2:249-259).
local renderName = HttpService:GenerateGUID(false)
local function bindCharacter(character)
	local root = character:WaitForChild("HumanoidRootPart", Config.waitSeconds)
	if not root then
		return
	end
	State.character = character
	State.hrp = root
	pcall(RunService.UnbindFromRenderStep, RunService, renderName)
	RunService:BindToRenderStep(renderName, Enum.RenderPriority.Camera.Value - 1, function()
		if State.real and State.hrp then
			State.hrp.CFrame = State.real
		end
	end)
	Cleanup.renderBindings[renderName] = true
end

track(LocalPlayer.CharacterAdded:Connect(function(character)
	task.spawn(bindCharacter, character)
end))
track(LocalPlayer.CharacterRemoving:Connect(function(character)
	if character == State.character then
		pcall(RunService.UnbindFromRenderStep, RunService, renderName)
		State.hrp = nil
		State.character = nil
		resetFrame()
	end
end))
if LocalPlayer.Character then
	task.spawn(bindCharacter, LocalPlayer.Character)
end

track(RunService.Heartbeat:Connect(onHeartbeat))

------------------------------------------------------------------------------
-- hooks (each one restored on unload)
------------------------------------------------------------------------------
-- A: attackers join the priority set when the local fighter is hurt (S1:19400-19431, S2:1013-1047).
do
	local hurtEnum = toEnum("HurtEffect")
	local meta
	if Exec.getrawmetatable then
		local ok, result = pcall(Exec.getrawmetatable, Fighter)
		if ok then
			meta = result
		end
	end
	if not meta then
		meta = getmetatable(Fighter)
	end
	local index = type(meta) == "table" and meta.__index or nil
	local original = type(index) == "table" and index.ReplicateFromServer or nil

	if type(Fighter) ~= "table" or type(original) ~= "function" then
		warn("[UE ragebot] UNRESOLVED: Fighter ReplicateFromServer not found, 'attackers' priority disabled. Next: print(getmetatable(fighter).__index) in the live runtime.")
	else
		local function hooked(self, name, ...)
			if name == "EntityChanged" and State.active and Config.priority.enabled and Config.priority.attackers then
				local args = table.pack(...)
				pcall(function()
					if args[1] == hurtEnum then
						for position = 2, args.n do
							local record = args[position]
							if type(record) == "table" and typeof(record["\002"]) == "Instance" then
								local parent = record["\002"].Parent
								local player = parent and Players:GetPlayerFromCharacter(parent)
								if player then
									addPriority(player)
									break
								end
							end
						end
					end
				end)
			end
			return original(self, name, ...)
		end
		if Exec.setfenv and Exec.getfenv then
			pcall(function()
				Exec.setfenv(hooked, Exec.getfenv(original))
			end)
		end
		rawset(Fighter, "ReplicateFromServer", hooked)
		table.insert(Cleanup.restores, function()
			rawset(Fighter, "ReplicateFromServer", nil)
		end)
	end
end

-- B: silence the game's own camera-rotation traffic while the ragebot runs (S1:19597-19741).
do
	if not (Exec.getupvalues and Exec.setupvalue) then
		warn("[UE ragebot] getupvalues/setupvalue missing: camera-rotation hooks skipped")
	else
		local controller = requireAt(Paths.fighterController)
		local utility = requireAt(Paths.utility)
		local loopFunction = controller and controller._CameraReplicationLoop

		if type(loopFunction) ~= "function" or not utility then
			warn("[UE ragebot] UNRESOLVED: FighterController._CameraReplicationLoop or Utility not found. Next: print(FighterController._CameraReplicationLoop) in the live runtime.")
		else
			local function findUpvalue(target)
				local ok, upvalues = pcall(Exec.getupvalues, loopFunction)
				if not ok or type(upvalues) ~= "table" then
					return nil
				end
				for slot, value in pairs(upvalues) do
					if rawequal(value, target) then
						return slot
					end
				end
				return nil
			end

			local function replaceUpvalue(target, replacement, label)
				local slot = findUpvalue(target)
				if not slot then
					warn("[UE ragebot] UNRESOLVED: no upvalue for " .. label .. " in _CameraReplicationLoop (build changed?). Next: dump getupvalues(_CameraReplicationLoop).")
					return
				end
				Exec.setupvalue(loopFunction, slot, replacement)
				table.insert(Cleanup.restores, function()
					pcall(Exec.setupvalue, loopFunction, slot, target)
				end)
			end

			-- sink object: every index/call returns itself, so the loop's FireServer is a no-op
			local sink
			sink = setmetatable({}, {
				__index = function()
					return sink
				end,
				__call = function()
					return sink
				end,
				__newindex = function() end,
				__tostring = function()
					return "ReplicatedStorage"
				end,
				__metatable = "locked",
			})
			local rsProxy = setmetatable({}, {
				__index = function(_, key)
					if State.blockCameraLoop then
						return sink
					end
					local value = RawReplicatedStorage[key]
					if type(value) == "function" then
						return function(_, ...)
							return value(RawReplicatedStorage, ...)
						end
					end
					return value
				end,
				__tostring = function()
					return "ReplicatedStorage"
				end,
				__metatable = "locked",
			})
			replaceUpvalue(RawReplicatedStorage, rsProxy, "ReplicatedStorage")

			local originalEncode = utility.EncodeCameraRotation
			local utilityProxy = setmetatable({
				EncodeCameraRotation = function(_, vector, ...)
					if State.active then
						return "\000\000"
					end
					return originalEncode(utility, vector, ...)
				end,
			}, { __index = utility })
			replaceUpvalue(utility, utilityProxy, "Utility")
		end
	end
end

------------------------------------------------------------------------------
-- physics prerequisites (S1:6821-6829)
------------------------------------------------------------------------------
do
	local originalDestroyHeight = Workspace.FallenPartsDestroyHeight
	local okHeight, originalFallHeight = pcall(function()
		return Workspace.FallHeightEnabled
	end)
	Workspace.FallenPartsDestroyHeight = 0 / 0
	pcall(function()
		Workspace.FallHeightEnabled = false
	end)
	table.insert(Cleanup.restores, function()
		pcall(function()
			Workspace.FallenPartsDestroyHeight = originalDestroyHeight
		end)
		if okHeight then
			pcall(function()
				Workspace.FallHeightEnabled = originalFallHeight
			end)
		end
	end)

	if Config.applyFFlags and Exec.setfflag then
		pcall(Exec.setfflag, "FallHeightToggle", "True")
		local loop = task.spawn(function()
			while not State.unloaded do
				pcall(Exec.setfflag, "S2PhysicsSenderRate", Config.physicsSenderRate)
				task.wait(1)
			end
		end)
		table.insert(Cleanup.threads, loop)
	end
end

------------------------------------------------------------------------------
-- Linoria UI (API as shown in the supplied linoriaui.txt example)
------------------------------------------------------------------------------
local Unload

Library.NotifySide = "Right"
Library.ShowToggleFrameInKeybinds = true -- example line 12: keybind toggles also appear as a tappable toggle

local windowOptions = {
	Title = "UE ragebot rebuild",
	Center = true,
	AutoShow = true,
	Resizable = true,
	NotifySide = "Right",
	TabPadding = 8,
	MenuFadeTime = 0.2,
}
if Config.touchGui then
	windowOptions.Size = UDim2.fromOffset(500, 340) -- Assumed: fits a phone screen
end
local Window = Library:CreateWindow(windowOptions)

local Tabs = {
	Main = Window:AddTab("Main"),
	["UI Settings"] = Window:AddTab("UI Settings"),
}

local TabBox = Tabs.Main:AddLeftTabbox()
local RageTab = TabBox:AddTab("ragebot")

RageTab:AddToggle("ragebot_enabled", { Text = "enabled", Default = false })
	:AddKeyPicker("ragebot_keybind", { Default = Config.keys.toggle.Name, Mode = Config.touchGui and "Always" or "Toggle", Text = "ragebot", NoUI = false })

RageTab:AddToggle("ragebot_void_spam", { Text = "void spam", Default = Config.voidSpam })
local SpamBox = RageTab:AddDependencyBox()
SpamBox:AddSlider("ragebot_void_spam_hide", {
	Text = "hide", Default = Config.voidSpamHide, Min = 0.01, Max = 1, Suffix = "s", Rounding = 2,
	Tooltip = "how long it stays in void for", Compact = true,
})
SpamBox:AddSlider("ragebot_void_spam_attack", {
	Text = "attack", Default = Config.voidSpamAttack, Min = 0.01, Max = 1, Suffix = "s", Rounding = 2,
	Tooltip = "the amount of time attacking before hiding again", Compact = true,
})
SpamBox:SetupDependencies({ { Toggles.ragebot_void_spam, true } })

RageTab:AddSlider("ragebot_shoot_attempts", {
	Text = "shoot attempts", Default = Config.shootAttempts, Min = 1, Max = 2, Suffix = "x", Rounding = 0,
	Tooltip = "how many times it will try to fire your weapon", Compact = true,
})
RageTab:AddDropdown("ragebot_mode", {
	Text = "attack mode", Values = { "gun", "knife", "melee" }, Default = Config.mode,
	Tooltip = "how the ragebot fights, defaulting to gun if not possible",
})
RageTab:AddDropdown("ragebot_weapon", {
	Text = "preferred weapon", Values = { "primary", "secondary" }, Default = Config.weapon,
	Tooltip = "which weapon the ragebot will use first",
})
RageTab:AddDropdown("ragebot_settings", {
	Text = "settings", Values = { "swap weapons when empty", "fallback to melee" }, Multi = true, AllowNull = true,
	Default = Config.fallbackToMelee and 2 or nil,
})

local PriorityTab = TabBox:AddTab("priority")
PriorityTab:AddToggle("ragebot_priority", { Text = "auto prioritize", Tooltip = "prioritizes players for ragebot", Default = Config.priority.enabled })
PriorityTab:AddToggle("ragebot_priority_notification", { Text = "send notification", Default = Config.priority.notify })
PriorityTab:AddDropdown("ragebot_priority_settings", {
	Text = "auto priority settings", Values = { "attackers", "voided players" }, Multi = true,
	Default = { "attackers", "voided players" }, Tooltip = "set how auto priority will target",
})

local MiscGroup = Tabs.Main:AddRightGroupbox("misc")
MiscGroup:AddToggle("anti_aim_floor_hide", { Text = "floor hide", Default = Config.floorHide })
	:AddKeyPicker("anti_aim_floor_hide_keybind", { Default = Config.keys.floorHide.Name, Mode = Config.touchGui and "Always" or "Hold", Text = "floor hide", NoUI = false })
MiscGroup:AddToggle("indicator_ragebot", { Text = "status indicator", Default = Config.indicator })
MiscGroup:AddToggle("apply_fflags", { Text = "apply physics fflags", Default = Config.applyFFlags })

-- UI -> Config. Defaults above come from Config, so the first state matches.
local function multi(option)
	return option.Value or {}
end

local function syncAll()
	Config.voidSpam = Toggles.ragebot_void_spam.Value
	Config.voidSpamHide = Options.ragebot_void_spam_hide.Value
	Config.voidSpamAttack = Options.ragebot_void_spam_attack.Value
	Config.shootAttempts = Options.ragebot_shoot_attempts.Value
	Config.mode = Options.ragebot_mode.Value
	Config.weapon = Options.ragebot_weapon.Value
	local settings = multi(Options.ragebot_settings)
	Config.swapWeaponsWhenEmpty = settings["swap weapons when empty"] == true
	Config.fallbackToMelee = settings["fallback to melee"] == true
	Config.priority.enabled = Toggles.ragebot_priority.Value
	Config.priority.notify = Toggles.ragebot_priority_notification.Value
	local priority = multi(Options.ragebot_priority_settings)
	Config.priority.attackers = priority["attackers"] == true
	Config.priority.voided = priority["voided players"] == true
	Config.floorHide = Toggles.anti_aim_floor_hide.Value
	Config.indicator = Toggles.indicator_ragebot.Value
	Config.applyFFlags = Toggles.apply_fflags.Value
end

for _, element in ipairs({
	Toggles.ragebot_void_spam, Options.ragebot_void_spam_hide, Options.ragebot_void_spam_attack,
	Options.ragebot_shoot_attempts, Options.ragebot_mode, Options.ragebot_weapon, Options.ragebot_settings,
	Toggles.ragebot_priority, Toggles.ragebot_priority_notification, Options.ragebot_priority_settings,
	Toggles.anti_aim_floor_hide, Toggles.indicator_ragebot, Toggles.apply_fflags,
}) do
	element:OnChanged(syncAll)
end
syncAll()

-- UI Settings tab (same structure as the example)
local MenuGroup = Tabs["UI Settings"]:AddLeftGroupbox("Menu")
MenuGroup:AddToggle("KeybindMenuOpen", { Default = Library.KeybindFrame.Visible, Text = "Open Keybind Menu", Callback = function(value) Library.KeybindFrame.Visible = value end })
MenuGroup:AddToggle("ShowCustomCursor", { Text = "Custom Cursor", Default = true, Callback = function(Value) Library.ShowCustomCursor = Value end })
MenuGroup:AddDivider()
MenuGroup:AddLabel("Menu bind"):AddKeyPicker("MenuKeybind", { Default = "RightShift", NoUI = true, Text = "Menu keybind" })
MenuGroup:AddButton("Unload", function() Unload() end)
Library.ToggleKeybind = Options.MenuKeybind

if ThemeManager and SaveManager then
	ThemeManager:SetLibrary(Library)
	SaveManager:SetLibrary(Library)
	SaveManager:IgnoreThemeSettings()
	SaveManager:SetIgnoreIndexes({ "MenuKeybind" })
	ThemeManager:SetFolder("UERagebotRebuild")
	SaveManager:SetFolder("UERagebotRebuild/rivals")
	SaveManager:BuildConfigSection(Tabs["UI Settings"])
	ThemeManager:ApplyToTab(Tabs["UI Settings"])
	SaveManager:LoadAutoloadConfig()
	syncAll()
end

Library:OnUnload(function()
	Unload()
end)

-- On-screen buttons for touch devices: ragebot on/off, menu show/hide, status text.
if Config.touchGui then
	local gui = Instance.new("ScreenGui")
	gui.Name = HttpService:GenerateGUID(false)
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 100

	local parent
	if typeof(gethui) == "function" then
		local ok, result = pcall(gethui)
		if ok then
			parent = result
		end
	end
	local parented = false
	if parent then
		parented = pcall(function()
			gui.Parent = parent
		end)
	end
	if not parented then
		parented = pcall(function()
			gui.Parent = game:GetService("CoreGui")
		end)
	end
	if not parented then
		gui.Parent = LocalPlayer:WaitForChild("PlayerGui")
	end
	table.insert(Cleanup.restores, function()
		gui:Destroy()
	end)

	local function makeButton(text, yOffset)
		local button = Instance.new("TextButton")
		button.Size = UDim2.fromOffset(120, 42)
		button.AnchorPoint = Vector2.new(1, 0)
		button.Position = UDim2.new(1, -10, 0, yOffset)
		button.BackgroundColor3 = Color3.fromRGB(25, 25, 25)
		button.BorderSizePixel = 0
		button.TextColor3 = Color3.new(1, 1, 1)
		button.TextSize = 16
		button.Font = Enum.Font.SourceSansBold
		button.Text = text
		button.Parent = gui
		return button
	end

	local rageButton = makeButton("ragebot: off", 70)
	local menuButton = makeButton("menu", 120)

	local label = Instance.new("TextLabel")
	label.AnchorPoint = Vector2.new(0.5, 0)
	label.Position = UDim2.new(0.5, 0, 0, 40)
	label.Size = UDim2.fromOffset(300, 22)
	label.BackgroundTransparency = 1
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextStrokeTransparency = 0.5
	label.TextSize = 16
	label.Font = Enum.Font.SourceSansBold
	label.Text = "ragebot: off"
	label.Parent = gui
	State.label = label

	local function refreshButton()
		rageButton.Text = "ragebot: " .. (Toggles.ragebot_enabled.Value and "on" or "off")
		rageButton.BackgroundColor3 = Toggles.ragebot_enabled.Value and Color3.fromRGB(40, 120, 60) or Color3.fromRGB(25, 25, 25)
	end
	Toggles.ragebot_enabled:OnChanged(refreshButton)
	refreshButton()

	track(rageButton.Activated:Connect(function()
		Toggles.ragebot_enabled:SetValue(not Toggles.ragebot_enabled.Value)
	end))
	track(menuButton.Activated:Connect(function()
		-- Library:Toggle is not shown in the supplied example, so it is only called if it exists.
		if typeof(Library.Toggle) == "function" then
			pcall(Library.Toggle, Library)
		else
			notify("UNRESOLVED: this Linoria build has no Library:Toggle, set the menu key in UI Settings instead")
		end
	end))
end

------------------------------------------------------------------------------
-- unload
------------------------------------------------------------------------------
Unload = function()
	if State.unloaded then
		return
	end
	State.unloaded = true
	State.enabled = false
	State.active = false

	for _, connection in ipairs(Cleanup.connections) do
		pcall(function()
			connection:Disconnect()
		end)
	end
	table.clear(Cleanup.connections)

	for name in pairs(Cleanup.renderBindings) do
		pcall(RunService.UnbindFromRenderStep, RunService, name)
	end
	pcall(RunService.UnbindFromRenderStep, RunService, renderName)

	for _, thread in ipairs(Cleanup.threads) do
		pcall(task.cancel, thread)
	end
	if cameraBlockTimer then
		pcall(task.cancel, cameraBlockTimer)
	end

	for index = #Cleanup.restores, 1, -1 do
		pcall(Cleanup.restores[index])
	end
	table.clear(Cleanup.restores)

	-- Assumed: PhysicsRepRootPart default is nil (not measured).
	if State.hrp and Exec.setthreadidentity and Exec.sethiddenproperty then
		pcall(Exec.setthreadidentity, 8)
		pcall(Exec.sethiddenproperty, State.hrp, "PhysicsRepRootPart", nil)
	end

	for _, drawing in ipairs(Cleanup.drawings) do
		pcall(function()
			drawing:Remove()
		end)
	end
	table.clear(Cleanup.drawings)

	if rawget(ENV, LABEL) and rawget(ENV, LABEL).Unload == Unload then
		ENV[LABEL] = nil
	end
	-- State.unloaded is already set, so the Library's OnUnload callback returns immediately.
	pcall(Library.Unload, Library)
	print("[UE ragebot] unloaded")
end

ENV[LABEL] = { Config = Config, State = State, Unload = Unload }

print(string.format("[UE ragebot] loaded for %s. Menu key RightShift. Not verified on a live build.", Config.game.name))
