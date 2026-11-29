--[[
    ════════════════════════════════════════════════════════
      GHOST v3.0  |  Final  |  PC + Mobile
      Delta / Fluxus / Hydrogen / Arceus compatible
    ════════════════════════════════════════════════════════
    
    Fixes from source analysis:
    • Aimbot: correct lerp math (dt * speed, not 0-1 alpha)
              skip "deployed" + "isScoping" gates
    • Silent aim: RenderStepped camera redirect (no metamethod needed)
    • Inf jump: Humanoid.Jump=true on Landed (CharacterClient blocks ChangeState)
    • Fly: LinearVelocity + AlignOrientation (BodyVelocity deprecated)
    • Removed: UnlockAll (crash risk)
    ════════════════════════════════════════════════════════
--]]

-- ───────────────────────────────────────────────────────
--  SECTION 0  EXECUTOR COMPAT — nil-guarded, no bare globals
-- ───────────────────────────────────────────────────────

local _cloneref    = typeof(cloneref)         == "function" and cloneref         or function(x) return x end
local _newcclosure = typeof(newcclosure)       == "function" and newcclosure       or function(f) return f end
local _setreadonly = typeof(setreadonly)        == "function" and setreadonly        or nil
local _getrawmt    = typeof(getrawmetatable)    == "function" and getrawmetatable    or nil
local _gethui      = typeof(gethui)            == "function" and gethui            or nil
local _hasDrawing  = typeof(Drawing) == "table" and typeof(Drawing.new) == "function"

-- Services
local Players      = _cloneref(game:GetService("Players"))
local RunService   = _cloneref(game:GetService("RunService"))
local UIS          = _cloneref(game:GetService("UserInputService"))
local CollSvc      = _cloneref(game:GetService("CollectionService"))
local TweenSvc     = _cloneref(game:GetService("TweenService"))

local function safeCall(fn, ...)
    local ok, r = pcall(fn, ...)
    return ok and r or nil
end

local function isMobile()
    return UIS.TouchEnabled and not UIS.KeyboardEnabled
end

local function protectGui(gui)
    if typeof(syn) == "table" and typeof(rawget(syn, "protect_gui")) == "function" then
        safeCall(function() syn.protect_gui(gui) end)
    elseif typeof(protect_gui) == "function" then
        safeCall(function() protect_gui(gui) end)
    elseif _gethui then
        gui.Parent = safeCall(_gethui) or game:GetService("CoreGui")
        return
    else
        gui.Parent = game:GetService("CoreGui")
        return
    end
    gui.Parent = game:GetService("CoreGui")
end

-- ───────────────────────────────────────────────────────
--  SECTION 1  CONFIG
-- ───────────────────────────────────────────────────────

local CFG = {
    -- Aimbot
    AimbotEnabled   = false,
    AimbotPart      = "Head",   -- Head | Torso | HumanoidRootPart
    AimbotSpeed     = 10,       -- direct dt*speed value (matches game: 10 normal, 20 gamepad)
    AimbotFOV       = 120,      -- screen pixels radius
    AimbotWallCheck = true,

    -- Silent Aim (camera redirect each frame before fire reads LookVector)
    SilentEnabled   = false,
    SilentPart      = "Head",
    SilentSpeed     = 10,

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
    InfJump          = false,
    FlyEnabled       = false,
    FlySpeed         = 50,
    FlySmooth        = 8,     -- higher = snappier
    WalkSpeedEnabled = false,
    WalkSpeed        = 16,
    NoClipEnabled    = false,
}

-- ───────────────────────────────────────────────────────
--  SECTION 2  PLAYER / CHAR HELPERS
-- ───────────────────────────────────────────────────────

local LP     = Players.LocalPlayer
local Camera = workspace.CurrentCamera

local function getChar()   return LP and LP.Character end
local function getHum(c)   c = c or getChar() return c and c:FindFirstChildOfClass("Humanoid") end
local function getRoot(c)  c = c or getChar() return c and c:FindFirstChild("HumanoidRootPart") end

-- ───────────────────────────────────────────────────────
--  SECTION 3  TARGET ACQUISITION
--  Mirrors game's AimAssistClient: CollectionService "Character" tag first,
--  then Players fallback. No "deployed" gate — we bypass it.
-- ───────────────────────────────────────────────────────

local function getTargets()
    local out, myChar = {}, getChar()
    local tagged = safeCall(function() return CollSvc:GetTagged("Character") end) or {}
    for _, v in ipairs(tagged) do
        if v == myChar then continue end
        local h = v:FindFirstChildOfClass("Humanoid")
        if h and h.Health > 0 then table.insert(out, v) end
    end
    if #out == 0 then
        for _, p in ipairs(Players:GetPlayers()) do
            if p == LP or not p.Character then continue end
            local h = p.Character:FindFirstChildOfClass("Humanoid")
            if h and h.Health > 0 then table.insert(out, p.Character) end
        end
    end
    return out
end

local function hasLOS(pos)
    local c   = getChar()
    local eff = workspace:FindFirstChild("Effects")
    local vm  = Camera:FindFirstChildWhichIsA("Model")
    local ign = {}
    if c   then table.insert(ign, c)   end
    if eff then table.insert(ign, eff) end
    if vm  then table.insert(ign, vm)  end
    return #Camera:GetPartsObscuringTarget({pos}, ign) == 0
