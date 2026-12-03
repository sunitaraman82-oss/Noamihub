--[[
    Triggerbot
    Custom UI — no external library dependency
    Target selection: Head / Closest / Random
    Scope check: only fires when IsAiming + IsFullyAiming
]]

-- ─── Services ──────────────────────────────────────────────────────────────
local Players           = game:GetService("Players")
local RunService        = game:GetService("RunService")
local UserInputService  = game:GetService("UserInputService")
local CollectionService = game:GetService("CollectionService")
local TweenService      = game:GetService("TweenService")

local LP  = Players.LocalPlayer
local Cam = workspace.CurrentCamera

-- ─── Game hooks ───────────────────────────────────────────────────────────
local FighterController   = require(LP.PlayerScripts.Controllers.FighterController)
local MechanicsController = require(LP.PlayerScripts.Controllers.MechanicsController)

-- ─── State ────────────────────────────────────────────────────────────────
local State = {
    Triggerbot      = false,
    IgnoreBlacklist = true,
    ScopeOnly       = false,
    -- "Head" | "Closest" | "Random"
    TargetMode      = "Head",
}

local _isShooting = false
local _whitelist  = {}   -- flat part list for Head/Closest modes
local _entityList = {}   -- {entity, model, rootPart} list for Closest/Random
local _entityMap  = {}   -- part → entity
local _cacheAt    = 0
local CACHE_TTL   = 1.5

-- ─── Helpers ──────────────────────────────────────────────────────────────
local function isAliveEntity(entity)
    return entity and pcall(entity.IsAlive, entity) and entity:IsAlive()
end

local function isBlacklisted(entity)
    return State.IgnoreBlacklist and entity.AimAssistBlacklist
end

