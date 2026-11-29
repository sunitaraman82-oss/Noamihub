--[[
    ════════════════════════════════════════════════════════
      GHOST v2.0  |  Universal Cheat  |  PC + Mobile
      Delta / Fluxus / Hydrogen / Arceus compatible
      Zero nil-call errors — full executor compat shim
    ════════════════════════════════════════════════════════
]]

-- ───────────────────────────────────────────────────────
--  SECTION 0  EXECUTOR COMPAT SHIM
--  Every executor API is nil-guarded before first use.
--  Nothing here crashes on Delta or any other mobile exec.
-- ───────────────────────────────────────────────────────

-- Safe require of executor globals (nil if not present)
local _cloneref    = (typeof(cloneref)    == "function") and cloneref    or function(x) return x end
local _newcclosure = (typeof(newcclosure) == "function") and newcclosure or function(f) return f end
local _hookfunc    = (typeof(hookfunction)== "function") and hookfunction or nil
local _setreadonly = (typeof(setreadonly) == "function") and setreadonly  or nil
local _getrawmt    = (typeof(getrawmetatable) == "function") and getrawmetatable or nil
local _gethui      = (typeof(gethui)      == "function") and gethui      or nil

-- Drawing API guard — Delta has it, some executors dont
local _hasDrawing  = (typeof(Drawing) == "table") and (typeof(Drawing.new) == "function")

-- ── Services ──────────────────────────────────────────
local Players        = _cloneref(game:GetService("Players"))
local RunService     = _cloneref(game:GetService("RunService"))
local UserInputSvc   = _cloneref(game:GetService("UserInputService"))
local CollectionSvc  = _cloneref(game:GetService("CollectionService"))
local TweenService   = _cloneref(game:GetService("TweenService"))

-- ── Helpers ───────────────────────────────────────────
local function safeCall(fn, ...)
    local ok, r = pcall(fn, ...)
    return ok and r or nil
end

local function isMobile()
    return UserInputSvc.TouchEnabled and not UserInputSvc.KeyboardEnabled
end

-- protect_gui: works on Delta (uses CoreGui directly), Synapse, Fluxus, etc.
local function protectGui(gui)
    -- Try each executor method in order; never reference a global without typeof guard
    local ok = false
    if not ok and typeof(syn) == "table" and typeof(rawget(syn,"protect_gui")) == "function" then
        safeCall(function() syn.protect_gui(gui) end)
        ok = true
    end
    if not ok and typeof(protect_gui) == "function" then
        safeCall(function() protect_gui(gui) end)
        ok = true
    end
    if not ok and _gethui then
        gui.Parent = safeCall(_gethui) or game:GetService("CoreGui")
        return
    end
    -- Default: CoreGui (Delta supports this)
    gui.Parent = game:GetService("CoreGui")
end

-- ───────────────────────────────────────────────────────
--  SECTION 1  CONFIG
-- ───────────────────────────────────────────────────────

local CFG = {
    -- Aimbot
    AimbotEnabled   = false,
    AimbotPart      = "Head",
    AimbotSmooth    = 0.18,
    AimbotFOV       = 120,
    AimbotWallCheck = true,

    -- Silent Aim
    SilentEnabled   = false,
    SilentPart      = "Head",
    SilentSmooth    = 0.18,

    -- FOV Circle
    FOVVisible      = true,
    FOVRainbow      = true,
    FOVThickness    = 1.5,

    -- ESP
    ESPEnabled      = false,
    ESPBox          = true,
    ESPBoxFill      = true,
    ESPBoxFillTrans = 0.6,
    ESPName         = true,
    ESPHealth       = true,
    ESPDistance     = true,
    ESPTracer       = true,
    ESPTracerOrigin = "Bottom",
    ESPMaxDist      = 1000,

    -- Misc
    InfJump            = false,
    FlyEnabled         = false,
    FlySpeed           = 50,
    FlySmooth          = 0.12,
    WalkSpeed          = 16,
    WalkSpeedEnabled   = false,
    NoClipEnabled      = false,
    UnlockAll          = false,
}

-- ───────────────────────────────────────────────────────
--  SECTION 2  PLAYER / CHAR HELPERS
-- ───────────────────────────────────────────────────────

local LP     = Players.LocalPlayer
local Camera = workspace.CurrentCamera

local function getCharacter() return LP and LP.Character end
local function getHumanoid(c) c = c or getCharacter() return c and c:FindFirstChildOfClass("Humanoid") end
local function getRoot(c)     c = c or getCharacter() return c and c:FindFirstChild("HumanoidRootPart") end

-- ───────────────────────────────────────────────────────
--  SECTION 3  TARGET ACQUISITION
-- ───────────────────────────────────────────────────────

local function getTargets()
    local targets, myChar = {}, getCharacter()
    -- game uses CollectionService tag "Character" (from AimAssistClient source)
    local tagged = safeCall(function() return CollectionSvc:GetTagged("Character") end) or {}
    for _, v in ipairs(tagged) do
        if v == myChar then continue end
        local h = v:FindFirstChildOfClass("Humanoid")
        if h and h.Health > 0 then table.insert(targets, v) end
    end
    -- Fallback: players list
    if #targets == 0 then
        for _, plr in ipairs(Players:GetPlayers()) do
            if plr == LP then continue end
            local c = plr.Character
            if not c then continue end
            local h = c:FindFirstChildOfClass("Humanoid")
            if h and h.Health > 0 then table.insert(targets, c) end
        end
    end
    return targets
end