end

local function screenDist(pos)
    local sp, vis = Camera:WorldToViewportPoint(pos)
    if not vis then return math.huge end
    return (Vector2.new(sp.X, sp.Y) - Camera.ViewportSize / 2).Magnitude
end

local function getBest(fov, partName, wallCheck)
    local best, bestD = nil, math.huge
    for _, char in ipairs(getTargets()) do
        local p = char:FindFirstChild(partName)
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
--  SECTION 4  DRAWING LAYER
-- ───────────────────────────────────────────────────────

local drawPool = {}
local function newDraw(kind)
    if not _hasDrawing then
        -- dummy proxy swallows all property sets silently
        local dummy = {}
        return setmetatable(dummy, {
            __newindex = function(t, k, v) rawset(t, k, v) end,
            __index    = function(t, k)    return rawget(t, k) end,
        })
    end
    local d = Drawing.new(kind)
    table.insert(drawPool, d)
    return d
end

-- FOV Circle
local fovCircle     = newDraw("Circle")
fovCircle.Visible   = false
fovCircle.Thickness = CFG.FOVThickness
fovCircle.NumSides  = 64
fovCircle.Filled    = false
fovCircle.Color     = Color3.fromRGB(200, 100, 255)

local rainbowHue = 0
local function updateFOV()
    if not CFG.FOVVisible then fovCircle.Visible = false return end
    fovCircle.Visible  = true
    fovCircle.Radius   = CFG.AimbotFOV
    fovCircle.Position = Camera.ViewportSize / 2
    rainbowHue = (rainbowHue + 0.004) % 1
    fovCircle.Color = CFG.FOVRainbow
        and Color3.fromHSV(rainbowHue, 1, 1)
        or  Color3.fromRGB(200, 100, 255)
    fovCircle.Thickness = CFG.FOVThickness
end

-- ESP pool
local espPool = {}
local function getESP(char)
    if espPool[char] then return espPool[char] end
    local s = { boxLines = {} }
    for i = 1, 4 do
        local l = newDraw("Line"); l.Visible = false; l.Thickness = 1.5
        l.Color = Color3.fromRGB(255,60,60); s.boxLines[i] = l
    end
    s.fill      = newDraw("Quad");  s.fill.Visible     = false; s.fill.Filled = true
    s.fill.Color = Color3.fromRGB(255,40,40); s.fill.Transparency = CFG.ESPBoxFillTrans
    s.nameT     = newDraw("Text");  s.nameT.Visible    = false; s.nameT.Size = 14
    s.nameT.Center = true; s.nameT.Outline = true; s.nameT.Color = Color3.new(1,1,1)
    s.hpBg      = newDraw("Line");  s.hpBg.Visible     = false; s.hpBg.Thickness = 4
    s.hpBg.Color = Color3.fromRGB(40,40,40)
    s.hpBar     = newDraw("Line");  s.hpBar.Visible    = false; s.hpBar.Thickness = 3
    s.distT     = newDraw("Text");  s.distT.Visible    = false; s.distT.Size = 12
    s.distT.Center = true; s.distT.Outline = true; s.distT.Color = Color3.fromRGB(220,220,220)
    s.tracer    = newDraw("Line");  s.tracer.Visible   = false; s.tracer.Thickness = 1
    s.tracer.Color = Color3.fromRGB(255,60,60)
    espPool[char] = s; return s
end

local function hideESP(s)
    for _, l in ipairs(s.boxLines) do l.Visible = false end
    s.fill.Visible = false; s.nameT.Visible = false
    s.hpBg.Visible = false; s.hpBar.Visible = false
    s.distT.Visible = false; s.tracer.Visible = false
end

