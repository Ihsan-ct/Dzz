if _G.DZ_UNLOAD then pcall(_G.DZ_UNLOAD) end

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local LocalPlayer = Players.LocalPlayer
local Camera = workspace.CurrentCamera
local mouse = LocalPlayer:GetMouse()

local HAS_DRAWING = pcall(function() return Drawing.new("Line") end)

local ORIGINAL_FOV = Camera.FieldOfView

-- ============ ANTI-BAN LAYER ============
local AntiBan = {
    enabled = true,
    aimTickMin = 0.03,
    aimTickMax = 0.07,
    espTick = 0.1,
    chamsTick = 0.5,
    camFovTick = 1.0,
    recreateMin = 0.8,
    recreateMax = 1.4,
}

local function rnd(n)
    local s = ""
    for _ = 1, n do s = s .. string.char(math.random(97, 122)) end
    return s
end

local ESP_TAG = rnd(8)
local CHAMS_TAG = rnd(8)
local MENU_TAG = rnd(8)

local function jitter(min, max)
    return min + math.random() * (max - min)
end

local lastAim, lastESP, lastChams, lastFov, lastRecreate = 0, 0, 0, 0, 0

local function shouldRun(last, interval)
    local now = tick()
    if now - last >= interval then return true, now end
    return false, last
end
-- ========================================

local Settings = {
    ESPEnabled = true,
    BoxESP = true,
    SkeletonESP = true,
    NameESP = true,
    HealthESP = true,
    MaxDistance = 2000,
    CameraFOV = 100,

    BoxColor = Color3.fromRGB(0, 255, 255),
    SkeletonColor = Color3.fromRGB(255, 0, 255),
    NameColor = Color3.fromRGB(255, 255, 255),
    HealthColor = Color3.fromRGB(0, 255, 0),
    FOVColor = Color3.fromRGB(255, 0, 255),

    ChamsEnabled = true,
    ChamsColor = Color3.fromRGB(255, 0, 255),

    AimEnabled = true,
    AimKey = Enum.UserInputType.MouseButton2,
    AimFOV = 300,
    AimSmooth = 1.0,
    AimPart = "Head",
    ShowFOV = true,
    AimVisibleOnly = false,
    AimTeamCheck = false,
    AntiBanEnabled = true,
}

local espObjects = {}
local connections = {}
local lockedTarget = nil

local ACCENT = Color3.fromRGB(0, 255, 255)
local ACCENT2 = Color3.fromRGB(255, 0, 255)
local BG = Color3.fromRGB(12, 12, 18)
local BG2 = Color3.fromRGB(22, 22, 32)
local BG3 = Color3.fromRGB(30, 30, 44)
local TXT = Color3.fromRGB(230, 230, 240)
local MUTED = Color3.fromRGB(110, 110, 135)

local targetGui = (gethui and gethui()) or LocalPlayer:WaitForChild("PlayerGui")
local menuGui = Instance.new("ScreenGui")
menuGui.Name = MENU_TAG
menuGui.ResetOnSpawn = false
menuGui.IgnoreGuiInset = true
menuGui.DisplayOrder = 999999
menuGui.Parent = targetGui

local function new(class, props, parent)
    local o = Instance.new(class)
    for k, v in pairs(props or {}) do o[k] = v end
    if parent then o.Parent = parent end
    return o
end

local function tween(obj, time, props)
    local t = TweenService:Create(obj, TweenInfo.new(time, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), props)
    t:Play()
    return t
end

local main = new("Frame", {
    Size = UDim2.new(0, 560, 0, 400),
    Position = UDim2.new(0.5, 0, 0.5, 0),
    AnchorPoint = Vector2.new(0.5, 0.5),
    BackgroundColor3 = BG,
    BorderSizePixel = 0,
    Visible = false,
}, menuGui)
Instance.new("UICorner", main).CornerRadius = UDim.new(0, 12)
local mainStroke = new("UIStroke", {Color = ACCENT, Thickness = 1.5, Transparency = 0.4}, main)
new("UIGradient", {
    Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, ACCENT),
        ColorSequenceKeypoint.new(0.5, Color3.fromRGB(0, 180, 255)),
        ColorSequenceKeypoint.new(1, ACCENT2),
    }),
    Rotation = 45,
}, mainStroke)

local glow = new("Frame", {
    Size = UDim2.new(1, 20, 1, 20),
    Position = UDim2.new(0, -10, 0, -10),
    BackgroundColor3 = ACCENT,
    BackgroundTransparency = 0.92,
    BorderSizePixel = 0,
    ZIndex = 0,
}, main)
Instance.new("UICorner", glow).CornerRadius = UDim.new(0, 16)

local titleBar = new("Frame", {
    Size = UDim2.new(1, 0, 0, 44),
    BackgroundColor3 = Color3.fromRGB(8, 8, 12),
    BorderSizePixel = 0,
}, main)
Instance.new("UICorner", titleBar).CornerRadius = UDim.new(0, 12)

new("Frame", {
    Size = UDim2.new(0, 4, 0, 20),
    Position = UDim2.new(0, 14, 0.5, -10),
    BackgroundColor3 = ACCENT,
    BorderSizePixel = 0,
}, titleBar).Parent = titleBar

