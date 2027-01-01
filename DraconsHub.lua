--[[
	DRACONS HUB v2.0
	Developed with dedication by Dracons.
	CEO & Founder: Arthur (Majestade)
]]

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local Stats = game:GetService("Stats")
local HttpService = game:GetService("HttpService")
local Lighting = game:GetService("Lighting")
local TeleportService = game:GetService("TeleportService")

local LocalPlayer = Players.LocalPlayer
local Camera = workspace.CurrentCamera
local GUI_NAME = "DraconsHub_v20"

local function getGuiParent()
	local ok, hui = pcall(function()
		return (gethui and gethui()) or game:GetService("CoreGui")
	end)
	if ok and hui then return hui end
	return LocalPlayer:WaitForChild("PlayerGui")
end

local ParentGui = getGuiParent()
if ParentGui:FindFirstChild(GUI_NAME) then ParentGui[GUI_NAME]:Destroy() end

local function hexToColor(hex)
	hex = tostring(hex or "482675"):gsub("#", "")
	if #hex ~= 6 then hex = "482675" end
	return Color3.fromRGB(
		tonumber(hex:sub(1, 2), 16) or 72,
		tonumber(hex:sub(3, 4), 16) or 38,
		tonumber(hex:sub(5, 6), 16) or 117
	)
end

local function deepCopy(t)
	if type(t) ~= "table" then return t end
	local r = {}
	for k, v in pairs(t) do r[k] = deepCopy(v) end
	return r
end

local DEFAULT_CONFIG = {
	Name = "Autosave", Version = "2.0", Autosave = true,
	Theme = {
		Primary = "482675",
		Secondary = "1A1224",
		Background = "0D0A12",
		Element = "1F1828",
		ElementHover = "2A2038",
		Stroke = "3A2A50"
	},
	Window = { Size = {820, 520}, Pos = {0.5, -410, 0.5, -260}, Opacity = 0.04 },
	FloatingButtons = {
		Noclip = { Visible = false, Pos = {0.72, 0.22} },
		Fly = { Visible = false, Pos = {0.80, 0.22} },
		InfiniteJump = { Visible = false, Pos = {0.88, 0.22} },
		XRay = { Visible = false, Pos = {0.72, 0.36} },
		ESP = { Visible = false, Pos = {0.80, 0.36} },
		Fullbright = { Visible = false, Pos = {0.88, 0.36} },
		ShiftLock = { Visible = false, Pos = {0.72, 0.50} }
	},
	FloatingLocked = false,
	ESPSettings = {
		Enabled = false, Outline = true, FullBody = false, DisplayName = true,
		Distance = true, Tracers = false, OffScreenArrows = false, TeamColor = true,
		FillTransparency = 0.65, OutlineTransparency = 0.08
	},
	Interface = { Scale = 1, Animations = true, ShowRestoreButton = true }
}

local MemoryConfigs = { Autosave = deepCopy(DEFAULT_CONFIG) }
local FOLDER_NAME = "DraconsHub_LocalStorage"
local hasFS = (type(writefile) == "function" and type(readfile) == "function" and type(isfile) == "function")
if hasFS and type(makefolder) == "function" and type(isfolder) == "function" then
	pcall(function() if not isfolder(FOLDER_NAME) then makefolder(FOLDER_NAME) end end)
end

local function listLocalConfigs()
	local list, seen = {}, {}
	for k in pairs(MemoryConfigs) do if k ~= "Autosave" then seen[k] = true; table.insert(list, k) end end
	if hasFS and type(listfiles) == "function" then
		pcall(function()
			for _, p in ipairs(listfiles(FOLDER_NAME)) do
				local name = (p:match("([^/\\]+)$") or p):gsub("%.json$", "")
				if name ~= "" and name ~= "Autosave" and not seen[name] then seen[name] = true; table.insert(list, name) end
			end
		end)
	end
	table.sort(list)
	return list
end

local function saveLocalConfig(name, data)
	MemoryConfigs[name] = deepCopy(data)
	if hasFS then
		local ok, enc = pcall(function() return HttpService:JSONEncode(data) end)
		if ok then pcall(writefile, FOLDER_NAME .. "/" .. name .. ".json", enc) end
	end
end

local function loadLocalConfig(name)
	if hasFS then
		local path = FOLDER_NAME .. "/" .. name .. ".json"
		local okE, ex = pcall(isfile, path)
		if okE and ex then
			local okR, raw = pcall(readfile, path)
			if okR and raw then
				local okD, dec = pcall(function() return HttpService:JSONDecode(raw) end)
				if okD and type(dec) == "table" then return dec end
			end
		end
	end
	return MemoryConfigs[name] and deepCopy(MemoryConfigs[name]) or nil
end

local function deleteLocalConfig(name)
	MemoryConfigs[name] = nil
	if hasFS and type(delfile) == "function" then
		pcall(function()
			local path = FOLDER_NAME .. "/" .. name .. ".json"
			if isfile(path) then delfile(path) end
		end)
	end
end