local function charBounds(char)
    local root = getRoot(char); local hum = getHum(char)
    if not root or not hum then return nil end
    local sz = hum.HipHeight * 2 + 0.5; local pos = root.Position
    return pos + Vector3.new(0, sz/2, 0), pos - Vector3.new(0, sz/2, 0), pos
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
        if not activeSet[char] then hideESP(s); espPool[char] = nil end
    end
    if not CFG.ESPEnabled then
        for _, s in pairs(espPool) do hideESP(s) end; return
    end
    local myRoot = getRoot(); local myPos = myRoot and myRoot.Position
    local vp = Camera.ViewportSize
    for _, char in ipairs(targets) do
        local s = getESP(char)
        local top, bot, pos = charBounds(char)
        if not top then hideESP(s) continue end
        local topSP, topVis, topZ = w2s(top); local botSP = w2s(bot)
        if not topVis or topZ < 0 then hideESP(s) continue end
        local dist = myPos and (pos - myPos).Magnitude or 0
        if dist > CFG.ESPMaxDist then hideESP(s) continue end
        local h = math.abs(topSP.Y - botSP.Y); local w = h * 0.5
        local cx = (topSP.X + botSP.X) / 2
        local x1, x2, y1, y2 = cx - w/2, cx + w/2, topSP.Y, botSP.Y
        local hue = (1 - math.clamp(dist / CFG.ESPMaxDist, 0, 1)) * 0.33
        local bc = Color3.fromHSV(hue, 1, 1)
        -- Box
        if CFG.ESPBox then
            local corners = {
                {Vector2.new(x1,y1),Vector2.new(x2,y1)},
                {Vector2.new(x1,y2),Vector2.new(x2,y2)},
                {Vector2.new(x1,y1),Vector2.new(x1,y2)},
                {Vector2.new(x2,y1),Vector2.new(x2,y2)},
            }
            for i, l in ipairs(s.boxLines) do
                l.From=corners[i][1]; l.To=corners[i][2]; l.Color=bc; l.Visible=true
            end
        else for _, l in ipairs(s.boxLines) do l.Visible=false end end
        -- Fill
        if CFG.ESPBoxFill then
            s.fill.PointA=Vector2.new(x1,y1); s.fill.PointB=Vector2.new(x2,y1)
            s.fill.PointC=Vector2.new(x2,y2); s.fill.PointD=Vector2.new(x1,y2)
            s.fill.Color=bc; s.fill.Transparency=CFG.ESPBoxFillTrans; s.fill.Visible=true
        else s.fill.Visible=false end
        -- Name
        if CFG.ESPName then
            local plr = Players:GetPlayerFromCharacter(char)
            s.nameT.Text = plr and plr.Name or "NPC"
            s.nameT.Position = Vector2.new(cx, y1-16); s.nameT.Visible=true
        else s.nameT.Visible=false end
        -- HP bar
        local hum = getHum(char)
        if CFG.ESPHealth and hum then
            local ratio = math.clamp(hum.Health / math.max(hum.MaxHealth, 1), 0, 1)
            local blen = y2 - y1; local bx = x1 - 5
            s.hpBg.From=Vector2.new(bx,y1); s.hpBg.To=Vector2.new(bx,y2); s.hpBg.Visible=true
            s.hpBar.From=Vector2.new(bx,y2); s.hpBar.To=Vector2.new(bx,y2-blen*ratio)
            s.hpBar.Color=Color3.fromHSV(ratio*0.33,1,1); s.hpBar.Visible=true
        else s.hpBg.Visible=false; s.hpBar.Visible=false end
        -- Distance
        if CFG.ESPDistance then
            s.distT.Text=string.format("[%.0fm]",dist)
            s.distT.Position=Vector2.new(cx,y2+2); s.distT.Visible=true
        else s.distT.Visible=false end
        -- Tracer
        if CFG.ESPTracer then
            local orig = CFG.ESPTracerOrigin == "Center"
                and Vector2.new(vp.X/2, vp.Y/2) or Vector2.new(vp.X/2, vp.Y)
            s.tracer.From=orig; s.tracer.To=Vector2.new(cx,y2)
            s.tracer.Color=bc; s.tracer.Visible=true
        else s.tracer.Visible=false end
    end
end

-- ───────────────────────────────────────────────────────
--  SECTION 5  AIMBOT
--  Fixed: use dt * AimbotSpeed directly (matches AimAssistClient source)
--  No isScoping() gate, no deployed gate
-- ───────────────────────────────────────────────────────

local function runAimbot(dt)
    if not CFG.AimbotEnabled then return end
    -- PC: require right-click held (ADS) — mirrors game's PC-only AimAssist gate
    -- Mobile: always run (game runs mobile aim assist always)
    if not isMobile() and not UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton2) then return end
    local target = getBest(CFG.AimbotFOV, CFG.AimbotPart, CFG.AimbotWallCheck)
    if not target then return end
    -- Exact same camera lerp as AimAssistClient line:
    -- v_u_14.CFrame = v_u_14.CFrame:Lerp(CFrame.new(camPos, targetPos), dt * speed)
    Camera.CFrame = Camera.CFrame:Lerp(
        CFrame.new(Camera.CFrame.Position, target.Position),
        math.min(dt * CFG.AimbotSpeed, 1)
    )
end

-- ───────────────────────────────────────────────────────
--  SECTION 6  SILENT AIM
--  Game reads `workspace.CurrentCamera.CFrame.LookVector` at fire time (WeaponClient line 184)
--  Strategy: on each RenderStepped we redirect Camera toward target.
--  When player fires, the LookVector is already pointing at target.
--  No metamethod hook needed — simpler and works on all executors.
--  We only redirect when target exists AND user is pressing fire (MB1 / Touch)
-- ───────────────────────────────────────────────────────

local function runSilent(dt)
    if not CFG.SilentEnabled then return end
    -- Check if player is pressing fire input (MouseButton1 or touch fire zone)
    local firing = UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton1)
    if isMobile() then
        -- On mobile, silent aim is always active when target in FOV
        firing = true
    end
    if not firing then return end
    local target = getBest(CFG.AimbotFOV, CFG.SilentPart, CFG.AimbotWallCheck)
    if not target then return end
    -- Snap camera to target over one frame before fire packet is built
    Camera.CFrame = Camera.CFrame:Lerp(
        CFrame.new(Camera.CFrame.Position, target.Position),
        math.min(dt * CFG.SilentSpeed, 1)
    )
end

-- ───────────────────────────────────────────────────────
--  SECTION 7  MISC FEATURES
-- ───────────────────────────────────────────────────────

-- ── Infinite Jump ─────────────────────────────────────
-- Fix: CharacterClient disables HumanoidStateType.Physics and blocks ChangeState
-- Correct approach: set Humanoid.Jump = true when humanoid state is Landed/Running/Idle
-- Use StateChanged event and also JumpRequest for key/button

