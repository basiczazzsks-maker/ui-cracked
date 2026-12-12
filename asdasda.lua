--[[
  RoxyzLib - thu vien UI cho Roblox executor
  ------------------------------------------------------------------
  local Lib = loadstring(readfile("roxyz_lib.lua"))()     -- hoac loadstring(game:HttpGet(link))()

  Lib:Loader(opt)        -> loader mini   (:Set(percent, text) :Finish() :Fail(text))
  Lib:StatusCard(opt)    -> the trang thai (:SetStatus :SetRight :SetProgress :SetInfo :SetSub :SetVisible)
  Lib:CreateWindow(opt)  -> menu co Tab + profile Roblox (avatar, ten) o goc duoi ben trai
  Lib:Notify({Content = "...", Time = 2})
  Lib.Legacy(win, opt)   -> bao cu API cu (win:Tab(n) / t:Toggle(n, def, cb)) + OrionLib

  Tab co: Section, Label, Paragraph, Button, Toggle, Slider, Dropdown, Textbox, Keybind
  Doi mau / anh truoc khi tao UI:  Lib.Theme.Accent = Color3...   Lib.Assets.Logo = "link .png"
]]

local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local HttpService = game:GetService("HttpService")
local LP = Players.LocalPlayer

local Lib = {
    Theme = {
        Accent = Color3.fromRGB(30, 144, 255),
        Bg = Color3.fromRGB(15, 15, 19),
        Row = Color3.fromRGB(26, 26, 33),
        Text = Color3.fromRGB(225, 225, 235),
        Dim = Color3.fromRGB(135, 135, 148),
        Red = Color3.fromRGB(255, 100, 100),
    },
    Assets = {
        Logo = "https://i.ibb.co/7tsT4DJ7/1fecbf75dee53cd8ba2b472921883273.png",
        Background = "https://4kwallpapers.com/images/walls/thumbs_3t/28308.jpg",
        Model = "https://i.ibb.co/wZgz7GrX/1000028808.png", -- anh model nam duoi status
    },
}
local T = Lib.Theme

-- ==================== HELPERS ====================
local function new(class, props, parent)
    local o = Instance.new(class)
    if o:IsA("GuiObject") then o.BorderSizePixel = 0 end
    for k, v in pairs(props or {}) do o[k] = v end
    o.Parent = parent
    return o
end
local function corner(o, r)
    return new("UICorner", {CornerRadius = UDim.new(0, r or 8)}, o)
end
local function stroke(o)
    return new("UIStroke", {Color = T.Accent, Thickness = 1.2, Transparency = 0.35,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border}, o)
end
local function label(parent, str, size, pos, extra)
    local props = {Text = str, Size = size, Position = pos or UDim2.new(), BackgroundTransparency = 1,
        TextColor3 = T.Text, Font = Enum.Font.GothamMedium, TextSize = 12,
        TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd}
    for k, v in pairs(extra or {}) do props[k] = v end
    return new("TextLabel", props, parent)
end
local function button(parent, str, h)
    local b = new("TextButton", {Size = UDim2.new(1, -4, 0, h or 28), BackgroundColor3 = T.Row,
        Text = str, TextColor3 = T.Text, Font = Enum.Font.GothamMedium, TextSize = 12,
        TextTruncate = Enum.TextTruncate.AtEnd, AutoButtonColor = true}, parent)
    corner(b, 6)
    return b
end
local function scrollList(parent, props)
    local p = {BackgroundTransparency = 1, ScrollBarThickness = 2, CanvasSize = UDim2.new(),
        AutomaticCanvasSize = Enum.AutomaticSize.Y}
    for k, v in pairs(props or {}) do p[k] = v end
    local s = new("ScrollingFrame", p, parent)
    new("UIListLayout", {Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder}, s)
    return s
end
local function isPress(i)
    return i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch
end
local function drag(handle, target)
    local start, origin, active
    handle.InputBegan:Connect(function(i)
        if isPress(i) then active, start, origin = i, i.Position, target.Position end
    end)
    local c1 = UIS.InputChanged:Connect(function(i)
        if active and (i.UserInputType == Enum.UserInputType.MouseMovement or i == active) then
            local d = i.Position - start
            target.Position = UDim2.new(origin.X.Scale, origin.X.Offset + d.X, origin.Y.Scale, origin.Y.Offset + d.Y)
        end
    end)
    local c2 = UIS.InputEnded:Connect(function(i)
        if active and (i == active or i.UserInputType == Enum.UserInputType.MouseButton1) then active = nil end
    end)
    handle.Destroying:Connect(function() c1:Disconnect() c2:Disconnect() end)