new("TextLabel", {
    Size = UDim2.new(0, 220, 1, 0),
    Position = UDim2.new(0, 26, 0, 0),
    BackgroundTransparency = 1,
    Text = "DZ EVV",
    TextColor3 = ACCENT,
    Font = Enum.Font.GothamBlack,
    TextSize = 15,
    TextXAlignment = Enum.TextXAlignment.Left,
}, titleBar)

new("TextLabel", {
    Size = UDim2.new(0, 80, 1, 0),
    Position = UDim2.new(0, 110, 0, 0),
    BackgroundTransparency = 1,
    Text = "BRUTAL",
    TextColor3 = ACCENT2,
    Font = Enum.Font.GothamBold,
    TextSize = 10,
    TextXAlignment = Enum.TextXAlignment.Left,
}, titleBar)

new("TextLabel", {
    Size = UDim2.new(0, 80, 1, 0),
    Position = UDim2.new(1, -110, 0, 0),
    BackgroundTransparency = 1,
    Text = "v2.1.0",
    TextColor3 = MUTED,
    Font = Enum.Font.Gotham,
    TextSize = 10,
    TextXAlignment = Enum.TextXAlignment.Right,
}, titleBar)

local closeBtn = new("TextButton", {
    Size = UDim2.new(0, 28, 0, 28),
    Position = UDim2.new(1, -38, 0.5, -14),
    BackgroundColor3 = Color3.fromRGB(40, 20, 24),
    Text = "X",
    TextColor3 = Color3.fromRGB(255, 90, 90),
    Font = Enum.Font.GothamBold,
    TextSize = 14,
    AutoButtonColor = false,
}, titleBar)
Instance.new("UICorner", closeBtn).CornerRadius = UDim.new(0, 6)

local dragging, dragStart, startPos
titleBar.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        dragging = true
        dragStart = input.Position
        startPos = main.Position
        input.Changed:Connect(function()
            if input.UserInputState == Enum.UserInputState.End then dragging = false end
        end)
    end
end)
UserInputService.InputChanged:Connect(function(input)
    if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
        local delta = input.Position - dragStart
        main.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
    end
end)

local sidebar = new("Frame", {
    Size = UDim2.new(0, 130, 1, -44),
    Position = UDim2.new(0, 0, 0, 44),
    BackgroundColor3 = Color3.fromRGB(10, 10, 16),
    BorderSizePixel = 0,
}, main)

local tabList = new("Frame", {
    Size = UDim2.new(1, 0, 1, 0),
    BackgroundTransparency = 1,
}, sidebar)
local tabLayout = Instance.new("UIListLayout")
tabLayout.Padding = UDim.new(0, 3)
tabLayout.SortOrder = Enum.SortOrder.LayoutOrder
tabLayout.Parent = tabList

local contentArea = new("Frame", {
    Size = UDim2.new(1, -130, 1, -70),
    Position = UDim2.new(0, 130, 0, 44),
    BackgroundTransparency = 1,
}, main)

local tabs = {}
local activeTab = nil

local function setActiveTab(target)
    for _, t in ipairs(tabs) do
        local on = (t == target)
        t.scroll.Visible = on
        t.indicator.Visible = on
        t.btn.TextColor3 = on and ACCENT or MUTED
        t.btn.BackgroundColor3 = on and BG3 or Color3.fromRGB(10, 10, 16)
    end
    activeTab = target
end

local function newTab(label)
    local container = new("Frame", {
        Size = UDim2.new(1, 0, 0, 38),
        BackgroundColor3 = Color3.fromRGB(10, 10, 16),
        BorderSizePixel = 0,
        LayoutOrder = #tabs + 1,
    }, tabList)

    local indicator = new("Frame", {
        Size = UDim2.new(0, 3, 0, 18),
        Position = UDim2.new(0, 0, 0.5, -9),
        BackgroundColor3 = ACCENT,
        BorderSizePixel = 0,
        Visible = false,
    }, container)
    Instance.new("UICorner", indicator).CornerRadius = UDim.new(1, 0)

    local btn = new("TextButton", {
        Size = UDim2.new(1, 0, 1, 0),
        BackgroundColor3 = Color3.fromRGB(10, 10, 16),
        Text = "  " .. label,
        TextColor3 = MUTED,
        Font = Enum.Font.GothamBold,
        TextSize = 13,
        TextXAlignment = Enum.TextXAlignment.Left,
        AutoButtonColor = false,
    }, container)

    local scroll = new("ScrollingFrame", {
        Size = UDim2.new(1, -24, 1, -16),
        Position = UDim2.new(0, 12, 0, 8),
        BackgroundTransparency = 1,
        ScrollBarThickness = 3,
        ScrollBarImageColor3 = ACCENT,
        CanvasSize = UDim2.new(0, 0, 0, 0),
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        Visible = false,
    }, contentArea)

    local layout = Instance.new("UIListLayout")
    layout.Padding = UDim.new(0, 5)
    layout.SortOrder = Enum.SortOrder.LayoutOrder
    layout.Parent = scroll

    local tab = {btn = btn, scroll = scroll, indicator = indicator, container = container}
    table.insert(tabs, tab)
    btn.MouseButton1Click:Connect(function() setActiveTab(tab) end)
    return tab