-- ─── Whitelist / entity cache ─────────────────────────────────────────────
local function rebuildCache()
    local wl, em, el = {}, {}, {}
    local lf = FighterController.LocalFighter
    for _, model in ipairs(CollectionService:GetTagged("Entity")) do
        local fighter = FighterController:GetFighter(model)
        local entity  = fighter and fighter.Entity
        if not entity                       then continue end
        if fighter == lf                    then continue end
        if not isAliveEntity(entity)        then continue end
        if isBlacklisted(entity)            then continue end

        local grab = lf and lf.EquippedItem and lf.EquippedItem.GrabSmallHitboxes
        local ok, boxes = pcall(function() return entity:GetHitboxes(grab) end)
        if ok and boxes then
            for _, p in ipairs(boxes) do
                wl[#wl+1] = p
                em[p] = entity
            end
        end
        el[#el+1] = { entity = entity, model = model, rootPart = entity.RootPart }
    end
    _whitelist, _entityMap, _entityList = wl, em, el
end

local function refreshCache()
    local now = tick()
    if now - _cacheAt > CACHE_TTL then
        _cacheAt = now
        rebuildCache()
    end
end

-- ─── Scope check ──────────────────────────────────────────────────────────
local function isScopedIn(lf)
    if not lf.EquippedItem then return false end
    local aiming = pcall(function() return lf.EquippedItem:Get("IsAiming") end)
        and lf.EquippedItem:Get("IsAiming")
    if not aiming then return false end
    -- IsFullyAiming: true when CurrentAimValue >= AimScopePercent (or no scope threshold)
    local fully = true
    pcall(function() fully = lf.EquippedItem:IsFullyAiming() end)
    return fully
end

-- ─── Target selection ─────────────────────────────────────────────────────
local function buildHeadWhitelist()
    -- Only the "Head" part from each entity model
    local list, map = {}, {}
    local lf = FighterController.LocalFighter
    for _, rec in ipairs(_entityList) do
        if not isAliveEntity(rec.entity) then continue end
        if isBlacklisted(rec.entity)     then continue end
        local head = rec.model:FindFirstChild("Head")
        if head and head:IsA("BasePart") then
            list[#list+1] = head
            map[head] = rec.entity
        end
    end
    return list, map
end

local function getClosestEntity()
    local best, bestDist = nil, math.huge
    local origin = Cam.CFrame.Position
    local look   = Cam.CFrame.LookVector
    for _, rec in ipairs(_entityList) do
        if not rec.rootPart             then continue end
        if not isAliveEntity(rec.entity) then continue end
        if isBlacklisted(rec.entity)    then continue end
        -- Project onto look vector — closest = smallest angle, not raw distance
        local toTarget = (rec.rootPart.Position - origin)
        local dist = toTarget.Magnitude
        -- Use dot product as primary sort (larger = more centred in view)
        local dot = toTarget.Unit:Dot(look)
        if dot < 0 then continue end  -- behind camera
        local screenAngle = math.acos(math.clamp(dot, -1, 1))
        if screenAngle < bestDist then
            bestDist = screenAngle
            best = rec
        end
    end
    return best
end

local function getRandomEntity()
    local valid = {}
    for _, rec in ipairs(_entityList) do
        if isAliveEntity(rec.entity) and not isBlacklisted(rec.entity) then
            valid[#valid+1] = rec
        end
    end
    if #valid == 0 then return nil end
    return valid[math.random(1, #valid)]
end

-- ─── Raycast params (reused every frame) ──────────────────────────────────
local _params = RaycastParams.new()
_params.FilterType = Enum.RaycastFilterType.Include

local function fire()
    pcall(function() MechanicsController:EquippedItemInput("StartShooting") end)
    task.delay(0, function()
        pcall(function() MechanicsController:EquippedItemInput("FinishShooting") end)
        _isShooting = false
    end)
end

-- ─── Main loop ────────────────────────────────────────────────────────────
RunService.RenderStepped:Connect(function()
    if not State.Triggerbot then
        if _isShooting then
            _isShooting = false
            pcall(function() MechanicsController:EquippedItemInput("FinishShooting") end)
        end
        return
    end

    local lf = FighterController.LocalFighter
    if not (lf and lf.EquippedItem and lf:IsAlive()) then return end

    -- Scope gate
    if State.ScopeOnly and not isScopedIn(lf) then return end

    refreshCache()

    local mode = State.TargetMode

    if mode == "Head" then
        local list, map = buildHeadWhitelist()
        if #list == 0 then return end
        _params.FilterDescendantsInstances = list
        local origin = Cam.CFrame.Position
        local reach  = 1000
        pcall(function()
            local r = lf.EquippedItem:GetAutoShootReach()
            if r and r > 0 then reach = r end
        end)
        local hit = workspace:Raycast(origin, Cam.CFrame.LookVector * reach, _params)
        if hit and hit.Instance and map[hit.Instance] and isAliveEntity(map[hit.Instance]) then
            if not _isShooting then _isShooting = true fire() end
        else
            _isShooting = false
        end

    elseif mode == "Closest" then
        -- Raycast with full whitelist; validate it's the closest-angle entity
        if #_whitelist == 0 then return end
        _params.FilterDescendantsInstances = _whitelist
        local origin = Cam.CFrame.Position
        local reach  = 1000
        pcall(function()
            local r = lf.EquippedItem:GetAutoShootReach()
            if r and r > 0 then reach = r end
        end)
        local hit = workspace:Raycast(origin, Cam.CFrame.LookVector * reach, _params)
        if hit and hit.Instance then
            local entity = _entityMap[hit.Instance]
            if entity and isAliveEntity(entity) then
                -- Confirm this is the closest entity to crosshair
                local closest = getClosestEntity()
                if closest and closest.entity == entity then
                    if not _isShooting then _isShooting = true fire() end
                    return
                end
            end
        end
        _isShooting = false

    elseif mode == "Random" then
        -- Fire whenever ANY valid entity part is under the crosshair
        if #_whitelist == 0 then return end
        _params.FilterDescendantsInstances = _whitelist
        local origin = Cam.CFrame.Position
        local reach  = 1000
        pcall(function()
            local r = lf.EquippedItem:GetAutoShootReach()
            if r and r > 0 then reach = r end
        end)
        local hit = workspace:Raycast(origin, Cam.CFrame.LookVector * reach, _params)
        if hit and hit.Instance and _entityMap[hit.Instance]
            and isAliveEntity(_entityMap[hit.Instance]) then
            if not _isShooting then _isShooting = true fire() end
        else
            _isShooting = false
        end
    end
end)

-- ─── UI ───────────────────────────────────────────────────────────────────
local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name           = "TriggerUI"
ScreenGui.ResetOnSpawn   = false
ScreenGui.IgnoreGuiInset = true
ScreenGui.DisplayOrder   = 999
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
local ok2 = pcall(function()
    ScreenGui.Parent = game:GetService("CoreGui")
end)
if not ok2 then ScreenGui.Parent = LP:WaitForChild("PlayerGui") end

-- ── Palette ───────────────────────────────────────────────────────────────
local C = {
    bg       = Color3.fromRGB(14,  14,  18),
    surface  = Color3.fromRGB(22,  22,  28),
    surfaceHi= Color3.fromRGB(30,  30,  40),
    border   = Color3.fromRGB(38,  38,  50),
    accent   = Color3.fromRGB(99,  102, 241),
    accentDim= Color3.fromRGB(50,  53,  130),
    on       = Color3.fromRGB(74,  222, 128),
    off      = Color3.fromRGB(60,  60,  80),
    sel      = Color3.fromRGB(99,  102, 241),  -- selected chip
    unsel    = Color3.fromRGB(38,  38,  52),   -- unselected chip
    text     = Color3.fromRGB(220, 220, 230),
    sub      = Color3.fromRGB(110, 110, 135),
    white    = Color3.fromRGB(255, 255, 255),
}

local TI = TweenInfo.new(0.15, Enum.EasingStyle.Quad)

local function newInst(cls, props, parent)
    local i = Instance.new(cls)
    for k, v in pairs(props) do i[k] = v end
    if parent then i.Parent = parent end
    return i
end
local function corner(r, p) return newInst("UICorner", {CornerRadius=UDim.new(0,r)}, p) end
local function stroke(t, c, p) return newInst("UIStroke", {Thickness=t,Color=c,ApplyStrokeMode=Enum.ApplyStrokeMode.Border}, p) end
local function pad(a, p)
    return newInst("UIPadding",{PaddingTop=UDim.new(0,a),PaddingBottom=UDim.new(0,a),PaddingLeft=UDim.new(0,a),PaddingRight=UDim.new(0,a)},p)
end

local WIN_W = 260

-- Window
local Frame = newInst("Frame", {
    Size             = UDim2.new(0, WIN_W, 0, 1),
    Position         = UDim2.new(0, 24, 0, 60),
    BackgroundColor3 = C.bg,
    BorderSizePixel  = 0,
    Active           = true,
    ClipsDescendants = false,
}, ScreenGui)
corner(10, Frame)
stroke(1, C.border, Frame)

-- Title bar
local TitleBar = newInst("Frame", {
    Size             = UDim2.new(1, 0, 0, 36),
    BackgroundColor3 = C.surface,
    BorderSizePixel  = 0,
}, Frame)
corner(10, TitleBar)
newInst("Frame", {   -- flush bottom corners
    Size             = UDim2.new(1, 0, 0, 10),
    Position         = UDim2.new(0, 0, 1, -10),
    BackgroundColor3 = C.surface,
    BorderSizePixel  = 0,
}, TitleBar)
newInst("TextLabel", {
    Text             = "Triggerbot",
    TextSize         = 13,
    Font             = Enum.Font.GothamBold,
    TextColor3       = C.white,
    BackgroundTransparency = 1,
    Size             = UDim2.new(1, -48, 1, 0),
    Position         = UDim2.new(0, 14, 0, 0),
    TextXAlignment   = Enum.TextXAlignment.Left,
}, TitleBar)

local MinBtn = newInst("TextButton", {
    Text             = "−",
    TextSize         = 16,
    Font             = Enum.Font.GothamBold,
    TextColor3       = C.sub,
    BackgroundTransparency = 1,
    Size             = UDim2.new(0, 28, 0, 28),
    Position         = UDim2.new(1, -34, 0, 4),
}, TitleBar)

-- Content
local Content = newInst("Frame", {
    Size             = UDim2.new(1, 0, 1, -36),
    Position         = UDim2.new(0, 0, 0, 36),
    BackgroundTransparency = 1,
    ClipsDescendants = false,
}, Frame)
pad(10, Content)

local List = newInst("Frame", {
    Size             = UDim2.new(1, 0, 1, 0),
    BackgroundTransparency = 1,
}, Content)
local ListLayout = newInst("UIListLayout", {
    SortOrder = Enum.SortOrder.LayoutOrder,
    Padding   = UDim.new(0, 6),
}, List)

-- ── Pill toggle ───────────────────────────────────────────────────────────
local function pillToggle(parent, text, default, onChange)
    local row = newInst("Frame", {
        Size             = UDim2.new(1, 0, 0, 36),
        BackgroundColor3 = C.surface,
        BorderSizePixel  = 0,
    }, parent)
    corner(8, row)

    newInst("TextLabel", {
        Text             = text,
        TextSize         = 12,
        Font             = Enum.Font.GothamMedium,
        TextColor3       = C.text,
        BackgroundTransparency = 1,
        Size             = UDim2.new(1, -58, 1, 0),
        Position         = UDim2.new(0, 10, 0, 0),
        TextXAlignment   = Enum.TextXAlignment.Left,
    }, row)

    local pill = newInst("Frame", {
        Size             = UDim2.new(0, 38, 0, 20),
        Position         = UDim2.new(1, -48, 0.5, -10),
        BackgroundColor3 = default and C.on or C.off,
        BorderSizePixel  = 0,
    }, row)
    corner(10, pill)

    local dot = newInst("Frame", {
        Size             = UDim2.new(0, 14, 0, 14),
        Position         = default and UDim2.new(1,-17,0.5,-7) or UDim2.new(0,3,0.5,-7),
        BackgroundColor3 = C.white,
        BorderSizePixel  = 0,
    }, pill)
    corner(7, dot)

    local value = default
    local function set(v)
        value = v
        TweenService:Create(pill, TI, {BackgroundColor3 = v and C.on or C.off}):Play()
        TweenService:Create(dot,  TI, {Position = v
            and UDim2.new(1,-17,0.5,-7)
            or  UDim2.new(0, 3,0.5,-7)}):Play()
        if onChange then onChange(v) end
    end

    local btn = newInst("TextButton", {
        Text="", BackgroundTransparency=1, Size=UDim2.new(1,0,1,0)
    }, row)
    btn.MouseButton1Click:Connect(function() set(not value) end)

    return row, set
end

-- ── Section label ─────────────────────────────────────────────────────────
local function sectionLabel(parent, text, order)
    local f = newInst("Frame", {
        Size             = UDim2.new(1, 0, 0, 18),
        BackgroundTransparency = 1,
        LayoutOrder      = order,
    }, parent)
    newInst("TextLabel", {
        Text             = text,
        TextSize         = 10,
        Font             = Enum.Font.GothamBold,
        TextColor3       = C.sub,
        BackgroundTransparency = 1,
        Size             = UDim2.new(1, 0, 1, 0),
        TextXAlignment   = Enum.TextXAlignment.Left,
    }, f)
    return f
end

-- ── Chip selector (single-select) ─────────────────────────────────────────
local function chipSelector(parent, options, default, onChange)
    -- options = { "Head", "Closest", "Random" }
    local ROW_H = 36
    local row = newInst("Frame", {
        Size             = UDim2.new(1, 0, 0, ROW_H),
        BackgroundColor3 = C.surface,
        BorderSizePixel  = 0,
    }, parent)
    corner(8, row)
    pad(6, row)

    local inner = newInst("Frame", {
        Size             = UDim2.new(1, 0, 1, 0),
        BackgroundTransparency = 1,
    }, row)
    newInst("UIListLayout", {
        FillDirection = Enum.FillDirection.Horizontal,
        SortOrder     = Enum.SortOrder.LayoutOrder,
        Padding       = UDim.new(0, 4),
    }, inner)

    local chips   = {}
    local current = default
    local n       = #options
    local chipW   = (1 / n) - 0.01

    for i, opt in ipairs(options) do
        local isSelected = (opt == default)
        local chip = newInst("TextButton", {
            Text             = opt,
            TextSize         = 11,
            Font             = Enum.Font.GothamMedium,
            TextColor3       = isSelected and C.white or C.sub,
            BackgroundColor3 = isSelected and C.sel or C.unsel,
            BorderSizePixel  = 0,
            Size             = UDim2.new(chipW, 0, 1, 0),
            AutoButtonColor  = false,
            LayoutOrder      = i,
        }, inner)
        corner(6, chip)
        chips[opt] = chip

        chip.MouseButton1Click:Connect(function()
            if current == opt then return end
            -- Deselect old
            TweenService:Create(chips[current], TI, {
                BackgroundColor3 = C.unsel,
                TextColor3       = C.sub,
            }):Play()
            current = opt
            TweenService:Create(chip, TI, {
                BackgroundColor3 = C.sel,
                TextColor3       = C.white,
            }):Play()
            if onChange then onChange(opt) end
        end)
    end

    return row
end

-- ── Build rows ────────────────────────────────────────────────────────────

-- Main toggle (accented)
local mainRow, setMain = pillToggle(List, "Triggerbot", false, function(v)
    State.Triggerbot = v
    if not v and _isShooting then
        _isShooting = false
        pcall(function() MechanicsController:EquippedItemInput("FinishShooting") end)
    end
end)
mainRow.LayoutOrder      = 1
mainRow.BackgroundColor3 = C.accentDim
stroke(1, C.accent, mainRow)

sectionLabel(List, "TARGET", 2)

local targetRow = chipSelector(List, {"Head","Closest","Random"}, "Head", function(v)
    State.TargetMode = v
end)
targetRow.LayoutOrder = 3

sectionLabel(List, "OPTIONS", 4)

local blRow = pillToggle(List, "Respect Blacklist", true, function(v)
    State.IgnoreBlacklist = v
    _cacheAt = 0
end)
blRow.LayoutOrder = 5

local scopeRow = pillToggle(List, "Scope Only", false, function(v)
    State.ScopeOnly = v
end)
scopeRow.LayoutOrder = 6

-- ── Auto-resize ───────────────────────────────────────────────────────────
task.defer(function()
    Frame.Size = UDim2.new(0, WIN_W, 0, 36 + ListLayout.AbsoluteContentSize.Y + 20)
end)
ListLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
    Frame.Size = UDim2.new(0, WIN_W, 0, 36 + ListLayout.AbsoluteContentSize.Y + 20)
end)

-- ── Drag ──────────────────────────────────────────────────────────────────
do
    local dragging, dragStart, startPos = false, nil, nil
    TitleBar.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 then
            dragging = true; dragStart = input.Position; startPos = Frame.Position
        end
    end)
    TitleBar.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 then dragging = false end
    end)
    UserInputService.InputChanged:Connect(function(input)
        if dragging and input.UserInputType == Enum.UserInputType.MouseMovement then
            local d = input.Position - dragStart
            Frame.Position = UDim2.new(
                startPos.X.Scale, startPos.X.Offset + d.X,
                startPos.Y.Scale, startPos.Y.Offset + d.Y
            )
        end
    end)
end

-- ── Minimise ──────────────────────────────────────────────────────────────
do
    local collapsed, expandedH = false, 0
    MinBtn.MouseButton1Click:Connect(function()
        collapsed = not collapsed
        if collapsed then
            expandedH = Frame.Size.Y.Offset
            TweenService:Create(Frame, TI, {Size=UDim2.new(0,WIN_W,0,36)}):Play()
            Content.Visible = false
            MinBtn.Text = "+"
        else
            Content.Visible = true
            TweenService:Create(Frame, TI, {Size=UDim2.new(0,WIN_W,0,expandedH)}):Play()
            MinBtn.Text = "−"
        end
    end)
end

-- ── Insert to toggle visibility ───────────────────────────────────────────
UserInputService.InputBegan:Connect(function(input, gp)
    if gp then return end
    if input.KeyCode == Enum.KeyCode.Insert then
        Frame.Visible = not Frame.Visible
    end
end)