end
local function fit(obj, w, h, max)
    local v = workspace.CurrentCamera.ViewportSize
    new("UIScale", {Scale = math.min(max or 1, v.X / (w + 30), v.Y / (h + 60))}, obj)
end

-- gui parent
local GuiRoot
local function guiRoot()
    if GuiRoot then return GuiRoot end
    if gethui then
        local ok, g = pcall(gethui)
        if ok and g then GuiRoot = g return g end
    end
    local ok, cg = pcall(function() return game:GetService("CoreGui") end)
    if ok and cg then
        local test = Instance.new("ScreenGui")
        local can = pcall(function() test.Parent = cg end)
        test:Destroy()
        if can then GuiRoot = cg return cg end
    end
    GuiRoot = LP:WaitForChild("PlayerGui")
    return GuiRoot
end
local function screen(name, order)
    local root = guiRoot()
    local old = root:FindFirstChild(name)
    if old then old:Destroy() end
    return new("ScreenGui", {Name = name, ResetOnSpawn = false, DisplayOrder = order,
        ZIndexBehavior = Enum.ZIndexBehavior.Sibling}, root)
end

-- ==================== TAI ANH (tu kiem tra, tu bo cache loi) ====================
local function isImage(d)
    return type(d) == "string" and #d > 100 and (d:sub(1, 4) == "\137PNG" or d:sub(1, 2) == "\255\216"
        or d:sub(1, 4) == "GIF8")
end
local assetCache = {}
local function fetch(url)
    if not url or url == "" then return nil end
    if assetCache[url] then return assetCache[url] end
    local getAsset = getcustomasset or getsynasset
    if not (getAsset and writefile and isfile and readfile) then return nil end
    local ext = (url:match("%.(%w+)[^%.]*$") or "png"):lower()
    if ext ~= "png" and ext ~= "jpg" and ext ~= "jpeg" then ext = "png" end
    local file = "roxyzlib_" .. url:gsub("%W", ""):sub(-28) .. "." .. ext
    local ok, err = pcall(function()
        if not isfile(file) or not isImage(readfile(file)) then
            local data = game:HttpGet(url)
            assert(isImage(data), "khong phai anh (host tra ve trang loi?)")
            writefile(file, data)
        end
        assetCache[url] = getAsset(file)
    end)
    if not ok then warn("[RoxyzLib] Image error: " .. tostring(err)) end
    return assetCache[url]
end
function Lib:Preload()
    fetch(Lib.Assets.Logo)
    fetch(Lib.Assets.Background)
    fetch(Lib.Assets.Model)
end

local function image(url, props, parent, radius, fallback)
    props.BackgroundTransparency = 1
    local img = new("ImageLabel", props, parent)
    corner(img, radius or 10)
    local asset = fetch(url)
    img.Image = asset or ""
    if not asset and fallback then
        label(img, fallback, UDim2.fromScale(1, 1), nil, {Font = Enum.Font.GothamBlack, TextScaled = true,
            TextXAlignment = Enum.TextXAlignment.Center, TextColor3 = T.Accent})
    end
    return img
end
local function background(parent, transparency)
    return image(Lib.Assets.Background, {Size = UDim2.fromScale(1, 1), ZIndex = 0,
        ScaleType = Enum.ScaleType.Crop, ImageTransparency = transparency}, parent, 12)
end
local function logo(parent, size, pos)
    return image(Lib.Assets.Logo, {Size = UDim2.fromOffset(size, size), Position = pos,
        ScaleType = Enum.ScaleType.Fit}, parent, 10, "R")
end

-- ==================== NOTIFY ====================
local notifyGui, notifyHolder
function Lib:Notify(o)
    o = o or {}
    if not notifyGui or not notifyGui.Parent then
        notifyGui = screen("RoxyzNotify", 1000)
        notifyHolder = new("Frame", {Size = UDim2.new(0, 230, 1, -20), Position = UDim2.new(1, -240, 0, 10),
            BackgroundTransparency = 1}, notifyGui)
        new("UIListLayout", {Padding = UDim.new(0, 4), VerticalAlignment = Enum.VerticalAlignment.Bottom}, notifyHolder)
    end
    local l = label(notifyHolder, "  " .. tostring(o.Content or ""), UDim2.new(1, 0, 0, 28), nil,
        {BackgroundTransparency = 0.05, BackgroundColor3 = T.Bg})
    corner(l, 6)
    task.delay(o.Time or 2, function() l:Destroy() end)