local ActiveConfig = loadLocalConfig("Autosave") or deepCopy(DEFAULT_CONFIG)
ActiveConfig.Interface = ActiveConfig.Interface or { Scale = 1, Animations = true, ShowRestoreButton = true }
ActiveConfig.Window = ActiveConfig.Window or deepCopy(DEFAULT_CONFIG.Window)
ActiveConfig.FloatingButtons = ActiveConfig.FloatingButtons or deepCopy(DEFAULT_CONFIG.FloatingButtons)
ActiveConfig.ESPSettings = ActiveConfig.ESPSettings or deepCopy(DEFAULT_CONFIG.ESPSettings)

local Theme = {
	Background = hexToColor(ActiveConfig.Theme.Background),
	Sidebar = hexToColor(ActiveConfig.Theme.Secondary),
	Element = hexToColor(ActiveConfig.Theme.Element),
	ElementHover = hexToColor(ActiveConfig.Theme.ElementHover),
	Accent = hexToColor(ActiveConfig.Theme.Primary),
	TextPrimary = Color3.fromRGB(245, 245, 250),
	TextSecondary = Color3.fromRGB(160, 150, 175),
	Stroke = hexToColor(ActiveConfig.Theme.Stroke)
}

local ThemeBindings = {}
local function bindTheme(obj, prop, key)
	table.insert(ThemeBindings, { obj = obj, prop = prop, key = key })
	pcall(function() obj[prop] = Theme[key] end)
end

local function makeIcon(parent, kind, size, color)
	local holder = Instance.new("Frame")
	holder.Size = UDim2.new(0, size or 16, 0, size or 16)
	holder.BackgroundTransparency = 1
	holder.Parent = parent
	local c = color or Theme.TextPrimary

	local function line(w, h, x, y, rot)
		local f = Instance.new("Frame")
		f.Size = UDim2.new(0, w, 0, h)
		f.Position = UDim2.new(0.5, x, 0.5, y)
		f.AnchorPoint = Vector2.new(0.5, 0.5)
		f.Rotation = rot or 0
		f.BackgroundColor3 = c
		f.BorderSizePixel = 0
		f.Parent = holder
		Instance.new("UICorner", f).CornerRadius = UDim.new(1, 0)
		return f
	end

	if kind == "Home" then
		line(10, 2, 0, -3, -40)
		line(10, 2, 0, -3, 40)
		line(12, 2, 0, 4, 0)
		line(2, 7, -3.5, 2, 0)
		line(2, 7, 3.5, 2, 0)
	elseif kind == "Player" then
		local h = line(6, 6, 0, -3, 0)
		h.UICorner.CornerRadius = UDim.new(1, 0)
		line(11, 5, 0, 4, 0)
	elseif kind == "Buttons" then
		for i = 0, 3 do
			local b = Instance.new("Frame")
			b.Size = UDim2.new(0, 5, 0, 5)
			b.Position = UDim2.new(0.5, (i % 2 == 0) and -4 or 4, 0.5, (i < 2) and -4 or 4)
			b.AnchorPoint = Vector2.new(0.5, 0.5)
			b.BackgroundColor3 = c
			b.BorderSizePixel = 0
			b.Parent = holder
			Instance.new("UICorner", b).CornerRadius = UDim.new(0, 2)
		end
	elseif kind == "Teleport" then
		line(10, 2, 0, 0, 0)
		line(5, 2, 2.5, -2, 40)
		line(5, 2, 2.5, 2, -40)
	elseif kind == "ESP" then
		local e = line(13, 7, 0, 0, 0)
		e.BackgroundTransparency = 1
		Instance.new("UIStroke", e).Color = c
		line(3, 3, 0, 0, 0)
	elseif kind == "Config" then
		local g = line(11, 11, 0, 0, 0)
		g.BackgroundTransparency = 1
		Instance.new("UIStroke", g).Color = c
		line(13, 2, 0, 0, 0)
		line(13, 2, 0, 0, 90)
	elseif kind == "Credits" then
		line(7, 2, -3.5, 0, -35)
		line(7, 2, -3.5, 0, 35)
		line(7, 2, 3.5, 0, 35)
		line(7, 2, 3.5, 0, -35)
	elseif kind == "Noclip" then
		line(11, 2, -1, -2.5, 0)
		line(11, 2, 1, 2.5, 0)
		line(5, 2, 4.5, -2.5, 45)
	elseif kind == "Fly" then
		line(11, 2, 0, -1.5, -18)
		line(9, 2, -0.5, 3, -18)
	elseif kind == "InfiniteJump" then
		line(2, 10, 0, 1, 0)
		line(6, 2, -2, -2.5, -50)
		line(6, 2, 2, -2.5, 50)
	elseif kind == "XRay" then
		local s = line(10, 10, -0.5, -0.5, 0)
		s.BackgroundTransparency = 1
		Instance.new("UIStroke", s).Color = c
		line(5, 2, 4.5, 4.5, 45)
	elseif kind == "Fullbright" then
		line(6, 6, 0, 0, 0)
		for a = 0, 315, 45 do
			local rd = math.rad(a)
			line(2.5, 1.5, math.cos(rd) * 6, math.sin(rd) * 6, a)
		end
	elseif kind == "ShiftLock" then
		local r = line(10, 10, 0, 0, 0)
		r.BackgroundTransparency = 1
		Instance.new("UIStroke", r).Color = c
		line(12, 1.4, 0, 0, 0)
		line(12, 1.4, 0, 0, 90)
	end
	return holder
end

