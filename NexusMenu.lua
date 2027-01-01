--[[
    NEXUS MENU v1.3 - PARTE 1/2 (Cole no topo do NexusMenu.lua)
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
local GUI_NAME = "NexusMenu_v13"

local function getGuiParent()
	local ok, hui = pcall(function()
		return (gethui and gethui()) or game:GetService("CoreGui")
	end)
	if ok and hui then return hui end
	return LocalPlayer:WaitForChild("PlayerGui")
end

local ParentGui = getGuiParent()
if ParentGui:FindFirstChild(GUI_NAME) then ParentGui[GUI_NAME]:Destroy() end
if ParentGui:FindFirstChild("NexusESP_Highlights") then ParentGui.NexusESP_Highlights:Destroy() end

local function hexToColor(hex)
	hex = tostring(hex or "7289DA"):gsub("#", "")
	if #hex ~= 6 then hex = "7289DA" end
	return Color3.fromRGB(
		tonumber(hex:sub(1, 2), 16) or 114,
		tonumber(hex:sub(3, 4), 16) or 137,
		tonumber(hex:sub(5, 6), 16) or 218
	)
end

local function deepCopy(t)
	if type(t) ~= "table" then return t end
	local r = {}
	for k, v in pairs(t) do r[k] = deepCopy(v) end
	return r
end

local DEFAULT_CONFIG = {
	Name = "ASalvar", Version = "1.3", Autosave = true,
	Theme = { Primary = "7289DA", Secondary = "14141A", Background = "0F0F14", Element = "1E1E26", ElementHover = "2A2A35", Stroke = "343442" },
	Window = { Size = {760, 470}, Pos = {0.5, -380, 0.5, -235}, Opacity = 0.08 },
	FloatingButtons = {
		Noclip = { Visible = false, Pos = {0.72, 0.24} },
		Fly = { Visible = false, Pos = {0.80, 0.24} },
		InfiniteJump = { Visible = false, Pos = {0.88, 0.24} },
		XRay = { Visible = false, Pos = {0.72, 0.38} },
		ESP = { Visible = false, Pos = {0.80, 0.38} },
		Fullbright = { Visible = false, Pos = {0.88, 0.38} },
		ShiftLock = { Visible = false, Pos = {0.72, 0.52} }
	},
	FloatingLocked = false,
	ESPSettings = {
		Enabled = false, Outline = false, FullBody = false, DisplayName = true,
		Distance = true, Tracers = false, OffScreenArrows = false, TeamColor = true,
		FillTransparency = 0.65, OutlineTransparency = 0.1
	},
	SavedWarps = {},
	Interface = { Scale = 1, Animations = true }
}

local MemoryConfigs = { ASalvar = deepCopy(DEFAULT_CONFIG), Autosave = deepCopy(DEFAULT_CONFIG) }
local FOLDER_NAME = "NexusMenu_LocalStorage"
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
	table.sort(list); return list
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
		pcall(function() local path = FOLDER_NAME .. "/" .. name .. ".json"; if isfile(path) then delfile(path) end end)
	end
end

local ActiveConfig = loadLocalConfig("Autosave") or deepCopy(DEFAULT_CONFIG)
local Theme = {
	Background = hexToColor(ActiveConfig.Theme.Background), Sidebar = hexToColor(ActiveConfig.Theme.Secondary),
	Element = hexToColor(ActiveConfig.Theme.Element), ElementHover = hexToColor(ActiveConfig.Theme.ElementHover),
	Accent = hexToColor(ActiveConfig.Theme.Primary), TextPrimary = Color3.fromRGB(245, 245, 250),
	TextSecondary = Color3.fromRGB(150, 150, 164), Stroke = hexToColor(ActiveConfig.Theme.Stroke)
}

local ThemeBindings = {}
local function bindTheme(obj, prop, key) table.insert(ThemeBindings, { obj = obj, prop = prop, key = key }); pcall(function() obj[prop] = Theme[key] end) end

local function makeIcon(parent, kind, size, color)
	local holder = Instance.new("Frame"); holder.Size = UDim2.new(0, size or 16, 0, size or 16); holder.BackgroundTransparency = 1; holder.Parent = parent
	local c = color or Theme.TextPrimary
	local function line(w, h, x, y, rot)
		local f = Instance.new("Frame"); f.Size = UDim2.new(0, w, 0, h); f.Position = UDim2.new(0.5, x, 0.5, y)
		f.AnchorPoint = Vector2.new(0.5, 0.5); f.Rotation = rot or 0; f.BackgroundColor3 = c; f.BorderSizePixel = 0; f.Parent = holder
		Instance.new("UICorner", f).CornerRadius = UDim.new(1, 0); return f
	end
	if kind == "Home" then line(12, 2, 0, -4, -35); line(12, 2, 0, -4, 35); line(10, 2, 0, 5, 0); line(2, 8, -4, 2, 0); line(2, 8, 4, 2, 0)
	elseif kind == "Player" then local h = line(6, 6, 0, -4, 0); h.UICorner.CornerRadius = UDim.new(1, 0); line(12, 6, 0, 4, 0)
	elseif kind == "Buttons" then
		for i = 0, 3 do local b = Instance.new("Frame"); b.Size = UDim2.new(0, 6, 0, 6); b.Position = UDim2.new(0.5, (i % 2 == 0) and -4 or 4, 0.5, (i < 2) and -4 or 4); b.AnchorPoint = Vector2.new(0.5, 0.5); b.BackgroundColor3 = c; b.BorderSizePixel = 0; b.Parent = holder; Instance.new("UICorner", b).CornerRadius = UDim.new(0, 2) end
	elseif kind == "Warp" then local r = line(10, 10, 0, -1, 0); r.BackgroundTransparency = 1; Instance.new("UIStroke", r).Color = c; line(2, 6, 0, 5, 0)
	elseif kind == "ESP" then local e = line(14, 8, 0, 0, 0); e.BackgroundTransparency = 1; Instance.new("UIStroke", e).Color = c; line(4, 4, 0, 0, 0)
	elseif kind == "Config" then local g = line(12, 12, 0, 0, 0); g.BackgroundTransparency = 1; Instance.new("UIStroke", g).Color = c; line(14, 2, 0, 0, 0); line(14, 2, 0, 0, 90)
	elseif kind == "Credits" then line(8, 2, -4, 0, -35); line(8, 2, -4, 0, 35); line(8, 2, 4, 0, 35); line(8, 2, 4, 0, -35)
	elseif kind == "Noclip" then line(12, 2, -1, -3, 0); line(12, 2, 1, 3, 0); line(6, 2, 5, -3, 45)
	elseif kind == "Fly" then line(12, 2, 0, -2, -15); line(10, 2, -1, 3, -15)
	elseif kind == "InfiniteJump" then line(2, 11, 0, 1, 0); line(7, 2, -2, -3, -45); line(7, 2, 2, -3, 45)
	elseif kind == "XRay" then local s = line(11, 11, -1, -1, 0); s.BackgroundTransparency = 1; Instance.new("UIStroke", s).Color = c; line(6, 2, 5, 5, 45)
	elseif kind == "Fullbright" then line(7, 7, 0, 0, 0); for a = 0, 315, 45 do local rd = math.rad(a); line(3, 1.8, math.cos(rd) * 6.5, math.sin(rd) * 6.5, a) end
	elseif kind == "ShiftLock" then local r = line(11, 11, 0, 0, 0); r.BackgroundTransparency = 1; Instance.new("UIStroke", r).Color = c; line(14, 1.5, 0, 0, 0); line(14, 1.5, 0, 0, 90) end
	return holder
end

local function Tween(obj, info, props)
	if not ActiveConfig.Interface.Animations then for k, v in pairs(props) do pcall(function() obj[k] = v end) end; return nil end
	local ti = (typeof(info) == "table") and TweenInfo.new(info.Time or 0.2, info.Style or Enum.EasingStyle.Quint, info.Direction or Enum.EasingDirection.Out) or info
	local tw = TweenService:Create(obj, ti, props); tw:Play(); return tw
end
local function addCorner(p, r) local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, r or 10); c.Parent = p; return c end
local function addStroke(p, t, tr, k) local s = Instance.new("UIStroke"); s.Thickness = t or 1; s.Transparency = tr or 0.35; s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border; s.Parent = p; bindTheme(s, "Color", k or "Stroke"); return s end

local function MakeDraggable(frame, handle, opts)
	handle = handle or frame; opts = opts or {}
	local dragging, moved, dragInput, dragStart, startPos = false, false
	handle.InputBegan:Connect(function(input)
		if frame:GetAttribute("DragLocked") == true then return end
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true; moved = false; dragStart = input.Position; startPos = frame.Position
			input.Changed:Connect(function() if input.UserInputState == Enum.UserInputState.End then dragging = false; if opts.OnEnd then opts.OnEnd(frame.Position, moved) end end end)
		end
	end)
	handle.InputChanged:Connect(function(input) if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then dragInput = input end end)
	UserInputService.InputChanged:Connect(function(input)
		if dragging and input == dragInput then
			local d = input.Position - dragStart; if d.Magnitude > 6 then moved = true end
			frame.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
		end
	end)
end

local ScreenGui = Instance.new("ScreenGui"); ScreenGui.Name = GUI_NAME; ScreenGui.ResetOnSpawn = false; ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling; ScreenGui.IgnoreGuiInset = true; ScreenGui.Parent = ParentGui
local UIScale = Instance.new("UIScale"); UIScale.Scale = ActiveConfig.Interface.Scale or 1; UIScale.Parent = ScreenGui

local savedWindowSize = UDim2.new(0, ActiveConfig.Window.Size[1] or 760, 0, ActiveConfig.Window.Size[2] or 470)
local savedWindowPos = UDim2.new(ActiveConfig.Window.Pos[1] or 0.5, ActiveConfig.Window.Pos[2] or -380, ActiveConfig.Window.Pos[3] or 0.5, ActiveConfig.Window.Pos[4] or -235)

local MainFrame = Instance.new("Frame"); MainFrame.Name = "MainFrame"; MainFrame.Size = savedWindowSize; MainFrame.Position = savedWindowPos; MainFrame.BackgroundTransparency = ActiveConfig.Window.Opacity or 0.08; MainFrame.BorderSizePixel = 0; MainFrame.ClipsDescendants = true; MainFrame.Parent = ScreenGui
bindTheme(MainFrame, "BackgroundColor3", "Background"); addCorner(MainFrame, 14); addStroke(MainFrame, 1.2, 0.25, "Stroke")
local grad = Instance.new("UIGradient"); grad.Color = ColorSequence.new(Color3.fromRGB(28, 28, 36), Color3.fromRGB(12, 12, 16)); grad.Rotation = 135; grad.Parent = MainFrame

local TopBar = Instance.new("Frame"); TopBar.Size = UDim2.new(1, 0, 0, 42); TopBar.BorderSizePixel = 0; TopBar.ZIndex = 4; TopBar.Parent = MainFrame; bindTheme(TopBar, "BackgroundColor3", "Sidebar")
local BrandLbl = Instance.new("TextLabel"); BrandLbl.Size = UDim2.new(0, 220, 1, 0); BrandLbl.Position = UDim2.new(0, 14, 0, 0); BrandLbl.BackgroundTransparency = 1; BrandLbl.Text = "NEXUS MENU  ·  v1.3"; BrandLbl.Font = Enum.Font.GothamBold; BrandLbl.TextSize = 13; BrandLbl.TextXAlignment = Enum.TextXAlignment.Left; BrandLbl.ZIndex = 5; BrandLbl.Parent = TopBar; bindTheme(BrandLbl, "TextColor3", "TextPrimary")

local MinimizeBtn = Instance.new("TextButton"); MinimizeBtn.Size = UDim2.new(0, 28, 0, 28); MinimizeBtn.Position = UDim2.new(1, -38, 0.5, -14); MinimizeBtn.Text = "-"; MinimizeBtn.Font = Enum.Font.GothamBold; MinimizeBtn.TextSize = 14; MinimizeBtn.BorderSizePixel = 0; MinimizeBtn.ZIndex = 5; MinimizeBtn.Parent = TopBar; bindTheme(MinimizeBtn, "BackgroundColor3", "Element"); bindTheme(MinimizeBtn, "TextColor3", "TextPrimary"); addCorner(MinimizeBtn, 7)

local ResizeHandle = Instance.new("TextButton"); ResizeHandle.Size = UDim2.new(0, 26, 0, 26); ResizeHandle.Position = UDim2.new(1, -26, 1, -26); ResizeHandle.BackgroundColor3 = Color3.fromRGB(24, 24, 32); ResizeHandle.BackgroundTransparency = 0.25; ResizeHandle.Text = "↘"; ResizeHandle.Font = Enum.Font.GothamBold; ResizeHandle.TextSize = 13; ResizeHandle.ZIndex = 12; ResizeHandle.Parent = MainFrame; bindTheme(ResizeHandle, "TextColor3", "TextPrimary"); addCorner(ResizeHandle, 7)
do
	local resizing, startMouse, startSize = false
	ResizeHandle.InputBegan:Connect(function(i) if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then resizing = true; startMouse = i.Position; startSize = MainFrame.Size end end)
	UserInputService.InputEnded:Connect(function(i) if resizing and (i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch) then resizing = false; savedWindowSize = MainFrame.Size; ActiveConfig.Window.Size = { MainFrame.Size.X.Offset, MainFrame.Size.Y.Offset } end end)
	UserInputService.InputChanged:Connect(function(i) if resizing and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then local d = i.Position - startMouse; MainFrame.Size = UDim2.new(0, math.clamp(startSize.X.Offset + d.X, 420, Camera.ViewportSize.X * 0.96), 0, math.clamp(startSize.Y.Offset + d.Y, 280, Camera.ViewportSize.Y * 0.92)) end end)
end

local SquareRestoreBtn = Instance.new("ImageButton"); SquareRestoreBtn.Name = "SquareRestoreBtn"; SquareRestoreBtn.Size = UDim2.new(0, 48, 0, 48); SquareRestoreBtn.Position = UDim2.new(0.5, -24, 0, 14); SquareRestoreBtn.Visible = false; SquareRestoreBtn.BorderSizePixel = 0; SquareRestoreBtn.ZIndex = 30; SquareRestoreBtn.Parent = ScreenGui; SquareRestoreBtn.BackgroundColor3 = Color3.fromRGB(16, 16, 20); addCorner(SquareRestoreBtn, 10); addStroke(SquareRestoreBtn, 1.5, 0.2, "Accent")
makeIcon(SquareRestoreBtn, "Buttons", 20, Theme.TextPrimary).Position = UDim2.new(0.5, -10, 0.5, -10)

local function OpenCentered() MainFrame.Size = savedWindowSize; MainFrame.Position = savedWindowPos; MainFrame.Visible = true; SquareRestoreBtn.Visible = false end
MinimizeBtn.MouseButton1Click:Connect(function() savedWindowSize = MainFrame.Size; savedWindowPos = MainFrame.Position; MainFrame.Visible = false; SquareRestoreBtn.Visible = true end)
SquareRestoreBtn.MouseButton1Click:Connect(OpenCentered)
MakeDraggable(MainFrame, TopBar, { OnEnd = function(pos) savedWindowPos = pos; ActiveConfig.Window.Pos = { pos.X.Scale, pos.X.Offset, pos.Y.Scale, pos.Y.Offset } end })
MakeDraggable(SquareRestoreBtn, SquareRestoreBtn)

local Sidebar = Instance.new("ScrollingFrame"); Sidebar.Size = UDim2.new(0, 156, 1, -42); Sidebar.Position = UDim2.new(0, 0, 0, 42); Sidebar.BorderSizePixel = 0; Sidebar.ScrollBarThickness = 2; Sidebar.CanvasSize = UDim2.new(0, 0, 0, 0); Sidebar.AutomaticCanvasSize = Enum.AutomaticSize.Y; Sidebar.ZIndex = 2; Sidebar.Parent = MainFrame; bindTheme(Sidebar, "BackgroundColor3", "Sidebar")
Instance.new("UIListLayout", Sidebar).Padding = UDim.new(0, 6)
local sp = Instance.new("UIPadding", Sidebar); sp.PaddingTop = UDim.new(0, 10); sp.PaddingLeft = UDim.new(0, 8); sp.PaddingRight = UDim.new(0, 8); sp.PaddingBottom = UDim.new(0, 10)

local SidebarLine = Instance.new("Frame"); SidebarLine.Size = UDim2.new(0, 1, 1, -42); SidebarLine.Position = UDim2.new(0, 156, 0, 42); SidebarLine.BorderSizePixel = 0; SidebarLine.ZIndex = 3; SidebarLine.Parent = MainFrame; bindTheme(SidebarLine, "BackgroundColor3", "Stroke")
local ContentArea = Instance.new("Frame"); ContentArea.Size = UDim2.new(1, -157, 1, -42); ContentArea.Position = UDim2.new(0, 157, 0, 42); ContentArea.BackgroundTransparency = 1; ContentArea.ClipsDescendants = true; ContentArea.Parent = MainFrame

local Tabs, ActiveTab, TabOrder = {}, nil, 0
local function CreateTab(name, iconKind)
	TabOrder += 1
	local btn = Instance.new("TextButton"); btn.Size = UDim2.new(1, 0, 0, 36); btn.LayoutOrder = TabOrder; btn.BorderSizePixel = 0; btn.Text = ""; btn.Parent = Sidebar; bindTheme(btn, "BackgroundColor3", "Sidebar"); addCorner(btn, 8)
	local ic = makeIcon(btn, iconKind or "Config", 15, Theme.TextSecondary); ic.Position = UDim2.new(0, 10, 0.5, -7)
	local lbl = Instance.new("TextLabel"); lbl.Size = UDim2.new(1, -36, 1, 0); lbl.Position = UDim2.new(0, 32, 0, 0); lbl.BackgroundTransparency = 1; lbl.Text = name; lbl.Font = Enum.Font.GothamMedium; lbl.TextSize = 12; lbl.TextXAlignment = Enum.TextXAlignment.Left; lbl.Parent = btn; bindTheme(lbl, "TextColor3", "TextSecondary")
	local page = Instance.new("ScrollingFrame"); page.Size = UDim2.new(1, 0, 1, 0); page.BackgroundTransparency = 1; page.BorderSizePixel = 0; page.ScrollBarThickness = 3; page.CanvasSize = UDim2.new(0, 0, 0, 0); page.AutomaticCanvasSize = Enum.AutomaticSize.Y; page.Visible = false; page.Parent = ContentArea
	Instance.new("UIListLayout", page).Padding = UDim.new(0, 10)
	local pd = Instance.new("UIPadding", page); pd.PaddingTop = UDim.new(0, 12); pd.PaddingLeft = UDim.new(0, 14); pd.PaddingRight = UDim.new(0, 14); pd.PaddingBottom = UDim.new(0, 16)
	local function selectTab()
		if ActiveTab == name then return end; ActiveTab = name
		for k, info in pairs(Tabs) do local active = (k == name); info.Page.Visible = active; info.Btn.BackgroundColor3 = active and Theme.Element or Theme.Sidebar; info.Lbl.TextColor3 = active and Theme.TextPrimary or Theme.TextSecondary end
	end
	btn.MouseButton1Click:Connect(selectTab); Tabs[name] = { Btn = btn, Lbl = lbl, Page = page }
	if TabOrder == 1 then selectTab() end; return page
end

local function CreateCard(parent, title, h)
	local c = Instance.new("Frame"); c.Size = UDim2.new(1, 0, 0, h or 90); c.BorderSizePixel = 0; c.Parent = parent; bindTheme(c, "BackgroundColor3", "Sidebar"); addCorner(c, 10); addStroke(c, 1, 0.35, "Stroke")
	if title then local l = Instance.new("TextLabel"); l.Size = UDim2.new(1, -24, 0, 20); l.Position = UDim2.new(0, 12, 0, 8); l.BackgroundTransparency = 1; l.Text = title:upper(); l.Font = Enum.Font.GothamBold; l.TextSize = 10; l.TextXAlignment = Enum.TextXAlignment.Left; l.Parent = c; bindTheme(l, "TextColor3", "TextSecondary") end
	return c
end
local function AddLabel(parent, text, y) local l = Instance.new("TextLabel"); l.Size = UDim2.new(1, -24, 0, 20); l.Position = UDim2.new(0, 12, 0, y or 32); l.BackgroundTransparency = 1; l.Text = text; l.Font = Enum.Font.Gotham; l.TextSize = 12; l.TextXAlignment = Enum.TextXAlignment.Left; l.Parent = parent; bindTheme(l, "TextColor3", "TextPrimary"); return l end
local function AddButton(parent, text, cb) local b = Instance.new("TextButton"); b.Size = UDim2.new(1, 0, 0, 36); b.BorderSizePixel = 0; b.Text = text; b.Font = Enum.Font.GothamMedium; b.TextSize = 12; b.Parent = parent; bindTheme(b, "BackgroundColor3", "Element"); bindTheme(b, "TextColor3", "TextPrimary"); addCorner(b, 8); addStroke(b, 1, 0.4, "Stroke"); b.MouseButton1Click:Connect(function() if cb then cb() end end); return b end

local function AddToggle(parent, title, desc, defaultVal, cb)
	local row = Instance.new("Frame"); row.Size = UDim2.new(1, 0, 0, desc and 54 or 42); row.BorderSizePixel = 0; row.Parent = parent; bindTheme(row, "BackgroundColor3", "Element"); addCorner(row, 8); addStroke(row, 1, 0.45, "Stroke")
	local t = Instance.new("TextLabel"); t.Size = UDim2.new(1, -76, 0, 20); t.Position = UDim2.new(0, 12, 0, desc and 7 or 11); t.BackgroundTransparency = 1; t.Text = title; t.Font = Enum.Font.GothamMedium; t.TextSize = 12; t.TextXAlignment = Enum.TextXAlignment.Left; t.Parent = row; bindTheme(t, "TextColor3", "TextPrimary")
	if desc then local d = Instance.new("TextLabel"); d.Size = UDim2.new(1, -76, 0, 18); d.Position = UDim2.new(0, 12, 0, 27); d.BackgroundTransparency = 1; d.Text = desc; d.Font = Enum.Font.Gotham; d.TextSize = 10; d.TextXAlignment = Enum.TextXAlignment.Left; d.Parent = row; bindTheme(d, "TextColor3", "TextSecondary") end
	local track = Instance.new("TextButton"); track.Size = UDim2.new(0, 44, 0, 24); track.Position = UDim2.new(1, -56, 0.5, -12); track.Text = ""; track.BorderSizePixel = 0; track.Parent = row; addCorner(track, 12)
	local knob = Instance.new("Frame"); knob.Size = UDim2.new(0, 18, 0, 18); knob.Position = UDim2.new(0, 3, 0.5, -9); knob.BorderSizePixel = 0; knob.Parent = track; addCorner(knob, 9)
	local state = defaultVal == true
	local function applyVisual(v) state = v; Tween(knob, {Time = 0.16}, { Position = v and UDim2.new(1, -21, 0.5, -9) or UDim2.new(0, 3, 0.5, -9) }); track.BackgroundColor3 = v and Color3.fromRGB(255, 255, 255) or Theme.Stroke; knob.BackgroundColor3 = v and Color3.fromRGB(18, 18, 23) or Color3.fromRGB(255, 255, 255) end
	applyVisual(state); track.MouseButton1Click:Connect(function() applyVisual(not state); if cb then cb(state) end end)
	return { Set = function(v) applyVisual(v) end, Get = function() return state end }
end

local function AddSlider(parent, labelText, minV, maxV, defV, cb)
	local f = Instance.new("Frame"); f.Size = UDim2.new(1, 0, 0, 60); f.BorderSizePixel = 0; f.Parent = parent; bindTheme(f, "BackgroundColor3", "Element"); addCorner(f, 8); addStroke(f, 1, 0.45, "Stroke")
	local l = Instance.new("TextLabel"); l.Size = UDim2.new(0.65, 0, 0, 20); l.Position = UDim2.new(0, 12, 0, 8); l.BackgroundTransparency = 1; l.Text = labelText; l.Font = Enum.Font.GothamMedium; l.TextSize = 12; l.TextXAlignment = Enum.TextXAlignment.Left; l.Parent = f; bindTheme(l, "TextColor3", "TextPrimary")
	local valLbl = Instance.new("TextLabel"); valLbl.Size = UDim2.new(0, 64, 0, 22); valLbl.Position = UDim2.new(1, -76, 0, 7); valLbl.Text = tostring(defV); valLbl.Font = Enum.Font.GothamBold; valLbl.TextSize = 11; valLbl.BorderSizePixel = 0; valLbl.Parent = f; bindTheme(valLbl, "BackgroundColor3", "Sidebar"); bindTheme(valLbl, "TextColor3", "TextPrimary"); addCorner(valLbl, 6)
	local bar = Instance.new("Frame"); bar.Size = UDim2.new(1, -24, 0, 6); bar.Position = UDim2.new(0, 12, 0, 41); bar.BorderSizePixel = 0; bar.Parent = f; bindTheme(bar, "BackgroundColor3", "Sidebar"); addCorner(bar, 3)
	local fill = Instance.new("Frame"); fill.Size = UDim2.new(0, 0, 1, 0); fill.BorderSizePixel = 0; fill.Parent = bar; bindTheme(fill, "BackgroundColor3", "Accent"); addCorner(fill, 3)
	local cur = defV
	local function setV(v) v = math.clamp(tonumber(v) or minV, minV, maxV); v = math.round(v * 100) / 100; cur = v; fill.Size = UDim2.new((v - minV) / math.max(0.01, maxV - minV), 0, 1, 0); valLbl.Text = tostring(v); if cb then cb(v) end end
	setV(defV); local drag = false
	local function upd(x) setV(minV + (maxV - minV) * math.clamp((x - bar.AbsolutePosition.X) / math.max(1, bar.AbsoluteSize.X), 0, 1)) end
	bar.InputBegan:Connect(function(i) if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then drag = true; upd(i.Position.X) end end)
	UserInputService.InputEnded:Connect(function(i) if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then drag = false end end)
	UserInputService.InputChanged:Connect(function(i) if drag and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then upd(i.Position.X) end end)
	return { Set = setV, Get = function() return cur end }
end

local Pages = { Home = CreateTab("Inicio", "Home"), Player = CreateTab("Player", "Player"), Buttons = CreateTab("Botoes", "Buttons"), Warp = CreateTab("Warp", "Warp"), ESP = CreateTab("ESP", "ESP"), Config = CreateTab("Configuracoes", "Config"), Credits = CreateTab("Creditos", "Credits") }
--[[
    NEXUS MENU v1.3 - PARTE 2/2 (Cole logo abaixo da Parte 1/2)
]]

local State = { Noclip = false, Fly = false, FlySpeed = 50, InfiniteJump = false, AntiFling = false, XRay = false, Fullbright = false, ShiftLock = false, ESP = ActiveConfig.ESPSettings }
State.ESP.TeamColor = (State.ESP.TeamColor ~= nil) and State.ESP.TeamColor or true
local ToggleRefs, FloatButtons, FloatLEDs = {}, {}, {}

local function autosaveNow()
	if ActiveConfig.Autosave then
		ActiveConfig.Window.Size = { MainFrame.Size.X.Offset, MainFrame.Size.Y.Offset }
		ActiveConfig.Window.Pos = { savedWindowPos.X.Scale, savedWindowPos.X.Offset, savedWindowPos.Y.Scale, savedWindowPos.Y.Offset }
		saveLocalConfig("Autosave", ActiveConfig)
	end
end

local shiftConn
local function setShiftLock(enabled)
	State.ShiftLock = enabled
	pcall(function() LocalPlayer.DevEnableMouseLock = enabled end)
	if shiftConn then shiftConn:Disconnect(); shiftConn = nil end
	if enabled then
		shiftConn = RunService.RenderStepped:Connect(function()
			local char = LocalPlayer.Character; local root = char and char:FindFirstChild("HumanoidRootPart"); local hum = char and char:FindFirstChildOfClass("Humanoid")
			if not root or not hum then return end
			pcall(function()
				if not UserInputService.TouchEnabled then UserInputService.MouseBehavior = Enum.MouseBehavior.LockCenter end
				hum.AutoRotate = false
				local _, y = Camera.CFrame.Rotation:ToEulerAnglesYXZ()
				root.CFrame = CFrame.new(root.Position) * CFrame.Angles(0, y, 0)
				Camera.CFrame = Camera.CFrame * CFrame.new(1.75, 0, 0)
			end)
		end)
	else
		pcall(function()
			local hum = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
			if hum then hum.AutoRotate = true end
			if not UserInputService.TouchEnabled then UserInputService.MouseBehavior = Enum.MouseBehavior.Default end
		end)
	end
end

local function setFeatureState(key, val)
	State[key] = val
	if ToggleRefs[key] then ToggleRefs[key].Set(val) end
	local led = FloatLEDs[key]
	if led then led.BackgroundColor3 = val and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(52, 52, 62) end
	if key == "XRay" then
		for _, obj in ipairs(workspace:GetDescendants()) do
			if obj:IsA("BasePart") and not obj:IsDescendantOf(LocalPlayer.Character or workspace) then
				if val then
					if obj:GetAttribute("NexusOrigT") == nil then obj:SetAttribute("NexusOrigT", obj.LocalTransparencyModifier) end
					obj.LocalTransparencyModifier = math.max(obj.LocalTransparencyModifier, 0.72)
				else
					local orig = obj:GetAttribute("NexusOrigT"); if orig ~= nil then obj.LocalTransparencyModifier = orig end
				end
			end
		end
	elseif key == "Fullbright" then Lighting.Brightness = val and 3 or 1; Lighting.GlobalShadows = not val
	elseif key == "ShiftLock" then setShiftLock(val)
	elseif key == "ESP" then State.ESP.Enabled = val
	elseif key == "Fly" then
		local hum = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
		if hum then hum.PlatformStand = val end
	end
	autosaveNow()
end

-- INICIO (com foto do jogador, badges, estatisticas e servidor)
local Welcome = CreateCard(Pages.Home, "Welcome Back", 128)
local AvatarImg = Instance.new("ImageLabel"); AvatarImg.Size = UDim2.new(0, 74, 0, 74); AvatarImg.Position = UDim2.new(1, -88, 0.5, -37); AvatarImg.BackgroundColor3 = Theme.Element; AvatarImg.BorderSizePixel = 0; AvatarImg.Parent = Welcome; addCorner(AvatarImg, 12); addStroke(AvatarImg, 1, 0.35, "Stroke")
task.spawn(function()
	local ok, url = pcall(function() return Players:GetUserThumbnailAsync(LocalPlayer.UserId, Enum.ThumbnailType.AvatarBust, Enum.ThumbnailSize.Size150x150) end)
	if ok and url then AvatarImg.Image = url end
end)
AddLabel(Welcome, LocalPlayer.DisplayName, 30).Font = Enum.Font.GothamBold
AddLabel(Welcome, "@" .. LocalPlayer.Name, 52).TextColor3 = Theme.TextSecondary
local chipRow = Instance.new("Frame"); chipRow.Size = UDim2.new(1, -110, 0, 26); chipRow.Position = UDim2.new(0, 12, 0, 82); chipRow.BackgroundTransparency = 1; chipRow.Parent = Welcome
local cl = Instance.new("UIListLayout", chipRow); cl.FillDirection = Enum.FillDirection.Horizontal; cl.Padding = UDim.new(0, 6)
for _, txt in ipairs({ "Free", "Name", "Avatar" }) do
	local ch = Instance.new("TextLabel"); ch.Size = UDim2.new(0, 66, 1, 0); ch.Text = txt; ch.Font = Enum.Font.GothamMedium; ch.TextSize = 11; ch.BorderSizePixel = 0; ch.Parent = chipRow; bindTheme(ch, "BackgroundColor3", "Element"); bindTheme(ch, "TextColor3", "TextPrimary"); addCorner(ch, 6)
end

local StatsCard = CreateCard(Pages.Home, "Session Statistics", 136)
local StatsLbl = AddLabel(StatsCard, "FPS: 60  |  PING: 0ms", 32); StatsLbl.Font = Enum.Font.GothamBold
local MetaLbl = AddLabel(StatsCard, "Players: 0/0  |  Session: 0s", 104); MetaLbl.TextColor3 = Theme.TextSecondary
local Bars = {}; local Graph = Instance.new("Frame"); Graph.Size = UDim2.new(1, -24, 0, 42); Graph.Position = UDim2.new(0, 12, 0, 56); Graph.BorderSizePixel = 0; Graph.Parent = StatsCard; bindTheme(Graph, "BackgroundColor3", "Element"); addCorner(Graph, 6)
for i = 1, 24 do local b = Instance.new("Frame"); b.Size = UDim2.new(1 / 24, -2, 0.3, 0); b.Position = UDim2.new((i - 1) / 24, 1, 0.7, 0); b.BorderSizePixel = 0; b.Parent = Graph; bindTheme(b, "BackgroundColor3", "Accent"); addCorner(b, 2); Bars[i] = b end

local ServerCard = CreateCard(Pages.Home, "Server Info", 98)
AddLabel(ServerCard, "PlaceId: " .. tostring(game.PlaceId) .. "  |  JobId: " .. tostring(game.JobId):sub(1, 12), 30)
local srvRow = Instance.new("Frame"); srvRow.Size = UDim2.new(1, -24, 0, 32); srvRow.Position = UDim2.new(0, 12, 0, 56); srvRow.BackgroundTransparency = 1; srvRow.Parent = ServerCard
local srl = Instance.new("UIListLayout", srvRow); srl.FillDirection = Enum.FillDirection.Horizontal; srl.Padding = UDim.new(0, 6)
local function srvBtn(txt, fn) local b = Instance.new("TextButton"); b.Size = UDim2.new(0.25, -5, 1, 0); b.Text = txt; b.Font = Enum.Font.GothamMedium; b.TextSize = 11; b.BorderSizePixel = 0; b.Parent = srvRow; bindTheme(b, "BackgroundColor3", "Element"); bindTheme(b, "TextColor3", "TextPrimary"); addCorner(b, 6); b.MouseButton1Click:Connect(fn) end
srvBtn("Rejoin", function() pcall(function() TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, LocalPlayer) end) end)
srvBtn("Hop", function() pcall(function() TeleportService:Teleport(game.PlaceId, LocalPlayer) end) end)
srvBtn("Lowest", function() pcall(function() TeleportService:Teleport(game.PlaceId, LocalPlayer) end) end)
srvBtn("Job ID", function() pcall(function() if setclipboard then setclipboard(tostring(game.JobId)) end end) end)