end

-- ==================== THE MINI (dung chung cho Loader + StatusCard) ====================
local function buildCard(gui, opt)
    local card = new("Frame", {Size = UDim2.fromOffset(300, 120), AnchorPoint = opt.Anchor or Vector2.new(0, 0),
        Position = opt.Position or UDim2.fromOffset(10, 64), BackgroundColor3 = T.Bg, Active = true}, gui)
    fit(card, 300, 120)
    corner(card, 12)
    stroke(card)
    background(card, 0.55)
    -- anh model dung o day duoi cung ben phai cua the (nam trong gui, chu o tren de doc duoc)
    if opt.Model then
        local ms = opt.ModelSize or Vector2.new(175, 240)
        image(Lib.Assets.Model, {Size = UDim2.fromOffset(ms.X, ms.Y), AnchorPoint = Vector2.new(1, 1),
            Position = UDim2.new(1, -4, 1, 0), ScaleType = Enum.ScaleType.Fit}, card, 0)
    end
    logo(card, 44, UDim2.fromOffset(12, 12))
    label(card, opt.Title or "ROXYZ HUB", UDim2.new(1, -76, 0, 24), UDim2.fromOffset(66, 12),
        {Font = Enum.Font.GothamBlack, TextSize = 20})
    local sub = label(card, opt.Sub or "", UDim2.new(1, -76, 0, 14), UDim2.fromOffset(66, 38),
        {TextColor3 = T.Dim, TextSize = 11})
    local status = label(card, "...", UDim2.new(1, -90, 0, 16), UDim2.fromOffset(12, 66), {TextSize = 11})
    local right = label(card, "", UDim2.fromOffset(70, 16), UDim2.new(1, -82, 0, 66),
        {TextColor3 = T.Accent, Font = Enum.Font.GothamBlack, TextSize = 12,
         TextXAlignment = Enum.TextXAlignment.Right})
    local track = new("Frame", {Size = UDim2.new(1, -24, 0, 6), Position = UDim2.fromOffset(12, 88),
        BackgroundColor3 = T.Row}, card)
    corner(track, 3)
    local fill = new("Frame", {Size = UDim2.fromScale(0, 1), BackgroundColor3 = T.Accent}, track)
    corner(fill, 3)
    local info = label(card, opt.Info or "", UDim2.new(1, -24, 0, 14), UDim2.fromOffset(12, 100),
        {TextColor3 = T.Dim, TextSize = 10})
    if opt.Drag ~= false then drag(card, card) end

    local c = {Frame = card, Gui = gui}
    function c:SetSub(s) sub.Text = tostring(s) end
    function c:SetStatus(s, color) status.Text = tostring(s) status.TextColor3 = color or T.Text end
    function c:SetRight(s) right.Text = tostring(s) end
    function c:SetInfo(s) info.Text = tostring(s) end
    function c:SetProgress(p)
        TweenService:Create(fill, TweenInfo.new(0.3), {Size = UDim2.fromScale(math.clamp(p, 0, 1), 1)}):Play()
    end
    function c:SetVisible(v) card.Visible = v end
    function c:Destroy() gui:Destroy() end
    return c
end

function Lib:Loader(opt)
    opt = opt or {}
    local gui = screen("RoxyzLoading", 10000)
    gui.IgnoreGuiInset = true
    local wait = label(gui, "ROXYZ HUB  •  Installing images...", UDim2.new(1, 0, 0, 24),
        UDim2.new(0, 0, 0.5, -12), {TextXAlignment = Enum.TextXAlignment.Center, TextSize = 13})
    task.wait()
    Lib:Preload()
    wait:Destroy()
    local card = buildCard(gui, {Title = opt.Title, Sub = opt.Sub or "Loading",
        Anchor = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Drag = false,
        Info = opt.Hint or "RightCtrl hoac nut logo de bat / tat UI"})
    card:SetStatus("Initializing...")
    card:SetRight("0%")
    local started = os.clock()
    local l = {Card = card, Gui = gui}
    function l:Set(p, msg)
        if msg then card:SetStatus(msg) end
        card:SetRight(math.floor(p) .. "%")
        card:SetProgress(p / 100)
    end
    function l:Finish()
        l:Set(100, "Ready!")
        task.delay(math.max(0.6, 2.5 - (os.clock() - started)), function() gui:Destroy() end)
    end
    function l:Fail(msg)
        card:SetStatus(msg, T.Red)
        task.delay(4, function() gui:Destroy() end)
    end
    return l
end