end

local order = 0
local function nextOrder() order = order + 1; return order end

local function addSection(parent, text)
    new("TextLabel", {
        Size = UDim2.new(1, 0, 0, 20),
        BackgroundTransparency = 1,
        Text = text:upper(),
        TextColor3 = ACCENT,
        Font = Enum.Font.GothamBold,
        TextSize = 10,
        TextXAlignment = Enum.TextXAlignment.Left,
        LayoutOrder = nextOrder(),
    }, parent)
end

local function addToggle(parent, name, getFn, setFn)
    local btn = new("TextButton", {
        Size = UDim2.new(1, 0, 0, 32),
        BackgroundColor3 = BG2,
        Text = "",
        AutoButtonColor = false,
        LayoutOrder = nextOrder(),
    }, parent)
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 6)

    new("TextLabel", {
        Size = UDim2.new(1, -54, 1, 0),
        Position = UDim2.new(0, 12, 0, 0),
        BackgroundTransparency = 1,
        Text = name,
        TextColor3 = TXT,
        Font = Enum.Font.Gotham,
        TextSize = 12,
        TextXAlignment = Enum.TextXAlignment.Left,
    }, btn)

    local track = new("Frame", {
        Size = UDim2.new(0, 28, 0, 14),
        Position = UDim2.new(1, -40, 0.5, -7),
        BackgroundColor3 = Color3.fromRGB(45, 45, 60),
        BorderSizePixel = 0,
    }, btn)
    Instance.new("UICorner", track).CornerRadius = UDim.new(1, 0)

    local knob = new("Frame", {
        Size = UDim2.new(0, 10, 0, 10),
        Position = UDim2.new(0, 2, 0.5, -5),
        BackgroundColor3 = TXT,
        BorderSizePixel = 0,
    }, track)
    Instance.new("UICorner", knob).CornerRadius = UDim.new(1, 0)

    local on = getFn()
    local function refresh()
        tween(knob, 0.12, {Position = on and UDim2.new(1, -12, 0.5, -5) or UDim2.new(0, 2, 0.5, -5), BackgroundColor3 = on and ACCENT or TXT})
        tween(track, 0.12, {BackgroundColor3 = on and Color3.fromRGB(0, 60, 70) or Color3.fromRGB(45, 45, 60)})
    end
    refresh()

    btn.MouseButton1Click:Connect(function()
        on = not on
        setFn(on)
        refresh()
    end)
end

local function addSlider(parent, name, min, max, getFn, setFn, fmt)
    fmt = fmt or function(v) return string.format("%.2f", v) end
    local frame = new("Frame", {
        Size = UDim2.new(1, 0, 0, 42),
        BackgroundColor3 = BG2,
        LayoutOrder = nextOrder(),
    }, parent)
    Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 6)

    new("TextLabel", {
        Size = UDim2.new(1, -70, 0, 18),
        Position = UDim2.new(0, 12, 0, 4),
        BackgroundTransparency = 1,
        Text = name,
        TextColor3 = TXT,
        Font = Enum.Font.Gotham,
        TextSize = 12,
        TextXAlignment = Enum.TextXAlignment.Left,
    }, frame)

    local val = new("TextLabel", {
        Size = UDim2.new(0, 60, 0, 18),
        Position = UDim2.new(1, -70, 0, 4),
        BackgroundTransparency = 1,
        Text = fmt(getFn()),
        TextColor3 = ACCENT,
        Font = Enum.Font.GothamBold,
        TextSize = 12,
        TextXAlignment = Enum.TextXAlignment.Right,
    }, frame)

    local bar = new("Frame", {
        Size = UDim2.new(1, -24, 0, 5),
        Position = UDim2.new(0, 12, 1, -14),
        BackgroundColor3 = Color3.fromRGB(45, 45, 60),
    }, frame)
    Instance.new("UICorner", bar).CornerRadius = UDim.new(1, 0)

    local fill = new("Frame", {
        Size = UDim2.new((getFn() - min) / (max - min), 0, 1, 0),
        BackgroundColor3 = ACCENT,
        BorderSizePixel = 0,
    }, bar)
    Instance.new("UICorner", fill).CornerRadius = UDim.new(1, 0)

    local knob = new("Frame", {
        Size = UDim2.new(0, 10, 0, 10),
        Position = UDim2.new((getFn() - min) / (max - min), -5, 0.5, -5),
        BackgroundColor3 = TXT,
        BorderSizePixel = 0,
        ZIndex = 2,
    }, bar)
    Instance.new("UICorner", knob).CornerRadius = UDim.new(1, 0)

    local dragging = false
    local function update(x)
        local rel = math.clamp((x - bar.AbsolutePosition.X) / bar.AbsoluteSize.X, 0, 1)
        local v = min + (max - min) * rel
        fill.Size = UDim2.new(rel, 0, 1, 0)
        knob.Position = UDim2.new(rel, -5, 0.5, -5)
        val.Text = fmt(v)
        setFn(v)
    end

    bar.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            update(input.Position.X)
        end
    end)
    UserInputService.InputChanged:Connect(function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            update(input.Position.X)
        end
    end)
    UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = false
        end
    end)