-- PLAYER
AddSlider(Pages.Player, "Walk Speed", 8, 120, 16, function(v) local h = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid"); if h then h.WalkSpeed = v end end)
AddSlider(Pages.Player, "Jump Power", 16, 160, 50, function(v) local h = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid"); if h then h.UseJumpPower = true; h.JumpPower = v end end)
ToggleRefs.AntiFling = AddToggle(Pages.Player, "Anti-Fling", "Reduz impulso angular externo", false, function(v) State.AntiFling = v end)
ToggleRefs.Noclip = AddToggle(Pages.Player, "Noclip", "Walk through walls", false, function(v) setFeatureState("Noclip", v) end)
ToggleRefs.InfiniteJump = AddToggle(Pages.Player, "Infinite Jump", "Jump mid-air", false, function(v) setFeatureState("InfiniteJump", v) end)
ToggleRefs.Fly = AddToggle(Pages.Player, "Fly", "Olha na direcao da camera e voa 3D", false, function(v) setFeatureState("Fly", v) end)
AddSlider(Pages.Player, "Fly Speed", 16, 150, 50, function(v) State.FlySpeed = v end)
UserInputService.JumpRequest:Connect(function() if State.InfiniteJump then local h = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid"); if h then h:ChangeState(Enum.HumanoidStateType.Jumping) end end end)

-- BOTOES FLUTUANTES (clique sempre funciona mesmo com Lock Dock)
local FloatDefs = {
	{ Key = "Noclip", Name = "Noclip", Icon = "Noclip" }, { Key = "Fly", Name = "Fly", Icon = "Fly" },
	{ Key = "InfiniteJump", Name = "Inf Jump", Icon = "InfiniteJump" }, { Key = "XRay", Name = "X-Ray", Icon = "XRay" },
	{ Key = "ESP", Name = "ESP", Icon = "ESP" }, { Key = "Fullbright", Name = "Fullbright", Icon = "Fullbright" },
	{ Key = "ShiftLock", Name = "ShiftLock", Icon = "ShiftLock" }
}
local FloatHolder = Instance.new("Frame"); FloatHolder.Name = "FloatingDockFree"; FloatHolder.Size = UDim2.new(1, 0, 1, 0); FloatHolder.BackgroundTransparency = 1; FloatHolder.ZIndex = 20; FloatHolder.Parent = ScreenGui

local function bindFloatButton(btn, def)
	local dragging, moved, dragStart, startPos, activeInput = false, false
	btn.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			activeInput = input; moved = false; dragStart = input.Position; startPos = btn.Position; dragging = (ActiveConfig.FloatingLocked ~= true)
		end
	end)
	UserInputService.InputChanged:Connect(function(input)
		if dragging and input == activeInput and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType.Touch) then
			local d = input.Position - dragStart; if d.Magnitude > 7 then moved = true end
			btn.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if input == activeInput then
			if dragging and ActiveConfig.FloatingButtons[def.Key] then ActiveConfig.FloatingButtons[def.Key].Pos = { btn.Position.X.Scale, btn.Position.Y.Scale }; autosaveNow() end
			if not moved then setFeatureState(def.Key, not State[def.Key]) end
			dragging = false; activeInput = nil
		end
	end)
end

local function rebuildFloatingDock()
	for _, def in ipairs(FloatDefs) do
		local cfg = ActiveConfig.FloatingButtons[def.Key]; local btn = FloatButtons[def.Key]
		if not btn then
			btn = Instance.new("TextButton"); btn.Name = "Float_" .. def.Key; btn.Size = UDim2.new(0, 58, 0, 58); btn.BackgroundColor3 = Color3.fromRGB(14, 14, 18); btn.BackgroundTransparency = 0.08; btn.Text = ""; btn.BorderSizePixel = 0; btn.Parent = FloatHolder
			addCorner(btn, 9); addStroke(btn, 1, 0.35, "Stroke")
			local led = Instance.new("Frame"); led.Size = UDim2.new(0, 6, 0, 6); led.Position = UDim2.new(1, -11, 0, 5); led.BackgroundColor3 = Color3.fromRGB(52, 52, 62); led.BorderSizePixel = 0; led.Parent = btn; addCorner(led, 3); FloatLEDs[def.Key] = led
			local ic = makeIcon(btn, def.Icon, 17, Color3.fromRGB(245, 245, 250)); ic.Position = UDim2.new(0.5, -8.5, 0, 12)
			local lbl = Instance.new("TextLabel"); lbl.Size = UDim2.new(1, -4, 0, 14); lbl.Position = UDim2.new(0, 2, 1, -19); lbl.BackgroundTransparency = 1; lbl.Text = def.Name; lbl.Font = Enum.Font.GothamBold; lbl.TextSize = 8; lbl.TextColor3 = Color3.fromRGB(235, 235, 242); lbl.Parent = btn
			bindFloatButton(btn, def); FloatButtons[def.Key] = btn
		end
		btn.Visible = cfg and cfg.Visible == true
		local p = (cfg and cfg.Pos) or {0.75, 0.35}; btn.Position = UDim2.new(p[1], 0, p[2], 0)
	end
end

AddToggle(Pages.Buttons, "Lock Dock", "Trava posicao (clique continua funcionando)", ActiveConfig.FloatingLocked, function(v) ActiveConfig.FloatingLocked = v; rebuildFloatingDock(); autosaveNow() end)
for _, def in ipairs(FloatDefs) do
	local cfg = ActiveConfig.FloatingButtons[def.Key]
	AddToggle(Pages.Buttons, def.Name, "Exibir botao flutuante quadrado", cfg and cfg.Visible or false, function(v)
		if not ActiveConfig.FloatingButtons[def.Key] then ActiveConfig.FloatingButtons[def.Key] = { Visible = false, Pos = {0.75, 0.35} } end
		ActiveConfig.FloatingButtons[def.Key].Visible = v; rebuildFloatingDock(); autosaveNow()
	end)
end

-- WARP
AddButton(Pages.Warp, "Create Warp", function() local root = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart"); if root then table.insert(ActiveConfig.SavedWarps, { Name = "Warp" .. (#ActiveConfig.SavedWarps + 1), Pos = { root.Position.X, root.Position.Y, root.Position.Z } }); autosaveNow() end end)

-- ESP COMPLETO + COR POR TIME/CLASSE
ToggleRefs.ESP = AddToggle(Pages.ESP, "Master ESP", "Ativa os recursos visuais selecionados", State.ESP.Enabled, function(v) setFeatureState("ESP", v) end)
AddToggle(Pages.ESP, "Team / Class Color", "Identifica equipes ou classes usando cores diferentes", State.ESP.TeamColor, function(v) State.ESP.TeamColor = v; autosaveNow() end)
AddToggle(Pages.ESP, "ESP Outline", "Contorno atraves das paredes", State.ESP.Outline, function(v) State.ESP.Outline = v; autosaveNow() end)
AddToggle(Pages.ESP, "Full Body ESP", "Preenchimento Highlight no corpo", State.ESP.FullBody, function(v) State.ESP.FullBody = v; autosaveNow() end)
AddToggle(Pages.ESP, "Display Name ESP", "Nome acima da cabeca", State.ESP.DisplayName, function(v) State.ESP.DisplayName = v; autosaveNow() end)
AddToggle(Pages.ESP, "Distance ESP", "Distancia em studs", State.ESP.Distance, function(v) State.ESP.Distance = v; autosaveNow() end)
AddToggle(Pages.ESP, "Tracers", "Linhas ate os jogadores", State.ESP.Tracers, function(v) State.ESP.Tracers = v; autosaveNow() end)
AddToggle(Pages.ESP, "Off-Screen Arrows", "Setas para jogadores fora da tela", State.ESP.OffScreenArrows, function(v) State.ESP.OffScreenArrows = v; autosaveNow() end)
local espSearch = ""; local sb = Instance.new("TextBox"); sb.Size = UDim2.new(1, 0, 0, 34); sb.PlaceholderText = "Search player..."; sb.Text = ""; sb.Font = Enum.Font.Gotham; sb.TextSize = 12; sb.BorderSizePixel = 0; sb.Parent = Pages.ESP; bindTheme(sb, "BackgroundColor3", "Element"); bindTheme(sb, "TextColor3", "TextPrimary"); addCorner(sb, 8)
sb:GetPropertyChangedSignal("Text"):Connect(function() espSearch = sb.Text:lower() end)

-- CONFIGURACOES (Local Storage)
local cfgName = "ASalvar"; local savedLbl = AddLabel(Pages.Config, "Saved Configs: " .. table.concat(listLocalConfigs(), ", "), 8)
local cn = Instance.new("TextBox"); cn.Size = UDim2.new(1, 0, 0, 34); cn.Text = "ASalvar"; cn.Font = Enum.Font.Gotham; cn.TextSize = 12; cn.BorderSizePixel = 0; cn.Parent = Pages.Config; bindTheme(cn, "BackgroundColor3", "Element"); bindTheme(cn, "TextColor3", "TextPrimary"); addCorner(cn, 8)
cn.FocusLost:Connect(function() if cn.Text ~= "" then cfgName = cn.Text end end)
AddSlider(Pages.Config, "UI Opacity", 0, 0.65, ActiveConfig.Window.Opacity or 0.08, function(v) ActiveConfig.Window.Opacity = v; MainFrame.BackgroundTransparency = v; autosaveNow() end)
AddButton(Pages.Config, "Save Config", function() saveLocalConfig(cfgName, ActiveConfig); savedLbl.Text = "Saved Configs: " .. table.concat(listLocalConfigs(), ", ") end)
AddButton(Pages.Config, "Load Config", function()
	local loaded = loadLocalConfig(cfgName)
	if loaded then ActiveConfig = loaded; State.ESP = ActiveConfig.ESPSettings; UIScale.Scale = ActiveConfig.Interface.Scale or 1; MainFrame.BackgroundTransparency = ActiveConfig.Window.Opacity or 0.08; if ActiveConfig.Window.Size then savedWindowSize = UDim2.new(0, ActiveConfig.Window.Size[1], 0, ActiveConfig.Window.Size[2]); MainFrame.Size = savedWindowSize end; rebuildFloatingDock() end
end)
AddButton(Pages.Config, "Delete Config", function() if cfgName ~= "ASalvar" then deleteLocalConfig(cfgName); savedLbl.Text = "Saved Configs: " .. table.concat(listLocalConfigs(), ", ") end end)
AddToggle(Pages.Config, "Autosave Config", "Salva automaticamente no local storage", ActiveConfig.Autosave ~= false, function(v) ActiveConfig.Autosave = v; autosaveNow() end)
AddButton(Pages.Config, "Delete Autosave Config", function() deleteLocalConfig("Autosave"); ActiveConfig = deepCopy(DEFAULT_CONFIG); rebuildFloatingDock() end)

-- CREDITOS
local Cred = CreateCard(Pages.Credits, "NEXUS MENU", 110); AddLabel(Cred, "NEXUS MENU v1.3 · Local Storage", 32); AddLabel(Cred, "NEXUS MENU · Designed with precision.", 62).TextColor3 = Theme.Accent

-- ESP + FLY REAL + LOOPS
local espFolder = Instance.new("Folder"); espFolder.Name = "NexusESP_Highlights"; espFolder.Parent = ParentGui
local hasDrawing = (type(Drawing) == "table" and type(Drawing.new) == "function")
local TracerLines, ArrowTris, TracerFrames = {}, {}, {}
local function getTracerFrame(k) if not TracerFrames[k] then local f = Instance.new("Frame"); f.Size = UDim2.new(0, 2, 0, 2); f.AnchorPoint = Vector2.new(0.5, 0.5); f.BorderSizePixel = 0; f.ZIndex = 12; f.Parent = ScreenGui; TracerFrames[k] = f end; return TracerFrames[k] end
local function getLine(k) if not hasDrawing then return nil end; if not TracerLines[k] then local l = Drawing.new("Line"); l.Thickness = 1.5; TracerLines[k] = l end; return TracerLines[k] end
local function getTri(k) if not hasDrawing then return nil end; if not ArrowTris[k] then local t = Drawing.new("Triangle"); t.Filled = true; ArrowTris[k] = t end; return ArrowTris[k] end

local function getPlayerRoleColor(p)
	if not State.ESP.TeamColor then return Theme.Accent end
	local char = p.Character
	if char then
		local rAttr = char:GetAttribute("Role") or char:GetAttribute("Class") or char:GetAttribute("TeamRole")
		if type(rAttr) == "string" then
			local r = rAttr:lower()
			if r:find("murd") or r:find("killer") or r:find("red") then return Color3.fromRGB(235, 70, 80) end
			if r:find("sher") or r:find("cop") or r:find("blue") then return Color3.fromRGB(80, 155, 255) end
			if r:find("inn") or r:find("green") then return Color3.fromRGB(90, 220, 130) end
		end
	end
	if p.Team and p.Team.TeamColor then return p.Team.TeamColor.Color end
	if p.TeamColor then return p.TeamColor.Color end
	return Theme.Accent
end

local startClock, fpsAcc, fpsFrames, fpsNow = os.clock(), 0, 0, 60
RunService.RenderStepped:Connect(function(dt)
	fpsAcc += dt; fpsFrames += 1; if fpsAcc >= 0.4 then fpsNow = math.round(fpsFrames / fpsAcc); fpsAcc = 0; fpsFrames = 0 end
	local vp = Camera.ViewportSize
	for _, p in ipairs(Players:GetPlayers()) do
		local key = p.UserId; local line, tri, tf = getLine(key), getTri(key), getTracerFrame(key)
		local char = p.Character; local root = char and char:FindFirstChild("HumanoidRootPart"); local myRoot = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
		local match = (espSearch == "" or p.Name:lower():find(espSearch, 1, true) or p.DisplayName:lower():find(espSearch, 1, true))
		local active = State.ESP.Enabled and p ~= LocalPlayer and root and match
		local hl = espFolder:FindFirstChild("HL_" .. key)
		if active then
			local col = getPlayerRoleColor(p)
			if State.ESP.Outline or State.ESP.FullBody then
				if not hl then hl = Instance.new("Highlight"); hl.Name = "HL_" .. key; hl.Parent = espFolder end
				hl.Enabled = true; hl.Adornee = char; hl.OutlineColor = col; hl.FillColor = col
				hl.OutlineTransparency = State.ESP.Outline and State.ESP.OutlineTransparency or 1; hl.FillTransparency = State.ESP.FullBody and State.ESP.FillTransparency or 1
			elseif hl then hl.Enabled = false end
			local head = char:FindFirstChild("Head"); local bb = head and head:FindFirstChild("NexusBB")
			if State.ESP.DisplayName or State.ESP.Distance then
				if head and not bb then
					bb = Instance.new("BillboardGui"); bb.Name = "NexusBB"; bb.Size = UDim2.new(0, 160, 0, 34); bb.StudsOffset = Vector3.new(0, 2.5, 0); bb.AlwaysOnTop = true; bb.Parent = head
					local tl = Instance.new("TextLabel"); tl.Name = "Lbl"; tl.Size = UDim2.new(1, 0, 1, 0); tl.BackgroundTransparency = 1; tl.Font = Enum.Font.GothamBold; tl.TextSize = 11; tl.Parent = bb
				end
				if bb then
					bb.Enabled = true; local dist = myRoot and math.round((root.Position - myRoot.Position).Magnitude) or 0
					local parts = {}; if State.ESP.DisplayName then table.insert(parts, p.DisplayName) end; if State.ESP.Distance then table.insert(parts, dist .. "st") end
					bb.Lbl.Text = table.concat(parts, " | "); bb.Lbl.TextColor3 = col
				end
			elseif bb then bb.Enabled = false end
			local screenPos, onScreen = Camera:WorldToViewportPoint(root.Position)
			if line then line.Visible = State.ESP.Tracers and onScreen; line.Color = col; if line.Visible then line.From = Vector2.new(vp.X / 2, vp.Y); line.To = Vector2.new(screenPos.X, screenPos.Y) end end
			tf.Visible = (not hasDrawing) and State.ESP.Tracers and onScreen; tf.BackgroundColor3 = col
			if tf.Visible then local a, b = Vector2.new(vp.X / 2, vp.Y), Vector2.new(screenPos.X, screenPos.Y); local diff = b - a; tf.Position = UDim2.new(0, (a.X + b.X) / 2, 0, (a.Y + b.Y) / 2); tf.Size = UDim2.new(0, diff.Magnitude, 0, 1.5); tf.Rotation = math.deg(math.atan2(diff.Y, diff.X)) end
			if tri then tri.Visible = State.ESP.OffScreenArrows and not onScreen; tri.Color = col; if tri.Visible then local center = Vector2.new(vp.X / 2, vp.Y / 2); local dir = (Vector2.new(screenPos.X, screenPos.Y) - center).Unit; local tip = center + dir * math.min(vp.X, vp.Y) * 0.35; local perp = Vector2.new(-dir.Y, dir.X); tri.PointA = tip; tri.PointB = tip - dir * 14 + perp * 7; tri.PointC = tip - dir * 14 - perp * 7 end end
		else
			if hl then hl.Enabled = false end
			if char then local head = char:FindFirstChild("Head"); local bb = head and head:FindFirstChild("NexusBB"); if bb then bb.Enabled = false end end
			if line then line.Visible = false end; if tri then tri.Visible = false end; tf.Visible = false
		end
	end
end)

RunService.Stepped:Connect(function()
	local char = LocalPlayer.Character; if not char then return end
	if State.Noclip or State.Fly then for _, part in ipairs(char:GetDescendants()) do if part:IsA("BasePart") then part.CanCollide = false end end end
	if State.AntiFling then local root = char:FindFirstChild("HumanoidRootPart"); if root then root.RotVelocity = Vector3.zero end end
end)

RunService.Heartbeat:Connect(function()
	if State.Fly and LocalPlayer.Character then
		local root = LocalPlayer.Character:FindFirstChild("HumanoidRootPart"); local hum = LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
		if root and hum then
			hum.PlatformStand = true
			local look = Camera.CFrame.LookVector; local right = Camera.CFrame.RightVector
			local move = hum.MoveDirection
			local dir = Vector3.zero
			if move.Magnitude > 0.05 then
				local forwardAmt = move:Dot(Vector3.new(look.X, 0, look.Z).Unit)
				local rightAmt = move:Dot(Vector3.new(right.X, 0, right.Z).Unit)
				dir = (look * forwardAmt + right * rightAmt)
			end
			local vY = (UserInputService:IsKeyDown(Enum.KeyCode.Space) and 1 or 0) - (UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) and 1 or 0)
			root.CFrame = CFrame.lookAt(root.Position, root.Position + look)
			root.AssemblyLinearVelocity = dir * State.FlySpeed + Vector3.new(0, vY * State.FlySpeed * 0.7, 0)
		end
	end
end)

task.spawn(function()
	while ScreenGui.Parent do
		local ping = 0; pcall(function() ping = math.round(Stats.Network.ServerStatsItem["Data Ping"]:GetValue()) end)
		StatsLbl.Text = string.format("FPS: %d  |  PING: %dms", fpsNow, ping)
		MetaLbl.Text = string.format("Players: %d/%d  |  Session: %ds", #Players:GetPlayers(), Players.MaxPlayers, math.floor(os.clock() - startClock))
		local n = math.clamp(fpsNow / 60, 0.15, 1)
		for i = 1, #Bars - 1 do Bars[i].Size = Bars[i + 1].Size; Bars[i].Position = UDim2.new((i - 1) / #Bars, 1, 1 - Bars[i].Size.Y.Scale, 0) end
		Bars[#Bars].Size = UDim2.new(1 / #Bars, -2, n, 0); Bars[#Bars].Position = UDim2.new((#Bars - 1) / #Bars, 1, 1 - n, 0)
		task.wait(0.5)
	end
end)

saveLocalConfig("ASalvar", ActiveConfig)
rebuildFloatingDock()
OpenCentered()
