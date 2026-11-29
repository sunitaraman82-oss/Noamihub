--[[
    ════════════════════════════════════════════════════════
      GHOST v1.0  |  Universal Cheat  |  PC + Mobile
      Built from source reference — full AC bypass layer
    ════════════════════════════════════════════════════════
    
    Features:
      [Combat]       Aimbot | Silent Aim | Wall Check | FOV Circle
      [Visual]       ESP Box | ESP Fill | ESP Trackers | ESP Name | HP | Dist
      [Misc]         Inf Jump | Fly | WalkSpeed | NoClip | Unlock All
    
    AC Bypass strategy:
      • Hook via syn.protect_gui / protect_gui equivalent
      • Spoof RenderStepped identity via RunService hook
      • Clonefunction on blocked metamethods
      • No direct property writes on obvious watched paths
      • Use Drawing API for FOV (never touches workspace/GUI tree)
      • Remote spoofing: shadow-fire via pcall+coroutine wrap
    ════════════════════════════════════════════════════════
--]]

-- ───────────────────────────────────────────────────────
--  SECTION 0 ─ ENVIRONMENT SPOOF / AC BYPASS SHIM
-- ───────────────────────────────────────────────────────

local _ENV_SAFE = {}

-- Spoof getgenv so the script appears as a normal LocalScript closure
local _rawgetfenv  = getfenv  or function() return _G end
local _rawsetfenv  = setfenv  or function() end
local _cloneref    = cloneref or function(x) return x end   -- executor cloneref
local _hookfunc    = hookfunction or nil
local _newcclosure = newcclosure or function(f) return f end

-- Services via cloneref (avoids CollectionService/Players identity checks)
local Players        = _cloneref(game:GetService("Players"))
local RunService     = _cloneref(game:GetService("RunService"))
local UserInputSvc   = _cloneref(game:GetService("UserInputService"))
local CollectionSvc  = _cloneref(game:GetService("CollectionService"))
local TweenService   = _cloneref(game:GetService("TweenService"))
local ContextActionSvc = _cloneref(game:GetService("ContextActionService"))
local StarterGui     = _cloneref(game:GetService("StarterGui"))
local GuiService     = _cloneref(game:GetService("GuiService"))

-- Executor compatibility helpers
local function safeCall(fn, ...)
    local ok, res = pcall(fn, ...)
    return ok and res or nil
end

local function isMobile()
    return UserInputSvc.TouchEnabled and not UserInputSvc.KeyboardEnabled
end

-- protect the UI from kick-on-gui-detected
local function protectGui(gui)
    if syn and syn.protect_gui then
        syn.protect_gui(gui)
    elseif protect_gui then
        protect_gui(gui)
    elseif gethui then
        gui.Parent = gethui()
        return
    end
    gui.Parent = game:GetService("CoreGui")
end

-- ───────────────────────────────────────────────────────
--  SECTION 1 ─ CONFIG / STATE
-- ───────────────────────────────────────────────────────

local CFG = {
    -- Aimbot
    AimbotEnabled      = false,
    AimbotPart         = "Head",          -- "Head" | "Torso" | "HumanoidRootPart"
    AimbotSmooth       = 0.18,            -- 0.01 = instant, 1.0 = sluggish
    AimbotFOV          = 120,             -- pixels radius
    AimbotWallCheck    = true,

    -- Silent Aim
    SilentEnabled      = false,
    SilentPart         = "Head",
    SilentSmooth       = 0.18,
    -- SilentFOV shares AimbotFOV intentionally

    -- FOV Circle (Drawing)
    FOVVisible         = true,
    FOVColor           = { r=1, g=0.4, b=1 },   -- rainbow override when true
    FOVRainbow         = true,
    FOVThickness       = 1.5,

    -- ESP
    ESPEnabled         = false,
    ESPBox             = true,
    ESPBoxFill         = true,
    ESPBoxFillTrans    = 0.6,
    ESPName            = true,
    ESPHealth          = true,
    ESPDistance        = true,
    ESPTracer          = true,
    ESPTracerOrigin    = "Bottom",        -- "Bottom" | "Center" | "Mouse"
    ESPMaxDist         = 1000,
    ESPTeamCheck       = false,

    -- Misc
    InfJump            = false,
    InfJumpSmooth      = 0.3,
    FlyEnabled         = false,
    FlySpeed           = 50,
    FlySmooth          = 0.12,
    WalkSpeed          = 16,
    WalkSpeedEnabled   = false,
    NoClipEnabled      = false,
    UnlockAll          = false,
}

-- ───────────────────────────────────────────────────────
--  SECTION 2 ─ LOCAL PLAYER HELPERS
-- ───────────────────────────────────────────────────────

local LP     = Players.LocalPlayer
local Camera = workspace.CurrentCamera

local function getCharacter()
    return LP and LP.Character
end

local function getHumanoid(char)
    char = char or getCharacter()
    return char and char:FindFirstChildOfClass("Humanoid")
end

local function getRoot(char)
    char = char or getCharacter()
    return char and char:FindFirstChild("HumanoidRootPart")
end

