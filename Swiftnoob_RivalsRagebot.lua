-- Swiftnoob | Unified Rivals module build
-- UI: responsive PC + touch layout. Gameplay modules are Rivals-specific.
-- Requires an executor providing loadstring/setfenv/getgenv and the APIs used by
-- the supplied modules (for example cloneref, Drawing, hookfunction/hookmetamethod,
-- and file APIs). This is not a standard Roblox LocalScript.
-- Module behavior has not been runtime-tested in a live Roblox client.

local _swiftnoobPriorEnv = (getgenv and getgenv()) or _G
if _swiftnoobPriorEnv.Swiftnoob and type(_swiftnoobPriorEnv.Swiftnoob.Unload) == "function" then pcall(_swiftnoobPriorEnv.Swiftnoob.Unload) end

if getgenv().Evenesce and getgenv().Evenesce.Unload then
	getgenv().Evenesce:Unload()
end

local evenesce = {}
local v2 = cloneref(game:GetService("Players"))
local v3 = cloneref(game:GetService("UserInputService"))
local v4 = cloneref(game:GetService("RunService"))
local v5 = cloneref(game:GetService("HttpService"))
local v6 = cloneref(game:GetService("TweenService"))
local v7 = cloneref(game:GetService("GuiService"))
local v8 = cloneref(game:GetService("MarketplaceService"))
local v9 = cloneref(game:GetService("ContentProvider"))
local v10 = cloneref(game:GetService("Stats"))
local v11 = cloneref(game:GetService("TextService"))
local LocalPlayer = v2.LocalPlayer
local Y = v7:GetGuiInset().Y
local v14 = v3.TouchEnabled
local lib

pcall(function()
	lib = loadstring(game:HttpGetAsync("https://raw.githubusercontent.com/Footagesus/Icons/main/Main-v2.lua"))()
	lib.SetIconsType("lucide")
end)

local function v16(p1)
	if type(p1) == "number" then
		return "rbxassetid://" .. p1
	end

	if type(p1) == "string" then
		if string.match(p1, "^rbxassetid://") then
			return p1
		end

		if string.match(p1, "^%d+$") then
			return "rbxassetid://" .. p1
		end

		if lib then
			local ok, result = pcall(function()
				return lib.GetIcon(p1)
			end)

			if ok and result and result ~= "rbxassetid://0" then
				return result
			end
		end
	end

	return "rbxassetid://0"
end
local function v19(p2)
	if typeof(p2) == "Vector2" then
		return p2
	end

	if type(p2) == "table" then
		return Vector2.new(p2[1] or p2.X or 0, p2[2] or p2.Y or 0)
	end

	return Vector2.new(0, 0)
end
local function v20(p3, p4)
	if not p4 then
		return
	end

	local v21, v22, v23 = v16(p4)

	p3.Image = v21
	p3.ImageRectOffset = v19(v22)
	p3.ImageRectSize = v19(v23)
end
local function v24(p5, p6, p7, p8)
	local ok, result = pcall(function()
		return v11:GetTextBoundsAsync({
			Text = p5,
			Font = p8,
			Size = p6,
			Width = p7
		})
	end)

	if ok and result then
		return result
	end

	return Vector2.new(p7, p6 * 1.2)
end

evenesce.__index = evenesce
evenesce.WindowWidth = 800
evenesce.WindowHeight = 500
evenesce.SidebarWidth = 210
evenesce.Theme = {
	-- Snowfall: frosted navy surfaces with icy blue accents.
	Background = Color3.fromRGB(12, 20, 32),
	Sidebar = Color3.fromRGB(15, 26, 42),
	Section = Color3.fromRGB(19, 34, 53),
	Element = Color3.fromRGB(27, 45, 67),
	ElementAlt = Color3.fromRGB(23, 39, 59),
	Selected = Color3.fromRGB(30, 55, 78),
	Line = Color3.fromRGB(43, 68, 91),
	Text = Color3.fromRGB(239, 248, 255),
	DimText = Color3.fromRGB(145, 170, 194),
	Accent = Color3.fromRGB(126, 211, 255),
	Ripple = Color3.fromRGB(151, 222, 255)
}
evenesce.Presets = {
	Snowfall = {
		Background = Color3.fromRGB(12, 20, 32),
		Sidebar = Color3.fromRGB(15, 26, 42),
		Section = Color3.fromRGB(19, 34, 53),
		Element = Color3.fromRGB(27, 45, 67),
		ElementAlt = Color3.fromRGB(23, 39, 59),
		Selected = Color3.fromRGB(30, 55, 78),
		Line = Color3.fromRGB(43, 68, 91),
		Text = Color3.fromRGB(239, 248, 255),
		DimText = Color3.fromRGB(145, 170, 194),
		Accent = Color3.fromRGB(126, 211, 255),
		Ripple = Color3.fromRGB(151, 222, 255)
	},
	Evenesce = {
		Background = Color3.fromRGB(19, 19, 20),
		Sidebar = Color3.fromRGB(20, 20, 20),
		Section = Color3.fromRGB(23, 23, 26),
		Element = Color3.fromRGB(30, 30, 36),
		ElementAlt = Color3.fromRGB(27, 27, 32),
		Selected = Color3.fromRGB(25, 24, 26),
		Line = Color3.fromRGB(29, 29, 37),
		Text = Color3.fromRGB(255, 255, 255),
		DimText = Color3.fromRGB(84, 86, 101),
		Accent = Color3.fromRGB(134, 134, 255),
		Ripple = Color3.fromRGB(146, 146, 255)
	},
	Crimson = {
		Background = Color3.fromRGB(20, 17, 18),
		Sidebar = Color3.fromRGB(21, 18, 19),
		Section = Color3.fromRGB(26, 22, 24),
		Element = Color3.fromRGB(36, 29, 32),
		ElementAlt = Color3.fromRGB(32, 26, 29),
		Selected = Color3.fromRGB(28, 23, 25),
		Line = Color3.fromRGB(37, 29, 33),
		Text = Color3.fromRGB(255, 245, 247),
		DimText = Color3.fromRGB(120, 92, 100),
		Accent = Color3.fromRGB(245, 93, 97),
		Ripple = Color3.fromRGB(255, 120, 124)
	},
	Ocean = {
		Background = Color3.fromRGB(15, 18, 23),
		Sidebar = Color3.fromRGB(16, 19, 24),
		Section = Color3.fromRGB(19, 24, 31),
		Element = Color3.fromRGB(26, 33, 43),
		ElementAlt = Color3.fromRGB(23, 29, 38),
		Selected = Color3.fromRGB(21, 26, 34),
		Line = Color3.fromRGB(28, 35, 46),
		Text = Color3.fromRGB(235, 242, 255),
		DimText = Color3.fromRGB(92, 106, 128),
		Accent = Color3.fromRGB(64, 156, 255),
		Ripple = Color3.fromRGB(96, 176, 255)
	},
	Emerald = {
		Background = Color3.fromRGB(15, 20, 17),
		Sidebar = Color3.fromRGB(16, 21, 18),
		Section = Color3.fromRGB(19, 26, 22),
		Element = Color3.fromRGB(26, 36, 30),
		ElementAlt = Color3.fromRGB(23, 32, 27),
		Selected = Color3.fromRGB(21, 28, 24),
		Line = Color3.fromRGB(28, 40, 34),
		Text = Color3.fromRGB(236, 248, 242),
		DimText = Color3.fromRGB(94, 118, 105),
		Accent = Color3.fromRGB(60, 220, 140),
		Ripple = Color3.fromRGB(100, 235, 165)
	},
	Gold = {
		Background = Color3.fromRGB(21, 19, 15),
		Sidebar = Color3.fromRGB(22, 20, 16),
		Section = Color3.fromRGB(27, 24, 19),
		Element = Color3.fromRGB(37, 33, 25),
		ElementAlt = Color3.fromRGB(33, 29, 22),
		Selected = Color3.fromRGB(29, 26, 20),
		Line = Color3.fromRGB(43, 38, 29),
		Text = Color3.fromRGB(255, 248, 235),
		DimText = Color3.fromRGB(126, 114, 92),
		Accent = Color3.fromRGB(240, 180, 60),
		Ripple = Color3.fromRGB(250, 200, 95)
	},
	Midnight = {
		Background = Color3.fromRGB(10, 12, 22),
		Sidebar = Color3.fromRGB(14, 17, 31),
		Section = Color3.fromRGB(19, 23, 41),
		Element = Color3.fromRGB(29, 34, 57),
		ElementAlt = Color3.fromRGB(24, 29, 49),
		Selected = Color3.fromRGB(35, 42, 70),
		Line = Color3.fromRGB(45, 53, 82),
		Text = Color3.fromRGB(241, 243, 255),
		DimText = Color3.fromRGB(139, 148, 180),
		Accent = Color3.fromRGB(153, 140, 255),
		Ripple = Color3.fromRGB(177, 166, 255)
	},
	Sakura = {
		Background = Color3.fromRGB(27, 17, 25),
		Sidebar = Color3.fromRGB(34, 21, 31),
		Section = Color3.fromRGB(43, 27, 39),
		Element = Color3.fromRGB(57, 36, 52),
		ElementAlt = Color3.fromRGB(50, 31, 46),
		Selected = Color3.fromRGB(66, 39, 59),
		Line = Color3.fromRGB(77, 48, 69),
		Text = Color3.fromRGB(255, 239, 248),
		DimText = Color3.fromRGB(174, 132, 157),
		Accent = Color3.fromRGB(255, 139, 190),
		Ripple = Color3.fromRGB(255, 169, 207)
	},
	Amethyst = {
		Background = Color3.fromRGB(20, 15, 29),
		Sidebar = Color3.fromRGB(25, 18, 37),
		Section = Color3.fromRGB(32, 23, 47),
		Element = Color3.fromRGB(43, 31, 63),
		ElementAlt = Color3.fromRGB(38, 27, 56),
		Selected = Color3.fromRGB(51, 36, 74),
		Line = Color3.fromRGB(62, 44, 88),
		Text = Color3.fromRGB(247, 240, 255),
		DimText = Color3.fromRGB(155, 132, 180),
		Accent = Color3.fromRGB(190, 130, 255),
		Ripple = Color3.fromRGB(207, 159, 255)
	},
	Cyberpunk = {
		Background = Color3.fromRGB(12, 14, 23),
		Sidebar = Color3.fromRGB(16, 18, 30),
		Section = Color3.fromRGB(22, 24, 39),
		Element = Color3.fromRGB(31, 34, 52),
		ElementAlt = Color3.fromRGB(26, 29, 46),
		Selected = Color3.fromRGB(39, 35, 59),
		Line = Color3.fromRGB(53, 48, 76),
		Text = Color3.fromRGB(240, 250, 255),
		DimText = Color3.fromRGB(135, 153, 176),
		Accent = Color3.fromRGB(0, 235, 210),
		Ripple = Color3.fromRGB(255, 70, 190)
	},
	Rose = {
		Background = Color3.fromRGB(25, 18, 20),
		Sidebar = Color3.fromRGB(31, 22, 25),
		Section = Color3.fromRGB(39, 28, 32),
		Element = Color3.fromRGB(53, 37, 42),
		ElementAlt = Color3.fromRGB(47, 32, 37),
		Selected = Color3.fromRGB(62, 41, 48),
		Line = Color3.fromRGB(75, 49, 57),
		Text = Color3.fromRGB(255, 243, 245),
		DimText = Color3.fromRGB(167, 127, 137),
		Accent = Color3.fromRGB(255, 115, 139),
		Ripple = Color3.fromRGB(255, 151, 169)
	},
	Forest = {
		Background = Color3.fromRGB(13, 21, 17),
		Sidebar = Color3.fromRGB(17, 27, 22),
		Section = Color3.fromRGB(22, 35, 28),
		Element = Color3.fromRGB(31, 47, 37),
		ElementAlt = Color3.fromRGB(27, 41, 33),
		Selected = Color3.fromRGB(36, 55, 42),
		Line = Color3.fromRGB(45, 67, 51),
		Text = Color3.fromRGB(239, 250, 241),
		DimText = Color3.fromRGB(139, 166, 145),
		Accent = Color3.fromRGB(112, 220, 139),
		Ripple = Color3.fromRGB(148, 239, 170)
	}
}
evenesce.PresetList = {
	"Snowfall",
	"Evenesce",
	"Crimson",
	"Ocean",
	"Emerald",
	"Gold",
	"Midnight",
	"Sakura",
	"Amethyst",
	"Cyberpunk",
	"Rose",
	"Forest"
}
evenesce.ThemeKeys = {
	"Background",
	"Sidebar",
	"Section",
	"Element",
	"ElementAlt",
	"Selected",
	"Line",
	"Text",
	"DimText"
}

local function v27()
	local Theme = evenesce.Theme

	Theme.AccentDark = Theme.Accent:Lerp(Color3.new(0, 0, 0), 0.35)
	Theme.CheckColor = Color3.new(0, 0, 0)
end

v27()
evenesce.Flags = {}
evenesce.SetFlags = {}
evenesce.Connections = {}
evenesce.Threads = {}
evenesce.ThemingStuff = {}
evenesce.ThemeMap = {}
evenesce.AccentGradients = {}
evenesce.OpenFrames = {}
evenesce.Windows = {}
evenesce.Notifs = {}
evenesce.TouchButtons = {}
evenesce.TouchShields = {}
evenesce.SearchIndex = {}
evenesce.Keybinds = {}
evenesce.MenuKeybind = Enum.KeyCode.RightControl
evenesce.UserScale = 1.15
evenesce.Silent = false
evenesce.NotifsHidden = false
evenesce.WatermarkHidden = false
evenesce.KeybindsHidden = false
evenesce.KeybindPinned = true
evenesce.SelectedConfig = nil
evenesce.ThemeDirty = false
evenesce.Directory = "Evenesce"
evenesce.ConfigFolder = "Evenesce/Configs"

if isfolder and not isfolder(evenesce.Directory) then
	makefolder(evenesce.Directory)
end

if isfolder and not isfolder(evenesce.ConfigFolder) then
	makefolder(evenesce.ConfigFolder)
end


evenesce.Animation = {
	Time = 0.25,
	Style = Enum.EasingStyle.Quart,
	Direction = Enum.EasingDirection.Out
}
evenesce.Create = function(p9, p10, p11)
	local t1 = {
		Class = p10,
		Instance = Instance.new(p10)
	}

	for k, v in p11, nil, nil do
		if k == "FontFace" then
			t1.Instance.FontFace = evenesce.Font
		elseif k == "Name" then
			t1.Instance.Name = "\0"
		else
			t1.Instance[k] = v
		end
	end

	return setmetatable(t1, evenesce)
end
evenesce.Connect = function(p12, p13, p14)
	local connection

	if type(p13) ~= "string" or not p12.Instance then
		connection = p13:Connect(p14)
	elseif v14 and (p13 == "MouseButton1Down" or p13 == "MouseButton1Click") then
		if p12.Instance:IsA("GuiButton") then
			local n1 = 0

			local function v34(p15)
				local now = os.clock()

				if now - n1 < 0.25 then
					return
				end

				n1 = now
				p14(p15)
			end

			table.insert(evenesce.TouchButtons, {
				Instance = p12.Instance,
				Fire = v34
			})
			connection = p12.Instance.Activated:Connect(function(inputObject)
				v34(inputObject)
			end)
		else
			connection = p12.Instance[p13]:Connect(p14)
		end
	else
		connection = p12.Instance[p13]:Connect(p14)
		table.insert(evenesce.Connections, connection)

		return connection
	end

	table.insert(evenesce.Connections, connection)

	return connection
end
evenesce.Thread = function(p16, p17)
	local thread = coroutine.create(p17)

	coroutine.resume(thread)
	table.insert(evenesce.Threads, thread)

	return thread
end
evenesce.SafeCall = function(p18, p19, ...)
	if type(p19) ~= "function" then
		return
	end

	local ok, result = pcall(p19, ...)

	if not ok then
		warn(result)
	end

	return ok, result
end
evenesce.Round = function(p20, p21, p22)
	local v39 = p22 or 1
	local v40 = math.floor(p21 / v39 + 0.5) * v39

	return tonumber(string.format("%." .. math.max(0, math.ceil(-math.log(v39, 10))) .. "f", v40))
end
evenesce.Tween = function(p23, p24, p25, p26)
	local tween = v6:Create(p26 or p23.Instance, p25 or TweenInfo.new(evenesce.Animation.Time, evenesce.Animation.Style, evenesce.Animation.Direction), p24)

	tween:Play()

	return tween
end
evenesce.GetTweenProperty = function(p27, p28)
	local Instance_ = p28 or p27.Instance

	if Instance_:IsA("Frame") then
		return { "BackgroundTransparency" }
	end

	if Instance_:IsA("TextLabel") or Instance_:IsA("TextButton") then
		return {
			"TextTransparency",
			"BackgroundTransparency"
		}
	end

	if Instance_:IsA("ImageLabel") or Instance_:IsA("ImageButton") then
		return {
			"BackgroundTransparency",
			"ImageTransparency"
		}
	end

	if Instance_:IsA("ScrollingFrame") then
		return { "BackgroundTransparency" }
	end

	if Instance_:IsA("TextBox") then
		return {
			"TextTransparency",
			"BackgroundTransparency"
		}
	end

	if Instance_:IsA("UIStroke") then
		return { "Transparency" }
	end
end
evenesce.RestingValues = setmetatable({}, {
	__mode = "k"
})
evenesce.FadeTokens = setmetatable({}, {
	__mode = "k"
})
evenesce.CaptureResting = function(p29, p30, p31)
	local v43 = evenesce.RestingValues[p30]

	if not v43 then
		v43 = {}
		evenesce.RestingValues[p30] = v43
	end

	if v43[p31] == nil then
		v43[p31] = p30[p31]
	end

	return v43[p31]
end
evenesce.ReleaseResting = function(p32, p33, p34)
	local v44 = evenesce.RestingValues[p33]

	if v44 then
		local v45 = v44[p34]

		v44[p34] = nil

		return v45
	end

	return nil
end
evenesce.StampResting = function(p35, p36, p37, p38)
	local v46 = evenesce.RestingValues[p36]

	if not v46 then
		v46 = {}
		evenesce.RestingValues[p36] = v46
	end

	v46[p37] = p38
end
evenesce.Fade = function(p39, p40, p41, p42)
	local Instance_ = p42 or p39.Instance
	local v48 = evenesce:CaptureResting(Instance_, p40)

	if p41 then
		Instance_[p40] = 1

		return evenesce:Tween({
			[p40] = v48
		}, nil, Instance_)
	end

	return evenesce:Tween({
		[p40] = 1
	}, nil, Instance_)
end
evenesce.FadeDescendants = function(p43, p44, p45)
	local Instance_ = p43.Instance

	evenesce.FadeTokens[Instance_] = (evenesce.FadeTokens[Instance_] or 0) + 1

	local v50 = evenesce.FadeTokens[Instance_]

	if p44 then
		Instance_.Visible = true
	end

	local descendants = Instance_:GetDescendants()

	table.insert(descendants, Instance_)

	for _, v in descendants, nil, nil do
		local tweenProperty = evenesce:GetTweenProperty(v)

		if tweenProperty then
			for _, v12 in tweenProperty, nil, nil do
				evenesce:Fade(v12, p44, v)
			end
		end
	end

	task.delay(evenesce.Animation.Time + 0.03, function()
		if evenesce.FadeTokens[Instance_] == v50 then
			Instance_.Visible = p44

			for _, v in descendants, nil, nil do
				local tweenProperty = evenesce:GetTweenProperty(v)

				if tweenProperty then
					for _, v12 in tweenProperty, nil, nil do
						local v62 = evenesce:ReleaseResting(v, v12)

						if v62 ~= nil then
							v[v12] = v62
						end
					end
				end
			end
		end

		if p45 then
			p45()
		end
	end)
end
evenesce.CancelFade = function(p46)
	local Instance_ = p46.Instance

	evenesce.FadeTokens[Instance_] = (evenesce.FadeTokens[Instance_] or 0) + 1
end
evenesce.ResetFade = function(p47)
	local Instance_ = p47.Instance

	evenesce.FadeTokens[Instance_] = (evenesce.FadeTokens[Instance_] or 0) + 1

	local descendants = Instance_:GetDescendants()

	table.insert(descendants, Instance_)

	for _, v in descendants, nil, nil do
		local tweenProperty = evenesce:GetTweenProperty(v)

		if tweenProperty then
			for _, v12 in tweenProperty, nil, nil do
				local v71 = evenesce:ReleaseResting(v, v12)

				if v71 ~= nil then
					v[v12] = v71
				end
			end
		end
	end
end
evenesce.AddToTheme = function(p48, p49)
	local Instance_ = p48.Instance
	local t2 = {
		Item = Instance_,
		Properties = p49
	}

	for k, v in p49, nil, nil do
		if type(v) == "string" then
			Instance_[k] = evenesce.Theme[v]
		else
			Instance_[k] = v()
		end
	end

	table.insert(evenesce.ThemingStuff, t2)
	evenesce.ThemeMap[Instance_] = t2

	return p48
end
evenesce.ChangeItemTheme = function(p50, p51)
	local Instance_ = p50.Instance

	if not evenesce.ThemeMap[Instance_] then
		return
	end

	evenesce.ThemeMap[Instance_].Properties = p51
end
evenesce.RegisterGradient = function(p52, p53)
	p53.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, evenesce.Theme.Accent),
		ColorSequenceKeypoint.new(1, evenesce.Theme.AccentDark)
	})
	table.insert(evenesce.AccentGradients, p53)
end
evenesce.ApplyThemeInstant = function()
	for _, v in evenesce.ThemingStuff, nil, nil do
		for k, v12 in v.Properties, nil, nil do
			if type(v12) == "string" then
				v.Item[k] = evenesce.Theme[v12]
			elseif type(v12) == "function" then
				v.Item[k] = v12()
			end
		end
	end

	for _, v in evenesce.AccentGradients, nil, nil do
		v.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, evenesce.Theme.Accent),
			ColorSequenceKeypoint.new(1, evenesce.Theme.AccentDark)
		})
	end
end
evenesce.SetAccent = function(p54, p55)
	evenesce.Theme.Accent = p55
	evenesce.Theme.Ripple = p55:Lerp(Color3.new(1, 1, 1), 0.1)
	v27()
	evenesce.ThemeDirty = true
end
evenesce.SetPreset = function(p56, p57)
	local v83 = evenesce.Presets[p57]

	if not v83 then
		return
	end

	for k, v in v83, nil, nil do
		evenesce.Theme[k] = v
	end

	v27()
	evenesce.ThemeDirty = true
end
evenesce.SetThemeColor = function(p58, p59, p60)
	evenesce.Theme[p59] = p60
	v27()
	evenesce.ThemeDirty = true
end
evenesce.OnHover = function(p61, p62, p63)
	evenesce:Connect(p61.Instance.MouseEnter, p62)
	evenesce:Connect(p61.Instance.MouseLeave, p63)
end
evenesce.GetScreenScale = function()
	return evenesce.UIScale and evenesce.UIScale.Instance and evenesce.UIScale.Instance.Scale or 1
end

local function v86(p64)
	local v87 = v3:GetMouseLocation() - Vector2.new(0, Y)

	return v87.X >= p64.AbsolutePosition.X and v87.X <= p64.AbsolutePosition.X + p64.AbsoluteSize.X and v87.Y >= p64.AbsolutePosition.Y and v87.Y <= p64.AbsolutePosition.Y + p64.AbsoluteSize.Y
end

evenesce.IsMouseOverFrame = function(p65)
	return v86(p65.Instance)
end

local function v88()
	for _, v in evenesce.OpenFrames, nil, nil do
		if v.IsOpen and v.Frame and v.Frame.Instance and v86(v.Frame.Instance) then
			return true
		end
	end

	return false
end

evenesce.MakeDraggable = function(p66, p67, p68)
	local v91 = p68 or p67

	v91.Active = true

	local u92 = false
	local Position
	local vector2
	local connection

	local function v96(p69)
		local screenScale = evenesce:GetScreenScale()
		local v98 = (p69.Position - Position) / screenScale
		local v99 = vector2.Y + v98.Y
		local v100 = p67.Parent.AbsoluteSize / screenScale
		local v101 = p67.AbsoluteSize / screenScale
		local AnchorPoint = p67.AnchorPoint
		local minX = v101.X * AnchorPoint.X
		local minY = v101.Y * AnchorPoint.Y
		local maxX = math.max(minX, v100.X - v101.X * (1 - AnchorPoint.X))
		local maxY = math.max(minY, v100.Y - v101.Y * (1 - AnchorPoint.Y))
		local v103 = math.clamp(vector2.X + v98.X, minX, maxX)
		local v104 = math.clamp(v99, minY, maxY)

		evenesce:Tween({
			Position = UDim2.fromOffset(v103, v104)
		}, TweenInfo.new(0.35, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), p67)
	end

	evenesce:Connect(v91.InputBegan, function(p70)
		local v105

		if p70.UserInputType == Enum.UserInputType.MouseButton1 then
			if v88() then
				return
			end

			u92 = true
			Position = p70.Position
			v105 = p67.Parent.AbsoluteSize / evenesce:GetScreenScale()
			vector2 = Vector2.new(p67.Position.X.Scale * v105.X + p67.Position.X.Offset, p67.Position.Y.Scale * v105.Y + p67.Position.Y.Offset)

			if connection then
				return
			end

			connection = p70.Changed:Connect(function()
				if p70.UserInputState == Enum.UserInputState.End then
					u92 = false
					connection:Disconnect()
					connection = nil
				end
			end)
		elseif p70.UserInputType == Enum.UserInputType.Touch then
			if v88() then
				return
			end

			u92 = true
			Position = p70.Position
			v105 = p67.Parent.AbsoluteSize / evenesce:GetScreenScale()
			vector2 = Vector2.new(p67.Position.X.Scale * v105.X + p67.Position.X.Offset, p67.Position.Y.Scale * v105.Y + p67.Position.Y.Offset)

			if connection then
				return
			end

			connection = p70.Changed:Connect(function()
				if p70.UserInputState == Enum.UserInputState.End then
					u92 = false
					connection:Disconnect()
					connection = nil
				end
			end)
		end
	end)
	evenesce:Connect(v3.InputChanged, function(p71)
		if (p71.UserInputType == Enum.UserInputType.MouseMovement or p71.UserInputType == Enum.UserInputType.Touch) and u92 then
			v96(p71)
		end
	end)
end
evenesce.Unload = function()
	for _, v in evenesce.Connections, nil, nil do
		v:Disconnect()
	end

	for _, v in evenesce.Threads, nil, nil do
		pcall(coroutine.close, v)
	end

	if evenesce.Holder then
		evenesce.Holder.Instance:Destroy()
	end

	if evenesce.UnusedHolder then
		evenesce.UnusedHolder.Instance:Destroy()
	end

	getgenv().Evenesce = nil
end

-- Built-in Roblox fonts only: no downloaded TTF files or Assets folder.
evenesce.Font = Font.fromEnum(Enum.Font.GothamSemibold)
evenesce.TitleFont = Font.fromEnum(Enum.Font.GothamBold)
evenesce.Holder = evenesce:Create("ScreenGui", {
	Parent = gethui(),
	Name = "\0",
	ZIndexBehavior = Enum.ZIndexBehavior.Global,
	ResetOnSpawn = false,
	IgnoreGuiInset = true
})
evenesce.UnusedHolder = evenesce:Create("ScreenGui", {
	Parent = gethui(),
	Name = "\0",
	Enabled = false,
	ResetOnSpawn = false
})

local tween = evenesce:Create("Frame", {
	Parent = evenesce.Holder.Instance,
	Name = "\0",
	BackgroundTransparency = 1,
	Position = UDim2.fromOffset(0, 0),
	Size = UDim2.new(0, 1, 0, 1),
	BorderSizePixel = 0
})

task.defer(function()
	Y = -tween.Instance.AbsolutePosition.Y
	tween.Instance:Destroy()
end)
evenesce.UIScale = evenesce:Create("UIScale", {
	Parent = evenesce.Holder.Instance,
	Scale = 1
})
evenesce.DimCount = 0
evenesce.Dim = evenesce:Create("Frame", {
	Parent = evenesce.UnusedHolder.Instance,
	Name = "\0",
	BackgroundColor3 = Color3.new(0, 0, 0),
	BackgroundTransparency = 1,
	Visible = false,
	Size = UDim2.new(1, 0, 1, 0),
	ZIndex = 30,
	BorderSizePixel = 0
})
evenesce:Create("UICorner", {
	Parent = evenesce.Dim.Instance,
	CornerRadius = UDim.new(0, 15)
})
evenesce.SetDim = function(p77, p78)
	evenesce.DimCount = math.max(0, evenesce.DimCount + (p78 and 1 or -1))

	local v116 = evenesce.Windows[1]

	if not v116 then
		return
	end

	if evenesce.DimCount > 0 then
		evenesce:StampResting(evenesce.Dim.Instance, "BackgroundTransparency", 0.65)
		evenesce.Dim.Instance.Parent = v116.Items.MainFrame.Instance
		evenesce.Dim.Instance.Visible = true
		evenesce:Tween({
			BackgroundTransparency = 0.65
		}, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), evenesce.Dim.Instance)
	else
		evenesce:StampResting(evenesce.Dim.Instance, "BackgroundTransparency", 1)
		evenesce:Tween({
			BackgroundTransparency = 1
		}, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), evenesce.Dim.Instance)
		task.delay(0.3, function()
			if evenesce.DimCount == 0 then
				evenesce.Dim.Instance.Visible = false
				evenesce.Dim.Instance.Parent = evenesce.UnusedHolder.Instance
			end
		end)
	end
end

local Position

evenesce:Connect(v3.InputBegan, function(p79)
	if p79.UserInputType == Enum.UserInputType.Touch then
		Position = p79.Position
	end
end)
evenesce:Connect(v3.InputEnded, function(p80)
	if not v14 then
		return
	end

	if p80.UserInputType ~= Enum.UserInputType.Touch then
		return
	end

	if not Position then
		return
	end

	local v118 = p80.Position - Position

	if math.abs(v118.X) > 12 or math.abs(v118.Y) > 12 then
		return
	end

	local Position2 = p80.Position

	local function v120(p81)
		local AbsolutePosition = p81.AbsolutePosition
		local AbsoluteSize = p81.AbsoluteSize

		return Position2.X >= AbsolutePosition.X and Position2.X <= AbsolutePosition.X + AbsoluteSize.X and Position2.Y >= AbsolutePosition.Y and Position2.Y <= AbsolutePosition.Y + AbsoluteSize.Y
	end
	local function v123(p82)
		if not p82:IsDescendantOf(evenesce.Holder.Instance) then
			return false
		end

		local Parent = p82

		while Parent and Parent ~= evenesce.Holder.Instance do
			if Parent:IsA("GuiObject") and not Parent.Visible then
				return false
			end

			Parent = Parent.Parent
		end

		return true
	end

	local n2 = 0

	for k, v in evenesce.TouchShields, nil, nil do
		if k:IsDescendantOf(evenesce.Holder.Instance) and v120(k) then
			n2 = math.max(n2, v)
		end
	end

	local v128

	for _, v in evenesce.TouchButtons, nil, nil do
		local Instance_ = v.Instance

		if Instance_ and v123(Instance_) and v120(Instance_) and n2 <= Instance_.ZIndex then
			if v128 and not (v128.Instance.ZIndex < Instance_.ZIndex) then
				if Instance_.ZIndex ~= v128.Instance.ZIndex then
					continue
				end

				if not (Instance_.AbsoluteSize.X * Instance_.AbsoluteSize.Y < v128.Instance.AbsoluteSize.X * v128.Instance.AbsoluteSize.Y) then
					continue
				end
			end

			v128 = v
		end
	end

	if v128 then
		v128.Fire(p80)
	end
end)

local function v132()
	local UserScale = evenesce.UserScale

	if v14 and workspace.CurrentCamera then
		local ViewportSize = workspace.CurrentCamera.ViewportSize

		UserScale *= math.clamp(math.min(ViewportSize.X * 0.9 / evenesce.WindowWidth, ViewportSize.Y * 0.9 / evenesce.WindowHeight), 0.35, 0.9)
	end

	evenesce.UIScale.Instance.Scale = UserScale

	for _, v in evenesce.Windows, nil, nil do
		if v.Center then
			v:Center()
		end
	end
end

evenesce.CloseAllPopups = function()
	for _, v in evenesce.OpenFrames, nil, nil do
		if v.SetOpen then
			v:SetOpen(false)
		end
	end
end
evenesce.SetUIScale = function(p83, p84)
	evenesce.UserScale = p84
	evenesce:CloseAllPopups()
	v132()
end
v132()
evenesce:Connect(workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"), function()
	task.wait()
	v132()
end)

local function v139(p85, p86)
	evenesce:Create("UICorner", {
		Parent = p85.Instance,
		CornerRadius = p86 and UDim.new(0, p86) or UDim.new(1, 0)
	})
end
local function v140(p87)
	local tween2 = evenesce:Create("Frame", {
		Parent = p87.Parent,
		Name = "\0",
		BackgroundTransparency = p87.Transparency or 0,
		Position = p87.Pos or UDim2.fromOffset(0, 0),
		Size = p87.Size or UDim2.new(0, 0, 0, 0),
		AnchorPoint = p87.Anchor or Vector2.new(0, 0),
		Visible = p87.Visible ~= false,
		ClipsDescendants = p87.Clips or false,
		ZIndex = p87.Z or 1,
		BorderSizePixel = 0,
		BackgroundColor3 = p87.Color and evenesce.Theme[p87.Color] or p87.RawColor or Color3.new(1, 1, 1)
	})

	if p87.Color then
		tween2:AddToTheme({
			BackgroundColor3 = p87.Color
		})
	end

	if p87.Round then
		v139(tween2, p87.Round ~= true and p87.Round or nil)
	end

	return tween2
end
local function v142(p88)
	local v143 = evenesce
	local Create = evenesce.Create

	return Create(v143, "TextLabel", {
		Parent = p88.Parent,
		Name = "\0",
		FontFace = evenesce.Font,
		Text = p88.Text or "",
		TextSize = p88.TextSize or 14,
		BackgroundTransparency = 1,
		Position = p88.Pos or UDim2.fromOffset(0, 0),
		Size = p88.Size,
		TextXAlignment = p88.Align or Enum.TextXAlignment.Left,
		TextYAlignment = p88.YAlign or Enum.TextYAlignment.Center,
		TextWrapped = p88.Wrapped or false,
		TextTruncate = p88.Truncate and Enum.TextTruncate.AtEnd or Enum.TextTruncate.None,
		TextTransparency = p88.Transparency or 0,
		ZIndex = p88.Z or 1,
		BorderSizePixel = 0,
		TextColor3 = evenesce.Theme[p88.Color or "Text"]
	}):AddToTheme({
		TextColor3 = p88.Color or "Text"
	})
end
local function v145(p89)
	local tween2 = evenesce:Create("ImageLabel", {
		Parent = p89.Parent,
		Name = "\0",
		BackgroundTransparency = 1,
		Position = p89.Pos or UDim2.fromOffset(0, 0),
		Size = p89.Size,
		AnchorPoint = p89.Anchor or Vector2.new(0, 0),
		Rotation = p89.Rotation or 0,
		ImageTransparency = p89.Transparency or 0,
		ZIndex = p89.Z or 1,
		BorderSizePixel = 0,
		ImageColor3 = p89.Color and evenesce.Theme[p89.Color] or Color3.new(1, 1, 1)
	})

	if p89.Color then
		tween2:AddToTheme({
			ImageColor3 = p89.Color
		})
	end

	v20(tween2.Instance, p89.Icon)

	return tween2
end
local function v147(p90, p91)
	return evenesce:Create("TextButton", {
		Parent = p90,
		Name = "\0",
		Text = "",
		AutoButtonColor = false,
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 1, 0),
		ZIndex = p91,
		BorderSizePixel = 0
	})
end
local function v148(p92)
	local v149 = evenesce:Create("TextBox", {
		Parent = p92.Parent,
		Name = "\0",
		FontFace = evenesce.Font,
		Text = p92.Text or "",
		PlaceholderText = p92.Placeholder or "",
		TextSize = p92.TextSize or 14,
		ClearTextOnFocus = false,
		BackgroundTransparency = 1,
		Position = p92.Pos,
		Size = p92.Size,
		TextXAlignment = p92.Align or Enum.TextXAlignment.Left,
		ZIndex = p92.Z or 1,
		BorderSizePixel = 0,
		TextColor3 = evenesce.Theme.Text,
		PlaceholderColor3 = evenesce.Theme.DimText
	}):AddToTheme({
		TextColor3 = "Text",
		PlaceholderColor3 = "DimText"
	})

	if v14 then
		v147(p92.Parent, (p92.Z or 1) + 2):Connect("MouseButton1Down", function()
			v149.Instance:CaptureFocus()
		end)
	end

	return v149
end
local function v150(p93)
	local v151 = evenesce
	local Create = evenesce.Create
	local s1 = "ScrollingFrame"

	return Create(v151, s1, {
		Parent = p93.Parent,
		Name = "\0",
		BackgroundTransparency = 1,
		ScrollBarThickness = 0,
		Selectable = false,
		Active = true,
		AutomaticCanvasSize = p93.AutoCanvas and Enum.AutomaticSize.Y or Enum.AutomaticSize.None,
		CanvasSize = UDim2.new(0, 0, 0, 0),
		Position = p93.Pos or UDim2.fromOffset(0, 0),
		Size = p93.Size,
		ZIndex = p93.Z or 1,
		BorderSizePixel = 0
	})
end
local function ripple(p94)
	p94.ClipsDescendants = true

	local screenScale = evenesce:GetScreenScale()
	local AbsolutePosition = p94.AbsolutePosition
	local AbsoluteSize = p94.AbsoluteSize
	local v158 = v3:GetMouseLocation() - Vector2.new(0, Y)
	local v159 = math.clamp((v158.X - AbsolutePosition.X) / screenScale, 0, AbsoluteSize.X / screenScale)
	local v160 = math.clamp((v158.Y - AbsolutePosition.Y) / screenScale, 0, AbsoluteSize.Y / screenScale)
	local tween2 = evenesce:Create("Frame", {
		Parent = p94,
		Name = "\0",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(v159, v160),
		Size = UDim2.fromOffset(0, 0),
		BackgroundColor3 = evenesce.Theme.Ripple,
		BackgroundTransparency = 0.5,
		ZIndex = p94.ZIndex + 1,
		BorderSizePixel = 0
	})

	v139(tween2)

	local v162 = math.max(AbsoluteSize.X, AbsoluteSize.Y) / screenScale * 1.35

	evenesce:Tween({
		Size = UDim2.fromOffset(v162, v162),
		BackgroundTransparency = 1
	}, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), tween2.Instance)
	task.delay(0.5, function()
		tween2.Instance:Destroy()
	end)
end

evenesce.Ripple = ripple

local function v163(p95, p96, p97)
	local v164 = v140({
		Parent = p95,
		Pos = p96,
		Size = UDim2.fromOffset(17, 17),
		Color = "Element",
		Round = 3,
		Clips = true,
		Z = p97
	})
	local v165 = v145({
		Parent = v164.Instance,
		Icon = "10709790644",
		Pos = UDim2.fromOffset(2, 10),
		Size = UDim2.fromOffset(14, 14),
		Transparency = 1,
		Z = p97 + 1
	})

	v165.Instance.ImageColor3 = evenesce.Theme.CheckColor

	local t4

	t4 = {
		Box = v164,
		Check = v165,
		State = nil,
		SetVisual = function(p98, p99, p100)
			local v167 = p99 and true
			local state = v167 or false

			if t4.State == state then
				return
			end

			t4.State = state

			local tweenInfo = p100 and TweenInfo.new(0) or TweenInfo.new(0.22, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)

			evenesce:StampResting(v165.Instance, "ImageTransparency", state and 0 or 1)

			if state then
				v164:ChangeItemTheme({
					BackgroundColor3 = "Accent"
				})
				evenesce:Tween({
					BackgroundColor3 = evenesce.Theme.Accent
				}, tweenInfo, v164.Instance)

				if not p100 then
					v165.Instance.Position = UDim2.fromOffset(2, 10)
				end

				evenesce:Tween({
					ImageTransparency = 0,
					Position = UDim2.fromOffset(2, 2)
				}, tweenInfo, v165.Instance)
			else
				v164:ChangeItemTheme({
					BackgroundColor3 = "Element"
				})
				evenesce:Tween({
					BackgroundColor3 = evenesce.Theme.Element
				}, tweenInfo, v164.Instance)
				evenesce:Tween({
					ImageTransparency = 1,
					Position = UDim2.fromOffset(2, 10)
				}, tweenInfo, v165.Instance)
			end
		end
	}

	return t4
end
local function v170(p101)
	for _, v in evenesce.OpenFrames, nil, nil do
		if v.Host == p101 and v.IsOpen then
			return true
		end
	end

	return false
end
local function v173(p102, p103, p104, p105)
	local t5

	t5 = {
		IsOpen = false,
		Debounce = false,
		Host = nil,
		Frame = p102,
		SetOpen = function(p106, p107)
			if not t5.Debounce then
				if t5.IsOpen ~= p107 then
					t5.IsOpen = p107
					t5.Debounce = true

					if t5.OnState then
						t5.OnState(p107)
					end

					if p107 then
						if t5.OnOpen then
							t5.OnOpen()
						end

						p102.Instance.Parent = evenesce.Holder.Instance
						p102.Instance.Position = p104(-6)
						p102.Instance.Visible = true
						evenesce.TouchShields[p102.Instance] = p103
						t5.DidDim = not t5.NoDim

						if t5.DidDim then
							evenesce:SetDim(true)
						end

						p102:Tween({
							Position = p104(8)
						})

						for _, v in evenesce.OpenFrames, nil, nil do
							if v ~= t5 and v ~= t5.Host and v.Host ~= t5 then
								v:SetOpen(false)
							end
						end

						evenesce.OpenFrames[t5] = t5

						if t5.Host and t5.Host.OnChildState then
							t5.Host.OnChildState()
						end

						p102:FadeDescendants(true, function()
							t5.Debounce = false
						end)
					else
						for _, v in evenesce.OpenFrames, nil, nil do
							if v.Host == t5 then
								v:SetOpen(false)
							end
						end

						evenesce.OpenFrames[t5] = nil

						if t5.Host and t5.Host.OnChildState then
							t5.Host.OnChildState()
						end

						if t5.DidDim then
							evenesce:SetDim(false)
						end

						local Position2 = p102.Instance.Position

						p102:Tween({
							Position = UDim2.fromOffset(Position2.X.Offset, Position2.Y.Offset - 8)
						})
						p102:FadeDescendants(false, function()
							t5.Debounce = false
							evenesce.TouchShields[p102.Instance] = nil
							p102.Instance.Parent = evenesce.UnusedHolder.Instance
						end)
					end

					return
				end
			end
		end
	}
	evenesce:Connect(v3.InputBegan, function(p108)
		if p108.UserInputType == Enum.UserInputType.MouseButton1 or p108.UserInputType == Enum.UserInputType.Touch then
			local v180 = p105 and p105()

			if t5.IsOpen and not p102:IsMouseOverFrame() and not (not not v180 and v86(v180) or v170(t5)) then
				t5:SetOpen(false)
			end
		end
	end)

	return t5
end
local function v181(p109, p110, p111, p112)
	local v182 = p109()
	local screenScale = evenesce:GetScreenScale()
	local v184 = v182.AbsolutePosition.X / screenScale

	if p111 then
		v184 = (v182.AbsolutePosition.X + v182.AbsoluteSize.X) / screenScale - p112
	end

	return UDim2.fromOffset(v184, (v182.AbsolutePosition.Y + v182.AbsoluteSize.Y + Y) / screenScale + (p110 or 0))
end
local function v185(p113, p114)
	local v186 = p113()
	local screenScale = evenesce:GetScreenScale()

	return UDim2.fromOffset((v186.AbsolutePosition.X + v186.AbsoluteSize.X) / screenScale + 6 + (p114 or 0), (v186.AbsolutePosition.Y + Y) / screenScale)
end
local function v188(p115, p116, p117)
	local v189 = p116 or 40
	local items = {
		Frame = v140({
			Parent = evenesce.UnusedHolder.Instance,
			Visible = false,
			Clips = true,
			Size = UDim2.fromOffset(140, 0),
			Color = "Section",
			Round = 6,
			Z = v189
		})
	}

	items.SearchContainer = v140({
		Parent = items.Frame.Instance,
		Visible = false,
		Size = UDim2.new(1, 0, 0, 32),
		Color = "Section",
		Z = v189 + 5
	})
	v145({
		Parent = items.SearchContainer.Instance,
		Icon = "10734943674",
		Pos = UDim2.fromOffset(10, 9),
		Size = UDim2.fromOffset(14, 14),
		Color = "DimText",
		Z = v189 + 6
	})
	items.Search = v148({
		Parent = items.SearchContainer.Instance,
		Placeholder = "Search...",
		Pos = UDim2.fromOffset(30, 0),
		Size = UDim2.new(1, -34, 1, 0),
		Z = v189 + 6
	})
	v140({
		Parent = items.SearchContainer.Instance,
		Pos = UDim2.new(0, 6, 1, -1),
		Size = UDim2.new(1, -12, 0, 1),
		Color = "Line",
		Z = v189 + 6
	})
	items.Scroll = v150({
		Parent = items.Frame.Instance,
		AutoCanvas = true,
		Size = UDim2.new(1, 0, 1, 0),
		Z = v189 + 4
	})
	evenesce:Create("UIListLayout", {
		Parent = items.Scroll.Instance,
		SortOrder = Enum.SortOrder.LayoutOrder,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		Padding = UDim.new(0, 4)
	})
	evenesce:Create("UIPadding", {
		Parent = items.Scroll.Instance,
		PaddingTop = UDim.new(0, 6),
		PaddingBottom = UDim.new(0, 6)
	})

	local v191

	local function v192()
		return v191 and v191.AnchorOverride or p115()
	end

	v191 = v173(items.Frame, v189, p117 or function(p118)
		return v181(v192, p118)
	end, v192)
	v191.Items = items
	v191.Order = {}
	v191.OnPick = function()
	end

	local function v193(p119)
		local v194 = string.lower(p119)

		for _, v in v191.Order, nil, nil do
			v.Row.Instance.Visible = v194 == "" or string.find(string.lower(v.Name), v194, 1, true) ~= nil
		end
	end

	evenesce:Connect(items.Search.Instance:GetPropertyChangedSignal("Text"), function()
		v193(items.Search.Instance.Text)
	end)
	v191.AddRow = function(p120, p121)
		local v197 = v140({
			Parent = items.Scroll.Instance,
			Transparency = 1,
			Size = UDim2.new(1, -8, 0, 30),
			Color = "ElementAlt",
			Round = 4,
			Z = v189 + 1
		})

		v197.Instance.BackgroundTransparency = 1

		local v198 = v145({
			Parent = v197.Instance,
			Icon = "10709790644",
			Pos = UDim2.fromOffset(9, 8),
			Size = UDim2.fromOffset(14, 14),
			Color = "Accent",
			Transparency = 1,
			Z = v189 + 2
		})
		local v199 = v142({
			Parent = v197.Instance,
			Text = p121,
			Pos = UDim2.fromOffset(12, 0),
			Size = UDim2.new(1, -42, 1, 0),
			Color = "DimText",
			Truncate = true,
			Z = v189 + 2
		})
		local v200 = v147(v197.Instance, v189 + 3)
		local t6

		t6 = {
			Name = p121,
			Selected = false,
			Row = v197,
			Set = function(p122, p123, p124)
				t6.Selected = p123

				local tweenInfo = p124 and TweenInfo.new(0) or nil

				evenesce:StampResting(v197.Instance, "BackgroundTransparency", p123 and 0 or 1)
				evenesce:StampResting(v198.Instance, "ImageTransparency", p123 and 0 or 1)
				v199:ChangeItemTheme({
					TextColor3 = p123 and "Text" or "DimText"
				})
				evenesce:Tween({
					BackgroundTransparency = p123 and 0 or 1
				}, tweenInfo, v197.Instance)
				evenesce:Tween({
					ImageTransparency = p123 and 0 or 1
				}, tweenInfo, v198.Instance)
				evenesce:Tween({
					TextColor3 = p123 and evenesce.Theme.Text or evenesce.Theme.DimText,
					Position = p123 and UDim2.fromOffset(30, 0) or UDim2.fromOffset(12, 0)
				}, tweenInfo, v199.Instance)
			end
		}
		v200:OnHover(function()
			if t6.Selected then
				return
			end

			evenesce:Tween({
				TextColor3 = evenesce.Theme.Text
			}, nil, v199.Instance)
		end, function()
			if t6.Selected then
				return
			end

			evenesce:Tween({
				TextColor3 = evenesce.Theme.DimText
			}, nil, v199.Instance)
		end)
		v200:Connect("MouseButton1Down", function()
			v191.OnPick(t6)
		end)
		table.insert(v191.Order, t6)

		return t6
	end
	v191.Clear = function()
		for _, v in v191.Order, nil, nil do
			v.Row.Instance:Destroy()
		end

		v191.Order = {}
	end
	v191.OnOpen = function()
		local v205 = v192()
		local screenScale = evenesce:GetScreenScale()
		local v207 = #v191.Order > 10

		items.Search.Instance.Text = ""
		v193("")

		local FixedWidth = v191.FixedWidth or v205.AbsoluteSize.X / screenScale
		local v209 = math.min(#v191.Order * 34 - 4, 166) + 12

		if v207 then
			items.SearchContainer.Instance.Visible = true
			items.Scroll.Instance.Position = UDim2.fromOffset(0, 32)
			items.Scroll.Instance.Size = UDim2.new(1, 0, 1, -32)
			items.Frame.Instance.Size = UDim2.fromOffset(FixedWidth, v209 + 32)
		else
			items.SearchContainer.Instance.Visible = false
			items.Scroll.Instance.Position = UDim2.fromOffset(0, 0)
			items.Scroll.Instance.Size = UDim2.new(1, 0, 1, 0)
			items.Frame.Instance.Size = UDim2.fromOffset(FixedWidth, v209)
		end
	end

	return v191
end
local function v210(p125, p126)
	local v211 = p126 or 55
	local v212 = v140({
		Parent = evenesce.UnusedHolder.Instance,
		Visible = false,
		Size = UDim2.fromOffset(170, #p125 * 32),
		Color = "Section",
		Round = 6,
		Z = v211
	})
	local v213

	for k, v in p125, nil, nil do
		local v216 = v140({
			Parent = v212.Instance,
			Transparency = 1,
			Pos = UDim2.fromOffset(0, (k - 1) * 32),
			Size = UDim2.new(1, 0, 0, 32),
			Z = v211 + 1
		})

		if k > 1 then
			v140({
				Parent = v212.Instance,
				Pos = UDim2.fromOffset(10, (k - 1) * 32),
				Size = UDim2.new(1, -20, 0, 1),
				Color = "Line",
				Z = v211 + 2
			})
		end

		local v217 = v145({
			Parent = v216.Instance,
			Icon = v.Icon,
			Pos = UDim2.fromOffset(12, 9),
			Size = UDim2.fromOffset(14, 14),
			Color = not v.Red and "Text" or nil,
			Z = v211 + 2
		})
		local v218 = v142({
			Parent = v216.Instance,
			Text = v.Text,
			Pos = UDim2.fromOffset(34, 0),
			Size = UDim2.new(1, -40, 1, 0),
			Color = not v.Red and "Text" or nil,
			Z = v211 + 2
		})

		if v.Red then
			v217.Instance.ImageColor3 = Color3.fromRGB(255, 80, 80)
			v218.Instance.TextColor3 = Color3.fromRGB(255, 80, 80)
		end

		v147(v216.Instance, v211 + 3):Connect("MouseButton1Down", function()
			v213:SetOpen(false)
			evenesce:SafeCall(v.Callback)
		end)
	end

	v213 = v173(v212, v211, function(p127)
		return v185(function()
			return v213.Anchor
		end, p127)
	end, function()
		return v213.Anchor
	end)

	return v213
end
local function v219(p128, p129, p130)
	local v220 = v140({
		Parent = p128,
		Pos = p129,
		Size = UDim2.fromOffset(20, 20),
		Transparency = 0.7,
		Round = true,
		Z = p130
	})
	local v221 = v140({
		Parent = v220.Instance,
		Anchor = Vector2.new(0.5, 0.5),
		Pos = UDim2.new(0.5, 0, 0.5, 0),
		Size = UDim2.fromOffset(12, 12),
		Round = true,
		Z = p130 + 1
	})

	return {
		Halo = v220,
		Core = v221,
		SetColor = function(p131, p132, p133)
			local v222 = p133 or 0

			evenesce:StampResting(v221.Instance, "BackgroundTransparency", v222)
			evenesce:Tween({
				BackgroundColor3 = p132
			}, nil, v220.Instance)
			evenesce:Tween({
				BackgroundColor3 = p132,
				BackgroundTransparency = v222
			}, nil, v221.Instance)
		end
	}
end
local function v223(p134, p135, p136)
	local v224 = p136 or 50
	local n3 = 0
	local n4 = 0
	local n5 = 1
	local t7 = {
		Frame = v140({
			Parent = evenesce.UnusedHolder.Instance,
			Visible = false,
			Size = UDim2.fromOffset(186, 242),
			Color = "Section",
			Round = 8,
			Z = v224
		})
	}

	t7.Preview = v140({
		Parent = t7.Frame.Instance,
		Pos = UDim2.fromOffset(12, 9),
		Size = UDim2.fromOffset(15, 15),
		Round = true,
		Z = v224 + 1
	})
	evenesce:Create("UIStroke", {
		Parent = t7.Preview.Instance,
		Color = Color3.new(0, 0, 0),
		Thickness = 1,
		Transparency = 0.55
	})

	local v229 = v142
	local t8 = {
		Parent = t7.Frame.Instance
	}
	local v231 = p135

	if v231 then
		t8.Text = v231
	else
		t8.Text = "Color"
	end

	t8.TextSize = 13
	t8.Pos = UDim2.fromOffset(34, 6)
	t8.Size = UDim2.new(1, -46, 0, 18)
	t8.Truncate = true
	t8.Z = v224 + 1
	v229(t8)
	t7.SVBox = v140({
		Parent = t7.Frame.Instance,
		Pos = UDim2.fromOffset(12, 34),
		Size = UDim2.fromOffset(140, 140),
		Round = 6,
		Z = v224 + 1
	})
	t7.SVBox.Instance.BackgroundColor3 = Color3.fromHSV(0, 1, 1)
	evenesce:Create("UIGradient", {
		Parent = v140({
			Parent = t7.SVBox.Instance,
			Size = UDim2.new(1, 0, 1, 0),
			Round = 6,
			Z = v224 + 2
		}).Instance,
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0),
			NumberSequenceKeypoint.new(1, 1)
		})
	})
	evenesce:Create("UIGradient", {
		Parent = v140({
			Parent = t7.SVBox.Instance,
			Size = UDim2.new(1, 0, 1, 0),
			RawColor = Color3.new(0, 0, 0),
			Round = 6,
			Z = v224 + 3
		}).Instance,
		Rotation = 90,
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(1, 0)
		})
	})
	t7.SVCursor = v140({
		Parent = t7.SVBox.Instance,
		Anchor = Vector2.new(0.5, 0.5),
		Pos = UDim2.fromOffset(140, 0),
		Size = UDim2.fromOffset(12, 12),
		Round = true,
		Z = v224 + 4
	})
	evenesce:Create("UIStroke", {
		Parent = t7.SVCursor.Instance,
		Color = Color3.new(0, 0, 0),
		Thickness = 1
	})
	t7.HueBar = v140({
		Parent = t7.Frame.Instance,
		Pos = UDim2.fromOffset(160, 34),
		Size = UDim2.fromOffset(14, 140),
		Round = 6,
		Z = v224 + 1
	})
	evenesce:Create("UIGradient", {
		Parent = t7.HueBar.Instance,
		Rotation = 90,
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromHSV(0, 1, 1)),
			ColorSequenceKeypoint.new(0.17, Color3.fromHSV(0.17, 1, 1)),
			ColorSequenceKeypoint.new(0.33, Color3.fromHSV(0.33, 1, 1)),
			ColorSequenceKeypoint.new(0.5, Color3.fromHSV(0.5, 1, 1)),
			ColorSequenceKeypoint.new(0.67, Color3.fromHSV(0.67, 1, 1)),
			ColorSequenceKeypoint.new(0.83, Color3.fromHSV(0.83, 1, 1)),
			ColorSequenceKeypoint.new(1, Color3.fromHSV(1, 1, 1))
		})
	})
	t7.HueCursor = v140({
		Parent = t7.HueBar.Instance,
		Anchor = Vector2.new(0.5, 0.5),
		Pos = UDim2.new(0.5, 0, 0, 0),
		Size = UDim2.fromOffset(10, 10),
		Round = true,
		Z = v224 + 2
	})
	evenesce:Create("UIStroke", {
		Parent = t7.HueCursor.Instance,
		Color = Color3.new(0, 0, 0),
		Thickness = 1
	})
	t7.AlphaBar = v140({
		Parent = t7.Frame.Instance,
		Pos = UDim2.fromOffset(12, 182),
		Size = UDim2.fromOffset(162, 12),
		Round = true,
		Z = v224 + 1
	})

	local tween2 = evenesce:Create("UIGradient", {
		Parent = t7.AlphaBar.Instance,
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0),
			NumberSequenceKeypoint.new(1, 1)
		})
	})

	t7.AlphaCursor = v140({
		Parent = t7.AlphaBar.Instance,
		Anchor = Vector2.new(0.5, 0.5),
		Pos = UDim2.new(0, 5, 0.5, 0),
		Size = UDim2.fromOffset(10, 10),
		Round = true,
		Z = v224 + 2
	})
	evenesce:Create("UIStroke", {
		Parent = t7.AlphaCursor.Instance,
		Color = Color3.new(0, 0, 0),
		Thickness = 1
	})
	t7.HexBox = v140({
		Parent = t7.Frame.Instance,
		Pos = UDim2.fromOffset(12, 204),
		Size = UDim2.fromOffset(162, 28),
		Color = "Element",
		Round = 5,
		Clips = true,
		Z = v224 + 1
	})
	t7.HexInput = v148({
		Parent = t7.HexBox.Instance,
		Text = "#FFFFFF",
		Pos = UDim2.fromOffset(10, 0),
		Size = UDim2.new(1, -34, 1, 0),
		Z = v224 + 2
	})
	v145({
		Parent = t7.HexBox.Instance,
		Icon = "10734919691",
		Pos = UDim2.new(1, -22, 0, 7),
		Size = UDim2.fromOffset(14, 14),
		Color = "DimText",
		Z = v224 + 2
	})

	local v233

	local function v234()
		return v233 and v233.AnchorOverride or p134()
	end

	v233 = v173(t7.Frame, v224, function(p137)
		return v185(v234, p137)
	end, v234)
	v233.Color = Color3.new(1, 1, 1)
	v233.Alpha = 0
	v233.Callback = function()
	end

	local function v235(p138, p139)
		v233.Color = Color3.fromHSV(n3, n4, n5)
		t7.SVBox.Instance.BackgroundColor3 = Color3.fromHSV(n3, 1, 1)
		t7.Preview.Instance.BackgroundColor3 = v233.Color

		local tweenInfo = p139 and TweenInfo.new(0) or TweenInfo.new(0.25, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)

		evenesce:Tween({
			Position = UDim2.fromOffset(n4 * 140, (1 - n5) * 140)
		}, tweenInfo, t7.SVCursor.Instance)
		evenesce:Tween({
			Position = UDim2.new(0.5, 0, 0, n3 * 140)
		}, tweenInfo, t7.HueCursor.Instance)
		evenesce:Tween({
			Position = UDim2.new(0, math.clamp(v233.Alpha * 162, 5, 157), 0.5, 0)
		}, tweenInfo, t7.AlphaCursor.Instance)
		tween2.Instance.Color = ColorSequence.new(v233.Color)
		t7.HexInput.Instance.Text = "#" .. v233.Color:ToHex():upper()

		if not p138 then
			v233.Callback(v233.Color, v233.Alpha)
		end
	end

	v233.Set = function(p140, p141, p142, p143)
		local v237, v238, v239 = p141:ToHSV()

		n3 = v237
		n4 = v238
		n5 = v239
		v233.Alpha = p142 or 0
		v235(p143, true)
	end

	local u240

	local function v241()
		local v242 = v3:GetMouseLocation() - Vector2.new(0, Y)

		if u240 == "SV" then
			local Instance_ = t7.SVBox.Instance

			n4 = math.clamp((v242.X - Instance_.AbsolutePosition.X) / Instance_.AbsoluteSize.X, 0, 1)
			n5 = 1 - math.clamp((v242.Y - Instance_.AbsolutePosition.Y) / Instance_.AbsoluteSize.Y, 0, 1)
		elseif u240 == "Hue" then
			local Instance_ = t7.HueBar.Instance

			n3 = math.clamp((v242.Y - Instance_.AbsolutePosition.Y) / Instance_.AbsoluteSize.Y, 0, 0.999)
		else
			if u240 ~= "Alpha" then
				return
			end

			local Instance_ = t7.AlphaBar.Instance

			v233.Alpha = math.clamp((v242.X - Instance_.AbsolutePosition.X) / Instance_.AbsoluteSize.X, 0, 1)
		end

		v235()
	end
	local function v246(p144, p145)
		evenesce:Connect(p144.InputBegan, function(p146)
			if p146.UserInputType == Enum.UserInputType.MouseButton1 or p146.UserInputType == Enum.UserInputType.Touch then
				u240 = p145
				v241()
			end
		end)
	end

	v246(t7.SVBox.Instance, "SV")
	v246(t7.HueBar.Instance, "Hue")
	v246(t7.AlphaBar.Instance, "Alpha")
	evenesce:Connect(v3.InputChanged, function(p147)
		if u240 and (p147.UserInputType == Enum.UserInputType.MouseMovement or p147.UserInputType == Enum.UserInputType.Touch) then
			v241()
		end
	end)
	evenesce:Connect(v3.InputEnded, function(p148)
		if p148.UserInputType == Enum.UserInputType.MouseButton1 then
			u240 = nil

			return
		elseif p148.UserInputType == Enum.UserInputType.Touch then
			u240 = nil
		end
	end)
	evenesce:Connect(t7.HexInput.Instance.FocusLost, function()
		local v247 = string.gsub(t7.HexInput.Instance.Text, "#", "")
		local ok3, result3 = pcall(Color3.fromHex, v247)

		if ok3 then
			v233:Set(result3, v233.Alpha)
			v233.Callback(v233.Color, v233.Alpha)
		else
			v235(true, true)
		end
	end)
	v235(true, true)

	return v233
end

evenesce.GetConfig = function(p149, p150)
	local t9 = {}

	for k, v in evenesce.Flags, nil, nil do
		if typeof(v) == "Color3" then
			t9[k] = {
				__color = v:ToHex()
			}
		else
			t9[k] = v
		end
	end

	local t10 = {}

	for _, v in evenesce.ThemeKeys, nil, nil do
		t10[v] = evenesce.Theme[v]:ToHex()
	end

	t10.Accent = evenesce.Theme.Accent:ToHex()
	t9.__theme = t10
	t9.__created = p150 or os.date("%d.%m.%Y")

	return v5:JSONEncode(t9)
end
evenesce.LoadConfig = function(p151, p152)
	local data = v5:JSONDecode(p152)

	evenesce.Silent = true

	for k, v in data, nil, nil do
		local v259 = evenesce.SetFlags[k]

		if v259 then
			if type(v) == "table" and v.__color then
				v259(Color3.fromHex(v.__color), v.__alpha)
			else
				v259(v)
			end
		end
	end

	if type(data.__theme) == "table" then
		for k, v in data.__theme, nil, nil do
			local ok3, result3 = pcall(Color3.fromHex, v)

			if ok3 then
				evenesce.Theme[k] = result3
			end
		end

		v27()
		evenesce.ThemeDirty = true
	end

	evenesce.Silent = false
end
evenesce.Notification = function(p153, p154)
	if evenesce.Silent or evenesce.NotifsHidden then
		return
	end

	local v264 = p154 or {}
	local Name = v264.Name or v264.Title or "Message"
	local Description = v264.Description or v264.Content or ""
	local Duration = v264.Duration or 5
	local vector2 = Description ~= "" and v24(Description, 14, 302, evenesce.Font) or Vector2.new(0, 0)
	local v269 = 38 + (Description ~= "" and vector2.Y + 6 or 0) + 20
	local v270 = v140({
		Parent = evenesce.Holder.Instance,
		Anchor = Vector2.new(1, 0),
		Pos = UDim2.new(1, 360, 0, 15),
		Size = UDim2.fromOffset(330, v269),
		Color = "Background",
		Round = 10,
		Z = 80
	})

	v145({
		Parent = v270.Instance,
		Icon = v264.Icon or "message-square",
		Pos = UDim2.fromOffset(14, 11),
		Size = UDim2.fromOffset(18, 18),
		Color = "Accent",
		Z = 81
	})
	v142({
		Parent = v270.Instance,
		Text = Name,
		TextSize = 16,
		Pos = UDim2.fromOffset(42, 10),
		Size = UDim2.new(1, -70, 0, 20),
		Z = 81
	})

	local v271 = evenesce:Create("ImageButton", {
		Parent = v270.Instance,
		Name = "\0",
		AutoButtonColor = false,
		ImageColor3 = evenesce.Theme.DimText,
		BackgroundTransparency = 1,
		Position = UDim2.new(1, -26, 0, 12),
		Size = UDim2.fromOffset(14, 14),
		ZIndex = 82,
		BorderSizePixel = 0
	}):AddToTheme({
		ImageColor3 = "DimText"
	})

	v20(v271.Instance, "10747384394")

	if Description ~= "" then
		v142({
			Parent = v270.Instance,
			Text = Description,
			Wrapped = true,
			Pos = UDim2.fromOffset(14, 36),
			Size = UDim2.new(1, -28, 0, vector2.Y),
			Color = "DimText",
			YAlign = Enum.TextYAlignment.Top,
			Z = 81
		})
	end

	local v272 = v140({
		Parent = v140({
			Parent = v270.Instance,
			Pos = UDim2.new(0, 14, 1, -13),
			Size = UDim2.new(1, -28, 0, 6),
			Color = "Element",
			Round = true,
			Z = 81
		}).Instance,
		Size = UDim2.new(1, 0, 1, 0),
		Round = true,
		Z = 82
	})

	evenesce:RegisterGradient(evenesce:Create("UIGradient", {
		Parent = v272.Instance
	}).Instance)

	local t11 = {
		Card = v270,
		Dead = false,
		Height = v269
	}

	table.insert(evenesce.Notifs, t11)

	local function v274()
		local n6 = 15

		for _, v in evenesce.Notifs, nil, nil do
			if not v.Dead then
				evenesce:Tween({
					Position = UDim2.new(1, -15, 0, n6)
				}, TweenInfo.new(0.3, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), v.Card.Instance)
				n6 += v.Height + 10
			end
		end
	end

	local n7 = 15

	for _, v in evenesce.Notifs, nil, nil do
		if v ~= t11 and not v.Dead then
			n7 += v.Height + 10
		end
	end

	v270.Instance.Position = UDim2.new(1, 360, 0, n7)
	v270:Tween({
		Position = UDim2.new(1, -15, 0, n7)
	}, TweenInfo.new(0.45, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out))

	local function v281()
		if t11.Dead then
			return
		end

		t11.Dead = true
		evenesce:Tween({
			Position = UDim2.new(1, -15, 0, v270.Instance.Position.Y.Offset - 14)
		}, TweenInfo.new(0.25, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), v270.Instance)
		v270:FadeDescendants(false)
		task.delay(0.3, function()
			local v282 = table.find(evenesce.Notifs, t11)

			if v282 then
				table.remove(evenesce.Notifs, v282)
			end

			v270.Instance:Destroy()
			v274()
		end)
	end

	v271:Connect("MouseButton1Down", v281)
	evenesce:Tween({
		Size = UDim2.new(0, 0, 1, 0)
	}, TweenInfo.new(Duration, Enum.EasingStyle.Linear, Enum.EasingDirection.Out), v272.Instance)
	task.delay(Duration, v281)
end

local function v283(p155, p156, p157, p158)
	p155.Width = p157
	p155.Frame = p156
	p155.Rows = {}
	p155.Dividers = {}
	p155.NextY = 0
	p155.RowCount = 0
	p155.PrevNoDivider = false
	p155.AddRow = function(p159, p160, p161)
		local ZIndex = p156.Instance.ZIndex

		if p155.RowCount > 0 and not p155.PrevNoDivider then
			local v285 = v140({
				Parent = p156.Instance,
				Pos = UDim2.fromOffset(15, p155.NextY),
				Size = UDim2.fromOffset(p157 - 30, 1),
				Color = "Line",
				Z = ZIndex + 2
			})

			table.insert(p155.Dividers, v285)
		end

		local v286 = v140({
			Parent = p156.Instance,
			Transparency = 1,
			Pos = UDim2.fromOffset(0, p155.NextY),
			Size = UDim2.new(1, 0, 0, p160),
			Z = ZIndex + 1
		})

		table.insert(p155.Rows, {
			Object = v286,
			Y = p155.NextY
		})
		p155.NextY += p160
		p155.RowCount += 1
		p155.PrevNoDivider = p161 or false
		p158(p155.NextY)

		return v286
	end
end
local function v287(p162, p163, p164, p165)
	if not p162.NoSearch and p162.SubSection then
		table.insert(evenesce.SearchIndex, {
			Name = p164,
			SectionName = p162.NameText,
			SubSection = p162.SubSection,
			Kind = p163,
			Ref = p165
		})

		return
	end
end
local function v288(p166, p167, p168, p169)
	local v289 = p169 or 27
	local ZIndex = p167.Instance.ZIndex
	local v291 = evenesce:Create("ImageButton", {
		Parent = p167.Instance,
		Name = "\0",
		AutoButtonColor = false,
		ImageColor3 = evenesce.Theme.DimText,
		Rotation = 270,
		BackgroundTransparency = 1,
		Position = UDim2.new(1, -v289, 0, p168),
		Size = UDim2.fromOffset(13, 9),
		ZIndex = ZIndex + 5,
		BorderSizePixel = 0
	}):AddToTheme({
		ImageColor3 = "DimText"
	})

	v20(v291.Instance, "115907894584787")

	local v292 = math.max(45, ZIndex + 16)
	local v293 = v140({
		Parent = evenesce.UnusedHolder.Instance,
		Visible = false,
		Size = UDim2.fromOffset(240, 20),
		Color = "Section",
		Round = 10,
		Z = v292
	})
	local v294 = v173(v293, v292, function(p170)
		return v185(function()
			return v291.Instance
		end, p170)
	end, function()
		return v291.Instance
	end)

	v294.Host = p166.HostPopup
	v294.OnState = function(p171)
		evenesce:Tween({
			Rotation = p171 and 90 or 270
		}, nil, v291.Instance)
	end
	v291:Connect("MouseButton1Down", function()
		v294:SetOpen(not v294.IsOpen)
	end)

	local obj = setmetatable({
		SubSection = nil,
		NameText = p166.NameText,
		HostPopup = v294,
		NoSearch = true
	}, evenesce)

	v283(obj, v293, 240, function(p172)
		v293.Instance.Size = UDim2.fromOffset(240, math.max(p172, 20))
	end)
	obj.Popup = v294

	return obj
end

local u296

local function v297()
	if u296 then
		return u296
	end

	local keybindListObj = {
		Rows = {}
	}
	local v299 = v140({
		Parent = evenesce.Holder.Instance,
		Visible = false,
		Pos = UDim2.new(0, 15, 0.4, 0),
		Size = UDim2.fromOffset(360, 90),
		Color = "Background",
		Round = 10,
		Z = 20
	})

	evenesce:Create("UIStroke", {
		Parent = v299.Instance,
		Color = evenesce.Theme.Line,
		Thickness = 1
	}):AddToTheme({
		Color = "Line"
	})
	v145({
		Parent = v299.Instance,
		Icon = "10723433811",
		Pos = UDim2.fromOffset(13, 13),
		Size = UDim2.fromOffset(18, 18),
		Color = "Accent",
		Z = 21
	})
	v142({
		Parent = v299.Instance,
		Text = "Keybind list",
		TextSize = 16,
		Pos = UDim2.fromOffset(39, 11),
		Size = UDim2.fromOffset(220, 22),
		Align = Enum.TextXAlignment.Left,
		Z = 21
	})

	local v300 = evenesce:Create("ImageButton", {
		Parent = v299.Instance,
		Name = "\0",
		AutoButtonColor = false,
		ImageColor3 = evenesce.Theme.Text,
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(330, 13),
		Size = UDim2.fromOffset(18, 18),
		ZIndex = 21,
		BorderSizePixel = 0
	}):AddToTheme({
		ImageColor3 = "Text"
	})

	v20(v300.Instance, "125910158111031")
	v140({
		Parent = v299.Instance,
		Pos = UDim2.fromOffset(10, 44),
		Size = UDim2.fromOffset(340, 1),
		Color = "Line",
		Z = 21
	})
	v142({
		Parent = v299.Instance,
		Text = "Function",
		Pos = UDim2.fromOffset(10, 52),
		Size = UDim2.fromOffset(100, 24),
		Align = Enum.TextXAlignment.Left,
		Color = "DimText",
		Z = 21
	})
	v142({
		Parent = v299.Instance,
		Text = "Hotkey",
		Pos = UDim2.fromOffset(115, 52),
		Size = UDim2.fromOffset(90, 24),
		Align = Enum.TextXAlignment.Center,
		Color = "DimText",
		Z = 21
	})
	v142({
		Parent = v299.Instance,
		Text = "Status",
		Pos = UDim2.fromOffset(250, 52),
		Size = UDim2.fromOffset(65, 24),
		Align = Enum.TextXAlignment.Center,
		Color = "DimText",
		Z = 21
	})
	keybindListObj.Frame = v299

	local function v301()
		if v14 then
			return false
		end

		if evenesce.KeybindsHidden then
			return false
		end

		if not evenesce.KeybindPinned then
			local v302 = evenesce.Windows[1]

			if v302 and not v302.IsOpen then
				return false
			end
		end

		return true
	end

	keybindListObj.Reflow = function(p173, p174)
		local n8 = 80
		local v304 = false

		for _, v in keybindListObj.Rows, nil, nil do
			if v.ShouldShow then
				v304 = true
				v.Frame.Instance.Visible = true
				evenesce:Tween({
					Position = UDim2.fromOffset(0, n8)
				}, p174 and TweenInfo.new(0) or TweenInfo.new(0.25, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), v.Frame.Instance)
				n8 += 34
			end
		end

		local v307 = n8 + 2
		local v308 = v304 and v301()

		if p174 then
			v299.Instance.Size = UDim2.fromOffset(360, v307)
			v299.Instance.Visible = v308
		else
			if v308 then
				v299.Instance.Visible = true
			end

			evenesce:Tween({
				Size = UDim2.fromOffset(360, v307)
			}, TweenInfo.new(0.25, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), v299.Instance)

			if not v308 then
				task.delay(0.28, function()
					v299.Instance.Visible = v304 and v301()
				end)
			end
		end
	end
	keybindListObj.ApplyState = function()
		if v301() then
			keybindListObj:Reflow()

			if v299.Instance.Visible then
				v299:FadeDescendants(true)
			end
		else
			v299:FadeDescendants(false)
		end
	end

	local function v309(p175)
		local tweenInfo = p175 and TweenInfo.new(0) or TweenInfo.new(0.2, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)

		if evenesce.KeybindPinned then
			v300:ChangeItemTheme({
				ImageColor3 = "Text"
			})
			evenesce:Tween({
				ImageColor3 = evenesce.Theme.Text
			}, tweenInfo, v300.Instance)
		else
			v300:ChangeItemTheme({
				ImageColor3 = "DimText"
			})
			evenesce:Tween({
				ImageColor3 = evenesce.Theme.DimText
			}, tweenInfo, v300.Instance)
		end
	end

	v309(true)
	v300:Connect("MouseButton1Down", function()
		evenesce.KeybindPinned = not evenesce.KeybindPinned
		v309()

		local v311 = evenesce.Windows[1]

		if v311 and not v311.IsOpen then
			keybindListObj:ApplyState()
		end
	end)
	keybindListObj.AddRow = function(p176, p177)
		local t12 = {
			ShouldShow = false,
			Frame = v140({
				Parent = v299.Instance,
				Visible = false,
				Pos = UDim2.fromOffset(0, 80),
				Size = UDim2.new(1, 0, 0, 30),
				Color = "ElementAlt",
				Z = 21
			})
		}

		t12.Frame.Instance.BackgroundTransparency = 1
		evenesce:StampResting(t12.Frame.Instance, "BackgroundTransparency", 1)
		t12.NameLabel = v142({
			Parent = t12.Frame.Instance,
			Text = "",
			Pos = UDim2.fromOffset(10, 0),
			Size = UDim2.fromOffset(100, 30),
			Align = Enum.TextXAlignment.Left,
			Truncate = true,
			Z = 22
		})
		t12.KeyLabel = v142({
			Parent = t12.Frame.Instance,
			Text = "",
			Pos = UDim2.fromOffset(115, 0),
			Size = UDim2.fromOffset(90, 30),
			Align = Enum.TextXAlignment.Center,
			Truncate = true,
			Z = 22
		})
		t12.ModeLabel = v142({
			Parent = t12.Frame.Instance,
			Text = "",
			Pos = UDim2.fromOffset(250, 0),
			Size = UDim2.fromOffset(65, 30),
			Align = Enum.TextXAlignment.Center,
			Truncate = true,
			Z = 22
		})

		local v313 = evenesce:Create("TextButton", {
			Parent = t12.Frame.Instance,
			Name = "\0",
			FontFace = evenesce.Font,
			TextColor3 = evenesce.Theme.Text,
			Text = "...",
			TextSize = 24,
			AutoButtonColor = false,
			BackgroundTransparency = 1,
			Position = UDim2.new(1, -44, 0, -6),
			Size = UDim2.fromOffset(42, 34),
			ZIndex = 23,
			BorderSizePixel = 0
		}):AddToTheme({
			TextColor3 = "Text"
		})

		v313:Connect("MouseButton1Down", function()
			p177:OpenEditor(v313.Instance, true)
		end)
		t12.Update = function()
			t12.NameLabel.Instance.Text = p177.Name
			t12.KeyLabel.Instance.Text = p177:KeyName()
			t12.ModeLabel.Instance.Text = p177.Mode

			local v314 = p177.Toggle and p177.Toggle.Value and 0 or 1

			evenesce:StampResting(t12.Frame.Instance, "BackgroundTransparency", v314)
			evenesce:Tween({
				BackgroundTransparency = v314
			}, nil, t12.Frame.Instance)
		end
		t12.SetVisible = function(p178, p179)
			if t12.ShouldShow == p179 then
				return
			end

			t12.ShouldShow = p179

			if p179 then
				t12.Frame.Instance.Visible = true
				t12.Frame:FadeDescendants(true)
				keybindListObj:Reflow()
			else
				t12.Frame:FadeDescendants(false)
				keybindListObj:Reflow()
			end
		end
		table.insert(keybindListObj.Rows, t12)
		keybindListObj:Reflow(true)

		return t12
	end
	evenesce:MakeDraggable(v299.Instance)
	u296 = keybindListObj
	evenesce.KeybindListObj = keybindListObj

	return keybindListObj
end
local function v315(p180, p181, p182, p183, p184)
	local v316 = p183 or {}
	local ZIndex = p182.Instance.ZIndex
	local v318 = evenesce:Create("ImageButton", {
		Parent = p182.Instance,
		Name = "\0",
		AutoButtonColor = false,
		ImageColor3 = evenesce.Theme.DimText,
		BackgroundTransparency = 1,
		Position = UDim2.new(1, -p184 - 2, 0, 11),
		Size = UDim2.fromOffset(15, 15),
		ZIndex = ZIndex + 5,
		BorderSizePixel = 0
	}):AddToTheme({
		ImageColor3 = "DimText"
	})

	v20(v318.Instance, "10734950309")

	local t13 = {
		Name = v316.Name or p181.Name or "Keybind",
		Key = nil,
		Mode = "Toggle",
		ShowInBinds = v316.ShowInBinds ~= false,
		Listening = false,
		ListenStamp = 0,
		Toggle = p181,
		FromList = false,
		AnchorInstance = v318.Instance
	}
	local v320 = v140({
		Parent = evenesce.UnusedHolder.Instance,
		Visible = false,
		Size = UDim2.fromOffset(200, 160),
		Color = "Section",
		Round = 10,
		Z = 70
	})
	local v321 = v140({
		Parent = v320.Instance,
		Pos = UDim2.fromOffset(10, 10),
		Size = UDim2.fromOffset(180, 32),
		Color = "Element",
		Round = 6,
		Clips = true,
		Z = 71
	})

	v145({
		Parent = v321.Instance,
		Icon = "circle-plus",
		Pos = UDim2.fromOffset(10, 9),
		Size = UDim2.fromOffset(14, 14),
		Color = "Text",
		Z = 72
	})

	local v322 = v142({
		Parent = v321.Instance,
		Text = "None",
		Pos = UDim2.fromOffset(32, 0),
		Size = UDim2.new(1, -40, 1, 0),
		Truncate = true,
		Z = 72
	})
	local v323 = v147(v321.Instance, 73)
	local v324 = v140({
		Parent = v320.Instance,
		Pos = UDim2.fromOffset(10, 50),
		Size = UDim2.fromOffset(180, 28),
		Color = "Element",
		Round = 6,
		Z = 71
	})
	local v325 = v140({
		Parent = v324.Instance,
		Pos = UDim2.fromOffset(2, 2),
		Size = UDim2.fromOffset(86, 24),
		Color = "Accent",
		Round = 5,
		Z = 72
	})
	local v326 = v142({
		Parent = v324.Instance,
		Text = "Toggle",
		Pos = UDim2.fromOffset(0, 0),
		Size = UDim2.fromOffset(90, 28),
		Align = Enum.TextXAlignment.Center,
		Z = 73
	})
	local v327 = v142({
		Parent = v324.Instance,
		Text = "Hold",
		Pos = UDim2.fromOffset(90, 0),
		Size = UDim2.fromOffset(90, 28),
		Align = Enum.TextXAlignment.Center,
		Z = 73
	})
	local tween2 = evenesce:Create("TextButton", {
		Parent = v324.Instance,
		Name = "\0",
		Text = "",
		AutoButtonColor = false,
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(0, 0),
		Size = UDim2.fromOffset(90, 28),
		ZIndex = 74,
		BorderSizePixel = 0
	})
	local tween3 = evenesce:Create("TextButton", {
		Parent = v324.Instance,
		Name = "\0",
		Text = "",
		AutoButtonColor = false,
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(90, 0),
		Size = UDim2.fromOffset(90, 28),
		ZIndex = 74,
		BorderSizePixel = 0
	})

	v140({
		Parent = v320.Instance,
		Pos = UDim2.fromOffset(10, 86),
		Size = UDim2.fromOffset(180, 1),
		Color = "Line",
		Z = 71
	})

	local v330 = v140({
		Parent = v320.Instance,
		Transparency = 1,
		Pos = UDim2.fromOffset(10, 92),
		Size = UDim2.fromOffset(180, 28),
		Z = 71
	})
	local v331 = v142({
		Parent = v330.Instance,
		Text = "Value",
		Pos = UDim2.fromOffset(2, 0),
		Size = UDim2.fromOffset(120, 28),
		Color = "DimText",
		Z = 72
	})
	local v332 = v163(v330.Instance, UDim2.fromOffset(161, 5), 72)
	local v333 = v147(v330.Instance, 73)
	local v334 = v140({
		Parent = v320.Instance,
		Transparency = 1,
		Pos = UDim2.fromOffset(10, 124),
		Size = UDim2.fromOffset(180, 28),
		Z = 71
	})
	local v335 = v142({
		Parent = v334.Instance,
		Text = "Show in binds",
		Pos = UDim2.fromOffset(2, 0),
		Size = UDim2.fromOffset(140, 28),
		Color = "DimText",
		Z = 72
	})
	local v336 = v163(v334.Instance, UDim2.fromOffset(161, 5), 72)
	local v337 = v147(v334.Instance, 73)
	local v338 = v173(v320, 70, function(p185)
		return v185(function()
			return t13.AnchorInstance
		end, p185)
	end, function()
		return t13.AnchorInstance
	end)

	v338.Host = p180.HostPopup
	t13.KeyName = function()
		if not t13.Key then
			return "None"
		end

		if t13.Key.EnumType == Enum.UserInputType then
			return string.gsub(t13.Key.Name, "MouseButton", "Mouse")
		end

		return t13.Key.Name
	end

	local v339 = v297():AddRow(t13)

	local function v340()
		if v316.Flag then
			evenesce.Flags[v316.Flag] = {
				Key = t13.Key and t13.Key.Name or "None",
				KeyType = t13.Key and tostring(t13.Key.EnumType) or "None",
				Mode = t13.Mode,
				Binds = t13.ShowInBinds
			}
		end
	end
	local function v341(p186, p187, p188)
		if p187 then
			p186:ChangeItemTheme({
				TextColor3 = function()
					return Color3.new(0, 0, 0)
				end
			})
			evenesce:Tween({
				TextColor3 = Color3.new(0, 0, 0)
			}, p188, p186.Instance)
		else
			p186:ChangeItemTheme({
				TextColor3 = "Text"
			})
			evenesce:Tween({
				TextColor3 = evenesce.Theme.Text
			}, p188, p186.Instance)
		end
	end

	local u342

	local function v343(p189)
		local v344 = t13.Mode == "Toggle"

		if u342 == v344 then
			return
		end

		u342 = v344

		local tweenInfo = p189 and TweenInfo.new(0)

		tweenInfo = tweenInfo or nil
		evenesce:Tween({
			Position = UDim2.fromOffset(v344 and 2 or 92, 2)
		}, tweenInfo, v325.Instance)
		v341(v326, v344, tweenInfo)
		v341(v327, not v344, tweenInfo)
	end
	local function sync(p190, p191)
		v322.Instance.Text = t13.Listening and "..." or t13:KeyName()
		v343(p191)
		v332:SetVisual(p181.Value, p191)
		v331:ChangeItemTheme({
			TextColor3 = p181.Value and "Text" or "DimText"
		})
		evenesce:Tween({
			TextColor3 = p181.Value and evenesce.Theme.Text or evenesce.Theme.DimText
		}, p191 and TweenInfo.new(0) or nil, v331.Instance)
		v336:SetVisual(t13.ShowInBinds, p191)
		v335:ChangeItemTheme({
			TextColor3 = t13.ShowInBinds and "Text" or "DimText"
		})
		evenesce:Tween({
			TextColor3 = t13.ShowInBinds and evenesce.Theme.Text or evenesce.Theme.DimText
		}, p191 and TweenInfo.new(0) or nil, v335.Instance)
		v339:Update()
	end

	t13.Sync = sync
	t13.SetKey = function(p192, p193)
		t13.Key = p193
		v340()
		t13:Sync(true)
	end
	t13.SetMode = function(p194, p195)
		t13.Mode = p195
		v340()
		t13:Sync()
	end
	t13.OpenEditor = function(p196, p197, p198)
		t13.AnchorInstance = p197 or v318.Instance
		t13.FromList = p198 or false
		v338.NoDim = t13.FromList
		v338:SetOpen(true)
	end
	v318:Connect("MouseButton1Down", function()
		if v338.IsOpen then
			v338:SetOpen(false)

			return
		end

		t13.AnchorInstance = v318.Instance
		t13.FromList = false
		v338.NoDim = false
		v338:SetOpen(true)
	end)
	v323:Connect("MouseButton1Down", function()
		t13.Listening = true
		t13.ListenStamp = os.clock()
		v322.Instance.Text = "..."
	end)
	tween2:Connect("MouseButton1Down", function()
		t13:SetMode("Toggle")
	end)
	tween3:Connect("MouseButton1Down", function()
		t13:SetMode("Hold")
	end)
	v333:Connect("MouseButton1Down", function()
		p181:Set(not p181.Value)
	end)
	v337:Connect("MouseButton1Down", function()
		t13.ShowInBinds = not t13.ShowInBinds
		v340()
		t13:Sync()
		v339:SetVisible(t13.ShowInBinds)
	end)
	evenesce:Connect(v3.InputBegan, function(p199, p200)
		if t13.Listening then
			if os.clock() - t13.ListenStamp < 0.1 then
				return
			end

			t13.Listening = false

			if p199.UserInputType ~= Enum.UserInputType.Keyboard then
				if p199.UserInputType == Enum.UserInputType.MouseButton2 or p199.UserInputType == Enum.UserInputType.MouseButton3 then
					t13:SetKey(p199.UserInputType)
				else
					t13:Sync(true)
				end
			elseif p199.KeyCode == Enum.KeyCode.Escape or p199.KeyCode == Enum.KeyCode.Backspace then
				t13:SetKey(nil)
			else
				t13:SetKey(p199.KeyCode)
			end

			return
		end

		if p200 then
			return
		end

		if not t13.Key then
			return
		end

		if v3:GetFocusedTextBox() then
			return
		end

		if (t13.Key.EnumType ~= Enum.KeyCode or p199.KeyCode ~= t13.Key) and (t13.Key.EnumType ~= Enum.UserInputType or p199.UserInputType ~= t13.Key) then
			return
		end

		if t13.Mode == "Toggle" then
			p181:Set(not p181.Value)
		else
			p181:Set(true)
		end
	end)
	evenesce:Connect(v3.InputEnded, function(p201)
		if not t13.Key or t13.Mode ~= "Hold" then
			return
		end

		if t13.Key.EnumType == Enum.KeyCode and p201.KeyCode == t13.Key or t13.Key.EnumType == Enum.UserInputType and p201.UserInputType == t13.Key then
			p181:Set(false)
		end
	end)

	local Set = p181.Set

	p181.Set = function(p202, p203, p204)
		Set(p202, p203, p204)
		t13:Sync(p204)
	end

	if v316.Flag then
		evenesce.SetFlags[v316.Flag] = function(p205)
			if type(p205) ~= "table" then
				return
			end

			local u348

			if p205.KeyType == "KeyCode" then
				pcall(function()
					u348 = Enum.KeyCode[p205.Key]
				end)
			elseif p205.KeyType == "UserInputType" then
				pcall(function()
					u348 = Enum.UserInputType[p205.Key]
				end)
			end

			t13.Key = u348
			t13.Mode = p205.Mode or "Toggle"

			if p205.Binds ~= nil then
				t13.ShowInBinds = p205.Binds
				v339:SetVisible(t13.ShowInBinds)
			end

			v340()
			t13:Sync(true)
		end
	end

	if v316.Default then
		t13.Key = v316.Default
	end

	if v316.Mode then
		t13.Mode = v316.Mode
	end

	v339:SetVisible(t13.ShowInBinds)
	v340()
	t13:Sync(true)
	table.insert(evenesce.Keybinds, t13)

	return t13
end

evenesce.Toggle = function(p206, p207)
	local v349 = p207 or {}
	local v350 = p206:AddRow(37, v349.NoDivider)
	local ZIndex = v350.Instance.ZIndex
	local v352 = v163(v350.Instance, UDim2.fromOffset(15, 10), ZIndex + 1)
	local v353 = v142({
		Parent = v350.Instance,
		Text = v349.Name or "Toggle",
		Pos = UDim2.fromOffset(41, 0),
		Size = UDim2.new(1, -100, 1, 0),
		Color = "DimText",
		Truncate = true,
		Z = ZIndex + 1
	})
	local v354 = v147(v350.Instance, ZIndex + 3)
	local t14 = {
		Value = v349.Default or false,
		Name = v349.Name or "Toggle"
	}
	local n9 = 27

	local function v357()
		n9 += 22

		return n9
	end

	t14.Set = function(p208, p209, p210)
		local value = p209 and true

		t14.Value = value or false

		if v349.Flag then
			evenesce.Flags[v349.Flag] = t14.Value
		end

		v352:SetVisual(t14.Value, p210)
		v353:ChangeItemTheme({
			TextColor3 = t14.Value and "Text" or "DimText"
		})
		evenesce:Tween({
			TextColor3 = t14.Value and evenesce.Theme.Text or evenesce.Theme.DimText
		}, p210 and TweenInfo.new(0) or nil, v353.Instance)
		evenesce:SafeCall(v349.Callback, t14.Value)
	end
	v354:Connect("MouseButton1Down", function()
		t14:Set(not t14.Value)
	end)

	if v349.Flag then
		evenesce.SetFlags[v349.Flag] = function(p211)
			t14:Set(p211)
		end
	end

	v287(p206, "Toggle", v349.Name or "Toggle", t14)
	t14.Extra = function()
		return v288(p206, v350, 14, v357())
	end
	t14.Keybind = function(p212, p213)
		return v315(p206, t14, v350, p213, v357())
	end
	t14:Set(t14.Value, true)

	return t14
end

local function v359(p214, p215, p216)
	local v360 = v140({
		Parent = p214.Instance,
		Pos = UDim2.fromOffset(15, 31),
		Size = UDim2.fromOffset(p216 - 30, 7),
		Color = "Element",
		Round = true,
		Z = p215 + 1
	})
	local v361 = v140({
		Parent = v360.Instance,
		Size = UDim2.fromOffset(6, 7),
		Round = true,
		Z = p215 + 2
	})

	evenesce:RegisterGradient(evenesce:Create("UIGradient", {
		Parent = v361.Instance
	}).Instance)

	return v360, v361
end
local function v362(p217, p218, p219)
	local v363 = v140({
		Parent = p217,
		Anchor = Vector2.new(0.5, 0.5),
		Pos = p218,
		Size = UDim2.fromOffset(11, 11),
		Transparency = 1,
		Round = true,
		Z = p219 + 4
	})
	local v364 = v140({
		Parent = v363.Instance,
		Anchor = Vector2.new(0.5, 1),
		Pos = UDim2.new(0.5, 0, 0, -8),
		Size = UDim2.fromOffset(48, 21),
		Color = "ElementAlt",
		Transparency = 1,
		Round = 50,
		Z = p219 + 5
	})
	local v365 = v142({
		Parent = v364.Instance,
		Text = "0",
		TextSize = 13,
		Size = UDim2.new(1, 0, 1, 0),
		Align = Enum.TextXAlignment.Center,
		Transparency = 1,
		Z = p219 + 6
	})

	return v363, v365, function(p220)
		local v366 = evenesce
		local StampResting = evenesce.StampResting
		local Instance_ = v363.Instance
		local s2 = "BackgroundTransparency"

		StampResting(v366, Instance_, s2, p220 and 0 or 1)
		evenesce:StampResting(v364.Instance, s2, p220 and 0 or 1)
		evenesce:StampResting(v365.Instance, "TextTransparency", p220 and 0 or 1)

		local tweenInfo = TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

		evenesce:Tween({
			BackgroundTransparency = p220 and 0 or 1
		}, tweenInfo, v363.Instance)
		evenesce:Tween({
			BackgroundTransparency = p220 and 0 or 1
		}, tweenInfo, v364.Instance)
		evenesce:Tween({
			TextTransparency = p220 and 0 or 1
		}, tweenInfo, v365.Instance)
	end
end

evenesce.Slider = function(p221, p222)
	local v371 = p222 or {}
	local Min = v371.Min or 0
	local Max = v371.Max or 100
	local Float = v371.Float or 1
	local Suffix = v371.Suffix or ""
	local v376 = p221:AddRow(48, v371.NoDivider)
	local ZIndex = v376.Instance.ZIndex
	local Width = p221.Width

	v142({
		Parent = v376.Instance,
		Text = v371.Name or "Slider",
		Pos = UDim2.fromOffset(15, 4),
		Size = UDim2.new(1, -130, 0, 17),
		Color = "DimText",
		Truncate = true,
		Z = ZIndex + 1
	})

	local v379 = v142({
		Parent = v376.Instance,
		Text = "",
		Pos = UDim2.new(1, -115, 0, 4),
		Size = UDim2.fromOffset(100, 17),
		Align = Enum.TextXAlignment.Right,
		Z = ZIndex + 1
	})
	local v380, v381 = v359(v376, ZIndex, Width)
	local _, v383, v384 = v362(v381.Instance, UDim2.new(1, 0, 0.5, 0), ZIndex)
	local tween2 = evenesce:Create("TextButton", {
		Parent = v376.Instance,
		Name = "\0",
		Text = "",
		AutoButtonColor = false,
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(15, 22),
		Size = UDim2.fromOffset(Width - 30, 22),
		ZIndex = ZIndex + 3,
		BorderSizePixel = 0
	})
	local t15 = {
		Value = v371.Default or Min,
		MinValue = Min,
		MaxValue = Max
	}
	local u387 = false

	t15.Set = function(p223, p224, p225)
		local v388 = evenesce:Round(math.clamp(p224, Min, Max), Float)

		t15.Value = v388

		if v371.Flag then
			evenesce.Flags[v371.Flag] = v388
		end

		local v389 = (v388 - Min) / math.max(Max - Min, 0.0001)
		local tweenInfo = p225 and TweenInfo.new(0) or nil

		evenesce:Tween({
			Size = UDim2.fromOffset(math.max(v389 * (Width - 30), 6), 7)
		}, tweenInfo, v381.Instance)
		v379.Instance.Text = tostring(v388) .. Suffix
		v383.Instance.Text = tostring(v388)
		evenesce:SafeCall(v371.Callback, v388)
	end

	local function v391()
		t15:Set(Min + (Max - Min) * math.clamp(((v3:GetMouseLocation() - Vector2.new(0, Y)).X - v380.Instance.AbsolutePosition.X) / v380.Instance.AbsoluteSize.X, 0, 1))
	end

	evenesce:Connect(tween2.Instance.InputBegan, function(p226)
		if p226.UserInputType == Enum.UserInputType.MouseButton1 then
			u387 = true
			v384(true)
			v391()

			return
		elseif p226.UserInputType == Enum.UserInputType.Touch then
			u387 = true
			v384(true)
			v391()
		end
	end)
	evenesce:Connect(v3.InputChanged, function(p227)
		if u387 then
			if p227.UserInputType == Enum.UserInputType.MouseMovement or p227.UserInputType == Enum.UserInputType.Touch then
				v391()
			end
		end
	end)
	evenesce:Connect(v3.InputEnded, function(p228)
		if (p228.UserInputType == Enum.UserInputType.MouseButton1 or p228.UserInputType == Enum.UserInputType.Touch) and u387 then
			u387 = false
			v384(false)
		end
	end)

	if v371.Flag then
		evenesce.SetFlags[v371.Flag] = function(p229)
			t15:Set(p229, true)
		end
	end

	v287(p221, "Slider", v371.Name or "Slider", t15)
	t15.Extra = function()
		v379.Instance.Position = UDim2.new(1, -135, 0, 4)

		return v288(p221, v376, 8)
	end
	t15:Set(t15.Value, true)

	return t15
end
evenesce.RangeSlider = function(p230, p231)
	local v392 = p231 or {}
	local Min = v392.Min or 0
	local Max = v392.Max or 100
	local Float = v392.Float or 1
	local Suffix = v392.Suffix or ""
	local MinGap = v392.MinGap or 0
	local v398 = p230:AddRow(48, v392.NoDivider)
	local ZIndex = v398.Instance.ZIndex
	local Width = p230.Width

	v142({
		Parent = v398.Instance,
		Text = v392.Name or "Range",
		Pos = UDim2.fromOffset(15, 4),
		Size = UDim2.new(1, -160, 0, 17),
		Color = "DimText",
		Truncate = true,
		Z = ZIndex + 1
	})

	local v401 = v142({
		Parent = v398.Instance,
		Text = "",
		Pos = UDim2.new(1, -145, 0, 4),
		Size = UDim2.fromOffset(130, 17),
		Align = Enum.TextXAlignment.Right,
		Z = ZIndex + 1
	})
	local v402, v403 = v359(v398, ZIndex, Width)

	v403.Instance.Position = UDim2.fromOffset(0, 0)

	local _, v405, v406 = v362(v403.Instance, UDim2.new(0, 0, 0.5, 0), ZIndex)
	local _, v408, v409 = v362(v403.Instance, UDim2.new(1, 0, 0.5, 0), ZIndex)
	local tween2 = evenesce:Create("TextButton", {
		Parent = v398.Instance,
		Name = "\0",
		Text = "",
		AutoButtonColor = false,
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(15, 22),
		Size = UDim2.fromOffset(Width - 30, 22),
		ZIndex = ZIndex + 3,
		BorderSizePixel = 0
	})
	local t16 = {
		Min = v392.DefaultMin or Min,
		Max = v392.DefaultMax or Max,
		MinValue = Min,
		MaxValue = Max
	}
	local u412 = false
	local s3 = "Max"

	t16.Set = function(p232, p233, p234, p235, p236)
		local min = evenesce:Round(math.clamp(p233, Min, Max), Float)
		local max = evenesce:Round(math.clamp(p234, Min, Max), Float)

		if max - min < MinGap then
			if p236 == "Min" then
				min = math.max(Min, max - MinGap)
			else
				max = math.min(Max, min + MinGap)
			end

			if max - min < MinGap then
				min = math.max(Min, max - MinGap)
			end
		end

		if max < min then
			local v416 = min

			min = max
			max = v416
		end

		t16.Min = min
		t16.Max = max

		if v392.Flag then
			evenesce.Flags[v392.Flag] = {
				Min = min,
				Max = max
			}
		end

		local v417 = Width - 30
		local v418 = (min - Min) / math.max(Max - Min, 0.0001)
		local v419 = (max - Min) / math.max(Max - Min, 0.0001)
		local tweenInfo = p235 and TweenInfo.new(0) or nil

		evenesce:Tween({
			Position = UDim2.fromOffset(v418 * v417, 0),
			Size = UDim2.fromOffset(math.max((v419 - v418) * v417, 2), 7)
		}, tweenInfo, v403.Instance)

		local v421 = Suffix

		v401.Instance.Text = tostring(min) .. v421 .. " - " .. tostring(max) .. Suffix
		v405.Instance.Text = tostring(min)
		v408.Instance.Text = tostring(max)
		evenesce:SafeCall(v392.Callback, min, max)
	end

	local function v422()
		local v423 = Min + (Max - Min) * math.clamp(((v3:GetMouseLocation() - Vector2.new(0, Y)).X - v402.Instance.AbsolutePosition.X) / v402.Instance.AbsoluteSize.X, 0, 1)

		if s3 == "Min" then
			t16:Set(v423, t16.Max, false, "Min")
		else
			t16:Set(t16.Min, v423, false, "Max")
		end
	end

	evenesce:Connect(tween2.Instance.InputBegan, function(p237)
		if p237.UserInputType == Enum.UserInputType.MouseButton1 or p237.UserInputType == Enum.UserInputType.Touch then
			local v424 = v3:GetMouseLocation() - Vector2.new(0, Y)
			local AbsolutePosition = v403.Instance.AbsolutePosition
			local AbsoluteSize = v403.Instance.AbsoluteSize

			s3 = math.abs(v424.X - AbsolutePosition.X) < math.abs(v424.X - (AbsolutePosition.X + AbsoluteSize.X)) and "Min" or "Max"
			u412 = true

			if s3 == "Min" then
				v406(true)
			else
				v409(true)
			end

			v422()
		end
	end)
	evenesce:Connect(v3.InputChanged, function(p238)
		if u412 and (p238.UserInputType == Enum.UserInputType.MouseMovement or p238.UserInputType == Enum.UserInputType.Touch) then
			v422()
		end
	end)
	evenesce:Connect(v3.InputEnded, function(p239)
		if (p239.UserInputType == Enum.UserInputType.MouseButton1 or p239.UserInputType == Enum.UserInputType.Touch) and u412 then
			u412 = false
			v406(false)
			v409(false)
		end
	end)

	if v392.Flag then
		evenesce.SetFlags[v392.Flag] = function(p240)
			if type(p240) == "table" and p240.Min ~= nil then
				t16:Set(p240.Min, p240.Max, true)
			end
		end
	end

	v287(p230, "RangeSlider", v392.Name or "Range", t16)
	t16.Extra = function()
		v401.Instance.Position = UDim2.new(1, -165, 0, 4)

		return v288(p230, v398, 8)
	end
	t16:Set(t16.Min, t16.Max, true)

	return t16
end
evenesce.Dropdown = function(p241, p242)
	local v427 = p242 or {}
	local Options = v427.Options or {}
	local Multi = v427.Multi or v427.MultiSelect or false
	local v430 = p241:AddRow(64, v427.NoDivider)
	local ZIndex = v430.Instance.ZIndex
	local Width = p241.Width

	v142({
		Parent = v430.Instance,
		Text = v427.Name or "Dropdown",
		Pos = UDim2.fromOffset(15, 4),
		Size = UDim2.new(1, -60, 0, 17),
		Color = "DimText",
		Truncate = true,
		Z = ZIndex + 1
	})

	local v433 = v140({
		Parent = v430.Instance,
		Pos = UDim2.fromOffset(15, 27),
		Size = UDim2.fromOffset(Width - 30, 30),
		Color = "Element",
		Round = 6,
		Clips = true,
		Z = ZIndex + 1
	})
	local v434 = v142({
		Parent = v433.Instance,
		Text = "None",
		Pos = UDim2.fromOffset(12, 0),
		Size = UDim2.new(1, -44, 1, 0),
		Truncate = true,
		Z = ZIndex + 2
	})
	local v435 = v145({
		Parent = v433.Instance,
		Icon = "115907894584787",
		Pos = UDim2.new(1, -25, 0, 11),
		Size = UDim2.fromOffset(13, 9),
		Color = "DimText",
		Z = ZIndex + 2
	})
	local v436 = v147(v433.Instance, ZIndex + 3)
	local v437 = v188(function()
		return v433.Instance
	end, math.max(72, ZIndex + 12))

	v437.Host = p241.HostPopup
	v437.OnState = function(p243)
		local v438 = evenesce
		local Tween = evenesce.Tween
		local v441 = p243
		local t17 = {
			Rotation = v441 and 180 or 0
		}

		Tween(v438, t17, nil, v435.Instance)
	end

	local t18 = {
		Value = Multi and {} or nil,
		Multi = Multi,
		Popup = v437
	}

	local function v443(p244)
		if Multi then
			local value = {}

			for _, v in v437.Order, nil, nil do
				if v.Selected then
					table.insert(value, v.Option)
				end
			end

			t18.Value = value
			v434.Instance.Text = #value > 0 and table.concat(value, ", ") or "None"

			if v427.Flag then
				evenesce.Flags[v427.Flag] = value
			end
		else
			v434.Instance.Text = t18.Value ~= nil and tostring(t18.Value) or "None"

			if v427.Flag then
				evenesce.Flags[v427.Flag] = t18.Value
			end
		end

		if t18.SearchMini then
			t18.SearchMini.Text = v434.Instance.Text
		end

		if not p244 then
			evenesce:SafeCall(v427.Callback, t18.Value)
		end
	end

	for _, v in Options, nil, nil do
		v437:AddRow(tostring(v)).Option = v
	end

	v437.OnPick = function(p245)
		if Multi then
			p245:Set(not p245.Selected)
		else
			for _, v in v437.Order, nil, nil do
				v:Set(v == p245)
			end

			t18.Value = p245.Option
		end

		v443()
	end
	t18.Set = function(p246, p247, p248)
		if Multi then
			local t19 = {}

			if type(p247) == "table" then
				for _, v in p247, nil, nil do
					t19[tostring(v)] = true
				end
			end

			for _, v in v437.Order, nil, nil do
				v:Set(t19[tostring(v.Option)] == true, p248)
			end
		else
			t18.Value = nil

			for _, v in v437.Order, nil, nil do
				local v458 = tostring(v.Option) == tostring(p247)

				v:Set(v458, p248)

				if v458 then
					t18.Value = v.Option
				end
			end
		end

		v443(p248)
	end
	t18.Refresh = function(p249, p250)
		v437:Clear()

		for _, v in p250, nil, nil do
			v437:AddRow(tostring(v)).Option = v
		end

		t18.Value = Multi and {} or nil
		v443(true)
	end
	v436:Connect("MouseButton1Down", function()
		v437.AnchorOverride = nil
		v437.Host = p241.HostPopup
		v437:SetOpen(not v437.IsOpen)
	end)

	if v427.Flag then
		evenesce.SetFlags[v427.Flag] = function(p251)
			t18:Set(p251, true)
		end
	end

	v287(p241, "Dropdown", v427.Name or "Dropdown", t18)
	t18.Extra = function()
		return v288(p241, v430, 8)
	end

	if v427.Default == nil then
		v443(true)
	else
		t18:Set(v427.Default, true)
	end

	return t18
end
evenesce.Textbox = function(p252, p253)
	local v461 = p253 or {}
	local Inputs = v461.Inputs or { {
		Placeholder = v461.Placeholder,
		Default = v461.Default,
		Flag = v461.Flag
	} }
	local v463 = v461.Name ~= nil
	local v464 = p252:AddRow(v463 and 58 or 40, v461.NoDivider)
	local ZIndex = v464.Instance.ZIndex
	local Width = p252.Width
	local v467 = v463 and 27 or 5

	if v463 then
		v142({
			Parent = v464.Instance,
			Text = v461.Name,
			Pos = UDim2.fromOffset(15, 4),
			Size = UDim2.new(1, -60, 0, 17),
			Color = "DimText",
			Truncate = true,
			Z = ZIndex + 1
		})
	end

	local v468 = #Inputs
	local v469 = math.floor((Width - 30 - (v468 - 1) * 8) / v468)
	local t20 = {
		Values = {}
	}
	local t21 = {}

	local function v472()
		evenesce:SafeCall(v461.Callback, table.unpack(t20.Values, 1, v468))
	end

	for k, v in Inputs, nil, nil do
		local v475 = v148({
			Parent = v140({
				Parent = v464.Instance,
				Pos = UDim2.fromOffset(15 + (k - 1) * (v469 + 8), v467),
				Size = UDim2.fromOffset(v469, 30),
				Color = "Element",
				Round = 6,
				Clips = true,
				Z = ZIndex + 1
			}).Instance,
			Text = v.Default and tostring(v.Default) or "",
			Placeholder = v.Placeholder or "",
			Pos = UDim2.fromOffset(6, 0),
			Size = UDim2.new(1, -12, 1, 0),
			Align = Enum.TextXAlignment.Center,
			Z = ZIndex + 2
		})

		t21[k] = v475
		t20.Values[k] = v.Default and tostring(v.Default) or ""

		local function v476(p254)
			t20.Values[k] = v475.Instance.Text

			if v.Flag then
				evenesce.Flags[v.Flag] = v475.Instance.Text
			end

			if p254 then
				v472()
			end
		end

		evenesce:Connect(v475.Instance.FocusLost, function()
			v476(true)
		end)
		evenesce:Connect(v475.Instance:GetPropertyChangedSignal("Text"), function()
			v476(false)
		end)

		if v.Flag then
			evenesce.SetFlags[v.Flag] = function(p255)
				v475.Instance.Text = tostring(p255)
				v476(false)
			end
		end
	end

	t20.Set = function(p256, p257, p258)
		if t21[p257] then
			t21[p257].Instance.Text = tostring(p258)
			t20.Values[p257] = tostring(p258)
		end
	end
	t20.Get = function(p259, p260)
		return t20.Values[p260]
	end
	v287(p252, "Textbox", v461.Name or Inputs[1] and Inputs[1].Placeholder or "Textbox", t20)
	t20.Extra = function()
		return v288(p252, v464, v463 and 8 or 15)
	end

	return t20
end
evenesce.Button = function(p261, p262)
	local v477 = p262 or {}
	local v478 = p261:AddRow(46, v477.NoDivider)
	local ZIndex = v478.Instance.ZIndex
	local Width = p261.Width
	local v481 = v140({
		Parent = v478.Instance,
		Pos = UDim2.fromOffset(15, 8),
		Size = UDim2.fromOffset(Width - 30, 30),
		Clips = true,
		Color = "Element",
		Round = 6,
		Z = ZIndex + 1
	})
	local v482 = v142
	local t22 = {
		Parent = v481.Instance,
		Text = v477.Name or "Button",
		Size = UDim2.new(1, 0, 1, 0)
	}

	t22.Align = Enum.TextXAlignment.Center
	t22.Z = ZIndex + 3

	local v484 = v482(t22)
	local t23 = {
		Press = function()
			ripple(v481.Instance)
			evenesce:SafeCall(v477.Callback)
		end,
		SetText = function(p263, p264)
			v484.Instance.Text = p264
		end
	}

	v147(v481.Instance, ZIndex + 4):Connect("MouseButton1Down", function()
		t23:Press()
	end)
	v287(p261, "Button", v477.Name or "Button", t23)
	t23.Extra = function()
		v481.Instance.Size = UDim2.fromOffset(Width - 52, 30)

		return v288(p261, v478, 18)
	end

	return t23
end
evenesce.Colorpicker = function(p265, p266)
	local v486 = p266 or {}
	local v487 = p265:AddRow(37, v486.NoDivider)
	local ZIndex = v487.Instance.ZIndex

	v142({
		Parent = v487.Instance,
		Text = v486.Name or "Color",
		Pos = UDim2.fromOffset(15, 0),
		Size = UDim2.new(1, -80, 1, 0),
		Truncate = true,
		Z = ZIndex + 1
	})

	local v489 = v219(v487.Instance, UDim2.new(1, -35, 0, 8), ZIndex + 2)
	local tween2 = evenesce:Create("TextButton", {
		Parent = v487.Instance,
		Name = "\0",
		Text = "",
		AutoButtonColor = false,
		BackgroundTransparency = 1,
		Position = UDim2.new(1, -45, 0, 0),
		Size = UDim2.new(0, 45, 1, 0),
		ZIndex = ZIndex + 4,
		BorderSizePixel = 0
	})
	local v491 = v223(function()
		return v489.Halo.Instance
	end, v486.Name, math.max(73, ZIndex + 14))

	v491.Host = p265.HostPopup

	local t24 = {
		Value = v486.Default or evenesce.Theme.Accent,
		Alpha = v486.Alpha or 0,
		Popup = v491
	}

	local function v493(p267, p268, p269)
		t24.Value = p267
		t24.Alpha = p268 or 0
		v489:SetColor(p267, t24.Alpha)

		if v486.Flag then
			evenesce.Flags[v486.Flag] = {
				__color = p267:ToHex(),
				__alpha = t24.Alpha
			}
		end

		if not p269 then
			evenesce:SafeCall(v486.Callback, p267, t24.Alpha)
		end
	end

	v491.Callback = function(p270, p271)
		v493(p270, p271, false)
	end
	t24.Set = function(p272, p273, p274, p275)
		v491:Set(p273, p274 or 0, true)
		v493(p273, p274, p275)
	end
	tween2:Connect("MouseButton1Down", function()
		v491.AnchorOverride = nil
		v491.Host = p265.HostPopup
		v491:SetOpen(not v491.IsOpen)
	end)

	if v486.Flag then
		evenesce.SetFlags[v486.Flag] = function(p276, p277)
			t24:Set(p276, p277, true)
		end
	end

	v287(p265, "Colorpicker", v486.Name or "Color", t24)
	t24:Set(t24.Value, t24.Alpha, true)

	return t24
end
evenesce.Paragraph = function(p278, p279)
	local v494 = p279 or {}
	local Width = p278.Width
	local Content = v494.Content or ""
	local vector2 = Content ~= "" and v24(Content, 13, Width - 30, evenesce.Font) or Vector2.new(0, 0)
	local v498 = p278:AddRow(28 + (Content ~= "" and vector2.Y + 8 or 4), v494.NoDivider)
	local ZIndex = v498.Instance.ZIndex
	local v500 = v142({
		Parent = v498.Instance,
		Text = v494.Title or "Paragraph",
		Pos = UDim2.fromOffset(15, 6),
		Size = UDim2.new(1, -30, 0, 17),
		Z = ZIndex + 1
	})
	local v501

	if Content ~= "" then
		v501 = v142({
			Parent = v498.Instance,
			Text = Content,
			TextSize = 13,
			Wrapped = true,
			Pos = UDim2.fromOffset(15, 27),
			Size = UDim2.new(1, -30, 0, vector2.Y),
			Color = "DimText",
			YAlign = Enum.TextYAlignment.Top,
			Z = ZIndex + 1
		})
	end

	return {
		SetTitle = function(p280, p281)
			v500.Instance.Text = p281
		end,
		SetContent = function(p282, p283)
			if v501 then
				v501.Instance.Text = p283
			end
		end
	}
end
evenesce.Window = function(p284, p285)
	local v502 = p285 or {}
	local window = {
		Name = v502.Name or "Evenesce",
		Icon = v502.Icon or "98995001413005",
		Tabs = {},
		SelectedTab = nil,
		CurrentSub = nil,
		SidebarOrder = {},
		TabCount = 0,
		IsOpen = true,
		Debounce = false,
		IntroPlayed = false
	}
	local items = {}

	window.Items = items

	local v505 = evenesce.WindowWidth - evenesce.SidebarWidth
	local v506 = evenesce.WindowHeight - 90

	items.MainFrame = v140({
		Parent = evenesce.Holder.Instance,
		Anchor = Vector2.new(0.5, 0.5),
		Pos = UDim2.new(0.5, 0, 0.5, 0),
		Size = UDim2.fromOffset(evenesce.WindowWidth, evenesce.WindowHeight),
		Visible = false,
		Transparency = 1,
		Clips = true,
		Color = "Background",
		Round = 15,
		Z = 1
	})
	items.TabsHolder = v140({
		Parent = items.MainFrame.Instance,
		Size = UDim2.new(0, evenesce.SidebarWidth, 1, 0),
		Transparency = 1,
		Clips = true,
		Color = "Sidebar",
		Round = 15,
		Z = 2
	})
	items.HolderPatch = v140({
		Parent = items.TabsHolder.Instance,
		Pos = UDim2.new(1, -15, 0, 0),
		Size = UDim2.new(0, 15, 1, 0),
		Transparency = 1,
		Color = "Sidebar",
		Z = 2
	})
	items.HubIcon = v145({
		Parent = items.TabsHolder.Instance,
		Icon = window.Icon,
		Pos = UDim2.fromOffset(15, 12),
		Size = UDim2.fromOffset(26, 26),
		Transparency = 1,
		Z = 3
	})
	items.HubName = v142({
		Parent = items.TabsHolder.Instance,
		Text = window.Name,
		TextSize = 21,
		Pos = UDim2.fromOffset(51, 15),
		Size = UDim2.fromOffset(144, 26),
		Transparency = 1,
		Z = 3
	})
	items.HubName.Instance.FontFace = evenesce.TitleFont
	evenesce:Create("UIPadding", {
		Parent = items.HubName.Instance,
		PaddingTop = UDim.new(0, 6)
	})
	items.SearchBar = v140({
		Parent = items.TabsHolder.Instance,
		Visible = false,
		Pos = UDim2.fromOffset(0, 52),
		Size = UDim2.new(1, 0, 0, 31),
		Color = "Selected",
		Z = 3
	})
	v145({
		Parent = items.SearchBar.Instance,
		Icon = "10734943674",
		Pos = UDim2.fromOffset(15, 8),
		Size = UDim2.fromOffset(14, 14),
		Color = "DimText",
		Z = 4
	})
	items.SearchInput = v148({
		Parent = items.SearchBar.Instance,
		Placeholder = "Search",
		Pos = UDim2.fromOffset(38, 0),
		Size = UDim2.new(1, -50, 1, 0),
		Z = 4
	})
	items.SidebarDivider = v140({
		Parent = items.TabsHolder.Instance,
		Visible = false,
		Pos = UDim2.fromOffset(0, 97),
		Size = UDim2.new(1, 0, 0, 1),
		Color = "Line",
		Z = 3
	})
	table.insert(window.SidebarOrder, {
		Object = items.SearchBar,
		X = 0,
		Y = 52
	})
	table.insert(window.SidebarOrder, {
		Object = items.SidebarDivider,
		X = 0,
		Y = 97
	})

	local function v507(p286, p287)
		local v508 = v140({
			Parent = items.MainFrame.Instance,
			Visible = false,
			Pos = UDim2.fromOffset(p286, 15),
			Size = UDim2.fromOffset(35, 35),
			Color = "Selected",
			Round = 8,
			Z = 3
		})

		v145({
			Parent = v508.Instance,
			Icon = p287,
			Anchor = Vector2.new(0.5, 0.5),
			Pos = UDim2.new(0.5, 0, 0.5, 0),
			Size = UDim2.fromOffset(16, 16),
			Color = "DimText",
			Z = 4
		})

		return v508, v147(v508.Instance, 5)
	end

	local v509, v510 = v507(225, "99910508437174")

	items.ConfigsButton = v509
	items.ConfigsHit = v510

	local v511, v512 = v507(evenesce.WindowWidth - 50, "10734950309")

	items.SettingsButton = v511
	items.SettingsHit = v512

	if v14 then
		items.SettingsButton.Instance.Position = UDim2.fromOffset(evenesce.WindowWidth - 90, 15)

		local v513, v514 = v507(evenesce.WindowWidth - 50, "10747384394")

		items.CloseButton = v513
		items.CloseHit = v514
		items.CloseHit:Connect("MouseButton1Down", function()
			window:SetOpen(false)
		end)
	end

	items.Changer = v140({
		Parent = items.MainFrame.Instance,
		Visible = false,
		Pos = UDim2.fromOffset(270, 15),
		Size = UDim2.fromOffset(190, 35),
		Color = "Selected",
		Round = 8,
		Z = 3
	})
	items.ChangerName = v142({
		Parent = items.Changer.Instance,
		Text = "...",
		Pos = UDim2.fromOffset(14, 0),
		Size = UDim2.new(1, -46, 1, 0),
		Color = "DimText",
		Truncate = true,
		Z = 4
	})
	items.ChangerArrow = v145({
		Parent = items.Changer.Instance,
		Icon = "115907894584787",
		Pos = UDim2.new(1, -26, 0, 13),
		Size = UDim2.fromOffset(13, 9),
		Color = "DimText",
		Z = 4
	})
	items.ChangerHit = v147(items.Changer.Instance, 5)
	items.TabInfo = v142({
		Parent = items.MainFrame.Instance,
		Text = "",
		TextSize = 15,
		Pos = UDim2.fromOffset(225, 60),
		Size = UDim2.fromOffset(240, 18),
		Z = 3
	})
	items.HeaderArrow = v145({
		Parent = items.MainFrame.Instance,
		Icon = "115907894584787",
		Rotation = 270,
		Pos = UDim2.fromOffset(280, 65),
		Size = UDim2.fromOffset(11, 8),
		Color = "DimText",
		Z = 3
	})
	items.SubInfo = v142({
		Parent = items.MainFrame.Instance,
		Text = "",
		TextSize = 15,
		Pos = UDim2.fromOffset(300, 60),
		Size = UDim2.fromOffset(240, 18),
		Color = "DimText",
		Z = 3
	})
	items.ContentArea = v140({
		Parent = items.MainFrame.Instance,
		Transparency = 1,
		Clips = true,
		Pos = UDim2.fromOffset(evenesce.SidebarWidth, 90),
		Size = UDim2.fromOffset(v505, v506),
		Z = 2
	})
	evenesce:MakeDraggable(items.MainFrame.Instance)
	table.insert(evenesce.Windows, window)

	local n10 = 0

	local function v516()
		local X = items.TabInfo.Instance.TextBounds.X

		items.HeaderArrow.Instance.Position = UDim2.fromOffset(225 + X + 12, 65)
		items.SubInfo.Instance.Position = UDim2.fromOffset(225 + X + 32, 60)
	end

	evenesce:Connect(items.TabInfo.Instance:GetPropertyChangedSignal("TextBounds"), function()
		if os.clock() - n10 > 0.6 then
			v516()
		end
	end)
	window.UpdateHeader = function(p288, p289)
		items.TabInfo.Instance.Text = window.SelectedTab and window.SelectedTab.Name or ""
		items.SubInfo.Instance.Text = window.CurrentSub and window.CurrentSub.Name or ""
		items.ChangerName.Instance.Text = window.CurrentSub and window.CurrentSub.Name or "..."

		if not p289 then
			v516()

			return
		end

		n10 = os.clock()
		evenesce:StampResting(items.TabInfo.Instance, "TextTransparency", 0)
		evenesce:StampResting(items.SubInfo.Instance, "TextTransparency", 0)
		evenesce:StampResting(items.HeaderArrow.Instance, "ImageTransparency", 0)
		items.TabInfo.Instance.TextTransparency = 1
		items.SubInfo.Instance.TextTransparency = 1
		items.HeaderArrow.Instance.ImageTransparency = 1
		task.delay(0.05, function()
			v516()

			local tweenInfo = TweenInfo.new(0.3, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)

			items.TabInfo.Instance.Position = UDim2.fromOffset(210, 60)
			evenesce:Tween({
				Position = UDim2.fromOffset(225, 60),
				TextTransparency = 0
			}, tweenInfo, items.TabInfo.Instance)

			local Position2 = items.HeaderArrow.Instance.Position

			items.HeaderArrow.Instance.Position = Position2 - UDim2.fromOffset(15, 0)
			evenesce:Tween({
				Position = Position2,
				ImageTransparency = 0
			}, tweenInfo, items.HeaderArrow.Instance)

			local Position3 = items.SubInfo.Instance.Position

			items.SubInfo.Instance.Position = Position3 - UDim2.fromOffset(15, 0)
			evenesce:Tween({
				Position = Position3,
				TextTransparency = 0
			}, tweenInfo, items.SubInfo.Instance)
		end)
	end
	window.Center = function()
		items.MainFrame.Instance.Position = UDim2.new(0.5, 0, 0.5, 0)
	end
	window.SetOpen = function(p290, p291)
		if window.Debounce or window.IsOpen == p291 then
			return
		end

		window.Debounce = true
		window.IsOpen = p291

		if not p291 then
			evenesce:CloseAllPopups()
		end

		items.MainFrame:FadeDescendants(p291, function()
			window.Debounce = false
		end)

		if evenesce.KeybindListObj and not evenesce.KeybindPinned then
			evenesce.KeybindListObj:ApplyState()
		end
	end
	evenesce:Connect(v3.InputBegan, function(p292, p293)
		if p293 then
			return
		end

		if v3:GetFocusedTextBox() then
			return
		end

		if p292.KeyCode == evenesce.MenuKeybind then
			window:SetOpen(not window.IsOpen)
		end
	end)

	if v14 then
		local function v521()
			local v522 = workspace.CurrentCamera.ViewportSize / evenesce:GetScreenScale()
			local v523 = math.clamp(v522.X * 0.62 - 31, 0, math.max(0, v522.X - 62))
			local v524 = math.clamp(v522.Y * 0.46 - 31, 0, math.max(0, v522.Y - 62))

			return UDim2.fromOffset(v523, v524)
		end

		local v525 = evenesce:Create("ImageButton", {
			Parent = evenesce.Holder.Instance,
			Name = "\0",
			AutoButtonColor = false,
			Position = v521(),
			Size = UDim2.fromOffset(62, 62),
			ZIndex = 95,
			BorderSizePixel = 0,
			BackgroundColor3 = evenesce.Theme.Background
		}):AddToTheme({
			BackgroundColor3 = "Background"
		})

		v139(v525)
		evenesce:Create("UIStroke", {
			Parent = v525.Instance,
			Color = evenesce.Theme.Line,
			Thickness = 2
		}):AddToTheme({
			Color = "Line"
		})
		v145({
			Parent = v525.Instance,
			Icon = "menu",
			Anchor = Vector2.new(0.5, 0.5),
			Pos = UDim2.new(0.5, 0, 0.5, 0),
			Size = UDim2.fromOffset(26, 26),
			Color = "Accent",
			Z = 96
		})
		v525:Connect("MouseButton1Click", function()
			window:SetOpen(not window.IsOpen)
		end)
		evenesce:MakeDraggable(v525.Instance)
	end

	local v526 = v140({
		Parent = evenesce.UnusedHolder.Instance,
		Visible = false,
		Size = UDim2.fromOffset(380, 45),
		Color = "Section",
		Round = 8,
		Z = 60
	})
	local v527 = v150({
		Parent = v526.Instance,
		AutoCanvas = true,
		Bar = 4,
		Pos = UDim2.fromOffset(0, 4),
		Size = UDim2.new(1, -6, 1, -8),
		Z = 61
	})

	evenesce:Create("UIListLayout", {
		Parent = v527.Instance,
		SortOrder = Enum.SortOrder.LayoutOrder
	})

	local v528 = v173(v526, 60, function(p294)
		local screenScale = evenesce:GetScreenScale()
		local Instance_ = items.SearchBar.Instance

		return UDim2.fromOffset((Instance_.AbsolutePosition.X + Instance_.AbsoluteSize.X) / screenScale + (p294 or 0) + 2, (Instance_.AbsolutePosition.Y + Y) / screenScale)
	end, function()
		return items.SearchBar.Instance
	end)
	local v531 = v140({
		Parent = v526.Instance,
		RawColor = Color3.new(0, 0, 0),
		Transparency = 1,
		Visible = false,
		Size = UDim2.new(1, 0, 1, 0),
		Round = 8,
		Z = 69
	})

	evenesce:StampResting(v531.Instance, "BackgroundTransparency", 1)
	v528.OnChildState = function()
		if v170(v528) then
			evenesce:StampResting(v531.Instance, "BackgroundTransparency", 0.5)
			v531.Instance.Visible = true
			evenesce:Tween({
				BackgroundTransparency = 0.5
			}, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), v531.Instance)
		else
			evenesce:StampResting(v531.Instance, "BackgroundTransparency", 1)
			evenesce:Tween({
				BackgroundTransparency = 1
			}, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), v531.Instance)
			task.delay(0.28, function()
				if not v170(v528) then
					v531.Instance.Visible = false
				end
			end)
		end
	end

	local t25 = {}

	local function v533(p295)
		for _, v in t25, nil, nil do
			v.Instance:Destroy()
		end

		t25 = {}

		local t26 = {}

		for _, v in evenesce.SearchIndex, nil, nil do
			if string.find(string.lower(v.Name), p295, 1, true) or v.SectionName and string.find(string.lower(v.SectionName), p295, 1, true) then
				table.insert(t26, v)
			end
		end

		local n11 = 0

		for k, v in t26, nil, nil do
			local v542 = (v.Kind == "Slider" or v.Kind == "RangeSlider") and 48 or 37

			n11 += v542

			local v543 = v140({
				Parent = v527.Instance,
				Transparency = 1,
				Size = UDim2.new(1, 0, 0, v542),
				Z = 62
			})

			v543.Instance.LayoutOrder = k

			if k > 1 then
				v140({
					Parent = v543.Instance,
					Pos = UDim2.fromOffset(15, 0),
					Size = UDim2.new(1, -30, 0, 1),
					Color = "Line",
					Z = 63
				})
			end

			v142({
				Parent = v543.Instance,
				Text = v.Name,
				Pos = UDim2.fromOffset(15, 0),
				Size = UDim2.new(1, -150, 1, 0),
				Truncate = true,
				Z = 63
			})

			local v544
			local v545
			local v546

			if v.Kind == "Toggle" then
				v544 = v163(v543.Instance, UDim2.new(1, -32, 0, 10), 63)
				v544:SetVisual(v.Ref.Value, true)
			elseif v.Kind == "Slider" or v.Kind == "RangeSlider" then
				local v547 = v.Kind == "RangeSlider"
				local v548 = v140({
					Parent = v543.Instance,
					Pos = UDim2.new(1, -125, 0, 30),
					Size = UDim2.fromOffset(110, 7),
					Color = "Element",
					Round = true,
					Z = 63
				})
				local v549 = v140({
					Parent = v548.Instance,
					Size = UDim2.fromOffset(4, 7),
					Round = true,
					Z = 64
				})

				evenesce:RegisterGradient(evenesce:Create("UIGradient", {
					Parent = v549.Instance
				}).Instance)

				if v547 then
					v549.Instance.Position = UDim2.fromOffset(0, 0)
				end

				local _, v551, v552 = v362(v549.Instance, UDim2.new(0, 0, 0.5, 0), 63)
				local _, v554, v555 = v362(v549.Instance, UDim2.new(1, 0, 0.5, 0), 63)

				local function v556(p296)
					local v557 = math.max(v.Ref.MaxValue - v.Ref.MinValue, 0.0001)
					local tweenInfo = p296 and TweenInfo.new(0) or nil

					if v547 then
						local v559 = (v.Ref.Min - v.Ref.MinValue) / v557
						local v560 = (v.Ref.Max - v.Ref.MinValue) / v557

						evenesce:Tween({
							Position = UDim2.fromOffset(v559 * 110, 0),
							Size = UDim2.fromOffset(math.max((v560 - v559) * 110, 2), 7)
						}, tweenInfo, v549.Instance)
						v551.Instance.Text = tostring(v.Ref.Min)
						v554.Instance.Text = tostring(v.Ref.Max)
					else
						evenesce:Tween({
							Size = UDim2.fromOffset(math.max((v.Ref.Value - v.Ref.MinValue) / v557 * 110, 4), 7)
						}, tweenInfo, v549.Instance)
						v554.Instance.Text = tostring(v.Ref.Value)
					end
				end

				v556(true)

				local u561 = false
				local s4 = "Max"

				local function v563()
					if not v548.Instance.Parent then
						return
					end

					local v564 = v.Ref.MinValue + (v.Ref.MaxValue - v.Ref.MinValue) * math.clamp(((v3:GetMouseLocation() - Vector2.new(0, Y)).X - v548.Instance.AbsolutePosition.X) / v548.Instance.AbsoluteSize.X, 0, 1)

					if v547 then
						if s4 == "Min" then
							v.Ref:Set(v564, v.Ref.Max, false, "Min")
						else
							v.Ref:Set(v.Ref.Min, v564, false, "Max")
						end
					else
						v.Ref:Set(v564)
					end

					v556()
				end

				evenesce:Connect(evenesce:Create("TextButton", {
					Parent = v543.Instance,
					Name = "\0",
					Text = "",
					AutoButtonColor = false,
					BackgroundTransparency = 1,
					Position = UDim2.new(1, -130, 0, 24),
					Size = UDim2.fromOffset(120, 20),
					ZIndex = 70,
					BorderSizePixel = 0
				}).Instance.InputBegan, function(p297)
					if p297.UserInputType == Enum.UserInputType.MouseButton1 or p297.UserInputType == Enum.UserInputType.Touch then
						if v547 then
							local v565 = math.clamp(((v3:GetMouseLocation() - Vector2.new(0, Y)).X - v548.Instance.AbsolutePosition.X) / v548.Instance.AbsoluteSize.X, 0, 1)
							local v566 = math.max(v.Ref.MaxValue - v.Ref.MinValue, 0.0001)
							local v567 = (v.Ref.Max - v.Ref.MinValue) / v566

							s4 = math.abs(v565 - (v.Ref.Min - v.Ref.MinValue) / v566) < math.abs(v565 - v567) and "Min" or "Max"

							if s4 == "Min" then
								v552(true)
							else
								v555(true)
							end
						else
							s4 = "Max"
							v555(true)
						end

						u561 = true
						v563()
					end
				end)
				evenesce:Connect(v3.InputChanged, function(p298)
					if u561 and (p298.UserInputType == Enum.UserInputType.MouseMovement or p298.UserInputType == Enum.UserInputType.Touch) then
						v563()
					end
				end)
				evenesce:Connect(v3.InputEnded, function(p299)
					if (p299.UserInputType == Enum.UserInputType.MouseButton1 or p299.UserInputType == Enum.UserInputType.Touch) and u561 then
						u561 = false
						v552(false)
						v555(false)
					end
				end)
			elseif v.Kind == "Textbox" then
				local v568 = v148({
					Parent = v140({
						Parent = v543.Instance,
						Pos = UDim2.new(1, -130, 0, 6),
						Size = UDim2.fromOffset(115, 26),
						Color = "Element",
						Round = 5,
						Clips = true,
						Z = 66
					}).Instance,
					Text = tostring(v.Ref.Values[1] or ""),
					TextSize = 13,
					Pos = UDim2.fromOffset(6, 0),
					Size = UDim2.new(1, -12, 1, 0),
					Align = Enum.TextXAlignment.Center,
					Z = 67
				})

				evenesce:Connect(v568.Instance.FocusLost, function()
					v.Ref:Set(1, v568.Instance.Text)
				end)
			elseif v.Kind == "Button" then
				v545 = v140({
					Parent = v543.Instance,
					Pos = UDim2.new(1, -130, 0, 6),
					Size = UDim2.fromOffset(115, 26),
					Clips = true,
					Color = "Element",
					Round = 5,
					Z = 63
				})
				v142({
					Parent = v545.Instance,
					Text = "Press",
					TextSize = 13,
					Size = UDim2.new(1, 0, 1, 0),
					Align = Enum.TextXAlignment.Center,
					Z = 64
				})
			elseif v.Kind == "Dropdown" then
				v546 = v140({
					Parent = v543.Instance,
					Pos = UDim2.new(1, -145, 0, 6),
					Size = UDim2.fromOffset(130, 26),
					Color = "Element",
					Round = 5,
					Clips = true,
					Z = 63
				})

				local v569 = v142({
					Parent = v546.Instance,
					Text = "None",
					TextSize = 13,
					Pos = UDim2.fromOffset(8, 0),
					Size = UDim2.new(1, -28, 1, 0),
					Truncate = true,
					Z = 64
				})

				v145({
					Parent = v546.Instance,
					Icon = "115907894584787",
					Pos = UDim2.new(1, -19, 0, 9),
					Size = UDim2.fromOffset(11, 8),
					Color = "DimText",
					Z = 64
				})

				if v.Ref.Multi then
					v569.Instance.Text = #v.Ref.Value > 0 and table.concat(v.Ref.Value, ", ") or "None"
				else
					v569.Instance.Text = v.Ref.Value ~= nil and tostring(v.Ref.Value) or "None"
				end

				v.Ref.SearchMini = v569.Instance
			elseif v.Kind == "Colorpicker" then
				v219(v543.Instance, UDim2.new(1, -35, 0, 9), 63):SetColor(v.Ref.Value, v.Ref.Alpha)
			else
				v142({
					Parent = v543.Instance,
					Text = v.SectionName or "",
					TextSize = 12,
					Pos = UDim2.new(1, -125, 0, 0),
					Size = UDim2.new(0, 110, 1, 0),
					Align = Enum.TextXAlignment.Right,
					Color = "DimText",
					Truncate = true,
					Z = 63
				})
			end

			v147(v543.Instance, 65):Connect("MouseButton1Down", function()
				if v.Kind == "Toggle" then
					v.Ref:Set(not v.Ref.Value)
					v544:SetVisual(v.Ref.Value)
				elseif v.Kind == "Button" then
					ripple(v545.Instance)
					v.Ref:Press()
				else
					if v.Kind == "Slider" or v.Kind == "RangeSlider" or v.Kind == "Textbox" then
						return
					end

					if v.Kind == "Dropdown" then
						v.Ref.Popup.Host = v528
						v.Ref.Popup.AnchorOverride = v546.Instance
						v.Ref.Popup:SetOpen(not v.Ref.Popup.IsOpen)
					elseif v.Kind == "Colorpicker" then
						v.Ref.Popup.Host = v528
						v.Ref.Popup.AnchorOverride = v543.Instance
						v.Ref.Popup:SetOpen(not v.Ref.Popup.IsOpen)
					else
						v.SubSection.Tab:Select()
						v.SubSection.Tab:ShowSub(v.SubSection)
						v528:SetOpen(false)
						items.SearchInput.Instance.Text = ""
					end
				end
			end)
			table.insert(t25, v543)
		end

		if #t26 == 0 then
			n11 = 37

			local v570 = v142({
				Parent = v527.Instance,
				Text = "No results",
				Size = UDim2.new(1, 0, 0, 37),
				Align = Enum.TextXAlignment.Center,
				Color = "DimText",
				Z = 62
			})

			table.insert(t25, v570)
		end

		evenesce:Tween({
			Size = UDim2.fromOffset(380, math.clamp(n11, 37, 260) + 8)
		}, TweenInfo.new(0.2, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), v526.Instance)
	end

	evenesce:Connect(items.SearchInput.Instance:GetPropertyChangedSignal("Text"), function()
		local v571 = string.lower(items.SearchInput.Instance.Text)

		if v571 ~= "" then
			v533(v571)
			v528:SetOpen(true)

			return
		end

		v528:SetOpen(false)
	end)

	local v572 = v140({
		Parent = evenesce.UnusedHolder.Instance,
		Visible = false,
		Size = UDim2.fromOffset(230, 153),
		Color = "Section",
		Round = 10,
		Z = 45
	})
	local v573 = v173(v572, 45, function(p300)
		return v181(function()
			return items.ConfigsButton.Instance
		end, p300)
	end, function()
		return items.ConfigsButton.Instance
	end)
	local t27 = {}
	local v575 = v140({
		Parent = v572.Instance,
		Pos = UDim2.fromOffset(10, 10),
		Size = UDim2.fromOffset(90, 30),
		Color = "Element",
		Round = 5,
		Z = 46
	})

	v145({
		Parent = v575.Instance,
		Icon = "88303705242749",
		Pos = UDim2.fromOffset(7, 9),
		Size = UDim2.fromOffset(16, 12),
		Color = "DimText",
		Z = 47
	})
	v142({
		Parent = v575.Instance,
		Text = "Presets",
		TextSize = 13,
		Pos = UDim2.fromOffset(28, 0),
		Size = UDim2.fromOffset(58, 30),
		Z = 47
	})

	local v576 = v147(v575.Instance, 48)
	local v577 = v140({
		Parent = v572.Instance,
		Clips = true,
		Pos = UDim2.fromOffset(190, 10),
		Size = UDim2.fromOffset(30, 30),
		Color = "Element",
		Round = 5,
		Z = 46
	})

	v145({
		Parent = v577.Instance,
		Icon = "10734924532",
		Anchor = Vector2.new(0.5, 0.5),
		Pos = UDim2.new(0.5, 0, 0.5, 0),
		Size = UDim2.fromOffset(14, 14),
		Color = "Text",
		Z = 48
	})

	local v578 = v147(v577.Instance, 49)

	v140({
		Parent = v572.Instance,
		Pos = UDim2.fromOffset(10, 50),
		Size = UDim2.fromOffset(210, 1),
		Color = "Line",
		Z = 46
	})

	local v579 = v140({
		Parent = v572.Instance,
		Pos = UDim2.fromOffset(10, 60),
		Size = UDim2.fromOffset(175, 35),
		Color = "Element",
		Round = 6,
		Clips = true,
		Z = 46
	})

	v145({
		Parent = v579.Instance,
		Icon = "10734943674",
		Pos = UDim2.fromOffset(10, 10),
		Size = UDim2.fromOffset(14, 14),
		Color = "DimText",
		Z = 47
	})

	local v580 = v148({
		Parent = v579.Instance,
		Placeholder = "Search",
		Pos = UDim2.fromOffset(32, 0),
		Size = UDim2.new(1, -40, 1, 0),
		Z = 47
	})

	v145({
		Parent = v572.Instance,
		Icon = "10734965287",
		Pos = UDim2.fromOffset(193, 68),
		Size = UDim2.fromOffset(20, 20),
		Color = "DimText",
		Z = 46
	})

	local v581 = v150({
		Parent = v572.Instance,
		AutoCanvas = true,
		Pos = UDim2.fromOffset(0, 105),
		Size = UDim2.new(1, 0, 1, -113),
		Z = 46
	})

	evenesce:Create("UIListLayout", {
		Parent = v581.Instance,
		SortOrder = Enum.SortOrder.LayoutOrder,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		Padding = UDim.new(0, 8)
	})
	evenesce:Create("UIPadding", {
		Parent = v581.Instance,
		PaddingTop = UDim.new(0, 2),
		PaddingBottom = UDim.new(0, 6)
	})

	local function v582(p301)
		return evenesce.ConfigFolder .. "/" .. p301 .. ".json"
	end
	local function v583()
		local uDim2 = UDim2.fromOffset(230, 105 + math.clamp(#t27 * 38 + 8, 46, 202))

		if v573.IsOpen then
			evenesce:Tween({
				Size = uDim2
			}, TweenInfo.new(0.2, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), v572.Instance)
		else
			v572.Instance.Size = uDim2
		end
	end
	local function v585()
		for _, v in t27, nil, nil do
			local v588 = v.Name == evenesce.SelectedConfig and 0 or 1

			evenesce:StampResting(v.Stroke.Instance, "Transparency", v588)
			evenesce:Tween({
				Transparency = v588
			}, nil, v.Stroke.Instance)
		end
	end
	local function v589()
		local v590 = string.lower(v580.Instance.Text)

		for _, v in t27, nil, nil do
			v.Row.Instance.Visible = v590 == "" or string.find(string.lower(v.Name), v590, 1, true) ~= nil
		end
	end

	evenesce:Connect(v580.Instance:GetPropertyChangedSignal("Text"), v589)

	local u593
	local v594
	local v595 = v210({
		{
			Icon = "10734933222",
			Text = "Reset all values",
			Callback = function()
				if not u593 then
					return
				end

				local v596 = v582(u593)

				if isfile(v596) then
					evenesce:LoadConfig(readfile(v596))
					evenesce:Notification({
						Name = "Configs",
						Description = "All values reset to \"" .. u593 .. "\".",
						Icon = "rotate-ccw"
					})
				end
			end
		},
		{
			Icon = "10723344270",
			Text = "Download",
			Callback = function()
				if not u593 then
					return
				end

				local v597 = v582(u593)
				local __created

				pcall(function()
					__created = v5:JSONDecode(readfile(v597)).__created
				end)
				writefile(v597, evenesce:GetConfig(__created))
				evenesce:Notification({
					Name = "Configs",
					Description = "Saved current values into \"" .. u593 .. "\".",
					Icon = "download"
				})
			end
		},
		{
			Icon = "10747362241",
			Text = "Delete config",
			Red = true,
			Callback = function()
				if not u593 then
					return
				end

				local v599 = v582(u593)

				if isfile(v599) then
					delfile(v599)
				end

				if evenesce.SelectedConfig == u593 then
					evenesce.SelectedConfig = nil
				end

				evenesce:Notification({
					Name = "Configs",
					Description = "Deleted \"" .. u593 .. "\".",
					Icon = "trash-2"
				})
				v594()
			end
		}
	}, 55)

	v595.Host = v573

	local v600 = v140({
		Parent = evenesce.UnusedHolder.Instance,
		Visible = false,
		Size = UDim2.fromOffset(220, 98),
		Color = "Section",
		Round = 10,
		Z = 55
	})
	local v601 = v173(v600, 55, function(p302)
		local function v602()
			return v577.Instance
		end

		return v185(v602, p302)
	end, function()
		return v577.Instance
	end)

	v601.Host = v573

	local v603 = v140({
		Parent = v600.Instance,
		Pos = UDim2.fromOffset(10, 10),
		Size = UDim2.fromOffset(200, 32),
		Color = "Element",
		Round = 6,
		Clips = true,
		Z = 56
	})

	v145({
		Parent = v603.Instance,
		Icon = "circle-plus",
		Pos = UDim2.fromOffset(10, 9),
		Size = UDim2.fromOffset(14, 14),
		Color = "DimText",
		Z = 57
	})

	local v604 = v148({
		Parent = v603.Instance,
		Placeholder = "Create a new config...",
		Pos = UDim2.fromOffset(32, 0),
		Size = UDim2.new(1, -38, 1, 0),
		Z = 57
	})

	v140({
		Parent = v600.Instance,
		Pos = UDim2.fromOffset(10, 50),
		Size = UDim2.fromOffset(200, 1),
		Color = "Line",
		Z = 56
	})

	local v605 = v140({
		Parent = v600.Instance,
		Pos = UDim2.fromOffset(10, 58),
		Size = UDim2.fromOffset(200, 30),
		Color = "Accent",
		Round = 6,
		Clips = true,
		Z = 56
	})
	local v606 = v142({
		Parent = v605.Instance,
		Text = "Create",
		Size = UDim2.new(1, 0, 1, 0),
		Align = Enum.TextXAlignment.Center,
		Z = 57
	})

	v606:ChangeItemTheme({
		TextColor3 = function()
			return Color3.new(0, 0, 0)
		end
	})
	v606.Instance.TextColor3 = Color3.new(0, 0, 0)
	v147(v605.Instance, 58):Connect("MouseButton1Down", function()
		ripple(v605.Instance)

		local v607 = string.gsub(v604.Instance.Text, "[^%w _%-]", "")

		if v607 == "" then
			evenesce:Notification({
				Name = "Configs",
				Description = "Enter a config name first.",
				Icon = "alert-triangle"
			})

			return
		end

		local v608 = v582(v607)

		if isfile(v608) then
			evenesce:Notification({
				Name = "Configs",
				Description = "\"" .. v607 .. "\" already exists.",
				Icon = "alert-triangle"
			})

			return
		end

		writefile(v608, evenesce:GetConfig())
		v604.Instance.Text = ""
		v594()
		evenesce:Notification({
			Name = "Configs",
			Description = "Created \"" .. v607 .. "\".",
			Icon = "plus"
		})
	end)
	v578:Connect("MouseButton1Down", function()
		v601:SetOpen(not v601.IsOpen)
	end)

	local function v609(p303)
		local v610 = v140({
			Parent = v581.Instance,
			Size = UDim2.fromOffset(210, 30),
			Color = "Element",
			Round = 5,
			Z = 47
		})
		local v611 = evenesce:Create("UIStroke", {
			Parent = v610.Instance,
			Color = evenesce.Theme.Accent,
			Thickness = 1,
			Transparency = 1
		}):AddToTheme({
			Color = "Accent"
		})

		evenesce:StampResting(v611.Instance, "Transparency", 1)
		v142({
			Parent = v610.Instance,
			Text = p303,
			Pos = UDim2.fromOffset(10, 0),
			Size = UDim2.new(1, -44, 1, 0),
			Truncate = true,
			Z = 48
		})

		local v612 = v147(v610.Instance, 49)
		local v613 = evenesce:Create("TextButton", {
			Parent = v610.Instance,
			Name = "\0",
			FontFace = evenesce.Font,
			TextColor3 = evenesce.Theme.DimText,
			Text = "...",
			TextSize = 16,
			AutoButtonColor = false,
			BackgroundTransparency = 1,
			Position = UDim2.new(1, -28, 0, -3),
			Size = UDim2.fromOffset(28, 30),
			ZIndex = 50,
			BorderSizePixel = 0
		}):AddToTheme({
			TextColor3 = "DimText"
		})

		v612:Connect("MouseButton1Down", function()
			local v614 = v582(p303)

			if not isfile(v614) then
				return
			end

			evenesce.SelectedConfig = p303
			v585()
			evenesce:LoadConfig(readfile(v614))
			evenesce:Notification({
				Name = "Configs",
				Description = "Loaded \"" .. p303 .. "\".",
				Icon = "check"
			})
		end)
		v613:Connect("MouseButton1Down", function()
			u593 = p303
			v595.Anchor = v613.Instance
			v595:SetOpen(true)
		end)
		table.insert(t27, {
			Name = p303,
			Row = v610,
			Stroke = v611
		})
	end

	v594 = function()
		for _, v in t27, nil, nil do
			v.Row.Instance:Destroy()
		end

		t27 = {}

		if listfiles then
			for _, v in listfiles(evenesce.ConfigFolder) do
				local v619 = string.match(v, "([^/\\]+)%.json$")

				if v619 then
					v609(v619)
				end
			end
		end

		v585()
		v589()
		v583()
	end

	local v620 = v188(function()
		return v575.Instance
	end, 55, function(p304)
		local screenScale = evenesce:GetScreenScale()
		local Instance_ = v572.Instance

		return UDim2.fromOffset((Instance_.AbsolutePosition.X + Instance_.AbsoluteSize.X) / screenScale + 6 + (p304 or 0), (v575.Instance.AbsolutePosition.Y + Y) / screenScale)
	end)

	v620.Host = v573
	v620.FixedWidth = 140

	for _, v in evenesce.PresetList, nil, nil do
		local v625 = v620:AddRow(v)

		v625.Preset = v
		v625:Set(v == "Snowfall", true)
	end

	v620.OnPick = function(p305)
		evenesce:SetPreset(p305.Preset)

		for _, v in v620.Order, nil, nil do
			v:Set(v == p305)
		end
	end
	v576:Connect("MouseButton1Down", function()
		v620:SetOpen(not v620.IsOpen)
	end)
	items.ConfigsHit:Connect("MouseButton1Down", function()
		if not v573.IsOpen then
			v594()
		end

		v573:SetOpen(not v573.IsOpen)
	end)

	local v628 = v188(function()
		return items.Changer.Instance
	end, 40)

	v628.OnState = function(p306)
		evenesce:Tween({
			Rotation = p306 and 180 or 0
		}, nil, items.ChangerArrow.Instance)
	end
	v628.OnPick = function(p307)
		v628:SetOpen(false)

		if window.SelectedTab and p307.Sub then
			window.SelectedTab:ShowSub(p307.Sub)
		end
	end
	items.ChangerHit:Connect("MouseButton1Down", function()
		if not v628.IsOpen then
			if window.SelectedTab then
				v628:Clear()

				for _, v in window.SelectedTab.SubSections, nil, nil do
					local v631 = v628:AddRow(v.Name)

					v631.Sub = v
					v631:Set(v == window.CurrentSub, true)
				end
			end
		end

		v628:SetOpen(not v628.IsOpen)
	end)

	local v632 = v140({
		Parent = evenesce.UnusedHolder.Instance,
		Visible = false,
		Size = UDim2.fromOffset(220, 232),
		Color = "Section",
		Round = 10,
		Z = 45
	})
	local v633 = v173(v632, 45, function(p308)
		return v181(function()
			return items.SettingsButton.Instance
		end, p308, true, 220)
	end, function()
		return items.SettingsButton.Instance
	end)
	local tween2 = evenesce:Create("ImageLabel", {
		Parent = v632.Instance,
		Name = "\0",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(12, 12),
		Size = UDim2.fromOffset(35, 35),
		ZIndex = 46,
		BorderSizePixel = 0,
		Image = "rbxthumb://type=AvatarHeadShot&id=" .. LocalPlayer.UserId .. "&w=48&h=48"
	})

	v139(tween2)
	evenesce:Thread(function()
		pcall(function()
			v9:PreloadAsync({ tween2.Instance })
		end)
	end)
	v142({
		Parent = v632.Instance,
		Text = LocalPlayer.DisplayName,
		Pos = UDim2.fromOffset(58, 13),
		Size = UDim2.fromOffset(150, 16),
		Truncate = true,
		Z = 46
	})
	v142({
		Parent = v632.Instance,
		Text = "@" .. LocalPlayer.Name,
		TextSize = 12,
		Pos = UDim2.fromOffset(58, 31),
		Size = UDim2.fromOffset(150, 14),
		Color = "DimText",
		Truncate = true,
		Z = 46
	})
	v140({
		Parent = v632.Instance,
		Pos = UDim2.fromOffset(10, 58),
		Size = UDim2.fromOffset(200, 1),
		Color = "Line",
		Z = 46
	})

	local function v635(p309, p310, p311)
		local v636 = v140({
			Parent = v632.Instance,
			Transparency = 1,
			Pos = UDim2.fromOffset(10, p309),
			Size = UDim2.fromOffset(200, 30),
			Z = 46
		})

		v145({
			Parent = v636.Instance,
			Icon = p310,
			Pos = UDim2.fromOffset(2, 8),
			Size = UDim2.fromOffset(14, 14),
			Color = "DimText",
			Z = 47
		})
		v142({
			Parent = v636.Instance,
			Text = p311,
			Pos = UDim2.fromOffset(26, 0),
			Size = UDim2.fromOffset(140, 30),
			Z = 47
		})

		return v636
	end

	local v637 = v635(66, "10734951038", "Menu Scale")
	local v638 = v145({
		Parent = v637.Instance,
		Icon = "115907894584787",
		Rotation = 270,
		Pos = UDim2.new(1, -20, 0, 11),
		Size = UDim2.fromOffset(13, 9),
		Color = "DimText",
		Z = 47
	})
	local v639 = v147(v637.Instance, 48)
	local v640 = v188(function()
		return v637.Instance
	end, 55, function(p312)
		local screenScale = evenesce:GetScreenScale()
		local Instance_ = v632.Instance

		return UDim2.fromOffset((Instance_.AbsolutePosition.X + Instance_.AbsoluteSize.X) / screenScale + 6 + (p312 or 0), (v637.Instance.AbsolutePosition.Y + Y) / screenScale)
	end)

	v640.Host = v633
	v640.FixedWidth = 130
	v640.OnState = function(p313)
		evenesce:Tween({
			Rotation = p313 and 90 or 270
		}, nil, v638.Instance)
	end

	local t28 = {
		["50%"] = 0.5,
		["70%"] = 0.7,
		["100%"] = 1,
		["125%"] = 1.25,
		["150%"] = 1.5
	}

	for _, v in {
		"50%",
		"70%",
		"100%",
		"125%",
		"150%"
	}, nil, nil do
		v640:AddRow(v):Set(v == "100%", true)
	end

	v640.OnPick = function(p314)
		for _, v in v640.Order, nil, nil do
			v:Set(v == p314, true)
		end

		evenesce:SetUIScale(t28[p314.Name] or 1)
	end
	v639:Connect("MouseButton1Down", function()
		v640:SetOpen(not v640.IsOpen)
	end)

	local v648 = v635(98, "10734898756", "Style")
	local v649 = v145({
		Parent = v648.Instance,
		Icon = "115907894584787",
		Rotation = 270,
		Pos = UDim2.new(1, -20, 0, 11),
		Size = UDim2.fromOffset(13, 9),
		Color = "DimText",
		Z = 47
	})
	local v650 = v147(v648.Instance, 48)
	local v651 = v188(function()
		return v648.Instance
	end, 55, function(p315)
		local screenScale = evenesce:GetScreenScale()
		local Instance_ = v632.Instance

		return UDim2.fromOffset((Instance_.AbsolutePosition.X + Instance_.AbsoluteSize.X) / screenScale + 6 + (p315 or 0), (v648.Instance.AbsolutePosition.Y + Y) / screenScale)
	end)

	v651.Host = v633
	v651.FixedWidth = 130
	v651.OnState = function(p316)
		local v654 = evenesce
		local Tween = evenesce.Tween

		Tween(v654, {
			Rotation = p316 and 90 or 270
		}, nil, v649.Instance)
	end

	for _, v in evenesce.PresetList, nil, nil do
		v651:AddRow(v):Set(v == "Snowfall", true)
	end

	v651.OnPick = function(p317)
		for _, v in v651.Order, nil, nil do
			v:Set(v == p317)
		end

		evenesce:SetPreset(p317.Name)
	end
	v650:Connect("MouseButton1Down", function()
		v651:SetOpen(not v651.IsOpen)
	end)

	local v660 = v635(130, "10723433811", "Hide Watermark")
	local v661 = v163(v660.Instance, UDim2.new(1, -22, 0, 6), 47)

	v661:SetVisual(evenesce.WatermarkHidden, true)
	v147(v660.Instance, 48):Connect("MouseButton1Down", function()
		evenesce.WatermarkHidden = not evenesce.WatermarkHidden
		v661:SetVisual(evenesce.WatermarkHidden)

		if evenesce.WatermarkBar then
			evenesce.WatermarkBar:FadeDescendants(not evenesce.WatermarkHidden)
		end
	end)

	local v662 = v635(162, "bell-off", "Hide Notifications")
	local v663 = v163(v662.Instance, UDim2.new(1, -22, 0, 6), 47)

	v663:SetVisual(evenesce.NotifsHidden, true)
	v147(v662.Instance, 48):Connect("MouseButton1Down", function()
		evenesce.NotifsHidden = not evenesce.NotifsHidden
		v663:SetVisual(evenesce.NotifsHidden)
	end)

	local v664 = v635(194, "keyboard", "Hide Keybind List")
	local v665 = v163(v664.Instance, UDim2.new(1, -22, 0, 6), 47)

	v665:SetVisual(evenesce.KeybindsHidden, true)
	v147(v664.Instance, 48):Connect("MouseButton1Down", function()
		evenesce.KeybindsHidden = not evenesce.KeybindsHidden
		v665:SetVisual(evenesce.KeybindsHidden)

		if evenesce.KeybindListObj then
			if evenesce.KeybindsHidden then
				evenesce.KeybindListObj.Frame:FadeDescendants(false)
			else
				evenesce.KeybindListObj:Reflow()

				if evenesce.KeybindListObj.Frame.Instance.Visible then
					evenesce.KeybindListObj.Frame:FadeDescendants(true)
				end
			end
		end
	end)
	items.SettingsHit:Connect("MouseButton1Down", function()
		v633:SetOpen(not v633.IsOpen)
	end)
	window.Watermark = function()
		local v666 = v140({
			Parent = evenesce.Holder.Instance,
			Anchor = Vector2.new(0.5, 0),
			Pos = UDim2.new(0.5, 0, 0, 12),
			Size = UDim2.fromOffset(0, v14 and 28 or 34),
			Color = "Background",
			Round = 8,
			Z = 25
		})

		v666.Instance.AutomaticSize = Enum.AutomaticSize.X
		evenesce:Create("UIStroke", {
			Parent = v666.Instance,
			Color = evenesce.Theme.Line,
			Thickness = 1
		}):AddToTheme({
			Color = "Line"
		})
		evenesce:Create("UIPadding", {
			Parent = v666.Instance,
			PaddingLeft = UDim.new(0, 12),
			PaddingRight = UDim.new(0, 12)
		})
		evenesce:Create("UIListLayout", {
			Parent = v666.Instance,
			FillDirection = Enum.FillDirection.Horizontal,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			SortOrder = Enum.SortOrder.LayoutOrder,
			Padding = UDim.new(0, 10)
		})

		local n12 = 0

		local function v668()
			n12 += 1

			return n12
		end

		local v669 = v145({
			Parent = v666.Instance,
			Icon = window.Icon,
			Size = UDim2.fromOffset(16, 16),
			Z = 26
		})

		v669.Instance.LayoutOrder = v668()

		local v670 = v142({
			Parent = v666.Instance,
			Text = window.Name,
			Size = UDim2.new(0, 0, 1, 0),
			Z = 26
		})

		v670.Instance.FontFace = evenesce.TitleFont
		v670.Instance.AutomaticSize = Enum.AutomaticSize.X
		v670.Instance.LayoutOrder = v668()
		evenesce:Create("UIPadding", {
			Parent = v670.Instance,
			PaddingTop = UDim.new(0, 5)
		})

		local function v671()
			v140({
				Parent = v666.Instance,
				Size = UDim2.fromOffset(1, 14),
				Color = "Line",
				Z = 26
			}).Instance.LayoutOrder = v668()
		end
		local function v672(p318)
			local v673 = v142({
				Parent = v666.Instance,
				Text = p318,
				TextSize = 13,
				Size = UDim2.fromOffset(0, 16),
				Color = "DimText",
				Z = 26
			})

			v673.Instance.AutomaticSize = Enum.AutomaticSize.X
			v673.Instance.LayoutOrder = v668()

			return v673
		end

		v671()

		local v674 = v672("...")

		v671()

		local v675 = v672("0 fps")

		v671()

		local v676 = v672("0 ms")

		v671()

		local v677 = v672(os.date("%H:%M:%S"))

		evenesce:Thread(function()
			local ok3, result3 = pcall(function()
				return v8:GetProductInfo(game.PlaceId)
			end)
			local Instance_ = v674.Instance
			local Name = ok3 and result3.Name

			Instance_.Text = Name or "Unknown"
		end)

		local n13 = 0

		evenesce:Connect(v4.RenderStepped, function()
			n13 += 1
		end)
		evenesce:Thread(function()
			while task.wait(0.5) do
				v675.Instance.Text = tostring(n13 * 2) .. " fps"
				n13 = 0

				local n14 = 0

				pcall(function()
					n14 = math.floor(v10.Network.ServerStatsItem["Data Ping"]:GetValue())
				end)
				v676.Instance.Text = tostring(n14) .. " ms"
				v677.Instance.Text = os.date("%H:%M:%S")
			end
		end)
		v666.Instance.Visible = not evenesce.WatermarkHidden
		evenesce.WatermarkBar = v666
		evenesce:MakeDraggable(v666.Instance)

		return {
			Instance = v666.Instance,
			SetIcon = function(p319, p320)
				v20(v669.Instance, p320)
			end,
			SetName = function(p321, p322)
				v670.Instance.Text = p322
			end
		}
	end
	window.PlayIntro = function()
		if window.IntroPlayed then
			return
		end

		window.IntroPlayed = true
		items.MainFrame.Instance.Visible = true

		local tweenInfo = TweenInfo.new(0.35, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)

		evenesce:Tween({
			BackgroundTransparency = 0
		}, tweenInfo, items.MainFrame.Instance)
		evenesce:Tween({
			BackgroundTransparency = 0
		}, tweenInfo, items.TabsHolder.Instance)
		evenesce:Tween({
			BackgroundTransparency = 0
		}, tweenInfo, items.HolderPatch.Instance)
		evenesce:StampResting(items.HubIcon.Instance, "ImageTransparency", 0)
		evenesce:StampResting(items.HubName.Instance, "TextTransparency", 0)
		items.HubIcon.Instance.Position = UDim2.fromOffset(-8, 12)
		evenesce:Tween({
			Position = UDim2.fromOffset(15, 12),
			ImageTransparency = 0
		}, TweenInfo.new(0.4, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), items.HubIcon.Instance)
		task.delay(0.06, function()
			items.HubName.Instance.Position = UDim2.fromOffset(31, 15)
			evenesce:Tween({
				Position = UDim2.fromOffset(51, 15),
				TextTransparency = 0
			}, TweenInfo.new(0.4, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), items.HubName.Instance)
		end)

		for k, v in window.SidebarOrder, nil, nil do
			task.delay(0.15 + k * 0.055, function()
				v.Object.Instance.Position = UDim2.fromOffset(v.X - 20, v.Y)
				evenesce:Tween({
					Position = UDim2.fromOffset(v.X, v.Y)
				}, TweenInfo.new(0.35, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), v.Object.Instance)
				v.Object:FadeDescendants(true)
			end)
		end

		task.delay(0.25, function()
			for _, v in {
				items.ConfigsButton,
				items.Changer,
				items.SettingsButton
			}, nil, nil do
				v:FadeDescendants(true)
			end

			if items.CloseButton then
				items.CloseButton:FadeDescendants(true)
			end
		end)
		task.delay(0.1, function()
			window:UpdateHeader(true)

			if window.CurrentSub then
				window.CurrentSub:Show()
			end
		end)
	end
	evenesce:Thread(function()
		task.wait(0.1)
		window:PlayIntro()
	end)
	window.Tab = function(p323, p324)
		local v689 = p324 or {}
		local selectedTab = {
			Name = v689.Name or "Tab",
			Window = window,
			SubSections = {},
			Current = nil,
			Selected = false
		}
		local v691 = 112 + window.TabCount * 36

		window.TabCount += 1

		local v692 = v140({
			Parent = items.TabsHolder.Instance,
			Visible = window.IntroPlayed,
			Transparency = 1,
			Pos = UDim2.fromOffset(0, v691),
			Size = UDim2.new(1, 0, 0, 31),
			Color = "Selected",
			Z = 3
		})

		v692.Instance.BackgroundTransparency = 1

		local v693 = v140({
			Parent = v692.Instance,
			Pos = UDim2.fromOffset(0, 7),
			Size = UDim2.fromOffset(3, 17),
			Color = "Accent",
			Transparency = 1,
			Round = true,
			Z = 4
		})
		local v694 = v145({
			Parent = v692.Instance,
			Icon = v689.Icon or "box",
			Pos = UDim2.fromOffset(12, 8),
			Size = UDim2.fromOffset(15, 15),
			Color = "DimText",
			Z = 4
		})
		local v695 = v142({
			Parent = v692.Instance,
			Text = selectedTab.Name,
			Pos = UDim2.fromOffset(42, 0),
			Size = UDim2.new(1, -55, 1, 0),
			Color = "DimText",
			Truncate = true,
			Z = 4
		})
		local v696 = v147(v692.Instance, 5)

		table.insert(window.SidebarOrder, {
			Object = v692,
			X = 0,
			Y = v691
		})

		local function setVisuals(p325, p326)
			selectedTab.Selected = p325

			local tweenInfo = p326 and TweenInfo.new(0) or nil
			local v699 = evenesce
			local StampResting = evenesce.StampResting
			local Instance_ = v692.Instance
			local s5 = "BackgroundTransparency"

			StampResting(v699, Instance_, s5, p325 and 0 or 1)
			evenesce:StampResting(v693.Instance, s5, p325 and 0 or 1)
			evenesce:Tween({
				BackgroundTransparency = p325 and 0 or 1
			}, tweenInfo, v692.Instance)
			evenesce:Tween({
				BackgroundTransparency = p325 and 0 or 1
			}, tweenInfo, v693.Instance)
			v694:ChangeItemTheme({
				ImageColor3 = p325 and "Text" or "DimText"
			})
			v695:ChangeItemTheme({
				TextColor3 = p325 and "Text" or "DimText"
			})
			evenesce:Tween({
				ImageColor3 = p325 and evenesce.Theme.Text or evenesce.Theme.DimText
			}, tweenInfo, v694.Instance)
			evenesce:Tween({
				TextColor3 = p325 and evenesce.Theme.Text or evenesce.Theme.DimText
			}, tweenInfo, v695.Instance)
			evenesce:Tween({
				Position = UDim2.fromOffset(p325 and 18 or 12, 8)
			}, tweenInfo, v694.Instance)
			evenesce:Tween({
				Position = UDim2.fromOffset(p325 and 48 or 42, 0)
			}, tweenInfo, v695.Instance)
		end

		selectedTab.SetVisuals = setVisuals
		selectedTab.ShowSub = function(p327, p328, p329)
			if not p328 then
				if window.IntroPlayed then
					window:UpdateHeader(true)
				end

				return
			end

			if not (window.CurrentSub ~= p328 or p329) then
				return
			end

			local CurrentSub = window.CurrentSub

			selectedTab.Current = p328
			window.CurrentSub = p328

			if not window.IntroPlayed then
				window:UpdateHeader(false)

				return
			end

			if CurrentSub and CurrentSub ~= p328 then
				CurrentSub:Hide()
			end

			p328:Show()
			window:UpdateHeader(true)
		end
		selectedTab.Select = function()
			if window.SelectedTab == selectedTab then
				return
			end

			if window.SelectedTab then
				window.SelectedTab.SetVisuals(false)
			end

			window.SelectedTab = selectedTab
			setVisuals(true)
			selectedTab:ShowSub(selectedTab.Current or selectedTab.SubSections[1], true)
		end
		v696:Connect("MouseButton1Down", function()
			selectedTab:Select()
		end)
		selectedTab.SubSection = function(p330, p331)
			local v704 = p331 or {}
			local Name = v704.Name
			local t29 = {
				Name = Name or "Main",
				Tab = selectedTab,
				Window = window,
				Active = false,
				ShowToken = 0,
				OneColumn = v704.OneColumn
			}
			local v707 = v140({
				Parent = evenesce.UnusedHolder.Instance,
				Transparency = 1,
				Size = UDim2.new(1, 0, 1, 0),
				Z = 2
			})

			t29.Content = v707

			local v708 = math.floor(v505 / 2)
			local v709 = t29.OneColumn and v505 - 30 or v708 - 22
			local v710 = t29.OneColumn and 15 or 11
			local columns = {}

			local function v712(p332, p333)
				return {
					Scroll = v150({
						Parent = v707.Instance,
						Pos = UDim2.fromOffset(p332, 0),
						Size = UDim2.fromOffset(p333, v506),
						Z = 2
					}),
					Sections = {}
				}
			end

			if t29.OneColumn then
				columns[1] = v712(0, v505)
			else
				columns[1] = v712(0, v708)
				columns[2] = v712(v708, v708)
			end

			t29.Columns = columns

			local function v713(p334)
				local n15 = 6

				for _, v in p334.Sections, nil, nil do
					v.Label.Instance.Position = UDim2.fromOffset(v710 + 2, n15)
					v.Frame.Instance.Position = UDim2.fromOffset(v710, n15 + 25)
					n15 += 25 + v.NextY + 16
				end

				p334.Scroll.Instance.CanvasSize = UDim2.fromOffset(0, n15 + 10)
			end

			local s6 = "Show"

			local function v718()
				t29.ShowToken += 1

				local ShowToken = t29.ShowToken

				t29.Active = true
				v707:CancelFade()
				v707.Instance.Parent = items.ContentArea.Instance
				v707.Instance.Visible = true

				local n16 = 0

				for _, v in columns, nil, nil do
					for _, v12 in v.Sections, nil, nil do
						n16 += 1
						evenesce:StampResting(v12.Label.Instance, "TextTransparency", 0)
						evenesce:StampResting(v12.Frame.Instance, "BackgroundTransparency", 0)
						v12.Label.Instance.TextTransparency = 1
						v12.Frame.Instance.BackgroundTransparency = 1

						for _, v13 in v12.Dividers, nil, nil do
							evenesce:StampResting(v13.Instance, "BackgroundTransparency", 0)
							v13.Instance.BackgroundTransparency = 1
						end

						for _, v13 in v12.Rows, nil, nil do
							v13.Object:CancelFade()
							v13.Object.Instance.Visible = false
						end

						task.delay((n16 - 1) * 0.07, function()
							if t29.ShowToken ~= ShowToken or not t29.Active then
								return
							end

							evenesce:Tween({
								TextTransparency = 0
							}, nil, v12.Label.Instance)
							evenesce:Tween({
								BackgroundTransparency = 0
							}, nil, v12.Frame.Instance)

							for _, v13 in v12.Dividers, nil, nil do
								evenesce:Tween({
									BackgroundTransparency = 0
								}, nil, v13.Instance)
							end

							for k, v13 in v12.Rows, nil, nil do
								task.delay(k * 0.045, function()
									if t29.ShowToken ~= ShowToken or not t29.Active then
										v13.Object.Instance.Visible = true
										v13.Object.Instance.Position = UDim2.fromOffset(0, v13.Y)

										return
									end

									v13.Object.Instance.Visible = true
									v13.Object.Instance.Position = UDim2.fromOffset(-18, v13.Y)
									evenesce:Tween({
										Position = UDim2.fromOffset(0, v13.Y)
									}, TweenInfo.new(0.3, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), v13.Object.Instance)
									v13.Object:FadeDescendants(true)
								end)
							end
						end)
					end
				end
			end

			t29[s6] = v718
			t29.Hide = function()
				t29.Active = false
				t29.ShowToken += 1

				for _, v in columns, nil, nil do
					for _, v12 in v.Sections, nil, nil do
						for _, v13 in v12.Rows, nil, nil do
							v13.Object:CancelFade()
						end
					end
				end

				v707:FadeDescendants(false, function()
					if t29.Active then
						return
					end

					v707:ResetFade()

					for _, v in columns, nil, nil do
						for _, v12 in v.Sections, nil, nil do
							v12.Label.Instance.TextTransparency = 0
							v12.Frame.Instance.BackgroundTransparency = 0

							for _, v13 in v12.Dividers, nil, nil do
								v13.Instance.BackgroundTransparency = 0
							end

							for _, v13 in v12.Rows, nil, nil do
								v13.Object.Instance.Visible = true
								v13.Object.Instance.Position = UDim2.fromOffset(0, v13.Y)
							end
						end
					end

					v707.Instance.Parent = evenesce.UnusedHolder.Instance
				end)
			end
			t29.Section = function(p335, p336)
				local v747 = p336 or {}
				local v748 = not t29.OneColumn and v747.Side == "Right" and columns[2] or columns[1]
				local obj = setmetatable({
					SubSection = t29,
					NameText = v747.Name or "Section",
					HostPopup = nil
				}, evenesce)

				obj.Label = v142({
					Parent = v748.Scroll.Instance,
					Text = obj.NameText,
					TextSize = 15,
					Size = UDim2.fromOffset(v709 - 4, 19),
					Color = "DimText",
					Truncate = true,
					Z = 3
				})

				local v750 = v140({
					Parent = v748.Scroll.Instance,
					Pos = UDim2.fromOffset(v710, 25),
					Size = UDim2.fromOffset(v709, 0),
					Color = "Section",
					Round = 10,
					Z = 3
				})

				v283(obj, v750, v709, function()
					v750.Instance.Size = UDim2.fromOffset(v709, obj.NextY)
					v713(v748)
				end)
				table.insert(v748.Sections, obj)
				v713(v748)

				return obj
			end
			table.insert(selectedTab.SubSections, t29)

			if window.SelectedTab == selectedTab and (v704.Default or not window.CurrentSub) then
				selectedTab:ShowSub(t29, true)
			end

			return t29
		end
		table.insert(window.Tabs, selectedTab)

		if not window.SelectedTab then
			selectedTab:Select()
		end

		return selectedTab
	end
	window:UpdateHeader(false)

	return window
end
evenesce:Connect(v4.Heartbeat, function()
	if evenesce.ThemeDirty then
		evenesce.ThemeDirty = false
		evenesce:ApplyThemeInstant()
	end
end)
getgenv().Evenesce = evenesce

-- ================================================================
-- SWIFTNOOB UNIFIED MODULE INTEGRATION
-- ================================================================

local SwiftnoobEnv = (getgenv and getgenv()) or _G
SwiftnoobEnv.SwiftnoobModules = {}
local SwiftnoobModules = SwiftnoobEnv.SwiftnoobModules
local SwiftnoobTouch = game:GetService("UserInputService").TouchEnabled
if SwiftnoobTouch then
    evenesce.WindowWidth = 760
    evenesce.WindowHeight = 540
    evenesce.SidebarWidth = 175
else
    evenesce.WindowWidth = 800
    evenesce.WindowHeight = 500
    evenesce.SidebarWidth = 210
end
evenesce:SetUIScale(evenesce.UserScale)

local SwiftnoobWindow = evenesce:Window({ Name = "Swiftnoob", Icon = "crosshair" })
local SwiftnoobTabs = {}
for _, spec in ipairs({
    {"Combat", "crosshair"}, {"Visuals", "eye"}, {"Movements", "move"},
    {"Spoof", "user-round"}, {"Automation", "workflow"}, {"Settings", "settings"},
}) do
    SwiftnoobTabs[spec[1]] = SwiftnoobWindow:Tab({ Name = spec[1], Icon = spec[2] })
end

local SwiftnoobRootSubs = {}
local SwiftnoobDefaultSubSelected = {}
local function SwiftnoobSection(tabName, subName, groupName, side)
    local tab = SwiftnoobTabs[tabName]
    local cacheKey = tabName .. "::" .. tostring(subName or groupName)
    local sub = SwiftnoobRootSubs[cacheKey]
    if not sub then
        local makeDefault = not SwiftnoobDefaultSubSelected[tabName]
        sub = tab:SubSection({ Name = subName or groupName, Default = makeDefault })
        SwiftnoobRootSubs[cacheKey] = sub
        SwiftnoobDefaultSubSelected[tabName] = true
    end
    return sub:Section({ Name = groupName or subName or "Controls", Side = side or "Left" })
end

local function SwiftnoobNoopMethod() end
local SwiftnoobNoop = setmetatable({}, { __index = function() return function() end end })
function SwiftnoobNoop:SetLibrary() end
function SwiftnoobNoop:IgnoreThemeSettings() end
function SwiftnoobNoop:SetIgnoreIndexes() end
function SwiftnoobNoop:SetFolder() end
function SwiftnoobNoop:BuildConfigSection() end
function SwiftnoobNoop:ApplyToTab() end
function SwiftnoobNoop:LoadAutoloadConfig() end

local function SwiftnoobToList(value)
    if type(value) ~= "table" then return value end
    local out = {}
    for k, v in pairs(value) do
        if type(k) == "number" then out[#out + 1] = v
        elseif v then out[#out + 1] = k end
    end
    return out
end
local function SwiftnoobToSet(value)
    if type(value) ~= "table" then return value end
    local out = {}
    for k, v in pairs(value) do
        if type(k) == "number" then out[tostring(v)] = true
        elseif v then out[tostring(k)] = true end
    end
    return out
end

local function SwiftnoobBridgeFor(moduleName, defaultTab)
    local bridge = { Options = {}, Toggles = {}, KeybindFrame = { Visible = false }, Unloaded = false }
    local callbacks = {}
    local currentTabName = defaultTab
    local moduleSub = nil
    local function makeControl(kind, id, opts, section)
        opts = opts or {}
        local name = opts.Text or opts.Name or id
        local cbList = {}
        local originalCallback = opts.Callback or opts.Func
        local config = {}
        if kind == "Toggle" then
            config = { Name = name, Default = opts.Default == true, Callback = function(v)
                if originalCallback then pcall(originalCallback, v) end
                for _, f in ipairs(cbList) do pcall(f, v) end
            end }
        elseif kind == "Slider" then
            config = { Name = name, Min = opts.Min or 0, Max = opts.Max or 100, Default = opts.Default or opts.Min or 0, Float = opts.Rounding == 0 and 1 or (opts.Rounding and 10 ^ (-opts.Rounding) or 1), Suffix = opts.Suffix or "", Callback = function(v)
                if originalCallback then pcall(originalCallback, v) end
                for _, f in ipairs(cbList) do pcall(f, v) end
            end }
        elseif kind == "Dropdown" then
            local values = opts.Values or opts.Options or {}
            local default = opts.Default
            if type(default) == "number" then default = values[default] end
            config = { Name = name, Options = values, Default = opts.Multi and {} or default, Multi = opts.Multi == true, Callback = function(v)
                local delivered = opts.Multi and SwiftnoobToSet(v) or v
                if originalCallback then pcall(originalCallback, delivered) end
                for _, f in ipairs(cbList) do pcall(f, delivered) end
            end }
        elseif kind == "Input" then
            config = { Name = name, Default = opts.Default or "", Placeholder = opts.Placeholder or "", Callback = function(v)
                if originalCallback then pcall(originalCallback, v) end
                for _, f in ipairs(cbList) do pcall(f, v) end
            end }
        end
        local control
        if kind == "Toggle" then control = section:Toggle(config)
        elseif kind == "Slider" then control = section:Slider(config)
        elseif kind == "Dropdown" then control = section:Dropdown(config)
        elseif kind == "Input" then control = section:Textbox(config) end
        local wrapper = {}
        function wrapper:OnChanged(fn) if type(fn) == "function" then table.insert(cbList, fn) end end
        function wrapper:SetValue(v)
            if kind == "Dropdown" and opts.Multi then v = SwiftnoobToList(v) end
            if kind == "Input" and control and control.Set then control:Set(1, v)
            elseif control and control.Set then control:Set(v) end
        end
        function wrapper:SetValues(values)
            if control and control.Refresh then control:Refresh(values) end
        end
        function wrapper:AddColorPicker(colorId, colorOpts)
            colorOpts = colorOpts or {}
            local colorControl = section:Colorpicker({ Name = colorOpts.Title or colorId, Default = colorOpts.Default, Callback = colorOpts.Callback })
            return wrapper
        end
        setmetatable(wrapper, { __index = function(_, key)
            if key == "Value" then
                local value = control and control.Value
                if kind == "Input" and control and control.Get then return control:Get(1) end
                if kind == "Dropdown" and opts.Multi then return SwiftnoobToSet(value) end
                return value
            end
            if key == "Min" then return control and control.MinValue end
            if key == "Max" then return control and control.MaxValue end
        end })
        bridge[kind == "Toggle" and "Toggles" or "Options"][id] = wrapper
        return wrapper
    end
    local function makeGroup(section, groupName)
        local group = {}
        function group:AddToggle(id, opts) return makeControl("Toggle", id, opts, section) end
        function group:AddSlider(id, opts) return makeControl("Slider", id, opts, section) end
        function group:AddDropdown(id, opts) return makeControl("Dropdown", id, opts, section) end
        function group:AddInput(id, opts) return makeControl("Input", id, opts, section) end
        function group:AddButton(a, b)
            local opts = type(a) == "table" and a or { Text = a, Func = b }
            return section:Button({ Name = opts.Text or "Button", Callback = opts.Func or opts.Callback })
        end
        function group:AddLabel(text)
            local p = section:Paragraph({ Name = tostring(text), Content = "" })
            local label = {}
            function label:AddKeyPicker() return label end
            function label:AddColorPicker(id, opts)
                opts = opts or {}
                section:Colorpicker({ Name = opts.Title or id, Default = opts.Default, Callback = opts.Callback })
                return label
            end
            function label:SetText(value) if p and p.SetContent then p:SetContent(tostring(value)) end end
            return label
        end
        function group:AddDivider() return section:Paragraph({ Name = "", Content = "" }) end
        function group:AddDependencyBox()
            local dep = {}
            for k, v in pairs(group) do dep[k] = v end
            function dep:SetupDependencies() end
            return dep
        end
        function group:SetupDependencies() end
        return group
    end
    local dummyGroup = {}
    function dummyGroup:AddToggle() return { Value = false, SetValue = function() end, OnChanged = function() end } end
    function dummyGroup:AddSlider() return { Value = 0, SetValue = function() end, OnChanged = function() end } end
    function dummyGroup:AddDropdown() return { Value = nil, SetValue = function() end, SetValues = function() end, OnChanged = function() end } end
    function dummyGroup:AddInput() return { Value = "", SetValue = function() end, OnChanged = function() end } end
    function dummyGroup:AddButton() end
    function dummyGroup:AddDivider() end
    function dummyGroup:AddLabel() return { AddKeyPicker = function(self) return self end, AddColorPicker = function(self) return self end } end
    function dummyGroup:AddDependencyBox() return dummyGroup end
    function dummyGroup:SetupDependencies() end
    local dummyTab = setmetatable({}, { __index = function() return function() return dummyGroup end end })
    function bridge:CreateWindow(opts)
        local window = {}
        function window:AddTab(name)
            if name == "UI Settings" or name == "Settings" then return dummyTab end
            local map = ({ Visual = "Visuals", Movement = "Movements", Automation = "Automation", Spoof = "Spoof" })[name] or defaultTab
            currentTabName = map
            moduleSub = SwiftnoobTabs[map]:SubSection({ Name = moduleName, Default = true })
            local tab = {}
            function tab:AddLeftGroupbox(groupName) return makeGroup(moduleSub:Section({ Name = groupName, Side = "Left" }), groupName) end
            function tab:AddRightGroupbox(groupName) return makeGroup(moduleSub:Section({ Name = groupName, Side = "Right" }), groupName) end
            return tab
        end
        return window
    end
    function bridge:OnUnload(fn) if type(fn) == "function" then table.insert(callbacks, fn) end end
    function bridge:Unload()
        if bridge.Unloaded then return end
        bridge.Unloaded = true
        for i = #callbacks, 1, -1 do pcall(callbacks[i]) end
        table.clear(callbacks)
    end
    function bridge:Notify(message, duration)
        pcall(function() evenesce:Notification({ Title = "Swiftnoob", Content = tostring(message), Duration = duration or 4 }) end)
    end
    function bridge:Toggle()
        if SwiftnoobWindow and SwiftnoobWindow.SetOpen then SwiftnoobWindow:SetOpen(not SwiftnoobWindow.IsOpen) end
    end
    bridge.ToggleKeybind = { Value = "RightShift" }
    bridge.ShowCustomCursor = false
    bridge.NotifySide = "Right"
    return bridge
end

local SwiftnoobBridges = {}
local function SwiftnoobRunModule(name, source, tabName)
    local bridge = SwiftnoobBridgeFor(name, tabName)
    SwiftnoobBridges[name] = bridge
    SwiftnoobEnv.SwiftnoobBridge = bridge
    SwiftnoobEnv.SwiftnoobNoop = SwiftnoobNoop
    local moduleEnv = setmetatable({ SwiftnoobBridge = bridge, SwiftnoobNoop = SwiftnoobNoop, SwiftnoobModules = SwiftnoobModules }, { __index = SwiftnoobEnv })
    local chunk, compileError = loadstring(source, "@Swiftnoob/" .. name)
    if not chunk then warn("[Swiftnoob] " .. name .. " compile error: " .. tostring(compileError)); return false end
    if setfenv then setfenv(chunk, moduleEnv) end
    local ok, result = pcall(chunk)
    if not ok then warn("[Swiftnoob] " .. name .. " failed: " .. tostring(result)); return false end
    return true, result
end


local AimSection = SwiftnoobSection("Combat", "Aim", "Aimbot", "Left")
local SilentSection = SwiftnoobSection("Combat", "Aim", "Silent Aim", "Right")
local TriggerSection = SwiftnoobSection("Combat", "Automation", "Triggerbot", "Left")
local RageSection = SwiftnoobSection("Combat", "Automation", "Ragebot", "Right")
local WeaponSection = SwiftnoobSection("Combat", "Weapons", "Weapon Mods", "Left")
local SkinSection = SwiftnoobSection("Combat", "Weapons", "Skin Changer", "Right")

local configControlIndex = 0
local function nextConfigFlag()
    configControlIndex += 1
    return "SwiftnoobControl_" .. tostring(configControlIndex)
end
local function addToggle(section, label, settings, key, default, refresh)
    local initial = default == true
    if settings and settings[key] ~= nil then initial = settings[key] end
    section:Toggle({ Name = label, Flag = nextConfigFlag(), Default = initial, Callback = function(v)
        if settings then settings[key] = v end
        if refresh then pcall(refresh) end
    end })
end
local function addSlider(section, label, settings, key, min, max, default, float, refresh)
    section:Slider({ Name = label, Flag = nextConfigFlag(), Min = min, Max = max, Default = settings and settings[key] or default, Float = float or 1, Callback = function(v)
        if settings then settings[key] = v end
        if refresh then pcall(refresh) end
    end })
end
local function addDropdown(section, label, settings, key, values, default)
    section:Dropdown({ Name = label, Flag = nextConfigFlag(), Options = values, Default = settings and settings[key] or default, Callback = function(v) if settings then settings[key] = v end end })
end


local SOURCE_Aimbot = [=[
-- Lunyx bench: Aimbot with toggle UI
-- RightShift hides/shows the menu. Hold RMB to aim (when Aimbot is on).

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local CoreGui = game:GetService("CoreGui")

local LocalPlayer = Players.LocalPlayer
local Controllers = LocalPlayer.PlayerScripts:WaitForChild("Controllers")
local CameraController = require(Controllers:WaitForChild("CameraController"))

-- single instance guard
local env = getgenv and getgenv() or _G
if env.LunyxBench then
	pcall(env.LunyxBench.Unload)
end

local Settings = {
	Aimbot = false,
	TeamCheck = true,
	WallCheck = true,
	ShowFOV = false,
	FOV = 150, -- pixels from screen center
	AimMode = "Linear", -- Lock | Linear | AI | Spring
	Speed = 0.1, -- 0.01..1, used by Linear / AI / Spring (Lock ignores it)
	MaxDistance = 2500,
	AimPart = "Head",
	AimKey = Enum.UserInputType.MouseButton2,
}

local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude
rayParams.IgnoreWater = true

local function isEnemy(player: Player): boolean
	if player == LocalPlayer then
		return false
	end
	if Settings.TeamCheck then
		local mine = LocalPlayer:GetAttribute("TeamID")
		if mine ~= nil and player:GetAttribute("TeamID") == mine then
			return false
		end
	end
	return true
end

local function isAlive(character: Model?): boolean
	local humanoid = character and character:FindFirstChildWhichIsA("Humanoid")
	return humanoid ~= nil and humanoid.Health > 0
end

local function visible(camera: Camera, part: BasePart, character: Model): boolean
	local myCharacter = LocalPlayer.Character
	rayParams.FilterDescendantsInstances = myCharacter and { myCharacter } or {}
	local origin = camera.CFrame.Position
	local result = workspace:Raycast(origin, part.Position - origin, rayParams)
	return result == nil or result.Instance:IsDescendantOf(character)
end

local function getTarget(camera: Camera): BasePart?
	local viewport = camera.ViewportSize
	local center = Vector2.new(viewport.X / 2, viewport.Y / 2)
	local best, bestDist = nil, Settings.FOV

	for _, player in Players:GetPlayers() do
		local character = player.Character
		if isEnemy(player) and character and isAlive(character) then
			local part = character:FindFirstChild(Settings.AimPart) or character:FindFirstChild("HumanoidRootPart")
			if part and part:IsA("BasePart") then
				local worldDist = (part.Position - camera.CFrame.Position).Magnitude
				if worldDist <= Settings.MaxDistance then
					local screen, onScreen = camera:WorldToViewportPoint(part.Position)
					if onScreen then
						local d = (Vector2.new(screen.X, screen.Y) - center).Magnitude
						if d < bestDist and (not Settings.WallCheck or visible(camera, part, character)) then
							best, bestDist = part, d
						end
					end
				end
			end
		end
	end
	return best
end

local AIM_MODES = { "Lock", "Linear", "AI", "Spring" }
local springVP, springVY, lastMode = 0, 0, nil

local function resetAim()
	springVP, springVY = 0, 0
end

local function pixelsPerRadian(camera: Camera): number
	return (camera.ViewportSize.Y / 2) / math.tan(math.rad(camera.FieldOfView) / 2)
end

-- critically damped spring (same SmoothDamp form the reference script uses)
local function smoothDamp(current: number, target: number, velocity: number, smoothTime: number, dt: number)
	local omega = 2 / math.max(smoothTime, 0.0001)
	local x = omega * dt
	local decay = 1 / (1 + x + 0.48 * x * x + 0.235 * x * x * x)
	local change = current - target
	local temp = (velocity + omega * change) * dt
	velocity = (velocity - omega * temp) * decay
	local output = target + (change + temp) * decay
	if (target - current > 0) == (output > target) then
		output, velocity = target, 0
	end
	return output, velocity
end

local function aimAt(camera: Camera, part: BasePart, dt: number)
	dt = math.clamp(dt or 1 / 60, 1 / 240, 0.1)
	local dir = (part.Position - camera.CFrame.Position).Unit
	local targetPitch = math.asin(math.clamp(dir.Y, -1, 1))
	local targetYaw = math.atan2(-dir.X, -dir.Z)

	local current = CameraController.Rotation
	local dYaw = (targetYaw - current.Y + math.pi) % (2 * math.pi) - math.pi
	local dPitch = targetPitch - current.X

	local mode = Settings.AimMode
	local speed = math.clamp(Settings.Speed, 0.01, 1)
	if mode ~= lastMode then
		resetAim()
		lastMode = mode
	end

	local ppr = pixelsPerRadian(camera)
	local dist = math.sqrt(dPitch * dPitch + dYaw * dYaw)
	local stepP, stepY = 0, 0

	if mode == "Lock" then
		-- snap straight onto the target every frame
		stepP, stepY = dPitch, dYaw
	elseif mode == "Linear" then
		-- constant-speed pursuit: up to speed*10 px per 60fps frame, stops inside 1 px
		if dist < 1 / ppr then
			return
		end
		local maxStep = (speed * 10 / ppr) * (dt * 60)
		local m = math.min(dist, maxStep) / dist
		stepP, stepY = dPitch * m, dYaw * m
	elseif mode == "AI" then
		-- human-like ease-out: quick when far, gentle when close, never crawls.
		-- Not the reference's trained model: its weights are nil there, so its AI mode falls back to Linear.
		if dist < 1 / ppr then
			return
		end
		local rate = 4 + 26 * speed
		local minStep = (2 / ppr) * (dt * 60)
		local step = math.min(dist, math.max(dist * (1 - math.exp(-rate * dt)), minStep))
		local m = step / dist
		stepP, stepY = dPitch * m, dYaw * m
	elseif mode == "Spring" then
		local smoothTime = math.max(dt, 0.02 / speed)
		stepP, springVP = smoothDamp(0, dPitch, springVP, smoothTime, dt)
		stepY, springVY = smoothDamp(0, dYaw, springVY, smoothTime, dt)
	else
		return
	end

	CameraController:SetRotation(Vector2.new(current.X + stepP, current.Y + stepY))
end

local IS_MOBILE = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled

local function aimHeld(): boolean
	if IS_MOBILE then
		return true -- no RMB on touch: aims whenever the toggle is on
	end
	local key = Settings.AimKey
	if key.EnumType == Enum.UserInputType then
		return UserInputService:IsMouseButtonPressed(key)
	end
	return UserInputService:IsKeyDown(key)
end

-- Aimbot: runs just before the game's camera update so the new rotation is used this frame
RunService:BindToRenderStep("LunyxAimbot", Enum.RenderPriority.Camera.Value - 1, function(dt)
	if not Settings.Aimbot or not aimHeld() then
		resetAim()
		return
	end
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	local target = getTarget(camera)
	if target then
		pcall(aimAt, camera, target, dt)
	else
		resetAim()
	end
end)

-- Standalone menu removed. Keep only the FOV overlay as a feature visual.
local overlay = Instance.new("ScreenGui")
overlay.Name = "SwiftnoobAimbotOverlay"
overlay.ResetOnSpawn = false
overlay.IgnoreGuiInset = true
overlay.DisplayOrder = 998
overlay.Parent = (gethui and gethui()) or LocalPlayer:WaitForChild("PlayerGui")
local fovCircle = Instance.new("Frame")
fovCircle.Name = "FOV"
fovCircle.AnchorPoint = Vector2.new(0.5, 0.5)
fovCircle.Position = UDim2.fromScale(0.5, 0.5)
fovCircle.BackgroundTransparency = 1
fovCircle.Parent = overlay
local fovCorner = Instance.new("UICorner")
fovCorner.CornerRadius = UDim.new(1, 0)
fovCorner.Parent = fovCircle
local fovStroke = Instance.new("UIStroke")
fovStroke.Color = Color3.fromRGB(134, 134, 255)
fovStroke.Thickness = 1.5
fovStroke.Transparency = 0.25
fovStroke.Parent = fovCircle
local function refreshFOV()
    fovCircle.Size = UDim2.fromOffset(Settings.FOV * 2, Settings.FOV * 2)
    fovCircle.Visible = Settings.ShowFOV
end
local fovConn = RunService.RenderStepped:Connect(refreshFOV)
local function Unload()
	Settings.Aimbot = false
	pcall(function() RunService:UnbindFromRenderStep("LunyxAimbot") end)
	if fovConn then fovConn:Disconnect() end
	if overlay then overlay:Destroy() end
	if env.SwiftnoobModules then env.SwiftnoobModules.Aimbot = nil end
	env.LunyxBench = nil
end
refreshFOV()
env.LunyxBench = { Unload = Unload, Settings = Settings }
env.SwiftnoobModules = env.SwiftnoobModules or {}
env.SwiftnoobModules.Aimbot = { Settings = Settings, Unload = Unload, Refresh = refreshFOV }
return env.SwiftnoobModules.Aimbot

]=]

local SOURCE_SilentAim = [=[
-- Kuroko Silent Aim | Rivals | PC + mobile
-- Names measured 2026-12-13 from starterplayer.zip + replicatedstorage.zip (Gun.lua, Utility.lua, ClientEntity.lua, EntityLookupParams.lua)
-- Live-reload label: KurokoSilentAim (ScreenGui, Gun.StartShooting wrapper and _G.KurokoSilentAim are replaced on every execute)

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local LocalPlayer = Players.LocalPlayer

local env = (getgenv and getgenv()) or _G
local alive = true
local LABEL = "KurokoSilentAim"
local MARK = "__KurokoSilentOrig"

-- Game names, each read from the uploaded sources.
local GAME = {
	Controllers = { "PlayerScripts", "Controllers" },
	FighterController = "FighterController", -- .LocalFighter, .Objects
	GunModule = { "PlayerScripts", "Modules", "ItemTypes", "Gun" }, -- Gun.StartShooting returns (true, "StartShooting", payload, aiming, quick)
	-- payload keys are utf8.char(0..3): [0] origin CFrame, [1] aim CFrame, [2] hit part, [3] hit offset CFrame (Gun.lua:632-636)
	Utility = "Utility", -- ReplicatedStorage.Modules.Utility: EncodeCFrame / DecodeCFrame
	GameplayUtility = "GameplayUtility", -- GetRaycastWhitelist, GetSmokeCloudBetweenPoints
}
local K0, K1, K2, K3 = utf8.char(0), utf8.char(1), utf8.char(2), utf8.char(3)

local S = {
	Enabled = false,
	TeamCheck = true,
	WallCheck = true,
	ShowFOV = false,	-- Enable each circle explicitly from its own section.
	FOV = 180, -- pixels from screen center
	HitChance = 100, -- percent of shots that get redirected
	HitPart = "ClosestToCrosshair", -- ClosestToCrosshair | Highest
	SkipInvincible = true,
}
local MOBILE = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
local UI_SCALE = UserInputService.TouchEnabled and 1.25 or 1

-- ===== live reload + single cleanup path =====
local old = _G.KurokoSilentAim
if type(old) == "table" and type(old.Unload) == "function" then pcall(old.Unload) end
local playerGui = LocalPlayer:WaitForChild("PlayerGui")
local stale = playerGui:FindFirstChild(LABEL)
if stale then stale:Destroy() end

local Cleanup = {}
local function onUnload(fn) table.insert(Cleanup, fn) end
local function track(conn) onUnload(function() conn:Disconnect() end) return conn end

-- ===== game modules =====
local function child(root, path)
	local node = root
	for _, n in ipairs(path) do
		node = node and node:FindFirstChild(n)
	end
	return node
end

local M = {}
local function loadModules()
	local ctlFolder = child(LocalPlayer, GAME.Controllers)
	local fcM = ctlFolder and ctlFolder:FindFirstChild(GAME.FighterController)
	local gunM = child(LocalPlayer, GAME.GunModule)
	local mods = ReplicatedStorage:FindFirstChild("Modules")
	local utM = mods and mods:FindFirstChild(GAME.Utility)
	local guM = mods and mods:FindFirstChild(GAME.GameplayUtility)
	if not (fcM and gunM and utM and guM) then return false end
	local ok1, fc = pcall(require, fcM)
	local ok2, gun = pcall(require, gunM)
	local ok3, ut = pcall(require, utM)
	local ok4, gu = pcall(require, guM)
	if ok1 and ok2 and ok3 and ok4 and type(fc) == "table" and type(gun) == "table" and type(ut) == "table" and type(gu) == "table" then
		M.fc, M.gun, M.ut, M.gu = fc, gun, ut, gu
		return true
	end
	return false
end

local statusText = "Loading game modules..."
local statusLabel

local function setStatus(t)
	statusText = t
	if statusLabel then statusLabel.Text = t end
end

-- FOV indicator only; the standalone feature menu has been removed.
local overlay = Instance.new("ScreenGui")
overlay.Name = "SwiftnoobSilentAimOverlay"
overlay.ResetOnSpawn = false
overlay.IgnoreGuiInset = true
overlay.DisplayOrder = 997
overlay.Parent = playerGui
local ring = Instance.new("Frame")
ring.Name = "FOV"
ring.AnchorPoint = Vector2.new(0.5, 0.5)
ring.Position = UDim2.fromScale(0.5, 0.5)
ring.BackgroundTransparency = 1
ring.Parent = overlay
local ringCorner = Instance.new("UICorner")
ringCorner.CornerRadius = UDim.new(1, 0)
ringCorner.Parent = ring
local ringStroke = Instance.new("UIStroke")
ringStroke.Color = Color3.fromRGB(120, 140, 255)
ringStroke.Thickness = 1.5
ringStroke.Transparency = 0.35
ringStroke.Parent = ring
local function refreshRing()
    ring.Size = UDim2.fromOffset(S.FOV * 2, S.FOV * 2)
    ring.Visible = S.ShowFOV
end
onUnload(function() if overlay then overlay:Destroy() end end)
track(RunService.RenderStepped:Connect(refreshRing))

-- ===== targeting (runs once per shot, no per-frame loop) =====
local wl, wlExpire = {}, 0

local function visible(env, origin, pos)
	local gu = M.gu
	local now = os.clock()
	if now > wlExpire then
		local ok, list = pcall(gu.GetRaycastWhitelist, gu, env)
		wl = ok and list or {}
		wlExpire = now + 1
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.IgnoreWater = true
	local filter = table.clone(wl)
	for _ = 1, 6 do
		params.FilterDescendantsInstances = filter
		local r = workspace:Raycast(origin, pos - origin, params)
		if not r then break end
		if r.Instance.Transparency >= 0.99 then -- same pass-through rule the game uses
			local idx = table.find(filter, r.Instance)
			if idx then table.remove(filter, idx) else break end
		else
			return false
		end
	end
	local okS, smoke = pcall(gu.GetSmokeCloudBetweenPoints, gu, origin, pos)
	return not (okS and smoke)
end

local function pickTarget(lf, origin)
	local cam = workspace.CurrentCamera
	local lent = lf.Entity
	if not cam or not lent then return nil end
	local env, team = lent:Get("EnvironmentID"), lent:Get("TeamID")
	local center = cam.ViewportSize / 2

	local bestPart, bestOwner, bestD = nil, nil, S.FOV
	for _, f in pairs(M.fc.Objects) do
		local e = f.Entity
		if f ~= lf and not f.IsLocalPlayer and e and e:IsAlive()
			and not (e.IsHidden and e:IsHidden())
			and not (S.SkipInvincible and e:Get("IsInvincible"))
			and e:Get("EnvironmentID") == env
			and not (S.TeamCheck and team ~= nil and e:Get("TeamID") == team) then

			local boxes = e:GetHitboxes(true) -- small hitboxes when present, else all (ClientEntity.GetHitboxes)
			local partBest, partD, partHigh = nil, math.huge, nil
			for _, hb in ipairs(boxes) do
				if hb.Parent and hb:IsA("BasePart") then
					local v, on = cam:WorldToViewportPoint(hb.Position)
					if on and v.Z > 0 then
						local d = (Vector2.new(v.X, v.Y) - center).Magnitude
						if d < partD then partBest, partD = hb, d end
						if not partHigh or hb.Position.Y > partHigh.Position.Y then partHigh = hb end
					end
				end
			end
			local chosen, d = partBest, partD
			if S.HitPart == "Highest" and partHigh then
				local v = cam:WorldToViewportPoint(partHigh.Position)
				chosen, d = partHigh, (Vector2.new(v.X, v.Y) - center).Magnitude
			end
			if chosen and d <= bestD and (not S.WallCheck or visible(env, origin, chosen.Position)) then
				bestPart, bestOwner, bestD = chosen, f, d
			end
		end
	end
	return bestPart, bestOwner
end

-- ===== the redirect =====
local function redirect(item, payload)
	local fighter = item.ClientFighter
	if not fighter or not fighter.IsLocalPlayer then return end
	if not (item.Info and item.Info.IsRaycast) then return end -- projectile weapons use a different payload
	if S.HitChance < 100 and math.random() * 100 > S.HitChance then
		setStatus("Last shot: skipped (hit chance)")
		return
	end
	local rawOrigin = payload[K0]
	if type(rawOrigin) ~= "table" then return end
	local origin = M.ut:DecodeCFrame(rawOrigin).Position

	local hitbox, owner = pickTarget(fighter, origin)
	if not hitbox then
		setStatus("Last shot: no target in FOV")
		return
	end
	payload[K1] = M.ut:EncodeCFrame(CFrame.lookAt(origin, hitbox.Position))
	payload[K2] = hitbox
	payload[K3] = M.ut:EncodeCFrame(CFrame.new(0, 0, 0)) -- hit point = hitbox center
	local okN, name = pcall(function() return owner.Player and owner.Player.Name end)
	setStatus("Last shot: redirected to " .. tostring(okN and name or "target"))
end

local hookInstalled = false
local function installHook()
	local Gun = M.gun
	local prev = rawget(Gun, MARK)
	if prev then rawset(Gun, "StartShooting", prev) end -- undo an earlier load before wrapping
	local orig = rawget(Gun, "StartShooting")
	if type(orig) ~= "function" then return false end
	rawset(Gun, MARK, orig)

	local function hooked(self, ...)
		local r = table.pack(orig(self, ...))
		if S.Enabled and r[1] == true and r[2] == "StartShooting" and type(r[3]) == "table" then
			local ok, err = pcall(redirect, self, r[3])
			if not ok then setStatus("Error: " .. tostring(err):sub(1, 60)) end
		end
		return table.unpack(r, 1, r.n)
	end
	rawset(Gun, "StartShooting", hooked)
	onUnload(function()
		if rawget(Gun, "StartShooting") == hooked then rawset(Gun, "StartShooting", orig) end
		rawset(Gun, MARK, nil)
	end)
	return true
end

-- Standalone UI removed; Swiftnoob owns all controls.
local function unload()
	alive = false
	for i = #Cleanup, 1, -1 do pcall(Cleanup[i]) end
	table.clear(Cleanup)
	if _G.KurokoSilentAim and _G.KurokoSilentAim.Unload == unload then _G.KurokoSilentAim = nil end
	if env.SwiftnoobModules then env.SwiftnoobModules.SilentAim = nil end
end
_G.KurokoSilentAim = { Unload = unload }
env.SwiftnoobModules = env.SwiftnoobModules or {}
env.SwiftnoobModules.SilentAim = { Settings = S, Unload = unload, Refresh = refreshRing, GetStatus = function() return statusText end }

-- ===== start: modules may not be ready at execute time, retry for 30s =====
task.spawn(function()
	local deadline = os.clock() + 30
	while alive and os.clock() < deadline do
		if loadModules() then
			if installHook() then
				hookInstalled = true
				setStatus("Hook installed. Shoot near an enemy.")
			else
				setStatus("Gun.StartShooting not found")
			end
			return
		end
		task.wait(0.5)
	end
	if alive and not hookInstalled then setStatus("Game modules not found (require failed)") end
end)

]=]

local SOURCE_Triggerbot = [=[
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CoreGui = game:GetService("CoreGui")

local LocalPlayer = Players.LocalPlayer
local Controllers = LocalPlayer.PlayerScripts:WaitForChild("Controllers")
local FighterController = require(Controllers:WaitForChild("FighterController"))

local okEnemy, EnemyController = pcall(function()
	return require(Controllers:WaitForChild("EnemyController", 5))
end)
if not okEnemy then
	EnemyController = nil
end

local okUtil, GameplayUtility = pcall(function()
	return require(ReplicatedStorage:WaitForChild("Modules", 5):WaitForChild("GameplayUtility", 5))
end)
if not okUtil then
	GameplayUtility = nil
end

local okConst, CONSTANTS = pcall(function()
	return require(ReplicatedStorage:WaitForChild("Modules", 5):WaitForChild("CONSTANTS", 5))
end)
local MAX_RAYCAST_DISTANCE = (okConst and type(CONSTANTS) == "table" and tonumber(CONSTANTS.MAX_RAYCAST_DISTANCE)) or 400

local env = getgenv and getgenv() or _G
if env.LunyxTrigger then
	pcall(env.LunyxTrigger.Unload)
end

local Settings = {
	Enabled = false,
	Keybind = nil,
	ReactionDelay = 0,
	ReleaseDelay = 0,
	Target = "Any",
	OnlyWhileScoped = false,
	HitNPCs = true,
	TeamCheck = true,
	WallCheck = true,
}

local USE_GAME_AIM = true
local HEAD_TOLERANCE = 0.25
local TRACE_REFRESH = 1
local TAP_RELEASE = 0.03
local MAX_PASS_THROUGH = 8
local TARGET_MODES = { "Any", "Head", "Body" }

local function call(obj, method: string, ...)
	local fn = obj and obj[method]
	if type(fn) ~= "function" then
		return false, nil
	end
	return pcall(fn, obj, ...)
end

local warnedOnce = {}
local function warnOnce(key: string, message: string)
	if not warnedOnce[key] then
		warnedOnce[key] = true
		warn("[lunyx trigger] " .. message)
	end
end

local function sendInput(fighter, name: string): boolean
	if not fighter then
		return false
	end
	local previous = getthreadidentity and getthreadidentity() or 7
	if setthreadidentity then
		setthreadidentity(2)
	end
	local ok = pcall(function()
		fighter:Input(name)
	end)
	if setthreadidentity then
		setthreadidentity(previous)
	end
	return ok
end

local hitParams = RaycastParams.new()
hitParams.FilterType = Enum.RaycastFilterType.Include
hitParams.IgnoreWater = true
local appliedList = nil

local function applyFilter(list)
	if appliedList ~= list then
		hitParams.FilterDescendantsInstances = list
		appliedList = list
	end
end

local wallParams = RaycastParams.new()
wallParams.FilterType = Enum.RaycastFilterType.Exclude
wallParams.IgnoreWater = true

local function aimRay(fighter, camera: Camera): (Vector3, Vector3)
	if USE_GAME_AIM then
		local ok, data = call(fighter, "GetCameraData")
		if ok and type(data) == "table" then
			local aim = data[utf8.char(1)]
			if typeof(aim) == "CFrame" then
				return aim.Position, aim.LookVector
			end
		end
	end
	local cf = camera.CFrame
	return cf.Position, cf.LookVector
end

local trace = { fighter = nil, list = {}, hitsOnly = {}, map = {}, built = 0, dirty = true }

local function refreshTrace(fighter): boolean
	local now = os.clock()
	if trace.fighter == fighter and not trace.dirty and now - trace.built < TRACE_REFRESH then
		return true
	end
	if not GameplayUtility then
		return false
	end

	local okEnv, envID = call(fighter, "Get", "EnvironmentID")
	local okLookup, lookup = call(fighter, "GetEntityLookupParams")
	if not (okEnv and okLookup and lookup) then
		return false
	end

	local okList, list, map = pcall(GameplayUtility.GetRaycastWhitelist, GameplayUtility, envID, lookup)
	if not (okList and type(list) == "table" and type(map) == "table") then
		return false
	end

	local hitsOnly = {}
	for hitbox in map do
		hitsOnly[#hitsOnly + 1] = hitbox
	end

	trace.fighter = fighter
	trace.list = list
	trace.hitsOnly = hitsOnly
	trace.map = map
	trace.built = now
	trace.dirty = false
	return true
end

local function entityModelOf(inst: Instance?): Instance?
	local current = inst
	while current and current ~= workspace do
		if CollectionService:HasTag(current, "Entity") then
			return current
		end
		current = current.Parent
	end
	return nil
end

local hitboxes = { small = {}, large = {}, built = 0, dirty = true, localModel = nil }

local function refreshHitboxes(localModel)
	local now = os.clock()
	if not hitboxes.dirty and hitboxes.localModel == localModel and now - hitboxes.built < TRACE_REFRESH then
		return
	end

	local small, large, largeModels, hasSmall = {}, {}, {}, {}
	for _, part in CollectionService:GetTagged("EntityHitbox") do
		if part:IsA("BasePart") and not (localModel and part:IsDescendantOf(localModel)) then
			local model = entityModelOf(part)
			if model then
				if part:GetAttribute("IsSmallHitbox") then
					small[#small + 1] = part
					hasSmall[model] = true
				else
					large[#large + 1] = part
					largeModels[#large] = model
				end
			end
		end
	end

	local smallWithFallback = table.clone(small)
	for i, part in large do
		if not hasSmall[largeModels[i]] then
			smallWithFallback[#smallWithFallback + 1] = part
		end
	end

	hitboxes.small = smallWithFallback
	hitboxes.large = large
	hitboxes.built = now
	hitboxes.dirty = false
	hitboxes.localModel = localModel
end

local function resolveEntity(model: Instance, localFighter)
	local okFighter, targetFighter = pcall(FighterController.GetFighter, FighterController, model)
	if not okFighter then
		targetFighter = nil
	end

	if targetFighter then
		if targetFighter == localFighter or targetFighter.IsLocalPlayer then
			return nil
		end
		if Settings.TeamCheck then
			local player = targetFighter.Player
			local mine = LocalPlayer:GetAttribute("TeamID")
			if typeof(player) == "Instance" and mine ~= nil and player:GetAttribute("TeamID") == mine then
				return nil
			end
		end
		return targetFighter.Entity
	end

	if not Settings.HitNPCs or not EnemyController then
		return nil
	end
	local okEnemy2, enemy = pcall(EnemyController.GetEnemy, EnemyController, model)
	if okEnemy2 then
		return enemy
	end
	return nil
end

local function isHeadHit(model: Instance, result: RaycastResult): boolean
	if string.find(string.lower(result.Instance.Name), "head", 1, true) then
		return true
	end
	local head = model:FindFirstChild("Head")
	if head and head:IsA("BasePart") then
		local rel = head.CFrame:PointToObjectSpace(result.Position)
		local half = head.Size / 2 + Vector3.new(HEAD_TOLERANCE, HEAD_TOLERANCE, HEAD_TOLERANCE)
		return math.abs(rel.X) <= half.X and math.abs(rel.Y) <= half.Y and math.abs(rel.Z) <= half.Z
	end
	return false
end

local function smokeBetween(origin: Vector3, hitPosition: Vector3): boolean
	if not GameplayUtility then
		return false
	end
	local ok, cloud = pcall(GameplayUtility.GetSmokeCloudBetweenPoints, GameplayUtility, origin, hitPosition)
	return ok and cloud ~= nil and cloud ~= false
end

local function geometryBlocked(camera: Camera, origin: Vector3, hitPosition: Vector3): boolean
	local ignore = CollectionService:GetTagged("Entity")
	ignore[#ignore + 1] = camera
	if LocalPlayer.Character then
		ignore[#ignore + 1] = LocalPlayer.Character
	end
	for _ = 1, MAX_PASS_THROUGH do
		wallParams.FilterDescendantsInstances = ignore
		local result = workspace:Raycast(origin, hitPosition - origin, wallParams)
		if not result then
			return false
		end
		if result.Instance.Transparency >= 0.99 then
			ignore[#ignore + 1] = result.Instance
		else
			return true
		end
	end
	return true
end

local function findTarget(camera: Camera, fighter, item, reach: number)
	local origin, direction = aimRay(fighter, camera)
	local result, entity, model

	if refreshTrace(fighter) then
		applyFilter(Settings.WallCheck and trace.list or trace.hitsOnly)
		result = workspace:Raycast(origin, direction * reach, hitParams)
		if not result then
			return nil
		end
		entity = trace.map[result.Instance]
		model = entity and entity.Model
		if not (entity and model) then
			return nil
		end
		if not resolveEntity(model, fighter) then
			return nil
		end
		if Settings.WallCheck and smokeBetween(origin, result.Position) then
			return nil
		end
	else
		warnOnce("fallback", "game trace unavailable (GameplayUtility / EnvironmentID / GetEntityLookupParams), using hitbox-tag fallback")
		local localEntity = fighter.Entity
		refreshHitboxes(localEntity and localEntity.Model)
		local info = item.Info
		local useSmall = info ~= nil and info.RaycastGrabSmallHitboxes == true
		local list = useSmall and hitboxes.small or hitboxes.large
		if #list == 0 then
			return nil
		end
		applyFilter(list)
		result = workspace:Raycast(origin, direction * reach, hitParams)
		if not result then
			return nil
		end
		model = entityModelOf(result.Instance)
		if not model then
			return nil
		end
		entity = resolveEntity(model, fighter)
		if not entity then
			return nil
		end
		if Settings.WallCheck and (smokeBetween(origin, result.Position) or geometryBlocked(camera, origin, result.Position)) then
			return nil
		end
	end

	local okAlive, alive = call(entity, "IsAlive")
	if not (okAlive and alive) or entity.AimAssistBlacklist then
		return nil
	end

	local head = isHeadHit(model, result)
	if Settings.Target == "Head" and not head then
		return nil
	end
	if Settings.Target == "Body" and head then
		return nil
	end

	return { entity = entity, model = model, head = head }
end

local function canOperate(fighter): boolean
	local okAlive, alive = call(fighter, "IsAlive")
	if not (okAlive and alive) then
		return false
	end
	local okActive, active = call(fighter, "IsActive")
	if okActive and not active then
		return false
	end
	local okHidden, hidden = call(fighter, "Get", "IsHiddenByCutscene")
	if okHidden and hidden then
		return false
	end
	local gui = LocalPlayer:FindFirstChild("PlayerGui")
	if gui and gui:FindFirstChild("FlashbangGui") then
		return false
	end
	if UserInputService:GetFocusedTextBox() then
		return false
	end
	return true
end

local function itemReach(item): number?
	local okReach, reach = call(item, "GetAutoShootReach")
	if not (okReach and type(reach) == "number" and reach > 0) then
		reach = nil
	end

	local okMode, mode = call(item, "Get", "Mode")
	if okMode and mode == "Blade" then
		return reach
	end

	local info = item.Info
	if info and info.IsRaycast then
		return MAX_RAYCAST_DISTANCE
	end
	return reach
end

local function isScoped(item): boolean
	local okAiming, aiming = call(item, "Get", "IsAiming")
	if not (okAiming and aiming) then
		return false
	end
	local okFull, full = call(item, "IsFullyAiming")
	return okFull and full == true
end

local state = {
	entity = nil,
	acquiredAt = 0,
	lastSeen = 0,
	firing = false,
	holding = false,
	finishPending = false,
}

local function releaseTrigger()
	if state.holding then
		state.holding = false
		sendInput(FighterController.LocalFighter, "FinishShooting")
	end
end

local function tap(fighter, item)
	sendInput(fighter, "StartShooting")
	state.holding = true
	if item.Name == "Flamethrower" then
		return
	end
	if not state.finishPending then
		state.finishPending = true
		task.delay(TAP_RELEASE, function()
			state.finishPending = false
			if state.holding then
				state.holding = false
				sendInput(FighterController.LocalFighter or fighter, "FinishShooting")
			end
		end)
	end
end

local function step()
	if not Settings.Enabled and not state.firing and not state.holding then
		return
	end

	local fighter = FighterController.LocalFighter
	local camera = workspace.CurrentCamera
	local now = os.clock()

	local item, target
	if Settings.Enabled and fighter and camera and canOperate(fighter) then
		item = fighter.EquippedItem
		local reach = item and itemReach(item)
		if reach and (not Settings.OnlyWhileScoped or isScoped(item)) then
			target = findTarget(camera, fighter, item, reach)
		end
	end

	if target then
		if state.entity ~= target.entity then
			state.entity = target.entity
			state.acquiredAt = now
		end
		state.lastSeen = now
		if now - state.acquiredAt >= Settings.ReactionDelay then
			state.firing = true
			tap(fighter, item)
		end
		return
	end

	if state.firing then
		if item and now - state.lastSeen < Settings.ReleaseDelay then
			tap(fighter, item)
			return
		end
		state.firing = false
		releaseTrigger()
	end
	state.entity = nil
end

local RENDER_NAME = "LunyxTrigger"
RunService:BindToRenderStep(RENDER_NAME, Enum.RenderPriority.Camera.Value + 2, function()
	local ok, err = pcall(step)
	if not ok then
		warnOnce("step", tostring(err))
	end
end)

local connections = {
	CollectionService:GetInstanceAddedSignal("Entity"):Connect(function()
		trace.dirty = true
	end),
	CollectionService:GetInstanceRemovedSignal("Entity"):Connect(function()
		trace.dirty = true
	end),
	CollectionService:GetInstanceAddedSignal("EntityHitbox"):Connect(function()
		hitboxes.dirty = true
		trace.dirty = true
	end),
	CollectionService:GetInstanceRemovedSignal("EntityHitbox"):Connect(function()
		hitboxes.dirty = true
		trace.dirty = true
	end),
}

-- Standalone UI removed; Swiftnoob owns all controls.

local function Unload()
	Settings.Enabled = false
	state.firing = false
	pcall(function()
		RunService:UnbindFromRenderStep(RENDER_NAME)
	end)
	releaseTrigger()
	for _, conn in connections do
		conn:Disconnect()
	end
	env.LunyxTrigger = nil
end

env.LunyxTrigger = { Unload = Unload, Settings = Settings }
env.SwiftnoobModules = env.SwiftnoobModules or {}
env.SwiftnoobModules.Triggerbot = { Settings = Settings, Unload = Unload }
return env.SwiftnoobModules.Triggerbot

]=]

local SOURCE_WeaponMods = [=[
-- Kuroko Weapon Mods (standalone: No Bullet Spread, Rapid Fire, No Scythe Cooldown) | Rivals | PC + mobile
-- Names measured 2026-12-13 from starterplayer.zip + replicatedstorage.zip
-- (Gun.lua, Melee.lua, Scythe.lua, Utility.lua, ClientEntity.lua)
-- Live-reload label: KurokoWeaponMods (ScreenGui, every method wrapper and _G.KurokoWeaponMods are replaced on execute)

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local LocalPlayer = Players.LocalPlayer
local LABEL = "KurokoWeaponMods"

local GAME = {
	Controllers = { "PlayerScripts", "Controllers" },
	FighterController = "FighterController", -- .LocalFighter, .Objects
	GunModule = { "PlayerScripts", "Modules", "ItemTypes", "Gun" }, -- StartShooting sets self._shoot_cooldown
	ScytheModule = { "PlayerScripts", "Modules", "Items", "Scythe" }, -- StartAiming (dash) sets self._dash_cooldown; Melee.StartShooting sets self._attack_cooldown
	-- shot payload keys are utf8.char(0..3): [0] origin CFrame, [1] aim CFrame, [2] hit part, [3] hit offset CFrame (Gun.lua:632-636)
}
local K0, K1, K2, K3 = utf8.char(0), utf8.char(1), utf8.char(2), utf8.char(3)

local S = {
	NoSpread = false,
	RapidFire = false,
	RapidMult = 3, -- shot cooldown is divided by this
	NoScytheCD = false,
	TeamCheck = true, -- No Bullet Spread only reports enemy hits
}
local MOBILE = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
local UI_SCALE = UserInputService.TouchEnabled and 1.25 or 1

-- ===== live reload + single cleanup path =====
local old = _G.KurokoWeaponMods
if type(old) == "table" and type(old.Unload) == "function" then pcall(old.Unload) end
local playerGui = LocalPlayer:WaitForChild("PlayerGui")
local stale = playerGui:FindFirstChild(LABEL)
if stale then stale:Destroy() end

local alive = true
local Cleanup = {}
local function onUnload(fn) table.insert(Cleanup, fn) end
local function track(conn) onUnload(function() conn:Disconnect() end) return conn end

local function child(root, path)
	local node = root
	for _, n in ipairs(path) do node = node and node:FindFirstChild(n) end
	return node
end

-- ===== modules =====
local M = {}
local function req(inst)
	if not inst then return nil end
	local ok, v = pcall(require, inst)
	return ok and type(v) == "table" and v or nil
end
local function loadModules()
	local ctl = child(LocalPlayer, GAME.Controllers)
	local mods = ReplicatedStorage:FindFirstChild("Modules")
	M.fc = M.fc or req(ctl and ctl:FindFirstChild(GAME.FighterController))
	M.gun = M.gun or req(child(LocalPlayer, GAME.GunModule))
	M.scythe = M.scythe or req(child(LocalPlayer, GAME.ScytheModule))
	M.ut = M.ut or req(mods and mods:FindFirstChild("Utility"))
	M.gu = M.gu or req(mods and mods:FindFirstChild("GameplayUtility"))
	M.consts = M.consts or req(mods and mods:FindFirstChild("CONSTANTS"))
	return M.fc and M.gun and M.ut and M.gu
end

-- wraps tbl[name]; undoes the previous load's wrapper first so reloads never stack
local function hookMethod(tbl, name, wrap)
	local tag = "__KWM_" .. name
	local prev = rawget(tbl, tag)
	if prev and rawget(tbl, name) == prev.hooked then
		rawset(tbl, name, prev.hadRaw and prev.orig or nil)
	end
	rawset(tbl, tag, nil)
	local hadRaw = rawget(tbl, name) ~= nil
	local orig = tbl[name]
	if type(orig) ~= "function" then return false end
	local hooked = wrap(orig)
	rawset(tbl, name, hooked)
	local rec = { orig = orig, hooked = hooked, hadRaw = hadRaw }
	rawset(tbl, tag, rec)
	onUnload(function()
		if rawget(tbl, name) == hooked then rawset(tbl, name, hadRaw and orig or nil) end
		if rawget(tbl, tag) == rec then rawset(tbl, tag, nil) end
	end)
	return true
end

-- ===== No Bullet Spread =====
-- Gun.StartShooting sends only the camera aim; the game's spread (GameplayUtility:GetSpread) is only used for local tracers.
-- So the mod reports the exact crosshair hit in payload [2]/[3], the same fields a silent aim rewrites.
local wl, wlExpire = {}, 0
local function visible(env, origin, pos)
	local now = os.clock()
	if now > wlExpire then
		local ok, list = pcall(M.gu.GetRaycastWhitelist, M.gu, env)
		wl = ok and list or {}
		wlExpire = now + 1
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.IgnoreWater = true
	local filter = table.clone(wl)
	for _ = 1, 6 do
		params.FilterDescendantsInstances = filter
		local r = workspace:Raycast(origin, pos - origin, params)
		if not r then break end
		if r.Instance.Transparency >= 0.99 then
			local idx = table.find(filter, r.Instance)
			if idx then table.remove(filter, idx) else break end
		else
			return false
		end
	end
	local okS, smoke = pcall(M.gu.GetSmokeCloudBetweenPoints, M.gu, origin, pos)
	return not (okS and smoke)
end

local function applyNoSpread(item, payload)
	local fighter = item.ClientFighter
	if not (fighter and fighter.IsLocalPlayer and fighter.Entity and item.Info and item.Info.IsRaycast) then return end
	if type(payload[K0]) ~= "table" or type(payload[K1]) ~= "table" then return end
	local origin = M.ut:DecodeCFrame(payload[K0]).Position
	local dir = M.ut:DecodeCFrame(payload[K1]).LookVector
	local env, team = fighter.Entity:Get("EnvironmentID"), fighter.Entity:Get("TeamID")

	local boxes = {}
	for _, f in pairs(M.fc.Objects) do
		local e = f.Entity
		if f ~= fighter and not f.IsLocalPlayer and e and e:IsAlive()
			and not (e.IsHidden and e:IsHidden())
			and not e:Get("IsInvincible")
			and e:Get("EnvironmentID") == env
			and not (S.TeamCheck and team ~= nil and e:Get("TeamID") == team) then
			for _, hb in ipairs(e:GetHitboxes(false)) do
				if hb.Parent and hb:IsA("BasePart") then boxes[#boxes + 1] = hb end
			end
		end
	end
	if #boxes == 0 then return end

	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = boxes
	local maxDist = M.consts and M.consts.MAX_RAYCAST_DISTANCE or 1000
	local hit = workspace:Raycast(origin, dir * maxDist, params)
	if not hit or not visible(env, origin, hit.Position) then return end
	payload[K2] = hit.Instance
	payload[K3] = M.ut:EncodeCFrame(hit.Instance.CFrame:ToObjectSpace(CFrame.new(hit.Position)))
end

-- ===== Rapid Fire =====
local function applyRapid(item)
	local fighter = item.ClientFighter
	if not (fighter and fighter.IsLocalPlayer) then return end
	local remain = (item._shoot_cooldown or 0) - tick()
	if remain > 0 then
		item._shoot_cooldown = tick() + remain / math.max(S.RapidMult, 1)
	end
end

-- ===== statuses =====
local hooks = { gun = false, scythe = false }
local statusLabel
local function refreshStatus()
	if not statusLabel then return end
	local function mark(b) return b and "ok" or "missing" end
	statusLabel.Text = ("Hooks: gun %s | scythe %s"):format(mark(hooks.gun), mark(hooks.scythe))
end

local function installHooks()
	if M.gun then
		hooks.gun = hookMethod(M.gun, "StartShooting", function(orig)
			return function(self, ...)
				local r = table.pack(orig(self, ...))
				if alive and r[1] == true and r[2] == "StartShooting" then
					if S.RapidFire then pcall(applyRapid, self) end
					if S.NoSpread and type(r[3]) == "table" then pcall(applyNoSpread, self, r[3]) end
				end
				return table.unpack(r, 1, r.n)
			end
		end)
	end
	if M.scythe then
		local a = hookMethod(M.scythe, "StartShooting", function(orig)
			return function(self, ...)
				local r = table.pack(orig(self, ...))
				if alive and S.NoScytheCD and r[1] then pcall(function() self._attack_cooldown = 0 end) end
				return table.unpack(r, 1, r.n)
			end
		end)
		local b = hookMethod(M.scythe, "StartAiming", function(orig)
			return function(self, ...)
				local r = table.pack(orig(self, ...))
				if alive and S.NoScytheCD and r[1] then pcall(function() self._dash_cooldown = 0 end) end
				return table.unpack(r, 1, r.n)
			end
		end)
		hooks.scythe = a and b
	end
	refreshStatus()
end

-- Standalone UI removed; Swiftnoob owns all controls.

local function unload()
	alive = false
	for i = #Cleanup, 1, -1 do pcall(Cleanup[i]) end
	table.clear(Cleanup)
	if _G.KurokoWeaponMods and _G.KurokoWeaponMods.Unload == unload then _G.KurokoWeaponMods = nil end
end
_G.KurokoWeaponMods = { Unload = unload }
env = (getgenv and getgenv()) or _G
env.SwiftnoobModules = env.SwiftnoobModules or {}
env.SwiftnoobModules.WeaponMods = { Settings = S, Unload = unload, GetStatus = function() return hooks end }

-- ===== start: modules may not be ready at execute time, retry for 30s =====
task.spawn(function()
	local deadline = os.clock() + 30
	while alive and os.clock() < deadline do
		if loadModules() then
			installHooks()
			return
		end
		task.wait(0.5)
	end
	if alive then
		installHooks()
		if statusLabel then statusLabel.Text = statusLabel.Text .. " (some modules failed to load)" end
	end
end)

]=]

local SOURCE_Ragebot = [=[
-- RIVALS Ragebot - UI-free extracted version
-- Screenshot-matched ragebot defaults (no UI)
-- Ragebot: enabled
-- Prioritize Hackers: ON
-- Stability: 1.5
-- Shoot Frames: 1
-- Use Primary / Secondary / Melee: ON
-- On Empty: SwapOrReload
-- Evasion Mode: Random
-- Character Origin: OFF
-- Base Radius: 100000000
-- Random Range: 1

-- Extracted from HD8TBv.lua.txt.
-- Integrated into Swiftnoob; settings are controlled from the Ragebot tab.

local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local RagebotSettings = {
    Enabled = false,
    PrioritizeHackers = true,
    Stability = 1.5,
    ShootFrames = 1,
    WeaponPrimary = true,
    WeaponSecondary = true,
    WeaponMelee = true,
    OnEmpty = "SwapOrReload",
    EvasionMode = "Random",
    TranslocateOffset = -5,
    RandomBaseRadius = 100000000,
    RandomRadiusFactor = 1,
    RandomAnchorFromCharacter = false,
}
local LocalPlayer = Players.LocalPlayer

local _cloneref = cloneref
if type(_cloneref) ~= "function" then _cloneref = function(x) return x end end
local _clonefunction = clonefunction
if type(_clonefunction) ~= "function" then _clonefunction = function(x) return x end end
cloneref = _cloneref
clonefunction = _clonefunction

local Char, Root
local function refreshCharacter()
    Char = LocalPlayer.Character
    Root = Char and Char:FindFirstChild("HumanoidRootPart") or nil
    return Char
end
refreshCharacter()
local CharacterAddedConnection = LocalPlayer.CharacterAdded:Connect(function(character)
    Char = character
    Root = character:WaitForChild("HumanoidRootPart", 10)
end)

local Bridge = {}
function Bridge.IsReadyToFight() return true end
local Options = {}
local Toggles = {}
local FighterDataCache = { LocalDuel = { Seeded = false, IsInShootingRange = false } }
local Genv = (type(getgenv) == "function" and getgenv()) or _G
Genv.KiciaHookCaps = Genv.KiciaHookCaps or {}
Genv.KiciaHookCaps.gate = Genv.KiciaHookCaps.gate or function()
    return type(getgc) == "function" and type(sethiddenproperty) == "function"
end
local function GetChar()
    if not Char or not Char.Parent then refreshCharacter() end
    return Char
end
local function GetRoot()
    local character = GetChar()
    Root = character and character:FindFirstChild("HumanoidRootPart") or Root
    return Root
end

local function init(ctx)

        local RivalsRuntimeBridge = ctx.RivalsRuntimeBridge
        local Options = ctx.Options
        local Toggles = ctx.Toggles
        local FighterDataCache = ctx.FighterDataCache
        local GetChar = ctx.GetChar
        local GetRoot = ctx.GetRoot
        local __kicia_hook_genv = ctx.Genv
        -- __KICIA_RAGEBOT_BEGIN__
            local KiciaRagebot = {}
            RivalsRuntimeBridge.KiciaRagebot = KiciaRagebot

            local RunService = game:GetService('RunService')
            local HttpServiceRB = cloneref(game:GetService('HttpService'))
            local CollectionServiceRB = cloneref(game:GetService('CollectionService'))
            local PlayersRB = cloneref(game:GetService('Players'))
            local ReplicatedStorageRB = cloneref(game:GetService('ReplicatedStorage'))
            local WorkspaceRB = workspace
            local LPRB = PlayersRB.LocalPlayer
            local rbRandom = Random.new()

            -- Executor capability shims (all feature-detected live on build 17625359962).
            local rbSetHidden = sethiddenproperty
            local rbSetFFlag = (type(setfflag) == 'function') and setfflag or sfflag
            local rbSetThreadIdentity = setthreadidentity
            local rbGetThreadIdentity = getthreadidentity

            -- Clean FireServer stolen off a throwaway RemoteEvent (matches the script's No Spread
            -- calling convention: positional call, never :FireServer()).
            local rbCleanFireEvent = Instance.new('RemoteEvent')
            local rbFireServerNative = clonefunction(rbCleanFireEvent.FireServer)

            local function rbRawWrite(obj, key, value)
                if typeof(obj) == 'Instance' then
                    if not pcall(rbSetHidden, obj, key, value) then
                        pcall(function() obj[key] = value end)
                    end
                else
                    pcall(rawset, obj, key, value)
                end
            end

            -- ---- settings (read live from the Obsidian controls; Kicia defaults as fallback) ----
            local optionKeys = {
                P8S4S1 = 'Stability',
                P8S4S2 = 'ShootFrames',
                P8S4D1 = 'OnEmpty',
                P8S4D2 = 'EvasionMode',
                P8S4S3 = 'TranslocateOffset',
                P8S4S4 = 'RandomBaseRadius',
                P8S4S5 = 'RandomRadiusFactor',
            }
            local toggleKeys = {
                P8S4T4 = 'PrioritizeHackers',
                P8S4T5 = 'WeaponPrimary',
                P8S4T6 = 'WeaponSecondary',
                P8S4T7 = 'WeaponMelee',
                P8S4T8 = 'RandomAnchorFromCharacter',
            }
            local function optValue(id, default)
                local key = optionKeys[id]
                if key and RagebotSettings[key] ~= nil then
                    return RagebotSettings[key]
                end
                local o = Options and Options[id]
                if o and o.Value ~= nil then return o.Value end
                return default
            end
            local function togValue(id, default)
                local key = toggleKeys[id]
                if key and RagebotSettings[key] ~= nil then
                    return RagebotSettings[key] == true
                end
                local t = Toggles and Toggles[id]
                if t and t.Value ~= nil then return t.Value == true end
                return default
            end
            local Setting = {
                Stability = function() return optValue('P8S4S1', 1.5) end,
                ShootFrames = function() return optValue('P8S4S2', 1) end,
                PrioritizeHackers = function() return togValue('P8S4T4', true) end,
                WeaponPrimary = function() return togValue('P8S4T5', true) end,
                WeaponSecondary = function() return togValue('P8S4T6', true) end,
                WeaponMelee = function() return togValue('P8S4T7', true) end,
                OnEmpty = function() return optValue('P8S4D1', 'SwapOrReload') end,
                EvasionMode = function() return optValue('P8S4D2', 'Random') end,
                TranslocateOffset = function() return optValue('P8S4S3', -5) end,
                RandomBaseRadius = function() return optValue('P8S4S4', 100000000) end,
                RandomRadiusFactor = function() return optValue('P8S4S5', 1) end,
                RandomAnchorFromCharacter = function() return togValue('P8S4T8', false) end,
                -- ProjectileBreaker has no Kicia UI; RepositionInterval keeps Kicia's default.
                RepositionInterval = function() return 0.3 end,
            }
            -- Kicia's ProjectileBreaker depth constants (config present in Kicia; no UI slider).
            local PB_DEPTH_FORWARD = { Min = 0, Max = 4 }
            local PB_DEPTH_FORWARD_FREQ = 5
            local PB_DEPTH_UP = { Min = 0, Max = 5.5 }
            local PB_DEPTH_UP_FREQ = 5
            local PB_FALLBACK_BASE_RADIUS = 100
            local PB_FALLBACK_RADIUS_FACTOR = 0.5
            local PB_FALLBACK_ANCHOR_FROM_CHARACTER = false

            -- ---- self-contained game-handle resolution -----------------------------------
            local function findChild(root, ...)
                local node = root
                for _, name in ipairs({ ... }) do
                    if not node then
                        return nil
                    end
                    node = node:FindFirstChild(name)
                end
                return node
            end

            local cachedEnumLibrary = nil
            local function resolveEnumLibrary()
                if cachedEnumLibrary then
                    return cachedEnumLibrary
                end
                local mod = findChild(ReplicatedStorageRB, 'Modules', 'EnumLibrary')
                if not mod then
                    return nil
                end
                local ok, lib = pcall(require, mod)
                if ok and type(lib) == 'table' then
                    cachedEnumLibrary = lib
                    return lib
                end
                return nil
            end
            local function enc(name)
                local lib = resolveEnumLibrary()
                if not lib then
                    return nil
                end
                local ok, token = pcall(lib.ToEnum, lib, name)
                if ok then
                    return token
                end
                return nil
            end

            local cachedUseItemRemote = nil
            local function resolveUseItemRemote()
                if cachedUseItemRemote and cachedUseItemRemote.Parent then
                    return cachedUseItemRemote
                end
                local remote = findChild(ReplicatedStorageRB, 'Remotes', 'Replication', 'Fighter', 'UseItem')
                if remote and remote:IsA('RemoteEvent') then
                    cachedUseItemRemote = cloneref(remote)
                    return cachedUseItemRemote
                end
                return nil
            end
            local cachedUpdateStateRemote = nil
            local function resolveUpdateStateRemote()
                if cachedUpdateStateRemote and cachedUpdateStateRemote.Parent then
                    return cachedUpdateStateRemote
                end
                local remote = findChild(ReplicatedStorageRB, 'Remotes', 'Replication', 'Fighter', 'UpdateState')
                if remote and remote:IsA('RemoteEvent') then
                    cachedUpdateStateRemote = cloneref(remote)
                    return cachedUpdateStateRemote
                end
                return nil
            end
            local cachedCameraRotationRemote = nil
            local function resolveCameraRotationRemote()
                if cachedCameraRotationRemote and cachedCameraRotationRemote.Parent then
                    return cachedCameraRotationRemote
                end
                local remote = findChild(ReplicatedStorageRB, 'Remotes', 'Replication', 'Fighter', 'UpdateCameraRotation')
                if remote and remote:IsA('RemoteEvent') then
                    cachedCameraRotationRemote = cloneref(remote)
                    return cachedCameraRotationRemote
                end
                return nil
            end
            local function requireModuleRB(name)
                local mod = findChild(ReplicatedStorageRB, 'Modules', name)
                if not mod then
                    return nil
                end
                local ok, result = pcall(require, mod)
                if ok then
                    return result
                end
                return nil
            end

            -- FighterController singleton (carries LocalFighter + Objects) + its prototype
            -- (carries _CameraReplicationLoop).  Cached with cheap revalidation.
            local cachedFighterController = nil
            local function resolveFighterController()
                local cc = cachedFighterController
                if type(cc) == 'table' and rawget(cc, 'LocalFighter') ~= nil then
                    return cc
                end
                for _, m in ipairs(getgc(true)) do
                    if type(m) == 'table' and rawget(m, 'LocalFighter') ~= nil and rawget(m, 'Objects') ~= nil then
                        cachedFighterController = m
                        return m
                    end
                end
                return nil
            end
            local function resolveLocalFighter()
                local controller = resolveFighterController()
                return controller and rawget(controller, 'LocalFighter') or nil
            end
            local cachedFCPrototype = nil
            local function resolveFighterControllerPrototype()
                if type(cachedFCPrototype) == 'table' and rawget(cachedFCPrototype, '_CameraReplicationLoop') ~= nil then
                    return cachedFCPrototype
                end
                local controller = resolveFighterController()
                if controller then
                    local mt = getmetatable(controller)
                    local proto = mt and rawget(mt, '__index') or nil
                    if type(proto) == 'table' and rawget(proto, '_CameraReplicationLoop') ~= nil then
                        cachedFCPrototype = proto
                        return proto
                    end
                end
                for _, m in ipairs(getgc(true)) do
                    if type(m) == 'table' then
                        local idx = rawget(m, '__index')
                        if type(idx) == 'table' and rawget(idx, '_CameraReplicationLoop') ~= nil then
                            cachedFCPrototype = idx
                            return idx
                        end
                    end
                end
                return nil
            end

            -- ---- firing transport (Kicia t157/t16, lines 73511 / 88523 / 88535) ----------
            local function fireGun(objectId, isRaycast, aim1, aim2, hitboxHead, extra)
                local remote = resolveUseItemRemote()
                local token = enc('StartShooting')
                if not remote or not token or not objectId then
                    return
                end
                local inner = { ['\0'] = aim1, ['\1'] = aim2, ['\2'] = hitboxHead, ['\3'] = extra }
                local payload
                if isRaycast then
                    payload = { ['\1'] = inner, ['\2'] = true }
                else
                    payload = { ['\1'] = inner }
                end
                rbFireServerNative(remote, objectId, token, payload, nil)
            end
            local function fireMeleeAttack(objectId, a, b, c, d)
                local remote = resolveUseItemRemote()
                local token = enc('StartShooting')
                local anim = enc('AttackAnimation1')
                if not remote or not token or not anim or not objectId then
                    return
                end
                rbFireServerNative(remote, objectId, token, { ['\1'] = { ['\0'] = a, ['\1'] = b, ['\2'] = c, ['\3'] = d }, ['\2'] = anim }, nil)
            end
            local function fireMeleeHeavy(objectId, a, b, c, d)
                local remote = resolveUseItemRemote()
                local token = enc('StartAiming') -- Kicia HeavyAttackEncoded uses StartAiming
                local anim = enc('HeavyAttackAnimation1')
                if not remote or not token or not anim or not objectId then
                    return
                end
                rbFireServerNative(remote, objectId, token, { ['\1'] = { ['\0'] = a, ['\1'] = b, ['\2'] = c, ['\3'] = d }, ['\2'] = anim }, nil)
            end
            local function fireReload(objectId)
                local remote = resolveUseItemRemote()
                local start = enc('StartReloading')
                local reload = enc('Reload')
                if not remote or not start or not reload or not objectId then
                    return
                end
                rbFireServerNative(remote, objectId, start, { ['\1'] = reload, ['\2'] = reload }, nil)
            end

            -- ---- raw ClientItem helpers --------------------------------------------------
            local function itemObjectId(item)
                local data = rawget(item, 'Data')
                return data and rawget(data, 'ObjectID') or nil
            end
            local function itemInfo(item)
                return rawget(item, 'Info')
            end
            local function itemType(item)
                local info = itemInfo(item)
                return info and rawget(info, 'Type') or nil
            end
            local function itemIsRaycast(item)
                local info = itemInfo(item)
                return info and rawget(info, 'IsRaycast') == true
            end
            local function itemName(item)
                return rawget(item, 'Name') or rawget(item, 'ItemName')
            end
            local function itemAmmo(item)
                local data = rawget(item, 'Data')
                local ammo = data and rawget(data, 'Ammo')
                return type(ammo) == 'number' and ammo or 0
            end
            local function itemAmmoReserve(item)
                local data = rawget(item, 'Data')
                local reserve = data and rawget(data, 'AmmoReserve')
                if type(reserve) ~= 'number' then
                    return math.huge
                end
                return reserve
            end
            -- Kicia t157:IsReloading (lines 73560-73573): _reload_cooldown OR _shoot_cooldown_no_ammo.
            local function itemIsReloading(item)
                local now = tick()
                local cooldown = rawget(item, '_reload_cooldown')
                if type(cooldown) == 'number' and now < cooldown then
                    return true
                end
                local noAmmoCooldown = rawget(item, '_shoot_cooldown_no_ammo')
                return type(noAmmoCooldown) == 'number' and now < noAmmoCooldown
            end
            -- Kicia t157:IsMagFull (line 73575): Info.MaxAmmo <= current ammo.
            local function itemIsMagFull(item)
                local info = itemInfo(item)
                local maxAmmo = info and rawget(info, 'MaxAmmo')
                return type(maxAmmo) == 'number' and maxAmmo <= itemAmmo(item)
            end
            -- Kicia t157:IsEquipped (line 73501): the item's own IsEquipped field - the same
            -- read the game's Items modules (Minigun, Riot Shield) use. The fighter-side
            -- Data.EquippedItemID compare it replaced never matched Kicia and is gone.
            local function itemIsEquipped(item)
                return rawget(item, 'IsEquipped')
            end
            -- Kicia t157:Equip (lines 73493-73499): no-op when equipped, then
            -- item.ClientFighter:EquipItem(index). ClientFighter lives on the ITEM (the
            -- LocalFighter IS a ClientFighter and has no such field; live-verified),
            -- and index is the fighter's Items-table key - the exact value the game's
            -- QuickAttackSystem passes (EquipItem(table.find(ClientFighter.Items, item))).
            local function equipItem(item, index)
                if itemIsEquipped(item) then
                    return
                end
                local clientFighter = rawget(item, 'ClientFighter')
                if clientFighter and index and type(clientFighter.EquipItem) == 'function' then
                    pcall(function() clientFighter:EquipItem(index) end)
                end
            end
            -- Kicia t157:Reload guard (lines 73539-73546).
            local function reloadItem(item)
                if itemIsReloading(item) or itemAmmoReserve(item) <= 0 or itemIsMagFull(item) then
                    return
                end
                fireReload(itemObjectId(item))
            end

            -- ---- spoofed aim payload tables (hitscan strategy, lines 40519-40551) ---------
            local NEG_HUGE = -9e37
            local function buildAim(base, pitch, oy, oz)
                return {
                    ['\0'] = base['\0'], ['\1'] = base['\1'], ['\2'] = base['\2'],
                    ['\3'] = pitch, ['\4'] = oy, ['\5'] = oz,
                }
            end
            local AIM_ABOVE_ORIGIN = { ['\0'] = NEG_HUGE, ['\1'] = 0, ['\2'] = 0 }         -- t91
            local AIM_ABOVE_END = { ['\0'] = 0, ['\1'] = -90000000, ['\2'] = 0 }           -- t92
            local AIM_BELOW_ORIGIN = { ['\0'] = NEG_HUGE, ['\1'] = 0, ['\2'] = 0 }         -- t93
            local AIM_BELOW_END = { ['\0'] = 0, ['\1'] = 90000000, ['\2'] = 0 }            -- t94
            local AIM_EXTRA = { ['\0'] = 0, ['\1'] = 1, ['\2'] = 0, ['\3'] = 0, ['\4'] = 0, ['\5'] = 0 } -- t95
            local OFFSET_ABOVE = Vector3.new(0, -0.7, 0.05)                                -- v230/v138
            local OFFSET_BELOW = Vector3.new(0, -3.85, 0.05)                               -- v231/v139
            local PITCH_ABOVE = -math.pi / 2                                               -- v140
            local PITCH_BELOW = math.pi / 2                                                -- v141

            -- Riot-Shield-aware above/below classifier (Kicia ia(), lines 151550-151570).
            -- "None" for shield-less targets (common case) folds to Above.  Enemy
            -- itemObserver/camera are best-effort on this build; shield-less path is exact.
            local function classifyAboveBelow(target)
                local obs = target and target.itemObserver
                if obs then
                    local ok, result = pcall(function()
                        local equipped = obs:GetEquippedItem()
                        if equipped ~= nil and equipped.name == 'Riot Shield' then
                            local pitch = math.deg(target:GetCameraRotation().X)
                            if 22 < pitch and pitch < 91 then
                                return 'Below'
                            end
                            return 'Above'
                        end
                        for _, it in obs:GetItems() do
                            if it.name == 'Riot Shield' then
                                local pitch = math.deg(target:GetCameraRotation().X)
                                if 315 < pitch and pitch < 360 or 0 < pitch and pitch < 91 then
                                    return 'Above'
                                end
                                return 'Below'
                            end
                        end
                        return 'None'
                    end)
                    if ok and result then
                        return result
                    end
                end
                return 'None'
            end
            local function isAbove(target)
                return classifyAboveBelow(target) ~= 'Below'
            end

            -- ---- root virtualization (Kicia t201, lines 145034-145080) -------------------
            local RootDesync = {}
            RootDesync.__index = RootDesync
            function RootDesync.new(rootPart)
                local self = setmetatable({
                    _rootPart = rootPart,
                    _boundId = HttpServiceRB:GenerateGUID(false),
                    _oldCFrame = rootPart.CFrame,
                    _cframe = nil,
                }, RootDesync)
                RunService:BindToRenderStep(self._boundId, Enum.RenderPriority.First.Value, function()
                    self:_RenderStepUpdate()
                end)
                return self
            end
            function RootDesync:_RenderStepUpdate()
                local old = self._oldCFrame
                if old ~= nil then
                    self._rootPart.CFrame = old
                    self._oldCFrame = nil
                end
            end
            function RootDesync:SetServerCFrame(cf)
                self._cframe = cf
            end
            function RootDesync:GetServerCFrame()
                return self._cframe or self._rootPart.CFrame
            end
            function RootDesync:GetClientCFrame()
                return self._oldCFrame or self._rootPart.CFrame
            end
            function RootDesync:HeartbeatUpdate()
                local cf = self._cframe
                if cf ~= nil then
                    self._oldCFrame = self._rootPart.CFrame
                    self._rootPart.CFrame = cf
                end
            end
            function RootDesync:Destroy()
                pcall(function() RunService:UnbindFromRenderStep(self._boundId) end)
            end

            -- ---- view-angle driver (Kicia t1141, lines 196889-197137) --------------------
            -- Hooks ClientFighterCharacterJoints.Update + FighterController._CameraReplicationLoop
            -- to inject a spoofed CameraRotationRaw so the replicated camera does not stare at the
            -- void.  Two deobfuscator artifacts are reconstructed to their unambiguous intent
            -- (recorded as anomalies A/B/C while recovering this function):
            --   * encodeCameraRotation (Vector2->2 bytes) and encodeSingle (scalar->1 byte) were
            --     collapsed onto one key in the dump; both restored from their recovered bodies.
            --   * _Resolve's priority loop was erased (junk filler); reconstructed as "winner =
            --     the highest numeric-priority live slot" (the ragebot uses one slot, priority 20).
            local function encodeSingle(n)
                if n == n then
                    return utf8.char(math.clamp(math.floor(n % (2 * math.pi) / math.pi / 2 * 256 + 0.5), 0, 255))
                end
                return utf8.char(0)
            end
            local function encodeCameraRotation(v)
                if v == v then
                    return utf8.char(math.clamp(math.floor(v.X % (2 * math.pi) / math.pi / 2 * 256 + 0.5), 0, 255))
                        .. utf8.char(math.clamp(math.floor(v.Y % (2 * math.pi) / math.pi / 2 * 256 + 0.5), 0, 255))
                end
                return utf8.char(0) .. utf8.char(0)
            end
            local function decodeSingle(s)
                return utf8.codepoint(s) * math.pi * 2 / 256
            end
            local function anglesToRaw(a)
                if a.kind == 'Unnormalized' then
                    return Vector2.new(a.pitch, 0) * math.pi * 2 / 256
                end
                return Vector2.new(decodeSingle(encodeSingle(math.rad(a.pitch))), decodeSingle(encodeSingle(math.rad(a.yaw))))
            end
            local function anglesToEncoded(a)
                if a.kind == 'Unnormalized' then
                    return utf8.char(math.clamp(a.pitch, 0, 255)) .. utf8.char(math.clamp(a.yaw, 0, 255))
                end
                return encodeSingle(math.rad(a.pitch)) .. encodeSingle(math.rad(a.yaw))
            end

            local ViewAngleDriver = {}
            ViewAngleDriver.__index = ViewAngleDriver
            function ViewAngleDriver.new()
                return setmetatable({
                    _slots = {},
                    _winning = nil,
                    _fullySuppressed = false,
                    _dirty = false,
                }, ViewAngleDriver)
            end
            function ViewAngleDriver:_Resolve()
                local best, winner = nil, nil
                for priority, value in pairs(self._slots) do
                    if value ~= nil and (best == nil or priority > best) then
                        best = priority
                        winner = value
                    end
                end
                self._winning = winner
            end
            function ViewAngleDriver:_LoadJointsHook()
                if self._jointsRestore ~= nil then
                    return true
                end
                local joints = requireModuleRB('ClientFighterCharacterJoints')
                local original = joints and rawget(joints, 'Update') or nil
                if not joints or original == nil then
                    return false
                end
                local driver = self
                local function hooked(jointsSelf, a, b)
                    local cfc = rawget(jointsSelf, 'ClientFighterCharacter')
                    local cf = cfc and rawget(cfc, 'ClientFighter') or nil
                    if cf == nil then
                        return original(jointsSelf, a, b)
                    end
                    if rawget(cf, 'IsLocalPlayer') == true then
                        local winning = driver._winning
                        if winning ~= nil then
                            rbRawWrite(b, 'CameraRotationRaw', anglesToRaw(winning))
                        end
                    end
                    return original(jointsSelf, a, b)
                end
                rawset(joints, 'Update', hooked)
                self._jointsRestore = { joints = joints, original = original }
                return true
            end
            function ViewAngleDriver:_LoadReplicationHook()
                if self._replicationRestore ~= nil then
                    return true
                end
                local proto = resolveFighterControllerPrototype()
                local instance = resolveFighterController()
                local loop = proto and rawget(proto, '_CameraReplicationLoop') or nil
                if not proto or not instance or loop == nil then
                    return false
                end
                local utilIndex, util
                local ok, upvalues = pcall(debug.getupvalues, loop)
                if ok and type(upvalues) == 'table' then
                    for index, value in pairs(upvalues) do
                        if type(value) == 'table' then
                            local vmt = getmetatable(value)
                            local vidx = vmt and rawget(vmt, '__index') or nil
                            if vidx ~= nil and rawget(vidx, 'EncodeCameraRotation') ~= nil then
                                util = value
                                utilIndex = index
                                break
                            end
                        end
                    end
                end
                if utilIndex == nil or util == nil then
                    return false
                end
                local driver = self
                local replacement = {}
                function replacement.EncodeCameraRotation(_, raw)
                    if next(driver._slots) == nil and not driver._fullySuppressed then
                        return encodeCameraRotation(raw)
                    end
                    rbRawWrite(instance, '_replication_stopped', false)
                    local last = rawget(instance, '_last_encoded_camera_rotation')
                    if not last then
                        last = encodeCameraRotation(raw)
                    end
                    return last
                end
                if not pcall(debug.setupvalue, loop, utilIndex, replacement) then
                    return false
                end
                self._replicationRestore = { loop = loop, utilityIndex = utilIndex, utility = util }
                return true
            end
            function ViewAngleDriver:SendViewAngles(priority, value)
                if self._slots[priority] == value then
                    return
                end
                self._slots[priority] = value
                self._dirty = true
                self:_Resolve()
                if self._winning == nil then
                    return
                end
                if self:_LoadJointsHook() then
                    self:_LoadReplicationHook()
                end
            end
            function ViewAngleDriver:Flush()
                if not self._dirty or self._fullySuppressed then
                    return
                end
                local winning = self._winning
                if winning == nil then
                    self._dirty = false
                    return
                end
                self._dirty = false
                local remote = resolveCameraRotationRemote()
                if remote then
                    rbFireServerNative(remote, anglesToEncoded(winning), nil)
                end
            end
            function ViewAngleDriver:ClearAll()
                table.clear(self._slots)
                self._winning = nil
                self._dirty = false
            end
            function ViewAngleDriver:Destroy()
                local jointsRestore = self._jointsRestore
                if jointsRestore ~= nil then
                    self._jointsRestore = nil
                    pcall(rawset, jointsRestore.joints, 'Update', jointsRestore.original)
                end
                local replicationRestore = self._replicationRestore
                if replicationRestore ~= nil then
                    self._replicationRestore = nil
                    pcall(debug.setupvalue, replicationRestore.loop, replicationRestore.utilityIndex, replicationRestore.utility)
                end
            end

            -- ---- character controller wrapper (Kicia t4, lines 25419-25541) --------------
            local CharacterController = {}
            CharacterController.__index = CharacterController
            function CharacterController.new(rootPart)
                return setmetatable({
                    _rootDesync = RootDesync.new(rootPart),
                    _viewAngleDriver = ViewAngleDriver.new(),
                }, CharacterController)
            end
            function CharacterController:SetServerCFrame(cf)
                if self._rootDesync then
                    self._rootDesync:SetServerCFrame(cf)
                end
            end
            function CharacterController:GetClientCFrame()
                return self._rootDesync and self._rootDesync:GetClientCFrame() or nil
            end
            function CharacterController:SendViewAngles(priority, value)
                self._viewAngleDriver:SendViewAngles(priority, value)
            end
            function CharacterController:HeartbeatUpdate()
                if self._rootDesync then
                    self._rootDesync:HeartbeatUpdate()
                end
                self._viewAngleDriver:Flush()
            end
            function CharacterController:Destroy()
                self._viewAngleDriver:ClearAll()
                self._viewAngleDriver:Destroy()
                if self._rootDesync then
                    self._rootDesync:Destroy()
                    self._rootDesync = nil
                end
            end

            -- ---- forced-crouch state hook (Kicia t192, lines 12022-12081, simplified) -----
            -- Kicia additionally installs a dummy _UpdateServerState to suppress the game's
            -- own conflicting sends; the essential forcing is firing UpdateState directly.
            local StateHook = {}
            StateHook.__index = StateHook
            function StateHook.new()
                return setmetatable({ _forced = {} }, StateHook)
            end
            function StateHook:SetForced(name, value)
                local token = enc(name)
                if token == nil or self._forced[token] == value then
                    return
                end
                local remote = resolveUpdateStateRemote()
                if not remote then
                    return
                end
                self._forced[token] = value
                rbFireServerNative(remote, token, value, nil)
            end
            function StateHook:ClearForced(name, offValue)
                local token = enc(name)
                if token == nil or self._forced[token] == nil then
                    return
                end
                self._forced[token] = nil
                local remote = resolveUpdateStateRemote()
                if remote then
                    rbFireServerNative(remote, token, offValue, nil)
                end
            end

            -- ---- part glue (Kicia t116, lines 150715-150820) -----------------------------
            local VOID_CFRAME = CFrame.new(
                math.random(-100000, -10000),
                100000,
                math.random(-100000, 10000)
            )
            local PartGlue = {}
            PartGlue.__index = PartGlue
            function PartGlue.new()
                return setmetatable({ _gluedParts = {}, _bindings = {} }, PartGlue)
            end
            function PartGlue:_SetupGlue(part)
                local entry = self._gluedParts[part]
                if entry ~= nil then
                    entry.refCount = entry.refCount + 1
                    return
                end
                local weld = part:FindFirstChildOfClass('WeldConstraint')
                local originalPart1 = nil
                if weld ~= nil then
                    originalPart1 = weld.Part1
                    if originalPart1 ~= nil then
                        weld.Part1 = nil
                    end
                    part.Anchored = true
                end
                self._gluedParts[part] = { refCount = 1, weld = weld, originalPart1 = originalPart1 }
            end
            function PartGlue:_ReleaseGlue(part)
                local entry = self._gluedParts[part]
                if entry == nil then
                    return
                end
                entry.refCount = entry.refCount - 1
                if 0 < entry.refCount then
                    return
                end
                local weld = entry.weld
                if weld ~= nil and entry.originalPart1 ~= nil then
                    weld.Part1 = entry.originalPart1
                    entry.originalPart1.Anchored = false
                end
                self._gluedParts[part] = nil
            end
            function PartGlue:Acquire(ourPart, hitboxPart, useRotation)
                local prev = rbGetThreadIdentity()
                rbSetThreadIdentity(8)
                pcall(rbSetHidden, ourPart, 'PhysicsRepRootPart', hitboxPart)
                rbSetThreadIdentity(prev)
                local bound = self._bindings[ourPart]
                if bound ~= hitboxPart then
                    if bound ~= nil then
                        self:_ReleaseGlue(bound)
                    end
                    self:_SetupGlue(hitboxPart)
                    self._bindings[ourPart] = hitboxPart
                end
                local cf = CFrame.new(VOID_CFRAME.Position)
                if useRotation then
                    cf = cf * hitboxPart.CFrame.Rotation
                end
                hitboxPart.CFrame = cf
                return VOID_CFRAME
            end
            function PartGlue:Free(ourPart)
                local bound = self._bindings[ourPart]
                if bound == nil then
                    return
                end
                self._bindings[ourPart] = nil
                self:_ReleaseGlue(bound)
                local prev = rbGetThreadIdentity()
                rbSetThreadIdentity(8)
                pcall(rbSetHidden, ourPart, 'PhysicsRepRootPart', nil)
                rbSetThreadIdentity(prev)
            end
            function PartGlue:Destroy()
                for _, entry in pairs(self._gluedParts) do
                    local weld = entry.weld
                    if weld ~= nil and entry.originalPart1 ~= nil then
                        pcall(function()
                            weld.Part1 = entry.originalPart1
                            entry.originalPart1.Anchored = false
                        end)
                    end
                end
                table.clear(self._gluedParts)
                table.clear(self._bindings)
            end

            -- ---- enemy target list + validity (Kicia t190, lines 92617-92664) ------------
            local function isEnemyPlayer(player)
                if player == nil or player == LPRB then
                    return false
                end
                local localTeamId = LPRB:GetAttribute('TeamID')
                local theirTeamId = player:GetAttribute('TeamID')
                if localTeamId ~= nil and theirTeamId ~= nil then
                    return localTeamId ~= theirTeamId
                end
                if LPRB.Team ~= nil and player.Team ~= nil then
                    return LPRB.Team ~= player.Team
                end
                return true
            end
            local function isTargetInvincible(entity)
                local data = entity and rawget(entity, 'Data')
                return data ~= nil and rawget(data, 'IsInvincible') == true
            end
            local function collectEnemies()
                local out = {}
                local controller = resolveFighterController()
                local objects = controller and rawget(controller, 'Objects') or nil
                if type(objects) ~= 'table' then
                    return out
                end
                for _, fighter in ipairs(objects) do
                    local ok, entry = pcall(function()
                        local player = rawget(fighter, 'Player')
                        local entity = rawget(fighter, 'Entity')
                        local model = entity and rawget(entity, 'Model') or nil
                        if not model then
                            return nil
                        end
                        if player ~= nil and not isEnemyPlayer(player) then
                            return nil
                        end
                        local hitboxHead = model:FindFirstChild('HitboxHead')
                        local hitboxBody = model:FindFirstChild('HitboxBody')
                        local rootPart = model:FindFirstChild('HumanoidRootPart') or hitboxBody
                        if not (hitboxHead and rootPart) then
                            return nil
                        end
                        local humanoid = model:FindFirstChildOfClass('Humanoid')
                        return {
                            fighter = fighter,
                            player = player,
                            entity = entity,
                            model = model,
                            hitboxHead = hitboxHead,
                            hitboxBody = hitboxBody,
                            rootPart = rootPart,
                            itemObserver = rawget(fighter, 'itemObserver') or rawget(fighter, 'ItemObserver'),
                            alive = humanoid == nil or humanoid.Health > 0,
                            invincible = isTargetInvincible(entity),
                            hacker = false,
                            equippedGunProjectile = false,
                        }
                    end)
                    if ok and entry then
                        out[#out + 1] = entry
                    end
                end
                return out
            end
            local function isValidTarget(entry)
                return entry ~= nil and entry.alive and not entry.invincible and not entry.deflecting
            end
            local function selectTarget()
                local enemies = collectEnemies()
                local prioritizeHackers = Setting.PrioritizeHackers()
                if prioritizeHackers then
                    for _, entry in ipairs(enemies) do
                        if entry.hacker and isValidTarget(entry) then
                            return entry
                        end
                    end
                end
                for _, entry in ipairs(enemies) do
                    if not (prioritizeHackers and entry.hacker) and isValidTarget(entry) then
                        return entry
                    end
                end
                return nil
            end
            local function hasTargets()
                for _, entry in ipairs(collectEnemies()) do
                    if isValidTarget(entry) then
                        return true
                    end
                end
                return false
            end

            -- ---- weapon selection (Kicia t34.getAction, lines 122419-122490) -------------
            local function itemCategory(slotIndex)
                if slotIndex == 1 then
                    return 'Primary'
                elseif slotIndex == 2 then
                    return 'Secondary'
                elseif slotIndex == 3 then
                    return 'Melee'
                end
                return nil
            end
            local function isCategoryEnabled(category)
                if category == 'Primary' then
                    return Setting.WeaponPrimary()
                elseif category == 'Secondary' then
                    return Setting.WeaponSecondary()
                elseif category == 'Melee' then
                    return Setting.WeaponMelee()
                end
                return false
            end
            local function getAction(fighter)
                if not fighter then
                    return nil
                end
                local items = rawget(fighter, 'Items')
                if type(items) ~= 'table' then
                    return nil
                end
                local onEmpty = Setting.OnEmpty()
                local priorityList = {} -- Kicia default Priority = {} (all equal; first-found wins)
                -- The slot is the Items-table key (1=Primary, 2=Secondary, 3=Melee - the game's
                -- own EquipPrimary input is EquipItem(1)). Kicia's registry passes the same key
                -- into its wrapper as .index; ClientItems carry no index field of their own.
                local bestAttack, bestAttackPri, bestAttackIndex = nil, math.huge, nil
                local bestSwap, bestSwapPri, bestSwapIndex = nil, math.huge, nil
                local anyEnabled = false
                for slotKey, item in next, items do
                    if type(item) == 'table' then
                        local category = itemCategory(slotKey)
                        if category ~= nil and isCategoryEnabled(category) then
                            anyEnabled = true
                            local priority = table.find(priorityList, category) or math.huge
                            if itemType(item) == 'Gun' and itemAmmo(item) == 0 then
                                if itemAmmoReserve(item) > 0 and priority < bestSwapPri then
                                    if onEmpty == 'Reload' then
                                        bestAttackPri = priority
                                        bestAttack = item
                                        bestAttackIndex = slotKey
                                    else
                                        bestSwap = item
                                        bestSwapPri = priority
                                        bestSwapIndex = slotKey
                                    end
                                end
                            elseif bestAttack == nil or priority < bestAttackPri then
                                bestAttackPri = priority
                                bestAttack = item
                                bestAttackIndex = slotKey
                            end
                        end
                    end
                end
                if not anyEnabled then
                    return nil
                end
                if bestAttack == nil then
                    if onEmpty == 'Swap' or bestSwap == nil then
                        return nil
                    end
                    if itemIsEquipped(bestSwap) then
                        return { type = 'Reload', item = bestSwap, itemType = itemType(bestSwap), index = bestSwapIndex }
                    end
                    return { type = 'Swap', item = bestSwap, itemType = itemType(bestSwap), index = bestSwapIndex }
                end
                local emptyGun = itemType(bestAttack) == 'Gun' and itemAmmo(bestAttack) == 0
                if not itemIsEquipped(bestAttack) then
                    return { type = 'Swap', item = bestAttack, itemType = itemType(bestAttack), index = bestAttackIndex }
                end
                if emptyGun then
                    return { type = 'Reload', item = bestAttack, itemType = itemType(bestAttack), index = bestAttackIndex }
                end
                return { type = 'Attack', item = bestAttack, itemType = itemType(bestAttack), index = bestAttackIndex }
            end

            -- ---- shoot lock (Kicia t93, lines 65724-65750) -------------------------------
            local ShootLock = {}
            ShootLock.__index = ShootLock
            function ShootLock.new()
                return setmetatable({ _lockedUntil = nil }, ShootLock)
            end
            function ShootLock:ShouldFire(canFire, lockDuration)
                local now = os.clock()
                local locked = self._lockedUntil ~= nil and now < self._lockedUntil
                if canFire then
                    self._lockedUntil = now + lockDuration
                end
                if not locked then
                    locked = canFire
                end
                return locked
            end
            function ShootLock:Reset()
                self._lockedUntil = nil
            end

            -- ---- spatial limit gate (Kicia t98, lines 142617-142668) ---------------------
            local SPATIAL_BOUND = 4194304
            local function outOfSpatialBound(pos)
                return SPATIAL_BOUND <= math.abs(pos.X) or SPATIAL_BOUND <= math.abs(pos.Y) or SPATIAL_BOUND <= math.abs(pos.Z)
            end
            local SpatialLimitGate = {}
            SpatialLimitGate.__index = SpatialLimitGate
            function SpatialLimitGate.new()
                return setmetatable({ _measurements = {} }, SpatialLimitGate)
            end
            function SpatialLimitGate:Tick(target)
                local key = target.fighter or target
                local m = self._measurements[key]
                if m == nil then
                    m = { expectedDuration = 1 }
                    self._measurements[key] = m
                end
                local now = os.clock()
                local entry = m.limitEntryTime
                local hasAmmo = target.equippedAmmoState ~= false
                if not outOfSpatialBound(target.rootPart.Position) then
                    if entry ~= nil then
                        if hasAmmo then
                            m.expectedDuration = now - entry
                        end
                        m.limitEntryTime = nil
                    end
                    return false
                end
                if entry == nil then
                    m.limitEntryTime = now
                    entry = now
                end
                if hasAmmo and (m.expectedDuration - Setting.Stability()) <= (now - entry) then
                    return false
                end
                return true
            end

            -- ---- defensive module (Kicia t156, lines 151628-151664) ----------------------
            local function localShieldStance(fighter)
                local items = fighter and rawget(fighter, 'Items') or nil
                if type(items) ~= 'table' then
                    return 'None'
                end
                for _, item in next, items do
                    if type(item) == 'table' and itemName(item) == 'Riot Shield' then
                        if itemIsEquipped(item) then
                            return 'Equipped'
                        end
                        return 'Unequipped'
                    end
                end
                return 'None'
            end
            local function getDefensiveCFrame(cframe, stance, targetRootPart)
                if stance == 'Equipped' then
                    return CFrame.new(cframe.Position, targetRootPart.Position)
                end
                if stance == 'Unequipped' then
                    return CFrame.new(cframe.Position, cframe.Position + (cframe.Position - targetRootPart.Position))
                end
                return cframe
            end
            local function getDefensiveViewAngles(stance)
                if stance == 'None' then
                    return nil
                end
                local pitch = (stance == 'Equipped') and 90 or -90
                return { kind = 'Normalized', pitch = pitch, yaw = rbRandom:NextNumber(0, 360) }
            end

            -- ---- evasion (Kicia f573 / f4230 / t167 / t103) ------------------------------
            local FAR_AXIS = 1073741824
            local function ringPoint(anchor, minR, maxR)
                local angle = rbRandom:NextNumber(0, 2 * math.pi)
                local radius = rbRandom:NextNumber(minR, maxR)
                return CFrame.new(anchor + Vector3.new(math.cos(angle) * radius, 0, math.sin(angle) * radius))
                    * CFrame.fromOrientation(
                        rbRandom:NextNumber(0, 2 * math.pi),
                        rbRandom:NextNumber(0, 2 * math.pi),
                        rbRandom:NextNumber(0, 2 * math.pi)
                    )
            end
            local function scatterFar(pos, anchorFromCharacter, baseRadius, radiusFactor)
                local extra = baseRadius * radiusFactor
                local anchor = anchorFromCharacter and pos or Vector3.new(0, pos.Y, 0)
                local ring = ringPoint(anchor, baseRadius, baseRadius + extra)
                local ringPos = ring.Position
                local x, y, z = ringPos.X, ringPos.Y, ringPos.Z
                local pick = rbRandom:NextInteger(1, 3)
                if pick == 1 then
                    x = FAR_AXIS
                elseif pick == 2 then
                    y = FAR_AXIS
                else
                    z = FAR_AXIS
                end
                return ring - ringPos + Vector3.new(x, y, z)
            end
            local function randomEvade(clientCF)
                return scatterFar(clientCF.Position, Setting.RandomAnchorFromCharacter(), Setting.RandomBaseRadius(), Setting.RandomRadiusFactor())
            end
            local function translocateEvade(clientCF, hasTargetsNow)
                -- Kicia fallback (t103.compute): a far ring-scatter (v107(pos, 10000, 1e9)).
                if not hasTargetsNow then
                    return ringPoint(clientCF.Position, 10000, 1000000000)
                end
                local chosen = nil
                for _, part in ipairs(CollectionServiceRB:GetTagged('OutOfBoundsPart')) do
                    if part:GetAttribute('KillDelay') == 0 then
                        chosen = part
                        break
                    end
                end
                if chosen == nil then
                    return ringPoint(clientCF.Position, 10000, 1000000000)
                end
                return chosen.CFrame * CFrame.new(0, -chosen.Size.Y / 2 + Setting.TranslocateOffset(), 0)
            end
            local function depthOsc(range, freq)
                return range.Min + (range.Max - range.Min) * ((math.sin(os.clock() * (2 * math.pi * freq)) + 1) * 0.5)
            end
            local function surfaceCFrame(surface, up, forward)
                return CFrame.fromMatrix(
                    surface.surfacePosition - surface.up * 0.01 - surface.up * up + surface.forward * forward,
                    surface.right,
                    surface.up,
                    -surface.forward
                )
            end
            local PB_OVERLAP = OverlapParams.new()
            PB_OVERLAP.FilterType = Enum.RaycastFilterType.Exclude
            PB_OVERLAP.FilterDescendantsInstances = {}
            PB_OVERLAP.BruteForceAllSlow = true
            local PB_PROBE_SIZE = Vector3.new(5, 5, 5)
            local function isBoundaryPart(part)
                return part.Name == 'Barriers' or part:HasTag('OutOfBoundsPart') or part:HasTag('KillBrick')
            end
            local function hasBoundaryNear(pos)
                for _, part in ipairs(WorkspaceRB:GetPartBoundsInBox(CFrame.new(pos), PB_PROBE_SIZE, PB_OVERLAP)) do
                    if isBoundaryPart(part) then
                        return true
                    end
                end
                return false
            end
            -- Kicia's f6204 (surface descriptor from a part face) is erased; reconstructed as the
            -- part's top-face frame - the only shape consistent with surfaceCFrame's fields.
            local function describeSurface(part)
                local cf = part.CFrame
                return {
                    surfacePosition = (cf * CFrame.new(0, part.Size.Y / 2, 0)).Position,
                    up = cf.UpVector,
                    right = cf.RightVector,
                    forward = cf.LookVector,
                }
            end
            local ProjectileBreaker = {}
            ProjectileBreaker.__index = ProjectileBreaker
            function ProjectileBreaker.new()
                return setmetatable({
                    _nextPositionCooldown = -1,
                    _poolEnvironmentID = nil,
                    _pool = {},
                    _processedParts = {},
                    _lastBreakSurface = nil,
                }, ProjectileBreaker)
            end
            function ProjectileBreaker:BindEnvironment(envId)
                self._poolEnvironmentID = envId
                self._pool = {}
                self._processedParts = {}
            end
            function ProjectileBreaker:_HasProjectileThreat()
                for _, entry in ipairs(collectEnemies()) do
                    if entry.equippedGunProjectile then
                        return true
                    end
                end
                return false
            end
            function ProjectileBreaker:_ScanBatch(envId)
                local depthForwardMax = PB_DEPTH_FORWARD.Min + PB_DEPTH_FORWARD.Max
                local upMid = (PB_DEPTH_UP.Min + PB_DEPTH_UP.Max) * 0.5
                local forwardMid = depthForwardMax * 0.5
                local scanned = 0
                local function consider(part)
                    if not (part:IsA('BasePart') and not self._processedParts[part]) then
                        return
                    end
                    self._processedParts[part] = true
                    scanned = scanned + 1
                    local surface = describeSurface(part)
                    if hasBoundaryNear(surfaceCFrame(surface, upMid, forwardMid).Position) then
                        return
                    end
                    self._pool[#self._pool + 1] = surface
                end
                for _, tagged in ipairs(CollectionServiceRB:GetTagged('RaycastWhitelist' .. tostring(envId))) do
                    if not isBoundaryPart(tagged) then
                        consider(tagged)
                        if 64 <= scanned or 30 <= #self._pool then
                            return
                        end
                        for _, descendant in ipairs(tagged:GetDescendants()) do
                            if not isBoundaryPart(descendant) then
                                consider(descendant)
                                if 64 <= scanned or 30 <= #self._pool then
                                    return
                                end
                            end
                        end
                    end
                end
            end
            function ProjectileBreaker:_BreakLine()
                local envId = self._poolEnvironmentID
                if envId == nil then
                    return nil
                end
                if #self._pool < 30 then
                    self:_ScanBatch(envId)
                end
                if #self._pool < 30 then
                    return nil
                end
                self._nextPositionCooldown = os.clock() + Setting.RepositionInterval()
                return self._pool[rbRandom:NextInteger(1, #self._pool)]
            end
            function ProjectileBreaker:Compute(clientCF)
                if os.clock() < self._nextPositionCooldown then
                    local last = self._lastBreakSurface
                    if last ~= nil then
                        return surfaceCFrame(last, depthOsc(PB_DEPTH_UP, PB_DEPTH_UP_FREQ), depthOsc(PB_DEPTH_FORWARD, PB_DEPTH_FORWARD_FREQ))
                    end
                end
                if not self:_HasProjectileThreat() then
                    self._lastBreakSurface = nil
                    return scatterFar(clientCF.Position, PB_FALLBACK_ANCHOR_FROM_CHARACTER, PB_FALLBACK_BASE_RADIUS, PB_FALLBACK_RADIUS_FACTOR)
                end
                local breakLine = self:_BreakLine()
                if breakLine == nil then
                    return scatterFar(clientCF.Position, PB_FALLBACK_ANCHOR_FROM_CHARACTER, PB_FALLBACK_BASE_RADIUS, PB_FALLBACK_RADIUS_FACTOR)
                end
                self._lastBreakSurface = breakLine
                return surfaceCFrame(breakLine, depthOsc(PB_DEPTH_UP, PB_DEPTH_UP_FREQ), depthOsc(PB_DEPTH_FORWARD, PB_DEPTH_FORWARD_FREQ))
            end
            function ProjectileBreaker:ResetState()
                self._nextPositionCooldown = -1
                self._lastBreakSurface = nil
            end

            -- ---- firing strategies (Kicia t96 hitscan / t98 melee) -----------------------
            local function farMiss()
                return CFrame.new(
                    math.random(-1000000, 1000000),
                    math.random(5000, 10000),
                    math.random(-1000000, 1000000)
                )
            end
            local HitscanStrategy = {}
            HitscanStrategy.__index = HitscanStrategy
            function HitscanStrategy.new(partGlue)
                return setmetatable({ _partGlue = partGlue, _shootLock = ShootLock.new() }, HitscanStrategy)
            end
            function HitscanStrategy:Plan(dt, target, item, ourRootPart, canFire)
                local hitboxHead = target.hitboxHead
                local above = isAbove(target)
                local offset = above and OFFSET_ABOVE or OFFSET_BELOW
                local void = self._partGlue:Acquire(ourRootPart, hitboxHead)
                self._gluedOurPart = ourRootPart
                local cframe
                if above then
                    cframe = void + offset
                else
                    cframe = CFrame.new(void.Position + offset, hitboxHead.Position)
                end
                if not self._shootLock:ShouldFire(canFire, dt * Setting.ShootFrames()) then
                    return farMiss(), nil
                end
                local _, oy, oz = target.rootPart.CFrame:ToOrientation()
                local pitch = above and PITCH_ABOVE or PITCH_BELOW
                local aim1 = buildAim(above and AIM_ABOVE_ORIGIN or AIM_BELOW_ORIGIN, pitch, oy, oz)
                local aim2 = buildAim(above and AIM_ABOVE_END or AIM_BELOW_END, pitch, oy, oz)
                local objectId = itemObjectId(item)
                local isRaycast = itemIsRaycast(item)
                local function weaponAction()
                    fireGun(objectId, isRaycast, aim1, aim2, hitboxHead, AIM_EXTRA)
                end
                return cframe, weaponAction
            end
            function HitscanStrategy:ResetState()
                self._shootLock:Reset()
                local glued = self._gluedOurPart
                if glued ~= nil then
                    self._partGlue:Free(glued)
                    self._gluedOurPart = nil
                end
            end

            local BACKSTAB_WINDOW = 0.625
            local BACKSTAB_COOLDOWN = 1.25
            local MeleeStrategy = {}
            MeleeStrategy.__index = MeleeStrategy
            function MeleeStrategy.new(partGlue)
                return setmetatable({
                    _partGlue = partGlue,
                    _shootLock = ShootLock.new(),
                    _hitboxWindowUntil = -1,
                    _attackCooldown = -1,
                }, MeleeStrategy)
            end
            local function meleeViewAngles(px, oy)
                return { kind = 'Normalized', pitch = math.deg(px), yaw = math.deg(oy) }
            end
            function MeleeStrategy:_RecordBackstab()
                local now = os.clock()
                self._hitboxWindowUntil = now + BACKSTAB_WINDOW
                self._attackCooldown = now + BACKSTAB_COOLDOWN
            end
            function MeleeStrategy:Plan(dt, target, item, ourRootPart, canFire)
                local hitboxHead = target.hitboxHead
                local above = isAbove(target)
                local offset = above and OFFSET_ABOVE or OFFSET_BELOW
                local void = self._partGlue:Acquire(ourRootPart, hitboxHead)
                self._gluedOurPart = ourRootPart
                local cframe
                if above then
                    cframe = void + offset
                else
                    cframe = CFrame.new(void.Position + offset, hitboxHead.Position)
                end
                local px, oy, oz = target.rootPart.CFrame:ToOrientation()
                local pitch = above and PITCH_ABOVE or PITCH_BELOW
                local aim1 = buildAim(above and AIM_ABOVE_ORIGIN or AIM_BELOW_ORIGIN, pitch, oy, oz)
                local aim2 = buildAim(above and AIM_ABOVE_END or AIM_BELOW_END, pitch, oy, oz)
                local objectId = itemObjectId(item)
                local now = os.clock()
                if now < self._hitboxWindowUntil then
                    return cframe, meleeViewAngles(px, oy), function()
                        fireMeleeHeavy(objectId, aim1, aim2, hitboxHead, AIM_EXTRA)
                    end
                end
                if not self._shootLock:ShouldFire(canFire, dt * Setting.ShootFrames()) then
                    return farMiss(), nil, nil
                end
                if now < self._attackCooldown then
                    return farMiss(), nil, nil
                end
                if itemName(item) ~= 'Knife' then
                    return cframe, nil, function()
                        fireMeleeAttack(objectId, aim1, aim2, hitboxHead, AIM_EXTRA)
                    end
                end
                self:_RecordBackstab()
                return cframe, meleeViewAngles(px, oy), function()
                    fireMeleeHeavy(objectId, aim1, aim2, hitboxHead, AIM_EXTRA)
                end
            end
            function MeleeStrategy:ResetState()
                self._hitboxWindowUntil = -1
                self._attackCooldown = -1
                self._shootLock:Reset()
                local glued = self._gluedOurPart
                if glued ~= nil then
                    self._partGlue:Free(glued)
                    self._gluedOurPart = nil
                end
            end

            -- ---- FFlag environment toggles (Kicia SetEnabled, lines 63538-63571) ----------
            local ORIGINAL_FALLEN_PARTS_HEIGHT = nil
            local function applyEnabledFFlags(enabled)
                if enabled and ORIGINAL_FALLEN_PARTS_HEIGHT == nil then
                    ORIGINAL_FALLEN_PARTS_HEIGHT = WorkspaceRB.FallenPartsDestroyHeight
                end
                pcall(function()
                    WorkspaceRB.FallenPartsDestroyHeight = enabled and (0 / 0) or (ORIGINAL_FALLEN_PARTS_HEIGHT or -500)
                end)
                if rbSetFFlag then
                    pcall(rbSetFFlag, 'DFIntS2PhysicsSenderRate', enabled and '120' or '15')
                    pcall(rbSetFFlag, 'DFIntAssemblyHistoryBufferSize', enabled and '2147483648' or '15')
                    pcall(rbSetFFlag, 'DFIntAssemblyHistorySkipSize', enabled and '0' or '8')
                end
            end

            -- ---- controller (Kicia t1, lines 63573-63758) --------------------------------
            local Controller = {}
            Controller.__index = Controller
            function Controller.new()
                local partGlue = PartGlue.new()
                return setmetatable({
                    _enabled = false,
                    _partGlue = partGlue,
                    _hitscanStrategy = HitscanStrategy.new(partGlue),
                    _meleeStrategy = MeleeStrategy.new(partGlue),
                    _projectileBreaker = ProjectileBreaker.new(),
                    _spatialLimitGate = SpatialLimitGate.new(),
                    _stateHook = StateHook.new(),
                    _characterController = nil,
                    _boundRootPart = nil,
                    _lastTargetWorld = nil,
                    _lastDefensiveViewAngles = nil,
                }, Controller)
            end
            function Controller:SetEnabled(enabled)
                if self._enabled == enabled then
                    return
                end
                self._enabled = enabled
                applyEnabledFFlags(enabled)
                self:_Reset()
            end
            function Controller:_ApplyForcedCrouch(on)
                if on then
                    self._stateHook:SetForced('IsCrouching', true)
                else
                    self._stateHook:ClearForced('IsCrouching', false)
                end
            end
            function Controller:_EnsureCharacterController()
                local Char, HumanoidRootPart = GetChar(), GetRoot()
                if not HumanoidRootPart or HumanoidRootPart.Parent ~= Char then
                    if self._characterController then
                        self._characterController:Destroy()
                        self._characterController = nil
                        self._boundRootPart = nil
                    end
                    return nil
                end
                if self._characterController == nil or self._boundRootPart ~= HumanoidRootPart then
                    if self._characterController then
                        self._characterController:Destroy()
                    end
                    self._characterController = CharacterController.new(HumanoidRootPart)
                    self._boundRootPart = HumanoidRootPart
                end
                return self._characterController
            end
            function Controller:_EvadePlan(clientCF, mode)
                if mode == 'Off' then
                    return {}
                end
                if mode ~= 'ProjectileBreaker' then
                    return { cframe = randomEvade(clientCF) }
                end
                return { cframe = self._projectileBreaker:Compute(clientCF), shouldSkipDefense = true }
            end
            function Controller:_Plan(dt, action, target, ourRootPart, clientCF, mode)
                local canFire = true
                if target ~= nil then
                    canFire = not self._spatialLimitGate:Tick(target)
                end
                if action == nil then
                    return self:_EvadePlan(clientCF, mode)
                end
                if action.type == 'Swap' then
                    local plan = self:_EvadePlan(clientCF, mode)
                    local item = action.item
                    local index = action.index
                    plan.weaponAction = function() equipItem(item, index) end
                    return plan
                end
                if action.type == 'Reload' then
                    local plan = self:_EvadePlan(clientCF, mode)
                    local item = action.item
                    plan.weaponAction = function() reloadItem(item) end
                    return plan
                end
                if target == nil then
                    return self:_EvadePlan(clientCF, mode)
                end
                if action.itemType == 'Melee' then
                    local cframe, viewAngles, weaponAction = self._meleeStrategy:Plan(dt, target, action.item, ourRootPart, canFire)
                    return { cframe = cframe, viewAngles = viewAngles, weaponAction = weaponAction, shouldSkipDefense = true, shouldForceCrouch = true }
                end
                if action.itemType ~= 'Gun' then
                    return {}
                end
                if itemIsReloading(action.item) then
                    return self:_EvadePlan(clientCF, mode)
                end
                local cframe, weaponAction = self._hitscanStrategy:Plan(dt, target, action.item, ourRootPart, canFire)
                return { cframe = cframe, weaponAction = weaponAction, shouldForceCrouch = true, isAimPose = weaponAction ~= nil }
            end
            function Controller:_ApplyPlan(plan, target, characterController, fighter)
                local cframe = plan.cframe
                if cframe == nil or target == nil or plan.shouldSkipDefense then
                    characterController:SetServerCFrame(cframe)
                    characterController:SendViewAngles(20, plan.viewAngles)
                    return
                end
                local stance = localShieldStance(fighter)
                characterController:SetServerCFrame(getDefensiveCFrame(cframe, stance, target.rootPart))
                if plan.isAimPose or plan.shouldDefendInPlace then
                    self._lastDefensiveViewAngles = getDefensiveViewAngles(stance)
                end
                characterController:SendViewAngles(20, plan.viewAngles or self._lastDefensiveViewAngles)
            end
            function Controller:Update(dt)
                local fighter = resolveLocalFighter()
                local characterController = self:_EnsureCharacterController()
                if fighter == nil or characterController == nil or not self._enabled then
                    self:_Reset()
                    return
                end
                if RivalsRuntimeBridge.IsReadyToFight and not RivalsRuntimeBridge.IsReadyToFight() then
                    self:_Reset()
                    return
                end
                local ourRootPart = self._boundRootPart
                local clientCF = characterController:GetClientCFrame()
                local mode = Setting.EvasionMode()
                if mode == 'Translocate' then
                    self:_ApplyForcedCrouch(false)
                    characterController:SetServerCFrame(translocateEvade(clientCF, hasTargets()))
                    characterController:HeartbeatUpdate()
                    return
                end
                local target = selectTarget()
                local action = getAction(fighter)
                self._lastTargetWorld = target ~= nil and target.rootPart.Position or nil
                local plan = self:_Plan(dt, action, target, ourRootPart, clientCF, mode)
                self:_ApplyPlan(plan, target, characterController, fighter)
                self:_ApplyForcedCrouch(plan.shouldForceCrouch == true)
                if plan.weaponAction ~= nil then
                    plan.weaponAction()
                end
                characterController:HeartbeatUpdate()
            end
            function Controller:GetLastTargetWorld()
                return self._lastTargetWorld
            end
            function Controller:_Reset()
                self._lastTargetWorld = nil
                self._lastDefensiveViewAngles = nil
                self:_ApplyForcedCrouch(false)
                self._meleeStrategy:ResetState()
                self._hitscanStrategy:ResetState()
                self._projectileBreaker:ResetState()
                if self._characterController then
                    self._characterController:SetServerCFrame(nil)
                    self._characterController:SendViewAngles(20, nil)
                    self._characterController:HeartbeatUpdate()
                end
            end
            function Controller:Destroy()
                self:SetEnabled(false)
                self:_Reset()
                if self._characterController then
                    self._characterController:Destroy()
                    self._characterController = nil
                    self._boundRootPart = nil
                end
                self._partGlue:Destroy()
                applyEnabledFFlags(false)
            end

            -- ---- lifecycle / bridge ------------------------------------------------------
            local controllerInstance = nil
            local function ensureController()
                if controllerInstance == nil then
                    controllerInstance = Controller.new()
                end
                return controllerInstance
            end
            function KiciaRagebot.IsEnabled()
                if RagebotSettings.Enabled ~= true then
                    return false
                end
                if KiciaRagebot.CapsOk == nil then
                    KiciaRagebot.CapsOk = __kicia_hook_genv.KiciaHookCaps.gate('Ragebot', 'getgc', 'sethiddenproperty')
                end
                return KiciaRagebot.CapsOk == true
            end
            function KiciaRagebot.Update(dt)
                local controller = ensureController()
                local enabled = KiciaRagebot.IsEnabled()
                if controller._enabled ~= enabled then
                    controller:SetEnabled(enabled)
                end
                controller:Update(dt or 0)
            end
            function KiciaRagebot.Reset()
                if controllerInstance then
                    controllerInstance:_Reset()
                end
            end
            function KiciaRagebot.Destroy()
                if controllerInstance then
                    controllerInstance:Destroy()
                    controllerInstance = nil
                end
            end
            RivalsRuntimeBridge.UpdateKiciaRagebot = KiciaRagebot.Update
            RivalsRuntimeBridge.ResetKiciaRagebot = KiciaRagebot.Reset
            RivalsRuntimeBridge.DestroyKiciaRagebot = KiciaRagebot.Destroy
end

init({
    RivalsRuntimeBridge = Bridge,
    Options = Options,
    Toggles = Toggles,
    FighterDataCache = FighterDataCache,
    GetChar = GetChar,
    GetRoot = GetRoot,
    Genv = Genv,
})

assert(Bridge.KiciaRagebot, "Ragebot kernel failed to initialize")

local HeartbeatConnection = RunService.Heartbeat:Connect(function(dt)
    local ok, err = pcall(function()
        Bridge.KiciaRagebot.Update(dt)
    end)
    if not ok then warn("[Swiftnoob Ragebot] " .. tostring(err)) end
end)

local function UnloadRagebot()
    RagebotSettings.Enabled = false
    if HeartbeatConnection then HeartbeatConnection:Disconnect() end
    if CharacterAddedConnection then CharacterAddedConnection:Disconnect() end
    if Bridge.KiciaRagebot then
        pcall(Bridge.KiciaRagebot.Destroy)
    end
    local env = (type(getgenv) == "function" and getgenv()) or _G
    if env.SwiftnoobModules then env.SwiftnoobModules.Ragebot = nil end
end

local env = (type(getgenv) == "function" and getgenv()) or _G
env.SwiftnoobModules = env.SwiftnoobModules or {}
env.SwiftnoobModules.Ragebot = {
    Settings = RagebotSettings,
    Unload = UnloadRagebot,
    Runtime = Bridge.KiciaRagebot,
}
return env.SwiftnoobModules.Ragebot
]=]

local SOURCE_SkinChanger = [=[
local function SwiftnoobRunSkinChanger()
if getgenv().RivalsCosmeticsCleanup then
    pcall(getgenv().RivalsCosmeticsCleanup)
end

if not game:IsLoaded() then
    game.Loaded:Wait()
end

local rs = game:GetService("ReplicatedStorage")
local http = game:GetService("HttpService")
local plr = game:GetService("Players").LocalPlayer

local function waitFor(getter)
    local deadline = os.clock() + 90
    while os.clock() < deadline do
        local ok, value = pcall(getter)
        if ok and value then
            return value
        end
        task.wait(0.5)
    end
end

local scripts = plr:WaitForChild("PlayerScripts")
local lib = waitFor(function() return require(rs.Modules.CosmeticLibrary) end)
local replicated = waitFor(function() return require(rs.Modules.ReplicatedClass) end)
local vmClass = waitFor(function() return require(scripts.Modules.ClientReplicatedClasses.ClientFighter.ClientItem.ClientViewModel) end)
local pdc = waitFor(function() return require(scripts.Controllers.PlayerDataController) end)
local viewModels = waitFor(function() return scripts.Assets.ViewModels end)
local classes = waitFor(function() return scripts.Modules.ViewModels end)
local equipRemote = waitFor(function() return rs.Remotes.Data.EquipCosmetic end)

if not (lib and replicated and vmClass and pdc and viewModels and classes and equipRemote) then
    warn("Rivals Cosmetics: game modules not ready")
    return
end

local folder = "Cryptic Hub"
local file = folder .. "/Rivals Cosmetics.json"
local slots = { Skin = true, Wrap = true, Charm = true, Finisher = true }
local added = {}
local saved = {}
local alive = true
local swaps = {}
local swapping
local moduleCache = {}
local modelCache = {}
local oldGet = replicated.Get
local oldVmGet = rawget(vmClass, "Get")

local function get(key)
    local ok, v = pcall(pdc.CurrentData.Get, pdc.CurrentData, key)
    return ok and v or nil
end

waitFor(function() return get("CosmeticInventory") and get("WeaponInventory") end)

local function flush()
    pcall(function()
        if not isfolder(folder) then
            makefolder(folder)
        end
        writefile(file, http:JSONEncode(saved))
    end)
end

local function find(weapon)
    local list = get("WeaponInventory")
    if not list then return end
    for _, w in pairs(list) do
        if w.Name == weapon then
            return w
        end
    end
end

local inv = get("CosmeticInventory")
for name in pairs(lib.Cosmetics) do
    if inv and inv[name] == nil then
        inv[name] = true
        added[name] = true
    end
end

pcall(function()
    if isfile(file) then
        saved = http:JSONDecode(readfile(file))
    end
end)

for weapon, picks in pairs(saved) do
    local w = find(weapon)
    if w then
        for slot, entry in pairs(picks) do
            if slots[slot] and lib.Cosmetics[entry.Name] then
                w[slot] = entry
            end
        end
    end
end

local function baseOf(name)
    local cosmetic = lib.Cosmetics[name]
    if cosmetic and cosmetic.Type == "Skin" and cosmetic.ItemName then
        return cosmetic.ItemName
    end
    return name
end

local function moduleOf(name)
    local cached = moduleCache[name]
    if cached == nil then
        local found = classes:FindFirstChild(name, true)
        cached = found and found:IsA("ModuleScript") and found or false
        moduleCache[name] = cached
    end
    return cached or nil
end

local function hasModel(name)
    local cached = modelCache[name]
    if cached == nil then
        cached = viewModels:FindFirstChild(name, true) ~= nil
        modelCache[name] = cached
    end
    return cached
end

local function installSwap(weapon)
    if swaps[weapon] then return end
    local defaultModule = moduleOf(weapon)
    if not defaultModule then return end
    local ok, class = pcall(require, defaultModule)
    if not ok or type(class) ~= "table" or type(rawget(class, "new")) ~= "function" then return end
    local origNew = class.new
    swaps[weapon] = { class = class, origNew = origNew }
    class.new = function(...)
        local picks = alive and saved[weapon]
        local skin = picks and picks.Skin
        local skinModule = skin and moduleOf(skin.Name)
        if skinModule and not swapping and hasModel(skin.Name)
            and (skinModule.Parent == defaultModule.Parent or skinModule.Parent == defaultModule) then
            local loaded, skinClass = pcall(require, skinModule)
            if loaded and type(skinClass) == "table" and type(skinClass.new) == "function" then
                swapping = { weapon = weapon, skin = skin.Name }
                local built, object = pcall(skinClass.new, ...)
                swapping = nil
                if built then
                    return object
                end
            end
        end
        return origNew(...)
    end
end

for weapon, picks in pairs(saved) do
    if picks.Skin then
        installSwap(weapon)
    end
end

replicated.Get = function(self, key)
    if alive and slots[key] then
        local data = rawget(self, "Data")
        local picks = data and saved[baseOf(data.Name)]
        local entry = picks and picks[key]
        if entry ~= nil then
            return entry
        end
    end
    return oldGet(self, key)
end

vmClass.Get = function(self, key)
    if alive and key == "Name" then
        local data = rawget(self, "Data")
        if data then
            local weapon = baseOf(data.Name)
            if swapping and swapping.weapon == weapon then
                return swapping.skin
            end
            local picks = saved[weapon]
            local skin = picks and picks.Skin
            if skin and not moduleOf(skin.Name) and hasModel(skin.Name) and (data.Name == weapon or not moduleOf(data.Name)) then
                return skin.Name
            end
        end
    end
    return (oldVmGet or replicated.Get)(self, key)
end

local function refreshHeld(weapon, slot)
    if slot ~= "Wrap" and slot ~= "Charm" then return end
    for _, obj in ipairs(getgc(true)) do
        if type(obj) == "table" and type(rawget(obj, "Data")) == "table" and rawget(obj, "ClientItem") and rawget(obj, "Model") and baseOf(obj.Data.Name) == weapon then
            local entry = saved[weapon] and saved[weapon][slot]
            obj.Data[slot] = entry
            local signal = obj._value_changed_events and obj._value_changed_events[slot]
            if signal then
                pcall(signal.Fire, signal, entry)
            end
            if slot == "Wrap" and obj._UpdateWrap then
                pcall(obj._UpdateWrap, obj)
            end
        end
    end
end

local function equip(weapon, slot, name, extra)
    local w = find(weapon)
    if not w then return false end
    local entry
    if name then
        entry = { Name = name, Inverted = slot == "Wrap" and extra and extra.IsInverted or nil }
    end
    w[slot] = entry
    saved[weapon] = saved[weapon] or {}
    saved[weapon][slot] = entry
    if slot == "Skin" and entry then
        installSwap(weapon)
    end
    flush()
    refreshHeld(weapon, slot)
    return true
end

-- Emotes (measured from EmoteController.lua / EquipEmote.lua / EmoteWheel.lua):
-- all emotes are already unlocked above (they are CosmeticLibrary entries with Type "Emote").
-- Equipping normally fires Remotes.Data.EquipEmote, which the server rejects for emotes you do not own,
-- so EmoteController:EquipEmote is replaced to write PlayerDataController "EquippedEmotes" locally
-- ({ [tostring(slot)] = { Name = emote } }) and the choice is saved per slot.
local emoteController = waitFor(function() return require(scripts.Controllers.EmoteController) end)
local emoteFile = folder .. "/Rivals Emotes.json"
local savedEmotes = {}
local applying = false
local emoteConn
local emoteHooked = false
local oldEquipEmote = emoteController and rawget(emoteController, "EquipEmote")

pcall(function()
    if isfile(emoteFile) then
        savedEmotes = http:JSONDecode(readfile(emoteFile))
    end
end)

local function flushEmotes()
    pcall(function()
        if not isfolder(folder) then
            makefolder(folder)
        end
        writefile(emoteFile, http:JSONEncode(savedEmotes))
    end)
end

local function isEmote(name)
    local cosmetic = lib.Cosmetics[name]
    return cosmetic ~= nil and cosmetic.Type == "Emote"
end

local function applyEmotes()
    local data = get("EquippedEmotes")
    if type(data) ~= "table" then return end
    applying = true
    pcall(function()
        for slot, name in pairs(savedEmotes) do
            if name == false then
                data[slot] = nil
            elseif isEmote(name) and not (data[slot] and data[slot].Name == name) then
                data[slot] = { Name = name }
            end
        end
        local ok = pcall(pdc.Set, pdc, "EquippedEmotes", data)
        if not ok then
            pdc:GetDataChangedSignal("EquippedEmotes"):Fire(data)
        end
    end)
    applying = false
end

if emoteController and type(emoteController.EquipEmote) == "function" then
    local baseEquipEmote = emoteController.EquipEmote
    rawset(emoteController, "EquipEmote", function(self, slot, name)
        if alive and slot ~= nil and (name == nil or isEmote(name)) then
            savedEmotes[tostring(slot)] = name or false
            flushEmotes()
            applyEmotes()
            return
        end
        return baseEquipEmote(self, slot, name)
    end)
    emoteHooked = true
    local okSig, signal = pcall(pdc.GetDataChangedSignal, pdc, "EquippedEmotes")
    if okSig and signal then
        emoteConn = signal:Connect(function()
            if alive and not applying then
                task.defer(applyEmotes)
            end
        end)
    end
    task.defer(applyEmotes)
else
    warn("Rivals Cosmetics: EmoteController.EquipEmote not found, emote equip is not hooked")
end

getgenv().RivalsEquipHandler = function(self, ...)
    if not alive or self ~= equipRemote then return false end
    local weapon, slot, name, extra = ...
    return slots[slot] and (name == nil or lib.Cosmetics[name]) and equip(weapon, slot, name, extra) or false
end

if not getgenv().RivalsNamecallOriginal then
    getgenv().RivalsNamecallOriginal = hookmetamethod(game, "__namecall", newcclosure(function(self, ...)
        local handler = getgenv().RivalsEquipHandler
        if handler and not checkcaller() and getnamecallmethod() == "FireServer" and handler(self, ...) then
            return
        end
        return getgenv().RivalsNamecallOriginal(self, ...)
    end))
end

getgenv().RivalsCosmeticsCleanup = function()
    alive = false
    getgenv().RivalsEquipHandler = nil
    replicated.Get = oldGet
    vmClass.Get = oldVmGet
    if emoteConn then
        emoteConn:Disconnect()
    end
    if emoteHooked then
        rawset(emoteController, "EquipEmote", oldEquipEmote)
    end
    for _, swap in pairs(swaps) do
        swap.class.new = swap.origNew
    end
    local cur = get("CosmeticInventory")
    if cur then
        for name in pairs(added) do
            cur[name] = nil
        end
    end
    getgenv().RivalsCosmeticsCleanup = nil
end
end
local SwiftnoobEnv = (getgenv and getgenv()) or _G
SwiftnoobEnv.SwiftnoobModules = SwiftnoobEnv.SwiftnoobModules or {}
local SwiftnoobSkin = { Active = false }
function SwiftnoobSkin.Start()
    if SwiftnoobEnv.RivalsCosmeticsCleanup then pcall(SwiftnoobEnv.RivalsCosmeticsCleanup) end
    local ok, err = pcall(SwiftnoobRunSkinChanger)
    SwiftnoobSkin.Active = ok and type(SwiftnoobEnv.RivalsCosmeticsCleanup) == "function"
    if not ok then warn("[Swiftnoob] Skin changer: " .. tostring(err)) end
    return SwiftnoobSkin.Active
end
function SwiftnoobSkin.Unload()
    if SwiftnoobEnv.RivalsCosmeticsCleanup then pcall(SwiftnoobEnv.RivalsCosmeticsCleanup) end
    SwiftnoobSkin.Active = false
end
SwiftnoobEnv.SwiftnoobModules.SkinChanger = SwiftnoobSkin
SwiftnoobSkin.Start()

]=]

local SOURCE_Automation = [=[
--[[
    Korax Automation tab (LinoriaLib) - built against the supplied ReplicatedStorage / StarterPlayer source.
    Every game API used below is annotated with the source file it came from.
    Items marked UNVERIFIED are not visible in client source and are gated / labeled in the UI.
]]

local Library = SwiftnoobBridge
local ThemeManager = SwiftnoobNoop
local SaveManager = SwiftnoobNoop

local Options = Library.Options
local Toggles = Library.Toggles

---------------------------------------------------------------------------
-- CONFIG (all tunables; build-dependent values noted with their origin)
---------------------------------------------------------------------------
local CONFIG = {
    TickRate = 0.25,
    QueueRetrySeconds = 10,             -- local throttle, JoinQueue return value unknown
    VoteRetrySeconds = 1.5,
    BanSpacingSeconds = 0.6,
    PickWeaponsRetrySeconds = 3,
    PickWeaponsMaxTries = 3,
    PickupRange = 60,                   -- studs, local choice
    PickupCooldown = 0.4,
    TripmineExplosionRadius = 12,       -- ItemLibrary SubspaceTripmines.ExplosionRadius
    TripmineDefaultHitboxDelay = 1,     -- ItemLibrary SubspaceTripmines.HitboxDelay (attribute overrides)
    TripmineRetrigger = 2,
    KatanaRange = 60,                   -- local choice
    KatanaConeDegrees = 25,             -- local choice
    -- Hacker heuristics (local choices, uncalibrated)
    HackerSpeedLimit = 16 * 2.6,        -- CONSTANTS.BASE_WALKSPEED (16) * margin
    HackerTeleportStuds = 60,
    HackerStrikesToFlag = 6,
    HackerSampleSeconds = 0.25,
    LoadoutFile = "korax_loadouts.json",
    FallbackLoadoutCount = 3,
    SlotNames = { "Primary", "Secondary", "Melee", "Utility" },     -- ItemLibrary.Classes order 1..4
    DefaultWeapons = { "Assault Rifle", "Handgun", "Fists", "Grenade" }, -- CONSTANTS.DEFAULT_WEAPONS
    DefaultMaps = { "Arena", "Backrooms", "Construction", "Docks" },     -- CONSTANTS.DEFAULT_MAPS
    GroupId = 3461453,                  -- CONSTANTS.GROUP_ID (re-read from CONSTANTS at runtime)
    -- PermissionsLibrary.Roles[*].DisplayName (ASSUMPTION: group role name equals DisplayName)
    StaffRoleNames = {
        "Administrator", "Director", "Lead Game Moderator", "Senior Game Moderator", "Game Moderator",
        "Junior Game Moderator", "Trial Game Moderator", "Lead Tester", "Tester", "Backup Tester",
        "Lead Community Moderator", "Community Moderator", "Fun Commands", "Freecam",
    },
}

---------------------------------------------------------------------------
-- Services / game modules (all lookups guarded)
---------------------------------------------------------------------------
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")
local HttpService = game:GetService("HttpService")
local Workspace = game:GetService("Workspace")
local LocalPlayer = Players.LocalPlayer

local function safeRequire(inst)
    if not inst then return nil end
    local ok, res = pcall(require, inst)
    if ok then return res end
    return nil
end

local function findPath(root, ...)
    local node = root
    local parts = { ... }
    for i = 1, #parts do
        if not node then return nil end
        node = node:FindFirstChild(parts[i])
    end
    return node
end

local PlayerScripts = LocalPlayer:WaitForChild("PlayerScripts")
local RS_Modules = ReplicatedStorage:WaitForChild("Modules")
local Remotes = ReplicatedStorage:WaitForChild("Remotes")

local CONSTANTS = safeRequire(RS_Modules:FindFirstChild("CONSTANTS"))
local DuelLibrary = safeRequire(RS_Modules:FindFirstChild("DuelLibrary"))
local ItemLibrary = safeRequire(RS_Modules:FindFirstChild("ItemLibrary"))
local PermissionsLibrary = safeRequire(RS_Modules:FindFirstChild("PermissionsLibrary"))

local function controller(name)
    local c = PlayerScripts:WaitForChild("Controllers", 10)
    return c and safeRequire(c:WaitForChild(name, 10)) or nil
end

local DuelController = controller("DuelController")
local FighterController = controller("FighterController")
local MatchmakingController = controller("MatchmakingController")
local MechanicsController = controller("MechanicsController")

local UIModules = findPath(PlayerScripts, "Modules", "UserInterface")
local QueueUI = safeRequire(UIModules and UIModules:FindFirstChild("Queue"))
local CountdownUI = safeRequire(UIModules and UIModules:FindFirstChild("MatchmakingCountdown"))
local PagesModule = safeRequire(UIModules and UIModules:FindFirstChild("Pages"))

if CONSTANTS then CONFIG.GroupId = CONSTANTS.GROUP_ID or CONFIG.GroupId end

local function remote(...)
    return findPath(Remotes, ...)
end

local function getDuel()
    if not DuelController then return nil end
    local ok, d = pcall(function() return DuelController:GetDuel(LocalPlayer) end)
    if ok then return d end
    return nil
end

local function duelGet(duel, key)
    if not duel then return nil end
    local ok, v = pcall(function() return duel:Get(key) end)
    if ok then return v end
    return nil
end

local function localFighter()
    if not FighterController then return nil end
    return FighterController.LocalFighter
end

local function fighterGet(f, key)
    if not f then return nil end
    local ok, v = pcall(function() return f:Get(key) end)
    if ok then return v end
    return nil
end

local function rootOf(fighter)
    local ok, r = pcall(function() return fighter.Entity and fighter.Entity.RootPart end)
    if ok and typeof(r) == "Instance" and r.Parent then return r end
    return nil
end

local function fighterAlive(f)
    local ok, r = pcall(function() return f:IsAlive() end)
    return ok and r == true
end

local function listFighters()
    local out = {}
    if not (FighterController and FighterController.Objects) then return out end
    for _, f in pairs(FighterController.Objects) do
        out[#out + 1] = f
    end
    return out
end

local function isFiniteVec(v)
    return v.X == v.X and v.Y == v.Y and v.Z == v.Z
        and math.abs(v.X) < 1e6 and math.abs(v.Y) < 1e6 and math.abs(v.Z) < 1e6
end

local function setToList(set)
    local l = {}
    if type(set) ~= "table" then return l end
    for k, v in pairs(set) do
        if v then l[#l + 1] = k end
    end
    table.sort(l)
    return l
end

---------------------------------------------------------------------------
-- Value lists derived from game libraries
---------------------------------------------------------------------------
local queueDisplayToName = {}
local queueDisplayList = {}
do
    local lib = DuelLibrary and DuelLibrary.MatchmakingQueues
    local order = DuelLibrary and DuelLibrary.MatchmakingQueueOrder
    local function add(name)
        local q = lib and lib[name]
        if q then
            local disp = q.DisplayName or q.Name or name
            if not queueDisplayToName[disp] then
                queueDisplayToName[disp] = name
                queueDisplayList[#queueDisplayList + 1] = disp
            end
        end
    end
    if type(order) == "table" then
        for _, v in ipairs(order) do
            if type(v) == "string" then add(v) elseif type(v) == "table" and v.Name then add(v.Name) end
        end
    end
    if #queueDisplayList == 0 and lib then
        local names = {}
        for n in pairs(lib) do names[#names + 1] = n end
        table.sort(names)
        for _, n in ipairs(names) do add(n) end
    end
    if #queueDisplayList == 0 then
        queueDisplayToName["1v1"] = "1v1"
        queueDisplayList[1] = "1v1"
    end
end

local mapList = {}
do
    local seen = {}
    local function add(n)
        if type(n) == "string" and not seen[n] then seen[n] = true; mapList[#mapList + 1] = n end
    end
    local order = DuelLibrary and DuelLibrary.MapOrder
    if type(order) == "table" then
        for _, v in ipairs(order) do
            if type(v) == "string" then add(v) elseif type(v) == "table" then add(v.Name) end
        end
    end
    if #mapList == 0 and DuelLibrary and type(DuelLibrary.Maps) == "table" then
        for k in pairs(DuelLibrary.Maps) do add(k) end
        table.sort(mapList)
    end
    if #mapList == 0 then
        for _, n in ipairs(CONFIG.DefaultMaps) do add(n) end
    end
end

local weaponsBySlot = { {}, {}, {}, {} }
local allWeapons = {}
do
    local items = ItemLibrary and ItemLibrary.Items
    local alpha = ItemLibrary and ItemLibrary.ItemsAlphabetized
    local names = {}
    if type(alpha) == "table" then
        for _, v in ipairs(alpha) do
            if type(v) == "string" then names[#names + 1] = v
            elseif type(v) == "table" and v.Name then names[#names + 1] = v.Name end
        end
    end
    if #names == 0 and type(items) == "table" then
        for k in pairs(items) do names[#names + 1] = k end
        table.sort(names)
    end
    for _, n in ipairs(names) do
        local info = items and items[n]
        if type(info) == "table" then
            local cls = info.Class
            for slot = 1, 4 do
                if cls == slot or cls == CONFIG.SlotNames[slot] then
                    weaponsBySlot[slot][#weaponsBySlot[slot] + 1] = n
                end
            end
            allWeapons[#allWeapons + 1] = n
        end
    end
    for slot = 1, 4 do
        if #weaponsBySlot[slot] == 0 then weaponsBySlot[slot] = { CONFIG.DefaultWeapons[slot] } end
    end
    if #allWeapons == 0 then allWeapons = { "---" } end
end

local function withNone(list)
    local out = { "---" }
    for _, v in ipairs(list) do out[#out + 1] = v end
    return out
end

---------------------------------------------------------------------------
-- Loadout storage (persisted via writefile/readfile when available)
-- loadouts[mapKey][priority] = { [1]=name,[2]=name,[3]=name,[4]=name }
---------------------------------------------------------------------------
local loadouts = {}
local function defaultSlots()
    local t = {}
    for i = 1, 4 do t[i] = CONFIG.DefaultWeapons[i] end
    return t
end

local function loadLoadouts()
    if not (isfile and readfile and isfile(CONFIG.LoadoutFile)) then return end
    local ok, data = pcall(function() return HttpService:JSONDecode(readfile(CONFIG.LoadoutFile)) end)
    if ok and type(data) == "table" then
        for mapKey, byPrio in pairs(data) do
            if type(byPrio) == "table" then
                loadouts[mapKey] = {}
                for prio, slots in pairs(byPrio) do
                    local p = tonumber(prio)
                    if p and type(slots) == "table" then
                        local s = {}
                        for i = 1, 4 do
                            local v = slots[i] or slots[tostring(i)]
                            s[i] = type(v) == "string" and v or CONFIG.DefaultWeapons[i]
                        end
                        loadouts[mapKey][p] = s
                    end
                end
            end
        end
    end
end

local function saveLoadouts()
    if not writefile then return end
    local out = {}
    for mapKey, byPrio in pairs(loadouts) do
        out[mapKey] = {}
        for p, slots in pairs(byPrio) do out[mapKey][tostring(p)] = slots end
    end
    pcall(function() writefile(CONFIG.LoadoutFile, HttpService:JSONEncode(out)) end)
end

local function getSlots(mapKey, prio, create)
    local m = loadouts[mapKey]
    if not m then
        if not create then return nil end
        m = {}
        loadouts[mapKey] = m
    end
    local s = m[prio]
    if not s and create then
        s = defaultSlots()
        m[prio] = s
    end
    return s
end

loadLoadouts()

---------------------------------------------------------------------------
-- Window / tabs
---------------------------------------------------------------------------
local Window = Library:CreateWindow({
    Title = 'Korax (UPDATING)',
    Center = true,
    AutoShow = true,
    TabPadding = 8,
    MenuFadeTime = 0.2,
})

local Tabs = {
    Automation = Window:AddTab('Automation'),
    ['UI Settings'] = Window:AddTab('UI Settings'),
}

local function box(name, side)
    if side == "Right" then return Tabs.Automation:AddRightGroupbox(name) end
    return Tabs.Automation:AddLeftGroupbox(name)
end

local gQueue = box('Auto Queue')
local gVote = box('Auto Map Vote')
local gBan = box('Auto Weapon Ban')
local gRespawn = box('Auto Respawn')
local gLoadout = box('Auto Loadout')
local gSlots = box('Loadout Slots', "Right")
local gPickup = box('Auto Pickup', "Right")
local gMines = box('Subspace Tripmines', "Right")
local gKatana = box('Anti Katana', "Right")
local gHacker = box('Hacker Detector', "Right")
local gMod = box('Moderator Detector', "Right")

---------------------------------------------------------------------------
-- UI definition
---------------------------------------------------------------------------
gQueue:AddToggle('AutoQueue', { Text = 'Enabled', Default = false,
    Tooltip = 'Joins the chosen matchmaking queue while you are not in a duel (hub servers only).' })
gQueue:AddDropdown('QueueName', { Values = queueDisplayList, Default = (queueDisplayToName["1v1"] and "1v1") or queueDisplayList[1],
    Text = 'Queue' })

gVote:AddToggle('AutoMapVote', { Text = 'Enabled', Default = false })
local voteValues = {}
for _, m in ipairs(mapList) do voteValues[#voteValues + 1] = m end
voteValues[#voteValues + 1] = "Random"
gVote:AddDropdown('VoteMaps', { Values = voteValues, Multi = true, Text = 'Maps to Vote For',
    Tooltip = 'Votes the first map in list order that is selected and not banned.' })

gBan:AddToggle('AutoWeaponBan', { Text = 'Enabled', Default = false })
gBan:AddDropdown('BanFirst', { Values = withNone(allWeapons), Default = 1, Text = 'First Ban Choices', Searchable = true })
gBan:AddDropdown('BanSecond', { Values = withNone(allWeapons), Default = 1, Text = 'Second Ban Choices', Searchable = true })

gRespawn:AddToggle('AutoRespawn', { Text = 'Enabled', Default = false })

local prioValues = {}
for i = 1, CONFIG.FallbackLoadoutCount do prioValues[#prioValues + 1] = tostring(i) end
local mapPickValues = { "Default" }
for _, m in ipairs(mapList) do mapPickValues[#mapPickValues + 1] = m end

gLoadout:AddToggle('AutoLoadout', { Text = 'Enabled', Default = false })
gLoadout:AddToggle('MapLoadouts', { Text = 'Use Map-Specific Loadouts', Default = false })
gLoadout:AddDropdown('LoadoutMap', { Values = mapPickValues, Default = 1, Text = 'Map' })
gLoadout:AddToggle('FallbackLoadouts', { Text = 'Use Fallback Loadouts', Default = false,
    Tooltip = 'If a weapon in loadout 1 cannot be used, the next loadout (2, 3) supplies that slot.' })
gLoadout:AddDropdown('LoadoutPriority', { Values = prioValues, Default = 1, Text = 'Loadout Priority (1 highest)' })

local slotKeys = { 'SlotPrimary', 'SlotSecondary', 'SlotMelee', 'SlotUtility' }
for i = 1, 4 do
    local list = weaponsBySlot[i]
    local def = 1
    for idx, n in ipairs(list) do if n == CONFIG.DefaultWeapons[i] then def = idx end end
    gSlots:AddDropdown(slotKeys[i], { Values = list, Default = def, Text = CONFIG.SlotNames[i], Searchable = true })
end

gPickup:AddToggle('AutoPickup', { Text = 'Enabled', Default = false,
    Tooltip = 'No pickup mechanic exists in the client source: fill in the name patterns below (use Scan).' })
gPickup:AddDropdown('PickupTypes', { Values = { 'Ammo', 'Health' }, Multi = true, Text = 'Pickup Types' })
Options.PickupTypes:SetValue({ Ammo = true, Health = true })
gPickup:AddInput('AmmoPattern', { Default = '', Text = 'Ammo name pattern(s)', Placeholder = 'comma separated, UNSET', Finished = true })
gPickup:AddInput('HealthPattern', { Default = '', Text = 'Health name pattern(s)', Placeholder = 'comma separated, UNSET', Finished = true })

gMines:AddToggle('MineAutoTrigger', { Text = 'Auto Trigger', Default = false,
    Tooltip = 'Triggers your armed tripmines when an enemy is inside the blast radius. Server trigger path UNVERIFIED.' })
gMines:AddToggle('MineTeamTrigger', { Text = 'Team Trigger', Default = false,
    Tooltip = 'Also triggers teammates\' tripmines.' })

gKatana:AddToggle('AntiKatana', { Text = 'Enabled', Default = false,
    Tooltip = 'Blocks your shots while an enemy Katana is deflecting toward you. Remote deflect detection UNVERIFIED.' })

gHacker:AddToggle('HackerDetector', { Text = 'Enabled', Default = false })
gHacker:AddToggle('HackerNotify', { Text = 'Notify', Default = true })

gMod:AddToggle('ModDetector', { Text = 'Enabled', Default = false })
gMod:AddDropdown('ModResponse', { Values = { 'Notify', 'Leave Duel', 'Leave Game' }, Default = 1, Text = 'Moderator Responses' })
gMod:AddDropdown('ModFriends', { Values = { '---' }, Text = 'Mod Friends', Multi = true,
    Tooltip = 'Players you mark as safe (not treated as moderators).' })

---------------------------------------------------------------------------
-- Auto Loadout: slot dropdown <-> stored loadouts
---------------------------------------------------------------------------
local suppressSlotEvents = false

local function currentMapKey()
    if Toggles.MapLoadouts.Value then return Options.LoadoutMap.Value or "Default" end
    return "Default"
end

local function currentPrio()
    return tonumber(Options.LoadoutPriority.Value) or 1
end

local function refreshSlotDropdowns()
    local s = getSlots(currentMapKey(), currentPrio(), false) or defaultSlots()
    suppressSlotEvents = true
    for i = 1, 4 do
        local ok = pcall(function() Options[slotKeys[i]]:SetValue(s[i]) end)
        if not ok then end
    end
    suppressSlotEvents = false
end

for i = 1, 4 do
    Options[slotKeys[i]]:OnChanged(function()
        if suppressSlotEvents then return end
        local s = getSlots(currentMapKey(), currentPrio(), true)
        s[i] = Options[slotKeys[i]].Value
        saveLoadouts()
    end)
end
Options.LoadoutMap:OnChanged(refreshSlotDropdowns)
Options.LoadoutPriority:OnChanged(refreshSlotDropdowns)
Toggles.MapLoadouts:OnChanged(refreshSlotDropdowns)
refreshSlotDropdowns()

---------------------------------------------------------------------------
-- Feature state / helpers
---------------------------------------------------------------------------
local connections = {}
local unloaded = false
local warned = {}
local function warnOnce(key, msg)
    if warned[key] then return end
    warned[key] = true
    Library:Notify(msg, 6)
end

local function now() return os.clock() end

-- Auto Queue ---------------------------------------------------------------
local lastQueueAt = -1e9
local function tickQueue()
    if not Toggles.AutoQueue.Value then return end
    if not MatchmakingController then warnOnce("mmc", "Auto Queue: MatchmakingController not found."); return end
    if CONSTANTS and CONSTANTS.QUEUES_ACTIVE == false then
        warnOnce("qa", "Auto Queue: queues are not active on this server (CONSTANTS.QUEUES_ACTIVE).")
        return
    end
    if getDuel() then return end
    local function vis(ui)
        if not ui then return false end
        local ok, v = pcall(function() return ui:IsVisible() end)
        return ok and v == true
    end
    if vis(QueueUI) or vis(CountdownUI) then return end
    if now() - lastQueueAt < CONFIG.QueueRetrySeconds then return end
    local name = queueDisplayToName[Options.QueueName.Value]
    if not name then return end
    lastQueueAt = now()
    task.spawn(function() pcall(function() MatchmakingController:QueueInto(name) end) end)
end

-- Voting (Auto Map Vote + Auto Weapon Ban) --------------------------------
local VoteRemote = remote("Duels", "Vote")
local voteState = { lastFire = -1e9, key = nil }
local banState = { sent = 0, names = {}, lastFire = -1e9 }

local function optionList(duel)
    local opts = duelGet(duel, "VoteOptions")
    if type(opts) ~= "table" then return nil end
    return opts
end

local function findOption(opts, name)
    for _, o in ipairs(opts) do
        if type(o) == "table" and o.Name == name then return o end
    end
    return nil
end

local function tickVote()
    local wantMap = Toggles.AutoMapVote.Value
    local wantBan = Toggles.AutoWeaponBan.Value
    if not (wantMap or wantBan) then return end
    if not VoteRemote then warnOnce("vr", "Voting: Remotes.Duels.Vote not found."); return end
    local duel = getDuel()
    if not duel then banState.sent = 0; banState.names = {}; return end
    local vtype = duelGet(duel, "VoteOptionsType")
    local opts = optionList(duel)
    if not (vtype and opts) or #opts == 0 then
        if vtype ~= "Weapons" then banState.sent = 0; banState.names = {} end
        return
    end

    if vtype == "Maps" and wantMap then
        local selected = Options.VoteMaps.Value
        local choice = nil
        for _, v in ipairs(voteValues) do
            if selected[v] then
                local o = findOption(opts, v)
                if o and not o.IsBanned then choice = v; break end
            end
        end
        if choice then
            local dueler = nil
            pcall(function() dueler = duel:GetDueler(LocalPlayer) end)
            local last = dueler and duelGet(dueler, "LastVote")
            if last ~= choice and now() - voteState.lastFire > CONFIG.VoteRetrySeconds then
                voteState.lastFire = now()
                VoteRemote:FireServer(choice)
            end
        end
    elseif vtype == "Weapons" and wantBan then
        local bannedCount = 0
        for _, o in ipairs(opts) do if type(o) == "table" and o.IsBanned then bannedCount = bannedCount + 1 end end
        if bannedCount == 0 and banState.sent > 0 and now() - banState.lastFire > 3 then
            banState.sent = 0; banState.names = {}
        end
        local maxBans = duelGet(duel, "MaxWeaponBansPerTeam")
        if type(maxBans) ~= "number" then maxBans = 1 end
        if banState.sent >= maxBans then return end
        if now() - banState.lastFire < CONFIG.BanSpacingSeconds then return end
        local order = { Options.BanFirst.Value, Options.BanSecond.Value }
        for _, name in ipairs(order) do
            if name and name ~= "---" and not banState.names[name] then
                local o = findOption(opts, name)
                if o and not o.IsBanned then
                    banState.names[name] = true
                    banState.sent = banState.sent + 1
                    banState.lastFire = now()
                    VoteRemote:FireServer(name)
                    return
                end
            end
        end
    end
end

-- Auto Respawn -------------------------------------------------------------
local lastRespawn = -1e9
local function tickRespawn()
    if not Toggles.AutoRespawn.Value then return end
    local duel = getDuel()
    local buttons = duel and duel.DuelInterface and duel.DuelInterface.Buttons
    if not buttons then return end
    if now() - lastRespawn < 0.5 then return end
    local ok, vis = pcall(function() return buttons:IsRespawnNowVisible() end)
    if ok and vis then
        lastRespawn = now()
        pcall(function() buttons:RespawnNowRequest() end)
    end
end

-- Auto Loadout -------------------------------------------------------------
local pickState = { active = false, tries = 0, lastTry = -1e9 }

local function weaponUsable(f, name)
    if not name or name == "---" then return false end
    local ok, can = pcall(function() return f:CanUseWeapon(name) end)
    if ok and can == false then return false end
    local pool = fighterGet(f, "WeaponPool")
    if type(pool) == "table" and fighterGet(f, "WeaponPoolFilterType") == "Blacklist" then
        if table.find(pool, name) then return false end
    end
    return true
end

local function buildPick(f)
    local mapKey = "Default"
    if Toggles.MapLoadouts.Value then
        local duel = getDuel()
        local map = duel and duel.Map and duel.Map.Name
        if map and loadouts[map] then mapKey = map end
    end
    local order = {}
    local maxPrio = Toggles.FallbackLoadouts.Value and CONFIG.FallbackLoadoutCount or 1
    for p = 1, maxPrio do
        local s = getSlots(mapKey, p, false)
        if s then order[#order + 1] = s end
    end
    if #order == 0 and mapKey ~= "Default" then
        local s = getSlots("Default", 1, false)
        if s then order[1] = s end
    end
    if #order == 0 then order[1] = defaultSlots() end
    local chosen = {}
    for slot = 1, 4 do
        local pick = nil
        for _, s in ipairs(order) do
            if weaponUsable(f, s[slot]) then pick = s[slot]; break end
        end
        if not pick and weaponUsable(f, CONFIG.DefaultWeapons[slot]) then pick = CONFIG.DefaultWeapons[slot] end
        chosen[slot] = pick
    end
    return chosen
end

local function tickLoadout()
    if not Toggles.AutoLoadout.Value then pickState.active = false; return end
    local f = localFighter()
    if not f then return end
    if fighterGet(f, "CanPickWeapons") ~= true then pickState.active = false; pickState.tries = 0; return end
    if pickState.tries >= CONFIG.PickWeaponsMaxTries then return end
    if now() - pickState.lastTry < CONFIG.PickWeaponsRetrySeconds then return end
    pickState.active = true
    pickState.tries = pickState.tries + 1
    pickState.lastTry = now()
    local chosen = buildPick(f)
    local duel = getDuel()
    local ahead = false
    pcall(function() ahead = duel and duel.LocalDueler and duel.LocalDueler:GetStaggeredSpawnsTurn() or false end)
    local r = nil
    if ahead then r = remote("Duels", "PickWeaponsAheadOfTime") else r = remote("Replication", "Fighter", "PickWeapons") end
    if not r then warnOnce("pw", "Auto Loadout: PickWeapons remote not found."); return end
    r:FireServer(chosen)
    pcall(function()
        local ps = PagesModule and PagesModule.PageSystem
        local cur = ps and ps.CurrentPage
        local nm = cur and (cur.Name or cur.PageName)
        if nm == "PickWeapons" or nm == "PickWeaponsList" then ps:CloseCurrentPage() end
    end)
end

-- Auto Pickup ---------------------------------------------------------------
local pickupCache = {}
local pickupScanned = false
local function splitPatterns(s)
    local out = {}
    for piece in string.gmatch(string.lower(s or ""), "[^,]+") do
        piece = string.gsub(piece, "^%s+", "")
        piece = string.gsub(piece, "%s+$", "")
        if piece ~= "" then out[#out + 1] = piece end
    end
    return out
end

local function matchesAny(name, pats)
    local l = string.lower(name)
    for _, p in ipairs(pats) do
        if string.find(l, p, 1, true) then return true end
    end
    return false
end

local pickupCooldownAt = 0
local function tickPickup()
    if not Toggles.AutoPickup.Value then return end
    local wants = Options.PickupTypes.Value
    local pats = {}
    if wants.Ammo then for _, p in ipairs(splitPatterns(Options.AmmoPattern.Value)) do pats[#pats + 1] = p end end
    if wants.Health then for _, p in ipairs(splitPatterns(Options.HealthPattern.Value)) do pats[#pats + 1] = p end end
    if #pats == 0 then
        warnOnce("pickup_unset", "Auto Pickup: name patterns are UNSET (the source has no pickup data). Use 'Scan pickups' then fill the patterns.")
        return
    end
    if not (fireproximityprompt or firetouchinterest) then
        warnOnce("pickup_exec", "Auto Pickup: executor lacks fireproximityprompt/firetouchinterest.")
        return
    end
    if now() < pickupCooldownAt then return end
    local f = localFighter()
    local myRoot = f and rootOf(f)
    if not (myRoot and fighterAlive(f)) then return end
    for _, inst in ipairs(Workspace:GetDescendants()) do
        if (inst:IsA("ProximityPrompt") or inst:IsA("TouchTransmitter")) then
            local holder = inst.Parent
            local target = holder
            if holder and holder:IsA("Attachment") then target = holder.Parent end
            local nameSrc = target and target.Parent and target.Parent:IsA("Model") and target.Parent.Name or (target and target.Name) or ""
            if target and (matchesAny(target.Name, pats) or matchesAny(nameSrc, pats)) then
                local part = target:IsA("BasePart") and target or (target:IsA("Model") and target.PrimaryPart)
                if part and (part.Position - myRoot.Position).Magnitude <= CONFIG.PickupRange then
                    if inst:IsA("ProximityPrompt") and fireproximityprompt then
                        pcall(fireproximityprompt, inst)
                    elseif inst:IsA("TouchTransmitter") and firetouchinterest then
                        pcall(function() firetouchinterest(myRoot, part, 0); firetouchinterest(myRoot, part, 1) end)
                    end
                    pickupCooldownAt = now() + CONFIG.PickupCooldown
                    return
                end
            end
        end
    end
end

local function scanPickups()
    local words = { "ammo", "health", "pickup", "medkit", "heal", "pack" }
    local found, lines = 0, {}
    for _, inst in ipairs(Workspace:GetDescendants()) do
        if inst:IsA("BasePart") or inst:IsA("Model") or inst:IsA("ProximityPrompt") then
            local l = string.lower(inst.Name)
            for _, w in ipairs(words) do
                if string.find(l, w, 1, true) then
                    found = found + 1
                    lines[#lines + 1] = inst.ClassName .. " | " .. inst:GetFullName()
                    break
                end
            end
        end
        if found >= 200 then break end
    end
    for i = 1, math.min(#lines, 40) do print("[Korax pickup scan] " .. lines[i]) end
    if setclipboard and #lines > 0 then pcall(setclipboard, table.concat(lines, "\n")) end
    Library:Notify(("Pickup scan: %d candidates (printed to console%s)"):format(found, setclipboard and ", copied to clipboard" or ""), 6)
end

gPickup:AddButton({ Text = 'Scan pickups (console)', Func = scanPickups })

-- Subspace Tripmines --------------------------------------------------------
local mineSeen = {}
local mineFired = {}
local function tickMines()
    if not (Toggles.MineAutoTrigger.Value or Toggles.MineTeamTrigger.Value) then return end
    if not firetouchinterest then warnOnce("ft", "Tripmines: executor lacks firetouchinterest."); return end
    local f = localFighter()
    local myRoot = f and rootOf(f)
    if not (myRoot and fighterAlive(f)) then return end
    local myTeam = fighterGet(f, "TeamID")
    local enemies = {}
    for _, other in ipairs(listFighters()) do
        if other ~= f and fighterAlive(other) and fighterGet(other, "TeamID") ~= myTeam then
            local r = rootOf(other)
            if r then enemies[#enemies + 1] = r end
        end
    end
    if #enemies == 0 then return end
    local t = now()
    for _, mine in ipairs(CollectionService:GetTagged("SubspaceTripmine")) do
        local hit = mine:FindFirstChild("Hitbox")
        if hit and hit:IsA("BasePart") then
            local first = mineSeen[mine]
            if not first then mineSeen[mine] = t; first = t end
            local delay = mine:GetAttribute("HitboxDelay") or CONFIG.TripmineDefaultHitboxDelay
            local owner = mine:GetAttribute("PlacedByUserID")
            local team = mine:GetAttribute("TeamID")
            local mine_ours = owner == LocalPlayer.UserId
            local mine_team = team ~= nil and team == myTeam and not mine_ours
            local allowed = (mine_ours and Toggles.MineAutoTrigger.Value) or (mine_team and Toggles.MineTeamTrigger.Value)
            if allowed and (t - first) >= delay and (t - (mineFired[mine] or -1e9)) >= CONFIG.TripmineRetrigger then
                for _, er in ipairs(enemies) do
                    if (er.Position - hit.Position).Magnitude <= CONFIG.TripmineExplosionRadius then
                        mineFired[mine] = t
                        pcall(function() firetouchinterest(myRoot, hit, 0); firetouchinterest(myRoot, hit, 1) end)
                        break
                    end
                end
            end
        end
    end
end

-- Anti Katana ---------------------------------------------------------------
-- UNVERIFIED: remote deflect state is read from item:Get("FOVOffset") (Katana.lua sets it while deflecting);
-- whether that replicates to other clients is not visible in client source.
local function equippedItemOf(fighter)
    local item = nil
    pcall(function() item = fighter.EquippedItem end)
    if item == nil then pcall(function() item = fighter:Get("EquippedItem") end) end
    return item
end

local function isDeflectingKatana(fighter)
    local item = equippedItemOf(fighter)
    if type(item) ~= "table" and typeof(item) ~= "table" then return false end
    local info = nil
    pcall(function() info = item.Info end)
    if not (type(info) == "table" and info.DeflectDuration) then return false end
    local fov = nil
    pcall(function() fov = item:Get("FOVOffset") end)
    return type(fov) == "number" and fov > 0
end

local function shouldBlockShot()
    local f = localFighter()
    local myRoot = f and rootOf(f)
    if not myRoot then return false end
    local myItem = equippedItemOf(f)
    local myInfo = nil
    pcall(function() myInfo = myItem and myItem.Info end)
    if type(myInfo) == "table" and myInfo.DeflectDuration then return false end -- we hold a Katana ourselves
    local cam = Workspace.CurrentCamera
    if not cam then return false end
    local look = cam.CFrame.LookVector
    local cosLimit = math.cos(math.rad(CONFIG.KatanaConeDegrees))
    local myTeam = fighterGet(f, "TeamID")
    for _, other in ipairs(listFighters()) do
        if other ~= f and fighterGet(other, "TeamID") ~= myTeam and fighterAlive(other) then
            local r = rootOf(other)
            if r and isDeflectingKatana(other) then
                local d = r.Position - cam.CFrame.Position
                local mag = d.Magnitude
                if mag > 0 and mag <= CONFIG.KatanaRange and d.Unit:Dot(look) >= cosLimit then
                    return true
                end
            end
        end
    end
    return false
end

local originalInput = nil
if MechanicsController and type(MechanicsController.EquippedItemInput) == "function" then
    originalInput = MechanicsController.EquippedItemInput
    MechanicsController.EquippedItemInput = function(self, ...)
        if Toggles.AntiKatana and Toggles.AntiKatana.Value then
            local a = ...
            local isStart = (a == "StartShooting")
            if type(a) == "table" then
                for _, v in pairs(a) do if v == "StartShooting" then isStart = true end end
            end
            if isStart then
                local ok, block = pcall(shouldBlockShot)
                if ok and block then return end
            end
        end
        return originalInput(self, ...)
    end
else
    Toggles.AntiKatana:SetValue(false)
    warnOnce("ak", "Anti Katana: MechanicsController.EquippedItemInput not found; feature disabled.")
end

-- Hacker Detector -----------------------------------------------------------
local hackerTrack = {}
local hackerFlagged = {}
local lastHackerSample = 0
local function flagHacker(player, reason)
    local id = player.UserId
    if hackerFlagged[id] then return end
    hackerFlagged[id] = true
    if Toggles.HackerNotify.Value then
        Library:Notify(("Possible hacker: %s (%s)"):format(player.Name, reason), 8)
    end
end

local function tickHacker()
    if not Toggles.HackerDetector.Value then return end
    local t = now()
    local dt = t - lastHackerSample
    if dt < CONFIG.HackerSampleSeconds then return end
    lastHackerSample = t
    local me = localFighter()
    for _, f in ipairs(listFighters()) do
        if f ~= me and f.Player and f.Player ~= LocalPlayer then
            local id = f.Player.UserId
            local r = rootOf(f)
            local alive = fighterAlive(f)
            local tr = hackerTrack[id]
            if not (r and alive) then
                hackerTrack[id] = nil
            else
                local pos = r.Position
                if isFiniteVec(pos) then
                    if tr and tr.root == r and (t - tr.t) < 1 then
                        local delta = pos - tr.pos
                        local horiz = Vector3.new(delta.X, 0, delta.Z).Magnitude
                        local speed = horiz / math.max(t - tr.t, 1e-3)
                        if horiz >= CONFIG.HackerTeleportStuds then
                            tr.strikes = tr.strikes + 3
                        elseif speed > CONFIG.HackerSpeedLimit then
                            tr.strikes = tr.strikes + 1
                        elseif tr.strikes > 0 then
                            tr.strikes = tr.strikes - 0.25
                        end
                        if tr.strikes >= CONFIG.HackerStrikesToFlag then flagHacker(f.Player, "speed/teleport") end
                    else
                        tr = { strikes = 0 }
                        hackerTrack[id] = tr
                    end
                    tr.root = r; tr.pos = pos; tr.t = t
                end
            end
            if fighterGet(f, "CheaterMode") == true then flagHacker(f.Player, "CheaterMode flag") end
        end
    end
end

-- Moderator Detector --------------------------------------------------------
local staffSet = {}
for _, n in ipairs(CONFIG.StaffRoleNames) do staffSet[string.lower(n)] = true end
if PermissionsLibrary and type(PermissionsLibrary.Roles) == "table" then
    for _, role in pairs(PermissionsLibrary.Roles) do
        if type(role) == "table" and role.DisplayName and role.GroupRoleID then
            staffSet[string.lower(role.DisplayName)] = true
        end
    end
end

local modChecked = {}
local modFound = {}
local function refreshModFriendValues()
    local vals = { "---" }
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LocalPlayer then vals[#vals + 1] = p.Name end
    end
    pcall(function() Options.ModFriends:SetValues(vals) end)
end

local function respondToMod(player)
    local mode = Options.ModResponse.Value
    Library:Notify(("Moderator detected: %s"):format(player.Name), 10)
    if mode == "Leave Duel" then
        local r = remote("Duels", "LeaveDuel")
        if r then r:FireServer() end
    elseif mode == "Leave Game" then
        LocalPlayer:Kick("Moderator detected: " .. player.Name)
    end
end

local function checkPlayerForMod(p)
    if p == LocalPlayer or modChecked[p] then return end
    modChecked[p] = true
    task.spawn(function()
        local ok, role = pcall(function() return p:GetRoleInGroup(CONFIG.GroupId) end)
        if ok and type(role) == "string" and staffSet[string.lower(role)] then
            modFound[p] = role
            if Toggles.ModDetector.Value and not Options.ModFriends.Value[p.Name] then respondToMod(p) end
        end
    end)
end

local function tickMods()
    if not Toggles.ModDetector.Value then return end
    for _, p in ipairs(Players:GetPlayers()) do
        checkPlayerForMod(p)
    end
end

Toggles.ModDetector:OnChanged(function()
    if Toggles.ModDetector.Value then
        for p, role in pairs(modFound) do
            if p.Parent and not Options.ModFriends.Value[p.Name] then respondToMod(p) end
        end
    end
end)

connections[#connections + 1] = Players.PlayerAdded:Connect(function(p)
    refreshModFriendValues()
    checkPlayerForMod(p)
end)
connections[#connections + 1] = Players.PlayerRemoving:Connect(function(p)
    modChecked[p] = nil; modFound[p] = nil
    if p.UserId then hackerTrack[p.UserId] = nil end
    task.defer(refreshModFriendValues)
end)
refreshModFriendValues()

---------------------------------------------------------------------------
-- Scheduler
---------------------------------------------------------------------------
local function guarded(fn, name)
    return function()
        local ok, err = pcall(fn)
        if not ok then warnOnce("err_" .. name, ("Korax %s error: %s"):format(name, tostring(err))) end
    end
end

local jobs = {
    guarded(tickQueue, "queue"),
    guarded(tickVote, "vote"),
    guarded(tickRespawn, "respawn"),
    guarded(tickLoadout, "loadout"),
    guarded(tickPickup, "pickup"),
    guarded(tickMines, "mines"),
    guarded(tickHacker, "hacker"),
    guarded(tickMods, "mods"),
}

task.spawn(function()
    while not unloaded do
        for _, job in ipairs(jobs) do job() end
        task.wait(CONFIG.TickRate)
    end
end)

---------------------------------------------------------------------------
-- Unload / UI Settings
---------------------------------------------------------------------------
Library:OnUnload(function()
    unloaded = true
    for _, c in ipairs(connections) do pcall(function() c:Disconnect() end) end
    if MechanicsController and originalInput then MechanicsController.EquippedItemInput = originalInput end
    saveLoadouts()
end)

local MenuGroup = Tabs['UI Settings']:AddLeftGroupbox('Menu')
MenuGroup:AddButton('Unload', function() Library:Unload() end)
MenuGroup:AddLabel('Menu bind'):AddKeyPicker('MenuKeybind', { Default = 'RightShift', NoUI = true, Text = 'Menu keybind' })
Library.ToggleKeybind = Options.MenuKeybind

ThemeManager:SetLibrary(Library)
SaveManager:SetLibrary(Library)
SaveManager:IgnoreThemeSettings()
SaveManager:SetIgnoreIndexes({ 'MenuKeybind' })
ThemeManager:SetFolder('Korax')
SaveManager:SetFolder('Korax/automation')
SaveManager:BuildConfigSection(Tabs['UI Settings'])
ThemeManager:ApplyToTab(Tabs['UI Settings'])
SaveManager:LoadAutoloadConfig()

-- Startup toast is owned by the Swiftnoob loader.

]=]

local SOURCE_Visuals = [=[
if ESP and ESP.Unload then
    ESP.Unload()
end

if not LPH_OBFUSCATED then
    LPH_NO_VIRTUALIZE = function(Func) return Func end
end

local game = game
local GetService = game.GetService
local Service = function(Name)
    return cloneref(GetService(game, Name))
end

local Players = Service("Players")
local RunService = Service("RunService")
local HttpService = Service("HttpService")
local Workspace = Service("Workspace")

local Instance_new = Instance.new
local Color3_fromRGB, Color3_new, Color3_fromHSV, Color3_fromHex = Color3.fromRGB, Color3.new, Color3.fromHSV, Color3.fromHex
local table_clear, table_insert, table_remove, table_unpack, table_find, table_sort, table_concat = table.clear, table.insert, table.remove, table.unpack, table.find, table.sort, table.concat
local string_find, string_match, string_format, string_gsub, string_lower, string_upper, string_sub = string.find, string.match, string.format, string.gsub, string.lower, string.upper, string.sub
local task_wait, task_spawn, task_delay, task_defer = task.wait, task.spawn, task.delay, task.defer
local coroutine_wrap, coroutine_close, coroutine_create, coroutine_resume = coroutine.wrap, coroutine.close, coroutine.create, coroutine.resume
local os_clock, os_date = os.clock, os.date
local Vector2_new, Vector3_new, Vector3_one, Vector3_zero = Vector2.new, Vector3.new, Vector3.one, Vector3.zero
local UDim2_new, UDim2_fromScale, UDim2_fromOffset, UDim_new = UDim2.new, UDim2.fromScale, UDim2.fromOffset, UDim.new
local CFrame_Angles, CFrame_new = CFrame.Angles, CFrame.new
local math_clamp, math_round, math_floor, math_huge, math_sin, math_cos, math_pi, math_min, math_deg, math_max, math_random = math.clamp, math.round, math.floor, math.huge, math.sin, math.cos, math.pi, math.min, math.deg, math.max, math.random
local Drawing_new, Rect_new, Font_new, ColorSequence_new, ColorSequenceKeypoint_new, TweenInfo_new, NumberSequence_new, NumberSequenceKeypoint_new = Drawing.new, Rect.new, Font.new, ColorSequence.new, ColorSequenceKeypoint.new, TweenInfo.new, NumberSequence.new, NumberSequenceKeypoint.new
local FindFirstChild, GetChildren, GetDescendants, WaitForChild, FindFirstChildWhichIsA, IsA = game.FindFirstChild, game.GetChildren, game.GetDescendants, game.WaitForChild, game.FindFirstChildWhichIsA, game.IsA

getgenv().ESP = {
    Settings = {
        Players = {
            Enabled = true,
            LocalPlayer = true,
            ShowTeammates = false,
            TeamCheck = nil, -- optional function(Player) -> boolean; nil = Roblox Teams (Client.Team == Player.Team)
            VisibleCheck = true,
            UseStateColors = true,
            StateColors = {
                Visible = Color3_fromRGB(85, 255, 127),
                Hidden = Color3_fromRGB(255, 0, 0),
                Teammate = Color3_fromRGB(0, 122, 255),
            },

            Skeleton = {
                Enabled = false,
                Thickness = 1,
                Color = Color3_fromRGB(255, 255, 255),
            },

            LookDirection = {
                Enabled = false,
                Length = 6,
                Thickness = 1,
                Color = Color3_fromRGB(255, 255, 255),
            },

            Font = "Tahoma",
            FontSize = 12,
            FontType = "lowercase", -- uppercase, lowercase, none

            MaxDistance = math.huge,
            RefreshRate = 60,

            BoundingBox = {
                Enabled = true,
                DynamicBox = true, -- may drop fps
                IncludeAccessories = false,
                Type = "2D", -- 2D, Corner
                
                Rotation = 90,
                Color = {Color3_fromRGB(216, 126, 157), Color3_fromRGB(216, 126, 157)},
                Transparency = {0, 0},

                Glow = {
                    Enabled = false,
                    Rotation = 90,
                    Color = {Color3_fromRGB(216, 126, 157), Color3_fromRGB(216, 126, 157)},
                    Transparency = {0.75, 0.75},
                },

                Fill = {
                    Enabled = true,
                    Rotation = 90,
                    Color = {Color3_fromRGB(216, 126, 157), Color3_fromRGB(216, 126, 157)},
                    Transparency = {1, 0.5},
                },
            },

            Bars = {
                HealthBar = {
                    Enabled = true,
                    Position = "Left",
                    Color = {Color3_fromRGB(131, 245, 78), Color3_fromRGB(255, 255, 0), Color3_fromRGB(252, 71, 77)},

                    Type = function(Player, CharacterObjects)
                        if not IsA(Player, "Player") then return end

                        local Humanoid = CharacterObjects.Humanoid
                        if not Humanoid then return end

                        return Humanoid.Health / Humanoid.MaxHealth -- what value the bar follows
                    end,

                    Text = {
                        Enabled = true,
                        FollowBar = true,
                        Ending = "",
                        Position = "Left", -- // will ignore if FollowBar is true
                        Color = Color3_fromRGB(255, 255, 255),
                        Transparency = 0,

                        Type = function(Player, CharacterObjects)
                            if not IsA(Player, "Player") then return end

                            local Humanoid = CharacterObjects.Humanoid
                            if not Humanoid then return end

                            return Humanoid.Health, Humanoid.Health ~= Humanoid.MaxHealth -- Value the text follows, Value the text turns visible if follow bar is on
                        end,
                    },
                },

                ArmorBar = {
                    Enabled = true,
                    Position = "Bottom",
                    Color = {Color3_fromRGB(52, 131, 235), Color3_fromRGB(52, 131, 235), Color3_fromRGB(52, 131, 235)},

                    Type = function(Player, CharacterObjects)
                        if not IsA(Player, "Player") then return end

                        local Humanoid = CharacterObjects.Humanoid
                            if not Humanoid then return end

                        return Humanoid.Health / Humanoid.MaxHealth -- what value the bar follows
                    end,

                    Text = {
                        Enabled = true,
                        FollowBar = true,
                        Ending = "%",
                        Position = "Left", -- // will ignore if FollowBar is true
                        Color = Color3_fromRGB(255, 255, 255),
                        Transparency = 0,

                        Type = function(Player, CharacterObjects)
                            if not IsA(Player, "Player") then return end

                            local Humanoid = CharacterObjects.Humanoid
                            if not Humanoid then return end

                            return Humanoid.Health, Humanoid.Health ~= Humanoid.MaxHealth -- value the text follows, value the text turns visible if follow bar is on
                        end,
                    },
                },
            },

            Chams = {
                Enabled = true,
                DepthMode = Enum.HighlightDepthMode.AlwaysOnTop,
                Method = "Highlight", -- Highlight, Outline, Fill
                Fill = {Color3_fromRGB(216, 126, 157), 0.5},
                Outline = {Color3_fromRGB(0, 0, 0), 0.5},
            },

            Name = {
                Enabled = true,
                UseDisplay = true,
                Position = "Top",
                Color = Color3_fromRGB(255, 255, 255),
                Transparency = 0,
            },

            Distance = {
                Enabled = true,
                Ending = "st",
                Position = "Bottom",
                Color = Color3_fromRGB(255, 255, 255),
                Transparency = 0,
            },

            Weapon = {
                Enabled = true,
                Position = "Bottom",
                Color = Color3_fromRGB(255, 255, 255),
                Transparency = 0,
            },

            Flags = {
                Enabled = true,
                Position = "Right",
                Color = Color3_fromRGB(255, 255, 255),
                Transparency = 0,

                Type = function(Player, CharacterObjects)
                    local Flags = {}

                    if not IsA(Player, "Player") then return Flags end

                    local Humanoid = CharacterObjects.Humanoid
                    if not Humanoid then return end

                    if Humanoid.MoveDirection.Magnitude > 0 then
                        table_insert(Flags, "moving")
                    end

                    if Humanoid.Jump then
                        table_insert(Flags, "jumping")
                    end

                    return Flags -- return a table for it to work
                end
            },
        },
    },

    Connections = {},
    Errors = {},
    Drawings = {},
    Objects = {},
    Targets = {},
    Folder = "ESP",
    Font = nil,
    Holder = nil,
}

do -- menu-driven defaults: everything starts off, the UI turns features on
    local P = ESP.Settings.Players
    P.Enabled = false
    P.LocalPlayer = false
    P.MaxDistance = 500
    P.FontSize = 13
    P.BoundingBox.Enabled = false
    P.Bars.HealthBar.Enabled = false
    P.Bars.HealthBar.Text.Enabled = false
    P.Bars.ArmorBar.Enabled = false
    P.Bars.ArmorBar.Text.Enabled = false
    P.Chams.Enabled = false
    P.Name.Enabled = false
    P.Distance.Enabled = false
    P.Weapon.Enabled = false
    P.Flags.Enabled = false
end

local Client = Players.LocalPlayer
local Camera = FindFirstChildWhichIsA(Workspace, "Camera")
local Viewport = Camera.ViewportSize
local ConnectionsTable = ESP.Connections
local ObjectsTable = ESP.Objects
local DrawingsTable = ESP.Drawings
local FolderLocation = ESP.Folder
local ESPErrors = ESP.Errors
local ESPSettings = ESP.Settings
local WorldToViewportPoint = Camera.WorldToViewportPoint
local ExecutorName = getexecutorname()

local function P(p)
    return p:gsub("\\", "/")
end

-- Built-in font mapping; avoid creating ESP/Fonts or downloading TTF assets.
if not getgenv().Fonts then
    getgenv().Fonts = { Loaded = {} }
end
Fonts.Loaded = {
    Tahoma = Font_new(Enum.Font.Arial, Enum.FontWeight.Regular),
    Minecraftia = Font_new(Enum.Font.Code, Enum.FontWeight.Regular),
    Silkscreen = Font_new(Enum.Font.Arcade, Enum.FontWeight.Regular),
}


local Utility = {}; do
    function Utility.AddConnection(Signal, Function)
        local Connection = Signal:Connect(function(...)
            local Args = {...}
            
            local Success, Message = pcall(function() coroutine_wrap(Function)(table_unpack(Args)) end)
            
            if not Success and not ESPErrors[Message] then
                local ErrorMessage = string_format("[ERROR] | An error has occured:\n%s", Message)

                warn(ErrorMessage)
                
                ESPErrors[Message] = Message
                
                if ConnectionsTable[Connection] then
                    ConnectionsTable[Connection] = nil
                end
                
                return Connection and Connection:Disconnect()
            end
        end)
        
        if Connection and ConnectionsTable then
            table_insert(ConnectionsTable, Connection)
        end
        
        return Connection
    end

    function Utility.CreateObject(Type, Properties, Hidden)
        local Hidden = Hidden or false
        local Object = Instance_new(Type)

        for Index, Value in Properties do
            Object[Index] = Value
        end

        table_insert(ObjectsTable, Object)

        return Object
    end

    function Utility.CalculateBox(ESPSettings, Target, RootPart, Parts)
        local MinX, MinY, MaxX, MaxY = 9000, 9000, -9000, -9000
        local BoxWidth, BoxHeight = 0, 0
        local Position, OnScreen = WorldToViewportPoint(Camera, RootPart.Position)

        if ESPSettings.BoundingBox.DynamicBox then
            for _, Part in Parts do
                if IsA(Part, "BasePart") and Part.Name ~= "HumanoidRootPart" and Part.Transparency ~= 1 then
                    local PartCFrame = Part.CFrame
                    local PartSize = Part.Size
                    local Corners = {
                        PartCFrame * Vector3_new(PartSize.X / 2, PartSize.Y / 2, PartSize.Z / 2),
                        PartCFrame * Vector3_new(-PartSize.X / 2, PartSize.Y / 2, PartSize.Z / 2),
                        PartCFrame * Vector3_new(PartSize.X / 2, -PartSize.Y / 2, PartSize.Z / 2),
                        PartCFrame * Vector3_new(-PartSize.X / 2, -PartSize.Y / 2, PartSize.Z / 2),
                        PartCFrame * Vector3_new(PartSize.X / 2, PartSize.Y / 2, -PartSize.Z / 2),
                        PartCFrame * Vector3_new(-PartSize.X / 2, PartSize.Y / 2, -PartSize.Z / 2),
                        PartCFrame * Vector3_new(PartSize.X / 2, -PartSize.Y / 2, -PartSize.Z / 2),
                        PartCFrame * Vector3_new(-PartSize.X / 2, -PartSize.Y / 2, -PartSize.Z / 2),
                    }

                    for _, Corner in Corners do
                        local ScreenPosition, OnScreen = WorldToViewportPoint(Camera, Corner)

                        MinX = math_min(MinX, ScreenPosition.X)
                        MinY = math_min(MinY, ScreenPosition.Y)
                        MaxX = math_max(MaxX, ScreenPosition.X)
                        MaxY = math_max(MaxY, ScreenPosition.Y)
                    end
                end
            end
            
            BoxWidth, BoxHeight = MaxX - MinX, MaxY - MinY
        else
            local Scale = (RootPart.Size.Y * Camera.ViewportSize.Y) / (Position.Z * 2)

            BoxWidth, BoxHeight = 3 * Scale, 4.5 * Scale
            MinX, MinY = Position.X - (BoxWidth / 2), Position.Y - (BoxHeight / 2)
        end

        return BoxWidth, BoxHeight, MinX, MinY, OnScreen
    end

    function Utility.GetFontType(ESPSettings, Text)
        local FontType = string_lower(ESPSettings.FontType)

        if FontType == "uppercase" then
            return string_upper(Text)
        elseif FontType == "lowercase" then
            return string_lower(Text)
        else
            return Text
        end
    end
end

local Visibility = {}; do
    local Params = RaycastParams.new()
    Params.FilterType = Enum.RaycastFilterType.Exclude
    Params.IgnoreWater = true
    Params.RespectCanCollide = true

    function Visibility.Check(Character, RootPart)
        local Origin = Camera.CFrame.Position
        local Part = FindFirstChild(Character, "Head") or RootPart
        Params.FilterDescendantsInstances = {Client.Character, Character, Camera}
        return Workspace:Raycast(Origin, Part.Position - Origin, Params) == nil
    end
end

local R15Joints = {
    {"Head", "UpperTorso"}, {"UpperTorso", "LowerTorso"},
    {"UpperTorso", "LeftUpperArm"}, {"LeftUpperArm", "LeftLowerArm"}, {"LeftLowerArm", "LeftHand"},
    {"UpperTorso", "RightUpperArm"}, {"RightUpperArm", "RightLowerArm"}, {"RightLowerArm", "RightHand"},
    {"LowerTorso", "LeftUpperLeg"}, {"LeftUpperLeg", "LeftLowerLeg"}, {"LeftLowerLeg", "LeftFoot"},
    {"LowerTorso", "RightUpperLeg"}, {"RightUpperLeg", "RightLowerLeg"}, {"RightLowerLeg", "RightFoot"},
}

local R6Joints = {
    {"Head", "Torso"}, {"Torso", "Left Arm"}, {"Torso", "Right Arm"}, {"Torso", "Left Leg"}, {"Torso", "Right Leg"},
}

local function NewLine()
    local Line = Drawing_new("Line")
    Line.Visible = false
    Line.Thickness = 1
    Line.Transparency = 1
    table_insert(ESP.Drawings, Line)
    return Line
end

local PlayerHelper = {}; do
    function PlayerHelper.GetCharacter(Player)
        if not Player then return nil end
        
        local Character = Player.Character

        --[[
            if CurrentGame == "Phantom Forces" then
                Character = ...
            elseif CurrentGame == "Bad Business" then
                Character = ...
            end
        ]]

        return Character
    end

    function PlayerHelper.GetChildren(Character)
        if not Character then return {} end
        
        local Children = Character:GetChildren()

        return Children
    end

    function PlayerHelper.GetDescendants(Character)
        if not Character then return {} end
        
        local Descendants = Character:GetDescendants()

        return Descendants
    end

    function PlayerHelper.GetTool(Player)
        if not Player then return nil end
        
        --[[
            return nil to use the default way (connections)

            if CurrentGame == "Phantom Forces" then
                return ...
            elseif CurrentGame == "Bad Business" then
                return ...
            end 
        ]]

        return nil
    end
end

do -- Functions
    local TextAlignments = {
        ["Left"] = "Right",
        ["Right"] = "Left",
        ["Top"] = "Center",
        ["Bottom"] = "Center",
    }

    local Layout = {
        {UDim2_new(0, -1, 0, -1), UDim2_new(0.3, 0, 0, 1), Vector2_new(0, 0), 0},
        {UDim2_new(0, -1, 0, -1), UDim2_new(0, 1, 0.3, 0), Vector2_new(0, 0), 180},

        {UDim2_new(1, 1, 0, -1), UDim2_new(0.3, 0, 0, 1), Vector2_new(1, 0), 0},
        {UDim2_new(1, 1, 0, -1), UDim2_new(0, 1, 0.3, 0), Vector2_new(1, 0), 180},

        {UDim2_new(0, -1, 1, 1), UDim2_new(0.3, 0, 0, 1), Vector2_new(0, 1), 0},
        {UDim2_new(0, -1, 1, 1), UDim2_new(0, 1, 0.3, 0), Vector2_new(0, 1), -180},

        {UDim2_new(1, 1, 1, 1), UDim2_new(0.3, 0, 0, 1), Vector2_new(1, 1), 0},
        {UDim2_new(1, 1, 1, 1), UDim2_new(0, 1, 0.3, 0), Vector2_new(1, 1), -180},
    }

    ESP.Holder = Utility.CreateObject("ScreenGui", {
		Name = "\n",
		ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets,
		ZIndexBehavior = Enum.ZIndexBehavior.Global,
		ResetOnSpawn = false,
		DisplayOrder = 10000,
		IgnoreGuiInset = true,
		Parent = gethui()
	})

    function ESP.AddTarget(Target, Type)
        if Target == nil then return end
        if not ESP.Targets[Type] then ESP.Targets[Type] = {} end
        if ESP.Targets[Type][Target] then return end

        local TargetInfo = {
            Objects = {},
            CharacterObjects = {},
            CharacterConnection = nil,
            ToolConnection = {Added = nil, Removed = nil},
            CurrentTool = "none",
            LastTick = os_clock()
        }

        local IsPlayer = IsA(Target, "Player")
        local IsBasePart = IsA(Target, "BasePart")
        local Objects = TargetInfo.Objects
        local LastTick = TargetInfo.LastTick
        local ToolConnection = TargetInfo.ToolConnection
        local CharacterObjects = TargetInfo.CharacterObjects
        local ESPSettings = ESPSettings[Type]
        local ESPFont = Fonts.Loaded[ESPSettings.Font]
        local ESPFontSize = ESPSettings.FontSize
        local ESPHolder = ESP.Holder

        CharacterObjects.Character = if IsPlayer then (PlayerHelper.GetCharacter(Target)) else Target
        CharacterObjects.Children = PlayerHelper.GetChildren(CharacterObjects.Character)
        CharacterObjects.Descendants = PlayerHelper.GetDescendants(CharacterObjects.Character)

        if IsPlayer and CharacterObjects.Character then
            CharacterObjects.HumanoidRootPart = CharacterObjects.Character:FindFirstChild("HumanoidRootPart")
            CharacterObjects.Humanoid = CharacterObjects.Character:FindFirstChildWhichIsA("Humanoid")
        end

        local SkeletonLines, LookLine = {}, nil

        local function HideExtras()
            for _, Line in SkeletonLines do
                Line.Visible = false
            end

            if LookLine then
                LookLine.Visible = false
            end
        end

        do -- Functions
            function TargetInfo.Init()
                if #Objects > 0 then return end

                if IsPlayer then
                    TargetInfo.CharacterConnection = Utility.AddConnection(Target.CharacterAdded, function(Character)
                        CharacterObjects.Character = Character
                        CharacterObjects.HumanoidRootPart = WaitForChild(Character, "HumanoidRootPart", 10)
                        CharacterObjects.Humanoid = WaitForChild(Character, "Humanoid", 10)
                        CharacterObjects.Children = PlayerHelper.GetChildren(Character)
                        CharacterObjects.Descendants = PlayerHelper.GetDescendants(Character)

                        local Highlight = Objects["Highlight"]; do
                            Highlight.Adornee = CharacterObjects.Character
                        end
                    end)

                    if CharacterObjects.Character then
                        ToolConnection.Added = Utility.AddConnection(CharacterObjects.Character.ChildAdded, function(Child)
                            if IsA(Child, "Tool") then 
                                TargetInfo.CurrentTool = Child.Name
                            end 
                        end)
                        
                        ToolConnection.Removed = Utility.AddConnection(CharacterObjects.Character.ChildRemoved, function(Child)
                            if IsA(Child, "Tool") then 
                                TargetInfo.CurrentTool = "none"
                            end 
                        end)
                    end
                end

                Objects["Highlight"] = Utility.CreateObject("Highlight", {Parent = CharacterObjects.Character, Adornee = CharacterObjects.Character})
                Objects["TargetHolder"] = Utility.CreateObject("Frame", {Parent = ESPHolder, Visible = true, BackgroundTransparency = 1, Position = UDim2_new(0, 0, 0, 0), BorderColor3 = Color3_fromRGB(0, 0, 0), Size = UDim2_new(0, 0, 0, 0), BorderSizePixel = 0, BackgroundColor3 = Color3_fromRGB(255, 255, 255)})
                Objects["TopHolder"] = Utility.CreateObject("Frame", {Parent = Objects["TargetHolder"], AutomaticSize = Enum.AutomaticSize.Y, Visible = true, BackgroundTransparency = 1, AnchorPoint = Vector2_new(0, 1), Position = UDim2_new(0, -2, 0, -5), BorderColor3 = Color3_fromRGB(0, 0, 0), Size = UDim2_new(1, 4, 0, 0), BorderSizePixel = 0, BackgroundColor3 = Color3_fromRGB(255, 255, 255)})
                Objects["BottomHolder"] = Utility.CreateObject("Frame", {Parent = Objects["TargetHolder"], AutomaticSize = Enum.AutomaticSize.Y, Visible = true, BackgroundTransparency = 1, Position = UDim2_new(0, -2, 1, 3), BorderColor3 = Color3_fromRGB(0, 0, 0), Size = UDim2_new(1, 4, 0, 0), BorderSizePixel = 0, BackgroundColor3 = Color3_fromRGB(255, 255, 255)})
                Objects["LeftHolder"] = Utility.CreateObject("Frame", {Parent = Objects["TargetHolder"], AutomaticSize = Enum.AutomaticSize.X, Visible = true, BackgroundTransparency = 1, AnchorPoint = Vector2_new(1, 0), Position = UDim2_new(0, -4, 0, -2), BorderColor3 = Color3_fromRGB(0, 0, 0), Size = UDim2_new(0, 0, 1, 4), BorderSizePixel = 0, BackgroundColor3 = Color3_fromRGB(255, 255, 255)})
                Objects["RightHolder"] = Utility.CreateObject("Frame", {Parent = Objects["TargetHolder"], AutomaticSize = Enum.AutomaticSize.X, Visible = true, BackgroundTransparency = 1, Position = UDim2_new(1, 8, 0, -2), BorderColor3 = Color3_fromRGB(0, 0, 0), Size = UDim2_new(0, 0, 1, 4), BorderSizePixel = 0, BackgroundColor3 = Color3_fromRGB(255, 255, 255)})
                
                do -- Text Holders
                    Objects["TopTextHolder"] = Utility.CreateObject("Frame", {Parent = Objects["TopHolder"], AutomaticSize = Enum.AutomaticSize.Y, Visible = true, BackgroundTransparency = 1, Position = UDim2_new(0, 0, 0, 0), BorderColor3 = Color3_fromRGB(0, 0, 0), Size = UDim2_new(1, 0, 0, 0), BorderSizePixel = 0, BackgroundColor3 = Color3_fromRGB(255, 255, 255)})
                    Utility.CreateObject("UIListLayout", {Parent = Objects["TopTextHolder"], VerticalAlignment = Enum.VerticalAlignment.Bottom, HorizontalAlignment = Enum.HorizontalAlignment.Center, Padding = UDim_new(0, 0), SortOrder = Enum.SortOrder.LayoutOrder})
                    Utility.CreateObject("UIPadding", {Parent = Objects["TopTextHolder"], PaddingBottom = UDim_new(0, 2)})

                    Objects["BottomTextHolder"] = Utility.CreateObject("Frame", {Parent = Objects["BottomHolder"], LayoutOrder = 2, AutomaticSize = Enum.AutomaticSize.Y, Visible = true, BackgroundTransparency = 1, Position = UDim2_new(0, 0, 0, 0), BorderColor3 = Color3_fromRGB(0, 0, 0), Size = UDim2_new(1, 0, 0, 0), BorderSizePixel = 0, BackgroundColor3 = Color3_fromRGB(255, 255, 255)})
                    Utility.CreateObject("UIListLayout", {Parent = Objects["BottomTextHolder"], HorizontalAlignment = Enum.HorizontalAlignment.Center, Padding = UDim_new(0, 0), SortOrder = Enum.SortOrder.LayoutOrder})
                    Utility.CreateObject("UIPadding", {Parent = Objects["BottomTextHolder"], PaddingTop = UDim_new(0, 2)})

                    Objects["LeftTextHolder"] = Utility.CreateObject("Frame", {Parent = Objects["LeftHolder"], AutomaticSize = Enum.AutomaticSize.XY, Visible = true, BackgroundTransparency = 1, Position = UDim2_new(0, 0, 0, 0), BorderColor3 = Color3_fromRGB(0, 0, 0), Size = UDim2_new(1, 0, 0, 0), BorderSizePixel = 0, BackgroundColor3 = Color3_fromRGB(255, 255, 255)})
                    Utility.CreateObject("UIListLayout", {Parent = Objects["LeftTextHolder"], HorizontalAlignment = Enum.HorizontalAlignment.Right, Padding = UDim_new(0, 0), SortOrder = Enum.SortOrder.LayoutOrder})
                    Utility.CreateObject("UIPadding", {Parent = Objects["LeftTextHolder"], PaddingTop = UDim_new(0, -3)})

                    Objects["RightTextHolder"] = Utility.CreateObject("Frame", {Parent = Objects["RightHolder"], LayoutOrder = 2, AutomaticSize = Enum.AutomaticSize.XY, Visible = true, BackgroundTransparency = 1, Position = UDim2_new(0, 0, 0, 0), BorderColor3 = Color3_fromRGB(0, 0, 0), Size = UDim2_new(0, 0, 0, 0), BorderSizePixel = 0, BackgroundColor3 = Color3_fromRGB(255, 255, 255)})
                    Utility.CreateObject("UIListLayout", {Parent = Objects["RightTextHolder"], HorizontalAlignment = Enum.HorizontalAlignment.Left, Padding = UDim_new(0, 0), SortOrder = Enum.SortOrder.LayoutOrder})
                    Utility.CreateObject("UIPadding", {Parent = Objects["RightTextHolder"], PaddingTop = UDim_new(0, -3)})
                end

                do -- Bar Holders
                    Objects["TopBarHolder"] = Utility.CreateObject("Frame", {Visible = false, Parent = Objects["TopHolder"], AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, Position = UDim2_new(0, 0, 0, 0), BorderColor3 = Color3_fromRGB(0, 0, 0), Size = UDim2_new(1, 0, 0, 0), BorderSizePixel = 0, BackgroundColor3 = Color3_fromRGB(255, 255, 255)})
                    Utility.CreateObject("UIListLayout", {Parent = Objects["TopBarHolder"], HorizontalAlignment = Enum.HorizontalAlignment.Center, Padding = UDim_new(0, 1), VerticalAlignment = Enum.VerticalAlignment.Bottom, SortOrder = Enum.SortOrder.LayoutOrder})

                    Objects["BottomBarHolder"] = Utility.CreateObject("Frame", {Visible = false, Parent = Objects["BottomHolder"], AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, Position = UDim2_new(0, 0, 0, 0), BorderColor3 = Color3_fromRGB(0, 0, 0), Size = UDim2_new(1, 0, 0, 0), BorderSizePixel = 0, BackgroundColor3 = Color3_fromRGB(255, 255, 255)})
                    Utility.CreateObject("UIListLayout", {Parent = Objects["BottomBarHolder"], HorizontalAlignment = Enum.HorizontalAlignment.Center, Padding = UDim_new(0, 1), VerticalAlignment = Enum.VerticalAlignment.Bottom, SortOrder = Enum.SortOrder.LayoutOrder})
                    Utility.CreateObject("UIPadding", {Parent = Objects["BottomBarHolder"], PaddingTop = UDim_new(0, 2)})

                    Objects["LeftBarHolder"] = Utility.CreateObject("Frame", {Visible = false, Parent = Objects["LeftHolder"], AutomaticSize = Enum.AutomaticSize.X, BackgroundTransparency = 1, Position = UDim2_new(0, 0, 0, 0), BorderColor3 = Color3_fromRGB(0, 0, 0), Size = UDim2_new(0, 0, 1, 0), BorderSizePixel = 0, BackgroundColor3 = Color3_fromRGB(255, 255, 255)})
                    Utility.CreateObject("UIListLayout", {Parent = Objects["LeftBarHolder"], FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Right, Padding = UDim_new(0, 1), SortOrder = Enum.SortOrder.LayoutOrder})
                    Utility.CreateObject("UIPadding", {Parent = Objects["LeftBarHolder"], PaddingRight = UDim_new(0, 1)})

                    Objects["RightBarHolder"] = Utility.CreateObject("Frame", {Visible = false, Parent = Objects["RightHolder"], AutomaticSize = Enum.AutomaticSize.X, BackgroundTransparency = 1, Position = UDim2_new(0, 0, 0, 0), BorderColor3 = Color3_fromRGB(0, 0, 0), Size = UDim2_new(0, 0, 1, 0), BorderSizePixel = 0, BackgroundColor3 = Color3_fromRGB(255, 255, 255)})
                    Utility.CreateObject("UIListLayout", {Parent = Objects["LeftBarHolder"], FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Right, Padding = UDim_new(0, 1), SortOrder = Enum.SortOrder.LayoutOrder})
                    Utility.CreateObject("UIPadding", {Parent = Objects["RightBarHolder"], PaddingLeft = UDim_new(0, -3)})
                end
                
                do -- List Layouts
                    Utility.CreateObject("UIListLayout", {Parent = Objects["TopHolder"], VerticalAlignment = Enum.VerticalAlignment.Bottom, Padding = UDim_new(0, 3), SortOrder = Enum.SortOrder.LayoutOrder})
                    Utility.CreateObject("UIListLayout", {Parent = Objects["BottomHolder"], Padding = UDim_new(0, 1), SortOrder = Enum.SortOrder.LayoutOrder})
                    Utility.CreateObject("UIPadding", {Parent = Objects["LeftHolder"], PaddingRight = UDim_new(0, 1)})
                    Utility.CreateObject("UIListLayout", {Parent = Objects["LeftHolder"], FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Left, Padding = UDim_new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder})
                    Utility.CreateObject("UIListLayout", {Parent = Objects["RightHolder"], FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Left, Padding = UDim_new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder})
                end

                do -- Box
                    Objects["BoxGlow"] = Utility.CreateObject("ImageLabel", {Parent = Objects["TargetHolder"], Image = "rbxassetid://110204605000367", ScaleType = Enum.ScaleType.Slice, SliceCenter = Rect_new(Vector2_new(21, 21), Vector2_new(79, 79)), AutomaticSize = Enum.AutomaticSize.XY, ImageTransparency = 0.65, ResampleMode = Enum.ResamplerMode.Pixelated, Visible = true, BackgroundTransparency = 1, Position = UDim2_new(0, -21, 0, -21), BorderColor3 = Color3_fromRGB(0, 0, 0), Size = UDim2_new(0, 0, 0, 0), BorderSizePixel = 0, BackgroundColor3 = Color3_fromRGB(255, 255, 255)})
                    Objects["BoxGlowGradient"] = Utility.CreateObject("UIGradient", {Parent = Objects["BoxGlow"], Rotation = 90, Color = ColorSequence_new{ColorSequenceKeypoint_new(0, Color3_fromRGB(0, 0, 0)), ColorSequenceKeypoint_new(1, Color3_fromRGB(0, 0, 0))}, Transparency = NumberSequence_new{NumberSequenceKeypoint_new(0, 0), NumberSequenceKeypoint_new(1, 0)}})
                    Utility.CreateObject("UIPadding", {Parent = Objects["BoxGlow"], PaddingTop = UDim_new(0, 21), PaddingBottom = UDim_new(0, 20), PaddingLeft = UDim_new(0, 21), PaddingRight = UDim_new(0, 20)})

                    Objects["BoxOutlineHolder"] = Utility.CreateObject("Frame", {Parent = Objects["BoxGlow"], Visible = false, BackgroundTransparency = 1, Position = UDim2_new(0, 0, 0, 0), BorderColor3 = Color3_fromRGB(0, 0, 0), Size = UDim2_new(0, 0, 0, 0), BorderSizePixel = 0, BackgroundColor3 = Color3_fromRGB(255, 255, 255)})
                    Objects["BoxOutline"] = Utility.CreateObject("UIStroke", {Parent = Objects["BoxOutlineHolder"], Thickness = 3, LineJoinMode = Enum.LineJoinMode.Miter})
                    Objects["BoxOutlineGradient"] = Utility.CreateObject("UIGradient", {Parent = Objects["BoxOutline"], Rotation = 90, Color = ColorSequence_new{ColorSequenceKeypoint_new(0, Color3_fromRGB(0, 0, 0)), ColorSequenceKeypoint_new(1, Color3_fromRGB(0, 0, 0))}, Transparency = NumberSequence_new{NumberSequenceKeypoint_new(0, 0), NumberSequenceKeypoint_new(1, 0)}})

                    Objects["BoxInlineHolder"] = Utility.CreateObject("Frame", {Parent = Objects["BoxGlow"], Visible = false, BackgroundTransparency = 1, Position = UDim2_new(0, -1, 0, -1), BorderColor3 = Color3_fromRGB(0, 0, 0), Size = UDim2_new(0, 0, 0, 0), BorderSizePixel = 0, BackgroundColor3 = Color3_fromRGB(255, 255, 255)})
                    Objects["BoxInline"] = Utility.CreateObject("UIStroke", {Parent = Objects["BoxInlineHolder"], Color = Color3_fromRGB(255, 255, 255), LineJoinMode = Enum.LineJoinMode.Miter})
                    Objects["BoxInlineGradient"] = Utility.CreateObject("UIGradient", {Parent = Objects["BoxInline"], Rotation = 90, Color = ColorSequence_new{ColorSequenceKeypoint_new(0, Color3_fromRGB(0, 0, 0)), ColorSequenceKeypoint_new(1, Color3_fromRGB(255, 255, 255))}, Transparency = NumberSequence_new{NumberSequenceKeypoint_new(0, 0), NumberSequenceKeypoint_new(1, 0)}})

                    Objects["BoxFill"] = Utility.CreateObject("Frame", {Parent = Objects["BoxGlow"], Visible = false, BackgroundTransparency = 0, Position = UDim2_new(0, 0, 0, 0), BorderColor3 = Color3_fromRGB(0, 0, 0), Size = UDim2_new(0, 0, 0, 0), BorderSizePixel = 0, BackgroundColor3 = Color3_fromRGB(255, 255, 255)})
                    Objects["BoxFillGradient"] = Utility.CreateObject("UIGradient", {Parent = Objects["BoxFill"], Rotation = 90, Color = ColorSequence_new{ColorSequenceKeypoint_new(0, Color3_fromRGB(0, 0, 0)), ColorSequenceKeypoint_new(1, Color3_fromRGB(255, 255, 255))}, Transparency = NumberSequence_new{NumberSequenceKeypoint_new(0, 1), NumberSequenceKeypoint_new(1, 1)}})
                end

                do -- ConerBox
                    Objects["CornerHolder"] = Utility.CreateObject("Frame", {Parent = Objects["BoxGlow"], Visible = false, BackgroundTransparency = 1, Position = UDim2_new(0, -1, 0, -1), BorderColor3 = Color3_fromRGB(0, 0, 0), Size = UDim2_new(0, 0, 0, 0), BorderSizePixel = 0, BackgroundColor3 = Color3_fromRGB(255, 255, 255)})

                    for i = 1, 8 do
                        Objects["Line_" .. i] = Utility.CreateObject("Frame", {Parent = Objects["CornerHolder"], Visible = false, BackgroundTransparency = 0, Position = UDim2_new(0, 0, 0, 0), BorderColor3 = Color3_fromRGB(0, 0, 0), Size = UDim2_new(0, 0, 0, 0), BorderSizePixel = 0, BackgroundColor3 = Color3_fromRGB(255, 255, 255)})
                        Utility.CreateObject("UIStroke", {Parent = Objects["Line_" .. i], Thickness = 1, LineJoinMode = Enum.LineJoinMode.Miter})
                    end
                end

                do -- Bars
                    for BarName, Bar in ESPSettings.Bars do
                        Objects[BarName .. "Outline"] = Utility.CreateObject("Frame", {Parent = Objects[Bar.Position .. "BarHolder"], ZIndex = 5, LayoutOrder = 0, Visible = true, BackgroundTransparency = 0, Position = UDim2_new(0, 0, 0, 0), BorderColor3 = Color3_fromRGB(0, 0, 0), Size = UDim2_new(1, 0, 0, 1), BorderSizePixel = 0, BackgroundColor3 = Color3_fromRGB(0, 0, 0)})
                        Utility.CreateObject("UIStroke", {Parent = Objects[BarName .. "Outline"], Thickness = 1, LineJoinMode = Enum.LineJoinMode.Miter})

                        Objects[BarName] = Utility.CreateObject("Frame", {Parent = Objects[BarName .. "Outline"], ZIndex = 6, LayoutOrder = 0, Visible = true, BackgroundTransparency = 0, Position = UDim2_new(0, 0, 0, 0), BorderColor3 = Color3_fromRGB(0, 0, 0), Size = UDim2_new(1, 0, 0, 1), BorderSizePixel = 0, BackgroundColor3 = Color3_fromRGB(255, 255, 255)})
                        Objects[BarName .. "Gradient"] = Utility.CreateObject("UIGradient", {Parent = Objects[BarName], Rotation = 90, Color = ColorSequence_new{ColorSequenceKeypoint_new(0, Color3_fromRGB(0, 0, 0)), ColorSequenceKeypoint_new(0, Color3_fromRGB(0, 0, 0)), ColorSequenceKeypoint_new(1, Color3_fromRGB(255, 255, 255))}, Transparency = NumberSequence_new{NumberSequenceKeypoint_new(0, 0), NumberSequenceKeypoint_new(1, 0)}})
                    
                        Objects[BarName .. "Text"] = Utility.CreateObject("TextLabel", {
                            Parent = Objects[Bar.Position .. "TextHolder"],
                            FontFace = ESPFont,
                            TextSize = ESPFontSize,
                            LayoutOrder = 2,
                            TextColor3 = Color3_fromRGB(255, 255, 255),
                            Text = "",
                            AnchorPoint = Vector2_new(0, 1),
                            BorderSizePixel = 0,
                            Visible = false,
                            BackgroundTransparency = 1,
                            ZIndex = 5,
                            AutomaticSize = Enum.AutomaticSize.Y,
                            Size = UDim2_new(1, 0, 0, 0)
                        }); Utility.CreateObject("UIStroke", {Parent = Objects[BarName .. "Text"], Color = Color3_fromRGB(0, 0, 0), LineJoinMode = Enum.LineJoinMode.Miter})
                    end
                end

                do -- Texts
                    Objects["TargetName"] = Utility.CreateObject("TextLabel", {
                        Parent = Objects["TopTextHolder"],
                        FontFace = ESPFont,
                        TextSize = ESPFontSize,
                        LayoutOrder = 2,
                        TextColor3 = Color3_fromRGB(255, 255, 255),
                        Text = "",
                        AnchorPoint = Vector2_new(0, 1),
                        BorderSizePixel = 0,
                        Visible = false,
                        BackgroundTransparency = 1,
                        ZIndex = 5,
                        AutomaticSize = Enum.AutomaticSize.Y,
                        Size = UDim2_new(1, 0, 0, 0)
                    }); Utility.CreateObject("UIStroke", {Parent = Objects["TargetName"], Color = Color3_fromRGB(0, 0, 0), LineJoinMode = Enum.LineJoinMode.Miter})

                    Objects["Distance"] = Utility.CreateObject("TextLabel", {
                        Parent = Objects["BottomTextHolder"],
                        FontFace = ESPFont,
                        TextSize = ESPFontSize,
                        LayoutOrder = 2,
                        TextColor3 = Color3_fromRGB(255, 255, 255),
                        Text = "",
                        AnchorPoint = Vector2_new(0, 1),
                        BorderSizePixel = 0,
                        Visible = false,
                        BackgroundTransparency = 1,
                        ZIndex = 5,
                        AutomaticSize = Enum.AutomaticSize.Y,
                        Size = UDim2_new(1, 0, 0, 0)
                    }); Utility.CreateObject("UIStroke", {Parent = Objects["Distance"], Color = Color3_fromRGB(0, 0, 0), LineJoinMode = Enum.LineJoinMode.Miter})

                    Objects["Flags"] = Utility.CreateObject("TextLabel", {
                        Parent = Objects["RightTextHolder"],
                        FontFace = ESPFont,
                        TextSize = ESPFontSize,
                        LayoutOrder = 2,
                        TextColor3 = Color3_fromRGB(255, 255, 255),
                        Text = "",
                        AnchorPoint = Vector2_new(0, 1),
                        BorderSizePixel = 0,
                        Visible = false,
                        BackgroundTransparency = 1,
                        ZIndex = 5,
                        AutomaticSize = Enum.AutomaticSize.Y,
                        Size = UDim2_new(1, 0, 0, 0)
                    }); Utility.CreateObject("UIStroke", {Parent = Objects["Flags"], Color = Color3_fromRGB(0, 0, 0), LineJoinMode = Enum.LineJoinMode.Miter})

                    Objects["Weapon"] = Utility.CreateObject("TextLabel", {
                        Parent = Objects["BottomTextHolder"],
                        FontFace = ESPFont,
                        TextSize = ESPFontSize,
                        LayoutOrder = 2,
                        TextColor3 = Color3_fromRGB(255, 255, 255),
                        Text = "none",
                        AnchorPoint = Vector2_new(0, 1),
                        BorderSizePixel = 0,
                        Visible = false,
                        BackgroundTransparency = 1,
                        ZIndex = 5,
                        AutomaticSize = Enum.AutomaticSize.Y,
                        Size = UDim2_new(1, 0, 0, 0)
                    }); Utility.CreateObject("UIStroke", {Parent = Objects["Weapon"], Color = Color3_fromRGB(0, 0, 0), LineJoinMode = Enum.LineJoinMode.Miter})
                end

                ESP.Targets[Type][Target] = TargetInfo
            end

            function TargetInfo.Update()
                if (os_clock() - LastTick) < (1 / ESPSettings.RefreshRate) then return end
                if not CharacterObjects.Children then return end
                if not CharacterObjects.Descendants then return end

                local CurrentChildren = PlayerHelper.GetChildren(CharacterObjects.Character)
                local CurrentDescendants = PlayerHelper.GetDescendants(CharacterObjects.Character)

                if #CharacterObjects.Children ~= #CurrentChildren then
                    CharacterObjects.Children = CurrentChildren

                    return
                end

                if #CharacterObjects.Descendants ~= #CurrentDescendants then
                    CharacterObjects.Descendants = CurrentDescendants

                    return
                end

                LastTick = os_clock()
                Objects["TargetHolder"].Visible = false
                Objects["Highlight"].Enabled = false
                HideExtras()

                if not ESPSettings.Enabled then return end
                if (not ESPSettings.LocalPlayer) and Target == Client then return end
                if not CharacterObjects.Character then return end
                if IsPlayer then
                    if not CharacterObjects.HumanoidRootPart then
                        if CharacterObjects.Character then
                            CharacterObjects.HumanoidRootPart = FindFirstChild(CharacterObjects.Character, "HumanoidRootPart")
                        end

                        return
                    end
                    
                    if not CharacterObjects.Humanoid then
                        if CharacterObjects.Character then
                            CharacterObjects.Humanoid = FindFirstChildWhichIsA(CharacterObjects.Character, "Humanoid")
                        end

                        return
                    end
                else
                    if not CharacterObjects.HumanoidRootPart then
                        if IsA(Target, "BasePart") then
                            CharacterObjects.HumanoidRootPart = Target
                        elseif CharacterObjects.Character and CharacterObjects.Character.PrimaryPart then
                            CharacterObjects.HumanoidRootPart = CharacterObjects.Character.PrimaryPart
                        end

                        return
                    end
                end

                local IsTeammate = IsPlayer and Target ~= Client and ESP.IsTeammate(Target)
                if IsTeammate and not ESPSettings.ShowTeammates then return end

                local Distance = (Camera.CFrame.Position - CharacterObjects.HumanoidRootPart.Position).Magnitude
                if Distance > ESPSettings.MaxDistance then return end

                local StateColor = nil
                if ESPSettings.UseStateColors and ESPSettings.StateColors then
                    if IsTeammate then
                        StateColor = ESPSettings.StateColors.Teammate
                    elseif ESPSettings.VisibleCheck and not Visibility.Check(CharacterObjects.Character, CharacterObjects.HumanoidRootPart) then
                        StateColor = ESPSettings.StateColors.Hidden
                    else
                        StateColor = ESPSettings.StateColors.Visible
                    end
                end

                local BodyParts = if ESPSettings.BoundingBox.IncludeAccessories then CharacterObjects.Descendants else CharacterObjects.Children
                local BoxWidth, BoxHeight, BoxPositionX, BoxPositionY, OnScreen = Utility.CalculateBox(ESPSettings, Target, CharacterObjects.HumanoidRootPart, (if IsBasePart then {Target} else BodyParts))
                
                if not OnScreen then
                    Objects["TargetHolder"].Visible = false
                    Objects["Highlight"].Enabled = false
                    return
                end

                local BoxSize, BoxPosition = UDim2_fromOffset(math_floor(BoxWidth), math_floor(BoxHeight)), UDim2_fromOffset(math_floor(BoxPositionX), math_floor(BoxPositionY))
                local TargetHolder = Objects["TargetHolder"]; do
                    TargetHolder.Visible = true
                    if TargetHolder.Position ~= BoxPosition then TargetHolder.Position = BoxPosition end
                    if TargetHolder.Size ~= BoxSize then TargetHolder.Size = BoxSize end
                end

                if IsPlayer then
                    local Character = CharacterObjects.Character
                    local SkeletonSettings, LookSettings = ESPSettings.Skeleton, ESPSettings.LookDirection

                    if SkeletonSettings and SkeletonSettings.Enabled then
                        local Joints = FindFirstChild(Character, "UpperTorso") and R15Joints or R6Joints
                        local Color = StateColor or SkeletonSettings.Color

                        for Index, Pair in Joints do
                            local Line = SkeletonLines[Index]
                            if not Line then
                                Line = NewLine()
                                SkeletonLines[Index] = Line
                            end

                            local PartA, PartB = FindFirstChild(Character, Pair[1]), FindFirstChild(Character, Pair[2])
                            if PartA and PartB then
                                local A = WorldToViewportPoint(Camera, PartA.Position)
                                local B = WorldToViewportPoint(Camera, PartB.Position)

                                if A.Z > 0 and B.Z > 0 then
                                    Line.From = Vector2_new(A.X, A.Y)
                                    Line.To = Vector2_new(B.X, B.Y)
                                    Line.Color = Color
                                    Line.Thickness = SkeletonSettings.Thickness
                                    Line.Visible = true
                                end
                            end
                        end
                    end

                    if LookSettings and LookSettings.Enabled then
                        local Head = FindFirstChild(Character, "Head") or CharacterObjects.HumanoidRootPart
                        local From = Head.Position
                        local To = From + Head.CFrame.LookVector * LookSettings.Length
                        local A = WorldToViewportPoint(Camera, From)
                        local B = WorldToViewportPoint(Camera, To)

                        if A.Z > 0 and B.Z > 0 then
                            if not LookLine then
                                LookLine = NewLine()
                            end

                            LookLine.From = Vector2_new(A.X, A.Y)
                            LookLine.To = Vector2_new(B.X, B.Y)
                            LookLine.Color = StateColor or LookSettings.Color
                            LookLine.Thickness = LookSettings.Thickness
                            LookLine.Visible = true
                        end
                    end
                end

                local BoxOutline, BoxInline, BoxFill, BoxGlow = Objects["BoxOutline"], Objects["BoxInline"], Objects["BoxFill"], Objects["BoxGlow"]; do
                    local BoxEnabled, BoxColor, BoxTransparency, BoxRotation, BoxType = ESPSettings.BoundingBox.Enabled, ESPSettings.BoundingBox.Color, ESPSettings.BoundingBox.Transparency, ESPSettings.BoundingBox.Rotation, ESPSettings.BoundingBox.Type
                    if StateColor then BoxColor = {StateColor, StateColor} end

                    if BoxEnabled then
                        local BoxGlowGradient = Objects["BoxGlowGradient"]; do
                            local BoxGlowEnabled, BoxGlowColor, BoxGlowTransparency, BoxGlowRotation = ESPSettings.BoundingBox.Glow.Enabled, ESPSettings.BoundingBox.Glow.Color, ESPSettings.BoundingBox.Glow.Transparency, ESPSettings.BoundingBox.Glow.Rotation

                            if BoxGlowEnabled then
                                BoxGlow.ImageTransparency = 0
                                BoxGlowGradient.Rotation = BoxGlowRotation
                                BoxGlowGradient.Color = ColorSequence_new{ColorSequenceKeypoint_new(0, BoxGlowColor[1]), ColorSequenceKeypoint_new(1, BoxGlowColor[2])}
                                BoxGlowGradient.Transparency = NumberSequence_new{NumberSequenceKeypoint_new(0, BoxGlowTransparency[1]), NumberSequenceKeypoint_new(1, BoxGlowTransparency[2])}
                            else
                                BoxGlow.ImageTransparency = 1
                            end
                        end

                        if BoxType == "2D" then
                            BoxOutline.Parent.Visible = true
                            BoxOutline.Parent.Size = UDim2_fromOffset(BoxWidth, BoxHeight)
                            BoxInline.Parent.Visible = true
                            BoxInline.Parent.Size = UDim2_fromOffset(BoxWidth + 2, BoxHeight + 2)

                            local BoxInlineGradient, BoxOutlineGradient = Objects["BoxInlineGradient"], Objects["BoxOutlineGradient"]; do
                                BoxInlineGradient.Color = ColorSequence_new{ColorSequenceKeypoint_new(0, BoxColor[1]), ColorSequenceKeypoint_new(1, BoxColor[2])}
                                BoxInlineGradient.Transparency = NumberSequence_new{NumberSequenceKeypoint_new(0, BoxTransparency[1]), NumberSequenceKeypoint_new(1, BoxTransparency[2])}
                                BoxInlineGradient.Rotation = BoxRotation

                                BoxOutlineGradient.Transparency = NumberSequence_new{NumberSequenceKeypoint_new(0, BoxTransparency[1]), NumberSequenceKeypoint_new(1, BoxTransparency[2])}
                                BoxOutlineGradient.Rotation = BoxRotation
                            end

                            local BoxFillGradient = Objects["BoxFillGradient"]; do
                                local BoxFillColor, BoxFillTransparency, BoxFillRotation = ESPSettings.BoundingBox.Fill.Color, ESPSettings.BoundingBox.Fill.Transparency, ESPSettings.BoundingBox.Fill.Rotation
                                if StateColor then BoxFillColor = {StateColor, StateColor} end

                                BoxFill.Visible = ESPSettings.BoundingBox.Fill.Enabled
                                BoxFill.Size = UDim2_fromOffset(BoxWidth, BoxHeight)
                                BoxFillGradient.Rotation = BoxFillRotation
                                BoxFillGradient.Color = ColorSequence_new{ColorSequenceKeypoint_new(0, BoxFillColor[1]), ColorSequenceKeypoint_new(1, BoxFillColor[2])}
                                BoxFillGradient.Transparency = NumberSequence_new{NumberSequenceKeypoint_new(0, BoxFillTransparency[1]), NumberSequenceKeypoint_new(1, BoxFillTransparency[2])}
                            end
                        else
                            local CornerHolder = Objects["CornerHolder"]; do
                                CornerHolder.Visible = true
                                CornerHolder.Size = UDim2_fromOffset(BoxWidth + 2, BoxHeight + 2)
                            end

                            for i = 1, 8 do
                                local Line = Objects["Line_" .. i]
                                local Stroke = Line.UIStroke
                                local LayoutPosition = Layout[i]
                                local Position, Size, AnchorPoint, Rotation = LayoutPosition[1], LayoutPosition[2], LayoutPosition[3], LayoutPosition[4]

                                Stroke.Transparency = BoxTransparency[1]

                                Line.Position = Position
                                Line.Rotation = Rotation
                                Line.BackgroundColor3 = BoxColor[1]
                                Line.BackgroundTransparency = BoxTransparency[1]
                                Line.Size = Size
                                Line.AnchorPoint = AnchorPoint
                                Line.Visible = true
                            end
                        end
                    else
                        BoxGlow.ImageTransparency = 1
                        BoxOutline.Parent.Visible = false
                        BoxInline.Parent.Visible = false
                        BoxFill.Visible = false

                        for i = 1, 8 do
                            local Line = Objects["Line_" .. i]
                            
                            Line.Visible = false
                        end
                    end
                end

                for BarName, BarInfo in ESPSettings.Bars do
                    local Bar, BarOutline, BarGradient = Objects[BarName], Objects[BarName .. "Outline"], Objects[BarName .. "Gradient"]; do
                        local BarEnabled, BarColor, BarTransparency = BarInfo.Enabled, BarInfo.Color, BarInfo.Transparency
                        local NewParent = Objects[`{BarInfo.Position}BarHolder`]

                        if BarEnabled and IsPlayer then
                            local BarValue = BarInfo.Type(Target, CharacterObjects)
                            local BarSizes = {
                                ["Top"] = UDim2_new(BarValue, 0, 0, 1),
                                ["Bottom"] = UDim2_new(BarValue, 0, 0, 1),
                                ["Left"] = UDim2_new(0, 1, BarValue, 0),
                                ["Right"] = UDim2_new(0, 1, BarValue, 0),
                            }

                            local OutlineSizes = {
                                ["Top"] = UDim2_new(1, 0, 0, 1),
                                ["Bottom"] = UDim2_new(1, 0, 0, 1),
                                ["Left"] = UDim2_new(0, 1, 1, 0),
                                ["Right"] = UDim2_new(0, 1, 1, 0),
                            }

                            local GradientRotations = {
                                ["Top"] = {-180, Vector2_new(1 - BarValue, 0)},
                                ["Bottom"] = {-180, Vector2_new(1 - BarValue, 0)},
                                ["Left"] = {90, Vector2_new(0, BarValue - 1)},
                                ["Right"] = {90, Vector2_new(0, BarValue - 1)},
                            }

                            local BarPositions = {
                                ["Top"] = {Vector2_new(0, 0), UDim2_new(0, 0, 0, 0)},
                                ["Bottom"] = {Vector2_new(0, 0), UDim2_new(0, 0, 0, 0)},
                                ["Left"] = {Vector2_new(0, 1), UDim2_new(0, 0, 1, 0)},
                                ["Right"] = {Vector2_new(0, 1), UDim2_new(0, 0, 1, 0)},
                            }

                            NewParent.Visible = true

                            Bar.AnchorPoint = BarPositions[BarInfo.Position][1]
                            Bar.Position = BarPositions[BarInfo.Position][2]
                            Bar.Size = BarSizes[BarInfo.Position]

                            BarOutline.Parent = NewParent
                            BarOutline.Size = OutlineSizes[BarInfo.Position]

                            BarGradient.Rotation = GradientRotations[BarInfo.Position][1]
                            BarGradient.Offset = GradientRotations[BarInfo.Position][2]
                            BarGradient.Color = ColorSequence_new{ColorSequenceKeypoint_new(0, BarColor[1]), ColorSequenceKeypoint_new(0, BarColor[2]), ColorSequenceKeypoint_new(1, BarColor[3])}
                        else
                            NewParent.Visible = false
                        end
                    end

                    local BarText = Objects[BarName .. "Text"]; do
                        local BarTextEnabled, BarTextColor, BarTextTransparency = BarInfo.Text.Enabled, BarInfo.Text.Color, BarInfo.Text.Transparency
                        local AnchorPoints = {
                            ["Top"] = Vector2_new(0, 0.5),
                            ["Bottom"] = Vector2_new(0, 0.5),
                            ["Left"] = Vector2_new(0.5, 0),
                            ["Right"] = Vector2_new(0.5, 0),
                        }

                        local Alignments = {
                            ["Top"] = Enum.TextXAlignment.Right,
                            ["Bottom"] = Enum.TextXAlignment.Right,
                            ["Left"] = Enum.TextXAlignment.Center,
                            ["Right"] = Enum.TextXAlignment.Center,
                        }

                        if BarTextEnabled and IsPlayer then
                            local TextValue, TextVisible = BarInfo.Text.Type(Target, CharacterObjects)

                            BarText.Text = `{tostring(math_floor(TextValue))}{BarInfo.Text.Ending}`
                            BarText.TextColor3 = BarTextColor
                            BarText.TextTransparency = BarTextTransparency
                            BarText.UIStroke.Transparency = BarTextTransparency

                            if BarInfo.Text.FollowBar then
                                BarText.Visible = TextVisible
                                BarText.Parent = Bar
                                BarText.ZIndex = 10
                                BarText.TextXAlignment = Alignments[BarInfo.Position]
                                BarText.AnchorPoint = AnchorPoints[BarInfo.Position]
                            else
                                BarText.Visible = true
                                BarText.Parent = Objects[`{BarInfo.Text.Position}TextHolder`]
                                BarText.TextXAlignment = TextAlignments[BarInfo.Text.Position]
                                BarText.AnchorPoint = Vector2_new(0, 0)
                            end
                        else
                            BarText.Visible = false
                        end
                    end
                end

                local Chams = Objects["Highlight"]; do
                    local ChamsEnabled, ChamsFill, ChamsOutline = ESPSettings.Chams.Enabled, ESPSettings.Chams.Fill, ESPSettings.Chams.Outline
                    
                    if ChamsEnabled then
                        local Method = ESPSettings.Chams.Method

                        Chams.Enabled = true
                        Chams.DepthMode = ESPSettings.Chams.DepthMode
                        Chams.FillColor = StateColor or ChamsFill[1]
                        Chams.FillTransparency = ChamsFill[2]
                        Chams.OutlineColor = ChamsOutline[1]
                        Chams.OutlineTransparency = ChamsOutline[2]

                        if Method == "Outline" then
                            Chams.FillTransparency = 1
                            Chams.OutlineColor = StateColor or ChamsOutline[1]
                            Chams.OutlineTransparency = 0
                        elseif Method == "Fill" then
                            Chams.OutlineTransparency = 1
                        end
                    else
                        Chams.Enabled = false
                    end
                end

                do -- live text size
                    local Size = ESPSettings.FontSize

                    for _, Key in {"TargetName", "Distance", "Flags", "Weapon", "HealthBarText", "ArmorBarText"} do
                        local Label = Objects[Key]
                        if Label and Label.TextSize ~= Size then
                            Label.TextSize = Size
                        end
                    end
                end

                local NameText = Objects["TargetName"]; do
                    local NameEnabled, NameColor, NameTransparency = ESPSettings.Name.Enabled, ESPSettings.Name.Color, ESPSettings.Name.Transparency
                    
                    if NameEnabled then
                        local TargetName = if ESPSettings.Name.UseDisplay then (IsPlayer and Target.DisplayName or Target.Name) else Target.Name

                        NameText.Visible = true
                        NameText.Text = Utility.GetFontType(ESPSettings, TargetName)
                        NameText.TextXAlignment = TextAlignments[ESPSettings.Name.Position]
                        NameText.Parent = Objects[`{ESPSettings.Name.Position}TextHolder`]
                        NameText.TextColor3 = NameColor
                        NameText.TextTransparency = NameTransparency
                        NameText.UIStroke.Transparency = NameTransparency
                    else
                        NameText.Visible = false
                    end
                end

                local DistanceText = Objects["Distance"]; do
                    local DistanceEnabled, DistanceColor, DistanceTransparency = ESPSettings.Distance.Enabled, ESPSettings.Distance.Color, ESPSettings.Distance.Transparency
                    
                    if DistanceEnabled then
                        DistanceText.Visible = true
                        DistanceText.TextXAlignment = TextAlignments[ESPSettings.Distance.Position]
                        DistanceText.Parent = Objects[`{ESPSettings.Distance.Position}TextHolder`]
                        DistanceText.TextColor3 = DistanceColor
                        DistanceText.TextTransparency = DistanceTransparency
                        DistanceText.UIStroke.Transparency = DistanceTransparency
                        DistanceText.Text = Utility.GetFontType(ESPSettings, `{tostring(math_floor(Distance))}{ESPSettings.Distance.Ending}`)
                    else
                        DistanceText.Visible = false
                    end
                end

                local WeaponText = Objects["Weapon"]; do
                    local WeaponEnabled, WeaponColor, WeaponTransparency = ESPSettings.Weapon.Enabled, ESPSettings.Weapon.Color, ESPSettings.Weapon.Transparency
                    
                    if IsPlayer and WeaponEnabled then
                        local Tool = PlayerHelper.GetTool(Target) or TargetInfo.CurrentTool

                        WeaponText.Visible = true
                        WeaponText.TextXAlignment = TextAlignments[ESPSettings.Weapon.Position]
                        WeaponText.Parent = Objects[`{ESPSettings.Weapon.Position}TextHolder`]
                        WeaponText.TextColor3 = WeaponColor
                        WeaponText.TextTransparency = WeaponTransparency
                        WeaponText.UIStroke.Transparency = WeaponTransparency
                        WeaponText.Text = Utility.GetFontType(ESPSettings, Tool)
                    else
                        WeaponText.Visible = false
                    end
                end

                local FlagsText = Objects["Flags"]; do
                    local FlagsEnabled, FlagsColor, FlagsTransparency = ESPSettings.Flags.Enabled, ESPSettings.Flags.Color, ESPSettings.Flags.Transparency
                    
                    if FlagsEnabled then
                        local Flags = ESPSettings.Flags.Type(Target, CharacterObjects)

                        FlagsText.Visible = true
                        FlagsText.TextXAlignment = TextAlignments[ESPSettings.Flags.Position]
                        FlagsText.Parent = Objects[`{ESPSettings.Flags.Position}TextHolder`]
                        FlagsText.TextColor3 = FlagsColor
                        FlagsText.TextTransparency = FlagsTransparency
                        FlagsText.UIStroke.Transparency = FlagsTransparency
                        FlagsText.Text = table_concat(Flags, "\n")
                    else
                        FlagsText.Visible = false
                    end
                end
            end

            function TargetInfo.Remove()
                for _, Object in Objects do
                    Object:Destroy()
                end

                for _, Line in SkeletonLines do
                    pcall(function() Line:Remove() end)
                end

                if LookLine then
                    pcall(function() LookLine:Remove() end)
                end

                table_clear(SkeletonLines)
                LookLine = nil

                if TargetInfo.CharacterConnection then
                    TargetInfo.CharacterConnection:Disconnect()
                    TargetInfo.CharacterConnection = nil
                end

                if ToolConnection.Added then
                    ToolConnection.Added:Disconnect()
                    ToolConnection.Added = nil
                end

                if ToolConnection.Removed then
                    ToolConnection.Removed:Disconnect()
                    ToolConnection.Removed = nil
                end

                ESP.Targets[Type][Target] = nil
            end
        end

        TargetInfo.Init()
    end
    
    function ESP.RemoveTarget(NewTarget, Type)
        for Type, _ in ESP.Settings do
            for Target, TargetInfo in ESP.Targets[Type] do
                if Target == NewTarget then
                    TargetInfo.Remove()
                end
            end
        end
    end

    function ESP.Init()
        for Type, _ in ESPSettings do
            if not ESP.Targets[Type] then ESP.Targets[Type] = {} end
        end
    end

    function ESP.IsTeammate(Player)
        local Custom = ESPSettings.Players.TeamCheck
        if Custom then
            return Custom(Player) == true
        end

        local MyTeam = Client.Team
        return MyTeam ~= nil and MyTeam == Player.Team
    end

    function ESP.Unload()
        for _, Connection in ConnectionsTable do
            Connection:Disconnect()
        end

        for _, Drawing in ESP.Drawings do
            pcall(function() Drawing:Remove() end)
        end
        table_clear(ESP.Drawings)

        for _, Object in ObjectsTable do
            Object:Destroy()
        end

        getgenv().Fonts = nil
    end
end

do -- Connections
    ESP.Init()

    for _, Player in Players:GetPlayers() do
        ESP.AddTarget(Player, "Players")
    end

    Utility.AddConnection(Players.PlayerAdded, LPH_NO_VIRTUALIZE(function(Player)
        Player.CharacterAdded:Wait()

        ESP.AddTarget(Player, "Players")
    end))

    Utility.AddConnection(Players.PlayerRemoving, LPH_NO_VIRTUALIZE(function(Player)
        ESP.RemoveTarget(Player, "Players")
    end))

    Utility.AddConnection(RunService.PreRender, LPH_NO_VIRTUALIZE(function()
        for Type, _ in ESP.Settings do
            for _, Target in ESP.Targets[Type] do
                local Ok, Message = pcall(Target.Update)

                if not Ok and not ESPErrors[Message] then
                    ESPErrors[Message] = Message
                    warn("[ESP] update error: " .. tostring(Message))
                end
            end
        end
    end))
end
-- ================================================================
-- Extras: throwables ESP, camera effects, overlay removals
-- ================================================================
local Lighting = Service("Lighting")

local Throwables = {
    Enabled = false,
    MaxDistance = 500,
    TextSize = 12,
    Color = Color3_fromRGB(255, 170, 0),
    Names = {}, -- lowercase set; empty until the user types names (game specific, nothing is assumed)
    Tracked = {},
}
ESP.Throwables = Throwables

local function ParseNames(Text)
    local Set = {}

    for Name in string.gmatch(Text or "", "[^,]+") do
        Name = string_lower(string_match(Name, "^%s*(.-)%s*$"))

        if Name ~= "" then
            Set[Name] = true
        end
    end

    return Set
end

local function InsideCharacter(Instance)
    local Parent = Instance.Parent

    while Parent and Parent ~= Workspace do
        if Players:GetPlayerFromCharacter(Parent) then
            return true
        end

        Parent = Parent.Parent
    end

    return false
end

local function ThrowableUntrack(Instance)
    local Text = Throwables.Tracked[Instance]

    if Text then
        Throwables.Tracked[Instance] = nil
        pcall(function() Text:Remove() end)
    end
end

local function ThrowableTrack(Instance)
    if Throwables.Tracked[Instance] then return end
    if not (IsA(Instance, "BasePart") or IsA(Instance, "Model")) then return end
    if not Throwables.Names[string_lower(Instance.Name)] then return end
    if InsideCharacter(Instance) then return end

    local Text = Drawing_new("Text")
    Text.Visible = false
    Text.Center = true
    Text.Outline = true
    Text.Font = 2
    Text.Size = Throwables.TextSize
    Text.Color = Throwables.Color

    table_insert(ESP.Drawings, Text)
    Throwables.Tracked[Instance] = Text
end

function Throwables.Rescan()
    for Instance in Throwables.Tracked do
        ThrowableUntrack(Instance)
    end

    if next(Throwables.Names) == nil then return end

    for _, Descendant in GetDescendants(Workspace) do
        ThrowableTrack(Descendant)
    end
end

function Throwables.SetNames(Text)
    Throwables.Names = ParseNames(Text)
    Throwables.Rescan()
end

Utility.AddConnection(Workspace.DescendantAdded, function(Descendant)
    if next(Throwables.Names) ~= nil then
        ThrowableTrack(Descendant)
    end
end)

Utility.AddConnection(Workspace.DescendantRemoving, ThrowableUntrack)

Utility.AddConnection(RunService.PreRender, function()
    local Ok, Message = pcall(function()
        local Cam = Workspace.CurrentCamera
        if not Cam then return end

        for Instance, Text in Throwables.Tracked do
            local Shown = false

            if Throwables.Enabled and Instance.Parent then
                local Position = if IsA(Instance, "Model") then Instance:GetPivot().Position else Instance.Position
                local Distance = (Cam.CFrame.Position - Position).Magnitude

                if Distance <= Throwables.MaxDistance then
                    local Screen, OnScreen = Cam:WorldToViewportPoint(Position)

                    if OnScreen then
                        Text.Position = Vector2_new(Screen.X, Screen.Y)
                        Text.Text = string_format("%s [%d]", Instance.Name, math_floor(Distance))
                        Text.Size = Throwables.TextSize
                        Text.Color = Throwables.Color
                        Shown = true
                    end
                end
            end

            Text.Visible = Shown
        end
    end)

    if not Ok and not ESPErrors[Message] then
        ESPErrors[Message] = Message
        warn("[ESP] throwables error: " .. tostring(Message))
    end
end)

-- Camera effects (FOV, third person, stretched resolution). Third person assumes the default Roblox camera.
local CameraEffects = {
    FOV = {Enabled = false, Value = 80},
    ThirdPerson = {Enabled = false, Distance = 12},
    Stretch = {Enabled = false, X = 100, Y = 100},
}
ESP.CameraEffects = CameraEffects

local SavedFOV, SavedZoom, LastApplied, LastBase = nil, nil, nil, nil

RunService:BindToRenderStep("ESP_CameraEffects", Enum.RenderPriority.Camera.Value + 1, function()
    local Ok, Message = pcall(function()
        local Cam = Workspace.CurrentCamera
        if not Cam then return end

        if CameraEffects.FOV.Enabled then
            SavedFOV = SavedFOV or Cam.FieldOfView
            if Cam.FieldOfView ~= CameraEffects.FOV.Value then
                Cam.FieldOfView = CameraEffects.FOV.Value
            end
        elseif SavedFOV then
            Cam.FieldOfView = SavedFOV
            SavedFOV = nil
        end

        if CameraEffects.ThirdPerson.Enabled then
            local Distance = CameraEffects.ThirdPerson.Distance

            SavedZoom = SavedZoom or {Client.CameraMode, Client.CameraMinZoomDistance, Client.CameraMaxZoomDistance}
            Client.CameraMode = Enum.CameraMode.Classic

            if Client.CameraMinZoomDistance ~= Distance or Client.CameraMaxZoomDistance ~= Distance then
                Client.CameraMaxZoomDistance = Distance
                Client.CameraMinZoomDistance = Distance
                Client.CameraMaxZoomDistance = Distance
            end
        elseif SavedZoom then
            Client.CameraMaxZoomDistance = SavedZoom[3]
            Client.CameraMinZoomDistance = SavedZoom[2]
            Client.CameraMaxZoomDistance = SavedZoom[3]
            Client.CameraMode = SavedZoom[1]
            SavedZoom = nil
        end

        if CameraEffects.Stretch.Enabled then
            -- reuse the previous base when the camera was not rewritten this frame, so the stretch never compounds
            local Base = if LastApplied and Cam.CFrame == LastApplied then LastBase else Cam.CFrame

            Cam.CFrame = Base * CFrame_new(0, 0, 0, CameraEffects.Stretch.X / 100, 0, 0, 0, CameraEffects.Stretch.Y / 100, 0, 0, 0, 1)
            LastBase, LastApplied = Base, Cam.CFrame
        else
            LastBase, LastApplied = nil, nil
        end
    end)

    if not Ok and not ESPErrors[Message] then
        ESPErrors[Message] = Message
        warn("[ESP] camera effects error: " .. tostring(Message))
    end
end)

-- Overlay removals: game specific, so every toggle suppresses instances whose NAME the user types in.
-- GuiObject -> Visible, ScreenGui / post effect / emitter / beam / trail / light -> Enabled, BasePart -> Transparency.
local Overlay = {
    Keys = {"Flashbang", "Burn", "ScopeOverlay", "ScopeReticle", "AdsVignette", "MuzzleFlash", "GunTracers", "Hitmarker"},
    Enabled = {},
    Names = {},
    Union = {},
    Saved = setmetatable({}, {__mode = "k"}),
    Alive = true,
}
ESP.Overlay = Overlay

for _, Key in Overlay.Keys do
    Overlay.Enabled[Key] = false
    Overlay.Names[Key] = {}
end

local PlayerGui = Client:FindFirstChildOfClass("PlayerGui") or Client:WaitForChild("PlayerGui", 10)

local function Suppress(Instance)
    local Property, Value

    if IsA(Instance, "GuiObject") then
        Property, Value = "Visible", false
    elseif IsA(Instance, "LayerCollector") or IsA(Instance, "PostEffect") or IsA(Instance, "ParticleEmitter") or IsA(Instance, "Beam") or IsA(Instance, "Trail") or IsA(Instance, "Light") then
        Property, Value = "Enabled", false
    elseif IsA(Instance, "BasePart") then
        Property, Value = "Transparency", 1
    else
        return
    end

    if Overlay.Saved[Instance] == nil then
        Overlay.Saved[Instance] = {Property, Instance[Property]}
    end

    if Instance[Property] ~= Value then
        Instance[Property] = Value
    end
end

local function RebuildUnion()
    table_clear(Overlay.Union)

    for _, Key in Overlay.Keys do
        if Overlay.Enabled[Key] then
            for Name in Overlay.Names[Key] do
                Overlay.Union[Name] = true
            end
        end
    end
end

function Overlay.Refresh()
    RebuildUnion()

    for Instance, Saved in Overlay.Saved do
        if not Overlay.Union[string_lower(Instance.Name)] then
            pcall(function() Instance[Saved[1]] = Saved[2] end)
            Overlay.Saved[Instance] = nil
        end
    end

    if next(Overlay.Union) == nil then return end

    for _, Root in {PlayerGui, Lighting, Workspace} do
        if Root then
            for _, Descendant in GetDescendants(Root) do
                if Overlay.Union[string_lower(Descendant.Name)] then
                    pcall(Suppress, Descendant)
                end
            end
        end
    end
end

function Overlay.Set(Key, Enabled)
    Overlay.Enabled[Key] = Enabled
    Overlay.Refresh()
end

function Overlay.SetNames(Key, Text)
    Overlay.Names[Key] = ParseNames(Text)
    Overlay.Refresh()
end

local function OverlayAdded(Descendant)
    if next(Overlay.Union) ~= nil and Overlay.Union[string_lower(Descendant.Name)] then
        pcall(Suppress, Descendant)
    end
end

Utility.AddConnection(Workspace.DescendantAdded, OverlayAdded)
Utility.AddConnection(Lighting.DescendantAdded, OverlayAdded)

if PlayerGui then
    Utility.AddConnection(PlayerGui.DescendantAdded, OverlayAdded)
end

task_spawn(function() -- games re-show their overlays, so keep suppressed ones suppressed
    while Overlay.Alive do
        task_wait(0.25)

        for Instance in Overlay.Saved do
            if Instance.Parent and Overlay.Union[string_lower(Instance.Name)] then
                pcall(Suppress, Instance)
            end
        end
    end
end)

do -- one unload path for everything added above
    local BaseUnload = ESP.Unload

    function ESP.Unload()
        Overlay.Alive = false
        pcall(function() RunService:UnbindFromRenderStep("ESP_CameraEffects") end)

        CameraEffects.FOV.Enabled = false
        CameraEffects.ThirdPerson.Enabled = false
        CameraEffects.Stretch.Enabled = false

        local Cam = Workspace.CurrentCamera
        if Cam and SavedFOV then
            pcall(function() Cam.FieldOfView = SavedFOV end)
        end

        if SavedZoom then
            pcall(function()
                Client.CameraMaxZoomDistance = SavedZoom[3]
                Client.CameraMinZoomDistance = SavedZoom[2]
                Client.CameraMaxZoomDistance = SavedZoom[3]
                Client.CameraMode = SavedZoom[1]
            end)
        end

        for Instance, Saved in Overlay.Saved do
            pcall(function() Instance[Saved[1]] = Saved[2] end)
        end

        table_clear(Throwables.Tracked)
        BaseUnload()
    end
end

-- ================================================================
-- Linoria UI
-- ================================================================
local Library = SwiftnoobBridge
local Options = Library.Options
local Toggles = Library.Toggles
local ThemeManager = SwiftnoobNoop
local SaveManager = SwiftnoobNoop

Library.ShowToggleFrameInKeybinds = true
Library.ShowCustomCursor = true
Library.NotifySide = "Right"

local Window = Library:CreateWindow({
    Title = "Visual",
    Center = true,
    AutoShow = true,
    Resizable = true,
    ShowCustomCursor = true,
    NotifySide = "Right",
    TabPadding = 8,
    MenuFadeTime = 0.2,
})

local Tabs = {
    Visual = Window:AddTab("Visual"),
    ["UI Settings"] = Window:AddTab("UI Settings"),
}

local Players_ = ESP.Settings.Players

-- ---- left: ESP -------------------------------------------------
local EspBox = Tabs.Visual:AddLeftGroupbox("ESP")

EspBox:AddToggle("ESPEnabled", {Text = "Enable ESP", Default = false, Callback = function(Value) Players_.Enabled = Value end})
EspBox:AddToggle("ESPBox", {Text = "Box", Default = false, Callback = function(Value) Players_.BoundingBox.Enabled = Value end})
EspBox:AddToggle("ESPNames", {Text = "Names", Default = false, Callback = function(Value) Players_.Name.Enabled = Value end})
EspBox:AddToggle("ESPHealthBar", {Text = "Health Bar", Default = false, Callback = function(Value) Players_.Bars.HealthBar.Enabled = Value end})
EspBox:AddToggle("ESPHealthText", {Text = "Health Text", Default = false, Callback = function(Value) Players_.Bars.HealthBar.Text.Enabled = Value end})
EspBox:AddToggle("ESPDistance", {Text = "Distance", Default = false, Callback = function(Value) Players_.Distance.Enabled = Value end})
EspBox:AddToggle("ESPTeammates", {Text = "Show Teammates", Default = false, Callback = function(Value) Players_.ShowTeammates = Value end})

EspBox:AddSlider("ESPMaxDistance", {
    Text = "Max Distance", Default = 500, Min = 0, Max = 1000, Rounding = 0,
    Callback = function(Value) Players_.MaxDistance = Value end,
})

EspBox:AddToggle("ESPHighlight", {Text = "Highlight", Default = false, Callback = function(Value) Players_.Chams.Enabled = Value end})

EspBox:AddDropdown("ESPHighlightMethod", {
    Text = "Highlight Method", Values = {"Highlight", "Outline", "Fill"}, Default = 1, Multi = false,
    Callback = function(Value) Players_.Chams.Method = Value end,
})

EspBox:AddToggle("ESPSkeleton", {Text = "Skeleton", Default = false, Callback = function(Value) Players_.Skeleton.Enabled = Value end})
EspBox:AddToggle("ESPLookDirection", {Text = "Look Direction", Default = false, Callback = function(Value) Players_.LookDirection.Enabled = Value end})

EspBox:AddSlider("ESPTextSize", {
    Text = "Text Size", Default = 13, Min = 8, Max = 24, Rounding = 0,
    Callback = function(Value) Players_.FontSize = Value end,
})

-- ---- left: camera ----------------------------------------------
local CameraBox = Tabs.Visual:AddLeftGroupbox("Camera Effects")

CameraBox:AddToggle("CamFOV", {Text = "Custom Camera FOV", Default = false, Callback = function(Value) CameraEffects.FOV.Enabled = Value end})
CameraBox:AddSlider("CamFOVValue", {
    Text = "FOV Value", Default = 80, Min = 30, Max = 130, Rounding = 0,
    Callback = function(Value) CameraEffects.FOV.Value = Value end,
})
CameraBox:AddToggle("CamThirdPerson", {Text = "Third Person", Default = false, Callback = function(Value) CameraEffects.ThirdPerson.Enabled = Value end})
CameraBox:AddSlider("CamThirdPersonDistance", {
    Text = "Third Person Distance", Default = 12, Min = 2, Max = 40, Rounding = 0,
    Callback = function(Value) CameraEffects.ThirdPerson.Distance = Value end,
})

local StretchBox = Tabs.Visual:AddLeftGroupbox("Stretched Resolution")

StretchBox:AddToggle("StretchEnabled", {Text = "Stretched Resolution", Default = false, Callback = function(Value) CameraEffects.Stretch.Enabled = Value end})
StretchBox:AddSlider("StretchX", {
    Text = "X Ratio", Default = 100, Min = 10, Max = 100, Rounding = 0,
    Callback = function(Value) CameraEffects.Stretch.X = Value end,
})
StretchBox:AddSlider("StretchY", {
    Text = "Y Ratio", Default = 100, Min = 10, Max = 100, Rounding = 0,
    Callback = function(Value) CameraEffects.Stretch.Y = Value end,
})

-- ---- right: throwables -----------------------------------------
local ThrowBox = Tabs.Visual:AddRightGroupbox("Throwables ESP")

ThrowBox:AddToggle("ThrowEnabled", {
    Text = "Enable Throwables ESP", Default = false,
    Callback = function(Value)
        Throwables.Enabled = Value

        if Value and next(Throwables.Names) == nil then
            Library:Notify("Throwables ESP: type the throwable names below first (game specific, comma separated).", 6)
        end
    end,
}):AddColorPicker("ThrowColor", {
    Default = Throwables.Color, Title = "Throwable color",
    Callback = function(Value) Throwables.Color = Value end,
})

ThrowBox:AddSlider("ThrowMaxDistance", {
    Text = "Max Distance", Default = 500, Min = 0, Max = 1000, Rounding = 0,
    Callback = function(Value) Throwables.MaxDistance = Value end,
})
ThrowBox:AddSlider("ThrowTextSize", {
    Text = "Text Size", Default = 12, Min = 8, Max = 20, Rounding = 0,
    Callback = function(Value) Throwables.TextSize = Value end,
})
ThrowBox:AddInput("ThrowNames", {
    Text = "Throwable names", Default = "", Numeric = false, Finished = true, ClearTextOnFocus = false,
    Placeholder = "name1, name2",
    Tooltip = "Exact Part/Model names, comma separated. Find them with Dex.",
    Callback = function(Value) Throwables.SetNames(Value) end,
})

-- ---- right: colors ---------------------------------------------
local ColorBox = Tabs.Visual:AddRightGroupbox("ESP Colors")

ColorBox:AddLabel("Visible Color"):AddColorPicker("ColorVisible", {
    Default = Players_.StateColors.Visible, Title = "Visible color",
    Callback = function(Value) Players_.StateColors.Visible = Value end,
})
ColorBox:AddLabel("Hidden Color"):AddColorPicker("ColorHidden", {
    Default = Players_.StateColors.Hidden, Title = "Hidden color",
    Callback = function(Value) Players_.StateColors.Hidden = Value end,
})
ColorBox:AddLabel("Teammate Color"):AddColorPicker("ColorTeammate", {
    Default = Players_.StateColors.Teammate, Title = "Teammate color",
    Callback = function(Value) Players_.StateColors.Teammate = Value end,
})

-- ---- right: overlay removals -----------------------------------
local OverlayBox = Tabs.Visual:AddRightGroupbox("Overlay Removals")

local OverlayEntries = {
    {"Flashbang", "No Flashbang Effect"},
    {"Burn", "No Burn Effect"},
    {"ScopeOverlay", "No Scope Overlay"},
    {"ScopeReticle", "No Scope Reticle"},
    {"AdsVignette", "No ADS Vignette"},
    {"MuzzleFlash", "No Muzzle Flash"},
    {"GunTracers", "No Gun Tracers"},
    {"Hitmarker", "No Hitmarker"},
}

for _, Entry in OverlayEntries do
    local Key, Label = Entry[1], Entry[2]

    OverlayBox:AddToggle("Overlay" .. Key, {
        Text = Label, Default = false,
        Callback = function(Value)
            Overlay.Set(Key, Value)

            if Value and next(Overlay.Names[Key]) == nil then
                Library:Notify(Label .. ": type the instance name(s) below first (game specific).", 6)
            end
        end,
    })

    local Dependency = OverlayBox:AddDependencyBox()
    Dependency:AddInput("Overlay" .. Key .. "Names", {
        Text = Label .. " names", Default = "", Numeric = false, Finished = true, ClearTextOnFocus = false,
        Placeholder = "name1, name2",
        Tooltip = "Exact instance names, comma separated. Find them with Dex.",
        Callback = function(Value) Overlay.SetNames(Key, Value) end,
    })
    Dependency:SetupDependencies({{Toggles["Overlay" .. Key], true}})
end

-- ---- UI settings -----------------------------------------------
local MenuGroup = Tabs["UI Settings"]:AddLeftGroupbox("Menu")

MenuGroup:AddToggle("KeybindMenuOpen", {Default = Library.KeybindFrame.Visible, Text = "Open Keybind Menu", Callback = function(Value) Library.KeybindFrame.Visible = Value end})
MenuGroup:AddToggle("ShowCustomCursor", {Text = "Custom Cursor", Default = true, Callback = function(Value) Library.ShowCustomCursor = Value end})
MenuGroup:AddDivider()
MenuGroup:AddLabel("Menu bind"):AddKeyPicker("MenuKeybind", {Default = "RightShift", NoUI = true, Text = "Menu keybind"})
MenuGroup:AddButton("Unload", function() Library:Unload() end)

Library.ToggleKeybind = Options.MenuKeybind

Library:OnUnload(function()
    ESP.Unload()
    Library.Unloaded = true
end)

ThemeManager:SetLibrary(Library)
SaveManager:SetLibrary(Library)
SaveManager:IgnoreThemeSettings()
SaveManager:SetIgnoreIndexes({"MenuKeybind"})
ThemeManager:SetFolder("VisualHub")
SaveManager:SetFolder("VisualHub/esp")

SaveManager:BuildConfigSection(Tabs["UI Settings"])
ThemeManager:ApplyToTab(Tabs["UI Settings"])
SaveManager:LoadAutoloadConfig()

]=]

local SOURCE_Movements = [=[
--!nocheck
-- Rivals Movement (Linoria). Tab layout follows the Korax screenshots.
-- Hooks are instance-level shadows on the MechanicsController singleton:
--   _GetWalkSpeed(self, forSlide)  -> WalkSpeed + Sliding multipliers
--   DoubleJumpRequest(self)        -> Infinite Double Jumps
-- Everything is undone by Library:Unload() / getgenv().RM_Unload().

if getgenv().RM_Unload then pcall(getgenv().RM_Unload) end
if not game:IsLoaded() then game.Loaded:Wait() end

local Players           = game:GetService("Players")
local RunService        = game:GetService("RunService")
local UserInputService  = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace         = game:GetService("Workspace")
local lp = Players.LocalPlayer

-- Build-dependent values. Source: ReplicatedStorage/Modules/CONSTANTS.lua
-- (decompiled dump supplied by the user). Runtime require() wins when it works.
local SOURCES = {
	BASE_JUMPPOWER_FALLBACK = 20, -- CONSTANTS.lua line 115
}

-- ── lifecycle ────────────────────────────────────────────────────────
local dead        = false
local connections = {}
local MC, CONSTANTS            -- MechanicsController instance, CONSTANTS module
local hooked      = false
local lastErr     = nil
local saved       = setmetatable({}, { __mode = "k" }) -- part -> original CanCollide

-- ── UI ───────────────────────────────────────────────────────────────
local Library = SwiftnoobBridge
local Toggles, Options = Library.Toggles, Library.Options

Library.ShowCustomCursor = false
Library.NotifySide = "Right"

local Window = Library:CreateWindow({
	Title = "Rivals Movement",
	Center = true,
	AutoShow = true,
	Resizable = true,
	ShowCustomCursor = false,
	NotifySide = "Right",
	TabPadding = 8,
	MenuFadeTime = 0.2,
	Size = UDim2.fromOffset(520, 380),
})

local Tabs = {
	Movement = Window:AddTab("Movement"),
	Settings = Window:AddTab("UI Settings"),
}

local Move   = Tabs.Movement:AddLeftGroupbox("Movement")
local Flight = Tabs.Movement:AddRightGroupbox("Flight & Strafe")
local Jump   = Tabs.Movement:AddRightGroupbox("Jump")

Move:AddToggle("WalkSpeedToggle", {
	Text = "WalkSpeed", Default = false,
	Tooltip = "Multiplies the game's own walk speed (BASE_WALKSPEED x sprint/item boosts).",
})
Move:AddSlider("WalkSpeedMult", {
	Text = "Walk Speed Multiplier", Default = 2, Min = 1, Max = 10, Rounding = 1,
})
Move:AddToggle("SlideToggle", {
	Text = "Sliding Speed", Default = false,
	Tooltip = "Multiplies slide speed. The game reads it once at slide start.",
})
Move:AddSlider("SlideMult", {
	Text = "Sliding Multiplier", Default = 10, Min = 1, Max = 20, Rounding = 1,
})
Move:AddToggle("JumpPowerToggle", {
	Text = "Jump Power", Default = false,
	Tooltip = "Scales Humanoid.JumpPower. Double jumps scale too (the game uses JumpPower x 1.1).",
})
Move:AddSlider("JumpPowerMult", {
	Text = "Jump Power Multiplier", Default = 2, Min = 1, Max = 10, Rounding = 1,
})
Move:AddToggle("NoclipToggle", {
	Text = "Noclip", Default = false,
	Tooltip = "Turns off collision on your character. Without Flight you will fall through the floor.",
})
Move:AddDivider()
local StatusLabel = Move:AddLabel("Status: loading...", true)

Flight:AddToggle("FlightToggle", {
	Text = "Flight", Default = false,
	Tooltip = "Move with your normal controls. Camera pitch steers up/down. Jump = up, Left Ctrl = down.",
})
Flight:AddSlider("FlightSpeed", {
	Text = "Flight Speed", Default = 100, Min = 1, Max = 500, Rounding = 0,
})
Flight:AddToggle("StrafeToggle", {
	Text = "Auto Strafe", Default = false,
	Tooltip = "While airborne, holding a direction drives you that way at the strafe speed.",
})
Flight:AddSlider("StrafeSpeed", {
	Text = "Auto Strafe Speed", Default = 50, Min = 1, Max = 200, Rounding = 0,
})

Jump:AddToggle("InfDoubleJump", {
	Text = "Infinite Double Jumps", Default = false,
	Tooltip = "Removes the per-item double jump limit. Still respects DisableDoubleJumping.",
})

local MenuGroup = Tabs.Settings:AddLeftGroupbox("Menu")
MenuGroup:AddLabel("Menu bind"):AddKeyPicker("MenuKeybind", { Default = "RightShift", NoUI = true, Text = "Menu keybind" })
MenuGroup:AddButton("Unload", function() Library:Unload() end)
Library.ToggleKeybind = Options.MenuKeybind

-- ── helpers ──────────────────────────────────────────────────────────
local function on(name)
	local t = Toggles[name]
	return t ~= nil and t.Value == true
end

local function num(name, default)
	local o = Options[name]
	if o and type(o.Value) == "number" then return o.Value end
	return default
end

local function getParts()
	local fighter = MC and MC.LocalFighter
	local ent     = fighter and fighter.Entity
	local hum     = ent and ent.Humanoid
	local root    = ent and ent.RootPart
	local model   = ent and ent.Model
	local ch      = lp.Character
	if not hum  then hum  = ch and ch:FindFirstChildOfClass("Humanoid") end
	if not root then root = ch and ch:FindFirstChild("HumanoidRootPart") end
	return hum, root, model or ch
end

local function isAlive()
	if not MC then return false end
	local ok, r = pcall(function() return MC:IsAlive() end)
	return ok and r == true
end

local function baseJump()
	return (CONSTANTS and type(CONSTANTS.BASE_JUMPPOWER) == "number" and CONSTANTS.BASE_JUMPPOWER)
		or SOURCES.BASE_JUMPPOWER_FALLBACK
end

local controls
local function getControls()
	if controls then return controls end
	local ok, c = pcall(function()
		return require(lp.PlayerScripts:WaitForChild("PlayerModule", 5)):GetControls()
	end)
	if ok then controls = c end
	return controls
end

-- Camera-relative input: x = right, z = back (forward is -z). Includes camera pitch.
local function inputVector()
	local c = getControls()
	if c then
		local ok, v = pcall(function() return c:GetMoveVector() end)
		if ok and typeof(v) == "Vector3" then return v end
	end
	return Vector3.zero
end

local function yawBasis(cam)
	local look = cam.CFrame.LookVector
	local f = Vector3.new(look.X, 0, look.Z)
	if f.Magnitude < 1e-3 then
		local u = cam.CFrame.UpVector
		f = Vector3.new(u.X, 0, u.Z)
	end
	if f.Magnitude < 1e-3 then return CFrame.identity end
	return CFrame.lookAt(Vector3.zero, f.Unit)
end

local function restoreCollisions()
	for part, was in pairs(saved) do
		if part.Parent then pcall(function() part.CanCollide = was end) end
		saved[part] = nil
	end
end

local function restoreJump()
	local hum = getParts()
	if hum then pcall(function() hum.JumpPower = baseJump() end) end
	if MC then pcall(function() MC._original_jump_power = nil end) end
end

-- ── per-frame logic ──────────────────────────────────────────────────
local function onStepped()
	if not on("NoclipToggle") then return end
	local _, _, model = getParts()
	if not model then return end
	for _, p in ipairs(model:GetDescendants()) do
		if p:IsA("BasePart") then
			if saved[p] == nil then saved[p] = p.CanCollide end
			if p.CanCollide then p.CanCollide = false end
		end
	end
end

local function onHeartbeat()
	if not MC then return end
	local hum, root = getParts()
	if not (hum and root) or not isAlive() then return end

	if on("JumpPowerToggle") then
		hum.UseJumpPower = true
		hum.JumpPower = baseJump() * num("JumpPowerMult", 1)
	end

	local cam = Workspace.CurrentCamera
	if not cam then return end

	if on("FlightToggle") then
		local mv = inputVector()
		local dir = cam.CFrame:VectorToWorldSpace(mv)
		local vert = 0
		if not UserInputService:GetFocusedTextBox() then
			if hum.Jump or UserInputService:IsKeyDown(Enum.KeyCode.Space) then vert = vert + 1 end
			if UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) then vert = vert - 1 end
		end
		local v = dir + Vector3.new(0, vert, 0)
		if v.Magnitude > 1 then v = v.Unit end
		root.AssemblyLinearVelocity = v * num("FlightSpeed", 100)
	elseif on("StrafeToggle") then
		local grounded = true
		local ok, g = pcall(function() return MC.LocalFighter:IsGrounded() end)
		if ok then grounded = g == true end
		if not grounded then
			local mv = inputVector()
			local flat = Vector3.new(mv.X, 0, mv.Z)
			if flat.Magnitude > 0.01 then
				local world = yawBasis(cam):VectorToWorldSpace(flat.Unit)
				local sp = num("StrafeSpeed", 50)
				local cur = root.AssemblyLinearVelocity
				root.AssemblyLinearVelocity = Vector3.new(world.X * sp, cur.Y, world.Z * sp)
			end
		end
	end
end

local function guarded(fn)
	return function(...)
		local ok, err = pcall(fn, ...)
		if not ok then lastErr = tostring(err) end
	end
end

connections[#connections + 1] = RunService.Stepped:Connect(guarded(onStepped))
connections[#connections + 1] = RunService.Heartbeat:Connect(guarded(onHeartbeat))

-- ── restore on toggle-off ────────────────────────────────────────────
Toggles.JumpPowerToggle:OnChanged(function()
	if not Toggles.JumpPowerToggle.Value then restoreJump() end
end)
Toggles.NoclipToggle:OnChanged(function()
	if not Toggles.NoclipToggle.Value then restoreCollisions() end
end)

-- ── hooks (installed once MechanicsController resolves) ──────────────
local function installHooks()
	local origWalk = MC._GetWalkSpeed
	local origDJ   = MC.DoubleJumpRequest
	local origJump = MC.Jump
	if type(origWalk) ~= "function" or type(origDJ) ~= "function" or type(origJump) ~= "function" then
		return false, "MechanicsController methods not found"
	end

	rawset(MC, "_GetWalkSpeed", function(self, forSlide)
		local v = origWalk(self, forSlide)
		if type(v) ~= "number" then return v end
		if forSlide then
			if on("SlideToggle") then v = v * num("SlideMult", 1) end
		elseif on("WalkSpeedToggle") then
			v = v * num("WalkSpeedMult", 1)
		end
		return v
	end)

	rawset(MC, "DoubleJumpRequest", function(self)
		if on("InfDoubleJump") then
			local okc, can = pcall(function()
				local f = self.LocalFighter
				return f ~= nil and self:IsAlive() == true and not f:IsGrounded() and not f:Get("DisableDoubleJumping")
			end)
			if okc and can then return self:DoubleJump() end
		end
		return origDJ(self)
	end)

	-- MechanicsController.Jump caches Humanoid.JumpPower into _original_jump_power on the
	-- first jump and then rewrites JumpPower from that cache on every jump, which erased
	-- the per-frame write. Seed the cache so the game's own write carries the multiplier.
	rawset(MC, "Jump", function(self, ...)
		if on("JumpPowerToggle") then
			self._original_jump_power = baseJump() * num("JumpPowerMult", 1)
		end
		return origJump(self, ...)
	end)

	hooked = true
	return true
end

task.spawn(function()
	local ps = lp:WaitForChild("PlayerScripts", 30)
	local controllers = ps and ps:WaitForChild("Controllers", 30)
	local mod = controllers and controllers:WaitForChild("MechanicsController", 30)
	if dead then return end
	local ok, res = pcall(require, mod)
	if not ok or type(res) ~= "table" then
		StatusLabel:SetText("Status: MechanicsController not found")
		return
	end
	MC = res
	local okC, consts = pcall(function() return require(ReplicatedStorage.Modules.CONSTANTS) end)
	if okC and type(consts) == "table" then CONSTANTS = consts end
	local okH, why = installHooks()
	StatusLabel:SetText(okH and "Status: ready" or ("Status: " .. tostring(why)))
end)

task.spawn(function()
	while not dead do
		task.wait(1)
		if lastErr then
			pcall(function() StatusLabel:SetText("Status: error - " .. lastErr) end)
			lastErr = nil
		end
	end
end)

-- ── mobile show/hide button (UI plumbing) ────────────────────────────
-- Separate floating menu removed; use the Swiftnoob window toggle.

-- ── unload ───────────────────────────────────────────────────────────
Library:OnUnload(function()
	dead = true
	for _, c in ipairs(connections) do pcall(function() c:Disconnect() end) end
	table.clear(connections)
	if MC and hooked then
		pcall(rawset, MC, "_GetWalkSpeed", nil)
		pcall(rawset, MC, "DoubleJumpRequest", nil)
		pcall(rawset, MC, "Jump", nil)
	end
	restoreCollisions()
	restoreJump()
	-- no secondary UI to destroy
	getgenv().RM_Unload = nil
	Library.Unloaded = true
end)

getgenv().RM_Unload = function() Library:Unload() end

]=]

local SOURCE_Spoof = [=[
-- Rivals spoof tab. Client-side visuals only: no remotes fired, no metamethod hooks.
-- source: your ReplicatedStorage/StarterPlayer dump dated 2026-11-28
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local Http = game:GetService("HttpService")
local LP = Players.LocalPlayer

local env = (getgenv and getgenv()) or _G
if env.SpoofUnload then env.SpoofUnload() end

local off = {
    teamRole = 816494002, -- CONSTANTS.PRIVATE_TEAM_GROUP_ROLE_ID
    keyImage = "rbxassetid://17860673529",
    controls = { MouseKeyboard = "17136633356", Touch = "17136633510", Gamepad = "17136633629", VR = "17136765745" },
    centered = { MouseKeyboard = "88012714630436", Touch = "113510944677126", Gamepad = "110291144710849", VR = "99115398611290" },
}

local function try(f, ...)
    local ok, a = pcall(f, ...)
    if ok then return a end
end
local function mod(name)
    return try(function() return require(RS.Modules[name]) end)
end
local EventLib, DuelLib, SeasonLib = mod("EventLibrary"), mod("DuelLibrary"), mod("SeasonLibrary")

-- key, label, default value (nil = plain toggle), local only
local FIELDS = {
    { "Name", "Name", "Player" },
    { "Display", "Display Name", "Player" },
    { "Avatar", "Avatar (user or id)", "Roblox" },
    { "Level", "Level", "500" },
    { "Streak", "Winstreak", "100" },
    { "ELO", "Ranked ELO", "2000" },
    { "LBRank", "Leaderboard Rank", "1" },
    { "CWins", "Casual Wins", "5000" },
    { "RWins", "Ranked Wins", "1000" },
    { "CPct", "Casual Win %", "90" },
    { "RPct", "Ranked Win %", "90" },
    { "Map", "Favorite Map", "Arena" },
    { "Status", "Nametag Status (Prime/Contraband)", "Contraband" },
    { "Influencer", "Influencer" },
    { "Employee", "Roblox Employee" },
    { "Team", "Nosniy Games Team" },
    { "Ping", "Ping", "20", true },
    { "Keys", "Keys", "9999", true },
    { "Event", "Event Currency", "9999", true },
    { "Device", "Device (Touch/MouseKeyboard/Gamepad/VR)", "MouseKeyboard", true },
}

local cfg = { Local = { on = false, f = {} }, Other = { on = false, f = {} } }
for _, side in pairs(cfg) do
    for _, d in ipairs(FIELDS) do side.f[d[1]] = { on = false, v = d[3] or "" } end
end

local conns, alive = {}, true
local function bind(sig, fn)
    local c = sig:Connect(fn)
    table.insert(conns, c)
    return c
end

local function side(plr) return plr == LP and cfg.Local or cfg.Other end
local function val(plr, key)
    local s = side(plr)
    if not (alive and s.on) then return end
    local f = s.f[key]
    if f.on and f.v ~= "" then return f.v end
    if key == "Display" then
        local n = s.f.Name
        if n.on and n.v ~= "" then return n.v end
    elseif not f.on then
        return
    end
    if key == "Influencer" or key == "Employee" or key == "Team" then return true end
end
local realDisplay = {} -- [player] = original DisplayName
local lastFake -- last DisplayName written to the local player
local function displayOf(p)
    if not p then return "" end
    return realDisplay[p] or p.DisplayName or p.Name or ""
end
local function num(plr, key)
    local value = val(plr, key)
    if value == nil or value == "" then return nil end
    return tonumber(value)
end
local function pretty(n)
    local s = tostring(n)
    repeat
        local k
        s, k = s:gsub("^(-?%d+)(%d%d%d)", "%1,%2")
    until k == 0
    return s
end

------------------------------------------------------------ avatar ids
local idCache = {}
local function avatarId(plr)
    local v = val(plr, "Avatar")
    if not v or v == "" then return end
    if tonumber(v) then return tonumber(v) end
    if idCache[v] == nil then
        idCache[v] = false
        idCache[v] = try(function() return Players:GetUserIdFromNameAsync(v) end) or false
    end
    return idCache[v] or nil
end

------------------------------------------------------------ attributes + leaderstats
local attrStore = {} -- [player][attr] = { orig, applied }

local function wanted(plr, attr, orig)
    if attr == "Level" then return num(plr, "Level") end
    if attr == "StatisticDuelsWinStreak" then return num(plr, "Streak") end
    if attr == "DisplayELO" then return num(plr, "ELO") end
    if attr == "PlayerStatus" then
        local v = val(plr, "Status")
        if v == "Prime" or v == "Contraband" then return v end
    end
    if attr == "IsInfluencer" and val(plr, "Influencer") then return true end
    if attr == "IsRobloxEmployee" and val(plr, "Employee") then return true end
    if attr == "GroupRoleIDs" and val(plr, "Team") then
        local ids = try(function() return Http:JSONDecode(orig) end) or {}
        if not table.find(ids, off.teamRole) then table.insert(ids, off.teamRole) end
        return Http:JSONEncode(ids)
    end
end

local ATTRS = { "Level", "StatisticDuelsWinStreak", "DisplayELO", "PlayerStatus", "IsInfluencer", "IsRobloxEmployee", "GroupRoleIDs" }

local function syncAttr(plr, attr)
    local store = attrStore[plr]
    if not store then return end
    local rec = store[attr]
    local cur = plr:GetAttribute(attr)
    if not rec then
        rec = { orig = cur }
        store[attr] = rec
    elseif rec.applied == nil or cur ~= rec.applied then
        rec.orig = cur
    end
    local w = wanted(plr, attr, rec.orig)
    if w ~= nil then
        rec.applied = w
        if cur ~= w then plr:SetAttribute(attr, w) end
    elseif rec.applied ~= nil then
        rec.applied = nil
        plr:SetAttribute(attr, rec.orig)
    end
end

local statStore = setmetatable({}, { __mode = "k" })
local STATS = { ["Level"] = "Level", ["Win Streak"] = "Streak", ["Current ELO"] = "ELO" }

local function syncStat(plr, obj)
    local key = STATS[obj.Name]
    if not key or not obj:IsA("ValueBase") then return end
    local rec = statStore[obj]
    if not rec then
        rec = { orig = obj.Value }
        statStore[obj] = rec
        bind(obj:GetPropertyChangedSignal("Value"), function() syncStat(plr, obj) end)
    elseif rec.applied == nil or obj.Value ~= rec.applied then
        rec.orig = obj.Value
    end
    local w = num(plr, key)
    if w then
        rec.applied = w
        if obj.Value ~= w then obj.Value = w end
    elseif rec.applied ~= nil then
        rec.applied = nil
        obj.Value = rec.orig
    end
end

local function syncPlayer(plr)
    if plr == LP and realDisplay[plr] then
        local fake = val(plr, "Display")
        if fake then lastFake = fake end
        local target = fake or realDisplay[plr]
        if plr.DisplayName ~= target then pcall(function() plr.DisplayName = target end) end
    end
    for _, a in ipairs(ATTRS) do syncAttr(plr, a) end
    local folder = plr:FindFirstChild("CustomLeaderstats")
    if folder then
        for _, o in ipairs(folder:GetChildren()) do syncStat(plr, o) end
    end
end

------------------------------------------------------------ GUI text / image rewriting
local records = setmetatable({}, { __mode = "k" }) -- [inst][prop] = { orig, applied }

local function raw(inst, prop)
    local r = records[inst] and records[inst][prop]
    if r then return r.orig end
    return inst[prop]
end

local function esc(s) return (s:gsub("%p", "%%%0")) end
local function replaceWord(text, find, token)
    if find == "" then return text end
    local out, i = "", 1
    while true do
        local a, b = text:find(esc(find), i)
        if not a then return out .. text:sub(i) end
        local edge = not text:sub(a - 1, a - 1):match("^[%w_]$") or a == 1
        edge = edge and not text:sub(b + 1, b + 1):match("^[%w_]$")
        out = out .. text:sub(i, a - 1) .. (edge and token or text:sub(a, b))
        i = b + 1
    end
end

local function renameText(text)
    local subs = {}
    local function sub(find, repl)
        if not repl or repl == "" or find == "" then return end
        local token = "\1" .. string.char(#subs + 65) .. "\2"
        local new = replaceWord(text, find, token)
        if new ~= text then
            text = new
            table.insert(subs, repl)
        end
    end
    for _, p in ipairs(Players:GetPlayers()) do
        local n = val(p, "Name")
        if n and n ~= "" then sub("@" .. p.Name, "@" .. n) end
        local shown = val(p, "Display") or displayOf(p)
        if p == LP and lastFake then sub(lastFake, shown) end
        sub(displayOf(p), shown)
        sub(p.Name, n)
    end
    return (text:gsub("\1(.)\2", function(c) return subs[c:byte() - 64] end))
end

-- which player does this widget belong to
local function ownerOf(inst)
    local node = inst.Parent
    for _ = 1, 4 do
        if not node then return end
        for _, key in ipairs({ "Username", "DisplayName", "PlayerTitle" }) do
            local label = node:FindFirstChild(key, true)
            if label and label:IsA("TextLabel") then
                local t = raw(label, "Text")
                for _, p in ipairs(Players:GetPlayers()) do
                    if t == "@" .. p.Name or (key ~= "Username" and (t:find(displayOf(p), 1, true) == 1 or t:find(p.DisplayName, 1, true) == 1)) then
                        return p
                    end
                end
            end
        end
        node = node.Parent
    end
end

local function profileOwner(inst)
    local node = inst.Parent
    for _ = 1, 4 do
        if not node then return end
        local user = node:FindFirstChild("Username")
        if user and node:FindFirstChild("Bragging") then
            local name = raw(user, "Text"):sub(2)
            return Players:FindFirstChild(name)
        end
        node = node.Parent
    end
end

local function textRule(inst, orig)
    local name, parent = inst.Name, inst.Parent
    local pname = parent and parent.Name
    if pname == "Level" or pname == "Streak" or pname == "Rank" then
        local p = profileOwner(inst)
        if p then
            if pname == "Level" and name == "Value" and num(p, "Level") then return pretty(num(p, "Level")) end
            if pname == "Streak" and name == "Value" and num(p, "Streak") then return pretty(num(p, "Streak")) end
            if pname == "Rank" and name == "Title" then
                if num(p, "LBRank") then return "#" .. num(p, "LBRank") end
                local elo = num(p, "ELO")
                if elo and SeasonLib then
                    local r = try(function() return SeasonLib:GetRank(elo, p.UserId) end)
                    if type(r) == "string" then return r end
                end
            end
        end
    end
    if (pname == "Casual" or pname == "Ranked") and (name == "Wins" or name == "WinPercent") then
        local p = profileOwner(inst)
        local prefix = pname == "Casual" and "C" or "R"
        if p and name == "Wins" and num(p, prefix .. "Wins") then return pretty(num(p, prefix .. "Wins")) end
        if p and name == "WinPercent" and num(p, prefix .. "Pct") then return num(p, prefix .. "Pct") .. "%" end
    end
    if name == "Ping" and parent and parent:FindFirstChild("DisplayName") and num(LP, "Ping") then
        return tostring(num(LP, "Ping"))
    end
    local icon = name == "Title" and parent and parent:FindFirstChild("Icon")
    local inner = icon and icon:FindFirstChild("Icon")
    if inner then
        local eventImage = EventLib and EventLib.EVENT_DETAILS.CURRENCY_IMAGE
        if inner.Image == off.keyImage and num(LP, "Keys") then return pretty(num(LP, "Keys")) end
        if inner.Image == eventImage and num(LP, "Event") then return pretty(num(LP, "Event")) end
    end
    return renameText(orig)
end

local function imageRule(inst, orig)
    if inst.Name == "MostPlayedMap" then
        local p = profileOwner(inst)
        local m = p and val(p, "Map")
        if m and DuelLib and DuelLib.Maps[m] then return DuelLib.Maps[m].Image end
    end
    for _, set in ipairs({ off.controls, off.centered }) do
        for _, id in pairs(set) do
            if orig == "rbxassetid://" .. id then
                local p = ownerOf(inst) or profileOwner(inst)
                local d = p == LP and val(LP, "Device")
                if d and set[d] then return "rbxassetid://" .. set[d] end
                return orig
            end
        end
    end
    if orig:find("thumb") then
        for _, p in ipairs(Players:GetPlayers()) do
            local id = avatarId(p)
            if id then
                local new, n = orig:gsub("([Ii]d=)" .. p.UserId .. "%f[%D]", "%1" .. id)
                if n > 0 then return new end
            end
        end
    end
    return orig
end

local function visibleRule(inst, orig)
    local bragging = inst.Parent and inst.Parent.Name == "Bragging"
    if bragging then
        local p = profileOwner(inst)
        local n = p and num(p, "Streak")
        if n then return n > 0 end
    end
    return orig
end

local function update(inst, prop, rule)
    local rec = records[inst][prop]
    local cur = inst[prop]
    if cur ~= rec.applied then rec.orig = cur end
    local ok, new = pcall(rule, inst, rec.orig)
    if not ok then return end
    rec.applied = new
    if cur ~= new then inst[prop] = new end
end

local function propsOf(inst)
    if inst:IsA("TextLabel") or inst:IsA("TextButton") then return "Text", textRule end
    if inst:IsA("ImageLabel") or inst:IsA("ImageButton") then
        if inst.Name == "Streak" then return "Visible", visibleRule end
        return "Image", imageRule
    end
    if inst.Name == "Streak" and inst:IsA("Frame") then return "Visible", visibleRule end
end

local function track(inst)
    local prop, rule = propsOf(inst)
    if not prop or records[inst] then return end
    records[inst] = { [prop] = { orig = inst[prop], applied = inst[prop] } }
    bind(inst:GetPropertyChangedSignal(prop), function()
        if alive then update(inst, prop, rule) end
    end)
    task.defer(update, inst, prop, rule)
end

local function repaint()
    for inst, props in pairs(records) do
        for prop in pairs(props) do
            local _, rule = propsOf(inst)
            if rule then update(inst, prop, rule) end
        end
    end
end

------------------------------------------------------------ character appearance
local worn = {} -- [player] = { char, id, added, removed }

local function undress(plr)
    local w = worn[plr]
    if not w then return end
    worn[plr] = nil
    for _, o in ipairs(w.added) do o:Destroy() end
    if w.char.Parent then
        for _, o in ipairs(w.removed) do try(function() o.Parent = w.char end) end
    end
end

local function isLook(o)
    return o:IsA("Accessory") or o:IsA("Shirt") or o:IsA("Pants") or o:IsA("ShirtGraphic") or o:IsA("BodyColors")
end

local function dress(plr)
    local char, id = plr.Character, avatarId(plr)
    local w = worn[plr]
    if w and (w.char ~= char or w.id ~= id) then
        undress(plr)
        w = nil
    end
    if w or not id or not char or not char:FindFirstChild("HumanoidRootPart") then return end
    local model = try(function() return Players:GetCharacterAppearanceAsync(id) end)
    if not model or plr.Character ~= char or worn[plr] then return end
    w = { char = char, id = id, added = {}, removed = {} }
    worn[plr] = w
    for _, o in ipairs(char:GetChildren()) do
        if isLook(o) then
            table.insert(w.removed, o)
            o.Parent = nil
        end
    end
    for _, o in ipairs(model:GetChildren()) do
        if isLook(o) then
            table.insert(w.added, o)
            local handle = o:IsA("Accessory") and o:FindFirstChild("Handle")
            local att = handle and handle:FindFirstChildOfClass("Attachment")
            local target
            if att then
                for _, d in ipairs(char:GetDescendants()) do
                    if d:IsA("Attachment") and d.Name == att.Name and d.Parent:IsA("BasePart") then target = d break end
                end
            end
            if handle then
                handle.Anchored, handle.CanCollide, handle.CanQuery, handle.Massless = false, false, false, true
                if target then
                    local weld = Instance.new("Weld")
                    weld.Part0, weld.Part1 = target.Parent, handle
                    weld.C0, weld.C1 = target.CFrame, att.CFrame
                    weld.Parent = handle
                end
            end
            if not handle or target then o.Parent = char end
        end
    end
end

local function applyAll()
    for _, p in ipairs(Players:GetPlayers()) do
        syncPlayer(p)
        task.spawn(dress, p)
    end
    repaint()
end

local function addPlayer(p)
    attrStore[p] = {}
    realDisplay[p] = p.DisplayName
    for _, a in ipairs(ATTRS) do
        bind(p:GetAttributeChangedSignal(a), function()
            if alive then syncAttr(p, a) end
        end)
    end
    bind(p.CharacterAdded, function()
        task.wait(1.5)
        if alive then dress(p) end
    end)
    syncPlayer(p)
    task.spawn(dress, p)
end

------------------------------------------------------------ UI (LinoriaLib)
local Library = SwiftnoobBridge
local ThemeManager = SwiftnoobNoop
local SaveManager = SwiftnoobNoop
local Toggles = Library.Toggles

local Window = Library:CreateWindow({ Title = "Spoof", Center = true, AutoShow = true, Resizable = true,
    ShowCustomCursor = false, TabPadding = 8, MenuFadeTime = 0.2 })
local Tabs = { Spoof = Window:AddTab("Spoof"), Settings = Window:AddTab("UI Settings") }

local queued = 0
local function queueApply()
    queued = queued + 1
    local mine = queued
    task.delay(0.3, function()
        if alive and mine == queued then applyAll() end
    end)
end

local maps = {}
if DuelLib then
    for name in pairs(DuelLib.Maps) do
        if type(name) == "string" then table.insert(maps, name) end
    end
    table.sort(maps)
end
if #maps == 0 then maps = { "Arena" } end
local CHOICES = {
    Status = { "Prime", "Contraband" },
    Map = maps,
    Device = { "MouseKeyboard", "Touch", "Gamepad", "VR" },
}
local DIVIDE_BEFORE = { Name = true, Level = true, Status = true, Ping = true }

local function build(key, box)
    local s = cfg[key]
    local p = key == "Local" and "L_" or "O_"
    box:AddToggle(p .. "Enable", { Text = "Enable Spoof", Default = false,
        Callback = function(v) s.on = v queueApply() end })
    for _, d in ipairs(FIELDS) do
        local id, label, default = d[1], d[2]:gsub(" %b()", ""), d[3]
        if not (d[4] and key == "Other") then
            local f = s.f[d[1]]
            if DIVIDE_BEFORE[id] then box:AddDivider() end
            box:AddToggle(p .. id, { Text = label, Default = false,
                Callback = function(v) f.on = v queueApply() end })
            if default then
                local dep = box:AddDependencyBox()
                local function set(v) f.v = v or "" queueApply() end
                if CHOICES[id] then
                    local index = table.find(CHOICES[id], default) or 1
                    f.v = CHOICES[id][index]
                    dep:AddDropdown(p .. id .. "V", { Values = CHOICES[id], Default = index, Text = d[2], Callback = set })
                else
                    dep:AddInput(p .. id .. "V", { Default = default, Text = d[2], Finished = false, Callback = set })
                end
                dep:SetupDependencies({ { Toggles[p .. id], true } })
            end
        end
    end
end
build("Local", Tabs.Spoof:AddLeftGroupbox("Local Player Spoof"))
build("Other", Tabs.Spoof:AddRightGroupbox("Other Players Spoof"))

local Menu = Tabs.Settings:AddLeftGroupbox("Menu")
Menu:AddLabel("Menu bind"):AddKeyPicker("MenuKeybind", { Default = "Insert", NoUI = true, Text = "Menu keybind" })
Menu:AddButton("Unload", function() Library:Unload() end)
Library.ToggleKeybind = Library.Options.MenuKeybind

local function unload()
    if not alive then return end
    alive = false
    applyAll() -- every rule now returns originals
    for p in pairs(worn) do undress(p) end
    for _, c in ipairs(conns) do c:Disconnect() end
    env.SpoofUnload = nil
end
env.SpoofUnload = function()
    unload()
    Library:Unload()
end
Library:OnUnload(unload)
bind(UIS.InputBegan, function(i, typing)
    if not typing and i.KeyCode == Enum.KeyCode.End then Library:Unload() end
end)

------------------------------------------------------------ boot
for _, p in ipairs(Players:GetPlayers()) do addPlayer(p) end
bind(Players.PlayerAdded, addPlayer)
bind(Players.PlayerRemoving, function(p)
    undress(p)
    attrStore[p] = nil
    realDisplay[p] = nil
end)
for _, root in ipairs({ LP:WaitForChild("PlayerGui"), workspace }) do
    bind(root.DescendantAdded, track)
    for _, d in ipairs(root:GetDescendants()) do track(d) end
end
-- leaderstat folders and late-loading characters
task.spawn(function()
    while alive do
        task.wait(3)
        if alive then
            for _, p in ipairs(Players:GetPlayers()) do
                syncPlayer(p)
                task.spawn(dress, p)
            end
        end
    end
end)

ThemeManager:SetLibrary(Library)
SaveManager:SetLibrary(Library)
SaveManager:IgnoreThemeSettings()
SaveManager:SetIgnoreIndexes({ "MenuKeybind" })
ThemeManager:SetFolder("SpoofTab")
SaveManager:SetFolder("SpoofTab/rivals")
SaveManager:BuildConfigSection(Tabs.Settings)
ThemeManager:ApplyToTab(Tabs.Settings)
SaveManager:LoadAutoloadConfig()

]=]

local function SwiftnoobLoadAll()
    local order = {
        {"Aimbot", SOURCE_Aimbot, "Combat"},
        {"SilentAim", SOURCE_SilentAim, "Combat"},
        {"Triggerbot", SOURCE_Triggerbot, "Combat"},
        {"WeaponMods", SOURCE_WeaponMods, "Combat"},
        {"Ragebot", SOURCE_Ragebot, "Combat"},
        {"Visuals", SOURCE_Visuals, "Visuals"},
        {"Movements", SOURCE_Movements, "Movements"},
        {"Spoof", SOURCE_Spoof, "Spoof"},
        {"Automation", SOURCE_Automation, "Automation"},
    }
    for _, item in ipairs(order) do
        task.spawn(function() SwiftnoobRunModule(item[1], item[2], item[3]) end)
    end
    task.spawn(function() SwiftnoobRunModule("SkinChanger", SOURCE_SkinChanger, "Combat") end)
end

SwiftnoobLoadAll()

-- Combat controls: bind to the modules after their initialization.
task.spawn(function()
    local readyDeadline = os.clock() + 20
    while os.clock() < readyDeadline do
        if SwiftnoobModules.Aimbot and SwiftnoobModules.SilentAim and SwiftnoobModules.Triggerbot and SwiftnoobModules.WeaponMods and SwiftnoobModules.Ragebot then break end
        task.wait(0.2)
    end
    local function module(name) return SwiftnoobModules[name] end
    local m = module("Aimbot")
    if m and m.Settings then
        local s = m.Settings
        addToggle(AimSection, "Enable Aimbot", s, "Aimbot", false, m.Refresh)
        addToggle(AimSection, "Team Check", s, "TeamCheck", true)
        addToggle(AimSection, "Wall Check", s, "WallCheck", true)
        addToggle(AimSection, "FOV Circle (Independent)", s, "ShowFOV", false, m.Refresh)
        addSlider(AimSection, "FOV", s, "FOV", 20, 500, 150, 1, m.Refresh)
        addDropdown(AimSection, "Aim Mode", s, "AimMode", {"Lock", "Linear", "AI", "Spring"}, "Linear")
        addSlider(AimSection, "Aim Speed", s, "Speed", 0.01, 1, 0.1, 0.01)
        addSlider(AimSection, "Max Distance", s, "MaxDistance", 100, 5000, 2500, 1)
        addDropdown(AimSection, "Aim Part", s, "AimPart", {"Head", "HumanoidRootPart", "UpperTorso"}, "Head")
    else AimSection:Paragraph({Name="Aimbot status", Content="Module failed to initialize. Check executor/game module support."}) end

    m = module("SilentAim")
    if m and m.Settings then
        local s = m.Settings
        addToggle(SilentSection, "Enable Silent Aim", s, "Enabled", false, m.Refresh)
        addToggle(SilentSection, "Team Check", s, "TeamCheck", true)
        addToggle(SilentSection, "Wall Check", s, "WallCheck", true)
        addToggle(SilentSection, "FOV Circle (Independent)", s, "ShowFOV", false, m.Refresh)
        addToggle(SilentSection, "Skip Invincible", s, "SkipInvincible", true)
        addSlider(SilentSection, "FOV", s, "FOV", 30, 600, 180, 1, m.Refresh)
        addSlider(SilentSection, "Hit Chance", s, "HitChance", 1, 100, 100, 1)
        addDropdown(SilentSection, "Hit Part", s, "HitPart", {"ClosestToCrosshair", "Highest"}, "ClosestToCrosshair")
    else SilentSection:Paragraph({Name="Silent Aim status", Content="Module failed to initialize. Check executor/game module support."}) end

    m = module("Triggerbot")
    if m and m.Settings then
        local s = m.Settings
        addToggle(TriggerSection, "Enable Triggerbot", s, "Enabled", false)
        addToggle(TriggerSection, "Only While Scoped", s, "OnlyWhileScoped", false)
        addToggle(TriggerSection, "Hit NPCs", s, "HitNPCs", true)
        addToggle(TriggerSection, "Team Check", s, "TeamCheck", true)
        addToggle(TriggerSection, "Wall Check", s, "WallCheck", true)
        addSlider(TriggerSection, "Reaction Delay", s, "ReactionDelay", 0, 1, 0, 0.01)
        addSlider(TriggerSection, "Release Delay", s, "ReleaseDelay", 0, 1, 0, 0.01)
        addDropdown(TriggerSection, "Target Part", s, "Target", {"Any", "Head", "Body"}, "Any")
    else TriggerSection:Paragraph({Name="Triggerbot status", Content="Module failed to initialize. Check executor/game module support."}) end

    m = module("Ragebot")
    if m and m.Settings then
        local s = m.Settings
        addToggle(RageSection, "Enable Ragebot", s, "Enabled", false)
        addToggle(RageSection, "Prioritize Hackers", s, "PrioritizeHackers", true)
        addSlider(RageSection, "Stability", s, "Stability", 0.1, 5, 1.5, 0.1)
        addSlider(RageSection, "Shoot Frames", s, "ShootFrames", 1, 10, 1, 1)
        addToggle(RageSection, "Use Primary", s, "WeaponPrimary", true)
        addToggle(RageSection, "Use Secondary", s, "WeaponSecondary", true)
        addToggle(RageSection, "Use Melee", s, "WeaponMelee", true)
        addDropdown(RageSection, "On Empty", s, "OnEmpty", {"SwapOrReload", "Reload"}, "SwapOrReload")
        addDropdown(RageSection, "Evasion Mode", s, "EvasionMode", {"Off", "Random", "ProjectileBreaker", "Translocate"}, "Random")
        addSlider(RageSection, "Translocate Offset", s, "TranslocateOffset", -20, 20, -5, 0.5)
        addSlider(RageSection, "Base Radius", s, "RandomBaseRadius", 1000, 100000000, 100000000, 1000)
        addSlider(RageSection, "Random Range", s, "RandomRadiusFactor", 0.1, 5, 1, 0.1)
        addToggle(RageSection, "Anchor From Character", s, "RandomAnchorFromCharacter", false)
    else RageSection:Paragraph({Name="Ragebot status", Content="Module failed to initialize. Check executor/game module support."}) end

    m = module("WeaponMods")
    if m and m.Settings then
        local s = m.Settings
        addToggle(WeaponSection, "No Bullet Spread", s, "NoSpread", false)
        addToggle(WeaponSection, "Rapid Fire", s, "RapidFire", false)
        addSlider(WeaponSection, "Rapid Fire Multiplier", s, "RapidMult", 1, 10, 3, 1)
        addToggle(WeaponSection, "No Scythe Cooldown", s, "NoScytheCD", false)
        addToggle(WeaponSection, "Team Check", s, "TeamCheck", true)
    else WeaponSection:Paragraph({Name="Weapon Mods status", Content="Module failed to initialize. Check executor/game module support."}) end

    SkinSection:Paragraph({Name="Cosmetics", Content="The supplied cosmetics module initializes in the background. Use these actions after it finishes loading."})
    SkinSection:Button({Name="Start / Reload Skin Changer", Callback=function() local skin = module("SkinChanger"); if skin and skin.Start then skin.Start() else warn("[Swiftnoob] Skin changer is still initializing") end end})
    SkinSection:Button({Name="Disable Skin Changer", Callback=function() local skin = module("SkinChanger"); if skin and skin.Unload then skin.Unload() end end})
end)

local SettingsSection = SwiftnoobSection("Settings", "General", "Swiftnoob")
SettingsSection:Paragraph({Name="Swiftnoob", Content="Single-window Rivals UI. Touch devices use responsive scaling; PC uses mouse and keyboard."})
SettingsSection:Slider({Name="UI Scale", Min=0.75, Max=1.25, Default=1, Float=0.05, Callback=function(v) evenesce:SetUIScale(v) end})

-- Named config manager. Configs include UI flags and the selected theme.
local selectedConfigName = "default"
SettingsSection:Textbox({Name="Config name", Default=selectedConfigName, Placeholder="Enter config name", Callback=function(value)
    selectedConfigName = tostring(value or "")
end})
local function getConfigPath()
    local safe = selectedConfigName:gsub("[^%w_%-]", "")
    if safe == "" then return nil end
    return evenesce.ConfigFolder .. "/" .. safe .. ".json"
end
SettingsSection:Button({Name="Save config", Callback=function()
    local path = getConfigPath()
    if not path or not (writefile and isfolder) then return end
    pcall(function()
        if not isfolder(evenesce.Directory) then makefolder(evenesce.Directory) end
        if not isfolder(evenesce.ConfigFolder) then makefolder(evenesce.ConfigFolder) end
        writefile(path, evenesce:GetConfig())
        evenesce:Notification({Title="Configs", Content="Saved " .. selectedConfigName, Duration=3})
    end)
end})
SettingsSection:Button({Name="Load config", Callback=function()
    local path = getConfigPath()
    if not path or not (isfile and readfile) or not isfile(path) then return end
    local ok, err = pcall(function() evenesce:LoadConfig(readfile(path)) end)
    if ok then evenesce:Notification({Title="Configs", Content="Loaded " .. selectedConfigName, Duration=3})
    else warn("[Swiftnoob] Config load failed: " .. tostring(err)) end
end})
SettingsSection:Button({Name="Delete config", Callback=function()
    local path = getConfigPath()
    if not path or not (isfile and delfile) or not isfile(path) then return end
    pcall(delfile, path)
    evenesce:Notification({Title="Configs", Content="Deleted " .. selectedConfigName, Duration=3})
end})
SettingsSection:Button({Name="Unload Swiftnoob", Callback=function()
    for _, name in ipairs({"Aimbot","SilentAim","Triggerbot","WeaponMods","Ragebot","SkinChanger","Visuals","Movements","Spoof","Automation"}) do
        local m = SwiftnoobModules[name]
        if m and type(m.Unload) == "function" then pcall(m.Unload) end
        local b = SwiftnoobBridges[name]
        if b and type(b.Unload) == "function" then pcall(function() b:Unload() end) end
    end
    if SwiftnoobEnv.SpoofUnload then pcall(SwiftnoobEnv.SpoofUnload) end
    if SwiftnoobEnv.RM_Unload then pcall(SwiftnoobEnv.RM_Unload) end
    evenesce:Unload()
    SwiftnoobEnv.Swiftnoob = nil
end})
SwiftnoobEnv.Swiftnoob = { Window = SwiftnoobWindow, Tabs = SwiftnoobTabs, Modules = SwiftnoobModules, Unload = function()
    for _, name in ipairs({"Aimbot","SilentAim","Triggerbot","WeaponMods","Ragebot","SkinChanger","Visuals","Movements","Spoof","Automation"}) do
        local m = SwiftnoobModules[name]
        if m and type(m.Unload) == "function" then pcall(m.Unload) end
        local b = SwiftnoobBridges[name]
        if b and type(b.Unload) == "function" then pcall(function() b:Unload() end) end
    end
    if SwiftnoobEnv.SpoofUnload then pcall(SwiftnoobEnv.SpoofUnload) end
    if SwiftnoobEnv.RM_Unload then pcall(SwiftnoobEnv.RM_Unload) end
    evenesce:Unload()
    SwiftnoobEnv.Swiftnoob = nil
end}
pcall(function() evenesce:Notification({ Title = "Swiftnoob", Content = "Swiftnoob loaded", Duration = 4 }) end)
return SwiftnoobEnv.Swiftnoob