function Lib:StatusCard(opt)
    opt = opt or {}
    local gui = screen(opt.GuiName or "RoxyzStatus", 997)
    return buildCard(gui, {Title = opt.Title, Sub = opt.Sub or "Status",
        Position = opt.Position, Anchor = opt.Anchor, Info = opt.Info, Drag = opt.Drag,
        Model = opt.Model ~= false, ModelSize = opt.ModelSize}) -- Model = false de tat anh model
end

-- ==================== WINDOW ====================
function Lib:CreateWindow(opt)
    opt = opt or {}
    local win = {Flags = {}}
    local setters, loading, listeners = {}, false, {}
    local folder = opt.Folder or "RoxyzHub"
    local FILE = folder .. "/" .. tostring(opt.Config or game.GameId) .. ".txt"

    local function save()
        if loading or not writefile then return end
        pcall(function()
            if makefolder and isfolder and not isfolder(folder) then makefolder(folder) end
            writefile(FILE, HttpService:JSONEncode(win.Flags))
        end)
    end
    function win:SaveConfig() save() end
    function win:Set(flag, v) if setters[flag] then setters[flag](v) end end
    function win:Get(flag) return win.Flags[flag] end
    function win:LoadConfig()
        local data = {}
        pcall(function()
            if isfile and isfile(FILE) then data = HttpService:JSONDecode(readfile(FILE)) end
        end)
        loading = true
        for flag, v in pairs(data) do win:Set(flag, v) end
        loading = false
    end
    function win:Notify(o) Lib:Notify(o) end

    local size = opt.Size or Vector2.new(560, 360)
    local gui = screen(opt.GuiName or "RoxyzMenu", 999)
    gui.Enabled = false
    win.Gui = gui
    local main = new("Frame", {Size = UDim2.fromOffset(size.X, size.Y), AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5), BackgroundColor3 = T.Bg}, gui)
    corner(main, 12)
    stroke(main)
    fit(main, size.X, size.Y)
    background(main, 0.75)
    logo(main, 24, UDim2.fromOffset(10, 5))
    local title = (opt.Name or "ROXYZ HUB") .. (opt.Subtitle and ("  |  " .. opt.Subtitle) or "")
    local header = label(main, title, UDim2.new(1, -84, 0, 34), UDim2.fromOffset(42, 0),
        {Font = Enum.Font.GothamBlack, TextSize = 14, Active = true})
    drag(header, main)

    -- bat / tat
    local function setOpen(v)
        gui.Enabled = v
        for _, fn in ipairs(listeners) do task.spawn(fn, v) end
    end
    function win:Toggle(v)
        if v == nil then v = not gui.Enabled end
        setOpen(v)
    end
    function win:OnToggle(fn) table.insert(listeners, fn) end
    local closeBtn = new("TextButton", {Size = UDim2.fromOffset(24, 24), Position = UDim2.new(1, -30, 0, 5),
        BackgroundColor3 = T.Row, Text = "X", TextColor3 = T.Text, Font = Enum.Font.GothamBold, TextSize = 12}, main)
    corner(closeBtn, 6)
    closeBtn.Activated:Connect(function() setOpen(false) end)

    -- sidebar + profile Roblox
    local showProfile = opt.Profile ~= false
    local side = scrollList(main, {Size = UDim2.new(0, 112, 1, showProfile and -102 or -42),
        Position = UDim2.fromOffset(8, 34)})
    if showProfile then
        local pf = new("Frame", {Size = UDim2.fromOffset(112, 54), Position = UDim2.new(0, 8, 1, -62),
            BackgroundColor3 = T.Row}, main)
        corner(pf, 8)
        local av = new("ImageLabel", {Size = UDim2.fromOffset(36, 36), Position = UDim2.fromOffset(9, 9),
            BackgroundColor3 = T.Bg, Image = string.format(
                "rbxthumb://type=AvatarHeadShot&id=%d&w=150&h=150", LP.UserId)}, pf)
        corner(av, 18)
        local dn = label(pf, LP.DisplayName, UDim2.new(1, -56, 0, 16), UDim2.fromOffset(52, 10),
            {Font = Enum.Font.GothamBold, TextSize = 11})
        local un = label(pf, "@" .. LP.Name, UDim2.new(1, -56, 0, 14), UDim2.fromOffset(52, 27),
            {TextColor3 = T.Dim, TextSize = 9})
        win.Profile = {Avatar = av, DisplayName = dn, Username = un}
    end

    -- nut logo (keo duoc) + phim tat
    local btnGui = screen("RoxyzButton", 998)
    local open = new("TextButton", {Size = UDim2.fromOffset(40, 40), Position = UDim2.new(0, 10, 0.35, 0),
        BackgroundColor3 = T.Bg, Text = "", Active = true}, btnGui)
    corner(open, 10)
    stroke(open)
    logo(open, 32, UDim2.fromOffset(4, 4))
    drag(open, open)
    local pressAt
    open.InputBegan:Connect(function(i) if isPress(i) then pressAt = open.AbsolutePosition end end)
    open.Activated:Connect(function()
        if not pressAt or (open.AbsolutePosition - pressAt).Magnitude < 6 then win:Toggle() end
    end)
    local toggleKey = opt.ToggleKey or Enum.KeyCode.RightControl
    local keyConn = UIS.InputBegan:Connect(function(i, gp)
        if not gp and i.KeyCode == toggleKey then win:Toggle() end
    end)
    function win:Destroy()
        keyConn:Disconnect()
        gui:Destroy()
        btnGui:Destroy()
    end

    -- ==================== TAB ====================
    local pages = {}
    function win:Tab(name)
        local page = scrollList(main, {Size = UDim2.new(1, -134, 1, -42), Position = UDim2.fromOffset(126, 34),
            Visible = false})
        local tabBtn = button(side, name)
        local function show()
            for _, p in ipairs(pages) do
                p.page.Visible = p.page == page
                p.btn.BackgroundColor3 = p.page == page and T.Accent or T.Row
            end
        end
        table.insert(pages, {page = page, btn = tabBtn})
        tabBtn.Activated:Connect(show)
        if #pages == 1 then show() end

        local order = 0
        local function add(obj) order = order + 1 obj.LayoutOrder = order return obj end
        local function row(h)
            local f = add(new("Frame", {Size = UDim2.new(1, -4, 0, h or 28), BackgroundColor3 = T.Row}, page))
            corner(f, 6)
            return f
        end
        local function bind(flag, default, apply, cb)
            local function set(v, silent)
                apply(v)
                win.Flags[flag] = v
                if not silent then
                    if cb then task.spawn(cb, v) end
                    save()
                end
            end
            setters[flag] = set
            if default ~= nil then set(default, true) end
            return set
        end

        local tab = {}

        -- text: Section / Label / Paragraph
        function tab:Section(text)
            add(label(page, text, UDim2.new(1, -4, 0, 22), nil, {TextColor3 = T.Accent, Font = Enum.Font.GothamBold}))
        end
        function tab:Label(o)
            local text = type(o) == "table" and o.Text or o
            local l = add(label(page, tostring(text), UDim2.new(1, -4, 0, 18), nil,
                {TextColor3 = type(o) == "table" and o.Color or T.Dim}))
            local obj = {}
            function obj:Set(s) l.Text = tostring(s) end
            function obj:SetColor(c) l.TextColor3 = c end
            return obj
        end
        function tab:Paragraph(o)
            local f = add(new("Frame", {Size = UDim2.new(1, -4, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
                BackgroundColor3 = T.Row}, page))
            corner(f, 6)
            new("UIPadding", {PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8),
                PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8)}, f)
            new("UIListLayout", {Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder}, f)
            local t = label(f, o.Title or "", UDim2.new(1, 0, 0, 16), nil,
                {Font = Enum.Font.GothamBold, LayoutOrder = 1})
            local body = label(f, o.Content or "", UDim2.new(1, 0, 0, 0), nil,
                {TextColor3 = T.Dim, TextWrapped = true, RichText = true, TextYAlignment = Enum.TextYAlignment.Top,
                 TextTruncate = Enum.TextTruncate.None, AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 2})
            local obj = {}
            function obj:Set(title, content)
                if title then t.Text = title end
                if content then body.Text = content end
            end
            return obj
        end

        function tab:Button(o)
            add(button(page, o.Name)).Activated:Connect(function() if o.Callback then task.spawn(o.Callback) end end)
        end

        function tab:Toggle(o)
            local flag = o.Flag or (name .. "|" .. o.Name)
            local f = row()
            label(f, o.Name, UDim2.new(1, -56, 1, 0), UDim2.fromOffset(8, 0))
            local b = button(f, "OFF", 20)
            b.Size, b.Position = UDim2.fromOffset(40, 20), UDim2.new(1, -46, 0, 4)
            local state = o.Default or false
            local set = bind(flag, state, function(v)
                state = v
                b.Text = v and "ON" or "OFF"
                b.BackgroundColor3 = v and T.Accent or T.Bg
            end, o.Callback)
            b.Activated:Connect(function() set(not state) end)
            return {Set = function(_, v) set(v) end, Get = function() return state end}
        end

        function tab:Slider(o)
            local flag = o.Flag or (name .. "|" .. o.Name)
            local min, max, inc = o.Min or 0, o.Max or 100, o.Increment or 1
            local f = row(40)
            local l = label(f, o.Name, UDim2.new(1, -16, 0, 22), UDim2.fromOffset(8, 0))
            local bar = new("TextButton", {Size = UDim2.new(1, -16, 0, 8), Position = UDim2.fromOffset(8, 26),
                BackgroundColor3 = T.Bg, Text = "", AutoButtonColor = false}, f)
            corner(bar, 4)
            local fill = new("Frame", {BackgroundColor3 = T.Accent}, bar)
            corner(fill, 4)
            local current = o.Default or min
            local set = bind(flag, current, function(v)
                current = v
                l.Text = o.Name .. ": " .. tostring(math.floor(v * 1000 + 0.5) / 1000)
                fill.Size = UDim2.fromScale(math.clamp((v - min) / (max - min), 0, 1), 1)
            end, o.Callback)
            local active
            local function move(x)
                local a = math.clamp((x - bar.AbsolutePosition.X) / bar.AbsoluteSize.X, 0, 1)
                local v = math.clamp(min + math.floor((max - min) * a / inc + 0.5) * inc, min, max)
                if v ~= current then set(v) end
            end
            bar.InputBegan:Connect(function(i)
                if isPress(i) then
                    active = i
                    page.ScrollingEnabled = false
                    move(i.Position.X)
                end
            end)
            UIS.InputChanged:Connect(function(i)
                if active and (i == active or i.UserInputType == Enum.UserInputType.MouseMovement) then move(i.Position.X) end
            end)
            UIS.InputEnded:Connect(function(i)
                if active and (i == active or i.UserInputType == Enum.UserInputType.MouseButton1) then
                    active = nil
                    page.ScrollingEnabled = true
                end
            end)
            return {Set = function(_, v) set(v) end, Get = function() return current end}
        end

        function tab:Dropdown(o)
            local flag = o.Flag or (name .. "|" .. o.Name)
            local head = add(button(page, o.Name))
            local opts = add(scrollList(page, {Size = UDim2.new(1, -4, 0, 110), Visible = false,
                BackgroundTransparency = 0.3, BackgroundColor3 = T.Bg}))
            corner(opts, 6)
            local set = bind(flag, o.Default, function(v) head.Text = o.Name .. ": " .. tostring(v) end, o.Callback)
            local dd = {}
            function dd:SetList(items)
                for _, c in ipairs(opts:GetChildren()) do
                    if c:IsA("TextButton") then c:Destroy() end
                end
                for i, item in ipairs(items) do
                    local b = button(opts, tostring(item), 22)
                    b.LayoutOrder = i
                    b.Activated:Connect(function()
                        opts.Visible = false
                        set(item)
                    end)
                end
            end
            function dd:Set(v) set(v) end
            function dd:Get() return win.Flags[flag] end
            dd:SetList(o.Options or {})
            head.Activated:Connect(function() opts.Visible = not opts.Visible end)
            return dd
        end

        function tab:Textbox(o)
            local flag = o.Flag or (name .. "|" .. o.Name)
            local f = row()
            label(f, o.Name, UDim2.new(0.6, -8, 1, 0), UDim2.fromOffset(8, 0))
            local box = new("TextBox", {Size = UDim2.new(0.4, -8, 0, 20), Position = UDim2.new(0.6, 0, 0, 4),
                BackgroundColor3 = T.Bg, Text = o.Default or "", PlaceholderText = o.Placeholder or "",
                TextColor3 = T.Text, TextSize = 12, Font = Enum.Font.Gotham, ClearTextOnFocus = false}, f)
            corner(box, 4)
            local set = bind(flag, o.Default, function(v) box.Text = tostring(v) end, o.Callback)
            box.FocusLost:Connect(function() set(box.Text) end)
            return {Set = function(_, v) set(v) end, Get = function() return box.Text end}
        end

        function tab:Keybind(o)
            local flag = o.Flag or (name .. "|" .. o.Name)
            local key = o.Default or Enum.KeyCode.F
            local f = row()
            label(f, o.Name, UDim2.new(1, -90, 1, 0), UDim2.fromOffset(8, 0))
            local b = button(f, key.Name, 20)
            b.Size, b.Position = UDim2.fromOffset(70, 20), UDim2.new(1, -76, 0, 4)
            win.Flags[flag] = key.Name
            local listening = false
            b.Activated:Connect(function() listening = true b.Text = "..." end)
            UIS.InputBegan:Connect(function(i, gp)
                if listening and i.UserInputType == Enum.UserInputType.Keyboard then
                    listening = false
                    key = i.KeyCode
                    b.Text = key.Name
                    win.Flags[flag] = key.Name
                    save()
                elseif not listening and not gp and i.KeyCode == key then
                    if o.Callback then task.spawn(o.Callback) end
                end
            end)
            setters[flag] = function(name2)
                local ok, kc = pcall(function() return Enum.KeyCode[name2] end)
                if ok and kc then key = kc b.Text = kc.Name win.Flags[flag] = kc.Name end
            end
        end

        return tab
    end

    return win