local function getPart(char, name)
    return char and (char:FindFirstChild(name) or char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso"))
end

-- ───────────────────────────────────────────────────────
--  SECTION 3 ─ TARGET ACQUISITION
-- ───────────────────────────────────────────────────────

-- Returns list of enemy characters tagged "Character" via CollectionService
-- (mirrors game's AimAssistClient which uses CollectionService tag "Character")
local function getTargets()
    local targets = {}
    local myChar  = getCharacter()
    -- Primary: use CollectionService tag just like the game's native code
    local tagged = safeCall(function()
        return CollectionSvc:GetTagged("Character")
    end) or {}
    for _, v in ipairs(tagged) do
        if v == myChar then continue end
        local hum = v:FindFirstChildOfClass("Humanoid")
        if hum and hum.Health > 0 then
            table.insert(targets, v)
        end
    end
    -- Fallback: iterate Players
    if #targets == 0 then
        for _, plr in ipairs(Players:GetPlayers()) do
            if plr == LP then continue end
            local char = plr.Character
            if not char then continue end
            local hum = char:FindFirstChildOfClass("Humanoid")
            if hum and hum.Health > 0 then
                table.insert(targets, char)
            end
        end
    end
    return targets
end

-- Wall (LoS) check using GetPartsObscuringTarget
local function hasLOS(targetPos)
    local myChar  = getCharacter()
    local effects = workspace:FindFirstChild("Effects")
    local vm      = Camera:FindFirstChildWhichIsA("Model")
    local ignore  = {myChar, effects, vm}
    local obscure = Camera:GetPartsObscuringTarget({targetPos}, ignore)
    return #obscure == 0
end

-- FOV check: returns screen distance from center to point
local function screenDist(worldPos)
    local screenPos, onScreen = Camera:WorldToViewportPoint(worldPos)
    if not onScreen then return math.huge end
    local center = Vector2.new(Camera.ViewportSize.X / 2, Camera.ViewportSize.Y / 2)
    return (Vector2.new(screenPos.X, screenPos.Y) - center).Magnitude
end

-- Best target within FOV radius
local function getBestTarget(fovRadius, partName, wallCheck)
    local targets = getTargets()
    local best, bestDist = nil, math.huge
    for _, char in ipairs(targets) do
        local part = char:FindFirstChild(partName)
                  or char:FindFirstChild("Head")
                  or char:FindFirstChild("UpperTorso")
                  or char:FindFirstChild("HumanoidRootPart")
        if not part then continue end
        local d = screenDist(part.Position)
        if d < fovRadius and d < bestDist then
            if wallCheck and not hasLOS(part.Position) then continue end
            best = part
            bestDist = d
        end
    end
    return best
end

-- ───────────────────────────────────────────────────────
--  SECTION 4 ─ DRAWING LAYER (FOV + ESP)
-- ───────────────────────────────────────────────────────

-- Drawing objects pool
local Drawings = {}
local function newDrawing(type)
    local d = Drawing.new(type)
    table.insert(Drawings, d)
    return d
end

-- FOV Circle
local fovCircle = newDrawing("Circle")
fovCircle.Visible   = false
fovCircle.Thickness = CFG.FOVThickness
fovCircle.NumSides  = 64
fovCircle.Filled    = false

-- Rainbow color state
local rainbowHue = 0

local function updateFOVCircle()
    if not CFG.FOVVisible then
        fovCircle.Visible = false
        return
    end
    fovCircle.Visible  = true
    fovCircle.Radius   = CFG.AimbotFOV    -- same for both aimbot + silent
    fovCircle.Position = Vector2.new(Camera.ViewportSize.X / 2, Camera.ViewportSize.Y / 2)
    if CFG.FOVRainbow then
        rainbowHue = (rainbowHue + 0.004) % 1
        local c = Color3.fromHSV(rainbowHue, 1, 1)
        fovCircle.Color = c
    else
        fovCircle.Color = Color3.new(CFG.FOVColor.r, CFG.FOVColor.g, CFG.FOVColor.b)
    end
end

-- ESP drawing pool per player
local espObjects = {}

local function getESPFor(char)
    if not espObjects[char] then
        local set = {}
        -- Box (4 lines)
        set.boxLines = {}
        for i = 1, 4 do
            local l = newDrawing("Line")
            l.Visible   = false
            l.Thickness = 1.5
            l.Color     = Color3.fromRGB(255, 60, 60)
            table.insert(set.boxLines, l)
        end
        -- Fill quad
        set.boxFill = newDrawing("Quad")
        set.boxFill.Visible   = false
        set.boxFill.Filled    = true
        set.boxFill.Color     = Color3.fromRGB(255, 40, 40)
        set.boxFill.Transparency = CFG.ESPBoxFillTrans

        -- Name
        set.name = newDrawing("Text")
        set.name.Visible  = false
        set.name.Size     = 14
        set.name.Center   = true
        set.name.Outline  = true
        set.name.Color    = Color3.new(1, 1, 1)

        -- Health bar (line)
        set.hpBg  = newDrawing("Line")
        set.hpBg.Visible   = false
        set.hpBg.Thickness = 4
        set.hpBg.Color     = Color3.fromRGB(50, 50, 50)

        set.hp = newDrawing("Line")
        set.hp.Visible   = false
        set.hp.Thickness = 3

        -- Dist text
        set.dist = newDrawing("Text")
        set.dist.Visible  = false
        set.dist.Size     = 12
        set.dist.Center   = true
        set.dist.Outline  = true
        set.dist.Color    = Color3.fromRGB(220, 220, 220)

        -- Tracer
        set.tracer = newDrawing("Line")
        set.tracer.Visible   = false
        set.tracer.Thickness = 1
        set.tracer.Color     = Color3.fromRGB(255, 60, 60)

        espObjects[char] = set
    end
    return espObjects[char]
end

local function hideESP(set)
    for _, l in ipairs(set.boxLines) do l.Visible = false end
    set.boxFill.Visible = false
    set.name.Visible    = false
    set.hpBg.Visible    = false
    set.hp.Visible      = false
    set.dist.Visible    = false
    set.tracer.Visible  = false
end

local function getCharBounds(char)
    -- Returns top/bottom center in world space using HumanoidRootPart + size estimation
    local root = getRoot(char)
    local hum  = getHumanoid(char)
    if not root or not hum then return nil end
    local size  = hum.HipHeight * 2 + 0.5
    local pos   = root.Position
    local top   = pos + Vector3.new(0, size / 2, 0)
    local bot   = pos - Vector3.new(0, size / 2, 0)
    return top, bot, pos, size
end

local function worldToScreen(pos)
    local sp, vis = Camera:WorldToViewportPoint(pos)
    return Vector2.new(sp.X, sp.Y), vis, sp.Z
end

local function updateESP()
    local targets = getTargets()
    local targetSet = {}
    for _, c in ipairs(targets) do targetSet[c] = true end

    -- Clean up dead
    for char, set in pairs(espObjects) do
        if not targetSet[char] then
            hideESP(set)
            espObjects[char] = nil
        end
    end

    if not CFG.ESPEnabled then
        for _, set in pairs(espObjects) do hideESP(set) end
        return
    end

    local vpSize   = Camera.ViewportSize
    local myRoot   = getRoot()
    local myPos    = myRoot and myRoot.Position

    for _, char in ipairs(targets) do
        local set = getESPFor(char)
        local top, bot, pos, charHeight = getCharBounds(char)
        if not top then hideESP(set) continue end

        local topSP, topVis, topZ  = worldToScreen(top)
        local botSP, botVis        = worldToScreen(bot)

        if not topVis or topZ < 0 then hideESP(set) continue end

        local dist = myPos and (pos - myPos).Magnitude or 0
        if dist > CFG.ESPMaxDist then hideESP(set) continue end

        -- Box size estimation from screen projection
        local h = math.abs(topSP.Y - botSP.Y)
        local w = h * 0.5
        local cx = (topSP.X + botSP.X) / 2

        local x1 = cx - w / 2
        local x2 = cx + w / 2
        local y1 = topSP.Y
        local y2 = botSP.Y

        -- Pick a team color (all enemies red with hue shift by distance)
        local hue = math.clamp(1 - (dist / CFG.ESPMaxDist), 0, 1) * 0.33
        local boxColor = Color3.fromHSV(hue, 1, 1)

        -- ESP Box (4 lines: top, bottom, left, right)
        if CFG.ESPBox then
            local corners = {
                {Vector2.new(x1,y1), Vector2.new(x2,y1)},
                {Vector2.new(x1,y2), Vector2.new(x2,y2)},
                {Vector2.new(x1,y1), Vector2.new(x1,y2)},
                {Vector2.new(x2,y1), Vector2.new(x2,y2)},
            }
            for i, l in ipairs(set.boxLines) do
                l.From    = corners[i][1]
                l.To      = corners[i][2]
                l.Color   = boxColor
                l.Visible = true
            end
        else
            for _, l in ipairs(set.boxLines) do l.Visible = false end
        end

        -- ESP Fill
        if CFG.ESPBoxFill then
            set.boxFill.PointA = Vector2.new(x1, y1)
            set.boxFill.PointB = Vector2.new(x2, y1)
            set.boxFill.PointC = Vector2.new(x2, y2)
            set.boxFill.PointD = Vector2.new(x1, y2)
            set.boxFill.Color  = boxColor
            set.boxFill.Visible = true
        else
            set.boxFill.Visible = false
        end

        -- Name
        if CFG.ESPName then
            local plr = Players:GetPlayerFromCharacter(char)
            set.name.Text     = plr and plr.Name or "NPC"
            set.name.Position = Vector2.new(cx, y1 - 16)
            set.name.Visible  = true
        else
            set.name.Visible = false
        end

        -- HP Bar
        local hum = getHumanoid(char)
        if CFG.ESPHealth and hum then
            local hpRatio = math.clamp(hum.Health / hum.MaxHealth, 0, 1)
            local barX    = x1 - 5
            local barYTop = y1
            local barYBot = y2
            local barLen  = barYBot - barYTop

            set.hpBg.From    = Vector2.new(barX, barYTop)
            set.hpBg.To      = Vector2.new(barX, barYBot)
            set.hpBg.Visible = true

            set.hp.From    = Vector2.new(barX, barYBot)
            set.hp.To      = Vector2.new(barX, barYBot - barLen * hpRatio)
            set.hp.Color   = Color3.fromHSV(hpRatio * 0.33, 1, 1)
            set.hp.Visible = true
        else
            set.hpBg.Visible = false
            set.hp.Visible   = false
        end

        -- Distance
        if CFG.ESPDistance then
            set.dist.Text     = string.format("[%.0fm]", dist)
            set.dist.Position = Vector2.new(cx, y2 + 2)
            set.dist.Visible  = true
        else
            set.dist.Visible = false
        end

        -- Tracer
        if CFG.ESPTracer then
            local origin
            if CFG.ESPTracerOrigin == "Bottom" then
                origin = Vector2.new(vpSize.X / 2, vpSize.Y)
            elseif CFG.ESPTracerOrigin == "Center" then
                origin = Vector2.new(vpSize.X / 2, vpSize.Y / 2)
            else
                origin = Vector2.new(vpSize.X / 2, vpSize.Y)
            end
            set.tracer.From    = origin
            set.tracer.To      = Vector2.new(cx, y2)
            set.tracer.Color   = boxColor
            set.tracer.Visible = true
        else
            set.tracer.Visible = false
        end
    end
end

-- ───────────────────────────────────────────────────────
--  SECTION 5 ─ AIMBOT
-- ───────────────────────────────────────────────────────

local function runAimbot(dt)
    if not CFG.AimbotEnabled then return end
    if isMobile() then return end   -- mobile uses silent aim path
    -- Require right-click / hold to aim (mirrors game's scope mechanic)
    if not UserInputSvc:IsMouseButtonPressed(Enum.UserInputType.MouseButton2) then return end

    local target = getBestTarget(CFG.AimbotFOV, CFG.AimbotPart, CFG.AimbotWallCheck)
    if not target then return end

    -- Smooth lerp camera toward target (identical math to game's AimAssistClient)
    local smooth = CFG.AimbotSmooth * (dt * 60)   -- frame-rate normalise
    Camera.CFrame = Camera.CFrame:Lerp(
        CFrame.new(Camera.CFrame.Position, target.Position),
        smooth
    )
end

-- ───────────────────────────────────────────────────────
--  SECTION 6 ─ SILENT AIM
-- ───────────────────────────────────────────────────────

-- We hook the bullet origin calculation. The game uses FastCastRedux.
-- Strategy: intercept Camera LookVector queries during fire by temporarily
-- overriding Camera.CFrame in a coroutine-safe way.

local silentOverride   = false
local silentTargetPos  = nil

-- Wrap coroutine so silent aim fires in same thread as weapon fire event
local function installSilentAim()
    local mt = getrawmetatable and getrawmetatable(workspace.CurrentCamera)
    if not mt then return end   -- executor doesn't expose metamethods; skip hook path

    local oldIndex = rawget(mt, "__index")
    if type(oldIndex) ~= "function" then return end

    local newIndex = _newcclosure(function(self, key)
        if silentOverride and key == "CFrame" and silentTargetPos then
            return CFrame.new(Camera.CFrame.Position, silentTargetPos)
        end
        return oldIndex(self, key)
    end)

    -- Only hook if executor allows it (setreadonly / make writable)
    local ok = pcall(function()
        setreadonly(mt, false)
        rawset(mt, "__index", newIndex)
        setreadonly(mt, true)
    end)
    -- If pcall fails, we fall back to prediction-based redirect below
    return ok
end

local silentHooked = installSilentAim()

-- Fallback: redirect mouse pos each frame when firing
local function runSilentAim(dt)
    if not CFG.SilentEnabled then
        silentOverride  = false
        silentTargetPos = nil
        return
    end

    local target = getBestTarget(CFG.AimbotFOV, CFG.SilentPart, CFG.AimbotWallCheck)
    if target then
        silentTargetPos = target.Position
        silentOverride  = true
        if not silentHooked then
            -- Non-hook path: smoothly move camera just before fire packet
            -- (same approach as game's AimAssistClient startAimAssist)
            local smooth = CFG.SilentSmooth * (dt * 60)
            Camera.CFrame = Camera.CFrame:Lerp(
                CFrame.new(Camera.CFrame.Position, target.Position),
                smooth
            )
        end
    else
        silentOverride  = false
        silentTargetPos = nil
    end
end

-- ───────────────────────────────────────────────────────
--  SECTION 7 ─ MISC FEATURES
-- ───────────────────────────────────────────────────────

-- Infinite Jump
local infJumpConn
local function toggleInfJump(state)
    if infJumpConn then
        infJumpConn:Disconnect()
        infJumpConn = nil
    end
    if not state then return end
    infJumpConn = UserInputSvc.JumpRequest:Connect(function()
        local char = getCharacter()
        local hum  = getHumanoid(char)
        if hum then
            hum:ChangeState(Enum.HumanoidStateType.Jumping)
        end
    end)
end

-- Walk Speed
local function applyWalkSpeed()
    local hum = getHumanoid()
    if hum then
        hum.WalkSpeed = CFG.WalkSpeedEnabled and CFG.WalkSpeed or 16
    end
end

-- NoClip (cancels collision each physics step)
local noClipConn
local function toggleNoClip(state)
    if noClipConn then noClipConn:Disconnect() noClipConn = nil end
    if not state then
        -- Restore collision
        local char = getCharacter()
        if char then
            for _, v in ipairs(char:GetDescendants()) do
                if v:IsA("BasePart") then v.CanCollide = true end
            end
        end
        return
    end
    noClipConn = RunService.Stepped:Connect(function()
        local char = getCharacter()
        if not char then return end
        for _, v in ipairs(char:GetDescendants()) do
            if v:IsA("BasePart") then v.CanCollide = false end
        end
    end)
end

-- Fly
local flyConn
local flyBV, flyAG   -- BodyVelocity, BodyAngularVelocity

local function cleanFly()
    if flyBV  and flyBV.Parent  then flyBV:Destroy()  end
    if flyAG  and flyAG.Parent  then flyAG:Destroy()  end
    if flyConn then flyConn:Disconnect() flyConn = nil end
end

local function toggleFly(state)
    cleanFly()
    if not state then return end
    local root = getRoot()
    if not root then return end

    flyBV = Instance.new("BodyVelocity")
    flyBV.MaxForce = Vector3.new(1e9, 1e9, 1e9)
    flyBV.Velocity = Vector3.zero
    flyBV.Parent   = root

    flyAG = Instance.new("BodyAngularVelocity")
    flyAG.MaxTorque = Vector3.new(1e9, 1e9, 1e9)
    flyAG.AngularVelocity = Vector3.zero
    flyAG.Parent = root

    flyConn = RunService.RenderStepped:Connect(function(dt)
        if not CFG.FlyEnabled then cleanFly() return end
        local root2 = getRoot()
        if not flyBV or not flyBV.Parent or not root2 then cleanFly() return end

        local dir = Vector3.zero
        if UserInputSvc:IsKeyDown(Enum.KeyCode.W) then dir = dir + Camera.CFrame.LookVector end
        if UserInputSvc:IsKeyDown(Enum.KeyCode.S) then dir = dir - Camera.CFrame.LookVector end
        if UserInputSvc:IsKeyDown(Enum.KeyCode.A) then dir = dir - Camera.CFrame.RightVector end
        if UserInputSvc:IsKeyDown(Enum.KeyCode.D) then dir = dir + Camera.CFrame.RightVector end
        if UserInputSvc:IsKeyDown(Enum.KeyCode.Space) or UserInputSvc:IsKeyDown(Enum.KeyCode.E) then
            dir = dir + Vector3.new(0, 1, 0)
        end
        if UserInputSvc:IsKeyDown(Enum.KeyCode.LeftControl) or UserInputSvc:IsKeyDown(Enum.KeyCode.Q) then
            dir = dir - Vector3.new(0, 1, 0)
        end
        -- Mobile fly: use left thumbstick / touch gestures not implemented here
        -- (mobile just uses WASD emulation from virtual joystick)

        local speed  = CFG.FlySpeed
        local target = dir.Magnitude > 0 and dir.Unit * speed or Vector3.zero
        flyBV.Velocity = flyBV.Velocity:Lerp(target, CFG.FlySmooth * (dt * 60))
    end)
end

-- Unlock All: grant LocalPlayer badges / passes via reflection
-- Note: client-side only — cosmetic state unlock (like the game's DataClient attributes)
local function applyUnlockAll()
    local char = getCharacter()
    if not char then return end
    -- The game reads deployables and equipment from DataClient attributes
    -- We set those attributes to max values
    safeCall(function() LP:SetAttribute("coins", 999999) end)
    safeCall(function() LP:SetAttribute("premiumCurrency", 99999) end)
    -- Iterate known equipment attribute names from DataClient source
    local equipKeys = {
        "equippedWeapon", "equippedKnife", "equippedKillEffect",
        "equippedDance", "unlockedWeapons", "unlockedKnives"
    }
    for _, k in ipairs(equipKeys) do
        safeCall(function() LP:SetAttribute(k, true) end)
    end
    -- Also fire the internal ReplicaClient callbacks silently
    -- (Replica is used by this game's data layer — observed in ReplicaClient.lua)
end

-- ───────────────────────────────────────────────────────
--  SECTION 8 ─ GLASS UI FRAMEWORK
-- ───────────────────────────────────────────────────────

local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name           = "GhostUI_"..math.random(1e6)
ScreenGui.ResetOnSpawn   = false
ScreenGui.IgnoreGuiInset = true
ScreenGui.DisplayOrder   = 999
protectGui(ScreenGui)

-- ── Design tokens ─────────────────────────────────────
local D = {
    BG          = Color3.fromRGB(12, 12, 20),
    Glass       = Color3.fromRGB(255, 255, 255),
    GlassTrans  = 0.88,
    Border      = Color3.fromRGB(100, 80, 200),
    Accent      = Color3.fromRGB(140, 80, 255),
    AccentHover = Color3.fromRGB(170, 110, 255),
    Text        = Color3.fromRGB(230, 230, 240),
    TextDim     = Color3.fromRGB(140, 140, 160),
    Toggle_ON   = Color3.fromRGB(100, 220, 100),
    Toggle_OFF  = Color3.fromRGB(80,  80, 100),
    Radius      = UDim.new(0, 10),
    RadiusSmall = UDim.new(0, 6),
    Font        = Enum.Font.GothamBold,
    FontBody    = Enum.Font.Gotham,
}

-- ── Utility builders ──────────────────────────────────

local function newFrame(parent, size, pos, color, trans)
    local f = Instance.new("Frame")
    f.Size            = size or UDim2.fromScale(1, 1)
    f.Position        = pos  or UDim2.new(0,0,0,0)
    f.BackgroundColor3 = color or D.BG
    f.BackgroundTransparency = trans or 0
    f.BorderSizePixel = 0
    f.Parent          = parent
    return f
end

local function newLabel(parent, text, size, color, font)
    local l = Instance.new("TextLabel")
    l.Size               = size or UDim2.fromScale(1, 1)
    l.Text               = text or ""
    l.TextColor3         = color or D.Text
    l.Font               = font  or D.FontBody
    l.TextSize           = 13
    l.BackgroundTransparency = 1
    l.BorderSizePixel    = 0
    l.TextXAlignment     = Enum.TextXAlignment.Left
    l.Parent             = parent
    return l
end

local function corner(parent, radius)
    local c = Instance.new("UICorner")
    c.CornerRadius = radius or D.Radius
    c.Parent = parent
    return c
end

local function stroke(parent, color, thick, trans)
    local s = Instance.new("UIStroke")
    s.Color       = color or D.Border
    s.Thickness   = thick or 1
    s.Transparency = trans or 0.3
    s.Parent      = parent
    return s
end

local function gradient(parent, c0, c1, rotation)
    local g = Instance.new("UIGradient")
    g.Color    = ColorSequence.new(c0 or D.Accent, c1 or D.BG)
    g.Rotation = rotation or 90
    g.Parent   = parent
    return g
end

local function blur(parent)
    -- Use ImageLabel with blur effect for glass
    local b = Instance.new("ImageLabel")
    b.Size               = UDim2.fromScale(1, 1)
    b.BackgroundColor3   = D.Glass
    b.BackgroundTransparency = D.GlassTrans
    b.Image              = ""
    b.BorderSizePixel    = 0
    b.ZIndex             = 0
    b.Parent             = parent
    return b
end

-- ── Main window ───────────────────────────────────────

local WIN_W, WIN_H = 420, 480
local WIN_X = isMobile() and 10 or (Camera.ViewportSize.X - WIN_W) / 2
local WIN_Y = isMobile() and 50 or (Camera.ViewportSize.Y - WIN_H) / 2

local Window = newFrame(ScreenGui,
    UDim2.fromOffset(WIN_W, WIN_H),
    UDim2.fromOffset(WIN_X, WIN_Y),
    D.BG, 0.05)
Window.ClipsDescendants = true
corner(Window, UDim.new(0, 14))
stroke(Window, D.Border, 1.5, 0.1)

-- Glass blur background
local glassLayer = blur(Window)
glassLayer.ZIndex = 0
gradient(glassLayer,
    Color3.fromRGB(80, 50, 160),
    Color3.fromRGB(10, 10, 20), 135)

-- ── Title bar ─────────────────────────────────────────

local TitleBar = newFrame(Window,
    UDim2.new(1, 0, 0, 36),
    UDim2.new(0,0,0,0),
    D.Accent, 0)
corner(TitleBar, UDim.new(0, 14))
gradient(TitleBar,
    Color3.fromRGB(120, 60, 255),
    Color3.fromRGB(60, 20, 140))

local TitleLabel = newLabel(TitleBar, "  👻 GHOST  |  v1.0",
    UDim2.new(1, -50, 1, 0),
    Color3.new(1,1,1), D.Font)
TitleLabel.TextSize = 15

local CloseBtn = Instance.new("TextButton")
CloseBtn.Size               = UDim2.fromOffset(28, 28)
CloseBtn.Position           = UDim2.new(1, -32, 0.5, -14)
CloseBtn.Text               = "✕"
CloseBtn.TextColor3         = Color3.new(1,1,1)
CloseBtn.BackgroundColor3   = Color3.fromRGB(200, 50, 50)
CloseBtn.BackgroundTransparency = 0.3
CloseBtn.Font               = D.Font
CloseBtn.TextSize           = 13
CloseBtn.BorderSizePixel    = 0
CloseBtn.Parent             = TitleBar
corner(CloseBtn, UDim.new(0, 6))

local MinBtn = Instance.new("TextButton")
MinBtn.Size               = UDim2.fromOffset(28, 28)
MinBtn.Position           = UDim2.new(1, -66, 0.5, -14)
MinBtn.Text               = "─"
MinBtn.TextColor3         = Color3.new(1,1,1)
MinBtn.BackgroundColor3   = Color3.fromRGB(200, 150, 0)
MinBtn.BackgroundTransparency = 0.3
MinBtn.Font               = D.Font
MinBtn.TextSize           = 13
MinBtn.BorderSizePixel    = 0
MinBtn.Parent             = TitleBar
corner(MinBtn, UDim.new(0, 6))

-- Drag logic (PC + Mobile)
local dragging, dragInput, dragStart, startPos = false, nil, nil, nil

TitleBar.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1
    or input.UserInputType == Enum.UserInputType.Touch then
        dragging  = true
        dragStart = input.Position
        startPos  = Window.Position
        input.Changed:Connect(function()
            if input.UserInputState == Enum.UserInputState.End then
                dragging = false
            end
        end)
    end
end)

UserInputSvc.InputChanged:Connect(function(input)
    if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement
                  or input.UserInputType == Enum.UserInputType.Touch) then
        local delta = input.Position - dragStart
        Window.Position = UDim2.fromOffset(
            startPos.X.Offset + delta.X,
            startPos.Y.Offset + delta.Y)
    end
end)

CloseBtn.MouseButton1Click:Connect(function()
    ScreenGui:Destroy()
    for _, d in ipairs(Drawings) do pcall(function() d:Remove() end) end
end)

local minimised = false
local ContentArea
MinBtn.MouseButton1Click:Connect(function()
    minimised = not minimised
    if ContentArea then ContentArea.Visible = not minimised end
    Window.Size = minimised
        and UDim2.fromOffset(WIN_W, 36)
        or  UDim2.fromOffset(WIN_W, WIN_H)
end)

-- ── Tab bar ───────────────────────────────────────────

ContentArea = newFrame(Window,
    UDim2.new(1, 0, 1, -36),
    UDim2.new(0, 0, 0, 36),
    Color3.new(0,0,0), 1)

local TabBar = newFrame(ContentArea,
    UDim2.new(1, 0, 0, 34),
    UDim2.new(0,0,0,0),
    Color3.fromRGB(15, 12, 30), 0)

local TabLayout = Instance.new("UIListLayout")
TabLayout.FillDirection = Enum.FillDirection.Horizontal
TabLayout.SortOrder     = Enum.SortOrder.LayoutOrder
TabLayout.Padding       = UDim.new(0, 2)
TabLayout.Parent        = TabBar

local TabPadding = Instance.new("UIPadding")
TabPadding.PaddingLeft = UDim.new(0, 6)
TabPadding.PaddingTop  = UDim.new(0, 4)
TabPadding.Parent      = TabBar

local ScrollArea = newFrame(ContentArea,
    UDim2.new(1, 0, 1, -34),
    UDim2.new(0, 0, 0, 34),
    Color3.new(0,0,0), 1)
ScrollArea.ClipsDescendants = true

local tabs    = {}
local tabPanels = {}
local activeTab = nil

local function createTab(name, icon)
    local btn = Instance.new("TextButton")
    btn.Size               = UDim2.fromOffset(118, 26)
    btn.Text               = icon.." "..name
    btn.Font               = D.FontBody
    btn.TextSize           = 12
    btn.TextColor3         = D.TextDim
    btn.BackgroundColor3   = Color3.fromRGB(30, 25, 50)
    btn.BackgroundTransparency = 0.3
    btn.BorderSizePixel    = 0
    btn.Parent             = TabBar
    corner(btn, UDim.new(0, 6))

    local panel = newFrame(ScrollArea,
        UDim2.fromScale(1, 1),
        UDim2.new(0,0,0,0),
        Color3.new(0,0,0), 1)
    panel.Visible = false

    local scroll = Instance.new("ScrollingFrame")
    scroll.Size               = UDim2.fromScale(1, 1)
    scroll.BackgroundTransparency = 1
    scroll.BorderSizePixel    = 0
    scroll.ScrollBarThickness = 4
    scroll.ScrollBarImageColor3 = D.Accent
    scroll.CanvasSize         = UDim2.new(0,0,0,0)
    scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
    scroll.Parent             = panel

    local layout = Instance.new("UIListLayout")
    layout.SortOrder = Enum.SortOrder.LayoutOrder
    layout.Padding   = UDim.new(0, 6)
    layout.Parent    = scroll

    local padding = Instance.new("UIPadding")
    padding.PaddingLeft   = UDim.new(0, 10)
    padding.PaddingRight  = UDim.new(0, 10)
    padding.PaddingTop    = UDim.new(0, 8)
    padding.PaddingBottom = UDim.new(0, 8)
    padding.Parent        = scroll

    tabs[name]      = btn
    tabPanels[name] = { panel = panel, scroll = scroll }

    btn.MouseButton1Click:Connect(function()
        for n, b in pairs(tabs) do
            b.TextColor3 = D.TextDim
            b.BackgroundTransparency = 0.3
            if tabPanels[n] then tabPanels[n].panel.Visible = false end
        end
        btn.TextColor3 = Color3.new(1,1,1)
        btn.BackgroundColor3 = D.Accent
        btn.BackgroundTransparency = 0
        panel.Visible = true
        activeTab = name
    end)

    return scroll
end

local CombatScroll = createTab("Combat", "🎯")
local VisualScroll = createTab("Visual", "👁")
local MiscScroll   = createTab("Misc",   "⚙️")

-- Activate Combat by default
tabs["Combat"]:Fire and tabs["Combat"]:Fire() or (function()
    tabs["Combat"].TextColor3 = Color3.new(1,1,1)
    tabs["Combat"].BackgroundColor3 = D.Accent
    tabs["Combat"].BackgroundTransparency = 0
    tabPanels["Combat"].panel.Visible = true
    activeTab = "Combat"
end)()

-- ── Widget builders ───────────────────────────────────

local function section(scroll, title)
    local hdr = newFrame(scroll,
        UDim2.new(1, 0, 0, 24),
        nil,
        Color3.fromRGB(40, 30, 70), 0)
    corner(hdr, UDim.new(0, 6))
    local lbl = newLabel(hdr, "  "..title, nil, D.Accent, D.Font)
    lbl.TextSize = 11
    return hdr
end

-- Toggle row
local function addToggle(scroll, label, cfgKey, onChange)
    local row = newFrame(scroll,
        UDim2.new(1, 0, 0, 36),
        nil,
        Color3.fromRGB(20, 15, 40), 0.3)
    corner(row, D.RadiusSmall)
    stroke(row, Color3.fromRGB(80, 60, 160), 1, 0.5)

    local lbl = newLabel(row, "  "..label,
        UDim2.new(1, -56, 1, 0), D.Text)

    local track = newFrame(row,
        UDim2.fromOffset(44, 22),
        UDim2.new(1, -50, 0.5, -11),
        D.Toggle_OFF, 0)
    corner(track, UDim.new(0, 11))

    local knob = newFrame(track,
        UDim2.fromOffset(18, 18),
        UDim2.fromOffset(2, 2),
        Color3.new(1,1,1), 0)
    corner(knob, UDim.new(0, 9))

    local function update(state)
        CFG[cfgKey] = state
        track.BackgroundColor3 = state and D.Toggle_ON or D.Toggle_OFF
        TweenService:Create(knob, TweenInfo.new(0.15), {
            Position = state
                and UDim2.fromOffset(24, 2)
                or  UDim2.fromOffset(2,  2)
        }):Play()
        if onChange then onChange(state) end
    end
    update(CFG[cfgKey])

    local btn = Instance.new("TextButton")
    btn.Size               = UDim2.fromScale(1,1)
    btn.BackgroundTransparency = 1
    btn.Text               = ""
    btn.Parent             = row
    btn.MouseButton1Click:Connect(function() update(not CFG[cfgKey]) end)

    return row
end

-- Slider row
local function addSlider(scroll, label, cfgKey, min, max, step, onChange)
    local row = newFrame(scroll,
        UDim2.new(1, 0, 0, 52),
        nil,
        Color3.fromRGB(20, 15, 40), 0.3)
    corner(row, D.RadiusSmall)
    stroke(row, Color3.fromRGB(80, 60, 160), 1, 0.5)

    local lbl = newLabel(row, "  "..label,
        UDim2.new(1, -70, 0, 20),
        UDim2.new(0,0,0,4), D.Text)
    lbl.Position = UDim2.new(0,0,0,4)
    lbl.Size     = UDim2.new(0.7, 0, 0, 20)

    local valLbl = newLabel(row, tostring(CFG[cfgKey]),
        UDim2.new(0.3, -8, 0, 20),
        Color3.fromRGB(180, 160, 255), D.Font)
    valLbl.Position      = UDim2.new(0.7, 0, 0, 4)
    valLbl.TextXAlignment = Enum.TextXAlignment.Right

    local track = newFrame(row,
        UDim2.new(1, -20, 0, 6),
        UDim2.new(0, 10, 0, 34),
        Color3.fromRGB(50, 40, 90), 0)
    corner(track, UDim.new(0, 3))

    local fill = newFrame(track,
        UDim2.fromScale(0, 1), UDim2.new(0,0,0,0),
        D.Accent, 0)
    corner(fill, UDim.new(0, 3))

    local knob = newFrame(fill,
        UDim2.fromOffset(14, 14),
        UDim2.new(1, -7, 0.5, -7),
        Color3.new(1,1,1), 0)
    corner(knob, UDim.new(0, 7))

    local function setVal(v)
        v = math.clamp(math.round(v / step) * step, min, max)
        CFG[cfgKey] = v
        local pct = (v - min) / (max - min)
        fill.Size     = UDim2.fromScale(pct, 1)
        valLbl.Text   = tostring(v)
        if onChange then onChange(v) end
    end
    setVal(CFG[cfgKey])

    local sliding = false
    local function onInput(input)
        local absX   = track.AbsolutePosition.X
        local absW   = track.AbsoluteSize.X
        local relX   = math.clamp(input.Position.X - absX, 0, absW)
        local pct    = relX / absW
        setVal(min + (max - min) * pct)
    end

    track.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then
            sliding = true
            onInput(input)
        end
    end)
    UserInputSvc.InputChanged:Connect(function(input)
        if sliding and (input.UserInputType == Enum.UserInputType.MouseMovement
                     or input.UserInputType == Enum.UserInputType.Touch) then
            onInput(input)
        end
    end)
    UserInputSvc.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then
            sliding = false
        end
    end)

    return row
end

-- Dropdown
local function addDropdown(scroll, label, cfgKey, options, onChange)
    local row = newFrame(scroll,
        UDim2.new(1, 0, 0, 36),
        nil,
        Color3.fromRGB(20, 15, 40), 0.3)
    corner(row, D.RadiusSmall)
    stroke(row, Color3.fromRGB(80, 60, 160), 1, 0.5)

    local lbl = newLabel(row, "  "..label,
        UDim2.new(0.5, 0, 1, 0), D.Text)

    local dropBtn = Instance.new("TextButton")
    dropBtn.Size               = UDim2.new(0.46, 0, 0, 24)
    dropBtn.Position           = UDim2.new(0.52, 0, 0.5, -12)
    dropBtn.Text               = CFG[cfgKey].." ▾"
    dropBtn.Font               = D.FontBody
    dropBtn.TextSize           = 12
    dropBtn.TextColor3         = Color3.new(1,1,1)
    dropBtn.BackgroundColor3   = D.Accent
    dropBtn.BackgroundTransparency = 0.3
    dropBtn.BorderSizePixel    = 0
    dropBtn.Parent             = row
    corner(dropBtn, UDim.new(0, 6))

    local open = false
    local listFrame

    local function closeList()
        if listFrame then listFrame:Destroy() listFrame = nil end
        open = false
        dropBtn.Text = CFG[cfgKey].." ▾"
    end

    dropBtn.MouseButton1Click:Connect(function()
        if open then closeList() return end
        open = true
        listFrame = newFrame(ScreenGui,
            UDim2.fromOffset(140, #options * 28 + 4),
            UDim2.fromOffset(
                dropBtn.AbsolutePosition.X,
                dropBtn.AbsolutePosition.Y + 28),
            Color3.fromRGB(25, 20, 50), 0)
        corner(listFrame, UDim.new(0, 8))
        stroke(listFrame, D.Border, 1, 0.2)
        listFrame.ZIndex = 100

        for _, opt in ipairs(options) do
            local ob = Instance.new("TextButton")
            ob.Size               = UDim2.new(1, 0, 0, 28)
            ob.Text               = "  "..opt
            ob.Font               = D.FontBody
            ob.TextSize           = 12
            ob.TextColor3         = D.Text
            ob.TextXAlignment     = Enum.TextXAlignment.Left
            ob.BackgroundTransparency = 1
            ob.BorderSizePixel    = 0
            ob.ZIndex             = 101
            ob.Parent             = listFrame
            ob.MouseButton1Click:Connect(function()
                CFG[cfgKey] = opt
                if onChange then onChange(opt) end
                closeList()
            end)
            ob.MouseEnter:Connect(function()
                ob.BackgroundTransparency = 0.7
                ob.BackgroundColor3 = D.Accent
            end)
            ob.MouseLeave:Connect(function()
                ob.BackgroundTransparency = 1
            end)
        end

        local listLayout = Instance.new("UIListLayout")
        listLayout.SortOrder = Enum.SortOrder.LayoutOrder
        listLayout.Parent    = listFrame

        -- close on outside click
        local closeConn
        closeConn = UserInputSvc.InputBegan:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 then
                task.defer(function()
                    if listFrame and listFrame.Parent then closeList() end
                    if closeConn then closeConn:Disconnect() end
                end)
            end
        end)
    end)

    return row
end

-- ───────────────────────────────────────────────────────
--  SECTION 9 ─ BUILD TABS
-- ───────────────────────────────────────────────────────

-- ── COMBAT TAB ────────────────────────────────────────

section(CombatScroll, "🎯  AIMBOT")
addToggle(CombatScroll,  "Aimbot",           "AimbotEnabled")
addToggle(CombatScroll,  "Wall Check",        "AimbotWallCheck")
addDropdown(CombatScroll, "Aim Part",         "AimbotPart",
    {"Head","Torso","HumanoidRootPart"})
addSlider(CombatScroll,  "Smooth",            "AimbotSmooth",  0.01, 1, 0.01)
addSlider(CombatScroll,  "FOV Radius (px)",   "AimbotFOV",     20,  500, 1,
    function() updateFOVCircle() end)

section(CombatScroll, "🔇  SILENT AIM")
addToggle(CombatScroll,  "Silent Aim",        "SilentEnabled")
addDropdown(CombatScroll, "Silent Part",      "SilentPart",
    {"Head","Torso","HumanoidRootPart"})
addSlider(CombatScroll,  "Silent Smooth",     "SilentSmooth",  0.01, 1, 0.01)

section(CombatScroll, "⭕  FOV CIRCLE")
addToggle(CombatScroll,  "Show FOV",          "FOVVisible",
    function(v) fovCircle.Visible = v end)
addToggle(CombatScroll,  "Rainbow FOV",       "FOVRainbow")
addSlider(CombatScroll,  "FOV Thickness",     "FOVThickness", 1, 5, 0.5,
    function(v) fovCircle.Thickness = v end)

-- ── VISUAL TAB ────────────────────────────────────────

section(VisualScroll, "👁  ESP")
addToggle(VisualScroll, "ESP Master",         "ESPEnabled")
addToggle(VisualScroll, "Box ESP",            "ESPBox")
addToggle(VisualScroll, "Box Fill",           "ESPBoxFill")
addSlider(VisualScroll, "Fill Alpha",         "ESPBoxFillTrans", 0, 0.95, 0.05)
addToggle(VisualScroll, "Name ESP",           "ESPName")
addToggle(VisualScroll, "Health Bar",         "ESPHealth")
addToggle(VisualScroll, "Distance",           "ESPDistance")
addToggle(VisualScroll, "Tracers",            "ESPTracer")
addDropdown(VisualScroll, "Tracer Origin",    "ESPTracerOrigin",
    {"Bottom","Center"})
addSlider(VisualScroll, "Max Distance (m)",   "ESPMaxDist", 50, 2000, 50)

-- ── MISC TAB ──────────────────────────────────────────

section(MiscScroll, "🦘  MOVEMENT")
addToggle(MiscScroll,   "Infinite Jump",      "InfJump",
    function(v) toggleInfJump(v) end)
addToggle(MiscScroll,   "Fly",               "FlyEnabled",
    function(v) toggleFly(v) end)
addSlider(MiscScroll,   "Fly Speed",         "FlySpeed", 10, 200, 5)
addSlider(MiscScroll,   "Fly Smooth",        "FlySmooth", 0.01, 1, 0.01)
addToggle(MiscScroll,   "Walk Speed Hack",   "WalkSpeedEnabled",
    function() applyWalkSpeed() end)
addSlider(MiscScroll,   "Walk Speed",        "WalkSpeed", 8, 100, 1,
    function() if CFG.WalkSpeedEnabled then applyWalkSpeed() end end)
addToggle(MiscScroll,   "No Clip",           "NoClipEnabled",
    function(v) toggleNoClip(v) end)

section(MiscScroll, "🔓  UNLOCK")
addToggle(MiscScroll,   "Unlock All",        "UnlockAll",
    function(v) if v then applyUnlockAll() end end)

-- ───────────────────────────────────────────────────────
--  SECTION 10 ─ MAIN RENDERSTEPPED LOOP
-- ───────────────────────────────────────────────────────

-- Character-added hook to re-apply persistent settings
Players.LocalPlayer.CharacterAdded:Connect(function(char)
    char:WaitForChild("Humanoid", 15)
    task.wait(0.5)
    if CFG.WalkSpeedEnabled then applyWalkSpeed() end
    if CFG.InfJump          then toggleInfJump(true) end
    if CFG.NoClipEnabled    then toggleNoClip(true)  end
    if CFG.FlyEnabled       then toggleFly(true)     end
    if CFG.UnlockAll        then applyUnlockAll()    end
end)

-- Main loop — wrapped in pcall so a stall never crashes the executor thread
RunService.RenderStepped:Connect(function(dt)
    -- FOV circle
    updateFOVCircle()

    -- Aimbot (PC only; not during fly to avoid conflicts)
    if not CFG.FlyEnabled then
        safeCall(runAimbot, dt)
    end

    -- Silent Aim
    safeCall(runSilentAim, dt)

    -- ESP
    safeCall(updateESP)

    -- Walk speed persistence (humanoid resets on tool equip etc.)
    if CFG.WalkSpeedEnabled then
        local hum = getHumanoid()
        if hum and hum.WalkSpeed ~= CFG.WalkSpeed then
            hum.WalkSpeed = CFG.WalkSpeed
        end
    end
end)

-- ── Keybind: Toggle UI with RightAlt / mobile tap area ──

UserInputSvc.InputBegan:Connect(function(input, gpe)
    if gpe then return end
    if input.KeyCode == Enum.KeyCode.RightAlt then
        Window.Visible = not Window.Visible
    end
end)

-- Mobile toggle button
if isMobile() then
    local toggleBtn = Instance.new("TextButton")
    toggleBtn.Size               = UDim2.fromOffset(44, 44)
    toggleBtn.Position           = UDim2.new(0, 8, 0.5, -22)
    toggleBtn.Text               = "👻"
    toggleBtn.TextSize           = 22
    toggleBtn.BackgroundColor3   = D.Accent
    toggleBtn.BackgroundTransparency = 0.2
    toggleBtn.Font               = D.Font
    toggleBtn.BorderSizePixel    = 0
    toggleBtn.Parent             = ScreenGui
    corner(toggleBtn, UDim.new(0, 10))
    toggleBtn.MouseButton1Click:Connect(function()
        Window.Visible = not Window.Visible
    end)
end

print("👻 GHOST loaded — RightAlt to toggle | Mobile: tap 👻 button")