local infJumpConns = {}
local function clearInfJump()
    for _, c in ipairs(infJumpConns) do c:Disconnect() end
    infJumpConns = {}
end

local function setupInfJump()
    clearInfJump()
    local hum = getHum()
    if not hum then return end

    -- JumpRequest: fires when space / jump button pressed
    table.insert(infJumpConns, UIS.JumpRequest:Connect(function()
        if not CFG.InfJump then return end
        local h = getHum()
        if h and h.Health > 0 then
            h.Jump = true   -- Direct property set — works even with ChangeState blocked
        end
    end))

    -- Also hook Landed state to allow immediate re-jump
    table.insert(infJumpConns, hum.StateChanged:Connect(function(_, newState)
        if not CFG.InfJump then return end
        if newState == Enum.HumanoidStateType.Landed then
            -- Brief task.wait lets the landing register, then allow jump again
            task.defer(function()
                local h = getHum()
                if h and h.Health > 0 and CFG.InfJump then
                    -- ready for next jump — no action needed, JumpRequest handles it
                end
            end)
        end
    end))
end

local function toggleInfJump(state)
    if not state then clearInfJump() return end
    setupInfJump()
end

-- ── Walk Speed ────────────────────────────────────────
local function applyWalkSpeed()
    local h = getHum()
    if h then h.WalkSpeed = CFG.WalkSpeedEnabled and CFG.WalkSpeed or 16 end
end

-- ── NoClip ────────────────────────────────────────────
local noClipConn
local function toggleNoClip(state)
    if noClipConn then noClipConn:Disconnect(); noClipConn = nil end
    if not state then
        local c = getChar()
        if c then
            for _, v in ipairs(c:GetDescendants()) do
                if v:IsA("BasePart") then v.CanCollide = true end
            end
        end
        return
    end
    noClipConn = RunService.Stepped:Connect(function()
        local c = getChar()
        if not c then return end
        for _, v in ipairs(c:GetDescendants()) do
            if v:IsA("BasePart") then v.CanCollide = false end
        end
    end)
end

-- ── Fly ───────────────────────────────────────────────
-- Fix: BodyVelocity deprecated → use LinearVelocity + AlignOrientation
-- If LinearVelocity not available (older place API level), fall back to BodyVelocity

local flyConn, flyLV, flyAO, flyBV, flyAG
local flyAttachment

local function cleanFly()
    if flyConn then flyConn:Disconnect(); flyConn = nil end
    if flyLV  and flyLV.Parent  then flyLV:Destroy()  end
    if flyAO  and flyAO.Parent  then flyAO:Destroy()  end
    if flyBV  and flyBV.Parent  then flyBV:Destroy()  end
    if flyAG  and flyAG.Parent  then flyAG:Destroy()  end
    if flyAttachment and flyAttachment.Parent then flyAttachment:Destroy() end
    flyLV, flyAO, flyBV, flyAG, flyAttachment = nil, nil, nil, nil, nil
end

local function toggleFly(state)
    cleanFly()
    if not state then return end
    local root = getRoot()
    if not root then return end

    -- Try modern LinearVelocity API first
    local useModern = pcall(function()
        flyAttachment = Instance.new("Attachment")
        flyAttachment.Parent = root

        flyLV = Instance.new("LinearVelocity")
        flyLV.Attachment0       = flyAttachment
        flyLV.MaxForce          = 1e9
        flyLV.VelocityConstraintMode = Enum.VelocityConstraintMode.Vector
        flyLV.RelativeTo        = Enum.ActuatorRelativeTo.World
        flyLV.VectorVelocity    = Vector3.zero
        flyLV.Parent            = root

        flyAO = Instance.new("AlignOrientation")
        flyAO.Attachment0   = flyAttachment
        flyAO.MaxTorque     = 1e9
        flyAO.Responsiveness = 200
        flyAO.RigidityEnabled = false
        flyAO.Parent        = root
    end)

    if not useModern then
        -- Fallback: legacy BodyVelocity (still works in most games)
        cleanFly()
        root = getRoot()
        if not root then return end

        flyBV = Instance.new("BodyVelocity")
        flyBV.MaxForce = Vector3.new(1e9, 1e9, 1e9)
        flyBV.Velocity = Vector3.zero
        flyBV.Parent   = root

        flyAG = Instance.new("BodyAngularVelocity")
        flyAG.MaxTorque = Vector3.new(1e9, 1e9, 1e9)
        flyAG.AngularVelocity = Vector3.zero
        flyAG.Parent = root
    end

    local velCurrent = Vector3.zero

    flyConn = RunService.RenderStepped:Connect(function(dt)
        if not CFG.FlyEnabled then cleanFly() return end
        local r = getRoot()
        if not r then cleanFly() return end

        local dir = Vector3.zero
        local function key(k) return UIS:IsKeyDown(k) end

        if key(Enum.KeyCode.W) then dir = dir + Camera.CFrame.LookVector  end
        if key(Enum.KeyCode.S) then dir = dir - Camera.CFrame.LookVector  end
        if key(Enum.KeyCode.A) then dir = dir - Camera.CFrame.RightVector end
        if key(Enum.KeyCode.D) then dir = dir + Camera.CFrame.RightVector end
        if key(Enum.KeyCode.Space) or key(Enum.KeyCode.E) then
            dir = dir + Vector3.yAxis
        end
        if key(Enum.KeyCode.LeftControl) or key(Enum.KeyCode.Q) then
            dir = dir - Vector3.yAxis
        end

        local targetVel = dir.Magnitude > 0
            and dir.Unit * CFG.FlySpeed
            or  Vector3.zero

        -- Smooth lerp velocity
        local alpha = math.clamp(CFG.FlySmooth * dt, 0, 1)
        velCurrent = velCurrent:Lerp(targetVel, alpha)

        if flyLV and flyLV.Parent then
            flyLV.VectorVelocity = velCurrent
        elseif flyBV and flyBV.Parent then
            flyBV.Velocity = velCurrent
        end

        -- Zero out angular velocity to stop spinning
        if flyAG and flyAG.Parent then
            flyAG.AngularVelocity = Vector3.zero
        end
    end)
