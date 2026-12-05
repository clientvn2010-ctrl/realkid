--==============================================================================
-- Trần Hải Phong - Blox Fruits Complete Edition (main.lua)
-- Clean, standalone, modular Luau hub built with zero external opaque blobs.
-- Load via: loadstring(game:HttpGet("<RAW_GITHUB_URL>/main.lua"))()
--==============================================================================

if not game:IsLoaded() then
    pcall(function()
        game.Loaded:Wait()
    end)
end

local RealKid = {
    Name = "Trần Hải Phong",
    Version = "v2.0",
    Folder = "RealKidHub",
    RunId = os.clock(),
    Connections = {},
    Loops = {},
    Services = {},
    Config = {},
    Runtime = {},
    UI = {},
    World = {},
    Nav = {},
    Combat = {},
    Quest = {},
    Farm = {},
    Modules = {},
}

-- Compatibility shims for executors or Lua 5.1 sandboxes missing Luau globals
do
    if type(table.clone) ~= "function" then
        table.clone = function(t)
            local out = {}
            for k, v in pairs(t) do
                out[k] = v
            end
            return out
        end
    end
    if type(table.clear) ~= "function" then
        table.clear = function(t)
            for k in pairs(t) do
                t[k] = nil
            end
        end
    end
    if type(table.find) ~= "function" then
        table.find = function(t, val, init)
            for idx = init or 1, #t do
                if t[idx] == val then
                    return idx
                end
            end
            return nil
        end
    end
    if type(math.clamp) ~= "function" then
        math.clamp = function(x, lo, hi)
            if x < lo then return lo end
            if x > hi then return hi end
            return x
        end
    end
    if type(task) ~= "table" then
        _G.task = {
            wait = wait,
            spawn = function(fn, ...)
                local args = { ... }
                return coroutine.wrap(function()
                    fn(unpack(args))
                end)()
            end,
            defer = function(fn, ...)
                local args = { ... }
                return coroutine.wrap(function()
                    fn(unpack(args))
                end)()
            end,
            delay = function(sec, fn, ...)
                local args = { ... }
                coroutine.wrap(function()
                    wait(sec)
                    fn(unpack(args))
                end)()
            end,
        }
    end
end

do
    local genv = (type(getgenv) == "function" and getgenv()) or _G
    RealKid.Genv = genv

    -- Clean up previous execution in the same session so re-execute works cleanly
    if type(genv.__REALKID_CLEANUP) == "function" then
        pcall(genv.__REALKID_CLEANUP)
    end
    genv.__REALKID_RUN_ID = RealKid.RunId

    local function getService(name)
        if not RealKid.Services[name] then
            RealKid.Services[name] = game:GetService(name)
        end
        return RealKid.Services[name]
    end

    RealKid.GetService = getService
    local Players = getService("Players")
    local ReplicatedStorage = getService("ReplicatedStorage")
    local TweenService = getService("TweenService")
    local RunService = getService("RunService")
    local UserInputService = getService("UserInputService")
    local HttpService = getService("HttpService")
    local TeleportService = getService("TeleportService")
    local CollectionService = getService("CollectionService")
    local VirtualUser = getService("VirtualUser")
    local VirtualInputManager = getService("VirtualInputManager")
    local Lighting = getService("Lighting")
    local CoreGui = getService("CoreGui")

    local LocalPlayer = Players.LocalPlayer
    while not LocalPlayer do
        task.wait(0.1)
        LocalPlayer = Players.LocalPlayer
    end
    RealKid.Player = LocalPlayer

    function RealKid.TrackConnection(conn)
        if conn then
            table.insert(RealKid.Connections, conn)
        end
        return conn
    end

    function RealKid.IsAliveRun()
        return genv.__REALKID_RUN_ID == RealKid.RunId
    end

    function RealKid.SpawnLoop(name, interval, fn)
        if RealKid.Loops[name] then
            return
        end
        RealKid.Loops[name] = true
        task.spawn(function()
            while RealKid.IsAliveRun() and RealKid.Loops[name] do
                local ok, err = pcall(fn)
                if not ok and err then
                    warn("[RealKid Hub] Loop '" .. tostring(name) .. "' error: " .. tostring(err))
                end
                task.wait(interval or 0.1)
            end
        end)
    end

    function RealKid.GetHttpRequest()
        local candidates = {
            syn and syn.request,
            http and http.request,
            http_request,
            request,
            fluxus and fluxus.request,
        }
        for _, fn in ipairs(candidates) do
            if type(fn) == "function" then
                return fn
            end
        end
        return nil
    end

    function RealKid.GetGuiParent()
        if type(gethui) == "function" then
            local ok, hui = pcall(gethui)
            if ok and typeof(hui) == "Instance" then
                return hui
            end
        end
        local okCore, _ = pcall(function()
            return CoreGui.Name
        end)
        if okCore then
            return CoreGui
        end
        return LocalPlayer:WaitForChild("PlayerGui")
    end

    -- Anti-AFK
    RealKid.TrackConnection(LocalPlayer.Idled:Connect(function()
        pcall(function()
            VirtualUser:CaptureController()
            VirtualUser:ClickButton2(Vector2.new(0, 0), workspace.CurrentCamera and workspace.CurrentCamera.CFrame or CFrame.new())
        end)
    end))

    -- Sea / Place detection (supports standard & sub-place IDs)
    local PlaceId = game.PlaceId
    local Sea1Ids = { [2753915549] = true, [85211729168715] = true }
    local Sea2Ids = { [4442272183] = true, [79091703265657] = true }
    local Sea3Ids = { [7449423635] = true, [100117331123089] = true }

    local World = RealKid.World
    World.Sea1Ids = Sea1Ids
    World.Sea2Ids = Sea2Ids
    World.Sea3Ids = Sea3Ids
    World.IsSea1 = Sea1Ids[PlaceId] == true
    World.IsSea2 = Sea2Ids[PlaceId] == true
    World.IsSea3 = Sea3Ids[PlaceId] == true
    World.IsDungeonPlace = (PlaceId == 122478697296975)

    -- Fallback sea check via Realm module if PlaceId is a private/sub-place
    pcall(function()
        local realmMod = ReplicatedStorage:FindFirstChild("Util") and ReplicatedStorage.Util:FindFirstChild("Realm")
        if realmMod then
            local Realm = require(realmMod)
            if type(Realm.safeGetCurrentSeaAsync) == "function" then
                local sea = Realm.safeGetCurrentSeaAsync()
                if sea == "Sea1" then World.IsSea1 = true
                elseif sea == "Sea2" then World.IsSea2 = true
                elseif sea == "Sea3" then World.IsSea3 = true end
            end
        end
    end)

    genv.CheckPlaceId = World.IsSea3 and PlaceId or 7449423635
    genv.CheckPlaceId2 = World.IsSea2 and PlaceId or 4442272183
    genv.CheckPlaceId3 = World.IsSea1 and PlaceId or 2753915549

    --==========================================================================
    -- Config & Persistence
    --==========================================================================
    local Config = RealKid.Config
    local saveFile = RealKid.Folder .. "/" .. LocalPlayer.Name .. "-BloxFruit.json"
    local Settings = {}

    local function ensureFolder()
        if type(isfolder) == "function" and type(makefolder) == "function" then
            if not isfolder(RealKid.Folder) then
                pcall(makefolder, RealKid.Folder)
            end
        end
    end

    function Config.Load()
        ensureFolder()
        if type(readfile) == "function" then
            local ok, data = pcall(function()
                return HttpService:JSONDecode(readfile(saveFile))
            end)
            if ok and type(data) == "table" then
                Settings = data
            end
        end
        if type(genv.Config) == "table" then
            for k, v in pairs(genv.Config) do
                if type(v) == "table" and type(Settings[k]) == "table" then
                    for sk, sv in pairs(v) do
                        Settings[k][sk] = sv
                    end
                else
                    Settings[k] = v
                end
            end
        end
        RealKid.Settings = Settings
        genv.Settings = Settings
        return Settings
    end

    function Config.Save(key, value, subValue)
        if subValue ~= nil then
            if type(Settings[key]) ~= "table" then
                Settings[key] = {}
            end
            Settings[key][value] = subValue
        elseif key ~= nil then
            Settings[key] = value
        end
        if type(writefile) == "function" then
            ensureFolder()
            pcall(function()
                writefile(saveFile, HttpService:JSONEncode(Settings))
            end)
        end
    end

    function Config.Reset()
        for k in pairs(Settings) do
            Settings[k] = nil
        end
        if type(writefile) == "function" then
            ensureFolder()
            pcall(function()
                writefile(saveFile, "{}")
            end)
        end
    end

    function Config.Get(key, defaultVal)
        local v = Settings[key]
        if v == nil then
            return defaultVal
        end
        return v
    end

    function Config.PrepareMultiSelectList(baseTable, savedTable, defaultTrue)
        local out = {}
        for k in pairs(baseTable) do
            if type(savedTable) == "table" and savedTable[k] ~= nil then
                out[k] = savedTable[k]
            elseif type(savedTable) ~= "table" and savedTable ~= nil then
                out[k] = savedTable
            else
                out[k] = defaultTrue and true or false
            end
        end
        return out
    end

    function Config.EnsureAllTrueDefaults(settingKey, list)
        if type(Settings[settingKey]) ~= "table" then
            Settings[settingKey] = {}
        end
        local changed = false
        for _, item in ipairs(list) do
            if Settings[settingKey][item] == nil then
                Settings[settingKey][item] = true
                changed = true
            end
        end
        if changed then
            Config.Save()
        end
    end

    Config.Load()
    genv.SaveSettings = Config.Save
    genv.notsave = genv.notsave or {}
    RealKid.TempFlags = genv.notsave

    -- Global cleanup handler
    genv.__REALKID_CLEANUP = function()
        genv.__REALKID_RUN_ID = -1
        for k in pairs(RealKid.Loops) do
            RealKid.Loops[k] = false
        end
        for _, conn in ipairs(RealKid.Connections) do
            pcall(function()
                conn:Disconnect()
            end)
        end
        table.clear(RealKid.Connections)
        pcall(function()
            local parent = RealKid.GetGuiParent()
            for _, name in ipairs({ "RealKidHubUI", "RealKidLoading", "RealKidFloatToggle", "RealKidStopTween", "RealKidServerBrowser", "RealKidInventoryGui", "RealKidBlackScreen", "RealKidESPFolder" }) do
                local inst = parent:FindFirstChild(name) or CoreGui:FindFirstChild(name)
                if inst then inst:Destroy() end
            end
        end)
    end
end