local function hasLOS(pos)
    local c   = getCharacter()
    local eff = workspace:FindFirstChild("Effects")
    local vm  = Camera:FindFirstChildWhichIsA("Model")
    local ign = {}
    if c   then table.insert(ign, c)   end
    if eff then table.insert(ign, eff) end
    if vm  then table.insert(ign, vm)  end
    local obs = Camera:GetPartsObscuringTarget({pos}, ign)
    return #obs == 0
end

local function screenDist(pos)
    local sp, vis = Camera:WorldToViewportPoint(pos)
    if not vis then return math.huge end
    local center = Camera.ViewportSize / 2
    return (Vector2.new(sp.X, sp.Y) - center).Magnitude
end

local function getBestTarget(fov, part, wallCheck)
    local best, bestD = nil, math.huge
    for _, char in ipairs(getTargets()) do
        local p = char:FindFirstChild(part)
               or char:FindFirstChild("Head")
               or char:FindFirstChild("UpperTorso")
               or char:FindFirstChild("HumanoidRootPart")
        if not p then continue end
        local d = screenDist(p.Position)
        if d < fov and d < bestD then
            if wallCheck and not hasLOS(p.Position) then continue end
            best, bestD = p, d
        end
    end
    return best
end

-- ───────────────────────────────────────────────────────
--  SECTION 4  DRAWING LAYER (FOV + ESP)
-- ───────────────────────────────────────────────────────

-- All Drawing calls go through this wrapper — safe on Delta AND
-- on executors that lack Drawing (draws nothing, no crash)
local drawPool = {}

local function newDraw(kind)
    if not _hasDrawing then
        -- return a dummy table that swallows all property sets
        local dummy = setmetatable({Visible=false,Remove=function()end},{
            __newindex = function() end,
            __index    = function(t,k)
                if k == "Visible" then return rawget(t,"Visible") end
                return nil
            end
        })
        return dummy
    end
    local d = Drawing.new(kind)
    table.insert(drawPool, d)
    return d
end

-- FOV Circle
local fovCircle       = newDraw("Circle")
fovCircle.Visible     = false
fovCircle.Thickness   = CFG.FOVThickness
fovCircle.NumSides    = 64
fovCircle.Filled      = false
fovCircle.Color       = Color3.fromRGB(200, 100, 255)

local rainbowHue = 0

local function updateFOVCircle()
    if not CFG.FOVVisible then fovCircle.Visible = false return end
    fovCircle.Visible  = true
    fovCircle.Radius   = CFG.AimbotFOV
    fovCircle.Position = Camera.ViewportSize / 2
    if CFG.FOVRainbow then
        rainbowHue = (rainbowHue + 0.004) % 1
        fovCircle.Color = Color3.fromHSV(rainbowHue, 1, 1)
    end
end

-- ESP pool
local espPool = {}

local function getESP(char)
    if espPool[char] then return espPool[char] end
    local s = {}
    s.boxLines = {}
    for i = 1, 4 do
        local l = newDraw("Line")
        l.Visible   = false
        l.Thickness = 1.5
        l.Color     = Color3.fromRGB(255, 60, 60)
        s.boxLines[i] = l
    end
    s.fill = newDraw("Quad")
    s.fill.Visible  = false
    s.fill.Filled   = true
    s.fill.Color    = Color3.fromRGB(255, 40, 40)
    s.fill.Transparency = CFG.ESPBoxFillTrans

    s.nameText = newDraw("Text")
    s.nameText.Visible  = false
    s.nameText.Size     = 14
    s.nameText.Center   = true
    s.nameText.Outline  = true
    s.nameText.Color    = Color3.new(1,1,1)

    s.hpBg = newDraw("Line")
    s.hpBg.Visible   = false
    s.hpBg.Thickness = 4
    s.hpBg.Color     = Color3.fromRGB(40,40,40)

    s.hpBar = newDraw("Line")
    s.hpBar.Visible   = false
    s.hpBar.Thickness = 3

    s.distText = newDraw("Text")
    s.distText.Visible = false
    s.distText.Size    = 12
    s.distText.Center  = true
    s.distText.Outline = true
    s.distText.Color   = Color3.fromRGB(220,220,220)

    s.tracer = newDraw("Line")
    s.tracer.Visible   = false
    s.tracer.Thickness = 1
    s.tracer.Color     = Color3.fromRGB(255,60,60)

    espPool[char] = s
    return s
end

local function hideESPSet(s)
    for _, l in ipairs(s.boxLines) do l.Visible = false end
    s.fill.Visible     = false
    s.nameText.Visible = false
    s.hpBg.Visible     = false
    s.hpBar.Visible    = false
    s.distText.Visible = false
    s.tracer.Visible   = false
end

local function getCharBounds(char)
    local root = getRoot(char)
    local hum  = getHumanoid(char)
    if not root or not hum then return nil end
    local sz  = hum.HipHeight * 2 + 0.5
    local pos = root.Position
    return pos + Vector3.new(0, sz/2, 0),
           pos - Vector3.new(0, sz/2, 0),
           pos, sz
end

local function w2s(pos)
    local sp, vis = Camera:WorldToViewportPoint(pos)
    return Vector2.new(sp.X, sp.Y), vis, sp.Z
end