end

-- ───────────────────────────────────────────────────────
--  SECTION 8  GLASS UI FRAMEWORK
-- ───────────────────────────────────────────────────────

local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name           = "Ghost_"..tostring(math.random(1e5, 9e5))
ScreenGui.ResetOnSpawn   = false
ScreenGui.IgnoreGuiInset = true
ScreenGui.DisplayOrder   = 999
protectGui(ScreenGui)

local D = {
    BG      = Color3.fromRGB(10,10,18),
    Glass   = Color3.fromRGB(255,255,255),
    GlassT  = 0.88,
    Border  = Color3.fromRGB(100,80,200),
    Accent  = Color3.fromRGB(120,60,255),
    Text    = Color3.fromRGB(230,230,240),
    TextDim = Color3.fromRGB(140,140,160),
    ON      = Color3.fromRGB(80,210,80),
    OFF     = Color3.fromRGB(65,65,95),
    Font    = Enum.Font.GothamBold,
    Body    = Enum.Font.Gotham,
    Rad     = UDim.new(0,10),
    RadS    = UDim.new(0,6),
}

local function mkF(parent, size, pos, col, trans)
    local f = Instance.new("Frame")
    f.Size = size or UDim2.fromScale(1,1)
    f.Position = pos or UDim2.new()
    f.BackgroundColor3 = col or D.BG
    f.BackgroundTransparency = trans or 0
    f.BorderSizePixel = 0; f.Parent = parent; return f
end

local function mkL(parent, txt, size, pos, col, font)
    local l = Instance.new("TextLabel")
    l.Size = size or UDim2.fromScale(1,1)
    l.Position = pos or UDim2.new()
    l.Text = txt or ""; l.TextColor3 = col or D.Text
    l.Font = font or D.Body; l.TextSize = 13
    l.BackgroundTransparency = 1; l.BorderSizePixel = 0
    l.TextXAlignment = Enum.TextXAlignment.Left; l.Parent = parent; return l
end

local function corner(p, r)
    local c = Instance.new("UICorner"); c.CornerRadius = r or D.Rad; c.Parent = p
end
local function stroke(p, col, th, tr)
    local s = Instance.new("UIStroke")
    s.Color = col or D.Border; s.Thickness = th or 1
    s.Transparency = tr or 0.3; s.Parent = p
end
local function grad(p, c0, c1, rot)
    local g = Instance.new("UIGradient")
    g.Color = ColorSequence.new(c0 or D.Accent, c1 or D.BG)
    g.Rotation = rot or 90; g.Parent = p
end

-- ── Window ────────────────────────────────────────────

local WIN_W, WIN_H = 420, 480
local sX = isMobile() and 10 or math.max(0, Camera.ViewportSize.X/2 - WIN_W/2)
local sY = isMobile() and 50 or math.max(0, Camera.ViewportSize.Y/2 - WIN_H/2)

local Window = mkF(ScreenGui, UDim2.fromOffset(WIN_W,WIN_H), UDim2.fromOffset(sX,sY), D.BG, 0.05)
Window.ClipsDescendants = true
corner(Window, UDim.new(0,14)); stroke(Window, D.Border, 1.5, 0.1)

-- Glass background
local gb = mkF(Window, nil, nil, D.Glass, D.GlassT)
gb.ZIndex = 0; corner(gb, UDim.new(0,14))
grad(gb, Color3.fromRGB(65,35,155), Color3.fromRGB(8,8,18), 135)

-- ── Title bar ─────────────────────────────────────────

local TBar = mkF(Window, UDim2.new(1,0,0,36), UDim2.new(), D.Accent, 0)
corner(TBar, UDim.new(0,14))
grad(TBar, Color3.fromRGB(100,45,255), Color3.fromRGB(45,12,120))
local tl = mkL(TBar, "  👻 GHOST  v3.0", UDim2.new(1,-70,1,0), UDim2.new(), Color3.new(1,1,1), D.Font)
tl.TextSize = 15

local function mkBtn(par, x, y, txt, bg)
    local b = Instance.new("TextButton")
    b.Size = UDim2.fromOffset(28,28); b.Position = UDim2.new(1,x,0.5,y)
    b.Text = txt; b.TextColor3 = Color3.new(1,1,1)
    b.BackgroundColor3 = bg; b.BackgroundTransparency = 0.3
    b.Font = D.Font; b.TextSize = 13; b.BorderSizePixel = 0; b.Parent = par
    corner(b, UDim.new(0,6)); return b