end

local function keyName(input)
    if typeof(input) == "EnumItem" then return input.Name end
    return tostring(input)
end

local function addKeybind(parent, name, getFn, setFn)
    local btn = new("TextButton", {
        Size = UDim2.new(1, 0, 0, 32),
        BackgroundColor3 = BG2,
        Text = "",
        AutoButtonColor = false,
        LayoutOrder = nextOrder(),
    }, parent)
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 6)

    new("TextLabel", {
        Size = UDim2.new(1, -96, 1, 0),
        Position = UDim2.new(0, 12, 0, 0),
        BackgroundTransparency = 1,
        Text = name,
        TextColor3 = TXT,
        Font = Enum.Font.Gotham,
        TextSize = 12,
        TextXAlignment = Enum.TextXAlignment.Left,
    }, btn)

    local keyLbl = new("TextButton", {
        Size = UDim2.new(0, 80, 0, 20),
        Position = UDim2.new(1, -90, 0.5, -10),
        BackgroundColor3 = BG3,
        Text = keyName(getFn()),
        TextColor3 = ACCENT,
        Font = Enum.Font.GothamBold,
        TextSize = 10,
        AutoButtonColor = false,
    }, btn)
    Instance.new("UICorner", keyLbl).CornerRadius = UDim.new(0, 4)
    new("UIStroke", {Color = ACCENT, Thickness = 1, Transparency = 0.5}, keyLbl)

    local listening = false
    keyLbl.MouseButton1Click:Connect(function()
        if listening then return end
        listening = true
        keyLbl.Text = "..."
        keyLbl.TextColor3 = Color3.fromRGB(255, 200, 100)
    end)

    table.insert(connections, UserInputService.InputBegan:Connect(function(input)
        if not listening then return end
        if input.UserInputType == Enum.UserInputType.Keyboard then
            listening = false
            setFn(input.KeyCode)
            keyLbl.Text = input.KeyCode.Name
            keyLbl.TextColor3 = ACCENT
        elseif input.UserInputType == Enum.UserInputType.MouseButton2 or input.UserInputType == Enum.UserInputType.MouseButton3 then
            listening = false
            setFn(input.UserInputType)
            keyLbl.Text = input.UserInputType.Name
            keyLbl.TextColor3 = ACCENT
        end
    end))
end

local function addColor(parent, name, getFn, setFn)
    local box = new("Frame", {
        Size = UDim2.new(1, 0, 0, 86),
        BackgroundColor3 = BG2,
        LayoutOrder = nextOrder(),
    }, parent)
    Instance.new("UICorner", box).CornerRadius = UDim.new(0, 6)

    new("TextLabel", {
        Size = UDim2.new(1, -40, 0, 18),
        Position = UDim2.new(0, 12, 0, 4),
        BackgroundTransparency = 1,
        Text = name,
        TextColor3 = TXT,
        Font = Enum.Font.Gotham,
        TextSize = 12,
        TextXAlignment = Enum.TextXAlignment.Left,
    }, box)

    local swatch = new("Frame", {
        Size = UDim2.new(0, 22, 0, 14),
        Position = UDim2.new(1, -34, 0, 6),
        BackgroundColor3 = getFn(),
        BorderSizePixel = 0,
    }, box)
    Instance.new("UICorner", swatch).CornerRadius = UDim.new(0, 3)
    new("UIStroke", {Color = Color3.fromRGB(80, 80, 100), Thickness = 1}, swatch)

    local channels = {"R", "G", "B"}
    for i = 1, 3 do
        local y = 24 + (i - 1) * 19
        local ch = channels[i]

        new("TextLabel", {
            Size = UDim2.new(0, 12, 0, 12),
            Position = UDim2.new(0, 12, 0, y),
            BackgroundTransparency = 1,
            Text = ch,
            TextColor3 = TXT,
            Font = Enum.Font.GothamBold,
            TextSize = 10,
        }, box)

        local bar = new("Frame", {
            Size = UDim2.new(1, -46, 0, 5),
            Position = UDim2.new(0, 30, 0, y + 4),
            BackgroundColor3 = Color3.fromRGB(45, 45, 60),
        }, box)
        Instance.new("UICorner", bar).CornerRadius = UDim.new(1, 0)

        local cur = getFn()
        local v = (ch == "R" and cur.R) or (ch == "G" and cur.G) or cur.B
        local fill = new("Frame", {
            Size = UDim2.new(v, 0, 1, 0),
            BackgroundColor3 = ACCENT,
        }, bar)
        Instance.new("UICorner", fill).CornerRadius = UDim.new(1, 0)

        local dragging = false
        local function update(x)
            local rel = math.clamp((x - bar.AbsolutePosition.X) / bar.AbsoluteSize.X, 0, 1)
            fill.Size = UDim2.new(rel, 0, 1, 0)
            local c = getFn()
            local r = math.floor(c.R * 255 + 0.5)
            local g = math.floor(c.G * 255 + 0.5)
            local b = math.floor(c.B * 255 + 0.5)
            if ch == "R" then r = math.floor(rel * 255 + 0.5) end
            if ch == "G" then g = math.floor(rel * 255 + 0.5) end
            if ch == "B" then b = math.floor(rel * 255 + 0.5) end
            setFn(Color3.fromRGB(r, g, b))
            swatch.BackgroundColor3 = getFn()
        end

        bar.InputBegan:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                dragging = true
                update(input.Position.X)
            end
        end)
        UserInputService.InputChanged:Connect(function(input)
            if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
                update(input.Position.X)
            end
        end)
        UserInputService.InputEnded:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                dragging = false
            end
        end)
    end