end

-- ==================== ACCOUNT WINDOW (khong tab, chi thong tin tai khoan - dung cho Kaitun) ====================
-- local acc = Lib:AccountWindow({Name = "ROXYZ HUB", Subtitle = "Kaitun", Stats = {"Level", "Beli"}})
-- acc:Set("Level", 123)      acc:Stat("Them dong", "gia tri")      acc:Section("Tieu de")
function Lib:AccountWindow(opt)
    opt = opt or {}
    local win, listeners, stats = {}, {}, {}
    local W = (opt.Size and opt.Size.X) or 320
    local MAXH = (opt.Size and opt.Size.Y) or 330
    local gui = screen(opt.GuiName or "RoxyzAccount", 999)
    gui.Enabled = false
    win.Gui = gui
    local main = new("Frame", {Size = UDim2.fromOffset(W, 200), AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5), BackgroundColor3 = T.Bg}, gui)
    corner(main, 12)
    stroke(main)
    fit(main, W, MAXH, opt.Scale or 0.85) -- Scale: thu nho toan bo menu (mac dinh 0.85)
    background(main, 0.75)
    logo(main, 24, UDim2.fromOffset(10, 5))
    local title = (opt.Name or "ROXYZ HUB") .. (opt.Subtitle and ("  |  " .. opt.Subtitle) or "")
    local header = label(main, title, UDim2.new(1, -84, 0, 34), UDim2.fromOffset(42, 0),
        {Font = Enum.Font.GothamBlack, TextSize = 13, Active = true})
    drag(header, main)

    local function setOpen(v)
        gui.Enabled = v
        for _, fn in ipairs(listeners) do task.spawn(fn, v) end
    end
    function win:Toggle(v)
        if v == nil then v = not gui.Enabled end
        setOpen(v)
    end
    function win:OnToggle(fn) table.insert(listeners, fn) end
    local closeBtn = new("TextButton", {Size = UDim2.fromOffset(22, 22), Position = UDim2.new(1, -28, 0, 6),
        BackgroundColor3 = T.Row, Text = "X", TextColor3 = T.Text, Font = Enum.Font.GothamBold, TextSize = 11}, main)
    corner(closeBtn, 6)
    closeBtn.Activated:Connect(function() setOpen(false) end)

    -- thong tin tai khoan Roblox (gon)
    local pf = new("Frame", {Size = UDim2.new(1, -16, 0, 60), Position = UDim2.fromOffset(8, 38),
        BackgroundColor3 = T.Row, BackgroundTransparency = 0.15}, main)
    corner(pf, 10)
    local av = new("ImageLabel", {Size = UDim2.fromOffset(44, 44), Position = UDim2.fromOffset(8, 8),
        BackgroundColor3 = T.Bg, Image = string.format("rbxthumb://type=AvatarHeadShot&id=%d&w=150&h=150", LP.UserId)}, pf)
    corner(av, 22)
    label(pf, LP.DisplayName, UDim2.new(1, -68, 0, 18), UDim2.fromOffset(60, 8),
        {Font = Enum.Font.GothamBlack, TextSize = 14})
    label(pf, "@" .. LP.Name, UDim2.new(1, -68, 0, 12), UDim2.fromOffset(60, 27), {TextColor3 = T.Dim, TextSize = 10})
    label(pf, "ID: " .. LP.UserId, UDim2.new(1, -68, 0, 12), UDim2.fromOffset(60, 40), {TextColor3 = T.Dim, TextSize = 9})

    -- danh sach thong so: menu tu co gian theo so dong, khong con thanh cuon
    local list = scrollList(main, {Size = UDim2.new(1, -16, 1, -114), Position = UDim2.fromOffset(8, 106)})
    local layout = list:FindFirstChildOfClass("UIListLayout")
    layout.Padding = UDim.new(0, 3)
    local function resize()
        main.Size = UDim2.fromOffset(W, math.min(MAXH, 106 + layout.AbsoluteContentSize.Y + 8))
    end
    layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(resize)
    resize()

    local order = 0
    local function add(obj) order = order + 1 obj.LayoutOrder = order return obj end
    function win:Section(text)
        add(label(list, text, UDim2.new(1, -4, 0, 18), nil, {TextColor3 = T.Accent, Font = Enum.Font.GothamBold}))
    end
    function win:Stat(name, value)
        if stats[name] then stats[name]:Set(value) return stats[name] end
        local f = add(new("Frame", {Size = UDim2.new(1, -4, 0, 22), BackgroundColor3 = T.Row,
            BackgroundTransparency = 0.15}, list))
        corner(f, 6)
        label(f, name, UDim2.new(0.5, -8, 1, 0), UDim2.fromOffset(8, 0), {TextColor3 = T.Dim, TextSize = 11})
        local v = label(f, tostring(value == nil and "..." or value), UDim2.new(0.5, -8, 1, 0),
            UDim2.new(0.5, 0, 0, 0), {Font = Enum.Font.GothamBold, TextSize = 11, TextXAlignment = Enum.TextXAlignment.Right})
        local obj = {}
        function obj:Set(x) v.Text = tostring(x) end
        stats[name] = obj
        return obj
    end
    function win:Set(name, value) win:Stat(name, value) end
    for _, n in ipairs(opt.Stats or {}) do win:Stat(n) end

    -- nut logo (keo duoc) + phim tat
    local btnGui = screen("RoxyzButton", 998)
    local open = new("TextButton", {Size = UDim2.fromOffset(40, 40), Position = UDim2.new(0, 10, 0.35, 0),
        BackgroundColor3 = T.Bg, Text = "", Active = true}, btnGui)
    corner(open, 10)
    stroke(open)
    logo(open, 32, UDim2.fromOffset(4, 4))
    drag(open, open)
    local pressAt
    open.InputBegan:Connect(function(i) if isPress(i) then pressAt = open.AbsolutePosition end end)
    open.Activated:Connect(function()
        if not pressAt or (open.AbsolutePosition - pressAt).Magnitude < 6 then win:Toggle() end
    end)
    local toggleKey = opt.ToggleKey or Enum.KeyCode.RightControl
    local keyConn = UIS.InputBegan:Connect(function(i, gp)
        if not gp and i.KeyCode == toggleKey then win:Toggle() end
    end)
    function win:Destroy()
        keyConn:Disconnect()
        gui:Destroy()
        btnGui:Destroy()
    end
    return win
