local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local HttpService = game:GetService("HttpService")
local RunService = game:GetService("RunService")
local TextService = game:GetService("TextService")
local Lighting = game:GetService("Lighting")
local Debris = game:GetService("Debris")
local player = Players.LocalPlayer

local WHITE = Color3.new(1, 1, 1)
local FONT = Enum.Font.GothamBold
local Y = Enum.AutomaticSize.Y
local X = Enum.AutomaticSize.X

local Library = {}

Library.Themes = {
	Dark = {
		Accent = Color3.fromRGB(30, 144, 255), Bg = Color3.fromRGB(31, 31, 31), Card = Color3.fromRGB(36, 36, 36),
		Row = Color3.fromRGB(43, 43, 43), RowHover = Color3.fromRGB(54, 54, 54), Field = Color3.fromRGB(30, 30, 30),
		Text = Color3.fromRGB(255, 255, 255), Dim = Color3.fromRGB(140, 140, 140), Stroke = Color3.fromRGB(61, 61, 61),
		TabOff = Color3.fromRGB(46, 46, 46),
	},
	Midnight = {
		Accent = Color3.fromRGB(138, 92, 246), Bg = Color3.fromRGB(18, 18, 28), Card = Color3.fromRGB(24, 24, 38),
		Row = Color3.fromRGB(32, 32, 50), RowHover = Color3.fromRGB(42, 42, 64), Field = Color3.fromRGB(16, 16, 26),
		Text = Color3.fromRGB(235, 235, 250), Dim = Color3.fromRGB(125, 125, 165), Stroke = Color3.fromRGB(50, 50, 78),
		TabOff = Color3.fromRGB(30, 30, 48),
	},
	Emerald = {
		Accent = Color3.fromRGB(46, 204, 113), Bg = Color3.fromRGB(21, 27, 24), Card = Color3.fromRGB(27, 35, 31),
		Row = Color3.fromRGB(35, 45, 40), RowHover = Color3.fromRGB(45, 58, 51), Field = Color3.fromRGB(19, 25, 22),
		Text = Color3.fromRGB(240, 250, 244), Dim = Color3.fromRGB(125, 155, 138), Stroke = Color3.fromRGB(52, 70, 60),
		TabOff = Color3.fromRGB(33, 43, 38),
	},
	Rose = {
		Accent = Color3.fromRGB(255, 92, 138), Bg = Color3.fromRGB(30, 24, 27), Card = Color3.fromRGB(38, 30, 34),
		Row = Color3.fromRGB(48, 38, 43), RowHover = Color3.fromRGB(60, 48, 54), Field = Color3.fromRGB(26, 20, 23),
		Text = Color3.fromRGB(255, 240, 245), Dim = Color3.fromRGB(165, 130, 143), Stroke = Color3.fromRGB(78, 60, 68),
		TabOff = Color3.fromRGB(46, 36, 41),
	},
}

local NOTIFY_COLORS = {
	Info = nil, -- uses the accent color
	Success = Color3.fromRGB(70, 220, 110),
	Warning = Color3.fromRGB(255, 190, 60),
	Error = Color3.fromRGB(255, 80, 80),
}

local BADGES = {
	NEW = Color3.fromRGB(70, 220, 110),
	BETA = Color3.fromRGB(255, 190, 60),
	HOT = Color3.fromRGB(255, 80, 80),
	PRO = Color3.fromRGB(138, 92, 246),
	FIX = Color3.fromRGB(60, 180, 255),
}

-- ========== utilities ==========
local function new(class, props, parent)
	local o = Instance.new(class)
	for k, v in pairs(props) do o[k] = v end
	if parent then o.Parent = parent end
	return o
end

local function corner(o, r)
	return new("UICorner", { CornerRadius = UDim.new(0, r or 4) }, o)
end

local function tw(o, t, props, style, dir)
	local tween = TweenService:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
	tween:Play()
	return tween
end

local function lighten(c, a) return c:Lerp(WHITE, a or 0.2) end

local orders = setmetatable({}, { __mode = "k" })
local function nextOrder(p)
	orders[p] = (orders[p] or 0) + 1
	return orders[p]
end

local function isPress(i)
	return i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch
end
local function isMove(i)
	return i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch
end

local function guiParent()
	if typeof(gethui) == "function" then
		local ok, r = pcall(gethui)
		if ok and r then return r end
	end
	local ok = pcall(function() return game:GetService("CoreGui"):GetChildren() end)
	if ok then return game:GetService("CoreGui") end
	return player:WaitForChild("PlayerGui")
end

-- ============================================================
--  ASSET: Roblox id / external folder / link
-- ============================================================
Library.AssetFolder = "AutoFarmUI/assets"
Library.Icons = {}            -- Library.Icons["home"] = 123456  or "home.png" or a link
Library.TintTabIcons = true   -- tab icons change color with state (turn off if you use multi-color icons)

local getAsset = getcustomasset or getsynasset
local httpReq = (syn and syn.request) or (http and http.request) or http_request or request
local assetCache = {}

local function ensureFolder(path)
	if not (makefolder and isfolder) then return end
	local cur = ""
	for seg in path:gmatch("[^/]+") do
		cur = cur == "" and seg or (cur .. "/" .. seg)
		if not isfolder(cur) then makefolder(cur) end
	end
end

function Library.ResolveAsset(src)
	if src == nil then return nil end
	if assetCache[src] then return assetCache[src] end
	local out
	if type(src) == "number" then
		out = "rbxassetid://" .. src
	elseif type(src) ~= "string" then
		return nil
	elseif src:match("^rbx") then
		out = src
	elseif src:match("^%d+$") then
		out = "rbxassetid://" .. src
	elseif src:match("^https?://") then
		if getAsset and writefile and isfile and httpReq then
			pcall(function()
				ensureFolder(Library.AssetFolder)
				local clean = (src:gsub("[%?#].*$", ""))
				local ext = clean:match("%.(%w+)$") or "png"
				local fname = Library.AssetFolder .. "/" .. (src:gsub("%W", "_")):sub(-80) .. "." .. ext
				if not isfile(fname) then
					local r = httpReq({ Url = src, Method = "GET" })
					if r and r.Body and #r.Body > 0 then writefile(fname, r.Body) end
				end
				if isfile(fname) then out = getAsset(fname) end
			end)
		end
	else
		pcall(function()
			local p = src
			if isfile and not isfile(p) then p = Library.AssetFolder .. "/" .. src end
			if isfile and isfile(p) and getAsset then out = getAsset(p) end
		end)
	end
	if out then assetCache[src] = out end
	return out
end

-- ============================================================
--  SOUNDS (click + notify)  -- downloaded once, cached, played from SoundService
--  Library.Sounds.Enabled = false     -> mute everything
--  Library.Sounds.Click / .Notify     -> id | link | "file.mp3"
-- ============================================================
Library.Sounds = {
	Enabled = true,
	Volume = 0.5,
	Click = "https://files.catbox.moe/gv6ffo.mp3",
	Notify = "https://files.catbox.moe/g5zjr7.mp3",
}

function Library.PreloadSounds()
	for _, k in ipairs({ "Click", "Notify" }) do
		local s = Library.Sounds[k]
		if s then task.spawn(Library.ResolveAsset, s) end
	end
end

function Library.PlaySound(kind, volume)
	local S = Library.Sounds
	if not S.Enabled then return end
	local src = S[kind]
	if not src then return end
	local id = assetCache[src]
	if not id then
		task.spawn(Library.ResolveAsset, src) -- first use: download in the background, plays next time
		return
	end
	pcall(function()
		local snd = Instance.new("Sound")
		snd.SoundId = id
		snd.Volume = volume or S.Volume
		snd.Parent = game:GetService("SoundService")
		snd:Play()
		Debris:AddItem(snd, 10)
	end)
end
Library.PreloadSounds()

-- Library:InstallAssets({ home = "https://...png", farm = 1234567890 })
function Library:InstallAssets(map)
	for name, src in pairs(map) do
		Library.Icons[name:lower()] = Library.ResolveAsset(src) or Library.Icons[name:lower()]
	end
end

-- scan a whole folder: file name = icon name (home.png -> "home")
function Library:LoadIconFolder(folder)
	folder = folder or Library.AssetFolder
	if not (listfiles and getAsset) then return 0 end
	local n = 0
	pcall(function()
		for _, f in ipairs(listfiles(folder)) do
			local name, ext = f:match("([^/\\]+)%.(%w+)$")
			ext = ext and ext:lower()
			if name and (ext == "png" or ext == "jpg" or ext == "jpeg") then
				Library.Icons[name:lower()] = getAsset(f)
				n += 1
			end
		end
	end)
	return n
end

local function isImageSrc(l)
	if type(l) == "number" then return true end
	if type(l) ~= "string" then return false end
	if l:match("^rbx") or l:match("^https?://") or l:match("^%d+$") then return true end
	local ext = l:lower():match("%.(%w+)$")
	return ext == "png" or ext == "jpg" or ext == "jpeg" or ext == "webp"
end

-- shared icon helper (tab, section, element, notify). Loads asynchronously so the UI never freezes
local function addIcon(parent, icon, size, pos, anchor)
	local src = Library.Icons[icon] or (type(icon) == "string" and Library.Icons[icon:lower()]) or icon
	local img = new("ImageLabel", {
		Name = "Icon", BackgroundTransparency = 1, Size = UDim2.fromOffset(size, size), Position = pos,
		AnchorPoint = anchor or Vector2.new(0, 0.5), ScaleType = Enum.ScaleType.Fit, ImageColor3 = WHITE, ZIndex = 2,
	}, parent)
	task.spawn(function()
		local id = Library.ResolveAsset(src)
		if id and img.Parent then img.Image = id else img:Destroy() end
	end)
	return img
end

local function makeLogo(logo, color, props, parent)
	local id = isImageSrc(logo) and Library.ResolveAsset(logo)
	local o
	if id then
		o = new("ImageButton", { Image = id, BackgroundTransparency = 1, AutoButtonColor = false, ScaleType = Enum.ScaleType.Fit }, parent)
	else
		local txt = isImageSrc(logo) and "➤" or tostring(logo)
		o = new("TextButton", { Text = txt, TextColor3 = color, Font = FONT, TextScaled = true, BackgroundTransparency = 1, AutoButtonColor = false }, parent)
	end
	for k, v in pairs(props) do o[k] = v end
	return o
end