end

local tabAim = newTab("Aimbot")
local tabESP = newTab("ESP")
local tabColors = newTab("Colors")
local tabMisc = newTab("Misc")
setActiveTab(tabAim)

addSection(tabAim.scroll, "Aimbot Settings")
addToggle(tabAim.scroll, "Enable Aimbot", function() return Settings.AimEnabled end, function(v) Settings.AimEnabled = v end)
addToggle(tabAim.scroll, "Show FOV Circle", function() return Settings.ShowFOV end, function(v) Settings.ShowFOV = v end)
addToggle(tabAim.scroll, "Wallbang (tembus tembok)", function() return not Settings.AimVisibleOnly end, function(v) Settings.AimVisibleOnly = not v end)
addToggle(tabAim.scroll, "Team Check", function() return Settings.AimTeamCheck end, function(v) Settings.AimTeamCheck = v end)
addKeybind(tabAim.scroll, "Aim Key", function() return Settings.AimKey end, function(v) Settings.AimKey = v end)
addSlider(tabAim.scroll, "FOV Size", 10, 600, function() return Settings.AimFOV end, function(v) Settings.AimFOV = v end, function(v) return tostring(math.floor(v)) end)
addSlider(tabAim.scroll, "Smoothness", 0.05, 1, function() return Settings.AimSmooth end, function(v) Settings.AimSmooth = v end)

addSection(tabESP.scroll, "Player ESP")
addToggle(tabESP.scroll, "Enable ESP", function() return Settings.ESPEnabled end, function(v) Settings.ESPEnabled = v end)
addToggle(tabESP.scroll, "Box", function() return Settings.BoxESP end, function(v) Settings.BoxESP = v end)
addToggle(tabESP.scroll, "Skeleton", function() return Settings.SkeletonESP end, function(v) Settings.SkeletonESP = v end)
addToggle(tabESP.scroll, "Names", function() return Settings.NameESP end, function(v) Settings.NameESP = v end)
addToggle(tabESP.scroll, "Health", function() return Settings.HealthESP end, function(v) Settings.HealthESP = v end)
addSlider(tabESP.scroll, "Max Distance", 100, 5000, function() return Settings.MaxDistance end, function(v) Settings.MaxDistance = v end, function(v) return tostring(math.floor(v)) end)
addSlider(tabESP.scroll, "Camera FOV", 30, 120, function() return Settings.CameraFOV end, function(v) Settings.CameraFOV = v end, function(v) return tostring(math.floor(v)) end)

addSection(tabESP.scroll, "Chams")
addToggle(tabESP.scroll, "Enable Chams", function() return Settings.ChamsEnabled end, function(v) Settings.ChamsEnabled = v end)

addSection(tabColors.scroll, "ESP Colors")
addColor(tabColors.scroll, "Box Color", function() return Settings.BoxColor end, function(c) Settings.BoxColor = c end)
addColor(tabColors.scroll, "Skeleton Color", function() return Settings.SkeletonColor end, function(c) Settings.SkeletonColor = c end)
addColor(tabColors.scroll, "Name Color", function() return Settings.NameColor end, function(c) Settings.NameColor = c end)
addColor(tabColors.scroll, "Health Color", function() return Settings.HealthColor end, function(c) Settings.HealthColor = c end)
addColor(tabColors.scroll, "FOV Color", function() return Settings.FOVColor end, function(c) Settings.FOVColor = c end)
addColor(tabColors.scroll, "Chams Color", function() return Settings.ChamsColor end, function(c) Settings.ChamsColor = c end)

addSection(tabMisc.scroll, "Anti-Ban")
addToggle(tabMisc.scroll, "Enable Anti-Ban Layer", function() return Settings.AntiBanEnabled end, function(v) Settings.AntiBanEnabled = v end)
addSection(tabMisc.scroll, "Info")
new("TextLabel", {
    Size = UDim2.new(1, 0, 0, 60),
    BackgroundTransparency = 1,
    Text = "Anti-Ban: jitter tick, interval adaptif, tag instance random, chams occluded, aim delta clamp.\nMitigasi pola — bukan jaminan bebas ban.",
    TextColor3 = MUTED,
    Font = Enum.Font.Gotham,
    TextSize = 10,
    TextWrapped = true,
    TextXAlignment = Enum.TextXAlignment.Left,
    LayoutOrder = nextOrder(),
}, tabMisc.scroll)