local function Tween(obj, info, props)
	if not ActiveConfig.Interface.Animations then
		for k, v in pairs(props) do pcall(function() obj[k] = v end) end
		return nil
	end
	local ti = (typeof(info) == "table") and TweenInfo.new(info.Time or 0.16, info.Style or Enum.EasingStyle.Quint, info.Direction or Enum.EasingDirection.Out) or info
	local tw = TweenService:Create(obj, ti, props)
	tw:Play()
	return tw
end

local function addCorner(p, r)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, r or 10)
	c.Parent = p
	return c
end

local function addStroke(p, t, tr, k)
	local s = Instance.new("UIStroke")
	s.Thickness = t or 1
	s.Transparency = tr or 0.35
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = p
	bindTheme(s, "Color", k or "Stroke")
	return s
end

local function MakeDraggable(frame, handle, opts)
	handle = handle or frame
	opts = opts or {}
	local dragging, moved, dragInput, dragStart, startPos = false, false
	handle.InputBegan:Connect(function(input)
		if frame:GetAttribute("DragLocked") == true then return end
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			moved = false
			dragStart = input.Position
			startPos = frame.Position
			input.Changed:Connect(function()
				if input.UserInputState == Enum.UserInputState.End then
					dragging = false
					if opts.OnEnd then opts.OnEnd(frame.Position, moved) end
				end
			end)
		end
	end)
	handle.InputChanged:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
			dragInput = input
		end
	end)
	UserInputService.InputChanged:Connect(function(input)
		if dragging and input == dragInput then
			moved = true
			local delta = input.Position - dragStart
			frame.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
		end
	end)
end

-- UI Construction
local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = GUI_NAME
ScreenGui.ResetOnSpawn = false
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
ScreenGui.IgnoreGuiInset = true
ScreenGui.Parent = ParentGui

local UIScale = Instance.new("UIScale")
UIScale.Scale = ActiveConfig.Interface.Scale or 1
UIScale.Parent = ScreenGui

local MainFrame = Instance.new("Frame")
MainFrame.Name = "Main"
MainFrame.Size = UDim2.new(0, ActiveConfig.Window.Size[1] or 820, 0, ActiveConfig.Window.Size[2] or 520)
MainFrame.Position = UDim2.new(0.5, -(ActiveConfig.Window.Size[1] or 820)/2, 0.5, -(ActiveConfig.Window.Size[2] or 520)/2)
MainFrame.BackgroundTransparency = ActiveConfig.Window.Opacity or 0.04
MainFrame.BorderSizePixel = 0
MainFrame.ClipsDescendants = true
MainFrame.Parent = ScreenGui
bindTheme(MainFrame, "BackgroundColor3", "Background")
addCorner(MainFrame, 14)
addStroke(MainFrame, 1.5, 0.25, "Accent")

local TopBar = Instance.new("Frame")
TopBar.Size = UDim2.new(1, 0, 0, 48)
TopBar.BackgroundTransparency = 1
TopBar.Parent = MainFrame

local BrandLbl = Instance.new("TextLabel")
BrandLbl.Size = UDim2.new(0, 280, 1, 0)
BrandLbl.Position = UDim2.new(0, 16, 0, 0)
BrandLbl.BackgroundTransparency = 1
BrandLbl.Text = "DRACONS HUB  ·  v2.0"
BrandLbl.Font = Enum.Font.GothamBold
BrandLbl.TextSize = 14
BrandLbl.TextXAlignment = Enum.TextXAlignment.Left
BrandLbl.ZIndex = 6
BrandLbl.Parent = TopBar
bindTheme(BrandLbl, "TextColor3", "TextPrimary")

local MinimizeBtn = Instance.new("TextButton")
MinimizeBtn.Size = UDim2.new(0, 32, 0, 32)
MinimizeBtn.Position = UDim2.new(1, -44, 0.5, -16)
MinimizeBtn.Text = "—"
MinimizeBtn.Font = Enum.Font.GothamBold
MinimizeBtn.TextSize = 14
MinimizeBtn.BorderSizePixel = 0
MinimizeBtn.ZIndex = 6
MinimizeBtn.Parent = TopBar
bindTheme(MinimizeBtn, "BackgroundColor3", "Element")
bindTheme(MinimizeBtn, "TextColor3", "TextPrimary")
addCorner(MinimizeBtn, 8)
addStroke(MinimizeBtn, 1, 0.4, "Stroke")

local Sidebar = Instance.new("ScrollingFrame")
Sidebar.Size = UDim2.new(0, 180, 1, -48)
Sidebar.Position = UDim2.new(0, 0, 0, 48)
Sidebar.BorderSizePixel = 0
Sidebar.ScrollBarThickness = 3
Sidebar.CanvasSize = UDim2.new(0, 0, 0, 0)
Sidebar.AutomaticCanvasSize = Enum.AutomaticSize.Y
Sidebar.ZIndex = 3
Sidebar.Parent = MainFrame
bindTheme(Sidebar, "BackgroundColor3", "Sidebar")

Instance.new("UIListLayout", Sidebar).Padding = UDim.new(0, 6)
local sp = Instance.new("UIPadding", Sidebar)
sp.PaddingTop = UDim.new(0, 10)
sp.PaddingLeft = UDim.new(0, 10)
sp.PaddingRight = UDim.new(0, 10)
sp.PaddingBottom = UDim.new(0, 10)