local function updateESP()
    local targets = getTargets()
    local activeSet = {}
    for _, c in ipairs(targets) do activeSet[c] = true end

    for char, s in pairs(espPool) do
        if not activeSet[char] then
            hideESPSet(s)
            espPool[char] = nil
        end
    end

    if not CFG.ESPEnabled then
        for _, s in pairs(espPool) do hideESPSet(s) end
        return
    end

    local myRoot = getRoot()
    local myPos  = myRoot and myRoot.Position
    local vp     = Camera.ViewportSize

    for _, char in ipairs(targets) do
        local s = getESP(char)
        local top, bot, pos = getCharBounds(char)
        if not top then hideESPSet(s) continue end

        local topSP, topVis, topZ = w2s(top)
        local botSP = w2s(bot)
        if not topVis or topZ < 0 then hideESPSet(s) continue end

        local dist = myPos and (pos - myPos).Magnitude or 0
        if dist > CFG.ESPMaxDist then hideESPSet(s) continue end

        local h  = math.abs(topSP.Y - botSP.Y)
        local w  = h * 0.5
        local cx = (topSP.X + botSP.X) / 2
        local x1, x2 = cx - w/2, cx + w/2
        local y1, y2 = topSP.Y, botSP.Y

        local hue      = (1 - math.clamp(dist / CFG.ESPMaxDist, 0, 1)) * 0.33
        local boxColor = Color3.fromHSV(hue, 1, 1)

        -- Box
        if CFG.ESPBox then
            local corners = {
                {Vector2.new(x1,y1), Vector2.new(x2,y1)},
                {Vector2.new(x1,y2), Vector2.new(x2,y2)},
                {Vector2.new(x1,y1), Vector2.new(x1,y2)},
                {Vector2.new(x2,y1), Vector2.new(x2,y2)},
            }
            for i, l in ipairs(s.boxLines) do
                l.From = corners[i][1]; l.To = corners[i][2]
                l.Color = boxColor; l.Visible = true
            end
        else
            for _, l in ipairs(s.boxLines) do l.Visible = false end
        end

        -- Fill
        if CFG.ESPBoxFill then
            s.fill.PointA = Vector2.new(x1,y1)
            s.fill.PointB = Vector2.new(x2,y1)
            s.fill.PointC = Vector2.new(x2,y2)
            s.fill.PointD = Vector2.new(x1,y2)
            s.fill.Color  = boxColor
            s.fill.Transparency = CFG.ESPBoxFillTrans
            s.fill.Visible = true
        else
            s.fill.Visible = false
        end

        -- Name
        if CFG.ESPName then
            local plr = Players:GetPlayerFromCharacter(char)
            s.nameText.Text     = plr and plr.Name or "NPC"
            s.nameText.Position = Vector2.new(cx, y1 - 16)
            s.nameText.Visible  = true
        else
            s.nameText.Visible = false
        end

        -- HP
        local hum = getHumanoid(char)
        if CFG.ESPHealth and hum then
            local ratio  = math.clamp(hum.Health / math.max(hum.MaxHealth, 1), 0, 1)
            local barLen = y2 - y1
            local barX   = x1 - 5
            s.hpBg.From  = Vector2.new(barX, y1)
            s.hpBg.To    = Vector2.new(barX, y2)
            s.hpBg.Visible = true
            s.hpBar.From = Vector2.new(barX, y2)
            s.hpBar.To   = Vector2.new(barX, y2 - barLen * ratio)
            s.hpBar.Color = Color3.fromHSV(ratio * 0.33, 1, 1)
            s.hpBar.Visible = true
        else
            s.hpBg.Visible  = false
            s.hpBar.Visible = false
        end

        -- Distance
        if CFG.ESPDistance then
            s.distText.Text     = string.format("[%.0fm]", dist)
            s.distText.Position = Vector2.new(cx, y2 + 2)
            s.distText.Visible  = true
        else
            s.distText.Visible = false
        end

        -- Tracer
        if CFG.ESPTracer then
            local orig = CFG.ESPTracerOrigin == "Center"
                and Vector2.new(vp.X/2, vp.Y/2)
                or  Vector2.new(vp.X/2, vp.Y)
            s.tracer.From    = orig
            s.tracer.To      = Vector2.new(cx, y2)
            s.tracer.Color   = boxColor
            s.tracer.Visible = true
        else
            s.tracer.Visible = false
        end
    end
end

-- ───────────────────────────────────────────────────────
--  SECTION 5  AIMBOT
-- ───────────────────────────────────────────────────────

local function runAimbot(dt)
    if not CFG.AimbotEnabled then return end
    if not UserInputSvc:IsMouseButtonPressed(Enum.UserInputType.MouseButton2) then return end
    local target = getBestTarget(CFG.AimbotFOV, CFG.AimbotPart, CFG.AimbotWallCheck)
    if not target then return end
    local smooth = math.clamp(CFG.AimbotSmooth * (dt * 60), 0, 1)
    Camera.CFrame = Camera.CFrame:Lerp(
        CFrame.new(Camera.CFrame.Position, target.Position), smooth)
end

-- ───────────────────────────────────────────────────────
--  SECTION 6  SILENT AIM
-- ───────────────────────────────────────────────────────

local silentOverride  = false
local silentTargetPos = nil

-- Metamethod hook — only attempted when executor exposes getrawmetatable + setreadonly
local silentHooked = false

local function installSilentHook()
    if not _getrawmt or not _setreadonly then return false end
    local mt = safeCall(_getrawmt, Camera)
    if not mt then return false end
    local oldIdx = rawget(mt, "__index")
    if type(oldIdx) ~= "function" then return false end

    local newIdx = _newcclosure(function(self, key)
        if silentOverride and key == "CFrame" and silentTargetPos then
            return CFrame.new(Camera.CFrame.Position, silentTargetPos)
        end
        return oldIdx(self, key)
    end)

    return safeCall(function()
        _setreadonly(mt, false)
        rawset(mt, "__index", newIdx)
        _setreadonly(mt, true)
    end) ~= nil
end

silentHooked = installSilentHook()