local statusBar = new("Frame", {
    Size = UDim2.new(1, 0, 0, 26),
    Position = UDim2.new(0, 0, 1, -26),
    BackgroundColor3 = Color3.fromRGB(8, 8, 12),
    BorderSizePixel = 0,
}, main)
Instance.new("UICorner", statusBar).CornerRadius = UDim.new(0, 12)

local statusDot = new("Frame", {
    Size = UDim2.new(0, 8, 0, 8),
    Position = UDim2.new(0, 12, 0.5, -4),
    BackgroundColor3 = Color3.fromRGB(0, 255, 120),
    BorderSizePixel = 0,
}, statusBar)
Instance.new("UICorner", statusDot).CornerRadius = UDim.new(1, 0)

local statusLbl = new("TextLabel", {
    Size = UDim2.new(1, -80, 1, 0),
    Position = UDim2.new(0, 26, 0, 0),
    BackgroundTransparency = 1,
    Text = "READY",
    TextColor3 = MUTED,
    Font = Enum.Font.Gotham,
    TextSize = 10,
    TextXAlignment = Enum.TextXAlignment.Left,
}, statusBar)

local function setStatus(text, color)
    statusLbl.Text = text
    if color then statusDot.BackgroundColor3 = color end
end

local fovCircle
if HAS_DRAWING then
    fovCircle = Drawing.new("Circle")
    fovCircle.Thickness = 1
    fovCircle.NumSides = 64
    fovCircle.Filled = false
    fovCircle.Color = Settings.FOVColor
    fovCircle.Visible = false
end

local function newDrawing(class, props)
    if not HAS_DRAWING then return nil end
    local d = Drawing.new(class)
    for k, v in pairs(props) do d[k] = v end
    return d
end

local function getSkeletonPairs(char)
    if char:FindFirstChild("UpperTorso") then
        return {
            {"Head", "UpperTorso"},
            {"UpperTorso", "LeftUpperArm"},
            {"UpperTorso", "RightUpperArm"},
            {"UpperTorso", "LowerTorso"},
            {"LowerTorso", "LeftUpperLeg"},
            {"LowerTorso", "RightUpperLeg"},
        }
    end
    return {
        {"Head", "Torso"},
        {"Torso", "Left Arm"},
        {"Torso", "Right Arm"},
        {"Torso", "Left Leg"},
        {"Torso", "Right Leg"},
    }
end

local function createESP(player)
    if player == LocalPlayer or espObjects[player] then return end
    local char = player.Character
    if not char then return end
    local torso = char:FindFirstChild("Torso") or char:FindFirstChild("UpperTorso") or char:FindFirstChild("HumanoidRootPart")
    if not torso then return end

    local bb = Instance.new("BillboardGui")
    bb.Name = ESP_TAG
    bb.Adornee = torso
    bb.Size = UDim2.new(0, 50, 0, 80)
    bb.AlwaysOnTop = true
    bb.Parent = torso

    local box = Instance.new("Frame")
    box.BackgroundTransparency = 1
    box.BorderSizePixel = 0
    box.Size = UDim2.new(1, 0, 1, 0)
    box.Parent = bb
    local stroke = Instance.new("UIStroke")
    stroke.Color = Settings.BoxColor
    stroke.Thickness = 1
    stroke.Parent = box

    local name = Instance.new("TextLabel")
    name.BackgroundTransparency = 1
    name.Size = UDim2.new(1, 0, 0, 15)
    name.Position = UDim2.new(0, 0, 0, -15)
    name.TextColor3 = Settings.NameColor
    name.Font = Enum.Font.GothamBold
    name.TextSize = 12
    name.TextStrokeTransparency = 0
    name.Parent = bb

    local health = Instance.new("TextLabel")
    health.BackgroundTransparency = 1
    health.Size = UDim2.new(0, 40, 0, 15)
    health.Position = UDim2.new(1, -40, 0.5, 0)
    health.TextColor3 = Settings.HealthColor
    health.Font = Enum.Font.GothamBold
    health.TextSize = 12
    health.TextStrokeTransparency = 0
    health.Parent = bb

    local pairsList = getSkeletonPairs(char)
    local lines = {}
    if HAS_DRAWING then
        for i = 1, #pairsList do
            lines[i] = newDrawing("Line", {Thickness = 1.5, Color = Settings.SkeletonColor, Visible = false})
        end
    end

    espObjects[player] = {
        bb = bb, box = box, stroke = stroke, name = name, health = health,
        skeleton = lines, pairs = pairsList,
    }
end

local function removeESP(player)
    local o = espObjects[player]
    if not o then return end
    pcall(function() o.bb:Destroy() end)
    for _, l in pairs(o.skeleton) do pcall(function() l:Remove() end) end
    espObjects[player] = nil
end