local ContentArea = Instance.new("Frame")
ContentArea.Size = UDim2.new(1, -181, 1, -48)
ContentArea.Position = UDim2.new(0, 181, 0, 48)
ContentArea.BackgroundTransparency = 1
ContentArea.ClipsDescendants = true
ContentArea.Parent = MainFrame

local Tabs, ActiveTab = {}, nil
local function CreateTab(name, iconKind)
	local btn = Instance.new("TextButton")
	btn.Size = UDim2.new(1, 0, 0, 40)
	btn.BorderSizePixel = 0
	btn.Text = ""
	btn.Parent = Sidebar
	bindTheme(btn, "BackgroundColor3", "Sidebar")
	addCorner(btn, 10)

	local ic = makeIcon(btn, iconKind or "Config", 16, Theme.TextSecondary)
	ic.Position = UDim2.new(0, 14, 0.5, -8)

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.new(1, -42, 1, 0)
	lbl.Position = UDim2.new(0, 40, 0, 0)
	lbl.BackgroundTransparency = 1
	lbl.Text = name
	lbl.Font = Enum.Font.GothamMedium
	lbl.TextSize = 13
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	lbl.Parent = btn
	bindTheme(lbl, "TextColor3", "TextSecondary")

	local page = Instance.new("ScrollingFrame")
	page.Size = UDim2.new(1, 0, 1, 0)
	page.BackgroundTransparency = 1
	page.BorderSizePixel = 0
	page.ScrollBarThickness = 4
	page.CanvasSize = UDim2.new(0, 0, 0, 0)
	page.AutomaticCanvasSize = Enum.AutomaticSize.Y
	page.Visible = false
	page.Parent = ContentArea
	Instance.new("UIListLayout", page).Padding = UDim.new(0, 8)
	local pad = Instance.new("UIPadding", page)
	pad.PaddingTop = UDim.new(0, 12)
	pad.PaddingLeft = UDim.new(0, 12)
	pad.PaddingRight = UDim.new(0, 12)
	pad.PaddingBottom = UDim.new(0, 12)

	btn.MouseButton1Click:Connect(function()
		if ActiveTab then
			ActiveTab.btn.BackgroundColor3 = Theme.Sidebar
			ActiveTab.page.Visible = false
		end
		btn.BackgroundColor3 = Theme.Element
		page.Visible = true
		ActiveTab = { btn = btn, page = page }
	end)

	table.insert(Tabs, { btn = btn, page = page, name = name })
	if not ActiveTab then
		btn.BackgroundColor3 = Theme.Element
		page.Visible = true
		ActiveTab = { btn = btn, page = page }
	end
	return page
end

local function CreateCard(parent, title, height)
	local f = Instance.new("Frame")
	f.Size = UDim2.new(1, 0, 0, height or 80)
	f.BackgroundColor3 = Theme.Element
	f.BorderSizePixel = 0
	f.Parent = parent
	addCorner(f, 10)
	addStroke(f, 1, 0.4, "Stroke")
	if title then
		local t = Instance.new("TextLabel")
		t.Size = UDim2.new(1, -16, 0, 22)
		t.Position = UDim2.new(0, 10, 0, 6)
		t.BackgroundTransparency = 1
		t.Text = title
		t.Font = Enum.Font.GothamBold
		t.TextSize = 13
		t.TextXAlignment = Enum.TextXAlignment.Left
		t.Parent = f
		bindTheme(t, "TextColor3", "TextPrimary")
	end
	return f
end

local function AddLabel(parent, text, y)
	local l = Instance.new("TextLabel")
	l.Size = UDim2.new(1, -16, 0, 18)
	l.Position = UDim2.new(0, 10, 0, y or 8)
	l.BackgroundTransparency = 1
	l.Text = text
	l.Font = Enum.Font.Gotham
	l.TextSize = 12
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.TextWrapped = true
	l.Parent = parent
	bindTheme(l, "TextColor3", "TextSecondary")
	return l
end

local function AddButton(parent, text, cb)
	local b = Instance.new("TextButton")
	b.Size = UDim2.new(1, 0, 0, 36)
	b.BackgroundColor3 = Theme.Element
	b.Text = text
	b.Font = Enum.Font.GothamMedium
	b.TextSize = 13
	b.BorderSizePixel = 0
	b.Parent = parent
	bindTheme(b, "TextColor3", "TextPrimary")
	addCorner(b, 8)
	addStroke(b, 1, 0.35, "Stroke")
	b.MouseButton1Click:Connect(cb)
	return b
end