end
local CloseBtn = mkBtn(TBar, -32, -14, "✕", Color3.fromRGB(200,50,50))
local MinBtn   = mkBtn(TBar, -66, -14, "─", Color3.fromRGB(180,140,0))

-- Drag (PC + touch)
local drag = {on=false, s=Vector2.zero, ws=Vector2.zero}
TBar.InputBegan:Connect(function(inp)
    if inp.UserInputType == Enum.UserInputType.MouseButton1
    or inp.UserInputType == Enum.UserInputType.Touch then
        drag.on = true
        drag.s  = Vector2.new(inp.Position.X, inp.Position.Y)
        drag.ws = Vector2.new(Window.Position.X.Offset, Window.Position.Y.Offset)
    end
end)
UIS.InputChanged:Connect(function(inp)
    if drag.on and (inp.UserInputType == Enum.UserInputType.MouseMovement
                 or inp.UserInputType == Enum.UserInputType.Touch) then
        local d = Vector2.new(inp.Position.X, inp.Position.Y) - drag.s
        Window.Position = UDim2.fromOffset(drag.ws.X+d.X, drag.ws.Y+d.Y)
    end
end)
UIS.InputEnded:Connect(function(inp)
    if inp.UserInputType == Enum.UserInputType.MouseButton1
    or inp.UserInputType == Enum.UserInputType.Touch then drag.on = false end
end)

CloseBtn.MouseButton1Click:Connect(function()
    ScreenGui:Destroy()
    for _, d in ipairs(drawPool) do safeCall(function() d:Remove() end) end
end)

local Content
local minimised = false
MinBtn.MouseButton1Click:Connect(function()
    minimised = not minimised
    if Content then Content.Visible = not minimised end
    Window.Size = minimised and UDim2.fromOffset(WIN_W,36) or UDim2.fromOffset(WIN_W,WIN_H)
end)

-- ── Tab system ────────────────────────────────────────

Content = mkF(Window, UDim2.new(1,0,1,-36), UDim2.new(0,0,0,36), Color3.new(), 1)

local TabBar = mkF(Content, UDim2.new(1,0,0,34), UDim2.new(), Color3.fromRGB(12,8,26), 0)
local tbl = Instance.new("UIListLayout")
tbl.FillDirection = Enum.FillDirection.Horizontal
tbl.Padding = UDim.new(0,2); tbl.SortOrder = Enum.SortOrder.LayoutOrder; tbl.Parent = TabBar
local tbp = Instance.new("UIPadding")
tbp.PaddingLeft = UDim.new(0,6); tbp.PaddingTop = UDim.new(0,4); tbp.Parent = TabBar

local PH = mkF(Content, UDim2.new(1,0,1,-34), UDim2.new(0,0,0,34), Color3.new(), 1)
PH.ClipsDescendants = true

local tabs, tPanels = {}, {}

local function createTab(name, icon)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.fromOffset(118,26); btn.Text = icon.." "..name
    btn.Font = D.Body; btn.TextSize = 12; btn.TextColor3 = D.TextDim
    btn.BackgroundColor3 = Color3.fromRGB(26,20,46); btn.BackgroundTransparency = 0.3
    btn.BorderSizePixel = 0; btn.Parent = TabBar; corner(btn, UDim.new(0,6))

    local panel = mkF(PH, UDim2.fromScale(1,1), UDim2.new(), Color3.new(), 1)
    panel.Visible = false

    local scroll = Instance.new("ScrollingFrame")
    scroll.Size = UDim2.fromScale(1,1); scroll.BackgroundTransparency = 1
    scroll.BorderSizePixel = 0; scroll.ScrollBarThickness = 4
    scroll.ScrollBarImageColor3 = D.Accent
    scroll.CanvasSize = UDim2.new(); scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
    scroll.Parent = panel

    local sll = Instance.new("UIListLayout")
    sll.SortOrder = Enum.SortOrder.LayoutOrder; sll.Padding = UDim.new(0,6); sll.Parent = scroll
    local slp = Instance.new("UIPadding")
    slp.PaddingLeft = UDim.new(0,10); slp.PaddingRight = UDim.new(0,10)
    slp.PaddingTop = UDim.new(0,8); slp.PaddingBottom = UDim.new(0,8); slp.Parent = scroll

    tabs[name] = btn; tPanels[name] = {panel=panel, scroll=scroll}

    btn.MouseButton1Click:Connect(function()
        for n, b in pairs(tabs) do
            b.TextColor3 = D.TextDim; b.BackgroundTransparency = 0.3
            b.BackgroundColor3 = Color3.fromRGB(26,20,46)
            if tPanels[n] then tPanels[n].panel.Visible = false end
        end
        btn.TextColor3 = Color3.new(1,1,1)
        btn.BackgroundColor3 = D.Accent; btn.BackgroundTransparency = 0
        panel.Visible = true
    end)

    return scroll
end

local CS = createTab("Combat", "🎯")
local VS = createTab("Visual",  "👁")
local MS = createTab("Misc",    "⚙️")

-- Activate Combat by default (no .Fire — direct property set)
do
    local b = tabs["Combat"]
    b.TextColor3 = Color3.new(1,1,1)
    b.BackgroundColor3 = D.Accent; b.BackgroundTransparency = 0
    tPanels["Combat"].panel.Visible = true
end

-- ── Widget builders ───────────────────────────────────

