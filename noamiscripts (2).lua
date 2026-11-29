-- noamiscripts

local players = game:GetService("Players")
local runService = game:GetService("RunService")
local userInputService = game:GetService("UserInputService")
local contextActionService = game:GetService("ContextActionService")
local collectionService = game:GetService("CollectionService")
local replicatedStorage = game:GetService("ReplicatedStorage")
local coreGui = game:GetService("CoreGui")
local virtualUser = game:GetService("VirtualUser")

if getgenv().OneTapLoaded then
  pcall(function() getgenv().OneTapLoaded:Destroy() end)
end

if getgenv().OT_UI then
  pcall(function() getgenv().OT_UI:unload_menu() end)
  pcall(function() getgenv().OT_UIExtras.gui:Destroy() end)
end

for _, value in ipairs({
  "OT_AimLoop", "OT_ESPLoop", "OT_TriggerLoop", "OT_FOVLoop", "OT_SpeedLoop", "OT_ThirdLoop",
  "OT_Housekeep",
}) do
  if getgenv()[value] then
    pcall(function() getgenv()[value]:Disconnect() end)
    getgenv()[value] = nil
  end
end

local localPlayer = players.LocalPlayer
local currentCamera = workspace.CurrentCamera
local otCfg = getgenv().OT_cfg or {}

for key, value2 in pairs({
  aimEnabled = false,
  aimHoldKey = Enum.KeyCode.E,
  aimPart = "Head",
  aimSmooth = 25,
  aimFov = 200,
  aimWallCheck = true,
  espEnabled = false,
  espName = true,
  espHealth = true,
  espDistance = false,
  fovCircle = false,
  chams = false,
  thirdPerson = false,
  hitboxExpand = false,
  autoDeploy = false,
  antiAfk = false,
  autoVote = false,
  autoReinject = true,
  silentAim = false,
  triggerbot = false,
  noRecoil = false,
  fastReload = false,
  fastFire = false,
  infiniteAmmo = false,
  walkSpeed = 16,
  jumpPower = 50,
  speedBoost = false,
  jumpBoost = false,
  infiniteJump = false,
}) do
  if otCfg[key] == nil then
    otCfg[key] = value2
  end
end

getgenv().OT_cfg = otCfg
local v1 = require(replicatedStorage.Common.Managers.WeaponManager)
local v2 = require(replicatedStorage.Common.Managers.KillEffectManager)
local v3 = require(replicatedStorage.Common.Managers.NametagManager)
local v4 = require(replicatedStorage.Common.Managers.CharacterManager)
local v5 = require(replicatedStorage.Common.Packets.InventoryPackets)
local v6 = require(replicatedStorage.Common.Packets.MainGamePackets)
local v7 = require(localPlayer.PlayerScripts.Start.Backend.DataClient)
local v8 = require(localPlayer.PlayerScripts.Start.Game.ViewmodelClient)
local v9 = require(localPlayer.PlayerScripts.Start.Game.WeaponClient)
local v10 = v7.waitData()

local otSnapshot = getgenv().OT_Snapshot or {
  primaryWeapon = v10.Data.primaryWeapon,
  secondaryWeapon = v10.Data.secondaryWeapon,
  currentKnife = v10.Data.currentKnife,
  killEffect = v10.Data.killEffect,
  nametag = v10.Data.nametag,
}

getgenv().OT_Snapshot = otSnapshot
local getSecondary, getKnife, getPrimary

if not v4.__OT_hooked then
  getPrimary = v4.getPrimary
  getSecondary = v4.getSecondary
  getKnife = v4.getKnife

  function v4.getPrimary(p1)
    return otSnapshot.primaryWeapon or getPrimary(p1)
  end

  function v4.getSecondary(p2)
    return otSnapshot.secondaryWeapon or getSecondary(p2)
  end

  function v4.getKnife(p3)
    return otSnapshot.currentKnife or getKnife(p3)
  end

  v4.__OT_hooked = true
end

local function f1(p4, p5, p6)
end

local v11 = {
  primaryWeapon = "primaryWeapon",
  secondaryWeapon = "secondaryWeapon",
  currentKnife = "knifeName",
  killEffect = "killEffect",
  nametag = "nametag",
}

local function f2(key2, p7)
  local v12 = v10.Data[key2]
  v10.Data[key2] = p7
  otSnapshot[key2] = p7
  f1(key2, p7, v12)
  local character = localPlayer.Character

  if character and v11[key2] then
    pcall(function() character:SetAttribute(v11[key2], p7) end)
  end

  local currentWeapon

  if character then
    currentWeapon = character:GetAttribute("currentWeapon") or "Primary"

    if key2 == "primaryWeapon" and currentWeapon == "Primary"
      or key2 == "secondaryWeapon" and currentWeapon == "Secondary"
      or key2 == "currentKnife" and currentWeapon == "Knife" then
      pcall(function()
        v8.destroyCurrentWeapon()
        v8.startViewmodel(p7, currentWeapon == "Knife" or nil)
      end)
    end
  end
end