local function AddToggle(parent, name, desc, default, cb)
	local f = Instance.new("Frame")
	f.Size = UDim2.new(1, 0, 0, 48)
	f.BackgroundTransparency = 1
	f.Parent = parent

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.new(0.7, 0, 0, 18)
	lbl.Position = UDim2.new(0, 0, 0, 4)
	lbl.BackgroundTransparency = 1
	lbl.Text = name
	lbl.Font = Enum.Font.GothamMedium
	lbl.TextSize = 13
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	lbl.Parent = f
	bindTheme(lbl, "TextColor3", "TextPrimary")

	local d = Instance.new("TextLabel")
	d.Size = UDim2.new(0.7, 0, 0, 16)
	d.Position = UDim2.new(0, 0, 0, 24)
	d.BackgroundTransparency = 1
	d.Text = desc or ""
	d.Font = Enum.Font.Gotham
	d.TextSize = 11
	d.TextXAlignment = Enum.TextXAlignment.Left
	d.TextColor3 = Theme.TextSecondary
	d.Parent = f

	local btn = Instance.new("TextButton")
	btn.Size = UDim2.new(0, 44, 0, 24)
	btn.Position = UDim2.new(1, -44, 0.5, -12)
	btn.BackgroundColor3 = default and Theme.Accent or Theme.Element
	btn.Text = ""
	btn.BorderSizePixel = 0
	btn.Parent = f
	addCorner(btn, 12)

	local knob = Instance.new("Frame")
	knob.Size = UDim2.new(0, 18, 0, 18)
	knob.Position = default and UDim2.new(1, -20, 0.5, -9) or UDim2.new(0, 2, 0.5, -9)
	knob.BackgroundColor3 = Color3.new(1, 1, 1)
	knob.BorderSizePixel = 0
	knob.Parent = btn
	addCorner(knob, 9)

	local state = default
	btn.MouseButton1Click:Connect(function()
		state = not state
		Tween(btn, {Time = 0.15}, {BackgroundColor3 = state and Theme.Accent or Theme.Element})
		Tween(knob, {Time = 0.15}, {Position = state and UDim2.new(1, -20, 0.5, -9) or UDim2.new(0, 2, 0.5, -9)})
		if cb then cb(state) end
	end)
	return btn
end

-- Pages
local Pages = {
	Home = CreateTab("Início", "Home"),
	Player = CreateTab("Player", "Player"),
	Buttons = CreateTab("Botões", "Buttons"),
	Teleport = CreateTab("Teleporte", "Teleport"),
	ESP = CreateTab("ESP", "ESP"),
	Config = CreateTab("Configurações", "Config"),
	Credits = CreateTab("Créditos", "Credits")
}

-- Home Panel
local HomeCard = CreateCard(Pages.Home, "Bem-vindo ao DraconsHub", 140)
local avatar = Instance.new("ImageLabel")
avatar.Size = UDim2.new(0, 64, 0, 64)
avatar.Position = UDim2.new(0, 12, 0, 36)
avatar.BackgroundColor3 = Theme.Element
avatar.BorderSizePixel = 0
avatar.Parent = HomeCard
addCorner(avatar, 32)
pcall(function()
	avatar.Image = "https://www.roblox.com/headshot-thumbnail/image?userId=" .. LocalPlayer.UserId .. "&width=150&height=150&format=png"
end)

local homeInfo = Instance.new("TextLabel")
homeInfo.Size = UDim2.new(1, -90, 0, 70)
homeInfo.Position = UDim2.new(0, 84, 0, 36)
homeInfo.BackgroundTransparency = 1
homeInfo.Text = "Carregando..."
homeInfo.Font = Enum.Font.Gotham
homeInfo.TextSize = 13
homeInfo.TextXAlignment = Enum.TextXAlignment.Left
homeInfo.TextYAlignment = Enum.TextYAlignment.Top
homeInfo.TextWrapped = true
homeInfo.Parent = HomeCard
bindTheme(homeInfo, "TextColor3", "TextPrimary")

-- State & Features
local State = {
	Noclip = false, Fly = false, FlySpeed = 60, InfiniteJump = false,
	AntiFling = false, XRay = false, Fullbright = false, ShiftLock = false,
	ESP = ActiveConfig.ESPSettings
}
State.ESP.TeamColor = (State.ESP.TeamColor ~= nil) and State.ESP.TeamColor or true

local function autosaveNow()
	if ActiveConfig.Autosave then
		ActiveConfig.Window.Size = { MainFrame.Size.X.Offset, MainFrame.Size.Y.Offset }
		saveLocalConfig("Autosave", ActiveConfig)
	end
end

-- Floating Dock
local FloatHolder = Instance.new("Frame")
FloatHolder.Size = UDim2.new(1, 0, 1, 0)
FloatHolder.BackgroundTransparency = 1
FloatHolder.Parent = ScreenGui

local FloatDefs = {
	{ Key = "Noclip", Name = "Noclip", Icon = "Noclip" },
	{ Key = "Fly", Name = "Fly", Icon = "Fly" },
	{ Key = "InfiniteJump", Name = "Inf Jump", Icon = "InfiniteJump" },
	{ Key = "XRay", Name = "XRay", Icon = "XRay" },
	{ Key = "ESP", Name = "ESP", Icon = "ESP" },
	{ Key = "Fullbright", Name = "Bright", Icon = "Fullbright" },
	{ Key = "ShiftLock", Name = "Shift", Icon = "ShiftLock" }
}
local FloatButtons, FloatLEDs = {}, {}

local function setFeatureState(key, value)
	State[key] = value
	if FloatLEDs[key] then
		FloatLEDs[key].BackgroundColor3 = value and Color3.new(1,1,1) or Color3.fromRGB(60,60,70)
	end
end

local function bindFloatButton(btn, def)
	MakeDraggable(btn, btn, {
		OnEnd = function(pos)
			if not ActiveConfig.FloatingButtons[def.Key] then
				ActiveConfig.FloatingButtons[def.Key] = { Visible = true, Pos = {0.75, 0.35} }
			end
			ActiveConfig.FloatingButtons[def.Key].Pos = { pos.X.Scale, pos.Y.Scale }
			autosaveNow()
		end
	})
	btn.MouseButton1Click:Connect(function()
		if def.Key == "ESP" then
			setFeatureState("ESP", not State.ESP.Enabled)
			State.ESP.Enabled = State.ESP.Enabled
		else
			setFeatureState(def.Key, not State[def.Key])
		end
	end)