local function mkSection(scroll, title)
    local h = mkF(scroll, UDim2.new(1,0,0,22), nil, Color3.fromRGB(35,25,65), 0)
    corner(h, UDim.new(0,6))
    local l = mkL(h, "  "..title, nil, nil, D.Accent, D.Font); l.TextSize = 11
    return h
end

local function mkToggle(scroll, label, cfgKey, onChange)
    local row = mkF(scroll, UDim2.new(1,0,0,36), nil, Color3.fromRGB(16,11,34), 0.3)
    corner(row, D.RadS); stroke(row, Color3.fromRGB(75,50,155), 1, 0.5)
    mkL(row, "  "..label, UDim2.new(1,-58,1,0), UDim2.new(), D.Text)

    local track = mkF(row, UDim2.fromOffset(44,22), UDim2.new(1,-50,0.5,-11), D.OFF, 0)
    corner(track, UDim.new(0,11))
    local knob = mkF(track, UDim2.fromOffset(18,18), UDim2.fromOffset(2,2), Color3.new(1,1,1), 0)
    corner(knob, UDim.new(0,9))

    local function set(state)
        CFG[cfgKey] = state
        track.BackgroundColor3 = state and D.ON or D.OFF
        TweenSvc:Create(knob, TweenInfo.new(0.15), {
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
    local row = mkF(scroll, UDim2.new(1,0,0,52), nil, Color3.fromRGB(16,11,34), 0.3)
    corner(row, D.RadS); stroke(row, Color3.fromRGB(75,50,155), 1, 0.5)

    mkL(row, "  "..label, UDim2.new(0.7,0,0,20), UDim2.new(0,0,0,4), D.Text)
    local vl = mkL(row, tostring(CFG[cfgKey]),
        UDim2.new(0.28,0,0,20), UDim2.new(0.7,2,0,4), Color3.fromRGB(175,155,255), D.Font)
    vl.TextXAlignment = Enum.TextXAlignment.Right

    local track = mkF(row, UDim2.new(1,-20,0,6), UDim2.new(0,10,0,36), Color3.fromRGB(40,30,75), 0)
    corner(track, UDim.new(0,3))
    local fill = mkF(track, UDim2.fromScale(0,1), UDim2.new(), D.Accent, 0)
    corner(fill, UDim.new(0,3))
    local knob = mkF(fill, UDim2.fromOffset(14,14), UDim2.new(1,-7,0.5,-7), Color3.new(1,1,1), 0)
    corner(knob, UDim.new(0,7))

    local function setV(v)
        v = math.clamp(math.round(v / step) * step, mn, mx)
        CFG[cfgKey] = v
        fill.Size = UDim2.fromScale((v-mn)/math.max(mx-mn,0.0001), 1)
        vl.Text = tostring(v)
        if onChange then safeCall(onChange, v) end
    end
    setV(CFG[cfgKey])

    local sliding = false
    local function calc(inp)
        local ax = track.AbsolutePosition.X; local aw = track.AbsoluteSize.X
        setV(mn + (mx-mn) * math.clamp((inp.Position.X-ax)/math.max(aw,1), 0, 1))
    end
    track.InputBegan:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.MouseButton1
        or inp.UserInputType == Enum.UserInputType.Touch then
            sliding = true; calc(inp)
        end
    end)
    UIS.InputChanged:Connect(function(inp)
        if sliding and (inp.UserInputType == Enum.UserInputType.MouseMovement
                     or inp.UserInputType == Enum.UserInputType.Touch) then calc(inp) end
    end)
    UIS.InputEnded:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.MouseButton1
        or inp.UserInputType == Enum.UserInputType.Touch then sliding = false end
    end)
    return row
end