-- ============================================================
--  CreateWindow
-- ============================================================
function Library:CreateWindow(opts)
	opts = opts or {}
	local NAME = opts.Name or "AutoFarmUI"
	local TITLE = opts.Title or NAME
	local BORDER = opts.Border or 25
	local SIZE = opts.Size or Vector2.new(480, 560)
	local TOGGLE_KEY = opts.ToggleKey or Enum.KeyCode.RightShift
	local LOGO = opts.Logo or "➤"
	local LOGO_COLOR = opts.LogoColor or Color3.fromRGB(42, 161, 255)
	local userScale = math.clamp(opts.Scale or ((UIS.TouchEnabled and not UIS.KeyboardEnabled) and 0.8 or 1), 0.5, 1.5)

	-- per-window theme
	local themeName = opts.Theme or "Dark"
	local T = {}
	for k, v in pairs(Library.Themes[themeName] or Library.Themes.Dark) do T[k] = v end
	if opts.Accent then T.Accent = opts.Accent end

	local themeReg = {}
	local function resolve(key) return type(key) == "function" and key(T) or T[key] end
	local function reg(o, prop, key)
		table.insert(themeReg, { o, prop, key })
		o[prop] = resolve(key)
	end
	local function applyTheme()
		for i = #themeReg, 1, -1 do
			local r = themeReg[i]
			if not r[1]:IsDescendantOf(game) then
				table.remove(themeReg, i)
			else
				tw(r[1], 0.25, { [r[2]] = resolve(r[3]) })
			end
		end
	end

	local parentGui = guiParent()
	local old = parentGui:FindFirstChild(NAME)
	if old then old:Destroy() end
	local oldBlur = Lighting:FindFirstChild("BlurFx_" .. NAME)
	if oldBlur then oldBlur:Destroy() end

	local Window = { State = {} }
	local State = Window.State
	local Objects = {}
	Window.Objects = Objects
	local searchable = {}
	local tabs, pages, tabInfo = {}, {}, {}
	local tabCount = 0
	local current
	local conns = {}
	local binding = false
	local opened = true
	local setHist -- forward declaration (defined in the notification history section)
	local blurFx
	local tabStyle = (opts.TabStyle == "Sidebar") and "Sidebar" or "Top"
	local sideCompact = opts.SidebarCompact and true or false
	local statusH = (opts.StatusBar == false) and 0 or 26

	local function bind(signal, fn)
		local c = signal:Connect(fn)
		table.insert(conns, c)
		return c
	end

	-- ---------- root gui ----------
	local gui = new("ScreenGui", { Name = NAME, ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 50 }, parentGui)

	local outer = new("CanvasGroup", {
		Size = UDim2.fromOffset(SIZE.X + BORDER * 2, SIZE.Y + BORDER * 2), AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5), BackgroundTransparency = 1, BorderSizePixel = 0, GroupTransparency = 1, Active = true,
	}, gui)
	local outerScale = new("UIScale", { Scale = 0.85 * userScale }, outer)

	local win = new("Frame", {
		Size = UDim2.new(1, -BORDER * 2, 1, -BORDER * 2), Position = UDim2.fromOffset(BORDER, BORDER),
		BorderSizePixel = 0, Active = true,
	}, outer)
	reg(win, "BackgroundColor3", "Bg")
	corner(win, 8)
	local winStroke = new("UIStroke", { Thickness = 1.5, Transparency = 0.4, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, win)
	reg(winStroke, "Color", "Accent")
	local strokeGrad = new("UIGradient", {
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.new(0, 0, 0)), ColorSequenceKeypoint.new(0.5, WHITE), ColorSequenceKeypoint.new(1, Color3.new(0, 0, 0)),
		}),
	}, winStroke)
	bind(RunService.Heartbeat, function(dt)
		strokeGrad.Rotation = (strokeGrad.Rotation + dt * 40) % 360
	end)

	-- ---------- background (id / folder / link) + parallax ----------
	local cardAlphaOpt = opts.CardTransparency or 0.25
	local cardAlpha = 0
	local alphaObjs = {}
	local parallaxP = math.clamp(opts.Parallax or 0, 0, 40)
	local pCur = Vector2.new(0, 0)

	local bgClip = new("CanvasGroup", { Name = "BackgroundClip", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 0 }, win)
	corner(bgClip, 8)
	local okFit, fit = pcall(function() return Enum.ScaleType[opts.BackgroundFit or "Crop"] end)
	local bgImg = new("ImageLabel", {
		Name = "Background", BackgroundTransparency = 1, Visible = false, ScaleType = okFit and fit or Enum.ScaleType.Crop,
		ImageTransparency = opts.BackgroundTransparency or 0.6,
	}, bgClip)
	local function layoutBg()
		bgImg.Size = UDim2.new(1, parallaxP * 2, 1, parallaxP * 2)
		bgImg.Position = UDim2.fromOffset(-parallaxP, -parallaxP)
		pCur = Vector2.new(0, 0)
	end
	layoutBg()

	local function regAlpha(o)
		table.insert(alphaObjs, o)
		o.BackgroundTransparency = cardAlpha
	end

	function Window:SetBackground(src, imgTransparency)
		local id = src and Library.ResolveAsset(src)
		if imgTransparency then bgImg.ImageTransparency = imgTransparency end
		bgImg.Image = id or ""
		bgImg.Visible = id ~= nil
		cardAlpha = id and cardAlphaOpt or 0
		for i = #alphaObjs, 1, -1 do
			local o = alphaObjs[i]
			if not o:IsDescendantOf(game) then
				table.remove(alphaObjs, i)
			else
				tw(o, 0.25, { BackgroundTransparency = cardAlpha })
			end
		end
		return id ~= nil
	end

	function Window:SetParallax(p)
		parallaxP = math.clamp(tonumber(p) or 0, 0, 40)
		layoutBg()
	end

	bind(RunService.Heartbeat, function(dt)
		if parallaxP > 0 and bgImg.Visible and opened then
			local m = UIS:GetMouseLocation()
			local half = win.AbsoluteSize / 2
			local c = win.AbsolutePosition + half
			local n = Vector2.new(
				math.clamp((m.X - c.X) / math.max(half.X, 1), -1, 1),
				math.clamp((m.Y - c.Y) / math.max(half.Y, 1), -1, 1)
			)
			pCur = pCur:Lerp(-n * parallaxP, math.min(1, dt * 6))
			bgImg.Position = UDim2.fromOffset(-parallaxP + pCur.X, -parallaxP + pCur.Y)
		end
	end)

	-- ---------- tooltip ----------
	local tipLbl = new("TextLabel", {
		AutomaticSize = Enum.AutomaticSize.XY, Size = UDim2.fromOffset(0, 0), BackgroundColor3 = Color3.fromRGB(16, 16, 16),
		TextColor3 = WHITE, Font = Enum.Font.Gotham, TextSize = 12, Visible = false, ZIndex = 100,
		TextWrapped = false,
	}, gui)
	new("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8), PaddingTop = UDim.new(0, 5), PaddingBottom = UDim.new(0, 5) }, tipLbl)
	corner(tipLbl, 4)
	local tipStroke = new("UIStroke", { Transparency = 0.4 }, tipLbl)
	reg(tipStroke, "Color", "Accent")
	bind(UIS.InputChanged, function(i)
		if tipLbl.Visible and i.UserInputType == Enum.UserInputType.MouseMovement then
			tipLbl.Position = UDim2.fromOffset(i.Position.X + 14, i.Position.Y + 18)
		end
	end)
	local function attachTip(o, text)
		if not text then return end
		o.MouseEnter:Connect(function() tipLbl.Text = text tipLbl.Visible = true end)
		o.MouseLeave:Connect(function() tipLbl.Visible = false end)
	end

	-- ---------- ripple ----------
	local function ripple(btn, input)
		Library.PlaySound("Click")
		local layer = btn:FindFirstChild("RippleLayer")
		if not layer then
			layer = new("Frame", { Name = "RippleLayer", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, ClipsDescendants = true, ZIndex = 5 }, btn)
			local cr = btn:FindFirstChildOfClass("UICorner")
			if cr then new("UICorner", { CornerRadius = cr.CornerRadius }, layer) end
		end
		local s = outerScale.Scale
		local x = input and (input.Position.X - btn.AbsolutePosition.X) / s or btn.AbsoluteSize.X / 2
		local y = input and (input.Position.Y - btn.AbsolutePosition.Y) / s or btn.AbsoluteSize.Y / 2
		local c = new("Frame", {
			BackgroundColor3 = WHITE, BackgroundTransparency = 0.82, Size = UDim2.fromOffset(0, 0), AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(x, y), BorderSizePixel = 0,
		}, layer)
		corner(c, 100)
		local d = math.max(btn.AbsoluteSize.X, btn.AbsoluteSize.Y) * 2.4
		tw(c, 0.5, { Size = UDim2.fromOffset(d, d), BackgroundTransparency = 1 })
		task.delay(0.5, function() c:Destroy() end)
	end

	-- ---------- bubble shown when minimized ----------
	local bubble = new("Frame", {
		Size = UDim2.fromOffset(64, 64), Position = UDim2.new(0, 24, 0.5, -32), BackgroundColor3 = Color3.fromRGB(10, 10, 12), Active = true,
	}, gui)
	corner(bubble, 12)
	new("UIStroke", { Color = Color3.fromRGB(45, 45, 50), Thickness = 1 }, bubble)
	local bubbleScale = new("UIScale", { Scale = 1 }, bubble)
	local bubbleLogo = new("TextButton", {
		Size = UDim2.new(1, -8, 0, 24), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.55),
		BackgroundTransparency = 1, AutoButtonColor = false, Text = "CLOSE", Font = Enum.Font.GothamBlack, TextScaled = true, TextColor3 = WHITE,
	}, bubble)
	new("UITextSizeConstraint", { MaxTextSize = 16 }, bubbleLogo)
	new("UIGradient", { Color = ColorSequence.new(WHITE, Color3.fromRGB(150, 190, 255)) }, bubbleLogo)
	local dot = new("Frame", {
		Size = UDim2.fromOffset(12, 12), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -4, 0, 4),
		BackgroundColor3 = Color3.fromRGB(70, 220, 110), BorderSizePixel = 0, ZIndex = 3,
	}, bubble)
	corner(dot, 6)
	new("UIStroke", { Color = Color3.fromRGB(10, 10, 12), Thickness = 2 }, dot)

	local snapEnabled = opts.BubbleSnap ~= false
	function Window:SetBubbleSnap(v) snapEnabled = v and true or false end

	function Window:SetBlur(v)
		opts.BlurOnOpen = v and true or false
		if opts.BlurOnOpen and not blurFx then
			blurFx = new("BlurEffect", { Name = "BlurFx_" .. NAME, Size = 0 }, Lighting)
		end
		if blurFx then tw(blurFx, 0.3, { Size = (opts.BlurOnOpen and opened) and 14 or 0 }) end
	end

	function Window:SetScale(s)
		userScale = math.clamp(tonumber(s) or 1, 0.5, 1.5)
		if opened then tw(outerScale, 0.15, { Scale = userScale }) end
	end

	function Window:Toggle(v)
		if v == nil then v = not opened end
		opened = v
		bubbleScale.Scale = 0.85
		tw(bubbleScale, 0.3, { Scale = 1 }, Enum.EasingStyle.Back)
		bubbleLogo.Text = v and "CLOSE" or "OPEN"
		tw(dot, 0.2, { BackgroundColor3 = v and Color3.fromRGB(70, 220, 110) or Color3.fromRGB(255, 70, 70) })
		if blurFx then tw(blurFx, 0.3, { Size = (opts.BlurOnOpen and v) and 14 or 0 }) end
		if v then
			outer.Visible = true
			tw(outerScale, 0.3, { Scale = userScale }, Enum.EasingStyle.Back)
			tw(outer, 0.22, { GroupTransparency = 0 })
		else
			if setHist then setHist(false) end
			tw(outerScale, 0.2, { Scale = userScale * 0.88 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			local t = tw(outer, 0.2, { GroupTransparency = 1 })
			t.Completed:Connect(function()
				if not opened then outer.Visible = false end
			end)
		end
	end
	function Window:Minimize() Window:Toggle(false) end

	-- drag the bubble; tap (no drag) = open/close; on release it snaps to the screen edge
	local function snapBubble()
		if not snapEnabled then return end
		local view = gui.AbsoluteSize
		local rel = bubble.AbsolutePosition - gui.AbsolutePosition
		local sz = bubble.AbsoluteSize
		local x = (rel.X + sz.X / 2 < view.X / 2) and 12 or (view.X - sz.X - 12)
		local y = math.clamp(rel.Y, 12, math.max(12, view.Y - sz.Y - 12))
		tw(bubble, 0.3, { Position = UDim2.fromOffset(x, y) }, Enum.EasingStyle.Back)
	end
	do
		local dragging, moved, startPos, startInput
		local function begin(i)
			if isPress(i) then dragging, moved, startPos, startInput = true, false, bubble.Position, i.Position end
		end
		bubble.InputBegan:Connect(begin)
		bubbleLogo.InputBegan:Connect(begin)
		bind(UIS.InputChanged, function(i)
			if dragging and isMove(i) then
				local d = i.Position - startInput
				if d.Magnitude > 4 then moved = true end
				bubble.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
			end
		end)
		bind(UIS.InputEnded, function(i)
			if dragging and isPress(i) then
				dragging = false
				if not moved then Library.PlaySound("Click") Window:Toggle() else snapBubble() end
			end
		end)
	end

	bind(UIS.InputBegan, function(i, gp)
		if not gp and not binding and i.KeyCode == TOGGLE_KEY then Window:Toggle() end
	end)
	function Window:SetToggleKey(k) TOGGLE_KEY = k end

	function Window:Destroy()
		for _, c in ipairs(conns) do c:Disconnect() end
		if blurFx then blurFx:Destroy() end
		gui:Destroy()
	end

	-- ---------- top bar: drag the window ----------
	local top = new("Frame", { Size = UDim2.new(1, 0, 0, 52), BackgroundTransparency = 1 }, win)
	do
		local dragging, startPos, startInput
		top.InputBegan:Connect(function(i)
			if isPress(i) then dragging, startPos, startInput = true, outer.Position, i.Position end
		end)
		bind(UIS.InputChanged, function(i)
			if dragging and isMove(i) then
				local d = i.Position - startInput
				outer.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
			end
		end)
		bind(UIS.InputEnded, function(i)
			if isPress(i) then dragging = false end
		end)
	end

	-- ---------- resize (bottom-right corner) ----------
	local grip = new("TextButton", {
		Size = UDim2.fromOffset(22, 22), AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -2, 1, -2),
		BackgroundTransparency = 1, Text = "◢", TextSize = 13, Font = FONT, ZIndex = 10, AutoButtonColor = false,
	}, win)
	reg(grip, "TextColor3", "Dim")
	do
		local dragging, start, startInput
		local cur = SIZE
		grip.InputBegan:Connect(function(i)
			if isPress(i) then dragging, start, startInput = true, cur, i.Position end
		end)
		bind(UIS.InputChanged, function(i)
			if dragging and isMove(i) then
				local d = (i.Position - startInput) / outerScale.Scale
				cur = Vector2.new(math.clamp(start.X + d.X, 400, 900), math.clamp(start.Y + d.Y, 380, 900))
				outer.Size = UDim2.fromOffset(cur.X + BORDER * 2, cur.Y + BORDER * 2)
			end
		end)
		bind(UIS.InputEnded, function(i)
			if isPress(i) then dragging = false end
		end)
	end

	-- ---------- logo ----------
	local logo = makeLogo(LOGO, LOGO_COLOR, { Size = UDim2.fromOffset(30, 30), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(27, 26) }, top)
	local logoScale = new("UIScale", { Scale = 1 }, logo)
	logo.MouseEnter:Connect(function()
		tw(logo, 0.25, { Rotation = 15 }, Enum.EasingStyle.Back)
		tw(logoScale, 0.25, { Scale = 1.15 }, Enum.EasingStyle.Back)
		tipLbl.Text = TITLE .. "  •  click to minimize"
		tipLbl.Visible = true
		local m = UIS:GetMouseLocation()
		tipLbl.Position = UDim2.fromOffset(m.X + 14, m.Y)
	end)
	logo.MouseLeave:Connect(function()
		tw(logo, 0.25, { Rotation = 0 })
		tw(logoScale, 0.25, { Scale = 1 })
		tipLbl.Visible = false
	end)
	logo.MouseButton1Click:Connect(function()
		Library.PlaySound("Click")
		tipLbl.Visible = false
		Window:Minimize()
	end)

	-- ---------- tab bar (Top style) ----------
	local tabHolder = new("ScrollingFrame", {
		Size = UDim2.new(1, -126, 0, 34), Position = UDim2.fromOffset(64, 9), BackgroundTransparency = 1, BorderSizePixel = 0,
		ScrollBarThickness = 0, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.X,
		ScrollingDirection = Enum.ScrollingDirection.X, ClipsDescendants = true,
	}, top)
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, tabHolder)

	local function scrollTabsTo(x)
		local maxX = math.max(0, tabHolder.AbsoluteCanvasSize.X - tabHolder.AbsoluteSize.X)
		tw(tabHolder, 0.25, { CanvasPosition = Vector2.new(math.clamp(x, 0, maxX), 0) })
	end
	local function arrow(pos, text, dir)
		local a = new("TextButton", {
			Size = UDim2.fromOffset(18, 34), Position = pos, BackgroundTransparency = 1, Text = text, TextSize = 14, Font = FONT, AutoButtonColor = false,
		}, top)
		reg(a, "TextColor3", "Text")
		a.MouseEnter:Connect(function() tw(a, 0.15, { TextColor3 = T.Accent, TextSize = 17 }) end)
		a.MouseLeave:Connect(function() tw(a, 0.15, { TextColor3 = T.Text, TextSize = 14 }) end)
		a.MouseButton1Click:Connect(function() scrollTabsTo(tabHolder.CanvasPosition.X + dir * 120) end)
		return a
	end
	local arrowL = arrow(UDim2.fromOffset(44, 9), "◀", -1)
	local arrowR = arrow(UDim2.new(1, -58, 0, 9), "▶", 1)

	-- Sidebar style: menu button + title on the top bar
	local menuBtn = new("TextButton", {
		Size = UDim2.fromOffset(24, 34), Position = UDim2.fromOffset(42, 9), BackgroundTransparency = 1, Text = "☰", TextSize = 17,
		Font = FONT, AutoButtonColor = false, Visible = false,
	}, top)
	reg(menuBtn, "TextColor3", "Text")
	attachTip(menuBtn, "Collapse / expand the sidebar")
	menuBtn.MouseButton1Click:Connect(function() Window:SetSidebarCompact(not sideCompact) end)
	local titleLbl = new("TextLabel", {
		Size = UDim2.new(1, -140, 0, 34), Position = UDim2.fromOffset(72, 9), BackgroundTransparency = 1, Text = TITLE,
		Font = Enum.Font.GothamBlack, TextSize = 16, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, Visible = false,
	}, top)
	reg(titleLbl, "TextColor3", "Text")

	-- ---------- bell button (notification history) ----------
	local bell = new("TextButton", {
		Size = UDim2.fromOffset(26, 34), Position = UDim2.new(1, -34, 0, 9), BackgroundTransparency = 1, Text = "🔔", TextSize = 16,
		AutoButtonColor = false,
	}, top)
	attachTip(bell, "Notification history")
	local bellDot = new("TextLabel", {
		Size = UDim2.fromOffset(15, 15), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -2, 0, 8), BackgroundColor3 = Color3.fromRGB(255, 70, 70),
		BorderSizePixel = 0, Text = "0", TextColor3 = WHITE, Font = FONT, TextSize = 9, Visible = false, ZIndex = 3,
	}, bell)
	corner(bellDot, 8)

	-- ---------- status bar ----------
	local statusBar = new("Frame", {
		Size = UDim2.new(1, 0, 0, 26), AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), BackgroundTransparency = 1,
		BorderSizePixel = 0, ZIndex = 2, Visible = statusH > 0,
	}, win)
	local statusLine = new("Frame", { Size = UDim2.new(1, -20, 0, 1), Position = UDim2.fromOffset(10, 0), BorderSizePixel = 0 }, statusBar)
	reg(statusLine, "BackgroundColor3", "Stroke")
	local statusLeft = new("TextLabel", {
		Size = UDim2.new(0.6, -12, 1, -1), Position = UDim2.fromOffset(12, 1), BackgroundTransparency = 1, Font = Enum.Font.Gotham, TextSize = 12,
		TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, Text = "",
	}, statusBar)
	reg(statusLeft, "TextColor3", "Dim")
	local statusRight = new("TextLabel", {
		Size = UDim2.new(0.4, -30, 1, -1), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -30, 0, 1), BackgroundTransparency = 1,
		Font = FONT, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Right, TextTruncate = Enum.TextTruncate.AtEnd, Text = "",
	}, statusBar)
	reg(statusRight, "TextColor3", "Accent")

	local mapName = opts.MapName or ""
	local statusText = opts.Status or "Ready"
	local counters = {}
	local timerUsed, timerOn, elapsed = false, false, 0

	local function fmtTime(s)
		s = math.floor(s)
		return string.format("%02d:%02d:%02d", math.floor(s / 3600), math.floor(s % 3600 / 60), s % 60)
	end
	local function refreshStatus()
		local l = mapName
		if statusText ~= "" then l = (l ~= "" and (l .. "  •  ") or "") .. statusText end
		statusLeft.Text = l
		local parts = {}
		for _, c in ipairs(counters) do table.insert(parts, c.name .. ": " .. tostring(c.value)) end
		if timerUsed then table.insert(parts, "⏱ " .. fmtTime(elapsed)) end
		statusRight.Text = table.concat(parts, "   ")
	end
	do
		local acc = 0
		bind(RunService.Heartbeat, function(dt)
			if timerOn then
				elapsed += dt
				acc += dt
				if acc >= 0.25 then acc = 0 refreshStatus() end
			end
		end)
	end
	function Window:SetStatus(t) statusText = t or "" refreshStatus() end
	function Window:StartTimer() timerUsed, timerOn = true, true refreshStatus() end
	function Window:StopTimer() timerOn = false refreshStatus() end
	function Window:ResetTimer() elapsed = 0 refreshStatus() end
	function Window:SetCounter(name, v)
		for _, c in ipairs(counters) do
			if c.name == name then c.value = v refreshStatus() return end
		end
		table.insert(counters, { name = name, value = v })
		refreshStatus()
	end
	function Window:AddCounter(name, n)
		n = n or 1
		for _, c in ipairs(counters) do
			if c.name == name then c.value = (tonumber(c.value) or 0) + n refreshStatus() return end
		end
		table.insert(counters, { name = name, value = n })
		refreshStatus()
	end
	function Window:ResetCounters() counters = {} refreshStatus() end
	if opts.MapName == nil then
		task.spawn(function()
			local ok, info = pcall(function() return game:GetService("MarketplaceService"):GetProductInfo(game.PlaceId) end)
			if ok and info and info.Name then mapName = info.Name refreshStatus() end
		end)
	end

	-- ---------- content area + sidebar ----------
	local content = new("Frame", {
		Size = UDim2.new(1, 0, 1, -106 - statusH), Position = UDim2.fromOffset(0, 106), BackgroundTransparency = 1, ClipsDescendants = true,
	}, win)

	local sideHolder = new("ScrollingFrame", {
		Size = UDim2.new(0, 128, 1, -112), Position = UDim2.fromOffset(8, 106), BackgroundTransparency = 1, BorderSizePixel = 0,
		ScrollBarThickness = 0, CanvasSize = UDim2.new(), AutomaticCanvasSize = Y, ScrollingDirection = Enum.ScrollingDirection.Y, Visible = false,
	}, win)
	new("UIListLayout", { Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder }, sideHolder)
	local sideLine = new("Frame", { Size = UDim2.new(0, 1, 1, -120), Position = UDim2.fromOffset(137, 110), BorderSizePixel = 0, Visible = false }, win)
	reg(sideLine, "BackgroundColor3", "Stroke")

	local function layoutBody(animate)
		local side = tabStyle == "Sidebar"
		local sw = side and (sideCompact and 56 or 140) or 0
		tabHolder.Visible = not side
		arrowL.Visible = not side
		arrowR.Visible = not side
		menuBtn.Visible = side
		titleLbl.Visible = side
		sideHolder.Visible = side
		sideLine.Visible = side
		statusBar.Visible = statusH > 0
		sideHolder.Size = UDim2.new(0, math.max(sw - 12, 0), 1, -112 - statusH)
		sideLine.Position = UDim2.fromOffset(sw - 3, 110)
		sideLine.Size = UDim2.new(0, 1, 1, -120 - statusH)
		local pos, size = UDim2.fromOffset(sw, 106), UDim2.new(1, -sw, 1, -106 - statusH)
		if animate then
			tw(content, 0.2, { Position = pos, Size = size })
		else
			content.Position, content.Size = pos, size
		end
	end

	local function refreshTabs()
		for n, b in pairs(tabs) do
			local on = n == current
			tw(b, 0.18, { BackgroundColor3 = on and T.Accent or T.TabOff, TextColor3 = on and WHITE or T.Dim })
			local ic = tabInfo[n] and tabInfo[n].icon
			if ic and ic.Parent and Library.TintTabIcons then tw(ic, 0.18, { ImageColor3 = on and WHITE or T.Dim }) end
		end
	end

	local function selectTab(name)
		if current == name or not pages[name] then return end
		local prev = current
		current = name
		refreshTabs()
		if prev then
			local p = pages[prev]
			tw(p, 0.12, { GroupTransparency = 1 })
			task.delay(0.12, function()
				if current ~= prev then p.Visible = false end
			end)
		end
		local np = pages[name]
		np.Visible = true
		np.GroupTransparency = 1
		np.Position = UDim2.fromOffset(0, 14)
		tw(np, 0.25, { GroupTransparency = 0, Position = UDim2.fromOffset(0, 0) })
	end
	function Window:SelectTab(name) selectTab(name) end

	-- reshape a tab button for Top / Sidebar / compact Sidebar
	local function styleTab(name)
		local info = tabInfo[name]
		if not info then return end
		local b, pad = info.btn, info.pad
		local hasIcon = info.icon and info.icon.Parent
		if tabStyle == "Sidebar" then
			b.Parent = sideHolder
			b.AutomaticSize = Enum.AutomaticSize.None
			b.Size = UDim2.new(1, 0, 0, 34)
			if sideCompact then
				b.Text = hasIcon and "" or name:sub(1, 1):upper()
				b.TextXAlignment = Enum.TextXAlignment.Center
				pad.PaddingLeft, pad.PaddingRight = UDim.new(0, 0), UDim.new(0, 0)
				if hasIcon then info.icon.AnchorPoint, info.icon.Position = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5) end
			else
				b.Text = name
				b.TextXAlignment = Enum.TextXAlignment.Left
				pad.PaddingLeft, pad.PaddingRight = UDim.new(0, hasIcon and 34 or 12), UDim.new(0, 8)
				if hasIcon then info.icon.AnchorPoint, info.icon.Position = Vector2.new(0, 0.5), UDim2.new(0, 10, 0.5, 0) end
			end
		else
			b.Parent = tabHolder
			b.AutomaticSize = X
			b.Size = UDim2.new(0, 0, 1, 0)
			b.Text = name
			b.TextXAlignment = Enum.TextXAlignment.Center
			pad.PaddingLeft, pad.PaddingRight = UDim.new(0, hasIcon and 32 or 11), UDim.new(0, 11)
			if hasIcon then info.icon.AnchorPoint, info.icon.Position = Vector2.new(0, 0.5), UDim2.new(0, 10, 0.5, 0) end
		end
	end

	function Window:SetTabStyle(s)
		tabStyle = (s == "Sidebar") and "Sidebar" or "Top"
		for n in pairs(tabInfo) do styleTab(n) end
		layoutBody(true)
	end
	function Window:SetSidebarCompact(v)
		sideCompact = v and true or false
		for n in pairs(tabInfo) do styleTab(n) end
		layoutBody(true)
	end
	function Window:SetStatusBar(v)
		statusH = v and 26 or 0
		layoutBody(true)
	end

	-- ---------- search box ----------
	local searchBox = new("Frame", { Size = UDim2.new(1, -20, 0, 38), Position = UDim2.fromOffset(10, 58) }, win)
	reg(searchBox, "BackgroundColor3", "Field")
	corner(searchBox, 6)
	local searchStroke = new("UIStroke", { ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, searchBox)
	reg(searchStroke, "Color", "Stroke")
	new("TextLabel", { Size = UDim2.fromOffset(28, 38), Position = UDim2.fromOffset(8, 0), BackgroundTransparency = 1, Text = "🔍", TextSize = 16, TextColor3 = WHITE }, searchBox)
	local search = new("TextBox", {
		Size = UDim2.new(1, -48, 1, 0), Position = UDim2.fromOffset(40, 0), BackgroundTransparency = 1, PlaceholderText = "Search",
		Text = "", Font = FONT, TextSize = 15, TextXAlignment = Enum.TextXAlignment.Left, ClearTextOnFocus = false,
	}, searchBox)
	reg(search, "TextColor3", "Text")
	reg(search, "PlaceholderColor3", "Dim")
	search.Focused:Connect(function() tw(searchStroke, 0.2, { Color = T.Accent }) end)
	search.FocusLost:Connect(function() tw(searchStroke, 0.2, { Color = T.Stroke }) end)
	search:GetPropertyChangedSignal("Text"):Connect(function()
		local q = search.Text:lower()
		for _, item in ipairs(searchable) do
			item.row.Visible = q == "" or item.name:lower():find(q, 1, true) ~= nil
		end
	end)

	-- ---------- notification history ----------
	local unread = 0
	local histOpen = false
	local histRows = {}
	local histCount = 0

	local histPanel = new("CanvasGroup", {
		Size = UDim2.fromOffset(290, 320), Position = UDim2.new(1, -300, 0, 54), BorderSizePixel = 0, GroupTransparency = 1,
		Visible = false, ZIndex = 30,
	}, win)
	reg(histPanel, "BackgroundColor3", "Card")
	corner(histPanel, 8)
	local hpStroke = new("UIStroke", { Transparency = 0.3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, histPanel)
	reg(hpStroke, "Color", "Accent")
	local hpTitle = new("TextLabel", {
		Size = UDim2.new(1, -90, 0, 34), Position = UDim2.fromOffset(12, 0), BackgroundTransparency = 1, Text = "Notifications", Font = FONT, TextSize = 14,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, histPanel)
	reg(hpTitle, "TextColor3", "Text")
	local hpClear = new("TextButton", {
		Size = UDim2.fromOffset(70, 22), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 6), BorderSizePixel = 0, Text = "Clear all",
		TextSize = 11, Font = FONT, AutoButtonColor = false,
	}, histPanel)
	reg(hpClear, "BackgroundColor3", "Row")
	reg(hpClear, "TextColor3", "Dim")
	corner(hpClear, 4)
	local histList = new("ScrollingFrame", {
		Size = UDim2.new(1, -12, 1, -42), Position = UDim2.fromOffset(6, 36), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 2,
		CanvasSize = UDim2.new(), AutomaticCanvasSize = Y,
	}, histPanel)
	reg(histList, "ScrollBarImageColor3", "Accent")
	new("UIListLayout", { Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder }, histList)
	local histEmpty = new("TextLabel", {
		Size = UDim2.new(1, -12, 0, 40), Position = UDim2.fromOffset(6, 40), BackgroundTransparency = 1, Text = "No notifications yet",
		Font = Enum.Font.Gotham, TextSize = 12,
	}, histPanel)
	reg(histEmpty, "TextColor3", "Dim")

	local function refreshDot()
		bellDot.Visible = unread > 0 and not histOpen
		bellDot.Text = tostring(math.min(unread, 99))
		histEmpty.Visible = #histRows == 0
	end

	local function addHistRow(e)
		histCount += 1
		local r = new("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Y, BorderSizePixel = 0, LayoutOrder = -histCount }, histList)
		reg(r, "BackgroundColor3", "Row")
		corner(r, 5)
		new("Frame", { Size = UDim2.new(0, 3, 1, 0), BackgroundColor3 = e.col, BorderSizePixel = 0 }, r)
		local tc = new("Frame", { Size = UDim2.new(1, -22, 0, 0), Position = UDim2.fromOffset(12, 0), AutomaticSize = Y, BackgroundTransparency = 1 }, r)
		new("UIListLayout", { Padding = UDim.new(0, 1), SortOrder = Enum.SortOrder.LayoutOrder }, tc)
		new("UIPadding", { PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 7) }, tc)
		new("TextLabel", {
			Size = UDim2.new(1, 0, 0, 16), BackgroundTransparency = 1, Text = e.title .. "  •  " .. e.time, TextColor3 = e.col, Font = FONT, TextSize = 12,
			TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, LayoutOrder = 1,
		}, tc)
		local cl = new("TextLabel", {
			Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Y, BackgroundTransparency = 1, Text = e.content, Font = Enum.Font.Gotham, TextSize = 12,
			TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = 2,
		}, tc)
		reg(cl, "TextColor3", "Dim")
		table.insert(histRows, r)
		if #histRows > 50 then table.remove(histRows, 1):Destroy() end
	end

	local function pushHistory(title, text, col)
		addHistRow({ title = title, content = text, col = col, time = os.date("%H:%M:%S") })
		if not histOpen then unread += 1 end
		refreshDot()
	end

	setHist = function(v)
		if v == histOpen then return end
		histOpen = v
		if v then
			unread = 0
			refreshDot()
			histPanel.Visible = true
			histPanel.Position = UDim2.new(1, -300, 0, 64)
			tw(histPanel, 0.2, { GroupTransparency = 0, Position = UDim2.new(1, -300, 0, 54) })
		else
			refreshDot()
			local t = tw(histPanel, 0.15, { GroupTransparency = 1 })
			t.Completed:Connect(function() if not histOpen then histPanel.Visible = false end end)
		end
	end
	bell.MouseButton1Click:Connect(function() Library.PlaySound("Click") setHist(not histOpen) end)
	hpClear.MouseButton1Click:Connect(function() Window:ClearHistory() end)
	function Window:ToggleHistory() setHist(not histOpen) end
	function Window:ClearHistory()
		for _, r in ipairs(histRows) do r:Destroy() end
		histRows = {}
		unread = 0
		refreshDot()
	end
	refreshDot()

	-- ---------- notifications v2 ----------
	local NOTIFY_POS = {
		BottomRight = { Vector2.new(1, 1), UDim2.new(1, -16, 1, -16), Enum.VerticalAlignment.Bottom, 1 },
		TopRight = { Vector2.new(1, 0), UDim2.new(1, -16, 0, 16), Enum.VerticalAlignment.Top, 1 },
		BottomLeft = { Vector2.new(0, 1), UDim2.new(0, 16, 1, -16), Enum.VerticalAlignment.Bottom, -1 },
		TopLeft = { Vector2.new(0, 0), UDim2.new(0, 16, 0, 16), Enum.VerticalAlignment.Top, -1 },
	}
	local GLYPH = { Info = "i", Success = "✓", Warning = "!", Error = "✕" }
	local notifyDir = 1
	local activeNotifs = {}
	local notifyHolder = new("Frame", { Size = UDim2.fromOffset(290, 500), BackgroundTransparency = 1 }, gui)
	local notifyList = new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, notifyHolder)

	function Window:SetNotifyPosition(p)
		local c = NOTIFY_POS[p or "BottomRight"] or NOTIFY_POS.BottomRight
		notifyHolder.AnchorPoint, notifyHolder.Position = c[1], c[2]
		notifyList.VerticalAlignment = c[3]
		notifyDir = c[4]
	end
	Window:SetNotifyPosition(opts.NotifyPosition)

	function Window:Notify(o)
		o = o or {}
		local ntype = GLYPH[o.Type] and o.Type or "Info"
		local col = NOTIFY_COLORS[ntype] or T.Accent
		local dur = o.Duration or 4
		local dead, hover, overX = false, false, false
		local handle = {}
		local title = o.Title or TITLE
		local text = o.Content or ""

		if not o.NoHistory then pushHistory(title, text, col) end

		local slot = new("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Y, BackgroundTransparency = 1, LayoutOrder = nextOrder(notifyHolder) }, notifyHolder)
		local card = new("CanvasGroup", {
			Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Y, Position = UDim2.fromOffset(notifyDir * 60, 0), GroupTransparency = 1, BorderSizePixel = 0,
		}, slot)
		reg(card, "BackgroundColor3", "Card")
		corner(card, 8)
		new("UIStroke", { Color = col, Transparency = 0.55, Thickness = 1.2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, card)
		new("Frame", { Size = UDim2.new(0, 3, 1, 0), BackgroundColor3 = col, BorderSizePixel = 0 }, card)

		local badge = new("Frame", {
			Size = UDim2.fromOffset(30, 30), Position = UDim2.fromOffset(14, 12), BackgroundColor3 = col, BackgroundTransparency = 0.8, BorderSizePixel = 0,
		}, card)
		corner(badge, 15)
		if o.Icon then
			local img = addIcon(badge, o.Icon, 18, UDim2.fromScale(0.5, 0.5), Vector2.new(0.5, 0.5))
			if o.IconTint ~= false then img.ImageColor3 = col end
		else
			new("TextLabel", {
				Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = GLYPH[ntype], TextColor3 = col, Font = Enum.Font.GothamBlack, TextSize = 15,
			}, badge)
		end

		local textCol = new("Frame", { Size = UDim2.new(1, -92, 0, 0), Position = UDim2.fromOffset(54, 0), AutomaticSize = Y, BackgroundTransparency = 1 }, card)
		new("UIListLayout", { Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder }, textCol)
		new("UIPadding", { PaddingTop = UDim.new(0, 11), PaddingBottom = UDim.new(0, 14) }, textCol)
		local tl = new("TextLabel", {
			Size = UDim2.new(1, 0, 0, 18), BackgroundTransparency = 1, Text = title, Font = FONT, TextSize = 14,
			TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, LayoutOrder = 1,
		}, textCol)
		reg(tl, "TextColor3", "Text")
		local cl = new("TextLabel", {
			Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Y, BackgroundTransparency = 1, Text = text, Font = Enum.Font.Gotham,
			TextSize = 13, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = 2,
		}, textCol)
		reg(cl, "TextColor3", "Dim")

		local xb = new("TextButton", {
			Size = UDim2.fromOffset(22, 22), Position = UDim2.new(1, -28, 0, 8), BackgroundTransparency = 1, Text = "✕",
			TextSize = 12, Font = FONT, AutoButtonColor = false,
		}, card)
		reg(xb, "TextColor3", "Dim")
		xb.MouseEnter:Connect(function() overX = true tw(xb, 0.12, { TextColor3 = col }) end)
		xb.MouseLeave:Connect(function() overX = false tw(xb, 0.12, { TextColor3 = T.Dim }) end)

		local bar = new("Frame", {
			Size = UDim2.new(1, 0, 0, 2), AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), BackgroundColor3 = col,
			BorderSizePixel = 0, Visible = dur > 0,
		}, card)

		local function close()
			if dead then return end
			dead = true
			local i = table.find(activeNotifs, handle)
			if i then table.remove(activeNotifs, i) end
			tw(card, 0.25, { GroupTransparency = 1, Position = UDim2.fromOffset(notifyDir * 60, 0) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			task.delay(0.25, function()
				if not slot.Parent then return end
				local h = slot.AbsoluteSize.Y
				slot.AutomaticSize = Enum.AutomaticSize.None
				slot.Size = UDim2.new(1, 0, 0, h)
				slot.ClipsDescendants = true
				tw(slot, 0.2, { Size = UDim2.new(1, 0, 0, 0) }).Completed:Wait()
				slot:Destroy()
			end)
		end
		handle.Close = close

		xb.MouseButton1Click:Connect(close)
		card.MouseEnter:Connect(function() hover = true end)
		card.MouseLeave:Connect(function() hover = false end)
		card.InputBegan:Connect(function(i)
			if isPress(i) and not overX then
				if o.Callback then task.spawn(o.Callback) end
				close()
			end
		end)

		table.insert(activeNotifs, handle)
		while #activeNotifs > (o.MaxVisible or 5) do activeNotifs[1].Close() end

		tw(card, 0.3, { GroupTransparency = 0, Position = UDim2.new() }, Enum.EasingStyle.Back)

		if o.Sound == false then
			-- muted for this notification
		elseif o.Sound then
			-- custom sound: resolved in the background so the notification never waits for the download
			task.spawn(function()
				pcall(function()
					local id = Library.ResolveAsset(o.Sound)
					if not id then return end
					local s = new("Sound", { SoundId = id, Volume = o.Volume or Library.Sounds.Volume }, gui)
					s:Play()
					Debris:AddItem(s, 10)
				end)
			end)
		else
			Library.PlaySound("Notify", o.Volume)
		end

		if dur > 0 then
			task.spawn(function()
				local left = dur
				while left > 0 and not dead do
					local dt = RunService.Heartbeat:Wait()
					if not hover then
						left -= dt
						bar.Size = UDim2.new(math.max(left, 0) / dur, 0, 0, 2)
					end
				end
				close()
			end)
		end
		return handle
	end

	-- ---------- watermark ----------
	local wmText = opts.Watermark
	local wm = new("Frame", {
		AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 30), Position = UDim2.fromOffset(14, 14),
		BorderSizePixel = 0, Visible = wmText ~= nil, Active = true,
	}, gui)
	reg(wm, "BackgroundColor3", "Bg")
	corner(wm, 8)
	local wmStroke = new("UIStroke", { Transparency = 0.35, Thickness = 1.2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, wm)
	reg(wmStroke, "Color", "Accent")
	new("UIPadding", { PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12) }, wm)
	new("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Center,
		Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder,
	}, wm)
	local wmDot = new("Frame", { Size = UDim2.fromOffset(8, 8), BorderSizePixel = 0, LayoutOrder = 1 }, wm)
	reg(wmDot, "BackgroundColor3", "Accent")
	corner(wmDot, 4)

	-- logo replaces the dot (option: WatermarkLogo, falls back to Logo; the dot stays if the logo fails to load)
	local wmLogoSrc = opts.WatermarkLogo or opts.Logo
	if isImageSrc(wmLogoSrc) then
		local wmLogo = new("ImageLabel", {
			Size = UDim2.fromOffset(20, 20), BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Fit,
			LayoutOrder = 1, Visible = false,
		}, wm)
		corner(wmLogo, 4)
		task.spawn(function()
			local id = Library.ResolveAsset(wmLogoSrc)
			if id and wmLogo.Parent then
				wmLogo.Image = id
				wmLogo.Visible = true
				wmDot.Visible = false
			end
		end)
	end
	local function wmLabel(order, w, auto)
		local l = new("TextLabel", {
			Size = UDim2.fromOffset(w or 0, 30), BackgroundTransparency = 1, Font = FONT, TextSize = 12, LayoutOrder = order,
			TextXAlignment = Enum.TextXAlignment.Left, AutomaticSize = auto and Enum.AutomaticSize.X or Enum.AutomaticSize.None, Text = "",
		}, wm)
		reg(l, "TextColor3", "Text")
		return l
	end
	local function wmSep(order)
		local f = new("Frame", { Size = UDim2.fromOffset(1, 14), BorderSizePixel = 0, LayoutOrder = order }, wm)
		reg(f, "BackgroundColor3", "Stroke")
	end
	local wmTitle = wmLabel(2, 0, true)
	wmTitle.Text = wmText or ""
	wmSep(3)
	local wmFps = wmLabel(4, 52)
	wmSep(5)
	local wmPing = wmLabel(6, 58)
	wmSep(7)
	local wmTime = wmLabel(8, 38)

	do
		local G, Yl, R = Color3.fromRGB(70, 220, 110), Color3.fromRGB(255, 190, 60), Color3.fromRGB(255, 80, 80)
		local frames, acc = 0, 0
		bind(RunService.Heartbeat, function(dt)
			wmDot.BackgroundTransparency = 0.5 + 0.4 * math.sin(os.clock() * 3)
			frames += 1
			acc += dt
			if acc >= 0.5 then
				local fps = math.floor(frames / acc + 0.5)
				local ping = math.floor(player:GetNetworkPing() * 1000)
				wmFps.Text = fps .. " FPS"
				wmFps.TextColor3 = fps >= 50 and G or (fps >= 30 and Yl or R)
				wmPing.Text = ping .. " ms"
				wmPing.TextColor3 = ping <= 80 and G or (ping <= 150 and Yl or R)
				wmTime.Text = os.date("%H:%M")
				frames, acc = 0, 0
			end
		end)
	end

	do
		local dragging, startPos, startInput
		wm.InputBegan:Connect(function(i)
			if isPress(i) then dragging, startPos, startInput = true, wm.Position, i.Position end
		end)
		bind(UIS.InputChanged, function(i)
			if dragging and isMove(i) then
				local d = i.Position - startInput
				wm.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
			end
		end)
		bind(UIS.InputEnded, function(i) if isPress(i) then dragging = false end end)
	end

	function Window:SetWatermark(t)
		wmText = t
		wm.Visible = t ~= nil
		wmTitle.Text = t or ""
	end

	-- ---------- theme ----------
	function Window:SetTheme(name)
		local th = Library.Themes[name]
		if not th then return end
		themeName = name
		for k, v in pairs(th) do T[k] = v end
		applyTheme()
		refreshTabs()
		if Objects._accent then Objects._accent:Set(T.Accent, true) end
	end
	function Window:SetAccent(c)
		T.Accent = c
		applyTheme()
		refreshTabs()
	end

	-- ---------- config + auto-load ----------
	local canFile = typeof(writefile) == "function" and typeof(readfile) == "function"
	local function cfgPath(n) return NAME .. "/" .. (n or "default") .. ".json" end
	local metaPath = NAME .. "/_meta.json"

	local function ensureNameFolder()
		if typeof(makefolder) == "function" and typeof(isfolder) == "function" and not isfolder(NAME) then makefolder(NAME) end
	end
	local function readMeta()
		if not canFile then return {} end
		local ok, d = pcall(function() return HttpService:JSONDecode(readfile(metaPath)) end)
		return (ok and type(d) == "table") and d or {}
	end
	local function writeMeta(m)
		if not canFile then return end
		pcall(function()
			ensureNameFolder()
			writefile(metaPath, HttpService:JSONEncode(m))
		end)
	end

	function Window:SaveConfig(n)
		n = n or "default"
		if not canFile then
			Window:Notify({ Title = "Config", Content = "Your executor does not support writefile.", Type = "Warning" })
			return false
		end
		local data = {}
		for k, v in pairs(State) do
			if not tostring(k):find("^_cfg") then data[k] = v end
		end
		local ok = pcall(function()
			ensureNameFolder()
			writefile(cfgPath(n), HttpService:JSONEncode(data))
		end)
		if ok then
			local m = readMeta()
			m.last = n
			writeMeta(m)
		end
		Window:Notify({ Title = "Config", Content = ok and ("Saved: " .. cfgPath(n)) or "Save failed!", Type = ok and "Success" or "Error" })
		return ok
	end

	function Window:LoadConfig(n, quiet)
		n = n or "default"
		if not canFile then
			if not quiet then Window:Notify({ Title = "Config", Content = "Your executor does not support readfile.", Type = "Warning" }) end
			return false
		end
		local ok, data = pcall(function() return HttpService:JSONDecode(readfile(cfgPath(n))) end)
		if not ok or type(data) ~= "table" then
			if not quiet then Window:Notify({ Title = "Config", Content = "Config not found!", Type = "Error" }) end
			return false
		end
		for k, v in pairs(data) do
			if Objects[k] then pcall(function() Objects[k]:Set(v) end) end
		end
		local m = readMeta()
		m.last = n
		writeMeta(m)
		if not quiet then Window:Notify({ Title = "Config", Content = "Loaded: " .. cfgPath(n), Type = "Success" }) end
		return true
	end

	-- call after all elements have been created
	function Window:AutoLoad(force)
		local m = readMeta()
		if (force or m.auto) and m.last then
			if Window:LoadConfig(m.last, true) then
				Window:Notify({ Title = "Auto-load", Content = "Automatically loaded config: " .. m.last, Type = "Success" })
				return true
			end
		end
		return false
	end
	function Window:SetAutoLoad(v)
		local m = readMeta()
		m.auto = v and true or false
		writeMeta(m)
	end
	function Window:GetAutoLoad() return readMeta().auto == true end

	-- ============================================================
	--  element helpers: badge, keybind pill, row
	-- ============================================================
	local function addBadge(row, badge, labelText, reserve, topY)
		local txt, col = badge, nil
		if type(badge) == "table" then txt, col = badge.Text, badge.Color end
		txt = tostring(txt)
		col = col or BADGES[txt:upper()]
		local w = TextService:GetTextSize(txt, 10, FONT, Vector2.new(200, 20)).X + 10
		local pill = new("Frame", { Size = UDim2.fromOffset(w, 14), BorderSizePixel = 0, BackgroundTransparency = 0.8, ZIndex = 3 }, row)
		corner(pill, 7)
		local ps = new("UIStroke", { Thickness = 1, Transparency = 0.3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, pill)
		local lbl = new("TextLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = txt, Font = FONT, TextSize = 10, ZIndex = 4 }, pill)
		if col then
			pill.BackgroundColor3, ps.Color, lbl.TextColor3 = col, col, col
		else
			reg(pill, "BackgroundColor3", "Accent")
			reg(ps, "Color", "Accent")
			reg(lbl, "TextColor3", "Accent")
		end
		local x0 = 10 + (row:GetAttribute("IconOff") and 26 or 0)
		if labelText then x0 += TextService:GetTextSize(labelText, 13, FONT, Vector2.new(1000, 40)).X + 6 end
		local function res()
			return row:GetAttribute("Reserve") or (reserve == "half" and row.AbsoluteSize.X * 0.5) or reserve or 40
		end
		local yScale, yOff = (topY and 0 or 0.5), (topY or 0)
		local function place()
			if not labelText then
				pill.AnchorPoint = Vector2.new(1, 0.5)
				pill.Position = UDim2.new(1, -res(), yScale, yOff)
			else
				local rw = row.AbsoluteSize.X
				local x = x0
				if rw > 0 then x = math.min(x0, math.max(rw - res() - w, 4)) end
				pill.AnchorPoint = Vector2.new(0, 0.5)
				pill.Position = UDim2.new(0, x, yScale, yOff)
			end
		end
		place()
		row:GetPropertyChangedSignal("AbsoluteSize"):Connect(place)
		row:GetAttributeChangedSignal("Reserve"):Connect(place)
		return pill
	end

	-- key button: used by AddKeybind and Toggle:AddKeybind
	local function keyPill(parent, props, key, default, onTrigger, onChanged)
		local function nameOf(v) return typeof(v) == "EnumItem" and v.Name or tostring(v or "None") end
		State[key] = nameOf(default)
		local kb = new("TextButton", {
			AutomaticSize = X, Size = UDim2.fromOffset(0, 24), AutoButtonColor = false, Text = State[key], Font = FONT, TextSize = 12,
		}, parent)
		for k, v in pairs(props or {}) do kb[k] = v end
		reg(kb, "BackgroundColor3", "Field")
		reg(kb, "TextColor3", "Accent")
		new("UIPadding", { PaddingLeft = UDim.new(0, 9), PaddingRight = UDim.new(0, 9) }, kb)
		corner(kb, 4)
		local kStroke = new("UIStroke", { ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, kb)
		reg(kStroke, "Color", "Stroke")
		attachTip(kb, "Click to change key • Backspace = clear • Esc = cancel")

		local waiting = false
		local obj = { Button = kb }
		function obj:Set(v, silent)
			local name = nameOf(v)
			State[key] = name
			kb.Text = name
			if not silent and onChanged then
				local ok, kc = pcall(function() return Enum.KeyCode[name] end)
				task.spawn(onChanged, ok and kc or nil)
			end
		end
		function obj:Get() return State[key] end

		kb.MouseButton1Click:Connect(function()
			waiting, binding = true, true
			kb.Text = "..."
			tw(kStroke, 0.15, { Color = T.Accent })
		end)
		bind(UIS.InputBegan, function(i, gp)
			if waiting then
				if i.UserInputType == Enum.UserInputType.Keyboard then
					task.defer(function() waiting, binding = false, false end)
					tw(kStroke, 0.15, { Color = T.Stroke })
					if i.KeyCode == Enum.KeyCode.Escape then
						kb.Text = State[key]
					elseif i.KeyCode == Enum.KeyCode.Backspace then
						obj:Set("None")
					else
						obj:Set(i.KeyCode)
					end
				end
				return
			end
			if not gp and State[key] ~= "None" and i.KeyCode.Name == State[key] then onTrigger(true) end
		end)
		bind(UIS.InputEnded, function(i)
			if State[key] ~= "None" and i.UserInputType == Enum.UserInputType.Keyboard and i.KeyCode.Name == State[key] then onTrigger(false) end
		end)
		Objects[key] = obj
		return obj
	end

	-- standard row (hover, ripple, tooltip, icon, badge)
	local function makeRow(parent, h, clickable, o, labelText, reserve, topY)
		o = o or {}
		local row = new(clickable and "TextButton" or "Frame", {
			Size = UDim2.new(1, 0, 0, h), BorderSizePixel = 0, ClipsDescendants = true, LayoutOrder = nextOrder(parent),
		}, parent)
		if clickable then row.AutoButtonColor = false row.Text = "" end
		reg(row, "BackgroundColor3", "Row")
		regAlpha(row)
		corner(row, 4)
		row.MouseEnter:Connect(function() tw(row, 0.15, { BackgroundColor3 = T.RowHover }) end)
		row.MouseLeave:Connect(function() tw(row, 0.15, { BackgroundColor3 = T.Row }) end)
		if clickable then
			row.InputBegan:Connect(function(i) if isPress(i) then ripple(row, i) end end)
		end
		if o.Icon then
			row:SetAttribute("IconOff", true)
			addIcon(row, o.Icon, 18, topY and UDim2.new(0, 10, 0, topY) or UDim2.new(0, 10, 0.5, 0))
		end
		attachTip(row, o.Tooltip)
		if o.Badge then addBadge(row, o.Badge, labelText, reserve, topY) end
		return row
	end

	local function mkLabel(parent, text, w, xo, align)
		local l = new("TextLabel", {
			Size = UDim2.new(w or 1, -(xo or 0) - 10, 1, 0), Position = UDim2.fromOffset(xo or 10, 0), BackgroundTransparency = 1,
			Text = text, Font = FONT, TextSize = 13, TextXAlignment = align or Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
		}, parent)
		if parent:GetAttribute("IconOff") then
			new("UIPadding", { PaddingLeft = UDim.new(0, 26) }, l)
		end
		return l
	end

	-- ============================================================
	--  Element set: attached to a Section or a Toggle's gear sub-section
	-- ============================================================
	local function buildElements(S, body)
		-- ---------- Toggle ----------
		function S:AddToggle(o)
			local text = o.Name or "Toggle"
			local key = o.Flag or text
			local cb = o.Callback
			State[key] = o.Default and true or false

			local wrapper = new("Frame", { Size = UDim2.new(1, 0, 0, 40), AutomaticSize = Y, BackgroundTransparency = 1, LayoutOrder = nextOrder(body) }, body)
			new("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, wrapper)
			local row = makeRow(wrapper, 40, true, o, text, 52)
			row.LayoutOrder = 1

			local labelRight = 64
			local label = mkLabel(row, text, 1, 10)
			label.Size = UDim2.new(1, -labelRight, 1, 0)
			reg(label, "TextColor3", function(t) return State[key] and t.Text or t.Dim end)
			local track = new("Frame", { Size = UDim2.fromOffset(24, 24), Position = UDim2.new(1, -33, 0.5, -12), BorderSizePixel = 0 }, row)
			reg(track, "BackgroundColor3", function(t) return State[key] and t.Accent or t.Field end)
			corner(track, 4)
			local mark = new("Frame", {
				Size = UDim2.fromOffset(24, 24), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
				BackgroundTransparency = 1, Visible = State[key],
			}, track)
			local markScale = new("UIScale", { Scale = State[key] and 1 or 0.3 }, mark)
			local short = new("Frame", {
				Size = UDim2.fromOffset(3, 7), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(7.5, 14.5),
				Rotation = -42, BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0,
			}, mark)
			corner(short, 2)
			local long = new("Frame", {
				Size = UDim2.fromOffset(3, 14), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(14.5, 12),
				Rotation = 43, BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0,
			}, mark)
			corner(long, 2)

			local obj = {}
			function obj:Set(v, silent)
				State[key] = v and true or false
				local on = State[key]
				tw(label, 0.18, { TextColor3 = on and T.Text or T.Dim })
				tw(track, 0.18, { BackgroundColor3 = on and T.Accent or T.Field })
				if on then
					mark.Visible = true
					markScale.Scale = 0.3
					tw(markScale, 0.28, { Scale = 1 }, Enum.EasingStyle.Back)
				else
					tw(markScale, 0.15, { Scale = 0.3 })
					task.delay(0.15, function() if not State[key] then mark.Visible = false end end)
				end
				if o.Timer then
					if on then Window:StartTimer() else Window:StopTimer() end
				end
				if not silent and cb then task.spawn(cb, on) end
			end
			function obj:Get() return State[key] end
			row.MouseButton1Click:Connect(function() obj:Set(not State[key]) end)

			-- right-side extras: keybind + gear
			local extras
			local function getExtras()
				if extras then return extras end
				extras = new("Frame", {
					AutomaticSize = X, Size = UDim2.fromOffset(0, 24), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -40, 0.5, 0),
					BackgroundTransparency = 1,
				}, row)
				new("UIListLayout", {
					FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 4), HorizontalAlignment = Enum.HorizontalAlignment.Right,
					VerticalAlignment = Enum.VerticalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder,
				}, extras)
				extras:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
					labelRight = 64 + extras.AbsoluteSize.X + 4
					label.Size = UDim2.new(1, -labelRight, 1, 0)
					row:SetAttribute("Reserve", labelRight - 12)
				end)
				return extras
			end

			-- Toggle:AddKeybind({ Default, Mode = "Toggle"|"Hold", Flag, Changed })
			function obj:AddKeybind(ko)
				ko = ko or {}
				local kflag = ko.Flag or (key .. "_bind")
				return keyPill(getExtras(), { LayoutOrder = 2 }, kflag, ko.Default, function(down)
					if ko.Mode == "Hold" then
						obj:Set(down)
					elseif down then
						obj:Set(not State[key])
					end
				end, ko.Changed)
			end

			-- Toggle:AddSettings() -> sub-section (has AddToggle/AddSlider/...)
			local sub
			function obj:AddSettings()
				if sub then return sub end
				local g = new("TextButton", {
					Size = UDim2.fromOffset(24, 24), LayoutOrder = 1, BackgroundTransparency = 1, Text = "⚙", TextSize = 16, Font = FONT, AutoButtonColor = false,
				}, getExtras())
				reg(g, "TextColor3", "Dim")
				attachTip(g, "Extra settings")
				local panel = new("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Y, BorderSizePixel = 0, Visible = false, LayoutOrder = 2 }, wrapper)
				reg(panel, "BackgroundColor3", "Field")
				corner(panel, 4)
				local pst = new("UIStroke", { ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Transparency = 0.4 }, panel)
				reg(pst, "Color", "Stroke")
				new("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, panel)
				new("UIPadding", { PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6), PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6) }, panel)
				sub = buildElements({}, panel)
				g.MouseButton1Click:Connect(function()
					panel.Visible = not panel.Visible
					tw(g, 0.2, { Rotation = panel.Visible and 90 or 0, TextColor3 = panel.Visible and T.Accent or T.Dim })
				end)
				return sub
			end
			obj.AddSubSection = obj.AddSettings

			Objects[key] = obj
			table.insert(searchable, { row = wrapper, name = text })
			return obj
		end

		-- ---------- Button ----------
		function S:AddButton(o)
			local text = o.Name or "Button"
			local cb = o.Callback
			local b = new("TextButton", {
				Size = UDim2.new(1, 0, 0, 32), Text = text, TextColor3 = WHITE, Font = FONT, TextSize = 13, BorderSizePixel = 0,
				AutoButtonColor = false, ClipsDescendants = true, LayoutOrder = nextOrder(body),
			}, body)
			reg(b, "BackgroundColor3", "Accent")
			corner(b, 4)
			b.MouseEnter:Connect(function() tw(b, 0.15, { BackgroundColor3 = lighten(T.Accent, 0.15) }) end)
			b.MouseLeave:Connect(function() tw(b, 0.15, { BackgroundColor3 = T.Accent }) end)
			b.InputBegan:Connect(function(i) if isPress(i) then ripple(b, i) end end)
			b.MouseButton1Click:Connect(function() if cb then task.spawn(cb) end end)
			attachTip(b, o.Tooltip)
			if o.Icon then addIcon(b, o.Icon, 16, UDim2.new(0, 10, 0.5, 0)) end
			if o.Badge then addBadge(b, o.Badge, nil, 8) end
			table.insert(searchable, { row = b, name = text })
			return { Instance = b, SetText = function(_, t) b.Text = t end }
		end

		-- ---------- Slider ----------
		function S:AddSlider(o)
			local text = o.Name or "Slider"
			local key = o.Flag or text
			local min, max = o.Min or 0, o.Max or 100
			local inc = o.Increment or 1
			local suffix = o.Suffix or ""
			local decimals = #(tostring(inc):match("%.(%d+)") or "")
			local cb = o.Callback
			local function fmt(v) return string.format("%." .. decimals .. "f", v) end
			local function snap(v)
				v = math.clamp(v, min, max)
				v = min + math.floor((v - min) / inc + 0.5) * inc
				return math.clamp(tonumber(fmt(v)), min, max)
			end
			local default = snap(o.Default or min)
			State[key] = default

			local box = makeRow(body, 56, false, o, text, 64, 16)
			box.ClipsDescendants = false
			local lbl = mkLabel(box, text, 0.6, 10)
			lbl.Position = UDim2.fromOffset(10, 6) lbl.Size = UDim2.new(0.6, -10, 0, 20)
			reg(lbl, "TextColor3", "Text")
			local val = new("TextLabel", {
				Size = UDim2.new(0.4, -10, 0, 20), Position = UDim2.new(0.6, 0, 0, 6), BackgroundTransparency = 1,
				Text = fmt(default) .. suffix, Font = FONT, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Right,
			}, box)
			reg(val, "TextColor3", "Accent")
			local track = new("Frame", { Size = UDim2.new(1, -24, 0, 6), Position = UDim2.new(0, 12, 0, 38), BorderSizePixel = 0 }, box)
			reg(track, "BackgroundColor3", "Field")
			corner(track, 3)
			local fill = new("Frame", { Size = UDim2.new((default - min) / (max - min), 0, 1, 0), BorderSizePixel = 0 }, track)
			reg(fill, "BackgroundColor3", "Accent")
			corner(fill, 3)
			local knob = new("Frame", { Size = UDim2.fromOffset(14, 14), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, 0, 0.5, 0), BorderSizePixel = 0 }, fill)
			reg(knob, "BackgroundColor3", "Text")
			corner(knob, 7)

			local obj = {}
			local function apply(v, silent)
				v = snap(v)
				tw(fill, 0.08, { Size = UDim2.new((v - min) / (max - min), 0, 1, 0) })
				val.Text = fmt(v) .. suffix
				if State[key] ~= v then
					State[key] = v
					if not silent and cb then task.spawn(cb, v) end
				end
			end
			function obj:Set(v, silent) apply(tonumber(v) or min, silent) end
			function obj:Get() return State[key] end

			local dragging = false
			local function setFromX(x)
				apply(min + (max - min) * math.clamp((x - track.AbsolutePosition.X) / track.AbsoluteSize.X, 0, 1))
			end
			box.InputBegan:Connect(function(i)
				if isPress(i) then
					dragging = true
					tw(knob, 0.12, { Size = UDim2.fromOffset(18, 18) })
					setFromX(i.Position.X)
				end
			end)
			bind(UIS.InputChanged, function(i)
				if dragging and isMove(i) then setFromX(i.Position.X) end
			end)
			bind(UIS.InputEnded, function(i)
				if dragging and isPress(i) then
					dragging = false
					tw(knob, 0.12, { Size = UDim2.fromOffset(14, 14) })
				end
			end)

			Objects[key] = obj
			table.insert(searchable, { row = box, name = text })
			return obj
		end

		-- ---------- Dropdown (single / multi select, with search) ----------
		function S:AddDropdown(o)
			local text = o.Name or "Dropdown"
			local base = text:match("^(.-:)") or text
			local key = o.Flag or base
			local cb = o.Callback
			local multi = o.Multi
			local options = o.Options or {}
			local ITEM_H, MAX_VIS = 28, 6
			State[key] = multi and {} or nil

			local wrapper = new("Frame", { Size = UDim2.new(1, 0, 0, 40), AutomaticSize = Y, BackgroundTransparency = 1, LayoutOrder = nextOrder(body) }, body)
			new("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, wrapper)

			local row = makeRow(wrapper, 40, true, o, nil, 30)
			row.LayoutOrder = 1
			local rs = new("UIStroke", { ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, row)
			reg(rs, "Color", "Stroke")
			local label = mkLabel(row, base, 1, 10)
			label.Size = UDim2.new(1, -36, 1, 0)
			reg(label, "TextColor3", "Text")
			local arr = new("TextLabel", { Size = UDim2.fromOffset(20, 40), Position = UDim2.new(1, -26, 0, 0), BackgroundTransparency = 1, Text = "▼", TextSize = 11, Font = FONT }, row)
			reg(arr, "TextColor3", "Dim")

			local list = new("Frame", { Size = UDim2.new(1, 0, 0, 0), BorderSizePixel = 0, ClipsDescendants = true, Visible = false, LayoutOrder = 2 }, wrapper)
			reg(list, "BackgroundColor3", "Field")
			corner(list, 4)
			new("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }, list)

			local sbox, sInput
			local scroll = new("ScrollingFrame", {
				Size = UDim2.new(1, 0, 0, 0), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 2,
				CanvasSize = UDim2.new(), AutomaticCanvasSize = Y, LayoutOrder = 2,
			}, list)
			reg(scroll, "ScrollBarImageColor3", "Accent")
			new("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }, scroll)

			local open = false
			local btns = {}
			local obj = {}

			local function isSel(opt)
				if multi then return table.find(State[key], opt) ~= nil end
				return State[key] == opt
			end
			local function refreshLabel()
				if multi then
					local s = State[key]
					label.Text = #s > 0 and (base .. " " .. table.concat(s, ", ")) or base
				else
					label.Text = State[key] ~= nil and (base .. " " .. tostring(State[key])) or base
				end
			end
			local function paintBtns()
				for opt, bb in pairs(btns) do
					tw(bb, 0.15, { TextColor3 = isSel(opt) and T.Accent or T.Dim })
				end
			end
			local function listHeight()
				return math.min(#options, MAX_VIS) * ITEM_H + (sbox and 30 or 0)
			end
			local function setOpen(v)
				open = v
				tw(arr, 0.2, { Rotation = v and 180 or 0 })
				if v then
					list.Visible = true
					tw(list, 0.22, { Size = UDim2.new(1, 0, 0, listHeight()) })
				else
					local t = tw(list, 0.18, { Size = UDim2.new(1, 0, 0, 0) })
					t.Completed:Connect(function() if not open then list.Visible = false end end)
				end
			end

			function obj:Set(v, silent)
				if multi then
					local copy = {}
					if type(v) == "table" then for _, x in ipairs(v) do table.insert(copy, x) end end
					State[key] = copy
				else
					State[key] = v
				end
				refreshLabel()
				paintBtns()
				if not silent and cb then task.spawn(cb, State[key]) end
			end
			function obj:Get() return State[key] end

			local function build()
				for _, bb in pairs(btns) do bb:Destroy() end
				btns = {}
				if sbox then sbox:Destroy() sbox = nil end
				if #options > MAX_VIS then
					sbox = new("Frame", { Size = UDim2.new(1, 0, 0, 30), BackgroundTransparency = 1, LayoutOrder = 1 }, list)
					sInput = new("TextBox", {
						Size = UDim2.new(1, -16, 0, 22), Position = UDim2.fromOffset(8, 4), BorderSizePixel = 0, PlaceholderText = "Search...",
						Text = "", Font = Enum.Font.Gotham, TextSize = 12, ClearTextOnFocus = false, TextXAlignment = Enum.TextXAlignment.Left,
					}, sbox)
					reg(sInput, "BackgroundColor3", "Row")
					reg(sInput, "TextColor3", "Text")
					reg(sInput, "PlaceholderColor3", "Dim")
					corner(sInput, 4)
					new("UIPadding", { PaddingLeft = UDim.new(0, 6) }, sInput)
					sInput:GetPropertyChangedSignal("Text"):Connect(function()
						local q = sInput.Text:lower()
						for opt, bb in pairs(btns) do
							bb.Visible = q == "" or tostring(opt):lower():find(q, 1, true) ~= nil
						end
					end)
				end
				scroll.Size = UDim2.new(1, 0, 0, math.min(#options, MAX_VIS) * ITEM_H)
				for i, opt in ipairs(options) do
					local bb = new("TextButton", {
						Size = UDim2.new(1, 0, 0, ITEM_H), BackgroundTransparency = 1, BorderSizePixel = 0, AutoButtonColor = false,
						Text = tostring(opt), Font = FONT, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = i,
						TextColor3 = isSel(opt) and T.Accent or T.Dim,
					}, scroll)
					new("UIPadding", { PaddingLeft = UDim.new(0, 10) }, bb)
					btns[opt] = bb
					bb.MouseEnter:Connect(function() tw(bb, 0.12, { BackgroundTransparency = 0.85, BackgroundColor3 = WHITE }) end)
					bb.MouseLeave:Connect(function() tw(bb, 0.12, { BackgroundTransparency = 1 }) end)
					bb.MouseButton1Click:Connect(function()
						Library.PlaySound("Click")
						if multi then
							local cur = State[key]
							local idx = table.find(cur, opt)
							if idx then table.remove(cur, idx) else table.insert(cur, opt) end
							obj:Set(cur)
						else
							obj:Set(opt)
							setOpen(false)
						end
					end)
				end
				if open then list.Size = UDim2.new(1, 0, 0, listHeight()) end
			end

			function obj:Refresh(newOptions)
				options = newOptions or {}
				if multi then
					local keep = {}
					for _, x in ipairs(State[key]) do if table.find(options, x) then table.insert(keep, x) end end
					State[key] = keep
				elseif State[key] ~= nil and not table.find(options, State[key]) then
					State[key] = nil
				end
				refreshLabel()
				build()
			end

			build()
			if o.Default ~= nil then obj:Set(o.Default, true) end
			row.MouseButton1Click:Connect(function() setOpen(not open) end)

			Objects[key] = obj
			table.insert(searchable, { row = wrapper, name = text })
			return obj
		end

		-- ---------- Textbox ----------
		function S:AddTextbox(o)
			local text = o.Name or "Textbox"
			local key = o.Flag or text
			local cb = o.Callback
			State[key] = o.Default or ""

			local row = makeRow(body, 40, false, o, text, "half")
			local l = mkLabel(row, text, 0.5, 10)
			reg(l, "TextColor3", "Text")
			local holder = new("Frame", { Size = UDim2.new(0.5, -8, 0, 26), Position = UDim2.new(0.5, 0, 0.5, -13) }, row)
			reg(holder, "BackgroundColor3", "Field")
			corner(holder, 4)
			local stroke = new("UIStroke", { ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, holder)
			reg(stroke, "Color", "Stroke")
			local tb = new("TextBox", {
				Size = UDim2.new(1, -12, 1, 0), Position = UDim2.fromOffset(6, 0), BackgroundTransparency = 1, Text = tostring(State[key]),
				PlaceholderText = o.Placeholder or "...", Font = FONT, TextSize = 12, ClearTextOnFocus = false, TextTruncate = Enum.TextTruncate.AtEnd,
			}, holder)
			reg(tb, "TextColor3", "Text")
			reg(tb, "PlaceholderColor3", "Dim")

			local obj = {}
			function obj:Set(v, silent)
				if o.Numeric then v = tonumber(v) or 0 end
				State[key] = v
				tb.Text = tostring(v)
				if not silent and cb then task.spawn(cb, v) end
			end
			function obj:Get() return State[key] end
			tb.Focused:Connect(function() tw(stroke, 0.2, { Color = T.Accent }) end)
			tb.FocusLost:Connect(function()
				tw(stroke, 0.2, { Color = T.Stroke })
				obj:Set(tb.Text)
			end)

			Objects[key] = obj
			table.insert(searchable, { row = row, name = text })
			return obj
		end

		-- ---------- Keybind ----------
		function S:AddKeybind(o)
			local text = o.Name or "Keybind"
			local key = o.Flag or text
			local cb = o.Callback
			local row = makeRow(body, 40, false, o, text, 90)
			local l = mkLabel(row, text, 1, 10)
			l.Size = UDim2.new(1, -90, 1, 0)
			reg(l, "TextColor3", "Text")
			local obj = keyPill(row, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -9, 0.5, 0) }, key, o.Default or Enum.KeyCode.F,
				function(down) if down and cb then task.spawn(cb) end end, o.Changed)
			table.insert(searchable, { row = row, name = text })
			return obj
		end

		-- ---------- ColorPicker ----------
		function S:AddColorPicker(o)
			local text = o.Name or "Color"
			local key = o.Flag or text
			local cb = o.Callback
			local color = o.Default or Color3.fromRGB(255, 255, 255)
			local h, s, v = color:ToHSV()
			State[key] = color:ToHex()

			local wrapper = new("Frame", { Size = UDim2.new(1, 0, 0, 40), AutomaticSize = Y, BackgroundTransparency = 1, LayoutOrder = nextOrder(body) }, body)
			new("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, wrapper)
			local row = makeRow(wrapper, 40, true, o, text, 56)
			row.LayoutOrder = 1
			local l = mkLabel(row, text, 1, 10)
			l.Size = UDim2.new(1, -60, 1, 0)
			reg(l, "TextColor3", "Text")
			local swatch = new("Frame", { Size = UDim2.fromOffset(34, 18), Position = UDim2.new(1, -44, 0.5, -9), BackgroundColor3 = color, BorderSizePixel = 0 }, row)
			corner(swatch, 4)

			local panel = new("Frame", { Size = UDim2.new(1, 0, 0, 0), BorderSizePixel = 0, ClipsDescendants = true, Visible = false, LayoutOrder = 2 }, wrapper)
			reg(panel, "BackgroundColor3", "Field")
			corner(panel, 4)

			local sv = new("Frame", { Size = UDim2.new(1, -44, 0, 104), Position = UDim2.fromOffset(8, 8), BackgroundColor3 = Color3.fromHSV(h, 1, 1), BorderSizePixel = 0 }, panel)
			corner(sv, 4)
			local white = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, BorderSizePixel = 0 }, sv)
			corner(white, 4)
			new("UIGradient", { Transparency = NumberSequence.new(0, 1) }, white)
			local black = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0 }, sv)
			corner(black, 4)
			new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new(1, 0) }, black)
			local svCur = new("Frame", { Size = UDim2.fromOffset(10, 10), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, ZIndex = 3 }, sv)
			corner(svCur, 5)
			new("UIStroke", { Color = WHITE, Thickness = 2 }, svCur)

			local hue = new("Frame", { Size = UDim2.new(0, 22, 0, 104), Position = UDim2.new(1, -30, 0, 8), BackgroundColor3 = WHITE, BorderSizePixel = 0 }, panel)
			corner(hue, 4)
			new("UIGradient", {
				Rotation = 90,
				Color = ColorSequence.new({
					ColorSequenceKeypoint.new(0, Color3.fromHSV(0, 1, 1)), ColorSequenceKeypoint.new(0.17, Color3.fromHSV(0.17, 1, 1)),
					ColorSequenceKeypoint.new(0.33, Color3.fromHSV(0.33, 1, 1)), ColorSequenceKeypoint.new(0.5, Color3.fromHSV(0.5, 1, 1)),
					ColorSequenceKeypoint.new(0.67, Color3.fromHSV(0.67, 1, 1)), ColorSequenceKeypoint.new(0.83, Color3.fromHSV(0.83, 1, 1)),
					ColorSequenceKeypoint.new(1, Color3.fromHSV(1, 1, 1)),
				}),
			}, hue)
			local hueCur = new("Frame", { Size = UDim2.new(1, 4, 0, 3), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = WHITE, BorderSizePixel = 0, ZIndex = 3 }, hue)
			corner(hueCur, 2)
			new("UIStroke", { Color = Color3.new(0, 0, 0), Thickness = 1 }, hueCur)

			local obj = {}
			local function visuals()
				color = Color3.fromHSV(h, s, v)
				swatch.BackgroundColor3 = color
				sv.BackgroundColor3 = Color3.fromHSV(h, 1, 1)
				svCur.Position = UDim2.fromScale(s, 1 - v)
				hueCur.Position = UDim2.fromScale(0.5, h)
				State[key] = color:ToHex()
			end
			local function fire(silent)
				visuals()
				if not silent and cb then task.spawn(cb, color) end
			end
			function obj:Set(c, silent)
				if type(c) == "string" then
					local ok, r = pcall(Color3.fromHex, c)
					if not ok then return end
					c = r
				end
				h, s, v = c:ToHSV()
				fire(silent)
			end
			function obj:Get() return color end
			visuals()

			local dragSV, dragH = false, false
			local function updSV(p)
				s = math.clamp((p.X - sv.AbsolutePosition.X) / sv.AbsoluteSize.X, 0, 1)
				v = 1 - math.clamp((p.Y - sv.AbsolutePosition.Y) / sv.AbsoluteSize.Y, 0, 1)
				fire()
			end
			local function updH(p)
				h = math.clamp((p.Y - hue.AbsolutePosition.Y) / hue.AbsoluteSize.Y, 0, 1)
				fire()
			end
			sv.InputBegan:Connect(function(i) if isPress(i) then dragSV = true updSV(i.Position) end end)
			hue.InputBegan:Connect(function(i) if isPress(i) then dragH = true updH(i.Position) end end)
			bind(UIS.InputChanged, function(i)
				if isMove(i) then
					if dragSV then updSV(i.Position) elseif dragH then updH(i.Position) end
				end
			end)
			bind(UIS.InputEnded, function(i) if isPress(i) then dragSV, dragH = false, false end end)

			local open = false
			row.MouseButton1Click:Connect(function()
				open = not open
				if open then
					panel.Visible = true
					tw(panel, 0.22, { Size = UDim2.new(1, 0, 0, 120) })
				else
					local t = tw(panel, 0.18, { Size = UDim2.new(1, 0, 0, 0) })
					t.Completed:Connect(function() if not open then panel.Visible = false end end)
				end
			end)

			Objects[key] = obj
			table.insert(searchable, { row = wrapper, name = text })
			return obj
		end

		-- ---------- Label / Divider ----------
		function S:AddLabel(t)
			local l = new("TextLabel", {
				Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Y, BackgroundTransparency = 1, Text = t or "", Font = Enum.Font.Gotham,
				TextSize = 13, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = nextOrder(body),
			}, body)
			reg(l, "TextColor3", "Dim")
			new("UIPadding", { PaddingLeft = UDim.new(0, 4) }, l)
			return { Instance = l, Set = function(_, v) l.Text = v end }
		end

		function S:AddDivider()
			local d = new("Frame", { Size = UDim2.new(1, 0, 0, 1), BorderSizePixel = 0, LayoutOrder = nextOrder(body) }, body)
			reg(d, "BackgroundColor3", "Stroke")
			return d
		end

		return S
	end

	-- ============================================================
	--  CreateTab
	-- ============================================================
	function Window:CreateTab(name, icon)
		local Tab = {}
		tabCount += 1

		local b = new("TextButton", {
			AutoButtonColor = false, Text = name, Font = FONT, TextSize = 15, Size = UDim2.new(0, 0, 1, 0),
			AutomaticSize = X, BorderSizePixel = 0, LayoutOrder = tabCount, ClipsDescendants = true,
			BackgroundColor3 = T.TabOff, TextColor3 = T.Dim,
		}, tabHolder)
		local pad = new("UIPadding", { PaddingLeft = UDim.new(0, 11), PaddingRight = UDim.new(0, 11) }, b)
		corner(b, 5)
		tabs[name] = b
		local info = { btn = b, pad = pad }
		tabInfo[name] = info
		if icon then
			info.icon = addIcon(b, icon, 16, UDim2.new(0, 10, 0.5, 0))
			info.icon.Destroying:Connect(function() info.icon = nil styleTab(name) end) -- failed icon -> remove the empty gap
		end
		styleTab(name)

		b.MouseEnter:Connect(function()
			if current ~= name then tw(b, 0.15, { BackgroundColor3 = T.RowHover, TextColor3 = T.Text }) end
			if tabStyle == "Sidebar" and sideCompact then
				tipLbl.Text = name
				tipLbl.Visible = true
				local m = UIS:GetMouseLocation()
				tipLbl.Position = UDim2.fromOffset(m.X + 14, m.Y + 6)
			end
		end)
		b.MouseLeave:Connect(function()
			if current ~= name then tw(b, 0.15, { BackgroundColor3 = T.TabOff, TextColor3 = T.Dim }) end
			tipLbl.Visible = false
		end)
		b.MouseButton1Click:Connect(function()
			Library.PlaySound("Click")
			selectTab(name)
			if tabStyle ~= "Top" then return end
			local s = outerScale.Scale
			local left = (b.AbsolutePosition.X - tabHolder.AbsolutePosition.X) / s + tabHolder.CanvasPosition.X
			local right = left + b.AbsoluteSize.X / s
			local view = tabHolder.AbsoluteSize.X / s
			if left < tabHolder.CanvasPosition.X then
				scrollTabsTo(left - 4)
			elseif right > tabHolder.CanvasPosition.X + view then
				scrollTabsTo(right - view + 4)
			end
		end)

		local page = new("CanvasGroup", {
			Name = name, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false, GroupTransparency = 1,
		}, content)
		pages[name] = page

		local cols, secCount = {}, 0
		local function getCol(side)
			if cols[side] then return cols[side] end
			local x = side == "Left" and 0 or 0.5
			local col = new("ScrollingFrame", {
				Size = UDim2.new(0.5, -15, 1, -6), Position = UDim2.new(x, x == 0 and 10 or 5, 0, 0), BackgroundTransparency = 1,
				BorderSizePixel = 0, ScrollBarThickness = 2, CanvasSize = UDim2.new(), AutomaticCanvasSize = Y,
			}, page)
			reg(col, "ScrollBarImageColor3", "Accent")
			new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, col)
			new("UIPadding", { PaddingBottom = UDim.new(0, 8), PaddingRight = UDim.new(0, 4) }, col)
			cols[side] = col
			return col
		end

		-- ========================================================
		--  CreateSection  (collapsible card)
		-- ========================================================
		function Tab:CreateSection(title, side, sicon)
			secCount += 1
			side = side == "Right" and "Right" or (side == "Left" and "Left" or (secCount % 2 == 1 and "Left" or "Right"))
			local col = getCol(side)

			local card = new("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Y, BorderSizePixel = 0, LayoutOrder = nextOrder(col) }, col)
			reg(card, "BackgroundColor3", "Card")
			regAlpha(card)
			corner(card, 6)
			local cs = new("UIStroke", { ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Transparency = 0.3 }, card)
			reg(cs, "Color", "Stroke")
			new("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }, card)

			local header = new("TextButton", {
				Size = UDim2.new(1, 0, 0, 32), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, LayoutOrder = 1,
			}, card)
			local accentBar = new("Frame", { Size = UDim2.fromOffset(3, 14), Position = UDim2.fromOffset(8, 9), BorderSizePixel = 0 }, header)
			reg(accentBar, "BackgroundColor3", "Accent")
			corner(accentBar, 2)
			local ht = new("TextLabel", {
				Size = UDim2.new(1, -50, 1, 0), Position = UDim2.fromOffset(20, 0), BackgroundTransparency = 1, Text = title,
				Font = FONT, TextSize = 14, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
			}, header)
			reg(ht, "TextColor3", "Text")
			local arr = new("TextLabel", {
				Size = UDim2.fromOffset(24, 32), Position = UDim2.new(1, -28, 0, 0), BackgroundTransparency = 1, Text = "▾", TextSize = 14, Font = FONT,
			}, header)
			reg(arr, "TextColor3", "Dim")
			if sicon then
				addIcon(header, sicon, 16, UDim2.fromOffset(18, 16))
				ht.Position = UDim2.fromOffset(40, 0)
				ht.Size = UDim2.new(1, -70, 1, 0)
			end

			local body = new("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Y, BackgroundTransparency = 1, LayoutOrder = 2 }, card)
			new("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, body)
			new("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8) }, body)

			local collapsed = false
			header.MouseButton1Click:Connect(function()
				Library.PlaySound("Click")
				collapsed = not collapsed
				body.Visible = not collapsed
				tw(arr, 0.2, { Rotation = collapsed and -90 or 0 })
			end)

			return buildElements({}, body)
		end

		if not current then selectTab(name) end
		refreshTabs()
		return Tab
	end

	-- ============================================================
	--  Prebuilt Settings tab
	-- ============================================================
	function Window:CreateSettingsTab(icon)
		local tab = Window:CreateTab("Settings", icon)

		local ui = tab:CreateSection("Appearance", "Left")
		local names = {}
		for n in pairs(Library.Themes) do table.insert(names, n) end
		table.sort(names)
		ui:AddDropdown({ Name = "Theme:", Options = names, Default = themeName, Flag = "_theme", Callback = function(n) Window:SetTheme(n) end })
		ui:AddColorPicker({ Name = "Accent color", Default = T.Accent, Flag = "_accent", Callback = function(c) Window:SetAccent(c) end })
		ui:AddDropdown({
			Name = "Tab bar:", Options = { "Top", "Sidebar" }, Default = tabStyle, Flag = "_tabstyle", Badge = "NEW",
			Callback = function(s) Window:SetTabStyle(s) end,
		})
		ui:AddToggle({
			Name = "Icon-only sidebar", Default = sideCompact, Flag = "_compact", Badge = "NEW",
			Tooltip = "Only applies when using the Sidebar tab bar (or the ☰ button)",
			Callback = function(on) Window:SetSidebarCompact(on) end,
		})
		ui:AddSlider({
			Name = "UI size", Min = 0.6, Max = 1.4, Default = userScale, Increment = 0.05, Flag = "_scale", Badge = "NEW",
			Tooltip = "Shrink/enlarge the whole menu (useful on mobile)", Callback = function(v) Window:SetScale(v) end,
		})
		ui:AddKeybind({
			Name = "Show/hide key", Default = TOGGLE_KEY, Flag = "_togglekey",
			Changed = function(k) if k then TOGGLE_KEY = k end end,
		})
		ui:AddToggle({ Name = "Show FPS / Ping", Default = wmText ~= nil, Flag = "_wm", Callback = function(on)
			Window:SetWatermark(on and TITLE or nil)
		end })
		ui:AddToggle({ Name = "UI sounds", Default = Library.Sounds.Enabled, Flag = "_sounds", Badge = "NEW",
			Callback = function(on) Library.Sounds.Enabled = on end })
		ui:AddSlider({ Name = "Sound volume", Min = 0, Max = 1, Default = Library.Sounds.Volume, Increment = 0.05, Flag = "_soundvol",
			Callback = function(v) Library.Sounds.Volume = v end })

		local fx = tab:CreateSection("Background & effects", "Right")
		fx:AddTextbox({
			Name = "Background", Flag = "_bg", Placeholder = "id / link / file", Tooltip = "Roblox id, https link, or a file name inside the AutoFarmUI/assets folder",
			Callback = function(v) task.spawn(function() Window:SetBackground(v ~= "" and v or nil) end) end,
		})
		fx:AddSlider({ Name = "Background opacity", Min = 0, Max = 1, Default = bgImg.ImageTransparency, Increment = 0.05, Flag = "_bgalpha",
			Callback = function(v) bgImg.ImageTransparency = v end })
		fx:AddSlider({ Name = "Parallax (px)", Min = 0, Max = 30, Default = parallaxP, Increment = 1, Flag = "_parallax", Badge = "NEW",
			Callback = function(v) Window:SetParallax(v) end })
		fx:AddToggle({ Name = "Blur game when menu is open", Default = opts.BlurOnOpen or false, Flag = "_blur", Badge = "NEW",
			Callback = function(on) Window:SetBlur(on) end })
		fx:AddToggle({ Name = "Bubble snaps to edge", Default = snapEnabled, Flag = "_snap",
			Callback = function(on) Window:SetBubbleSnap(on) end })
		fx:AddDropdown({ Name = "Notification position:", Options = { "BottomRight", "TopRight", "BottomLeft", "TopLeft" }, Default = opts.NotifyPosition or "BottomRight",
			Flag = "_notifypos", Callback = function(p) Window:SetNotifyPosition(p) end })
		fx:AddToggle({ Name = "Status bar", Default = statusH > 0, Flag = "_status",
			Callback = function(on) Window:SetStatusBar(on) end })

		local cfg = tab:CreateSection("Config", "Left")
		local meta = readMeta()
		local nameBox = cfg:AddTextbox({ Name = "Config name", Default = meta.last or "default", Flag = "_cfgname" })
		cfg:AddButton({ Name = "Save config", Callback = function() Window:SaveConfig(nameBox:Get()) end })
		cfg:AddButton({ Name = "Load config", Callback = function() Window:LoadConfig(nameBox:Get()) end })
		cfg:AddToggle({
			Name = "Auto-load config next time", Default = meta.auto == true, Flag = "_cfgauto", Badge = "NEW",
			Tooltip = "Next time the script runs, it will automatically load the most recently saved config (requires calling Window:AutoLoad() at the end of the script)",
			Callback = function(on) Window:SetAutoLoad(on) end,
		})
		cfg:AddButton({ Name = "Test notification", Callback = function()
			Window:Notify({ Title = "Test notification", Content = "Hover to pause the countdown, click to dismiss.", Type = "Info" })
		end })
		cfg:AddDivider()
		cfg:AddButton({ Name = "Unload UI", Callback = function() Window:Destroy() end })
		return tab
	end

	-- ---------- initialization ----------
	layoutBody(false)
	refreshStatus()
	if opts.Background then task.spawn(function() Window:SetBackground(opts.Background) end) end
	if opts.BlurOnOpen then Window:SetBlur(true) end

	-- open-menu animation
	logo.Rotation = -120
	tw(logo, 0.6, { Rotation = 0 }, Enum.EasingStyle.Back)
	tw(outerScale, 0.4, { Scale = userScale }, Enum.EasingStyle.Back)
	tw(outer, 0.3, { GroupTransparency = 0 })

	return Window
end

-- ============================================================
--  Library:CreateLoader  -- nice loading screen
--  local L = Library:CreateLoader({
--      Title, Subtitle, Logo, Accent, Tip, Tips = { "..", ".." }, TipInterval = 2.5,
--      Background = id | link | "file.png", BackgroundTransparency = 0.65,
--      Sound = id | link | "file.mp3", Volume = 0.6, SoundLoop = false,
--      Steps = { {"Checking...", 0.6}, {"Loading modules...", 1}, ... },  -- {text, seconds}
--      DoneText = "Ready!", Async = false, Callback = function() end,
--  })
--  With Steps: runs automatically then closes itself (blocks the code below until done, unless Async = true).
--  Without Steps: drive it manually with L:Set(0..1, "text") and L:Finish().
-- ============================================================
function Library:CreateLoader(opts)
	opts = opts or {}
	local ACCENT = opts.Accent or Color3.fromRGB(30, 144, 255)
	local TITLE = opts.Title or "Auto Farm"
	local SUB = opts.Subtitle or "Initializing interface"
	local LOGO = opts.Logo or "➤"

	local blur = new("BlurEffect", { Size = 0 }, Lighting)
	tw(blur, 0.5, { Size = 16 })
	local gui = new("ScreenGui", { Name = "LoaderUI", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 100, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, guiParent())
	local dim = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 1, BorderSizePixel = 0 }, gui)
	tw(dim, 0.5, { BackgroundTransparency = 0.5 })

	local card = new("CanvasGroup", {
		Size = UDim2.fromOffset(400, 220), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		BackgroundColor3 = Color3.fromRGB(15, 15, 19), BorderSizePixel = 0, GroupTransparency = 1,
	}, gui)
	corner(card, 16)
	local cscale = new("UIScale", { Scale = 0.8 }, card)
	local cstroke = new("UIStroke", { Color = ACCENT, Thickness = 1.5, Transparency = 0.2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, card)
	local sgrad = new("UIGradient", {
		Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, Color3.new(0, 0, 0)), ColorSequenceKeypoint.new(0.5, WHITE), ColorSequenceKeypoint.new(1, Color3.new(0, 0, 0)) }),
	}, cstroke)

	-- background image (id / external folder / link)
	if opts.Background then
		local bg = new("ImageLabel", {
			Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Crop, ZIndex = 0, Visible = false,
			ImageTransparency = opts.BackgroundTransparency or 0.65,
		}, card)
		task.spawn(function()
			local id = Library.ResolveAsset(opts.Background)
			if id and bg.Parent then bg.Image = id bg.Visible = true end
		end)
	end

	-- accent glow at the top
	local glow = new("Frame", { Size = UDim2.new(1, 0, 0, 110), BackgroundColor3 = ACCENT, BorderSizePixel = 0 }, card)
	new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new(0.82, 1) }, glow)

	-- logo
	local logoBox = new("Frame", { Size = UDim2.fromOffset(60, 60), Position = UDim2.fromOffset(28, 28), BackgroundColor3 = ACCENT, BackgroundTransparency = 0.85, BorderSizePixel = 0 }, card)
	corner(logoBox, 14)
	local lstroke = new("UIStroke", { Color = ACCENT, Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, logoBox)
	local lgrad = new("UIGradient", {
		Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, ACCENT), ColorSequenceKeypoint.new(0.5, Color3.new(0.1, 0.1, 0.1)), ColorSequenceKeypoint.new(1, ACCENT) }),
	}, lstroke)
	local logo = makeLogo(LOGO, ACCENT, { Size = UDim2.fromOffset(34, 34), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Active = false }, logoBox)
	logo.AutoButtonColor = false

	new("TextLabel", {
		Size = UDim2.new(1, -120, 0, 30), Position = UDim2.fromOffset(104, 30), BackgroundTransparency = 1, Text = TITLE, TextColor3 = WHITE,
		Font = Enum.Font.GothamBlack, TextSize = 24, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
	}, card)
	new("TextLabel", {
		Size = UDim2.new(1, -120, 0, 20), Position = UDim2.fromOffset(104, 62), BackgroundTransparency = 1, Text = SUB,
		TextColor3 = Color3.fromRGB(140, 140, 150), Font = Enum.Font.Gotham, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left,
	}, card)

	local status = new("TextLabel", {
		Size = UDim2.new(1, -110, 0, 20), Position = UDim2.fromOffset(28, 120), BackgroundTransparency = 1, Text = "Starting...",
		TextColor3 = Color3.fromRGB(210, 210, 220), Font = FONT, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
	}, card)
	local percent = new("TextLabel", {
		Size = UDim2.fromOffset(60, 20), Position = UDim2.new(1, -88, 0, 120), BackgroundTransparency = 1, Text = "0%",
		TextColor3 = ACCENT, Font = Enum.Font.GothamBlack, TextSize = 14, TextXAlignment = Enum.TextXAlignment.Right,
	}, card)

	local track = new("Frame", { Size = UDim2.new(1, -56, 0, 8), Position = UDim2.fromOffset(28, 148), BackgroundColor3 = Color3.fromRGB(32, 32, 40), BorderSizePixel = 0, ClipsDescendants = true }, card)
	corner(track, 4)
	local fill = new("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = ACCENT, BorderSizePixel = 0, ClipsDescendants = true }, track)
	corner(fill, 4)
	new("UIGradient", { Color = ColorSequence.new(ACCENT, lighten(ACCENT, 0.45)) }, fill)
	local shimmer = new("Frame", { Size = UDim2.new(0.3, 0, 1, 0), BackgroundColor3 = WHITE, BorderSizePixel = 0 }, fill)
	new("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0.6), NumberSequenceKeypoint.new(1, 1) }) }, shimmer)

	local tips = opts.Tips or { opts.Tip or "Tip: press RightShift to show/hide the menu" }
	local tipIdx = (#tips > 1) and math.random(#tips) or 1
	local tipLabel = new("TextLabel", {
		Size = UDim2.new(1, -56, 0, 18), Position = UDim2.fromOffset(28, 178), BackgroundTransparency = 1,
		Text = tips[tipIdx], TextColor3 = Color3.fromRGB(95, 95, 105),
		Font = Enum.Font.Gotham, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
	}, card)

	tw(card, 0.4, { GroupTransparency = 0 })
	tw(cscale, 0.5, { Scale = 1 }, Enum.EasingStyle.Back)

	local conn = RunService.Heartbeat:Connect(function(dt)
		sgrad.Rotation = (sgrad.Rotation + dt * 90) % 360
		lgrad.Rotation = (lgrad.Rotation - dt * 220) % 360
		shimmer.Position = UDim2.fromScale(((os.clock() * 0.9) % 1) * 1.6 - 0.3, 0)
	end)

	local Loader = {}
	local closed = false

	-- loading sound (id / external folder / link)
	local loadSound
	if opts.Sound then
		task.spawn(function()
			local id = Library.ResolveAsset(opts.Sound)
			if id and not closed then
				loadSound = new("Sound", { SoundId = id, Volume = opts.Volume or 0.6, Looped = opts.SoundLoop or false }, gui)
				loadSound:Play()
			end
		end)
	end

	local function setP(p)
		p = math.clamp(p, 0, 1)
		fill.Size = UDim2.fromScale(p, 1)
		percent.Text = math.floor(p * 100 + 0.5) .. "%"
	end
	function Loader:Set(p, text)
		if closed then return end
		if text then status.Text = text end
		tw(fill, 0.25, { Size = UDim2.fromScale(math.clamp(p, 0, 1), 1) })
		percent.Text = math.floor(math.clamp(p, 0, 1) * 100 + 0.5) .. "%"
	end
	function Loader:Finish(text)
		if closed then return end
		closed = true
		setP(1)
		status.Text = text or "Done!"
		task.wait(0.45)
		tw(card, 0.3, { GroupTransparency = 1 })
		tw(cscale, 0.3, { Scale = 0.9 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		tw(dim, 0.3, { BackgroundTransparency = 1 })
		tw(blur, 0.3, { Size = 0 })
		task.wait(0.35)
		if loadSound then loadSound:Destroy() end
		conn:Disconnect()
		gui:Destroy()
		blur:Destroy()
	end

	-- rotate the random tip line every few seconds
	if #tips > 1 then
		task.spawn(function()
			while not closed do
				task.wait(opts.TipInterval or 2.5)
				if closed then break end
				local nxt = math.random(#tips - 1)
				if nxt >= tipIdx then nxt += 1 end
				tipIdx = nxt
				tw(tipLabel, 0.2, { TextTransparency = 1 }).Completed:Wait()
				if closed then break end
				tipLabel.Text = tips[tipIdx]
				tw(tipLabel, 0.2, { TextTransparency = 0 })
			end
		end)
	end

	local steps = opts.Steps
	if steps and #steps > 0 then
		local function run()
			local total = 0
			for _, st in ipairs(steps) do total += (st[2] or 0.5) end
			local acc = 0
			for _, st in ipairs(steps) do
				local d = st[2] or 0.5
				status.Text = st[1]
				local p0, p1, t0 = acc / total, (acc + d) / total, os.clock()
				while true do
					local a = math.clamp((os.clock() - t0) / d, 0, 1)
					setP(p0 + (p1 - p0) * a)
					if a >= 1 then break end
					task.wait()
				end
				acc += d
			end
			Loader:Finish(opts.DoneText or "Ready!")
			if opts.Callback then task.spawn(opts.Callback) end
		end
		if opts.Async then task.spawn(run) else run() end
	end
	return Loader
end

-- ============================================================
--  v5: GIF + ADMIN ANNOUNCEMENTS
-- ============================================================
-- ============================================================
--  Auto Farm UI v5 ADDON  (runs AFTER the v4 Library is loaded)
--
--  local Library = loadstring(...)()                 -- v4
--  Library = loadfile("AutoFarmUI_v5_addon.lua")()(Library)   -- or loadstring(game:HttpGet(..))()(Library)
--
--  [GIF]  Roblox has no real GIF support -> uses a flipbook (frame swapping)
--    Library.CreateGif(parent, {
--        Sheet = id|link|file, Cols = 4, Rows = 4, Count = 16, FrameSize = Vector2.new(256,256),   -- spritesheet (<=1024x1024)
--        -- OR
--        List = { id1, id2, "https://.../f2.png", ... },                                            -- individual frames
--        -- OR
--        Folder = "AutoFarmUI/gifs/sakura",     -- external folder, files sorted by name (001.png, 002.png...)
--        FPS = 12, Loop = true, Size = UDim2, ScaleType = Enum.ScaleType.Fit,
--    }) -> gif:Play() :Pause() :SetFPS(n) :Destroy()
--
--    Window:SetGifBackground({ ...same as above..., Transparency = 0.6 })   -- animated background
--    Window:SetGifLogo({ ...same as above.. })                                -- animated logo
--
--  [ADMIN]  Window:StartAnnouncements({
--        Url = "https://raw.githubusercontent.com/<you>/<repo>/main/announce.json",
--        Interval = 60,           -- seconds between checks
--        Version = 4.0,           -- current script version (compared with "version" in the json)
--        UpdateUrl = "https://...",
--        OnMaintenance = function(msg) end,
--    })
--    Window:CheckAnnouncements()          -- check right now
--    Window:StopAnnouncements()
-- ============================================================
do
	local HttpService = game:GetService("HttpService")
	local RunService = game:GetService("RunService")
	local ContentProvider = game:GetService("ContentProvider")
	local TweenService = game:GetService("TweenService")
	local Players = game:GetService("Players")
	local player = Players.LocalPlayer
	local FONT = Enum.Font.GothamBold
	local WHITE = Color3.new(1, 1, 1)
	local httpReq = (syn and syn.request) or (http and http.request) or http_request or request

	local function new(class, props, parent)
		local o = Instance.new(class)
		for k, v in pairs(props) do o[k] = v end
		if parent then o.Parent = parent end
		return o
	end
	local function tw(o, t, props, style, dir)
		local tween = TweenService:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
		tween:Play()
		return tween
	end
	local function host()
		if typeof(gethui) == "function" then
			local ok, r = pcall(gethui)
			if ok and r then return r end
		end
		local ok = pcall(function() return game:GetService("CoreGui"):GetChildren() end)
		if ok then return game:GetService("CoreGui") end
		return player:WaitForChild("PlayerGui")
	end

	-- ============================================================
	--  GIF (flipbook)
	-- ============================================================
	function Library.CreateGif(parent, o)
		o = o or {}
		local img = o.Target
		local ownImg = false
		if not img then
			ownImg = true
			img = new("ImageLabel", {
				BackgroundTransparency = 1, Size = o.Size or UDim2.fromScale(1, 1),
				ScaleType = o.ScaleType or Enum.ScaleType.Fit, ImageColor3 = WHITE,
			}, parent)
		end

		local gif = { Image = img }
		local fps = o.FPS or 12
		local loop = o.Loop ~= false
		local playing, ready = o.AutoPlay ~= false, false
		local frames, sheet, cols, count, fs = {}, nil, 1, 0, Vector2.new(0, 0)
		local idx, acc = 1, 0
		local dead = false

		local function show(i)
			if sheet then
				img.ImageRectSize = fs
				img.ImageRectOffset = Vector2.new(((i - 1) % cols) * fs.X, math.floor((i - 1) / cols) * fs.Y)
			elseif frames[i] then
				img.Image = frames[i]
			end
		end

		if o.Sheet then
			task.spawn(function()
				local id = Library.ResolveAsset(o.Sheet)
				if not id or dead then return end
				sheet = id
				cols = o.Cols or 4
				fs = o.FrameSize or Vector2.new(256, 256)
				count = o.Count or (cols * (o.Rows or 4))
				img.Image = id
				show(1)
				ready = true
			end)
		else
			local src = o.List
			if not src and o.Folder and listfiles then
				src = {}
				local ok, files = pcall(listfiles, o.Folder)
				if ok then
					table.sort(files)
					for _, f in ipairs(files) do
						local ext = (f:match("%.(%w+)$") or ""):lower()
						if ext == "png" or ext == "jpg" or ext == "jpeg" then table.insert(src, f) end
					end
				end
			end
			task.spawn(function()
				local loaded = {}
				for i, s in ipairs(src or {}) do
					if dead then return end
					local id = Library.ResolveAsset(s)
					if id then
						table.insert(loaded, id)
						if #loaded == 1 then img.Image = id end
					end
				end
				if dead or #loaded == 0 then return end
				pcall(function() ContentProvider:PreloadAsync(loaded) end)
				frames, count, ready = loaded, #loaded, true
			end)
		end

		local conn = RunService.Heartbeat:Connect(function(dt)
			if not ready or not playing or count < 2 or not img.Parent then return end
			acc += dt
			local step = 1 / math.max(fps, 1)
			if acc >= step then
				local n = math.floor(acc / step)
				acc -= n * step
				local nxt = idx + n
				if nxt > count then
					if loop then nxt = (nxt - 1) % count + 1 else nxt = count playing = false end
				end
				idx = nxt
				show(idx)
			end
		end)

		function gif:Play() playing = true end
		function gif:Pause() playing = false end
		function gif:SetFPS(n) fps = tonumber(n) or fps end
		function gif:IsReady() return ready end
		function gif:Destroy()
			dead = true
			conn:Disconnect()
			if ownImg then
				img:Destroy()
			elseif img.Parent then
				img.ImageRectSize, img.ImageRectOffset = Vector2.new(0, 0), Vector2.new(0, 0)
			end
		end
		return gif
	end

	-- ============================================================
	--  Wrap CreateWindow
	-- ============================================================
	local baseCreate = Library.CreateWindow
	function Library:CreateWindow(opts)
		opts = opts or {}
		local Window = baseCreate(self, opts)
		local NAME = opts.Name or "AutoFarmUI"
		local gui = host():FindFirstChild(NAME)
		local outer = gui and gui:FindFirstChildOfClass("CanvasGroup")
		local win = outer and outer:FindFirstChildOfClass("Frame")
		local bgClip = win and win:FindFirstChild("BackgroundClip")
		local bgImg = bgClip and bgClip:FindFirstChild("Background")
		local canFile = typeof(writefile) == "function" and typeof(readfile) == "function"

		-- ---------- GIF background ----------
		local bgGif
		local baseSetBg = Window.SetBackground
		function Window:SetBackground(src, a)
			if bgGif then bgGif:Destroy() bgGif = nil end
			return baseSetBg(self, src, a)
		end
		function Window:SetGifBackground(g)
			if not bgImg then return false end
			g = g or {}
			if bgGif then bgGif:Destroy() bgGif = nil end
			-- call the original SetBackground so the cards become transparent; then the gif drives the background ImageLabel itself
			local first = g.Sheet or (g.List and g.List[1])
			if not first and g.Folder and listfiles then
				local ok, files = pcall(listfiles, g.Folder)
				if ok then table.sort(files) first = files[1] end
			end
			baseSetBg(self, first, g.Transparency)
			local copy = {}
			for k, v in pairs(g) do copy[k] = v end
			copy.Target = bgImg
			bgGif = Library.CreateGif(bgClip, copy)
			return bgGif
		end

		-- ---------- GIF logo ----------
		local logoGif
		function Window:SetGifLogo(g)
			local top
			for _, c in ipairs(win:GetChildren()) do
				if c:IsA("Frame") and c.Size.Y.Offset == 52 then top = c break end
			end
			if not top then return false end
			local logo
			for _, c in ipairs(top:GetChildren()) do
				if (c:IsA("TextButton") or c:IsA("ImageButton")) and c.Size == UDim2.fromOffset(30, 30) then logo = c break end
			end
			if not logo then return false end
			if logoGif then logoGif:Destroy() end
			if logo:IsA("TextButton") then logo.Text = "" end
			if logo:IsA("ImageButton") then logo.Image = "" end
			local copy = {}
			for k, v in pairs(g or {}) do copy[k] = v end
			copy.Size = UDim2.fromScale(1, 1)
			logoGif = Library.CreateGif(logo, copy)
			return logoGif
		end

		-- ============================================================
		--  ADMIN ANNOUNCEMENTS
		-- ============================================================
		local ann = { running = false, log = {}, shown = {} }
		local seenPath = NAME .. "/_seen.json"
		local seen = {}
		if canFile then
			local ok, d = pcall(function() return HttpService:JSONDecode(readfile(seenPath)) end)
			if ok and type(d) == "table" then seen = d end
		end
		local function saveSeen()
			if not canFile then return end
			pcall(function()
				if typeof(makefolder) == "function" and typeof(isfolder) == "function" and not isfolder(NAME) then makefolder(NAME) end
				writefile(seenPath, HttpService:JSONEncode(seen))
			end)
		end

		-- pinned banner (top center of the screen)
		local bannerHolder = new("Frame", {
			Size = UDim2.fromOffset(400, 300), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 14), BackgroundTransparency = 1,
		}, gui)
		new("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment.Center }, bannerHolder)
		local COLORS = {
			Info = Color3.fromRGB(30, 144, 255), Success = Color3.fromRGB(70, 220, 110),
			Warning = Color3.fromRGB(255, 190, 60), Error = Color3.fromRGB(255, 80, 80),
		}

		local function copyUrl(url)
			if url and setclipboard then
				pcall(setclipboard, url)
				Window:Notify({ Title = "Link copied", Content = url, Type = "Success", NoHistory = true, Duration = 3 })
			end
		end

		local function pinBanner(item)
			local col = COLORS[item.type] or COLORS.Info
			local b = new("CanvasGroup", {
				Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = Color3.fromRGB(18, 18, 22),
				BorderSizePixel = 0, GroupTransparency = 1,
			}, bannerHolder)
			new("UICorner", { CornerRadius = UDim.new(0, 8) }, b)
			new("UIStroke", { Color = col, Thickness = 1.3, Transparency = 0.3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, b)
			new("Frame", { Size = UDim2.new(0, 3, 1, 0), BackgroundColor3 = col, BorderSizePixel = 0 }, b)
			local col2 = new("Frame", { Size = UDim2.new(1, -52, 0, 0), Position = UDim2.fromOffset(14, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1 }, b)
			new("UIListLayout", { Padding = UDim.new(0, 2) }, col2)
			new("UIPadding", { PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 9) }, col2)
			new("TextLabel", {
				Size = UDim2.new(1, 0, 0, 16), BackgroundTransparency = 1, Text = "📌 " .. (item.title or "Announcement from Admin"), TextColor3 = col,
				Font = FONT, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
			}, col2)
			new("TextLabel", {
				Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, Text = item.content or "",
				TextColor3 = Color3.fromRGB(200, 200, 210), Font = Enum.Font.Gotham, TextSize = 12, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left,
			}, col2)
			local x = new("TextButton", {
				Size = UDim2.fromOffset(24, 24), Position = UDim2.new(1, -30, 0, 6), BackgroundTransparency = 1, Text = "✕", TextSize = 12,
				TextColor3 = Color3.fromRGB(140, 140, 150), Font = FONT, AutoButtonColor = false,
			}, b)
			local function dismiss()
				if item.id then seen[tostring(item.id)] = true saveSeen() end
				tw(b, 0.2, { GroupTransparency = 1 }).Completed:Connect(function() b:Destroy() end)
			end
			x.MouseButton1Click:Connect(dismiss)
			if item.url then
				local hit = new("TextButton", { Size = UDim2.new(1, -30, 1, 0), BackgroundTransparency = 1, Text = "", ZIndex = 2 }, b)
				hit.MouseButton1Click:Connect(function() copyUrl(item.url) end)
			end
			tw(b, 0.3, { GroupTransparency = 0 })
			if item.expires_in then task.delay(item.expires_in, function() if b.Parent then dismiss() end end) end
		end

		local function addToLog(item)
			table.insert(ann.log, item)
		end

		local function allowed(item, now)
			if item.starts and now < item.starts then return false end
			if item.expires and now > item.expires then return false end
			if item.users and not table.find(item.users, player.UserId) then return false end
			if item.exclude_users and table.find(item.exclude_users, player.UserId) then return false end
			if item.places and not table.find(item.places, game.PlaceId) then return false end
			return true
		end

		local function show(item)
			local id = tostring(item.id or (item.title or "") .. (item.content or ""))
			if ann.shown[id] then return end
			ann.shown[id] = true
			addToLog(item)
			Window:Notify({
				Title = "📢 " .. (item.title or "Announcement from Admin"), Content = item.content or "",
				Type = COLORS[item.type] and item.type or "Info", Duration = item.duration or 8,
				Icon = item.icon, Sound = item.sound, Volume = item.volume,
				Callback = item.url and function() copyUrl(item.url) end or nil,
			})
			if item.pin then pinBanner(item) end
		end

		local function fetch(url)
			local u = url .. (url:find("?", 1, true) and "&" or "?") .. "t=" .. os.time()
			local ok, body = pcall(function()
				if httpReq then
					local r = httpReq({ Url = u, Method = "GET" })
					return r and r.Body
				end
				return game:HttpGet(u)
			end)
			if not ok or type(body) ~= "string" then return nil end
			local ok2, d = pcall(function() return HttpService:JSONDecode(body) end)
			return ok2 and d or nil
		end

		local function process(cfg, o)
			if type(cfg) ~= "table" then return false end
			local now = os.time()

			-- kill-switch: admin remotely disables the script
			if cfg.kill and allowed(cfg.kill, now) ~= false then
				local k = type(cfg.kill) == "table" and cfg.kill or {}
				Window:Notify({ Title = "⛔ " .. (k.title or "Admin"), Content = k.content or "The script has been remotely disabled.", Type = "Error", Duration = 0 })
				task.delay(k.delay or 4, function() Window:Destroy() end)
				return true
			end
			-- maintenance
			if cfg.maintenance and cfg.maintenance.on then
				local m = cfg.maintenance
				if not ann.shown["_maint"] then
					ann.shown["_maint"] = true
					Window:Notify({ Title = "🛠 Maintenance", Content = m.message or "The script is under maintenance.", Type = "Warning", Duration = 0 })
					if o.OnMaintenance then task.spawn(o.OnMaintenance, m.message) end
					if m.lock then task.delay(3, function() Window:Destroy() end) end
				end
			end
			-- update
			if cfg.version and o.Version and tonumber(cfg.version) and tonumber(cfg.version) > o.Version and not ann.shown["_ver" .. cfg.version] then
				ann.shown["_ver" .. cfg.version] = true
				Window:Notify({
					Title = "🆕 Update available v" .. tostring(cfg.version), Content = (cfg.changelog or "Click to copy the download link.") .. "", Type = "Success", Duration = 12,
					Callback = (o.UpdateUrl or cfg.update_url) and function() copyUrl(o.UpdateUrl or cfg.update_url) end or nil,
				})
			end
			-- announcement list
			for _, item in ipairs(cfg.announcements or {}) do
				local id = tostring(item.id or "")
				local done = id ~= "" and seen[id] and not item.repeatable
				if not done and allowed(item, now) then
					show(item)
					if id ~= "" and not item.pin and not item.repeatable then seen[id] = true saveSeen() end
				end
			end
			return true
		end

		function Window:CheckAnnouncements()
			local o = ann.opts
			if not o or not o.Url then return false end
			return process(fetch(o.Url), o)
		end

		function Window:StartAnnouncements(o)
			o = o or {}
			ann.opts = o
			if ann.running then return end
			ann.running = true
			task.spawn(function()
				while ann.running and gui.Parent do
					Window:CheckAnnouncements()
					task.wait(math.max(o.Interval or 60, 10))
				end
			end)
		end
		function Window:StopAnnouncements() ann.running = false end


		return Window
	end
end

return Library
-- ============ CREDITS (logo) + ANIMATION WATERMARK ============
local addCredits = (function()
-- ============================================================
--  CREDITS ADDON (có logo) - không cần sửa file thư viện
--  Library = loadfile("credits_addon.lua")()(Library)
--  Window:CreateCreditsTab({ Team = {...}, Links = {...}, Note = "..." })
-- ============================================================
return function(Library)
	-- Logo mặc định (icon của icons8.com). Muốn dùng logo riêng thì truyền Icon = id / link / "file.png"
	local LOGOS = {
		discord = "https://img.icons8.com/color/96/discord-logo.png",
		tiktok = "https://img.icons8.com/color/96/tiktok--v1.png",
		youtube = "https://img.icons8.com/color/96/youtube-play.png",
		facebook = "https://img.icons8.com/color/96/facebook-new.png",
		github = "https://img.icons8.com/glyph-neue/96/github.png",
	}

	local baseCreate = Library.CreateWindow
	function Library:CreateWindow(opts)
		local Window = baseCreate(self, opts)

		function Window:CreateCreditsTab(c)
			c = c or {}
			local tab = Window:CreateTab(c.TabName or "Credits", c.Icon)

			local function copy(label, link)
				local ok = false
				if setclipboard then ok = pcall(setclipboard, link) end
				Window:Notify({
					Title = ok and ("Đã copy link " .. label) or label,
					Content = link,
					Type = ok and "Success" or "Info",
					Duration = ok and 3 or 10,
				})
			end

			-- ---------- người làm ----------
			local team = tab:CreateSection("Người thực hiện", "Left")
			for _, p in ipairs(c.Team or {}) do
				team:AddLabel("• " .. p.Name .. (p.Role and ("  -  " .. p.Role) or ""))
			end

			-- ---------- kênh chính chủ ----------
			local social = tab:CreateSection("Kênh chính chủ", "Right")
			for _, l in ipairs(c.Links or {}) do
				local btn = social:AddButton({
					Name = l.Name,
					Icon = l.Icon or LOGOS[(l.Type or ""):lower()],
					Tooltip = l.Link,
					Callback = function() copy(l.Name, l.Link) end,
				}).Instance
				btn.Size = UDim2.new(1, 0, 0, 38)

				-- nền trắng tròn phía sau logo cho dễ nhìn trên nút
				local icon = btn:FindFirstChild("Icon")
				if icon then
					icon.Size = UDim2.fromOffset(26, 26)
					icon.Position = UDim2.new(0, 8, 0.5, 0)
					icon.BackgroundColor3 = Color3.new(1, 1, 1)
					icon.BackgroundTransparency = 0
					local round = Instance.new("UICorner")
					round.CornerRadius = UDim.new(1, 0)
					round.Parent = icon
				end
			end
			social:AddLabel("Bấm vào nút để copy link.")

			-- ---------- ghi chú ----------
			if c.Note then
				tab:CreateSection("Thông báo", "Left"):AddLabel(c.Note)
			end

			return tab
		end

		return Window
	end

	return Library
end
end)()

local function addWatermarkAnim(Library)
	local RunService = game:GetService("RunService")
	local TextService = game:GetService("TextService")
	local FONT = Enum.Font.GothamBold
	local SYMBOLS = { "#", "$", "%", "&", "@", "?", "!", "*", "+", "=", "<", ">", "~", "^" }

	local function guiHost()
		if typeof(gethui) == "function" then
			local ok, r = pcall(gethui)
			if ok and r then return r end
		end
		local ok = pcall(function() return game:GetService("CoreGui"):GetChildren() end)
		if ok then return game:GetService("CoreGui") end
		return game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
	end

	local baseCreate = Library.CreateWindow
	function Library:CreateWindow(opts)
		local Window = baseCreate(self, opts)
		local gui = guiHost():FindFirstChild(opts.Name or "AutoFarmUI")
		local wm, title, dot
		for _, f in ipairs(gui:GetChildren()) do
			if f:IsA("Frame") and f.AutomaticSize == Enum.AutomaticSize.X then wm = f break end
		end
		if not wm then return Window end
		for _, c in ipairs(wm:GetChildren()) do
			if c:IsA("TextLabel") and c.LayoutOrder == 2 then title = c end
			if c:IsA("Frame") and c.LayoutOrder == 1 then dot = c end
		end

		local holder = Instance.new("Frame")
		holder.BackgroundTransparency, holder.LayoutOrder, holder.Parent = 1, 2, wm
		title.Visible = false
		local chars, labels, start = {}, {}, os.clock()

		local function glyph(x, w, text)
			local l = Instance.new("TextLabel")
			l.BackgroundTransparency, l.Font, l.TextSize, l.Text = 1, FONT, 13, text
			l.Size, l.Position, l.Parent = UDim2.fromOffset(w, 30), UDim2.fromOffset(x, 0), holder
			return l
		end
		local cursor
		local function build(text)
			holder:ClearAllChildren()
			chars, labels = {}, {}
			local x = 0
			for a, b in utf8.graphemes(text) do
				local ch = text:sub(a, b)
				local w = TextService:GetTextSize(ch, 13, FONT, Vector2.new(1000, 30)).X
				table.insert(chars, { ch = ch, w = w, x = x })
				table.insert(labels, glyph(x, w, ch))
				x += w
			end
			cursor = glyph(x, 6, "|")
			holder.Size = UDim2.fromOffset(x + 6, 30)
			start = os.clock()
		end

		local conn
		conn = RunService.Heartbeat:Connect(function()
			if not holder.Parent then conn:Disconnect() return end
			local n = #chars
			if n == 0 or not wm.Visible then return end
			local base, accent = title.TextColor3, dot.BackgroundColor3
			local typeTime = n * 0.22 + 1.5
			local t = (os.clock() - start) % (3 + typeTime + 2.5)
			local mode = "wave"
			if t >= 3 + typeTime then mode, t = "glitch", t - 3 - typeTime
			elseif t >= 3 then mode, t = "type", t - 3 end

			local shown = n
			if mode == "type" then
				if t < n * 0.08 then shown = n - math.floor(t / 0.08)
				else shown = math.clamp(math.floor((t - n * 0.08 - 0.3) / 0.14), 0, n) end
			end

			local cx = 0
			for i, l in ipairs(labels) do
				local c = chars[i]
				local text, y, color = c.ch, 0, base
				if mode == "wave" then
					local s = math.sin(t * 6 - i * 0.7)
					y, color = s * 3, base:Lerp(accent, (s + 1) / 2)
				elseif mode == "glitch" and t < 0.3 + (i / n) * 1.2 and text ~= " " then
					text, y, color = SYMBOLS[math.random(#SYMBOLS)], math.random(-2, 2), accent
				end
				l.Text, l.TextColor3, l.Position = text, color, UDim2.fromOffset(c.x, y)
				l.Visible = i <= shown
				if i <= shown then cx += c.w end
			end
			cursor.Position, cursor.TextColor3 = UDim2.fromOffset(cx, 0), accent
			cursor.Visible = mode == "type" and os.clock() % 0.6 < 0.35
		end)

		local baseSet = Window.SetWatermark
		function Window:SetWatermark(text)
			baseSet(self, text)
			build(text or "")
		end
		build(title.Text)
		return Window
	end
	return Library
end

Library = addWatermarkAnim(addCredits(Library))
return Library