end

local function rebuildFloatingDock()
	for _, def in ipairs(FloatDefs) do
		local cfg = ActiveConfig.FloatingButtons[def.Key]
		local btn = FloatButtons[def.Key]
		if not btn then
			btn = Instance.new("TextButton")
			btn.Name = "Float_" .. def.Key
			btn.Size = UDim2.new(0, 56, 0, 56)
			btn.BackgroundColor3 = Color3.fromRGB(14, 12, 20)
			btn.BackgroundTransparency = 0.05
			btn.Text = ""
			btn.AutoButtonColor = false
			btn.BorderSizePixel = 0
			btn.Parent = FloatHolder
			addCorner(btn, 12)
			addStroke(btn, 1.2, 0.3, "Accent")

			local led = Instance.new("Frame")
			led.Size = UDim2.new(0, 6, 0, 6)
			led.Position = UDim2.new(1, -11, 0, 6)
			led.BackgroundColor3 = Color3.fromRGB(50, 50, 60)
			led.BorderSizePixel = 0
			led.Parent = btn
			addCorner(led, 3)
			FloatLEDs[def.Key] = led

			local ic = makeIcon(btn, def.Icon, 18, Color3.fromRGB(245, 245, 250))
			ic.Position = UDim2.new(0.5, -9, 0, 10)

			local lbl = Instance.new("TextLabel")
			lbl.Size = UDim2.new(1, -4, 0, 14)
			lbl.Position = UDim2.new(0, 2, 1, -18)
			lbl.BackgroundTransparency = 1
			lbl.Text = def.Name
			lbl.Font = Enum.Font.GothamBold
			lbl.TextSize = 8
			lbl.TextColor3 = Color3.fromRGB(235, 235, 245)
			lbl.Parent = btn

			bindFloatButton(btn, def)
			FloatButtons[def.Key] = btn
		end
		btn:SetAttribute("DragLocked", ActiveConfig.FloatingLocked == true)
		btn.Visible = cfg and cfg.Visible == true
		local p = (cfg and cfg.Pos) or {0.75, 0.35}
		btn.Position = UDim2.new(p[1], 0, p[2], 0)
	end
end

AddToggle(Pages.Buttons, "Lock Dock", "Trava o arraste dos botões (clique continua funcionando)", ActiveConfig.FloatingLocked, function(v)
	ActiveConfig.FloatingLocked = v
	rebuildFloatingDock()
	autosaveNow()
end)

for _, def in ipairs(FloatDefs) do
	local cfg = ActiveConfig.FloatingButtons[def.Key]
	AddToggle(Pages.Buttons, def.Name, "Exibir botão flutuante", cfg and cfg.Visible or false, function(v)
		if not ActiveConfig.FloatingButtons[def.Key] then
			ActiveConfig.FloatingButtons[def.Key] = { Visible = false, Pos = {0.75, 0.35} }
		end
		ActiveConfig.FloatingButtons[def.Key].Visible = v
		rebuildFloatingDock()
		autosaveNow()
	end)
end

-- Teleport
local tpStatus = AddLabel(Pages.Teleport, "Selecione um jogador para teleportar", 0)
AddButton(Pages.Teleport, "Atualizar Lista de Jogadores", function() rebuildTeleportList() end)

local tpListFrame = Instance.new("ScrollingFrame")
tpListFrame.Size = UDim2.new(1, 0, 0, 280)
tpListFrame.BackgroundTransparency = 1
tpListFrame.BorderSizePixel = 0
tpListFrame.ScrollBarThickness = 4
tpListFrame.CanvasSize = UDim2.new(0, 0, 0, 0)
tpListFrame.AutomaticCanvasSize = Enum.AutomaticSize.Y
tpListFrame.Parent = Pages.Teleport
Instance.new("UIListLayout", tpListFrame).Padding = UDim.new(0, 4)

function rebuildTeleportList()
	for _, c in ipairs(tpListFrame:GetChildren()) do
		if c:IsA("TextButton") then c:Destroy() end
	end
	local count = 0
	for _, plr in ipairs(Players:GetPlayers()) do
		if plr ~= LocalPlayer and plr.Character and plr.Character:FindFirstChild("HumanoidRootPart") then
			count += 1
			local b = Instance.new("TextButton")
			b.Size = UDim2.new(1, 0, 0, 32)
			b.BackgroundColor3 = Theme.Element
			b.Text = plr.DisplayName .. " (" .. plr.Name .. ")"
			b.Font = Enum.Font.Gotham
			b.TextSize = 12
			b.BorderSizePixel = 0
			b.Parent = tpListFrame
			bindTheme(b, "TextColor3", "TextPrimary")
			addCorner(b, 8)
			addStroke(b, 1, 0.4, "Stroke")
			b.MouseButton1Click:Connect(function()
				local hrp = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
				local target = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
				if hrp and target then
					hrp.CFrame = target.CFrame * CFrame.new(0, 0, 3.5)
					tpStatus.Text = "Teleportado para " .. plr.DisplayName
				end
			end)
		end
	end
	tpStatus.Text = count .. " jogador(es) encontrado(s)"