for key3, value3 in pairs({
  equipPrimary = "primaryWeapon",
  equipSecondary = "secondaryWeapon",
  equipKnife = "currentKnife",
  equipKillEffect = "killEffect",
  equipNametag = "nametag",
}) do
  if v5[key3] and v5[key3].send and not v5[key3].__OT_hooked then
    local send = v5[key3].send

    v5[key3].send = function(p8)
      pcall(send, p8)
      f2(value3, p8)
    end

    v5[key3].__OT_hooked = true
  end
end

local ok, result = pcall(function() return debug.getupvalue(v9.fire, 1) end)
local v13

if ok then
  v13 = result
end

local v14

if v13 then
  local ok2, result2 = pcall(function() return debug.getupvalue(v13, 14) end)

  if ok2 and type(result2) == "table" and result2.send then
    v14 = result2
  end
end

local send2

if v14 and not v14.__OT_hooked then
  send2 = v14.send

  function v14.send(p9)
    if otCfg.silentAim and type(p9) == "table" then
      local v15 = 900
      local instance

      for _, value4 in ipairs(collectionService:GetTagged("Character")) do
        if value4 ~= localPlayer.Character and value4:FindFirstChildOfClass("Humanoid")
          and value4.Humanoid.Health > 0 and value4:FindFirstChild("HumanoidRootPart")
          and not value4:FindFirstChild("ForceField") then
          local head = value4:FindFirstChild("Head") or value4.HumanoidRootPart
          local screenPoint, onScreen = currentCamera:WorldToViewportPoint(head.Position)

          if onScreen then
            local magnitude = (Vector2.new(screenPoint.X, screenPoint.Y) - Vector2.new(
              currentCamera.ViewportSize.X / 2, currentCamera.ViewportSize.Y / 2
            )).Magnitude

            if magnitude < v15 then
              if #currentCamera:GetPartsObscuringTarget({ head.Position }, {
                localPlayer.Character, currentCamera:FindFirstChild("Viewmodel"), value4,
              }) == 0 then
                v15 = magnitude
                instance = value4
              end
            end
          end
        end
      end

      if instance then
        local head2 = instance:FindFirstChild("Head") or instance.HumanoidRootPart
        local character2 = localPlayer.Character

        local head3 = character2
        head3 = character2 and localPlayer.Character:FindFirstChild("Head")

        local position = head3 and head3.Position or p9.origin

        p9.hitResult = instance
        p9.hitPart = head2
        p9.position = head2.Position
        p9.origin = position
        p9.direction = (head2.Position - position).Unit
        p9.scoped = true
        p9.quickscope = true
      end
    end

    return send2(p9)
  end

  v14.__OT_hooked = true
end

local getWeaponData

if not v1.__OT_hooked then
  v1.__OT_origConstants = {
    v1.Constants.DEFAULT_RELOAD_TIME, v1.Constants.DEFAULT_PISTOL_RELOAD_TIME,
  }

  getWeaponData = v1.getWeaponData

  function v1.getWeaponData(p10)
    local weaponData = getWeaponData(p10)

    if (otCfg.fastFire or otCfg.fastReload) and type(weaponData) == "table" then
      local copy = table.clone(weaponData)

      if otCfg.fastFire then
        copy.firerate = 40
      end

      if otCfg.fastReload then
        copy.reloadTime = 0.05
      end

      return copy
    end

    return weaponData
  end

  v1.__OT_hooked = true
end

local decreaseBullets = v9 and v9.decreaseBullets and not v9.__OT_ammoHooked
local decreaseBullets2

if decreaseBullets then
  decreaseBullets2 = v9.decreaseBullets

  function v9.decreaseBullets(...)
    if otCfg.infiniteAmmo then
      return
    end

    return decreaseBullets2(...)
  end

  v9.__OT_ammoHooked = true
end

local shoot

if v8.shoot and not v8.__OT_recoilHooked then
  shoot = v8.shoot

  function v8.shoot(...)
    local v16 = shoot(...)

    if otCfg.noRecoil and debug and debug.getupvalues then
      local ok3, upvalues = pcall(debug.getupvalues, shoot)

      if ok3 and upvalues then
        for _, value5 in ipairs(upvalues) do
          if type(value5) == "table" and typeof(value5.Velocity) == "Vector3"
            and typeof(value5.Position) == "Vector3" and typeof(value5.Target) == "Vector3" then
            value5.Velocity = Vector3.new()
            value5.Position = Vector3.new()
            value5.Target = Vector3.new()
          end
        end
      end
    end

    return v16
  end

  v8.__OT_recoilHooked = true
end

local function getHumanoidRootPart(instance2)
  local humanoid = instance2 and instance2:FindFirstChildOfClass("Humanoid")

  return humanoid and humanoid.Health > 0 and instance2:FindFirstChild("HumanoidRootPart")
    and not instance2:FindFirstChild("ForceField")
end

local flag = false

userInputService.InputBegan:Connect(function(input)
  if input.KeyCode == otCfg.aimHoldKey or input.UserInputType == Enum.UserInputType.MouseButton2 then
    flag = true
  end
end)