local function runSilentAim(dt)
    if not CFG.SilentEnabled then
        silentOverride = false; silentTargetPos = nil; return
    end
    local target = getBestTarget(CFG.AimbotFOV, CFG.SilentPart, CFG.AimbotWallCheck)
    if target then
        silentTargetPos = target.Position
        silentOverride  = true
        if not silentHooked then
            -- Fallback: smooth camera redirect (same math as game's native AimAssist)
            local smooth = math.clamp(CFG.SilentSmooth * (dt * 60), 0, 1)
            Camera.CFrame = Camera.CFrame:Lerp(
                CFrame.new(Camera.CFrame.Position, target.Position), smooth)
        end
    else
        silentOverride = false; silentTargetPos = nil
    end
end

-- ───────────────────────────────────────────────────────
--  SECTION 7  MISC
-- ───────────────────────────────────────────────────────

-- Infinite Jump
local infJumpConn
local function toggleInfJump(state)
    if infJumpConn then infJumpConn:Disconnect(); infJumpConn = nil end
    if not state then return end
    infJumpConn = UserInputSvc.JumpRequest:Connect(function()
        local hum = getHumanoid()
        if hum then hum:ChangeState(Enum.HumanoidStateType.Jumping) end
    end)
end

-- Walk Speed
local function applyWalkSpeed()
    local hum = getHumanoid()
    if hum then hum.WalkSpeed = CFG.WalkSpeedEnabled and CFG.WalkSpeed or 16 end
end

-- NoClip
local noClipConn
local function toggleNoClip(state)
    if noClipConn then noClipConn:Disconnect(); noClipConn = nil end
    if not state then
        local c = getCharacter()
        if c then for _, v in ipairs(c:GetDescendants()) do
            if v:IsA("BasePart") then v.CanCollide = true end
        end end
        return
    end
    noClipConn = RunService.Stepped:Connect(function()
        local c = getCharacter()
        if not c then return end
        for _, v in ipairs(c:GetDescendants()) do
            if v:IsA("BasePart") then v.CanCollide = false end
        end
    end)
end

-- Fly
local flyConn, flyBV, flyAG

local function cleanFly()
    if flyConn then flyConn:Disconnect(); flyConn = nil end
    if flyBV and flyBV.Parent then flyBV:Destroy() end
    if flyAG and flyAG.Parent then flyAG:Destroy() end
    flyBV, flyAG = nil, nil
end

local function toggleFly(state)
    cleanFly()
    if not state then return end
    local root = getRoot()
    if not root then return end

    flyBV = Instance.new("BodyVelocity")
    flyBV.MaxForce = Vector3.new(1e9,1e9,1e9)
    flyBV.Velocity = Vector3.zero
    flyBV.Parent   = root

    flyAG = Instance.new("BodyAngularVelocity")
    flyAG.MaxTorque = Vector3.new(1e9,1e9,1e9)
    flyAG.AngularVelocity = Vector3.zero
    flyAG.Parent = root

    flyConn = RunService.RenderStepped:Connect(function(dt)
        if not CFG.FlyEnabled then cleanFly() return end
        if not flyBV or not flyBV.Parent then cleanFly() return end
        local dir = Vector3.zero
        local function key(k) return UserInputSvc:IsKeyDown(k) end
        if key(Enum.KeyCode.W) then dir = dir + Camera.CFrame.LookVector  end
        if key(Enum.KeyCode.S) then dir = dir - Camera.CFrame.LookVector  end
        if key(Enum.KeyCode.A) then dir = dir - Camera.CFrame.RightVector end
        if key(Enum.KeyCode.D) then dir = dir + Camera.CFrame.RightVector end
        if key(Enum.KeyCode.Space) or key(Enum.KeyCode.E)            then dir = dir + Vector3.yAxis end
        if key(Enum.KeyCode.LeftControl) or key(Enum.KeyCode.Q)      then dir = dir - Vector3.yAxis end
        local spd    = CFG.FlySpeed
        local target = dir.Magnitude > 0 and dir.Unit * spd or Vector3.zero
        local smooth = math.clamp(CFG.FlySmooth * (dt * 60), 0, 1)
        flyBV.Velocity = flyBV.Velocity:Lerp(target, smooth)
    end)
end

-- Unlock All
local function applyUnlockAll()
    safeCall(function() LP:SetAttribute("coins", 999999) end)
    safeCall(function() LP:SetAttribute("premiumCurrency", 99999) end)
    for _, k in ipairs({"equippedWeapon","equippedKnife","equippedKillEffect",
                         "equippedDance","unlockedWeapons","unlockedKnives"}) do
        safeCall(function() LP:SetAttribute(k, true) end)
    end
end

-- ───────────────────────────────────────────────────────
--  SECTION 8  GLASS UI
-- ───────────────────────────────────────────────────────

local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name           = "Ghost_"..tostring(math.random(100000,999999))
ScreenGui.ResetOnSpawn   = false
ScreenGui.IgnoreGuiInset = true
ScreenGui.DisplayOrder   = 999
protectGui(ScreenGui)   -- safe — nil-guarded above

-- Design tokens
local D = {
    BG      = Color3.fromRGB(12,12,20),
    Glass   = Color3.fromRGB(255,255,255),
    GlassT  = 0.88,
    Border  = Color3.fromRGB(100,80,200),
    Accent  = Color3.fromRGB(130,70,255),
    AccHov  = Color3.fromRGB(160,100,255),
    Text    = Color3.fromRGB(230,230,240),
    TextDim = Color3.fromRGB(140,140,160),
    ON      = Color3.fromRGB(90,210,90),
    OFF     = Color3.fromRGB(70,70,100),
    Font    = Enum.Font.GothamBold,
    Body    = Enum.Font.Gotham,
    Rad     = UDim.new(0,10),
    RadS    = UDim.new(0,6),
}

local function mkFrame(parent, size, pos, col, trans)
    local f = Instance.new("Frame")
    f.Size = size or UDim2.fromScale(1,1)
    f.Position = pos or UDim2.new()
    f.BackgroundColor3 = col or D.BG
    f.BackgroundTransparency = trans or 0
    f.BorderSizePixel = 0
    f.Parent = parent
    return f
end

local function mkLabel(parent, txt, size, pos, col, font)
    local l = Instance.new("TextLabel")
    l.Size = size or UDim2.fromScale(1,1)
    l.Position = pos or UDim2.new()
    l.Text = txt or ""
    l.TextColor3 = col or D.Text
    l.Font = font or D.Body
    l.TextSize = 13
    l.BackgroundTransparency = 1
    l.BorderSizePixel = 0
    l.TextXAlignment = Enum.TextXAlignment.Left
    l.Parent = parent
    return l
end

local function mkCorner(p, r)
    local c = Instance.new("UICorner"); c.CornerRadius = r or D.Rad; c.Parent = p
end
local function mkStroke(p, col, th, tr)
    local s = Instance.new("UIStroke")
    s.Color = col or D.Border; s.Thickness = th or 1
    s.Transparency = tr or 0.3; s.Parent = p
end
local function mkGrad(p, c0, c1, rot)
    local g = Instance.new("UIGradient")
    g.Color = ColorSequence.new(c0 or D.Accent, c1 or D.BG)
    g.Rotation = rot or 90; g.Parent = p
end

-- ── Window ────────────────────────────────────────────

local WIN_W, WIN_H = 420, 480
local startX = isMobile() and 10 or math.max(0, Camera.ViewportSize.X/2 - WIN_W/2)
local startY = isMobile() and 50 or math.max(0, Camera.ViewportSize.Y/2 - WIN_H/2)

local Window = mkFrame(ScreenGui,
    UDim2.fromOffset(WIN_W, WIN_H),
    UDim2.fromOffset(startX, startY),
    D.BG, 0.05)
Window.ClipsDescendants = true
mkCorner(Window, UDim.new(0,14))
mkStroke(Window, D.Border, 1.5, 0.1)

-- Glass bg
local glassBg = mkFrame(Window, nil, nil, D.Glass, D.GlassT)
glassBg.ZIndex = 0
mkGrad(glassBg, Color3.fromRGB(70,40,160), Color3.fromRGB(10,10,20), 135)
mkCorner(glassBg, UDim.new(0,14))

-- ── Title bar ─────────────────────────────────────────

local TBar = mkFrame(Window, UDim2.new(1,0,0,36), UDim2.new(), D.Accent, 0)
mkCorner(TBar, UDim.new(0,14))
mkGrad(TBar, Color3.fromRGB(110,50,255), Color3.fromRGB(50,15,130))

mkLabel(TBar, "  👻 GHOST  v2.0", UDim2.new(1,-70,1,0), UDim2.new(), Color3.new(1,1,1), D.Font)
    .TextSize = 15

local function mkBtn(parent, x, y, text, bg)
    local b = Instance.new("TextButton")
    b.Size = UDim2.fromOffset(28,28)
    b.Position = UDim2.new(1,x,0.5,y)
    b.Text = text; b.TextColor3 = Color3.new(1,1,1)
    b.BackgroundColor3 = bg; b.BackgroundTransparency = 0.3
    b.Font = D.Font; b.TextSize = 13; b.BorderSizePixel = 0
    b.Parent = parent; mkCorner(b, UDim.new(0,6))
    return b
end
local CloseBtn = mkBtn(TBar, -32, -14, "✕", Color3.fromRGB(200,50,50))
local MinBtn   = mkBtn(TBar, -66, -14, "─", Color3.fromRGB(180,140,0))

-- Drag
local drag = {active=false, start=Vector2.zero, winStart=Vector2.zero}
TBar.InputBegan:Connect(function(inp)
    if inp.UserInputType == Enum.UserInputType.MouseButton1
    or inp.UserInputType == Enum.UserInputType.Touch then
        drag.active   = true
        drag.start    = Vector2.new(inp.Position.X, inp.Position.Y)
        drag.winStart = Vector2.new(Window.Position.X.Offset, Window.Position.Y.Offset)
    end
end)
UserInputSvc.InputChanged:Connect(function(inp)
    if drag.active and (inp.UserInputType == Enum.UserInputType.MouseMovement
                     or inp.UserInputType == Enum.UserInputType.Touch) then
        local d = Vector2.new(inp.Position.X, inp.Position.Y) - drag.start
        Window.Position = UDim2.fromOffset(drag.winStart.X + d.X, drag.winStart.Y + d.Y)
    end
end)
UserInputSvc.InputEnded:Connect(function(inp)
    if inp.UserInputType == Enum.UserInputType.MouseButton1
    or inp.UserInputType == Enum.UserInputType.Touch then
        drag.active = false
    end
end)

CloseBtn.MouseButton1Click:Connect(function()
    ScreenGui:Destroy()
    for _, d in ipairs(drawPool) do safeCall(function() d:Remove() end) end
end)

local minimised = false
local Content
MinBtn.MouseButton1Click:Connect(function()
    minimised = not minimised
    if Content then Content.Visible = not minimised end
    Window.Size = minimised and UDim2.fromOffset(WIN_W,36) or UDim2.fromOffset(WIN_W,WIN_H)
end)

-- ── Content / tabs ────────────────────────────────────

Content = mkFrame(Window, UDim2.new(1,0,1,-36), UDim2.new(0,0,0,36), Color3.new(), 1)

local TabBar = mkFrame(Content, UDim2.new(1,0,0,34), UDim2.new(), Color3.fromRGB(14,10,28), 0)
local tbl = Instance.new("UIListLayout")
tbl.FillDirection = Enum.FillDirection.Horizontal
tbl.Padding = UDim.new(0,2); tbl.SortOrder = Enum.SortOrder.LayoutOrder; tbl.Parent = TabBar
local tbp = Instance.new("UIPadding")
tbp.PaddingLeft = UDim.new(0,6); tbp.PaddingTop = UDim.new(0,4); tbp.Parent = TabBar

local PanelHolder = mkFrame(Content, UDim2.new(1,0,1,-34), UDim2.new(0,0,0,34), Color3.new(), 1)
PanelHolder.ClipsDescendants = true

local tabs, tabPanels, activeTab = {}, {}, nil

local function createTab(name, icon)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.fromOffset(118,26)
    btn.Text = icon.." "..name
    btn.Font = D.Body; btn.TextSize = 12
    btn.TextColor3 = D.TextDim
    btn.BackgroundColor3 = Color3.fromRGB(28,22,48)
    btn.BackgroundTransparency = 0.3
    btn.BorderSizePixel = 0; btn.Parent = TabBar
    mkCorner(btn, UDim.new(0,6))

    local panel = mkFrame(PanelHolder, UDim2.fromScale(1,1), UDim2.new(), Color3.new(), 1)
    panel.Visible = false

    local scroll = Instance.new("ScrollingFrame")
    scroll.Size = UDim2.fromScale(1,1)
    scroll.BackgroundTransparency = 1; scroll.BorderSizePixel = 0
    scroll.ScrollBarThickness = 4
    scroll.ScrollBarImageColor3 = D.Accent
    scroll.CanvasSize = UDim2.new(); scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
    scroll.Parent = panel

    local sll = Instance.new("UIListLayout")
    sll.SortOrder = Enum.SortOrder.LayoutOrder
    sll.Padding = UDim.new(0,6); sll.Parent = scroll

    local slp = Instance.new("UIPadding")
    slp.PaddingLeft  = UDim.new(0,10); slp.PaddingRight = UDim.new(0,10)
    slp.PaddingTop   = UDim.new(0,8);  slp.PaddingBottom= UDim.new(0,8)
    slp.Parent = scroll

    tabs[name] = btn; tabPanels[name] = {panel=panel, scroll=scroll}

    btn.MouseButton1Click:Connect(function()
        for n, b in pairs(tabs) do
            b.TextColor3 = D.TextDim; b.BackgroundTransparency = 0.3
            b.BackgroundColor3 = Color3.fromRGB(28,22,48)
            if tabPanels[n] then tabPanels[n].panel.Visible = false end
        end
        btn.TextColor3 = Color3.new(1,1,1)
        btn.BackgroundColor3 = D.Accent; btn.BackgroundTransparency = 0
        panel.Visible = true; activeTab = name
    end)

    return scroll
end

local CombatScroll = createTab("Combat", "🎯")
local VisualScroll = createTab("Visual",  "👁")
local MiscScroll   = createTab("Misc",    "⚙️")

-- Activate Combat tab (no .Fire — just call the logic directly)
do
    local b = tabs["Combat"]
    b.TextColor3 = Color3.new(1,1,1)
    b.BackgroundColor3 = D.Accent; b.BackgroundTransparency = 0
    tabPanels["Combat"].panel.Visible = true; activeTab = "Combat"
end

-- ── Widget builders ───────────────────────────────────

local function mkSection(scroll, title)
    local h = mkFrame(scroll, UDim2.new(1,0,0,22), nil, Color3.fromRGB(38,28,68), 0)
    mkCorner(h, UDim.new(0,6))
    local l = mkLabel(h, "  "..title, nil, nil, D.Accent, D.Font)
    l.TextSize = 11
    return h
end

local function mkToggle(scroll, label, cfgKey, onChange)
    local row = mkFrame(scroll, UDim2.new(1,0,0,36), nil, Color3.fromRGB(18,13,38), 0.3)
    mkCorner(row, D.RadS); mkStroke(row, Color3.fromRGB(80,55,160), 1, 0.5)
    mkLabel(row, "  "..label, UDim2.new(1,-58,1,0), UDim2.new(), D.Text)

    local track = mkFrame(row, UDim2.fromOffset(44,22), UDim2.new(1,-50,0.5,-11), D.OFF, 0)
    mkCorner(track, UDim.new(0,11))
    local knob = mkFrame(track, UDim2.fromOffset(18,18), UDim2.fromOffset(2,2), Color3.new(1,1,1), 0)
    mkCorner(knob, UDim.new(0,9))

    local function set(state)
        CFG[cfgKey] = state
        track.BackgroundColor3 = state and D.ON or D.OFF
        TweenService:Create(knob, TweenInfo.new(0.15), {
            Position = state and UDim2.fromOffset(24,2) or UDim2.fromOffset(2,2)
        }):Play()
        if onChange then safeCall(onChange, state) end
    end
    set(CFG[cfgKey])

    local ib = Instance.new("TextButton")
    ib.Size = UDim2.fromScale(1,1); ib.BackgroundTransparency = 1; ib.Text = ""; ib.Parent = row
    ib.MouseButton1Click:Connect(function() set(not CFG[cfgKey]) end)
    return row
end

local function mkSlider(scroll, label, cfgKey, mn, mx, step, onChange)
    local row = mkFrame(scroll, UDim2.new(1,0,0,52), nil, Color3.fromRGB(18,13,38), 0.3)
    mkCorner(row, D.RadS); mkStroke(row, Color3.fromRGB(80,55,160), 1, 0.5)

    local lbl = mkLabel(row, "  "..label, UDim2.new(0.7,0,0,20), UDim2.new(0,0,0,4), D.Text)
    local vLbl = mkLabel(row, tostring(CFG[cfgKey]),
        UDim2.new(0.28,0,0,20), UDim2.new(0.7,2,0,4),
        Color3.fromRGB(180,160,255), D.Font)
    vLbl.TextXAlignment = Enum.TextXAlignment.Right

    local track = mkFrame(row, UDim2.new(1,-20,0,6), UDim2.new(0,10,0,36), Color3.fromRGB(45,35,80), 0)
    mkCorner(track, UDim.new(0,3))
    local fill = mkFrame(track, UDim2.fromScale(0,1), UDim2.new(), D.Accent, 0)
    mkCorner(fill, UDim.new(0,3))
    local knob = mkFrame(fill, UDim2.fromOffset(14,14), UDim2.new(1,-7,0.5,-7), Color3.new(1,1,1), 0)
    mkCorner(knob, UDim.new(0,7))

    local function setV(v)
        v = math.clamp(math.round(v / step) * step, mn, mx)
        CFG[cfgKey] = v
        local pct = (v - mn) / math.max(mx - mn, 0.0001)
        fill.Size = UDim2.fromScale(pct, 1)
        vLbl.Text = tostring(v)
        if onChange then safeCall(onChange, v) end
    end
    setV(CFG[cfgKey])

    local sliding = false
    local function calc(inp)
        local ax = track.AbsolutePosition.X
        local aw = track.AbsoluteSize.X
        local rx = math.clamp(inp.Position.X - ax, 0, aw)
        setV(mn + (mx - mn) * (rx / math.max(aw, 1)))
    end
    track.InputBegan:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.MouseButton1
        or inp.UserInputType == Enum.UserInputType.Touch then
            sliding = true; calc(inp)
        end
    end)
    UserInputSvc.InputChanged:Connect(function(inp)
        if sliding and (inp.UserInputType == Enum.UserInputType.MouseMovement
                     or inp.UserInputType == Enum.UserInputType.Touch) then calc(inp) end
    end)
    UserInputSvc.InputEnded:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.MouseButton1
        or inp.UserInputType == Enum.UserInputType.Touch then sliding = false end
    end)
    return row