end
rebuildTeleportList()

-- ESP Toggles
AddToggle(Pages.ESP, "Master ESP", "Ativa os recursos visuais", State.ESP.Enabled, function(v)
	State.ESP.Enabled = v
	setFeatureState("ESP", v)
	autosaveNow()
end)
AddToggle(Pages.ESP, "Team / Class Color", "Cores diferentes por equipe ou classe", State.ESP.TeamColor, function(v)
	State.ESP.TeamColor = v
	autosaveNow()
end)
AddToggle(Pages.ESP, "ESP Outline", "Contorno através das paredes", State.ESP.Outline, function(v)
	State.ESP.Outline = v
	autosaveNow()
end)
AddToggle(Pages.ESP, "Full Body ESP", "Preenchimento no corpo", State.ESP.FullBody, function(v)
	State.ESP.FullBody = v
	autosaveNow()
end)
AddToggle(Pages.ESP, "Display Name", "Nome acima da cabeça", State.ESP.DisplayName, function(v)
	State.ESP.DisplayName = v
	autosaveNow()
end)
AddToggle(Pages.ESP, "Distance", "Distância em studs", State.ESP.Distance, function(v)
	State.ESP.Distance = v
	autosaveNow()
end)
AddToggle(Pages.ESP, "Tracers", "Linhas até os jogadores", State.ESP.Tracers, function(v)
	State.ESP.Tracers = v
	autosaveNow()
end)
AddToggle(Pages.ESP, "Off-Screen Arrows", "Setas para jogadores fora da tela", State.ESP.OffScreenArrows, function(v)
	State.ESP.OffScreenArrows = v
	autosaveNow()
end)

-- Config
local cfgName = "Autosave"
local cfgStatus = AddLabel(Pages.Config, "Gerenciamento de configurações locais", 0)
AddButton(Pages.Config, "Salvar Configuração", function()
	saveLocalConfig(cfgName, ActiveConfig)
	cfgStatus.Text = "Salvo: " .. cfgName
end)
AddButton(Pages.Config, "Carregar Configuração", function()
	local loaded = loadLocalConfig(cfgName)
	if loaded then
		ActiveConfig = loaded
		State.ESP = ActiveConfig.ESPSettings
		UIScale.Scale = ActiveConfig.Interface.Scale or 1
		rebuildFloatingDock()
		cfgStatus.Text = "Carregado: " .. cfgName
	end
end)
AddToggle(Pages.Config, "Autosave", "Salva automaticamente", ActiveConfig.Autosave ~= false, function(v)
	ActiveConfig.Autosave = v
	autosaveNow()
end)
AddButton(Pages.Config, "Resetar Posições do Dock", function()
	ActiveConfig.FloatingButtons = deepCopy(DEFAULT_CONFIG.FloatingButtons)
	rebuildFloatingDock()
	autosaveNow()
	cfgStatus.Text = "Posições do dock resetadas"
end)

-- Credits
local Cred = CreateCard(Pages.Credits, "DRACONS", 220)
AddLabel(Cred, "DRACONS HUB", 32)
AddLabel(Cred, "Main Brand • Development • Technology", 50)
AddLabel(Cred, "👑 Arthur — CEO & Founder", 74)
AddLabel(Cred, "Founder and creator of Dracons.", 92)
AddLabel(Cred, "Responsible for project direction, management and development.", 110)
AddLabel(Cred, "DEVELOPMENT — DRACONS Team", 134)
AddLabel(Cred, "Nexus Menu — Interface, features and customization.", 152)
AddLabel(Cred, "COMMUNITY — Discord Server", 176)
AddLabel(Cred, "Join for updates, support and news.", 194)
AddLabel(Cred, "© 2027 DRACONS. All rights reserved.", 212)

-- Minimize
local savedWindowSize = MainFrame.Size
local savedWindowPos = MainFrame.Position
local SquareRestoreBtn = Instance.new("TextButton")
SquareRestoreBtn.Size = UDim2.new(0, 48, 0, 48)
SquareRestoreBtn.Position = UDim2.new(0.5, -24, 0, 16)
SquareRestoreBtn.Visible = false
SquareRestoreBtn.Text = ""
SquareRestoreBtn.BorderSizePixel = 0
SquareRestoreBtn.Parent = ScreenGui
bindTheme(SquareRestoreBtn, "BackgroundColor3", "Element")
addCorner(SquareRestoreBtn, 12)
addStroke(SquareRestoreBtn, 1.5, 0.25, "Accent")
makeIcon(SquareRestoreBtn, "Buttons", 18, Theme.TextPrimary).Position = UDim2.new(0.5, -9, 0.5, -9)

local function OpenCentered()
	MainFrame.Size = savedWindowSize
	MainFrame.Position = savedWindowPos
	MainFrame.Visible = true
	SquareRestoreBtn.Visible = false