local function updateESP()
    local myChar = LocalPlayer.Character
    local myRoot = myChar and myChar:FindFirstChild("HumanoidRootPart")
    if not myRoot then return end
    local myPos = myRoot.Position

    for player, obj in pairs(espObjects) do
        local char = player.Character
        local torso = char and (char:FindFirstChild("Torso") or char:FindFirstChild("UpperTorso") or char:FindFirstChild("HumanoidRootPart"))
        local hum = char and char:FindFirstChildOfClass("Humanoid")

        if Settings.ESPEnabled and torso and hum and hum.Health > 0 then
            local dist = (myPos - torso.Position).Magnitude
            if dist <= Settings.MaxDistance then
                obj.bb.Enabled = true
                obj.box.Visible = Settings.BoxESP
                obj.stroke.Color = Settings.BoxColor
                obj.name.Visible = Settings.NameESP
                obj.name.Text = player.DisplayName
                obj.name.TextColor3 = Settings.NameColor
                obj.health.Visible = Settings.HealthESP
                obj.health.Text = math.floor(hum.Health / math.max(hum.MaxHealth, 1) * 100) .. "%"
                obj.health.TextColor3 = Settings.HealthColor

                if Settings.SkeletonESP and HAS_DRAWING and dist < 300 then
                    for i, pair in ipairs(obj.pairs) do
                        local a = char:FindFirstChild(pair[1])
                        local b = char:FindFirstChild(pair[2])
                        local line = obj.skeleton[i]
                        if a and b and line then
                            local p1, on1 = Camera:WorldToViewportPoint(a.Position)
                            local p2, on2 = Camera:WorldToViewportPoint(b.Position)
                            if on1 and on2 then
                                line.From = Vector2.new(p1.X, p1.Y)
                                line.To = Vector2.new(p2.X, p2.Y)
                                line.Color = Settings.SkeletonColor
                                line.Visible = true
                            else
                                line.Visible = false
                            end
                        elseif line then
                            line.Visible = false
                        end
                    end
                else
                    for _, l in pairs(obj.skeleton) do l.Visible = false end
                end
            else
                obj.bb.Enabled = false
                for _, l in pairs(obj.skeleton) do l.Visible = false end
            end
        else
            obj.bb.Enabled = false
            for _, l in pairs(obj.skeleton) do l.Visible = false end
        end
    end
end

local aiming = false

local function isSameTeam(player)
    if not Settings.AimTeamCheck then return false end
    local myTeam = LocalPlayer.Team
    return myTeam ~= nil and player.Team == myTeam
end

local function isVisible(part)
    if not Settings.AimVisibleOnly then return true end
    local origin = Camera.CFrame.Position
    local dir = part.Position - origin
    local ray = Ray.new(origin, dir)
    local hit = workspace:FindPartOnRayWithIgnoreList(ray, {LocalPlayer.Character, part.Parent})
    return hit == nil
end

local function isValidTarget(part)
    if not part or not part.Parent then return false end
    local hum = part.Parent:FindFirstChildOfClass("Humanoid")
    if not hum or hum.Health <= 0 then return false end
    local plr = Players:GetPlayerFromCharacter(part.Parent)
    if plr and (plr == LocalPlayer or isSameTeam(plr)) then return false end
    local myChar = LocalPlayer.Character
    local myRoot = myChar and myChar:FindFirstChild("HumanoidRootPart")
    if not myRoot then return false end
    if (myRoot.Position - part.Position).Magnitude > Settings.MaxDistance then return false end
    return isVisible(part)
end

local function getClosest()
    local closest, shortest = nil, Settings.AimFOV
    local myChar = LocalPlayer.Character
    local myRoot = myChar and myChar:FindFirstChild("HumanoidRootPart")
    if not myRoot then return nil end

    for _, player in ipairs(Players:GetPlayers()) do
        if player ~= LocalPlayer and not isSameTeam(player) and player.Character then
            local char = player.Character
            local hum = char:FindFirstChildOfClass("Humanoid")
            local part = char:FindFirstChild(Settings.AimPart) or char:FindFirstChild("Head")
            if part and hum and hum.Health > 0 then
                local pos, onScreen = Camera:WorldToViewportPoint(part.Position)
                if onScreen and pos.Z > 0 then
                    local d2 = (Vector2.new(mouse.X, mouse.Y) - Vector2.new(pos.X, pos.Y)).Magnitude
                    local d3 = (myRoot.Position - part.Position).Magnitude
                    if d2 < shortest and d3 <= Settings.MaxDistance and isVisible(part) then
                        shortest = d2
                        closest = part
                    end
                end
            end
        end
    end
    return closest
end

local function snapTo(target)
    local camPos = Camera.CFrame.Position
    local look = CFrame.lookAt(camPos, target.Position)
    local baseAlpha = math.clamp(Settings.AimSmooth, 0.05, 1)
    local alpha
    if Settings.AntiBanEnabled then
        alpha = math.clamp(baseAlpha * 0.35, 0.08, 0.45)
        local cur = Camera.CFrame.LookVector
        local tgt = look.LookVector
        local ang = math.acos(math.clamp(cur:Dot(tgt), -1, 1))
        if ang > math.rad(25) then
            alpha = alpha * (math.rad(25) / ang)
        end
    else
        alpha = baseAlpha
    end
    Camera.CFrame = Camera.CFrame:Lerp(look, alpha)
end