end

-- ==================== LEGACY (API cu: win:Tab(n), t:Toggle(n, def, cb), OrionLib) ====================
function Lib.Legacy(win, opt)
    opt = opt or {}
    local legacy = {}
    function legacy:Set(flag, v) win:Set(flag, v) end
    function legacy:Tab(name)
        local tab = win:Tab(name)
        local t = {}
        function t:Label(s)
            local l = tab:Label(s)
            return {NewLabel = function(_, x) l:Set(x) end}
        end
        function t:Line() end
        function t:Section(s) tab:Section(s) end
        function t:Button(n, cb) tab:Button({Name = n, Callback = cb}) end
        function t:Toggle(n, def, cb)
            tab:Toggle({Name = n, Default = def, Callback = cb, Flag = name .. "|T|" .. n})
        end
        function t:Slider(n, min, max, def, cb)
            tab:Slider({Name = n, Min = min, Max = max, Default = def, Callback = cb, Flag = name .. "|S|" .. n})
        end
        function t:Dropdown(n, list, cb, default)
            return tab:Dropdown({Name = n, Options = list, Default = default, Callback = cb, Flag = name .. "|D|" .. n})
        end
        function t:Textbox(n, default, cb)
            tab:Textbox({Name = n, Default = default, Callback = cb, Flag = name .. "|X|" .. n})
        end
        return t
    end
    local orion = {
        Menu = win.Gui,
        MakeNotification = function(_, o) Lib:Notify({Content = o.Content, Time = o.Time}) end,
        Init = function()
            win:LoadConfig()
            for _, flag in ipairs(opt.AutoOn or {}) do win:Set(flag, true) end
        end,
        Destroy = function() win:Destroy() end,
    }
    return legacy, orion
end

return Lib