local function mkDropdown(scroll, label, cfgKey, opts, onChange)
    local row = mkF(scroll, UDim2.new(1,0,0,36), nil, Color3.fromRGB(16,11,34), 0.3)
    corner(row, D.RadS); stroke(row, Color3.fromRGB(75,50,155), 1, 0.5)
    mkL(row, "  "..label, UDim2.new(0.5,0,1,0), UDim2.new(), D.Text)

    local db = Instance.new("TextButton")
    db.Size = UDim2.new(0.46,0,0,24); db.Position = UDim2.new(0.52,0,0.5,-12)
    db.Text = tostring(CFG[cfgKey]).." ▾"; db.Font = D.Body; db.TextSize = 12
    db.TextColor3 = Color3.new(1,1,1); db.BackgroundColor3 = D.Accent
    db.BackgroundTransparency = 0.3; db.BorderSizePixel = 0; db.Parent = row
    corner(db, UDim.new(0,6))

    local listFrame, open = nil, false
    local function closeList()
        if listFrame and listFrame.Parent then listFrame:Destroy() end
        listFrame = nil; open = false
        db.Text = tostring(CFG[cfgKey]).." ▾"
    end
    db.MouseButton1Click:Connect(function()
        if open then closeList() return end
        open = true
        listFrame = mkF(ScreenGui,
            UDim2.fromOffset(140, #opts*28+4),
            UDim2.fromOffset(db.AbsolutePosition.X, db.AbsolutePosition.Y+28),
            Color3.fromRGB(20,14,42), 0)
        listFrame.ZIndex = 100; corner(listFrame, UDim.new(0,8)); stroke(listFrame, D.Border, 1, 0.2)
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
        local cc
        cc = UIS.InputBegan:Connect(function(inp)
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
mkSection(CS, "🎯  AIMBOT")
mkToggle(CS,  "Aimbot",          "AimbotEnabled")
mkToggle(CS,  "Wall Check",      "AimbotWallCheck")
mkDropdown(CS,"Aim Part",        "AimbotPart",   {"Head","Torso","HumanoidRootPart"})
mkSlider(CS,  "Speed",           "AimbotSpeed",  1, 30, 1)
mkSlider(CS,  "FOV Radius (px)", "AimbotFOV",    20, 500, 5)

mkSection(CS, "🔇  SILENT AIM")
mkToggle(CS,  "Silent Aim",      "SilentEnabled")
mkDropdown(CS,"Silent Part",     "SilentPart",   {"Head","Torso","HumanoidRootPart"})
mkSlider(CS,  "Silent Speed",    "SilentSpeed",  1, 30, 1)

mkSection(CS, "⭕  FOV CIRCLE")
mkToggle(CS,  "Show FOV",        "FOVVisible",   function(v) fovCircle.Visible = v end)
mkToggle(CS,  "Rainbow",         "FOVRainbow")
mkSlider(CS,  "Thickness",       "FOVThickness", 1, 5, 0.5, function(v) fovCircle.Thickness = v end)

-- VISUAL
mkSection(VS, "👁  ESP")
mkToggle(VS,  "ESP Master",      "ESPEnabled")
mkToggle(VS,  "Box",             "ESPBox")
mkToggle(VS,  "Box Fill",        "ESPBoxFill")
mkSlider(VS,  "Fill Opacity",    "ESPBoxFillTrans", 0, 0.95, 0.05)
mkToggle(VS,  "Names",           "ESPName")
mkToggle(VS,  "Health Bar",      "ESPHealth")
mkToggle(VS,  "Distance",        "ESPDistance")
mkToggle(VS,  "Tracers",         "ESPTracer")
mkDropdown(VS,"Tracer Origin",   "ESPTracerOrigin", {"Bottom","Center"})
mkSlider(VS,  "Max Dist (m)",    "ESPMaxDist",   50, 2000, 50)

-- MISC
mkSection(MS, "🏃  MOVEMENT")
mkToggle(MS,  "Infinite Jump",   "InfJump",          function(v) toggleInfJump(v) end)
mkToggle(MS,  "Fly",             "FlyEnabled",        function(v) toggleFly(v) end)
mkSlider(MS,  "Fly Speed",       "FlySpeed",     10, 200, 5)
mkSlider(MS,  "Fly Smooth",      "FlySmooth",    1, 20, 1)
mkToggle(MS,  "Speed Hack",      "WalkSpeedEnabled",  function() applyWalkSpeed() end)
mkSlider(MS,  "Walk Speed",      "WalkSpeed",    8, 100, 1,
    function() if CFG.WalkSpeedEnabled then applyWalkSpeed() end end)
mkToggle(MS,  "No Clip",         "NoClipEnabled",     function(v) toggleNoClip(v) end)

-- ───────────────────────────────────────────────────────
--  SECTION 9  CHARACTER ADDED — re-apply persistent features
-- ───────────────────────────────────────────────────────

LP.CharacterAdded:Connect(function(char)
    char:WaitForChild("Humanoid", 15)
    task.wait(0.5)
    if CFG.WalkSpeedEnabled then applyWalkSpeed() end
    if CFG.InfJump          then setupInfJump()   end
    if CFG.NoClipEnabled    then toggleNoClip(true) end
    if CFG.FlyEnabled       then toggleFly(true)  end
end)

-- Also set up infJump for current character
task.defer(function()
    if CFG.InfJump then setupInfJump() end
end)

-- ───────────────────────────────────────────────────────
--  SECTION 10  MAIN LOOP
-- ───────────────────────────────────────────────────────

RunService.RenderStepped:Connect(function(dt)
    safeCall(updateFOV)
    safeCall(runAimbot, dt)
    safeCall(runSilent, dt)
    safeCall(updateESP)
    -- Persistent walk speed (humanoid resets on item equip)
    if CFG.WalkSpeedEnabled then
        local h = getHum()
        if h and h.WalkSpeed ~= CFG.WalkSpeed then h.WalkSpeed = CFG.WalkSpeed end
    end
end)

-- ───────────────────────────────────────────────────────
--  SECTION 11  KEYBIND + MOBILE TOGGLE BUTTON
-- ───────────────────────────────────────────────────────

UIS.InputBegan:Connect(function(inp, gpe)
    if gpe then return end
    if inp.KeyCode == Enum.KeyCode.RightAlt then
        Window.Visible = not Window.Visible
    end
end)

if isMobile() then
    local mb = Instance.new("TextButton")
    mb.Size = UDim2.fromOffset(44,44); mb.Position = UDim2.new(0,8,0.5,-22)
    mb.Text = "👻"; mb.TextSize = 22; mb.BackgroundColor3 = D.Accent
    mb.BackgroundTransparency = 0.2; mb.Font = D.Font; mb.BorderSizePixel = 0
    mb.Parent = ScreenGui; corner(mb, UDim.new(0,10))
    mb.MouseButton1Click:Connect(function() Window.Visible = not Window.Visible end)
end

print("👻 GHOST v3.0  |  RightAlt = toggle  |  Mobile: tap 👻")