userInputService.InputEnded:Connect(function(input2)
  if input2.KeyCode == otCfg.aimHoldKey
    or input2.UserInputType == Enum.UserInputType.MouseButton2 then
    flag = false
  end
end)

pcall(function() contextActionService:UnbindAction("OT_AimHold") end)

contextActionService:BindActionAtPriority("OT_AimHold", function(_, p11)
  if p11 == Enum.UserInputState.Begin then
    flag = true
  elseif p11 == Enum.UserInputState.End then
    flag = false
  end

  return Enum.ContextActionResult.Pass
end, false, 3000, otCfg.aimHoldKey)

local genv = getgenv()

genv.OT_AimLoop = runService.RenderStepped:Connect(function(delta)
  if not otCfg.aimEnabled or not flag or not localPlayer.Character
    or not localPlayer.Character:FindFirstChild("HumanoidRootPart") then
    return
  end

  local character3 = localPlayer.Character
  local aimFov = otCfg.aimFov
  local v17
  local vector = Vector2.new(currentCamera.ViewportSize.X / 2, currentCamera.ViewportSize.Y / 2)

  for _, value6 in ipairs(collectionService:GetTagged("Character")) do
    if value6 ~= character3 and getHumanoidRootPart(value6) then
      local findFirstChild = value6:FindFirstChild(otCfg.aimPart) or value6.HumanoidRootPart
      local screenPoint2, onScreen2 = currentCamera:WorldToViewportPoint(findFirstChild.Position)

      if onScreen2 then
        local magnitude2 = (Vector2.new(screenPoint2.X, screenPoint2.Y) - vector).Magnitude

        if magnitude2 < aimFov then
          local v18 = true

          if otCfg.aimWallCheck then
            local ok4, result3 = pcall(function()
              return currentCamera:GetPartsObscuringTarget({ findFirstChild.Position }, {
                character3, currentCamera:FindFirstChild("Viewmodel"), value6,
              })
            end)

            v18 = ok4 and #result3 == 0
          end

          if v18 then
            v17 = findFirstChild
            aimFov = magnitude2
          end
        end
      end
    end
  end

  if not v17 then
    return
  end

  currentCamera.CFrame = currentCamera.CFrame:Lerp(CFrame.new(
    currentCamera.CFrame.Position, v17.Position
  ), math.clamp(
    otCfg.aimSmooth / 100 * (delta * 60), 0, 1
  ))
end)

local map = {}
local map2 = {}
local map3 = {}

local function f3(key4)
  local v19 = map[key4]

  if not v19 then
    return
  end

  pcall(function() v19.hi:Destroy() end)
  pcall(function() v19.bb:Destroy() end)

  map[key4] = nil
end

local function f4(key5)
  local instance3 = map2[key5]

  if not instance3 then
    return
  end

  pcall(function() instance3:Destroy() end)
  map2[key5] = nil
end

local v20 = 0

local genv2 = getgenv()