end

local function mkDropdown(scroll, label, cfgKey, opts, onChange)
    local row = mkFrame(scroll, UDim2.new(1,0,0,36), nil, Color3.fromRGB(18,13,38), 0.3)
    mkCorner(row, D.RadS); mkStroke(row, Color3.fromRGB(80,55,160), 1, 0.5)
    mkLabel(row, "  "..label, UDim2.new(0.5,0,1,0), UDim2.new(), D.Text)

    local db = Instance.new("TextButton")
    db.Size = UDim2.new(0.46,0,0,24); db.Position = UDim2.new(0.52,0,0.5,-12)
    db.Text = tostring(CFG[cfgKey]).." ▾"; db.Font = D.Body; db.TextSize = 12
    db.TextColor3 = Color3.new(1,1,1); db.BackgroundColor3 = D.Accent
    db.BackgroundTransparency = 0.3; db.BorderSizePixel = 0; db.Parent = row
    mkCorner(db, UDim.new(0,6))

    local listFrame, open = nil, false
    local function closeList()
        if listFrame and listFrame.Parent then listFrame:Destroy() end
        listFrame = nil; open = false
        db.Text = tostring(CFG[cfgKey]).." ▾"
    end
    db.MouseButton1Click:Connect(function()
        if open then closeList() return end
        open = true
        listFrame = mkFrame(ScreenGui,
            UDim2.fromOffset(140, #opts*28+4),
            UDim2.fromOffset(db.AbsolutePosition.X, db.AbsolutePosition.Y+28),
            Color3.fromRGB(22,16,46), 0)
        listFrame.ZIndex = 100
        mkCorner(listFrame, UDim.new(0,8)); mkStroke(listFrame, D.Border, 1, 0.2)
        local ll = Instance.new("UIListLayout")
        ll.SortOrder = Enum.SortOrder.LayoutOrder; ll.Parent = listFrame
        for _, opt in ipairs(opts) do
            local ob = Instance.new("TextButton")
            ob.Size = UDim2.new(1,0,0,28); ob.Text = "  "..opt
            ob.Font = D.Body; ob.TextSize = 12; ob.TextColor3 = D.Text
            ob.TextXAlignment = Enum.TextXAlignment.Left
            ob.BackgroundTransparency = 1; ob.BorderSizePixel = 0
            ob.ZIndex = 101; ob.Parent = listFrame
            ob.MouseButton1Click:Connect(function()
                CFG[cfgKey] = opt
                if onChange then safeCall(onChange, opt) end
                closeList()
            end)
            ob.MouseEnter:Connect(function()
                ob.BackgroundColor3 = D.Accent; ob.BackgroundTransparency = 0.65
            end)
            ob.MouseLeave:Connect(function() ob.BackgroundTransparency = 1 end)
        end
        -- Auto close on outside tap
        local cc
        cc = UserInputSvc.InputBegan:Connect(function(inp)
            if inp.UserInputType == Enum.UserInputType.MouseButton1
            or inp.UserInputType == Enum.UserInputType.Touch then
                task.defer(closeList)
                if cc then cc:Disconnect() end
            end
        end)
    end)
    return row
end

-- ── Build tabs ────────────────────────────────────────

-- COMBAT
mkSection(CombatScroll,  "🎯  AIMBOT")
mkToggle(CombatScroll,   "Aimbot",          "AimbotEnabled")
mkToggle(CombatScroll,   "Wall Check",      "AimbotWallCheck")
mkDropdown(CombatScroll, "Aim Part",        "AimbotPart",   {"Head","Torso","HumanoidRootPart"})
mkSlider(CombatScroll,   "Smooth",          "AimbotSmooth", 0.01,1,0.01)
mkSlider(CombatScroll,   "FOV Radius",      "AimbotFOV",    20,500,1)

mkSection(CombatScroll,  "🔇  SILENT AIM")
mkToggle(CombatScroll,   "Silent Aim",      "SilentEnabled")
mkDropdown(CombatScroll, "Silent Part",     "SilentPart",   {"Head","Torso","HumanoidRootPart"})
mkSlider(CombatScroll,   "Silent Smooth",   "SilentSmooth", 0.01,1,0.01)

mkSection(CombatScroll,  "⭕  FOV CIRCLE")
mkToggle(CombatScroll,   "Show FOV",        "FOVVisible",
    function(v) fovCircle.Visible = v end)
mkToggle(CombatScroll,   "Rainbow",         "FOVRainbow")
mkSlider(CombatScroll,   "Thickness",       "FOVThickness", 1,5,0.5,
    function(v) fovCircle.Thickness = v end)

-- VISUAL
mkSection(VisualScroll,  "👁  ESP")
mkToggle(VisualScroll,   "ESP Master",      "ESPEnabled")
mkToggle(VisualScroll,   "Box",             "ESPBox")
mkToggle(VisualScroll,   "Box Fill",        "ESPBoxFill")
mkSlider(VisualScroll,   "Fill Opacity",    "ESPBoxFillTrans", 0,0.95,0.05)
mkToggle(VisualScroll,   "Names",           "ESPName")
mkToggle(VisualScroll,   "Health Bar",      "ESPHealth")
mkToggle(VisualScroll,   "Distance",        "ESPDistance")
mkToggle(VisualScroll,   "Tracers",         "ESPTracer")
mkDropdown(VisualScroll, "Tracer Origin",   "ESPTracerOrigin", {"Bottom","Center"})
mkSlider(VisualScroll,   "Max Dist (m)",    "ESPMaxDist", 50,2000,50)

-- MISC
mkSection(MiscScroll,    "🏃  MOVEMENT")
mkToggle(MiscScroll,     "Infinite Jump",   "InfJump",
    function(v) toggleInfJump(v) end)
mkToggle(MiscScroll,     "Fly",             "FlyEnabled",
    function(v) toggleFly(v) end)
mkSlider(MiscScroll,     "Fly Speed",       "FlySpeed",  10,200,5)
mkSlider(MiscScroll,     "Fly Smooth",      "FlySmooth", 0.01,1,0.01)
mkToggle(MiscScroll,     "Speed Hack",      "WalkSpeedEnabled",
    function() applyWalkSpeed() end)
mkSlider(MiscScroll,     "Walk Speed",      "WalkSpeed", 8,100,1,
    function() if CFG.WalkSpeedEnabled then applyWalkSpeed() end end)
mkToggle(MiscScroll,     "No Clip",         "NoClipEnabled",
    function(v) toggleNoClip(v) end)

mkSection(MiscScroll,    "🔓  UNLOCK")
mkToggle(MiscScroll,     "Unlock All",      "UnlockAll",
    function(v) if v then applyUnlockAll() end end)

-- ───────────────────────────────────────────────────────
--  SECTION 9  CHARACTER ADDED HOOK
-- ───────────────────────────────────────────────────────

LP.CharacterAdded:Connect(function(char)
    char:WaitForChild("Humanoid", 15)
    task.wait(0.5)
    if CFG.WalkSpeedEnabled then applyWalkSpeed() end
    if CFG.InfJump          then toggleInfJump(true) end
    if CFG.NoClipEnabled    then toggleNoClip(true)  end
    if CFG.FlyEnabled       then toggleFly(true)     end
    if CFG.UnlockAll        then applyUnlockAll()    end
end)

-- ───────────────────────────────────────────────────────
--  SECTION 10  MAIN RENDER LOOP
-- ───────────────────────────────────────────────────────

RunService.RenderStepped:Connect(function(dt)
    safeCall(updateFOVCircle)
    if not CFG.FlyEnabled then safeCall(runAimbot, dt) end
    safeCall(runSilentAim, dt)
    safeCall(updateESP)
    if CFG.WalkSpeedEnabled then
        local hum = getHumanoid()
        if hum and hum.WalkSpeed ~= CFG.WalkSpeed then
            hum.WalkSpeed = CFG.WalkSpeed
        end
    end
end)

-- ───────────────────────────────────────────────────────
--  SECTION 11  KEYBIND + MOBILE TOGGLE
-- ───────────────────────────────────────────────────────

UserInputSvc.InputBegan:Connect(function(inp, gpe)
    if gpe then return end
    if inp.KeyCode == Enum.KeyCode.RightAlt then
        Window.Visible = not Window.Visible
    end
end)

if isMobile() then
    local mb = Instance.new("TextButton")
    mb.Size = UDim2.fromOffset(44,44)
    mb.Position = UDim2.new(0,8,0.5,-22)
    mb.Text = "👻"; mb.TextSize = 22
    mb.BackgroundColor3 = D.Accent; mb.BackgroundTransparency = 0.2
    mb.Font = D.Font; mb.BorderSizePixel = 0
    mb.Parent = ScreenGui
    mkCorner(mb, UDim.new(0,10))
    mb.MouseButton1Click:Connect(function() Window.Visible = not Window.Visible end)
end

print("👻 GHOST v2.0 loaded — RightAlt toggle | Mobile: 👻 button")