--==============================================================================
-- SECTION 1: Self-Contained Modern UI Library (RealKid.UI)
-- Supports: CreateMain, CreatePage, CreateSection, CreateToggle, CreateButton,
--           CreateSlider, CreateBox, CreateLabel, CreateDropdown (Single/Multi/Slider),
--           CreateNoti, Search Filter, Responsive UIScale, Drag, Minimize & Toggle Pill
--==============================================================================
do
    local UI = RealKid.UI
    local TweenService = RealKid.GetService("TweenService")
    local UserInputService = RealKid.GetService("UserInputService")
    local Players = RealKid.GetService("Players")
    local LocalPlayer = RealKid.Player

    local Theme = {
        Bg = Color3.fromRGB(10, 11, 15),
        Sidebar = Color3.fromRGB(14, 16, 22),
        Card = Color3.fromRGB(18, 20, 28),
        CardHover = Color3.fromRGB(32, 36, 50),
        Control = Color3.fromRGB(24, 27, 37),
        Border = Color3.fromRGB(38, 43, 58),
        Accent = Color3.fromRGB(245, 175, 45),
        AccentDark = Color3.fromRGB(185, 122, 24),
        Text = Color3.fromRGB(244, 246, 250),
        Muted = Color3.fromRGB(142, 152, 172),
        Success = Color3.fromRGB(52, 211, 153),
        Danger = Color3.fromRGB(239, 68, 68),
    }

    local ICON_URL = "https://raw.githubusercontent.com/clientvn2010-ctrl/realkid/refs/heads/main/icon.jpg"
    local ICON_FILE = RealKid.Folder .. "/cheems_icon.jpg"
    local cachedIconAsset = nil
    local function resolveHubIconAsync(cb)
        if cachedIconAsset then
            cb(cachedIconAsset)
            return
        end
        task.spawn(function()
            local assetId = "rbxassetid://6882679710"
            local getAsset = (RealKid.Genv and (RealKid.Genv.getcustomasset or RealKid.Genv.getsynasset)) or _G.getcustomasset or _G.getsynasset
            local isFileFn = (RealKid.Genv and RealKid.Genv.isfile) or _G.isfile
            if type(getAsset) == "function" and type(writefile) == "function" and type(isFileFn) == "function" then
                pcall(function()
                    if type(isfolder) == "function" and type(makefolder) == "function" and not isfolder(RealKid.Folder) then
                        makefolder(RealKid.Folder)
                    end
                    if not isFileFn(ICON_FILE) then
                        local bytes = game:HttpGet(ICON_URL)
                        if type(bytes) == "string" and #bytes > 100 then
                            writefile(ICON_FILE, bytes)
                        end
                    end
                    if isFileFn(ICON_FILE) then
                        local custom = getAsset(ICON_FILE)
                        if custom and custom ~= "" then
                            assetId = custom
                        end
                    end
                end)
            end
            cachedIconAsset = assetId
            cb(assetId)
        end)
    end

    local function create(className, props, parent)
        local inst = Instance.new(className)
        if props then
            for k, v in pairs(props) do
                inst[k] = v
            end
        end
        if parent then
            inst.Parent = parent
        end
        return inst
    end

    local function tweenObj(obj, duration, props)
        local tw = TweenService:Create(obj, TweenInfo.new(duration or 0.16, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), props)
        tw:Play()
        return tw
    end

    local function bindAutoCanvas(scroll, layout, extraPad)
        if not scroll or not layout then return end
        local pad = extraPad or 8
        local function refresh()
            scroll.CanvasSize = UDim2.new(0, 0, 0, layout.AbsoluteContentSize.Y + pad)
        end
        RealKid.TrackConnection(layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(refresh))
        task.defer(refresh)
    end

    local function makeDraggable(handle, target, ignoreButtons)
        local dragging = false
        local dragStart, startPos, dragInput
        RealKid.TrackConnection(handle.InputBegan:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                if ignoreButtons then
                    for _, btn in ipairs(ignoreButtons) do
                        if btn and btn.Visible then
                            local p, s = btn.AbsolutePosition, btn.AbsoluteSize
                            local ix, iy = input.Position.X, input.Position.Y
                            if ix >= p.X and ix <= p.X + s.X and iy >= p.Y and iy <= p.Y + s.Y then
                                return
                            end
                        end
                    end
                end
                dragging = true
                dragStart = input.Position
                startPos = target.Position
                dragInput = input
            end
        end))
        RealKid.TrackConnection(UserInputService.InputChanged:Connect(function(input)
            if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input == dragInput) then
                local delta = input.Position - dragStart
                target.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
            end
        end))
        RealKid.TrackConnection(UserInputService.InputEnded:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 or input == dragInput then
                dragging = false
            end
        end))
    end

    UI.Options = {}
    RealKid.Genv.Options = UI.Options

    -- Loading Pill Progress
    function UI.ShowLoadingPill()
        local parent = RealKid.GetGuiParent()
        local old = parent:FindFirstChild("RealKidLoading")
        if old then old:Destroy() end

        local gui = create("ScreenGui", {
            Name = "RealKidLoading",
            IgnoreGuiInset = true,
            ResetOnSpawn = false,
            DisplayOrder = 1000,
            AutoLocalize = false,
        }, parent)

        local pill = create("Frame", {
            AnchorPoint = Vector2.new(0.5, 0),
            Position = UDim2.new(0.5, 0, 0, 16),
            Size = UDim2.new(0, 290, 0, 32),
            BackgroundColor3 = Theme.Bg,
            BackgroundTransparency = 0.08,
            BorderSizePixel = 0,
        }, gui)
        create("UICorner", { CornerRadius = UDim.new(1, 0) }, pill)
        create("UIStroke", { Color = Theme.Accent, Transparency = 0.45, Thickness = 1 }, pill)

        local dot = create("Frame", {
            AnchorPoint = Vector2.new(0, 0.5),
            Position = UDim2.new(0, 14, 0.5, 0),
            Size = UDim2.new(0, 8, 0, 8),
            BackgroundColor3 = Theme.Accent,
            BorderSizePixel = 0,
        }, pill)
        create("UICorner", { CornerRadius = UDim.new(1, 0) }, dot)

        local label = create("TextLabel", {
            Position = UDim2.new(0, 30, 0, 0),
            Size = UDim2.new(1, -42, 1, 0),
            BackgroundTransparency = 1,
            Text = "RealKid Hub • Initializing (0%)",
            Font = Enum.Font.GothamSemibold,
            TextSize = 12,
            TextColor3 = Theme.Text,
            TextXAlignment = Enum.TextXAlignment.Left,
        }, pill)

        local barBg = create("Frame", {
            AnchorPoint = Vector2.new(0.5, 1),
            Position = UDim2.new(0.5, 0, 1, -2),
            Size = UDim2.new(0.84, 0, 0, 2),
            BackgroundColor3 = Theme.Border,
            BorderSizePixel = 0,
        }, pill)
        local barFill = create("Frame", {
            Size = UDim2.new(0, 0, 1, 0),
            BackgroundColor3 = Theme.Accent,
            BorderSizePixel = 0,
        }, barBg)

        return {
            SetProgress = function(pct, msg)
                local clamped = math.clamp(pct or 0, 0, 100)
                if label and label.Parent then
                    label.Text = string.format("RealKid Hub • %s (%d%%)", tostring(msg or "Loading"), clamped)
                    tweenObj(barFill, 0.2, { Size = UDim2.new(clamped / 100, 0, 1, 0) })
                end
            end,
            Close = function()
                if gui and gui.Parent then
                    tweenObj(pill, 0.25, { Position = UDim2.new(0.5, 0, 0, -48), BackgroundTransparency = 1 })
                    task.delay(0.28, function()
                        if gui and gui.Parent then gui:Destroy() end
                    end)
                end
            end,
        }
    end

    -- Notification Stack
    local notiGui, notiHolder
    local function ensureNotiHolder()
        if notiHolder and notiHolder.Parent then
            return notiHolder
        end
        local parent = RealKid.GetGuiParent()
        notiGui = create("ScreenGui", {
            Name = "RealKidNotifications",
            IgnoreGuiInset = true,
            ResetOnSpawn = false,
            DisplayOrder = 1100,
            AutoLocalize = false,
        }, parent)
        notiHolder = create("Frame", {
            AnchorPoint = Vector2.new(1, 1),
            Position = UDim2.new(1, -18, 1, -18),
            Size = UDim2.new(0, 300, 1, -36),
            BackgroundTransparency = 1,
        }, notiGui)
        create("UIListLayout", {
            VerticalAlignment = Enum.VerticalAlignment.Bottom,
            HorizontalAlignment = Enum.HorizontalAlignment.Right,
            Padding = UDim.new(0, 8),
            SortOrder = Enum.SortOrder.LayoutOrder,
        }, notiHolder)
        return notiHolder
    end

    function UI.CreateNoti(cfg)
        cfg = cfg or {}
        local holder = ensureNotiHolder()
        local card = create("Frame", {
            Size = UDim2.new(1, 0, 0, 62),
            BackgroundColor3 = Theme.Bg,
            BackgroundTransparency = 0.05,
            BorderSizePixel = 0,
            ClipsDescendants = true,
        }, holder)
        create("UICorner", { CornerRadius = UDim.new(0, 10) }, card)
        create("UIStroke", { Color = Theme.Accent, Transparency = 0.4, Thickness = 1 }, card)
        create("Frame", {
            Size = UDim2.new(0, 3, 1, 0),
            BackgroundColor3 = Theme.Accent,
            BorderSizePixel = 0,
        }, card)
        create("TextLabel", {
            Position = UDim2.new(0, 14, 0, 8),
            Size = UDim2.new(1, -22, 0, 18),
            BackgroundTransparency = 1,
            Text = tostring(cfg.Title or RealKid.Name),
            Font = Enum.Font.GothamBold,
            TextSize = 13,
            TextColor3 = Theme.Accent,
            TextXAlignment = Enum.TextXAlignment.Left,
        }, card)
        create("TextLabel", {
            Position = UDim2.new(0, 14, 0, 26),
            Size = UDim2.new(1, -22, 0, 30),
            BackgroundTransparency = 1,
            Text = tostring(cfg.Desc or ""),
            Font = Enum.Font.Gotham,
            TextSize = 12,
            TextColor3 = Theme.Text,
            TextWrapped = true,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextYAlignment = Enum.TextYAlignment.Top,
        }, card)

        local life = tonumber(cfg.ShowTime) or 4
        task.delay(life, function()
            if card and card.Parent then
                tweenObj(card, 0.25, { Size = UDim2.new(1, 0, 0, 0), BackgroundTransparency = 1 })
                task.delay(0.26, function()
                    if card and card.Parent then card:Destroy() end
                end)
            end
        end)
    end

    function UI.CreateMain(cfg)
        cfg = cfg or {}
        local parent = RealKid.GetGuiParent()
        local old = parent:FindFirstChild("RealKidHubUI")
        if old then old:Destroy() end

        local screen = create("ScreenGui", {
            Name = "RealKidHubUI",
            IgnoreGuiInset = true,
            ResetOnSpawn = false,
            DisplayOrder = 500,
            ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
            AutoLocalize = false,
        }, parent)

        local root = create("Frame", {
            Name = "MainFrame",
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.new(0.5, 0, 0.5, 0),
            Size = UDim2.new(0, 740, 0, 480),
            BackgroundColor3 = Theme.Bg,
            BorderSizePixel = 0,
            ClipsDescendants = true,
            Active = true,
        }, screen)
        create("UICorner", { CornerRadius = UDim.new(0, 12) }, root)
        create("UIStroke", { Color = Theme.Border, Thickness = 1.2 }, root)

        local uiScale = create("UIScale", { Scale = 1 }, root)
        local function updateScale()
            local cam = workspace.CurrentCamera
            local vs = cam and cam.ViewportSize or Vector2.new(1280, 720)
            uiScale.Scale = math.clamp(math.min(vs.X / 800, vs.Y / 530), 0.58, 1.05)
        end
        updateScale()
        if workspace.CurrentCamera then
            RealKid.TrackConnection(workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(updateScale))
        end

        -- Top Header
        local header = create("Frame", {
            Size = UDim2.new(1, 0, 0, 48),
            BackgroundColor3 = Theme.Sidebar,
            BorderSizePixel = 0,
        }, root)
        create("Frame", {
            Position = UDim2.new(0, 0, 1, -1),
            Size = UDim2.new(1, 0, 0, 1),
            BackgroundColor3 = Theme.Border,
            BorderSizePixel = 0,
        }, header)

        local badge = create("Frame", {
            Position = UDim2.new(0, 12, 0.5, -15),
            Size = UDim2.new(0, 30, 0, 30),
            BackgroundColor3 = Color3.fromRGB(255, 255, 255),
            BorderSizePixel = 0,
            ClipsDescendants = true,
        }, header)
        create("UICorner", { CornerRadius = UDim.new(0, 8) }, badge)
        create("UIStroke", { Color = Theme.Accent, Thickness = 1.2, Transparency = 0.2 }, badge)
        local badgeImg = create("ImageLabel", {
            Size = UDim2.new(1, 0, 1, 0),
            BackgroundTransparency = 1,
            Image = "",
            ScaleType = Enum.ScaleType.Crop,
        }, badge)
        local badgeFallback = create("TextLabel", {
            Size = UDim2.new(1, 0, 1, 0),
            BackgroundTransparency = 1,
            Text = "HP",
            Font = Enum.Font.GothamBold,
            TextSize = 12,
            TextColor3 = Theme.Bg,
        }, badge)
        resolveHubIconAsync(function(assetId)
            if badgeImg and badgeImg.Parent then
                badgeImg.Image = assetId
                badgeFallback.Visible = false
            end
        end)

        create("TextLabel", {
            Position = UDim2.new(0, 52, 0, 7),
            Size = UDim2.new(0, 360, 0, 18),
            BackgroundTransparency = 1,
            Text = tostring(cfg.Title or RealKid.Name),
            Font = Enum.Font.GothamBold,
            TextSize = 15,
            TextColor3 = Theme.Text,
            TextXAlignment = Enum.TextXAlignment.Left,
        }, header)
        create("TextLabel", {
            Position = UDim2.new(0, 52, 0, 26),
            Size = UDim2.new(0, 360, 0, 14),
            BackgroundTransparency = 1,
            Text = tostring(cfg.Desc or "BLOX FRUITS"),
            Font = Enum.Font.GothamSemibold,
            TextSize = 10,
            TextColor3 = Theme.Accent,
            TextXAlignment = Enum.TextXAlignment.Left,
        }, header)

        local minBtn = create("TextButton", {
            AnchorPoint = Vector2.new(1, 0.5),
            Position = UDim2.new(1, -46, 0.5, 0),
            Size = UDim2.new(0, 28, 0, 26),
            BackgroundColor3 = Theme.Control,
            BorderSizePixel = 0,
            Text = "—",
            Font = Enum.Font.GothamBold,
            TextSize = 13,
            TextColor3 = Theme.Text,
            AutoButtonColor = false,
        }, header)
        create("UICorner", { CornerRadius = UDim.new(0, 7) }, minBtn)

        local hideBtn = create("TextButton", {
            AnchorPoint = Vector2.new(1, 0.5),
            Position = UDim2.new(1, -12, 0.5, 0),
            Size = UDim2.new(0, 28, 0, 26),
            BackgroundColor3 = Theme.Control,
            BorderSizePixel = 0,
            Text = "×",
            Font = Enum.Font.GothamBold,
            TextSize = 17,
            TextColor3 = Theme.Muted,
            AutoButtonColor = false,
        }, header)
        create("UICorner", { CornerRadius = UDim.new(0, 7) }, hideBtn)

        makeDraggable(header, root, { minBtn, hideBtn })

        -- Sidebar
        local sidebar = create("Frame", {
            Position = UDim2.new(0, 0, 0, 48),
            Size = UDim2.new(0, 174, 1, -48),
            BackgroundColor3 = Theme.Sidebar,
            BorderSizePixel = 0,
        }, root)
        create("Frame", {
            Position = UDim2.new(1, -1, 0, 0),
            Size = UDim2.new(0, 1, 1, 0),
            BackgroundColor3 = Theme.Border,
            BorderSizePixel = 0,
        }, sidebar)

        local tabScroll = create("ScrollingFrame", {
            Position = UDim2.new(0, 8, 0, 10),
            Size = UDim2.new(1, -16, 1, -20),
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            ScrollBarThickness = 2,
            ScrollBarImageColor3 = Theme.Border,
            CanvasSize = UDim2.new(0, 0, 0, 0),
            Active = true,
        }, sidebar)
        local tabLayout = create("UIListLayout", { Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder }, tabScroll)
        bindAutoCanvas(tabScroll, tabLayout, 10)

        -- Content area
        local contentArea = create("Frame", {
            Position = UDim2.new(0, 174, 0, 48),
            Size = UDim2.new(1, -174, 1, -48),
            BackgroundTransparency = 1,
            ClipsDescendants = true,
        }, root)

        -- Floating Toggle Button (always allows reopening if hidden)
        local floatGui = parent:FindFirstChild("RealKidFloatToggle")
        if floatGui then floatGui:Destroy() end
        floatGui = create("ScreenGui", {
            Name = "RealKidFloatToggle",
            IgnoreGuiInset = true,
            ResetOnSpawn = false,
            DisplayOrder = 550,
            AutoLocalize = false,
        }, parent)
        local floatBtn = create("ImageButton", {
            Position = UDim2.new(0, 18, 0.5, -24),
            Size = UDim2.new(0, 48, 0, 48),
            BackgroundColor3 = Color3.fromRGB(255, 255, 255),
            BorderSizePixel = 0,
            Image = "",
            ScaleType = Enum.ScaleType.Crop,
            AutoButtonColor = false,
        }, floatGui)
        create("UICorner", { CornerRadius = UDim.new(0, 14) }, floatBtn)
        create("UIStroke", { Color = Theme.Accent, Thickness = 1.6, Transparency = 0.15 }, floatBtn)
        local floatFallback = create("TextLabel", {
            Size = UDim2.new(1, 0, 1, 0),
            BackgroundTransparency = 1,
            Text = "HP",
            Font = Enum.Font.GothamBold,
            TextSize = 15,
            TextColor3 = Theme.Bg,
        }, floatBtn)
        resolveHubIconAsync(function(assetId)
            if floatBtn and floatBtn.Parent then
                floatBtn.Image = assetId
                floatFallback.Visible = false
            end
        end)
        makeDraggable(floatBtn, floatBtn)

        local uiOpen = true
        local minimized = false
        local function setOpen(state)
            uiOpen = state
            screen.Enabled = state
        end
        floatBtn.Activated:Connect(function()
            setOpen(not uiOpen)
        end)
        hideBtn.Activated:Connect(function()
            setOpen(false)
        end)
        minBtn.Activated:Connect(function()
            minimized = not minimized
            sidebar.Visible = not minimized
            contentArea.Visible = not minimized
            tweenObj(root, 0.18, { Size = minimized and UDim2.new(0, 740, 0, 48) or UDim2.new(0, 740, 0, 480) })
        end)
        RealKid.TrackConnection(UserInputService.InputBegan:Connect(function(input, gp)
            if not gp and (input.KeyCode == Enum.KeyCode.RightControl or input.KeyCode == Enum.KeyCode.Insert) then
                setOpen(not uiOpen)
            end
        end))

        local pages = {}
        local activePage = nil
        local MainObj = {}

        function MainObj.CreatePage(pCfg)
            pCfg = pCfg or {}
            local pageName = tostring(pCfg.Page_Name or "Page")
            local pageTitle = tostring(pCfg.Page_Title or pageName)

            local tabBtn = create("TextButton", {
                Size = UDim2.new(1, 0, 0, 32),
                BackgroundColor3 = Theme.Card,
                BackgroundTransparency = 1,
                BorderSizePixel = 0,
                Text = "  " .. pageName,
                Font = Enum.Font.GothamMedium,
                TextSize = 12,
                TextColor3 = Theme.Muted,
                TextXAlignment = Enum.TextXAlignment.Left,
                AutoButtonColor = false,
                LayoutOrder = #pages + 1,
            }, tabScroll)
            create("UICorner", { CornerRadius = UDim.new(0, 8) }, tabBtn)

            local indicator = create("Frame", {
                AnchorPoint = Vector2.new(0, 0.5),
                Position = UDim2.new(0, 0, 0.5, 0),
                Size = UDim2.new(0, 3, 0, 16),
                BackgroundColor3 = Theme.Accent,
                BorderSizePixel = 0,
                Visible = false,
            }, tabBtn)
            create("UICorner", { CornerRadius = UDim.new(1, 0) }, indicator)

            local pageFrame = create("ScrollingFrame", {
                Size = UDim2.new(1, 0, 1, 0),
                BackgroundTransparency = 1,
                BorderSizePixel = 0,
                ScrollBarThickness = 3,
                ScrollBarImageColor3 = Theme.Border,
                CanvasSize = UDim2.new(0, 0, 0, 0),
                Active = true,
                Visible = false,
            }, contentArea)
            create("UIPadding", {
                PaddingTop = UDim.new(0, 12),
                PaddingBottom = UDim.new(0, 16),
                PaddingLeft = UDim.new(0, 14),
                PaddingRight = UDim.new(0, 14),
            }, pageFrame)
            local pageLayout = create("UIListLayout", { Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder }, pageFrame)
            bindAutoCanvas(pageFrame, pageLayout, 28)

            create("TextLabel", {
                Size = UDim2.new(1, 0, 0, 22),
                BackgroundTransparency = 1,
                Text = pageTitle,
                Font = Enum.Font.GothamBold,
                TextSize = 15,
                TextColor3 = Theme.Text,
                TextXAlignment = Enum.TextXAlignment.Left,
                LayoutOrder = 0,
            }, pageFrame)

            local pageRec = { Btn = tabBtn, Indicator = indicator, Frame = pageFrame }
            table.insert(pages, pageRec)

            local function activate()
                for _, p in ipairs(pages) do
                    local isSel = (p == pageRec)
                    p.Frame.Visible = isSel
                    p.Indicator.Visible = isSel
                    p.Btn.BackgroundTransparency = isSel and 0 or 1
                    p.Btn.TextColor3 = isSel and Theme.Text or Theme.Muted
                    p.Btn.Font = isSel and Enum.Font.GothamSemibold or Enum.Font.GothamMedium
                end
                activePage = pageRec
            end

            tabBtn.Activated:Connect(activate)
            if not activePage then
                activate()
            end

            local sectionCount = 0
            local PageObj = {}

            function PageObj.CreateSection(secTitle)
                sectionCount = sectionCount + 1
                local secCard = create("Frame", {
                    Size = UDim2.new(1, 0, 0, 0),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    BackgroundColor3 = Theme.Card,
                    BorderSizePixel = 0,
                    LayoutOrder = sectionCount,
                }, pageFrame)
                create("UICorner", { CornerRadius = UDim.new(0, 10) }, secCard)
                create("UIStroke", { Color = Theme.Border, Transparency = 0.45, Thickness = 1 }, secCard)
                create("UIPadding", {
                    PaddingTop = UDim.new(0, 10),
                    PaddingBottom = UDim.new(0, 10),
                    PaddingLeft = UDim.new(0, 12),
                    PaddingRight = UDim.new(0, 12),
                }, secCard)
                create("UIListLayout", { Padding = UDim.new(0, 7), SortOrder = Enum.SortOrder.LayoutOrder }, secCard)

                create("TextLabel", {
                    Size = UDim2.new(1, 0, 0, 18),
                    BackgroundTransparency = 1,
                    Text = tostring(secTitle or "Section"),
                    Font = Enum.Font.GothamBold,
                    TextSize = 13,
                    TextColor3 = Theme.Accent,
                    TextXAlignment = Enum.TextXAlignment.Left,
                    LayoutOrder = 0,
                }, secCard)

                local itemOrder = 0
                local function nextOrder()
                    itemOrder = itemOrder + 1
                    return itemOrder
                end

                local SectionObj = {}

                function SectionObj.CreateLabel(lCfg)
                    lCfg = lCfg or {}
                    local lbl = create("TextLabel", {
                        Size = UDim2.new(1, 0, 0, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        BackgroundColor3 = Theme.Control,
                        BackgroundTransparency = 0.55,
                        BorderSizePixel = 0,
                        Text = tostring(lCfg.Title or ""),
                        Font = Enum.Font.Gotham,
                        TextSize = 12,
                        TextColor3 = Theme.Text,
                        TextWrapped = true,
                        TextXAlignment = Enum.TextXAlignment.Left,
                        LayoutOrder = nextOrder(),
                    }, secCard)
                    create("UICorner", { CornerRadius = UDim.new(0, 6) }, lbl)
                    create("UIPadding", {
                        PaddingTop = UDim.new(0, 6),
                        PaddingBottom = UDim.new(0, 6),
                        PaddingLeft = UDim.new(0, 10),
                        PaddingRight = UDim.new(0, 10),
                    }, lbl)
                    return {
                        SetText = function(newText)
                            if lbl and lbl.Parent then
                                lbl.Text = tostring(newText or "")
                            end
                        end,
                    }
                end

                function SectionObj.CreateButton(bCfg, cb)
                    bCfg = bCfg or {}
                    local btn = create("TextButton", {
                        Size = UDim2.new(1, 0, 0, 32),
                        BackgroundColor3 = Theme.Control,
                        BorderSizePixel = 0,
                        Text = "",
                        AutoButtonColor = false,
                        LayoutOrder = nextOrder(),
                    }, secCard)
                    create("UICorner", { CornerRadius = UDim.new(0, 7) }, btn)
                    create("UIStroke", { Color = Theme.Border, Transparency = 0.5, Thickness = 1 }, btn)

                    create("TextLabel", {
                        Position = UDim2.new(0, 10, 0, 0),
                        Size = UDim2.new(1, -40, 1, 0),
                        BackgroundTransparency = 1,
                        Text = tostring(bCfg.Title or "Button"),
                        Font = Enum.Font.GothamSemibold,
                        TextSize = 12,
                        TextColor3 = Theme.Text,
                        TextXAlignment = Enum.TextXAlignment.Left,
                    }, btn)
                    create("TextLabel", {
                        AnchorPoint = Vector2.new(1, 0.5),
                        Position = UDim2.new(1, -10, 0.5, 0),
                        Size = UDim2.new(0, 20, 0, 20),
                        BackgroundTransparency = 1,
                        Text = "›",
                        Font = Enum.Font.GothamBold,
                        TextSize = 16,
                        TextColor3 = Theme.Accent,
                    }, btn)

                    btn.MouseEnter:Connect(function() tweenObj(btn, 0.12, { BackgroundColor3 = Theme.CardHover }) end)
                    btn.MouseLeave:Connect(function() tweenObj(btn, 0.12, { BackgroundColor3 = Theme.Control }) end)
                    btn.Activated:Connect(function()
                        if type(cb) == "function" then
                            task.spawn(cb)
                        end
                    end)
                    return btn
                end

                function SectionObj.CreateToggle(tCfg, cb)
                    tCfg = tCfg or {}
                    local state = tCfg.Default == true
                    local hasDesc = type(tCfg.Desc) == "string" and tCfg.Desc ~= ""
                    local row = create("TextButton", {
                        Size = UDim2.new(1, 0, 0, hasDesc and 48 or 34),
                        BackgroundColor3 = Theme.Control,
                        BorderSizePixel = 0,
                        Text = "",
                        AutoButtonColor = false,
                        LayoutOrder = nextOrder(),
                    }, secCard)
                    create("UICorner", { CornerRadius = UDim.new(0, 7) }, row)

                    create("TextLabel", {
                        Position = UDim2.new(0, 10, 0, hasDesc and 6 or 0),
                        Size = UDim2.new(1, -66, 0, hasDesc and 18 or 34),
                        BackgroundTransparency = 1,
                        Text = tostring(tCfg.Title or "Toggle"),
                        Font = Enum.Font.GothamMedium,
                        TextSize = 12,
                        TextColor3 = Theme.Text,
                        TextXAlignment = Enum.TextXAlignment.Left,
                        TextTruncate = Enum.TextTruncate.AtEnd,
                    }, row)

                    if hasDesc then
                        create("TextLabel", {
                            Position = UDim2.new(0, 10, 0, 24),
                            Size = UDim2.new(1, -66, 0, 18),
                            BackgroundTransparency = 1,
                            Text = tostring(tCfg.Desc),
                            Font = Enum.Font.Gotham,
                            TextSize = 10,
                            TextColor3 = Theme.Muted,
                            TextXAlignment = Enum.TextXAlignment.Left,
                            TextTruncate = Enum.TextTruncate.AtEnd,
                        }, row)
                    end

                    local switch = create("Frame", {
                        AnchorPoint = Vector2.new(1, 0.5),
                        Position = UDim2.new(1, -10, 0.5, 0),
                        Size = UDim2.new(0, 38, 0, 20),
                        BackgroundColor3 = state and Theme.Accent or Theme.Border,
                        BorderSizePixel = 0,
                    }, row)
                    create("UICorner", { CornerRadius = UDim.new(1, 0) }, switch)
                    local knob = create("Frame", {
                        AnchorPoint = Vector2.new(0, 0.5),
                        Position = state and UDim2.new(1, -18, 0.5, 0) or UDim2.new(0, 2, 0.5, 0),
                        Size = UDim2.new(0, 16, 0, 16),
                        BackgroundColor3 = Theme.Text,
                        BorderSizePixel = 0,
                    }, switch)
                    create("UICorner", { CornerRadius = UDim.new(1, 0) }, knob)

                    local function setVisual(val)
                        state = val == true
                        tweenObj(switch, 0.14, { BackgroundColor3 = state and Theme.Accent or Theme.Border })
                        tweenObj(knob, 0.14, { Position = state and UDim2.new(1, -18, 0.5, 0) or UDim2.new(0, 2, 0.5, 0) })
                    end

                    local handle = {
                        SetValue = function(val)
                            setVisual(val)
                            if type(cb) == "function" then
                                task.spawn(cb, state)
                            end
                        end,
                        GetValue = function() return state end,
                    }
                    UI.Options[tostring(tCfg.Title)] = handle

                    row.Activated:Connect(function()
                        setVisual(not state)
                        if type(cb) == "function" then
                            task.spawn(cb, state)
                        end
                    end)
                    return handle
                end

                function SectionObj.CreateBox(xCfg, cb)
                    xCfg = xCfg or {}
                    local boxWrap = create("Frame", {
                        Size = UDim2.new(1, 0, 0, 56),
                        BackgroundColor3 = Theme.Control,
                        BorderSizePixel = 0,
                        LayoutOrder = nextOrder(),
                    }, secCard)
                    create("UICorner", { CornerRadius = UDim.new(0, 7) }, boxWrap)

                    create("TextLabel", {
                        Position = UDim2.new(0, 10, 0, 5),
                        Size = UDim2.new(1, -20, 0, 16),
                        BackgroundTransparency = 1,
                        Text = tostring(xCfg.Title or "Input"),
                        Font = Enum.Font.GothamMedium,
                        TextSize = 11,
                        TextColor3 = Theme.Muted,
                        TextXAlignment = Enum.TextXAlignment.Left,
                    }, boxWrap)

                    local tb = create("TextBox", {
                        Position = UDim2.new(0, 10, 0, 24),
                        Size = UDim2.new(1, -20, 0, 24),
                        BackgroundColor3 = Theme.Bg,
                        BorderSizePixel = 0,
                        Text = xCfg.Default ~= nil and tostring(xCfg.Default) or "",
                        PlaceholderText = tostring(xCfg.Placeholder or "Type here..."),
                        PlaceholderColor3 = Theme.Muted,
                        Font = Enum.Font.Gotham,
                        TextSize = 12,
                        TextColor3 = Theme.Text,
                        ClearTextOnFocus = false,
                    }, boxWrap)
                    create("UICorner", { CornerRadius = UDim.new(0, 6) }, tb)

                    tb.FocusLost:Connect(function()
                        local val = tb.Text
                        if xCfg.Number then
                            val = tonumber(val) or 0
                        end
                        if type(cb) == "function" then
                            task.spawn(cb, val)
                        end
                    end)
                    return tb
                end

                function SectionObj.CreateSlider(sCfg, cb)
                    sCfg = sCfg or {}
                    local minVal = tonumber(sCfg.Min) or 0
                    local maxVal = tonumber(sCfg.Max) or 100
                    local curVal = math.clamp(tonumber(sCfg.Default) or minVal, minVal, maxVal)
                    local precise = sCfg.Precise == true

                    local wrap = create("Frame", {
                        Size = UDim2.new(1, 0, 0, 48),
                        BackgroundColor3 = Theme.Control,
                        BorderSizePixel = 0,
                        LayoutOrder = nextOrder(),
                    }, secCard)
                    create("UICorner", { CornerRadius = UDim.new(0, 7) }, wrap)

                    create("TextLabel", {
                        Position = UDim2.new(0, 10, 0, 6),
                        Size = UDim2.new(1, -76, 0, 16),
                        BackgroundTransparency = 1,
                        Text = tostring(sCfg.Title or "Slider"),
                        Font = Enum.Font.GothamMedium,
                        TextSize = 12,
                        TextColor3 = Theme.Text,
                        TextXAlignment = Enum.TextXAlignment.Left,
                    }, wrap)

                    local valLbl = create("TextLabel", {
                        AnchorPoint = Vector2.new(1, 0),
                        Position = UDim2.new(1, -10, 0, 6),
                        Size = UDim2.new(0, 60, 0, 16),
                        BackgroundTransparency = 1,
                        Text = tostring(curVal),
                        Font = Enum.Font.GothamBold,
                        TextSize = 12,
                        TextColor3 = Theme.Accent,
                        TextXAlignment = Enum.TextXAlignment.Right,
                    }, wrap)

                    local track = create("TextButton", {
                        Position = UDim2.new(0, 10, 0, 30),
                        Size = UDim2.new(1, -20, 0, 8),
                        BackgroundColor3 = Theme.Bg,
                        BorderSizePixel = 0,
                        Text = "",
                        AutoButtonColor = false,
                    }, wrap)
                    create("UICorner", { CornerRadius = UDim.new(1, 0) }, track)

                    local span = math.max(maxVal - minVal, 0.0001)
                    local fill = create("Frame", {
                        Size = UDim2.new((curVal - minVal) / span, 0, 1, 0),
                        BackgroundColor3 = Theme.Accent,
                        BorderSizePixel = 0,
                    }, track)
                    create("UICorner", { CornerRadius = UDim.new(1, 0) }, fill)

                    local function applyInput(px)
                        local rel = math.clamp((px - track.AbsolutePosition.X) / math.max(track.AbsoluteSize.X, 1), 0, 1)
                        local v = minVal + rel * (maxVal - minVal)
                        if precise and (maxVal - minVal) <= 10 then
                            v = math.floor(v * 100 + 0.5) / 100
                        else
                            v = math.floor(v + 0.5)
                        end
                        curVal = math.clamp(v, minVal, maxVal)
                        valLbl.Text = tostring(curVal)
                        fill.Size = UDim2.new((curVal - minVal) / span, 0, 1, 0)
                        if type(cb) == "function" then
                            task.spawn(cb, curVal)
                        end
                    end

                    local dragging = false
                    RealKid.TrackConnection(track.InputBegan:Connect(function(inp)
                        if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
                            dragging = true
                            applyInput(inp.Position.X)
                        end
                    end))
                    RealKid.TrackConnection(UserInputService.InputChanged:Connect(function(inp)
                        if dragging and (inp.UserInputType == Enum.UserInputType.MouseMovement or inp.UserInputType == Enum.UserInputType.Touch) then
                            applyInput(inp.Position.X)
                        end
                    end))
                    RealKid.TrackConnection(UserInputService.InputEnded:Connect(function(inp)
                        if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
                            dragging = false
                        end
                    end))

                    return {
                        SetValue = function(v)
                            curVal = math.clamp(tonumber(v) or minVal, minVal, maxVal)
                            valLbl.Text = tostring(curVal)
                            fill.Size = UDim2.new((curVal - minVal) / span, 0, 1, 0)
                        end,
                        GetValue = function() return curVal end,
                    }
                end

                function SectionObj.CreateDropdown(dCfg, cb)
                    dCfg = dCfg or {}
                    local isMulti = dCfg.Selected == true
                    local isSliderMode = dCfg.Slider == true
                    local listRef = dCfg.List or {}
                    local selectedSingle = dCfg.Default
                    local open = false

                    local container = create("Frame", {
                        Size = UDim2.new(1, 0, 0, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        BackgroundColor3 = Theme.Control,
                        BorderSizePixel = 0,
                        LayoutOrder = nextOrder(),
                    }, secCard)
                    create("UICorner", { CornerRadius = UDim.new(0, 7) }, container)
                    create("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, container)

                    local headerBtn = create("TextButton", {
                        Size = UDim2.new(1, 0, 0, 34),
                        BackgroundTransparency = 1,
                        Text = "",
                        AutoButtonColor = false,
                        LayoutOrder = 0,
                    }, container)

                    local titleLbl = create("TextLabel", {
                        Position = UDim2.new(0, 10, 0, 0),
                        Size = UDim2.new(0.56, -10, 1, 0),
                        BackgroundTransparency = 1,
                        Text = tostring(dCfg.Title or "Dropdown"),
                        Font = Enum.Font.GothamMedium,
                        TextSize = 12,
                        TextColor3 = Theme.Text,
                        TextXAlignment = Enum.TextXAlignment.Left,
                        TextTruncate = Enum.TextTruncate.AtEnd,
                    }, headerBtn)

                    local selLbl = create("TextLabel", {
                        Position = UDim2.new(0.56, 0, 0, 0),
                        Size = UDim2.new(0.44, -28, 1, 0),
                        BackgroundTransparency = 1,
                        Text = "",
                        Font = Enum.Font.Gotham,
                        TextSize = 11,
                        TextColor3 = Theme.Accent,
                        TextXAlignment = Enum.TextXAlignment.Right,
                        TextTruncate = Enum.TextTruncate.AtEnd,
                    }, headerBtn)

                    local arrow = create("TextLabel", {
                        AnchorPoint = Vector2.new(1, 0.5),
                        Position = UDim2.new(1, -10, 0.5, 0),
                        Size = UDim2.new(0, 16, 0, 16),
                        BackgroundTransparency = 1,
                        Text = "▾",
                        Font = Enum.Font.GothamBold,
                        TextSize = 13,
                        TextColor3 = Theme.Muted,
                    }, headerBtn)

                    local dropPanel = create("Frame", {
                        Size = UDim2.new(1, 0, 0, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        BackgroundColor3 = Theme.Bg,
                        BorderSizePixel = 0,
                        Visible = false,
                        LayoutOrder = 1,
                    }, container)
                    create("UICorner", { CornerRadius = UDim.new(0, 7) }, dropPanel)
                    create("UIPadding", { PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6), PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) }, dropPanel)
                    create("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, dropPanel)

                    local searchBox
                    if dCfg.Search and not isSliderMode then
                        searchBox = create("TextBox", {
                            Size = UDim2.new(1, 0, 0, 26),
                            BackgroundColor3 = Theme.Control,
                            BorderSizePixel = 0,
                            Text = "",
                            PlaceholderText = "Search...",
                            PlaceholderColor3 = Theme.Muted,
                            Font = Enum.Font.Gotham,
                            TextSize = 11,
                            TextColor3 = Theme.Text,
                            LayoutOrder = 0,
                        }, dropPanel)
                        create("UICorner", { CornerRadius = UDim.new(0, 6) }, searchBox)
                    end

                    local itemsHolder = create("ScrollingFrame", {
                        Size = UDim2.new(1, 0, 0, 150),
                        BackgroundTransparency = 1,
                        BorderSizePixel = 0,
                        ScrollBarThickness = 2,
                        ScrollBarImageColor3 = Theme.Border,
                        CanvasSize = UDim2.new(0, 0, 0, 0),
                        Active = true,
                        LayoutOrder = 1,
                    }, dropPanel)
                    local itemsLayout = create("UIListLayout", { Padding = UDim.new(0, 3), SortOrder = Enum.SortOrder.LayoutOrder }, itemsHolder)
                    bindAutoCanvas(itemsHolder, itemsLayout, 6)

                    local function updateSummary()
                        if isSliderMode then
                            selLbl.Text = "Sliders"
                        elseif isMulti then
                            local active = 0
                            if type(listRef) == "table" then
                                for _, v in pairs(listRef) do
                                    if v == true then active = active + 1 end
                                end
                            end
                            selLbl.Text = active .. " selected"
                        else
                            selLbl.Text = selectedSingle and tostring(selectedSingle) or "None"
                        end
                    end

                    local function rebuildItems(filterText)
                        for _, child in ipairs(itemsHolder:GetChildren()) do
                            if child:IsA("GuiObject") then child:Destroy() end
                        end
                        local q = string.lower(tostring(filterText or ""))
                        local count = 0

                        if isSliderMode and type(listRef) == "table" then
                            local keys = {}
                            for k in pairs(listRef) do table.insert(keys, tostring(k)) end
                            table.sort(keys)
                            for _, k in ipairs(keys) do
                                local entry = listRef[k]
                                if type(entry) == "table" then
                                    count = count + 1
                                    local minV = tonumber(entry.Min) or 0
                                    local maxV = tonumber(entry.Max) or 5
                                    local curV = math.clamp(tonumber(entry.Default) or 0.5, minV, maxV)
                                    local row = create("Frame", {
                                        Size = UDim2.new(1, 0, 0, 38),
                                        BackgroundColor3 = Theme.Control,
                                        BorderSizePixel = 0,
                                        LayoutOrder = count,
                                    }, itemsHolder)
                                    create("UICorner", { CornerRadius = UDim.new(0, 6) }, row)
                                    local lbl = create("TextLabel", {
                                        Position = UDim2.new(0, 8, 0, 3),
                                        Size = UDim2.new(1, -16, 0, 15),
                                        BackgroundTransparency = 1,
                                        Text = tostring(entry.Title or k) .. ": " .. tostring(curV) .. "s",
                                        Font = Enum.Font.GothamMedium,
                                        TextSize = 11,
                                        TextColor3 = Theme.Text,
                                        TextXAlignment = Enum.TextXAlignment.Left,
                                    }, row)
                                    local bar = create("TextButton", {
                                        Position = UDim2.new(0, 8, 0, 22),
                                        Size = UDim2.new(1, -16, 0, 7),
                                        BackgroundColor3 = Theme.Bg,
                                        BorderSizePixel = 0,
                                        Text = "",
                                        AutoButtonColor = false,
                                    }, row)
                                    create("UICorner", { CornerRadius = UDim.new(1, 0) }, bar)
                                    local sp = math.max(maxV - minV, 0.001)
                                    local fl = create("Frame", {
                                        Size = UDim2.new((curV - minV) / sp, 0, 1, 0),
                                        BackgroundColor3 = Theme.Accent,
                                        BorderSizePixel = 0,
                                    }, bar)
                                    create("UICorner", { CornerRadius = UDim.new(1, 0) }, fl)
                                    local dragging = false
                                    local function setSlide(px)
                                        local rel = math.clamp((px - bar.AbsolutePosition.X) / math.max(bar.AbsoluteSize.X, 1), 0, 1)
                                        local v = math.floor((minV + rel * (maxV - minV)) * 20 + 0.5) / 20
                                        v = math.clamp(v, minV, maxV)
                                        entry.Default = v
                                        lbl.Text = tostring(entry.Title or k) .. ": " .. tostring(v) .. "s"
                                        fl.Size = UDim2.new((v - minV) / sp, 0, 1, 0)
                                        if type(cb) == "function" then
                                            task.spawn(cb, k, entry)
                                        end
                                    end
                                    bar.InputBegan:Connect(function(inp)
                                        if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
                                            dragging = true
                                            setSlide(inp.Position.X)
                                        end
                                    end)
                                    RealKid.TrackConnection(UserInputService.InputChanged:Connect(function(inp)
                                        if dragging and (inp.UserInputType == Enum.UserInputType.MouseMovement or inp.UserInputType == Enum.UserInputType.Touch) then
                                            setSlide(inp.Position.X)
                                        end
                                    end))
                                    RealKid.TrackConnection(UserInputService.InputEnded:Connect(function(inp)
                                        if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
                                            dragging = false
                                        end
                                    end))
                                end
                            end
                        elseif isMulti and type(listRef) == "table" then
                            local keys = {}
                            local isArr = (#listRef > 0)
                            if isArr then
                                local norm = {}
                                for _, v in ipairs(listRef) do
                                    local def = type(dCfg.Default) == "table" and dCfg.Default[v] == true
                                    norm[v] = def
                                end
                                listRef = norm
                            end
                            for k in pairs(listRef) do table.insert(keys, tostring(k)) end
                            table.sort(keys)
                            for _, k in ipairs(keys) do
                                if q == "" or string.find(string.lower(k), q, 1, true) then
                                    count = count + 1
                                    local isSel = listRef[k] == true
                                    local itemBtn = create("TextButton", {
                                        Size = UDim2.new(1, 0, 0, 26),
                                        BackgroundColor3 = isSel and Theme.CardHover or Theme.Control,
                                        BorderSizePixel = 0,
                                        Text = (isSel and "  [✓] " or "  [ ] ") .. k,
                                        Font = Enum.Font.Gotham,
                                        TextSize = 11,
                                        TextColor3 = isSel and Theme.Accent or Theme.Text,
                                        TextXAlignment = Enum.TextXAlignment.Left,
                                        AutoButtonColor = false,
                                        LayoutOrder = count,
                                    }, itemsHolder)
                                    create("UICorner", { CornerRadius = UDim.new(0, 5) }, itemBtn)
                                    itemBtn.Activated:Connect(function()
                                        listRef[k] = not (listRef[k] == true)
                                        local nowSel = listRef[k] == true
                                        itemBtn.Text = (nowSel and "  [✓] " or "  [ ] ") .. k
                                        itemBtn.BackgroundColor3 = nowSel and Theme.CardHover or Theme.Control
                                        itemBtn.TextColor3 = nowSel and Theme.Accent or Theme.Text
                                        updateSummary()
                                        if type(cb) == "function" then
                                            task.spawn(cb, k, nowSel)
                                        end
                                    end)
                                end
                            end
                        else
                            local items = {}
                            if type(listRef) == "table" then
                                for _, v in ipairs(listRef) do
                                    table.insert(items, tostring(v))
                                end
                            end
                            for _, v in ipairs(items) do
                                if q == "" or string.find(string.lower(v), q, 1, true) then
                                    count = count + 1
                                    local isSel = (selectedSingle == v)
                                    local itemBtn = create("TextButton", {
                                        Size = UDim2.new(1, 0, 0, 26),
                                        BackgroundColor3 = isSel and Theme.CardHover or Theme.Control,
                                        BorderSizePixel = 0,
                                        Text = "  " .. v,
                                        Font = isSel and Enum.Font.GothamSemibold or Enum.Font.Gotham,
                                        TextSize = 11,
                                        TextColor3 = isSel and Theme.Accent or Theme.Text,
                                        TextXAlignment = Enum.TextXAlignment.Left,
                                        AutoButtonColor = false,
                                        LayoutOrder = count,
                                    }, itemsHolder)
                                    create("UICorner", { CornerRadius = UDim.new(0, 5) }, itemBtn)
                                    itemBtn.Activated:Connect(function()
                                        selectedSingle = v
                                        updateSummary()
                                        open = false
                                        dropPanel.Visible = false
                                        arrow.Text = "▾"
                                        if type(cb) == "function" then
                                            task.spawn(cb, v)
                                        end
                                    end)
                                end
                            end
                        end

                        itemsHolder.Size = UDim2.new(1, 0, 0, math.clamp(count * (isSliderMode and 41 or 29), 30, 155))
                    end

                    if searchBox then
                        searchBox:GetPropertyChangedSignal("Text"):Connect(function()
                            rebuildItems(searchBox.Text)
                        end)
                    end

                    headerBtn.Activated:Connect(function()
                        open = not open
                        dropPanel.Visible = open
                        arrow.Text = open and "▴" or "▾"
                        if open then
                            rebuildItems(searchBox and searchBox.Text or "")
                        end
                    end)

                    updateSummary()
                    return {
                        Refresh = function(newList, newDefault)
                            if newList then listRef = newList end
                            if newDefault ~= nil then selectedSingle = newDefault end
                            updateSummary()
                            if open then rebuildItems(searchBox and searchBox.Text or "") end
                        end,
                        SetValue = function(v)
                            selectedSingle = v
                            updateSummary()
                        end,
                        GetValue = function() return selectedSingle end,
                    }
                end

                return SectionObj
            end

            return PageObj
        end

        return MainObj
    end
end

--==============================================================================
-- SECTION 2: World Utilities, Hopping & Status (RealKid.World)
--==============================================================================
do
    local World = RealKid.World
    local Config = RealKid.Config
    local Settings = RealKid.Settings
    local ReplicatedStorage = RealKid.GetService("ReplicatedStorage")
    local Players = RealKid.GetService("Players")
    local Lighting = RealKid.GetService("Lighting")
    local HttpService = RealKid.GetService("HttpService")
    local TeleportService = RealKid.GetService("TeleportService")
    local LocalPlayer = RealKid.Player

    local function getCommF()
        local remotes = ReplicatedStorage:FindFirstChild("Remotes")
        return remotes and remotes:FindFirstChild("CommF_")
    end

    local function getCommE()
        local remotes = ReplicatedStorage:FindFirstChild("Remotes")
        return remotes and remotes:FindFirstChild("CommE")
    end

    function World.CommF(...)
        local comm = getCommF()
        if not comm then return nil end
        local args = { ... }
        local ok, a, b, c = pcall(function()
            return comm:InvokeServer(unpack(args))
        end)
        if ok then return a, b, c end
        return nil
    end

    function World.CommE(...)
        local comm = getCommE()
        if not comm then return nil end
        local args = { ... }
        pcall(function()
            comm:FireServer(unpack(args))
        end)
    end

    function World.GetNetRemote(name)
        local modules = ReplicatedStorage:FindFirstChild("Modules")
        local net = modules and modules:FindFirstChild("Net")
        return net and net:FindFirstChild(name)
    end

    function World.GetMap()
        return workspace:FindFirstChild("Map")
    end

    function World.GetBackpack()
        return LocalPlayer and LocalPlayer:FindFirstChild("Backpack")
    end

    function World.GetMainGui()
        local pg = LocalPlayer and LocalPlayer:FindFirstChild("PlayerGui")
        return pg and (pg:FindFirstChild("Main") or pg:FindFirstChild("Main (minimal)"))
    end

    function World.IsMobAlive(mob)
        if not mob or not mob.Parent then return false end
        local hrp = mob:FindFirstChild("HumanoidRootPart")
        local hum = mob:FindFirstChildWhichIsA("Humanoid")
        return hrp ~= nil and hum ~= nil and hum.Health > 0
    end

    function World.DetectItemPlr(itemName)
        local char = LocalPlayer.Character
        if char and char:FindFirstChild(itemName) then return true end
        local bp = LocalPlayer:FindFirstChild("Backpack")
        if bp and bp:FindFirstChild(itemName) then return true end
        return false
    end

    function World.HasAnyRareItem()
        return World.DetectItemPlr("Fist of Darkness")
            or World.DetectItemPlr("God's Chalice")
            or World.DetectItemPlr("Sweet Chalice")
            or World.DetectItemPlr("Hallow Essence")
    end

    local invCache = { data = nil, at = 0 }
    function World.GetInventoryList()
        local now = tick()
        if invCache.data and (now - invCache.at) < 1.0 then
            return invCache.data
        end
        local list = {}
        local ok = pcall(function()
            local itemCtrl = require(ReplicatedStorage:WaitForChild("Controllers"):WaitForChild("ItemController"))
            local itemCfg = require(ReplicatedStorage:WaitForChild("ItemConfig"))
            local keys = require(ReplicatedStorage:WaitForChild("ItemReplicationService")).KEYS
            local items = itemCtrl:GetItems(keys.QUANTITY)
            for _, item in pairs(items) do
                if item.Value and item.Value > 0 then
                    local okMatch, info = pcall(function()
                        return itemCfg.match(item.ItemId):unwrap()
                    end)
                    if okMatch and info and info.Display then
                        local cat = info.Display.Category
                        local name
                        if cat == "Blox Fruit" and info.Index and info.Index.StorageKey then
                            name = info.Index.StorageKey
                        else
                            name = info.Display.Name or (info.Index and info.Index.StorageKey) or ("ItemId_" .. tostring(item.ItemId))
                        end
                        local mastery = itemCtrl:ReadItem(keys.MASTERY, item.ItemId, item.NetworkedUID) or 0
                        table.insert(list, {
                            Name = name,
                            Type = cat,
                            Count = item.Value,
                            Mastery = mastery,
                            ItemId = item.ItemId,
                            UID = item.NetworkedUID,
                        })
                    end
                end
            end
        end)
        if not ok then
            -- Safe Backpack fallback if ItemController API differs
            for _, container in ipairs({ LocalPlayer:FindFirstChild("Backpack"), LocalPlayer.Character }) do
                if container then
                    for _, tool in ipairs(container:GetChildren()) do
                        if tool:IsA("Tool") then
                            table.insert(list, { Name = tool.Name, Type = tool.ToolTip or "Tool", Count = 1, Mastery = 0 })
                        end
                    end
                end
            end
        end
        invCache.data = list
        invCache.at = now
        return list
    end

    function World.CheckItemInventory(itemName)
        if World.DetectItemPlr(itemName) then return true end
        for _, entry in ipairs(World.GetInventoryList()) do
            if entry.Name == itemName then
                return true
            end
        end
        return false
    end

    function World.GetLevel()
        local data = LocalPlayer:FindFirstChild("Data")
        local lvl = data and data:FindFirstChild("Level")
        return lvl and lvl.Value or 1
    end

    function World.GetRace()
        local data = LocalPlayer:FindFirstChild("Data")
        local race = data and data:FindFirstChild("Race")
        return race and race.Value or ""
    end

    function World.DetectNpc(npcName)
        local char = LocalPlayer.Character
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        local best, bestDist = nil, math.huge
        for _, container in ipairs({ workspace:FindFirstChild("NPCs"), ReplicatedStorage:FindFirstChild("NPCs") }) do
            if container then
                for _, npc in ipairs(container:GetChildren()) do
                    if npc.Name == npcName and npc:FindFirstChild("HumanoidRootPart") then
                        if hrp then
                            local d = (hrp.Position - npc.HumanoidRootPart.Position).Magnitude
                            if d < bestDist then
                                bestDist = d
                                best = npc
                            end
                        else
                            return npc, 0
                        end
                    end
                end
            end
        end
        if not best then
            pcall(function()
                local npcMgr = require(ReplicatedStorage:WaitForChild("NPCManager"))
                local found = npcMgr.getNPCsByName(npcName)
                if found and found[1] and found[1]._modelState then
                    best = found[1]._modelState._instance
                end
            end)
        end
        return best, bestDist
    end

    function World.DetectNpcOni()
        local char = LocalPlayer.Character
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        if not hrp then return nil, math.huge end
        local best, bestDist = nil, math.huge
        for _, container in ipairs({ workspace:FindFirstChild("NPCs"), ReplicatedStorage:FindFirstChild("NPCs") }) do
            if container then
                for _, npc in ipairs(container:GetChildren()) do
                    if npc:GetAttribute("NPCLoaded") and npc:GetAttribute("NPCReady") and npc:GetAttribute("DisplayName") == "Celestial Member" and npc:FindFirstChild("HumanoidRootPart") then
                        local d = (hrp.Position - npc.HumanoidRootPart.Position).Magnitude
                        if d < bestDist then
                            bestDist = d
                            best = npc
                        end
                    end
                end
            end
        end
        return best, bestDist
    end

    function World.DetectEliteHunter()
        local targets = { "Deandre", "Urban", "Diablo" }
        local containers = { workspace:FindFirstChild("Enemies"), ReplicatedStorage }
        for _, cont in ipairs(containers) do
            if cont then
                for _, child in ipairs(cont:GetChildren()) do
                    if child:IsA("Model") and table.find(targets, child.Name) and World.IsMobAlive(child) then
                        return child
                    end
                end
            end
        end
        return nil
    end

    function World.MoonTextureId()
        if World.IsSea2 then
            local fsky = Lighting:FindFirstChild("FantasySky")
            return fsky and fsky.MoonTextureId or nil
        end
        local sky = Lighting:FindFirstChild("Sky")
        return sky and sky.MoonTextureId or nil
    end

    function World.CheckMoon()
        local id = World.MoonTextureId()
        if id == "http://www.roblox.com/asset/?id=9709149431" then
            return "Full Moon"
        elseif id == "http://www.roblox.com/asset/?id=9709149052" then
            return "Next Night"
        end
        return "Bad Moon"
    end

    function World.GetMoonCountdownText()
        local ct = Lighting.ClockTime
        local floorCt = tostring(math.floor(ct))
        local moon = World.CheckMoon()
        if moon == "Full Moon" then
            if ct <= 5 then
                return floorCt .. " (Ends in " .. math.floor(5 - ct) .. "m)"
            elseif ct < 12 then
                return floorCt .. " (Fake Moon)"
            elseif ct < 18 then
                return floorCt .. " (Full Moon in " .. math.floor(18 - ct) .. "m)"
            else
                return floorCt .. " (Ends in " .. math.floor(30 - ct) .. "m)"
            end
        elseif moon == "Next Night" then
            if ct < 12 then
                return floorCt .. " (Full Moon in " .. math.floor(18 - ct) .. "m)"
            else
                return floorCt .. " (Full Moon in " .. math.floor(30 - ct) .. "m)"
            end
        end
        return floorCt
    end

    local raceCache = { text = nil, at = 0 }
    function World.ResetRaceStatus()
        raceCache.text = nil
    end

    local function mapUpgradeCode(code, val, frag)
        if code == 0 then return "Ready For Trial"
        elseif code == 1 or code == 3 then return "Required Train More"
        elseif code == 2 or code == 4 or code == 7 then return "Can Buy Gear (" .. tostring(frag or 0) .. " Frag)"
        elseif code == 5 then return "Done Race V4"
        elseif code == 6 then return "Upgrades: " .. tostring((val or 2) - 2) .. "/3, Train More"
        elseif code == 8 then return "Remaining " .. tostring(10 - (val or 0)) .. " training sessions"
        end
        return "Not Unlocked"
    end

    function World.CheckAncientOneStatus()
        if raceCache.text and (tick() - raceCache.at) < 1 then
            return raceCache.text
        end
        local char = LocalPlayer.Character
        local txt = "Not Unlocked"
        if char and char:FindFirstChild("RaceTransformed") then
            local code, val, frag = World.CommF("UpgradeRace", "Check")
            if code ~= nil then
                txt = mapUpgradeCode(code, val, frag)
            end
        end
        raceCache.text = txt
        raceCache.at = tick()
        return txt
    end

    function World.CheckAncientOneDracoStatus()
        local char = LocalPlayer.Character
        if char and char:FindFirstChild("RaceTransformed") then
            local code, val, frag = World.CommF("UpgradeRace", "Check", 2)
            if code ~= nil then
                return mapUpgradeCode(code, val, frag)
            end
        end
        if World.IsSea3 then
            local ok, res = pcall(function()
                return workspace.HydraIslandClient.RemoteFunction:InvokeServer("Interacted")
            end)
            if ok and (res == 1 or res == 2 or res == 3 or res == 4) then
                return "Ready For Trial"
            end
        end
        return "Not Unlocked"
    end

    function World.CheckGoTrain()
        local st = World.CheckAncientOneStatus()
        return string.find(st, "Upgrades", 1, true) ~= nil
            or st == "Required Train More"
            or string.find(st, "training sessions", 1, true) ~= nil
            or string.find(st, "Can Buy Gear", 1, true) ~= nil
    end

    function World.StatusCheckLeviathan()
        if not World.IsSea3 then return "Sea 3 Only" end
        local res = World.CommF("InfoLeviathan", "1")
        if res == -1 then return "On Cooldown"
        elseif res == 5 then return "Ready to Find Leviathan"
        elseif res ~= nil then return "Buy Bribe Spy (" .. tostring(res) .. "/5)"
        end
        return "Unknown"
    end

    function World.GetOldestLocation()
        local wo = workspace:FindFirstChild("_WorldOrigin")
        local locs = wo and wo:FindFirstChild("Locations")
        if not locs then return nil end
        local oldest, bestTime = nil, math.huge
        for _, child in ipairs(locs:GetChildren()) do
            local t = child:GetAttribute("TimeIn")
            if type(t) == "number" and t < bestTime then
                bestTime = t
                oldest = child
            end
        end
        return oldest
    end

    function World.GetTyrantMissingEyes()
        if not World.IsSea3 then return 4 end
        local map = workspace:FindFirstChild("Map")
        local tiki = map and map:FindFirstChild("TikiOutpost")
        local model = tiki and tiki:FindFirstChild("IslandModel")
        if not model then return 4 end
        local missing = 0
        for i = 1, 4 do
            local eye = model:FindFirstChild("Eye" .. i, true)
            if eye and eye.Transparency == 1 then
                missing = missing + 1
            end
        end
        return missing
    end

    function World.CheckIsPlayingRaid()
        local pg = LocalPlayer:FindFirstChild("PlayerGui")
        local mainGui = pg and pg:FindFirstChild("Main")
        local timer = mainGui and mainGui:FindFirstChild("Timer")
        if timer and timer.Visible then
            return true
        end
        local wo = workspace:FindFirstChild("_WorldOrigin")
        local locs = wo and wo:FindFirstChild("Locations")
        if locs then
            for i = 1, 5 do
                if locs:FindFirstChild("Island " .. i) then
                    return true
                end
            end
        end
        return false
    end

    function World.GetServerList()
        local cache = RealKid.Genv.__REALKID_SERVER_LIST
        if cache and (os.clock() - cache.At) < 30 then
            return cache.List
        end
        local browser = ReplicatedStorage:FindFirstChild("__ServerBrowser")
        if not browser then return {} end
        local data = {}
        local completed = 0
        for page = 1, 100 do
            task.delay(page / 60, function()
                local ok, res = pcall(browser.InvokeServer, browser, page)
                if ok and type(res) == "table" then
                    for jobId, info in pairs(res) do
                        data[jobId] = info
                    end
                end
                completed = completed + 1
            end)
        end
        local deadline = os.clock() + 10
        while completed < 100 and os.clock() < deadline do
            task.wait(0.05)
        end
        RealKid.Genv.__REALKID_SERVER_LIST = { At = os.clock(), List = data }
        return data
    end

    function World.HopToRandomServer(maxPlayers)
        maxPlayers = maxPlayers or math.max(Players.MaxPlayers - 2, 1)
        local tried = RealKid.Genv.__REALKID_HOP_TRIED or {}
        RealKid.Genv.__REALKID_HOP_TRIED = tried
        local region = Settings["Hop Server Region"]
        local candidates = {}
        for jobId, info in pairs(World.GetServerList()) do
            if jobId ~= game.JobId and not tried[jobId] and type(info) == "table" and type(info.Count) == "number" and info.Count <= maxPlayers then
                if not region or region == "Any" or string.find(tostring(info.Region), region, 1, true) == 1 then
                    table.insert(candidates, jobId)
                end
            end
        end
        local browser = ReplicatedStorage:FindFirstChild("__ServerBrowser")
        while #candidates > 0 and browser do
            local idx = math.random(1, #candidates)
            local chosen = table.remove(candidates, idx)
            tried[chosen] = true
            if pcall(browser.InvokeServer, browser, "teleport", chosen) then
                return true
            end
        end
        -- Fallback to Roblox Public Servers API if __ServerBrowser returned none
        local okApi, resApi = pcall(function()
            local raw = game:HttpGet(("https://games.roblox.com/v1/games/%d/servers/Public?sortOrder=Asc&limit=100"):format(game.PlaceId))
            return HttpService:JSONDecode(raw)
        end)
        if okApi and type(resApi) == "table" and type(resApi.data) == "table" then
            for _, srv in ipairs(resApi.data) do
                local sid = tostring(srv.id)
                if sid ~= game.JobId and not tried[sid] and (tonumber(srv.playing) or 99) < (tonumber(srv.maxPlayers) or 12) then
                    tried[sid] = true
                    pcall(function()
                        TeleportService:TeleportToPlaceInstance(game.PlaceId, sid, LocalPlayer)
                    end)
                    return true
                end
            end
        end
        return false
    end

    function World.HopServer(delaySec)
        local sec = tonumber(delaySec) or tonumber(Settings["Time Hop Server"]) or 5
        RealKid.UI.CreateNoti({ Title = RealKid.Name, Desc = "Hopping server in " .. tostring(sec) .. "s...", ShowTime = math.min(sec, 4) })
        task.wait(sec)
        World.HopToRandomServer()
    end

    function World.HopLessAll()
        RealKid.UI.CreateNoti({ Title = RealKid.Name, Desc = "Searching low-player server (<=3 players)...", ShowTime = 4 })
        local notSameFile = RealKid.Folder .. "/NotSameServers.json"
        local visited = {}
        local hour = os.date("!*t").hour
        pcall(function()
            if type(readfile) == "function" then
                visited = HttpService:JSONDecode(readfile(notSameFile))
            end
        end)
        if type(visited) ~= "table" or visited[1] ~= hour then
            visited = { hour }
        end
        local cursor = ""
        for _ = 1, 5 do
            local url = "https://games.roblox.com/v1/games/" .. game.PlaceId .. "/servers/Public?sortOrder=Asc&limit=100"
            if cursor ~= "" then url = url .. "&cursor=" .. cursor end
            local ok, decoded = pcall(function()
                return HttpService:JSONDecode(game:HttpGet(url))
            end)
            if not ok or type(decoded) ~= "table" or type(decoded.data) ~= "table" then break end
            for _, srv in ipairs(decoded.data) do
                local sid = tostring(srv.id)
                local playing = tonumber(srv.playing) or 99
                local maxP = tonumber(srv.maxPlayers) or 12
                if sid ~= game.JobId and playing < maxP and playing <= 3 and not table.find(visited, sid) then
                    table.insert(visited, sid)
                    pcall(function()
                        if type(writefile) == "function" then
                            writefile(notSameFile, HttpService:JSONEncode(visited))
                        end
                    end)
                    local browser = ReplicatedStorage:FindFirstChild("__ServerBrowser")
                    if browser then
                        pcall(browser.InvokeServer, browser, "teleport", sid)
                    end
                    pcall(function()
                        TeleportService:TeleportToPlaceInstance(game.PlaceId, sid, LocalPlayer)
                    end)
                    return true
                end
            end
            cursor = decoded.nextPageCursor or ""
            if cursor == "" or cursor == "null" then break end
            task.wait(0.4)
        end
        return false
    end

    function World.TeleportSmart(jobId)
        if not jobId or jobId == "" then return end
        local browser = ReplicatedStorage:FindFirstChild("__ServerBrowser")
        if browser then
            pcall(browser.InvokeServer, browser, "teleport", jobId)
        end
        local ids = World.IsSea1 and { 2753915549, 85211729168715 }
            or World.IsSea2 and { 4442272183, 79091703265657 }
            or World.IsSea3 and { 7449423635, 100117331123089 }
            or { game.PlaceId }
        for _, pid in ipairs(ids) do
            task.spawn(function()
                pcall(function()
                    TeleportService:TeleportToPlaceInstance(pid, jobId, LocalPlayer)
                end)
            end)
        end
    end

    function World.OpenServerBrowserGUI()
        local parent = RealKid.GetGuiParent()
        local old = parent:FindFirstChild("RealKidServerBrowser")
        if old then old:Destroy() end

        local gui = Instance.new("ScreenGui")
        gui.Name = "RealKidServerBrowser"
        gui.IgnoreGuiInset = true
        gui.ResetOnSpawn = false
        gui.DisplayOrder = 800
        gui.Parent = parent

        local frame = Instance.new("Frame", gui)
        frame.AnchorPoint = Vector2.new(0.5, 0.5)
        frame.Position = UDim2.new(0.5, 0, 0.5, 0)
        frame.Size = UDim2.new(0, 480, 0, 340)
        frame.BackgroundColor3 = Color3.fromRGB(14, 18, 28)
        frame.BorderSizePixel = 0
        Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 12)
        local stroke = Instance.new("UIStroke", frame)
        stroke.Color = Color3.fromRGB(245, 184, 65)
        stroke.Thickness = 1

        local top = Instance.new("TextLabel", frame)
        top.Position = UDim2.new(0, 14, 0, 8)
        top.Size = UDim2.new(1, -60, 0, 24)
        top.BackgroundTransparency = 1
        top.Text = "Server Browser (Low Players)"
        top.Font = Enum.Font.GothamBold
        top.TextSize = 14
        top.TextColor3 = Color3.fromRGB(245, 184, 65)
        top.TextXAlignment = Enum.TextXAlignment.Left

        local closeBtn = Instance.new("TextButton", frame)
        closeBtn.Position = UDim2.new(1, -36, 0, 8)
        closeBtn.Size = UDim2.new(0, 24, 0, 24)
        closeBtn.BackgroundColor3 = Color3.fromRGB(32, 38, 54)
        closeBtn.Text = "×"
        closeBtn.Font = Enum.Font.GothamBold
        closeBtn.TextSize = 16
        closeBtn.TextColor3 = Color3.new(1, 1, 1)
        Instance.new("UICorner", closeBtn).CornerRadius = UDim.new(0, 6)
        closeBtn.Activated:Connect(function() gui:Destroy() end)

        local list = Instance.new("ScrollingFrame", frame)
        list.Position = UDim2.new(0, 12, 0, 40)
        list.Size = UDim2.new(1, -24, 1, -52)
        list.BackgroundTransparency = 1
        list.ScrollBarThickness = 3
        list.AutomaticCanvasSize = Enum.AutomaticSize.Y
        local layout = Instance.new("UIListLayout", list)
        layout.Padding = UDim.new(0, 6)

        local statusLbl = Instance.new("TextLabel", list)
        statusLbl.Size = UDim2.new(1, 0, 0, 26)
        statusLbl.BackgroundTransparency = 1
        statusLbl.Text = "Fetching public servers..."
        statusLbl.Font = Enum.Font.Gotham
        statusLbl.TextSize = 12
        statusLbl.TextColor3 = Color3.fromRGB(180, 190, 210)

        task.spawn(function()
            local ok, decoded = pcall(function()
                return HttpService:JSONDecode(game:HttpGet(("https://games.roblox.com/v1/games/%d/servers/Public?sortOrder=Asc&limit=50"):format(game.PlaceId)))
            end)
            if not gui.Parent then return end
            statusLbl:Destroy()
            if not ok or type(decoded) ~= "table" or type(decoded.data) ~= "table" then
                local errLbl = Instance.new("TextLabel", list)
                errLbl.Size = UDim2.new(1, 0, 0, 26)
                errLbl.BackgroundTransparency = 1
                errLbl.Text = "Failed to fetch servers."
                errLbl.TextColor3 = Color3.fromRGB(239, 68, 68)
                return
            end
            for i, srv in ipairs(decoded.data) do
                if i > 30 then break end
                local row = Instance.new("Frame", list)
                row.Size = UDim2.new(1, 0, 0, 34)
                row.BackgroundColor3 = Color3.fromRGB(24, 30, 45)
                Instance.new("UICorner", row).CornerRadius = UDim.new(0, 7)

                local info = Instance.new("TextLabel", row)
                info.Position = UDim2.new(0, 10, 0, 0)
                info.Size = UDim2.new(1, -90, 1, 0)
                info.BackgroundTransparency = 1
                info.Text = string.format("%d/%d Players  |  Ping: %dms  |  %s", tonumber(srv.playing) or 0, tonumber(srv.maxPlayers) or 12, tonumber(srv.ping) or 0, string.sub(tostring(srv.id), 1, 12))
                info.Font = Enum.Font.Gotham
                info.TextSize = 11
                info.TextColor3 = Color3.new(1, 1, 1)
                info.TextXAlignment = Enum.TextXAlignment.Left

                local join = Instance.new("TextButton", row)
                join.Position = UDim2.new(1, -72, 0.5, -12)
                join.Size = UDim2.new(0, 62, 0, 24)
                join.BackgroundColor3 = Color3.fromRGB(245, 184, 65)
                join.Text = "Join"
                join.Font = Enum.Font.GothamBold
                join.TextSize = 11
                join.TextColor3 = Color3.fromRGB(13, 16, 23)
                Instance.new("UICorner", join).CornerRadius = UDim.new(0, 6)
                join.Activated:Connect(function()
                    World.TeleportSmart(tostring(srv.id))
                end)
            end
        end)
    end
end

--==============================================================================
-- SECTION 3: Navigation & Obstacle-Avoidance Tween Engine (RealKid.Nav)
--==============================================================================
do
    local Nav = RealKid.Nav
    local World = RealKid.World
    local Settings = RealKid.Settings
    local LocalPlayer = RealKid.Player
    local CollectionService = RealKid.GetService("CollectionService")
    local RunService = RealKid.GetService("RunService")
    local ReplicatedStorage = RealKid.GetService("ReplicatedStorage")
    local VirtualInputManager = RealKid.GetService("VirtualInputManager")

    Nav.RouteConfig = {
        Enabled = false,
        TweenSpeed = 190,
        StepMax = 18,
        SpeedFloor = 120,
        FastTweenSafeSpeed = 190,
        FastTweenMaxSpeed = 350,
        FastTweenRecoveryAcceleration = 36,
        FastTweenRollbackDuration = 5,
        FastTweenRollbackDistance = 8,
        SnapDrift = 40,
        SideOffsets = { -2.5, 0, 2.5 },
        HeightOffsets = { 0, 2.5, 5 },
        CandidateRaises = { 35, 55, 80, 110, 150, 200, 260 },
        EndpointAllowance = 1,
        DescentAllowance = 4,
        LookAhead = 350,
        ReplanDistance = 20,
        ProgressRetargetDistance = 8,
        ReplanCooldown = 0.35,
        FailedRouteBackoff = 2,
        ReplanWindow = 5,
        MaxReplansPerWindow = 3,
        WaypointSettleTime = 0.35,
        FinalSettleTime = 0.6,
    }

    Nav.TweenManager = {
        currentTween = nil,
        currentPart = nil,
        currentGoal = nil,
        TweenRunning = false,
        ActiveThread = nil,
        LastTP = 0,
        LastCF = nil,
        LastCall = 0,
        QuestClaimCount = 0,
        EntranceBusyUntil = 0,
        EntranceInFlight = false,
        EntranceName = nil,
        EntranceFailures = {},
        EntranceSuppressedUntil = {},
        FastTweenRollbackUntil = 0,
        DodgeActiveUntil = 0,
        LowHealthRetreat = false,
    }

    local TweenManager = Nav.TweenManager
    RealKid.Genv.TweenManager = TweenManager

    Nav.PortalAnchors = {
        Sea1 = {
            Colosseum = Vector3.new(-2143.4133, 152.07433, -3025.5461),
            Desert = Vector3.new(1330.683, 103.55368, 4489.306),
            Fountain = Vector3.new(5420.3364, 431.04068, 4396.387),
            Jungle = Vector3.new(-1340.2195, 136.02054, -101.374214),
            ["Marine Fortress"] = Vector3.new(-5180.2383, 281.34344, 4383.0317),
            ["Middle Town"] = Vector3.new(-703.1675, 9.5518875, 1575.1864),
            ["Pirate Village"] = Vector3.new(-807.6621, 27.802052, 4119.3013),
            Prison = Vector3.new(5270.5693, 163.50847, 844.7282),
            Sky = Vector3.new(-4808.769, 721.32635, -2668.8179),
            Snow = Vector3.new(1394.464, 39.044888, -1321.639),
            ["Starter Island"] = Vector3.new(1038.2997, 112.136505, 1287.8345),
            ["Starter Marine"] = Vector3.new(-3096.5193, 231.44356, 2087.5193),
            Underwater = Vector3.new(61147.977, 20.57084, 1366.0984),
            ["Upper Sky"] = Vector3.new(-7950.0366, 5815.6846, -1968.3374),
            Volcano = Vector3.new(-5513.9785, 64.494316, 8577.4),
        },
        Sea2 = {
            Cafe = Vector3.new(-382, 74, 356),
            Colosseum = Vector3.new(-1836, 46, 1642),
            ["Dark Arena"] = Vector3.new(3948, 13, -3479),
            ["Docks 1"] = Vector3.new(-923, 8, 1810),
            ["Docks 2"] = Vector3.new(-13, 39, 2708),
            ["Docks 3"] = Vector3.new(-1944, 9, -2594),
            ["Docks 4"] = Vector3.new(-5798, 1, -5021),
            Doghouse = Vector3.new(-1984, 125, -82),
            Graveyard = Vector3.new(-5710, 126, -775),
            ["Haunted Ship"] = Vector3.new(937, 125, 32879),
            Lab = Vector3.new(-5542, 335, -5924),
            Lava = Vector3.new(-5280, 7, -5618),
            Mansion = Vector3.new(-494, 339, 593),
            Raid = Vector3.new(-6503, 251, -4495),
            Remote = Vector3.new(4766, 8, 2911),
            Skull = Vector3.new(-2956.2434, 123.39932, -9981.069),
            Snow = Vector3.new(1210, 429, -4663),
            ["Winter Castle"] = Vector3.new(5544.718, 60.139385, -6359.089),
        },
        Sea3 = {
            ["Cake Land"] = Vector3.new(-2098.9705, 76.39494, -12128.359),
            ["Chocolate Land"] = Vector3.new(379.13962, 130.206, -12720.84),
            ["Great Tree"] = Vector3.new(4345.0938, 575.0524, -6159.0044),
            ["Haunted Castle"] = Vector3.new(-9515.001, 149.18877, 5534.0503),
            ["Hydra Arena"] = Vector3.new(5020.946, 174.08646, -2011.185),
            ["Hydra Town"] = Vector3.new(5288.6216, 1011.6528, 392.4297),
            ["Ice Cream Land"] = Vector3.new(-917.5485, 63.364143, -10858.696),
            ["Peanut Land"] = Vector3.new(-2037.8002, 13.651118, -9948.202),
            Port = Vector3.new(-342.43436, 23.831549, 5547.3457),
            ["Sea Castle"] = Vector3.new(-5502.1787, 323.6709, -2863.4617),
            ["Tiki Outpost"] = Vector3.new(-16456.463, 530.25195, 436.2318),
            ["Turtle Center"] = Vector3.new(-12007.9795, 339.1555, -9178.58),
            ["Turtle Entrance"] = Vector3.new(-10163.965, 340.29028, -8320.768),
            ["Turtle Mansion"] = Vector3.new(-12538.422, 339.3936, -7817.071),
            ["Turtle Mountain"] = Vector3.new(-12856.613, 852.7536, -10715.23),
        },
    }

    local activeFeatureKeys = {
        "Start Farm", "Auto Present Event", "Auto Celestial Soldier", "Auto Rip Commander",
        "Auto Event Halloween", "Auto Farm Pumpkins", "Auto Farm Jack o' Lantern & Pumpkin Snowman",
        "Auto Halloween Bosses", "Auto Summon Great Pumpkin", "Auto Collect Candy Spill",
        "Auto Attack Dungeon", "Auto Fishing", "Auto Secret Quest", "Teleport To Fruit",
        "Auto Factory", "Auto Pirate Raid", "Auto Elite Hunter", "Auto Touch Pad Haki",
        "Auto Summon Rip Indra", "Attack Rip Indra", "Attack Soul Reaper", "Attack Dough King",
        "Attack Darkbeard", "Auto Raid", "Auto Sea Event", "Auto Shipwright", "Teleport Acient Clock",
        "Auto Upgrade Race V2-V3", "Auto Trial", "Auto Get Ghoul", "Auto Get Cyborg",
        "Auto Pull Lever", "Teleport To Kitsune Island", "Auto Spawn Kitsune Island",
        "Auto Collect Soul Ember", "Auto Summon Soul Ember", "Auto Attack Leviathan",
        "Auto Soul Guitar", "Auto CDK", "Auto Yama", "Auto Tushita", "Auto Upgrade Sword Inventory",
        "Teleport Player", "Auto Chest", "Farm Observation", "Auto Upgrade Gun Inventory",
        "Kill Boss", "Kill Mob", "Auto UP Observation V2", "Auto New World", "Auto Third World",
        "Tween Safe if have Items", "Teleport Frozen Dimension", "Auto Yoru Mini",
        "Auto Quest Dojo Trainer", "Auto Sharkman Master", "Auto Quest Dragon Hunter",
        "Auto Crafting Volcanic Magnet", "Auto Find Prehistoric Island", "Auto Find Mirage",
        "Auto Event Prehistoric Island", "Auto Collect Bone", "Auto Collect Berry",
        "Auto Upgrade Race V2-V3 Draco", "Auto Trial Draco", "Auto Get Rainbow Haki",
        "Follow Player Select", "Auto Tween To Prehistoric Island", "Auto Kill Golem",
        "Auto Fix Volcano", "Multi Find Leviathan", "Fully Event Prehistoric Island",
        "Auto Multi Raid", "Auto Fire Shoot Heart Leviathan", "Auto Buy Chip and Attack Law",
        "Fully Trial Draco", "Auto Finish Train Quest", "Auto Destroy IDK",
        "Auto Finish Train Draco Quest", "Auto TTK", "Auto Attack All Mob and Boss",
        "Auto Collect Egg", "Collect Chest When Server Spawn God's Chalice or Fist of Darkness",
        "Auto Saber", "Auto Farm Mastery 600 Sword In Inventory", "Auto Law",
    }
    local tempNoclipKeys = {
        "Teleport Mirage", "Teleport To Island", "Teleport To Npc", "Teleport Prehistoric Island",
        "Sanguine Art", "God Human", "Dragon Talon", "Electric Claw", "Sharkman Karate",
        "Death Step", "SuperHuman", "DragonClaw", "Electro", "Fishman Karate", "Black Leg",
    }

    function Nav.ToggleNoclip()
        if Settings.Noclip then return true end
        for _, k in ipairs(activeFeatureKeys) do
            if Settings[k] then return true end
        end
        for _, k in ipairs(tempNoclipKeys) do
            if RealKid.TempFlags[k] then return true end
        end
        return false
    end

    function Nav.EnsureFloatForce(hrp)
        if not hrp or hrp:FindFirstChild("FloatForce") then return end
        local bv = Instance.new("BodyVelocity")
        bv.Name = "FloatForce"
        bv.Velocity = Vector3.zero
        bv.MaxForce = Vector3.new(100000, 100000, 100000)
        bv.P = 10000
        bv.Parent = hrp
    end

    function Nav.SetNoClip(enabled)
        RealKid.Genv.noclip = enabled
        local char = LocalPlayer.Character
        if not char then return end
        local hrp = char:FindFirstChild("HumanoidRootPart")
        local hum = char:FindFirstChildOfClass("Humanoid")
        if enabled then
            for _, part in ipairs(char:GetDescendants()) do
                if part:IsA("BasePart") and part.CanCollide then
                    part.CanCollide = false
                end
            end
        else
            for _, part in ipairs(char:GetDescendants()) do
                if part:IsA("BasePart") then
                    part.CanCollide = true
                end
            end
            if hum then hum.PlatformStand = false end
            if hrp and hrp:FindFirstChild("FloatForce") and not Nav.ToggleNoclip() then
                hrp.FloatForce:Destroy()
            end
        end
    end

    -- Centralized Stepped noclip enforcer (so Noclip toggle & tweening actually phase cleanly)
    RealKid.TrackConnection(RunService.Stepped:Connect(function()
        if not RealKid.IsAliveRun() then return end
        if RealKid.Genv.noclip or Nav.ToggleNoclip() then
            local char = LocalPlayer.Character
            if char then
                for _, part in ipairs(char:GetDescendants()) do
                    if part:IsA("BasePart") and part.CanCollide then
                        part.CanCollide = false
                    end
                end
            end
        end
    end))

    function TweenManager.CancelTweenOnly()
        local cur = TweenManager.currentTween
        if cur then
            pcall(function() cur:Cancel() end)
            pcall(function() cur:Destroy() end)
        end
        if TweenManager.ActiveThread and type(TweenManager.ActiveThread) == "thread" and coroutine.status(TweenManager.ActiveThread) == "suspended" then
            pcall(coroutine.close, TweenManager.ActiveThread)
        end
        TweenManager.ActiveThread = nil
        TweenManager.currentTween = nil
        TweenManager.currentPart = nil
        TweenManager.currentGoal = nil
        TweenManager.TweenRunning = false
        RealKid.Genv.Tween = nil
    end

    function TweenManager.CancelCurrent()
        TweenManager.CancelTweenOnly()
        if not Nav.ToggleNoclip() then
            Nav.SetNoClip(false)
        end
    end

    function TweenManager.ForceRelease()
        TweenManager.CancelTweenOnly()
        RealKid.Genv.noclip = false
        Nav.SetNoClip(false)
    end

    local teleportTagExpire = 0
    local function markTeleporting()
        teleportTagExpire = tick() + 1.5
        if not CollectionService:HasTag(LocalPlayer, "Teleporting") then
            pcall(CollectionService.AddTag, CollectionService, LocalPlayer, "Teleporting")
        end
    end

    RealKid.SpawnLoop("TeleportTagDecay", 0.1, function()
        if teleportTagExpire > 0 and tick() >= teleportTagExpire then
            teleportTagExpire = 0
            if CollectionService:HasTag(LocalPlayer, "Teleporting") then
                pcall(CollectionService.RemoveTag, CollectionService, LocalPlayer, "Teleporting")
            end
        end
    end)

    function Nav.CharSpeedLimit()
        local cs = RealKid.Genv.CharSpeed
        if type(cs) ~= "table" then
            cs = { cap = Nav.RouteConfig.TweenSpeed, nextRaise = 0 }
            RealKid.Genv.CharSpeed = cs
        end
        local maxSpeed = Nav.RouteConfig.TweenSpeed
        if Settings["FastTween (risk)"] and tick() < TweenManager.FastTweenRollbackUntil then
            maxSpeed = math.min(maxSpeed, Nav.RouteConfig.FastTweenSafeSpeed)
        end
        cs.cap = math.clamp(tonumber(cs.cap) or maxSpeed, Nav.RouteConfig.SpeedFloor, maxSpeed)
        cs.nextRaise = tonumber(cs.nextRaise) or 0
        return cs
    end

    function Nav.BackoffFastTween(cs)
        if not Settings["FastTween (risk)"] then return end
        TweenManager.FastTweenRollbackUntil = tick() + Nav.RouteConfig.FastTweenRollbackDuration
        cs.cap = math.min(cs.cap, Nav.RouteConfig.FastTweenSafeSpeed)
        cs.nextRaise = TweenManager.FastTweenRollbackUntil
    end

    function Nav.IsSpecialRoutePoint(pos)
        local wo = workspace:FindFirstChild("_WorldOrigin")
        local locs = wo and wo:FindFirstChild("Locations")
        if not locs then return false end
        for _, child in ipairs(locs:GetChildren()) do
            if child:IsA("BasePart") then
                local low = string.lower(child.Name)
                if string.find(low, "trial", 1, true)
                    or string.find(low, "dimension", 1, true)
                    or string.find(low, "interior", 1, true)
                    or string.find(low, "temple", 1, true)
                    or string.find(low, "dungeon", 1, true)
                    or string.find(low, "celestial", 1, true)
                then
                    local radius = string.find(low, "trial", 1, true) and 3000 or 1500
                    local mesh = child:FindFirstChild("Mesh")
                    if mesh and mesh:IsA("DataModelMesh") then
                        radius = math.max(radius, math.max(mesh.Scale.X, mesh.Scale.Z) / 2 + 50)
                    end
                    if (pos - child.Position).Magnitude <= radius then
                        return true
                    end
                end
            end
        end
        return false
    end

    function Nav.FindRouteBlocker(char, fromPos, toPos, endpointAllowance, descendCheck)
        local diff = toPos - fromPos
        local dist = diff.Magnitude
        if dist <= 0.05 then return nil end
        local dir = diff / dist
        local lookDist = math.min(dist, Nav.RouteConfig.LookAhead)
        local flat = Vector3.new(dir.X, 0, dir.Z)
        local right = flat.Magnitude > 0.01 and Vector3.new(-flat.Z, 0, flat.X).Unit or Vector3.new(1, 0, 0)

        local excludeBase = { char }
        for _, folderName in ipairs({ "Characters", "Enemies" }) do
            local f = workspace:FindFirstChild(folderName)
            if f then table.insert(excludeBase, f) end
        end

        local rp = RaycastParams.new()
        rp.FilterType = Enum.RaycastFilterType.Exclude
        rp.IgnoreWater = true
        pcall(function() rp.RespectCanCollide = true end)

        local allowance = (dist <= lookDist) and math.max(tonumber(endpointAllowance) or 0, 0) or 0
        local bestBlocker = nil

        for _, sx in ipairs(Nav.RouteConfig.SideOffsets) do
            local hList = (flat.Magnitude > 0.01) and (Nav.RouteConfig.HeightOffsets or Nav.RouteConfig.SideOffsets) or Nav.RouteConfig.SideOffsets
            for _, sy in ipairs(hList) do
                local excl = table.clone(excludeBase)
                local offset = (flat.Magnitude > 0.01) and (right * sx + Vector3.new(0, sy, 0)) or Vector3.new(sx, 0, sy)
                local origin = fromPos + offset
                local traveled = 0
                local rem = lookDist
                for _ = 1, 16 do
                    rp.FilterDescendantsInstances = excl
                    local hit = workspace:Raycast(origin, dir * rem, rp)
                    if not hit then break end
                    local stepDist = (hit.Position - origin).Magnitude
                    local totalDist = traveled + stepDist
                    if hit.Instance ~= workspace.Terrain and hit.Normal.Y > 0.65 and totalDist <= 1 then
                        table.insert(excl, hit.Instance)
                        traveled = traveled + stepDist + 0.05
                        rem = lookDist - traveled
                        if rem <= 0.05 then break end
                        origin = hit.Position + dir * 0.05
                    else
                        local remainingToTarget = lookDist - totalDist
                        local ignoreEnd = (hit.Instance == workspace.Terrain and remainingToTarget <= allowance and descendCheck and dir.Y < -0.5)
                        if not ignoreEnd then
                            if not bestBlocker or totalDist < bestBlocker.Distance then
                                bestBlocker = { Result = hit, Distance = totalDist }
                            end
                        end
                        break
                    end
                end
            end
        end
        return bestBlocker
    end

    function Nav.BuildRoute(char, fromPos, toPos)
        local rc = Nav.RouteConfig
        local direct = Nav.FindRouteBlocker(char, fromPos, toPos, rc.EndpointAllowance, true)
        if not direct then
            return { toPos }, { Avoiding = false }
        end
        if fromPos.Y < -250 or toPos.Y < -250 or fromPos.Y > 10000 or toPos.Y > 10000 or math.abs(fromPos.Y - toPos.Y) > 800
            or Nav.IsSpecialRoutePoint(fromPos) or Nav.IsSpecialRoutePoint(toPos)
        then
            return { fromPos }, { Avoiding = false, DirectBlocked = true, Holding = true, Reason = "special-layer" }
        end
        if Vector3.new(toPos.X - fromPos.X, 0, toPos.Z - fromPos.Z).Magnitude < 12 then
            return { fromPos }, { Avoiding = false, DirectBlocked = true, Holding = true, Reason = "vertical-route" }
        end

        local baseY = math.max(fromPos.Y, toPos.Y)
        local firstRaise = baseY + rc.CandidateRaises[1]
        if direct.Result and direct.Result.Instance and direct.Result.Instance:IsA("BasePart") then
            local part = direct.Result.Instance
            local half = part.Size * 0.5
            local cf = part.CFrame
            local extY = math.abs(cf.RightVector.Y) * half.X + math.abs(cf.UpVector.Y) * half.Y + math.abs(cf.LookVector.Y) * half.Z
            firstRaise = math.max(firstRaise, part.Position.Y + extY + 12)
        end

        local candidates = { firstRaise }
        for _, r in ipairs(rc.CandidateRaises) do
            table.insert(candidates, baseY + r)
        end

        for _, safeY in ipairs(candidates) do
            local p1 = Vector3.new(fromPos.X, safeY, fromPos.Z)
            local p2 = Vector3.new(toPos.X, safeY, toPos.Z)
            if not Nav.FindRouteBlocker(char, fromPos, p1, 0, false)
                and not Nav.FindRouteBlocker(char, p1, p2, 0, false)
                and not Nav.FindRouteBlocker(char, p2, toPos, rc.DescentAllowance, true)
            then
                return { p1, p2, toPos }, { Avoiding = true, SafeY = safeY }
            end
        end

        return { fromPos }, { Avoiding = false, DirectBlocked = true, Holding = true, Reason = "no-clear-detour" }
    end

    function Nav.TouchPortalPart(hrp, part)
        if not hrp or not part then return end
        pcall(function()
            if type(firetouchinterest) == "function" then
                firetouchinterest(hrp, part, 0)
                firetouchinterest(hrp, part, 1)
            end
        end)
        pcall(function()
            if type(firesignal) == "function" then
                firesignal(part.Touched, hrp)
            end
        end)
    end

    function Nav.PlayToTargetTween(hrp, targetCF, speed, epsilon, avoidObstacles)
        if not hrp or typeof(targetCF) ~= "CFrame" then return nil end
        local char = LocalPlayer.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        if not char or hrp.Parent ~= char or not hum or hum.Health <= 0 then return nil end

        local avoid = (avoidObstacles ~= false)
        local cur = TweenManager.currentTween
        if cur and cur.Alive and TweenManager.currentPart == hrp and cur.AvoidObstacles == avoid then
            cur.Target = targetCF
            cur.Speed = speed or Nav.RouteConfig.TweenSpeed
            cur.Epsilon = tonumber(epsilon) or 2.5
            if avoid and (cur.Target.Position - cur.RoutePlannedTarget).Magnitude >= Nav.RouteConfig.ReplanDistance then
                cur.RouteDirty = true
            end
            TweenManager.LastTP = tick()
            TweenManager.LastCF = targetCF
            TweenManager.currentGoal = targetCF
            return cur
        end

        TweenManager.CancelTweenOnly()
        local twObj = {
            Target = targetCF,
            Speed = speed or Nav.RouteConfig.TweenSpeed,
            Epsilon = tonumber(epsilon) or 2.5,
            AvoidObstacles = avoid,
            Route = { targetCF.Position },
            RouteIndex = 1,
            RouteInfo = { Avoiding = false },
            RouteDirty = avoid,
            RoutePlannedTarget = targetCF.Position,
            NextRoutePlanAt = 0,
            Alive = true,
        }
        function twObj:Pause() self.Alive = false end
        function twObj:Cancel() self.Alive = false; TweenManager.CancelTweenOnly() end
        function twObj:Destroy() self:Cancel() end

        local th = coroutine.create(function()
            local pos = hrp.Position
            if twObj.AvoidObstacles then
                twObj.Route, twObj.RouteInfo = Nav.BuildRoute(char, pos, twObj.Target.Position)
            end
            local idx = 1
            local wp = twObj.Route[idx] or twObj.Target.Position
            local lastProgressPos = pos

            while twObj.Alive and RealKid.IsAliveRun() do
                local curChar = LocalPlayer.Character
                local curHum = curChar and curChar:FindFirstChildOfClass("Humanoid")
                if curChar ~= char or hrp.Parent ~= curChar or not curHum or curHum.Health <= 0 or hrp.Anchored then
                    break
                end
                local dt = RunService.Heartbeat:Wait()
                local cs = Nav.CharSpeedLimit()
                local speedLimit = math.min(twObj.Speed, cs.cap, Nav.RouteConfig.TweenSpeed)

                if twObj.AvoidObstacles and twObj.RouteDirty and tick() >= twObj.NextRoutePlanAt then
                    twObj.Route, twObj.RouteInfo = Nav.BuildRoute(char, hrp.Position, twObj.Target.Position)
                    twObj.RoutePlannedTarget = twObj.Target.Position
                    twObj.RouteDirty = false
                    twObj.NextRoutePlanAt = tick() + Nav.RouteConfig.ReplanCooldown
                    idx = 1
                    wp = twObj.Route[1] or twObj.Target.Position
                    pos = hrp.Position
                elseif not twObj.AvoidObstacles then
                    twObj.Route = { twObj.Target.Position }
                    idx = 1
                    wp = twObj.Target.Position
                end

                local toWp = wp - pos
                local distWp = toWp.Magnitude
                local eps = (idx >= #twObj.Route) and twObj.Epsilon or 3

                if distWp <= eps then
                    if idx < #twObj.Route then
                        idx = idx + 1
                        wp = twObj.Route[idx]
                    else
                        break
                    end
                else
                    local step = math.min(speedLimit * dt, Nav.RouteConfig.StepMax)
                    if distWp <= step then
                        pos = wp
                    else
                        pos = pos + (toWp / distWp) * step
                    end
                    if tick() >= cs.nextRaise then
                        if Settings["FastTween (risk)"] then
                            cs.cap = math.min(cs.cap + Nav.RouteConfig.FastTweenRecoveryAcceleration * math.min(dt, 0.07), twObj.Speed, Nav.RouteConfig.TweenSpeed)
                        else
                            cs.cap = math.min(cs.cap * 1.08, twObj.Speed, Nav.RouteConfig.TweenSpeed)
                            cs.nextRaise = tick() + 1.5
                        end
                    end
                    if (hrp.Position - lastProgressPos).Magnitude > Nav.RouteConfig.SnapDrift and (pos - hrp.Position).Magnitude > Nav.RouteConfig.SnapDrift then
                        Nav.BackoffFastTween(cs)
                        pos = hrp.Position
                    end
                    lastProgressPos = pos
                    markTeleporting()
                    RealKid.Genv.noclip = true
                    hrp.CFrame = CFrame.new(pos)
                    hrp.AssemblyLinearVelocity = Vector3.zero
                    hrp.AssemblyAngularVelocity = Vector3.zero
                end
            end

            if twObj.Alive and hrp.Parent == LocalPlayer.Character and not (twObj.RouteInfo and twObj.RouteInfo.Holding) then
                if (twObj.Target.Position - hrp.Position).Magnitude <= twObj.Epsilon + 4 then
                    hrp.CFrame = twObj.Target
                    hrp.AssemblyLinearVelocity = Vector3.zero
                    hrp.AssemblyAngularVelocity = Vector3.zero
                end
            end
            twObj.Alive = false
            if TweenManager.currentTween == twObj then
                TweenManager.currentTween = nil
                TweenManager.currentPart = nil
                TweenManager.currentGoal = nil
                TweenManager.TweenRunning = false
                RealKid.Genv.Tween = nil
            end
        end)

        TweenManager.ActiveThread = th
        TweenManager.currentTween = twObj
        TweenManager.currentPart = hrp
        TweenManager.currentGoal = targetCF
        TweenManager.TweenRunning = true
        TweenManager.LastTP = tick()
        TweenManager.LastCF = targetCF
        RealKid.Genv.Tween = twObj
        local ok = coroutine.resume(th)
        if not ok then
            twObj:Cancel()
            return nil
        end
        return twObj
    end

    function Nav.HandlePortalBoundary(hrp, targetPos)
        local pos = hrp.Position
        if World.IsSea2 then
            local dstShip = (targetPos.Z > 25000 and targetPos.X > -2000 and targetPos.X < 3000)
            local srcShip = (pos.Z > 25000 and pos.X > -2000 and pos.X < 3000)
            if dstShip == srcShip then return false end
            local map = World.GetMap()
            local cf, portalPart, vec
            if dstShip then
                cf = CFrame.new(-6496.89, 89.03, -116.51)
                local ghost = map and map:FindFirstChild("GhostShip")
                portalPart = ghost and ghost:FindFirstChild("Teleport")
                vec = Vector3.new(923.21, 126.97, 32852.83)
            else
                cf = CFrame.new(920.48, 154.9, 32838.96)
                local ghostInt = map and map:FindFirstChild("GhostShipInterior")
                portalPart = ghostInt and ghostInt:FindFirstChild("Teleport")
                vec = Vector3.new(-6508.55, 89.03, -132.84)
            end
            if (pos - cf.Position).Magnitude > 25 then
                Nav.PlayToTargetTween(hrp, cf, Nav.RouteConfig.TweenSpeed, 8, false)
                return true
            end
            TweenManager.EntranceInFlight = true
            TweenManager.CancelTweenOnly()
            Nav.TouchPortalPart(hrp, portalPart)
            World.CommF("requestEntrance", vec)
            task.wait(1.2)
            TweenManager.EntranceInFlight = false
            return true
        elseif World.IsSea1 then
            local dstUnder = (targetPos.X > 50000 and targetPos.X < 70000)
            local srcUnder = (pos.X > 50000 and pos.X < 70000)
            if dstUnder == srcUnder then return false end
            local map = World.GetMap()
            local tpSpawn = map and map:FindFirstChild("TeleportSpawn")
            local cf, portalPart, vec
            if dstUnder then
                cf = CFrame.new(4050.31, 5, -1814.12)
                portalPart = tpSpawn and tpSpawn:FindFirstChild("Entrance")
                vec = Vector3.new(61163.85, 11.75, 1819.78)
            else
                cf = CFrame.new(61170.05, 5, 1952.83)
                portalPart = tpSpawn and tpSpawn:FindFirstChild("Exit")
                vec = Vector3.new(3864.68, 6.74, -1926.21)
            end
            if (pos - cf.Position).Magnitude > 25 then
                Nav.PlayToTargetTween(hrp, cf, Nav.RouteConfig.TweenSpeed, 8, false)
                return true
            end
            TweenManager.EntranceInFlight = true
            TweenManager.CancelTweenOnly()
            Nav.TouchPortalPart(hrp, portalPart)
            World.CommF("requestEntrance", vec)
            task.wait(1.2)
            TweenManager.EntranceInFlight = false
            return true
        end
        return false
    end

    local function portalFruitReady()
        local char = LocalPlayer.Character
        local data = LocalPlayer:FindFirstChild("Data")
        local df = data and data:FindFirstChild("DevilFruit")
        if not df or df.Value ~= "Portal-Portal" then return false end
        local bp = World.GetBackpack()
        local tool = (char and char:FindFirstChild("Portal-Portal")) or (bp and bp:FindFirstChild("Portal-Portal"))
        if not tool then return false end
        local levelVal = tool:FindFirstChild("Level")
        if levelVal and levelVal.Value < 200 then return false end
        local mainGui = World.GetMainGui()
        local skills = mainGui and mainGui:FindFirstChild("Skills")
        local portalGui = skills and skills:FindFirstChild("Portal-Portal")
        local cFrame = portalGui and portalGui:FindFirstChild("C")
        if cFrame and cFrame:IsA("Frame") and cFrame:FindFirstChild("Cooldown") and cFrame:FindFirstChild("Title") then
            return cFrame.Title.TextColor3 == Color3.new(1, 1, 1)
                and (cFrame.Cooldown.Size == UDim2.new(0, 0, 1, -1) or cFrame.Cooldown.Size == UDim2.new(1, 0, 1, -1))
        end
        return false
    end

    local function usePortalWarp(anchorName)
        local char = LocalPlayer.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        local bp = World.GetBackpack()
        local tool = (char and char:FindFirstChild("Portal-Portal")) or (bp and bp:FindFirstChild("Portal-Portal"))
        if not hum or not tool then return false end
        hum:EquipTool(tool)
        local mainGui = World.GetMainGui()
        local gateway = mainGui and mainGui:FindFirstChild("Gateway")
        if not gateway then return false end
        VirtualInputManager:SendKeyEvent(true, "C", false, game)
        VirtualInputManager:SendKeyEvent(false, "C", false, game)
        local deadline = tick() + 2.5
        repeat task.wait(0.1) until gateway.Visible or tick() > deadline
        if not gateway.Visible then return false end
        local mc = gateway:FindFirstChild("MainContent")
        local btn = mc and mc:FindFirstChild("ScrollingFrame") and mc.ScrollingFrame:FindFirstChild(tostring(anchorName))
        if btn and type(getconnections) == "function" then
            for _, conn in pairs(getconnections(btn.MouseButton1Click)) do
                pcall(conn.Function)
            end
            return true
        end
        return false
    end

    function Nav.TeleToTempleOfTime()
        local char = LocalPlayer.Character
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        if not hrp or not hum or hum.Health <= 0 then return false end
        local doorCF = CFrame.new(3032.78, 2280.85, -7325.48)
        if (hrp.Position - doorCF.Position).Magnitude >= 8 then
            Nav.PlayToTargetTween(hrp, doorCF, Nav.RouteConfig.TweenSpeed, 8, false)
            return false
        end
        if (World.CommF("RaceV4Progress", "Check") or 0) < 2 then return false end
        local map = World.GetMap()
        local stash = ReplicatedStorage:FindFirstChild("MapStash")
        local temple = stash and stash:FindFirstChild("Temple of Time")
        if temple and map then
            temple:SetAttribute("ClientBorrowed", true)
            temple.Parent = map
        end
        local ok = pcall(function()
            World.CommF("RaceV4Progress", "Teleport")
        end)
        if not ok and temple and map and temple.Parent == map and stash then
            temple:SetAttribute("ClientBorrowed", nil)
            temple.Parent = stash
        end
        return ok
    end

    function Nav.ToTarget(targetCF, instantShort)
        if typeof(targetCF) ~= "CFrame" then return end
        local char = LocalPlayer.Character
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        if not hrp or not hum or hum.Health <= 0 or TweenManager.EntranceInFlight then return end

        TweenManager.LastCall = tick()
        if hum.Sit then
            TweenManager.CancelCurrent()
            hum.Jump = true
            task.wait(0.1)
            hrp.CFrame = hrp.CFrame * CFrame.new(0, 8, 0)
            return
        end

        Nav.EnsureFloatForce(hrp)
        local dist = (targetCF.Position - hrp.Position).Magnitude

        -- Low HP retreat or skill-dodge vertical offset
        local dodging = Settings["Auto Dodge Skill Mobs"] and tick() < TweenManager.DodgeActiveUntil
        if Settings["Teleport Y"] then
            local pct = tonumber(Settings["% Health Player"]) or 40
            if (hum.Health / math.max(hum.MaxHealth, 1)) < (pct / 100) then
                TweenManager.LowHealthRetreat = true
            elseif (hum.Health / math.max(hum.MaxHealth, 1)) > 0.8 then
                TweenManager.LowHealthRetreat = false
            end
        else
            TweenManager.LowHealthRetreat = false
        end

        if not dodging and not TweenManager.LowHealthRetreat then
            local shortRange = instantShort and 8 or 50
            if dist < shortRange then
                TweenManager.CancelTweenOnly()
                markTeleporting()
                hrp.CFrame = targetCF
                return
            end
        end

        -- Sea 3 special interior shortcuts (CakeLoaf BigMirror, Submerged Island, Temple of Time)
        if World.IsSea3 and not World.IsDungeonPlace then
            local templeExit = Vector3.new(28609.39, 14896.53, 106.42)
            if (targetCF.Position - templeExit).Magnitude > 3000 and (templeExit - hrp.Position).Magnitude <= 3000 then
                Nav.PlayToTargetTween(hrp, CFrame.new(templeExit), 350, 8, false)
                if (templeExit - hrp.Position).Magnitude < 8 then
                    World.CommF("RaceV4Progress", "Check")
                    World.CommF("RaceV4Progress", "TeleportBack")
                    TweenManager.CancelCurrent()
                end
                return
            end

            local mirrorTarget = Vector3.new(-1990.67, 4532.97, -14973.67)
            local map = World.GetMap()
            local cakeLoaf = map and map:FindFirstChild("CakeLoaf")
            local mirrorModel = cakeLoaf and cakeLoaf:FindFirstChild("BigMirror")
            local bigMirror = mirrorModel and mirrorModel:FindFirstChild("Main")
            if bigMirror and (mirrorTarget - targetCF.Position).Magnitude <= 1000 and (mirrorTarget - hrp.Position).Magnitude > 1000 then
                Nav.PlayToTargetTween(hrp, bigMirror.CFrame, 350, 8, false)
                return
            end
        end

        -- Portal-Portal C fast travel
        if Settings["Use Portal Teleport"] and dist >= 3000 and portalFruitReady() then
            local seaKey = World.IsSea1 and "Sea1" or World.IsSea2 and "Sea2" or World.IsSea3 and "Sea3"
            local anchors = seaKey and Nav.PortalAnchors[seaKey]
            if anchors then
                for name, anchorPos in pairs(anchors) do
                    if (targetCF.Position - anchorPos).Magnitude <= 2500 then
                        Nav.SetNoClip(true)
                        TweenManager.CancelTweenOnly()
                        if usePortalWarp(name) then
                            task.wait(0.8)
                            return
                        end
                    end
                end
            end
        end

        if Nav.HandlePortalBoundary(hrp, targetCF.Position) then
            return
        end

        local offsetCF = CFrame.new()
        if dodging then
            offsetCF = CFrame.new(0, 120, 0)
        elseif TweenManager.LowHealthRetreat then
            offsetCF = CFrame.new(0, tonumber(Settings["Distance Teleport Y"]) or 800, 0)
        end

        local finalCF = targetCF * offsetCF
        if (finalCF.Position - hrp.Position).Magnitude < 3 and not dodging and not TweenManager.LowHealthRetreat then
            TweenManager.CancelTweenOnly()
            hrp.CFrame = finalCF
            return
        end

        Nav.PlayToTargetTween(hrp, finalCF, Nav.RouteConfig.TweenSpeed, nil, Nav.RouteConfig.Enabled)
    end

    RealKid.Genv.toTarget = Nav.ToTarget
    RealKid.Genv.BackupTween = Nav.ToTarget

    -- Auto Dodge Skill Mobs detector
    local enemiesFolder = workspace:FindFirstChild("Enemies")
    if enemiesFolder then
        RealKid.TrackConnection(enemiesFolder.DescendantAdded:Connect(function(desc)
            if not Settings["Auto Dodge Skill Mobs"] then return end
            if desc:IsA("BasePart") or desc:IsA("ParticleEmitter") then
                local char = LocalPlayer.Character
                local hrp = char and char:FindFirstChild("HumanoidRootPart")
                if hrp and desc:IsA("BasePart") and (desc.Position - hrp.Position).Magnitude <= 45 then
                    local lname = string.lower(desc.Name)
                    if string.find(lname, "hitbox", 1, true) or string.find(lname, "blast", 1, true) or string.find(lname, "slash", 1, true) or string.find(lname, "beam", 1, true) then
                        TweenManager.DodgeActiveUntil = tick() + 1.1
                    end
                end
            end
        end))
    end

    -- Cleanup FloatForce when idle & keep SimulationRadius high so BringMob holds real server ownership
    RealKid.TrackConnection(RunService.RenderStepped:Connect(function()
        if not RealKid.IsAliveRun() then return end
        local setHidden = RealKid.Genv and RealKid.Genv.sethiddenproperty
        if type(setHidden) == "function" then
            pcall(setHidden, LocalPlayer, "SimulationRadius", 5000)
        end
        local char = LocalPlayer.Character
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        if hrp and hrp:FindFirstChild("FloatForce") and not TweenManager.currentTween and TweenManager.QuestClaimCount == 0 and not Nav.ToggleNoclip() then
            TweenManager.CancelCurrent()
        end
    end))
end

--==============================================================================
-- SECTION 4: Combat, Skills & Mob Engine (RealKid.Combat)
--==============================================================================
do
    local Combat = RealKid.Combat
    local World = RealKid.World
    local Nav = RealKid.Nav
    local Settings = RealKid.Settings
    local LocalPlayer = RealKid.Player
    local ReplicatedStorage = RealKid.GetService("ReplicatedStorage")
    local Players = RealKid.GetService("Players")
    local VirtualInputManager = RealKid.GetService("VirtualInputManager")
    local UserInputManager = RealKid.GetService("UserInputService")

    Combat.TableMobSpawn = {}
    RealKid.Genv.TableMobSpawn = Combat.TableMobSpawn

    local function indexSpawnPart(p)
        if p:IsA("Part") and not table.find(Combat.TableMobSpawn, p) then
            table.insert(Combat.TableMobSpawn, p)
        end
    end

    task.spawn(function()
        pcall(function()
            if type(getnilinstances) == "function" then
                for _, inst in ipairs(getnilinstances()) do
                    local dn = inst:GetAttribute("DisplayName")
                    if dn and string.find(dn, "Lv.", 1, true) then
                        indexSpawnPart(inst)
                    end
                end
            end
        end)
        pcall(function()
            local wo = workspace:FindFirstChild("_WorldOrigin")
            local spawns = wo and wo:FindFirstChild("EnemySpawns")
            if spawns then
                for _, inst in ipairs(spawns:GetChildren()) do
                    indexSpawnPart(inst)
                end
            end
        end)
    end)

    function Combat.EquipTool(toolName)
        if not toolName then return end
        local char = LocalPlayer.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        local bp = LocalPlayer:FindFirstChild("Backpack")
        if not hum or not bp or hum.Sit then return end
        local tool = bp:FindFirstChild(toolName)
        if tool then
            pcall(hum.EquipTool, hum, tool)
        end
    end

    function Combat.NameWeapon(toolTip, returnInstance)
        local function findIn(container)
            if not container then return nil end
            for _, item in ipairs(container:GetChildren()) do
                if item:IsA("Tool") and item.ToolTip == toolTip then
                    return returnInstance and item or item.Name
                end
            end
            return nil
        end
        return findIn(LocalPlayer:FindFirstChild("Backpack")) or findIn(LocalPlayer.Character)
    end

    local hitPartWhitelist = {
        RightUpperArm = true, RightLowerArm = true, RightHand = true,
        RightUpperLeg = true, RightLowerLeg = true, RightFoot = true,
        LeftUpperArm = true, LeftLowerArm = true, LeftHand = true,
        LeftUpperLeg = true, LeftLowerLeg = true, LeftFoot = true,
        UpperTorso = true, LowerTorso = true, Head = true,
    }

    function Combat.GetBladeHits(char, roots, range, includePlayers)
        local hits = {}
        if not char or not roots or not roots[1] then return hits end
        local originPos = roots[1].Position
        local containers = { workspace:FindFirstChild("Enemies") }
        if includePlayers then
            table.insert(containers, workspace:FindFirstChild("Characters"))
        end
        for _, cont in ipairs(containers) do
            if cont then
                for _, model in ipairs(cont:GetChildren()) do
                    if model ~= char and model:FindFirstChild("HumanoidRootPart") then
                        local hrp = model.HumanoidRootPart
                        local adjRange = Players:GetPlayerFromCharacter(model) and (range / 1.5) or range
                        if (hrp.Position - originPos).Magnitude < (10 + adjRange + hrp.Size.X / 2) then
                            for _, part in ipairs(model:GetChildren()) do
                                if part:IsA("BasePart") and (part.Position - originPos).Magnitude <= (adjRange + hrp.Size.X / 2) then
                                    table.insert(hits, part)
                                end
                            end
                        end
                    end
                end
            end
        end
        return hits
    end

    local combatUtilCache = nil
    local function getCombatUtil()
        if combatUtilCache then return combatUtilCache end
        pcall(function()
            combatUtilCache = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("CombatUtil"))
        end)
        return combatUtilCache
    end

    function Combat.AttackAOE(range, includePlayers)
        local char = LocalPlayer.Character
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        if not hrp then return nil end
        local cu = getCombatUtil()
        local rawHits = Combat.GetBladeHits(char, { hrp }, range or 80, includePlayers)
        local out, seen = {}, {}
        for _, part in ipairs(rawHits) do
            local rig = cu and cu:GetRigOfHitPart(part) or part.Parent
            if rig and not seen[rig] and hitPartWhitelist[part.Name] and rig ~= char then
                local vuln = (not cu) or cu:IsVulnerable(rig)
                if vuln then
                    seen[rig] = true
                    table.insert(out, { rig, part })
                end
            end
        end
        return (#out > 0) and out or nil
    end

    local comboIndex = 0
    function Combat.AttackFunction(range, fallbackTarget)
        local char = LocalPlayer.Character
        local stun = char and char:FindFirstChild("Stun")
        if stun and stun.Value ~= 0 then return end
        local regAtk = World.GetNetRemote("RE/RegisterAttack")
        local regHit = World.GetNetRemote("RE/RegisterHit")
        if not regAtk or not regHit then return end

        local atkRange = range or 75
        local targets = Combat.AttackAOE(atkRange, false)
        if (not targets or #targets == 0) and fallbackTarget and World.IsMobAlive(fallbackTarget) then
            local hrp = char and char:FindFirstChild("HumanoidRootPart")
            local tRoot = fallbackTarget:FindFirstChild("HumanoidRootPart")
            if hrp and tRoot and (hrp.Position - tRoot.Position).Magnitude <= (atkRange + 15) then
                local hitPart = fallbackTarget:FindFirstChild("Head")
                    or fallbackTarget:FindFirstChild("UpperTorso")
                    or tRoot
                targets = { { fallbackTarget, hitPart } }
            end
        end
        if not targets or #targets == 0 then return end

        local primary = table.remove(targets, 1)
        if Settings["Attack No Animation "] ~= false then
            regAtk:FireServer(0)
            regHit:FireServer(primary[2], targets)
            return
        end

        local tool = char:FindFirstChildOfClass("Tool")
        local hum = char:FindFirstChildOfClass("Humanoid")
        local cu = getCombatUtil()
        if tool and hum and cu then
            local ok = pcall(function()
                local anims = cu:GetMovesetAnimCache(hum)
                local wName = cu:GetWeaponName(tool)
                local wData = cu:GetWeaponData(wName)
                if anims and wData and cu:CanAttack(char, wData.WeaponType) then
                    comboIndex = (comboIndex % #wData.Moveset.Basic) + 1
                    local track = anims[cu:GetPureWeaponName(wName) .. "-basic" .. comboIndex]
                    local mult = track:GetAttribute("SpeedMult") or 1
                    regAtk:FireServer(track.Length / mult)
                    regHit:FireServer(primary[2], targets)
                    track:Play(0.1, 1, mult)
                else
                    regAtk:FireServer(0.15)
                    regHit:FireServer(primary[2], targets)
                end
            end)
            if not ok then
                regAtk:FireServer(0.15)
                regHit:FireServer(primary[2], targets)
            end
        else
            regAtk:FireServer(0.15)
            regHit:FireServer(primary[2], targets)
        end
    end

    function Combat.AttackSuperTrial()
        local char = LocalPlayer.Character
        local stun = char and char:FindFirstChild("Stun")
        if stun and stun.Value ~= 0 then return end
        local targets = Combat.AttackAOE(80, true)
        if not targets or #targets == 0 then return end
        local regAtk = World.GetNetRemote("RE/RegisterAttack")
        local regHit = World.GetNetRemote("RE/RegisterHit")
        if regAtk and regHit then
            local primary = table.remove(targets, 1)
            regAtk:FireServer(0)
            regHit:FireServer(primary[2], targets)
        end
    end
    RealKid.Genv.AttackFunctionnhungSuperTrial = Combat.AttackSuperTrial

    local lastFruitTap = 0
    function Combat.UseFruitM1(target, aim2, isBoat)
        local char = LocalPlayer.Character
        local myRoot = char and (char.PrimaryPart or char:FindFirstChild("HumanoidRootPart"))
        if not myRoot or not target then return false end
        local targetPart = target:IsA("BasePart") and target or target.PrimaryPart or target:FindFirstChild("HumanoidRootPart") or target:FindFirstChild("Engine")
        if not targetPart then return false end

        local toolName = Combat.NameWeapon("Blox Fruit")
        local tool = toolName and char:FindFirstChild(toolName)
        if not tool then return false end

        local lcr = tool:FindFirstChild("LeftClickRemote")
        local rf = tool:FindFirstChild("RemoteFunction")
        local re = tool:FindFirstChild("RemoteEvent")
        if not lcr and rf then
            if re then pcall(re.FireServer, re, targetPart.Position) end
            pcall(rf.InvokeServer, rf, "TAP")
            return true
        end
        if not lcr then return false end

        local now = os.clock()
        if (now - lastFruitTap) < 0.06 then return true end
        lastFruitTap = now

        if string.find(tool.Name, "Leopard", 1, true) or string.find(tool.Name, "Mammoth", 1, true) or string.find(tool.Name, "Dough", 1, true) then
            local regAtk = World.GetNetRemote("RE/RegisterAttack")
            local regHit = World.GetNetRemote("RE/RegisterHit")
            if regAtk and regHit then
                regAtk:FireServer(0.4)
                regHit:FireServer(targetPart, { { target, targetPart } })
                return true
            end
        end

        local dir = (targetPart.Position - myRoot.Position)
        if dir.Magnitude > 0 then
            pcall(lcr.FireServer, lcr, dir.Unit, 1)
            if aim2 and typeof(aim2) == "Vector3" then
                pcall(lcr.FireServer, lcr, (aim2 - myRoot.Position).Unit, 1)
            end
        end
        return true
    end
    RealKid.Genv.UseFruitM1 = Combat.UseFruitM1

    local function stepLCGValidator(attackFn)
        if type(debug) ~= "table" or type(debug.getupvalue) ~= "function" or type(debug.setupvalue) ~= "function" then
            return nil, nil
        end
        local u16 = debug.getupvalue(attackFn, 16)
        local u14 = debug.getupvalue(attackFn, 14)
        local u17 = debug.getupvalue(attackFn, 17)
        local u18 = debug.getupvalue(attackFn, 18)
        local u15 = debug.getupvalue(attackFn, 15)
        local u13 = debug.getupvalue(attackFn, 13)
        local u19 = debug.getupvalue(attackFn, 19)
        local combined = ((u15 * u14 + u13 * u16) % u17 * u17 + u13 * u14) % u18
        local hi = math.floor(combined / u17)
        local cnt = u19 + 1
        debug.setupvalue(attackFn, 15, hi)
        debug.setupvalue(attackFn, 13, combined - hi * u17)
        debug.setupvalue(attackFn, 19, cnt)
        return math.floor(combined / u18 * 16777215), cnt
    end

    local nextDragonStormShot = 0
    function Combat.SpamGunDragonStorm(targetPart, fastMode)
        if not targetPart then return end
        local char = LocalPlayer.Character
        local gun = char and char:FindFirstChild("Dragonstorm")
        if not gun then return end
        local cu = getCombatUtil()
        if cu and cu:IsGunReloading(gun) then return end
        if not fastMode and os.clock() < nextDragonStormShot then return end

        pcall(function()
            local cc = require(ReplicatedStorage.Controllers.CombatController)
            local gunFn = debug.getupvalues(cc.Attack)[9]
            if type(gunFn) == "function" then
                local v1, v2 = stepLCGValidator(gunFn)
                if v1 and v2 then
                    ReplicatedStorage.Remotes.Validator2:FireServer(v1, v2)
                    local shootEv = World.GetNetRemote("RE/ShootGunEvent")
                    if shootEv then
                        shootEv:FireServer(targetPart.Position, { targetPart })
                    end
                    nextDragonStormShot = os.clock() + 0.08
                end
            end
        end)
    end

    function Combat.ShootM1(target, weaponName)
        task.spawn(function()
            local char = LocalPlayer.Character
            weaponName = weaponName or Combat.NameWeapon("Gun")
            local gun = char and weaponName and char:FindFirstChild(weaponName)
            if not gun then return end
            local targetPart = typeof(target) == "Instance" and (target:IsA("BasePart") and target or target:FindFirstChild("HumanoidRootPart") or target.PrimaryPart)
            if not targetPart then return end
            if weaponName == "Dragonstorm" then
                Combat.SpamGunDragonStorm(targetPart, false)
                return
            end
            pcall(function()
                local cc = require(ReplicatedStorage.Controllers.CombatController)
                local gunFn = debug.getupvalues(cc.Attack)[9]
                if type(gunFn) ~= "function" then return end
                local targetTbl
                for _, uv in ipairs(debug.getupvalues(gunFn)) do
                    if type(uv) == "table" and type(rawget(uv, "getTargetInfo")) == "function" then
                        targetTbl = uv
                        break
                    end
                end
                if not targetTbl then return end
                local orig = targetTbl.getTargetInfo
                targetTbl.getTargetInfo = function() return { Part = targetPart } end
                local fakeInp = {
                    UserInputType = (UserInputManager.TouchEnabled and not UserInputManager.MouseEnabled) and Enum.UserInputType.Touch or Enum.UserInputType.MouseButton1,
                    Position = Vector3.zero,
                }
                pcall(gunFn, gun, fakeInp)
                targetTbl.getTargetInfo = orig
            end)
        end)
    end

    function Combat.ClickM1(target, extendedRange, weaponOverride)
        if not target or not World.IsMobAlive(target) then return end
        local char = LocalPlayer.Character
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        if not hrp then return end
        local dist = (hrp.Position - target.HumanoidRootPart.Position).Magnitude
        if dist > (extendedRange and 250 or 75) then return end
        RealKid.Genv.SmartMob = target

        local activeWeapon = weaponOverride or Settings["Select Weapon"] or "Melee"
        Combat.EquipTool(Combat.NameWeapon(activeWeapon))
        if activeWeapon == "Blox Fruit" and Combat.UseFruitM1(target) then
            return
        end
        Combat.AttackFunction(extendedRange and 250 or 75, target)
    end

    function Combat.DetectMob(nameOrTable)
        local enemies = workspace:FindFirstChild("Enemies")
        local char = LocalPlayer.Character
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        if not enemies or not hrp then return nil end
        local best, bestDist = nil, math.huge
        for _, mob in ipairs(enemies:GetChildren()) do
            local match = (type(nameOrTable) == "table") and table.find(nameOrTable, mob.Name) or (mob.Name == nameOrTable)
            if match and not mob:FindFirstChild("Ignored") and World.IsMobAlive(mob) then
                local d = (mob.HumanoidRootPart.Position - hrp.Position).Magnitude
                if d < bestDist then
                    bestDist = d
                    best = mob
                end
            end
        end
        return best
    end

    function Combat.CheckNameBoss(nameOrTable)
        for _, cont in ipairs({ ReplicatedStorage, workspace:FindFirstChild("Enemies") }) do
            if cont then
                for _, mob in ipairs(cont:GetChildren()) do
                    local match = (type(nameOrTable) == "table") and table.find(nameOrTable, mob.Name) or (mob.Name == nameOrTable)
                    if match and World.IsMobAlive(mob) then
                        return mob
                    end
                end
            end
        end
        return nil
    end

    function Combat.DetectMobAura(maxDist)
        local radius = tonumber(maxDist) or tonumber(Settings["Distance Farm Aura"]) or 300
        local enemies = workspace:FindFirstChild("Enemies")
        local char = LocalPlayer.Character
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        if not enemies or not hrp then return nil end
        local best = nil
        for _, mob in ipairs(enemies:GetChildren()) do
            if not mob:FindFirstChild("Ignored") and World.IsMobAlive(mob) then
                local d = (mob.HumanoidRootPart.Position - hrp.Position).Magnitude
                if d < radius then
                    radius = d
                    best = mob
                end
            end
        end
        return best
    end

    function Combat.DetectPartSpawnMob(mobName, ignoreFlag)
        local cleanTarget = string.gsub(tostring(mobName or ""), " %p?Lv%.? %d+%p?", "")
        local function checkList(list)
            for _, p in ipairs(list) do
                if p:IsA("BasePart") then
                    local cleanName = string.gsub(p.Name, " %p?Lv%.? %d+%p?", "")
                    if (p.Name == mobName or cleanName == cleanTarget) and (not ignoreFlag or not p:FindFirstChild("Ignored")) then
                        return p
                    end
                end
            end
            return nil
        end
        local found = checkList(Combat.TableMobSpawn)
        if found then return found end
        local wo = workspace:FindFirstChild("_WorldOrigin")
        local spawns = wo and wo:FindFirstChild("EnemySpawns")
        if spawns then
            found = checkList(spawns:GetChildren())
            if found then indexSpawnPart(found); return found end
        end
        return nil
    end

    function Combat.GetCenter(mobName)
        local cleanTarget = string.gsub(tostring(mobName or ""), " %p?Lv%.? %d+%p?", "")
        local sum, cnt = Vector3.zero, 0
        for _, p in ipairs(Combat.TableMobSpawn) do
            if p:IsA("BasePart") then
                local cleanName = string.gsub(p.Name, " %p?Lv%.? %d+%p?", "")
                if p.Name == mobName or cleanName == cleanTarget then
                    sum = sum + p.Position
                    cnt = cnt + 1
                end
            end
        end
        if cnt > 0 then
            return CFrame.new(sum / cnt)
        end
        return nil
    end

    function Combat.TeleportSpawnMob(nameOrTable)
        local char = LocalPlayer.Character
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        local list = (type(nameOrTable) == "table") and nameOrTable or { nameOrTable }
        local visitedAny = false
        for _, n in ipairs(list) do
            local sp = Combat.DetectPartSpawnMob(n, true)
            if sp then
                visitedAny = true
                if hrp and (sp.Position - hrp.Position).Magnitude <= 55 then
                    local tag = Instance.new("IntValue")
                    tag.Name = "Ignored"
                    tag.Parent = sp
                    task.delay(8, function()
                        if tag and tag.Parent then tag:Destroy() end
                    end)
                else
                    Nav.ToTarget(sp.CFrame * CFrame.new(0, 26, 0))
                    return true
                end
            end
        end
        -- All spawns visited and empty: reset Ignored tags to start next cycle
        if not visitedAny then
            for _, sp2 in ipairs(Combat.TableMobSpawn) do
                if sp2:FindFirstChild("Ignored") then sp2.Ignored:Destroy() end
            end
        end
        return visitedAny
    end

    local function isNetworkOwnerNear(pos)
        local chars = workspace:FindFirstChild("Characters")
        if not chars then return true end
        for _, c in ipairs(chars:GetChildren()) do
            if c.Name ~= LocalPlayer.Name and c:FindFirstChild("HumanoidRootPart") and (c.HumanoidRootPart.Position - pos).Magnitude <= 300 then
                return false
            end
        end
        return true
    end

    local monitoredBringHealth = setmetatable({}, { __mode = "k" })
    function Combat.BringMob(targetMob)
        if Settings["Bring Mob"] == false or not targetMob or not World.IsMobAlive(targetMob) then return end
        local char = LocalPlayer.Character
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        if not hrp then return end

        local setHidden = RealKid.Genv and RealKid.Genv.sethiddenproperty
        if type(setHidden) == "function" then
            pcall(setHidden, LocalPlayer, "SimulationRadius", 5000)
        end

        -- Always anchor around the live targetMob position so brought mobs never drift out of attack range
        local anchorCF = targetMob.HumanoidRootPart.CFrame
        local maxCount = tonumber(Settings["Bring Mob Count"]) or 3
        local bringRange = (maxCount > 2) and 350 or 220
        if World.GetRace() == "Cyborg" and char:FindFirstChild("RaceTransformed") and char.RaceTransformed.Value then
            bringRange, maxCount = 300, 6
        end

        local list = { targetMob }
        local enemies = workspace:FindFirstChild("Enemies")
        if enemies then
            for _, mob in ipairs(enemies:GetChildren()) do
                if mob ~= targetMob and mob.Name == targetMob.Name and not mob:FindFirstChild("Ignored") and World.IsMobAlive(mob) then
                    if isNetworkOwnerNear(mob.HumanoidRootPart.Position) and (mob.HumanoidRootPart.Position - anchorCF.Position).Magnitude <= bringRange and #list < maxCount then
                        table.insert(list, mob)
                    end
                end
            end
        end

        if #list >= 1 and (hrp.Position - anchorCF.Position).Magnitude <= 85 and isNetworkOwnerNear(hrp.Position) then
            for _, mob in ipairs(list) do
                for _, part in ipairs(mob:GetDescendants()) do
                    if part:IsA("BasePart") then part.CanCollide = false end
                end
                if mob ~= targetMob and isNetworkOwnerNear(mob.HumanoidRootPart.Position) then
                    pcall(function()
                        mob.HumanoidRootPart.AssemblyLinearVelocity = Vector3.zero
                        mob.HumanoidRootPart.AssemblyAngularVelocity = Vector3.zero
                        mob.HumanoidRootPart.CFrame = anchorCF * CFrame.new(math.random(-2, 2), 0, math.random(-2, 2))
                    end)
                end
                -- Watchdog for stalled/ghost mobs: if health never drops in 2.2s, mark Ignored & reset position
                local hum = mob:FindFirstChildWhichIsA("Humanoid")
                if hum and not monitoredBringHealth[mob] then
                    monitoredBringHealth[mob] = true
                    local startHp = hum.Health
                    task.delay(2.2, function()
                        monitoredBringHealth[mob] = nil
                        if mob.Parent and hum.Parent and hum.Health > 0 and hum.Health >= startHp and not mob:FindFirstChild("Ignored") then
                            pcall(function()
                                mob.HumanoidRootPart.CFrame = mob.WorldPivot
                            end)
                            local tag = Instance.new("IntValue")
                            tag.Name = "Ignored"
                            tag.Parent = mob
                            task.delay(10, function()
                                if tag and tag.Parent then tag:Destroy() end
                            end)
                        end
                    end)
                end
            end
        end
    end

    local skillRunning = false
    function Combat.CheckReadySkill(tool, selectedMap)
        if not tool or type(selectedMap) ~= "table" then return nil end
        local mainGui = World.GetMainGui()
        local skillsGui = mainGui and mainGui:FindFirstChild("Skills")
        local toolSkills = skillsGui and skillsGui:FindFirstChild(tool.Name)
        if not toolSkills then return nil end
        for _, child in ipairs(toolSkills:GetChildren()) do
            if child:IsA("Frame") and child.Name ~= "Template" then
                local title = child:FindFirstChild("Title")
                local cd = child:FindFirstChild("Cooldown")
                if title and cd and not string.find(title.Text, "Transformation", 1, true) and selectedMap[child.Name] then
                    if title.TextColor3 == Color3.new(1, 1, 1) and (cd.Size == UDim2.new(0, 0, 1, -1) or cd.Size == UDim2.new(1, 0, 1, -1)) then
                        local hold = tonumber(Settings["Skill " .. child.Name .. " " .. tool.ToolTip]) or 0.5
                        return child.Name, hold
                    end
                end
            end
        end
        return nil
    end

    function Combat.AutoAllSkill(targetPos)
        if skillRunning then return end
        local char = LocalPlayer.Character
        if not char then return end
        if targetPos then
            RealKid.Genv.AimPos = targetPos
        end
        for _, category in ipairs({ "Melee", "Sword", "Gun", "Blox Fruit" }) do
            local tool = Combat.NameWeapon(category, true)
            if tool then
                local skillKey, holdTime = Combat.CheckReadySkill(tool, Settings["Select Skills " .. category])
                if skillKey then
                    skillRunning = true
                    task.spawn(function()
                        pcall(function()
                            Combat.EquipTool(tool.Name)
                            task.wait(0.05)
                            if char:FindFirstChild(tool.Name) then
                                VirtualInputManager:SendKeyEvent(true, skillKey, false, game)
                                if Settings["Use skill fast dont hold"] then
                                    task.wait(0.05)
                                else
                                    task.wait(holdTime)
                                end
                                VirtualInputManager:SendKeyEvent(false, skillKey, false, game)
                            end
                        end)
                        skillRunning = false
                    end)
                    return
                end
            end
        end
    end

    function Combat.FarmMastery(mob)
        if not mob or not World.IsMobAlive(mob) then return end
        RealKid.Genv.AimPos = mob.HumanoidRootPart.CFrame

        if Settings["Auto Farm Mastery 600 Sword In Inventory"] and RealKid.Genv.__BF_MasterySword then
            Combat.EquipTool(RealKid.Genv.__BF_MasterySword)
            Combat.ClickM1(mob, false, "Sword")
            return
        end

        if Settings["Farm Mastery"] then
            local hum = mob:FindFirstChildOfClass("Humanoid")
            local hpThreshold = (tonumber(Settings["Health %"]) or 40) / 100
            if hum and (hum.Health / math.max(hum.MaxHealth, 1)) > hpThreshold then
                Combat.ClickM1(mob, false)
                return
            end
            local method = Settings["Select Method Farm Mastery"] or "Blox Fruit"
            local tool = Combat.NameWeapon(method, true)
            if tool then
                Combat.EquipTool(tool.Name)
                if method == "Gun" then
                    Combat.ShootM1(mob, tool.Name)
                end
                local skillKey, holdTime = Combat.CheckReadySkill(tool, Settings["Select Skills " .. method])
                if skillKey then
                    VirtualInputManager:SendKeyEvent(true, skillKey, false, game)
                    task.wait(Settings["Use skill fast dont hold"] and 0.05 or holdTime)
                    VirtualInputManager:SendKeyEvent(false, skillKey, false, game)
                elseif method == "Blox Fruit" then
                    Combat.UseFruitM1(mob)
                end
                return
            end
        end

        Combat.ClickM1(mob, false)
    end

    function Combat.TurnOnV4()
        local char = LocalPlayer.Character
        if not char then return end
        local energy = char:FindFirstChild("RaceEnergy")
        local trans = char:FindFirstChild("RaceTransformed")
        if energy and energy.Value >= 1 and trans and not trans.Value then
            local bp = World.GetBackpack()
            local awk = (bp and bp:FindFirstChild("Awakening")) or char:FindFirstChild("Awakening")
            if awk and awk:FindFirstChild("RemoteFunction") then
                pcall(awk.RemoteFunction.InvokeServer, awk.RemoteFunction, true)
            end
        end
    end
end

--==============================================================================
-- SECTION 5: Quest, Material Data & Farming Core (RealKid.Quest / RealKid.Farm)
--==============================================================================
do
    local Quest = RealKid.Quest
    local Farm = RealKid.Farm
    local World = RealKid.World
    local Nav = RealKid.Nav
    local Combat = RealKid.Combat
    local Settings = RealKid.Settings
    local LocalPlayer = RealKid.Player
    local ReplicatedStorage = RealKid.GetService("ReplicatedStorage")

    Quest.BlacklistedQuests = { "BartiloQuest", "Trainees", "MarineQuest", "CitizenQuest" }

    Quest.NameWorldMaterials = {
        Ectoplasm = { [RealKid.Genv.CheckPlaceId2] = "TravelDressrosa" },
        ["Magma Ore"] = { [RealKid.Genv.CheckPlaceId2] = "TravelDressrosa" },
        Leather = { [RealKid.Genv.CheckPlaceId] = "TravelZou" },
        ["Scrap Metal"] = { [RealKid.Genv.CheckPlaceId] = "TravelZou" },
        ["Angel Wings"] = { [RealKid.Genv.CheckPlaceId3] = "TravelMain" },
        ["Fish Tail"] = { [RealKid.Genv.CheckPlaceId] = "TravelZou" },
        ["Radioactive Material"] = { [RealKid.Genv.CheckPlaceId2] = "TravelDressrosa" },
        ["Vampire Fang"] = { [RealKid.Genv.CheckPlaceId2] = "TravelDressrosa" },
        ["Mystic Droplet"] = { [RealKid.Genv.CheckPlaceId2] = "TravelDressrosa" },
        ["Mini Tusk"] = { [RealKid.Genv.CheckPlaceId] = "TravelZou" },
        Gunpowder = { [RealKid.Genv.CheckPlaceId] = "TravelZou" },
        ["Demonic Wisp"] = { [RealKid.Genv.CheckPlaceId] = "TravelZou" },
        ["Dragon Scale"] = { [RealKid.Genv.CheckPlaceId] = "TravelZou" },
        ["Conjured Cocoa"] = { [RealKid.Genv.CheckPlaceId] = "TravelZou" },
        Bones = { [RealKid.Genv.CheckPlaceId] = "TravelZou" },
    }

    Quest.NameMaterials = {
        Ectoplasm = { "Ship Deckhand", "Ship Engineer", "Ship Steward", "Ship Officer", "Cursed Captain" },
        ["Magma Ore"] = { "Lava Pirate", "Magma Ninja" },
        Leather = { "Jungle Pirate", "Musketeer Pirate" },
        ["Scrap Metal"] = { "Jungle Pirate" },
        ["Angel Wings"] = { "God's Guard", "Shanda", "Royal Squad", "Royal Soldier" },
        ["Fish Tail"] = { "Fishman Raider", "Fishman Captain" },
        ["Radioactive Material"] = { "Factory Staff" },
        ["Vampire Fang"] = { "Vampire" },
        ["Mystic Droplet"] = { "Sea Soldier", "Water Fighter" },
        ["Mini Tusk"] = { "Mythological Pirate" },
        Gunpowder = { "Pistol Billionaire" },
        ["Demonic Wisp"] = { "Demonic Soul" },
        ["Dragon Scale"] = { "Dragon Crew Archer", "Dragon Crew Warrior" },
        ["Conjured Cocoa"] = { "Cocoa Warrior", "Chocolate Bar Battler" },
        Bones = { "Reborn Skeleton", "Demonic Soul", "Living Zombie", "Posessed Mummy" },
    }

    Quest.TableMaterials = {}
    for matName in pairs(Quest.NameMaterials) do
        table.insert(Quest.TableMaterials, matName)
    end
    table.sort(Quest.TableMaterials)

    local questsModule, guideModule
    local function getQuestModules()
        if not questsModule then
            pcall(function() questsModule = require(ReplicatedStorage:WaitForChild("Quests")) end)
        end
        if not guideModule then
            pcall(function() guideModule = require(ReplicatedStorage:WaitForChild("GuideModule")) end)
        end
        return questsModule, guideModule
    end

    Quest.QuestPoints = {}
    function Quest.BuildQuestPoints()
        local qMod, gMod = getQuestModules()
        if not qMod or not gMod or not gMod.Data or not gMod.Data.NPCList then return end
        local lvlToName = {}
        for qName, qEntries in pairs(qMod) do
            if qName ~= "MarineQuest" then
                for _, entry in pairs(qEntries) do
                    if entry.LevelReq then
                        lvlToName[entry.LevelReq] = qName
                    end
                end
            end
        end
        Quest.QuestPoints = {}
        for npcModel, npcInfo in pairs(gMod.Data.NPCList) do
            if npcInfo.Levels and npcModel.Parent and npcModel.Parent.Name ~= "Marine Leader" then
                for _, lv in pairs(npcInfo.Levels) do
                    local qn = lvlToName[lv]
                    if qn and not Quest.QuestPoints[qn] then
                        Quest.QuestPoints[qn] = CFrame.new(npcInfo.Position)
                    end
                end
            end
        end
        Quest.QuestPoints.SkyExp1Quest = CFrame.new(-7857.28516, 5544.34033, -382.321503)
        RealKid.Genv.questpoint = Quest.QuestPoints
    end

    local lastQuestClaimedAt = 0
    local questSeenUntil = 0
    local lastAcceptedQuestInfo = nil

    local function getActiveQuestData()
        local _, gMod = getQuestModules()
        local qd = gMod and gMod.Data and gMod.Data.QuestData
        if type(qd) ~= "table" or next(qd) == nil then
            return nil, nil, 0
        end
        if type(qd.Task) == "table" then
            local mobName, remaining = next(qd.Task)
            if mobName ~= nil and (tonumber(remaining) or 1) > 0 then
                return qd, tostring(mobName), tonumber(remaining) or 1
            end
        end
        -- QuestData is non-empty table even if Task key differs in newer updates
        return qd, nil, 1
    end

    function Quest.GetQuestText()
        local pg = LocalPlayer:FindFirstChild("PlayerGui")
        if not pg then return "" end
        local mainGui = pg:FindFirstChild("Main") or pg:FindFirstChild("Main (minimal)")
        local mainQuest = mainGui and mainGui:FindFirstChild("Quest")
        if mainQuest and mainQuest.Visible then
            local container = mainQuest:FindFirstChild("Container")
            local title = container
                and container:FindFirstChild("QuestTitle")
                and container.QuestTitle:FindFirstChild("Title")
            if title and title.Text ~= "" then
                return title.Text
            end
            for _, d in ipairs(mainQuest:GetDescendants()) do
                if d:IsA("TextLabel") and d.Visible and d.Text ~= "" then
                    return d.Text
                end
            end
        end
        local tracked = pg:FindFirstChild("TrackedQuestFrame")
        if tracked then
            local isEnabled = (not tracked:IsA("ScreenGui") or tracked.Enabled)
                and (not tracked:IsA("GuiObject") or tracked.Visible)
            if isEnabled then
                local fr = tracked:FindFirstChild("Frame")
                if fr and fr.Visible then
                    local hdr = fr:FindFirstChild("header")
                    if hdr then
                        if (hdr:IsA("TextLabel") or hdr:IsA("TextButton")) and hdr.Text ~= "" then
                            return hdr.Text
                        end
                        for _, d in ipairs(hdr:GetDescendants()) do
                            if d:IsA("TextLabel") and d.Text ~= "" then
                                return d.Text
                            end
                        end
                    end
                end
                local parts = {}
                for _, d in ipairs(tracked:GetDescendants()) do
                    if d:IsA("TextLabel") and d.Visible and d.Text ~= "" then
                        table.insert(parts, d.Text)
                    end
                end
                if #parts > 0 then
                    return table.concat(parts, " ")
                end
            end
        end
        return ""
    end

    local function hasRealQuest()
        local qd = getActiveQuestData()
        if qd then return true end
        return Quest.GetQuestText() ~= ""
    end

    function Quest.HasActiveQuest()
        if hasRealQuest() then
            questSeenUntil = os.clock() + 1.5
            return true
        end
        -- Only keep brief flicker buffer AFTER a real quest was already observed
        if os.clock() < questSeenUntil then
            return true
        end
        lastAcceptedQuestInfo = nil
        return false
    end

    function Quest.GetBestQuestForLevel(level)
        local qMod, gMod = getQuestModules()
        level = level or World.GetLevel()

        local _, activeMob = getActiveQuestData()
        local qText = Quest.GetQuestText()

        if World.IsSea2 and level >= 1450 then
            return { Level = 1450, QuestName = "ForgottenQuest", Id = 2, Mob = activeMob or "Water Fighter", Pos = Quest.QuestPoints.ForgottenQuest or CFrame.new(-3054, 237, -10148) }
        end
        if World.IsSea1 and level >= 700 then
            return { Level = 625, QuestName = "FountainQuest", Id = 2, Mob = activeMob or "Galley Captain", Pos = Quest.QuestPoints.FountainQuest or CFrame.new(5259, 38, 4050) }
        end

        if qMod and gMod and gMod.Data and gMod.Data.NPCList then
            local best, bestLv = nil, 0
            local activeMatch = nil
            for _, npcInfo in pairs(gMod.Data.NPCList) do
                if npcInfo.Levels and not table.find(Quest.BlacklistedQuests, npcInfo.InternalQuestName) then
                    local qTable = qMod[npcInfo.InternalQuestName]
                    if qTable then
                        for qId, reqLv in pairs(npcInfo.Levels) do
                            local entry = qTable[qId]
                            if entry and entry.LevelReq == reqLv and entry.Task then
                                local mobName, mobCount = next(entry.Task)
                                if activeMob and mobName == activeMob then
                                    activeMatch = {
                                        Level = reqLv,
                                        Name = npcInfo.NPCName,
                                        QuestName = npcInfo.InternalQuestName,
                                        Pos = npcInfo.Position,
                                        Id = qId,
                                        Mob = mobName,
                                    }
                                elseif (not activeMatch) and qText ~= "" and mobName and string.find(qText, mobName, 1, true) then
                                    activeMatch = {
                                        Level = reqLv,
                                        Name = npcInfo.NPCName,
                                        QuestName = npcInfo.InternalQuestName,
                                        Pos = npcInfo.Position,
                                        Id = qId,
                                        Mob = mobName,
                                    }
                                end
                                if mobCount and mobCount > 1 and reqLv <= level and reqLv >= bestLv then
                                    bestLv = reqLv
                                    best = {
                                        Level = reqLv,
                                        Name = npcInfo.NPCName,
                                        QuestName = npcInfo.InternalQuestName,
                                        Pos = npcInfo.Position,
                                        Id = qId,
                                        Mob = mobName,
                                    }
                                end
                            end
                        end
                    end
                end
            end
            if activeMatch then return activeMatch end
            if lastAcceptedQuestInfo and Quest.HasActiveQuest() then
                return lastAcceptedQuestInfo
            end
            if best then return best end
        end

        -- Fallback Sea 1 starter
        return { Level = 1, QuestName = "BanditQuest1", Id = 1, Mob = activeMob or "Bandit", Pos = CFrame.new(1059, 15, 1550) }
    end

    function Quest.TakeQuest(questInfo)
        questInfo = questInfo or Quest.GetBestQuestForLevel()
        if not questInfo or not questInfo.Pos then return false end
        if Quest.HasActiveQuest() then return true end
        local char = LocalPlayer.Character
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        if not hrp or not hum or hum.Health <= 0 then return false end

        local targetPos = (typeof(questInfo.Pos) == "CFrame") and questInfo.Pos.Position or questInfo.Pos
        if (targetPos - hrp.Position).Magnitude <= 10 then
            Nav.TweenManager.CancelTweenOnly()
            Nav.EnsureFloatForce(hrp)
            Nav.TweenManager.QuestClaimCount = Nav.TweenManager.QuestClaimCount + 1
            -- Stand still briefly so Blox Fruits server accepts StartQuest
            task.wait(0.8)
            if hasRealQuest() then
                questSeenUntil = os.clock() + 1.5
                lastAcceptedQuestInfo = questInfo
                Nav.TweenManager.QuestClaimCount = math.max(0, Nav.TweenManager.QuestClaimCount - 1)
                return true
            end
            for _ = 1, 2 do
                if not RealKid.IsAliveRun() or hum.Health <= 0 then break end
                pcall(function()
                    World.CommF("StartQuest", tostring(questInfo.QuestName), questInfo.Id)
                end)
                local deadline = os.clock() + 1.2
                while os.clock() < deadline do
                    if hasRealQuest() then
                        questSeenUntil = os.clock() + 1.5
                        lastAcceptedQuestInfo = questInfo
                        Nav.TweenManager.QuestClaimCount = math.max(0, Nav.TweenManager.QuestClaimCount - 1)
                        return true
                    end
                    task.wait(0.1)
                end
            end
            Nav.TweenManager.QuestClaimCount = math.max(0, Nav.TweenManager.QuestClaimCount - 1)
            -- Proceed to farm target mob even if localized Quest UI is delayed
            questSeenUntil = os.clock() + 8.0
            lastAcceptedQuestInfo = questInfo
            return true
        else
            Nav.ToTarget(CFrame.new(targetPos) * CFrame.new(0, 4, 2), true)
            return false
        end
    end

    function Quest.TakeSpecialQuest(questName, questId)
        if not Quest.QuestPoints[questName] then
            Quest.BuildQuestPoints()
        end
        local pt = Quest.QuestPoints[questName]
        if not pt then return end
        local char = LocalPlayer.Character
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        if not hrp then return end
        if (pt.Position - hrp.Position).Magnitude <= 10 then
            World.CommF("StartQuest", questName, questId)
            task.wait(0.4)
        else
            Nav.ToTarget(pt * CFrame.new(0, 4, 2), true)
        end
    end

    function Combat.DetectLevelFarmMob(mobName, avoidAlcatraz)
        if not avoidAlcatraz or mobName ~= "Prisoner" then
            return Combat.DetectMob(mobName)
        end
        local ignoredPrisoners = {}
        pcall(function()
            local bmc = require(ReplicatedStorage.Controllers.BonusMomentsController)
            local alc = bmc:GetLoadedMoments()["Escape from Alcatraz"]
            if alc and alc.MiscData and alc.MiscData.Prisoners then
                for _, p in pairs(alc.MiscData.Prisoners) do
                    if p and p.Model then ignoredPrisoners[p.Model] = true end
                end
            end
        end)
        local char = LocalPlayer.Character
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        local enemies = workspace:FindFirstChild("Enemies")
        if not hrp or not enemies then return nil end
        local best, bestDist = nil, math.huge
        for _, m in ipairs(enemies:GetChildren()) do
            if m.Name == mobName and not ignoredPrisoners[m] and World.IsMobAlive(m) then
                local d = (m.HumanoidRootPart.Position - hrp.Position).Magnitude
                if d < bestDist then
                    bestDist = d
                    best = m
                end
            end
        end
        return best
    end

    local boneMobs = { "Reborn Skeleton", "Demonic Soul", "Living Zombie", "Posessed Mummy" }
    local cakeMobs = { "Baking Staff", "Head Baker", "Cake Guard", "Cookie Crafter" }
    local tyrantMobs = { "Isle Champion", "Serpent Hunter", "Skull Slayer", "Sun-kissed Warrior" }

    local function engageMob(mob)
        if not mob or not World.IsMobAlive(mob) then return end
        local yOff = tonumber(RealKid.Genv.YPosFruit) or 18
        local targetCF = mob.HumanoidRootPart.CFrame * CFrame.new(0, yOff, 0)
        Nav.ToTarget(targetCF)
        local char = LocalPlayer.Character
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        if hrp and (hrp.Position - mob.HumanoidRootPart.Position).Magnitude <= 75 then
            pcall(function()
                mob.HumanoidRootPart.AssemblyLinearVelocity = Vector3.zero
                mob.HumanoidRootPart.AssemblyAngularVelocity = Vector3.zero
            end)
            Combat.BringMob(mob)
            Combat.FarmMastery(mob)
            if Settings["Use Skills + M1"] then
                Combat.AutoAllSkill(mob.HumanoidRootPart.CFrame)
            end
        end
    end

    function Farm.RunTick()
        -- Pause level farm during Halloween override if configured
        if Settings["Auto Event Halloween"] and workspace:GetAttribute("HalloweenEventActive") == true then
            return
        end

        -- Priority 1: Material Farming
        if Settings["Farm Material"] and Settings["Select Material"] then
            local mat = Settings["Select Material"]
            local worldMap = Quest.NameWorldMaterials[mat]
            if worldMap and not worldMap[game.PlaceId] then
                local travelCmd = worldMap[RealKid.Genv.CheckPlaceId2] or worldMap[RealKid.Genv.CheckPlaceId3] or worldMap[RealKid.Genv.CheckPlaceId]
                if travelCmd then World.CommF(travelCmd); return end
            end
            local mobList = Quest.NameMaterials[mat]
            if mobList then
                local mob = Combat.DetectMob(mobList)
                if mob then engageMob(mob) else Combat.TeleportSpawnMob(mobList) end
            end
            return
        end

        local method = Settings["Select Method Farm"] or "Level Farm"

        -- Priority 2: Aura Farm
        if method == "Aura Farm" then
            local mob = Combat.DetectMobAura()
            if mob then engageMob(mob) end
            return
        end

        -- Priority 3: Bones Farm (Sea 3 Haunted Castle)
        if method == "Farm Bones" then
            if not World.IsSea3 then
                World.CommF("TravelZou")
                return
            end
            if Settings["Auto Quest [Katakuri/Bone/Tyrant]"] and not Quest.HasActiveQuest() then
                Quest.TakeSpecialQuest("HauntedQuest2", 1)
            end
            local mob = Combat.DetectMob(boneMobs)
            if mob then
                engageMob(mob)
            elseif not Combat.TeleportSpawnMob(boneMobs) then
                Nav.ToTarget(CFrame.new(-9509.35, 165, 5535.16))
            end
            return
        end

        -- Priority 4: Katakuri / Cake Prince Farm (Sea 3 Cake Land)
        if method == "Farm Katakuri" then
            if not World.IsSea3 then
                World.CommF("TravelZou")
                return
            end
            local boss = (not Settings["Ignore Attack Katakuri"]) and (Combat.CheckNameBoss("Cake Prince") or Combat.CheckNameBoss("Dough King"))
            if boss then
                engageMob(boss)
                return
            end
            local spawnerTxt = World.CommF("CakePrinceSpawner", true)
            if type(spawnerTxt) == "string" and string.find(spawnerTxt, "open the portal now", 1, true) then
                World.CommF("CakePrinceSpawner")
            end
            if Settings["Hop Find Katakuri"] then
                local mobCount = tonumber(string.gsub(tostring(spawnerTxt or "500"), "%D", "")) or 500
                if mobCount > 120 and not boss then
                    World.HopToRandomServer()
                    return
                end
            end
            if Settings["Auto Quest [Katakuri/Bone/Tyrant]"] and not Quest.HasActiveQuest() then
                Quest.TakeSpecialQuest("CakeQuest1", 1)
            end
            local mob = Combat.DetectMob(cakeMobs)
            if mob then
                engageMob(mob)
            else
                Nav.ToTarget(CFrame.new(-2098.97, 85, -12128.36))
            end
            return
        end

        -- Priority 5: Tyrant of the Skies Farm (Sea 3 Tiki Outpost)
        if method == "Farm Tyrant of the Skies" then
            if not World.IsSea3 then
                World.CommF("TravelZou")
                return
            end
            local boss = (not Settings["Ignore Summon and Attack Tyrant of the sky"]) and Combat.CheckNameBoss("Tyrant of the Skies")
            if boss then
                engageMob(boss)
                return
            end
            if Settings["Hop Find Less Eyes for Tyrant"] then
                local maxMiss = math.floor(tonumber(Settings["Max Missing Tyrant Eyes"]) or 0)
                if World.GetTyrantMissingEyes() > maxMiss then
                    World.HopToRandomServer()
                    return
                end
            end
            if Settings["Auto Quest [Katakuri/Bone/Tyrant]"] and not Quest.HasActiveQuest() then
                Quest.TakeSpecialQuest("TikiQuest3", 1)
            end
            if Settings["Use Cannon to Break Vases"] ~= false and World.GetTyrantMissingEyes() > 0 then
                local map = World.GetMap()
                local tiki = map and map:FindFirstChild("TikiOutpost")
                if tiki then
                    for _, desc in ipairs(tiki:GetDescendants()) do
                        if string.find(string.lower(desc.Name), "vase", 1, true) and (desc:IsA("Model") or desc:IsA("BasePart")) then
                            local hum = desc:IsA("Model") and desc:FindFirstChildOfClass("Humanoid")
                            if not hum or hum.Health > 0 then
                                local part = desc:IsA("BasePart") and desc or (desc.PrimaryPart or desc:FindFirstChildWhichIsA("BasePart"))
                                if part then
                                    Nav.ToTarget(part.CFrame * CFrame.new(0, 12, 0))
                                    local bp = World.GetBackpack()
                                    local hasCannon = (bp and bp:FindFirstChild("Cannon")) or (LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("Cannon"))
                                    if hasCannon then
                                        Combat.EquipTool("Cannon")
                                        Combat.ShootM1(part.Position)
                                    elseif desc:IsA("Model") and hum then
                                        Combat.ClickM1(desc, true)
                                    end
                                    return
                                end
                            end
                        end
                    end
                end
            end
            local mob = Combat.DetectMob(tyrantMobs)
            if mob then
                engageMob(mob)
            else
                Nav.ToTarget(CFrame.new(-16456.46, 535, 436.23))
            end
            return
        end

        -- Default: Level Farm (with smart quest selection)
        local qInfo = Quest.GetBestQuestForLevel(World.GetLevel())
        local hasQ = Quest.HasActiveQuest()
        if not hasQ then
            RealKid.Genv.__RK_FARM_DEBUG = string.format("NeedQ | %s (%s)", tostring(qInfo and qInfo.QuestName), tostring(qInfo and qInfo.Mob))
            if not Quest.TakeQuest(qInfo) then return end
        end
        local mob = Combat.DetectLevelFarmMob(qInfo.Mob, true)
        if mob then
            RealKid.Genv.__RK_FARM_DEBUG = "Q=OK | Target=" .. tostring(qInfo.Mob) .. " | Found=" .. mob.Name
            engageMob(mob)
        else
            RealKid.Genv.__RK_FARM_DEBUG = "Q=OK | Target=" .. tostring(qInfo.Mob) .. " | Found=nil (Spawn)"
            if Combat.DetectPartSpawnMob(qInfo.Mob, true) then
                Combat.TeleportSpawnMob(qInfo.Mob)
            else
                -- Clear stale Ignored tags or attack nearby enemy if EnemySpawns lacks this mob
                for _, sp2 in ipairs(Combat.TableMobSpawn) do
                    if sp2:FindFirstChild("Ignored") then sp2.Ignored:Destroy() end
                end
                local near = Combat.DetectMobAura(250)
                if near then
                    engageMob(near)
                else
                    Combat.TeleportSpawnMob(qInfo.Mob)
                end
            end
        end
    end

    -- Safe common-fruit allowlist so rare fruits in Backpack are never consumed by accident
    local safeQuestFruits = {
        ["Rocket Fruit"] = true, ["Spin Fruit"] = true, ["Blade Fruit"] = true,
        ["Chop Fruit"] = true, ["Spring Fruit"] = true, ["Bomb Fruit"] = true,
        ["Smoke Fruit"] = true, ["Spike Fruit"] = true,
    }
    local function tryEatSafeQuestFruit()
        if Settings["Auto Eat Fruit To Do Quest"] == false then return end
        local bp = World.GetBackpack()
        local char = LocalPlayer.Character
        for _, cont in ipairs({ bp, char }) do
            if cont then
                for _, tool in ipairs(cont:GetChildren()) do
                    if tool:IsA("Tool") and safeQuestFruits[tool.Name] then
                        Combat.EquipTool(tool.Name)
                        local eatRem = tool:FindFirstChild("EatRemote") or tool:FindFirstChildOfClass("RemoteEvent") or tool:FindFirstChildOfClass("RemoteFunction")
                        if eatRem then
                            if eatRem:IsA("RemoteFunction") then
                                pcall(eatRem.InvokeServer, eatRem)
                            else
                                pcall(eatRem.FireServer, eatRem)
                            end
                        end
                        return
                    end
                end
            end
        end
    end

    -- Clean 17-Step Secret Quest (Bonus Moments) Runner
    local secretRunning = false
    function Farm.StartAutoSecretQuest(progressLbl, currentLbl)
        if secretRunning then return end
        secretRunning = true
        task.spawn(function()
            local moments = {
                { key = "Rescue Hasan", island = "Pirate Village", fallback = CFrame.new(-1122, 15, 3855), remote = "Rescue Hasan", action = "Interact" },
                { key = "X Marks The Spot", island = "Middle Town", fallback = CFrame.new(-655, 15, 1436), remote = "X Marks The Spot", action = "PickupMap" },
                { key = "Legendary Creator Statues", island = "Jungle", fallback = CFrame.new(-1249, 18, 341) },
                { key = "Escape from Alcatraz", island = "Prison", fallback = CFrame.new(4854, 15, 740), giver = "PrisonerQuest", remote = "Escape from Alcatraz", action = "Hoist" },
                { key = "Windmill Maintenance", island = "Pirate Village", fallback = CFrame.new(-1122, 15, 3855) },
                { key = "Don Megalo", island = "Middle Town", fallback = CFrame.new(-655, 15, 1436), remote = "Don Megalo", action = "Init" },
                { key = "Fortress Flagpole", island = "Marine Fortress", fallback = CFrame.new(-4505, 25, 4260), giver = "MarineParlus", remote = "Fortress Flagpole", action = "Init" },
                { key = "Zipline Repair", island = "Desert", fallback = CFrame.new(1094, 15, 4192), remote = "Zipline Repair", action = "Initialize" },
                { key = "Fountain Pipe Repair", island = "Fountain", fallback = CFrame.new(5132, 15, 4037), giver = "FountainQuest", remote = "Fountain Pipe Repair", action = "TurnIn" },
                { key = "Breaking the Ice", island = "Frozen Village", fallback = CFrame.new(1198, 30, -1211), giver = "FrozenAbilityTeacher" },
                { key = "Beyond the Bubble", island = "Underwater City", fallback = CFrame.new(61163, 18, 1819), giver = "FishmanKarateTeacher" },
                { key = "Temple Intel", island = "SkyArea2", fallback = CFrame.new(-7857, 5545, -382), giver = "SkyExp2Quest", remote = "Temple Intel", action = "AcceptQuest" },
                { key = "Electric Fighting Teacher", island = "Sky", fallback = CFrame.new(-4970, 720, -2622), giver = "SkyElectroTeacher" },
                { key = "Evil Slimes", island = "Magma Village", fallback = CFrame.new(-5231, 15, 8467), giver = "MagmaQuest" },
                { key = "King's Apprentice", island = "Colosseum", fallback = CFrame.new(-1428, 15, -3014), giver = "ColosseumQuest", remote = "King's Apprentice", action = "StartMatch" },
                { key = "Desert Adventurer", island = "Desert", fallback = CFrame.new(1287, 28, 4473), giver = "DesertQuest" },
                { key = "Reward Tracker", island = "Middle Town", fallback = CFrame.new(-655, 15, 1436) },
            }

            while RealKid.IsAliveRun() and Settings["Auto Secret Quest"] do
                if not World.IsSea1 then
                    if currentLbl then currentLbl.SetText("Current Quest: Traveling to Sea 1...") end
                    World.CommF("TravelMain")
                    task.wait(3)
                else
                    local tracker = {}
                    local repProgress = {}
                    pcall(function()
                        local net = ReplicatedStorage.Modules.Net
                        local bmg = require(net):RemoteFunction("BonusMomentsGuide")
                        tracker = bmg:InvokeServer("GetRewardTracker") or {}
                        local req = net:FindFirstChild("RF/RequestBonusMomentReplication")
                        if req then
                            repProgress = req:InvokeServer({ Type = "GetMomentProgress" }) or {}
                        end
                    end)

                    local doneCount = 0
                    local nextMoment = nil
                    for _, m in ipairs(moments) do
                        local st = tracker[m.key] or repProgress[m.key]
                        local isDone = (st == true or st == "Completed" or (type(st) == "number" and st > 0) or (type(st) == "table" and st.Completed == true))
                        if isDone then
                            doneCount = doneCount + 1
                        elseif not nextMoment then
                            nextMoment = m
                        end
                    end

                    if progressLbl then
                        progressLbl.SetText(string.format("Quest Progress: %d/%d", doneCount, #moments))
                    end
                    if not nextMoment then
                        if currentLbl then currentLbl.SetText("Current Quest: All 17 Complete!") end
                        break
                    end

                    if currentLbl then
                        currentLbl.SetText("Current Quest: " .. nextMoment.key)
                    end

                    local targetCF = nextMoment.fallback
                    pcall(function()
                        local MapDef = require(ReplicatedStorage.Definitions.Map)
                        local isl = MapDef.getIsland(MapDef.getMap("Sea1"), nextMoment.island)
                        if isl and isl.World then
                            targetCF = CFrame.new(isl.World.Position + Vector3.new(0, 20, 0))
                        end
                    end)

                    Nav.ToTarget(targetCF)
                    tryEatSafeQuestFruit()
                    if nextMoment.giver then
                        pcall(function()
                            require(ReplicatedStorage.BonusMomentsGuide).interactQuestGiver(nextMoment.giver)
                        end)
                    end
                    if nextMoment.remote and nextMoment.action then
                        pcall(function()
                            local bmRem = ReplicatedStorage.Remotes:FindFirstChild(nextMoment.remote)
                            if bmRem then
                                if bmRem:IsA("RemoteFunction") then
                                    bmRem:InvokeServer(nextMoment.action)
                                else
                                    bmRem:FireServer(nextMoment.action)
                                end
                            end
                        end)
                    end
                    -- Attack nearby moment mobs if present
                    local auraMob = Combat.DetectMobAura(180)
                    if auraMob then
                        engageMob(auraMob)
                    end
                end
                task.wait(0.4)
            end
            secretRunning = false
        end)
    end
end

--==============================================================================
-- SECTION 6: UI Pages & Feature Runners (Shop, Status, LocalPlayer, Settings, Skills, Farming)
--==============================================================================
function RealKid.Modules.BuildCorePages(Main, Loader)
    local World = RealKid.World
    local Nav = RealKid.Nav
    local Combat = RealKid.Combat
    local Quest = RealKid.Quest
    local Farm = RealKid.Farm
    local Config = RealKid.Config
    local Settings = RealKid.Settings
    local LocalPlayer = RealKid.Player
    local ReplicatedStorage = RealKid.GetService("ReplicatedStorage")
    local Players = RealKid.GetService("Players")
    local CoreGui = RealKid.GetService("CoreGui")

    -- Page 1: Shop
    Loader.SetProgress(12, "Loading Shop")
    local PageShop = Main.CreatePage({ Page_Name = "Shop", Page_Title = "Shop & Fighting Styles" })
    local SecMiscShop = PageShop.CreateSection("Misc Shop")

    local redeemCodes = {
        "SUB2GAMERROBOT_EXP1", "StrawHatMaine", "Sub2OfficialNoobie", "THEGREATACE",
        "SUB2NOOBMASTER123", "Sub2Daigrock", "Axiore", "TantaiGaming", "Bluxxy",
        "STRAWHATMAINE", "3BVISITS", "UPD16", "Sub2Fer999", "Enyu_is_Pro", "JCWK",
        "StarcodeHEO", "MagicBUS", "KittGaming", "Sub2CaptainMaui", "CODESLIDE",
        "NOOB2ADMIN", "NOEXPLOIT", "FIGHT4FRUIT", "EARN_FRUITS", "EXP_5B",
    }
    SecMiscShop.CreateButton({ Title = "Redeem All Codes" }, function()
        local redeem = ReplicatedStorage:FindFirstChild("Remotes") and ReplicatedStorage.Remotes:FindFirstChild("Redeem")
        if redeem then
            for _, code in ipairs(redeemCodes) do
                pcall(redeem.InvokeServer, redeem, code)
            end
            RealKid.UI.CreateNoti({ Title = RealKid.Name, Desc = "Attempted all " .. #redeemCodes .. " codes.", ShowTime = 4 })
        end
    end)
    SecMiscShop.CreateButton({ Title = "Teleport Old World (Sea 1)" }, function() World.CommF("TravelMain") end)
    SecMiscShop.CreateButton({ Title = "Teleport New World (Sea 2)" }, function() World.CommF("TravelDressrosa") end)
    SecMiscShop.CreateButton({ Title = "Teleport Third Sea (Sea 3)" }, function() World.CommF("TravelZou") end)
    SecMiscShop.CreateButton({ Title = "Buy Dual Flintlock" }, function() World.CommF("BuyItem", "Dual Flintlock") end)
    SecMiscShop.CreateButton({ Title = "Buy Cannon" }, function() World.CommF("BuyItem", "Cannon") end)
    SecMiscShop.CreateButton({ Title = "Reroll Race (3,000 Frag)" }, function() World.CommF("BlackbeardReward", "Reroll", "2") end)
    SecMiscShop.CreateButton({ Title = "Reset Stats (2,500 Frag)" }, function()
        World.CommF("BlackbeardReward", "Refund", "1")
        World.CommF("BlackbeardReward", "Refund", "2")
    end)
    SecMiscShop.CreateButton({ Title = "Buy Race Cyborg" }, function() World.CommF("CyborgTrainer", "Buy") end)
    SecMiscShop.CreateButton({ Title = "Buy Race Ghoul" }, function()
        World.CommF("Ectoplasm", "BuyCheck", 4)
        World.CommF("Ectoplasm", "Change", 4)
    end)

    local SecFighting = PageShop.CreateSection("Fighting Shop")
    local fightingStyles = {
        { Title = "Black Leg", Npc = "Dark Step Teacher", Cmd = "BuyBlackLeg" },
        { Title = "Fishman Karate", Npc = "Water Kung-fu Teacher", Cmd = "BuyFishmanKarate" },
        { Title = "Electro", Npc = "Mad Scientist", Cmd = "BuyElectro" },
        { Title = "Dragon Breath", Npc = "Sabi", Flag = "DragonClaw", Custom = function()
            World.CommF("BlackbeardReward", "DragonClaw", "1")
            World.CommF("BlackbeardReward", "DragonClaw", "2")
        end },
        { Title = "SuperHuman", Npc = "Martial Arts Master", Cmd = "BuySuperhuman" },
        { Title = "Death Step", Npc = "Phoeyu, the Reformed", Cmd = "BuyDeathStep" },
        { Title = "Sharkman Karate", Npc = "Sharkman Teacher", Cmd = "BuySharkmanKarate" },
        { Title = "Electric Claw", Npc = "Previous Hero", Cmd = "BuyElectricClaw" },
        { Title = "Dragon Talon", Npc = "Uzoth", Cmd = "BuyDragonTalon" },
        { Title = "God Human", Npc = "Ancient Monk", Cmd = "BuyGodhuman" },
        { Title = "Sanguine Art", Npc = "Shafi", Cmd = "BuySanguineArt" },
    }
    for _, fs in ipairs(fightingStyles) do
        local flagKey = fs.Flag or fs.Title
        SecFighting.CreateToggle({ Title = fs.Title, Default = false }, function(on)
            RealKid.TempFlags[flagKey] = on
            if on then
                task.spawn(function()
                    while RealKid.IsAliveRun() and RealKid.TempFlags[flagKey] do
                        pcall(function()
                            local npc = World.DetectNpc(fs.Npc)
                            if npc and npc:FindFirstChild("HumanoidRootPart") then
                                if LocalPlayer:DistanceFromCharacter(npc.HumanoidRootPart.Position) < 8 then
                                    if fs.Custom then fs.Custom() else World.CommF(fs.Cmd) end
                                else
                                    Nav.ToTarget(npc.HumanoidRootPart.CFrame * CFrame.new(0, 4, 4))
                                end
                            end
                        end)
                        task.wait(0.2)
                    end
                end)
            end
        end)
    end

    local SecAbilities = PageShop.CreateSection("Abilities Shop")
    SecAbilities.CreateButton({ Title = "Skyjump [$10,000 Beli]" }, function() World.CommF("BuyHaki", "Geppo") end)
    SecAbilities.CreateButton({ Title = "Buso Haki [$25,000 Beli]" }, function() World.CommF("BuyHaki", "Buso") end)
    SecAbilities.CreateButton({ Title = "Observation Haki [$750,000 Beli]" }, function() World.CommF("KenTalk", "Buy") end)
    SecAbilities.CreateButton({ Title = "Soru [$100,000 Beli]" }, function() World.CommF("BuyHaki", "Soru") end)

    -- Page 2: Status & Server
    Loader.SetProgress(20, "Loading Status & Server")
    local PageStatus = Main.CreatePage({ Page_Name = "Status And Server", Page_Title = "Status & Server Hop" })
    local SecStatus = PageStatus.CreateSection("Live Status")
    local TimerLabel = SecStatus.CreateLabel({ Title = "Timer: ..." })
    local TimerServerLabel = SecStatus.CreateLabel({ Title = "Server Timer: ..." })
    local NextChaliceLabel = SecStatus.CreateLabel({ Title = "Next Fist/Chalice: ..." })
    local StatusElite = SecStatus.CreateLabel({ Title = "Elite Hunter: ..." })
    local StatusTyrant = SecStatus.CreateLabel({ Title = "Tyrant Eyes: ..." })
    local StatusKatakuri = SecStatus.CreateLabel({ Title = "Cake Prince: ..." })
    local StatusLeviathan = SecStatus.CreateLabel({ Title = "Leviathan: ..." })
    local StatusMirage = SecStatus.CreateLabel({ Title = "Mirage Island: ..." })
    local StatusPrehistoric = SecStatus.CreateLabel({ Title = "Prehistoric Island: ..." })
    local StatusFrozen = SecStatus.CreateLabel({ Title = "Frozen Dimension: ..." })
    local StatusMoon = SecStatus.CreateLabel({ Title = "Moon Phase: ..." })
    local StatusAncientOne = SecStatus.CreateLabel({ Title = "Ancient One: ..." })
    local StatusDraco = SecStatus.CreateLabel({ Title = "Draco V4: ..." })
    local StatusFarmDebug = SecStatus.CreateLabel({ Title = "Farm Debug: Idle" })

    RealKid.SpawnLoop("LiveStatusUpdate", 1.0, function()
        local gt = workspace.DistributedGameTime
        TimerLabel.SetText(string.format("Timer: %dh %dm %ds", math.floor(gt / 3600), math.floor(gt / 60 % 60), math.floor(gt % 60)))
        local oldest = World.GetOldestLocation()
        if oldest and oldest:GetAttribute("TimeIn") then
            local elapsed = math.max(0, tick() - 25200 - oldest:GetAttribute("TimeIn"))
            local rem = 14400 - (elapsed % 14400)
            TimerServerLabel.SetText(string.format("Server Timer: %dh %dm %ds", math.floor(elapsed / 3600), math.floor(elapsed % 3600 / 60), math.floor(elapsed % 60)))
            NextChaliceLabel.SetText(string.format("Next Fist/Chalice: %dh %dm %ds", math.floor(rem / 3600), math.floor(rem % 3600 / 60), math.floor(rem % 60)))
            if rem <= 5 then RealKid.Genv.GoCollectChest = true end
        end
        StatusElite.SetText("Elite Hunter: " .. (World.DetectEliteHunter() and "Spawned" or "None"))
        StatusTyrant.SetText("Tyrant Missing Eyes: " .. tostring(World.GetTyrantMissingEyes()) .. "/4")
        local cake = World.CommF("CakePrinceSpawner", true)
        if type(cake) == "string" then
            if string.find(cake, "open the portal now", 1, true) then World.CommF("CakePrinceSpawner") end
            StatusKatakuri.SetText("Cake Prince: " .. string.gsub(cake, "%D", "") .. " Mobs left")
        else
            StatusKatakuri.SetText("Cake Prince: N/A")
        end
        StatusLeviathan.SetText("Leviathan: " .. World.StatusCheckLeviathan())
        local map = workspace:FindFirstChild("Map")
        StatusMirage.SetText("Mirage Island: " .. ((map and map:FindFirstChild("MysticIsland")) and "Active" or "None"))
        StatusPrehistoric.SetText("Prehistoric Island: " .. ((map and map:FindFirstChild("PrehistoricIsland")) and "Active" or "None"))
        local locs = workspace:FindFirstChild("_WorldOrigin") and workspace._WorldOrigin:FindFirstChild("Locations")
        StatusFrozen.SetText("Frozen Dimension: " .. ((locs and locs:FindFirstChild("Frozen Dimension")) and "Active" or "None"))
        StatusMoon.SetText("Moon: " .. World.CheckMoon() .. " | " .. World.GetMoonCountdownText())
        StatusAncientOne.SetText("Ancient One: " .. World.CheckAncientOneStatus())
        StatusDraco.SetText("Draco V4: " .. World.CheckAncientOneDracoStatus())
        StatusFarmDebug.SetText("Farm Debug: " .. tostring(RealKid.Genv.__RK_FARM_DEBUG or ("HasQ=" .. tostring(Quest.HasActiveQuest()) .. " | QT=" .. string.sub(Quest.GetQuestText(), 1, 24))))
    end)

    local SecServer = PageStatus.CreateSection("Server Controls")
    SecServer.CreateButton({ Title = "Open Server Browser (Low Player)" }, function() World.OpenServerBrowserGUI() end)
    SecServer.CreateLabel({ Title = "PlaceId: " .. tostring(game.PlaceId) })
    local targetJobId = ""
    SecServer.CreateBox({ Title = "Input JobId", Placeholder = "Paste JobId here..." }, function(v)
        targetJobId = tostring(v or "")
    end)
    SecServer.CreateToggle({ Title = "Spam Join", Default = Config.Get("Spam Join", false) }, function(on)
        Config.Save("Spam Join", on)
    end)
    SecServer.CreateButton({ Title = "Join JobId" }, function()
        if targetJobId == "" then return end
        if Settings["Spam Join"] then
            task.spawn(function()
                while RealKid.IsAliveRun() and Settings["Spam Join"] do
                    World.TeleportSmart(targetJobId)
                    task.wait(0.8)
                end
            end)
        else
            World.TeleportSmart(targetJobId)
        end
    end)
    SecServer.CreateButton({ Title = "Copy JobId" }, function()
        if type(setclipboard) == "function" then
            setclipboard(tostring(game.JobId))
            RealKid.UI.CreateNoti({ Title = RealKid.Name, Desc = "Copied JobId to clipboard.", ShowTime = 3 })
        end
    end)
    SecServer.CreateButton({ Title = "Hop Server" }, function() task.spawn(World.HopServer) end)
    SecServer.CreateButton({ Title = "Hop Server Less People (<=3)" }, function() task.spawn(World.HopLessAll) end)

    -- Page 3: LocalPlayer & Teleports
    Loader.SetProgress(28, "Loading LocalPlayer")
    local PageLocal = Main.CreatePage({ Page_Name = "LocalPlayer", Page_Title = "Local Player & Teleport" })
    local SecLocal = PageLocal.CreateSection("Local Player")

    local viTranslations = {
        ["Shop"] = "Cua Hang",
        ["Status And Server"] = "Trang Thai & Server",
        ["LocalPlayer"] = "Nhan Vat & Dich Chuyen",
        ["Setting Farm"] = "Cai Dat Farm",
        ["Hold and Select Skill"] = "Chon & Giu Chieu",
        ["Farming"] = "Tu Dong Farm",
        ["Stack Farming"] = "Farm Xep Chong",
        ["Items And Quests"] = "Vat Pham & Nhiem Vu",
        ["Raid And Fruit"] = "Raid & Trai Ac Quy",
        ["Sea And Race V4"] = "Bien & Toc V4",
        ["Misc And Players"] = "Tien Ich & Nguoi Choi",
        ["Start Farm"] = "Bat Dau Farm",
        ["Auto Stats"] = "Tu Dong Cong Diem",
        ["Auto Translate"] = "Tu Dong Dich UI",
        ["Stop Tween"] = "Dung Tween",
        ["Noclip"] = "Xuyen Tuong (Noclip)",
        ["Server Hop"] = "Chuyen Server",
    }
    local function applyUITranslation(enabled)
        local root = RealKid.GetGuiParent():FindFirstChild("RealKidHubUI")
        if not root then return end
        for _, inst in ipairs(root:GetDescendants()) do
            if inst:IsA("TextLabel") or inst:IsA("TextButton") then
                local orig = inst:GetAttribute("RKOrigText")
                if not orig then
                    orig = inst.Text
                    inst:SetAttribute("RKOrigText", orig)
                end
                if enabled then
                    local mapped = viTranslations[orig]
                    if mapped then inst.Text = mapped end
                else
                    if orig and inst.Text ~= orig then inst.Text = orig end
                end
            end
        end
    end
    RealKid.ApplyUITranslation = applyUITranslation

    SecLocal.CreateToggle({ Title = "Auto Translate", Desc = "UI label localization (EN/VI)", Default = Config.Get("Auto Translate", false) }, function(on)
        Config.Save("Auto Translate", on)
        applyUITranslation(on)
    end)
    SecLocal.CreateButton({ Title = "Stop Tween" }, function() Nav.TweenManager.ForceRelease() end)
    SecLocal.CreateButton({ Title = "Show/Hide Floating Stop Tween" }, function()
        local parent = RealKid.GetGuiParent()
        local existing = parent:FindFirstChild("RealKidStopTween")
        if existing then existing:Destroy(); return end
        local sg = Instance.new("ScreenGui", parent)
        sg.Name = "RealKidStopTween"
        sg.ResetOnSpawn = false
        local btn = Instance.new("TextButton", sg)
        btn.Size = UDim2.new(0, 110, 0, 34)
        btn.Position = UDim2.new(0.5, -55, 0.25, 0)
        btn.BackgroundColor3 = Color3.fromRGB(239, 68, 68)
        btn.Text = "Stop Tween"
        btn.Font = Enum.Font.GothamBold
        btn.TextSize = 12
        btn.TextColor3 = Color3.new(1, 1, 1)
        Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 8)
        btn.Activated:Connect(function() Nav.TweenManager.ForceRelease() end)
    end)
    SecLocal.CreateButton({ Title = "Fix UI Button Game" }, function()
        pcall(function()
            require(ReplicatedStorage.Modules.LastInput).IsMobile = function() return true end
        end)
        if LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid") then
            LocalPlayer.Character:FindFirstChildOfClass("Humanoid").Health = 0
        end
    end)
    local function openInventoryViewer()
        local parent = RealKid.GetGuiParent()
        local existing = parent:FindFirstChild("RealKidInventoryGui")
        if existing then existing:Destroy(); return end

        local sg = Instance.new("ScreenGui", parent)
        sg.Name = "RealKidInventoryGui"
        sg.ResetOnSpawn = false
        sg.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

        local win = Instance.new("Frame", sg)
        win.Size = UDim2.new(0, 420, 0, 340)
        win.Position = UDim2.new(0.5, -210, 0.5, -170)
        win.BackgroundColor3 = Color3.fromRGB(15, 20, 30)
        win.BorderSizePixel = 0
        Instance.new("UICorner", win).CornerRadius = UDim.new(0, 10)
        local stroke = Instance.new("UIStroke", win)
        stroke.Color = Color3.fromRGB(245, 184, 65)
        stroke.Thickness = 1.2

        local top = Instance.new("Frame", win)
        top.Size = UDim2.new(1, 0, 0, 36)
        top.BackgroundColor3 = Color3.fromRGB(22, 29, 43)
        top.BorderSizePixel = 0
        Instance.new("UICorner", top).CornerRadius = UDim.new(0, 10)

        local title = Instance.new("TextLabel", top)
        title.Size = UDim2.new(1, -120, 1, 0)
        title.Position = UDim2.new(0, 12, 0, 0)
        title.BackgroundTransparency = 1
        title.Text = "RealKid Inventory Viewer"
        title.Font = Enum.Font.GothamBold
        title.TextSize = 13
        title.TextXAlignment = Enum.TextXAlignment.Left
        title.TextColor3 = Color3.fromRGB(245, 184, 65)

        local refreshBtn = Instance.new("TextButton", top)
        refreshBtn.Size = UDim2.new(0, 66, 0, 24)
        refreshBtn.Position = UDim2.new(1, -104, 0.5, -12)
        refreshBtn.BackgroundColor3 = Color3.fromRGB(37, 99, 235)
        refreshBtn.Text = "Refresh"
        refreshBtn.Font = Enum.Font.GothamBold
        refreshBtn.TextSize = 11
        refreshBtn.TextColor3 = Color3.new(1, 1, 1)
        Instance.new("UICorner", refreshBtn).CornerRadius = UDim.new(0, 6)

        local closeBtn = Instance.new("TextButton", top)
        closeBtn.Size = UDim2.new(0, 24, 0, 24)
        closeBtn.Position = UDim2.new(1, -30, 0.5, -12)
        closeBtn.BackgroundColor3 = Color3.fromRGB(239, 68, 68)
        closeBtn.Text = "X"
        closeBtn.Font = Enum.Font.GothamBold
        closeBtn.TextSize = 12
        closeBtn.TextColor3 = Color3.new(1, 1, 1)
        Instance.new("UICorner", closeBtn).CornerRadius = UDim.new(0, 6)
        closeBtn.Activated:Connect(function() sg:Destroy() end)

        local searchBox = Instance.new("TextBox", win)
        searchBox.Size = UDim2.new(1, -20, 0, 28)
        searchBox.Position = UDim2.new(0, 10, 0, 44)
        searchBox.BackgroundColor3 = Color3.fromRGB(22, 29, 43)
        searchBox.Text = ""
        searchBox.PlaceholderText = "Search item name or category..."
        searchBox.Font = Enum.Font.Gotham
        searchBox.TextSize = 12
        searchBox.TextColor3 = Color3.new(1, 1, 1)
        searchBox.PlaceholderColor3 = Color3.fromRGB(140, 150, 170)
        Instance.new("UICorner", searchBox).CornerRadius = UDim.new(0, 6)

        local scroll = Instance.new("ScrollingFrame", win)
        scroll.Size = UDim2.new(1, -20, 1, -86)
        scroll.Position = UDim2.new(0, 10, 0, 78)
        scroll.BackgroundTransparency = 1
        scroll.ScrollBarThickness = 4
        scroll.CanvasSize = UDim2.new(0, 0, 0, 0)
        local layout = Instance.new("UIListLayout", scroll)
        layout.Padding = UDim.new(0, 4)

        local function populate()
            for _, c in ipairs(scroll:GetChildren()) do
                if not c:IsA("UIListLayout") then c:Destroy() end
            end
            local query = string.lower(searchBox.Text or "")
            local items = World.GetInventoryList()
            local shown = 0
            for _, it in ipairs(items) do
                local name = tostring(it.Name or "Unknown")
                local cat = tostring(it.Type or "Item")
                if query == "" or string.find(string.lower(name), query, 1, true) or string.find(string.lower(cat), query, 1, true) then
                    shown = shown + 1
                    local row = Instance.new("TextLabel", scroll)
                    row.Size = UDim2.new(1, -6, 0, 26)
                    row.BackgroundColor3 = Color3.fromRGB(24, 32, 48)
                    row.BorderSizePixel = 0
                    row.Font = Enum.Font.Gotham
                    row.TextSize = 11
                    row.TextXAlignment = Enum.TextXAlignment.Left
                    row.TextColor3 = Color3.fromRGB(230, 235, 245)
                    row.Text = string.format("  [%s] %s  |  x%d  |  M:%d", cat, name, tonumber(it.Count) or 1, tonumber(it.Mastery) or 0)
                    Instance.new("UICorner", row).CornerRadius = UDim.new(0, 5)
                end
            end
            title.Text = string.format("RealKid Inventory (%d/%d)", shown, #items)
            scroll.CanvasSize = UDim2.new(0, 0, 0, math.max(0, shown * 30))
        end

        refreshBtn.Activated:Connect(populate)
        searchBox:GetPropertyChangedSignal("Text"):Connect(populate)
        populate()
    end

    SecLocal.CreateButton({ Title = "Show Item (Clean Inventory Summary)" }, openInventoryViewer)
    SecLocal.CreateButton({ Title = "Open Devil Fruit Shop" }, function()
        pcall(function()
            local fs = require(ReplicatedStorage.Controllers.UI.FruitShop)
            fs.init(); fs:Open()
        end)
    end)
    SecLocal.CreateButton({ Title = "Open Devil Fruit Shop Mirage" }, function()
        pcall(function()
            local fs = require(ReplicatedStorage.Controllers.UI.FruitShop)
            fs.init(); fs:Open("AdvancedFruitDealer")
        end)
    end)
    SecLocal.CreateButton({ Title = "Open Title" }, function()
        local mg = World.GetMainGui()
        if mg and mg:FindFirstChild("Titles") then mg.Titles.Visible = true end
    end)
    SecLocal.CreateButton({ Title = "Open Color" }, function()
        local mg = World.GetMainGui()
        if mg and mg:FindFirstChild("Colors") then mg.Colors.Visible = true end
    end)

    local defaultStats = { Melee = false, Defense = false, Sword = false, Gun = false, ["Demon Fruit"] = false }
    SecLocal.CreateDropdown({
        Title = "Select Stats",
        List = Config.PrepareMultiSelectList(defaultStats, Settings["Select Stats"]),
        Search = true,
        Selected = true,
        Default = Settings["Select Stats"],
    }, function(statName, enabled)
        Config.Save("Select Stats", statName, enabled)
    end)
    SecLocal.CreateToggle({ Title = "Auto Stats", Default = Config.Get("Auto Stats", false) }, function(on)
        Config.Save("Auto Stats", on)
    end)
    RealKid.SpawnLoop("AutoStatsRunner", 0.5, function()
        if not Settings["Auto Stats"] then return end
        local sel = Settings["Select Stats"]
        if type(sel) ~= "table" then return end
        local data = LocalPlayer:FindFirstChild("Data")
        local pts = data and data:FindFirstChild("Points")
        local stats = data and data:FindFirstChild("Stats")
        if not pts or pts.Value <= 0 or not stats then return end
        for statName, enabled in pairs(sel) do
            if enabled and pts.Value > 0 then
                local statObj = stats:FindFirstChild(statName)
                local lv = statObj and statObj:FindFirstChild("Level")
                if lv and lv.Value < 2800 then
                    World.CommF("AddPoint", statName, math.min(pts.Value, 100))
                    task.wait(0.35)
                end
            end
        end
    end)

    SecLocal.CreateDropdown({
        Title = "Select Team",
        List = { "Pirates", "Marines" },
        Search = false,
        Selected = false,
        Default = Config.Get("Select Team", "Pirates"),
    }, function(team)
        Config.Save("Select Team", team)
        World.CommF("SetTeam", team)
    end)
    SecLocal.CreateButton({ Title = "Join Selected Team" }, function()
        World.CommF("SetTeam", Settings["Select Team"] or "Pirates")
    end)
    SecLocal.CreateToggle({ Title = "Noclip", Default = Config.Get("Noclip", false) }, function(on)
        Config.Save("Noclip", on)
        Nav.SetNoClip(on)
    end)

    -- Teleport Lists
    local SecTp = PageLocal.CreateSection("Teleport")
    local npcNames, npcObjs = {}, {}
    local seenNpc = {}
    for _, cont in ipairs({ workspace:FindFirstChild("NPCs"), ReplicatedStorage:FindFirstChild("NPCs") }) do
        if cont then
            for _, npc in ipairs(cont:GetChildren()) do
                if not string.find(npc.Name, "Boat", 1, true) and not string.find(npc.Name, "Set Home", 1, true) and not seenNpc[npc.Name] then
                    seenNpc[npc.Name] = true
                    table.insert(npcNames, npc.Name)
                    npcObjs[npc.Name] = npc
                end
            end
        end
    end
    table.sort(npcNames)

    local islands = {}
    if World.IsSea1 then
        islands = {
            ["Start Island"] = CFrame.new(1071.28, 16.3, 1426.86),
            ["Marine Start"] = CFrame.new(-2573.33, 6.88, 2046.99),
            ["Middle Town"] = CFrame.new(-655.82, 7.88, 1436.67),
            Jungle = CFrame.new(-1249.77, 11.88, 341.35),
            ["Pirate Village"] = CFrame.new(-1122.34, 4.78, 3855.91),
            Desert = CFrame.new(1094.14, 6.47, 4192.88),
            ["Frozen Village"] = CFrame.new(1198.0, 27.0, -1211.73),
            MarineFord = CFrame.new(-4505.37, 20.68, 4260.55),
            Colosseum = CFrame.new(-1428.35, 7.38, -3014.37),
            ["Sky 1st Floor"] = CFrame.new(-4970.21, 717.7, -2622.35),
            ["Sky 2nd Floor"] = CFrame.new(-4813.02, 903.7, -1912.69),
            ["Sky 3rd Floor"] = CFrame.new(-7952.31, 5545.52, -320.7),
            Prison = CFrame.new(4854.16, 5.68, 740.19),
            ["Magma Village"] = CFrame.new(-5231.75, 8.61, 8467.87),
            ["Underwater City"] = CFrame.new(61163.85, 11.77, 1819.78),
            ["Fountain City"] = CFrame.new(5132.71, 4.53, 4037.85),
            ["House Cyborg"] = CFrame.new(6262.72, 71.3, 3998.23),
        }
    elseif World.IsSea2 then
        islands = {
            ["First Spot"] = CFrame.new(82.94, 18.07, 2834.98),
            ["Flamingo Mansion"] = CFrame.new(-390.09, 331.88, 673.46),
            ["Flamingo Room"] = CFrame.new(2302.19, 15.17, 663.81),
            ["Green Bit"] = CFrame.new(-2372.14, 72.99, -3166.51),
            Cafe = CFrame.new(-385.25, 73.04, 297.38),
            Factory = CFrame.new(430.42, 210.01, -432.5),
            Colosseum = CFrame.new(-1836.58, 44.58, 1360.3),
            ["Dark Arena"] = CFrame.new(3780, 15, -3500),
            ["Ghost Island"] = CFrame.new(-5571.84, 195.18, -795.43),
            ["Snow Mountain"] = CFrame.new(1384.68, 453.56, -4990.09),
            ["Hot and Cold"] = CFrame.new(-6026.96, 14.74, -5071.96),
            ["Cursed Ship"] = CFrame.new(902.05, 124.75, 33071.81),
            ["Frosted Island"] = CFrame.new(5400.4, 28.21, -6236.99),
            ["Forgotten Island"] = CFrame.new(-3043.31, 238.88, -10191.57),
            ["Usoapp Island"] = CFrame.new(4748.78, 8.35, 2849.57),
            Minisky = CFrame.new(-260.35, 49325.7, -35259.3),
        }
    else
        islands = {
            ["Port Town"] = CFrame.new(-287, 30, 5388),
            ["Hydra Island"] = CFrame.new(5245, 602, 251),
            ["Room Enma/Yama"] = CFrame.new(5247, 7, 1097),
            ["Great Tree"] = CFrame.new(2443, 36, -6573),
            ["Castle on the Sea"] = CFrame.new(-5500, 314, -2855),
            Mansion = CFrame.new(-12548, 337, -7481),
            ["Floating Turtle"] = CFrame.new(-10016, 332, -8326),
            ["Haunted Castle"] = CFrame.new(-9509.35, 142.13, 5535.16),
            ["Peanut Island"] = CFrame.new(-2131, 38, -10106),
            ["Ice Cream Island"] = CFrame.new(-950, 59, -10907),
            CakeLoaf = CFrame.new(-1762, 38, -11878),
            ["Tiki Outpost"] = CFrame.new(-16204.08, 9.08, 479.22),
        }
    end
    local islandNames = {}
    for k in pairs(islands) do table.insert(islandNames, k) end
    table.sort(islandNames)

    SecTp.CreateDropdown({ Title = "Select Npc", List = npcNames, Search = true, Selected = false }, function(v) RealKid.TempFlags["Select Npc"] = v end)
    SecTp.CreateToggle({ Title = "Teleport To Npc", Default = false }, function(on) RealKid.TempFlags["Teleport To Npc"] = on end)
    SecTp.CreateDropdown({ Title = "Select Island", List = islandNames, Search = true, Selected = false }, function(v) RealKid.TempFlags["Select Island"] = v end)
    SecTp.CreateToggle({ Title = "Teleport To Island", Default = false }, function(on) RealKid.TempFlags["Teleport To Island"] = on end)
    SecTp.CreateToggle({ Title = "Teleport Mirage", Default = false }, function(on) RealKid.TempFlags["Teleport Mirage"] = on end)
    SecTp.CreateToggle({ Title = "Teleport Prehistoric Island", Default = false }, function(on) RealKid.TempFlags["Teleport Prehistoric Island"] = on end)

    RealKid.SpawnLoop("LocalTeleportRunner", 0.25, function()
        if RealKid.TempFlags["Teleport To Island"] and RealKid.TempFlags["Select Island"] and islands[RealKid.TempFlags["Select Island"]] then
            Nav.ToTarget(islands[RealKid.TempFlags["Select Island"]])
        elseif RealKid.TempFlags["Teleport To Npc"] and RealKid.TempFlags["Select Npc"] then
            local npc = npcObjs[RealKid.TempFlags["Select Npc"]] or World.DetectNpc(RealKid.TempFlags["Select Npc"])
            if npc and npc:FindFirstChild("HumanoidRootPart") then
                Nav.ToTarget(npc.HumanoidRootPart.CFrame)
            end
        else
            local map = World.GetMap()
            local mirage = map and map:FindFirstChild("MysticIsland")
            local pre = map and map:FindFirstChild("PrehistoricIsland")
            if RealKid.TempFlags["Teleport Mirage"] and mirage then
                local dealer = World.DetectNpc("Advanced Fruit Dealer")
                if dealer and dealer:FindFirstChild("HumanoidRootPart") then
                    Nav.ToTarget(dealer.HumanoidRootPart.CFrame)
                else
                    Nav.ToTarget(mirage:GetPivot())
                end
            elseif RealKid.TempFlags["Teleport Prehistoric Island"] and pre then
                local fossil = World.DetectNpc("Fossil Expert")
                if fossil and fossil:FindFirstChild("HumanoidRootPart") then
                    Nav.ToTarget(fossil.HumanoidRootPart.CFrame)
                else
                    Nav.ToTarget(pre:GetPivot())
                end
            end
        end
    end)

    -- Page 4: Setting Farm
    Loader.SetProgress(36, "Loading Farm Settings")
    local PageSetFarm = Main.CreatePage({ Page_Name = "Setting Farm", Page_Title = "Combat & Tween Settings" })
    local SecSetFarm = PageSetFarm.CreateSection("Combat & Buffs")

    SecSetFarm.CreateDropdown({ Title = "Select Weapon", List = { "Melee", "Sword", "Blox Fruit" }, Search = false, Selected = false, Default = Config.Get("Select Weapon", "Melee") }, function(v)
        Config.Save("Select Weapon", v)
    end)
    SecSetFarm.CreateToggle({ Title = "Use Skills + M1 (Blox Fruit)", Default = Config.Get("Use Skills + M1", false) }, function(on)
        Config.Save("Use Skills + M1", on)
    end)
    SecSetFarm.CreateToggle({ Title = "Double Damage (Blox Fruit)", Default = Config.Get("Double Damage (Blox Fruit)", false) }, function(on)
        Config.Save("Double Damage (Blox Fruit)", on)
    end)
    SecSetFarm.CreateToggle({ Title = "Attack No Animation ", Default = Config.Get("Attack No Animation ", true) }, function(on)
        Config.Save("Attack No Animation ", on)
    end)
    SecSetFarm.CreateToggle({ Title = "Fast Attack", Default = Config.Get("Fast Attack", true) }, function(on)
        Config.Save("Fast Attack", on)
    end)
    SecSetFarm.CreateToggle({ Title = "Kill Aura Only Raid And Volcano", Default = Config.Get("Kill Aura Only Raid And Volcano", false) }, function(on)
        Config.Save("Kill Aura Only Raid And Volcano", on)
    end)
    SecSetFarm.CreateSlider({ Title = "Time Delay Kill", Min = 0, Max = 5, Default = Config.Get("Time Delay Kill", 0.1), Precise = true }, function(v)
        Config.Save("Time Delay Kill", v)
    end)
    SecSetFarm.CreateToggle({ Title = "Auto Click", Default = Config.Get("Auto Click", false) }, function(on)
        Config.Save("Auto Click", on)
    end)
    SecSetFarm.CreateToggle({ Title = "Kill Aura With DragonStorm", Default = Config.Get("Kill Aura With DragonStorm", false) }, function(on)
        Config.Save("Kill Aura With DragonStorm", on)
    end)
    SecSetFarm.CreateToggle({ Title = "Fast Kill Aura Dragon Storm (RISK)", Default = Config.Get("Fast Kill Aura Dragon Storm (RISK)", false) }, function(on)
        Config.Save("Fast Kill Aura Dragon Storm (RISK)", on)
    end)
    SecSetFarm.CreateToggle({ Title = "Auto Turn On Buso", Default = Config.Get("Auto Turn On Buso", true) }, function(on)
        Config.Save("Auto Turn On Buso", on)
    end)
    SecSetFarm.CreateToggle({ Title = "Auto Turn On Observation", Default = Config.Get("Auto Turn On Observation", false) }, function(on)
        Config.Save("Auto Turn On Observation", on)
    end)
    SecSetFarm.CreateToggle({ Title = "Auto Turn On V4", Default = Config.Get("Auto Turn On V4", false) }, function(on)
        Config.Save("Auto Turn On V4", on)
    end)
    SecSetFarm.CreateToggle({ Title = "Auto Turn On V3", Default = Config.Get("Auto Turn On V3", false) }, function(on)
        Config.Save("Auto Turn On V3", on)
    end)
    SecSetFarm.CreateToggle({ Title = "Auto Dodge Skill Mobs", Default = Config.Get("Auto Dodge Skill Mobs", false) }, function(on)
        Config.Save("Auto Dodge Skill Mobs", on)
    end)
    SecSetFarm.CreateToggle({ Title = "Teleport Y if low health", Default = Config.Get("Teleport Y", false) }, function(on)
        Config.Save("Teleport Y", on)
    end)
    SecSetFarm.CreateSlider({ Title = "% Health Player", Min = 0, Max = 100, Default = Config.Get("% Health Player", 40) }, function(v)
        Config.Save("% Health Player", v)
    end)
    SecSetFarm.CreateSlider({ Title = "Distance Teleport Y", Min = 0, Max = 10000, Default = Config.Get("Distance Teleport Y", 800) }, function(v)
        Config.Save("Distance Teleport Y", v)
    end)
    SecSetFarm.CreateToggle({ Title = "Tween Safe if have Items", Default = Config.Get("Tween Safe if have Items", false) }, function(on)
        Config.Save("Tween Safe if have Items", on)
    end)
    SecSetFarm.CreateToggle({ Title = "Use Portal Teleport", Default = Config.Get("Use Portal Teleport", false) }, function(on)
        Config.Save("Use Portal Teleport", on)
    end)
    SecSetFarm.CreateSlider({ Title = "Bring Mob Count", Min = 2, Max = 6, Default = Config.Get("Bring Mob Count", 4) }, function(v)
        Config.Save("Bring Mob Count", v)
    end)
    SecSetFarm.CreateToggle({ Title = "Bring Mob", Default = Config.Get("Bring Mob", true) }, function(on)
        Config.Save("Bring Mob", on)
    end)

    -- FastTween setup
    if Settings["FastTween (risk)"] then
        Nav.RouteConfig.TweenSpeed = math.clamp(tonumber(Settings["FastTween Speed"]) or 350, 190, 350)
    else
        Nav.RouteConfig.TweenSpeed = 190
    end
    SecSetFarm.CreateLabel({ Title = "Default tween speed is 190 (backoff safety active)." })
    SecSetFarm.CreateToggle({ Title = "FastTween (risk)", Default = Config.Get("FastTween (risk)", false) }, function(on)
        Config.Save("FastTween (risk)", on)
        Nav.RouteConfig.TweenSpeed = on and math.clamp(tonumber(Settings["FastTween Speed"]) or 350, 190, 350) or 190
    end)
    SecSetFarm.CreateSlider({ Title = "FastTween Speed", Min = 190, Max = 350, Default = Config.Get("FastTween Speed", 350) }, function(v)
        Config.Save("FastTween Speed", v)
        if Settings["FastTween (risk)"] then
            Nav.RouteConfig.TweenSpeed = math.clamp(v, 190, 350)
        end
    end)

    local SecHopCfg = PageSetFarm.CreateSection("Server Hop")
    SecHopCfg.CreateDropdown({
        Title = "Select Region to Hop",
        List = { "Any", "Singapore", "United States", "Brazil", "Germany", "India", "Netherlands", "Poland", "South Africa", "Hong Kong", "Indonesia", "Greece", "Qatar" },
        Search = true,
        Selected = false,
        Default = Config.Get("Hop Server Region", "Any"),
    }, function(v) Config.Save("Hop Server Region", v) end)
    SecHopCfg.CreateSlider({ Title = "Time Hop Server", Min = 0, Max = 60, Default = Config.Get("Time Hop Server", 10) }, function(v)
        Config.Save("Time Hop Server", v)
    end)

    local SecTyrantCfg = PageSetFarm.CreateSection("Tyrant Farm")
    SecTyrantCfg.CreateToggle({ Title = "Use Cannon to Break Vases", Default = Config.Get("Use Cannon to Break Vases", true) }, function(on)
        Config.Save("Use Cannon to Break Vases", on)
    end)

    -- Combat & Buff Background Runners (auto-start if enabled in Settings)
    RealKid.SpawnLoop("CombatBuffRunner", 0.5, function()
        local char = LocalPlayer.Character
        if not char then return end
        if Settings["Auto Turn On Buso"] ~= false and not char:FindFirstChild("HasBuso") then
            local hasLayer = false
            for _, c in ipairs(char:GetChildren()) do
                if string.match(c.Name, "_BusoLayer1") then hasLayer = true; break end
            end
            if not hasLayer then World.CommF("Buso") end
        end
        if Settings["Auto Turn On Observation"] then
            local blur = RealKid.GetService("Lighting"):FindFirstChild("Blur")
            if blur and not blur.Enabled then
                local vim = RealKid.GetService("VirtualInputManager")
                vim:SendKeyEvent(true, "E", false, game)
                task.wait(0.05)
                vim:SendKeyEvent(false, "E", false, game)
            end
        end
        if Settings["Auto Turn On V3"] then World.CommE("ActivateAbility") end
        if Settings["Auto Turn On V4"] then Combat.TurnOnV4() end
    end)

    local lastKillAuraAt = 0
    RealKid.SpawnLoop("FastAttackRunner", 0.02, function()
        if Settings["Fast Attack"] == false then return end
        local mob = RealKid.Genv.SmartMob
        if not mob or not World.IsMobAlive(mob) then return end
        local char = LocalPlayer.Character
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        if hrp and (hrp.Position - mob.HumanoidRootPart.Position).Magnitude <= 85 then
            local activeWeapon = Settings["Select Weapon"] or "Melee"
            if activeWeapon == "Blox Fruit" then
                if Combat.UseFruitM1(mob) then return end
            end
            Combat.AttackFunction(80, mob)
        end
    end)

    RealKid.SpawnLoop("AutoClickAndDragonStorm", 0.05, function()
        if Settings["Auto Click"] then
            local fruit = Combat.NameWeapon("Blox Fruit")
            if fruit and LocalPlayer.Character and LocalPlayer.Character:FindFirstChild(fruit) then
                local hits = Combat.AttackAOE(80, true)
                if hits and hits[1] then Combat.UseFruitM1(hits[1][1]) end
            else
                Combat.AttackSuperTrial()
            end
        end
        local wantDragonAura = Settings["Kill Aura With DragonStorm"] or Settings["Fast Kill Aura Dragon Storm (RISK)"]
        local wantZoneAura = Settings["Kill Aura Only Raid And Volcano"]
        if wantDragonAura or wantZoneAura then
            local map = World.GetMap()
            local inRaidOrVolcano = World.CheckIsPlayingRaid() or (map and map:FindFirstChild("PrehistoricIsland") ~= nil)
            if (not wantZoneAura) or inRaidOrVolcano then
                local delaySec = Settings["Fast Kill Aura Dragon Storm (RISK)"] and 0 or (tonumber(Settings["Time Delay Kill"]) or 0.1)
                if (os.clock() - lastKillAuraAt) >= delaySec then
                    local char = LocalPlayer.Character
                    local auraMob = Combat.DetectMobAura(150)
                    if auraMob and auraMob:FindFirstChild("HumanoidRootPart") then
                        lastKillAuraAt = os.clock()
                        if wantDragonAura and char and char:FindFirstChild("Dragonstorm") then
                            Combat.SpamGunDragonStorm(auraMob.HumanoidRootPart, Settings["Fast Kill Aura Dragon Storm (RISK)"])
                        elseif wantZoneAura then
                            Combat.ClickM1(auraMob, true)
                        end
                    end
                end
            end
        end
        if Settings["Double Damage (Blox Fruit)"] and Settings["Start Farm"] then
            if Settings["Select Weapon"] == "Melee" or Settings["Select Weapon"] == "Sword" then
                local smartMob = RealKid.Genv.SmartMob
                if smartMob and World.IsMobAlive(smartMob) then
                    local tool = Combat.NameWeapon("Blox Fruit", true)
                    local lcr = tool and tool:FindFirstChild("LeftClickRemote")
                    local hrp = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
                    if lcr and hrp and (smartMob.HumanoidRootPart.Position - hrp.Position).Magnitude < 70 then
                        pcall(lcr.FireServer, lcr, (smartMob.HumanoidRootPart.Position - hrp.Position).Unit, 1)
                    end
                end
            end
        end
        if Settings["Tween Safe if have Items"] and World.HasAnyRareItem() then
            if not (Combat.CheckNameBoss("Darkbeard") and Settings["Attack Darkbeard"]) and not (World.DetectItemPlr("Fist of Darkness") and Settings["Summon Darkbeard"]) then
                Nav.ToTarget(World.IsSea2 and CFrame.new(-385.25, 73.04, 297.38) or CFrame.new(-12463.87, 374.91, -7523.77))
            end
        end
    end)

    -- Page 5: Hold and Select Skill
    Loader.SetProgress(44, "Loading Skills")
    local PageSkills = Main.CreatePage({ Page_Name = "Hold and Select Skill", Page_Title = "Select & Hold Skills" })
    local SecSelSkill = PageSkills.CreateSection("Select Skills")
    local function addSkillSelect(cat, keys)
        local keyName = "Select Skills " .. cat
        Config.EnsureAllTrueDefaults(keyName, keys)
        local base = {}
        for _, k in ipairs(keys) do base[k] = false end
        SecSelSkill.CreateDropdown({
            Title = keyName,
            List = Config.PrepareMultiSelectList(base, Settings[keyName], true),
            Search = false,
            Selected = true,
            Default = Settings[keyName],
        }, function(k, val)
            Config.Save(keyName, k, val)
        end)
    end
    addSkillSelect("Melee", { "Z", "X", "C" })
    addSkillSelect("Sword", { "Z", "X" })
    addSkillSelect("Gun", { "Z", "X" })
    addSkillSelect("Blox Fruit", { "Z", "X", "C", "V", "F" })

    local SecHoldSkill = PageSkills.CreateSection("Hold Skills")
    SecHoldSkill.CreateToggle({ Title = "Use skill fast dont hold", Default = Config.Get("Use skill fast dont hold", false) }, function(on)
        Config.Save("Use skill fast dont hold", on)
    end)
    local function addHoldSliders(cat, keys)
        local list = {}
        for _, k in ipairs(keys) do
            list[k] = { Title = k, KeyName = k, Min = 0, Max = 5, Default = Config.Get("Skill " .. k .. " " .. cat, 0.5), Precise = true }
        end
        SecHoldSkill.CreateDropdown({ Title = "Set Delay " .. cat, List = list, Slider = true }, function(_, entry)
            if entry and entry.KeyName then
                Config.Save("Skill " .. entry.KeyName .. " " .. cat, entry.Default)
            end
        end)
    end
    addHoldSliders("Melee", { "Z", "X", "C" })
    addHoldSliders("Sword", { "Z", "X" })
    addHoldSliders("Gun", { "Z", "X" })
    addHoldSliders("Blox Fruit", { "Z", "X", "C", "V", "F" })

    -- Page 6: Farming
    Loader.SetProgress(52, "Loading Farming")
    local PageFarm = Main.CreatePage({ Page_Name = "Farming", Page_Title = "Auto Farming & Quests" })
    local SecFarmMain = PageFarm.CreateSection("Main Farming")
    local SecSecret = PageFarm.CreateSection("Secret Quest")
    local SecMastery = PageFarm.CreateSection("Mastery Farm")
    local SecMaterial = PageFarm.CreateSection("Farming Material")

    local progressLbl = SecSecret.CreateLabel({ Title = "Quest Progress: 0/17" })
    local currentLbl = SecSecret.CreateLabel({ Title = "Current Quest: Waiting" })

    SecSecret.CreateToggle({ Title = "Auto Secret Quest", Default = Config.Get("Auto Secret Quest", false) }, function(on)
        Config.Save("Auto Secret Quest", on)
        if on then Farm.StartAutoSecretQuest(progressLbl, currentLbl) end
    end)
    SecSecret.CreateToggle({ Title = "Auto Eat Fruit To Do Quest", Default = Config.Get("Auto Eat Fruit To Do Quest", true) }, function(on)
        Config.Save("Auto Eat Fruit To Do Quest", on)
    end)
    if Settings["Auto Secret Quest"] then
        Farm.StartAutoSecretQuest(progressLbl, currentLbl)
    end

    SecFarmMain.CreateDropdown({
        Title = "Select Method Farm",
        List = { "Level Farm", "Farm Bones", "Farm Katakuri", "Farm Tyrant of the Skies", "Aura Farm" },
        Search = false,
        Selected = false,
        Default = Config.Get("Select Method Farm", "Level Farm"),
    }, function(v) Config.Save("Select Method Farm", v) end)
    SecFarmMain.CreateSlider({ Title = "Distance Farm Aura", Min = 0, Max = 1000, Default = Config.Get("Distance Farm Aura", 300) }, function(v)
        Config.Save("Distance Farm Aura", v)
    end)
    SecFarmMain.CreateSlider({ Title = "Max Missing Tyrant Eyes", Min = 0, Max = 4, Default = Config.Get("Max Missing Tyrant Eyes", 0) }, function(v)
        Config.Save("Max Missing Tyrant Eyes", v)
    end)
    SecFarmMain.CreateToggle({ Title = "Ignore Attack Katakuri", Default = Config.Get("Ignore Attack Katakuri", false) }, function(on)
        Config.Save("Ignore Attack Katakuri", on)
    end)
    SecFarmMain.CreateToggle({ Title = "Ignore Summon and Attack Tyrant of the sky", Default = Config.Get("Ignore Summon and Attack Tyrant of the sky", false) }, function(on)
        Config.Save("Ignore Summon and Attack Tyrant of the sky", on)
    end)
    SecFarmMain.CreateToggle({ Title = "Hop Find Katakuri", Default = Config.Get("Hop Find Katakuri", false) }, function(on)
        Config.Save("Hop Find Katakuri", on)
    end)
    SecFarmMain.CreateToggle({ Title = "Hop Find Less Eyes for Tyrant", Desc = "Hop until Tyrant missing eyes <= slider", Default = Config.Get("Hop Find Less Eyes for Tyrant", false) }, function(on)
        Config.Save("Hop Find Less Eyes for Tyrant", on)
    end)
    SecFarmMain.CreateToggle({ Title = "Auto Quest [Katakuri/Bone/Tyrant]", Default = Config.Get("Auto Quest [Katakuri/Bone/Tyrant]", false) }, function(on)
        Config.Save("Auto Quest [Katakuri/Bone/Tyrant]", on)
    end)
    SecFarmMain.CreateToggle({ Title = "Start Farm", Default = Config.Get("Start Farm", false) }, function(on)
        Config.Save("Start Farm", on)
        if not on and not Nav.ToggleNoclip() then
            Nav.TweenManager.CancelCurrent()
        end
    end)

    SecMastery.CreateDropdown({
        Title = "Select Method Farm Mastery",
        List = { "Blox Fruit", "Gun" },
        Search = false,
        Selected = false,
        Default = Config.Get("Select Method Farm Mastery", "Blox Fruit"),
    }, function(v) Config.Save("Select Method Farm Mastery", v) end)
    SecMastery.CreateSlider({ Title = "Health %", Min = 0, Max = 100, Default = Config.Get("Health %", 40) }, function(v)
        Config.Save("Health %", v)
    end)
    SecMastery.CreateToggle({ Title = "Farm Mastery", Default = Config.Get("Farm Mastery", false) }, function(on)
        Config.Save("Farm Mastery", on)
        if on and not Settings["Start Farm"] then
            RealKid.UI.CreateNoti({ Title = RealKid.Name, Desc = "Enable Start Farm to begin Mastery farming.", ShowTime = 4 })
        end
    end)

    SecMaterial.CreateDropdown({
        Title = "Select Material",
        List = Quest.TableMaterials,
        Search = true,
        Selected = false,
        Default = Config.Get("Select Material", Quest.TableMaterials[1]),
    }, function(v) Config.Save("Select Material", v) end)
    SecMaterial.CreateToggle({ Title = "Farm Material", Default = Config.Get("Farm Material", false) }, function(on)
        Config.Save("Farm Material", on)
        if on and not Settings["Start Farm"] then
            RealKid.UI.CreateNoti({ Title = RealKid.Name, Desc = "Enable Start Farm to begin Material farming.", ShowTime = 4 })
        end
    end)

    RealKid.SpawnLoop("MainFarmLoop", 0.02, function()
        if Settings["Start Farm"] then
            Farm.RunTick()
        end
    end)
end

--==============================================================================
-- SECTION 7: Stack Farming & Items/Quests Modules
--==============================================================================
function RealKid.Modules.BuildStackAndItemsPages(Main, Loader)
    local World = RealKid.World
    local Nav = RealKid.Nav
    local Combat = RealKid.Combat
    local Quest = RealKid.Quest
    local Config = RealKid.Config
    local Settings = RealKid.Settings
    local LocalPlayer = RealKid.Player
    local ReplicatedStorage = RealKid.GetService("ReplicatedStorage")

    local function engageSimple(mob, yOff)
        if not mob or not World.IsMobAlive(mob) then return end
        Nav.ToTarget(mob.HumanoidRootPart.CFrame * CFrame.new(0, yOff or 18, 0))
        local char = LocalPlayer.Character
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        if hrp and (hrp.Position - mob.HumanoidRootPart.Position).Magnitude <= 75 then
            mob.HumanoidRootPart.AssemblyLinearVelocity = Vector3.zero
            mob.HumanoidRootPart.AssemblyAngularVelocity = Vector3.zero
            Combat.BringMob(mob)
            Combat.ClickM1(mob, false)
            if Settings["Use Skills + M1"] then
                Combat.AutoAllSkill(mob.HumanoidRootPart.CFrame)
            end
        end
    end

    --==========================================================================
    -- Page 7: Stack Farming (Completed past 41%)
    --==========================================================================
    Loader.SetProgress(60, "Loading Stack Farming")
    local PageStack = Main.CreatePage({ Page_Name = "Stack Farming", Page_Title = "World Progression, Bosses & Collectibles" })

    local SecWorld = PageStack.CreateSection("Auto World")
    SecWorld.CreateToggle({ Title = "Auto New World", Default = Config.Get("Auto New World", false) }, function(on)
        Config.Save("Auto New World", on)
    end)
    SecWorld.CreateToggle({ Title = "Auto Third World", Default = Config.Get("Auto Third World", false) }, function(on)
        Config.Save("Auto Third World", on)
    end)

    local SecFruitStack = PageStack.CreateSection("Devil Fruit & Rare Chest")
    SecFruitStack.CreateToggle({ Title = "Collect Chest When Server Spawn God's Chalice or Fist of Darkness", Default = Config.Get("Collect Chest When Server Spawn God's Chalice or Fist of Darkness", false) }, function(on)
        Config.Save("Collect Chest When Server Spawn God's Chalice or Fist of Darkness", on)
    end)
    SecFruitStack.CreateToggle({ Title = "Teleport To Fruit", Default = Config.Get("Teleport To Fruit", false) }, function(on)
        Config.Save("Teleport To Fruit", on)
    end)
    SecFruitStack.CreateToggle({ Title = "Teleport To Fruit [ Hop Server ]", Default = Config.Get("Teleport To Fruit [ Hop Server ]", false) }, function(on)
        Config.Save("Teleport To Fruit [ Hop Server ]", on)
    end)

    local SecEvents = PageStack.CreateSection("Event Game")
    SecEvents.CreateToggle({ Title = "Auto Factory", Default = Config.Get("Auto Factory", false) }, function(on)
        Config.Save("Auto Factory", on)
    end)
    SecEvents.CreateToggle({ Title = "Auto Pirate Raid", Default = Config.Get("Auto Pirate Raid", false) }, function(on)
        Config.Save("Auto Pirate Raid", on)
    end)

    local SecRipIndra = PageStack.CreateSection("Boss Rip Indra")
    SecRipIndra.CreateToggle({ Title = "Auto Elite Hunter", Default = Config.Get("Auto Elite Hunter", false) }, function(on)
        Config.Save("Auto Elite Hunter", on)
    end)
    SecRipIndra.CreateToggle({ Title = "Hop Server Elite Hunter", Desc = "Hop if safe or seeking Elite Hunter", Default = Config.Get("Hop Server Elite Hunter", false) }, function(on)
        Config.Save("Hop Server Elite Hunter", on)
    end)
    SecRipIndra.CreateToggle({ Title = "Auto Touch Pad Haki", Default = Config.Get("Auto Touch Pad Haki", false) }, function(on)
        Config.Save("Auto Touch Pad Haki", on)
    end)
    SecRipIndra.CreateToggle({ Title = "Auto Summon Rip Indra", Default = Config.Get("Auto Summon Rip Indra", false) }, function(on)
        Config.Save("Auto Summon Rip Indra", on)
    end)
    SecRipIndra.CreateToggle({ Title = "Attack Rip Indra", Default = Config.Get("Attack Rip Indra", false) }, function(on)
        Config.Save("Attack Rip Indra", on)
    end)

    local SecSoulReaper = PageStack.CreateSection("Boss Soul Reaper")
    SecSoulReaper.CreateToggle({ Title = "Attack Soul Reaper", Default = Config.Get("Attack Soul Reaper", false) }, function(on)
        Config.Save("Attack Soul Reaper", on)
    end)
    SecSoulReaper.CreateToggle({ Title = "Summon Soul Reaper", Default = Config.Get("Summon Soul Reaper", false) }, function(on)
        Config.Save("Summon Soul Reaper", on)
    end)

    local SecDoughKing = PageStack.CreateSection("Boss Dough King")
    SecDoughKing.CreateToggle({ Title = "Attack Dough King", Default = Config.Get("Attack Dough King", false) }, function(on)
        Config.Save("Attack Dough King", on)
    end)
    SecDoughKing.CreateToggle({ Title = "Summon Dough King", Default = Config.Get("Summon Dough King", false) }, function(on)
        Config.Save("Summon Dough King", on)
        if on and not Settings["Attack Dough King"] then
            RealKid.UI.CreateNoti({ Title = RealKid.Name, Desc = "Tip: Also enable Attack Dough King!", ShowTime = 4 })
        end
    end)
    SecDoughKing.CreateToggle({ Title = "Hop Find Dough King", Default = Config.Get("Hop Find Dough King", false) }, function(on)
        Config.Save("Hop Find Dough King", on)
    end)

    local SecDarkbeard = PageStack.CreateSection("Boss Darkbeard")
    SecDarkbeard.CreateToggle({ Title = "Attack Darkbeard", Default = Config.Get("Attack Darkbeard", false) }, function(on)
        Config.Save("Attack Darkbeard", on)
    end)
    SecDarkbeard.CreateToggle({ Title = "Summon Darkbeard", Default = Config.Get("Summon Darkbeard", false) }, function(on)
        Config.Save("Summon Darkbeard", on)
    end)

    local SecBossGeneral = PageStack.CreateSection("Boss & Mob Target")
    local bossList = {
        "The Gorilla King", "Bobby", "Yeti", "Mob Leader", "Vice Admiral", "Warden", "Chief Warden",
        "Swan", "Magma Admiral", "Fishman Lord", "Wysper", "Thunder God", "Cyborg", "Saber Expert",
        "Diamond", "Jeremy", "Fajita", "Don Swan", "Smoke Admiral", "Cursed Captain", "Darkbeard",
        "Order", "Awakened Ice Admiral", "Tide Keeper", "Stone", "Island Empress", "Kilo Admiral",
        "Captain Elephant", "Beautiful Pirate", "Cake Queen", "Longma", "Soul Reaper",
        "Cake Prince", "Dough King", "rip_indra True Form", "Tyrant of the Skies",
    }
    SecBossGeneral.CreateDropdown({
        Title = "Select Boss",
        List = bossList,
        Search = true,
        Selected = false,
        Default = Config.Get("Select Boss", bossList[1]),
    }, function(v) Config.Save("Select Boss", v) end)
    SecBossGeneral.CreateToggle({ Title = "Kill Boss", Default = Config.Get("Kill Boss", false) }, function(on)
        Config.Save("Kill Boss", on)
    end)
    SecBossGeneral.CreateBox({ Title = "Target Mob Name (for Kill Mob)", Placeholder = "Exact mob name..." }, function(v)
        Config.Save("Select Mob", tostring(v or ""))
    end)
    SecBossGeneral.CreateToggle({ Title = "Kill Mob", Default = Config.Get("Kill Mob", false) }, function(on)
        Config.Save("Kill Mob", on)
    end)
    SecBossGeneral.CreateToggle({ Title = "Auto Attack All Mob and Boss", Default = Config.Get("Auto Attack All Mob and Boss", false) }, function(on)
        Config.Save("Auto Attack All Mob and Boss", on)
    end)

    local SecCollect = PageStack.CreateSection("Chest, Berry, Bone & Observation")
    SecCollect.CreateToggle({ Title = "Auto Chest", Default = Config.Get("Auto Chest", false) }, function(on)
        Config.Save("Auto Chest", on)
    end)
    SecCollect.CreateToggle({ Title = "Auto Collect Berry", Default = Config.Get("Auto Collect Berry", false) }, function(on)
        Config.Save("Auto Collect Berry", on)
    end)
    SecCollect.CreateToggle({ Title = "Auto Collect Bone", Default = Config.Get("Auto Collect Bone", false) }, function(on)
        Config.Save("Auto Collect Bone", on)
    end)
    SecCollect.CreateButton({ Title = "Random Surprise Bone (50 Bones)" }, function()
        World.CommF("Bones", "Buy", 1, 1)
    end)
    SecCollect.CreateToggle({ Title = "Farm Observation", Default = Config.Get("Farm Observation", false) }, function(on)
        Config.Save("Farm Observation", on)
    end)
    SecCollect.CreateToggle({ Title = "Auto UP Observation V2", Default = Config.Get("Auto UP Observation V2", false) }, function(on)
        Config.Save("Auto UP Observation V2", on)
    end)

    local function findNearestChest()
        local char = LocalPlayer.Character
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        if not hrp then return nil end
        local chests = workspace:FindFirstChild("ChestModels")
        local best, bestDist = nil, math.huge
        if chests then
            for _, ch in ipairs(chests:GetChildren()) do
                if ch:IsA("Model") or ch:IsA("BasePart") then
                    local pos = ch:GetPivot().Position
                    local d = (pos - hrp.Position).Magnitude
                    if d < bestDist then
                        bestDist = d
                        best = ch
                    end
                end
            end
        end
        if not best then
            for _, obj in ipairs(workspace:GetChildren()) do
                if (obj.Name == "Chest1" or obj.Name == "Chest2" or obj.Name == "Chest3") and obj:IsA("BasePart") then
                    local d = (obj.Position - hrp.Position).Magnitude
                    if d < bestDist then
                        bestDist = d
                        best = obj
                    end
                end
            end
        end
        return best
    end

    local function findNearestFruit()
        local char = LocalPlayer.Character
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        if not hrp then return nil end
        local best, bestDist = nil, math.huge
        for _, obj in ipairs(workspace:GetChildren()) do
            if (obj:IsA("Tool") or (obj:IsA("Model") and string.find(obj.Name, "Fruit", 1, true))) and obj:FindFirstChild("Handle") then
                local d = (obj.Handle.Position - hrp.Position).Magnitude
                if d < bestDist then
                    bestDist = d
                    best = obj
                end
            end
        end
        return best
    end

    RealKid.SpawnLoop("StackFarmingRunner", 0.06, function()
        local lvl = World.GetLevel()

        -- Auto New World (Sea 1 -> Sea 2)
        if Settings["Auto New World"] and World.IsSea1 and lvl >= 700 then
            local prog = World.CommF("DressrosaQuestProgress")
            if prog == 0 or prog == nil then
                Nav.ToTarget(CFrame.new(4849.29, 5.65, 719.61))
                World.CommF("DressrosaQuestProgress", "Detective")
            elseif prog == 1 then
                local iceAdm = Combat.CheckNameBoss("Ice Admiral")
                if iceAdm then engageSimple(iceAdm) else Nav.ToTarget(CFrame.new(1347.71, 37.37, -1325.64)) end
            else
                World.CommF("TravelDressrosa")
            end
            return
        end

        -- Auto Third World (Sea 2 -> Sea 3)
        if Settings["Auto Third World"] and World.IsSea2 and lvl >= 1500 then
            local prog = World.CommF("ZQuestProgress", "Check")
            if prog == 1 then
                World.CommF("TravelZou")
            else
                local indra = Combat.CheckNameBoss("rip_indra")
                if indra then
                    engageSimple(indra)
                else
                    World.CommF("ZQuestProgress", "Begin")
                    local bart = World.CommF("BartiloQuestProgress")
                    if bart == 0 then
                        local sw = Combat.DetectMob("Swan Pirate")
                        if sw then engageSimple(sw) else Nav.ToTarget(CFrame.new(1057, 137, 1242)) end
                    elseif bart == 1 then
                        local jer = Combat.CheckNameBoss("Jeremy")
                        if jer then engageSimple(jer) else Nav.ToTarget(CFrame.new(2173, 449, 853)) end
                    else
                        World.CommF("ZQuestProgress", "Check")
                    end
                end
            end
            return
        end

        -- Teleport To Fruit
        if Settings["Teleport To Fruit"] or Settings["Teleport To Fruit [ Hop Server ]"] then
            local fruit = findNearestFruit()
            if fruit and fruit:FindFirstChild("Handle") then
                Nav.ToTarget(fruit.Handle.CFrame)
                return
            elseif Settings["Teleport To Fruit [ Hop Server ]"] then
                World.HopToRandomServer()
                return
            end
        end

        -- Chests (Rare server spawn or Auto Chest)
        if Settings["Auto Chest"] or (Settings["Collect Chest When Server Spawn God's Chalice or Fist of Darkness"] and RealKid.Genv.GoCollectChest and not World.HasAnyRareItem()) then
            local chest = findNearestChest()
            if chest then
                local cf = chest:IsA("Model") and chest:GetPivot() or chest.CFrame
                Nav.ToTarget(cf)
                local char = LocalPlayer.Character
                local hrp = char and char:FindFirstChild("HumanoidRootPart")
                if hrp and (hrp.Position - cf.Position).Magnitude <= 12 then
                    Nav.TouchPortalPart(hrp, chest:IsA("BasePart") and chest or chest.PrimaryPart)
                end
                return
            end
        end

        -- Collect Berry
        if Settings["Auto Collect Berry"] then
            local map = World.GetMap()
            local bushes = map and map:FindFirstChild("BerryBushes")
            if bushes then
                for _, bush in ipairs(bushes:GetChildren()) do
                    if bush:IsA("Model") or bush:IsA("BasePart") then
                        for _, child in ipairs(bush:GetDescendants()) do
                            if child:IsA("ProximityPrompt") and child.Enabled then
                                Nav.ToTarget(bush:GetPivot())
                                if type(fireproximityprompt) == "function" then
                                    pcall(fireproximityprompt, child)
                                end
                                return
                            end
                        end
                    end
                end
            end
        end

        -- Collect Bone
        if Settings["Auto Collect Bone"] and World.IsSea3 then
            local boneMobs = { "Reborn Skeleton", "Demonic Soul", "Living Zombie", "Posessed Mummy" }
            local boneMob = Combat.DetectMob(boneMobs)
            if boneMob then
                engageSimple(boneMob)
            elseif not Combat.TeleportSpawnMob(boneMobs) then
                Nav.ToTarget(CFrame.new(-9509.35, 165, 5535.16))
            end
            return
        end

        -- Factory (Sea 2)
        if Settings["Auto Factory"] and World.IsSea2 then
            local core = Combat.CheckNameBoss("Core")
            if core then engageSimple(core, 10); return end
        end

        -- Pirate Raid (Sea 3)
        if Settings["Auto Pirate Raid"] and World.IsSea3 then
            local castlePos = Vector3.new(-5540, 314, -2960)
            local enemies = workspace:FindFirstChild("Enemies")
            if enemies then
                for _, m in ipairs(enemies:GetChildren()) do
                    if World.IsMobAlive(m) and (m.HumanoidRootPart.Position - castlePos).Magnitude <= 850 then
                        engageSimple(m)
                        return
                    end
                end
            end
        end

        -- Elite Hunter
        if Settings["Auto Elite Hunter"] and World.IsSea3 then
            if Settings["Hop Server Elite Hunter"] and World.DetectItemPlr("God's Chalice") then
                Nav.ToTarget(CFrame.new(-12463.87, 374.91, -7523.77))
                return
            end
            local elite = World.DetectEliteHunter()
            if elite then
                if not Quest.HasActiveQuest() then World.CommF("EliteHunter") end
                engageSimple(elite)
                return
            elseif Settings["Hop Server Elite Hunter"] then
                World.HopToRandomServer()
                return
            end
        end

        -- Rip Indra (Haki Pads + Summon + Attack)
        if Settings["Auto Touch Pad Haki"] and World.IsSea3 then
            local map = World.GetMap()
            local bc = map and map:FindFirstChild("Boat Castle")
            local pads = bc and bc:FindFirstChild("Summoner")
            local circles = pads and pads:FindFirstChild("Circle")
            if circles then
                for _, pad in ipairs(circles:GetChildren()) do
                    if pad:IsA("BasePart") and pad.BrickColor ~= BrickColor.new("Lime green") then
                        Nav.ToTarget(pad.CFrame)
                        task.wait(0.25)
                    end
                end
            end
        end
        if Settings["Auto Summon Rip Indra"] and World.IsSea3 and World.DetectItemPlr("God's Chalice") then
            Nav.ToTarget(CFrame.new(-5561, 314, -2663))
        end
        if Settings["Attack Rip Indra"] and World.IsSea3 then
            local indra = Combat.CheckNameBoss({ "rip_indra True Form", "rip_indra" })
            if indra then engageSimple(indra); return end
        end

        -- Soul Reaper
        if Settings["Summon Soul Reaper"] and World.IsSea3 and World.DetectItemPlr("Hallow Essence") then
            Nav.ToTarget(CFrame.new(-8932, 146, 6062))
        end
        if Settings["Attack Soul Reaper"] and World.IsSea3 then
            local sr = Combat.CheckNameBoss("Soul Reaper")
            if sr then engageSimple(sr); return end
        end

        -- Dough King
        if Settings["Summon Dough King"] and World.IsSea3 and World.DetectItemPlr("Sweet Chalice") then
            World.CommF("CakePrinceSpawner")
        end
        if Settings["Attack Dough King"] and World.IsSea3 then
            local dk = Combat.CheckNameBoss("Dough King")
            if dk then engageSimple(dk); return
            elseif Settings["Hop Find Dough King"] then
                World.HopToRandomServer(); return
            end
        end

        -- Darkbeard
        if Settings["Summon Darkbeard"] and World.IsSea2 and World.DetectItemPlr("Fist of Darkness") then
            Nav.ToTarget(CFrame.new(3779, 15, -3498))
        end
        if Settings["Attack Darkbeard"] and World.IsSea2 then
            local db = Combat.CheckNameBoss("Darkbeard")
            if db then engageSimple(db); return end
        end

        -- General Kill Boss / Kill Mob / All
        if Settings["Kill Boss"] and Settings["Select Boss"] then
            local b = Combat.CheckNameBoss(Settings["Select Boss"])
            if b then engageSimple(b); return end
        end
        if Settings["Kill Mob"] and Settings["Select Mob"] and Settings["Select Mob"] ~= "" then
            local m = Combat.DetectMob(Settings["Select Mob"])
            if m then engageSimple(m); return else Combat.TeleportSpawnMob(Settings["Select Mob"]) end
        end
        if Settings["Auto Attack All Mob and Boss"] then
            local aura = Combat.DetectMobAura(1000)
            if aura then engageSimple(aura); return end
        end

        -- Farm Observation / Observation V2
        if Settings["Farm Observation"] then
            local char = LocalPlayer.Character
            local dodges = char and char:FindFirstChild("ObservationDodges")
            if dodges and dodges.Value > 0 then
                local mob = Combat.DetectMobAura(250)
                if mob then
                    Nav.ToTarget(mob.HumanoidRootPart.CFrame * CFrame.new(0, 0, 5))
                end
            else
                Nav.ToTarget(CFrame.new(0, 600, 0))
            end
        end
        if Settings["Auto UP Observation V2"] and World.IsSea3 then
            World.CommF("CitizenQuestProgress", "Citizen")
        end
    end)

    --==========================================================================
    -- Page 8: Items & Quests
    --==========================================================================
    Loader.SetProgress(70, "Loading Items & Quests")
    local PageItems = Main.CreatePage({ Page_Name = "Items And Quests", Page_Title = "Legendary Items, Races & Upgrades" })

    local SecSwords = PageItems.CreateSection("Sword Quests")
    SecSwords.CreateToggle({ Title = "Auto Saber (Sea 1)", Default = Config.Get("Auto Saber", false) }, function(on) Config.Save("Auto Saber", on) end)
    SecSwords.CreateToggle({ Title = "Auto Yama (30 Elite Hunters)", Default = Config.Get("Auto Yama", false) }, function(on) Config.Save("Auto Yama", on) end)
    SecSwords.CreateToggle({ Title = "Auto Tushita (Torches + Longma)", Default = Config.Get("Auto Tushita", false) }, function(on) Config.Save("Auto Tushita", on) end)
    SecSwords.CreateToggle({ Title = "Auto CDK (Cursed Dual Katana)", Default = Config.Get("Auto CDK", false) }, function(on) Config.Save("Auto CDK", on) end)
    SecSwords.CreateToggle({ Title = "Auto TTK (True Triple Katana)", Default = Config.Get("Auto TTK", false) }, function(on) Config.Save("Auto TTK", on) end)
    SecSwords.CreateToggle({ Title = "Auto Yoru Mini", Default = Config.Get("Auto Yoru Mini", false) }, function(on) Config.Save("Auto Yoru Mini", on) end)

    local SecGunFight = PageItems.CreateSection("Gun, Fighting & Hydra Quests")
    SecGunFight.CreateToggle({ Title = "Auto Soul Guitar", Default = Config.Get("Auto Soul Guitar", false) }, function(on) Config.Save("Auto Soul Guitar", on) end)
    SecGunFight.CreateToggle({ Title = "Auto Sharkman Master", Default = Config.Get("Auto Sharkman Master", false) }, function(on) Config.Save("Auto Sharkman Master", on) end)
    SecGunFight.CreateToggle({ Title = "Auto Quest Dojo Trainer", Default = Config.Get("Auto Quest Dojo Trainer", false) }, function(on) Config.Save("Auto Quest Dojo Trainer", on) end)
    SecGunFight.CreateToggle({ Title = "Auto Quest Dragon Hunter", Default = Config.Get("Auto Quest Dragon Hunter", false) }, function(on) Config.Save("Auto Quest Dragon Hunter", on) end)
    SecGunFight.CreateToggle({ Title = "Auto Rip Commander", Default = Config.Get("Auto Rip Commander", false) }, function(on) Config.Save("Auto Rip Commander", on) end)
    SecGunFight.CreateToggle({ Title = "Auto Destroy IDK", Default = Config.Get("Auto Destroy IDK", false) }, function(on) Config.Save("Auto Destroy IDK", on) end)

    local SecRaceUnlock = PageItems.CreateSection("Race & Haki Unlocks")
    SecRaceUnlock.CreateToggle({ Title = "Auto Get Ghoul", Default = Config.Get("Auto Get Ghoul", false) }, function(on) Config.Save("Auto Get Ghoul", on) end)
    SecRaceUnlock.CreateToggle({ Title = "Auto Get Cyborg", Default = Config.Get("Auto Get Cyborg", false) }, function(on) Config.Save("Auto Get Cyborg", on) end)
    SecRaceUnlock.CreateToggle({ Title = "Auto Get Rainbow Haki", Default = Config.Get("Auto Get Rainbow Haki", false) }, function(on) Config.Save("Auto Get Rainbow Haki", on) end)

    local SecUpgrades = PageItems.CreateSection("Blacksmith Upgrades & Mastery")
    SecUpgrades.CreateToggle({ Title = "Auto Upgrade Sword Inventory", Default = Config.Get("Auto Upgrade Sword Inventory", false) }, function(on) Config.Save("Auto Upgrade Sword Inventory", on) end)
    SecUpgrades.CreateToggle({ Title = "Auto Upgrade Gun Inventory", Default = Config.Get("Auto Upgrade Gun Inventory", false) }, function(on) Config.Save("Auto Upgrade Gun Inventory", on) end)
    SecUpgrades.CreateToggle({ Title = "Auto Farm Mastery 600 Sword In Inventory", Default = Config.Get("Auto Farm Mastery 600 Sword In Inventory", false) }, function(on) Config.Save("Auto Farm Mastery 600 Sword In Inventory", on) end)

    RealKid.SpawnLoop("ItemsAndQuestsRunner", 0.35, function()
        -- Auto Saber (Sea 1)
        if Settings["Auto Saber"] and World.IsSea1 and not World.CheckItemInventory("Saber") then
            local prog = World.CommF("ProQuestProgress")
            if type(prog) == "table" and not prog.UsedTorch then
                local map = World.GetMap()
                local jungle = map and map:FindFirstChild("Jungle")
                local junglePlates = jungle and jungle:FindFirstChild("QuestPlates")
                if junglePlates then
                    for _, plate in ipairs(junglePlates:GetChildren()) do
                        local btn = plate:FindFirstChild("Button")
                        if btn and btn:FindFirstChild("TouchInterest") then
                            Nav.ToTarget(btn.CFrame); return
                        end
                    end
                end
            end
            local saberBoss = Combat.CheckNameBoss("Saber Expert")
            if saberBoss then engageSimple(saberBoss); return end
            local mobLeader = Combat.CheckNameBoss("Mob Leader")
            if mobLeader then engageSimple(mobLeader); return end
        end

        -- Auto Yama (Sea 3)
        if Settings["Auto Yama"] and World.IsSea3 and not World.CheckItemInventory("Yama") then
            local kills = tonumber(World.CommF("EliteHunter", "Progress")) or 0
            if kills >= 30 then
                Nav.ToTarget(CFrame.new(5247, 7, 1097))
                local map = World.GetMap()
                local wf = map and map:FindFirstChild("Waterfall")
                local yamaModel = wf and wf:FindFirstChild("SealedKatana")
                if yamaModel and yamaModel:FindFirstChild("Hitbox") and type(fireclickdetector) == "function" then
                    pcall(fireclickdetector, yamaModel.Hitbox:FindFirstChildOfClass("ClickDetector"))
                end
            else
                local elite = World.DetectEliteHunter()
                if elite then engageSimple(elite) end
            end
            return
        end

        -- Auto Tushita (Sea 3)
        if Settings["Auto Tushita"] and World.IsSea3 and not World.CheckItemInventory("Tushita") then
            local longma = Combat.CheckNameBoss("Longma")
            if longma then engageSimple(longma); return end
            if Combat.CheckNameBoss("rip_indra True Form") then
                Nav.ToTarget(CFrame.new(5714, 28, 253))
            end
            return
        end

        -- Auto CDK (Sea 3)
        if Settings["Auto CDK"] and World.IsSea3 and not World.CheckItemInventory("Cursed Dual Katana") then
            local cdkBoss = Combat.CheckNameBoss("Cursed Skeleton Boss")
            if cdkBoss then engageSimple(cdkBoss) else World.CommF("CDKQuest", "OpenDoor") end
            return
        end

        -- Auto TTK (Sea 2)
        if Settings["Auto TTK"] and World.IsSea2 and not World.CheckItemInventory("True Triple Katana") then
            World.CommF("MysteriousMan", "1")
            World.CommF("MysteriousMan", "2")
            local dealer = World.DetectNpc("Legendary Sword Dealer")
            if dealer and dealer:FindFirstChild("HumanoidRootPart") then
                Nav.ToTarget(dealer.HumanoidRootPart.CFrame)
                World.CommF("LegendarySwordDealer", "1")
                World.CommF("LegendarySwordDealer", "2")
                World.CommF("LegendarySwordDealer", "3")
            end
            return
        end

        -- Auto Soul Guitar (Sea 3 Full Moon)
        if Settings["Auto Soul Guitar"] and World.IsSea3 and not World.CheckItemInventory("Soul Guitar") then
            if World.CheckMoon() == "Full Moon" then
                Nav.ToTarget(CFrame.new(-8654, 142, 6160))
                local zombies = Combat.DetectMob({ "Living Zombie" })
                if zombies then engageSimple(zombies) end
            end
            return
        end

        -- Auto Yoru Mini (Sea 2 Dark Blade V2 / Darkbeard / Cursed Captain)
        if Settings["Auto Yoru Mini"] and World.IsSea2 and not World.CheckItemInventory("Dark Blade") then
            local boss = Combat.CheckNameBoss({ "Darkbeard", "Cursed Captain" })
            if boss then
                engageSimple(boss)
            else
                local npc = World.DetectNpc("Robotmega")
                if npc and npc:FindFirstChild("HumanoidRootPart") then
                    Nav.ToTarget(npc.HumanoidRootPart.CFrame)
                else
                    Nav.ToTarget(CFrame.new(-1961, 15, -3692))
                end
                World.CommF("DarkBlade")
            end
            return
        end

        -- Auto Sharkman Master (Sea 2 Tide Keeper -> Water Key -> Sharkman Teacher)
        if Settings["Auto Sharkman Master"] and World.IsSea2 then
            if World.DetectItemPlr("Water Key") then
                local teacher = World.DetectNpc("Sharkman Teacher")
                if teacher and teacher:FindFirstChild("HumanoidRootPart") then
                    Nav.ToTarget(teacher.HumanoidRootPart.CFrame)
                else
                    Nav.ToTarget(CFrame.new(-2604, 239, -10315))
                end
                World.CommF("BuySharkmanKarate")
            else
                local tk = Combat.CheckNameBoss("Tide Keeper")
                if tk then
                    engageSimple(tk)
                else
                    Nav.ToTarget(CFrame.new(-3570, 123, -11555))
                end
            end
            return
        end

        -- Auto Rip Commander / Rip Indra Event (Sea 3)
        if Settings["Auto Rip Commander"] and World.IsSea3 then
            local cmd = Combat.CheckNameBoss({ "Rip Commander", "rip_indra", "rip_indra True Form" })
            if cmd then
                engageSimple(cmd)
            else
                Nav.ToTarget(CFrame.new(-5561, 314, -2663))
            end
            return
        end

        -- Auto Destroy IDK (Sea 3 Hydra / Cake / Event Destroyables & Bosses)
        if Settings["Auto Destroy IDK"] and World.IsSea3 then
            local target = Combat.CheckNameBoss({ "Dough King", "Cake Queen", "Hydra Leader", "Island Empress" }) or Combat.DetectMobAura(350)
            if target then
                engageSimple(target)
                return
            end
        end

        -- Dojo Trainer & Dragon Hunter (Hydra Island Sea 3)
        if (Settings["Auto Quest Dojo Trainer"] or Settings["Auto Quest Dragon Hunter"]) and World.IsSea3 then
            World.CommF("DojoTrainer", "ClaimQuest")
            local mob = Combat.DetectMobAura(350)
            if mob then engageSimple(mob) end
            return
        end

        -- Ghoul & Cyborg
        if Settings["Auto Get Ghoul"] and World.IsSea2 and World.GetRace() ~= "Ghoul" then
            if World.DetectItemPlr("Hellfire Torch") then
                World.CommF("Ectoplasm", "BuyCheck", 4)
                World.CommF("Ectoplasm", "Change", 4)
            else
                local cc = Combat.CheckNameBoss("Cursed Captain")
                if cc then engageSimple(cc) end
            end
            return
        end
        if Settings["Auto Get Cyborg"] and World.IsSea2 and World.GetRace() ~= "Cyborg" then
            World.CommF("CyborgTrainer", "Buy")
            return
        end

        -- Rainbow Haki (Sea 3 Horned Man)
        if Settings["Auto Get Rainbow Haki"] and World.IsSea3 then
            World.CommF("HornedMan", "Bet")
            local targets = { "Stone", "Island Empress", "Kilo Admiral", "Captain Elephant", "Beautiful Pirate" }
            local boss = Combat.CheckNameBoss(targets)
            if boss then engageSimple(boss) end
            return
        end

        -- Upgrade Sword / Gun Inventory at Blacksmith
        if Settings["Auto Upgrade Sword Inventory"] or Settings["Auto Upgrade Gun Inventory"] then
            for _, item in ipairs(World.GetInventoryList()) do
                if (Settings["Auto Upgrade Sword Inventory"] and item.Type == "Sword")
                    or (Settings["Auto Upgrade Gun Inventory"] and item.Type == "Gun")
                then
                    World.CommF("Blacksmith", "Upgrade", item.Name)
                end
            end
        end

        -- Auto Farm Mastery 600 Sword In Inventory
        if Settings["Auto Farm Mastery 600 Sword In Inventory"] then
            local nextSword = nil
            for _, item in ipairs(World.GetInventoryList()) do
                if item.Type == "Sword" and (tonumber(item.Mastery) or 0) < 600 then
                    nextSword = item.Name
                    break
                end
            end
            RealKid.Genv.__BF_MasterySword = nextSword
            if nextSword and not World.CheckItemInventory(nextSword) then
                World.CommF("LoadItem", nextSword)
            end
        end
    end)
end

--==============================================================================
-- SECTION 8: Raids, Fruits, Sea Events, Race V4, Events, Players, ESP & Misc
--==============================================================================
function RealKid.Modules.BuildRaidSeaRaceMiscPages(Main, Loader)
    local World = RealKid.World
    local Nav = RealKid.Nav
    local Combat = RealKid.Combat
    local Config = RealKid.Config
    local Settings = RealKid.Settings
    local LocalPlayer = RealKid.Player
    local ReplicatedStorage = RealKid.GetService("ReplicatedStorage")
    local Players = RealKid.GetService("Players")
    local Lighting = RealKid.GetService("Lighting")
    local TeleportService = RealKid.GetService("TeleportService")
    local CoreGui = RealKid.GetService("CoreGui")

    local function engageRaidOrSea(mob, yOff)
        if not mob or not World.IsMobAlive(mob) then return end
        Nav.ToTarget(mob.HumanoidRootPart.CFrame * CFrame.new(0, yOff or 24, 0))
        local char = LocalPlayer.Character
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        if hrp and (hrp.Position - mob.HumanoidRootPart.Position).Magnitude <= 65 then
            Combat.BringMob(mob)
            Combat.ClickM1(mob, true)
            if Settings["Use Skills + M1"] then
                Combat.AutoAllSkill(mob.HumanoidRootPart.CFrame)
            end
        end
    end

    --==========================================================================
    -- Page 9: Raid & Fruit
    --==========================================================================
    Loader.SetProgress(80, "Loading Raid & Devil Fruit")
    local PageRaidFruit = Main.CreatePage({ Page_Name = "Raid And Fruit", Page_Title = "Raids, Dungeons & Devil Fruit" })

    local SecRaid = PageRaidFruit.CreateSection("Raid & Dungeon")
    local chipList = { "Flame", "Ice", "Quake", "Light", "Dark", "Spider", "Rumble", "Magma", "Buddha", "Sand", "Phoenix", "Dough" }
    SecRaid.CreateDropdown({
        Title = "Select Raid Chip",
        List = chipList,
        Search = true,
        Selected = false,
        Default = Config.Get("Select Raid Chip", "Flame"),
    }, function(v) Config.Save("Select Raid Chip", v) end)
    SecRaid.CreateToggle({ Title = "Auto Raid (Buy + Clear + Awaken)", Default = Config.Get("Auto Raid", false) }, function(on) Config.Save("Auto Raid", on) end)
    SecRaid.CreateToggle({ Title = "Auto Multi Raid", Default = Config.Get("Auto Multi Raid", false) }, function(on) Config.Save("Auto Multi Raid", on) end)
    SecRaid.CreateToggle({ Title = "Auto Buy Chip and Attack Law", Default = Config.Get("Auto Buy Chip and Attack Law", false) }, function(on) Config.Save("Auto Buy Chip and Attack Law", on) end)
    SecRaid.CreateDropdown({
        Title = "Select Weapon Dungeon",
        List = { "Melee", "Sword", "Blox Fruit" },
        Search = false,
        Selected = false,
        Default = Config.Get("Select Weapon Dungeon", "Melee"),
    }, function(v) Config.Save("Select Weapon Dungeon", v) end)
    SecRaid.CreateToggle({ Title = "Auto Attack Dungeon", Default = Config.Get("Auto Attack Dungeon", false) }, function(on) Config.Save("Auto Attack Dungeon", on) end)

    local SecFruit = PageRaidFruit.CreateSection("Devil Fruit")
    local fruitCatalog = {}
    pcall(function()
        local res = World.CommF("GetFruits", false)
        if type(res) == "table" then
            for _, f in pairs(res) do
                if f.Name then table.insert(fruitCatalog, f.Name) end
            end
        end
    end)
    if #fruitCatalog == 0 then
        fruitCatalog = { "Rocket-Rocket", "Spin-Spin", "Chop-Chop", "Spring-Spring", "Bomb-Bomb", "Smoke-Smoke", "Spike-Spike", "Flame-Flame", "Falcon-Falcon", "Ice-Ice", "Sand-Sand", "Dark-Dark", "Diamond-Diamond", "Light-Light", "Rubber-Rubber", "Barrier-Barrier", "Ghost-Ghost", "Magma-Magma", "Quake-Quake", "Buddha-Buddha", "Love-Love", "Spider-Spider", "Sound-Sound", "Phoenix-Phoenix", "Portal-Portal", "Rumble-Rumble", "Pain-Pain", "Blizzard-Blizzard", "Gravity-Gravity", "Mammoth-Mammoth", "T-Rex-T-Rex", "Dough-Dough", "Shadow-Shadow", "Venom-Venom", "Control-Control", "Spirit-Spirit", "Dragon (West)-Dragon (West)", "Dragon (East)-Dragon (East)", "Leopard-Leopard", "Kitsune-Kitsune" }
    end
    table.sort(fruitCatalog)
    local fruitMultiBase = {}
    for _, fn in ipairs(fruitCatalog) do fruitMultiBase[fn] = false end
    SecFruit.CreateDropdown({
        Title = "Select Sniper Fruits",
        List = Config.PrepareMultiSelectList(fruitMultiBase, Settings["Select Sniper Fruits"]),
        Search = true,
        Selected = true,
        Default = Settings["Select Sniper Fruits"],
    }, function(k, val) Config.Save("Select Sniper Fruits", k, val) end)
    SecFruit.CreateToggle({ Title = "Auto Buy Sniper Fruit", Default = Config.Get("Auto Buy Sniper Fruit", false) }, function(on) Config.Save("Auto Buy Sniper Fruit", on) end)
    SecFruit.CreateToggle({ Title = "Auto Random Fruit (Gacha)", Default = Config.Get("Auto Random Fruit", false) }, function(on) Config.Save("Auto Random Fruit", on) end)
    SecFruit.CreateToggle({ Title = "Auto Store Fruit", Default = Config.Get("Auto Store Fruit", false) }, function(on) Config.Save("Auto Store Fruit", on) end)
    SecFruit.CreateToggle({ Title = "Auto Close Gacha UI", Default = Config.Get("Auto Close Gacha UI", false) }, function(on) Config.Save("Auto Close Gacha UI", on) end)

    RealKid.SpawnLoop("RaidAndFruitRunner", 0.06, function()
        -- Auto Close Gacha UI
        if Settings["Auto Close Gacha UI"] then
            local pg = LocalPlayer:FindFirstChild("PlayerGui")
            local sw = pg and pg:FindFirstChild("SpinnerWindow")
            local closeBtn = sw and sw:FindFirstChild("CloseButton", true)
            if closeBtn and type(getconnections) == "function" then
                for _, conn in ipairs(getconnections(closeBtn.MouseButton1Click)) do pcall(conn.Fire, conn) end
                for _, conn in ipairs(getconnections(closeBtn.Activated)) do pcall(conn.Fire, conn) end
            end
        end

        -- Auto Random / Buy Sniper / Store Fruit
        if Settings["Auto Random Fruit"] then
            World.CommF("Cousin", "Buy")
        end
        if Settings["Auto Buy Sniper Fruit"] and type(Settings["Select Sniper Fruits"]) == "table" then
            for fruitKey, enabled in pairs(Settings["Select Sniper Fruits"]) do
                if enabled then
                    World.CommF("PurchaseRawFruit", fruitKey, false)
                end
            end
        end
        if Settings["Auto Store Fruit"] then
            for _, cont in ipairs({ LocalPlayer:FindFirstChild("Backpack"), LocalPlayer.Character }) do
                if cont then
                    for _, item in ipairs(cont:GetChildren()) do
                        if item:IsA("Tool") and string.find(item.Name, "Fruit", 1, true) then
                            local key = item:GetAttribute("OriginalName") or (string.gsub(item.Name, " Fruit", "") .. "-" .. string.gsub(item.Name, " Fruit", ""))
                            World.CommF("StoreFruit", key, item)
                        end
                    end
                end
            end
        end

        -- Auto Law / Order Raid (Sea 2)
        if Settings["Auto Buy Chip and Attack Law"] and World.IsSea2 then
            local order = Combat.CheckNameBoss("Order")
            if order then
                engageRaidOrSea(order)
            else
                if not World.DetectItemPlr("Microchip") then
                    World.CommF("BlackbeardReward", "Microchip", "1")
                    World.CommF("BlackbeardReward", "Microchip", "2")
                else
                    Nav.ToTarget(CFrame.new(-6217, 28, -5053))
                    local map = World.GetMap()
                    local ci = map and map:FindFirstChild("CircleIsland")
                    local btn = ci and ci:FindFirstChild("RaidSummon")
                    if btn and btn:FindFirstChild("Button") and btn.Button:FindFirstChild("Main") and type(fireclickdetector) == "function" then
                        pcall(fireclickdetector, btn.Button.Main:FindFirstChildOfClass("ClickDetector"))
                    end
                end
            end
            return
        end

        -- Auto Dungeon
        if Settings["Auto Attack Dungeon"] then
            local mob = Combat.DetectMobAura(350)
            if mob then
                Nav.ToTarget(mob.HumanoidRootPart.CFrame * CFrame.new(0, 22, 0))
                Combat.BringMob(mob)
                Combat.ClickM1(mob, true, Settings["Select Weapon Dungeon"] or "Melee")
            end
            return
        end

        -- Auto Raid / Multi Raid
        if Settings["Auto Raid"] or Settings["Auto Multi Raid"] then
            if World.CheckIsPlayingRaid() then
                local aura = Combat.DetectMobAura(450)
                if aura then
                    engageRaidOrSea(aura, 26)
                else
                    local wo = workspace:FindFirstChild("_WorldOrigin")
                    local locs = wo and wo:FindFirstChild("Locations")
                    if locs then
                        for i = 5, 1, -1 do
                            local isl = locs:FindFirstChild("Island " .. i)
                            if isl then
                                Nav.ToTarget(isl.CFrame * CFrame.new(0, 65, 0))
                                break
                            end
                        end
                    end
                end
                World.CommF("Awakener", "Awaken")
            else
                local chip = Settings["Select Raid Chip"] or "Flame"
                if not World.DetectItemPlr("Special Microchip") then
                    World.CommF("RaidsNpc", "Select", chip)
                else
                    local startCF = World.IsSea2 and CFrame.new(-6438, 250, -4501) or CFrame.new(-5017, 314, -2823)
                    Nav.ToTarget(startCF)
                    local char = LocalPlayer.Character
                    local hrp = char and char:FindFirstChild("HumanoidRootPart")
                    if hrp and (hrp.Position - startCF.Position).Magnitude <= 20 then
                        local map = World.GetMap()
                        local summon = nil
                        if World.IsSea2 then
                            local ci = map and map:FindFirstChild("CircleIsland")
                            summon = ci and ci:FindFirstChild("RaidSummon2")
                        else
                            local bc = map and map:FindFirstChild("Boat Castle")
                            summon = bc and bc:FindFirstChild("RaidSummon2")
                        end
                        local cd = summon and summon:FindFirstChild("Button") and summon.Button:FindFirstChild("Main") and summon.Button.Main:FindFirstChildOfClass("ClickDetector")
                        if cd and type(fireclickdetector) == "function" then
                            pcall(fireclickdetector, cd)
                        end
                    end
                end
            end
        end
    end)

    --==========================================================================
    -- Page 10: Sea Events, Mirage, Race V4 & Islands
    --==========================================================================
    Loader.SetProgress(88, "Loading Sea Events & Race V4")
    local PageSeaRace = Main.CreatePage({ Page_Name = "Sea And Race V4", Page_Title = "Sea Events, Mirage, Prehistoric & Race V4" })

    local SecSea = PageSeaRace.CreateSection("Sea Events & Leviathan")
    SecSea.CreateToggle({ Title = "Auto Sea Event", Default = Config.Get("Auto Sea Event", false) }, function(on) Config.Save("Auto Sea Event", on) end)
    SecSea.CreateToggle({ Title = "Auto Shipwright", Default = Config.Get("Auto Shipwright", false) }, function(on) Config.Save("Auto Shipwright", on) end)
    SecSea.CreateToggle({ Title = "Auto Fishing", Default = Config.Get("Auto Fishing", false) }, function(on) Config.Save("Auto Fishing", on) end)
    SecSea.CreateToggle({ Title = "Teleport Frozen Dimension", Default = Config.Get("Teleport Frozen Dimension", false) }, function(on) Config.Save("Teleport Frozen Dimension", on) end)
    SecSea.CreateToggle({ Title = "Multi Find Leviathan", Default = Config.Get("Multi Find Leviathan", false) }, function(on) Config.Save("Multi Find Leviathan", on) end)
    SecSea.CreateToggle({ Title = "Auto Attack Leviathan", Default = Config.Get("Auto Attack Leviathan", false) }, function(on) Config.Save("Auto Attack Leviathan", on) end)
    SecSea.CreateToggle({ Title = "Auto Fire Shoot Heart Leviathan", Default = Config.Get("Auto Fire Shoot Heart Leviathan", false) }, function(on) Config.Save("Auto Fire Shoot Heart Leviathan", on) end)

    local SecMirageV4 = PageSeaRace.CreateSection("Mirage & Race V4")
    SecMirageV4.CreateToggle({ Title = "Auto Find Mirage", Default = Config.Get("Auto Find Mirage", false) }, function(on) Config.Save("Auto Find Mirage", on) end)
    SecMirageV4.CreateToggle({ Title = "Auto Pull Lever", Default = Config.Get("Auto Pull Lever", false) }, function(on) Config.Save("Auto Pull Lever", on) end)
    SecMirageV4.CreateToggle({ Title = "Teleport Acient Clock", Default = Config.Get("Teleport Acient Clock", false) }, function(on) Config.Save("Teleport Acient Clock", on) end)
    SecMirageV4.CreateToggle({ Title = "Auto Upgrade Race V2-V3", Default = Config.Get("Auto Upgrade Race V2-V3", false) }, function(on) Config.Save("Auto Upgrade Race V2-V3", on) end)
    SecMirageV4.CreateToggle({ Title = "Auto Trial", Default = Config.Get("Auto Trial", false) }, function(on) Config.Save("Auto Trial", on) end)
    SecMirageV4.CreateToggle({ Title = "Auto Finish Train Quest", Default = Config.Get("Auto Finish Train Quest", false) }, function(on) Config.Save("Auto Finish Train Quest", on) end)

    local SecDracoKitsune = PageSeaRace.CreateSection("Draco V4 & Kitsune Island")
    SecDracoKitsune.CreateToggle({ Title = "Auto Upgrade Race V2-V3 Draco", Default = Config.Get("Auto Upgrade Race V2-V3 Draco", false) }, function(on) Config.Save("Auto Upgrade Race V2-V3 Draco", on) end)
    SecDracoKitsune.CreateToggle({ Title = "Auto Trial Draco", Default = Config.Get("Auto Trial Draco", false) }, function(on) Config.Save("Auto Trial Draco", on) end)
    SecDracoKitsune.CreateToggle({ Title = "Auto Finish Train Draco Quest", Default = Config.Get("Auto Finish Train Draco Quest", false) }, function(on) Config.Save("Auto Finish Train Draco Quest", on) end)
    SecDracoKitsune.CreateToggle({ Title = "Fully Trial Draco", Default = Config.Get("Fully Trial Draco", false) }, function(on) Config.Save("Fully Trial Draco", on) end)
    SecDracoKitsune.CreateToggle({ Title = "Auto Spawn Kitsune Island", Default = Config.Get("Auto Spawn Kitsune Island", false) }, function(on) Config.Save("Auto Spawn Kitsune Island", on) end)
    SecDracoKitsune.CreateToggle({ Title = "Teleport To Kitsune Island", Default = Config.Get("Teleport To Kitsune Island", false) }, function(on) Config.Save("Teleport To Kitsune Island", on) end)
    SecDracoKitsune.CreateToggle({ Title = "Auto Collect Soul Ember", Default = Config.Get("Auto Collect Soul Ember", false) }, function(on) Config.Save("Auto Collect Soul Ember", on) end)
    SecDracoKitsune.CreateToggle({ Title = "Auto Summon Soul Ember", Default = Config.Get("Auto Summon Soul Ember", false) }, function(on) Config.Save("Auto Summon Soul Ember", on) end)

    local SecPrehistoric = PageSeaRace.CreateSection("Prehistoric Island & Volcano")
    SecPrehistoric.CreateToggle({ Title = "Auto Crafting Volcanic Magnet", Default = Config.Get("Auto Crafting Volcanic Magnet", false) }, function(on) Config.Save("Auto Crafting Volcanic Magnet", on) end)
    SecPrehistoric.CreateToggle({ Title = "Auto Find Prehistoric Island", Default = Config.Get("Auto Find Prehistoric Island", false) }, function(on) Config.Save("Auto Find Prehistoric Island", on) end)
    SecPrehistoric.CreateToggle({ Title = "Auto Tween To Prehistoric Island", Default = Config.Get("Auto Tween To Prehistoric Island", false) }, function(on) Config.Save("Auto Tween To Prehistoric Island", on) end)
    SecPrehistoric.CreateToggle({ Title = "Auto Event Prehistoric Island", Default = Config.Get("Auto Event Prehistoric Island", false) }, function(on) Config.Save("Auto Event Prehistoric Island", on) end)
    SecPrehistoric.CreateToggle({ Title = "Fully Event Prehistoric Island", Default = Config.Get("Fully Event Prehistoric Island", false) }, function(on) Config.Save("Fully Event Prehistoric Island", on) end)
    SecPrehistoric.CreateToggle({ Title = "Auto Fix Volcano", Default = Config.Get("Auto Fix Volcano", false) }, function(on) Config.Save("Auto Fix Volcano", on) end)
    SecPrehistoric.CreateDropdown({
        Title = "Select Weapon Kill Golem",
        List = { "Melee", "Sword", "Blox Fruit" },
        Search = false,
        Selected = false,
        Default = Config.Get("Select Weapon Kill Golem", "Melee"),
    }, function(v) Config.Save("Select Weapon Kill Golem", v) end)
    SecPrehistoric.CreateToggle({ Title = "Auto Kill Golem", Default = Config.Get("Auto Kill Golem", false) }, function(on) Config.Save("Auto Kill Golem", on) end)
    SecPrehistoric.CreateToggle({ Title = "Auto Collect Egg", Default = Config.Get("Auto Collect Egg", false) }, function(on) Config.Save("Auto Collect Egg", on) end)

    RealKid.SpawnLoop("SeaAndRaceRunner", 0.2, function()
        local map = World.GetMap()
        -- Mirage & Lever & Ancient Clock
        if Settings["Auto Find Mirage"] and World.IsSea3 then
            if not (map and map:FindFirstChild("MysticIsland")) then
                World.HopToRandomServer()
                return
            end
        end
        if Settings["Auto Pull Lever"] and World.IsSea3 then
            local mirage = map and map:FindFirstChild("MysticIsland")
            if mirage then
                local gear = mirage:FindFirstChild("BlueGear", true)
                if gear and gear:IsA("BasePart") then
                    Nav.ToTarget(gear.CFrame)
                else
                    Nav.ToTarget(mirage:GetPivot() * CFrame.new(0, 120, 0))
                    if World.CheckMoon() == "Full Moon" and workspace.CurrentCamera then
                        workspace.CurrentCamera.CFrame = CFrame.new(workspace.CurrentCamera.CFrame.Position, Lighting:GetMoonDirection() * 1000)
                        World.CommE("ActivateAbility")
                    end
                end
                return
            end
        end
        if Settings["Teleport Acient Clock"] and World.IsSea3 then
            if not Nav.TeleToTempleOfTime() then return end
            Nav.ToTarget(CFrame.new(28282.57, 14896.85, 105.10))
            return
        end

        -- Race V2 / V3 & Trial
        if Settings["Auto Upgrade Race V2-V3"] then
            if World.IsSea2 then
                World.CommF("Alchemist", "1")
                World.CommF("Alchemist", "2")
                World.CommF("Alchemist", "3")
                World.CommF("Wenlocktoad", "1")
                World.CommF("Wenlocktoad", "2")
                World.CommF("Wenlocktoad", "3")
            end
        end
        if Settings["Auto Trial"] and World.IsSea3 then
            local aura = Combat.DetectMobAura(250)
            if aura then
                engageRaidOrSea(aura, 15)
            end
            Combat.AttackSuperTrial()
        end
        if Settings["Auto Finish Train Quest"] and World.IsSea3 then
            if World.CheckGoTrain() then
                World.CommF("UpgradeRace", "Buy")
            end
        end

        -- Draco V4
        if (Settings["Auto Upgrade Race V2-V3 Draco"] or Settings["Auto Trial Draco"] or Settings["Auto Finish Train Draco Quest"] or Settings["Fully Trial Draco"]) and World.IsSea3 then
            World.CommF("UpgradeRace", "Buy", 2)
            local aura = Combat.DetectMobAura(250)
            if aura then engageRaidOrSea(aura, 18) end
        end

        -- Kitsune Island
        if Settings["Teleport To Kitsune Island"] or Settings["Auto Spawn Kitsune Island"] then
            local kit = map and map:FindFirstChild("KitsuneIsland")
            if kit then Nav.ToTarget(kit:GetPivot() * CFrame.new(0, 35, 0)) end
        end
        if Settings["Auto Collect Soul Ember"] then
            for _, obj in ipairs(workspace:GetChildren()) do
                if string.find(obj.Name, "Ember", 1, true) and obj:IsA("BasePart") then
                    Nav.ToTarget(obj.CFrame); return
                end
            end
        end
        if Settings["Auto Summon Soul Ember"] and World.IsSea3 then
            local kit = map and map:FindFirstChild("KitsuneIsland")
            local shrine = kit and kit:FindFirstChild("ShrineActive", true)
            if shrine then Nav.ToTarget(shrine:GetPivot()) end
        end

        -- Prehistoric Island / Volcano
        if Settings["Auto Crafting Volcanic Magnet"] and World.IsSea3 then
            World.CommF("CraftItem", "Craft", "Volcanic Magnet")
        end
        if (Settings["Auto Find Prehistoric Island"] or Settings["Auto Tween To Prehistoric Island"]) and World.IsSea3 then
            local pre = map and map:FindFirstChild("PrehistoricIsland")
            if pre then
                Nav.ToTarget(pre:GetPivot() * CFrame.new(0, 40, 0))
            elseif Settings["Auto Find Prehistoric Island"] then
                World.HopToRandomServer()
            end
        end
        if (Settings["Auto Event Prehistoric Island"] or Settings["Fully Event Prehistoric Island"] or Settings["Auto Kill Golem"]) and World.IsSea3 then
            local golem = Combat.DetectMob({ "Lava Golem" })
            if golem then
                Nav.ToTarget(golem.HumanoidRootPart.CFrame * CFrame.new(0, 18, 0))
                Combat.ClickM1(golem, true, Settings["Select Weapon Kill Golem"] or "Melee")
                return
            end
        end
        if (Settings["Auto Fix Volcano"] or Settings["Fully Event Prehistoric Island"]) and World.IsSea3 then
            local pre = map and map:FindFirstChild("PrehistoricIsland")
            local core = pre and pre:FindFirstChild("Core", true)
            if core then
                for _, crack in ipairs(core:GetChildren()) do
                    if string.find(crack.Name, "Crack", 1, true) and crack:IsA("BasePart") then
                        Nav.ToTarget(crack.CFrame)
                        local pp = crack:FindFirstChildOfClass("ProximityPrompt")
                        if pp and type(fireproximityprompt) == "function" then pcall(fireproximityprompt, pp) end
                        return
                    end
                end
            end
        end
        if (Settings["Auto Collect Egg"] or Settings["Fully Event Prehistoric Island"]) and World.IsSea3 then
            local pre = map and map:FindFirstChild("PrehistoricIsland")
            local egg = pre and pre:FindFirstChild("DragonEgg", true)
            if egg then
                Nav.ToTarget(egg:GetPivot())
                local pp = egg:FindFirstChildOfClass("ProximityPrompt")
                if pp and type(fireproximityprompt) == "function" then pcall(fireproximityprompt, pp) end
            end
        end

        -- Sea Events, Leviathan & Fishing
        if Settings["Multi Find Leviathan"] and World.IsSea3 then
            local locs = workspace:FindFirstChild("_WorldOrigin") and workspace._WorldOrigin:FindFirstChild("Locations")
            local fd = locs and locs:FindFirstChild("Frozen Dimension")
            if fd then
                Nav.ToTarget(fd.CFrame * CFrame.new(0, 35, 0))
                return
            end
            local statusText = World.StatusCheckLeviathan()
            if string.find(statusText, "Out There", 1, true) or string.find(statusText, "Bribe", 1, true) then
                Nav.ToTarget(CFrame.new(-14500, 20, -14500))
            else
                World.HopToRandomServer()
            end
            return
        end
        if Settings["Auto Fire Shoot Heart Leviathan"] and World.IsSea3 then
            local heart = nil
            for _, rootFolder in ipairs({ workspace:FindFirstChild("SeaBeasts"), workspace }) do
                if rootFolder then
                    for _, desc in ipairs(rootFolder:GetDescendants()) do
                        if string.find(desc.Name, "Leviathan Heart", 1, true) and (desc:IsA("BasePart") or desc:IsA("Model")) then
                            heart = desc
                            break
                        end
                    end
                end
                if heart then break end
            end
            if heart then
                local heartPos = heart:IsA("BasePart") and heart.Position or heart:GetPivot().Position
                local boats = workspace:FindFirstChild("Boats")
                local beast = boats and boats:FindFirstChild("Beast Hunter")
                local harpoon = beast and beast:FindFirstChild("Harpoon", true)
                if harpoon then
                    local fireRem = harpoon:FindFirstChildOfClass("RemoteEvent") or (beast:FindFirstChildOfClass("RemoteEvent"))
                    if fireRem then pcall(fireRem.FireServer, fireRem, heartPos) end
                end
                Nav.ToTarget(CFrame.new(heartPos + Vector3.new(0, 12, 0)))
                local pp = heart:FindFirstChildOfClass("ProximityPrompt")
                if pp and type(fireproximityprompt) == "function" then pcall(fireproximityprompt, pp) end
                return
            end
        end
        if Settings["Teleport Frozen Dimension"] and World.IsSea3 then
            local locs = workspace:FindFirstChild("_WorldOrigin") and workspace._WorldOrigin:FindFirstChild("Locations")
            local fd = locs and locs:FindFirstChild("Frozen Dimension")
            if fd then Nav.ToTarget(fd.CFrame * CFrame.new(0, 35, 0)); return end
        end
        if Settings["Auto Attack Leviathan"] and World.IsSea3 then
            local sbFolder = workspace:FindFirstChild("SeaBeasts")
            if sbFolder then
                for _, m in ipairs(sbFolder:GetChildren()) do
                    if string.find(m.Name, "Leviathan", 1, true) and World.IsMobAlive(m) then
                        engageRaidOrSea(m, 35)
                        return
                    end
                end
            end
        end
        if Settings["Auto Sea Event"] then
            local sbFolder = workspace:FindFirstChild("SeaBeasts")
            if sbFolder then
                for _, sb in ipairs(sbFolder:GetChildren()) do
                    if World.IsMobAlive(sb) then
                        engageRaidOrSea(sb, 35)
                        return
                    end
                end
            end
            local seaMob = Combat.DetectMob({ "Terrorshark", "Shark", "Piranha", "Sea Beast" })
            if seaMob then
                engageRaidOrSea(seaMob, 25)
                return
            end
        end
        if Settings["Auto Shipwright"] then
            World.CommF("Shipwright", "Repair")
        end
        if Settings["Auto Fishing"] then
            local bp = World.GetBackpack()
            local rod = Combat.NameWeapon("Fishing Rod") or (bp and bp:FindFirstChild("Fishing Rod") and "Fishing Rod")
            if rod then
                Combat.EquipTool(rod)
                local tool = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild(rod)
                local rf = tool and tool:FindFirstChildOfClass("RemoteFunction")
                if rf then pcall(rf.InvokeServer, rf, "Cast") end
            end
        end
    end)

    --==========================================================================
    -- Page 11: Events, Players, ESP & Misc
    --==========================================================================
    Loader.SetProgress(95, "Loading Events, Players & Misc")
    local PageMisc = Main.CreatePage({ Page_Name = "Misc And Players", Page_Title = "Events, Players, ESP & Misc" })

    local SecSeasonal = PageMisc.CreateSection("Seasonal Events")
    SecSeasonal.CreateToggle({ Title = "Auto Present Event", Default = Config.Get("Auto Present Event", false) }, function(on) Config.Save("Auto Present Event", on) end)
    SecSeasonal.CreateToggle({ Title = "Auto Celestial Soldier", Default = Config.Get("Auto Celestial Soldier", false) }, function(on) Config.Save("Auto Celestial Soldier", on) end)
    SecSeasonal.CreateToggle({ Title = "Auto Event Halloween", Default = Config.Get("Auto Event Halloween", false) }, function(on) Config.Save("Auto Event Halloween", on) end)
    SecSeasonal.CreateToggle({ Title = "Auto Farm Pumpkins", Default = Config.Get("Auto Farm Pumpkins", false) }, function(on) Config.Save("Auto Farm Pumpkins", on) end)
    SecSeasonal.CreateToggle({ Title = "Auto Farm Jack o' Lantern & Pumpkin Snowman", Default = Config.Get("Auto Farm Jack o' Lantern & Pumpkin Snowman", false) }, function(on) Config.Save("Auto Farm Jack o' Lantern & Pumpkin Snowman", on) end)
    SecSeasonal.CreateToggle({ Title = "Auto Halloween Bosses", Default = Config.Get("Auto Halloween Bosses", false) }, function(on) Config.Save("Auto Halloween Bosses", on) end)
    SecSeasonal.CreateToggle({ Title = "Auto Summon Great Pumpkin", Default = Config.Get("Auto Summon Great Pumpkin", false) }, function(on) Config.Save("Auto Summon Great Pumpkin", on) end)
    SecSeasonal.CreateToggle({ Title = "Auto Collect Candy Spill", Default = Config.Get("Auto Collect Candy Spill", false) }, function(on) Config.Save("Auto Collect Candy Spill", on) end)

    local SecPlayers = PageMisc.CreateSection("Players")
    local function getPlayerList()
        local out = {}
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= LocalPlayer then table.insert(out, p.Name) end
        end
        table.sort(out)
        return out
    end
    local plrDrop = SecPlayers.CreateDropdown({
        Title = "Select Player",
        List = getPlayerList(),
        Search = true,
        Selected = false,
        Default = Config.Get("Selected Player", nil),
    }, function(v) Config.Save("Selected Player", v) end)
    RealKid.TrackConnection(Players.PlayerAdded:Connect(function() plrDrop.Refresh(getPlayerList()) end))
    RealKid.TrackConnection(Players.PlayerRemoving:Connect(function() plrDrop.Refresh(getPlayerList()) end))
    SecPlayers.CreateToggle({ Title = "Teleport Player", Default = Config.Get("Teleport Player", false) }, function(on) Config.Save("Teleport Player", on) end)
    SecPlayers.CreateToggle({ Title = "Follow Player Select", Default = Config.Get("Follow Player Select", false) }, function(on) Config.Save("Follow Player Select", on) end)
    SecPlayers.CreateToggle({ Title = "Spectate Player", Default = false }, function(on)
        local target = Settings["Selected Player"] and Players:FindFirstChild(Settings["Selected Player"])
        local hum = on and target and target.Character and target.Character:FindFirstChildOfClass("Humanoid")
        if hum and workspace.CurrentCamera then
            workspace.CurrentCamera.CameraSubject = hum
        elseif LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid") and workspace.CurrentCamera then
            workspace.CurrentCamera.CameraSubject = LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
        end
    end)

    local SecESP = PageMisc.CreateSection("ESP Overlays")
    SecESP.CreateToggle({ Title = "ESP Players", Default = Config.Get("ESP Players", false) }, function(on) Config.Save("ESP Players", on) end)
    SecESP.CreateToggle({ Title = "ESP Devil Fruits", Default = Config.Get("ESP Devil Fruits", false) }, function(on) Config.Save("ESP Devil Fruits", on) end)
    SecESP.CreateToggle({ Title = "ESP Chests", Default = Config.Get("ESP Chests", false) }, function(on) Config.Save("ESP Chests", on) end)
    SecESP.CreateToggle({ Title = "ESP Islands & Mirage", Default = Config.Get("ESP Islands & Mirage", false) }, function(on) Config.Save("ESP Islands & Mirage", on) end)

    local SecMiscPerf = PageMisc.CreateSection("Misc & Performance")
    SecMiscPerf.CreateToggle({ Title = "Auto rejoin Disconnect", Default = Config.Get("Auto rejoin Disconnect", true) }, function(on)
        Config.Save("Auto rejoin Disconnect", on)
    end)
    SecMiscPerf.CreateButton({ Title = "FPS Boost (Reduce Graphics)" }, function()
        pcall(function()
            Lighting.GlobalShadows = false
            Lighting.FogEnd = 9e9
            for _, v in ipairs(workspace:GetDescendants()) do
                if v:IsA("ParticleEmitter") or v:IsA("Trail") then
                    v.Enabled = false
                elseif v:IsA("BasePart") then
                    v.Material = Enum.Material.SmoothPlastic
                    v.Reflectance = 0
                end
            end
            RealKid.UI.CreateNoti({ Title = RealKid.Name, Desc = "Applied FPS Boost.", ShowTime = 3 })
        end)
    end)
    SecMiscPerf.CreateToggle({ Title = "Black Screen (AFK Power Save)", Default = false }, function(on)
        local parent = RealKid.GetGuiParent()
        local bs = parent:FindFirstChild("RealKidBlackScreen")
        if on then
            if not bs then
                bs = Instance.new("ScreenGui", parent)
                bs.Name = "RealKidBlackScreen"
                bs.IgnoreGuiInset = true
                bs.DisplayOrder = 10
                local bg = Instance.new("Frame", bs)
                bg.Size = UDim2.new(1, 0, 1, 0)
                bg.BackgroundColor3 = Color3.new(0, 0, 0)
                local lbl = Instance.new("TextLabel", bg)
                lbl.Size = UDim2.new(1, 0, 1, 0)
                lbl.BackgroundTransparency = 1
                lbl.Text = "RealKid Hub • AFK Black Screen"
                lbl.Font = Enum.Font.GothamBold
                lbl.TextSize = 22
                lbl.TextColor3 = Color3.fromRGB(160, 160, 175)
            end
        elseif bs then
            bs:Destroy()
        end
    end)
    SecMiscPerf.CreateButton({ Title = "Rejoin Same Server" }, function()
        TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, LocalPlayer)
    end)
    SecMiscPerf.CreateButton({ Title = "Reset Saved Config" }, function()
        Config.Reset()
        RealKid.UI.CreateNoti({ Title = RealKid.Name, Desc = "Saved settings reset.", ShowTime = 3 })
    end)

    -- ESP Helper
    local espFolder = Instance.new("Folder", RealKid.GetGuiParent())
    espFolder.Name = "RealKidESPFolder"
    local function addESP(adornee, tag, color, dist)
        if not adornee or not adornee:IsDescendantOf(workspace) then return end
        local bb = Instance.new("BillboardGui", espFolder)
        bb.Adornee = adornee
        bb.Size = UDim2.new(0, 140, 0, 32)
        bb.AlwaysOnTop = true
        local lbl = Instance.new("TextLabel", bb)
        lbl.Size = UDim2.new(1, 0, 1, 0)
        lbl.BackgroundTransparency = 1
        lbl.Text = string.format("%s [%.0fm]", tag, dist or 0)
        lbl.Font = Enum.Font.GothamBold
        lbl.TextSize = 11
        lbl.TextColor3 = color
        lbl.TextStrokeTransparency = 0.35
    end

    RealKid.SpawnLoop("ESPRunner", 0.6, function()
        espFolder:ClearAllChildren()
        local char = LocalPlayer.Character
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        if not hrp then return end

        if Settings["ESP Players"] then
            for _, p in ipairs(Players:GetPlayers()) do
                if p ~= LocalPlayer and p.Character and p.Character:FindFirstChild("Head") then
                    addESP(p.Character.Head, p.Name, Color3.fromRGB(96, 165, 250), (p.Character.Head.Position - hrp.Position).Magnitude)
                end
            end
        end
        if Settings["ESP Devil Fruits"] then
            for _, obj in ipairs(workspace:GetChildren()) do
                if (obj:IsA("Tool") or string.find(obj.Name, "Fruit", 1, true)) and obj:FindFirstChild("Handle") then
                    addESP(obj.Handle, obj.Name, Color3.fromRGB(245, 184, 65), (obj.Handle.Position - hrp.Position).Magnitude)
                end
            end
        end
        if Settings["ESP Chests"] then
            local chests = workspace:FindFirstChild("ChestModels")
            if chests then
                for i, ch in ipairs(chests:GetChildren()) do
                    if i > 20 then break end
                    local p = ch:IsA("BasePart") and ch or ch.PrimaryPart
                    if p then addESP(p, "Chest", Color3.fromRGB(52, 211, 153), (p.Position - hrp.Position).Magnitude) end
                end
            end
        end
        if Settings["ESP Islands & Mirage"] then
            local map = World.GetMap()
            if map then
                for _, name in ipairs({ "MysticIsland", "PrehistoricIsland", "KitsuneIsland" }) do
                    local m = map:FindFirstChild(name)
                    if m then
                        local p = m.PrimaryPart or m:FindFirstChildWhichIsA("BasePart")
                        if p then addESP(p, name, Color3.fromRGB(244, 114, 182), (p.Position - hrp.Position).Magnitude) end
                    end
                end
            end
        end
    end)

    -- Seasonal, Player Follow & Auto Rejoin Runner
    RealKid.SpawnLoop("MiscAndEventsRunner", 0.25, function()
        if Settings["Auto rejoin Disconnect"] then
            pcall(function()
                local err = CoreGui:FindFirstChild("RobloxPromptGui")
                local msg = err and err:FindFirstChild("ErrorMessage", true)
                if msg and msg.Visible and msg.Text ~= "" and not string.find(msg.Text, "Teleport", 1, true) then
                    local last = RealKid.Genv.__REALKID_REJOIN_AT or 0
                    if (tick() - last) > 15 then
                        RealKid.Genv.__REALKID_REJOIN_AT = tick()
                        TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, LocalPlayer)
                    end
                end
            end)
        end

        if (Settings["Teleport Player"] or Settings["Follow Player Select"]) and Settings["Selected Player"] then
            local target = Players:FindFirstChild(Settings["Selected Player"])
            local tRoot = target and target.Character and target.Character:FindFirstChild("HumanoidRootPart")
            if tRoot then
                Nav.ToTarget(tRoot.CFrame * CFrame.new(0, 6, 4))
            end
        end

        if Settings["Auto Present Event"] then
            local wo = workspace:FindFirstChild("_WorldOrigin")
            if wo then
                for _, c in ipairs(wo:GetChildren()) do
                    if c.Name == "Present" and c:FindFirstChild("Box") and c.Box:FindFirstChild("ProximityPrompt") then
                        Nav.ToTarget(c.Box.CFrame)
                        if type(fireproximityprompt) == "function" then pcall(fireproximityprompt, c.Box.ProximityPrompt) end
                        return
                    end
                end
            end
        end

        if Settings["Auto Celestial Soldier"] then
            local mob = Combat.DetectMob({ "Celestial Soldier", "Rip Commander" })
            if mob then engageRaidOrSea(mob, 20); return end
        end

        if Settings["Auto Summon Great Pumpkin"] then
            local map = World.GetMap()
            for _, rootFolder in ipairs({ workspace:FindFirstChild("_WorldOrigin"), map, workspace }) do
                if rootFolder then
                    for _, obj in ipairs(rootFolder:GetChildren()) do
                        if string.find(string.lower(obj.Name), "pumpkin", 1, true) and (obj:IsA("Model") or obj:IsA("BasePart")) then
                            local pp = obj:FindFirstChildOfClass("ProximityPrompt") or obj:FindFirstChildWhichIsA("ProximityPrompt", true)
                            local cd = obj:FindFirstChildOfClass("ClickDetector") or obj:FindFirstChildWhichIsA("ClickDetector", true)
                            if pp or cd then
                                Nav.ToTarget(obj:IsA("BasePart") and obj.CFrame or obj:GetPivot())
                                if pp and type(fireproximityprompt) == "function" then pcall(fireproximityprompt, pp) end
                                if cd and type(fireclickdetector) == "function" then pcall(fireclickdetector, cd) end
                                World.CommF("Halloween", "Summon")
                                return
                            end
                        end
                    end
                end
            end
            World.CommF("Halloween", "Summon")
        end
        if Settings["Auto Event Halloween"] or Settings["Auto Halloween Bosses"] or Settings["Auto Farm Jack o' Lantern & Pumpkin Snowman"] then
            local hMob = Combat.DetectMob({ "Great Pumpkin", "Pumpkin Snowman", "Jack o' Lantern" })
            if hMob then engageRaidOrSea(hMob, 20); return end
        end

        if Settings["Auto Collect Candy Spill"] or Settings["Auto Farm Pumpkins"] then
            for _, obj in ipairs(workspace:GetChildren()) do
                if (string.find(obj.Name, "Candy", 1, true) or string.find(obj.Name, "Pumpkin", 1, true)) and obj:IsA("BasePart") then
                    Nav.ToTarget(obj.CFrame); return
                end
            end
        end
    end)
end

--==============================================================================
-- SECTION 9: Entrypoint Bootstrap
--==============================================================================
do
    local Loader = RealKid.UI.ShowLoadingPill()
    Loader.SetProgress(5, "Initializing Core")
    local Main = RealKid.UI.CreateMain({
        Title = "Trần Hải Phong",
        Desc = "BLOX FRUITS • HUB",
    })
    RealKid.Quest.BuildQuestPoints()
    RealKid.Modules.BuildCorePages(Main, Loader)
    RealKid.Modules.BuildStackAndItemsPages(Main, Loader)
    RealKid.Modules.BuildRaidSeaRaceMiscPages(Main, Loader)
    if RealKid.Settings["Auto Translate"] and type(RealKid.ApplyUITranslation) == "function" then
        RealKid.ApplyUITranslation(true)
    end
    Loader.SetProgress(100, "Ready")
    task.delay(0.8, Loader.Close)
    RealKid.UI.CreateNoti({
        Title = RealKid.Name,
        Desc = "Loaded cleanly! All 11 tabs ready.",
        ShowTime = 5,
    })
end