genv2.OT_ESPLoop = runService.Heartbeat:Connect(function()
  if tick() < v20 then
    return
  end

  v20 = tick() + 0.12

  if not otCfg.espEnabled then
    for key6 in pairs(map) do
      f3(key6)
    end
  end

  if not otCfg.chams then
    for key7 in pairs(map2) do
      f4(key7)
    end
  end

  if not (otCfg.espEnabled or otCfg.chams or otCfg.hitboxExpand) then
    return
  end

  local character4 = localPlayer.Character

  if not character4 then
    return
  end

  local seen = {}
  local seen2 = {}
  local seen3 = {}

  for _, value7 in ipairs(collectionService:GetTagged("Character")) do
    if value7 ~= character4 and getHumanoidRootPart(value7) then
      local v21 = players:GetPlayerFromCharacter(value7) == nil

      if otCfg.espEnabled then
        seen3[value7] = true

        if not map[value7] then
          local otESP = Instance.new("Highlight")
          otESP.Name = "OT_ESP"
          otESP.FillTransparency = 0.7
          otESP.OutlineTransparency = 0
          otESP.FillColor = v21 and Color3.fromRGB(255, 180, 60) or Color3.fromRGB(255, 70, 90)
          otESP.OutlineColor = Color3.new(1, 1, 1)
          otESP.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
          otESP.Parent = value7

          local billboardGui = Instance.new("BillboardGui")
          billboardGui.Size = UDim2.new(0, 180, 0, 30)
          billboardGui.StudsOffset = Vector3.new(0, 3, 0)
          billboardGui.AlwaysOnTop = true
          billboardGui.Parent = value7

          local textLabel = Instance.new("TextLabel")
          textLabel.BackgroundTransparency = 1
          textLabel.Size = UDim2.new(1, 0, 1, 0)
          textLabel.TextColor3 = Color3.new(1, 1, 1)
          textLabel.Font = Enum.Font.GothamBold
          textLabel.TextSize = 13
          textLabel.TextStrokeTransparency = 0
          textLabel.Parent = billboardGui

          map[value7] = { hi = otESP, bb = billboardGui, lbl = textLabel }
        end

        local v22 = map[value7]

        if v22 then
          local list = {}

          if otCfg.espName then
            local getPlayerFromCharacter = players:GetPlayerFromCharacter(value7)

            list[#list + 1] = getPlayerFromCharacter and getPlayerFromCharacter.Name
              or value7.Name .. " [BOT]"
          end

          local humanoid2 = value7:FindFirstChildOfClass("Humanoid")

          if otCfg.espHealth and humanoid2 then
            local v23 = #list
            local ceil = math.ceil
            list[v23 + 1] = ("[%d]"):format(ceil(humanoid2.Health))
          end

          if otCfg.espDistance then
            local v24 = #list
            local position2 = value7.HumanoidRootPart.Position
            local cframe = currentCamera.CFrame
            list[v24 + 1] = ("%dm"):format((position2 - cframe.Position).Magnitude)
          end

          v22.lbl.Text = table.concat(list, "  ")
        end
      end

      if otCfg.chams then
        seen2[value7] = true

        if not map2[value7] then
          local highlight = Instance.new("Highlight")
          highlight.FillTransparency = 0.25
          highlight.OutlineTransparency = 0

          highlight.FillColor = v21 and Color3.fromRGB(255, 150, 0)
            or Color3.fromRGB(0, 180, 255)

          highlight.OutlineColor = Color3.fromRGB(0, 0, 0)
          highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
          highlight.Parent = value7

          map2[value7] = highlight
        end
      end

      local head4 = value7:FindFirstChild("Head")

      if head4 and head4:IsA("BasePart") then
        seen[head4] = true

        if otCfg.hitboxExpand then
          if not map3[head4] then
            map3[head4] = {
              s = head4.Size,
              t = head4.Transparency,
              m = head4.Massless,
              c = head4.CanCollide,
            }
          end

          head4.Size = Vector3.new(6, 6, 6)
          head4.Transparency = 0.75
          head4.Massless = true
          head4.CanCollide = false
        else
          local v25 = map3[head4]

          if v25 then
            local s = v25.s
            local t = v25.t
            local m = v25.m
            local c = v25.c

            head4.Size = s
            head4.Transparency = t
            head4.Massless = m
            head4.CanCollide = c

            map3[head4] = nil
          end
        end
      end
    end
  end

  for key8 in pairs(map) do
    if not seen3[key8] then
      f3(key8)
    end
  end

  for key9 in pairs(map2) do
    if not seen2[key9] then
      f4(key9)
    end
  end

  for key10, value8 in pairs(map3) do
    if not seen[key10] and key10 and key10.Parent then
      local s2 = value8.s
      local t2 = value8.t
      local m2 = value8.m
      local c2 = value8.c

      key10.Size = s2
      key10.Transparency = t2
      key10.Massless = m2
      key10.CanCollide = c2

      map3[key10] = nil
    end
  end
end)

local raycastParams = RaycastParams.new()
raycastParams.FilterType = Enum.RaycastFilterType.Exclude

local v26 = 0

local genv3 = getgenv()

genv3.OT_TriggerLoop = runService.Heartbeat:Connect(function()
  if not otCfg.triggerbot then
    return
  end

  local character5 = localPlayer.Character

  if not character5 or not character5:GetAttribute("deployed")
    or not getHumanoidRootPart(character5) then
    return
  end

  if tick() - v26 < 0.1 then
    return
  end

  local filterDescendantsInstances = { character5 }
  local viewmodel = currentCamera:FindFirstChild("Viewmodel")

  if viewmodel then
    table.insert(filterDescendantsInstances, viewmodel)
  end

  raycastParams.FilterDescendantsInstances = filterDescendantsInstances

  local raycast = workspace:Raycast(
    currentCamera.CFrame.Position, currentCamera.CFrame.LookVector * 800, raycastParams
  )

  if not raycast then
    return
  end

  local model = raycast.Instance:FindFirstAncestorOfClass("Model")

  if not model or not getHumanoidRootPart(model)
    or not collectionService:HasTag(model, "Character") then
    return
  end

  v26 = tick()
  pcall(v9.fire)
end)

local circle

if Drawing then
  circle = Drawing.new("Circle")
  circle.Thickness = 1
  circle.NumSides = 60
  circle.Color = Color3.fromRGB(255, 255, 255)
  circle.Filled = false
  circle.Transparency = 0.9
  circle.Visible = false

  local genv4 = getgenv()

  genv4.OT_FOVLoop = runService.RenderStepped:Connect(function()
    circle.Visible = otCfg.fovCircle
    circle.Radius = otCfg.aimFov

    circle.Position = Vector2.new(
      currentCamera.ViewportSize.X / 2, currentCamera.ViewportSize.Y / 2
    )
  end)
end

local cameraMode = localPlayer.CameraMode
local cameraMinZoomDistance = localPlayer.CameraMinZoomDistance
local cameraMaxZoomDistance = localPlayer.CameraMaxZoomDistance

local genv5 = getgenv()

genv5.OT_ThirdLoop = runService.Heartbeat:Connect(function()
  if otCfg.thirdPerson then
    if localPlayer.CameraMode ~= Enum.CameraMode.Classic then
      localPlayer.CameraMode = Enum.CameraMode.Classic
    end

    localPlayer.CameraMinZoomDistance = 0.5
    localPlayer.CameraMaxZoomDistance = 30
  else
    if localPlayer.CameraMode ~= cameraMode then
      localPlayer.CameraMode = cameraMode
    end

    localPlayer.CameraMinZoomDistance = cameraMinZoomDistance
    localPlayer.CameraMaxZoomDistance = cameraMaxZoomDistance
  end
end)

local function f5(instance4)
  local waitForChild = instance4:WaitForChild("Humanoid", 5)

  if not waitForChild then
    return
  end

  local genv6 = getgenv()

  genv6.OT_SpeedLoop = runService.Heartbeat:Connect(function()
    if not instance4.Parent then
      return
    end

    waitForChild.WalkSpeed = otCfg.speedBoost and otCfg.walkSpeed or 16
    waitForChild.JumpPower = otCfg.jumpBoost and otCfg.jumpPower or 50
  end)
end

if localPlayer.Character then
  task.spawn(f5, localPlayer.Character)
end

localPlayer.CharacterAdded:Connect(f5)

userInputService.JumpRequest:Connect(function()
  if otCfg.infiniteJump and localPlayer.Character
    and localPlayer.Character:FindFirstChildOfClass("Humanoid") then
    localPlayer.Character.Humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
  end
end)

localPlayer.Idled:Connect(function()
  if otCfg.antiAfk then
    virtualUser:CaptureController()
    virtualUser:ClickButton2(Vector2.new())
  end
end)

localPlayer.CharacterAdded:Connect(function(character6)
  task.wait(0.15)

  if otSnapshot.primaryWeapon then
    pcall(function() character6:SetAttribute("primaryWeapon", otSnapshot.primaryWeapon) end)
  end

  if otSnapshot.secondaryWeapon then
    pcall(function() character6:SetAttribute("secondaryWeapon", otSnapshot.secondaryWeapon) end)
  end

  if otSnapshot.currentKnife then
    pcall(function() character6:SetAttribute("knifeName", otSnapshot.currentKnife) end)
  end

  for key11, value9 in pairs(otSnapshot) do
    if value9 then
      v10.Data[key11] = value9
    end
  end
end)

local function f6(key12, p12)
  local v27 = v10.Data[key12]
  v10.Data[key12] = p12
  pcall(function() v10.changed_listeners:Fire("Set", { key12 }, p12, v27) end)
end

local genv7 = getgenv()
genv7.OT_Pinned = getgenv().OT_Pinned or {}

getgenv().OT_Housekeep = task.spawn(function()
  while true do
    task.wait(1)

    for key13, value10 in pairs(getgenv().OT_Pinned) do
      if v10.Data[key13] ~= value10 then
        f6(key13, value10)
      end
    end

    if otCfg.autoDeploy then
      local character7 = localPlayer.Character

      if character7 and not character7:GetAttribute("deployed") then
        pcall(function() v6.deploy.send() end)
      end
    end

    if otCfg.autoVote then
      local gameState = workspace:GetAttribute("gameState")

      if gameState and gameState ~= "game" then
        pcall(function() v6.voteMap.send(math.random(1, 3)) end)
        pcall(function() v6.voteGamemode.send(math.random(1, 3)) end)
      end
    end

    if otCfg.autoReinject and getgenv().OT_UnlockedTotal then
      local data = v10.Data

      if #data.primaries + #data.secondaries + #data.knives + #data.killEffects + #data.nametags
        < getgenv().OT_UnlockedTotal - 5 then
        local function f7(secondaries, p13)
          for _, value11 in ipairs(secondaries) do
            if value11 == p13 then
              return true
            end
          end

          return false
        end

        for key14, value12 in pairs(v1.getWeapons()) do
          local secondaries2 = type(value12) == "table" and value12.isPistol
              and data.secondaries
            or data.primaries

          if not f7(secondaries2, key14) then
            table.insert(secondaries2, key14)
          end
        end
      end
    end
  end
end)

local LIB_URL = "https://raw.githubusercontent.com/i77lhm/Libraries/refs/heads/main/Millenium/Library.lua"

local function patchSource(src)
  local function rep(old, new)
    local i, j = string.find(src, old, 1, true)
    if i then
      src = string.sub(src, 1, i - 1) .. new .. string.sub(src, j + 1)
    else
      warn("[noamiscripts] ui patch anchor not found: " .. string.sub(old, 1, 40))
    end
  end

  -- dropdown label was hardcoded to "Dropdown"
  rep('Text = "Dropdown";', 'Text = cfg.name or "Dropdown";')
  -- dropdown default read from the wrong table
  rep('cfg.default = options.default or (cfg.multi and {cfg.items[1]}) or cfg.items[1] or "None"',
      'cfg.default = options.default or (cfg.multi and {cfg.options[1]}) or cfg.options[1] or "None"')
  -- sliders: accept touch drag
  rep('if cfg.dragging and input.UserInputType == Enum.UserInputType.MouseMovement then',
      'if cfg.dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then')
  rep('if input.UserInputType == Enum.UserInputType.MouseButton1 then\n                    cfg.dragging = false',
      'if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then\n                    cfg.dragging = false')
  -- config save wrote a file without ".cfg" and errored on an empty name box
  rep('writefile(library.directory .. "/configs/" .. flags["config_name_text"] or flags["config_name_list"] .. ".cfg", library:get_config())',
      'writefile(library.directory .. "/configs/" .. (((flags["config_name_text"] or "") ~= "") and flags["config_name_text"] or flags["config_name_list"]) .. ".cfg", library:get_config())')
  -- leftover "32 days left" footer text
  rep('\'<font color="rgb(72, 72, 73)">32 days left, </font>\' .. cfg.name .. cfg.suffix', 'cfg.name .. cfg.suffix')

  return src
end

local library = loadstring(patchSource(game:HttpGet(LIB_URL)))()
getgenv().OT_UI = library

local function notify(text, time)
  pcall(function()
    library.notifications:create_notification({ name = "noamiscripts", info = text })
  end)
end

do
  local window = library:window({ name = "noamiscripts", suffix = "", gameInfo = "noamiscripts" })

  local setUiScale, uiReady

  -- helpers ------------------------------------------------------------
  local function toggle(section, name, key, flag)
    return section:toggle({
      name = name,
      flag = flag,
      type = "toggle",
      enabled = otCfg[key],
      default = otCfg[key],
      seperator = true,
      callback = function(value) otCfg[key] = value end,
    })
  end

  local function slider(section, name, key, flag, min, max, suffix)
    return section:slider({
      name = name,
      flag = flag,
      min = min,
      max = max,
      default = otCfg[key],
      interval = 1,
      suffix = suffix,
      callback = function(value) otCfg[key] = value end,
    })
  end

  -- Info ---------------------------------------------------------------
  window:seperator({ name = "General" })
  local infoTab = window:tab({ name = "Info" })
  do
    local column = infoTab:column({})
    local section = column:section({ name = "noamiscripts", default = true, toggle = false })
    section:label({ name = "noamiscripts", info = "v1" })
  end

  -- Combat -------------------------------------------------------------
  window:seperator({ name = "Features" })
  local combatTab = window:tab({ name = "Combat" })
  do
    local left = combatTab:column({})
    local aim = left:section({ name = "Aim", default = true, toggle = false })
    toggle(aim, "Lock", "aimEnabled", "ot_aim")
    toggle(aim, "Wall Check", "aimWallCheck", "ot_wc")
    aim:dropdown({
      name = "Target Part",
      flag = "ot_part",
      items = { "Head", "Torso", "HumanoidRootPart" },
      default = otCfg.aimPart,
      seperator = true,
      callback = function(value)
        otCfg.aimPart = type(value) == "table" and value[1] or value
      end,
    })
    slider(aim, "FOV", "aimFov", "ot_fov", 20, 500, "px")
    slider(aim, "Smoothness", "aimSmooth", "ot_smooth", 1, 100, "%")

    local adv = left:section({ name = "Advanced", default = true, toggle = false })
    toggle(adv, "Silent Aim", "silentAim", "ot_silent")
    toggle(adv, "Triggerbot", "triggerbot", "ot_trig")

    local right = combatTab:column({})
    local weapon = right:section({ name = "Weapon", default = true, toggle = false })
    toggle(weapon, "No Recoil", "noRecoil", "ot_nr")
    toggle(weapon, "Fast Reload", "fastReload", "ot_fr")
    toggle(weapon, "Fast Fire", "fastFire", "ot_ff")
    toggle(weapon, "Infinite Ammo", "infiniteAmmo", "ot_ia")
    toggle(weapon, "Hitbox Expander", "hitboxExpand", "ot_hb")
  end

  -- Movement -----------------------------------------------------------
  local movementTab = window:tab({ name = "Movement" })
  do
    local left = movementTab:column({})
    local speed = left:section({ name = "Speed", default = true, toggle = false })
    toggle(speed, "Speed Boost", "speedBoost", "ot_sb")
    slider(speed, "Walk Speed", "walkSpeed", "ot_ws", 16, 120)

    local right = movementTab:column({})
    local jump = right:section({ name = "Jump", default = true, toggle = false })
    toggle(jump, "Jump Boost", "jumpBoost", "ot_jb")
    slider(jump, "Jump Power", "jumpPower", "ot_jp", 50, 300)
    toggle(jump, "Infinite Jump", "infiniteJump", "ot_ij")
  end

  -- Visuals ------------------------------------------------------------
  local visualsTab = window:tab({ name = "Visuals" })
  do
    local left = visualsTab:column({})
    local esp = left:section({ name = "ESP", default = true, toggle = false })
    toggle(esp, "Player ESP", "espEnabled", "ot_esp")
    toggle(esp, "Show Name", "espName", "ot_espn")
    toggle(esp, "Show Health", "espHealth", "ot_esph")
    toggle(esp, "Show Distance", "espDistance", "ot_espd")

    local right = visualsTab:column({})
    local extra = right:section({ name = "Extra", default = true, toggle = false })
    toggle(extra, "Chams", "chams", "ot_ch")
    toggle(extra, "FOV Circle", "fovCircle", "ot_fc")
    toggle(extra, "Third Person", "thirdPerson", "ot_tp")
  end

  -- Skins --------------------------------------------------------------
  window:seperator({ name = "Account" })
  local skinsTab = window:tab({ name = "Skins" })
  do
    local column = skinsTab:column({})
    local section = column:section({ name = "CS Unlock All", default = true, toggle = false })
    section:label({ name = "Only affects you.", info = "" })

    section:button({
      name = "Unlock All Skins",
      callback = function()
        local data2 = v10.Data

        local function f8(list2, p14)
          for _, value37 in ipairs(list2) do
            if value37 == p14 then
              return true
            end
          end

          return false
        end

        local count = 0

        for key15, value38 in pairs(v1.getWeapons()) do
          local secondaries3 = type(value38) == "table" and value38.isPistol and data2.secondaries
            or data2.primaries

          if not f8(secondaries3, key15) then
            table.insert(secondaries3, key15)
            count = count + 1
          end
        end

        for key16 in pairs(v1.getKnives()) do
          if not f8(data2.knives, key16) then
            table.insert(data2.knives, key16)
            count = count + 1
          end
        end

        for key17 in pairs(v2.getKillEffects and v2.getKillEffects() or {}) do
          if not f8(data2.killEffects, key17) then
            table.insert(data2.killEffects, key17)
            count = count + 1
          end
        end

        for key18 in pairs(v3.getNametags and v3.getNametags() or {}) do
          if not f8(data2.nametags, key18) then
            table.insert(data2.nametags, key18)
            count = count + 1
          end
        end

        local otUnlockedTotal = #data2.primaries + #data2.secondaries + #data2.knives
          + #data2.killEffects + #data2.nametags

        getgenv().OT_UnlockedTotal = otUnlockedTotal

        notify(("noamiscripts: owned %d items, added %d"):format(otUnlockedTotal, count), 4)
      end,
    })

    toggle(section, "Auto Re-inject on server sync", "autoReinject", "ot_ri")
  end

  -- Stats --------------------------------------------------------------
  local statsTab = window:tab({ name = "Stats" })
  do
    local column = statsTab:column({})
    local section = column:section({ name = "CS Money", default = true, toggle = false })
    section:label({ name = "Only affects you.", info = "" })

    local function statInput(label, key19)
      section:textbox({
        name = label,
        placeholder = tostring(v10.Data[key19] or 0),
        callback = function(value40)
          local v28 = tonumber(value40)

          if not v28 then
            return
          end

          f6(key19, v28)
          getgenv().OT_Pinned[key19] = v28
          notify(("%s set to %d"):format(label, v28), 2)
        end,
      })
    end

    statInput("Money", "money")
    statInput("Gems", "gems")
    statInput("Level", "level")
    statInput("XP", "xp")

    section:button({
      name = "Unpin All",
      callback = function()
        getgenv().OT_Pinned = {}
        notify("Pinned values cleared", 2)
      end,
    })
  end

  -- Misc ---------------------------------------------------------------
  local miscTab = window:tab({ name = "Misc" })
  do
    local column = miscTab:column({})
    local section = column:section({ name = "Misc", default = true, toggle = false })
    toggle(section, "Auto Deploy", "autoDeploy", "ot_ad")
    toggle(section, "Anti AFK", "antiAfk", "ot_afk")
    toggle(section, "Auto Vote Random Map", "autoVote", "ot_vote")

    local panel = column:section({ name = "Panel", default = true, toggle = false })
    panel:slider({
      name = "UI Scale",
      flag = "ot_uiscale",
      min = 30,
      max = 100,
      default = 100,
      interval = 1,
      suffix = "%",
      callback = function(value)
        if uiReady and setUiScale then setUiScale(value / 100, true) end
      end,
    })
    panel:button({
      name = "Destroy Panel",
      callback = function()
        pcall(function() getgenv().OT_UIExtras.gui:Destroy() end)
        pcall(function() library:unload_menu() end)
      end,
    })
  end

  library:init_config(window)

  -- responsive scale, touch drag, show/hide -----------------------------
  if getgenv().OT_UIExtras then
    pcall(function()
      for _, c in ipairs(getgenv().OT_UIExtras.conns) do c:Disconnect() end
      getgenv().OT_UIExtras.gui:Destroy()
    end)
  end

  local extras = { conns = {} }
  getgenv().OT_UIExtras = extras

  local isMobile = userInputService.TouchEnabled and not userInputService.KeyboardEnabled
  local main = window.items.main
  local header = window.items.multi_holder
  local side = window.items.side_frame
  local baseX, baseY = main.Size.X.Offset, main.Size.Y.Offset
  local uiScale = Instance.new("UIScale")
  uiScale.Parent = main
  local manual = false

  local function viewport()
    local cam = workspace.CurrentCamera
    return cam and cam.ViewportSize or Vector2.new(1280, 720)
  end

  local function clampPosition()
    local vp = viewport()
    local w, h = baseX * uiScale.Scale, baseY * uiScale.Scale
    main.Position = UDim2.new(
      0, math.clamp(main.Position.X.Offset, 0, math.max(0, vp.X - w)),
      0, math.clamp(main.Position.Y.Offset, 0, math.max(0, vp.Y - h))
    )
  end

  local function center()
    local vp = viewport()
    local w, h = baseX * uiScale.Scale, baseY * uiScale.Scale
    main.Position = UDim2.new(0, math.floor((vp.X - w) / 2), 0, math.floor((vp.Y - h) / 2))
  end

  function setUiScale(scale, isManual)
    manual = isManual or manual
    uiScale.Scale = math.clamp(scale, 0.3, 1)
    clampPosition()
  end

  local function autoFit()
    if manual then return end
    local vp = viewport()
    local fracY = isMobile and 0.78 or 0.92
    uiScale.Scale = math.clamp(math.min(vp.X * 0.92 / baseX, vp.Y * fracY / baseY), 0.3, 1)
    center()
  end

  autoFit()
  uiReady = true

  local cam = workspace.CurrentCamera
  if cam then
    table.insert(extras.conns, cam:GetPropertyChangedSignal("ViewportSize"):Connect(function()
      autoFit()
      clampPosition()
    end))
  end

  -- touch drag from the header / title (the library only drags with a mouse)
  local function isTouch(input) return input.UserInputType == Enum.UserInputType.Touch end
  local touchStart, touchPos
  for _, handle in ipairs({ header, side }) do
    table.insert(extras.conns, handle.InputBegan:Connect(function(input)
      if isTouch(input) then
        touchStart, touchPos = input.Position, main.Position
      end
    end))
  end

  table.insert(extras.conns, userInputService.InputChanged:Connect(function(input)
    if touchStart and isTouch(input) then
      local d = input.Position - touchStart
      main.Position = UDim2.new(0, touchPos.X.Offset + d.X, 0, touchPos.Y.Offset + d.Y)
      clampPosition()
    end
  end))

  table.insert(extras.conns, userInputService.InputEnded:Connect(function(input)
    if isTouch(input) then touchStart = nil end
  end))

  -- toggle button (draggable, tap to show/hide) + RightShift on PC
  local btnGui = Instance.new("ScreenGui")
  btnGui.Name = "noamiscripts_toggle"
  btnGui.ResetOnSpawn = false
  btnGui.DisplayOrder = 999
  btnGui.IgnoreGuiInset = true
  local okParent = pcall(function() btnGui.Parent = (gethui and gethui()) or coreGui end)
  if not okParent then btnGui.Parent = players.LocalPlayer:WaitForChild("PlayerGui") end
  extras.gui = btnGui

  local size = isMobile and 46 or 36
  local btn = Instance.new("TextButton")
  btn.Size = UDim2.fromOffset(size, size)
  btn.Position = UDim2.new(0, 12, 0.5, -size / 2)
  btn.BackgroundColor3 = Color3.fromRGB(20, 20, 24)
  btn.BackgroundTransparency = 0.1
  btn.BorderSizePixel = 0
  btn.Text = "n"
  btn.TextColor3 = Color3.fromRGB(155, 150, 219)
  btn.Font = Enum.Font.GothamBold
  btn.TextSize = isMobile and 22 or 18
  btn.AutoButtonColor = false
  btn.Parent = btnGui
  Instance.new("UICorner", btn).CornerRadius = UDim.new(1, 0)
  local stroke = Instance.new("UIStroke", btn)
  stroke.Color = Color3.fromRGB(155, 150, 219)
  stroke.Thickness = 1.5

  local function toggleMenu()
    local gui = library.items
    if gui then gui.Enabled = not gui.Enabled end
  end

  local dragging, dragStart, startPos, moved = false, nil, nil, false
  table.insert(extras.conns, btn.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.Touch
      or input.UserInputType == Enum.UserInputType.MouseButton1 then
      dragging, moved = true, false
      dragStart, startPos = input.Position, btn.Position
    end
  end))

  table.insert(extras.conns, userInputService.InputChanged:Connect(function(input)
    if dragging and (input.UserInputType == Enum.UserInputType.Touch
      or input.UserInputType == Enum.UserInputType.MouseMovement) then
      local delta = input.Position - dragStart
      if delta.Magnitude > 6 then moved = true end
      if moved then
        btn.Position = UDim2.new(
          startPos.X.Scale, startPos.X.Offset + delta.X,
          startPos.Y.Scale, startPos.Y.Offset + delta.Y
        )
      end
    end
  end))

  table.insert(extras.conns, userInputService.InputEnded:Connect(function(input)
    if dragging and (input.UserInputType == Enum.UserInputType.Touch
      or input.UserInputType == Enum.UserInputType.MouseButton1) then
      dragging = false
      if not moved then toggleMenu() end
    end
  end))

  table.insert(extras.conns, userInputService.InputBegan:Connect(function(input, processed)
    if not processed and input.KeyCode == Enum.KeyCode.RightShift then
      toggleMenu()
    end
  end))
end

print("[noamiscripts] loaded")