local function updateAimbot()
    if not Settings.AimEnabled or not aiming then return end
    if lockedTarget and isValidTarget(lockedTarget) then
        snapTo(lockedTarget)
        return
    end
    lockedTarget = getClosest()
    if lockedTarget then snapTo(lockedTarget) end
end

local menuOpen = false
local function toggleMenu()
    menuOpen = not menuOpen
    main.Visible = menuOpen
    if menuOpen then
        main.Size = UDim2.new(0, 520, 0, 360)
        tween(main, 0.18, {Size = UDim2.new(0, 560, 0, 400)})
    end
end

closeBtn.MouseButton1Click:Connect(toggleMenu)

table.insert(connections, UserInputService.InputBegan:Connect(function(input, gpe)
    if gpe then return end
    if input.KeyCode == Enum.KeyCode.Insert then toggleMenu() end
    if input.KeyCode == Settings.AimKey or input.UserInputType == Settings.AimKey then
        aiming = true
        setStatus("AIM LOCK", Color3.fromRGB(255, 80, 120))
    end
end))
table.insert(connections, UserInputService.InputEnded:Connect(function(input)
    if input.KeyCode == Settings.AimKey or input.UserInputType == Settings.AimKey then
        aiming = false
        lockedTarget = nil
        setStatus("READY", Color3.fromRGB(0, 255, 120))
    end
end))

for _, p in ipairs(Players:GetPlayers()) do createESP(p) end
table.insert(connections, Players.PlayerAdded:Connect(createESP))
table.insert(connections, Players.PlayerRemoving:Connect(removeESP))

local function updateChams()
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LocalPlayer and p.Character then
            local hl = p.Character:FindFirstChild(CHAMS_TAG)
            if Settings.ChamsEnabled then
                if not hl then
                    hl = Instance.new("Highlight")
                    hl.Name = CHAMS_TAG
                    hl.Adornee = p.Character
                    hl.Parent = p.Character
                end
                hl.FillColor = Settings.ChamsColor
                hl.OutlineColor = Settings.ChamsColor
                hl.FillTransparency = Settings.AntiBanEnabled and 0.7 or 0.5
                hl.DepthMode = Settings.AntiBanEnabled and Enum.HighlightDepthMode.Occluded or Enum.HighlightDepthMode.AlwaysOnTop
            elseif hl then
                hl:Destroy()
            end
        end
    end
end

table.insert(connections, RunService.RenderStepped:Connect(function()
    local fovInterval = Settings.AntiBanEnabled and AntiBan.camFovTick or 0
    local runFov, tFov = shouldRun(lastFov, fovInterval)
    if runFov then
        lastFov = tFov
        if math.abs(Camera.FieldOfView - Settings.CameraFOV) > 0.1 then
            Camera.FieldOfView = Settings.CameraFOV
        end
    end

    if fovCircle then
        fovCircle.Position = Vector2.new(Camera.ViewportSize.X / 2, Camera.ViewportSize.Y / 2)
        fovCircle.Radius = Settings.AimFOV
        fovCircle.Color = Settings.FOVColor
        fovCircle.Visible = Settings.ShowFOV and Settings.AimEnabled
    end

    local aimInterval = Settings.AntiBanEnabled and jitter(AntiBan.aimTickMin, AntiBan.aimTickMax) or 0
    local runAim, tAim = shouldRun(lastAim, aimInterval)
    if runAim then
        lastAim = tAim
        updateAimbot()
    end

    local espInterval = Settings.AntiBanEnabled and AntiBan.espTick or 0
    local runEsp, tEsp = shouldRun(lastESP, espInterval)
    if runEsp then
        lastESP = tEsp
        updateESP()
    end
end))

table.insert(connections, RunService.Heartbeat:Connect(function()
    local chamsInterval = Settings.AntiBanEnabled and AntiBan.chamsTick or 0
    local runChams, tChams = shouldRun(lastChams, chamsInterval)
    if runChams then
        lastChams = tChams
        updateChams()
    end

    local recreateInterval = Settings.AntiBanEnabled and jitter(AntiBan.recreateMin, AntiBan.recreateMax) or 0
    local runRec, tRec = shouldRun(lastRecreate, recreateInterval)
    if runRec then
        lastRecreate = tRec
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= LocalPlayer and p.Character then
                local torso = p.Character:FindFirstChild("Torso") or p.Character:FindFirstChild("UpperTorso") or p.Character:FindFirstChild("HumanoidRootPart")
                if torso and not torso:FindFirstChild(ESP_TAG) then
                    removeESP(p)
                    createESP(p)
                end
            end
        end
    end
end))

_G.DZ_UNLOAD = function()
    task.wait(math.random(0, 0.3))
    for _, c in ipairs(connections) do pcall(function() c:Disconnect() end) end
    for player in pairs(espObjects) do removeESP(player) end
    for _, p in ipairs(Players:GetPlayers()) do
        if p.Character then
            local hl = p.Character:FindFirstChild(CHAMS_TAG)
            if hl then hl:Destroy() end
        end
    end
    Camera.FieldOfView = ORIGINAL_FOV
    if fovCircle then pcall(function() fovCircle:Remove() end) end
    pcall(function() menuGui:Destroy() end)
    _G.DZ_UNLOAD = nil
end