end
MinimizeBtn.MouseButton1Click:Connect(function()
	savedWindowSize = MainFrame.Size
	savedWindowPos = MainFrame.Position
	MainFrame.Visible = false
	SquareRestoreBtn.Visible = (ActiveConfig.Interface.ShowRestoreButton ~= false)
end)
SquareRestoreBtn.MouseButton1Click:Connect(OpenCentered)
MakeDraggable(MainFrame, TopBar, {
	OnEnd = function(pos)
		savedWindowPos = pos
		ActiveConfig.Window.Pos = { pos.X.Scale, pos.X.Offset, pos.Y.Scale, pos.Y.Offset }
		autosaveNow()
	end
})
MakeDraggable(SquareRestoreBtn, SquareRestoreBtn)

-- Feature loops
local Highlights = {}
local function getHighlight(plr)
	if not Highlights[plr] then
		local h = Instance.new("Highlight")
		h.Adornee = plr.Character
		h.Parent = ScreenGui
		Highlights[plr] = h
	end
	return Highlights[plr]
end

RunService.RenderStepped:Connect(function()
	-- Home stats
	local fps = math.floor(1 / math.max(0.001, RunService.RenderStepped:Wait()))
	local ping = math.floor(LocalPlayer:GetNetworkPing() * 1000)
	local players = #Players:GetPlayers()
	homeInfo.Text = string.format("FPS: %d\nPing: %d ms\nJogadores: %d\n\nDraconsHub • v2.0", fps, ping, players)

	-- ESP
	if State.ESP.Enabled then
		for _, plr in ipairs(Players:GetPlayers()) do
			if plr ~= LocalPlayer and plr.Character and plr.Character:FindFirstChild("HumanoidRootPart") then
				local h = getHighlight(plr)
				h.Adornee = plr.Character
				h.Enabled = true
				local col = Theme.Accent
				if State.ESP.TeamColor then
					local teamCol = plr.TeamColor and plr.TeamColor.Color
					if teamCol then col = teamCol end
					local role = plr:GetAttribute("Role") or plr:GetAttribute("Class") or plr:GetAttribute("TeamRole")
					if role then
						-- simple hash color based on role string
						local hash = 0
						for i = 1, #tostring(role) do hash = hash + string.byte(tostring(role), i) end
						col = Color3.fromHSV((hash % 360) / 360, 0.7, 0.9)
					end
				end
				h.OutlineColor = col
				h.FillColor = col
				h.OutlineTransparency = State.ESP.Outline and (State.ESP.OutlineTransparency or 0.08) or 1
				h.FillTransparency = State.ESP.FullBody and (State.ESP.FillTransparency or 0.65) or 1
			end
		end
	else
		for _, h in pairs(Highlights) do h.Enabled = false end
	end
end)

-- Fly 3D (camera oriented)
local flyConn
local function updateFly()
	if flyConn then flyConn:Disconnect() end
	if not State.Fly then return end
	flyConn = RunService.Heartbeat:Connect(function()
		local char = LocalPlayer.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		if not (hum and hrp) then return end
		hum.PlatformStand = true
		local camCF = Camera.CFrame
		local move = Vector3.zero
		if UserInputService:IsKeyDown(Enum.KeyCode.W) then move += camCF.LookVector end
		if UserInputService:IsKeyDown(Enum.KeyCode.S) then move -= camCF.LookVector end
		if UserInputService:IsKeyDown(Enum.KeyCode.A) then move -= camCF.RightVector end
		if UserInputService:IsKeyDown(Enum.KeyCode.D) then move += camCF.RightVector end
		if UserInputService:IsKeyDown(Enum.KeyCode.Space) then move += Vector3.new(0, 1, 0) end
		if UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) then move -= Vector3.new(0, 1, 0) end
		if move.Magnitude > 0 then
			move = move.Unit * State.FlySpeed
		end
		hrp.AssemblyLinearVelocity = move
	end)
end

-- Noclip
RunService.Stepped:Connect(function()
	if State.Noclip then
		local char = LocalPlayer.Character
		if char then
			for _, p in ipairs(char:GetDescendants()) do
				if p:IsA("BasePart") then p.CanCollide = false end
			end
		end
	end
end)

-- Infinite Jump
UserInputService.JumpRequest:Connect(function()
	if State.InfiniteJump then
		local hum = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
		if hum then hum:ChangeState(Enum.HumanoidStateType.Jumping) end
	end
end)

-- Fullbright
local oldLighting
local function setFullbright(on)
	if on then
		if not oldLighting then
			oldLighting = {
				Brightness = Lighting.Brightness,
				ClockTime = Lighting.ClockTime,
				FogEnd = Lighting.FogEnd,
				GlobalShadows = Lighting.GlobalShadows,
				OutdoorAmbient = Lighting.OutdoorAmbient
			}
		end
		Lighting.Brightness = 2
		Lighting.ClockTime = 14
		Lighting.FogEnd = 100000
		Lighting.GlobalShadows = false
		Lighting.OutdoorAmbient = Color3.fromRGB(128, 128, 128)
	elseif oldLighting then
		Lighting.Brightness = oldLighting.Brightness
		Lighting.ClockTime = oldLighting.ClockTime
		Lighting.FogEnd = oldLighting.FogEnd
		Lighting.GlobalShadows = oldLighting.GlobalShadows
		Lighting.OutdoorAmbient = oldLighting.OutdoorAmbient
	end
end

-- Init
rebuildFloatingDock()
updateFly()

print("[DraconsHub] Carregado com sucesso • v2.0")
print("CEO: Arthur (Majestade)")
print("© 2027 DRACONS. All rights reserved.")
